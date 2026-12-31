"""행인의 걸음을 자리만으로 잰다: python3 tools/pixel/gait.py 적은파일.json
적는 법: cd game && godot --headless --path . res://pixel/Street.tscn -- --shots /tmp/x x --folk-log=적은파일.json (1분 안에 끝난다. --folk-seed= 로 다른 사람들)"""
import json, math, sys
D = json.load(open(sys.argv[1])); FPS = 1 / (D[1][0] - D[0][0]); W = 3      # 앞뒤 W 장의 자리로 속도를 잰다
way = {}
for i, (t, x, y, z, folk) in enumerate(D):
    for f in folk:
        if not f[11]: way.setdefault(f[0], {})[i] = f
wrap = lambda a: (a + math.pi) % math.tau - math.pi
n = back = side = jerk = spin = 0; worst = []; push = []; bump = 0; pairs = 0; still = 0
for who, p in way.items():
    run = 0; last = None
    for i in sorted(p):
        if i - W not in p or i + W not in p: continue
        a, b, f = p[i - W], p[i + W], p[i]; v = ((b[2] - a[2]) * FPS / 2 / W, (b[3] - a[3]) * FPS / 2 / W); s = math.hypot(*v); n += 1
        if s < .12: still += 1; run = 0; last = v; continue
        off = abs(wrap(math.atan2(v[0], v[1]) - f[4])); B = off > 1.75; back += B; side += .6 < off <= 1.75
        run = run + 1 if B else 0
        if run == 6: worst.append((D[i][0], f[1], round(f[2], 1), round(f[3], 1), f[8], f[6], round(s, 2)))
        if last: jerk += math.hypot(v[0] - last[0], v[1] - last[1]) * FPS > 4.
        spin += abs(wrap(b[4] - a[4])) * FPS / 2 / W > 3.; last = v
        ex, ey, ez = D[i][1:4]; r = math.hypot(f[2] - ex, f[3] - ez)
        if ey < 3 and 2 < r < 9: push.append(((v[1] * (f[3] - ez) > 0) - (v[1] * (f[3] - ez) < 0)) * (abs(v[1]) > .25))
for t, x, y, z, folk in D[::5]:
    for i, f in enumerate(folk):
        for g in folk[:i]:
            if f[9] or g[9] or f[11] or g[11]: continue
            d = math.hypot(f[2] - g[2], f[3] - g[3]); pairs += 1; bump += d < .34
hit = sum(any(math.hypot(f[2] - x, f[3] - z) < .7 and .2 < y < 1.9 for f in folk) for t, x, y, z, folk in D)
print(f"사람 {len(way)}, 움직인 장 {n - still}: 뒷걸음 {100 * back / (n - still):.2f}% ({len(worst)}번), 옆걸음 {100 * side / (n - still):.2f}%, 덜컥 {100 * jerk / (n - still):.2f}%, 홱 돌기 {100 * spin / (n - still):.2f}%")
print(f"겹친 짝 {bump} / {pairs}, 카메라에서 옆으로 밀려나는 쪽 {sum(push) / max(1, len(push)):+.3f} (0 이면 모른다), 카메라가 뚫은 장 {hit}")
for w in worst[:12]: print("  뒷걸음", w)
