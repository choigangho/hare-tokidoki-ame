"""더 곱게 빚은 사람. 뼈대와 동작은 people.py 것을 그대로 쓰고, 몸·옷·머리카락·손가락을 이어진 덩이로 빚어 1 m 에 192점으로 찍는다(figure.cpp).
손에 든 것과 모자는 people.py 의 그림을 깊이대로 겹친다. 사람마다 다른 것은 CAST 의 표만 읽는다."""
import ctypes, math, os, subprocess, tempfile
from types import SimpleNamespace
from pathlib import Path
import numpy as np
import people
from people import V, bend

HERE = Path(__file__).parent
SCALE = 2.
FINE = {"girl_browse", "coat_browse", "aunt_browse", "grandpa_read", "student_read", *"nagi_shut nagi_open girl_shut girl_open mu_captain_broth mu_wife_chat mu_clerk_noodle mu_nurse_noodle mu_painter_broth mu_boy_noodle mu_girl_laugh mu_teacher_gaze mu_driver_noodle mu_guest_gaze mu_student_dig mu_worker_noodle mu_maid_carry mu_lady_gaze mu_elder_broth mu_mate_laugh mu_father_noodle mu_mother_dig mu_waiter_walk mu_waiter_serve".split(), *"nagi_under nagi_stop nagi_folded nagi_gaze coat_walk girl_under girl_folded girl_walk suit_idle suit_walk aunt_walk student_walk grandpa_walk worker_walk".split(), *"suit_eat grandpa_sit girl_eat worker_drink student_talk aunt_talk chef_toss chef_pluck mate_wipe mate_note mate_pin mate_bow coat_listen reader_page mt_suit_in mt_suit_out mt_girl_in mt_girl_out mt_grandpa_in mt_grandpa_out mt_worker_in mt_worker_out mt_student_meet mt_aunt_meet mt_mate_meet mt_wokker_toss papa_pose mama_pose nana_pose tot_pose".split()}      # 곱게 찍을 동작. draw.py 가 people.CLIPS 와 own/ 의 동작 가운데 여기 든 것만 이 파일로 찍는다(그림 메모리가 두 배라 다 넣지 않는다)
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
    def __init__(self): self.p, self.prof, self.mats, self.g, self.tags, self.tag = [], [], [], 0, [], ""
    def mat(self, m):
        if m not in self.mats: self.mats.append(m)
        return self.mats.index(m)
    def part(self, tag=""): self.g += 1; self.tag = tag
    def add(self, kind, a, b, m, k, R=(0,) * 3, U=(0,) * 3, F=(0,) * 3, ra=0, rb=0, cut=0, amp=0, freq=1, seed=0, first=0, count=0, thick=0, gap=(0, 0), flat=((0, 0, 0), 1), pleat=0, r=None):
        c = (a + b) / 2; r = r if r is not None else np.linalg.norm(b - a) / 2 + max(ra, rb)
        self.tags.append(self.tag); self.p.append([kind, self.g, k, self.mat(m), cut, amp, freq, seed, *a, *b, ra, rb, *R, *U, *F, first, count, thick, *gap, *flat[0], flat[1], pleat, *c, r + abs(amp) + .006])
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


def hand(c, wrist, u, inward, curl, sx, m="skin", big=1., thumb=None):
    """손바닥, 마디가 둘인 네 손가락, 엄지. inward 는 손바닥이 보는 쪽"""
    n = unit(inward - u * np.dot(inward, u)); w = np.cross(u, n) * sx      # w 는 엄지 쪽
    if thumb is not None: w = w if np.dot(w, thumb) > 0 else -w      # 엄지가 갈 쪽을 정해 주면 걸음마다 뒤집히지 않는다
    elif w[2] < 0 and abs(w[2]) > .3: w = -w
    s = .0125 * big; c.part()
    c.rod(wrist - u * .02, wrist + u * .012, .0195 * big, .0195 * big, m, 0)
    c.rod(wrist + u * .015 + w * .008, wrist + u * .062 * big + w * .016, .021 * big, .017 * big, m, .02, flat=(n, .62)); c.rod(wrist + u * .015 - w * .008, wrist + u * .058 * big - w * .017, .020 * big, .016 * big, m, .02, flat=(n, .62))
    for i in range(4):
        o = (1.5 - i) * .0175 * big; L = (.040, .044, .041, .033)[i] * big; bend_ = curl * (1. + .10 * i); a = wrist + u * (.068 - .004 * abs(i - 1)) * big + w * o
        d1 = unit(u * math.cos(bend_ * .9) + n * math.sin(bend_ * .9) + w * (.05 - .035 * i)); d2 = unit(u * math.cos(bend_ * 2.1) + n * math.sin(bend_ * 2.1))
        b = a + d1 * L; c.rod(a - u * .012, b, .0098 * big, .0088 * big, m, .008); c.rod(b, b + d2 * L * .85, .0086 * big, .0068 * big, m, .004)
    a = wrist + u * .012 * big + w * .018 * big; b = a + unit(u * .75 + w * .55 + n * .35) * .036 * big; c.rod(a, b, .0125 * big, .0105 * big, m, .012); c.rod(b, b + unit(u * (1 - .4 * curl) + n * (.25 + .6 * curl)) * .030 * big, .0100 * big, .0078 * big, m, .005)


# 얼굴형. jaw 턱모서리 너비, full 볼과 광대 높이의 너비(머리 너비에 견준 값), dy 턱끝 높이(+ 는 짧은 턱), tip 턱끝 너비, nose 콧방울, short 짧은 코, tilt 눈썹 기울기, eye 눈 크기
FACES = {
    "oval": dict(jaw=.80, full=.93, dy=.03, tip=.024, nose=.95, short=.0, tilt=0., eye=1.), "round": dict(jaw=.97, full=1.03, dy=.06, tip=.030, nose=1.05, short=.02, tilt=-.10, eye=1.08),
    "square": dict(jaw=1.02, full=.98, dy=.02, tip=.042, nose=1.15, short=.0, tilt=.10, eye=.90), "long": dict(jaw=.80, full=.90, dy=-.04, tip=.027, nose=1.0, short=-.01, tilt=.04, eye=.92),
    "heart": dict(jaw=.74, full=.94, dy=.05, tip=.019, nose=.85, short=.02, tilt=-.04, eye=1.12), "soft": dict(jaw=.86, full=.96, dy=.045, tip=.026, nose=.90, short=.015, tilt=-.06, eye=1.05),
    "hero": dict(jaw=.79, full=.90, dy=.030, tip=.021, nose=.80, short=.012, tilt=.16, eye=1.30), "plump": dict(jaw=1.10, full=1.09, dy=.03, tip=.046, nose=1.2, short=.01, tilt=-.02, eye=.92)}
KNOWN = {21: "hero", 1: "long", 5: "heart", 8: "square", 3: "square", 9: "oval", 7: "round", 4: "soft", 3061: "square", 3062: "round", 3063: "soft", 3064: "oval", 3065: "long", 3066: "round", 3067: "heart", 3068: "long", 3069: "plump", 3070: "soft", 3071: "oval", 3072: "round"}      # 씨(seed)마다


def face_of(who, fem):
    s = int(who.get("seed", 0)); return KNOWN.get(s) or ("plump" if who.get("fat", 1) > 1.1 else (("heart", "round", "soft", "oval") if fem else ("oval", "square", "long", "round", "soft"))[s % (4 if fem else 5)])


def head(c, who, chin, face, look, L, fem, mouth):
    hw = .074 if fem else .080; F = V(math.sin(look), 0, math.cos(look)); up = unit(face(0, 1, 0) - face(0, 0, 0)); H = lambda x, y, z: face(x, y, z)
    c.part("head")
    c.loft(H(0, .30, 0), H(0, 1.0, -.004), [(0, .050, .066, .014), (.25, hw * .93, .086, .004), (.5, hw, .097, -.002), (.75, hw * .93, .092, -.006), (.92, hw * .62, .064, -.008), (1, .02, .02, -.01)], F, "skin")      # 머리통
    q = FACES[who.get("face") or face_of(who, fem)]; jaw, full, dy, tip = (q[n] for n in ("jaw", "full", "dy", "tip")); jaw *= hw
    c.loft(H(0, dy, 0), H(0, .56, 0), [(0, tip * .55, .020, .058), (.09, tip, .032, .052), (.24, jaw * .80, .052, .036), (.42, jaw, .071, .021), (.64, hw * full, .084, .010), (.85, hw * (.5 + full * .5), .090, .004), (1, hw * .985, .094, .001)], F, "skin", .012, thick=0)      # 턱에서 광대까지 하나로 부푼 아랫얼굴. 볼이 꺼지지 않는다
    for sx in (-1, 1):
        c.rod(H(sx * (hw - .002), .36, -.004), H(sx * (hw + .004), .50, -.012), .010, .015, "skin", .006, flat=(np.cross(up, F), .7)); c.rod(H(sx * (hw + .013), .39, .002), H(sx * (hw + .016), .49, -.008), .0050, .0085, "skin", .004, cut=1)      # 귀와 귓속
    c.rod(H(0, .19, .060), H(0, .29, .062), .027, .028, "skin", .03)      # 입 둘레
    for sx in (-1, 1): c.rod(H(sx * .024, .475, .108), H(sx * .040, .47, .100), .011, .010, "skin", .018, cut=1)      # 눈두덩 밑
    nw = q["nose"]; c.rod(H(0, .50, .088), H(0, .345 + q["short"], .106), .0055 if fem else .0070, (.0078 if fem else .0098) * nw, "skin", .018); c.rod(H(-.006 * nw, .335 + q["short"], .096), H(.006 * nw, .335 + q["short"], .096), (.0070 if fem else .0084) * nw, (.0070 if fem else .0084) * nw, "skin", .010)      # 코
    lip = .0 if mouth == 0 else (.010 if mouth == 1 else .018)
    q = .0095 if fem else .012; c.rod(H(-q, .206, .087), H(q, .206, .087), .0048, .0048, "lip", .006); c.rod(H(-q * .8, .176 - lip * 2, .085), H(q * .8, .176 - lip * 2, .085), .0056, .0056, "lip", .006)
    if mouth: c.rod(H(-.007, .191 - lip, .098), H(.007, .191 - lip, .098), .006 + lip * .4, .006 + lip * .4, "dark", .002, cut=1)


