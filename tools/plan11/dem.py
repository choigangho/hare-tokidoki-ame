"""v11 땅 읽기 공용: base_dem1.npz(국토지리원 1 m 실측, dem1.py)가 있으면 그것, 없으면 base_dem.npz(5 m 자료를 1 m 로 고른 것).
H = 그대로, Hs = 살짝 고른 것(실측 σ 0.8 m: 레이저 잡티만, 턱·계단은 남김 / 5 m 자료 σ 2.5 m).
"""
import os, json
import numpy as np
from scipy import ndimage


class Ground:
    def __init__(s, bp):
        s.d = json.load(open(bp))["dem"]; p1 = bp.replace(".json", "_dem1.npz"); s.real = os.path.exists(p1)
        s.H = np.load(p1 if s.real else bp.replace(".json", "_dem.npz"))["H"].astype(float)
        s.Hs = ndimage.gaussian_filter(s.H, 0.8 if s.real else 2.5)
        s.name = "1 m 실측(국토지리원 dem1a)" if s.real else "5 m 자료 추정"
    def z(s, x, y, smooth=True):
        A = s.Hs if smooth else s.H
        return ndimage.map_coordinates(A, [np.atleast_1d(np.asarray(y, float)) - s.d["y0"], np.atleast_1d(np.asarray(x, float)) - s.d["x0"]], order=1, mode="nearest")
