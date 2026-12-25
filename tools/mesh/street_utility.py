"""낮은 함석집 문 옆 벽에 몰린 물건. 흰 가스 계량기, 붉은 소화기 통, 주물 가스 조정기."""
import numpy as np
from street_heater import note
from street_lib import paint, prop, supersample
from street_meter import font, outline, screw


@prop('gas_white', '흰 가스 계량기. 0.21×0.25 m, 깊이 0.14 m. 관 꽂는 자리는 x ±0.05, 벽에서 0.07 m. 벽면이 y=0, 몸통 아래 가운데가 원점. 관은 놓는 쪽에서 단다')
def _(p, far):
    s = 1 if far else 3; f = -.135; p.mat('case_paint', '#ffffff', .45, tex=paint('#c6c7c1', 4201, 256, streak=.10, dirt=.22, edge=.05)); p.mat('gap', '#6b6d69', .9); p.mat('zinc', '#94989a', .45, .6); p.mat('black', '#1b1d1e', .5)
    def face(d, k):
        d.rectangle([0, 0, 160 * k, 64 * k], fill='#b9bab4'); d.rounded_rectangle([12 * k, 14 * k, 148 * k, 48 * k], 4 * k, fill='#1d2122')
        for i, t in enumerate('04827'): d.text(((20 + 25 * i) * k, 17 * k), t, font=font(26 * k), fill='#aeb4ae')
    p.mat('count', '#ffffff', .3, tex=supersample((160, 64), face, 2))
    p.rbox('case_paint', -.105, .105, -.060, -.004, 0, .238, r=.018, seg=s); p.rbox('gap', -.102, .102, -.068, -.055, .004, .234, r=.014, seg=1); p.rbox('case_paint', -.105, .105, f, -.064, 0, .238, r=.020, seg=s)
    p.rbox('case_paint', -.030, .030, -.105, -.030, .228, .262, r=.007, seg=1 if far else 2)
    for x in (-.05, .05): p.lathe_at('case_paint', x, -.070, .222, [(.025, 0), (.025, .018), (.021, .022), (.021, .030)], 8 if far else 20); p.lathe_at('zinc', x, -.070, .250, [(.0205, 0), (.0215, .002), (.0215, .016), (.017, .019)], 6 if far else 8)
    # 계수기는 비스듬히 올려다보는 상자 안에 있다
    with p.at(.030, f + .006, .048, pitch=-14): p.rbox('case_paint', -.056, .056, -.030, .020, 0, .082, r=.008, seg=s); p.plate('count', 0, -.0306, .016, .092, .038)
    p.mat('tag', '#ffffff', .8, tex=note(4203), double=True)
    with p.at(-.062, f - .008, .160, roll=14): p.plate('tag', -.018, 0, -.148, .098, .138)
    if far: return
    with p.at(.030, f + .006, .048, pitch=-14):
        for z in (.012, .056): p.rbox('case_paint', -.050, .050, -.034, -.028, z, z + .003, r=.001, seg=1)
    with p.at(-.060, f + .002, .165, pitch=90): p.lathe('black', [(.014, 0), (.014, .008), (.010, .010), (.010, .022), (.008, .025), (.001, .025)], n=18, cap0=False)
    p.path('zinc', [(-.060, f - .012, .176), (-.066, f - .012, .182), (-.074, f - .010, .168)], .001, n=4, bend=.004)
    for x, z in ((-.090, .016), (.090, .016), (-.090, .220), (.090, .220), (.0, .185)): screw(p, 'zinc', x, f - .0004, z, .0042)
    p.rbox('case_paint', -.080, .080, f - .0016, f + .004, .150, .212, r=.0016, seg=1)
    for z in (.236, .249, .260): p.rbox('zinc', -.020, .020, -.108, -.028, z, z + .004, r=.001, seg=1)


