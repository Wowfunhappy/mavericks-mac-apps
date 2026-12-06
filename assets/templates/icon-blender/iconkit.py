# iconkit.py - helpers for OS X 10.9-style icon scenes rendered with blender279-cli (Blender 2.79, Cycles, Python 3.5).
#
# A scene script does:
#     import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
#     from iconkit import *
#     out, size, samples = begin()          # blender279-cli --python scene.py -- out.png [size] [samples]
#     ... build objects sitting on z = 0 ...
#     stage(elev=52, lens=70)               # top light, world fill, shadow catcher, camera fitted to the objects
#     render(out)
import bpy, bmesh, sys, math, time, random
from mathutils import Vector, Matrix, Euler
from bpy_extras.object_utils import world_to_camera_view

scene = bpy.context.scene
_subjects = []          # objects the camera is fitted to


# ---------------------------------------------------------------- setup / render

def begin(default_size=1024, default_samples=300):
    """Empty the scene, configure Cycles for a transparent RGBA still, return (out, size, samples)."""
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = argv[0] if len(argv) > 0 else "out.png"
    size = int(argv[1]) if len(argv) > 1 else default_size
    samples = int(argv[2]) if len(argv) > 2 else default_samples
    for o in list(scene.objects):
        scene.objects.unlink(o)
        bpy.data.objects.remove(o)
    r = scene.render
    r.engine = 'CYCLES'
    r.resolution_x = r.resolution_y = size
    r.resolution_percentage = 100
    r.image_settings.file_format = 'PNG'
    r.image_settings.color_mode = 'RGBA'
    r.image_settings.color_depth = '8'
    r.tile_x = r.tile_y = 64
    c = scene.cycles
    c.samples = samples
    c.film_transparent = True
    c.sample_clamp_indirect = 3.0
    c.caustics_reflective = False
    c.caustics_refractive = False
    c.blur_glossy = 0.5
    c.max_bounces = 8
    c.transparent_max_bounces = 12
    c.filter_width = 1.5
    r.layers[0].cycles.use_denoising = True
    scene.view_settings.view_transform = 'Default'
    scene.view_settings.look = 'None'
    return out, size, samples


def finish_shadow(path, reach=0.016, band=0.02):
    """Shape the shadow of a saved PNG the way a system icon's is: a tight, dark contact shadow that
    hugs the object and is gone within a few percent of the frame, so it never ends in a cut at the
    frame edge. The object itself (solid pixels) is untouched. reach is the blur radius, as a fraction
    of the frame, of the zone round the object where shadow survives; band is a final ramp to zero
    along each frame edge."""
    import numpy
    img = bpy.data.images.load(path)
    w, h = img.size
    px = numpy.array(img.pixels[:], dtype=numpy.float32).reshape(h, w, 4)
    alpha = px[:, :, 3]
    solid = numpy.clip((alpha - 0.85) / 0.1, 0.0, 1.0)

    def box_blur(a, r, axis):
        pad = [(0, 0), (0, 0)]
        pad[axis] = (r + 1, r)
        c = numpy.cumsum(numpy.pad(a, pad, mode='edge'), axis=axis, dtype=numpy.float64)
        n = a.shape[axis]
        hi = numpy.take(c, numpy.arange(2 * r + 1, 2 * r + 1 + n), axis=axis)
        lo = numpy.take(c, numpy.arange(0, n), axis=axis)
        return ((hi - lo) / (2 * r + 1)).astype(numpy.float32)

    near = solid
    r = max(1, int(round(reach * w)))
    for _ in range(3):                      # three box blurs approximate a Gaussian
        near = box_blur(box_blur(near, r, 0), r, 1)
    t = numpy.clip((near - 0.02) / 0.38, 0.0, 1.0)
    keep = t * t * (3.0 - 2.0 * t)
    alpha *= solid + (1.0 - solid) * keep

    def edge_ramp(n):
        d = numpy.minimum(numpy.arange(n) + 0.5, n - numpy.arange(n) - 0.5) / (band * n)
        e = numpy.clip(d, 0.0, 1.0)
        return e * e * (3.0 - 2.0 * e)
    alpha *= numpy.outer(edge_ramp(h), edge_ramp(w))
    px[:, :, 3] = alpha
    img.pixels = px.ravel().tolist()
    img.save()
    bpy.data.images.remove(img)


