#!/usr/bin/env python3
"""Poly Haven(CC0) 표면을 FabLibrary 모양 폴더로 받음 → sync.py 의 fab() 이 퀵셀처럼 색인(fab_index.json).

    python3 tools/godot10/get_polyhaven.py [FAB_DIR=~/hare-cache/FabLibrary]

폴더 = <이름>-ph/<id>_1k/<id>_1k.gltf + textures/(diff·nor_gl·arm). 실제 크기는 meta_ph.json(physicalSize) 로 sync 가 읽음.
arm(AO·거칠기·금속) 이 없는 것은 거칠기 그림으로 만들어 끼움(Mats10 이 B·N·ORM 셋을 요구).
mat_plan.json 의 "fab" 에 <이름> 을 적으면 그 칸이 이 표면을 씀.
"""
import json, os, sys, urllib.request

ASSETS = {            # 이름(mat_plan fab) : (Poly Haven id, 한 장 실제 크기 m)
    "Lichen_Rock": ("lichen_rock", 2.0),             # 마감 낱돌(석축·間知石) — 줄눈 없는 풍화 돌
    "Brown_Mud_Rocks": ("brown_mud_rocks_01", 1.3),  # 돌 틈 흙(F_joint)
}
FAB = os.path.expanduser(sys.argv[1] if len(sys.argv) > 1 else os.environ.get("FAB_DIR", "~/hare-cache/FabLibrary"))
UA = {"User-Agent": "hare-tools"}


def get(url, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if os.path.exists(path): return
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA)) as r:
        open(path, "wb").write(r.read())


def main():
    for name, (pid, size) in ASSETS.items():
        top = os.path.join(FAB, name + "-ph")
        d = os.path.join(top, pid + "_1k")
        files = json.load(urllib.request.urlopen(urllib.request.Request("https://api.polyhaven.com/files/" + pid, headers=UA)))
        g = files["gltf"]["1k"]["gltf"]
        gpath = os.path.join(d, os.path.basename(g["url"]))
        get(g["url"], gpath)
        for rel, v in g["include"].items():
            get(v["url"], os.path.join(d, rel))
        gj = json.load(open(gpath))
        if not any("arm" in im["uri"] for im in gj["images"]):
            from PIL import Image
            for im in gj["images"]:
                if "rough" in im["uri"]:
                    r = Image.open(os.path.join(d, im["uri"])).convert("L")
                    arm = im["uri"].replace("rough", "arm")
                    Image.merge("RGB", (Image.new("L", r.size, 255), r, Image.new("L", r.size, 0))).save(os.path.join(d, arm), quality=92)
                    im["uri"] = arm
            json.dump(gj, open(gpath, "w"))
        json.dump({"physicalSize": "%sx%s" % (size, size), "source": "Poly Haven %s (CC0)" % pid}, open(os.path.join(top, "meta_ph.json"), "w"))
        print("[ph]", name, "←", pid)


main()
