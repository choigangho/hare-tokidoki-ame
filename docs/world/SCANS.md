# 메가스캔 재질과 식물

사진으로 스캔한 재질과 식물을 구역에 입히는 공통 도구다(`game/world/Scans.gd`, `HareScans`).
팹 약관이 원본을 따로 나누는 것을 막으므로 그림과 모형은 저장소에 없다. 커밋, PR, 공개 링크에 올리지 않는다. 게임 화면을 찍은 그림은 올려도 된다.

## 파일 놓기

- 이미 바꾼 파일은 프로젝트 공유 폴더 `megascans/scans/`에 있다. 통째로 `game/assets/fab/scans/`에 복사한다. 이 폴더는 `.gitignore`에 들어 있다.
- 새로 더할 때는 `tools/fab/convert.py`의 표에 한 줄 적고 `python3 tools/fab/convert.py ~/hare-cache/FabLibrary`를 돌린다. 법선의 초록 방향을 뒤집고, 잎 둘레를 채우고, 모형을 미터 단위로 맞춘다. NumPy, Pillow, SciPy가 필요하다.
- 받은 묶음의 이름과 크기, 삼각형 수는 같은 폴더의 `scans.json`에 적힌다.

## 구역에서 쓰기

파일이 없는 사람과 깃허브 검사에서도 마을이 켜져야 한다. **원래 재질을 지우지 말고 `ready`가 거짓일 때 쓰게 남긴다.** 쓰는 이름을 한꺼번에 물어 반쪽만 바뀌지 않게 한다.

```gdscript
if HareScans.ready(["concrete_wall","mud_rocks","leaf_litter","forest_moss","fern_lady"]):
	# 재질 하나. UV는 미터, 숫자는 그림 한 장이 덮는 길이다.
	node.material_override = HareScans.skin("concrete_wall",2.,"b9b4a6")
	# 재질 넷을 섞은 면. 점의 색 r, g, b가 둘째, 셋째, 넷째 재질이 올라오는 정도다.
	var mat := HareScans.blend([["concrete_wall",2.,"b9b4a6"],["mud_rocks",1.3,"fdf8ee",.72,1.9],["leaf_litter",.62,"fffbdc",.42,3.],["forest_moss",1.4,"d8d4b0",.8,1.2]])
	HareScans.patch(self,"Bank",175,84,at,mat)
	# 식물. 12m보다 멀면 가벼운 모양으로 바뀌고 60m 밖에서는 그리지 않는다.
	HareScans.scatter(self,"fern_lady",spots,60.,12.,"c4c79a")
else:
	old_wall()
```

- 젖음과 빛 계산은 공통 마감(`Finish.gd`)이 이어 붙인다. 잎은 스스로 계산하므로 마감이 건너뛴다.
- 낡은 시멘트는 `blend`가 돌려준 재질에 `set_shader_parameter`로 `chip`(떨어진 가장자리의 두께와 부스러기), `stain`(물때), `crack`(가는 금)을 0~1로 준다. 첫 재질에만 듣는다.
- 잔뜩 심는 떨기는 `scatter`의 `first`를 2로 주어 가벼운 모양부터 쓴다. 가장 자세한 빌베리는 한 포기에 삼각형이 2만 개다.
- `scatter`는 걷는 판정을 만들지 않는다. 길을 막을 만한 바위는 구역에서 `Walk.gd`에 맞춘다.
- 메가스캔 색은 우리 사진보다 어둡고 푸르다. 색으로 누르고, `blend`에서는 넷째(진하기)와 다섯째(밝기) 숫자를 함께 써서 원본 거리 사진에 맞춘다. 예: `["leaf_litter",.62,"fffbdc",.42,3.]`.
- 비교할 때는 실행 인자 `--no-scans`로 끈다. 파일이 없는 컴퓨터와 같은 모습이 된다.
- 처음 쓴 곳은 신사 뒷길이다(`ShrineBack.gd`).
