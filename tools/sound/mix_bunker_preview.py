"""방공호 장면 소리 미리 듣기(사용자 2026-12-11 04:08 순서). 「え……」「しおり！」만 뺌(사용자).
철문 → 구두 발소리 → 스위치·안 켜짐 → 손전등 → 선반까지 걸음 → 쪼그려 물자 뒤지기(상자 끌림·종이상자, 중간에 옮겨 가며 걸음)
+ 압박감이 슬슬 시작 → 흐느낌 → 2초 더 뒤지다 멈춤 → 구두 스윽 유턴 → 약 3초 뒤 쥐던 캔 떨어짐 → 천천히 일어나 다가감
→ 울음 끝 → 2초 → 「せきね」 → 압박 뚝(0.6초 정적) → 「なんで無視したの」 → 사라짐.
python3 tools/sound/mix_bunker_preview.py 출력.wav"""
import sys, numpy as np, soundfile as sf
from scipy.signal import resample_poly
SR = 48000
F = 'assets/audio/foley/'; B = 'assets/audio/beds/'; V = '/mnt/project-files/audio/voice/'
def ld(p):
    y, sr = sf.read(p); y = y.mean(1) if y.ndim > 1 else y
    return y if sr == SR else resample_poly(y, SR, sr)
db = lambda d: 10 ** (d / 20)
out = np.zeros(SR * 70)
def put(p, t, d=0.0):
    y = ld(p) * db(d); i = int(t * SR); out[i:i + len(y)] += y[:len(out) - i]; return t + len(y) / SR
put(F + 'bunker_door_creak_0.wav', 0.3, -1)
k = 0
def step(t, d=-5):
    global k; put(F + f'step_bunker_{k % 9}.wav', t, d); k += 1
for t in [2.4, 3.15, 3.9, 4.65, 5.4]: step(t)
put(F + 'fluo_switch_0.wav', 6.3); put(F + 'fluo_fail_0.wav', 6.45)
put(F + 'torch_click_0.wav', 8.3)
for t in [9.0, 9.75, 10.5]: step(t)
put(F + 'stand_up_1.wav', 11.1, -4)                      # 쪼그려 앉음
SOB = 26.0                                              # 흐느낌 시작
# 뒤지기: 열기·만지작·끌기, 중간에 두 걸음 옮김. 흐느낌 시작 +2초까지
plan = [(11.8, 3), (14.4, 6), (16.4, 0), (18.6, 'move'), (20.2, 4), (22.4, 7), (24.2, 2), (25.6, 8)]
for t, r in plan:
    if r == 'move':
        put(F + 'stand_up_0.wav', t - 0.3, -8); step(t, -7); step(t + 0.7, -7); put(F + 'stand_up_1.wav', t + 1.3, -6)
    else:
        put(F + f'rummage_{r}.wav', t, 0)
# 압박: 뒤지기 시작 무렵부터 고리를 아주 천천히 올림 → 장면 판(흐느낌이 4초째)으로 이음
scene = ld(F + 'bunker_pressure_scene_hold.wav'); t0 = SOB - 4.0   # 유지판, 끊는 곳은 아래
bed = ld(B + 'bunker_pressure.ogg'); a, b = 12.0, t0 + 0.5
n = int((b - a) * SR); loop = np.tile(bed, int(n / len(bed)) + 2)[:n]
env = np.clip(np.arange(n) / (SR * 8.0), 0, 1) ** 1.5; env[-SR // 2:] *= np.linspace(1, 0, SR // 2)
out[int(a * SR):int(a * SR) + n] += loop * env
put(V + 'shiori/sob/shiori_sob_shelter.wav', SOB, -6)
# 깨닫고 뒤돌아봄(구두 스윽) → 약 3초 뒤 손에 쥔 캔 떨어짐
put(F + 'turn_scuff_0.wav', SOB + 2.3, -2)
put(F + 'can_drop_1.wav', SOB + 5.3, -3)
# 천천히 일어나 손전등 들고 다가감, 압박이 끊기기 전에 멈춤
put(F + 'stand_up_0.wav', SOB + 7.2, -3)
for j, t in enumerate([SOB + 8.8, SOB + 10.0, SOB + 11.2, SOB + 12.4, SOB + 13.5]): step(t, -7 - j * 0.3)
# 사용자 12-11: 울음 끝 → 2초 → 「せきね」(3배 작게) → 압박은 최고치로 버티다 「なんで無視」 0.6초 앞에서 뚝 → 정적 → 대사
sob_end = SOB + 15.0
t = put(V + 'shelter/31_shiori_sekine_kata_a_echo_m4db.wav', sob_end + 2.0, -8.5) + 1.2
cut = t - 0.6
c = int((cut - t0) * SR); sc = scene[:c].copy(); fo = int(0.03 * SR); sc[-fo:] *= np.linspace(1, 0, fo)
fi = np.ones(len(sc)); fi[:SR // 2] = np.linspace(0, 1, SR // 2)
i = int(t0 * SR); out[i:i + len(sc)] += sc * fi
end = cut
t = put(V + 'shelter/pick/shiori_mushi_2_alt.wav', t, -9)   # 뒤엔 눈 깜짝할 새 사라짐(소리 없음)
out = out[:int((t + 3.0) * SR)]
pk = np.abs(out).max(); print('압박 끊김', round(end, 1), '초, 전체', round(len(out) / SR, 1), '초, 최대', round(20 * np.log10(pk), 1), 'dBFS')
sf.write(sys.argv[1], out.astype(np.float32), SR, subtype='PCM_16')
