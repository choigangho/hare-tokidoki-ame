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
const SIDES := [[-13.,-.1,-1.],[44.6,3.5,1.],[76.,48.75,1.]]
const BEND_RATE := .104
const CREAM_IRON := "d8d0b4"
const POLES := [Vector2(-9.4,-5.4),Vector2(24.9,-3.32),Vector2(40.4,-1.72),Vector2(57.,.02)]

func source(skin: String) -> Array:
	if skin==KERB:
		# 어두운 아스팔트 옆에서 뜨지 않게 때 탄 콘크리트 빛으로 낮춘다.
		return ["p_conc_rough",1.6,"8f8c84"]
	return super.source(skin)

func build(_world: Dictionary,_village: Node3D,height: Callable) -> void:
	for item: Array in SIDES:
		pavement(item[0],item[1],item[2],height)
	mouth(height)
	skins()
	wall = Transform3D.IDENTITY
	street_lamp(Vector2(5.6,-5.55))
	street_lamp(Vector2(36.6,-2.10))
	street_lamp(Vector2(65.5,.90))
	poles(height)
	lane_wires()
	things().finish()
	close("SeaWalk_")

func spot(u: float,d: float,y: float) -> Vector3:
	var p := SHORE_AT+u*SHORE_X+d*Vector2(SHORE_X.y,-SHORE_X.x)
	return Vector3(p.x,y,-p.y)

func near_line(u: float) -> float:
	return WALK_BACK+BEND_RATE*maxf(0.,u-12.5)

func road_line(u: float) -> float:
	return WALK_FRONT+BEND_RATE*maxf(0.,u-5.5)

func top(u: float,d: float,round_from: float) -> float:
	var back := near_line(u)
	var r := Vector2(maxf(0.,1.-round_from/CURVE),(d-back)/(road_line(u)-back)).length()
	return WALK_TOP-DROP*clampf((3.6-round_from)/1.6,0.,1.)*clampf(1.-(1.-r)*3.4/1.5,0.,1.)

func pavement(outer: float,inner: float,side: float,height: Callable) -> void:
	var length := absf(outer-inner)
	var closed := side>0.
	var stops := PackedFloat32Array()
	for i in 23:
		stops.append(CURVE*(1.-cos(PI*.5*i/22.)))
	var last := length-(CURVE if closed else 0.)
	var count := ceili((last-CURVE)/1.1)
	for i in range(1,count+1):
		stops.append(lerpf(CURVE,last,float(i)/count))
	if closed:
		for i in range(1,23):
			stops.append(length-CURVE*(1.-sin(PI*.5*i/22.)))
	# 연석 바깥 선. x는 모서리에서 잰 길이, y는 바다 쪽 거리
	var rim := PackedVector2Array()
	var ends := PackedFloat32Array()
	for a: float in stops:
		var from_end := minf(a,length-a) if closed else a
		var t := clampf(1.-from_end/CURVE,0.,1.)
		var u := inner+side*a
		ends.append(from_end)
		rim.append(Vector2(a,lerpf(near_line(u),road_line(u),sqrt(1.-t*t))))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROWS := 14
	for i in stops.size()-1:
		for j in ROWS:
			var cell := []
			for pair: Array in [[i,j],[i+1,j],[i+1,j+1],[i,j+1]]:
				var u := inner+side*stops[pair[0]]
				cell.append([u,lerpf(near_line(u),rim[pair[0]].y,float(pair[1])/ROWS),stops[pair[0]],ends[pair[0]]])
			for k: int in ([0,1,2,0,2,3] if side>0. else [0,2,1,0,3,2]):
				var at: Array = cell[k]
				tool.set_normal(Vector3.UP)
				tool.set_uv(Vector2(at[2],at[1]-road_line(at[0])+WALK_FRONT))
				tool.add_vertex(spot(at[0],at[1],top(at[0],at[1],at[3])))
	var node := MeshInstance3D.new()
	node.name = "SeaPavers"
	node.mesh = tool.commit()
	var mat := pavers()
	mat.set_shader_parameter("last",length-1.55 if closed else 1000.)
	node.material_override = mat
	add_child(node)
	# 연석 윗면과 옆면, 그 앞의 콘크리트 빗물받이
	wall = Transform3D.IDENTITY
	var rows := []
	var cache := {}
	for i in stops.size():
		var tangent := (rim[mini(i+1,rim.size()-1)]-rim[maxi(i-1,0)]).normalized()
		var out := Vector2(-tangent.y,tangent.x)
		var p := rim[i]
		var u := inner+side*p.x
		var inside := p-out*.17
		inside.y = maxf(inside.y,near_line(u))
		var y := top(u,p.y,ends[i])+.012
		var far := spot(inner+side*(p.x+out.x*.48),p.y+out.y*.48,0.)
		far.y = level(Vector2(far.x,far.z),height,cache)+.014
		var foot := spot(u,p.y,far.y+.006)
		rows.append([spot(inner+side*inside.x,inside.y,top(u,inside.y,ends[i])+.012),spot(u,p.y,y),spot(u,p.y,y-.45),foot,far])
	var run := 0.
	for i in stops.size()-1:
		var step := rim[i].distance_to(rim[i+1])
		var a: Array = rows[i+1] if side>0. else rows[i]
		var c: Array = rows[i] if side>0. else rows[i+1]
		quad([a[0],c[0],c[1],a[1]],[Vector2(run,0),Vector2(run+step,0),Vector2(run+step,.17),Vector2(run,.17)],KERB)
		quad([a[1],c[1],c[2],a[2]],[Vector2(run,.17),Vector2(run+step,.17),Vector2(run+step,.62),Vector2(run,.62)],KERB)
		if ends[i]>1.2:
			quad([a[3],c[3],c[4],a[4]],[Vector2(run,.7),Vector2(run+step,.7),Vector2(run+step,1.18),Vector2(run,1.18)],KERB)
		run += step
	if not closed:
		var e := spot(outer,WALK_BACK,WALK_TOP)
		var f := spot(outer,WALK_FRONT,WALK_TOP+.012)
		quad([e,f,f+Vector3.DOWN*.45,e+Vector3.DOWN*.45],[Vector2(0,0),Vector2(3.57,0),Vector2(3.57,.45),Vector2(0,.45)],KERB)

