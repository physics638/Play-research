"""AGAIN v7.0 — Blender 5.3 Cycles Unified Foreground Props & Architecture Atlas.
Renders `assets/textures/props_v7.png` (1600x1200, 4x3 grid of 400x400 cells) using the EXACT
same AgX High Contrast lighting, Principled BSDF bump grain, and obsidian/brass/
crimson-velvet palette as `cast.png`, `relics_v2.png`, and `bg_*.png`.

Grid Layout (cell = 400x400):
  Row 0: (0,0) Fluted Pillar   (1,0) Sentinel Statue (2,0) Crimson Banner (3,0) Iron Chain Segment
  Row 1: (0,1) Spike Cluster   (1,1) Crumble Bridge  (2,1) Bounce Pad     (3,1) Pressure Plate
  Row 2: (0,2) Lever Pedestal  (1,2) Lever Arm+Orb   (2,2) Gate Slab      (3,2) Woven Scarf Tail
"""
import bpy as b
import math
import random
import sys
from pathlib import Path
from math import pi, sin, cos
from mathutils import Vector

root = Path(__file__).resolve().parent
s = b.context.scene
r = s.render
r.engine = 'CYCLES'
s.cycles.samples = 10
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
s.world.node_tree.nodes['Background'].inputs[0].default_value = (.11, .14, .20, 1)
s.world.node_tree.nodes['Background'].inputs[1].default_value = 0.78

def vec(x, y, z):
    return (x * .01, -z * .01, -y * .01)

def mat(name, color, rough=.58, metal=0.0, texture=0.0, emit=0.0, bump_str=.45):
    m = b.data.materials.new(name)
    m.use_nodes = True
    nodes = m.node_tree.nodes
    link = m.node_tree.links.new
    p = nodes.get('Principled BSDF')
    c = [(i / 255) ** 2.2 for i in bytes.fromhex(color)] + [1]
    p.inputs['Base Color'].default_value = c
    p.inputs['Roughness'].default_value = rough
    p.inputs['Metallic'].default_value = metal
    if emit:
        p.inputs['Emission Color'].default_value = c
        p.inputs['Emission Strength'].default_value = emit
    if texture:
        coord = nodes.new('ShaderNodeTexCoord')
        n = nodes.new('ShaderNodeTexNoise')
        n.inputs['Scale'].default_value = texture
        n.inputs['Detail'].default_value = 6
        n.inputs['Roughness'].default_value = .74
        link(coord.outputs['Object'], n.inputs[0])
        ramp = nodes.new('ShaderNodeValToRGB')
        ramp.color_ramp.elements[0].position = .22
        ramp.color_ramp.elements[1].position = .80
        ramp.color_ramp.elements[0].color = [.26 * t for t in c[:3]] + [1]
        ramp.color_ramp.elements[1].color = [min(1.0, 1.12 * t) for t in c[:3]] + [1]
        link(n.outputs[0], ramp.inputs[0])
        link(ramp.outputs[0], p.inputs[0])
        bump = nodes.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value = bump_str
        bump.inputs['Distance'].default_value = .03
        link(n.outputs[0], bump.inputs['Height'])
        link(bump.outputs[0], p.inputs['Normal'])
    return m

def finish(o, m, bevel=0.0, smooth=False):
    o.data.materials.append(m)
    if smooth and hasattr(o.data, 'polygons'):
        for poly in o.data.polygons:
            poly.use_smooth = True
    if bevel:
        mod = o.modifiers.new('Bevel', 'BEVEL')
        mod.width = bevel * .01
        mod.segments = 3
        o.modifiers.new('N', 'WEIGHTED_NORMAL')
    return o

def box(x, y, z, w, h, d, m, bev=2.0, rx=0.0, ry=0.0, rz=0.0):
    b.ops.mesh.primitive_cube_add(size=1, location=vec(x, y, z))
    o = b.context.object
    o.dimensions = (w * .01, d * .01, h * .01)
    b.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.rotation_euler = (rx, ry, rz)
    return finish(o, m, bev)

def cyl(x, y, z, rad, h, m, bev=1.5, verts=32, rx=0.0, ry=0.0, rz=0.0, smooth=True):
    b.ops.mesh.primitive_cylinder_add(vertices=verts, radius=rad * .01, depth=h * .01, location=vec(x, y, z), rotation=(rx, ry, rz))
    return finish(b.context.object, m, bev, smooth)

def cone(x, y, z, r1, r2, h, m, verts=4, ry=0.0, rx=0.0):
    b.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1 * .01, radius2=r2 * .01, depth=h * .01, location=vec(x, y, z), rotation=(rx, ry, 0.0))
    return finish(b.context.object, m, 0.8, False)

