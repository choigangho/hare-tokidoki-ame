class_name HareStoryPerson extends Node3D
## 새 게임의 인물 하나. tools/story/people/cast.py 가 빚고 그린 몸에 UAL 동작을 붙인다.
## 뼈 이름은 UAL1_Standard.glb 와 같다. 앞은 +Z, 원점은 두 발 사이 바닥이다.
const FOLDER := "res://assets/characters/story/"
const MOVES := "res://assets/characters/body/UAL1_Standard.glb"
## 키(tall), 머리 크기(head), 머리카락 빛깔(hair), 묻은 흙(mud). 생김새와 옷 그림은 tools/story/people/cast.py 가 만든다.
const LOOKS := {
	"husband":{"tall":.985,"head":1.12,"hair":Color("16110f")},
	"father":{"tall":.985,"head":1.12,"hair":Color("16110f")},
	"mother":{"tall":.935,"head":1.20,"hair":Color("2b1a14")},
	"child":{"tall":.735,"head":1.52,"hair":Color("1d1512")},
	"boss":{"tall":.94,"head":1.17,"hair":Color("cfcac0")},
	"staff":{"tall":1.,"head":1.10,"hair":Color("120e0d")},
	"keeper":{"tall":.965,"head":1.14,"hair":Color("1d1817")},
	"officer":{"tall":.965,"head":1.13,"hair":Color("15110f")},
	"partner":{"tall":1.,"head":1.12,"hair":Color("2a1d17")},
	"kacho":{"tall":.985,"head":1.11,"hair":Color("0e0c0c")},
	"bucho":{"tall":.95,"head":1.15,"hair":Color("2b2521")},
	"clerk":{"tall":.93,"head":1.19,"hair":Color("402419")},
	"stranger":{"tall":.965,"head":1.13,"hair":Color("29231f"),"mud":.8},
	# 리조트의 손님(tools/story/people/guests.py)
	"father_swim":{"tall":.985,"head":1.12,"hair":Color("16110f")},
	"guest_girl":{"tall":.7,"head":1.54,"hair":Color("3a241a")},
	"village_girl":{"tall":.70,"head":1.52,"hair":Color("15100e")},
	"guest_swim_man":{"tall":1.,"head":1.11,"hair":Color("241a15")},
	"guest_swim_man2":{"tall":.96,"head":1.13,"hair":Color("4a4540")},
	"guest_swim_woman":{"tall":.94,"head":1.17,"hair":Color("33201a")},
	"guest_swim_woman2":{"tall":.92,"head":1.18,"hair":Color("54423a")},
	"guest_drunk":{"tall":.95,"head":1.14,"hair":Color("1a1613")},
	"guest_judge":{"tall":.98,"head":1.13,"hair":Color("8d8a84")},
	"guest_judge2":{"tall":.975,"head":1.12,"hair":Color("55504a")},
	"guest_reporter":{"tall":1.,"head":1.12,"hair":Color("3a2416")},
	"guest_lady":{"tall":.94,"head":1.18,"hair":Color("2b1c15")},
	"guest_lady2":{"tall":.92,"head":1.17,"hair":Color("6a5a4a")},
	"guest_lady3":{"tall":.97,"head":1.15,"hair":Color("120d0b")},
	"guest_oldman":{"tall":.92,"head":1.16,"hair":Color("cfccc4")},
	"guest_young":{"tall":.99,"head":1.12,"hair":Color("20140f")},
}
static var moves: AnimationLibrary
var who := ""
var skeleton: Skeleton3D
var player: AnimationPlayer
var body: MeshInstance3D
var visage: MeshInstance3D
var materials := {}

static func make(name_: String) -> HareStoryPerson:
	var one := HareStoryPerson.new()
	one.name = name_.capitalize()
	one.who = name_
	one.build()
	return one

static func open(path: String) -> Node:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(ProjectSettings.globalize_path(path),state)!=OK:
		push_error("[story] 모형을 읽지 못함: "+path)
		return Node3D.new()
	return document.generate_scene(state)

