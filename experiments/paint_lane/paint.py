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
            a = rng.uniform(0, 2*np.pi); c = n/2+rng.normal(0, n*.13, 2); L = n*rng.uniform(.13, .23); W = L*rng.uniform(.24, .40)
            t = np.linspace(0, 1, 24); w = W*np.sin(np.pi*t**.75)**.8; ax = np.array([np.cos(a), np.sin(a)]); nx = np.array([-ax[1], ax[0]])
            mid = c + ax*((t-.4)*2*L)[:, None] + nx*(L*.22*rng.normal()*(t**2))[:, None]
            P = np.concatenate([mid+nx*w[:, None], (mid-nx*w[:, None])[::-1]])
            m = np.zeros((n, n), np.uint8); cv2.fillPoly(m, [np.round(P*16).astype(int)], 255, cv2.LINE_AA, 4); m = (m/255.)[..., None]
            v = rng.uniform(.25, .95); T = T*(1-m) + np.array([v, v, v, 1])*m
            continue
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
PX = 14; AZ = 80; W = AZ*2*PX; H = 100*PX
def cloud(S, D, cx, cy, wid, hei, seed, tone=0.):
    """뭉게구름 하나. 뒤에서 앞으로, 큰 뭉치부터 한 겹씩 칠함: 해 쪽 테두리는 또렷하고 밝게, 반대쪽은 뒤 색에 녹아듦"""
    r = np.random.default_rng(seed); M = 60
    x0, x1 = max(0, int(cx-wid*.8-M)), min(W, int(cx+wid*.8+M)); y0, y1 = max(0, int(cy-hei*1.35)), min(H, int(cy+hei*.22))
    Y, X = np.mgrid[y0:y1, x0:x1].astype(np.float32); h, w = X.shape
    big = [noise(h, w, 150, seed+k, 3)-.5 for k in (0, 1)]; sm = [noise(h, w, 38, seed+k, 3)-.5 for k in (2, 3)]
    C = S[y0:y1, x0:x1].copy(); A = np.zeros((h, w), np.float32); sun = np.array([.62, -.78])
    # 실루엣: 봉우리 몇 개
    peaks = [(0.02, 1.0, .30)]+[(r.uniform(-.55, .55), r.uniform(.30, .72), r.uniform(.16, .28)) for _ in range(5)]
    top = lambda u: max(h_*np.exp(-((u-p)/s)**2) for p, h_, s in peaks)
    puffs = []
    for lay, (n, a, b) in enumerate(((16, .17, .25), (34, .10, .17), (46, .055, .10), (40, .028, .055))):
        for _ in range(n):
            u = r.uniform(-.66, .66); t = top(u)*(1-.75*(abs(u)/.72)**4); R = hei*r.uniform(a, b)*(.65+.5*t); v = t*(1-r.random()**(1.1+.7*lay)*.95)
            puffs.append((lay*.13-v+r.uniform(-.1, .1), cx+u*wid, cy-v*hei*.93+R*.35, R, v))
    puffs.sort()
    for _, px, py, R, v in puffs:
        k = min(1, R/70); dx, dy = (X-px+big[0]*R*.75+sm[0]*R*.42)/R, (Y-py+big[1]*R*.75+sm[1]*R*.42)/R; d = np.sqrt(dx*dx+dy*dy*1.15); m = d < 1.05
        if not m.any(): continue
        l = dx*sun[0]+dy*sun[1]                       # -1 그늘 쪽 ~ 1 해 쪽
        a = np.clip((1-d)*R/2.0, 0, 1)*np.clip((l+.52)/.75, 0, 1)**1.2
        g = np.clip(.42+.40*l*d+.30*np.clip(d-.72, 0, 1)/.28*np.clip(l+.2, 0, 1)+.26*(v-.45)-tone, 0, 1.2)
        K = [0, .22, .42, .62, .80, 1.0]; T = np.array([(141, 163, 196), (163, 181, 210), (192, 204, 225), (221, 226, 236), (245, 243, 240), (255, 252, 244)])/255
        c = np.stack([np.interp(g, K, T[:, q_]) for q_ in range(3)], -1); C[m] = (C*(1-a[..., None])+c*a[..., None])[m]; A[m] = np.maximum(A, a)[m]
    f = np.clip((cy-Y+big[0]*hei*.12)/(hei*.30), 0, 1)[..., None]; f = f*f*(3-2*f); hz = np.array([190, 212, 229])/255
    C = C*(.45+.55*f)+hz*(.55-.55*f); P = S[y0:y1, x0:x1]; g = np.clip((cy+hei*.05-Y)/(hei*.2), 0, 1)[..., None]
    P[:] = P*(1-g)+np.where(A[..., None] > .01, C, P)*g; D[y0:y1, x0:x1] = np.maximum(D[y0:y1, x0:x1], A*g[..., 0])