def sphere(x, y, z, rx, ry, rz, m):
    b.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=20, location=vec(x, y, z))
    o = b.context.object
    o.scale = (rx * .01, rz * .01, ry * .01)
    return finish(o, m, 0.0, True)

def tube(pts, rad, m, closed=False):
    cv = b.data.curves.new('Tube', 'CURVE')
    cv.dimensions = '3D'
    cv.bevel_depth = rad * .01
    cv.bevel_resolution = 4
    line = cv.splines.new('POLY')
    line.points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        line.points[i].co = (*vec(*p), 1)
    line.use_cyclic_u = closed
    o = b.data.objects.new('TubeObj', cv)
    s.collection.objects.link(o)
    return finish(o, m, 0.0, True)

def mesh(name, v, f, m, smooth=False):
    me = b.data.meshes.new(name)
    me.from_pydata(v, [], f)
    me.update()
    o = b.data.objects.new(name, me)
    s.collection.objects.link(o)
    return finish(o, m, 0.0, smooth)

def begin(W, H, seed=707):
    random.seed(seed)
    b.ops.object.select_all(action='SELECT')
    b.ops.object.delete(use_global=False)
    r.resolution_x = W
    r.resolution_y = H
    b.ops.object.camera_add(location=vec(W / 2, H / 2, 3000), rotation=(pi / 2, 0, 0))
    s.camera = b.context.object
    s.camera.data.type = 'ORTHO'
    s.camera.data.ortho_scale = max(W, H) * .01

    def area(x, y, z, power, width, col):
        b.ops.object.light_add(type='AREA', location=vec(x * W, y * H, z * W))
        o = b.context.object
        o.data.energy = power * (W / 1600) ** 2
        o.data.shape = 'DISK'
        o.data.size = width * W * .01
        o.data.color = col
        o.rotation_euler = (Vector(vec(W / 2, H / 2, 0)) - o.location).to_track_quat('-Z', 'Y').to_euler()

    # Warm upper-right key light + strong top-edge rim + cool slate-teal fill (identical mood to cast.png!)
    area(.72, -.22, .30, 4200, .42, (1.0, .82, .56))
    area(.52, -.12, -.22, 3400, .38, (1.0, .80, .52))
    area(.14, .28, .48, 1750, .52, (.42, .68, .92))
    area(.50, .50, .62, 920, .80, (.85, .86, .92))

