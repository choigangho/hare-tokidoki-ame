extends "res://world/buildings/Structure.gd"
## N288에서 목조집 계단 왼쪽으로 갈라지는 산쪽 계단.
## 원본에서 가려진 상부는 기존 윗길에 닿도록 두 구간으로 추정했다.
const FOOT := Vector3(92.626,29.60,-73.001)
const RIGHT := Vector3(.130526,0,-.991445)
const UPHILL := Vector3(-.991445,0,-.130526)
const COUNT := 13
const RISE := 1.625/COUNT
const RUN := .222
const LENGTH := COUNT*RUN
const TOP := COUNT*RISE
const BED_START := .73
const CURB_OUT := -.715
const BED_OUT := -1.12
const BANK_LEAN := .49
const BED_GRADE := RISE/RUN
const SOIL := .104
const AREA := Rect2(88.,-85.,7.,15.)
const TURN := 3.43
const START := .46
const FLIGHT := 14
const DEPTH := .29
const HIGH := (6.804-TOP)/(2*FLIGHT)
const REST := 1.02
const SECOND := START+FLIGHT*DEPTH+REST
const END := SECOND+FLIGHT*DEPTH
const EXIT := 11.14

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"old_wood":["584739","685447"],
	"cement":["3c3833"],
	"glazed":["444d4c","535c60"]}

static func upper_height(x: float) -> float:
	var count := 0
	for start: float in [START,SECOND]:
		count += clampi(floori((x-start)/DEPTH)+1,0,FLIGHT)
	return TOP+count*HIGH

const WHITE := "d7d6cb"
var finish: Callable
var paint := ShaderMaterial.new()
var tread := ShaderMaterial.new()
var plaster := ShaderMaterial.new()

static func floor_at(at: Vector2) -> float:
	var d := Vector3(at.x,0,at.y)-FOOT
	var along := d.dot(UPHILL)
	var across := d.dot(RIGHT)
	if across>=0. and across<=EXIT and absf(along-TURN)<.39:
		return FOOT.y+upper_height(across)
	if along<0. and along>=-1.28 and across>=-1.51 and across<.55 and at.y< -72.41:
		return FOOT.y
	if absf(across)>.49 or along<0. or along>LENGTH+.78:
		return -INF
	return FOOT.y+RISE*mini(floori(along/RUN)+1,COUNT)

