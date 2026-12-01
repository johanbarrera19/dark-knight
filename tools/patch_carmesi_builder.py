import pathlib

p = pathlib.Path("tools/build_carmesi.py")
s = p.read_text(encoding="utf-8")
s = s.replace("                dest_x = int(round(CENTER_X - (ccx0 + patch.shape[1] * 0.5)))",
              "                dest_x = int(round(CENTER_X - (cx0 + cx1) * 0.5))")
s = s.replace("    contact(sheet)\n", "    contact(sheet, mapping)\n")
s = s.replace("def contact(sheet):", "def contact(sheet, mapping):")
s = s.replace("            if (key, idx) not in mapping_global:\n                continue\n            fr = sheet.crop(mapping_global[(key, idx)])",
              "            if (key, idx) not in mapping:\n                continue\n            fr = sheet.crop(mapping[(key, idx)])")
s = s.replace("mapping_global = {}\nif __name__ == \"__main__\":\n    # main() fills mapping_global via a small wrapper\n    pass",
              "if __name__ == \"__main__\":\n    main()")
p.write_text(s, encoding="utf-8")
print("patched")
