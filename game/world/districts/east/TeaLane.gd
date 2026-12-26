extends "res://world/districts/east/ShrineLane.gd"
## 신사 아래 자갈 공터와 참배길 찻집. N081·N077·N073·N100 사진에서 읽었다. 높이와 뒤쪽 모습은 추정이다.
## 찻집 B2503은 이야기 장소라 자리와 역할을 그대로 두고, 지붕이 사라졌던 몸체를 사진의 골함석 집으로 다시 짓는다.
## 북쪽에 붙은 두 층 함석집과 그 서쪽의 낮은 집은 TinRow.gd가 짓는다. 찻집은 갈색 골함석이고 비탈길 쪽 처마 밑에 무늬유리 미닫이가 있다.
## 바닥 자리와 담의 줄은 tools/world/tea_lane.py와 같다.
const LOT_Y := 20.40
const LANE_EDGE := [Vector2(296.4,188.6),Vector2(297.9,189.08),Vector2(299.9,189.80),Vector2(301.3,190.12),Vector2(302.5,190.22),Vector2(304.5,190.08),Vector2(305.65,189.93),Vector2(308.3,190.9),Vector2(309.6,191.9),Vector2(310.1,193.3),Vector2(310.1,196.5),Vector2(310.05,199.8)]
const HIGH_EDGE := [Vector2(291.9,200.6),Vector2(292.3,203.7),Vector2(294.7,204.45),Vector2(298.7,205.75),Vector2(302.6,206.95),Vector2(305.8,208.2),Vector2(306.7,206.),Vector2(309.3,203.7)]
const HIGH_TOP := [24.75,25.2,25.2,25.2,25.2,25.2,24.6,20.9]
const HOME_EDGE := [Vector2(295.24,188.3),Vector2(294.75,189.6),Vector2(293.3,193.7),Vector2(292.0,197.3),Vector2(291.9,200.6)]
const HOME_TOP := [22.75,22.75,22.75,22.75,22.75]
const LOT_EDGE := [Vector2(310.05,203.2)]
const SLOPE_WALL := [Vector2(313.18,193.1),Vector2(313.0,191.9),Vector2(312.75,190.6),Vector2(312.95,189.5),Vector2(313.4,188.65),Vector2(313.9,187.7),Vector2(314.3,186.6),Vector2(314.65,185.6),Vector2(315.08,184.75)]
## 찻집 옆문 앞에 따로 친 판(N077)
const DOOR_SLAB := [Vector2(301.0,187.0),Vector2(302.6,188.25),Vector2(303.3,187.32),Vector2(303.2,187.1)]
const TEA_AT := Vector3(312.39,0,-181.43)
const TEA_X := Vector3(-.273,0,-.962)
const NORTH_AT := Vector3(310.34,0,-188.65)
const NORTH_X := Vector3(-.98,0,.1975)
const SILL_Y := 19.10
const LOW_EAVE := 21.62
const TEA_TIN := "7a5435"
const TEA_RIB := .062
const FENCE_DARK := "565a58"
const RIB := .076
static var ribbed_code: Shader
var skins := {}