def render(out, shadow_reach=0.016):
    scene.render.filepath = out
    t = time.time()
    bpy.ops.render.render(write_still=True)
    print("RENDER SECONDS %.1f" % (time.time() - t))
    finish_shadow(bpy.path.abspath(out), shadow_reach)


# ---------------------------------------------------------------- materials

def node(mat, kind, **props):
    """Add a shader node; keyword arguments set node properties, and i_<Name>=value sets input defaults
    (underscores stand for spaces)."""
    n = mat.node_tree.nodes.new(kind)
    for k, v in props.items():
        if k.startswith("i_"):
            n.inputs[k[2:].replace("_", " ")].default_value = v
        else:
            setattr(n, k, v)
    return n


def link(mat, a, b):
    mat.node_tree.links.new(a, b)


def rgba(c):
    return (c[0], c[1], c[2], 1.0) if len(c) == 3 else tuple(c)


def hexc(h):
    """'#rrggbb' (sRGB) -> linear RGBA tuple."""
    h = h.lstrip("#")
    def lin(v):
        v /= 255.0
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return (lin(int(h[0:2], 16)), lin(int(h[2:4], 16)), lin(int(h[4:6], 16)), 1.0)


def principled(name, color=(0.8, 0.8, 0.8), **inputs):
    """Material with a Principled BSDF. Returns (material, bsdf node). Keyword arguments are input
    defaults with underscores for spaces, e.g. Roughness=0.4, Clearcoat_Roughness=0.1."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nodes = m.node_tree.nodes
    nodes.remove(nodes.get("Diffuse BSDF"))
    p = nodes.new("ShaderNodeBsdfPrincipled")
    p.inputs["Base Color"].default_value = rgba(color)
    for k, v in inputs.items():
        p.inputs[k.replace("_", " ")].default_value = v
    link(m, p.outputs["BSDF"], nodes["Material Output"].inputs["Surface"])
    return m, p


def ramp(mat, fac, stops):
    """Color ramp fed by socket fac; stops is [(position, color), ...]. Returns the Color output."""
    r = node(mat, "ShaderNodeValToRGB")
    els = r.color_ramp.elements
    while len(els) < len(stops):
        els.new(0.5)
    for e, (pos, col) in zip(els, stops):
        e.position = pos
        e.color = rgba(col)
    link(mat, fac, r.inputs["Fac"])
    return r.outputs["Color"]


def math_node(mat, op, a, b=None):
    """Math node; a and b are sockets or numbers. Returns the Value output."""
    n = node(mat, "ShaderNodeMath", operation=op)
    for i, v in enumerate((a, b)):
        if v is None:
            continue
        if isinstance(v, (int, float)):
            n.inputs[i].default_value = v
        else:
            link(mat, v, n.inputs[i])
    return n.outputs["Value"]


def mix(mat, fac, c1, c2, blend='MIX'):
    """MixRGB; fac/c1/c2 are sockets or constants. Returns the Color output."""
    n = node(mat, "ShaderNodeMixRGB", blend_type=blend)
    for key, v in (("Fac", fac), ("Color1", c1), ("Color2", c2)):
        if hasattr(v, "is_linked"):
            link(mat, v, n.inputs[key])
        elif key == "Fac":
            n.inputs[key].default_value = v
        else:
            n.inputs[key].default_value = rgba(v)
    return n.outputs["Color"]


def coords(mat, kind="Object", scale=(1, 1, 1), rotation=(0, 0, 0), translation=(0, 0, 0)):
    """Texture coordinate (Object, Generated or UV) through a Mapping node. Returns the Vector output."""
    tc = node(mat, "ShaderNodeTexCoord")
    mp = node(mat, "ShaderNodeMapping")
    mp.vector_type = 'POINT'
    mp.scale = scale
    mp.rotation = rotation
    mp.translation = translation
    link(mat, tc.outputs[kind], mp.inputs["Vector"])
    return mp.outputs["Vector"]


def bump(mat, bsdf, height, strength=0.2, distance=0.02):
    b = node(mat, "ShaderNodeBump")
    b.inputs["Strength"].default_value = strength
    b.inputs["Distance"].default_value = distance
    link(mat, height, b.inputs["Height"])
    link(mat, b.outputs["Normal"], bsdf.inputs["Normal"])


def wood(name, dark, light, grain_axis='X', scale=1.0, roughness=0.35, clearcoat=0.4, figure=0.3):
    """Procedural plank wood in object space with the grain running along grain_axis: fine streaks
    stretched along the grain, plus a share (figure) of broad growth-ring bands."""
    m, p = principled(name, light, Roughness=roughness, Clearcoat=clearcoat, Clearcoat_Roughness=0.12)

    def stretched(along, across):
        return {'X': (along, across, across), 'Y': (across, along, across), 'Z': (across, across, along)}[grain_axis]

    streaks = node(m, "ShaderNodeTexNoise")
    streaks.inputs["Scale"].default_value = 1.0
    streaks.inputs["Detail"].default_value = 6.0
    streaks.inputs["Distortion"].default_value = 0.6
    link(m, coords(m, "Object", scale=stretched(0.5 * scale, 34.0 * scale), translation=(3.1, 1.7, 2.3)), streaks.inputs["Vector"])
    rings = node(m, "ShaderNodeTexWave", wave_type='RINGS')
    rings.inputs["Scale"].default_value = 2.2
    rings.inputs["Distortion"].default_value = 2.5
    rings.inputs["Detail"].default_value = 2.0
    link(m, coords(m, "Object", scale=stretched(0.12 * scale, 1.5 * scale), translation=(0.4, 2.9, 1.3)), rings.inputs["Vector"])
    fac = math_node(m, 'ADD', math_node(m, 'MULTIPLY', streaks.outputs["Fac"], 1.0 - figure),
                    math_node(m, 'MULTIPLY', rings.outputs["Fac"], figure))
    mid = tuple((d + l) / 2.0 for d, l in zip(dark, light))
    link(m, ramp(m, fac, [(0.3, dark), (0.5, mid), (0.68, light)]), p.inputs["Base Color"])
    bump(m, p, streaks.outputs["Fac"], strength=0.06, distance=0.01)
    return m


def noisy(name, color, amount=0.15, scale=40.0, bump_strength=0.1, **inputs):
    """Principled material whose colour is mottled by fine noise that also drives a bump (paper, leather, card)."""
    m, p = principled(name, color, **inputs)
    n = node(m, "ShaderNodeTexNoise")
    n.inputs["Scale"].default_value = scale
    n.inputs["Detail"].default_value = 3.0
    link(m, coords(m, "Object"), n.inputs["Vector"])
    shade = ramp(m, n.outputs["Fac"], [(0.3, (1 - amount,) * 3), (0.7, (1, 1, 1))])
    link(m, mix(m, 1.0, color, shade, 'MULTIPLY'), p.inputs["Base Color"])
    if bump_strength:
        bump(m, p, n.outputs["Fac"], strength=bump_strength, distance=0.01)
    return m, p


def glass(name, color=(1, 1, 1), ior=1.5, roughness=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nodes = m.node_tree.nodes
    nodes.remove(nodes.get("Diffuse BSDF"))
    g = nodes.new("ShaderNodeBsdfGlass")
    g.inputs["Color"].default_value = rgba(color)
    g.inputs["IOR"].default_value = ior
    g.inputs["Roughness"].default_value = roughness
    link(m, g.outputs["BSDF"], nodes["Material Output"].inputs["Surface"])
    return m


# ---------------------------------------------------------------- geometry

def add_mesh(name, verts, faces, mat=None, smooth=False, subject=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.update(calc_edges=True)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    scene.objects.link(ob)
    if mat:
        me.materials.append(mat)
    if smooth:
        for poly in me.polygons:
            poly.use_smooth = True
    if subject:
        _subjects.append(ob)
    return ob


def place(ob, loc=None, rot=None):
    if loc is not None:
        ob.location = loc
    if rot is not None:
        ob.rotation_euler = rot
    return ob


def parent(children, parent_ob):
    for ch in children:
        ch.parent = parent_ob


def empty(name, loc=(0, 0, 0), rot=(0, 0, 0)):
    e = bpy.data.objects.new(name, None)
    scene.objects.link(e)
    e.location = loc
    e.rotation_euler = rot
    return e


def bevel(ob, width, segments=4):
    b = ob.modifiers.new("bevel", 'BEVEL')
    b.width = width
    b.segments = segments
    b.limit_method = 'ANGLE'
    b.angle_limit = math.radians(40)
    return ob


def subsurf(ob, levels=2):
    s = ob.modifiers.new("subsurf", 'SUBSURF')
    s.levels = levels
    s.render_levels = levels
    return ob


def solidify(ob, thickness, offset=-1.0):
    s = ob.modifiers.new("solid", 'SOLIDIFY')
    s.thickness = thickness
    s.offset = offset
    return ob


def box(name, size, center, mat=None, bevel_width=0.0, segments=4, rot=None):
    """Axis-aligned box with real dimensions in the mesh (object scale stays 1), origin at its centre."""
    sx, sy, sz = [s / 2.0 for s in size]
    v = [(-sx, -sy, -sz), (sx, -sy, -sz), (sx, sy, -sz), (-sx, sy, -sz),
         (-sx, -sy, sz), (sx, -sy, sz), (sx, sy, sz), (-sx, sy, sz)]
    f = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    ob = add_mesh(name, v, f, mat)
    place(ob, center, rot)
    if bevel_width:
        bevel(ob, bevel_width, segments)
    return ob


def lathe(name, profile, mat=None, steps=48, smooth=True, axis='Z', close_ends=True):
    """Surface of revolution from profile [(radius, height), ...] around Z (or along X when axis='X')."""
    verts, faces = [], []
    n = len(profile)
    for (r, h) in profile:
        for s in range(steps):
            a = 2 * math.pi * s / steps
            if axis == 'Z':
                verts.append((r * math.cos(a), r * math.sin(a), h))
            else:
                verts.append((h, r * math.cos(a), r * math.sin(a)))
    for i in range(n - 1):
        for s in range(steps):
            t = (s + 1) % steps
            faces.append((i * steps + s, i * steps + t, (i + 1) * steps + t, (i + 1) * steps + s))
    if close_ends:
        faces.append(tuple(reversed(range(steps))))
        faces.append(tuple(range((n - 1) * steps, n * steps)))
    return add_mesh(name, verts, faces, mat, smooth=smooth)


def grid(name, nx, ny, fn, mat=None, smooth=True):
    """Grid mesh of (nx+1) x (ny+1) vertices; fn(u, v) -> (x, y, z) for u, v in 0..1. UVs are (u, v)."""
    verts = [fn(i / float(nx), j / float(ny)) for j in range(ny + 1) for i in range(nx + 1)]
    faces = [(j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i)
             for j in range(ny) for i in range(nx)]
    ob = add_mesh(name, verts, faces, mat, smooth=smooth)
    me = ob.data
    me.uv_textures.new("uv")
    uvl = me.uv_layers[0].data
    for poly in me.polygons:
        for li in poly.loop_indices:
            vi = me.loops[li].vertex_index
            uvl[li].uv = ((vi % (nx + 1)) / float(nx), (vi // (nx + 1)) / float(ny))
    return ob


# ---------------------------------------------------------------- squiggles (unreadable handwriting)

def scribble_line(length, height, rng, word=(0.18, 0.42), gap=0.09):
    """One line of fake handwriting: a list of 2D polylines (words) spanning 0..length, about +-height/2 tall."""
    words, x = [], 0.0
    while x < length - height:
        wlen = min(rng.uniform(word[0], word[1]) * length, length - x)
        pts, px, up = [], x, True
        step = height * 0.24
        while px < x + wlen:
            tall = 1.7 if rng.random() < 0.18 else 1.0
            y = (height * 0.5 * tall * rng.uniform(0.35, 1.0)) if up else (-height * 0.5 * rng.uniform(0.5, 1.0))
            pts.append((px + rng.uniform(-0.15, 0.15) * step, y))
            px += step * rng.uniform(0.8, 1.2)
            up = not up
        if len(pts) >= 3:
            words.append(pts)
        x += wlen + gap * length
    return words


def strokes(name, polylines, origin, xdir, ydir, thickness, mat, lift=0.002, smooth_curve=True, flat=0.35):
    """Draw 2D polylines as raised ink strokes on the plane through origin spanned by xdir and ydir.
    Polylines of 3-tuples are taken as points in that frame with z along the plane normal."""
    o, xd, yd = Vector(origin), Vector(xdir).normalized(), Vector(ydir).normalized()
    nrm = xd.cross(yd)
    cu = bpy.data.curves.new(name, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = thickness / 2.0
    cu.bevel_resolution = 2
    cu.fill_mode = 'FULL'
    cu.resolution_u = 6
    for pl in polylines:
        if smooth_curve and len(pl) >= 3:
            sp = cu.splines.new('NURBS')
            sp.points.add(len(pl) - 1)
            sp.order_u = 3
            sp.use_endpoint_u = True
        else:
            sp = cu.splines.new('POLY')
            sp.points.add(len(pl) - 1)
        for pt, xy in zip(sp.points, pl):
            pt.co = (xy[0], xy[1], xy[2] if len(xy) > 2 else 0.0, 1.0)
    ob = bpy.data.objects.new(name, cu)
    scene.objects.link(ob)
    ob.matrix_world = Matrix((
        (xd.x, yd.x, nrm.x * flat, o.x + nrm.x * lift),
        (xd.y, yd.y, nrm.y * flat, o.y + nrm.y * lift),
        (xd.z, yd.z, nrm.z * flat, o.z + nrm.z * lift),
        (0, 0, 0, 1)))
    cu.materials.append(mat)
    _subjects.append(ob)
    return ob


# ---------------------------------------------------------------- stage: light, catcher, camera

def top_light(strength=600.0, size=3.0, height=6.0, offset=(0.0, 0.0), color=(1.0, 0.98, 0.95)):
    """One square area lamp looking straight down. A smaller size gives a tighter, darker shadow
    close under the object; a larger one spreads the shadow wide and thin."""
    la = bpy.data.lamps.new("key", 'AREA')
    la.size = size
    la.use_nodes = True
    em = la.node_tree.nodes["Emission"]
    em.inputs["Strength"].default_value = strength
    em.inputs["Color"].default_value = rgba(color)
    ob = bpy.data.objects.new("key", la)
    scene.objects.link(ob)
    ob.location = (offset[0], offset[1], height)
    return ob


def fill_light(strength=1.0, elev=35.0, azim=0.0, glossy=False):
    """Shadowless sun shining from the camera side to lift the faces the top light misses. It adds no
    shadow of its own, so the ground shadow comes from the top light alone."""
    la = bpy.data.lamps.new("fill", 'SUN')
    la.use_nodes = True
    la.node_tree.nodes["Emission"].inputs["Strength"].default_value = strength
    la.cycles.cast_shadow = False
    ob = bpy.data.objects.new("fill", la)
    scene.objects.link(ob)
    e, a = math.radians(elev), math.radians(azim)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    ob.location = d * 10
    ob.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    ob.cycles_visibility.glossy = glossy
    return ob


def reflector(location, size=(1.0, 3.0), strength=3.0, target=(0, 0, 1)):
    """Glowing card that only glossy rays see: it paints a highlight on glass and polish without
    lighting anything or casting a shadow."""
    w, h = size[0] / 2.0, size[1] / 2.0
    ob = add_mesh("reflector", [(-w, -h, 0), (w, -h, 0), (w, h, 0), (-w, h, 0)], [(0, 1, 2, 3)], subject=False)
    m = bpy.data.materials.new("reflector")
    m.use_nodes = True
    nodes = m.node_tree.nodes
    nodes.remove(nodes.get("Diffuse BSDF"))
    em = nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = strength
    m.node_tree.links.new(em.outputs["Emission"], nodes["Material Output"].inputs["Surface"])
    ob.data.materials.append(m)
    ob.location = location
    ob.rotation_euler = (Vector(target) - Vector(location)).to_track_quat('-Z', 'Z').to_euler()
    v = ob.cycles_visibility
    v.camera = v.diffuse = v.shadow = v.transmission = v.scatter = False
    return ob


def world_fill(strength=0.5, color=(1, 1, 1), camera_strength=None):
    """Uniform ambient light. camera_strength, when given, is what glossy and transmission rays see instead
    (a brighter value keeps glass and polished surfaces from going grey)."""
    w = bpy.data.worlds.new("world")
    scene.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = rgba(color)
    bg.inputs["Strength"].default_value = strength
    if camera_strength is not None:
        lp = w.node_tree.nodes.new("ShaderNodeLightPath")
        mx = w.node_tree.nodes.new("ShaderNodeMath")
        mx.operation = 'MULTIPLY'
        mx.inputs[1].default_value = camera_strength - strength
        ad = w.node_tree.nodes.new("ShaderNodeMath")
        ad.operation = 'ADD'
        ad.inputs[1].default_value = strength
        mxx = w.node_tree.nodes.new("ShaderNodeMath")
        mxx.operation = 'MAXIMUM'
        w.node_tree.links.new(lp.outputs["Is Glossy Ray"], mxx.inputs[0])
        w.node_tree.links.new(lp.outputs["Is Transmission Ray"], mxx.inputs[1])
        w.node_tree.links.new(mxx.outputs[0], mx.inputs[0])
        w.node_tree.links.new(mx.outputs[0], ad.inputs[0])
        w.node_tree.links.new(ad.outputs[0], bg.inputs["Strength"])
    return w


def shadow_catcher(z=0.0, radius=30.0):
    bpy.ops.mesh.primitive_plane_add(radius=radius, location=(0, 0, z))
    g = bpy.context.object
    g.name = "catcher"
    g.cycles.is_shadow_catcher = True
    return g


def _world_points(objs, limit=6000):
    pts = []
    for ob in objs:
        if ob.type not in ('MESH', 'CURVE'):
            continue
        me = ob.to_mesh(scene, True, 'PREVIEW')
        mw = ob.matrix_world
        vs = me.vertices
        stride = max(1, len(vs) // limit)
        pts.extend(mw * vs[i].co for i in range(0, len(vs), stride))
        bpy.data.meshes.remove(me)
    return pts


def fit_camera(elev=52.0, azim=0.0, lens=70.0, top=0.03, bottom=0.04, side=0.03, objs=None):
    """Perspective camera looking at the subjects from elev degrees above the desk, azim degrees round
    from the front (-Y), moved and shifted so the subjects fill the square frame the way a system icon
    does: top, bottom and side are the clear space left at those edges, as fractions of the frame.
    The object sits almost on the bottom edge; render() then trims its shadow to a tight contact shadow."""
    scene.update()
    pts = _world_points(objs or _subjects)
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    center = (lo + hi) / 2.0
    e, a = math.radians(elev), math.radians(azim)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    cd = bpy.data.cameras.new("cam")
    cd.lens = lens
    cd.clip_end = 500
    cam = bpy.data.objects.new("cam", cd)
    scene.objects.link(cam)
    scene.camera = cam
    cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    dist = 12.0
    for _ in range(8):
        cam.location = center + d * dist
        scene.update()
        # Projected with zero shift: world_to_camera_view mishandles lens shift in this Blender.
        ndc = [world_to_camera_view(scene, cam, p) for p in pts]
        x0, x1 = min(n.x for n in ndc), max(n.x for n in ndc)
        y0, y1 = min(n.y for n in ndc), max(n.y for n in ndc)
        dist *= max((x1 - x0) / (1.0 - 2.0 * side), (y1 - y0) / (1.0 - top - bottom))
    cd.shift_x = (x0 + x1) / 2.0 - 0.5
    cd.shift_y = y0 - bottom               # the object rests on the bottom margin, like an icon on the Dock's shelf
    print("CAMERA dist %.2f frame x %.3f..%.3f y %.3f..%.3f" % (dist, x0, x1, y0, y1))
    return cam


def stage(elev=52.0, azim=0.0, lens=70.0, top=0.03, bottom=0.04, side=0.03,
          light=600.0, light_size=3.0, light_height=6.0, light_offset=(0.0, 0.0),
          fill=0.5, glossy_fill=None, front_fill=0.0, front_elev=35.0, front_azim=0.0):
    top_light(light, light_size, light_height, light_offset)
    if front_fill:
        fill_light(front_fill, front_elev, front_azim)
    world_fill(fill, camera_strength=glossy_fill)
    shadow_catcher()
    return fit_camera(elev, azim, lens, top, bottom, side)
