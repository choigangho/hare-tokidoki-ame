class_name HareBridge extends "res://world/buildings/Shop.gd"
## 학교 쪽 길의 끝에서 상점길 쪽으로 +X, 상점길을 따라 내려가는 계단은 +Z.
## 실제 지도는 육교 중심선만 제공한다. 계단과 지주 위치는 양쪽 길의 높이에 맞춘 설계다.
const TOP := 9.58
const LOW := 3.46
const HALF := 1.10
const RISERS := 18
const RUN := 5.22
const REST := 1.60
const TURN := HALF+RUN
const END := TURN+REST+RUN
const PAINT := "78978d"
const SHADE := "496861"
const RIM := "d9d3bc"
const SLAB := "898782"
const DARK := "4f534e"
const CONCRETE := "b4ad9a"
var length := 0.0

var grain: Texture2D
var approach := PackedVector2Array()

func part_material(tint: String) -> Material:
	if grain and tint in [SLAB,CONCRETE,PAINT,SHADE]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/BridgeFinish.gdshader")
		mat.set_shader_parameter("grain",grain)
		mat.set_shader_parameter("bridge_inverse",global_transform.affine_inverse())
		mat.set_shader_parameter("corner",length)
		mat.set_shader_parameter("painted",tint in [PAINT,SHADE])
		mat.set_shader_parameter("tint",Color(tint))
		return mat
	return super.part_material(tint)

func build(record: Dictionary,surface: Texture2D) -> void:
	grain = surface
	var a: Array = record.pts[0]
	var b: Array = record.pts[-1]
	position = Vector3(a[0],0,-float(a[1]))
	var axis := Vector3(b[0],0,-float(b[1]))-position
	length = axis.length()
	axis = axis.normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	deck()
	stairs()
	handrail()
	details()
	finish_parts()

func fence(a: Vector3,b: Vector3) -> void:
	span(a+Vector3.UP*0.06,b+Vector3.UP*0.06,0.115,0.13,PAINT)
	span(a+Vector3.UP*1.13,b+Vector3.UP*1.13,0.068,0.058,RIM)
	span(a+Vector3.UP*0.25,b+Vector3.UP*0.25,0.042,0.041,PAINT)
	var intervals := ceili(a.distance_to(b)/1.52)
	for i in range(intervals*10+1):
		var p := a.lerp(b,float(i)/(intervals*10))
		if i%10 == 0:
			piece(p+Vector3.UP*0.565,Vector3(0.058,1.13,0.058),PAINT)
			piece(p+Vector3.UP*0.155,Vector3(0.09,0.06,0.09),SHADE)
		else:
			piece(p+Vector3.UP*0.68,Vector3(0.017,0.88,0.017),PAINT)

func pier(x: float,z: float,h: float) -> void:
	piece(Vector3(x,(h+2.0)/2,z),Vector3(0.46,h-2.0,0.46),PAINT)
	piece(Vector3(x,2.94,z),Vector3(0.72,1.78,0.72),CONCRETE)
	piece(Vector3(x,h-0.17,z),Vector3(0.55,0.34,2.28),SHADE)
	for side: float in [-1,1]:
		span(Vector3(x,h-1.14,z),Vector3(x,h-0.22,z+side*0.96),0.21,0.22,PAINT)

