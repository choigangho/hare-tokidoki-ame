class_name HareStoryCar extends "res://world/roads/CityCar.gd"
## 주인공의 차. 상표 없는 네 문 승용차이고 트렁크가 실제로 열린다. 앞은 -Z, 원점은 바닥 가운데다.
## 4.40 x 1.69 x 1.44 m. 짐칸 안쪽 폭 1.16, 길이 1.06, 바닥 높이 .40, 턱 높이 .66
## wreck() 사람을 친 뒤의 모습. furnish() 창을 뚫고 차 안을 넣는다. open_trunk(0~1) 뚜껑, lights(앞, 뒤, 깜빡이) 등, solid() 충돌 모양
const LINE := {
	# 앞뒤 자리마다의 가운데 높이, 아래 끝, 폭의 절반
	"top":[[-2.20,.63],[-2.17,.71],[-2.08,.775],[-1.90,.82],[-1.50,.885],[-1.12,.935],[-.98,.965],[-.60,1.185],[-.30,1.345],[-.05,1.415],[.30,1.44],[.70,1.418],[.98,1.345],[1.25,1.175],[1.50,1.02],[1.60,.995],[1.85,.985],[2.08,.965],[2.15,.93],[2.18,.82],[2.20,.70]],
	"low":[[-2.20,.44],[-2.16,.27],[-2.05,.215],[-1.80,.20],[1.80,.21],[2.08,.25],[2.17,.32],[2.20,.50]],
	"half":[[-2.20,.46],[-2.17,.60],[-2.10,.705],[-1.95,.775],[-1.70,.822],[-1.20,.842],[.0,.845],[1.30,.842],[1.75,.822],[2.00,.785],[2.12,.735],[2.17,.67],[2.20,.52]],
}
const HINGE := Vector3(0,1.005,1.50)
const BOOT := AABB(Vector3(-.58,.40,1.03),Vector3(1.16,.50,1.06))
var lid := Node3D.new()
var skins: Array[ShaderMaterial] = []
var room: HareStoryCabin
var pane: MeshInstance3D

func _init() -> void:
	make("sedan",Color("23282d"))

func make(_kind: String,paint: Color) -> void:
	for part in [1,2,3]:
		var skin := ShaderMaterial.new()
		skin.shader = preload("res://shaders/CarSkin.gdshader")
		var values := {"paint":paint,"part":part,"body":Vector4(2.20,2.20,.955,1.375),"cuts":Vector4(-.72,.12,.88,1.13),"screen":Vector3(1.55,.66,.50),
			"axle":Vector4(-1.32,1.28,.305,.352),"lamp":Vector4(.60,.68,.165,.062),"grille":Vector3(.655,.735,.36),"plate":Color("d9d9d0"),
			"tail":Vector4(.665,.815,.125,.075),"lid":Vector4(1.505,.665,.60,.525)}
		for key: String in values:
			skin.set_shader_parameter(key,values[key])
		var shell := MeshInstance3D.new()
		shell.mesh = hull(part)
		shell.material_override = skin
		skins.append(skin)
		if part==1:
			add_child(shell)
		else:
			skin.set_shader_parameter("shift",HINGE)
			lid.add_child(shell)
	lid.position = HINGE
	lid.name = "Trunk"
	add_child(lid)
	var rubber := flat(Color("141414"),.85)
	var trim := flat(Color("131414"),.6)
	var alloy := flat(Color("7f8381"),.35)
	alloy.metallic = .6
	var coat := flat(paint,.3)
	coat.metallic = .3
	for side: float in [-1.,1.]:
		for z: float in [-1.32,1.28]:
			tyre(Vector3(side*.745,.305,z),side,.305,rubber,alloy)
		mirror(Vector3(side*.885,1.00,-.52),side,coat,trim)
	# 바닥판과 바퀴 안쪽
	block(Vector3(0,.33,-.55),Vector3(1.20,.24,3.0),trim)
	block(Vector3(0,.30,1.55),Vector3(1.16,.18,1.0),trim)
	# 짐칸: 바닥 깔개, 옆벽, 뒷좌석 등판, 문턱
	var felt := cloth(Color("1f2022"))
	var c := BOOT.get_center()
	var s := BOOT.size
	block(Vector3(0,.39,c.z),Vector3(s.x+.06,.02,s.z+.06),felt)
	for side: float in [-1.,1.]:
		block(Vector3(side*(s.x*.5+.012),.64,c.z),Vector3(.024,.50,s.z),felt)
	block(Vector3(0,.66,BOOT.position.z-.012),Vector3(s.x,.54,.024),felt)
	block(Vector3(0,.52,BOOT.end.z+.012),Vector3(s.x,.26,.024),felt)
	block(Vector3(0,.652,BOOT.end.z+.030),Vector3(1.05,.014,.10),trim)
	# 뚜껑 안쪽 손잡이와 걸쇠
	for part: Array in [[Vector3(.22,-.07,.60),Vector3(.10,.018,.03)],[Vector3(0,-.30,.655),Vector3(.05,.05,.03)]]:
		var bit := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[1]
		bit.mesh = box
		bit.material_override = trim
		bit.position = part[0]
		lid.add_child(bit)

