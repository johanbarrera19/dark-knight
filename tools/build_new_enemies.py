"""
Build New Enemies - Enemy System Replacement
==============================================
Replaces the old zombie-based enemy system with the 4 new enemy designs
found in Assets/enemigos_nuevos/.

SPRITE SHEET ANALYSIS:
 - Enemy 1 (ZOMBIE / 2d47...): Standard 4-row x 2-col layout matching build_zombies.py
   Row 0-L: idle (4 fr), Row 0-R: walk (6 fr)
   Row 1-L: run (6 fr),  Row 1-R: jump (5 fr)
   Row 2-L: attack (6 fr), Row 2-R: hurt (3 fr)
   Row 3-L: death (5 fr), Row 3-R: defend (4 fr)

 - Enemy 2 (SKELETON / file_419...): 7 row sheet
   Row 0: idle (10 fr), Row 1: walk (10 fr), Row 2: run (10 fr)
   Row 3: attack (9 fr), Row 4: hurt (9 fr)
   Row 5: death (6 fr valid + 2 flat-fall), Row 6: defend (5 fr)
   Jump: synthesized from run/idle

 - Enemy 3 (VAMPIRE / file_c54...): 6 row sheet
   Row 0: idle (8 fr), Row 1: walk (7 fr), Row 2: run (7 fr)
   Row 3: attack (8 fr), Row 4: death (8 fr - falling), Row 5: hurt (8 fr)
   Jump, Defend: synthesized

 - Enemy 4 (DEMON / file_ed5...): 6 row sheet
   Row 0: idle (9 fr), Row 1: walk (8 fr), Row 2: run (9 fr)
   Row 3: attack (9 body fr, skipping 4 tiny fx blobs)
   Row 4: death (5 body fr + 4 flat-fall), Row 5: hurt (5 fr)
   Jump, Defend: synthesized
"""

import os
import cv2
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# --- Source sheets ---
SHEET_DIR = os.path.join(ROOT, 'Assets', 'enemigos_nuevos')
ZOMBIE_SHEET = os.path.join(SHEET_DIR, '2d47d2a1ce2d6740e3bdfac46e8f1c4ea9dc84700afbf2ea2731d4dd7b4507a3.png')
SKELETON_SHEET = os.path.join(SHEET_DIR, 'file_00000000419c81f682b2fac56dbc1529.png')
VAMPIRE_SHEET = os.path.join(SHEET_DIR, 'file_00000000c54081f6a7befd192eb6adb0.png')
DEMON_SHEET = os.path.join(SHEET_DIR, 'file_00000000ed5081f6b5d777c20f798e17.png')

# --- Output dirs ---
OUT_BASE = os.path.join(ROOT, 'Assets', 'enemies')
os.makedirs(OUT_BASE, exist_ok=True)

# Canvas size for normalized frames
CANVAS_W = 256
CANVAS_H = 256
CANVAS_CX = 128
CANVAS_FY = 240

# FPS settings for each animation
FPS_CONFIG = {
    'idle':   (6.0, True),
    'walk':   (8.0, True),
    'run':    (10.0, True),
    'attack': (10.0, False),
    'hurt':   (10.0, False),
    'death':  (7.0, False),
    'defend': (6.0, True),
    'jump':   (8.0, False),
}

# ===========================================================================
# UTILITY FUNCTIONS
# ===========================================================================

def get_sprites_in_region(img, x1, y1, x2, y2, min_area=600, min_h=30, min_w=20):
    """Extract individual sprite bounding boxes within a region."""
    sub = img[y1:y2, x1:x2]
    alpha = sub[:, :, 3]
    num_labels, labels, stats, centroids = cv2.connectedComponentsWithStats(
        (alpha > 20).astype(np.uint8))
    boxes = []
    for i in range(1, num_labels):
        x, y, w, h, area = stats[i]
        if area >= min_area and h >= min_h and w >= min_w:
            boxes.append((x + x1, y + y1, w, h, area))
    boxes.sort(key=lambda b: b[0])
    return boxes