func deck() -> void:
	var far := length+HALF
	piece(Vector3((far+0.28)/2,TOP-0.112,0),Vector3(far-0.28,0.224,2.24),SLAB)
	for side: float in [-1,1]:
		var z := side*HALF
		var last := far if side < 0 else length-HALF
		fence(Vector3(0.60,TOP,z),Vector3(last,TOP,z))
		piece(Vector3(far/2+0.36,TOP-0.374,z*0.86),Vector3(far-0.72,0.48,0.105),PAINT)
		piece(Vector3(far/2+0.36,TOP-0.615,z*0.86),Vector3(far-0.72,0.048,0.28),SHADE)
		for j in range(1,20):
			piece(Vector3(1.50*j,TOP-0.37,z*0.92),Vector3(0.055,0.46,0.085),SHADE)
	fence(Vector3(far,TOP,-HALF),Vector3(far,TOP,HALF))
	for j in range(1,10):
		piece(Vector3(j*3,TOP+0.002,0),Vector3(0.022,0.005,2.07),DARK)
	# 학교 비탈의 잘린 면을 막고 양쪽 비탈과 맞닿는 교대.
	piece(Vector3(1.31,6.21,.88),Vector3(4.15,5.39,4.58),SLAB)
	piece(Vector3(2.77,8.81,.88),Vector3(1.47,.29,4.72),CONCRETE)
	# 기단은 비스듬한 기존 돌담의 뒤쪽을 채우며 선로 쪽에서 흙 아래가 보이지 않게 한다.
	piece(Vector3(4.03,4.50,.91),Vector3(2.42,1.38,4.01),SLAB,Basis(Vector3.UP,.146))
	piece(Vector3(4.04,5.18,.91),Vector3(2.49,.19,4.08),CONCRETE,Basis(Vector3.UP,.146))
	piece(Vector3(4.67,3.87,.73),Vector3(1.45,.84,4.21),DARK,Basis(Vector3.UP,.146))
	for sign_z: float in [-1.,1.]:
		var wing := .88+sign_z*2.22
		piece(Vector3(2.4,6.21,wing),Vector3(2.35,5.18,.31),CONCRETE)
		piece(Vector3(2.82,8.38,wing),Vector3(1.63,.77,.37),SLAB)
	for z: float in [-1.11,-.16,.79,1.74,2.69]:
		for y: float in [5.16,6.74,8.32]:
			piece(Vector3(3.392,y,z),Vector3(.022,.092,.092),DARK)
	for x: float in [14.45,length]:
		pier(x,0,TOP-0.635)

func stairs() -> void:
	var middle := (TOP+LOW)*0.5
	var rise := (TOP-LOW)/(2*RISERS)
	var tread := RUN/RISERS
	piece(Vector3(length,middle-0.12,TURN+REST/2),Vector3(2.22,0.24,REST),SLAB)
	var center := Vector3(length,middle-0.25,TURN+REST/2)
	piece(center,Vector3(2.24,0.35,0.46),SHADE)
	piece(Vector3(length,(middle+1.7)/2,center.z),Vector3(0.48,middle-2.25,0.48),PAINT)
	piece(Vector3(length,3.1,center.z),Vector3(0.68,1.56,0.68),CONCRETE)
	for flight in range(2):
		var z := HALF+flight*(RUN+REST)
		var high := TOP if flight == 0 else middle
		for i in range(RISERS):
			var h := high-(i+1)*rise
			var pos := Vector3(length,h,z+(i+0.5)*tread)
			piece(pos-Vector3.UP*0.10,Vector3(2.11,0.2,tread),SLAB)
			piece(pos+Vector3(0,0.002,0.113),Vector3(2.08,0.007,0.034),DARK)
		for side: float in [-1,1]:
			var x := length+side*HALF
			var a := Vector3(x,high,z)
			var b := Vector3(x,high-RISERS*rise,z+RUN)
			fence(a,b)
			span(a-Vector3.UP*0.17,b-Vector3.UP*0.17,0.14,0.42,PAINT)
			if flight == 0:
				fence(b,b+Vector3.BACK*REST)
				span(b-Vector3.UP*0.16,b+Vector3.BACK*REST-Vector3.UP*0.16,0.14,0.38,PAINT)

func step_height(z: float) -> float:
	var progress := clampf(z-HALF,0,RUN)+clampf(z-TURN-REST,0,RUN)
	return lerpf(TOP,LOW,progress/(RUN*2))

