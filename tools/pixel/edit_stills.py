"""X 에 올릴 가게별 사진. 이름: [가게 파일, 눈, 볼 곳, 화각, {더}] 를 game/pixel/edit_stills.json 으로 낸다. 좌표는 가게 파일의 FILM 과 같고, 옮긴 집은 DX 를 더한다
찍기: still.sh 폴더 크기 가게들. 결과는 이름_장번호.png"""
import json, math
from pathlib import Path
DX = {"Goldfish": 3., "Studio": 3., "Butcher": 10., "Curio": 19.8, "Camera": -5.2, "Press": 15.8}
S = {}; SETTLE = int(__import__("os").environ.get("SETTLE", 3))
def s(shop, name, eye, at, fov=46., clock=40., **kw): S[name] = (shop, eye, at, fov, clock, kw)

# 라멘집 (집의 가운데 x -27.0, 앞벽 z 4.2, 2층 바닥 3.5, 용마루 7.86)
def front(shop, name, x, north, y=2.95, fov=34, room=5.0, **kw):
    """길 건너 집 속까지 물러서서 정면으로. near 가 그 집을 잘라 낸다. room: 집 앞 좌우 몇 m 를 비우나"""
    e, w, n = ([x, 3.0, 8.9], -3.4, 7.6) if north else ([x, 3.0, -8.2], 4.2, 7.3)
    s(shop, name, e, [x, y, w], fov, out=True, **({"near": [[0, n], [1, n]], "depth": 20., "blur": .004, "clear": [-3.6, 4.3, room]} | kw))
front("Ramen", "ram_a", -26.75, False, 3.2, 35.5)
s("Ramen", "ram_b", [-26.2, 1.72, 4.6], [-27.0, 1.22, 9.5], 80, 40., inside=True, blur=.012, depth=8.)
s("Ramen", "ram_b2", [-28.95, 2.0, 10.9], [-26.0, 1.25, 6.0], 72, 40., inside=True, blur=.012, depth=8.)
s("Ramen", "ram_b3", [-27.3, 2.2, 11.2], [-26.3, 1.25, 6.0], 74, 40., inside=True, blur=.012, depth=8.)
s("Ramen", "ram_b4", [-28.9, 2.0, 5.0], [-25.6, 1.2, 8.6], 74, 40., inside=True, blur=.012, depth=8.)
s("Ramen", "ram_c", [-29.5, 5.75, 5.2], [-26.9, 4.45, 9.4], 78, 40., inside=True, blur=.012, depth=8.)
s("Ramen", "ram_c3", [-29.45, 5.9, 4.95], [-27.15, 4.25, 8.9], 80, 43., inside=True, blur=.012, depth=8.)
s("Ramen", "ram_c4", [-29.5, 5.35, 5.6], [-26.9, 4.45, 8.6], 80, 46., inside=True, blur=.012, depth=8.)
s("Ramen", "ram_d", [-26.45, 1.5, 6.7], [-24.95, 1.3, 5.2], 46, 32., inside=True)
s("Ramen", "ram_d2", [-26.2, 1.55, 5.55], [-25.55, 1.02, 6.1], 50, 40., inside=True)
s("Ramen", "ram_e", [-26.3, 1.5, 4.95], [-25.45, 1.1, 5.75], 52, 41., inside=True)
s("Ramen", "ram_f", [-25.95, 1.5, 4.6], [-24.95, 1.34, 5.75], 54, 32.05, inside=True, thin=.26)
s("Ramen", "ram_g", [-26.9, 5.1, 6.4], [-26.1, 4.35, 7.4], 52, 40., inside=True)

# 약국
front("Pharmacy", "pha_a", 4.0, True, 3.35, 37)
s("Pharmacy", "pha_b", [3.3, 1.6, -4.5], [5.9, 2.3, -6.8], 62)
s("Pharmacy", "pha_c", [3.75, 1.3, -7.0], [4.25, .98, -8.1], 44)
s("Pharmacy", "pha_d", [4.5, 1.62, -4.75], [4.1, .5, -5.55], 50)
s("Pharmacy", "pha_e", [3.5, 1.65, -5.1], [1.8, 1.6, -6.2], 50)
s("Pharmacy", "pha_f", [3.5, 1.5, -4.6], [4.6, 3.3, -7.2], 60)

