class_name HareRoom extends Node3D
## 실내 하나. tools/rooms 가 만든 모형과 빛 그림을 읽어 놓는다. 들어갈 때 만들고 나올 때 지운다.
const STEAM := preload("res://shaders/Steam.gdshader")
const FOLDER := "res://assets/rooms/"
const GRAIN := "res://assets/textures/cc0/Wood098/Wood098_1K-JPG_Color.jpg"
# 재질 이름: [무늬, 윤기, 비침이 번지는 정도]
# 실내에만 쓰는 그리기 층
const INSIDE := 1<<15
# glTF 를 읽어 만든 면의 압축 형식
const FORMAT := Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
const LOOKS := {
	plank=[5,.62,.16],panel=[5,.16,.35],brick=[16,.08,.4],plankbox=[1,.5,.2],lino=[2,.7,.15],slab=[4,.12,.4],board=[3,0.,0.],plaster=[4,0.,0.],paint=[7,.25,.3],
	wood=[1,.42,.22],worn=[6,.38,.22],seat=[6,.45,.18],metal=[0,.9,.22],steel=[0,2.2,.10],stone=[15,.5,.16],
	chalk=[8,.10,.4],pic=[8,.10,.3],cork=[10,0.,0.],felt=[9,0.,0.],card=[0,0.,0.],paper=[0,0.,0.],
	cloth=[9,0.,0.],cloth2=[9,0.,0.],burlap=[17,0.,0.],
	bar=[22,.62,.17],canvas=[21,0.,0.],carton=[18,0.,0.],iron=[19,1.,.22],enamel=[20,1.1,.12],ashlar=[25,.05,.4],ember=[23,0.,0.],fire=[24,0.,0.],bean=[0,.55,.30],leaf=[0,.35,.3],leather=[10,.5,.25],lens=[0,2.5,.02],gloss=[0,1.1,.06],
	bark=[28,0.,0.],cut=[29,0.,0.],block=[30,.20,.34],siding=[31,.08,.50],
	tatami=[26,.10,.45],shoji=[27,0.,0.],
	water=[0,2.2,.02],rock=[13,.12,.35],globe=[14,.8,.08],terrazzo=[11,.7,.12],tile=[12,1.0,.05],soap=[0,.6,.2],vinyl=[0,1.2,.08],
}
# 맑음, 흐림, 비, 여우비, 저녁: 낮빛 세기와 색, 해 세기와 색, 형광등, 유리의 물기
const AIR := [
	[1.30,"f4f7fb",1.9,"ffe6bd",false,0.],
	[.95,"eef2f4",.25,"fff0da",true,0.],
	[.62,"dfe9f1",0.,"ffffff",true,1.],
	[1.10,"f1f5f2",1.4,"ffe2ae",false,.8],
	[.62,"f6dccb",.9,"ffa45c",false,0.],
	# 소나기, 태풍, 새벽, 아침, 밤, 해무, 해가 진 뒤
	[.42,"d3dee8",0.,"ffffff",true,1.],
	[.52,"dbe4ea",0.,"ffffff",true,1.],
	[.16,"9fb4e0",0.,"ffffff",true,0.],
	[1.0,"f3f1ea",1.5,"ffd9a0",false,0.],
	[.035,"8fa6d8",.05,"b9cdf2",true,0.],
	[1.05,"eef2f3",.2,"fff3e0",true,.3],
	[.18,"b6a6d0",0.,"ffffff",true,0.],
]
# 밖에 맞춘 노출에서 실내를 눈에 익은 밝기로 올린다.
const GAIN := 3.0
var facts: Dictionary
var skins: Array[ShaderMaterial] = []
var glows := {}
var door: Node3D
var opened := false
var lights := false
var dark_lamp := true
var air := 0
var seen_eye := Vector3.INF
var beams: Array[HareBeam] = []
var steams: Array[ShaderMaterial] = []

## 미리 읽어 둔 방. prepare() 가 채우고 build() 가 꺼내 쓴다.
static var stock := {}

