extends "res://world/buildings/Shop.gd"
## LN010의 풍경 가게 맞은편. 그늘에 앉으면 서쪽 공원 모퉁이가 보인다.
const AREA := Rect2(14.,-17.3,23.,3.4)
const DECK := Rect2(23.,-17.,8.4,2.75)
const RAMP := Vector2(27.4,29.9)
const HIGH := 2.938
const LOW := 2.694
const BENCH := Vector3(25.27,HIGH,-14.79)
const REST := BENCH+Vector3(0,1.19,-.045)
const VIEW := Vector3(8.,4.16,-22.35)
const POLE := Vector3(30.55,HIGH,-16.41)
const SLAB := "989797"
const TREES := [["kusu",21.48,2.56,-15.52,.78,.35],["kaki",34.16,2.59,-15.74,.75,-.64],
	["shrub",18.1,2.55,-15.53,1.05,.28],["shrub",18.93,2.55,-15.44,.81,.74],
	["ajisai",20.35,2.56,-15.48,1.12,.35],["ajisai",22.32,2.56,-15.76,1.22,-.65],
	["ajisai",32.04,2.63,-15.85,1.12,1.2],["shrub",32.93,2.62,-15.81,.81,1.23]]
var concrete: Texture2D

static func by_seat(eye: Vector3) -> bool:
	var d := eye-BENCH
	return absf(d.y-1.56)<.25 and absf(d.x)<1.02 and d.z< -.38 and d.z> -1.4

static func blocked(p: Vector2) -> bool:
	if p.distance_squared_to(Vector2(POLE.x,POLE.z))<.41*.41:
		return true
	if absf(p.x-BENCH.x)<.9 and absf(p.y-BENCH.z)<.46:
		return true
	for tree: Array in TREES:
		if p.distance_squared_to(Vector2(tree[1],tree[3]))<.46*.46:
			return true
	return false

static func height(p: Vector2) -> float:
	if p.x<RAMP.x or p.x>RAMP.y:
		return HIGH
	return lerpf(HIGH,LOW,(DECK.end.y-p.y)/DECK.size.y)

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==SLAB:
		mat.albedo_texture = concrete
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.albedo_color *= Color(1.36,1.36,1.36)
	return mat

func build(cement: Texture2D) -> Array:
	concrete = cement
	load_type()
	var seat := preload("res://world/railway/TrainSeat.gd").new()
	add_child(seat)
	seat.build()
	seat.transform = Transform3D(Basis(Vector3.UP,PI),BENCH)
	var marker := preload("res://world/roads/BusMarker.gd").new()
	add_child(marker)
	marker.build(POLE,"西公園前","駅前行",typeface)
	# 길 가장자리의 배수 덮개 직전까지 내리고, 경사 양옆은 수직으로 닫는다.
	for ends: Vector2 in [Vector2(DECK.position.x,RAMP.x),Vector2(RAMP.y,DECK.end.x)]:
		var mid := (ends.x+ends.y)*.5
		piece(Vector3(mid,HIGH-.24,DECK.get_center().y),Vector3(ends.y-ends.x,.48,DECK.size.y),SLAB)
		piece(Vector3(mid,HIGH-.055,DECK.position.y+.076),Vector3(ends.y-ends.x,.128,.152),"888578")
	var angle := -atan2(HIGH-LOW,DECK.size.y)
	var frame := Basis(Vector3.RIGHT,angle)
	var length := DECK.size.y/cos(angle)
	var center := Vector3((RAMP.x+RAMP.y)*.5,(HIGH+LOW)*.5,DECK.get_center().y)
	piece(center-frame.y*.18,Vector3(RAMP.y-RAMP.x,.36,length),SLAB,frame)
	for j in 12:
		piece(center+frame.z*(j-5.5)*.208,Vector3(2.14,.005,.014),"888578",frame)
	finish_parts()
	var plants := TREES.duplicate()
	for j in 31:
		var x := 15.2+j*.66
		if x>22.7 and x<31.73:
			continue
		plants.append(["meadow" if j%3 else "sedge",x,2.55 if x<23. else 2.64,-15.67+sin(j*2.4)*.39,.93,j*.85])
	return plants
