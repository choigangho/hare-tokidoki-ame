#!/usr/bin/env python3
"""소리 이벤트 표(game10/sound/events.json) 검사 + 빠진 소리 점검표.

  python3 tools/sound/check_events.py            표 모양 검사(틀리면 종료 코드 1) + 빠진 파일·문서 누락 목록(알림만)
  python3 tools/sound/check_events.py --strict   빠진 파일도 오류로
  python3 tools/sound/check_events.py --report out.md   점검표를 마크다운으로 저장

찾는 곳은 표 fx_dirs 와 같음(저장소 안 assets/audio/{foley,sfx}). {DATA}(sync.py 결과)는 클라우드에 없어 건너뜀.
문(wood/metal/slide × open/close)·카메라(cam_*)처럼 코드가 이름을 조립하는 것도 같이 펼쳐 봄.
"""
import json, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TABLE = ROOT / "game10/sound/events.json"
DOC = ROOT / "docs/design/v10/SOUND10.md"
CAM = ["raise", "lower", "focus", "mirror_return", "shutter_dry", "lever_return", "lever_stuck", "rewind_pull",
       "door_open", "cartridge_in", "film_leader", "door_close"]   # FilmCamera 신호(shutter_film·film_advance 는 이름 그대로)
errors, warns = [], []


def err(m): errors.append(m)