func pavers() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
#define PART_KIND 2
varying vec2 at;
uniform float last = 1000.;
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
	vec3 tone = mix(vec3(.110,.096,.087),vec3(.168,.145,.130),n);
	tone = mix(tone,vec3(.160,.116,.094),step(.86,hash(cell+7.3)));
	tone *= mix(1.,.45,seam);
	// 유도블록. 모서리 끝 60 cm는 점, 나머지는 긴 줄이다.
	float guide = step(-6.80,at.y)*step(at.y,-6.50)*step(1.55,at.x)*step(at.x,last);
	float dots = (step(at.x,2.15)*step(1.55,at.x)+step(last-.60,at.x)*step(at.x,last))*step(-6.95,at.y)*step(at.y,-6.35);
	vec2 tile = fract(vec2(at.x-1.55,at.y+6.80)/.30)*.30;
	float gap = 1.-smoothstep(.003,.006+wide,min(min(tile.x,.30-tile.x),min(tile.y,.30-tile.y)));
	float line = smoothstep(.022,.014,abs(fract(tile.y/.075)-.5)*.075)*smoothstep(.0,.02,min(tile.x,.30-tile.x));
	float dot_ = smoothstep(.021,.013,length((fract(tile/.06)-.5)*.06));
	float raised = mix(line,dot_,dots);
	float yellow = max(guide,dots);
	vec3 ochre = mix(vec3(.26,.170,.068),vec3(.35,.24,.105),raised);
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
	for at: Vector2 in [Vector2(.45,-7.15),Vector2(2.95,-7.15),Vector2(16.4,-3.52),Vector2(30.2,-2.09)]:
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
	turned(p,[[0.,.20],[.07,.20],[.10,.165],[.17,.155],[.22,.13],[.50,.105],[.60,.125],[.66,.125],[.72,.082],[1.02,.066],[1.07,.090],[1.12,.066],[3.02,.052],[3.07,.085],[3.12,.055],[3.18,.10],[3.24,.115]],CREAM_IRON)
	# 가운데가 부푼 둥근 유리등과 골진 뚜껑
	turned(p,[[3.24,.105],[3.32,.175],[3.42,.225],[3.52,.240],[3.62,.220],[3.70,.170]],"efe9d2")
	HareLamps.mark(self,p+Vector3.UP*3.50,Vector3(.46,.40,.46))
	turned(p,[[3.68,.225],[3.71,.240],[3.76,.200],[3.83,.130],[3.88,.070],[3.92,.045],[3.95,.062],[3.98,.040],[4.06,.006]],CREAM_IRON)
	for k in 8:
		var out := Vector3(cos(TAU*k/8.),0,sin(TAU*k/8.))
		var last := p+out*.108+Vector3.UP*3.24
		for item: Array in [[.178,3.32],[.228,3.42],[.243,3.52],[.223,3.62],[.180,3.70]]:
			var next := p+out*(item[0] as float)+Vector3.UP*(item[1] as float)
			rod(last,next,.008,CREAM_IRON)
			last = next
	# 밑동의 세로 홈
	for k in 10:
		var out := Vector3(cos(TAU*k/10.),0,sin(TAU*k/10.))
		rod(p+out*.122+Vector3.UP*.23,p+out*.103+Vector3.UP*.50,.010,"c2b998")

