#!/usr/bin/env python3
"""성능 기준선 비교: python3 tools/bench/compare.py 이전.json 새.json [--warn 10]
자리마다 fps·1%최저·draw·삼각형·메모리 차이(%)를 표로. 나빠진 것(fps 낮아짐, 나머지 높아짐)이 --warn % 넘으면 ⚠, 끝에 종료코드 1."""
import json, sys

def load(p):
    d = json.load(open(p, encoding="utf-8"))
    return d["meta"], {s["name"]: s for s in d["spots"]}

def main():
    a = [x for x in sys.argv[1:] if not x.startswith("--")]
    warn = 10.0
    if "--warn" in sys.argv:
        warn = float(sys.argv[sys.argv.index("--warn") + 1]); a = [x for x in a if x != str(sys.argv[sys.argv.index("--warn") + 1])]
    if len(a) != 2:
        sys.exit(__doc__)
    ma, A = load(a[0]); mb, B = load(a[1])
    for k in ("renderer", "gpu", "resolution", "quality", "scaling_3d"):
        if ma.get(k) != mb.get(k):
            print(f"※ 조건이 다름: {k}: {ma.get(k)} → {mb.get(k)} (비교가 공정하지 않음)")
    cols = [("fps_avg", "fps", True), ("fps_1pct_low", "1%최저", True), ("draw_calls", "draw", False),
            ("triangles", "삼각형", False), ("mem_static_mb", "메모리MB", False), ("video_mem_mb", "영상MB", False)]
    bad = 0
    print("%-20s" % "자리" + "".join("%-22s" % c[1] for c in cols))
    for n in B:
        if n not in A:
            print("%-20s (새 자리)" % n); continue
        row = "%-20s" % n
        for k, _, higher_better in cols:
            x, y = A[n][k], B[n][k]
            pct = (y - x) / x * 100 if x else 0.0
            worse = (pct < -warn) if higher_better else (pct > warn)
            bad += worse
            row += "%-22s" % (f"{x:g}→{y:g} ({pct:+.0f}%)" + ("⚠" if worse else ""))
        print(row)
    for n in A:
        if n not in B: print("%-20s (새 쪽에 없음)" % n)
    print(f"\n나빠진 칸 {bad}개 (기준 {warn:g}%)")
    sys.exit(1 if bad else 0)

main()
