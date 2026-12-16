# Godot v10 — 맥에서 열고 놀고 내보내기

> v10 당시의 기록이다. 현재 본편은 [루트 안내](../../../README.md)를 따른다.

2026-12-09 언리얼 → Godot 4.7.2 로 돌아옴. 언리얼에서 만든 것(지형·길·집 glb, 재질 계획, 장면표, 소리, 비 텍스처)은 그대로 쓰고,
C++ 감독·동작·소리는 GDScript 로 옮김(`game10/`). 이 문서는 **맥에서 하는 순서**.

## 1. 처음 한 번

1. Godot 4.7.2 (macOS, Standard — .NET 아님)를 godotengine.org 에서 받아 `/Applications/Godot.app` 에 둠.
   명령줄용: `ln -sf /Applications/Godot.app/Contents/MacOS/Godot /usr/local/bin/godot`
2. 저장소 루트에서 데이터 모으기:
   ```
   python3 tools/godot10/sync.py            # ue/Asagiri/Import 에 있는 glb·표 + 장면표 + 소리 + Fab(1K 로 줄여 복사)
   python3 tools/godot10/sync.py --gen      # 설계가 바뀌었으면 생성기부터 다시(몇 분)
   ```
   결과는 `game10/data/`(git 제외). Fab 은 `~/Library/Application Support/com.epicgames.eglv2/FabLibrary` 에서 읽음(`FAB_DIR` 로 바꿀 수 있음).
3. 첫 가져오기(몇 분, 한 번만): `godot --headless --path . --import`
4. 에디터: `godot --path . -e` (또는 Godot.app 에서 `project.godot` 열기). 8 GB 맥이라 **에디터는 하나만**.

## 2. 놀기

- 에디터에서 **F5**(시작 장면 `game10/Main.tscn`). 또는 명령줄 `godot --path .`
- 시험용(명령줄 끝 `--` 뒤): `--chapter=2`(그 장부터) `--step=9`(그 장의 N 번째 단계부터, 앞 마지막 자리로 옮김) `--auto`(자동 걷기) `--quality=0..2` `--notitle` `--uncap`(fps 상한·수직 동기 끔)
- 키: WASD 걷기, Shift 달리기, Space 턱 오르기, C 살짝 웅크림, E 상호작용, F·왼클릭 셔터, 오른클릭 카메라 들기, Tab 노트,
  Enter 대사 넘김, R 막혔을 때 길 앞으로, Esc 멈춤, **F5 가벼움 · F6 보통 · F7 높음**. 게임패드(스팀덱) 같은 자리에 붙음(`game10/Input10.gd`).
- 손으로 자리 고치기: 에디터에서 `game10/Overrides.tscn` 을 새로 만들어 그 안에 노드를 놓으면 Town10 이 마지막에 얹음.
  생성물(`game10/data/`)을 다시 만들어도 이 파일은 안 지워짐. **생성물 glb 를 직접 고치지 말 것**(다음 sync 때 사라짐).

## 3. Godot MCP(에이전트가 에디터를 다룰 때)

`claude mcp add godot -e GODOT_PATH=/Applications/Godot.app/Contents/MacOS/Godot -- npx @coding-solo/godot-mcp`
(npm `@coding-solo/godot-mcp`, 확인 2026-12-09: 에디터 켜기·실행·디버그 출력·장면 만들기·노드 추가·UID 갱신.)
에디터 화면을 직접 보는 건 아니고 실행·로그·장면 파일 편집 위주. 화면 확인은 `--tour` 스크린샷(4절)으로.

## 4. fps·메모리 재기(같은 자리 비교)

