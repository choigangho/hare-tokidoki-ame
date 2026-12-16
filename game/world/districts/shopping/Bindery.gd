extends "res://world/buildings/Shop.gd"
## LN053 제본소. B2232 셔터 옆문 중앙에서 골목으로 +Z.
const TOP := .94
const LANDING := .76
const RUN := .274
const RISE := .168
const TOE := LANDING+4*RUN
const HALF := .574
const RAIL := "49615e"
const STONE := "9c9489"
var grain: Texture2D
var side_wall: Transform3D
var side_inverse: Transform3D

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==STONE:
		mat.albedo_texture = grain
		mat.albedo_color *= Color(1.42,1.42,1.42)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
	return mat

func floor_at(flat: Vector2,ground: float) -> float:
	var pt := to_local(Vector3(flat.x,position.y,flat.y))
	var side := side_inverse*pt
	if side.x>1.28 and side.x<4.86 and side.z>0. and side.z<.89:
		return -INF
	if pt.z<0. or pt.z>TOE:
		return ground
	if pt.x>=-4.62 and pt.x< -HALF and pt.z<LANDING+.19:
		return -INF
	if absf(pt.x)>HALF+.17:
		return ground
	if absf(pt.x)>HALF-.19 or pt.z<.37:
		return -INF
	return position.y+TOP-RISE*maxi(0,ceili((pt.z-LANDING)/RUN))

func build(house: Dictionary,stone: Texture2D) -> void:
	grain = stone
	var a: Array = house.poly[16]
	var b: Array = house.poly[15]
	var along := Vector3(float(b[0])-a[0],0.,float(a[1])-b[1]).normalized()
	basis = Basis(along,Vector3.UP,along.cross(Vector3.UP))
	position = Vector3(a[0],30.5,-float(a[1]))+along*10.017
	# 셔터 하단까지 받친 콘크리트와 문 앞의 넓은 참.
	piece(Vector3(-2.03,TOP-.37,LANDING*.5-.009),Vector3(5.208,.74,LANDING+.02),STONE)
	for i in 5:
		var edge := LANDING+i*RUN
		var h := TOP-i*RISE
		if i>0:
			piece(Vector3(0,(h-.12)*.5,edge-RUN*.5),Vector3(2*HALF,h+.12,RUN+.002),STONE)
		for inset: float in [.034,.057]:
			piece(Vector3(0,h+.001,edge-inset),Vector3(1.02,.003,.011),"625d55")
	for side: float in [-1.,1.]:
		var last := Vector3.ZERO
		for i: int in [-1,0,2,4]:
			var h := TOP-maxi(0,i)*RISE
			var at := Vector3(side*(HALF-.048),h,.183 if i<0 else LANDING+i*RUN-.082)
			piece(at+Vector3.UP*.012,Vector3(.092,.033,.092),RAIL)
			piece(at+Vector3.UP*.424,Vector3(.038,.853,.038),RAIL)
			if i>=0:
				for y: float in [.415,.849]:
					span(last+Vector3.UP*y,at+Vector3.UP*y,.043,.043,RAIL)
			last = at
	# 셔터 양옆의 레일 안쪽으로 그림을 맞춘다.
	var shutter := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(3.976,2.236)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/Bindery.gdshader")
	sheet.material = paint
	shutter.mesh = sheet
	shutter.position = Vector3(-2.542,2.074,.064)
	add_child(shutter)
	load_type()
	letter("かもめ製本",Vector3(-2.542,2.87,.077),.226,"344752",0.,36.)
	for x: float in [-4.545,-.539]:
		piece(Vector3(x,2.068,.067),Vector3(.044,2.25,.049),RAIL)
	piece(Vector3(-2.542,.987,.082),Vector3(3.98,.057,.047),RAIL)
	for x: float in [-3.69,-1.4]:
		piece(Vector3(x,1.119,.077),Vector3(.167,.041,.02),INK)
		piece(Vector3(x,1.137,.093),Vector3(.177,.018,.025),RAIL)
	# 꺾인 옆벽은 골목 끝에서 먼저 보인다. 창과 계량기 사이에는 여백을 둔다.
	var corner: Array = house.poly[14]
	var end: Array = house.poly[13]
	var run := Vector3(float(end[0])-corner[0],0.,float(corner[1])-end[1]).normalized()
	side_wall = transform.affine_inverse()*Transform3D(Basis(run,Vector3.UP,run.cross(Vector3.UP)),Vector3(corner[0],30.5,-float(corner[1])))
	side_inverse = side_wall.affine_inverse()
	side_garden()
	finish_parts()

func side_garden() -> void:
	var axes := side_wall.basis
	var facing := atan2(axes.z.x,axes.z.z)
	piece(side_wall*Vector3(6.341,2.43,.058),Vector3(.465,1.81,.117),RAIL,axes)
	piece(side_wall*Vector3(6.341,2.43,.122),Vector3(.42,1.765,.027),PAPER,axes)
	for i in 5:
		letter("かもめ製本"[i],side_wall*Vector3(6.341,3.045-.31*i,.142),.246,INK if i<3 else "934435",facing,42.)
	for y: float in [1.615,3.245]:
		piece(side_wall*Vector3(6.341,y,.138),Vector3(.383,.022,.008),"ae4835",axes)
	var flowers := HareBorder.new().build(true)
	var herb := HareBorder.new()
	for i in 27:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		herb.leaf(Vector3.UP*.263,axis,.34+.14*sin(i*4.7),.21+.084*cos(i),.032,Color("73934e"))
	herb.pot()
	var herbs := herb.mesh_from_faces(.3,.019,.4)
	for i in 2:
		var x := 2.055+2.012*i
		var h := .71+.14*i
		for dx: float in [-.44,.44]:
			# 바닥이 사선으로 끊기는 쪽은 벽에 삼각 받침쇠로 고정한다.
			if i==1:
				piece(side_wall*Vector3(x+dx,h-.215,.031),Vector3(.052,.389,.07),RAIL,axes)
				piece(side_wall*Vector3(x+dx,h-.062,.291),Vector3(.05,.042,.56),RAIL,axes)
				span(side_wall*Vector3(x+dx,h-.377,.045),side_wall*Vector3(x+dx,h-.068,.531),.04,.038,RAIL)
			else:
				for z: float in [.21,.505]:
					piece(side_wall*Vector3(x+dx,(h+.438)*.5,z),Vector3(.044,h-.502,.044),RAIL,axes)
		for j in 4:
			piece(side_wall*Vector3(x,h-.021,.187+.112*j),Vector3(1.134,.042,.104),"826346",axes)
		for j in 3:
			var factor := .66+.16*sin(2.1*j+4.*i)
			var pot := MeshInstance3D.new()
			pot.mesh = flowers if j==i else herbs
			pot.position = side_wall*Vector3(x+.36*(j-1),h+.024*factor,.357)
			pot.scale = Vector3.ONE*factor
			pot.rotation.y = i+2.33*j
			add_child(pot)
