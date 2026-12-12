"""스토리 원고(docs/story/CHAPTERS_v10.md·STORY_v10.md) → 게임이 읽는 장면 데이터 game10/data/story/story.json.

    python3 tools/ue/make_story.py

- 길: world_v10.json 의 main_route(3장, 한 줄 길 그대로)와 edges 최단 경로(다른 장). 좌표는 UE cm.
- 실내·굴·관통(indoor/tunnel/ustair/through, 학교 안)은 메시가 없어서 '장면 넘김'(암전 → 다음 자리)으로 이음.
- 대사는 원고의 한국어 원본만 씀. 원고에 없는 말은 최소로(세키네 독백 몇 줄, 다카노 한 줄).
- 시오리가 세상에 없다는 사실은 어디에도 글자로 쓰지 않음(CHAPTERS 0절).
"""
import json, math, os, heapq
import story_acts

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
D = json.load(open(os.path.join(ROOT, "docs/design/v10/world_v10.json")))
N = D["nodes"]
P = {p["id"]: p for p in D["paths"]}
WARP_KINDS = ("indoor", "tunnel", "ustair", "through")


def ue(p):
    return [round(p[0] * 100, 1), round(-p[1] * 100, 1), round(p[2] * 100, 1)]


def at(name_or_xyz):
    return ue(N[name_or_xyz] if isinstance(name_or_xyz, str) else name_or_xyz)


def is_warp(pid):
    if pid is None or pid not in P: return True                 # EXT:부실동 같은 건물 출입
    k = P[pid]["kind"]
    return k in WARP_KINDS or (k == "bridge" and pid.startswith("SCH"))


def slice_path(pid, a, b):
    """경로 pid 위에서 노드 a→b 사이 부분(설계 좌표 m). 노드를 선에 투영해 그 사이 꼭짓점만."""
    A, B = N[a], N[b]
    if pid not in P: return [A, B]
    pts = P[pid]["pts"]
    def proj(Q):                                   # (구간 번호 + t) 로 돌려줌
        best = (1e18, 0.0)
        for k in range(len(pts) - 1):
            p, q = pts[k], pts[k + 1]
            dx, dy = q[0] - p[0], q[1] - p[1]; L2 = dx * dx + dy * dy or 1e-9
            t = max(0.0, min(1.0, ((Q[0] - p[0]) * dx + (Q[1] - p[1]) * dy) / L2))
            d = (p[0] + dx * t - Q[0]) ** 2 + (p[1] + dy * t - Q[1]) ** 2
            if d < best[0]: best = (d, k + t)
        return best[1]
    ua, ub = proj(A), proj(B)
    if ua <= ub: mid = [pts[k] for k in range(len(pts)) if ua < k < ub]
    else: mid = [pts[k] for k in range(len(pts) - 1, -1, -1) if ub < k < ua]
    return [A] + mid + [B]


def legs_to_route(legs):
    """legs = [(a, b, pid)] → [[X,Y,Z,warp]] (warp=1 이면 앞 점에서 이 점까지 암전 이동). 1.5 m 간격으로 채움."""
    out = []
    for a, b, pid in legs:
        if is_warp(pid):
            if not out: out.append(ue(N[a]) + [0])
            if out[-1][3] == 1: out[-1] = ue(N[b]) + [1]      # 이어진 넘김은 한 번으로(도착점만 남김)
            else: out.append(ue(N[b]) + [1])
            continue
        pts = slice_path(pid, a, b)
        if not out: out.append(ue(pts[0]) + [0])
        for p, q in zip(pts, pts[1:]):
            L = math.dist(p, q); n = max(1, int(L / 1.5 + 0.999))
            for k in range(1, n + 1):
                t = k / n
                out.append(ue([p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t]) + [0])
    return out


def warps(route, table):
    """넘김 도착 노드 → 암전 중 보일 줄들. [{"i": 점 번호, "lines": [[누가, 말, 초]], "fx": ..}]"""
    res = []
    for i, p in enumerate(route):
        if not p[3]: continue
        for node, w in table.items():
            if math.dist(p[:3], at(node)) < 30:
                res.append(dict(w, i=i))
    return res


def shortest(a, b, ban=()):
    G = {}
    for x, y, pid in D["edges"]:
        if pid in ban: continue
        w = math.dist(N[x], N[y]) * (2.0 if is_warp(pid) else 1.0)
        G.setdefault(x, []).append((y, pid, w)); G.setdefault(y, []).append((x, pid, w))
    dist, prev, q = {a: 0}, {}, [(0, a)]
    while q:
        c, u = heapq.heappop(q)
        if u == b: break
        if c > dist[u]: continue
        for v, pid, w in G.get(u, []):
            if c + w < dist.get(v, 1e18):
                dist[v] = c + w; prev[v] = (u, pid); heapq.heappush(q, (c + w, v))
    legs, v = [], b
    while v != a:
        u, pid = prev[v]; legs.append((u, v, pid)); v = u
    return legs[::-1]


def chain(names, ban=()):
    legs = []
    for a, b in zip(names, names[1:]): legs += shortest(a, b, ban)
    return legs


