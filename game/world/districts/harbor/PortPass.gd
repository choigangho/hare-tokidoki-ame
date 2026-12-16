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
const TREE := Vector3(41.75,32.53,-96.12)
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
		preload("res://world/roads/StairPath.gd").step_faces(steps,point(INSET,d,h),point(OUT,d,h),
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
	material.shader = preload("res://shaders/BendSteps.gdshader")
	material.set_shader_parameter("cement",hill.aggregate)
	material.set_shader_parameter("grit",hill.landing_texture if hill.landing_texture else hill.aggregate)
	flight.material_override = material
	hill.add_child(flight)
	wall_garden(hill)
	upper_verge(hill)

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
	# 마름모 석축과 맞물리는 마지막 경사면에서 드러난 얇은 흙 쐐기를 감싼다.
	var join_a := point(-.027,10.,31.82)
	var join_b := point(-.765,11.48,31.82)
	hill.span(join_a,join_b,.36,3.535,"ridge_stone")
	hill.span(join_a+Vector3.UP*1.819,join_b+Vector3.UP*1.819,.399,.108,"938e80")
	var vine := preload("res://world/nature/BankPlants.gd").new()
	hill.add_child(vine)
	vine.transform = Transform3D(Basis(-DOWN,Vector3.UP,-SIDE),point(-.18,7.64,33.756))
	vine.leaves.rng.seed = 2271
	for i in 23:
		var drop := .37+.94*pow(cos(.26*i),2.)*vine.leaves.rng.randf_range(.52,1.23)
		vine.tendril(vine,Vector3(-1.31+i*.12,0,0),drop,i*1.7,true)
	vine.finish_bank()

static func upper_verge(hill: Node3D) -> void:
	# 반사경 뒤로 내민 얇은 포장 끝을 받친다. 윗길 안쪽의 얕은 화단까지 같은 높이다.
	hill.span(Vector3(46.065,32.878,-97.044),Vector3(47.265,32.878,-96.857),
		.874,1.45,"ridge_stone")
	hill.span(Vector3(46.06,33.62,-97.043),Vector3(47.28,33.62,-96.856),.914,.085,"938e80")
	hill.piece(Vector3(46.813,33.245,-97.512),Vector3(.92,.75,.734),"ridge_stone")
	hill.piece(Vector3(46.811,33.616,-97.504),Vector3(.963,.098,.765),"938e80")
	hill.fence([[45.97,97.38,33.01],[46.25,98.23,33.01],[46.48,99.26,33.01]],false,false,true)
	hill.tile_beds.append_array([["kaki",TREE.x,TREE.y,TREE.z,.73,4.81],
		["shrub",45.28,32.76,-96.96,.57,.45],["shrub",45.76,32.73,-97.12,.7,1.32],
		["shrub",43.83,32.71,-96.57,.54,2.13],["ajisai",44.51,32.75,-96.74,.96,.83],
		["ajisai",43.31,32.73,-96.57,.84,-1.31],["shrub",41.02,32.7,-96.43,.5,.64],
		["sedge",40.42,32.78,-96.48,.87,2.1],["sedge",42.86,32.74,-96.52,.87,2.8],
		["sedge",44.22,32.76,-96.75,.7,1.8],["sedge",44.91,32.79,-96.9,.93,.24]])
	for i in 3:
		var p := Vector3(46.3+i*.38,33.66,-97.075+.053*i)
		hill.tile_beds.append(["bloom",p.x,p.y,p.z,.73+.12*sin(i*4.),i*1.63])
