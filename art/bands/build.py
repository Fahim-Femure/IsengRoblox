"""Makes the special bands of D75 out of plain Roblox parts.

    python art/bands/build.py                           writes src/shared/ui/bands/<band>.luau
    python art/bands/build.py --picture out [band ...]  out/<band>.json (everybody in a row) and out/<band>_gear.json (what
                                                        they sell, and how it stands in front of a plot), for look_bands.py

One file here for each band; kit.py has the shapes, people.py the bodies, stands.py the base of the displays.
shared/ui/BandArt builds the models in the game.
"""
import importlib
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import kit

BANDS = ("clinker_loom", "indigo_parlor", "aphelion_desk", "bitrate_beacon", "penthouse_curfew", "static_porch")
MOST = 160  # parts in one figure: each of them is moved in every frame
MOST_GEAR, MOST_DISPLAY = 110, 170
GAME = os.path.join(HERE, "..", "..", "src", "shared", "ui", "bands")
HEAD = "--!strict\n-- Made by art/bands/build.py. Do not edit by hand; shared/ui/BandArt reads it.\nreturn {\n"


def thing(name, make):
    with kit.Model(name) as m:
        make()
    return m


def report(band, m, most):
    low, high = m.box()
    print("%-17s %-34s %4d parts   u %.2f..%.2f  y %.2f..%.2f  f %.2f..%.2f" % (band, m.name, len(m.parts), low[0], high[0], low[1], high[1], low[2], high[2]))
    assert len(m.parts) <= most, f"{m.name}: {len(m.parts)} parts, {most} at most"
    return low, high


def checked(band, name):
    """All models of a band: the figures, what they sell, and its display."""
    members = []
    for make in band.MEMBERS:
        m = make()
        low, high = report(name, m, MOST)
        assert all(p.limb for p in m.parts), m.name + ": something belongs to no limb"
        assert low[1] > -0.05, m.name + " stands in the ground"
        m.top = high[1]
        members.append(m)
    gear = thing(*band.ITEM)
    low, high = report(name, gear, MOST_GEAR)
    assert abs(low[1]) < 0.06, gear.name + " does not stand on the ground"
    display = thing("display", band.display)
    low, high = report(name, display, MOST_DISPLAY)
    assert high[1] < 4.95 and low[1] > -0.02, "the display is too high"
    return members, gear, display


def picture(out, name, members, gear, display):
    parts, step = [], 3.9
    for i, m in enumerate(members):  # from the left as seen from the front
        parts += kit.for_picture(m, (-(i - (len(members) - 1) / 2) * step, 0, 0))
    json.dump({"parts": parts}, open(os.path.join(out, name + ".json"), "w"))
    parts = kit.for_picture(gear, (2.6, 0, 0), yaw=-16) + kit.for_picture(display, (-2.6, 0, 0), yaw=14)
    json.dump({"parts": parts}, open(os.path.join(out, name + "_gear.json"), "w"))


def write(name, members, gear, display):
    palette, fields = [], []
    for m in members:
        fields.append((m.name, ["@rig " + m.rig, "@top " + kit.num(m.top)] + kit.text(m, palette)))
    fields.append(("gear", kit.text(gear, palette)))
    fields.append(("display", kit.text(display, palette)))
    with open(os.path.join(GAME, name + ".luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write(HEAD + '\tpalette = "' + " ".join(palette) + '",\n')
        for key, lines in fields:
            f.write("\t%s = [[%s]],\n" % (key, "\n".join(lines)))
        f.write("}\n")


def main():
    args = sys.argv[1:]
    out = None
    if args and args[0] == "--picture":
        out, args = args[1], args[2:]
        os.makedirs(out, exist_ok=True)
    else:
        os.makedirs(GAME, exist_ok=True)
    for name in args or BANDS:
        made = checked(importlib.import_module(name), name)
        if out:
            picture(out, name, *made)
        else:
            write(name, *made)


if __name__ == "__main__":
    main()
