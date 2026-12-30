"""AGAIN v13.0 — Blender 5.3.1 Cycles Somber Dark Horror Pilgrim Sheet.
Renders `assets/textures/pilgrim_anim.png` (1600x2000, 4x5 grid of 400x400 cells, RGBA, AgX High Contrast).

Design philosophy (LIMBO / INSIDE / Little Nightmares restraint):
- Tall, lean, quiet, ominous silhouette — ZERO busy fluttering scarves or cartoon arm flailing!
- Wet soot-charcoal overhanging hood & mantle (#1b1f25)
- Heavily desaturated damp iron-burgundy wool shroud (#2f2224) hanging close with natural gravity
- Recessed ash-bone sliver half-mask (#b6b1a8) and faint muted amber eye slit (#cfa054)
- Every pose anchors lowest foot sole cleanly at y_local = 352.0, x_local = 200.0

Grid (4 cols x 5 rows, facing RIGHT):
  Row 0: (0,0) IDLE_0      (1,0) IDLE_1      (2,0) CROUCH_0    (3,0) CROUCH_1
  Row 1: (0,1) RUN_0       (1,1) RUN_1       (2,1) RUN_2       (3,1) RUN_3
  Row 2: (0,2) RUN_4       (1,2) RUN_5       (2,2) SKID        (3,2) LAND
  Row 3: (0,3) JUMP_RISE   (1,3) JUMP_APEX   (2,3) JUMP_FALL   (3,3) REWIND_POSE
  Row 4: (0,4) CARRY_IDLE  (1,4) CARRY_RUN_0 (2,4) CARRY_RUN_1 (3,4) HUSK
  Row 5: (0,5) WAKE_KNEEL  (1,5) CROUCH_TRAN (2,5) GRIP_REACH  (3,5) HEAVY_LAND
"""
import bpy as b
import math
import random
from pathlib import Path
from math import pi, sin, cos, radians, hypot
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
s.world.node_tree.nodes['Background'].inputs[0].default_value = (0.04, 0.05, 0.07, 1.0)
s.world.node_tree.nodes['Background'].inputs[1].default_value = 0.52

W, H = 1600, 2400
CELL = 400.0
FOOT_Y = 352.0

def vec(x, y, z):
    return (x * 0.01, -z * 0.01, -y * 0.01)

def mat(name, hex_col, rough=0.88, metal=0.0, tex_scale=0.0, bump_str=0.45, emit=0.0):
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
        n.inputs['Roughness'].default_value = 0.80
        link(coord.outputs['Object'], n.inputs[0])
        ramp = nodes.new('ShaderNodeValToRGB')
        ramp.color_ramp.elements[0].position = 0.25
        ramp.color_ramp.elements[1].position = 0.80
        ramp.color_ramp.elements[0].color = [0.44 * t for t in c[:3]] + [1.0]
        ramp.color_ramp.elements[1].color = [min(1.0, 1.18 * t) for t in c[:3]] + [1.0]
        link(n.outputs[0], ramp.inputs[0])
        link(ramp.outputs[0], p.inputs['Base Color'])
        bump = nodes.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value = bump_str
        bump.inputs['Distance'].default_value = 0.025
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

def make_mesh(name, v, f, m, smooth=True, solidify=0.0):
    me = b.data.meshes.new(name)
    me.from_pydata(v, [], f)
    me.update()
    o = b.data.objects.new(name, me)
    s.collection.objects.link(o)
    if solidify > 0.0:
        mod = o.modifiers.new('Solid', 'SOLIDIFY')
        mod.thickness = solidify * 0.01
    return finish(o, m, smooth)

