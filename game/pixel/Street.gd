extends Control
## 손으로 찍은 도트를 입힌 3D 상점가 입구(실험). 본편과 이어지지 않고 이 장면만 따로 켠다.
## 그림은 tools/pixel/draw.py 가 찍고, hand/ 에 같은 이름의 PNG 를 두면 그것을 먼저 쓴다.
const DOTS := Vector2i(640,360)
const M := 1./32.
const NORTH := -3.4
const SOUTH := 4.2
const HIGH := 7.
const EAST := 46.
const WEST := -29.
# [그림, 서쪽 끝]
const NORTH_ROW := [["n_coin",-28.6],["n_exchange",-20.6],["n_game",-10.],["n_shut",-4.],["n_drug",1.5],["n_barber",6.5],["n_book",11.5],["n_shut2",16.5],["n_kissa",22.5],["n_shut",27.],["n_game",32.5],["n_book",38.5]]
const SOUTH_ROW := [["s_ramen",-28.6],["s_yosai",-23.6],["s_brick",-16.6],["s_kaban",-11.6],["s_sake",-4.6],["s_watch",.4],["s_oden",4.4],["s_futon",8.9],["s_shut",14.9],["s_sake",20.4],["s_kaban",25.4],["s_watch",32.4],["s_oden",36.4]]
const LANES := [[-16.1,-10.,-1.],[-20.6,-16.6,1.]]
# 벽에 붙는 간판: 그림, 가운데 x, 아랫변 높이, 어느 쪽, 두께, 불빛 색(없으면 빈칸), 세기
const FLAT := [["sign_coin",-24.8,3.62,-1,.16,"6fc8ff",1.2],["sign_ramen",-25.95,2.78,1,.2,"ffb45e",.6],["sign_uta",-26.2,3.92,1,.12,"ffb45e",.4],
	["sign_game",-7.,3.2,-1,.18,"ff5fa8",1.6],["sign_drug",4.,3.2,-1,.16,"8cff9a",1.],["sign_barber",9.,3.2,-1,.14,"cfe6ff",.7],["sign_book",14.,3.2,-1,.14,"7fb0ff",.5],["sign_kissa",24.7,3.2,-1,.14,"ffb45e",.8],
	["sign_bag",-8.1,2.98,1,.14,"",0.],["sign_sake",-2.1,3.2,1,.16,"ff9a5e",1.],["sign_watch",2.4,3.2,1,.12,"",0.],["sign_oden",6.6,3.2,1,.14,"ffb45e",.8],["sign_futon",11.9,3.2,1,.12,"",0.],["sign_sake",22.9,3.2,1,.16,"ff9a5e",.8]]
# 길로 내민 세로 간판: 그림, x, 아랫변, 어느 쪽, 불빛
const BLADE := [["sign_v_ramen",-23.9,3.1,1,"ff5a48"],["sign_v_bag",-11.7,3.2,1,"ff5a48"],["sign_v_game",-9.8,3.2,-1,"58b8ff"],["sign_v_kissa",-1.,3.5,-1,"ff66b0"],["sign_v_sake",-4.7,3.4,1,"ffc04a"],["sign_v_drug",1.3,3.5,-1,"a8ffb0"],["sign_v_oden",4.2,3.4,1,"ff6a48"],["sign_v_pawn",9.2,3.7,1,"ffc04a"],["sign_v_book",11.3,3.4,-1,"60a0ff"],["sign_v_hotel",17.4,3.,-1,"5effd0"],["sign_v_watch",.2,3.7,1,"ffffff"],["sign_v_ramen",20.2,3.,1,"ff5a48"],["sign_v_kissa",27.2,3.4,-1,"ff66b0"],["sign_v_bag",25.2,3.,1,"ff5a48"]]
const VIEWS := {
	"front":[Vector3(-40.2,1.6,.2),Vector3(-28.,4.05,.55),66.],
	"mouth":[Vector3(-30.6,1.65,1.5),Vector3(-12.,2.9,-.2),66.],
	"ramen":[Vector3(-30.2,1.6,-1.6),Vector3(-25.2,2.35,4.2),66.],
	"deep":[Vector3(-13.,1.6,.9),Vector3(4.,2.9,.1),62.],
	"back":[Vector3(-19.,1.6,-1.2),Vector3(-31.,2.6,1.2),66.]}
