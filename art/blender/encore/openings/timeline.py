"""When things happen in the opening films, in frames. Shared by the pictures (Blender) and the sound (plain Python).

A case can give a legendary or a mythic instrument, so there are two films for each case. They are the same up to
DECIDE, where one half of the lock wins. 120 beats a minute at 30 frames a second: a beat is 15 frames.
"""
FPS = 30
BEAT = 15

# case: (legendary, mythic), as in src/shared/config/cases.luau
CASES = {
    "guitar": ("forgefire", "stormsplit"),
    "keyboard": ("frostkeys", "prismatica"),
    "drum": ("stonequake", "ringfall"),
    "sax": ("goldenhour", "jadeserpent"),
    "violin": ("thornrose", "halcyon"),
    "mic": ("sirencall", "eclipse"),
}
FILMS = [(case, item) for case, pair in CASES.items() for item in pair]
CASE_OF = {item: case for case, item in FILMS}
GRADE = {item: ("legend", "mythic")[pair.index(item)] for pair in CASES.values() for item in pair}

# the part both films of a case share
LIGHTS = 8     # the spotlight goes on
DETAIL = 60    # close to the case: it unlocks itself
LOCK = 120     # close to the lock: which half will it be?
DECIDE = 150
SPLIT = DECIDE - 1  # a mythic film has pictures of its own from here: this one is already blurred towards the next


class Marks:
    """The second part. A mythic one first looks like a legendary one, and takes a beat longer."""

    def __init__(s, item):
        s.item, s.case, s.grade = item, CASE_OF[item], GRADE[item]
        s.mythic = s.grade == "mythic"
        s.turn = DECIDE + (BEAT if s.mythic else 0)  # the half that wins lights up for good
        s.open = s.turn + BEAT                       # the case opens
        s.hero = s.open + 3 * BEAT                   # the instrument
        s.dark = s.hero + 4 * BEAT                   # a breath without light
        s.drop = s.dark + BEAT                       # whoever plays it, on the stage
        s.wide = s.drop + 3 * BEAT                   # the whole stage
        s.end = s.drop + 7 * BEAT


# When something hits, in the shared part: used for the picture, the shaking of the camera, and the sound.
HITS = {
    "guitar": {"land": 30, "latch": (64, 71, 79, 86), "belt": 97, "stars": (105, 110, 115)},
    "keyboard": {"keys": (62, 66, 70, 74, 78, 82, 86, 90), "chord": 97, "straps": (105, 112)},
    "drum": {"hits": (15, 30, 45), "roll": (60, 68, 75, 82, 88, 94, 99, 104, 108, 112), "rope": 114},
    "sax": {"hops": (15, 30, 45), "latch": (68, 83, 98), "tape": 107},
    "violin": {"land": 54, "straps": (64, 76), "latch": (86, 95, 104)},
    "mic": {"brake": 38, "back": 52, "taps": (62, 75), "latch": (86, 94), "rattle": (102, 108, 113, 117)},
}