# 붕어빵집 (앞 x -20.6~-16.1)
front("Taiyaki", "tai_a", -18.6, True, 2.7)
s("Taiyaki", "tai_b", [-17.3, 1.75, -8.9], [-18.6, 1.15, -5.6], 74, 40., blur=.012, depth=8.)
s("Taiyaki", "tai_b2", [-16.8, 1.8, -5.75], [-18.9, 1.1, -8.6], 74, 40., blur=.012, depth=8.)
s("Taiyaki", "tai_c", [-19.5, 1.6, -2.2], [-19.35, 1.2, -3.7], 52, 40.)
s("Taiyaki", "tai_d", [-19.0, 1.95, -2.75], [-19.25, .95, -3.42], 50, 46.)
s("Taiyaki", "tai_g", [-19.05, 1.75, -2.72], [-19.3, 1.0, -3.5], 38, 46.)
# 오뎅집 (앞 x 4.4~8.9)
front("Oden", "ode_a", 6.65, False, 3.0)
s("Oden", "ode_b", [5.05, 1.8, 4.85], [6.9, 1.2, 8.2], 76, 40., blur=.012, depth=8.)
s("Oden", "ode_b2", [5.1, 1.8, 9.2], [7.0, 1.2, 6.0], 76, 40., blur=.012, depth=8.)
s("Oden", "ode_c", [6.45, 1.6, 5.95], [7.5, 1.12, 6.95], 54, 40.)
s("Oden", "ode_d", [5.4, 1.5, 7.4], [6.5, 1.15, 7.0], 50, 40.)
# 이발소와 기원 (앞 x 6.5~11.5)
front("Barber", "bar_a", 9.0, True, 2.9)
s("Barber", "bar_b", [7.95, 1.75, -9.2], [10.2, 1.25, -5.6], 74, 40., blur=.012, depth=8., expose=[[0, .8], [1, .8]])
s("Barber", "bar_b2", [7.95, 1.75, -4.0], [10.2, 1.2, -7.4], 74, 40., blur=.012, depth=8., expose=[[0, .8], [1, .8]])
s("Barber", "bar_c", [10.2, 1.5, -6.0], [11.2, 1.05, -6.6], 50, 40., expose=[[0, .8], [1, .8]])
s("Barber", "bar_d", [9.25, 4.6, -5.75], [10.02, 3.72, -4.8], 56, 40.)
s("Barber", "bar_e", [7.9, 4.7, -8.9], [10.2, 3.7, -5.2], 70, 40., blur=.012, depth=8.)
# 인쇄소 (앞 x 36.4~40.9 + 15.8)
front("Press", "pre_a", 38.65, False, 2.9)
s("Press", "pre_b", [39.75, 1.8, 4.95], [38.0, 1.15, 8.0], 74, 40., blur=.012, depth=8.)
s("Press", "pre_b2", [39.6, 1.8, 10.3], [38.1, 1.15, 6.2], 74, 40., blur=.012, depth=8.)
s("Press", "pre_c", [38.75, 1.6, 4.95], [37.65, 1.2, 5.6], 54, 41.)
s("Press", "pre_d", [37.9, 1.55, 8.1], [36.6, 1.4, 8.8], 50, 40.)
s("Press", "pre_e", [38.9, 4.55, 6.3], [38.5, 3.72, 4.7], 54, 40.)

# 나머지 가게의 정면
for shop, name, x, north, y, fov in [("Umbrella","umb",-24.6,True,3.3,40),("Bag","bag",-8.1,False,3.0,36),("Book","boo",14.,True,3.1,36),("Butcher","but",41.,True,3.1,36),("Camera","cam",34.4,False,3.0,35),
    ("Clock","clo",2.4,False,3.1,36),("Curio","cur",28.9,False,3.1,37),("Dagashi","dag",11.9,False,2.9,34),("Flower","flo",-14.1,False,2.9,34),("Goldfish","gol",29.75,True,2.8,33),("Record","rec",19.5,True,2.9,35),
    ("Sake","sak",-2.1,False,3.1,36),("Shoe","sho",22.9,False,3.1,36),("Skewer","ske",17.65,False,3.3,38),("Studio","stu",35.5,True,3.3,38),("Tailor","tlr",-22.1,False,2.9,34),("Tea","tea",24.75,True,3.0,35),
    ("Toy","toy",-1.25,True,3.2,37),("Arcade","arc",-7.,True,3.2,37)]: front(shop, name + "_a", x, north, y, fov)

