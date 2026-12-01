import pathlib

p = pathlib.Path("tools/build_carmesi5.py")
s = p.read_text(encoding="utf-8")
s = s.replace('[("S", SRC_JUMP, i) for i in [0, 2, 3, 4, 5]]',
              '[("S", SRC_JUMP, i) for i in [0, 3, 4, 5]]')
p.write_text(s, encoding="utf-8")

p = pathlib.Path("Scenes/Levels/Level3.tscn")
s = p.read_text(encoding="utf-8")
s = s.replace("position = Vector2(3912, 624)", "position = Vector2(3840, 624)")
p.write_text(s, encoding="utf-8")
print("patched")
