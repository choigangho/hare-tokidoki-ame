extends Control
## 손으로 찍은 도트를 입힌 3D 상점가 입구(실험). 본편과 이어지지 않고 이 장면만 따로 켠다.
## 그림은 tools/pixel/draw.py 가 찍고, hand/ 에 같은 이름의 PNG 를 두면 그것을 먼저 쓴다.
const ROUGH := Vector2i(640,360)
# 고운 화면은 창 크기 그대로 그린다.
var FINE := Vector2i(1280,720)
const NORTH := -3.4
const SOUTH := 4.2
const HIGH := 7.
const EAST := 57.
const WEST := -29.
# 본편 상점가와 같은 자리에 골목과 마당을 내느라 동쪽으로 옮긴 집(m). 가게 파일의 LOT·WALK·FILM 은 옮기기 전 자리로 적혀 있고, 여기서 한꺼번에 더한다.
const MOVED := {"Goldfish":3.,"Studio":3.,"Butcher":10.,"Curio":19.8,"Camera":-5.2,"Press":15.8}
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
var lanes: RefCounted      # 골목, 육교, 마당, 철길 쪽 길(Lanes.gd)
var village: RefCounted    # 상점가를 둘러싼 마을의 뼈대(Village.gd). 자료가 없거나 --no-village 면 빈칸

func shop_of(title: String) -> Node3D:
	var found: Node3D = null
	for shop in shops:      # 같은 업종이 둘이면 자기 파일로 지은 쪽
		if shop.trade==title and (shop.own or not found):
			found = shop
	return found

func claim() -> void:
	var few := ""      # --only=Tea,Shoe 는 그 가게만 세워 빨리 켠다(거리를 고칠 때)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			few = a.substr(7)
	for file: String in DirAccess.get_files_at("res://pixel/shops"):
		if file.ends_with(".gd") and (few=="" or file.get_basename() in few.split(",")):
			var kind: GDScript = load("res://pixel/shops/"+file)
			if "LOT" in kind.get_script_constant_map():
				lots.append(kind)

# 골목 쪽 옆벽을 스스로 세우는 가게(const FLANK := 그 벽의 x)
func flanks() -> Array: return lots.map(func(kind: GDScript) -> float: return kind.get_script_constant_map().get("FLANK",INF))

func drift(kind: GDScript) -> float: return MOVED.get(kind.resource_path.get_file().get_basename(),0.)

# 옮긴 뒤의 땅
func lot(kind: GDScript) -> Array:
	var l: Array = kind.get_script_constant_map().LOT
	return [l[0]+drift(kind),l[1]+drift(kind),l[2]]

func taken(x: float,way: float) -> bool:
	for kind in lots:
		var l := lot(kind)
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
	if load("res://pixel/Village.gd").ready_():
		village = load("res://pixel/Village.gd").new()
		eye.far = 2600.
		under.far = 400.
	air()
	ground()
	rows()
	roof()
	west_end()
	goods()
	festive()
	if "--rain" in OS.get_cmdline_user_args() or gloomy:
		rain()
	if village:
		var before := stage.get_child_count()
		village.build(self)
		if longer or "--lean" in OS.get_cmdline_user_args():
			for node: Node in stage.get_children().slice(before): lean(node)
	if gloomy: soak()
	else:      # 원본은 지붕 안팎이 같은 돌이다. 바깥 그림이 어두워 안쪽 돌의 밝기로 맞춘다
		skin("pz_slab").set_shader_parameter("tint",Vector3(2.0,1.86,1.62))
		skin("pz_fan").set_shader_parameter("tint",Vector3(1.7,1.6,1.45))
	load("res://pixel/Plaza.gd").new().build(self)      # 어귀 바깥의 쉼터와 동상
	pack()
	if "--clear" in OS.get_cmdline_user_args():      # 하늘에서 내려다보는 그림
		for mat: ShaderMaterial in skins.values()+threads+extra:
			mat.set_shader_parameter("reach",1300.)
	open_shops()
	if longer:
		longer.build(self)
		if filming: longer.light(self)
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
	for a: String in OS.get_cmdline_user_args():      # --start=x,z,보는 x,보는 y,보는 z  그 자리에서 켜진다
		if a.begins_with("--start="):
			var q := a.substr(8).split_floats(",")
			eye.position = Vector3(q[0],1.6,q[1])
			var way := Vector3(q[2],q[3],q[4])-eye.position
			turn = Vector2(atan2(-way.x,-way.z),atan2(way.y,Vector2(way.x,way.z).length()))
	var args := OS.get_cmdline_user_args()
	if "--reel" in args:
		parade = true
		await load("res://pixel/Reel.gd").new().play(self,args)
		OS.kill(OS.get_process_id())
	elif "--talk" in args:      # 말풍선만 보는 짧은 컷
		parade = true
		await load("res://pixel/Talk.gd").new().play(self,args)
		OS.kill(OS.get_process_id())
	elif "--shots" in args or "--film" in args:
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
	world.msaa_3d = (Viewport.MSAA_2X if by_row else Viewport.MSAA_4X) if smooth else Viewport.MSAA_DISABLED
	last.set_shader_parameter("dots",Vector2(size_now))
	for mat: ShaderMaterial in skins.values()+threads+extra+[last]:
		mat.set_shader_parameter("fine",float(smooth))

