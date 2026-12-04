#!/usr/bin/env python3
"""plinkfx 가 만든 마른 소리에 '돌로 지은 방'의 울림과 무게를 입힌다. (numpy 필요)
   python3 post.py in.wav out.wav <방 이름>
방마다: 잔향 길이(초), 울림 양(dB), 낮은 음 보강(dB), 높은 음 깎기(dB)."""
import sys, wave
import numpy as np

ROOMS = {  # rt60, wet dB, low shelf dB, high shelf dB
    "ui":         (0.5, -18, 0, -2),
    "bell":       (1.0, -12, 0, -1),
    "air":        (0.7, -17, 0, -3),
    "air_big":    (1.1, -13, 1, -3),
    "impact":     (0.7, -16, 1, -2),
    "impact_big": (1.3, -12, 2, -2),
    "hall":       (2.6, -8,  1, -2),
}
SR = 48000

def shelf(x, low_db, high_db, f_low=140.0, f_high=6000.0):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    lo = 1 / (1 + (f / f_low) ** 2); hi = 1 - 1 / (1 + (f / f_high) ** 2)
    g = 10 ** ((low_db * lo + high_db * hi) / 20)
    g[f < 25] *= (f[f < 25] / 25) ** 2          # 들리지 않는 초저음 제거
    return np.fft.irfft(X * g, len(x))

def impulse(rt):
    rng = np.random.default_rng(7)
    n = int(SR * rt * 1.2); t = np.arange(n) / SR
    def band(fc, rt_b):
        X = np.fft.rfft(rng.standard_normal(n)); f = np.fft.rfftfreq(n, 1 / SR)
        X *= 1 / (1 + (f / fc) ** 4) ** 0.5 * (f > 120)
        return np.fft.irfft(X, n) * np.exp(-6.9 * t / rt_b)
    tail = band(1100, rt) + 0.6 * band(4500, rt * 0.55)   # 높은 음이 먼저 사라지는 돌 방
    tail *= np.minimum(1, t / 0.02)
    ir = np.zeros(n + int(0.012 * SR))
    ir[int(0.012 * SR):] = tail / np.sqrt(np.sum(tail ** 2))
    for ms, g in ((7, .35), (13, -.28), (21, .22), (34, -.16)):   # 가까운 벽의 첫 반사
        ir[int(ms / 1000 * SR)] += g
    return ir

def main(src, dst, room):
    rt, wet_db, low_db, high_db = ROOMS[room]
    with wave.open(src) as w:
        assert w.getframerate() == SR and w.getsampwidth() == 2
        x = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(float) / 32768
        if w.getnchannels() == 2: x = x.reshape(-1, 2).mean(1)
    x = shelf(x, low_db, high_db)
    wet = np.convolve(x, impulse(rt))
    y = np.zeros(len(wet)); y[:len(x)] = x
    y += wet * 10 ** (wet_db / 20)
    y = np.tanh(y * 1.5) / 1.5                    # 살짝 눌러 두껍게
    env = np.abs(y); last = np.nonzero(env > 10 ** (-58 / 20))[0]
    y = y[:min(len(y), (last[-1] if len(last) else 0) + int(0.03 * SR))]
    k = min(len(y), int(0.03 * SR)); y[-k:] *= np.linspace(1, 0, k) ** 2
    y = y / max(1e-9, np.max(np.abs(y))) * 0.9
    with wave.open(dst, "w") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((y * 32767).astype("<i2").tobytes())

if __name__ == "__main__":
    main(*sys.argv[1:4])
