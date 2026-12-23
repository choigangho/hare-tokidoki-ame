extends "res://world/districts/east/AlleyRow.gd"
## 큰 계단 앞에서 체육관 밑으로 올라가는 타일 길. N160·N154·N136 사진에서 읽었다.
## 서쪽은 높은 석축, 동쪽은 돌 기단 위의 갈색 널벽 집이고 집과 석축 사이에 골판 지붕을 걸쳤다.
## x는 집의 북쪽 모서리에서 남쪽으로, z는 길 쪽으로 잰다. 집 몸체와 지붕은 기존 B2482를 쓴다. 치수는 사진 비례로 추정했다.
const HOUSE_NW := Vector3(243.2,0,-150.4)
const HOUSE_S := Vector3(.1577,0,.9875)
const DEEP_BROWN := "4#4a2c22"
const PALE_SLAT := "4#86704f"
# 길 가운데 선(동, 북)
const ROUTE := [Vector2(240.2,131.6),Vector2(241.2,135.2),Vector2(241.9,137.6),Vector2(242.4,140.1),Vector2(242.3,142.6),Vector2(242.0,145.2),Vector2(241.7,147.7),Vector2(241.5,150.2),Vector2(241.3,152.6),Vector2(241.1,155.3)]
const HALF_WEST := 1.52
const Stones := preload("res://world/districts/east/StoneFace.gd")
# 그늘진 갈색과 푸른 회색이 섞인 돌(N160·N154)
const DUSK := ["7d756b","6f6a64","837a6d","68686a","76695c","8a8175","5f6166","74706a"]
var rubble: Material
var level_of: Callable

func part_material(tint: String) -> Material:
	if tint=="rubble" and rubble:
		return rubble
	return super.part_material("8a8172" if tint=="rubble" else tint)

