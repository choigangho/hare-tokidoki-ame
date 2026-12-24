extends "res://world/districts/east/UpperLane.gd"
## 위 골목 동쪽 끝. N108·N106·N104·N101 사진에서 읽었다. 높이와 자리는 추정이다.
## 여기서는 석축 뒤의 흙과 전봇대, 스쿠터만 놓는다. 석축은 GableLane.gd, 대문과 창고집, 종려나무는 LaneGate.gd다.
## 석축 가운데 선과 대문 자리는 tools/world/upper_lane.py와 같다.
# 서쪽 석축 뒤를 메우는 흙의 앞 선. 돌은 GableLane.gd가 쌓는다.
const WALL_WEST := [Vector2(323.4,171.95),Vector2(326.0,172.95),Vector2(328.0,174.05),Vector2(330.0,175.1),Vector2(332.0,176.15),Vector2(334.0,177.15),Vector2(335.75,178.05)]
const WALL_EAST := [Vector2(338.80,179.45),Vector2(340.4,180.42),Vector2(342.1,181.10),Vector2(343.1,181.40)]
const LEVELS := [Vector2(322.,16.32),Vector2(326.,16.05),Vector2(330.,15.55),Vector2(334.,15.15),Vector2(338.,14.87),Vector2(340.,14.75),Vector2(342.,14.45),Vector2(343.4,14.2)]

func build_end(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	gear = HareStreetProps.new()
	gear.name = "EndGear"
	add_child(gear)
	high_walls()
	close("EndWall_")
	wall = Transform3D.IDENTITY
	poles_on()
	finish_tubes(tubes,12)
	gear.finish()
	close("EndSmall_")

func lane_level(p: Vector2) -> float:
	for i in range(1,LEVELS.size()):
		if p.x<=LEVELS[i].x:
			return lerpf(LEVELS[i-1].y,LEVELS[i].y,clampf((p.x-LEVELS[i-1].x)/(LEVELS[i].x-LEVELS[i-1].x),0.,1.))
	return LEVELS[-1].y

# 서쪽 석축 뒤를 덤불 밑까지 채우는 흙. 돌과 대문, 창고집 앞면은 GableLane.gd와 LaneGate.gd가 짓는다.
func high_walls() -> void:
	for i in WALL_WEST.size()-1:
		var a: Vector2 = WALL_WEST[i]
		var c: Vector2 = WALL_WEST[i+1]
		var n := Vector2(-.46,.888)*1.7
		prism([a+n*.17,a+n,c+n,c+n*.17],14.6,18.05,"s#5f5b45")
	for i in WALL_EAST.size()-1:
		var a: Vector2 = WALL_EAST[i]
		var c: Vector2 = WALL_EAST[i+1]
		var n := Vector2(-.46,.888)
		prism([a+n*.2,a+n*1.6,c+n*1.6,c+n*.2],14.0,17.3,"s#5f5b45")

# 골목 동쪽 끝 전봇대. UpperLane.gd의 셋째 전봇대와 잇는다.
func poles_on() -> void:
	var from := Transform3D(Basis(Vector3.UP,-.48),Vector3(334.6,15.08,-174.25))
	var to := Transform3D(Basis(Vector3.UP,-.30),Vector3(348.62,13.04,-182.18))
	gear.put("pole",to)
	gear.link(from,to)
	feet.append(to.origin)
	gear.put("scooter",Transform3D(Basis(Vector3.UP,1.25),Vector3(338.4,14.86,-176.35)),"3a3f45")
	for x: float in [-.45,0.,.45]:
		feet.append(Vector3(338.4+x*.9,14.86,-176.35-x*.4))
	gear.put("tarp",Transform3D(Basis(Vector3.UP,.5),Vector3(341.0,14.66,-177.45)),"4a86b4")
	feet.append(Vector3(341.0,14.66,-177.45))
