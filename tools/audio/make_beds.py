"""바탕 소리(고리) 합성 — 녹음을 못 구한 곳의 방 울림. numpy + ffmpeg(ogg 인코딩)만 씀, 결정적(씨앗 고정).

    python3 tools/audio/make_beds.py            → assets/audio/beds/<이름>.ogg (48 kHz 스테레오, 앞뒤가 이어지는 고리)

- bunker_room: 방공호(흙벽 창고) 바탕. 아주 낮은 웅(땅·먼 기계 느낌, 50 Hz 계열 아님 — 전기 없음),
  흙벽에 갇힌 낮은 공기 소리, 가끔 먼 물방울(작은 방 메아리). 흐느낌(Voice 버스)을 그 위에 얹으므로 중역(300 Hz~3 kHz)은 비워 둠.
"""
import os, subprocess, sys
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets/audio/beds")
SR = 48000


def onepole_lp(x, fc):
    """1차 저역 통과(앞뒤로 두 번 = 위상 없음). 고리 이음을 위해 세 바퀴 돌린 뒤 가운데만 씀."""
    a = np.exp(-2 * np.pi * fc / SR)
    def run(v):
        y = np.empty_like(v); s = 0.0
        # 파이썬 반복은 느려서 블록 단위 근사: lfilter 없이 누적 지수 합
        # y[n] = (1-a) x[n] + a y[n-1]
        n = len(v); out = y
        blk = 256
        for i in range(0, n, blk):
            seg = v[i:i + blk]
            k = np.arange(len(seg))
            w = a ** k
            c = np.cumsum(seg * (1 - a) / w) * w + s * a ** (k + 1)
            out[i:i + blk] = c; s = c[-1]
        return out
    return run(run(x)[::-1])[::-1]


def loop_lp(x, fc):
    y = onepole_lp(np.concatenate([x, x, x]), fc)
    n = len(x); return y[n:2 * n]


def bunker_room(sec=40.0, seed=7):
    rng = np.random.default_rng(seed); n = int(sec * SR); t = np.arange(n) / SR
    ch = []
    for c in range(2):
        w = rng.standard_normal(n)
        air = loop_lp(w, 180.0); air -= loop_lp(air, 25.0)          # 25~180 Hz 공기
        air /= np.abs(air).max()
        rum = loop_lp(rng.standard_normal(n), 40.0); rum /= np.abs(rum).max()
        # 아주 느린 숨(12~20초 주기, 고리 길이에 맞는 정수 주기)
        breath = 0.75 + 0.25 * np.sin(2 * np.pi * t * (2 / sec) + c * 0.8) * np.sin(2 * np.pi * t * (3 / sec))
        ch.append((air * 0.22 + rum * 0.35) * breath)
    x = np.stack(ch, 1)
    # 먼 물방울: 작은 방이라 짧은 메아리 3번, 소리는 낮게(물방울 음 900~1400 Hz 짧게, 볼륨 아주 작게)
    for k in range(7):
        at = int(rng.uniform(0.5, sec - 1.5) * SR); f = rng.uniform(900, 1400); pan = rng.uniform(0.25, 0.75)
        L = int(0.08 * SR); tt = np.arange(L) / SR
        drop = np.sin(2 * np.pi * (f + 600 * np.exp(-tt * 60)) * tt) * np.exp(-tt * 55)
        amp = rng.uniform(0.025, 0.05)
        for j, (dly, g) in enumerate([(0, 1.0), (0.023, 0.45), (0.051, 0.25), (0.087, 0.12)]):
            s = (at + int(dly * SR)) % n
            seg = drop * amp * g
            e = min(n, s + L); x[s:e, 0] += seg[:e - s] * (1 - pan) * 2; x[s:e, 1] += seg[:e - s] * pan * 2
    x *= 0.125 / np.abs(x).max()                                     # 약 -18 dBFS 꼭지(평균 약 -31) — 흐느낌·발소리 밑에 깔리게
    return x


def write_ogg(name, x):
    os.makedirs(OUT, exist_ok=True)
    raw = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    dst = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "5", dst], input=raw, check=True)
    print(name, "%.1f s" % (len(x) / SR), "%d KB" % (os.path.getsize(dst) // 1024))


if __name__ == "__main__":
    write_ogg("bunker_room", bunker_room())
