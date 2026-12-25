"""작은 스쿠터. 뒷골목(N221)과 담길(N104) 거리 사진에서 읽은 짜임이며 특정 차종이 아니다. 길이 방향이 로컬 x 이고 +x 가 앞이다."""
import math
import numpy as np
from PIL import Image, ImageDraw
from props_lib import font
from street_bike import tread, turned
from street_lib import oval, paint, prop, supersample

V3 = lambda *a: np.array(a, float)
X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)


def soft(rows, k):
    """단면 표를 부드럽게 이어 사이마다 k 개로 나눈다. 값이 표 밖으로 튀지 않게 기울기를 누른다."""
    P = np.array(rows, float); t = np.concatenate([[0], np.cumsum(np.maximum(np.abs(np.diff(P[:, 0])), .012))]); d = np.diff(P, axis=0) / np.diff(t)[:, None]
    M = np.zeros_like(P); M[0], M[-1] = d[0], d[-1]; a, b = d[:-1], d[1:]; same = a * b > 0; M[1:-1] = np.where(same, 2 * a * b / np.where(same, a + b, 1), 0); out = []
    for i in range(len(P) - 1):
        h = t[i + 1] - t[i]
        for s in np.arange(k) / k: out.append((2 * s ** 3 - 3 * s * s + 1) * P[i] + (s ** 3 - 2 * s * s + s) * h * M[i] + (3 * s * s - 2 * s ** 3) * P[i + 1] + (s ** 3 - s * s) * h * M[i + 1])
    return out + [P[-1]]


def panels(seed):
    """옆판의 도장. 그림의 가로는 단면 둘레(왼쪽 옆이 0, 위가 1/4, 오른쪽 옆이 1/2), 세로는 앞에서 뒤까지다."""
    im = paint('#cfcec6', seed, 512, streak=.05, dirt=.10, edge=0, fade=.03); a = np.asarray(im, float).copy(); w = 512
    def groove(d): d.line([(w * .045, w * .08), (w * .045, w * .93)], fill=255, width=2); d.line([(w * .455, w * .08), (w * .455, w * .93)], fill=255, width=2); d.line([(w * .80, w * .30), (w * 1.0, w * .30)], fill=255, width=2); d.line([(0, w * .30), (w * .045, w * .30)], fill=255, width=2); d.line([(w * .455, w * .30), (w * .70, w * .30)], fill=255, width=2)
    m = Image.new('L', (w, w)); groove(ImageDraw.Draw(m)); m = np.asarray(m, float)[..., None] / 255; low = np.clip(1 - np.abs(np.linspace(0, 1, w) - .75) / .16, 0, 1)[None, :, None] * .28
    a = a * (1 - low) + np.array([112, 102, 86]) * low; return Image.fromarray((a * (1 - .82 * m)).clip(0, 255).astype(np.uint8))


def dial():
    def go(d, k):
        s = 128 * k; d.rectangle([0, 0, s, s], fill='#15181a'); d.ellipse([s * .06, s * .06, s * .94, s * .94], outline='#8f9492', width=2 * k)
        for i in range(13): a = math.radians(210 - i * 20); c, q = math.cos(a), math.sin(a); L = .30 if i % 2 else .27; d.line([(s * (.5 + L * c), s * (.5 - L * q)), (s * (.5 + .37 * c), s * (.5 - .37 * q))], fill='#d6d8d2', width=2 * k)
        d.line([(s * .5, s * .5), (s * .29, s * .66)], fill='#c23a28', width=3 * k); d.ellipse([s * .45, s * .45, s * .55, s * .55], fill='#2c3032'); d.rectangle([s * .38, s * .68, s * .62, s * .76], fill='#c9cbc2')
    return supersample((128, 128), go, 3)


