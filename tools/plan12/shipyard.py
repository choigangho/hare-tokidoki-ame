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
