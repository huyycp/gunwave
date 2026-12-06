#!/usr/bin/env python3
"""Generates original 16-bit PCM mono pixel-style combat SFX assets."""

import math
import os
import random
import struct
import wave

SAMPLE_RATE = 22050
OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")


def write_wav(filename: str, samples: list[float]) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, filename)
    with wave.open(path, "w") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for sample in samples:
            clamped = max(-1.0, min(1.0, sample))
            frames.extend(struct.pack("<h", int(clamped * 32767)))
        wav.writeframes(bytes(frames))


def gen_swing() -> list[float]:
    rng = random.Random(101)
    duration = 0.085
    n = int(SAMPLE_RATE * duration)
    out = []
    lp = 0.0
    for i in range(n):
        t = i / n
        env = math.sin(math.pi * t) ** 1.4
        noise = rng.uniform(-1.0, 1.0)
        lp = lp * 0.68 + noise * 0.32
        whoosh = math.sin(2 * math.pi * (420 - 240 * t) * (i / SAMPLE_RATE)) * 0.25
        out.append((lp * 0.75 + whoosh) * env * 0.55)
    return out


def gen_hit_light() -> list[float]:
    rng = random.Random(202)
    duration = 0.10
    n = int(SAMPLE_RATE * duration)
    out = []
    for i in range(n):
        t = i / n
        sec = i / SAMPLE_RATE
        env = math.exp(-18.0 * t)
        freq = 360 * math.exp(-5.0 * t) + 110
        tone = 1.0 if math.sin(2 * math.pi * freq * sec) >= 0 else -1.0
        snap = rng.uniform(-1.0, 1.0) * math.exp(-32.0 * t)
        out.append((tone * 0.55 + snap * 0.45) * env * 0.65)
    return out


def gen_hit_heavy() -> list[float]:
    rng = random.Random(303)
    duration = 0.16
    n = int(SAMPLE_RATE * duration)
    out = []
    for i in range(n):
        t = i / n
        sec = i / SAMPLE_RATE
        env = math.exp(-11.0 * t)
        freq = 220 * math.exp(-6.0 * t) + 58
        square = 1.0 if math.sin(2 * math.pi * freq * sec) >= 0 else -1.0
        sub = math.sin(2 * math.pi * (freq * 0.5) * sec)
        crunch = rng.uniform(-1.0, 1.0) * math.exp(-20.0 * t)
        out.append((square * 0.45 + sub * 0.45 + crunch * 0.40) * env * 0.75)
    return out


def gen_hero_hurt() -> list[float]:
    rng = random.Random(404)
    duration = 0.14
    n = int(SAMPLE_RATE * duration)
    out = []
    for i in range(n):
        t = i / n
        sec = i / SAMPLE_RATE
        env = math.exp(-12.0 * t)
        freq = 180 - 95 * t
        saw = 2.0 * ((freq * sec) % 1.0) - 1.0
        thud = rng.uniform(-1.0, 1.0) * math.exp(-26.0 * t)
        out.append((saw * 0.6 + thud * 0.4) * env * 0.7)
    return out


if __name__ == "__main__":
    write_wav("swing.wav", gen_swing())
    write_wav("hit_light.wav", gen_hit_light())
    write_wav("hit_heavy.wav", gen_hit_heavy())
    write_wav("hero_hurt.wav", gen_hero_hurt())
    print("Generated combat SFX in", OUT_DIR)
