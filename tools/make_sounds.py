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


def effects(r):
    return {
        "jump": lambda: tone([260, 520], 0.16, "square", 0.3),
        "double_jump": lambda: tone([380, 820], 0.2, "square", 0.3),
        "wall_jump": lambda: mix(noise(0.07, 0.5, rng=r), tone([300, 620], 0.17, "square", 0.3)),
        "dash": lambda: noise(0.24, 0.9, (0.1, 0.6), 1.4, r),
        "bounce": lambda: tone([160, 720, 520], 0.32, "soft", 0.6),
        "swing": lambda: noise(0.11, 0.7, (0.7, 0.2), rng=r),
        "heavy_swing": lambda: mix(noise(0.26, 0.9, (0.35, 0.05), rng=r), tone([170, 80], 0.24, "saw", 0.25)),
        "pulse_gun": lambda: tone([980, 300], 0.13, "square", 0.3),
        "nebula_scatter": lambda: mix(noise(0.2, 0.6, (0.8, 0.1), rng=r), tone([700, 180], 0.18, "saw", 0.3)),
        "star_cannon": lambda: mix(tone([220, 55], 0.5, "saw", 0.5), noise(0.35, 0.6, (0.3, 0.02), rng=r)),
        "enemy_shot": lambda: tone([520, 210], 0.17, "saw", 0.28),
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
        "orb": lambda: notes([988, 1319], 0.06, 0.22),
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


def write(name):
    if name.startswith("music_"):
        samples, loudest = music(name), 0.7
    else:
        samples, loudest = effects(random.Random(name))[name](), 0.8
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
    with Pool(6) as pool:
        pool.map(write, [*TRACKS, *effects(random)], chunksize=1)
