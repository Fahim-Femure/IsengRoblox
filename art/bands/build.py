"""Makes the special bands out of plain Roblox parts (D75, D76).

    python art/bands/build.py                           writes src/shared/ui/bands/<band>.luau
    python art/bands/build.py --picture out [band ...]  out/<band>.json (everybody in a row) and out/<band>_gear.json (what
                                                        they sell, and how it stands in front of a plot), for look_bands.py

One file here for each band; kit.py has the shapes, people.py the bodies, pieces.py what several of them wear, stands.py the
base of the displays. shared/ui/BandArt builds the models in the game.
"""
import importlib
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import kit

BANDS = {
    "clinker_loom": "epic", "indigo_parlor": "epic", "aphelion_desk": "epic", "bitrate_beacon": "epic",
    "penthouse_curfew": "epic", "static_porch": "epic",
    "copper_howl": "legendary", "lantern_quarter": "legendary", "neon_abacus": "legendary",
    "starling_avenue": "legendary", "tidebell": "mythical",
    "ember_turbine": "epic", "moonlit_tram": "epic", "sugar_satellite": "epic", "juniper_ferry": "epic",
    "brittle_coil": "rare", "tin_basilisk": "rare", "brine_fins": "rare", "saffron_quay": "rare",
    "cobalt_tea_room": "rare", "vault_daybreak": "rare", "gumdrop_signal": "rare", "willow_bench": "rare",
}
# How many parts a grade may have: in one figure (each of them is moved in every frame), in the gear, and on show. And how
# high its display may be: the plate with the grade hangs over it (server/lib/PlotBuilder).
MOST = {
    "rare": (136, 90, 136, 4.95),
    "epic": (180, 110, 170, 4.95),
    "legendary": (200, 150, 230, 4.95),
    "mythical": (252, 170, 300, 5.9),
}
GAME = os.path.join(HERE, "..", "..", "src", "shared", "ui", "bands")
HEAD = "--!strict\n-- Made by art/bands/build.py. Do not edit by hand; shared/ui/BandArt reads it.\nreturn {\n"


WRONG = []  # what has to be put right before the game gets it


def thing(name, make):
    with kit.Model(name) as m:
        make()
    return m


def report(band, m, most):
    low, high = m.box()
    print("%-17s %-34s %4d parts   u %.2f..%.2f  y %.2f..%.2f  f %.2f..%.2f" % (band, m.name, len(m.parts), low[0], high[0], low[1], high[1], low[2], high[2]))
    if len(m.parts) > most:
        WRONG.append(f"{m.name}: {len(m.parts)} parts, {most} at most")
    return low, high


def checked(band, name):
    """All models of a band: the figures, what they sell, and its display."""
    person, piece, shown, tall = MOST[BANDS[name]]
    members = []
    for make in band.MEMBERS:
        m = make()
        low, high = report(name, m, person)
        assert all(p.limb for p in m.parts), m.name + ": something belongs to no limb"
        if low[1] < -0.05 or high[1] > 7.9:
            WRONG.append(m.name + " stands in the ground, or does not fit through a door")
        m.top = high[1]
        members.append(m)
    gear = thing(*band.ITEM)
    low, high = report(name, gear, piece)
    assert abs(low[1]) < 0.06, gear.name + " does not stand on the ground"
    display = thing("display", band.display)
    low, high = report(name, display, shown)
    if high[1] > tall or low[1] < -0.02:
        WRONG.append(f"the display is too high: {high[1]:.2f}, {tall} at most")
    return members, gear, display


def picture(out, name, members, gear, display):
    parts, step = [], 3.9 if BANDS[name] in ("rare", "epic") else 4.8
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
        if WRONG:
            print("  ".join(["WRONG:"] + WRONG))
            if not out:
                sys.exit(1)
            WRONG.clear()
        if out:
            picture(out, name, *made)
        else:
            write(name, *made)


if __name__ == "__main__":
    main()
