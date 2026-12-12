"""v11 집 목록 씨앗: 실제 집 윤곽 중 플레이 범위(roles.PLAY) 안팎 20 m 것을 houses.json 으로.
이 목록이 pads.py 의 입력. 실제 윤곽은 "여기쯤 집터"라는 출발점일 뿐 — 항목을 고치거나(poly), 빼거나, 새로 넣어도 됨.
src: seed(실제 윤곽 그대로) / edit(손봄) / new(새로 넣음). 바꿔 끼울 곳(학교·신사 등)은 role 에 역할표 id.
python3 houses.py data/base.json data/houses.json
"""
import sys, json
from shapely.geometry import Polygon, Point
from roles import PLAY, ROLES
J = json.load(open(sys.argv[1])); P = Polygon(PLAY).buffer(20)
rp = [(r["id"], Polygon(r["poly"])) for r in ROLES if r.get("poly") and r.get("change") == "바꿔 끼움"]
out, canopies = [], []
for b in J["buildings"]:
    if len(b["poly"]) < 4: continue
    g = Polygon(b["poly"]).buffer(0)
    if g.area < 3 or not P.contains(g.centroid): continue
    role = next((i for i, q in rp if q.contains(g.centroid)), None)
    if str(b.get("ft")) == "3111":                     # 無壁舎(벽 없는 지붕: 승강장 지붕·차고·종루) = 집 단 없음, 따로
        canopies.append(dict(id=b["id"], poly=b["poly"], ft=b.get("ft"), role=role)); continue
    out.append(dict(id=b["id"], poly=b["poly"], ft=b.get("ft"), src="seed", role=role))
json.dump(dict(note="집 목록(갈아 끼움). 씨앗 = 국토지리원 1:2500 집 윤곽", houses=out, canopies=canopies), open(sys.argv[2], "w"))
print("집", len(out), "| 벽 없는 지붕", len(canopies), "| 바꿔 끼울 자리 안", sum(1 for h in out if h["role"]))