func build_tea(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 73
	load_type()
	gear = HareStreetProps.new()
	gear.name = "TeaGear"
	add_child(gear)
	gravel_lot()
	high_stones()
	lane_blocks()
	lane_floor()
	lane_poles()
	slope_road(village)
	slope_blocks()
	close("TeaLot_")
	frame(TEA_AT,TEA_X)
	tea_body()
	tea_roofs()
	close("TeaBody_")
	tea_door()
	tea_base()
	close("TeaDoor_")
	lot_house()
	wall = Transform3D.IDENTITY
	wire_panels()
	finish_tubes(tubes,12)
	gear.finish()
	close("TeaSmall_")

# --- 물결 함석 ----------------------------------------------------------------

func ribbed_shader() -> Shader:
	if not ribbed_code:
		ribbed_code = Shader.new()
		ribbed_code.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec3 paint : source_color;
uniform float pitch = .076;
uniform float gloss = .55;
uniform float metal = 0.;
uniform float nails = 1.;
uniform float soot = .35;
uniform float rusty = 1.;
uniform float tin_streak = 0.;
// 녹이 묵어 주황 기가 빠진 정도
uniform float tin_deep = 0.;
// 윗장에서 아랫장까지 끊기지 않고 흐른 가는 녹 줄기의 양
uniform float tin_long = 0.;
uniform vec3 tin_dust : source_color = vec3(.832,.803,.752);
varying vec3 tone;
float hash(vec2 c) { return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 c) {
	vec2 i = floor(c);
	vec2 f = fract(c);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
void vertex() { tone = COLOR.rgb; }
void fragment() {
	float u = UV.x;
	float v = UV.y;
	float seed = floor(tone.r*255.+.5);
	float age = tone.g;
	float top = UV2.x;
	float low = UV2.y;
	float wide = fwidth(u);
	float near = 1.-smoothstep(.10,.45,wide/pitch);
	float wave = cos(u/pitch*6.28318)*near;
	// 위에서 아래로 길게 번지는 결. 장마다 다르다.
	float broad = noise(vec2(u*5.3+seed*3.1,v*.55+seed));
	float mid = noise(vec2(u*21.+seed*7.,v*.8+seed*2.));
	float thin = noise(vec2(u*71.,v*1.5+seed*5.));
	float flow = broad*.30+mid*.40+thin*.30;
	float grit = noise(vec2(u,v)*140.)*.6+noise(vec2(u,v)*47.)*.4;
	// 통째로 삭은 장
	float edge = mix(1.02,.20,age);
	float rust = smoothstep(edge-.10,edge+.16,flow-.07*wave+.10*(grit-.5));
	// 겹친 끝과 윗장 밑에서 흐른 녹
	float reach = .10+.42*mid*mid;
	// 골마다 길이가 다른 가는 줄기
	float vein = noise(vec2(u/pitch*mix(2.1,4.4,tin_streak)+seed*11.,v*.35+seed));
	rust = max(rust,smoothstep(.0,.10,vein*.62+thin*.38+.14*age-.05*wave-.47-.50*low/reach));
	float drop = .10+.75*mid;
	rust = max(rust,smoothstep(.0,.09,vein*.66+thin*.34+.16*age-.04*wave-.51-.42*top/drop));
	// 줄기는 고르게 내려오지 않고 몰려서 덩어리로 번진다.
	float clump = noise(vec2(u*1.9+seed*1.7,v*1.25+seed*3.3));
	float ragged = noise(vec2(u*11.,v*7.)+seed)*.6+noise(vec2(u*37.,v*21.)+seed)*.4;
	rust *= mix(.35,1.,max(smoothstep(.25,.60,clump+.35*age),smoothstep(.80,.92,age)));
	float line_of = noise(vec2(u/pitch*1.3+seed*5.,v*.18+3.));
	float broken = smoothstep(.12,.42,noise(vec2(u*9.+seed,v*2.6)));
	rust = max(rust,tin_long*smoothstep(.60,.76,line_of+.10*thin+.05*wave)*broken*(.55+.45*grit));
	rust = max(rust,smoothstep(.0,.24,clump*.55+ragged*.25+grit*.20+.22*age-.70-.12*tin_streak)*step(.05,age));
	rust = max(rust,.85*(1.-smoothstep(.0,.010+.016*mid,low)));
	// 못 머리와 그 밑의 눈물 자국
	float dark = 0.;
	float gap = pitch*mix(3.,2.,tin_streak);
	float torn = noise(vec2(u*90.,v*9.));
	float rows[3] = {.075,.86,1.62};
	for (int i=0; i<3; i++) {
		float k = floor(u/gap+.5);
		float luck = hash(vec2(k+seed*13.,float(i)+3.));
		float dx = u-k*gap;
		float dy = top-rows[i]-.012*(luck-.5);
		float shown = step(top+low-.02,99.)*step(rows[i],top+low-.03);
		// 줄기는 골을 따라 곧게 내려온다. 거의 안 흐른 못과 길게 흐른 못이 섞인다.
		float fall = mix(.07+.42*luck*luck,.035+.62*luck*luck*luck+.10*luck,tin_streak);
		float run = exp(-abs(dx+.0016*(torn-.5))/mix(.0045+.010*luck,(.0062+.0040*luck)*(1.-.55*clamp(dy/fall,0.,1.)),tin_streak))*smoothstep(-.004,.004,dy)*(1.-smoothstep(fall*.2,fall,dy));
		float halo = 1.-smoothstep(.008,.017+.010*luck,length(vec2(dx,dy*.8)));
		float sharp = 1.-smoothstep(.02,.06,wide);
		rust = max(rust,max(smoothstep(.18-.10*tin_streak,.55-.15*tin_streak,run)*(.55+.45*max(luck,.7*tin_streak)),halo*.95)*nails*sharp*shown);
		dark = max(dark,(1.-smoothstep(.005,.0075,length(vec2(dx,dy))))*sharp*shown*nails);
	}
	rust *= rusty;
	// 칠은 볕에 바래고 골에 때가 앉았다.
	vec3 coat = paint*(.90+.16*broad+.10*(grit-.5));
	coat = mix(coat,coat*tin_dust,soot*smoothstep(.42,.80,mid*.6+thin*.4)*(.6-.4*wave));
	coat = mix(coat,vec3(.33,.19,.10),.35*smoothstep(.30,.62,flow+.28*age)*age);
	vec3 iron = mix(vec3(.050,.018,.010),vec3(.30,.092,.024),clamp(thin*.75+grit*.45-.12+.10*wave,0.,1.));
	iron = mix(iron,vec3(.44,.17,.05),.45*smoothstep(.55,.85,mid)*(1.-age*.5));
	iron = mix(iron,vec3(.040,.014,.010)+vec3(.075,.026,.016)*clamp(thin*.6+grit*.6,0.,1.),tin_deep);
	vec3 col = mix(coat,iron,clamp(rust,0.,1.)*.95);
	col = mix(col,vec3(.030,.016,.012),dark*.8);
	col *= 1.+.09*wave;
	// 옆 장과 겹친 선
	float seam = tone.b*8.*pitch;
	col *= 1.-.45*near*(1.-smoothstep(.002,.007,seam));
	col *= 1.-.40*(1.-smoothstep(0.,.022,top));
	ALBEDO = col;
	ROUGHNESS = mix(gloss,.94,clamp(rust+dark,0.,1.));
	METALLIC = metal*(1.-clamp(rust*1.4,0.,1.));
	SPECULAR = .45;
}"""
	return ribbed_code

func ribbed_skin(paint_hue: String,pitch := RIB,gloss := .58,metal := 0.,nails := 1.,soot := .35) -> ShaderMaterial:
	var key := [paint_hue,pitch,gloss,metal,nails,soot]
	if not skins.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = ribbed_shader()
		mat.set_shader_parameter("paint",Color(paint_hue))
		mat.set_shader_parameter("pitch",pitch)
		mat.set_shader_parameter("gloss",gloss)
		mat.set_shader_parameter("metal",metal)
		mat.set_shader_parameter("nails",nails)
		mat.set_shader_parameter("soot",soot)
		skins[key] = mat
	return skins[key]

# 세로선 x가 볼록한 모양과 만나는 위아래 끝
func cross_poly(poly: PackedVector2Array,x: float) -> Vector2:
	var low := INF
	var high := -INF
	for i in poly.size():
		var a := poly[i]
		var c := poly[(i+1)%poly.size()]
		if (a.x-x)*(c.x-x)>0. or is_equal_approx(a.x,c.x):
			continue
		var y := lerpf(a.y,c.y,(x-a.x)/(c.x-a.x))
		low = minf(low,y)
		high = maxf(high,y)
	return Vector2(low,high)

# 물결 함석을 장마다 겹쳐 붙인다. face의 x는 옆, y는 위, z는 바깥이고 poly는 그 면의 볼록한 모양이다.
# rows는 아래부터 장이 시작되는 높이, holes는 창과 문 자리(Rect2), age는 장의 (가운데 x, 줄)에서 삭은 정도를 준다.
func ribbed(face: Transform3D,poly: PackedVector2Array,rows: Array,skin: ShaderMaterial,age: Callable,title: String,holes := [],pitch := RIB,amp := .0085) -> void:
	const PARTS := 8
	const RIBS := 8
	const LAP := .10
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := Rect2(poly[0],Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	var wide := pitch*RIBS
	var sheets := ceili(box.size.x/wide)
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(title)
	var step := pitch/PARTS
	var spread := func(x: float,y: float,out: float) -> Vector3: return face*Vector3(x,y,out)
	for s in sheets:
		var shift := luck.randf_range(-.012,.012)
		for r in rows.size():
			var under: float = rows[r]-(LAP if r>0 else 0.)+(shift if r>0 else 0.)
			var over: float = rows[r+1]+shift if r<rows.size()-1 else box.end.y
			var tone := Color(luck.randf(),clampf(age.call(box.position.x+(s+.5)*wide,r)+luck.randf_range(-.05,.05),0.,1.),0.)
			var puff := luck.randf_range(0.,.003)
			var curl := luck.randf_range(-.002,.002)
			for k in RIBS*PARTS:
				var x0 := box.position.x+s*wide+k*step
				var x1 := minf(x0+step,box.end.x)
				if x1<=x0+.0001:
					break
				var e0 := cross_poly(poly,clampf(x0,box.position.x+.0002,box.end.x-.0002))
				var e1 := cross_poly(poly,clampf(x1,box.position.x+.0002,box.end.x-.0002))
				if e0.x==INF or e1.x==INF:
					continue
				var pieces_of := [[under,over]]
				var mid := (x0+x1)*.5
				for hole: Rect2 in holes:
					if mid<hole.position.x or mid>hole.end.x:
						continue
					var next := []
					for part: Array in pieces_of:
						if hole.position.y>part[0]:
							next.append([part[0],minf(part[1],hole.position.y)])
						if hole.end.y<part[1]:
							next.append([maxf(part[0],hole.end.y),part[1]])
					pieces_of = next
				for part: Array in pieces_of:
					var y00 := maxf(part[0],e0.x)
					var y01 := minf(part[1],e0.y)
					var y10 := maxf(part[0],e1.x)
					var y11 := minf(part[1],e1.y)
					if y01<=y00 and y11<=y10:
						continue
					var points := []
					var normals := []
					var seconds := []
					for q: Array in [[x0,y00],[x1,y10],[x1,maxf(y11,y10)],[x0,maxf(y01,y00)]]:
						var x: float = q[0]
						var y: float = q[1]
						var t := clampf((over-y)/(over-under),0.,1.)
						var a := x/pitch*TAU
						var lift := (.010*t if r>0 else 0.)+puff+curl*sin((x-x0+k*step)/wide*PI)
						points.append(spread.call(x,y,amp*cos(a)+lift+amp))
						normals.append((face.basis*Vector3(amp*sin(a)*TAU/pitch,0,1)).normalized())
						seconds.append(Vector2(over-y,y-under))
					var xs := [x0,x1,x1,x0]
					var spots := [y00,y10,maxf(y11,y10),maxf(y01,y00)]
					for i: int in [0,2,1,0,3,2]:
						tool.set_normal(normals[i])
						tool.set_uv(Vector2(xs[i],spots[i]))
						tool.set_uv2(seconds[i])
						tool.set_color(Color(tone.r,tone.g,float(k+(1 if i in [1,2] else 0))/(RIBS*PARTS)))
						tool.add_vertex(points[i])
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = skin
	add_child(node)

func box_poly(x0: float,y0: float,x1: float,y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0,y0),Vector2(x1,y0),Vector2(x1,y1),Vector2(x0,y1)])

# 모서리를 둥글린 상자. 계량기와 세탁기처럼 판금이나 플라스틱으로 된 물건에 쓴다.
func rounded(x: float,y: float,z: float,w: float,h: float,d: float,r: float,tint: String,rough := .45,turn := Basis.IDENTITY) -> void:
	const N := 6
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := Vector3(w,h,d)*.5-Vector3.ONE*r
	var spin := wall*Transform3D(turn,Vector3(x,y,z))
	var ring := []
	for q in 4:
		for i in N+1:
			ring.append([q,(q+float(i)/N)*PI*.5])
	var bands := []
	for i in N+1:
		bands.append([1.,float(i)/N*PI*.5])
	var levels := []
	for i in range(N,-1,-1):
		levels.append([-1.,-float(i)/N*PI*.5])
	levels.append_array(bands)
	var spot := func(level: Array,side: Array) -> Array:
		var quarter: int = side[0]
		var n := Vector3(cos(level[1])*cos(side[1]),sin(level[1]),cos(level[1])*sin(side[1]))
		var core := Vector3(half.x*(1. if quarter in [0,3] else -1.),half.y*level[0],half.z*(1. if quarter in [0,1] else -1.))
		return [spin*(core+n*r),(spin.basis*n).normalized()]
	for j in levels.size()-1:
		for i in ring.size():
			var next: int = (i+1)%ring.size()
			var q := [spot.call(levels[j],ring[i]),spot.call(levels[j],ring[next]),spot.call(levels[j+1],ring[next]),spot.call(levels[j+1],ring[i])]
			for k: int in [0,1,2,0,2,3]:
				tool.set_normal(q[k][1])
				tool.add_vertex(q[k][0])
	for side: float in [-1.,1.]:
		var level := [side,side*PI*.5]
		var c := [spot.call(level,[0,0.]),spot.call(level,[1,PI*.5]),spot.call(level,[2,PI]),spot.call(level,[3,PI*1.5])]
		for k: int in ([0,1,2,0,2,3] if side>0. else [0,2,1,0,3,2]):
			tool.set_normal(c[k][1])
			tool.add_vertex(c[k][0])
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = rough
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.name = "Shell"
	node.mesh = tool.commit()
	node.material_override = mat
	add_child(node)

# --- 자갈 공터와 담 ---------------------------------------------------------

func gravel_lot() -> void:
	var ring := PackedVector2Array(LANE_EDGE)
	ring.append(LOT_EDGE[0])
	for i in range(HIGH_EDGE.size()-1,-1,-1):
		ring.append(HIGH_EDGE[i])
	for i in range(HOME_EDGE.size()-2,-1,-1):
		ring.append(HOME_EDGE[i])
	# 잔자갈이 흙에 박힌 마당. 바퀴가 다닌 자리는 다져져 밝고 담 밑은 젖어 어둡다.
	var blotch := FastNoiseLite.new()
	blotch.seed = 44
	blotch.frequency = .16
	const CELL := .45
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in 44:
		for iy in 46:
			var from := Vector2(291.4+ix*CELL,188.2+iy*CELL)
			for part: PackedVector2Array in Geometry2D.intersect_polygons(ring,PackedVector2Array([from,from+Vector2(CELL,0),from+Vector2(CELL,CELL),from+Vector2(0,CELL)])):
				var index := Geometry2D.triangulate_polygon(part)
				for k in range(0,index.size(),3):
					var tri := [part[index[k]],part[index[k+1]],part[index[k+2]]]
					# 위에서 보아 시계 방향이 앞면이다.
					if ((tri[1]-tri[0]) as Vector2).cross(tri[2]-tri[0])>0.:
						tri.reverse()
					for p: Vector2 in tri:
						var side := INF
						for w in ring.size():
							side = minf(side,p.distance_to(Geometry2D.get_closest_point_to_segment(p,ring[w],ring[(w+1)%ring.size()])))
						var track := smoothstep(.0,.3,blotch.get_noise_2d(p.x*.7+p.y*.4,p.y*3.1-p.x*1.4))
						var v := .50+.13*blotch.get_noise_2d(p.x*2.,p.y*2.)+.13*track+.07*(1.-smoothstep(.4,2.6,side))-.08*(1.-smoothstep(.05,.35,side))
						tool.set_color(Color(v*.99,v*.98,v*.94))
						tool.set_normal(Vector3.UP)
						tool.set_tangent(Plane(1,0,0,1))
						tool.set_uv(p)
						tool.add_vertex(Vector3(p.x,LOT_Y+.02,-p.y))
	var node := MeshInstance3D.new()
	node.name = "TeaGravel"
	node.mesh = tool.commit()
	var skin := gen("gravel",1.1,true)
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.normal_scale = 1.3
	node.material_override = skin
	add_child(node)
	# 찻길로 오르는 어귀의 시멘트 비탈
	for i in 3:
		var z := -200.45-i*1.03
		piece(Vector3(309.3,20.50,z),Vector3(1.82,.10,1.01),["s#8f8b80","s#87837a"][i%2],Basis(Vector3.BACK,.125))
	# 바퀴 자국 사이로 드러난 낮은 턱과 시멘트 경계
	for i in 9:
		piece(Vector3(307.7,LOT_Y+.03,-(193.4+i*1.02)),Vector3(.12,.09,1.0),["s#8b877d","s#7e7a70"][i%2])

func strip_sheet(line: Array,low: Array,high: Array,inward: float,lean: float,mat: Material,title: String) -> void:
	var cells := []
	var run := 0.
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var u := (c-a).normalized()
		var n := Vector2(-u.y,u.x)*inward
		var long := a.distance_to(c)
		var pick := func(p: Vector2,y: float,out: float) -> Vector3: return Vector3(p.x+n.x*out,y,-p.y-n.y*out)
		cells.append([[pick.call(a,low[i],lean),pick.call(c,low[i+1],lean),pick.call(c,high[i+1],0.),pick.call(a,high[i],0.)],
			[Vector2(run,-low[i]),Vector2(run+long,-low[i+1]),Vector2(run+long,-high[i+1]),Vector2(run,-high[i])]])
		run += long
	sheet(cells if inward>0. else turned(cells),mat,title)

# 신사 밑의 큰 석축. 누런 돌을 하나씩 쌓고 허연 모르타르로 틈을 메웠다(N077·N081·N073).
func high_stones() -> void:
	var low := HIGH_EDGE.map(func(_p: Vector2) -> float: return LOT_Y-.1)
	var face := CarvedWall.new(HIGH_EDGE,low,HIGH_TOP,-1.,.38,340,.10)
	face.tones = ["a29f97","94918a","afaca3","8a8780","9b9993","a8a294","9d9a93","87857f"]
	face.roundness = .32
	face.mortar = 1.
	face.mud = Color(.67,.64,.56)
	face.sunned = .20
	face.drip = .22
	face.fill(.58,[],.019,.017)
	face.backing()
	face_up(face,"TeaHighWall")
	scan_over(get_child(-1),"step_granite",1.5,1.2)
	# 흰 집 담과 만나는 구석에 시멘트를 넓게 발라 막은 자리
	var nook := HIGH_EDGE[1] as Vector2
	var u := ((HIGH_EDGE[2] as Vector2)-nook).normalized()
	var out := Vector2(u.y,-u.x)
	const PATCH := 22.05
	var lean := func(y: float) -> float: return .38*(25.2-y)/4.9+.13
	var row := [nook+u*.02+out*float(lean.call(PATCH)),nook+u*1.12+out*float(lean.call(PATCH))]
	var skin := gen("p_mortar_old",1.4,true,"cbcac3")
	# 담 두 개가 만나는 모서리 밑의 틈
	prism([Vector2(291.7,200.5),Vector2(292.34,200.5),Vector2(292.36,201.3),Vector2(291.7,201.3)],19.9,21.9,"s#8b877c")
	strip_sheet(row,[20.3,20.3],[PATCH,PATCH-.06],-1.,.38*(PATCH-20.3)/4.9,skin,"TeaCornerPatch")
	for i in HIGH_EDGE.size()-1:
		var a: Vector2 = HIGH_EDGE[i]
		var c: Vector2 = HIGH_EDGE[i+1]
		span(Vector3(a.x,HIGH_TOP[i]+.03,-a.y),Vector3(c.x,HIGH_TOP[i+1]+.03,-c.y),.62,.16,"s#a19d92")
	# 북동쪽 끝에서 찻길 턱과 만나는 자리
	piece(Vector3(309.62,20.45,-203.55),Vector3(.95,.95,.75),"s#a39f93",Basis(Vector3.UP,.72))
	home_wall()

# 흰 집을 받친 담. 정으로 쪼은 돌 위에 앞면이 거친 블록 다섯 단을 쌓았다(N077·N081).
func home_wall() -> void:
	const JOIN := 21.86
	var low := HOME_EDGE.map(func(_p: Vector2) -> float: return LOT_Y-.35)
	var join := HOME_EDGE.map(func(_p: Vector2) -> float: return JOIN)
	var base := CarvedWall.new(HOME_EDGE,low,join,-1.,.09,190,.12)
	base.tones = ["8f8777","857d6e","998f7e","7d7668","92897a","897f6f"]
	base.roundness = .45
	base.mortar = .85
	base.mud = Color(.40,.385,.35)
	base.ragged = .007
	base.chip = .012
	base.ashlar(.36,.215,.007,.026)
	base.backing()
	face_up(base,"TeaHomeStones")
	scan_over(get_child(-1),"step_granite",1.6,1.35)
	var blocks := CarvedWall.new(HOME_EDGE,join,HOME_TOP,-1.,.0,191)
	blocks.tones = ["85837c","7f7d76","8b8982","817f79"]
	blocks.shade = Vector2(.93,1.05)
	blocks.mud = Color(.36,.355,.34)
	blocks.mortar = .4
	blocks.chamfer = .034
	blocks.courses(.40,.178,.007,.034)
	blocks.backing()
	face_up(blocks,"TeaHomeBlocks","p_conc_rough",.9)
	scan_over(get_child(-1),"aggregate",.9,1.8)
	for i in HOME_EDGE.size()-1:
		var a: Vector2 = HOME_EDGE[i]
		var c: Vector2 = HOME_EDGE[i+1]
		span(Vector3(a.x,HOME_TOP[i]+.03,-a.y),Vector3(c.x,HOME_TOP[i+1]+.03,-c.y),.24,.06,"s#8f8b80")
		# 담 뒤쪽. 집 마당에서도 막혀 보인다.
		var u := (c-a).normalized()
		var n := Vector2(-u.y,u.x)*.13
		strip_sheet([a+n,c+n],[21.0,21.0],[HOME_TOP[i],HOME_TOP[i+1]],1.,0.,gen("p_block_cmu",2.0,true,"a9aaa6"),"TeaHomeBack")

# 골목 북쪽 담. 큰 막돌 위에 무늬 블록 세 단을 쌓고 시멘트를 손으로 발라 덮었다. 그 위에 끝이 말린 철망이 섰다.
func lane_blocks() -> void:
	const TOP := 20.74
	const STONE := 20.15
	var floor_y := func(p: Vector2) -> float: return lerpf(19.42,19.86,clampf((p.x-303.5)/6.6,0.,1.))+maxf(0.,p.y-192.)*.075
	# 막돌은 골목이 높아지는 동쪽에서 블록 밑으로 사라진다.
	var foot := LANE_EDGE.slice(0,9).map(func(p: Vector2) -> Vector2: return p+Vector2(.02,-.125))
	var rock := CarvedWall.new(foot,foot.map(func(p: Vector2) -> float: return floor_y.call(p)-.35),foot.map(func(_p: Vector2) -> float: return STONE+.02),-1.,.13,811,.30)
	rock.tones = ["4b4b49","424341","555451","484845","5a5852","3d3e3c","504f4a"]
	rock.roundness = .45
	rock.mortar = 1.
	rock.mud = Color(.37,.37,.355)
	rock.fill(.50,[],.021,.013)
	rock.backing()
	face_up(rock,"TeaLaneRock")
	scan_over(get_child(-1),"step_granite",1.4,1.3)
	relief_blocks(LANE_EDGE,func(p: Vector2) -> float: return STONE if p.x<307. and p.y<191. else floor_y.call(p)-.3,TOP,.13)
	# 공터 쪽은 한 단만 드러난다.
	var back := []
	for i in LANE_EDGE.size():
		back.append((LANE_EDGE[i] as Vector2)+edge_out(LANE_EDGE,i)*-.12)
	strip_sheet(back,back.map(func(_p: Vector2) -> float: return LOT_Y-.1),back.map(func(_p: Vector2) -> float: return TOP),1.,0.,gen("p_block_cmu",2.0,true,"b4b3aa"),"TeaLaneBack")
	smeared_cap(LANE_EDGE,TOP)
	wall_end()
	rock_step()
	curl_fence(LANE_EDGE,TOP+.05)

# 꺾인 점에서 골목 쪽(가는 방향의 오른쪽)으로 나가는 방향
func edge_out(line: Array,i: int) -> Vector2:
	var u: Vector2 = (line[i]-line[maxi(i-1,0)]).normalized() if i>0 else (line[1]-line[0]).normalized()
	var w: Vector2 = (line[mini(i+1,line.size()-1)]-line[i]).normalized() if i<line.size()-1 else u
	var n := Vector2(u.y,-u.x)
	var m := Vector2(w.y,-w.x)
	return (n+m)/maxf(1.+n.dot(m),.7)

# 귀를 깎은 얕은 무늬가 찍힌 블록 두 단과 그 밑에 바른 시멘트 띠. 윗단은 갓을 바르며 흘린 시멘트에 군데군데 덮였다.
func relief_blocks(line: Array,low: Callable,top: float,off: float) -> void:
	const LONG := .40
	const TALL := .195
	const SEAM := [0.,.002,.004,.009,.027,.033,.040,.062]
	var luck := RandomNumberGenerator.new()
	luck.seed = 81
	var mould := FastNoiseLite.new()
	mould.seed = 12
	mould.frequency = .9
	var ticks := func(from: float,to: float,parts: int) -> Array:
		var row := []
		for v: float in SEAM:
			row.append(from+v)
		for i in range(1,parts):
			row.append(lerpf(from+.062,to-.062,float(i)/parts))
		for i in range(SEAM.size()-1,-1,-1):
			row.append(to-SEAM[i])
		return row
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := 0.
	for k in line.size()-1:
		var a: Vector2 = (line[k] as Vector2)+edge_out(line,k)*off
		var c: Vector2 = (line[k+1] as Vector2)+edge_out(line,k+1)*off
		var u := (c-a).normalized()
		var out := Vector2(u.y,-u.x)
		var long := a.distance_to(c)
		var bottom := minf(low.call(line[k]),low.call(line[k+1]))
		for j in ceili((top-bottom)/TALL):
			var y1 := top-j*TALL
			var y0 := y1-TALL
			var from := -fposmod(run+(.5 if j%2 else 0.)*LONG,LONG)
			while from<long-.01:
				var s0 := maxf(from,0.)
				var s1 := minf(from+LONG,long)
				from += LONG
				if s1-s0<.13:
					s1 = minf(s1+.0,long)
				if s1-s0<.02:
					continue
				var tone := luck.randf_range(.90,1.07)
				var push := luck.randf_range(-.002,.002)
				var narrow := s1-s0<.15
				var xs: Array = [s0,lerpf(s0,s1,.33),lerpf(s0,s1,.67),s1] if narrow else ticks.call(s0,s1,maxi(1,roundi((s1-s0-.12)/.05)))
				var ys: Array = ticks.call(y0,y1,2)
				var grid := []
				for y: float in ys:
					var row := []
					for x: float in xs:
						var p := a+u*x
						var dx := minf(x-s0,s1-x)
						var dy := minf(y-y0,y1-y)
						var d := minf(dx,dy)
						# 무늬의 귀는 비스듬히 잘린다.
						var inner := minf(d,(dx+dy-.050)*.72)
						var g := Vector3(p.x,y,-p.y)
						var smear := smoothstep(.02,.30,mould.get_noise_3d(g.x*2.4,g.y*3.6,g.z*2.4)+(.36 if j==0 else -.02)-(.55*smoothstep(0.,TALL,y1-y) if j==0 else 0.))
						if j>1:
							smear = 1.
						var lift := lerpf(-.0022,0.,smoothstep(.001,.006,d))
						var ditch := (smoothstep(.024,.031,inner)-smoothstep(.032,.040,inner))
						if not narrow:
							lift += .0022*smoothstep(.032,.041,inner)-.0014*ditch
						lift = lerpf(lift+push,.0035+.0025*mould.get_noise_3d(g.x*7.,g.y*9.,g.z*7.),smear)+.0008*mould.get_noise_3d(g.x*19.,g.y*19.,g.z*19.)
						if j>1:
							lift += .010*(1.-smoothstep(.0,.05,y-y0-.03))+.006
						var wet := clampf(.42+1.0*mould.get_noise_3d(g.x*2.7,g.y*4.2,g.z*2.7)+.30*clampf((20.60-y)/.5,0.,1.),0.,1.)
						var v := lerpf(.50,.40,wet)*tone
						v *= 1.-.14*(1.-smoothstep(.002,.010,d))*(1.-smear)-.06*ditch*(1.-smear)*(0. if narrow else 1.)
						v = lerpf(v,.465+.07*mould.get_noise_3d(g.x*5.,g.y*5.,g.z*5.),smear*.8)
						# 누렇게 밴 물때가 크고 작은 얼룩으로 번진다.
						var tea := smoothstep(.0,.42,mould.get_noise_3d(g.x*1.7+30.,g.y*3.1,g.z*1.7)+.35*mould.get_noise_3d(g.x*8.,g.y*8.,g.z*8.))
						v *= 1.-.22*tea
						# 테두리는 담 속으로 접어 넣어 위아래 단 사이로 뒤가 비치지 않게 한다.
						if d<.0005:
							lift = -.045
						var q := p+out*lift
						row.append([Vector3(q.x,y,-q.y),Color(v*lerpf(.72,.72,tea),v*lerpf(.765,.75,tea),v*lerpf(.79,.755,tea)),Vector2(run+x,-y)])
					grid.append(row)
				for m in ys.size()-1:
					for h in xs.size()-1:
						# 접어 넣은 테두리와 앞면은 모서리가 뭉개지지 않게 따로 다듬는다.
						tool.set_smooth_group(0 if m>0 and m<ys.size()-2 and h>0 and h<xs.size()-2 else 1)
						for q: Array in [grid[m][h],grid[m+1][h+1],grid[m][h+1],grid[m][h],grid[m+1][h],grid[m+1][h+1]]:
							tool.set_color(q[1])
							tool.set_uv(q[2])
							tool.add_vertex(q[0])
		run += long
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "TeaLaneBlocks"
	node.mesh = tool.commit()
	node.material_override = rough_cement()
	add_child(node)

# 점 색을 그대로 쓰는 거친 시멘트. 스캔이 없으면 그린 결이다.
func rough_cement() -> StandardMaterial3D:
	var skin := scan_skin("concrete_wall",.9,1.3)
	if not skin:
		skin = gen("p_mortar_spray",.9,true)
		skin.vertex_color_use_as_albedo = true
		skin.vertex_color_is_srgb = true
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	return skin

# 손으로 얇게 바른 시멘트 갓. 위는 평평하고 앞 모서리가 군데군데 닳았다. 블록 앞면보다 거의 나오지 않는다.
func smeared_cap(line: Array,top: float) -> void:
	var wave := FastNoiseLite.new()
	wave.seed = 5
	wave.frequency = 1.
	var rows := []
	var run := 0.
	for k in line.size()-1:
		var a: Vector2 = line[k]
		var c: Vector2 = line[k+1]
		var count := maxi(1,roundi(a.distance_to(c)/.09))
		for i in count+(1 if k==line.size()-2 else 0):
			var t := float(i)/count
			var p := a.lerp(c,t)
			var out := edge_out(line,k).lerp(edge_out(line,k+1),t) if i>0 else edge_out(line,k)
			var s := run+a.distance_to(c)*t
			var row := []
			var worn := .012*maxf(0.,wave.get_noise_1d(s*4.3+30.)+.15)
			for spot: Array in [[.131,-.075-.03*wave.get_noise_1d(s*1.9)],[.138+.002*wave.get_noise_1d(s*3.1+9.),-.045],[.140+.002*wave.get_noise_1d(s*2.3),.036-worn],[.136-worn*.6,.043-worn*.6],[.126-worn*.6,.047+.0015*wave.get_noise_1d(s*2.7+50.)],[-.10,.048+.0015*wave.get_noise_1d(s*2.2+80.)],[-.137,.044],[-.142,.036],[-.140,-.10]]:
				var q := p+out*float(spot[0])
				row.append([Vector3(q.x,top+spot[1],-q.y),s])
			rows.append(row)
		run += a.distance_to(c)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows.size()-1:
		for k in 8:
			var q := [[rows[i][k],k],[rows[i+1][k],k],[rows[i+1][k+1],k+1],[rows[i][k+1],k+1]]
			for h: int in [0,2,1,0,3,2]:
				var spot: Vector3 = q[h][0][0]
				# 윗면과 앞면이 만나는 모서리가 뭉개지지 않게 면마다 따로 다듬는다.
				tool.set_smooth_group([0,0,1,1,2,3,3,3][k])
				var v := .47+.07*wave.get_noise_2d(q[h][0][1]*1.4,q[h][1]*.35)+.09*wave.get_noise_2d(q[h][0][1]*6.,q[h][1]*1.7)+(.07 if q[h][1] in [3,4,5] else 0.)
				tool.set_color(Color(v*.79,v*.835,v*.855))
				tool.set_uv(Vector2(q[h][0][1],[0.,.03,.11,.12,.13,.355,.40,.41,.53][q[h][1]]))
				tool.add_vertex(spot)
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	var skin := rough_cement()
	var node := MeshInstance3D.new()
	node.name = "TeaLaneCap"
	node.mesh = tool.commit()
	node.material_override = skin
	add_child(node)

# 골목 담의 서쪽 머리. 문기둥이 여기에 붙는다.
func wall_end() -> void:
	var a: Vector2 = LANE_EDGE[0]
	var u := ((LANE_EDGE[1] as Vector2)-a).normalized()
	var n := Vector2(-u.y,u.x)
	prism([a-u*.05-n*.155,a+u*.03-n*.155,a+u*.03+n*.15,a-u*.05+n*.15],19.2,20.78,"w#7a7871")

# 담 밑에서 골목으로 튀어나온 바위 턱(N077·N073)
func rock_step() -> void:
	const EDGE := [Vector2(303.92,190.08),Vector2(304.02,189.40),Vector2(304.68,189.26),Vector2(305.50,189.50),Vector2(305.72,189.95)]
	var face := CarvedWall.new(EDGE,EDGE.map(func(_p: Vector2) -> float: return 19.1),[19.94,19.90,19.98,19.86,19.84],-1.,.07,812,.12)
	face.tones = ["615f5b","6a6762","5a5855","6e6a64"]
	face.roundness = .28
	face.mortar = .6
	face.mud = Color(.30,.295,.28)
	face.chip = .03
	face.fill(.62,[],.012,.05)
	face.backing()
	face_up(face,"TeaRockStep")
	var top := [19.94,19.90,19.98,19.86,19.84]
	var cells := []
	for i in EDGE.size()-1:
		var a: Vector2 = EDGE[i]
		var c: Vector2 = EDGE[i+1]
		var m := Vector2(304.8,190.0)
		cells.append([[Vector3(a.x,top[i]-.05,-a.y),Vector3(c.x,top[i+1]-.05,-c.y),Vector3(m.x+.3,19.99,-m.y),Vector3(m.x-.3,20.0,-m.y)],[Vector2(a.x,-a.y),Vector2(c.x,-c.y),Vector2(m.x+.3,-m.y),Vector2(m.x-.3,-m.y)]])
	var skin := scan_skin("step_granite",1.3,1.6,"6b6966")
	if not skin:
		skin = gen("p_stone_grain",1.1,true,"6b6966")
		skin.normal_scale = 1.8
	sheet(turned(cells),skin,"TeaRockTop")
	for p: Vector2 in [Vector2(304.1,189.62),Vector2(304.9,189.66)]:
		feet.append(Vector3(p.x,19.6,-p.y))

# "m#색"은 아연 도금하고 칠한 쇠. 나뭇결이나 시멘트 결을 입히지 않는다.
func part_material(tint: String) -> Material:
	if tint.begins_with("m#"):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tint.get_slice("#",1))
		mat.roughness = .52
		mat.metallic = .35
		return mat
	return super.part_material(tint)

# 세로줄 끝이 위에서 세모로 말리고 밑에서 살짝 휜 철망. 가까이서는 철사를 하나씩, 멀리서는 무늬 판으로 그린다.
func curl_fence(line: Array,base: float) -> void:
	const TALL := 1.78
	const STEP := .07
	const NEAR := 13.
	const POST := "m#6c706d"
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("545a5c")
	steel.roughness = .5
	steel.metallic = .45
	var curl := [Vector2(.012,.022),Vector2(.0,.060),Vector2(0,TALL-.10),Vector2(.012,TALL-.04),Vector2(.075,TALL+.035),Vector2(.088,TALL+.015),Vector2(.080,TALL-.035),Vector2(.012,TALL-.055)]
	for k in line.size()-1:
		var a: Vector2 = line[k]
		var c: Vector2 = line[k+1]
		var u := (c-a).normalized()
		var out := Vector2(u.y,-u.x)
		var spans := maxi(1,roundi(a.distance_to(c)/1.9))
		for i in spans:
			var p := a.lerp(c,float(i)/spans)
			var q := a.lerp(c,float(i+1)/spans)
			var long := p.distance_to(q)
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			var spot := func(s: float,d: float,y: float) -> Vector3:
				var g := p+u*s+out*(d+.034)
				return Vector3(g.x,base+y,-g.y)
			var wires := roundi(long/STEP)
			for w in wires+1:
				var s := long*w/wires
				wire(tool,curl.map(func(v: Vector2) -> Vector3: return spot.call(s,v.x,v.y)),.0031)
			for y: float in [.030,.12,.36,.60,.84,1.08,1.32,1.56]:
				wire(tool,[spot.call(0.,.004,y),spot.call(long,.004,y)],.0031)
			for v: Vector2 in [curl[4],curl[6]]:
				wire(tool,[spot.call(0.,v.x,v.y),spot.call(long,v.x,v.y)],.0031)
			var node := MeshInstance3D.new()
			node.name = "TeaCurlWire"
			node.mesh = tool.commit()
			node.material_override = steel
			node.visibility_range_end = NEAR
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			var g := Vector3(p.x,base,-p.y)
			var h := Vector3(q.x,base,-q.y)
			fences.append(Transform3D(Basis(h-g,Vector3.UP*TALL,(h-g).cross(Vector3.UP).normalized()),(g+h)*.5+Vector3.UP*TALL*.5+Vector3(out.x,0,-out.y)*.034))
			var turn := turn_of(p,q)
			piece(g+Vector3.UP*(TALL*.5-.02),Vector3(.042,TALL+.06,.034),POST,turn)
			piece(g+Vector3.UP*(TALL+.012),Vector3(.045,.010,.037),"m#4b4c49",turn)
			for y: float in [.13,.70,1.22]:
				piece(g+Vector3.UP*y+Vector3(out.x,0,-out.y)*.026,Vector3(.052,.026,.018),"m#3a3b39",turn)
			# 두 장이 만나는 자리를 쇠판 둘과 볼트로 물렸다.
			if i%2==0 and long>1.2:
				var mid := g.lerp(h,.5)+Vector3(out.x,0,-out.y)*.044
				var way := Vector3(u.x,0,-u.y)
				for y: float in [.32,.76,1.20]:
					for side: float in [-1.,1.]:
						piece(mid+Vector3.UP*y+way*side*.048,Vector3(.058,.036,.006),"m#40413f",turn)
						piece(mid+Vector3.UP*y+way*side*.050+Vector3(out.x,0,-out.y)*.005,Vector3(.011,.011,.008),"m#6d6e69",turn)
					piece(mid+Vector3.UP*y,Vector3(.040,.026,.014),"m#333432",turn)
	var last: Vector2 = line[-1]
	piece(Vector3(last.x,base+TALL*.5-.02,-last.y),Vector3(.042,TALL+.06,.034),POST)

# 가는 철사 한 줄. 네모난 단면을 꺾인 점마다 잇는다.
func wire(tool: SurfaceTool,points: Array,r: float) -> void:
	var way: Vector3 = (points[1]-points[0]).normalized()
	var x := way.cross(Vector3(.31,.17,.93)).normalized()
	var old := []
	for i in points.size():
		var a: Vector3 = points[maxi(i-1,0)]
		var c: Vector3 = points[mini(i+1,points.size()-1)]
		way = (c-a).normalized()
		x = (x-way*x.dot(way)).normalized()
		var y := way.cross(x)
		var ring := []
		for k in 4:
			var n := x*cos(k*PI*.5)+y*sin(k*PI*.5)
			ring.append([points[i]+n*r,n])
		if old:
			for k in 4:
				var h := (k+1)%4
				for v: Array in [old[k],ring[h],old[h],old[k],ring[k],ring[h]]:
					tool.set_normal(v[1])
					tool.add_vertex(v[0])
		old = ring

# 멀리서 보이는 철망 무늬. 세로줄 7cm, 가로줄 22cm
func wire_panels() -> void:
	var code := Shader.new()
	code.code = """shader_type spatial;
render_mode cull_disabled;
varying vec2 q;
void vertex() { q = VERTEX.xy*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz)); }
void fragment() {
	vec2 p = q/vec2(.07,.22);
	vec2 w = fwidth(p);
	vec2 edge = abs(fract(p+.5)-.5);
	vec2 half_wire = vec2(.040,.013);
	vec2 wire = 1.-smoothstep(half_wire,half_wire+min(w*.5,vec2(.11)),edge);
	float cover = max(wire.x,wire.y)*(1.-smoothstep(.55,1.3,max(w.x,w.y)));
	if (cover<.42) discard;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = vec3(.135,.145,.148);
	ROUGHNESS = .6;
	METALLIC = .3;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = code
	var quad_mesh := QuadMesh.new()
	quad_mesh.material = mat
	for at_fence in fences:
		var node := MeshInstance3D.new()
		node.name = "TeaWire"
		node.mesh = quad_mesh
		node.transform = at_fence
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_begin = 13.
		node.visibility_range_end = 90.
		add_child(node)

# 골목 바닥. 자리와 높이는 tools/world/tea_lane.py의 LANE과 같다.
func lane_level(p: Vector2) -> float:
	const AT_X := [296.4,299.6,300.7,303.2,304.,305.,306.,307.,308.,309.,310.2]
	const AT_Y := [19.47,19.52,19.49,19.40,19.45,19.55,19.67,19.75,19.81,19.86,19.88]
	var y: float = AT_Y[10]
	for i in 10:
		if p.x<=AT_X[i+1]:
			y = lerpf(AT_Y[i],AT_Y[i+1],clampf((p.x-AT_X[i])/(AT_X[i+1]-AT_X[i]),0.,1.))
			break
	return y+maxf(0.,p.y-190.5)*.065

# 여러 번 덧바른 시멘트. 벽 밑은 젖고 이끼가 끼고 가운데는 밟혀서 밝다.
func lane_floor() -> void:
	var ring := PackedVector2Array([Vector2(297.72,186.0),Vector2(300.64,186.86),Vector2(302.0,186.9),Vector2(310.36,188.60),Vector2(310.36,191.9)])
	for i in range(8,-1,-1):
		ring.append(LANE_EDGE[i])
	var blotch := FastNoiseLite.new()
	blotch.seed = 31
	blotch.frequency = .55
	const CELL := .22
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in 67:
		for iy in 30:
			var from := Vector2(295.8+ix*CELL,185.82+iy*CELL)
			var square := PackedVector2Array([from,from+Vector2(CELL,0),from+Vector2(CELL,CELL),from+Vector2(0,CELL)])
			for part: PackedVector2Array in Geometry2D.intersect_polygons(square,ring):
				var index := Geometry2D.triangulate_polygon(part)
				for k in range(0,index.size(),3):
					var tri := [part[index[k]],part[index[k+1]],part[index[k+2]]]
					if ((tri[1]-tri[0]) as Vector2).cross(tri[2]-tri[0])>0.:
						tri.reverse()
					for p: Vector2 in tri:
						var wall_near := INF
						for w in 8:
							wall_near = minf(wall_near,p.distance_to(Geometry2D.get_closest_point_to_segment(p,LANE_EDGE[w],LANE_EDGE[w+1]))-.2)
						var house := (p-Vector2(310.34,188.65)).dot(Vector2(-.1975,.98))
						var damp := maxf(1.-smoothstep(.0,.40,wall_near),(1.-smoothstep(.12,.42,house))*(1. if p.x>302. else 0.))
						# 거칠고 어두운 녹회색. 문 앞에 따로 친 판은 더 짙고, 벽 밑에는 이끼가 낀다.
						var v := .35+.18*smoothstep(308.4,310.2,p.x)+.11*blotch.get_noise_2d(p.x*3.,p.y*3.)+.08*blotch.get_noise_2d(p.x*11.,p.y*11.)-.17*damp
						if Geometry2D.is_point_in_polygon((tri[0]+tri[1]+tri[2])/3.,DOOR_SLAB):
							v -= .09
						tool.set_color(Color(v*.90,v*.97,v*.98).lerp(Color(.27,.31,.20),.45*damp*clampf(.5+blotch.get_noise_2d(p.x*5.,p.y*5.),0.,1.)))
						tool.set_uv(p)
						tool.set_normal(Vector3.UP)
						tool.set_tangent(Plane(1,0,0,1))
						tool.add_vertex(Vector3(p.x,lane_level(p)+.012+.006*blotch.get_noise_2d(p.x*6.,p.y*6.),-p.y))
	# 잔돌이 드러난 거친 시멘트
	var skin := scan_skin("pitted_concrete",1.15,1.7)
	if not skin:
		skin = gen("p_conc_pebbled",1.2,true)
		skin.vertex_color_use_as_albedo = true
		skin.vertex_color_is_srgb = true
		skin.normal_scale = 1.6
	skin.roughness = .95
	var node := MeshInstance3D.new()
	node.name = "TeaLaneFloor"
	node.mesh = tool.commit()
	node.material_override = skin
	add_child(node)
	# 판을 나눈 줄눈(이끼가 낀 것은 넓고 푸르다)과 마른 금
	for line: Array in [
		[Vector2(302.6,188.25),Vector2(303.3,187.32),.020,"s#353a28"],
		[Vector2(301.0,187.0),Vector2(302.6,188.25),.018,"s#353a28"],[Vector2(302.6,188.25),Vector2(302.45,189.6),.012,"s#3c3e34"],
		[Vector2(308.3,188.42),Vector2(308.1,190.7),.012,"s#3c3e34"],
		[Vector2(303.4,188.7),Vector2(304.9,189.3),.005,"s#33342d"],[Vector2(306.4,188.6),Vector2(307.5,189.9),.005,"s#33342d"],[Vector2(306.9,189.2),Vector2(306.7,190.15),.004,"s#33342d"],[Vector2(308.6,189.0),Vector2(309.9,190.4),.006,"s#33342d"]]:
		var a: Vector2 = line[0]
		var c: Vector2 = line[1]
		var side := (c-a).orthogonal().normalized()
		var last := a
		var parts := ceili(a.distance_to(c)/.16)
		for i in range(1,parts+1):
			var bend := .10 if line[2]<.01 else .03
			var p := a.lerp(c,float(i)/parts)+side*bend*blotch.get_noise_2d(i*2.3,a.x*7.+a.y*31.)*(0. if i==parts else 1.)
			span(Vector3(last.x,lane_level(last)+.013,-last.y),Vector3(p.x,lane_level(p)+.013,-p.y),line[2],.010,line[3])
			last = p
	grate(Vector3(309.75,lane_level(Vector2(309.75,190.95))+.016,-190.95),Vector2(.0,1.),Vector2(.42,.42))

# 공터 모퉁이의 전봇대 둘과 골목 위를 지나는 전선(N081·N077·N073·N100)
func lane_poles() -> void:
	var main := Transform3D(Basis(Vector3.UP,1.15),Vector3(310.62,20.0,-194.05))
	gear.put("pole",main)
	gear.put("pole_trans_one",main)
	var slim := Transform3D(Basis(Vector3.UP,.5),Vector3(310.52,19.95,-192.55))
	gear.put("pole_steel",slim)
	feet.append_array([main.origin,slim.origin])
	var gym := Vector3(275.75,18.4,-182.95)
	for s: float in [-.56,-.32,.32,.56]:
		gear.wire(main*Vector3(s,8.74,.21),gym+Vector3(.95,0,.3).normalized()*s*1.4+Vector3.UP*10.5,.9,.012)
	for k in 3:
		gear.wire(slim*Vector3(0,7.5-k*.32,0),gym+Vector3.UP*(8.6-k*.4),1.1+k*.12,[.016,.022,.030][k])
	gear.put("cable_joint",Transform3D(Basis(Vector3.UP,.18),slim.origin+Vector3(-1.1,6.78,.30)))
	gear.wire(main*Vector3(.22,6.15,0),slim*Vector3(0,6.6,0),.06,.026)
	gear.wire(main*Vector3(.22,5.78,0),slim*Vector3(0,6.2,0),.08,.034)
	# 함석집, 찻집, 공터 동쪽 집으로 들어가는 선
	gear.wire(slim*Vector3(0,7.2,0),Vector3(310.32,24.95,-188.72),.25,.012)
	gear.wire(slim*Vector3(0,7.1,0),Vector3(310.40,24.75,-188.62),.32,.012)
	gear.wire(slim*Vector3(0,6.8,0),Vector3(312.40,23.0,-181.6),.45,.012)
	gear.wire(main*Vector3(0,6.9,0),Vector3(312.55,25.9,-206.2),.30,.012)

# 갈림길의 허옇게 마른 시멘트 바닥(N073). 구운 길의 삼각형을 그대로 오려 써서 폭과 비탈은 바뀌지 않는다.
# 북쪽은 새로 바른 데가 끝나는 줄에서 자른다.
func slope_road(village: Node3D) -> void:
	const NEAR := AABB(Vector3(309.6,18.2,-199.),Vector3(6.6,3.,19.))
	var ring := PackedVector2Array([Vector2(310.36,188.6),Vector2(311.6,180.2),Vector2(316.2,180.2),Vector2(316.2,196.9),Vector2(309.6,198.6),Vector2(309.6,191.9),Vector2(310.36,191.9)])
	var blotch := FastNoiseLite.new()
	blotch.seed = 47
	blotch.frequency = .5
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stack := []
	for part: Node in village.find_children("*","MeshInstance3D",true,false):
		var skin := (part as MeshInstance3D).material_override as ShaderMaterial
		if not skin or skin.shader.resource_path!="res://shaders/Ground.gdshader" or skin.get_shader_parameter("soil"):
			continue
		var mesh: Mesh = (part as MeshInstance3D).mesh
		if not mesh or not mesh.get_aabb().intersects(NEAR):
			continue
		var points := mesh.get_faces()
		for i in range(0,points.size(),3):
			var tri := [points[i],points[i+1],points[i+2]]
			var up: Vector3 = (tri[2]-tri[0]).cross(tri[1]-tri[0])
			if NEAR.intersects(AABB(tri[0],Vector3.ZERO).expand(tri[1]).expand(tri[2])) and up.y>up.length()*.7 and up.length()>.00001:
				stack.append(tri)
	while not stack.is_empty():
		var tri: Array = stack.pop_back()
		# 얼룩이 점 색으로 실리도록 긴 변의 가운데를 나눈다.
		var far := 0
		for k in 3:
			if (tri[k] as Vector3).distance_to(tri[(k+1)%3])>(tri[far] as Vector3).distance_to(tri[(far+1)%3]):
				far = k
		var a: Vector3 = tri[far]
		var c: Vector3 = tri[(far+1)%3]
		var e: Vector3 = tri[(far+2)%3]
		if a.distance_to(c)>.30:
			var m := (a+c)*.5
			stack.append([a,m,e])
			stack.append([m,c,e])
			continue
		var mid := (a+c+e)/3.
		if not Geometry2D.is_point_in_polygon(Vector2(mid.x,-mid.z),ring):
			continue
		for p: Vector3 in [a,c,e]:
			var wall_near := INF
			for w in SLOPE_WALL.size()-1:
				wall_near = minf(wall_near,Vector2(p.x,-p.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(p.x,-p.z),SLOPE_WALL[w],SLOPE_WALL[w+1])))
			var v := .74+.13*blotch.get_noise_2d(p.x*3.,p.z*3.)+.09*blotch.get_noise_2d(p.x*12.,p.z*12.)-.20*(1.-smoothstep(.08,.45,wall_near))
			tool.set_color(Color(v*.95,v*.98,v*1.035))
			tool.set_uv(Vector2(p.x,p.z))
			tool.set_normal(Vector3.UP)
			tool.set_tangent(Plane(1,0,0,1))
			tool.add_vertex(p+Vector3.UP*(.013+.005*blotch.get_noise_2d(p.x*6.,p.z*6.)))
	var node := MeshInstance3D.new()
	node.name = "TeaSlopeRoad"
	node.mesh = tool.commit()
	if node.mesh.get_surface_count()==0:
		node.free()
		return
	# 잔돌이 드러난 거친 시멘트
	var skin := scan_skin("pitted_concrete",1.15,1.7)
	if not skin:
		skin = gen("p_conc_pebbled",1.2,true)
		skin.vertex_color_use_as_albedo = true
		skin.vertex_color_is_srgb = true
		skin.normal_scale = 1.6
	skin.roughness = .95
	node.material_override = skin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# 비탈길 동쪽의 거뭇한 블록담(N073). 긴 블록을 한 장씩 쌓았고 윗면은 한 단씩 층진다. 갓과 기둥은 없다.