# 물레로 깎은 듯한 모양. profile은 [높이, 반지름]을 아래에서 위로 적는다.
func turned(p: Vector3,profile: Array,tint: String) -> void:
	const AROUND := 20
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size()-1:
		var low: Array = profile[i]
		var high: Array = profile[i+1]
		var rise: float = high[0]-low[0]
		var flare: float = low[1]-high[1]
		for k in AROUND:
			var a := Vector3(cos(TAU*k/AROUND),0,sin(TAU*k/AROUND))
			var c := Vector3(cos(TAU*(k+1)/AROUND),0,sin(TAU*(k+1)/AROUND))
			for item: Array in [[a,low],[c,high],[a,high],[a,low],[c,low],[c,high]]:
				var out: Vector3 = item[0]
				tool.set_normal((out*rise+Vector3.UP*flare).normalized())
				tool.add_vertex(p+out*(item[1][1] as float)+Vector3.UP*(item[1][0] as float))
	tool.set_material(part_material(tint))
	var node := MeshInstance3D.new()
	node.name = "StreetLampPart"
	node.mesh = tool.commit()
	add_child(node)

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
	# 소품의 전선은 카메라를 보는 띠라 네모 막대보다 가늘어 보인다.
	things().wire(a,c,slack,w*1.5)

func poles(height: Callable) -> void:
	var foot := []
	for at: Vector2 in POLES:
		foot.append(spot(at.x,at.y,WALK_TOP))
	var across := []
	for i in foot.size():
		var way: Vector3 = (foot[mini(i+1,foot.size()-1)]-foot[maxi(i-1,0)])*Vector3(1,0,1)
		across.append(way.normalized().cross(Vector3.UP))
		var side: Vector3 = across[i]
		feet.append(foot[i])
		post(foot[i],Basis(side,Vector3.UP,side.cross(Vector3.UP)))
	for i in foot.size()-1:
		var a: Vector3 = foot[i]
		var c: Vector3 = foot[i+1]
		var slack := a.distance_to(c)/40.
		for y: float in [8.9,9.7,10.6]:
			for x: float in [-.85,-.45,.45,.85]:
				strand(a+across[i]*x+Vector3.UP*(y+.20),c+across[i+1]*x+Vector3.UP*(y+.20),(.85+absf(x)*.18)*slack,.024)
		# 낮은 통신선 다발
		for k in 3:
			var lift := Vector3.UP*(7.1-k*.22)
			strand(a+across[i]*(.18+k*.07)+lift,c+across[i+1]*(.18+k*.07)+lift,(.80+k*.09)*slack,.034 if k==1 else .024)
	# 가운데 전봇대의 노란 줄무늬, 변압기, 주차 금지 표지, 보안등
	var mid: Vector3 = foot[1]
	var turn := Basis(across[1],Vector3.UP,(across[1] as Vector3).cross(Vector3.UP))
	rod(mid+Vector3.UP*.45,mid+Vector3.UP*1.15,.182,"d9a92c")
	for k in 8:
		var way := Vector3(cos(TAU*k/8.),0,sin(TAU*k/8.))
		piece(mid+way*.172+Vector3.UP*.80,Vector3(.055,.70,.055),"25272a",Basis(Vector3.UP,-TAU*k/8.))
	rod(mid-turn.x*.42+Vector3.UP*7.75,mid-turn.x*.42+Vector3.UP*8.55,.24,"a7aba7")
	for sign: float in [-1.,1.]:
		var plate := mid+turn.z*sign*.20+Vector3.UP*3.05
		rod(plate-turn.z*.01,plate+turn.z*.01,.30,"b23a34")
		rod(plate-turn.z*.014,plate+turn.z*.014,.245,"2d4f93")
		piece(plate,Vector3(.055,.50,.034),"b23a34",Basis(turn.z,PI*.25)*turn)
	piece(mid+turn.x*.55+Vector3.UP*5.6,Vector3(.72,.10,.20),"e4e2d6",turn)
	# 집으로 내려가는 인입선과 골목을 비스듬히 건너는 선
	var west: Vector3 = foot[0]
	var bakery := Vector3(270.6,9.3,-18.35)
	var corner := Vector3(274.50,8.9,-20.95)
	var fish := Vector3(285.2,8.55,-27.1)
	var tower := Vector3(294.9,9.0,-31.1)
	for k in 2:
		var gap := Vector3.UP*k*.16
		strand(west-across[0]*.45+Vector3.UP*8.6+gap,bakery+gap,.18,.022)
		strand(west+across[0]*.45+Vector3.UP*8.2+gap,corner+gap,.30,.022)
		strand(mid-across[1]*.45+Vector3.UP*8.2+gap,fish+gap,.30,.022)
		strand(mid-across[1]*.45+Vector3.UP*7.4+gap,tower+gap,.06,.022)
	for k in 4:
		strand(corner+Vector3.UP*(k*.17-.1),Vector3(274.70+.05*k,8.20-k*.16,-34.1),.22+k*.07,.022)