var world: SubViewport
var below: SubViewport
var eye: Camera3D
var under: Camera3D
var bins := {}
var skins := {}
var boards: Array[Node3D] = []
var cloths: Array[Node3D] = []
var frames := {}
var walker: MeshInstance3D
var solid: Array[Rect2] = []
var turn := Vector2(0,.12)
var lit: Array[OmniLight3D] = []
var parade := false

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	world = screen(DOTS)
	below = screen(DOTS/2)
	add_child(world)
	below.world_3d = world.find_world_3d()
	world.add_child(below)
	eye = Camera3D.new()
	eye.cull_mask = 0b111
	eye.near = .06
	eye.far = 260.
	world.add_child(eye)
	under = Camera3D.new()
	under.cull_mask = 0b001
	under.near = .06
	under.far = 260.
	below.add_child(under)
	air()
	ground()
	rows()
	roof()
	west_end()
	goods()
	rain()
	pack()
	var show := TextureRect.new()
	show.texture = world.get_texture()
	show.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	show.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	show.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	show.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var last := ShaderMaterial.new()
	last.shader = load("res://pixel/palette.gdshader")
	last.set_shader_parameter("colors",ImageTexture.create_from_image(picture("palette")))
	last.set_shader_parameter("dots",Vector2(DOTS))
	show.material = last
	add_child(show)
	look("front")
	var args := OS.get_cmdline_user_args()
	if "--shots" in args or "--film" in args:
		parade = true
		record(args)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func screen(size_in: Vector2i) -> SubViewport:
	var v := SubViewport.new()
	v.size = size_in
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.msaa_3d = Viewport.MSAA_DISABLED
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	v.positional_shadow_atlas_size = 2048
	return v

func picture(title: String) -> Image:
	var hand := "res://pixel/hand/%s.png"%title
	var path := hand if FileAccess.file_exists(hand) else "res://pixel/art/%s.png"%title
	return Image.load_from_file(ProjectSettings.globalize_path(path)) if FileAccess.file_exists(path) else null

func skin(title: String,shader := "dot") -> ShaderMaterial:
	if title in skins:
		return skins[title]
	var im := picture(title)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/%s.gdshader"%shader)
	mat.set_shader_parameter("dots",Vector2(im.get_size()))
	im.generate_mipmaps()
	mat.set_shader_parameter("art",ImageTexture.create_from_image(im))
	var g := picture(title+".glow")
	if g:
		g.generate_mipmaps()
		mat.set_shader_parameter("glow",ImageTexture.create_from_image(g))
	mat.set_meta("size",Vector2(im.get_size())*M)
	skins[title] = mat
	return mat

func extent(title: String) -> Vector2:
	return skin(title).get_meta("size")

# 그림 한 장을 붙인 네모. at 은 왼쪽 위, right·down 은 단위 방향, size 는 m. shift 만큼 그림을 밀어 쓴다.
func face(title: String,at: Vector3,right: Vector3,down: Vector3,size_in: Vector2,shift := Vector2.ZERO,into: SurfaceTool = null) -> void:
	var tool := into
	if not tool:
		if title not in bins:
			bins[title] = SurfaceTool.new()
			bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
		tool = bins[title]
	var whole := extent(title)
	var n := right.cross(-down).normalized()
	for k: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
		tool.set_normal(n)
		tool.set_tangent(Plane(right,1. if n.cross(right).dot(down)>0. else -1.))
		tool.set_uv((k*size_in+shift)/whole)
		tool.add_vertex(at+right*size_in.x*k.x+down*size_in.y*k.y)

# side<0 은 북쪽 줄(남쪽을 봄), side>0 은 남쪽 줄. x0 은 서쪽 끝, z 는 앞면
func front(title: String,x0: float,y1: float,z: float,side: float,size_in := Vector2.ZERO,shift := Vector2.ZERO) -> void:
	var s := size_in if size_in!=Vector2.ZERO else extent(title)
	if side<0:
		face(title,Vector3(x0,y1,z),Vector3.RIGHT,Vector3.DOWN,s,shift)
	else:
		face(title,Vector3(x0+s.x,y1,z),Vector3.LEFT,Vector3.DOWN,s,shift)

