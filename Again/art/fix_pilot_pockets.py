import os
import bpy
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "pilot")

def load_rgba(path):
    img = bpy.data.images.load(path, check_existing=False)
    w, h = img.size[0], img.size[1]
    arr = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(arr)
    bpy.data.images.remove(img)
    return arr.reshape((h, w, 4))[::-1].copy()

def save_rgba(arr, path):
    h, w, _ = arr.shape
    name = os.path.basename(path)
    if name in bpy.data.images:
        bpy.data.images.remove(bpy.data.images[name])
    img = bpy.data.images.new(name, width=w, height=h, alpha=True, float_buffer=False)
    img.colorspace_settings.name = 'Non-Color' if path.endswith('_n.png') else 'sRGB'
    img.pixels.foreach_set(np.clip(arr[::-1], 0.0, 1.0).astype(np.float32).ravel())
    img.filepath_raw = path
    img.file_format = 'PNG'
    img.save()
    bpy.data.images.remove(img)
    print(f"Cleaned {path}")

def bake_normal(rgba, strength=2.8):
    rgb = rgba[:, :, :3]
    a = rgba[:, :, 3]
    h = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]
    hp = np.pad(h, 1, mode='edge')
    gx = ((hp[:-2, 2:] + 2.0 * hp[1:-1, 2:] + hp[2:, 2:]) - (hp[:-2, :-2] + 2.0 * hp[1:-1, :-2] + hp[2:, :-2])) * 0.25 * strength
    gy = ((hp[2:, :-2] + 2.0 * hp[2:, 1:-1] + hp[2:, 2:]) - (hp[:-2, :-2] + 2.0 * hp[:-2, 1:-1] + hp[:-2, 2:])) * 0.25 * strength
    nx, ny, nz = -gx, gy, np.ones_like(gx)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    out = np.zeros_like(rgba)
    out[:, :, 0] = np.clip((nx / ln) * 0.5 + 0.5, 0.0, 1.0)
    out[:, :, 1] = np.clip((ny / ln) * 0.5 + 0.5, 0.0, 1.0)
    out[:, :, 2] = np.clip((nz / ln) * 0.5 + 0.5, 0.0, 1.0)
    out[:, :, 3] = 1.0
    zero = a < 0.05
    out[zero, 0] = 0.5; out[zero, 1] = 0.5; out[zero, 2] = 1.0
    return out

def strip_enclosed_white(region, luma_lo=0.72, sat_hi=0.14):
    rgb = region[:, :, :3]
    a = region[:, :, 3]
    mx = np.max(rgb, axis=2)
    mn = np.min(rgb, axis=2)
    sat = mx - mn
    luma = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]
    holes = (a > 0.1) & (luma > luma_lo) & (sat < sat_hi)
    region[holes, 3] = 0.0
    region[holes, :3] = 0.0
    # Soft feather adjacent pale fringe
    adj = np.zeros(holes.shape, dtype=bool)
    for dy, dx in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
        sh = np.zeros(holes.shape, dtype=bool)
        sy0 = max(0, -dy); sy1 = holes.shape[0] - max(0, dy)
        sx0 = max(0, -dx); sx1 = holes.shape[1] - max(0, dx)
        sh[sy0 + dy:sy1 + dy, sx0 + dx:sx1 + dx] = holes[sy0:sy1, sx0:sx1]
        adj |= sh
    ring = adj & (a > 0.1) & (luma > 0.56) & (sat < 0.18)
    region[ring, 3] = 0.0
    region[ring, :3] = 0.0
    return int(np.sum(holes))

# 1. Strip trapped white pockets in moss tendrils beneath terrain_rim_caps (0,0) (y=120..512)
rims = load_rgba(os.path.join(OUT, "terrain_rim_caps.png"))
n1 = strip_enclosed_white(rims[115:512, 0:512], luma_lo=0.66, sat_hi=0.16)
n2 = strip_enclosed_white(rims[512:1024, 0:512], luma_lo=0.72, sat_hi=0.14)
print(f"Stripped {n1} moss-pocket px in cap(0,0), {n2} px in ceil(0,1)")
save_rgba(rims, os.path.join(OUT, "terrain_rim_caps.png"))
save_rgba(bake_normal(rims, strength=3.0), os.path.join(OUT, "terrain_rim_caps_n.png"))

# 2. Strip trapped bright white gaps inside iron bramble spikes props_mech_pilot (0,1)
mech = load_rgba(os.path.join(OUT, "props_mech_pilot.png"))
n3 = strip_enclosed_white(mech[512:1024, 0:512], luma_lo=0.74, sat_hi=0.12)
print(f"Stripped {n3} spike-gap px in mech(0,1)")
save_rgba(mech, os.path.join(OUT, "props_mech_pilot.png"))
save_rgba(bake_normal(mech, strength=2.6), os.path.join(OUT, "props_mech_pilot_n.png"))

# 3. Strip trapped white triangle beneath banner crossbar in props_arch_pilot (1,1)
arch = load_rgba(os.path.join(OUT, "props_arch_pilot.png"))
n4 = strip_enclosed_white(arch[512:660, 620:900], luma_lo=0.76, sat_hi=0.14)
print(f"Stripped {n4} banner-gap px in arch(1,1)")
save_rgba(arch, os.path.join(OUT, "props_arch_pilot.png"))
save_rgba(bake_normal(arch, strength=2.6), os.path.join(OUT, "props_arch_pilot_n.png"))
