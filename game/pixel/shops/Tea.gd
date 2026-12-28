extends "res://pixel/Shop.gd"
## 찻집 お茶 朝凪. 앞은 찻잎 가게, 가운데는 다다미방, 끝은 작은 뒤뜰인 길쭉한 옛 상가주택이다.
## 꾸밈은 정석 그대로다: 찻잎 통이 늘어선 벽, 나무 차 궤짝, 접시저울, 화로 위의 무쇠 주전자, 돌그릇에 물이 떨어지는 뜰.
## 문에서 뜰까지 흙바닥 복도가 곧게 뚫려 있어, 어둑한 복도 끝의 밝은 뜰이 안으로 이끈다. 빛은 뜰 쪽에서 낮게 든다.
## 이 노드의 +z 가 거리, +x 가 동쪽이다.
const LOT := [22.5,27.,-1]
const WALK := [Vector2(26.2,-1.2),Vector2(26.25,-3.),Vector2(26.25,-4.6),Vector2(26.3,-7.),Vector2(26.3,-10.),Vector2(25.7,-10.9),Vector2(26.3,-9.8),Vector2(26.3,-6.),Vector2(26.25,-3.4),Vector2(26.2,-1.),Vector2(23.,.4)]
const FILM := {"clock":20.,"take":[[0.,Vector3(20.6,1.6,.9),Vector3(24.8,2.5,-3.4)],[4.,Vector3(24.,1.6,-.3),Vector3(25.2,1.9,-3.6)],[7.,Vector3(26.1,1.6,-1.2),Vector3(26.25,1.5,-6.)],[9.6,Vector3(26.22,1.6,-2.5),Vector3(26.25,1.4,-9.)],[12.4,Vector3(26.22,1.6,-4.2),Vector3(25.6,1.35,-9.)],[14.8,Vector3(26.1,1.6,-4.5),Vector3(24.,1.2,-5.9)],[19.4,Vector3(26.05,1.6,-4.65),Vector3(23.9,1.25,-5.9)],[22.,Vector3(26.25,1.6,-6.),Vector3(25.8,1.2,-10.)],[24.8,Vector3(26.3,1.6,-7.6),Vector3(24.2,.8,-8.)],[29.,Vector3(26.3,1.6,-8.),Vector3(24.,.85,-7.9)],[32.,Vector3(26.25,1.6,-9.5),Vector3(25.,.6,-11.8)],[35.4,Vector3(25.9,1.55,-10.4),Vector3(24.7,.5,-11.6)],[39.,Vector3(25.8,1.5,-11.),Vector3(24.2,.9,-8.6)],[44.,Vector3(25.8,1.45,-11.05),Vector3(24.3,.9,-8.4)]]}
const ROOM := 2048
const AMBIENT := 1.7
const OPEN_AIR := 3.2         # 뜰의 바탕빛
const WALL := .16
const HALF := 2.16
const HOLE := [1.,2.0625,2.05]
const HALL := .95             # 복도의 왼쪽 끝
const MID := -3.0             # 가게와 다다미방 사이의 벽
const SILL := -5.7            # 다다미가 끝나고 툇마루가 시작되는 자리
const PORCH := -6.2
const BACK := -8.95
const FLOOR := .40
const CEIL := 2.62
const TOP := .86
const BASIN := Vector3(-.12,0,-8.0)
var room: Node3D
var outer: Node3D
var yard: Node3D
var door: Node3D
var sail: Node3D
var leaves: Array[Node3D] = []
var falls: Array[MeshInstance3D] = []
var rings: Array[MeshInstance3D] = []
var drop: MeshInstance3D
var embers: OmniLight3D
var paper: Node3D

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "tea"
	own = true
	deep = -BACK
	position = at
	name = "tea"
	town.street.add_child(self)
	town.eye.cull_mask |= ROOM
	town.under.cull_mask |= ROOM
	var kept: Dictionary = town.bins
	town.bins = {}
	outer = Node3D.new()
	outer.transform = transform
	town.street.add_child(outer)
	town.stage = outer
	town.lamp_layers = 7
	building()
	town.pack()
	town.bins = {}
	room = Node3D.new()
	add_child(room)
	town.stage = room
	town.lamp_layers = ROOM
	walls()
	shopfront()
	parlour()
	town.pack()
	paint(room,AMBIENT)
	town.bins = {}
	yard = Node3D.new()
	add_child(yard)
	town.stage = yard
	garden()
	town.pack()
	paint(yard,OPEN_AIR)
	entrance()
	town.stage = town.street
	town.lamp_layers = 0
	town.bins = kept
	settle()