# ── 말 줄이기 ──
def say(who, text, sec=None): return {"t": "say", "who": who, "text": text, "sec": sec or max(2.2, 0.75 + 0.13 * len(text))}
def card(lines, sec=4.5): return {"t": "card", "lines": lines, "sec": sec}
def goto(node, obj="", r=450): return {"t": "goto", "at": at(node), "r": r, "obj": obj}
def wait(sec): return {"t": "wait", "sec": sec}
def weather(rain, sec=4.0, **kw): return dict({"t": "weather", "rain": rain, "sec": sec}, **kw)
def fig(id, **kw): return dict({"t": "fig", "id": id}, **kw)
def fx(kind, sec=3.0): return {"t": "fx", "kind": kind, "sec": sec}
def text(who, body, sec=6.0): return {"t": "text", "who": who, "text": body, "sec": sec}
def note(body): return {"t": "note", "text": body}
def look(target, obj, tol=22): return {"t": "look", "at": at(target), "obj": obj, "tol": tol}
def photo(node, target, obj, nt, r=450): return {"t": "photo", "at": at(node), "look": at(target), "r": r, "obj": obj, "note": nt}
def interact(node, prompt, obj, r=350): return {"t": "interact", "at": at(node), "r": r, "prompt": prompt, "obj": obj}


SKY = {   # 장면 하늘: sun·sky·fog 는 맵 기본값(light.py)에 곱하는 배수, pitch·yaw 는 해 방향, sat·tint 는 색 보정
    "clear":    {"sun": 1.0, "pitch": -40, "yaw": 215, "sky": 1.0, "fog": 1.0, "fogcol": [0.55, 0.62, 0.72], "sat": 1.05, "tint": [1.0, 0.99, 0.96]},
    "fox":      {"sun": 0.85, "pitch": -26, "yaw": 250, "sky": 0.9, "fog": 1.4, "fogcol": [0.62, 0.63, 0.67], "sat": 1.0, "tint": [1.03, 0.99, 0.93]},
    "overcast": {"sun": 0.22, "pitch": -50, "yaw": 200, "sky": 0.85, "fog": 2.2, "fogcol": [0.55, 0.57, 0.6], "sat": 0.72, "tint": [0.96, 0.98, 1.0]},
    "rain36":   {"sun": 0.12, "pitch": -45, "yaw": 230, "sky": 0.7, "fog": 3.2, "fogcol": [0.42, 0.45, 0.5], "sat": 0.62, "tint": [0.94, 0.97, 1.02]},
    "dusk":     {"sun": 0.6, "pitch": -8, "yaw": 285, "sky": 0.55, "fog": 1.6, "fogcol": [0.75, 0.52, 0.4], "sat": 1.0, "tint": [1.07, 0.95, 0.85]},
    "night":    {"sun": 0.0, "pitch": -30, "yaw": 120, "sky": 0.1, "fog": 1.0, "fogcol": [0.03, 0.04, 0.08], "sat": 0.9, "tint": [0.85, 0.9, 1.1], "night": True},
}


ROOF = [200.0, 56.0, 19.2]          # 特別棟 옥상(지학실 바로 위) — 실내 메시가 없어 지학실 창가 대신 여기서
SHRINE_EYE = D["meta"]["sightline"]["target"]
SCHOOL = D["meta"]["sightline"]["eye"]

