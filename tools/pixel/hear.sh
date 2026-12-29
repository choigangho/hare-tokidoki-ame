#!/bin/bash
# 가게 영상의 소리만 빨리 뽑아 그림 영상에 입힌다. 그림은 다시 그리지 않는다.
#   bash tools/pixel/hear.sh 영상이름 장수 소리없는.mp4 받을.mp4
set -e
cd "$(dirname "$0")/../.."
name=$1; n=$2; raw=${RAW:-$(mktemp -d)}; mkdir -p "$raw"
VK_ICD_FILENAMES=${VK_ICD_FILENAMES:-/usr/share/vulkan/icd.d/lvp_icd.json} timeout 900 xvfb-run -a -s "-screen 0 640x360x24" ${GODOT:-/opt/godot/Godot_v4.8-stable_linux.x86_64} --path game --rendering-method forward_plus --resolution 64x36 --fixed-fps 15 --write-movie "$raw/x.avi" res://pixel/Street.tscn -- --film "$raw" "$name" 0 "$n" 100000 --hear "$raw/x.f32" > "$raw/log" 2>&1 || true
grep -E "SCRIPT ERROR|소리 없음|Parse Error" -A3 "$raw/log" | head -20 || true
ls -la "$raw" | tail -4
ffmpeg -v error -y -f f32le -ar 48000 -ac 2 -i "$raw/x.f32" "$raw/x.wav"
[ -f "$3" ] && ffmpeg -v error -y -i "$3" -i "$raw/x.wav" -map 0:v -map 1:a -c:v copy -af "volume=6dB,alimiter=limit=.8:level=0" -c:a aac -b:a 160k -shortest -movflags +faststart "$4"
cp "$raw/x.wav" "${4%.mp4}.wav"
ls -la "${4%.mp4}".*