def wisp(S, az, el, L, n, seed):
    """높은 하늘에 넓은 붓으로 슥 그은 엷은 구름"""
    r = np.random.default_rng(seed)
    for _ in range(n):
        m, br = BR[r.integers(len(BR))]; l, w = int(L*PX*r.uniform(.4, 1.1)), int(L*PX*r.uniform(.03, .085)); mm = cv2.resize(m*(.35+.65*br), (l, w)); mm = cv2.GaussianBlur(mm, (0, 0), 4)*r.uniform(.10, .30)
        x, y = int((az+AZ+r.normal(0, L*.3))*PX), int((90-el+r.normal(0, L*.055))*PX); y -= int((x-(az+AZ)*PX)*.08)
        if x < 0 or y < 0 or x+l >= W or y+w >= H: continue
        S[y:y+w, x:x+l] = S[y:y+w, x:x+l]*(1-mm[..., None])+np.array([.93, .96, .985])*mm[..., None]

def sky():
    el = (90-np.arange(H)/PX)[:, None]*np.ones((1, W))
    E = [-10, 0, 7, 18, 34, 55, 90]; C = np.array([(203, 222, 229), (198, 220, 230), (173, 207, 228), (129, 178, 215), (88, 146, 199), (62, 118, 180), (47, 97, 160)])/255
    t = el+(noise(H, W, 420, 3, 3)-.5)*8
    S = np.stack([np.interp(t, E, C[:, j]) for j in range(3)], -1).astype(np.float32); D = np.zeros((H, W), np.float32)
    X = lambda a: (a+AZ)*PX; Y = lambda e: (90-e)*PX; O = S.copy(); dab(O, S, 1500, 260, np.full((H, W), -.12), .34, None, .004, None); S = cv2.GaussianBlur(O, (0, 0), 1.2)
    wisp(S, 30, 52, 26, 16, 1); wisp(S, 2, 62, 22, 12, 2); wisp(S, 52, 40, 18, 10, 3); wisp(S, -30, 48, 24, 12, 4)
    for a, e, w, h, s, tn in ((-62, 3, 46, 22, 26, .10), (-32, 3, 40, 15, 21, .08), (44, 3, 52, 15, 24, .12), (4, 2, 34, 12, 25, .12), (64, 5, 34, 27, 22, .02), (21, 5, 40, 36, 23, .0), (38, 2, 30, 10, 27, .02)):
        cloud(S, D, X(a), Y(e), w*PX, h*PX, s, tn)
    g = cv2.GaussianBlur(S.mean(-1), (0, 0), 9); ang = np.arctan2(cv2.Sobel(g, cv2.CV_32F, 0, 1), cv2.Sobel(g, cv2.CV_32F, 1, 0))+np.pi/2
    B = cv2.GaussianBlur(S, (0, 0), 3); O = S.copy(); inner = cv2.erode(D, np.ones((15, 15)))
    dab(O, B, 9000, 74, ang, .46, inner, .003); solid = cv2.erode(D, np.ones((31, 31))); soft = cv2.GaussianBlur((D > .5).astype(np.float32), (0, 0), 1.5)[..., None]; O = O*soft+S*(1-soft); dab(O, S, 9000, 26, ang, .45, np.clip(inner-.8*solid, 0, 1), .003)
    O = O*.72+S*.28
    cv2.imwrite(f"{OUT}/sky.png", (np.clip(O[..., ::-1], 0, 1)*255).astype(np.uint8))

if __name__ == "__main__":
    stroke_map(); leaf_atlas(); brush_atlas(); sky()
