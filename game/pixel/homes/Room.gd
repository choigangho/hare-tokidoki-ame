extends "res://pixel/Shop.gd"
## 진짜로 지은 집의 방의 바탕. 가게와 똑같이 켜고 끄고 걷는다. 방 파일은 이것을 이어받아
## furnish()(방 짓기), shade()(멀리서 방 대신 보일 불 밴 창), covers()(이 집이 맡는 자리), ways·blocks(밟는 자리와 막힌 자리)를 쓴다.
const ROOM := 2048
const CEIL := 2.72
var ambient := 1.55
# 밟을 자리: 서쪽, 동쪽(x), 안쪽, 앞쪽(z), 안쪽 끝의 높이, 앞쪽 끝의 높이. 앞에 적은 것이 먼저다. 막힌 자리: x 둘, z 둘
var ways: Array = []
var blocks: Array = []
var room: Node3D
var veil: Node3D
var hull: RefCounted

func furnish() -> void: pass

func shade() -> void: pass

func open_home(town_in: Control,at: Transform3D) -> void:
	town = town_in
	trade = "home"
	own = true
	still = true
	transform = at
	town.street.add_child(self)
	town.eye.cull_mask |= ROOM
	town.under.cull_mask |= ROOM
	var kept: Dictionary = town.bins
	var was: Node3D = town.stage
	town.bins = {}
	room = Node3D.new()
	add_child(room)
	town.stage = room
	town.lamp_layers = ROOM
	hull = load("res://pixel/Hull.gd").new()
	hull.town = town
	hull.home = room
	furnish()
	town.pack()
	paint(room)
	town.bins = {}
	# 멀리서는 방 대신 등불 밴 장지만 보인다
	veil = Node3D.new()
	add_child(veil)
	town.stage = veil
	shade()
	town.pack()
	town.stage = was
	town.bins = kept
	town.lamp_layers = 0

func paint(node: Node) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			child.layers = ROOM
			child.set_instance_shader_parameter("fold",Vector4(0,0,ambient,-2.))
		paint(child)

func bit(title: String,at: Vector3,s: Vector3,turned := 0.) -> void:
	town.crate(title,title,at,s.z,turned,true,Vector2(s.x,s.y))

func side_(title: String,x: float,z0: float,z1: float,y0: float,y1: float,west: bool) -> void:      # 옆벽. west 면 -x 쪽을 본다
	town.face(title,Vector3(x,y1,z0 if west else z1),Vector3.BACK if west else Vector3.FORWARD,Vector3.DOWN,Vector2(z1-z0,y1-y0),Vector2(0,CEIL-y1))

func end_(title: String,z: float,x0: float,x1: float,y0: float,y1: float,out: bool) -> void:      # out 이면 길 쪽을 본다
	town.face(title,Vector3(x0 if out else x1,y1,z),Vector3.RIGHT if out else Vector3.LEFT,Vector3.DOWN,Vector2(x1-x0,y1-y0),Vector2(0,CEIL-y1))

func flat_(title: String,x0: float,x1: float,z0: float,z1: float,y: float,over := false) -> void:
	town.face(title,Vector3(x0,y,z1 if over else z0),Vector3.RIGHT,Vector3.FORWARD if over else Vector3.BACK,Vector2(x1-x0,z1-z0))

func lay(title: String,at: Vector3,turned := 0.,big := 1.) -> void:
	var s: Vector2 = town.extent(title)*big
	var b := Basis(Vector3.UP,turned)
	town.face(title,at-b.x*s.x*.5-b.z*s.y*.5,b.x,b.z,s,Vector2.ZERO,null,Vector2i.ONE,true)

# 여덟모 젖빛 유리 등갓
func hood(at: Vector3,r: float) -> void:
	for i in 8:
		var a := Vector3(cos(i*TAU/8.),0,sin(i*TAU/8.))
		var b := Vector3(cos((i+1)*TAU/8.),0,sin((i+1)*TAU/8.))
		var x := (b-a).normalized()
		var up := Vector3.UP*r*.5
		hull.corner("bw_hood",[at+a*r*.3+up,at+b*r*.3+up,at+b*r,at+a*r],x,Vector3.UP)
		hull.corner("bw_hood",[at,at+a*r,at+b*r,at],x,Vector3.UP)

# ---- 걷는 자리
func under_(p: Vector3) -> Array:
	var foot := p.y-1.6
	for w: Array in ways:
		if p.x>=w[0] and p.x<=w[1] and p.z>=w[2] and p.z<=w[3]:
			var h := lerpf(w[4],w[5],(p.z-w[2])/(w[3]-w[2]))
			if absf(h-foot)<.42:
				return [h]
	return []

func stand(p: Vector3) -> float:
	var h := under_(p)
	return position.y+(h[0] if h else p.y-1.6)

func allows(p: Vector3) -> bool:
	if p.y>-.6+1.6:
		for b: Array in blocks:
			if p.x>b[0] and p.x<b[1] and p.z>b[2] and p.z<b[3]:
				return false
	return not under_(p).is_empty()

func inside(p: Vector3) -> bool: return not under_(p).is_empty()

func nod(_p: Vector3) -> float: return 0.

func clad() -> void: pass

func tick(_delta: float,at: Vector3) -> void:
	var p := to_local(at)
	near = p.length()<27.
	room.visible = near
	veil.visible = not near