def hand_chapters():
    """손으로 쓴 첫 판(CHAPTERS_v10 v3 기준). 장면표가 없을 때만 씀."""
    chapters = []

    # ── 여는 30초 ──
    chapters.append({
        "id": "open", "title": "", "sub": "", "era": 2026, "sky": "fox", "rain": 0.0,
        "start": {"at": at(ROOF), "look": at(SHRINE_EYE)}, "lock": True, "route": None,
        "steps": [
            card(["2026년 6월 16일", "현립 아사기리 고등학교 특별동 3층, 지학실"], 4.0),
            fig("shiori", show=True, at=at([203.2, 57.4, 19.2]), face=at(SHRINE_EYE), mode="stand", umbrella=False),
            wait(2.5),
            weather(0.45, 6.0),
            wait(2.0),
            say("시오리", "어, 비 온다."),
            wait(3.0),
            {"t": "fade", "sec": 2.5}, {"t": "end"},
        ]})

    # ── 1장 마지막 개방일 ──
    ch1 = chain(["L17@140", "L17@112"])
    chapters.append({
        "id": "c1", "title": "1장  마지막 개방일", "sub": "2036년 가을, 오전. 흐림", "era": 2036, "sky": "overcast", "rain": 0.0,
        "start": {"at": at("L17@140"), "look": at("L17@112")}, "route": legs_to_route(ch1),
        "steps": [
            card(["폐교 전 마지막 개방일.", "", "다카노 「카메라는?」", "「요즘은 안 찍어요.」", "다카노 「……와 줘서 고맙다.」"], 7.5),
            fig("soma", show=True, at=at([111.2, 140.2, 17.0]), face=at("L17@126"), mode="stand"),
            goto("L17@112", "방공호 철문으로", 380),
            say("소마", "열쇠는 열어 놨어."),
            say("소마", "그 안에 걔 거, 아무도 못 치웠어."),
            interact("L17@112", "E  창고로 들어가기", "방공호 창고", 400),
            {"t": "fade", "sec": 1.0, "hold": True},
            card(["天文部・写真部 옛 창고.", "망원경 상자, 필름 통, 옛 부원 사진.", "", "맨 밑 상자에 현상하지 않은 필름 한 롤.",
                  "촬영 노트 한 권. 쪽지 한 장 — 「혼자 현상하지 말 것.」"], 8.0),
            note("1. 6/16 비. 지학실 창."),
            card(["1. 6/16 비. 지학실 창."], 4.0),
            {"t": "end"},
        ]})

    # ── 2장 맑은 날 일지 ──
    ch2 = chain(["TAKE@149", "K@146", "K@189", "K@200"])
    chapters.append({
        "id": "c2", "title": "2장  맑은 날 일지", "sub": "2026년 6월. 전학 온 지 일주일", "era": 2026, "sky": "fox", "rain": 0.35,
        "start": {"at": at("TAKE@149"), "look": at("K@146")}, "route": legs_to_route(ch2),
        "steps": [
            card(["사진부 부원은 둘.", "부장은 비 오는 날만 부실에 왔다."], 5.0),
            fig("shiori", show=True, at=at("K@146"), face=at("TAKE@149"), mode="stand", umbrella=True),
            goto("TAKE@146", "돌계단 아래로", 500),
            say("시오리", "……왔네."),
            fig("shiori", mode="lead", stop=at("K@189")),
            goto("K@183", "부장을 따라 옛길(旧街道)로", 500),
            weather(0.0, 8.0),
            fig("shiori", mode="stand", face=at([191.5, 80.5, 3.0])),
            goto("K@189", "사진관 앞", 350),
            wait(1.5),
            say("세키네", "뭐 봐?"),
            wait(1.2),
            say("시오리", "아무것도."),
            fig("shiori", mode="leave", to=at("K@205")),
            say("시오리", "오늘은 끝.", 2.5),
            wait(2.0),
            {"t": "fade", "sec": 1.2, "hold": True},
            card(["사진부 일지", "", "6/22  맑음.  부장 안 옴.", "6/24  맑음.  부장 안 옴.", "6/25  맑음.  부장 안 옴.", "6/29  비.  둘이서 竹林."], 7.0),
            {"t": "end"},
        ]})

    # ── 3장 비 그치기 전에 (한 줄 길 전체) ──
    main = [tuple(s) for s in D["main_route"]["steps"]]
    r3 = legs_to_route(main)
    r3[0] = ue(ROOF) + [0]                           # 옥상(지학실 위)에서 시작 → 학교 안은 넘김 한 번
    L = lambda who, t, sec=None: [who, t, sec or max(2.2, 0.75 + 0.13 * len(t))]
    chapters.append({
        "id": "c3", "title": "3장  비 그치기 전에", "sub": "2026년 7월 초, 오후 4시 40분. 여우비", "era": 2026, "sky": "fox", "rain": 0.0,
        "start": {"at": at(ROOF), "look": at(SHRINE_EYE)}, "route": r3,
        "warps": warps(r3, {
            "TAKE@165": {"lines": [L("시오리", "이쪽. 걸려도 난 모른다?"), L("", "(구름다리 아래 골목으로 하교하는 우산들이 지나간다)", 3.5)]},
            "PLAZA@235": {"lines": [L("", "(개울 덮개 밑. 물소리만 들린다)", 3.0), L("시오리", "여기 위가 광장이야. ……들려? 발소리."),
                                    L("", "(霧屋 뒷문. 커피 볶는 냄새, 라디오)", 3.0), L("霧屋 주인", "또 뒷문이냐."), L("시오리", "외상이요!")]},
            "L12@213": {"lines": [L("", "(머리 위로 전철이 지나간다)", 2.5), L("시오리", "……지금!", 2.0)], "fx": "train"},
            "L17@198": {"lines": [L("시오리", "여기 지나갈 땐 인사는 하고 가."), L("할머니", "이제 오니.")]},
            "L22@120": {"lines": [L("", "(방공호. 문이 닫히자 빗소리가 끊긴다)", 3.5), L("시오리", "잠깐 있어 봐."), L("", "(시오리가 랜턴을 들고 갈림방 안으로 들어갔다가, 빈손으로 나온다)", 5.0),
                                  L("시오리", "여긴 빗소리가 안 들려서 싫어.")], "mute": True},
            "SB:t9_2f": {"lines": [L("", "(빈집. 신발 한 켤레가 현관에 그대로 있다)", 3.5)]},
        }),
        "steps": [
            fig("shiori", show=True, at=at([202.6, 54.2, 19.2]), face=at(SHRINE_EYE), mode="stand", umbrella=False),
            weather(0.5, 3.0),
            wait(1.5),
            say("시오리", "카메라 챙겨. 나가자."),
            fig("shiori", mode="lead"),
            goto("TAKE@165", "시오리를 따라", 600),
            goto("TAKE@149", "竹林の石段", 500),
            fig("shiori", umbrella=True),
            say("시오리", "우산 하나밖에 없는데."),
            goto("K@200", "旧街道 → 개울 덮개 밑(暗渠)", 500),
            weather(0.75, 3.0),
            goto("PLAZA@235", "개울 덮개 밑으로", 500),
            goto("SHOP@228", "번화가", 500),
            fx("shutter", 0.4),
            say("시오리", "……방금 거 흔들렸을걸."),
            goto("L5@208", "横丁 끝, 선로 밑 굴(ねずみ穴)", 450),
            say("시오리", "머리 숙여."),
            goto("L12@213", "굴로", 450),
            goto("L12@198", "+12 골목, 아파트(坂の上アパート) 계단", 450),
            goto("L17@198", "아파트 공용 계단", 450),
            goto("L17@112", "+17 골목, 방공호(防空壕) 철문", 450),
            goto("L22@120", "방공호로", 450),
            goto("L22@113", "빈집(空き家)", 450),
            goto("SB:t9_2f", "빈집으로", 450),
            weather(0.25, 6.0),
            say("시오리", "아, 그치겠다. 뛰어!"),
            fig("shiori", run=True),
            goto("SANDO@y167", "참배 돌계단", 500),
            weather(0.0, 9.0, sky="clear"),
            goto("SANDO@y187", "二の鳥居", 400),
            fig("shiori", mode="stand", face=at(SCHOOL), run=False),
            look(SCHOOL, "뒤돌아보기 — 학교 쪽"),
            say("", "(다섯 시 차임이 마을에 울린다)", 3.5),
            fx("shutter", 0.4),
            wait(1.0),
            say("시오리", "……방금 건 세지 마."),
            wait(2.0),
            say("", "(시오리가 필름을 끝까지 감아 주머니에 넣는다)", 3.5),
            {"t": "fade", "sec": 1.5, "hold": True},
            {"t": "end"},
        ]})

    # ── 4장 돌계단의 불꽃 ──
    ch4 = chain(["L26@113", "SANDO@y187"])
    chapters.append({
        "id": "c4", "title": "4장  돌계단의 불꽃", "sub": "2026년 7월 27일, 밤. 동네 불꽃놀이", "era": 2026, "sky": "night", "rain": 0.0,
        "start": {"at": at("L26@116"), "look": at("SANDO@y167")}, "route": legs_to_route(ch4),
        "steps": [
            card(["천문부 「10년 뒤 카드」.", "시오리가 제일 먼저, 또박또박 썼다.", "", "시오리 「팔월 십이일 맞지?」"], 6.0),
            fig("shiori", show=True, at=at("SANDO@y167"), face=at("SANDO@y187"), mode="lead", umbrella=False),
            say("소마", "요즘 또 굴 가지?", 2.6),
            goto("SANDO@y187", "돌계단 위로", 400),
            fig("shiori", mode="stand", face=at(SCHOOL)),
            look([200.0, 56.0, 60.0], "학교 쪽 하늘", 30),
            fx("fireworks", 14.0),
            wait(3.0),
            say("", "(시오리는 불꽃 대신 사람들 뒷모습을 찍는다)", 3.5),
            text("이삿짐 센터", "8월 31일 오전 9시 방문 확정입니다. 확인 부탁드립니다.", 4.5),
            say("", "(답장을 치는 사이, 제일 큰 불꽃이 지나갔다)", 3.5),
            wait(2.5),
            say("시오리", "내일 비 오면 나와."),
            say("세키네", "안 오면?"),
            say("시오리", "집에 있어."),
            wait(1.5),
            {"t": "fade", "sec": 1.5, "hold": True},
            {"t": "end"},
        ]})

    # ── 5장 霧屋의 외상 ──
    ch5 = chain(["PLAZA@222", "SHOP@220", "L5@229", "L5@203"])
    chapters.append({
        "id": "c5", "title": "5장  霧屋의 외상", "sub": "2026년 8월 30일, 저녁", "era": 2026, "sky": "dusk", "rain": 0.0,
        "start": {"at": at("PLAZA@235"), "look": at("PLAZA@222")}, "route": legs_to_route(ch5),
        "steps": [
            fig("shiori", show=True, at=at("PLAZA@222"), face=at("PLAZA@235"), mode="stand", umbrella=False),
            goto("PLAZA@222", "광장", 450),
            say("세키네", "내일 가."),
            wait(1.5),
            say("霧屋 주인", "이건 안 지운다. 갚으러 와야지."),
            fig("shiori", mode="lead"),
            goto("L5@208", "横丁, 선로 밑 굴(ねずみ穴) 앞", 450),
            fig("shiori", mode="stand", face=at([203.0, 103.0, 6.0])),
            goto("L5@203", "굴 앞", 350),
            fx("train", 4.0),
            say("", "(전철이 머리 위로 지나간다. 시오리가 벽에 대고 뭐라고 소리친다)", 4.0),
            say("시오리", "여기 원래 이렇게 쓰는 데야. 너도 해."),
            fx("train", 4.0),
            say("세키네", "라면 먹고 싶다!"),
            say("", "(시오리가 소리 내 웃는다)", 3.0),
            wait(1.5),
            say("시오리", "마지막이잖아."),
            say("시오리", "현상하면 보여 줄게. ……아마."),
            say("세키네", "아마는 뭐—", 1.6),
            {"t": "fade", "sec": 0.8, "hold": True},
            card(["다음 날 아침, 육교 위.", "투명 우산 하나가 펴져 있었다."], 5.5),
            {"t": "end"},
        ]})

    # ── 6장 노트 ──
    BAN = ("U1", "M1_kiri", "X4", "T2")   # 2036년: 霧屋 셔터, ねずみ穴 막힘, 아파트 빈집
    spots = ["L17@112", "L26@116", "SANDO@y187", "L12@111", "L12@213", "PLAZA@235", "K@189", "TAKE@165"]
    ch6 = chain(spots, BAN)
    x4 = P["X4"]["pts"]
    chapters.append({
        "id": "c6", "title": "6장  노트", "sub": "2036년 가을, 오후. 비", "era": 2036, "sky": "rain36", "rain": 0.7,
        "start": {"at": at("L17@126"), "look": at("L17@112")}, "route": legs_to_route(ch6), "notebook": True,
        "steps": [
            card(["노트에 적힌 자리를 찾아, 같은 쪽을 보고 찍는다.", "", "Tab  노트     F  찍기     Shift  뛰기"], 5.5),
            photo("L17@112", [112.0, 141.5, 17.6], "노트 10 — 방공호 철문", "10. 7/3 비. 굴. 소리 없음."),
            photo("L26@116", [116.0, 160.0, 23.0], "노트 11 — 빈집 뒤뜰 텃밭", "11. 7/3 비 약해짐. 빈집 텃밭."),
            photo("SANDO@y187", SCHOOL, "노트 16 — 二の鳥居, 학교 쪽", "16. 7/3 갬. 학교. 세지 말 것."),
            text("소마", "옥상은 이제 못 올라가니까 8월 12일엔 신사 돌계단에서 보자. 돗자리는 내가 챙길게. 이번엔 두 장이면 되겠다.", 8.0),
            photo("L12@111", [113.0, 101.13, 2.5], "노트 36 — 육교(跨線橋)", "36. 8/31 비. 우산 펴 둠. 보였으면."),
            photo("L12@213", x4[-2], "노트 27 — 쥐구멍(ねずみ穴) 벽", "27. 8/30 저녁. 쥐구멍. 안 들렸겠지. 다행."),
            photo("PLAZA@235", [234.8, 90.1, 2.6], "노트 6 — 霧屋(셔터)", "6. 7/3 비. 霧屋 뒷문. 외상."),
            photo("K@189", [191.5, 80.5, 3.5], "노트 4 — 사진관 쇼윈도", "4. 6/20 흐림. 사진관. 아무것도."),
            {"t": "notebook", "back": True},
            fig("takano", show=True, at=at([165.6, 50.2, 12.0]), face=at("TAKE@149"), mode="stand"),
            goto("TAKE@165", "竹林の石段 위, 학교로", 450),
            say("다카노", "그해 가을에 어머님이 갖다주시더라."),
            say("", "(다카노 선생님이 투명 우산 하나를 건넨다)", 3.5),
            {"t": "fade", "sec": 1.5, "hold": True},
            {"t": "end"},
        ]})

    # ── 끝 ──
    chapters.append({
        "id": "end", "title": "", "sub": "", "era": 2036, "sky": "dusk", "rain": 0.0,
        "start": {"at": at(ROOF), "look": at(SHRINE_EYE)}, "lock": True, "route": None,
        "steps": [
            card(["특별동 3층, 지학실 옆 암실.", "", "쪽지를 뒤집어 놓는다."], 5.0),
            {"t": "develop", "sec": 14.0},
            say("", "……왔네.", 4.0),
            {"t": "fade", "sec": 2.0, "hold": True},
            card(["맑음, 때때로 비"], 6.0),
            {"t": "end"},
        ]})

    return chapters

