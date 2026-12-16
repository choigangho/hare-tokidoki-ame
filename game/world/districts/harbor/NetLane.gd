extends "res://world/buildings/Shop.gd"
## 창고 뒤 옛길과 해안도로 사이. 남쪽 조선소의 크레인을 향해 길을 비워 둔다.
const PATH := [Vector2(187.53,-4.18),Vector2(187.91,-2.51),Vector2(188.28,-.83),
	Vector2(188.94,.89),Vector2(189.86,2.51),Vector2(190.65,4.11),Vector2(191.34,6.02),
	Vector2(191.65,7.74),Vector2(192.03,9.87),Vector2(192.26,11.95)]
const RACK := [Vector2(186.61,-1.34),Vector2(187.91,2.23),Vector2(189.45,5.95)]
const WOOD := "79563e"
const LINE := "b29e72"
const IRON := "5f6965"
const RED := "d36236"
const SEAT := Vector3(195.45,2.74,20.75)
const FRAME := Basis(Vector3.UP,.23)
const REST := SEAT+FRAME.z*.09+Vector3.UP*1.25
const VIEW := REST+Vector3(8.6,-.6,18.)
const EDGE := [Vector2(189.,26.),Vector2(208.8,18.98)]
var pipes := {}

static func by_seat(eye: Vector3) -> bool:
	var p := (eye-SEAT)*FRAME
	return absf(p.x)<1. and absf(p.y-1.56)<.35 and p.z>.41 and p.z<1.28

func rest_stop(walker: HareWalk) -> void:
	for side: float in [-.71,.71]:
		var foot := SEAT+FRAME.x*side
		for z: float in [-.17,.17]:
			tube(pipes,foot+FRAME.z*z+Vector3.UP*.135,.036,.5,IRON)
		piece(foot+Vector3.UP*.384,Vector3(.08,.054,.49),IRON,FRAME)
		span(foot-FRAME.z*.17+Vector3.UP*.36,foot-FRAME.z*.29+Vector3.UP*.87,.052,.048,IRON)
	for i in 5:
		piece(SEAT+FRAME*Vector3(0,.438,(i-2)*.1),Vector3(1.9,.054,.09),WOOD,FRAME)
		walker.pots.append(SEAT+FRAME.x*(i-2)*.4)
	for i in 3:
		piece(SEAT+FRAME*Vector3(0,.603+i*.113,-.19-i*.026),Vector3(1.9,.097,.043),WOOD,FRAME.rotated(FRAME.x,-.23))
	# 바닷가 도로 위 낮은 목책. 앉은 시선 아래로 수평선을 남긴다.
	walker.net_edge = PackedVector2Array(EDGE)
	var previous := Vector3.ZERO
	for i in 13:
		var p: Vector2 = EDGE[0].lerp(EDGE[1],i/12.)
		var base := Vector3(p.x,walker.grid_height(p),p.y)
		tube(pipes,base+Vector3.UP*.239,.055,.89,WOOD)
		if i>0:
			span(previous+Vector3.UP*.563,base+Vector3.UP*.563,.072,.086,WOOD)
		previous = base

func part_material(tint: String) -> Material:
	if tint==WOOD:
		return joinery(tint)
	return super.part_material(tint)

func build(walker: HareWalk,wood: Texture2D,soil: ShaderMaterial) -> void:
	timber = wood
	soil.set_shader_parameter("net_path",PackedVector2Array(PATH))
	var ends := PackedVector3Array()
	for i in RACK.size():
		var at: Vector2 = RACK[i]
		var base := Vector3(at.x,walker.grid_height(at),at.y)
		var h := 1.82 if i!=1 else 2.014
		var top := base+Vector3.UP*h
		ends.append(top)
		tube(pipes,base+Vector3.UP*(h*.5-.06),.061,h+.52,WOOD)
		tube(pipes,base,.136,.394,"918b7e")
		tube(pipes,top+Vector3.UP*.185,.066,.036,IRON)
		for j in 5:
			tube(pipes,top+Vector3.UP*(j-2)*.017,.072,.015,LINE)
		if i>0:
			net(ends[i-1],top,i)
	rest_stop(walker)
	grass(walker)
	finish_parts()
	finish_tubes(pipes)
	for node: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		node.visibility_range_end = 58.
		node.visibility_range_end_margin = 6.

