import os
from collections import deque
import bpy
import numpy as np

SRC = os.environ.get("AGAIN_PILOT_SRC", os.path.join(os.path.dirname(os.path.abspath(__file__)), "pilot_source"))
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "pilot")
os.makedirs(OUT, exist_ok=True)

FILES = {
    "far": os.path.join(SRC, "gothic_sanctuary_far_backdrop_1798331855809.jpg"),
    "mid": os.path.join(SRC, "midground_ruins_cutout_1798331846550.jpg"),
    "rock": os.path.join(SRC, "dark_rock_interior_texture_v2_1798331872222.jpg"),
    "rims": os.path.join(SRC, "gothic_terrain_edge_atlas_1798331858951.jpg"),
    "arch": os.path.join(SRC, "gothic_prop_atlas_2x2_1798331849445.jpg"),
    "mech": os.path.join(SRC, "gothic_puzzle_prop_atlas_2x2_ortho_1798331871228.jpg"),
    "child_a": os.path.join(SRC, "child_cloak_sprite_sheet_3x2_1798331853702.jpg"),
    "fg": os.path.join(SRC, "cavern_foreground_frame_1798331846838.jpg"),
}

def load_rgba_topdown(path):
    img = bpy.data.images.load(path, check_existing=False)
    w, h = img.size[0], img.size[1]
    arr = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(arr)
    bpy.data.images.remove(img)
    arr = arr.reshape((h, w, 4))
    return arr[::-1].copy()

def save_rgba_topdown(arr, path):
    h, w, _ = arr.shape
    flipped = np.clip(arr[::-1], 0.0, 1.0).astype(np.float32)
    name = os.path.basename(path)
    if name in bpy.data.images:
        bpy.data.images.remove(bpy.data.images[name])
    img = bpy.data.images.new(name, width=w, height=h, alpha=True, float_buffer=False)
    img.colorspace_settings.name = 'Non-Color' if path.endswith('_n.png') else 'sRGB'
    img.pixels.foreach_set(flipped.ravel())
    img.filepath_raw = path
    img.file_format = 'PNG'
    img.save()
    bpy.data.images.remove(img)
    print(f"Saved {path} ({w}x{h})")

def resize_bilinear(arr, new_w, new_h):
    h, w, c = arr.shape
    if w == new_w and h == new_h:
        return arr.copy()
    # Simple separable area/bilinear resize (good crispness for downscale & upscale)
    ys = np.linspace(0.0, max(0.0, h - 1.0), new_h, dtype=np.float32)
    xs = np.linspace(0.0, max(0.0, w - 1.0), new_w, dtype=np.float32)
    y0 = np.floor(ys).astype(np.int32)
    x0 = np.floor(xs).astype(np.int32)
    y1 = np.minimum(y0 + 1, h - 1)
    x1 = np.minimum(x0 + 1, w - 1)
    wy = (ys - y0)[:, None, None]
    wx = (xs - x0)[None, :, None]
    top = arr[y0[:, None], x0[None, :]] * (1.0 - wx) + arr[y0[:, None], x1[None, :]] * wx
    bot = arr[y1[:, None], x0[None, :]] * (1.0 - wx) + arr[y1[:, None], x1[None, :]] * wx
    return top * (1.0 - wy) + bot * wy

