"""더 곱게 빚은 사람. 뼈대와 동작은 people.py 것을 그대로 쓰고, 몸·옷·머리카락·손가락을 이어진 덩이로 빚어 1 m 에 144점으로 찍는다(figure.cpp).
손에 든 것과 모자는 people.py 의 그림을 깊이대로 겹친다. 사람마다 다른 것은 CAST 의 표만 읽는다."""
import ctypes, math, os, subprocess, tempfile
from pathlib import Path
import numpy as np
import people
from people import V, bend

HERE = Path(__file__).parent
SCALE = 1.5
FINE = {*"nagi_under nagi_folded nagi_gaze coat_walk girl_under girl_folded girl_walk suit_idle suit_walk aunt_walk student_walk grandpa_walk worker_walk".split(), *"suit_eat grandpa_sit girl_eat worker_drink student_talk aunt_talk chef_toss chef_pluck mate_wipe mate_note mate_pin mate_bow coat_listen reader_page mt_suit_in mt_suit_out mt_girl_in mt_girl_out mt_grandpa_in mt_grandpa_out mt_worker_in mt_worker_out mt_student_meet mt_aunt_meet mt_mate_meet mt_wokker_toss".split()}      # 곱게 찍을 동작. draw.py 가 people.CLIPS 와 own/ 의 동작 가운데 여기 든 것만 이 파일로 찍는다(그림 메모리가 두 배라 다 넣지 않는다)
_lib = None


def lib():
    global _lib
    if _lib is None:
        src = HERE / "figure.cpp"; so = Path(tempfile.gettempdir()) / f"hare_figure_{int(src.stat().st_mtime)}.so"
        if not so.exists():
            part = so.with_suffix(f".{os.getpid()}"); subprocess.run(["g++", "-O3", "-march=native", "-ffast-math", "-std=c++17", "-shared", "-fPIC", str(src), "-o", str(part)], check=True); part.replace(so)
        _lib = ctypes.CDLL(str(so))
    return _lib


unit = lambda v: v / (np.linalg.norm(v) + 1e-9)
def across(u, f):
    """축 u 와 앞쪽 f 로 옆·위·앞 세 방향을 세운다"""
    u = unit(u); f = unit(f - u * np.dot(f, u)); return np.cross(u, f), u, f


class Clay:
    def __init__(self): self.p, self.prof, self.mats, self.g = [], [], [], 0
    def mat(self, m):
        if m not in self.mats: self.mats.append(m)
        return self.mats.index(m)
    def part(self): self.g += 1
    def add(self, kind, a, b, m, k, R=(0,) * 3, U=(0,) * 3, F=(0,) * 3, ra=0, rb=0, cut=0, amp=0, freq=1, seed=0, first=0, count=0, thick=0, gap=(0, 0), flat=((0, 0, 0), 1), pleat=0, r=None):
        c = (a + b) / 2; r = r if r is not None else np.linalg.norm(b - a) / 2 + max(ra, rb)
        self.p.append([kind, self.g, k, self.mat(m), cut, amp, freq, seed, *a, *b, ra, rb, *R, *U, *F, first, count, thick, *gap, *flat[0], flat[1], pleat, *c, r + abs(amp) + .006])
    def rod(self, a, b, ra, rb, m, k=.0, front=None, **w):
        if front is not None: w["R"], w["U"], w["F"] = across(b - a, front)
        elif w.get("amp"): w["R"], w["U"], w["F"] = across(b - a, V(.01, 0, 1) if abs(unit(b - a)[2]) < .9 else V(0, 1, 0))
        self.add(0, a, b, m, k, ra=ra, rb=rb, **w)
    def loft(self, a, b, prof, front, m, k=.0, up=None, **w):
        R, U, F = across(up if up is not None else b - a, front); first = len(self.prof)
        prof = [tuple(q) + (0,) * (4 - len(q)) for q in prof]; self.prof += prof; top = max(max(q[1], q[2] + abs(q[3])) for q in prof)
        self.add(1, a, b, m, k, R, U, F, first=first, count=len(prof), r=math.hypot(np.linalg.norm(b - a) / 2, top) + w.get("thick", 0), **w)
    def cord(self, pts, rs, m, k=.0, **w):
        for i in range(len(pts) - 1): self.rod(pts[i], pts[i + 1], rs[i], rs[i + 1], m, k if i else w.get("k0", k), **{q: v for q, v in w.items() if q != "k0"})


def hand(c, wrist, u, inward, curl, sx, m="skin", big=1.):
    """손바닥, 마디가 둘인 네 손가락, 엄지. inward 는 손바닥이 보는 쪽"""
    n = unit(inward - u * np.dot(inward, u)); w = np.cross(u, n) * sx      # w 는 엄지 쪽
    if w[2] < 0 and abs(w[2]) > .3: w = -w
    s = .0125 * big; c.part()
    c.rod(wrist - u * .02, wrist + u * .012, .0195 * big, .0195 * big, m, 0)
    c.rod(wrist + u * .015 + w * .008, wrist + u * .062 * big + w * .016, .021 * big, .017 * big, m, .02, flat=(n, .62)); c.rod(wrist + u * .015 - w * .008, wrist + u * .058 * big - w * .017, .020 * big, .016 * big, m, .02, flat=(n, .62))
    for i in range(4):
        o = (1.5 - i) * .0175 * big; L = (.040, .044, .041, .033)[i] * big; bend_ = curl * (1. + .10 * i); a = wrist + u * (.068 - .004 * abs(i - 1)) * big + w * o
        d1 = unit(u * math.cos(bend_ * .9) + n * math.sin(bend_ * .9) + w * (.05 - .035 * i)); d2 = unit(u * math.cos(bend_ * 2.1) + n * math.sin(bend_ * 2.1))
        b = a + d1 * L; c.rod(a - u * .012, b, .0098 * big, .0088 * big, m, .008); c.rod(b, b + d2 * L * .85, .0086 * big, .0068 * big, m, .004)
    a = wrist + u * .012 * big + w * .018 * big; b = a + unit(u * .75 + w * .55 + n * .35) * .036 * big; c.rod(a, b, .0125 * big, .0105 * big, m, .012); c.rod(b, b + unit(u * (1 - .4 * curl) + n * (.25 + .6 * curl)) * .030 * big, .0100 * big, .0078 * big, m, .005)


