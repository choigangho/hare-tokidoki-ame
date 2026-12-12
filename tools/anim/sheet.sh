#!/bin/bash
# 시오리 확인 사진: Godot 창을 앞에 띄운 채로 찍어야 함(가려지면 맥이 그리기를 멈춰 같은 그림이 찍힘)
O=${1:-/tmp/shiori_sheet}; rm -rf "$O"; mkdir -p "$O"
cd "$(dirname "$0")/../.." && godot --path . --write-movie "$O/f.png" --fixed-fps 30 --resolution 1280x720 res://tools/anim/ShioriSheet.tscn >/dev/null 2>&1
python3 - "$O" <<'PY'
import sys, glob
from PIL import Image
o=sys.argv[1]; fs=sorted(glob.glob(o+"/f*.png"))
shots=[fs[min(len(fs)-1, 12*i+11)] for i in range(len(fs)//12)]
ims=[Image.open(f).convert("RGB") for f in shots]
w,h=ims[0].size; tw,th=w//2,h//2
crop=lambda im:im.crop((w//4,0,w*3//4,h)).resize((tw//2*1,th))
s=Image.new("RGB",(tw//2*4,th*2),"white")
for i,im in enumerate(ims[:8]): s.paste(crop(im),((i%4)*(tw//2),(i//4)*th))
s.save(o+"/sheet.jpg",quality=88); print(o+"/sheet.jpg", len(fs))
PY
