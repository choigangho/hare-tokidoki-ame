"""연락선 동쪽, 맞은편 섬 안벽의 작은 수리장. 좌표는 Godot m."""
import numpy as np
from harbor import UP, STEEL, CREAM, GLASS, blocks_mesh

X = np.array([1., 0., 0.])
Z = np.array([0., 0., 1.])
PAINT = [.89, .32, .18]
HULL = [.14, .23, .28]
WHITE = [.98, .95, .84]


def repair_yard(mesh):
    boxes = []

    def box(x, y, z, w, h, d, tint):
        boxes.append([[x, y, z], X*w, UP*h, Z*d, tint])

    def beam(a, b, w, color, depth=None):
        a, b = np.asarray(a), np.asarray(b)
        axis = b-a
        out = np.cross(axis, Z if abs(axis[2]) < .9*np.linalg.norm(axis) else X)
        out /= np.linalg.norm(out)
        boxes.append([.5*(a+b), out*w, axis, np.cross(out, axis)*(depth or w)/np.linalg.norm(axis), color])

    # 부두 앞면은 수면 아래까지 내리고 뒤쪽만 섬의 낮은 지형과 겹친다.
    box(346, .65, 289.8, 59, 3.7, 23, [.46, .45, .41])
    box(346, 2.53, 289.8, 59.2, .26, 23.4, [.67, .64, .56])
    box(386, -.15, 278, 26, 2.5, 24, [.49, .48, .43])
    box(386, 1.1, 278, 26.3, .14, 24.3, [.66, .63, .57])
    for x in range(375, 399, 5):
        box(x, .58, 265.85, .68, 1.25, .48, STEEL)
    for x in range(319, 376, 6):
        box(x, 1.25, 278, .87, 2.5, .54, HULL)
    for z in [280, 288]:
        box(346, 2.77, z, 56, .25, .36, STEEL)

    # 레일을 가로지르는 다리 위에 회전대, 운전실, 뒤쪽 평형추를 놓는다.
    for side in [-1, 1]:
        for front in [-1, 1]:
            foot = np.array([359+side*5, 3.1, 284+front*4])
            box(*foot, 3.1, 1.3, 1.45, STEEL)
            beam(foot, [359+side*2.6, 15, 284+front*2.3], 1.55, PAINT)
        box(359, 10, 284+side*3, 8, 1, 1, PAINT)
    box(359, 15, 284, 9, 2.2, 8, STEEL)
    box(361, 18, 285, 13, 4.1, 7, PAINT)
    box(366, 18, 286, 5, 4.9, 7.2, HULL)
    box(356, 19, 280, 4.4, 4, 3.7, WHITE)
    box(356, 19.6, 279.9, 4.5, 1.65, 3.85, GLASS)
    peak = np.array([361., 33., 285.])
    root = np.array([355., 20., 283.])
    tip = np.array([327., 43., 268.])
    for sign in [-1, 1]:
        beam(root+sign*Z*2, peak, .85, PAINT)
        beam(peak, [366, 20, 285+sign*2], .48, STEEL)
        beam(peak+sign*Z*.6, tip+UP*2, .27, HULL)
    for i in range(10):
        a, b = root+(tip-root)*i/10, root+(tip-root)*(i+1)/10
        tone = WHITE if i in [3, 4, 8, 9] else PAINT
        for sign in [-1, 1]:
            beam(a+sign*Z, b+sign*Z, .58, tone)
            beam(a+sign*Z, b+UP*2.6, .4, tone)
            beam(a+sign*Z, a+UP*2.6, .38, tone)
        beam(a+UP*2.6, b+UP*2.6, .69, tone)
    beam(tip, tip+UP*2.6, .87, WHITE)
    beam(tip, tip-UP*22, .24, HULL)
    box(327, 20, 268, 1.1, 2, 1.1, PAINT)

    # 두 동의 낮은 박공지붕 작업장. 물가 쪽 문은 한 칸만 열어 둔다.
    for x in [340, 353]:
        box(x, 6.1, 301, 12.8, 9, 19, [.72, .78, .76])
        for side in [-1, 1]:
            beam([x, 12.6, 301], [x+6.8*side, 10.6, 301], .59, STEEL, 20)
            box(x+side*3, 8, 291.43, 5.3, 1.6, .21, GLASS)
        box(x, 11.15, 301, 8.6, 1.12, 19, [.68, .72, .69])
        box(x, 5, 291.38, 8, 4.6, .3, HULL if x == 340 else STEEL)

    # 54 m 선체. 뱃머리로 갈수록 폭을 줄이고 갑판을 올린다.
    sections = [(315, 1.1, 6.9), (321, 4.6, 5.8), (329, 5.35, 5.1),
                (361, 5.35, 5.1), (369, 4.4, 5.1)]
    points, colors, faces = [], [], []
    for x, width, top in sections:
        for y, scale, color in [(-.8,.76,PAINT), (1.2,.94,PAINT), (1.23,.94,HULL),
                                (top-.45,1,HULL), (top-.42,1,WHITE), (top,1,WHITE)]:
            for s in [-1, 1]:
                points.append([x, y, 271+s*width*scale])
                colors.append(color)
    def quad(a,b,c,d):
        faces.extend([[a,b,c], [a,c,d]])
    for k in range(len(sections)-1):
        a = 12*k
        for i in range(a,a+10,2):
            quad(i,i+2,i+14,i+12)
            quad(i+1,i+13,i+15,i+3)
        quad(a+10,a+11,a+23,a+22)
    for i in range(0,10,2):
        quad(i,i+1,i+3,i+2)
        quad(i+48,i+50,i+51,i+49)
    mesh(np.array(points),np.array(faces),np.array(colors),np.tile([3.,0.],(len(points),1)))
    for x in [329, 335, 346, 357]:
        box(x, 4.3, 265.75, .76, .56, .42, STEEL)
    for x in [330, 341, 352]:
        box(x, 5.66, 271, 10, 1.2, 8.4, [.45,.39,.32])
    box(362, 7.2, 271, 9.2, 4.4, 9.3, WHITE)
    box(361, 10.6, 271, 7.8, 2.6, 10.3, WHITE)
    box(361, 11, 271, 7.9, 1.17, 10.4, HULL)
    box(361, 12, 271, 8.8, .48, 10.9, WHITE)
    for x in range(359,367,2):
        box(x, 8, 271, 1.1, 1.2, 9.42, GLASS)
    box(366, 10.7, 271, 2.35, 4.2, 3.3, PAINT)
    box(366, 13, 271, 2.4, .97, 3.35, HULL)
    box(360, 15, 271, .38, 6.1, .38, WHITE)
    box(360, 16.5, 271, 3.75, .34, .37, WHITE)
    box(320, 9, 271, .28, 6.4, .28, STEEL)
    for x, end in [(319,317), (367,374)]:
        beam([x,5.3,275], [end,2.9,278.6], .21, HULL)
    blocks_mesh(mesh, boxes)


