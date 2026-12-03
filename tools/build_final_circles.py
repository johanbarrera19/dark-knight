"""Integrate the last two circles' character, effect, and scenery atlases."""
import argparse
import json
import re
from pathlib import Path
from zlib import crc32

from PIL import Image, ImageOps

from build_deep_circles import WORLD, ROOT, clean, cell, at_height, grounded, frames_resource, save, broken_shelves
from build_expansion_terrain import grid
from build_level_art import PALETTES, bake, fixtures

THEMES = ("malebolge", "cocytus")
BIOMES = (
    ("fraud_ditches", "fraud_prophets", "fraud_abyss"),
    ("ice_city", "ice_caves", "ice_judeca"),
)
PROPS = (
    ("fraud_arch", "fraud_mask", "fraud_cage", "fraud_statue"),
    ("ice_arch", "frozen_soul", "ice_chain", "ice_icicle"),
)
BOSSES = {"malacoda": 125, "gerion": 160, "anteo": 172, "lucifer": 195}
COLOR = (
    ((20,21,30),(62,59,70),(171,157,141),(114,111,83),(119,100,147)),
    ((18,28,47),(49,69,97),(166,194,215),(107,132,166),(103,140,207)),
)
RESAMPLE = Image.Resampling.LANCZOS
HEIGHTS = ((78,81,83,78,82,87,66,76),(82,76,81,85,94,94,70,85))


def plans():
    script = (ROOT/"scripts/expansion/final_circles.gd").read_text(encoding="utf-8")
    route_data = script.split("const ROUTES := ",1)[1].split("const POCKETS",1)[0]
    pocket_data = script.split("const POCKETS := ",1)[1].split("const INSCRIPTIONS",1)[0]
    decode = lambda value: json.loads(re.sub(r",(?=\s*\])", "", value))
    return decode(route_data), decode(pocket_data)


def landscape(panoramas, props):
    for row, theme in enumerate(THEMES):
        target = WORLD/theme
        for index, name in enumerate((*BIOMES[row], "arena_panorama")):
            image = cell(panoramas,4,2,index,row,3).resize((768,768),RESAMPLE)
            save(image,target/(name+".png"))
            if index == 0:
                save(image,target/"panorama.png")
        for index, name in enumerate(PROPS[row]):
            prop = clean(cell(props,4,2,index,row,2))
            prop.thumbnail((310,350),RESAMPLE)
            save(prop,WORLD/"props"/(name+".png"))
            if index == 0:
                save(prop,target/"whole_relief.png")
    icicle = clean(cell(props,4,2,3,1,5))
    shard = icicle.rotate(90, expand=True)
    shard.thumbnail((70,31),RESAMPLE)
    save(shard,ROOT/"Assets/fx/cocytus_shard.png")
    mechanisms(icicle)


def grade(source, row):
    color = COLOR[row]
    art = ImageOps.colorize(source.convert("L"), color[0], color[2]).convert("RGBA")
    art.putalpha(source.getchannel("A"))
    return Image.blend(source, art, .73)


def mechanisms(icicle):
    worn = Image.open(WORLD/"interactions/deep_interactions.png").convert("RGBA")
    doors = Image.new("RGBA",(worn.width,208))
    for row, theme in enumerate(THEMES):
        base = Image.open(WORLD/"mechanisms"/("traps_dis.png" if row == 0 else "traps_violence.png")).convert("RGBA")
        trap = grade(base, row)
        if row == 1:
            spike = icicle.rotate(180, expand=True).resize((32,58),RESAMPLE)
            trap.paste(Image.new("RGBA",(64,64)),(128,64))
            trap.paste(spike,(128,64))
            for index in range(4):
                frost = (icicle if index < 2 else icicle.transpose(Image.Transpose.FLIP_LEFT_RIGHT)).resize((56,62),RESAMPLE)
                trap.paste(Image.new("RGBA",(64,64)),(index*64,128))
                trap.paste(frost,(index*64,128))
        save(trap,WORLD/"mechanisms"/("traps_"+theme+".png"))
        strip = grade(worn.crop((0,(row+1)*104,worn.width,(row+2)*104)),row)
        gate = Image.open(WORLD/"props"/(PROPS[row][0]+".png")).convert("RGBA")
        strip.paste(Image.new("RGBA",(64,104)),(128,0))
        strip.paste(gate.resize((48,102),RESAMPLE),(128,0))
        doors.paste(strip,(0,row*104))
    save(doors,WORLD/"interactions/final_interactions.png")


