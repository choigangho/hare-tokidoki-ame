#!/bin/zsh
# agy(Antigravity CLI)로 이 저장소 작업 이어 하기. 규칙은 저장소 루트 AGENTS.md 를 agy 가 자동으로 읽음.
#   tools/agy.sh            새 대화(빈 프롬프트에서 시작)
#   tools/agy.sh go         새 대화 + "AGENTS.md 남은 일 1번부터" 첫 지시
#   tools/agy.sh -c         지난 대화 이어 하기 (그 밖의 인자는 agy 로 그대로)
# 모델 바꾸기: AGY_MODEL=gemini-4-neon-xhigh tools/agy.sh   (목록: agy models)
# 폰에서 따라오기(원격): AGY_REMOTE=1 tools/agy.sh go
cd "${0:A:h}/.."
args=(--model "${AGY_MODEL:-gemini-4-neon-high}")
[[ -n "${AGY_REMOTE:-}" ]] && args+=(--remote-control)
if [[ "${1:-}" == go ]]; then
  shift
  exec /opt/homebrew/bin/agy "${args[@]}" "$@" -i "AGENTS.md 를 먼저 끝까지 읽고, '2. 지금 상태'의 남은 일 1번부터 이어서 진행해줘. 구역 하나 끝낼 때마다 검사·커밋·푸시하고 한국어로 짧게 보고(반대 의견 포함)."
fi
exec /opt/homebrew/bin/agy "${args[@]}" "$@"
