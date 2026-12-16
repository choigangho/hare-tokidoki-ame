"""발소리·동네 바탕 소리(참새·바람·비·웅덩이) 만들기 → game/assets/audio/town10/ (git 에 올림, 맥은 Pull 만).

    python3 tools/audio/make_town10.py [원본 폴더]      # 기본 /mnt/project-files/audio/town_src

- 발소리: 긴 녹음에서 발 한 걸음씩 잘라(포락선 봉우리) 크기를 고르게(±1 dB 만 남김), 딱딱한 고음을 살짝 깎음.
  steps/<바닥>_<n>.ogg (concrete·wood·gravel·grass·metal·water·tile) + steps/wet_<n>.ogg(비 올 때 발소리에 얹는 물기).
- 바탕: beds/<이름>.ogg, 끝 2초를 앞과 겹쳐 이음매 없는 고리. 크기는 RMS −24 dBFS 로 맞추고 게임(Sound10)에서 줄임.
출처·라이선스는 game/assets/audio/town10/CREDITS.md. Sonniss 원본은 재배포 금지라 저장소엔 가공본만.
"""
import os, sys, subprocess
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = sys.argv[1] if len(sys.argv) > 1 else "/mnt/project-files/audio/town_src"
OUT = os.path.join(ROOT, "game/assets/audio/town10")
SR = 48000

TOVU = "Tovusound_-_Edward_Foleyart_Collection__"
# 바닥 → [(원본, 거를 필터(ffmpeg), 앞에서 건너뛸 초, 쓸 초, 한 걸음 길이)]
STEPS = {
    "concrete": [(TOVU + "015_Foley_Footsteps_Asphalt_Boot_Walk_Fast_Run_Jog_Close.wav", "highpass=f=70,treble=g=-4:f=5000,lowpass=f=11000", 0, 11.0, 0.42),
                 ("637556_637556_612689-hq.mp3", "highpass=f=70,treble=g=-2:f=6000", 0, 99, 0.42)],
    "tile":     [("637556_637556_612689-hq.mp3", "highpass=f=90,treble=g=-1:f=6000", 0, 99, 0.40)],
    "wood":     [("451142_451142_612689-hq.mp3", "highpass=f=60,treble=g=-3:f=5000", 0, 99, 0.50),
                 ("Levan_Nadashvili_-_Civilian_Footsteps__FS_Wood_Civilian_Crouch_N03.wav", "highpass=f=60,treble=g=-3:f=5000", 0, 99, 0.50),
                 ("Levan_Nadashvili_-_Civilian_Footsteps__FS_Wood_Civilian_Crouch_N05.wav", "highpass=f=60,treble=g=-3:f=5000", 0, 99, 0.50)],
    "gravel":   [("637557_637557_612689-hq.mp3", "highpass=f=80,treble=g=-5:f=5000,lowpass=f=10000", 0, 99, 0.45),
                 ("Levan_Nadashvili_-_Civilian_Footsteps__FS_Ground_Civilian_Walk_N03.wav", "highpass=f=80,treble=g=-4:f=5000", 0, 99, 0.45),
                 ("Levan_Nadashvili_-_Civilian_Footsteps__FS_Ground_Civilian_Walk_N05.wav", "highpass=f=80,treble=g=-4:f=5000", 0, 99, 0.45)],
    "grass":    [(TOVU + "169_Foley_Footsteps_Grass_Sneaker_Walk_Fast_Run_Jog_Close.wav", "highpass=f=90,lowpass=f=7000,treble=g=-3:f=4000", 0, 12.0, 0.38)],
    "metal":    [(TOVU + "237_Foley_Footsteps_Metal_Boot_Walk_Normal_Close.wav", "highpass=f=60,treble=g=-3:f=5000", 0, 37.0, 0.60)],
    "water":    [("Wav_Junction_Sound_Effects_-_Footsteps__0014_Footsteps_water_puddle_single_splashes.wav", "highpass=f=90,lowpass=f=9000,treble=g=-3:f=5000", 0, 99, 0.65)],
}
# 비 올 때 콘크리트 발소리에 얹는 얇은 물기(웅덩이 녹음을 짧고 작게)
WET = ("787465_787465_6783419-hq.mp3", "highpass=f=300,lowpass=f=8000,treble=g=-4:f=5000", 0, 99, 0.30)

# 바탕 고리: 이름 → (원본, 필터, 시작 초, 길이 초)
BEDS = {
    # 까마귀 섞인 Articulated "Crow in City" 는 뺌(사용자 12-13 "까까까 빼 줘") → 참새만 있는 동네 길 녹음
    "birds":       ("320287_320287_387219-hq.mp3", "highpass=f=250", 70, 60.0),
    "sparrows":    ("628949_628949_3311539-hq.mp3", "highpass=f=400", 0, 12.0),
    "air":         ("Articulated_Sounds_-_Quiet_Streets__QUIET_STREET_Wet_air,_wind,_sparse_birds,_ST.wav", "highpass=f=40", 20, 60.0),
    "wind":        ("Hzandbits_-_Urban_Winds_II__Wind,Ext,Alley,Whoosh,Fluctuating_slightly,Wire_flapping.wav", "highpass=f=50,lowpass=f=9000", 0, 45.0),
    "rain_light":  ("Sound_Ex_Machina_-_RAIN_CITY__Soft_rain,_water_flowing_down_from_the_roof_and_splashes_on_cement,_city_ambience,_loop.wav", "highpass=f=60", 15, 60.0),
    "rain_heavy":  ("Double_Trouble_Audio_-_Rain_and_Thunder__RATH_-_Rain_Hard_Loop_08.wav", "highpass=f=50", 0, 19.7),
    "rain_umbrella": ("Double_Trouble_Audio_-_Rain_and_Thunder__RATH_-_Rain_on_Plastic_Outside_Loop.wav", "highpass=f=80", 0, 26.2),
}