func slope_blocks() -> void:
	const LONG := .42
	const TALL := .20
	const SEAM := [0.,.003,.008]
	var tops := [21.92,21.92,21.72,21.52,21.32,21.12,20.92,20.72]
	var luck := RandomNumberGenerator.new()
	luck.seed = 73
	var stain := FastNoiseLite.new()
	stain.seed = 21
	stain.frequency = .8
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := 0.
	for i in SLOPE_WALL.size()-1:
		var a: Vector2 = SLOPE_WALL[i]
		var c: Vector2 = SLOPE_WALL[i+1]
		var long := a.distance_to(c)
		var u := (c-a)/long
		var top: float = tops[i]
		var n := Vector2(-u.y,u.x)*.075
		for side: float in [-1.,1.]:
			for j in ceili((top-18.)/TALL):
				var y1 := top-j*TALL
				var from := -fposmod(run,LONG)
				while from<long-.005:
					var s0 := maxf(from,0.)
					var s1 := minf(from+LONG,long)
					from += LONG
					if s1-s0<.004:
						continue
					var tone := luck.randf_range(.93,1.05)
					var push := luck.randf_range(-.0025,.0025)
					var xs := []
					var ys := []
					for q: Array in [[xs,s0,s1,3],[ys,y1-TALL,y1,2]]:
						var edge := minf(1.,(float(q[2])-float(q[1]))/.03)
						for v: float in SEAM:
							q[0].append(q[1]+v*edge)
						for k in range(1,q[3]):
							q[0].append(lerpf(q[1],q[2],float(k)/q[3]))
						for k in 3:
							q[0].append(q[2]-SEAM[2-k]*edge)
					var grid := []
					for y: float in ys:
						var row := []
						for x: float in xs:
							var p := a+u*x
							var d := minf(minf(x-s0,s1-x),minf(y-y1+TALL,y1-y))
							var g := Vector3(p.x,y,-p.y)
							# 줄눈은 얕고 둥글게 꺼진다. 깊게 접으면 비 오는 날 젖은 턱이 하얗게 번쩍인다.
							var lift := lerpf(-.0028,push+.0012*stain.get_noise_3d(g.x*20.,g.y*20.,g.z*20.),smoothstep(0.,.006,d))
							# 윗단에서 흘러내린 검은 물때와 밑단의 습기
							var drip := smoothstep(-.05,.35,stain.get_noise_2d((run+x)*6.,y*.7))*(1.-smoothstep(.0,.85+.5*stain.get_noise_1d((run+x)*2.+60.),top-y))
							var v := (.47+.10*stain.get_noise_3d(g.x*2.,g.y*3.,g.z*2.))*tone*(1.-.45*drip)
							v *= 1.-.26*(1.-smoothstep(.0,.0055,d))-.40*(1.-smoothstep(.0,.55+.35*stain.get_noise_1d((run+x)*3.),y-19.6))
							var spot := p+n*side*(1.+lift/.075)
							# 볕이 덜 드는 데는 이끼가 옅게 앉아 푸른 갈색이 돈다.
							var moss := smoothstep(-.10,.35,stain.get_noise_3d(g.x*1.3+9.,g.y*1.1,g.z*1.3))
							row.append([Vector3(spot.x,y,-spot.y),Color(v*lerpf(.955,.85,moss),v*lerpf(.955,.84,moss),v*lerpf(.92,.76,moss)),Vector2(run+x,-y)])
						grid.append(row)
					for m in ys.size()-1:
						for h in xs.size()-1:
							var order := [grid[m][h],grid[m+1][h+1],grid[m][h+1],grid[m][h],grid[m+1][h],grid[m+1][h+1]]
							if side>0.:
								order.reverse()
							for q: Array in order:
								tool.set_color(q[1])
								tool.set_uv(q[2])
								tool.add_vertex(q[0])
		piece(Vector3((a.x+c.x)*.5,top-.006,-(a.y+c.y)*.5),Vector3(long+.05,.024,.146),"s#8b887c",turn_of(a,c))
		# 단이 지는 자리와 끝의 옆면
		piece(Vector3(c.x,(18.+top)*.5,-c.y),Vector3(.05,top-18.02,.142),"s#827f74",turn_of(a,c))
		if i==0:
			piece(Vector3(a.x,(18.+top)*.5,-a.y),Vector3(.05,top-18.02,.142),"s#827f74",turn_of(a,c))
		run += long
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "TeaSlopeWall"
	node.mesh = tool.commit()
	node.material_override = rough_cement()
	add_child(node)
	# 북쪽으로 늘린 끝을 사람이 지나지 못하게 한다.
	for p: Vector2 in [Vector2(313.16,193.0),Vector2(313.10,192.4)]:
		feet.append(Vector3(p.x,19.9,-p.y))