def terrain():
    routes, pockets = plans()
    for row, theme in enumerate(THEMES):
        target = WORLD/theme
        palette = dict(zip(("ink","wall","edge","accent","light"),COLOR[row]))
        palette.update(courses=(13+row*4,26+row*7),stone=(36,84))
        PALETTES[theme] = palette
        sample = Image.open(WORLD/("cathedral" if row == 0 else "catacombs")/"ledge_art.png").convert("RGBA")
        save(grade(sample,row),target/"ledge_art.png")
        for name,img in zip(("iron_lamp","votive"),fixtures(palette)):
            save(img,target/(name+".png"))
        outer = ["."*32 for _ in range(14)]+["...P.......................E...."]+["#"*32 for _ in range(4)]
        bake(theme,outer,511+row,target/"terrain")
        path = target/"terrain/section_00.png"
        save(Image.open(path).crop((0,336,768,528)),target/"arena_floor.png")
        pocket = pockets[row][0],None,[[10,15],[18,16],[25,15],[32,15]],[[10,6,14],[19,6,13]],[],[]
        for zone in [*routes[row],pocket]:
            record = {"id":zone[0],"floor":zone[2],"shelves":broken_shelves(zone[3],zone[5])}
            seed = crc32(zone[0].encode())
            bake(theme,grid(record),seed,WORLD/"expansion"/theme/zone[0],6)