# 앞면 그림과 옆면 그림을 입힌 상자. at 은 바닥 가운데, turn_in 은 앞면이 보는 방향(라디안, 0이면 남쪽)
func crate(title: String,flank: String,at: Vector3,deep: float,turn_in := 0.,back := false,size_in := Vector2.ZERO) -> void:
	var s := size_in if size_in!=Vector2.ZERO else extent(title)
	var b := Basis(Vector3.UP,turn_in)
	var r := b.x
	var o := b.z
	face(title,at-r*s.x*.5+o*deep*.5+Vector3.UP*s.y,r,Vector3.DOWN,s)
	face(title if back else flank,at+r*s.x*.5-o*deep*.5+Vector3.UP*s.y,-r,Vector3.DOWN,s)
	face(flank,at+r*s.x*.5+o*deep*.5+Vector3.UP*s.y,-o,Vector3.DOWN,Vector2(deep,s.y))
	face(flank,at-r*s.x*.5-o*deep*.5+Vector3.UP*s.y,o,Vector3.DOWN,Vector2(deep,s.y))
	face(flank,at-r*s.x*.5-o*deep*.5+Vector3.UP*s.y,r,o,Vector2(s.x,deep))
	face(flank,at-r*s.x*.5+o*deep*.5,r,-o,Vector2(s.x,deep))

func loose(title: String,at: Vector3,facing := true,pin := false) -> MeshInstance3D:
	var s := extent(title)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	face(title,Vector3(0. if pin else -s.x*.5,s.y,0),Vector3.RIGHT,Vector3.DOWN,s,Vector2.ZERO,tool)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = skin(title)
	node.position = at
	world.add_child(node)
	if facing:
		boards.append(node)
	return node

func pack() -> void:
	for title: String in bins:
		var node := MeshInstance3D.new()
		node.name = title.replace(".","_")
		node.mesh = bins[title].commit()
		node.material_override = skin(title)
		node.layers = 2 if title=="floor" else 1
		world.add_child(node)

func lamp(at: Vector3,tint: String,energy: float,reach: float,shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(tint)
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.1
	l.shadow_enabled = shadow
	l.shadow_bias = .06
	world.add_child(l)
	lit.append(l)
	return l

func air() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1a1b38")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = .8
	env.glow_bloom = .02
	env.glow_hdr_threshold = .74
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:
		env.set_glow_level(i,[0.,.5,.8,.7,.35,0.,0.][i])
	var node := WorldEnvironment.new()
	node.environment = env
	world.add_child(node)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-58,-62,0)
	moon.light_color = Color("7c8cff")
	moon.light_energy = .42
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 60.
	world.add_child(moon)

func ground() -> void:
	skin("floor","wet")
	var w := picture("floor_wet")
	w.generate_mipmaps()
	skin("floor").set_shader_parameter("wet",ImageTexture.create_from_image(w))
	skin("floor").set_shader_parameter("mirror",below.get_texture())
	face("floor",Vector3(-50,0,-16),Vector3.RIGHT,Vector3.BACK,Vector2(100,32))

func rows() -> void:
	for row: Array in [[NORTH_ROW,NORTH,-1.],[SOUTH_ROW,SOUTH,1.]]:
		for item: Array in row[0]:
			front(item[0],item[1],HIGH,row[1],row[2])
	# 골목: 양옆 벽과 끝 집
	for lane: Array in LANES:
		var z: float = NORTH if lane[2]<0 else SOUTH
		var far: float = z+lane[2]*8.
		var wide: float = lane[1]-lane[0]
		var a := minf(z,far)
		face("lane",Vector3(lane[0],HIGH,a),Vector3.BACK,Vector3.DOWN,Vector2(8,HIGH),Vector2(0,-1.))
		face("lane",Vector3(lane[1],HIGH,a+8.),Vector3.FORWARD,Vector3.DOWN,Vector2(8,HIGH),Vector2(0,-1.))
		front("lane",lane[0],6.,far,lane[2],Vector2(wide,6.))
		lamp(Vector3((lane[0]+lane[1])*.5,3.4,z+lane[2]*5.),"ffb060",1.6,7.)
	for item: Array in FLAT:
		var s := extent(item[0])
		var z: float = (NORTH+item[4]*.5) if item[3]<0 else (SOUTH-item[4]*.5)
		crate(item[0],"metal",Vector3(item[1],item[2],z),item[4],0. if item[3]<0 else PI)
		if item[5]!="":
			lamp(Vector3(item[1],item[2]+s.y*.3,z-item[3]*.75),item[5],item[6],5.5)
	for item: Array in BLADE:
		var s := extent(item[0])
		var z: float = (NORTH+.25+s.x*.5) if item[3]<0 else (SOUTH-.25-s.x*.5)
		crate(item[0],"metal",Vector3(item[1],item[2],z),.2,PI*.5,true)
		face("metal",Vector3(item[1]-.03,item[2]+s.y-.2,z-s.x*.5-.3),Vector3.BACK,Vector3.DOWN,Vector2(s.x+.6,.06))
		for out: float in [-.7,.7]:
			lamp(Vector3(item[1]+out,item[2]+s.y*.4,z),item[4],.75,5.)
	# 맨 끝
	face("end",Vector3(EAST+4.,6.25,-2.1),Vector3.BACK,Vector3.DOWN,extent("end"))
	face("wall",Vector3(EAST+4.2,9.,-9.),Vector3.BACK,Vector3.DOWN,Vector2(18,9))

