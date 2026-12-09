"""받아 둔 소리(assets/audio/raw_v10, 크레딧은 그 폴더 CREDITS.md)를 언리얼이 가져갈 모양으로 정리 + 빗소리 합성.

    python3 tools/ue/make_audio.py            → ue/Asagiri/Import/audio/
    그다음 에디터에서: python3 tools/ue/uemcp.py py tools/ue/live/audio_import.py   → /Game/Audio

- 발소리: steps/<바닥>_<n>.ogg  (바닥 = concrete·wood·gravel·grass·metal·water·tile)
  concrete·wood 는 Kenney(CC0) + OGA(CC BY 3.0) 섞음, 나머지는 OGA. 시오리 발소리는 같은 파일을 게임에서 음높이만 올려 씀.
- 하나짜리 소리: mp3(Freesound 미리듣기) → wav(afconvert). shutter_film·film_advance·vending_hum·boiler_room_hum.
- 빗소리(받은 것 없음 → 합성, 나중에 녹음으로 바꿀 자리): rain_wide(바깥 넓은 비), rain_umbrella(우산 위 톡톡), 30초 고리.
"""
import os, io, zipfile, subprocess, wave, glob, shutil
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
RAW = os.path.join(ROOT, "assets/audio/raw_v10")
OUT = os.path.join(ROOT, "ue/Asagiri/Import/audio")
SR = 44100


def steps():
    d = os.path.join(OUT, "steps"); shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
    n = {}
    def put(surf, data):
        i = n.get(surf, 0); n[surf] = i + 1
        open(os.path.join(d, "%s_%d.ogg" % (surf, i)), "wb").write(data)
    for f in sorted(glob.glob(os.path.join(RAW, "footsteps/kenney_impact_sounds/Audio/footstep_*.ogg"))):
        s = os.path.basename(f).split("_")[1]
        if s in ("concrete", "wood", "grass"): put(s, open(f, "rb").read())
    z = zipfile.ZipFile(os.path.join(RAW, "footsteps/oga_footsteps_surfaces/footsteps.zip"))
    MAP = {"boots": "concrete", "wood": "wood", "gravel": "gravel", "grass": "grass", "metal": "metal", "water": "water", "tile": "tile"}
    for name in sorted(z.namelist()):
        p = name.split("/")
        if name.startswith("__MACOSX") or len(p) != 3 or not p[2].endswith(".ogg") or p[1] not in MAP: continue
        put(MAP[p[1]], z.read(name))
    print("steps", n)


def singles():
    d = os.path.join(OUT, "fx"); os.makedirs(d, exist_ok=True)
    pick = {"shutter_film": "shutter_film/116609_*", "film_advance": "film_advance/170139_*",
            "vending_hum": "vending_hum/162322_*", "boiler_room_hum": "boiler_room_hum/144046_*"}
    for k, g in pick.items():
        src = glob.glob(os.path.join(RAW, g))[0]
        subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEI16@44100", "-c", "1", src, os.path.join(d, k + ".wav")], check=True)
    print("fx", sorted(pick))


def lowpass(x, a):
    y = np.empty_like(x); acc = 0.0
    # 한 극 저역 통과(numpy 만): 덩어리로 나눠 누적
    for i in range(len(x)):
        acc += a * (x[i] - acc); y[i] = acc
    return y


def write(path, x):
    x = np.clip(x / (np.abs(x).max() + 1e-9) * 0.8, -1, 1)
    w = wave.open(path, "wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((x * 32767).astype("<i2").tobytes()); w.close()


def rain(name, sec, hiss, drops, drop_tone, seed):
    rng = np.random.default_rng(seed); N = int(sec * SR)
    out = np.zeros((N, 2))
    for ch in range(2):
        w = rng.standard_normal(N)
        b = np.cumsum(w); b -= np.convolve(b, np.ones(2048) / 2048, "same")   # 갈색 잡음(저역) → 멀리서 쏴아
        h = w - np.concatenate([[0], w[:-1]]) * 0.6                            # 고역 쉬익
        x = hiss[0] * b / (np.abs(b).max() + 1e-9) + hiss[1] * h / (np.abs(h).max() + 1e-9)
        # 빗방울: 짧게 감쇠하는 딸깍(높이 무작위)
        t = np.arange(int(0.025 * SR)) / SR
        for _ in range(int(drops * sec)):
            at = rng.integers(0, N - len(t)); f = drop_tone * rng.uniform(0.6, 1.6)
            x[at:at + len(t)] += rng.uniform(0.1, 1.0) * np.sin(2 * np.pi * f * t) * np.exp(-t * rng.uniform(150, 400))
        out[:, ch] = x
    fade = int(2 * SR); r = np.linspace(0, 1, fade)[:, None]                     # 고리: 끝 2초를 앞에 겹침
    out[:fade] = out[:fade] * r + out[-fade:] * (1 - r); out = out[:-fade]
    write(os.path.join(OUT, "fx", name + ".wav"), out)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    steps(); singles()
    rain("rain_wide", 32, (0.5, 0.35), 260, 2600, 1)
    rain("rain_umbrella", 32, (0.15, 0.2), 700, 1500, 2)
    print("rain wide/umbrella")