def load(name, flt, ch=1, t0=0.0, dur=None):
    cmd = ["ffmpeg", "-v", "error", "-ss", str(t0)]
    if dur: cmd += ["-t", str(dur)]
    cmd += ["-i", os.path.join(SRC, name), "-af", flt, "-ac", str(ch), "-ar", str(SR), "-f", "f32le", "-"]
    x = np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, "<f4").copy()
    return x.reshape(-1, ch)


def env(m, win=0.01):
    n = int(SR * win)
    return np.sqrt(np.convolve(m * m, np.ones(n) / n, "same") + 1e-12)


def onsets(m, gap=0.25, thr_db=-20):
    e = env(m); top = e.max(); g = int(SR * gap); out = []; last = -g
    for c in np.where(e > top * 10 ** (thr_db / 20))[0]:
        if c - last < g: continue
        pk = c + int(np.argmax(e[c:c + int(SR * 0.12)]))
        j = pk
        while j > 0 and e[j] > e[pk] * 0.1 and pk - j < SR * 0.08: j -= 1
        out.append(max(0, j - int(SR * 0.012))); last = pk
    return out


def ogg(path, x, q=5):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    ch = x.shape[1]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(ch), "-i", "-",
                    "-c:a", "libvorbis", "-q:a", str(q), path], input=x.astype("<f4").tobytes(), check=True)


def steps():
    d = os.path.join(OUT, "steps"); os.makedirs(d, exist_ok=True)
    for f in os.listdir(d):
        if f.endswith(".ogg") or f.endswith(".ogg.import"): os.remove(os.path.join(d, f))
    def cut(spec):
        name, flt, t0, dur, ln = spec
        x = load(name, flt, 1, t0, dur)[:, 0]; res = []
        o = onsets(x)
        for k, s in enumerate(o):
            end = min(s + int(SR * ln), o[k + 1] - int(SR * 0.02) if k + 1 < len(o) else len(x))
            seg = x[s:end].copy()
            if len(seg) < SR * 0.15: continue
            fo = int(SR * 0.07); seg[-fo:] *= np.linspace(1, 0, fo) ** 2
            fi = int(SR * 0.004); seg[:fi] *= np.linspace(0, 1, fi)
            res.append(seg)
        return res
    report = {}
    def norm(segs, target_db=-18.0):
        # 첫 0.15초 RMS 로 크기를 맞추되 원래 차이는 1/4 만 남김(±1 dB 쯤), 너무 튀거나 작은 것은 버림
        lv = np.array([20 * np.log10(np.sqrt((s[:int(SR * 0.15)] ** 2).mean()) + 1e-9) for s in segs])
        med = np.median(lv); keep = []
        for s, l in zip(segs, lv):
            if abs(l - med) > 9: continue
            g = target_db - med - (l - med) * 0.75          # 결과 크기 = target + (l − med)/4
            y = s * 10 ** (g / 20); pk = np.abs(y).max()
            if pk > 0.7: y *= 0.7 / pk                      # 봉우리 −3 dBFS 넘으면 그 걸음만 낮춤(깨짐 방지)
            keep.append(y)
        return keep
    for surf, specs in STEPS.items():
        segs = []
        for sp in specs: segs += cut(sp)
        segs = norm(segs, -20.0)
        for i, s in enumerate(segs[:60]):
            ogg(os.path.join(d, "%s_%d.ogg" % (surf, i)), s[:, None])
        report[surf] = min(len(segs), 60)
    wet = norm(cut(WET), -28.0)
    for i, s in enumerate(wet[:16]):
        ogg(os.path.join(d, "wet_%d.ogg" % i), s[:, None])
    report["wet"] = min(len(wet), 16)
    print("발소리", report)


def loop(x, xf=2.0):
    """끝 xf 초를 처음과 같은 힘 곡선으로 겹쳐 고리 이음매를 없앰."""
    n = int(SR * xf); a = np.sqrt(np.linspace(0, 1, n))[:, None]; b = np.sqrt(np.linspace(1, 0, n))[:, None]
    y = x[:-n].copy(); y[:n] = x[:n] * a + x[-n:] * b
    return y


def beds():
    d = os.path.join(OUT, "beds"); os.makedirs(d, exist_ok=True)
    for k, (name, flt, t0, dur) in BEDS.items():
        x = load(name, flt, 2, t0, dur)
        x = loop(x)
        r = np.sqrt((x ** 2).mean()); x = x * (10 ** (-24 / 20) / r)
        pk = np.abs(x).max()
        if pk > 0.95: x *= 0.95 / pk
        ogg(os.path.join(d, k + ".ogg"), x, 4)
        print("바탕 %-14s %5.1f초" % (k, len(x) / SR))


if __name__ == "__main__":
    steps(); beds()