static func blocked(at: Vector2) -> bool:
	var d := Vector3(at.x,0,at.y)-FOOT
	var across := d.dot(RIGHT)
	var along := d.dot(UPHILL)
	if across>=0. and across<=EXIT:
		if absf(along-TURN)<.39:
			return false
		if across>.49 and absf(along-TURN)<.75:
			return true
	if along>=0. and along<LENGTH and across<-.49 and across> -1.31:
		return true
	if along<0. and along>-.83 and across>.54 and across<.96:
		return true
	if along<-.07 or along>LENGTH+1.:
		return false
	return (across>.49 and across<.90) or (across<-.49 and across>=-.79) or (along>LENGTH+.78 and absf(across)<=.49)

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint=="garden_bank":
		var stone := finish.call("ridge_stone") as ShaderMaterial
		if not stone:
			return finish.call("817e74")
		var bank := stone.duplicate() as ShaderMaterial
		bank.set_shader_parameter("garden_bank",true)
		return bank
	if tint=="58483d":
		var soil := StandardMaterial3D.new()
		soil.albedo_texture = tread.get_shader_parameter("rock")
		soil.albedo_color = Color(1.23,1.09,.84)
		soil.uv1_triplanar = true
		soil.uv1_world_triplanar = true
		soil.uv1_scale = Vector3.ONE*2.4
		return soil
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
	paint.set_shader_parameter("paint",Color("ffffff"))
	paint.set_shader_parameter("surface_type",4)
	plaster.shader = preload("res://shaders/Patina.gdshader")
	plaster.set_shader_parameter("grain",cement)
	plaster.set_shader_parameter("noise_tex",cement)
	plaster.set_shader_parameter("paint",Color("d0cec5"))
	plaster.set_shader_parameter("surface_type",1)
	plaster.set_shader_parameter("site_a",FOOT+Vector3.UP*2.16)
	tread.shader = preload("res://shaders/ForkTread.gdshader")
	tread.set_shader_parameter("rock",rock)
	tread.set_shader_parameter("garden",true)
	tread.set_shader_parameter("cement",cement)
	transform = Transform3D(Basis(RIGHT,Vector3.UP,-UPHILL),FOOT)
	var tubes := {}
	for i in COUNT:
		var h := RISE*(i+1)
		var z := -RUN*(i+.5)
		# 앞코의 모따기와 물이 흐를 때 생긴 얕은 패임.
		var bevel := .009+.003*sin(3.7*i)
		piece(Vector3(0,h-.48,z-bevel*.5),Vector3(1.144,.96,RUN-bevel+.002),"tread")
		piece(Vector3(0,h-.48-bevel,z+RUN*.5-bevel),Vector3(1.144,.96,bevel*2.),"tread")
		piece(Vector3(0,h-bevel,z+RUN*.5-bevel),Vector3(1.144,bevel*1.414,bevel*1.414),"tread",Basis(Vector3.RIGHT,PI*.25))
	piece(Vector3(0,TOP-.4,-LENGTH-.48),Vector3(1.48,.8,.96),"tread")
	# 서쪽 낮은 턱과 동쪽 석축 사이의 흰 손잡이.
	var slope := Basis(Vector3.RIGHT,Vector3.UP,Vector3(0,-RISE/RUN,1))
	piece(Vector3(-.64,TOP*.5-.45,-LENGTH*.5),Vector3(.15,1.22,LENGTH),"938e80",slope)
	piece(Vector3(-.64,TOP+.066,-LENGTH-.48),Vector3(.15,.31,.96),"938e80")
	# N288의 꺾인 돌담. 두 계단 사이의 모서리까지 두 면이 같은 높이로 만난다.
	var stone := preload("res://world/districts/harbor/ForkStone.gd").new()
	var corners := [Vector3(.81,0,-2.84),Vector3(.81,0,.515),Vector3(1.155,0,.88)]
	for i in range(corners.size()-1):
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[i+1]
		var axis := (b-a).normalized()
		var out := axis.cross(Vector3.UP)
		var basis_wall := Basis(axis,Vector3.UP,out)
		var mid := (a+b)*.5
		var width := a.distance_to(b)
		piece(mid-out*.154+Vector3.UP*.74,Vector3(width+.014,2.84,.306),"3c3833",basis_wall)
		stone.face(a,b,2.16)
		piece(mid-out*.17+Vector3.UP*2.431,Vector3(width+.032,.544,.288),"b5b2a4",basis_wall)
		piece(mid-out*.17+Vector3.UP*2.729,Vector3(width+.042,.068,.401),"444d4c",basis_wall)
		if i==1:
			continue
		for j in ceili(width/.2):
			var ridge := a+axis*(j+.5)*width/ceili(width/.2)-out*.17+Vector3.UP*2.767
			tube(tubes,ridge,.044,.452,"535c60",PI*.5)
			tube(tubes,ridge+out*.225,.049,.024,"374349",PI*.5)
			tube(tubes,ridge+out*.239,.029,.006,"6b706e",PI*.5)
	# 빗물관 아래 두 기단 사이의 배수 홈. 디딤판보다 낮게 잇는다.
	piece(Vector3(.69,-.117,1.139),Vector3(1.24,.16,.73),"tread",Basis(Vector3.UP,.15))
	stone.finish(self,rock,cement)
	if DisplayServer.get_name()!="headless":
		preload("res://world/districts/harbor/ForkGarden.gd").new().build(self)
	# 낮은 쪽 경계는 실제 골목과 맞닿는다.
	# 흙과 옹벽은 계단 턱 안으로 5mm 겹친다. 첫 세 단 옆에는 낮은 받침만 둔다.
	var span_z := LENGTH-BED_START
	var mid := BED_START+span_z*.5
	var center := (BED_OUT+CURB_OUT)*.5
	var bed_width := CURB_OUT-BED_OUT+.01
	var level := mid*BED_GRADE
	piece(Vector3(center,level+SOIL-1.45,-mid),Vector3(bed_width,2.84,span_z),"817e74",slope)
	piece(Vector3(center,level+SOIL-.021,-mid),Vector3(bed_width,.042,span_z),"58483d",slope)
	piece(Vector3(BED_OUT-.045,level+.096,-mid),Vector3(.10,.14,span_z),"938e80",slope)
	# 위는 화단 턱에 물리고 아래는 길 쪽으로 기울어진 축대.
	var bank := Basis(Vector3.RIGHT,Vector3(BANK_LEAN,1,0),slope.z)
	piece(Vector3(BED_OUT-.045-BANK_LEAN*1.38,level-1.38,-mid),Vector3(.10,2.84,span_z),"garden_bank",bank)
	piece(Vector3(center-.05,BED_START*BED_GRADE-.03,-BED_START),Vector3(bed_width+.10,.35,.074),"938e80")
	for i in 3:
		var t := (i+.5)*BED_START/3.
		piece(Vector3(CURB_OUT-.121-i*.043,t*BED_GRADE-.48,-t),Vector3(.252+i*.086,1.,BED_START/3.+.003),"817e74")
	# 화단 앞의 낮은 돌 받침은 첫 단 옆에만 남는다.
	piece(Vector3(-.852,.076,-.165),Vector3(.261,.214,.308),"tread",Basis(Vector3.UP,.097))
	piece(Vector3(-.915,.218,-.479),Vector3(.366,.31,.297),"tread",Basis(Vector3.UP,-.125))
	piece(Vector3(.688,TOP*.5-.427,-LENGTH*.5),Vector3(.247,1.22,LENGTH),"817e74",slope)
	piece(Vector3(.688,-.292,.126),Vector3(.247,.742,.252),"817e74",slope)
	# 공통 진입부의 바닥. 돌 수선 자국과 같은 높이를 쓴다.
	piece(to_local(Vector3(93.55,29.332,-72.51)),Vector3(2.33,.53,1.98),"tread",basis.inverse())
	piece(Vector3(-.91,TOP+.49,-3.36),Vector3(.4,1.15,.09),"584739")
	for t: float in [.12,1.5,2.88]:
		var h := .76+t*RISE/RUN
		tube(tubes,Vector3(.55,h-.39,-t),.014,.78,WHITE)
		tube(tubes,Vector3(.55,h-.645,-t),.026,.063,"817e74")
	tube(tubes,Vector3(.55,.76+TOP*.5+.036,-LENGTH*.5-.06),.017,Vector2(TOP,LENGTH).length()*(1.-.12/LENGTH)+.012,WHITE,0.,-atan2(LENGTH,TOP))
	upper_steps(tubes)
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
	# 꺾이는 참 바깥쪽의 낮은 담.
	piece(Vector3(-.49,TOP+.43,-4.09),Vector3(1.91,1.56,.21),"b5b2a4")
	piece(Vector3(-.49,TOP+1.24,-4.09),Vector3(1.96,.076,.29),"444d4c")
	piece(Vector3(-.49,TOP+.19,-3.904),Vector3(1.91,.62,.158),"938e80")
	for row in 3:
		for col in 5:
			var x := -.49+.377*(col-2)
			piece(Vector3(x,TOP+.081+row*.161,-3.818),Vector3(.373,.157,.024),"817e74" if (row+col)%4 else "938e80")
	piece(Vector3(-1.023,TOP+.35,-3.07),Vector3(.54,1.50,.167),"b5b2a4")
	piece(Vector3(-1.023,TOP+1.105,-3.07),Vector3(.57,.076,.29),"444d4c")
	for i in 8:
		piece(Vector3(-.769,TOP+.54,-2.919-.122*i),Vector3(.066,1.079,.118),"685447" if i%3 else "584739")
	for h: float in [.19,1.04]:
		piece(Vector3(-.727,TOP+h,-3.36),Vector3(.047,.082,.97),"493c31")
	piece(Vector3(-.683,TOP+.87,-3.66),Vector3(.04,.19,.038),"444d4c")
	house_return(tubes)
	stone_patch()
	finish_tubes(tubes)
	finish_parts()

