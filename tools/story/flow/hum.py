"""대사가 나오는 동안 되풀이할 짧은 웅얼거림(흥, 응, 엉, 흠)을 계산으로 만든다. 녹음을 쓰지 않는다.
    python3 tools/story/flow/hum.py        → game/assets/audio/voice/{m,f}{0..7}.wav
성대 펄스를 입과 코의 울림에 통과시킨다. 앞의 ㅎ 은 숨소리, 뒤의 ㅇ·ㅁ 은 코로만 나는 소리다."""
from pathlib import Path
import wave
import numpy as np

OUT = Path(__file__).resolve().parents[3] / 'game/assets/audio/voice'
RATE = 22050
# 입 모양마다 울림 자리(Hz)와 폭
EU = [(360, 70), (1250, 110), (2350, 170), (3400, 250)]
EO = [(580, 80), (980, 100), (2500, 170), (3400, 250)]
NG = [(270, 60), (1050, 220), (2150, 260), (3200, 350)]
M = [(250, 55), (950, 260), (2050, 300), (3100, 380)]
# [이름, ㅎ 길이, 모음, 받침, 모음 길이, 받침 길이, 높이 시작, 가운데, 끝]
SOUNDS = [('흥', .045, EU, NG, .070, .085, 1.06, 1.02, .90), ('응', 0, EU, NG, .055, .090, .97, 1.05, .96),
          ('흥', .055, EU, NG, .060, .075, 1.12, 1.04, .94), ('엉', 0, EO, NG, .080, .080, 1.03, 1.00, .88),
          ('흠', .050, EU, M, .050, .110, 1.00, .97, .90), ('응', 0, EU, NG, .045, .070, 1.08, 1.12, 1.05),
          ('흥', .050, EU, NG, .075, .190, 1.04, .94, .78), ('응', 0, EU, NG, .060, .170, .94, 1.08, 1.34)]


def glide(points, n):
    return np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(points)), points)


def make(row, pitch, size, rng):
    _, breath, vowel, coda, long, tail, *line = row
    n0, n1, n2 = (int(RATE * s) for s in (breath, long, tail))
    n = n0 + n1 + n2
    f0 = pitch * glide(line, n) * (1 + .012 * np.interp(np.arange(n), np.arange(0, n + 200, 200), rng.normal(size=len(np.arange(0, n + 200, 200)))))
    # 성대는 한 번 한 번이 조금씩 다르다.
    f0 *= 1 + .006 * np.interp(np.arange(n), np.arange(0, n + 40, 40), rng.normal(size=len(np.arange(0, n + 40, 40))))
    phase = np.cumsum(f0 / RATE)
    # 성대가 천천히 열리고 빨리 닫히는 모양의 기울기
    x = phase % 1
    flow = np.where(x < .42, .5 * (1 - np.cos(np.pi * x / .42)), np.where(x < .58, np.cos(np.pi * (x - .42) / .32), 0))
    pulse = np.diff(flow, prepend=0) * RATE / pitch / 6
    noise = rng.normal(size=n)
    voiced = np.interp(np.arange(n), [0, max(1, n0 * .7), n0 + RATE * .018, n - RATE * .05, n], [0, .0 if n0 else .6, 1, .75, 0])
    air = np.interp(np.arange(n), [0, max(1, n0 * .5), n0 + RATE * .025, n], [0, .20 if n0 else .02, .018, .004])
    source = pulse * voiced + noise * air
    # 모음에서 코소리로 넘어가는 정도
    k = 1 / (1 + np.exp(-(np.arange(n) - (n0 + n1)) / (RATE * .010)))
    out = source
    for i in range(4):
        f = (vowel[i][0] * (1 - k) + coda[i][0] * k) * size
        b = (vowel[i][1] * (1 - k) + coda[i][1] * k) * 1.1
        r = np.exp(-np.pi * b / RATE)
        c1, c2 = 2 * r * np.cos(2 * np.pi * f / RATE), -r * r
        g = 1 - c1 - c2
        y = np.zeros(n)
        a = d = 0.
        for t in range(n):
            y[t] = g[t] * out[t] + c1[t] * a + c2[t] * d
            d, a = a, y[t]
        out = y
    # 받침에서는 입이 닫혀 높은 소리가 준다
    soft = np.zeros(n)
    s = 0.
    for t in range(n):
        s += (1 - .72 * k[t]) * (out[t] - s)
        soft[t] = s
    edge = np.minimum(1, np.minimum(np.arange(n) / 60, (n - np.arange(n)) / 500))
    soft *= edge * (1 - .25 * k)
    # 기계음처럼 쏘는 높은 데를 덜고 가슴 울림을 조금 더한 뒤, 여덟 소리의 크기를 고르게 맞춘다.
    f = np.fft.rfftfreq(2 * n, 1 / RATE)
    warm = (1 + .5 * np.exp(-((f - 2 * pitch) / pitch) ** 2)) / np.sqrt(1 + (f / 2600) ** 4) / np.sqrt(1 + (90 / np.maximum(f, 1)) ** 4)
    soft = np.fft.irfft(np.fft.rfft(soft, 2 * n) * warm)[:n] * np.minimum(1, (n - np.arange(n)) / 500)
    soft = soft / np.sqrt((soft ** 2).mean()) * .16
    return np.tanh(soft / .6) * .6


OUT.mkdir(parents=True, exist_ok=True)
for who, pitch, size in (('m', 112., 1.), ('f', 214., 1.17)):
    for i, row in enumerate(SOUNDS):
        data = make(row, pitch, size, np.random.default_rng(i * 7 + ord(who)))
        with wave.open(str(OUT / f'{who}{i}.wav'), 'wb') as f:
            f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
            f.writeframes((data * 32000).astype('<i2').tobytes())
print(sum(p.stat().st_size for p in OUT.glob('*.wav')) // 1024, 'KB')
