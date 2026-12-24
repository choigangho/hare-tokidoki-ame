"""빗소리 두 가지를 이음새 없이 되풀이되게 만든다. 원본은 source/audio/raw/rain(CC0, source/audio/raw/CREDITS.md)."""
import subprocess
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT/'source/audio/raw/rain'
OUT = ROOT/'game/assets/audio/rain'
RATE = 44100
FADE = 3*RATE
# 이름, 원본, 시작(초), 길이(초), 평균 크기(dB)
TAKES = (('rain_light','56306_light-hq.mp3',.5,24,-30.),('rain_heavy','630424_heavy-hq.mp3',5,36,-24.))


def make(name, source, start, length, level):
    raw = subprocess.run(['ffmpeg','-v','error','-ss',str(start),'-t',str(length),'-i',str(RAW/source),'-af','highpass=f=60',
                          '-f','f32le','-ac','2','-ar',str(RATE),'-'],check=True,capture_output=True).stdout
    wave = np.frombuffer(raw,np.float32).reshape(-1,2).copy()
    # 끝 3초를 앞에 겹쳐 이음새를 없앤다.
    ramp = np.sin(np.linspace(0,np.pi/2,FADE))[:,None]
    head = wave[:FADE]*ramp+wave[-FADE:]*ramp[::-1]
    wave = np.concatenate([head,wave[FADE:-FADE]])
    wave *= 10**(level/20)/np.sqrt(np.mean(wave**2))
    wave = np.tanh(wave/.8)*.8
    OUT.mkdir(parents=True,exist_ok=True)
    subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ac','2','-ar',str(RATE),'-i','-','-c:a','libvorbis','-q:a','3',
                    str(OUT/f'{name}.ogg')],input=wave.astype(np.float32).tobytes(),check=True)


if __name__=='__main__':
    for take in TAKES:
        make(*take)