def capsule_seg(p0, p1, r0, r1, z_mid, m, segs=12):
    dx = p1[0] - p0[0]
    dy = p1[1] - p0[1]
    L = max(1e-3, hypot(dx, dy))
    tx, ty = dx / L, dy / L
    nx, ny = -ty, tx
    v, f = [], []
    rings = 4
    for j in range(rings + 1):
        t = j / rings
        sx = p0[0] + dx * t
        sy = p0[1] + dy * t
        rad = r0 * (1.0 - t) + r1 * t
        for i in range(segs):
            ang = i * (2.0 * pi / segs)
            ca, sa = cos(ang), sin(ang)
            v.append(vec(sx + nx * ca * rad, sy + ny * ca * rad, z_mid + sa * rad * 0.88))
    for j in range(rings):
        for i in range(segs):
            a = j * segs + i
            bi = j * segs + (i + 1) % segs
            ci = (j + 1) * segs + (i + 1) % segs
            di = (j + 1) * segs + i
            f.append([a, bi, ci, di])
    return make_mesh('Limb', v, f, m, True)

def sphere_at(x, y, z, rx, ry, rz, m, segs=16, rings=12):
    b.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, location=vec(x, y, z))
    o = b.context.object
    o.scale = (rx * 0.01, rz * 0.01, ry * 0.01)
    return finish(o, m, True)

def box_at(x, y, z, w, h, d, m, bev=0.8, rz=0.0):
    b.ops.mesh.primitive_cube_add(size=1, location=vec(x, y, z))
    o = b.context.object
    o.dimensions = (w * 0.01, d * 0.01, h * 0.01)
    b.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.rotation_euler = (0.0, rz, 0.0)
    return finish(o, m, False, bev)

def tube_3d(pts, rad, m):
    cv = b.data.curves.new('Tube', 'CURVE')
    cv.dimensions = '3D'
    cv.bevel_depth = rad * 0.01
    cv.bevel_resolution = 3
    line = cv.splines.new('POLY')
    line.points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        line.points[i].co = (*vec(*p), 1.0)
    o = b.data.objects.new('TubeObj', cv)
    s.collection.objects.link(o)
    return finish(o, m, True)

def rot2(dx, dy, ang):
    ca, sa = cos(ang), sin(ang)
    return (dx * ca - dy * sa, dx * sa + dy * ca)

def solve_leg_ik(hip, ankle, l1=52.0, l2=52.0):
    dx = ankle[0] - hip[0]
    dy = ankle[1] - hip[1]
    d = max(14.0, min(l1 + l2 - 0.6, hypot(dx, dy)))
    base = math.atan2(dy, dx)
    cos_a = max(-1.0, min(1.0, (l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d)))
    bend = math.acos(cos_a)
    ang = base - bend
    return (hip[0] + cos(ang) * l1, hip[1] + sin(ang) * l1)

def draw_boot(ankle, toe_ang, z_mid, boot_m, iron_m):
    ca, sa = cos(toe_ang), sin(toe_ang)
    bx = ankle[0] + ca * 12.0
    by = ankle[1] + sa * 12.0 + 3.0
    o = sphere_at(bx, by, z_mid, 18.0, 9.0, 10.0, boot_m, 12, 8)
    o.rotation_euler = (0.0, -toe_ang, 0.0)
    sphere_at(ankle[0], ankle[1], z_mid, 8.5, 8.5, 8.5, iron_m, 10, 8)

