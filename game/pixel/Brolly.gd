extends Object
## 손에 쥔 천우산 한 자루. 영상(Reel.gd)과 행인(Passers.gd)이 함께 쓴다. 원점은 손이 쥔 자리(s0 만큼 옮긴다), +y 가 꼭지 쪽이다.
## 펴진 것부터 접힌 것까지 열여섯 벌의 천은 한 번만 만들어 모두가 나누어 쓰고, 빛깔만 사람마다 다르다.

const FOLDS := 16
static var cloths := []

# 우산 천 한 벌. 살 여덟 사이의 천은 접힐수록 안으로 꺼지고, 반쯤 접히면 튤립처럼 배가 부르고, 다 접히면 살에 감겨 홀쭉해진다
static func canopy(tool: SurfaceTool,shut: float,inner: bool) -> void:
	var spot := func(i: int,s: float) -> Vector3:
		var a := TAU*i/32.+shut*shut*s*.9      # 감긴 천은 조금 비틀린다
		var sag := pow(absf(sin(TAU*i/8.)),.7) if i%4!=0 else 0.      # 살과 살 한가운데가 1
		var wide := lerpf(.62*s,.012+.050*sin(PI*pow(s,.75)*.86),shut)+.15*sin(PI*shut)*sin(PI*s*.80)*(1.-shut*.5)
		var down := lerpf(.27*pow(s,1.7),.80*s,smoothstep(0.,1.,shut))-.025*sag*s*(1.-shut)
		wide *= 1.-sag*s*lerpf(.04,.42,shut)
		return Vector3(cos(a)*wide,.88-down-(.004 if inner else 0.),sin(a)*wide)
	for i in 32: for j in 7:
		var q := [spot.call(i,j/7.),spot.call(i+1,j/7.),spot.call(i+1,(j+1)/7.),spot.call(i,(j+1)/7.)]
		var n: Vector3 = (q[2]-q[0]).cross(q[3]-q[1])
		n = n.normalized() if n.length()>.0000001 else Vector3.UP
		var mid: Vector3 = (q[0]+q[2])*.5
		if n.dot(Vector3(mid.x,.12,mid.z))<0.: n = -n
		if inner: n = -n
		var order := [0,1,2,0,2,3] if (q[2]-q[0]).cross(q[1]-q[0]).dot(n)>0. or (q[2]-q[0]).cross(q[3]-q[0]).dot(n)<0. else [0,2,1,0,3,2]
		for k: int in order:
			tool.set_normal(n)
			tool.set_tangent(Plane(Vector3(-mid.z,0,mid.x).normalized(),1.))
			tool.set_uv(Vector2((1. if inner else -1.)*(i+[0,1,1,0][k])/32.,(j+[0,0,1,1][k])/7.))
			tool.add_vertex(q[k])

static func cloth() -> Array:
	if cloths.is_empty():
		for n in FOLDS:
			var two := []
			for inner: bool in [false,true]:
				var tool := SurfaceTool.new()
				tool.begin(Mesh.PRIMITIVE_TRIANGLES)
				canopy(tool,n/(FOLDS-1.),inner)
				two.append(tool.commit())
			cloths.append(two)
	return cloths

## [우산, 접힌 단계 열여섯]. color 는 천의 빛깔, sky 는 하늘빛을 받는 정도. 만든 뒤 fold() 로 한 단계만 보이게 한다
static func make(town: Control,color: String,sky := 1.) -> Array:
	var all := Node3D.new()
	var steps := []
	var mats := []
	var c := Color(color).srgb_to_linear()
	for inner: bool in [false,true]:
		var mat: ShaderMaterial = town.skin("re_umi" if inner else "re_um").duplicate()
		mat.set_shader_parameter("shine",0.)
		mat.set_shader_parameter("tint",Vector3(c.r,c.g,c.b)*(1.5 if inner else 1.9))
		mat.set_shader_parameter("open_sky",sky)
		mats.append(mat)
	for two: Array in cloth():
		var one := Node3D.new()
		all.add_child(one)
		steps.append(one)
		for k in 2:
			var node := MeshInstance3D.new()
			node.mesh = two[k]
			node.material_override = mats[k]
			one.add_child(node)
	var wood: ShaderMaterial = town.skin("wg_dark").duplicate()      # 대와 손잡이는 밝은 나무라 어두운 옷 앞에서도 보인다
	wood.set_shader_parameter("tint",Vector3(2.6,1.9,1.35))
	# 대, 쥐는 자리의 굵은 나무, 구부러진 손잡이 [가운데, 크기]
	for part: Array in [[Vector3(0,.36,0),Vector3(.022,1.10,.022)],[Vector3(0,-.07,0),Vector3(.034,.24,.034)],[Vector3(0,-.20,-.016),Vector3(.034,.034,.064)],[Vector3(0,-.215,-.045),Vector3(.034,.034,.050)],[Vector3(0,-.175,-.074),Vector3(.034,.075,.032)]]:
		var bit := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[1]
		bit.mesh = box
		bit.position = part[0]
		bit.material_override = wood
		all.add_child(bit)
	return [all,steps]

## 표의 한 줄대로 접고 세운다. up 은 우산대가 보는 쪽, um 은 [접힌 정도, 길이의 배, 굵기의 배, 쥔 자리], grip 은 사람 앞에서 손의 자리(크기를 곱한 뒤).
## wind 는 접힌 정도를 뺀 세기를 받아 바람에 기우는 Basis 를 준다(Squall.gd 의 lean). 머리 위로 든 동안에만 바람을 마주한다
static func stand(one: Array,at: Vector3,heading: float,grip: Vector3,up: Vector3,um: Array,wind := Callable(),size_ := 1.) -> void:
	one[0].set_meta("open",1.-float(um[0]))      # 비(Squall.gd)가 읽는다
	for n in FOLDS: one[1][n].visible = n==roundi(um[0]*(FOLDS-1.))
	var turn := Basis(Vector3.UP,heading)
	up = up.normalized()
	var held: float = smoothstep(.75,1.,up.y)*(1.-um[0])
	var axis := Vector3.UP.cross(up)
	var lean := Basis(axis.normalized(),Vector3.UP.angle_to(up)) if axis.length()>.001 else Basis()
	var tip: Basis = wind.call(held) if wind.is_valid() else Basis()
	var pose := tip*turn*lean*Basis.from_scale(Vector3(um[2],um[1],um[2])*size_)
	one[0].transform = Transform3D(pose,at+turn*grip-pose*Vector3(0,um[3],0))