# 우산 공방, 음반 가게
s("Umbrella", "umb_b", [-27.95, 1.85, -9.45], [-23.3, 1.05, -5.3], 76, 40., blur=.012, depth=8.)
s("Umbrella", "umb_e", [-28.1, 4.95, -9.45], [-23.3, 4.15, -5.35], 76, 40., blur=.012, depth=8.)
s("Record", "rec_c", [19.5, 1.06, -6.3], [19.35, .68, -4.7], 52, 40.)
s("Record", "rec_d", [21.35, 1.06, -5.6], [21.1, .55, -7.9], 52, 40.)
s("Umbrella", "umb_c", [-24.23, 4.7, -8.5], [-22.7, 3.85, -5.0], 52, 40.)
s("Umbrella", "umb_d", [-25.0, 1.6, -5.6], [-25.9, .95, -8.4], 52, 40.)
s("Record", "rec_b", [17.0, 1.85, -10.0], [20.4, 1.05, -5.5], 76, 40., blur=.012, depth=8.)

s("Tea", "tea_b2", [26.56, 1.85, -4.2], [24.75, 1.05, -9.84], 72, 40.0, blur=0.012, depth=8.0)
s("Tea", "tea_c", [25.8, 1.5, -11.0], [24.2, 0.9, -8.6], 52, 40.0)
s("Tea", "tea_d", [26.05, 1.6, -4.65], [23.9, 1.25, -5.9], 52, 40.0)
s("Toy", "toy_b", [1.1, 1.85, -4.2], [-2.19, 1.05, -7.97], 76, 40.0, blur=0.012, depth=8.0)
s("Toy", "toy_c", [1.1, 4.8, -4.05], [-2.19, 4.0, -7.97], 76, 40.0, blur=0.012, depth=8.0)
s("Toy", "toy_d", [0.35, 1.6, -6.6], [-0.9, 1.15, -6.2], 52, 40.0)
s("Clock", "clo_b", [3.97, 1.85, 9.7], [1.73, 1.05, 5.97], 76, 40.0, blur=0.012, depth=8.0)
s("Clock", "clo_c", [2.4, 1.5, 7.95], [2.4, 1.0, 9.3], 52, 40.0)
s("Clock", "clo_d", [2.05, 1.6, 8.0], [2.5, 2.2, 4.3], 52, 40.0)
s("Sake", "sak_b", [-3.1, 1.6, 5.5], [-1.5, 1.3, 7.4], 52, 40.0)
s("Sake", "sak_c", [-2.7, 1.55, 8.2], [-1.7, 1.15, 9.4], 52, 40.0)
s("Sake", "sak_d", [-3.05, 1.58, 8.3], [-1.5, 1.6, 4.3], 52, 40.0)
s("Shoe", "sho_b", [21.5, 1.6, 5.1], [23.5, 1.2, 7.4], 52, 40.0)
s("Shoe", "sho_c", [21.5, 4.6, 10.5], [24.7, 4.4, 9.4], 52, 40.0)
s("Shoe", "sho_d", [22.05, 4.6, 8.6], [23.9, 3.9, 9.2], 52, 40.0)
s("Goldfish", "gol_b", [31.55, 1.85, -4.25], [28.2, 1.12, -7.9], 68, 40.0, expose=[[0, 1.3], [1, 1.3]], blur=0.012, depth=8.0)
s("Goldfish", "gol_c", [30.9, 1.75, -4.2], [29.75, 1.0, -5.75], 64, 40.0, expose=[[0, 1.2], [1, 1.2]])
s("Goldfish", "gol_d", [29.5, 1.45, -8.55], [29.4, 1.25, -9.7], 52, 40.0)
s("Studio", "stu_b", [32.93, 1.85, -4.2], [36.52, 1.05, -8.04], 76, 40.0, blur=0.012, depth=8.0)
s("Studio", "stu_c", [38.07, 4.85, -9.45], [34.48, 4.05, -5.33], 76, 40.0, blur=0.012, depth=8.0)
s("Studio", "stu_d", [32.93, 4.85, -9.45], [36.52, 4.05, -5.33], 76, 40.0, blur=0.012, depth=8.0)
s("Studio", "stx_b", [37.26, 4.6, -4.9], [34.4, 4.5, -7.4], 52, 40.0)
s("Butcher", "but_b", [39.52, 1.6, -4.5], [41.4, 1.2, -6.2], 52, 40.0)
s("Butcher", "but_c", [39.4, 4.55, -9.14], [41.6, 4.0, -7.4], 52, 40.0)
s("Butcher", "but_d", [41.49, 4.55, -7.3], [42.7, 3.8, -6.0], 52, 40.0)
s("Toy", "toy_e", [.9, 4.8, -4.5], [-.95, 3.72, -6.6], 58, 40., blur=.012, depth=6., expose=[[0, 1.35], [1, 1.35]])
s("Toy", "toy_f", [.55, 4.3, -4.7], [-1.1, 3.82, -6.9], 52, 40., blur=.012, depth=6., expose=[[0, 1.35], [1, 1.35]])
front("Butcher", "but_a", 41., True, 3.1, 36, expose=[[0, 1.4], [1, 1.4]])
# 음악다방은 뒷골목 2층
s("Uta", "uta_a", [-19.8, 1.7, 15.5], [-17.0, 3.5, 23.0], 58, 40., out=True, crowd={"seed": 11, "n": 40, "want": [0, 1, 2], "long": 2.}, expose=[[0, 1.6], [1, 1.6]])
s("Uta", "uta_e", [-20.1, 1.2, 21.8], [-17.6, 1.9, 25.2], 58, 40., out=True, expose=[[0, 1.4], [1, 1.4]])
s("Uta", "uta_b", [-16.75, 4.3, 22.0], [-11.29, 3.85, 23.05], 62, 40., blur=.012, depth=8., expose=[[0, 1.8], [1, 1.8]])
s("Uta", "uta_c", [-15.31, 4.3, 22.16], [-16.56, 3.7, 23.8], 56, 40., blur=.012, depth=6., expose=[[0, 1.6], [1, 1.6]])
s("Uta", "uta_d", [-16.39, 4.3, 21.96], [-13.72, 3.9, 20.98], 50, 40., blur=.012, depth=6., expose=[[0, 1.8], [1, 1.8]])
s("Book", "boo_b", [11.85, 1.85, -4.2], [14.88, 1.05, -7.94], 76, 40.0, blur=0.012, depth=8.0)
s("Book", "boo_c", [13.4, 4.7, -13.95], [15.6, 3.2, -12.0], 52, 40.0)
s("Book", "boo_d", [13.7, 1.6, -10.15], [13.95, 1.9, -12.4], 52, 40.0)
s("Flower", "flo_b", [-14.92, 1.6, 7.6], [-13.6, 1.1, 9.8], 52, 40.0, expose=[[0, 0.95], [1, 0.95]])
s("Flower", "flo_c", [-14.92, 1.6, 6.5], [-12.6, 1.2, 7.4], 52, 40.0, expose=[[0, 0.95], [1, 0.95]])
s("Flower", "flo_d", [-12.09, 1.85, 5.0], [-14.93, 1.05, 8.81], 76, 40.0, blur=0.012, depth=8.0, expose=[[0, 0.95], [1, 0.95]])
s("Dagashi", "dag_b", [14.47, 1.85, 5.0], [10.88, 1.05, 7.08], 76, 40.0, blur=0.012, depth=8.0, expose=[[0, 1.25], [1, 1.25]])
s("Dagashi", "dag_c", [10.6, 1.6, 5.7], [12.3, 0.8, 6.2], 52, 40.0, expose=[[0, 1.25], [1, 1.25]])
s("Dagashi", "dag_d", [13.1, 1.6, 5.05], [14.2, 1.25, 6.6], 52, 40.0, expose=[[0, 1.25], [1, 1.25]])
s("Bag", "bag_b", [-11.05, 1.85, 11.8], [-6.95, 1.05, 6.6], 76, 40.0, blur=0.012, depth=8.0, expose=[[0, 1.25], [1, 1.25]])
s("Bag", "bag_c", [-8.2, 1.55, 9.8], [-9.9, 0.95, 10.9], 52, 40.0, expose=[[0, 1.25], [1, 1.25]])
s("Bag", "bag_d", [-9.9, 1.6, 6.9], [-11.3, 1.35, 8.0], 52, 40.0, expose=[[0, 1.25], [1, 1.25]])
s("Skewer", "ske_b", [19.98, 1.85, 5.0], [16.71, 1.05, 8.74], 76, 40.0, blur=0.012, depth=8.0, expose=[[0, 1.25], [1, 1.25]])
s("Skewer", "ske_c", [17.18, 4.55, 9.8], [17.75, 4.0, 5.6], 52, 40.0)
s("Skewer", "ske_d", [19.1, 4.55, 6.75], [19.0, 3.85, 5.0], 52, 40.0)
s("Camera", "cam_b", [34.2, 2.15, 9.35], [35.4, 0.3, 5.6], 52, 40.0)
s("Camera", "cam_c", [33.75, 0.7, 7.2], [36.0, 0.6, 8.0], 52, 40.0)
s("Camera", "cam_d", [34.55, 2.15, 10.4], [36.0, 1.5, 10.9], 52, 40.0)
s("Curio", "cur_b", [25.87, 1.85, 5.0], [30.08, 1.05, 9.92], 76, 40.0, blur=0.012, depth=8.0, expose=[[0, 1.25], [1, 1.25]])
s("Curio", "cur_c", [30.6, 1.6, 8.42], [28.0, 1.35, 9.2], 52, 40.0, expose=[[0, 1.25], [1, 1.25]])
s("Curio", "cur_d", [29.24, 4.65, 11.45], [29.4, 4.5, 7.0], 52, 40.0, expose=[[0, 1.25], [1, 1.25]])
s("Tailor", "tlr_b", [-21.26, 1.6, 5.2], [-21.7, 1.35, 8.5], 52, 40.0)
s("Tailor", "tlr_c", [-21.25, 1.6, 6.3], [-22.7, 1.1, 6.9], 52, 40.0)
s("Tailor", "tlr_d", [-21.25, 1.6, 8.4], [-21.7, 1.4, 10.8], 52, 40.0)
s("Arcade", "arc_b", [-5.45, 1.6, -6.6], [-4.3, 1.3, -5.9], 52, 40.0, expose=[[0, 1.5], [1, 1.5]])
s("Arcade", "arc_c", [-7.15, 1.6, -4.2], [-8.1, 0.8, -5.6], 52, 40.0, expose=[[0, 1.5], [1, 1.5]])
s("Arcade", "arc_d", [-4.4, 4.85, -9.35], [-8.03, 4.05, -5.3], 76, 40.0, blur=0.012, depth=8.0, expose=[[0, 1.5], [1, 1.5]])
def cut(shop, eye, at, fov, clock, kw):
    kw = dict(kw); dx = DX.get(shop, 0.); d = math.dist(eye, at); out = kw.pop("out", False); m = lambda p: [round(p[0] + dx, 3), *p[1:]]
    c = {"like": "one", "slice": [[0, 12.], [1, 12.]], "norain": True, "cast": [], "fov": fov, "zoom": [[0, fov], [1, fov]], "glide": True, "take": [[0, m(eye), m(at)], [1, m(eye), m(at)]], "focus": round(d, 2), "depth": round(max(.7, d * 1.1), 2), "blur": .03, "near": [[0, .05], [1, .05]], "clock": clock}
    if out: c |= {"crowd": {"seed": 5, "n": 90, "want": [0, 4, 10], "long": 2.}, "depth": 9., "blur": .015}
    else: c |= {"empty": True, "still": True}
    return c | {"settle": SETTLE} | kw
