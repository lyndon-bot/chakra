"""Scene assembly, lighting, camera, and the three render passes."""

from __future__ import annotations

import math
import os

import bpy
from mathutils import Vector

from . import garden, materials, monkey, palette
from .stages import StageConfig

PASS_NAMES = ("scene", "figure", "front")


def _new_collection(name: str) -> bpy.types.Collection:
    coll = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(coll)
    return coll


def _point(obj: bpy.types.Object, target: tuple[float, float, float]) -> None:
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def _area(
    name: str,
    loc: tuple[float, float, float],
    target: tuple[float, float, float],
    energy: float,
    size: float,
    color_hex: str,
    coll: bpy.types.Collection,
) -> bpy.types.Object:
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.shape = "DISK"
    data.size = size
    data.color = palette.srgb(color_hex)
    obj = bpy.data.objects.new(name, data)
    coll.objects.link(obj)
    obj.location = loc
    _point(obj, target)
    return obj


def build_scene(cfg: StageConfig) -> dict[str, bpy.types.Collection]:
    scene = bpy.context.scene
    # Clean slate.
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for coll in list(bpy.data.collections):
        if coll.name not in {"Collection"}:
            bpy.data.collections.remove(coll)

    col_scene = _new_collection("SCENE")
    col_monkey = _new_collection("MONKEY")
    col_front = _new_collection("FRONT")
    col_lights = _new_collection("LIGHTS")

    # Backdrop + garden (scene pass).
    garden.build_backdrop(col_scene, cfg.bg_bottom, cfg.bg_top, cfg.glow, cfg.glow_strength)
    garden.build_ground_shadow(col_scene)
    garden.scatter_stars(col_scene, cfg.stars)
    garden.build_arch(col_scene, cfg.arch_leaves, cfg.leaf_colors)
    if cfg.halo_rings:
        garden.build_halo_rings(col_scene, cfg.halo_rings)
    if cfg.mandala:
        garden.build_mandala_fan(col_scene)
    if cfg.moon:
        garden.build_moon(col_scene)
    garden.build_lotus(col_scene, cfg.lotus_scale, cfg.lotus_color, cfg.lotus_center)
    if cfg.seedling:
        garden.build_seedling(col_scene)
    if cfg.blossoms:
        garden.build_blossoms(col_scene, cfg.blossoms)

    # Monkey (figure pass).
    spec = monkey.MonkeySpec(
        robe=cfg.robe, robe_deep=cfg.robe_deep, sash=cfg.sash, eyes=cfg.eyes
    )
    monkey.build_monkey(col_monkey, spec)

    # Foreground frame + drifting petals (front pass).
    garden.build_front_frame(col_front)
    if cfg.number >= 3:
        garden.build_drifting_petals(col_front, count=2 if cfg.number == 3 else 3)

    # Lights.
    _area("key", (-4.5, -6.0, 9.5), (0.0, 0.0, 3.2), cfg.key_energy, 5.0, cfg.key_color, col_lights)
    _area("fill", (5.0, -2.5, 4.5), (0.0, 0.0, 3.4), cfg.key_energy * 0.45, 4.0, cfg.fill_color, col_lights)
    _area("rim", (2.0, 3.5, 8.0), (0.0, 0.0, 4.2), cfg.key_energy * 0.7, 3.0, "#FFE9C8", col_lights)
    _area("foot", (-1.5, -2.0, 0.4), (0.0, 0.0, 2.4), cfg.key_energy * 0.2, 2.5, "#D8E4DC", col_lights)

    # Camera: orthographic, full card 6.0 × 7.6 units.
    cam_data = bpy.data.cameras.new("card_cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 7.6
    cam = bpy.data.objects.new("card_cam", cam_data)
    col_lights.objects.link(cam)
    cam.location = (0.0, -12.0, 3.8)
    cam.rotation_euler = (math.radians(90), 0.0, 0.0)
    scene.camera = cam

    # World ambience.
    world = bpy.data.worlds.new("zen_world")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = palette.linear(cfg.bg_bottom)
    bg.inputs[1].default_value = 0.4
    scene.world = world

    # Render settings.
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 48
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 4
    scene.cycles.diffuse_bounces = 2
    scene.cycles.glossy_bounces = 2
    scene.cycles.transparent_max_bounces = 4
    scene.render.resolution_x = 600
    scene.render.resolution_y = 760
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = cfg.exposure

    # Subtle glow on emission elements.
    scene.use_nodes = True
    nt = scene.node_tree
    nt.nodes.clear()
    rl = nt.nodes.new("CompositorNodeRLayers")
    glare = nt.nodes.new("CompositorNodeGlare")
    glare.glare_type = "FOG_GLOW"
    glare.quality = "HIGH"
    glare.threshold = 0.8
    glare.size = 7
    comp = nt.nodes.new("CompositorNodeComposite")
    nt.links.new(rl.outputs["Image"], glare.inputs["Image"])
    nt.links.new(glare.outputs["Image"], comp.inputs["Image"])

    return {"SCENE": col_scene, "MONKEY": col_monkey, "FRONT": col_front}


def render_pass(
    colls: dict[str, bpy.types.Collection],
    pass_name: str,
    out_path: str,
    fmt: str = "PNG",
) -> None:
    scene = bpy.context.scene
    for name, coll in colls.items():
        coll.hide_render = name != pass_name.upper() and not (
            pass_name == "figure" and name == "MONKEY"
        )
    if pass_name == "scene":
        colls["SCENE"].hide_render = False
        colls["MONKEY"].hide_render = True
        colls["FRONT"].hide_render = True
        scene.render.film_transparent = False
    elif pass_name == "figure":
        colls["SCENE"].hide_render = True
        colls["MONKEY"].hide_render = False
        colls["FRONT"].hide_render = True
        scene.render.film_transparent = True
    else:  # front
        colls["SCENE"].hide_render = True
        colls["MONKEY"].hide_render = True
        colls["FRONT"].hide_render = False
        scene.render.film_transparent = True

    scene.render.filepath = out_path
    img = scene.render.image_settings
    if fmt == "WEBP":
        img.file_format = "WEBP"
        img.quality = 92
        img.color_mode = "RGBA" if pass_name != "scene" else "RGB"
    else:
        img.file_format = "PNG"
        img.color_mode = "RGBA" if pass_name != "scene" else "RGB"
    bpy.ops.render.render(write_still=True)


def save_blend(path: str) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=path, check_existing=False)
