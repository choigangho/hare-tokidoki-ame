extends "res://world/districts/east/CarvedWall.gd"
## 한 면 안에서 돌 빛깔이 옆으로 가며 서서히 바뀌는 석축. 무늬는 끊기지 않는다.
## 바뀐 뒤의 빛깔과, 바뀌기 시작하고 끝나는 자리(담을 따라간 거리)
var other := []
var turn := Vector2.ZERO
var here := 0.

func stone(shape: PackedVector2Array,bulge: float) -> void:
	here = 0.
	for q in shape:
		here += q.x/shape.size()
	super.stone(shape,bulge)

func tone_of() -> Color:
	var far := smoothstep(turn.x,turn.y,here)
	var pick: Array = other if other and dice.randf()<far else tones
	var tone := Color(pick[dice.randi()%pick.size()] as String)
	var gain := dice.randf_range(shade.x,shade.y)
	return Color(tone.r*gain,tone.g*gain,tone.b*gain)
