class_name HareBodyShaft extends HareBodyYard
## 45도로 기운 좁은 콘크리트 통로. 형태만 있다. 아래 방 → 낮은 입구 → 벽에 박힌 손잡이를 잡고 비탈 → 위 방.
const HALF := .475
const RISE := 5.1
## 비탈에서 천장까지. 세로로 재면 HIGH 다.
const CLEAR := 1.05
const HIGH := CLEAR*sqrt(2.)
const DUCT := 1.25
const ROOM := 2.2

func build() -> void:
	shaft()
	rooms()
	add_child(HareBodyHold.staples(Vector3.ZERO,Vector3.BACK,RISE*sqrt(2.),PI/4.,Vector3(0,RISE,-RISE-.42)))
	glow(Vector3(0,2.1,3.6),5.,.9,Color(1.,.86,.66))
	glow(Vector3(0,RISE+1.9,-6.6),6.,.8)
	glow(Vector3(0,3.75,-2.75),3.6,.8)

# 땅속이라 햇빛은 끈다.
func weather() -> void:
	super()
	for thing in get_children():
		if thing is DirectionalLight3D:
			thing.visible = false

func settle_in() -> void:
	body.place(Vector3(0,.03,4.4),0.)

func starts() -> Array[Vector3]:
	return [Vector3(0,.03,4.4),Vector3(0,.03,2.),Vector3(0,.03,.5),Vector3(0,.03,.4),Vector3(1.4,.03,5.),Vector3(0,RISE+.03,-6.2),Vector3(-1.4,RISE+.03,-3.),Vector3(0,RISE+.03,-5.7)]

func room() -> AABB:
	return AABB(Vector3(-ROOM-.1,-.3,-9.7),Vector3(ROOM*2.+.2,8.,16.))

func shaft() -> void:
	var bend := HIGH-DUCT
	var out := HIGH-RISE
	# 바닥과 천장은 옆벽보다 넓게 깐다. 모서리가 딱 맞으면 벽에 붙어 걷다가 바닥 밑으로 새는 일이 있다(Jolt).
	var wide := HALF+.2
	box("concrete",Vector3(-wide,-.3,0),Vector3(wide,0,1.3))
	quad("damp",Vector3(-wide,-.2,.2),Vector3(wide,-.2,.2),Vector3(wide,RISE,-RISE),Vector3(-wide,RISE,-RISE))
	quad("concrete",Vector3(-wide,DUCT,1.2),Vector3(wide,DUCT,1.2),Vector3(wide,DUCT,bend),Vector3(-wide,DUCT,bend))
	quad("concrete",Vector3(-wide,DUCT,bend),Vector3(wide,DUCT,bend),Vector3(wide,RISE-.02,out+.02),Vector3(-wide,RISE-.02,out+.02))
	for x: float in [-HALF,HALF]:
		quad("concrete",Vector3(x,0,1.2),Vector3(x,DUCT,1.2),Vector3(x,DUCT,bend),Vector3(x,0,0))
		quad("concrete",Vector3(x,0,0),Vector3(x,DUCT,bend),Vector3(x,RISE,out),Vector3(x,RISE,-RISE))

func rooms() -> void:
	# 아래 방. 통로 입구만 낮게 뚫려 있다.
	box("concrete",Vector3(-ROOM,-.2,1.2),Vector3(ROOM,0,6.))
	box("concrete",Vector3(-ROOM,2.6,1.),Vector3(ROOM,2.8,6.))
	box("plaster",Vector3(-ROOM,0,1.2),Vector3(-HALF,2.6,1.35))
	box("plaster",Vector3(HALF,0,1.2),Vector3(ROOM,2.6,1.35))
	box("plaster",Vector3(-HALF,DUCT,1.2),Vector3(HALF,2.6,1.35))
	box("plaster",Vector3(-ROOM,0,5.85),Vector3(ROOM,2.6,6.))
	for x: float in [-ROOM,ROOM-.1]:
		box("plaster",Vector3(x,0,1.2),Vector3(x+.1,2.6,6.))
	# 위 방. 바닥 가운데가 비탈로 뚫려 있다.
	var hole := HIGH-RISE
	box("concrete",Vector3(-ROOM,RISE-.2,-9.5),Vector3(ROOM,RISE,-RISE))
	box("concrete",Vector3(-ROOM,RISE-.2,hole),Vector3(ROOM,RISE,-1.4))
	box("concrete",Vector3(-ROOM,RISE-.2,-RISE),Vector3(-HALF,RISE,hole))
	box("concrete",Vector3(HALF,RISE-.2,-RISE),Vector3(ROOM,RISE,hole))
	box("concrete",Vector3(-ROOM,RISE+2.4,-9.5),Vector3(ROOM,RISE+2.6,-1.4))
	box("plaster",Vector3(-ROOM,RISE,-9.5),Vector3(ROOM,RISE+2.4,-9.4))
	box("plaster",Vector3(-ROOM,RISE,-1.5),Vector3(ROOM,RISE+2.4,-1.4))
	for x: float in [-ROOM,ROOM-.1]:
		box("plaster",Vector3(x,RISE,-9.5),Vector3(x+.1,RISE+2.4,-1.4))
