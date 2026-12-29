extends Control
## 손으로 찍은 도트를 입힌 3D 상점가 입구(실험). 본편과 이어지지 않고 이 장면만 따로 켠다.
## 그림은 tools/pixel/draw.py 가 찍고, hand/ 에 같은 이름의 PNG 를 두면 그것을 먼저 쓴다.
const ROUGH := Vector2i(640,360)
# 고운 화면은 창 크기 그대로 그린다.
var FINE := Vector2i(1280,720)
const NORTH := -3.4
const SOUTH := 4.2
const HIGH := 7.
const EAST := 46.
const WEST := -29.
# [그림, 서쪽 끝]
const NORTH_ROW := [["n_coin",-28.6],["n_exchange",-20.6],["n_game",-10.],["n_toy",-4.],["n_drug",1.5],["n_barber",6.5],["n_book",11.5],["n_record",16.5],["n_kissa",22.5],["n_fish",27.],["n_game",32.5],["n_book",38.5]]
const SOUTH_ROW := [["rm_front",-28.6],["s_yosai",-23.6],["s_brick",-16.6],["s_kaban",-11.6],["s_sake",-4.6],["s_watch",.4],["s_oden",4.4],["s_candy",8.9],["s_yaki",14.9],["s_sake",20.4],["s_kaban",25.4],["s_watch",32.4],["s_oden",36.4]]
const LANES := [[-16.1,-10.,-1.],[-20.6,-16.6,1.]]
# 벽에 붙는 간판: 그림, 가운데 x, 아랫변 높이, 어느 쪽, 두께, 불빛 색(없으면 빈칸), 세기
const FLAT := [["sign_coin",-23.2,3.62,-1,.16,"6fc8ff",.8],
	["sign_taiyaki",-18.35,2.98,-1,.16,"ffc04a",.8],["sign_tailor",-22.1,3.7,1,.12,"ff8a5a",.4],["sign_flower",-14.1,3.2,1,.14,"a8ff9a",.6],
	["sign_game",-7.,3.2,-1,.18,"ff5fa8",1.3],["sign_toy",-1.25,3.2,-1,.16,"5effd0",.9],["sign_drug",4.,3.2,-1,.16,"8cff9a",.8],["sign_barber",9.,3.2,-1,.14,"cfe6ff",.6],["sign_book",14.,3.2,-1,.14,"7fb0ff",.5],["sign_record",19.5,3.2,-1,.16,"ff66c0",1.],["sign_kissa",24.7,3.2,-1,.14,"ffb45e",.7],["sign_fish",29.75,3.2,-1,.16,"60b0ff",1.],
	["sign_bag",-8.1,3.2,1,.14,"ffe8c0",.5],["sign_sake",-2.1,3.2,1,.16,"ff9a5e",.8],["sign_watch",2.4,3.2,1,.12,"ffd060",.5],["sign_oden",6.6,3.2,1,.14,"ffb45e",.7],["sign_candy",11.9,3.2,1,.14,"ffc040",.8],["sign_yaki",17.65,3.2,1,.16,"ff7a48",.9],["sign_sake",22.9,3.2,1,.16,"ff9a5e",.8]]
# 길로 내민 세로 간판: 그림, x, 아랫변, 어느 쪽, 불빛
const BLADE := [["sign_v_flower",-11.9,3.7,1,"ff66b0"],["sign_v_bag",-10.9,3.3,1,"ff5a48"],["sign_v_game",-9.8,3.3,-1,"58b8ff"],["sign_v_toy",-3.9,3.6,-1,"5effd0"],["sign_v_sake",-4.7,3.6,1,"ffc04a"],["sign_v_drug",1.3,3.7,-1,"a8ffb0"],["sign_v_oden",4.2,3.6,1,"ff6a48"],["sign_v_pawn",9.2,3.9,1,"ffc04a"],["sign_v_book",11.3,3.6,-1,"60a0ff"],["sign_v_record",16.7,3.3,-1,"c070ff"],["sign_v_yaki",15.1,3.3,1,"ffb040"],["sign_v_watch",.2,3.9,1,"ffffff"],["sign_v_kissa",22.3,3.5,-1,"ff66b0"],["sign_v_fish",27.2,3.7,-1,"58b8ff"],["sign_v_sake",20.2,3.6,1,"ffc04a"],["sign_v_bag",25.2,3.3,1,"ff5a48"]]
# 줄무늬 차양: 가운데 x, 너비, 어느 쪽, 색
const AWNINGS := [[-18.35,4.,-1,3],[-14.1,4.6,1,2],[-8.1,6.6,1,0],[-1.25,5.,-1,5],[4.,4.6,-1,2],[9.,4.6,-1,1],[14.,4.6,-1,1],[24.75,4.2,-1,0],[2.4,3.6,1,3],[11.9,5.6,1,4],[17.65,5.,1,0],[29.75,5.,-1,1]]
# 들어갈 수 있는 문: 가운데 x, 어느 쪽, 가게
const DOORS := [[-26.1,1,"ramen"],[-22.1,1,"tailor"],[-14.1,1,"flower"],[-8.1,1,"bag"],[-2.1,1,"sake"],[2.4,1,"clock"],[6.65,1,"oden"],[11.9,1,"candy"],[17.65,1,"yaki"],[22.9,1,"sake"],
	[-23.16,-1,"locker"],[-18.35,-1,"taiyaki"],[-7.,-1,"game"],[-1.25,-1,"toy"],[4.,-1,"drug"],[9.,-1,"barber"],[14.,-1,"book"],[19.5,-1,"record"],[24.75,-1,"kissa"],[29.75,-1,"fish"],[35.5,-1,"game"],[41.,-1,"book"],[28.9,1,"bag"],[34.4,1,"clock"],[38.6,1,"oden"]]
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
var solid: Array[Rect2] = []
var turn := Vector2(0,.12)
var lit: Array[OmniLight3D] = []
var parade := false
var street: Node3D
var stage: Node3D
var last: ShaderMaterial
var fine := true
var trades := {}
var shops: Array[Node3D] = []
var extra: Array[ShaderMaterial] = []
var sizes := {}
var holes := {}
var people := {}
var cast: Array[MeshInstance3D] = []
var walkers: Array[MeshInstance3D] = []
var lamp_layers := 0