def resize_fit(arr, new_w, new_h):
    # Box average downscale when shrinking > 1.5x to prevent aliasing
    cur = arr
    while cur.shape[0] >= new_h * 2 and cur.shape[1] >= new_w * 2:
        hh = (cur.shape[0] // 2) * 2
        ww = (cur.shape[1] // 2) * 2
        cur = 0.25 * (cur[0:hh:2, 0:ww:2] + cur[1:hh:2, 0:ww:2] + cur[0:hh:2, 1:ww:2] + cur[1:hh:2, 1:ww:2])
    return resize_bilinear(cur, new_w, new_h)

def flood_remove_white(cell, seed_min=0.83, fill_luma=0.78, sat_max=0.16, soft_hi=0.92, soft_lo=0.64, strip_shadow=False):
    out = cell.copy()
    h, w, _ = out.shape
    rgb = out[:, :, :3]
    mx = np.max(rgb, axis=2)
    mn = np.min(rgb, axis=2)
    sat = mx - mn
    luma = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]

    # Candidate exterior background mask (preserves warm embers/bronze/ivory eyes inside ink outline!)
    if strip_shadow:
        cand = (luma > fill_luma - 0.08) & (sat < 0.11)
    else:
        cand = (luma > fill_luma) & (sat < sat_max)

    visited = np.zeros((h, w), dtype=bool)
    q = deque()

    def try_seed(y, x):
        if not visited[y, x] and mn[y, x] > seed_min and sat[y, x] < sat_max:
            visited[y, x] = True
            q.append((y, x))

    for x in range(w):
        try_seed(0, x)
        try_seed(h - 1, x)
    for y in range(h):
        try_seed(y, 0)
        try_seed(y, w - 1)

    while q:
        y, x = q.popleft()
        if y > 0 and not visited[y - 1, x] and cand[y - 1, x]:
            visited[y - 1, x] = True
            q.append((y - 1, x))
        if y + 1 < h and not visited[y + 1, x] and cand[y + 1, x]:
            visited[y + 1, x] = True
            q.append((y + 1, x))
        if x > 0 and not visited[y, x - 1] and cand[y, x - 1]:
            visited[y, x - 1] = True
            q.append((y, x - 1))
        if x + 1 < w and not visited[y, x + 1] and cand[y, x + 1]:
            visited[y, x + 1] = True
            q.append((y, x + 1))

    # Build 2px dilated adjacency ring around visited background for smooth fringe decontamination
    adj = np.zeros((h, w), dtype=bool)
    for dy, dx in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
        shifted = np.zeros((h, w), dtype=bool)
        sy0 = max(0, -dy); sy1 = h - max(0, dy)
        sx0 = max(0, -dx); sx1 = w - max(0, dx)
        shifted[sy0 + dy:sy1 + dy, sx0 + dx:sx1 + dx] = visited[sy0:sy1, sx0:sx1]
        adj |= shifted
    adj2 = adj.copy()
    for dy, dx in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
        shifted = np.zeros((h, w), dtype=bool)
        sy0 = max(0, -dy); sy1 = h - max(0, dy)
        sx0 = max(0, -dx); sx1 = w - max(0, dx)
        shifted[sy0 + dy:sy1 + dy, sx0 + dx:sx1 + dx] = adj[sy0:sy1, sx0:sx1]
        adj2 |= shifted

    out[:, :, 3] = 1.0
    out[visited, 3] = 0.0

    # Clean white anti-aliased fringe along exterior edges ONLY
    edge = adj2 & (~visited) & (sat < 0.20) & (luma > soft_lo)
    a_edge = np.clip((soft_hi - luma[edge]) / max(0.05, soft_hi - soft_lo), 0.0, 1.0)
    out[edge, 3] = a_edge
    # Decontaminate white mix
    denom = np.maximum(a_edge[:, None], 0.12)
    out[edge, :3] = np.clip((out[edge, :3] - (1.0 - a_edge[:, None])) / denom, 0.0, 1.0)

    # Zero RGB inside fully transparent background to prevent white bleed on linear filtering
    zero_mask = out[:, :, 3] < 0.02
    out[zero_mask, 3] = 0.0
    out[zero_mask, :3] = 0.0
    return out

def flood_remove_interior_white(cell, min_area_luma=0.90, sat_max=0.09):
    # For midground gothic arch openings (removes isolated pure-white window holes cleanly)
    out = cell.copy()
    rgb = out[:, :, :3]
    mx = np.max(rgb, axis=2)
    mn = np.min(rgb, axis=2)
    sat = mx - mn
    luma = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]
    holes = (luma > min_area_luma) & (sat < sat_max) & (out[:, :, 3] > 0.5)
    out[holes, 3] = 0.0
    out[holes, :3] = 0.0
    # Slight feather around holes
    soft = (luma > 0.78) & (sat < 0.12) & (out[:, :, 3] > 0.5)
    adj = np.zeros(holes.shape, dtype=bool)
    for dy, dx in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
        sh = np.zeros(holes.shape, dtype=bool)
        sy0 = max(0, -dy); sy1 = holes.shape[0] - max(0, dy)
        sx0 = max(0, -dx); sx1 = holes.shape[1] - max(0, dx)
        sh[sy0 + dy:sy1 + dy, sx0 + dx:sx1 + dx] = holes[sy0:sy1, sx0:sx1]
        adj |= sh
    ring = adj & soft
    a = np.clip((0.92 - luma[ring]) / 0.20, 0.0, 1.0)
    out[ring, 3] = a
    out[ring, :3] = np.clip((out[ring, :3] - (1.0 - a[:, None])) / np.maximum(a[:, None], 0.15), 0.0, 1.0)
    return out

