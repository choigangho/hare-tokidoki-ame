# 작업 이어가기

커밋된 작업은 Git 기록, 다음 작업자가 필요한 미완료 내용은 짧은 메모로 확인한다. 저장소 루트에서 실행한다.

```sh
python3 tools/agent/handoff.py game/world/districts/harbor
python3 tools/agent/handoff.py --save 항구 --done "창가 선반 배치" --check "왕복 통과, 화면 미확인" --next "시선 높이 확인" game/world/districts/harbor
python3 tools/agent/handoff.py --close 항구
```

경로를 생략한 조회는 전체 작업을 요약한다. 같은 이름으로 저장하면 이전 메모를 교체한다. 메모는 이 작업 폴더의 `docs/work/.local/`에만 남는다. 경로가 겹치면 안내하며 수정 자체를 막지 않는다. 다른 작업 폴더나 기기로 넘길 때는 PR 또는 이슈 한 곳에 필요한 요약을 남긴다.

## Git 운영

- 독립 작업이 겹칠 때만 `git worktree add -b world/harbor ../hare-harbor main`처럼 분리한다. 같은 구역을 수정하기 전에 이미 작업 중인 파일과 미커밋 변경을 확인한다.
- 수정이 끝나면 변경한 파일만 지정하고 검사 결과를 커밋이나 PR에 기록한다. 오래 남는 버그·결정이 필요한 작업은 GitHub Issues에서 관리한다. 보드에 수동으로 중복 기록하지 않는다.
- 완성된 플레이 구간은 태그로 남긴다. 생성물과 실행 압축본은 커밋하지 않는다. 새 대형 원본이 생길 때만 LFS 용량과 비용을 검토한다.
- 전체 지도 검사는 시간이 걸리므로 생성기나 동선이 바뀌었을 때 실행한다.

## 공동 작성자

커밋 작성자는 사용자로 두고 저장소에서 확인된 GitHub 비공개 주소를 사용한다. 클라우드에서 작성자가 AI로 설정돼 있으면 이 저장소에서만 사용자 계정과 비공개 주소를 설정한다. 메일 보호는 끄지 않는다.

메시지 마지막에 빈 줄을 두고 실제 참여한 AI에 해당하는 줄만 붙인다.

```text
Co-Authored-By: Codex <codex@openai.com>
Co-Authored-By: Claude <noreply@anthropic.com>
Co-Authored-By: Antigravity <334007313+antigravity-for-github[bot]@users.noreply.github.com>
```