func paint(node: Node,much: float) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			child.layers = ROOM
			child.set_instance_shader_parameter("fold",Vector4(0,0,much,-2.))
		paint(child,much)

func part(at: Vector3,parent: Node3D) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	town.stage = node
	return node

func slab(title: String,flank: String,at: Vector3,size_in: Vector3) -> void:
	town.crate(title,flank,at,size_in.z,0.,false,Vector2(size_in.x,size_in.y))

func lay(title: String,at: Vector3,turn_in := 0.,big := 1.) -> MeshInstance3D:
	var node: MeshInstance3D = town.loose(title,at,false)
	var s: Vector2 = town.extent(title)
	node.transform = Transform3D(Basis(Vector3.UP,turn_in)*Basis(Vector3.RIGHT,-PI*.5).scaled(Vector3.ONE*big),at+Basis(Vector3.UP,turn_in)*Vector3(0,0,s.y*.5*big))
	return node

func fog(at: Vector3,size_in: Vector2,thick: float,seed_in: float) -> void:
	steam(at,size_in,thick,seed_in,"f4e6c4")
	get_child(get_child_count()-1).reparent(room,false)

# ---- 거리에서 보이는 건물
func building() -> void:
	var s: Vector2 = town.extent("ch_front")
	town.face("ch_front",Vector3(-2.25,s.y,0),Vector3.RIGHT,Vector3.DOWN,s)
	for x: float in [-2.25,2.25]:
		town.face("lane",Vector3(x,7.,0 if x>0. else -9.),Vector3.FORWARD if x>0. else Vector3.BACK,Vector3.DOWN,Vector2(9.,7.),Vector2(0,-1.))
	# 큰 지붕: 앞뒤로 흐른다
	for way: float in [1.,-1.]:
		var slope := Vector3(0,-1.42,way*3.55)
		var ridge := Vector3(0,5.78,-2.95)
		town.face("ch_tile",ridge+Vector3(-2.25 if way>0. else 2.25,0,0),Vector3.RIGHT if way>0. else Vector3.LEFT,slope.normalized(),Vector2(4.5,slope.length()))
		slab("ch_wood","ch_wood",Vector3(0,4.24,-2.95+way*3.5),Vector3(4.5,.11,.05))
	town.face("ch_board",Vector3(-2.25,4.40,.55),Vector3.RIGHT,Vector3.FORWARD,Vector2(4.5,.6))
	slab("ch_tile","ch_tile",Vector3(0,5.72,-2.95),Vector3(4.5,.18,.26))
	# 아래층 위로 내민 눈썹지붕과 그것을 받치는 나무
	var eave := Vector3(0,-.36,.86)
	town.face("ch_tile",Vector3(-2.25,3.10,0),Vector3.RIGHT,eave.normalized(),Vector2(4.5,eave.length()))
	town.face("ch_board",Vector3(-2.25,3.05,0),Vector3.RIGHT,eave.normalized(),Vector2(4.5,eave.length()))
	slab("ch_wood","ch_wood",Vector3(0,2.67,.84),Vector3(4.5,.08,.04))
	for x: float in [-2.17,-.08,1.0,2.17]:
		slab("ch_board","ch_board",Vector3(x,2.62,.36),Vector3(.09,.10,.72))
	town.crate("ch_name","ch_board",Vector3(-.93,3.14,.20),.06)
	# 격자창: 굵은 살 뒤로 가는 살
	slab("ch_board","ch_board",Vector3(-1.125,.74,.10),Vector3(2.05,.07,.26))
	slab("ch_board","ch_board",Vector3(-1.125,2.18,.06),Vector3(2.0,.07,.14))
	for i in 24:
		slab("ch_board","ch_board",Vector3(-2.03+i*.0788,.80,.02),Vector3(.045 if i%6==0 else .022,1.4,.05))
	slab("ch_board","ch_board",Vector3(-1.125,1.52,-.01),Vector3(1.88,.03,.03))
	# 볕을 가리는 큰 천. 처마에서 비스듬히 내려 돌로 눌러 두었다
	town.pack()
	town.bins = {}
	sail = part(Vector3(-1.30,2.62,.80),outer)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var big: Vector2 = town.extent("ch_sail")
	town.face("ch_sail",Vector3(-big.x*.5,0,0),Vector3.RIGHT,Vector3.DOWN,big,Vector2.ZERO,tool)
	var cloth := MeshInstance3D.new()
	cloth.mesh = tool.commit()
	cloth.material_override = town.skin("ch_sail")
	sail.add_child(cloth)
	for x: float in [-.62,.62]:
		slab("ch_wood","ch_wood",Vector3(x,-2.60,.0),Vector3(.012,.56,.012))
	town.pack()
	town.bins = {}
	town.stage = outer
	for x: float in [-1.93,-.67]:
		town.loose("ch_stone",Vector3(x,-.02,1.12)).scale = Vector3(.22,.20,1.)
	# 문 옆에 내놓은 차 궤짝
	town.crate("ch_chest","ch_chest_side",Vector3(.36,0,.30),.42)
	town.crate("ch_chest","ch_chest_side",Vector3(.40,.53,.28),.38,.12)
	town.loose("ch_grass",Vector3(.36,1.05,.30)).scale = Vector3.ONE*.7
	town.crate("ch_price","ch_board",Vector3(.44,1.32,.035),.02)
	town.lamp(Vector3(1.5,2.35,.55),"ffd9a0",1.1,3.2)
	town.lamp(Vector3(-1.0,3.0,2.0),"ffcf98",.95,4.2)
	spill = SpotLight3D.new()      # 복도를 지나 길까지 나온 뜰의 볕
	spill.transform = Transform3D(Basis.IDENTITY,Vector3(1.5,2.1,-2.6)).looking_at(Vector3(1.5,0.,1.4),Vector3.UP)
	spill.spot_range = 7.
	spill.spot_angle = 24.
	spill.light_color = Color("ffd58c")
	spill.light_energy = 2.6
	spill.light_cull_mask = 7
	spill.light_volumetric_fog_energy = .4
	outer.add_child(spill)

