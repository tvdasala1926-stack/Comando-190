#!/usr/bin/env python3
"""Gera os sons originais do jogo (sirene, buzina, motor, briga, rádio) e a música.

Uso: python3 tools/gen_audio.py   (precisa de numpy, scipy e ffmpeg com libvorbis)
Tudo é sintetizado aqui: não usa gravações de terceiros.
"""
import os
import subprocess
import tempfile
import wave

import numpy as np
from scipy.signal import butter, lfilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sfx")
SR = 44100
rng = np.random.default_rng(190)


def t_axis(sec, sr=SR):
    return np.arange(int(sec * sr)) / sr


def lp(x, hz, sr=SR, order=2):
    b, a = butter(order, hz / (sr / 2), "low")
    return lfilter(b, a, x)


def hp(x, hz, sr=SR, order=2):
    b, a = butter(order, hz / (sr / 2), "high")
    return lfilter(b, a, x)


def bp(x, lo, hi, sr=SR, order=2):
    b, a = butter(order, [lo / (sr / 2), hi / (sr / 2)], "band")
    return lfilter(b, a, x)


def env(n, a=0.005, r=0.05, sr=SR):
    e = np.ones(n)
    na, nr = int(a * sr), int(r * sr)
    if na:
        e[:na] = np.linspace(0, 1, na)
    if nr:
        e[-nr:] *= np.linspace(1, 0, nr)
    return e


def osc_phase(freq, sr=SR):
    return 2 * np.pi * np.cumsum(freq) / sr


def saw(ph):
    return 2 * ((ph / (2 * np.pi)) % 1.0) - 1


def square(ph, duty=0.5):
    return np.where(((ph / (2 * np.pi)) % 1.0) < duty, 1.0, -1.0)


def norm(x, peak=0.9):
    m = np.max(np.abs(x)) or 1
    return x / m * peak


