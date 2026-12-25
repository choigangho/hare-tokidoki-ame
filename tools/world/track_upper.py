"""B2430(선로 맞은편 세 칸)의 기본 지붕과 샛길 쪽 박공벽의 장식을 걷는다.

game/world/districts/shopping/TrackUpper.gd가 기와지붕·박공벽·2층 앞면을 직접 세운다.
좌표는 TrackShops.gd와 같다. 동쪽 앞 모서리가 원점, 서쪽이 +x, 보도 쪽이 +z.
"""
import numpy as np

EAST = np.array([229.71, 53.30])
WEST = np.array([217.07, 48.02])
FLOOR = 3.05

def clear(name, pos, triangles):
    along = (WEST-EAST)/np.linalg.norm(WEST-EAST)
    out = np.array([along[1], -along[0]])
    if out[1] < 0:
        out = -out
    flat = np.stack((pos[:, 0], -pos[:, 2]), 1)-EAST
    x, z, y = (flat@along)[triangles], (flat@out)[triangles], pos[:, 1][triangles]-FLOOR
    inside = (x.min(1) > -.8) & (x.max(1) < 15.6) & (z.min(1) > -9.3) & (z.max(1) < 1.1)
    roof = inside & (y.min(1) > 4.6) & ((y.max(1) > 5.5) | (z.max(1) > -.9))
    gable = inside & (x.max(1) < .35) & (y.min(1) > .3)
    if name.startswith('H_wall'):
        # 외벽 면은 이웃 면과 이어져 있어야 한다. 처마 위로 솟은 박공의 세모만 걷는다.
        gable = np.zeros(len(gable), bool)
        roof = inside & (y.min(1) > 5.85)
    hit = roof | gable
    if hit.any():
        print('[town12] B2430 옛 지붕·박공벽 제거', name, hit.sum())
    return triangles[~hit]