# 자기 땅을 가진 가게들. shops/ 의 파일에 const LOT := [서쪽 끝, 동쪽 끝, 어느 쪽] 이 있으면 저절로 여기 들어오고,
# 그 땅에 있던 옛 앞면·간판·차양·화분·문은 놓지 않는다.
var lots: Array[GDScript] = []

func shop_of(title: String) -> Node3D:
	var found: Node3D = null
	for shop in shops:      # 같은 업종이 둘이면 자기 파일로 지은 쪽
		if shop.trade==title and (shop.own or not found):
			found = shop
	return found

func claim() -> void:
	for file: String in DirAccess.get_files_at("res://pixel/shops"):
		if file.ends_with(".gd"):
			var kind: GDScript = load("res://pixel/shops/"+file)
			if "LOT" in kind.get_script_constant_map():
				lots.append(kind)

# 골목 쪽 옆벽을 스스로 세우는 가게(const FLANK := 그 벽의 x)
func flanks() -> Array: return lots.map(func(kind: GDScript) -> float: return kind.get_script_constant_map().get("FLANK",INF))

func taken(x: float,way: float) -> bool:
	for kind in lots:
		var l: Array = kind.get_script_constant_map().LOT
		if x>l[0] and x<l[1] and signf(way)==signf(l[2]):
			return true
	return false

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
	eye.cull_mask = 0b11111
	eye.near = .06
	eye.far = 260.
	world.add_child(eye)
	under = Camera3D.new()
	under.cull_mask = 0b1001
	under.near = .06
	under.far = 260.
	below.add_child(under)
	street = Node3D.new()
	world.add_child(street)
	stage = street
	trades = note("trades")
	sizes = note("sizes")
	holes = note("holes")
	people = note("people")
	claim()
	air()
	ground()
	rows()
	roof()
	west_end()
	goods()
	festive()
	if "--rain" in OS.get_cmdline_user_args():
		rain()
	pack()
	open_shops()
	crowd()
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
	for mat: ShaderMaterial in skins.values()+threads+extra+[last]:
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

func note(title: String) -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://pixel/art/%s.json"%title))

func picture(title: String) -> Image:
	if brought.has(title):      # 뒤에서 미리 읽어 둔 사람 그림
		var im: Image = brought[title]
		brought.erase(title)
		return im
	return raw(title)

func raw(title: String) -> Image:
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
	if not im.has_mipmaps():
		im.generate_mipmaps()
	mat.set_shader_parameter("art",ImageTexture.create_from_image(im))
	var g := picture(title+".glow")
	if g:
		g.generate_mipmaps()
		mat.set_shader_parameter("glow",ImageTexture.create_from_image(g))
	mat.set_shader_parameter("fine",float(fine))
	var ppm: float = sizes.get(title,96.)
	mat.set_shader_parameter("ppm",ppm)
	mat.set_meta("size",Vector2(im.get_size())/ppm)
	skins[title] = mat
	return mat

func extent(title: String) -> Vector2:
	return skin(title).get_meta("size")

# 그림 한 장을 붙인 네모. at 은 왼쪽 위, right·down 은 단위 방향, size 는 m. shift 만큼 그림을 밀어 쓴다.
# cuts 는 가로세로로 나눌 칸, fit 이면 그림을 네모에 맞춰 늘인다.
func face(title: String,at: Vector3,right: Vector3,down: Vector3,size_in: Vector2,shift := Vector2.ZERO,into: SurfaceTool = null,cuts := Vector2i.ONE,fit := false) -> void:
	var tool := into
	if not tool:
		if title not in bins:
			bins[title] = SurfaceTool.new()
			bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
		tool = bins[title]
	var whole := size_in if fit else extent(title)
	var n := right.cross(-down).normalized()
	var tangent := Plane(right,1. if n.cross(right).dot(down)>0. else -1.)
	for i in cuts.x:
		for j in cuts.y:
			for q: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
				var k := (q+Vector2(i,j))/Vector2(cuts)
				tool.set_normal(n)
				tool.set_tangent(tangent)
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