# ───────────── 장면표(docs/story/scenes_v10.json) → 게임 단계 ─────────────
WALK_KINDS_BAN = WARP_KINDS
CUT_NAMES = {"特3F 地学室": "특별동 3층, 지학실", "本1F": "본관 현관", "本2F": "본관 2층 복도", "部室棟": "부실동", "体育館": "체육관",
             "正門": "교문", "U1": "개울 덮개 밑 물길(暗渠)", "X4": "선로 밑 틈(ねずみ穴)", "SB:hall": "방공호", "SB_kura": "방공호 창고",
             "M1:kiri_back": "霧屋 뒷문", "SA_yu": "목욕탕(朝霧湯) 안 → 뒷계단", "X2": "선로 밑 굴다리", "SCH": "구름다리"}
DARK = ("U1", "X4", "SB:hall", "SB_kura", "X2")          # 메시 없는 굴: 거의 깜깜한 채로 대사
WALKPTS = [(p["pts"][k], p["id"]) for p in D["paths"] if p["kind"] not in WARP_KINDS and not p["id"].startswith("SCH")
           for k in range(len(p["pts"]))]
GNODES = sorted({x for e in D["edges"] if not is_warp(e[2]) for x in e[:2]})      # 밖(걸을 수 있는 길)에 닿은 노드만


