#!/bin/bash
# 지적 게임: 지적 폴더(핀·화면·도장)를 깃 가지 review-pins 로 올림. 게임 안 F9 가 부름.
#   tools/review/send.sh [지적 폴더] [저장소 폴더]
# 지적 폴더는 이 저장소와 따로인 작은 깃 폴더(가지 하나, 코드 없음). 처음 부르면 알아서 만듦.
# 마지막 줄이 게임 화면에 뜸. 실패해도 지적 파일은 그대로 남음.
set -u
DIR="${1:-${HARE_REVIEW_DIR:-$HOME/hare-cache/review-pins}}"
REPO="${2:-$(cd "$(dirname "$0")/../.." && pwd)}"
BR=review-pins
export GIT_TERMINAL_PROMPT=0
mkdir -p "$DIR/pins" "$DIR/shots"
cd "$DIR" || { echo "폴더 없음: $DIR"; exit 2; }
URL="${HARE_REVIEW_REMOTE:-$(git -C "$REPO" remote get-url origin 2>/dev/null)}"
[ -n "$URL" ] || { echo "저장소 주소를 모름($REPO)"; exit 2; }

if [ ! -d .git ]; then
  git init -q . || { echo "git init 실패"; exit 2; }
  git symbolic-ref HEAD refs/heads/$BR
  git remote add origin "$URL"
  [ -n "$(git config user.name)" ] || git config user.name "$(git -C "$REPO" config user.name || echo reviewer)"
  [ -n "$(git config user.email)" ] || git config user.email "$(git -C "$REPO" config user.email || echo reviewer@localhost)"
  if git fetch -q origin $BR 2>/dev/null; then          # 이미 올린 적 있음(폴더를 새로 만든 경우) → 이어 붙임
    git reset -q --mixed FETCH_HEAD
    git ls-files -d -z | xargs -0 -r git checkout -q --
  fi
else
  git remote set-url origin "$URL"
fi

[ -f README.md ] || printf '# 지적 게임 핀\n\n게임 안에서 꽂은 지적. pins/<id>.json + shots/<id>.jpg, 조각 합격 도장 stamps.json.\n읽기: 저장소에서 `python3 tools/review/pins.py`\n' > README.md
git add -- pins shots README.md 2>/dev/null
[ -f stamps.json ] && git add -- stamps.json
N=$(ls pins/*.json 2>/dev/null | wc -l | tr -d ' ')
if ! git diff --cached --quiet 2>/dev/null || ! git rev-parse -q --verify HEAD >/dev/null; then
  git commit -q -m "지적 ${N}개 ($(date '+%m-%d %H:%M'))" || { echo "커밋 실패"; exit 3; }
fi
if git fetch -q origin $BR 2>/dev/null; then
  git rebase -q FETCH_HEAD 2>/dev/null || { git rebase --abort 2>/dev/null; echo "올라가 있는 것과 안 맞음 — 스레드에 알려 주세요"; exit 4; }
fi
for i in 1 2 3; do
  if git push -q origin HEAD:refs/heads/$BR 2>/tmp/hare_review_push.log; then
    echo "지적 ${N}개 올림 ($(git rev-parse --short HEAD))"; exit 0
  fi
  sleep $((i * 2))
done
echo "올리기 실패: $(tail -1 /tmp/hare_review_push.log | cut -c1-120)"
exit 5
