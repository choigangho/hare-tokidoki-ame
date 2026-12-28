extends Control
## 손으로 찍은 도트를 입힌 3D 상점가 입구(실험). 본편과 이어지지 않고 이 장면만 따로 켠다.
## 그림은 tools/pixel/draw.py 가 찍고, hand/ 에 같은 이름의 PNG 를 두면 그것을 먼저 쓴다.
const ROUGH := Vector2i(640,360)
# 고운 화면은 창 크기 그대로 그린다.
var FINE := Vector2i(1280,720)
const M := 1./32.
const NORTH := -3.4
const SOUTH := 4.2
const HIGH := 7.
const EAST := 46.
const WEST := -29.
# [그림, 서쪽 끝]
const NORTH_ROW := [["n_coin",-28.6],["n_exchange",-20.6],["n_game",-10.],["n_toy",-4.],["n_drug",1.5],["n_barber",6.5],["n_book",11.5],["n_record",16.5],["n_kissa",22.5],["n_fish",27.],["n_game",32.5],["n_book",38.5]]
const SOUTH_ROW := [["s_ramen",-28.6],["s_yosai",-23.6],["s_brick",-16.6],["s_kaban",-11.6],["s_sake",-4.6],["s_watch",.4],["s_oden",4.4],["s_candy",8.9],["s_yaki",14.9],["s_sake",20.4],["s_kaban",25.4],["s_watch",32.4],["s_oden",36.4]]
const LANES := [[-16.1,-10.,-1.],[-20.6,-16.6,1.]]
# 벽에 붙는 간판: 그림, 가운데 x, 아랫변 높이, 어느 쪽, 두께, 불빛 색(없으면 빈칸), 세기
const FLAT := [["sign_coin",-23.2,3.62,-1,.16,"6fc8ff",.8],["sign_ramen",-25.95,2.78,1,.2,"ffb45e",.5],["sign_uta",-26.2,3.92,1,.12,"ffb45e",.4],
	["sign_taiyaki",-18.35,2.98,-1,.16,"ffc04a",.8],["sign_tailor",-22.1,3.7,1,.12,"ff8a5a",.4],["sign_flower",-14.1,3.2,1,.14,"a8ff9a",.6],
	["sign_game",-7.,3.2,-1,.18,"ff5fa8",1.3],["sign_toy",-1.25,3.2,-1,.16,"5effd0",.9],["sign_drug",4.,3.2,-1,.16,"8cff9a",.8],["sign_barber",9.,3.2,-1,.14,"cfe6ff",.6],["sign_book",14.,3.2,-1,.14,"7fb0ff",.5],["sign_record",19.5,3.2,-1,.16,"ff66c0",1.],["sign_kissa",24.7,3.2,-1,.14,"ffb45e",.7],["sign_fish",29.75,3.2,-1,.16,"60b0ff",1.],
	["sign_bag",-8.1,3.2,1,.14,"ffe8c0",.5],["sign_sake",-2.1,3.2,1,.16,"ff9a5e",.8],["sign_watch",2.4,3.2,1,.12,"ffd060",.5],["sign_oden",6.6,3.2,1,.14,"ffb45e",.7],["sign_candy",11.9,3.2,1,.14,"ffc040",.8],["sign_yaki",17.65,3.2,1,.16,"ff7a48",.9],["sign_sake",22.9,3.2,1,.16,"ff9a5e",.8]]
