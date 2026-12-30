#!/usr/bin/env python3
"""Writes every sound effect and music loop into sounds/. Needs only Python."""
import array, math, random, sys, wave
from multiprocessing import Pool
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "sounds"
TABLE = 2048


def table(harmonics):
    wavetable = [sum(a * math.sin(2 * math.pi * n * i / TABLE) for n, a in harmonics) for i in range(TABLE)]
    peak = max(map(abs, wavetable))
    return [v / peak for v in wavetable]


WAVES = {
    "sine": table([(1, 1)]),
    "soft": table([(1, 1), (2, 0.3), (3, 0.12)]),
    "saw": table([(n, 1 / n) for n in range(1, 9)]),
    "square": table([(n, 1 / n) for n in range(1, 10, 2)]),
    "bell": table([(1, 1), (3, 0.35), (5, 0.12), (8, 0.06)]),
}


def tone(freqs, seconds, shape="square", volume=0.5, attack=0.004, power=2.0):
    """A note gliding through freqs, fading out along a curve."""
    wavetable, count = WAVES[shape], int(seconds * RATE)
    out, phase, spans = [], 0.0, len(freqs) - 1
    for i in range(count):
        at = i / count
        if spans:
            k = min(int(at * spans), spans - 1)
            freq = freqs[k] + (freqs[k + 1] - freqs[k]) * (at * spans - k)
        else:
            freq = freqs[0]
        phase += freq * TABLE / RATE
        out.append(wavetable[int(phase) % TABLE] * volume * min(1.0, i / RATE / attack) * (1 - at) ** power)
    return out


def noise(seconds, volume=0.5, cut=(0.5, 0.1), power=2.0, rng=random):
    """Hiss through a low-pass filter whose cutoff slides from cut[0] to cut[1]."""
    count, low, out = int(seconds * RATE), 0.0, []
    for i in range(count):
        at = i / count
        low += (rng.uniform(-1, 1) - low) * (cut[0] + (cut[1] - cut[0]) * at)
        out.append(low * volume * min(1.0, i / 60) * (1 - at) ** power)
    return out


def mix(*parts):
    """Each part is samples, or (start in seconds, samples)."""
    parts = [p if isinstance(p, tuple) else (0.0, p) for p in parts]
    out = [0.0] * max(int(s * RATE) + len(p) for s, p in parts)
    for start, part in parts:
        offset = int(start * RATE)
        for i, v in enumerate(part):
            out[offset + i] += v
    return out


def notes(freqs, gap, length, shape="bell", volume=0.4):
    return mix(*[(i * gap, tone([f], length, shape, volume)) for i, f in enumerate(freqs)])


def pluck(freq, seconds, volume=0.4, softness=0.5):
    """A harp string: a burst of hiss going round a loop one wave long, duller each time."""
    rng = random.Random(round(freq * 100))
    period = RATE / freq - 0.5
    size = int(period)
    part = period - size
    string, low = [], 0.0
    for _ in range(size + 1):
        low += (rng.uniform(-1, 1) - low) * softness
        string.append(low)
    middle = sum(string) / len(string)
    string = [v - middle for v in string]
    # Every string rings for about the same time, whatever its pitch.
    keep = 0.001 ** (1 / (freq * seconds * 1.3))
    count, last, out = int(seconds * RATE), 0.0, []
    for i in range(count):
        k = i % (size + 1)
        now = string[k]
        late = now * part + string[(k + 1) % (size + 1)] * (1 - part)
        string[k] = keep * 0.5 * (late + last)
        last = late
        out.append(late * min(1.0, i / 40) * min(1.0, (count - i) / 2000))
    peak = max(map(abs, out))
    return [v / peak * volume for v in out]


def harp(freqs, gap, length, volume=0.4):
    return mix(*[(i * gap, pluck(f, length, volume)) for i, f in enumerate(freqs)])


