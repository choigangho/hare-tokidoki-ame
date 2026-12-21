extends "res://world/buildings/Structure.gd"
## N288에서 목조집 계단 왼쪽으로 갈라지는 산쪽 계단.
## 상단 연결은 미확인. 지형에 맞춰 단수와 참의 높이를 추정했다.
const FOOT := Vector3(93.251,29.60,-74.317)
const RIGHT := Vector3(.768842,0,-.639439)
const UPHILL := Vector3(-.639439,0,-.768842)
const COUNT := 12
const RISE := 1.764/COUNT
const RUN := .245
const LENGTH := COUNT*RUN
const TOP := COUNT*RISE
const AREA := Rect2(89.5,-78.5,5.5,6.6)
const WHITE := "d7d6cb"
var finish: Callable
var wood := ShaderMaterial.new()
var paint := ShaderMaterial.new()
var tread := ShaderMaterial.new()
var plaster := ShaderMaterial.new()

static func floor_at(at: Vector2) -> float:
	var d := Vector3(at.x,0,at.y)-FOOT
	var along := d.dot(UPHILL)
	var across := d.dot(RIGHT)
	if across>=-2.07 and across< -1.30 and along>=-.48 and along<2.53:
		return FOOT.y+maxf(0.,along)*.185
	if along<0. and along>=-1.28 and across>=-1.51 and across<.55 and at.y< -72.41:
		return FOOT.y
	if absf(across)>.49 or along<0. or along>LENGTH+.78:
		return -INF
	return FOOT.y+RISE*mini(floori(along/RUN)+1,COUNT)

static func blocked(at: Vector2) -> bool:
	var d := Vector3(at.x,0,at.y)-FOOT
	var across := d.dot(RIGHT)
	var along := d.dot(UPHILL)
	if along>-.05 and along<2.8:
		if (across< -2.07 and across> -2.38) or (across< -.79 and across>=-1.3):
			return true
		if along>=2.53 and across<=-1.3 and across>=-2.07:
			return true
	if along<0. and along>-.83 and across>.54 and across<.96:
		return true
	if along<-.07 or along>LENGTH+1.:
		return false
	return (across>.49 and across<.90) or (across<-.49 and across>=-.79) or (along>LENGTH+.78 and absf(across)<=.49)

func part_material(tint: String) -> Material:
	if tint in ["56483e","413631","645346","4b3931","695544"]:
		var board := wood.duplicate() as ShaderMaterial
		board.set_shader_parameter("paint",Color(tint))
		return board
	if tint==WHITE or tint=="e1d6b8":
		return paint
	if tint=="b5b2a4":
		return plaster
	return tread if tint=="tread" else finish.call(tint)

