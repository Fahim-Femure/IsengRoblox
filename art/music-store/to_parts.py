"""Writes the building of the Music Store (D73) for the game: src/server/lib/MusicStoreParts.luau, which lib/StoreCase builds.

    python art/music-store/to_parts.py          from anywhere; no Blender needed

The model is in store.py, with the drawing tools in shells.py, both by the design session (Figma, page "Music Store baru").
If `hall.z1` in config/store changes, change D in store.py: it is hall.z1 less 16. tests/StoreCase checks that they agree.

Lines are those of shared/cases/Art: shape, colour, size, place, and three quarters of a quaternion. A field ends in
"Solid" if its parts stand in the way.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import store

OUT = os.path.join(HERE, "..", "..", "src", "server", "lib", "MusicStoreParts.luau")
SHAPE = {"Block": "B", "Cylinder": "C", "WedgePart": "W", "Ball": "S"}
MATERIAL = {"SmoothPlastic": "s", "Neon": "n", "Fabric": "f"}
GROUPS = ("Walls", "Inside", "Roof", "Front", "Lid", "Guitar", "Glow")


def num(v, digits=3):
    s = f"{v:.{digits}f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def quaternion(m):
    """Of three rows; w is never below zero."""
    (a, b, c), (d, e, f), (g, h, i) = m[:3], m[3:6], m[6:9]
    t = a + e + i
    if t > 0:
        s = math.sqrt(t + 1) * 2
        q = ((h - f) / s, (c - g) / s, (d - b) / s, s / 4)
    elif a > e and a > i:
        s = math.sqrt(1 + a - e - i) * 2
        q = (s / 4, (b + d) / s, (c + g) / s, (h - f) / s)
    elif e > i:
        s = math.sqrt(1 + e - a - i) * 2
        q = ((b + d) / s, s / 4, (f + h) / s, (c - g) / s)
    else:
        s = math.sqrt(1 + i - a - e) * 2
        q = ((c + g) / s, (f + h) / s, s / 4, (d - b) / s)
    return q if q[3] >= 0 else tuple(-v for v in q)


def lamps(s):
    """Round the guitar and before it, as pack.py of the design session chose them."""
    f, high = s.halo["plush"], s.halo["H"]
    out = []
    for x, y, z in s.lamps:
        v = sum((y - f.o[1], z - f.o[2])[i] * f.v[i + 1] for i in (0, 1))
        if 3.4 < v < high - 3.4 and 4 < x < 52:
            out.append((-x, y, z, 1))
    for u in (13, 28, 43):
        x, y, z = f.at(u, high / 2 + (u - 28) * .1 + 1, 9)
        out.append((-x, y, z, 2))
    return out


def halo(s):
    """The outline of the guitar on the plush behind it, as shares of a sheet: the light round it is drawn along this line."""
    f, q, line = s.halo["frame"], s.halo["plush"], s.halo["line"]
    half = (27.2, 11.6)
    while len(line) > 90:  # a Path2D takes a hundred points
        line = line[::2]
    points = []
    for x, y in line:
        d = [a - b for a, b in zip(f.at(x, y, 0), q.o)]
        u = sum(a * b for a, b in zip(d, q.u)) - 28
        v = sum(a * b for a, b in zip(d, q.v)) - s.halo["H"] / 2
        points += [num((u + half[0]) / (2 * half[0]), 4), num((half[1] - v) / (2 * half[1]), 4)]
    x, y, z = q.at(28, s.halo["H"] / 2, .7)
    return dict(at=(-x, y, z), u=q.U, v=q.V, n=q.N, wide=2 * half[0], high=2 * half[1], line=" ".join(points))


def main():
    s = store.build()
    palette, fields = [], {}
    for p in s.parts:
        code = MATERIAL[p["material"]] + p["color"].lstrip("#").upper() + "%02d" % round((p.get("clear") or 0) * 100)
        if code not in palette:
            palette.append(code)
        name = p["group"] + ("Solid" if p["solid"] else "")
        assert p["group"] in GROUPS, p["group"]
        x, y, z = p["at"][:3]
        numbers = [str(palette.index(code) + 1)] + [num(v) for v in p["size"]] + [num(v) for v in (x, y, z)]
        numbers += [num(v, 5) for v in quaternion(p["at"][3:])[:3]]
        fields.setdefault(name, []).append(SHAPE[p["shape"]] + " ".join(numbers))
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write("--!strict\n-- Made by art/music-store/to_parts.py. Do not edit by hand; server/lib/StoreCase reads it.\nreturn {\n")
        f.write("\tsize = { %d, %d, %d },\n" % (store.W, store.D, store.T))
        f.write('\tpalette = "%s",\n' % " ".join(palette))
        for name in sorted(fields):
            f.write("\t%s = [[%s]],\n" % (name, "\n".join(fields[name])))
        f.write("\t-- Middle; the way it is read (u) and out of the wall (n); height of a capital, room across, colour.\n\ttexts = {\n")
        for t in s.texts:
            f.write('\t\t{ text = "%s", at = { %s }, u = { %s }, n = { %s }, high = %s, wide = %s, color = "%s" },\n' % (
                t["text"], ", ".join(num(v) for v in t["at"]), ", ".join(num(v) for v in t["U"]), ", ".join(num(v) for v in t["N"]),
                num(t["high"]), num(t["wide"]), t["color"]))
        f.write("\t},\n\t-- Where it shines: a place, and 1 round the guitar or 2 in front of it.\n\tlamps = {\n")
        for lamp in lamps(s):
            f.write("\t\t{ %s },\n" % ", ".join(num(v) for v in lamp))
        h = halo(s)
        f.write("\t},\n\t-- The sheet the light round the guitar is drawn on, and the line it follows.\n\thalo = {\n")
        for key in ("at", "u", "v", "n"):
            f.write("\t\t%s = { %s },\n" % (key, ", ".join(num(q) for q in h[key])))
        f.write('\t\twide = %s,\n\t\thigh = %s,\n\t\tline = "%s",\n\t},\n}\n' % (num(h["wide"]), num(h["high"]), h["line"]))
    print(len(s.parts), "parts,", len(palette), "colours,", len(s.texts), "texts,", len(lamps(s)), "lamps")


main()
