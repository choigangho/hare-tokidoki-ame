"""이유물(features.json: 길이 꺾이는 까닭) 중 나무를 카드 나무(megatree.py)로 세우기(켜 둔 에디터에서).

    python3 tools/ue/make_meshes.py        # features.json (블록아웃 나무는 안 만듦, BLOCKOUT_TREES=1 이면 만듦)
    python3 tools/ue/uemcp.py py tools/ue/live/features.py
- 종류는 사용자 방침대로 적게(벚나무·편백 두 종), 크기는 공간에 맞게(2026-12-09 사용자 OK):
  마당 나무 3~5 m, 공원·학교 벚나무 7~9 m, 편백 8~10 m.
- big_tree(골목이 뿌리를 피해 도는 묵은 나무) → 벚나무 약 8 m, kaki(뒤뜰 나무) → 작은 편백 약 5 m.
- 사당·우물·바위는 블록아웃 그대로(재질은 ue_dress.py 의 F_*). 다시 돌리면 그 종류 나무만 새로 세움.
"""
import os, json
H = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(H)))
FEAT = json.load(open(os.path.join(ROOT, "ue/Asagiri/Import/features.json")))
KIND = {"big_tree": ("Yoshino_Cherry", 1.15), "kaki": ("Japanese_Cypress", 0.18)}   # 종류 → (메가플랜트, 줄기 배율)
by = {}
for f in FEAT:
    if f["type"] not in KIND: continue
    tree, sc = KIND[f["type"]]
    x, y = f["at_cm"][0] / 100.0, -f["at_cm"][1] / 100.0
    by.setdefault(tree, []).append([round(x, 2), round(y, 2), sc, "TREE_%s_%s" % (tree, f["id"])])
src = os.path.join(H, "megatree.py")
for tree, sites in by.items():
    os.environ["TREE_NAME"] = tree
    os.environ["TREE_SITES"] = json.dumps(sites)
    exec(compile(open(src).read(), src, "exec"), {"__file__": src, "__name__": "__main__"})
os.environ.pop("TREE_SITES", None)
