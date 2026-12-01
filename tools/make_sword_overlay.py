from PIL import Image
import os
im = Image.open(r'Assets\BOSS\caballero_frames.png').convert('RGBA')
c = im.crop((0, 12 * 180, 220, 13 * 180))
p = c.crop(c.getbbox())
q = p.crop((int(p.width * 0.66), int(p.height * 0.34), int(p.width * 1.0), int(p.height * 0.90)))
out = Image.new('RGBA', (q.width + 12, q.height + 12), (0, 0, 0, 0))
out.alpha_composite(q, (6, 6))
out.save(r'Assets\BOSS\caballero_sword.png')
print(out.size)