FILMS = {}
def smooth(ks, t):
    """열쇠 사이를 되튀지 않게 잇는다(단조 세제곱)"""
    if t <= ks[0][0]: return ks[0][1]
    if t >= ks[-1][0]: return ks[-1][1]
    i = max(k for k in range(len(ks) - 1) if ks[k][0] <= t); g = lambda j: (ks[j + 1][1] - ks[j][1]) / (ks[j + 1][0] - ks[j][0])
    def m(j):
        if j in (0, len(ks) - 1): return 0.
        a, b = g(j - 1), g(j); return 0. if a * b <= 0 else 2 * a * b / (a + b)
    h = ks[i + 1][0] - ks[i][0]; u = (t - ks[i][0]) / h; a, b = ks[i][1], ks[i + 1][1]
    return (2*u**3 - 3*u*u + 1) * a + (u**3 - 2*u*u + u) * h * m(i) + (3*u*u - 2*u**3) * b + (u**3 - u*u) * h * m(i + 1)
def film(shop, name, keys, north=False, **kw):
    """가게별 영상: 맞은편 집 속에서 정면을 보고(near 로 그 집을 잘라 냄) 문으로 들어가 안쪽까지 끊지 않고. keys 는 [때, [눈], [볼 곳], 화각]"""
    dx = DX.get(shop, 0.); long = keys[-1][0]; T = [round(k * .2, 2) for k in range(int(long * 5 + .5) + 1)]
    at = lambda n, a, k: round(smooth([[q[0], q[n][a]] for q in keys], k), 3)
    take = [[k, [round(at(1, 0, k) + dx, 3), at(1, 1, k), at(1, 2, k)], [round(at(2, 0, k) + dx, 3), at(2, 1, k), at(2, 2, k)]] for k in T]
    edge = (lambda z: z - 1.5) if north else (lambda z: -.9 - z)      # 길 가운데부터 보이게
    FILMS[name] = {"like": "one", "slice": [[0, 12.], [1, 12.]], "norain": True, "cast": [], "inside": True, "glide": True, "fov": keys[0][3], "zoom": [[k, round(smooth([[q[0], q[3]] for q in keys], k), 2)] for k in T], "take": take,
        "near": [[k, round(max(.05, edge(e[2])), 3)] for k, e, _ in take], "clock": 40., "focus": 6., "depth": 20., "blur": .004, "crowd": {"seed": 5, "n": 90, "want": [0, 4, 10], "long": long}, "clear": [-3.6, 4.3, 3.4]} | kw
