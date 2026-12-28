extends "res://pixel/Shop.gd"
## 양복점 はなむら洋服店. 라멘집과 골목 사이의 폭 3 m 짜리 단층 간판집. 문은 안으로 물러나 있고 그 옆이 진열창이다.
## 꾸밈은 오래된 맞춤 양복점 그대로다: 창가의 발틀, 가운데 재단대, 오른벽의 옷감 선반, 안쪽의 전신 거울과 옷걸이대.
## 밖에서는 유리에 맞은편 거리와 노을이 비쳐 안이 잘 안 보이고, 다가서면 비침이 걷힌다. 물건은 하나도 움직이지 않는다.
## 진열창으로 든 낮은 볕이 재단대에 떨어지고, 길 가는 사람이 그 볕을 가리며 지나간다.
## 이 노드의 +z 가 거리, -x 가 골목 쪽이다.
const LOT := [-23.6,-20.6,1]
const FLANK := -20.6
const WALK := [Vector2(-21.4,1.4),Vector2(-21.27,3.2),Vector2(-21.27,4.5),Vector2(-21.25,5.6),Vector2(-21.25,8.6),Vector2(-21.5,10.),Vector2(-21.25,8.4),Vector2(-21.25,5.6),Vector2(-21.27,4.4),Vector2(-21.3,2.8),Vector2(-24.5,.4)]
const FILM := {"clock":31.,"take":[[0.,Vector3(-28.6,1.6,.2),Vector3(-22.6,2.5,4.4)],[3.4,Vector3(-25.2,1.6,1.),Vector3(-22.1,2.2,4.6)],[6.,Vector3(-23.1,1.6,2.2),Vector3(-22.5,1.55,5.)],[8.4,Vector3(-22.7,1.6,2.5),Vector3(-22.6,1.45,5.4)],[10.4,Vector3(-21.6,1.6,2.5),Vector3(-21.3,1.6,5.4)],[12.2,Vector3(-21.27,1.6,3.6),Vector3(-21.3,1.5,8.)],[14.6,Vector3(-21.26,1.6,5.2),Vector3(-21.7,1.35,8.5)],[17.,Vector3(-21.25,1.6,5.9),Vector3(-22.8,1.15,5.5)],[19.6,Vector3(-21.25,1.6,6.3),Vector3(-22.7,1.1,6.9)],[23.,Vector3(-21.24,1.6,7.3),Vector3(-22.6,1.2,7.7)],[25.6,Vector3(-21.25,1.6,8.4),Vector3(-21.7,1.4,10.8)],[29.,Vector3(-21.45,1.6,9.5),Vector3(-21.85,1.4,10.8)],[31.6,Vector3(-21.35,1.6,9.9),Vector3(-22.6,1.35,8.6)],[34.4,Vector3(-21.25,1.6,9.9),Vector3(-22.,1.3,5.)],[37.4,Vector3(-21.25,1.6,9.9),Vector3(-22.,1.3,5.)]]}
const ROOM := 32
const TWIN := 64       # 거울 속에만 보이는 것
const REAL := 128      # 거울에는 안 비치는 것(거울 속 짝이 따로 있다)
const SUN := 3.9
const AMBIENT := 1.75     # 회칠한 벽이 되비추는 바탕빛
const HALF := 1.38
const FRONT_Z := -.78  # 문과 진열창 안쪽 막이 선 자리
const BACK := -6.6
const TOP := 2.9375
const SILL := .53
const GLASS := Rect2(-1.175,.18,1.75,1.875)
const TABLE := Rect2(-.34,-4.55,.84375,2.25)
var room: Node3D
var outer: Node3D
var door: Node3D
var bell: Node3D
var shears: Node3D
var wheel: Node3D
var treadle: Node3D
var work: Node3D
var bob: Node3D
var mark: Node3D
var ray: SpotLight3D
var papers: Array[Node3D] = []
var twins: Array[MeshInstance3D] = []
var me: MeshInstance3D
var glass_view: SubViewport
var glass_eye: Camera3D
var was := Vector3.ZERO
var pace := 0.

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "tailor"
	own = true
	deep = -BACK
	wide = 1.
	position = at
	rotation.y = PI
	name = "tailor"
	town.street.add_child(self)
	town.eye.cull_mask |= ROOM|REAL
	town.under.cull_mask |= ROOM|REAL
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
	town.lamp_layers = ROOM|TWIN|REAL
	walls()
	display()
	machine()
	cutting()
	fitting()
	town.pack()
	paint(room)
	entrance()
	mirror()
	town.stage = town.street
	town.lamp_layers = 0
	town.bins = kept
	settle()

