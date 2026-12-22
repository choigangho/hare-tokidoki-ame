extends "res://world/districts/east/SeaWalk.gd"
## 바다 쪽 보도와 화강암 돌담(N383). 벤치·화단·배는 Quay.gd가 만들고 여기서는 바닥 띠, 연석, 돌담, 가로등을 더한다.
## 돌담 높이 84 cm는 벤치에 앉은 눈에서 등대와 배가 가려지지 않는 값이다.
const DECK_HALF := 17.72
const CURB_OUT := 5.25
const PAVE_IN := 5.42
const PAVE_OUT := 7.95
const STONE_IN := 15.40
const STONE_OUT := 15.80
const CAP_LOW := .72
const CAP_TOP := .84
# 배에 오르내리는 틈. 이 사이에만 철 난간이 남는다.
const LANDING := [.6,4.2]
const STONES := ["stone_a","stone_b","stone_c"]
const CAPSTONE := "stone_cap"
# 쉼터 동쪽 보도. 연석은 차선을, 돌담은 6도 휜 울타리 선을 따른다. tools/world/quay.py와 같은 값이다.
const CURB := [[17.7,5.25],[18.,5.25],[20.,5.29],[22.,5.65],[24.,6.16],[26.,6.68],[28.,7.19],[30.,7.70],[32.,7.93],[36.,8.34],[40.,8.76],[44.,9.19]]
const EAST_WALL := 8.45
const PIER_WALK_END := 43.
const LAMP_GREEN := "7d8d86"
const BUOYS := [[-14.5,19.8,.24,"d86a38"],[-13.2,21.6,.20,"dedbd0"],[-16.8,23.4,.22,"2d3133"],[-8.6,28.4,.24,"d86a38"],[-6.1,30.2,.20,"dedbd0"],
	[-3.4,27.2,.18,"dedbd0"],[8.8,29.6,.24,"d86a38"],[10.6,31.0,.20,"2d3133"],[13.4,20.2,.22,"dedbd0"],[15.2,21.8,.22,"d86a38"],[24.6,25.2,.20,"dedbd0"],[27.4,27.6,.24,"d86a38"]]
const BOATS := [[-11.8,24.6,.16,1.],[11.4,25.4,-.10,.92],[20.2,29.8,.22,1.06]]

var floats: Array[Node3D] = []
var rest: Array[Vector3] = []
var clock := 0.

func source(skin: String) -> Array:
	match skin:
		"stone_a":
			return ["p_granite_tread",1.3,"e6e6e6"]
		"stone_b":
			return ["p_granite_tread",1.1,"c6c8ca"]
		"stone_c":
			return ["p_granite_tread",1.5,"f4efe6"]
		CAPSTONE:
			return ["p_granite_tread",.9,"ffffff"]
	return super.source(skin)

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	pavement_strip(height)
	sea_wall()
	east_walk(height)
	for u: float in [-14.6,12.8]:
		harbor_lamp(Vector2(u,5.92))
	lids()
	skins()
	close("SeaSide_")
	moor(village.get_parent())

# 깎은 돌은 모서리마다 면이 꺾여 보이게 한다.
func quad(points: Array,uv: Array,skin: String) -> void:
	if not sheets.has(skin):
		var fresh := SurfaceTool.new()
		fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
		fresh.set_smooth_group(-1)
		sheets[skin] = fresh
	super.quad(points,uv,skin)

# 부두 좌표. land가 참이면 도로에서 바다를 볼 때 보이는 면이다.
func face_to(land: bool) -> void:
	var side := Vector3(SHORE_X.x,0,-SHORE_X.y)*(-1. if land else 1.)
	wall = Transform3D(Basis(side,Vector3.UP,side.cross(Vector3.UP)),spot(0.,0.,WALK_TOP))

