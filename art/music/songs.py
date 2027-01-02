"""What every client plays (PLAN_MUSIK.md): its name for the owner, and what the model is asked for. No names of real bands or
songs, ever. The keys are those of config/archetypes and config/bands."""

CLIENTS = {
    "solo_acoustic": ("Solo Acoustic", "Genre: Folk, Genre: Singer Songwriter, Instruments: Acoustic Guitar. A warm fingerpicked acoustic guitar tune with a hummable melody, close microphone, intimate and hopeful, 96 BPM"),
    "podcast_duo": ("Podcast Duo", "Genre: Lofi, Genre: Jazz Hop. A relaxed talk show theme with soft electric piano, upright bass and brushed drums, friendly and curious, 88 BPM"),
    "garage_duo": ("Garage Duo", "Genre: Garage Rock, Instruments: Electric Guitar. A raw garage rock riff on one overdriven electric guitar with hand claps and foot stomps, cheeky and loose, 124 BPM"),
    "punk_trio": ("Punk Trio", "Genre: Punk Rock, Instruments: Electric Guitar, Bass, Drums. Fast downstroked power chords, driving bass and crashing drums, a shout-along energy, 176 BPM"),
    "cover_band": ("Cover Band", "Genre: Pop Rock, Genre: Soul, Instruments: Electric Guitar, Organ, Bass, Drums. A feel-good party band groove with bright guitar, organ stabs and a tight backbeat, 116 BPM"),
    "metal_four": ("Metal Four-piece", "Genre: Heavy Metal, Instruments: Distorted Electric Guitars, Bass, Drums. Galloping palm-muted riff, twin lead guitar harmony and double kick drums, heroic, 148 BPM"),
    "synth_duo": ("Synth Duo", "Genre: Synthpop, Instruments: Synthesizer, Drum Machine. A catchy analog synthesizer hook over a pulsing bass line and crisp drum machine, cool and dreamy, 112 BPM"),
    "jazz_quartet": ("Jazz Quartet", "Genre: Jazz, Instruments: Piano, Double Bass, Drums. A swinging piano trio with walking double bass and ride cymbal, smoky club, playful piano melody, 138 BPM"),
    "string_duo": ("String Duo", "Genre: Folk, Genre: Chamber, Instruments: Violin, Acoustic Guitar. A lively violin melody over strummed acoustic guitar, like a dance in a village square, 120 BPM"),
    "sax_trio": ("Sax Trio", "Genre: Cool Jazz, Instruments: Tenor Saxophone, Piano, Double Bass. A mellow tenor saxophone melody over piano chords and double bass, late evening, 92 BPM"),
    "pop_group": ("Pop Group", "Genre: Dance Pop, Instruments: Synthesizer, Bass, Drums. A polished upbeat pop chorus with bright synth hooks, funky bass and big drums, sparkling and confident, 122 BPM"),
    "organ_trio": ("Organ Trio", "Genre: Soul Jazz, Genre: Blues Rock, Instruments: Hammond Organ, Electric Guitar, Drums. A greasy organ groove with bluesy guitar licks and a fat shuffle, 104 BPM"),
    "vibes_duo": ("Vibes Duo", "Genre: Jazz, Instruments: Vibraphone, Acoustic Guitar. A floating vibraphone melody over gentle bossa nova guitar, airy and elegant, 110 BPM"),
    "theremin_duo": ("Theremin Duo", "Genre: Electronica, Instruments: Theremin, Synthesizer. An eerie but charming theremin melody over a bubbling synthesizer arpeggio, like an old science film, 100 BPM"),
    "keytar_duo": ("Keytar Duo", "Genre: Synthwave, Genre: Funk, Instruments: Keytar, Drum Machine. A flashy keytar solo with pitch bends over a bouncy synth bass and gated drums, joyful, 118 BPM"),
}

