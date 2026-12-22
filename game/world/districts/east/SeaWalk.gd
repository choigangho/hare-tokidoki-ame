extends "res://world/districts/east/LaneMouth.gd"
## 뒷골목 어귀 양쪽의 바닷가 보도(N360·N372·N374). 둥근 모서리, 벽돌 포장, 유도블록, 전봇대와 전선.
## u는 해안도로 방향, d는 바다 쪽 거리다. 모양과 높이는 tools/world/quay.py의 shore_walk와 같은 식을 쓴다.
const SHORE_AT := Vector2(278.83,13.42)
const SHORE_X := Vector2(.8660254,.5)
const WALK_TOP := 2.32
const WALK_BACK := -8.5
const WALK_FRONT := -4.93
const CURVE := 3.3
const DROP := .19
const SIDES := [[-13.,-.1,-1.],[13.75,3.5,1.]]
const CREAM_IRON := "d8d0b4"
const POLE_WEST := Vector2(-9.4,-5.4)
const POLE_EAST := Vector2(30.8,-5.7)

func build(_world: Dictionary,_village: Node3D,height: Callable) -> void:
	for item: Array in SIDES:
		pavement(item[0],item[1],item[2])
	mouth(height)
	skins()
	wall = Transform3D.IDENTITY
	street_lamp(Vector2(5.6,-5.55))
	poles(height)
	close("SeaWalk_")

func spot(u: float,d: float,y: float) -> Vector3:
	var p := SHORE_AT+u*SHORE_X+d*Vector2(SHORE_X.y,-SHORE_X.x)
	return Vector3(p.x,y,-p.y)

# 모서리에서 along만큼 들어온 곳의 앞 연석 위치
func rim(along: float) -> float:
	var t := clampf(1.-along/CURVE,0.,1.)
	return WALK_BACK+(WALK_FRONT-WALK_BACK)*sqrt(1.-t*t)

func top(along: float,d: float) -> float:
	var r := Vector2(maxf(0.,1.-along/CURVE),(d-WALK_BACK)/(WALK_FRONT-WALK_BACK)).length()
	return WALK_TOP-DROP*clampf((3.6-along)/1.6,0.,1.)*clampf(1.-(1.-r)*3.4/1.5,0.,1.)

func pavement(outer: float,inner: float,side: float) -> void:
	var stops := PackedFloat32Array()
	for i in 23:
		stops.append(CURVE*(1.-cos(PI*.5*i/22.)))
	var length := absf(outer-inner)
	for i in range(1,9):
		stops.append(lerpf(CURVE,length,i/8.))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROWS := 14
	for i in stops.size()-1:
		for j in ROWS:
			var cell := []
			for pair: Array in [[i,j],[i+1,j],[i+1,j+1],[i,j+1]]:
				var along: float = stops[pair[0]]
				var d := lerpf(WALK_BACK,rim(along),float(pair[1])/ROWS)
				cell.append([along,d])
			for k: int in ([0,1,2,0,2,3] if side>0. else [0,2,1,0,3,2]):
				var at: Array = cell[k]
				tool.set_normal(Vector3.UP)
				tool.set_uv(Vector2(at[0],at[1]))
				tool.add_vertex(spot(inner+side*at[0],at[1],top(at[0],at[1])))
	var node := MeshInstance3D.new()
	node.name = "SeaPavers"
	node.mesh = tool.commit()
	node.material_override = pavers()
	add_child(node)
	# 연석. 윗면과 차도 쪽 옆면을 잇는다.
	wall = Transform3D.IDENTITY
	var run := 0.
	for i in stops.size()-1:
		var a: float = stops[i]
		var c: float = stops[i+1]
		var from := Vector2(a,rim(a))
		var to := Vector2(c,rim(c))
		var step := from.distance_to(to)
		var row := []
		for item: Array in [[from,a],[to,c]]:
			var p: Vector2 = item[0]
			var t := clampf(1.-(item[1] as float)/CURVE,0.,1.)
			var out := Vector2(-t/CURVE,sqrt(1.-t*t)/(WALK_FRONT-WALK_BACK)).normalized()
			var inside := p-out*.17
			inside.y = maxf(inside.y,WALK_BACK)
			var y := top(p.x,p.y)+.012
			row.append([spot(inner+side*inside.x,inside.y,top(inside.x,inside.y)+.012),spot(inner+side*p.x,p.y,y),spot(inner+side*p.x,p.y,y-.45)])
		var uv := [Vector2(run,0),Vector2(run+step,0),Vector2(run+step,.17),Vector2(run,.17)]
		var low := [Vector2(run,.17),Vector2(run+step,.17),Vector2(run+step,.62),Vector2(run,.62)]
		if side>0.:
			quad([row[1][0],row[0][0],row[0][1],row[1][1]],uv,KERB)
			quad([row[1][1],row[0][1],row[0][2],row[1][2]],low,KERB)
		else:
			quad([row[0][0],row[1][0],row[1][1],row[0][1]],uv,KERB)
			quad([row[0][1],row[1][1],row[1][2],row[0][2]],low,KERB)
		run += step
	# 바깥 끝 옆면
	var e := spot(outer,WALK_BACK,top(length,WALK_BACK))
	var f := spot(outer,WALK_FRONT,top(length,WALK_FRONT)+.012)
	var drop := Vector3.DOWN*.45
	var face := [e,f,f+drop,e+drop] if side<0. else [f,e,e+drop,f+drop]
	quad(face,[Vector2(0,0),Vector2(3.57,0),Vector2(3.57,.45),Vector2(0,.45)],KERB)