# 방 하나의 모형과 그림을 파일에서 읽는다. 화면과 상관없는 일만 하므로 다른 스레드에서 불러도 된다.
static func read(key: String) -> Dictionary:
	var base := FOLDER+key
	var state := GLTFState.new()
	if GLTFDocument.new().append_from_file(ProjectSettings.globalize_path(base+".glb"),state)!=OK:
		return {}
	var pictures := {art=load_picture(base+"_art.jpg",true),grain=load_picture(GRAIN,true)}
	for part: String in ["day","tube","sun","safe","way"]:
		if part!="way" or FileAccess.file_exists(base+"_way.png"):
			pictures["map_"+part] = load_picture(base+"_"+part+".png")
	var echo := {}
	for pair: Array in [["seen_day","0_day"],["seen_tube","0_tube"],["seen_back","1_safe"]]:
		var file: String = base+"_probe"+pair[1]+".png"
		if FileAccess.file_exists(file):
			echo[pair[0]] = cube_faces(file)
	return {state=state,pictures=pictures,echo=echo,meshes=[]}

static func load_picture(file: String,mips := false) -> Image:
	var image := Image.load_from_file(ProjectSettings.globalize_path(file))
	if mips:
		image.generate_mipmaps()
	return image

# 그래픽카드로 올리는 일. 한 가지를 올리고 참을 돌려주며, 다 올렸으면 거짓을 돌려준다.
static func upload(parts: Dictionary) -> bool:
	for kind: String in ["pictures","echo"]:
		var group: Dictionary = parts[kind]
		for name: String in group:
			if group[name] is Image:
				group[name] = ImageTexture.create_from_image(group[name])
				return true
			if group[name] is Array:
				var map := Cubemap.new()
				map.create_from_images(group[name])
				group[name] = map
				return true
	var sources: Array = parts.state.get_meshes()
	if parts.meshes.size()<sources.size():
		parts.meshes.append(sources[parts.meshes.size()].mesh.get_mesh())
		return true
	return false

## 방을 여러 장면에 나눠 준비한다. 파일은 다른 스레드에서 읽고, 올리는 일은 한 장면에 하나씩 한다.
static func prepare(key: String,tree: SceneTree) -> void:
	var box := {}
	var task := WorkerThreadPool.add_task(func() -> void: box.parts = read(key))
	while not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	if box.parts.is_empty():
		return
	while upload(box.parts):
		await tree.process_frame
	stock[key] = box.parts

func build(key: String) -> bool:
	var base := FOLDER+key
	facts = JSON.parse_string(FileAccess.get_file_as_string(base+".json"))
	var parts: Dictionary = stock.get(key,{})
	stock.erase(key)
	if parts.is_empty():
		parts = read(key)
	if parts.is_empty():
		push_error("[room] 모형 읽기 실패 "+key)
		return false
	while upload(parts):
		pass
	var shared: Dictionary = parts.pictures
	if shared.has("map_way"):
		shared.relit = true
	for i: int in parts.meshes.size():
		var source: ArrayMesh = parts.meshes[i]
		var node := MeshInstance3D.new()
		node.layers = 1|INSIDE
		node.name = String(parts.state.json.meshes[i].name).capitalize()
		node.mesh = source
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for j in source.get_surface_count():
			source.surface_set_material(j,skin(source.surface_get_material(j).resource_name,shared))
		add_child(node)
		if node.name==&"Door":
			door = node
	put("range",Vector3(facts.range[0],facts.range[1],facts.range[2]))
	if facts.has("probe"):
		echoes(parts.echo)
	air_life()
	if facts.kind=="school":
		school_windows()
	else:
		# 작은 가게는 방 둘의 상자와 등 자리만으로 비침을 셈한다.
		var boxes := PackedVector4Array()
		for row: Array in facts.boxes:
			boxes.append(Vector4(row[0],row[1],row[2],row[3]))
		var bulbs := PackedVector4Array()
		for row: Array in facts.bulbs:
			bulbs.append(Vector4(row[0],row[1],row[2],1))
		bulbs.resize(6)
		var wins := PackedVector4Array()
		for row: Array in facts.get("wins",[]):
			wins.append(Vector4(row[0],row[1],row[2],row[3]))
		wins.resize(8)
		put("shop",true)
		put("boxes",boxes)
		put("bulbs",bulbs)
		put("wins",wins)
		var tone: Array = facts.get("warm",[1.,.74,.42] if facts.kind=="shop" else [1.,1.,1.])
		put("warm",Vector3(tone[0],tone[1],tone[2]))
		var nook: Array = facts.get("nook",[0.,0.,0.,0.])
		var side: Array = facts.get("hatch",[0.,0.,0.,0.])
		put("street",facts.has("hatch"))
		put("hatch",Vector4(side[0],side[1],side[2],side[3]))
		put("nook",Vector4(nook[0],nook[1],nook[2],nook[3]))
		put("high",Vector4(0,0,facts.top,1))
		if facts.kind=="gym":
			hall_lights()
	return true

