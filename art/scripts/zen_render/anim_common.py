"""Shared helpers for interaction-animation packages."""

from __future__ import annotations

import math

import bpy
from mathutils import Vector

from . import materials, palette


def reset_scene() -> bpy.types.Scene:
    scene = bpy.context.scene
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for coll in list(bpy.data.collections):
        if coll.name not in {"Collection"}:
            bpy.data.collections.remove(coll)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 28
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 3
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.use_nodes = False
    world = bpy.data.worlds.new("anim_world")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = palette.linear("#2A3630")
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.35
    scene.world = world
    return scene


def new_collection(name: str) -> bpy.types.Collection:
    coll = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(coll)
    return coll


def point(obj: bpy.types.Object, target) -> None:
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def area(
    name: str, loc, target, energy: float, size: float, color: str, coll: bpy.types.Collection
) -> bpy.types.Object:
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.size = size
    data.color = palette.srgb(color)
    obj = bpy.data.objects.new(name, data)
    coll.objects.link(obj)
    obj.location = loc
    point(obj, target)
    return obj


def studio(coll: bpy.types.Collection, target=(0.0, 0.0, 1.0), energy=300.0) -> None:
    area("key", (-3.5, -4.5, 6.0), target, energy, 3.5, "#FFF3E2", coll)
    area("fill", (3.5, -2.0, 3.0), target, energy * 0.45, 3.0, "#E4ECE6", coll)
    area("rim", (1.5, 3.0, 5.5), target, energy * 0.6, 2.5, "#FFE8C8", coll)


def ortho_camera(
    coll: bpy.types.Collection,
    scale: float,
    loc=(0.0, -10.0, 1.0),
    target=(0.0, 0.0, 1.0),
) -> bpy.types.Object:
    data = bpy.data.cameras.new("anim_cam")
    data.type = "ORTHO"
    data.ortho_scale = scale
    cam = bpy.data.objects.new("anim_cam", data)
    coll.objects.link(cam)
    cam.location = loc
    point(cam, target)
    bpy.context.scene.camera = cam
    return cam


def glow_compositor(scene: bpy.types.Scene, threshold: float = 0.7, size: int = 7) -> None:
    scene.use_nodes = True
    nt = scene.node_tree
    nt.nodes.clear()
    rl = nt.nodes.new("CompositorNodeRLayers")
    glare = nt.nodes.new("CompositorNodeGlare")
    glare.glare_type = "FOG_GLOW"
    glare.quality = "HIGH"
    glare.threshold = threshold
    glare.size = size
    comp = nt.nodes.new("CompositorNodeComposite")
    nt.links.new(rl.outputs["Image"], glare.inputs["Image"])
    nt.links.new(glare.outputs["Image"], comp.inputs["Image"])


def ease_out_back(t: float, s: float = 1.70158) -> float:
    t -= 1.0
    return 1.0 + (s + 1.0) * t * t * t + s * t * t


def ease_out_cubic(t: float) -> float:
    return 1.0 - (1.0 - t) ** 3


def ease_in_cubic(t: float) -> float:
    return t ** 3


def smooth(t: float) -> float:
    return t * t * (3.0 - 2.0 * t)
