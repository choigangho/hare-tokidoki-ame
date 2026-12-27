class_name HareForm extends Node3D
## 상자와 면을 재질마다 한 덩어리로 모아 그림과 충돌을 함께 만든다. 다 쌓은 뒤 pour() 를 한 번 부른다.
const TEXTURES := "res://assets/textures/"
## 재질: 그림, 한 장이 덮는 길이(m), 색, 거칠기, 밟는 소리
const KINDS := {
	"asphalt":["gen/p_asphalt_worn",2.4,Color(.62,.62,.64),.92,"concrete"],
	"gravel":["gen/gravel",1.6,Color(.62,.6,.57),.95,"dirt"],
	"block":["gen/p_block_stained",1.2,Color(.72,.73,.71),.9,"stone"],
	"rail":["gen/p_paint_metal",1.,Color(.78,.79,.78),.5,"metal"],
	"line":["gen/p_mortar_old",1.,Color(.92,.92,.9),.85,"concrete"],
	"post":["gen/p_wood_grey",.9,Color(.42,.33,.26),.8,"wood"],
	"beam":["gen/p_wood_grey",1.3,Color(.38,.29,.22),.85,"wood"],
	"plank":["gen/p_wood_fade",.8,Color(.5,.4,.31),.85,"wood"],
	"mud":["gen/p_juraku",1.4,Color(.52,.46,.37),.95,"plaster"],
	"earth":["cc0/Ground037/Ground037_1K-JPG",1.3,Color(.44,.34,.28),.97,"dirt"],
	"paper":["gen/p_shikkui",1.,Color(.46,.41,.32),.9,"plaster"],
	"bark":["gen/kusu_bark",.7,Color(.55,.45,.36),.95,"wood"],
	"iron":["gen/p_tin_rust",.8,Color(.4,.36,.33),.7,"metal"],
}
static var shelf := {}
static var black: ImageTexture
static var plain: ImageTexture
var kinds := KINDS
## 하늘빛이 닿지 않는 곳이면 참. 등불만 비춘다.
var dark := false
var layer := 1
var tools := {}
var solids := {}

static func picture(name_of: String,channel: String) -> Texture2D:
	for end: String in [".jpg",".png"]:
		var path := ProjectSettings.globalize_path(TEXTURES+name_of+"_"+channel+end)
		if FileAccess.file_exists(path):
			return HarePictures.file(path,channel!="Color")
	return null

## 이끼 낀 땅 그림에서 빛깔을 빼고 결만 남긴 속흙. 땅속 흙에는 이끼가 없다.
static func bare() -> ImageTexture:
	if not plain:
		var shot := Image.load_from_file(ProjectSettings.globalize_path(TEXTURES+"cc0/Ground037/Ground037_1K-JPG_Color.jpg"))
		shot.convert(Image.FORMAT_L8)
		shot.convert(Image.FORMAT_RGB8)
		shot.adjust_bcs(1.,1.35,1.)
		shot.generate_mipmaps()
		plain = ImageTexture.create_from_image(shot)
	return plain

static func night() -> ImageTexture:
	if not black:
		var dot := Image.create(4,4,false,Image.FORMAT_L8)
		black = ImageTexture.create_from_image(dot)
	return black

static func skin(row: Array,unlit: bool) -> StandardMaterial3D:
	var key := str(row)+str(unlit)
	if shelf.has(key):
		return shelf[key]
	var made := StandardMaterial3D.new()
	made.albedo_color = row[2]
	made.albedo_texture = picture(row[0],"Color") if row[0] is String else row[0]
	if row[0] is String and row[0].contains("Ground037"):
		made.albedo_texture = bare()
	var bumps := picture(row[0],"NormalGL") if row[0] is String else null
	if bumps:
		made.normal_enabled = true
		made.normal_texture = bumps
		made.normal_scale = 1.1
	made.uv1_triplanar = true
	made.uv1_world_triplanar = true
	made.uv1_scale = Vector3.ONE/float(row[1])
	made.roughness = row[3]
	made.metallic_specular = .35
	if unlit:
		made.ao_enabled = true
		made.ao_texture = night()
		made.ao_light_affect = 0.
	shelf[key] = made
	return made