var threads: Array[ShaderMaterial] = []
var mirrors := ["floor"]      # 거리를 되비추는 젖은 바닥. 비친 화면에는 스스로 안 나온다

# 촬영용: 멀리 보이기만 하는 마을은 그림자를 드리우지 않고 젖은 바닥에도 비치지 않는다. 카메라 뒤(어귀 서쪽)는 그리지 않는다
func lean(node: Node) -> void:
	if node is GeometryInstance3D:
		var box: AABB = node.global_transform*node.get_aabb()
		if box.end.x<-56.:
			node.hide()
			return
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if node.layers==1: node.layers = 2
	for k in node.get_children(): lean(k)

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
	var im: Image = Image.load_from_file(ProjectSettings.globalize_path(path)) if FileAccess.file_exists(path) else null
	var less: int = shrink.get(title.trim_prefix("p_").trim_suffix(".norm"),1) if title.begins_with("p_") else 1
	if im and less>1: im.resize(im.get_width()/less,im.get_height()/less,Image.INTERPOLATE_NEAREST)
	return im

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
		node.layers = 2 if title in mirrors else 1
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
var gloomy := "--gloom" in OS.get_cmdline_user_args()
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
	env.tonemap_exposure = 1.9 if "--clear" in OS.get_cmdline_user_args() else 1.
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
	mood = env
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
	if gloomy:      # 비 오는 초저녁: 해는 구름 뒤의 푸른 빛으로만 남고, 상점가의 등이 길을 밝힌다
		RenderingServer.global_shader_parameter_set("px_gloom",1.)
		sun.light_color = Color("86a0cc")
		sun.light_energy = .07
		sun.shadow_enabled = false      # 구름 뒤의 빛이라 그림자가 서지 않는다
		sun.light_volumetric_fog_energy = .3
		env.volumetric_fog_albedo = Color("b9c6da")
		env.volumetric_fog_emission = Color("0b0f18")
	stage.add_child(sun)
	sunlight = sun

func ground() -> void:
	skin("floor","wet")
	var w := picture("floor_wet")
	w.generate_mipmaps()
	skin("floor").set_shader_parameter("wet",ImageTexture.create_from_image(w))
	skin("floor").set_shader_parameter("mirror",below.get_texture())
	if village:      # 그 밖의 땅은 마을 뼈대가 깐다
		face("floor",Vector3(-34,0,-10),Vector3.RIGHT,Vector3.BACK,Vector2(91,26),Vector2(16,6))
	else:
		face("floor",Vector3(-50,0,-16),Vector3.RIGHT,Vector3.BACK,Vector2(112,32))

func rows() -> void:
	front("rm_front",-28.6,HIGH,SOUTH,1.)
	lanes = load("res://pixel/Lanes.gd").new()
	lanes.build(self)

const POSTS_N := [-28.4,-20.7,-16.3,-9.9,-4.1,1.4,6.4,11.4,16.4,22.4,26.9,30.1,35.5,41.4,45.3,48.6,53.5,56.6]
const POSTS_S := [-28.4,-20.3,-16.7,-11.5,-4.5,.3,8.8,14.8,20.3,25.3,27.3,31.1,36.6,40.6,45.3,52.2,56.6]
# 갈아 끼우는 지붕: RoofSato(오노미치 사진의 세모지붕), RoofHyogo(한 디자인으로 끝까지), RoofTaka(구간마다 다른 다카마쓰 지붕), RoofTown(원본 거리), Canopy(널 천장과 은방울등). --roof=이름 으로 견주어 본다
const ROOF := "RoofSato"
var canopy: RefCounted
var longer: RefCounted = load("res://pixel/Longer.gd").new() if "--longer" in OS.get_cmdline_user_args() else null      # 촬영용으로 늘린 거리
func roof() -> void:
	var kind := ROOF
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--roof="):
			kind = a.trim_prefix("--roof=")
	canopy = load("res://pixel/%s.gd"%kind).new()
	var own := canopy.has_method("mouth")      # 기둥과 어귀까지 스스로 세우는 지붕
	for x: float in POSTS_N:
		if not own: crate("post","post",Vector3(x,0,NORTH+.3),.22,0.,false,Vector2(.22,6.9))
		solid.append(Rect2(x-.3,NORTH-.1,.6,.8))
	for x: float in POSTS_S:
		if not own: crate("post","post",Vector3(x,0,SOUTH-.3),.22,0.,false,Vector2(.22,6.9))
		solid.append(Rect2(x-.3,SOUTH-.7,.6,.8))
	canopy.build(self,WEST,longer.END if longer else EAST,POSTS_N+(longer.POSTS if longer else []),POSTS_S+(longer.POSTS if longer else []))
	if own: canopy.mouth()
	if longer: longer.pave(self)
	if canopy.has_method("banner"): return      # 시장 표시를 현수막으로 거는 지붕
	# 가운데 매단 안내판과 시계
	crate("sign_hang","metal",Vector3(-17.6,4.55,.4),.18,-PI*.5,true)
	for z: float in [-2.2,3.]:
		crate("metal","metal",Vector3(-17.6,5.3,z),.05,0.,false,Vector2(.05,1.9))
	for side: float in [-1.,1.]:
		var c := extent("clock")
		face("clock",Vector3(-17.6+side*.13,4.45+c.y,.4-side*-c.x*.5),Vector3(0,0,-side),Vector3.DOWN,c)
	lamp(Vector3(-18.6,4.9,.4),"bcdcff",.6,4.)

