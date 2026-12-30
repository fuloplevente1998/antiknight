"""Builds every sound of the game from scratch:

    python3 tools/build_sounds.py [out dir] [names to build, all without them]

All of it is synthesised and composed here, no samples and no foreign tunes.
Needs numpy and an ffmpeg with libvorbis. The noise is seeded, so a rebuild
gives the same sound.
"""
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 44100
STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
rng = np.random.default_rng(1207)


def seconds(length):
    return np.arange(int(length * RATE)) / RATE


def pitch(name):
    """'Bb4' -> Hz."""
    step = STEPS[name[0]] + name.count("#") - name[1:].count("b")
    return 440.0 * 2 ** ((step + 12 * (int(name[-1]) - 4) - 9) / 12)


def band(sound, low, high):
    """Band-pass with soft edges, in the frequency domain."""
    spectrum = np.fft.rfft(sound)
    hz = np.fft.rfftfreq(len(sound), 1 / RATE) + 1e-9
    spectrum *= 1 / np.sqrt(1 + (low / hz) ** 4) / np.sqrt(1 + (hz / high) ** 4)
    return np.fft.irfft(spectrum, len(sound))


def noise(length, low=20, high=18000):
    raw = band(rng.standard_normal(int(length * RATE)), low, high)
    return raw / (np.sqrt(np.mean(raw ** 2)) + 1e-9) * 0.3


def fade(sound, start=0.002, end=0.01):
    sound = sound.copy()
    a, b = max(1, int(start * RATE)), max(1, int(end * RATE))
    sound[:a] *= np.linspace(0, 1, a)
    sound[-b:] *= np.linspace(1, 0, b)
    return sound


def sweep(length, start, end, bend=1.0):
    t = np.linspace(0, 1, int(length * RATE)) ** bend
    return np.sin(2 * np.pi * np.cumsum(start * (end / start) ** t) / RATE)


def layer(*parts):
    """(start in seconds, sound) pairs into one sound."""
    size = max(int(at * RATE) + len(sound) for at, sound in parts)
    out = np.zeros(size)
    for at, sound in parts:
        first = int(at * RATE)
        out[first:first + len(sound)] += sound
    return out


# --- instruments: (Hz, length in seconds) -> mono ---------------------------

def lute(hz, length, bright=1.0):
    t = seconds(max(length, 0.2) + 1.1)
    out = np.zeros_like(t)
    for n in range(1, 15):
        f = hz * n * np.sqrt(1 + 0.00009 * n * n)
        if f > 9000:
            break
        size = abs(np.sin(np.pi * n * 0.19)) / n ** (1.25 / bright)
        out += size * np.sin(2 * np.pi * f * t) * np.exp(-t * (1.5 + 0.75 * n * (hz / 220) ** 0.5))
    pluck = noise(0.03, 900, 5000) * np.exp(-seconds(0.03) * 180) * 0.25
    out[:len(pluck)] += pluck
    return fade(out * 0.6, 0.001, 0.3)


def flute(hz, length):
    t = seconds(length + 0.12)
    trill = 0.0045 * np.clip((t - 0.22) / 0.4, 0, 1) * np.sin(2 * np.pi * 5.1 * t)
    turn = 2 * np.pi * np.cumsum(hz * (1 + trill)) / RATE
    out = np.sin(turn) + 0.20 * np.sin(2 * turn) + 0.09 * np.sin(3 * turn) + 0.03 * np.sin(4 * turn)
    out += noise(length + 0.12, hz * 0.9, hz * 3.5)[:len(t)] * 0.10
    shape = np.minimum(1, t / 0.055) * np.clip((length + 0.12 - t) / 0.13, 0, 1)
    return out * shape * (0.86 + 0.14 * np.exp(-t * 5)) * 0.42


def strings(hz, length, attack=0.35):
    t = seconds(length + 0.5)
    out = np.zeros_like(t)
    for cents in (-7, 0, 6):
        f = hz * 2 ** (cents / 1200)
        for n in range(1, 13):
            if f * n > 5000:
                break
            out += np.sin(2 * np.pi * f * n * t + n * cents) / n ** 1.45
    shape = np.minimum(1, t / attack) * np.clip((length + 0.5 - t) / 0.5, 0, 1)
    return out * shape * 0.16