def effects(r):
    return {
        "jump": lambda: mix(tone([150, 80], 0.12, "soft", 0.5), noise(0.16, 0.7, (0.1, 0.35), 1.5, r)),
        "double_jump": lambda: mix(noise(0.05, 0.6, (0.9, 0.4), rng=r), noise(0.5, 1.6, (0.2, 0.06), 1.3, r), tone([105, 70], 0.45, "saw", 0.28, power=1.3)),
        "wall_jump": lambda: mix(noise(0.08, 0.6, (0.7, 0.25), rng=r), tone([190, 95], 0.12, "soft", 0.45), noise(0.17, 0.6, (0.1, 0.35), 1.5, r)),
        "dash": lambda: noise(0.24, 0.9, (0.1, 0.6), 1.4, r),
        "bounce": lambda: tone([160, 720, 520], 0.32, "soft", 0.6),
        "swing": lambda: noise(0.11, 0.7, (0.7, 0.2), rng=r),
        "heavy_swing": lambda: mix(noise(0.26, 0.9, (0.35, 0.05), rng=r), tone([170, 80], 0.24, "saw", 0.25)),
        "pulse_gun": lambda: tone([980, 300], 0.13, "square", 0.3),
        "nebula_scatter": lambda: mix(noise(0.2, 0.6, (0.8, 0.1), rng=r), tone([700, 180], 0.18, "saw", 0.3)),
        "star_cannon": lambda: mix(tone([220, 55], 0.5, "saw", 0.5), noise(0.35, 0.6, (0.3, 0.02), rng=r)),
        "enemy_shot": lambda: tone([520, 210], 0.17, "saw", 0.28),
        "wisp": lambda: mix(tone([520, 1180], 0.34, "soft", 0.45, attack=0.12, power=1.0), tone([780, 1770], 0.34, "sine", 0.2, attack=0.15, power=1.0)),
        "updraft": lambda: noise(0.5, 0.55, (0.04, 0.22), 1.1, r),
        "vine": lambda: mix(noise(0.2, 0.5, (0.5, 0.1), rng=r), pluck(196, 0.45, 0.5)),
        "rustle": lambda: mix(*[(i * 0.06, noise(0.09, 0.4, (0.5, 0.15), rng=r)) for i in range(3)]),
        "anvil": lambda: mix(tone([1180], 0.7, "bell", 0.35), tone([1873], 0.5, "bell", 0.22), tone([2790], 0.3, "bell", 0.14), noise(0.05, 0.6, (0.8, 0.3), rng=r)),
        "cool": lambda: noise(0.45, 0.5, (0.7, 0.12), 1.6, r),
        "star": lambda: notes([1319, 1976, 2637], 0.045, 0.45, "bell", 0.26),
        "lantern": lambda: notes([523, 784, 1175], 0.08, 0.5, "bell", 0.28),
        "deflect": lambda: notes([1400, 2100], 0.04, 0.2, "bell", 0.35),
        "hit": lambda: mix(noise(0.08, 0.7, (0.6, 0.2), rng=r), tone([240, 130], 0.09, "square", 0.3)),
        "blocked": lambda: mix(tone([1250], 0.14, "bell", 0.3), tone([1730], 0.1, "bell", 0.2)),
        "enemy_die": lambda: mix(tone([420, 70], 0.3, "square", 0.3), noise(0.24, 0.6, (0.5, 0.05), rng=r)),
        "boss_die": lambda: mix(*[(i * 0.16, noise(0.5, 0.8, (0.3, 0.02), rng=r)) for i in range(5)],
                                 tone([300, 35], 1.3, "saw", 0.45, power=1.2)),
        "hurt": lambda: mix(tone([330, 120], 0.25, "saw", 0.5), noise(0.1, 0.5, rng=r)),
        "die": lambda: tone([440, 330, 220, 70], 0.75, "square", 0.4, power=1.2),
        "fall": lambda: tone([620, 110], 0.42, "soft", 0.5, power=1.0),
        "crumble": lambda: mix(*[(i * 0.07, noise(0.13, 0.8, (0.2, 0.05), rng=r)) for i in range(6)]),
        "orb": lambda: mix(tone([880], 0.32, "sine", 0.4, power=3.0), tone([2429], 0.14, "sine", 0.16, power=3.0), tone([4752], 0.06, "sine", 0.08)),
        "power_up": lambda: notes([523, 659, 784, 1047], 0.07, 0.3),
        "weapon": lambda: notes([392, 523, 784], 0.1, 0.45),
        "checkpoint": lambda: notes([587, 740, 880, 1175], 0.09, 0.55),
        "unlock": lambda: notes([440, 554, 659, 880, 1109], 0.1, 0.6),
        "level_clear": lambda: notes([523, 659, 784, 1047, 784, 1047], 0.12, 0.6),
        "victory": lambda: mix(*[(t, tone([f * m], d, "bell", 0.22, power=1.3))
                                 for t, f, d in [(0, 523, .5), (.2, 523, .5), (.4, 523, .5), (.6, 698, 1), (1.1, 659, .8), (1.4, 698, .8), (1.7, 1047, 2)]
                                 for m in (1, 1.25, 1.5)]),
        "buy": lambda: notes([784, 1175], 0.07, 0.3),
        "deny": lambda: notes([196, 165], 0.11, 0.2, "square", 0.3),
        "hop": lambda: tone([200, 430], 0.13, "soft", 0.4),
        "slam": lambda: mix(tone([120, 38], 0.4, "sine", 0.7), noise(0.22, 0.8, (0.25, 0.03), rng=r)),
        "relic": lambda: notes([659, 880, 1109, 1319, 1760], 0.11, 0.8),
        "bud_low": lambda: harp([392, 587], 0.09, 1.2),
        "bud_middle": lambda: harp([494, 740], 0.09, 1.2),
        "bud_high": lambda: harp([587, 880, 1175], 0.09, 1.4),
        "bloom": lambda: harp([196, 294, 392, 494, 587, 784, 988, 1175], 0.08, 1.8),
        "light": lambda: harp([1175, 1568, 1976], 0.07, 0.9),
        "talk": lambda: notes([330, 392, 294], 0.09, 0.25, "soft", 0.4),
        "hum": lambda: humming([(0, 7), (1, 9), (2, 7), (3, 4)]),
        "hum_low": lambda: humming([(0, 4), (1, 7), (2, 2), (3, 0)], -1),
        "spell": lambda: mix(tone([294, 392], 0.5, "soft", 0.4, attack=0.05, power=1.6), (0.05, tone([587], 0.7, "bell", 0.3)), (0.11, tone([784], 0.7, "bell", 0.24)), (0.17, tone([1175], 0.7, "bell", 0.18))),
        "last_line": lambda: mix(humming([(0, 7), (1, 9), (2, 12), (3, 9), (4, 7), (5, 4), (6, 0)]), humming([(0, 4), (1, 7), (2, 9), (3, 7), (4, 4), (5, 2), (6, 0)], -1)),
        "menu": lambda: tone([660], 0.06, "bell", 0.3),
    }