def snap(xyz, maxd=40.0):
    best = min(WALKPTS, key=lambda q: (q[0][0] - xyz[0]) ** 2 + (q[0][1] - xyz[1]) ** 2 + 0.3 * (q[0][2] - xyz[2]) ** 2)
    return best[0]


def nearest_node(xyz):
    return min(GNODES, key=lambda n: (N[n][0] - xyz[0]) ** 2 + (N[n][1] - xyz[1]) ** 2 + 0.3 * (N[n][2] - xyz[2]) ** 2)


INTER = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "interiors.json")))
SPOT = INTER["spots"]
DARKROOM_SCENES = ("c7_04", "c7_05", "c7_06", "c7_07")      # 지학실 옆 암실에서 현상·인화
DOOR = {}                                                     # 실내 자리 → 걸어서 닿는 문 앞(goto 용)


def classify(sc):
    """→ ('walk', 점) 또는 ('cut', 들어갈 점, 어둡게?, 자리 이름, 볼 점)."""
    ref = sc["at"]["ref"]; xyz = sc["at"]["xyz"]
    key = ref.split(":", 1)[1].split("@")[0] if ":" in ref else ref
    room = None
    if "地学室" in ref: room = "darkroom" if sc["id"] in DARKROOM_SCENES else ("jigaku_desk" if sc["id"] in ("c7_01", "c7_03") else "jigaku")
    elif key in ("SB:hall", "SB_kura") or key.startswith("SB_kura@"): room = "shelter"
    if room:                                                  # 실내 세트(tools/ue/interiors.json, live/interiors.py)
        s = SPOT[room]; DOOR[tuple(s["at"])] = snap(xyz)
        name = {"jigaku": CUT_NAMES["特3F 地学室"], "jigaku_desk": CUT_NAMES["特3F 地学室"], "darkroom": "지학실 옆, 암실", "shelter": CUT_NAMES["SB:hall"]}[room]
        return ("cut", s["at"], False, name, s["look"])
    if ref.startswith("path:SCH") or key in ("特3F 地学室", "本1F", "本2F", "部室棟", "体育館"):
        name = CUT_NAMES.get(key, CUT_NAMES["SCH"])
        if "地学室" in ref: return ("cut", ROOF, False, name, SHRINE_EYE)
        p = snap(xyz); return ("cut", p, False, name, None)
    for k in DARK:
        if key == k or key.startswith(k + "@"): return ("cut", snap(xyz), True, CUT_NAMES[k], None)
    if key in ("M1:kiri_back", "SA_yu"): return ("cut", snap(xyz), False, CUT_NAMES[key], None)
    return ("walk", snap(xyz) if ref.startswith("bld:") else xyz)


