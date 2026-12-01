import os
import cv2
import numpy as np

# Canvas settings
CANVAS_W = 448
CANVAS_H = 256
CANVAS_CX = 224
CANVAS_FY = 240

# -------------------------------------------------------------
# 1. BUILD SINGLE ZOMBIE
# -------------------------------------------------------------
print("Building Single Zombie from zombies_nuevos.png...")
zombie_src = cv2.imread('Assets/enemies/zombies_nuevos.png', cv2.IMREAD_UNCHANGED)
assert zombie_src is not None, "Failed to load zombies_nuevos.png"

def get_zombie_boxes(x1, y1, x2, y2, min_area=800, min_h=40):
    sub = zombie_src[y1:y2, x1:x2]
    alpha = sub[:, :, 3]
    num_labels, labels, stats, centroids = cv2.connectedComponentsWithStats((alpha > 20).astype(np.uint8))
    boxes = []
    for i in range(1, num_labels):
        x, y, w, h, area = stats[i]
        if area >= min_area and h >= min_h:
            boxes.append((x + x1, y + y1, w, h, area))
    boxes.sort(key=lambda b: b[0])
    return boxes

raw_zombie_anims = {
    'idle': (get_zombie_boxes(0, 48, 750, 255), 244),
    'walk': (get_zombie_boxes(750, 48, 1536, 255), 239),
    'run': (get_zombie_boxes(0, 302, 950, 500), 476),
    'jump': (get_zombie_boxes(950, 292, 1536, 500), 487),
    'attack': (get_zombie_boxes(0, 540, 1000, 745), 733),
    'hit': (get_zombie_boxes(1000, 540, 1536, 745), 733),
    'death': (get_zombie_boxes(0, 800, 1000, 1024), 985),
    'defend': (get_zombie_boxes(1000, 800, 1536, 1024), 985)
}