# 길로 내민 세로 간판: 그림, x, 아랫변, 어느 쪽, 불빛
const BLADE := [["sign_v_ramen",-23.9,3.1,1,"ff5a48"],["sign_v_flower",-11.9,3.7,1,"ff66b0"],["sign_v_bag",-10.9,3.3,1,"ff5a48"],["sign_v_game",-9.8,3.3,-1,"58b8ff"],["sign_v_toy",-3.9,3.6,-1,"5effd0"],["sign_v_sake",-4.7,3.6,1,"ffc04a"],["sign_v_drug",1.3,3.7,-1,"a8ffb0"],["sign_v_oden",4.2,3.6,1,"ff6a48"],["sign_v_pawn",9.2,3.9,1,"ffc04a"],["sign_v_book",11.3,3.6,-1,"60a0ff"],["sign_v_record",16.7,3.3,-1,"c070ff"],["sign_v_yaki",15.1,3.3,1,"ffb040"],["sign_v_watch",.2,3.9,1,"ffffff"],["sign_v_kissa",22.3,3.5,-1,"ff66b0"],["sign_v_fish",27.2,3.7,-1,"58b8ff"],["sign_v_sake",20.2,3.6,1,"ffc04a"],["sign_v_bag",25.2,3.3,1,"ff5a48"]]
# 줄무늬 차양: 가운데 x, 너비, 어느 쪽, 색
const AWNINGS := [[-18.35,4.,-1,3],[-14.1,4.6,1,2],[-8.1,6.6,1,0],[-1.25,5.,-1,5],[4.,4.6,-1,2],[9.,4.6,-1,1],[14.,4.6,-1,1],[24.75,4.2,-1,0],[2.4,3.6,1,3],[11.9,5.6,1,4],[17.65,5.,1,0],[29.75,5.,-1,1]]
# 들어갈 수 있는 문: 가운데 x, 어느 쪽, 가게
const DOORS := [[-26.1,1,"ramen"],[-22.1,1,"tailor"],[-14.1,1,"flower"],[-8.1,1,"bag"],[-2.1,1,"sake"],[2.4,1,"clock"],[6.65,1,"oden"],[11.9,1,"candy"],[17.65,1,"yaki"],[22.9,1,"sake"],
	[-23.16,-1,"locker"],[-18.35,-1,"taiyaki"],[-7.,-1,"game"],[-1.25,-1,"toy"],[4.,-1,"drug"],[9.,-1,"barber"],[14.,-1,"book"],[19.5,-1,"record"],[24.75,-1,"kissa"],[29.75,-1,"fish"],[35.5,-1,"game"]]
const VIEWS := {
	"front":[Vector3(-40.2,1.6,.2),Vector3(-28.,4.05,.55),66.],
	"mouth":[Vector3(-30.6,1.65,1.5),Vector3(-12.,2.9,-.2),66.],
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
var street: Node3D
var stage: Node3D
var last: ShaderMaterial
var hint: Label
var fine := true
var trades := {}
var rooms := {}
# 지금 있는 가게(없으면 빈 글자), 드나드는 중이면 그 시각
var inside := ""
var going := ""
var step_at := -1.
var came := Vector3.ZERO
var facing := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	FINE = Vector2i(get_window().size)
	fine = "--rough" not in OS.get_cmdline_user_args()
	world = screen(FINE)
	below = screen(FINE/2)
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
	street = Node3D.new()
	world.add_child(street)
	stage = street
	trades = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/art/trades.json"))
	air()
	ground()
	rows()
	roof()
	west_end()
	goods()
	festive()
	rain()
	pack()
	var show := TextureRect.new()
	show.texture = world.get_texture()
	show.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	show.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	show.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	show.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	last = ShaderMaterial.new()
	last.shader = load("res://pixel/palette.gdshader")
	last.set_shader_parameter("colors",ImageTexture.create_from_image(picture("palette")))
	show.material = last
	add_child(show)
	hint = Label.new()
	hint.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM,PRESET_MODE_MINSIZE,40)
	hint.grow_horizontal = GROW_DIRECTION_BOTH
	var font := FontFile.new()
	font.load_dynamic_font(ProjectSettings.globalize_path("res://assets/fonts/GowunBatang-Regular.ttf"))
	hint.add_theme_font_override("font",font)
	hint.add_theme_font_size_override("font_size",24)
	hint.add_theme_color_override("font_color",Color("fff2b0"))
	hint.add_theme_color_override("font_outline_color",Color("0b0a14"))
	hint.add_theme_constant_override("outline_size",8)
	add_child(hint)
	grain(fine)
	look("front")
	var args := OS.get_cmdline_user_args()
	if "--shots" in args or "--film" in args:
		parade = true
		record(args)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# 고운 화면(도트 그림에 매끄러운 빛)과 굵은 도트 화면(640×360, 56색)을 바꾼다.
func grain(smooth: bool) -> void:
	fine = smooth
	var size_now := FINE if smooth else ROUGH
	world.size = size_now
	below.size = size_now/2
	world.msaa_3d = Viewport.MSAA_4X if smooth else Viewport.MSAA_DISABLED
	last.set_shader_parameter("dots",Vector2(size_now))
	for mat: ShaderMaterial in skins.values()+threads+[last]:
		mat.set_shader_parameter("fine",float(smooth))