func floor_for(flat: Vector2, feet: float, ground: float) -> float:
	var local := to_local(Vector3(flat.x,0,flat.y))
	var x := local.x
	var z := local.z
	if absf(feet-TOP)<.6 and x> -1.6 and x<1.9 and absf(z)<1.94:
		var pt := Vector2(x,z)
		for i in range(0,approach.size(),2):
			var near := Geometry2D.get_closest_point_to_segment(pt,approach[i],approach[i+1])
			if pt.distance_squared_to(near)<.29*.29:
				return -INF
	if x < -0.2 or x > length+1.5 or z < -1.6 or z > END+0.2:
		return ground
	var on_deck := absf(z)<HALF-0.23 and x>=0.25 and x<=length+HALF-0.23
	var on_steps := absf(x-length)<HALF-0.23 and z>=0.8 and z<=END
	var upper := step_height(z) if on_steps else TOP
	if (on_deck or on_steps) and absf(feet-upper)<=0.30:
		return upper
	# 2층 길 바로 아래를 지나는 차도는 독립된 높이를 유지한다.
	if absf(x-length)<HALF+0.18 and z>HALF and z<END and step_height(z)-feet<2.25:
		return -INF
	if absf(z)<0.52 and (absf(x-14.45)<0.52 or absf(x-length)<0.52):
		return -INF
	if absf(x-length)<0.53 and absf(z-TURN-REST/2)<0.53:
		return -INF
	return ground

# 계단 안팎 손잡이의 꺾임과 난간 기둥의 위치를 같은 층계참 치수에서 구한다.
func grip_path(side: float) -> PackedVector3Array:
	var x := length+side*(HALF-.134)
	var z := -side*(HALF-.134)
	var mid := (TOP+LOW)*.5
	var path := PackedVector3Array([Vector3(.66,TOP+.66,z),Vector3(.66,TOP+.85,z),
		Vector3(x,TOP+.85,z),Vector3(x,TOP+.85,HALF),
		Vector3(x,mid+.85,TURN),Vector3(x,mid+.85,TURN+REST),
		Vector3(x,LOW+.85,END),Vector3(x,LOW+.85,END+.19),Vector3(x,LOW+.63,END+.19)])
	return path

