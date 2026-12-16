"""연필 지도 데이터: world_v10.json → game/modules/story/ui/map/map_lines.json (작아서 git 에 둠).
  base   = 걸을 수 있는 길(시오리 지도의 바탕선, 세키네가 걸으면 그의 지도에도 그려짐)
  extras = 시오리가 3년간 덧그린 선 7개(날씨별). 바꾸고 싶으면 EXTRAS 표만 고침.
  demo   = 2026 주행로(main_route)의 길 id — 시험 때 걸은 척하는 용도
저장소 루트에서: python3 tools/ui/make_map_data.py"""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
W = json.load(open(os.path.join(ROOT, "docs/design/v10/world_v10.json"), encoding="utf-8"))

# 날씨 → (길 id, 흔적). 설계 문서 D절 표. 길 id 는 world_v10.json 의 paths.
EXTRAS = [
    ("drizzle",  "ROJI02", "가랑비: 갈림길 오른쪽 셋집 골목(옛 방 창문이 보이는 담)"),
    ("sunshower", "HID04", "여우비: 신사 뒤(絵馬)"),
    ("shower",   "SC_tunnel", "소나기: 참배길 찻집 처마"),
    ("heavy",    "SD_cellar", "큰비: 반지하 안쪽 작은 암실"),
    ("clear",    "ROJI05", "그침: 갈림길 왼쪽, 그녀 집 골목"),
    ("tunnel",   "X2", "날씨 무관: 굴다리(늦은 기차 시각)"),
    ("studio",   "INF07", "날씨 무관: 옛길 사진관 옆"),
]
ex_ids = {e[1] for e in EXTRAS}
SKIP_PREFIX = ("SCH:", "INF", "HID", "ROOF")

def r(pts):
    return [[round(p[0], 1), round(p[1], 1)] for p in pts]

paths = {p["id"]: p for p in W["paths"]}
base = []
for p in W["paths"]:
    if p["kind"] == "indoor" or p["id"].startswith(SKIP_PREFIX) or p["id"] in ex_ids:
        continue
    base.append({"id": p["id"], "k": p["kind"], "w": p["w"], "pts": r(p["pts"])})
extras = [{"id": pid, "weather": wx, "note": note, "pts": r(paths[pid]["pts"])} for wx, pid, note in EXTRAS]
demo = []
for a, b, pid in W["main_route"]["steps"]:
    if pid in paths and pid not in demo and not pid.startswith("SCH:") and pid not in ex_ids:
        demo.append(pid)
xs = [q[0] for l in base + extras for q in l["pts"]]
ys = [q[1] for l in base + extras for q in l["pts"]]
out = {"bbox": [min(xs), min(ys), max(xs), max(ys)], "base": base, "extras": extras, "demo": demo,
       "boundary": r(W["boundary"]) if isinstance(W["boundary"][0], list) else []}
fn = os.path.join(ROOT, "game/modules/story/ui/map/map_lines.json")
json.dump(out, open(fn, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
print("WROTE", fn, os.path.getsize(fn), "bytes; base", len(base), "extras", len(extras), "demo", len(demo))