# --- 찻집 --------------------------------------------------------------------

# 찻집 좌표: x는 동쪽 벽의 남쪽 모서리에서 북으로, z는 비탈길 쪽
func tea_body() -> void:
	prism([at(.02,-5.62),at(2.98,-6.15),at(2.98,-.06),at(.02,-.06)],18.0,LOW_EAVE,"33241b")
	prism([at(-1.72,-5.6),at(.02,-5.66),at(.02,-1.10),at(-1.72,-1.16)],18.0,LOW_EAVE,"33241b")
	# 볕에 바랜 갈색 골함석. 비탈길 쪽, 문 옆으로 꺾인 면, 남쪽 옆면
	var skin := ribbed_skin(TEA_TIN,TEA_RIB,.50,0.,.8,.5)
	var worn := func(x: float,r: int) -> float: return .10+.08*r+.06*sin(x*4.)
	ribbed(wall,box_poly(0,18.6,3.0,LOW_EAVE+.02),[18.6,20.9],skin,worn,"TeaEast",[],TEA_RIB,.0095)
	var side := wall*Transform3D(Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)*Basis(Vector3.UP,PI),Vector3(0,0,-1.06))
	ribbed(side,box_poly(-.02,18.6,1.06,LOW_EAVE+.12),[18.6,20.9],skin,worn,"TeaJamb",[],TEA_RIB,.0095)
	var back := wall*Transform3D(Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)*Basis(Vector3.UP,PI),Vector3(-1.74,0,-5.62))
	ribbed(back,PackedVector2Array([Vector2(0,18.),Vector2(4.52,18.),Vector2(4.52,low_roof(-1.10)-.14),Vector2(0,low_roof(-5.62)-.14)]),[18.,20.3,21.9],skin,func(x: float,r: int) -> float: return .30+.1*sin(x*3.+r),"TeaSouth",[],TEA_RIB,.0095)
	b(-.87,(SILL_Y+2.30+LOW_EAVE+.1)*.5,-1.04,1.76,LOW_EAVE-SILL_Y-2.20,.05,"4#4a3324")
	b(.0,20.2,.0,.075,2.9,.075,"4#5a3d29")
	b(-1.76,20.2,-1.03,.10,2.9,.12,"4#46301f")
	b(-1.76,20.0,.62,.10,3.1,.10,"4#46301f")
	pipe_at([Vector3(.16,LOW_EAVE-.14,.60),Vector3(.16,LOW_EAVE-.40,.08),Vector3(.16,19.15,.07)],.038,"d9d6cb")
	rain_head(Vector3(-1.95,LOW_EAVE-.17,.78),"8f9491")
	rain_head(Vector3(.16,LOW_EAVE-.17,.76),"8f9491")
	# 문턱 옆의 배수 구멍
	tube(tubes,wall*Vector3(.035,18.98,.42),.040,.10,"d9d6cb",PI*.5)
	tube(tubes,wall*Vector3(-.012,18.98,.42),.030,.02,"1d1c1a",PI*.5)
	for y: float in [19.8,20.9]:
		b(.16,y,.05,.12,.022,.10,"9b988c")