# ---- 벽과 바닥
func walls() -> void:
	var z := -WALL
	# 흙바닥: 가게와 복도
	town.face("ch_earth",Vector3(-HALF,.02,MID),Vector3.RIGHT,Vector3.BACK,Vector2(HALF*2.,z-MID))
	town.face("ch_earth",Vector3(HALL,.02,PORCH),Vector3.RIGHT,Vector3.BACK,Vector2(HALF-HALL,MID-PORCH))
	# 긴 두 벽. 복도 위는 지붕까지 트여 있다
	town.face("ch_clay",Vector3(-HALF,3.,z),Vector3.FORWARD,Vector3.DOWN,Vector2(z-SILL,3.))
	town.face("ch_clay",Vector3(HALF,3.,PORCH),Vector3.BACK,Vector3.DOWN,Vector2(z-PORCH,3.))
	town.face("ch_clay",Vector3(HALF,5.,PORCH),Vector3.BACK,Vector3.DOWN,Vector2(MID-PORCH,2.))
	town.face("ch_wood",Vector3(HALF-.01,.9,PORCH),Vector3.BACK,Vector3.DOWN,Vector2(z-PORCH,.9))
	for d: float in [-1.6,MID,-4.4,SILL]:
		slab("ch_board","ch_board",Vector3(HALF-.05,0,d),Vector3(.10,5.,.12))
	slab("ch_board","ch_board",Vector3(HALF-.03,2.0,(z+PORCH)*.5),Vector3(.06,.12,z-PORCH))
	# 앞벽의 안쪽
	for k: Array in [[-HALF,-2.06,0.,3.],[-.19,HOLE[0],0.,3.],[-2.06,-.19,0.,.79],[-2.06,-.19,2.2,3.],[HOLE[0],HOLE[1],HOLE[2],3.],[HOLE[1],HALF,0.,3.]]:
		town.face("ch_clay",Vector3(k[1],k[3],z),Vector3.LEFT,Vector3.DOWN,Vector2(k[1]-k[0],k[3]-k[2]),Vector2(HALF-k[1],3.-k[3]))
	for x: float in [HOLE[0],HOLE[1]]:
		town.face("ch_board",Vector3(x,HOLE[2],-WALL if x>1.5 else 0.),Vector3.BACK if x>1.5 else Vector3.FORWARD,Vector3.DOWN,Vector2(WALL,HOLE[2]))
	# 가게 천장과 들보
	town.face("ch_ceil",Vector3(-HALF,2.78,z),Vector3.RIGHT,Vector3.FORWARD,Vector2(HALF*2.,z-MID))
	for d: float in [-.9,-1.95]:
		slab("ch_board","ch_board",Vector3(0,2.58,d),Vector3(HALF*2.,.20,.15))
	# 가게와 다다미방 사이의 벽. 복도 쪽만 트였다
	town.face("ch_clay",Vector3(-HALF,3.,MID),Vector3.RIGHT,Vector3.DOWN,Vector2(HALF+HALL,3.))
	town.face("ch_clay",Vector3(HALL,3.,MID-.10),Vector3.LEFT,Vector3.DOWN,Vector2(HALF+HALL,3.))
	town.face("ch_clay",Vector3(HALL,5.,MID-.05),Vector3.RIGHT,Vector3.DOWN,Vector2(HALF-HALL,5.-2.42))
	town.face("ch_clay",Vector3(HALF,5.,MID-.06),Vector3.LEFT,Vector3.DOWN,Vector2(HALF-HALL,5.-2.42))
	slab("ch_board","ch_board",Vector3((HALL+HALF)*.5,2.30,MID-.05),Vector3(HALF-HALL,.15,.16))
	for k: Array in [[HALL,MID-.05],[HALL,SILL]]:
		slab("ch_board","ch_board",Vector3(k[0],0,k[1]),Vector3(.13,5.,.13))
	# 다다미방: 마루 턱, 천장, 복도 위로 이어지는 벽
	slab("ch_board","ch_board",Vector3(HALL-.02,0,(MID+SILL)*.5),Vector3(.10,FLOOR+.005,MID-SILL))
	slab("ch_board","ch_board",Vector3(HALL+.20,0,-4.4),Vector3(.32,.19,1.1))
	town.face("ch_ceil",Vector3(-HALF,CEIL,MID-.1),Vector3.RIGHT,Vector3.FORWARD,Vector2(HALF+HALL,MID-SILL+.3))
	slab("ch_board","ch_board",Vector3(HALL,2.24,(MID+SILL)*.5),Vector3(.11,.16,MID-SILL))
	town.face("ch_clay",Vector3(HALL+.055,5.,MID),Vector3.FORWARD,Vector3.DOWN,Vector2(MID-SILL,5.-2.40))
	town.face("ch_clay",Vector3(HALL-.055,CEIL,SILL),Vector3.BACK,Vector3.DOWN,Vector2(MID-SILL,CEIL-2.40))
	var a := 0
	for i in 2:
		for j in 3:
			town.face("ch_tatami",Vector3(-HALF+.02+i*1.54,FLOOR,SILL+j*.87),Vector3.RIGHT,Vector3.BACK,Vector2(1.53,.865),Vector2.ZERO,null,Vector2i.ONE,true)
			a += 1
	# 복도 위의 채광창
	town.face("ch_wood",Vector3(HALL,5.,MID),Vector3.RIGHT,Vector3.FORWARD,Vector2(HALF-HALL,MID-PORCH))
	for d: float in [-3.7,-5.0]:
		slab("ch_board","ch_board",Vector3((HALL+HALF)*.5,3.35,d),Vector3(HALF-HALL,.20,.18))
	# 툇마루와 뜰 쪽 인방
	slab("ch_board","ch_board",Vector3((HALL-HALF)*.5,FLOOR-.07,(SILL+PORCH)*.5),Vector3(HALF+HALL,.05,SILL-PORCH))
	for i in 5:
		town.face("ch_board",Vector3(-HALF,FLOOR-.018,PORCH+i*.1),Vector3.RIGHT,Vector3.BACK,Vector2(HALF+HALL,.095),Vector2(i*.31,i*.13))
	slab("ch_board","ch_board",Vector3((HALL-HALF)*.5,2.10,SILL),Vector3(HALF+HALL,.13,.12))
	town.face("ch_clay",Vector3(-HALF,CEIL,SILL+.03),Vector3.RIGHT,Vector3.DOWN,Vector2(HALF+HALL,CEIL-2.2))
	for x: float in [-1.7,-.9,-.1,.7]:
		slab("ch_board","ch_board",Vector3(x,0,PORCH+.05),Vector3(.07,FLOOR-.07,.07))
	town.face("ch_wood",Vector3(-HALF,FLOOR-.05,SILL-.1),Vector3.RIGHT,Vector3.DOWN,Vector2(HALF+HALL,FLOOR-.05))
	slab("ch_board","ch_board",Vector3(-HALF+.05,0,PORCH+.05),Vector3(.10,2.9,.10))
	# 장지문 둘을 왼쪽으로 몰아 두었다
	for i in 2:
		slab("ch_shoji","ch_board",Vector3(-HALF+.52+i*.12,FLOOR,SILL+.02-i*.045),Vector3(.90,1.72,.024))
	town.lamp(Vector3(1.55,3.6,-4.3),"ffdf9c",1.1,3.8)
	town.lamp(Vector3(1.5,2.3,-1.2),"ffd596",.55,2.6)