var threads: Array[ShaderMaterial] = []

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
	mat.set_shader_parameter("fine",float(fine))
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
	stage.add_child(node)
	if facing:
		boards.append(node)
	return node

func pack() -> void:
	# 모아 둔 네모를 그림마다 한 덩어리로 묶어 지금 무대에 세운다.
	for title: String in bins:
		var node := MeshInstance3D.new()
		node.name = title.replace(".","_")
		node.mesh = bins[title].commit()
		node.material_override = skin(title)
		node.layers = 2 if title=="floor" else 1
		stage.add_child(node)
	bins = {}

func lamp(at: Vector3,tint: String,energy: float,reach: float,shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(tint)
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.1
	l.light_volumetric_fog_energy = 3.
	l.shadow_enabled = shadow
	l.shadow_bias = .06
	stage.add_child(l)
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
	env.glow_intensity = .7
	# 등불 둘레와 길 안쪽에 끼는 옅은 안개. 빛이 닿은 자리만 뿌옇게 떠오른다.
	env.volumetric_fog_enabled = "--no-fog" not in OS.get_cmdline_user_args()
	env.volumetric_fog_density = .021
	env.volumetric_fog_albedo = Color("c8ccff")
	env.volumetric_fog_emission = Color("0a0c1c")
	env.volumetric_fog_length = 48.
	env.volumetric_fog_ambient_inject = 0.
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.glow_bloom = .02
	env.glow_hdr_threshold = .74
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:
		env.set_glow_level(i,[0.,.5,.8,.7,.35,0.,0.][i])
	var node := WorldEnvironment.new()
	node.environment = env
	stage.add_child(node)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-58,-62,0)
	moon.light_color = Color("7c8cff")
	moon.light_energy = .34
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 60.
	stage.add_child(moon)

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
				lamp(Vector3(x+1.2,6.2,.4),"ffc88a",.62 if x<10. else .45,8.5)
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
		stage.add_child(node)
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
	stage.add_child(node)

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
	threads.append(mat)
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
		stage.add_child(node)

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
	for k: Array in [[-7.,4.6,-1],[-14.6,3.3,1],[3.1,2.,1],[15.,4.6,-1],[-22.1,5.95,1]]:
		crate("aircon","metal",Vector3(k[0],k[1]+(0. if k[1]<4. else .2),(NORTH+.2) if k[2]<0 else (SOUTH-.2)),.36,0. if k[2]<0 else PI)
	# 표지, 십자, 이발소 등
	loose("walksign",Vector3(-16.3,2.7,NORTH+.55))
	crate("cross","cross",Vector3(1.9,2.9,NORTH+.55),.12,PI*.5,true)
	lamp(Vector3(1.4,3.3,NORTH+.8),"7dff8a",.9,4.5)
	var pole := loose("pole0",Vector3(6.9,1.3,NORTH+.3))
	frames[pole] = [["pole0","pole1","pole2","pole3"],6.]
	for k: Array in [[-3.9,1],[-2.7,1],[-1.5,1],[-.3,1],[5.,1],[6.1,1],[7.2,1],[8.3,1],[21.2,1],[22.4,1],[23.6,1]]:
		loose("lantern" if k[0]<4.9 or k[0]>20. else "lantern_w",Vector3(k[0],2.35,SOUTH-.5))
	# 열린 가게마다 문 앞으로 쏟아지는 불빛
	for d: Array in DOORS:
		if d[2]!="ramen":
			lamp(Vector3(d[0],1.7,(SOUTH-1.1) if d[1]>0 else (NORTH+1.1)),trades[d[2]].light,1.25,5.6)
	var cat := loose("cat0",Vector3(-22.55,.375,SOUTH-.34))
	frames[cat] = [["cat0","cat0","cat0","cat1"],1.6]
	walker = loose("walker0",Vector3(-31.6,0,-.7))
	frames[walker] = [["walker0","walker1","walker2","walker3"],5.]
	for title: String in ["pole1","pole2","pole3","cat1","walker1","walker2","walker3"]:
		skin(title)

