from PIL import Image, ImageDraw, ImageFont
import cv2
import numpy as np
from pathlib import Path

menu = Path('Assets/Menu')
source = np.array(Image.open(menu/'nuevo_menu.png').convert('RGB'))
height,width = source.shape[:2]
# Synthesize the concealed region from adjacent castle masonry and mist.
ys,xs = np.mgrid[:height,:width]
u,v = xs*550/width,ys*310/height
left = np.interp(v,[118,144,187,218,248],[352,355,364,365,366])
right = np.interp(v,[118,144,187,218,248],[515,511,505,505,503])
edge = np.minimum.reduce([u-left,right-u,v-118,248-v])
opacity = np.clip(edge/5,0,1)[:,:,None]
sample_x = np.clip((353-(u-left)*.79)*width/550,0,width-1).astype(np.float32)
sample_y = np.clip((v-4)*height/310,0,height-1).astype(np.float32)
stone = cv2.remap(source,sample_x,sample_y,cv2.INTER_LINEAR)
stone = stone*.56 + np.array([12,7,13])
Image.fromarray(np.round(source*(1-opacity)+stone*opacity).astype('uint8')).save(menu/'menu_clean.png')

font = ImageFont.truetype('C:/Windows/Fonts/georgiab.ttf',44)
for key,title in [('play','JUGAR'),('continue','CONTINUAR'),('options','OPCIONES'),('quit','SALIR')]:
    im=Image.new('RGBA',(588,112))
    d=ImageDraw.Draw(im)
    rim=[(16,56),(48,12),(540,12),(572,56),(540,100),(48,100)]
    d.polygon(rim,fill='#20141b',outline='#55404c',width=7)
    inset=[(24,56),(53,20),(535,20),(564,56),(535,92),(53,92)]
    d.polygon(inset,fill='#291b24',outline='#936e52',width=3)
    for x in (39,549):
        d.polygon([(x-12,56),(x,44),(x+12,56),(x,68)],fill='#45313c',outline='#ba9370',width=2)
        d.point((x,56),fill='#dfb88d')
    d.line([(54,25),(534,25)],fill='#5b3d40',width=2)
    d.text((294,56),title,font=font,fill='#e4c6a4',anchor='mm',stroke_width=1,stroke_fill='#150e13')
    im.save(menu/'buttons'/f'rebuilt_{key}.png')

hero = Path('Assets/kael')
idle = Image.open(hero/'idle/idle_00.png').convert('RGBA')
w,h = idle.size
# Lift the original blade as a rigid piece, retaining its shape and palette.
blade_mask=Image.new('L',idle.size)
ImageDraw.Draw(blade_mask).polygon([(118,121),(123,122),(108,143),(86,164),(87,157),(101,138)],fill=255)
blade=Image.new('RGBA',idle.size)
blade.paste(idle,mask=blade_mask)
blade=blade.rotate(180,resample=Image.Resampling.NEAREST,center=(123,118))
body=np.array(idle)
old_weapon=Image.new('L',idle.size)
ImageDraw.Draw(old_weapon).polygon([(116,111),(132,111),(133,120),(121,129),(109,145),(85,165),(84,154),(104,131)],fill=255)
body[np.array(old_weapon)>0,3]=0
# Mask the old front sleeve and hand. Preserve the shoulder, legs and coat.
cut=Image.new('L',idle.size)
ImageDraw.Draw(cut).polygon([(117,84),(128,84),(134,116),(129,124),(112,122),(112,99)],fill=255)
body[np.array(cut)>0,3]=0
base=Image.fromarray(body)
atlas=Image.new('RGBA',(w*6,h*4))
for i in range(20):
    if i<6:
        lift=(i+1)/6; recoil=0
    elif i<12:
        lift=1; recoil=[1,.74,.48,.25,.12,0][i-6]
    elif i<18:
        lift=1-(i-11)/7; recoil=.08
    else:
        lift=1; recoil=[.17,.31][i-18]
    lift=lift*lift*(3-2*lift)
    hand=(round(123+24*lift-4*recoil),round(118-24*lift-2*recoil))
    elbow=(round(120+6*lift-2*recoil),round(99+4*lift))
    shoulder=(128,76)
    art=base.copy()
    draw=ImageDraw.Draw(art)
    # The rear forearm folds under the hilt; the lead arm carries the blade.
    if lift>.47:
        draw.line([(162,84),(167,104),(hand[0]+5,hand[1]+5)],fill='#201c31',width=7,joint='curve')
        draw.line([(162,87),(165,103),(hand[0]+5,hand[1]+4)],fill='#423751',width=3,joint='curve')
    draw.line([shoulder,elbow,hand],fill='#171525',width=11,joint='curve')
    draw.line([shoulder,elbow,hand],fill='#363352',width=7,joint='curve')
    draw.line([(shoulder[0]-3,shoulder[1]+2),(elbow[0]-3,elbow[1]),(hand[0]-2,hand[1]-2)],fill='#746983',width=2,joint='curve')
    draw.line([(hand[0]-4,hand[1]-2),(hand[0]+3,hand[1]+2)],fill='#ab8559',width=3)
    tilt=round(180*(1-lift)-19*lift+10*recoil)
    if 12 <= i < 18:
        tilt -= 4
    elif i == 11:
        tilt += 3
    steel=blade.rotate(tilt,resample=Image.Resampling.NEAREST,center=(123,118))
    art.alpha_composite(steel,(hand[0]-123,hand[1]-118))
    draw=ImageDraw.Draw(art)
    draw.ellipse((hand[0]-3,hand[1]-4,hand[0]+3,hand[1]+3),fill='#bf956e',outline='#684857')
    draw.point((hand[0],hand[1]-2),fill='#ebc49b')
    atlas.paste(art,((i%6)*w,(i//6)*h))
atlas.save(hero/'defense.png')

fx=Image.new('RGBA',(8*56,56))
for i in range(8):
    cell=Image.new('RGBA',(56,56))
    d=ImageDraw.Draw(cell)
    t=i/7
    for j in range(9):
        angle=(j*2.4+.3)
        ray=np.array([np.cos(angle),np.sin(angle)])
        inner=np.array([28,28])+ray*(2+15*t)
        outer=inner+ray*(12-j%4)*(1-.75*t)
        d.line([tuple(inner),tuple(outer)], fill=(255,190+5*j,134+9*j,round(245*(1-t)**.7)),width=2 if i<3 else 1)
    fx.paste(cell,(56*i,0))
fx.save(hero/'defense_sparks.png')