def horn(hz, length):
    t = seconds(length + 0.15)
    shape = np.minimum(1, t / 0.05) * np.clip((length + 0.15 - t) / 0.17, 0, 1)
    glow = shape * (0.62 + 0.38 * np.exp(-t * 3.2))
    out = np.zeros_like(t)
    for n in range(1, 13):
        if hz * n > 6500:
            break
        out += np.sin(2 * np.pi * hz * n * t + 0.004 * n * np.sin(2 * np.pi * 5 * t)) / n * glow ** (0.7 + 0.32 * n)
    return out * 0.42


def bell(hz, length=1.6):
    t = seconds(max(length, 1.2) + 0.6)
    out = np.zeros_like(t)
    for ratio, size, fall in ((1, 1, 2.0), (2.0, 0.5, 3.2), (3.01, 0.28, 4.6), (4.17, 0.16, 7), (5.43, 0.10, 10)):
        out += size * np.sin(2 * np.pi * hz * ratio * t) * np.exp(-t * fall)
    return fade(out * 0.4, 0.002, 0.2)


def drum(deep=1.0):
    body = sweep(0.42, 125 * deep, 58 * deep, 0.4) * np.exp(-seconds(0.42) * 9)
    slap = noise(0.06, 300, 3200) * np.exp(-seconds(0.06) * 75)
    return fade(layer((0, body * 0.95), (0, slap * 0.7)), 0.001, 0.05)


def tap():
    return fade(noise(0.09, 1200, 6000) * np.exp(-seconds(0.09) * 55), 0.001) * 0.6


def shaker():
    return fade(noise(0.11, 5500, 14000) * np.exp(-seconds(0.11) * 42), 0.006) * 0.45


# --- music ------------------------------------------------------------------

CHORDS = {
    "Dm": "D F A", "C": "C E G", "Am": "A C E", "F": "F A C", "G": "G B D", "Bb": "Bb D F",
    "Gm": "G Bb D", "Em": "E G B", "E": "E G# B", "A5": "A E A",
}

