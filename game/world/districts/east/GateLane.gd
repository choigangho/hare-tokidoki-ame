extends "res://world/districts/east/TeaLane.gd"
## 신사 동쪽 문 밖의 골목. N049·N046·N040·N037 사진에서 읽었다. 높이와 창 자리는 추정이다.
## 서쪽은 신사 터를 받치는 높은 석축과 흙벽 담, 동쪽은 골함석과 회벽을 덧댄 두 층 집들이고 바닥은 네모 타일이다.
## 길 가장자리는 tools/world/gate_lane.py와 같다.
const WEST_LINE_G := [Vector2(305.75,223.95),Vector2(305.31,225.69),Vector2(304.7,228.3),Vector2(303.95,231.5),Vector2(303.2,234.7),Vector2(302.6,237.3),Vector2(302.3,239.2),Vector2(302.25,241.2),Vector2(302.45,243.3),Vector2(302.6,244.2)]
const EAST_LINE_G := [Vector2(307.97,226.36),Vector2(305.27,237.98),Vector2(305.12,239.2),Vector2(304.95,241.4),Vector2(304.75,243.0),Vector2(304.75,244.2)]
const TILE_END := 244.2
const ZINC := "r#c9cfcb"
const STAINED := "2#b9b5a8"
const CREAM_HOUSE := "2#d9c59a"

