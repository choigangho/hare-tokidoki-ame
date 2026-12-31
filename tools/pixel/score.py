"""X 에 올릴 영상의 음악과 소리. 음악은 여기서 소리 물결을 셈해 만든 우리 곡이고, 효과음은 저장소의 CC0 녹음(각 폴더 CREDITS.md)만 쓴다.
python3 tools/pixel/score.py 나올.wav [--dry 음악만.wav]   길이와 때는 아래 표를 고친다. 80박이라 한 박이 0.75초, 컷은 박에 맞춘다."""
import subprocess, sys
from pathlib import Path
import numpy as np

SR = 48000; BEAT = .75; LONG = 30.; A = Path(__file__).resolve().parents[2] / "game/assets/audio"; B = A.parents[1] / "pixel/sound"
rnd = np.random.default_rng(8)
N = int(LONG * SR); hz = lambda m: 440 * 2 ** ((m - 69) / 12)


def load(p):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(p), "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).astype(float)


def band(x, lo=0, hi=2e4, soft=.35):
    """주파수로 깎기. 끝을 완만하게 해 물속 같은 울림이 없게 한다"""
    f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-3; g = 1 / (1 + (f / hi) ** (2 / soft)) * (1 / (1 + (lo / f) ** (2 / soft)) if lo else 1)
    return np.fft.irfft(np.fft.rfft(x, axis=0) * g[:, None], len(x), axis=0)


def add(mix, x, t, gain=1., pan=0.):
    i = int(t * SR); x = x[:max(0, len(mix) - i)]; mix[i:i + len(x)] += x * gain * np.array([min(1, 1 - pan), min(1, 1 + pan)])


def hall(x, long=2.2, wet=.25, hi=4200):
    n = int(long * SR); t = np.arange(n) / SR; ir = rnd.normal(size=(n, 2)) * np.exp(-t * 6.9 / long)[:, None] * np.minimum(1, t / .012)[:, None]; ir = band(ir, 180, hi); ir /= np.sqrt((ir ** 2).sum(0))
    size = len(x) + n; y = np.fft.irfft(np.fft.rfft(x, size, axis=0) * np.fft.rfft(ir, size, axis=0), size, axis=0)[:len(x)]; return x + y * wet


def rhodes(m, long, vel):
    """전기 피아노: 쇠막대 울림(짧게 반짝이는 높은 소리)에 따뜻한 밑소리"""
    t = np.arange(int((long + 1.6) * SR)) / SR; f = hz(m); w = 2 * np.pi * f * t; out = np.zeros((len(t), 2)); d = 1.1 + .012 * (m - 60)
    for ch, cents in ((0, -2.5), (1, 2.5)):
        k = 2 ** (cents / 1200); y = np.sin(w * k + (1.25 * vel + .25) * np.exp(-t * 2.6) * np.sin(w * k)) + .10 * vel * np.exp(-t * 9) * np.sin(w * 14.02 * k * (1 if f * 14 < 9000 else .3)) + .16 * np.sin(2 * w * k) * np.exp(-t * 3)
        out[:, ch] = y * (1 + (.16 if ch else -.16) * np.sin(2 * np.pi * 4.6 * t))
    return out * (vel * np.exp(-t * d) * np.minimum(1, t / .004) * np.clip((long + 1.2 - t) / 1.1, 0, 1) ** 2)[:, None]


def bass(m, long, vel):
    t = np.arange(int((long + .2) * SR)) / SR; w = 2 * np.pi * hz(m) * t; y = np.sin(w) + .35 * np.sin(2 * w) * np.exp(-t * 4) + .12 * np.sin(3 * w) * np.exp(-t * 9) + .05 * rnd.normal(size=len(t)) * np.exp(-t * 90)
    return np.repeat((y * vel * np.exp(-t * .9) * np.minimum(1, t / .006) * np.clip((long + .1 - t) / .1, 0, 1))[:, None], 2, 1)


def brush(kind):
    n = int(.5 * SR); t = np.arange(n) / SR; x = rnd.normal(size=(n, 2))
    if kind == "kick": y = np.sin(2 * np.pi * (46 * t + 26 * (1 - np.exp(-t * 34)) / 34 * 1.)) * np.exp(-t * 13); return np.repeat(y[:, None], 2, 1)
    if kind == "rim": return band(x * np.exp(-t * 75)[:, None], 900, 5200) * 1.6
    if kind == "hat": return band(x * np.exp(-t * 60)[:, None], 6500, 13000)
    return band(x * (np.minimum(1, t / .07) * np.exp(-t * 9))[:, None], 1800, 7000)      # 솔로 쓰는 소리


def verse(first=False, last=False):
    """열여섯 박 한 도막. first 는 북 없이 조용히, last 는 여덟 박 만에 맺는다"""
    return tune_(first, last)