func neon_gable() -> void:
	# 박공과 그 네온. 서쪽을 본다.
	var s := extent("gable")
	face("gable",Vector3(WEST-.35,9.35,.4-s.x*.5),Vector3.BACK,Vector3.DOWN,s)
	face("wall",Vector3(WEST-.1,9.,.4+s.x*.5-.3),Vector3.FORWARD,Vector3.DOWN,Vector2(s.x-.6,2.2))
	face("beam",Vector3(WEST-.36,6.72,.4-s.x*.5+.5),Vector3.BACK,Vector3.DOWN,Vector2(s.x-1.,.3))
	face("beam",Vector3(WEST-.36,6.46,.4-s.x*.5+.5),Vector3.BACK,Vector3.RIGHT,Vector2(s.x-1.,.4))
	for z: float in [-2.,.4,2.8]:
		lamp(Vector3(WEST-1.7,7.3,z),"66cfff",.7,9.5)
	lamp(Vector3(WEST-1.1,6.2,.4),"ff58a8",1.5,9.)

func west_end() -> void:
	if not canopy.has_method("mouth"): neon_gable()
	# 골함석 3층집: 서쪽 옆면과 위층
	var corner := taken(-24.6,-1)      # 북쪽 모퉁이에 스스로 선 가게가 있으면 옛 집은 세우지 않는다
	if not corner:
		face("n_coin_side",Vector3(-28.6,10.5,NORTH-8.),Vector3.BACK,Vector3.DOWN,Vector2(8,10.5),Vector2(0,-3.5))
		face("rooftile",Vector3(-28.9,10.7,NORTH+.3),Vector3.RIGHT,Vector3(0,.5,-1).normalized(),Vector2(9,5))
		face("metal",Vector3(-28.9,10.72,NORTH-8.3),Vector3.BACK,Vector3.DOWN,Vector2(8.6,.3))
		front("wall",-28.6,10.5,NORTH-.02,-1.,Vector2(8,3.5))
	shade(-20.6,longer.END if longer else EAST,NORTH-.02)
	if not corner:
		crate("sign_v_game","metal",Vector3(-29.1,5.9,NORTH-1.1),.2,PI*.5,true)
		lamp(Vector3(-30.,7.4,NORTH-1.1),"58b8ff",1.,6.)
	shade(-29.2,longer.END if longer else EAST,SOUTH+.02)
	lamp(Vector3(-32.4,2.4,SOUTH-.5),"ffb458",.8,5.5,true)
	# 뒤 산비탈
	for k in (0 if village else 3):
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
	crate("trans","trans",Vector3(-35.3,7.2,4.1),.6,PI*.5,true)
	crate("metal","metal",Vector3(-35.3,9.2,3.6),.1,PI*.5,true,Vector2(2.2,.12))
	crate("lamp","metal",Vector3(-35.3,5.5,2.75),.3,PI)
	lamp(Vector3(-35.3,5.1,2.5),"ffc67a",2.4,9.,true)
	solid.append(Rect2(-35.65,3.25,.7,.7))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for w: Array in [[Vector3(-35.3,9.3,2.7),Vector3(-62,10.5,1.),1.2],[Vector3(-35.3,9.3,4.5),Vector3(-62,10.5,3.4),1.3],[Vector3(-35.3,9.3,2.7),Vector3(20,11,-13),1.6],[Vector3(-35.3,8.3,3.5),Vector3(-34.0,5.7,4.9),.3],[Vector3(-35.3,8.,3.5),Vector3(-37.2,8.6,3.5),.2],[Vector3(-35.3,9.2,4.2),Vector3(-66,9.6,7.),1.5]]:
		wire(tool,w[0],w[1],w[2])
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = thin(0,Color("0b0a14"))
	node.layers = 1
	node.custom_aabb = AABB(Vector3(-70,0,-20),Vector3(120,20,40))
	stage.add_child(node)