```
godot --path . -- --chapter=1 --quality=1 --uncap \
  --tour="24400,-10100,600,200,-3;23193,-9622,420,160,-3;22200,-8000,200,90,-5" --tour-out=/tmp/tour
```
자리(언리얼 cm·도)마다 6초: 1.5~4초 fps 평균·최저, draw call, 삼각형, 메모리를 `/tmp/tour/tour.txt` 에, 4초에 `tour_NN.png`. 끝나면 꺼짐.
**렌더러 비교**: 같은 명령에 `--rendering-method mobile` 을 붙여 한 번 더 → 두 tour.txt 를 비교. Mobile 이 확실히(20%↑) 빠르고
그림 차이(그림자·안개·SSAO)가 견딜 만하면 `project.godot` 의 `config/features` 를 Mobile 로 바꿈.
**2026-12-09 맥(M2 8 GB) 첫 측정 → Mobile 로 바꿈**: 같은 세 자리, 화질 1, 삼각형 600만. Forward+ 38~41 fps(draw 1800~2450),
Mobile 56~64 fps(draw 400~700), 메모리 270 MB·영상 메모리 0.9 GB 비슷. 그림은 거의 같음(Mobile 은 SSAO 없음).
Forward+ 로 되돌릴 땐 `config/features` 와 `[rendering] renderer/rendering_method` 둘 다.
- 퀵셀 원본: Unreal 을 지워 `FabLibrary` 가 없으면 구글 드라이브 `hare-backup/Quixel_FabLibrary_20261209.zip` 을 풀어
  `FAB_DIR=~/hare-cache/FabLibrary python3 tools/godot10/sync.py` (zip 1.5 GB, 풀면 1.8 GB, game10/data/fab 은 320 MB).

## 5. 윈도우판 내보내기(맥에서)

1. 에디터 → 편집기 → 내보내기 템플릿 관리 → 4.7.2 받기(한 번, 약 1.3 GB). 또는 `.tpz` 를 받아 설치.
2. 프로젝트 → 내보내기 → "Windows Desktop" 프리셋(`export_presets.cfg` 에 있음) → 내보내기. 명령줄:
   `godot --headless --path . --export-release "Windows Desktop" export/windows/Hare.exe`
   아이콘을 exe 에 넣으려면 rcedit 이 필요하지만(Wine), 없어도 실행엔 문제없음.
3. 맥판: `--export-release "macOS" export/mac/Hare.zip`(서명 안 함 → 다른 맥에선 우클릭 열기).
`game10/data/` 가 들어가야 하므로 **sync 한 뒤에** 내보냄. 클라우드 GitHub Actions 는 데이터가 없어 코드 검사만 함(7절).

## 6. 플러그인 검토(2026-12-09 확인, 아직 안 넣음)

| 무엇 | 판 | 쓸모 | 판단 |
|---|---|---|---|
| VRM Importer & MToon(V-Sekai godot-vrm) | 4.0+ 호환, 에셋 라이브러리 | 시오리 VRoid → Godot | **넣음**(동작 스레드, `game10/chars/vrm_post_import.gd` 로 툰 → 빛 받는 재질) |
| ProtonScatter | 4.2.0(2026-07), Godot 4.4+, MIT | 에디터에서 손으로 흩뿌리기 | 보류 — 지금은 `scatter.json` 생성기 + MultiMesh 로 충분. 손 배치가 늘면 |
| Terrain3D | 1.0.2, Godot 4.4~4.6+ | 지형 재질 섞기·구멍·LOD | 보류 — 지형은 생성기 glb 가 비탈·옹벽과 맞물려야 해서. 4.7 지원 확인 뒤 원경만 시험할 만함 |
| Decal 노드(엔진 내장) | — | 얼룩·물자국·맨홀 | 씀 — 플러그인 없이 |
| GodotSteam(GDExtension) | 4.23.2(Steamworks 1.65) | 업적·클라우드 저장·스팀덱 입력 | 출시 준비 때. 앱 ID 는 사용자 |

## 7. 출시 준비 목록

- **GitHub Actions**(`.github/workflows/godot.yml`): PR 마다 Godot 4.7.2 받아 가져오기 + `game10/tools/check_scripts.gd`(GDScript 오류).
  손으로 돌리면(workflow_dispatch) 윈도우·맥 빈 판도 만듦(데이터 없는 판, 내보내기 설정 검사용).
- **스팀**(`game10/Steam10.gd`): GodotSteam 이 없거나 `project.godot` 의 `steam/app_id` 가 0 이면 조용히 꺼짐.
  넣을 때: 에셋 라이브러리 "GodotSteam GDExtension 4.4+" → `addons/godotsteam`, app_id 적기, 스팀웍스에 업적 이름(`Steam10.ACH`) 등록.
  업적은 장 마침·끝까지·노트 사진 다 찍음. 스팀덱 = 게임패드 입력 + 1280×800 + 화질 0.
- **저장**(`game10/Save10.gd`): 장이 시작될 때 슬롯 0 자동 저장, 1~3 은 UI 가 `Save10.save(n, Director10.shared)`·`Save10.load_into(n, …)`.
  장 시작 때 UI 자동 로드 `UiMeta.mark_chapter_seen(id)`·`notify_saved()` 도 부름. 「이어 걷기」 = 감독 `continue_game()`(슬롯 0).
  `user://save_<n>.json` + 스팀 클라우드에 같은 이름. 사진은 `user://photos/`.
