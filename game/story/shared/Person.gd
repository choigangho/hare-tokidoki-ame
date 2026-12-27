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
