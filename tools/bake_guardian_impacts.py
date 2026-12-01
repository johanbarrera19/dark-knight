"""Render twelve frames of each guardian's impact as a transparent energy field."""
from pathlib import Path
import numpy as np
from PIL import Image

root = Path(__file__).resolve().parents[1] / "Assets/boses"
y,x = np.mgrid[-1:1:128j,-1:1:128j]
angle = np.arctan2(y,x)
for boss, hue in [('acheron',[113,79,209]),('minos',[205,35,66]),('cerbero',[252,81,22]),('pluton',[244,173,48])]:
    atlas = Image.new('RGBA',(12*128,128))
    for frame in range(12):
        t = (frame+.4)/12
        r = np.hypot(x,y)
        noise = np.sin(x*23+y*17-t*11)*np.sin(y*31-x*11+t*8)
        if boss == 'acheron':
            d = r - (.24+.47*t+.15*np.sin(angle*2+t*7))
            detail = (.52+.48*np.cos(angle-4*t))**2
        elif boss == 'minos':
            d = np.hypot(x, y*1.6+.18*np.sin(7*x-8*t))-(.23+.50*t)
            detail = .22+.78*np.cos(angle*12-7*t)**4
        elif boss == 'cerbero':
            d = np.hypot(x*(1.15+.22*np.sin(y*14+t*6)),y+.2*t)-(.12+.48*t+.13*np.cos(angle*5+t*7))
            detail = .65+.35*np.sin(5*angle-8*t)
        else:
            d = np.hypot(x,y*2)-(.12+.73*t+.025*np.cos(8*angle))
            detail = .45+.55*np.cos(7*angle)**2
        core = np.exp(-abs(d+.021*noise)*39)*detail
        haze = np.exp(-abs(d+.05*noise)*11)*(.3+.18*noise)
        alpha = np.clip((core+haze)*np.sin(np.pi*t)**.8,0,1)*np.clip((.97-r)*22,0,1)
        rgb = np.array(hue)+(255-np.array(hue))*np.clip(core,0,1)[:,:,None]**2
        atlas.paste(Image.fromarray(np.dstack([rgb,255*alpha]).astype('uint8')),(128*frame,0))
    atlas.save(root/boss/'impact.png')

# Looping travel frames keep the projectile core at its collision origin.
for boss, hues in [('acheron',[(139,104,216)]),('minos',[(219,41,77)]),
                   ('cerbero',[(255,102,35),(115,202,46),(134,65,212)]),
                   ('pluton',[(245,182,63)])]:
    atlas = Image.new('RGBA',(12*128,128*len(hues)))
    for row,hue in enumerate(hues):
        for i in range(12):
            phase = i*np.pi/6
            stream = y+.11*np.sin(8*x+phase)*(1-x)
            if boss == 'minos':
                field = np.abs(np.hypot(np.sin(x*10-phase),stream*4)-.76)
            elif boss == 'pluton':
                field = np.abs(np.abs(x)*.7+np.abs(stream)*1.7-.48)
            else:
                bend = .18*np.sin(7*x+phase)*np.exp(-2*(x+.45)**2)
                field = np.minimum(abs(stream-bend),abs(stream+bend))+.16*abs(x-.04)
            streak = np.exp(-field*14)*np.exp(-1.4*x*x)
            hot = np.exp(-9*((x-.15)**2+2*stream**2))
            grain = .55+.45*np.sin(19*x+9*y+phase)**2
            alpha = np.clip((streak*grain+hot)*np.clip((.97-np.hypot(x,y))*13,0,1),0,1)
            rgb = np.array(hue)+(255-np.array(hue))*hot[:,:,None]**1.6
            atlas.paste(Image.fromarray(np.dstack([rgb,255*alpha]).astype('uint8')),(i*128,row*128))
    atlas.save(root/boss/'projectile.png')

# Combine the circle's engraved spell artwork with a growing energy corona.
sigils = Image.open(root.parent/'fx'/'infernal_invocations.png').convert('RGBA')
for row,boss in enumerate(('acheron','minos','cerbero','pluton')):
    impacts = Image.open(root/boss/'impact.png')
    atlas = Image.new('RGBA',(12*128,256))
    for i in range(12):
        t = i/11
        key = min(3, int(t*4))
        glyph = sigils.crop((key*128,row*128,(key+1)*128,(row+1)*128))
        size = round(60+45*t)
        glyph = glyph.resize((size,size),Image.Resampling.LANCZOS)
        frame = impacts.crop((i*128,0,i*128+128,128)).copy()
        frame.alpha_composite(glyph,((128-size)//2,(128-size)//2))
        atlas.paste(frame,(i*128,0))
        # Taper the blade at the moving tip and rake thinner filaments behind it.
        theta = np.arctan2(y,x)
        sweep = np.mod(theta+2.55-4.7*t+np.pi,2*np.pi)-np.pi
        r = np.hypot(x*.93,y)
        taper = np.exp(-((sweep+.57)/.75)**2)*np.clip(-sweep*14,0,1)
        d = r-(.57+.12*np.sin(theta+row)+.14*t)
        blade = np.exp(-abs(d)*65)*taper
        plume = np.exp(-abs(d+.05+.025*np.sin(23*theta-9*t))*19)*taper
        spark = np.exp(-abs(d+.15)*43)*np.maximum(0,np.cos(theta*33+row*5))**7*taper
        a = np.clip(blade+plume*.53+spark*.7,0,1)*np.sin(np.pi*(i+.5)/12)**.5
        hue=np.array([(129,85,217),(217,54,77),(249,88,28),(243,181,75)][row])
        rgb=hue+(255-hue)*np.clip(blade+spark,0,1)[:,:,None]
        atlas.paste(Image.fromarray(np.dstack([rgb,255*a]).astype('uint8')),(i*128,128))
    atlas.save(root/boss/'combat.png')

# Interlocking links taper into the crimson hook as the chain reaches full extension.
links = Image.new('RGBA',(256,12*48))
yy,xx = np.mgrid[0:48,0:256]
for i in range(12):
    t=i/11
    curve=25+5*np.sin(xx/38-5*t)*np.sin(np.pi*xx/256)
    lateral=yy-curve
    link=np.floor(xx/14).astype(int)
    local=xx%14-7
    height=np.where(link%2==0,4.6,2.3)
    shell=np.abs(np.hypot(local/7,lateral/height)-.83)
    steel=np.exp(-(shell*4.5)**2)
    reflection=np.clip(.68-.12*lateral+.28*np.sin(xx*.19-t*4),0,1)
    flame=np.exp(-np.abs(lateral)*.32)*(.55+.45*np.sin(xx*.21-i*.8)**2)
    hue=np.stack([112+136*reflection,49+155*reflection,62+145*reflection],axis=2)
    rgb=np.where((steel>.21)[:,:,None],hue,np.array([195,28,55]))
    alpha=np.clip(steel+.35*flame,0,1)*np.clip(np.minimum(xx+1,256-xx)/5,0,1)
    links.paste(Image.fromarray(np.dstack([rgb,alpha*255]).astype('uint8')),(0,48*i))
links.save(root/'minos'/'chains.png')