# 내항의 낮은 빈 땅에 놓는 창작 작업장. 동쪽 좌표, 남쪽 좌표, 폭, 깊이, 바닥, 처마, 용마루.
SHEDS = np.array([
    [439, 289, 19, 39, 5.4, 15, 18.1],
    [460, 286, 21, 45, 5.9, 15, 18.1],
    [516, 213, 14, 38, 4.1, 12, 14.2],
    [531, 217, 15, 34, 3.9, 10, 12.4],
])
RACK = [489, 283, 24, 46, 6.2, 23, 25.]
WORKS = np.vstack([SHEDS, RACK])


def clear_aprons(points):
    """수관 반경만큼 작업장 밖에 남긴다. 입력은 동쪽·북쪽 좌표."""
    keep = np.ones(len(points), bool)
    for x, z, w, d, *_ in WORKS:
        keep &= (abs(points[:, 0]-x)>w/2+7) | (abs(points[:, 1]+z)>d/2+7)
    keep &= (abs(points[:, 0]-514)>11) | (abs(points[:, 1]+259)>11)
    return keep


def workshops(mesh):
    boxes = []
    galvanized = [.57, .64, .65]
    zinc = [.38, .47, .51]
    oxide = [.67, .29, .19]

    def box(x, y, z, w, h, d, color):
        boxes.append([[x, y, z], X*w, UP*h, Z*d, color])

    def brace(a, b, size, color):
        a, b = np.array(a), np.array(b)
        axis = b-a
        ortho = np.cross(axis, UP)
        ortho /= np.linalg.norm(ortho)
        boxes.append([(a+b)*.5, ortho*size, axis, np.cross(ortho, axis)*size/np.linalg.norm(axis), color])

    # 안벽 밖에 남은 지도상의 작은 집은 갓돌이 있는 접안대로 본섬에 잇는다.
    box(430, .04, 238, 20, 2.22, 32, [.42,.43,.42])
    box(430, 1.19, 238, 20.5, .19, 32.6, [.69,.66,.61])
    for a in range(422, 440, 4):
        box(a, .58, 221.66, .62, 1.24, .64, HULL)

    relief = []
    for j, (x, z, w, d, floor, eave, top) in enumerate(SHEDS):
        wall = [galvanized, [.78, .76, .69], [.65, .74, .73], [.81, .71, .57]][j]
        roof = [zinc, zinc, [.31, .48, .5], oxide][j]
        box(x, floor/2, z, w+.7, floor, d+.7, STEEL)
        box(x, (eave+floor)/2, z, w, eave-floor, d, wall)
        # 장변의 연속 띠창과 처마. 채광창은 지붕 기울기에 맞춘다.
        for sign in (-1, 1):
            edge = x+sign*w*.5
            box(edge, eave-2.4, z, .29, 1.55, d-.7, GLASS)
            for b in np.arange(z-d/2+2, z+d/2, 5):
                box(edge, eave-2.4, b, .48, 1.7, .43, wall)
            slope = X*(w/2+.43)-UP*sign*(top-eave)
            center = np.array([x+sign*w*.25, (eave+top)*.5, z])
            boxes.append([center, slope, UP*.49, Z*(d+1.1), roof])
            for b in np.arange(-d/2+4, d/2-1, 8):
                boxes.append([center+UP*.27+Z*b, slope*.61, UP*.12, Z*1.95, [.78,.85,.85]])
            for end in (-1, 1):
                boxes.append([center-UP*(top-eave)*.5+Z*end*(d/2-.21),
                              slope*.96, UP*(top-eave), Z*.42, wall])
        box(x, top+.17, z, 1.1, .58, d+1.2, STEEL)
        front = z-d/2
        # 경사면 위 문턱에서 포장까지 이어지는 콘크리트 진입판.
        run = [12.,12.,10.,10.][j]
        ramp = Z*run+UP*(floor-.84)
        boxes.append([[x, (floor+.84)/2-.17, front-run/2], X*(w*.78), UP*.42, ramp, [.58,.56,.51]])
        for sign in [-1,1]:
            boxes.append([[x+sign*w*.38, (floor+.84)/2-1.37, front-run/2],
                          X*.37, UP*2.79, ramp, STEEL])
        opening = eave-floor-2.1
        box(x, floor+opening/2, front, w*.69, opening, .46, HULL if j%2==0 else zinc)
        box(x, eave-1.95, front-.58, w*.83, .44, 1.64, roof)
        for a in (-.46, .46):
            box(x+w*a, (floor+eave)/2, front, .88, eave-floor, .85, STEEL)
        for b in np.linspace(front,z+d/2,7):
            for a in [-w*.35,0,w*.35]:
                relief.append([x+a,top if a==0 else eave,b])
    # 부두 작업등과 자재 더미. 수로 쪽은 작은 창고 사이로 시야를 비워 둔다.
    for a,b,base in [(412,284,3.1),(476,234,2.5),(541,186,1.6),(503,306,4.8)]:
        box(a, base+7.4, b, .56, 18.8, .56, STEEL)
        box(a, base+16, b, 3.96, .47, .6, STEEL)
        for offset in [-1.43,0,1.43]:
            box(a+offset, base+16.68, b, 1.21, 1., .82, CREAM)
    for a,b,base in [(414,279,3.13),(483,225,2.72),(491,230,3.14),(511,259,5.04)]:
        for j in range(3):
            box(a+j*2.68, base/2, b, 2.68, base, 7, STEEL)
            box(a+j*2.68, base+1.28, b, 2.55, 2.56, 6.2, [oxide, zinc, galvanized][j])
        box(a, base+3.84, b, 2.55, 2.56, 6.2, galvanized)
    # 선대 양쪽 레일 위를 가로지르는 주황색 문형 크레인. 그 아래는 수리 중인 어선.
    x,z,w,d,floor,high,top = RACK
    box(x, floor*.5, z, w, floor, d, [.48,.48,.43])
    for sign in (-1, 1):
        side = x+sign*10
        box(side, floor+.14, z, .69, .32, d, STEEL)
        for end in (-1, 1):
            foot = [side, floor+.7, z+end*5]
            box(*foot, 1.76, 1.24, 3., HULL)
            brace(foot, [x+sign*8, high, z+end*1.2], 1.21, PAINT)
        box(x+sign*9.6, floor+4, z, 1., .91, 9.5, oxide)
        box(x, high, z+sign*1.45, 28, 2.06, 1.39, PAINT)
        for i in range(5):
            box(x-11+i*5.5, high, z+sign*2.18, 1.12, 1.78, .18, WHITE)
    box(x-4, high+1.54, z, 4.4, 1.21, 5, STEEL)
    box(x-8, high-1.63, z-2.2, 2.3, 2.6, 2.35, CREAM)
    box(x-8, high-1.52, z-2.3, 2.45, 1.35, 2.42, GLASS)
    for j in range(5):
        box(x, floor+.54, z-12+j*5, 8.5, 1.1, .88, STEEL)
    for j, (width, length) in enumerate([(2.1,3),(4.4,4),(6.6,5),(7.2,15)]):
        mid = z+[-14.5,-11,-6.5,3.5][j]
        box(x, floor+1.66, mid, width*.83, 1.36, length, oxide)
        box(x, floor+3, mid, width, 1.54, length, HULL)
        box(x, floor+3.85, mid, width+.11, .28, length, WHITE)
    box(x, floor+5.45, z, 5.8, 3, 7.8, WHITE)
    box(x, floor+6.31, z, 5.93, 1.02, 7.92, GLASS)
    box(x, floor+7.16, z, 6.27, .39, 8.15, zinc)
    for a in (-10,0,10):
        relief.append([x+a,top,z])
    blocks_mesh(mesh,boxes)
    return np.array(relief)
