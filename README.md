# 맑음, 때때로 비

일본 비탈 마을의 좁은 골목을 1인칭으로 걷는 이야기 게임. **Godot 4.8에서 [game/project.godot](game/project.godot)을 열고 F5**를 누르면 마을이 시작된다. 렌더러는 Mobile이다.

## 실행과 검사

F6 목조집 갈림길에서 시작한다. 마을은 [구역별 제작 기준](docs/world/README.md)에 따라 빈 공간에서 한 구역씩 이어 간다.

```sh
godot --path game
godot --headless --path game -- --check
python3 tools/validation/check.py --full
python3 tools/build/portable.py export/town.zip
```

WASD로 걷고 마우스로 시선을 돌린다. R은 시작점 복귀, Esc는 마우스 해제다.

| 작업 | 시작할 곳 |
| --- | --- |
| 마을과 구역 | [시작 장면](game/main.tscn) · [F6](game/world/f6/F6.tscn) |
| 이동과 충돌 | [보행](game/player/Walk.gd) · [F6와 왕복 검사](game/world/f6/F6.gd) |
| 지도 제작 | [지형 입력](tools/terrain/data/) · [표고](tools/terrain/dem.py) · [메시 도구](tools/mesh/) |
| 인물과 이야기 | [이식 후보](game/modules/README.md) · [스토리](docs/story/STORY_v10.md) · [원본](source/) |
| 실행 자료 | [공용 자료](game/assets/) · [라이선스 기록](docs/release/) · [패키징](tools/build/portable.py) |
| 개발 운영 | [공통 지침](AGENTS.md) · [교대와 Git](docs/work/README.md) · [과거 자료](legacy/README.md) |