# 처마 위로 드는 볕만 막는 벽. 눈에는 안 보인다
func shade(x0: float,x1: float,z: float) -> void:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(x1-x0,2.1,.05)
	node.mesh = box
	node.position = Vector3((x0+x1)*.5,7.95,z)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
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
		many.instance_count = (22000 if "--reel" in OS.get_cmdline_user_args() else 4200 if gloomy else 2600) if kind==1 else 260
		var dice := RandomNumberGenerator.new()
		dice.seed = 5
		for i in many.instance_count:
			many.set_instance_transform(i,Transform3D.IDENTITY)
			many.set_instance_custom_data(i,Color(dice.randf(),dice.randf(),dice.randf(),dice.randf()))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = thin(kind,(Color("6b8099") if kind==1 else Color("71899c")) if gloomy else Color("5b86b8") if kind==1 else Color("7fbcd6"))
		if kind==2:
			for n in 2:
				node.material_override.set_shader_parameter("drop%d"%n,ImageTexture.create_from_image(picture("splash%d"%n)))
		node.layers = 4
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-100,-2,-60),Vector3(200,30,120))
		stage.add_child(node)

# 비 오는 초저녁(--gloom): 어귀 바깥의 바닥은 젖어 불빛을 되비추고, 지붕 유리는 저문 하늘만큼만 밝다
func soak() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = .5*.011      # 바닥 그림이 1 m 에 192점이라 절반
	noise.seed = 7
	for title: String in ["pz_slab","pz_fan","pz_tar"]:
		var mat := skin(title,"wet")
		var size_: Vector2i = Vector2i(mat.get_shader_parameter("dots"))
		var map := noise.get_seamless_image(size_.x,size_.y)
		for y in size_.y:
			for x in size_.x:
				var v := map.get_pixel(x,y).r
				map.set_pixel(x,y,Color.WHITE*(.96 if v>.80 else .42+.42*v))
		map.generate_mipmaps()
		mat.set_shader_parameter("wet",ImageTexture.create_from_image(map))
		mat.set_shader_parameter("mirror",below.get_texture())
		if title!="pz_tar": mat.set_shader_parameter("kin",2.7 if title=="pz_slab" else 2.0)      # 원본은 지붕 안팎이 같은 돌이라 밝기를 맞춘다
		mirrors.append(title)
	for title: String in load("res://pixel/Floor.gd").NAMES:
		if title in skins: skin(title).set_shader_parameter("polish",.72)
	for title: String in ["ar_glass","ar_clear"]:
		skin(title).set_shader_parameter("tint",Vector3(.34,.44,.62))
		skin(title).set_shader_parameter("shine",.30)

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
		var b := loose(["bike_r","bike_b","bike_s","bike_b"][i],Vector3(-10.95+.08*(i%2),0,-5.3-i*.8),false)
		b.rotation.y = .72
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
	if not taken(-22.55,1):
		var cat := loose("cat0",Vector3(-22.55,.375,SOUTH-.34))
		frames[cat] = [["cat0","cat1","cat2","cat3","cat4","cat5","cat6","cat7"],5.]
	for title: String in ["pole1","pole2","pole3","cat1","cat2","cat3","cat4","cat5","cat6","cat7"]:
		skin(title)

# 차양, 길을 가로지르는 꼬마 등, 손님
func festive() -> void:
	if canopy.has_method("mouth"):      # 꼬마 등은 널 천장 지붕에만 단다
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for x: float in [-21.4,-8.4,3.,14.4,26.,37.5,50.]:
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
	# 라멘집만 땅(LOT) 없이 앞면 그림의 문 자리로 선다
	var ramen: GDScript = load("res://pixel/shops/Ramen.gd")
	var h: Array = ramen.get_script_constant_map().DOOR
	var first := Node3D.new()
	first.set_script(ramen)
	first.own = true
	first.setup(self,"ramen",-28.6+extent("rm_front").x-h[0]-h[2]*.5,SOUTH,1.,Vector2(h[2],h[3]),h[4])
	shops.append(first)
	# 음악다방: 뒷골목의 검은 목조집 2층(시험 자리)
	var uta := Node3D.new()
	uta.set_script(load("res://pixel/shops/Uta.gd"))
	uta.open_up(self,lanes.HINGE+(uta.SPOT-lanes.HINGE).rotated(Vector3.UP,lanes.LEAN),lanes.LEAN-PI*.5)
	shops.append(uta)
	for kind in lots:
		var l := lot(kind)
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
var tip_up := 0.      # 위에서 내려다보는 컷에서 사람 그림을 눈 쪽으로 눕히는 몫(0~1)
var peek := 10.5      # 찍을 때 가게 안 사람의 그림을 들고 있는 거리(m). 램을 가장 많이 먹는다
var filming := OS.get_cmdline_user_args().has("--film") or OS.get_cmdline_user_args().has("--shots") or OS.get_cmdline_user_args().has("--reel") or OS.get_cmdline_user_args().has("--talk")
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
		var fine: float = c[7] if c.size()>7 else 1.      # 더 촘촘히 찍은 사람(tools/pixel/figure.py)
		quad.size = Vector2(c[5],c[6])/float(people.ppm)/fine
		quad.center_offset = Vector3(c[3]+c[5]*.5-people.cell[0]*fine*.5,(people.cell[1]-people.foot)*fine-c[4]-c[6]*.5,0)/float(people.ppm)/fine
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

