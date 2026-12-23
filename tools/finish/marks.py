"""벽과 바닥에 덧붙이는 자국 그림을 만든다. 채널마다 다른 자국의 짙기를 담아 그림 한 장으로 끝낸다.

r: 흘러내린 자국 네 가지 두 벌(녹물, 물때)과 번진 얼룩, 덧바른 자국(시멘트 둘, 아스팔트 둘)
g: 금 간 자국 네 가지(가로세로 512칸)
b: 떨어진 잎, 벗겨진 칠, 이끼 점, 종이를 뗀 자국
a: 옆으로 이어지는 띠 네 줄(갓돌 밑 물때, 벽 밑 흙, 이끼 줄, 고인 먼지)"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, gaussian_filter1d

GEN = Path(__file__).resolve().parents[2]/'game/assets/textures/gen'
SIZE = 1024
rng = np.random.default_rng(612)


def cloud(h, w, slope, low=1., high=1e9, stretch=1.):
    """이음매 없는 잡음. stretch 가 1보다 크면 세로로 길어진다."""
    y, x = np.meshgrid(np.fft.fftfreq(h, 1/h), np.fft.fftfreq(w, 1/w), indexing='ij')
    # 가로가 긴 띠에서도 알갱이가 둥글게 나오도록 두 방향의 눈금을 맞춘다.
    f = np.hypot(y*stretch*w/h, x)*(256/w)
    band = np.where((f >= low) & (f <= high), np.maximum(f, .5)**-slope, 0)
    a = np.fft.ifft2(np.fft.fft2(rng.standard_normal((h, w)))*band).real
    return (a-a.mean())/a.std()


def step(a, b, x):
    t = np.clip((x-a)/(b-a), 0, 1)
    return t*t*(3-2*t)


def frame(n, m=.08):
    """칸 끝에서 0이 되는 테두리"""
    t = np.linspace(0, 1, n)
    e = step(0, m, t)*step(0, m, 1-t)
    return e[:, None]*e[None]


def run(n=256, lines=9, spread=.3, soft=1.2):
    """한 점이나 턱에서 시작해 줄마다 다른 길이로 흘러내린 자국"""
    y = np.linspace(0, 1, n)
    a = np.zeros((n, n))
    for _ in range(lines):
        x0 = n*(.5+rng.normal(0, spread*.5))
        long = rng.uniform(.3, .95)
        wide = rng.uniform(1.2, 6.5)
        drift = gaussian_filter1d(rng.standard_normal(n), 30)
        drift = np.cumsum(drift)*.9
        x = np.arange(n)
        d = np.abs(x[None]-(x0+drift-drift[0])[:, None])
        body = np.exp(-(d/(wide*(1-.45*y[:, None])))**2)
        a = np.maximum(a, body*(1-step(long*.35, long, y))[:, None]*rng.uniform(.45, 1))
    top = np.exp(-(y/.05)**2)[:, None]*np.exp(-((np.arange(n)/n-.5)/(spread*.8))**2)[None]
    a = np.maximum(a, .85*top)
    a = gaussian_filter(a, soft)*(1+.22*cloud(n, n, .6, 4))
    return np.clip(a, 0, 1)*frame(n, .03)


def stain(n=256, size=.34, rough=.12, hard=.05):
    """둘레가 들쭉날쭉한 번짐"""
    y, x = np.mgrid[0:n, 0:n]/n-.5
    d = np.hypot(x, y*rng.uniform(.8, 1.3))+rough*cloud(n, n, 1.3, 1.5)*.5
    return step(size+hard, size-hard, d)*(.75+.18*cloud(n, n, .8, 3)).clip(.2, 1)*frame(n)


def patch(n=256, tar=False):
    """흙손으로 네모나게 덧바른 시멘트. 가장자리가 고르지 않고 흙손 결이 남는다. tar 는 자갈이 보이는 아스팔트 땜질."""
    y, x = np.mgrid[0:n, 0:n]/n-.5
    wob = (.012 if tar else .022)*cloud(n, n, 1.4, 1.5)
    if tar:
        d = np.maximum(np.abs(x)-.40, np.abs(y)-.42)+wob
        rim = 1+.35*np.exp(-((d+.012)/.012)**2)
        return (step(.012, -.008, d)*(.72+.13*cloud(n, n, .25, 12)+.05*cloud(n, n, 1.3, 2))*rim).clip(0, 1)*frame(n, .02)
    d = np.maximum(np.abs(x)-rng.uniform(.27, .39), np.abs(y)-rng.uniform(.25, .38))+wob
    sweep = gaussian_filter(rng.standard_normal((n, n)), (1.4, 22))
    sweep /= sweep.std()
    return step(.012, -.012, d)*(.80+.08*sweep+.06*cloud(n, n, .7, 6)).clip(.3, 1)*frame(n, .04)


def crack(n=512, branches=3):
    a = np.zeros((n, n))

    def walk(p, angle, long, wide, deep):
        kids = []
        head = angle
        for i in range(int(long)):
            angle += rng.normal(0, .30)+(head-angle)*.09
            p = p+np.array([np.sin(angle), np.cos(angle)])
            if not (6 < p[0] < n-6 and 6 < p[1] < n-6):
                break
            w = wide*(1-i/long)**.7+.35
            r = int(w+2)
            yy, xx = np.mgrid[int(p[0])-r:int(p[0])+r+1, int(p[1])-r:int(p[1])+r+1]
            cell = np.exp(-(((yy-p[0])**2+(xx-p[1])**2)/(w*w*.8)))
            view = a[int(p[0])-r:int(p[0])+r+1, int(p[1])-r:int(p[1])+r+1]
            np.maximum(view, cell, out=view)
            if deep and rng.random() < branches/long:
                kids.append((p.copy(), angle+rng.choice([-1, 1])*rng.uniform(.5, 1.1), long*rng.uniform(.2, .5), wide*.6))
        for k in kids:
            walk(*k, deep-1)
    start = np.array([.03*n, rng.uniform(.35, .65)*n])
    walk(start, np.pi/2+rng.normal(0, .35), n*1.0, 1.7, 2)
    halo = gaussian_filter(a, 9)*1.6
    return np.clip(a+halo*.3, 0, 1)*frame(n, .015)


def leaves(n=256, count=26):
    a = np.zeros((n, n))
    yy, xx = np.mgrid[0:n, 0:n]
    for _ in range(count):
        c = np.clip(rng.normal(.5, .17, 2), .1, .9)*n
        t = rng.uniform(0, np.pi)
        u = (xx-c[0])*np.cos(t)+(yy-c[1])*np.sin(t)
        v = -(xx-c[0])*np.sin(t)+(yy-c[1])*np.cos(t)
        long = rng.uniform(7, 13)
        inside = 1-(np.abs(v)/(long*.42*np.sqrt(np.clip(1-(u/long)**2, 1e-4, 1))))
        body = step(0, .12, inside)*(np.abs(u) < long)
        vein = 1-.35*np.exp(-(v/.9)**2)
        a = np.where(body > .5, body*vein*rng.uniform(.55, 1), a)
    return gaussian_filter(a, .5)*frame(n)


def peel(n=256):
    """들떠 떨어진 칠. 군데군데 섬처럼 남는다."""
    y, x = np.mgrid[0:n, 0:n]/n-.5
    field = cloud(n, n, 1.5, 2)+1.7*(1-np.hypot(x, y)/.34)
    # 가운데는 밑바탕이 다 드러나고, 둘레는 얇게 들뜬 칠이 남아 때만 탄다.
    bare = step(.35, .5, field)
    deep = gaussian_filter(bare, 7)
    a = gaussian_filter(bare, 1.1)*(.12+.88*step(.35, .95, deep))+.10*gaussian_filter(bare, 9)
    return a*(.86+.1*cloud(n, n, .5, 8)).clip(.4, 1)*frame(n)


def spots(n=256, slope=1., cut=1.25):
    y, x = np.mgrid[0:n, 0:n]/n-.5
    field = cloud(n, n, slope, 5)+1.1*(1-np.hypot(x, y)/.3).clip(-2, 1)
    return step(cut, cut+.5, field)*(.7+.2*cloud(n, n, .4, 10)).clip(.2, 1)*frame(n)


def paper(n=256):
    """붙였다 뗀 종이의 풀 자국과 남은 귀퉁이"""
    y, x = np.mgrid[0:n, 0:n]/n-.5
    w, h = rng.uniform(.22, .3), rng.uniform(.3, .4)
    box = step(.006, -.004, np.maximum(np.abs(x)-w, np.abs(y)-h))
    glue = box*(.18+.12*step(.4, 1.2, cloud(n, n, .9, 4)))
    rest = box*step(1.0, 1.15, cloud(n, n, 1.6, 2)+1.2*(np.abs(x)/w)*(np.abs(y)/h))
    return np.maximum(glue, rest)


def band(kind, h=256, w=1024):
    y = np.linspace(0, 1, h)[:, None]
    wide = cloud(1, w, 1.1, .6)[0]
    fine = cloud(1, w, .35, 6)[0] if kind == 0 else cloud(1, w, 1., 3)[0]
    grit = cloud(h, w, .55, 6)
    if kind == 0:  # 갓돌이나 처마 밑에서 시작해 줄줄이 내려온 검은 물때
        reach = .30+.13*wide+.10*fine
        streak = gaussian_filter1d(cloud(h, w, .5, 8, stretch=5), 1, axis=0)
        a = step(reach+.28, reach-.18, y)*(.62+.30*streak)
        a += .5*np.exp(-(y/.07)**2)
    elif kind == 1:  # 비에 튀어 벽 밑에 앉은 흙
        lump = cloud(h, w, 1.1, 2)
        reach = .42+.09*wide
        a = step(1-reach-.16, 1-reach+.42, y+.05*grit+.07*lump)*(.74+.20*grit)
    elif kind == 2:  # 벽과 바닥이 만나는 틈의 이끼
        reach = .24+.12*wide+.07*fine
        a = step(1-reach-.03, 1-reach+.09, y+.05*cloud(h, w, 1., 6))*(.8+.18*grit)
        a *= gaussian_filter1d(step(-.9, .2, cloud(1, w, .9, 1)[0]), 9, mode='wrap')[None]
    else:  # 턱 위나 바닥 가에 고인 먼지와 부스러기
        lump = cloud(h, w, 1.1, 2)
        reach = .30+.12*wide
        a = step(1-reach-.05, 1-reach+.5, y+.09*grit+.08*lump)*(.55+.28*grit)
    a = np.clip(a, 0, 1)
    edge = 6
    a[:edge] *= np.linspace(0 if kind else 1, 1, edge)[:, None]
    a[-edge:] *= np.linspace(1, 1 if kind else 0, edge)[:, None]
    return a


def grid(cells, n):
    k = SIZE//n
    return np.block([[cells[r*k+c] for c in range(k)] for r in range(k)])


sheets = [
    grid([run(lines=int(rng.integers(3, 6)), spread=.10) for _ in range(4)]
         + [run(lines=int(rng.integers(12, 20)), spread=.42, soft=1.8) for _ in range(4)]
         + [stain(size=rng.uniform(.25, .34)) for _ in range(4)] + [patch(tar=t) for t in (False, False, True, True)], 256),
    grid([crack() for _ in range(4)], 512),
    grid([leaves(count=int(c)) for c in (14, 22, 30, 40)] + [peel() for _ in range(4)]
         + [spots(cut=c) for c in (.9, 1.2, 1.5, 1.7)] + [paper() for _ in range(4)], 256),
    np.vstack([band(k) for k in range(4)]),
]
out = np.stack([np.round(np.clip(s, 0, 1)*255).astype('u1') for s in sheets], -1)
Image.fromarray(out, 'RGBA').save(GEN/'surface_marks.png')