# 두 면이 같은 자리에 겹치면 어느 쪽이 앞인지 몰라 번쩍거린다. 세모마다 차례를 정해 둔다: 작은 것이 큰 것보다 앞이고, 크기가 같으면 이름과 순번으로 가른다.
# 차례는 UV2.x 에 담기고, dot.gdshader 가 그만큼(10 m 앞에서 1~2 mm) 눈 쪽으로 당긴다.
func settled(title: String,mesh: ArrayMesh) -> ArrayMesh:
	if skin(title).shader.resource_path.get_file()!="dot.gdshader" or mesh.get_surface_count()!=1:
		return mesh
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if v.is_empty() or a[Mesh.ARRAY_INDEX] or a[Mesh.ARRAY_TEX_UV2]:
		return mesh
	var turns := PackedVector2Array()
	turns.resize(v.size())
	var own := title.hash()%97
	for i in range(0,v.size(),3):
		var size_in := (v[i+1]-v[i]).cross(v[i+2]-v[i]).length()
		var turn_ := Vector2(clampf(ceilf(-log(maxf(size_in,.0001))/log(4.))+2.,0.,6.)-2.5+float((own+i/6)%6)/7.,0.)
		turns[i] = turn_
		turns[i+1] = turn_
		turns[i+2] = turn_
	a[Mesh.ARRAY_TEX_UV2] = turns
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return out

func pack() -> void:
	# 모아 둔 네모를 그림마다 한 덩어리로 묶어 지금 무대에 세운다.
	for title: String in bins:
		var node := MeshInstance3D.new()
		node.name = title.replace(".","_")
		node.mesh = settled(title,bins[title].commit())
		node.material_override = skin(title)
		node.layers = 2 if title=="floor" else 1
		stage.add_child(node)
	bins = {}