# 차양, 길을 가로지르는 꼬마 등, 손님
func festive() -> void:
	for a: Array in AWNINGS:
		var out: float = -a[2]*1.
		var wall: float = NORTH if a[2]<0 else SOUTH
		var right := Vector3.RIGHT if a[2]<0 else Vector3.LEFT
		var from: Vector3 = Vector3(a[0],3.16,wall)-right*a[1]*.5
		var slope := Vector3(0,-.42,out*.95)
		face("awn%d"%a[3],from,right,slope.normalized(),Vector2(a[1],slope.length()))
		face("awn%d_hem"%a[3],from+slope,right,Vector3.DOWN,Vector2(a[1],.28))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for x: float in [-27.,-22.4,-14.6,-8.4,-2.8,3.,8.6,14.4,20.,26.]:
		var a := Vector3(x,5.9,NORTH+.2)
		var b := Vector3(x+1.5,5.9,SOUTH-.2)
		wire(tool,a,b,.85)
		for i in range(1,12):
			var t := i/12.
			var p := a.lerp(b,t)
			p.y -= .85*4.*t*(1.-t)+.17
			loose(["bulb_o","bulb_r","bulb_o","bulb_b"][(i+n)%4],p)
		n += 1
		lamp(Vector3(x+.75,4.7,.4),"ffbe70",.42,5.5)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = thin(0,Color("0b0a14"))
	node.custom_aabb = AABB(Vector3(-70,0,-20),Vector3(120,20,40))
	stage.add_child(node)
	for k: Array in [["folk6_back",-17.6,NORTH+1.35],["folk9_back",-13.4,SOUTH-1.5],["folk2",-5.3,NORTH+1.6],["folk8_back",-1.9,NORTH+1.4],["folk7_back",-2.6,SOUTH-1.4],["folk3",.6,1.1],["folk9",5.7,-.9],["folk6_back",11.2,SOUTH-1.4],["folk1_back",13.2,NORTH+1.5],["folk4",18.2,.7],["folk8_back",17.1,SOUTH-1.4],["folk7",24.2,-.6],["folk0_back",29.2,NORTH+1.5]]:
		loose(k[0],Vector3(k[1],0,k[2]))
	for k: Array in [[-25.2,2.55,SOUTH-.5],[-18.7,2.2,NORTH+1.2],[6.9,2.3,SOUTH-1.2],[17.9,2.3,SOUTH-1.2]]:
		frames[loose("steam0",Vector3(k[0],k[1],k[2]))] = [["steam0","steam1","steam2"],4.]
	for title: String in ["steam1","steam2"]:
		skin(title)

const WIDE := 6.
const DEEP := 5.
const TALL := 3.