func cloth(color: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://story/shared/Person.gdshader")
	for pair: Array in [["kind",3],["tone",color],["rough",.95]]:
		mat.set_shader_parameter(pair[0],pair[1])
	return mat

func open_trunk(k: float) -> void:
	lid.rotation.x = -k*1.25

func lights(front: float,back: float,blink: float) -> void:
	for skin in skins:
		skin.set_shader_parameter("shine",Vector3(front,back,blink))

## 차 안이 보이는 장면에서만 부른다.
func furnish() -> HareStoryCabin:
	for skin in skins:
		skin.set_shader_parameter("clear",1.)
	pane = MeshInstance3D.new()
	pane.mesh = hull(1)
	pane.scale = Vector3(.997,.999,.999)
	pane.material_override = ShaderMaterial.new()
	(pane.material_override as ShaderMaterial).shader = preload("res://story/shared/CarGlass.gdshader")
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	room = HareStoryCabin.new()
	add_child(room)
	return room

## 사람을 친 뒤: 왼쪽 앞이 찌그러지고 그쪽 앞등이 꺼지고 앞유리에 금이 간다. furnish() 를 쓸 때는 그 뒤에 부른다.
func wreck(much := 1.) -> void:
	for skin in skins:
		skin.set_shader_parameter("dent",much)
		skin.set_shader_parameter("crack",much)
	if pane:
		(pane.material_override as ShaderMaterial).set_shader_parameter("crack",much)

## 앞유리의 피. k 는 와이퍼가 움직인 정도(0 서 있음, 1 끝까지, 2 돌아옴). done 이면 이미 문질러 놓은 유리다. furnish() 뒤에 쓴다.
var blades: Array[Node3D] = []
func blood(much: float,k := 0.,done := false,run := 0.) -> void:
	if blades.is_empty():
		var rubber := flat(Color("0b0b0b"),.8)
		for x: float in [-.50,.10]:
			# 유리를 눕힌 면 위에서 돈다.
			var seat := Node3D.new()
			seat.position = Vector3(x,.955,-1.0)
			seat.rotation.x = -atan2(.68,.38)
			add_child(seat)
			var arm := Node3D.new()
			seat.add_child(arm)
			for part: Array in [[Vector3(.17,0,.022),Vector3(.34,.014,.010)],[Vector3(.33,0,.012),Vector3(.46,.010,.014)]]:
				var bit := MeshInstance3D.new()
				var box := BoxMesh.new()
				box.size = part[1]
				bit.mesh = box
				bit.material_override = rubber
				bit.position = part[0]
				arm.add_child(bit)
			blades.append(arm)
	var turn := .06+1.80*(1.-absf(1.-clampf(k,0.,2.)))
	for arm in blades:
		arm.rotation.z = turn
	var mat := pane.material_override as ShaderMaterial
	for pair: Array in [["blood",much],["smear",1. if done or k>=1. else 0.],["sweep",turn if k>0. else 0.],["run",run]]:
		mat.set_shader_parameter(pair[0],pair[1])

## 끌어내고 부딪힐 수 있게 충돌 모양을 단다. 짐칸은 비어 있다.
func solid() -> StaticBody3D:
	var hard := StaticBody3D.new()
	hard.name = "Solid"
	for part: Array in [[Vector3(0,.60,-.60),Vector3(1.66,.72,3.18)],[Vector3(0,1.20,.12),Vector3(1.16,.48,1.70)],[Vector3(0,.30,1.60),Vector3(1.64,.18,1.18)],
		[Vector3(-.71,.63,1.60),Vector3(.24,.60,1.16)],[Vector3(.71,.63,1.60),Vector3(.24,.60,1.16)],[Vector3(0,.52,2.14),Vector3(1.40,.28,.10)]]:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = part[1]
		shape.shape = box
		shape.position = part[0]
		hard.add_child(shape)
	add_child(hard)
	return hard

static func along(rows: Array,z: float) -> float:
	# 꺾인 선을 조금 넓게 고른다.
	var sum := 0.
	for k in range(-3,4):
		var at := clampf(z+k*.012,-2.2,2.2)
		var i := 0
		while i<rows.size()-2 and at>rows[i+1][0]:
			i += 1
		sum += lerpf(rows[i][1],rows[i+1][1],(at-rows[i][0])/(rows[i+1][0]-rows[i][0]))
	return sum/7.

static func section(z: float,many: int) -> PackedVector2Array:
	var h := along(LINE.top,z)
	var low := along(LINE.low,z)
	var w := along(LINE.half,z)
	var belt := minf(lerpf(.875,.950,clampf((z+1.2)/2.6,0.,1.)),h-.012-.10*smoothstep(1.95,2.2,absf(z)))
	belt = maxf(belt,low+.05)
	var up := h-belt
	var r := lerpf(w*.84,.555,smoothstep(.02,.40,up))
	var p: Array[Vector2] = [Vector2(w*.93,low),Vector2(w*.985,low+.35*minf(.25,belt-low)),Vector2(w,lerpf(low,belt,.55)),Vector2(w*.992,lerpf(low,belt,.88)),Vector2(w*.955,belt),
		Vector2(lerpf(w*.945,r,.48),belt+up*.50),Vector2(r,h-.02-.035*smoothstep(.0,.3,up)-.01),Vector2(r*.84,h-.014),Vector2(r*.45,h-.003),Vector2(0,h)]
	var out := PackedVector2Array()
	for k in many:
		var t := float(k)/(many-1)*(p.size()-1)
		var i := mini(int(t),p.size()-2)
		out.append(p[i].cubic_interpolate(p[i+1],p[maxi(i-1,0)],p[mini(i+2,p.size()-1)] if i+2<p.size() else Vector2(-p[i].x,p[i].y),t-i))
	return out

static func hull(part: int) -> ArrayMesh:
	const N := 46
	var zs := PackedFloat32Array()
	for k in 151:
		var t := k/75.-1.
		# 양 끝을 촘촘히
		zs.append(2.2*(t*.55+.45*sin(t*PI*.5))/(.55+.45))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 0
	for z in zs:
		if part>1 and z<1.42:
			continue
		var s := section(z,N)
		for k in N*2-1:
			var q := s[k] if k<N else Vector2(-s[2*N-2-k].x,s[2*N-2-k].y)
			st.add_vertex(Vector3(q.x,q.y,z)-(HINGE if part>1 else Vector3.ZERO))
		rows += 1
	var wide := N*2-1
	for i in rows-1:
		for k in wide-1:
			var a := i*wide+k
			for v: int in [a,a+wide,a+1,a+1,a+wide,a+wide+1]:
				st.add_index(v)
	# 앞뒤 끝을 막는다.
	for end: Array in [[0,1],[(rows-1)*wide,-1]]:
		if part>1 and end[1]==1:
			continue
		for k in range(1,wide-1):
			var tri := [end[0],end[0]+k,end[0]+k+1]
			if end[1]<0:
				tri = [end[0],end[0]+k+1,end[0]+k]
			for v: int in tri:
				st.add_index(v)
	st.generate_normals()
	var mesh := st.commit()
	if part==3:
		var data := mesh.surface_get_arrays(0)
		var v: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		for i in v.size():
			v[i] -= n[i]*.028
		data[Mesh.ARRAY_VERTEX] = v
		mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh
