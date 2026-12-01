import os
import cv2
import numpy as np

# Backup old static sprites just in case
os.makedirs('Assets/enemies/backup_old', exist_ok=True)
for old_name in ['skeleton.png', 'vampire.png', 'zombie.png', 'demon.png', 'boss.png']:
    old_p = os.path.join('Assets/enemies', old_name)
    if os.path.exists(old_p):
        bak_p = os.path.join('Assets/enemies/backup_old', old_name)
        if not os.path.exists(bak_p):
            with open(old_p, 'rb') as src, open(bak_p, 'wb') as dst:
                dst.write(src.read())

img = cv2.imread('Assets/enemies/zombies_nuevos.png', cv2.IMREAD_UNCHANGED)
assert img is not None, "Failed to load zombies_nuevos.png"

CANVAS_W = 448
CANVAS_H = 256
CANVAS_FLOOR_Y = 240
CANVAS_CENTER_X = 224

def get_frames(x1, y1, x2, y2, min_area=800, min_h=40):
    sub = img[y1:y2, x1:x2]
    alpha = sub[:, :, 3]
    num_labels, labels, stats, centroids = cv2.connectedComponentsWithStats((alpha > 20).astype(np.uint8))
    boxes = []
    for i in range(1, num_labels):
        x, y, w, h, area = stats[i]
        if area >= min_area and h >= min_h:
            boxes.append((x + x1, y + y1, w, h, area))
    boxes.sort(key=lambda b: b[0])
    return boxes

# Extract the bounding boxes for all 8 animations
raw_anims = {
    'idle': (get_frames(0, 48, 750, 255), 244),
    'walk': (get_frames(750, 48, 1536, 255), 239),
    'run': (get_frames(0, 302, 950, 500), 476),
    'jump': (get_frames(950, 292, 1536, 500), 487),
    'attack': (get_frames(0, 540, 1000, 745), 733),
    'hurt': (get_frames(1000, 540, 1536, 745), 733),
    'death': (get_frames(0, 800, 1000, 1024), 985),
    'defend': (get_frames(1000, 800, 1536, 1024), 985)
}

# Normalize each frame onto the canvas
master_frames = {}