def tress(c, style, face, hw, p, sway, who):
    """머리카락: 두상을 덮는 바탕에 가닥을 결대로 얹는다"""
    if style == "bald": return
    if style == "curly":      # 둥글둥글한 뽀글머리(나기). 결정된 그림과 같은 자리에 같은 크기의 뭉치를 심는다
        H = face; F = H(0, 0, 1) - H(0, 0, 0); q = lambda v: H(v[0], .50 + v[1] / .226, v[2]); c.part("curl")
        c.loft(q((0, .035, -.022)), q((0, .122, -.018)), [(0, hw + .010, .100), (.5, hw + .004, .096), (.85, .055, .064), (1, .02, .02)], F, "hair"); c.loft(q((0, -.05, -.052)), q((0, .05, -.036)), [(0, .050, .044), (1, hw + .004, .074)], F, "hair", .02)
        for i in range(54):
            y = 1 - 1.42 * (i + .5) / 54; e = math.sqrt(max(0, 1 - y * y)); a = i * 2.39996; n = V(math.sin(a) * e, y, math.cos(a) * e)
            if n[2] > .42 and n[1] < .34 - .10 * math.sin(i * 1.7): continue
            o = V(0, .034, -.018) + n * V(.085, .092, .104); c.rod(q(o), q(o + n * .001), *(.0235 + .009 * ((i * .618) % 1),) * 2, "hair", .0012)
        for i in range(26):      # 목덜미와 귀 옆의 잔 곱슬
            a = math.radians(np.interp(i % 13, [0, 12], [84, 276])); y = -.052 - .017 * (i // 13); o = V(math.sin(a) * .070, y + .034, math.cos(a) * .080 - .020) * (1 - .06 * (i // 13)); c.rod(q(o), q(o + V(.001, 0, 0)), *(.0115 - .002 * (i // 13),) * 2, "hair", .0012)
        return
    rnd = np.random.default_rng(who.get("seed", 1) + 40); H = face; c.part("hair"); m = "hair"; k = .005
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
    slope = who.get("slope", 0.); sw = (.180 if not fem else .150) * (.5 + .5 * fat) * who.get("shoulder", 1.); neck = chest + V(0, .075 * k + who.get("neck", 0.), .01 + .02 * math.sin(lean)); nod = p.get("nod", 0.); look = p.get("look", 0.) + twist
    chin = neck + V(0, .02 if "nagi" not in who else .010, .012) + V(math.sin(look), 0, math.cos(look)) * (.03 * max(0, nod) + .012 + who.get("poke", 0.))
    big = who.get("head", 1.); crown = chin + V(math.sin(look) * math.sin(nod) * .22 + p.get("tilt", 0) * .22, .226 * math.cos(nod * .8), math.cos(look) * math.sin(nod) * .22) * big
    cl, sl = math.cos(look), math.sin(look); upn = unit(crown - chin); fwd = unit(V(sl, 0, cl) - upn * np.dot(V(sl, 0, cl), upn)); right = np.cross(upn, fwd)
    face = lambda x, y, z: chin + (crown - chin) * y + (right * x + fwd * z) * big
    seed = who.get("seed", 1); belly = who.get("belly", 0.); stride = 0.
    # 다리
    knees, feet = [], []; puff_ = who.get("crease", 1)      # 주름의 부푼 정도
    for i, sx in enumerate((-1, 1)):
        hj = hip + V(sx * .080 * fat, -.02, 0); ft = V(*p["feet"][i]) if "feet" in p else V(sx * .085, .075, 0); kn, ft = bend(hj, ft, .43 * k, .42 * k, V(sx * .10, .1, 1.)); knees.append(kn); feet.append(ft)
        rr = (.080 if not fem else .070) * (.4 + .6 * fat); bare = low in ("skirt", "bare"); m = "sock" if bare else "low"; c.part("leg")
        front = V(sx * .1, .3, 1)
        if bare: c.rod(hj, kn, rr, rr * .70, m); c.rod(kn, ft + V(0, .02, 0), rr * .66, rr * .40, m, .03); c.rod(kn + (ft - kn) * .22 + V(0, 0, -.016), kn + (ft - kn) * .42 + V(0, 0, -.012), rr * .56, rr * .5, m, .04)
        else:
            c.rod(hj, kn, rr * 1.02, rr * .80, m, amp=.0045 * puff_, freq=16, seed=seed + i); c.rod(kn, ft + V(0, .035, 0), rr * .80 * who.get("baggy", 1), rr * .74 * who.get("flare", 1), m, .03, amp=.006 * puff_, freq=22, seed=seed + 5 + i)
            c.rod(kn + (ft - kn) * .1 + V(0, 0, .02), ft + V(0, .06, .024), .030, .030, m, .035)      # 앞주름
            for q, y_ in ((-.035, 0.), (.0, .03), (.035, -.02)): e = kn + V(0, q, 0) - V(0, 0, rr * .74); c.rod(e + V(-.035, y_ * .4, .012), e + V(.035, -y_ * .4, .012), .0075, .0065, m, .012)      # 오금에 접힌 주름
            for q in (.055, .085, .12) if puff_ == 1 else (): e = ft + V(0, q, 0) + V(0, 0, rr * .50); c.rod(e + V(-.032 * sx, .010, -.004), e + V(.026 * sx, -.006, .004), .009, .007, m, .014)      # 신발 위에 고인 바짓단
            c.part("leg"); e = unit(ft - kn); a = ft + V(0, .018, 0); c.loft(a, a - e * .034, [(0, rr * .80 * who.get("flare", 1), rr * .84 * who.get("flare", 1)), (1, rr * .79 * who.get("flare", 1), rr * .83 * who.get("flare", 1))], V(0, .1, 1), m, up=V(0, 1, 0))
        toe = p.get("toe", (0, 0))[i]; tw = p.get("splay", .12) * sx; tip = ft + V(tw * .15, -.044 + toe, .112); c.part()
        c.rod(ft + V(0, .0, -.008), ft + V(0, .055 if fem else .02, -.006), .040 if fem and not bare else .037, .038 if fem and not bare else .035, "shoe")
        c.rod(ft + V(0, -.034, -.028), tip, .034, .026, "shoe", .03, flat=(V(0, 1, 0), .92)); c.rod(ft + V(tw * .06, -.030, .02), tip + V(0, .002, -.03), .030, .026, "shoe", .02)
        if who.get("boots"):      # 장화와 목의 테
            e = ft + (kn - ft) * .62; q = unit(kn - ft); c.part("shoe"); c.rod(ft + V(0, -.010, -.008), ft + (kn - ft) * .20, .042, .040, "shoe"); c.rod(ft + (kn - ft) * .20, e, .040, .052, "shoe", .01); c.part("shoe"); c.loft(e - q * .014, e + q * .016, [(0, .0555, .0555), (1, .0565, .0565)], V(0, .1, 1), "sole2", up=q)
        up_ = V(0, 1, 0); fw = unit(tip - ft - V(0, tip[1] - ft[1], 0)); sd = np.cross(up_, fw)
        if not fem:      # 끈 달린 운동화: 혀, 끈, 앞코, 뒤축
            c.rod(ft + V(0, .012, .030), ft + fw * .070 + V(0, -.022, 0), .020, .017, "shoe", .012)
            for j in range(4): e = ft + fw * (.030 + .016 * j) + V(0, .026 - .0125 * j, 0); c.part("lace"); c.rod(e - sd * .015 + V(0, 0, .003 * (-1) ** j), e + sd * .015 - V(0, 0, .003 * (-1) ** j), .0034, .0034, "lace")
            e = ft + fw * .030 + V(0, .032, 0)
            for q in (-1, 1): c.rod(e, e + sd * q * .017 + V(0, .004, .006), .003, .0034, "lace"); c.rod(e, e + sd * q * .012 + V(0, -.016, .014), .0026, .0022, "lace")
            c.part("shoe"); c.rod(tip - fw * .012 - sd * .010 + V(0, -.004, 0), tip - fw * .012 + sd * .010 + V(0, -.004, 0), .0235, .0235, "sole2", flat=(up_, .8)); c.part("shoe"); c.rod(ft + V(0, -.02, -.046), ft + V(0, .018, -.040), .013, .011, "sole2")
            c.part("shoe"); c.rod(ft + V(0, .022, -.004), ft + V(0, .070, -.002), .033, .034, "sock2")
        so_ = 1.28 if who.get("waist") else 1.; c.part("sole"); c.rod(ft + V(0, -.064, -.034), ft + V(0, -.060, -.018), .026 * so_, .026 * so_, "sole", flat=(V(0, 1, 0), .42 * so_ ** 2)); c.rod(ft + V(tw * .04, -.068 + toe * .4, .02), tip + V(0, -.022 + .004 * (so_ > 1), .002 + .006 * (so_ > 1)), .029 * so_, .026 * so_, "sole", .01, flat=(V(0, 1, 0), .30 * so_ ** 2))
    mid = (knees[0] + knees[1]) / 2; spread = abs(knees[0][2] - knees[1][2]) / 2; swing = V((mid - hip)[0], 0, (mid - hip)[2])
    if low == "skirt":
        c.part()
        if who.get("boots"):      # 겉옷이 없으면 엉덩이와 허벅지가 치마를 뚫고 보이니 치마 천으로 감싼다
            for i, sx in enumerate((-1, 1)): a = hip + V(sx * .080 * fat, -.01, 0); c.rod(a, a + (knees[i] - a) * .62, .080, .066, "low", .03)
        if sit:
            c.loft(hip + V(0, .0, -.05), hip + V(0, -.02, .34), [(0, .15 * fat, .10), (.7, .165 * fat, .085), (1, .17 * fat, .075)], V(0, 1, 0), "low", up=V(0, 0, 1), amp=.004, freq=5, seed=3)
        else: c.loft(hip + V(0, -.36 * k, 0) + swing * .85, hip + V(0, .05, 0), [(0, .172, .128 + spread * .75), (.5, .152, .118 + spread * .3), (.85, .132 * fat, .102), (1, .108 * fat, .086)], fore, "low", up=V(0, 1, 0), amp=.007, freq=15, seed=seed, pleat=1.1)
    # 몸통
    w = (.150 if not fem else .128) * fat; d = .100 * (.3 + .7 * fat); wa = .90 if not fem else .80; o = .010 if coat else 0.; c.part("torso")
    base = hip + V(0, -.05, 0); topy = chest + spine * .045; at = lambda y: (y + .05) / (.46 * k + .095)
    def trunk(o, m, **q):
        b = belly
        c.loft(base, topy, [(0, w * 1.02 + o, d * 1.06 + o), (at(.02), w * 1.03 + o, d * 1.08 + o + b * .7, b * .4), (at(.15 * k), w * wa + o, d * .88 + o + b, b * .6), (at(.30 * k), w * 1.05 + o, d * (1.05 if not fem else 1.10) + o + b * .3, .006), (at(.40 * k), w * (1.10 - .10 * who.get("soft", 0)) + o, d * .98 + o), (at((.455 - slope * .5) * k), sw * .78, d * .78), (1, sw * .40, .050)], fore, m, up=spine, amp=.0045, freq=7, seed=seed, **q)
    if who["top"] == "camp":
        lo = hip + V(0, -.075, 0); q = lambda y: (y + .075) / (.46 * k + .12)
        c.loft(lo, topy, [(0, w * 1.12 + .017, d * 1.22 + .021 + spread * .3), (q(.05), w * 1.10 + .012, d * 1.18 + .012), (q(.16 * k), w * 1.04 + .008, d * 1.06 + .008), (q(.30 * k), w * 1.10 + .008, d * 1.12 + .008), (q(.40 * k), w * 1.14 + .006, d * 1.04 + .006), (q(.455 * k), sw * .82, d * .82), (1, sw * .42, .052)], fore, "top", up=spine, amp=.0055, freq=5, seed=seed, pleat=3.2)
        under = who.get("inner"); c.rod(hip + spine * (.355 if under else .30) * k + out(0, 0, d * (1.08 if under else 1.12) + .016), neck + out(0, .02, .060), .004, .044 if under else .040, "inner" if under else "skin", .004, cut=1, flat=(fore, .8))      # 티를 받쳐 입으면 단추 하나만 푼다
    else: trunk(-.024 if who.get("wear") and not over else 0, "top")
    if fem:
        for sx in (-1, 1): c.rod(hip + spine * .285 * k + out(sx * .046, 0, d * .72), hip + spine * .30 * k + out(sx * .046, 0, d * (.72 if not coat else .62)), .050 - .008 * coat - .012 * (over == "apron"), .044 - .008 * coat - .012 * (over == "apron"), "top", .045)
    for sx in (-1, 1): c.rod(neck + V(0, -.045, -.016), chest + out(sx * sw * .80, -.012 - slope, 0), .038, .045 if not fem else .036, "top", .04)      # 어깨로 내려가는 선
    if coat:
        c.part("coat"); long = (.50 if fem else .46) * k if over == "coat" else .09
        gap = (.045, .030) if over == "coat" else (.075, .055); th = .006
        c.loft(base + V(0, .02, 0) if over == "coat" else base + V(0, -.05 if not sit else 0, 0), topy, ([(0, w * .96 + .002, d * .98 + .002 + belly), (at(.10 * k), w * wa + .006, d * .92 + .006 + belly)] if over == "coat" else [(0, w * 1.08 + .020, d * 1.16 + .022 + belly + spread * .5), (at(.03 * k), w * 1.06 + .016, d * 1.10 + .017 + belly)]) + [(at(.15 * k), w * wa * (1.03 if who.get("belt") else 1.1) + .012, d * .92 + .014 + belly), (at(.30 * k), w * 1.06 + .012, d * 1.12 + .013 + belly * .3), (at(.41 * k), w * 1.10 + .012, d * 1.0 + .012), (at(.46 * k), sw * .84, d * .86), (1, sw * .46, .058)], fore, "over", up=spine, thick=th, gap=(gap[1] * .5, gap[1] * 1.6), amp=.0055, freq=8, seed=seed + 3)
        if fem:
            for sx in (-1, 1): a = hip + spine * .285 * k + out(sx * .060, 0, d * .74); c.rod(a, a + spine * .02, .050, .046, "over", .04)
        for sx in (-1, 1): c.rod(neck + V(0, -.050, -.018), chest + out(sx * sw * .84, -.010 - slope, 0), .040, .050 if not fem else .041, "over", .03)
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
        if not sit: c.loft(hip + V(0, -.40, 0) + swing * .8, hip + V(0, .13, 0), [(0, w * 1.12 + .02, d * 1.25 + .02 + spread), (.6, w * 1.08 + .012, d * 1.2 + .012 + belly + spread * .3), (1, w * wa + .018, d * .95 + .016 + belly, belly * .6 + .003)], fore, "over", up=V(0, 1, 0), thick=.005, gap=(-.10, -.11), amp=.008, freq=11, seed=seed, pleat=.9)
        c.part(); q = hip + spine * .125 * k; c.loft(q - spine * .016, q + spine * .016, [(0, w * wa + .017, d * .95 + .021 + belly, belly * .6 + .003), (1, w * wa + .017, d * .95 + .021 + belly, belly * .6 + .003)], fore, "over", up=spine)
        c.part(); c.loft(q, hip + spine * .38 * k, [(0, w * wa + .013, d * .95 + .018 + belly, belly * .6 + .003), (.6, w * 1.05 + .010, d * 1.10 + .018 + belly * .5, belly * .3 + .008), (1, w * 1.02, d * 1.04 + .018, .004)], fore, "over", up=spine, thick=.005, gap=(-.0, -.0))
        c.rod(hip + spine * .25 + out(-.3, 0, -.12), hip + spine * .25 + out(.3, 0, -.12), .125, .125, "over", .004, cut=1)
        for sx in (-1, 1): c.part(); c.cord([hip + spine * .37 * k + out(sx * .080, 0, d * 1.02 + .016), hip + spine * .43 * k + out(sx * .082, 0, d * .90 + .014), chest + out(sx * .078, .030, d * .42 + .010), chest + out(sx * .075, .048, .0)], [.010, .010, .010, .011], "trim", .004, flat=(fore, .6)); c.rod(chest + out(sx * .075, .045, .0), hip + spine * .13 * k + out(-sx * .05, 0, -d * .92 - .012), .011, .011, "trim", .01)
    elif who.get("waist") and not sit:      # 허리에만 두른 짧은 가죽 앞치마(나기)
        c.part("waist"); top_ = hip + spine * .118 * k
        c.loft(hip + V(0, -.235, 0) + swing * .5, top_, [(0, w * 1.17 + .032, d * 1.30 + .036 + spread * .8), (.55, w * 1.13 + .024, d * 1.26 + .028 + spread * .4), (1, w * 1.06 + .014, d * 1.10 + .016)], fore, "over", up=V(0, 1, 0), thick=.0045, gap=(-.125, -.105), amp=.010, freq=9, seed=seed, pleat=.95)
        c.part("strap2"); c.loft(top_ - spine * .020, top_ + spine * .016, [(0, w * 1.065 + .019, d * 1.11 + .021), (1, w * 1.05 + .017, d * 1.09 + .019)], fore, "over", up=spine)
        c.part("strap2"); a = top_ + out(0, 0, -(d * 1.10 + .024)); c.rod(a + out(-.016, 0, 0), a + out(.016, 0, 0), .013, .013, "over", flat=(fore, .6))
        for sx in (-1, 1): c.cord([a, a + out(sx * .036, .010, -.010), a + out(sx * .046, -.022, -.008), a], [.007, .010, .009, .006], "over", .004, flat=(fore, .5)); c.cord([a, a + out(sx * .018, -.07, -.004), a + out(sx * .026, -.145, .002)], [.007, .009, .008], "over", .004, flat=(fore, .5))
    elif low == "pants" and not sit and not who.get("wear"):
        c.part(); q = hip + spine * .035; c.loft(q - spine * .015, q + spine * .015, [(0, w * 1.0 + .008, d * 1.05 + .008 + belly), (1, w * .98 + .008, d * 1.03 + .008 + belly)], fore, "shoe", up=spine)
    if over == "jacket" and not sit:      # 덮개 달린 주머니
        for sx in (-1, 1): c.part("flap"); q = hip + spine * .045 + out(sx * (w * .70), 0, d * .92 + .020); c.rod(q + out(-sx * .034, .004, .012), q + out(sx * .030, -.004, -.016), .0135, .0135, "over", flat=(unit(out(sx * .55, 0, .84)), .35))
    if who["top"] == "camp":      # 앞을 연 반소매 셔츠: 벌어진 깃 사이로 목이 보인다
        c.part(); a = neck + out(0, -.035, .040); c.rod(a, hip + spine * (.36 if under else .33) * k + out(0, 0, d * .98 + .004), .036, .006, "inner" if under else "skin", flat=(fore, .45))
        for sx in (-1, 1):
            c.part(); a = neck + out(sx * .062, -.020, -.012); b = neck + out(sx * .054, -.050, .050); e = hip + spine * (.37 if under else .335) * k + out(sx * .010, 0, d * 1.02 + .010); c.rod(a, b, .013, .017, "top", flat=(out(sx * .5, .3, .8), .42)); c.rod(b, e, .019, .008, "top", .008, flat=(fore, .42)); c.rod(b, b + out(sx * .026, -.026, -.004), .015, .008, "top", .008, flat=(fore, .42))
        c.part(); c.loft(neck + V(0, -.066, -.012), neck + V(0, -.004, -.018), [(0, .097, .083), (.55, .080, .071), (.85, .069, .063), (1, .064, .059)], fore, "top", thick=.0050, gap=(.072, .050))
        for y in (.04, .13, .22, .30): c.part(); a = hip + spine * y * k + out(.008, 0, d * np.interp(y, [.04, .16, .3], [1.18, 1.06, 1.12]) + .014); c.rod(a, a + fore * .002, .0058, .0058, "trim")
    if who["top"] == "shirt":      # 셔츠 깃
        for sx in (-1, 1): c.part(); a = neck + V(0, -.012, -.02) + out(sx * .046, 0, 0); c.rod(a, neck + out(sx * .040, -.030, .046), .012, .014, "top", flat=(out(sx * .6, .2, .8), .4)); c.rod(neck + out(sx * .040, -.030, .046), neck + out(sx * .018, -.066, .056), .014, .006, "top", .008)
        if over == "jacket": c.part(); a = neck + out(0, -.046, .054); b = hip + spine * .17 * k + out(0, 0, d * 1.0 + .012); c.rod(a, a + V(0, -.014, .004), .011, .009, "tie"); c.cord([a + V(0, -.014, .002), hip + spine * .30 * k + out(0, 0, d * 1.08 + .012), b], [.009, .017, .020], "tie", .004, flat=(fore, .4))
    elif not coat and who["top"] != "camp": c.part(); c.loft(neck + V(0, -.050, -.004), neck + V(0, -.030, -.004), [(0, .066, .062), (1, .058, .056)], fore, "top", thick=.008)
    if who.get("wear"): who["wear"](c, SimpleNamespace(**{q: v for q, v in locals().items() if q not in ("c", "f")}))      # 행인의 옷(passers.py)
    # 목과 머리
    c.part("neck"); r = .050 if not fem else .040; c.rod(chest + V(0, .015, -.004), chin + upn * .05 - fwd * .012, r * 1.08, r, "skin"); c.rod(neck + V(0, -.05, .0), neck + V(0, -.07, .02), .045, .045, "skin", .03)
    for sx in (-1, 1): c.rod(face(sx * .058, .34, -.030), neck + out(sx * .012, -.052, .040), .011, .009, "skin", .018); c.rod(chin + upn * .06 - fwd * .052 + right * sx * .016, chest + out(sx * .022, .02, -.045), .012, .014, "skin", .016)      # 목빗근과 뒷목
    head_at = len(c.p)
    if "nagi" in who:      # 정해진 나기의 머리(figure.cpp). 덩이 넷이 저마다 한 재료
        for kind, tag_, m_ in ((2, "head", "skin"), (3, "nagi", "hair"), (4, "wire", "wire"), (5, "lens", "lens"))[:3 if who.get("clear") else 4]: c.part(tag_); c.add(kind, chin + upn * .109 * big, chin + upn * .109 * big, m_, 0, right, upn, fwd, ra=big, r=.175 * big)
    else: head(c, who, chin, face, look, 0, fem, p.get("mouth", 0))
    hw = .074 if fem else .080
    s = math.sin(math.tau * t); sway = V(.010 * s, .004 * abs(s), -.012 - .010 * math.cos(math.tau * t * 2)) if "feet" in p and p.get("toe") else V(.003 * s, 0, 0)
    if who.get("mane"): who["mane"](c, SimpleNamespace(**{q: v for q, v in locals().items() if q not in ("c", "f")}))
    elif "nagi" not in who: tress(c, who.get("hair", "short"), face, hw, p, sway, who)
    if who.get("beard"):
        c.part()
        for i in range(11): a = math.radians(np.interp(i, [0, 10], [-88, 88])); q = lambda y, o: face(math.sin(a) * (hw + o), y, math.cos(a) * (.080 + o) + .006); c.cord([q(.36 if abs(i - 5) > 2 else .16, -.002), q(.10, .002), face(math.sin(a) * .040, -.02, math.cos(a) * .070)], [.008, .014, .010], "hair", .008)
        for sx in (-1, 1): c.rod(face(0, .285, .104), face(sx * .024, .25, .090), .0075, .005, "hair", .006)
    if who.get("scarf"):
        c.part(); n0 = neck + V(0, -.012, .004); c.tag = "scarf"; c.loft(n0 + V(0, -.044, .0), n0 + V(0, .036, -.004), [(0, .078, .074), (.3, .092, .090), (.7, .088, .086), (1, .064, .064)], fore, "scarf", amp=.010, freq=10, seed=seed)
        c.rod(n0 + V(-.05, .012, .055), n0 + V(.052, -.022, .062), .026, .028, "scarf", .012, amp=.004, freq=30); a = n0 + out(.030, -.03, .082); e = V(.012 * s, .0, .012 * math.cos(math.tau * t * 2))
        c.part("scarf"); b = hip + spine * .30 * k + out(.044, 0, d * 1.12 + .040); c.cord([a, b, b + spine * -.13 + V(0, 0, .012) + e], [.022, .030, .034], "scarf", .012, flat=(fore, .42), amp=.004, freq=26)
        for j in range(8): q = b + spine * -.15 + V(0, 0, .012) + e + out((j - 3.5) * .0085, 0, 0); c.rod(q, q + V(.003 * math.sin(j * 2.), -.050 - .006 * (j % 3), .002), .0036, .0026, "scarf", .002)      # 술
    if who.get("glare") and "nagi" not in who:      # 테 없는 안경. 유리는 하얗게 비치고, 다리와 콧등만 가는 쇠
        for sx in (-1, 1):
            if who.get("clear"):
                y_ = .470; c.part("wire"); ring = [face(sx * (.0355 + .0205 * math.cos(q_)), y_ - .010 + .062 * math.sin(q_), .1015 - .0085 * (.0205 * math.cos(q_) + .0205) / .041) for q_ in np.linspace(0, math.tau, 13)]; c.cord(ring, [.0016] * 13, "wire")
            else:
                y_ = .470; c.part("lens"); c.rod(face(sx * .0225, y_, .1015), face(sx * .0465, y_, .0960), .0112, .0112, "lens", flat=(fwd, .16)); c.part("wire"); c.cord([face(sx * .0570, y_ + .015, .0930), face(sx * .0715, y_ + .018, .078), face(sx * (hw + .005), y_ + .012, -.004), face(sx * (hw + .006), y_ - .10, -.024)], [.0021] * 4, "wire")
            c.part("wire"); c.cord([face(sx * .0570, y_ + .015, .0930), face(sx * .0715, y_ + .018, .078), face(sx * (hw + .005), y_ + .012, -.004), face(sx * (hw + .006), y_ - .10, -.024)], [.0021] * 4, "wire")
        c.part("wire"); c.rod(face(-.012, .482, .105), face(.012, .482, .105), .0020, .0020, "wire")
    if who.get("hat") == "cap":      # 챙 달린 모자
        c.part("cap"); c.loft(face(0, .70, -.012), face(0, 1.10, -.012), [(0, hw + .021, .118), (.45, hw + .018, .114), (.8, hw * .78, .080), (1, .02, .02)], fwd, "hat", amp=.002, freq=5); c.rod(face(0, 1.10, -.012), face(0, 1.115, -.012), .008, .007, "hat", .004)
        c.part("cap"); c.rod(face(-.030, .715, .110), face(.030, .715, .110), .052, .052, "hat", flat=(upn, .13)); c.part("cap"); c.loft(face(0, .70, -.012), face(0, .75, -.012), [(0, hw + .0235, .1205), (1, hw + .023, .120)], fwd, "hat")
    # 팔과 손
    hands = p.get("hands", ((-.23, .78 * k, .05), (.23, .78 * k, .05))); roll = who.get("sleeve") == "roll"; short = who.get("sleeve") == "short"; ends = []; hold = p.get("hold", []); grip = p.get("grip", ()); hand_at = len(c.p); arms_at = []; layer = who.get("layer"); top = "over" if who.get("sleeves") else top
    for i, sx in enumerate((-1, 1)):
        arms_at.append((len(c.p),)); sh = chest + out(sx * sw * .90, -.028 - slope * 1.25, 0) + V(0, p.get("shrug", 0), 0); pole = V(*p["bends"][i]) if p.get("bends") and p["bends"][i] else V(sx * .55, -.6, -.55) if "pole" not in p else V(sx * p["pole"][0], *p["pole"][1:]); el, hd = bend(sh, V(*hands[i]), .285 * k, .25 * k, pole)
        arm = (p.get("arms") or {}).get(i)
        if arm:      # 걷는 팔: 손 자리가 아니라 어깨와 팔꿈치의 각으로. (어깨 각, 팔꿈치 굽힘, 벌림)
            g = lambda a, o: unit(out(sx * o, -math.cos(a), math.sin(a))); el = sh + g(arm[0], arm[2]) * .285 * k; hd = el + g(arm[0] + arm[1], arm[2] * .35) * .25 * k
        go = (p.get("reach") or {}).get(i)
        if go:      # 흔들리던 팔이 물건을 잡으러 갔다 온다. (얼마나, 손목 자리, 팔꿈치 쪽, 손바닥 쪽, 엄지 쪽)
            mid = (sh + hd) / 2; far = el - mid; far = far / (np.linalg.norm(far) + 1e-6); hd = hd + (V(*go[1]) - hd) * go[0]; el, hd = bend(sh, hd, .285 * k, .25 * k, far + (unit(V(*go[2])) - far) * go[0])
        arms_at[i] += (sh,); ru = (.052 if not fem else .041) * (.6 + .4 * fat) * (1.17 if coat else 1.) * who.get("arm", 1.); u = unit(hd - el); v = unit(el - sh); c.part("sleeve")
        if short:      # 반소매와 맨팔: 어깨, 위팔, 팔꿈치, 아래팔의 굵기가 다르다
            m = sh + (el - sh) * .66; c.loft(m, sh, [(0, ru * 1.29, ru * 1.29), (.14, ru * 1.20, ru * 1.20), (.6, ru * 1.10, ru * 1.10), (1, ru * 1.02, ru * 1.02)], fore if abs(v[2]) < .8 else V(0, 1, 0), top, amp=.004, freq=5, seed=11 + i + seed); c.rod(sh, sh + v * .02, ru * 1.03, ru * 1.03, top, .02)      # 소매 끝은 둥글게 오므라들지 않고 반듯하게 잘린다
            c.part("arm"); c.rod(m - v * .03, el, ru * .84, .0365, "skin"); q = el + (hd - el) * .34; c.rod(el, q, .0365, .0355, "skin", .002); c.rod(q, hd - u * .004, .0355, .0225, "skin", .002)      # 팔꿈치에서 조금 도톰했다가 손목으로 곧게 가늘어진다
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
        if who.get("watch") and i == 1:      # 왼팔의 손목시계
            q = hd - u * .030; R_ = across(u, V(sx, 0, .3))[2]; c.part("strap"); c.loft(q - u * .0085, q + u * .0085, [(0, .0262, .0262), (.5, .0268, .0268), (1, .0258, .0258)], R_, "strap", up=u); c.part("dial"); c.rod(q + R_ * .0245, q + R_ * .0300, .0158, .0150, "wire", flat=(R_, .5)); c.part("dial"); c.rod(q + R_ * .0290, q + R_ * .0325, .0120, .0120, "dial", flat=(R_, .4))
        inward = V(-sx, -.15, .10) if abs(u[1]) > .55 else (V(-sx * .35, -1, 0) if hd[1] < .95 or not hold else V(-sx * .9, -.35, 0))
        curl = 1.15 if (hold and (i == 1 or len(hold) > 1)) or i in grip else .42
        thumb = None
        if arm: inward = out(-sx, 0, -.38); curl = max(curl, .62); thumb = fore
        elif i in grip: inward = out(-sx, .1, .25); thumb = V(*p.get("shaft", (0, 1, 0)))
        if go: inward = inward + (V(*go[3]) - inward) * go[0]; curl = curl + (1.15 - curl) * go[0]; thumb = V(*go[4]) if go[0] > .5 else thumb
        hand(c, hd, u, inward, curl, sx, big=1.0 if fem else 1.14, thumb=thumb); ends.append((hd + u * .045, u))
    if p.get("brolly"):      # 미리 볼 때만: 우산을 함께 빚는다(영상에서는 Reel.gd 의 우산)
        at, up_, shut, long_, thin_, s0 = p["brolly"](ends[1][0]); up_ = unit(up_); q = lambda s_: at + up_ * (s_ - s0) * long_; R = (.62 + (.055 - .62) * shut) * thin_; drop = .27 + (.64 - .27) * shut; f0 = V(0, 0, 1) if abs(up_[2]) < .8 else V(0, 1, 0)
        c.part("arm"); c.rod(q(-.19), q(.91), .010, .010, "shoe"); c.rod(q(-.19), q(-.19) - fwd * .03, .011, .011, "shoe"); c.part("arm"); c.loft(q(.88 - drop), q(.88), [(0, R, R), (.35, R * .86, R * .86), (.7, R * .52, R * .52), (1, .012, .012)], f0, "umr", up=up_, thick=.004 + .014 * (1 - shut), amp=.012 * shut, freq=8, pleat=.9)
        if shut < .12: c.rod(q(.800), q(.802), R * .46, R * .46, "umr", flat=(up_, .05))
    # 찍기
    if "nagi" in who:      # 목과 팔의 살도 얼굴과 같은 색과 그늘로(77 이 그 표시)
        for q in c.p:
            if q[0] == 0 and c.mats[int(q[3])] == "skin" and not q[5]: q[7] = 77
    P = np.array(c.p, float); Q = np.array(c.prof, float); z = np.zeros((H, W)); n = np.zeros((H, W, 3)); m = np.zeros((H, W), np.int32); sh = np.zeros((H, W)); dp = lambda a: a.ctypes.data_as(ctypes.POINTER(ctypes.c_double)); sun = people.SUN.copy()
    lib().nagi_slim(ctypes.c_double(who.get("slim", 1.3)))
    lib().nagi_light(ctypes.c_double(max(-1., -.725 + 1.2 * math.sin(yaw))))      # 그 그림처럼 얼굴이 돌면 빛도 함께 돌아 볼이 파여 보이지 않는다
    if layer: show = np.zeros(len(P), np.uint8); show[slice(*{"body": (0, head_at), "head": (head_at, hand_at), "arm": (arms_at[1][0], None), "arm0": (arms_at[0][0], arms_at[1][0])}[layer])] = 1; lib().only(show.ctypes.data_as(ctypes.c_char_p))      # 행인은 몸, 머리, 팔을 따로 찍는다
    lib().shoot(dp(P), len(P), dp(Q), ctypes.c_double(yaw), W, H, FOOT, ctypes.c_double(PPM), dp(sun), dp(z), dp(n), m.ctypes.data_as(ctypes.POINTER(ctypes.c_int32)), dp(sh))
    if layer: lib().only(None)
    on = m >= 0
    own = sh > 5; tone = np.where(own, sh - 10, 0); sh = np.where(own, 0, sh)      # 나기의 머리는 밝기를 따로 받아 끝에서 그 그림의 색으로 칠한다
    mat_of = np.array([int(q[3]) for q in c.p]); mm = np.where(on, mat_of[np.maximum(m, 0)], -1)
    if who["top"] == "camp" and under:      # 받쳐 입은 둥근 목 티셔츠: 목 아래의 살을 둥근 목선에서 잘라 천으로 바꾼다. 목둘레 띠는 조금 밝다
        cy, sy = math.cos(yaw), math.sin(yaw); X = (np.arange(W) + .5 - W / 2)[None] / PPM; Y = ((H - FOOT - np.arange(H) - .5) / PPM)[:, None]; side = X * cy - z * sy - neck[0]; deep = X * sy + z * cy - neck[2]
        tag_ = np.array(c.tags, object)[np.maximum(m, 0)]; body_ = on & ((mm == c.mats.index("skin")) & (tag_ != "head") & (tag_ != "arm") | (mm == c.mats.index("inner"))) & (np.hypot(side, deep) < .16) & (Y < neck[1] + .02); edge = neck[1] - .050 + 11. * side * side - Y
        tee = body_ & (edge > 0); bare = body_ & (edge <= 0) & (mm == c.mats.index("inner")); lit = np.clip(n @ np.array([.45, .6, .66]), 0, 1); own[tee] = False; tone[tee] = 0; sh[tee] = (.10 + .42 * lit)[tee]; sh[tee & (edge < .012)] += .30; sh[tee & (edge >= .012) & (edge < .018)] -= .12
        mm[tee] = c.mats.index("inner"); mm[bare] = c.mats.index("skin")
    f.z = z; f.n = n; f.f = sh + .04; hd_ = np.isin(m, [i for i, q in enumerate(c.tags) if q == "head"]); f.f[hd_] = f.f[hd_] * .55 + .02; f.soft = (hd_ & on, .42 if who.get("glare") else .55 if who["top"] and F_young(who) else .75); f.m = np.full((H, W), -1)
    frame = dict(hip=hip, spine=spine, right=out(1, 0, 0), fore=fore, k=k, chin=chin, fr=right, fu=upn, ff=fwd, big=big, hw=hw, fem=fem, wide=w)
    f.f += paint(c, m, mm, z, n, who, p, frame, yaw)
    for i, name in enumerate(c.mats): f.m[mm == i] = f.mat(name)
    f.k = 1
    if layer: return f, dict(chin=chin, sh=arms_at[layer != "arm0"][1], hand=ends[layer != "arm0"][0], hip=hip, chest=chest)
    for thing in hold: thing(f, ends, face)
    if who.get("hat", "cap") != "cap": people.hat(f, who["hat"], chin, crown, look, hw + .006, face)
    if who.get("bag"):
        a = chest + out(-.10, .035, 0); b = hip + out(.22, -.02, .02)
        for s0 in (1, -1):      # 끈은 가슴과 등을 둥글게 감아 옷에 묻히지 않는다
            at = [a + (b + V(0, .05, 0) - a) * (i / 6) + V(0, .02 * (1 - i / 6), 0) + out(0, 0, s0 * (.050 + .078 * max(0, math.sin(math.pi * (.12 + i / 6 * .86))) ** .6)) for i in range(7)]
            for u, v in zip(at, at[1:]): f.limb(u, v, .010, .010, "bag", push=.05)
        f.stack(b + V(0, -.17, 0), b + V(0, .06, 0), [(0, .058, .120), (.9, .060, .128), (1, .05, .12)], "bag", .10, 3)
    brow = who["colors"]["hair"]; brow = "a8a4a0" if who.get("old") else ("6e4a3c" if fem else brow if isinstance(brow, str) else "2a2028")
    colors = {"inner": who.get("inner", "26262b"), "sole": "2a2630", "trim": "e8dcc4", "sock": who["colors"].get("sock", who["colors"]["skin"]), "lip": who.get("lip", "b0645a" if fem else "a86a58"), "dark": "3a1a1c", "belt": who["colors"].get("belt", who["colors"].get("over", "888888")), "tie": who.get("tie", "7a2a30"), "brow": brow, "lash": "17110f", "white": "e9e2d8", "iris": who.get("iris", "4a2e22"), "frame": who.get("glasses", "30303c"), "lens": "e9eef6", "wire": "b9bcc4", "strap": "4a3226", "dial": "e6e1d2", "lace": "e4dfd2", "sole2": "a39c8e", "sock2": "8b8f98", **people.THINGS, **who["colors"]}
    rgb, norm = f.finish(colors, dither=.45)
    if own.any(): nagi_face(rgb, norm, own, tone, m, z, c, frame, yaw, p, who)
    return rgb, norm


_ramps = None
def nagi_ramps():
    """그 그림(nagi_design/src4/dot.py)의 여덟 단 색"""
    global _ramps
    if _ramps is None:
        import colorsys
        def one(hx):
            h, s, v = colorsys.rgb_to_hsv(*(int(hx[i:i + 2], 16) / 255 for i in (0, 2, 4))); out = []
            for k in range(8):
                t = (k - 4) / 4; q = np.array(colorsys.hsv_to_rgb(h, min(1, s * (1 - .28 * t)), min(1, v * (1 + (.80 if t < 0 else .75) * t) + max(0, t) * .06)))
                out.append(q * (1 + .25 * t) + np.array([.20, .11, .19]) * -t * .25 * (.35 + v) if t < 0 else q + np.array([.09, .045, -.02]) * t)
            return np.clip(out, 0, 1)
        _ramps = np.array([one(h) for h in ("c99577", "2f2523", "c9d4d2", "cfe0f2", "1c1315", "2c211f", "e6dccb", "5a3a24")])      # 살, 머리, 쇠, 유리, 먹, 눈썹, 흰자, 눈동자
    return _ramps


def nagi_face(rgb, norm, own, lum, m, z, c, F, yaw, p, who):
    """정해진 평소의 나기(nagi_design/셋째판/3_평소의_나기.png)를 그 그림의 식으로 칠한다. 자리와 수는 fig2.js 의 셋째·넷째 얼굴에서 그대로 가져왔다"""
    H, W = m.shape; PPM, FOOT = people.PPM, people.FOOT; px = 1 / PPM / F["big"]; cy, sy = math.cos(yaw), math.sin(yaw); lum = lum.copy()
    X = np.broadcast_to((np.arange(W) + .5 - W / 2) / PPM, (H, W)); Y = np.broadcast_to(((H - FOOT - np.arange(H) - .5) / PPM)[:, None], (H, W)); P = np.stack([X * cy - z * sy, Y, X * sy + z * cy], -1)
    o = (P - F["chin"]) / F["big"]; x, y, d = o @ F["fr"], o @ F["fu"] - .109, o @ F["ff"]; ax = np.abs(x); sd = np.sign(x)
    tags = np.array(c.tags + [""], object)[np.where(own, m, -1)]; ink = np.zeros((H, W), int)
    for i, n in enumerate(("head", "nagi", "wire", "lens")): ink[tags == n] = i
    skin = own & (ink == 0); face = skin & (tags == "head") & (d > .015) & (y > -.14); hair = own & (ink == 1)
    bump = max(px, .0035) / .0035      # 도트가 굵으면 가는 선도 한 점은 되게
    # 주근깨
    for i in range(4): q = face & (np.hypot(ax - .026 - .0068 * i, y + .021 + .0045 * (i % 2)) < max(.0013 + px * .2, px * .62)); lum[q] -= .20
    # 눈썹과 입
    look, look2 = who.get("mood", ((1, 0, .8, -.2), (.8, -.5)))
    b = (ax - .034) / .0135; by = y - (.0250 + look[2] * .004 * np.where(sd > 0, 1., .6) + .0040 * (1 - b * b) * 1.25 + .0040 * b * look[3]); ink[face & (np.abs(b) < 1) & (np.abs(by) < np.maximum(.0032 * (1 - .55 * np.clip((b - .1) / .9, 0, 1)), px * .55))] = 5
    mx = x - look2[1] * .006; my = y + .0560 - look2[0] * mx * mx * 20 - look2[1] * mx * .16; q = face & (np.abs(mx) < .0185) & (np.abs(my) < max(.00135, px * .52)); ink[q] = 4; lum[face & (np.abs(np.abs(mx) - .0195) < max(.0016, px * .5)) & (np.abs(my) < .0035) & ~q] -= .14
    if who.get("clear"):
        ex, ey = (ax - .0320) / .0135, (y + .0015) / .0115; hi = 1 - .75 * ex * ex; lo = -.80 * (1 - ex * ex); eye = face & (np.abs(ex) < 1) & (ey < hi) & (ey > lo); ink[eye] = 6; lum[eye] -= .05; r = np.hypot(x - sd * .0320, y + .0015) / .0086; ink[eye & (r < 1)] = 7; ink[eye & (r < .6)] = 4; ink[face & (np.abs(ex) < 1.12) & (ey >= hi - .02) & (ey < hi + max(.26, px / .0115 * .9))] = 4
    # 곱슬마다 소용돌이
    if hair.any():
        raw = np.zeros((260, 8)); g = lib(); n_ = g.nagi_curls(raw.ctypes.data_as(ctypes.POINTER(ctypes.c_double))); raw = raw[:n_]; ce, nn, ra, fi = raw[:, :3], raw[:, 3:6], raw[:, 6], raw[:, 7]
        Q = np.stack([x[hair], y[hair], d[hair]], 1); b = (np.linalg.norm(Q[:, None] - ce[None], axis=2) - ra).argmin(1); v = Q - ce[b]; t1 = np.cross(nn[b], [.1, 1, .2]); t1 /= np.linalg.norm(t1, axis=1)[:, None]; t2 = np.cross(nn[b], t1); u_, v_ = (v * t1).sum(1), (v * t2).sum(1); l = np.hypot(u_, v_)
        lum[hair] += np.sin(l * min(780, 2 * np.pi / (2.7 * px)) + np.arctan2(u_, v_) + fi[b]) * .20 * np.clip(2.2 - l / ra[b], 0, 1)
        low = np.zeros((H, W), bool); low[hair] = ((np.linalg.norm(Q[:, None] - ce[None], axis=2) - ra).min(1) > .0045) & (Q[:, 1] < .012) & (Q[:, 2] < -.02)      # 귀 뒤와 목덜미: 짧게 자른 결
        th = np.arctan2(x, -.030 - d)[low] * 15 * (1 + 3. * np.clip(.0 - y[low], 0, .1)); lane = np.floor(th * 1.0); r1 = lambda q: np.abs(np.sin(q * 12.9898) * 43758.5453) % 1
        seg = (y[low] / .0062 + r1(lane)) % 1; lum[low] = lum[low] * .75 + .10 + (r1(lane + np.floor(y[low] / .0062 + r1(lane)) * 7.3) - .5) * .17 + (seg - .5) * .07
    # 코 아래는 매끈한 달걀꼴로 빛을 셈해 볼과 입가의 그늘을 한 덩어리로 잇는다(얼룩지면 처진 살로 보인다)
    e = np.stack([x / .064 ** 2, (y + .010) / .100 ** 2, (d - .006) / .094 ** 2], -1); e /= np.linalg.norm(e, axis=-1)[..., None] + 1e-9; fl = max(-1., -.725 + 1.2 * math.sin(yaw)); lx, ly, lz = math.sin(fl) * .801, .599, math.cos(fl) * .801
    L_ = np.array([lx * cy - lz * sy, ly, lx * sy + lz * cy]); L_ = np.array([L_ @ F["fr"], L_ @ F["fu"], L_ @ F["ff"]]); even = .16 + .84 * np.clip((e @ L_) * .62 + .38, 0, 1)
    ease = lambda v, a_, b_: np.clip((v - a_) / (b_ - a_), 0, 1); soft = ease(-y, .010, .030) * ease(y, -.098, -.082) * ease(d, -.012, .012) * (1 - ease(.024 - ax, 0, .008) * ease(y, -.050, -.040)); cheek = skin & (tags == "head")
    lum[cheek] = (lum + (even - lum) * .85 * soft)[cheek]; lum[skin] += .03
    lum[ink == 3] = (.86 + .14 * np.clip((y + .012) / .020, 0, 1))[ink == 3]; lum[ink == 2] += .1
    rnd = np.random.default_rng(5).random((H, W)); k = np.clip(np.floor(lum * 6.6 + .25 + (rnd - .5) * np.where(hair, .12, .30)), 0, 7).astype(int); k[(ink == 4) | (ink == 5)] = np.clip(k, 2, 4)[(ink == 4) | (ink == 5)]
    zz = np.where(m >= 0, z, -9.); front = np.zeros((H, W), bool)      # 앞에 겹친 것의 테두리
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)): front |= np.roll(zz, (dy, dx), (0, 1)) > zz + .022
    k = np.where(front & own & (ink != 6), np.maximum(0, k - 2), k); col = nagi_ramps()[ink, k]
    rgb[own, :3] = (np.clip(col[own], 0, 1) * 255).astype(np.uint8); full = rgb[..., 3] > 0; src = own & full      # 테두리는 그 그림처럼 바깥에 두른다. 안쪽을 까맣게 먹으면 코끝이 잘린다
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)): q = np.roll(src, (dy, dx), (0, 1)) & ~full; rgb[q] = (17, 11, 14, 255); norm[q] = np.roll(norm, (dy, dx), (0, 1))[q]