film("Ramen", "f_ram", [[0, [-26.75, 3.0, -8.2], [-26.75, 3.2, 4.2], 35.5], [1.6, [-26.75, 3.0, -8.0], [-26.75, 3.2, 4.2], 35.5], [4.4, [-26.86, 1.75, .6], [-26.85, 2.0, 5.2], 52], [6.2, [-26.85, 1.6, 4.5], [-26.7, 1.5, 8.6], 60],
[7.9, [-26.72, 1.62, 5.15], [-26.0, 1.42, 8.0], 60], [10.3, [-26.0, 1.52, 4.64], [-24.98, 1.35, 5.75], 55], [12., [-25.95, 1.5, 4.62], [-24.95, 1.34, 5.75], 52]])
def gif(shop, name, x, north, y, fov, long=8., **kw):
    """제자리에서 도는 짧은 GIF: 카메라를 고정하고 가게 앞만 가까이. 지나가는 사람은 빼서 처음과 끝이 이어지게"""
    x += DX.get(shop, 0.); e, w, n = ([x, 2.0, 8.9], -3.4, 7.6) if north else ([x, 2.0, -8.2], 4.2, 7.3)
    FILMS[name] = {"like": "one", "slice": [[0, 12.], [1, 12.]], "norain": True, "cast": [], "empty": True, "glide": True, "fov": fov, "zoom": [[0, fov], [1, fov]], "take": [[0, e, [x, y, w]], [long, e, [x, y, w]]], "near": [[0, n], [1, n]], "clock": 40., "focus": 12.3, "depth": 20., "blur": .004, "settle": 3} | kw