for anim_name, (boxes, floor_y) in raw_anims.items():
    master_frames[anim_name] = []
    for i, (x, y, w, h, a) in enumerate(boxes):
        dest_y = CANVAS_FLOOR_Y - (floor_y - y)
        crop = img[y:y+h, x:x+w].copy()
        alpha = crop[:, :, 3]
        ys, xs = np.where(alpha > 20)
        low_y = ys.max() - min(30, h // 3)
        foot_xs = xs[ys >= low_y]
        fc_rel = foot_xs.mean() if len(foot_xs) > 0 else w / 2
        
        # Determine dest_x
        if anim_name == 'death':
            if i == 4: # lying flat on ground
                dest_x = CANVAS_CENTER_X - 100
            elif i == 3: # collapsing onto knees
                dest_x = CANVAS_CENTER_X - 70
            elif i == 2: # falling back/down
                dest_x = CANVAS_CENTER_X - 110
            else:
                dest_x = int(round(CANVAS_CENTER_X - fc_rel))
        elif anim_name == 'attack':
            if i == 3: # lunging forward
                dest_x = CANVAS_CENTER_X - 50
            else:
                dest_x = int(round(CANVAS_CENTER_X - fc_rel))
        else:
            dest_x = int(round(CANVAS_CENTER_X - fc_rel))
            
        canvas = np.zeros((CANVAS_H, CANVAS_W, 4), dtype=np.uint8)
        
        # Place within boundaries
        x1_c = max(0, dest_x)
        y1_c = max(0, dest_y)
        x2_c = min(CANVAS_W, dest_x + w)
        y2_c = min(CANVAS_H, dest_y + h)
        
        crop_x1 = x1_c - dest_x
        crop_y1 = y1_c - dest_y
        crop_x2 = crop_x1 + (x2_c - x1_c)
        crop_y2 = crop_y1 + (y2_c - y1_c)
        
        canvas[y1_c:y2_c, x1_c:x2_c] = crop[crop_y1:crop_y2, crop_x1:crop_x2]
        
        # Clean fringe: alpha < 12 to 0
        canvas[canvas[:, :, 3] < 12] = 0
        
        master_frames[anim_name].append(canvas)

# Hurt has 3 frames; let's create a smooth 4th transition frame between hurt 1 and hurt 2
h1 = master_frames['hurt'][1].astype(np.float32)
h2 = master_frames['hurt'][2].astype(np.float32)
h_blend = np.clip(h1 * 0.5 + h2 * 0.5, 0, 255).astype(np.uint8)
master_frames['hurt'].insert(2, h_blend)

print('Frame counts per animation:')
for k, v in master_frames.items():
    print(f'  {k}: {len(v)} frames')

# Generate the Tongue frames
# Extract raw tongue from x=495..515, y=595..670
tongue_raw = img[595:670, 495:515]
t_alpha = tongue_raw[:, :, 3]
t_ys, t_xs = np.where(t_alpha > 20)
tongue_tight = tongue_raw[t_ys.min():t_ys.max()+1, t_xs.min():t_xs.max()+1]
th, tw = tongue_tight.shape[:2]

CANVAS_TW = 96
CANVAS_TH = 96
BASE_TX = 48
BASE_TY = 14

def deform_tongue(t_img, x_bend_fn, y_scale=1.0, rot_deg=0.0):
    src_h, src_w = t_img.shape[:2]
    canvas = np.zeros((CANVAS_TH, CANVAS_TW, 4), dtype=np.uint8)
    
    # Pre-rotate if needed
    if rot_deg != 0.0:
        center = (src_w / 2.0, 0.0)
        M = cv2.getRotationMatrix2D(center, rot_deg, y_scale)
        # expand bounding box
        cos = np.abs(M[0, 0])
        sin = np.abs(M[0, 1])
        new_w = int((src_h * sin) + (src_w * cos))
        new_h = int((src_h * cos) + (src_w * sin))
        M[0, 2] += (new_w / 2.0) - center[0]
        M[1, 2] += (new_h / 2.0) - center[1]
        t_rot = cv2.warpAffine(t_img, M, (new_w, new_h), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
        # Place centered
        pw, ph = t_rot.shape[1], t_rot.shape[0]
        py1 = BASE_TY
        py2 = min(CANVAS_TH, py1 + ph)
        px1 = max(0, int(BASE_TX - pw / 2.0))
        px2 = min(CANVAS_TW, px1 + pw)
        canvas[py1:py2, px1:px2] = t_rot[:py2-py1, :px2-px1]
        return canvas

    for y in range(src_h):
        prog = y / float(max(1, src_h - 1))
        dx = x_bend_fn(prog)
        dy = int(round(y * y_scale))
        for x in range(src_w):
            cx = int(round(BASE_TX - src_w / 2.0 + x + dx))
            cy = int(round(BASE_TY + dy))
            if 0 <= cx < CANVAS_TW and 0 <= cy < CANVAS_TH:
                canvas[cy, cx] = t_img[y, x]
    canvas[canvas[:, :, 3] < 12] = 0
    return canvas

tongue_anims = {
    'idle': [
        deform_tongue(tongue_tight, lambda p: np.sin(p * np.pi) * 2.0, 1.0),
        deform_tongue(tongue_tight, lambda p: np.sin(p * np.pi * 1.5) * 6.0, 1.05),
        deform_tongue(tongue_tight, lambda p: np.sin(p * np.pi * 2.0) * 4.5, 0.98),
        deform_tongue(tongue_tight, lambda p: -np.sin(p * np.pi) * 3.5, 1.02),
    ],
    'attack': [
        deform_tongue(tongue_tight, lambda p: 0.0, 0.7, rot_deg=-25.0), # coiled
        deform_tongue(tongue_tight, lambda p: np.sin(p * np.pi) * 3.0, 1.35, rot_deg=-55.0), # lash forward
        deform_tongue(tongue_tight, lambda p: np.sin(p * np.pi * 1.5) * 4.0, 1.5, rot_deg=-65.0), # fully extended strike
        deform_tongue(tongue_tight, lambda p: -np.sin(p * np.pi) * 2.0, 1.0, rot_deg=-30.0), # retract
    ]
}

# Variant definitions
VARIANTS = {
    'zombie_experimental': {
        'desc': 'Zombi Experimental (Mutant Master with Tongue)',
        'tint': 'experimental',
        'speed_scale': 1.0,
    },
    'zombie_armored': {
        'desc': 'Zombi Acorazado (Armored / Skeletal Defense Zombie)',
        'tint': 'armored',
        'speed_scale': 1.0,
    },
    'zombie_stalker': {
        'desc': 'Zombi Acechador (Feral Predatory Leaping Zombie)',
        'tint': 'stalker',
        'speed_scale': 1.15,
    },
    'zombie_toxic': {
        'desc': 'Zombi Toxico (Virulent Spitting Abomination)',
        'tint': 'toxic',
        'speed_scale': 1.0,
    },
    'boss_abomination': {
        'desc': 'Jefe Abominacion (Castle Lord Boss)',
        'tint': 'boss',
        'speed_scale': 0.9,
    }
}

def apply_variant_filter(frame, vtype):
    res = frame.copy().astype(np.float32)
    b, g, r, a = res[:, :, 0], res[:, :, 1], res[:, :, 2], res[:, :, 3]
    mask = a > 15
    if not np.any(mask):
        return frame
        
    if vtype == 'experimental':
        # Authentic master with slight contrast polish and sharpen
        r[mask] = np.clip(r[mask] * 1.05, 0, 255)
        g[mask] = np.clip(g[mask] * 1.02, 0, 255)
        b[mask] = np.clip(b[mask] * 1.05, 0, 255)
    elif vtype == 'armored':
        # Bone-ash, calcified chitin, pale skeletal highlights
        gray = 0.299 * r + 0.587 * g + 0.114 * b
        r[mask] = np.clip(r[mask] * 0.35 + gray[mask] * 0.75 + 14, 0, 255)
        g[mask] = np.clip(g[mask] * 0.35 + gray[mask] * 0.75 + 16, 0, 255)
        b[mask] = np.clip(b[mask] * 0.35 + gray[mask] * 0.80 + 20, 0, 255)
    elif vtype == 'stalker':
        # Feral blood-crimson muscles and glowing eyes
        r[mask] = np.clip(r[mask] * 1.45 + 20, 0, 255)
        g[mask] = np.clip(g[mask] * 0.70, 0, 255)
        b[mask] = np.clip(b[mask] * 0.75, 0, 255)
    elif vtype == 'toxic':
        # Virulent bile green and sulfur pustules
        g[mask] = np.clip(g[mask] * 1.45 + 24, 0, 255)
        r[mask] = np.clip(r[mask] * 0.80, 0, 255)
        b[mask] = np.clip(b[mask] * 0.65, 0, 255)
    elif vtype == 'boss':
        # Abyssal charcoal with searing molten veins and orange highlights
        r[mask] = np.clip(r[mask] * 1.30 + 12, 0, 255)
        g[mask] = np.clip(g[mask] * 0.75 + 6, 0, 255)
        b[mask] = np.clip(b[mask] * 0.65, 0, 255)
        
    return np.clip(res, 0, 255).astype(np.uint8)

# Write all frames and .tres for each variant
FPS_CONFIG = {
    'idle': (5.0, True),
    'walk': (8.0, True),
    'run': (10.0, True),
    'jump': (8.0, False),
    'attack': (10.0, False),
    'hurt': (10.0, False),
    'death': (7.0, False),
    'defend': (6.0, True),
}

for v_key, v_info in VARIANTS.items():
    v_dir = os.path.join('Assets/enemies', v_key)
    os.makedirs(v_dir, exist_ok=True)
    v_type = v_info['tint']
    
    # Save preview image (idle_0)
    prev = apply_variant_filter(master_frames['idle'][0], v_type)
    cv2.imwrite(os.path.join(v_dir, 'preview.png'), prev)
    
    # Save all frames
    frame_manifest = [] # (anim_name, frame_idx, rel_path, id_str)
    res_id_counter = 1
    
    for anim_name, frames in master_frames.items():
        for fi, f in enumerate(frames):
            f_var = apply_variant_filter(f, v_type)
            fname = f"{anim_name}_{fi}.png"
            fpath = os.path.join(v_dir, fname)
            cv2.imwrite(fpath, f_var)
            frame_manifest.append((anim_name, fi, f"res://Assets/enemies/{v_key}/{fname}", f"t_{anim_name}_{fi}"))
            
    # Generate SpriteFrames .tres
    tres_path = os.path.join(v_dir, 'frames.tres')
    with open(tres_path, 'w', encoding='utf-8') as f:
        f.write(f'[gd_resource type="SpriteFrames" load_steps={len(frame_manifest) + 2} format=3]\n\n')
        for anim_name, fi, rpath, tid in frame_manifest:
            f.write(f'[ext_resource type="Texture2D" path="{rpath}" id="{tid}"]\n')
        f.write('\n[resource]\nanimations = [')
        
        anim_entries = []
        for anim_name in ['idle', 'walk', 'run', 'jump', 'attack', 'hurt', 'death', 'defend']:
            fps, loop = FPS_CONFIG[anim_name]
            anim_frames = [item for item in frame_manifest if item[0] == anim_name]
            frames_str_list = []
            for _, fi, _, tid in anim_frames:
                frames_str_list.append(f'{{\n"duration": 1.0,\n"texture": ExtResource("{tid}")\n}}')
            frames_block = ",\n".join(frames_str_list)
            loop_str = "true" if loop else "false"
            entry = f'''{{\n"frames": [\n{frames_block}\n],\n"loop": {loop_str},\n"name": &"{anim_name}",\n"speed": {fps:.1f}\n}}'''
            anim_entries.append(entry)
            
        f.write(",\n".join(anim_entries))
        f.write('\n]\n')
    print(f'Wrote {tres_path} with {len(frame_manifest)} frames.')

# Generate Tongue frames and .tres
tongue_dir = 'Assets/enemies/zombie_tongue'
os.makedirs(tongue_dir, exist_ok=True)
cv2.imwrite(os.path.join(tongue_dir, 'preview.png'), tongue_anims['idle'][0])

tongue_manifest = []
for anim_name, frames in tongue_anims.items():
    for fi, f in enumerate(frames):
        fname = f"tongue_{anim_name}_{fi}.png"
        fpath = os.path.join(tongue_dir, fname)
        cv2.imwrite(fpath, f)
        tongue_manifest.append((anim_name, fi, f"res://Assets/enemies/zombie_tongue/{fname}", f"t_{anim_name}_{fi}"))

tongue_tres = os.path.join(tongue_dir, 'tongue_frames.tres')
with open(tongue_tres, 'w', encoding='utf-8') as f:
    f.write(f'[gd_resource type="SpriteFrames" load_steps={len(tongue_manifest) + 2} format=3]\n\n')
    for anim_name, fi, rpath, tid in tongue_manifest:
        f.write(f'[ext_resource type="Texture2D" path="{rpath}" id="{tid}"]\n')
    f.write('\n[resource]\nanimations = [')
    t_entries = []
    for anim_name, fps, loop in [('idle', 8.0, True), ('attack', 12.0, False)]:
        t_frames = [item for item in tongue_manifest if item[0] == anim_name]
        f_list = [f'{{\n"duration": 1.0,\n"texture": ExtResource("{tid}")\n}}' for _, _, _, tid in t_frames]
        loop_str = "true" if loop else "false"
        entry = f'''{{\n"frames": [\n{",\n".join(f_list)}\n],\n"loop": {loop_str},\n"name": &"{anim_name}",\n"speed": {fps:.1f}\n}}'''
        t_entries.append(entry)
    f.write(",\n".join(t_entries))
    f.write('\n]\n')
print(f'Wrote {tongue_tres} with {len(tongue_manifest)} frames.')

# Also update the legacy single preview files in Assets/enemies/
# (skeleton.png, vampire.png, zombie.png, demon.png, boss.png)
# so NO zombie retains the old visual appearance anywhere in the project!
cv2.imwrite('Assets/enemies/zombie.png', cv2.imread('Assets/enemies/zombie_experimental/preview.png', cv2.IMREAD_UNCHANGED))
cv2.imwrite('Assets/enemies/skeleton.png', cv2.imread('Assets/enemies/zombie_armored/preview.png', cv2.IMREAD_UNCHANGED))
cv2.imwrite('Assets/enemies/vampire.png', cv2.imread('Assets/enemies/zombie_stalker/preview.png', cv2.IMREAD_UNCHANGED))
cv2.imwrite('Assets/enemies/demon.png', cv2.imread('Assets/enemies/zombie_toxic/preview.png', cv2.IMREAD_UNCHANGED))
cv2.imwrite('Assets/enemies/boss.png', cv2.imread('Assets/enemies/boss_abomination/preview.png', cv2.IMREAD_UNCHANGED))
print('Updated legacy preview files successfully!')
