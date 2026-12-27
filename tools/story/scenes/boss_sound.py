"""사장이 나오는 장면의 소리. 로비의 바탕뿐이고 나머지는 소리 창고의 것을 그대로 쓴다.
    python3 tools/story/scenes/boss_sound.py"""
from kit import *

# 직원이 말을 멈추는 4초에 웅성거림이 가라앉는다. 24초 뒤에는 같은 것을 다시 튼다.
L = 25.
x = np.resize(recorded('bed_lobby'), int(L * R))
keep('boss', 'hall', x * ramp(L, (0, 0), (.6, 1), (2.8, 1), (4.2, .35), (L - 1, .35), (L, 0)), 80, -28)
