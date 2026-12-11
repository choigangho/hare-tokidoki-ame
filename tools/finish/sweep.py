"""감수 바퀴(sweep): 걷는 길 전체를 일정 간격으로 따라가며 눈높이 사진을 4 방향으로 찍고, 구역별 모아 보기 사진 + 자리표를 만듦.

  python3 tools/finish/sweep.py --out ~/hare-cache/sweep/r1 [--step 8] [--zone x0,y0,x1,y1] [--paths L17,S4,...]
         [--godot ~/hare-cache/bin/godot_bg] [--render forward_plus|mobile|gl_compatibility] [--batch 60] [--dry]

- 길(world_v10.json paths, play 범위 안) 위 점마다: 앞·뒤·왼·오른쪽 4장, 눈높이 1.6 m(절대 높이로 줘서 굴·실내·다리도 맞음).
  사진기는 game10/finish/Look10.tscn(--sky=overcast: 비·필름색 끄고 모양만). 배치마다 Godot 한 번(로딩 몇 십 초).
- 결과: <out>/shots/*.png, <out>/sheets/<구역>_NN.jpg(한 줄 = 한 자리 4장, 왼쪽 위에 번호), <out>/index.json
  (번호 → 길 id·호 길이·x,y,z·방향). 감수하는 쪽은 모아 보기에서 이상한 칸 번호를 적고 index.json 으로 자리를 찾음.
- 이미 찍은 사진은 건너뜀(중간에 끊겨도 이어서). --dry 는 자리표만.
- 맥: 화면 안 빼앗게 godot_bg(백그라운드 실행 래퍼)를 --godot 로. 클라우드: VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a 로 감싸서.
"""
import argparse, json, math, os, shlex, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
EYE = 1.6


def dense(pts, step):
    """길 선을 step m 마다 자름: [(s, x, y, z, 방향(도))]."""
    out, s0 = [], 0.0
    for a, b in zip(pts, pts[1:]):
        L = math.dist(a[:2], b[:2])
        if L < 1e-6: continue
        hd = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        u = (step - s0 % step) % step if out else 0.0
        while u <= L + 1e-6:
            t = u / L
            out.append((s0 + u, a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, hd))
            u += step
        s0 += L
    return out


def in_play(P, x):
    pl = P.get("play")
    return pl is None or (pl[0] - 0.5 <= x <= pl[1] + 0.5)


def plan(W, step, zone, only):
    rows = []
    for P in W["paths"]:
        if only and P["id"] not in only: continue
        pts = [p[:3] for p in P["pts"]]
        if len(pts) < 2: continue
        for s, x, y, z, hd in dense(pts, step):
            if not in_play(P, x): continue
            if zone and not (zone[0] <= x <= zone[2] and zone[1] <= y <= zone[3]): continue
            rows.append(dict(path=P["id"], kind=P["kind"], s=round(s, 1), at=[round(x, 2), round(y, 2), round(z, 2)], heading=round(hd, 1)))
    for k, r in enumerate(rows): r["n"] = k
    return rows


def zone_of(r):
    """모아 보기 묶음 이름: 10 m 격자 대신 길 id 앞부분(같은 골목끼리)."""
    return r["path"].split("#")[0].split(":")[0]


def shots_of(r):
    x, y, z = r["at"]; h = r["heading"]
    names = ("F", "B", "L", "R")
    return [(f"{r['n']:04d}{nm}", x, y, -(z + EYE), (h + d) % 360, -5 if nm in "FB" else 0) for nm, d in zip(names, (0, 180, -90, 90))]


