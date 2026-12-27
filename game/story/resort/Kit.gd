class_name HareResortKit extends Node3D
## 리조트를 짓는 공용 도구. 면을 재질별로 모았다가 pour_all() 에서 눈에 보이는 것과 부딪히는 것을 함께 만든다.
## 불투명한 재질은 모두 low.gdshader 하나로 칠한다. SKIN 에 [색, 무늬(셰이더의 kind), 점의 진하기, 발소리·마찰 종류]로 적는다.
const SKIN := {
	"concrete":[Color(.52,.51,.48),0,.14,"concrete"],"plaster":[Color(.86,.83,.76),0,.05,"plaster"],"carpet":[Color(.36,.3,.27),0,.2,"vinyl"],
	"wood":[Color(.47,.33,.21),3,.06,"wood"],"stone":[Color(.6,.57,.52),1,.1,"stone"],"tile":[Color(.8,.8,.77),6,.04,"tile"],
	"grass":[Color(.24,.34,.15),9,.3,"dirt"],"asphalt":[Color(.2,.2,.21),9,.16,"concrete"],"sand":[Color(.78,.7,.55),9,.1,"dirt"],
	"steel":[Color(.6,.62,.63),0,.05,"metal"],"white":[Color(.9,.89,.86),0,.04,"plaster"],
	"brass":[Color(.72,.56,.3),0,.05,"metal"],"dark":[Color(.07,.07,.075),0,.1,"plastic"],"leaf":[Color(1,1,1),0,.16,"plaster"],"soil":[Color(.16,.11,.08),0,.3,"dirt"],"glaze":[Color(1,1,1),0,.03,"tile"],
	"vinyl":[Color(1,1,1),0,.07,"vinyl"],"mat":[Color(1,1,1),0,.1,"vinyl"],"plastic":[Color(1,1,1),0,.05,"plastic"],
	"rug":[Color(.1,.17,.25),2,.16,"vinyl"],"hallrug":[Color(.33,.13,.12),2,.16,"vinyl"],"marble":[Color(.8,.71,.58),1,.06,"tile"],"darkstone":[Color(.2,.18,.17),1,.1,"tile"],
	"veneer":[Color(.45,.27,.15),3,.06,"wood"],"terrazzo":[Color(.74,.68,.58),4,.05,"stone"],"paper":[Color.WHITE,5,.03,"plaster"],"linen":[Color(.85,.79,.68),5,.04,"plaster"],
	"cloth":[Color.WHITE,0,.12,"vinyl"],"board":[Color(.88,.87,.83),6,.05,"plaster"],
	"floor":[Color(.10,.47,.22),7,.06,"vinyl"],"ceiling":[Color(.80,.78,.71),6,.05,"plaster"],
}
## 무늬에 곁들이는 색
const SECOND := {"rug":Color(.55,.49,.36),"hallrug":Color(.62,.45,.29),"marble":Color(.5,.38,.27),"darkstone":Color(.42,.38,.33),"stone":Color(.42,.4,.36),"terrazzo":Color(.5,.36,.27),"floor":Color(.93,.47,.13)}
const CHUNK := 9.
var pots := {}
var skins := {}
var shells := {}
static var paints := {}
## 다음 장면은 뒤에서 다른 스레드가 짓는다. 나눠 쓰는 재질표는 한 번에 하나만 만진다.
static var paints_door := Mutex.new()

## 한 색으로 칠한 재질. 같은 색은 하나를 나눠 쓴다.
static func paint(tint: Color,glow := 0.,kind := 0,grit := .05,other := Color(.5,.5,.5)) -> ShaderMaterial:
	var key := [tint,glow,kind,grit,other]
	paints_door.lock()
	if not paints.has(key):
		var made := ShaderMaterial.new()
		made.shader = preload("res://story/resort/low.gdshader")
		made.set_shader_parameter("base",tint)
		made.set_shader_parameter("other",other)
		made.set_shader_parameter("kind",kind)
		made.set_shader_parameter("grit",grit)
		made.set_shader_parameter("glow",glow)
		paints[key] = made
	var out: ShaderMaterial = paints[key]
	paints_door.unlock()
	return out

## 비치는 유리. 색의 알파가 진하기다.
static func glass(tint: Color) -> StandardMaterial3D:
	paints_door.lock()
	if not paints.has(tint):
		var made := StandardMaterial3D.new()
		made.albedo_color = tint
		made.roughness = .3
		made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		made.cull_mode = BaseMaterial3D.CULL_DISABLED
		paints[tint] = made
	var out: StandardMaterial3D = paints[tint]
	paints_door.unlock()
	return out

func skin(kind: String) -> Material:
	if not skins.has(kind):
		var look: Array = SKIN[kind]
		skins[kind] = paint(look[0],0.,look[1],look[2],SECOND.get(kind,Color(.5,.5,.5)))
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
	return SKIN[kind][3]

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
