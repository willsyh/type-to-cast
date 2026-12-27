"""Meracik semua SFX game ke assets/sfx/*.ogg. Butuh numpy, scipy, dan ffmpeg.

Jalankan dari folder proyek: python tools/buat_sfx.py
"""

import subprocess
from pathlib import Path

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

SR = 44100
OUT = Path("assets/sfx")
rng = np.random.default_rng(7)


def t(d):
    return np.arange(int(SR * d)) / SR


def noise(d):
    return rng.standard_normal(int(SR * d))


def band(x, lo, hi):
    if lo <= 0:
        sos = butter(2, hi, "low", fs=SR, output="sos")
    elif hi >= SR / 2:
        sos = butter(2, lo, "high", fs=SR, output="sos")
    else:
        sos = butter(2, [lo, hi], "band", fs=SR, output="sos")
    return sosfilt(sos, x)


def sweep(d, f0, f1, curve=1.0):
    x = np.linspace(0, 1, int(SR * d)) ** curve
    return np.sin(2 * np.pi * np.cumsum(f0 * (f1 / f0) ** x) / SR)


def env(d, attack, decay):
    x = t(d)
    return np.minimum(1, x / max(attack, 1e-4)) * np.exp(-np.maximum(0, x - attack) / decay)


def swell(d, peak):
    """Naik sampai `peak` (0..1) lalu turun ke nol."""
    x = np.linspace(0, 1, int(SR * d))
    return np.where(x < peak, (x / peak) ** 2, ((1 - x) / (1 - peak)) ** 1.5)


def moving_band(x, lo0, lo1, width=2.5, blocks=48):
    """Noise dengan filter yang bergeser: dasar dari suara desiran."""
    out = np.zeros(len(x))
    hop = len(x) // blocks
    win = np.hanning(hop * 2)
    for i in range(blocks - 1):
        f = lo0 * (lo1 / lo0) ** (i / (blocks - 1))
        a = i * hop
        seg = x[a : a + hop * 2]
        out[a : a + len(seg)] += band(seg, f, min(f * width, SR / 2.1)) * win[: len(seg)]
    return out


def bell(f, d, decay, bright=1.0):
    """Lonceng kristal: harmonik tak selaras dengan peluruhan berbeda."""
    x = t(d)
    out = np.zeros(len(x))
    for ratio, amp, k in [(1, 1, 1), (2.01, 0.5, 0.7), (2.99, 0.3 * bright, 0.45), (4.17, 0.2 * bright, 0.3), (5.43, 0.12 * bright, 0.2)]:
        out += amp * np.sin(2 * np.pi * f * ratio * x) * np.exp(-x / (decay * k))
    return out * np.minimum(1, x / 0.002)


def mix(d, *layers):
    """layers: (sinyal, volume, waktu mulai)."""
    out = np.zeros(int(SR * d))
    for sig, vol, at in layers:
        a = int(at * SR)
        n = min(len(sig), len(out) - a)
        out[a : a + n] += sig[:n] * vol
    return out


def norm(x):
    return x / (np.max(np.abs(x)) + 1e-9)


def reverb(x, d=1.2, wet=0.25, dark=5000):
    ir = band(noise(d), 180, dark) * np.exp(-t(d) / (d * 0.28))
    ir /= np.sqrt(np.sum(ir**2))
    tail = fftconvolve(x, ir)
    return np.concatenate([x, np.zeros(len(tail) - len(x))]) * (1 - wet) + tail * wet


def crackle(d, rate, lo=1200, hi=9000):
    x = np.zeros(int(SR * d))
    for at in rng.integers(0, len(x), int(rate * d)):
        x[at] = rng.uniform(-1, 1)
    return band(x, lo, hi)


def boom(d, f0, f1, decay):
    return np.tanh(sweep(d, f0, f1, 0.35) * env(d, 0.003, decay) * 2.2)


def save(name, x, level=0.9, fade=0.05):
    x = x - np.mean(x)
    n = int(fade * SR)
    x[-n:] *= np.linspace(1, 0, n)
    x = np.tanh(norm(x) * 1.25)
    x = norm(x) * level
    raw = (x * 32767).astype("<i2").tobytes()
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "6", str(OUT / f"{name}.ogg")],
        input=raw,
        check=True,
    )
    print(f"{name:14s} {len(x) / SR:.2f} dtk")


OUT.mkdir(parents=True, exist_ok=True)