func pavement_strip(height: Callable) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in [0,1,2,0,2,3]:
		var at: Vector2 = [Vector2(-DECK_HALF,PAVE_IN),Vector2(DECK_HALF,PAVE_IN),Vector2(DECK_HALF,PAVE_OUT),Vector2(-DECK_HALF,PAVE_OUT)][k]
		tool.set_normal(Vector3.UP)
		# 유도블록 줄이 바다 쪽에서 1/4 지점에 오도록 무늬를 옮긴다.
		tool.set_uv(Vector2(at.x+DECK_HALF+1.30,at.y-14.0))
		tool.add_vertex(spot(at.x,at.y,WALK_TOP+.011))
	var node := MeshInstance3D.new()
	node.name = "HarborPavers"
	node.mesh = tool.commit()
	var mat := pavers()
	mat.shader.code = sea_code(mat.shader.code)
	mat.set_shader_parameter("last",1000.)
	node.material_override = mat
	add_child(node)
	# 연석과 도로 높이의 빗물받이
	wall = Transform3D.IDENTITY
	var cache := {}
	var last := []
	for i in 37:
		var u := lerpf(-DECK_HALF-.2,DECK_HALF+.2,i/36.)
		var row := [spot(u,PAVE_OUT+.09,WALK_TOP+.013),spot(u,PAVE_OUT,WALK_TOP+.013),spot(u,PAVE_IN,WALK_TOP+.015),spot(u,CURB_OUT-.03,WALK_TOP+.015),spot(u,CURB_OUT-.03,WALK_TOP-.6)]
		var far := spot(u,CURB_OUT-.27,0.)
		far.y = level(Vector2(far.x,far.z),height,cache)+.013
		row.append(Vector3(row[4].x,far.y+.004,row[4].z))
		row.append(far)
		if i:
			var x0 := (i-1)*.99
			var x1 := i*.99
			for item: Array in [[0,1,0.,.09],[2,3,.2,.40],[3,4,.40,1.0],[5,6,1.1,1.47]]:
				quad([last[item[1]],row[item[1]],row[item[0]],last[item[0]]],[Vector2(x0,item[3]),Vector2(x1,item[3]),Vector2(x1,item[2]),Vector2(x0,item[2])],KERB)
				quad([row[item[1]],last[item[1]],last[item[0]],row[item[0]]],[Vector2(x1,item[3]),Vector2(x0,item[3]),Vector2(x0,item[2]),Vector2(x1,item[2])],KERB)
		last = row

# 크기가 제각각인 돌로 면을 나눈다.
func split(rect: Rect2,rng: RandomNumberGenerator,out: Array) -> void:
	var wide := rect.size.x
	var tall := rect.size.y
	if wide>1.05 or (wide>.62 and wide>tall*1.5 and rng.randf()<.55):
		var t := rng.randf_range(.36,.64)
		split(Rect2(rect.position,Vector2(wide*t,tall)),rng,out)
		split(Rect2(rect.position+Vector2(wide*t,0),Vector2(wide*(1.-t),tall)),rng,out)
	elif tall>.50 or (tall>.34 and rng.randf()<.35):
		var t := rng.randf_range(.34,.66)
		split(Rect2(rect.position,Vector2(wide,tall*t)),rng,out)
		split(Rect2(rect.position+Vector2(0,tall*t),Vector2(wide,tall*(1.-t))),rng,out)
	else:
		out.append(rect)

