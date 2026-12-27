class_name HareStoryPerson extends Node3D
## 새 게임의 인물 하나. tools/story/people/make.py 가 빚은 몸에 옷감과 살 재질을 입히고 UAL 동작을 붙인다.
## 뼈 이름은 UAL1_Standard.glb 와 같다. 앞은 +Z, 원점은 두 발 사이 바닥이다.
const FOLDER := "res://assets/characters/story/"
const MOVES := "res://assets/characters/body/UAL1_Standard.glb"
## 재질마다 [종류, 빛깔, 거칠기, 올 굵기, 도드라짐, 낡음]
const LOOKS := {
	"stranger":{"mud":1.,"head":1.09,"tall":.945,"skin":Color("9c705a"),"beard":1.,"hair":Color("1d1a19"),
		"jacket":[1,Color("5d5946"),.82,.0016,.9,1.],"shirt":[1,Color("3a3f47"),.85,.0010,.6,.7],"trousers":[1,Color("2b2c2f"),.86,.0012,.8,.7],"shoe":[2,Color("0d0c0c"),.42,.001,.5,1.],"sole":[2,Color("17130f"),.8,.001,.5,1.]},
	"husband":{"head":1.09,"tall":.965,"skin":Color("ac7f66"),"beard":.32,"hair":Color("0f0d0d"),
		"jacket":[1,Color("15181f"),.74,.0008,.55,.1],"shirt":[1,Color("b9bcc0"),.72,.0006,.45,.1],"tie":[1,Color("30222a"),.5,.0009,.2,0.],"trousers":[1,Color("15181f"),.74,.0008,.55,.1],"shoe":[2,Color("0b0a0a"),.26,.001,.3,.2],"sole":[2,Color("0d0c0b"),.7,.001,.3,.2]},
	"mother":{"head":1.12,"tall":.875,"skin":Color("b88a72"),"beard":0.,"hair":Color("1c1413"),
		"jacket":[1,Color("c9b79a"),.85,.0022,1.,.1],"trousers":[1,Color("55677c"),.8,.001,.5,.1],"shoe":[2,Color("3a2a20"),.5,.001,.3,.2],"sole":[2,Color("2a2018"),.8,.001,.3,.2]},
	"child":{"head":1.42,"tall":.66,"skin":Color("bb8c74"),"beard":0.,"hair":Color("17110f"),
		"jacket":[1,Color("b8863a"),.85,.002,1.,.1],"trousers":[1,Color("7d3f3c"),.8,.001,.5,.1],"shoe":[2,Color("b8b4aa"),.6,.001,.3,.3],"sole":[2,Color("d0ccc0"),.8,.001,.3,.2]},
	"father":{"head":1.09,"tall":.965,"skin":Color("ac7f66"),"beard":.32,"hair":Color("0f0d0d"),
		"jacket":[1,Color("3f5a52"),.80,.0012,.7,.1],"shirt":[1,Color("c9c4b6"),.80,.0010,.5,.1],"trousers":[1,Color("8a7a60"),.84,.0012,.7,.1],"shoe":[2,Color("3d2c20"),.5,.001,.4,.3],"sole":[2,Color("1b1714"),.8,.001,.3,.2]},
	"boss":{"head":1.10,"tall":.935,"skin":Color("b08870"),"beard":.05,"hair":Color("b9b6b0"),
		"jacket":[1,Color("b3a88f"),.80,.0014,.8,.1],"shirt":[1,Color("d8d5cc"),.74,.0007,.45,.1],"tie":[1,Color("4a2f2c"),.5,.0009,.2,0.],"trousers":[1,Color("a3987f"),.80,.0014,.8,.1],"shoe":[2,Color("4a3222"),.28,.001,.3,.2],"sole":[2,Color("14100d"),.7,.001,.3,.2]},
	"staff":{"head":1.10,"tall":.950,"skin":Color("b98d75"),"beard":.1,"hair":Color("16110f"),
		"jacket":[1,Color("274a50"),.72,.0008,.5,.05],"shirt":[1,Color("dfdeda"),.72,.0006,.45,.05],"tie":[1,Color("a98a4a"),.5,.0009,.2,0.],"trousers":[1,Color("1a1d21"),.74,.0008,.5,.05],"shoe":[2,Color("0b0a0a"),.26,.001,.3,.1],"sole":[2,Color("0d0c0b"),.7,.001,.3,.2]},
	"kacho":{"head":1.09,"tall":.965,"skin":Color("b39a88"),"beard":.05,"hair":Color("100e0e"),
		"jacket":[1,Color("5c5f63"),.76,.0008,.5,.05],"shirt":[1,Color("dddddc"),.72,.0006,.45,.05],"tie":[1,Color("1d3a2c"),.5,.0009,.2,0.],"trousers":[1,Color("54575b"),.76,.0008,.5,.05],"shoe":[2,Color("0b0a0a"),.24,.001,.3,.1],"sole":[2,Color("0d0c0b"),.7,.001,.3,.2]},
	"bucho":{"head":1.10,"tall":.940,"skin":Color("b97862"),"beard":.25,"hair":Color("2a2624"),
		"jacket":[1,Color("5a4331"),.80,.0012,.6,.2],"shirt":[1,Color("d9d3c2"),.74,.0007,.45,.1],"tie":[1,Color("7a3a24"),.5,.0009,.2,0.],"trousers":[1,Color("4f3b2c"),.80,.0012,.6,.2],"shoe":[2,Color("23150e"),.34,.001,.3,.3],"sole":[2,Color("0d0c0b"),.7,.001,.3,.2]},
	"clerk":{"head":1.12,"tall":.885,"skin":Color("bd9079"),"beard":0.,"hair":Color("211613"),
		"jacket":[1,Color("9fb9c9"),.85,.0020,1.,.05],"trousers":[1,Color("1f2a44"),.8,.001,.5,.05],"shoe":[2,Color("151416"),.4,.001,.3,.1],"sole":[2,Color("1a1816"),.8,.001,.3,.2]},
	"officer":{"head":1.09,"tall":.970,"skin":Color("a87a60"),"beard":.4,"hair":Color("141110"),"cap":Color("171d2b"),
		"jacket":[1,Color("1d2638"),.70,.0010,.5,.2],"shirt":[1,Color("8fa6bd"),.76,.0008,.45,.1],"trousers":[1,Color("1b2232"),.76,.0010,.6,.2],"shoe":[2,Color("0b0b0c"),.34,.001,.3,.2],"sole":[2,Color("0d0c0b"),.7,.001,.3,.2]},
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
	for shown: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		shown.extra_cull_margin = 2.
		if shown.mesh.get_blend_shape_count()>0:
			visage = shown
		else:
			body = shown
		shown.mesh = marked(shown.mesh)
		for i in shown.mesh.get_surface_count():
			var part: String = (shown.mesh as ArrayMesh).surface_get_name(i)
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://story/shared/Person.gdshader")
			if part in ["skin","lid","face"]:
				set_all(mat,[0,look.skin,.52,.001,1.,0.])
				mat.set_shader_parameter("beard",look.beard)
			elif part=="hair":
				set_all(mat,[3,look.hair,.68,.001,1.,0.])
			elif part=="eye":
				set_all(mat,[4,Color.WHITE,.1,.001,1.,0.])
			else:
				set_all(mat,look[part])
			mat.set_shader_parameter("mud",look.get("mud",0.))
			shown.set_surface_override_material(i,mat)
			materials[part] = mat
	nails(materials["skin"],look.get("mud",0.))
	bones_size(look.get("head",1.10))
	if look.has("cap"):
		wear_cap(look.cap)
	if not moves:
		var source := open(MOVES)
		moves = (source.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer).get_animation_library("").duplicate()
		source.free()
	player = AnimationPlayer.new()
	scene.add_child(player)
	player.add_animation_library("",moves)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

func nails(mat: ShaderMaterial,grime: float) -> void:
	var tips := PackedVector3Array()
	var ways := PackedVector3Array()
	for side: String in ["l","r"]:
		for one: String in ["index","middle","ring","pinky","thumb"]:
			var tip := skeleton.get_bone_global_rest(skeleton.find_bone("%s_04_leaf_%s" % [one,side])).origin
			var root := skeleton.get_bone_global_rest(skeleton.find_bone("%s_03_%s" % [one,side])).origin
			tips.append(tip)
			ways.append((tip-root).normalized())
	mat.set_shader_parameter("tips",tips)
	mat.set_shader_parameter("ways",ways)
	mat.set_shader_parameter("grime",grime)

# 표장 없는 챙 모자
func wear_cap(cloth: Color) -> void:
	var on := BoneAttachment3D.new()
	on.bone_name = "Head"
	skeleton.add_child(on)
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone("Head"))
	var hat := Node3D.new()
	hat.transform = rest.affine_inverse()*Transform3D(Basis(Vector3.RIGHT,-.10),Vector3(0,1.728,.004))
	on.add_child(hat)
	for part: Array in [[.092,.090,.045,.0,cloth,.75],[.108,.094,.024,.033,cloth,.75],[.100,.108,.012,.051,cloth,.75],[.0935,.0935,.014,-.012,Color(.02,.02,.025),.3]]:
		var ring := CylinderMesh.new()
		ring.top_radius = part[0]
		ring.bottom_radius = part[1]
		ring.height = part[2]
		ring.radial_segments = 28
		cap_part(hat,ring,Vector3(0,part[3],0),Vector3.ZERO,Vector3(.90,1.,1.10),part[4],part[5])
	var peak := CylinderMesh.new()
	peak.top_radius = .078
	peak.bottom_radius = .080
	peak.height = .005
	cap_part(hat,peak,Vector3(0,-.020,.066),Vector3(.30,0,0),Vector3(.98,1.,.95),Color(.015,.015,.02),.25)