func paint(node: Node) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			child.layers = child.get_meta("layer",ROOM)
			child.set_instance_shader_parameter("fold",Vector4(0,0,AMBIENT,-2.))
			skins.append(child)
		paint(child)

# 자리가 정해진 뒤 스스로 움직이는 부품
func part(at: Vector3,parent: Node3D = null) -> Node3D:
	var node := Node3D.new()
	node.position = at
	(parent if parent else room).add_child(node)
	town.stage = node
	return node

func pane(at: Vector3,right: Vector3,size_in: Vector2,parent: Node3D) -> void:
	var quad := QuadMesh.new()
	quad.size = size_in
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.basis = Basis(right,Vector3.UP,right.cross(Vector3.UP))
	node.position = at+right*size_in.x*.5+Vector3.DOWN*size_in.y*.5
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/sheen.gdshader")
	mat.set_shader_parameter("across",town.skin("yo_across").get_shader_parameter("art"))
	mat.set_shader_parameter("out_way",(node.global_basis.z).normalized())
	node.material_override = mat
	node.layers = 1

# ---- 건물 바깥
func building() -> void:
	var s: Vector2 = town.extent("yo_front")
	town.face("yo_front",Vector3(-1.5,s.y,0),Vector3.RIGHT,Vector3.DOWN,s)
	town.face("yo_side",Vector3(-1.5,3.625,-8.),Vector3.BACK,Vector3.DOWN,Vector2(8.,3.625))
	town.face("yo_side",Vector3(1.5,3.625,-8.),Vector3.LEFT,Vector3.DOWN,Vector2(3.,3.625))
	town.face("yo_roof",Vector3(-1.62,3.62,-8.1),Vector3.RIGHT,Vector3(0,.035,1.).normalized(),Vector2(3.12,8.05))
	town.face("metal",Vector3(-1.62,3.64,-8.1),Vector3.BACK,Vector3.DOWN,Vector2(8.1,.12))
	town.crate("yo_sign","yo_blue",Vector3(0,3.08,.05),.06)
	# 간판벽은 두께가 있는 벽이다. 옆에서 보면 뒤를 받친 버팀목이 보인다.
	town.face("yo_ceil",Vector3(-1.5,4.15,0),Vector3.FORWARD,Vector3.DOWN,Vector2(.14,.7))
	for x: float in [-1.3,0.,1.3]:
		town.face("rm_beam",Vector3(x,4.1,-.1),Vector3(0,-.62,-1.).normalized(),Vector3.DOWN,Vector2(1.1,.07))
	# 낮은 지붕 위로 드러난 라멘집의 옆벽
	town.face("rm_side",Vector3(1.5,7.,0),Vector3.FORWARD,Vector3.DOWN,Vector2(7.59,3.6))
	# 물러난 문간
	town.face("yo_mosaic",Vector3(-1.34,.015,FRONT_Z),Vector3.RIGHT,Vector3.BACK,Vector2(1.,-FRONT_Z))
	town.face("yo_ceil",Vector3(-1.34,2.5,FRONT_Z),Vector3.RIGHT,Vector3.BACK,Vector2(1.,-FRONT_Z))
	town.face("yo_blue",Vector3(-1.34,2.5,0),Vector3.FORWARD,Vector3.DOWN,Vector2(-FRONT_Z,2.5),Vector2.ZERO,null,Vector2i.ONE,true)
	town.face("yo_base",Vector3(-.34,SILL,0),Vector3.FORWARD,Vector3.DOWN,Vector2(-FRONT_Z,SILL))
	for x: float in [-1.3,-.38]:
		town.crate("yo_blue","yo_blue",Vector3(x,0,FRONT_Z),.09,0.,false,Vector2(.075,2.5))
	town.crate("yo_blue","yo_blue",Vector3(-.84,2.07,FRONT_Z),.09,0.,false,Vector2(.86,.10))
	town.crate("yo_blue","yo_blue",Vector3(-.34,2.44,FRONT_Z*.5),-FRONT_Z,0.,false,Vector2(.06,.06))
	pane(Vector3(-.22,2.4375,-.03),Vector3.RIGHT,Vector2(1.5625,1.906),outer)
	pane(Vector3(-.345,2.44,FRONT_Z),Vector3.BACK,Vector2(-FRONT_Z,1.91),outer)
	pane(Vector3(-1.26,2.5,FRONT_Z),Vector3.RIGHT,Vector2(.85,.33),outer)
	town.face("yo_gilt",Vector3(-.22,2.44,-.022),Vector3.RIGHT,Vector3.DOWN,town.extent("yo_gilt"))
	town.lamp(Vector3(-.84,2.3,-.35),"f6e6c4",.40,2.4)
	# 골목 모퉁이의 쇠가위 간판
	town.crate("metal","metal",Vector3(-1.5,3.02,.27),.55,0.,false,Vector2(.03,.03))
	town.face("metal",Vector3(-1.5,3.02,.42),Vector3(0,-.55,-.85).normalized(),Vector3.DOWN,Vector2(.46,.025))
	shears = part(Vector3(-1.5,3.0,.34),outer)
	for x: float in [-.012,0.,.012]:
		var blade_: MeshInstance3D = town.loose("yo_shears",Vector3(x,-.86,0),false)
		blade_.rotation.y = PI*.5
	town.stage = outer