def chapter_sky(ch):
    return {"c0": "fox", "c1": "overcast", "c2": "fox", "c3": "fox", "c4": "fox", "c5": "dusk", "c6": "rain36", "c7": "rain36"}.get(ch["id"], "clear")


def secs(t): return max(2.0, 0.8 + 0.12 * len(t))


def line_steps(lines):
    out = []
    for l in lines:
        who, t = l.get("who", ""), l.get("text", "")
        if not t: continue
        if who == "문자":
            w, _, body = t.partition(":")
            out.append(text(w.strip(), body.strip() or t, max(4.0, 0.9 + 0.09 * len(t))))
        elif who in ("노트", "일지"):
            out.append(say(who, t, max(3.0, 1.2 + 0.11 * len(t))))
        elif who == "세키네" and t.startswith("("):
            out.append(say("", t, secs(t)))
        else:
            out.append(say(who, t, secs(t)))
    return out


TEXT_FIELDS = ("who", "text", "obj", "prompt", "caption", "note", "lines")
# 말하는 사람 이름의 고정 번역 키(WHO_<id>). 없는 이름은 키 없이 원문 그대로 나옴 → 여기에 더할 것
WHO_IDS = {"시오리": "shiori", "세키네": "sekine", "소마": "soma", "다카노": "takano", "노트": "note", "일지": "log",
           "주인": "owner", "팀장": "chief", "할머니": "grandma", "이삿짐 센터": "movers", "세키네 → 소마": "sekine_soma"}


def _tag_keys(steps, sid):
    """글이 있는 단계에 고정 번역 키 "k" 를 붙임(Godot game10/i18n, tools/godot10/make_strings.py).
    대사는 위에서 "<장면>_L<줄>", 나머지는 "<장면>_<종류><그 장면 안 순번>"(goto0·cut0·say0 …). 원문을 고쳐도 키는 그대로."""
    n = {}
    for s in steps:
        if s.get("who") in WHO_IDS:
            s["wk"] = WHO_IDS[s["who"]]
        if "k" in s or not any(isinstance(s.get(f), (str, list)) and s.get(f) for f in TEXT_FIELDS if f != "who"):
            continue
        i = n.get(s["t"], 0); n[s["t"]] = i + 1
        s["k"] = "%s_%s%d" % (sid, s["t"], i)