# 영상: 컷의 카메라 길을 먼저 훑어, 한 번이라도 보일 가게 안 사람을 첫 장 전에 모두 올리고 끝까지 내리지 않는다(Reel.gd 의 muster).
# 값은 그 동작의 그림을 몇 분의 1 로 줄여 들지(멀리서만 보이면 작게 들어 램을 아낀다)
var keep := {}
var shrink := {}

# 보는 자리에 맞춰 여러 방향으로 그려 둔 그림 가운데 하나를 고르고, 동작을 한 칸씩 넘긴다.
func pose(node: MeshInstance3D,now: float) -> void:
	if by_row:
		pose_row(node,now)
		return
	var inside := node.get_parent()!=street
	var off := inside and filming and unseen(node)
	if keep: off = inside and not keep.has(node)
	if inside and node.material_override and (off or not keep and node.global_position.distance_to(eye.position)>(peek+4.5 if filming else 27.)):
		# 멀어진 가게 안 사람은 그림을 내려놓는다. 다가가면 다시 불러온다
		node.material_override = null
		node.mesh = null
		skins.erase("p_"+node.get_meta("worn"))
		node.set_meta("worn","")
	if node.get_meta("worn","")!=node.get_meta("clip"):
		if off or not keep and inside and node.global_position.distance_to(eye.position)>(peek if filming else 22.):
			return
		if ready_(node.get_meta("clip")):
			dress(node,node.get_meta("clip"))
		elif node.get_meta("worn","")=="":
			return
	var c: Array = people.clips[node.get_meta("worn")]
	# 거울 속에 비친 사람은 거울 뒤의 눈(from)에 맞춘다.
	var to: Vector3 = node.get_meta("from",eye.position)-node.global_position
	var yaw := atan2(to.x,to.z)
	node.global_rotation = Vector3(-tip_up*atan2(to.y-.8,Vector2(to.x,to.z).length()),yaw,0)
	var facing: float = node.get_meta("heading")+(node.get_parent() as Node3D).global_rotation.y
	var row := posmod(roundi((facing-yaw)/TAU*c[1]),int(c[1]))
	var since: float = node.get_meta("since")
	var t: float = since*c[2] if since>=0. else now*c[2]+node.get_meta("start")*c[0]
	node.set_instance_shader_parameter("cell_at",Vector2(posmod(int(t),int(c[0])),row))

# ---- 램이 작은 컴퓨터: art/rows/(tools/pixel/rows.py)가 있으면 사람 그림을 통째로 올리지 않고 지금 보이는 방향 한 줄만 올린다.
# 아직 못 읽은 동안은 앞의 그림을 그대로 두고, 한동안 안 쓴 줄은 내려놓는다.
var by_row := not filming and DirAccess.dir_exists_absolute("res://pixel/art/rows")
var row_used := {}      # 줄 이름 → 마지막으로 쓴 때(ms)
var row_swept := 0

func bring_row(key: String) -> void:
	var at: PackedStringArray = key.split("#")
	var path := ProjectSettings.globalize_path("res://pixel/art/rows/%s.%s"%[at[0],at[1]])
	var art: Image = Image.load_from_file(path+".png") if FileAccess.file_exists(path+".png") else null
	var lean: Image = Image.load_from_file(path+".norm.png") if FileAccess.file_exists(path+".norm.png") else null
	if art: art.generate_mipmaps()
	if lean: lean.convert(Image.FORMAT_RG8)
	lock.lock()
	parcel[key] = [art,lean]
	lock.unlock()

func row_ready(key: String) -> bool:
	row_used[key] = maxi(row_used.get(key,0),Time.get_ticks_msec())
	if skins.has("p_"+key): return true
	if not fetching.has(key):
		if fetching.size()<4: fetching[key] = WorkerThreadPool.add_task(bring_row.bind(key))
		return false
	return row_take(key)

# 다 읽은 줄을 재질로 만든다
func row_take(key: String) -> bool:
	if not WorkerThreadPool.is_task_completed(fetching[key]): return false
	WorkerThreadPool.wait_for_task_completion(fetching[key])
	fetching.erase(key)
	var got: Array = parcel[key]
	parcel.erase(key)
	var clip := key.get_slice("#",0)
	var c: Array = people.clips[clip]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/dot.gdshader")
	mat.set_shader_parameter("art",ImageTexture.create_from_image(got[0] if got[0] else Image.create(4,4,false,Image.FORMAT_RGBA8)))
	if got[1]: mat.set_shader_parameter("bump",ImageTexture.create_from_image(got[1]))
	mat.set_shader_parameter("bumpy",1.)
	mat.set_shader_parameter("fine",float(fine))
	mat.set_shader_parameter("ppm",float(sizes.get("p_"+clip,96.)))
	mat.set_shader_parameter("sheet",Vector2(c[0],1))
	mat.set_shader_parameter("dots",Vector2(c[5],c[6]))
	var quad := QuadMesh.new()
	var fine_: float = c[7] if c.size()>7 else 1.
	quad.size = Vector2(c[5],c[6])/float(people.ppm)/fine_
	quad.center_offset = Vector3(c[3]+c[5]*.5-people.cell[0]*fine_*.5,(people.cell[1]-people.foot)*fine_-c[4]-c[6]*.5,0)/float(people.ppm)/fine_
	mat.set_meta("quad",quad)
	skins["p_"+key] = mat
	return true

