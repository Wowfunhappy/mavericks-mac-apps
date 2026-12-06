# icon-scene.py - example icon scene for blender279-cli: a glass ink bottle with a feather quill standing in it.
# It shows the method (see references/icons-and-images.md section 3). Model your own app's object;
# do not ship this one unless the app really is about pen and ink.
#
#     blender279-cli --python tools/icon-scene.py -- out.png [size] [samples]
#
# Written for Blender 2.79: Python 3.5 (no f-strings) and the 2.7x API.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from iconkit import *

out, size, samples = begin()
rng = random.Random(11)

# ---- bottle: thick clear glass, ink overlapping the inner wall so no air gap shows

glass_m = glass("glass", (0.93, 0.98, 1.0), ior=1.5)
ink_m, _ = principled("ink", (0.005, 0.012, 0.06), Roughness=0.04, Specular=0.6)

bottle = subsurf(lathe("bottle", [
    (0.55, 0.0), (0.93, 0.0), (1.0, 0.06), (1.0, 0.5), (1.0, 0.98), (0.97, 1.16), (0.76, 1.38), (0.52, 1.46),
    (0.45, 1.52), (0.45, 1.62), (0.48, 1.65), (0.58, 1.67), (0.61, 1.73), (0.61, 1.86), (0.56, 1.93), (0.42, 1.93),
    (0.35, 1.88), (0.34, 1.6), (0.34, 1.52), (0.42, 1.43), (0.7, 1.31), (0.88, 1.1), (0.9, 0.9), (0.9, 0.2),
    (0.84, 0.14), (0.5, 0.12)], glass_m, 64), 2)

ink = subsurf(lathe("ink", [
    (0.5, 0.11), (0.86, 0.125), (0.915, 0.19), (0.915, 0.9), (0.9, 1.06), (0.86, 1.13), (0.8, 1.15), (0.4, 1.15)],
    ink_m, 64), 2)

# ---- label wrapped round the front of the bottle

def label_paper(name):
    m, p = principled(name, hexc("#efe2bf"), Roughness=0.7, Specular=0.2)
    tc = node(m, "ShaderNodeTexCoord")
    sep = node(m, "ShaderNodeSeparateXYZ")
    link(m, tc.outputs["UV"], sep.inputs["Vector"])
    # Distance to the label edge in each direction, in the same units, gives a rectangular border line.
    du = math_node(m, 'MULTIPLY', math_node(m, 'SUBTRACT', 0.5, math_node(m, 'ABSOLUTE', math_node(m, 'SUBTRACT', sep.outputs["X"], 0.5))), LW)
    dv = math_node(m, 'MULTIPLY', math_node(m, 'SUBTRACT', 0.5, math_node(m, 'ABSOLUTE', math_node(m, 'SUBTRACT', sep.outputs["Y"], 0.5))), LH)
    d = math_node(m, 'MINIMUM', du, dv)
    line = math_node(m, 'LESS_THAN', math_node(m, 'ABSOLUTE', math_node(m, 'SUBTRACT', d, 0.06)), 0.014)
    n = node(m, "ShaderNodeTexNoise")
    n.inputs["Scale"].default_value = 30.0
    base = mix(m, 1.0, hexc("#efe2bf"), ramp(m, n.outputs["Fac"], [(0.3, (0.9, 0.9, 0.9)), (0.7, (1, 1, 1))]), 'MULTIPLY')
    link(m, mix(m, line, base, hexc("#1b2440")), p.inputs["Base Color"])
    return m

RL = 1.006                       # label radius
LW, LH = 1.45, 0.74              # label arc length and height
LZ = 0.2                         # label bottom

def on_label(x, y, lift=0.0):
    """Point on the label: x along the arc from its centre, y up from its bottom edge."""
    a = x / RL
    return ((RL + lift) * math.sin(a), -(RL + lift) * math.cos(a), LZ + y)

label = grid("label", 40, 2, lambda u, v: on_label((u - 0.5) * LW, v * LH), label_paper("label"))
solidify(label, 0.006, offset=1.0)

label_ink, _ = principled("label_ink", hexc("#1b2440"), Roughness=0.6)
title = scribble_line(0.9, 0.2, rng, word=(1.0, 1.0), gap=0.0)
sub = scribble_line(0.5, 0.06, rng, word=(0.35, 0.5), gap=0.08)
curves = [[on_label(px - 0.45, LH * 0.6 + py, 0.008) for px, py in w] for w in title]
strokes("title", curves, (0, 0, 0), (1, 0, 0), (0, 1, 0), 0.04, label_ink, lift=0.0, flat=1.0)
curves = [[on_label(px - 0.25, LH * 0.27 + py, 0.008) for px, py in w] for w in sub]
strokes("subtitle", curves, (0, 0, 0), (1, 0, 0), (0, 1, 0), 0.02, label_ink, lift=0.0, flat=1.0)

# ---- quill: a curved shaft through the neck, with a two-sided vane swept toward the tip

P0, P1, P2 = Vector((-0.3, 0.0, 0.2)), Vector((-0.1, 0.05, 2.35)), Vector((2.15, 0.8, 3.35))
YAX = Vector((0, 1, 0))

def shaft(t):
    return P0 * (1 - t) ** 2 + P1 * (2 * t * (1 - t)) + P2 * t ** 2

def tangent(t):
    return ((P1 - P0) * (1 - t) + (P2 - P1) * t).normalized()

def side(t):
    """Unit vector across the vane, pointing to the outer (upper left) side of the curve."""
    return YAX.cross(tangent(t)).normalized() * -1.0