# ---- 찻잎 가게
func shopfront() -> void:
	town.crate("ch_tins","ch_wood",Vector3(-1.22,.02,MID+.17),.30)
	# 찻잎을 다는 널빤지 계산대
	slab("ch_wood","ch_wood",Vector3(-.85,.02,-1.86),Vector3(2.60,TOP-.07,.46))
	slab("ch_board","ch_board",Vector3(-.85,TOP-.05,-1.86),Vector3(2.68,.05,.56))
	town.actor("teaman_weigh",Vector3(-.40,.02,-2.42),0.,0.)
	town.loose("ch_scale",Vector3(-.18,TOP,-1.86))
	town.loose("ch_leaves",Vector3(-.78,TOP,-1.80))
	for k: Array in [["ch_tin1",-1.92,-1.92],["ch_tin1",-1.70,-1.98],["ch_tin2",-1.80,-1.74],["ch_tin2",.18,-1.96],["ch_pot",-1.28,-1.86],["ch_cup",-1.06,-1.80],["ch_cup",.30,-1.74]]:
		town.loose(k[0],Vector3(k[1],TOP,k[2]))
	# 창 밑의 진열: 궤짝과 통
	slab("ch_board","ch_board",Vector3(-1.12,.02,-.46),Vector3(1.86,.50,.46))
	for k: Array in [[-1.68,-.46,.06],[-.96,-.50,-.05]]:
		town.crate("ch_chest","ch_chest_side",Vector3(k[0],.52,k[1]),.36,k[2]+PI)
	for i in 5:
		town.loose("ch_tin1" if i%2 else "ch_tin2",Vector3(-.52+i*.075,.52,-.36-.10*(i%2)))
	for k: Array in [[-1.80,-2.62,0.],[.34,-2.62,.15]]:
		town.crate("ch_chest","ch_chest_side",Vector3(k[0]+.1,.02,k[1]),.42,k[2])
	town.crate("ch_chest","ch_chest_side",Vector3(.46,.55,-2.66),.36,-.08)
	town.crate("ch_price","ch_board",Vector3(.52,1.36,MID+.02),.015)
	town.actor("errand_whiff",Vector3(-1.10,.02,-1.22),PI-.25,0.)
	town.crate("ut_black","ut_black",Vector3(-.95,2.1,-1.80),.012,0.,false,Vector2(.012,.50))
	town.loose("ch_lamp",Vector3(-.95,1.80,-1.80))
	town.lamp(Vector3(-.62,1.50,-1.42),"ffd08a",1.7,4.2)
	town.lamp(Vector3(-1.1,1.5,-.75),"ffcd90",.45,1.9)

