"""AGAIN v16.0 — Blender 5.3 Cycles Ancient Subterranean Architecture & Eroded Basalt Ruins.
Renders TWO production assets in one run using AgX High Contrast lighting & Cycles denoising:
  1. `assets/textures/ledge_tile.png` (512x512 RGBA): weathered irregular dark gothic basalt ashlar stonework
     with uneven recessed mortar seams, chipped top-edge coping, subtle wet-moonlight rim sheen,
     and ZERO copper straps or shiny yellow brass rivets!
  2. `assets/textures/arch_ruins.png` (1600x1200 RGBA, 4x3 grid of 12 400x400 cells):
     Row 0: (0,0) R_RUBBLE_SLOPE  (1,0) R_CORNER_SPALL  (2,0) R_BROKEN_PILLAR  (3,0) R_BURIED_GEAR
     Row 1: (0,1) R_CORBEL_ARCH   (1,1) R_VAULT_SPAN    (2,1) R_CEIL_FRACTURE  (3,1) R_CHAIN_COL
     Row 2: (0,2) R_DRAIN_PIPE    (1,2) R_PIPE_ELBOW    (2,2) R_BUTTRESS_PIER  (3,2) R_FG_CRAG
"""
import bpy as b
import math
import random
from pathlib import Path
from math import pi, sin, cos
from mathutils import Vector

root = Path(__file__).resolve().parent
out_dir = root.parent / 'assets' / 'textures'
out_dir.mkdir(parents=True, exist_ok=True)


def clear_scene():
    b.ops.wm.read_factory_settings(use_empty=True)
    s = b.context.scene
    r = s.render
    r.engine = 'CYCLES'
    s.cycles.samples = 12
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 4
    r.film_transparent = True
    r.image_settings.file_format = 'PNG'
    r.image_settings.color_mode = 'RGBA'
    r.resolution_percentage = 100
    b.context.preferences.filepaths.save_version = 0
    s.view_settings.view_transform = 'AgX'
    s.view_settings.look = 'AgX - High Contrast'
    w = b.data.worlds.new('World')
    s.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes['Background']
    bg.inputs[0].default_value = (0.045, 0.058, 0.075, 1.0)
    bg.inputs[1].default_value = 0.72
    return s, r


def vec(x, y, z):
    # Screen coords: x right, y down, z toward camera
    return (x * 0.01, -z * 0.01, -y * 0.01)


def mat_stone(name, hex_col, rough=0.72, metal=0.0, tex_scale=4.5, bump_str=0.55, emit=0.0):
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
    coord = nodes.new('ShaderNodeTexCoord')
    n = nodes.new('ShaderNodeTexNoise')
    n.inputs['Scale'].default_value = tex_scale
    n.inputs['Detail'].default_value = 8
    n.inputs['Roughness'].default_value = 0.78
    link(coord.outputs['Object'], n.inputs['Vector'])

    n2 = nodes.new('ShaderNodeTexNoise')
    n2.inputs['Scale'].default_value = tex_scale * 3.4
    n2.inputs['Detail'].default_value = 5
    n2.inputs['Roughness'].default_value = 0.65
    link(coord.outputs['Object'], n2.inputs['Vector'])

    mix_n = nodes.new('ShaderNodeMix')
    mix_n.data_type = 'FLOAT'
    mix_n.inputs['Factor'].default_value = 0.35
    link(n.outputs['Fac'], mix_n.inputs['A'])
    link(n2.outputs['Fac'], mix_n.inputs['B'])

    ramp = nodes.new('ShaderNodeValToRGB')
    ramp.color_ramp.elements[0].position = 0.24
    ramp.color_ramp.elements[1].position = 0.78
    ramp.color_ramp.elements[0].color = [t * 0.36 for t in c[:3]] + [1.0]
    ramp.color_ramp.elements[1].color = [min(1.0, t * 1.26) for t in c[:3]] + [1.0]
    link(mix_n.outputs['Result'], ramp.inputs['Fac'])
    link(ramp.outputs['Color'], p.inputs['Base Color'])

    # Subtle roughness breakup for damp wet basalt sheen (zero noisy floating black specks)
    rr = nodes.new('ShaderNodeMapRange')
    rr.inputs['From Min'].default_value = 0.25
    rr.inputs['From Max'].default_value = 0.80
    rr.inputs['To Min'].default_value = max(0.18, rough - 0.28)
    rr.inputs['To Max'].default_value = min(0.96, rough + 0.14)
    link(n.outputs['Fac'], rr.inputs['Value'])
    link(rr.outputs['Result'], p.inputs['Roughness'])

    bump = nodes.new('ShaderNodeBump')
    bump.inputs['Strength'].default_value = bump_str
    bump.inputs['Distance'].default_value = 0.045
    link(mix_n.outputs['Result'], bump.inputs['Height'])
    link(bump.outputs['Normal'], p.inputs['Normal'])
    return m