def music():
    """마흔 박: 동상과 어귀는 건반만, 천장에서 북이 들어오고, 밖을 내다보는 끝에서 맺는다"""
    m = np.zeros((N + SR * 6, 2))
    for at, q in ((0, tune_(True, False)), (16, tune_(False, False)), (32, tune_(False, True))): add(m, q, at * BEAT)
    return m


def tune_(first, last, mine=None):
    """Fmaj9 → Em7 A7 → Dm9 → G13 Bbmaj7. 비 오는 저녁에 천천히 걷는 곡"""
    m = np.zeros((SR * 15, 2)); keys = np.zeros_like(m); low = np.zeros_like(m); drum = np.zeros_like(m); b = lambda x: x * BEAT
    chords = ((0, 1.9, (50, 57, 60, 64, 65)), (2, 1.9, (53, 57, 59, 64)), (4, 4.6, (53, 57, 60, 64, 67))) if last else ((0, 3.4, (53, 57, 60, 64, 67)), (4, 1.9, (52, 55, 59, 62)), (6, 1.9, (49, 55, 59, 64)), (8, 3.4, (50, 57, 60, 64, 65)), (12, 1.9, (53, 57, 59, 64)), (14, 2., (58, 62, 65, 69)))
    for at, long, notes in chords:
        for i, q in enumerate(notes): add(keys, rhodes(q, b(long), .34 + .03 * rnd.random()), b(at) + .018 * i + .006 * rnd.random(), .30, (i - 2) * .12)
        if long > 3: [add(keys, rhodes(q, b(1.2), .24), b(at + 2.5) + .010 * i, .26, (i - 1) * .15) for i, q in enumerate(notes[2:])]
    lead = ((0, .9, 77, .40), (1, .45, 76, .34), (1.5, .45, 74, .34), (2, .9, 71, .38), (3, .9, 74, .36), (4, 1.4, 72, .42), (5.5, 2.4, 79, .30)) if last else ((1, .9, 76, .42), (2, .45, 74, .34), (2.5, 1.4, 72, .40), (4.5, .45, 71, .34), (5, .9, 74, .42), (6, 1.8, 67, .38), (8.5, .45, 69, .34), (9, .45, 72, .38), (9.5, .9, 76, .46), (10.5, 1.3, 74, .40), (12, .45, 72, .36), (12.5, .45, 74, .40), (13, .95, 79, .48), (14, 2., 77, .44))
    if first: lead = [q for q in lead if q[0] >= 4 or q[0] < 1]
    if mine is not None: lead = mine      # 다른 가락(빈 것이면 화음만)
    for at, long, q, v in lead:
        add(keys, rhodes(q, b(long), v), b(at) + .012 * rnd.random(), .42, .10)
    roots = ((0, 1.8, 38), (2, 1.8, 43), (4, 4., 41)) if last else ((0, 1.6, 41), (2.5, 1.2, 36), (4, 1.7, 40), (6, 1.7, 45), (8, 1.6, 38), (10.5, 1.2, 45), (12, 1.7, 43), (14, 1.8, 46))
    if first: roots = [q for q in roots if q[0] >= 8]
    for at, long, q in roots: add(low, bass(q, b(long), .5), b(at), .46)
    for k in range(8 if first else 0, 4 if last else 16):      # 천장 컷부터 가만히 들어오는 북
        if k % 4 in (0,): add(drum, brush("kick"), b(k), .34)
        if k % 4 == 2: add(drum, brush("kick"), b(k + .5), .20); 
        if k % 2 == 1: add(drum, brush("rim"), b(k), .16, -.2)
        add(drum, brush("sweep"), b(k), .055, .25)
        for h in (0, .54): add(drum, brush("hat"), b(k + h), .045 if h else .07, .3)
    keys = band(keys, 90, 5200); return hall(keys, 2.4, .30) + low + hall(drum, .9, .18)