def run_batch(args, batch, shots_dir):
    look = ";".join(f"{x},{y},{h},{hd},{pt},{nm}" for nm, x, y, h, hd, pt in batch)
    cmd = shlex.split(args.godot) + ["--path", ROOT, "--rendering-method", args.render, "res://game10/finish/Look10.tscn", "--",
                                "--notitle", "--sky=overcast", f"--look={look}", f"--look-out={shots_dir}", f"--look-wait={args.wait}"]
    if args.wrap: cmd = shlex.split(args.wrap) + cmd
    print("[sweep] 찍기", len(batch), "장 →", shots_dir, flush=True)
    try:
        subprocess.run(cmd, check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=120 + len(batch) * args.per_shot + args.wait)
    except subprocess.TimeoutExpired:
        print("[sweep] 시간 넘김 — 찍힌 것만 쓰고 다음 배치(다시 돌리면 빠진 것만 찍음)", flush=True)


def sheets(rows, shots_dir, out_dir, per=6):
    from PIL import Image, ImageDraw
    os.makedirs(out_dir, exist_ok=True)
    groups = {}
    for r in rows: groups.setdefault(zone_of(r), []).append(r)
    made = []
    for g, rs in groups.items():
        for k in range(0, len(rs), per):
            part = rs[k:k + per]
            W_, H_ = 320, 180
            S = Image.new("RGB", (W_ * 4, H_ * len(part)), (30, 30, 30))
            d = ImageDraw.Draw(S)
            for j, r in enumerate(part):
                for i, (nm, *_rest) in enumerate(shots_of(r)):
                    f = os.path.join(shots_dir, nm + ".png")
                    if os.path.exists(f): S.paste(Image.open(f).convert("RGB").resize((W_, H_)), (i * W_, j * H_))
                    d.rectangle([i * W_, j * H_, i * W_ + 74, j * H_ + 14], fill=(0, 0, 0))
                    d.text((i * W_ + 3, j * H_ + 2), nm, fill=(255, 220, 80))
            fn = os.path.join(out_dir, f"{g}_{k // per:02d}.jpg"); S.save(fn, quality=80); made.append(fn)
    return made


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--world", default=os.path.join(ROOT, "docs/design/v10/world_v10.json"))
    ap.add_argument("--out", required=True)
    ap.add_argument("--step", type=float, default=8.0)
    ap.add_argument("--zone", default="")
    ap.add_argument("--paths", default="")
    ap.add_argument("--godot", default="godot")
    ap.add_argument("--wrap", default="", help="클라우드: 'xvfb-run -a'")
    ap.add_argument("--render", default="forward_plus")
    ap.add_argument("--batch", type=int, default=60)
    ap.add_argument("--wait", type=float, default=12.0)
    ap.add_argument("--per-shot", type=float, default=6.0, help="한 장 시간 한도(초). 클라우드 소프트웨어 렌더는 40")
    ap.add_argument("--dry", action="store_true")
    a = ap.parse_args()
    W = json.load(open(a.world))
    zone = [float(v) for v in a.zone.split(",")] if a.zone else None
    rows = plan(W, a.step, zone, set(a.paths.split(",")) if a.paths else None)
    os.makedirs(a.out, exist_ok=True)
    json.dump(dict(step=a.step, eye=EYE, rows=rows), open(os.path.join(a.out, "index.json"), "w"), ensure_ascii=False, indent=0)
    allshots = [s for r in rows for s in shots_of(r)]
    print(f"[sweep] 자리 {len(rows)}곳, 사진 {len(allshots)}장 (약 {len(allshots) * 2.5 / 60:.0f}분 + 배치 로딩)")
    if a.dry: return
    shots_dir = os.path.join(a.out, "shots"); os.makedirs(shots_dir, exist_ok=True)
    todo = [s for s in allshots if not os.path.exists(os.path.join(shots_dir, s[0] + ".png"))]
    for k in range(0, len(todo), a.batch):
        run_batch(a, todo[k:k + a.batch], shots_dir)
    made = sheets(rows, shots_dir, os.path.join(a.out, "sheets"))
    miss = sum(1 for s in allshots if not os.path.exists(os.path.join(shots_dir, s[0] + ".png")))
    print(f"[sweep] 모아 보기 {len(made)}장, 빠진 사진 {miss}장 → {a.out}/sheets")


if __name__ == "__main__":
    main()
