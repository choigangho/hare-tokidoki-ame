"""붓자국 그림: 되풀이되는 붓질 무늬, 잎 붓자국, 하늘과 구름. 모두 여기서 그림(가져온 그림 없음)."""
import os
import numpy as np, cv2
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "made"); os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(11)

def noise(h, w, cell, seed, oct=4):
    r = np.random.default_rng(seed); o = np.zeros((h, w), np.float32); a = 1; s = 0
    for k in range(oct):
        c = max(cell/2**k, 2); g = r.random((int(h/c)+3, int(w/c)+3)).astype(np.float32)
        o += a*cv2.resize(g, None, fx=c, fy=c, interpolation=cv2.INTER_CUBIC)[:h, :w]; s += a; a *= .5
    return o/s

def brushes(n, size=96):
    """끝이 갈라진 납작붓 자국의 가림막 n 장"""
    out = []
    y, x = np.mgrid[-1:1:size*1j, -1:1:size*1j]
    for i in range(n):
        br = cv2.resize(rng.random((size//3, 3)).astype(np.float32), (size, size), interpolation=cv2.INTER_LINEAR)
        L = .80 + .18*(br-.5)*2; bend = .15*rng.normal()*(x**2-.4); e = np.abs(y+bend)/(.72+.1*np.sin(x*3+rng.uniform(0, 6)))
        m = np.clip((L-np.abs(x))*9, 0, 1)*np.clip((1-e)*7, 0, 1)
        out.append((m.astype(np.float32), br.astype(np.float32)))
    return out
BR = brushes(24)

def stroke_map(n=1024):
    """R 붓질마다 다른 값, G 둘째 값, B 붓털 결, A 붓질 가장자리. 가로로 누운 붓질, 이어 붙음"""
    I = np.zeros((n, n, 4), np.float32); I[..., :2] = .5; I[..., 2] = .5
    for L, k in ((190, 420), (120, 1100), (70, 1500)):
        for _ in range(k):
            m, b = BR[rng.integers(len(BR))]; l = L*rng.uniform(.7, 1.4); w = l*rng.uniform(.26, .42); a = rng.normal(0, 16)
            s = int(l)+4; M = cv2.getRotationMatrix2D((48, 48), a, 1); M[0] *= l/96; M[1] *= l/96
            sq = np.array([[1, 0, 0], [0, w/l, 48*(1-w/l)]]); F = np.vstack([M, [0, 0, 1]]) @ np.vstack([sq, [0, 0, 1]])
            mm = cv2.warpAffine(m, F[:2], (s, s)); bb = cv2.warpAffine(b, F[:2], (s, s))
            ys = (np.arange(s)+rng.integers(n)) % n; xs = (np.arange(s)+rng.integers(n)) % n; ix = np.ix_(ys, xs)
            v = np.stack([np.full((s, s), rng.random()), np.full((s, s), rng.random()), bb, np.clip(cv2.GaussianBlur(mm, (0, 0), 2.2)*1.6-.2, 0, 1)], -1)
            I[ix] = I[ix]*(1-mm[..., None]) + v*mm[..., None]
    cv2.imwrite(f"{OUT}/stroke.png", (np.clip(I[..., [2, 1, 0, 3]], 0, 1)*255).astype(np.uint8))

def leaf_atlas(n=512):
    """잎 붓자국 넷: 끝이 뾰족한 짧은 붓질 몇 개씩. RGB 밝기 차이, A 모양"""
    I = np.zeros((n*2, n*2, 4), np.float32)
    for q in range(4):
        T = np.zeros((n, n, 4), np.float32); T[..., :3] = .5
        for i in range([9, 13, 11, 16][q]):
            a = rng.uniform(0, 2*np.pi); c = n/2+rng.normal(0, n*.13, 2); L = n*rng.uniform(.18, .30); W = L*rng.uniform(.13, .22)
            t = np.linspace(0, 1, 24); w = W*np.minimum(t/.30, (1-t)/.70)**.9; ax = np.array([np.cos(a), np.sin(a)]); nx = np.array([-ax[1], ax[0]])
            mid = c + ax*((t-.4)*2*L)[:, None] + nx*(L*.22*rng.normal()*(t**2))[:, None]
            P = np.concatenate([mid+nx*w[:, None], (mid-nx*w[:, None])[::-1]])
            m = np.zeros((n, n), np.uint8); cv2.fillPoly(m, [np.round(P*16).astype(int)], 255, cv2.LINE_AA, 4); m = (m/255.)[..., None]
            v = rng.uniform(.25, .95); T = T*(1-m) + np.array([v, v, v, 1])*m
            h = np.zeros((n, n), np.uint8); H = np.concatenate([mid, (mid-nx*w[:, None])[::-1]]); cv2.fillPoly(h, [np.round(H*16).astype(int)], 255, cv2.LINE_AA, 4)
            h = (h/255.)[..., None]*.8; T[..., :3] = T[..., :3]*(1-h) + (v*.72)*h
        I[(q//2)*n:(q//2+1)*n, (q % 2)*n:(q % 2+1)*n] = T
    cv2.imwrite(f"{OUT}/leaf.png", (np.clip(I, 0, 1)*255).astype(np.uint8))

def brush_atlas(n=256):
    """3D 표면에 얹을 붓자국 16가지. 밝기 = 붓털 결, A = 모양(양끝이 갈라짐)"""
    I = np.zeros((n*4, n*4, 4), np.uint8)
    for q in range(16):
        y, x = np.mgrid[-1:1:n*1j, -1:1:n*1j]; hair = np.interp(np.arange(n), np.linspace(0, n, 22), rng.random(22)); fine = np.interp(np.arange(n), np.linspace(0, n, 70), rng.random(70)); h = (.6*hair+.4*fine)[:, None]
        bend = rng.normal(0, .10)*(x*x-.3); hh = cv2.remap(np.repeat(h, n, 1).astype(np.float32), ((x+1)*n/2).astype(np.float32), ((y+bend+1)*n/2).astype(np.float32), cv2.INTER_LINEAR)
        e0, e1 = rng.uniform(.06, .16), rng.uniform(.18, .55); lim = np.where(x < 0, .95-e0*hh, .97-e1*hh**1.4); w = .80*(1-.18*np.clip(x, 0, 1))+.05*np.sin(x*4+q)
        A = np.clip((lim-np.abs(x))*22, 0, 1)*np.clip((w-np.abs(y+bend))*14, 0, 1); dry = np.clip((x-.05), 0, 1)*rng.uniform(.0, .8); A = A*np.clip((hh+.55-dry)*5, 0, 1)
        T = np.dstack([hh*255]*3+[A*255]); I[q//4*n:(q//4+1)*n, q % 4*n:(q % 4+1)*n] = T
    cv2.imwrite(f"{OUT}/brush.png", I)

def dab(img, src, k, L, ang, asp=.42, keep=None, jit=.012, mask=None):
    """src 의 색을 붓질 하나에 하나씩 찍어 img 에 얹음"""
    h, w = src.shape[:2]
    xs, ys = rng.integers(0, w, k), rng.integers(0, h, k)
    for x, y in zip(xs, ys):
        if keep is not None and keep[y, x] < rng.random()*.8+.1: continue
        m, _ = BR[rng.integers(len(BR))]; l = L*rng.uniform(.6, 1.4); s = int(l)+3
        a = np.degrees(ang[y, x])+rng.normal(0, 14); M = cv2.getRotationMatrix2D((48, 48), -a, 1); M[0] *= l/96; M[1] *= l/96
        F = np.vstack([M, [0, 0, 1]]) @ np.array([[1, 0, 0], [0, asp, 48*(1-asp)], [0, 0, 1.]])
        mm = cv2.warpAffine(m, F[:2], (s, s)); x0, y0 = x-s//2, y-s//2
        a0, b0, a1, b1 = max(x0, 0), max(y0, 0), min(x0+s, w), min(y0+s, h)
        if a1 <= a0 or b1 <= b0: continue
        mm = mm[b0-y0:b1-y0, a0-x0:a1-x0, None]
        img[b0:b1, a0:a1] = img[b0:b1, a0:a1]*(1-mm) + (src[y, x]+rng.normal(0, jit))*mm

# 하늘: 방위 -80~80도, 높이 -10~90도
PX = 26; AZ = 80; W = AZ*2*PX; H = 100*PX
K = [0, .22, .42, .60, .78, 1.0]; TONE = np.array([(150, 166, 203), (172, 186, 218), (196, 206, 230), (222, 226, 238), (246, 244, 240), (255, 254, 249)])/255
def cloud(S, cx, cy, wid, hei, seed, tone=0.):
    """뭉게구름: 덩이들을 높낮이 그림으로 겹친 뒤 빛을 계산하고, 물감 몇 단계로 끊어 칠함. 해 쪽 가장자리는 또렷하고 아래는 풀어짐"""
    r = np.random.default_rng(seed); x0, x1 = max(0, int(cx-wid)), min(W, int(cx+wid)); y0, y1 = max(0, int(cy-hei*1.35)), min(H, int(cy+hei*.12)); Y, X = np.mgrid[y0:y1, x0:x1].astype(np.float32); h, w = X.shape
    u = hei/300.; q = lambda c, s, a: (noise(h, w, c*u, s, 3)-.5)*a*u
    Xn, Yn = X+q(70, seed, 40)+q(16, seed+2, 13), Y+q(70, seed+1, 40)+q(16, seed+3, 13)
    peaks = [(.04, 1.0, .22)]+[(r.uniform(-.62, .62), r.uniform(.22, .62), r.uniform(.12, .22)) for _ in range(6)]; top = lambda v: max(a*np.exp(-abs((v-p)/s)**1.7) for p, a, s in peaks); Z = np.full((h, w), -1e3, np.float32); base = np.zeros((h, w), np.float32)
    for n, a, b, on in ((26, .15, .25, 0), (90, .07, .13, 1), (200, .028, .06, 1)):
        for _ in range(n):
            v = r.uniform(-.70, .70) if r.random() < .6 else r.normal(.03, .2); t = top(v); R = hei*r.uniform(a, b)*(.55+.55*t); k = t*(1-(r.random()**(1.0 if not on else 1.7))); px, py = cx+v*wid, cy-k*hei*.94+R*.45
            dd = ((Xn-px)**2+(Yn-py)**2)/R**2; m = dd < 1; z = R*np.sqrt(np.clip(1-dd, 0, 1))+hei*.30*(1-abs(v))-hei*.10*k+(0 if not on else hei*.05); up = m & (z > Z); Z[up] = z[up]
    M = Z > -500; Zf = np.where(M, Z, 0); A = np.clip(cv2.GaussianBlur(M.astype(np.float32), (0, 0), 1.0)*2-.5, 0, 1)
    def lit(sig): z = cv2.GaussianBlur(Zf, (0, 0), sig*u)/np.maximum(cv2.GaussianBlur(M.astype(np.float32), (0, 0), sig*u), .05); gy, gx = np.gradient(z); nn = np.sqrt(gx**2+gy**2+1); return (-gx*.62+gy*.62+.48)/nn
    v = np.clip((cy-Y)/hei, 0, 1); g = .40+.44*lit(5)+.24*lit(16)+.16*(v-.5)-tone; g += (noise(h, w, 60*u, seed+5, 3)-.5)*.22; n2 = noise(h, w, 90*u, seed+6, 2)
    lev = np.floor(g*7)/7+.07; soft = np.clip((n2-.42)*7, 0, 1); g = lev*(1-soft)+g*soft                # 어떤 경계는 딱 끊고, 어떤 경계는 풀어 줌
    C = np.stack([np.interp(g, K, TONE[:, c]) for c in range(3)], -1).astype(np.float32); C = cv2.GaussianBlur(C, (0, 0), 1.1)
    ang = np.arctan2(*[cv2.GaussianBlur(f, (0, 0), 6*u) for f in np.gradient(cv2.GaussianBlur(Zf, (0, 0), 4*u))])+np.pi/2; ref = C.copy(); dab(C, ref, int(w*h/(34*u)**2*2.2), 46*u, ang, .34, A, .006); C = C*.7+ref*.3
    fade = np.clip((cy+hei*.02-Y)/(hei*.30), 0, 1); fade = np.clip(fade+(noise(h, w, 80*u, seed+9, 3)-.5)*.9*(fade < 1), 0, 1)**1.0; a = (A*fade)[..., None]; P = S[y0:y1, x0:x1]; P[:] = P*(1-a)+C*a

def sky():
    el = (90-np.arange(H)/PX)[:, None]*np.ones((1, W)); E = [-10, 0, 6, 15, 30, 52, 90]; C = np.array([(214, 226, 226), (208, 224, 228), (190, 215, 228), (152, 192, 220), (104, 158, 204), (70, 126, 182), (52, 102, 160)])/255
    S = np.stack([np.interp(el, E, C[:, j]) for j in range(3)], -1).astype(np.float32); X = lambda a: (a+AZ)*PX; Y = lambda e: (90-e)*PX
    S *= (1+(cv2.resize(noise(H//8, W//8, 60, 3, 3), (W, H))-.5)*.05)[..., None]
    for a, e, w, h, s, tn in ((-62, 2, 46, 24, 26, .06), (-32, 2, 40, 17, 21, .06), (46, 2, 50, 19, 24, .08), (4, 1, 34, 15, 25, .08), (68, 3, 34, 30, 22, .02), (24, 2, 40, 40, 23, .10), (40, 1, 30, 11, 27, .03), (-6, 40, 13, 5, 31, .0), (50, 47, 15, 6, 33, .0), (9, 60, 12, 5, 35, .02)): cloud(S, X(a), Y(e), w*PX, h*PX, s, tn)
    cv2.imwrite(f"{OUT}/sky.png", (np.clip(S[..., ::-1], 0, 1)*255).astype(np.uint8))

def broad_map(n=1024):
    """넓은 붓질: 길고 폭이 넓은 획을 드문드문. R 획마다 다른 값, G 둘째 값, B 드문 마른 붓자국. 한쪽 옆은 또렷하고 다른 쪽은 풀림"""
    I = np.full((n, n, 3), .5, np.float32); I[..., 2] = 0
    def put(l, h, dry=False):
        H2, W2 = int(h*2)+3, int(min(l*2, n-2)); t = np.linspace(-1, 1, W2)[None]; y = np.linspace(-1, 1, H2)[:, None]+.12*rng.normal()*t; hair = np.interp(np.arange(H2), np.linspace(0, H2, max(4, int(h/7))), rng.random(max(4, int(h/7))))[:, None]
        sA, sB = (rng.uniform(1.5, 4), rng.uniform(.25, .6)*h) if rng.random() < .5 else (rng.uniform(.25, .6)*h, rng.uniform(1.5, 4)); m = np.clip((1-y)*h/sA, 0, 1)*np.clip((1+y)*h/sB, 0, 1); en = np.clip((1-hair*.35-np.abs(t))*l/rng.uniform(25, 90), 0, 1); m = (m*en).astype(np.float32); m = m*m*(3-2*m)
        ix = np.ix_((np.arange(H2)+rng.integers(n)) % n, (np.arange(W2)+rng.integers(n)) % n); m = m[..., None]
        if dry: I[ix][..., 2:3]; T = I[ix]; T[..., 2:3] = np.maximum(T[..., 2:3], m*np.clip((hair[..., None]-.35)*4, 0, 1)*rng.uniform(.4, 1)); I[ix] = T
        else: T = I[ix]; v = np.array([rng.random(), rng.random()]); T[..., :2] = T[..., :2]*(1-m*.85)+v*m*.85; I[ix] = T
    for l, h, k in ((480, 105, 90), (420, 62, 110), (300, 34, 60)):
        for _ in range(k): put(l*rng.uniform(.6, 1.05), h*rng.uniform(.7, 1.3))
    for _ in range(26): put(rng.uniform(40, 200), rng.uniform(4, 13), True)
    cv2.imwrite(f"{OUT}/broad.png", (np.clip(I[..., ::-1], 0, 1)*255).astype(np.uint8))

def streak_map(n=1024):
    """면 안의 붓질: 가로로 길고 끝이 뾰족한 획. R 획마다 다른 값, G 둘째 값, B 붓털"""
    I = np.full((n, n, 3), .5, np.float32); yy, xx = np.mgrid[0:n, 0:n]
    for L, w, k in ((420, 30, 330), (300, 15, 620), (190, 7, 700)):
        for _ in range(k):
            l, h = L*rng.uniform(.6, 1.3), w*rng.uniform(.6, 1.4); H2, W2 = int(h*2)+3, int(min(l*2, n-2)); t = np.linspace(-1, 1, W2)[None]; y = np.arange(H2)[:, None]-H2/2; e = h*(1-np.abs(t)**2.2)*np.where(t < 0, 1, 1-.35*t)
            hair = np.interp(np.arange(H2), np.linspace(0, H2, 9), rng.random(9))[:, None]; m = np.clip(e-np.abs(y), 0, 1)*np.clip((hair+.75-np.clip(t, 0, 1))*4, 0, 1); ys, xs = (np.arange(H2)+rng.integers(n)) % n, (np.arange(W2)+rng.integers(n)) % n; ix = np.ix_(ys, xs)
            I[ix] = I[ix]*(1-m[..., None])+np.stack([np.full(m.shape, rng.random()), np.full(m.shape, rng.random()), np.repeat(hair, W2, 1)], -1)*m[..., None]
    cv2.imwrite(f"{OUT}/streak.png", (np.clip(I[..., ::-1], 0, 1)*255).astype(np.uint8))

if __name__ == "__main__":
    import sys
    for f in sys.argv[1:] or ("stroke", "leaf", "broad", "sky"): {"stroke": lambda: stroke_map(256), "leaf": leaf_atlas, "broad": broad_map, "sky": sky}[f]()