func build_path(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	gear = HareStreetProps.new()
	gear.name = "TileGear"
	add_child(gear)
	paving_strip()
	west_wall(village)
	close("TileWall_")
	frame(HOUSE_NW,HOUSE_S)
	brown_front()
	canopy()
	close("TileHouse_")
	wall = Transform3D.IDENTITY
	cycles()
	finish_tubes(tubes,12)
	gear.finish()

func floor_y(p: Vector2,fallback: float) -> float:
	var y: float = level_of.call(Vector2(p.x,-p.y))
	return y if is_finite(y) else fallback

func route_at(t: float) -> Vector2:
	var i := clampi(int(t),0,ROUTE.size()-2)
	return (ROUTE[i] as Vector2).lerp(ROUTE[i+1],t-i)

func route_side(t: float) -> Vector2:
	var a := route_at(maxf(0.,t-.3))
	var c := route_at(minf(ROUTE.size()-1.,t+.3))
	var u := (c-a).normalized()
	return Vector2(-u.y,u.x)

# 10 cm 네모 타일. 줄눈은 길 방향을 따른다.
func paving_strip() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	var run := 0.
	var steps := 54
	var last := route_at(0.)
	for i in steps+1:
		var t := float(i)/steps*(ROUTE.size()-1)
		var p := route_at(t)
		var n := route_side(t)
		run += p.distance_to(last)
		last = p
		var middle := floor_y(p,14.)
		var row := []
		# 동쪽은 집 기단까지 덮는다. 앞마당 쪽(첫 네 줄)은 난간 앞에서 멈춘다.
		var east := 1.75 if p.y<136.8 else 2.35
		for d: float in [HALF_WEST+.1,.75,0.,-.75,-1.35,-east]:
			var q := p+n*d
			var y := floor_y(q,middle) if absf(d)<1.4 else middle
			if absf(y-middle)>.16:
				y = middle
			row.append([Vector3(q.x,y+.03,-q.y),Vector2(run,d)])
		rows.append(row)
	for i in steps:
		for j in 5:
			var cell := [rows[i][j],rows[i+1][j],rows[i+1][j+1],rows[i][j+1]]
			for k: int in [0,1,2,0,2,3]:
				tool.set_normal(Vector3.UP)
				tool.set_uv(cell[k][1])
				tool.add_vertex(cell[k][0])
	var node := MeshInstance3D.new()
	node.name = "TilePaving"
	node.mesh = tool.commit()
	node.material_override = tile_material()
	add_child(node)

func tile_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 base = vec3(.235,.226,.208);
varying vec2 at;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void vertex() { at = UV; }
void fragment() {
	vec2 p = at/.105;
	vec2 f = fract(p)*.105;
	vec2 e = min(f,.105-f);
	float px = max(fwidth(at.x),fwidth(at.y));
	float seam = (1.-smoothstep(.004,.006+px,min(e.x,e.y)))*(1.-smoothstep(.03,.09,px));
	float broad = texture(grain,at*.23).r;
	float fine = texture(grain,at*1.7).r;
	vec3 col = base*(.80+.16*hash(floor(p))+1.2*(fine-.19)+1.5*(broad-.19));
	col *= mix(1.,.52,seam);
	ALBEDO = col;
	ROUGHNESS = .86;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",grain)
	return mat

# 길 서쪽의 높은 석축. 큰 계단 쪽으로 꺾인다.
func west_wall(village: Node3D) -> void:
	var line := []
	var bases := []
	var tops := []
	for corner: Vector2 in [Vector2(231.9,135.75),Vector2(234.0,135.3),Vector2(236.4,135.0),Vector2(238.6,134.95)]:
		line.append(corner)
	for i in 23:
		var t := 1.05+i*.36
		if t>ROUTE.size()-1.05:
			break
		line.append(route_at(t)+route_side(t)*(HALF_WEST+.18))
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var mid := (a+c)*.5
		var u := (c-a).normalized()
		var axis := Vector3(u.x,0,-u.y)
		var turn := Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
		var top := lerpf(16.7,18.6,clampf((mid.y-135.)/20.,0.,1.))
		var low := floor_y(mid-Vector2(-u.y,u.x)*.8,12.) if i>3 else 11.4+(238.7-mid.x)*.42
		# 아래로 갈수록 조금 나온다.
		var lean := turn*Basis(Vector3.RIGHT,-.07)
		piece(Vector3(mid.x,(low-.4+top)*.5,-mid.y),Vector3(a.distance_to(c)+.10,top-low+.4,.24),"rubble",lean)
		var count := maxi(1,roundi(a.distance_to(c)/.62))
		for k in count:
			var p := a.lerp(c,(k+.5)/count)
			# 모퉁이 둘레는 네모 돌을 세 줄 얹고(N179), 안쪽은 한 줄이다.
			for row in (3 if i<11 else 1):
				var shift := (.5 if row%2 else 0.)*a.distance_to(c)/count*(.6 if k<count-1 else .3)
				piece(Vector3(p.x,top+.12+row*.25,-p.y)-turn.z*(.02+.03*row+.012*sin(k*5.+i+row))+turn.x*shift,Vector3(a.distance_to(c)/count-.02,.25+.02*sin(k*2.+i+row),.34),["s#76685a","s#6b5f52","s#7d6f60","s#847a6c"][(i+k+row*2)%4],turn*Basis(Vector3.UP,.02*sin(k*3.+row+i)))
		# 앞면은 돌을 하나씩 쌓는다. 꺾인 자리는 두 칸의 방향을 섞는다.
		for end: Array in ([[a,line[i-1] if i>0 else a,c]] if i<line.size()-2 else [[a,line[i-1],c],[c,a,c]]):
			var p: Vector2 = end[0]
			var way := ((end[2] as Vector2)-(end[1] as Vector2)).normalized()
			var out := Vector3(way.y,0,way.x)
			bases.append(Vector3(p.x,low-.1,-p.y)+out*(.20+.035*(top-low)))
			tops.append(Vector3(p.x,top,-p.y)+out*(.20-.035*(top-low)))
		var points := ceili(a.distance_to(c)/.35)
		if i>3:
			for j in points:
				var q := a.lerp(c,float(j)/points)
				feet.append(Vector3(q.x,low,-q.y))
	Stones.wall(self,village,bases,tops,1.,.40,DUSK,"TileStoneWest",160)
	# 물 빼는 흰 관 두 줄
	for t: float in [4.4,7.3]:
		var p := route_at(t)+route_side(t)*(HALF_WEST-.06)
		var y := floor_y(route_at(t),14.)
		gear.pipe([Vector3(p.x-.10,y+3.5,-p.y),Vector3(p.x,y+.9,-p.y+.5),Vector3(p.x+.02,y+.05,-p.y+.68)],.04,"c9c8c2")

# 집의 길 쪽. 북쪽부터 노란 커튼의 유리문, 흰 커튼의 큰 창, 널벽, 빛바랜 판벽 순서다.
func brown_front() -> void:
	const LONG := 12.05
	var base := func(x: float) -> float: return lerpf(14.42,12.7,clampf((x-1.)/11.,0.,1.))
	# 돌 기단
	for i in 12:
		var x := (i+.5)*LONG/12.
		var y: float = base.call(x)
		if 14.42-y>.12:
			b(x,(y-.4+14.42)*.5,.16,LONG/12.+.01,14.82-y,.34,"rubble")
	b(LONG*.5+1.9,14.45,.20,LONG-3.8,.10,.42,"s#7d7a71")
	b(LONG*.5,15.95,.04,LONG+.1,3.05,.12,DEEP_BROWN)
	b(11.1,15.95,.10,1.95,3.05,.10,PALE_SLAT)
	# 위층은 앞으로 나온다.
	b(6.6,18.45,.36,11.0,1.95,.80,"2#9a8a6c")
	b(6.6,17.44,.40,11.0,.10,.92,"5a4636")
	for i in 37:
		b(1.2+i*.3,17.37,.40,.10,.05,.90,"6b5443")
	b(6.6,19.42,.40,11.1,.12,.95,"4a3b30")
	for x: float in [2.6,6.6,10.3]:
		pane(x-1.2,x+1.2,17.95,19.05,.77,3,"6b5a49")
	bar(Vector3(1.05,19.38,.88),Vector3(LONG+.1,19.38,.88),.10,"4a3c34")
	# 유리문 네 짝
	b(2.15,15.35,.11,4.15,2.10,.05,"2f2a25")
	for i in 4:
		var x := .60+i*1.03
		b(x,15.52,.145,.90,1.42,.015,["9a8544","a5904d"][i%2])
		for k in 6:
			b(x-.38+k*.152,15.52,.158,.03,1.40,.012,"86733a")
		b(x,14.56,.145,.90,.44,.02,"8f98a3")
		for off: float in [-.49,.49]:
			b(x+off,15.33,.17,.055,2.06,.05,"4b4038")
		for y: float in [14.32,14.80,16.26]:
			b(x,y,.17,1.0,.055,.045,"4b4038")
		b(x,16.62,.12,.92,.42,.02,"8d8c7c")
		b(x,16.40,.16,1.05,.06,.06,"4b3527")
	b(2.15,14.30,.24,4.2,.08,.34,"s#9a978d")
	# 북쪽 끝 작은 창
	bar(Vector3(4.42,17.3,.32),Vector3(4.42,14.3,.32),.075,"9aa1aa")
	# 흰 커튼을 친 큰 창
	b(6.15,16.05,.12,2.95,1.85,.05,"3a2d26")
	for i in 2:
		b(5.45+i*1.4,16.05,.15,1.33,1.72,.015,"b9b6ab")
		for k in 7:
			b(4.90+i*1.4+k*.18,16.05,.163,.05,1.70,.012,"a5a297")
	for x: float in [4.72,6.15,7.58]:
		b(x,16.05,.18,.08,1.86,.06,"4a372c")
	for y: float in [15.12,16.98]:
		b(6.15,y,.18,3.0,.09,.09,"4a372c")
	# 알림판. 내용은 알아볼 수 없는 종이만 붙인다.
	b(7.15,14.90,.15,.72,.40,.03,"b99a5c")
	for i in 3:
		b(6.92+i*.22,14.92,.172,.18,.28,.005,["d9d8d0","cfd3cf","dcd6c6"][i])
	hang("meter_dial",7.95,16.55,.10)
	# 판벽 모서리와 처마를 받치는 빗대, 홈통
	b(10.10,15.9,.15,.10,3.0,.14,"5a4030")
	pipe_at([Vector3(12.0,19.2,.86),Vector3(12.05,17.2,.62),Vector3(12.05,16.6,.24),Vector3(12.05,12.75,.24)],.05,"8d979f")
	bar(Vector3(11.9,16.4,.15),Vector3(11.9,17.4,.80),.11,"6b4c2f")
	b(9.05,14.22,.52,.75,.22,.42,"s#8d8878")
	# 남쪽 옆면: 돌 위의 블록 담과 갈대발을 친 창
	frame(Vector3(245.1,0,-138.5),Vector3(6.5,0,-1.8)/6.745)
	b(3.4,15.95,.05,6.8,3.05,.12,PALE_SLAT)
	b(3.4,18.45,.20,6.9,1.95,.5,"2#9a8a6c")
	b(3.4,13.0,.10,6.9,2.9,.32,"rubble")
	b(3.4,14.72,.16,6.9,.62,.30,"s#8b8b80")
	pane(1.0,3.0,15.25,16.75,.12,2,"6b5a49")
	b(2.0,16.0,.18,2.05,1.55,.02,"a87c45")
	for i in 24:
		b(2.0,15.25+i*.065,.195,2.05,.012,.012,"8c6534")
	pane(4.3,6.1,15.6,16.7,.12,2,"6b5a49")
	pane(2.2,4.8,17.95,19.0,.46,3,"6b5a49")
	hang("ac_slat",5.6,14.75,.75)
	frame(HOUSE_NW,HOUSE_S)

# 집 처마에서 석축까지 걸친 반투명 골판 지붕
func canopy() -> void:
	var from := -1.2
	var to := 4.7
	var reach := 3.55
	for i in 7:
		var x := lerpf(from,to,i/6.)
		bar(Vector3(x,17.18,.10),Vector3(x,17.02,reach),.075,"4a3a2d")
	for k in 5:
		var z := .25+k*.8
		bar(Vector3(from-.1,17.24-z*.045,z),Vector3(to+.1,17.24-z*.045,z),.05,"54432f")
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(.78,.72,.58,.62)
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.roughness = .5
	skin.emission_enabled = true
	skin.emission = Color(.30,.27,.20)
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 118
	for i in n:
		var x0 := lerpf(from-.15,to+.15,float(i)/n)
		var x1 := lerpf(from-.15,to+.15,float(i+1)/n)
		var y0 := .016*sin(x0*42.)
		var y1 := .016*sin(x1*42.)
		var q := [Vector3(x0,17.30+y0,.05),Vector3(x1,17.30+y1,.05),Vector3(x1,17.12+y1,reach+.05),Vector3(x0,17.12+y0,reach+.05)]
		for j: int in [0,1,2,0,2,3]:
			sheet.set_normal(Vector3.UP)
			sheet.add_vertex(q[j])
	var node := MeshInstance3D.new()
	node.name = "PathCanopy"
	node.mesh = sheet.commit()
	node.material_override = skin
	node.transform = wall
	add_child(node)

# 집 기단 앞과 석축 모서리에 줄지어 세운 자전거
func cycles() -> void:
	var tints := ["4f7f86","2f3438","b5bcc0","345a86","8a3a36","5b6b4a"]
	var house := Transform3D(Basis(HOUSE_S,Vector3.UP,HOUSE_S.cross(Vector3.UP)),HOUSE_NW)
	for i in 6:
		var p := house*Vector3(9.5+i*.52,0,.92)
		var y := floor_y(Vector2(p.x,-p.z),12.8)
		var turn := Basis(Vector3.UP,HOUSE_S.signed_angle_to(Vector3.RIGHT,Vector3.UP)*-1.+.62+.05*sin(i*3.1))
		gear.put("bike_city" if i%3 else "bike_sport",Transform3D(turn,Vector3(p.x,y+.03,p.z)),tints[i])
		feet.append(Vector3(p.x,y,p.z))
	var foot_level := floor_y(Vector2(241.6,154.2),14.7)
	for i in 2:
		gear.put("bike_city",Transform3D(Basis(Vector3.UP,1.25),Vector3(242.75-.05*i,foot_level+.03,-153.4-i*.75)),["c9ccca","3f5f8a"][i])
		feet.append(Vector3(242.75,foot_level,-153.4-i*.75))
