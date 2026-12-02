# 효과음 합성(내려받기 없음): 문·뚜껑·스위치·물·봉투·발소리
#   python3 tools/style/bake_sfx.py [이름 ...]  → assets/audio/sfx/<이름>.wav (44.1 kHz, 16 bit, 모노)
# 방법: 부딪힘·울림은 감쇠하는 사인 묶음(모달 합성), 마찰·바람은 거른 잡음, 삐걱임은 성대처럼 떨리는 충격열을 공명대로 거름.
import os, sys, wave
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/audio/sfx")
rng = np.random.default_rng(1)


def T(sec): return np.arange(int(SR * sec)) / SR


def noise(sec): return rng.standard_normal(int(SR * sec))


def band(x, lo, hi):
    """FFT 로 lo..hi Hz 만 남김(가장자리 부드럽게)."""
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    m = np.clip((f - lo * 0.8) / (lo * 0.4 + 1e-9), 0, 1) if lo > 0 else np.ones_like(f)
    m = m * np.clip((hi * 1.25 - f) / (hi * 0.5), 0, 1)
    return np.fft.irfft(X * m, len(x))


def modal(sec, modes, t0=0.0, hard=0.0015):
    """modes: [(Hz, 감쇠 초, 세기)] → t0 에서 친 울림.
    순수 사인은 '삐-' 하는 전자음처럼 들려서, 아주 짧은 잡음(hard 초)으로 공명들을 때려 울림(실제 물체처럼 결이 생김)."""
    t = T(sec); n = len(t); i0 = int(t0 * SR)
    exc = np.zeros(n); m = min(int(hard * SR * 6), n - i0)
    if m > 0:
        exc[i0:i0 + m] = rng.standard_normal(m) * np.exp(-np.arange(m) / (hard * SR))
    y = np.zeros(n)
    for fr, dc, a in modes:
        fr *= rng.uniform(0.985, 1.015)
        y += a * modal_filter(exc, fr, dc) * (1.0 / (fr * dc) ** 0.5)
    return y


def burst(sec, t0, dur, lo, hi, amp=1.0, shape=4.0):
    """t0 에서 짧게 터지는 거른 잡음(마찰·발 닿음)."""
    t = T(sec); env = np.where(t >= t0, np.exp(-np.maximum(t - t0, 0) / dur * shape), 0.0)
    env *= np.clip((t - t0) / 0.002, 0, 1)
    return band(noise(sec), lo, hi) * env * amp


def creak(sec, t0, dur, f0=110, f1=170, formants=(900, 1800, 2900), amp=1.0):
    """삐걱: 들쭉날쭉한 마찰 충격열(f0→f1 Hz) 을 나무 공명대로 거름."""
    t = T(sec); y = np.zeros_like(t)
    tt = t0
    while tt < t0 + dur:
        p = (tt - t0) / dur
        fr = f0 + (f1 - f0) * p + rng.normal(0, 12)
        i = int(tt * SR)
        if i < len(y): y[i] += (0.6 + 0.4 * rng.random()) * np.sin(np.pi * p) ** 0.5
        tt += 1.0 / max(fr, 30)
    out = np.zeros_like(y)
    for fm in formants:
        out += modal_filter(y, fm, 0.012)
    return out * amp


def modal_filter(x, fr, dc):
    """충격열을 하나의 감쇠 공명으로 거름(FFT 합성곱)."""
    k = T(min(dc * 6, len(x) / SR)); h = np.sin(2 * np.pi * fr * k) * np.exp(-k / dc)
    nfft = 1 << int(np.ceil(np.log2(len(x) + len(h))))
    return np.fft.irfft(np.fft.rfft(x, nfft) * np.fft.rfft(h, nfft), nfft)[:len(x)]


def lowpass(x, fc):
    """한 극 저역 통과(부드럽게 먹먹하게)."""
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X / np.sqrt(1 + (f / fc) ** 2), len(x))


def click(sec, t0, modes=((2300, 0.006, 1), (3600, 0.004, 0.7), (6100, 0.003, 0.5)), amp=1.0):
    return (modal(sec, modes, t0) + burst(sec, t0, 0.004, 2000, 9000, 0.5)) * amp


def fade(y, a=0.003, b=0.03):
    n = len(y); e = np.ones(n)
    na, nb = int(a * SR), int(b * SR)
    e[:na] = np.linspace(0, 1, na); e[n - nb:] = np.linspace(1, 0, nb)
    return y * e


def _recorded():
    p = os.path.join(OUT, "recorded.txt")
    return set(open(p).read().split()) if os.path.exists(p) else set()


def save(name, y, peak=0.7):
    if name in _recorded():                                   # 녹음으로 바꾼 이름은 건드리지 않음(import_sfx.py)
        return
    y = fade(y); y = y / (np.abs(y).max() + 1e-9) * peak
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(y, -1, 1) * 32767).astype(np.int16).tobytes())
    print(name, f"{len(y) / SR:.2f}s")