- **번역**(`game10/i18n/strings.csv`, 열 keys·ko·ja·en, `_` 로 시작하는 열은 게임이 무시): `python3 tools/godot10/make_strings.py` 가
  장면표와 코드의 글을 모아 갱신(번역은 지우지 않음). 키는 **고정 id**라 원문을 고쳐도 번역이 남음:
  대사 `STORY_<장면 id>_L<줄>_text`, 그 밖 단계 `STORY_<장면 id>_<종류><순번>_<칸>`(make_story.py 가 단계에 `"k"` 로 붙임),
  장 `STORY_<장 id>_title/_sub/_date`, 말하는 이 `WHO_<id>`(make_story.py `WHO_IDS`), 코드 `U.T("HUD_…", "한국어")`.
  원문이 바뀌어 번역을 다시 볼 줄은 `_changed=1`, 안 쓰는 키는 `_unused=1`. UI 글(UI_*)은 `ui_strings.csv`(UI 스레드).
  화면 글씨 짧은 것 13줄만 ja·en 을 채워 둠, 대사 ~430줄은 번역 대기. 시험: `godot --path . -- --lang=ja`. 언어 설정은 `settings.cfg [game] lang`.
- **입력 바꾸기**(`Input10.rebind/save_bindings/load_bindings/reset_bindings/label`): `settings.cfg [input]` 에 저장. 설정 화면은 UI 스레드.
- **에셋 출처·라이선스 표**: `docs/release/CREDITS_v10.md`(이미 있음)에 이어 씀(Fab/퀵셀, Kenney CC0, OGA CC BY 3.0 = 크레딧 필요, Freesound CC0, 글꼴 OFL).
  소리 출처는 `assets/audio/raw_v10/CREDITS.md`.
- **같은 자리 측정**: 4절 `--tour` 를 큰 묶음마다(5분 이내).

## 8. 언리얼에서 옮긴 것(대응표)

| 언리얼 | Godot |
|---|---|
| AAsaDirector | `game10/Director10.gd`(장·단계·하늘·비·불꽃·전철·길 안내·시오리 앞장·사진·현상·화질·측정) |
| SAsaHud | `game10/Hud10.gd`(기본판, UI 스레드가 바꿀 수 있음) |
| AAsaCharacter + UAsaBody | `game10/Player10.gd` |
| UAsaSound | `game10/Sound10.gd` |
| ue_build/ue_dress/surface_mats/wet_mats | `game10/Town10.gd` + `Mats10.gd` + `shaders/surface.gdshader` |
| MPC_Weather | 전역 셰이더 값 `rain_amount`·`rain_wet`·`rain_puddle`(project.godot `[shader_globals]`) |
| PostProcess(필름) | Environment(채도·대비·노출) + `shaders/post.gdshader`(이득·바램·비네트·그레인·번짐) |
| AsaFigure·Acting·Hands·Acts·Pace·Door | `game10/acting/*10.gd` |
| AsaFilm·CameraRig·AsaUI | UI 스레드 `game10/ui/` |

## 장면 소품 켜고 끄기(PropSet10)
- 소품 노드는 그룹 `scene_prop`(+`prop:<이름>`, `scene:<장면>`)에 들어 있고, 감독(Director10)이 **단계가 바뀔 때마다** 장면(`c3_09` 꼴)을 구해 `_sync_props()` 로 켬/끔.
- 단계의 장면 = 단계 `scene` 키 → 없으면 `k`(예 `c3_01_cut0`)의 앞 부분 → 없으면 앞 단계 이어받음(장 첫머리는 그 장 첫 장면).
- 규칙: 거리 소품(`street`)은 항상. 그 외는 배치표 `place[].scene` + `props[이름].scenes` 를 장마다 묶어 **가장 앞~가장 뒤 장면 사이**에서만 보임(노점 c4_04·c4_07 → c4_04~c4_07 내내). `story.era_props` 에 있으면 그 해의 장에서만.
- 검사: `godot --headless --path . --script res://game10/tools/check_props.gd -- --list [--strict]` (장·장면마다 켜지는 소품 목록, 규칙 어긋나면 종료 1; CI 에 들어 있음). 소품 목록(`props_v10.json`)·장면표 내용은 바꾸지 않고 규칙만 다룸.