func roof() -> void:
	# 처마에서 유리까지 비스듬한 천장, 그 위 완만한 유리 지붕
	var eaves := [Vector2(NORTH,6.85),Vector2(-1.2,7.8)]
	var south := [Vector2(SOUTH,6.85),Vector2(2.,7.8)]
	var ridge := Vector2(.4,8.75)
	for side in 2:
		var p: Vector2 = [eaves,south][side][0]
		var q: Vector2 = [eaves,south][side][1]
		var d := Vector3(0,q.y-p.y,q.x-p.x)
		face("soffit",Vector3(WEST,p.y,p.x),Vector3.RIGHT,d.normalized(),Vector2(EAST-WEST,d.length()))
		var e := Vector3(0,ridge.y-q.y-.25,ridge.x-q.x)
		face("glass",Vector3(WEST,q.y+.25,q.x),Vector3.RIGHT,e.normalized(),Vector2(EAST-WEST,e.length()))
		face("beam",Vector3(WEST,q.y+.27,q.x),Vector3.RIGHT,Vector3.DOWN,Vector2(EAST-WEST,.4))
		face("beam",Vector3(WEST,p.y+.1,p.x-signf(p.x)*.06),Vector3.RIGHT,Vector3.DOWN,Vector2(EAST-WEST,.4))
		var x := WEST+.4
		while x<EAST:
			# 유리를 받치는 초록 뼈대
			face("beam",Vector3(x,q.y+.05,q.x),e.normalized(),Vector3.DOWN,Vector2(e.length(),.26))
			face("beam",Vector3(x+.16,q.y+.05,q.x),e.normalized(),Vector3.DOWN,Vector2(e.length(),.26))
			face("beam",Vector3(x,q.y-.21,q.x),Vector3.RIGHT,e.normalized(),Vector2(.16,e.length()))
			x += 3.7
		x = WEST+2.
		while x<EAST:
			# 천장에 달린 형광등
			var at := Vector3(x,p.y+d.y*.55-.1,p.x+d.z*.55)
			for f in 2:
				face("tube",at+Vector3(0,.05,-.05 if f==0 else .05),Vector3.RIGHT,Vector3.DOWN,Vector2(2.4,.1))
			face("tube",at+Vector3(0,-.05,-.05),Vector3.RIGHT,Vector3.BACK,Vector2(2.4,.1))
			face("metal",at+Vector3(-.1,.06,-.1),Vector3.RIGHT,Vector3.BACK,Vector2(2.6,.2))
			if side==0:
				lamp(Vector3(x+1.2,6.2,.4),"ffd9a0",1.15 if x<10. else .8,8.5)
			x += 5.5
	for x: float in [-28.4,-20.7,-16.3,-9.9,-4.1,1.4,6.4,11.4,16.4,22.4,27.,32.5,38.4]:
		crate("post","post",Vector3(x,0,NORTH+.3),.22,0.,false,Vector2(.22,6.9))
		solid.append(Rect2(x-.3,NORTH-.1,.6,.8))
	for x: float in [-28.4,-20.7,-16.7,-11.5,-4.5,.3,8.8,14.8,20.3,25.3,32.3]:
		crate("post","post",Vector3(x,0,SOUTH-.3),.22,0.,false,Vector2(.22,6.9))
		solid.append(Rect2(x-.3,SOUTH-.7,.6,.8))
	# 가운데 매단 안내판과 시계
	crate("sign_hang","metal",Vector3(-17.6,4.55,.4),.18,-PI*.5,true)
	for z: float in [-2.2,3.]:
		crate("metal","metal",Vector3(-17.6,5.3,z),.05,0.,false,Vector2(.05,1.9))
	for side: float in [-1.,1.]:
		var c := extent("clock")
		face("clock",Vector3(-17.6+side*.13,4.45+c.y,.4-side*-c.x*.5),Vector3(0,0,-side),Vector3.DOWN,c)
	lamp(Vector3(-18.6,4.9,.4),"bcdcff",.6,4.)

