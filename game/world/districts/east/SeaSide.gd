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
const ROAD_PAINT := "road_paint"
const LAMP_GREEN := "7d8d86"
const BUOYS := [[-14.5,19.8,.24,"d86a38"],[-13.2,21.6,.20,"dedbd0"],[-16.8,23.4,.22,"2d3133"],[-8.6,28.4,.24,"d86a38"],[-6.1,30.2,.20,"dedbd0"],
	[-3.4,27.2,.18,"dedbd0"],[8.8,29.6,.24,"d86a38"],[10.6,31.0,.20,"2d3133"],[13.4,20.2,.22,"dedbd0"],[15.2,21.8,.22,"d86a38"],[24.6,25.2,.20,"dedbd0"],[29.2,29.6,.24,"d86a38"],[-15.4,30.4,.20,"d86a38"],[-12.6,31.8,.18,"dedbd0"],[17.6,28.0,.20,"d86a38"],[24.0,33.4,.22,"2d3133"]]
const BOATS := [[-11.8,24.6,.16,1.],[11.4,25.4,-.10,.92],[20.2,29.8,.22,1.06],[-18.2,27.4,-.12,.88],[-9.4,33.2,.30,1.10],[14.8,32.6,-.24,1.02],[27.0,26.4,.08,.90],[31.4,33.0,-.18,1.12]]
const TAR := "tar"
const PATCH := "patch"
# 차도를 다시 메운 자리 [u, d, 길이, 너비]와 도로를 가로지르는 금의 u
const PATCHES := [[14.5,-1.35,5.4,.95],[31.,2.05,7.2,1.10],[47.5,1.10,3.2,1.6],[-9.5,2.3,4.6,.85]]
const CRACKS := [-12.6,-6.4,9.2,19.6,25.3,37.8,42.1,52.4]
const LIDS := [[1.75,-5.95,"manhole"],[7.6,-1.9,"manhole_plain"],[12.2,2.35,"manhole"],[27.6,-.65,"manhole"],[40.6,3.55,"manhole_plain"]]

var floats: Array[Node3D] = []
var rest: Array[Vector3] = []
var clock := 0.

func source(skin: String) -> Array:
	match skin:
		"stone_a":
			return ["p_mortar_spray",1.6,"c8b7a2"]
		"stone_b":
			return ["p_mortar_spray",1.3,"b0a393"]
		"stone_c":
			return ["p_mortar_spray",1.8,"d6c8b3"]
		TAR:
			return ["p_asphalt_fine",1.3,"2f343b"]
		PATCH:
			return ["p_asphalt_fine",1.6,"666f7b"]
		CAPSTONE:
			return ["p_mortar_spray",1.2,"d3ccbf"]
		ROAD_PAINT:
			return ["p_mortar_spray",2.2,"e4e2d8"]
	return super.source(skin)

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	pavement_strip(height)
	sea_wall()
	east_walk(height)
	diamonds(height)
	for u: float in [-14.6,12.8]:
		harbor_lamp(Vector2(u,5.92))
	lids()
	road_wear(height)
	crossing_sign(Vector2(5.6,-5.55))
	things().finish()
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
	return code.replace("vec2(.20,.10)","vec2(.30,.15)").replace("vec3(.178,.150,.134),vec3(.262,.220,.196)","vec3(.205,.207,.210),vec3(.300,.300,.300)").replace("vec3(.245,.172,.138)","vec3(.225,.214,.206)").replace("vec3(.35,.23,.09),vec3(.46,.32,.14)","vec3(.27,.205,.135),vec3(.35,.275,.185)")

# 회녹색 주물 가로등
# 등이 둘 달린 가로등. 두 등은 도로를 따라 놓인다.
func harbor_lamp(at: Vector2) -> void:
	var p := spot(at.x,at.y,WALK_TOP)
	feet.append(p)
	for item: Array in [[0.,.07,.25],[.07,.16,.21],[.16,.22,.18],[.22,.95,.135],[.95,1.01,.165],[1.01,1.10,.14],[1.10,1.17,.11],[1.17,3.72,.062],[3.72,3.79,.085],[3.79,4.02,.045],[4.02,4.08,.065]]:
		rod(p+Vector3.UP*(item[0] as float),p+Vector3.UP*(item[1] as float),item[2],LAMP_GREEN)
	# 밑동의 세로 홈
	for k in 10:
		var out := Vector3(cos(TAU*k/10.),0,sin(TAU*k/10.))*.135
		rod(p+out+Vector3.UP*.24,p+out+Vector3.UP*.92,.020,"8f9e96")
	var along := Vector3(SHORE_X.x,0,-SHORE_X.y).rotated(Vector3.UP,.10)
	for side: float in [-1.,1.]:
		var arm := p+along*side*.56+Vector3.UP*3.82
		rod(p+Vector3.UP*3.80,arm,.026,LAMP_GREEN)
		var last := p+along*side*.05+Vector3.UP*3.50
		for k in range(1,6):
			var t := k/5.
			var next := p+along*side*lerpf(.05,.42,t)+Vector3.UP*(3.50+.30*sin(t*PI*.5))
			rod(last,next,.017,LAMP_GREEN)
			last = next
		rod(arm-Vector3.UP*.16,arm-Vector3.UP*.07,.018,LAMP_GREEN)
		rod(arm-Vector3.UP*.07,arm+Vector3.UP*.05,.042,LAMP_GREEN)
		rod(arm+Vector3.UP*.05,arm+Vector3.UP*.26,.030,LAMP_GREEN)
		rod(arm+Vector3.UP*.26,arm+Vector3.UP*.30,.10,LAMP_GREEN)
		lantern(arm+Vector3.UP*.30)

