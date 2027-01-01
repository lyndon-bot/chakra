"""Material factories: clay/toon body materials, emissions, gradient backdrops."""

from __future__ import annotations

import bpy

from . import palette


def clay(
    name: str,
    color_hex: str,
    roughness: float = 0.85,
    specular: float = 0.35,
    emission_hex: str | None = None,
    emission_strength: float = 0.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = palette.linear(color_hex)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Specular IOR Level"].default_value = specular
    if emission_hex is not None:
        bsdf.inputs["Emission Color"].default_value = palette.linear(emission_hex)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def emission(
    name: str,
    color_hex: str,
    strength: float = 2.0,
    alpha: float | None = None,
) -> bpy.types.Material:
    """Unlit glow material; optional alpha mixes toward Transparent (Cycles)."""
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = palette.linear(color_hex)
    em.inputs["Strength"].default_value = strength
    if alpha is None:
        nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    else:
        tr = nt.nodes.new("ShaderNodeBsdfTransparent")
        mix = nt.nodes.new("ShaderNodeMixShader")
        mix.inputs[0].default_value = alpha
        nt.links.new(tr.outputs[0], mix.inputs[1])
        nt.links.new(em.outputs[0], mix.inputs[2])
        nt.links.new(mix.outputs[0], out.inputs["Surface"])
    return mat


def gradient_backdrop(
    name: str,
    bottom_hex: str,
    top_hex: str,
    glow_hex: str,
    glow_strength: float = 0.55,
    glow_center: tuple[float, float] = (0.5, 0.45),
    glow_radius: float = 0.55,
) -> bpy.types.Material:
    """Unlit diagonal gradient with a radial glow, matching the SVG backdrop."""
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = 1.0

    tex = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(tex.outputs["Generated"], sep.inputs[0])

    # Diagonal-ish gradient: average of X and Y ramps.
    ramp_bottom = palette.linear(bottom_hex)
    ramp_top = palette.linear(top_hex)
    cr = nt.nodes.new("ShaderNodeValToRGB")
    cr.color_ramp.elements[0].position = 0.15
    cr.color_ramp.elements[0].color = ramp_bottom
    cr.color_ramp.elements[1].position = 0.9
    cr.color_ramp.elements[1].color = ramp_top
    nt.links.new(sep.outputs["Z"], cr.inputs[0])

    # Radial glow.
    vec = nt.nodes.new("ShaderNodeVectorMath")
    vec.operation = "DISTANCE"
    vec.inputs[1].default_value = (glow_center[0], 0.0, glow_center[1])
    nt.links.new(tex.outputs["Generated"], vec.inputs[0])
    ramp_g = nt.nodes.new("ShaderNodeValToRGB")
    ramp_g.color_ramp.elements[0].position = 0.0
    ramp_g.color_ramp.elements[0].color = (glow_strength,) * 3 + (1.0,)
    ramp_g.color_ramp.elements[1].position = glow_radius
    ramp_g.color_ramp.elements[1].color = (0.0, 0.0, 0.0, 1.0)
    nt.links.new(vec.outputs["Value"], ramp_g.inputs[0])

    glow_col = nt.nodes.new("ShaderNodeMixRGB")
    glow_col.blend_type = "MULTIPLY"
    glow_col.inputs[0].default_value = 1.0
    glow_col.inputs[2].default_value = palette.linear(glow_hex)
    nt.links.new(ramp_g.outputs["Color"], glow_col.inputs[1])

    add = nt.nodes.new("ShaderNodeMixRGB")
    add.blend_type = "ADD"
    add.inputs[0].default_value = 1.0
    nt.links.new(cr.outputs["Color"], add.inputs[1])
    nt.links.new(glow_col.outputs["Color"], add.inputs[2])
    nt.links.new(add.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs[0], out.inputs["Surface"])
    return mat


def radial_shadow(name: str, color_hex: str = "#0A120F", max_alpha: float = 0.42) -> bpy.types.Material:
    """Soft elliptical ground shadow (Generated radial ramp → alpha)."""
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = palette.linear(color_hex)
    em.inputs["Strength"].default_value = 1.0
    mix = nt.nodes.new("ShaderNodeMixShader")

    tex = nt.nodes.new("ShaderNodeTexCoord")
    vec = nt.nodes.new("ShaderNodeVectorMath")
    vec.operation = "DISTANCE"
    vec.inputs[1].default_value = (0.5, 0.5, 0.0)
    nt.links.new(tex.outputs["Generated"], vec.inputs[0])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.05
    ramp.color_ramp.elements[0].color = (max_alpha,) * 3 + (1.0,)
    ramp.color_ramp.elements[1].position = 0.5
    ramp.color_ramp.elements[1].color = (0.0, 0.0, 0.0, 1.0)
    nt.links.new(vec.outputs["Value"], ramp.inputs[0])
    nt.links.new(ramp.outputs["Color"], mix.inputs[0])
    nt.links.new(tr.outputs[0], mix.inputs[1])
    nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs["Surface"])
    return mat