# ---------------------------------------------------------------- 문
def slide(name, closing):
    """나무 틀 유리 미닫이: 문턱 홈에서 구르는 소리 + 유리 떨림, 끝에 기둥에 닿는 소리(닫을 때 더 셈)."""
    S = 1.0; d = 0.5; t = T(S)
    env = np.clip(t / 0.06, 0, 1) * np.clip((0.06 + d - t) / 0.08, 0, 1)
    rum = band(noise(S), 60, 420) * env * (0.8 + 0.4 * np.sin(2 * np.pi * 7 * t))
    tick = np.zeros(len(t))
    for k in np.arange(0.03, d, 0.028):
        i = int((k + rng.normal(0, 0.004)) * SR); tick[i] = rng.uniform(0.3, 1)
    tick = modal_filter(tick, 1700, 0.003) * 0.25
    glass = sum(modal(S, [(rng.uniform(2400, 5200), 0.025, 0.12)], rng.uniform(0.05, d)) for _ in range(6))
    hit = modal(S, [(170, 0.09, 1), (410, 0.06, 0.6), (790, 0.04, 0.35), (1650, 0.02, 0.2)], d + 0.02)
    hit += burst(S, d + 0.02, 0.02, 300, 4000, 0.5)
    hit += sum(modal(S, [(rng.uniform(2600, 5600), 0.05, 0.25)], d + 0.025) for _ in range(4))  # 유리가 덜컹
    save(name, rum * 0.9 + tick + glass + hit * (1.0 if closing else 0.35))


def hinge(name, kind, closing):
    """경첩 문: 걸쇠 딸깍 + 삐걱(열 때) / 닫히는 쿵 + 걸쇠."""
    S = 1.1
    if kind == "wood":
        body = [(95, 0.16, 1), (190, 0.1, 0.6), (330, 0.07, 0.4), (620, 0.04, 0.25)]
        cr = dict(f0=95, f1=150, formants=(850, 1700, 2600)); latch = click
    elif kind == "metal":   # 알루미늄·쇠 뒷문: 얇은 판이 울림
        body = [(120, 0.25, 1), (260, 0.3, 0.7), (510, 0.35, 0.5), (880, 0.3, 0.35), (1340, 0.25, 0.25), (2050, 0.2, 0.15)]
        cr = dict(f0=140, f1=230, formants=(1200, 2400, 3500)); latch = click
    else:                   # 업무용 냉장고: 고무 패킹, 둔한 쿵
        body = [(70, 0.12, 1), (140, 0.08, 0.5), (260, 0.05, 0.2)]
        cr = None; latch = lambda s, t0, amp=1.0: click(s, t0, ((1500, 0.008, 1), (2600, 0.005, 0.5)), amp)
    if not closing:
        y = latch(S, 0.02, amp=0.8)
        if cr: y += creak(S, 0.1, 0.55, amp=0.18, **cr)
        if kind == "fridge":   # 패킹 떨어지는 쉭 + 퍽
            y += burst(S, 0.05, 0.25, 200, 2500, 0.6, shape=2.5) + modal(S, [(110, 0.04, 0.8)], 0.06)
    else:
        y = (creak(S, 0.0, 0.3, amp=0.1, **cr) if cr else 0) + modal(S, body, 0.32) + burst(S, 0.32, 0.03, 80, 3000, 0.6)
        y += latch(S, 0.34, amp=0.9)
        if kind == "fridge": y += burst(S, 0.33, 0.12, 150, 1500, 0.4, shape=3)
    save(name, y)


# ---------------------------------------------------------------- 작은 것들
def switch():
    S = 0.25
    save("switch", click(S, 0.01, ((3100, 0.007, 1), (4700, 0.005, 0.6), (7300, 0.003, 0.4))) + click(S, 0.035, amp=0.3), 0.55)


def lid(name, closing):
    """ポリバケツ 뚜껑: 플라스틱 딸깍·텅."""
    S = 0.5
    m = [(380, 0.05, 1), (720, 0.04, 0.7), (1250, 0.03, 0.5), (2100, 0.02, 0.3)]
    y = modal(S, m, 0.02) + burst(S, 0.02, 0.02, 300, 5000, 0.6)
    if closing: y += 0.5 * modal(S, m, 0.06)
    else: y = 0.6 * y + burst(S, 0.0, 0.12, 1000, 6000, 0.15, shape=2)
    save(name, y, 0.6)


def bag(name, sec, density, thump=False):
    """비닐 봉투 바스락(가는 딸깍 무더기) + (떨어질 때) 둔한 쿵."""
    t = T(sec); y = np.zeros(len(t))
    env = np.sin(np.pi * np.clip(t / sec, 0, 1)) ** 0.7
    n = int(density * sec)
    for _ in range(n):
        i = int(rng.random() * len(t))
        if rng.random() < env[i]: y[i] += rng.uniform(-1, 1)
    y = band(modal_filter(y, rng.uniform(3000, 5000), 0.0015) + band(noise(sec), 2500, 9000) * 0.05 * env, 1500, 12000)
    if thump: y += modal(sec, [(75, 0.08, 4), (150, 0.05, 2)], 0.05) + burst(sec, 0.05, 0.05, 60, 800, 2)
    save(name, y, 0.55)


