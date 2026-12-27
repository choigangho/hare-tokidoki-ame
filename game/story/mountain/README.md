# 새벽 산

새 이야기의 첫 장면이다. 갓길에 세운 차 트렁크에서 시체를 꺼내 산으로 끌고 올라가, 땅을 파다 묻힌 집의 지붕을 만나고, 안을 둘러보고 나와 시체를 거기 두고 덮는다. 사람을 죽이고 여기까지 오는 앞부분은 `story/scenes/`에 있다.

```sh
"$bin" --path game res://story/mountain/Dawn.tscn
"$bin" --headless --path game --fixed-fps 60 res://story/mountain/Dawn.tscn -- --check --seed 3 --minutes 6
```

조작은 [1인칭 몸](../../../docs/work/BODY.md)과 같다. 할 수 있는 일이 생기면 화면 아래에 `E`가 뜬다. 시체는 발목을 잡고 뒷걸음으로 끌고(등지고 보면 앞으로 걸으며 끈다), `E`로 놓는다. `L`은 가슴에 꽂은 손전등이다.

- `Dawn.gd`: 장면의 차례(`Stage`)와 `E`로 하는 일, 빛과 소리. 문을 세 번 당기면 천장이 흔들리지만 무너지지는 않는다.
- `Bundle.gd`: 방수포에 싼 시체. 관절마다 실제 물리로 꺾인다. 다리는 `story/shared`의 남자 그대로다. 끌 수 있는 것이 갖출 함수는 `player/body/BodyHaul.gd` 맨 위에 있다.
- `Grave.gd`: 파이는 땅과 그 밑의 기와, 썩은 판자, 구멍. `House.gd`: 묻힌 집. `Slope.gd`: 산길과 숲, 갓길. `Form.gd`: 형태와 재질 도구.
- 트렁크 안에는 시체만 닿는 받침(`chute`)이 있다. 차 몸체의 턱과 옆벽에 다리가 걸려 튀어 나가던 것을 막는다.
- 구멍에서 나온 뒤에는 `brink`가 도로 빠지는 것을 막고, 판자가 깨질 때 둘레 흙이 비스듬히 무너진다(`crumble`). 곧은 흙벽을 두면 구멍과 벽 사이에 낀다.