def feather_material(name):
    m, p = principled(name, hexc("#d8c7a8"), Roughness=0.55, Specular=0.25, Sheen=0.6)
    tc = node(m, "ShaderNodeTexCoord")
    sep = node(m, "ShaderNodeSeparateXYZ")
    link(m, tc.outputs["UV"], sep.inputs["Vector"])
    mp = node(m, "ShaderNodeMapping")
    mp.scale = (260.0, 1.5, 1.0)
    link(m, tc.outputs["UV"], mp.inputs["Vector"])
    barbs = node(m, "ShaderNodeTexNoise")
    barbs.inputs["Scale"].default_value = 1.0
    barbs.inputs["Detail"].default_value = 3.0
    link(m, mp.outputs["Vector"], barbs.inputs["Vector"])
    mp2 = node(m, "ShaderNodeMapping")
    mp2.scale = (22.0, 0.6, 1.0)
    link(m, tc.outputs["UV"], mp2.inputs["Vector"])
    bands = node(m, "ShaderNodeTexNoise")
    bands.inputs["Scale"].default_value = 1.0
    bands.inputs["Detail"].default_value = 2.0
    link(m, mp2.outputs["Vector"], bands.inputs["Vector"])
    # v is 0 at the shaft and 1 at the vane edge: cream near the shaft, brown toward the edge and tip.
    edge = math_node(m, 'ADD', math_node(m, 'MULTIPLY', sep.outputs["Y"], 0.75), math_node(m, 'MULTIPLY', sep.outputs["X"], 0.35))
    edge = math_node(m, 'ADD', edge, math_node(m, 'MULTIPLY', math_node(m, 'SUBTRACT', bands.outputs["Fac"], 0.5), 0.5))
    base = ramp(m, edge, [(0.12, hexc("#efe2c8")), (0.5, hexc("#b98f5c")), (0.95, hexc("#5a3819"))])
    streak = ramp(m, barbs.outputs["Fac"], [(0.25, (0.6, 0.6, 0.6)), (0.75, (1, 1, 1))])
    col = mix(m, 0.8, base, streak, 'MULTIPLY')
    link(m, col, p.inputs["Base Color"])
    bump(m, p, barbs.outputs["Fac"], strength=0.35, distance=0.01)
    tr = node(m, "ShaderNodeBsdfTranslucent")
    link(m, col, tr.inputs["Color"])
    ms = node(m, "ShaderNodeMixShader")
    ms.inputs["Fac"].default_value = 0.25
    link(m, p.outputs["BSDF"], ms.inputs[1])
    link(m, tr.outputs["BSDF"], ms.inputs[2])
    link(m, ms.outputs["Shader"], m.node_tree.nodes["Material Output"].inputs["Surface"])
    return m

feather = feather_material("feather")
T0, T1 = 0.43, 1.0                 # vane extent along the shaft

def vane(name, sgn, width, notches):
    def width_at(s):
        w = width * (math.sin(math.pi * min(1.0, s * 1.02) ** 0.62) ** 0.55) if 0 < s < 0.98 else 0.0
        for (at, half, depth) in notches:
            w *= 1.0 - depth * max(0.0, 1.0 - abs(s - at) / half)
        return max(w, 0.004)
    def fn(u, v):
        t = T0 + (T1 - T0) * u
        w = width_at(u) * v
        sweep = 0.75 * w * (1.0 - 0.6 * u)
        p = shaft(t) + side(t) * (sgn * w) + tangent(t) * sweep
        p.y += 0.55 * w * w - 0.12 * w * sgn
        return p
    return grid(name, 240, 10, fn, feather)

vo = vane("vane_outer", 1.0, 0.72, [(0.2, 0.012, 0.5), (0.47, 0.016, 0.75), (0.52, 0.01, 0.35), (0.74, 0.014, 0.6)])
vi = vane("vane_inner", -1.0, 0.54, [(0.33, 0.012, 0.55), (0.62, 0.016, 0.7), (0.83, 0.01, 0.4)])

# Shaft: a tapered tube swept along the curve.
horn, _ = principled("horn", hexc("#e6d9b8"), Roughness=0.45, Specular=0.4)
SEG, RING = 60, 12
verts, faces = [], []
for i in range(SEG + 1):
    t = i / float(SEG)
    r = 0.05 * (1 - t) ** 0.8 + 0.006
    if t < 0.06:
        r *= 0.35 + 0.65 * t / 0.06
    c, n = shaft(t), side(t)
    for k in range(RING):
        a = 2 * math.pi * k / RING
        verts.append(c + n * (r * math.cos(a)) + YAX * (r * math.sin(a)))
for i in range(SEG):
    for k in range(RING):
        k2 = (k + 1) % RING
        faces.append((i * RING + k, i * RING + k2, (i + 1) * RING + k2, (i + 1) * RING + k))
faces.append(tuple(range(RING)))
faces.append(tuple(range(SEG * RING, (SEG + 1) * RING)))
sh = add_mesh("shaft", verts, faces, horn, smooth=True)

for ob in (vo, vi, sh):
    ob.cycles_visibility.shadow = False
reflector((-3.4, -4.6, 1.6), (1.0, 3.4), 10.0, target=(0, 0, 0.8))
reflector((4.6, -2.6, 1.6), (0.8, 3.2), 6.0, target=(0, 0, 0.8))
stage(elev=30, lens=80, light=800, light_size=3.0, light_height=6.0,
      fill=0.06, glossy_fill=0.22, front_fill=0.8)
render(out)