# Mengetik. Nada dasar C6; game menaikkan nadanya tiap huruf benar.
save("tik", reverb(mix(0.35, (bell(1046.5, 0.35, 0.12), 0.7, 0), (band(noise(0.02), 2500, 9000) * env(0.02, 0.001, 0.004), 0.35, 0)), 0.5, 0.18), 0.7)
save("salah", mix(0.3, (sweep(0.3, 170, 95) * env(0.3, 0.004, 0.08), 1, 0), (band(noise(0.1), 200, 1400) * env(0.1, 0.002, 0.03), 0.6, 0)), 0.8)
save("gagal", reverb(mix(0.9, (sweep(0.8, 520, 70) * env(0.8, 0.01, 0.25), 0.8, 0), (moving_band(noise(0.9), 3000, 250) * env(0.9, 0.02, 0.25), 1.2, 0)), 0.7, 0.2))
save("buka", reverb(mix(0.7, (moving_band(noise(0.6), 500, 4500) * swell(0.6, 0.6), 1, 0), (bell(523.25, 0.6, 0.25), 0.3, 0.1), (bell(784, 0.6, 0.25), 0.25, 0.18)), 0.9, 0.3), 0.7)
save("rapal", reverb(mix(1.0, *[(bell(f, 0.8, 0.35), 0.4, i * 0.035) for i, f in enumerate([523.25, 659.26, 784, 1046.5, 1318.5])], (moving_band(noise(0.5), 700, 6000) * swell(0.5, 0.3), 0.9, 0), (boom(0.5, 150, 55, 0.12), 0.5, 0)), 1.2, 0.3))

# Grimoire: kulit berderit, lembaran dibalik, lalu kilau.
save("grimoire", reverb(mix(1.2, (boom(0.25, 160, 70, 0.05), 0.6, 0), *[(band(noise(0.09), 1500 + i * 350, 8000) * swell(0.09, 0.4), 0.7, 0.06 + i * 0.055) for i in range(6)], (bell(784, 0.8, 0.3), 0.3, 0.38), (bell(1174.7, 0.8, 0.3), 0.25, 0.46)), 1.2, 0.3), 0.8)

# Api
save("ignis_lempar", reverb(mix(0.9, (moving_band(noise(0.9), 1400, 260) * swell(0.9, 0.12), 2, 0), (boom(0.4, 190, 60, 0.1), 0.6, 0), (crackle(0.9, 90) * env(0.9, 0.02, 0.4), 2.2, 0)), 0.8, 0.15))
save("ignis_ledak", reverb(mix(1.6, (boom(1.2, 130, 32, 0.32), 1, 0), (band(noise(1.4), 60, 2400) * env(1.4, 0.002, 0.22), 0.9, 0), (band(noise(0.05), 2500, 12000) * env(0.05, 0.001, 0.012), 0.5, 0), (crackle(1.6, 160) * env(1.6, 0.1, 0.5), 2.6, 0)), 1.6, 0.25))

# Es
save("es_lempar", reverb(mix(0.7, (moving_band(noise(0.6), 1800, 7000, 1.8) * swell(0.6, 0.15), 1.4, 0), (bell(1975, 0.6, 0.2), 0.3, 0), (bell(2637, 0.6, 0.18), 0.22, 0.03)), 1.0, 0.25))
save("es_pecah", reverb(mix(1.1, (band(noise(0.08), 3000, 14000) * env(0.08, 0.001, 0.02), 0.9, 0), (boom(0.3, 240, 80, 0.06), 0.5, 0), *[(bell(rng.uniform(1700, 5200), 0.7, rng.uniform(0.05, 0.22)), rng.uniform(0.12, 0.3), abs(rng.normal(0, 0.09))) for _ in range(18)]), 1.2, 0.3))

# Angin
save("angin", reverb(mix(1.5, (moving_band(noise(1.5), 180, 1300) * swell(1.5, 0.25), 1.6, 0), (moving_band(noise(1.2), 900, 3200, 1.5) * swell(1.2, 0.3), 0.7, 0.05), (boom(0.5, 95, 40, 0.15), 0.6, 0)), 1.0, 0.2))

# Bumi
save("duri", reverb(mix(0.9, (boom(0.6, 110, 38, 0.14), 1, 0), (band(noise(0.7), 120, 1500) * env(0.7, 0.003, 0.11), 1.1, 0), *[(band(noise(0.05), rng.uniform(300, 900), 3200) * env(0.05, 0.001, 0.014), 0.7, rng.uniform(0.04, 0.5)) for _ in range(9)]), 0.8, 0.15))