gif("Ramen", "g_ram", -26.95, False, 1.95, 20)
gif("Taiyaki", "g_tai", -18.45, True, 1.72, 16.6)
gif("Goldfish", "g_gol", 29.75, True, 1.72, 17.5, expose=[[0, 1.3], [1, 1.3]])
FILMS["g_gol2"] = cut(*S["gol_d"]) | {"take": [[k, *cut(*S["gol_d"])["take"][0][1:]] for k in (0, 8.)]}      # 큰 어항. 정면 뒤에 붙인다
# 그 가게 건물만 꽉 차게: 왼쪽·오른쪽 x, 아래·위 높이. 눈높이를 한가운데에 두어 기둥이 기울지 않는다. 찍을 크기는 SIZE
SIZE = {}
def only(shop, name, x0, x1, y0, y1, north, eye=None, **kw):
    y = (y0 + y1) / 2; gif(shop, name, (x0 + x1) / 2, north, y, round(2 * math.degrees(math.atan((y1 - y0) / 2 / (12.3 if north else 12.4))), 2), **kw)
    FILMS[name]["hop"] = 2
    for k in FILMS[name]["take"]: k[1] = [k[1][0], eye or y, k[1][2]]      # eye: 처마에 안이 가리는 집은 눈을 조금 낮춘다
    w = (x1 - x0) / (y1 - y0); h = min(1080, 1280 / w); SIZE[name] = (round(h * w / 2) * 2, round(h / 2) * 2)      # X 의 GIF 는 1280x1080 까지
