"""AGAIN — Blender 5.3 Cycles Dark-Atmospheric 2.5D Asset Foundry.
Renders distinct dark-chiaroscuro backdrops, per-stage material architectures,
articulated cast, special relics, foreground parallax frame, and a 3D stone tile
for the player Stage Workshop (Level Editor).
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
s.world.node_tree.nodes['Background'].inputs[0].default_value = (.12, .16, .22, 1)
s.world.node_tree.nodes['Background'].inputs[1].default_value = 0.75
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
        ramp.color_ramp.elements[0].position = .26
        ramp.color_ramp.elements[1].position = .76
        ramp.color_ramp.elements[0].color = [.24 * t for t in c[:3]] + [1]
        ramp.color_ramp.elements[1].color = c
        link(n.outputs[0], ramp.inputs[0])
        link(ramp.outputs[0], p.inputs[0])
        bump = nodes.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value = .42
        bump.inputs['Distance'].default_value = .034
        link(n.outputs[0], bump.inputs['Height'])
        link(bump.outputs[0], p.inputs['Normal'])
    return m

# Core & Per-Biome Materials (Dark Chiaroscuro Indie Palette)
stone = mat('Slate', '1f323a', .8, 0, 6)
basalt = mat('Basalt', '0d1822', .68, 0, 4)
lead = mat('BlackIron', '14222c', .38, .66, 9)
rust = mat('OxidizedBronze', '7e4d2b', .54, .60, 13)
brass = mat('BellBrass', 'd6913d', .32, .65, 7)
light = mat('WornGold', 'ffbe6b', .26, .56)
rim = mat('MoonRim', '7c9399', .55, .15, 17)
oak = mat('Cedar', '7c4727', .48, .05, 9)
plank = mat('Planks', 'b87039', .53, .1, 17)
lichen = mat('Lichen', '465e46', .95, 0, 13)
dark = mat('Shadow', '091017', .90)
amber = mat('AmberGlow', 'ffaa33', .24, .1, 0, 4.0)
obsidian = mat('Obsidian', '141622', .36, .32, 11)
obsidian_trim = mat('ObsidianTrim', '26283b', .45, .25, 8)
rune_gold = mat('RuneGold', 'ffd875', .2, .4, 0, 4.5)
coral = mat('CoralCopper', 'df5a3f', .35, .45, 8)
teal_glow = mat('TealGlow', '4ff5dc', .2, .15, 0, 4.0)
cork = mat('Cork', 'd9b07c', .78, 0, 22)
seaglass = mat('SeaGlass', '9efce8', .18, .05, 0, 3.0)

# Distinct Biome Palettes so stages NEVER look monotonous!
crimson_stone = mat('CrimsonStone', '2b1e29', .75, .05, 7)
crimson_dark = mat('CrimsonDark', '160f18', .72, .05, 5)
copper_dark = mat('CopperDark', '241a16', .58, .42, 8)
copper_plate = mat('CopperPlate', '4b3123', .48, .55, 10)
abyss_teal = mat('AbyssTeal', '102930', .72, .1, 7)
abyss_rim = mat('AbyssRim', '4fa39e', .45, .2, 15)
eclipse_rock = mat('EclipseRock', '1c182b', .66, .18, 6)
eclipse_rim = mat('EclipseRim', '9b7ec8', .48, .25, 14)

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

def disk(x, y, z, R, d, m, bev=1, verts=64):
    b.ops.mesh.primitive_cylinder_add(vertices=verts, radius=R * .01, depth=d * .01, location=vec(x, y, z), rotation=(pi / 2, 0, 0))
    return finish(b.context.object, m, bev)

def bulb(x, y, z, rx, ry, rz, m):
    b.ops.mesh.primitive_uv_sphere_add(segments=36, ring_count=24, location=vec(x, y, z))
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
    for j in range(65):
        a = j * pi / 64
        v.extend([vec(x + rad * cos(a), y - rad * sin(a), z + off) for rad, off in [(r_in, 0), (r_in + t, 0), (r_in + t, d), (r_in, d)]])
        if j:
            for i in range(4):
                k = 4 * j
                f.append([k + i, k - 4 + i, k - 4 + (i + 1) % 4, k + (i + 1) % 4])
    mesh('Rib', v, f, m)

def begin(W, H, scale=1, seed=43, key_col=(1.0, .74, .44), fill_col=(.34, .58, .88), mood=1.0):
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

    area(.74, -.26, .18, 2900, .34, key_col)
    area(.84, -.20, -.24, 4100, .22, key_col)
    area(.08, .22, .52, 760, .48, fill_col)

def save(name):
    out_dir = root.parent / 'assets' / 'textures'
    out_dir.mkdir(parents=True, exist_ok=True)
    r.filepath = str(out_dir / (name + '.png'))
    b.ops.wm.save_as_mainfile(filepath=str(root / (name + '.blend')), compress=True, relative_remap=False)
    b.ops.render.render(write_still=True)

# 1. Backdrop 0: Subterranean Candlelit Crypt (Stage 1)
if 'bg_crypt' in sys.argv:
    begin(1600, 900, 1.0, 31, (1.0, .72, .38), (.25, .45, .65), 0.92)
    fog = [mat('CryptFog' + str(i), c, .98, 0, 3, .22) for i, c in enumerate(['2d3f4a', '202f38', '152028'])]
    for j, m in enumerate(fog):
        for i in range(11):
            x = i * 158 + u(-35, 35)
            h = u(620, 900)
            box(x, 480 + j * 40, -520 + j * 165, u(70, 130), h, 110, m, 3)
    for i in range(6):
        x = 130 + i * 270
        box(x, 520, -55, 58, 780, 95, basalt, 4)
        arch(x + 135, 310, -75, 115, 32, 95, stone)
        # Hanging ironrazier / sanctuary lantern silhouettes
        tube([(x + 135, 0, -30), (x + 135, 210 + (i % 2) * 45, -30)], 2.4, lead)
        bulb(x + 135, 222 + (i % 2) * 45, -30, 14, 18, 14, amber)
    save('bg_crypt')

# 2. Backdrop 1: Sunken Giant Clockwork Shaft (Stage 2 & Stage 4)
if 'bg_clockwork' in sys.argv:
    begin(1600, 900, 1.0, 55, (1.0, .68, .35), (.32, .50, .72), 0.95)
    gear_bg = mat('GearBg', '232b35', .65, .45, 6)
    gear_brz = mat('GearBronze', '4f3926', .52, .55, 8)
    # Massive sunken clockwork gears & pendulum rods in deep shadow
    for gx, gy, gr, m in [(320, 340, 250, gear_bg), (1240, 290, 290, gear_brz), (810, 560, 210, gear_bg)]:
        tube([(gx + gr * cos(k * pi / 32), gy + gr * sin(k * pi / 32), -240) for k in range(65)], 16, m)
        tube([(gx + gr * 0.68 * cos(k * pi / 32), gy + gr * 0.68 * sin(k * pi / 32), -230) for k in range(65)], 10, m)
        disk(gx, gy, -230, 46, 26, lead, 3)
        for tooth in range(16):
            a = tooth * pi / 8
            box(gx + (gr + 18) * cos(a), gy + (gr + 18) * sin(a), -240, 26, 28, 22, m, 2, -a)
        for spoke in range(6):
            a = spoke * pi / 3
            box(gx + gr * 0.5 * cos(a), gy + gr * 0.5 * sin(a), -235, gr, 16, 16, m, 2, -a)
    for x in [180, 790, 1420]:
        box(x, 450, -90, 42, 920, 80, basalt, 3)
        for y in range(140, 820, 170):
            disk(x, y, -45, 16, 14, rust, 2)
    save('bg_clockwork')

# 3. Backdrop 2: Stormy Dusk Canyon & Wind Aqueducts (Stage 3 & Stage 5)
if 'ruins_wind' in sys.argv:
    begin(1600, 900, 1.0, 91, (.95, .64, .48), (.35, .52, .78), 0.90)
    fog = [mat('DuskCanyon' + str(i), c, .98, 0, 3, .24) for i, c in enumerate(['3a3548', '28293b', '1a1f2e'])]
    for j, m in enumerate(fog):
        for i in range(9):
            x = 80 + i * 190 + u(-40, 40)
            y = 150 + j * 120 + u(-70, 80)
            w = u(55, 115)
            box(x, y + 430, -560 + j * 175, w, 860, u(60, 120), m, 3)
            box(x, y - 10, -560 + j * 175, w * 0.55, 42, 48, m, 2)
    for i in range(5):
        x = 120 + i * 340
        box(x, 600, -50, 44, 680, 88, crimson_stone, 3)
        arch(x + 170, 380, -70, 145, 28, 90, crimson_stone)
        box(x + 170, 232, -30, 340, 26, 95, basalt, 2)
    for y in [180, 310, 440]:
        tube([(i * 55, y + sin(pi * i / 29) * 58, 120) for i in range(30)], 2.2, lead)
    save('ruins_wind')

# 4. Backdrop 3: Eclipse Cathedral & Floating Monoliths (Stage 6 Finale)
if 'ruins_shrine' in sys.argv:
    begin(1600, 900, 1.0, 108, (.92, .68, 1.0), (.32, .38, .75), 0.92)
    fog = [mat('EclipseFog' + str(i), c, .98, 0, 2, .30) for i, c in enumerate(['3e335c', '292242', '18142b'])]
    for j, m in enumerate(fog):
        for i in range(10):
            x = 60 + i * 170 + u(-45, 45)
            y = 190 + j * 115 + u(-95, 85)
            w = u(70, 136)
            box(x, y + 420, -560 + j * 180, w, 840, u(70, 140), m, 4)
            if i % 2 == 1:
                box(x + u(-14, 14), y - 70 - u(10, 45), -540 + j * 180, w * 0.65, 36, 54, m, 3, u(-0.22, 0.22))
    for x in [210, 800, 1390]:
        box(x, 560, -35, 62, 740, 104, eclipse_rock, 4)
        arch(x, 260, -60, 220, 34, 96, eclipse_rock)
    tube([(1020 + 210 * cos(k * pi / 32), 245 + 210 * sin(k * pi / 32), -90) for k in range(65)], 4.8, brass)
    tube([(1020 + 166 * cos(k * pi / 32), 245 + 166 * sin(k * pi / 32), -85) for k in range(65)], 2.6, rune_gold)
    save('ruins_shrine')

# 5. Tileable 3D Stone Block Sprite for Custom Stage Workshop (`ledge_tile.png` 256x256)
if 'ledge_tile' in sys.argv:
    begin(256, 256, 1.0, 64, (1.0, .78, .50), (.36, .62, .90), 1.05)
    box(128, 136, -40, 248, 236, 120, basalt, 4)
    for row, yy, hh in [(0, 56, 68), (1, 132, 76), (2, 212, 74)]:
        for col_i in range(2):
            xx = 66 + col_i * 124 + (18 if row == 1 else -12) * (1 if col_i == 0 else -1)
            ww = 118
            box(128 + (col_i - 0.5) * 122, yy, 6, 118, hh - 4, 48, stone if (row + col_i) % 2 == 0 else basalt, 4)
    box(128, 20, 26, 250, 26, 68, stone, 3)
    box(128, 7, 46, 250, 7, 28, rim, 1)
    box(128, 38, 42, 250, 8, 22, lead, 1)
    for x in [22, 234]:
        box(x, 26, 56, 20, 38, 18, rust, 2)
        disk(x, 22, 68, 5, 6, light, 1)
    save('ledge_tile')

# 6. Sculpted Stage Architectures with Distinct Per-Stage Material Themes!
PALETTES = [
    # Stage 0 (1): Mossy Midnight Crypt
    (basalt, stone, rim, rust, lichen, (1.0, .74, .42), (.32, .56, .85)),
    # Stage 1 (2): Bronze & Iron Clockwork Well (Rewind Snap Tutorial)
    (copper_dark, copper_plate, light, brass, rust, (1.0, .68, .36), (.35, .52, .76)),
    # Stage 2 (3): Stormy Crimson-Slate Sundered Bridge (Hijack & Split)
    (crimson_dark, crimson_stone, rim, rust, lichen, (.98, .66, .52), (.38, .50, .86)),
    # Stage 3 (4): Gilded Obsidian Vault (Stillstone Anchor & Pulley)
    (obsidian, obsidian_trim, light, brass, brass, (1.0, .80, .48), (.35, .48, .82)),
    # Stage 4 (5): Bioluminescent Abyssal Sluice (Tide & Wind Hybrid)
    (basalt, abyss_teal, abyss_rim, rust, lichen, (.82, .96, .88), (.24, .68, .78)),
    # Stage 5 (6): Violet-Obsidian Eclipse Shrine (Finale Rescue)
    (crimson_dark, eclipse_rock, eclipse_rim, brass, rust, (.96, .74, 1.0), (.36, .38, .84)),
]

def build_stage(idx, name, ledges, accents=None):
    base_m, mid_m, top_rim, brk_m, vine_m, kcol, fcol = PALETTES[idx]
    begin(1600, 900, 1.0, 43 + idx * 11, kcol, fcol, 0.96)
    for start, end, top, bottom in ledges:
        w = end - start
        c = (start + end) * .5
        h_tot = bottom - top
        box(c, (bottom + top) / 2, -125, w, h_tot, 206, base_m, 3)
        n = max(1, round(w / 92))
        for i in range(n):
            x = start + w / n * (i + .5)
            y = top
            while y < bottom:
                bh = min(bottom - y, u(140, 250))
                if bh < 18:
                    bh = bottom - y
                z = u(-21, 3)
                box(x, y + .5 * bh, z, w / n - 1, bh - 1, 45, random.choice([base_m, mid_m, base_m]), 3)
                y += bh
            box(x, top + min(16, h_tot * .4), 27, w / n - 1, min(31, h_tot * .7), 64, mid_m, 2)
            box(x, top + 3, 48, w / n - 1, 6, 25, top_rim, 1)
        if h_tot > 60:
            box(c, top + 40, 44, w, 10, 21, lead)
            for x in [start + 16, end - 16]:
                if 0 < x < 1600:
                    box(x, top + 29, 60, 22, 54, 19, brk_m, 2)
                    disk(x, top + 23, 73, 6, 6, light, 1)
                    box(x, top + 5, 61, 24, 10, 24, light)
        if idx != 3: # Keep gilded obsidian vault sleek & geometric
            for j in range(max(1, int(w / 56))):
                x = u(max(8, start + 18), min(1592, end - 18))
                bulb(x, top + 10, 64, u(7, 24), u(2, 5), 6, vine_m)
        if w > 200 and h_tot > 180:
            for x in range(int(start + 88), int(end - 30), 178):
                bh = min(430, h_tot - 70)
                box(x, top + 55 + bh * .5, 42, 47, bh, 37, base_m, 3)
                box(x, top + 85, 47, 61, 68, 44, mid_m, 3)
    if accents:
        accents()
    save(name)

STAGE_LEDGES = {
    # Stage 0 (1): Hall of First Echoes (Gentle intro: walk, jump, R echo, shoulder vault!)
    'stage_0': [
        (-20, 420, 640, 960),
        (420, 1060, 690, 960),
        (1060, 1620, 445, 960),
    ],
    # Stage 1 (2): The Abyssal Well (Step-by-step Rewind Snap mastery!)
    'stage_1': [
        (-20, 550, 485, 960),
        (550, 990, 770, 960),
        (990, 1620, 355, 960),
    ],
    # Stage 2 (3): The Sundered Span (Self-Throw Hijacking + Shift+R Mid-Loop Split)
    'stage_2': [
        (-20, 480, 620, 960),
        (1030, 1620, 535, 960),
    ],
    # Stage 3 (4): Altar of the Stillstone (Stillstone Anchor Rewind + Pulley)
    'stage_3': [
        (-20, 130, 560, 715),
        (-20, 660, 700, 960),
        (1085, 1620, 345, 960),
    ],
    # Stage 4 (5): The Sunken Sluice (Rising Tide + Drift Core + Stillstone + Bounce Orb)
    'stage_4': [
        (-20, 390, 420, 960),
        (390, 1100, 720, 960),
        (1100, 1620, 345, 960),
    ],
    # Stage 5 (6): Sanctuary of the Eclipse (Finale: Low-G + Updraft + Lantern Rescue!)
    'stage_5': [
        (-20, 430, 620, 960),
        (690, 895, 480, 960),
        (1140, 1620, 340, 960),
    ],
}

def acc_1():
    # Glowing golden energy chevrons along the Rewind Snap well walls!
    for y in [555, 625, 695]:
        box(574, y, 62, 28, 9, 14, brass, 1)
        box(966, y, 62, 28, 9, 14, brass, 1)
    disk(770, 800, 56, 38, 14, lead, 2)
    disk(770, 800, 66, 24, 10, rune_gold, 2)

def acc_3():
    # Gilded hourglass relief behind Stillstone altar
    disk(545, 755, 58, 32, 12, brass, 2)
    disk(545, 755, 66, 18, 8, rune_gold, 1)

def acc_4():
    for y in [585, 465]:
        box(1130, y, 66, 68, 10, 16, brass, 2)
        disk(1110, y, 76, 8, 8, teal_glow, 1)

def acc_5():
    box(1360, 326, -15, 168, 28, 80, brass, 3)
    for dx in [-72, 72]:
        box(1360 + dx, 240, -25, 22, 165, 54, eclipse_rock, 2)
        disk(1360 + dx, 162, 6, 15, 16, rune_gold, 2)

ACCENTS = {'stage_1': acc_1, 'stage_3': acc_3, 'stage_4': acc_4, 'stage_5': acc_5}

for idx in range(6):
    key = f'stage_{idx}'
    if key in sys.argv or 'all_new' in sys.argv:
        build_stage(idx, key, STAGE_LEDGES[key], ACCENTS.get(key))
