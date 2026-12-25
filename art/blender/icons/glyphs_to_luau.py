"""Turns the one-colour symbols (glyphs.json: outlines on a 48 x 48 grid, holes by the even-odd rule) into shapes without
dents, which is all client/ui/Icons can fill:

    python art/blender/icons/glyphs_to_luau.py src/shared/ui/IconGlyphs.luau

Design: Figma, page "Ikon Game", section 2.
"""
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
GROW = .16  # so that no gap shows between two pieces


def area(P):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(P, P[1:] + P[:1])) / 2


def cross(a, b, c):
    return (b[0] - a[0]) * (c[1] - b[1]) - (b[1] - a[1]) * (c[0] - b[0])


def inside(P, x, y):
    hit = False
    for (x0, y0), (x1, y1) in zip(P, P[1:] + P[:1]):
        if (y0 > y) != (y1 > y) and x < (x1 - x0) * (y - y0) / (y1 - y0) + x0:
            hit = not hit
    return hit


def clean(P):
    """Without double points and points on a straight line; counter-clockwise in the sense of `area` > 0."""
    if area(P) < 0:
        P = P[::-1]
    while True:
        for i in range(len(P)):
            a, b, c = P[i - 1], P[i], P[(i + 1) % len(P)]
            if math.dist(a, b) < .05 or abs(cross(a, b, c)) < .02 * math.dist(a, c):
                P = P[:i] + P[i + 1:]
                break
        else:
            return P


def triangles(P):
    I, out = list(range(len(P))), []
    while len(I) > 3:
        for k in range(len(I)):
            i, j, l = I[k - 1], I[k], I[(k + 1) % len(I)]
            a, b, c = P[i], P[j], P[l]
            if cross(a, b, c) <= 1e-9:
                continue
            if any(m not in (i, j, l) and all(cross(u, v, P[m]) >= -1e-9 for u, v in ((a, b), (b, c), (c, a))) for m in I):
                continue
            out.append([i, j, l])
            I.pop(k)
            break
        else:
            raise SystemExit("no ear left")
    return out + [I]


def convex(P):
    """Triangles, joined as long as the result has no dent."""
    parts = triangles(P)
    joined = True
    while joined:
        joined = False
        for x in range(len(parts)):
            for y in range(x + 1, len(parts)):
                A, B = parts[x], parts[y]
                for i in range(len(A)):
                    a, b = A[i], A[(i + 1) % len(A)]
                    if b in B and B[(B.index(b) + 1) % len(B)] == a:
                        j = B.index(b)
                        new = A[i + 1:] + A[:i + 1] + [B[(j + 2 + k) % len(B)] for k in range(len(B) - 2)]
                        Q = [P[q] for q in new]
                        if all(cross(Q[k - 2], Q[k - 1], Q[k]) >= -1e-6 for k in range(len(Q))):
                            parts[x] = new
                            parts.pop(y)
                            joined = True
                            break
                if joined:
                    break
            if joined:
                break
    return [[P[i] for i in part] for part in parts]


def grown(P, by):
    """Every edge moved outwards."""
    lines = []
    for a, b in zip(P, P[1:] + P[:1]):
        d = math.dist(a, b)
        nx, ny = (b[1] - a[1]) / d, -(b[0] - a[0]) / d
        lines.append(((a[0] + nx * by, a[1] + ny * by), (b[0] - a[0], b[1] - a[1])))
    out = []
    for (p, d), (q, e) in zip(lines[-1:] + lines[:-1], lines):
        det = d[0] * e[1] - d[1] * e[0]
        if abs(det) < 1e-9:
            out.append(q)
            continue
        t = ((q[0] - p[0]) * e[1] - (q[1] - p[1]) * e[0]) / det
        x = (p[0] + d[0] * t, p[1] + d[1] * t)
        # The tip of a sharp corner would run away.
        out.append(x if math.dist(x, q) < 4 * by else q)
    return out


def main(path):
    glyphs = json.load(open(os.path.join(HERE, "glyphs.json")))
    lines = []
    for name, paths in glyphs.items():
        lines.append(f"\t{name} = {{")
        for one in paths:
            contours = []
            for sub in re.findall(r"M([^MZ]*)Z", one):
                numbers = [float(v) for v in re.findall(r"-?\d+\.?\d*", sub)]
                contours.append(clean(list(zip(numbers[::2], numbers[1::2]))))
            for depth in range(4):
                for c in contours:
                    x, y = c[0][0] * .999 + c[1][0] * .001, c[0][1] * .999 + c[1][1] * .001
                    if sum(inside(o, x, y) for o in contours if o is not c) != depth:
                        continue
                    for piece in convex(c):
                        points = ", ".join(f"{v:.2f}".rstrip("0").rstrip(".") for p in grown(clean(piece), GROW) for v in p)
                        lines.append(f'\t\t{{ {"true" if depth % 2 == 0 else "false"}, {{ {points} }} }},')
        lines.append("\t},")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("--!strict\n-- Made by art/blender/icons/glyphs_to_luau.py. Do not edit by hand; IconArt reads it. The symbols of Figma, page\n"
                "-- \"Ikon Game\": for each piece whether it is drawn (or a hole), and its outline without dents.\n"
                "export type Piece = { any }\n\nlocal glyphs: { [string]: { Piece } } = {\n" + "\n".join(lines) + "\n}\n\nreturn glyphs\n")
    print(len(glyphs), "symbols,", sum(l.startswith("\t\t") for l in lines), "pieces")


main(sys.argv[1])