def build_props_v7():
    begin(1600, 1200, 707)

    slate = mat('SlateStone', '20303c', .70, .06, 9.5, 0.0, .55)
    slate_hi = mat('SlateLight', '334656', .62, .08, 11.0, 0.0, .42)
    obsidian = mat('Obsidian', '18222d', .42, .22, 12.0, 0.0, .36)
    sandstone = mat('Sandstone', '5a4431', .82, .02, 14.0, 0.0, .68)
    sand_hi = mat('SandHi', '8a6c4c', .74, .02, 16.0, 0.0, .52)
    iron = mat('ForgedIron', '2e3540', .38, .86, 15.0, 0.0, .48)
    iron_dark = mat('DarkIron', '1c2129', .44, .82, 13.0, 0.0, .44)
    blade_red = mat('SpikeEdge', '9e3645', .28, .82, 18.0, 0.0, .30)
    brass = mat('AgedBrass', 'd9a44c', .26, .84, 8.0, 0.0, .28)
    brass_warm = mat('WarmBrass', 'f0c670', .22, .88, 7.0, 0.15, .22)
    velvet = mat('CrimsonVelvet', '8e2022', .82, .02, 22.0, 0.0, .55)
    scarf_cloth = mat('ScarfCloth', 'd9d9dc', .86, .0, 24.0, 0.0, .60) # Neutral light grey so Godot tints crimson/cyan cleanly!
    ember_crack = mat('OchreFissure', 'c48b47', .55, .10, 12.0, 0.25, .40)

    def cell(col, row):
        return (col * 400 + 200, row * 400 + 200)

    # ── (0, 0) Fluted Sanctuary Pillar ─────────────────────────────────────
    cx, cy = cell(0, 0)
    box(cx, cy + 162, 0, 138, 30, 110, slate_hi, 5)
    box(cx, cy + 138, 0, 112, 22, 92, slate, 4)
    box(cx, cy + 124, 0, 102, 10, 86, brass, 2)
    box(cx, cy, 0, 86, 250, 74, slate, 4)
    # Sculpted vertical concave ribs/flutes
    for fx in [-30, -10, 10, 30]:
        cyl(cx + fx, cy, 34, 8.5, 228, slate_hi if abs(fx) == 30 else obsidian, 1.0, 16)
    # Center brass collar band
    box(cx, cy - 18, 2, 94, 14, 80, brass, 2)
    # Stepped capital crown
    box(cx, cy - 130, 0, 104, 12, 86, brass, 2)
    box(cx, cy - 145, 0, 124, 20, 100, slate_hi, 4)
    box(cx, cy - 165, 0, 146, 22, 114, slate_hi, 5)

    # ── (1, 0) Cloaked Sentinel Statue ─────────────────────────────────────
    cx, cy = cell(1, 0)
    # Stepped stone plinth
    box(cx, cy + 158, 0, 156, 36, 116, slate_hi, 6)
    box(cx, cy + 132, 0, 126, 22, 96, brass, 4)
    box(cx, cy + 114, 0, 112, 20, 88, slate, 4)
    # Worn bronze halo ring behind head
    tube([(cx + 68 * cos(k * pi / 24), cy - 86 + 68 * sin(k * pi / 24), -36) for k in range(48)], 8.0, brass, True)
    tube([(cx + 52 * cos(k * pi / 24), cy - 86 + 52 * sin(k * pi / 24), -36) for k in range(48)], 3.2, brass_warm, True)
    # Draped stone robe (tapered faceted pleats)
    cone(cx, cy + 28, 0, 62, 34, 160, slate_hi, 12)
    for pf in [-26, 0, 26]:
        cyl(cx + pf, cy + 36, 36, 13, 132, obsidian if pf == 0 else slate, 2.0, 12, ry=pf * -0.004)
    # Mantle shoulders + bowed hood
    sphere(cx, cy - 46, 6, 48, 30, 38, slate_hi)
    sphere(cx, cy - 88, 12, 34, 38, 32, slate_hi)
    # Dark carved visor recess + brass brooch
    sphere(cx, cy - 82, 34, 18, 20, 12, obsidian)
    sphere(cx, cy - 32, 42, 11, 13, 8, brass_warm)
    # Clasped sanctuary staff/reliquary rod
    cyl(cx + 34, cy + 18, 42, 5.0, 175, brass, 1.0, 16)
    sphere(cx + 34, cy - 72, 44, 12, 16, 12, brass_warm)

    # ── (2, 0) Sanctuary Crimson Banner ────────────────────────────────────
    cx, cy = cell(2, 0)
    # Crossbar & ornamental brass finials
    cyl(cx, cy - 156, 8, 8.5, 198, brass, 1.5, 20, ry=pi / 2)
    sphere(cx - 102, cy - 156, 8, 16, 16, 16, brass_warm)
    sphere(cx + 102, cy - 156, 8, 16, 16, 16, brass_warm)
    # Hanging velvet mesh with natural S-curve ripples & swallowtail cutout
    cols_m, rows_m = 16, 20
    verts, faces = [], []
    for j in range(rows_m + 1):
        v_t = j / rows_m
        for i in range(cols_m + 1):
            u_t = i / cols_m - 0.5
            x = cx + u_t * 144.0 * (1.0 - 0.08 * v_t)
            notch = (1.0 - min(1.0, abs(u_t) * 2.0)) * 58.0 * (v_t ** 4)
            y = cy - 148.0 + v_t * 308.0 - notch
            z = 6.0 + 13.0 * sin(u_t * pi * 3.0) * v_t + 8.0 * sin(v_t * pi * 1.5)
            verts.append(vec(x, y, z))
    for j in range(rows_m):
        for i in range(cols_m):
            a = j * (cols_m + 1) + i
            faces.append([a, a + 1, a + cols_m + 2, a + cols_m + 1])
    o_ban = mesh('BannerCloth', verts, faces, velvet, True)
    mod_s = o_ban.modifiers.new('Solid', 'SOLIDIFY')
    mod_s.thickness = 0.06
    # Gold border trim & central diamond sigil (hugging cloth surface symmetrically!)
    for sx in [-58, 58]:
        trim_pts = [(cx + sx * (1.0 - 0.08 * (j / 10.0)), cy - 140.0 + (j / 10.0) * 268.0, 22.0 + 8.0 * sin((j / 10.0) * pi * 1.5)) for j in range(11)]
        tube(trim_pts, 3.2, brass)
    box(cx, cy - 42, 24, 34, 34, 10, brass_warm, 2, ry=pi / 4)
    sphere(cx, cy - 42, 30, 10, 10, 8, obsidian)

    # ── (3, 0) Heavy Forged Iron Chain Segment (3 interlocking links) ──────
    cx, cy = cell(3, 0)
    for k, ly in enumerate([-118, 0, 118]):
        w_l = 38.0 if k % 2 == 0 else 18.0
        d_l = 18.0 if k % 2 == 0 else 38.0
        pts = []
        for a_i in range(28):
            a = a_i * TAU_STEP if False else a_i * (2.0 * pi / 28.0)
            px = cx + cos(a) * w_l
            py = cy + ly + sin(a) * 68.0
            pz = sin(a) * 6.0 if k % 2 == 0 else cos(a) * d_l
            pts.append((px, py, pz))
        tube(pts, 12.5, iron if k % 2 == 0 else brass, True)

    # ── (0, 1) Forged Spike Cluster (4 beveled blades on riveted rail) ─────
    cx, cy = cell(0, 1)
    box(cx, cy + 118, 0, 316, 36, 94, iron_dark, 5)
    box(cx, cy + 100, 10, 304, 12, 82, brass, 2)
    for rx in [-126, -42, 42, 126]:
        sphere(cx + rx, cy + 118, 48, 8, 8, 6, brass)
    # 4 sculpted beveled forged blades pointing cleanly UP (default Blender +Z maps to -y UP!)
    for idx, (sx, sh, sw) in enumerate([(-112, 178, 36), (-38, 214, 40), (38, 198, 38), (112, 168, 35)]):
        # Tapered front diamond blade seated into rail
        cone(cx + sx, cy + 98 - sh * 0.5, 4, sw, 2.2, sh, iron, 4)
        # Oxidized crimson razor upper blade sheath
        cone(cx + sx, cy + 98 - sh * 0.72, 6, sw * 0.54, 1.4, sh * 0.56, blade_red, 4)
        # Central ridge collar anchored into rail
        box(cx + sx, cy + 92, 10, sw * 1.45, 24, 46, iron_dark, 3)

    # ── (1, 1) Cracked Crumble Bridge Slab ─────────────────────────────────
    cx, cy = cell(1, 1)
    # 4 fractured stone blocks separated by glowing amber hairline fissures
    blocks = [(-112, 0, 88, 92, -0.025), (-28, -4, 72, 96, 0.02), (48, 4, 74, 90, -0.03), (122, -2, 72, 94, 0.035)]
    for bx, by, bw, bh, rot in blocks:
        box(cx + bx, cy + by, 2, bw, bh, 96, sandstone, 8, ry=rot)
        box(cx + bx, cy + by - bh * 0.36, 10, bw - 4, 18, 88, sand_hi, 4, ry=rot)
    # Warm fissure core tucked slightly behind cracks
    box(cx, cy, -18, 286, 62, 40, ember_crack, 2)
    # Worn iron side clamp straps
    for sx in [-148, 148]:
        box(cx + sx, cy, 12, 22, 84, 104, iron, 3)
        sphere(cx + sx, cy - 22, 62, 6, 6, 5, brass)
        sphere(cx + sx, cy + 22, 62, 6, 6, 5, brass)

    # ── (2, 1) Clockwork Bounce Pad Piston & Brass Plate ───────────────────
    cx, cy = cell(2, 1)
    # Recessed iron base housing
    box(cx, cy + 72, 0, 290, 56, 120, iron_dark, 8)
    # Coil springs / twin hydraulic pistons
    for px in [-78, 78]:
        cyl(cx + px, cy + 26, 0, 18, 78, brass, 2, 24)
        for ry_ring in [0, 22, 44]:
            cyl(cx + px, cy + ry_ring, 0, 28, 8, brass_warm, 1.5, 24)
    # Heavy sculpted spring top pad
    box(cx, cy - 18, 4, 276, 38, 114, brass, 8)
    box(cx, cy - 30, 16, 232, 18, 92, brass_warm, 4)
    for rx in [-100, 0, 100]:
        sphere(cx + rx, cy - 16, 62, 7.5, 7.5, 5, obsidian)

    # ── (3, 1) Sanctuary Pressure Plate ────────────────────────────────────
    cx, cy = cell(3, 1)
    # Stone bezel socket
    box(cx, cy + 32, 0, 316, 48, 120, obsidian, 8)
    box(cx, cy + 44, 14, 336, 24, 130, slate_hi, 6)
    # Depressable sculpted brass/iron tread plate
    box(cx, cy - 6, 8, 274, 36, 108, iron, 7)
    box(cx, cy - 18, 18, 236, 16, 88, brass, 4)
    for rx in [-96, -32, 32, 96]:
        box(cx + rx, cy - 18, 60, 16, 12, 10, brass_warm, 2)

    # ── (0, 2) Clockwork Lever Pedestal ────────────────────────────────────
    cx, cy = cell(0, 2)
    box(cx, cy + 102, 0, 248, 44, 120, slate_hi, 8)
    box(cx, cy + 70, 6, 198, 34, 104, iron_dark, 6)
    # Semicircular brass ratchet arc housing
    pts = [(cx + 88 * cos(pi + k * pi / 20), cy + 56 + 88 * sin(pi + k * pi / 20), 12) for k in range(21)]
    tube(pts, 14.0, brass)
    # Central iron pivot boss
    cyl(cx, cy + 56, 24, 38, 42, iron, 4, 28, rx=pi / 2)
    cyl(cx, cy + 56, 36, 20, 32, brass_warm, 3, 24, rx=pi / 2)

    # ── (1, 2) Lever Arm + Glowing Faceted Finial ──────────────────────────
    cx, cy = cell(1, 2)
    # Vertical arm centered at (cx, cy + 110) up to orb at (cx, cy - 115)
    cyl(cx, cy + 20, 10, 16, 210, iron, 2.5, 24)
    for ry_c in [80, 10, -52]:
        cyl(cx, cy + ry_c, 12, 23, 18, brass, 2.0, 24)
    sphere(cx, cy - 102, 14, 42, 42, 42, brass_warm)
    # Dark wrought cage ring around finial orb
    tube([(cx + 50 * cos(k * pi / 16), cy - 102 + 50 * sin(k * pi / 16), 14) for k in range(32)], 5.5, iron, True)

    # ── (2, 2) Sanctuary Gate Monolith Slab ────────────────────────────────
    cx, cy = cell(2, 2)
    box(cx, cy, 0, 164, 340, 104, obsidian, 9)
    # Raised outer stone/iron frame ribs
    for sx in [-68, 68]:
        box(cx + sx, cy, 22, 28, 336, 76, iron, 4)
    for sy_b in [-144, 0, 144]:
        box(cx, cy + sy_b, 28, 160, 26, 72, brass, 4)
        for rx in [-52, 52]:
            sphere(cx + rx, cy + sy_b, 64, 8, 8, 6, brass_warm)
    # Recessed vertical glowing brass rune channel
    box(cx, cy, 42, 14, 246, 24, brass_warm, 2)
    box(cx, cy, 48, 34, 34, 20, brass, 2, ry=pi / 4)

    # ── (3, 2) Woven Hero Scarf Tail (neutral ivory for crimson/cyan tint!) ─
    cx, cy = cell(3, 2)
    # Horizontal billowing cloth ribbon anchored on right side (cx + 120), flowing left to (cx - 140)
    cs, rs = 16, 8
    sv, sf = [], []
    for j in range(rs + 1):
        vt = j / rs - 0.5
        for i in range(cs + 1):
            ut = i / cs # 0=tip(left), 1=neck(right)
            x = cx - 148.0 + ut * 288.0
            half_w = 54.0 * (1.0 - 0.44 * ut)
            fork = (1.0 - min(1.0, abs(vt) * 2.0)) * 56.0 * ((1.0 - ut) ** 3)
            y = cy + vt * half_w * 2.0 + sin(ut * pi * 2.0) * 14.0
            x += fork
            z = 12.0 + 18.0 * sin(ut * pi * 2.5) * cos(vt * pi)
            sv.append(vec(x, y, z))
    for j in range(rs):
        for i in range(cs):
            a = j * (cs + 1) + i
            sf.append([a, a + 1, a + cs + 2, a + cs + 1])
    o_sc = mesh('HeroScarf', sv, sf, scarf_cloth, True)
    ms = o_sc.modifiers.new('Solid', 'SOLIDIFY')
    ms.thickness = 0.08
    # Small stitched edge crease bead for tactile woven cloth look
    tube([(cx - 135.0 + ut * 270.0, cy + 48.0 * (1.0 - 0.42 * ut) + sin(ut * pi * 2.0) * 14.0, 14.0 + 16.0 * sin(ut * pi * 2.5)) for ut in [k / 16.0 for k in range(17)]], 4.5, scarf_cloth)

    out_dir = root.parent / 'assets' / 'textures'
    out_dir.mkdir(parents=True, exist_ok=True)
    r.filepath = str(out_dir / 'props_v7.png')
    b.ops.wm.save_as_mainfile(filepath=str(root / 'props_v7.blend'), compress=True, relative_remap=False)
    b.ops.render.render(write_still=True)

if 'props_v7' in sys.argv or 'all' in sys.argv or len(sys.argv) <= 3:
    build_props_v7()