BANDS = {
    # Rare
    "brittle_coil": ("Brittle Coil", "Genre: Garage Punk, Instruments: Electric Guitar, Bass, Drums. A scrappy riff through a broken amplifier, buzzing bass and rattling drums, stubborn and funny, 160 BPM"),
    "tin_basilisk": ("Tin Basilisk", "Genre: Thrash Metal, Instruments: Electric Guitars, Bass, Drums. A snaking metal riff with clanging tin percussion and fast double kicks, menacing, 168 BPM"),
    "brine_fins": ("Brine Fins", "Genre: Surf Rock, Instruments: Electric Guitar, Bass, Drums. A splashy surf rock tune with tremolo picked guitar drenched in spring reverb, sunny and fast, 164 BPM"),
    "saffron_quay": ("Saffron Quay", "Genre: Blues, Instruments: Slide Guitar, Harmonica. A slow dockside blues with slide guitar and harmonica, warm tube amplifier, sunset mood, 76 BPM"),
    "cobalt_tea_room": ("Cobalt Tea Room", "Genre: Chamber Folk, Instruments: Acoustic Guitars, Pizzicato Strings. A delicate interlocking waltz on three plucked string instruments with tiny porcelain bells, graceful, 132 BPM"),
    "vault_daybreak": ("Vault Daybreak", "Genre: Deep House, Instruments: Synthesizer, Drum Machine. A deep house groove with warm chords that open up like a sunrise, metallic percussion, 122 BPM"),
    "gumdrop_signal": ("Gumdrop Signal", "Genre: Bubblegum Pop, Instruments: Toy Piano, Glockenspiel, Hand Claps. A sugary jingle from an old sweet shop radio with toy piano, glockenspiel and claps, 126 BPM"),
    "willow_bench": ("Willow Bench", "Genre: Indie Folk, Instruments: Acoustic Guitar, Mandolin. Two old friends on a park bench, soft acoustic guitar and mandolin, tender and unhurried, 84 BPM"),
    # Epic
    "ember_turbine": ("Ember Turbine", "Genre: Stoner Rock, Instruments: Fuzz Guitar, Bass, Drums. A huge fuzz guitar riff that revs up like a jet engine, pounding drums, hot and relentless, 134 BPM"),
    "moonlit_tram": ("Moonlit Tram", "Genre: Nocturne, Instruments: Acoustic Guitar, Accordion, Brushes. A swaying late night waltz with accordion and nylon guitar, rhythm like wheels on rails, 108 BPM"),
    "sugar_satellite": ("Sugar Satellite", "Genre: Space Age Pop, Instruments: Vintage Organ, Synthesizer, Bass, Drums. A sixties go-go beat with combo organ and twinkling satellite bleeps, candy sweet, 138 BPM"),
    "juniper_ferry": ("Juniper Ferry", "Genre: Sea Folk, Instruments: Concertina, Acoustic Guitar, Fiddle. A rolling island ferry tune with concertina and fiddle, salty and cheerful, 112 BPM"),
    "clinker_loom": ("Clinker Loom", "Genre: Industrial Rock, Instruments: Anvil, Metal Percussion, Electric Guitar. Foundry hammers beat a heavy rhythm under a grinding guitar riff, fiery, 120 BPM"),
    "indigo_parlor": ("Indigo Parlor", "Genre: Ballroom Jazz, Instruments: Piano, Clarinet, Muted Trumpet, Double Bass. A ghostly forties ballroom orchestra, elegant swing heard through old velvet, wistful, 98 BPM"),
    "aphelion_desk": ("Aphelion Desk", "Genre: Space Rock, Genre: Krautrock, Instruments: Analog Synthesizer, Bass, Drums. A hypnotic motorik beat with sweeping seventies synthesizers, orbiting and vast, 128 BPM"),
    "bitrate_beacon": ("Bitrate Beacon", "Genre: Chiptune, Instruments: 8-bit Synthesizer. A heroic eight bit sea shanty with square wave melody and noise drums, like an old video game about a lighthouse, 140 BPM"),
    "penthouse_curfew": ("Penthouse Curfew", "Genre: City Pop, Instruments: Electric Piano, Slap Bass, Saxophone, Drums. A glossy eighties rooftop groove with slap bass and saxophone, city lights at night, 110 BPM"),
    "static_porch": ("Static Porch", "Genre: Americana, Instruments: Banjo, Lap Steel Guitar, Upright Bass. A midnight porch radio theme with slow banjo, lap steel and crackling static, mysterious and cosy, 82 BPM"),
    # Legendary
    "copper_howl": ("Copper Howl", "Genre: Seventies Hard Rock, Instruments: Electric Guitars, Bass, Drums, Brass. A monumental hard rock anthem with a howling lead guitar, stadium drums and factory horn blasts, 138 BPM"),
    "lantern_quarter": ("Lantern Quarter", "Genre: Hard Bop, Instruments: Trumpet, Piano, Double Bass, Drums. A fiery underground jazz quartet with a blazing trumpet theme, rolling piano and dancing ride cymbal, golden, 190 BPM"),
    "neon_abacus": ("Neon Abacus", "Genre: Electro, Instruments: Modular Synthesizer, Drum Machine, Vocoder. A precise and dazzling electro track, clicking bead percussion, soaring arpeggios and a massive bass drop, 128 BPM"),
    "starling_avenue": ("Starling Avenue", "Genre: Dance Pop, Genre: Future Bass, Instruments: Synthesizer, Strings, Drums. A euphoric rooftop pop chorus with fluttering synth chords, sweeping strings and a huge beat, 124 BPM"),
    # Mythical
    "tidebell": ("Tidebell", "Genre: World Fusion, Genre: Ambient, Instruments: Lyre, Bells, Frame Drum, Strings. An otherworldly tide of cascading lyre, deep bronze bells and rolling frame drums that swells like a wave, majestic, 90 BPM"),
}

ALL = CLIENTS | BANDS
TAGS = "TrackType: Music, VocalType: Instrumental, "
SECONDS = 40  # made; the best stretch of it is kept
KEEP = 20.5  # seconds: a session is 20