# 창으로 드는 햇살 줄기와 그 속의 먼지, 뜨거운 잔의 김
func air_life() -> void:
	for plan: Dictionary in facts.get("beams",[]):
		var beam := HareBeam.new()
		beam.build(plan,1|INSIDE)
		add_child(beam)
		beams.append(beam)
	for at: Array in facts.get("steam",[]):
		var card := MeshInstance3D.new()
		var sheet := QuadMesh.new()
		sheet.size = Vector2(.22,.34)
		card.mesh = sheet
		card.position = Vector3(at[0],at[1]+.17,at[2])
		card.layers = 1|INSIDE
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = STEAM
		mat.set_shader_parameter("seed",at[0]*7.+at[2]*3.)
		card.material_override = mat
		add_child(card)
		steams.append(mat)

# 물건에 비칠 방의 모습. tools/rooms/probe.py 가 거칠기마다 흐려 둔 큐브맵이다.
func echoes(maps: Dictionary) -> void:
	var spots := PackedVector4Array()
	for row: Array in facts.probe:
		spots.append(Vector4(row[0],row[1],row[2],row[3]))
	spots.resize(2)
	for name: String in maps:
		put(name,maps[name])
	put("probe",spots)
	put("probed",not maps.is_empty())

static func cube_faces(file: String) -> Array[Image]:
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(file))
	sheet.convert(Image.FORMAT_RGB8)
	var size := sheet.get_width()/6
	var faces: Array[Image] = []
	for i in 6:
		# 밉은 4화소까지만 구워 두고 그 아래는 마지막 것을 이어 쓴다
		var data := PackedByteArray()
		var y := 0
		var n := size
		var last: Image
		while n>0:
			if n>=4:
				last = sheet.get_region(Rect2i(i*n,y,n,n))
				y += n
			else:
				last.resize(n,n,Image.INTERPOLATE_BILINEAR)
			data.append_array(last.get_data())
			n /= 2
		faces.append(Image.create_from_data(size,size,true,Image.FORMAT_RGB8,data))
	return faces

# 체육관 마루에 비칠 창과 등의 자리
func hall_lights() -> void:
	var rows := PackedVector4Array()
	for row: Array in facts.rows:
		rows.append(Vector4(row[0],row[1],row[2],row[3]))
	put("arena",true)
	put("court",Vector3(facts.court[0],facts.court[1],facts.court[2]))
	put("rows",rows)
	put("levels",Vector4(facts.glass[0],facts.glass[1],facts.glass[2],facts.glass[3]))
	put("hang",Vector4(facts.hang[0],facts.hang[1],facts.hang[2],facts.hang[3]))

func school_windows() -> void:
	var windows: Array = facts.windows
	var hall: Array = facts.west
	var width: float = windows[0][1]-windows[0][0]
	var gap: float = hall[1][0]-hall[0][0]
	var hall_width: float = hall[0][1]-hall[0][0]
	put("zone",Vector4(facts.lab,facts.deep,facts.hall[1],facts.prep[0]))
	put("high",Vector4(facts.sill,facts.head,facts.top,windows[1][0]-windows[0][0]))
	put("pane",Vector2(windows[0][0],width))
	put("west",Vector4(hall[0][0]-(gap-hall_width)*.5,gap,hall_width,hall.size()))

