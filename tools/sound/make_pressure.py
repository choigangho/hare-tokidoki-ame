# 방공호 압박감: 귀 막은 듯한 아주 낮은 울림(합성). 1단계 고리 + 흐느낌 맞춤 오름판
import numpy as np,soundfile as sf,os
from scipy.signal import butter,sosfilt
SR=48000; rng=np.random.default_rng(7)
def base(dur,thick):
    n=int(dur*SR); t=np.arange(n)/SR
    a=sosfilt(butter(4,50,'lp',fs=SR,output='sos'),rng.standard_normal(n)); a/=a.std()                 # 30~50 Hz 압력
    b=sosfilt(butter(2,[70,130],'bp',fs=SR,output='sos'),rng.standard_normal(n)); b/=b.std()           # 작은 스피커용 아주 옅은 두께
    wob=1+0.15*np.sin(2*np.pi*0.07*t+1.3)+0.08*np.sin(2*np.pi*0.19*t)                                  # 숨 쉬듯 느린 출렁임
    s=np.sin(2*np.pi*34*t+0.4*np.sin(2*np.pi*0.05*t))
    return (a*0.8+s*0.35)*wob + b*thick
def db(x): return 10**(x/20)
# 1) 1단계 고리 20초(끝·처음 2초 겹침)
x=base(22,0.12); n=2*SR; f=np.linspace(0,1,n); y=x[n:].copy(); y[-n:]=y[-n:]*np.cos(f*np.pi/2)+x[:n]*np.sin(f*np.pi/2)
y*=db(-36)/np.sqrt((y**2).mean()); sf.write('/tmp/p_loop.wav',y.astype(np.float32),SR,subtype='PCM_16')
os.system('ffmpeg -v quiet -y -i /tmp/p_loop.wav -c:a libvorbis -q:a 6 /tmp/out/beds_film/bunker_pressure.ogg')
# 2) 장면판 19초: 0~4초 1단계, 4초에 흐느낌 시작, 9초부터 아주 서서히(+8 dB), 18.6초 최고치에서 30 ms 만에 사라짐
D=19.0; T0=4.0; RISE=T0+5.0; CUT=T0+14.6
t=np.arange(int(D*SR))/SR
k=np.clip((t-RISE)/(CUT-RISE),0,1); k=k**2.2                       # 처음엔 거의 안 오름 → 끝으로 갈수록
g=db(-36)*db(8*k)
x=base(D,0.12)+base(D,1.0)*0.25*k                                  # 오를수록 두께도 살짝
x=x/np.sqrt((base(4,0.12)**2).mean())                             # 1단계 기준 RMS 1
y=x*g; c=int(CUT*SR); fo=int(.03*SR); y[c:c+fo]*=np.linspace(1,0,fo); y[c+fo:]=0
sf.write('/tmp/out/film/bunker_pressure_scene.wav',y.astype(np.float32),SR,subtype='PCM_16')
# 미리 듣기용: 흐느낌 얹은 판
sob,sr=sf.read('/mnt/project-files/audio/voice/shiori/sob/shiori_sob_shelter.wav'); sob=sob.mean(1) if sob.ndim>1 else sob
m=y.copy(); i=int(T0*SR); m[i:i+len(sob)]+=sob[:len(m)-i]
sf.write('/home/user/pv/pressure_with_sob.wav',m.astype(np.float32),SR,subtype='PCM_16')
# 3) 유지판(단편 조립용, 사용자 12-11): 18.6초에 끊지 않고 최고치를 9초 더 이어 감(27.6초). 끊는 건 조립에서(「なんで無視」 0.6초 앞)
DH=CUT+9.0; th=np.arange(int(DH*SR))/SR
kh=np.clip((th-RISE)/(CUT-RISE),0,1)**2.2
xh=base(DH,0.12)+base(DH,1.0)*0.25*kh; xh=xh/np.sqrt((base(4,0.12)**2).mean())
yh=xh*db(-36)*db(8*kh); fo=int(.3*SR); yh[-fo:]*=np.linspace(1,0,fo)
sf.write('/tmp/out/film/bunker_pressure_scene_hold.wav',yh.astype(np.float32),SR,subtype='PCM_16')
print('hold', round(DH,1), 's, 최고치 구간 RMS', round(20*np.log10(np.sqrt((yh[int(CUT*SR):int((CUT+8)*SR)]**2).mean())),1))
for nm,v in [('loop',np.sqrt((np.asarray(sf.read('/tmp/p_loop.wav')[0])**2).mean())),('peak',np.abs(y).max())]: print(nm,round(20*np.log10(v),1))