def paint(c, m, mm, z, n, who, p, F, yaw):
    """재료마다 결과 바느질과 닳은 자리를 밝기로 더하고, 얼굴은 자리마다 다른 색을 입힌다. 덩이에 붙은 좌표로 칠해 움직여도 무늬가 따라온다"""
    H, W = m.shape; PPM, FOOT = people.PPM, people.FOOT; on = m >= 0; L = np.zeros((H, W)); px = 1 / PPM; cy, sy = math.cos(yaw), math.sin(yaw)
    X = np.broadcast_to((np.arange(W) + .5 - W / 2) / PPM, (H, W)); Y = np.broadcast_to(((H - FOOT - np.arange(H) - .5) / PPM)[:, None], (H, W)); P = np.stack([X * cy - z * sy, Y, X * sy + z * cy], -1)
    N3 = np.stack([n[..., 0] * cy - n[..., 2] * sy, n[..., 1], n[..., 0] * sy + n[..., 2] * cy], -1)
    is_ = lambda name: mm == (c.mats.index(name) if name in c.mats else -5)
    def put(mask, name): mm[mask] = c.mat(name)
    seen = np.unique(m[on]); rnd = np.random.default_rng(who.get("seed", 1)); each = rnd.random(len(c.p)); along = np.zeros((H, W)); round_ = np.zeros((H, W)); ang = np.zeros((H, W)); left = np.full((H, W), 9.); tag = np.empty((H, W), object); tag[:] = ""
    for i in seen:      # 덩이마다: 축을 따라간 길이, 둘레를 돈 길이
        q = c.p[i]; k = m == i; a, b = np.array(q[8:11]), np.array(q[11:14]); d = b - a; l = np.linalg.norm(d) + 1e-9; u = d / l; o = P[k] - a; s = o @ u; o = o - s[:, None] * u
        r0 = unit(np.cross(u, V(0, 0, 1) if abs(u[2]) < .9 else V(0, 1, 0))); f0 = np.cross(r0, u); A = np.arctan2(o @ r0, o @ f0); R = np.linalg.norm(o, axis=1); along[k] = s; ang[k] = A; round_[k] = A * (np.median(R) if len(R) else 0); left[k] = l - s; tag[k] = c.tags[i]
    hip = F["hip"]; o = P - hip; bx, by, bz = o @ F["right"], o @ F["spine"] / F["k"], o @ F["fore"]; back = (N3 @ F["fore"]) < 0
    ns = lambda a, b: people.noise(a + 40, b + 40) - .5
    def line(k, v, at, deep=.13, lit=.05, w=.62):      # 솔기: 어두운 금과 그 아래 밝은 턱
        q = np.abs(v - at); L[k & (q < px * w)] -= deep; L[k & (np.abs(v - at + px * 1.3) < px * w)] += lit
    def stitch(k, v, at, run, step=.0085): L[k & (np.abs(v - at) < px * .55) & ((run / step) % 1 < .58)] += .12; L[k & (np.abs(v - at) < px * .55) & ((run / step) % 1 >= .58)] -= .07
    def drape(k, r, folds):
        """천의 주름. 밝기를 긋는 대신 천의 높낮이를 셈해 면을 기울인다: 그림의 단과 게임의 빛이 함께 따라온다.
        주름 하나는 (시작, 휘는 곳, 풀리는 끝, 폭, 높이). 좁게 시작해 가운데가 넓고 끝에서 풀린다. 아래쪽 비탈은 가파르고 위쪽은 완만하다. 막대(굵기가 같음)도 금(굵기가 없음)도 아니게(사용자 2026-12-31)"""
        if not k.any() or not who.get("drape", 1.): return
        s = max(-1., min(1., p.get("twist", 0.) / .13)); x, y = bx[k] / r, by[k]; T = np.linspace(0, 1, 25); smooth = lambda v: v * v * (3 - 2 * v)
        def height(x, y):
            h, pit = np.zeros(len(x)), np.zeros(len(x))
            for p0, p1, p2, w, a in folds:      # 어깨가 앞으로 나간 쪽이 더 당겨지고, 늘어진 가운데는 걸음을 따라 조금 흔들린다
                g = s * np.sign(p0[0]); p0, p1, p2 = np.array(p0), np.array(p1) + (.008 * s, .006 * g), np.array(p2) + (.012 * s, .010 * g); C = np.outer((1 - T) ** 2, p0) + np.outer(2 * T * (1 - T), p1) + np.outer(T * T, p2)
                v = p2 - p0; side_ = 1. if v[0] > 0 or abs(v[0]) < 1e-6 else -1.; near = np.full(len(x), 9.); q, e = np.zeros(len(x)), np.zeros(len(x))
                for i in range(24):
                    d = C[i + 1] - C[i]; l = np.hypot(*d); d = d / l; m = side_ * np.array((-d[1], d[0])); t = np.clip((x - C[i, 0]) * d[0] + (y - C[i, 1]) * d[1], 0, l); ox, oy = x - C[i, 0] - d[0] * t, y - C[i, 1] - d[1] * t; dist = np.hypot(ox, oy); c_ = dist < near
                    near[c_] = dist[c_]; q[c_] = (T[i] + t / l / 24)[c_]; e[c_] = (np.where(ox * m[0] + oy * m[1] < 0, -1, 1) * dist)[c_]
                wide = w * (.42 + .58 * np.sin(np.pi * np.clip(q * .9 + .08, 0, 1)) ** .8); up = a * (1 + .30 * g) * smooth(np.clip(q / .16 + .35, 0, 1)) * smooth(np.clip((1 - q) / .55, 0, 1)); u = e / wide
                h += up * np.where(u < 0, smooth(np.clip(1 + u / .50, 0, 1)), smooth(np.clip(1 - u / 1.45, 0, 1))); pit += up / .008 * np.where(u < -.45, .85 * smooth(np.clip(1 + (u + .45) / .95, 0, 1)), smooth(np.clip(1 - (u + .45) / .40, 0, 1))) - .75 * up / .008 * smooth(np.clip(1 - np.abs(u - .30) / .75, 0, 1))      # 골은 어둡고 등성이는 밝다. 골 아래는 도트로 풀린다
            return h, pit
        E = .0022; h, pit = height(x, y); hx, hy = (height(x + E, y)[0] - h) / E / r, (height(x, y + E)[0] - h) / E; big_ = who.get("drape", 1.); N = N3[k]; R_, U_ = F["right"], F["spine"]
        N = N - big_ * (hx[:, None] * (R_ - N * (N @ R_)[:, None]) + hy[:, None] * (U_ - N * (N @ U_)[:, None])); N /= np.linalg.norm(N, axis=1)[:, None]
        n[k] = np.stack([N[:, 0] * cy + N[:, 2] * sy, N[:, 1], -N[:, 0] * sy + N[:, 2] * cy], 1); L[k] -= .12 * big_ * np.clip(pit, -1.3, 1.2)
    def cloth(name, kind):
        k = is_(name)
        if not k.any(): return k
        if kind == "twill": L[k] += (.050 * np.sign(np.sin((along + round_) * 2 * np.pi / .0125)) + .13 * ns(along * 60, round_ * 60) + .07 * ns(along * 240, round_ * 240))[k]
        elif kind == "knit": L[k] += (.075 * np.sin(round_ * 2 * np.pi / .0135) + .055 * np.sin(along * 2 * np.pi / .0110 + np.sign(np.sin(round_ * 2 * np.pi / .0135)) * 1.2) + .06 * ns(along * 50, round_ * 50))[k]
        elif kind == "linen": L[k] += (.10 * ns(along * 28, round_ * 330) + .08 * ns(along * 330, round_ * 28) + .10 * ns(along * 34, round_ * 34))[k]
        elif kind == "wool": L[k] += (.05 * np.sign(np.sin(along * 2 * np.pi / .021)) * np.sign(np.sin(round_ * 2 * np.pi / .0145 + along * 300)) + .09 * ns(along * 210, round_ * 210) + .08 * ns(along * 30, round_ * 30))[k]
        return k
    # 윗옷
    top = cloth("top", {"camp": "linen", "shirt": "linen", "tee": "linen", "knit": "knit"}[who["top"]]); torso = top & (tag == "torso"); sleeve = tag == "sleeve"
    if who["top"] in ("camp", "shirt", "tee"):      # 겨드랑이에서 등 가운데로 당겨진 둘, 옆 솔기에서 허리를 가로질러 사라지는 둘, 밑단에서 접혀 올라온 하나. 소매에도 하나씩
        wide_ = F["wide"] / .15; turn_ = lambda *folds: folds if "nagi" in who or who.get("seed", 1) % 2 else tuple((*((-x, y) for x, y in q[:3]), *q[3:]) for q in folds)      # 사람마다 같은 자리에 접히지 않게 좌우를 바꾼다
        drape(torso & back, wide_, turn_(((.146, .322), (.098, .258), (.018, .196), .042, .0095), ((-.146, .300), (-.112, .232), (-.066, .172), .044, .0085), ((-.156, .080), (-.086, .006), (.046, .022), .042, .0100), ((.156, .134), (.112, .094), (.050, .088), .034, .0075), ((.034, -.088), (.026, -.055), (.040, -.012), .030, .0055)))
        drape(torso & ~back, wide_, turn_(((-.146, .315), (-.096, .255), (-.026, .208), .042, .0090), ((.150, .186), (.092, .138), (.022, .136), .036, .0085), ((-.156, .092), (-.084, .030), (.000, .044), .040, .0098), ((-.062, -.085), (-.050, -.025), (-.080, .030), .030, .0075)))
        drape(is_("top") & sleeve, 1., turn_(((.150, .300), (.182, .262), (.225, .250), .028, .0085), ((-.150, .285), (-.180, .240), (-.222, .235), .026, .0080)))
    if who["top"] == "camp":
        yoke = .372 + .010 * np.cos(bx * 22); line(torso & back, by, .372, .15, .06); stitch(torso & back, by, .365, bx)
        hem = torso & (along < .028); stitch(hem, along, .019, bx + bz); line(hem, along, .0045, .08, .02)
        side = np.abs(bz) < px * .7; L[torso & side & (np.abs(bx) > .08)] -= .13
        front = torso & ~back; line(front & (by < .32), bx, -.013, .12, .03); line(front & (by < .32), bx, .019, .10, .03); stitch(front & (by < .32), bx, .015, by)
        pk = front & (bx > .042) & (bx < .106) & (by > .215) & (by < .300); edge = np.minimum(np.minimum(bx - .042, .106 - bx), np.minimum(by - .215 - .18 * np.maximum(0, np.abs(bx - .074) - .018), .300 - by)); L[pk & (np.abs(edge) < px * .8)] -= .14; stitch(pk, edge, .0055, bx + by); L[pk & (edge > 0) & (edge < .003)] += .04; line(pk, by, .286, .10, .05)
        s_ = top & sleeve; stitch(s_ & (along < .03), along, .016, round_); line(s_ & (along < .03), along, .0035, .07, .02)
    elif who["top"] == "tee": s_ = top & sleeve; stitch(torso & (along < .03), along, .015, bx + bz); stitch(s_, left, .012, round_)
    elif who["top"] == "shirt": line(torso & ~back, bx, .012, .12, .03); line(torso & back, by, .372, .13, .05)
    # 겉옷
    if who.get("over") in ("coat", "jacket"):
        ov = cloth("over", "twill" if who["over"] == "coat" else "wool"); co = ov & (tag == "coat"); line(co & back, bx, 0., .13, .05)
        for x_ in (-.062, .062): line(co & back & (by < .30), bx, x_ + .10 * (by - .12) ** 2, .09, .03)
        line(co & (np.abs(bx) > .07), bz, -.012, .10, .03); e = co & (along < .03) & (by < 0); stitch(e, along, .016, bx + bz)
        if who["over"] == "jacket": line(co & back & (by < .04), bx, .003, .20, .04)
        s_ = ov & sleeve; line(s_ & (left < .06), left, .034 if who["over"] == "coat" else .040, .08, .03); L[s_] -= .10 * (np.abs(ang[s_] - 2.4) < .05)
        for side in (.046, -.046): stitch(co & ~back & (by < .3), bx, side, by)
    elif who.get("waist"):
        k = is_("over") & (tag == "waist"); fr = k & ~back; L[is_("over")] += (.16 * ns(bx * 16 + bz * 9, by * 12) + .10 * ns(bx * 70, by * 70))[is_("over")]      # 손을 닦아 얼룩덜룩한 가죽
        stitch(k, along, .012, bx + bz); line(k, along, .0040, .08, .03); pk = fr & (bx < -.030) & (bx > -.108) & (by < .02) & (by > -.12); e = np.minimum(np.minimum(-.030 - bx, bx + .108), np.minimum(.02 - by, by + .12)); L[pk & (e < px * .9)] -= .13; stitch(pk, e, .0060, bx + by); line(pk, by, .004, .09, .03)
        b2 = is_("over") & (tag == "strap2"); L[b2] += .05
    elif who.get("over") == "apron":
        ov = cloth("over", "twill"); L[ov] += (.12 * ns(bx * 26, by * 18))[ov]; stitch(ov, np.abs(bx), .125, by); pk = ov & ~back & (np.abs(bx) < .085) & (by < -.03) & (by > -.17); e = np.minimum(np.minimum(.085 - np.abs(bx), by + .17), -.03 - by); L[pk & (e < px * 1.1)] -= .14; stitch(pk, e, .006, bx + by); line(pk, bx, 0., .10, .04)
    # 아래옷
    if who["low"] == "pants":
        lo = cloth("low", "twill"); leg = lo & (tag == "leg")
        L[leg] += (.10 * np.clip(ns(along * 9, ang * 1.4) * 2, -.4, 1) * (np.abs(np.cos(ang)) > .3))[leg]
        for q in (math.pi / 2, -math.pi / 2): k = leg & (np.abs(ang - q) < px / .055 * .7); L[k] -= .15; k = leg & (np.abs(ang - q - .07) < px / .055 * .6) & ((along / .0085) % 1 < .6); L[k] += .10
        k = leg & back; v = P[..., 1] - hip[1]      # 뒷주머니
        for sx in (-1, 1): q = np.abs(bx - sx * .066); e = np.minimum(.036 - q, np.minimum(v + .165 - .35 * np.maximum(0, .018 - q) * 0 - .25 * q, -.045 - v)); L[k & (e > 0) & (e < px * 1.)] -= .17; stitch(k & (e > 0), e, .0055, v + bx); L[k & (e > .001) & (e < .004)] += .03
        k = leg & (np.abs(left) < .034); stitch(k, left, .006, round_)
    else: lo = cloth("low", "wool"); stitch(lo, along, .014, bx + bz); L[is_("sock")] += (.06 * np.sin(round_ * 2 * np.pi / .009) + .05 * ns(along * 60, round_ * 60))[is_("sock")]
    if who.get("scarf"): cloth("scarf", "knit")
    k = is_("hat") & (tag == "cap"); L[k] += (.10 * ns(along * 200, round_ * 200) - .10 * (np.abs((ang / (math.pi / 3) + .5) % 1 - .5) < .03))[k]
    # 신
    k = is_("shoe"); L[k] += (.10 * ns(P[..., 0] * 90, P[..., 2] * 90 + P[..., 1] * 70))[k]; k = is_("sole") & (tag == "sole"); L[k & (np.abs(N3[..., 1]) < .8)] += .10 * (np.sin((P[..., 0] + P[..., 2]) * 2 * np.pi / .010) > .3)[k & (np.abs(N3[..., 1]) < .8)]; k = is_("sock2"); L[k] += .10 * np.sin(round_ * 2 * np.pi / .008)[k]
    if is_("dial").any(): k = is_("dial"); L[k] += .35 * 0; q = k & ((np.abs(ang) < .5) | (np.abs(along) < .001)); L[k & (np.abs(ang - 1.1) < .22)] -= .5; L[k & (np.abs(ang + 2.0) < .22)] -= .5
    # 머리카락
    k = is_("hair")
    if k.any():
        L[k] += (each[np.maximum(m, 0)] - .5)[k] * .12; cu = k & (tag == "curl") & (np.maximum(left, along) < .03)
        mid = F["chin"] + F["fu"] * .13 * F["big"] - F["ff"] * .018
        for i in np.unique(m[cu]):      # 뭉치마다 소용돌이 하나
            q = m == i; a = np.array(c.p[i][8:11]); nn = unit(a - mid); t1 = unit(np.cross(nn, V(.1, 1, .2))); t2 = np.cross(nn, t1); o_ = P[q] - a; x_, y_ = o_ @ t1, o_ @ t2; rr = np.sqrt(x_ ** 2 + y_ ** 2); L[q] += .22 * np.sin(np.arctan2(y_, x_) * (1 if i % 2 else -1) + rr * 2 * np.pi / .0112 + each[i] * 6) - .10 + 5.5 * np.clip(rr - .014, 0, .02) * -1
        st = k & (tag == "hair"); L[st] += (.14 * np.sin(ang * 5 + each[np.maximum(m, 0)] * 9) + .12 * ns(ang * 4 + each[np.maximum(m, 0)] * 30, along * 16))[st]
        hy = ((P - F["chin"]) @ F["fu"]) / (.226 * F["big"]); L[st] += (.17 * np.exp(-((hy - .80 - .03 * np.sin(ang * 3)) / .055) ** 2))[st]
    # 살결과 얼굴
    sk = is_("skin"); L[sk] += (.05 * 1 * ns(P[..., 0] * 70 + P[..., 2] * 50, P[..., 1] * 70))[sk]
    o = (P - F["chin"]) / F["big"]; x, y, d = o @ F["fr"], o @ F["fu"], o @ F["ff"]; face = (sk | is_("lip") | is_("dark")) & (tag == "head") & (d > .040) & ((N3 @ F["ff"]) > .02); ax = np.abs(x); fem = F["fem"]
    if face.any() and "nagi" not in who:
        E = .1058; kind = FACES[who.get("face") or face_of(who, fem)]; hw_, hh = (.0165, .0085) if fem else (.0152, .0070); hh *= kind["eye"]; ex = (ax - .0335) / hw_; ey = (y - E) / hh; lid = np.clip(1 - ex ** 2, 0, 1); hi = .95 * lid ** .7 + .10 * ex; lo_ = -.72 * lid ** .8; inside = face & (np.abs(ex) < 1)
        if who.get("glare") and not who.get("clear"): pass
        elif p.get("blink"): put(face & (np.abs(ex) < 1.05) & (np.abs(ey + .45 + .35 * lid) < .22), "lash")
        else:
            eye = inside & (ey < hi) & (ey > lo_); put(eye, "white"); L[eye] += .16; L[eye & (ey > hi - .45)] -= .16; gx = ax - .0335 - p.get("gaze", 0) * np.sign(x) * .004; gy = y - E - .0003; rr = np.sqrt(gx ** 2 + gy ** 2); ir = .0066 if fem else .0056
            put(eye & (rr < ir), "iris"); put(eye & ((rr < ir * .52) | (np.abs(rr - ir) < px * .5)), "lash"); q = eye & (np.hypot(x - np.sign(x) * .0335 + .0022, gy - .0024) < .0016); put(q, "white"); L[q] += .5
            put(face & (np.abs(ex) < 1.12) & (ey >= hi - .06) & (ey < hi + (.42 if fem else .30) + .15 * ex), "lash"); L[face & (np.abs(ex) < .95) & (ey < lo_ + .02) & (ey > lo_ - .28)] -= .13
            L[face & (np.abs(ex) < 1.1) & (np.abs(ey - hi - (.95 if fem else .75)) < .14)] -= .14
        bx_ = (ax - .0355) / (.0185 if fem else .0200); by_ = y - (.1335 if fem else .1300) - .0035 * (1 - bx_ ** 2) + .0012 * bx_ - kind["tilt"] * .018 * bx_ * .5; put(face & (np.abs(bx_) < 1) & (np.abs(by_) < (.0021 if fem else .0036) * (1 - .55 * np.clip(bx_, 0, 1) ** 2)), "brow")
        L[face & (np.hypot((ax - .0052) / 1.5, y - .0735) < .0021)] -= .30; L[face & (np.abs(ax - .0135) < px * .7) & (np.abs(y - .0765) < .004)] -= .10
        lipy = .0432 + (.0062 * np.clip(ax / .018, 0, 1) ** 2 + .0012 * np.sign(x) * np.clip(ax / .018, 0, 1) if who.get("glare") else 10 * x ** 2 * (1 if fem else .4))
        if not p.get("mouth"): put(face & (ax < (.0155 if fem else .0205)) & (np.abs(y - lipy) < px * .62), "dark")
        L[face & (np.abs(ax - .021) < .0022) & (np.abs(y - .044) < .003)] -= .10; L[face & (ax < .006) & (np.abs(y - .030) < .0022)] -= .08
        L[face & (np.abs(ax - .0125 - .55 * np.maximum(0, .074 - y)) < px * .6) & (y < .070) & (y > .052)] -= .06 + .06 * bool(who.get("old"))
        if fem: q = face & (np.hypot((ax - .046) / 1.4, y - .078) < .0125); L[q] += .03
        else: q = face & (y < .052) & (y > -.02) & (ax < .062) & ~is_("lip") & (not who.get("glare")); L[q] -= (.045 + .09 * (ns(x * 420, y * 420) > .12))[q]      # 면도한 자국
        if who.get("glasses"):
            b_ = np.maximum(np.stack([np.abs(ax - .0345) - .0135, np.abs(y - .1055) - .0060], -1), 0); e = np.hypot(b_[..., 0], b_[..., 1]) - .0085; put(face & (np.abs(e) < px * .75), "frame"); put(face & (ax < .013) & (np.abs(y - .109) < px * .7), "frame"); L[face & (e < 0) & (np.abs(x + y * .6 - .105 * .6 - .034 * np.sign(x)) < .003)] += .16
    if who.get("print"): who["print"](SimpleNamespace(**{q: v for q, v in locals().items()}))      # 행인의 무늬(passers.py)
    if is_("lens").any(): k = is_("lens"); L[k] += .35 - 12 * np.clip(.1058 - y, 0, .02)[k]; L[k & (np.abs(ax - .034 - .5 * (y - .1058)) < .0028)] += .2
    k = sk & (tag == ""); L[k] += .0
    return L