func cap_part(on: Node3D,mesh: Mesh,at: Vector3,turn: Vector3,size: Vector3,color: Color,rough: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation = turn
	node.scale = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	node.material_override = mat
	on.add_child(node)

# 있던 몸은 머리가 작은 여덟 등신이라 사람만큼 키운다.
func bones_size(much: float) -> void:
	skeleton.set_bone_pose_scale(skeleton.find_bone("Head"),Vector3.ONE*much)

# 처음 자세의 자리를 UV 와 UV2 에 적어 둔다. 재질이 이것으로 결을 그린다.
func marked(old: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for k in old.get_blend_shape_count():
		out.add_blend_shape((old as ArrayMesh).get_blend_shape_name(k))
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE if old.get_blend_shape_count()==0 else (old as ArrayMesh).blend_shape_mode
	for i in old.get_surface_count():
		var data := old.surface_get_arrays(i)
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var flat := PackedVector2Array()
		var deep := PackedVector2Array()
		flat.resize(points.size())
		deep.resize(points.size())
		for n in points.size():
			flat[n] = Vector2(points[n].x,points[n].y)
			deep[n] = Vector2(points[n].z,0.)
		data[Mesh.ARRAY_TEX_UV] = flat
		data[Mesh.ARRAY_TEX_UV2] = deep
		data[Mesh.ARRAY_TANGENT] = null
		var shapes := old.surface_get_blend_shape_arrays(i)
		for one: Array in shapes:
			one.resize(3)
			one[Mesh.ARRAY_TANGENT] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,shapes)
		out.surface_set_name(i,old.surface_get_material(i).resource_name)
	return out

func set_all(mat: ShaderMaterial,values: Array) -> void:
	var keys := ["kind","tone","rough","thread","relief","worn"]
	for i in keys.size():
		mat.set_shader_parameter(keys[i],values[i])

## 입(말하기 0~1)과 눈(감기 0~1)
func face(talk: float,blink: float) -> void:
	visage.set_blend_shape_value(0,talk)
	visage.set_blend_shape_value(1,blink)
