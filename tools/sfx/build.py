#!/usr/bin/env python3
"""효과음을 다시 만든다.  recipes.json → game/sfx/<사건>_0~3.ogg
   python3 tools/sfx/build.py              전부
   python3 tools/sfx/build.py hit jump     고른 것만
   python3 tools/sfx/build.py --preview 미리듣기.mp3   이어 붙인 미리듣기도
조리법(recipes.json): 사건마다 여러 겹(layers)을 섞는다. 겹의 재료(src)는
   "kenney/<이름>"  녹음 소리 (tools/sfx/src/kenney/<이름>.ogg)
   "plink:<이름>"   plinkfx 로 합성 (tools/sfx/defs/<이름>.json)
 src 가 여러 개면 벌(_0~_3)마다 돌아가며 쓴다. rate=빠르기(낮으면 더 낮고 길게), gain=dB, at=시작(초), hp/lp=낮은/높은 음 자르기(Hz).
 섞은 뒤 post.py 가 방 울림을 입히고, peak(dBFS)에 맞춰 OGG 로 굽는다.
필요한 것: node(npx), ffmpeg, python3 + numpy."""
import json, os, subprocess, sys, tempfile, wave
import numpy as np
import post

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "game", "sfx")
SR = 48000
HEADROOM = -8.0                        # 모든 소리를 이만큼(dB) 낮춰 굽는다. 게임에서 여러 소리가 겹쳐도 넘쳐서 찢어지지 않게.
JITTER = [0.0, -0.7, 0.6, -0.3]        # 벌마다 음높이를 조금씩 다르게(반음 단위, vary 를 곱한다)

def decode(path):
    raw = subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-i", path, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<f4").astype(float)

def source(name, n, tmp):
    if name.startswith("plink:"):
        wav = os.path.join(tmp, "plink.wav")
        subprocess.run(["npx", "--yes", "plinkfx@0.3.0", "render", os.path.join(HERE, "defs", name[6:] + ".json"),
                        "--variant", str(n), "--rate", str(SR), "-o", wav], check=True, capture_output=True, stdin=subprocess.DEVNULL)
        x = decode(wav)
    else:
        x = decode(os.path.join(HERE, "src", name + ".ogg"))
    x = x / max(1e-9, np.abs(x).max())
    start = np.nonzero(np.abs(x) > 0.02)[0]
    return x[max(0, (start[0] if len(start) else 0) - 48):]

def cut(x, hp=None, lp=None):
    if not (hp or lp): return x
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    if hp: X *= 1 - 1 / (1 + (f / hp) ** 4)
    if lp: X *= 1 / (1 + (f / lp) ** 4)
    return np.fft.irfft(X, len(x))

def mix(rec, n, tmp):
    parts = []
    for L in rec["layers"]:
        name = L["src"][n % len(L["src"])]
        x = source(name, n, tmp)
        rate = L.get("rate", 1.0)
        if not name.startswith("plink:"):          # 합성음은 plinkfx 가 벌마다 알아서 바꾼다
            rate *= 2 ** (JITTER[n] * rec.get("vary", 0) / 12)
        if abs(rate - 1) > 1e-6:
            x = np.interp(np.arange(0, len(x) - 1, rate), np.arange(len(x)), x)
        x = cut(x, L.get("hp"), L.get("lp"))
        k = min(len(x), 96); x[:k] *= np.linspace(0, 1, k); x[-k:] *= np.linspace(1, 0, k)
        parts.append((int(L.get("at", 0) * SR), x * 10 ** (L.get("gain", 0) / 20)))
    y = np.zeros(max(o + len(x) for o, x in parts))
    for o, x in parts: y[o:o + len(x)] += x
    return y

def peak_db(path):
    return 20 * np.log10(max(1e-9, np.abs(decode(path)).max()))

def encode(wav, ogg, gain):
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", wav, "-af", f"volume={gain:.2f}dB", "-ac", "1", "-ar", str(SR),
                    "-c:a", "libvorbis", "-q:a", "6", ogg], check=True)

def main(argv):
    preview = None
    if "--preview" in argv:
        i = argv.index("--preview"); preview = argv[i + 1]; del argv[i:i + 2]
    recipes = json.load(open(os.path.join(HERE, "recipes.json"), encoding="utf-8"))
    os.makedirs(OUT, exist_ok=True)
    made = []
    with tempfile.TemporaryDirectory() as tmp:
        for ev, rec in recipes.items():
            if argv and ev not in argv: continue
            takes = rec.get("takes", 4)            # 가락처럼 한 벌이면 되는 것은 "takes": 1
            for n in range(takes):
                dry, wet, ogg = (os.path.join(tmp, "dry.wav"), os.path.join(tmp, "wet.wav"), os.path.join(OUT, f"{ev}_{n}.ogg" if takes > 1 else f"{ev}.ogg"))
                y = mix(rec, n, tmp); y = y / np.abs(y).max() * 0.9
                with wave.open(dry, "w") as w:
                    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype("<i2").tobytes())
                post.main(dry, wet, rec["room"])
                target = rec["peak"] + HEADROOM
                gain = target - peak_db(wet)
                encode(wet, ogg, gain)
                over = peak_db(ogg) - target     # OGG 로 줄이면 피크가 조금 튈 수 있다
                if over > 0.2: encode(wet, ogg, gain - over)
                made.append(ogg)
            print(f"{ev}: 피크 {rec['peak'] + HEADROOM} dB, 방 {rec['room']}")
        if preview:
            gap = np.zeros(int(SR * 0.5)); allx = np.concatenate([np.concatenate([decode(f), gap]) for f in made])
            pw = os.path.join(tmp, "p.wav")
            with wave.open(pw, "w") as w:
                w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(allx, -1, 1) * 32767).astype("<i2").tobytes())
            subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", pw, preview], check=True)
            print("미리듣기:", preview)

if __name__ == "__main__":
    main(sys.argv[1:])