def finish(o, m, bev=0.0, smooth=False, noise_disp=0.0, seed=1):
    o.data.materials.append(m)
    if noise_disp > 0.0 and hasattr(o.data, 'vertices'):
        rng = random.Random(seed)
        for v in o.data.vertices:
            v.co.x += rng.uniform(-noise_disp, noise_disp) * 0.01
            v.co.y += rng.uniform(-noise_disp, noise_disp) * 0.01
            v.co.z += rng.uniform(-noise_disp, noise_disp) * 0.01
    if smooth and hasattr(o.data, 'polygons'):
        for poly in o.data.polygons:
            poly.use_smooth = True
    if bev > 0.0:
        mod = o.modifiers.new('Bevel', 'BEVEL')
        mod.width = bev * 0.01
        mod.segments = 2
        o.modifiers.new('WN', 'WEIGHTED_NORMAL')
    return o


def box(x, y, z, w, h, d, m, bev=2.5, rx=0.0, ry=0.0, rz=0.0, disp=0.0, seed=1):
    b.ops.mesh.primitive_cube_add(size=1.0, location=vec(x, y, z))
    o = b.context.object
    o.dimensions = (w * 0.01, d * 0.01, h * 0.01)
    b.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.rotation_euler = (rx, ry, rz)
    return finish(o, m, bev, False, disp, seed)


def cyl(x, y, z, rad, h, m, bev=1.5, verts=28, rx=0.0, ry=0.0, rz=0.0, smooth=True, disp=0.0, seed=1):
    b.ops.mesh.primitive_cylinder_add(vertices=verts, radius=rad * 0.01, depth=h * 0.01, location=vec(x, y, z), rotation=(rx, ry, rz))
    return finish(b.context.object, m, bev, smooth, disp, seed)


def ico(x, y, z, sx, sy, sz, m, subdiv=2, rx=0.0, ry=0.0, rz=0.0, disp=5.0, seed=1):
    b.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=1.0, location=vec(x, y, z))
    o = b.context.object
    o.dimensions = (sx * 0.01, sz * 0.01, sy * 0.01)
    b.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.rotation_euler = (rx, ry, rz)
    return finish(o, m, 0.0, False, disp, seed)


def tube(pts, rad, m, cyclic=False, bevel_res=6):
    cd = b.data.curves.new('Tube', 'CURVE')
    cd.dimensions = '3D'
    cd.bevel_depth = rad * 0.01
    cd.bevel_resolution = bevel_res
    cd.fill_mode = 'FULL'
    sp = cd.splines.new('POLY')
    sp.points.add(len(pts) - 1)
    for i, (px, py, pz) in enumerate(pts):
        x, y, z = vec(px, py, pz)
        sp.points[i].co = (x, y, z, 1.0)
    sp.use_cyclic_u = cyclic
    o = b.data.objects.new('Tube', cd)
    b.context.collection.objects.link(o)
    o.data.materials.append(m)
    return o


def torus(x, y, z, major_r, minor_r, m, rx=0.0, ry=0.0, rz=0.0, segs=28):
    b.ops.mesh.primitive_torus_add(
        major_radius=major_r * 0.01,
        minor_radius=minor_r * 0.01,
        major_segments=segs,
        minor_segments=12,
        location=vec(x, y, z),
        rotation=(rx, ry, rz),
    )
    return finish(b.context.object, m, 0.0, True)