# beats per minute, chords as semitones from A, one per bar; then the feel of each track
MIN, MAJ, SUS = (0, 3, 7), (0, 4, 7), (0, 5, 7)
TRACKS = {
    "music_title": dict(bpm=76, chords=[(0, MIN), (-4, MAJ), (3, MAJ), (-2, MAJ)] * 2, drums=0, arp=2, lead="bell"),
    "music_zone1": dict(bpm=104, chords=[(0, MIN), (-4, MAJ), (3, MAJ), (-2, SUS), (0, MIN), (5, MIN), (-4, MAJ), (-2, MAJ)], drums=1, arp=2, lead="bell"),
    "music_zone2": dict(bpm=92, chords=[(-3, MIN), (-7, MAJ), (-3, MIN), (-5, MIN), (2, MIN), (-7, MAJ), (-1, MAJ), (-3, MIN)], drums=1, arp=2, lead="soft"),
    "music_zone3": dict(bpm=112, chords=[(3, MAJ), (-2, MAJ), (0, MIN), (-4, MAJ), (3, MAJ), (5, MIN), (-4, MAJ), (-2, SUS)], drums=1, arp=4, lead="bell"),
    "music_zone4": dict(bpm=126, chords=[(-5, MIN), (-5, MIN), (-2, MAJ), (-7, MAJ), (-5, MIN), (0, MIN), (-9, MAJ), (-7, MAJ)], drums=2, arp=4, lead="square"),
    "music_zone5": dict(bpm=108, chords=[(-4, MAJ), (3, MAJ), (-2, MAJ), (0, MIN), (-4, MAJ), (5, MIN), (-2, SUS), (-2, MAJ)], drums=2, arp=4, lead="bell"),
    "music_boss": dict(bpm=144, chords=[(-5, MIN), (-4, MAJ), (-5, MIN), (-7, MIN), (-5, MIN), (-4, MAJ), (-2, MIN), (1, MAJ)], drums=3, arp=4, lead="saw"),
}