func build() -> void:
	var look: Dictionary = LOOKS[who]
	var scene := open(FOLDER+who+".glb")
	add_child(scene)
	skeleton = scene.find_children("*","Skeleton3D",true,false)[0]
	scale = Vector3.ONE*float(look.tall)
	var sheet := paint(who)
	for shown: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		shown.extra_cull_margin = 2.
		if shown.name.begins_with("Face"):
			visage = shown
		else:
			body = shown
		var named := ArrayMesh.new()
		for i in shown.mesh.get_surface_count():
			var part := shown.mesh.surface_get_material(i).resource_name
			named.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,shown.mesh.surface_get_arrays(i))
			named.surface_set_name(i,part)
		shown.mesh = named
		for i in named.get_surface_count():
			var part := named.surface_get_name(i)
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://story/shared/Person.gdshader")
			mat.set_shader_parameter("sheet",sheet[0])
			mat.set_shader_parameter("tone",sheet[1])
			# 0 살, 1 그린 옷, 2 신, 3 한 가지 빛깔, 4 얼굴
			var kind: int = {"skin":0,"face":4,"shoe":2,"sole":2,"jacket":1,"trousers":1}.get(part,3)
			mat.set_shader_parameter("kind",kind)
			mat.set_shader_parameter("rough",[.6,.9,.45,.75,.6][kind])
			if part=="hair":
				mat.set_shader_parameter("tone",look.hair)
			elif part.begins_with("c_"):
				mat.set_shader_parameter("tone",Color(part.substr(2)))
			mat.set_shader_parameter("mud",look.get("mud",0.))
			shown.set_surface_override_material(i,mat)
			materials[part] = mat
	bones_size(look.get("head",1.10))
	if not moves:
		var source := open(MOVES)
		moves = (source.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer).get_animation_library("").duplicate()
		source.free()
	player = AnimationPlayer.new()
	scene.add_child(player)
	player.add_animation_library("",moves)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

# 있던 몸은 머리가 작은 여덟 등신이라 사람만큼 키운다.
func bones_size(much: float) -> void:
	skeleton.set_bone_pose_scale(skeleton.find_bone("Head"),Vector3.ONE*much)

static var sheets := {}
## [그림, 살 빛깔]
static func paint(name_: String) -> Array:
	if not sheets.has(name_):
		var picture := Image.load_from_file(ProjectSettings.globalize_path(FOLDER+name_+".png"))
		var skin := Color(0,0,0)
		for i in 16:
			skin += picture.get_pixel(642+i%4,2+i/4)/16.
		picture.generate_mipmaps()
		sheets[name_] = [ImageTexture.create_from_image(picture),skin]
	return sheets[name_]

## 입(말하기 0~1)과 눈(감기 0~1)
func face(talk: float,blink: float) -> void:
	var mat: ShaderMaterial = materials.face
	mat.set_shader_parameter("talk",1. if talk>.13 else 0.)
	mat.set_shader_parameter("blink",1. if blink>.5 else 0.)

func set_every(key: String,value: Variant) -> void:
	for mat: ShaderMaterial in materials.values():
		mat.set_shader_parameter(key,value)

## 피가 묻을 데. 처음 자세(두 팔을 벌리고 선)의 자리와 넓이(m)
const WOUNDS := {
	"head":Vector4(.045,1.735,.075,.055),"temple":Vector4(-.070,1.70,.03,.050),"mouth":Vector4(.012,1.605,.10,.028),
	"chest":Vector4(-.04,1.28,.11,.15),"belly":Vector4(.05,1.04,.11,.16),"back":Vector4(.03,1.26,-.12,.17),
	"hand_l":Vector4(.86,1.43,-.06,.15),"hand_r":Vector4(-.86,1.43,-.06,.15),"cuff_l":Vector4(.70,1.43,-.06,.08),"cuff_r":Vector4(-.70,1.43,-.06,.08),
	"shoulder":Vector4(-.17,1.45,-.02,.12),"knees":Vector4(.09,.52,.07,.12)}

## 피를 묻힌다. bleed(["hand_l","hand_r","cuff_r"]) 처럼 여섯 군데까지. fresh 1 방금, 0 마른 피. 빈 목록이면 닦는다.
func bleed(where: Array,fresh := 1.,much := 1.) -> void:
	var spots: Array[Vector4] = []
	for one: Variant in where:
		var spot: Vector4 = WOUNDS[one] if one is String else one
		spots.append(Vector4(spot.x,spot.y,spot.z,spot.w*much))
	spots.resize(6)
	set_every("blood",spots)
	set_every("fresh",fresh)

## 시체의 살빛과 얼굴. shut 이면 눈을 감는다.
func die(shut := false) -> void:
	set_every("pale",1.)
	face(0.,1. if shut else 0.)