static func material(key: String) -> Material:
	if key.begins_with("tube") or key=="safe":
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.disable_fog = true
		return glow
	var mat := ShaderMaterial.new()
	if key in ["pane","frost","glass","clear","halo","veil"]:
		mat.shader = preload("res://shaders/RoomPane.gdshader")
		mat.set_shader_parameter("kind",{pane=0,frost=1,halo=3,veil=4}.get(key,2))
	else:
		mat.shader = preload("res://shaders/Room.gdshader")
		var look: Array = LOOKS[key]
		mat.set_shader_parameter("kind",look[0])
		mat.set_shader_parameter("gloss",look[1])
		mat.set_shader_parameter("blur",look[2])
	return mat

func skin(key: String,shared: Dictionary) -> Material:
	if glows.has(key):
		return glows[key]
	var mat := material(key)
	glows[key] = mat
	if mat is ShaderMaterial:
		if mat.shader==preload("res://shaders/Room.gdshader"):
			for map: String in shared:
				mat.set_shader_parameter(map,shared[map])
		skins.append(mat)
	return mat

func put(key: String,value: Variant) -> void:
	for mat in skins:
		mat.set_shader_parameter(key,value)

func set_air(index: int) -> void:
	air = index
	lights = AIR[index][4] or facts.lamps=="on"
	refresh()

func refresh() -> void:
	var a: Array = AIR[air]
	var white: Array = facts.tube
	var spare: Array = facts.safe
	var day_color := Color(a[1]).srgb_to_linear()*float(a[0])
	var sun_color := Color(a[3]).srgb_to_linear()*float(a[2])
	put("day",Vector3(day_color.r,day_color.g,day_color.b))
	put("sun",Vector3(sun_color.r,sun_color.g,sun_color.b))
	put("tube",Vector3(white[0],white[1],white[2]))
	put("safe",Vector3(spare[0],spare[1],spare[2])*(1.9 if dark_lamp and glows.has("safe") else 0.))
	put("lit",Vector4(float(lights),float(lights),float(not dark_lamp),0))
	put("wet",a[5])
	# 구름 낀 날의 옅은 볕은 줄기로 보이지 않는다
	for beam in beams:
		beam.shine(Vector3(sun_color.r,sun_color.g,sun_color.b)*GAIN*smoothstep(.4,.9,float(a[2])))
	for mat in steams:
		mat.set_shader_parameter("light",(Vector3(day_color.r,day_color.g,day_color.b)*.10+Vector3(sun_color.r,sun_color.g,sun_color.b)*.06+Vector3(.12,.10,.07)*float(lights))*GAIN)
	# 등 없는 방에서는 해가 가린 낮에 눈이 어둠에 익은 만큼 밝힌다. 밤은 그대로 둔다.
	put("gain",GAIN*lerpf(1.,facts.get("adapt",1.),(1.-smoothstep(0.,.8,float(a[2])))*smoothstep(.2,.4,float(a[0]))))
	for i in 3:
		if not glows.has("tube%d" % i):
			continue
		var glow: StandardMaterial3D = glows["tube%d" % i]
		var on: bool = not dark_lamp if i==2 else lights
		glow.albedo_color = (Color(3.,3.,2.9) if facts.kind!="shop" else Color(3.4,2.5,1.45)) if on else Color(.62,.63,.60)*(.05 if i==2 else 1.)
	if glows.has("safe"):
		(glows.safe as StandardMaterial3D).albedo_color = Color(spare[0],spare[1],spare[2])*(1.5 if facts.get("flame",false) else 2.8) if dark_lamp else Color(.10,.02,.015)

## 가마 불빛은 조금씩 일렁인다.
func _process(_delta: float) -> void:
	if not facts.get("flame",false):
		return
	var t := Time.get_ticks_msec()*.001
	var beat := 1.9*(1.+.10*sin(t*7.3)*sin(t*3.1+1.)+.06*sin(t*17.7+2.*sin(t*2.3)))
	put("safe",Vector3(facts.safe[0],facts.safe[1],facts.safe[2])*beat)

func look_from(world_eye: Vector3) -> void:
	var local := global_transform.affine_inverse()*world_eye
	if not local.is_equal_approx(seen_eye):
		seen_eye = local
		put("eye",local)

func slide_door(open: bool,quick := false) -> void:
	opened = open
	if not door:
		return
	var to: float = facts.slide if open else 0.
	if quick:
		door.position.z = to
	else:
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(door,"position:z",to,.75)