def main():
    strict = "--strict" in sys.argv
    report = sys.argv[sys.argv.index("--report") + 1] if "--report" in sys.argv else None
    try:
        t = json.loads(TABLE.read_text(encoding="utf-8"))
    except Exception as e:
        print(f"[오류] events.json 못 읽음: {e}"); return 1

    # --- 모양 검사
    for k in ["buses", "fx_dirs", "fx_alias", "fx_default", "pool", "steps", "rain", "rooms", "beds", "voice",
              "hands", "doors", "wall_rub", "lights", "bunker", "events"]:
        if k not in t: err(f"구역 없음: {k}")
    if errors:
        return finish(strict, report, {}, {}, set())
    for b in ["ambient", "sfx", "voice", "music"]:
        if b not in t["buses"]: err(f"buses.{b} 없음")

    def num(path, v):
        if not isinstance(v, (int, float)) or isinstance(v, bool): err(f"{path}: 숫자가 아님 ({v!r})")
        return v

    def db(path, v):
        if num(path, v) is not None and isinstance(v, (int, float)) and not (-60 <= v <= 12):
            err(f"{path}: dB 가 이상함 ({v}) — 선형 값(0~1)을 그대로 넣지 않았는지")

    refs = {}   # 소리 이름 → 어디서 부르나

    def ref(name, where): refs.setdefault(name, []).append(where)

    for act, cues in t["hands"]["acts"].items():
        for i, c in enumerate(cues):
            if len(c) != 3: err(f"hands.acts.{act}[{i}]: [초, 이름, dB] 세 칸이어야"); continue
            num(f"hands.acts.{act}[{i}].초", c[0]); db(f"hands.acts.{act}[{i}]", c[2]); ref(c[1], f"손 {act}")
        ts = [c[0] for c in cues if len(c) == 3]
        if ts != sorted(ts): err(f"hands.acts.{act}: 초가 오름차순이 아님")
    for i, c in enumerate(t["hands"]["poses"]):
        if len(c) != 4: err(f"hands.poses[{i}]: [이전, 새, 이름, dB] 네 칸이어야"); continue
        db(f"hands.poses[{i}]", c[3]); ref(c[2], f"손 자세 {c[0]}→{c[1]}")
    d = t["doors"]
    for k in ["open_db", "close_db", "stuck_db"]: db(f"doors.{k}", d.get(k))
    kinds = [x[0] for x in d["kinds"]] + [d["default_kind"]]
    for kd in kinds:
        ref(kd + "_open", "문"); ref(kd + "_close", "문")
    ref("door_stuck", "문 끼임")
    l = t["lights"]
    for k, v in l.items():
        if k.endswith("_db"): db(f"lights.{k}", v)
    for n, k in [("fluo_switch", "fluo_switch_db"), ("fluo_start", "fluo_start_db"), ("fluo_fail", "fluo_fail_db"),
                 ("fluo_off", "fluo_off_db"), ("fluo_flicker", "fluo_flicker_db"), ("torch_click", "torch_click_db"),
                 ("torch_dead", "torch_off_db")]:
        if k not in l: err(f"lights.{k} 없음")
        ref(n, "방공호 불·손전등")
    for x in t["bunker"]["drip_db"]: db("bunker.drip_db", x)
    if len(t["bunker"]["drip_db"]) != 2 or t["bunker"]["drip_db"][0] > t["bunker"]["drip_db"][1]:
        err("bunker.drip_db: [작은, 큰] 두 칸이어야")
    ref(t["bunker"]["drip_event"], "물방울"); ref(t["wall_rub"]["event"], "벽 쓸림")
    s = t["steps"]
    db("steps.player_db", s["player_db"]); db("steps.shiori_db", s["shiori_db"])
    for room, n in s["room_override"].items(): ref(n, f"발소리 {room}")
    for n in t["rain"]["loops"]: ref(n, "비 고리(data)")
    for kind, v in t["rooms"]["kinds"].items():
        for k in ["size", "wet", "damp"]:
            if not 0 <= num(f"rooms.kinds.{kind}.{k}", v.get(k)) <= 1: err(f"rooms.kinds.{kind}.{k}: 0~1 이어야")
    if "outdoor" not in t["rooms"]["kinds"]: err("rooms.kinds.outdoor 없음(바깥 기본값)")
    for n, a in t["fx_alias"].items(): ref(a, f"별명 {n}(data)")
    for n, ev in t["events"].items():
        if n.startswith("_"): continue
        if "db" in ev: db(f"events.{n}.db", ev["db"])
        if ev.get("bus", "sfx") not in t["buses"]: err(f"events.{n}.bus: 모르는 버스")
        ref(n, "events 표")
    hum = (l["hum_bed"], "beds")
    # --- 파일 찾기(저장소 안)
    dirs = [Path(x.replace("res://", str(ROOT) + "/")) for x in t["fx_dirs"] if "{DATA}" not in x]
    def has_fx(n):
        for dd in dirs:
            if any((dd / f"{n}{e}").exists() for e in (".ogg", ".wav")): return True
            if any((dd / f"{n}_0{e}").exists() for e in (".ogg", ".wav")): return True
        return False
    beds = {p.stem for p in (ROOT / "assets/audio/beds").glob("*.ogg")}
    missing = {}
    for n, where in sorted(refs.items()):
        if n in beds or all(w.endswith("(data)") for w in where): continue   # 빗소리·옛 셔터는 sync.py 가 data/ 로 만듦
        if not has_fx(n): missing[n] = sorted(set(where))
    if not (hum[0] in beds): missing[hum[0]] = ["바탕 고리(beds)"]
    for c in CAM:
        if not has_fx("cam_" + c): missing["cam_" + c] = ["필름 카메라"]
    doc = DOC.read_text(encoding="utf-8") if DOC.exists() else ""
    undoc = {n for n in refs if n not in doc and not all(w.endswith("(data)") for w in refs[n]) and not n.endswith(("_open", "_close"))}
    return finish(strict, report, refs, missing, undoc)


def finish(strict, report, refs, missing, undoc):
    lines = ["# 소리 점검표 (tools/sound/check_events.py)", ""]
    lines.append(f"표가 부르는 소리 이름 {len(refs)}개 중 저장소 안(assets/audio)에 파일이 없는 것 {len(missing)}개.")
    lines.append("(클라우드에 없는 `data/audio/fx` 에 있을 수도 있음 — 맥에서 다시 확인)\n")
    if missing:
        lines += ["| 이름 | 부르는 곳 |", "|---|---|"] + [f"| {n} | {', '.join(w)} |" for n, w in missing.items()]
    if undoc:
        lines += ["", "SOUND10.md 에 이름이 안 나온 것: " + ", ".join(f"`{n}`" for n in sorted(undoc))]
    text = "\n".join(lines)
    if errors:
        print("[표 오류]"); [print(" -", e) for e in errors]
    print(text)
    if report:
        Path(report).write_text(text + "\n", encoding="utf-8"); print(f"\n저장: {report}")
    bad = bool(errors) or (strict and bool(missing))
    print("\n결과:", "실패" if bad else "통과")
    return 1 if bad else 0


sys.exit(main())
