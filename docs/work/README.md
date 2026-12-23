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
- 전체 지도 검사는 시간이 걸리므로 생성기나 동선이 바뀌었을 때 실행한다. 성능은 [맥 검사](../world/README.md#검사)로 확인한다.

## 이전 PR을 검토할 때

2026-12-22에 변경 내용을 확인한 결과다. 옛 경로(`game10/`, `tools/ue/` 등)를 그대로 병합하면 과거 프로젝트가 되살아난다.

- **#60 병합 금지**: 색면 재제작판이라 본편 구역 파일 등 653개를 지운다. `tools/validation/`과 `experiments/f6-legacy/`의 코드·문서만 옮기고 거리 사진이 든 이미지는 뺀다.
- **#41 음향**: 본편 `game/modules/story/Sound10.gd`를 이벤트 표와 부품으로 나눈 것이다. 이야기를 이식할 때 옮긴다. 바탕 가지 `claude/project-thread-wtznh0`도 함께 보존한다.
- **#30 시험판**: 첫 만남과 방공호 장면이다. 이야기를 이식할 때 참고한다. 설명보다 뒤의 미완성 커밋이 들어 있다.
- **#49 현장 표시**: F9로 자리·방향·화면을 저장하는 72줄짜리 도구다. 필요하면 `game/`에 맞춰 새로 옮긴다.
- **#50·#51·#57·#58**: 지금은 쓰지 않는 관제실과 지적 게임용이다.

## 공동 작성자

커밋 작성자는 사용자로 두고 저장소에서 확인된 GitHub 비공개 주소를 사용한다. 클라우드에서 작성자가 AI로 설정돼 있으면 이 저장소에서만 사용자 계정과 비공개 주소를 설정한다. 메일 보호는 끄지 않는다.

메시지 마지막에 빈 줄을 두고 실제 참여한 AI에 해당하는 줄만 붙인다.

```text
Co-Authored-By: Codex <codex@openai.com>
Co-Authored-By: Claude <noreply@anthropic.com>
Co-Authored-By: Antigravity <334007313+antigravity-for-github[bot]@users.noreply.github.com>
```
