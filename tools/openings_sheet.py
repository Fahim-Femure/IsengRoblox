"""Puts the pictures of tools/openings.py under the same frames of the film, if they are there:

    python tools/openings_sheet.py <folder> <out.jpg> [folder of film frames] name [name ..]
"""
import glob
import os
import sys

from PIL import Image, ImageDraw

folder, out, films, *names = sys.argv[1:]
W, H = 480, 270
rows = []
for name in names:
    pics = sorted(glob.glob(os.path.join(folder, f"{name}_[0-9][0-9][0-9].png")))
    rows.append((name, pics))
n = max(len(p) for _, p in rows)
half = (n + 1) // 2 if len(rows) == 1 else n
lines = 2 if len(rows) == 1 else 1
sheet = Image.new("RGB", (half * W, len(rows) * lines * (2 * H + 18)), (24, 24, 30))
draw = ImageDraw.Draw(sheet)
for r, (name, pics) in enumerate(rows):
    for k, path in enumerate(pics):
        frame = int(path[-7:-4])
        x, y = (k % half) * W, (r * lines + k // half) * (2 * H + 18)
        draw.text((x + 4, y + 3), f"{name} {frame}", fill=(255, 255, 255))
        found = glob.glob(os.path.join(films, name, f"*{frame:04d}.png")) + glob.glob(os.path.join(films, f"*{name}*", f"*{frame:04d}.png"))
        if found:
            sheet.paste(Image.open(found[0]).convert("RGB").resize((W, H), Image.LANCZOS), (x, y + 18))
        sheet.paste(Image.open(path).convert("RGB").resize((W, H), Image.LANCZOS), (x, y + 18 + H))
sheet.save(out, quality=88)
print(out, sheet.size)