def F_young(who): return not who.get("old") and who["colors"]["hair"].lower() not in ("c8c4bc", "d8d4cc")


def shot(job):
    """people.clip 과 같은 일을 더 촘촘한 칸으로. 다 그린 뒤 처음 크기로 돌려놓는다"""
    S_ = 3 if job[0].startswith(("nagi", "chef", "suit_eat")) else SCALE      # 주인공은 한 번 더 촘촘히
    keep = people.W, people.H, people.FOOT, people.PPM, people.body
    name, who, pose, n, fps, dirs, *wide = job; base = int((wide[0] if wide else keep[0]) * S_)
    people.W, people.H, people.FOOT, people.PPM = base, int(keep[1] * S_), int(keep[2] * S_), keep[3] * S_; people.body = body
    try: name, row = people.shot(name, who, pose, n, fps, dirs, (int(keep[0] * S_) - base) // 2)
    finally: people.W, people.H, people.FOOT, people.PPM, people.body = keep
    return name, row + [S_]


def reach():
    """천을 걷는 내 손 네 장(cloth.py 의 hand 를 대신한다). 오른손을 손등 쪽에서 본 모습이고, 나기는 반소매라 아래팔이 다 보인다. 닿을수록 손가락이 굽는다."""
    from PIL import Image
    from cloth import SIZES
    kept = people.W, people.H, people.FOOT, people.PPM; W, H, ppm = 144, 300, 512; people.W, people.H, people.FOOT, people.PPM = W, H, 0, ppm
    A = np.zeros((H, W * 4, 4), np.uint8); B = np.zeros((H, W * 4, 3), np.uint8); X, Y, Z = V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)
    dp = lambda a: a.ctypes.data_as(ctypes.POINTER(ctypes.c_double))
    try:
        for i in range(4):
            t = i / 3; c = Clay(); wr = V(0, .368, 0)
            c.part(); c.rod(V(.020, -.05, -.03), V(.012, .12, -.004), .054, .046, "skin"); c.rod(V(-.014, .0, .004), V(-.004, .21, .004), .034, .018, "skin", .06); c.rod(V(.036, .02, -.002), V(.018, .20, .002), .030, .020, "skin", .03)      # 아래팔의 두 근육
            c.rod(V(.012, .12, -.004), wr, .044, .0265, "skin", .02, flat=(Z, .86)); c.rod(V(.019, .343, .012), V(.019, .348, .012), .009, .009, "skin", .012)      # 손목뼈
            for a_, b_ in ((V(-.010, .20, .031), V(-.004, .33, .021)), (V(.010, .17, .036), V(.007, .31, .023))): c.rod(a_ + V(0, 0, -.003), b_ - V(0, 0, .001), .0030, .0026, "skin", .018)      # 힘줄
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
                    if m < 2: c.rod(e + up * .0012, e + up * .0016, rr * .80, rr * .80, "skin", .008)
                    else: n_ = unit(up); c.part(); c.rod(e - u * .0065 + n_ * rr * .42, e + u * .0035 + n_ * rr * .34, rr * .60, rr * .56, "nail", flat=(n_, .7)); c.part()
                    q = e; a += .13 + .30 * t
            a = wr + V(-.016, .014, -.002); b = a + V(-.026 - .005 * t, .032, .004); e = b + V(-.013 - .004 * t, .030, .002); g = e + V(-.002 + .004 * t, .024, -.003); c.part()
            c.rod(wr + V(-.006, .012, -.004), b, .0185, .0130, "skin"); c.rod(b, e, .0125, .0110, "skin", .008); c.rod(e, g, .0110, .0086, "skin", .006); c.rod(wr + V(-.014, .03, -.006), roots[0] + V(0, -.022, -.008), .010, .012, "skin", .03)
            c.part(); c.rod(g + V(-.001, -.006, .0055), g + V(0, .002, .0050), .0064, .0058, "nail", flat=(Z, .7))
            f = people.Figure(0.); P = np.array(c.p, float); Q = np.array(c.prof, float); z = np.zeros((H, W)); n = np.zeros((H, W, 3)); mm = np.zeros((H, W), np.int32); sh = np.zeros((H, W)); sun = people.SUN.copy()
            lib().shoot(dp(P), len(P), dp(Q), ctypes.c_double(0.), W, H, 0, ctypes.c_double(ppm), dp(sun), dp(z), dp(n), mm.ctypes.data_as(ctypes.POINTER(ctypes.c_int32)), dp(sh)); f.z, f.n, f.f = z, n, sh * .8 + .06; x_, y_ = np.meshgrid(np.arange(W) / ppm, np.arange(H) / ppm)
            f.f += .07 * (people.noise(x_ * 60 + 3, y_ * 26 + 5) - .5) + .05 * (people.noise(x_ * 260, y_ * 200) - .5); f.soft = (z > -8, .72)      # 살결
            mm = np.where(mm >= 0, np.array([int(q[3]) for q in c.p])[np.maximum(mm, 0)], -1)
            for q, name in enumerate(c.mats): f.m[mm == q] = f.mat(name)
            A[:, i * W:i * W + W], B[:, i * W:i * W + W] = f.finish({"skin": "c98d69", "nail": "e0b498"}, .45)
    finally: people.W, people.H, people.FOOT, people.PPM = kept
    Image.fromarray(A).save(people.ART / "hand.png"); Image.fromarray(B).save(people.ART / "hand.norm.png"); SIZES["hand"] = ppm