def water():
    """수도꼭지 물: 가는 물줄기가 스테인리스·타일 개수대에 떨어지는 쏴- (낮은 쪽이 두텁고 높은 쪽은 부드럽게 꺾임)
    + 아주 작은 물방울 몇. 4 s, 앞뒤를 겹쳐 끊김 없이 돎."""
    S = 4.0; t = T(S + 0.5)
    base = lowpass(band(noise(S + 0.5), 150, 9000), 1800)
    flut = 0.85 + 0.15 * band(noise(S + 0.5), 0.3, 4) / 0.05
    y = base * np.clip(flut, 0.6, 1.2)
    for _ in range(int(14 * S)):
        t0 = rng.random() * S; f0 = rng.uniform(700, 1400)
        k = t >= t0; tt = t[k] - t0
        y[k] += 0.08 * np.sin(2 * np.pi * (f0 * tt + f0 * 1.5 * tt ** 2)) * np.exp(-tt / 0.006)
    n = int(S * SR); x = int(0.5 * SR)
    out = y[:n].copy(); w = np.linspace(0, 1, x)
    out[:x] = out[:x] * np.sqrt(w) + y[n:n + x] * np.sqrt(1 - w)   # 끝(뒤 0.5 s)을 처음에 겹쳐 둥글게
    out = out / np.abs(out).max() * 0.4
    os.makedirs(OUT, exist_ok=True)
    if "water_loop" in _recorded(): out = None
    if out is not None:
      with wave.open(os.path.join(OUT, "water_loop.wav"), "wb") as wv:
        wv.setnchannels(1); wv.setsampwidth(2); wv.setframerate(SR)
        wv.writeframes((out * 32767).astype(np.int16).tobytes())
    print("water_loop", S)
    S2 = 0.4; save("tap_turn", creak(S2, 0.02, 0.1, f0=300, f1=420, formants=(1800, 3200), amp=0.3) + click(S2, 0.13, amp=0.5), 0.35)


# ---------------------------------------------------------------- 발소리(넷씩)
def steps():
    """신발 발소리: 사인 울림 없이 '거른 잡음'으로만. 뒤꿈치(툭, 먹먹) → 앞꿈치(톡) → 살짝 끌림."""
    for i in range(4):
        S = 0.3; g = rng.uniform(0.85, 1.15)
        # 콘크리트·테라초: 단단하고 짧음, 고운 모래 바스락
        y = lowpass(burst(S, 0.004, 0.018, 90, 6000, 1.0), 2200 * g)
        y += lowpass(burst(S, 0.055 + rng.uniform(0, 0.02), 0.014, 300, 7000, 0.45), 3500 * g)
        y += burst(S, 0.06, 0.07, 3000, 10000, 0.05, shape=2.5)
        save(f"step_concrete_{i}", y, 0.45)
        # 나무 마루·계단: 판이 속 빈 듯 '통' (짧게 사라짐) + 가끔 아주 작은 삐걱
        y = lowpass(burst(S, 0.004, 0.02, 80, 4000, 0.8), 1500 * g)
        y += modal(S, [(rng.uniform(140, 180), 0.025, 0.5), (rng.uniform(300, 380), 0.018, 0.3)], 0.004, hard=0.003)
        y += lowpass(burst(S, 0.06 + rng.uniform(0, 0.02), 0.015, 200, 5000, 0.3), 2500)
        if rng.random() < 0.35: y += creak(S, 0.08, 0.1, f0=160, f1=210, formants=(1100, 2300), amp=0.05)
        save(f"step_wood_{i}", y, 0.45)
        # 다다미: 짚이 눌리는 둔하고 부드러운 스침
        y = lowpass(burst(S, 0.005, 0.05, 60, 3000, 1.0, shape=3), 600 * g) + burst(S, 0.03, 0.1, 1500, 6000, 0.06, shape=2.5)
        save(f"step_tatami_{i}", y, 0.32)


ALL = {
    "slide": lambda: (slide("slide_open", False), slide("slide_close", True)),
    "hinge": lambda: [hinge(f"{k}_{'close' if c else 'open'}", k, c) for k in ("wood", "metal", "fridge") for c in (False, True)],
    "switch": switch,
    "lid": lambda: (lid("lid_open", False), lid("lid_close", True)),
    "bag": lambda: (bag("bag_pick", 0.45, 1500), bag("bag_drop", 0.5, 900, thump=True)),
    "water": water,
    "steps": steps,
}

if __name__ == "__main__":
    want = sys.argv[1:]
    for k, fn in ALL.items():
        if not want or k in want: fn()