def cast_wheel(p, far, cx, R):
    n = 20 if far else 48; p.ring('tire', (cx, 0, R), R - .045, .045, n=n, m=8 if far else 14)
    if far:
        with p.at(cx, 0, R, pitch=90): p.lathe('steel', [(.135, -.034), (.130, -.018), (.070, -.012), (.045, -.040), (.045, .040), (.070, .012), (.130, .018), (.135, .034)], n=14)
        return
    for s in (-1, 1): turned(p, 'alloy', cx, 0, R, [(.139, .010), (.140, .032), (.136, .036), (.130, .033), (.121, .016), (.116, .002)], n, s, cap0=False, cap1=False); turned(p, 'alloy', cx, 0, R, [(.050, .010), (.050, .036), (.043, .042), (.020, .044), (.018, .058), (.010, .060)], 26, s, cap0=False)
    for i in range(5):
        a = i * 2 * math.pi / 5 + .3; u, w = V3(math.cos(a), 0, math.sin(a)), V3(-math.sin(a), 0, math.cos(a)); c = V3(cx, 0, R); p.loft('alloy', [oval(c + u * r, w, Y, g, d, 12, 3.2) for r, g, d in ((.040, .026, .026), (.060, .019, .022), (.095, .015, .019), (.122, .022, .024))], caps=False)
    turned(p, 'dark', cx, .036, R, [(.052, 0), (.066, .002), (.064, .010), (.050, .012)], 28, 1)


