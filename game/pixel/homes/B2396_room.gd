extends "res://pixel/Shop.gd"
## 육교 건너 첫 집의 안쪽: 현관 봉당, 마루, 다다미방, 툇마루. 겉은 B2396.gd 가 짓고 자리는 같은 좌표를 쓴다(+x 북쪽, +z 길 쪽, y 0 마당).
## 저녁 무렵의 살림집이다. 할머니는 툇마루 곁에서 콩을 까고 할아버지는 바둑 중계를 본다. 유리문 너머로 상점가 지붕과 바다가 보인다.
const ROOM := 2048
const AMBIENT := 1.55
const F := .45
const CEIL := 2.72
# 드나들며 걸어 보는 길(shoot.py walk homes). 시작 높이와 집 안쪽 좌표 (x, z)
const WAY := [-2.55,Vector2(1.75,5.6),Vector2(1.75,3.4),Vector2(1.75,.2),Vector2(2.1,-1.4),Vector2(2.2,-3.3),Vector2(1.9,-5.2),Vector2(.4,-5.2),Vector2(-.7,-6.3),Vector2(-2.7,-6.3),Vector2(-2.7,-3.7),Vector2(-2.7,-5.75),Vector2(-3.6,-5.75),Vector2(-3.85,-5.0),Vector2(-3.8,-2.4),Vector2(-1.4,-1.6),Vector2(1.5,-.6),Vector2(1.75,3.4),Vector2(1.75,5.6)]
# 밟을 자리: 서쪽, 동쪽(x), 안쪽, 길 쪽(z), 안쪽 끝의 높이, 길 쪽 끝의 높이. 앞에 적은 것이 먼저다
const WAYS := [
	[1.55,2.85,-3.95,-2.1,.15,.15],[1.0,3.4,-2.2,-.75,.15,.15],      # 봉당과 현관 앞
	[1.3,3.0,-6.35,-3.85,.45,.45],[.6,1.5,-5.75,-4.75,.45,.45],      # 마루와 다다미방 문간
	[-2.4,.7,-7.05,-3.4,.45,.45],[-2.95,-2.2,-7.05,-3.5,.45,.45],      # 다다미방과 툇마루 안쪽
	[-3.35,-2.8,-6.2,-5.4,.45,.45],[-4.1,-3.3,-6.3,-5.3,.2,.2],      # 열린 유리문과 디딤돌
	[1.12,2.38,-.1,3.3,.05,-2.22],[1.12,2.38,3.2,5.3,-2.22,-2.17],      # 돌계단과 대문 앞
	[-4.9,7.2,-2.3,0.,0.,0.],[-4.9,.55,-.1,2.9,0.,0.],[2.95,7.2,-.1,3.0,0.,0.],[-4.9,-3.45,-12.9,-2.2,0.,0.]]      # 마당
# 막힌 자리: x 둘, z 둘
const BLOCKS := [[-3.9,-3.1,.95,1.75],[-2.5,-1.9,1.,1.6],[4.2,5.,2.35,3.],[3.5,7.2,1.05,1.65],[4.0,7.2,-2.3,-.75],[-5.,-4.25,-3.7,-3.1],[-.95,.1,-4.75,-3.75],[-2.35,-1.65,-4.75,-4.0],[.05,.7,-7.3,-6.2],[-2.4,-1.2,-7.3,-6.75],[-4.9,-4.1,-1.3,-.7],[3.5,4.1,-1.,-.4]]
var room: Node3D
var veil: Node3D
var hull: RefCounted
var glow_: OmniLight3D

func open_home(town_in: Control,at: Transform3D) -> void:
	town = town_in
	trade = "home"
	own = true
	still = true
	transform = at
	name = "B2396_room"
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
	shell_()
	entry()
	parlour()
	town.pack()
	paint(room)
	town.bins = {}
	# 멀리서는 방 대신 등불 밴 장지만 보인다
	veil = Node3D.new()
	add_child(veil)
	town.stage = veil
	for i in 4:
		town.face("ch_shoji",Vector3(-2.9,F+2.0,-7.3+i),Vector3.BACK,Vector3.DOWN,Vector2(1.,2.0),Vector2.ZERO,null,Vector2i.ONE,true)
	town.face("bw_door",Vector3(1.3,2.2,-2.6),Vector3.RIGHT,Vector3.DOWN,Vector2(1.8,2.05),Vector2.ZERO,null,Vector2i.ONE,true)
	town.face("bw_bay",Vector3(-1.9,2.15,-3.1),Vector3.RIGHT,Vector3.DOWN,Vector2(2.,1.15),Vector2.ZERO,null,Vector2i.ONE,true)
	town.pack()
	town.stage = was
	town.bins = kept
	town.lamp_layers = 0

