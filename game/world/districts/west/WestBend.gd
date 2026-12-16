extends "res://world/buildings/Shop.gd"
## 서쪽 오르막과 과수원 문 사이. 벤치 앞을 지나야 수로가 보인다.
const H := 32.22
const SEAT := Vector3(-22.6,H,-125.03)
const REST := SEAT+Vector3(0,1.26,.079)
const VIEW := REST+Vector3(-5,-2.1,27)
const METAL := "44645f"
const WOOD := ["947255","86664f","98785d"]
const TREES := [
	["kusu",-26,30.94,-123,.83,.6],["lemon",-25,31.15,-124,1.12,1.6],
	["lemon",-19,29.8,-124,1.17,-.3],["ajisai",-18,29.02,-123,1.3,.8],
	["lemon",-26,35.89,-130,1.28,1.6]
]

static func by_seat(eye: Vector3) -> bool:
	var d := eye-SEAT
	return absf(d.x)<1.04 and absf(d.y-1.56)<.26 and d.z>.46 and d.z<1.47

static func floor_at(p: Vector2) -> float:
	if p.x>=-24 and p.x<=-20 and p.y>=-125.8 and p.y<=-122.6:
		return H
	if absf(p.x+21.25)<.65 and p.y>=-126.48 and p.y< -125.8:
		return H
	return -INF

static func blocked(p: Vector2) -> bool:
	if p.y< -129 or p.y> -122.6:
		return false
	if p.x< -24.32:
		return true
	if p.x< -19.8 and p.y> -126.07:
		if p.x< -23.71 or p.x> -20.29 or p.y> -122.89:
			return true
		if p.y< -125.51 and absf(p.x+21.25)>.43:
			return true
		return absf(p.x-SEAT.x)<1.04 and absf(p.y-SEAT.z)<.46
	return false

func part_material(tint: String) -> Material:
	return joinery(tint) if timber and tint in WOOD else super.part_material(tint)

func rail(a: Vector3,b: Vector3) -> void:
	for h: float in [.11,.52,.97]:
		span(a+Vector3.UP*h,b+Vector3.UP*h,.041,.041,METAL)
	var count := ceili(a.distance_to(b)/.13)
	for i in range(count+1):
		var w := .057 if i%8==0 or i==count else .016
		piece(a.lerp(b,float(i)/count)+Vector3.UP*.48,Vector3(w,.98,w),METAL)

func build(wood: Texture2D) -> void:
	timber = wood
	var bench := preload("res://world/districts/hillside/RidgeSeat.gd").new()
	add_child(bench)
	bench.build(wood)
	bench.transform = Transform3D(Basis.IDENTITY,SEAT)
	for i in range(16):
		piece(Vector3(-22,H-.04,-122.7-.2*i),Vector3(4.,.08,.195),WOOD[(i+floori(i*.2))%3])
	for i in range(4):
		piece(Vector3(-21.25,H-.04,-125.885-.17*i),Vector3(1.3,.08,.165),WOOD[i%3])
	for x: float in [-21.81,-20.69]:
		piece(Vector3(x,H-.22,-126.03),Vector3(.12,.28,.82),METAL)
	for z: float in [-125.55,-122.85]:
		piece(Vector3(-22,H-.37,z),Vector3(3.96,.18,.2),METAL)
	for x: float in [-23.87,-22.6,-21.4,-20.13]:
		piece(Vector3(x,H-.18,-124.2),Vector3(.14,.2,3.2),METAL)
		for z: float in [-125.55,-122.85]:
			piece(Vector3(x,H-1.95,z),Vector3(.18,3.,.18),"918b7e")
	piece(Vector3(-22.96,H-.68,-125.77),Vector3(2.08,2.5,.16),"918b7e")
	for x: float in [-23.94,-20.06]:
		rail(Vector3(x,H,-125.74),Vector3(x,H,-122.66))
	rail(Vector3(-23.94,H,-122.66),Vector3(-20.06,H,-122.66))
	rail(Vector3(-23.94,H,-125.74),Vector3(-21.9,H,-125.74))
	rail(Vector3(-20.6,H,-125.74),Vector3(-20.06,H,-125.74))
	var gate := Vector3(-24.56,32.95,-127.12)
	for side: float in [-1.,1.]:
		piece(gate+Vector3(0,.48,side*1.55),Vector3(.1,1.68,.1),METAL)
		piece(gate+Vector3(0,.65,side*.035),Vector3(.055,1.1,.055),METAL)
		span(gate+Vector3(0,.13,side*1.55),gate+Vector3(0,1.17,side*.035),.034,.034,METAL)
	for h: float in [.12,.61,1.18]:
		piece(gate+Vector3(0,h,0),Vector3(.06,.055,3.12),METAL)
	load_type()
	piece(gate+Vector3(.047,.89,-.72),Vector3(.03,.36,.94),PAPER)
	letter("私 有 地",gate+Vector3(.065,.89,-.72),.166,INK,PI*.5)
	finish_parts()