def setup_ortho_cam(ortho_w, ortho_h, cx=0.0, cy=0.0):
    cd = b.data.cameras.new('Cam')
    cd.type = 'ORTHO'
    cd.ortho_scale = ortho_w * 0.01
    cd.clip_end = 100.0
    cam = b.data.objects.new('Cam', cd)
    b.context.collection.objects.link(cam)
    cam.location = (cx * 0.01, -10.0, -cy * 0.01)
    cam.rotation_euler = (pi / 2.0, 0.0, 0.0)
    b.context.scene.camera = cam
    b.context.scene.render.resolution_x = int(round(ortho_w))
    b.context.scene.render.resolution_y = int(round(ortho_h))


def area_light(name, pos, target, color, energy, size_x, size_y):
    ld = b.data.lights.new(name, 'AREA')
    ld.shape = 'RECTANGLE'
    ld.size = size_x * 0.01
    ld.size_y = size_y * 0.01
    ld.color = color
    ld.energy = energy
    lo = b.data.objects.new(name, ld)
    b.context.collection.objects.link(lo)
    lo.location = pos
    direction = Vector(target) - Vector(pos)
    lo.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()


def build_ledge_tile():
    s, r = clear_scene()
    s.render.film_transparent = False
    setup_ortho_cam(512, 512, 0.0, 0.0)

    # Dark moody moonlit basalt studio rig — NO brass or copper rivets!
    area_light('MoonTop', (0.0, -4.6, 5.2), (0.0, 0.0, 0.0), (0.72, 0.82, 0.96), 420.0, 900.0, 260.0)
    area_light('CoolFill', (-5.0, -6.2, 1.0), (0.0, 0.0, 0.0), (0.48, 0.58, 0.72), 180.0, 600.0, 600.0)
    area_light('SubWarm', (4.8, -5.0, -3.6), (0.0, 0.0, 0.0), (0.70, 0.54, 0.42), 55.0, 500.0, 350.0)

    mortar = mat_stone('Mortar', '0d1115', rough=0.94, tex_scale=9.0, bump_str=0.80)
    basalt_a = mat_stone('BasaltA', '262e35', rough=0.66, tex_scale=5.2, bump_str=0.62)
    basalt_b = mat_stone('BasaltB', '1f262c', rough=0.72, tex_scale=6.4, bump_str=0.66)
    coping = mat_stone('Coping', '3c464f', rough=0.44, tex_scale=4.2, bump_str=0.58)
    moss = mat_stone('Moss', '202d24', rough=0.90, tex_scale=11.0, bump_str=0.70)

    # Deep recessed mortar backing plane
    box(0.0, 0.0, -28.0, 560.0, 560.0, 30.0, mortar, bev=0.0)

    # Top row (y = -256..-156): uneven weathered basalt coping slabs (NO straps, NO rivets!)
    rng = random.Random(101)
    top_splits = [-256.0, -92.0, 74.0, 256.0]
    for i in range(len(top_splits) - 1):
        x0, x1 = top_splits[i] + 3.0, top_splits[i + 1] - 3.0
        cw = x1 - x0
        ch = 92.0 + rng.uniform(-3.0, 5.0)
        cz = rng.uniform(-3.0, 5.0)
        box((x0 + x1) * 0.5, -256.0 + ch * 0.5, cz, cw, ch, 48.0, coping, bev=5.0, disp=2.2, seed=200 + i)
    # Clean top weathered basalt coping without dark spotty ico tufts

    # Staggered irregular ashlar masonry rows covering y = -156..256
    row_defs = [
        (-156.0, -48.0, [-262.0, -142.0, 16.0, 148.0, 262.0]),
        (-48.0, 62.0, [-262.0, -68.0, 96.0, 262.0]),
        (62.0, 168.0, [-262.0, -162.0, -14.0, 134.0, 262.0]),
        (168.0, 264.0, [-262.0, -84.0, 78.0, 262.0]),
    ]
    seed_i = 500
    for r_idx, (y0, y1, xs) in enumerate(row_defs):
        for j in range(len(xs) - 1):
            gap = rng.uniform(2.5, 5.5)
            bx0, bx1 = xs[j] + gap, xs[j + 1] - gap
            by0, by1 = y0 + rng.uniform(2.0, 4.5), y1 - rng.uniform(2.0, 4.5)
            mat_use = basalt_a if ((r_idx + j) % 2 == 0) else basalt_b
            box(
                (bx0 + bx1) * 0.5,
                (by0 + by1) * 0.5,
                rng.uniform(-7.0, 6.0),
                bx1 - bx0,
                by1 - by0,
                42.0 + rng.uniform(-4.0, 8.0),
                mat_use,
                bev=6.0,
                rx=rng.uniform(-0.025, 0.025),
                ry=rng.uniform(-0.025, 0.025),
                rz=rng.uniform(-0.015, 0.015),
                disp=3.2,
                seed=seed_i,
            )
            seed_i += 1

    r.filepath = str(out_dir / 'ledge_tile.png')
    b.ops.wm.save_as_mainfile(filepath=str(root / 'ledge_tile.blend'), compress=True, relative_remap=False)
    b.ops.render.render(write_still=True)