func paint(node: Node) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			child.layers = ROOM
			child.set_instance_shader_parameter("fold",Vector4(0,0,AMBIENT,-2.))
		paint(child)

func bit(title: String,at: Vector3,s: Vector3,turned := 0.) -> void:
	town.crate(title,title,at,s.z,turned,true,Vector2(s.x,s.y))

func side_(title: String,x: float,z0: float,z1: float,y0: float,y1: float,west: bool) -> void:      # 옆벽. west 면 -x 쪽을 본다
	town.face(title,Vector3(x,y1,z0 if west else z1),Vector3.BACK if west else Vector3.FORWARD,Vector3.DOWN,Vector2(z1-z0,y1-y0),Vector2(0,CEIL-y1))

func end_(title: String,z: float,x0: float,x1: float,y0: float,y1: float,out: bool) -> void:      # out 이면 길 쪽을 본다
	town.face(title,Vector3(x0 if out else x1,y1,z),Vector3.RIGHT if out else Vector3.LEFT,Vector3.DOWN,Vector2(x1-x0,y1-y0),Vector2(0,CEIL-y1))

func flat_(title: String,x0: float,x1: float,z0: float,z1: float,y: float,over := false) -> void:
	town.face(title,Vector3(x0,y,z1 if over else z0),Vector3.RIGHT,Vector3.FORWARD if over else Vector3.BACK,Vector2(x1-x0,z1-z0))

# ---- 벽과 바닥
func shell_() -> void:
	# 봉당과 마루
	flat_("ch_earth",1.06,3.3,-3.9,-2.4,.155)
	flat_("bw_wood",1.0,3.3,-6.6,-3.9,F)
	bit("bw_dark",Vector3(2.18,.10,-3.92),Vector3(2.24,F-.09,.10))
	bit("bw_wood",Vector3(2.18,.15,-3.72),Vector3(1.5,.14,.30))
	flat_("ch_ceil",.96,3.3,-6.6,-2.45,CEIL,true)
	side_("bw_room",3.3,-6.6,-2.45,0.,CEIL,true)
	end_("bw_room",-6.6,1.0,3.3,F,CEIL,true)
	end_("bw_room",-2.52,1.06,1.3,0.,CEIL,false)
	end_("bw_room",-2.52,3.1,3.3,0.,CEIL,false)
	end_("bw_room",-2.52,1.3,3.1,2.2,CEIL,false)
	# 마루와 다다미방 사이의 벽. 맹장지 한 짝을 열어 두었다
	for k: Array in [[1.06,false],[.94,true]]:
		for s: Array in [[-7.3,-5.95,F,CEIL],[-4.55,-2.5 if not k[1] else -3.12,0. if not k[1] else F,CEIL],[-5.95,-4.55,2.28,CEIL]]:
			side_("bw_room",k[0],s[0],s[1],s[2],s[3],k[1])
	for z: float in [-5.95,-4.55]:
		bit("bw_dark",Vector3(1.,F,z),Vector3(.15,CEIL-F,.11))
	bit("bw_dark",Vector3(1.,2.22,-5.25),Vector3(1.4,.10,.17),PI*.5)
	bit("bw_dark",Vector3(1.,F-.02,-5.25),Vector3(1.4,.04,.17),PI*.5)
	bit("bw_fusuma0",Vector3(.90,F+.01,-6.42),Vector3(.906,1.8125,.03),PI*.5)
	bit("bw_fusuma1",Vector3(.86,F+.01,-6.30),Vector3(.906,1.8125,.03),PI*.5)
	# 다다미방
	for i in 2:
		for j in 4:
			town.face("ch_tatami",Vector3(-2.28+i*1.61,F,-7.3+j*1.045),Vector3.RIGHT,Vector3.BACK,Vector2(1.61,1.045),Vector2.ZERO,null,Vector2i.ONE,true)
	flat_("ch_ceil",-3.16,.96,-7.32,-3.1,CEIL,true)
	end_("bw_room",-7.32,-3.16,.95,0.,CEIL,true)
	for k: Array in [[-3.16,-1.9,0.,CEIL],[.1,.95,0.,CEIL],[-1.9,.1,0.,1.0],[-1.9,.1,2.15,CEIL]]:      # 들창이 난 앞벽
		end_("bw_room",-3.12,k[0],k[1],k[2],k[3],false)
	bit("bw_dark",Vector3(-.9,.97,-3.10),Vector3(2.1,.05,.30))
	bit("bw_dark",Vector3(-.9,2.13,-3.07),Vector3(2.1,.06,.22))
	for x: float in [-1.89,.09]:
		bit("bw_dark",Vector3(x,1.,-3.07),Vector3(.05,1.15,.22))
	# 툇마루와 방 사이: 기둥, 인방, 접어 둔 장지
	flat_("bw_wood",-3.2,-2.28,-7.32,-3.1,F-.01)
	bit("bw_dark",Vector3(-2.28,F-.03,-5.2),Vector3(4.2,.04,.10),PI*.5)
	bit("bw_dark",Vector3(-2.28,2.26,-5.2),Vector3(4.2,.12,.10),PI*.5)
	side_("bw_room",-2.26,-7.3,-3.12,2.36,CEIL,false)
	side_("bw_room",-2.31,-7.3,-3.12,2.36,CEIL,true)
	for z: float in [-7.26,-3.18]:
		bit("bw_dark",Vector3(-2.28,F,z),Vector3(.11,CEIL-F,.11))
	for i in 2:
		bit("ch_shoji",Vector3(-2.30+i*.045,F,-3.66-i*.10),Vector3(.90,1.80,.025),PI*.5)
	side_("bw_room",-3.12,-7.3,-3.1,2.45,CEIL,false)
	town.lamp(Vector3(2.2,2.3,-3.2),"ffce90",1.1,3.6)
	town.lamp(Vector3(2.1,2.1,-5.6),"ffc684",.7,3.)