func lamp(at: Vector3,tint: String,energy: float,reach: float,shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(tint).lerp(Color("ffe2c4"),.35)
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.1
	l.light_volumetric_fog_energy = 3.
	l.shadow_enabled = shadow
	l.shadow_bias = .06
	l.light_cull_mask = lamp_layers if lamp_layers else 7
	stage.add_child(l)
	lit.append(l)
	return l

# 비가 갠 저녁. 해는 상점가 서쪽 입구 너머로 낮게 걸려 길 안쪽까지 길게 비춘다.
const SUNWARD := Vector3(-1.,.235,-.40)
func air() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ShaderMaterial.new()
	env.sky.sky_material.shader = load("res://pixel/sky.gdshader")
	env.sky.sky_material.set_shader_parameter("sun",SUNWARD)
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = .42
	# 길 안쪽에 끼는 옅은 안개. 볕과 등불이 닿은 자리만 금빛으로 떠오른다.
	env.volumetric_fog_enabled = "--no-fog" not in OS.get_cmdline_user_args()
	env.volumetric_fog_density = .012
	env.volumetric_fog_albedo = Color("e6d6cc")
	env.volumetric_fog_emission = Color("15131a")
	env.volumetric_fog_length = 48.
	env.volumetric_fog_ambient_inject = 0.
	env.volumetric_fog_sky_affect = .25
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.glow_bloom = .02
	env.glow_hdr_threshold = .8
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:
		env.set_glow_level(i,[0.,.5,.8,.7,.35,0.,0.][i])
	var node := WorldEnvironment.new()
	node.environment = env
	stage.add_child(node)
	var sun := DirectionalLight3D.new()
	sun.look_at_from_position(SUNWARD,Vector3.ZERO)
	sun.light_color = Color("ffb884")
	sun.light_energy = 2.0
	sun.light_volumetric_fog_energy = 1.1
	sun.light_cull_mask = 7
	sun.shadow_enabled = true
	sun.shadow_bias = .04
	sun.directional_shadow_max_distance = 60.
	stage.add_child(sun)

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
			if taken(item[1]+extent(item[0]).x*.5,row[2]):
				continue
			front(item[0],item[1],HIGH,row[1],row[2])
	# 골목: 양옆 벽과 끝 집
	for lane: Array in LANES:
		var z: float = NORTH if lane[2]<0 else SOUTH
		var far: float = z+lane[2]*8.
		var wide: float = lane[1]-lane[0]
		var a := minf(z,far)
		if not lane[0] in flanks():
			face("lane",Vector3(lane[0],HIGH,a),Vector3.BACK,Vector3.DOWN,Vector2(8,HIGH),Vector2(0,-1.))
		if not lane[1] in flanks():
			face("lane",Vector3(lane[1],HIGH,a+8.),Vector3.FORWARD,Vector3.DOWN,Vector2(8,HIGH),Vector2(0,-1.))
		front("lane",lane[0],6.,far,lane[2],Vector2(wide,6.))
		lamp(Vector3((lane[0]+lane[1])*.5,3.4,z+lane[2]*5.),"ffb060",1.6,7.)
	for item: Array in FLAT:
		if taken(item[1],item[3]):
			continue
		var s := extent(item[0])
		var z: float = (NORTH+item[4]*.5) if item[3]<0 else (SOUTH-item[4]*.5)
		crate(item[0],"metal",Vector3(item[1],item[2],z),item[4],0. if item[3]<0 else PI)
		if item[5]!="":
			lamp(Vector3(item[1],item[2]+s.y*.3,z-item[3]*.75),item[5],item[6]*.45,5.)
	for item: Array in BLADE:
		if taken(item[1],item[3]):
			continue
		var s := extent(item[0])
		var z: float = (NORTH+.25+s.x*.5) if item[3]<0 else (SOUTH-.25-s.x*.5)
		crate(item[0],"metal",Vector3(item[1],item[2],z),.2,PI*.5,true)
		face("metal",Vector3(item[1]-.03,item[2]+s.y-.2,z-s.x*.5-.3),Vector3.BACK,Vector3.DOWN,Vector2(s.x+.6,.06))
		for out: float in [-.7,.7]:
			lamp(Vector3(item[1]+out,item[2]+s.y*.4,z),item[4],.3,4.5)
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
	for x: float in [-28.4,-20.3,-16.7,-11.5,-4.5,.3,8.8,14.8,20.3,25.3,32.3]:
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
	var corner := taken(-24.6,-1)      # 북쪽 모퉁이에 스스로 선 가게가 있으면 옛 집은 세우지 않는다
	if not corner:
		face("n_coin_side",Vector3(-28.6,10.5,NORTH-8.),Vector3.BACK,Vector3.DOWN,Vector2(8,10.5),Vector2(0,-3.5))
		face("rooftile",Vector3(-28.9,10.7,NORTH+.3),Vector3.RIGHT,Vector3(0,.5,-1).normalized(),Vector2(9,5))
		face("metal",Vector3(-28.9,10.72,NORTH-8.3),Vector3.BACK,Vector3.DOWN,Vector2(8.6,.3))
		front("wall",-28.6,10.5,NORTH-.02,-1.,Vector2(8,3.5))
	front("wall",-20.6,9.,NORTH-.02,-1.,Vector2(4.5,2.))
	front("wall",-10.,9.,NORTH-.02,-1.,Vector2(56,2.))
	# 남쪽 모퉁이의 콘크리트 집
	front("s_concrete",-36.6,HIGH,SOUTH+.6,1.)
	face("s_concrete_side",Vector3(-36.6,HIGH,SOUTH+.6),Vector3.BACK,Vector3.DOWN,Vector2(8,HIGH))
	# 모퉁이 여관 네온과 벽에 붙은 것들
	crate("sign_v_hotel","metal",Vector3(-37.1,2.1,SOUTH+.75),.2,PI*.5,true)
	for out: float in [-.8,.7]:
		lamp(Vector3(-37.1+out,4.6,SOUTH+.9),"4effc8",1.1,6.)
	if not corner:
		crate("sign_v_game","metal",Vector3(-29.1,5.9,NORTH-1.1),.2,PI*.5,true)
		lamp(Vector3(-30.,7.4,NORTH-1.1),"58b8ff",1.,6.)
	crate("aircon","metal",Vector3(-36.8,.12,SOUTH+2.6),.36,-PI*.5)
	loose("plant2",Vector3(-37.,0,SOUTH+1.5))
	loose("bike_r",Vector3(-37.2,0,SOUTH+4.),false).rotation.y = -PI*.5
	face("metal",Vector3(-36.8,7.2,SOUTH+.5),Vector3.RIGHT,Vector3.DOWN,Vector2(6.8,.3))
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
	if not taken(-24.6,-1):
		crate("vending","vending_side",Vector3(-27.45,0,NORTH-.02),.75)
		crate("vending_red","vending_red_side",Vector3(-26.3,0,NORTH-.02),.75)
		lamp(Vector3(-26.9,1.3,NORTH+1.1),"bfe4ff",.9,5.,true)
		flag("flag_pink",Vector3(-28.9,0,NORTH+.35),.35)
	if not taken(-19.9,-1):
		flag("flag_red",Vector3(-19.9,0,NORTH+.6),.2)
	# 라멘집 앞: 천, 등, 접이 간판
	lamp(Vector3(-26.6,1.3,SOUTH-1.9),"ffbe80",.36,4.5,true)
	crate("board","board",Vector3(-28.15,0,SOUTH-1.15),.18,PI*.8,true)
	for k: Array in [[-23.1,0,"crate",.0],[-22.55,0,"crate",.1]]:
		if taken(k[0],1):
			continue
		crate(k[2],k[2],Vector3(k[0],k[1],SOUTH-.3),.36,PI+k[3])
	for k: Array in [["plant0",-21.6,SOUTH-.35],["plant1",-20.95,SOUTH-.4],["plant2",-16.1,SOUTH-.4],["plant0",-20.2,NORTH+.35],["plant1",-17.2,NORTH+.35],["plant2",-16.6,NORTH+.4],["plant0",-9.4,NORTH+.4],["plant2",-1.,SOUTH-.4],["plant1",6.,NORTH+.4],["plant0",7.,SOUTH-.4],["plant1",-31.4,SOUTH+.3],["plant2",-30.7,SOUTH+.3],["plant0",22.8,NORTH+.4]]:
		if not taken(k[1],k[2]):
			loose(k[0],Vector3(k[1],0,k[2]))
	loose("umbrellas",Vector3(-24.35,0,SOUTH-.32))
	loose("bags",Vector3(-10.6,0,NORTH-.5))
	loose("bags",Vector3(-19.6,0,SOUTH+.6))
	# 자전거: 골목 어귀에 나란히
	for i in 4:
		var b := loose(["bike_r","bike_b","bike_s","bike_b"][i],Vector3(-15.2+i*.75,0,NORTH-.9-.1*(i%2)),false)
		b.rotation.y = PI*.5-.28
	for k: Array in [[-7.,4.6,-1],[-14.6,3.3,1],[3.1,2.,1],[15.,4.6,-1],[-22.1,5.95,1]]:
		if taken(k[0],k[2]):
			continue
		crate("aircon","metal",Vector3(k[0],k[1]+(0. if k[1]<4. else .2),(NORTH+.2) if k[2]<0 else (SOUTH-.2)),.36,0. if k[2]<0 else PI)
	# 표지, 십자, 이발소 등
	loose("walksign",Vector3(-16.3,2.7,NORTH+.55))
	if not taken(1.9,-1):
		crate("cross","cross",Vector3(1.9,2.9,NORTH+.55),.12,PI*.5,true)
		lamp(Vector3(1.4,3.3,NORTH+.8),"7dff8a",.9,4.5)
	if not taken(6.9,-1):
		var pole := loose("pole0",Vector3(6.9,1.3,NORTH+.3))
		frames[pole] = [["pole0","pole1","pole2","pole3"],6.]
	for k: Array in [[-3.9,1],[-2.7,1],[-1.5,1],[-.3,1],[5.,1],[6.1,1],[7.2,1],[8.3,1],[21.2,1],[22.4,1],[23.6,1]]:
		if taken(k[0],k[1]):
			continue
		loose("lantern" if k[0]<4.9 or k[0]>20. else "lantern_w",Vector3(k[0],2.35,SOUTH-.5))
	# 열린 가게마다 문 앞으로 쏟아지는 불빛
	for d: Array in DOORS:
		if d[2]!="ramen" and not taken(d[0],d[1]):
			lamp(Vector3(d[0],1.7,(SOUTH-1.1) if d[1]>0 else (NORTH+1.1)),trades[d[2]].light,1.25,5.6)
	if not taken(-22.55,1):
		var cat := loose("cat0",Vector3(-22.55,.375,SOUTH-.34))
		frames[cat] = [["cat0","cat1","cat2","cat3","cat4","cat5","cat6","cat7"],5.]
	for title: String in ["pole1","pole2","pole3","cat1","cat2","cat3","cat4","cat5","cat6","cat7"]:
		skin(title)

# 차양, 길을 가로지르는 꼬마 등, 손님
func festive() -> void:
	for a: Array in AWNINGS:
		if taken(a[0],a[2]):
			continue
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
	for x: float in [-21.4,-8.4,3.,14.4,26.]:
		var a := Vector3(x,5.9,NORTH+.2)
		var b := Vector3(x+1.5,5.9,SOUTH-.2)
		wire(tool,a,b,.85)
		for i in range(1,12):
			var t := i/12.
			var p := a.lerp(b,t)
			p.y -= .85*4.*t*(1.-t)+.17
			loose("bulb_o",p)
		n += 1
		lamp(Vector3(x+.75,4.7,.4),"ffbe70",.42,5.5)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = thin(0,Color("0b0a14"))
	node.custom_aabb = AABB(Vector3(-70,0,-20),Vector3(120,20,40))
	stage.add_child(node)

# 거리에 문을 낸 가게들. 앞면 그림에서 비워 둔 자리를 읽어 그 뒤에 방을 세운다.
func open_shops() -> void:
	for d: Array in DOORS:
		if taken(d[0],d[1]):
			continue
		for item: Array in (NORTH_ROW if d[1]<0 else SOUTH_ROW):
			var w := extent(item[0]).x
			if d[0]<item[1] or d[0]>item[1]+w or item[0] not in holes:
				continue
			var file := "res://pixel/shops/%s.gd"%String(d[2]).capitalize()
			var kind: GDScript = load(file if ResourceLoader.exists(file) else "res://pixel/Shop.gd")
			if "LOT" in kind.get_script_constant_map():      # 자기 땅에만 서는 가게. 같은 업종의 다른 자리는 공통 방을 쓴다.
				kind = load("res://pixel/Shop.gd")
			var own := "DOOR" in kind.get_script_constant_map()
			var h: Array = kind.get_script_constant_map().DOOR if own else holes[item[0]]
			var x: float = item[1]+(h[0]+h[2]*.5 if d[1]<0 else w-h[0]-h[2]*.5)
			var shop := Node3D.new()
			shop.set_script(kind)
			shop.own = own
			shop.setup(self,d[2],x,NORTH if d[1]<0 else SOUTH,float(d[1]),Vector2(h[2],h[3]),h[4] if own else 5.)
			shops.append(shop)
			break
	# 라멘집 2층이지만 옆 골목 계단으로만 올라가는 음악다방
	var uta := Node3D.new()
	uta.set_script(load("res://pixel/shops/Uta.gd"))
	uta.open_up(self,Vector3(-26.85,0,SOUTH))
	shops.append(uta)
	for kind in lots:
		var l: Array = kind.get_script_constant_map().LOT
		var shop := Node3D.new()
		shop.set_script(kind)
		shops.append(shop)
		shop.open_up(self,Vector3((l[0]+l[1])*.5,0,NORTH if l[2]<0 else SOUTH))

# 동작 한 벌을 하는 사람. heading 은 몸이 보는 쪽(라디안, 0이면 +z)
func actor(clip: String,at: Vector3,heading: float,start := 0.) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.position = at
	node.set_meta("heading",heading)
	node.set_meta("start",start)
	stage.add_child(node)
	cast.append(node)
	play(node,clip)
	return node

# since 를 주면 그 시각부터 처음 장면으로 센다.
func play(node: MeshInstance3D,clip: String,since := -1.) -> void:
	node.set_meta("since",since)
	if node.get_meta("clip","")==clip:
		return
	node.set_meta("clip",clip)

# 사람 그림은 가까운 가게의 것만 읽는다(pose 가 부른다). 모두 읽으면 8GB 가 넘는다.
# 걸어 다닐 때는 스물두 걸음 앞에서부터 뒤쪽 실로 읽어 두어 화면이 멈칫하지 않는다. 찍을 때는 그 자리에서 읽는다.
var filming := OS.get_cmdline_user_args().has("--film") or OS.get_cmdline_user_args().has("--shots")
var brought := {}
var fetching := {}      # 동작 이름과 읽는 일의 번호
var parcel := {}        # 뒤쪽 실이 두고 간 그림
var lock := Mutex.new()

func bring(clip: String) -> void:
	var art := raw("p_"+clip)
	art.generate_mipmaps()
	var lean := raw("p_"+clip+".norm")
	if lean:
		lean.convert(Image.FORMAT_RG8)
	lock.lock()
	parcel[clip] = [art,lean]
	lock.unlock()

func _exit_tree() -> void:
	for id: int in fetching.values():
		WorkerThreadPool.wait_for_task_completion(id)

# 읽어 두었으면 참. 아니면 읽기를 맡기고 거짓
func ready_(clip: String) -> bool:
	if filming or skins.has("p_"+clip):
		return true
	if not fetching.has(clip):
		if fetching.size()<2:      # 한꺼번에 많이 읽으면 램이 튄다
			fetching[clip] = WorkerThreadPool.add_task(bring.bind(clip))
		return false
	if not WorkerThreadPool.is_task_completed(fetching[clip]):
		return false
	WorkerThreadPool.wait_for_task_completion(fetching[clip])
	fetching.erase(clip)
	brought["p_"+clip] = parcel[clip][0]
	if parcel[clip][1]:
		brought["p_"+clip+".norm"] = parcel[clip][1]
	parcel.erase(clip)
	return true

func dress(node: MeshInstance3D,clip: String) -> void:
	node.set_meta("worn",clip)
	var mat := skin("p_"+clip)
	if not mat.has_meta("people"):
		var c: Array = people.clips[clip]
		mat.set_meta("people",true)
		mat.set_shader_parameter("sheet",Vector2(c[0],c[1]))
		# c 의 넷째부터는 빈 테두리를 잘라 낸 칸: 왼쪽, 위, 너비, 높이(점)
		mat.set_shader_parameter("dots",Vector2(c[5],c[6]))
		var quad := QuadMesh.new()
		quad.size = Vector2(c[5],c[6])/float(people.ppm)
		quad.center_offset = Vector3(c[3]+c[5]*.5-people.cell[0]*.5,people.cell[1]-people.foot-c[4]-c[6]*.5,0)/float(people.ppm)
		mat.set_meta("quad",quad)
		var lean := picture("p_"+clip+".norm")      # 셋째 값은 셰이더가 되살린다. 사람 그림이 램을 가장 많이 먹는다
		if lean:
			if lean.get_format()!=Image.FORMAT_RG8:
				lean.convert(Image.FORMAT_RG8)
			mat.set_shader_parameter("bump",ImageTexture.create_from_image(lean))
		mat.set_shader_parameter("bumpy",1.)
	node.material_override = mat
	node.mesh = mat.get_meta("quad")

# 찍을 때는 화면에 나올 수 없는 다른 가게 사람의 그림을 들고 있지 않는다. 다시 보이면 그 자리에서 읽는다. 두 벌을 함께 찍으면 램이 모자라서다.
func unseen(node: MeshInstance3D) -> bool:
	if host and host.is_ancestor_of(node):
		return false
	return not node.is_visible_in_tree() or eye.to_local(node.global_position).z>(2. if node.material_override else 1.2)

# 보는 자리에 맞춰 여러 방향으로 그려 둔 그림 가운데 하나를 고르고, 동작을 한 칸씩 넘긴다.
func pose(node: MeshInstance3D,now: float) -> void:
	var inside := node.get_parent()!=street
	var off := inside and filming and unseen(node)
	if inside and node.material_override and (off or node.global_position.distance_to(eye.position)>(15. if filming else 27.)):
		# 멀어진 가게 안 사람은 그림을 내려놓는다. 다가가면 다시 불러온다
		node.material_override = null
		node.mesh = null
		skins.erase("p_"+node.get_meta("worn"))
		node.set_meta("worn","")
	if node.get_meta("worn","")!=node.get_meta("clip"):
		if off or inside and node.global_position.distance_to(eye.position)>(10.5 if filming else 22.):
			return
		if ready_(node.get_meta("clip")):
			dress(node,node.get_meta("clip"))
		elif node.get_meta("worn","")=="":
			return
	var c: Array = people.clips[node.get_meta("worn")]
	# 거울 속에 비친 사람은 거울 뒤의 눈(from)에 맞춘다.
	var to: Vector3 = node.get_meta("from",eye.position)-node.global_position
	var yaw := atan2(to.x,to.z)
	node.global_rotation = Vector3(0,yaw,0)
	var facing: float = node.get_meta("heading")+(node.get_parent() as Node3D).global_rotation.y
	var row := posmod(roundi((facing-yaw)/TAU*c[1]),int(c[1]))
	var since: float = node.get_meta("since")
	var t: float = since*c[2] if since>=0. else now*c[2]+node.get_meta("start")*c[0]
	node.set_instance_shader_parameter("cell_at",Vector2(posmod(int(t),int(c[0])),row))

# 길을 오가는 사람과 가게 앞에 선 사람
func crowd() -> void:
	for k: Array in [["suit_walk",-30.,1.5,1.,1.25],["aunt_walk",-20.,-.9,-1.,1.05],["student_walk",-14.,.3,1.,1.1],["coat_walk",-33.,-1.3,1.,1.2],["worker_walk",-24.5,.9,-1.,1.25],["girl_walk",-6.,1.7,-1.,1.3],["grandpa_walk",-17.,2.2,1.,.7],["suit_walk",4.,-1.2,-1.,1.25],["aunt_walk",10.,1.2,1.,1.05],["coat_walk",20.,.2,-1.,1.2]]:
		var node := actor(k[0],Vector3(k[1],0,k[2]),PI*.5*k[3],absf(k[1])*.13)
		node.set_meta("home",k[1])
		node.set_meta("lane",k[2])
		node.set_meta("pace",k[3]*k[4])
		walkers.append(node)
	for k: Array in [["student_read",-19.4,NORTH+1.2,PI],["coat_browse",-13.4,SOUTH-1.2,0.],["girl_browse",-1.9,NORTH+1.2,PI],["aunt_browse",12.9,NORTH+1.2,PI],["grandpa_read",16.4,SOUTH-1.3,0.],["worker_idle",-10.6,NORTH+1.1,-1.],["suit_idle",-26.6,NORTH+1.9,PI]]:
		if taken(k[1],k[2]):
			continue
		actor(k[0],Vector3(k[1],0,k[2]),k[3],absf(k[1])*.17)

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
	var now := clock
	for node in boards:
		if not node.is_visible_in_tree():
			continue
		var to := eye.position-node.global_position
		node.global_rotation = Vector3(0,atan2(to.x,to.z),0)
	for node in cast:
		if node.is_visible_in_tree() or node.material_override:      # 방이 감춰진 사람도 들고 있던 그림은 내려놓게
			pose(node,now)
	for node in cloths:
		node.rotation.y = node.get_meta("turn")+.16*roundf(2.*sin(floorf(now*6.)/6.*2.3+node.position.x))/2.
	for node: MeshInstance3D in frames:
		var f: Array = frames[node]
		node.material_override = skin(f[0][int(now*f[1])%f[0].size()])

var clock := 0.
var stoop := 0.       # 지금 고개를 숙인 만큼(m)
var stop := false
func _process(delta: float) -> void:
	if stop:
		return
	clock += delta
	for node in walkers:
		node.position.x = fposmod(node.get_meta("home")+45.+clock*node.get_meta("pace"),84.)-45.
		# 나와 부딪칠 것 같으면 옆으로 비켜 지나간다.
		var away := node.position-eye.position
		var close := exp(-away.x*away.x*.35)*exp(-pow(node.get_meta("lane")-eye.position.z,2.)*1.2)
		node.position.z = lerpf(node.position.z,node.get_meta("lane")+(.95 if node.get_meta("lane")>=eye.position.z else -.95)*close,minf(1.,delta*5.))
	if not parade:
		var push := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		push += Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		if push.length()>.1:
			var way := Basis(Vector3.UP,turn.x)*Vector3(push.x,0,push.y).normalized()*delta*(3.6 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.7)
			for step: Vector3 in [Vector3(way.x,0,0),Vector3(0,0,way.z)]:
				if open(eye.position+step):
					eye.position += step
				elif step.z!=0. and absf(way.z)>absf(way.x):
					# 문설주나 탁자 귀에 걸리면 트인 쪽으로 스르르 비켜 간다.
					for side: float in [.25,-.25,.5,-.5]:
						if open(eye.position+step+Vector3(side,0,0)) and open(eye.position+Vector3(signf(side)*delta,0,0)):
							eye.position.x += signf(side)*delta
							break
			stoop = 0.
			eye.position.y = 1.6+footing(eye.position)+.025*sin(clock*9.)
		var low := bowed(eye.position)
		eye.position.y += stoop-.12*low
		stoop = .12*low
		eye.rotation = Vector3(turn.y-.10*low,turn.x,0)
	for shop in shops:
		shop.tick(delta,eye.position)
	rest()
	refresh()

# 가게 안에 들어와 있으면, 벽 너머라 보일 수 없는 다른 가게의 방은 그리지 않는다(같은 줄의 모든 가게와, 건너편에서 아홉 걸음 넘게 비낀 가게).
var host: Node3D = null      # 지금 들어와 있는 가게
func rest() -> void:
	host = null
	for shop in shops:
		var r: Vector3 = shop.to_local(eye.position)
		if r.z<-1.2 and shop.covers(r):
			host = shop
	for shop in shops:
		var off: bool = host!=null and shop!=host and (shop.basis.z.dot(host.basis.z)>0. or absf(shop.position.x-host.position.x)>9.)
		if not off and not shop.get_meta("rests",false):
			continue
		shop.set_meta("rests",off)
		var rooms: Array = shop.floors.slice(1) if "floors" in shop else [shop.room] if "room" in shop else []
		for node: Node3D in rooms:
			node.visible = not off

# 발 디딘 자리의 높이. 위층이 있는 가게에서만 0이 아니다.
func footing(p: Vector3) -> float:
	for shop in shops:
		var r: Vector3 = shop.to_local(p)
		if shop.covers(r):
			return shop.stand(r)
	return 0.

# 문에 건 천 앞에서 고개를 숙이는 정도
func bowed(p: Vector3) -> float:
	var most := 0.
	for shop in shops:
		if shop.near:
			most = maxf(most,shop.nod(shop.to_local(p)))
	return most

func open(p: Vector3) -> bool:
	for shop in shops:
		var r: Vector3 = shop.to_local(p)
		if shop.covers(r):
			return shop.allows(r)
	var q := Vector2(p.x,p.z)
	for r in solid:
		if r.has_point(q):
			return false
	if p.x<-29.5:
		return p.x>-46. and p.z>-8. and p.z<SOUTH+.2
	if p.x>EAST-2.2:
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
	elif event is InputEventMouseButton and event.pressed and not parade:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# --shots 폴더 시점…  또는  --film 폴더 이름 처음 끝. --rough 를 붙이면 굵은 도트 화면.
# 시점은 VIEWS 의 이름이거나 "이름:x,y,z:보는x,y,z:각:문(0~1):펼침(0~1):시각"
func record(args: PackedStringArray) -> void:
	var film := "--film" in args
	var k := args.find("--film" if film else "--shots")
	var folder := args[k+1]
	if film:
		var tape: GDScript = load("res://pixel/Film.gd")
		await tape.new().play(self,folder,args[k+2],int(args[k+3]),int(args[k+4]),int(args[k+5]) if args.size()>k+5 else 1)
	else:
		for title: String in args.slice(k+2):
			if title.begins_with("--"):
				continue
			if ":" in title:
				var p := title.split(":")
				var v := func(t: String) -> Vector3: var f := t.split_floats(","); return Vector3(f[0],f[1],f[2])
				eye.position = v.call(p[1])
				eye.fov = float(p[3])
				eye.look_at(v.call(p[2]))
				for shop in shops:
					if shop.to_local(eye.position).length()<9. and shop.trade==("ramen" if p.size()<8 else p[7]):
						shop.gap = float(p[4])
						shop.spread = float(p[5])
						shop.hold = 0. if shop.gap<.01 else 1.
				clock = float(p[6])
				for shop in shops:
					shop.tick(0.,eye.position)
				rest()
				refresh()
				title = p[0]
			else:
				look(title)
				for shop in shops:
					shop.tick(0.,eye.position)
				rest()
				refresh()
			stop = true
			for i in 6:
				await RenderingServer.frame_post_draw
			stop = false
			save("%s/%s.png"%[folder,title])
	OS.kill(OS.get_process_id())

func save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