func west_end() -> void:
	# 박공과 그 네온. 서쪽을 본다.
	var s := extent("gable")
	face("gable",Vector3(WEST-.35,9.35,.4-s.x*.5),Vector3.BACK,Vector3.DOWN,s)
	face("wall",Vector3(WEST-.1,9.,.4+s.x*.5-.3),Vector3.FORWARD,Vector3.DOWN,Vector2(s.x-.6,2.2))
	face("beam",Vector3(WEST-.36,6.72,.4-s.x*.5+.5),Vector3.BACK,Vector3.DOWN,Vector2(s.x-1.,.3))
	face("beam",Vector3(WEST-.36,6.46,.4-s.x*.5+.5),Vector3.BACK,Vector3.RIGHT,Vector2(s.x-1.,.4))
	for z: float in [-2.,.4,2.8]:
		lamp(Vector3(WEST-1.7,7.3,z),"66cfff",.7,9.5)
	lamp(Vector3(WEST-1.1,6.2,.4),"ff58a8",1.5,9.)
	# 골함석 3층집: 서쪽 옆면과 위층
	face("n_coin_side",Vector3(-28.6,10.5,NORTH-8.),Vector3.BACK,Vector3.DOWN,Vector2(8,10.5),Vector2(0,-3.5))
	face("rooftile",Vector3(-28.9,10.7,NORTH+.3),Vector3.RIGHT,Vector3(0,.5,-1).normalized(),Vector2(9,5))
	face("metal",Vector3(-28.9,10.72,NORTH-8.3),Vector3.BACK,Vector3.DOWN,Vector2(8.6,.3))
	front("wall",-28.6,10.5,NORTH-.02,-1.,Vector2(8,3.5))
	front("wall",-20.6,9.,NORTH-.02,-1.,Vector2(4.5,2.))
	front("wall",-10.,9.,NORTH-.02,-1.,Vector2(56,2.))
	# 남쪽 모퉁이의 콘크리트 집
	front("s_concrete",-35.7,HIGH,SOUTH+.6,1.)
	face("s_concrete_side",Vector3(-35.7,HIGH,SOUTH+.6),Vector3.BACK,Vector3.DOWN,Vector2(8,HIGH))
	# 모퉁이 여관 네온과 벽에 붙은 것들
	crate("sign_v_hotel","metal",Vector3(-36.2,2.1,SOUTH+.75),.2,PI*.5,true)
	for out: float in [-.8,.7]:
		lamp(Vector3(-36.2+out,4.6,SOUTH+.9),"4effc8",1.1,6.)
	crate("sign_v_game","metal",Vector3(-29.1,5.9,NORTH-1.1),.2,PI*.5,true)
	lamp(Vector3(-30.,7.4,NORTH-1.1),"58b8ff",1.,6.)
	crate("aircon","metal",Vector3(-35.9,.12,SOUTH+2.6),.36,-PI*.5)
	loose("plant2",Vector3(-36.1,0,SOUTH+1.5))
	loose("bike_r",Vector3(-36.3,0,SOUTH+4.),false).rotation.y = -PI*.5
	face("metal",Vector3(-35.9,7.2,SOUTH+.5),Vector3.RIGHT,Vector3.DOWN,Vector2(6.8,.3))
	front("wall",-29.2,9.2,SOUTH+.02,1.,Vector2(76,2.3))
	lamp(Vector3(-32.4,2.4,SOUTH-.5),"ffb458",.8,5.5,true)
	# 뒤 산비탈
	for k in 3:
		var z: float = [-150.,-20.,60.][k]
		var title := "hill"
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		face(title,Vector3.ZERO,Vector3.RIGHT,Vector3.DOWN,extent(title),Vector2.ZERO,tool)
		var node := MeshInstance3D.new()
		node.mesh = tool.commit()
		node.material_override = skin(title)
		node.scale = Vector3.ONE*[9.5,8.,8.][k]
		node.position = [Vector3(-90,42,-105),Vector3(118,40,-100),Vector3(118,30,40)][k]
		node.rotation.y = [0.,-PI*.5,-PI*.5][k]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(node)
	# 바깥 전봇대와 전선
	crate("pole_wood","pole_wood",Vector3(-32.6,0,-4.6),.34,PI*.5,true,Vector2(.34,10.))
	crate("trans","trans",Vector3(-32.6,7.2,-4.1),.6,PI*.5,true)
	crate("metal","metal",Vector3(-32.6,9.2,-4.6),.1,PI*.5,true,Vector2(2.2,.12))
	crate("lamp","metal",Vector3(-33.4,5.5,-4.3),.3,PI*.5)
	lamp(Vector3(-33.6,5.1,-4.2),"ffc67a",2.4,9.,true)
	solid.append(Rect2(-33.,-5.,.9,.9))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for w: Array in [[Vector3(-32.6,9.3,-5.5),Vector3(-62,10.5,-6.5),1.2],[Vector3(-32.6,9.3,-3.7),Vector3(-62,10.5,-3.),1.3],[Vector3(-32.6,9.3,-5.5),Vector3(20,11,-13),1.6],[Vector3(-32.6,9.3,-4.1),Vector3(-28.6,8.9,-4.4),.3],[Vector3(-32.6,8.3,-4.5),Vector3(-34.6,7.1,4.9),.9],[Vector3(-32.6,8.,-4.5),Vector3(-34.2,7.1,4.9),1.1],[Vector3(-32.6,9.2,-4.),Vector3(-62,9.6,7.),1.5]]:
		wire(tool,w[0],w[1],w[2])
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = thin(0,Color("0b0a14"))
	node.layers = 1
	node.custom_aabb = AABB(Vector3(-70,0,-20),Vector3(120,20,40))
	world.add_child(node)

