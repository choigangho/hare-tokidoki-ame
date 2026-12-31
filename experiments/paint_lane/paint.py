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
PX = 14; AZ = 80; W = AZ*2*PX; H = 100*PX
def cloud(S, D, cx, cy, wid, hei, seed, tone=0.):
    """칼로 친 듯 모난 뭉게구름: 여러모꼴 뭉치를 뒤에서 앞으로 겹치고, 면마다 평평한 빛을 줌. 바람 쪽으로 비스듬히 누움"""
    r = np.random.default_rng(seed); x0, x1 = max(0, int(cx-wid)), min(W, int(cx+wid)); y0, y1 = max(0, int(cy-hei*1.4)), min(H, int(cy+hei*.2))
    Y, X = np.mgrid[y0:y1, x0:x1].astype(np.float32); C = S[y0:y1, x0:x1].copy(); A = np.zeros(X.shape, np.float32); sun = np.array([.66, -.75])
    X = X+(noise(*X.shape, 26, seed, 2)-.5)*7; Y = Y+(noise(*X.shape, 26, seed+1, 2)-.5)*7
    peaks = [(.04, 1.0, .24)]+[(r.uniform(-.6, .6), r.uniform(.25, .66), r.uniform(.14, .26)) for _ in range(5)]
    top = lambda u: max(h_*np.exp(-abs((u-p)/s)**1.5) for p, h_, s in peaks); puffs = []
    for lay, (n, a, b) in enumerate(((18, .15, .25), (40, .085, .15), (44, .045, .08))):
        for _ in range(n):
            u = r.uniform(-.68, .68) if lay == 0 or r.random() < .45 else r.normal(.02, .20); t = top(u); R = hei*r.uniform(a, b)*(.6+.5*t); v = t*(1-r.random()**(1.1+.6*lay)*.95); puffs.append((lay*.16-v+r.uniform(-.1, .1), cx+(u+.16*v)*wid, cy-v*hei*.95+R*.3, R, v))
    puffs.sort(); K = [0, .2, .4, .56, .74, 1.0]; T = np.array([(116, 146, 164), (143, 168, 180), (178, 194, 197), (214, 218, 209), (243, 236, 215), (255, 250, 232)])/255
    for _, px, py, R, v in puffs:
        m = int(r.integers(7, 11)); th = np.sort((np.arange(m)+r.uniform(-.3, .3, m))*2*np.pi/m)+r.uniform(0, 6); rad = r.uniform(.84, 1.0, m)
        dx, dy = (X-px)/R, (Y-py)/R*1.15; dx = dx-dy*-.18; F = np.stack([(dx*np.cos(t)+dy*np.sin(t))/q_ for t, q_ in zip(th, rad)]); d = F.max(0); w_ = d < 1.02
        if not w_.any(): continue
        f = F.argmax(0); ln = np.stack([np.cos(th), np.sin(th)], 1)@sun; core = d < r.uniform(.34, .55)      # 가운데 평평한 면 하나와 둘레의 깎인 면들
        sm = (dx*sun[0]+dy*sun[1])*1.15; l = np.where(core, .10+.5*sm, .45*ln[f]+.62*sm); g = np.clip(.47+.34*l+.24*(v-.45)-tone+.05*(dx*sun[0]+dy*sun[1]), 0, 1)
        side = np.clip((dx*sun[0]+dy*sun[1]+.62)/.55, 0, 1); a = np.clip((1-d)*R/1.3, 0, 1)*side
        c = np.stack([np.interp(g, K, T[:, q_]) for q_ in range(3)], -1); C[w_] = (C*(1-a[..., None])+c*a[..., None])[w_]; A[w_] = np.maximum(A, a)[w_]
    f = np.clip((cy-Y)/(hei*.30), 0, 1)[..., None]; C = C*(.35+.65*f)+np.array([203, 214, 205])/255*(.65-.65*f); g = np.clip((cy+hei*.05-Y)/(hei*.2), 0, 1)[..., None]
    P = S[y0:y1, x0:x1]; P[:] = P*(1-g)+np.where(A[..., None] > .01, C, P)*g; D[y0:y1, x0:x1] = np.maximum(D[y0:y1, x0:x1], A*g[..., 0])