# 가게 안. 문이 있는 면이 z=0 이고 안쪽이 -z. 처음 들어갈 때 한 번만 짓는다.
func room(trade: String) -> Node3D:
	if trade in rooms:
		return rooms[trade]
	var kept := bins
	bins = {}
	var node := Node3D.new()
	node.position = Vector3(rooms.size()*14.,0,200)
	world.add_child(node)
	stage = node
	var info: Dictionary = trades[trade]
	var t := "in_"+trade
	face(t+"_back",Vector3(-WIDE*.5,TALL,-DEEP),Vector3.RIGHT,Vector3.DOWN,Vector2(WIDE,TALL))
	face(t+"_left",Vector3(-WIDE*.5,TALL,0),Vector3.FORWARD,Vector3.DOWN,Vector2(DEEP,TALL))
	face(t+"_right",Vector3(WIDE*.5,TALL,-DEEP),Vector3.BACK,Vector3.DOWN,Vector2(DEEP,TALL))
	face("in_floor_"+info.floor,Vector3(-WIDE*.5,0,-DEEP),Vector3.RIGHT,Vector3.BACK,Vector2(WIDE,DEEP))
	face("in_ceil",Vector3(-WIDE*.5,TALL,-DEEP),Vector3.RIGHT,Vector3.BACK,Vector2(WIDE,DEEP))
	for x: float in [-2.,0.,2.]:
		crate("in_ceil","in_ceil",Vector3(x,TALL-.2,-DEEP*.5),DEEP,0.,false,Vector2(.18,.2))
	var keeper := "folk%d"%int(info.who)
	match info.style:
		"bar":
			table(t,Vector3(-.45,0,-2.75),4.,.6,0.,[0,1],[-.12,.12])
			table(t,Vector3(-.6,0,-4.65),4.,.6,0.,[2],[0.])
			loose(keeper,Vector3(-.2,0,-3.75))
			loose("folk5" if keeper!="folk5" else "folk1",Vector3(1.3,0,-3.95))
			for k in 2:
				crate("in_pot","metal",Vector3(-1.9+k*1.15,.94,-4.6),.5)
				frames[loose("steam%d"%k,Vector3(-1.9+k*1.15,1.7,-4.4))] = [["steam0","steam1","steam2"],3.+k]
			for k in 5:
				loose("in_stool",Vector3(-2.1+k*.82,0,-2.05))
			loose("folk6_seat",Vector3(-2.1,.45,-2.02))
			loose("folk8_seat",Vector3(-1.28,.45,-2.02))
			loose("folk9_seat",Vector3(1.18,.45,-2.02))
			# 옆 벽에 붙인 작은 상
			table(t,Vector3(2.45,0,-2.2),1.5,.75,-PI*.5,[1],[0.])
			loose("in_stool",Vector3(2.1,0,-1.2))
			loose("standsign",Vector3(-2.7,0,-.5))
		"game":
			for k in 6:
				crate("in_cab%d"%(k%4),"in_cab%d_side"%(k%4),Vector3(-2.1+k*.8,0,-4.5),.75)
			for k in 4:
				crate("in_cab%d"%((k+1)%4),"in_cab%d_side"%((k+1)%4),Vector3(-2.55,0,-3.4+k*.8),.75,PI*.5)
				crate("in_cab%d"%((k+2)%4),"in_cab%d_side"%((k+2)%4),Vector3(2.55,0,-3.4+k*.8),.75,-PI*.5)
			loose("folk8_back",Vector3(-.5,0,-3.7))
			loose("folk6_back",Vector3(1.1,0,-3.7))
			loose("folk4",Vector3(1.5,0,-2.3))
		"barber":
			for k in 3:
				loose("in_chair",Vector3(-1.7+k*1.5,0,-3.1))
			loose("folk9_seat",Vector3(-.2,.5,-3.05))
			loose(keeper,Vector3(.55,0,-3.5))
			table(t,Vector3(-.2,0,-4.7),4.,.45,0.,[0,1],[0.])
			table(t,Vector3(2.6,0,-2.4),3.,.5,-PI*.5,[2],[0.])
			loose("plant1",Vector3(-2.6,0,-.6))
		"locker":
			table(t,Vector3(-.3,0,-2.6),2.4,.6,0.,[0],[0.])
			loose("folk9_back",Vector3(1.4,0,-3.9))
			loose("folk7",Vector3(-1.9,0,-3.4))
			crate("vending","vending_side",Vector3(2.55,0,-1.6),.75,-PI*.5)
		_:
			table(t,Vector3(-.75,0,-2.55),2.4,1.,0.,[0,1,2],[-.32,0.,.32])
			table(t,Vector3(1.75,0,-3.75),2.,.55,0.,[1],[.05])
			loose(keeper,Vector3(1.75,0,-4.3))
			table(t,Vector3(-2.7,0,-2.7),3.4,.5,PI*.5,[2,0],[.0,.14])
			table(t,Vector3(2.7,0,-1.6),2.4,.5,-PI*.5,[0],[.05])
			table(t,Vector3(-1.2,0,-4.7),3.4,.5,0.,[1],[.05])
			loose("folk7_back",Vector3(-1.75,0,-1.8))
			loose("folk2" if keeper!="folk2" else "folk8",Vector3(.75,0,-3.2))
			loose("plant0",Vector3(2.6,0,-.35))
	for k in 3:
		var p := Vector3(-1.7+k*1.5,2.05,-2.75)
		loose("in_lamp",p)
		crate("metal","metal",p+Vector3(0,.28,0),.03,0.,false,Vector2(.03,.7))
		lamp(p+Vector3(0,-.12,.05),info.light,1.05,4.,k==1)
	lamp(Vector3(0,2.2,-1.3),info.light,.85,6.)
	pack()
	# 들어온 문은 펼쳐진 다음에 닫힌다.
	face("in_door",Vector3(WIDE*.5,TALL,0),Vector3.LEFT,Vector3.DOWN,Vector2(WIDE,TALL))
	var before := node.get_child_count()
	pack()
	node.set_meta("door",node.get_child(before))
	bins = kept
	stage = street
	rooms[trade] = node
	node.visible = false
	return node