func upper_steps(tubes: Dictionary) -> void:
	for flight in 2:
		var x := START if flight==0 else SECOND
		var y := TOP+flight*HIGH*FLIGHT
		for i in FLIGHT:
			var h := y+(i+1)*HIGH
			var mid := x+(i+.5)*DEPTH
			piece(Vector3(mid,h-1.12,-TURN),Vector3(DEPTH+.001,2.24,1.11),"tread")
			piece(Vector3(mid-DEPTH*.5,h-.022,-TURN),Vector3(.023,.042,1.09),"938e80")
		var finish_x := x+FLIGHT*DEPTH
		var finish_y := y+FLIGHT*HIGH
		var width := REST if flight==0 else EXIT-END
		piece(Vector3(finish_x+width*.5,finish_y-.77,-TURN),Vector3(width,1.54,1.11),"tread")
		for side: float in [-1.,1.]:
			var edge := -TURN+side*.588
			var slope := Basis(Vector3(1,HIGH/DEPTH,0),Vector3.UP,Vector3.BACK)
			var thickness := 1.32 if side<0. else .23
			var cap := "444d4c" if side<0. else "938e80"
			var a := Vector3(x,y+thickness,edge)
			var b := Vector3(finish_x,finish_y+thickness,edge)
			var c := b+Vector3.RIGHT*width
			piece((a+b)*.5-Vector3.UP*1.54,Vector3(FLIGHT*DEPTH,3.08,.14),"b5b2a4" if side<0. else "ridge_stone",slope)
			piece((b+c)*.5-Vector3.UP*1.54,Vector3(width,3.08,.14),"b5b2a4" if side<0. else "ridge_stone")
			span(a,b,.184,.056,cap)
			span(b,c,.184,.056,cap)
			if side>0.:
				var prev := Vector3.ZERO
				for k in [0,4,9,13,14]:
					var p := Vector3(x+k*DEPTH,y+k*HIGH,edge-.054)
					tube(tubes,p+Vector3.UP*.55,.019,.69,WHITE)
					if k>0:
						span(prev,p+Vector3.UP*.89,.039,.039,WHITE)
					prev = p+Vector3.UP*.89
				span(prev,prev+Vector3.RIGHT*width,.039,.039,WHITE)
				tube(tubes,prev+Vector3.RIGHT*width-Vector3.UP*.34,.019,.68,WHITE)