func build_gate(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 40
	gear = HareStreetProps.new()
	gear.name = "GateGear"
	add_child(gear)
	lane_tiles()
	close("GatePave_")
	west_wall_high()
	close("GateWall_")
	# B2108의 골목 쪽과 남쪽
	frame(Vector3(305.28,0,-237.95),Vector3(.227,0,.974))
	zinc_house()
	close("GateZinc_")
	frame(Vector3(307.99,0,-226.31),Vector3(.977,0,-.214))
	zinc_side()
	close("GateSide_")
	# B2111의 골목 쪽과 북쪽
	frame(Vector3(309.0,0,-223.38),Vector3(.236,0,.972))
	cream_house_front()
	close("GateCream_")
	frame(Vector3(318.22,0,-226.29),Vector3(-.954,0,.301))
	cream_house_side()
	close("GateCreamSide_")
	frame(Vector3(305.12,0,-241.51),Vector3(.219,0,.976))
	wooden_house()
	close("GateWood_")
	wall = Transform3D.IDENTITY
	green_fence()
	lamp_and_pole()
	finish_tubes(tubes,12)
	gear.finish()
	close("GateSmall_")

func walk_y(north: float) -> float:
	const AT_N := [224.,226.,232.,239.2,244.2]
	const AT_Y := [22.60,22.56,22.66,22.90,23.05]
	for i in 4:
		if north<=AT_N[i+1]:
			return lerpf(AT_Y[i],AT_Y[i+1],clampf((north-AT_N[i])/(AT_N[i+1]-AT_N[i]),0.,1.))
	return AT_Y[4]

func edge_x(line: Array,north: float) -> float:
	for i in line.size()-1:
		if north<=line[i+1].y:
			return lerpf(line[i].x,line[i+1].x,clampf((north-line[i].y)/(line[i+1].y-line[i].y),0.,1.))
	return line[-1].x

func lane_tiles() -> void:
	var rows := []
	var from := 226.3
	while from<TILE_END-.02:
		var to := minf(from+.9,TILE_END)
		var y0 := walk_y(from)+.03
		var y1 := walk_y(to)+.03
		var a := edge_x(WEST_LINE_G,from)+.52
		var c := edge_x(WEST_LINE_G,to)+.52
		var d := edge_x(EAST_LINE_G,to)-.62
		var e := edge_x(EAST_LINE_G,from)-.62
		rows.append([[Vector3(a,y0,-from),Vector2(0,from)],[Vector3(e,y0,-from),Vector2(e-a,from)],[Vector3(d,y1,-to),Vector2(d-c,to)],[Vector3(c,y1,-to),Vector2(0,to)]])
		# 양옆의 시멘트 물길과 집 쪽 턱
		for side in 2:
			var p := Vector3(a-.30,y0-.03,-from) if side==0 else Vector3(e+.36,y0+.02,-from)
			var q := Vector3(c-.30,y1-.03,-to) if side==0 else Vector3(d+.36,y1+.02,-to)
			span(p-Vector3.UP*.10,q-Vector3.UP*.10,.62 if side==0 else .74,.22,["s#6f6c62","s#87837a"][side])
		from = to
	# 갈림길에서는 타일이 부채꼴로 넓어진다.
	rows.append([[Vector3(305.95,walk_y(224.)+.03,-224.0),Vector2(0,224.)],[Vector3(307.6,walk_y(224.)+.0,-224.15),Vector2(1.6,224.)],
		[Vector3(307.75,walk_y(226.3)-.02,-226.3),Vector2(2.,226.3)],[Vector3(305.60,walk_y(226.3)+.03,-226.3),Vector2(0,226.3)]])
	# 사진의 타일은 한 변이 23cm쯤이다. 무늬는 10.5cm 기준이라 키워 넣는다.
	for cell: Array in rows:
		for corner: Array in cell:
			corner[1] *= .46
	tile_sheet(rows,"GateTiles")
	((get_child(-1) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("base",Vector3(.262,.256,.244))
	# 이음새와 돌계단 밑으로 땅속이 비치지 않게 받친다.
	prism([Vector2(304.6,231.2),Vector2(306.6,231.2),Vector2(308.0,226.0),Vector2(305.2,226.0)],21.2,22.44,"s#6b6860")
	prism([Vector2(302.4,239.4),Vector2(305.2,239.4),Vector2(306.7,231.0),Vector2(303.9,231.0)],21.2,22.50,"s#6b6860")
	prism([Vector2(302.4,246.3),Vector2(305.4,246.3),Vector2(305.3,239.2),Vector2(302.2,239.2)],21.2,22.78,"s#6b6860")
	prism([Vector2(304.4,222.6),Vector2(305.9,224.3),Vector2(307.9,224.3),Vector2(307.9,221.9),Vector2(306.3,220.7)],21.2,22.47,"s#6b6860")
	prism([Vector2(305.6,226.4),Vector2(308.0,226.4),Vector2(308.15,225.0),Vector2(307.6,224.1),Vector2(305.7,223.9)],21.4,22.42,"s#7a766c")
	piece(Vector3(307.75,22.43,-225.35),Vector3(.8,.12,1.9),"s#827e74",Basis(Vector3.BACK,-.20))
	grate(Vector3(305.75,walk_y(227.)+.05,-227.4),Vector2(-.227,.974),Vector2(.42,.55))
	for item: Array in [[304.95,230.6],[303.95,235.2]]:
		gear.put("manhole_plain",Transform3D(Basis(Vector3.UP,.3),Vector3(item[0],walk_y(item[1])+.032,-item[1])))

static var granite_code: Shader

# 크기가 제각각인 화강암 덩어리를 줄눈 없이 맞물려 쌓은 석축. 돌마다 모서리를 깎고 배를 내민다.
# low와 high는 꺾인 점마다의 높이, inward 쪽이 길을 보는 면, lean은 바닥이 앞으로 나온 거리다.
func granite(line: Array,low: Array,high: Array,inward: float,lean: float,rows: int,title: String) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = .55
	var stops := [0.]
	for i in line.size()-1:
		stops.append(stops[-1]+(line[i] as Vector2).distance_to(line[i+1]))
	var total: float = stops[-1]
	var place := func(t: float,v: float,out: float) -> Vector3:
		var i := 0
		while i<line.size()-2 and t>stops[i+1]:
			i += 1
		var f := clampf((t-stops[i])/(stops[i+1]-stops[i]),0.,1.)
		var u: Vector2 = (line[i+1]-line[i]).normalized()
		var n := Vector2(-u.y,u.x)*inward*(out+lean*(1.-v))
		var p: Vector2 = (line[i] as Vector2).lerp(line[i+1],f)+n
		return Vector3(p.x,lerpf(lerpf(low[i],low[i+1],f),lerpf(high[i],high[i+1],f),v),-p.y)
	var seam := func(r: int,t: float) -> float:
		return float(r)/rows if r==0 or r==rows else (r+.34*noise.get_noise_2d(t*2.2,r*31.))/rows
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(title)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const TONES := ["a2a29d","8f8f8b","aeaca5","99968d","848481","a8a398"]
	# 돌의 너비는 단 높이에 맞춘다.
	var tall_row := clampf((high[0]-low[0])/rows,.28,.62)
	for r in rows:
		var t := 0.
		var skew := 0.
		while t<total-.01:
			var wide := luck.randf_range(.85,1.9)*tall_row
			if total-t-wide<.3:
				wide = total-t
			var next := 0. if t+wide>total-.01 else luck.randf_range(-.13,.13)
			var tint := Color(TONES[luck.randi()%TONES.size()])*luck.randf_range(.84,1.10)
			var proud := luck.randf_range(0.,.035)
			var bite := .035/wide
			var us := [.004/wide,bite+.01,.35,.65,.99-bite,1.-.004/wide]
			var vs := [.008,.10,.5,.90,.992]
			var grid := []
			for v: float in vs:
				var row := []
				for u: float in us:
					var s := clampf(t+skew*(v-.5)+(wide+(next-skew)*(v-.5))*u,0.,total)
					var edge: bool = u<.02 or u>.98 or v<.05 or v>.95
					var out := -.03 if edge else .03+proud+.045*noise.get_noise_2d(s*9.+r*9.,v*7.)
					row.append(place.call(s,lerpf(seam.call(r,s),seam.call(r+1,s),v),out))
				grid.append(row)
			for j in vs.size()-1:
				for i in us.size()-1:
					var q := [grid[j][i],grid[j][i+1],grid[j+1][i+1],grid[j+1][i]]
					var face: Vector3 = place.call(t+wide*.5,.5,1.)-place.call(t+wide*.5,.5,0.)
					var order := [0,1,2,0,2,3] if (q[2]-q[0]).cross(q[3]-q[1]).dot(face)<0. else [0,2,1,0,3,2]
					for k: int in order:
						tool.set_color(tint)
						tool.add_vertex(q[k])
			t += wide
			skew = next
	tool.generate_normals()
	if not granite_code:
		granite_code = Shader.new()
		granite_code.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p;
varying vec3 n;
float hash(vec2 q) { return fract(sin(dot(q,vec2(127.1,311.7)))*43758.5453); }
void vertex() {
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n = normalize(mat3(MODEL_MATRIX)*NORMAL);
}
void fragment() {
	vec2 q = abs(n.x)>abs(n.z) ? p.zy : p.xy;
	float fine = texture(grain,q*2.1).r;
	float broad = texture(grain,q*.33).r;
	float blot = texture(grain,q*vec2(.8,.6)+3.1).r;
	float near = 1.-smoothstep(.003,.012,length(fwidth(q)));
	vec3 tone = pow(COLOR.rgb,vec3(2.2));
	vec3 col = tone*(.92+2.3*(fine-.19)+1.6*(broad-.19));
	col = mix(col,col*mix(.6,1.4,hash(floor(q*170.))),.40*near);
	col = mix(col,vec3(.06,.058,.042),smoothstep(.19,.29,blot)*.38);
	// 쪼아 낸 거친 면
	float h = .018*fine+.07*broad+.004*hash(floor(q*90.))*near;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy,NORMAL);
	vec3 b = cross(NORMAL,dx);
	float det = dot(dx,a);
	NORMAL = normalize(abs(det)*NORMAL-sign(det)*(dFdx(h)*a+dFdy(h)*b));
	ALBEDO = col;
	ROUGHNESS = .94;
}"""
	var skin := ShaderMaterial.new()
	skin.shader = granite_code
	skin.set_shader_parameter("grain",grain)
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = skin
	add_child(node)
	# 돌 틈으로 보이는 어두운 속
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("37332a")
	dark.roughness = 1.
	var back := []
	for i in line.size():
		var u: Vector2 = (line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
		back.append(line[i]-Vector2(-u.y,u.x)*inward*.055)
	strip_sheet(back,low,high,inward,lean,dark,title+"Core")

func west_wall_high() -> void:
	var low := WEST_LINE_G.map(func(p: Vector2) -> float: return walk_y(p.y)-.15)
	var top := WEST_LINE_G.map(func(p: Vector2) -> float: return 25.36 if p.y<235. else 25.45)
	granite(WEST_LINE_G,low,top,-1.,.42,5,"GateStones")
	# 뒤를 막는 속돌
	for i in WEST_LINE_G.size()-1:
		var a: Vector2 = WEST_LINE_G[i]
		var c: Vector2 = WEST_LINE_G[i+1]
		var m := (a+c)*.5
		piece(Vector3(m.x-.12,24.0,-m.y),Vector3(a.distance_to(c)+.05,2.9,.20),"s#77746a",turn_of(a,c))
	# 신사 쪽은 흙벽과 기와, 북쪽은 블록담
	for i in range(0,4):
		var a: Vector2 = WEST_LINE_G[i]
		var c: Vector2 = WEST_LINE_G[i+1]
		var turn := turn_of(a,c)
		var long := a.distance_to(c)
		var m := Vector3((a.x+c.x)*.5-.12,0,-(a.y+c.y)*.5)
		piece(m+Vector3.UP*25.48,Vector3(long+.06,.24,.36),"3b3d40",turn)
		piece(m+Vector3.UP*26.06,Vector3(long+.05,.94,.28),"2#e8e4d8",turn)
		piece(m+Vector3.UP*26.55,Vector3(long+.06,.07,.60),"3b2f27",turn)
		for s: float in [-1.,1.]:
			var slant := turn*Basis(Vector3.RIGHT,s*.42)
			piece(m+Vector3.UP*26.67+turn.z*s*.20,Vector3(long+.08,.05,.46),TILE,slant)
			for j in int(long/.24):
				piece(m+Vector3.UP*26.715+turn.z*s*.20+turn.x*((j+.5)*.24-long*.5),Vector3(.075,.05,.47),"4a4e52",slant)
		piece(m+Vector3.UP*26.81,Vector3(long+.08,.13,.17),"33373a",turn)
	var blocks := gen("p_block_cmu",3.0,true,"d3d0c4")
	var tail := WEST_LINE_G.slice(4)
	for side: float in [-1.,1.]:
		strip_sheet(tail.map(func(p: Vector2) -> Vector2: return p+Vector2(-.12+side*-.07,0)),tail.map(func(_p: Vector2) -> float: return 25.35),tail.map(func(p: Vector2) -> float: return tail_top(p.y)),side*-1.,0.,blocks,"GateBlocks")
	for i in tail.size()-1:
		var a: Vector2 = tail[i]
		var c: Vector2 = tail[i+1]
		span(Vector3(a.x-.12,tail_top(a.y)+.04,-a.y),Vector3(c.x-.12,tail_top(c.y)+.04,-c.y),.24,.09,"s#a9a598")
		span(Vector3(a.x-.05,25.42,-a.y),Vector3(c.x-.05,25.42,-c.y),.34,.18,"s#a29e92")

# 블록담은 신사 뒤로 갈수록 낮아진다.
func tail_top(y: float) -> float:
	return lerpf(27.05,26.45,smoothstep(237.5,243.2,y))

# 창살을 댄 낡은 나무 창. 칸 수만큼 유리를 나눈다.
func grid_window(x: float,y: float,w: float,h: float,columns: int,z := .08) -> void:
	b(x,y,z,w+.14,h+.14,.06,"3c2a20")
	b(x,y,z+.03,w,h,.02,"6f7a74")
	for i in columns+1:
		b(x-w*.5+i*w/columns,y,z+.06,.045,h+.04,.035,"46301f")
	for k in 3:
		b(x,y-h*.5+(k+.5)*h/3.,z+.055,w,.025,.02,"46301f")

# 북쪽은 얼룩진 회벽, 갈림길 쪽은 골함석. x는 북쪽 끝에서 남쪽으로
func zinc_house() -> void:
	const L := 11.95
	b(4.15,26.7,.06,8.3,3.35,.12,STAINED)
	b(4.15,23.35,.05,8.3,1.75,.10,"r#bfc4c2")
	b(4.15,25.02,.10,8.3,.10,.20,"8f928e")
	b(10.12,25.45,.06,3.66,5.85,.12,ZINC)
	# 벽 밑으로 비스듬히 낸 이끼 낀 시멘트 턱
	for i in 9:
		piece(wall*Vector3(.5+i*.92,22.86,.34),Vector3(.91,.20,.56),["s#6c6a58","s#615f4f"][i%2],wall.basis*Basis(Vector3.RIGHT,.42))
	# 아래층 창 셋
	grid_window(1.25,24.25,1.35,1.10,4)
	grid_window(3.35,24.25,1.30,1.10,4)
	grid_window(6.75,24.20,2.45,1.22,8)
	b(6.75,23.50,.16,2.7,.06,.14,"a9aca6")
	# 위층의 창과 살
	tin_window(1.9,26.85,.12,1.55,1.05)
	for i in 9:
		b(1.22+i*.17,26.85,.26,.022,1.10,.022,"2f3b3a")
	tin_window(5.6,26.95,.12,1.35,.95)
	# 녹물 자국
	for item: Array in [[4.55,26.4,.05,.9],[4.72,26.2,.03,.5],[7.6,26.7,.03,.6]]:
		b(item[0],item[1],.124,item[2],item[3],.004,"9a6a44")
	# 두 줄 물받이 관
	for x: float in [8.22,8.42]:
		pipe_at([Vector3(x,28.2,.18),Vector3(x,22.75,.18)],.045,"9aa3a4")
	# 골함석 쪽: 문짝 자국, 작은 처마, 골판문
	b(8.95,24.35,.13,.95,3.1,.03,"r#d3d8d4")
	b(8.95,25.92,.15,1.02,.05,.05,"8a8d88")
	var slope := wall.basis*Basis(Vector3.RIGHT,.36)
	piece(wall*Vector3(10.65,25.42,.42),Vector3(2.75,.05,.80),"6#6b3f37",slope)
	piece(wall*Vector3(10.65,25.28,.78),Vector3(2.75,.12,.05),"4a2d27",wall.basis)
	b(10.75,23.90,.14,1.85,2.05,.05,"54372c")
	for i in 24:
		b(10.75,22.98+i*.082,.18,1.72,.035,.05,["5e4034","4c3329"][i%2])
	b(9.35,23.35,.60,1.0,.05,.05,"5a3a2c")
	for y: float in [22.95,23.35]:
		b(9.0,y,.62,1.35,.045,.045,"5a3a2c")
	for x: float in [8.35,9.0,9.65]:
		b(x,23.0,.62,.05,.85,.05,"5a3a2c")
	tin_window(10.7,27.05,.12,2.1,1.35)
	pipe_at([Vector3(11.75,28.2,.22),Vector3(11.75,25.6,.22),Vector3(11.75,25.4,.12),Vector3(11.75,22.75,.12)],.048,PVC)
	# 사진의 희고 긴 빈 화분. 가운데 칸막이가 있고 흙만 남았다.
	b(9.75,22.905,.45,.98,.03,.20,"dedcd2")
	for side: float in [-1.,1.]:
		b(9.75,23.0,.45+side*.105,1.02,.19,.018,"e6e4da")
		b(9.75,23.095,.45+side*.112,1.05,.022,.036,"efede4")
		b(9.75+side*.505,23.0,.45,.018,.19,.21,"e6e4da")
		b(9.75+side*.51,23.095,.45,.036,.022,.25,"efede4")
	b(9.75,23.0,.45,.018,.18,.20,"dedcd2")
	b(9.75,23.0,.45,.99,.10,.19,"s#5b4a3a")
	hang("meter_box",8.62,24.6,.14)
	for x: float in [8.4,9.0,9.6,10.4,11.3]:
		feet.append(wall*Vector3(x,22.6,.55))

func zinc_side() -> void:
	b(2.75,25.4,.05,5.5,5.95,.10,ZINC)
	b(2.75,22.7,.10,5.5,.5,.16,"s#77746a")
	pipe_at([Vector3(.25,28.2,.20),Vector3(.25,26.2,.20),Vector3(.55,25.95,.14),Vector3(.55,22.6,.14)],.05,PVC)
	pipe_at([Vector3(1.1,24.6,.14),Vector3(1.1,22.5,.14)],.035,PVC)
	b(1.75,24.2,.12,.75,1.9,.04,"a5b7ba")
	b(3.6,24.55,.12,1.2,.8,.05,"5a4636")
	b(3.6,24.55,.15,1.06,.66,.02,"55625e")
	tin_window(3.3,27.0,.10,1.3,.9)
	hang("vent_hood",4.8,25.2,.10,"b9b8b0")
	hang("ac_slat",4.6,22.45,.42,"dedcd2")

# 크림색 두 층 집 앞에 골함석 헛간이 붙어 있다. x는 북서 모서리에서 남쪽으로
func cream_house_front() -> void:
	b(6.0,24.9,.05,11.95,5.4,.10,CREAM_HOUSE)
	const D := .78
	b(2.6,23.9,D*.5,5.3,2.5,D,ZINC)
	b(8.4,23.9,D*.42,5.6,2.3,D*.84,"2#c7b48c")
	var tin := gen("p_tin_rust",2.6,true,"a45a50")
	sheet([[[Vector3(-.25,25.08,1.12),Vector3(-.25,25.62,.05),Vector3(11.6,25.62,.05),Vector3(11.6,25.08,1.12)],[Vector2(0,0),Vector2(0,-1.2),Vector2(11.8,-1.2),Vector2(11.8,0)]]],tin,"GateShedTin")
	for i in 88:
		bar(Vector3(-.2+i*.135,25.095,1.13),Vector3(-.2+i*.135,25.635,.05),.036,["7a3530","6a2c2a","86423a"][i%3])
	b(5.7,25.02,1.08,11.8,.10,.05,"4a3328")
	pipe_at([Vector3(-.2,25.0,1.18),Vector3(11.5,24.95,1.18)],.036,"3a3532")
	pipe_at([Vector3(.12,24.98,1.16),Vector3(.10,24.6,.86),Vector3(.10,22.5,.84)],.036,"3a3532")
	for x: float in [1.75,3.45,5.25]:
		b(x,23.85,D+.02,.07,2.4,.05,"8d8f8a")
	# 널문과 격자창
	b(6.6,23.95,D*.84+.03,.95,1.95,.05,"5c4433")
	for i in 6:
		b(6.22+i*.15,23.95,D*.84+.06,.02,1.9,.02,"47342a")
	grid_window(8.5,24.1,1.5,.85,6,D*.84+.02)
	grid_window(10.5,24.1,1.0,.75,4,D*.84+.02)
	# 위층
	tin_window(2.2,26.55,.10,1.35,.85)
	b(2.2,27.12,.40,1.75,.06,.68,"6b5140")
	tin_window(6.3,26.5,.10,1.15,.80)
	tin_window(9.6,26.5,.10,1.15,.80)
	vent(4.3,1.0,28.6)
	for i in 10:
		feet.append(wall*Vector3(.4+i*1.2,22.8,.72))

func vent(x: float,z: float,top: float,lean := 0.) -> void:
	var foot := Vector3(x,25.2,z-.35)
	pipe_at([foot,Vector3(x+lean,top,z-.35)],.055,"c98a63")
	tube(tubes,wall*Vector3(x+lean,top+.06,z-.35),.11,.12,"8a6a52")

func cream_house_side() -> void:
	b(4.83,24.6,.05,9.66,5.8,.10,CREAM_HOUSE)
	b(4.83,21.9,.09,9.7,.7,.14,"s#8a8579")
	b(8.6,23.5,.40,2.1,2.4,.70,ZINC)
	b(8.55,24.78,.46,2.4,.06,.98,"6#6b3f37")
	for item: Array in [[6.6,24.0],[3.4,23.9]]:
		grid_window(item[0],item[1],1.2,.85,4,.11)
	b(5.0,23.1,.11,.85,1.95,.05,"5c4433")
	tin_window(7.6,26.55,.10,1.25,.85)
	b(7.6,27.12,.38,1.6,.06,.62,"6b5140")
	tin_window(3.0,26.5,.10,1.25,.85)
	pipe_at([Vector3(9.5,27.3,.14),Vector3(9.5,22.4,.14)],.040,"3a3532")
	hang("ac_round",1.6,21.75,.45,"d8d2bf")
	hang("meter_gas",5.9,21.9,.12)

func wooden_house() -> void:
	b(1.75,25.9,.05,3.6,5.0,.10,"4#6f4229")
	b(1.75,26.2,.62,3.8,.07,1.15,"6#7d8a74")
	for x: float in [.2,1.75,3.3]:
		bar(Vector3(x,25.5,.10),Vector3(x,26.1,1.05),.07,"4a2f20")
	tin_window(1.7,27.0,.10,1.2,.8)

# 북쪽 집 앞의 초록 골판 울타리
func green_fence() -> void:
	var line := [Vector2(305.22,238.05),Vector2(305.02,240.0),Vector2(304.9,241.6),Vector2(304.85,243.1)]
	for i in 3:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var turn := turn_of(a,c)
		var m := (a+c)*.5
		var top := [25.05,25.10,25.15][i] as float
		piece(Vector3(m.x+.10,top-1.25,-m.y),Vector3(a.distance_to(c)+.02,2.5,.04),"6#6f7f5c",turn)
		piece(Vector3(m.x+.14,top+.02,-m.y),Vector3(a.distance_to(c)+.05,.07,.09),"4a3a2a",turn)
	# 집 모서리에 기대 세운 함석 한 장
	piece(Vector3(305.10,23.85,-236.6),Vector3(.95,1.9,.03),"6#b4b8bb",Basis(Vector3.UP,PI*.5-.23)*Basis(Vector3.RIGHT,-.10))
	feet.append(Vector3(305.0,22.9,-236.6))

# 갓을 쓴 가로등, 글 없는 돌기둥, 전봇대와 붉은 소화전함
func lamp_and_pole() -> void:
	var foot := Vector3(308.62,22.35,-224.25)
	tube(tubes,foot+Vector3.UP*2.1,.055,4.2,"4a3a34")
	span(foot+Vector3.UP*4.1,foot+Vector3(-.40,4.28,-.10),.04,.04,"4a3a34")
	tube(tubes,foot+Vector3(-.45,4.24,-.12),.30,.05,"b9b8a6")
	tube(tubes,foot+Vector3(-.45,4.31,-.12),.17,.11,"a5a493")
	tube(tubes,foot+Vector3(-.45,4.15,-.12),.08,.13,"efe6c8")
	feet.append(foot)
	piece(Vector3(308.35,23.1,-223.35),Vector3(.20,1.5,.20),"s#8f8b80",Basis(Vector3.UP,.24))
	piece(Vector3(308.35,23.89,-223.35),Vector3(.13,.08,.13),"s#99958a",Basis(Vector3.UP,.24))
	feet.append(Vector3(308.35,22.6,-223.35))
	var pole := Transform3D(Basis(Vector3.UP,.23),Vector3(303.62,walk_y(235.2),-235.2))
	gear.put("pole",pole)
	feet.append(pole.origin)
	var box := Vector3(303.80,walk_y(233.9),-233.9)
	piece(box+Vector3.UP*.45,Vector3(.52,.88,.30),"r#7d2f27",Basis(Vector3.UP,PI*.5+.23))
	piece(box+Vector3.UP*.92,Vector3(.58,.06,.36),"6e2b24",Basis(Vector3.UP,PI*.5+.23))
	feet.append(box)
	var far := Transform3D(Basis(Vector3.UP,.10),Vector3(305.02,23.06,-247.02))
	gear.put("pole",far)
	feet.append(far.origin)
	gear.link(pole,far)