def actor_atlas(source, name):
    sequence = [clean(cell(source,6,4,index%6,index//6,2)) for index in range(24)]
    height = sorted(art.height for art in sequence[:6])[3]
    ratio = min(BOSSES[name]/height, 215/max(art.height for art in sequence))
    frame_size = (320,220)
    art = [grounded(at_height(frame,round(frame.height*ratio)),frame_size,220) for frame in sequence]
    clips = {}
    for keys, ids, fps, loop in [
        ("idle",[6,18,6],4,True),("walk",[0,1,2,3,4,5],10,True),
        ("run pursuit",[0,1,2,3,4,5],15,True),("turn",[6,0,1],9,False),
        ("jump",[7,8,9,9],12,False),("fall",[9,10,11],10,False),("land",[11,7,6],12,False),
        ("dash",[7,8,9,10,11,6],15,False),("brace",[6,7,8],8,False),
        ("intro phase",[6,18,19,20,21,6],9,False),("charge",[18,19,19],9,False),
        ("windup overhead",[6,12,13,14],12,False),
        ("heavy slash slam riposte",[13,14,15,16,17,6],15,False),
        ("combo",[13,14,15,16,17,13,14,15,16,17],16,False),
        ("triple_bite",[13,14,15,16,17,13,14,15,16,13,14,15,16,17],17,False),
        ("cast invocation",[19,20,21,6],11,False),("blink",[19,20,13,14,15,16,17],14,False),
        ("defend",[6,18,18,21],9,False),("recover heavy_recover ritual_recover",[16,17,21,6],11,False),
        ("hurt",[22,21,18,6],12,False),("death",[22,7,11,23,23,23],10,False),
    ]:
        for key in keys.split():
            clips[key] = (ids,fps,loop)
    frames_resource(ROOT/"Assets/boses"/name,"combat_motion",art,clips,frame_size)
    portrait = sequence[6].crop((sequence[6].width*.26,0,sequence[6].width*.79,sequence[6].height*.58))
    portrait.thumbnail((128,128),RESAMPLE)
    save(grounded(portrait,(128,128),128),ROOT/"Assets/ui/portraits"/(name+".png"))


def effects(source):
    output = Image.new("RGBA",(1024,256))
    for row in range(2):
        poses = [clean(cell(source,8,2,index,row,3)) for index in range(8)]
        factor = 119/max(max(frame.size) for frame in poses)
        for index, pose in enumerate(poses):
            frame = grounded(at_height(pose,max(1,round(pose.height*factor))),(128,128),121)
            output.paste(frame,(index*128,row*128))
    save(output,ROOT/"Assets/fx/boss_attacks/final_circles.png")


def monsters(standing, attack):
    clips = {"idle":([0,1,0],5,True),"walk":([2,0,3,1],8,True),"run":([2,3,2,1],13,True),
             "attack":([1,4,5,6,0],13,False),"defend":([4,1],6,False),"jump":([2,5,6],8,False),
             "hurt":([4,1,0],10,False),"death":([4,0],6,False)}
    for row, heights in enumerate(HEIGHTS):
        for col,height in enumerate(heights):
            idle = at_height(clean(cell(standing,8,2,col,row,3)),height)
            contact = at_height(clean(cell(attack,8,2,col,row,3)),height)
            poses = [grounded(idle.rotate(angle,Image.Resampling.BICUBIC,expand=True),(158,104),104+dy,dx)
                     for angle,dx,dy in [(0,0,0),(-2,0,-1),(4,2,-2),(-4,-2,0),(-8,-3,1)]]
            poses.extend(grounded(contact,(158,104),103,dx) for dx in (4,1))
            frames_resource(ROOT/"Assets/enemies/deep",f"{row+3}_{col}",poses,clips,(158,104))


def add_gait(group, col, source, source_col, first_row=0, rows=3):
    folder = ROOT/"Assets/enemies/deep"
    name = f"{group}_{col}"
    atlas = Image.open(folder/(name+".png")).convert("RGBA")
    size = (158,104)
    width = atlas.width // size[0]
    base = [atlas.crop((i%width*158,i//width*104,(i%width+1)*158,(i//width+1)*104)) for i in range(7)]
    height = clean(base[0]).height
    columns = 7 if rows == 3 else 8
    for row in range(first_row,first_row+(3 if rows == 3 else 2)):
        pose = clean(cell(source,columns,rows,source_col,row,3))
        pose = at_height(pose,height)
        base.append(grounded(pose,size,104))
    new_response = 9 if rows == 3 else 4
    clips = {"idle":([0,1,0],5,True),"walk":([7,0,8,1],9,True),"run":([7,2,8,3],14,True),
             "attack":([1,4,5,6,0],13,False),"defend":([4,1],6,False),"jump":([2,5,6],8,False),
             "hurt":([new_response,4,0],11,False),"death":([new_response,0],7,False)}
    frames_resource(folder,name,base,clips,size)


def epilogue(source):
    for row, hero in enumerate(("kael","knight")):
        for col in range(2):
            image=cell(source,2,2,col,row,3)
            image.thumbnail((960,640),RESAMPLE)
            save(image,WORLD/"cocytus"/f"ending_{hero}_{col}.png")


def lucifer_phase(source):
    poses = [clean(cell(source,4,1,i,0,3)) for i in range(4)]
    factor = min(211/max(im.height for im in poses),470/max(im.width for im in poses))
    size = (470,220)
    frames = [grounded(at_height(im,round(im.height*factor)),size,220) for im in poses]
    clips = {"intro":([0,1,0],5,False),"phase":([0,1,2,2],9,False),"fury":([2,3,3,3],9,False)}
    frames_resource(ROOT/"Assets/boses/lucifer","awakening",frames,clips,size)
    front = poses[0]
    portrait = front.crop((front.width*.28,0,front.width*.72,front.height*.38))
    portrait.thumbnail((128,128),RESAMPLE)
    save(grounded(portrait,(128,128),128),ROOT/"Assets/ui/portraits/lucifer.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("land","props","effects","enemies","enemy-action","styx-gait","dis-gait","violence-gait","final-gait","ending","lucifer-phase",*BOSSES):
        parser.add_argument("--"+name,type=Path)
    parser.add_argument("--terrain",action="store_true")
    args = parser.parse_args()
    if args.land and args.props:
        landscape(Image.open(args.land),Image.open(args.props))
    if args.terrain:
        terrain()
    if args.effects:
        effects(Image.open(args.effects))
    if args.enemies and args.enemy_action:
        monsters(Image.open(args.enemies),Image.open(args.enemy_action))
    if args.ending:
        epilogue(Image.open(args.ending))
    if args.lucifer_phase:
        lucifer_phase(Image.open(args.lucifer_phase))
    art = [Image.open(path) if path else None for path in (args.styx_gait,args.dis_gait,args.violence_gait)]
    for group, source in enumerate(art):
        if source:
            for col in range(7 if group != 2 else 8):
                if group == 2 and col == 6:
                    if art[1]:
                        add_gait(group,col,art[1],6)
                else:
                    add_gait(group,col,source,min(col,6))
    if args.final_gait:
        final = Image.open(args.final_gait)
        for row in range(2):
            for col in range(8):
                add_gait(row+3,col,final,col,row*2,4)
    for name in BOSSES:
        if file := getattr(args,name):
            actor_atlas(Image.open(file),name)


if __name__ == "__main__":
    main()

