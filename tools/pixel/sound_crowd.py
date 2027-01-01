"""일본에서 녹음한 CC0 웅성거림 네 개를 고르게 다듬어 game/pixel/sound/ 에 둔다.   python3 tools/pixel/sound_crowd.py 원본폴더
고함이나 그릇 소리처럼 한 번 튀는 것은 눌러, 되풀이되어도 알아채지 못하게 한다. 원본은 공유 폴더 audio/pixel_src/ 의 번호.mp3"""
import subprocess, sys
from pathlib import Path
import numpy as np
import score as s
OUT = {"bed_kyoto": (13648, .4, 13.6, 90, 9000, 2.), "bed_ueno": (840738, 2, 62, 130, 7000, 2.), "bed_osaka": (785169, 176, 236, 130, 6000, 6.), "bed_nara_1": (785163, 176, 236, 100, 11000, 5.), "bed_nara_2": (785163, 536, 596, 100, 11000, 5.)}


def calm(x, most):
    """0.3초의 크기가 둘레 여섯 초의 가운데값에서 most dB 넘게 솟으면 그만큼 내리고, 느린 출렁임은 반으로"""
    k = s.SR // 50; n = len(x) // k; e = np.convolve(np.pad((x[:n * k] ** 2).mean(1).reshape(n, k).mean(1), 7, "edge"), np.hanning(15) / 7, "valid") ** .5 + 1e-7
    mid = np.array([np.median(e[max(0, i - 150):i + 150]) for i in range(n)]); d = 20 * np.log10(e / mid); g = -np.maximum(0, d - most) * .85 - .5 * 20 * np.log10(mid / np.median(mid)); g = np.convolve(np.pad(g, 5, "edge"), np.hanning(11) / 5, "valid"); return x * 10 ** (np.interp(np.arange(len(x)) / k, np.arange(n) + .5, g) / 20)[:, None]


if __name__ == "__main__":
    for name, (i, a, b, lo, hi, most) in OUT.items():
        x = s.load(Path(sys.argv[1]) / f"{i}.mp3")[int(a * s.SR):int(b * s.SR)]; x = s.level(calm(s.band(x, lo, hi), most), -22); x = np.clip(x, -.9, .9)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(s.SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-b:a", "112k", str(s.B / f"{name}.ogg")], input=x.astype(np.float32).tobytes(), check=True); print(name, "%.1f초 꼭대기비 %.0f" % (len(x) / s.SR, 20 * np.log10(abs(x).max() / (x ** 2).mean() ** .5)))
