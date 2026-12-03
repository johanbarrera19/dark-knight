"""Bake the shipped atlas textures and terrain for circles V through VII."""
import argparse
import json
import re
from math import floor
from pathlib import Path
import zlib

import numpy as np
from PIL import Image, ImageEnhance, ImageOps

from build_level_art import ROOT, PALETTES, bake, fixtures
from build_expansion_terrain import grid


THEMES = ("styx", "dis", "violence")
BOSSES = ("flegias", "inquisitor", "minotaur")
WORLD = ROOT / "Assets/world"
PIXEL = Image.Resampling.LANCZOS
TERRAIN = {
    "styx": ((15, 24, 26),(44, 58, 50),(128, 149, 123),(71, 101, 71),(71, 125, 101)),
    "dis": ((23, 17, 21),(65, 47, 43),(166, 138, 102),(122, 78, 56),(162, 77, 44)),
    "violence": ((25, 17, 24),(61, 46, 58),(155, 123, 126),(116, 69, 74),(169, 70, 55)),
}
PROP_CROPS = {
    "dead_cypress": (2,0,403,347), "skiff": (415,190,865,356), "styx_ruin": (884,41,1292,354),
    "dis_door": (0,348,447,740), "sarcophagus": (453,400,929,740), "tomb_statue": (962,350,1292,740),
    "dis_glass": (0,739,372,1180), "soul_tree": (368,742,917,1180), "basalt_ruin": (879,762,1292,1180),
}
MATERIALS = {
    "styx_marsh": TERRAIN["styx"], "styx_ruins": ((17,23,28),(47,59,58),(138,155,147),(76,106,104),(70,109,106)),
    "styx_gate": ((25,17,25),(57,44,51),(148,117,117),(121,75,79),(119,53,54)),
    "dis_graves": TERRAIN["dis"], "dis_cathedral": ((20,16,24),(61,49,50),(169,145,111),(128,105,71),(156,109,53)),
    "dis_sanctuary": ((24,17,21),(60,42,45),(169,124,98),(136,74,63),(162,66,44)),
    "violence_river": TERRAIN["violence"], "violence_forest": ((19,19,32),(49,49,68),(127,131,158),(87,88,131),(96,98,166)),
    "violence_desert": ((25,21,21),(60,53,46),(167,134,105),(136,95,67),(173,77,45)),
}
ENEMY_HEIGHTS = ((72,68,72,62,76,80,75),(76,78,76,71,78,88,78),(85,81,62,78,90,83,77,96))


def save(image, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, optimize=True)


def cell(image, columns, rows, column, row, margin=0):
    width, height = image.size
    return image.crop((round(column*width/columns)+margin,round(row*height/rows)+margin,
                       round((column+1)*width/columns)-margin,round((row+1)*height/rows)-margin))