# 곧 쓸 동작을 미리 읽어 둔다. at 에 서서 headings 로 도는 사람의, 지금 눈에서 보이는 방향만. 그래야 동작이 늦게 바뀌지 않는다
var row_queue: Array[String] = []
func foresee(clips: Array,at: Vector3,headings: Array) -> void:
	if not by_row: return
	var yaw := atan2(eye.position.x-at.x,eye.position.z-at.z)
	for h: float in headings:
		for clip: String in clips:
			var n := int(people.clips[clip][1])
			var key := "%s#%d"%[clip,posmod(roundi((h-yaw)/TAU*n),n)]
			row_used[key] = Time.get_ticks_msec()+35000
			if key not in row_queue and not skins.has("p_"+key): row_queue.append(key)

func sweep_rows() -> void:
	var ms := Time.get_ticks_msec()
	var mode := SubViewport.UPDATE_DISABLED if body else SubViewport.UPDATE_ALWAYS      # 앉아 있으면 바닥에 비친 거리를 그리지 않는다
	if below.render_target_update_mode!=mode: below.render_target_update_mode = mode
	if row_queue and fetching.size()<3:
		var key: String = row_queue.pop_front()
		if not fetching.has(key) and not skins.has("p_"+key): fetching[key] = WorkerThreadPool.add_task(bring_row.bind(key))
	if ms-row_swept<300: return
	row_swept = ms
	for key: String in fetching.keys(): row_take(key)      # 읽는 사이에 방향이 바뀌어 아무도 안 찾는 것이 자리를 막지 않게
	for key: String in row_used.keys():
		if ms-row_used[key]>5000 and not fetching.has(key):
			row_used.erase(key)
			skins.erase("p_"+key)

# 등 뒤나 다른 층의 사람은 읽지 않는다
func row_seen(node: MeshInstance3D) -> bool:
	var to := node.global_position+Vector3(0,1.3,0)-eye.position
	if absf(to.y)>2.2: return false
	return to.length()<1.6 or to.normalized().dot(-eye.global_basis.z)>.15

func pose_row(node: MeshInstance3D,now: float) -> void:
	sweep_rows()
	var ms := Time.get_ticks_msec()
	if row_seen(node): node.set_meta("seen",ms)
	elif not node.material_override: return
	if ms-int(node.get_meta("seen",0))>5000 or node.get_parent()!=street and node.global_position.distance_to(eye.position)>(27. if node.material_override else 22.):
		node.material_override = null
		node.mesh = null
		node.set_meta("worn","")
		return
	var to: Vector3 = node.get_meta("from",eye.position)-node.global_position
	var yaw := atan2(to.x,to.z)
	node.global_rotation = Vector3(-tip_up*atan2(to.y-.8,Vector2(to.x,to.z).length()),yaw,0)
	var facing: float = node.get_meta("heading")+(node.get_parent() as Node3D).global_rotation.y
	var clip: String = node.get_meta("clip")
	var n := int(people.clips[clip][1])
	var key := "%s#%d"%[clip,posmod(roundi((facing-yaw)/TAU*n),n)]
	if node.get_meta("seen")==ms and (node.get_meta("row","")!=key or not node.material_override):
		if row_ready(key):
			node.material_override = skins["p_"+key]
			node.mesh = node.material_override.get_meta("quad")
			node.set_meta("row",key)
			node.set_meta("worn",clip)
		elif not node.material_override: return
	row_used[node.get_meta("row")] = maxi(row_used.get(node.get_meta("row"),0),ms)
	var c: Array = people.clips[node.get_meta("worn")]
	var since: float = node.get_meta("since")
	var t: float = since*c[2] if since>=0. else now*c[2]+node.get_meta("start")*c[0]
	node.set_instance_shader_parameter("cell_at",Vector2(posmod(int(t),int(c[0])),0))