only("Ramen", "h_ram", -30.3, -23.6, -.35, 7.35, False, 2.3)
only("Taiyaki", "h_tai", -20.65, -16.15, -.3, 6.3, True)
only("Taiyaki", "h_tai1", -20.65, -16.57, -.25, 3.35, True)      # 2층은 허전해서 1층만(사용자)
only("Goldfish", "h_gol", 26.6, 32.9, -.35, 5.95, True, expose=[[0, 1.3], [1, 1.3]])
only("Goldfish", "h_gol1", 26.74, 32.78, -.3, 3.65, True, expose=[[0, 1.3], [1, 1.3]])      # 지붕 위도 빼고
# 나머지 가게. x 는 옮긴 뒤의 게임 좌표. 2층을 쓰거나 2층까지 봐야 예쁜 집만 높게, 아니면 간판까지만(사용자)
for shop, name, x0, x1, y1, north in [("Pharmacy", "pha", 1.35, 6.35, 6.3, True), ("Oden", "ode", 4.35, 8.95, 6.8, False), ("Barber", "bar", 6.45, 11.35, 6.3, True), ("Press", "pre", 52.35, 56.6, 6.35, False),
        ("Umbrella", "umb", -28.85, -20.5, 6.5, True), ("Bag", "bag", -11.4, -4.65, 6.5, False), ("Book", "boo", 11.5, 16.3, 6.5, True), ("Butcher", "but", 48.5, 53.75, 6.2, True), ("Camera", "cam", 27.1, 31.4, 5.3, False),
        ("Clock", "clo", .35, 4.5, 6.7, False), ("Curio", "cur", 45.3, 52.25, 6.4, False), ("Dagashi", "dag", 8.8, 14.85, 4.75, False), ("Flower", "flo", -16.7, -11.5, 4.5, False), ("Record", "rec", 16.5, 22.4, 4.55, True),
        ("Sake", "sak", -4.35, .2, 6.5, False), ("Shoe", "sho", 20.45, 25.2, 6.4, False), ("Skewer", "ske", 14.9, 20.5, 6.7, False), ("Studio", "stu", 35.5, 41.4, 5.8, True), ("Tailor", "tlr", -23.55, -20.45, 4.7, False),
        ("Tea", "tea", 22., 26.85, 5.45, True), ("Toy", "toy", -4.2, 1.7, 7.05, True), ("Arcade", "arc", -9.85, -4.1, 6.35, True)]:
    dx = DX.get(shop, 0.); e = S[name + "_a"][5].get("expose"); only(shop, "h_" + name, x0 - dx, x1 - dx, -.3, y1, north, None if y1 < 5 else 2.5, **({"expose": e} if e else {}))
FILMS["h_toy"]["clock"] = 38.1      # 둥근 창에 장난감 기차가 처음부터 끝까지 한 번 지나가게(0~180장)
# 음악다방은 뒷골목에서 서쪽을 보는 집이라 맞은편 집 속에서 동쪽으로 본다
def side(shop, name, z0, z1, y0, y1, eye, wall, near, **kw):
    gif(shop, name, 0, True, 0, round(2 * math.degrees(math.atan((y1 - y0) / 2 / (wall - eye))), 2), **kw); y, z = (y0 + y1) / 2, (z0 + z1) / 2
    FILMS[name] |= {"hop": 2, "take": [[k, [eye, y, z], [wall, y, z]] for k in (0, 8.)], "near": [[0, near], [1, near]]}; w = (z1 - z0) / (y1 - y0); h = min(1080, 1280 / w); SIZE[name] = (round(h * w / 2) * 2, round(h / 2) * 2)
side("Uta", "h_uta", 19., 26.4, -1.15, 6.75, -29.5, -17.6, 9.4, expose=[[0, 2.1], [1, 2.1]])
if __name__ == "__main__":
    (Path(__file__).resolve().parents[2] / "game/pixel/edit_stills.json").write_text(json.dumps({"cuts": {k: cut(*v) for k, v in S.items()} | FILMS}, ensure_ascii=False))
    import sys; print(" ".join(f"{k}:0" for k, v in S.items() if any(k.startswith(a) for a in sys.argv[1:])))
