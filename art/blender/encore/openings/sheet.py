"""Contact sheet of rendered frames: python sheet.py <folder of one film> out.jpg [columns] [width of a picture] [from] [to]"""
import os
import sys

from PIL import Image, ImageDraw


def main():
    src, out = sys.argv[1:3]
    cols, w, a, b = (int(v) for v in (sys.argv[3:] + ["6", "426", "0", "99999"][len(sys.argv) - 3:]))
    fs = sorted(f for f in os.listdir(src) if f[0] != "_" and f.endswith(".png") and a <= int(f[:4]) < b)
    assert fs, "no pictures in " + src
    h = round(w * 9 / 16)
    im = Image.new("RGB", (cols * w, -(-len(fs) // cols) * h))
    d = ImageDraw.Draw(im)
    for i, f in enumerate(fs):
        x, y = i % cols * w, i // cols * h
        im.paste(Image.open(os.path.join(src, f)).convert("RGB").resize((w, h), Image.LANCZOS), (x, y))
        d.text((x + 6, y + 4), f[:4], fill=(255, 255, 255), stroke_width=2, stroke_fill=(0, 0, 0))
    im.save(out, quality=86)
    print(out, len(fs), "pictures", im.size)


main()