def draw_hood_head(neck_x, neck_y, tilt, cowl_m, void_m, bone_m, crack_m, eye_m, mask_visible=True):
    def xf(lx, ly):
        rx, ry = rot2(lx, ly, tilt)
        return (neck_x + rx, neck_y + ry)

    # Heavy overhanging dark pointed shroud hood (long, quiet, unsettling silhouette)
    spine = []
    steps = 18
    for j in range(steps + 1):
        t = j / steps
        lx = 28.0 - t * 104.0 - 8.0 * sin(t * pi * 0.7)
        ly = -34.0 - 22.0 * sin(t * pi * 0.55) + 36.0 * (t ** 2.2)
        if t < 0.16:
            r_in = 38.0 + 4.0 * sin((t / 0.16) * pi * 0.5)
        else:
            u = (t - 0.16) / 0.84
            r_in = 42.0 * ((1.0 - u) ** 1.24) + 2.0
        spine.append((lx, ly, r_in, r_in * 0.84))

    segs = 18
    hv, hf = [], []
    for j in range(steps + 1):
        lx, ly, r_in, rz = spine[j]
        pp = spine[max(0, j - 1)]
        pn = spine[min(steps, j + 1)]
        tx, ty = pn[0] - pp[0], pn[1] - pp[1]
        tl = max(1e-4, hypot(tx, ty))
        pxn, pyn = -ty / tl, tx / tl
        for i in range(segs):
            ang = i * (2.0 * pi / segs)
            ca, sa = cos(ang), sin(ang)
            drape = 1.0 + (0.28 if ca < 0.0 else 0.0) * (1.0 - j / steps) ** 2
            wx, wy = xf(lx + pxn * ca * r_in * drape, ly + pyn * ca * r_in * drape)
            hv.append(vec(wx, wy, sa * rz))
    for j in range(steps):
        for i in range(segs):
            a = j * segs + i
            bi = j * segs + (i + 1) % segs
            ci = (j + 1) * segs + (i + 1) % segs
            di = (j + 1) * segs + i
            hf.append([a, bi, ci, di])
    make_mesh('Hood', hv, hf, cowl_m, True)

    # Neck shadow drape
    capsule_seg(xf(-2.0, 2.0), xf(2.0, -32.0), 30.0, 26.0, 0.0, cowl_m, 14)

    # Pitch-black cavity deeply recessed inside cowl
    vx, vy = xf(19.0, -29.0)
    sphere_at(vx, vy, 5.0, 22.0, 34.0, 31.0, void_m, 14, 10)
    if mask_visible:
        mx, my = xf(29.0, -27.0)
        sphere_at(mx, my, 17.0, 12.0, 22.0, 18.0, bone_m, 12, 10)
        cx2, cy2 = xf(30.0, -13.0)
        sphere_at(cx2, cy2, 15.0, 8.0, 10.0, 10.0, bone_m, 10, 8)
        tube_3d([
            (*xf(28.0, -38.0), 32.0),
            (*xf(31.0, -28.0), 33.0),
            (*xf(27.0, -19.0), 32.0),
            (*xf(30.0, -12.0), 28.0),
        ], 0.9, crack_m)
        ex, ey = xf(33.0, -30.0)
        box_at(ex, ey, 26.0, 10.5, 4.6, 7.0, void_m, 0.3, -tilt)
        sx, sy = xf(34.0, -30.0)
        box_at(sx, sy, 31.0, 6.2, 2.0, 4.0, eye_m, 0.1, -tilt)

def draw_shroud(hip_x, hip_y, sh_x, sh_y, sweep, flare, m_cloak, m_cowl, m_brass, droop=48.0, show_clasp=True):
    # Single heavy, damp, gravity-weighted tattered burial shroud / cloak hanging close to the body
    rows, segs = 12, 18
    v, f = [], []
    for j in range(rows + 1):
        t = j / rows
        cx = sh_x * (1.0 - t) + hip_x * t + sweep * (t ** 1.85)
        cy = sh_y * (1.0 - t) + (hip_y + droop) * t
        rx = 22.0 + t * (23.0 + flare * 16.0)
        rz = 19.0 + t * (14.0 + flare * 8.0)
        for i in range(segs):
            ang = i * (2.0 * pi / segs)
            pleat = 1.0 + 0.12 * sin(ang * 5.0) * t
            tat = (12.0 * abs(sin(ang * 4.0)) + 6.0 * (i % 2)) * (t ** 2.8)
            v.append(vec(cx + cos(ang) * rx * pleat, cy - tat, sin(ang) * rz * pleat))
    for j in range(rows):
        for i in range(segs):
            a = j * segs + i
            bi = j * segs + (i + 1) % segs
            ci = (j + 1) * segs + (i + 1) % segs
            di = (j + 1) * segs + i
            f.append([a, bi, ci, di])
    make_mesh('Shroud', v, f, m_cloak, True, 3.0)

    # Damp heavy shoulder mantle collar
    capsule_seg((sh_x, sh_y - 10.0), (sh_x * 0.65 + hip_x * 0.35, sh_y + 38.0), 25.0, 40.0, 2.0, m_cowl, 16)
    if show_clasp:
        box_at(sh_x + 14.0, sh_y + 16.0, 31.0, 9.0, 9.0, 5.0, m_brass, 0.8, pi / 4.0)

