# 게임으로 해 보기 — 세 가지 방법

에디터는 8 GB 맥에서 가볍게 돌도록 포워드 렌더링·루멘 끔(`LOWSPEC.md`)으로 고정. **게임 화질은 에디터 밖에서** 올림.

| 방법 | 명령(저장소 루트) | 화질 | 걸리는 시간 |
|---|---|---|---|
| 에디터 안 플레이(PIE) | 에디터 ▶ 또는 `PLAY_START=1 python3 tools/ue/uemcp.py py tools/ue/live/play.py` | 에디터 설정 그대로(낮음) | 바로 |
| 에디터 없이 게임 창 | `tools/ue/play_game.sh` | 포워드 렌더링 + 높음 프리셋(F7) | 에디터 닫고 1분 |
| **내보낸 게임(.app)** | `tools/ue/package_play.sh` → `open ~/Games/Asagiri/Mac/Asagiri.app` | **디퍼드 + 루멘 전역 조명·반사 + 화면 반사(SSR)** | 처음 1시간 안팎(셰이더 굽기), 다음부터 10~20분 |

## 내보낸 게임이 다른 점

- `package_play.sh` 가 내보내는 동안만 `Config/DefaultEngine.ini` 에 `tools/ue/play/engine_play.ini` 를 덮어씀(끝나면 되돌림) → 에디터는 계속 가벼운 포워드.
- 디퍼드라서 되는 것: 유리창·물웅덩이·젖은 바닥에 불빛·사람이 비침(루멘 반사/SSR), 그늘(AO), 전역 조명(골목 안쪽이 하늘빛·벽 반사로 밝아짐).
- 에디터가 메모리를 안 먹으니 8 GB 에서도 텍스처 풀 900 MB 까지.
- 키: F5 가벼움(루멘 끔, SSR 낮게) / F6 보통(루멘 GI + SSR) / F7 높음(루멘 GI + 루멘 반사). 고른 값은 저장됨.
- 땅 젖음(`M_Wet`, `MPC_Weather`)·필름 화면(2026 장) 등은 PIE 와 같음.

## 조작

WASD 걷기 · 마우스 보기 · Shift 달리기 · Space 점프(막힌 턱은 앞으로 밀고 있으면 손 짚고 오름) · E 말 걸기 · F/왼클릭 사진 · Tab 노트 · Enter 대사 넘김 · R 막혔을 때 · F5/F6/F7 화질 · Esc 나가기.

## 안 될 때

- 내보내기 로그: `/tmp/_asa_package.log`. `BUILD SUCCESSFUL` 이 없으면 끝부분 `Error` 줄을 봄.
- 게임 로그: `~/Library/Logs/Asagiri/Asagiri.log`.
- 내보내는 중에 꺼졌으면 `ue/Asagiri/Config/DefaultEngine.ini.editor_backup` 이 남아 있을 수 있음 → 그걸 `DefaultEngine.ini` 로 되돌림.