def head(c, who, chin, face, look, L, fem, mouth):
    hw = .074 if fem else .080; F = V(math.sin(look), 0, math.cos(look)); up = unit(face(0, 1, 0) - face(0, 0, 0)); H = lambda x, y, z: face(x, y, z)
    c.part()
    c.loft(H(0, .30, 0), H(0, 1.0, -.004), [(0, .050, .066, .014), (.25, hw * .93, .086, .004), (.5, hw, .097, -.002), (.75, hw * .93, .092, -.006), (.92, hw * .62, .064, -.008), (1, .02, .02, -.01)], F, "skin")      # 머리통
    j = 1. if fem else 1.14
    c.rod(H(0, .075 if fem else .06, .064), H(0, .11, .060), .015 if fem else .022, .020 * j, "skin", .035)      # 턱끝
    for sx in (-1, 1):
        c.rod(H(sx * .010, .09 if fem else .07, .056), H(sx * (.044 if fem else .056), .29, .004), .015 if fem else .019, .020 * j, "skin", .035); c.rod(H(sx * .034, .36, .056), H(sx * .046, .40, .036), .025, .026, "skin", .03)      # 턱선, 볼
        c.rod(H(sx * (hw - .002), .36, -.004), H(sx * (hw + .004), .50, -.012), .010, .015, "skin", .006, flat=(np.cross(up, F), .7))      # 귀
    c.rod(H(0, .15, .056), H(0, .31, .064), .029, .028, "skin", .03)
    for sx in (-1, 1): c.rod(H(sx * .024, .475, .108), H(sx * .040, .47, .100), .013, .012, "skin", .018, cut=1)      # 눈두덩 밑
    c.rod(H(0, .50, .088), H(0, .345, .108), .0055 if fem else .0070, .0080 if fem else .0105, "skin", .018); c.rod(H(-.006, .335, .096), H(.006, .335, .096), .0070 if fem else .0088, .0070 if fem else .0088, "skin", .010)      # 코
    lip = .0 if mouth == 0 else (.010 if mouth == 1 else .018)
    q = .0095 if fem else .013; c.rod(H(-q, .206, .087), H(q, .206, .087), .0048, .0048, "lip", .006); c.rod(H(-q * .8, .176 - lip * 2, .085), H(q * .8, .176 - lip * 2, .085), .0056, .0056, "lip", .006)
    if mouth: c.rod(H(-.007, .191 - lip, .098), H(.007, .191 - lip, .098), .006 + lip * .4, .006 + lip * .4, "dark", .002, cut=1)


def tress(c, style, face, hw, p, sway, who):
    """머리카락: 두상을 덮는 바탕에 가닥을 결대로 얹는다"""
    if style == "bald": return
    if style == "curly":      # 둥글둥글한 뽀글머리(나기). 결정된 그림과 같은 자리에 같은 크기의 뭉치를 심는다
        H = face; F = H(0, 0, 1) - H(0, 0, 0); q = lambda v: H(v[0], .50 + v[1] / .226, v[2]); c.part()
        c.loft(q((0, .035, -.022)), q((0, .122, -.018)), [(0, hw + .010, .100), (.5, hw + .004, .096), (.85, .055, .064), (1, .02, .02)], F, "hair"); c.loft(q((0, -.05, -.052)), q((0, .05, -.036)), [(0, .050, .044), (1, hw + .004, .074)], F, "hair", .02)
        for i in range(54):
            y = 1 - 1.42 * (i + .5) / 54; e = math.sqrt(max(0, 1 - y * y)); a = i * 2.39996; n = V(math.sin(a) * e, y, math.cos(a) * e)
            if n[2] > .42 and n[1] < .56: continue
            o = V(0, .034, -.018) + n * V(.085, .092, .104); c.rod(q(o), q(o + n * .001), *(.0235 + .009 * ((i * .618) % 1),) * 2, "hair", .0012)
        return
    rnd = np.random.default_rng(who.get("seed", 1) + 40); H = face; c.part(); m = "hair"; k = .005
    P = lambda a, y, o=0.: H(math.sin(a) * (hw * np.interp(y, [.2, .5, .8, .95, 1.02], [.94, 1.02, .94, .66, .12]) + o), y, math.cos(a) * (np.interp(y, [.2, .5, .8, .95, 1.02], [.090, .102, .094, .066, .01]) + o) - .008)
    F = H(0, 0, 1) - H(0, 0, 0); long = style in ("long", "bob"); tight = style == "buzz"
    o = .006 if tight else .014; cap = "hat" in who; o = min(o, .006) if cap else o
    c.loft(H(0, .56, -.016), H(0, 1.035, -.008), [(0, hw + o * .7, .088 + o * .5, -.012), (.35, hw + o, .098, -.010), (.7, hw * .90 + o * .6, .088, -.004), (.9, hw * .58, .060, -.002), (1, .02, .02)], F, m, 0)
    c.loft(H(0, .16 if not long else .02, -.050), H(0, .62, -.036), [(0, .048, .040), (.3, hw * .90, .064), (1, hw + o * .7, .074)], F, m, .02)      # 뒤통수
    if tight: return
    crown = H(.012 if style == "side" else 0, 1.02, -.030)
    if long:
        end = -.86 if style == "long" else .06; n = 19
        for i in range(n):      # 정수리에서 어깨 아래까지 흘러내리는 가닥
            a = math.radians(np.interp(i, [0, n - 1], [62, 298])) + rnd.uniform(-.03, .03); side = abs(math.cos(a / 2)); e = end + rnd.uniform(-.07, .05) + (.10 if side > .72 else 0)
            q = [crown, P(a, .88, .012), P(a, .55, .017), P(a, .22, .017 if style == "long" else .024)]
            wave = .008 * math.sin(i * 2.1)
            if style == "long": q += [P(a, -.14, .020 + wave) + V(0, 0, -.006), P(a, -.50, .016 - wave) + sway * .5 + V(0, 0, -.018), P(a, e, .002 + wave) + sway + V(0, 0, -.022)]; r = [.010, .016, .017, .018, .019, .016, .005]
            else: q += [P(a, e, .010) + sway * .3]; r = [.010, .016, .018, .019, .007]
            c.cord(q, r, m, k)
        if style == "long": c.loft(H(0, -.62, -.070) + sway * .6, H(0, .3, -.045), [(0, .045, .020), (.3, .074, .032), (.7, .076, .044), (1, hw, .058)], F, m, .012, up=V(0, 1, 0))
    else:
        low = {"short": .20, "side": .20, "mess": .16, "bun": .30}[style]
        for i in range(15):
            a = math.radians(np.interp(i, [0, 14], [78, 282])) + rnd.uniform(-.05, .05); back = -math.cos(a) > .25; e = (low if back else .40) + rnd.uniform(-.04, .04); lift = .003 if cap else .014 + (.008 if style == "mess" else 0) * rnd.random()
            if style == "bun": c.cord([H(0, .82, -.112), P(a, .74, .010), P(a, max(e, .3), .006)], [.012, .013, .006], m, k)
            else: c.cord([crown, P(a, .86, lift), P(a, .60, lift), P(a, e, .003 if style != "mess" else .012)], [.012, .017, .016, .005], m, k)
        if style == "bun": c.rod(H(0, .84, -.122), H(0, .88, -.132), .036, .032, m, .01, amp=.004, freq=70)
    # 앞머리: 가르마에서 이마로 넘어온다
    part = {"side": .030, "short": .012, "mess": -.01, "long": .016, "bob": 0., "bun": .012}[style]; n = 9
    for i in range(n):
        u = np.interp(i, [0, n - 1], [-1, 1]); a = u * 1.22; e = {"side": .72 - .06 * u, "short": .66, "mess": .58, "long": .60 + .10 * (1 - abs(u - .15)), "bob": .585, "bun": .74}[style] - .16 * max(0, abs(u) - .7) / .3 * (style != "side") + rnd.uniform(-.025, .025)
        root = H(part * (1 if style == "side" else .6), 1.0, .012); lift = .004 if cap else .017 if style != "bun" else .010
        c.cord([root, P(a * .55 + part * 4, .90, lift), P(a, .76, lift), P(a + (.12 if u > 0 else -.12) * (style in ("side", "long")), e, .007)], [.012, .016, .013, .0045], m, k)
    if long:
        for sx in (-1, 1): c.cord([P(sx * 1.05, .74, .014), P(sx * 1.22, .48, .013), P(sx * 1.22, .22, .012), P(sx * 1.2, -.02 if style == "long" else .10, .012)], [.012, .012, .010, .004], m, k)
    if who.get("beard"): pass


