extends "res://world/buildings/Structure.gd"
## N288에서 목조집 계단 왼쪽으로 갈라지는 산쪽 계단.
## 상단 연결은 미확인. 지형에 맞춰 단수와 참의 높이를 추정했다.
const FOOT := Vector3(92.34,29.80,-72.28)
const RIGHT := Vector3(.6691306,0,-.7431448)
const UPHILL := Vector3(-.7431448,0,-.6691306)
const COUNT := 12
const RISE := .19
const RUN := .24
const LENGTH := COUNT*RUN
const TOP := COUNT*RISE
const AREA := Rect2(88.5,-76.25,5.05,4.73)
const WHITE := "d7d6cb"
var finish: Callable
var tread := ShaderMaterial.new()
var plaster := ShaderMaterial.new()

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
	if tint=="b5b2a4":
		return plaster
	return tread if tint=="tread" else finish.call(tint)

func build(material_for: Callable,rock: Texture2D,cement: Texture2D) -> void:
	finish = material_for
	plaster.shader = preload("res://shaders/Patina.gdshader")
	plaster.set_shader_parameter("grain",cement)
	plaster.set_shader_parameter("noise_tex",cement)
	plaster.set_shader_parameter("paint",Color("d0cec5"))
	plaster.set_shader_parameter("surface_type",1)
	plaster.set_shader_parameter("site_a",FOOT+Vector3.UP*2.39)
	tread.shader = preload("res://shaders/ForkTread.gdshader")
	tread.set_shader_parameter("rock",rock)
	tread.set_shader_parameter("cement",cement)
	transform = Transform3D(Basis(RIGHT,Vector3.UP,-UPHILL),FOOT)
	var tubes := {}
	for i in COUNT:
		var h := RISE*(i+1)
		var z := -RUN*(i+.5)
		piece(Vector3(0,h-.48,z),Vector3(1.08,.96,RUN+.002),"tread")
	piece(Vector3(0,TOP-.4,-LENGTH-.48),Vector3(1.29,.8,.96),"tread")
	# 서쪽 낮은 턱과 동쪽 석축 사이의 흰 손잡이.
	var slope := Basis(Vector3.RIGHT,Vector3.UP,Vector3(0,-RISE/RUN,1))
	piece(Vector3(-.585,TOP*.5-.38,-LENGTH*.5),Vector3(.15,1.22,LENGTH),"938e80",slope)
	piece(Vector3(-.585,TOP+.066,-LENGTH-.48),Vector3(.15,.31,.96),"938e80")
	# N288의 꺾인 돌담. 두 계단 사이의 모서리까지 두 면이 같은 높이로 만난다.
	var stone := preload("res://world/districts/harbor/ForkStone.gd").new()
	var corners := [Vector3(.575,0,-LENGTH-1.11),Vector3(.575,0,-1.06),
		Vector3(1.595,0,-.308),Vector3(3.678,0,.766)]
	for i in range(corners.size()-1):
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[i+1]
		var axis := (b-a).normalized()
		var out := axis.cross(Vector3.UP)
		var basis_wall := Basis(axis,Vector3.UP,out)
		var mid := (a+b)*.5
		var width := a.distance_to(b)
		if i==2:
			# 목조집 쪽은 참 높이에서 돌담이 끝난다.
			piece(mid-out*.154+Vector3.UP*.44,Vector3(width+.014,1.78,.306),"817e74",basis_wall)
			stone.face(a,b,1.33)
			piece(mid-out*.15+Vector3.UP*1.36,Vector3(width+.014,.067,.364),"938e80",basis_wall)
			continue
		piece(mid-out*.154+Vector3.UP*.97,Vector3(width+.014,2.84,.306),"817e74",basis_wall)
		stone.face(a,b,2.39)
		piece(mid-out*.17+Vector3.UP*2.703,Vector3(width+.032,.634,.288),"b5b2a4",basis_wall)
		piece(mid-out*.17+Vector3.UP*3.04,Vector3(width+.042,.068,.401),"444d4c",basis_wall)
		for j in ceili(width/.2):
			piece(a+axis*(j+.5)*width/ceili(width/.2)-out*.17+Vector3.UP*3.081,Vector3(.057,.049,.42),"646761",basis_wall)
	stone.finish(self,rock,cement)
	#  왼쪽은 낮은 화단이 보이도록 비워 둔다.
	piece(Vector3(-.831,TOP*.5-1.26,-LENGTH*.5),Vector3(.39,2.82,LENGTH),"817e74",slope)
	piece(Vector3(-.812,TOP*.5+.152,-LENGTH*.5),Vector3(.308,.058,LENGTH),"58483d",slope)
	piece(Vector3(-1.,TOP*.5+.16,-LENGTH*.5),Vector3(.081,.137,LENGTH),"938e80",slope)
	piece(Vector3(-.976,1.22,-.81),Vector3(.093,2.14,.101),"938e80")
	piece(Vector3(-.976,2.31,-.81),Vector3(.12,.055,.131),"444d4c")
	piece(Vector3(.529,-.36,-.536),Vector3(.105,1.11,1.078),"817e74",slope)
	piece(Vector3(1.115,-.437,-.079),Vector3(1.12,.441,1.57),"817e74")
	piece(Vector3(-.774,TOP+.49,-3.36),Vector3(.4,1.15,.09),"58483d")
	for t: float in [.16,1.46,2.72]:
		var h := .76+t*RISE/RUN
		tube(tubes,Vector3(.46,h-.37,-t),.018,.74,WHITE)
		tube(tubes,Vector3(.46,h-.68,-t),.035,.08,"817e74")
	tube(tubes,Vector3(.46,.76+TOP*.5,-LENGTH*.5),.023,Vector2(TOP,LENGTH).length(),WHITE,0.,-atan2(LENGTH,TOP))
	tube(tubes,Vector3(.46,.76+TOP,-LENGTH-.36),.023,.73,WHITE,0.,PI*.5)
	tube(tubes,Vector3(.46,.38+TOP,-LENGTH-.69),.018,.76,WHITE)
	# 석축 모서리의 빗물관과 고정 띠.
	tube(tubes,Vector3(1.382,1.515,-.37),.036,1.78,"e1d6b8")
	tube(tubes,Vector3(1.382,.204,-.37),.022,.84,"63646a")
	tube(tubes,Vector3(1.382,.626,-.37),.042,.057,"8a5743")
	for h: float in [.73,1.71,2.38]:
		tube(tubes,Vector3(1.382,h,-.37),.041,.024,"725548")
		span(Vector3(1.382,h,-.37),Vector3(1.44,h,-.56),.026,.026,"695849")
	# 참을 둘러싼 담과 안쪽 나무문.
	piece(Vector3(0,TOP+.54,-3.94),Vector3(1.72,1.5,.18),"b5b2a4")
	piece(Vector3(0,TOP+1.3,-3.94),Vector3(1.78,.08,.29),"444d4c")
	for i in 8:
		piece(Vector3(-.62,TOP+.82,-2.919-.122*i),Vector3(.066,1.62,.118),"685447" if i%3 else "58483d")
	for h: float in [.19,1.42]:
		piece(Vector3(-.57,TOP+h,-3.36),Vector3(.047,.082,.97),"493c31")
	piece(Vector3(-.526,TOP+.87,-3.66),Vector3(.04,.19,.038),"444d4c")
	house_return(tubes)
	stone_patch()
	finish_tubes(tubes)
	finish_parts()