func wire(tool: SurfaceTool,a: Vector3,b: Vector3,sag: float) -> void:
	const N := 16
	for i in N:
		var p := [a.lerp(b,float(i)/N),a.lerp(b,float(i+1)/N)]
		for k in 2:
			var t := float(i+k)/N
			p[k].y -= sag*4.*t*(1.-t)
		var d: Vector3 = (p[1]-p[0]).normalized()
		for k: Array in [[0,0],[0,1],[1,1],[0,0],[1,1],[1,0]]:
			tool.set_normal(d)
			tool.set_uv(Vector2(k[1],0))
			tool.add_vertex(p[k[0]])

func thin(kind: int,tint: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/thread.gdshader")
	mat.set_shader_parameter("kind",kind)
	mat.set_shader_parameter("tint",tint)
	return mat

func rain() -> void:
	for kind in [1,2]:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		many.mesh = quad
		many.instance_count = 2600 if kind==1 else 260
		var dice := RandomNumberGenerator.new()
		dice.seed = 5
		for i in many.instance_count:
			many.set_instance_transform(i,Transform3D.IDENTITY)
			many.set_instance_custom_data(i,Color(dice.randf(),dice.randf(),dice.randf(),dice.randf()))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = thin(kind,Color("5b86b8") if kind==1 else Color("7fbcd6"))
		if kind==2:
			for n in 2:
				node.material_override.set_shader_parameter("drop%d"%n,ImageTexture.create_from_image(picture("splash%d"%n)))
		node.layers = 4
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-100,-2,-60),Vector3(200,30,120))
		world.add_child(node)

func flag(title: String,at: Vector3,turn_in: float) -> void:
	crate("metal","metal",at,.04,0.,false,Vector2(.04,2.75))
	crate("metal","metal",at,.34,0.,false,Vector2(.34,.14))
	var node := loose(title,at+Vector3(0,.2,0),false,true)
	node.set_meta("turn",turn_in)
	cloths.append(node)

