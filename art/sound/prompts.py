"""What every sound of the game is asked for as (sound/Cues.luau has the names). Used by generate.py.

NAME: (seconds to generate, how many are kept, longest it may be in the game, what to cut out, two ways of asking)

"one": only the strongest sound in the try; "all": everything from the first sound on. The model wants plain descriptions of
what is heard. Words such as "no music" or "high quality" make it answer with hum and rattle.
"""

GAME = {
    # On the screen
    "click": (2, 3, 0.12, "one", [
        "A single soft click of a small plastic button, very fast decay, close mic in a dead room.",
        "Button click one shot, short and tactile."]),
    "toggle": (2, 2, 0.25, "one", [
        "A small metal toggle switch flipped once, crisp click with a fast decay, close mic.",
        "Light switch flick, one shot."]),
    "wrong": (2, 1, 0.6, "all", [
        "Game interface error sound, two short low muted synth thuds, soft and dull.",
        "A short low buzzer, denied, two quick dull tones."]),
    "warn": (2, 1, 0.8, "all", [
        "Two wooden marimba notes going down, short game notification.",
        "Soft alert, two muted mallet notes falling in pitch."]),
    "good": (2, 1, 1.0, "all", [
        "Two bright marimba notes going up, short positive game notification.",
        "Positive confirmation chime, two quick bell notes rising in pitch."]),
    "step": (3, 1, 1.4, "all", [
        "Three quick glockenspiel notes going up, task completed in a video game.",
        "Level complete chime, a short rising arpeggio on bright bells."]),
    # Cash
    "buy": (3, 3, 1.0, "one", [
        "Cash register ka-ching, one shot.",
        "Cash register bell and drawer opening once, short and bright."]),
    "sell": (3, 2, 1.1, "all", [
        "A handful of coins dropped on a wooden table, bright metallic clinks settling quickly.",
        "Coins poured onto a counter, short."]),
    "paid": (2, 3, 0.7, "all", [
        "Two metal coins clinking together, bright and short.",
        "Coin pickup in a video game, quick bright metallic ding."]),
    "reward": (4, 1, 2.2, "all", [
        "Video game reward, a sparkling magical chime rising up followed by a shower of coins.",
        "Bright celebratory win chime with glittering bells and a few coins falling."]),
    "upgrade": (3, 2, 1.5, "all", [
        "Video game power up, a quick rising synth sweep ending in a bright metallic ding.",
        "Upgrade sound, a fast upward whoosh and a shiny bell hit at the end."]),
    "hire": (3, 1, 1.2, "one", [
        "A reception desk bell rung once, clear bright ding with a short ring.",
        "Hotel service bell, single ding, one shot."]),
    "rare": (5, 1, 3.0, "all", [
        "A magical reveal, one deep soft boom followed by a cascade of shimmering crystal chimes.",
        "Legendary item reveal in a video game, a low hit and long sparkling bells."]),
    "robux": (4, 1, 2.4, "all", [
        "A treasure chest opens with a wooden creak and gold coins spill out with a bright sparkle.",
        "A big shower of gold coins falling on a pile, rich and bright, ending with a sparkle."]),
    # Building
    "rise": (4, 2, 2.4, "all", [
        "Wooden planks and panels clattering into place one after another, quick construction work.",
        "Fast hammering and wooden boards being assembled, short burst."]),
    "land": (3, 2, 1.3, "all", [
        "A huge heavy wooden crate dropped on the ground, one deep powerful thud with a short rattle of debris.",
        "A massive low thud, a heavy building hits the ground, dust and small stones settle."]),
    "place": (2, 3, 0.6, "one", [
        "A blunt, solid thud of a heavy amplifier cabinet set down on a wooden floor, fast decay.",
        "Heavy wooden box put down on a floor, one short thump."]),
    "lift": (2, 2, 0.5, "one", [
        "A short soft whoosh as a heavy case is picked up, with a small handle rattle.",
        "Quick cloth and plastic movement, picking up a box, short."]),
    "leave": (4, 1, 1.8, "all", [
        "A wooden structure creaks and collapses into a pile, low rumble that fades quickly.",
        "Wooden planks falling down in a heap, short demolition."]),
    # Cables
    "grab": (2, 2, 0.3, "one", [
        "A rubber cable picked up quickly, one short soft rustle, close mic.",
        "Short rope grab, a quick dull handling noise."]),
    "plug": (2, 3, 0.25, "one", [
        "An audio jack plugged into a guitar amplifier socket, one crisp metallic click with a solid snap, close mic in a dead room.",
        "A single crisp mechanical click, metal connector snapping into a socket, very fast decay."]),
    "unplug": (2, 2, 0.25, "one", [
        "An audio jack pulled out of a socket, one short pop with a small metallic click.",
        "A short hollow pop, a plug pulled out, very fast decay."]),
    "ready": (3, 1, 1.6, "all", [
        "A tube amplifier switched on, a solid click followed by a warm electric hum that swells and fades.",
        "Power up, a heavy switch clunk and a rising warm electronic tone."]),
    # Clients
    "arrive": (3, 2, 1.4, "all", [
        "A small brass shop door bell jingles as the door opens.",
        "Store entrance bell, short bright jingle."]),
    "band": (4, 1, 2.6, "all", [
        "A small crowd cheers and claps excitedly, short burst.",
        "Excited concert audience cheering and whistling, quick swell and fade."]),
    "accept": (2, 1, 0.5, "one", [
        "A rubber stamp pressed firmly on paper on a wooden desk, one solid thump.",
        "Stamp on a document, one shot."]),
    "session": (3, 1, 2.0, "all", [
        "Four drumstick clicks counting in, evenly spaced, dry room.",
        "A drummer counts in with four stick hits."]),
    # Others
    "ask": (3, 1, 1.5, "all", [
        "A friendly doorbell, two soft chime notes, ding dong.",
        "Soft two note notification chime, warm bells."]),
    "deal": (4, 1, 2.0, "all", [
        "Cash register ka-ching followed by coins dropping into the drawer.",
        "Success fanfare of coins and a bright bell, a trade is completed."]),
    "teleport": (3, 2, 1.4, "all", [
        "A fast magical whoosh, airy and shimmering, passing from left to right.",
        "Teleport in a video game, a quick sucking whoosh and a sparkling tail."]),
}