def convert(scenes):
    chapters, prev_rain = [], None
    for ch in scenes["chapters"]:
        year = ch.get("year", 2026)
        steps, anchors, last_cut = [], [], None
        shiori_on = False
        st = ch["start"]["xyz"]
        first = classify(ch["scenes"][0])
        start_pt = first[1] if first[0] == "cut" else st
        anchors.append(start_pt if first[0] == "walk" else first[1])
        for k, sc in enumerate(ch["scenes"]):
            if sc["title"].startswith("(가 본 경우)"): continue           # 골라서 가 보는 곁 장면은 아직 안 씀(한 줄로 진행)
            n_scene = len(steps)                                          # 번역 키(_tag_keys)용: 이 장면 단계 시작
            tr = sc["trigger"]; typ = tr["type"]; place = classify(sc)
            if sc.get("rain") not in (None, ""):
                r = float(sc["rain"]) / 3.0
                if r != prev_rain: steps.append(weather(r, 3.0)); prev_rain = r
            if ch["id"] == "c4" and sc["id"] == "c4_04": steps.append(weather(0.0, 6.0, sky="night"))
            if ch["id"] == "c7" and sc["id"] == "c7_08": steps.append(weather(0.0, 6.0, sky="clear"))
            # 자리
            if place[0] == "cut":
                _, p, dark, name, lk = place
                if typ in ("enter", "any_of_done", "look") and last_cut is None:
                    steps.append(goto(DOOR.get(tuple(p), p), "%s" % sc["title"], 450))
                if last_cut != name:
                    steps.append({"t": "cut", "at": at(p), "look": at(lk) if lk else None, "dark": 0.82 if dark else 0.0, "caption": name})
                    last_cut = name; anchors.append(p)
            else:
                p = place[1]
                if last_cut is not None:
                    steps.append({"t": "cut", "at": at(snap(p)) if math.dist(snap(p)[:2], anchors[-1][:2]) > 140 else at(anchors[-1]), "look": at(p), "dark": 0.0, "caption": ""})
                    last_cut = None
                if typ in ("enter", "any_of_done", "look", "interact"):
                    if math.dist(p[:2], anchors[-1][:2]) > 140:         # 멀면 시간 건너뛰기(암전)
                        q = snap(p); steps.append({"t": "cut", "at": at(q), "look": at(p), "dark": 0.0, "caption": ""}); anchors.append(q)
                    if typ != "interact":                               # 말 걸기는 그 단계가 다가가기까지 맡음(길만 이음)
                        steps.append(goto(p, sc["title"], int(max(float(tr.get("r") or 3), 3.0) * 100 + 80)))
                    anchors.append(p)
            # 시오리
            sh = sc.get("shiori") or None
            if year == 2026 and sh:
                kw = {}
                if not shiori_on: kw["show"] = True; shiori_on = True
                if sh.get("umbrella"): kw["umbrella"] = sh["umbrella"] == "open"
                lead = sh.get("lead")
                if lead not in (None, 0) and place[0] == "walk":
                    kw["mode"] = "lead"
                else:
                    base = place[1]
                    sp = next((v for v in SPOT.values() if v["at"] == list(base)), None)
                    kw["at"] = at(sp["shiori"] if sp and "shiori" in sp else [base[0] + 1.2, base[1] + 0.8, base[2]]); kw["mode"] = "stand"
                steps.append(fig("shiori", **kw))
            elif year == 2026 and shiori_on and not sh and place[0] == "walk" and typ == "start":
                pass
            # 시작 조건
            if typ == "after": steps.append(wait(float(tr.get("delay_s", 1.0))))
            if typ == "interact":
                ip = place[1] if place[0] == "walk" else (place[1])
                steps.append(interact(ip, "E  " + sc["title"], sc["title"], int(max(float(tr.get("r") or 2), 2.5) * 100 + 150)))
            sek = [g for g in sc.get("gain", []) if g.get("type") == "photo" and g.get("by") == "세키네"]
            if typ == "look" and not sek:
                steps.append(look(tr["target"]["xyz"], sc["title"], 30))
            # 화면(필름/디지털)·1인칭 손: 장면표가 "film": true/false, "hand": true/false 를 주면 그 장면 대사 앞에서 바꿈
            if sc.get("film") is not None: steps.append({"t": "film", "on": bool(sc["film"])})
            if sc.get("hand") is not None: steps.append({"t": "hand", "on": bool(sc["hand"]), "sec": 1.0 if sc["hand"] else 0.0})
            # 동작(tools/ue/story_acts.py): 대사 앞·사이·뒤
            pre, mid, post = story_acts.acts(sc["id"], at)
            steps += pre
            # 대사
            for li, ln in enumerate(sc.get("lines", [])):
                steps += [dict(s_, k="%s_L%02d" % (sc["id"], li)) for s_ in line_steps([ln])]   # 대사 번역 키 = 장면 id + 줄 번호
                steps += mid.get(li, [])
            steps += post
            # 얻은 것
            for g in sc.get("gain", []):
                if g.get("type") == "photo" and g.get("by") == "시오리":
                    steps.append(fx("shutter", 0.4)); steps.append(say("", "( 찰칵 · %d번 )" % g["n"], 1.6))
                elif g.get("type") == "photo":
                    tgt = tr.get("target", {}).get("xyz") if typ == "look" else None
                    pp = place[1]
                    stp = photo(pp, tgt or [pp[0], pp[1], pp[2] + 1.0], "%d번 — %s" % (g["n"], sc["title"]),
                                "%d. %s" % (g["n"], g.get("desc", "")), int(max(float(tr.get("r") or 3), 3.0) * 100 + 150))
                    stp["tol"] = 16 if tgt else 180
                    steps.append(stp)
                elif g.get("type") == "item" and g.get("desc"):
                    steps.append(say("", "[ %s ]" % g["desc"], max(2.4, 0.6 + 0.09 * len(g["desc"]))))
            if ch["id"] == "c7" and sc["id"] == "c7_05": steps.append({"t": "develop", "sec": 14.0})
            if ch["id"] == "c5" and sc["id"] == "c5_09": steps.append(fx("shutter", 0.4)); steps.append(say("", "( 다음 날 아침, 열차 창밖 — 육교 위에 투명 우산 하나 )", 4.5))
            _tag_keys(steps[n_scene:], sc["id"])
        steps += [{"t": "fade", "sec": 1.5, "hold": True}]
        if ch["id"] == "c7": steps += [dict(card(["맑음, 때때로 비"], 6.0), k="c7_end")]
        steps += [{"t": "end"}]
        # 길: 닻(anchor)들을 최단 경로로 잇고, 멀거나 컷이면 넘김
        legs_pts = []
        ban = ("U1", "M1_kiri", "X4", "T2") if year == 2036 else ()
        for A, B in zip(anchors, anchors[1:]):
            na, nb = nearest_node(A), nearest_node(B)
            if na == nb: continue
            try: lg = shortest(na, nb, ban)
            except KeyError: lg = []
            seg = legs_to_route(lg) if lg else [ue(N[na]) + [0], ue(N[nb]) + [1]]
            dist_ = sum(math.dist(a[:3], b[:3]) for a, b in zip(seg, seg[1:])) / 100
            if dist_ > 160: seg = [ue(N[na]) + [0], ue(N[nb]) + [1]]
            if legs_pts:
                seg[0][3] = 1 if math.dist(legs_pts[-1][:3], seg[0][:3]) > 300 else 0
                if seg[0][3] == 0: seg = seg[1:]
            for q in seg:                                          # 넘김이 잇달면 하나로(도착점만)
                if legs_pts and q[3] == 1 and legs_pts[-1][3] == 1: legs_pts[-1] = q
                else: legs_pts.append(q)
        title = ch["title"] if ch["id"] not in ("c0", "c7") else ""
        sub = "%s  %s" % (ch.get("date", ""), ch.get("time", "")) if title else ""
        lock = ch.get("mode") in ("cutscene", "interior")
        chapters.append({"id": ch["id"], "title": title, "sub": sub, "date": ch.get("date", ""), "era": year, **({"film": bool(ch["film"])} if ch.get("film") is not None else {}), "sky": chapter_sky(ch),
                         "rain": 0.0, "start": {"at": at(start_pt), "look": at(SHRINE_EYE if first[0] == "cut" and "地学室" in ch["scenes"][0]["at"]["ref"] else (anchors[1] if len(anchors) > 1 else st))},
                         "lock": lock, "route": legs_pts or None, "steps": steps,
                         "notebook": ch["id"] == "c6"})
        prev_rain = None
    return chapters


