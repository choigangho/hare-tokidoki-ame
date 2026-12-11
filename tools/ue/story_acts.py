"""장면표 → 동작 단계(act·companion·hands·body·door) 끼워 넣기.

make_story.py 의 convert() 에서 장면마다 부름(docs/design/v10/motion/make_story_hook.patch):
    pre, mid, post = story_acts.acts(sc["id"], at)
    pre  = 대사 앞(인물 자리 잡은 뒤)
    mid  = {대사 번호: [단계]}  그 대사 바로 뒤
    post = 대사 다 끝난 뒤

동작 이름은 scenes_v10.json 의 shiori.anim 과 같음(C++ AsaActing.cpp 표).
자리(at)는 world_v10.json 이름이나 [x, y, z](m) — make_story.at() 으로 언리얼 cm 로 바뀜.
"맥에서 확인" 표시는 지도에서 정확한 자리를 못 잡은 곳(창틀 높이·문 방향 등).
"""


def act(anim, id="shiori", wait=False): return {"t": "act", "id": id, "anim": anim, "wait": wait}
def act_stop(id="shiori"): return {"t": "act", "id": id, "stop": True}
def comp(on=True, side="right", dist=None, face_player=False, id="shiori"):
    d = {"t": "companion", "id": id, "on": on, "side": side, "face_player": face_player}
    if dist is not None: d["dist"] = dist
    return d
def hands(pose, sec=0, wait=False, **kw): return dict({"t": "hands", "pose": pose, "sec": sec, "wait": wait}, **kw)
def hact(name, wait=True): return {"t": "hands", "act": name, "wait": wait}   # 한 번 하는 손동작(AsaHands 손동작 표)
def body(do, **kw): return dict({"t": "body", "do": do}, **kw)
def door(tag, **kw): return dict({"t": "door", "tag": tag}, **kw)
def wait(sec): return {"t": "wait", "sec": sec}