def draw_back_mantle(sh_x, sh_y, lift_ang, billow, m_cowl):
    # Subtle, heavy, damp trailing outer cloth — never flares wildly like a superhero cape!
    cm, rm = 8, 12
    v, f = [], []
    for j in range(rm + 1):
        vt = j / rm
        for i in range(cm + 1):
            ut = i / cm - 0.5
            len_y = vt * (132.0 + billow * 14.0)
            lx = -10.0 - vt * (18.0 + billow * 22.0) + ut * (36.0 + vt * (52.0 + billow * 18.0))
            ly = len_y - 11.0 * abs(sin(ut * pi * 4.5)) * (vt ** 2.6)
            rx, ry = rot2(lx, ly, lift_ang)
            pz = -18.0 + 9.0 * sin(ut * pi * 2.2) * vt
            v.append(vec(sh_x + rx, sh_y + ry, pz))
    for j in range(rm):
        for i in range(cm):
            a = j * (cm + 1) + i
            f.append([a, a + 1, a + cm + 2, a + cm + 1])
    make_mesh('Mantle', v, f, m_cowl, True, 3.0)

def draw_arm(sh, elbow, hand, z_mid, m_cloak, m_cowl, m_boot):
    capsule_seg(sh, elbow, 9.5, 11.0, z_mid, m_cloak, 10)
    capsule_seg(elbow, hand, 10.5, 12.5, z_mid, m_cowl, 10)
    sphere_at(hand[0], hand[1], z_mid + 1.0, 6.2, 7.6, 6.2, m_boot, 10, 8)

def arm_joints(sh, a1, a2, l1=36.0, l2=34.0):
    el = (sh[0] + sin(a1) * l1, sh[1] + cos(a1) * l1)
    ha = (el[0] + sin(a1 + a2) * l2, el[1] + cos(a1 + a2) * l2)
    return el, ha

def build_materials():
    return {
        'cowl': mat('Cowl', '1b1f25', 0.90, 0.02, 24.0, 0.58),
        'cloak': mat('Cloak', '3a2426', 0.90, 0.02, 22.0, 0.56),
        'husk_cloth': mat('HuskCloth', '3f444c', 0.94, 0.0, 20.0, 0.50),
        'husk_cowl': mat('HuskCowl', '242830', 0.95, 0.0, 22.0, 0.52),
        'void': mat('Void', '040507', 0.98, 0.0, 0.0, 0.0),
        'bone': mat('Bone', 'c4beb2', 0.58, 0.02, 18.0, 0.36),
        'crack': mat('Crack', '161414', 0.90, 0.0, 0.0, 0.0),
        'eye': mat('Eye', 'cfa054', 0.25, 0.0, 0.0, 0.0, 2.3),
        'boot': mat('Boot', '111419', 0.72, 0.06, 16.0, 0.40),
        'iron': mat('Iron', '1e2329', 0.42, 0.80, 16.0, 0.38),
        'brass': mat('Brass', '8a6c3c', 0.38, 0.78, 12.0, 0.28),
    }