def load_scenes():
    import subprocess
    p = os.path.join(ROOT, "docs/story/scenes_v10.json")
    if os.path.exists(p): return json.load(open(p)), p
    try:
        txt = subprocess.run(["git", "-C", ROOT, "show", "origin/claude/project-thread-h72oil:docs/story/scenes_v10.json"], capture_output=True, text=True, check=True).stdout
        return json.loads(txt), "origin/claude/project-thread-h72oil:docs/story/scenes_v10.json"
    except Exception:
        return None, None


# ── 말하는 어른을 그 장면에 세움(원고엔 자리가 없어서 손으로). 장면 키 → (인물, 설 자리, 볼 자리), 좌표 UE cm.
#    다음 cut·goto 바로 앞에서 감춤. 주인 = 霧屋 할아버지(jiisan), 할머니 = 빈집 텃밭(obaachan).
PEOPLE = {
    "c1_05": ("takano", [21400.0, -6450.0, 800.0], [20500.0, -7467.0, 200.0]),      # 교문
    "c2_01": ("takano", [20150.0, -6333.0, 600.0], [20000.0, -6333.0, 600.0]),      # 본관 2층 복도
    "c3_09": ("jiisan", [22464.0, -8782.0, 180.0], [22200.0, -8606.0, 180.0]),      # 霧屋 뒷문, 시오리 너머
    "c5_03": ("jiisan", [22464.0, -8782.0, 180.0], [22200.0, -8606.0, 180.0]),
    "c6_07": ("jiisan", [23330.0, -8570.0, 180.0], [23500.0, -8556.0, 180.0]),      # 霧屋 앞문 안쪽
    "c3_13": ("obaachan", [11600.0, -16793.0, 2600.0], [11300.0, -16730.0, 2600.0]),  # 빈집 텃밭 앞, 길 끝
    "c7_02": ("takano", [21290.0, -5970.0, 1580.0], [21140.0, -5970.0, 1580.0]),    # 지학실
}


def place_people(chapters):
    for ch in chapters:
        steps = ch["steps"]; i = 0
        while i < len(steps):
            k = steps[i].get("k", "")
            sid = k.rsplit("_", 1)[0] if k.count("_") >= 2 else ""
            if sid in PEOPLE and steps[i].get("t") == "say" and not any(s.get("t") == "fig" and s.get("id") == PEOPLE[sid][0] and s.get("k2") == sid for s in steps):
                who, pos, face = PEOPLE[sid]
                say_i = i
                for b in range(i - 1, max(-1, i - 6), -1):          # 걸어가는 장면이면 다가갈 때부터 보이게
                    if steps[b].get("t") == "goto" and steps[b].get("k", "").startswith(sid + "_"): i = b; break
                steps.insert(i, {"t": "fig", "id": who, "show": True, "at": pos, "face": face, "mode": "stand", "k2": sid})
                j = say_i + 1
                while j < len(steps) and steps[j].get("t") not in ("cut", "goto", "end", "fade"): j += 1
                steps.insert(j, {"t": "fig", "id": who, "show": False})
                i = j
            i += 1


SC, SRC = load_scenes()
if SC and os.environ.get("STORY_HAND") != "1":
    chapters = convert(SC); print("장면표:", SRC)
    place_people(chapters)
else:
    chapters = hand_chapters(); print("손으로 쓴 첫 판")

# 장면 소품(PR 6, /Game/Props, 태그 prop:<이름>) 중 한 해에만 있는 것 → 장의 해(era)가 다르면 감춤
ERA_PROPS = {"2026": ["wedding_frame_easel", "kakigori_flag", "yatai_stall", "busstop_shelter", "busstop_sign_kawa", "umbrella_vinyl_closed"],
             "2036": ["board_window_inner", "board_kaitai", "board_plain", "notice_kaitai", "storage_shed", "paper_tenant",
                      "fence_mesh_kasen", "padlock_new", "umbrella_stand_lost", "reception_table", "banner_school", "paper_urimono", "paper_kyugyo", "umbrella_c7"]}
out = {"version": 1, "sky": SKY, "chapters": chapters, "era_props": ERA_PROPS,
       "figures": {"shiori": {"h": 158, "skirt": [0.13, 0.16, 0.3], "top": [0.92, 0.92, 0.9], "vest": [0.12, 0.14, 0.26], "hair": [0.06, 0.05, 0.05]},
                   "soma": {"h": 172, "skirt": [0.2, 0.2, 0.22], "top": [0.35, 0.42, 0.36], "vest": [0.35, 0.42, 0.36], "hair": [0.08, 0.07, 0.06]},
                   "jiisan": {"h": 163}, "obaachan": {"h": 150}, "obasan": {"h": 157}, "kodomo": {"h": 128},
                   "takano": {"h": 168, "skirt": [0.3, 0.28, 0.25], "top": [0.6, 0.58, 0.52], "vest": [0.45, 0.42, 0.38], "hair": [0.6, 0.6, 0.58]}}}
dst = os.path.join(ROOT, "game10/data/story/story.json")   # 생성물(git 제외). 원본 = docs/story/scenes_v10.json
os.makedirs(os.path.dirname(dst), exist_ok=True)
json.dump(out, open(dst, "w"), ensure_ascii=False, indent=1)
for c in chapters:
    r = c["route"] or []
    Lm = sum(math.dist(a[:3], b[:3]) for a, b in zip(r, r[1:]) if not b[3]) / 100
    print("%-5s %-22s 길 %4d점 %5.0f m  암전 %d(대사 %d)  단계 %d" % (c["id"], c["title"], len(r), Lm, sum(p[3] for p in r), len(c.get("warps", [])), len(c["steps"])))
print("→", dst)