# ---- 다다미방
func parlour() -> void:
	town.crate("ch_kettle","ch_kettle",Vector3(-1.62,FLOOR,-3.62),.001)
	fog(Vector3(-1.60,FLOOR+.72,-3.60),Vector2(.5,.9),.30,11.)
	embers = town.lamp(Vector3(-1.45,FLOOR+.35,-3.55),"ff9a48",.5,1.3)
	town.actor("teawife_steep",Vector3(-.98,FLOOR,-3.58),-PI*.5-.25,0.)
	slab("ch_board","ch_board",Vector3(-1.20,FLOOR,-3.98),Vector3(.62,.05,.34))
	for x: float in [-1.36,-1.22,-1.06]:
		town.loose("ch_cup",Vector3(x,FLOOR+.05,-3.98))
	town.face("ch_scroll",Vector3(.36,2.10,MID-.12),Vector3.LEFT,Vector3.DOWN,town.extent("ch_scroll"))
	town.loose("ch_flower",Vector3(.52,FLOOR,-3.28))
	for k: Array in [[-.98,-4.86,"ch_zabu"],[.02,-4.86,"ch_zabu2"]]:
		slab(k[2],k[2],Vector3(k[0],FLOOR,k[1]),Vector3(.50,.045,.50))
		town.face(k[2],Vector3(k[0]-.25,FLOOR+.047,k[1]-.25),Vector3.RIGHT,Vector3.BACK,Vector2(.5,.5))
		town.loose("ch_tray",Vector3(k[0]+.08,FLOOR,k[1]-.52))
	town.actor("elder_savour",Vector3(-.98,FLOOR+.045,-4.84),PI,0.)
	town.actor("niece_chat",Vector3(.02,FLOOR+.045,-4.84),PI+.12,0.)
	town.actor("cat_loaf",Vector3(.44,FLOOR-.015,-5.95),1.9,0.)

