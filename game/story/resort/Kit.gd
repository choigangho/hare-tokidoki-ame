class_name HareResortKit extends Node3D
## 리조트를 짓는 공용 도구. 면을 재질별로 모았다가 pour_all() 에서 눈에 보이는 것과 부딪히는 것을 함께 만든다.
## 재질은 SKIN 에 [색, 거칠기, 결의 세기, 발소리·마찰 종류]로 적는다.
const SKIN := {
	"concrete":[Color(.52,.51,.48),.92,.5,"concrete"],"plaster":[Color(.86,.83,.76),.9,.18,"plaster"],"carpet":[Color(.36,.3,.27),1.,.9,"vinyl"],
	"wood":[Color(.47,.33,.21),.55,.3,"wood"],"stone":[Color(.6,.57,.52),.5,.3,"stone"],"tile":[Color(.8,.8,.77),.3,.1,"tile"],
	"grass":[Color(.24,.34,.15),1.,1.,"dirt"],"asphalt":[Color(.2,.2,.21),.95,.8,"concrete"],"sand":[Color(.78,.7,.55),1.,.6,"dirt"],
	"steel":[Color(.6,.62,.63),.4,.1,"metal"],"white":[Color(.9,.89,.86),.75,.2,"plaster"],
	"brass":[Color(.72,.56,.3),.3,.04,"metal"],"dark":[Color(.07,.07,.075),.45,.1,"plastic"],"leaf":[Color(1,1,1),.42,.25,"plaster"],"soil":[Color(.16,.11,.08),1.,1.,"dirt"],"glaze":[Color(1,1,1),.16,.04,"tile"],
	"vinyl":[Color(1,1,1),.42,.07,"vinyl"],"mat":[Color(1,1,1),.7,.5,"vinyl"],"plastic":[Color(1,1,1),.3,.12,"plastic"],
}
## 무늬가 있는 마감재(stuff.gdshader): 셰이더의 kind, 바탕색, 곁들이는 색, 발소리·마찰 종류
const STUFF := {
	"marble":[0,Color(.8,.71,.58),Color(.5,.38,.27),"tile"],"darkstone":[0,Color(.2,.18,.17),Color(.42,.38,.33),"tile"],
	"rug":[1,Color(.1,.17,.25),Color(.55,.49,.36),"vinyl"],"hallrug":[1,Color(.33,.13,.12),Color(.62,.45,.29),"vinyl"],
	"veneer":[2,Color(.45,.27,.15),Color.WHITE,"wood"],"terrazzo":[3,Color(.74,.68,.58),Color(.5,.36,.27),"stone"],
	"paper":[4,Color.WHITE,Color.WHITE,"plaster"],"linen":[4,Color(.85,.79,.68),Color.WHITE,"plaster"],"cloth":[5,Color.WHITE,Color.WHITE,"vinyl"],"board":[6,Color(.88,.87,.83),Color.WHITE,"plaster"],
}
const CHUNK := 5.
var pots := {}
var skins := {}
var shells := {}
static var grain: Array[Texture2D] = []

func _init() -> void:
	if grain.is_empty():
		grain = [speckle(false),speckle(true),cloudy()]

## 이음새 없는 잔무늬. rough 면 요철(법선)로 만든다.
static func speckle(rough: bool) -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = .035
	noise.fractal_octaves = 5
	var picture := noise.get_seamless_image(256,256,false,false,.2)
	picture.convert(Image.FORMAT_RGBA8)
	if rough:
		picture.bump_map_to_normal_map(5.)
	else:
		for y in range(256):
			for x in range(256):
				var shade := .9+picture.get_pixel(x,y).r*.2
				picture.set_pixel(x,y,Color(shade,shade,shade))
	picture.generate_mipmaps()
	return ImageTexture.create_from_image(picture)

## 0~1 을 고루 쓰는 잔무늬. stuff.gdshader 가 쓴다.
static func cloudy() -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.seed = 23
	noise.frequency = .02
	noise.fractal_octaves = 5
	var picture := noise.get_seamless_image(512,512)
	picture.generate_mipmaps()
	return ImageTexture.create_from_image(picture)