def build_arch_ruins():
    s, r = clear_scene()
    setup_ortho_cam(1600, 1200, 0.0, 0.0)

    # Atmospheric cold moonlight key from top-left + stronger cool rim for cast-iron/arch readability + warm floor bounce
    area_light('MoonKey', (-6.5, -6.2, 6.8), (0.0, 0.0, 0.0), (0.72, 0.82, 0.98), 720.0, 1400.0, 1000.0)
    area_light('RimRight', (7.5, -4.5, 4.5), (0.0, 0.0, 0.0), (0.62, 0.72, 0.86), 340.0, 900.0, 900.0)
    area_light('FrontFill', (0.0, -8.5, 0.5), (0.0, 0.0, 0.0), (0.52, 0.62, 0.76), 140.0, 1600.0, 1100.0)
    area_light('WarmBounce', (0.0, -5.5, -6.5), (0.0, 0.0, 0.0), (0.76, 0.56, 0.36), 120.0, 1400.0, 420.0)

    basalt = mat_stone('Basalt', '2c353d', rough=0.68, tex_scale=4.2, bump_str=0.64)
    basalt_dk = mat_stone('BasaltDk', '1b2228', rough=0.78, tex_scale=5.4, bump_str=0.68)
    basalt_hi = mat_stone('BasaltHi', '465058', rough=0.50, tex_scale=3.8, bump_str=0.58)
    moss = mat_stone('MossDark', '1e2c22', rough=0.92, tex_scale=9.5, bump_str=0.72)
    iron = mat_stone('CastIron', '2f3439', rough=0.44, metal=0.78, tex_scale=7.0, bump_str=0.42)
    iron_rust = mat_stone('IronRust', '493228', rough=0.62, metal=0.45, tex_scale=6.0, bump_str=0.56)
    bronze_old = mat_stone('BronzeOld', '564631', rough=0.48, metal=0.68, tex_scale=5.5, bump_str=0.48)
    crag_fg = mat_stone('CragFG', '0e1318', rough=0.84, tex_scale=4.8, bump_str=0.72)

    def cell(col, row):
        return (-600.0 + col * 400.0, -400.0 + row * 400.0)

    rng = random.Random(42)

    # ── (0,0) R_RUBBLE_SLOPE: Organic collapsed basalt stone heap sloping left→right (y=bottom) ──
    cx, cy = cell(0, 0)
    base_y = cy + 168.0
    # Diagonal broken stone slabs sloping down cleanly (ry rotates in screen X-Y!)
    slab_specs = [
        (-136, -126, 98, 250, 92, 0.08, basalt_dk),
        (-96, -86, 134, 158, 102, -0.44, basalt),
        (-34, -48, 142, 92, 94, -0.58, basalt_hi),
        (36, -24, 132, 56, 86, -0.34, basalt),
        (106, -12, 96, 32, 74, -0.18, basalt_dk),
    ]
    for idx, (ox, oy, sw, sh, sd, ry_a, mm) in enumerate(slab_specs):
        box(cx + ox, base_y + oy, rng.uniform(-10, 12), sw, sh, sd, mm, bev=7.0, ry=ry_a, rx=rng.uniform(-0.12, 0.12), disp=6.5, seed=10 + idx)
    # Tumbled organic boulders along the heap
    boulders = [
        (-138, -210, 48, 36, 46, basalt_hi),
        (-92, -148, 62, 42, 52, basalt),
        (-48, -98, 52, 34, 44, basalt_hi),
        (8, -62, 56, 36, 46, basalt_dk),
        (64, -36, 44, 28, 38, basalt_hi),
        (124, -18, 36, 22, 32, basalt),
        (-154, -42, 46, 52, 44, basalt_dk),
        (32, -88, 28, 20, 28, basalt_hi),
    ]
    for idx, (ox, oy, sx, sy, sz, mm) in enumerate(boulders):
        ico(cx + ox, base_y + oy, rng.uniform(-8, 28), sx, sy, sz, mm, subdiv=2, rx=rng.uniform(0, 1.5), ry=rng.uniform(0, 1.5), rz=rng.uniform(0, 1.5), disp=8.5, seed=30 + idx)
    # Fallen broken column shaft resting diagonally down the rubble slope
    cyl(cx - 42, base_y - 98, 24, 24, 134, basalt_hi, bev=3.0, verts=14, ry=-0.92, rx=0.14, disp=2.2, seed=55)

    # ── (1,0) R_CORNER_SPALL: Fractured outer cliff-corner masonry + hanging moss ──
    cx, cy = cell(1, 0)
    tlx, tly = cx - 172.0, cy - 168.0
    box(tlx + 68, tly + 32, 8, 152, 72, 88, basalt_hi, bev=8.0, ry=-0.06, disp=5.5, seed=90)
    box(tlx + 36, tly + 98, 4, 86, 98, 84, basalt, bev=7.0, ry=0.09, disp=6.0, seed=91)
    box(tlx + 124, tly + 24, 16, 94, 46, 74, basalt, bev=6.0, ry=-0.16, disp=5.0, seed=92)
    ico(tlx + 28, tly + 168, 12, 54, 48, 46, basalt_dk, subdiv=2, disp=8.0, seed=93)
    ico(tlx + 198, tly + 18, 14, 52, 26, 38, basalt_hi, subdiv=2, disp=7.0, seed=94)
    for idx in range(5):
        tx = tlx + 16.0 + idx * 42.0
        th = 46.0 + (4 - idx) * 26.0 + rng.uniform(-8, 10)
        cyl(tx, tly + 18.0 + th * 0.5, 42.0, 4.5, th, moss, bev=0.5, verts=8, ry=rng.uniform(-0.08, 0.08), disp=1.6, seed=100 + idx)

    # ── (2,0) R_BROKEN_PILLAR: Tilted fractured fluted basalt column ──
    cx, cy = cell(2, 0)
    base_y = cy + 168.0
    box(cx - 24, base_y - 24, 0, 156, 52, 118, basalt_dk, bev=6.0, disp=4.0, seed=110)
    cyl(cx - 20, base_y - 88, 6, 50, 96, basalt, bev=4.0, verts=16, ry=0.14, disp=2.4, seed=111)
    for k in range(6):
        ang = k * pi / 3.0
        box(cx - 20 + cos(ang) * 46, base_y - 88, sin(ang) * 30 + 12, 11, 88, 11, basalt_hi, bev=2.0, ry=0.14)
    # Upper tilted fractured drum snapped clearly at ~28 deg in screen plane (ry!)
    cyl(cx + 38, base_y - 190, 12, 46, 152, basalt_hi, bev=4.0, verts=16, ry=0.48, rx=0.06, disp=3.2, seed=112)
    for idx in range(4):
        ico(cx + 76 + (idx - 1.5) * 16, base_y - 256 + idx * 10, 16, 26, 28, 26, basalt, subdiv=2, disp=7.5, seed=120 + idx)
    cyl(cx + 104, base_y - 32, 24, 34, 86, basalt_dk, bev=3.5, verts=14, ry=1.34, rx=0.18, disp=3.0, seed=128)
    ico(cx - 102, base_y - 20, 18, 42, 26, 36, basalt, subdiv=2, disp=6.5, seed=129)

    # ── (3,0) R_BURIED_GEAR: Half-circle colossal broken bronze/iron gear (fits strictly inside cell!) ──
    cx, cy = cell(3, 0)
    gy_c = cy + 132.0
    rad_outer = 128.0
    seg_n = 22
    pts_rim = []
    for k in range(seg_n + 1):
        ang = pi + k * pi / seg_n
        if 15 <= k <= 17:
            continue
        pts_rim.append((cx + cos(ang) * rad_outer, gy_c + sin(ang) * rad_outer, 0.0))
    tube(pts_rim[:15], 18.0, bronze_old)
    if len(pts_rim) > 15:
        tube(pts_rim[15:], 18.0, bronze_old)
    # Teeth & radial spokes properly rotated in screen plane via ry!
    for k in range(13):
        if k in (8, 9):
            continue
        ang = pi + (k + 0.5) * pi / 13.0
        tx = cx + cos(ang) * (rad_outer + 24.0)
        ty = gy_c + sin(ang) * (rad_outer + 24.0)
        box(tx, ty, 0.0, 22.0, 32.0, 42.0, iron_rust if k % 3 == 0 else bronze_old, bev=3.0, ry=-(ang + pi * 0.5), disp=1.8, seed=140 + k)
    for ang in [pi + 0.36, pi + 1.12, pi + 1.88, pi + 2.66]:
        sx = cx + cos(ang) * (rad_outer * 0.5)
        sy = gy_c + sin(ang) * (rad_outer * 0.5)
        box(sx, sy, -4.0, 18.0, rad_outer, 26.0, iron, bev=2.5, ry=-(ang + pi * 0.5))
    cyl(cx, gy_c, 8.0, 50.0, 52.0, iron, bev=4.0, verts=20, rx=pi / 2.0)
    cyl(cx, gy_c, 22.0, 22.0, 40.0, bronze_old, bev=3.0, verts=16, rx=pi / 2.0)

    # ── (0,1) R_CORBEL_ARCH: Massive curved ribbed gothic vault haunch (top-left anchored) ──
    cx, cy = cell(0, 1)
    ax, ay = cx - 178.0, cy - 178.0
    # Top horizontal beam & left vertical jamb
    box(ax + 168.0, ay + 24.0, 0.0, 342.0, 50.0, 96.0, basalt_dk, bev=5.0, disp=2.2, seed=200)
    box(ax + 26.0, ay + 168.0, 0.0, 54.0, 336.0, 96.0, basalt_dk, bev=5.0, disp=2.2, seed=201)
    # Stepped solid stone backing spandrel blocks inside curve
    for i in range(6):
        u = i / 5.0
        bw = 260.0 * (1.0 - u * 0.82)
        bh = 52.0
        box(ax + 26.0 + bw * 0.5, ay + 48.0 + u * 230.0, -14.0, bw, bh, 72.0, basalt, bev=4.0, disp=2.5, seed=205 + i)
    # Sweeping thick curved stone rib springing from left edge to top edge
    rib_pts = []
    for k in range(18):
        u = k / 17.0
        px = ax + 34.0 + 306.0 * (1.0 - cos(u * pi * 0.5))
        py = ay + 340.0 - 306.0 * sin(u * pi * 0.5)
        rib_pts.append((px, py, 28.0))
    tube(rib_pts, 24.0, basalt_hi)
    # Inner bevelled moulding rib
    rib_in = [(ax + 22.0 + 258.0 * (1.0 - cos(u * pi * 0.5)), ay + 296.0 - 258.0 * sin(u * pi * 0.5), 40.0) for u in [k / 15.0 for k in range(16)]]
    tube(rib_in, 11.0, basalt_hi)
    # Heavy bolted iron strap boss anchoring the arch springer
    box(ax + 38.0, ay + 322.0, 34.0, 68.0, 32.0, 66.0, iron, bev=3.0)

    # ── (1,1) R_VAULT_SPAN: Pointed gothic bridge under-arch (gracefully concave!) ──
    cx, cy = cell(1, 1)
    top_y = cy - 178.0
    box(cx, top_y + 24.0, 0.0, 396.0, 48.0, 96.0, basalt_dk, bev=4.0, disp=2.0, seed=220)
    for side in (-1.0, 1.0):
        pts_a = []
        for k in range(16):
            u = k / 15.0
            # Curves UP and IN from outer pier (side*186, top_y+220) to pointed apex (0, top_y+42)
            px = cx + side * 186.0 * cos(u * pi * 0.5)
            py = top_y + 220.0 - 178.0 * sin(u * pi * 0.5)
            pts_a.append((px, py, 24.0))
        tube(pts_a, 20.0, basalt_hi)
        # Solid masonry spandrels hugging behind each curved arch haunch
        for s_i in range(5):
            us = s_i / 4.0
            sw = 134.0 * (1.0 - us * 0.72)
            box(cx + side * (192.0 - sw * 0.5), top_y + 52.0 + us * 130.0, -18.0, sw, 42.0, 68.0, basalt, bev=3.0, disp=2.2, seed=230 + s_i)
    box(cx, top_y + 44.0, 34.0, 46.0, 62.0, 48.0, basalt_hi, bev=4.0, disp=1.8, seed=240)
    # Horizontal iron tie-rod across arch springers (ry=pi/2 rotates horizontal in X-Z screen plane!)
    cyl(cx, top_y + 152.0, 8.0, 6.0, 356.0, iron, bev=0.5, verts=12, ry=pi / 2.0)

    # ── (2,1) R_CEIL_FRACTURE: Hanging broken stone blocks & bent iron rebar ──
    cx, cy = cell(2, 1)
    top_y = cy - 178.0
    # Continuous jagged fractured underside slab
    chunks = [
        (-132, 46, 118, 92, 82, basalt_dk, -0.06),
        (-28, 72, 126, 142, 86, basalt, 0.08),
        (82, 54, 112, 106, 78, basalt_hi, -0.10),
        (158, 36, 68, 72, 74, basalt_dk, 0.14),
    ]
    for idx, (ox, oy, sw, sh, sd, mm, rz_a) in enumerate(chunks):
        box(cx + ox, top_y + oy, rng.uniform(-12, 14), sw, sh, sd, mm, bev=6.0, rz=rz_a, disp=5.5, seed=260 + idx)
    # Hanging stalactite-like fractured rock teeth
    for idx, (ox, oy, sx, sy) in enumerate([(-118, 122, 34, 86), (-36, 168, 42, 106), (34, 140, 28, 88), (118, 114, 30, 74)]):
        ico(cx + ox, top_y + oy, 18.0, sx, sy, sx, basalt_hi if idx % 2 else basalt, subdiv=2, disp=7.0, seed=270 + idx)
    # Exposed bent iron rebar rods poking down out of shattered concrete/stone
    for idx, ox in enumerate([-84, -4, 58, 134]):
        p0 = (cx + ox, top_y + 72.0, 28.0)
        p1 = (cx + ox + rng.uniform(-14, 14), top_y + 150.0 + rng.uniform(0, 62), 26.0)
        p2 = (cx + ox + rng.uniform(-34, 34), top_y + 218.0 + rng.uniform(-10, 44), 22.0)
        tube([p0, p1, p2], 4.2, iron_rust if idx % 2 else iron)

    # ── (3,1) R_CHAIN_COL: Heavy forged subterranean anchor chain (tileable vertically!) ──
    cx, cy = cell(3, 1)
    for k in range(5):
        ly = cy - 160.0 + k * 80.0
        if k % 2 == 0:
            # Front-facing oval link
            torus(cx, ly, 6.0, 38.0, 14.0, iron, rx=pi / 2.0, ry=0.0, rz=0.0, segs=24)
            # Subtle rust streak on outer face
            box(cx, ly, 18.0, 24.0, 28.0, 6.0, iron_rust, bev=1.5)
        else:
            # Edge-on thick interlocking forged link
            box(cx, ly, 6.0, 30.0, 96.0, 74.0, iron_rust if k == 1 else iron, bev=10.0)
            cyl(cx, ly - 32.0, 12.0, 14.0, 42.0, iron, bev=2.0, verts=16, rx=pi / 2.0)
            cyl(cx, ly + 32.0, 12.0, 14.0, 42.0, iron, bev=2.0, verts=16, rx=pi / 2.0)

    # ── (0,2) R_DRAIN_PIPE: Thick riveted cast-iron vertical drainage pipe (tileable vertically!) ──
    cx, cy = cell(0, 2)
    cyl(cx, cy, 0.0, 64.0, 412.0, iron, bev=0.0, verts=28, disp=0.6, seed=310)
    # Wet rust drip bands
    cyl(cx, cy - 30.0, 2.0, 65.5, 92.0, iron_rust, bev=0.0, verts=28, disp=0.4, seed=311)
    # Twin bolted flange collars
    for fy in [-118.0, 102.0]:
        cyl(cx, cy + fy, 2.0, 84.0, 28.0, iron, bev=3.0, verts=28)
        cyl(cx, cy + fy, 4.0, 88.0, 10.0, iron_rust, bev=1.5, verts=28)
        for bi in range(6):
            bx_o = -64.0 + bi * 25.6
            cyl(cx + bx_o, cy + fy, 68.0, 6.5, 16.0, basalt_hi, bev=1.0, verts=8, rx=pi / 2.0)

    # ── (1,2) R_PIPE_ELBOW: Massive 90° cast-iron drainage pipe elbow from left wall downward ──
    cx, cy = cell(1, 2)
    box(cx - 170.0, cy - 60.0, 0.0, 32.0, 188.0, 168.0, iron, bev=4.0)
    e_pts = []
    for k in range(18):
        u = k / 17.0
        px = (cx - 140.0) + 210.0 * sin(u * pi * 0.5)
        py = (cy - 60.0) + 210.0 * (1.0 - cos(u * pi * 0.5))
        e_pts.append((px, py, 0.0))
    e_pts.append((cx + 70.0, cy + 195.0, 0.0))
    tube(e_pts, 56.0, iron)
    cyl(cx - 122.0, cy - 60.0, 2.0, 74.0, 26.0, iron_rust, bev=3.0, verts=24, ry=pi / 2.0)
    cyl(cx + 70.0, cy + 150.0, 2.0, 74.0, 26.0, iron_rust, bev=3.0, verts=24)

    # ── (2,2) R_BUTTRESS_PIER: Colossal shadowed gothic buttress pier (stretchable vertically) ──
    cx, cy = cell(2, 2)
    box(cx, cy, -10.0, 126.0, 408.0, 88.0, basalt_dk, bev=4.0, disp=1.8, seed=340)
    for ox in [-46.0, 0.0, 46.0]:
        box(cx + ox, cy, 34.0, 22.0, 408.0, 34.0, basalt_hi if ox == 0.0 else basalt, bev=2.5)
    # Horizontal stepped gothic string-course bands
    for by_c in [-142.0, 8.0, 148.0]:
        box(cx, cy + by_c, 22.0, 154.0, 26.0, 74.0, basalt_hi, bev=3.5)
    # Subtle riveted iron reinforcement hoop
    box(cx, cy - 66.0, 44.0, 138.0, 18.0, 22.0, iron, bev=2.0)

    # ── (3,2) R_FG_CRAG: Dark near-camera foreground cavernous rock crag silhouette ──
    cx, cy = cell(3, 2)
    base_y = cy + 185.0
    tlx = cx - 185.0
    crags = [
        (46, -128, 128, 256, 132, -0.08),
        (132, -74, 152, 168, 122, -0.22),
        (228, -32, 138, 92, 108, -0.34),
        (312, -16, 102, 54, 92, -0.18),
    ]
    for idx, (ox, oy, sw, sh, sd, ry_a) in enumerate(crags):
        ico(tlx + ox, base_y + oy, rng.uniform(-16, 22), sw, sh, sd, crag_fg, subdiv=2, ry=ry_a, disp=10.5, seed=360 + idx)

    r.filepath = str(out_dir / 'arch_ruins.png')
    b.ops.wm.save_as_mainfile(filepath=str(root / 'arch_ruins.blend'), compress=True, relative_remap=False)
    b.ops.render.render(write_still=True)


if __name__ == '__main__':
    build_ledge_tile()
    build_arch_ruins()
    print('Rendered ledge_tile.png and arch_ruins.png successfully.')
