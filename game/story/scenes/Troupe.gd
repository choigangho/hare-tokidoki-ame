class_name HareStoryTroupe extends HareStoryFilm
## 여러 사람이 말을 주고받는 장면의 틀. 인물을 cast() 로 세우면 자세, 눈 깜빡임, 입 모양을 매 순간 맞춘다.
## 대사는 say() 로 적는다. who 는 인물 이름과 같다.
var people := {}
var stage := HareStoryStage.new()

func cast(name_: String,at: Vector3,yaw: float,clip := "Idle_Loop",from := 0.) -> HareStoryActing:
	var one := HareStoryPerson.make(name_)
	add_child(one)
	var a := HareStoryActing.new(one)
	a.clips = [[-1.,clip,from,1.,.1]]
	a.path = [[0.,at,yaw]]
	people[name_] = a
	return a

func say(from: float,to: float,who: String,text: String) -> void:
	lines.append({"from":from,"to":to,"who":who,"text":text,"voice":""})

## 제자리에서 쉬는 자세의 벌린 다리를 모은다. at 은 서 있는 자리
func feet(a: HareStoryActing,from: float,at: Vector3,yaw: float,wide := .10) -> void:
	var turn := Basis(Vector3.UP,deg_to_rad(yaw))
	a.steps.l.append([from,at+turn*Vector3(wide,0,.02),yaw+7.])
	a.steps.r.append([from,at+turn*Vector3(-wide,0,-.02),yaw-7.])

func pose_all(t: float) -> void:
	var n := 0
	for name_: String in people:
		var a: HareStoryActing = people[name_]
		n += 1
		a.pose(t)
		var beat := fposmod(t+n*1.37,3.3+n*.41)
		a.person.face(speaking(name_,t),1. if beat<.10 else 0.)

func spot(name_: String,bone := "Head") -> Vector3:
	return (people[name_] as HareStoryActing).spot(bone)

static func fade(t: float,start: float,long: float) -> float:
	return HareStoryActing.ease_in((t-start)/long)

## 벗어 놓은 신 한 켤레. 인물이 신은 것을 그대로 떼어 온다. 코가 +Z 쪽
func shoes_of(who: String,at: Vector3,yaw := 0.) -> Node3D:
	var pair := Node3D.new()
	var one := HareStoryPerson.make(who)
	for i in one.body.mesh.get_surface_count():
		if not (one.body.mesh as ArrayMesh).surface_get_name(i) in ["shoe","sole"]:
			continue
		var mesh := ArrayMesh.new()
		var data := one.body.mesh.surface_get_arrays(i)
		# 발목은 떼고 신만 남긴다.
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var low := PackedInt32Array()
		for k in range(0,order.size(),3):
			if maxf(points[order[k]].y,maxf(points[order[k+1]].y,points[order[k+2]].y))<.098:
				low.append_array([order[k],order[k+1],order[k+2]])
		data[Mesh.ARRAY_INDEX] = low
		data[Mesh.ARRAY_BONES] = null
		data[Mesh.ARRAY_WEIGHTS] = null
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = one.body.get_surface_override_material(i)
		pair.add_child(node)
	var s: float = HareStoryPerson.LOOKS[who].tall
	pair.transform = Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)).scaled(Vector3.ONE*s),at)
	one.free()
	stage.add_child(pair)
	return pair

## 한 짝만. 원점은 발목 아래 바닥이다.
func shoe_of(who: String) -> Node3D:
	var one := shoes_of(who,Vector3.ZERO)
	for part: MeshInstance3D in one.get_children():
		var data := (part.mesh as ArrayMesh).surface_get_arrays(0)
		var v: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for k in range(0,index.size(),3):
			if v[index[k]].x>0.:
				kept.append_array([index[k],index[k+1],index[k+2]])
		for k in v.size():
			v[k].x -= .09
		data[Mesh.ARRAY_VERTEX] = v
		data[Mesh.ARRAY_INDEX] = kept
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		part.mesh = mesh
	return one