func paint(kind: String) -> Material:
	return skin(kinds[kind],dark)

func tool(kind: String,solid := true) -> SurfaceTool:
	var key := kind+("" if solid else "|")
	if not tools.has(key):
		var made := SurfaceTool.new()
		made.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[key] = made
	return tools[key]

func quad(kind: String,a: Vector3,b: Vector3,c: Vector3,d: Vector3,solid := true) -> void:
	var made := tool(kind,solid)
	var facing := (c-a).cross(b-a).normalized()
	for p: Vector3 in [a,b,c,a,c,d]:
		made.set_normal(facing)
		made.add_vertex(p)

func box(kind: String,low: Vector3,high: Vector3,solid := true) -> void:
	slab(kind,Transform3D(Basis.IDENTITY,(low+high)*.5),high-low,solid)

## 기울어진 상자
func slab(kind: String,at: Transform3D,size: Vector3,solid := true) -> void:
	var half := size*.5
	var p := func(x: float,y: float,z: float) -> Vector3:
		return at*Vector3(x*half.x,y*half.y,z*half.z)
	quad(kind,p.call(-1,1,-1),p.call(1,1,-1),p.call(1,1,1),p.call(-1,1,1),solid)
	quad(kind,p.call(-1,-1,1),p.call(1,-1,1),p.call(1,-1,-1),p.call(-1,-1,-1),solid)
	quad(kind,p.call(-1,1,1),p.call(1,1,1),p.call(1,-1,1),p.call(-1,-1,1),solid)
	quad(kind,p.call(1,1,-1),p.call(-1,1,-1),p.call(-1,-1,-1),p.call(1,-1,-1),solid)
	quad(kind,p.call(1,1,1),p.call(1,1,-1),p.call(1,-1,-1),p.call(1,-1,1),solid)
	quad(kind,p.call(-1,1,-1),p.call(-1,1,1),p.call(-1,-1,1),p.call(-1,-1,-1),solid)

## 두 점을 잇는 각재
func stick(kind: String,a: Vector3,b: Vector3,wide: float,high: float,solid := true) -> void:
	var z := (b-a).normalized()
	var x := Vector3.UP.cross(z).normalized() if absf(z.y)<.98 else Vector3.RIGHT
	slab(kind,Transform3D(Basis(x,z.cross(x),z),(a+b)*.5),Vector3(wide,high,a.distance_to(b)),solid)

## 굽은 줄기나 뿌리
func root(kind: String,line: PackedVector3Array,thick: PackedFloat32Array,solid := true) -> void:
	var made := tool(kind,solid)
	var rings: Array[PackedVector3Array] = []
	for i in range(line.size()):
		var along := (line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
		var x := along.cross(Vector3(.31,.2,.93)).normalized()
		var z := along.cross(x)
		var ring := PackedVector3Array()
		for k in range(9):
			ring.append(line[i]+(x*cos(k*TAU/8.)+z*sin(k*TAU/8.))*thick[i])
		rings.append(ring)
	for i in range(line.size()-1):
		for k in range(8):
			var four := [rings[i][k],rings[i][k+1],rings[i+1][k+1],rings[i+1][k]]
			for c: int in [0,1,2,0,2,3]:
				made.set_normal((four[c]-line[i+(1 if c>1 else 0)]).normalized())
				made.add_vertex(four[c])

func pour() -> void:
	for key: String in tools:
		var kind := key.trim_suffix("|")
		var shown := MeshInstance3D.new()
		shown.mesh = (tools[key] as SurfaceTool).commit()
		shown.material_override = paint(kind)
		shown.layers = layer
		add_child(shown)
		if key.ends_with("|"):
			continue
		solids[kind] = body_of(shown.mesh.get_faces(),kinds[kind][4])
		add_child(solids[kind])
	tools.clear()

static func body_of(faces: PackedVector3Array,surface: String) -> StaticBody3D:
	var solid := StaticBody3D.new()
	solid.set_meta("surface",surface)
	var hull := ConcavePolygonShape3D.new()
	hull.backface_collision = true
	hull.set_faces(faces)
	var holder := CollisionShape3D.new()
	holder.shape = hull
	solid.add_child(holder)
	return solid