# 위가 넓은 네모 등갓. 유리 네 면, 모서리 살, 뾰족한 뚜껑
func lantern(foot: Vector3) -> void:
	var turn := Basis(Vector3.UP,atan2(SHORE_X.y,SHORE_X.x)+.10+PI*.25)
	for item: Array in [[.135,.215,.40,.20,"efe9d2"],[.29,.05,.13,.465,LAMP_GREEN]]:
		var cone := CylinderMesh.new()
		cone.bottom_radius = item[0]
		cone.top_radius = item[1]
		cone.height = item[2]
		cone.radial_segments = 4
		cone.rings = 1
		var node := MeshInstance3D.new()
		node.name = "HarborLantern"
		node.mesh = cone
		node.material_override = part_material(item[4])
		add_child(node)
		node.transform = Transform3D(turn,foot+Vector3.UP*(item[3] as float))
	for k in 4:
		var out := turn*Vector3(sin(TAU*k/4.),0,cos(TAU*k/4.))
		rod(foot+out*.14,foot+out*.225+Vector3.UP*.40,.013,LAMP_GREEN)
	rod(foot+Vector3.UP*.52,foot+Vector3.UP*.62,.024,LAMP_GREEN)

# 횡단보도가 앞에 있다는 차도의 마름모 표시
func diamonds(height: Callable) -> void:
	wall = Transform3D.IDENTITY
	var cache := {}
	for at: Vector2 in [Vector2(43.,6.62),Vector2(60.,8.62)]:
		var way := Vector2(1.,BEND_RATE).normalized()
		var across := Vector2(-way.y,way.x)
		var outer := []
		var inner := []
		for corner: Vector2 in [Vector2(-2.5,0),Vector2(0,.75),Vector2(2.5,0),Vector2(0,-.75)]:
			for item: Array in [[outer,1.,1.],[inner,.74,.62]]:
				var uv := at+way*corner.x*(item[1] as float)+across*corner.y*(item[2] as float)
				var p := spot(uv.x,uv.y,0.)
				p.y = level(Vector2(p.x,p.z),height,cache)+.016
				(item[0] as Array).append(p)
		for k in 4:
			var n := (k+1)%4
			var face := [outer[k],outer[n],inner[n],inner[k]]
			var up: Vector3 = (face[1]-face[0]).cross(face[2]-face[0])
			if up.y<0.:
				face.reverse()
			quad(face,[Vector2(0,0),Vector2(2.5,0),Vector2(2.,.3),Vector2(.4,.3)],ROAD_PAINT)

# 보도의 둥근 맨홀과 연석 앞 빗물받이 쇠판
func lids() -> void:
	for at: Vector2 in [Vector2(-8.4,6.35),Vector2(6.6,6.20)]:
		var p := spot(at.x,at.y,WALK_TOP)
		rod(p+Vector3.UP*.004,p+Vector3.UP*.016,.34,"2f3132")
		rod(p+Vector3.UP*.004,p+Vector3.UP*.018,.27,"8c8c88")

# 차도에 얇게 붙이는 조각. 한 변이 50 cm를 넘지 않게 나눠 바닥 굴곡을 따른다.
func road_strip(line_: Array,wide: float,skin: String,lift: float,height: Callable,cache: Dictionary) -> void:
	var last := []
	var run := 0.
	var rows := maxi(1,ceili(wide/.5))
	for i in line_.size():
		var at: Vector2 = line_[i]
		var way: Vector2 = (line_[mini(i+1,line_.size()-1)]-line_[maxi(i-1,0)]).normalized()
		var across := Vector2(-way.y,way.x)
		var row := []
		for j in rows+1:
			var uv := at+across*wide*(float(j)/rows-.5)
			var p := spot(uv.x,uv.y,0.)
			p.y = level(Vector2(p.x,p.z),height,cache)+lift
			row.append(p)
		if i:
			var next := run+at.distance_to(line_[i-1])
			for j in rows:
				var v0 := wide*j/rows
				var v1 := wide*(j+1)/rows
				quad([row[j],last[j],last[j+1],row[j+1]],[Vector2(next,v0),Vector2(run,v0),Vector2(run,v1),Vector2(next,v1)],skin)
			run = next
		last = row

