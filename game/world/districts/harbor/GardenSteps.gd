extends "res://world/buildings/Structure.gd"
## N288에서 목조집 계단 왼쪽으로 갈라지는 산쪽 계단.
## 상단 연결은 미확인. 지형에 맞춰 단수와 참의 높이를 추정했다.
const FOOT := Vector3(92.81,29.735,-72.14)
const RIGHT := Vector3(.9805807,0,-.1961161)
const UPHILL := Vector3(-.1961161,0,-.9805807)
const COUNT := 14
const RISE := .19
const RUN := .24
const LENGTH := COUNT*RUN
const TOP := COUNT*RISE
const AREA := Rect2(91.,-76.7,2.65,4.85)
const WHITE := "d7d6cb"
var finish: Callable

static func floor_at(at: Vector2) -> float:
	var d := Vector3(at.x,0,at.y)-FOOT
	var along := d.dot(UPHILL)
	if absf(d.dot(RIGHT))>.405 or along<0. or along>LENGTH+.78:
		return -INF
	return FOOT.y+RISE*mini(floori(along/RUN)+1,COUNT)

static func blocked(at: Vector2) -> bool:
	var d := Vector3(at.x,0,at.y)-FOOT
	var across := d.dot(RIGHT)
	var along := d.dot(UPHILL)
	if along<-.07 or along>LENGTH+1.:
		return false
	return (across>.405 and across<.90) or (across<-.405 and across>-.79) or (along>LENGTH+.78 and absf(across)<=.405)

func part_material(tint: String) -> Material:
	return finish.call(tint)

func build(material_for: Callable) -> void:
	finish = material_for
	transform = Transform3D(Basis(RIGHT,Vector3.UP,-UPHILL),FOOT)
	var tubes := {}
	for i in COUNT:
		var h := RISE*(i+1)
		var z := -RUN*(i+.5)
		piece(Vector3(0,h-.48,z),Vector3(1.08,.96,RUN+.002),"817e74")
		piece(Vector3(0,h-.026,z+.117),Vector3(1.07,.05,.018),"9d9586")
	piece(Vector3(0,TOP-.4,-LENGTH-.48),Vector3(1.29,.8,.96),"817e74")
	# 서쪽 낮은 턱과 동쪽 석축 사이의 흰 손잡이.
	var slope := Basis(Vector3.RIGHT,Vector3.UP,Vector3(0,-RISE/RUN,1))
	piece(Vector3(-.585,TOP*.5-.38,-LENGTH*.5),Vector3(.15,1.22,LENGTH),"938e80",slope)
	piece(Vector3(-.585,TOP+.066,-LENGTH-.48),Vector3(.15,.31,.96),"938e80")
	piece(Vector3(.697,1.155,-2.27),Vector3(.32,3.24,4.42),"ridge_stone")
	piece(Vector3(.715,3.275,-2.27),Vector3(.29,1.,4.42),"b5b2a4")
	piece(Vector3(.715,3.81,-2.27),Vector3(.395,.079,4.49),"444d4c")
	# 윗참의 담은 대문 높이까지 한 단 더 올린다.
	piece(Vector3(.715,4.108,-3.52),Vector3(.29,.676,1.92),"b5b2a4")
	piece(Vector3(.715,4.48,-3.52),Vector3(.395,.079,1.98),"444d4c")
	# 나무문 뒤로 이어지는 흰 담과 돌축대.
	piece(Vector3(-.939,1.27,-1.99),Vector3(.32,2.98,2.74),"ridge_stone")
	piece(Vector3(-.939,3.12,-1.99),Vector3(.18,.76,2.74),"b5b2a4")
	piece(Vector3(-.939,3.54,-1.99),Vector3(.256,.08,2.79),"444d4c")
	piece(Vector3(-.77,TOP+.79,-3.36),Vector3(.4,1.74,.09),"58483d")
	for t: float in [.16,1.6,3.04]:
		var h := .9+t*RISE/RUN
		tube(tubes,Vector3(.46,h-.47,-t),.018,.94,WHITE)
		tube(tubes,Vector3(.46,h-.68,-t),.035,.08,"817e74")
	tube(tubes,Vector3(.46,.90+TOP*.5,-LENGTH*.5),.023,Vector2(TOP,LENGTH).length(),WHITE,0.,-atan2(LENGTH,TOP))
	tube(tubes,Vector3(.46,.90+TOP,-LENGTH-.36),.023,.73,WHITE,0.,PI*.5)
	tube(tubes,Vector3(.46,.45+TOP,-LENGTH-.69),.018,.9,WHITE)
	# 석축 모서리의 빗물관과 고정 띠.
	tube(tubes,Vector3(.768,2.13,-.004),.034,2.9,"c6b7a1")
	tube(tubes,Vector3(.768,.245,-.004),.019,.89,"686869")
	tube(tubes,Vector3(.768,.69,-.004),.039,.074,"875940")
	for h: float in [.78,1.46,2.69,3.51]:
		tube(tubes,Vector3(.768,h,-.004),.04,.028,"66584c")
	# 참을 둘러싼 담과 안쪽 나무문.
	piece(Vector3(0,TOP+.78,-4.42),Vector3(1.72,1.96,.18),"b5b2a4")
	piece(Vector3(0,TOP+1.78,-4.42),Vector3(1.78,.08,.29),"444d4c")
	for i in 8:
		piece(Vector3(-.62,TOP+.82,-3.405-.122*i),Vector3(.066,1.62,.118),"685447" if i%3 else "58483d")
	for h: float in [.19,1.42]:
		piece(Vector3(-.57,TOP+h,-3.84),Vector3(.047,.082,.97),"493c31")
	piece(Vector3(-.526,TOP+.87,-4.14),Vector3(.04,.19,.038),"444d4c")
	house_return(tubes)
	stone_patch()
	finish_tubes(tubes)
	finish_parts()