func goods() -> void:
	crate("vending","vending_side",Vector3(-27.45,0,NORTH-.02),.75)
	crate("vending_red","vending_red_side",Vector3(-26.3,0,NORTH-.02),.75)
	lamp(Vector3(-26.9,1.3,NORTH+1.1),"bfe4ff",.9,5.,true)
	flag("flag_pink",Vector3(-28.9,0,NORTH+.35),.35)
	flag("flag_red",Vector3(-19.9,0,NORTH+.6),.2)
	# 라멘집 앞: 천, 등, 접이 간판
	lamp(Vector3(-26.1,1.3,SOUTH-1.9),"ffae52",.9,6.,true)
	for i in 4:
		loose("lantern" if i%2==0 else "lantern_w",Vector3(-28.0+i*1.25,1.98,SOUTH-.42))
	lamp(Vector3(-26.1,2.2,SOUTH-.9),"ff7a4a",.25,3.6)
	crate("standsign","metal",Vector3(-23.9,0,SOUTH-.75),.25,-PI*.5,true)
	lamp(Vector3(-24.4,.7,SOUTH-.9),"ffc04a",.6,2.6)
	crate("board","board",Vector3(-27.9,0,SOUTH-1.),.18,PI*.86,true)
	for k: Array in [[-23.1,0,"crate",.0],[-23.1,.375,"crate_g",.06],[-22.55,0,"crate",.1]]:
		crate(k[2],k[2],Vector3(k[0],k[1],SOUTH-.3),.36,PI+k[3])
	for k: Array in [["plant0",-21.6,SOUTH-.35],["plant1",-20.95,SOUTH-.4],["plant2",-16.1,SOUTH-.4],["plant0",-20.2,NORTH+.35],["plant1",-17.2,NORTH+.35],["plant2",-16.6,NORTH+.4],["plant0",-9.4,NORTH+.4],["plant2",-1.,SOUTH-.4],["plant1",6.,NORTH+.4],["plant0",7.,SOUTH-.4],["plant1",-30.,SOUTH+.3],["plant2",-30.7,SOUTH+.3],["plant0",22.8,NORTH+.4]]:
		loose(k[0],Vector3(k[1],0,k[2]))
	loose("umbrellas",Vector3(-24.35,0,SOUTH-.32))
	loose("bags",Vector3(-10.6,0,NORTH-.5))
	loose("bags",Vector3(-19.6,0,SOUTH+.6))
	# 자전거: 골목 어귀에 나란히
	for i in 4:
		var b := loose(["bike_r","bike_b","bike_s","bike_b"][i],Vector3(-15.2+i*.75,0,NORTH-.9-.1*(i%2)),false)
		b.rotation.y = PI*.5-.28
	for i in 2:
		var b := loose(["bike_s","bike_r"][i],Vector3(-13.5+i*2.3,0,SOUTH-.55),false)
		b.rotation.y = .06
	for k: Array in [[-7.,4.6,-1],[-14.6,3.3,1],[3.1,2.,1],[15.,4.6,-1],[-22.1,5.95,1]]:
		crate("aircon","metal",Vector3(k[0],k[1]+(0. if k[1]<4. else .2),(NORTH+.2) if k[2]<0 else (SOUTH-.2)),.36,0. if k[2]<0 else PI)
	# 표지, 십자, 이발소 등
	loose("walksign",Vector3(-16.3,2.7,NORTH+.55))
	crate("cross","cross",Vector3(1.9,2.9,NORTH+.55),.12,PI*.5,true)
	lamp(Vector3(1.4,3.3,NORTH+.8),"7dff8a",.9,4.5)
	var pole := loose("pole0",Vector3(6.9,1.3,NORTH+.3))
	frames[pole] = [["pole0","pole1","pole2","pole3"],6.]
	for x: float in [-3.6,-.6]:
		loose("lantern",Vector3(x,2.2,SOUTH-.35))
	for x: float in [4.9,8.2]:
		loose("lantern_w",Vector3(x,2.2,SOUTH-.35))
	lamp(Vector3(-2.2,1.5,SOUTH-1.),"ff9850",1.1,4.5)
	lamp(Vector3(6.5,1.5,SOUTH-1.),"ffb050",1.1,4.5)
	lamp(Vector3(-7.,1.5,NORTH+1.),"e070ff",1.5,5.)
	lamp(Vector3(4.,1.5,NORTH+1.),"ffd890",1.,4.5)
	lamp(Vector3(9.,1.5,NORTH+1.),"8fd0ff",1.,4.5)
	lamp(Vector3(14.,1.5,NORTH+1.),"ffc070",.9,4.5)
	var cat := loose("cat0",Vector3(-22.55,.375,SOUTH-.34))
	frames[cat] = [["cat0","cat0","cat0","cat1"],1.6]
	walker = loose("walker0",Vector3(-31.6,0,-.7))
	frames[walker] = [["walker0","walker1","walker2","walker3"],5.]
	for title: String in ["pole1","pole2","pole3","cat1","walker1","walker2","walker3"]:
		skin(title)