def body(yaw, t, who, pose):
    """people.body 와 같은 값을 받고 같은 모양의 그림을 돌려준다"""
    W, H, PPM, FOOT = people.W, people.H, people.PPM, people.FOOT
    f = people.Figure(yaw); c = Clay(); k = who.get("tall", 1.); fat = who.get("fat", 1.); fem = who.get("fem", False); p = pose(t)
    hip = V(*p.get("hip", (0, .90, 0))); sit = bool(p.get("sit")); hip = hip * V(1, k, 1) if not sit else hip
    lean, side, twist = p.get("lean", 0.), p.get("side", 0.), p.get("twist", 0.)
    chest = hip + V(math.sin(side) * .46, .46 * math.cos(lean), math.sin(lean) * .46) * k; spine = unit(chest - hip)
    ct, st = math.cos(twist), math.sin(twist); out = lambda x, y, z: V(x * ct + z * st, y, -x * st + z * ct); fore = out(0, 0, 1)
    over = who.get("over"); coat = over in ("coat", "jacket"); top = "over" if coat else "top"; low = who["low"]
    sw = (.180 if not fem else .150) * (.5 + .5 * fat); neck = chest + V(0, .075 * k, .01 + .02 * math.sin(lean)); nod = p.get("nod", 0.); look = p.get("look", 0.) + twist
    chin = neck + V(0, .02, .012) + V(math.sin(look), 0, math.cos(look)) * (.03 * max(0, nod) + .012)
    big = who.get("head", 1.); crown = chin + V(math.sin(look) * math.sin(nod) * .22 + p.get("tilt", 0) * .22, .226 * math.cos(nod * .8), math.cos(look) * math.sin(nod) * .22) * big
    cl, sl = math.cos(look), math.sin(look); upn = unit(crown - chin); fwd = unit(V(sl, 0, cl) - upn * np.dot(V(sl, 0, cl), upn)); right = np.cross(upn, fwd)
    face = lambda x, y, z: chin + (crown - chin) * y + (right * x + fwd * z) * big
    seed = who.get("seed", 1); belly = who.get("belly", 0.); stride = 0.
    # 다리
    knees, feet = [], []
    for i, sx in enumerate((-1, 1)):
        hj = hip + V(sx * .080 * fat, -.02, 0); ft = V(*p["feet"][i]) if "feet" in p else V(sx * .085, .075, 0); kn, ft = bend(hj, ft, .43 * k, .42 * k, V(sx * .10, .1, 1.)); knees.append(kn); feet.append(ft)
        rr = (.080 if not fem else .070) * (.4 + .6 * fat); bare = low == "skirt"; m = "sock" if bare else "low"; c.part()
        front = V(sx * .1, .3, 1)
        if bare: c.rod(hj, kn, rr, rr * .70, m); c.rod(kn, ft + V(0, .02, 0), rr * .66, rr * .40, m, .03); c.rod(kn + (ft - kn) * .22 + V(0, 0, -.016), kn + (ft - kn) * .42 + V(0, 0, -.012), rr * .56, rr * .5, m, .04)
        else:
            c.rod(hj, kn, rr * 1.02, rr * .80, m, amp=.0045, freq=16, seed=seed + i); c.rod(kn, ft + V(0, .035, 0), rr * .80, rr * .74, m, .03, amp=.006, freq=22, seed=seed + 5 + i)
            c.rod(kn + (ft - kn) * .1 + V(0, 0, .02), ft + V(0, .06, .024), .030, .030, m, .035)      # 앞주름
        toe = p.get("toe", (0, 0))[i]; tw = p.get("splay", .12) * sx; tip = ft + V(tw * .15, -.044 + toe, .112); c.part()
        c.rod(ft + V(0, .0, -.008), ft + V(0, .055 if fem else .02, -.006), .040 if fem and not bare else .037, .038 if fem and not bare else .035, "shoe")
        c.rod(ft + V(0, -.034, -.028), tip, .034, .026, "shoe", .03, flat=(V(0, 1, 0), .92)); c.rod(ft + V(tw * .06, -.030, .02), tip + V(0, .002, -.03), .030, .026, "shoe", .02)
        c.part(); c.rod(ft + V(0, -.064, -.034), ft + V(0, -.060, -.018), .026, .026, "sole", flat=(V(0, 1, 0), .42)); c.rod(ft + V(tw * .04, -.068 + toe * .4, .02), tip + V(0, -.022, .002), .029, .026, "sole", .01, flat=(V(0, 1, 0), .30))
    mid = (knees[0] + knees[1]) / 2; spread = abs(knees[0][2] - knees[1][2]) / 2; swing = V((mid - hip)[0], 0, (mid - hip)[2])
    if low == "skirt":
        c.part()
        if sit:
            c.loft(hip + V(0, .0, -.05), hip + V(0, -.02, .34), [(0, .15 * fat, .10), (.7, .165 * fat, .085), (1, .17 * fat, .075)], V(0, 1, 0), "low", up=V(0, 0, 1), amp=.004, freq=5, seed=3)
        else: c.loft(hip + V(0, -.36 * k, 0) + swing * .85, hip + V(0, .05, 0), [(0, .172, .128 + spread * .75), (.5, .152, .118 + spread * .3), (.85, .132 * fat, .102), (1, .108 * fat, .086)], fore, "low", up=V(0, 1, 0), amp=.007, freq=15, seed=seed, pleat=1.1)
    # 몸통
    w = (.150 if not fem else .128) * fat; d = .100 * (.3 + .7 * fat); wa = .90 if not fem else .80; o = .010 if coat else 0.; c.part()
    base = hip + V(0, -.05, 0); topy = chest + spine * .045; at = lambda y: (y + .05) / (.46 * k + .095)
    def trunk(o, m, **q):
        b = belly
        c.loft(base, topy, [(0, w * 1.02 + o, d * 1.06 + o), (at(.02), w * 1.03 + o, d * 1.08 + o + b * .7, b * .4), (at(.15 * k), w * wa + o, d * .88 + o + b, b * .6), (at(.30 * k), w * 1.05 + o, d * (1.05 if not fem else 1.10) + o + b * .3, .006), (at(.40 * k), w * 1.10 + o, d * .98 + o), (at(.455 * k), sw * .78, d * .78), (1, sw * .40, .050)], fore, m, up=spine, amp=.0045, freq=7, seed=seed, **q)
    if who["top"] == "camp":
        lo = hip + V(0, -.075, 0); q = lambda y: (y + .075) / (.46 * k + .12)
        c.loft(lo, topy, [(0, w * 1.12 + .014, d * 1.22 + .016 + spread * .3), (q(.05), w * 1.10 + .010, d * 1.18 + .012), (q(.16 * k), w * 1.04 + .008, d * 1.06 + .008), (q(.30 * k), w * 1.10 + .008, d * 1.12 + .008), (q(.40 * k), w * 1.14 + .006, d * 1.04 + .006), (q(.455 * k), sw * .82, d * .82), (1, sw * .42, .052)], fore, "top", up=spine, amp=.007, freq=6, seed=seed)
        c.rod(hip + spine * .30 * k + out(0, 0, d * 1.12 + .016), neck + out(0, -.02, .062), .004, .034, "skin", .004, cut=1, flat=(fore, .8))
    else: trunk(0, "top")
    if fem:
        for sx in (-1, 1): c.rod(hip + spine * .285 * k + out(sx * .046, 0, d * .72), hip + spine * .30 * k + out(sx * .046, 0, d * (.72 if not coat else .62)), .050 - .008 * coat, .044 - .008 * coat, "top", .045)
    for sx in (-1, 1): c.rod(neck + V(0, -.045, -.016), chest + out(sx * sw * .80, -.012, 0), .038, .045 if not fem else .036, "top", .04)      # 어깨로 내려가는 선
    if coat:
        c.part(); long = (.50 if fem else .46) * k if over == "coat" else .09
        gap = (.045, .030) if over == "coat" else (.075, .055); th = .006
        c.loft(base + V(0, .02, 0) if over == "coat" else base + V(0, -.05 if not sit else 0, 0), topy, ([(0, w * .96 + .002, d * .98 + .002 + belly), (at(.10 * k), w * wa + .006, d * .92 + .006 + belly)] if over == "coat" else [(0, w * 1.08 + .020, d * 1.16 + .022 + belly + spread * .5), (at(.03 * k), w * 1.06 + .016, d * 1.10 + .017 + belly)]) + [(at(.15 * k), w * wa * (1.03 if who.get("belt") else 1.1) + .012, d * .92 + .014 + belly), (at(.30 * k), w * 1.06 + .012, d * 1.12 + .013 + belly * .3), (at(.41 * k), w * 1.10 + .012, d * 1.0 + .012), (at(.46 * k), sw * .84, d * .86), (1, sw * .46, .058)], fore, "over", up=spine, thick=th, gap=(gap[1] * .5, gap[1] * 1.6), amp=.0055, freq=8, seed=seed + 3)
        if fem:
            for sx in (-1, 1): a = hip + spine * .285 * k + out(sx * .060, 0, d * .74); c.rod(a, a + spine * .02, .050, .046, "over", .04)
        for sx in (-1, 1): c.rod(neck + V(0, -.050, -.018), chest + out(sx * sw * .84, -.010, 0), .040, .050 if not fem else .041, "over", .03)
        if sit: c.rod(hip + V(-.09 * fat, -.01, -.03), hip + V(.09 * fat, -.01, -.03), .092 * fat, .092 * fat, "over", .03)
        elif over == "coat":
            hem = hip + V(0, -long, 0) + swing * min(1, long / .42) * .9; fl = min(1, long / .4); c.loft(hem, hip + V(0, .145 * k, 0), [(0, w * 1.05 + .055 * fl, d * 1.1 + .050 * fl + spread * fl * .95), (.45, w * 1.07 + .030 * fl, d * 1.12 + .030 * fl + spread * fl * .4), (.78, w * 1.06 + .014, d * 1.10 + .016 + belly), (1, w * wa + .016, d * .92 + .017 + belly)], fore, "over", .012, up=V(0, 1, 0), thick=th, gap=gap, amp=.012 * fl + .003, freq=9, seed=seed, pleat=.95)
            a = hip + out(0, -.10, -(d * 1.1 + .034)); b = hem + V(0, .0, 0) - fore * (d * 1.1 + .052 + spread * .95); c.cord([a, (a + b) / 2, b], [.006, .012, .017], "over", .003, cut=1)      # 뒤트임
        # 깃과 옷섶
        nb = neck + V(0, -.030, -.004); c.part(); c.loft(nb + V(0, -.028, 0), nb + V(0, .034, -.006), [(0, .074, .070), (.6, .070, .068), (1, .078, .076)], fore, "over", thick=.0075, gap=(.050, .062))
        for sx in (-1, 1):
            a = nb + out(sx * .056, .006, .048); b = hip + spine * .30 * k + out(sx * .030, 0, d * 1.12 + .030); m_ = (a + b) / 2 + out(sx * .030, .02, .016)
            c.part(); c.rod(a, m_, .016, .030, "over", flat=(fore, .32)); c.rod(m_, b, .030, .008, "over", .012, flat=(fore, .32))
        for y in ((-.02, .06, .225) if over == "coat" else (.03, .14)):
            for sx in ((-1, 1) if over == "coat" and not who.get("scarf") is None else (1,)): c.part(); q = hip + spine * y * k + out(sx * .052, 0, d * 1.07 + .022 + belly); c.rod(q, q + fore * .003, .0075, .0075, "sole")
        if who.get("belt") and not sit:
            y = .135 * k; q = hip + spine * y; c.part(); c.loft(q - spine * .019, q + spine * .019, [(0, w * wa * 1.03 + .027, d * .93 + .031), (1, w * wa * 1.03 + .027, d * .93 + .031)], fore, "belt", up=spine)
            c.part(); c.rod(q + out(-.018, 0, d * .93 + .036), q + out(.018, 0, d * .93 + .036), .015, .015, "sole", flat=(fore, .4))
            c.part(); a = q + out(.030, 0, d * .93 + .036); c.cord([a, a + out(.030, -.06, .008), a + out(.026, -.15, .012)], [.016, .017, .015], "belt", .01, flat=(fore, .35))
            c.part(); b = q + out(0, .0, -(d * .93 + .031)); c.rod(b + V(-.03, 0, 0), b + V(.03, 0, 0), .009, .009, "belt", flat=(fore, .5))
        if over == "coat":      # 등에 덧댄 천
            c.part(); y = hip + spine * .36 * k; c.loft(y - spine * .05, chest + spine * .02, [(0, w * 1.10 + .021, d * 1.02 + .024, -.004), (.6, sw * .95, d * .96, -.004), (1, sw * .55, .065)], fore, "over", up=spine, thick=.004, gap=(.10, .09))
    elif over == "apron":
        c.part(); z = d * 1.12 + belly + .010
        if not sit: c.loft(hip + V(0, -.40, 0) + swing * .8, hip + V(0, .13, 0), [(0, w * 1.12 + .02, d * 1.25 + .02 + spread), (.6, w * 1.08 + .012, d * 1.2 + .012 + belly + spread * .3), (1, w * wa + .018, d * .95 + .014 + belly)], fore, "over", up=V(0, 1, 0), thick=.005, gap=(-.10, -.11), amp=.008, freq=11, seed=seed, pleat=.9)
        c.part(); q = hip + spine * .125 * k; c.loft(q - spine * .016, q + spine * .016, [(0, w * wa + .017, d * .92 + .016 + belly), (1, w * wa + .017, d * .92 + .016 + belly)], fore, "trim", up=spine)
        c.part(); c.loft(q, hip + spine * .38 * k, [(0, w * wa + .013, d * .95 + .012 + belly), (.6, w * 1.05 + .010, d * 1.08 + .016 + belly * .5), (1, w * 1.02, d * 1.02 + .014)], fore, "over", up=spine, thick=.005, gap=(-.0, -.0))
        c.rod(hip + spine * .25 + out(-.3, 0, -.12), hip + spine * .25 + out(.3, 0, -.12), .125, .125, "over", .004, cut=1)
        for sx in (-1, 1): c.part(); c.rod(hip + spine * .37 * k + out(sx * .082, 0, d * .98), chest + out(sx * .075, .045, .0), .011, .011, "trim"); c.rod(chest + out(sx * .075, .045, .0), hip + spine * .13 * k + out(-sx * .05, 0, -d * .92 - .012), .011, .011, "trim", .01)
    elif low == "pants":
        c.part(); q = hip + spine * .035; c.loft(q - spine * .015, q + spine * .015, [(0, w * 1.0 + .008, d * 1.05 + .008 + belly), (1, w * .98 + .008, d * 1.03 + .008 + belly)], fore, "shoe", up=spine)
    if who["top"] == "camp":      # 앞을 연 반소매 셔츠: 벌어진 깃 사이로 목이 보인다
        c.part(); a = neck + out(0, -.035, .040); c.rod(a, hip + spine * .33 * k + out(0, 0, d * .98 + .004), .036, .006, "skin", flat=(fore, .45))
        for sx in (-1, 1):
            c.part(); a = neck + out(sx * .062, -.020, -.012); b = neck + out(sx * .054, -.050, .050); e = hip + spine * .335 * k + out(sx * .010, 0, d * 1.02 + .010); c.rod(a, b, .013, .017, "top", flat=(out(sx * .5, .3, .8), .42)); c.rod(b, e, .019, .008, "top", .008, flat=(fore, .42)); c.rod(b, b + out(sx * .026, -.026, -.004), .015, .008, "top", .008, flat=(fore, .42))
        c.part(); c.loft(neck + V(0, -.050, -.012), neck + V(0, -.012, -.018), [(0, .074, .066), (1, .066, .060)], fore, "top", thick=.0065, gap=(.062, .066))
        for y in (.04, .13, .22, .30): c.part(); a = hip + spine * y * k + out(.008, 0, d * np.interp(y, [.04, .16, .3], [1.18, 1.06, 1.12]) + .014); c.rod(a, a + fore * .002, .0058, .0058, "trim")
    if who["top"] == "shirt":      # 셔츠 깃
        for sx in (-1, 1): c.part(); a = neck + V(0, -.012, -.02) + out(sx * .046, 0, 0); c.rod(a, neck + out(sx * .040, -.030, .046), .012, .014, "top", flat=(out(sx * .6, .2, .8), .4)); c.rod(neck + out(sx * .040, -.030, .046), neck + out(sx * .018, -.066, .056), .014, .006, "top", .008)
        if over == "jacket": c.part(); a = neck + out(0, -.046, .054); b = hip + spine * .17 * k + out(0, 0, d * 1.0 + .012); c.rod(a, a + V(0, -.014, .004), .011, .009, "tie"); c.cord([a + V(0, -.014, .002), hip + spine * .30 * k + out(0, 0, d * 1.08 + .012), b], [.009, .017, .020], "tie", .004, flat=(fore, .4))
    elif not coat: c.part(); c.loft(neck + V(0, -.050, -.004), neck + V(0, -.030, -.004), [(0, .066, .062), (1, .058, .056)], fore, "top", thick=.008)
    # 목과 머리
    c.part(); r = .050 if not fem else .040; c.rod(chest + V(0, .015, -.004), chin + upn * .05 - fwd * .012, r * 1.08, r, "skin"); c.rod(neck + V(0, -.05, .0), neck + V(0, -.07, .02), .045, .045, "skin", .03)
    head(c, who, chin, face, look, 0, fem, p.get("mouth", 0)); hw = .074 if fem else .080
    s = math.sin(math.tau * t); sway = V(.010 * s, .004 * abs(s), -.012 - .010 * math.cos(math.tau * t * 2)) if "feet" in p and p.get("toe") else V(.003 * s, 0, 0)
    tress(c, who.get("hair", "short"), face, hw, p, sway, who)
    if who.get("beard"):
        c.part()
        for i in range(11): a = math.radians(np.interp(i, [0, 10], [-88, 88])); q = lambda y, o: face(math.sin(a) * (hw + o), y, math.cos(a) * (.080 + o) + .006); c.cord([q(.36 if abs(i - 5) > 2 else .16, -.002), q(.10, .002), face(math.sin(a) * .040, -.02, math.cos(a) * .070)], [.008, .014, .010], "hair", .008)
        for sx in (-1, 1): c.rod(face(0, .285, .104), face(sx * .024, .25, .090), .0075, .005, "hair", .006)
    if who.get("scarf"):
        c.part(); n0 = neck + V(0, -.012, .004); c.loft(n0 + V(0, -.044, .0), n0 + V(0, .036, -.004), [(0, .078, .074), (.3, .092, .090), (.7, .088, .086), (1, .064, .064)], fore, "scarf", amp=.010, freq=10, seed=seed)
        c.rod(n0 + V(-.05, .012, .055), n0 + V(.052, -.022, .062), .026, .028, "scarf", .012, amp=.004, freq=30); a = n0 + out(.030, -.03, .082); e = V(.012 * s, .0, .012 * math.cos(math.tau * t * 2))
        c.part(); b = hip + spine * .30 * k + out(.044, 0, d * 1.12 + .040); c.cord([a, b, b + spine * -.13 + V(0, 0, .012) + e], [.022, .030, .034], "scarf", .012, flat=(fore, .42), amp=.004, freq=26)
    # 팔과 손
    hands = p.get("hands", ((-.23, .78 * k, .05), (.23, .78 * k, .05))); roll = who.get("sleeve") == "roll"; short = who.get("sleeve") == "short"; ends = []; hold = p.get("hold", []); grip = p.get("grip", ())
    for i, sx in enumerate((-1, 1)):
        sh = chest + out(sx * sw * .90, -.028, 0) + V(0, p.get("shrug", 0), 0); pole = V(sx * .55, -.6, -.55) if "pole" not in p else V(sx * p["pole"][0], *p["pole"][1:]); el, hd = bend(sh, V(*hands[i]), .285 * k, .25 * k, pole)
        ru = (.052 if not fem else .041) * (.6 + .4 * fat) * (1.17 if coat else 1.); u = unit(hd - el); v = unit(el - sh); c.part()
        if short:      # 반소매와 맨팔: 어깨, 위팔, 팔꿈치, 아래팔의 굵기가 다르다
            m = sh + (el - sh) * .62; c.rod(sh, m, ru * 1.10, ru * 1.16, top, amp=.005, freq=20, seed=11 + i + seed); c.part(); c.rod(m - v * .012, m, ru * 1.20, ru * 1.20, top)
            c.part(); c.rod(m - v * .03, el, ru * .84, .0365, "skin"); q = el + (hd - el) * .34; c.rod(el, q, .0365, .0355, "skin", .002); c.rod(q, hd - u * .004, .0355, .0225, "skin", .002)      # 팔꿈치에서 조금 도톰했다가 손목으로 곧게 가늘어진다
        else: c.rod(sh, el, ru * 1.05, ru * .86, top, amp=.005, freq=18, seed=11 + i + seed)
        fold = unit(u - v) if np.linalg.norm(u - v) > .2 else V(0, 0, 1)
        if short: pass
        elif roll:
            m = el + u * .055 * k; c.rod(el, m, ru * .88, ru * .92, top, .02, amp=.005, freq=30); c.part(); c.rod(m, m + u * .012, ru * .99, ru * .97, top); c.part(); c.rod(m, hd - u * .02, .037 if not fem else .030, .024 if not fem else .020, "skin")
        else:
            q = hd - u * .022; c.rod(el, q, ru * .86, ru * (.72 if not coat else .80), top, .02, amp=.006, freq=24, seed=seed + 14 + i)
            c.part(); c.rod(q - u * (.050 if over == "coat" else .014), q, ru * (.84 if over == "coat" else .78), ru * (.86 if over == "coat" else .78), top)      # 소맷부리
            if who["top"] == "shirt" and coat: c.part(); c.rod(q, q + u * .012, ru * .60, ru * .60, "top")
        for a, b, z in () if short else ((.55, .9, .25), (.70, 1.0, -.2)): c.rod(sh + (el - sh) * a + fold * ru * .5, el + u * .03 * b + fold * ru * .55, .012, .010, top, .02)      # 팔꿈치 안쪽 주름
        inward = V(-sx, -.15, .10) if abs(u[1]) > .55 else (V(-sx * .35, -1, 0) if hd[1] < .95 or not hold else V(-sx * .9, -.35, 0))
        curl = 1.15 if (hold and (i == 1 or len(hold) > 1)) or i in grip else .42
        hand(c, hd, u, inward, curl, sx, big=1.0 if fem else 1.14); ends.append((hd + u * .045, u))
    # 찍기
    P = np.array(c.p, float); Q = np.array(c.prof, float); z = np.zeros((H, W)); n = np.zeros((H, W, 3)); m = np.zeros((H, W), np.int32); sh = np.zeros((H, W)); dp = lambda a: a.ctypes.data_as(ctypes.POINTER(ctypes.c_double)); sun = people.SUN.copy()
    lib().shoot(dp(P), len(P), dp(Q), ctypes.c_double(yaw), W, H, FOOT, ctypes.c_double(PPM), dp(sun), dp(z), dp(n), m.ctypes.data_as(ctypes.POINTER(ctypes.c_int32)), dp(sh))
    on = m >= 0; f.z = z; f.n = n; f.f = sh + .04; f.m = np.full((H, W), -1)
    for i, name in enumerate(c.mats): f.m[m == i] = f.mat(name)
    f.k = 1
    for thing in hold: thing(f, ends, face)
    if "hat" in who: people.hat(f, who["hat"], chin, crown, look, hw + .006, face)
    if who.get("bag"):
        a = chest + out(-.10, .035, 0); b = hip + out(.22, -.02, .02)
        for s0 in (1, -1): f.limb(a + V(0, .02, s0 * .06), b + V(0, .1, s0 * .05), .009, .009, "bag", push=.05)
        f.stack(b + V(0, -.17, 0), b + V(0, .06, 0), [(0, .058, .120), (.9, .060, .128), (1, .05, .12)], "bag", .10, 3)
    # 눈과 눈썹
    hc = who["colors"]["hair"]; shut = p.get("blink", False); brow = hc if isinstance(hc, str) else "2a2028"; brow = "a8a4a0" if who.get("old") else ("8a5c4a" if fem else brow)
    E = {"n": brow, "d": "120e16", "w": "efe9e0", "i": "4a2e26", "b": brow, "s": "8a5648", "h": np.array([[235, 235, 240]] * 7, np.uint8)}
    for sx in (-1, 1):
        q = face(sx * .0335, .468, .086); R_ = right * sx
        if shut: rows = ["......", "......", "dddddd" if fem else ".dddd."]
        elif fem: rows = [".dddd.", "dwiidd", ".wddw.", "..ss.."]
        else: rows = [".dddd.", ".widw.", "......"]
        toward = (right * sx)[0] * f.c + (right * sx)[2] * f.s
        rows = [r[::-1] for r in rows] if toward < 0 else rows
        wide = abs(right[0] * f.c + right[2] * f.s)
        if wide < .55: rows = [r[1:5] for r in rows]
        f.dot(q, rows, E, .020); f.dot(face(sx * .036, .595 if fem else .570, .086), ["bbbbb" if wide > .55 else "bbb"] if not fem else ["bbbb"] if wide > .55 else ["bb"], E, .020)
        if who.get("glare") and sx > 0: f.dot(face(.004, .195, .098), ["......d", "ddddddd"], E, .03)      # 한쪽만 올라간 웃음
        if who.get("glare"):      # 테 없는 안경. 유리가 하얗게 비쳐 눈이 안 보인다
            g = {"g": "d8dce4", "h": E["h"]}; f.dot(face(sx * .035, .472, .090), ["hhhhhh", "hhhhhh", "hhhhhh", ".hhhh."] if wide > .55 else ["hhh", "hhh", "hhh"], g, .030); f.dot(face(sx * .006, .485, .104), ["g"], g, .03)
            for z in (.06, .035, .01): f.dot(face(sx * (hw + .002), .495, z), ["ggg"], g, .02)
        if who.get("glasses"): g = {"g": who["glasses"]}; f.dot(q, ["gggggggg", "g......g", "g......g", "g......g", "gggggggg"] if wide > .55 else ["ggggg", "g...g", "g...g", "g...g", "ggggg"], g, .028)
    colors = {"sole": "2a2630", "trim": "e8dcc4", "sock": who["colors"].get("sock", who["colors"]["skin"]), "lip": who.get("lip", "b0645a" if fem else "a86a58"), "dark": "3a1a1c", "belt": who["colors"].get("belt", who["colors"].get("over", "888888")), "tie": who.get("tie", "7a2a30"), **people.THINGS, **who["colors"]}
    return f.finish(colors)