# Laid over the sound track of the case openings, in place of what sound.py makes from sines and noise.
CASES = {
    "case_boom": (5, 3, 4.0, "all", [
        "A gigantic cinematic impact, deep sub bass boom with a metallic crash and a long dark reverb tail.",
        "Epic trailer hit, one massive low boom, long decay."]),
    "case_thud": (3, 3, 1.4, "one", [
        "A heavy steel vault door slams shut, one deep metallic thud.",
        "Massive metal hatch closing, one powerful low clunk."]),
    "case_lock": (2, 3, 0.7, "one", [
        "A big steel padlock snaps open, heavy mechanical clack.",
        "A large metal latch released, one hard clunk."]),
    "case_tick": (2, 3, 0.2, "one", [
        "One single tick of a metal ratchet, crisp, very fast decay.",
        "A single small gear click, metallic."]),
    "case_whoosh": (3, 3, 1.4, "all", [
        "A powerful fast whoosh sweeping past the listener, deep and airy.",
        "Cinematic swoosh transition, one quick pass."]),
    "case_riser": (6, 2, 5.0, "all", [
        "A tense cinematic riser, noise and strings rising in pitch and volume, stopping suddenly.",
        "Suspense build up, a rising synth sweep growing louder until it cuts off."]),
    "case_shatter": (4, 2, 2.2, "all", [
        "A large pane of glass shatters, sharp crash and pieces falling on a stone floor.",
        "Crystal exploding into many small shards, bright and sharp."]),
    "case_crackle": (5, 2, 4.0, "all", [
        "Electric arcs crackling and sparking, high voltage.",
        "Electricity zapping, irregular sparks."]),
    "case_rumble": (6, 2, 5.0, "all", [
        "The ground shakes, a deep earthquake rumble with stones cracking.",
        "Low heavy rumble of moving rocks."]),
    "case_crash": (4, 2, 3.0, "all", [
        "A big cymbal crash, bright, long natural decay.",
        "Orchestral crash cymbals struck once, wide and shimmering."]),
    "case_thunder": (5, 2, 4.0, "all", [
        "A close lightning strike, sharp crack followed by a deep rolling thunder.",
        "Violent thunderclap right overhead, long low rumble."]),
    "case_fire": (6, 2, 5.5, "all", [
        "A roaring fire in a forge, deep flames and crackling embers.",
        "Big bonfire burning strongly, steady roar."]),
    "case_crowd": (6, 2, 5.5, "all", [
        "A large concert arena crowd cheering and applauding wildly.",
        "Thousands of fans roaring at a rock concert."]),
    "case_shine": (5, 2, 3.5, "all", [
        "A bright magical shimmer, tiny crystal bells with a long airy tail.",
        "Fairy dust sparkle, glittering chimes fading slowly."]),
}
