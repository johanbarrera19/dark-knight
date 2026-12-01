"""Create a clean, padded sword-wave crescent for the boss effects."""
from PIL import Image, ImageDraw, ImageFilter
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "Assets", "BOSS", "carmesi_slash_fx.png")
W = H = 256
img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(img)

# Outer glow / blade body
d.arc([36, 26, 220, 230], start=196, end=344, fill=(120, 0, 0, 210), width=22)
d.arc([44, 34, 212, 222], start=200, end=340, fill=(220, 32, 24, 245), width=14)
d.arc([52, 42, 204, 214], start=206, end=334, fill=(255, 96, 72, 220), width=6)

# Soft glow layer
glow = img.filter(ImageFilter.GaussianBlur(7))
out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
out.alpha_composite(glow)
out.alpha_composite(img)
out.save(OUT)
print(OUT, out.size)