def crop_to_alpha(cell, thresh=0.10):
    ys, xs = np.where(cell[:, :, 3] > thresh)
    if ys.size == 0:
        return cell
    y0, y1 = max(0, int(ys.min()) - 2), min(cell.shape[0], int(ys.max()) + 3)
    x0, x1 = max(0, int(xs.min()) - 2), min(cell.shape[1], int(xs.max()) + 3)
    return cell[y0:y1, x0:x1]

def place_in_cell(sprite, cw, ch, max_w, max_h, align="bottom", bottom_pad=24, target_h=None):
    canvas = np.zeros((ch, cw, 4), dtype=np.float32)
    sh, sw, _ = sprite.shape
    if sh < 2 or sw < 2:
        return canvas
    if target_h is not None:
        scale = min(float(target_h) / float(sh), float(max_w) / float(sw))
    else:
        scale = min(float(max_w) / float(sw), float(max_h) / float(sh))
    nw = max(1, int(round(sw * scale)))
    nh = max(1, int(round(sh * scale)))
    rs = resize_fit(sprite, nw, nh)
    x0 = (cw - nw) // 2
    if align == "bottom":
        y0 = ch - bottom_pad - nh
    elif align == "top":
        y0 = bottom_pad
    else:
        y0 = (ch - nh) // 2
    y0 = max(0, min(ch - nh, y0))
    x0 = max(0, min(cw - nw, x0))
    canvas[y0:y0 + nh, x0:x0 + nw] = rs
    return canvas

def bake_normal_map(rgba, strength=2.6):
    # Sobel height gradient from perceptual luminance (Godot 2D normal convention: +X right, +Y down/up matching OpenGL)
    rgb = rgba[:, :, :3]
    a = rgba[:, :, 3]
    h = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]
    # Pad replicate for smooth border gradients
    hp = np.pad(h, 1, mode='edge')
    gx = (
        (hp[:-2, 2:] + 2.0 * hp[1:-1, 2:] + hp[2:, 2:]) -
        (hp[:-2, :-2] + 2.0 * hp[1:-1, :-2] + hp[2:, :-2])
    ) * 0.25 * strength
    gy = (
        (hp[2:, :-2] + 2.0 * hp[2:, 1:-1] + hp[2:, 2:]) -
        (hp[:-2, :-2] + 2.0 * hp[:-2, 1:-1] + hp[:-2, 2:])
    ) * 0.25 * strength
    # Godot gl_compatibility expects OpenGL tangent normal (+Y up -> negate top-down gy!)
    nx = -gx
    ny = gy
    nz = np.ones_like(nx)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    nx /= ln
    ny /= ln
    nz /= ln
    out = np.zeros_like(rgba)
    out[:, :, 0] = np.clip(nx * 0.5 + 0.5, 0.0, 1.0)
    out[:, :, 1] = np.clip(ny * 0.5 + 0.5, 0.0, 1.0)
    out[:, :, 2] = np.clip(nz * 0.5 + 0.5, 0.0, 1.0)
    out[:, :, 3] = 1.0
    # Flatten normals cleanly on transparent pixels
    zero = a < 0.05
    out[zero, 0] = 0.5
    out[zero, 1] = 0.5
    out[zero, 2] = 1.0
    return out

