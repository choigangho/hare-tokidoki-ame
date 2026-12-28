"""문에 거는 천(노렌)과 그것을 걷는 내 손. 코앞까지 오는 그림이라 다른 것보다 잘게 찍는다(천 1 m 에 192점, 손 256점)."""
import numpy as np
from PIL import Image
import people
from brush import ART, SIZES, Canvas
from people import V

FINE = 6
D = 1 / FINE        # 가장 작은 한 점


def hung(name, w, h, parts, base, face, seam, thread, seed):
    """봉에 꿰는 고리, 폭의 양옆과 밑단을 접어 박은 자리, 맨 윗변의 튼 자리를 묶은 실, 빛바랜 접힌 금까지. face(c) 가 글자와 무늬를 찍는다."""
    c = Canvas(w, h, base, seed, scale=FINE); d = c.d
    for i in range(w * FINE):                                    # 올마다 조금씩 다른 물빛
        k = d.choice([-1, 0, 0, 0, 0, 0, 0, 1])
        if k: y = d.uniform(0, h * .7); c.shift(i * D, y, D, d.uniform(h * .1, h * .5), k)
    for j in range(h * FINE):
        if d.random() < .12: x = d.uniform(0, w); c.shift(x, j * D, d.uniform(1, 5), D, d.choice([-1, 1]))
    c.fade(0, 1.2, w, h * .28, 1, .55, 0)                        # 볕을 많이 받은 위쪽은 바래고
    c.fade(0, h * .74, w, h * .26, -1, 0, .75)                   # 손이 닿는 밑은 때가 탄다
    face(c)
    p = w / parts
    for y in (h * .36, h * .68):                                 # 개켜 두었던 금
        c.fade(0, y, w, D, 1, .6, .6); c.shift(0, y + D, w, D, -1)
    for n in range(parts):
        x = n * p
        for a, s in ((x, 1), (x + p - .9, -1)):                  # 옆단: 접힌 두께와 홈질
            c.shift(a, 1, .9, h, -1); c.shift(a if s > 0 else a + .9 - D, 1, D, h, 2)
            for j in range(int(h / .55)): c.rect(a + (.62 if s > 0 else .2), 1.4 + j * .55, D, D * 2, thread)
        c.shift(x, h - 1.3, p, 1.3, -1); c.shift(x, h - 1.3, p, D, -1); c.shift(x, h - D, p, D, 2)
        for j in range(int(p / .55)): c.rect(x + .2 + j * .55, h - 1.05, D * 2, D, thread)
        # 봉에 꿰는 고리. 사이로 봉이 보인다
        k = max(3, round(p / 2.6)); g = p / k
        for i in range(k):
            c.rect(x + i * g + g * .74, 0, g * .26, 1.05, None); c.shift(x + i * g, 0, g * .74, D * 2, 1); c.shift(x + i * g, .85, g * .74, D * 2, -2)
        for _ in range(3): c.rect(x + d.uniform(0, p), h - D * d.choice([1, 1, 2]), D, D * 2, None)       # 밑단에서 풀린 올
        if n:
            c.rect(x - D, 1.7, D * 2, h, None)                   # 튼 자리와, 더 찢어지지 않게 묶은 실
            for j in range(3): c.rect(x - .5, 1.15 + j * D * 1.6, 1., D, thread)
            c.rect(x - D / 2, 1.2, D, .8, seam)
    c.save(name, .8)


def hand():
    """오른손을 손등 쪽에서 본 그림 네 장. 위로 뻗은 손이 천에 닿으며 손가락이 굽고 손목이 바깥으로 젖혀진다."""
    kept = people.W, people.H, people.FOOT, people.PPM
    W, H, ppm = 72, 150, 256
    people.W, people.H, people.FOOT, people.PPM = W, H, 0, ppm
    A = np.zeros((H, W * 4, 4), np.uint8); B = np.zeros((H, W * 4, 3), np.uint8)
    try:
        for i in range(4):
            t = i / 3; f = people.Figure(0.); wrist = V(0, .372, 0); top = V(.010 * t, .462, .004 * t)
            # 소매: 도톰한 겉옷과 접힌 소맷부리
            f.limb(V(.020, -.03, -.03), V(.004, .285, 0), .060, .043, "sleeve", .60, 4)
            for k, r in ((-.012, .046), (.0, .047), (.012, .045)): f.limb(V(-.002, .272 + k, .002), V(.006, .274 + k, .002), r - .002, r - .002, "cuff", .25, 7 + int(k * 99))
            f.limb(V(.003, .29, 0), wrist, .031, .027, "skin")
            f.limb(V(-.012, .30, .010), V(-.010, .365, .012), .017, .015, "skin", push=.002)
            # 손등: 손목에서 네 마디로 퍼지는 뼈
            roots = []
            for j, (x, y) in enumerate(((-.031, .090), (-.0105, .096), (.0105, .092), (.030, .082))):
                k = wrist + (top - wrist) * (y / .09) + V(x * (1 + .04 * t), 0, .006 - abs(j - 1.4) * .003)
                f.limb(wrist + V(x * .52, .008, 0), k, .020, .0160, "skin"); roots.append(k)
            f.limb(wrist + V(.0, .03, -.002), top + V(0, -.034, -.010), .029, .036, "skin", .10, 5)
            for j, k in enumerate(roots): f.limb(k + V(0, -.004, .003), k + V(0, .003, .003), .0145, .0140, "skin", push=.002)       # 마디 뼈
            # 손가락: 세 마디씩. 닿을수록 천 뒤로 굽는다
            for j, (k, long, r) in enumerate(zip(roots, (.071, .080, .075, .058), (.0136, .0140, .0134, .0118))):
                out = (-.09, -.02, .06, .15)[j] * (1 + .5 * t); a = .12 + .42 * t + j * .05; q = k
                for m, part in enumerate((.46, .30, .24)):
                    u = V(np.sin(out) * np.cos(a), np.cos(out) * np.cos(a), -np.sin(a)); e = q + u * long * part
                    f.limb(q, e, r * (1 - .06 * m), r * (.94 - .07 * m), "skin")
                    if m < 2: f.limb(e - u * .003, e + u * .002, r * .98, r * .98, "skin", push=.001)
                    else: f.limb(e - u * .006 + V(0, 0, r * .55), e + u * .002 + V(0, 0, r * .45), r * .62, r * .60, "nail", push=.003)
                    q = e; a += .20 + .34 * t
            # 엄지는 몸 쪽으로 벌어진다
            a = V(-.020, .388, .004); b = a + V(-.030 - .006 * t, .030, .012); e = b + V(-.014 - .006 * t, .032, .004); g = e + V(-.002 + .004 * t, .026, -.004)
            f.limb(a, b, .020, .0155, "skin"); f.limb(b, e, .0148, .0128, "skin"); f.limb(e, g, .0126, .0100, "skin"); f.limb(g - V(0, .008, -.006), g + V(0, .001, .005), .0078, .0072, "nail", push=.003)
            rgb, norm = f.finish({"skin": "bd8a6c", "nail": "cfa58c", "sleeve": "3d4650", "cuff": "59606a"})
            A[:, i * W:i * W + W] = rgb; B[:, i * W:i * W + W] = norm
    finally: people.W, people.H, people.FOOT, people.PPM = kept
    Image.fromarray(A).save(ART / "hand.png"); Image.fromarray(B).save(ART / "hand.norm.png"); SIZES["hand"] = ppm