func house_return(tubes: Dictionary) -> void:
	const House := preload("res://world/districts/harbor/PortSteps.gd")
	var frame := transform.affine_inverse()*Transform3D(Basis(House.AXIS,Vector3.UP,House.OUT),House.BASE)
	# 턱에 고인 물이 계단 모서리를 따라 내려가는 홈과 노출 배관.
	var incline := Basis(Vector3(1,House.RISE/House.RUN,0),Vector3.UP,Vector3.BACK)
	piece(frame*Vector3(1.02,-.305,-.317),Vector3(2.045,.98,.087),"938e80",frame.basis*incline)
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
		var z := -.013+row*.068
		var x := 1.37-1.24*z+.025*sin(row*.9)
		var line := PackedVector3Array()
		for j in 27:
			var offset := (j-13)*.086+.018*(row%2)
			line.append(Vector3(minf(x,.48)+offset+rng.randf_range(-.021,.021),0,z+rng.randf_range(-.018,.018)))
		if row>0:
			for j in 26:
				var worn := absf((line[j].x-x)/.086+.5+.66*sin(row*1.36))+rng.randf_range(-.55,.55)
				if line[j].x<-.59 or line[j].x>.84 or line[j].z>1.345-.22*line[j].x:
					continue
				var corners := [prev[j],prev[j+1],line[j+1],line[j]]
				var center: Vector3 = (corners[0]+corners[1]+corners[2]+corners[3])*.25
				var fade := smoothstep(.55,1.77,worn)
				var grout := Color("d8cfc1").lerp(Color("514944"),fade)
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
					surface.set_color(color.lightened(.022))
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