# 두 계단 사이의 석축은 목조집 쪽 여덟 단에 맞춰 꺾인다.
func house_return(tubes: Dictionary) -> void:
	const House := preload("res://world/districts/harbor/PortSteps.gd")
	var frame := transform.affine_inverse()*Transform3D(Basis(House.AXIS,Vector3.UP,House.OUT),House.BASE)
	piece(frame*Vector3(.865,1.25,-.81),Vector3(2.37,3.32,.64),"ridge_stone",frame.basis)
	piece(frame*Vector3(.865,3.41,-.81),Vector3(2.37,1.,.27),"b5b2a4",frame.basis)
	piece(frame*Vector3(.865,3.945,-.81),Vector3(2.39,.079,.37),"444d4c",frame.basis)
	# 턱에 고인 물이 계단 모서리를 따라 내려가는 홈과 노출 배관.
	var incline := Basis(Vector3(1,House.RISE/House.RUN,0),Vector3.UP,Vector3.BACK)
	piece(frame*Vector3(1.02,.83,-.422),Vector3(2.045,.134,.092),"938e80",frame.basis*incline)
	piece(frame*Vector3(-.177,.215,-.383),Vector3(.35,1.04,.256),"ridge_stone")
	piece(frame*Vector3(-.177,.746,-.383),Vector3(.35,.036,.265),"938e80")
	# 두 계단 사이의 흙 경사를 따라 홈을 올려 배관 밑을 받친다.
	var bed := Basis(Vector3.RIGHT,Vector3.UP,Vector3(0,-.84,1))
	piece(Vector3(.902,.075,-.91),Vector3(.136,.34,.74),"817e74",bed)
	piece(Vector3(.907,.251,-.91),Vector3(.092,.014,.68),"393d39",bed)
	for i in 11:
		var along := .61+.06*i
		piece(Vector3(.907,.265+(along-.91)*.84,-along),Vector3(.099,.014,.013),"646661",bed)
	tube(tubes,Vector3(.898,.566,-.904),.016,.73,"8e744f")
	for h: float in [.27,.73,.916]:
		tube(tubes,Vector3(.898,h,-.904),.026,.046,"524f47")
	for h: float in [.74,.919]:
		tube(tubes,Vector3(.921,h,-.904),.021,.125,"7d827c",-PI*.5)
		tube(tubes,Vector3(.98,h-.021,-.904),.019,.066,"68716e")
		piece(Vector3(.936,h+.034,-.904),Vector3(.026,.013,.087),"828f96")

# N288 빗물관 앞에서 골목으로 비스듬히 이어지는 흰 줄눈 수선 자국.
# 도로 메시의 x=93 경계에서 동서 경사가 달라진다.
func paving_point(x: float,z: float) -> Vector3:
	var at := transform*Vector3(x,0,z)
	var grade := .1762 if at.x<93. else .1314
	at.y = 29.6749-(at.x-93.)*grade+(at.z+72.)*.0222
	return transform.affine_inverse()*at

func stone_patch() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2284
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .93
	surface.set_material(mat)
	var prev := PackedVector3Array()
	for row in 18:
		var z := -.015+row*.069
		var x := .704+.405*z+.025*sin(row*.9)
		var line := PackedVector3Array()
		for j in 11:
			var offset := (j-5)*.072+.018*(row%2)
			line.append(paving_point(x+offset+rng.randf_range(-.021,.021),z+rng.randf_range(-.018,.018)))
		if row>0:
			for j in 10:
				var worn := absf(j-4.5+.66*sin(row*1.36))+.69*maxi(0,row-13)+rng.randf_range(-.55,.55)
				if worn>4.7:
					continue
				var corners := [prev[j],prev[j+1],line[j+1],line[j]]
				var center: Vector3 = (corners[0]+corners[1]+corners[2]+corners[3])*.25
				var fade := smoothstep(.86,3.86,worn)
				var grout := Color("a79b8a").lerp(Color("27282a"),fade)
				var color := Color("705d4c").lerp(Color("444046"),rng.randf()).darkened(.45*fade)
				var ring := PackedVector3Array()
				for i in 4:
					var a: Vector3 = corners[i]
					var b: Vector3 = corners[(i+1)%4]
					surface.set_color(grout)
					for v: Vector3 in [center,a,b]:
						surface.add_vertex(v+Vector3.UP*.006)
					for f: float in [rng.randf_range(.09,.32),rng.randf_range(.68,.91)]:
						ring.append(center.lerp(a.lerp(b,f),rng.randf_range(.69,.94)))
				for i in 8:
					surface.set_color(color.lightened(.055))
					surface.add_vertex(center+Vector3.UP*.011)
					surface.set_color(color)
					surface.add_vertex(ring[i]+Vector3.UP*.007)
					surface.add_vertex(ring[(i+1)%8]+Vector3.UP*.007)
		prev = line
	surface.generate_normals()
	var patch := MeshInstance3D.new()
	patch.mesh = surface.commit()
	patch.visibility_range_end = 20.
	add_child(patch)