func tin_window(x: float,y: float,z: float,w: float,h: float) -> void:
	b(x,y,z+.02,w+.12,h+.12,.06,"b7b8b0")
	b(x,y,z+.05,w,h,.03,"4a5552")
	b(x,y,z+.075,.05,h,.03,"b7b8b0")
	b(x,y-h*.5-.06,z+.07,w+.18,.04,.12,"a6a79f")

func low_roof(z: float) -> float:
	return lerpf(LOW_EAVE-.10,22.95,clampf((.72-z)/6.75,0.,1.))

func tea_roofs() -> void:
	# 비탈길로 낮게 드리운 외쪽 함석지붕. 처마 밑에는 검게 그을린 널을 댔다.
	const GAP := .092
	var fall := (low_roof(-6.03)-low_roof(.72))/6.75
	var up := Vector3(0,fall,-1.).normalized()
	var long := 6.80*sqrt(1.+fall*fall)
	var face := wall*Transform3D(Basis(Vector3.RIGHT,up,Vector3.RIGHT.cross(up)),Vector3(0,low_roof(.72),.76))
	ribbed(face,box_poly(-2.14,0.,3.03,long),[0.,1.75,3.45,5.15],ribbed_skin("4f3a33",GAP,.72,0.,.7,.5),func(x: float,r: int) -> float: return .14+.12*sin(x*3.1+r*1.7),"TeaLowTin",[],GAP,.0115)
	var turn := wall.basis*Basis(Vector3.RIGHT,Vector3.RIGHT.cross(up)*-1.,up)
	for i in 6:
		var z := .60-i*.31
		piece(wall*Vector3(.45,low_roof(z)-.045,z),Vector3(5.10,.018,.300),["4#3a291e","4#33241a","4#402d20"][i%3],Basis(turn.x,-turn.y,-turn.z))
	b(.45,low_roof(.70)-.09,.68,5.1,.12,.05,"33261e")
	# 처마 안쪽의 검은 서까래와 널
	for i in 13:
		var x := -2.0+i*.41
		bar(Vector3(x,low_roof(.66)-.10,.66),Vector3(x,low_roof(-1.02)-.10,-1.02),.07,"2e231c")
	pipe_at([Vector3(-2.12,LOW_EAVE-.10,.80),Vector3(3.0,LOW_EAVE-.06,.80)],.042,"cfcabd")
	pipe_at([Vector3(-1.95,LOW_EAVE-.12,.78),Vector3(-1.88,LOW_EAVE-.45,.50),Vector3(-1.86,18.5,.46)],.036,"bfc3c2")

