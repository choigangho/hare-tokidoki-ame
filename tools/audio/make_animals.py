"""마을 동물 소리를 원본 녹음에서 잘라 다듬는다. numpy와 ffmpeg만 쓴다.

원본: /mnt/project-files/audio/animals_src (출처는 game/assets/audio/animals/CREDITS.md)
쓰는 법: python3 tools/audio/make_animals.py [원본 폴더]
"""
import subprocess
import sys
from pathlib import Path

import numpy as np

RATE = 44100
SOURCE = Path(sys.argv[1] if len(sys.argv) > 1 else '/mnt/project-files/audio/animals_src')
OUT = Path(__file__).resolve().parents[2]/'game/assets/audio/animals'


def load(name):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', SOURCE/f'{name}.mp3', '-ac', '1', '-ar', str(RATE), '-f', 'f32le', '-'],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, '<f4').astype(float)


def band(x, low, high=20000., soft=.25):
    """low~high Hz만 남긴다. 양 끝은 옥타브의 soft만큼 부드럽게 깎는다."""
    pad = RATE//5
    y = np.pad(x, pad)
    f = np.maximum(np.fft.rfftfreq(len(y), 1/RATE), 1.)
    gain = 1/(1+(low/f)**(2/soft))*1/(1+(f/high)**(2/soft))
    return np.fft.irfft(np.fft.rfft(y)*gain, len(y))[pad:-pad]


def clean(x, floor, depth=.12, over=2.):
    """floor(조용한 구간)의 소리 바탕을 주파수별로 재어 그만큼 줄인다. 다 지우지 않고 depth만큼 남겨 물소리처럼 울지 않게 한다."""
    n, hop = 1024, 256
    win = np.hanning(n)

    def frames(v):
        v = np.pad(v, n)
        return np.stack([np.fft.rfft(v[i:i+n]*win) for i in range(0, len(v)-n, hop)])
    noise = np.sqrt((np.abs(frames(floor))[4:-4]**2).mean(0))
    spec = frames(x)
    gain = np.clip(1-(over*noise/(np.abs(spec)+1e-12))**2, depth, 1)
    gain = np.stack([np.convolve(g, np.ones(5)/5, 'same') for g in gain])
    for i in range(1, len(gain)):
        gain[i] = np.maximum(gain[i], gain[i-1]*.72)
    y = np.zeros(len(x)+2*n)
    weight = np.zeros_like(y)
    for k, s in enumerate(spec*gain):
        y[k*hop:k*hop+n] += np.fft.irfft(s, n)*win
        weight[k*hop:k*hop+n] += win**2
    return (y/np.maximum(weight, 1e-3))[n:n+len(x)]


def cut(x, a, b, rise=.006, fall=.05):
    y = x[int(a*RATE):int(b*RATE)].copy()
    r, f = int(rise*RATE), int(fall*RATE)
    y[:r] *= np.sin(np.linspace(0, np.pi/2, r))**2
    y[-f:] *= np.cos(np.linspace(0, np.pi/2, f))**2
    return y


def pitch(x, rate):
    """빠르기와 높낮이를 함께 바꾼다. 작은 새의 날갯소리는 큰 새 것보다 빠르고 높다."""
    return np.interp(np.arange(0, len(x)-1, rate), np.arange(len(x)), x)