SONGS = {
    # The main menu: a calm, noble dance in three.
    "menu": {"beat": 60 / 96, "bar": 3, "form": "A B A2 B2", "room": 0.34, "parts": {
        "A": ("Dm C Dm Am F C G Am",
              "D5:2 E5:1 C5:2 G4:1 A4:1 D5:1 F5:1 E5:3 F5:2 G5:1 E5:1.5 D5:.5 C5:1 D5:1 B4:1 G4:1 A4:3"),
        "B": ("F C Dm Am Bb F G A5",
              "A5:2 G5:1 G5:1 E5:2 F5:1.5 E5:.5 D5:1 C5:1 E5:2 D5:2 F5:1 C5:2 A4:1 B4:1 D5:1 G5:1 E5:3")}},
    # Courtyard and gardens: a bright walk.
    "castle": {"beat": 60 / 112, "bar": 4, "form": "A B A2 B2", "room": 0.24, "parts": {
        "A": ("G F C G G F C Dm",
              "G4:1 B4:.5 C5:.5 D5:1 B4:1 A4:1 C5:.5 D5:.5 C5:1 A4:1 E5:1 D5:.5 C5:.5 E5:1 G5:1 D5:3 B4:1 "
              "G4:1 B4:.5 C5:.5 D5:1 G5:1 F5:1 E5:.5 D5:.5 C5:1 A4:1 C5:1 E5:.5 D5:.5 C5:1 E5:1 D5:1 A4:1 D5:2"),
        "B": ("Am G F C Am G F G",
              "E5:1.5 D5:.5 C5:1 A4:1 D5:1.5 C5:.5 B4:1 G4:1 C5:1 F5:1 A5:1 G5:.5 F5:.5 E5:3 G5:1 "
              "A5:1.5 G5:.5 E5:1 C5:1 G5:1.5 F5:.5 D5:1 B4:1 A4:.5 C5:.5 F5:1 E5:1 D5:1 D5:3 -:1")}},
    # Crag and windmill valley: a journey in six-eight.
    "journey": {"beat": 60 / 204, "bar": 6, "form": "A B A2 B2", "room": 0.28, "parts": {
        "A": ("Dm Dm C C Bb C Dm Dm",
              "D5:2 E5:1 F5:2 E5:1 D5:2 A4:1 A4:3 C5:2 D5:1 E5:2 G5:1 E5:3 C5:3 "
              "F5:2 E5:1 D5:2 Bb4:1 E5:2 D5:1 C5:2 E5:1 D5:2 F5:1 A5:2 F5:1 D5:6"),
        "B": ("F C Gm Dm Bb F C Dm",
              "A5:3 F5:2 G5:1 G5:3 E5:3 Bb5:2 A5:1 G5:2 D5:1 F5:2 E5:1 D5:3 "
              "D5:2 F5:1 Bb5:2 A5:1 A5:2 G5:1 F5:2 C5:1 E5:2 F5:1 G5:2 E5:1 D5:6")}},
    # Ice, catacombs and gorge: slow and hollow.
    "deep": {"beat": 60 / 72, "bar": 4, "form": "A B", "room": 0.5, "parts": {
        "A": ("Em Em F Em Am Em F Em",
              "B4:2 C5:1 B4:1 G4:3 A4:1 A4:2 C5:1 A4:1 B4:4 E5:2 D5:1 C5:1 B4:2 G4:2 F4:1 A4:1 C5:1 A4:1 E4:4"),
        "B": ("C G Am Em F Dm Em Em",
              "G5:2 E5:2 D5:3 B4:1 C5:2 E5:2 B4:4 A4:1 C5:1 F5:2 D5:2 A4:2 B4:4 -:4")}},
    # Forge, black forest and citadel: the fight.
    "battle": {"beat": 60 / 132, "bar": 4, "form": "A B A2 B2", "room": 0.22, "parts": {
        "A": ("Am Am F G Am Am F E",
              "A4:1 A4:.5 B4:.5 C5:1 A4:1 E5:2 D5:1 C5:1 F5:1 E5:.5 D5:.5 C5:1 A4:1 B4:2 D5:2 "
              "A4:1 A4:.5 B4:.5 C5:1 E5:1 A5:2 G5:1 E5:1 F5:1.5 E5:.5 D5:1 C5:1 B4:2 E5:1 G#4:1"),
        "B": ("C G Dm Am F C E E",
              "G5:3 E5:1 D5:3 B4:1 F5:2 E5:1 D5:1 C5:3 A4:1 C5:1 F5:1 A5:2 G5:2 E5:2 B4:1 E5:1 G#5:1 E5:1 B4:4")}},
}


def tones(chord, low):
    """The chord's notes in Hz, stacked upwards from octave `low`."""
    out, floor = [], 0.0
    for name in CHORDS[chord].split():
        octave = low
        while pitch(name + str(octave)) <= floor:
            octave += 1
        floor = pitch(name + str(octave))
        out.append(floor)
    return out


class Loop:
    """A stereo loop: tails running over the end come back in at the start."""

    def __init__(self, length):
        self.size = int(round(length * RATE))
        self.dry = np.zeros((2, self.size))

    def add(self, at, sound, gain, pan=0.0):
        where = (int(at * RATE) + np.arange(len(sound))) % self.size
        for side, share in enumerate((np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4))):
            np.add.at(self.dry[side], where, sound * gain * share * 1.3)

    def finish(self, room):
        hall = np.zeros((2, self.size))
        t = seconds(2.2)
        for side in (0, 1):
            tail = band(rng.standard_normal(len(t)), 180, 4200) * np.exp(-t * 3.1) * np.minimum(1, t / 0.012)
            tail /= np.sqrt(np.sum(tail ** 2))
            hall[side, :len(tail)] = tail
        wet = np.fft.irfft(np.fft.rfft(self.dry) * np.fft.rfft(hall), self.size)
        return level(self.dry + wet * room, 0.80, 0.105)


def level(sound, peak, loud):
    """To a set loudness; the few higher peaks are rounded off, never clipped."""
    sound = sound * loud / np.sqrt(np.mean(sound ** 2))
    return np.tanh(sound / peak) * peak