# 홈통 끝에 달린 깔때기 물받이. 아래가 좁다.
func rain_head(p: Vector3,tint: String) -> void:
	rounded(p.x,p.y,p.z,.14,.10,.125,.012,tint,.45)
	rounded(p.x,p.y-.085,p.z,.10,.10,.095,.012,tint,.45)
	b(p.x,p.y+.05,p.z,.155,.016,.14,tint)

# 처마 밑 안으로 물러난 미닫이 두 짝. 아래는 무늬유리, 위는 맑은 유리
func tea_door() -> void:
	const Z := -1.02
	const HIGH := 2.18
	b(-.88,SILL_Y+HIGH*.5,Z,1.76,HIGH,.06,"2a1f18")
	for x: float in [-1.70,-.88,-.06]:
		b(x,SILL_Y+HIGH*.5,Z+.06,.10,HIGH,.10,"3b2a1f")
	b(-.88,SILL_Y+HIGH+.04,Z+.05,1.80,.14,.14,"3b2a1f")
	b(-.88,SILL_Y+.03,Z+.08,1.72,.07,.16,"4a3a2c")
	# 잎무늬 유리. 뒤가 비치지 않고 하늘빛을 뿌옇게 되돌린다.
	var leaf_glass := gen("p_glass_leaf",.6,true,"cdc8b6")
	leaf_glass.normal_scale = 2.4
	leaf_glass.roughness = .30
	leaf_glass.metallic_specular = .6
	leaf_glass.emission_enabled = true
	leaf_glass.emission = Color("d8a85c")
	leaf_glass.emission_energy_multiplier = .04
	# 오른쪽 문짝 윗부분은 갈아 끼운 맑은 유리다. 이야기 c4_03에서 문 앞에 선 사람이 비친다.
	var clear := StandardMaterial3D.new()
	clear.albedo_color = Color("1c211e")
	clear.roughness = .05
	clear.metallic_specular = .9
	const WOOD := "3a2a1e"
	for leaf in 2:
		var mid := -1.30+leaf*.83
		var z := Z+.055+leaf*.035
		for part: Array in [[.20,.98,leaf_glass],[.98,2.10,[leaf_glass,clear][leaf]]]:
			var at := [Vector2(-.38,part[0]),Vector2(.38,part[0]),Vector2(.38,part[1]),Vector2(-.38,part[1])]
			sheet(turned([[at.map(func(p: Vector2) -> Vector3: return Vector3(mid+p.x,SILL_Y+p.y,z)),at.map(func(p: Vector2) -> Vector2: return Vector2(mid+p.x+leaf*.23,-p.y))]]),part[2],"TeaGlass")
		for x: float in [-.38,-.19,0.,.19,.38]:
			var wide := .055 if absf(x)>.3 else .026
			b(mid+x,SILL_Y+1.10,z+.018,wide,2.02,.028,WOOD)
		b(mid,SILL_Y+.13,z+.019,.80,.17,.030,WOOD)
		b(mid,SILL_Y+.47,z+.018,.76,.022,.024,WOOD)
		b(mid,SILL_Y+.98,z+.020,.80,.055,.030,WOOD)
		b(mid,SILL_Y+2.09,z+.020,.80,.06,.030,WOOD)
	# 문 위의 알전구, 작은 나무 간판, 영업 팻말
	bar(Vector3(-.88,LOW_EAVE-.02,-.35),Vector3(-.88,LOW_EAVE-.20,-.35),.012,"24211e")
	var bulb := SphereMesh.new()
	bulb.radius = .05
	bulb.height = .11
	var lamp := MeshInstance3D.new()
	lamp.name = "TeaBulb"
	lamp.mesh = bulb
	var warm := StandardMaterial3D.new()
	warm.albedo_color = Color("f4ead2")
	warm.emission_enabled = true
	warm.emission = Color("ffdca0")
	warm.emission_energy_multiplier = .6
	lamp.material_override = warm
	lamp.transform = wall*Transform3D(Basis.IDENTITY,Vector3(-.88,LOW_EAVE-.26,-.35))
	add_child(lamp)
	b(.42,20.62,.085,.40,1.05,.05,"5a412d")
	b(.42,20.62,.115,.34,.99,.012,"6b4f37")
	for i in 2:
		paint(["喫","茶"][i],.42,20.94-i*.21,.125,.15,"efe3c4")
	for i in 4:
		paint("石だたみ"[i],.42,20.53-i*.115,.125,.095,"efe3c4")
	b(-1.30,SILL_Y+1.42,Z+.135,.24,.13,.012,"efe6cf")
	paint("準備中",-1.30,SILL_Y+1.42,Z+.143,.060,"5a3324")