zombie_frames = {}
for anim_name, (boxes, floor_y) in raw_zombie_anims.items():
    zombie_frames[anim_name] = []
    for i, (x, y, w, h, a) in enumerate(boxes):
        dest_y = CANVAS_FY - (floor_y - y)
        crop = zombie_src[y:y+h, x:x+w].copy()
        alpha = crop[:, :, 3]
        ys, xs = np.where(alpha > 20)
        low_y = ys.max() - min(30, h // 3)
        foot_xs = xs[ys >= low_y]
        fc_rel = foot_xs.mean() if len(foot_xs) > 0 else w / 2.0
        
        if anim_name == 'death':
            if i == 4:
                dest_x = CANVAS_CX - 100
            elif i == 3:
                dest_x = CANVAS_CX - 70
            elif i == 2:
                dest_x = CANVAS_CX - 110
            else:
                dest_x = int(round(CANVAS_CX - fc_rel))
        elif anim_name == 'attack':
            if i == 3:
                dest_x = CANVAS_CX - 50
            else:
                dest_x = int(round(CANVAS_CX - fc_rel))
        else:
            dest_x = int(round(CANVAS_CX - fc_rel))
            
        canvas = np.zeros((CANVAS_H, CANVAS_W, 4), dtype=np.uint8)
        x1_c = max(0, dest_x)
        y1_c = max(0, dest_y)
        x2_c = min(CANVAS_W, dest_x + w)
        y2_c = min(CANVAS_H, dest_y + h)
        crop_x1 = x1_c - dest_x
        crop_y1 = y1_c - dest_y
        crop_x2 = crop_x1 + (x2_c - x1_c)
        crop_y2 = crop_y1 + (y2_c - y1_c)
        canvas[y1_c:y2_c, x1_c:x2_c] = crop[crop_y1:crop_y2, crop_x1:crop_x2]
        canvas[canvas[:, :, 3] < 12] = 0
        zombie_frames[anim_name].append(canvas)

# Add 4th transition frame to hit
h1 = zombie_frames['hit'][1].astype(np.float32)
h2 = zombie_frames['hit'][2].astype(np.float32)
h_blend = np.clip(h1 * 0.5 + h2 * 0.5, 0, 255).astype(np.uint8)
zombie_frames['hit'].insert(2, h_blend)

# -------------------------------------------------------------
# 2. SYNTHESIZE SKELETON, VAMPIRE, WEREWOLF ANIMATIONS
# -------------------------------------------------------------

def warp_base_creature(img, dx_g=0.0, dy_g=0.0, lean_deg=0.0, leg_l=0.0, leg_r=0.0, squash_y=1.0, stretch_x=1.0, flash=0.0, arm_reach=0.0):
    src_h, src_w = img.shape[:2]
    src_cx = src_w / 2.0
    src_fy = 236.0
    
    y_coords, x_coords = np.mgrid[0:CANVAS_H, 0:CANVAS_W].astype(np.float32)
    rx = x_coords - CANVAS_CX - dx_g
    ry = y_coords - CANVAS_FY - dy_g
    
    ry /= max(0.01, squash_y)
    rx /= max(0.01, stretch_x)
    
    h_norm = np.clip(-ry / 220.0, 0.0, 1.2)
    
    # Lean angle
    rad = np.radians(lean_deg)
    rx -= h_norm * 220.0 * np.sin(rad)
    
    # Leg displacement on lower 35% of body
    leg_factor = np.clip(1.0 - h_norm / 0.35, 0.0, 1.0)
    is_left = rx < 0
    rx -= np.where(is_left, leg_l * leg_factor, leg_r * leg_factor)
    
    # Arm reach on upper right side
    if arm_reach != 0.0:
        arm_factor = np.clip((h_norm - 0.3) / 0.4, 0.0, 1.0) * np.clip(rx / 60.0, 0.0, 1.0)
        rx -= arm_reach * arm_factor
        
    map_x = src_cx + rx
    map_y = src_fy + ry
    
    res = cv2.remap(img, map_x, map_y, cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
    res[res[:, :, 3] < 12] = 0
    
    if flash > 0.0:
        a = res[:, :, 3]
        mask = a > 20
        res[mask, :3] = np.clip(res[mask, :3].astype(np.float32) * (1.0 + flash * 1.6) + flash * 45.0, 0, 255).astype(np.uint8)
        
    return res

def draw_slash_effect(canvas, color, style="sword"):
    # Draws a dynamic crescent slash effect in front of the attack
    h, w = canvas.shape[:2]
    overlay = canvas.copy()
    if style == "sword":
        # Sharp silver-cyan arc
        pts = np.array([[260, 140], [295, 110], [330, 95], [360, 120], [340, 150], [300, 175], [265, 190], [290, 155]], np.int32)
        cv2.fillPoly(overlay, [pts], (*color, 210))
        cv2.polylines(overlay, [pts], True, (255, 255, 255, 240), 2, cv2.LINE_AA)
    elif style == "claw":
        # Double feral red/amber claw sweeps
        for offset in [-12, 12]:
            pts = np.array([[255, 120+offset], [310, 110+offset], [365, 135+offset], [350, 150+offset], [295, 130+offset]], np.int32)
            cv2.fillPoly(overlay, [pts], (*color, 220))
            cv2.polylines(overlay, [pts], True, (255, 230, 180, 240), 2, cv2.LINE_AA)
    elif style == "vampire":
        # Crimson crescent mist arc
        pts = np.array([[260, 130], [315, 95], [370, 115], [355, 145], [310, 140], [270, 165]], np.int32)
        cv2.fillPoly(overlay, [pts], (*color, 230))
        cv2.polylines(overlay, [pts], True, (255, 160, 200, 250), 2, cv2.LINE_AA)
        
    alpha_mask = overlay[:, :, 3] > 0
    canvas[alpha_mask] = overlay[alpha_mask]
    return canvas

def generate_creature_frames(base_img, creature_type):
    frames = {
        'idle': [],
        'walk': [],
        'run': [],
        'attack': [],
        'hit': [],
        'death': [],
        'defend': [],
        'jump': []
    }
    
    # 1. IDLE (4 frames)
    for i, t in enumerate([0.0, 0.25, 0.5, 0.75]):
        dy = -np.sin(t * np.pi * 2.0) * (3.5 if creature_type != 'vampire' else 6.0)
        sx = 1.0 + np.sin(t * np.pi * 2.0) * 0.015
        sy = 1.0 - np.sin(t * np.pi * 2.0) * 0.012
        lean = np.sin(t * np.pi * 2.0) * 1.5
        frames['idle'].append(warp_base_creature(base_img, dy_g=dy, squash_y=sy, stretch_x=sx, lean_deg=lean))
        
    # 2. WALK (6 frames)
    for i in range(6):
        t = i / 6.0
        phase = np.sin(t * np.pi * 2.0)
        bob = -abs(np.sin(t * np.pi * 2.0)) * 5.0
        leg_l = phase * 16.0
        leg_r = -phase * 16.0
        lean = 3.0 + phase * 1.5
        frames['walk'].append(warp_base_creature(base_img, dy_g=bob, leg_l=leg_l, leg_r=leg_r, lean_deg=lean))
        
    # 3. RUN (6 frames)
    # Fast, charging sprint with strong forward lean and wide strides
    for i in range(6):
        t = i / 6.0
        phase = np.sin(t * np.pi * 2.0)
        # Airborne bounce on stride apex
        dy_lift = -abs(np.sin(t * np.pi * 2.0)) * 8.0 - 2.0
        leg_l = phase * 28.0
        leg_r = -phase * 28.0
        lean = 13.0 + phase * 3.0
        dx = 14.0
        frames['run'].append(warp_base_creature(base_img, dx_g=dx, dy_g=dy_lift, leg_l=leg_l, leg_r=leg_r, lean_deg=lean, stretch_x=1.04))
        
    # 4. ATTACK (6 frames)
    # Windup, apex, forward lunge with slash, follow-through, recovery
    # Frame 0: Windup
    frames['attack'].append(warp_base_creature(base_img, dx_g=-10.0, dy_g=2.0, lean_deg=-6.0, arm_reach=-15.0))
    # Frame 1: Full cocked ready
    frames['attack'].append(warp_base_creature(base_img, dx_g=-14.0, dy_g=-3.0, lean_deg=-10.0, arm_reach=-22.0))
    # Frame 2: Violent forward lunge + slash
    f2 = warp_base_creature(base_img, dx_g=28.0, dy_g=1.0, lean_deg=14.0, arm_reach=30.0, stretch_x=1.06)
    if creature_type == 'skeleton':
        f2 = draw_slash_effect(f2, (200, 220, 240), style="sword")
    elif creature_type == 'vampire':
        f2 = draw_slash_effect(f2, (40, 20, 200), style="vampire")
    elif creature_type == 'werewolf':
        f2 = draw_slash_effect(f2, (30, 100, 240), style="claw")
    frames['attack'].append(f2)
    # Frame 3: Maximum extension follow-through
    f3 = warp_base_creature(base_img, dx_g=36.0, dy_g=3.0, lean_deg=16.0, arm_reach=38.0, stretch_x=1.08)
    if creature_type == 'skeleton':
        f3 = draw_slash_effect(f3, (220, 240, 255), style="sword")
    elif creature_type == 'vampire':
        f3 = draw_slash_effect(f3, (60, 20, 220), style="vampire")
    elif creature_type == 'werewolf':
        f3 = draw_slash_effect(f3, (40, 140, 255), style="claw")
    frames['attack'].append(f3)
    # Frame 4: Pulling back
    frames['attack'].append(warp_base_creature(base_img, dx_g=16.0, dy_g=2.0, lean_deg=8.0, arm_reach=12.0))
    # Frame 5: Return to combat stance
    frames['attack'].append(warp_base_creature(base_img, dx_g=4.0, dy_g=0.0, lean_deg=2.0))
    
    # 5. HIT (4 frames)
    # Frame 0: Impact flinch
    frames['hit'].append(warp_base_creature(base_img, dx_g=-18.0, dy_g=2.0, lean_deg=-12.0, flash=0.6))
    # Frame 1: Maximum stagger back
    frames['hit'].append(warp_base_creature(base_img, dx_g=-26.0, dy_g=4.0, lean_deg=-16.0, flash=0.2))
    # Frame 2: Regaining footing
    frames['hit'].append(warp_base_creature(base_img, dx_g=-12.0, dy_g=1.0, lean_deg=-6.0))
    # Frame 3: Stabilized
    frames['hit'].append(warp_base_creature(base_img, dx_g=-2.0, dy_g=0.0, lean_deg=0.0))
    
    # 6. DEATH (5 frames)
    # Frame 0: Fatal blow
    frames['death'].append(warp_base_creature(base_img, dx_g=-10.0, lean_deg=-14.0, flash=0.5))
    # Frame 1: Knees buckle, dropping
    frames['death'].append(warp_base_creature(base_img, dx_g=-4.0, squash_y=0.72, stretch_x=1.08, lean_deg=4.0))
    # Frame 2: Heavy collapse downwards
    frames['death'].append(warp_base_creature(base_img, dx_g=10.0, squash_y=0.45, stretch_x=1.22, lean_deg=10.0))
    # Frame 3: Hitting floor flat
    frames['death'].append(warp_base_creature(base_img, dx_g=22.0, squash_y=0.25, stretch_x=1.38, lean_deg=14.0))
    # Frame 4: Inert pile on floor
    frames['death'].append(warp_base_creature(base_img, dx_g=30.0, squash_y=0.15, stretch_x=1.52, lean_deg=18.0))
    
    # 7. DEFEND (4 frames)
    frames['defend'].append(warp_base_creature(base_img, dx_g=6.0, squash_y=0.96, lean_deg=-3.0, arm_reach=-10.0))
    frames['defend'].append(warp_base_creature(base_img, dx_g=10.0, squash_y=0.94, lean_deg=-4.0, arm_reach=-14.0, stretch_x=1.04))
    frames['defend'].append(warp_base_creature(base_img, dx_g=8.0, squash_y=0.93, lean_deg=-3.5, arm_reach=-12.0, stretch_x=1.03))
    frames['defend'].append(warp_base_creature(base_img, dx_g=6.0, squash_y=0.95, lean_deg=-3.0, arm_reach=-10.0))
    
    # 8. JUMP (5 frames)
    frames['jump'].append(warp_base_creature(base_img, dy_g=6.0, squash_y=0.90, stretch_x=1.05)) # crouch
    frames['jump'].append(warp_base_creature(base_img, dy_g=-16.0, squash_y=1.08, stretch_x=0.96, lean_deg=6.0)) # launch
    frames['jump'].append(warp_base_creature(base_img, dy_g=-28.0, squash_y=1.04, stretch_x=0.98, lean_deg=4.0)) # apex
    frames['jump'].append(warp_base_creature(base_img, dy_g=-14.0, squash_y=1.02, stretch_x=0.99, lean_deg=2.0)) # fall
    frames['jump'].append(warp_base_creature(base_img, dy_g=4.0, squash_y=0.92, stretch_x=1.04)) # land
    
    return frames

# Generate frames for Skeleton, Vampire, Werewolf
skel_base = cv2.imread('Assets/enemies/backup_old/skeleton.png', cv2.IMREAD_UNCHANGED)
vamp_base = cv2.imread('Assets/enemies/backup_old/vampire.png', cv2.IMREAD_UNCHANGED)
were_base = cv2.imread('Assets/enemies/backup_old/demon.png', cv2.IMREAD_UNCHANGED)
boss_base = cv2.imread('Assets/enemies/backup_old/boss.png', cv2.IMREAD_UNCHANGED)

print("Synthesizing Skeleton animations...")
skel_frames = generate_creature_frames(skel_base, 'skeleton')
print("Synthesizing Vampire animations...")
vamp_frames = generate_creature_frames(vamp_base, 'vampire')
print("Synthesizing Werewolf animations...")
were_frames = generate_creature_frames(were_base, 'werewolf')
print("Synthesizing Boss animations...")
boss_frames = generate_creature_frames(boss_base, 'boss')

# -------------------------------------------------------------
# 3. WRITE ASSETS & SPRITEFRAMES (.tres)
# -------------------------------------------------------------

CREATURE_SETS = {
    'zombie': {
        'frames': zombie_frames,
        'preview': zombie_frames['idle'][0],
    },
    'skeleton': {
        'frames': skel_frames,
        'preview': skel_frames['idle'][0],
    },
    'vampire': {
        'frames': vamp_frames,
        'preview': vamp_frames['idle'][0],
    },
    'werewolf': {
        'frames': were_frames,
        'preview': were_frames['idle'][0],
    },
    'boss_abomination': {
        'frames': boss_frames,
        'preview': boss_frames['idle'][0],
    }
}

FPS_CONFIG = {
    'idle': (5.0, True),
    'walk': (7.0, True),
    'run': (10.0, True),
    'attack': (10.0, False),
    'hit': (10.0, False),
    'hurt': (10.0, False),
    'death': (7.0, False),
    'defend': (6.0, True),
    'jump': (8.0, False),
}

for c_name, c_data in CREATURE_SETS.items():
    out_dir = os.path.join('Assets/enemies', c_name)
    os.makedirs(out_dir, exist_ok=True)
    
    # Save preview image
    cv2.imwrite(os.path.join(out_dir, 'preview.png'), c_data['preview'])
    
    manifest = []
    for anim_name, frames in c_data['frames'].items():
        for fi, f in enumerate(frames):
            fname = f"{anim_name}_{fi}.png"
            fpath = os.path.join(out_dir, fname)
            cv2.imwrite(fpath, f)
            manifest.append((anim_name, fi, f"res://Assets/enemies/{c_name}/{fname}", f"t_{anim_name}_{fi}"))
            
    # Also write frames.tres
    tres_path = os.path.join(out_dir, 'frames.tres')
    with open(tres_path, 'w', encoding='utf-8') as f:
        f.write(f'[gd_resource type="SpriteFrames" load_steps={len(manifest) + 2} format=3]\n\n')
        for anim_name, fi, rpath, tid in manifest:
            f.write(f'[ext_resource type="Texture2D" path="{rpath}" id="{tid}"]\n')
        f.write('\n[resource]\nanimations = [')
        
        anim_entries = []
        for anim_key in ['idle', 'walk', 'run', 'attack', 'hit', 'death', 'defend', 'jump']:
            fps, loop = FPS_CONFIG[anim_key]
            a_frames = [item for item in manifest if item[0] == anim_key]
            f_list = [f'{{\n"duration": 1.0,\n"texture": ExtResource("{tid}")\n}}' for _, _, _, tid in a_frames]
            loop_str = "true" if loop else "false"
            entry = f'''{{\n"frames": [\n{",\n".join(f_list)}\n],\n"loop": {loop_str},\n"name": &"{anim_key}",\n"speed": {fps:.1f}\n}}'''
            anim_entries.append(entry)
            
        # Add hurt alias pointing to hit frames
        hit_frames = [item for item in manifest if item[0] == 'hit']
        f_list_h = [f'{{\n"duration": 1.0,\n"texture": ExtResource("{tid}")\n}}' for _, _, _, tid in hit_frames]
        hurt_entry = f'''{{\n"frames": [\n{",\n".join(f_list_h)}\n],\n"loop": false,\n"name": &"hurt",\n"speed": 10.0\n}}'''
        anim_entries.append(hurt_entry)
        
        f.write(",\n".join(anim_entries))
        f.write('\n]\n')
    print(f'Wrote {tres_path} with {len(manifest)} frames.')

# Update root preview icons in Assets/enemies/
cv2.imwrite('Assets/enemies/zombie.png', cv2.imread('Assets/enemies/zombie/preview.png', cv2.IMREAD_UNCHANGED))
cv2.imwrite('Assets/enemies/skeleton.png', cv2.imread('Assets/enemies/skeleton/preview.png', cv2.IMREAD_UNCHANGED))
cv2.imwrite('Assets/enemies/vampire.png', cv2.imread('Assets/enemies/vampire/preview.png', cv2.IMREAD_UNCHANGED))
cv2.imwrite('Assets/enemies/demon.png', cv2.imread('Assets/enemies/werewolf/preview.png', cv2.IMREAD_UNCHANGED))
cv2.imwrite('Assets/enemies/boss.png', cv2.imread('Assets/enemies/boss_abomination/preview.png', cv2.IMREAD_UNCHANGED))

print("ALL CREATURES BUILT SUCCESSFULLY!")