def song(name):
    plan = SONGS[name]
    beat, bar = plan["beat"], plan["bar"]
    form = plan["form"].split()
    bars = sum(len(plan["parts"][part[0]][0].split()) for part in form)
    loop = Loop(bars * bar * beat)
    now = 0.0
    for part in form:
        chords, tune = plan["parts"][part[0]]
        chords = chords.split()
        full = part.endswith("2")
        assert abs(sum(float(n.split(":")[1]) for n in tune.split()) - len(chords) * bar) < 1e-6, (name, part)
        for index, chord in enumerate(chords):
            accompany(loop, name, chord, now + index * bar * beat, beat, bar, full, index)
        at = now
        for note in tune.split():
            key, count = note.split(":")
            length = float(count) * beat
            if key != "-":
                sing(loop, name, part, pitch(key), at + rng.uniform(0, 0.008), length)
            at += length
        now += len(chords) * bar * beat
    return loop.finish(plan["room"])


def sing(loop, name, part, hz, at, length):
    full, second = part.endswith("2"), part[0] == "B"
    if name == "battle":
        loop.add(at, horn(hz / 2, length * 0.92), 0.50, -0.15)
        if full:
            loop.add(at, strings(hz, length, 0.06), 0.55, 0.3)
    elif name == "deep":
        if second:
            loop.add(at, bell(hz, length), 0.42, 0.25)
        else:
            loop.add(at, flute(hz, length * 0.97), 0.42, -0.1)
    elif second != full: # The lead changes hands between the sections.
        loop.add(at, flute(hz, length * 0.95), 0.50, -0.12)
    else:
        loop.add(at, lute(hz, length, 1.25), 0.72, 0.18)
        if full:
            loop.add(at, flute(hz, length * 0.95), 0.30, -0.2)


def accompany(loop, name, chord, at, beat, bar, full, index):
    low, mid = tones(chord, 2), tones(chord, 3)
    whole = bar * beat

    def pluck(step, hz, gain):
        loop.add(at + step * beat + rng.uniform(0, 0.01), lute(hz, beat), gain * rng.uniform(0.88, 1.0), -0.35)

    if name == "menu":
        for step, hz in enumerate((low[0], mid[0], mid[1], mid[2], mid[1], mid[0])):
            pluck(step * 0.5, hz, 0.5 if step == 0 else 0.30)
        for hz in mid:
            loop.add(at, strings(hz, whole), 0.24 if full else 0.13, 0.35)
        if full:
            loop.add(at, drum(0.9), 0.30)
            loop.add(at + 2 * beat, tap(), 0.16, 0.3)
    elif name == "castle":
        for step, hz in enumerate((low[0], mid[1], mid[2], mid[1], low[2], mid[1], mid[2], mid[1])):
            pluck(step * 0.5, hz, 0.50 if step % 4 == 0 else 0.26)
        for step in range(bar):
            loop.add(at + step * beat, drum() if step % 2 == 0 else tap(), 0.36 if step % 2 == 0 else 0.30, 0.1)
            loop.add(at + (step + 0.5) * beat, shaker(), 0.22 if full else 0.13, 0.4)
        if full:
            for hz in mid:
                loop.add(at, strings(hz, whole), 0.17, 0.35)
    elif name == "journey":
        for step, hz in enumerate((low[0], mid[1], mid[2], low[2], mid[1], mid[2])):
            pluck(step, hz, 0.48 if step % 3 == 0 else 0.26)
        loop.add(at, drum(), 0.44)
        loop.add(at + 3 * beat, drum(1.25), 0.28, 0.1)
        for step in (2, 5):
            loop.add(at + step * beat, tap(), 0.24, 0.3)
        for hz in mid:
            loop.add(at, strings(hz, whole), 0.24 if full else 0.13, 0.35)
        if full:
            for step in range(6):
                loop.add(at + step * beat, shaker(), 0.24 if step % 3 == 0 else 0.13, 0.4)
    elif name == "deep":
        for hz in (low[0], low[2], mid[1]):
            loop.add(at, strings(hz, whole, 0.9), 0.30, 0.25 if hz == low[2] else -0.2)
        for step, hz in ((0, low[0]), (1.5, mid[0]), (3, mid[2])):
            pluck(step, hz, 0.30)
        if index % 2 == 0:
            loop.add(at, drum(0.62), 0.50)
    else:
        for step in range(8):
            hz = (low[0], low[0], low[2], low[0], mid[0], low[2], low[0], low[2])[step]
            loop.add(at + step * 0.5 * beat, strings(hz, beat * 0.28, 0.02)[:int(0.55 * RATE)], 0.70, 0.3)
        for step in (0, 1.5, 2, 3.5):
            loop.add(at + step * beat, drum(0.85 if step == 0 else 1.05), 0.58 if step == 0 else 0.38)
        for step in (1, 3):
            loop.add(at + step * beat, tap(), 0.46, 0.2)
        if index == 7:
            for step in range(4):
                loop.add(at + (3 + step * 0.25) * beat, drum(1.3), 0.26 + step * 0.05)
        if full:
            for hz in mid:
                loop.add(at, strings(hz, whole), 0.20, -0.35)