def build_pose(col, row, p, mats):
    cx = col * CELL + CELL * 0.5
    cy_base = row * CELL + FOOT_Y

    # (3,4) HUSK — Slumped, featureless dark-ash smoky shell (zero eye glow!)
    if p.get('husk'):
        hip = (cx - 6.0, cy_base - 88.0)
        sh = (cx + 12.0, cy_base - 166.0)
        draw_back_mantle(sh[0], sh[1] + 2.0, radians(6.0), 0.06, mats['husk_cowl'])
        draw_shroud(hip[0], hip[1], sh[0], sh[1], -4.0, 0.28, mats['husk_cloth'], mats['husk_cowl'], mats['brass'], droop=80.0, show_clasp=False)
        draw_hood_head(sh[0] + 2.0, sh[1] + 4.0, radians(26.0), mats['husk_cowl'], mats['void'], mats['bone'], mats['crack'], mats['void'], mask_visible=False)
        return

    hip_dx = p.get('hip_x', 0.0)
    hip_h = p.get('hip_h', 102.0)
    lean = radians(p.get('lean', 0.0))
    head_tilt = radians(p.get('head', 0.0))
    torso_len = p.get('torso', 82.0)

    hip = (cx + hip_dx, cy_base - hip_h)
    sh = (hip[0] + sin(lean) * torso_len, hip[1] - cos(lean) * torso_len)

    f_dx, f_dy = p.get('foot_f', (10.0, 0.0))
    b_dx, b_dy = p.get('foot_b', (-10.0, 0.0))
    f_toe = radians(p.get('toe_f', 0.0))
    b_toe = radians(p.get('toe_b', 0.0))

    ank_f = (cx + f_dx, cy_base - 12.0 + f_dy)
    ank_b = (cx + b_dx, cy_base - 12.0 + b_dy)
    kn_f = solve_leg_ik((hip[0] + 4.0, hip[1]), ank_f, 52.0, 52.0)
    kn_b = solve_leg_ik((hip[0] - 4.0, hip[1]), ank_b, 52.0, 52.0)

    capsule_seg((hip[0] - 4.0, hip[1]), kn_b, 12.0, 10.0, -9.0, mats['boot'], 10)
    capsule_seg(kn_b, ank_b, 10.0, 8.2, -9.0, mats['boot'], 10)
    draw_boot(ank_b, b_toe, -9.0, mats['boot'], mats['iron'])

    ba1, ba2 = radians(p.get('arm_b1', -6.0)), radians(p.get('arm_b2', 10.0))
    b_el, b_ha = arm_joints((sh[0] - 4.0, sh[1] + 6.0), ba1, ba2)
    draw_arm((sh[0] - 4.0, sh[1] + 6.0), b_el, b_ha, -20.0, mats['cloak'], mats['cowl'], mats['boot'])

    draw_back_mantle(sh[0], sh[1] + 4.0, radians(p.get('cape_ang', 6.0)), p.get('billow', 0.12), mats['cowl'])

    capsule_seg((hip[0] + 4.0, hip[1]), kn_f, 12.5, 10.2, 9.0, mats['boot'], 10)
    capsule_seg(kn_f, ank_f, 10.2, 8.2, 9.0, mats['boot'], 10)
    draw_boot(ank_f, f_toe, 9.0, mats['boot'], mats['iron'])

    draw_shroud(hip[0], hip[1], sh[0], sh[1], p.get('sweep', -6.0), p.get('flare', 0.08), mats['cloak'], mats['cowl'], mats['brass'], droop=p.get('droop', 52.0))

    draw_hood_head(sh[0], sh[1] + 2.0, head_tilt, mats['cowl'], mats['void'], mats['bone'], mats['crack'], mats['eye'])

    fa1, fa2 = radians(p.get('arm_f1', 4.0)), radians(p.get('arm_f2', 10.0))
    f_el, f_ha = arm_joints((sh[0] + 5.0, sh[1] + 8.0), fa1, fa2)
    draw_arm((sh[0] + 5.0, sh[1] + 8.0), f_el, f_ha, 24.0, mats['cloak'], mats['cowl'], mats['boot'])

def setup_scene():
    random.seed(1301)
    b.ops.object.select_all(action='SELECT')
    b.ops.object.delete(use_global=False)
    r.resolution_x = W
    r.resolution_y = H
    b.ops.object.camera_add(location=vec(W * 0.5, H * 0.5, 4200.0), rotation=(pi * 0.5, 0.0, 0.0))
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

    # Stark cold moonlight rim light sculpting silhouette against gloom (zero flat cartoon fill)
    area(0.84, -0.18, 0.28, 7200.0, 0.36, (0.86, 0.90, 0.98))
    area(0.18, -0.10, -0.24, 3400.0, 0.34, (0.68, 0.76, 0.90))
    area(0.50, 0.42, 0.68, 1700.0, 0.74, (0.94, 0.80, 0.64))