# 길을 오가는 사람과 가게 앞에 선 사람
var mixed := FileAccess.file_exists("res://pixel/art/passers.json") and "--no-folk" not in OS.get_cmdline_user_args()
var passers: Node3D      # 부품을 섞어 만든 행인들(Passers.gd). 그림을 아직 안 찍었으면 옛 사람들이 걷는다
func crowd() -> void:
	if mixed:
		passers = load("res://pixel/Passers.gd").new()
		street.add_child(passers)
		passers.build(self)
		return
	for k: Array in [["suit_walk",-30.,1.5,1.,1.25],["aunt_walk",-20.,-.9,-1.,1.05],["student_walk",-14.,.3,1.,1.1],["coat_walk",-33.,-1.3,1.,1.2],["worker_walk",-24.5,.9,-1.,1.25],["girl_walk",-6.,1.7,-1.,1.3],["grandpa_walk",-17.,2.2,1.,.7],["suit_walk",4.,-1.2,-1.,1.25],["aunt_walk",10.,1.2,1.,1.05],["coat_walk",20.,.2,-1.,1.2]]+(longer.FOLK if longer else []):
		var node := actor(k[0],Vector3(k[1],0,k[2]),PI*.5*k[3],absf(k[1])*.13)
		node.set_meta("home",k[1])
		node.set_meta("lane",k[2])
		node.set_meta("pace",k[3]*k[4])
		walkers.append(node)
		if gloomy: node.set_meta("brolly",brolly(node,walkers.size()))
	for k: Array in [["student_read",-19.4,NORTH+1.2,PI],["coat_browse",-13.4,SOUTH-1.2,0.],["girl_browse",-1.9,NORTH+1.2,PI],["aunt_browse",12.9,NORTH+1.2,PI],["grandpa_read",16.4,SOUTH-1.3,0.],["worker_idle",-10.6,NORTH+1.1,-1.],["suit_idle",-26.6,NORTH+1.9,PI]]:
		if taken(k[1],k[2]):
			continue
		actor(k[0],Vector3(k[1],0,k[2]),k[3],absf(k[1])*.17)

# 비 맞는 자리에서만 펴는 여덟 살 우산. 지붕 밑에 들어서면 접는다
func brolly(who: Node3D,n: int) -> Node3D:
	var maker: GDScript = load("res://pixel/shops/Umbrella.gd")
	var hand: Node3D = maker.new()
	var kind := "wg_open%d"%(n%3)
	var all := Node3D.new()
	who.add_child(all)
	for inner: bool in [false,true]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		hand.cone(tool,Vector3(0,2.03,0),Vector3.DOWN,.55,.24,inner,8)
		var node := MeshInstance3D.new()
		node.mesh = tool.commit()
		var mat: ShaderMaterial = skin(kind).duplicate()
		mat.set_shader_parameter("shine",0.)
		mat.set_shader_parameter("tint",[Vector3(.34,.40,.52),Vector3(.55,.30,.28),Vector3(.42,.46,.36)][n/3%3]*(.6 if inner else 1.))
		node.material_override = mat
		all.add_child(node)
	hand.free()
	var stick := MeshInstance3D.new()
	var rod_ := BoxMesh.new()
	rod_.size = Vector3(.018,.85,.018)
	stick.mesh = rod_
	stick.position = Vector3(.12,1.60,.05)
	stick.material_override = skin("wg_dark")
	all.add_child(stick)
	return all

func look(title: String) -> void:
	var v: Array = VIEWS[title]
	eye.position = v[0]
	eye.fov = v[2]
	eye.look_at(v[1])
	turn = Vector2(eye.rotation.y,eye.rotation.x)
	refresh()

func refresh() -> void:
	if village:
		var out: float = village.outdoors(eye.position)
		mood.volumetric_fog_density = lerpf(.012,.0022,out)
		sunlight.directional_shadow_max_distance = lerpf(60.,170.,out)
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
		node.global_rotation = Vector3(0,atan2(to.x,to.z),node.get_meta("lean",0.))
	for node in cast:
		if node.is_visible_in_tree() or node.material_override:      # 방이 감춰진 사람도 들고 있던 그림은 내려놓게
			pose(node,now)
	lanes.tick(now)
	if village and village.train: village.train.run(now)
	if passers: passers.pose()
	for node in cloths:
		node.rotation.y = node.get_meta("turn")+node.get_meta("sway",.16)*roundf(2.*sin(floorf(now*6.)/6.*2.3+node.position.x))/2.
	for node: MeshInstance3D in frames:
		var f: Array = frames[node]
		node.material_override = skin(f[0][int(now*f[1])%f[0].size()])