@prop('extinguisher_case', '벽 선반에 세운 소화기 통. 폭 0.15 m, 높이 0.41 m, 깊이 0.13 m. 아래는 붉고 위는 비치는 검은 뚜껑. 벽면이 y=0, 바닥 가운데가 원점')
def _(p, far):
    s = 1 if far else 4; p.mat('red_paint', '#ffffff', .42, tex=paint('#ac564d', 4211, 256, streak=.10, dirt=.16, edge=.12)); p.mat('black', '#1c1d1e', .32); p.mat('smoke', '#4d5351', .16); p.mat('gap', '#141414', .9); p.mat('steel', '#a9adab', .35, .7)
    def words(d, k):
        d.rectangle([0, 0, 200 * k, 130 * k], fill='#d6d1bf'); d.rectangle([5 * k, 5 * k, 195 * k, 125 * k], outline='#8b8878', width=2 * k); d.text((22 * k, 14 * k), '消火器', font=font(50 * k), fill='#34312c'); d.line([(24 * k, 86 * k), (176 * k, 86 * k)], fill='#6d6a60', width=5 * k); d.line([(24 * k, 104 * k), (130 * k, 104 * k)], fill='#6d6a60', width=5 * k)
    p.mat('words', '#ffffff', .7, tex=supersample((200, 130), words, 2))
    p.rbox('red_paint', -.075, .075, -.130, 0, 0, .232, r=.016, seg=s); p.rbox('gap', -.070, .070, -.125, -.004, .222, .240, r=.012, seg=1)
    p.rbox('black', -.076, .076, -.131, 0, .236, .410, r=.026, seg=s); p.rbox('smoke', -.060, .060, -.1335, -.120, .246, .352, r=.006, seg=1 if far else 2); p.plate('words', 0, -.1306, .088, .102, .066)
    if far: return
    p.rbox('black', -.024, .024, -.142, -.126, .222, .250, r=.005, seg=2); p.rbox('gap', -.015, .015, -.1428, -.138, .227, .233, r=.001, seg=1)
    # 뚜껑 창 너머로 비치는 손잡이와 안전핀
    p.bar('steel', (-.036, -.1345, .322), (.030, -.1345, .334), .010, .002); p.bar('steel', (-.036, -.1345, .304), (.036, -.1345, .300), .008, .002); p.ring('steel', (.040, -.1345, .318), .008, .0012, axis='y', n=16, m=4)
    for x in (-1, 1): p.rbox('red_paint', x * .075 - .002, x * .075 + .002, -.100, -.030, .03, .20, r=.002, seg=1)


@prop('gas_cast', '잿빛 주물 가스 조정기. 폭 0.19 m, 높이 0.45 m, 깊이 0.14 m. 아래 몸통에 세로 골이 있고 테두리를 나사로 죈다. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far):
    s = 1 if far else 3; p.mat('cast_paint', '#ffffff', .62, .1, tex=paint('#9da29a', 4221, 256, streak=.16, dirt=.4, edge=.04)); p.mat('zinc', '#8b8e8c', .45, .6); p.mat('gap', '#3c3f3d', .9)
    # 아래로 갈수록 좁아지는 몸통과 앞의 세로 골
    k = 2 if far else 5
    def ring(z, w, a, b): return np.array([(x, y, z) for x, y in outline(-w, w, a, b, .022, .012, k)])
    p.loft('cast_paint', [ring(.018, .056, -.100, -.012), ring(.030, .066, -.112, -.010), ring(.085, .080, -.122, -.008), ring(.250, .086, -.126, -.006)])
    for x, w, h in ((-.056, .013, .055), (-.020, .010, .022), (.020, .010, .022), (.056, .013, .055)): p.rbox('cast_paint', x - w, x + w, -.140, -.085, h - .03, .246, r=.008, seg=1 if far else 3)
    p.rbox('cast_paint', -.097, .097, -.143, -.002, .246, .258, r=.004, seg=1); p.rbox('gap', -.094, .094, -.140, -.004, .256, .262, r=.002, seg=1); p.rbox('cast_paint', -.097, .097, -.143, -.002, .260, .272, r=.004, seg=1)
    # 위 몸통. 오른쪽 어깨가 한 단 낮다
    p.rbox('cast_paint', -.090, .092, -.118, -.008, .268, .336, r=.016, seg=s); p.rbox('cast_paint', -.058, .040, -.132, -.012, .270, .430, r=.018, seg=s)
    for x0, x1, z in ((-.092, -.050, .395), (.034, .078, .385)):
        p.seg('cast_paint', (x0, -.066, z), (x1, -.066, z), .021, n=8 if far else 18)
        if not far: e = x0 if x0 < 0 else x1; t = 1 if x0 < 0 else -1; p.seg('zinc', (e - t * .008, -.066, z), (e + t * .004, -.066, z), .025, n=6)
    p.lathe_at('zinc', -.008, -.066, .424, [(.020, 0), (.020, .014), (.013, .016), (.013, .034)], 6 if far else 14)
    if far: return
    for x in (-.084, -.034, .034, .084): p.cyl('zinc', x, -.134, .236, .284, .0042, n=6); p.cyl('zinc', x, -.134, .272, .279, .0075, n=6)
    for z in (.300, .322): p.rbox('cast_paint', -.046, .028, -.1345, -.128, z, z + .010, r=.002, seg=1)
    p.mat('plate', '#ffffff', .5, tex=note(4222)); p.plate('plate', -.009, -.1328, .356, .062, .040)