# ---- 현관
func entry() -> void:
	# 미닫이 두 짝. 한 짝은 열려 있다
	bit("bw_door",Vector3(2.62,.15,-2.45),Vector3(.95,2.04,.035))
	bit("bw_door",Vector3(2.70,.15,-2.50),Vector3(.95,2.04,.035))
	bit("bw_dark",Vector3(2.2,2.17,-2.46),Vector3(1.9,.07,.16))
	for x: float in [1.28,3.12]:
		bit("bw_dark",Vector3(x,.12,-2.46),Vector3(.09,2.1,.17))
	town.crate("bw_shoes","bw_dark",Vector3(3.12,.16,-3.15),.32,-PI*.5)
	town.loose("ch_flower",Vector3(3.10,1.10,-3.2))
	for k: Array in [[1.55,-3.4,.1],[1.9,-3.45,-.08]]:
		lay("bw_pair",Vector3(k[0],.165,k[1]),k[2])
	town.loose("umbrellas",Vector3(1.24,.16,-2.86)).scale = Vector3.ONE*.62
	lay("bw_mat",Vector3(2.0,F+.012,-4.3),0.,1.3)
	town.crate("bw_tansu","bw_dark",Vector3(2.75,F,-6.38),.38,0.,false)
	town.loose("bw_phone",Vector3(2.62,F+1.06,-6.3))
	hood(Vector3(2.15,2.48,-4.6),.20)
	bit("bw_dark",Vector3(2.15,2.6,-4.6),Vector3(.015,.12,.015))
	town.face("bw_cal",Vector3(1.075,1.98,-3.15),Vector3.FORWARD,Vector3.DOWN,town.extent("bw_cal"))
	bit("bw_dark",Vector3(1.09,1.72,-4.15),Vector3(.8,.07,.03),PI*.5)
	for i in 3:
		bit("bw_wood",Vector3(1.13,1.74,-4.42+i*.27),Vector3(.03,.03,.08),PI*.5)
	town.crate("bw_clock","bw_dark",Vector3(1.55,1.55,-6.52),.10)

func lay(title: String,at: Vector3,turned := 0.,big := 1.) -> void:
	var s: Vector2 = town.extent(title)*big
	var b := Basis(Vector3.UP,turned)
	town.face(title,at-b.x*s.x*.5-b.z*s.y*.5,b.x,b.z,s,Vector2.ZERO,null,Vector2i.ONE,true)