# Perisai dan penyembuh: akor yang mengembang.
def pad(freqs, d):
    x = t(d)
    out = sum(np.sin(2 * np.pi * f * x * (1 + det) + 0.4 * np.sin(2 * np.pi * 5 * x)) for f in freqs for det in (-0.003, 0, 0.003))
    return out / (3 * len(freqs)) * swell(d, 0.25)


save("perisai", reverb(mix(1.6, (pad([392, 587.3, 784, 1174.7], 1.5), 1.6, 0), (bell(1174.7, 1.2, 0.5), 0.5, 0), (boom(0.6, 180, 70, 0.18), 0.45, 0), (moving_band(noise(0.7), 800, 5000) * swell(0.7, 0.4), 0.5, 0)), 1.6, 0.35))
save("sembuh", reverb(mix(1.9, (pad([523.25, 659.26, 784], 1.8), 1.3, 0), *[(bell(f, 1.1, 0.45, 0.6), 0.38, i * 0.11) for i, f in enumerate([523.25, 659.26, 784, 987.8, 1046.5, 1318.5])]), 1.8, 0.4))

# Bayangan: desiran terbalik lalu hentakan.
rev = moving_band(noise(0.4), 300, 3500) * np.linspace(0, 1, int(SR * 0.4)) ** 3
save("kedip", reverb(mix(1.0, (rev, 1.6, 0), (boom(0.5, 210, 42, 0.12), 0.9, 0.36), (sweep(0.4, 900, 180) * env(0.4, 0.003, 0.1), 0.35, 0.36)), 1.0, 0.3))

# Petir: retakan tajam disusul gemuruh.
rumble = band(noise(2.6), 28, 220) * env(2.6, 0.08, 0.8) * (1 + 0.6 * np.sin(2 * np.pi * 7 * t(2.6)))

# Meteor
fall = moving_band(noise(1.6), 2200, 240) * np.linspace(0.05, 1, int(SR * 1.6)) ** 2

# Pembelah gunung: sabetan logam, robekan, lalu gemuruh panjang.

# Batu runtuh
save("runtuh", reverb(mix(1.7, (band(noise(1.5), 40, 700) * env(1.5, 0.03, 0.4), 1.3, 0), *[(band(noise(0.08), rng.uniform(150, 600), 2600) * env(0.08, 0.001, 0.022), rng.uniform(0.4, 1), abs(rng.normal(0.1, 0.4))) for _ in range(22)]), 1.0, 0.2))

# Naik level
save("naik_level", reverb(mix(2.2, *[(bell(f, 1.4, 0.6), 0.4, i * 0.09) for i, f in enumerate([523.25, 659.26, 784, 1046.5, 1318.5, 1568])], (pad([523.25, 784, 1046.5], 1.9), 1.2, 0.3), (boom(0.6, 130, 50, 0.18), 0.5, 0.45)), 2.0, 0.4))

# Penjaga Perak: paduan suara lembut dan lolongan yang naik lalu turun.
x = np.linspace(0, 1, int(SR * 1.5))
nada = 330 + 270 * np.sin(np.pi * np.minimum(1, x * 1.15)) ** 0.7
lolong = np.sin(2 * np.pi * np.cumsum(nada) / SR + 0.5 * np.sin(2 * np.pi * 5.5 * t(1.5))) * swell(1.5, 0.3)

# Naga Api: geraman rendah termodulasi di atas kobaran.
geram = np.tanh(3 * sweep(1.7, 62, 118, 0.6) * (1 + 0.7 * np.sin(2 * np.pi * 27 * t(1.7)))) * swell(1.7, 0.3)

# Seribu Pedang: satu tancapan logam; game memutarnya untuk tiap pedang.
save("pedang", reverb(mix(0.8, (band(noise(0.12), 3500, 14000) * swell(0.12, 0.7), 0.6, 0), *[(bell(f, 0.7, 0.18, 1.6), 0.35, 0.1) for f in (1480, 2217, 3136)], (boom(0.25, 200, 70, 0.05), 0.7, 0.1)), 0.8, 0.22))

# Zaman Es: hembusan dingin, retakan es merambat, lalu denting kristal.

# ---------------------------------------------------------------- lapisan mewah mantra premium