def loud(x):
    """귀에 들리는 큰 부분의 크기. 가장 큰 50 ms 구간들의 평균이다."""
    n = min(len(x), int(.05*RATE))
    e = np.sqrt(np.convolve(x**2, np.ones(n)/n, 'valid')[::n//4])
    return np.sort(e)[-max(1, len(e)//5):].mean()


def level(x, db, peak=-1.5):
    y = x*10**(db/20)/loud(x)
    return y*min(1., 10**(peak/20)/np.abs(y).max())


def loop(x, seam):
    """끝을 앞에 겹쳐 이어도 티 나지 않는 고리로 만든다."""
    n = int(seam*RATE)
    t = np.linspace(0, np.pi/2, n)
    y = x[:-n].copy()
    y[:n] = y[:n]*np.sin(t)+x[-n:]*np.cos(t)
    return y


def calls(x, gate, join, least=.03, before=.02, after=.07):
    """gate(최대값 대비 dB)를 넘는 울음을 하나씩 찾는다. join초보다 가까운 것은 한 마디로 본다."""
    n = int(.008*RATE)
    e = np.sqrt(np.convolve(x**2, np.ones(n)/n, 'same'))[::n//2]
    on = np.flatnonzero(e > e.max()*10**(gate/20))*(n//2)/RATE
    if not len(on):
        return []
    parts = np.split(on, np.flatnonzero(np.diff(on) > join)+1)
    return [(max(0., p[0]-before), min(len(x)/RATE, p[-1]+after)) for p in parts if p[-1]-p[0] >= least]


def save(name, x):
    OUT.mkdir(parents=True, exist_ok=True)
    pcm = (np.clip(x, -1, 1)*32767).astype('<i2').tobytes()
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 's16le', '-ar', str(RATE), '-ac', '1', '-i', '-', '-map_metadata', '-1',
                    '-fflags', '+bitexact', '-flags:a', '+bitexact', '-c:a', 'libvorbis', '-q:a', '6', OUT/f'{name}.ogg'], input=pcm, check=True)
    print(f'{name:16s} {len(x)/RATE:5.2f}s')


def build():
    # 참새: 짧은 짹 소리 열두 개. 크고 깨끗한 것부터 고른다
    x = band(load('XC896245'), 2200)
    found = [cut(x, a, b) for a, b in calls(x, -24, .09) if .15 < b-a < .3]
    found.sort(key=loud, reverse=True)
    for i, c in enumerate(found[:12]):
        save(f'sparrow_{i}', level(c, -20))
    # 할미새: 찌찟 두 마디
    x = band(load('XC989901'), 2800)
    found = sorted((cut(x, a, b) for a, b in calls(x, -22, .25)), key=loud, reverse=True)
    for i, c in enumerate(found[:6]):
        save(f'wagtail_{i}', level(c, -20))
    # 제비: 짧은 지저귐과 조금 긴 지저귐
    x = load('fs_393804')
    x = clean(band(x, 2000), band(x[:int(2.4*RATE)], 2000))
    for i, (a, b) in enumerate(((2.77, 3.28), (8.64, 9.0), (14.04, 14.45), (14.9, 15.3), (49.18, 50.1), (55.5, 56.0), (9.54, 11.85), (15.52, 17.4))):
        save(f'swallow_{i}', level(cut(x, a, b, .02, .09), -20))
    # 비둘기: 구구
    x = load('fs_319512')
    x = band(x, 180, 5000)
    for i, (a, b) in enumerate(((.62, 1.75), (1.95, 4.68), (4.92, 7.78), (7.98, 10.86))):
        save(f'pigeon_{i}', level(cut(x, a, b, .03, .12), -20))
    # 갈매기: 한두 마디씩 일곱, 길게 우는 것 하나(마지막)
    far = load('fs_462462')
    far = clean(band(far, 600), band(far[int(17.4*RATE):int(22.6*RATE)], 600))
    one = load('fs_353416')
    one = clean(band(one, 600), band(one[int(23.3*RATE):int(24.3*RATE)], 600))
    long = load('fs_510917')
    long = clean(band(long, 600), band(long[:int(.5*RATE)], 600))
    for i, (x, a, b) in enumerate(((one, 8.4, 9.05), (far, 35.27, 36.25), (far, 43.02, 44.05), (far, 16.7, 17.3), (far, 36.43, 36.95),
                                   (far, 44.2, 44.8), (far, 47.47, 48.), (long, 3.08, 10.9))):
        save(f'gull_{i}', level(cut(x, a, b, .02, .15), -20))
    # 날갯소리: 떼로 날 때, 큰 새 한 마리, 작은 새 한 마리
    near = band(load('fs_689998'), 110)
    crowd = band(load('fs_616623'), 160)
    save('flock_0', level(cut(near, .4, 2.7, .01, .5), -20))
    save('flock_1', level(cut(crowd, 1.0, 4.5, .04, 1.2), -20))
    save('flock_2', level(cut(band(load('fs_528250'), 160), .02, 3.4, .02, .5), -20))
    beat = band(load('fs_241032'), 110)
    save('wing_0', level(cut(beat, .16, 2.3, .004, .3), -20))
    save('wing_1', level(cut(band(load('fs_532180'), 150), 1.03, 2.5, .01, .3), -20))
    save('flit_0', level(band(pitch(cut(beat, .16, 1.7, .004, .4), 2.1), 350, 9000), -20))
    save('flit_1', level(band(pitch(cut(near, .55, 1.7, .01, .6), 1.8), 350, 9000), -20))
    save('flit_2', level(band(pitch(cut(band(load('fs_467294'), 150), .46, 1.5, .004, .4), 1.6), 300, 9000), -20))
    # 매미: 가까운 나무 둘과 멀리서 어우러진 것
    for i, n in enumerate(('fs_321589', 'fs_321590')):
        x = band(load(n), 1800)
        save(f'cicada_{i}', level(loop(x[int(.4*RATE):int(-.4*RATE)], 1.2), -20))
    x = band(load('fs_79086'), 1500)
    save('cicada_2', level(loop(x[8*RATE:30*RATE], 2.), -20))
    # 고양이
    save('meow_0', level(cut(band(load('fs_412017'), 220), .24, 1.2, .02, .12), -20))
    save('meow_1', level(cut(band(load('fs_436541'), 220), 0., .6, .02, .1), -20))
    x = load('fs_260881')
    save('purr', level(loop(band(x, 35, 6000)[10*RATE:22*RATE], .8), -24, -3))


if __name__ == '__main__':
    build()
