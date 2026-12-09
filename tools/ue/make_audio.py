"""받아 둔 소리(assets/audio/raw_v10, 크레딧은 그 폴더 CREDITS.md)를 언리얼이 가져갈 모양으로 정리 + 빗소리 합성.

    python3 tools/ue/make_audio.py            → ue/Asagiri/Import/audio/
    그다음 에디터에서: python3 tools/ue/uemcp.py py tools/ue/live/audio_import.py   → /Game/Audio

- 발소리: steps/<바닥>_<n>.ogg  (바닥 = concrete·wood·gravel·grass·metal·water·tile)
  concrete·wood 는 Kenney(CC0) + OGA(CC BY 3.0) 섞음, 나머지는 OGA. 시오리 발소리는 같은 파일을 게임에서 음높이만 올려 씀.
- 하나짜리 소리: Freesound 원본(<소리>/orig/, 보관만)에서 필요한 만큼 잘라 48 kHz·16-bit wav. 셔터 0.7초·감기 2초(스테레오), 자판기·보일러 15초 모노 고리.
- 빗소리: Freesound CC0 녹음 4개(rain/) → rain_light·rain_heavy(비 세기로 섞음)·rain_umbrella·rain_roof, 20초 고리.
"""
import os, io, zipfile, subprocess, wave, glob, shutil
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
RAW = os.path.join(ROOT, "assets/audio/raw_v10")
OUT = os.environ.get("ASA_AUDIO_OUT") or os.path.join(ROOT, "ue/Asagiri/Import/audio")   # Godot: tools/godot10/sync.py 가 game10/data/audio 로
SR = 48000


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


def _read(src):
    """원본(wav·aiff·flac) → 48 kHz 16-bit numpy (N, 채널)."""
    tmp = os.path.join(OUT, "_tmp.wav")
    subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEI16@48000", "-c", "2", src, tmp], check=True)   # 채널 많은 원본도 스테레오로
    b = bytearray(open(tmp, "rb").read()); i = b.find(b"fmt ")
    if b[i + 8:i + 10] == b"\xfe\xff": b[i + 8:i + 10] = b"\x01\x00"; open(tmp, "wb").write(b)   # WAVE_FORMAT_EXTENSIBLE → PCM(파이썬 wave 가 못 읽음)
    w = wave.open(tmp); ch = w.getnchannels(); x = np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, ch) / 32768.0; w.close()
    os.remove(tmp); return x


def _write(path, x):
    w = wave.open(path, "wb"); w.setnchannels(x.shape[1]); w.setsampwidth(2); w.setframerate(48000)
    w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()); w.close()


def _onset(x, thr=0.25):
    e = np.abs(x).max(1); return int(np.argmax(e > thr * e.max()))


def singles():
    """원본(<소리>/orig/, 보관만)에서 필요한 만큼만: 48 kHz·16-bit. 셔터·감기는 짧게(스테레오 유지), 웅웅 소리는 15초 모노 고리."""
    d = os.path.join(OUT, "fx"); os.makedirs(d, exist_ok=True); R = 48000
    def one(k, g, pre, sec):
        x = _read(glob.glob(os.path.join(RAW, g))[0]); o = max(0, _onset(x) - int(pre * R)); y = x[o:o + int(sec * R)].copy()
        f = int(0.08 * R); y[-f:] *= np.linspace(1, 0, f)[:, None]; _write(os.path.join(d, k + ".wav"), y)
    def loop(k, g, sec):
        x = _read(glob.glob(os.path.join(RAW, g))[0]).mean(1, keepdims=True); m = len(x) // 2; n = int(sec * 48000); f = 48000
        y = x[m - n // 2: m - n // 2 + n + f].copy(); r = np.linspace(0, 1, f)[:, None]
        y[:f] = y[:f] * r + y[-f:] * (1 - r); _write(os.path.join(d, k + ".wav"), y[:-f])
    one("shutter_film", "shutter_film/orig/116609__*", 0.02, 0.7)
    one("film_advance", "film_advance/orig/170139__*", 0.05, 2.0)
    loop("vending_hum", "vending_hum/orig/162322__*", 15)
    loop("boiler_room_hum", "boiler_room_hum/orig/144046__*", 15)
    print("fx", sorted(os.listdir(d)))


def rains():
    """빗소리 녹음(rain/, Freesound CC0 미리듣기 mp3)을 스테레오 고리로: 가운데 20초 + 끝 1.5초를 앞에 겹침, 크기(RMS) 맞춤.
    rain_light(약한 비)·rain_heavy(센 비) → 게임에서 비 세기로 섞음, rain_umbrella(우산 위), rain_roof(처마·지붕 밑)."""
    d = os.path.join(OUT, "fx"); R = 48000
    for k, g, sec, rms in (("rain_light", "rain/56306_*", 20, 0.08), ("rain_heavy", "rain/630424_*", 20, 0.12),
                           ("rain_umbrella", "rain/787951_*", 20, 0.10), ("rain_roof", "rain/663947_*", 18, 0.09)):
        x = _read(glob.glob(os.path.join(RAW, g))[0]); m = len(x) // 2; n = int(sec * R); f = int(1.5 * R)
        o = max(0, min(m - n // 2, len(x) - n - f)); y = x[o:o + n + f].copy(); r = np.linspace(0, 1, f)[:, None]
        y[:f] = y[:f] * r + y[-f:] * (1 - r); y = y[:-f]
        y *= rms / (np.sqrt((y ** 2).mean()) + 1e-9); _write(os.path.join(d, k + ".wav"), np.clip(y, -0.98, 0.98))
    for old in ("rain_wide.wav",):
        p = os.path.join(d, old)
        if os.path.exists(p): os.remove(p)
    print("rain", sorted(f for f in os.listdir(d) if f.startswith("rain")))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    steps(); singles()
    rains()
