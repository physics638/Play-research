"""AGAIN v11.0 — Blender 5.3 Cycles Dark Gothic Pilgrim Atlas.
Renders `assets/textures/pilgrim.png` (1600x800, 4x2 grid of 400x400 cells) using AgX High Contrast,
dramatic moonlight rim lighting, and high-detail cloth/bone bump textures.

Grid Layout (cell = 400x400, facing RIGHT):
  Row 0: (0,0) Pointed Hooded Head + Cracked Bone Half-Mask + Ember Eye Slits
         (1,0) Slender Layered Tattered Cloak Torso
         (2,0) Draped Cloak Sleeve Arm
         (3,0) Slender Shadow Leg & Boot
  Row 1: (0,1) Frayed Multi-Strand Cloak Tail / Scarf
         (1,1) Flowing Outer Mantle Cape
         (2,1) Gothic Wrought-Iron Ember Lantern
         (3,1) Hollow Standing-Wave Husk Shell
"""
import bpy as b
import math
import random
from pathlib import Path
from math import pi, sin, cos
from mathutils import Vector

root = Path(__file__).resolve().parent
s = b.context.scene
r = s.render
r.engine = 'CYCLES'
s.cycles.samples = 14
s.cycles.use_denoising = True
s.cycles.max_bounces = 4
r.film_transparent = True
r.image_settings.file_format = 'PNG'
r.image_settings.color_mode = 'RGBA'
r.resolution_percentage = 100
b.context.preferences.filepaths.save_version = 0
s.view_settings.view_transform = 'AgX'
s.view_settings.look = 'AgX - High Contrast'
s.world.use_nodes = True
s.world.node_tree.nodes['Background'].inputs[0].default_value = (0.06, 0.08, 0.12, 1.0)
s.world.node_tree.nodes['Background'].inputs[1].default_value = 0.65

def vec(x, y, z):
    return (x * 0.01, -z * 0.01, -y * 0.01)

def mat(name, hex_col, rough=0.82, metal=0.0, tex_scale=0.0, bump_str=0.45, emit=0.0):
    m = b.data.materials.new(name)
    m.use_nodes = True
    nodes = m.node_tree.nodes
    link = m.node_tree.links.new
    p = nodes.get('Principled BSDF')
    c = [(i / 255.0) ** 2.2 for i in bytes.fromhex(hex_col)] + [1.0]
    p.inputs['Base Color'].default_value = c
    p.inputs['Roughness'].default_value = rough
    p.inputs['Metallic'].default_value = metal
    if emit > 0.0:
        p.inputs['Emission Color'].default_value = c
        p.inputs['Emission Strength'].default_value = emit
    if tex_scale > 0.0:
        coord = nodes.new('ShaderNodeTexCoord')
        n = nodes.new('ShaderNodeTexNoise')
        n.inputs['Scale'].default_value = tex_scale
        n.inputs['Detail'].default_value = 7
        n.inputs['Roughness'].default_value = 0.78
        link(coord.outputs['Object'], n.inputs[0])
        ramp = nodes.new('ShaderNodeValToRGB')
        ramp.color_ramp.elements[0].position = 0.24
        ramp.color_ramp.elements[1].position = 0.80
        ramp.color_ramp.elements[0].color = [0.42 * t for t in c[:3]] + [1.0]
        ramp.color_ramp.elements[1].color = [min(1.0, 1.15 * t) for t in c[:3]] + [1.0]
        link(n.outputs[0], ramp.inputs[0])
        link(ramp.outputs[0], p.inputs['Base Color'])
        bump = nodes.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value = bump_str
        bump.inputs['Distance'].default_value = 0.028
        link(n.outputs[0], bump.inputs['Height'])
        link(bump.outputs[0], p.inputs['Normal'])
    return m

def finish(o, m, smooth=True, bevel=0.0):
    o.data.materials.append(m)
    if smooth and hasattr(o.data, 'polygons'):
        for poly in o.data.polygons:
            poly.use_smooth = True
    if bevel > 0.0:
        mod = o.modifiers.new('Bevel', 'BEVEL')
        mod.width = bevel * 0.01
        mod.segments = 2
    return o