# 두 계단 사이의 석축은 목조집 쪽 여덟 단에 맞춰 꺾인다.
func house_return(tubes: Dictionary) -> void:
	const House := preload("res://world/districts/harbor/PortSteps.gd")
	var frame := transform.affine_inverse()*Transform3D(Basis(House.AXIS,Vector3.UP,House.OUT),House.BASE)
	# 턱에 고인 물이 계단 모서리를 따라 내려가는 홈과 노출 배관.
	var incline := Basis(Vector3(1,House.RISE/House.RUN,0),Vector3.UP,Vector3.BACK)
	piece(frame*Vector3(1.02,.83,-.422),Vector3(2.045,.134,.092),"938e80",frame.basis*incline)
	tube(tubes,Vector3(1.595,.286,-.165),.017,.91,"8e744f")
	for h: float in [.18,.52,.705]:
		tube(tubes,Vector3(1.595,h,-.165),.026,.046,"524f47")
	for h: float in [.52,.705]:
		tube(tubes,Vector3(1.595,h,-.108),.021,.152,"7d827c",0.,PI*.5)
		tube(tubes,Vector3(1.595,h-.021,-.046),.019,.066,"68716e")
		piece(Vector3(1.595,h+.034,-.108),Vector3(.085,.013,.027),"828f96")

# N288 빗물관 앞에서 골목으로 비스듬히 이어지는 흰 줄눈 수선 자국.
# 도로 메시의 x=93 경계에서 동서 경사가 달라진다.
func paving_point(x: float,z: float) -> Vector3:
	var at := transform*Vector3(x,0,z)
	var grade := .1762 if at.x<93. else .1314
	at.y = 29.68-(at.x-93.)*grade+(at.z+72.)*.0222
	if at.z< -72.24:
		at.y = lerpf(at.y,29.659,clampf((-at.z-72.24)*.83,0.,1.))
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
	for row in 21:
		var z := -.78+row*.094
		var x := 1.12-.27*z+.025*sin(row*.9)
		var line := PackedVector3Array()
		for j in 17:
			var offset := (j-8)*.078+.018*(row%2)
			line.append(paving_point(x+offset+rng.randf_range(-.021,.021),z+rng.randf_range(-.018,.018)))
		if row>0:
			for j in 16:
				var worn := absf(j-7.5+.66*sin(row*1.36))+.69*maxi(0,row-16)+rng.randf_range(-.55,.55)
				if worn>7.7 or line[j].x>1.60:
					continue
				var corners := [prev[j],prev[j+1],line[j+1],line[j]]
				var center: Vector3 = (corners[0]+corners[1]+corners[2]+corners[3])*.25
				var fade := smoothstep(.86,4.35,worn)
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
