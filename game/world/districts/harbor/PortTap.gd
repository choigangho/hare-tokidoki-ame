extends "res://world/buildings/Structure.gd"
## 화단 맞은편 외벽. 낮은 물받이와 벽걸이 호스.
const BASE := Vector3(62.063,33.6,-89.555)
const FRAME := Basis(Vector3.UP,-.746)
const FAUCET := "968e72"
const HOSE := "386e68"
const CEMENT := "948d7d"
const IRON := "4f5251"

static func blocked(at: Vector2) -> bool:
	var p := (Vector3(at.x,BASE.y,at.y)-BASE)*FRAME
	return p.x>-.55 and p.x<.56 and p.z>-.02 and p.z<.68

var stone: Texture2D

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in [CEMENT,"625c52","a89e8a"] and stone:
		mat.albedo_texture = stone
		mat.uv1_world_triplanar = true
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE*2.25
		mat.albedo_color *= Color(1.41,1.41,1.41)
		mat.roughness = .49 if tint=="625c52" else .88
	elif tint==FAUCET:
		mat.metallic = .54
		mat.roughness = .37
	return mat

func build(aggregate: Texture2D) -> void:
	stone = aggregate
	transform = Transform3D(FRAME,BASE)
	var pipes := {}
	piece(Vector3(0,.068,.267),Vector3(.71,.152,.445),CEMENT)
	piece(Vector3(0,.145,.265),Vector3(.612,.007,.369),"625c52")
	for s: float in [-1.,1.]:
		piece(Vector3(.33*s,.186,.267),Vector3(.05,.099,.446),CEMENT)
		piece(Vector3(0,.186,.267+s*.2),Vector3(.61,.099,.046),CEMENT)
	tube(pipes,Vector3(.17,.151,.351),.046,.005,IRON)
	for i in range(-2,3):
		piece(Vector3(.17+i*.013,.155,.351),Vector3(.006,.003,.069),FAUCET)
	# 물때가 밴 하부 줄눈과 배수관
	for y: float in [.018,.158]:
		piece(Vector3(0,y,.491),Vector3(.699,.008,.004),"625c52")
	tube(pipes,Vector3(.224,.075,.062),.038,.194,IRON,0,PI*.5)
	piece(Vector3(0,.431,.061),Vector3(.087,.936,.105),"a89e8a")
	tube(pipes,Vector3(0,.781,.117),.045,.023,IRON,0,PI*.5)
	tube(pipes,Vector3(0,.781,.193),.021,.148,FAUCET,0,PI*.5)
	tube(pipes,Vector3(0,.789,.187),.029,.069,FAUCET)
	tube(pipes,Vector3(0,.83,.187),.011,.062,IRON)
	tube(pipes,Vector3(0,.86,.187),.013,.116,FAUCET,PI*.5)
	tube(pipes,Vector3(0,.75,.258),.018,.081,FAUCET)
	tube(pipes,Vector3(0,.711,.258),.023,.02,IRON)
	piece(Vector3(.388,.914,.066),Vector3(.047,.039,.188),IRON)
	piece(Vector3(.388,.948,.15),Vector3(.047,.098,.02),IRON)
	var coil := TorusMesh.new()
	coil.inner_radius = .161
	coil.outer_radius = .182
	coil.rings = 32
	coil.ring_segments = 7
	coil.material = part_material(HOSE)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = coil
	batch.instance_count = 5
	for i in 5:
		var scale_xy := 1.+.056*sin(i*3.7)
		var axes := Basis(Vector3.RIGHT,PI*.5)*Basis.from_scale(Vector3(scale_xy,1.,1./scale_xy))
		batch.set_instance_transform(i,Transform3D(axes,Vector3(.388+.013*cos(i*2.),.936-.182/scale_xy,.036+.021*i)))
	var holder := MultiMeshInstance3D.new()
	holder.multimesh = batch
	add_child(holder)
	tube(pipes,Vector3(.571,.59,.126),.01,.346,HOSE,.058)
	tube(pipes,Vector3(.583,.399,.126),.016,.061,FAUCET,.058)
	finish_tubes(pipes,10)
	finish_parts()