# --- air of the places: long loops -------------------------------------------

def slow(length, turns, low=0.0):
    """A smooth 0..1 wave that closes on itself, for gusts."""
    t = np.linspace(0, 1, int(length * RATE), endpoint=False)
    out = sum(np.sin(2 * np.pi * (n * t + rng.random())) / n for n in turns)
    out = (out - out.min()) / (out.max() - out.min())
    return low + (1 - low) * out


def air(name):
    if name == "saw": # The whirr of a trap's blade.
        turn = np.sin(2 * np.pi * 7 * seconds(2.0)) * 0.3 + 0.7
        whirr = (noise(2.0, 1800, 5200) + noise(2.0, 420, 700) * 0.9) * turn
        return level(np.stack([whirr, whirr]), 0.6, 0.09)
    length = 24.0
    loop = Loop(length)
    breeze = noise(length, 180, 700) * slow(length, (1, 2, 5), 0.25)
    if name == "birds":
        loop.add(0, breeze, 0.30)
        for _ in range(17):
            at, high, pan = rng.uniform(0, length), rng.uniform(2300, 4300), rng.uniform(-0.9, 0.9)
            for call in range(rng.integers(2, 6)):
                chirp = sweep(rng.uniform(0.05, 0.13), high, high * rng.uniform(0.72, 1.35), 0.8)
                loop.add(at + call * rng.uniform(0.11, 0.17), fade(chirp, 0.015, 0.03), rng.uniform(0.07, 0.17), pan)
    elif name == "wind":
        loop.add(0, noise(length, 120, 420) * slow(length, (1, 3, 4), 0.2), 0.62, -0.4)
        loop.add(0, noise(length, 480, 900) * slow(length, (2, 3, 7)) ** 2, 0.42, 0.4)
    elif name == "cave":
        loop.add(0, noise(length, 40, 160) * slow(length, (1, 2), 0.5), 0.42)
        for _ in range(13):
            hz = rng.uniform(900, 1900)
            drop = sweep(0.09, hz, hz * 1.5) * np.exp(-seconds(0.09) * 45)
            loop.add(rng.uniform(0, length), fade(drop), rng.uniform(0.15, 0.4), rng.uniform(-0.8, 0.8))
    elif name == "fire":
        loop.add(0, noise(length, 40, 230) * slow(length, (2, 5, 9), 0.5), 0.80)
        for _ in range(260):
            crack = noise(0.03, 900, 7000) * np.exp(-seconds(0.03) * rng.uniform(120, 400))
            loop.add(rng.uniform(0, length), fade(crack, 0.0005), rng.uniform(0.05, 0.55) ** 1.6, rng.uniform(-0.7, 0.7))
    else: # A dark wood: crickets, a far owl.
        loop.add(0, breeze, 0.34)
        for pan, hz in ((-0.6, 4100), (0.6, 4650)):
            for at in np.arange(0, length, 1.0):
                if rng.random() < 0.7:
                    t = seconds(0.42)
                    trill = np.sin(2 * np.pi * hz * t) * np.clip(np.sin(2 * np.pi * 24 * t), 0, 1)
                    loop.add(at + rng.uniform(0, 0.2), fade(trill, 0.08, 0.1), 0.055, pan)
        for at in (5.0, 17.5):
            for shift, size in ((0, 0.28), (0.75, 0.20), (1.05, 0.30)):
                loop.add(at + shift, flute(392 if shift else 370, 0.24 if shift < 1 else 0.6), size, 0.3)
    return level(loop.finish({"cave": 0.9, "night": 0.5}.get(name, 0.12)), 0.7, 0.055)


# --- effects: short, mono ----------------------------------------------------

