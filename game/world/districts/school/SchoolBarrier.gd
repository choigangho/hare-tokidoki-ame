extends "res://world/buildings/Structure.gd"
## 차도 쪽이 -X. 기둥을 지나는 단면 하나를 앞뒤 구간에서 함께 쓴다.
const PROFILE := [Vector2(.036,.377),Vector2(.033,.397),Vector2(-.036,.444),
	Vector2(-.041,.458),Vector2(-.041,.478),Vector2(-.035,.491),Vector2(.028,.531),
	Vector2(.028,.545),Vector2(-.035,.585),Vector2(-.041,.598),Vector2(-.041,.618),
	Vector2(-.036,.632),Vector2(.033,.679),Vector2(.036,.699)]
const PAINT := "bbbcb1"
const STEEL := "777972"
var pipes := {}
var sheet := SurfaceTool.new()
var curb := SurfaceTool.new()
var distance_m := 0.

func disc(p: Vector3,axis: Vector3,radius: float,depth: float,tint: String) -> void:
	if not pipes.has(tint):
		pipes[tint] = []
	var frame := Basis.looking_at(axis)*Basis(Vector3.RIGHT,PI/2)
	pipes[tint].append(Transform3D(frame*Basis.from_scale(Vector3(radius,depth,radius)),p))

func support(p: Vector3,frame: Basis,reflector: bool) -> void:
	tube(pipes,p+Vector3.UP*.265,.056,.9,PAINT)
	tube(pipes,p+Vector3.UP*.017,.068,.21,STEEL)
	tube(pipes,p+Vector3.UP*.717,.059,.023,PAINT)
	piece(p+frame*Vector3(-.054,.538,0),Vector3(.046,.105,.113),STEEL,frame)
	for h: float in [.46,.612]:
		disc(p+frame*Vector3(-.138,h,0),frame.x,.017,.012,STEEL)
	if reflector:
		tube(pipes,p+Vector3.UP*.784,.015,.14,STEEL)
		var hub := p+Vector3.UP*.866
		disc(hub,frame.z,.065,.039,PAINT)
		disc(hub+frame.z*.021,frame.z,.052,.008,"d98227")
		disc(hub-frame.z*.021,frame.z,.052,.008,"efe8cc")

func run(a: Vector3,u: Vector3,b: Vector3,v: Vector3) -> void:
	var next := distance_m+a.distance_to(b)
	for j in range(1,PROFILE.size()):
		var low: Vector2 = PROFILE[j-1]
		var high: Vector2 = PROFILE[j]
		var p := a+u*low.x+Vector3.UP*low.y
		var q := b+v*low.x+Vector3.UP*low.y
		var r := b+v*high.x+Vector3.UP*high.y
		var s := a+u*high.x+Vector3.UP*high.y
		var corners := [p,q,r,s]
		var uv := [Vector2(distance_m,low.y),Vector2(next,low.y),Vector2(next,high.y),Vector2(distance_m,high.y)]
		for k in [0,1,2,0,2,3]:
			sheet.set_uv(uv[k])
			sheet.add_vertex(corners[k])
	distance_m = next

func build(line: PackedVector3Array,turn_count: int,grain: Texture2D) -> PackedVector3Array:
	curb.begin(Mesh.PRIMITIVE_TRIANGLES)
	curb.set_smooth_group(-1)
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	sheet.set_smooth_group(-1)
	var edge := PackedVector3Array()
	var across := PackedVector3Array()
	var prior := PackedVector3Array()
	for i in range(line.size()):
		var foot := line[i]
		var tangent := line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]
		tangent.y = 0.
		var frame := Basis.looking_at(tangent)
		if turn_count==0 or (i not in [3,5] and (i<=turn_count or i>=turn_count+14)):
			support(foot,frame,i==0 or i==line.size()-1 or (i>=6 and (i-turn_count)%3==0))
		if i<=turn_count and turn_count>0:
			var section := PackedVector3Array()
			for offset: Vector2 in [Vector2(-.112,-.24),Vector2(-.112,.061),Vector2(-.101,.076),
					Vector2(.101,.076),Vector2(.112,.061),Vector2(.112,-.24)]:
				section.append(foot+frame.x*offset.x+Vector3.UP*offset.y)
			if i==0 or i==turn_count:
				for j in range(2,section.size()):
					for k in ([0,j-1,j] if i==0 else [0,j,j-1]):
						curb.add_vertex(section[k])
			if i>0:
				for j in range(1,section.size()):
					for point in [prior[j-1],section[j-1],section[j],prior[j-1],section[j],prior[j]]:
						curb.add_vertex(point)
			prior = section
		edge.append(foot-frame.x*.093)
		across.append(frame.x)
	# 양 끝은 차도 밖으로 반원을 그려 감는다.
	for end in [0,-1]:
		var p := edge[end]
		var u := across[end]
		var outward := u.cross(Vector3.UP)*(1. if end==0 else -1.)
		for k in range(1,11):
			var angle := k*PI/10.
			var axis := u*cos(angle)-outward*sin(angle)
			var at := p+(u-axis)*.127
			if end==0:
				edge.insert(0,at)
				across.insert(0,axis)
			else:
				edge.append(at)
				across.append(axis)
	for i in range(1,edge.size()):
		# 운동장 구간의 충돌선은 유지하고, 철판 대신 SchoolSideGate의 그물과 난간을 쓴다.
		var post := i-10 # 시작 곡면에 삽입한 열 점 제외
		if turn_count==0 or post<=turn_count or post>turn_count+14:
			run(edge[i-1],across[i-1],edge[i],across[i])
	sheet.generate_normals()
	var panel := MeshInstance3D.new()
	panel.mesh = sheet.commit()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/Barrier.gdshader")
	paint.set_shader_parameter("grain",grain)
	panel.material_override = paint
	add_child(panel)
	if turn_count>0:
		curb.generate_normals()
		var base := MeshInstance3D.new()
		base.mesh = curb.commit()
		var stone := ShaderMaterial.new()
		stone.shader = preload("res://shaders/Patina.gdshader")
		stone.set_shader_parameter("grain",grain)
		stone.set_shader_parameter("noise_tex",grain)
		stone.set_shader_parameter("surface_type",3)
		stone.set_shader_parameter("paint",Color("898579"))
		base.material_override = stone
		add_child(base)
	finish_tubes(pipes,14)
	finish_parts()
	# 지주 간격이 긴 곳도 높이 판정은 1.2m 이내로 나눈다.
	var collision := PackedVector3Array([edge[0]])
	for i in range(1,edge.size()):
		var n := ceili(edge[i-1].distance_to(edge[i])/1.2)
		for k in range(1,n+1):
			collision.append(edge[i-1].lerp(edge[i],float(k)/n))
	return collision