def get_sprites_in_rows(img, row_defs):
    """
    row_defs: list of (y1, y2, anim_name) tuples
    Returns dict: {anim_name: list_of_cropped_frames}
    """
    result = {}
    for y1, y2, anim_name in row_defs:
        boxes = get_sprites_in_region(img, 0, y1, img.shape[1], y2, min_area=600, min_h=30, min_w=20)
        frames = []
        for x, y, w, h, area in boxes:
            crop = img[y:y+h, x:x+w].copy()
            crop[crop[:, :, 3] < 12] = 0
            frames.append(crop)
        result[anim_name] = frames
    return result


def normalize_frame(crop, floor_y_abs=None, canvas_w=None, canvas_h=None, canvas_cx=None, canvas_fy=None, padding=8):
    """Place a cropped sprite onto a uniform canvas, foot-aligned."""
    cw = canvas_w or CANVAS_W
    ch = canvas_h or CANVAS_H
    cx = canvas_cx or CANVAS_CX
    fy = canvas_fy or CANVAS_FY

    h, w = crop.shape[:2]
    alpha = crop[:, :, 3]
    ys, xs = np.where(alpha > 20)
    if len(ys) == 0:
        return np.zeros((ch, cw, 4), dtype=np.uint8)

    # Find foot center (bottom 25% of sprite)
    low_y = ys.max() - max(1, h // 4)
    foot_xs = xs[ys >= low_y]
    fc_rel = float(foot_xs.mean()) if len(foot_xs) > 0 else w / 2.0

    dest_x = int(round(cx - fc_rel))
    # Foot at canvas_fy
    foot_y_in_crop = ys.max()
    dest_y = fy - foot_y_in_crop

    canvas = np.zeros((ch, cw, 4), dtype=np.uint8)
    x1_c = max(0, dest_x)
    y1_c = max(0, dest_y)
    x2_c = min(cw, dest_x + w)
    y2_c = min(ch, dest_y + h)
    if x1_c >= x2_c or y1_c >= y2_c:
        return canvas
    crop_x1 = x1_c - dest_x
    crop_y1 = y1_c - dest_y
    crop_x2 = crop_x1 + (x2_c - x1_c)
    crop_y2 = crop_y1 + (y2_c - y1_c)
    canvas[y1_c:y2_c, x1_c:x2_c] = crop[crop_y1:crop_y2, crop_x1:crop_x2]
    canvas[canvas[:, :, 3] < 12] = 0
    return canvas


def blend_frames(f1, f2, t):
    """Blend between two frames (t=0..1)."""
    r = np.clip(f1.astype(np.float32) * (1-t) + f2.astype(np.float32) * t, 0, 255).astype(np.uint8)
    return r


def warp_frame(frame, dx=0.0, dy=0.0, lean_deg=0.0, squash_y=1.0, stretch_x=1.0, flash=0.0):
    """Apply subtle warp transforms to synthesize variant frames."""
    h, w = frame.shape[:2]
    cx = w / 2.0
    fy = CANVAS_FY

    y_coords, x_coords = np.mgrid[0:CANVAS_H, 0:CANVAS_W].astype(np.float32)
    rx = x_coords - CANVAS_CX - dx
    ry = y_coords - CANVAS_FY - dy

    ry /= max(0.01, squash_y)
    rx /= max(0.01, stretch_x)

    h_norm = np.clip(-ry / 220.0, 0.0, 1.5)
    rad = np.radians(lean_deg)
    rx -= h_norm * 220.0 * np.sin(rad)

    map_x = CANVAS_CX + rx
    map_y = CANVAS_FY + ry

    res = cv2.remap(frame, map_x, map_y, cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
    res[res[:, :, 3] < 12] = 0

    if flash > 0.0:
        alpha = res[:, :, 3]
        mask = alpha > 20
        res[mask, :3] = np.clip(
            res[mask, :3].astype(np.float32) * (1.0 + flash * 1.6) + flash * 45.0,
            0, 255).astype(np.uint8)

    return res


def synthesize_jump(idle_frames, run_frames):
    """Create 5-frame jump animation from idle/run frames."""
    base_idle = normalize_frame(idle_frames[0]) if idle_frames else np.zeros((CANVAS_H, CANVAS_W, 4), np.uint8)
    base_run = normalize_frame(run_frames[0]) if run_frames else base_idle

    frames = []
    # Crouch prep
    frames.append(warp_frame(base_idle, dy=6.0, squash_y=0.90, stretch_x=1.05))
    # Launch up
    frames.append(warp_frame(base_idle, dy=-18.0, squash_y=1.08, stretch_x=0.95, lean_deg=5.0))
    # Apex (use run for more dynamic pose)
    frames.append(warp_frame(base_run, dy=-28.0, squash_y=1.04, stretch_x=0.97, lean_deg=4.0))
    # Fall
    frames.append(warp_frame(base_idle, dy=-14.0, squash_y=1.02, lean_deg=2.0))
    # Land
    frames.append(warp_frame(base_idle, dy=4.0, squash_y=0.92, stretch_x=1.04))
    return frames


def synthesize_defend(idle_frames):
    """Create 4-frame defend animation."""
    base = normalize_frame(idle_frames[0]) if idle_frames else np.zeros((CANVAS_H, CANVAS_W, 4), np.uint8)
    frames = []
    frames.append(warp_frame(base, dx=5.0, squash_y=0.97, lean_deg=-3.0))
    frames.append(warp_frame(base, dx=8.0, squash_y=0.94, lean_deg=-5.0, stretch_x=1.03))
    frames.append(warp_frame(base, dx=7.0, squash_y=0.93, lean_deg=-4.0, stretch_x=1.03))
    frames.append(warp_frame(base, dx=5.0, squash_y=0.96, lean_deg=-3.0))
    return frames


def fill_hurt_from_hit(hit_frames):
    """Alias/derive hurt from hit frames with extra flash."""
    result = []
    for f in hit_frames:
        base = normalize_frame(f) if f.shape[:2] != (CANVAS_H, CANVAS_W) else f.copy()
        result.append(warp_frame(base, flash=0.4))
    # Ensure at least 3 frames
    while len(result) < 3:
        result.append(result[-1].copy() if result else np.zeros((CANVAS_H, CANVAS_W, 4), np.uint8))
    return result


def save_frame_import(path):
    """Write a minimal .import sidecar for a PNG."""
    import_text = f"""[remap]

importer="texture"
type="CompressedTexture2D"
uid=""
path.s3tc=".godot/imported/{os.path.basename(path)}.ctex"
metadata={{
"vram_texture": false
}}

[deps]

source_file="{path.replace(chr(92), '/')}"
dest_files=[".godot/imported/{os.path.basename(path)}.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
svg/scale=1.0
editor/scale_with_editor_scale=false
editor/convert_colors_with_editor_theme=false
"""
    with open(path + '.import', 'w', encoding='utf-8') as f:
        f.write(import_text)


def write_frames_tres(out_dir, enemy_name, all_frames_dict):
    """
    all_frames_dict: {anim_name: [frame_array, ...]}
    Saves PNGs + writes frames.tres
    Returns path to .tres
    """
    # Collect manifest
    manifest = []  # (anim_name, fi, res_path, tid)
    for anim_name in ['idle', 'walk', 'run', 'attack', 'hurt', 'death', 'defend', 'jump']:
        frames = all_frames_dict.get(anim_name, [])
        for fi, frame in enumerate(frames):
            fname = f"{anim_name}_{fi}.png"
            fpath = os.path.join(out_dir, fname)
            cv2.imwrite(fpath, frame)
            save_frame_import(fpath)
            res_path = f"res://Assets/enemies/{enemy_name}/{fname}"
            tid = f"t_{anim_name}_{fi}"
            manifest.append((anim_name, fi, res_path, tid))

    # Save preview
    idle_frames = all_frames_dict.get('idle', [])
    if idle_frames:
        preview_path = os.path.join(out_dir, 'preview.png')
        cv2.imwrite(preview_path, idle_frames[0])
        save_frame_import(preview_path)

    # Write .tres
    tres_path = os.path.join(out_dir, 'frames.tres')
    load_steps = len(manifest) + 2

    with open(tres_path, 'w', encoding='utf-8') as f:
        f.write(f'[gd_resource type="SpriteFrames" load_steps={load_steps} format=3]\n\n')
        for anim_name, fi, rpath, tid in manifest:
            f.write(f'[ext_resource type="Texture2D" path="{rpath}" id="{tid}"]\n')
        f.write('\n[resource]\n')
        f.write('animations = [')

        anim_entries = []
        for anim_key in ['idle', 'walk', 'run', 'attack', 'hurt', 'death', 'defend', 'jump']:
            fps, loop = FPS_CONFIG[anim_key]
            a_frames = [(an, fi, rp, tid) for an, fi, rp, tid in manifest if an == anim_key]
            if not a_frames:
                continue
            f_list = [f'{{\n"duration": 1.0,\n"texture": ExtResource("{tid}")\n}}' for _, _, _, tid in a_frames]
            loop_str = "true" if loop else "false"
            entry = (
                '{\n'
                f'"frames": [\n' + ',\n'.join(f_list) + '\n],\n'
                f'"loop": {loop_str},\n'
                f'"name": &"{anim_key}",\n'
                f'"speed": {fps:.1f}\n'
                '}'
            )
            anim_entries.append(entry)

        f.write(',\n'.join(anim_entries))
        f.write('\n]\n')

    print(f'  -> Wrote {tres_path} ({len(manifest)} frames)')
    return tres_path


# ===========================================================================
# ENEMY 1: ZOMBIE (from 2d47 sheet — same layout as build_zombies.py)
# ===========================================================================

def build_zombie():
    print('\n=== Building Zombie (Enemy 1 - 2d47) ===')
    out_dir = os.path.join(OUT_BASE, 'zombie_new')
    os.makedirs(out_dir, exist_ok=True)

    img = cv2.imread(ZOMBIE_SHEET, cv2.IMREAD_UNCHANGED)
    assert img is not None, f"Could not load {ZOMBIE_SHEET}"

    # Same region layout as build_zombies.py
    anim_regions = {
        'idle':   (0,    48,  750, 255, 244),
        'walk':   (750,  48, 1536, 255, 239),
        'run':    (0,   302,  950, 500, 476),
        'jump':   (950, 292, 1536, 500, 487),
        'attack': (0,   540, 1000, 745, 733),
        'hurt':   (1000, 540, 1536, 745, 733),
        'death':  (0,   800, 1000, 1024, 985),
        'defend': (1000, 800, 1536, 1024, 985),
    }

    all_frames = {}

    for anim_name, (x1, y1, x2, y2, floor_y) in anim_regions.items():
        boxes = get_sprites_in_region(img, x1, y1, x2, y2, min_area=800, min_h=40)
        frames = []
        for i, (bx, by, bw, bh, _) in enumerate(boxes):
            # Offset dest_y based on absolute floor_y
            crop = img[by:by+bh, bx:bx+bw].copy()
            crop[crop[:, :, 3] < 12] = 0

            # Find foot
            alpha = crop[:, :, 3]
            ys, xs = np.where(alpha > 20)
            if len(ys) == 0:
                frames.append(np.zeros((CANVAS_H, CANVAS_W, 4), np.uint8))
                continue

            foot_y_in_crop = ys.max()
            # Map absolute floor_y to canvas
            dest_y = CANVAS_FY - (floor_y - by) + by - by  # = CANVAS_FY - (floor_y - by)
            dest_y = CANVAS_FY - (floor_y - by)

            # Foot horizontal
            low_y_rel = ys.max() - min(30, bh // 3)
            foot_xs = xs[ys >= low_y_rel]
            fc_rel = float(foot_xs.mean()) if len(foot_xs) > 0 else bw / 2.0

            # Death frames special alignment
            if anim_name == 'death':
                if i == 4:
                    dest_x = CANVAS_CX - 100
                elif i == 3:
                    dest_x = CANVAS_CX - 70
                elif i == 2:
                    dest_x = CANVAS_CX - 110
                else:
                    dest_x = int(round(CANVAS_CX - fc_rel))
            elif anim_name == 'attack' and i == 3:
                dest_x = CANVAS_CX - 50
            else:
                dest_x = int(round(CANVAS_CX - fc_rel))

            canvas = np.zeros((CANVAS_H, CANVAS_W, 4), dtype=np.uint8)
            x1_c = max(0, dest_x)
            y1_c = max(0, dest_y)
            x2_c = min(CANVAS_W, dest_x + bw)
            y2_c = min(CANVAS_H, dest_y + bh)
            if x1_c < x2_c and y1_c < y2_c:
                cx1 = x1_c - dest_x
                cy1 = y1_c - dest_y
                canvas[y1_c:y2_c, x1_c:x2_c] = crop[cy1:cy1+(y2_c-y1_c), cx1:cx1+(x2_c-x1_c)]
            canvas[canvas[:, :, 3] < 12] = 0
            frames.append(canvas)

        # Smooth hurt: add blend frame between 1 and 2
        if anim_name == 'hurt' and len(frames) >= 3:
            blend = blend_frames(frames[1], frames[2], 0.5)
            frames.insert(2, blend)

        all_frames[anim_name] = frames
        print(f'  Zombie {anim_name}: {len(frames)} frames')

    write_frames_tres(out_dir, 'zombie_new', all_frames)
    return all_frames


# ===========================================================================
# ENEMY 2: SKELETON (from file_419 sheet — 7 rows)
# ===========================================================================

def build_skeleton():
    print('\n=== Building Skeleton (Enemy 2 - file_419) ===')
    out_dir = os.path.join(OUT_BASE, 'skeleton_new')
    os.makedirs(out_dir, exist_ok=True)

    img = cv2.imread(SKELETON_SHEET, cv2.IMREAD_UNCHANGED)
    assert img is not None, f"Could not load {SKELETON_SHEET}"

    # Rows:
    # Row 0 (y=10..148): idle - 10 fr
    # Row 1 (y=163..295): walk - 10 fr
    # Row 2 (y=312..439): run - 10 fr
    # Row 3 (y=452..583): attack - 9 fr
    # Row 4 (y=594..729): hurt - 9 fr
    # Row 5 (y=736..879): death - 6 valid body fr + 2 flat (last two are flat-lying, h<50)
    # Row 6 (y=897..1016): defend - 5 fr

    row_defs = [
        (10,  148, 'idle'),
        (163, 295, 'walk'),
        (312, 439, 'run'),
        (452, 583, 'attack'),
        (594, 729, 'hurt'),
        (736, 879, 'death'),
        (897, 1016, 'defend'),
    ]

    raw = get_sprites_in_rows(img, [(y1, y2, name) for y1, y2, name in row_defs])

    all_frames = {}
    for anim_name in ['idle', 'walk', 'run', 'attack', 'hurt', 'death', 'defend']:
        frames = raw.get(anim_name, [])
        normalized = [normalize_frame(f) for f in frames]
        # For death, last 2 flat frames (h<50) remain as-is
        all_frames[anim_name] = normalized
        print(f'  Skeleton {anim_name}: {len(normalized)} frames')

    # Synthesize jump and trim
    all_frames['jump'] = synthesize_jump(raw.get('idle', []), raw.get('run', []))
    print(f'  Skeleton jump: {len(all_frames["jump"])} frames (synthesized)')

    # Smooth hurt: add intermediate between frame 0 and 1
    if len(all_frames.get('hurt', [])) >= 2:
        h_blend = blend_frames(all_frames["hurt"][0], all_frames["hurt"][1], 0.5)
        all_frames["hurt"].insert(1, h_blend)

    write_frames_tres(out_dir, 'skeleton_new', all_frames)
    return all_frames


# ===========================================================================
# ENEMY 3: VAMPIRE (from file_c54 sheet — 6 rows)
# ===========================================================================

def build_vampire():
    print('\n=== Building Vampire (Enemy 3 - file_c54) ===')
    out_dir = os.path.join(OUT_BASE, 'vampire_new')
    os.makedirs(out_dir, exist_ok=True)

    img = cv2.imread(VAMPIRE_SHEET, cv2.IMREAD_UNCHANGED)
    assert img is not None, f"Could not load {VAMPIRE_SHEET}"

    # Rows:
    # Row 0 (y=15..207): idle - 8 fr (large, cape-like)
    # Row 1 (y=239..406): walk - 7 fr (spread wide with cape)
    # Row 2 (y=435..575): run - 7 fr
    # Row 3 (y=595..738): attack - 8 fr
    # Row 4 (y=767..887): death - 8 fr (foot_y decreases -> falling)
    # Row 5 (y=902..1014): hurt - 8 fr

    row_defs = [
        (15,  207, 'idle'),
        (239, 406, 'walk'),
        (435, 575, 'run'),
        (595, 738, 'attack'),
        (767, 887, 'death'),
        (902, 1014, 'hurt'),
    ]

    raw = get_sprites_in_rows(img, [(y1, y2, name) for y1, y2, name in row_defs])

    all_frames = {}
    for anim_name in ['idle', 'walk', 'run', 'attack', 'death', 'hurt']:
        frames = raw.get(anim_name, [])
        # Vampire has large frames, use a wider canvas portion
        normalized = [normalize_frame(f) for f in frames]
        all_frames[anim_name] = normalized
        print(f'  Vampire {anim_name}: {len(normalized)} frames')

    # Synthesize defend and jump
    all_frames['defend'] = synthesize_defend(raw.get('idle', []))
    all_frames['jump'] = synthesize_jump(raw.get('idle', []), raw.get('run', []))
    print(f'  Vampire defend: {len(all_frames["defend"])} frames (synthesized)')
    print(f'  Vampire jump: {len(all_frames["jump"])} frames (synthesized)')

    write_frames_tres(out_dir, 'vampire_new', all_frames)
    return all_frames


# ===========================================================================
# ENEMY 4: DEMON (from file_ed5 sheet — 6 rows)
# ===========================================================================

def build_demon():
    print('\n=== Building Demon (Enemy 4 - file_ed5) ===')
    out_dir = os.path.join(OUT_BASE, 'demon_new')
    os.makedirs(out_dir, exist_ok=True)

    img = cv2.imread(DEMON_SHEET, cv2.IMREAD_UNCHANGED)
    assert img is not None, f"Could not load {DEMON_SHEET}"

    # Row 3 (attack) has 4 small fx blobs interspersed — filter them out
    # Rows:
    # Row 0 (y=14..206): idle - 9 fr
    # Row 1 (y=234..395): walk - 8 fr
    # Row 2 (y=426..593): run - 9 fr
    # Row 3 (y=620..780): attack - 9 body frames (filter tiny w<60 h<50)
    # Row 4 (y=792..929): death - 9 fr (foot_y drops)
    # Row 5 (y=934..1015): hurt - 5 fr (also decreasing)

    def get_sprites_filtered(img, y1, y2, min_w=60, min_h=50):
        boxes = get_sprites_in_region(img, 0, y1, img.shape[1], y2, min_area=600, min_h=min_h, min_w=min_w)
        return [(x, y, w, h, a) for x, y, w, h, a in boxes if w >= min_w and h >= min_h]

    row_defs = [
        (14,  206, 'idle',    20,  30),
        (234, 395, 'walk',    20,  30),
        (426, 593, 'run',     20,  30),
        (620, 780, 'attack',  60,  50),   # filter tiny fx blobs
        (792, 929, 'death',   20,  25),
        (934, 1015,'hurt',    20,  25),
    ]

    all_frames = {}
    for y1, y2, anim_name, min_w, min_h in row_defs:
        boxes = get_sprites_in_region(img, 0, y1, img.shape[1], y2,
                                      min_area=600, min_h=min_h, min_w=min_w)
        frames = []
        for bx, by, bw, bh, _ in boxes:
            if anim_name == 'attack' and (bw < 60 or bh < 50):
                continue  # skip fx blobs
            crop = img[by:by+bh, bx:bx+bw].copy()
            crop[crop[:, :, 3] < 12] = 0
            frames.append(normalize_frame(crop))

        all_frames[anim_name] = frames
        print(f'  Demon {anim_name}: {len(frames)} frames')

    # Synthesize defend and jump
    idle_raw = []
    boxes_idle = get_sprites_in_region(img, 0, 14, img.shape[1], 206, min_area=600, min_h=30)
    for bx, by, bw, bh, _ in boxes_idle:
        c = img[by:by+bh, bx:bx+bw].copy()
        c[c[:, :, 3] < 12] = 0
        idle_raw.append(c)

    run_raw = []
    boxes_run = get_sprites_in_region(img, 0, 426, img.shape[1], 593, min_area=600, min_h=30)
    for bx, by, bw, bh, _ in boxes_run:
        c = img[by:by+bh, bx:bx+bw].copy()
        c[c[:, :, 3] < 12] = 0
        run_raw.append(c)

    all_frames['defend'] = synthesize_defend(idle_raw)
    all_frames['jump'] = synthesize_jump(idle_raw, run_raw)
    print(f'  Demon defend: {len(all_frames["defend"])} frames (synthesized)')
    print(f'  Demon jump: {len(all_frames["jump"])} frames (synthesized)')

    write_frames_tres(out_dir, 'demon_new', all_frames)
    return all_frames


# ===========================================================================
# UPDATE enemy.gd DATA TABLE
# ===========================================================================

def update_enemy_gd():
    """Patch the DATA array in enemy.gd to point to the new asset folders."""
    gd_path = os.path.join(ROOT, 'scripts', 'enemy.gd')
    with open(gd_path, 'r', encoding='utf-8') as f:
        src = f.read()

    # Replace old DATA array with new one using new folder names
    old_data_start = src.find('const DATA := [')
    old_data_end = src.find('\n]', old_data_start) + 2  # include closing bracket

    new_data = '''const DATA := [
\t{
\t\t"name": "Zombi",
\t\t"frames": "res://Assets/enemies/zombie_new/frames.tres",
\t\t"texture": "res://Assets/enemies/zombie_new/preview.png",
\t\t"scale": 0.38, "hp": 55.0, "speed": 72.0, "damage": 11.0,
\t\t"detect": 270.0, "range": 54.0, "windup": 0.32, "cooldown": 1.35,
\t\t"heal": 8.0, "orb": 0.65, "bw": 26.0, "bh": 62.0,
\t\t"has_tongue": false,
\t},
\t{
\t\t"name": "Esqueleto",
\t\t"frames": "res://Assets/enemies/skeleton_new/frames.tres",
\t\t"texture": "res://Assets/enemies/skeleton_new/preview.png",
\t\t"scale": 0.44, "hp": 35.0, "speed": 155.0, "damage": 13.0,
\t\t"detect": 350.0, "range": 48.0, "windup": 0.20, "cooldown": 0.85,
\t\t"heal": 10.0, "orb": 0.78, "bw": 24.0, "bh": 58.0,
\t\t"has_tongue": false,
\t},
\t{
\t\t"name": "Vampiro",
\t\t"frames": "res://Assets/enemies/vampire_new/frames.tres",
\t\t"texture": "res://Assets/enemies/vampire_new/preview.png",
\t\t"scale": 0.42, "hp": 80.0, "speed": 95.0, "damage": 16.0,
\t\t"detect": 320.0, "range": 52.0, "windup": 0.28, "cooldown": 1.10,
\t\t"heal": 14.0, "orb": 0.80, "bw": 28.0, "bh": 62.0,
\t\t"has_tongue": false,
\t},
\t{
\t\t"name": "Demonio",
\t\t"frames": "res://Assets/enemies/demon_new/frames.tres",
\t\t"texture": "res://Assets/enemies/demon_new/preview.png",
\t\t"scale": 0.46, "hp": 90.0, "speed": 88.0, "damage": 20.0,
\t\t"detect": 390.0, "range": 60.0, "windup": 0.40, "cooldown": 1.50,
\t\t"heal": 18.0, "orb": 0.90, "bw": 30.0, "bh": 68.0,
\t\t"has_tongue": false,
\t},
]'''

    if old_data_start == -1:
        print('  WARNING: Could not find DATA array in enemy.gd')
        return

    new_src = src[:old_data_start] + new_data + src[old_data_end:]

    # Also fix STYLE array to match new 4 enemies
    old_style_start = new_src.find('const STYLE := [')
    old_style_end = new_src.find('\n]', old_style_start) + 2

    new_style = '''const STYLE := [
\t{"bob": 5.5, "amp": 1.2, "lean": 2.2, "aura": Color(0.55, 0.78, 0.55), "guard": false, "hop": false},
\t{"bob": 7.0, "amp": 1.5, "lean": 4.0, "aura": Color(0.90, 0.85, 0.65), "guard": false, "hop": true},
\t{"bob": 4.0, "amp": 2.0, "lean": 3.5, "aura": Color(0.80, 0.18, 0.28), "guard": false, "hop": true},
\t{"bob": 4.5, "amp": 1.5, "lean": 3.0, "aura": Color(0.95, 0.40, 0.15), "guard": true, "hop": false},
]'''

    if old_style_start != -1:
        new_src = new_src[:old_style_start] + new_style + new_src[old_style_end:]

    # Remove tongue code (no enemy has tongue now) - safe approach: keep it, just disable
    # (tongue visibility is controlled by has_tongue flag which is false for all 4)

    with open(gd_path, 'w', encoding='utf-8') as f:
        f.write(new_src)

    print(f'  -> Updated {gd_path}')


# ===========================================================================
# UPDATE Enemy.tscn
# ===========================================================================

def update_enemy_tscn():
    """Update the Enemy.tscn to use the first new enemy's frames."""
    tscn_path = os.path.join(ROOT, 'Scenes', 'Enemies', 'Enemy.tscn')

    new_tscn = '''[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://scripts/enemy.gd" id="1_enemy"]
[ext_resource type="SpriteFrames" path="res://Assets/enemies/zombie_new/frames.tres" id="2_frames"]

[sub_resource type="RectangleShape2D" id="RectangleShape2D_enemy"]
size = Vector2(26, 62)

[node name="Enemy" type="CharacterBody2D"]
z_index = 1
collision_layer = 4
collision_mask = 1
script = ExtResource("1_enemy")

[node name="Sprite" type="AnimatedSprite2D" parent="."]
position = Vector2(0, -42.56)
scale = Vector2(0.38, 0.38)
sprite_frames = ExtResource("2_frames")
animation = &"idle"
autoplay = "idle"

[node name="Body" type="CollisionShape2D" parent="."]
position = Vector2(0, -31)
shape = SubResource("RectangleShape2D_enemy")
'''

    with open(tscn_path, 'w', encoding='utf-8') as f:
        f.write(new_tscn)
    print(f'  -> Updated {tscn_path}')


# ===========================================================================
# MAIN
# ===========================================================================

if __name__ == '__main__':
    print('=' * 60)
    print('NEW ENEMY SYSTEM BUILD')
    print('=' * 60)

    build_zombie()
    build_skeleton()
    build_vampire()
    build_demon()

    print('\n=== Updating Scripts and Scenes ===')
    update_enemy_gd()
    update_enemy_tscn()

    print('\n' + '=' * 60)
    print('BUILD COMPLETE!')
    print('=' * 60)
    print('Assets written to:')
    print('  Assets/enemies/zombie_new/')
    print('  Assets/enemies/skeleton_new/')
    print('  Assets/enemies/vampire_new/')
    print('  Assets/enemies/demon_new/')
    print()
    print('Remember to:')
    print('  1. Open Godot and let it reimport all assets')
    print('  2. Set enemy_type on each Enemy node in levels')
    print('  3. Verify animations play in AnimatedSprite2D inspector')
