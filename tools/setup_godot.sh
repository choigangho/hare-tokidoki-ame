#!/usr/bin/env bash
# Godot 4.8(2026-12-13 4.7.2 → 4.8, 되돌리려면 VER=4.7.2) 헤드리스를 이 컨테이너에 준비(클라우드 스레드용). 맥에서는 필요 없음.
#   tools/setup_godot.sh             실행 파일만(공유 폴더에 있으면 복사, 없으면 받아서 공유 폴더에도 둠)
#   tools/setup_godot.sh --templates 내보내기 템플릿(윈도우·리눅스 x86_64 + 맥, 공유 폴더에 둘로 나눠 둠)
#   tools/setup_godot.sh --check     준비 + 저장소 가져오기·GDScript 오류 검사(한 줄 명령)
set -euo pipefail
VER=${GODOT_VER:-4.8}
BIN=Godot_v${VER}-stable_linux.x86_64
TPZ=Godot_v${VER}-stable_export_templates.tpz
URL=https://github.com/godotengine/godot/releases/download/${VER}-stable
SHARE=/mnt/project-files/tools/godot
TPL=tpl_; [ "$VER" = "4.7.2" ] || TPL=tpl_${VER}_     # 공유 폴더 템플릿 zip 이름(판마다 따로)
LOCAL=/opt/godot
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$LOCAL"

if [ ! -x "$LOCAL/$BIN" ]; then
  if [ -f "$SHARE/$BIN" ]; then
    cp "$SHARE/$BIN" "$LOCAL/$BIN"
  else
    tmp=$(mktemp -d); curl -sSL -o "$tmp/g.zip" "$URL/$BIN.zip"
    (cd "$tmp" && unzip -q g.zip) && mv "$tmp/$BIN" "$LOCAL/$BIN"; rm -rf "$tmp"
    if [ -d /mnt/project-files ]; then mkdir -p "$SHARE"; cp "$LOCAL/$BIN" "$SHARE/" || true; fi
  fi
  if [ -f "$SHARE/SHA256SUMS" ]; then
    want=$(grep " $BIN\$" "$SHARE/SHA256SUMS" | awk '{print $1}'); got=$(sha256sum "$LOCAL/$BIN" | awk '{print $1}')
    [ "$want" = "$got" ] || { echo "sha256 다름 — $LOCAL/$BIN 지우고 다시"; rm -f "$LOCAL/$BIN"; exit 1; }
  fi
  chmod +x "$LOCAL/$BIN"
fi
ln -sf "$LOCAL/$BIN" /usr/local/bin/godot 2>/dev/null || ln -sf "$LOCAL/$BIN" "$HOME/.local/bin/godot" 2>/dev/null || true
echo "godot: $("$LOCAL/$BIN" --version 2>/dev/null | head -1)"

if [[ " $* " == *" --templates "* ]]; then
  TDIR="$HOME/.local/share/godot/export_templates/${VER}.stable"
  if [ ! -f "$TDIR/version.txt" ]; then
    mkdir -p "$TDIR"
    if [ -f "$SHARE/${TPL}win_linux.zip" ]; then
      # 공유 폴더는 파일 하나 500 MB 제한 → 필요한 것만 둘로 나눠 둠(만들기: 원본 .tpz 에서 windows_*x86_64*·linux_*.x86_64·icudt / macos.zip)
      for z in ${TPL}win_linux.zip ${TPL}macos.zip; do
        [ -f "$SHARE/$z" ] || continue
        tmp=$(mktemp -d); (cd "$tmp" && unzip -q "$SHARE/$z"); cp -r "$tmp"/templates/* "$TDIR/"; rm -rf "$tmp"
      done
    else
      tmp=$(mktemp -d); curl -sSL -o "$tmp/t.tpz" "$URL/$TPZ"
      (cd "$tmp" && unzip -q t.tpz 'templates/version.txt' 'templates/windows_*x86_64*' 'templates/linux_*.x86_64' 'templates/macos.zip' 'templates/icudt_godot.dat')
      cp -r "$tmp"/templates/* "$TDIR/"; rm -rf "$tmp"
    fi
  fi
  echo "templates: $TDIR"
fi

if [[ " $* " == *" --check "* ]]; then
  cd "$ROOT"
  log=$(mktemp)
  python3 tools/validation/check.py
  timeout 600 "$LOCAL/$BIN" --headless --path game --import 2>&1 | tee "$log"
  timeout 300 "$LOCAL/$BIN" --headless --path game --script res://tests/CheckStair.gd 2>&1 | tee -a "$log"
  if grep -E "SCRIPT ERROR|Parse Error|ERROR:|Compile Error" "$log"; then echo "검사 실패 (전체 로그 $log)"; exit 1; fi
  echo "검사 통과 (로그 $log)"
fi