func skin(kind: String) -> Material:
	if not skins.has(kind) and STUFF.has(kind):
		var stuff := ShaderMaterial.new()
		stuff.shader = load("res://story/resort/stuff.gdshader")
		stuff.set_shader_parameter("kind",STUFF[kind][0])
		stuff.set_shader_parameter("base",STUFF[kind][1])
		stuff.set_shader_parameter("other",STUFF[kind][2])
		stuff.set_shader_parameter("grain",grain[2])
		skins[kind] = stuff
	if not skins.has(kind):
		var look: Array = SKIN[kind]
		var made := StandardMaterial3D.new()
		made.albedo_color = look[0]
		made.vertex_color_use_as_albedo = true
		made.vertex_color_is_srgb = true
		made.albedo_texture = grain[0]
		made.normal_enabled = true
		made.normal_texture = grain[1]
		made.normal_scale = look[2]
		made.uv1_triplanar = true
		made.uv1_world_triplanar = true
		made.uv1_scale = Vector3.ONE*(1.3 if kind!="vinyl" else 2.2)
		made.roughness = look[1]
		made.metallic = .7 if kind in ["steel","brass"] else 0.
		made.cull_mode = BaseMaterial3D.CULL_DISABLED
		skins[kind] = made
	return skins[kind]

func pot(kind: String,at: Vector3) -> SurfaceTool:
	var cell := Vector3i((at/CHUNK).floor())
	var key := [kind,cell]
	if not pots.has(key):
		var made := SurfaceTool.new()
		made.begin(Mesh.PRIMITIVE_TRIANGLES)
		pots[key] = made
	return pots[key]

## 부딪히는 면만 넣는다.
func wall(surface: String,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	if not shells.has(surface):
		shells[surface] = PackedVector3Array()
	shells[surface].append_array(PackedVector3Array([a,b,c,a,c,d]))

func surface_of(kind: String) -> String:
	return STUFF[kind][3] if STUFF.has(kind) else SKIN[kind][3]

func quad(kind: String,a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint := Color.WHITE,solid := true,home := Vector3.INF) -> void:
	var made := pot(kind,(a+c)*.5 if home==Vector3.INF else home)
	made.set_normal((c-a).cross(b-a).normalized())
	made.set_color(tint)
	for p in [a,b,c,a,c,d]:
		made.add_vertex(p)
	if solid:
		wall(surface_of(kind),a,b,c,d)

func corners(low: Vector3,high: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in range(8):
		out.append(Vector3(high.x if i&1 else low.x,high.y if i&2 else low.y,high.z if i&4 else low.z))
	return out

const SIDES := [[2,3,7,6],[4,5,1,0],[6,7,5,4],[3,2,0,1],[7,3,1,5],[2,6,4,0]]

func box(kind: String,low: Vector3,high: Vector3,tint := Color.WHITE,solid := true) -> void:
	var p := corners(low,high)
	for s: Array in SIDES:
		quad(kind,p[s[0]],p[s[1]],p[s[2]],p[s[3]],tint,solid,(low+high)*.5)

## 보이지 않는 막이
func block(surface: String,low: Vector3,high: Vector3) -> void:
	var p := corners(low,high)
	for s: Array in SIDES:
		wall(surface,p[s[0]],p[s[1]],p[s[2]],p[s[3]])

func show_mesh(mesh: Mesh,paint: Material,at := Transform3D.IDENTITY,shade := true) -> MeshInstance3D:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.material_override = paint
	shown.transform = at
	if not shade:
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shown)
	return shown

func pour_all() -> void:
	for key: Array in pots:
		show_mesh(pots[key].commit(),skin(key[0]))
	for surface: String in shells:
		var solid := StaticBody3D.new()
		solid.name = "Solid_"+surface
		solid.set_meta("surface",surface)
		var form := ConcavePolygonShape3D.new()
		form.backface_collision = true
		form.set_faces(shells[surface])
		var holder := CollisionShape3D.new()
		holder.shape = form
		solid.add_child(holder)
		add_child(solid)
	pots.clear()
	shells.clear()

func lamp(at: Vector3,reach: float,power: float,tint := Color(1.,.9,.76),shade := false) -> OmniLight3D:
	var made := OmniLight3D.new()
	made.position = at
	made.omni_range = reach
	made.light_energy = power
	made.light_color = tint
	made.shadow_enabled = shade
	made.shadow_bias = .04
	add_child(made)
	return made

func words(text: String,at: Transform3D,tall: float,ink := Color(.15,.15,.15)) -> Label3D:
	var made := Label3D.new()
	made.font = HareFonts.of(HareFonts.GOTHIC)
	made.text = text
	made.font_size = 96
	made.outline_size = 0
	made.pixel_size = tall/96.
	made.modulate = ink
	made.shaded = true
	made.double_sided = false
	made.transform = at
	add_child(made)
	return made