# 뒷골목 머리 위 전선(N310~N361). 골함석집 옆 전봇대에서 검은 집과 다다미 가게 모서리를 거쳐 빵집으로 간다.
# 높이는 사진의 눈높이에서 어림했고, 지붕 처마에 닿지 않게 골목 안쪽으로 1 m쯤 띄운다.
func lane_wires() -> void:
	var stops := [Vector3(269.05,10.15,-59.6),Vector3(270.55,9.55,-49.3),Vector3(272.15,9.05,-40.4),Vector3(274.62,8.12,-34.1)]
	for i in stops.size()-1:
		var a: Vector3 = stops[i]
		var c: Vector3 = stops[i+1]
		# 굵은 통신선 묶음 둘과 그 둘레의 가는 선
		for k in 9:
			var up := Vector3((k%3-1)*.13,-.12*k,(k%2)*.06)
			strand(a+up,c+up,.12+.06*((k*2+i)%4),[.060,.022,.030,.020,.048,.022,.034,.020,.026][k])
	# 벽에서 내민 쇠팔이 전선을 받친다.
	for item: Array in [[stops[1],Vector3(271.45,9.35,-49.15)],[stops[2],Vector3(273.25,8.85,-40.1)]]:
		var tip: Vector3 = item[0]
		var root: Vector3 = item[1]
		span(root,tip-Vector3.UP*.12,.05,.05,"6d716f")
		span(root-Vector3.UP*.55,tip-Vector3.UP*.16,.03,.03,"6d716f")
		for k in 3:
			rod(tip+Vector3((k-1)*.10,-.13,0),tip+Vector3((k-1)*.10,.02,0),.028,"d6d3c6")
	# 서쪽 집들로 비스듬히 건너가는 인입선
	for item: Array in [[Vector3(269.4,9.75,-56.0),Vector3(266.9,8.2,-53.2)],[Vector3(270.5,9.35,-49.3),Vector3(268.2,8.7,-46.4)],
			[Vector3(272.1,8.8,-40.4),Vector3(269.9,8.25,-41.7)],[Vector3(272.1,8.7,-40.4),Vector3(271.1,8.4,-36.6)],[Vector3(274.6,7.7,-34.1),Vector3(272.6,7.2,-32.0)]]:
		for k in 2:
			strand(item[0]+Vector3.DOWN*k*.09,item[1]+Vector3.DOWN*k*.12,.14+.05*k,.022)