def mesh(name, v, f, m, smooth=True, solidify=0.0):
    me = b.data.meshes.new(name)
    me.from_pydata(v, [], f)
    me.update()
    o = b.data.objects.new(name, me)
    s.collection.objects.link(o)
    if solidify > 0.0:
        mod = o.modifiers.new('Solid', 'SOLIDIFY')
        mod.thickness = solidify * 0.01
    return finish(o, m, smooth)

def box(x, y, z, w, h, d, m, bev=1.5, rx=0.0, ry=0.0, rz=0.0):
    b.ops.mesh.primitive_cube_add(size=1, location=vec(x, y, z))
    o = b.context.object
    o.dimensions = (w * 0.01, d * 0.01, h * 0.01)
    b.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.rotation_euler = (rx, ry, rz)
    return finish(o, m, False, bev)

def cyl(x, y, z, r1, r2, h, m, verts=20, rx=0.0, ry=0.0, rz=0.0):
    b.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1 * 0.01, radius2=r2 * 0.01, depth=h * 0.01, location=vec(x, y, z), rotation=(rx, ry, rz))
    return finish(b.context.object, m, True)

def sphere(x, y, z, rx, ry, rz, m, segs=28, rings=18):
    b.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, location=vec(x, y, z))
    o = b.context.object
    o.scale = (rx * 0.01, rz * 0.01, ry * 0.01)
    return finish(o, m, True)

def tube(pts, rad, m, closed=False):
    cv = b.data.curves.new('Tube', 'CURVE')
    cv.dimensions = '3D'
    cv.bevel_depth = rad * 0.01
    cv.bevel_resolution = 4
    line = cv.splines.new('POLY')
    line.points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        line.points[i].co = (*vec(*p), 1.0)
    line.use_cyclic_u = closed
    o = b.data.objects.new('TubeObj', cv)
    s.collection.objects.link(o)
    return finish(o, m, True)

def cell(col, row):
    return (col * 400.0 + 200.0, row * 400.0 + 200.0)

def setup():
    random.seed(1101)
    b.ops.object.select_all(action='SELECT')
    b.ops.object.delete(use_global=False)
    W, H = 1600, 800
    r.resolution_x = W
    r.resolution_y = H
    b.ops.object.camera_add(location=vec(W * 0.5, H * 0.5, 3000.0), rotation=(pi * 0.5, 0.0, 0.0))
    s.camera = b.context.object
    s.camera.data.type = 'ORTHO'
    s.camera.data.ortho_scale = max(W, H) * 0.01

    def area(x, y, z, power, size, col):
        b.ops.object.light_add(type='AREA', location=vec(x * W, y * H, z * W))
        o = b.context.object
        o.data.energy = power
        o.data.shape = 'DISK'
        o.data.size = size * W * 0.01
        o.data.color = col
        o.rotation_euler = (Vector(vec(W * 0.5, H * 0.5, 0.0)) - o.location).to_track_quat('-Z', 'Y').to_euler()

    # Dramatic cool moonlight rim from top-right + subtle warm candle fill + crisp dark contrast
    area(0.76, -0.22, 0.28, 3900.0, 0.34, (0.86, 0.90, 1.00))
    area(0.28, -0.18, -0.20, 2600.0, 0.28, (0.76, 0.84, 0.98))
    area(0.14, 0.36, 0.48, 1200.0, 0.44, (0.48, 0.56, 0.68))
    area(0.60, 0.56, 0.56, 820.0, 0.65, (1.00, 0.84, 0.66))