def music(name):
    t = TRACKS[name]
    r = random.Random(name)
    beat = 60 / t["bpm"]
    chords = t["chords"] * 2
    size = int(len(chords) * 4 * beat * RATE)
    buf = [0.0] * size

    def add(start, part, gain=1.0):
        # Tails wrap round to the beginning, so the loop has no seam.
        at = int(start * RATE)
        for i, v in enumerate(part):
            buf[(at + i) % size] += v * gain

    def pitch(semitone):
        return 220.0 * 2 ** (semitone / 12)

    kick = tone([150, 45], 0.2, "sine", 0.6)
    snare = mix(noise(0.16, 0.45, (0.7, 0.4), rng=r), tone([190, 140], 0.09, "soft", 0.2))
    hat = noise(0.04, 0.16, (1.0, 1.0), rng=r)
    for bar, (root, quality) in enumerate(chords):
        start = bar * 4 * beat
        for step in quality:
            for detune in (0.997, 1.003):
                add(start, tone([pitch(root + step) * detune], 4.6 * beat, "soft", 0.055, attack=0.35, power=0.8))
        busy = t["drums"] >= 2
        for i in range(8 if busy else 4):
            octave = -12 if busy and i % 4 == 3 else -24
            add(start + i * (beat / 2 if busy else beat), tone([pitch(root + octave)], 0.5 * beat if busy else 0.9 * beat, "saw", 0.17))
        for i in range(4 * t["arp"]):
            step = quality[i % 3] + 12 * (1 + (i // 3) % 2)
            add(start + i * beat / t["arp"], tone([pitch(root + step)], 0.34, "soft", 0.075, power=3))
        if t["drums"]:
            for i in range(4):
                add(start + i * beat, snare if i % 2 else kick, 0.7)
                add(start + (i + 0.5) * beat, hat)
                if t["drums"] == 3:
                    add(start + (i + 0.5) * beat, kick, 0.45)
        # A melody from chord tones: the second half answers the first with the same rhythm.
        if bar % 8 < 4:
            rhythm = r.choice([(0, 1.5, 2, 3), (0, 1, 2.5), (0.5, 1.5, 3), (0, 2, 3, 3.5)])
        if bar >= 4:
            for when in rhythm:
                step = r.choice(quality) + r.choice((12, 12, 24))
                add(start + when * beat, tone([pitch(root + step)], 1.1 * beat, t["lead"], 0.1 if t["lead"] == "saw" else 0.13, power=1.8))
    delay = int(0.75 * beat * RATE)
    return [v + 0.28 * buf[i - delay] + 0.12 * buf[i - 2 * delay] for i, v in enumerate(buf)]


# Somebody humming: (beat, semitones from C), one note running into the next.
def humming(tune, octave=0, volume=0.4):
    parts = []
    for when, semitone in tune:
        freq = 261.63 * 2 ** (semitone / 12 + octave)
        parts.append((when * 0.52, tone([freq * 0.975, freq, freq, freq], 0.95, "soft", volume, attack=0.12, power=1.1)))
    return mix(*parts)


# The garden: slow rolled harp chords over a quiet pad. Semitones from C, low strings first.
GARDEN = [
    (-12, -5, 4, 7, 11, 14), (-7, 0, 4, 9, 12, 16), (-15, -8, 0, 4, 7, 12), (-5, 2, 7, 9, 11, 14),
    (-12, -5, 4, 7, 11, 14), (-7, 0, 4, 9, 12, 16), (-10, -3, 5, 9, 12, 16), (-5, 2, 7, 12, 14, 19),
]
# (beat, semitone) for each bar, all from one five-note scale so nothing clashes.
GARDEN_TUNE = [
    [], [(2, 19), (3, 16)], [(1, 12), (3, 14)], [],
    [(1, 19), (2.5, 21)], [(1, 24)], [(1, 21), (2, 19), (3, 16)], [(1, 14)],
    [(1, 16), (3, 19)], [(1, 21), (3, 24)], [(1, 28), (2.5, 26)], [(1, 24), (2, 21)],
    [(1, 19), (3, 16)], [(1, 21), (2.5, 19)], [(1, 16), (2, 14), (3, 12)], [],
]


# Sung, it is the same tune with two voices humming along: the song as it was meant to be.
def garden_music(sung=False):
    beat = 60 / 58
    size = int(len(GARDEN_TUNE) * 4 * beat * RATE)
    buf = [0.0] * size
    rng = random.Random("garden")
    strings = {}

    def add(start, part, gain=1.0):
        at = int(start * RATE)
        for i, v in enumerate(part):
            buf[(at + i) % size] += v * gain

    def string(semitone):
        if semitone not in strings:
            strings[semitone] = pluck(261.63 * 2 ** (semitone / 12), 4.5 if semitone < 0 else 3.2, 1.0, 0.35)
        return strings[semitone]

    for bar, tune in enumerate(GARDEN_TUNE):
        start = bar * 4 * beat
        chord = GARDEN[bar % len(GARDEN)]
        for semitone in chord[1:4]:
            pad = tone([261.63 * 2 ** (semitone / 12)], 5.5 * beat, "sine", 0.05, attack=1.6, power=0.9)
            add(start, pad)
        # Up the chord and part of the way back, a little uneven like a hand.
        for i, k in enumerate((0, 1, 2, 3, 4, 5, 4, 3)):
            add(start + i * beat / 2 + rng.uniform(0, 0.025), string(chord[k]), 0.24 if i else 0.32)
        for when, semitone in tune:
            add(start + when * beat + rng.uniform(0, 0.02), string(semitone), 0.36)
            if sung:
                scale = [k + 12 * o for o in range(4) for k in (0, 2, 4, 7, 9)]
                below = scale[scale.index(semitone) - 2]
                for voice, octave, loud in ((semitone, -12, 0.17), (below, -12, 0.11)):
                    hum = 261.63 * 2 ** ((voice + octave) / 12)
                    add(start + when * beat, tone([hum * 0.985, hum, hum, hum], 2.3 * beat, "soft", loud, attack=0.22, power=1.0))
    echo = int(0.31 * RATE)
    return [v + 0.25 * buf[i - echo] + 0.16 * buf[i - int(2.3 * echo)] + 0.1 * buf[i - int(3.7 * echo)] for i, v in enumerate(buf)]


def write(name):
    if name.startswith("music_"):
        samples, loudest = garden_music(name == "music_home") if name in ("music_garden", "music_home") else music(name), 0.7
    else:
        samples, loudest = effects(random.Random(name))[name](), {"rustle": 0.38, "cool": 0.4, "anvil": 0.6, "jump": 0.5, "wall_jump": 0.5, "double_jump": 0.6, "orb": 0.55, "hum": 0.5, "hum_low": 0.55, "last_line": 0.6, "spell": 0.5}.get(name, 0.8)
    peak = max(map(abs, samples))
    data = array.array("h", (int(v / peak * loudest * 32767) for v in samples))
    if sys.byteorder == "big":
        data.byteswap()
    with wave.open(str(OUT / f"{name}.wav"), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(data.tobytes())


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    names = sys.argv[1:] or ["music_garden", "music_home", *TRACKS, *effects(random)]
    with Pool(6) as pool:
        pool.map(write, names, chunksize=1)