# 탁자와 그 위에 앞뒤로 늘어놓은 물건
func table(t: String,at: Vector3,wide: float,deep: float,turned: float,which: Array,depths: Array) -> void:
	crate(t+"_desk","in_floor_plank",at,deep,turned,false,Vector2(wide,30*M))
	var b := Basis(Vector3.UP,turned)
	for i in depths.size():
		var x := -wide*.5+.05
		var k := i
		while x<wide*.5-.3:
			var s := Vector2(minf(76*M,wide*.5-x),30*M)
			face("%s_row%d"%[t,which[k%which.size()]],at+b*Vector3(x,30*M*2.,depths[i]),b.x,Vector3.DOWN,s)
			x += 76*M
			k += 1

func near_door() -> Array:
	for d: Array in DOORS:
		var gap: float = (SOUTH-eye.position.z) if d[1]>0 else (eye.position.z-NORTH)
		if absf(eye.position.x-d[0])<1.7 and gap<1.9:
			return d
	return []

const SHUT := .4
const UNFOLD := 1.1

func enter(trade: String) -> void:
	room(trade)
	grain(fine)
	came = eye.position
	facing = turn
	going = trade
	step_at = 0.

func leave() -> void:
	going = ""
	step_at = 0.

# 들어갈 때: 가리고 → 납작한 그림 앞에 서고 → 그림이 안쪽으로 펼쳐진다. 나올 때는 거꾸로.
func travel(delta: float) -> void:
	step_at += delta
	var t := step_at
	if going!="":
		var node: Node3D = rooms[going]
		last.set_shader_parameter("wipe",clampf(t/SHUT,0.,1.) if t<SHUT else clampf(1.-(t-SHUT)/SHUT,0.,1.))
		if t>=SHUT:
			if inside=="":
				inside = going
				swap(node,true)
			open_up(node,clampf((t-SHUT*2.2)/UNFOLD,0.,1.))
		if t>=SHUT*2.2+UNFOLD:
			step_at = -1.
			node.get_meta("door").visible = true
	else:
		var node: Node3D = rooms[inside] if inside!="" else null
		if node:
			node.get_meta("door").visible = false
			open_up(node,1.-clampf(t/(UNFOLD*.7),0.,1.))
		var u := t-UNFOLD*.7
		last.set_shader_parameter("wipe",clampf(u/SHUT,0.,1.) if u<SHUT else clampf(2.-u/SHUT,0.,1.))
		if u>=SHUT and node:
			swap(node,false)
			inside = ""
			eye.position = came
			turn = Vector2(facing.x+PI,0.)
			eye.rotation = Vector3(turn.y,turn.x,0)
		if u>=SHUT*2.:
			step_at = -1.

func swap(node: Node3D,into: bool) -> void:
	node.visible = into
	street.visible = not into
	node.get_meta("door").visible = false
	below.render_target_update_mode = SubViewport.UPDATE_DISABLED if into else SubViewport.UPDATE_ALWAYS
	for mat in threads:
		mat.set_shader_parameter("dry",float(into))

func open_up(node: Node3D,t: float) -> void:
	var e := 1.-pow(1.-t,3.)
	node.scale = Vector3(1,1,lerpf(.02,1.,e))
	eye.fov = 66.
	eye.position = node.position+Vector3(0,1.5,lerpf(2.28,-.45,smoothstep(.1,1.,t)))
	turn = Vector2.ZERO
	eye.rotation = Vector3.ZERO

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
		if not node.is_visible_in_tree():
			continue
		var to := eye.position-node.global_position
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
	if step_at>=0.:
		travel(delta)
	elif not parade:
		var push := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		push += Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		if push.length()>.1:
			var way := Basis(Vector3.UP,turn.x)*Vector3(push.x,0,push.y).normalized()*delta*(4.2 if Input.is_physical_key_pressed(KEY_SHIFT) else 2.1)
			for step: Vector3 in [Vector3(way.x,0,0),Vector3(0,0,way.z)]:
				if open(eye.position+step):
					eye.position += step
			eye.position.y = 1.6+.03*sin(clock*9.)
		eye.rotation = Vector3(turn.y,turn.x,0)
		var d := near_door() if inside=="" else []
		hint.text = "E  %s 들어가기"%trades[d[2]].name if d.size() else ("E  나가기" if inside!="" and eye.position.z>198.6 else "")
	if step_at>=0. or parade:
		hint.text = ""
	refresh()

