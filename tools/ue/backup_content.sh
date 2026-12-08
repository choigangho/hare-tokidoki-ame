#!/bin/zsh
# 깃허브에 안 올라가는 언리얼 작업물(ue/Asagiri/Content — 맵·Fab 에셋·재질)을 구글 드라이브에 압축본으로 백업한다.
#   tools/ue/backup_content.sh          # 드라이브 "내 드라이브/hare-backup/" 에 Asagiri_Content_<날짜시각>.zip
#   KEEP=10 tools/ue/backup_content.sh  # 남길 개수(기본 7, 오래된 것부터 지움)
#   BACKUP_DIR=/어딘가 tools/ue/backup_content.sh   # 다른 곳에 저장
# 언리얼 에디터를 끈 상태에서 돌리는 게 안전(쓰는 중인 파일이 반쯤 담길 수 있음).
set -e
ROOT=${0:A:h:h:h}
SRC=$ROOT/ue/Asagiri/Content
KEEP=${KEEP:-7}
if [[ -z $BACKUP_DIR ]]; then
  drive=( ~/Library/CloudStorage/GoogleDrive-*(N/) )
  (( ${#drive} )) || { echo "구글 드라이브 폴더를 못 찾음(~/Library/CloudStorage/GoogleDrive-*)"; exit 1; }
  mine=( $drive[1]/*(N/) )          # '내 드라이브'(My Drive) — 이름이 언어마다 달라서 첫 폴더
  BACKUP_DIR=$mine[1]/hare-backup
fi
mkdir -p "$BACKUP_DIR"
pgrep -q UnrealEditor && echo "주의: 언리얼 에디터가 켜져 있음(가능하면 끄고 다시)"
stamp=$(date +%Y%m%d_%H%M)
out="$BACKUP_DIR/Asagiri_Content_$stamp.zip"
tmp=${TMPDIR:-/tmp}/Asagiri_Content_$stamp.zip    # 로컬에서 다 만든 뒤 옮김(드라이브가 반쪽 파일을 올리지 않게)
( cd "$SRC/.." && zip -qr -X "$tmp" Content )
mv "$tmp" "$out"
echo "백업: $out ($(du -h "$out" | cut -f1))"
# 오래된 것 정리
old=( "$BACKUP_DIR"/Asagiri_Content_*.zip(N.Om) )
(( ${#old} > KEEP )) && for f in $old[1,$(( ${#old} - KEEP ))]; do rm -f "$f"; echo "지움(오래됨): ${f:t}"; done
ls "$BACKUP_DIR" | wc -l | xargs echo "드라이브 백업 개수:"