def table(at):
    """장면 id → (pre, mid, post). at = make_story.at"""
    return {
        # ── 여는 장면 ──
        "c0_01": ([act("wipe_hands")], {}, []),
        "c0_02": ([act("chin_point")], {}, []),
        # ── 1장(2036) ──
        "c1_01": ([], {}, [hact("take")]),                                                        # 엽서 받기
        "c1_07": ([act("phone_look", id="soma")], {2: [act("phone_look", id="soma")]}, []),      # 딸 사진 두 번
        "c1_08": ([act("give", id="soma"), hands("key", sec=4)], {}, []),                        # 열쇠를 손바닥에, 잠깐 안 뗌
        "c1_09": ([hact("key_turn"), door("sb_iron", open=True)], {}, [hact("open_box"), hact("take")]),   # 열쇠 두 번째에 돎(문 쪽 bSticky) → 상자 뚜껑 → 카메라·필름
        # ── 2장 ──
        "c2_02": ([act("sit_window")], {}, []),                                                   # 창틀 자리 맥에서 확인(at 은 fig 단계)
        "c2_03": ([act("shoot_then_write", wait=True)], {}, [hact("take", wait=False), act("raise_hand")]),   # 일지 넘겨받음
        "c2_04": ([hands("notebook"), hact("flip")], {1: [hact("flip")]}, [hact("label"), hands("none")]),   # 일지 넘기기 → 「정착액」 라벨
        "c2_05": ([act("walk_slow_head_down")], {}, [act("raise_hand")]),
        "c2_06": ([act("desk_sleep_then_up")], {5: [act("stand_up", wait=True)]}, []),           # '가자' 앞에서 벌떡
        "c2_07": ([act("duck")], {}, []),
        "c2_08": ([act("palm_wall_pass")], {}, []),
        "c2_09": ([act("shoot_then_write")], {}, []),
        "c2_10": ([act("look_up_lower_camera")], {}, []),
        "c2_11": ([act("turn_stop")], {}, [act_stop(), body("stop_near", at=at([182.8, 73.51, 2.4]), r=120, ramp=300)]),   # 2장 동안 이 계단은 발이 멈춤
        # ── 3장 ──
        "c3_01": ([act("run")], {}, []),
        "c3_02": ([act("shoot_down")], {}, []),
        "c3_03": ([act("umbrella_open_run")], {}, [hands("bag_head")]),                          # 가방 머리에(물길 입구까지)
        "c3_04": ([body("slip"), act("shoot_back")], {}, []),                                     # 엉덩방아 → '야!'
        "c3_05": ([act("wave")], {}, []),
        "c3_06": ([hands("none"), act("duck_enter")], {}, []),
        "c3_07": ([act("point_up")], {}, []),
        "c3_08": ([comp(side="front", dist=70), act("grab_wrist_pull"), hands("wrist_held")], {},
                  [wait(4.0), comp(on=False), act_stop(), hands("rub_wrist", sec=2.5)]),          # 밖으로 나와 다섯 걸음 뒤 놓음
        "c3_09": ([door("kiri_back", open=True), act("door_push")], {}, [act("catch"), body("nod")]),
        "c3_10": ([act("face_up_rain")], {}, []),
        "c3_11": ([act("squeeze")], {}, [act_stop()]),
        "c3_12": ([door("sb_iron", open=True), act_stop(), hands("lantern")],                       # 랜턴을 맡김
                  {2: [hands("none")], 5: [act("lantern_off_on")]},                                 # '창고.' 뒤 랜턴 가져가 끔 → '응.' 뒤 다시 켬
                  []),
        "c3_13": ([act("nod")], {}, []),
        "c3_14": ([act("turn_shoot_school_kick", wait=True)], {},
                  [act("sit_side_by_side"), body("sit", at=at([113.6, 187.6, 29.28]), face=at([210.0, 58.0, 15.8]), eye=70)]),   # 도리이 밑 돌, 학교 쪽(맥에서 확인)
        # ── 4장 ──
        "c5_01": ([], {}, [hact("take")]),                                                        # 방학 열쇠
        "c4_01": ([act("umbrella_spin")], {}, []),
        "c4_02": ([act("stop_still")], {}, []),
        "c4_03": ([act("shoot_glass")], {}, [hands("cans", sec=3)]),
        "c4_04": ([body("stand"), act("sit_steps"), body("sit", at=at([113.7, 180.3, 27.64]), face=at([113.0, 160.0, 20.0]), eye=72)], {}, []),
        "c4_05": ([act("write_card")], {}, [hands("card", sec=4, wait=True)]),                    # 7월 27일 → 줄 긋고 8월 12일
        "c4_06": ([act("shoot_down_crowd")], {}, [body("stand")]),
        "c4_07": ([act("palm_glass_then_hold_two_fingers"), wait(3.6), comp(side="right", dist=42), hands("hold_fingers"), body("cap", speed=120)], {}, []),
        "c4_08": ([act("let_go_walk"), comp(on=False), hands("pocket", sec=1.6), body("free")], {}, []),
        # ── 5장 ──
        "c5_02": ([comp(side="right", dist=40), act("share_umbrella")], {}, [act("tap_mailbox")]),   # 우체통 자리에서 톡톡(맥에서 우체통 앞에 맞춤)
        "c5_03": ([comp(on=False), door("kiri_back", open=True), act("catch")], {}, []),
        "c5_04": ([act("umbrella_close", wait=True), act("palm_wall_talk")], {}, []),
        "c5_05": ([act("phone_look")], {}, [act("laugh")]),
        "c5_06": ([comp(side="right", dist=40), act("share_umbrella")], {}, []),
        "c5_07": ([act("look_up_rail_kiss")], {3: [act("kiss")]}, []),                            # '잃어버리기만 해 봐' 바로 뒤, 0.6초
        "c5_08": ([comp(on=False), act("walk_away_bridge")], {}, []),
        # ── 6장(2036): 손만 ──
        "c6_01": ([], {}, [hact("take"), hands("umbrella")]),                                     # 분실물 통에서 집어 폄 → 6장 내내 검정 우산
        "c6_03": ([hands("palm_wall_stop", sec=3, wait=True), hands("umbrella")], {}, []),         # 대려 해도 벽 앞에서 멈춤
        "c6_05": ([hands("camera_low", sec=3, wait=True), hands("umbrella")], {}, []),            # 카메라를 가슴 아래로(D2_eye)
        "c6_07": ([door("kiri_back", locked=True), door("kiri_front", open=True)], {}, []),
        "c6_09": ([], {}, [hands("palm_wall", sec=6, wait=True), hands("umbrella")]),            # 기차 오면 손이 저절로 벽에
        "c6_12": ([hands("camera_low", sec=2, wait=True), hands("umbrella")], {}, []),            # 카메라를 들면 저절로 내려감
        "c6_13": ([body("stop_near", at=at([162.68, 72.41, 2.12]), r=600, ramp=500)], {}, [body("free")]),   # 골목 입구에서 발이 멈춤(거리 맥에서 확인)
        # ── 끝 장 ──
        "c7_01": ([hands("none"), hact("place"), hact("place"), hact("place")], {}, []),          # 노트·카메라·필름을 책상 위에 하나씩
        "c7_03": ([], {}, [hact("place"), door("junbishitsu", open=True)]),                        # 쪽지를 뒤집어 놓으면 준비실 문
        "c7_04": ([hact("faucet"), hact("pour"), hact("tank_invert")], {}, []),                    # 암실: 물 → 약품 → 탱크 뒤집기
        "c7_06": ([hact("clip_print")], {}, []),                                                   # 23번을 줄에 집게로
    }


_CACHE = {}


def acts(sid, at):
    """(pre, mid, post) — 없으면 빈 것."""
    if "t" not in _CACHE: _CACHE["t"] = table(at)
    return _CACHE["t"].get(sid, ([], {}, []))


def check(scenes):
    """장면표의 shiori.anim 중 표에 안 쓰인 것 · 표에 있는데 장면표에 없는 id 를 알려 줌."""
    used = set()
    t = table(lambda x: x)
    for pre, mid, post in t.values():
        for s in pre + post + [x for v in mid.values() for x in v]:
            if s["t"] == "act" and s.get("anim"): used.add(s["anim"])
    ids, anims = set(), set()
    for ch in scenes["chapters"]:
        for sc in ch["scenes"]:
            ids.add(sc["id"])
            a = (sc.get("shiori") or {}).get("anim")
            if a: anims.add(a)
    return sorted(anims - used), sorted(set(t) - ids)


if __name__ == "__main__":
    import json, sys
    sc = json.load(open(sys.argv[1] if len(sys.argv) > 1 else "docs/story/scenes_v10.json"))
    missing, unknown = check(sc)
    print("표에 안 쓰인 장면표 동작:", missing or "없음")
    print("장면표에 없는 id:", unknown or "없음")