func pavers() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
varying vec2 at;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void vertex() { at = UV; }
void fragment() {
	vec2 size = vec2(.20,.10);
	vec2 p = at/size;
	p.x += .5*mod(floor(p.y),2.);
	vec2 cell = floor(p);
	vec2 f = fract(p)*size;
	vec2 edge = min(f,size-f);
	float wide = max(fwidth(at.x),fwidth(at.y));
	float seam = 1.-smoothstep(.003,.003+max(.003,wide),min(edge.x,edge.y));
	seam *= 1.-smoothstep(.02,.07,wide);
	float n = hash(cell);
	vec3 tone = mix(vec3(.31,.295,.275),vec3(.43,.41,.375),n);
	tone = mix(tone,vec3(.38,.325,.28),step(.86,hash(cell+7.3)));
	tone *= mix(1.,.45,seam);
	// 유도블록. 모서리 끝 60 cm는 점, 나머지는 긴 줄이다.
	float guide = step(-6.80,at.y)*step(at.y,-6.50)*step(1.55,at.x);
	float dots = step(at.x,2.15)*step(1.55,at.x)*step(-6.95,at.y)*step(at.y,-6.35);
	vec2 tile = fract(vec2(at.x-1.55,at.y+6.80)/.30)*.30;
	float gap = 1.-smoothstep(.003,.006+wide,min(min(tile.x,.30-tile.x),min(tile.y,.30-tile.y)));
	float line = smoothstep(.022,.014,abs(fract(tile.y/.075)-.5)*.075)*smoothstep(.0,.02,min(tile.x,.30-tile.x));
	float dot_ = smoothstep(.021,.013,length((fract(tile/.06)-.5)*.06));
	float raised = mix(line,dot_,dots);
	float yellow = max(guide,dots);
	vec3 ochre = mix(vec3(.35,.23,.09),vec3(.46,.32,.14),raised);
	ochre *= mix(1.,.55,gap)*(.90+.2*hash(floor(at/.30)));
	tone = mix(tone,ochre,yellow);
	ALBEDO = tone*(.94+.10*hash(floor(at*vec2(1.3,1.7))));
	ROUGHNESS = .88;
	SPECULAR = .25;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat

# 골목이 차도와 만나는 콘크리트 바닥과 빗물받이
func mouth(height: Callable) -> void:
	wall = Transform3D.IDENTITY
	var cache := {}
	for i in 5:
		for j in 2:
			var row := []
			var uv := []
			for pair: Array in [[i,j+1],[i+1,j+1],[i+1,j],[i,j]]:
				var u := lerpf(-.12,3.52,pair[0]/5.)
				var d: float = [-8.60,-8.0,-7.45][pair[1]]
				var p := spot(u,d,0.)
				p.y = level(Vector2(p.x,p.z),height,cache)+([.050,.036,.016][pair[1]] as float)
				row.append(p)
				uv.append(Vector2(u,d))
			quad(row,uv,KERB)
	var turn := Basis(Vector3(SHORE_X.x,0,-SHORE_X.y),Vector3.UP,Vector3(SHORE_X.y,0,SHORE_X.x))
	for at: Vector2 in [Vector2(.45,-7.15),Vector2(2.95,-7.15)]:
		var p := spot(at.x,at.y,0.)
		p.y = level(Vector2(p.x,p.z),height,cache)
		piece(p+Vector3.UP*.018,Vector3(.56,.03,.40),"8d8a80",turn)
		piece(p+Vector3.UP*.030,Vector3(.46,.02,.30),"2f3230",turn)
		for k in 9:
			piece(p+turn.x*((k-4)*.050)+Vector3.UP*.042,Vector3(.014,.012,.30),"6f726c",turn)

# 크림색 주물 가로등
func street_lamp(at: Vector2) -> void:
	var p := spot(at.x,at.y,WALK_TOP)
	feet.append(p)
	for item: Array in [[0.,.10,.19],[.10,.62,.115],[.62,.70,.145],[.70,3.15,.062],[3.15,3.23,.11],[3.68,3.76,.20],[3.76,3.90,.12],[3.90,4.02,.035]]:
		rod(p+Vector3.UP*(item[0] as float),p+Vector3.UP*(item[1] as float),item[2],CREAM_IRON)
	rod(p+Vector3.UP*3.23,p+Vector3.UP*3.68,.150,"efe9d2")
	for k in 6:
		var out := Vector3(cos(TAU*k/6.),0,sin(TAU*k/6.))*.155
		rod(p+out+Vector3.UP*3.21,p+out+Vector3.UP*3.70,.012,CREAM_IRON)

func post(p: Vector3,turn: Basis) -> void:
	for i in 6:
		rod(p+Vector3.UP*i*1.9,p+Vector3.UP*(i+1)*1.9,.170-i*.012,"8b8880")
	for y: float in [8.9,9.7,10.6]:
		piece(p+Vector3.UP*y,Vector3(1.9,.09,.09),"6b6f6c",turn)
		for x: float in [-.85,-.45,.45,.85]:
			var foot := p+turn.x*x+Vector3.UP*(y+.05)
			rod(foot,foot+Vector3.UP*.17,.045,"dddbd0")
	rod(p+turn.x*.42+Vector3.UP*7.75,p+turn.x*.42+Vector3.UP*8.55,.24,"a7aba7")
	piece(p+turn.z*.2+Vector3.UP*2.6,Vector3(.24,.42,.12),"8d918d",turn)
	for i in 9:
		piece(p+Vector3.UP*(2.4+i*.55),Vector3(.44,.022,.022),"55585a",turn if i%2 else Basis(turn.z,Vector3.UP,-turn.x))

func strand(a: Vector3,c: Vector3,slack: float,w: float) -> void:
	var last := a
	var count := maxi(8,ceili(a.distance_to(c)/1.6))
	for i in range(1,count+1):
		var t := float(i)/count
		var next := a.lerp(c,t)-Vector3.UP*4.*slack*t*(1.-t)
		span(last,next,w,w,"2f3031")
		last = next

func poles(height: Callable) -> void:
	var west := spot(POLE_WEST.x,POLE_WEST.y,WALK_TOP)
	var east := spot(POLE_EAST.x,POLE_EAST.y,0.)
	east.y = level(Vector2(east.x,east.z),height,{})
	var along := (east-west)*Vector3(1,0,1)
	along = along.normalized()
	var across := along.cross(Vector3.UP)
	var turn := Basis(across,Vector3.UP,across.cross(Vector3.UP))
	for p: Vector3 in [west,east]:
		feet.append(p)
		post(p,turn)
	for y: float in [8.9,9.7,10.6]:
		for x: float in [-.85,-.45,.45,.85]:
			var lift := across*x+Vector3.UP*(y+.20)
			strand(west+lift,east+lift,.85+absf(x)*.18,.020)
	# 낮은 통신선 다발
	for k in 3:
		var lift := across*(.18+k*.07)+Vector3.UP*(7.1-k*.22)
		strand(west+lift,east+lift,.80+k*.09,.032 if k==1 else .020)
	# 집으로 내려가는 인입선과 골목을 비스듬히 건너는 선
	var bakery := Vector3(270.6,9.3,-18.35)
	var corner := Vector3(274.50,8.9,-20.95)
	var fish := Vector3(285.2,8.55,-27.1)
	for k in 2:
		var gap := Vector3.UP*k*.16
		strand(west-across*.45+Vector3.UP*8.6+gap,bakery+gap,.18,.018)
		strand(west+across*.45+Vector3.UP*8.2+gap,corner+gap,.30,.018)
		strand(east-across*.45+Vector3.UP*8.2+gap,fish+gap,.45,.018)
	for k in 4:
		strand(corner+Vector3.UP*(k*.17-.1),Vector3(274.70+.05*k,8.20-k*.16,-34.1),.22+k*.07,.020)
