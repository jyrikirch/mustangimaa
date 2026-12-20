"""Synthesises Mustangimaa's sounds and music into assets/audio/*.ogg (CC0, made for this project).

Hooves on grass, sand and wood, a neigh and a snort, stable and bird ambience, and two short acoustic-guitar loops
(Karplus-Strong plucked strings). Python's standard library writes 16-bit WAV files; VLC turns them into Ogg Vorbis,
the format Godot loads (Godot cannot import WAV as Ogg, and the project ships no encoder of its own).

Usage: python tools/audio/make_sounds.py   (needs VLC in its default folder, see VLC below)
These are stand-ins for the recorded sounds FR-020 asks for; a recorded file with the same name replaces one.
"""
import math
import os
import random
import struct
import subprocess
import tempfile
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "audio")
RATE = 22050
VLC = r"C:\Program Files\VideoLAN\VLC\vlc.exe"   # fixed tool path; nothing from the command line reaches run()
rng = random.Random(7)


def silence(seconds):
    return [0.0] * int(seconds * RATE)


def mix(base, add, at, gain=1.0):
    start = int(at * RATE)
    if len(base) < start + len(add):
        base.extend([0.0] * (start + len(add) - len(base)))
    for i, v in enumerate(add):
        base[start + i] += v * gain
    return base


def lowpass(samples, k):
    out, y = [], 0.0
    for s in samples:
        y += k * (s - y)
        out.append(y)
    return out


def noise(seconds):
    return [rng.uniform(-1, 1) for _ in range(int(seconds * RATE))]


def envelope(samples, attack, decay):
    n = len(samples)
    a = max(1, int(attack * RATE))
    return [s * min(1.0, i / a) * math.exp(-decay * i / RATE) for i, s in enumerate(samples)]


def clop(surface):
    """One hoof beat: a short knock (wood), a dull thud (grass) or a soft crunch (sand)."""
    if surface == "wood":
        tone = [math.sin(2 * math.pi * 420 * i / RATE) for i in range(int(0.12 * RATE))]
        return envelope([t * 0.7 + n * 0.3 for t, n in zip(tone, noise(0.12))], 0.001, 45)
    if surface == "sand":
        return envelope(lowpass(noise(0.16), 0.35), 0.004, 28)
    thud = [math.sin(2 * math.pi * 110 * i / RATE) for i in range(int(0.14 * RATE))]
    return envelope([t * 0.6 + n * 0.4 for t, n in zip(thud, lowpass(noise(0.14), 0.15))], 0.002, 35)


def hooves(surface):
    """Two seconds of a four-beat walk; the game speeds it up for trot and canter (pitch and tempo)."""
    out = silence(2.0)
    for beat in range(8):
        mix(out, clop(surface), beat * 0.25 + rng.uniform(-0.01, 0.01), 0.8 if beat % 2 else 1.0)
    return out[: int(2.0 * RATE)]


def neigh():
    out = []
    n = int(1.3 * RATE)
    phase = 0.0
    for i in range(n):
        t = i / RATE
        f = 520 + 380 * math.sin(2 * math.pi * 1.1 * t) * math.exp(-t) + 40 * math.sin(2 * math.pi * 11 * t)
        phase += 2 * math.pi * f / RATE
        out.append(math.sin(phase) * 0.5 + math.sin(phase * 2) * 0.2 + math.sin(phase * 3) * 0.1)
    return envelope(out, 0.06, 1.8)


def snort():
    return envelope(lowpass(noise(0.5), 0.25), 0.02, 7)


def birds():
    out = silence(8.0)
    for _ in range(14):
        start = rng.uniform(0, 7.5)
        f0 = rng.uniform(2500, 4200)
        chirp = [math.sin(2 * math.pi * (f0 + 900 * math.sin(40 * i / RATE)) * i / RATE) for i in range(int(0.12 * RATE))]
        mix(out, envelope(chirp, 0.01, 20), start, 0.25)
    breeze = lowpass(noise(8.0), 0.02)
    return [a + b * 0.3 for a, b in zip(out, breeze)][: int(8.0 * RATE)]


def stable():
    out = [s * 0.25 for s in lowpass(noise(8.0), 0.015)]
    for t in (1.5, 5.2):
        mix(out, clop("wood"), t, 0.25)
    return out[: int(8.0 * RATE)]


def pluck(freq, seconds, gain=0.5):
    """Karplus-Strong plucked string: a guitar-like tone."""
    period = max(2, int(RATE / freq))
    buf = [rng.uniform(-1, 1) for _ in range(period)]
    out = []
    for i in range(int(seconds * RATE)):
        v = buf[i % period]
        nxt = buf[(i + 1) % period]
        buf[i % period] = 0.996 * 0.5 * (v + nxt)
        out.append(v * gain)
    return out


NOTE = {"C3": 130.81, "D3": 146.83, "E3": 164.81, "F3": 174.61, "G3": 196.00, "A3": 220.00, "B3": 246.94,
        "C4": 261.63, "D4": 293.66, "E4": 329.63, "F4": 349.23, "G4": 392.00, "A4": 440.00}


def song(chords, beat, bars):
    out = silence(beat * 4 * bars + 1.0)
    for bar in range(bars):
        chord = chords[bar % len(chords)]
        for step in range(8):
            note = chord[[0, 1, 2, 1, 3, 1, 2, 1][step] % len(chord)]
            mix(out, pluck(NOTE[note], 1.2), bar * beat * 4 + step * beat / 2, 0.45)
    return out[: int(beat * 4 * bars * RATE)]


def write(name, samples):
    peak = max(1e-6, max(abs(s) for s in samples))
    data = b"".join(struct.pack("<h", int(max(-1, min(1, s / peak * 0.8)) * 32767)) for s in samples)
    tmp = os.path.join(tempfile.gettempdir(), "mustangimaa_%s.wav" % name)
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data)
    dst = os.path.join(OUT, name + ".ogg")
    sout = "#transcode{acodec=vorb,ab=64,channels=1,samplerate=%d}:std{access=file,mux=ogg,dst='%s'}" % (RATE, dst)
    subprocess.run([VLC, "-I", "dummy", tmp, "--sout", sout, "vlc://quit"], check=True)
    os.remove(tmp)
    print("wrote", os.path.relpath(dst, ROOT))


def main():
    os.makedirs(OUT, exist_ok=True)
    for surface in ("grass", "sand", "wood"):
        write("hoof_" + surface, hooves(surface))
    write("neigh", neigh())
    write("snort", snort())
    write("amb_birds", birds())
    write("amb_stall", stable())
    write("music_farm", song([["C3", "E3", "G3", "C4"], ["A3", "C4", "E4", "A4"], ["F3", "A3", "C4", "F4"],
                              ["G3", "B3", "D4", "G4"]], 0.6, 8))
    write("music_ride", song([["D3", "A3", "D4", "F4"], ["C3", "G3", "C4", "E4"], ["B3", "D4", "G4", "B3"],
                              ["A3", "E4", "A4", "C4"]], 0.42, 8))


if __name__ == "__main__":
    main()