func ledge_top(x: float) -> float:
	return maxf(19.06,lerpf(19.06,19.62,(x-5.2)/2.3))

# 벽 밑의 자연석 턱. 돌 위로 시멘트를 울퉁불퉁하게 발라 넘겼고, 그 안쪽 흙에 깨진 돌과 엎어 둔 화분이 놓였다(N100).
func tea_ledge() -> void:
	const FROM := .06
	const STEP := .11
	const COUNT := 68
	var wave := FastNoiseLite.new()
	wave.seed = 100
	wave.frequency = 1.1
	var stone := gen("p_stone_yatsumi",1.9,true)
	stone.normal_scale = 1.6
	var cement := gen("p_mortar_spray",1.4,true,"d8d2c4")
	var soil := gen("p_mortar_spray",.7,true,"a08a6c")
	var faces := [[],[],[]]
	var rows := []
	for i in COUNT+1:
		var x := FROM+i*STEP
		var low := lerpf(18.0,19.0,clampf(x/7.5,0.,1.))-.4
		var top := ledge_top(x)+.03*wave.get_noise_1d(x*2.3)
		var bulge := .69+.035*wave.get_noise_1d(x*1.7+40.)
		# 시멘트가 흘러내린 아래 끝
		var drip := top-.13-.10*(wave.get_noise_1d(x*2.9+90.)+.35)
		rows.append([Vector3(x,low,bulge+.05),Vector3(x,drip,bulge),Vector3(x,drip+.005,bulge+.022),Vector3(x,top-.045,bulge+.004),
			Vector3(x,top-.008,bulge-.05),Vector3(x,top,bulge-.11),Vector3(x,top-.012,.44+.03*wave.get_noise_1d(x*3.7+200.)),Vector3(x,top-.05,.40+.03*wave.get_noise_1d(x*3.7+200.)),Vector3(x,top-.03,0.)])
	for i in COUNT:
		for k in 8:
			var points := [rows[i][k],rows[i+1][k],rows[i+1][k+1],rows[i][k+1]]
			var uvs := points.map(func(p: Vector3) -> Vector2: return Vector2(p.x,-p.y-(.75-p.z)*(1. if k>3 else 0.)))
			faces[0 if k==0 else (2 if k==7 else 1)].append([points,uvs])
	# 문 쪽 옆면
	var end: Array = rows[0]
	for k in 7:
		var side := [Vector3(FROM,end[k].y,0.),end[k],end[k+1],Vector3(FROM,end[k+1].y,0.)]
		faces[0 if k==0 else 1].append([side,side.map(func(p: Vector3) -> Vector2: return Vector2(p.z,-p.y))])
	for i in 3:
		sheet(turned(faces[i]),[stone,cement,soil][i],"TeaLedge")
	# 앞면은 크기가 제각각인 자연석을 모르타르로 붙였다.
	var line := []
	var low_at := []
	var top_at := []
	for i in 10:
		var x := FROM+i*(COUNT*STEP-.02)/9.
		var p := wall*Vector3(x,0,.665)
		line.append(Vector2(p.x,-p.z))
		low_at.append(lerpf(18.0,19.0,clampf(x/7.5,0.,1.))-.3)
		top_at.append(maxf(ledge_top(x)-.12,low_at[-1]+.36))
	var cobble := CarvedWall.new(line,low_at,top_at,-1.,.07,1003,.22)
	cobble.tones = ["a59c8a","978e7e","b3a893","8a8578","a89680","9b9a90","b8a78c"]
	cobble.roundness = .75
	cobble.mortar = 1.
	cobble.mud = Color(.60,.58,.53)
	cobble.fill(.30,[],.012,.055)
	cobble.backing()
	face_up(cobble,"TeaLedgeStone")
	# 엎어 둔 테라코타 화분
	var pot := MeshInstance3D.new()
	var body := CylinderMesh.new()
	body.top_radius = .095
	body.bottom_radius = .135
	body.height = .24
	body.radial_segments = 20
	body.rings = 1
	pot.name = "TeaPot"
	pot.mesh = body
	pot.material_override = part_material("s#a3674f")
	pot.transform = wall*Transform3D(Basis(Vector3(0,0,1),.05),Vector3(1.12,19.14,.26))
	add_child(pot)
	# 판돌, 붉은 벽돌, 흰 돌 조각. 놓인 방향과 기운 정도가 저마다 다르다.
	var luck := RandomNumberGenerator.new()
	luck.seed = 77
	for bit: Array in [[.62,.24,.30,.035,.24,"s#5c5f5e"],[.86,.42,.13,.06,.09,"s#a39b88"],[1.36,.22,.19,.09,.13,"s#cfcabd"],[1.42,.40,.24,.03,.17,"s#565a5a"],
			[1.66,.30,.22,.06,.10,"s#b98f7c"],[1.60,.47,.16,.05,.09,"s#a8604c"],[2.42,.42,.21,.06,.10,"s#a8604c"],[2.50,.20,.14,.07,.11,"s#aaa18d"],
			[3.42,.36,.20,.06,.10,"s#9a5a48"],[4.30,.30,.26,.05,.18,"s#6a6b66"],[4.62,.40,.15,.07,.11,"s#b3a995"],[5.0,.26,.21,.06,.10,"s#a8604c"]]:
		var turn := Basis(Vector3.UP,luck.randf_range(-.9,.9))*Basis(Vector3.RIGHT,luck.randf_range(-.16,.16))*Basis(Vector3.BACK,luck.randf_range(-.14,.14))
		piece(wall*Vector3(bit[0],ledge_top(bit[0])-.035+bit[3]*.5,bit[1]),Vector3(bit[2],bit[3],bit[4]),bit[5],wall.basis*turn)

# 모가 닳은 바위 하나. 벽 좌표에 놓는다.
func tea_boulder(at_p: Vector3,size: Vector3,seed_of: int,tint: String) -> void:
	const N := 26
	var rough := FastNoiseLite.new()
	rough.seed = seed_of
	rough.frequency = .8
	var luck := RandomNumberGenerator.new()
	luck.seed = seed_of
	var cuts := []
	for i in 9:
		cuts.append([Vector3(luck.randf_range(-1,1),luck.randf_range(-.4,1),luck.randf_range(-1,1)).normalized(),luck.randf_range(.72,.92)])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var spot := func(i: int,j: int) -> Vector3:
		var a := TAU*(i%(N*2))/(N*2)
		var e := PI*j/N-PI*.5
		var n := Vector3(cos(e)*cos(a),sin(e),cos(e)*sin(a))
		# 네모에 가까운 덩어리를 비스듬한 면 몇 개로 깎는다.
		var q := n/pow(pow(absf(n.x),3.)+pow(absf(n.y),3.)+pow(absf(n.z),3.),1./3.)
		for cut: Array in cuts:
			var over: float = q.dot(cut[0])-float(cut[1])
			if over>0.:
				q -= (cut[0] as Vector3)*over*.85
		return wall*(at_p+q*(1.+.16*rough.get_noise_3dv(n*2.)+.07*rough.get_noise_3dv(n*9.))*size)
	for i in N*2:
		for j in N:
			for k: Array in [[0,0],[1,1],[1,0],[0,0],[0,1],[1,1]]:
				tool.set_uv(Vector2((i+k[0])/7.,-(j+k[1])/9.))
				tool.add_vertex(spot.call(i+k[0],j+k[1]))
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	var skin := gen("p_stone_grain",.9,true,tint)
	skin.normal_scale = 1.7
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.name = "TeaBoulder"
	node.mesh = tool.commit()
	node.material_override = skin
	add_child(node)

# 석축 위의 시멘트 턱, 문 앞의 네 단, 화분
func tea_base() -> void:
	for item: Array in [[.34,.86,18.46],[.06,.34,18.68],[-.22,.06,18.89],[-1.02,-.17,SILL_Y]]:
		b(-.88,(17.6+item[2])*.5,(item[0]+item[1])*.5,1.62,item[2]-17.6,item[1]-item[0]+.02,["s#8d897e","s#99958a"][int(item[2]*10.)%2])
	b(-1.85,18.25,.05,.30,1.4,1.2,"s#a5a196")
	# 문 왼쪽의 시멘트를 뒤집어쓴 허연 바위
	var edge := []
	for q: Vector2 in [Vector2(-2.30,.42),Vector2(-2.16,.74),Vector2(-1.74,.76),Vector2(-1.71,.30)]:
		var p := wall*Vector3(q.x,0,q.y)
		edge.append(Vector2(p.x,-p.z))
	var pale := CarvedWall.new(edge,[17.2,17.2,17.3,17.5],[18.86,18.92,18.98,19.04],-1.,.12,1004,.10)
	pale.tones = ["c9c5b8","bcb8ab","d2cec2","b1ac9e"]
	pale.roundness = .9
	pale.mortar = 1.
	pale.mud = Color(.66,.64,.59)
	pale.fill(.46,[],.010,.075)
	pale.backing()
	face_up(pale,"TeaPaleRock")
	tea_boulder(Vector3(-2.02,18.88,.44),Vector3(.24,.15,.30),41,"b3aea2")
	tea_ledge()
	gear.put("pot_geranium",wall*Transform3D(Basis.from_scale(Vector3.ONE*1.1),Vector3(2.05,19.05,.34)),"efe6d8")
	gear.put("planter_empty",wall*Transform3D(Basis(Vector3.UP,PI*.5+.05),Vector3(2.95,19.05,.32)),"efe6d8")
	gear.put("pot_shrub",wall*Transform3D(Basis.IDENTITY,Vector3(3.8,19.06,.32)),"dcd8cf")
	# 비탈길 쪽 갈색 골판의 이음과 작은 환기 덮개
	hang("vent_hood",2.45,20.95,.02,"8b867a")
	hang("meter_dial",.75,19.95,.03)