func look(title: String) -> void:
	var v: Array = VIEWS[title]
	eye.position = v[0]
	eye.fov = v[2]
	eye.look_at(v[1])
	turn = Vector2(eye.rotation.y,eye.rotation.x)
	refresh()

func refresh() -> void:
	# 바닥에 비친 눈: 위치와 방향을 뒤집고 그림은 셰이더가 위아래로 뒤집어 읽는다.
	var m := func(v: Vector3) -> Vector3: return Vector3(v.x,-v.y,v.z)
	var b := eye.basis
	under.basis = Basis(m.call(b.x),-m.call(b.y),m.call(b.z))
	under.position = m.call(eye.position)
	under.fov = eye.fov
	var now := Time.get_ticks_msec()*.001 if not parade else clock
	for node in boards:
		var to := eye.position-node.position
		node.rotation.y = atan2(to.x,to.z)
	for node in cloths:
		node.rotation.y = node.get_meta("turn")+.16*roundf(2.*sin(floorf(now*6.)/6.*2.3+node.position.x))/2.
	for node: MeshInstance3D in frames:
		var f: Array = frames[node]
		node.material_override = skin(f[0][int(now*f[1])%f[0].size()])

var clock := 0.
func _process(delta: float) -> void:
	clock += delta
	walker.position.x = -33.+fposmod(clock*.55+1.4,30.)
	if not parade:
		var push := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		push += Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		if push.length()>.1:
			var way := Basis(Vector3.UP,turn.x)*Vector3(push.x,0,push.y).normalized()*delta*(4.2 if Input.is_physical_key_pressed(KEY_SHIFT) else 2.1)
			for step: Vector3 in [Vector3(way.x,0,0),Vector3(0,0,way.z)]:
				if open(eye.position+step):
					eye.position += step
			eye.position.y = 1.6+.03*sin(clock*9.)
		eye.rotation = Vector3(turn.y,turn.x,0)
	refresh()

func open(p: Vector3) -> bool:
	var q := Vector2(p.x,p.z)
	for r in solid:
		if r.has_point(q):
			return false
	if p.x<-29.5:
		return p.x>-46. and p.z>-8. and p.z<SOUTH+.2
	if p.x>EAST-6.:
		return false
	for lane: Array in LANES:
		if p.x>lane[0]+.4 and p.x<lane[1]-.4 and p.z*lane[2]>0. and absf(p.z)<10.:
			return true
	return p.z>NORTH+.5 and p.z<SOUTH-.5

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		turn -= event.relative*.0022
		turn.y = clampf(turn.y,-1.2,1.2)
	elif event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and not parade:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# --shots 폴더 [시점…]  또는  --film 폴더 장수. 창은 640×360 으로 켠다.
func record(args: PackedStringArray) -> void:
	var film := "--film" in args
	var at := args.find("--film" if film else "--shots")
	var folder := args[at+1]
	if film:
		var count := int(args[at+2])
		var path := Curve3D.new()
		for p: Vector3 in [Vector3(-41.5,1.6,1.7),Vector3(-34,1.6,1.5),Vector3(-27.5,1.6,.6),Vector3(-20.,1.6,.9),Vector3(-12.,1.6,.3)]:
			path.add_point(p,Vector3(-2.,0,0),Vector3(2.,0,0))
		for i in count:
			var t := float(i)/count
			eye.fov = 66.
			eye.position = path.sample_baked(t*path.get_baked_length(),true)+Vector3(0,.03*sin(i*.75),0)
			var aim := eye.position+Vector3(10,2.0-1.0*smoothstep(0.,.5,t),lerpf(-1.1,2.4,smoothstep(.25,.5,t))-3.2*smoothstep(.55,.85,t))
			eye.look_at(aim)
			refresh()
			await RenderingServer.frame_post_draw
			if i>0:
				get_viewport().get_texture().get_image().save_png("%s/%04d.png"%[folder,i])
	else:
		var wanted := args.slice(at+2)
		for title: String in (wanted if wanted.size() else PackedStringArray(VIEWS.keys())):
			look(title)
			for i in 4:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png"%[folder,title])
			print("shot ",title)
	OS.kill(OS.get_process_id())