def ramp(*pts): return np.interp(np.arange(N) / SR, *zip(*pts))[:, None]
def bed(p, start=0.):
    x = load(p)[int(start * SR):]; return np.concatenate([x] * (1 + N // len(x)))[:N]
def level(x, db): return x * 10 ** (db / 20) / (np.sqrt((x ** 2).mean()) + 1e-9)


def noises():
    """0 비 맞는 동상 / 3 어귀 / 6 천장 / 8.25 빗속 우산(10.92~12.5 접음) / 12.75 가게 앞 / 16.5 들어감 / 19.5 주방 / 23.25 2층 / 26.25 비를 내다봄 / 30"""
    m = np.zeros((N, 2)); R = ramp; out = level(bed(A / "weather/rain_heavy.ogg", 3), -25); um = level(band(bed(A / "town10/beds/rain_umbrella.ogg", 6), 300), -27); roof = level(band(bed(A / "weather/roof.ogg", 2), 60, 2600), -30)
    m += out * R((0, .9), (2.9, .95), (3.1, .85), (5.9, .75), (6.1, .28), (8.2, .25), (8.3, .95), (10.7, .9), (11.6, .45), (12.8, .22), (16.5, .20), (17.1, .10), (19.5, .05), (23.2, .03), (23.3, .07), (26.2, .08), (26.3, .45), (28.0, .62), (30, .7))
    m += um * R((0, 0), (8.2, 0), (8.3, 1), (10.8, 1), (11.25, 0), (26.9, 0), (28.0, .5), (30, .6)); m += roof * R((0, 0), (2.9, 0), (3.1, .25), (5.9, .5), (6.1, 1.1), (8.2, 1.1), (8.3, 0), (10.9, 0), (11.8, 1), (16.4, .85), (17.5, .35), (19.5, .2), (23.3, .5), (26.2, .5), (26.3, .9), (30, .7))
    diners, wok, boil = level(bed(B / "bed_diners.ogg", 4), -30), level(bed(B / "bed_wok.ogg", 1), -32), level(bed(B / "bed_boil.ogg", 5), -35); room = diners + .8 * wok + .8 * boil
    m += band(room, 80, 700) * R((0, 0), (12.7, 0), (12.9, .5), (16.4, .8), (16.8, 0), (30, 0)) + diners * R((0, 0), (16.45, 0), (17., .55), (17.9, 1), (19.5, 1.0), (19.6, .6), (23.2, .6), (23.3, 1.35), (26.2, 1.35), (26.3, 0), (30, 0)) + (wok + boil) * R((0, 0), (16.45, 0), (17.9, .8), (19.4, .9), (19.6, 1.7), (23.2, 1.7), (23.3, .15), (26.2, .15), (26.3, 0), (30, 0))
    step = 14 / 13 / 2; wet = [load(A / f"town10/steps/wet_{i}.ogg") for i in range(8)]; dry = [load(A / f"town10/steps/concrete_{i}.ogg") for i in range(8)]; wood = [load(A / f"story/step_wood_{i}.ogg") for i in range(3)]
    t = 8.47; i = 0
    while t < 12.7: add(m, wet[i % 8] if t < 11.1 else dry[i % 8], t, .50 if t < 11.1 else .30, .06 * (-1) ** i); t += step; i += 1
    t = 12.95
    while t < 15.0: add(m, dry[i % 8], t, .26, .25 - .08 * (t - 12.9)); t += step; i += 1
    for i, t in enumerate((16.85, 17.45, 18.1, 18.75)): add(m, (dry[i + 2] if i < 1 else wood[i % 3]), t, .30, .05 * (-1) ** i)
    t = 26.5; i = 0
    while t < 29.4: add(m, dry[i % 8] if t < 27.6 else wet[i % 8], t, .24 - .04 * (t - 26.5), -.1); t += step; i += 1
    c = [load(A / f"story/cloth_{i}.ogg") for i in range(2)]; add(m, c[1], 10.15, .20, -.5); add(m, c[0], 11.0, .5); add(m, c[1], 11.55, .35); add(m, load(B / "shut_0.ogg"), 12.2, .28); add(m, c[1], 26.95, .22, -.1); add(m, c[0], 27.5, .32, -.1)      # 우산을 접고, 끝에서는 편다
    door = sorted((A / "story").glob("door_slide*.ogg"))[0]; add(m, load(door), 16.32, .50, .08); add(m, load(sorted((A / "story").glob("cloth_soft*.ogg"))[0]), 17.75, .8); add(m, c[0], 17.95, .28, .2)
    for f, t, g, p in (("clank_1", 18.25, .16, -.4), ("bowl_1", 18.8, .22, -.3), ("sizzle_1", 18.55, .16, -.5), ("sizzle_1", 19.7, .30, .1), ("clank_1", 20.5, .22, -.2), ("clank_1", 21.9, .18, .2), ("bowl_1", 22.6, .32, .3), ("bowl_1", 24.2, .14, -.3), ("bowl_1", 25.4, .12, .3)): add(m, load(B / f"{f}.ogg"), t, g, p)
    return m


def master(x, peak=.89):
    x = x * ramp((0, 0), (.12, 1), (LONG - 1.6, 1), (LONG, 0)); x = np.tanh(x * 1.15 / max(1e-9, np.percentile(np.abs(x), 99.95)) * .8); return x / np.abs(x).max() * peak


def save(x, p):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", str(p)], input=x.astype(np.float32).tobytes(), check=True)


if __name__ == "__main__":
    tune = music()[:N]; tune *= 10 ** (-21 / 20) / np.sqrt((tune ** 2).mean()); fx = noises()
    save(master(tune * ramp((0, .6), (3, .8), (6, 1), (16.5, 1), (17.5, .85), (26, .85), (26.5, 1.05), (30, 1.05)) + fx), sys.argv[1])
    if "--dry" in sys.argv: save(master(tune), sys.argv[sys.argv.index("--dry") + 1])
    for i in range(int(LONG)): s = slice(i * SR, i * SR + SR); print(i, "음악 %.0f dB 소리 %.0f dB" % tuple(20 * np.log10(np.sqrt((q[s] ** 2).mean()) + 1e-9) for q in (tune, fx)))