def clean(sprite):
    sprite = sprite.convert("RGBA")
    alpha = sprite.getchannel("A").point(lambda a: min(255, max(0, (a-31)*255//218)))
    sprite.putalpha(alpha)
    box = alpha.getbbox()
    return sprite.crop(box) if box else sprite


def at_height(sprite, height):
    return sprite.resize((round(sprite.width * height / sprite.height), height), PIXEL)


def grounded(sprite, size, anchor, offset=0):
    frame = Image.new("RGBA", size)
    frame.paste(sprite, ((size[0] - sprite.width) // 2 + offset, anchor - sprite.height))
    return frame


def frames_resource(folder, filename, sprites, clips, cell_size):
    width, height = cell_size
    columns = min(8, len(sprites), 2048 // width)
    atlas = Image.new("RGBA", (width * columns, height * ((len(sprites) + columns - 1) // columns)))
    for index, sprite in enumerate(sprites):
        atlas.paste(sprite, (width * (index % columns), height * (index // columns)))
    target = folder / (filename + ".png")
    save(atlas, target)
    path = target.relative_to(ROOT).as_posix()
    lines = [f'[gd_resource type="SpriteFrames" load_steps={len(sprites)+2} format=3]',
             f'[ext_resource type="Texture2D" path="res://{path}" id="1"]']
    for index in range(len(sprites)):
        lines.extend([f'[sub_resource type="AtlasTexture" id="f{index}"]', 'atlas = ExtResource("1")',
                      f'region = Rect2({(index % columns)*width}, {(index // columns)*height}, {width}, {height})', 'filter_clip = true'])
    definitions = []
    for clip, (sequence, fps, loop) in clips.items():
        frames = ', '.join(f'{{"duration": 1.0, "texture": SubResource("f{index}")}}' for index in sequence)
        definitions.append(f'{{"frames": [{frames}], "loop": {str(loop).lower()}, "name": &"{clip}", "speed": {float(fps)}}}')
    lines.extend(['[resource]', 'animations = ['+',\n'.join(definitions)+']'])
    (folder / (filename + ".tres")).write_text('\n'.join(lines)+'\n', encoding="utf-8")


def bosses(portraits, motion):
    clips = {}
    for names, sequence, fps, loop in [
        ("idle", [6,7,6], 5, True),
        ("walk pursuit run", [0,6,1,7], 9, True),
        ("turn fall", [0,6], 9, False),
        ("jump dash brace", [2,0,1], 12, False),
        ("intro charge defend phase invocation", [6,7,4,4], 9, False),
        ("windup overhead", [6,0,2,2], 10, False),
        ("slash heavy riposte slam", [2,3,3,0,6], 13, False),
        ("combo triple_bite", [2,3,0,2,3,1,3,6], 15, False),
        ("cast", [4,4,3,4,6], 10, False),
        ("recover land heavy_recover ritual_recover hurt", [3,1,7,6], 11, False),
        ("death", [7,3,5,5,5,5], 8, False),
    ]:
        for name in names.split():
            clips[name] = (sequence, fps, loop)
    for index, name in enumerate(BOSSES):
        model = [clean(cell(motion, 6, 3, column, index, 4)) for column in range(6)]
        scale = (145,154,166)[index] / max(model[0].height, model[1].height)
        images = [grounded(at_height(pose, round(pose.height * scale)), (236,168), 168) for pose in model]
        images += [grounded(at_height(model[0], round(model[0].height*scale)), (236,168), height) for height in (168,167)]
        frames_resource(ROOT/"Assets/boses"/name, "frames", images, clips, (236,168))
        wide = clean(cell(portraits,3,1,index,0))
        face = wide.crop((round(wide.width*.18),0,round(wide.width*.80),round(wide.height*.62)))
        face.thumbnail((128,128), PIXEL)
        save(grounded(face,(128,128),128), ROOT/"Assets/ui/portraits"/(name+".png"))


def boss_motion(file, name):
    index = BOSSES.index(name)
    source = Image.open(file)
    cells = [cell(source, 7, 4, col, row, 1) for row in range(4) for col in range(7)]
    sequence = [clean(frame) for frame in cells]
    standing = sorted(frame.height for frame in sequence[:7])[3]
    ratio = (144, 153, 162)[index] / standing
    frame_size = (248, 206)
    baseline = frame_size[1]
    frames = []
    if max(max(frame.size) for frame in sequence)*ratio > min(frame_size):
        raise ValueError(f"{name}: increase atlas cell padding to fit the largest pose")
    for raw, pose in zip(cells, sequence):
        left, _, right, _ = raw.getchannel("A").point(lambda alpha: 255 if alpha > 31 else 0).getbbox()
        pivot = round((left + right - raw.width) * ratio * 0.5)
        art = at_height(pose, round(pose.height * ratio))
        frames.append(grounded(art, frame_size, baseline, pivot))
    clips = {
        "idle": ([7,13,21,13],4,True),
        "walk": ([0,1,2,3,4,5,6],11,True),
        "pursuit": ([0,1,2,3,4,5,6],17,True),
        "run": ([0,1,2,3,4,5,6],17,True),
        "turn": ([13,21,7],9,False),
        "dash": ([8,9,10,11,11,12],14,False),
        "brace": ([7,8,8,9],11,False),
        "jump": ([8,9,10,10],12,False),
        "fall": ([10,11,12],12,False),
        "land": ([12,8,13,7],12,False),
        "intro": ([7,21,22,23,24,27],10,False),
        "windup": ([7,14,15,16],12,False),
        "overhead": ([7,14,15,16],12,False),
        "heavy": ([16,17,18,19,20,13],15,False),
        "slash": ([16,17,18,19,20,13],15,False),
        "riposte": ([16,17,18,19,20,13],16,False),
        "slam": ([16,17,18,19,20,13],14,False),
        "combo": ([16,17,18,19,20,15,16,18,19,20],16,False),
        "triple_bite": ([16,17,18,19,20,15,16,18,19,15,16,18,19,20],17,False),
        "charge": ([21,22,24,24],9,False),
        "cast": ([24,25,26,27],14,False),
        "blink": ([24,25,16,17,18,19,20],15,False),
        "phase": ([21,22,23,24,25,26,27],9,False),
        "invocation": ([24,25,26,27],10,False),
        "defend": ([21,22,23,23,23],10,False),
        "recover": ([20,26,27,13],11,False),
        "heavy_recover": ([19,20,14,13],11,False),
        "ritual_recover": ([26,27,21,13],11,False),
        "hurt": ([23,8,12,13],13,False),
    }
    old_frames = Image.open(ROOT/"Assets/boses"/name/"frames.png")
    collapse = clean(old_frames.crop((5*236,0,6*236,min(old_frames.height,168))))
    # Preserve the separately authored downed pose for the end of the collapse.
    if old_frames.width == 8*236 and old_frames.height == 168:
        falls = at_height(collapse, round(collapse.height * ((144,153,162)[BOSSES.index(name)] / 146)))
        frames.append(grounded(falls, frame_size, baseline))
        clips["death"] = ([23,26,8,12,28,28,28],9,False)
    else:
        clips["death"] = ([23,26,8,12,8,8],9,False)
    # Godot uses an offset of half the texture height for feet-at-origin sprites.
    frames_resource(ROOT/"Assets/boses"/name, "combat_motion", frames, clips, frame_size)
    return frame_size[1]


def impact_motion(file):
    source = Image.open(file)
    frame_size = (128, 128)
    atlas = Image.new("RGBA", (8 * frame_size[0], 3 * frame_size[1]))
    for row in range(3):
        stages = [clean(cell(source, 8, 3, column, row, 3)) for column in range(8)]
        ratio = 120 / max(max(frame.size) for frame in stages)
        for column, art in enumerate(stages):
            baked = grounded(at_height(art, max(1, round(art.height * ratio))), frame_size, 121)
            atlas.paste(baked, (column * 128, row * 128))
    save(atlas, ROOT/"Assets/fx/boss_attacks/lower_circles.png")


def enemies(standing, action):
    clips = {"idle":([0,1,0],5,True), "walk":([2,0,3,1],8,True), "run":([2,3,2,1],13,True),
             "attack":([1,4,5,6,0],13,False), "defend":([4,1],6,False), "jump":([2,5],8,False),
             "hurt":([4,1,0],10,False), "death":([4,0],6,False)}
    for row, heights in enumerate(ENEMY_HEIGHTS):
        for variant, height in enumerate(heights):
            sheet, source_row, source_col = standing, row, variant
            if row == 2 and variant == 6:
                source_row = 1
            if row == 2 and variant == 7:
                source_col = 6
            pose = at_height(clean(cell(sheet,7,3,source_col,source_row,4)),height)
            strike_sheet = action if action else standing
            attack = at_height(clean(cell(strike_sheet,7,3,source_col,source_row,4)),height)
            art = [grounded(pose.rotate(angle, Image.Resampling.BICUBIC, expand=True), (158,104), 104+dy, dx)
                   for angle, dx, dy in [(0,0,0),(-2,0,-1),(4,2,-2),(-4,-2,0),(-8,-3,1)]]
            art.extend(grounded(attack,(158,104),103,dx) for dx in (4,1))
            frames_resource(ROOT/"Assets/enemies/deep", f"{row}_{variant}", art, clips,(158,104))


def landscapes(atlas, props):
    labels = [["styx_marsh","styx_ruins","styx_gate"],["dis_graves","dis_cathedral","dis_sanctuary"],
              ["violence_river","violence_forest","violence_desert"]]
    for i, theme in enumerate(THEMES):
        folder = WORLD/theme
        vistas = [cell(atlas,3,3,j,i,2).resize((1112,625),Image.Resampling.BICUBIC) for j in range(3)]
        for name, vista in zip(labels[i], vistas):
            save(vista,folder/(name+".png"))
        save(vistas[0],folder/"panorama.png")
        save(vistas[(1,1,0)[i]],folder/"arena_panorama.png")
        name = ("styx_ruin","dis_glass","basalt_ruin")[i]
        relief = clean(props.crop(PROP_CROPS[name]))
        relief.thumbnail((260,260),PIXEL)
        save(relief,folder/"whole_relief.png")
    for name, box in PROP_CROPS.items():
        prop = clean(props.crop(box))
        prop.thumbnail((420,360),PIXEL)
        save(prop,WORLD/"props"/(name+".png"))
    if not (WORLD/"props/river_bastion.png").exists():
        save(clean(props.crop(PROP_CROPS["basalt_ruin"])),WORLD/"props/river_bastion.png")


def equipment(objects):
    for i, theme in enumerate(THEMES):
        source = Image.open(WORLD/"mechanisms"/("traps_"+("catacombs","cathedral","cathedral")[i]+".png")).convert("RGBA")
        pixels = np.array(source)
        ink, edge = TERRAIN[theme][1], TERRAIN[theme][2]
        luma = np.mean(pixels[:,:,:3], axis=2)[:,:,None] / 255
        metal = np.array(ink) + (np.array(edge)-ink) * luma * 1.8
        mask = np.zeros(pixels.shape[:2],dtype=bool)
        mask[:128] = True
        pixels[:,:,:3][mask] = np.clip(metal,0,255).astype(np.uint8)[mask]
        art = Image.fromarray(pixels)
        if objects is not None:
            overrides = [[(0,0,0,(40,40)),],[(0,1,3,(62,54))],[(0,2,10,(32,58)),(1,0,35,(56,62)),(1,2,34,(22,13))]]
            for col,row,slot,size in overrides[i]:
                sprite = clean(cell(objects,3,3,col,row,6)).resize(size,PIXEL)
                at = ((slot % 8)*64,(slot // 8)*64)
                art.paste(Image.new("RGBA",(64,64)),at)
                art.paste(sprite,at)
        save(art,WORLD/"mechanisms"/("traps_"+theme+".png"))
    if objects is not None:
        sprite = clean(cell(objects,3,3,2,0,5))
        sprite.thumbnail((64,22),PIXEL)
        save(sprite, ROOT/"Assets/fx/deep_arrow.png")
        for name,col,row in [("dis_reliquary",1,1),("river_bastion",2,2)]:
            prop = clean(cell(objects,3,3,col,row,5))
            prop.thumbnail((330,290),PIXEL)
            save(prop, WORLD/"props"/(name+".png"))
        interaction_atlas(objects)
    elif not (ROOT/"Assets/fx/deep_arrow.png").exists():
        art = Image.open(WORLD/"mechanisms/traps_styx.png").convert("RGBA")
        save(art.crop((448,0,474,9)),ROOT/"Assets/fx/deep_arrow.png")


def interaction_atlas(objects):
    old = Image.open(WORLD/"interactions/worn_interactions.png").convert("RGBA")
    atlas = Image.new("RGBA",(old.width,312))
    sources = [clean(Image.open(WORLD/"props"/(name+".png"))) for name in ("styx_ruin","dis_door","basalt_ruin")]
    rails = clean(cell(objects,3,3,2,1,5))
    gate = clean(Image.open(WORLD/"props/dis_door.png"))
    for i,(theme, wall) in enumerate(zip(THEMES,sources)):
        row = old.crop((0,(i+1)*104,old.width,(i+2)*104))
        gate_tint = ImageOps.colorize(gate.convert("L"), TERRAIN[theme][0], TERRAIN[theme][2]).convert("RGBA")
        gate_tint.putalpha(gate.getchannel("A"))
        gate_tint = Image.blend(gate,gate_tint,.53)
        source = wall.crop((int(wall.width*.07),0,int(wall.width*.41),wall.height))
        for slot, art, size in [(0,source,(48,96)),(2,gate_tint,(48,102)),(3,rails.crop((0,int(rails.height*.56),rails.width,rails.height)),(60,32))]:
            row.paste(Image.new("RGBA",(64,104)),(slot*64,0))
            row.paste(art.resize(size,PIXEL),(slot*64,0))
        atlas.paste(row,(0,i*104))
    save(atlas,WORLD/"interactions/deep_interactions.png")


def broken_shelves(shelves, traps):
    result = shelves[:]
    for trap in traps:
        if trap[0] != "collapse":
            continue
        edge = floor(trap[1] - 1)
        for start, length, row in result[:]:
            end = start + length
            if row != trap[4] or start >= edge + 2 or end <= edge:
                continue
            result.remove([start, length, row])
            if start < edge:
                result.append([start, edge-start, row])
            if end > edge+2:
                result.append([edge+2, end-edge-2, row])
    return result


def terrain():
    code = (ROOT/"scripts/expansion/deep_circles.gd").read_text(encoding="utf-8")
    routes = json.loads(re.sub(r",(?=\s*\])", "", code.split("const ROUTES := ",1)[1].split("const POCKETS",1)[0]))
    rooms = json.loads(re.sub(r",(?=\s*\])", "", code.split("const POCKETS := ",1)[1].split("static func",1)[0]))
    for i, (theme, plans) in enumerate(zip(THEMES, routes)):
        folder = WORLD/theme
        PALETTES[theme] = dict(zip(("ink","wall","edge","accent","light"),TERRAIN[theme])) | {"courses": (10+i*4,20+i*3), "stone": (24+i*6,67+i*4)}
        ledge = Image.open(WORLD/("forest","cathedral","catacombs")[i]/"ledge_art.png").convert("RGBA")
        save(ImageEnhance.Color(ledge).enhance(.48),folder/"ledge_art.png")
        for name,img in zip(("iron_lamp","votive"),fixtures(PALETTES[theme])):
            save(img,folder/(name+".png"))
        exterior = ["."*32 for _ in range(14)]+["...P.......................E...."]+["#"*32 for _ in range(4)]
        bake(theme,exterior,411+i,folder/"terrain")
        path = folder/"terrain/section_00.png"
        save(Image.open(path).crop((0,336,768,528)),folder/"arena_floor.png")
        side = [rooms[i][0],None,[[10,15],[18,16],[25,15],[32,15]],[[10,6,14],[19,6,13]],[],[]]
        for plan in plans+[side]:
            if plan[0] in MATERIALS:
                PALETTES[theme].update(zip(("ink","wall","edge","accent","light"),MATERIALS[plan[0]]))
            zone = {"id":plan[0],"floor":plan[2],"shelves":broken_shelves(plan[3], plan[5])}
            rows = grid(zone)
            seed = zlib.crc32(plan[0].encode())
            bake(theme,rows,seed,WORLD/"expansion"/theme/plan[0],6)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for arg in ("panorama","bosses","poses","enemies","props","enemy-action","objects","arenas","flegias","inquisitor","minotaur","impact-motion"):
        parser.add_argument("--"+arg, type=Path)
    parser.add_argument("--terrain",action="store_true")
    args = parser.parse_args()
    if args.panorama and args.props:
        landscapes(Image.open(args.panorama),Image.open(args.props))
    if args.bosses and args.poses:
        bosses(Image.open(args.bosses),Image.open(args.poses))
    if args.enemies:
        enemies(Image.open(args.enemies),Image.open(args.enemy_action) if args.enemy_action else None)
    if args.objects or args.panorama:
        equipment(Image.open(args.objects) if args.objects else None)
    if args.arenas:
        art = Image.open(args.arenas)
        for i,theme in enumerate(THEMES):
            backdrop = cell(art,1,3,0,i,2)
            save(backdrop,WORLD/theme/"arena_panorama.png")
    for boss in BOSSES:
        motion = getattr(args, boss)
        if motion:
            print(f"{boss}: {boss_motion(motion,boss)} px de alto por celda")
    if args.impact_motion:
        impact_motion(args.impact_motion)
    if args.terrain:
        terrain()


if __name__ == "__main__":
    main()