func build(material_for: Callable,rock: Texture2D,cement: Texture2D) -> void:
	finish = material_for
	paint.shader = preload("res://shaders/Patina.gdshader")
	paint.set_shader_parameter("grain",cement)
	paint.set_shader_parameter("noise_tex",cement)
	paint.set_shader_parameter("paint",Color("e6dfcd"))
	paint.set_shader_parameter("surface_type",4)
	wood.shader = paint.shader
	wood.set_shader_parameter("grain",rock)
	wood.set_shader_parameter("noise_tex",cement)
	wood.set_shader_parameter("surface_type",2)
	plaster.shader = preload("res://shaders/Patina.gdshader")
	plaster.set_shader_parameter("grain",cement)
	plaster.set_shader_parameter("noise_tex",cement)
	plaster.set_shader_parameter("paint",Color("d0cec5"))
	plaster.set_shader_parameter("surface_type",1)
	plaster.set_shader_parameter("site_a",FOOT+Vector3.UP*2.16)
	tread.shader = preload("res://shaders/ForkTread.gdshader")
	tread.set_shader_parameter("rock",rock)
	tread.set_shader_parameter("cement",cement)
	transform = Transform3D(Basis(RIGHT,Vector3.UP,-UPHILL),FOOT)
	var tubes := {}
	for i in COUNT:
		var h := RISE*(i+1)
		var z := -RUN*(i+.5)
		# 앞코의 모따기와 물이 흐를 때 생긴 얕은 패임.
		var bevel := .009+.003*sin(3.7*i)
		piece(Vector3(0,h-.48,z-bevel*.5),Vector3(1.34,.96,RUN-bevel+.002),"tread")
		piece(Vector3(0,h-.48-bevel,z+RUN*.5-bevel),Vector3(1.34,.96,bevel*2.),"tread")
		piece(Vector3(0,h-bevel,z+RUN*.5-bevel),Vector3(1.34,bevel*1.414,bevel*1.414),"tread",Basis(Vector3.RIGHT,PI*.25))
	piece(Vector3(0,TOP-.4,-LENGTH-.48),Vector3(1.48,.8,.96),"tread")
	# 서쪽 낮은 턱과 동쪽 석축 사이의 흰 손잡이.
	var slope := Basis(Vector3.RIGHT,Vector3.UP,Vector3(0,-RISE/RUN,1))
	piece(Vector3(-.73,TOP*.5-.45,-LENGTH*.5),Vector3(.15,1.22,LENGTH),"938e80",slope)
	piece(Vector3(-.73,TOP+.066,-LENGTH-.48),Vector3(.15,.31,.96),"938e80")
	# N288의 꺾인 돌담. 두 계단 사이의 모서리까지 두 면이 같은 높이로 만난다.
	var stone := preload("res://world/districts/harbor/ForkStone.gd").new()
	var corners := [Vector3(.81,0,-LENGTH-1.11),Vector3(.81,0,.807),Vector3(1.155,0,.732)]
	for i in range(corners.size()-1):
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[i+1]
		var axis := (b-a).normalized()
		var out := axis.cross(Vector3.UP)
		var basis_wall := Basis(axis,Vector3.UP,out)
		var mid := (a+b)*.5
		var width := a.distance_to(b)
		if i==1:
			# 목조집 쪽은 참 높이에서 돌담이 끝난다.
			piece(mid-out*.154+Vector3.UP*.39,Vector3(width+.014,1.88,.306),"3c3833",basis_wall)
			stone.face(a,b,1.33)
			piece(mid-out*.15+Vector3.UP*1.36,Vector3(width+.014,.067,.364),"938e80",basis_wall)
			continue
		piece(mid-out*.154+Vector3.UP*.74,Vector3(width+.014,2.84,.306),"3c3833",basis_wall)
		stone.face(a,b,2.16)
		piece(mid-out*.17+Vector3.UP*2.431,Vector3(width+.032,.544,.288),"b5b2a4",basis_wall)
		piece(mid-out*.17+Vector3.UP*2.729,Vector3(width+.042,.068,.401),"444d4c",basis_wall)
		for j in ceili(width/.2):
			var ridge := a+axis*(j+.5)*width/ceili(width/.2)-out*.17+Vector3.UP*2.767
			tube(tubes,ridge,.044,.452,"535c60",PI*.5)
			tube(tubes,ridge+out*.225,.049,.024,"374349",PI*.5)
			tube(tubes,ridge+out*.239,.029,.006,"6b706e",PI*.5)
	stone.finish(self,rock,cement)
	if DisplayServer.get_name()!="headless":
		preload("res://world/districts/harbor/ForkGarden.gd").new().build(self)
	# 화단을 끼고 오르는 낮은 샛길과 안쪽 경계석.
	var lane := Basis(Vector3.RIGHT,Vector3.UP,Vector3(0,-.185,1))
	piece(Vector3(-1.72,-.182,-1.34),Vector3(1.19,.86,2.68),"tread",lane)
	piece(Vector3(-2.29,.28,-1.34),Vector3(.16,.38,2.68),"817e74",lane)
	# 샛길의 나무 울타리는 비탈을 따라 낮게 이어진다.
	for i in 29:
		var t := i*.113-.51
		var h := 1.22+.055*sin(i*7.4)+.022*cos(i*4.)
		piece(Vector3(-2.354,.185*t+h*.5,-t),Vector3(.055,h,.108),["56483e","413631","645346","4b3931"][i%4],Basis(Vector3.RIGHT,.024*sin(i*4.1)))
	for h: float in [.32,1.13]:
		piece(Vector3(-2.315,h+.19,-1.05),Vector3(.079,.091,3.3),"695544",lane)
	piece(Vector3(-2.35,1.44,-1.05),Vector3(.15,.045,3.32),"645346",lane)
	piece(Vector3(-1.765,.87,-2.75),Vector3(1.45,2.65,.18),"ridge_stone")
	piece(Vector3(-1.223,-.18,-1.46),Vector3(.14,2.56,2.92),"ridge_stone",slope)
	piece(Vector3(-.994,TOP*.5-1.26,-LENGTH*.5),Vector3(.39,2.82,LENGTH),"817e74",slope)
	piece(Vector3(-.971,TOP*.5+.152,-LENGTH*.5),Vector3(.308,.058,LENGTH),"58483d",slope)
	piece(Vector3(-1.17,TOP*.5+.16,-LENGTH*.5),Vector3(.081,.137,LENGTH),"938e80",slope)
	piece(Vector3(-1.136,1.052,-.81),Vector3(.093,1.64,.101),"938e80")
	piece(Vector3(-1.136,1.9,-.81),Vector3(.12,.055,.131),"444d4c")
	piece(Vector3(.714,TOP*.5-.427,-LENGTH*.5),Vector3(.157,1.22,LENGTH),"817e74",slope)
	piece(Vector3(.714,-.292,.126),Vector3(.157,.742,.252),"817e74",slope)
	# 공통 진입부의 바닥. 돌 수선 자국과 같은 높이를 쓴다.
	piece(to_local(Vector3(93.245,29.332,-73.47)),Vector3(3.81,.53,2.25),"tread",basis.inverse())
	piece(Vector3(-.91,TOP+.49,-3.36),Vector3(.4,1.15,.09),"58483d")
	for t: float in [.12,1.5,2.88]:
		var h := .76+t*RISE/RUN
		tube(tubes,Vector3(.64,h-.39,-t),.014,.78,WHITE)
		tube(tubes,Vector3(.64,h-.645,-t),.026,.063,"817e74")
	tube(tubes,Vector3(.64,.76+TOP*.5+.036,-LENGTH*.5-.06),.017,Vector2(TOP,LENGTH).length()*(1.-.12/LENGTH)+.012,WHITE,0.,-atan2(LENGTH,TOP))
	tube(tubes,Vector3(.64,.76+TOP,-LENGTH-.36),.023,.73,WHITE,0.,PI*.5)
	tube(tubes,Vector3(.64,.38+TOP,-LENGTH-.69),.018,.76,WHITE)
	# 석축 모서리의 빗물관과 고정 띠.
	tube(tubes,Vector3(.708,1.48,.563),.026,1.36,"e1d6b8",0.,.024)
	tube(tubes,Vector3(.708,.39,.517),.018,.84,"63646a",0.,.034)
	tube(tubes,Vector3(.708,.80,.531),.031,.045,"8a5743")
	for h: float in [.82,1.64,2.15]:
		tube(tubes,Vector3(.708,h,.53+(h-.80)*.024),.032,.018,"725548")
		span(Vector3(.708,h,.53+(h-.80)*.024),Vector3(.827,h,.53),.023,.023,"695849")
		# 밴드의 귀와 고정쇠.
		piece(Vector3(.703,h,.493+(h-.80)*.024),Vector3(.066,.019,.012),"754c37")
		span(Vector3(.671,h,.493+(h-.80)*.024),Vector3(.66,h,.493+(h-.80)*.024),.014,.014,"a98767")
	# 참을 둘러싼 담과 안쪽 나무문.
	piece(Vector3(0,TOP+.54,-3.94),Vector3(1.72,1.5,.18),"b5b2a4")
	piece(Vector3(0,TOP+1.3,-3.94),Vector3(1.78,.08,.29),"444d4c")
	piece(Vector3(0,TOP+.244,-3.839),Vector3(1.72,.512,.075),"938e80")
	# 샛길 끝의 낮은 담과 덮개.
	piece(Vector3(-1.48,TOP+.35,-3.07),Vector3(1.45,1.50,.167),"b5b2a4")
	piece(Vector3(-1.48,TOP+1.105,-3.07),Vector3(1.49,.076,.29),"444d4c")
	for i in 8:
		piece(Vector3(-.769,TOP+.82,-2.919-.122*i),Vector3(.066,1.62,.118),"685447" if i%3 else "58483d")
	for h: float in [.19,1.42]:
		piece(Vector3(-.727,TOP+h,-3.36),Vector3(.047,.082,.97),"493c31")
	piece(Vector3(-.683,TOP+.87,-3.66),Vector3(.04,.19,.038),"444d4c")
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
	piece(frame*Vector3(1.02,.175,-.317),Vector3(2.045,1.3,.062),"938e80",frame.basis*incline)
	var foot := frame*Vector3(1.15,0.,-.408)
	var tap := Vector3(.592,1.054,.914)
	var axis := foot.direction_to(tap)
	tube(tubes,(foot+tap)*.5,.019,foot.distance_to(tap),"996c44",atan2(-axis.x,axis.y),asin(axis.z))
	for h: float in [.18,.94,1.026]:
		tube(tubes,foot.lerp(tap,h/tap.y),.026,.046,"524f47")
	for h: float in [.94,1.026]:
		tube(tubes,Vector3(.592,h,.914),.021,.152,"7d827c",0.,PI*.5)
		tube(tubes,Vector3(.592,h-.021,.977),.019,.066,"68716e")
		piece(Vector3(.592,h+.034,.914),Vector3(.085,.013,.027),"828f96")

# N288 빗물관 앞에서 골목으로 비스듬히 이어지는 흰 줄눈 수선 자국.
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
		var z := .215+row*.068
		var x := 1.465-1.39*z+.025*sin(row*.9)
		var line := PackedVector3Array()
		for j in 27:
			var offset := (j-13)*.078+.018*(row%2)
			line.append(Vector3(x+offset+rng.randf_range(-.021,.021),0,z+rng.randf_range(-.018,.018)))
		if row>0:
			for j in 26:
				var worn := absf(j-12.5+.66*sin(row*1.36))+.69*maxi(0,row-16)+rng.randf_range(-.55,.55)
				if worn>12.7 or line[j].x>.77 or line[j].z>1.345-.22*line[j].x:
					continue
				var corners := [prev[j],prev[j+1],line[j+1],line[j]]
				var center: Vector3 = (corners[0]+corners[1]+corners[2]+corners[3])*.25
				var fade := smoothstep(.65,2.33,worn)
				var grout := Color("c4b7a7").lerp(Color("393438"),fade)
				var color := Color("705d4c").lerp(Color("444046"),rng.randf()).darkened(.23*fade)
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