def save(name, x, sr=SR, stereo=False, q=3):
    x = np.clip(x, -1, 1)
    with tempfile.TemporaryDirectory() as td:
        w = os.path.join(td, "a.wav")
        with wave.open(w, "wb") as f:
            f.setnchannels(2 if stereo else 1)
            f.setsampwidth(2)
            f.setframerate(sr)
            data = (x.T if stereo else x)
            f.writeframes((data * 32767).astype("<i2").tobytes())
        out = os.path.join(OUT, name + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", str(q), out], check=True)
    print(name, os.path.getsize(out) // 1024, "KB")


# ---------------- Efeitos ----------------

def siren():
    t = t_axis(2.4)
    # Sirene "wail": sobe e desce.
    f = 750 + 550 * (0.5 - 0.5 * np.cos(2 * np.pi * t / 2.4))
    ph = osc_phase(f)
    x = 0.6 * square(ph, 0.5) + 0.4 * saw(ph * 1.003)
    x = lp(x, 3200)
    return norm(x * env(len(t), 0.05, 0.15), 0.7)


def horn():
    t = t_axis(0.45)
    x = 0
    for f in (392, 494):
        ph = osc_phase(np.full(len(t), f))
        x = x + square(ph, 0.4)
    x = lp(x, 2200)
    return norm(x * env(len(t), 0.01, 0.06), 0.7)


def engine():
    # Motor/trânsito ao fundo, em loop sem emenda (2 s).
    t = t_axis(2.0)
    f = 48 + 4 * np.sin(2 * np.pi * t * 1.5)
    ph = osc_phase(f)
    x = saw(ph) + 0.5 * saw(ph * 2.01)
    x = lp(x, 260) + 0.25 * lp(rng.standard_normal(len(t)), 400)
    x = norm(x, 0.5)
    n = int(0.05 * SR)  # cruza o fim com o começo
    x[:n] = x[:n] * np.linspace(0, 1, n) + x[-n:] * np.linspace(1, 0, n)
    return x[:-n]


def crowd():
    # Gritaria de briga: vozes "ahh/ehh" desafinadas + barulho.
    t = t_axis(2.2)
    x = np.zeros(len(t))
    for i in range(9):
        start = rng.uniform(0, 1.6)
        dur = rng.uniform(0.25, 0.6)
        s, e = int(start * SR), int((start + dur) * SR)
        tt = t[: e - s]
        f0 = rng.uniform(160, 320) * (1 + 0.25 * np.sin(2 * np.pi * tt * rng.uniform(3, 7)))
        ph = osc_phase(f0)
        v = saw(ph)
        formant = rng.choice([700, 900, 500])
        v = bp(v, formant * 0.7, formant * 1.5) + 0.5 * bp(v, 2200, 2900)
        x[s:e] += v * env(len(v), 0.03, 0.1)
    x += 0.15 * bp(rng.standard_normal(len(t)), 300, 2500)
    return norm(x * env(len(t), 0.05, 0.3), 0.75)


def radio():
    # Bipe de rádio + chiado.
    t = t_axis(0.55)
    x = np.zeros(len(t))
    for k, f in enumerate((1200, 1600)):
        s, e = int(k * 0.11 * SR), int((k * 0.11 + 0.09) * SR)
        ph = osc_phase(np.full(e - s, f))
        x[s:e] += np.sin(ph) * env(e - s, 0.004, 0.02)
    s = int(0.24 * SR)
    x[s:] += 0.35 * bp(rng.standard_normal(len(t) - s), 1500, 4000) * env(len(t) - s, 0.01, 0.2)
    return norm(x, 0.7)


def rain():
    # Chuva em loop (3 s): chiado filtrado + gotas.
    t = t_axis(3.0)
    x = 0.6 * bp(rng.standard_normal(len(t)), 800, 6000)
    for _ in range(120):
        s = rng.integers(0, len(t) - 2000)
        d = np.arange(1500) / SR
        x[s:s + 1500] += 0.5 * np.sin(2 * np.pi * rng.uniform(1500, 4000) * d) * np.exp(-d * 120)
    x = norm(x, 0.5)
    n = int(0.08 * SR)
    x[:n] = x[:n] * np.linspace(0, 1, n) + x[-n:] * np.linspace(1, 0, n)
    return x[:-n]


def bark():
    # Dois latidos de cão.
    out = []
    for k in range(2):
        t = t_axis(0.18)
        f0 = 520 * np.exp(-t * 6) + 180
        ph = osc_phase(f0)
        v = saw(ph) + 0.6 * square(ph * 1.5, 0.4)
        v = bp(v, 300, 2200) + 0.25 * bp(rng.standard_normal(len(t)), 500, 3000)
        out.append(v * env(len(t), 0.005, 0.08))
        out.append(np.zeros(int(0.09 * SR)))
    return norm(np.concatenate(out), 0.8)


# ---------------- Música ----------------

NOTE = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}


def hz(name, octave):
    return 440.0 * 2 ** ((NOTE[name] + 12 * (octave - 4) - 9) / 12)


CHORDS = {
    "Am": ["A", "C", "E"], "F": ["F", "A", "C"], "C": ["C", "E", "G"], "G": ["G", "B", "D"],
    "Em": ["E", "G", "B"], "Dm": ["D", "F", "A"],
}


def music():
    bpm = 116
    beat = 60 / bpm
    prog_a = ["Am", "F", "C", "G"] * 2
    prog_b = ["F", "G", "Em", "Am", "Dm", "F", "G", "G"]
    prog = prog_a + prog_b + prog_a + prog_b
    bars = len(prog)
    total = bars * 4 * beat
    n = int(total * SR)
    L = np.zeros(n)
    R = np.zeros(n)

    def add(sig, start, pan=0.0, gain=1.0):
        s = int(start * SR)
        e = min(n, s + len(sig))
        sig = sig[: e - s] * gain
        L[s:e] += sig * (1 - max(0, pan))
        R[s:e] += sig * (1 + min(0, pan))

    def tone(f, dur, kind="saw", a=0.005, r=0.08, cutoff=3000):
        t = t_axis(dur)
        ph = osc_phase(np.full(len(t), f))
        if kind == "saw":
            x = saw(ph) + saw(ph * 1.004)
        elif kind == "square":
            x = square(ph, 0.3)
        else:
            x = np.sin(ph)
        x = lp(x, cutoff)
        return x * env(len(t), a, r)

    def kick():
        t = t_axis(0.25)
        f = 50 + 110 * np.exp(-t * 30)
        return np.sin(osc_phase(f)) * np.exp(-t * 14)

    def snare():
        t = t_axis(0.18)
        return (0.7 * hp(rng.standard_normal(len(t)), 1500) + 0.3 * np.sin(osc_phase(np.full(len(t), 190)))) * np.exp(-t * 22)

    def hat():
        t = t_axis(0.05)
        return hp(rng.standard_normal(len(t)), 7000) * np.exp(-t * 80)

    kk, sn, hh = kick(), snare(), hat()
    for bar, ch in enumerate(prog):
        t0 = bar * 4 * beat
        notes = CHORDS[ch]
        root = notes[0]
        second_half = bar >= len(prog_a) + len(prog_b)
        # Pad
        for nm in notes:
            add(tone(hz(nm, 3), 4 * beat, "saw", 0.2, 0.4, 1400), t0, rng.uniform(-0.4, 0.4), 0.05)
        # Baixo em colcheias
        for i in range(8):
            f = hz(root, 2) * (2 if i % 4 == 3 else 1)
            add(tone(f, beat / 2 * 0.9, "saw", 0.003, 0.05, 600), t0 + i * beat / 2, 0, 0.16)
        # Arpejo em semicolcheias (só nas partes A e na volta)
        arp = [hz(notes[0], 4), hz(notes[1], 4), hz(notes[2], 4), hz(notes[1], 5 if notes[1] < notes[0] else 4)]
        if bar % 8 >= 2 or second_half:
            for i in range(16):
                add(tone(arp[i % 4], beat / 4 * 0.8, "square", 0.002, 0.04, 2600), t0 + i * beat / 4, 0.35 if i % 2 else -0.35, 0.045)
        # Melodia simples na parte B
        if prog[bar] in ("F", "G", "Em", "Dm") and bar >= len(prog_a):
            mel = [hz(notes[2], 5), hz(notes[1], 5), hz(notes[0], 5), hz(notes[1], 5)]
            for i, f in enumerate(mel):
                add(tone(f, beat * 0.9, "sine", 0.01, 0.2, 5000), t0 + i * beat, 0.1, 0.09)
        # Bateria
        for i in range(4):
            add(kk, t0 + i * beat, 0, 0.5 if i in (0, 2) else 0.0)
            if i in (1, 3):
                add(sn, t0 + i * beat, 0, 0.22)
            add(hh, t0 + i * beat + beat / 2, 0.2, 0.08)
            add(hh, t0 + i * beat, -0.2, 0.05)
        if bar % 4 == 3:
            for k in range(4):
                add(sn, t0 + 3 * beat + k * beat / 4, 0, 0.12 + 0.03 * k)

    st = np.vstack([L, R])
    st = st / np.max(np.abs(st)) * 0.8
    return st


def main():
    os.makedirs(OUT, exist_ok=True)
    save("siren", siren())
    save("horn", horn())
    save("engine", engine())
    save("crowd", crowd())
    save("radio", radio())
    save("rain", rain())
    save("bark", bark())
    if not os.environ.get("SKIP_MUSIC"):
        save("music", music(), stereo=True, q=3)


if __name__ == "__main__":
    main()
