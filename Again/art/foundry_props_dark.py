"""AGAIN v17.0 — Blender 5.3.1 Cycles Dark Gritty Horror Props Atlas.
Renders `assets/textures/props_dark.png` (1600x1200 RGBA, 4x3 grid of 12 400x400 cells, AgX High Contrast).
Replaces every bright/arcade prop with weathered industrial cast-iron, cracked basalt,
oxidized bronze, and charred wood inspired by INSIDE / Little Nightmares.

Grid Layout (cell = 400x400, facing front):
  Row 0: (0,0) crate (iron-bound stone chest)   (1,0) orb (cracked bronze censer)
         (2,0) stillstone (obsidian monolith)   (3,0) drift (charred wire-bound buoy)
  Row 1: (0,1) hover (iron gyro tuning core)    (1,1) anvil (foundry counterweight)
         (2,1) bounce_pad (basalt steam grate)  (3,1) crumble (fractured hanging slab)
  Row 2: (0,2) spike (rusted iron stakes)       (1,2) plate (recessed iron treadle)
         (2,2) lever_base (iron crank housing)  (3,2) gate (monolith portcullis slab)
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
    bg.inputs[0].default_value = (0.04, 0.052, 0.068, 1.0)
    bg.inputs[1].default_value = 0.65
    return s, r


def vec(x, y, z):
    return (x * 0.01, -z * 0.01, -y * 0.01)


def mat_p(name, hex_col, rough=0.68, metal=0.0, tex_scale=6.0, bump_str=0.52, emit=0.0):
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
        link(coord.outputs['Object'], n.inputs['Vector'])
        ramp = nodes.new('ShaderNodeValToRGB')
        ramp.color_ramp.elements[0].position = 0.24
        ramp.color_ramp.elements[1].position = 0.80
        ramp.color_ramp.elements[0].color = [t * 0.34 for t in c[:3]] + [1.0]
        ramp.color_ramp.elements[1].color = [min(1.0, t * 1.24) for t in c[:3]] + [1.0]
        link(n.outputs['Fac'], ramp.inputs['Fac'])
        link(ramp.outputs['Color'], p.inputs['Base Color'])
        bump = nodes.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value = bump_str
        bump.inputs['Distance'].default_value = 0.038
        link(n.outputs['Fac'], bump.inputs['Height'])
        link(bump.outputs['Normal'], p.inputs['Normal'])
    return m


def finish(o, m, bev=0.0, smooth=False, disp=0.0, seed=1):
    o.data.materials.append(m)
    if disp > 0.0 and hasattr(o.data, 'vertices'):
        rng = random.Random(seed)
        for v in o.data.vertices:
            v.co.x += rng.uniform(-disp, disp) * 0.01
            v.co.y += rng.uniform(-disp, disp) * 0.01
            v.co.z += rng.uniform(-disp, disp) * 0.01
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


def cyl(x, y, z, rad, h, m, bev=1.2, verts=24, rx=0.0, ry=0.0, rz=0.0, smooth=True, disp=0.0, seed=1):
    b.ops.mesh.primitive_cylinder_add(vertices=verts, radius=rad * 0.01, depth=h * 0.01, location=vec(x, y, z), rotation=(rx, ry, rz))
    return finish(b.context.object, m, bev, smooth, disp, seed)


def cone(x, y, z, r1, r2, h, m, verts=6, rx=0.0, ry=0.0, rz=0.0):
    b.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1 * 0.01, radius2=r2 * 0.01, depth=h * 0.01, location=vec(x, y, z), rotation=(rx, ry, rz))
    return finish(b.context.object, m, 0.4, False)


def sphere(x, y, z, rx_s, ry_s, rz_s, m, segs=22, rings=16, disp=0.0, seed=1):
    b.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, location=vec(x, y, z))
    o = b.context.object
    o.scale = (rx_s * 0.01, rz_s * 0.01, ry_s * 0.01)
    return finish(o, m, 0.0, True, disp, seed)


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
    lo.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()


def build_props_dark():
    s, r = clear_scene()
    cd = b.data.cameras.new('Cam')
    cd.type = 'ORTHO'
    cd.ortho_scale = 16.0
    cd.clip_end = 100.0
    cam = b.data.objects.new('Cam', cd)
    b.context.collection.objects.link(cam)
    cam.location = (0.0, -10.0, 0.0)
    cam.rotation_euler = (pi * 0.5, 0.0, 0.0)
    s.camera = cam
    r.resolution_x = 1600
    r.resolution_y = 1200

    # Stark cold moonlight rim + subtle warm industrial bounce
    area_light('MoonKey', (-5.5, -6.2, 6.2), (0.0, 0.0, 0.0), (0.76, 0.86, 1.00), 820.0, 1500.0, 1000.0)
    area_light('RimRight', (7.2, -4.2, 4.2), (0.0, 0.0, 0.0), (0.64, 0.74, 0.88), 400.0, 900.0, 900.0)
    area_light('FrontFill', (0.0, -8.5, 0.4), (0.0, 0.0, 0.0), (0.54, 0.62, 0.72), 160.0, 1600.0, 1100.0)
    area_light('WarmBounce', (0.0, -5.5, -6.5), (0.0, 0.0, 0.0), (0.74, 0.52, 0.34), 130.0, 1400.0, 420.0)

    basalt = mat_p('Basalt', '283037', rough=0.70, tex_scale=5.5, bump_str=0.62)
    basalt_hi = mat_p('BasaltHi', '46505a', rough=0.48, tex_scale=4.5, bump_str=0.56)
    obsidian = mat_p('Obsidian', '14181e', rough=0.34, metal=0.14, tex_scale=5.2, bump_str=0.46)
    pale_vein = mat_p('PaleVein', '8b9296', rough=0.40, metal=0.1, tex_scale=0.0, emit=0.48)
    iron = mat_p('CastIron', '333940', rough=0.42, metal=0.82, tex_scale=8.0, bump_str=0.44)
    iron_hi = mat_p('IronTip', '76828d', rough=0.24, metal=0.92, tex_scale=6.0, bump_str=0.22)
    rust = mat_p('IronRust', '543428', rough=0.68, metal=0.42, tex_scale=7.5, bump_str=0.60)
    bronze = mat_p('OxBronze', '5d503a', rough=0.46, metal=0.72, tex_scale=6.5, bump_str=0.48)
    charwood = mat_p('CharWood', '2c2420', rough=0.86, tex_scale=9.0, bump_str=0.66)
    void_m = mat_p('Void', '060709', rough=0.98, tex_scale=0.0)

    def cell(col, row):
        return (-600.0 + col * 400.0, -400.0 + row * 400.0)

    # ── (0,0) crate: Charred iron-bound stone ballast chest ──
    cx, cy = cell(0, 0)
    box(cx, cy + 8.0, 0.0, 248.0, 248.0, 210.0, basalt, bev=10.0, disp=2.4, seed=1)
    box(cx, cy + 8.0, 82.0, 198.0, 198.0, 62.0, charwood, bev=4.0, disp=1.6, seed=2)
    # Heavy bolted rusted-iron straps & diagonal brace
    for sx in [-112.0, 112.0]:
        box(cx + sx, cy + 8.0, 96.0, 32.0, 256.0, 48.0, iron, bev=3.0)
    for sy in [-112.0, 112.0]:
        box(cx, cy + 8.0 + sy, 96.0, 256.0, 32.0, 48.0, rust if sy > 0 else iron, bev=3.0)
    box(cx, cy + 8.0, 108.0, 258.0, 26.0, 22.0, iron, bev=2.5, ry=pi * 0.25)
    box(cx, cy + 8.0, 114.0, 42.0, 42.0, 18.0, bronze, bev=3.0, ry=pi * 0.25)

    # ── (1,0) orb: Cracked oxidized bronze resonance censer sphere ──
    cx, cy = cell(1, 0)
    sphere(cx, cy + 4.0, 0.0, 128.0, 128.0, 128.0, bronze, 26, 20, disp=1.8, seed=11)
    torus(cx, cy + 4.0, 8.0, 130.0, 16.0, iron, rx=pi * 0.5, segs=32)
    torus(cx, cy + 4.0, 8.0, 130.0, 12.0, rust, ry=pi * 0.5, segs=32)
    # Dark acoustic sound-hole slits carved across the hollow bronze sphere
    for ox in [-54.0, 0.0, 54.0]:
        box(cx + ox, cy + 4.0, 116.0, 16.0, 102.0, 30.0, void_m, bev=2.0)
    cyl(cx, cy - 134.0, 0.0, 32.0, 34.0, iron, bev=3.0, verts=16)
    torus(cx, cy - 156.0, 0.0, 22.0, 7.0, bronze, rx=0.0, segs=18)

    # ── (2,0) stillstone: Carved black obsidian monolith anchor w/ faint pale fracture veins ──
    cx, cy = cell(2, 0)
    box(cx, cy + 16.0, 0.0, 198.0, 268.0, 152.0, obsidian, bev=12.0, disp=4.2, seed=21)
    # Tapered bevelled cap & recessed heavy base plinth
    box(cx, cy + 132.0, 4.0, 232.0, 42.0, 170.0, basalt, bev=6.0, disp=2.5, seed=22)
    box(cx, cy - 122.0, 0.0, 146.0, 46.0, 124.0, basalt_hi, bev=8.0, disp=2.2, seed=23)
    # Faint pale silver-bone vertical stillness crack & iron containment band
    box(cx, cy + 8.0, 74.0, 12.0, 196.0, 16.0, pale_vein, bev=1.5)
    box(cx, cy - 18.0, 76.0, 62.0, 10.0, 14.0, pale_vein, bev=1.2)
    box(cx, cy + 52.0, 72.0, 214.0, 22.0, 32.0, iron, bev=2.5)
    box(cx, cy - 52.0, 72.0, 214.0, 22.0, 32.0, rust, bev=2.5)

    # ── (3,0) drift: Waterlogged charred driftwood buoy bound in rusted iron wire ──
    cx, cy = cell(3, 0)
    box(cx - 56.0, cy + 16.0, -4.0, 64.0, 246.0, 78.0, charwood, bev=6.0, ry=0.04, disp=3.5, seed=31)
    box(cx + 2.0, cy + 6.0, 8.0, 68.0, 268.0, 86.0, charwood, bev=6.0, ry=-0.02, disp=3.5, seed=32)
    box(cx + 60.0, cy + 20.0, -2.0, 60.0, 234.0, 74.0, charwood, bev=6.0, ry=-0.05, disp=3.5, seed=33)
    # Heavy rusted binding straps holding the logs together
    for fy in [-64.0, 56.0]:
        box(cx, cy + fy, 42.0, 206.0, 24.0, 28.0, rust, bev=2.5)
        box(cx, cy + fy, 52.0, 196.0, 10.0, 16.0, iron, bev=1.5)
    torus(cx, cy - 118.0, 12.0, 28.0, 8.0, bronze, segs=20)

    # ── (0,1) hover: Corroded dark-iron gyroscopic tuning-fork core ──
    cx, cy = cell(0, 1)
    torus(cx, cy, 0.0, 124.0, 16.0, iron, rx=0.0, segs=32)
    torus(cx, cy, 6.0, 92.0, 12.0, bronze, rx=0.45, ry=0.35, segs=28)
    # Twin vertical iron tuning-fork prongs inside the gyroscope
    box(cx - 32.0, cy - 16.0, 12.0, 18.0, 132.0, 22.0, iron_hi, bev=2.0)
    box(cx + 32.0, cy - 16.0, 12.0, 18.0, 132.0, 22.0, iron_hi, bev=2.0)
    box(cx, cy + 44.0, 12.0, 82.0, 20.0, 24.0, iron, bev=2.5)
    cyl(cx, cy + 72.0, 12.0, 14.0, 42.0, rust, bev=2.0, verts=14)
    sphere(cx, cy - 6.0, 18.0, 18.0, 18.0, 18.0, pale_vein, 16, 12)

    # ── (1,1) anvil: Massive cast-iron foundry counterweight block w/ forged lifting ring ──
    cx, cy = cell(1, 1)
    box(cx, cy + 92.0, 0.0, 268.0, 96.0, 184.0, iron, bev=8.0, disp=2.0, seed=41)
    box(cx, cy + 8.0, 0.0, 224.0, 88.0, 156.0, basalt_hi, bev=7.0, disp=1.8, seed=42)
    box(cx, cy - 52.0, 0.0, 178.0, 52.0, 132.0, iron, bev=6.0)
    # Heavy bolted seam band & top lifting shackle ring
    box(cx, cy + 46.0, 86.0, 246.0, 20.0, 26.0, rust, bev=2.0)
    box(cx, cy - 86.0, 0.0, 62.0, 32.0, 54.0, iron, bev=3.0)
    torus(cx, cy - 122.0, 0.0, 42.0, 12.0, bronze, segs=24)

    # ── (2,1) bounce_pad: 3D fractured-basalt subterranean steam pressure grate (bottom y=360!) ──
    cx, cy = cell(2, 1)
    by = cy + 160.0
    # Solid fractured basalt throat collar sunk into stone floor
    box(cx, by - 28.0, 0.0, 336.0, 58.0, 170.0, basalt, bev=7.0, disp=3.2, seed=51)
    box(cx, by - 58.0, 6.0, 294.0, 32.0, 142.0, iron, bev=4.0)
    # Dark recessed pressurized void slot & heavy iron grate bars
    box(cx, by - 66.0, 20.0, 250.0, 22.0, 118.0, void_m, bev=1.0)
    for ox in [-100, -50, 0, 50, 100]:
        box(cx + ox, by - 62.0, 48.0, 18.0, 44.0, 48.0, rust if ox % 100 == 0 else iron_hi, bev=2.0)
    # Corner bolted iron brackets
    for sx in [-142, 142]:
        box(cx + sx, by - 46.0, 64.0, 32.0, 52.0, 38.0, rust, bev=2.5)

    # ── (3,1) crumble: Severely cracked hanging basalt crumble slab ──
    cx, cy = cell(3, 1)
    slabs = [
        (-122, -4, 98, 92, 118, -0.04, basalt),
        (-34, 8, 96, 102, 122, 0.06, basalt_hi),
        (56, -2, 102, 96, 116, -0.08, basalt),
        (134, 10, 74, 86, 110, 0.12, basalt_hi),
    ]
    for idx, (ox, oy, sw, sh, sd, ry_a, mm) in enumerate(slabs):
        box(cx + ox, cy + oy, 0.0, sw, sh, sd, mm, bev=6.0, ry=ry_a, disp=4.8, seed=60 + idx)
    # Dark rusted iron tie-rod still barely holding segments together
    box(cx, cy - 12.0, 56.0, 290.0, 12.0, 18.0, rust, bev=1.5)

    # ── (0,2) spike: Rusted jagged iron impalement stakes w/ cold silver glinting tips (bottom y=360!) ──
    cx, cy = cell(0, 2)
    by = cy + 160.0
    box(cx, by - 16.0, 0.0, 320.0, 34.0, 120.0, basalt, bev=5.0, disp=2.8, seed=71)
    stake_defs = [
        (-118, 178, -0.09, rust),
        (-66, 224, 0.05, iron),
        (-18, 248, -0.04, iron),
        (32, 206, 0.08, rust),
        (82, 238, -0.06, iron),
        (126, 184, 0.10, rust),
    ]
    for ox, sh, ry_a, mm in stake_defs:
        cone(cx + ox, by - 32.0 - sh * 0.42, 10.0, 20.0, 2.5, sh, mm, verts=4, ry=ry_a)
        # Sharp cold steel tip catching moonlight
        cone(cx + ox + sin(ry_a) * sh * 0.34, by - 32.0 - sh * 0.80, 12.0, 8.5, 1.2, sh * 0.24, iron_hi, verts=4, ry=ry_a)

    # ── (1,2) plate: Recessed heavy dark-iron floor treadle slab (bottom y=360!) ──
    cx, cy = cell(1, 2)
    by = cy + 160.0
    box(cx, by - 14.0, 0.0, 346.0, 30.0, 148.0, basalt, bev=5.0, disp=2.0, seed=81)
    box(cx, by - 38.0, 4.0, 278.0, 26.0, 124.0, iron, bev=4.5)
    box(cx, by - 50.0, 16.0, 232.0, 12.0, 96.0, bronze, bev=2.5)
    for rx in [-96, -32, 32, 96]:
        box(cx + rx, by - 52.0, 62.0, 14.0, 10.0, 10.0, iron_hi, bev=1.5)

    # ── (2,2) lever_base: Corroded industrial iron switch/crank pedestal (bottom y=360!) ──
    cx, cy = cell(2, 2)
    by = cy + 160.0
    box(cx, by - 22.0, 0.0, 240.0, 46.0, 130.0, basalt, bev=7.0, disp=2.4, seed=91)
    box(cx, by - 64.0, 4.0, 186.0, 42.0, 108.0, iron, bev=5.0)
    torus(cx, by - 88.0, 8.0, 74.0, 12.0, rust, rx=0.0, segs=24)
    cyl(cx, by - 82.0, 28.0, 34.0, 46.0, iron_hi, bev=3.0, verts=20, rx=pi * 0.5)
    cyl(cx, by - 82.0, 42.0, 16.0, 36.0, bronze, bev=2.0, verts=16, rx=pi * 0.5)

    # ── (3,2) gate: Monolithic rusted-iron & basalt portcullis gate slab ──
    cx, cy = cell(3, 2)
    box(cx, cy, 0.0, 168.0, 344.0, 112.0, obsidian, bev=8.0, disp=2.6, seed=101)
    for sx in [-68, 68]:
        box(cx + sx, cy, 24.0, 28.0, 340.0, 76.0, iron, bev=3.5)
    for sy_b in [-144, -48, 48, 144]:
        box(cx, cy + sy_b, 28.0, 166.0, 22.0, 72.0, rust if sy_b in (-48, 144) else iron, bev=3.0)
    # Recessed weathered bronze vertical channel slot (zero neon!)
    box(cx, cy, 48.0, 12.0, 250.0, 20.0, bronze, bev=1.5)
    box(cx, cy, 52.0, 32.0, 32.0, 18.0, bronze, bev=2.0, ry=pi * 0.25)

    r.filepath = str(out_dir / 'props_dark.png')
    b.ops.wm.save_as_mainfile(filepath=str(root / 'props_dark.blend'), compress=True, relative_remap=False)
    b.ops.render.render(write_still=True)
    print('Rendered props_dark.png successfully.')


if __name__ == '__main__':
    build_props_dark()
