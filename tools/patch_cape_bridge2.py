import pathlib

p = pathlib.Path("tools/build_boss_final2.py")
s = p.read_text(encoding="utf-8")
s = s.replace('''            d = ImageDraw.Draw(out)
            for i in range(len(kept)):''', '''            out_img = Image.fromarray(out, "RGBA")
            d = ImageDraw.Draw(out_img)
            for i in range(len(kept)):''')
s = s.replace('''                    d.line([p1, p2], fill=(24, 0, 0, 255), width=6)
            bb = np.where(out[:, :, 3] > 4)''', '''                    d.line([p1, p2], fill=(24, 0, 0, 255), width=6)
            out = np.array(out_img)
            bb = np.where(out[:, :, 3] > 4)''')
p.write_text(s, encoding="utf-8")
print("patched")
