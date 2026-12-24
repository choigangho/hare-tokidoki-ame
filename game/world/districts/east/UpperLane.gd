extends "res://world/districts/east/HillTerrace.gd"
## 참배 돌계단에서 동쪽으로 빠지는 집 앞길과 그 위 골목. N137·N127·N118·N113·N109·N105 사진에서 읽었다.
## 집 앞길(높이 14.35m)을 받치는 석축과 골목을 따라가는 전봇대다. 집과 길바닥, 돌단은 PathHouse.gd, 위 골목은 GableLane.gd에 있다.
## x는 돌계단 쪽 모서리에서 동쪽으로, z는 언덕 아래쪽으로 잰다. 바닥 자리는 tools/world/upper_lane.py와 같다. 치수는 추정이다.
const HOUSE_AT := Vector3(297.5,0,-156.4)
const HOUSE_AXIS := Vector3(.9024,0,-.4309)
const PATH_Y := 14.35
func build_lane(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	gear = HareStreetProps.new()
	gear.name = "LaneGear"
	add_child(gear)
	frame(HOUSE_AT,HOUSE_AXIS)
	path_base()
	close("LaneHouse_")
	wall = Transform3D.IDENTITY
	path_stones()
	poles(height)
	mesh_panels()
	finish_tubes(tubes,12)
	gear.finish()
	close("LaneSmall_")

# 집 앞길 아래쪽 옹벽과 위 골목 밑을 받치는 벽. 길바닥과 턱, 돌단은 PathHouse.gd다.
func path_base() -> void:
	b(8.4,PATH_Y-3.95,1.72,19.9,7.8,.24,"s#6b675d")
	# 돌단 북쪽, 골목 밑을 받치는 벽
	prism([at(19.75,.20),at(22.9,.20),at(23.1,-1.7),at(21.6,-2.2),at(19.8,-.1)],12.6,16.15,"s#6f6b61")
	# 돌단 옆의 헌 쇠관 난간
	bar(Vector3(18.4,PATH_Y+.95,1.40),Vector3(22.5,PATH_Y+2.72,1.40),.034,"8f8b82")
	for i in 5:
		var x := 18.4+i*1.02
		var y := PATH_Y+maxf(0.,(x-18.3)*.425)
		b(x,y+.42,1.40,.034,.95,.034,"7d6a5a")
	# 돌단 아래쪽의 낮은 함석지붕
	piece(wall*Vector3(20.4,15.45,2.05),Vector3(4.6,.05,1.15),"6#5c4334",wall.basis*Basis(Vector3.BACK,.36)*Basis(Vector3.RIGHT,.18))

# 집 앞길을 받치는 석축. 아파트 옆 빈터에서 올려다보인다.
func path_stones() -> void:
	var axis := Vector2(HOUSE_AXIS.x,-HOUSE_AXIS.z)
	var line := []
	for i in 9:
		line.append(Vector2(HOUSE_AT.x,-HOUSE_AT.z)+axis*lerpf(1.6,18.2,i/8.)+Vector2(axis.y,-axis.x)*1.98)
	stones(line,func(_p: Vector2) -> float: return 8.7,func(_p: Vector2) -> float: return PATH_Y-.22,1.,.05,"")

# 굽이와 골목을 따라가는 전봇대 둘과 전선, 볼록거울
func poles(_height: Callable) -> void:
	var spots := [[Vector2(322.35,168.75),16.28,-.62],[Vector2(334.6,174.25),15.08,-.48]]
	var frames: Array[Transform3D] = []
	for item: Array in spots:
		var p: Vector2 = item[0]
		frames.append(Transform3D(Basis(Vector3.UP,item[2]),Vector3(p.x,item[1],-p.y)))
		feet.append(Vector3(p.x,item[1],-p.y))
	for i in 2:
		gear.put("pole",frames[i])
	gear.put("pole_trans",frames[0])
	gear.link(frames[0],frames[1])
	# 거울은 굽이를 마주 본다.
	gear.put("mirror",Transform3D(Basis(Vector3.UP,PI+.35),Vector3(321.55,16.33,-168.55)))
	feet.append(Vector3(321.55,16.33,-168.55))
