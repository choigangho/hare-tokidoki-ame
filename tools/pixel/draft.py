"""초안을 잇는다(15장/초, 겹치는 자리는 풀며 넘긴다): python3 tools/pixel/draft.py 나올.mp4 소리.wav 장폴더"""
import json, os, subprocess, sys
from pathlib import Path
from PIL import Image
FILM = json.loads((Path(__file__).resolve().parents[2] / f"game/pixel/{os.environ.get('EDIT', 'edit')}.json").read_text())      # 다른 가게 편은 EDIT=edit_shops
LIST = FILM.get("order") or [[n, 0, k, 0] for n, k in FILM["shoot"].items()]
START = []; t = 0.
for c, a, n, o in LIST: START.append(t - o); t = t - o + n
LONG = t
if __name__ == "__main__":
    out, wav, d = sys.argv[1:4]; far = {}
    have = {c[0]: {int(n[4:8]): n for n in os.listdir(d) if n.startswith(c[0] + "_") and n.endswith(".png")} for c in LIST}
    q = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "960x540", "-r", "15", "-i", "-", "-i", wav, "-c:v", "libx264", "-crf", "20", "-preset", "medium", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-shortest", "-movflags", "+faststart", out], stdin=subprocess.PIPE)

    def shot(i, t):
        c, a = LIST[i][:2]; f = round((t - START[i] + a) * 30); j = min(have[c], key=lambda v: abs(v - f)); far[c] = max(far.get(c, 0), abs(j - f)); return Image.open(f"{d}/{have[c][j]}").convert("RGB")
    for n in range(int(LONG * 15 + 1e-6)):
        t = n / 15; i = max(j for j in range(len(LIST)) if START[j] <= t + 1e-6); im = shot(i, t); o = LIST[i][3]
        if i and o and t - START[i] < o: u = (t - START[i]) / o; im = Image.blend(shot(i - 1, t), im, u * u * (3 - 2 * u))
        if LONG - t < .3: im = Image.blend(im, shot(0, 0.), min(1., (.3 - LONG + t) / .22))      # 처음 장과 가장자리 밝기까지 맞춰 되돌아간다
        q.stdin.write(im.resize((960, 540), Image.NEAREST).tobytes())
    q.stdin.close(); print("ffmpeg", q.wait(), "%.2f초" % LONG, "어긋난 장", {c: v for c, v in far.items() if v > 1})