func handrail() -> void:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("b5b8ad")
	steel.roughness = .38
	steel.metallic = .45
	var pipe := CylinderMesh.new()
	pipe.radial_segments = 12
	pipe.top_radius = .024
	pipe.bottom_radius = .024
	pipe.height = 1.
	var elbow := SphereMesh.new()
	elbow.radial_segments = 12
	elbow.rings = 6
	elbow.radius = .025
	elbow.height = .05
	var tubes: Array[Transform3D] = []
	var ends: Array[Transform3D] = []
	for side: float in [-1.,1.]:
		var path := grip_path(side)
		span(path[0],Vector3(.60,TOP+.66,-side*HALF),.041,.041,SHADE)
		span(path[-1],Vector3(length+side*HALF,LOW+.63,END),.041,.041,SHADE)
		for i in path.size():
			var at := path[i]
			ends.append(Transform3D(Basis.IDENTITY,at))
			if i==0:
				continue
			var start := path[i-1]
			var dir := start.direction_to(at)
			var axis := Basis.IDENTITY if absf(dir.y)>.999 else Basis(Vector3.UP.cross(dir).normalized(),Vector3.UP.angle_to(dir))
			tubes.append(Transform3D(axis*Basis.from_scale(Vector3(1,start.distance_to(at),1)),(start+at)*.5))
		for i in range(1,6):
			# 14 cm의 짧은 안쪽 코너는 첫 계단 위의 받침을 공유한다.
			if i==2 and side<0:
				continue
			var offset := Vector3(0,0,-side*.134) if i==1 else Vector3(side*.134,0,0)
			var line_a := path[i]
			var line_b := path[i+1]
			if i==1:
				line_a.x = .6
				line_b.x = length+side*HALF
			if i==2:
				line_a.z = -HALF
			var spans := maxi(1,ceili(line_a.distance_to(line_b)/1.52))
			for j in range(spans+1):
				if (i==1 and (j==0 or j==spans)) or (i==2 and j==0) or (i>=4 and j==0):
					continue
				var at := line_a.lerp(line_b,float(j)/spans)
				piece(at-Vector3.UP*.063,Vector3(.032,.127,.032),SHADE)
				span(at-Vector3.UP*.11,at-Vector3.UP*.11+offset,.04,.034,SHADE)
				piece(at-Vector3.UP*.11+offset,Vector3(.073,.095,.073),SHADE)
	for mesh: Mesh in [pipe,elbow]:
		var group := MultiMesh.new()
		group.mesh = mesh
		group.transform_format = MultiMesh.TRANSFORM_3D
		var items := tubes if mesh==pipe else ends
		group.instance_count = items.size()
		for i in items.size():
			group.set_instance_transform(i,items[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = group
		node.material_override = steel
		add_child(node)

func details() -> void:
	# 계단 시작과 끝의 마모된 밝은 가장자리, 층계참 금속 물끊기.
	for i in range(2):
		var z := HALF+i*(RUN+REST)
		var y := TOP-i*(TOP-LOW)*.5
		piece(Vector3(length,y+.004,z-.038),Vector3(2.07,.01,.069),"c8b77d")
		for j in RISERS:
			var level := y-(j+1)*(TOP-LOW)/(2*RISERS)
			var front := z+(j+1)*RUN/RISERS
			piece(Vector3(length,level-.012,front-.006),Vector3(2.08,.026,.014),RIM)
	# 도로에서 보이는 다리 이름은 마을의 가상 지명이다.
	load_type()
	for side: float in [-1.,1.]:
		piece(Vector3(21.42,TOP-.36,side*1.098),Vector3(3.43,.423,.074),SHADE)
		letter("朝 霧 歩 道 橋",Vector3(21.42,TOP-.36,side*1.139),.277,"f3efdc",0. if side>0 else PI)
		for x: float in [19.82,23.02]:
			for y: float in [TOP-.205,TOP-.515]:
				piece(Vector3(x,y,side*1.14),Vector3(.03,.03,.018),RIM)

func join_approach(rails: Array,road_end: Vector2) -> void:
	# 흰색 길가 난간과 녹색 도로 난간의 실제 끝점을 육교 입구에 연결한다.
	var start := Vector3(.60,TOP,-HALF)
	var bank := Vector3.INF
	for line: PackedVector3Array in rails:
		if line.is_empty():
			continue
		var end := to_local(line[-1])
		if end.distance_to(start)<bank.distance_to(start):
			bank = end
	var road := to_local(Vector3(road_end.x,9.53,road_end.y))
	if bank.distance_to(start)>2.1 or road.distance_to(Vector3(.6,TOP,HALF))>1.25:
		push_error("[town] 육교 입구 도로 난간 좌표 확인 필요")
		return
	var link := preload("res://world/buildings/Structure.gd").new()
	add_child(link)
	for anchor: Vector3 in [bank,road]:
		var target := Vector3(.60,TOP,signf(anchor.z)*HALF)
		approach.append(Vector2(anchor.x,anchor.z))
		approach.append(Vector2(target.x,target.z))
		var white := anchor.z<0
		var tint := "cecbb7" if white else "798e89"
		var height := .855 if white else 1.075
		link.span(anchor-Vector3.UP*.09,target-Vector3.UP*.09,.17,.30,"969285")
		for h: float in [height-.55,height-.28,height]:
			link.span(anchor+Vector3.UP*h,target+Vector3.UP*h,.044,.05,tint)
		if white:
			link.piece(anchor.lerp(target,.5)+Vector3.UP*.45,Vector3(.066,.88,.066),tint)
	link.finish_parts()