# ---- 다다미방
func parlour() -> void:
	# 도코노마를 대신한 벽: 족자와 꽃, 그 옆의 텔레비전
	town.face("bw_scroll",Vector3(-1.05,2.15,-7.30),Vector3.RIGHT,Vector3.DOWN,town.extent("bw_scroll"))
	bit("bw_dark",Vector3(-1.75,F,-7.08),Vector3(1.0,.24,.42))
	town.crate("bw_tv","bw_dark",Vector3(-1.75,F+.24,-7.05),.40)
	town.loose("ch_flower",Vector3(-.82,F,-7.12))
	glow_ = town.lamp(Vector3(-1.75,F+.65,-6.5),"9fc4c8",.55,1.9)
	town.crate("bw_tansu","bw_dark",Vector3(.62,F,-6.86),.40,-PI*.5)
	# 밥상과 방석
	bit("bw_table",Vector3(-.45,F+.29,-4.25),Vector3(.95,.045,.85))
	town.face("bw_table",Vector3(-.925,F+.337,-4.675),Vector3.RIGHT,Vector3.BACK,Vector2(.95,.85))
	for x: float in [-.84,-.06]:
		for z: float in [-4.60,-3.90]:
			bit("bw_dark",Vector3(x,F,z),Vector3(.05,.29,.05))
	for k: Array in [["ch_pot",-.30,-4.35],["ch_cup",-.62,-4.12],["ch_tray",-.35,-4.02],["ch_cup",-.16,-4.02]]:
		town.loose(k[0],Vector3(k[1],F+.34,k[2]))
	for k: Array in [["ch_zabu",-.45,-5.10],["ch_zabu2",-1.98,-4.35],["ch_zabu",.42,-4.2]]:
		bit(k[0],Vector3(k[1],F,k[2]),Vector3(.52,.045,.52))
		town.face(k[0],Vector3(k[1]-.26,F+.047,k[2]-.26),Vector3.RIGHT,Vector3.BACK,Vector2(.52,.52))
	town.actor("whitegramps_watch",Vector3(-.45,F+.045,-5.10),PI+.55,0.)
	town.actor("whitegran_shell",Vector3(-1.98,F+.045,-4.35),-PI*.5+.25,.3)
	town.loose("bw_beans",Vector3(-2.02,F,-3.92))
	town.loose("bw_bowl",Vector3(-2.38,F,-4.25))
	town.actor("cat_loaf",Vector3(-2.72,F,-6.95),.5,0.)
	hanging()
	# 창가의 화분과 달력
	town.loose("plant0",Vector3(-1.5,1.02,-3.2)).scale = Vector3.ONE*.42
	# 유리문으로 드는 저녁볕
	var sun := SpotLight3D.new()
	sun.transform = Transform3D(Basis.IDENTITY,Vector3(-8.2,3.6,-9.0)).looking_at(Vector3(-.6,.5,-4.9),Vector3.UP)
	sun.spot_range = 14.
	sun.spot_angle = 21.
	sun.spot_attenuation = .3
	sun.light_color = Color("ffb46a")
	sun.light_energy = 3.4
	sun.light_cull_mask = ROOM
	sun.light_volumetric_fog_energy = .25
	room.add_child(sun)

# 여덟모 젖빛 유리 등갓
func hood(at: Vector3,r: float) -> void:
	for i in 8:
		var a := Vector3(cos(i*TAU/8.),0,sin(i*TAU/8.))
		var b := Vector3(cos((i+1)*TAU/8.),0,sin((i+1)*TAU/8.))
		var x := (b-a).normalized()
		var up := Vector3.UP*r*.5
		hull.corner("bw_hood",[at+a*r*.3+up,at+b*r*.3+up,at+b*r,at+a*r],x,Vector3.UP)
		hull.corner("bw_hood",[at,at+a*r,at+b*r,at],x,Vector3.UP)

func hanging() -> void:
	bit("bw_dark",Vector3(-.6,2.05,-5.0),Vector3(.015,CEIL-2.05,.015))
	hood(Vector3(-.6,1.92,-5.0),.30)
	town.lamp(Vector3(-.6,1.72,-5.0),"ffdca4",1.7,4.6)
	town.lamp(Vector3(-2.6,1.9,-4.6),"ffcf94",.45,2.6)

# ---- 걷는 자리
func under_(p: Vector3) -> Array:
	var foot := p.y-1.6
	for w: Array in WAYS:
		if p.x>=w[0] and p.x<=w[1] and p.z>=w[2] and p.z<=w[3]:
			var h := lerpf(w[4],w[5],(p.z-w[2])/(w[3]-w[2]))
			if absf(h-foot)<.42:
				return [h]
	return []

func covers(p: Vector3) -> bool:
	return p.x>-5.2 and p.x<13.3 and p.z>-13.3 and (p.z<3.4 or p.z<5.1 and p.x>1.0 and p.x<2.5) and p.y<4.5 and p.y>-1.3

func stand(p: Vector3) -> float:
	var h := under_(p)
	return position.y+(h[0] if h else p.y-1.6)

func allows(p: Vector3) -> bool:
	if p.y>-.6+1.6:
		for b: Array in BLOCKS:
			if p.x>b[0] and p.x<b[1] and p.z>b[2] and p.z<b[3]:
				return false
	return not under_(p).is_empty()

func inside(p: Vector3) -> bool: return not under_(p).is_empty()

func nod(_p: Vector3) -> float: return 0.

func clad() -> void: pass

func tick(_delta: float,at: Vector3) -> void:
	var p := to_local(at)
	near = absf(p.x-1.)<26. and p.z<24. and p.z>-26.
	room.visible = near
	veil.visible = not near
	if near:
		var now: float = floorf(town.clock*15.)/15.
		glow_.light_energy = .5+.12*sin(now*2.3)*sin(now*.7)+(.12 if fposmod(now,6.4)<.2 else 0.)