# ---- 방
func walls() -> void:
	var long := FRONT_Z-BACK
	town.face("yo_floor",Vector3(-HALF,.02,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(HALF*2.,long))
	town.face("yo_ceil",Vector3(-HALF,TOP,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(HALF*2.,long))
	town.face("yo_left",Vector3(-HALF,TOP,FRONT_Z),Vector3.FORWARD,Vector3.DOWN,Vector2(long,TOP))
	town.face("yo_back",Vector3(-HALF,TOP,BACK),Vector3.RIGHT,Vector3.DOWN,Vector2(HALF*2.,TOP))
	town.face("yo_back",Vector3(HALF,TOP,BACK),Vector3.BACK,Vector3.DOWN,Vector2(2.1,TOP))
	town.face("yo_back",Vector3(HALF,TOP,-2.05),Vector3.BACK,Vector3.DOWN,Vector2(2.05,TOP))
	town.face("yo_wall",Vector3(HALF,TOP,FRONT_Z-.01),Vector3.LEFT,Vector3.DOWN,Vector2(HALF*2.,TOP-2.44))
	for z: float in [-2.6,-4.7]:
		town.crate("yo_oak","yo_oak",Vector3(0,TOP-.13,z),.12,0.,false,Vector2(HALF*2.,.13))
	# 벽시계, 옷본 그림, 못에 꿰어 건 형지
	town.crate("yo_clock","yo_oak",Vector3(-HALF+.07,1.55,-2.12),.12,PI*.5)
	bob = part(Vector3(-HALF+.142,1.97,-2.12))
	town.loose("yo_bob",Vector3(0,-.28,0),false).rotation.y = PI*.5
	town.stage = room
	for k: Array in [["yo_plate0",-5.35],["yo_plate1",-5.95]]:
		town.crate(k[0],"yo_oak",Vector3(-HALF+.02,1.42,k[1]),.03,PI*.5)
	for i in 4:
		var s: Vector2 = town.extent("yo_paper%d"%i)
		var node := part(Vector3(-HALF+.05+.012*i,2.09,-4.03-.25*i))
		town.loose("yo_paper%d"%i,Vector3(0,-s.y,0),false).rotation.y = PI*.5
		papers.append(node)
	town.stage = room
	# 젖빛 창으로 드는 골목의 푸른 저녁빛
	town.lamp(Vector3(-HALF+.35,1.75,-3.15),"9fb4c4",.5,2.4)

func display() -> void:
	town.face("yo_oak",Vector3(-.34,SILL,FRONT_Z),Vector3.RIGHT,Vector3.BACK,Vector2(1.70,-FRONT_Z-.03))
	town.face("yo_oak",Vector3(HALF,SILL,FRONT_Z-.01),Vector3.LEFT,Vector3.DOWN,Vector2(1.72,SILL))
	town.face("yo_wall",Vector3(1.36,2.44,FRONT_Z),Vector3.BACK,Vector3.DOWN,Vector2(-FRONT_Z,1.91))
	town.face("yo_ceil",Vector3(-.34,2.44,FRONT_Z),Vector3.RIGHT,Vector3.BACK,Vector2(1.70,-FRONT_Z))
	town.face("yo_curtain",Vector3(-.30,1.34,FRONT_Z+.02),Vector3.RIGHT,Vector3.DOWN,Vector2(1.66,.8125),Vector2.ZERO,null,Vector2i.ONE,true)
	town.crate("ut_top","ut_top",Vector3(.52,1.335,FRONT_Z+.02),.02,0.,false,Vector2(1.70,.02))
	for k: Array in [["torso_done",.18,-.38,.22],["torso_baste",.92,-.48,-.20]]:
		town.actor(k[0],Vector3(k[1],SILL-.01,k[2]),k[3],0.).set_meta("layer",ROOM|1)
	town.crate("yo_bolt","yo_bolt_end",Vector3(.55,SILL,-.36),.17,.14)
	var cat: MeshInstance3D = town.loose("cat0",Vector3(.98,SILL,-.17))
	cat.scale = Vector3.ONE*.86
	town.frames[cat] = [["cat0","cat1","cat2","cat3","cat4","cat5","cat6","cat7"],3.]
	town.lamp(Vector3(.55,2.3,-.32),"fbe9c8",.30,2.1)
	# 유리를 지나 재단대까지 뻗는 볕. 길 가는 사람도 이 볕을 가린다.
	var way := Vector3(-.40,-.30,-1.).normalized()
	ray = SpotLight3D.new()
	ray.light_color = Color("ffc98c")
	ray.light_energy = SUN
	ray.spot_range = 13.
	ray.spot_angle = 17.
	ray.spot_attenuation = .15
	ray.spot_angle_attenuation = .1
	ray.light_volumetric_fog_energy = 0.
	ray.shadow_enabled = true
	ray.shadow_bias = .04
	ray.light_cull_mask = ROOM|TWIN|REAL
	ray.transform = Transform3D(Basis.IDENTITY,Vector3(.56,1.95,0)-way*4.6)
	ray.transform = ray.transform.looking_at(Vector3(.56,1.95,0),Vector3.UP)
	room.add_child(ray)
	for k in 3:
		var from := Vector3(.05+k*.5,2.02,-.06)
		var to := from+way*3.5
		var quad := QuadMesh.new()
		quad.size = Vector2(3.5,.95)
		var node := MeshInstance3D.new()
		node.mesh = quad
		var mat := ShaderMaterial.new()
		mat.shader = load("res://pixel/mote.gdshader")
		mat.set_shader_parameter("size",quad.size)
		mat.set_shader_parameter("seed",k*13.+4.)
		mat.set_shader_parameter("beam",.036)
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.basis = Basis(way,Vector3.UP.slide(way).normalized(),way.cross(Vector3.UP.slide(way).normalized()))
		node.position = (from+to)*.5
		room.add_child(node)

# 창가의 발틀. 바느질하는 이는 거리를 보고 앉아 볕으로 땀을 살핀다.
func machine() -> void:
	const X := .74
	const Z := -1.14
	town.crate("yo_oak","yo_oak",Vector3(X,.72,Z),.44,0.,true,Vector2(.98,.04))
	town.face("yo_oak",Vector3(X-.49,.762,Z-.22),Vector3.RIGHT,Vector3.BACK,Vector2(.98,.44))
	for z: float in [-.14,.12]:
		town.face("yo_legs",Vector3(X-.47,.735,Z+z),Vector3.RIGHT,Vector3.DOWN,town.extent("yo_legs"))
	for i in 12:       # 점 하나 간격으로 겹쳐 속이 찬 몸통으로 보인다
		town.face("yo_machine",Vector3(X+.42,.755+town.extent("yo_machine").y,Z-.057+i/96.),Vector3.LEFT,Vector3.DOWN,town.extent("yo_machine"))
	for k: Array in [[X-.21,.82,.13,.34,.10],[X+.014,1.076,.56,.112,.10],[X+.014,.765,.74,.055,.15]]:
		town.crate("ut_black","ut_black",Vector3(k[0],k[1],Z),k[4],0.,false,Vector2(k[2],k[3]))
	wheel = part(Vector3(X-.41,1.06,Z))
	for x: float in [-.02,0.,.02]:
		town.loose("yo_wheel",Vector3(x,-.14,0),false).rotation.y = PI*.5
	treadle = part(Vector3(X,.13,Z-.02))
	town.loose("yo_treadle",Vector3(0,0,.14),false).rotation.x = -PI*.5
	work = part(Vector3(X+.22,.79,Z-.02))
	town.loose("yo_work",Vector3(0,0,0),false).transform = Transform3D(Basis(Vector3.RIGHT,-1.45),Vector3(0,0,.03))
	var hem: MeshInstance3D = town.loose("yo_work",Vector3(0,-.42,-.36),false)
	hem.rotation.x = .10
	town.stage = room
	town.crate("yo_spools","yo_oak",Vector3(HALF-.05,1.42,-1.42),.08,-PI*.5)
	town.crate("yo_sizes","yo_sizes",Vector3(HALF-.01,1.50,-1.92),.01,-PI*.5)
	town.crate("yo_oak","yo_oak",Vector3(X+.02,0,-1.66),.32,0.,true,Vector2(.36,.45))
	pair("sewer_sew",Vector3(X+.04,.02,-1.62),0.,.1)

func pair(clip: String,at: Vector3,heading: float,start: float) -> MeshInstance3D:
	var node: MeshInstance3D = town.actor(clip,at,heading,start)
	node.set_meta("layer",REAL)
	var twin: MeshInstance3D = town.actor(clip,at,heading,start)
	twin.set_meta("layer",TWIN)
	twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	twins.append(twin)
	return node

# 가운데 재단대와 오른벽의 옷감 선반. 재단사는 그 사이에 선다.
func cutting() -> void:
	var t := TABLE
	town.face("yo_board",Vector3(t.position.x,.93,t.position.y),Vector3.RIGHT,Vector3.BACK,t.size)
	town.crate("yo_oak","yo_oak",Vector3(t.get_center().x,.875,t.get_center().y),t.size.y,0.,true,Vector2(t.size.x,.054))
	town.face("yo_drawers",Vector3(t.position.x+.03,.875,t.position.y),Vector3.BACK,Vector3.DOWN,Vector2(2.25,.875))
	town.face("yo_drawers",Vector3(t.end.x-.03,.875,t.end.y),Vector3.FORWARD,Vector3.DOWN,Vector2(2.25,.875))
	for z: float in [t.position.y+.02,t.end.y-.02]:
		town.face("yo_oak",Vector3(t.position.x+.03,.875,z),Vector3.RIGHT,Vector3.DOWN,Vector2(t.size.x-.06,.875))
	var s: Vector2 = town.extent("yo_shelf")
	town.face("yo_shelf",Vector3(.95,s.y,-2.08-s.x),Vector3.BACK,Vector3.DOWN,s)
	town.face("yo_oak",Vector3(.95,s.y,-2.08),Vector3.RIGHT,Vector3.DOWN,Vector2(HALF-.95,s.y))
	town.face("yo_oak",Vector3(.95,s.y,-2.08-s.x),Vector3.RIGHT,Vector3.DOWN,Vector2(HALF-.95,s.y))
	for k: Array in [[-2.7,.0],[-3.9,.2]]:
		town.crate("yo_bolt","yo_bolt_end",Vector3(1.14,s.y,k[0]),.17,PI*.5+k[1])
	mark = part(Vector3(.22,.937,-3.44))
	town.face("yo_chalk",Vector3.ZERO,Vector3.BACK,Vector3.LEFT,Vector2(.40,.09375),Vector2.ZERO,null,Vector2i.ONE,true)
	var chalk_: SurfaceTool = town.bins["yo_chalk"]
	town.bins.erase("yo_chalk")
	var line := MeshInstance3D.new()
	line.mesh = chalk_.commit()
	line.material_override = town.skin("yo_chalk")
	mark.add_child(line)
	town.stage = room
	for i in 3:
		town.face("yo_basket",Vector3(.02,.45,-4.66-i*.10),Vector3.RIGHT,Vector3.DOWN,town.extent("yo_basket"))
	for x: float in [.05,.49]:
		town.face("yo_basket",Vector3(x,.45,-4.96),Vector3.BACK,Vector3.DOWN,Vector2(.30,.4375),Vector2(.1,0))
	town.loose("yo_iron",Vector3(.28,.93,-2.52))
	pair("cutter_chalk",Vector3(.73,.02,-3.3),-PI*.5,.0)
	for z: float in [-2.85,-4.05]:
		town.crate("ut_black","ut_black",Vector3(.12,2.16,z),.012,0.,false,Vector2(.012,TOP-2.16))
		town.loose("yo_lamp",Vector3(.12,1.86,z))
		town.lamp(Vector3(.12,1.80,z),"f7e6c4",.72,3.2)
	steam(Vector3(.30,1.04,-2.52),Vector2(.24,.5),.20,17.,"e8e4da")
	get_child(get_child_count()-1).reparent(room,false)

# 안쪽의 가봉 자리: 전신 거울, 손님이 올라선 단, 다 지은 옷을 건 옷걸이대
func fitting() -> void:
	town.crate("yo_oak","yo_oak",Vector3(.17,0,-5.78),.62,0.,true,Vector2(.62,.12))
	town.face("yo_step",Vector3(-.14,.122,-6.09),Vector3.RIGHT,Vector3.BACK,Vector2(.62,.62),Vector2.ZERO,null,Vector2i.ONE,true)
	pair("guest_fit",Vector3(.17,.12,-5.78),PI,.15)
	for z: float in [-5.02,-6.42]:
		town.crate("metal","metal",Vector3(1.06,0,z),.03,0.,false,Vector2(.03,1.72))
	town.crate("metal","metal",Vector3(1.06,1.70,-5.72),1.42,0.,false,Vector2(.03,.03))
	for i in 5:
		town.face("yo_suit%d"%i,Vector3(.80,1.72,-5.14-i*.27),Vector3.RIGHT,Vector3.DOWN,town.extent("yo_suit%d"%i))
	town.face("yo_sleeves",Vector3(.81,1.58,-6.38),Vector3.BACK,Vector3.DOWN,Vector2(1.25,1.0625))
	town.lamp(Vector3(-.35,2.45,-5.7),"f7e6c4",.70,3.1)
	town.crate("ut_black","ut_black",Vector3(-.35,2.76,-5.7),.012,0.,false,Vector2(.012,TOP-2.76))
	town.loose("yo_lamp",Vector3(-.35,2.46,-5.7))
	# 거울 틀
	var g := GLASS
	for x: float in [g.position.x-.03,g.position.x+g.size.x/3.,g.position.x+g.size.x*2./3.,g.end.x+.03]:
		town.crate("yo_oak","yo_oak",Vector3(x,g.position.y-.06,BACK+.03),.05,0.,false,Vector2(.06 if x<g.position.x or x>g.end.x else .03,g.size.y+.12))
	for y: float in [g.position.y-.07,g.end.y]:
		town.crate("yo_oak","yo_oak",Vector3(g.get_center().x,y,BACK+.03),.06,0.,false,Vector2(g.size.x+.14,.07))
	town.face("yo_foxing",Vector3(g.position.x,g.end.y,BACK+.026),Vector3.RIGHT,Vector3.DOWN,g.size)

func mirror() -> void:
	glass_view = SubViewport.new()
	glass_view.size = Vector2i(560,600)
	glass_view.msaa_3d = Viewport.MSAA_2X
	glass_view.positional_shadow_atlas_size = 2048
	glass_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	town.world.add_child(glass_view)
	glass_view.world_3d = town.world.find_world_3d()
	glass_eye = Camera3D.new()
	glass_eye.cull_mask = ROOM|TWIN|7
	glass_eye.rotation.y = 0.      # 거울 뒤에서 방(세계의 북쪽)을 본다
	glass_view.add_child(glass_eye)
	var quad := QuadMesh.new()
	quad.size = GLASS.size
	var node := MeshInstance3D.new()
	node.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/mirror.gdshader")
	mat.set_shader_parameter("room",glass_view.get_texture())
	node.material_override = mat
	node.position = Vector3(GLASS.get_center().x,GLASS.get_center().y,BACK+.02)
	node.layers = REAL
	room.add_child(node)
	# 거울에 비친 나
	town.stage = room
	me = town.actor("me_stand",Vector3.ZERO,0.)
	me.layers = TWIN
	me.set_instance_shader_parameter("fold",Vector4(0,0,AMBIENT,-2.))
	me.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	twins.append(me)

# ---- 문: 안으로 열리는 유리문과 그 위의 종
func entrance() -> void:
	door = Node3D.new()
	door.position = Vector3(-1.262,0,FRONT_Z)
	add_child(door)
	town.stage = door
	town.bins = {}
	var s: Vector2 = town.extent("yo_door")
	for z: float in [-.02,.02]:
		town.face("yo_door",Vector3(0,s.y,z),Vector3.RIGHT,Vector3.DOWN,s)
	town.face("yo_blue",Vector3(s.x,s.y,-.02),Vector3.BACK,Vector3.DOWN,Vector2(.04,s.y))
	town.face("yo_open",Vector3(.23,1.36,.025),Vector3.RIGHT,Vector3.DOWN,town.extent("yo_open")*.66,Vector2.ZERO,null,Vector2i.ONE,true)
	town.pack()
	for node in door.get_children():
		node.layers = 4|ROOM
		node.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
	pane(Vector3(.125,1.94,0.),Vector3.RIGHT,Vector2(.594,1.25),door)
	bell = Node3D.new()
	bell.position = Vector3(-.62,2.30,FRONT_Z-.10)
	room.add_child(bell)
	town.stage = bell
	var b: MeshInstance3D = town.loose("yo_bell",Vector3(0,-.21,0))
	b.layers = ROOM

# ---- 걷는 자리
func covers(p: Vector3) -> bool:
	return near and p.z<.5 and p.z>BACK and absf(p.x)<1.5 and p.y<3.

func stand(_p: Vector3) -> float: return 0.

func allows(p: Vector3) -> bool:
	if p.z>FRONT_Z+.16:
		return p.x>-1.08 and p.x<-.56 or p.z>.45
	if p.z>-1.02:       # 문지방
		return gap>.8 and p.x>-1.02 and p.x<-.60
	if p.z>-2.06:       # 발틀 옆
		return p.x>-1.0 and p.x<.02
	if p.z>-4.8:        # 재단대 옆 통로
		return p.x>-1.12 and p.x<-.58
	return p.z>-6.05 and p.x>-1.12 and p.x<-.36

# ---- 움직임
func tick(delta: float,at: Vector3) -> void:
	var p := to_local(at)
	near = absf(p.x)<24. and p.z<14.
	visible = near
	if not near:
		glass_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if hold>=0.:
		wanted = hold>.5
	else:
		wanted = p.x>-1.5 and p.x<(-.1 if p.z>-1. else 1.5) and p.z<(1.35 if not wanted else 1.7) and p.z>BACK
	gap = move_toward(gap,1. if wanted else 0.,delta/1.15)
	settle()
	var now: float = floorf(town.clock*15.)/15.
	var swing_ := sin(gap*PI)
	bell.rotation.z = swing_*.5*sin(now*17.)
	shears.rotation.z = .05*sin(now*1.1)+.03*sin(now*2.7)
	bob.rotation.x = .20*sin(now*PI)
	for i in papers.size():
		papers[i].rotation.z = -.012-.022*(1.+sin(now*.9+i*1.7))*(1.+2.*swing_)
	# 발틀: 바느질하는 이의 발과 손에 맞춰 돌고 멎는다.
	var sew: float = fposmod(town.clock*12./32.+.1,1.)
	var run := minf(sew,.78)
	wheel.rotation.x = -run*TAU*16.
	treadle.rotation.x = .16*sin(run*TAU*8.)
	work.position.x = .96+.02*sin(run*TAU*3.)
	# 초크 줄은 손이 지나간 만큼 그어지고, 몸을 세워 가늠하는 동안 남아 있다.
	var cut_: float = fposmod(town.clock*7./24.,1.)
	var drawn := smoothstep(.12,.52,cut_)
	mark.visible = drawn>.02 and cut_<.93
	mark.scale.z = maxf(drawn,.02)
	ray.light_energy = SUN*(1.+.05*sin(now*.6)+.03*sin(now*1.7))
	look_back(delta,at,p)

# 거울 뒤로 뒤집은 눈에서 거울 틀만큼만 방을 본다. 거울 속 사람은 그 눈에 맞춰 방향을 고른다.
func look_back(delta: float,at: Vector3,p: Vector3) -> void:
	var plane := BACK+.02
	var d := p.z-plane
	var shown := d>.05 and p.z<2.2 and absf(p.x)<1.6
	glass_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if shown else SubViewport.UPDATE_DISABLED
	var behind := Vector3(p.x,p.y,plane*2.-p.z)
	if shown:
		var c := GLASS.get_center()
		glass_eye.global_position = to_global(behind)
		glass_eye.set_frustum(GLASS.size.y,Vector2(-(c.x-p.x),c.y-p.y),d,40.)
	for node in twins:
		node.set_meta("from",to_global(behind))
	pace = lerpf(pace,(at-was).length()/maxf(delta,.001) if delta>0. else 0.,.3)
	was = at
	me.position = Vector3(p.x,0.,p.z)
	me.set_meta("heading",town.eye.global_rotation.y+PI-global_rotation.y)
	town.play(me,"me_walk" if pace>.35 else "me_stand")

func settle() -> void:
	door.rotation.y = 1.5*smoothstep(0.,1.,smoothstep(.10,1.,gap))