func masonry(x0: float,x1: float,low: float,z: float,seed_index: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_index
	b((x0+x1)*.5,(low+CAP_LOW)*.5,z-.05,x1-x0,CAP_LOW-low,.06,"56534c")
	var blocks := []
	split(Rect2(x0,low,x1-x0,CAP_LOW-low),rng,blocks)
	for r: Rect2 in blocks:
		var skin: String = STONES[rng.randi()%3]
		var a := r.position+Vector2(.006,.006)
		var c := r.end-Vector2(.006,.006)
		var out := z+rng.randf_range(.0,.022)
		var shift := Vector2(rng.randf(),rng.randf())*3.
		var e := .016
		var ring_ := [Vector3(a.x,a.y,z-.03),Vector3(c.x,a.y,z-.03),Vector3(c.x,c.y,z-.03),Vector3(a.x,c.y,z-.03)]
		var top_ := [Vector3(a.x+e,a.y+e,out),Vector3(c.x-e,a.y+e,out),Vector3(c.x-e,c.y-e,out),Vector3(a.x+e,c.y-e,out)]
		var uv := []
		for p: Vector3 in top_:
			uv.append(Vector2(p.x,-p.y)+shift)
		quad(top_,uv,skin)
		for k in 4:
			var n := (k+1)%4
			quad([ring_[k],ring_[n],top_[n],top_[k]],[uv[k]+Vector2(.02,.02),uv[n]+Vector2(.02,.02),uv[n],uv[k]],skin)

func sea_wall() -> void:
	var runs := [[-DECK_HALF,LANDING[0]],[LANDING[1],DECK_HALF]]
	for i in 2:
		var u0: float = runs[i][0]
		var u1: float = runs[i][1]
		face_to(true)
		var land := wall
		face_to(false)
		stone_run(land,wall,u0,u1,STONE_IN,STONE_OUT,3831+i)
	wall = Transform3D.IDENTITY

func stone_run(land: Transform3D,sea: Transform3D,u0: float,u1: float,inner: float,outer: float,seed_index: int) -> void:
	wall = land
	masonry(-u1,-u0,.0,-inner,seed_index)
	wall = sea
	masonry(u0,u1,.10,outer,seed_index+10)
	# 양 끝 마구리
	for u: float in [u0,u1]:
		var sign_x := 1. if u==u1 else -1.
		b(u-sign_x*.03,CAP_LOW*.5,(inner+outer)*.5,.06,CAP_LOW,outer-inner-.02,"a39d92")
	# 덮개돌. 이음새를 두고 살짝 내민다.
	var count := roundi((u1-u0)/.78)
	var z0 := inner-.045
	var z1 := outer+.045
	for k in count:
		var a := lerpf(u0,u1,float(k)/count)+.004-(.03 if k==0 else 0.)
		var c := lerpf(u0,u1,float(k+1)/count)-.004+(.03 if k==count-1 else 0.)
		var s := Vector2(k*.37,k*.61)
		var e := .012
		quad([Vector3(a+e,CAP_TOP,z1-e),Vector3(c-e,CAP_TOP,z1-e),Vector3(c-e,CAP_TOP,z0+e),Vector3(a+e,CAP_TOP,z0+e)],[s,s+Vector2(c-a,0),s+Vector2(c-a,-.49),s+Vector2(0,-.49)],CAPSTONE)
		quad([Vector3(a,CAP_LOW,z1),Vector3(c,CAP_LOW,z1),Vector3(c-e,CAP_TOP,z1-e),Vector3(a+e,CAP_TOP,z1-e)],[s,s+Vector2(c-a,0),s+Vector2(c-a,-.12),s+Vector2(0,-.12)],CAPSTONE)
		quad([Vector3(c,CAP_LOW,z0),Vector3(a,CAP_LOW,z0),Vector3(a+e,CAP_TOP,z0+e),Vector3(c-e,CAP_TOP,z0+e)],[s,s+Vector2(c-a,0),s+Vector2(c-a,-.12),s+Vector2(0,-.12)],CAPSTONE)
		quad([Vector3(c,CAP_LOW,z1),Vector3(c,CAP_LOW,z0),Vector3(c-e,CAP_TOP,z0+e),Vector3(c-e,CAP_TOP,z1-e)],[s,s+Vector2(.49,0),s+Vector2(.49,-.12),s+Vector2(0,-.12)],CAPSTONE)
		quad([Vector3(a,CAP_LOW,z0),Vector3(a,CAP_LOW,z1),Vector3(a+e,CAP_TOP,z1-e),Vector3(a+e,CAP_TOP,z0+e)],[s,s+Vector2(.49,0),s+Vector2(.49,-.12),s+Vector2(0,-.12)],CAPSTONE)

func curb_at(u: float) -> float:
	for i in CURB.size()-1:
		if u<=CURB[i+1][0]:
			return lerpf(CURB[i][1],CURB[i+1][1],clampf((u-CURB[i][0])/(CURB[i+1][0]-CURB[i][0]),0.,1.))
	return CURB[-1][1]

func wall_line(u: float) -> float:
	return EAST_WALL+BEND_RATE*(u-18.)

func east_walk(height: Callable) -> void:
	wall = Transform3D.IDENTITY
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cache := {}
	var last := []
	var before := []
	for i in 53:
		var u := lerpf(DECK_HALF,PIER_WALK_END+.12,i/52.)
		var y := WALK_TOP+lerpf(.011,.042,clampf((u-DECK_HALF)/.5,0.,1.))
		var curb := curb_at(u)
		var row := []
		for j in 9:
			var d := lerpf(curb+.17,wall_line(u)-.17,j/8.)
			row.append([spot(u,d,y),Vector2(u-DECK_HALF+2.8,d-wall_line(u)-5.58)])
		var far := spot(u,curb-.24,0.)
		far.y = level(Vector2(far.x,far.z),height,cache)+.013
		var edge := spot(u,curb-.03,0.)
		var line_ := [spot(u,curb+.17,y+.004),Vector3(edge.x,y+.004,edge.z),Vector3(edge.x,y-.6,edge.z),Vector3(edge.x,far.y+.004,edge.z),far]
		if i:
			for j in 8:
				for pair: Array in [[last,j],[row,j],[row,j+1],[last,j],[row,j+1],[last,j+1]]:
					tool.set_normal(Vector3.UP)
					tool.set_uv(pair[0][pair[1]][1])
					tool.add_vertex(pair[0][pair[1]][0])
			var x0 := (i-1)*.49
			var x1 := i*.49
			for item: Array in [[0,1,.2,.40],[1,2,.40,1.0],[3,4,1.1,1.31]]:
				quad([before[item[1]],line_[item[1]],line_[item[0]],before[item[0]]],[Vector2(x0,item[3]),Vector2(x1,item[3]),Vector2(x1,item[2]),Vector2(x0,item[2])],KERB)
				quad([line_[item[1]],before[item[1]],before[item[0]],line_[item[0]]],[Vector2(x1,item[3]),Vector2(x0,item[3]),Vector2(x0,item[2]),Vector2(x1,item[2])],KERB)
		last = row
		before = line_
	var node := MeshInstance3D.new()
	node.name = "HarborPaversEast"
	node.mesh = tool.commit()
	var mat := pavers()
	mat.shader.code = sea_code(mat.shader.code)
	mat.set_shader_parameter("last",PIER_WALK_END-DECK_HALF+2.4)
	node.material_override = mat
	add_child(node)
	# 휜 울타리 선 위의 돌담
	var from := spot(18.08,wall_line(18.08),WALK_TOP+.02)
	var to := spot(PIER_WALK_END+.1,wall_line(PIER_WALK_END+.1),WALK_TOP+.02)
	var way := (to-from).normalized()
	stone_run(Transform3D(Basis(-way,Vector3.UP,(-way).cross(Vector3.UP)),from),Transform3D(Basis(way,Vector3.UP,way.cross(Vector3.UP)),from),0.,from.distance_to(to),-.20,.20,3871)
	wall = Transform3D.IDENTITY
	harbor_lamp(Vector2(29.5,curb_at(29.5)+.42))
	# 보도가 끝나는 곳의 쇠기둥과 사슬
	var tops := []
	for k in 3:
		var p := spot(PIER_WALK_END,lerpf(curb_at(PIER_WALK_END)+.25,wall_line(PIER_WALK_END)-.35,k/2.),WALK_TOP+.03)
		rod(p,p+Vector3.UP*.78,.045,"4a5452")
		rod(p+Vector3.UP*.78,p+Vector3.UP*.84,.058,"d8b13a")
		tops.append(p+Vector3.UP*.68)
	for k in 2:
		var a: Vector3 = tops[k]
		for n in range(1,9):
			var t := n/8.
			var next: Vector3 = (tops[k] as Vector3).lerp(tops[k+1],t)-Vector3.UP*.5*t*(1.-t)
			rod(a,next,.011,"6d726c")
			a = next

func sea_code(code: String) -> String:
	return code.replace("vec2(.20,.10)","vec2(.30,.15)").replace("vec3(.31,.295,.275),vec3(.43,.41,.375)","vec3(.33,.33,.325),vec3(.45,.45,.44)")

# 회녹색 주물 가로등
func harbor_lamp(at: Vector2) -> void:
	var p := spot(at.x,at.y,WALK_TOP)
	feet.append(p)
	for item: Array in [[0.,.10,.21],[.10,.78,.125],[.78,.86,.155],[.86,1.5,.082],[1.5,1.56,.105],[1.56,3.75,.066],[3.75,3.83,.12],[4.34,4.42,.23],[4.42,4.58,.14],[4.58,4.72,.035]]:
		rod(p+Vector3.UP*(item[0] as float),p+Vector3.UP*(item[1] as float),item[2],LAMP_GREEN)
	rod(p+Vector3.UP*3.83,p+Vector3.UP*4.34,.160,"efe9d2")
	for k in 6:
		var out := Vector3(cos(TAU*k/6.),0,sin(TAU*k/6.))*.168
		rod(p+out+Vector3.UP*3.80,p+out+Vector3.UP*4.37,.013,LAMP_GREEN)

# 보도의 둥근 맨홀과 연석 앞 빗물받이 쇠판
func lids() -> void:
	for at: Vector2 in [Vector2(-8.4,6.35),Vector2(6.6,6.20)]:
		var p := spot(at.x,at.y,WALK_TOP)
		rod(p+Vector3.UP*.004,p+Vector3.UP*.016,.34,"2f3132")
		rod(p+Vector3.UP*.004,p+Vector3.UP*.018,.27,"8c8c88")

# 잔잔한 물 위의 작은 배와 부표
func moor(town: Node) -> void:
	var dock := town.find_child("Quay",true,false) as Node3D
	if dock and dock.get("boat"):
		for item: Array in BOATS:
			var boat := (dock.boat as Node3D).duplicate() as Node3D
			boat.name = "MooredBoat"
			add_child(boat)
			var facing := Basis(Vector3.UP,dock.global_rotation.y+(item[2] as float))
			boat.global_transform = Transform3D(facing.scaled(Vector3.ONE*(item[3] as float)),spot(item[0],item[1],.25))
			floats.append(boat)
	for item: Array in BUOYS:
		var ball := MeshInstance3D.new()
		ball.name = "Buoy"
		var mesh := SphereMesh.new()
		mesh.radius = item[2]
		mesh.height = (item[2] as float)*2.
		mesh.radial_segments = 20
		mesh.rings = 10
		mesh.material = part_material(item[3])
		ball.mesh = mesh
		add_child(ball)
		ball.global_position = spot(item[0],item[1],.05)
		floats.append(ball)
	for node: Node3D in floats:
		rest.append(node.position)

func _process(delta: float) -> void:
	clock += delta
	for i in floats.size():
		floats[i].position.y = rest[i].y+.045*sin(clock*1.35+i*1.7)+.018*sin(clock*2.2+i)
