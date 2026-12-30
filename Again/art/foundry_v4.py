"""AGAIN v4 — Blender 5.3 Cycles Expansion Asset Foundry.
Renders 4 brand-new distinct dark-chiaroscuro backdrops (Sunken Cathedral,
Ash Foundry, Broken Observatory, Forgotten Archive) + new special relics sheet
(Hover Core, Anvil Counterweight, Standing Brazier) into assets/textures/.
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
s.cycles.samples = 8
s.cycles.use_denoising = True
s.cycles.max_bounces = 3
r.film_transparent = True
r.image_settings.file_format = 'PNG'
r.image_settings.color_mode = 'RGBA'
r.resolution_percentage = 100
b.context.preferences.filepaths.save_version = 0
s.view_settings.view_transform = 'AgX'
s.view_settings.look = 'AgX - High Contrast'
s.world.use_nodes = True
s.world.node_tree.nodes['Background'].inputs[0].default_value = (.10, .13, .19, 1)
s.world.node_tree.nodes['Background'].inputs[1].default_value = 0.72
u = random.uniform

def vec(x, y, z):
    return (x * .01, -z * .01, -y * .01)

def mat(name, color, rough=.6, metal=0, texture=0, emit=0):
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
        n.inputs['Detail'].default_value = 5
        n.inputs['Roughness'].default_value = .74
        link(coord.outputs['Object'], n.inputs[0])
        ramp = nodes.new('ShaderNodeValToRGB')
        ramp.color_ramp.elements[0].position = .24
        ramp.color_ramp.elements[1].position = .78
        ramp.color_ramp.elements[0].color = [.22 * t for t in c[:3]] + [1]
        ramp.color_ramp.elements[1].color = c
        link(n.outputs[0], ramp.inputs[0])
        link(ramp.outputs[0], p.inputs[0])
        bump = nodes.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value = .45
        bump.inputs['Distance'].default_value = .035
        link(n.outputs[0], bump.inputs['Height'])
        link(bump.outputs[0], p.inputs['Normal'])
    return m

def finish(o, m, bevel=0):
    o.data.materials.append(m)
    if bevel:
        mod = o.modifiers.new('Bevel', 'BEVEL')
        mod.width = bevel * .01
        mod.segments = 3
        o.modifiers.new('N', 'WEIGHTED_NORMAL')
    return o

def box(x, y, z, w, h, d, m, bev=1, a=0):
    b.ops.mesh.primitive_cube_add(size=1, location=vec(x, y, z))
    o = b.context.object
    o.dimensions = (w * .01, d * .01, h * .01)
    b.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.rotation_euler.y = a
    return finish(o, m, bev)

def disk(x, y, z, R, d, m, bev=1, verts=48):
    b.ops.mesh.primitive_cylinder_add(vertices=verts, radius=R * .01, depth=d * .01, location=vec(x, y, z), rotation=(pi / 2, 0, 0))
    return finish(b.context.object, m, bev)

def bulb(x, y, z, rx, ry, rz, m):
    b.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=20, location=vec(x, y, z))
    o = b.context.object
    o.scale = (rx * .01, rz * .01, ry * .01)
    for f in o.data.polygons:
        f.use_smooth = True
    return finish(o, m)

def mesh(name, v, f, m):
    me = b.data.meshes.new(name)
    me.from_pydata(v, [], f)
    me.update()
    o = b.data.objects.new(name, me)
    s.collection.objects.link(o)
    return finish(o, m)

def tube(pts, rad, m):
    cv = b.data.curves.new('Cord', 'CURVE')
    cv.dimensions = '3D'
    cv.bevel_depth = rad * .01
    cv.bevel_resolution = 2
    line = cv.splines.new('POLY')
    line.points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        line.points[i].co = (*vec(*p), 1)
    o = b.data.objects.new('Cable', cv)
    s.collection.objects.link(o)
    return finish(o, m)

def arch(x, y, z, r_in, t, d, m):
    v = []
    f = []
    for j in range(49):
        a = j * pi / 48
        v.extend([vec(x + rad * cos(a), y - rad * sin(a), z + off) for rad, off in [(r_in, 0), (r_in + t, 0), (r_in + t, d), (r_in, d)]])
        if j:
            for i in range(4):
                k = 4 * j
                f.append([k + i, k - 4 + i, k - 4 + (i + 1) % 4, k + (i + 1) % 4])
    mesh('Arch', v, f, m)

def begin(W, H, scale=1, seed=77, key_col=(1.0, .74, .44), fill_col=(.30, .54, .82), mood=0.95):
    random.seed(seed)
    b.ops.object.select_all(action='SELECT')
    b.ops.object.delete(use_global=False)
    r.resolution_x = int(W * scale)
    r.resolution_y = int(H * scale)
    b.ops.object.camera_add(location=vec(W / 2, H / 2, 3000), rotation=(pi / 2, 0, 0))
    s.camera = b.context.object
    s.camera.data.type = 'ORTHO'
    s.camera.data.ortho_scale = max(W, H) * .01

    def area(x, y, z, power, width, col):
        b.ops.object.light_add(type='AREA', location=vec(x * W, y * H, z * W))
        o = b.context.object
        o.data.energy = power * mood * (W / 1600) ** 2
        o.data.shape = 'DISK'
        o.data.size = width * W * .01
        o.data.color = col
        o.rotation_euler = (Vector(vec(W / 2, H / 2, 0)) - o.location).to_track_quat('-Z', 'Y').to_euler()

    area(.72, -.24, .22, 3100, .36, key_col)
    area(.82, -.16, -.26, 3800, .24, key_col)
    area(.10, .24, .50, 820, .48, fill_col)

def save(name):
    out_dir = root.parent / 'assets' / 'textures'
    out_dir.mkdir(parents=True, exist_ok=True)
    r.filepath = str(out_dir / (name + '.png'))
    b.ops.wm.save_as_mainfile(filepath=str(root / (name + '.blend')), compress=True, relative_remap=False)
    b.ops.render.render(write_still=True)

# 1. Sunken Cathedral (`bg_cathedral.png`) — Gothic rose window + vaulted nave + teal stained glass!
if 'bg_cathedral' in sys.argv or 'all' in sys.argv:
    begin(1600, 900, 1.0, 201, (.62, .94, .88), (.20, .44, .62), 0.96)
    nave_bg = mat('CathedralBg', '0e2228', .9, 0, 5, .18)
    rib_m = mat('CathedralRib', '1b363e', .72, .12, 7)
    glass_t = mat('RoseTeal', '47e0d0', .2, .1, 0, 2.2)
    glass_g = mat('RoseGold', 'f2c16b', .2, .1, 0, 2.6)
    # Distant vaulted pillars
    for i in range(9):
        x = i * 200
        box(x, 460, -420, 62, 920, 120, nave_bg, 3)
        arch(x + 100, 320, -440, 82, 22, 90, rib_m)
    # Giant Gothic Rose Window centered at x=800, y=300
    rx, ry = 800, 300
    tube([(rx + 185 * cos(k * pi / 32), ry + 185 * sin(k * pi / 32), -240) for k in range(65)], 18, rib_m)
    tube([(rx + 115 * cos(k * pi / 32), ry + 115 * sin(k * pi / 32), -235) for k in range(65)], 10, rib_m)
    tube([(rx + 48 * cos(k * pi / 32), ry + 48 * sin(k * pi / 32), -230) for k in range(65)], 7, rib_m)
    for sp in range(12):
        a = sp * pi / 6
        box(rx + 115 * cos(a), ry + 115 * sin(a), -236, 150, 9, 14, rib_m, 1, -a)
        bulb(rx + 148 * cos(a + pi / 12), ry + 148 * sin(a + pi / 12), -250, 16, 16, 10, glass_t if sp % 2 == 0 else glass_g)
    bulb(rx, ry, -252, 34, 34, 12, glass_g)
    # Foreground twin gothic piers
    for x in [120, 520, 1080, 1480]:
        box(x, 480, -65, 52, 920, 96, rib_m, 4)
        for dy in [210, 420, 640]:
            box(x, dy, -22, 66, 22, 26, nave_bg, 2)
    arch(800, 220, -60, 280, 34, 90, rib_m)
    save('bg_cathedral')

# 2. Ash Foundry (`bg_foundry.png`) — Heavy iron pipes, hanging chains, molten ember slits!
if 'bg_foundry' in sys.argv or 'all' in sys.argv:
    begin(1600, 900, 1.0, 202, (1.0, .54, .28), (.32, .38, .50), 0.94)
    iron = mat('FoundryIron', '1c1a1f', .56, .68, 9)
    soot = mat('FoundrySoot', '141116', .84, .15, 6)
    copper = mat('FoundryCopper', '5a3220', .48, .58, 8)
    ember = mat('FoundryEmber', 'ff6b2a', .2, .1, 0, 3.6)
    # Massive iron furnace walls with glowing molten slits
    for i in range(6):
        x = 140 + i * 265
        box(x, 470, -420, 190, 880, 140, soot, 3)
        if i in [1, 3, 4]:
            box(x, 540 + (i % 2) * 80, -340, 16, 240, 20, ember, 1)
            box(x - 38, 600, -340, 10, 140, 18, ember, 1)
            box(x + 38, 500, -340, 10, 170, 18, ember, 1)
    # Horizontal & vertical industrial pipes + flanges
    for py in [165, 385, 725]:
        tube([(0, py, -160), (1600, py, -160)], 18, copper if py == 385 else iron)
        for fx in range(180, 1500, 260):
            disk(fx, py, -160, 28, 16, iron, 2)
    # Heavy hanging foundry chains
    for cx in [280, 620, 980, 1340]:
        for link_y in range(0, 620 + (cx % 120), 42):
            tube([(cx - 10, link_y, -80), (cx + 10, link_y, -80), (cx + 10, link_y + 28, -80), (cx - 10, link_y + 28, -80), (cx - 10, link_y, -80)], 4.0, iron)
    save('bg_foundry')

# 3. Broken Observatory (`bg_observatory.png`) — Brass armillary sphere rings + shattered dome!
if 'bg_observatory' in sys.argv or 'all' in sys.argv:
    begin(1600, 900, 1.0, 203, (.96, .80, .50), (.24, .42, .82), 0.96)
    slate = mat('ObsSlate', '161e30', .74, .18, 7)
    brass = mat('ObsBrass', 'a87b3c', .36, .68, 7)
    star_g = mat('ObsStar', '9edcff', .2, .1, 0, 2.8)
    # Giant curved dome ribs framing the starry void
    for rad in [680, 560, 440]:
        arch(800, 860, -340, rad, 22, 85, slate)
    # Floating inclined brass armillary sphere at center
    ox, oy = 800, 390
    for r_ring, tilt, thick in [(260, 0.35, 11), (205, -0.58, 9), (145, 0.95, 8)]:
        pts = [(ox + r_ring * cos(k * pi / 32), oy + r_ring * sin(k * pi / 32) * cos(tilt), -180 + r_ring * sin(k * pi / 32) * sin(tilt)) for k in range(65)]
        tube(pts, thick, brass)
    # Planetary astrolabe beads
    for bx, by, br in [(560, 290, 14), (1040, 240, 18), (945, 520, 11), (650, 505, 12)]:
        bulb(bx, by, -165, br, br, br, star_g)
    for x in [200, 1400]:
        box(x, 540, -90, 56, 760, 100, slate, 4)
        disk(x, 160, -70, 34, 24, brass, 3)
    save('bg_observatory')

# 4. Forgotten Archive (`bg_archive.png`) — Towering stone bookshelves & warm row of hanging lamps!
if 'bg_archive' in sys.argv or 'all' in sys.argv:
    begin(1600, 900, 1.0, 204, (1.0, .74, .40), (.26, .42, .64), 0.95)
    shelf = mat('ArchShelf', '1c2028', .78, .08, 7)
    tome_a = mat('TomeA', '3a2722', .72, .05, 10)
    tome_b = mat('TomeB', '24313b', .72, .05, 10)
    tome_c = mat('TomeC', '3b3220', .72, .05, 10)
    lamp = mat('ArchLamp', 'ffd078', .2, .1, 0, 3.8)
    for col_i in range(6):
        cx = 135 + col_i * 265
        box(cx, 460, -300, 210, 900, 90, shelf, 3)
        # Rows of carved stone shelves packed with ancient tomes
        for row_y in range(110, 830, 115):
            box(cx, row_y + 42, -245, 198, 12, 48, shelf, 1)
            tx = cx - 86
            while tx < cx + 76:
                bw = u(14, 26)
                bh = u(54, 78)
                box(tx + bw * 0.5, row_y + 36 - bh * 0.5, -240, bw - 2, bh, 34, random.choice([tome_a, tome_b, tome_c]), 1)
                tx += bw
    # Foreground colonnade + warm suspended lanterns
    for i in range(5):
        lx = 160 + i * 320
        box(lx, 460, -70, 44, 920, 84, shelf, 3)
        arch(lx + 160, 215, -80, 138, 24, 80, shelf)
        tube([(lx + 160, 0, -40), (lx + 160, 255 + (i % 2) * 55, -40)], 2.2, shelf)
        bulb(lx + 160, 268 + (i % 2) * 55, -40, 13, 18, 13, lamp)
    save('bg_archive')

# 5. Expansion Special Relics Sheet (`relics_v2.png` 1080x360 = 3 cells of 360x360)
#    Cell 0: Hover Core (anti-gravity floating prism cube)
#    Cell 1: Anvil Counterweight (massive double-banded iron monolith)
#    Cell 2: Standing Sanctuary Brazier (dark iron bowl + glowing amber flame)
if 'relics_v2' in sys.argv or 'all' in sys.argv:
    begin(1080, 360, 1.0, 303, (1.0, .82, .56), (.42, .72, .96), 1.15)
    dark_metal = mat('RelDark', '1a242e', .34, .78, 9)
    heavy_iron = mat('RelIron', '22262e', .46, .82, 11)
    brass = mat('RelBrass', 'dda049', .28, .72, 6)
    cyan_core = mat('RelCyan', '5cffe9', .15, .1, 0, 5.0)
    amber_fire = mat('RelFire', 'ffae42', .18, .05, 0, 5.5)

    # Cell 0 (cx=180, cy=180): Hover Core (floating octagonal anti-gravity cube)
    cx, cy = 180, 180
    box(cx, cy, 0, 172, 172, 120, dark_metal, 14)
    box(cx, cy, 18, 144, 144, 96, brass, 8)
    box(cx, cy, 34, 114, 114, 72, dark_metal, 6)
    # Floating luminous rune strips & glowing anti-G ring core
    bulb(cx, cy, 56, 36, 36, 30, cyan_core)
    for dy in [-66, 66]:
        box(cx, cy + dy, 54, 120, 14, 16, cyan_core, 2)
    for dx in [-66, 66]:
        box(cx + dx, cy, 54, 14, 120, 16, cyan_core, 2)

    # Cell 1 (cx=540, cy=180): Heavy Anvil Counterweight
    cx, cy = 540, 180
    # Top forged ring handle
    tube([(cx + 34 * cos(k * pi / 16), cy - 92 + 34 * sin(k * pi / 16), 20) for k in range(33)], 9.5, brass)
    # Tapered massive dark iron body
    box(cx, cy - 38, 10, 170, 56, 120, heavy_iron, 7)
    box(cx, cy + 16, 6, 140, 74, 112, heavy_iron, 6)
    box(cx, cy + 72, 10, 198, 58, 124, heavy_iron, 8)
    # Double riveted brass stress bands
    for by in [-12, 46]:
        box(cx, cy + by, 52, 178, 16, 26, brass, 3)
        for rx in [-62, 0, 62]:
            disk(cx + rx, cy + by, 68, 7, 8, brass, 2)

    # Cell 2 (cx=900, cy=180): Standing Sanctuary Brazier
    cx, cy = 900, 180
    box(cx, cy + 106, 0, 96, 24, 96, dark_metal, 4)
    box(cx, cy + 48, 0, 34, 104, 34, dark_metal, 4)
    box(cx, cy - 6, 8, 134, 48, 116, brass, 10)
    box(cx, cy + 10, 22, 110, 24, 104, dark_metal, 6)
    bulb(cx, cy - 42, 32, 36, 52, 32, amber_fire)
    bulb(cx - 18, cy - 28, 38, 22, 34, 22, amber_fire)
    bulb(cx + 18, cy - 28, 38, 22, 34, 22, amber_fire)

    save('relics_v2')
