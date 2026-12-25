"""바람과 비의 바탕 소리를 이음새 없이 되풀이되게 만든다. 원본은 source/audio/raw(모두 CC0, 그 폴더의 CREDITS.md).

바람 녹음에는 그날의 돌풍이 함께 담겨 있다. 게임의 돌풍은 Weather.gd가 정하므로, 녹음의 크기 변화를 눌러 고르게 편 뒤 쓴다.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT/'source/audio/raw'
OUT = ROOT/'game/assets/audio/weather'
RATE = 44100
FADE = 3*RATE
# 이름, 원본, 시작(초), 길이(초), 거르기, 크기 변화를 누르는 몫(0~1), 평균 크기(dB), 봉우리의 한도(가까이 떨어진 한 방울이 귀를 찌르지 않게)
TAKES = (
    ('leaves','weather/662575_leaves-hq.mp3',2.,43.,'highpass=f=240,lowpass=f=11000',.9,-24.,0.8),
    ('gale','weather/876000_gale-hq.mp3',.5,60.,'highpass=f=45,lowpass=f=6000',.9,-24.,0.8),
    ('whistle','weather/396533_whistle-hq.mp3',1.,31.,'highpass=f=180,lowpass=f=3000',.75,-24.,0.8),
    # 돌풍이 덮칠 때 가슴에 닿는 낮은 울림
    ('rumble','weather/876000_gale-hq.mp3',.5,60.,'highpass=f=38,lowpass=f=170:p=2,lowpass=f=170:p=2',.8,-22.,.8),
    # 전선과 난간에서 나는 가늘고 높은 소리
    ('wire','weather/181935_wire-hq.mp3',2.,55.,'highpass=f=650:p=2,lowpass=f=3600',.8,-26.,.5),
    ('rain_light','weather/640652_soft-hq.mp3',.5,59.,'highpass=f=120',.5,-30.,0.25),
    ('rain_heavy','rain/630424_heavy-hq.mp3',5.,36.,'highpass=f=60',0.,-24.,0.8),
    ('roof','rain/663947_skylight-hq.mp3',.3,20.,'highpass=f=70',.5,-24.,0.8),
    # 양철 지붕 밑. 얇은 판이 밝게 울린다.
    ('tin','weather/577507_tin-hq.mp3',1.,42.,'highpass=f=180',.6,-24.,.8),
    # 기와 녹음을 찾지 못해 플라스틱 지붕의 또렷한 알갱이에서 높은 소리를 깎아 흙처럼 둔하게 만들었다.
    ('tile','weather/650428_plastic-hq.mp3',1.,48.,'highpass=f=110,lowpass=f=2300,equalizer=f=700:t=q:w=1:g=4',.9,-25.,.6),
    # 잎에 듣는 비
    ('canopy','weather/536843_forest-hq.mp3',1.,52.,'highpass=f=260',.9,-26.,.5),
    # 홈통을 타고 내려와 길에 쏟아지는 물
    ('spout','weather/381418_spout-hq.mp3',2.,40.,'highpass=f=160,lowpass=f=7000',.8,-24.,.7),
    ('drops','weather/664162_drops-hq.mp3',.5,44.,'highpass=f=250',0.,-38.,0.12),
)

# 한 번 울리고 마는 천둥: 이름, 원본, 시작, 길이, 서서히 커지는 시간, 거르기, 가장 큰 대목의 크기(dB)
CLAPS = (
    ('thunder_0','weather/195522_thunder-hq.mp3',.4,16.6,.05,'highpass=f=32,lowpass=f=1800',-13.),
    ('thunder_1','weather/570334_thunder-hq.mp3',0.,16.6,1.2,'highpass=f=32,lowpass=f=500:p=2',-13.),
)


def level(wave, share):
    """1초 남짓한 창으로 잰 크기로 나누어 큰 흐름을 편다. 빗방울처럼 짧은 소리는 그대로 남는다."""
    step = RATE//20
    count = len(wave)//step+1
    power = np.array([np.mean(wave[i*step:(i+1)*step]**2)+1e-12 for i in range(count) if i*step<len(wave)])
    bell = np.exp(-.5*(np.arange(-60,61)/14.)**2)
    smooth = np.convolve(np.pad(power,60,mode='reflect'),bell/bell.sum(),'valid')
    gain = (smooth/np.median(smooth))**(-.5*share)
    return wave*np.interp(np.arange(len(wave)),(np.arange(len(gain))+.5)*step,gain)[:,None]


def make(name, source, start, length, sieve, share, loud, most):
    raw = subprocess.run(['ffmpeg','-v','error','-ss',str(start),'-t',str(length),'-i',str(RAW/source),'-af',sieve,
                          '-f','f32le','-ac','2','-ar',str(RATE),'-'],check=True,capture_output=True).stdout
    wave = level(np.frombuffer(raw,np.float32).reshape(-1,2).copy(),share)
    # 끝 3초를 앞에 겹쳐 이음새를 없앤다.
    ramp = np.sin(np.linspace(0,np.pi/2,FADE))[:,None]
    head = wave[:FADE]*ramp+wave[-FADE:]*ramp[::-1]
    wave = np.concatenate([head,wave[FADE:-FADE]])
    wave *= 10**(loud/20)/np.sqrt(np.mean(wave**2))
    wave = np.tanh(wave/most)*most
    OUT.mkdir(parents=True,exist_ok=True)
    subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ac','2','-ar',str(RATE),'-i','-','-c:a','libvorbis','-q:a','3',
                    str(OUT/f'{name}.ogg')],input=wave.astype(np.float32).tobytes(),check=True)


def trickle(name, seconds=24., loud=-27.):
    """도랑에 졸졸 흐르는 물. 물에 갇힌 공기 방울이 저마다 울리는 소리를 모으고, 홈통 녹음의 낮은 물결을 옅게 깐다."""
    rng = np.random.default_rng(7)
    total = int(seconds*RATE)
    wave = np.zeros((total,2))
    # 물살이 돌부리를 넘는 자리 몇 곳에서 방울이 몰려 나온다.
    spots = [(rng.uniform(-.7,.7),rng.uniform(.7,1.5),rng.uniform(0,6.28),rng.uniform(.25,.6)) for _ in range(7)]
    for _ in range(int(seconds*150)):
        side, pitch, phase, pace = spots[rng.integers(len(spots))]
        at = rng.random()*seconds
        # 되풀이되는 길이에 맞춘 느린 일렁임
        swell = .5+.5*np.sin(2*np.pi*round(pace*seconds)*at/seconds+phase)
        if rng.random()>.2+.8*swell:
            continue
        freq = np.clip(rng.lognormal(np.log(980*pitch),.42),320,4800)
        decay = .13*freq+.0072*freq**1.5*.12
        size = min(int(5./decay*RATE),RATE//3)
        t = np.arange(size)/RATE
        rise = rng.uniform(0,.35) if rng.random()<.6 else 0.
        tone = np.sin(2*np.pi*freq*(t+.5*rise*decay*t*t))*np.exp(-decay*t)*np.minimum(1,t*2200)
        tone *= rng.pareto(2.6)*.5*(900/freq)**.55+.05
        where = (int(at*RATE)+np.arange(size))%total
        wave[where,0] += tone*np.sqrt(.5-.45*side)
        wave[where,1] += tone*np.sqrt(.5+.45*side)
    raw = subprocess.run(['ffmpeg','-v','error','-ss','3','-t',str(seconds+3),'-i',str(RAW/'weather/381418_spout-hq.mp3'),
                          '-af','highpass=f=260,lowpass=f=1900','-f','f32le','-ac','2','-ar',str(RATE),'-'],check=True,capture_output=True).stdout
    under = level(np.frombuffer(raw,np.float32).reshape(-1,2).copy(),.8)[:total+FADE]
    ramp = np.sin(np.linspace(0,np.pi/2,FADE))[:,None]
    under = np.concatenate([under[:FADE]*ramp+under[total:total+FADE]*ramp[::-1],under[FADE:total]])
    wave /= np.sqrt(np.mean(wave**2))
    under /= np.sqrt(np.mean(under**2))
    wave = wave+.42*under
    wave *= 10**(loud/20)/np.sqrt(np.mean(wave**2))
    wave = np.tanh(wave/.45)*.45
    subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ac','2','-ar',str(RATE),'-i','-','-c:a','libvorbis','-q:a','3',
                    str(OUT/f'{name}.ogg')],input=wave.astype(np.float32).tobytes(),check=True)


def clap(name, source, start, length, rise, sieve, loud):
    raw = subprocess.run(['ffmpeg','-v','error','-ss',str(start),'-t',str(length),'-i',str(RAW/source),'-af',sieve,
                          '-f','f32le','-ac','2','-ar',str(RATE),'-'],check=True,capture_output=True).stdout
    wave = np.frombuffer(raw,np.float32).reshape(-1,2).copy()
    rise, fall = int(rise*RATE), 4*RATE
    wave[:rise] *= np.linspace(0,1,rise)[:,None]
    wave[-fall:] *= np.linspace(1,0,fall)[:,None]**2
    step = RATE//2
    wave *= 10**(loud/20)/max(np.sqrt(np.mean(wave[i:i+step]**2)) for i in range(0,len(wave)-step,step))
    wave = np.tanh(wave/.8)*.8
    subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ac','2','-ar',str(RATE),'-i','-','-c:a','libvorbis','-q:a','3',
                    str(OUT/f'{name}.ogg')],input=wave.astype(np.float32).tobytes(),check=True)


if __name__=='__main__':
    # 이름을 적으면 그것만 만든다.
    for take in TAKES:
        if len(sys.argv)<2 or take[0] in sys.argv[1:]:
            make(*take)
    if len(sys.argv)<2 or 'trickle' in sys.argv[1:]:
        trickle('trickle')
    for take in CLAPS:
        if len(sys.argv)<2 or take[0] in sys.argv[1:]:
            clap(*take)