def paduan_suara(freqs, d, puncak=0.3):
    """Choir: gigi gergaji lembut lewat dua formant vokal "aah"."""
    x = t(d)
    out = np.zeros(len(x))
    for f in freqs:
        for det in (-0.006, -0.002, 0.003, 0.007):
            fase = 2 * np.pi * f * (1 + det) * x + 0.25 * np.sin(2 * np.pi * rng.uniform(4.5, 6) * x + rng.uniform(0, 6))
            out += sum(np.sin(k * fase) / k for k in range(1, 9))
    return norm(band(out, 550, 950) + 0.7 * band(out, 1000, 1500) + 0.5 * band(out, 80, 400)) * swell(d, puncak)


def sub(d, f0=70, f1=26):
    """Hentakan rendah berlapis harmonik supaya tetap terdengar di speaker HP."""
    x = sweep(d, f0, f1, 0.4) * env(d, 0.004, d * 0.35)
    return np.tanh(x * 3) * 0.8 + band(np.tanh(x * 9), 90, 420) * 0.5


def braam(f, d):
    """Terompet rendah ala film."""
    x = t(d)
    g = sum(np.sin(2 * np.pi * f * k * (1 + det) * x) / k**0.8 for k in range(1, 12) for det in (-0.004, 0.004))
    return norm(np.tanh(norm(g) * 2.5)) * swell(d, 0.12)


# Segel pembuka: akor misterius yang mengembang bersama kilau naik.
save("segel", reverb(mix(1.6, (paduan_suara([220, 329.6, 440], 1.4), 0.7, 0), (sub(0.7), 0.6, 0), (moving_band(noise(0.9), 400, 6000) * swell(0.9, 0.7), 0.8, 0), *[(bell(f, 0.9, 0.35), 0.2, 0.12 + i * 0.05) for i, f in enumerate([880, 1318.5, 1760, 2637])]), 2.2, 0.42), 0.8)

save("petir", reverb(mix(3.6, (band(noise(0.5), 700, 16000) * env(0.5, 0.0004, 0.07), 1.2, 0), *[(band(noise(0.06), 1200, 15000) * env(0.06, 0.0004, 0.012), rng.uniform(0.5, 0.9), a) for a in (0.05, 0.11, 0.19, 0.28, 0.37, 0.46)], (sub(1.6, 90, 24), 1.3, 0.01), (rumble, 3, 0.05), (paduan_suara([146.8, 220, 293.7], 2.2, 0.1), 0.35, 0.02)), 2.6, 0.32))

save("meteor_jatuh", mix(1.6, (fall, 1.8, 0), (sweep(1.6, 620, 110) * np.linspace(0, 1, int(SR * 1.6)) ** 2, 0.3, 0), (paduan_suara([110, 164.8, 220], 1.6, 0.95), 0.6, 0), (band(noise(1.6), 30, 130) * np.linspace(0, 1, int(SR * 1.6)) ** 2, 1.8, 0)))
save("meteor_ledak", reverb(mix(3.8, (sub(2.6, 95, 20), 1.6, 0), (braam(55, 2.4), 0.55, 0.05), (band(noise(3.0), 35, 1700) * env(3.0, 0.002, 0.5), 1.2, 0), (band(noise(0.1), 2000, 15000) * env(0.1, 0.0005, 0.025), 0.8, 0), (crackle(3.6, 130) * env(3.6, 0.15, 1.1), 2.6, 0), *[(boom(0.35, rng.uniform(80, 170), 42, 0.06), 0.4, rng.uniform(0.3, 2.0)) for _ in range(10)]), 2.8, 0.32))

save("belah", reverb(mix(3.8, (band(noise(0.3), 2500, 15000) * env(0.3, 0.0005, 0.07), 1, 0), *[(bell(f, 2.0, 0.8, 1.6), 0.26, 0) for f in (587.3, 880, 1174.7, 1760, 2349)], (moving_band(noise(1.5), 6000, 180) * swell(1.5, 0.15), 1.8, 0.02), (sub(2.8, 100, 20), 1.5, 0.1), (braam(49, 2.6), 0.6, 0.12), (paduan_suara([196, 293.7, 392], 2.4, 0.15), 0.45, 0.05), (band(noise(3.4), 30, 420) * env(3.4, 0.25, 1.0), 2.2, 0.12), (crackle(3.6, 150, 500, 5000) * env(3.6, 0.3, 1.1), 2.4, 0.1)), 2.8, 0.34))