# 골을 따라 폭이 줄어드는 그물. 윗줄은 기둥에 고정되고 아랫자락만 바람에 흔들린다.
func knot(a: Vector3,b: Vector3,u: float,v: float,index: int) -> Vector3:
	var width := a.distance_to(b)
	var axis := a.direction_to(b)
	var wave := sin(u*TAU*5.+v*.7)+.46*sin(u*TAU*9.-v*.92)
	var drop := (1.38 if index==1 else 1.074)+.075*wave+.092*cos(u*8.+index)
	var p := a.lerp(b,u)+Vector3.DOWN*(.67*u*(1.-u)+v*drop)
	p += axis.cross(Vector3.UP)*(.044*wave+.11*sin(PI*v))*v
	return p+axis*(.5-u)*width*.114*v

func net(a: Vector3,b: Vector3,index: int) -> void:
	var fabric := SurfaceTool.new()
	fabric.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dye := Color("2e6366" if index==1 else "55776b")
	# 두 개의 대각선 실을 띠로 엮는다. 매듭 위치는 같은 격자를 사용한다.
	const COLS := 64
	const ROWS := 23
	var side := a.direction_to(b).cross(Vector3.UP)
	for i in range(2,COLS-1):
		var u := float(i)/COLS
		for j in ROWS:
			var v := float(j)/ROWS
			var p := knot(a,b,u,v,index)
			for k: int in [-1,1]:
				if i+k<2 or i+k>COLS-2 or (i+j)%2!=0:
					continue
				var q := knot(a,b,float(i+k)/COLS,float(j+1)/ROWS,index)
				var offset := p.direction_to(q).cross(side).normalized()*.0037
				var color := dye.lightened(.065*(1.+sin(i*.49+j*.24))).srgb_to_linear()
				for n: int in [0,1,2,1,3,2]:
					var t := v if n<2 else float(j+1)/ROWS
					fabric.set_uv(Vector2(.123*t*t,0.))
					fabric.set_color(color)
					fabric.add_vertex((p if n<2 else q)+offset*(1. if n%2 else -1.))
	fabric.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Petals.gdshader")
	fabric.set_material(mat)
	var panel := MeshInstance3D.new()
	panel.mesh = fabric.commit()
	add_child(panel)
	for i in 32:
		var p := knot(a,b,float(i)/32.,0.,index)
		var q := knot(a,b,float(i+1)/32.,0.,index)
		span(p,q,.019,.019,LINE)
		if i%4==2:
			var buoy := MeshInstance3D.new()
			var shell := SphereMesh.new()
			shell.radius = .055
			shell.height = .153
			shell.radial_segments = 10
			shell.rings = 5
			shell.material = part_material(RED if (i+index)%8<5 else PAPER)
			buoy.mesh = shell
			buoy.position = p
			buoy.basis = Basis(Quaternion(Vector3.UP,p.direction_to(q)))
			add_child(buoy)

func grass(walker: HareWalk) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2429126
	var roots: Array[Transform3D] = []
	for i in range(1,PATH.size()-1):
		var a: Vector2 = PATH[i]
		var b: Vector2 = PATH[i+1]
		var normal := a.direction_to(b).rotated(PI/2)
		for j in 16:
			var p := a.lerp(b,rng.randf())+normal*rng.randf_range(1.02,2.)*(1. if j%2 else -1.)
			var h := walker.grid_height(p)
			if not is_finite(h) or p.y>9.4 or sin(3.*p.x+p.y*1.7)<-.55:
				continue
			roots.append(Transform3D(Basis(Vector3.UP,j*1.41)*rng.randf_range(.39,1.14),Vector3(p.x,h-.039,p.y)))
	# 목책을 따라 풀이 듬성듬성 길게 남은 자리.
	var edge: Vector2 = EDGE[1]-EDGE[0]
	var inward := edge.normalized().rotated(-PI/2)
	for i in 40:
		var at: Vector2 = EDGE[0]+edge*rng.randf()
		if sin(at.x*1.8)+cos(at.y*4.1)<-.41:
			continue
		for j in 8:
			var p := at+edge.normalized()*rng.randf_range(-.44,.44)+inward*rng.randf_range(-.28,.66)
			var h := walker.grid_height(p)
			if is_finite(h):
				roots.append(Transform3D(Basis(Vector3.UP,j*1.7)*rng.randf_range(.54,1.45),Vector3(p.x,h-.045,p.y)))
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.mesh = HareBorder.new().build(false,false)
	group.instance_count = roots.size()
	for i in roots.size():
		group.set_instance_transform(i,roots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = group
	add_child(node)
