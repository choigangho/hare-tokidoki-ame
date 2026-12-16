extends RefCounted
## 꽃마당의 아래쪽 출구. port_steps.terrace_pass에서 덜어낸 옹벽에 맞춘다.
const ORIGIN := Vector3(58.35,0,-87.52)
const SIDE := Vector3(6.,0,-5.)/sqrt(61.)
const DOWN := Vector3(-5.,0,-6.)/sqrt(61.)
const AXES := Basis(SIDE,Vector3.UP,-DOWN)
const HEAD := .90
const COUNT := 15
const RUN := .27
const END := HEAD+COUNT*RUN
const LEVEL := 33.6
const LOW := 30.968
const RISE := (LEVEL-LOW)/COUNT
const OUT := -.17
const INSET := 1.02
const AREA := Rect2(53.92,-93.22,5.86,6.16)

static func point(x: float,d: float,h := LEVEL) -> Vector3:
	return ORIGIN+SIDE*x+DOWN*d+Vector3.UP*h

static func bottom(d: float) -> float:
	return LOW-.107*(d-END)

static func floor_at(at: Vector2,ground: float) -> float:
	var rel := Vector3(at.x,0,at.y)-ORIGIN
	var x := rel.dot(SIDE)
	var d := rel.dot(DOWN)
	if d<-.13 or d>6.12 or x<(-.33 if d>=END else OUT) or x>1.12:
		return ground
	if d>=END:
		return bottom(d)
	return LEVEL-RISE*maxf(0.,floorf((d-HEAD)/RUN))

static func blocked(at: Vector2) -> bool:
	var rel := Vector3(at.x,0,at.y)-ORIGIN
	var x := rel.dot(SIDE)
	var d := rel.dot(DOWN)
	return (d>.55 and d<6.22 and x>.78 and x<1.32) or (d>5.76 and d<6.25 and x>-.26 and x<1.2)

static func build(hill: Node3D) -> void:
	# 높은 쪽은 옆집의 기초까지 막고, 차도 쪽은 단마다 높이가 다른 돌받침을 댄다.
	hill.piece(point(1.105,3.39,31.914),Vector3(.187,3.56,5.49),"ridge_stone",AXES)
	hill.piece(point(1.105,3.39,33.73),Vector3(.205,.079,5.51),"938e80",AXES)
	hill.piece(point(.471,6.063,31.92),Vector3(1.315,3.53,.174),"ridge_stone",AXES)
	hill.piece(point(.471,6.063,33.73),Vector3(1.337,.093,.201),"938e80",AXES)
	hill.piece(point(.47,.39,32.19),Vector3(1.31,2.72,1.06),"ridge_stone",AXES)
	hill.piece(point(.47,.39,33.536),Vector3(1.31,.134,1.06),"938e80",AXES)
	var pad_axis := AXES*Basis(Vector3.RIGHT,-atan(.107))
	var pad := point(.40,5.55,bottom(5.55))
	hill.piece(pad-pad_axis.y*.179,Vector3(1.292,.358,1.23),"938e80",pad_axis)
	var steps := SurfaceTool.new()
	steps.begin(Mesh.PRIMITIVE_TRIANGLES)
	steps.set_smooth_group(-1)
	var start := point(OUT+.063,-.12)
	var rail := [[start.x,-start.z,start.y]]
	for i in COUNT:
		var d := HEAD+RUN*(i+1)
		var h := LEVEL-RISE*i
		preload("res://StairPath12.gd").step_faces(steps,point(INSET,d,h),point(OUT,d,h),
			point(INSET,d-RUN,h),point(OUT,d-RUN,h),RISE+.006,i==0)
		var depth := h-30.51
		hill.piece(point(.422,d-RUN*.5-.016,h-.015-depth*.5),Vector3(1.178,depth,RUN+.002),"ridge_stone",AXES)
		var p := point(OUT+.063,d,h)
		rail.append([p.x,-p.z,p.y])
	hill.fence(rail)
	steps.generate_normals()
	var flight := MeshInstance3D.new()
	flight.name = "PortPassSteps"
	flight.mesh = steps.commit()
	var material := ShaderMaterial.new()
	material.shader = preload("res://BendSteps12.gdshader")
	material.set_shader_parameter("cement",hill.aggregate)
	material.set_shader_parameter("grit",hill.landing_texture if hill.landing_texture else hill.aggregate)
	flight.material_override = material
	hill.add_child(flight)
	wall_garden(hill)

static func wall_garden(hill: Node3D) -> void:
	# 기초가 계단처럼 여러 번 접힌 자리를 아래 도로 쪽 한 면으로 잇는다.
	hill.piece(point(.378,8.053,31.811),Vector3(1.066,3.75,4.018),"ridge_stone",AXES)
	hill.piece(point(.372,8.053,33.728),Vector3(1.105,.095,4.064),"938e80",AXES)
	hill.piece(point(.242,7.697,33.803),Vector3(.514,.096,2.983),"5d5140",AXES)
	for side: float in [-1.,1.]:
		hill.piece(point(.242+side*.292,7.697,33.837),Vector3(.073,.139,3.125),"938e80",AXES)
		hill.piece(point(.242,7.697+side*1.526,33.837),Vector3(.514,.139,.072),"938e80",AXES)
	for i in 8:
		var p := point(.21+.05*sin(i*4.),6.45+i*.356,33.829)
		hill.tile_beds.append(["ajisai" if i in [1,4,5] else "sedge",p.x,p.y,p.z,.67+.16*cos(i*.96),i*2.1])
	var vine := preload("res://BankPlants12.gd").new()
	hill.add_child(vine)
	vine.transform = Transform3D(Basis(-DOWN,Vector3.UP,-SIDE),point(-.18,7.64,33.756))
	vine.leaves.rng.seed = 2271
	for i in 23:
		var drop := .37+.94*pow(cos(.26*i),2.)*vine.leaves.rng.randf_range(.52,1.23)
		vine.tendril(vine,Vector3(-1.31+i*.12,0,0),drop,i*1.7,true)
	vine.finish_bank()
