# 과거 자료 찾기

이전 기준점은 `archive/pre-reorganization` 태그(12ed0729)다. 당시의 루트 프로젝트는 v11 검토용이고 `v12/`가 지금 본편의 원형이다. 옛 폴더를 본편에서 읽지 않는다.

```sh
git show archive/pre-reorganization:AGENTS.md
git worktree add --detach ../hare-before archive/pre-reorganization
```

두 번째 명령은 과거 트리 전체가 필요할 때만 쓴다. 별도 폴더에 생성물은 따라오지 않는다. 언리얼 시기의 Git 이력은 `unreal-archive` 태그에서 찾을 수 있다.

| 이전 | 현재 |
| --- | --- |
| v12/Town12.gd · Walk12.gd | game/world/Town.gd · game/player/Walk.gd |
| v12/Hill12.gd · Coffee12.gd | game/world/districts/hillside/Hill.gd · game/world/districts/harbor/Coffee.gd |
| v12/CheckRoute12.gd · Bench12.gd | game/tests/CheckRoute.gd · game/tests/Bench.gd |
| v12/baked · tools/plan12 | game/generated · tools/world |
| tools/plan11 · tools/ue | 본편이 쓰는 지형과 메시 코드를 tools/terrain · tools/mesh로 분리 |
| game10/data/v11 · game10/ui/fonts | game/assets/map · game/assets/fonts |
| assets/props_v10 · assets/textures | game/assets/props · game/assets/textures |
| game10의 이야기·배우·UI | game/modules/story |

기존 작업 폴더의 Git 제외 자료를 보관할 때는 `legacy/local/`을 쓴다. 이 폴더는 Git에 올라가지 않는다. 원본이 필요한 경우 다른 디스크에도 백업한다. 옛 문서의 경로와 실행 명령은 당시 태그를 기준으로 해석한다.