# --- 골목 쪽 녹슨 벽 -----------------------------------------------------------

# --- 공터 동쪽의 집 B2113 -------------------------------------------------------

# 공터에서 보이는 서쪽 면(N077·N081). 두 층 흰 박공 앞에 낮은 흰 박공과 갈색 널 헛간이 붙었다.
# 옛 앞벽과 평평한 지붕은 tools/world/tea_lane.py의 ANNEX에서 걷는다. 헛간의 남쪽 현관은 그대로 둔다.
func lot_house() -> void:
	const FOOT := 20.35
	const PEAK := 25.35
	const EAVE := 23.15
	const MID := 3.55
	const HALF := 3.45
	const SHED := 7.05
	const LONG := 11.17
	const SHED_EAVE := 23.82
	var lime := gen("p_shikkui",2.4,true,"fffcf2")
	# 뒤의 두 층 박공. x는 북쪽 모서리에서 남쪽으로 잰다.
	frame(Vector3(312.49,0,-208.07),Vector3(.3398,0,.9405))
	var high := []
	for part: Array in [[-.02,26.52,4.89,28.56],[4.89,28.56,9.42,26.62]]:
		high.append([[Vector3(part[0],22.6,.15),Vector3(part[2],22.6,.15),Vector3(part[2],part[3],.15),Vector3(part[0],part[1],.15)],
			[Vector2(part[0],-22.6),Vector2(part[2],-22.6),Vector2(part[2],-part[3]),Vector2(part[0],-part[1])]])
	sheet(high,lime,"LotHouseHigh")
	# 남쪽 모서리에서 꺾인 벽도 같은 회벽으로 덮는다.
	b(9.67,25.05,.22,.60,2.86,.54,"2#b9b5aa")
	b(9.67,26.54,.22,.74,.10,.68,"43484c")
	b(.02,24.6,.12,.12,3.9,.12,"40342b")
	b(4.89,27.55,.18,.62,.42,.05,"4a3f35")
	for i in 5:
		b(4.89,27.40+i*.075,.22,.54,.03,.03,"6b5d4e")
	close("LotHouse_")
	# 앞의 낮은 박공. 길과 나란한 앞면을 쓴다.
	frame(Vector3(312.49,0,-208.07),Vector3(.0098,0,1.))
	var low := []
	for part: Array in [[.0,EAVE,MID,PEAK],[MID,PEAK,SHED,PEAK-(PEAK-EAVE)*(SHED-MID)/HALF]]:
		low.append([[Vector3(part[0],FOOT,.03),Vector3(part[2],FOOT,.03),Vector3(part[2],part[3],.03),Vector3(part[0],part[1],.03)],
			[Vector2(part[0],-FOOT),Vector2(part[2],-FOOT),Vector2(part[2],-part[3]),Vector2(part[0],-part[1])]])
	sheet(low,lime,"LotHouseLow")
	gable_roof(MID,HALF,PEAK,EAVE,-2.75,.30,"43484c","4a3b30")
	# 물이 튀어 바랜 밑동과 합판을 댄 문
	b(3.5,20.72,.06,7.0,.62,.07,"s#7d796f")
	b(3.95,21.62,.09,2.15,2.0,.06,"4#a88a62")
	for x: float in [2.85,3.95,5.05]:
		b(x,21.62,.13,.07,2.04,.04,"7d6345")
	b(3.95,22.66,.13,2.3,.08,.08,"5f4a36")
	b(5.95,21.60,.05,1.25,1.95,.05,"2c2723")
	b(5.95,22.62,.12,1.45,.12,.12,"4a3b30")
	b(1.45,22.55,.07,.95,.75,.06,"5a4a3c")
	b(1.45,22.55,.10,.83,.63,.02,"56625f")
	for i in 6:
		b(1.10+i*.14,22.55,.14,.03,.74,.03,"4a3b30")
	# 갈색 세로널 헛간
	b((SHED+LONG)*.5,(FOOT+SHED_EAVE)*.5,-.02,LONG-SHED,SHED_EAVE-FOOT,.12,"4#6b4a34")
	for i in 14:
		b(SHED+.22+i*.295,(FOOT+SHED_EAVE)*.5,.055,.045,SHED_EAVE-FOOT-.1,.03,"4#58402f")
	b((SHED+LONG)*.5,20.55,.07,LONG-SHED+.04,.42,.10,"s#77736a")
	for x: float in [SHED+.06,9.1,LONG-.05]:
		b(x,(FOOT+SHED_EAVE)*.5,.06,.12,SHED_EAVE-FOOT,.08,"403024")
	b((SHED+LONG)*.5,22.85,.06,LONG-SHED,.09,.07,"403024")
	b(8.1,21.72,.07,1.25,.72,.05,"403024")
	b(8.1,21.72,.10,1.12,.60,.02,"4f5b57")
	for i in 8:
		b(7.60+i*.143,21.72,.14,.03,.70,.03,"5b4433")
	# 남쪽 옆면의 위쪽. 지붕이 뒤로 갈수록 높아 생기는 세모를 널로 메운다.
	var rise := .24
	var cells := []
	cells.append([[Vector3(LONG+.02,SHED_EAVE-.12,.0),Vector3(LONG+.02,SHED_EAVE-.12,-2.85),Vector3(LONG+.02,SHED_EAVE+rise*2.85,-2.85),Vector3(LONG+.02,SHED_EAVE,.0)],[Vector2(0,0),Vector2(2.85,0),Vector2(2.85,-.8),Vector2(0,-.12)]])
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("5e3b25")
	dark.roughness = .9
	sheet(cells,dark,"LotHouseCheek")
	# 헛간 지붕
	var turn := wall.basis*Basis(Vector3.RIGHT,atan(rise))
	var deep := 4.1
	var middle := Vector3((SHED+LONG)*.5+.12,SHED_EAVE+.09-rise*(-1.6),-1.6)
	piece(wall*middle,Vector3(LONG-SHED+.55,.09,deep),"43484c",turn)
	piece(wall*(middle-Vector3.UP*.075),Vector3(LONG-SHED+.50,.05,deep-.05),"4f3b2a",turn)
	for i in 17:
		var x := SHED-.10+i*.277
		piece(wall*Vector3(x,middle.y+.06,middle.z),Vector3(.08,.05,deep),"4c5256",turn)
	b((SHED+LONG)*.5+.12,SHED_EAVE-.02-rise*.42,.46,LONG-SHED+.5,.10,.10,"8d8a80")
	pipe_at([Vector3(SHED+.12,SHED_EAVE-.15,.40),Vector3(SHED+.12,SHED_EAVE-.35,.14),Vector3(SHED+.12,20.4,.14)],.035,"b9b5a8")
	# 벽에 기대 둔 널과 상자
	for i in 5:
		piece(wall*Vector3(9.55+i*.17,21.20,.22-.01*i),Vector3(.15,1.55+.12*(i%3),.03),["4#8a6a48","4#6e5138","4#97795a"][i%3],wall.basis*Basis(Vector3.RIGHT,-.10))
	gear.put("crate_empty",wall*Transform3D(Basis(Vector3.UP,.06),Vector3(9.0,20.50,.32)),"ffffff")
	gear.put("crate",wall*Transform3D(Basis(Vector3.UP,-.05),Vector3(8.42,20.50,.31)),"ffffff")
	gear.put("crate_empty",wall*Transform3D(Basis(Vector3.UP,.09),Vector3(8.44,20.81,.31)),"e6dccb")
	# 북쪽 옆집 턱이 40cm 높다. 떠 보이던 판 밑을 시멘트 턱으로 막는다.
	piece(Vector3(312.0,20.63,-203.27),Vector3(1.02,.49,.06),"s#99958a",Basis(Vector3(-.942,0,-.335),Vector3.UP,Vector3(-.335,0,.942)))
	hang("meter_box",6.75,22.0,.07,"c9cdcc")
	# 낮은 처마 끝과 기대 둔 물건에 몸이 겹치지 않게 막는다.
	for x: float in [-.25,.25,.75,8.42,9.0,9.6,10.2]:
		feet.append(wall*Vector3(x,22. if x<1. else FOOT,.22))
	close("LotShed_")

# 크기가 제각각인 화강암을 맞물려 쌓은 석축. 돌은 재질(tools/world/lane_skins.py)로 그리고 면은 조금씩 배를 내민다.
# low와 high는 꺾인 점마다의 높이, inward 쪽이 길을 보는 면, lean은 바닥이 앞으로 나온 거리, rows는 돌 단 수다.
# soot는 발치에 낀 검은 물때의 짙기다.
# near는 앞뒤로 이어지는 다른 석축의 점이다. 넣으면 두 석축이 모서리에서 틈 없이 만난다.
func granite(line: Array,low: Array,high: Array,inward: float,lean: float,rows: int,title: String,key := "p_stone_ishigaki",tint := "ffffff",near := [],soot := 0.) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = .55
	var tall := 0.
	for i in line.size():
		tall += (high[i]-low[i])/line.size()
	# 재질 한 장은 2.6 m에 다섯 단이다.
	var skin := gen(key,clampf(tall/rows*5.,2.0,3.2),true,tint)
	skin.normal_scale = 1.2
	skin.vertex_color_use_as_albedo = soot>0.
	var run := absf(hash(title)%97)*.27
	var outs := []
	for i in line.size():
		var from: Vector2 = line[i-1] if i>0 else (near[0] if near and near[0] else 2.*line[0]-line[1])
		var to: Vector2 = line[i+1] if i<line.size()-1 else (near[1] if near and near[1] else 2.*line[i]-line[i-1])
		var u: Vector2 = (line[i]-from).normalized()
		var w: Vector2 = (to-line[i]).normalized()
		var n := Vector2(-u.y,u.x)
		var m := Vector2(-w.y,w.x)
		outs.append((n+m)/maxf(1.+n.dot(m),.7)*inward)
	var cells := []
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var long := a.distance_to(c)
		var count := maxi(1,roundi(long/.45))
		var spot := func(f: float,v: float) -> Vector3:
			var y := lerpf(lerpf(low[i],low[i+1],f),lerpf(high[i],high[i+1],f),v)
			var p := a.lerp(c,f)
			var swell := .045+.05*noise.get_noise_3d(p.x*3.,y*3.,p.y*3.)
			p += (outs[i] as Vector2).lerp(outs[i+1],f)*(swell+lean*(1.-v))
			return Vector3(p.x,y,-p.y)
		for k in count:
			for j in 4:
				var points := [spot.call(float(k)/count,j*.25),spot.call((k+1.)/count,j*.25),spot.call((k+1.)/count,(j+1)*.25),spot.call(float(k)/count,(j+1)*.25)]
				var uvs := []
				for q in 4:
					uvs.append(Vector2(run+long*(k+(1. if q in [1,2] else 0.))/count,-points[q].y))
				var cell := [points,uvs]
				if soot>0.:
					cell.append(points.map(func(p: Vector3) -> Color:
						var h := p.y-lerpf(low[i],low[i+1],clampf(Vector2(p.x,-p.z).distance_to(a)/long,0.,1.))
						var dark := soot*(1.-smoothstep(1.,3.3,h+1.9*noise.get_noise_2d(p.x*2.1+p.z*1.3,p.y*1.4)))
						return Color(1.-dark,1.-dark*.97,1.-dark*.90)))
				cells.append(cell)
		run += long
		# 크게 꺾이는 모서리에서는 면을 나눠 빛이 꺾이게 한다.
		if i==line.size()-2 or (c-a).normalized().dot((line[i+2]-c).normalized())<.9:
			sheet(cells if inward>0. else turned(cells),skin,title)
			cells = []
