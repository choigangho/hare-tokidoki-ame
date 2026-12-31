"""X 에 올릴 영상의 음악과 소리. 음악은 여기서 소리 물결을 셈해 만든 우리 곡이고, 효과음은 저장소의 CC0 녹음(각 폴더 CREDITS.md)만 쓴다.
python3 tools/pixel/score.py 나올.wav [--dry 음악만.wav]   길이와 때는 아래 표를 고친다. 80박이라 한 박이 0.75초, 컷은 박에 맞춘다."""
import subprocess, sys
from pathlib import Path
import numpy as np

SR = 48000; BEAT = .75; LONG = 12.; A = Path(__file__).resolve().parents[2] / "game/assets/audio"; B = A.parents[1] / "pixel/sound"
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


def music():
    """Fmaj9 → Em7 A7 → Dm9 → G13 Bbmaj7. 비 오는 저녁에 천천히 걷는 곡"""
    m = np.zeros((N + SR * 3, 2)); keys = np.zeros_like(m); low = np.zeros_like(m); drum = np.zeros_like(m); b = lambda x: x * BEAT
    for at, long, notes in ((0, 3.4, (53, 57, 60, 64, 67)), (4, 1.9, (52, 55, 59, 62)), (6, 1.9, (49, 55, 59, 64)), (8, 3.4, (50, 57, 60, 64, 65)), (12, 1.9, (53, 57, 59, 64)), (14, 2., (58, 62, 65, 69))):
        for i, q in enumerate(notes): add(keys, rhodes(q, b(long), .34 + .03 * rnd.random()), b(at) + .018 * i + .006 * rnd.random(), .30, (i - 2) * .12)
        if long > 3: [add(keys, rhodes(q, b(1.2), .24), b(at + 2.5) + .010 * i, .26, (i - 1) * .15) for i, q in enumerate(notes[2:])]
    for at, long, q, v in ((1, .9, 76, .42), (2, .45, 74, .34), (2.5, 1.4, 72, .40), (4.5, .45, 71, .34), (5, .9, 74, .42), (6, 1.8, 67, .38), (8.5, .45, 69, .34), (9, .45, 72, .38), (9.5, .9, 76, .46), (10.5, 1.3, 74, .40), (12, .45, 72, .36), (12.5, .45, 74, .40), (13, .95, 79, .48), (14, 2., 77, .44)):
        add(keys, rhodes(q, b(long), v), b(at) + .012 * rnd.random(), .42, .10)
    for at, long, q in ((0, 1.6, 41), (2.5, 1.2, 36), (4, 1.7, 40), (6, 1.7, 45), (8, 1.6, 38), (10.5, 1.2, 45), (12, 1.7, 43), (14, 1.8, 46)): add(low, bass(q, b(long), .5), b(at), .46)
    for k in range(4, 16):      # 두 마디째부터 가만히 들어오는 북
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
    """0~5.25 빗속(4.2 에 지붕 밑으로) / 5.25~9 가게 앞 / 9~12 문을 열고 들어감"""
    m = np.zeros((N, 2)); out = level(bed(A / "weather/rain_heavy.ogg", 3), -25); um = level(band(bed(A / "town10/beds/rain_umbrella.ogg", 6), 300), -27); roof = level(band(bed(A / "weather/roof.ogg", 2), 60, 2600), -31)
    m += out * ramp((0, 1), (3.6, .95), (4.6, .42), (5.2, .36), (5.3, .22), (9.0, .20), (9.6, .10), (12, .05)); m += um * ramp((0, 1), (3.9, 1), (4.3, 0), (12, 0)); m += roof * ramp((0, 0), (3.6, 0), (4.6, 1), (5.3, .9), (9, .85), (10, .35), (12, .2))
    room = level(bed(B / "bed_diners.ogg", 4), -30) + level(bed(B / "bed_wok.ogg", 1), -34) + level(bed(B / "bed_boil.ogg", 5), -37)
    m += band(room, 80, 700) * ramp((0, 0), (5.2, 0), (5.4, .5), (8.9, .8), (9.3, 0), (12, 0)) + room * ramp((0, 0), (8.95, 0), (9.5, .55), (10.4, 1), (12, 1.15))
    step = 14 / 13 / 2; wet = [load(A / f"town10/steps/wet_{i}.ogg") for i in range(8)]; dry = [load(A / f"town10/steps/concrete_{i}.ogg") for i in range(8)]; wood = [load(A / f"story/step_wood_{i}.ogg") for i in range(3)]
    t = .22; i = 0
    while t < 5.2: add(m, wet[i % 8] if t < 4.4 else dry[i % 8], t, .50 if t < 4.4 else .30, .06 * (-1) ** i); t += step; i += 1
    t = 5.45
    while t < 7.5: add(m, dry[i % 8], t, .26, .25 - .08 * (t - 5.4)); t += step; i += 1
    for i, t in enumerate((9.35, 9.95, 10.6, 11.25)): add(m, (dry[i + 2] if i < 1 else wood[i % 3]), t, .30, .05 * (-1) ** i)
    c = [load(A / f"story/cloth_{i}.ogg") for i in range(2)]; add(m, c[0], 4.05, .55); add(m, c[1], 4.40, .35); add(m, load(B / "shut_0.ogg"), 4.62, .30)      # 우산을 접는다
    door = sorted((A / "story").glob("door_slide*.ogg"))[0]; add(m, load(door), 8.82, .50, .08); add(m, load(sorted((A / "story").glob("cloth_soft*.ogg"))[0]), 10.25, .8); add(m, c[0], 10.45, .28, .2)
    for f, t, g, p in (("clank_1", 10.75, .16, -.4), ("bowl_1", 11.3, .22, -.3), ("sizzle_1", 11.05, .16, -.5)): add(m, load(B / f"{f}.ogg"), t, g, p)
    return m


def master(x, peak=.89):
    x = x * ramp((0, 0), (.12, 1), (LONG - 1.0, 1), (LONG, 0)); x = np.tanh(x * 1.15 / max(1e-9, np.percentile(np.abs(x), 99.95)) * .8); return x / np.abs(x).max() * peak


def save(x, p):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", str(p)], input=x.astype(np.float32).tobytes(), check=True)


if __name__ == "__main__":
    tune = music()[:N]; tune *= 10 ** (-21 / 20) / np.sqrt((tune ** 2).mean()); fx = noises()
    save(master(tune * ramp((0, .55), (2.5, .85), (5.2, 1), (9, 1), (10, .85), (12, .85)) + fx), sys.argv[1])
    if "--dry" in sys.argv: save(master(tune), sys.argv[sys.argv.index("--dry") + 1])
    for i in range(int(LONG)): s = slice(i * SR, i * SR + SR); print(i, "음악 %.0f dB 소리 %.0f dB" % tuple(20 * np.log10(np.sqrt((q[s] ** 2).mean()) + 1e-9) for q in (tune, fx)))