def slash(S, x, y, L, w, ang, col, a):
    """끝이 뾰족한 빠른 획 하나"""
    c, s = np.cos(ang), np.sin(ang); t = np.linspace(-1, 1, 24); h = w*(1-np.abs(t)**1.6)*np.where(t < 0, 1, .8); mid = np.stack([x+t*L*c, y+t*L*s], 1); n = np.array([-s, c]); P = np.concatenate([mid+n*h[:, None], (mid-n*h[:, None]*.4)[::-1]])
    x0, y0 = np.floor(P.min(0)).astype(int)-2; x1, y1 = np.ceil(P.max(0)).astype(int)+3; x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, W), min(y1, H)
    if x1-x0 < 2 or y1-y0 < 2: return
    m = np.zeros((y1-y0, x1-x0), np.uint8); cv2.fillPoly(m, [np.round((P-[x0, y0])*16).astype(int)], 255, cv2.LINE_AA, 4); m = (m/255.*a)[..., None]; S[y0:y1, x0:x1] = S[y0:y1, x0:x1]*(1-m)+np.asarray(col)*m

def sky():
    el = (90-np.arange(H)/PX)[:, None]*np.ones((1, W)); E = [-10, 0, 7, 18, 34, 55, 90]; C = np.array([(226, 222, 200), (220, 221, 203), (186, 208, 203), (126, 172, 183), (74, 132, 158), (45, 100, 134), (34, 80, 114)])/255
    S = np.stack([np.interp(el, E, C[:, j]) for j in range(3)], -1).astype(np.float32); D = np.zeros((H, W), np.float32); X = lambda a: (a+AZ)*PX; Y = lambda e: (90-e)*PX
    for _ in range(420):                                  # 하늘: 한 방향으로 길게 그은 획
        x, y = rng.uniform(0, W), rng.uniform(0, H*.92); c = S[int(y), int(x)]*(1+rng.normal(0, .035)); slash(S, x, y, rng.uniform(150, 520), rng.uniform(8, 34), -.30+rng.normal(0, .05), c, .55)
    for a, e, n, L in ((34, 50, 9, 200), (4, 58, 7, 180), (58, 40, 7, 170), (-30, 46, 8, 190)):
        for _ in range(n): slash(S, X(a)+rng.normal(0, 110), Y(e)+rng.normal(0, 34), L*rng.uniform(.4, 1.1), rng.uniform(3, 13), -.30+rng.normal(0, .04), (.93, .93, .86), rng.uniform(.25, .65))
    for a, e, w, h, s, tn in ((-62, 3, 46, 22, 26, .10), (-32, 3, 40, 15, 21, .08), (46, 3, 52, 15, 24, .10), (4, 2, 34, 12, 25, .10), (66, 5, 34, 27, 22, .02), (21, 4, 42, 37, 23, .0), (38, 2, 30, 10, 27, .02)):
        cloud(S, D, X(a), Y(e), w*PX, h*PX, s, tn)
    ref = S.copy(); inn = cv2.erode(D, np.ones((9, 9))); n = 0
    for _ in range(40000):                                 # 구름 면 안의 넓은 획 몇 개. 구름 밖으로 나가지 않음
        x, y = int(rng.uniform(40, W-40)), int(rng.uniform(40, H-40)); L, an = rng.uniform(18, 60), -.62+rng.normal(0, .12)
        if any(inn[int(np.clip(y+q_*L*np.sin(an), 0, H-1)), int(np.clip(x+q_*L*np.cos(an), 0, W-1))] < .97 for q_ in (-1, -.5, 0, .5, 1)): continue
        n += 1; slash(S, x, y, L, rng.uniform(3, 9), an, np.clip(ref[y, x]*(1+rng.normal(0, .02)), 0, 1), .7)
        if n > 420: break
    cv2.imwrite(f"{OUT}/sky.png", (np.clip(S[..., ::-1], 0, 1)*255).astype(np.uint8))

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
    stroke_map(256); leaf_atlas(); streak_map(); sky()