POSES = {
    # Row 0: Ominous tall still Idle & deeply huddled Crouch (hidden low in shadow!)
    (0, 0): dict(hip_h=106, lean=4, head=8, foot_f=(10, 0), foot_b=(-10, 0), arm_f1=4, arm_f2=10, arm_b1=-4, arm_b2=8, cape_ang=4, billow=0.06, sweep=-4, flare=0.04, droop=56),
    (1, 0): dict(hip_h=103, lean=6, head=11, foot_f=(10, 0), foot_b=(-10, 0), arm_f1=7, arm_f2=12, arm_b1=-6, arm_b2=10, cape_ang=7, billow=0.10, sweep=-6, flare=0.07, droop=54),
    (2, 0): dict(hip_x=-8, hip_h=48, lean=38, head=28, foot_f=(28, 0), foot_b=(-42, 0), toe_b=18, arm_f1=16, arm_f2=18, arm_b1=6, arm_b2=14, cape_ang=18, billow=0.12, sweep=-18, flare=0.38, droop=38),
    (3, 0): dict(hip_x=-10, hip_h=45, lean=41, head=31, foot_f=(30, 0), foot_b=(-44, 0), toe_b=20, arm_f1=18, arm_f2=20, arm_b1=8, arm_b2=16, cape_ang=20, billow=0.10, sweep=-20, flare=0.40, droop=36),

    # Row 1 & 2: Restrained, quiet, solemn forward-leaning stalk/stride (zero frantic flailing!)
    (0, 1): dict(hip_h=99, lean=14, head=10, foot_f=(36, -1), toe_f=-8, foot_b=(-38, -8), toe_b=22, arm_f1=-14, arm_f2=18, arm_b1=16, arm_b2=16, cape_ang=18, billow=0.28, sweep=-16, flare=0.16, droop=50),
    (1, 1): dict(hip_h=92, lean=16, head=12, foot_f=(10, 0), foot_b=(-18, -16), toe_b=16, arm_f1=-6, arm_f2=16, arm_b1=8, arm_b2=14, cape_ang=16, billow=0.26, sweep=-14, flare=0.14, droop=48),
    (2, 1): dict(hip_h=102, lean=15, head=10, foot_f=(26, -16), toe_f=-4, foot_b=(-34, 0), toe_b=14, arm_f1=16, arm_f2=16, arm_b1=-14, arm_b2=18, cape_ang=20, billow=0.30, sweep=-18, flare=0.18, droop=50),
    (3, 1): dict(hip_h=99, lean=14, head=10, foot_f=(-38, -8), toe_f=22, foot_b=(36, -1), toe_b=-8, arm_f1=16, arm_f2=16, arm_b1=-14, arm_b2=18, cape_ang=18, billow=0.28, sweep=-16, flare=0.16, droop=50),

    (0, 2): dict(hip_h=92, lean=16, head=12, foot_f=(-18, -16), toe_f=16, foot_b=(10, 0), arm_f1=8, arm_f2=14, arm_b1=-6, arm_b2=16, cape_ang=16, billow=0.26, sweep=-14, flare=0.14, droop=48),
    (1, 2): dict(hip_h=102, lean=15, head=10, foot_f=(-34, 0), toe_f=14, foot_b=(26, -16), toe_b=-4, arm_f1=-14, arm_f2=18, arm_b1=16, arm_b2=16, cape_ang=20, billow=0.30, sweep=-18, flare=0.18, droop=50),
    (2, 2): dict(hip_x=-10, hip_h=86, lean=-10, head=4, foot_f=(34, 0), toe_f=-14, foot_b=(-20, 0), arm_f1=16, arm_f2=8, arm_b1=-12, arm_b2=10, cape_ang=-8, billow=0.24, sweep=10, flare=0.18, droop=50),
    (3, 2): dict(hip_x=-4, hip_h=62, lean=24, head=20, foot_f=(20, 0), foot_b=(-20, 0), arm_f1=20, arm_f2=-8, arm_b1=-16, arm_b2=6, cape_ang=22, billow=0.32, sweep=-10, flare=0.38, droop=42),

    # Row 3: Compact solemn Jump / Apex / Heavy Fall / Drawn-Back Rewind
    (0, 3): dict(hip_h=106, lean=8, head=-4, foot_f=(22, -32), toe_f=24, foot_b=(-14, -12), toe_b=32, arm_f1=-12, arm_f2=18, arm_b1=-6, arm_b2=14, cape_ang=2, billow=0.14, sweep=-4, flare=0.10, droop=52),
    (1, 3): dict(hip_h=102, lean=12, head=6, foot_f=(20, -22), toe_f=14, foot_b=(-18, -16), toe_b=18, arm_f1=14, arm_f2=10, arm_b1=-12, arm_b2=14, cape_ang=12, billow=0.22, sweep=-10, flare=0.20, droop=50),
    (2, 3): dict(hip_h=108, lean=-2, head=14, foot_f=(16, -2), toe_f=18, foot_b=(-16, -10), toe_b=24, arm_f1=38, arm_f2=8, arm_b1=-34, arm_b2=-6, cape_ang=32, billow=0.38, sweep=2, flare=0.32, droop=46),
    (3, 3): dict(hip_x=-6, hip_h=98, lean=-14, head=-6, foot_f=(18, -8), foot_b=(-24, -4), arm_f1=24, arm_f2=0, arm_b1=14, arm_b2=8, cape_ang=-14, billow=0.28, sweep=16, flare=0.20, droop=50),

    # Row 4: Overhead Two-Handed Carry & Slumped Dark Featureless Husk
    (0, 4): dict(hip_h=100, lean=2, head=4, foot_f=(12, 0), foot_b=(-12, 0), arm_f1=150, arm_f2=18, arm_b1=144, arm_b2=22, cape_ang=6, billow=0.08, sweep=-4, flare=0.06, droop=54),
    (1, 4): dict(hip_h=96, lean=10, head=6, foot_f=(30, -1), foot_b=(-30, -8), toe_b=18, arm_f1=146, arm_f2=16, arm_b1=140, arm_b2=20, cape_ang=16, billow=0.22, sweep=-14, flare=0.14, droop=50),
    (2, 4): dict(hip_h=96, lean=10, head=6, foot_f=(-30, -8), toe_f=18, foot_b=(30, -1), arm_f1=146, arm_f2=16, arm_b1=140, arm_b2=20, cape_ang=16, billow=0.22, sweep=-14, flare=0.14, droop=50),
    (3, 4): dict(husk=True),

    # Row 5: Subtle Awakening & Smooth Transition Poses (v17.0)
    (0, 5): dict(hip_x=-14, hip_h=42, lean=46, head=36, foot_f=(20, 0), foot_b=(-48, 0), toe_b=24, arm_f1=24, arm_f2=8, arm_b1=16, arm_b2=12, cape_ang=24, billow=0.06, sweep=-22, flare=0.44, droop=34),
    (1, 5): dict(hip_x=-6, hip_h=74, lean=22, head=18, foot_f=(22, 0), foot_b=(-26, 0), toe_b=12, arm_f1=12, arm_f2=14, arm_b1=2, arm_b2=12, cape_ang=12, billow=0.12, sweep=-12, flare=0.24, droop=46),
    (2, 5): dict(hip_x=6, hip_h=82, lean=28, head=16, foot_f=(26, 0), foot_b=(-24, 0), toe_b=10, arm_f1=68, arm_f2=16, arm_b1=58, arm_b2=20, cape_ang=14, billow=0.16, sweep=-10, flare=0.18, droop=46),
    (3, 5): dict(hip_x=-6, hip_h=60, lean=26, head=22, foot_f=(28, 0), foot_b=(-28, 0), arm_f1=22, arm_f2=-10, arm_b1=-18, arm_b2=6, cape_ang=26, billow=0.36, sweep=-14, flare=0.42, droop=40),
}

def main():
    setup_scene()
    mats = build_materials()
    for (col, row), p in POSES.items():
        build_pose(col, row, p, mats)

    out_dir = root.parent / 'assets' / 'textures'
    out_dir.mkdir(parents=True, exist_ok=True)
    r.filepath = str(out_dir / 'pilgrim_anim.png')
    b.ops.wm.save_as_mainfile(filepath=str(root / 'pilgrim_anim.blend'), compress=True, relative_remap=False)
    b.ops.render.render(write_still=True)

if __name__ == '__main__':
    main()