func open(p: Vector3) -> bool:
	if inside!="":
		var r := p-(rooms[inside] as Node3D).position
		return absf(r.x)<2. and r.z<-.3 and r.z>-1.75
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
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_P:
		grain(not fine)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E and step_at<0.:
		if inside!="":
			if eye.position.z>198.6:
				leave()
		elif near_door().size():
			enter(near_door()[2])
	elif event is InputEventMouseButton and event.pressed and not parade:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# --shots 폴더 [시점이나 가게 이름…]  또는  --film 폴더 a|b(앞뒤 토막). --rough 를 붙이면 굵은 도트 화면
func record(args: PackedStringArray) -> void:
	var film := "--film" in args
	var folder := args[args.find("--film" if film else "--shots")+1]
	if film:
		await story(folder,"b" in args)
	else:
		var wanted := Array(args.slice(args.find("--shots")+2)).filter(func(a: String) -> bool: return not a.begins_with("--"))
		for title: String in (wanted if wanted.size() else VIEWS.keys()):
			if title in trades:
				var node := room(title)
				grain(fine)
				swap(node,true)
				inside = title
				open_up(node,1.)
				eye.position += Vector3(.5,.1,0)
				eye.rotation = Vector3(-.06,.12,0)
				refresh()
			else:
				look(title)
			for i in 7:
				await RenderingServer.frame_post_draw
			save("%s/%s.png"%[folder,title])
			if title in trades:
				swap(rooms[title],false)
				inside = ""
	OS.kill(OS.get_process_id())

func save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)

# 거리를 걷다가 라멘집과 금붕어 가게에 들어가 보는 영상
func story(folder: String,later: bool) -> void:
	var shot := [0]
	var frame := func() -> void:
		await RenderingServer.frame_post_draw
		save("%s/%04d.png"%[folder,shot[0]])
		shot[0] += 1
	var walk := func(points: Array,count: int) -> void:
		for i in count:
			var t := smoothstep(0.,1.,float(i)/(count-1))*(points.size()-1)
			var k := mini(int(t),points.size()-2)
			eye.fov = 66.
			eye.position = (points[k][0] as Vector3).lerp(points[k+1][0],t-k)+Vector3(0,.025*sin(i*.7),0)
			eye.look_at((points[k][1] as Vector3).lerp(points[k+1][1],t-k))
			turn = Vector2(eye.rotation.y,eye.rotation.x)
			await frame.call()
	var ride := func(tail: int) -> void:
		while step_at>=0.:
			await frame.call()
		for i in tail:
			var s := float(i)/tail
			var z: float = (rooms[inside] as Node3D).position.z
			eye.position.z = z-.45-.7*smoothstep(0.,1.,s)
			eye.rotation = Vector3(-.05,.55*sin(s*TAU),0)
			await frame.call()
	if not later:
		await walk.call([[Vector3(-39.5,1.6,.6),Vector3(-28,3.7,.5)],[Vector3(-31,1.6,.9),Vector3(-20,2.8,.6)],[Vector3(-26.6,1.6,.9),Vector3(-26.1,1.9,4.2)],[Vector3(-26.1,1.55,2.3),Vector3(-26.1,1.6,4.2)]],80)
		enter("ramen")
		await ride.call(46)
		leave()
		while step_at>=0. and inside!="":
			await frame.call()
	else:
		await walk.call([[Vector3(-22.,1.6,.8),Vector3(-12,2.6,.2)],[Vector3(-12.,1.6,.5),Vector3(-2,2.5,.5)],[Vector3(-2.5,1.6,.3),Vector3(8,2.5,-.4)]],60)
		enter("toy")
		await ride.call(40)