@prop('scooter', '작은 스쿠터. 길이 1.68 m. 특정 차종이 아니다. 색을 주면 차체에 곱한다')
def _(p, far):
    p.mat('body_paint', '#ffffff', .26, tex=paint('#cfcec6', 101, 256, streak=.06, dirt=.12, edge=.0, fade=.03)); p.mat('shell_paint', '#ffffff', .26, tex=panels(102)); p.mat('trim', '#2a2c2d', .72); p.mat('dark', '#3c3f40', .55, .4); p.mat('seat', '#232120', .55); p.mat('piping', '#45423d', .6); p.mat('tire', '#ffffff', .92, tex=tread(103))
    p.mat('chrome', '#a5a8a8', .25, .75); p.mat('steel', '#55585a', .5, .5); p.mat('alloy', '#8d9091', .42, .6); p.mat('red', '#9c2219', .18); p.mat('amber', '#c06f1c', .18); p.mat('lens', '#d5d8d3', .10); p.mat('mirror', '#7d8a90', .06, .9)
    n = 16 if far else 34; k = 1 if far else 3; g = 6 if far else 10; R = .215
    def side(mat, rows, e=2.6): p.loft(mat, [oval((x, 0, (a + b) / 2), Y, Z, w, (b - a) / 2, n, e) for x, a, b, w in soft(rows, k)])
    for cx in (-.565, .600): cast_wheel(p, far, cx, R)
    # 뒤 차체: 안장 밑에서 불룩했다가 뒤로 치켜 올라간다. 밑단은 검은 덮개다.
    side('shell_paint', [(-.900, .610, .655, .030), (-.885, .568, .690, .070), (-.80, .490, .725, .115), (-.62, .412, .735, .150), (-.42, .335, .725, .162), (-.24, .285, .700, .155), (-.13, .268, .640, .140), (-.09, .272, .560, .120)])
    side('trim', [(-.700, .395, .470, .100), (-.60, .345, .450, .138), (-.42, .290, .400, .156), (-.24, .245, .350, .150), (-.11, .238, .320, .134), (-.085, .245, .310, .115)], 3.)
    side('seat', [(-.805, .738, .762, .045), (-.790, .718, .792, .095), (-.70, .706, .812, .130), (-.58, .702, .808, .143), (-.46, .700, .782, .142), (-.36, .696, .776, .132), (-.22, .688, .768, .105), (-.12, .682, .750, .075), (-.092, .692, .732, .040)], 2.7)
    if not far:
        E = soft([(-.790, .748, .094), (-.70, .752, .1305), (-.58, .750, .1435), (-.46, .739, .1425), (-.36, .735, .1325), (-.22, .728, .1055), (-.12, .716, .0755)], 3)
        for s in (-1, 1): p.path('piping', [(x, s * w, z - .006) for x, z, w in E], .0035, n=6, bend=.001, steps=2)
        p.path('trim', [(-.475, -.142, .732), (-.475, -.135, .768), (-.475, -.080, .787), (-.475, .080, .787), (-.475, .135, .768), (-.475, .142, .732)], .0065, n=8, bend=.03)
        with p.at(-.70, .118, .700, pitch=-90): p.lathe('chrome', [(.013, 0), (.013, .010), (.009, .012)], n=16); p.box('dark', -.001, .001, -.007, .007, .012, .0126)   # 안장 자물쇠
    # 발판
    s2 = 1 if far else 3; p.rbox('trim', -.16, .33, -.150, .150, .245, .285, r=.018, seg=s2); p.rbox('body_paint', -.16, .345, -.160, .160, .212, .252, r=.016, seg=s2)
    if not far:
        for i in range(17): x = -.115 + i * .0235; p.rbox('trim', x, x + .012, -.128, .128, .283, .2895, r=.002, seg=1, skip=('-z',))
        for s in (-1, 1): p.path('chrome', [(-.145, s * .161, .236), (.10, s * .1625, .236), (.325, s * .160, .240)], .0045, n=7, bend=.02)
    # 앞 방패: 바깥은 차체색, 안쪽은 검은 판에 주머니와 열쇠 구멍
    sheet = soft([(.215, .325, .050, .125), (.26, .335, .055, .155), (.40, .385, .050, .185), (.60, .400, .050, .195), (.76, .375, .050, .165), (.86, .345, .048, .110), (.905, .328, .038, .070)], k)
    p.loft('body_paint', [oval((x, 0, z), X, Y, d, w, n, 2.8) for z, x, d, w in sheet]); p.loft('trim', [oval((x - .024, 0, z), X, Y, d * .9, w * .90, n, 2.8) for z, x, d, w in sheet if .25 < z < .87])
    if not far:
        p.loft('trim', [oval((x, 0, z), X, Y, d, w, 24, 3.6) for z, x, d, w in soft([(.455, .325, .030, .105), (.47, .318, .046, .118), (.56, .322, .050, .124), (.635, .330, .052, .128), (.648, .331, .050, .126)], 2)], caps=True); p.loft('dark', [oval((x, 0, z), X, Y, d, w, 24, 3.6) for z, x, d, w in ((.6485, .331, .042, .118), (.6490, .331, .002, .004))])
        with p.at(.318, -.070, .775, pitch=90, yaw=-90): p.lathe('dark', [(.019, -.01), (.019, .010), (.016, .013)], n=20); p.lathe('chrome', [(.012, .0125), (.011, .016), (.002, .0162)], n=18)
        p.path('chrome', [(.335, .010, .790), (.296, .010, .785), (.288, .010, .765), (.300, .010, .748)], .005, n=8, bend=.012)
        for s in (-1, 1):   # 방패 가장자리의 고무 띠
            p.path('trim', [(x + .004, s * (w + .0005), z) for z, x, d, w in sheet[3::2]], .0055, n=7, bend=.001, steps=2)
    # 앞코와 경적 구멍, 앞 흙받이
    p.loft('body_paint', [oval((x, 0, z), X, Y, d, w, n, 2.3) for z, x, d, w in soft([(.41, .420, .024, .042), (.46, .428, .058, .085), (.60, .425, .072, .098), (.74, .398, .066, .085), (.84, .368, .042, .050)], k)])
    if not far:
        for i in range(5): z = .545 + i * .017; y = .046 - .004 * abs(i - 2); p.path('trim', [(.4865, -y, z), (.4965, 0, z), (.4865, y, z)], .0042, n=6, bend=.03)
        with p.at(.4895, 0, .690, pitch=90, yaw=90): p.lathe('chrome', [(.020, -.012), (.020, .001), (.017, .004), (.001, .0055)], n=24)
    p.fender('body_paint', (.600, 0, R), .240, .064, 14, 166, n=10 if far else 34, drop=.045)
    if not far:
        for s in (-1, 1): p.ring('body_paint', (.600, s * .064, R), .1955, .0035, n=30, m=6, a0=14, a1=166)
    for s in (-1, 1):
        p.path('dark', [(.445, s * .040, .50), (.500, s * .078, .40), (.560, s * .080, .285)], .023, n=g + 2, bend=.05); p.path('chrome', [(.545, s * .080, .310), (.600, s * .080, R)], .0145, n=g)
        # 앞 깜빡이: 앞코 옆에 비스듬히 붙은 물방울 모양
        c = V3(.436, s * .122, .665); u = V3(.55, s * .82, .12); u /= np.linalg.norm(u); a = np.cross(Z, u); a /= np.linalg.norm(a); b = np.cross(u, a)
        p.loft('trim', [oval(c + u * h, a, b, w1, w2, n // 2, 2.2) for h, w1, w2 in ((-.030, .040, .026), (.004, .044, .030), (.008, .041, .027))]); p.loft('amber', [oval(c + u * h, a, b, w1, w2, n // 2, 2.2) for h, w1, w2 in ((.006, .040, .026), (.016, .036, .023), (.024, .022, .014), (.027, .004, .003))])
    # 손잡이 덮개, 전조등, 계기
    lean = (.25, 0, .97); p.loft('body_paint', [oval((x, 0, z), Y, lean, w, h, n, 2.5) for x, z, w, h in soft([(.215, .950, .060, .020), (.228, .950, .098, .036), (.262, .953, .138, .058), (.310, .955, .142, .068), (.352, .950, .120, .067), (.388, .942, .082, .055)], k)])
    p.loft('chrome', [oval((x, 0, .940), Y, lean, w, h, n, 2.2) for x, w, h in ((.372, .078, .056), (.392, .077, .055), (.394, .070, .049))]); p.loft('lens', [oval((x, 0, .940), Y, lean, w, h, n, 2.2) for x, w, h in soft([(.386, .071, .050), (.397, .066, .046), (.406, .045, .031), (.411, .006, .004)], 1 if far else 2)])
    with p.at(.243, 0, .992, pitch=0, roll=0):
        p.loft('trim', [oval((q, 0, h), X, Y, a, b, n, 2.8) for h, q, a, b in ((-.020, .006, .040, .092), (.006, 0, .036, .086), (.016, -.004, .030, .078))])
    if not far:
        p.mat('dial', '#ffffff', .15, tex=dial()); c = V3(.239, 0, 1.0095); P = [c + V3(.026 * math.cos(t), .034 * math.sin(t), 0) for t in np.linspace(0, 2 * math.pi, 29)]; p.add('dial', [c] + P, sum(([0, i + 1, i + 2] for i in range(28)), []), [(.5, .5)] + [(.5 - .48 * math.sin(t), .5 - .48 * math.cos(t)) for t in np.linspace(0, 2 * math.pi, 29)])
        for y in (-.056, .056): p.lathe_at('amber' if y > 0 else 'red', .239, y, 1.007, [(.007, 0), (.006, .004), (.001, .005)], 12)
    for s in (-1, 1):
        p.path('steel', [(.29, s * .10, .955), (.265, s * .20, .965), (.225, s * .335, .955)], .011, n=g, bend=.05); a, b = V3(.243, s * .245, .961), V3(.218, s * .355, .954); d = (b - a) / np.linalg.norm(b - a); p.path('trim', [a, b], .0170, n=n // 2)
        if not far:
            for t in np.linspace(.10, .90, 9): q = a + (b - a) * t; p.seg('trim', q - d * .0028, q + d * .0028, .0186, n=18)
            p.seg('trim', b - d * .004, b + d * .006, .0215, n=18); p.rbox('trim', .236, .282, min(s * .188, s * .236), max(s * .188, s * .236), .944, .982, r=.009, seg=3); p.rbox('amber' if s > 0 else 'red', .230, .238, s * .212 - .008, s * .212 + .008, .962, .974, r=.003, seg=1); p.box('chrome', .230, .2365, s * .212 - .009, s * .212 + .009, .949, .957)
            A = [V3(.288, s * .212, .957), V3(.308, s * .240, .950), V3(.304, s * .290, .943), V3(.292, s * .345, .940)]; p.loft('chrome', [oval(q, (1, 0, 0), Z, w, .0036, 10, 2.4) for q, w in zip(A, (.007, .009, .008, .007))]); p.path('trim', [(.285, s * .205, .952), (.330, s * .15, .925), (.352, s * .085, .905)], .0042, n=7, bend=.04)
        else: p.path('chrome', [(.275, s * .19, .955), (.315, s * .22, .945), (.290, s * .335, .930)], .006, n=6, bend=.02)
        # 뒤거울: 모서리 둥근 네모에 가까운 타원
        p.path('dark', [(.265, s * .185, .965), (.275, s * .215, 1.06), (.262, s * .262, 1.135)], .0048, n=g, bend=.04); c = V3(.262, s * .276, 1.180)
        p.loft('trim', [oval(c + V3(h, 0, 0), Y, Z, w, q, n, 2.6) for h, w, q in soft([(.026, .010, .008), (.022, .036, .026), (.010, .060, .044), (-.004, .066, .049), (-.009, .064, .047)], 1 if far else 2)]); p.loft('mirror', [oval(c + V3(h, 0, 0), Y, Z, w, q, n, 2.6) for h, w, q in ((-.0088, .060, .0435), (-.0104, .058, .0420))])
        p.path('trim', [(-.800, s * .095, .625), (-.845, s * .150, .628)], .007, n=6); c = V3(-.850, s * .160, .630); p.loft('trim', [oval(c + V3(h, 0, 0), Y, Z, w, q, n // 2, 2.6) for h, w, q in ((.030, .008, .006), (.016, .024, .019), (0, .028, .022))]); p.loft('amber', [oval(c + V3(h, 0, 0), Y, Z, w, q, n // 2, 2.6) for h, w, q in ((0, .026, .0205), (-.012, .024, .019), (-.020, .014, .011), (-.022, .002, .002))])
    # 구동부: 왼쪽의 길쭉한 덮개와 골, 볼트, 시동 발판
    p.loft('dark', [oval((x, .104, z), Y, Z, w, h, n // 2, 3) for x, z, w, h in soft([(-.705, .222, .026, .050), (-.68, .222, .042, .084), (-.58, .220, .048, .100), (-.46, .232, .046, .082), (-.34, .246, .048, .086), (-.24, .254, .046, .084), (-.20, .255, .030, .058)], 1 if far else 3)])
    p.rbox('trim', -.37, -.17, -.09, .07, .19, .33, r=.03, seg=1 if far else 3)
    if not far:
        for i in range(6): x = -.40 + i * .030; p.rbox('dark', x, x + .010, .146, .1545, .205, .290, r=.003, seg=1)
        turned(p, 'alloy', -.565, .148, R, [(.052, 0), (.050, .005), (.022, .007), (.018, .012), (.001, .013)], 30, 1)
        for x, z in ((-.655, .275), (-.655, .165), (-.50, .295), (-.50, .160), (-.255, .315), (-.255, .195)): turned(p, 'chrome', x, .137, z, [(.0075, 0), (.0075, .016), (.004, .018)], 6, 1)
        p.path('steel', [(-.285, .150, .250), (-.285, .172, .250), (-.420, .178, .300), (-.500, .180, .318)], .0085, n=9, bend=.02); p.seg('trim', (-.500, .170, .318), (-.500, .225, .322), .013, n=12)
        for y in (.115, -.105):   # 뒤 완충기
            a, b = V3(-.625, y, .245), V3(-.560, y, .470); T = np.linspace(0, 7 * 2 * math.pi, 85); e = (b - a) / np.linalg.norm(b - a); f = np.cross(e, Y); p.seg('chrome', a, b, .010, n=10); p.path('steel', [a + (b - a) * (.14 + .80 * i / 84) + .021 * (math.cos(t) * f + math.sin(t) * V3(*Y)) for i, t in enumerate(T)], .0045, n=5, bend=.001, steps=2)
    # 소음기와 바람막이 판
    p.path('steel', [(-.22, -.05, .21), (-.27, -.12, .15), (-.42, -.135, .16)], .014, n=8, bend=.05)
    p.loft('steel', [oval((x, -.138, z), Y, Z, w, h, n // 2, 2.2) for x, z, w, h in soft([(-.40, .165, .018, .020), (-.44, .175, .043, .050), (-.52, .190, .049, .057), (-.74, .235, .049, .057), (-.785, .244, .038, .044)], 1 if far else 2)]); p.seg('trim', (-.78, -.138, .248), (-.835, -.138, .262), .012, n=12)
    if not far:
        L = [V3(-.47 - .27 * t, -.192, .178 + .055 * t) for t in np.linspace(0, 1, 7)]; p.loft('chrome', [oval(q, Y, Z, .0045, h, 14, 3) for q, h in zip(L, (.018, .034, .038, .038, .038, .034, .020))])
        for t in (.28, .42, .56, .70): q = V3(-.47 - .27 * t, -.1968, .178 + .055 * t); p.bar('trim', q + V3(.010, 0, .012), q + V3(-.010, 0, -.012), .0012, .009)
    # 짐받이, 뒷등, 번호판, 받침대
    q = .0085; top = .805; p.path('chrome' if not far else 'steel', [(-.70, -.085, .725), (-.785, -.088, .790), (-.83, -.088, top), (-1.00, -.080, top), (-1.00, .080, top), (-.83, .088, top), (-.785, .088, .790), (-.70, .085, .725)], q, n=g, bend=.04)
    for x in (-.83, -.885, -.94): p.seg('chrome' if not far else 'steel', (x, -.085, top), (x, .085, top), .0062, n=g)
    p.loft('trim', [oval((x, 0, .642), Y, Z, w, h, n, 3.2) for x, w, h in ((-.850, .075, .040), (-.898, .076, .040), (-.905, .070, .035))]); p.loft('red', [oval((x, 0, .642), Y, Z, w, h, n, 3.2) for x, w, h in soft([(-.902, .069, .034), (-.918, .064, .030), (-.928, .040, .018), (-.930, .004, .002)], 1 if far else 2)])
    p.fender('trim', (-.565, 0, R), .262, .058, 92, 172, n=6 if far else 22, drop=.022); p.bar('trim', (-.80, 0, .54), (-.885, 0, .36), .10, .010)
    def number(d, k): d.rectangle([0, 0, 200 * k, 100 * k], fill='#dcdcd2'); d.text((62 * k, 8 * k), '朝霧市', font=font(24 * k), fill='#2c4666'); d.text((14 * k, 48 * k), 'あ', font=font(26 * k), fill='#2c4666'); d.text((52 * k, 38 * k), '27-14', font=font(50 * k), fill='#2c4666')
    p.mat('plate', '#ffffff', .4, tex=supersample((200, 100), number, 2)); V = [(-.876, .100, .382), (-.876, -.100, .382), (-.836, -.100, .474), (-.836, .100, .474)]
    p.add('plate', V, [0, 2, 1, 0, 3, 2], [(0, 1), (1, 1), (1, 0), (0, 0)]); p.add('trim', [(x + .002, y, z) for x, y, z in V], [0, 1, 2, 0, 2, 3], [(0, 0)] * 4)
    if not far:
        for y in (-.055, .055): p.seg('chrome', (-.8395, y, .464), (-.8450, y, .4665), .006, n=8)
    for s in (-1, 1): p.path('steel', [(-.36, s * .055, .19), (-.42, s * .095, .012), (-.47, s * .100, .010)], .010, n=g, bend=.03)
    p.seg('steel', (-.39, -.075, .105), (-.39, .075, .105), .008, n=g)