def metal(length, tone, fall, body=1.0):
    t = seconds(length)
    out = np.zeros_like(t)
    for ratio, size in ((1, 1), (1.52, 0.8), (2.31, 0.7), (3.17, 0.5), (4.26, 0.4), (5.83, 0.25)):
        out += size * np.sin(2 * np.pi * tone * ratio * t + ratio) * np.exp(-t * fall * (0.7 + ratio * 0.35))
    spark = noise(length, 2500, 12000) * np.exp(-t * 70)
    return out * 0.22 * body + spark * 0.9


def whoosh(length, low, high):
    t = np.linspace(0, 1, int(length * RATE))
    out = noise(length, low, high)
    out = out * (1 - t) + noise(length, low * 1.8, high * 1.7) * t
    return out * np.sin(np.pi * t ** 0.7) ** 2


def thud(length, start, end, fall):
    return sweep(length, start, end, 0.5) * np.exp(-seconds(length) * fall)


def chime(names, gap, instrument=bell):
    return layer(*((index * gap, instrument(pitch(name), 0.5) * 0.7) for index, name in enumerate(names.split())))


def effects():
    out = {}
    for n in (1, 2, 3):
        shade = 0.88 + n * 0.08
        t = seconds(0.13)
        out["step_stone_%d" % n] = layer((0, thud(0.10, 170 * shade, 85, 48) * 0.7), (0, noise(0.13, 900 * shade, 4200) * np.exp(-t * 62) * 0.8))
        t = seconds(0.17)
        rustle = np.sin(np.pi * np.linspace(0, 1, len(t)) ** 0.5) ** 2
        out["step_grass_%d" % n] = layer((0, thud(0.10, 120 * shade, 65, 45) * 0.45), (0, noise(0.17, 1500 * shade, 6500) * rustle * 0.6))
        grain = np.repeat(rng.random(len(t) // 180 + 1), 180)[:len(t)] ** 2
        out["step_snow_%d" % n] = layer((0, thud(0.09, 130 * shade, 80, 50) * 0.35), (0, noise(0.17, 700 * shade, 3800) * rustle * grain * 1.6))
        out["swing_%d" % n] = whoosh(0.24 + n * 0.02, 420 * shade, 2300 * shade)
        out["hit_%d" % n] = layer((0, thud(0.20, 210 * shade, 62, 20)), (0, metal(0.32, 780 * shade, 13, 0.7) * 0.6))
    out["jump"] = layer((0, whoosh(0.22, 280, 1300) * 0.8), (0, fade(sweep(0.15, 210, 390), 0.01, 0.07) * 0.22))
    out["land"] = layer((0, thud(0.18, 130, 48, 24)), (0, noise(0.12, 500, 2600) * np.exp(-seconds(0.12) * 45) * 0.6))
    out["block"] = layer((0, thud(0.16, 260, 110, 26) * 0.7), (0, metal(0.62, 560, 6.0)))
    out["hurt"] = layer((0, thud(0.24, 180, 55, 15)), (0, noise(0.14, 300, 1800) * np.exp(-seconds(0.14) * 30) * 0.9))
    out["foe_down"] = layer((0, thud(0.34, 150, 40, 11)), (0.02, metal(0.5, 430, 9) * 0.55), (0.16, metal(0.4, 610, 12) * 0.30))
    out["heal"] = chime("G4 C5 E5 G5", 0.075)
    out["shield"] = layer((0, chime("D4 A4 D5", 0.05)), (0, metal(0.6, 520, 6) * 0.35))
    out["power"] = layer((0, whoosh(0.5, 200, 1700) * 0.9), (0.08, chime("E4 B4 E5", 0.06, horn) * 0.55))
    out["haste"] = chime("A4 C5 E5 A5 C6", 0.045)
    out["checkpoint"] = chime("C5 G5 E5", 0.13)
    out["star"] = chime("E5 B5", 0.05)
    out["click"] = layer((0, thud(0.06, 520, 300, 60) * 0.7), (0, noise(0.03, 1500, 6000) * np.exp(-seconds(0.03) * 190)))
    out["arrow"] = layer((0, lute(150, 0.05)[:int(0.25 * RATE)] * 0.8), (0.02, whoosh(0.30, 1100, 4200) * 0.7))
    out["spikes"] = layer((0, metal(0.34, 1250, 15) * 0.8), (0, whoosh(0.13, 1500, 6000) * 0.7))
    t = seconds(0.85)
    out["flame"] = noise(0.85, 70, 900) * np.minimum(1, t / 0.07) * np.exp(-t * 3.2) * (0.8 + 0.2 * np.sin(2 * np.pi * 17 * t))
    t = seconds(0.75)
    out["splash"] = layer((0, noise(0.75, 350, 4800) * np.minimum(1, t / 0.012) * np.exp(-t * 7)), (0.05, thud(0.25, 330, 90, 13) * 0.4),
                          *((0.18 + n * 0.07, fade(sweep(0.05, 500 + 170 * n, 950 + 190 * n), 0.01, 0.03) * 0.12) for n in range(5)))
    out["sizzle"] = layer((0, noise(1.0, 2600, 12000) * np.exp(-seconds(1.0) * 3.4)), (0, noise(1.0, 60, 400) * np.exp(-seconds(1.0) * 4)))
    peak = {"step": 0.42, "swing": 0.50, "click": 0.40, "jump": 0.50, "land": 0.55, "star": 0.55, "spikes": 0.45, "flame": 0.55, "arrow": 0.50}
    for name, sound in out.items():
        sound = fade(sound, 0.001, 0.02)
        out[name] = sound / np.max(np.abs(sound)) * peak.get(name.split("_")[0], 0.72)
    return out


def jingle(won):
    loop = Loop(5.0 if won else 4.6)
    if won:
        for at, key, length in ((0, "G4", .16), (.18, "G4", .16), (.36, "G4", .16), (.54, "C5", .5), (1.08, "B4", .24), (1.35, "C5", .24), (1.62, "D5", .24), (1.89, "E5", 1.5)):
            loop.add(at, horn(pitch(key), length), 0.55, -0.1)
            loop.add(at, horn(pitch(key) / 2, length), 0.30, 0.2)
        for at in (0.54, 1.89):
            loop.add(at, drum(0.8), 0.8)
        for step, key in enumerate("C5 E5 G5 C6".split()):
            loop.add(1.95 + step * 0.09, bell(pitch(key), 1), 0.35, 0.3)
        for key in "C3 G3 E4".split():
            loop.add(1.89, strings(pitch(key), 1.5, 0.05), 0.5)
    else:
        for at, key, length in ((0, "A4", .5), (.55, "G4", .5), (1.1, "F4", .5), (1.65, "D4", 1.5)):
            loop.add(at, flute(pitch(key), length), 0.6)
            loop.add(at, lute(pitch(key) / 2, length), 0.6, -0.3)
        for key in "D3 A3 F4".split():
            loop.add(1.65, strings(pitch(key), 1.3, 0.2), 0.5)
        loop.add(1.65, drum(0.6), 0.8)
    out = loop.finish(0.35)
    end = int(0.6 * RATE)
    out[:, -end:] *= np.linspace(1, 0, end) ** 2
    return out


def write_wav(path, sound):
    data = np.atleast_2d(sound)
    with wave.open(str(path), "wb") as file:
        file.setnchannels(len(data))
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((np.clip(data.T, -1, 1) * 32767).astype("<i2").tobytes())


def write_ogg(path, sound, quality):
    raw = path.with_suffix(".raw.wav")
    write_wav(raw, sound)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(raw), "-c:a", "libvorbis", "-q:a", str(quality),
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(path)], check=True)
    raw.unlink()


def main():
    global rng
    target = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/audio")
    wanted = sys.argv[2:]
    for folder in ("music", "air", "effects"):
        (target / folder).mkdir(parents=True, exist_ok=True)
    for name in SONGS:
        if wanted and name not in wanted:
            continue
        rng = np.random.default_rng(1207)
        write_ogg(target / "music" / (name + ".ogg"), song(name), 3)
    for won, name in ((True, "won"), (False, "lost")):
        if wanted and name not in wanted:
            continue
        rng = np.random.default_rng(1207)
        write_ogg(target / "music" / (name + ".ogg"), jingle(won), 3)
    for name in ("birds", "wind", "cave", "fire", "night", "saw"):
        if wanted and name not in wanted:
            continue
        rng = np.random.default_rng(1207)
        write_ogg(target / "air" / (name + ".ogg"), air(name), 1)
    rng = np.random.default_rng(1207)
    for name, sound in effects().items():
        if wanted and name not in wanted:
            continue
        write_wav(target / "effects" / (name + ".wav"), sound)


main()