# 메운 자국, 역청으로 때운 금, 맨홀. 도로가 u 12.5부터 살짝 휘어 d도 함께 옮긴다.
func road_wear(height: Callable) -> void:
	wall = Transform3D.IDENTITY
	var cache := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 378
	for item: Array in PATCHES:
		var count := ceili((item[2] as float)/.5)
		var body := []
		var sides := [[],[]]
		for i in count+1:
			var u: float = item[0]+item[2]*i/count
			var at := Vector2(u,item[1]+BEND_RATE*maxf(0.,u-12.5))
			body.append(at)
			for k in 2:
				(sides[k] as Array).append(at+Vector2(-BEND_RATE if u>12.5 else 0.,1.).normalized()*(k-.5)*(item[3] as float))
		road_strip(body,item[3],PATCH,.007,height,cache)
		for k in 2:
			road_strip(sides[k],.045,TAR,.010,height,cache)
		for u: float in [item[0],item[0]+item[2]]:
			var d: float = item[1]+BEND_RATE*maxf(0.,u-12.5)
			var half := Vector2(-BEND_RATE if u>12.5 else 0.,1.).normalized()*(item[3] as float)*.5
			road_strip([Vector2(u,d)-half,Vector2(u,d),Vector2(u,d)+half],.045,TAR,.010,height,cache)
	for u0: float in CRACKS:
		var line_ := []
		var u := u0
		var d := road_line(u0)+1.3
		while d<curb_at(u0)-1.2:
			line_.append(Vector2(u,d))
			d += rng.randf_range(.22,.42)
			u += rng.randf_range(-.17,.17)
		if line_.size()>2:
			road_strip(line_,rng.randf_range(.028,.050),TAR,.009,height,cache)
	for item: Array in LIDS:
		var p := spot(item[0],item[1],0.)
		p.y = level(Vector2(p.x,p.z),height,cache)+.008
		things().put(item[2],Transform3D(Basis(Vector3.UP,(item[0] as float)*.7),p),"b7a89a")

# 가로등에 단 횡단보도 표지. 글자 없이 줄무늬와 걷는 사람만 그린다.
func crossing_sign(at: Vector2) -> void:
	var p := spot(at.x,at.y,WALK_TOP+2.62)
	for side: float in [-1.,1.]:
		var x := Vector3(SHORE_X.x,0,-SHORE_X.y)*side
		wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),p)
		for plate: Array in [[.40,.088,"e9ebea"],[.365,.092,"2f62a8"]]:
			flat([Vector2(-plate[0],-.62*plate[0]),Vector2(plate[0],-.62*plate[0]),Vector2(0,1.18*plate[0])],plate[1],plate[2])
		for k in 4:
			b(-.15+k*.10,-.155,.096,.055,.075,.004,"e9ebea")
		disc(Vector3(.005,.17,.096),.034,.004,"e9ebea")
		limb(Vector2(.0,.135),Vector2(-.01,.01),.050)
		limb(Vector2(-.01,.02),Vector2(.065,-.10),.028)
		limb(Vector2(-.01,.02),Vector2(-.075,-.10),.028)
		limb(Vector2(.0,.11),Vector2(.07,.035),.022)
		limb(Vector2(.0,.11),Vector2(-.065,.04),.022)
	wall = Transform3D.IDENTITY
	for y: float in [-.12,.16]:
		rod(p+Vector3.UP*(y-.02),p+Vector3.UP*(y+.02),.078,"8d918d")

func limb(a: Vector2,c: Vector2,w: float) -> void:
	var way := (c-a).normalized()*w*.5
	var out := Vector2(-way.y,way.x)
	flat([a-way-out,c+way-out,c+way+out,a-way+out],.098,"e9ebea")

# 앞면만 있는 얇은 판
func flat(points: Array,z: float,tint: String) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(1,points.size()-1):
		for p: Vector2 in [points[0],points[k+1],points[k]]:
			tool.set_normal(wall.basis.z)
			tool.add_vertex(wall*Vector3(p.x,p.y,z))
	tool.set_material(part_material(tint))
	var node := MeshInstance3D.new()
	node.name = "CrossingSign"
	node.mesh = tool.commit()
	add_child(node)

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