save("beku", reverb(mix(2.9, (moving_band(noise(1.7), 6000, 800, 1.8) * swell(1.7, 0.2), 1.2, 0), (sub(1.2, 110, 30), 1.0, 0.45), (paduan_suara([329.6, 493.9, 659.3], 2.2, 0.35), 0.5, 0.1), *[(band(noise(0.04), 2200, 13000) * env(0.04, 0.0005, 0.009), rng.uniform(0.3, 0.8), 0.4 + abs(rng.normal(0, 0.3))) for _ in range(30)], *[(bell(rng.choice([1318.5, 1760, 1975.5, 2637, 3520]), 1.4, rng.uniform(0.2, 0.5)), 0.2, 0.45 + i * 0.05) for i in range(16)]), 2.4, 0.4))

save("serigala", reverb(mix(2.3, (lolong, 0.6, 0), (paduan_suara([293.7, 440, 587.3], 2.0, 0.3), 0.7, 0), (sub(0.6, 80, 35), 0.6, 0), *[(bell(f, 1.2, 0.5), 0.2, i * 0.08) for i, f in enumerate([1174.7, 1760, 2349])], (moving_band(noise(1.2), 500, 4500) * swell(1.2, 0.3), 0.7, 0), *[(boom(0.12, 130, 60, 0.03), 0.35, 0.25 + i * 0.2) for i in range(7)]), 2.4, 0.42))

save("naga", reverb(mix(2.6, (band(geram, 60, 1800), 1.4, 0), (braam(41.2, 2.0), 0.7, 0), (sub(1.0, 85, 28), 0.8, 0), (moving_band(noise(2.3), 300, 2200) * swell(2.3, 0.25), 1.4, 0), (crackle(2.3, 150) * swell(2.3, 0.3), 2.2, 0)), 1.8, 0.27))

# Pedang raksasa penutup.
save("pedang_besar", reverb(mix(2.6, (sub(1.6, 110, 26), 1.3, 0), (band(noise(0.2), 2500, 15000) * env(0.2, 0.0005, 0.04), 0.9, 0), *[(bell(f, 2.2, 0.9, 1.7), 0.32, 0) for f in (440, 659.3, 987.8, 1480)], (paduan_suara([220, 329.6, 440, 659.3], 2.2, 0.12), 0.55, 0), (crackle(1.5, 100, 500, 5000) * env(1.5, 0.05, 0.4), 1.6, 0.03)), 2.6, 0.36))

# Busur Iblis: tali berderit menegang dengan bisikan paduan suara, lalu lepas seperti cambuk.
derit = band(np.tanh(4 * sweep(0.9, 70, 190, 1.4) * (1 + np.sin(2 * np.pi * 38 * t(0.9)))), 150, 2600) * np.linspace(0.1, 1, int(SR * 0.9))
save("busur", reverb(mix(1.1, (derit, 0.5, 0), (paduan_suara([138.6, 207.7, 277.2, 293.7], 1.0, 0.9), 0.8, 0), (moving_band(noise(0.9), 300, 5000) * np.linspace(0, 1, int(SR * 0.9)) ** 2, 0.9, 0), (sub(0.6, 60, 32), 0.6, 0)), 1.6, 0.35))
save("busur_lepas", reverb(mix(1.6, (band(noise(0.15), 1800, 15000) * env(0.15, 0.0004, 0.03), 1.1, 0), (sweep(0.5, 420, 60, 0.4) * env(0.5, 0.001, 0.12), 0.8, 0), (sub(1.0, 110, 30), 1.1, 0), (moving_band(noise(1.0), 6000, 500) * env(1.0, 0.01, 0.3), 1.3, 0), (bell(277.2, 1.2, 0.4, 1.8), 0.3, 0)), 1.8, 0.3))

# Cincin Pelahap: isapan yang makin kencang, denyut jantung, dan geraman.
D = 2.4
isap = moving_band(noise(D), 180, 4200, 2.2) * np.linspace(0.15, 1, int(SR * D)) ** 1.6
save("pelahap", mix(D + 0.1, (isap, 1.6, 0), (braam(36.7, D), 0.6, 0), (paduan_suara([110, 116.5, 164.8], D, 0.9), 0.6, 0), (band(geram, 60, 900), 0.6, 0.4), *[(boom(0.3, 75, 38, 0.08), 0.9, i * 0.4 + j) for i in range(6) for j in (0, 0.13)]))