def make_seamless_crossfade(arr, blend_frac=0.18):
    # Subtle offset diamond blend so texture tiles seamlessly horizontally & vertically
    h, w, c = arr.shape
    shifted = np.roll(np.roll(arr, h // 2, axis=0), w // 2, axis=1)
    yy = np.abs(np.linspace(-1.0, 1.0, h, dtype=np.float32))[:, None]
    xx = np.abs(np.linspace(-1.0, 1.0, w, dtype=np.float32))[None, :]
    d = np.maximum(xx, yy)
    t = np.clip((d - (1.0 - blend_frac * 2.0)) / max(0.01, blend_frac * 2.0), 0.0, 1.0)
    t = t * t * (3.0 - 2.0 * t)
    return arr * (1.0 - t[:, :, None]) + shifted * t[:, :, None]

# 1. Far Sanctuary Backdrop (1920x1080, luminous atmospheric slate-blue!)
far = load_rgba_topdown(FILES["far"])
far = resize_fit(far, 1920, 1080)
# Deepen very slightly so dark foreground silhouettes POP while keeping misty center glowing!
far[:, :, :3] = np.clip(np.power(np.clip(far[:, :, :3], 0.0, 1.0), 1.18) * np.array([0.82, 0.88, 0.94]), 0.0, 1.0)
far[:, :, 3] = 1.0
print("far mean luma:", float(np.mean(0.299 * far[:, :, 0] + 0.587 * far[:, :, 1] + 0.114 * far[:, :, 2])))
save_rgba_topdown(far, os.path.join(OUT, "bg_far_sanctuary.png"))

# 2. Midground Ruins Cutout (1920x1080 RGBA)
mid = load_rgba_topdown(FILES["mid"])
mid = flood_remove_white(mid, seed_min=0.84, fill_luma=0.80, sat_max=0.14, soft_hi=0.94, soft_lo=0.70)
mid = flood_remove_interior_white(mid, min_area_luma=0.91, sat_max=0.08)
mid = resize_fit(mid, 1920, 1080)
save_rgba_topdown(mid, os.path.join(OUT, "bg_mid_ruins.png"))

# 3. Seamless Dark Volcanic Rock Interior Texture + Normal Map (1024x1024)
rock = load_rgba_topdown(FILES["rock"])
rock = resize_fit(rock, 1024, 1024)
rock = make_seamless_crossfade(rock, blend_frac=0.14)
rock[:, :, 3] = 1.0
print("rock mean luma:", float(np.mean(0.299 * rock[:, :, 0] + 0.587 * rock[:, :, 1] + 0.114 * rock[:, :, 2])))
save_rgba_topdown(rock, os.path.join(OUT, "terrain_rock_body.png"))
save_rgba_topdown(bake_normal_map(rock, strength=3.6), os.path.join(OUT, "terrain_rock_body_n.png"))

# 4. Terrain Rim Caps 2x2 (1024x1024 RGBA + Normal)
rims_src = load_rgba_topdown(FILES["rims"])
rh, rw, _ = rims_src.shape
rims_out = np.zeros((1024, 1024, 4), dtype=np.float32)
rim_configs = [
    (0, 0, "top", 22, 496, 360, False),    # ledge cap strip
    (1, 0, "top", 22, 460, 460, False),    # cliff shoulder corner
    (0, 1, "top", 12, 496, 380, False),    # jagged hanging ceiling
    (1, 1, "bottom", 18, 490, 420, True),  # sloped rubble (strip pale gray shadow!)
]
for ci, ri, al, pad, mw, mh, shd in rim_configs:
    q = rims_src[ri * (rh // 2):(ri + 1) * (rh // 2), ci * (rw // 2):(ci + 1) * (rw // 2)]
    cut = flood_remove_white(q, seed_min=0.82, fill_luma=0.78, sat_max=0.16, soft_hi=0.90, soft_lo=0.60, strip_shadow=shd)
    cropped = crop_to_alpha(cut, thresh=0.14)
    rims_out[ri * 512:(ri + 1) * 512, ci * 512:(ci + 1) * 512] = place_in_cell(cropped, 512, 512, mw, mh, align=al, bottom_pad=pad)
save_rgba_topdown(rims_out, os.path.join(OUT, "terrain_rim_caps.png"))
save_rgba_topdown(bake_normal_map(rims_out, strength=3.0), os.path.join(OUT, "terrain_rim_caps_n.png"))

# 5. Gothic Arch Props 2x2 (1024x1024 RGBA + Normal)
arch_src = load_rgba_topdown(FILES["arch"])
ah, aw, _ = arch_src.shape
arch_out = np.zeros((1024, 1024, 4), dtype=np.float32)
arch_configs = [
    (0, 0, "bottom", 26, 460, 440), # iron ember bowl
    (1, 0, "bottom", 20, 400, 470), # broken fluted column
    (0, 1, "bottom", 20, 420, 460), # hooded child statue w/ bell
    (1, 1, "top", 22, 430, 460),    # tattered oxblood pennant
]
for ci, ri, al, pad, mw, mh in arch_configs:
    q = arch_src[ri * (ah // 2):(ri + 1) * (ah // 2), ci * (aw // 2):(ci + 1) * (aw // 2)]
    cut = flood_remove_white(q, seed_min=0.84, fill_luma=0.80, sat_max=0.15, soft_hi=0.92, soft_lo=0.66)
    cropped = crop_to_alpha(cut, thresh=0.12)
    arch_out[ri * 512:(ri + 1) * 512, ci * 512:(ci + 1) * 512] = place_in_cell(cropped, 512, 512, mw, mh, align=al, bottom_pad=pad)
save_rgba_topdown(arch_out, os.path.join(OUT, "props_arch_pilot.png"))
save_rgba_topdown(bake_normal_map(arch_out, strength=2.6), os.path.join(OUT, "props_arch_pilot_n.png"))

# 6. Puzzle Mechanism Props 2x2 (1024x1024 RGBA + Normal)
mech_src = load_rgba_topdown(FILES["mech"])
mh_s, mw_s, _ = mech_src.shape
mech_out = np.zeros((1024, 1024, 4), dtype=np.float32)
mech_configs = [
    (0, 0, "bottom", 24, 450, 430), # oak-and-iron relic crate
    (1, 0, "bottom", 18, 360, 476), # stone portcullis gate slab
    (0, 1, "bottom", 22, 470, 420), # crooked iron bramble spikes
    (1, 1, "bottom", 24, 480, 320), # bronze pressure plate slab
]
for ci, ri, al, pad, mw, mh in mech_configs:
    q = mech_src[ri * (mh_s // 2):(ri + 1) * (mh_s // 2), ci * (mw_s // 2):(ci + 1) * (mw_s // 2)]
    cut = flood_remove_white(q, seed_min=0.84, fill_luma=0.80, sat_max=0.15, soft_hi=0.92, soft_lo=0.66)
    cropped = crop_to_alpha(cut, thresh=0.12)
    mech_out[ri * 512:(ri + 1) * 512, ci * 512:(ci + 1) * 512] = place_in_cell(cropped, 512, 512, mw, mh, align=al, bottom_pad=pad)
save_rgba_topdown(mech_out, os.path.join(OUT, "props_mech_pilot.png"))
save_rgba_topdown(bake_normal_map(mech_out, strength=2.6), os.path.join(OUT, "props_mech_pilot_n.png"))

# 7. Stylized Child Pilgrim Sheet A 3x2 (1200x800 RGBA, foot anchored at y = 368 inside 400x400 cell!)
ca_src = load_rgba_topdown(FILES["child_a"])
ch_s, cw_s, _ = ca_src.shape
ca_out = np.zeros((800, 1200, 4), dtype=np.float32)
cell_w = cw_s // 3
cell_h = ch_s // 2
# Consistent height targets so child GENUINELY kneels & crouches shorter!
child_targets = [
    (0, 0, 308), # idle
    (1, 0, 232), # kneeling wake (much lower, cozy vulnerable!)
    (2, 0, 224), # low crouch
    (0, 1, 306), # run stride A
    (1, 1, 308), # run passing
    (2, 1, 304), # run stride B
]
for ci, ri, th in child_targets:
    q = ca_src[ri * cell_h:(ri + 1) * cell_h, ci * cell_w:(ci + 1) * cell_w]
    cut = flood_remove_white(q, seed_min=0.84, fill_luma=0.80, sat_max=0.15, soft_hi=0.92, soft_lo=0.66)
    cropped = crop_to_alpha(cut, thresh=0.12)
    print(f"child ({ci},{ri}) raw crop {cropped.shape[1]}x{cropped.shape[0]} -> target_h={th}")
    # bottom_pad = 400 - 368 = 32
    ca_out[ri * 400:(ri + 1) * 400, ci * 400:(ci + 1) * 400] = place_in_cell(
        cropped, 400, 400, 360, 348, align="bottom", bottom_pad=32, target_h=th
    )
save_rgba_topdown(ca_out, os.path.join(OUT, "child_pilgrim_a.png"))

# 8. Foreground Cavern Framing Silhouette (1600x900 RGBA)
fg = load_rgba_topdown(FILES["fg"])
fg = flood_remove_white(fg, seed_min=0.84, fill_luma=0.80, sat_max=0.15, soft_hi=0.92, soft_lo=0.66)
fg = flood_remove_interior_white(fg, min_area_luma=0.92, sat_max=0.07)
fg = resize_fit(fg, 1600, 900)
save_rgba_topdown(fg, os.path.join(OUT, "fg_silhouette.png"))

print("ALL PILOT ART PROCESSED SUCCESSFULLY!")