# ---- 뒤뜰
func garden() -> void:
	var d := PORCH-BACK
	town.face("ch_moss",Vector3(-HALF,.015,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(HALF*2.,d+.5))
	town.face("ch_fence",Vector3(-HALF,2.,BACK),Vector3.RIGHT,Vector3.DOWN,Vector2(HALF*2.,2.))
	for x: float in [-HALF,HALF]:
		town.face("ch_clay",Vector3(x,2.25,PORCH if x<0. else BACK),Vector3.FORWARD if x<0. else Vector3.BACK,Vector3.DOWN,Vector2(d,2.25))
		slab("ch_tile","ch_tile",Vector3(x,2.25,(PORCH+BACK)*.5),Vector3(.30,.09,d))
	slab("ch_board","ch_board",Vector3(0,2.,BACK),Vector3(HALF*2.,.05,.12))
	for k: Array in [[1.55,-6.62,.3,1.15],[1.50,-7.16,-.4,1.],[1.28,-7.66,.9,1.05],[.62,-7.66,.2,.95],[.12,-7.34,1.3,.8]]:
		var stone := lay("ch_stone",Vector3(k[0],.03,k[1]),k[2],k[3])
		stone.position.y = .035
	# 물 받는 돌그릇과 대나무 홈
	var b := BASIN
	town.loose("ch_basin",b)
	slab("ch_fence","ch_fence",Vector3(b.x-.62,0,b.z-.10),Vector3(.07,.98,.07))
	town.face("ch_spout",Vector3(b.x-.66,.97,b.z+.02),Vector3(1,-.14,0).normalized(),Vector3.DOWN,town.extent("ch_spout"))
	drop = town.loose("ch_ripple0",Vector3(b.x+.06,.8,b.z+.04))
	drop.scale = Vector3(.10,.24,1.)
	for i in 3:
		var ring := lay("ch_ripple%d"%i,Vector3(b.x+.04,.612,b.z+.06))
		rings.append(ring)
	town.loose("ch_lantern",Vector3(-1.62,0,-8.2))
	town.lamp(Vector3(-1.56,1.16,-8.0),"ffb860",.5,1.4)
	for k: Array in [[-.95,-8.05,1.],[.25,-8.35,.8],[-1.85,-7.4,.9],[1.95,-8.4,1.],[-.05,-8.0,.55],[1.0,-8.55,1.1]]:
		town.loose("ch_grass",Vector3(k[0],-.01,k[1])).scale = Vector3.ONE*k[2]
	# 단풍나무: 줄기 하나와 앞뒤로 겹친 잎 뭉치
	var trunk: MeshInstance3D = town.loose("ch_trunk",Vector3(.95,-.02,-8.45),false)
	trunk.scale = Vector3(1.05,1.05,1.)
	for k: Array in [[0,.35,1.95,-8.55,1.15,0.],[1,1.35,2.25,-8.30,1.1,.25],[2,.75,2.55,-8.62,1.2,-.2],[1,.10,2.45,-8.15,.9,-.35],[0,1.55,1.80,-8.65,.9,.4],[2,.9,1.75,-8.05,.75,.1]]:
		var twig := part(Vector3(k[1],k[2]+.7,k[3]),yard)
		var leaf_: MeshInstance3D = town.loose("ch_leaf%d"%k[0],Vector3(0,-.9*k[4],0),false)
		leaf_.scale = Vector3.ONE*k[4]
		twig.rotation.y = k[5]
		leaves.append(twig)
	town.stage = yard
	for i in 5:
		falls.append(town.loose("ch_fall%d"%(i%3),Vector3.ZERO))
	# 낮은 서쪽 볕. 담을 넘어 잎 사이로 다다미까지 든다
	var sun := SpotLight3D.new()
	sun.transform = Transform3D(Basis.IDENTITY,Vector3(-2.3,5.6,-13.2)).looking_at(Vector3(.1,.5,-5.6),Vector3.UP)
	sun.spot_range = 16.
	sun.spot_angle = 26.
	sun.spot_attenuation = .25
	sun.light_color = Color("ffc476")
	sun.light_energy = 7.
	sun.light_cull_mask = ROOM
	sun.shadow_enabled = true
	sun.shadow_bias = .03
	sun.light_volumetric_fog_energy = .5
	yard.add_child(sun)
	town.lamp(Vector3(.5,2.5,-7.5),"ffdf9e",1.7,4.6)
	town.lamp(Vector3(1.4,1.5,-7.3),"ffe0a4",.8,2.6)

# ---- 유리 미닫이
func entrance() -> void:
	door = part(Vector3((HOLE[0]+HOLE[1])*.5,0,-WALL-.03),self)
	town.bins = {}
	town.crate("ch_door","ch_board",Vector3(.0,0,0),.035,0.,true,Vector2(1.08,2.0625))
	town.pack()
	for node in door.get_children():
		node.layers = 4|ROOM
		node.set_instance_shader_parameter("fold",Vector4(0,0,1.,-2.))

# ---- 걷는 자리
func covers(p: Vector3) -> bool:
	return near and p.z<.5 and p.z>BACK and absf(p.x)<2.25 and p.y<3.

func stand(_p: Vector3) -> float: return 0.

func allows(p: Vector3) -> bool:
	if p.z>.0:
		return p.x>.85
	if p.z>-.55:
		return gap>.8 and p.x>HOLE[0]+.24 and p.x<HOLE[1]-.24
	if p.z>-1.32:
		return p.x>-.2 and p.x<1.85 and not (p.x<.72 and p.z<-.8)
	if p.z>PORCH-.2:
		return p.x>HALL+.26 and p.x<1.88
	return p.x>.15 and p.x<1.85 and p.z>-7.95

# ---- 움직임
func tick(delta: float,at: Vector3) -> void:
	var p := to_local(at)
	near = absf(p.x)<24. and p.z<14.
	visible = near
	if not near:
		return
	if hold>=0.:
		wanted = hold>.5
	else:
		wanted = p.z<(1.5 if not wanted else 1.8) and p.z>BACK and (p.z<-WALL or absf(p.x-1.53)<.75)
	gap = move_toward(gap,1. if wanted else 0.,delta/1.1)
	settle()
	var now: float = floorf(town.clock*15.)/15.
	sail.rotation.x = -.13+.018*sin(now*1.1)+.010*sin(now*2.7)
	for i in leaves.size():
		leaves[i].rotation.z = .020*sin(now*1.0+i*1.7)+.012*sin(now*2.3+i)
	for i in falls.size():
		var life := 7.+i*1.3
		var u := fposmod(now/life+i*.37,1.)
		var lap := floorf(now/life+i*.37)
		var x0 := .1+1.5*fposmod(sin(lap*12.9+i*7.1)*43.7,1.)
		falls[i].position = Vector3(x0-.7*u+.10*sin(now*2.1+i),maxf(.03,2.6-4.2*u),-8.75+.55*fposmod(sin(lap*3.1+i)*91.3,1.)+.08*cos(now*1.7+i))
		falls[i].rotation.z = 1.4*sin(now*1.6+i*2.)
	# 물방울이 떨어지고 동그라미가 번진다
	var beat := fposmod(now,1.6)
	drop.visible = beat<.27
	drop.position.y = .84-4.*beat*beat
	for i in 3:
		rings[i].visible = beat>=.27+i*.14 and beat<.41+i*.14
	embers.light_energy = .5+.08*sin(now*4.7)+.05*sin(now*9.1)

func settle() -> void:
	door.position.x = (HOLE[0]+HOLE[1])*.5-1.02*ease_door(gap)
