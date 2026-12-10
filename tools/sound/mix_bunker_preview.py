"""방공호 장면 소리 균형 미리 듣기(장면 순서대로 한 파일로 섞음).
목소리 dB 는 단편 스레드 bunker_film.json voice_db 제안값과 같음.
python3 tools/sound/mix_bunker_preview.py 출력.wav"""
import sys, numpy as np, soundfile as sf
from scipy.signal import resample_poly
SR = 48000
F = 'assets/audio/foley/'; B = 'assets/audio/beds/'; V = '/mnt/project-files/audio/voice/'
def ld(p):
    y, sr = sf.read(p); y = y.mean(1) if y.ndim > 1 else y
    return y if sr == SR else resample_poly(y, SR, sr)
db = lambda d: 10 ** (d / 20)
out = np.zeros(SR * 60)
def put(p, t, d=0.0):
    y = ld(p) * db(d); i = int(t * SR); out[i:i + len(y)] += y[:len(out) - i]; return t + len(y) / SR
# 문 앞~들어감: 압박 1단계 고리(0.45)
bed = ld(B + 'bunker_pressure.ogg'); n = SR * 15; loop = np.tile(bed, 2)[:n] * 0.45
loop[-SR:] *= np.linspace(1, 0, SR); out[:n] += loop
put(F + 'bunker_door_creak_0.wav', 0.3, -1)
for k, t in enumerate([2.6, 3.3, 4.0, 4.7]): put(F + f'step_bunker_{k}.wav', t, -5)
put(F + 'fluo_switch_0.wav', 5.6); put(F + 'fluo_fail_0.wav', 5.75)
put(F + 'fluo_switch_1.wav', 7.2); put(F + 'fluo_fail_1.wav', 7.35)
put(F + 'torch_click_0.wav', 9.0)
for k, t in enumerate([10.0, 12.2, 14.4, 16.6]): put(F + f'rummage_{k+1}.wav', t, 0)
# 압박 오름판(흐느낌은 이 판의 4초째)
put(F + 'bunker_pressure_scene.wav', 15.0)
put(V + 'shiori/sob/shiori_sob_shelter.wav', 19.0, -6)
t = 15.0 + 18.6 + 3.2                               # 뚝 끊긴 뒤 정적 3.2초
t = put(V + 'shelter/31_shiori_sekine_kata_a_echo_m4db.wav', t, 1) + 0.9
t = put(V + 'shelter/pick/shiori_mushi_2_alt.wav', t, -9) + 0.6
t = put(V + 'shelter/06_sekine_e_a.wav', t, 3.5) + 2.6
t = put(V + 'shelter/07_sekine_shiori_shout_a.wav', t, -8)
t = put(V + 'shelter/12_sekine_breath_run.wav', t + 0.2, -7)
out = out[:int((t + 1.5) * SR)]
pk = np.abs(out).max(); print('끝', round(t, 1), '초, 최대', round(20 * np.log10(pk), 1), 'dBFS')
sf.write(sys.argv[1], out.astype(np.float32), SR, subtype='PCM_16')