var mood: Environment
var sunlight: DirectionalLight3D
var clock := 0.
var stoop := 0.       # 지금 고개를 숙인 만큼(m)
var stop := false
var going := Vector3.ZERO      # 지금 걷는 빠르기
var strode := 0.
var body: RefCounted = null      # 걷는 대신 내 몸을 움직이는 것
func _process(delta: float) -> void:
	if stop:
		return
	clock += delta
	if passers: passers.tick(delta)
	for node in walkers:
		node.position.x = fposmod(node.get_meta("home")+45.+clock*node.get_meta("pace"),234. if longer else 96.)-45.
		if node.has_meta("brolly"): node.get_meta("brolly").visible = node.position.x<-29.6
		# 나와 부딪칠 것 같으면 옆으로 비켜 지나간다.
		var away := node.position-eye.position
		var close := exp(-away.x*away.x*.35)*exp(-pow(node.get_meta("lane")-eye.position.z,2.)*1.2)
		node.position.z = lerpf(node.position.z,node.get_meta("lane")+(.95 if node.get_meta("lane")>=eye.position.z else -.95)*close,minf(1.,delta*5.))
	if body: body.drive(delta)      # 앉아 있는 동안은 걷지 않는다(Meal.gd)
	elif not parade:
		var push := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		push += Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		# 발을 떼고 멈추는 데 잠깐이 걸린다. 걸음은 산책하는 빠르기(1.25 m/s)
		var aim_ := Basis(Vector3.UP,turn.x)*Vector3(push.x,0,push.y).limit_length(1.)*(3.2 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.25)
		going = going.lerp(aim_ if push.length()>.1 else Vector3.ZERO,1.-exp(-delta*7.))
		if going.length()>.04:
			var way := going*delta
			var was := eye.position
			for step: Vector3 in [Vector3(way.x,0,0),Vector3(0,0,way.z)]:
				if open(eye.position+step):
					eye.position += step
				elif step.z!=0. and absf(way.z)>absf(way.x):
					# 문설주나 탁자 귀에 걸리면 트인 쪽으로 스르르 비켜 간다.
					for side: float in [.25,-.25,.5,-.5]:
						if open(eye.position+step+Vector3(side,0,0)) and open(eye.position+Vector3(signf(side)*delta,0,0)):
							eye.position.x += signf(side)*delta
							break
			if village and not in_street(eye.position) and Vector2(eye.position.x-was.x,eye.position.z-was.z).length()<way.length()*.3:
				for lean: float in [.6,-.6,1.1,-1.1]:      # 좁은 골목의 담 모서리에서는 트인 쪽으로 미끄러진다
					var step := way.rotated(Vector3.UP,lean)*cos(lean)
					if open(eye.position+step):
						eye.position += step
						break
			stoop = 0.
			strode += Vector2(eye.position.x-was.x,eye.position.z-was.z).length()
			eye.position.y = 1.6+footing(eye.position)+.014*sin(strode/.72*TAU)*clampf(going.length()/1.25,0.,1.)      # 두 발이 번갈아 닿는 만큼(Ears.gd 의 STRIDE)
		var low := bowed(eye.position)
		eye.position.y += stoop-.12*low
		stoop = .12*low
		eye.rotation = Vector3(turn.y-.10*low,turn.x,0)
	for shop in shops:
		shop.tick(delta,eye.position)
	rest()
	refresh()
	if speech: speech.tick(delta,clock)

# 말풍선(Speech.gd)은 거리에 하나만 두고 가게와 행인이 함께 쓴다
var speech: Node3D
func voices() -> Node3D:
	if not speech:
		speech = load("res://pixel/Speech.gd").new()
		speech.eye = eye
		speech.town = self
		street.add_child(speech)
	return speech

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
		if longer and not keep and shop.global_position.distance_to(eye.position)>(24. if filming else 45.): off = true      # 먼 가게는 앞면만 그린다
		if not off and not shop.get_meta("rests",false):
			continue
		shop.set_meta("rests",off)
		var rooms: Array = shop.floors.slice(1) if "floors" in shop else [shop.room] if "room" in shop else []
		for node: Node3D in rooms:
			node.visible = not off

# 가게를 켜 둘 거리(p 는 그 가게의 안쪽 좌표). 마당 끝에서도 길 건너 집이 보이고, 골목과 육교에서는 마주 보이는 집이 끝까지 보인다.
# 촬영용으로 늘린 거리에서는 먼 가게도 끄지 않는다. 꺼 두면 기둥만 늘어선 빈 거리로 보인다.
func in_sight(p: Vector3) -> bool: return longer!=null or absf(p.x)<24. and p.z<20. or absf(p.x)<7. and p.z<58.

# 발 디딘 자리의 높이. 위층이 있는 가게에서만 0이 아니다.
func footing(p: Vector3) -> float:
	for shop in shops:
		var r: Vector3 = shop.to_local(p)
		if shop.covers(r):
			return shop.stand(r)
	if village and lanes.under(p).is_empty() and not in_street(p):
		var h: float = village.height(p)
		return h if is_finite(h) else p.y-1.6
	return lanes.stand(p)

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
	if lanes.open(p):
		return true
	if village and not in_street(p):      # 한 번에 오르는 높이는 36 cm, 내려서는 높이는 55 cm 까지
		var h: float = village.height(p)-(p.y-1.6)
		return h<.36 and h>-.55 and not lanes.blocked(p)
	if p.y>2.4 or p.y<1.3:      # 육교 위나 내려간 골목에서는 거리의 자리를 밟지 않는다
		return false
	if p.x<-29.5:
		return p.x>-46. and p.z>-8. and p.z<SOUTH+.2
	return p.z>NORTH+.5 and p.z<SOUTH-.5 and p.x<EAST-1.2

# 상점가 큰길과 서쪽 어귀
func in_street(p: Vector3) -> bool:
	return absf(p.y-1.6)<.8 and p.x>-29.6 and p.x<EAST-1.1 and p.z>NORTH+.4 and p.z<SOUTH-.4

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		turn -= event.relative*.0022
		turn.y = clampf(turn.y,-1.2,1.2)
	elif event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_P:
		grain(not fine)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_T and village:
		village.names()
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
		await tape.new().play(self,folder,args[k+2],int(args[k+3]),int(args[k+4]),int(args[k+5]) if args.size()>k+5 and args[k+5].is_valid_int() else 1)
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