def build_pilgrim_atlas():
    setup()

    cowl = mat('CowlFabric', '232930', 0.88, 0.02, 22.0, 0.58)
    cloak = mat('CloakNeutral', 'bab6ae', 0.86, 0.02, 20.0, 0.55)
    void_m = mat('ShadowVoid', '060709', 0.96, 0.0, 0.0, 0.0)
    bone = mat('CarvedBone', 'd6cec0', 0.52, 0.04, 18.0, 0.36)
    crack_m = mat('BoneCrack', '1b1918', 0.85, 0.0, 0.0, 0.0)
    ember_eye = mat('EmberEye', 'f2cf8a', 0.20, 0.0, 0.0, 0.0, 3.8)
    ember_coal = mat('EmberCoal', 'f09a42', 0.22, 0.0, 0.0, 0.0, 5.2)
    iron = mat('WroughtIron', '22272f', 0.38, 0.86, 16.0, 0.42)
    brass = mat('AgedBrass', 'c49852', 0.28, 0.84, 10.0, 0.25)
    boot = mat('ShadowBoot', '171b22', 0.64, 0.08, 16.0, 0.38)

    # ── (0,0) Sleek Gothic Pointed Hooded Head & Carved Bone Half-Mask ─────
    cx, cy = cell(0, 0)
    # Build spine from wide flared front cowl brim back to graceful drooping peak
    spine = []
    steps_h = 26
    for j in range(steps_h + 1):
        t = j / steps_h  # 0.0 = front brow/collar opening, 1.0 = sharp curved peak
        sx = cx + 62.0 - t * 204.0 - 18.0 * sin(t * pi * 0.85)
        sy = cy + 10.0 - 52.0 * sin(t * pi * 0.62) + 34.0 * (t ** 2.4)
        # Wide rounded dome near front tapering elegantly to a sharp medieval point
        if t < 0.12:
            r_in = 84.0 + 10.0 * sin((t / 0.12) * pi * 0.5)
        else:
            u = (t - 0.12) / 0.88
            r_in = 94.0 * ((1.0 - u) ** 1.18) + 2.5
        rz = r_in * 0.86
        spine.append((sx, sy, r_in, rz))

    segs_h = 28
    hv, hf = [], []
    for j in range(steps_h + 1):
        sx, sy, r_in, rz = spine[j]
        p_prev = spine[max(0, j - 1)]
        p_next = spine[min(steps_h, j + 1)]
        tx = p_next[0] - p_prev[0]
        ty = p_next[1] - p_prev[1]
        tlen = max(1e-5, math.hypot(tx, ty))
        tx /= tlen
        ty /= tlen
        px_n, py_n = -ty, tx
        for i in range(segs_h):
            ang = i * (2.0 * pi / segs_h)
            ca = cos(ang)
            sa = sin(ang)
            # Slight downward cheek/drape flare on lower front half of cowl
            drape = 1.0 + (0.20 if ca < 0.0 else 0.0) * (1.0 - j / steps_h) ** 2
            vx = sx + px_n * ca * r_in * drape
            vy = sy + py_n * ca * r_in * drape
            vz = sa * rz
            hv.append(vec(vx, vy, vz))
    for j in range(steps_h):
        for i in range(segs_h):
            a = j * segs_h + i
            b_i = j * segs_h + (i + 1) % segs_h
            c_i = (j + 1) * segs_h + (i + 1) % segs_h
            d_i = (j + 1) * segs_h + i
            hf.append([a, b_i, c_i, d_i])
    mesh('GothicHood', hv, hf, cowl, True)

    # Pitch-black inner face cavity slightly recessed inside hood opening
    sphere(cx + 46.0, cy + 16.0, 6.0, 42.0, 74.0, 66.0, void_m)
    # Recessed weathered ivory bone half-mask turned 3/4 toward right
    sphere(cx + 66.0, cy + 20.0, 32.0, 26.0, 48.0, 36.0, bone)
    sphere(cx + 70.0, cy + 52.0, 30.0, 17.0, 20.0, 20.0, bone)
    # Subtle hairline crack strictly INSIDE the bone mask face (never sticking past edge!)
    tube([
        (cx + 64.0, cy + 2.0, 60.0),
        (cx + 68.0, cy + 18.0, 62.0),
        (cx + 63.0, cy + 36.0, 61.0),
        (cx + 67.0, cy + 52.0, 56.0),
    ], 1.7, crack_m)
    # Deep narrow horizontal eye socket + glowing amber ember slit nested cleanly inside mask
    box(cx + 76.0, cy + 16.0, 54.0, 22.0, 9.0, 16.0, void_m, 0.8, rz=-0.06)
    box(cx + 78.0, cy + 16.0, 63.0, 13.0, 3.8, 8.0, ember_eye, 0.4, rz=-0.06)
    # Smoothly integrated cowl upper brow ridge (no protruding bulb)
    sphere(cx + 48.0, cy - 16.0, 12.0, 34.0, 26.0, 56.0, cowl)
    # Neck shadow drape connecting smoothly down to torso shoulders
    cyl(cx + 12.0, cy + 78.0, -4.0, 72.0, 56.0, 66.0, cowl, 20)

    # ── (1,0) Slender Layered Tattered Cloak Torso ─────────────────────────
    cx, cy = cell(1, 0)
    rows_c, segs_c = 12, 22
    cv, cf = [], []
    for j in range(rows_c + 1):
        t = j / rows_c
        w_x = 38.0 + t * 50.0
        w_z = 34.0 + t * 38.0
        for i in range(segs_c):
            ang = i * (2.0 * pi / segs_c)
            pleat = 1.0 + 0.14 * sin(ang * 6.0) * t
            tat = (28.0 * abs(sin(ang * 4.5)) + 16.0 * (i % 2)) * (t ** 3)
            px = cx + cos(ang) * w_x * pleat
            py = cy - 122.0 + t * 252.0 - tat
            pz = sin(ang) * w_z * pleat
            cv.append(vec(px, py, pz))
    for j in range(rows_c):
        for i in range(segs_c):
            a = j * segs_c + i
            b_i = j * segs_c + (i + 1) % segs_c
            c_i = (j + 1) * segs_c + (i + 1) % segs_c
            d_i = (j + 1) * segs_c + i
            cf.append([a, b_i, c_i, d_i])
    mesh('TatteredCloak', cv, cf, cloak, True, 5.0)
    # Dark weathered shoulder mantle collar (clean, no clipping belt)
    cyl(cx, cy - 86.0, 4.0, 68.0, 42.0, 88.0, cowl, 18)
    box(cx + 18.0, cy - 92.0, 52.0, 24.0, 20.0, 10.0, brass, 2.0, ry=pi / 4.0)
    sphere(cx + 18.0, cy - 92.0, 58.0, 7.0, 7.0, 5.0, void_m)

    # ── (2,0) Draped Cloak Sleeve Arm ──────────────────────────────────────
    cx, cy = cell(2, 0)
    cyl(cx, cy - 18.0, 0.0, 32.0, 22.0, 165.0, cloak, 14)
    cyl(cx, cy + 56.0, 4.0, 24.0, 36.0, 52.0, cowl, 14)
    sphere(cx + 4.0, cy + 88.0, 6.0, 14.0, 22.0, 14.0, boot)

    # ── (3,0) Slender Shadow Leg & Boot ────────────────────────────────────
    cx, cy = cell(3, 0)
    cyl(cx - 4.0, cy - 14.0, 0.0, 16.0, 24.0, 186.0, boot, 14)
    sphere(cx + 18.0, cy + 84.0, 0.0, 38.0, 20.0, 18.0, boot)
    box(cx - 4.0, cy + 68.0, 16.0, 30.0, 10.0, 10.0, iron, 1.0)

    # ── (0,1) Frayed Multi-Strand Cloak Tail / Scarf ───────────────────────
    cx, cy = cell(0, 1)
    for st_i, (oy, length, thick) in enumerate([(-26.0, 286.0, 28.0), (4.0, 250.0, 22.0), (34.0, 212.0, 18.0)]):
        cs, rs = 14, 4
        sv, sf = [], []
        for j in range(rs + 1):
            vt = j / rs - 0.5
            for i in range(cs + 1):
                ut = i / cs # 0=tip left, 1=neck right
                px = cx + 148.0 - (1.0 - ut) * length
                hw = thick * (0.35 + 0.65 * ut) * (1.0 - 0.15 * sin(ut * pi * 3.0))
                py = cy + oy + vt * hw * 2.0 + sin(ut * pi * 2.0 + st_i * 1.1) * 18.0
                pz = 8.0 + 14.0 * sin(ut * pi * 2.5 + st_i) * cos(vt * pi)
                sv.append(vec(px, py, pz))
        for j in range(rs):
            for i in range(cs):
                a = j * (cs + 1) + i
                sf.append([a, a + 1, a + cs + 2, a + cs + 1])
        mesh(f'ScarfRibbon{st_i}', sv, sf, cloak, True, 4.0)

    # ── (1,1) Flowing Outer Mantle Cape ────────────────────────────────────
    cx, cy = cell(1, 1)
    cm, rm = 10, 14
    mv, mf = [], []
    for j in range(rm + 1):
        vt = j / rm # 0 = shoulder top, 1 = frayed bottom
        for i in range(cm + 1):
            ut = i / cm - 0.5
            px = cx + ut * (96.0 + vt * 168.0) - vt * 46.0
            fray = 34.0 * abs(sin(ut * pi * 5.0)) * (vt ** 3)
            py = cy - 135.0 + vt * 282.0 - fray
            pz = -12.0 + 22.0 * sin(ut * pi * 2.2) * vt + 10.0 * sin(vt * pi)
            mv.append(vec(px, py, pz))
    for j in range(rm):
        for i in range(cm):
            a = j * (cm + 1) + i
            mf.append([a, a + 1, a + cm + 2, a + cm + 1])
    mesh('MantleCape', mv, mf, cowl, True, 5.0)

    # ── (2,1) Gothic Wrought-Iron Ember Lantern ────────────────────────────
    cx, cy = cell(2, 1)
    # Suspension ring
    tube([(cx + 22.0 * cos(k * 2.0 * pi / 18.0), cy - 118.0 + 22.0 * sin(k * 2.0 * pi / 18.0), 4.0) for k in range(18)], 6.0, iron, True)
    # Pointed gothic roof cap & base dish
    cyl(cx, cy - 72.0, 0.0, 56.0, 14.0, 48.0, iron, 6)
    cyl(cx, cy + 78.0, 0.0, 32.0, 50.0, 32.0, iron, 6)
    # 4 slim brass/iron corner cage bars
    for ang in [0.4, 2.0, 3.6, 5.2]:
        bx = cx + cos(ang) * 44.0
        bz = sin(ang) * 32.0
        tube([(bx, cy - 52.0, bz), (bx * 0.99 + cx * 0.01, cy + 12.0, bz * 1.1), (bx, cy + 66.0, bz)], 5.2, brass if ang < 3.0 else iron)
    # Warm glowing suspended ember core
    sphere(cx, cy + 6.0, 0.0, 26.0, 36.0, 24.0, ember_coal)

    # ── (3,1) Hollow Standing-Wave Husk Shell ──────────────────────────────
    cx, cy = cell(3, 1)
    cyl(cx - 4.0, cy + 32.0, 0.0, 74.0, 40.0, 210.0, cloak, 14)
    sphere(cx + 12.0, cy - 68.0, 6.0, 58.0, 64.0, 50.0, cowl)
    sphere(cx + 38.0, cy - 60.0, 26.0, 28.0, 38.0, 30.0, void_m)
    box(cx + 42.0, cy - 62.0, 52.0, 16.0, 4.0, 8.0, bone, 0.5)

    out_dir = root.parent / 'assets' / 'textures'
    out_dir.mkdir(parents=True, exist_ok=True)
    r.filepath = str(out_dir / 'pilgrim.png')
    b.ops.wm.save_as_mainfile(filepath=str(root / 'pilgrim.blend'), compress=True, relative_remap=False)
    b.ops.render.render(write_still=True)

if __name__ == '__main__':
    build_pilgrim_atlas()