def shot(job):
    """people.clip 과 같은 일을 더 촘촘한 칸으로. 다 그린 뒤 처음 크기로 돌려놓는다"""
    keep = people.W, people.H, people.FOOT, people.PPM, people.body
    name, who, pose, n, fps, dirs, *wide = job; base = int((wide[0] if wide else keep[0]) * SCALE)
    people.W, people.H, people.FOOT, people.PPM = base, int(keep[1] * SCALE), int(keep[2] * SCALE), keep[3] * SCALE; people.body = body
    try: name, row = people.shot(name, who, pose, n, fps, dirs, (int(keep[0] * SCALE) - base) // 2)
    finally: people.W, people.H, people.FOOT, people.PPM, people.body = keep
    return name, row + [SCALE]


def reach():
    """천을 걷는 내 손 네 장(cloth.py 의 hand 를 대신한다). 오른손을 손등 쪽에서 본 모습이고, 나기는 반소매라 아래팔이 다 보인다. 닿을수록 손가락이 굽는다."""
    from PIL import Image
    from cloth import SIZES
    kept = people.W, people.H, people.FOOT, people.PPM; W, H, ppm = 72, 150, 256; people.W, people.H, people.FOOT, people.PPM = W, H, 0, ppm
    A = np.zeros((H, W * 4, 4), np.uint8); B = np.zeros((H, W * 4, 3), np.uint8); X, Y, Z = V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)
    dp = lambda a: a.ctypes.data_as(ctypes.POINTER(ctypes.c_double))
    try:
        for i in range(4):
            t = i / 3; c = Clay(); wr = V(0, .368, 0)
            c.part(); c.rod(V(.020, -.05, -.03), V(.012, .12, -.004), .054, .046, "skin"); c.rod(V(-.014, .0, .004), V(-.006, .16, .006), .034, .024, "skin", .03); c.rod(V(.036, .02, -.002), V(.018, .20, .002), .030, .020, "skin", .03)      # 아래팔의 두 근육
            c.rod(V(.012, .12, -.004), wr, .044, .0265, "skin", .02, flat=(Z, .86)); c.rod(V(.019, .343, .012), V(.019, .348, .012), .009, .009, "skin", .012)      # 손목뼈
            for a_, b_ in ((V(-.010, .20, .031), V(-.004, .33, .021)), (V(.010, .17, .036), V(.007, .31, .023))): c.rod(a_, b_, .0035, .0030, "skin", .010)      # 힘줄
            roots = [wr + V(*q) for q in ((-.0265, .076, .006), (-.0085, .081, .009), (.0095, .077, .008), (.0265, .068, .003))]
            for q in roots: c.rod(wr + V(q[0] * .55, .006, 0), q, .0180, .0152, "skin", .018, flat=(Z, .85))
            c.rod(wr + V(.0, .03, -.006), wr + V(.0, .058, -.006), .030, .034, "skin", .02, flat=(Z, .55))
            for q in roots: c.rod(q + V(0, -.002, .004), q + V(0, .002, .004), .0105, .0105, "skin", .012)      # 마디 뼈
            for q in roots[:4]: c.rod(wr + V(q[0] * .4, .020, .0155), q + V(0, -.014, .012), .0028, .0032, "skin", .010)      # 손등 힘줄
            for j, (q, L, rr) in enumerate(zip(roots, (.092, .104, .097, .074), (.0112, .0116, .0112, .0098))):
                o = (-.13, -.035, .055, .17)[j] * (1 + .35 * t); a = .04 + .34 * t + j * .04
                for m, part in enumerate((.46, .30, .26)):
                    u = V(np.sin(o) * np.cos(a), np.cos(o) * np.cos(a), -np.sin(a)); e = q + u * L * part; up = np.cross(np.cross(u, Z), u)
                    c.rod(q, e, rr * (1 - .07 * m), rr * (.93 - .08 * m), "skin", .006)
                    if m < 2: c.rod(e + up * .0012, e + up * .0016, rr * .95, rr * .95, "skin", .005)
                    else: n_ = unit(up); c.part(); c.rod(e - u * .0065 + n_ * rr * .42, e + u * .0035 + n_ * rr * .34, rr * .60, rr * .56, "nail", flat=(n_, .7)); c.part()
                    q = e; a += .13 + .30 * t
            a = wr + V(-.016, .014, -.002); b = a + V(-.026 - .005 * t, .032, .004); e = b + V(-.013 - .004 * t, .030, .002); g = e + V(-.002 + .004 * t, .024, -.003); c.part()
            c.rod(wr + V(-.006, .012, -.004), b, .0185, .0130, "skin"); c.rod(b, e, .0125, .0110, "skin", .008); c.rod(e, g, .0110, .0086, "skin", .006); c.rod(wr + V(-.014, .03, -.006), roots[0] + V(0, -.022, -.008), .010, .012, "skin", .03)
            c.part(); c.rod(g + V(-.001, -.006, .0055), g + V(0, .002, .0050), .0064, .0058, "nail", flat=(Z, .7))
            f = people.Figure(0.); P = np.array(c.p, float); Q = np.array(c.prof, float); z = np.zeros((H, W)); n = np.zeros((H, W, 3)); mm = np.zeros((H, W), np.int32); sh = np.zeros((H, W)); sun = people.SUN.copy()
            lib().shoot(dp(P), len(P), dp(Q), ctypes.c_double(0.), W, H, 0, ctypes.c_double(ppm), dp(sun), dp(z), dp(n), mm.ctypes.data_as(ctypes.POINTER(ctypes.c_int32)), dp(sh)); f.z, f.n, f.f = z, n, sh + .04
            for q, name in enumerate(c.mats): f.m[mm == q] = f.mat(name)
            A[:, i * W:i * W + W], B[:, i * W:i * W + W] = f.finish({"skin": "bf8663", "nail": "d9a98c"})
    finally: people.W, people.H, people.FOOT, people.PPM = kept
    Image.fromarray(A).save(people.ART / "hand.png"); Image.fromarray(B).save(people.ART / "hand.norm.png"); SIZES["hand"] = ppm
