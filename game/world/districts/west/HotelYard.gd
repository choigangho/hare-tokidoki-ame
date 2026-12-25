extends "res://world/districts/west/BankFork.gd"
## 산 위 호텔 앞마당과 주차장. F118·F116·F110 자리의 사진에 F101·F104·F108을 더해 벽과 계단 자리를 함께 풀었다.
## 바닥의 자리와 높이는 HotelYard.json이고 tools/world/hotel_yard.py가 같은 값으로 걷는 바닥을 굽는다.
## 호텔 뒷면과 아래층, 나무 뒤 옆채의 깊이는 사진에 없어 추정으로 이었다. 이름은 지어낸 것이다.
const HOTEL_CORNER := Vector2(79.0,251.36)
const HOTEL_WAY := Vector2(.6857,.7279)
const LONG := 12.6
const TOWER := 5.43
const RED := "843a35"
const PLATE := "d9d8d1"
const HOTEL_SLAT := "2c2523"
const HOTEL_NAME := "HOTEL AMAYADORI"
var plan: Dictionary
var yard_poly := PackedVector2Array()
var crack_wave: FastNoiseLite
var yard_fill := {}

func build_hotel(village: Node3D,height: Callable) -> void:
	plan = JSON.parse_string(FileAccess.get_file_as_string("res://world/districts/west/HotelYard.json"))
	for spot: Array in [[78.42,257.92,102.1],[75.55,266.75,103.4],[76.35,265.95,103.3],[77.1,265.4,103.3],[81.3,263.1,102.8]]:
		feet.append(Vector3(spot[0],spot[2],-spot[1]))
	if DisplayServer.get_name()=="headless":
		return
	yard_poly = flat_poly(plan.yard)
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 118
	wall = Transform3D.IDENTITY
	bump = FastNoiseLite.new()
	bump.seed = 1180
	bump.frequency = 1.
	crack_wave = FastNoiseLite.new()
	crack_wave.seed = 77
	crack_wave.frequency = .32
	gear = HareStreetProps.new()
	gear.name = "HotelGear"
	add_child(gear)
	yard_floor()
	berm()
	parking_walls()
	stair_gutter()
	hill_foot()
	front()
	close("HotelFront_")
	entrance()
	close("HotelDoor_")
	side_wing()
	close("HotelWing_")
	south_side()
	far_sides()
	close("HotelBack_")
	wall = Transform3D.IDENTITY
	tin_shed()
	close("HotelShed_")
	wall = Transform3D.IDENTITY
	red_rails()
	yard_goods()
	green()
	finish_tubes(tubes,14)
	finish_sprigs("HotelLeaves")
	gear.finish()
	close("HotelYard_")

## 바닥 높이. 차 밑처럼 걷는 지도가 빈 자리는 둘레의 높이를 고르게 섞는다.
## 앞마당의 높이. 차 밑처럼 걷지 못하게 막아 보행 지도가 빈 자리는 둘레 높이에 맞춘 평면으로 메운다.
func yard_y(p: Vector2) -> float:
	var here: float = level_of.call(Vector2(p.x,-p.y))
	if is_finite(here):
		return here
	var key := (p*50.).round()
	if yard_fill.has(key):
		return yard_fill[key]
	# 무게를 둔 최소제곱 평면 y = a + b*동 + c*북
	var m := Basis(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO)
	var sum := Vector3.ZERO
	var count := 0
	for r: float in [.2,.45,.75,1.1,1.5,2.,2.6,3.3]:
		for k in 16:
			var d := Vector2.RIGHT.rotated((k+r)*TAU/16.)*r
			var y: float = level_of.call(Vector2(p.x+d.x,-p.y-d.y))
			if not is_finite(y) or y<101.9 or y>103.9:
				continue
			var row := Vector3(1.,d.x,d.y)
			var pull := 1./(.05+r*r)
			m.x += row*pull
			m.y += row*(d.x*pull)
			m.z += row*(d.y*pull)
			sum += row*(pull*(y-102.5))
			count += 1
	# 표본이 적거나 한 줄로 늘어서면 기울기를 누른다.
	m.y.y += .05
	m.z.z += .05
	var found := 102.5+((m.inverse()*sum).x if count>2 else 0.)
	yard_fill[key] = found
	return found

# --- 바닥 ----------------------------------------------------------------------

func sheet_level(p: Vector2) -> float:
	# 굽기가 쓴 높이점을 거리로 섞지 않고 보행 지도에서 그대로 읽어 발과 그림이 어긋나지 않는다.
	var g := .5
	var c := (p/g).floor()*g
	var t := (p-c)/g
	return lerpf(lerpf(yard_y(c),yard_y(c+Vector2(g,0)),t.x),lerpf(yard_y(c+Vector2(0,g)),yard_y(c+Vector2(g,g)),t.x),t.y)

## 사진의 앞마당은 새로 덧씌운 검은 아스팔트, 찻길과 주차장은 바랜 회색이고 이음매에서 1cm쯤 턱이 진다.
func fresh_tar(p: Vector2) -> float:
	var edge := (p-Vector2(80.9,263.2)).dot(Vector2(.90,-.44))+.75*sin(p.y*.55)+.28*wide_noise(at_world(p,0),1.3)
	return clampf(.5+(edge-.35)*.5,0.,1.)

func crack(p: Vector2) -> float:
	var warp := Vector2(crack_wave.get_noise_2d(p.x*3.,p.y*3.),crack_wave.get_noise_2d(p.x*3.+50.,p.y*3.))*.5
	return absf(crack_wave.get_noise_2d(p.x+warp.x,p.y+warp.y))

func yard_floor() -> void:
	var skin := yard_skin()
	ground_sheet(yard_poly,func(p: Vector2) -> float:
		var y := sheet_level(p)
		return y+.012*wide_noise(at_world(p,y),.55)+.006*wide_noise(at_world(p,y),2.4)+.012*smoothstep(.48,.54,fresh_tar(p)),
	func(v: Vector3) -> Color: return Color(fresh_tar(Vector2(v.x,-v.z)),0,0),
	"HotelGround",skin,.16)
	# 계단 끝에서 앞마당까지의 비탈
	var s: Dictionary = plan.slope
	var ramp := PackedVector2Array()
	for q: Array in [s.left[0],s.right[0],s.right[1],s.left[1]]:
		ramp.append(Vector2(q[0],q[1]))
	var a := (ramp[0]+ramp[1])*.5
	var way := (ramp[2]+ramp[3])*.5-a
	ground_sheet(ramp,func(p: Vector2) -> float:
		var y := lerpf(s.low,s.high,clampf((p-a).dot(way)/way.length_squared(),0.,1.))
		return y+.010*wide_noise(at_world(p,y),.8),
	func(_v: Vector3) -> Color: return Color(.55,0,0),"HotelSlope",skin,.16)

func yard_skin() -> ShaderMaterial:
	var code := Shader.new()
	code.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dents : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 pos;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 c) {
	vec2 i = floor(c);
	vec2 f = fract(c);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
float cloud(vec2 p) { return noise(p)*.5+noise(p*2.3+5.)*.3+noise(p*5.1+9.)*.2; }
// 가장 가까운 두 조각의 경계까지 거리. 갈라진 금으로 쓴다.
float vein(vec2 p) {
	p += .35*vec2(noise(p*2.1),noise(p*2.1+17.))+.10*vec2(noise(p*8.),noise(p*8.+5.));
	vec2 c = floor(p);
	float a = 9.;
	float b = 9.;
	for (int y=-1;y<=1;y++) for (int x=-1;x<=1;x++) {
		vec2 g = c+vec2(float(x),float(y));
		float d = length(p-g-vec2(hash(g+1.7),hash(g+9.2)));
		if (d<a) { b = a; a = d; } else if (d<b) b = d;
	}
	return b-a;
}
void vertex() { pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment() {
	vec2 p = pos.xz;
	float px = max(fwidth(p.x),fwidth(p.y));
	vec2 q = mat2(vec2(.454,.891),vec2(-.891,.454))*p;
	float pick = smoothstep(.36,.64,noise(p*1.1+40.));
	float grit = mix(dot(texture(pave,p/1.7).rgb,vec3(.333)),dot(texture(pave,q/2.1).rgb,vec3(.333)),pick)/max(dot(textureLod(pave,vec2(.5),9.).rgb,vec3(.333)),.04);
	float tar = smoothstep(.496-px*.4,.504+px*.4,COLOR.r+.022*(noise(p*9.)-.5)+.012*(noise(p*31.)-.5));
	float broad = cloud(p*.45);
	vec3 old = mix(vec3(.066,.067,.068),vec3(.132,.131,.126),smoothstep(.25,.75,broad));
	vec3 fresh = mix(vec3(.036,.037,.039),vec3(.072,.071,.070),smoothstep(.3,.75,cloud(p*.8+20.)));
	vec3 col = mix(old,fresh,tar);
	// 네모나게 때운 자리와 기름 자국
	vec2 cell = floor(p/3.1);
	vec2 in_cell = p-(cell+.5)*3.1-(vec2(hash(cell),hash(cell+3.))-.5)*1.2;
	vec2 half_size = vec2(.35+.6*hash(cell+5.),.25+.45*hash(cell+8.));
	vec2 far = abs(in_cell+.05*vec2(noise(p*6.),noise(p*6.+3.)))-half_size;
	float box = (1.-smoothstep(0.,.012+px,max(far.x,far.y)))*step(.62,hash(cell+12.));
	col = mix(col,vec3(.045,.045,.047),box*.75*(1.-tar*.6));
	col *= 1.-.45*smoothstep(.62,.80,cloud(p*1.1+60.));
	float wide = vein(p*.52);
	float open = (1.-smoothstep(.006,.020+px*.7,wide))*smoothstep(.35,.55,noise(p*.33+7.))*(1.-.7*tar);
	float thin = (1.-smoothstep(.004,.014+px*1.2,vein(p*1.7+30.)))*smoothstep(.52,.70,noise(p*.5+90.))*(1.-tar);
	float moss = open*smoothstep(.55,.7,noise(p*1.9+11.));
	col *= mix(1.,grit,1.15);
	col *= 1.-.72*max(open,thin*.7);
	col = mix(col,vec3(.085,.105,.035),moss*.55);
	ALBEDO = col;
	ROUGHNESS = mix(.93,.86,tar);
	SPECULAR = .32;
	vec2 bumps = (mix(texture(dents,p/1.7).rg,texture(dents,q/2.1).rg,pick)*2.-1.)*1.25;
	bumps.y += (open+thin*.5)*.4;
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(bumps.x,0.,-bumps.y,0.)).xyz);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = code
	var ready := HareScans.ready(["coarse_asphalt"])
	mat.set_shader_parameter("pave",HareScans.picture("coarse_asphalt","Color") if ready else HarePictures.gen("p_conc_pebbled","Color"))
	mat.set_shader_parameter("dents",HareScans.picture("coarse_asphalt","NormalGL") if ready else HarePictures.gen("p_conc_pebbled","NormalGL"))
	return mat

## 계단 오른쪽 끝선을 따라간 바닥 높이
func stair_y(p: Vector2) -> float:
	var s: Array = plan.steps.right
	var e: Array = plan.slope.right
	var a := Vector2(s[0][0],s[0][1])
	var b := Vector2(s[1][0],s[1][1])
	var c := Vector2(e[1][0],e[1][1])
	var t := (p-a).dot(b-a)/(b-a).length_squared()
	if t<=1.:
		return lerpf(plan.steps.low,plan.steps.high,maxf(t,-.12))
	return lerpf(plan.slope.low,plan.slope.high,clampf((p-b).dot(c-b)/(c-b).length_squared(),0.,1.))

## 호텔 벽과 계단 사이에 비스듬히 바른 시멘트. 벽 쪽이 높다.
func berm() -> void:
	var shape := PackedVector2Array([Vector2(76.30,251.60),Vector2(80.28,253.55),Vector2(82.40,255.64),Vector2(82.80,255.30),Vector2(77.55,249.85),Vector2(75.8,250.5)])
	var out := Vector2(-HOTEL_WAY.y,HOTEL_WAY.x)
	ground_sheet(shape,func(p: Vector2) -> float:
		var off := maxf(0.,(p-HOTEL_CORNER).dot(out))
		var rise := .42*clampf(1.-off/1.5,0.,1.)
		var y := stair_y(p)+.09+rise
		return y+.012*wide_noise(at_world(p,y),1.6),
	func(v: Vector3) -> Color:
		var tone := .50*(1.+.30*wide_noise(v,.9)+.12*wide_noise(v,5.))
		return Color(tone*1.01,tone,tone*.95).lerp(Color(.17,.16,.12),.7*smoothstep(.1,.5,wide_noise(v+Vector3.ONE*21.,1.3))),
	"HotelBerm",grit_skin(1.1,.6,.1,.9,"worn_cement",.6))
	# 계단 쪽으로 드러난 턱의 앞면과, 아래쪽 끝을 받치는 벽
	var line := [Vector2(75.8,250.5),Vector2(76.32,251.62),Vector2(80.28,253.57),Vector2(82.40,255.64)]
	for i in 3:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i+1]
		var n := ceili(a.distance_to(b)/.7)
		for k in n:
			var p := a.lerp(b,float(k)/n)
			var q := a.lerp(b,float(k+1)/n)
			span(at_world(p,stair_y(p)-.07),at_world(q,stair_y(q)-.07),.09,.38,"s#8f8b7f")
	block_of([Vector2(75.85,250.5),Vector2(76.6,251.5),Vector2(79.0,252.0),Vector2(79.2,251.5),Vector2(77.55,249.88)],94.5,100.46,"s#8d897c")

## 주차장을 받치는 벽. 바다 쪽은 흰 칠을 한 벽, 계단 쪽은 바위 위에 바른 거친 시멘트다.
func parking_walls() -> void:
	var skin := grit_skin(1.4,1.1,.55,1.1,"worn_cement",.8)
	var from := Vector2(72.78,255.10)
	var to := Vector2(78.72,258.76)
	var out := Vector2(.52,-.854)
	crag("HotelBank",90,18,func(u: float,v: float) -> Vector3:
		var p := from.lerp(to,u)
		var low := lerpf(100.25,102.05,u)
		var top := yard_y(p.lerp(Vector2(74.,259.),.12))+.05
		var over := maxf(0.,v-.86)/.14
		var lean := .16*(1.-v)+.05*sin(u*31.)*(1.-v)
		return at_world(p+out*(lean+.05-.22*over),lerpf(low-.25,top,minf(v/.86,1.))+.01*over),
	func(_u: float,v: float) -> Vector3: return Vector3(out.x,0,-out.y)*(1.-smoothstep(.80,.88,v))+Vector3.UP*.3*smoothstep(.80,.88,v),1181,Color(.60,.59,.55),.09,true,skin)
	# 바다 쪽 흰 벽
	var a := Vector2(66.35,256.33)
	var b := Vector2(72.80,255.14)
	var way := (b-a).normalized()
	frame(at_world(a,0),Vector3(way.x,0,-way.y))
	var w := a.distance_to(b)
	pierced(-.1,w+.12,97.2,102.42,[Rect2(w-1.35,100.3,.72,1.55)],stucco("d6d5cc",0.,.75,5.2,.8),"HotelParkWall")
	b_door(w-1.35,100.3,.72,1.55,"b7b6ad")
	b(w*.5,102.50,.03,w+.3,.20,.42,"s#7b776c")
	wall = Transform3D.IDENTITY
	# 난간이 서는 낮은 턱. 주차장 둘레를 따라간다.
	var ring := [Vector2(66.5,256.3),Vector2(65.9,262.3),Vector2(69.3,264.3)]
	for i in 2:
		var n := ceili((ring[i] as Vector2).distance_to(ring[i+1])/.8)
		for k in n:
			var p: Vector2 = (ring[i] as Vector2).lerp(ring[i+1],float(k)/n)
			var q: Vector2 = (ring[i] as Vector2).lerp(ring[i+1],float(k+1)/n)
			span(at_world(p,yard_y(p)-.17),at_world(q,yard_y(q)-.17),.20,.52,"s#8b877a")

func b_door(x: float,y: float,w: float,h: float,tint: String) -> void:
	b(x+w*.5,y+h*.5,-.09,w,h,.03,tint)
	for k in 2:
		b(x+w*.5,y+h*(.27+.46*k),-.07,w-.16,h*.36,.012,tint)
	b(x+w-.10,y+h*.48,-.05,.03,.10,.05,"m#6e6a62")

## 언덕 밑의 낮은 돌담. 위로 흙과 떨기가 이어진다.
func hill_foot() -> void:
	var line := [Vector2(75.42,268.3),Vector2(75.42,267.5),Vector2(75.85,266.35),Vector2(77.32,264.97),Vector2(80.0,263.82),Vector2(82.6,263.62),Vector2(84.5,263.68)]
	var top := [104.75,104.72,104.45,104.28,104.45,105.2,105.6]
	var low := line.map(func(p: Vector2) -> float: return yard_y(p)-.25)
	stone_run(line,low,top,"HotelHillStones",1182,.36)
	# 돌담 위에서 언덕까지 잇는 흙
	var shape := PackedVector2Array([Vector2(75.40,268.4),Vector2(75.40,267.5),Vector2(75.83,266.35),Vector2(77.3,264.95),Vector2(80.,263.80),Vector2(82.6,263.60),Vector2(84.7,263.66),Vector2(85.6,264.6),Vector2(82.6,265.1),Vector2(80.2,265.2),Vector2(78.2,266.),Vector2(76.9,267.3),Vector2(76.6,268.4)])
	ground_sheet(shape,func(p: Vector2) -> float:
		var far := INF
		var y := 0.
		for i in line.size()-1:
			var q := Geometry2D.get_closest_point_to_segment(p,line[i],line[i+1])
			if q.distance_to(p)<far:
				far = q.distance_to(p)
				y = lerpf(top[i],top[i+1],(line[i] as Vector2).distance_to(q)/(line[i] as Vector2).distance_to(line[i+1]))
		return y-.10+.62*far+.05*wide_noise(at_world(p,0),1.4),
	func(v: Vector3) -> Color: return Color(.24,.20,.13).lerp(Color(.20,.25,.11),smoothstep(-.2,.3,wide_noise(v,1.2))),"HotelHillSoil",grit_skin(.9,1.2,0.,1.,"mud_rocks",.6))

## 돌계단 왼쪽 턱 밖의 물길과 흙. 옛 단의 끝이 드러나던 자리를 메우고 큰 돌을 군데군데 놓는다.
func stair_gutter() -> void:
	var line := [Vector2(68.5,244.45),Vector2(68.5,246.85),Vector2(69.0,248.3),Vector2(70.4,250.75),Vector2(72.0,253.45),Vector2(73.18,254.8)]
	var tall := [94.80,95.95,96.75,98.10,99.68,100.43]
	var shape := PackedVector2Array()
	var outer := PackedVector2Array()
	for i in line.size():
		var way: Vector2 = ((line[mini(i+1,5)] as Vector2)-line[maxi(i-1,0)]).normalized()
		var side := Vector2(-way.y,way.x)
		shape.append(line[i]+side*.12)
		outer.append(line[i]+side*lerpf(1.5,.55,i/5.))
	outer.reverse()
	shape.append_array(outer)
	var near := func(p: Vector2) -> Vector2:
		var best := Vector2(INF,0)
		for i in 5:
			var q := Geometry2D.get_closest_point_to_segment(p,line[i],line[i+1])
			if q.distance_to(p)<best.x:
				best = Vector2(q.distance_to(p),lerpf(tall[i],tall[i+1],(line[i] as Vector2).distance_to(q)/(line[i] as Vector2).distance_to(line[i+1])))
		return best
	ground_sheet(shape,func(p: Vector2) -> float:
		var q: Vector2 = near.call(p)
		return q.y-.24+.62*smoothstep(.42,1.3,q.x)+.05*wide_noise(at_world(p,0),1.8),
	func(v: Vector3) -> Color:
		var q: Vector2 = near.call(Vector2(v.x,-v.z))
		var wet := 1.-smoothstep(.40,.60,q.x)
		return Color(.23,.19,.13).lerp(Color(.19,.24,.10),smoothstep(-.1,.4,wide_noise(v,1.1))).lerp(Color(.28,.28,.25),wet),
	"HotelGutter",grit_skin(.9,1.1,0.,1.,"mud_rocks",.6))
	for k in 15:
		var t := (k+.5)/15.*4.99
		var i := int(t)
		var way: Vector2 = ((line[i+1] as Vector2)-line[i]).normalized()
		var p: Vector2 = (line[i] as Vector2).lerp(line[i+1],t-i)+Vector2(-way.y,way.x)*(.60+.12*sin(k*2.1))
		var y: float = lerpf(tall[i],tall[i+1],t-i)
		bulk_rock(at_world(p,y-.05),Vector3(.26+.10*sin(k*3.7),.17+.05*cos(k*1.7),.22),1190+k,Color(.52,.51,.47),18)
		if k%2:
			leaf_mass(at_world(p+Vector2(-way.y,way.x)*.35,y+.22),Vector3(.38,.24,.38),190,["47682f","5d7f3b","385627","6f8f45"],.35,.6)

# --- 호텔 ----------------------------------------------------------------------

func face_front() -> void:
	var from := HOTEL_CORNER+HOTEL_WAY*LONG
	frame(at_world(from,0),Vector3(-HOTEL_WAY.x,0,HOTEL_WAY.y))

## 창 자리를 비운 벽면. 창마다 안으로 들어간 옆면을 댄다. UV는 벽 밑에서 잰 m다.
func pierced(x0: float,x1: float,y0: float,y1: float,holes: Array,mat: Material,title: String,deep := .13) -> void:
	var xs := [x0,x1]
	var ys := [y0,y1]
	for h: Rect2 in holes:
		xs.append_array([h.position.x,h.end.x])
		ys.append_array([h.position.y,h.end.y])
	xs.sort()
	ys.sort()
	var cells := []
	var quad_of := func(p: Array) -> void:
		cells.append([p,p.map(func(v: Vector3) -> Vector2: return Vector2(v.x+v.z,v.y-y0))])
	for i in xs.size()-1:
		for j in ys.size()-1:
			var a: float = xs[i]
			var c: float = xs[i+1]
			var d: float = ys[j]
			var e: float = ys[j+1]
			if c-a<.001 or e-d<.001:
				continue
			var mid := Vector2((a+c)*.5,(d+e)*.5)
			if holes.any(func(h: Rect2) -> bool: return h.has_point(mid)):
				continue
			quad_of.call([Vector3(a,d,0),Vector3(a,e,0),Vector3(c,e,0),Vector3(c,d,0)])
	for h: Rect2 in holes:
		var p := h.position
		var q := h.end
		quad_of.call([Vector3(p.x,p.y,-deep),Vector3(p.x,q.y,-deep),Vector3(p.x,q.y,0),Vector3(p.x,p.y,0)])
		quad_of.call([Vector3(q.x,p.y,0),Vector3(q.x,q.y,0),Vector3(q.x,q.y,-deep),Vector3(q.x,p.y,-deep)])
		quad_of.call([Vector3(p.x,q.y,0),Vector3(p.x,q.y,-deep),Vector3(q.x,q.y,-deep),Vector3(q.x,q.y,0)])
		quad_of.call([Vector3(p.x,p.y,-deep),Vector3(p.x,p.y,0),Vector3(q.x,p.y,0),Vector3(q.x,p.y,-deep)])
	sheet(cells,mat,title)

## 창틀 속의 유리. curtain은 안쪽에 비치는 커튼 빛깔이다.
func hotel_pane(h: Rect2,leaves: int,frame_hue: String,glass: String,deep := .13,curtain := "") -> void:
	var x := h.get_center().x
	var y := h.get_center().y
	b(x,y,-deep-.10,h.size.x,h.size.y,.02,curtain if curtain else "2a2d2c")
	flat_pane(h.position.x,h.position.y,h.end.x,h.end.y,-deep+.015,glass,.10)
	for s: float in [-1.,1.]:
		b(x+s*(h.size.x*.5-.025),y,-deep+.03,.05,h.size.y,.06,frame_hue)
		b(x,y+s*(h.size.y*.5-.025),-deep+.03,h.size.x,.05,.06,frame_hue)
	for k in range(1,leaves):
		b(h.position.x+h.size.x*k/leaves,y,-deep+.035,.045,h.size.y,.05,frame_hue)
	# 창턱과 그 밑으로 흐른 물때
	b(x,h.position.y-.025,.02,h.size.x+.10,.05,.09,"s#b9b7ae")

## 오목한 모양도 되는 덩어리. 도는 방향은 여기서 맞춘다.
func block_of(points: Array,low: float,high: float,tint: String) -> void:
	var ring := PackedVector2Array(points)
	var area := 0.
	for i in ring.size():
		area += ring[i].cross(ring[(i+1)%ring.size()])
	if area>0.:
		ring.reverse()
	for piece_of: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(ring):
		var turn := 0.
		for i in piece_of.size():
			turn += piece_of[i].cross(piece_of[(i+1)%piece_of.size()])
		if turn>0.:
			piece_of.reverse()
		prism(Array(piece_of),low,high,tint)

func joints(xs: Array,ys: Array,x0: float,x1: float,y0: float,y1: float,holes: Array) -> void:
	for x: float in xs:
		var y := y0
		for h: Rect2 in holes:
			if x>h.position.x and x<h.end.x:
				b(x,(y+h.position.y)*.5,.0015,.012,h.position.y-y,.004,"8d8c84")
				y = h.end.y
		b(x,(y+y1)*.5,.0015,.012,y1-y,.004,"8d8c84")
	for y: float in ys:
		b((x0+x1)*.5,y,.0015,x1-x0,.012,.004,"8d8c84")

## 가로 살을 촘촘히 댄 검은 가림벽. 살은 조금씩 기울고 군데군데 빛이 바랬다.
func slats(x0: float,x1: float,y0: float,y1: float,z: float) -> void:
	b((x0+x1)*.5,(y0+y1)*.5,z-.13,x1-x0,y1-y0,.03,"1a1716")
	var n := roundi((y1-y0)/.118)
	var tilt := wall.basis*Basis(Vector3.RIGHT,-.42)
	for i in n:
		var y := y0+(i+.5)*(y1-y0)/n
		var parts := maxi(1,roundi((x1-x0)/2.4))
		for k in parts:
			var w := (x1-x0)/parts
			piece(wall*Vector3(x0+(k+.5)*w,y+.004*sin(i*3.1+k*7.),z),Vector3(w-.006,.020,.095),"m#"+[HOTEL_SLAT,"332a27","2a2422","3a302b"][(i*5+k*3)%4],tilt)
	for k in 1+roundi((x1-x0)/1.2):
		b(x0+(x1-x0)*k/roundi((x1-x0)/1.2),(y0+y1)*.5,z-.07,.045,y1-y0,.045,"m#211c1b")
	b((x0+x1)*.5,y1+.03,z-.03,x1-x0+.04,.06,.18,"m#3b322d")

func front() -> void:
	face_front()
	var x0 := LONG-TOWER
	var holes := [Rect2(LONG-4.62,104.05,.74,1.80),Rect2(LONG-3.28,104.05,.74,1.80),Rect2(LONG-1.86,104.05,.74,1.80),
		Rect2(LONG-5.02,108.35,1.44,1.85),Rect2(LONG-2.75,108.35,1.58,1.85)]
	var white := stucco(PLATE,0.,.62,10.5,.9)
	pierced(x0,LONG,100.6,111.25,holes,white,"HotelTower")
	joints([LONG-4.25,LONG-2.9,LONG-1.49],[103.75,106.15,107.35,110.42],x0,LONG,100.6,111.25,holes)
	for i in 3:
		hotel_pane(holes[i],1,"4b4744","26302f",.13,"1b2424")
	hotel_pane(holes[3],2,"5c5a56","4d6f6e",.13,"5f8582")
	hotel_pane(holes[4],2,"5c5a56","4d6f6e",.13,"5f8582")
	b(LONG-TOWER*.5,111.29,-.12,TOWER+.16,.10,.42,"s#a9a79d")
	# 벽 밑의 검은 물막이 띠
	b(LONG-TOWER*.5,101.3,.012,TOWER,1.7,.02,"s#77746a")
	for x: float in [LONG-3.6,LONG-1.2]:
		b(x,110.72,.10,.11,.11,.20,"4b4a48")
	# 이마의 흰 간판 띠. 탑 쪽 끝은 둥글게 말린다.
	b(x0*.5-.02,106.52,.36,x0+.04,.95,.74,"s#d3d1c4")
	b(x0*.5-.02,107.02,.38,x0+.10,.07,.82,"s#a7a496")
	b(x0*.5-.02,106.03,.38,x0+.10,.06,.80,"s#b7b4a7")
	tube(tubes,wall*Vector3(x0-.30,106.52,.60),.36,.96,"c9c7ba")
	letters(HOTEL_NAME,wall*Transform3D(Basis.IDENTITY,Vector3(x0*.5-.38,106.52,.745)),.385,"5a4632")
	slats(-.05,x0,107.06,110.25,.10)

func letters(words: String,pose: Transform3D,tall: float,tint: String,face := HareFonts.MINCHO,thick := .035) -> void:
	var text := TextMesh.new()
	text.font = HareFonts.of(face)
	text.font_size = 64
	text.pixel_size = tall/46.
	text.depth = thick
	text.text = words
	text.curve_step = 1.
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = .55
	var node := MeshInstance3D.new()
	node.name = "HotelLetters"
	node.mesh = text
	node.material_override = mat
	node.transform = pose
	node.visibility_range_end = 60.
	add_child(node)

func entrance() -> void:
	face_front()
	var x0 := LONG-TOWER
	const LOW := 102.5
	# 안으로 1 m 들어간 현관. 뒤 벽, 양옆, 천장
	b(x0*.5,106.02,-.5,x0,.06,1.05,"s#c4c1b4")
	pierced(0,x0,LOW-.3,106.05,[Rect2(1.75,LOW,3.25,2.55)],stucco("cfcabb",0.,.5,3.6),"HotelPorch",.02)
	get_node("HotelPorch").position = wall.basis.z*-1.
	var back := wall
	wall = wall*Transform3D(Basis.IDENTITY,Vector3(0,0,-1.))
	# 유리문 넉 장. 안은 어둡고 바닥에 붉은 깔개, 등 둘이 비친다.
	b(3.38,LOW+1.3,-1.6,3.25,2.6,.04,"2b2421")
	b(3.38,LOW+.01,-.8,3.25,.03,1.6,"6b2d2a")
	for x: float in [2.4,4.3]:
		b(x,LOW+2.2,-1.1,.24,.20,.24,"e8c98c")
	b(2.35,LOW+.55,-1.45,1.1,1.1,.35,"5d4634")
	flat_pane(1.78,LOW,4.97,LOW+2.52,-.03,"4a5552",.05)
	for k in 5:
		b(1.78+k*.80,LOW+1.27,-.01,.055,2.54,.07,"m#3b3734")
	for y: float in [LOW+.06,LOW+2.08,LOW+2.52]:
		b(3.375,y,-.01,3.25,.075,.07,"m#3b3734")
	for x: float in [3.25,3.52]:
		b(x,LOW+1.05,.05,.03,.34,.03,"m#b9b4a8")
	wall = back
	# 탑 쪽은 세로로 길게 쪼갠 푸른 돌을 붙인 벽이다.
	var i := 0
	var x := 5.02
	while x<x0-.02:
		var w := minf(.045+.05*absf(sin(i*2.7)),x0-x)
		var y := LOW-.25
		var j := 0
		while y<106.0:
			var h := minf(.42+.5*absf(sin(i*1.9+j*3.3)),106.-y)
			b(x+w*.5,y+h*.5,-.12+.022*sin(i*5.1+j*2.3),w-.004,h-.004,.14,"s#"+["69757a","7d888a","59656b","8c9391","4f5a5f","747b77"][(i*7+j*5)%6])
			y += h
			j += 1
		x += w
		i += 1
	b((5.02+x0)*.5,104.2,-.55,x0-5.02,3.7,.80,"s#4b5256")
	b(.86,104.2,-.55,1.70,3.7,.86,"s#8d8778")
	# 벽돌 화단과 화분
	for r in 5:
		for k in 9:
			b(5.12+k*.225+(.11 if r%2 else 0.),LOW-.14+r*.082,.44,.213,.074,.10,"s#"+["9b6a55","a77762","8d5e4b","b08470"][(r*3+k*5)%4])
	b(6.1,LOW+.05,.20,2.2,.34,.40,"3a2f25")
	for k in 8:
		var p := wall*Vector3(5.2+k*.26,LOW+.42,.22+.06*sin(k*4.))
		leaf_mass(p,Vector3(.17,.22,.17),46,["48692f","5f8240","3a5727"],.2,.34)
		if k%2==0:
			for q in 5:
				sprig(p+Vector3(.12*sin(q*2.),.15+.05*cos(q*3.),.12*cos(q*2.)),Vector3.UP,q,.10,["d9546a","e9c8d0"][k/2%2])
	# 어귀의 낮은 단과 깔개
	b(3.35,LOW-.055,-.42,3.6,.13,1.0,"s#9a958a")
	b(3.35,LOW+.016,-.40,1.9,.018,.72,"3d4a3c")

## 나무 뒤로 꺾여 나온 옆채. 붉은 차양 밑에 분홍 무늬 타일을 붙였다.
func side_wing() -> void:
	var from := HOTEL_CORNER+HOTEL_WAY*LONG
	var out := Vector2(-HOTEL_WAY.y,HOTEL_WAY.x)
	frame(at_world(from+out*4.6,0),Vector3(-out.x,0,out.y))
	pierced(0,4.6,102.2,107.0,[Rect2(1.5,102.9,2.3,1.35)],stucco(PLATE,0.,.7,4.8,.6),"HotelWingWall")
	hotel_pane(Rect2(1.5,102.9,2.3,1.35),3,"5a544c","4a5a57",.13,"6b5a4a")
	for r in 4:
		for k in 21:
			b(.12+k*.215,102.32+r*.155,.012,.208,.148,.022,"2#"+["c8979a","bf8a90","d3a9a8","b77f86","cfa09c"][(r*7+k*3)%5])
	# 물결진 붉은 차양
	var top := 105.15
	var cells := []
	for k in 30:
		var a := .55+k*.125
		var e := .02 if k%2 else -.02
		var f := -e
		var hue := Color("a8372f").lerp(Color("7d3a34"),.5+.5*sin(k*1.3))
		cells.append([[Vector3(a,top-.62+e,.92),Vector3(a,top+e*.3,.04),Vector3(a+.125,top+f*.3,.04),Vector3(a+.125,top-.62+f,.92)],[Vector2.ZERO,Vector2(0,1),Vector2.ONE,Vector2(1,0)],[hue*.8,hue,hue,hue*.8]])
		cells.append([[Vector3(a,top-.86+.03*(k%2),.93),Vector3(a,top-.62+e,.92),Vector3(a+.125,top-.62+f,.92),Vector3(a+.125,top-.86+.03*((k+1)%2),.93)],[Vector2.ZERO,Vector2(0,1),Vector2.ONE,Vector2(1,0)],[hue*.7,hue*.8,hue*.8,hue*.7]])
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.vertex_color_is_srgb = true
	cloth.roughness = .85
	sheet(cells,cloth,"HotelAwning")
	for x: float in [.6,2.4,4.2]:
		bar(Vector3(x,top-.62,.90),Vector3(x,top-.55,.03),.022,"m#8e8a80")
	slats(-.2,4.62,107.06,110.05,.08)
	# 옆채의 앞 끝면과 지붕
	var inner := from+out*4.6
	block_of([inner,from,from+HOTEL_WAY*6.,inner+HOTEL_WAY*6.],102.0,108.2,"2#"+PLATE)

func south_side() -> void:
	# 바다 쪽(계단 쪽) 옆벽. 앞 6.4 m가 높은 탑이다.
	frame(at_world(HOTEL_CORNER,0),Vector3(HOTEL_WAY.y,0,HOTEL_WAY.x))
	var holes := [Rect2(2.5,108.45,1.75,1.35),Rect2(2.55,104.75,2.0,1.55),Rect2(8.2,104.6,1.9,1.6)]
	var skin := stucco(PLATE,0.,.7,16.,.9)
	pierced(0,6.4,95.,111.25,[holes[0],holes[1]],skin,"HotelTowerSide")
	pierced(6.4,13.22,95.,108.5,[holes[2]],skin,"HotelSouth")
	joints([1.4,5.2],[103.75,107.35,110.42],0.,6.4,97.,111.25,[holes[0],holes[1]])
	hotel_pane(holes[0],2,"5c5a56","4d6f6e",.13,"5f8582")
	hotel_pane(holes[1],3,"5c5a56","56706e",.13,"8f9a96")
	hotel_pane(holes[2],2,"5c5a56","56706e",.13,"8f9a96")
	b(3.2,111.29,-.12,6.56,.10,.42,"s#a9a79d")
	b(9.8,108.55,-.12,6.9,.12,.42,"s#a9a79d")
	# 녹물이 흐른 지붕 물통
	b(8.9,109.35,-1.5,1.9,1.5,1.7,"s#c9c1ad")
	for k in 7:
		b(8.05+k*.28,109.3+.1*sin(k*2.),-.64,.05+.03*(k%3),1.1+.3*sin(k*3.),.012,"9c6b43")
	for x: float in [.35,6.1]:
		bar(Vector3(x,111.2,.06),Vector3(x,97.,.06),.075,"b9b7ae")
	# 탑의 속과 뒤쪽 두 벽
	var back := HOTEL_WAY
	var side := Vector2(HOTEL_WAY.y,-HOTEL_WAY.x)
	var c := HOTEL_CORNER+back*.02+side*.02
	block_of([c+side*.12+back*.16,c+side*6.36+back*.16,c+side*6.36+back*(TOWER-.05),c+side*.16+back*(TOWER-.05)],94.,111.2,"2#cfcec6")
	roof_deck([c,c+back*(TOWER-.1),c+back*(TOWER-.1)+side*6.36,c+side*6.36],111.24,"HotelTowerRoof")
	roof_deck([c+side*.2+back*TOWER,(HOTEL_CORNER+HOTEL_WAY*LONG)+side*.2,Vector2(plan.hotel[1][0],plan.hotel[1][1]),Vector2(plan.hotel[2][0],plan.hotel[2][1]),Vector2(plan.hotel[3][0],plan.hotel[3][1]),Vector2(plan.hotel[5][0],plan.hotel[5][1]),c+side*6.36,c+side*6.36+back*TOWER],108.47,"HotelRoof")
	# 지붕 위의 검은 살 가림. 탑 지붕을 한 바퀴 두른다.
	for turn in 4:
		var length := TOWER-1.3 if turn%2==0 else 5.2
		var origin: Vector2 = [HOTEL_CORNER+HOTEL_WAY*(TOWER-.65)+side*.6,HOTEL_CORNER+HOTEL_WAY*.65+side*.6,HOTEL_CORNER+HOTEL_WAY*.65+side*5.8,HOTEL_CORNER+HOTEL_WAY*(TOWER-.65)+side*5.8][turn]
		var dir: Vector2 = [-HOTEL_WAY,side,HOTEL_WAY,-side][turn]
		frame(at_world(origin,0),Vector3(dir.x,0,-dir.y))
		slats(0,length,111.55,113.2,.0)
	# 큰 몸통. 현관 자리는 1 m 물러나 있다.
	var plot: Array = plan.hotel
	var from := HOTEL_CORNER+HOTEL_WAY*LONG
	block_of([HOTEL_CORNER+HOTEL_WAY*.2+side*6.3,Vector2(plot[5][0],plot[5][1])-side*.13+HOTEL_WAY*.1,Vector2(plot[4][0],plot[4][1]),Vector2(plot[3][0],plot[3][1]),Vector2(plot[2][0],plot[2][1]),Vector2(plot[1][0],plot[1][1]),from+HOTEL_WAY*.2+side*.12,from+side*2.8,HOTEL_CORNER+HOTEL_WAY*(TOWER-.1)+side*2.8,HOTEL_CORNER+HOTEL_WAY*(TOWER-.1)+side*6.3],84.,108.45,"2#cbcac2")
	block_of([from+side*.1,from+side*2.9,HOTEL_CORNER+HOTEL_WAY*TOWER+side*2.9,HOTEL_CORNER+HOTEL_WAY*TOWER+side*.1],106.1,108.4,"2#8b887e")

## 지붕에 바른 방수 시멘트. 흰 벽보다 어둡고 얼룩이 진다.
func roof_deck(points: Array,y: float,title: String) -> void:
	ground_sheet(PackedVector2Array(points),func(p: Vector2) -> float: return y+.01*wide_noise(at_world(p,y),.5),
	func(v: Vector3) -> Color:
		var tone := .52*(1.+.3*wide_noise(v,.35)+.12*wide_noise(v,2.))
		return Color(tone,tone*.99,tone*.95),title,grit_skin(1.3,.5,0.,1.,"worn_cement",.6),.8)

## 앞마당에서는 보이지 않는 뒷면. 먼 길에서 올려다보는 창 줄만 놓는다.
func far_sides() -> void:
	var plot: Array = plan.hotel
	for run: Array in [[3,2,9],[2,1,6],[1,-1,5]]:
		var a := Vector2(plot[run[0]][0],plot[run[0]][1])
		var c: Vector2 = HOTEL_CORNER+HOTEL_WAY*(LONG+.3) if run[1]<0 else Vector2(plot[run[1]][0],plot[run[1]][1])
		var way := (c-a).normalized()
		frame(at_world(a,0),Vector3(way.x,0,-way.y))
		var long := a.distance_to(c)
		for f in 5:
			var y := 105.9-f*2.95
			for k: int in run[2]:
				var x: float = long*(k+.5)/run[2]
				b(x,y,.02,1.72,1.42,.03,"5a5955")
				b(x,y,.035,1.60,1.30,.02,"3c4a49")
				b(x,y,.05,.05,1.30,.02,"5a5955")
				b(x,y-.76,.06,1.9,.06,.14,"s#b4b2a8")
			b(long*.5,y-1.35,.015,long,.05,.03,"s#a7a59b")
		b(long*.5,108.52,-.05,long+.2,.14,.4,"s#a5a399")

## 계단 옆의 녹슨 함석 창고
func tin_shed() -> void:
	var way := Vector3(-HOTEL_WAY.x,0,HOTEL_WAY.y)
	frame(at_world(HOTEL_CORNER-HOTEL_WAY*.12+Vector2(-HOTEL_WAY.y,HOTEL_WAY.x)*.42,0),way)
	const W := 1.62
	const LOW := 100.55
	var hues := ["9b9484","8a8172","a39b8a","7e6a57","94836f"]
	b(W*.5,LOW+.86,-.48,W,1.72,.94,"m#857d6e")
	for k in 18:
		var x := (k+.5)*W/18.
		b(x,LOW+.86,.0,.055,1.68,.02,"m#"+hues[(k*3)%5])
		b(x,LOW+.13+.10*absf(sin(k*2.3)),.012,.08,.26+.2*absf(sin(k*2.3)),.012,"7a4a30")
	for x: float in [.02,W*.5,W-.02]:
		b(x,LOW+.86,.016,.035,1.72,.03,"m#6d5d4d")
	b(W*.5-.10,LOW+.9,.04,.03,.16,.03,"m#4a463f")
	b(W*.28,LOW+1.25,.018,.26,.20,.006,"dcd9cc")
	for k in 5:
		b(W+.012,LOW+.86,-.10-k*.19,.02,1.68,.09,"m#"+hues[(k*2+1)%5])
	piece(wall*Vector3(W*.5,LOW+1.79,-.45),Vector3(W+.22,.05,1.22),"m#6f6353",wall.basis*Basis(Vector3.RIGHT,.07))
	piece(wall*Vector3(W*.5,LOW-.12,-.45),Vector3(W+.2,.30,1.15),"s#8a867a",wall.basis)

# --- 물건 ----------------------------------------------------------------------

## 붉은 칠이 벗겨진 네모 살 난간
func red_rail(line: Array,base: float = 0.) -> void:
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var bays := maxi(1,roundi(a.distance_to(c)/1.8))
		for k in bays:
			var p := a.lerp(c,float(k)/bays)
			var q := a.lerp(c,float(k+1)/bays)
			var u := at_world(p,yard_y(p)+base)
			var v := at_world(q,yard_y(q)+base)
			var turn := Basis(Vector3.UP,atan2(u.direction_to(v).x,u.direction_to(v).z))
			for e: Vector3 in ([u,v] if k==bays-1 else [u]):
				piece(e+Vector3.UP*.50,Vector3(.06,1.12,.06),"m#"+RED,turn)
				piece(e+Vector3.UP*.045,Vector3(.064,.11,.064),"5d3527",turn)
				piece(e+Vector3.UP*1.068,Vector3(.075,.02,.075),"m#6f322d",turn)
			span(u+Vector3.UP*.98,v+Vector3.UP*.98,.045,.045,"m#"+RED)
			span(u+Vector3.UP*.14,v+Vector3.UP*.14,.038,.038,"m#7a3a33")
			var n := roundi(p.distance_to(q)/.135)
			for j in range(1,n):
				var r := u.lerp(v,float(j)/n)
				piece(r+Vector3.UP*.56,Vector3(.017,.84,.017),"m#"+["8a3e38",RED,"914640","74443a"][(j*5+k)%4],turn)

func red_rails() -> void:
	red_rail([Vector2(78.62,258.80),Vector2(72.80,255.24),Vector2(66.58,256.38),Vector2(65.98,262.24),Vector2(69.2,264.12)],.05)

func parasol(at_foot: Vector3,r: float,hues: Array,open := true,lean := .0) -> void:
	var turn := Basis(Vector3.RIGHT,lean)
	var top := at_foot+turn*Vector3(0,2.15 if open else 1.95,0)
	gear.pipe([at_foot,top],.018,"d8d5cc",false)
	piece(at_foot+Vector3.UP*.06,Vector3(.36,.12,.36),"s#a7a398")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 8:
		for j in 6:
			for i in 4:
				for q: Vector2i in [Vector2i(0,0),Vector2i(1,1),Vector2i(1,0),Vector2i(0,0),Vector2i(0,1),Vector2i(1,1)]:
					var u := (j+q.y)/6.
					var s := (i+q.x)/4.
					var a := TAU*(k+s)/8.
					var sag := 1.-.045*sin(s*PI)*u
					var v: Vector3
					if open:
						v = Vector3(cos(a)*r*u*sag,-.42*pow(u,1.35)-.03*sin(s*PI)*u,sin(a)*r*u*sag)
					else:
						var fold := .045+.10*u*(1.-.35*u)+.035*absf(sin(s*PI))*u
						v = Vector3(cos(a)*fold,-1.25*u,sin(a)*fold)
					tool.set_color(Color(hues[k%hues.size()])*(.92+.08*sin(s*PI)))
					tool.add_vertex(top+turn*v)
	tool.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .8
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.backlight_enabled = true
	mat.backlight = Color(.08,.08,.08)
	var node := MeshInstance3D.new()
	node.name = "HotelParasol"
	node.mesh = tool.commit()
	node.material_override = mat
	add_child(node)

func on_yard(x: float,y: float) -> Vector3:
	return at_world(Vector2(x,y),yard_y(Vector2(x,y)))

## heading은 물건의 앞(+Z)이 향하는 방위(도)다.
func put_at(key: String,x: float,y: float,heading: float,tint := "ffffff") -> void:
	gear.put(key,Transform3D(Basis(Vector3.UP,PI-deg_to_rad(heading)),on_yard(x,y)),tint)

## 네 바퀴가 바닥에 닿도록 기운 차의 자세
func park_pose(x: float,y: float,heading: float) -> Transform3D:
	var h := deg_to_rad(heading)
	var front := Vector2(sin(h),cos(h))
	var side := Vector2(front.y,-front.x)
	var at := Vector2(x,y)
	var ahead := at_world(front*2.7,yard_y(at+front*1.35)-yard_y(at-front*1.35)).normalized()
	var over := at_world(side*1.5,yard_y(at+side*.75)-yard_y(at-side*.75)).normalized()
	var up := over.cross(ahead).normalized()
	var wheels := (yard_y(at+front*1.35)+yard_y(at-front*1.35)+yard_y(at+side*.75)+yard_y(at-side*.75))/4.
	return Transform3D(Basis(up.cross(ahead),up,ahead),at_world(at,wheels))

func garden_chair(at_foot: Vector3,heading: float,tint: String) -> void:
	var pose := Transform3D(Basis(Vector3.UP,PI-deg_to_rad(heading)),at_foot)
	for s: float in [-1.,1.]:
		# 앞다리에서 팔걸이를 지나 등받이까지 한 줄로 휜 관
		gear.pipe([Vector3(.27*s,0,.24),Vector3(.28*s,.62,.23),Vector3(.28*s,.66,.12),Vector3(.27*s,.64,-.20)].map(func(v: Vector3) -> Vector3: return pose*v),.013,"8b8e8f",false)
		gear.pipe([Vector3(.25*s,0,-.30),Vector3(.25*s,.42,-.20),Vector3(.23*s,.86,-.33)].map(func(v: Vector3) -> Vector3: return pose*v),.013,"8b8e8f",false)
	gear.pipe([Vector3(.23,.86,-.33),Vector3(.12,.93,-.35),Vector3(-.12,.93,-.35),Vector3(-.23,.86,-.33)].map(func(v: Vector3) -> Vector3: return pose*v),.013,"8b8e8f",false)
	for k in 9:
		var z := .22-k*.052
		piece(pose*Vector3(0,.42-.012*sin(k*.4),z),Vector3(.52,.008,.040),[tint,"dfe3df"][k%2],pose.basis)
	for k in 8:
		piece(pose*Vector3(-.21+k*.06,.67,-.268),Vector3(.040,.42,.008),[tint,"dfe3df"][k%2],pose.basis*Basis(Vector3.RIGHT,-.29))

func plastic_chair(at_foot: Vector3,heading: float,tint: String) -> void:
	var pose := Transform3D(Basis(Vector3.UP,PI-deg_to_rad(heading)),at_foot)
	for x: float in [-.2,.2]:
		for z: float in [-.2,.2]:
			bar_at(pose*Vector3(x*1.12,0,z*1.12),pose*Vector3(x,.42,z),.035,tint)
		bar_at(pose*Vector3(x*1.1,.42,-.2),pose*Vector3(x*1.05,.84,-.28),.035,tint)
		bar_at(pose*Vector3(x*1.2,.62,.18),pose*Vector3(x*1.1,.64,-.24),.035,tint)
		bar_at(pose*Vector3(x*1.1,.42,.18),pose*Vector3(x*1.2,.62,.18),.03,tint)
	piece(pose*Vector3(0,.43,0),Vector3(.44,.025,.44),tint,pose.basis)
	for k in 5:
		piece(pose*Vector3(-.16+k*.08,.65,-.245),Vector3(.045,.34,.014),tint,pose.basis*Basis(Vector3.RIGHT,-.18))
	piece(pose*Vector3(0,.83,-.28),Vector3(.44,.06,.02),tint,pose.basis*Basis(Vector3.RIGHT,-.18))

func bar_at(a: Vector3,c: Vector3,w: float,tint: String) -> void:
	span(a,c,w,w,tint)

func yard_goods() -> void:
	# 가로등 둘: 계단 어귀와 언덕 돌담 앞
	cast_lamp(on_yard(78.42,257.92)+Vector3.UP*.02)
	var plinth := on_yard(75.0,266.95)
	piece(on_yard(75.55,266.75)+Vector3.UP*.20,Vector3(.62,.48,.62),"s#8c887c",Basis(Vector3.UP,.4))
	cast_lamp(on_yard(75.55,266.75)+Vector3.UP*.44)
	garden_chair(on_yard(76.35,265.95),225.,"cfd8d2")
	garden_chair(on_yard(77.1,265.4),215.,"cfd8d2")
	# 난간 안쪽의 의자와 접어 둔 파라솔, 분필 안내판
	garden_chair(on_yard(77.55,258.75),320.,"4b93a6")
	garden_chair(on_yard(76.55,258.15),335.,"4b93a6")
	piece(on_yard(77.05,258.42)+Vector3.UP*.40,Vector3(.36,.05,.34),"d1a63c",Basis(Vector3.UP,.55))
	for s: Vector2 in [Vector2(-.14,-.13),Vector2(.14,-.13),Vector2(-.14,.13),Vector2(.14,.13)]:
		piece(on_yard(77.05,258.42)+Vector3(s.x,.19,s.y),Vector3(.02,.38,.02),"b58f34")
	parasol(on_yard(75.75,257.25),1.2,["2f8f89","c9cfc8"],false,.05)
	var board_pose := Transform3D(Basis(Vector3.UP,PI-deg_to_rad(318.))*Basis(Vector3.RIGHT,-.10),on_yard(78.1,258.72)+Vector3.UP*.62)
	piece(board_pose.origin,Vector3(.62,.92,.03),"262b29",board_pose.basis)
	for s: float in [-1.,1.]:
		piece(board_pose*Vector3(.31*s,0,.004),Vector3(.045,1.0,.045),"9c4b52",board_pose.basis)
		piece(board_pose*Vector3(0,.48*s,.004),Vector3(.66,.045,.045),"9c4b52",board_pose.basis)
	piece(board_pose*Vector3(0,-.60,.0),Vector3(.62,.24,.02),"a9c4b4",board_pose.basis)
	for q: Array in [["ようこそ",.27,.125,"e8c9d4"],["駐車場",.04,.165,"eeeee6"],["鍵は受付へ",-.20,.085,"cfe0b8"]]:
		letters(q[0],board_pose*Transform3D(Basis.IDENTITY,Vector3(0,q[1],.019)),q[2],q[3],HareFonts.GOTHIC,.002)
	# 현관 앞의 줄무늬 파라솔과 분홍 의자
	parasol(on_yard(83.0,257.35),1.12,["b23632","d3d0c6"])
	plastic_chair(on_yard(82.35,257.2),70.,"d9488f")
	plastic_chair(on_yard(83.5,256.75),320.,"d9488f")
	piece(on_yard(83.0,257.35)+Vector3.UP*.68,Vector3(.72,.03,.72),"d9488f",Basis(Vector3.UP,.3))
	parasol(on_yard(86.0,259.35),1.0,["e2855f","d9a184"])
	piece(on_yard(86.0,259.35)+Vector3.UP*.70,Vector3(.95,.03,.70),"cfd76a",Basis(Vector3.UP,-.75))
	for s: Vector2 in [Vector2(-.3,-.2),Vector2(.3,-.2),Vector2(-.3,.2),Vector2(.3,.2)]:
		piece(on_yard(86.0,259.35)+Basis(Vector3.UP,-.75)*Vector3(s.x,.35,s.y),Vector3(.035,.70,.035),"8a6a48")
	put_at("scooter",84.35,256.55,320.,"3a55a8")
	put_at("foam_box",81.0,262.95,190.)
	put_at("foam_box",81.65,262.9,170.)
	# 주차장의 차. 바다 쪽 난간을 따라 뒤를 대고 선다.
	var parked: Dictionary = plan.parked
	wagon(Vector2(parked.wagon[0],parked.wagon[1]),parked.wagon[2],"8db3a2")
	gear.put("avenue_van_black",park_pose(parked.van[0],parked.van[1],parked.van[2]))
	gear.put("avenue_car_dark",park_pose(parked.car[0],parked.car[1],parked.car[2]))
	tuk_tuk(on_yard(parked.tuktuk[0],parked.tuktuk[1]),parked.tuktuk[2])
	# 뒷난간 밑에 줄지어 놓은 헌 타이어
	for k in 7:
		var p := on_yard(66.42+.07*k,257.4+k*.62)
		piece_tyre(p,.31,.19)

func piece_tyre(foot: Vector3,r: float,w: float) -> void:
	var shape := TorusMesh.new()
	shape.inner_radius = r-w*.75
	shape.outer_radius = r
	shape.rings = 28
	shape.ring_segments = 10
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("232322")
	mat.roughness = .9
	shape.material = mat
	var node := MeshInstance3D.new()
	node.name = "HotelTyre"
	node.mesh = shape
	node.transform = Transform3D(Basis(Vector3.UP,.1)*Basis(Vector3.BACK,1.32),foot+Vector3.UP*(r-.01))
	node.visibility_range_end = 45.
	add_child(node)

## 길고 낮은 옛 왜건. 상표는 없다. 앞이 +Z다.
func wagon(at_foot: Vector2,heading: float,paint: String) -> void:
	var root := Node3D.new()
	root.name = "HotelWagon"
	root.transform = park_pose(at_foot.x,at_foot.y,heading)
	add_child(root)
	# [앞뒤, 윗면 높이, 허리 폭의 절반]
	var body := [[2.72,.70,.80],[2.68,.80,.89],[2.45,.86,.945],[1.6,.90,.97],[.85,.935,.975],[-.9,.95,.975],[-2.2,.95,.96],[-2.58,.93,.92],[-2.68,.86,.86]]
	hull(root,body,func(row: Array) -> Array:
		var w: float = row[2]
		var t: float = row[1]
		return [Vector2(w*.90,.24),Vector2(w*.985,.36),Vector2(w,.58),Vector2(w*.985,.68),Vector2(w*.955,t-.03),Vector2(w*.88,t),Vector2(0,t+.025)],paint,.30)
	var cabin := [[.92,.93,.80],[.30,1.36,.70],[.12,1.415,.69],[-1.2,1.43,.69],[-2.1,1.40,.68],[-2.28,1.34,.67],[-2.60,.93,.76]]
	hull(root,cabin,func(row: Array) -> Array:
		var w: float = row[2]
		var t: float = row[1]
		return [Vector2(maxf(w,.86)*1.0,.90),Vector2(lerpf(.86,w,.5),(t+.90)*.5),Vector2(w,t-.05),Vector2(w*.90,t),Vector2(0,t+.02)],"26302f",.12)
	# 지붕판과 기둥은 몸과 같은 빛깔이다.
	hull(root,[[.26,1.385,.70],[.10,1.435,.70],[-1.2,1.45,.70],[-2.1,1.42,.69],[-2.26,1.365,.68]],func(row: Array) -> Array:
		var w: float = row[2]
		var t: float = row[1]
		return [Vector2(w+.012,t-.075),Vector2(w*.96,t-.01),Vector2(w*.85,t+.006),Vector2(0,t+.026)],paint,.30)
	for s: float in [-1.,1.]:
		for q: Array in [[Vector3(.885*s,.92,.88),Vector3(.715*s,1.36,.29)],[Vector3(.875*s,.92,-.30),Vector3(.712*s,1.38,-.34)],[Vector3(.875*s,.92,-1.35),Vector3(.712*s,1.38,-1.36)],[Vector3(.845*s,.92,-2.56),Vector3(.69*s,1.36,-2.26)]]:
			car_rod(root,q[0],q[1],.052,paint,.3)
		# 옆구리의 은빛 띠와 문 틈, 손잡이
		car_rod(root,Vector3(.982*s,.64,2.3),Vector3(.982*s,.64,-2.4),.018,"c7c9c4",.25)
		for z: float in [.80,-.34,-1.38]:
			car_rod(root,Vector3(.978*s,.38,z),Vector3(.955*s,.90,z),.007,"2f3a36",.6)
		for z: float in [-.18,-1.22]:
			car_rod(root,Vector3(.985*s,.80,z),Vector3(.985*s,.80,z+.16),.013,"d3d4cf",.2)
		for z: float in [1.72,-1.52]:
			wheel(root,Vector3(.86*s,.335,z),.335,s)
		for x: float in [.60,.78]:
			lens(root,Vector3(x*s,.62,2.71),.085,"e9ebe4")
		slab_in(root,Vector3(.70*s,.62,-2.675),Vector3(.26,.13,.05),"8f2f2a",.3)
	# 앞 살창과 앞뒤 범퍼, 번호판 자리
	slab_in(root,Vector3(0,.62,2.705),Vector3(.98,.19,.05),"3b3f3d",.5)
	for k in 6:
		slab_in(root,Vector3(0,.545+k*.030,2.735),Vector3(.98,.009,.02),"c7c9c4",.25)
	for z: float in [2.80,-2.77]:
		slab_in(root,Vector3(0,.42,z),Vector3(1.86,.15,.10),"c3c5c1",.22)
	slab_in(root,Vector3(0,.42,2.86),Vector3(.33,.165,.01),"e6e6de",.6)
	slab_in(root,Vector3(0,.22,0),Vector3(1.6,.12,4.9),"1b1c1b",.9)
	for s: float in [-1.,1.]:
		car_rod(root,Vector3(.60*s,1.47,.0),Vector3(.60*s,1.47,-2.1),.014,"c7c9c4",.25)
	for k in 4:
		car_rod(root,Vector3(-.60,1.475,-.3-k*.55),Vector3(.60,1.475,-.3-k*.55),.012,"c7c9c4",.25)

## 앞뒤로 놓은 단면을 잇는 매끈한 덩어리. 단면은 오른쪽 아래에서 꼭대기까지의 점들이다.
func hull(root: Node3D,rows: Array,section: Callable,tint: String,rough: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	for row: Array in rows:
		var right: Array = section.call(row)
		var ring := []
		for q: Vector2 in right:
			ring.append(Vector3(q.x,q.y,row[0]))
		for i in range(right.size()-2,-1,-1):
			ring.append(Vector3(-right[i].x,right[i].y,row[0]))
		rings.append(ring)
	for i in rings.size()-1:
		for j in (rings[0] as Array).size()-1:
			for q: Vector2i in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(1,0)]:
				tool.add_vertex(rings[i+q.x][j+q.y])
	tool.index()
	for e: int in [0,rings.size()-1]:
		var ring: Array = rings[e]
		for j in range(1,ring.size()-1):
			for v: Vector3 in ([ring[0],ring[j+1],ring[j]] if e==0 else [ring[0],ring[j],ring[j+1]]):
				tool.add_vertex(v)
	tool.generate_normals()
	show_in(root,tool.commit(),Transform3D.IDENTITY,tint,rough)

func show_in(root: Node3D,mesh: Mesh,pose: Transform3D,tint: String,rough: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = rough
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.transform = pose
	node.visibility_range_end = 70.
	root.add_child(node)

func slab_in(root: Node3D,at_mid: Vector3,size: Vector3,tint: String,rough: float) -> void:
	var box := BoxMesh.new()
	box.size = size
	show_in(root,box,Transform3D(Basis.IDENTITY,at_mid),tint,rough)

func car_rod(root: Node3D,a: Vector3,c: Vector3,r: float,tint: String,rough: float) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = r
	shape.bottom_radius = r
	shape.height = a.distance_to(c)
	shape.radial_segments = 10
	shape.rings = 1
	show_in(root,shape,Transform3D(Basis(Quaternion(Vector3.UP,a.direction_to(c))),(a+c)*.5),tint,rough)

func lens(root: Node3D,at_mid: Vector3,r: float,tint: String) -> void:
	var shape := SphereMesh.new()
	shape.radius = r
	shape.height = r*2.
	shape.radial_segments = 20
	shape.rings = 10
	show_in(root,shape,Transform3D(Basis.from_scale(Vector3(1,1,.35)),at_mid),tint,.12)

func wheel(root: Node3D,at_mid: Vector3,r: float,side: float) -> void:
	var tyre := TorusMesh.new()
	tyre.inner_radius = r*.58
	tyre.outer_radius = r
	tyre.rings = 32
	tyre.ring_segments = 12
	show_in(root,tyre,Transform3D(Basis(Vector3.BACK,PI*.5),at_mid),"222221",.9)
	car_rod(root,at_mid-Vector3(.05*side,0,0),at_mid+Vector3(.05*side,0,0),r*.62,"8f928e",.35)
	lens_side(root,at_mid+Vector3(.055*side,0,0),r*.34,"d5d6d1")

func lens_side(root: Node3D,at_mid: Vector3,r: float,tint: String) -> void:
	var shape := SphereMesh.new()
	shape.radius = r
	shape.height = r*2.
	shape.radial_segments = 20
	shape.rings = 10
	show_in(root,shape,Transform3D(Basis.from_scale(Vector3(.3,1,1)),at_mid),tint,.2)

## 현관 앞에 세워 둔 지붕 달린 삼륜차. 앞이 +Z다.
func tuk_tuk(foot: Vector3,heading: float) -> void:
	var root := Node3D.new()
	root.name = "HotelTukTuk"
	root.transform = Transform3D(Basis(Vector3.UP,PI-deg_to_rad(heading)),foot)
	add_child(root)
	const BLUE := "2f4f9b"
	hull(root,[[.34,.72,.56],[.10,.74,.62],[-1.15,.76,.64],[-1.28,.72,.60]],func(row: Array) -> Array:
		var w: float = row[2]
		return [Vector2(w,.30),Vector2(w,.50),Vector2(w*.98,row[1]),Vector2(w*.90,row[1]+.02),Vector2(0,row[1]+.02)],BLUE,.3)
	hull(root,[[1.42,.62,.16],[1.34,.92,.24],[1.10,1.02,.34],[.96,1.0,.36]],func(row: Array) -> Array:
		var w: float = row[2]
		return [Vector2(w*.8,.42),Vector2(w,.62),Vector2(w*.9,row[1]-.06),Vector2(0,row[1])],"d9b23a",.35)
	slab_in(root,Vector3(0,.32,.65),Vector3(.86,.05,.95),"4a4f55",.6)
	for s: float in [-1.,1.]:
		wheel(root,Vector3(.60*s,.25,-.80),.25,s)
		for z: float in [.95,.10,-1.18]:
			car_rod(root,Vector3(.52*s,.62,z),Vector3(.54*s,1.70,z-.05*signf(z)),.019,"d9b23a" if z>0. else "c9cac5",.3)
		car_rod(root,Vector3(.66*s,.60,.30),Vector3(.66*s,.60,-1.25),.022,"d0d1cc",.25)
		lens(root,Vector3(.30*s,.80,1.33),.085,"ecece4")
		slab_in(root,Vector3(.55*s,.55,-1.29),Vector3(.14,.10,.04),"a3312c",.3)
	wheel(root,Vector3(0,.25,1.30),.25,1.)
	wheel(root,Vector3(0,.25,1.30),.25,-1.)
	# 둥근 천 지붕과 앞 유리, 자리
	hull(root,[[1.16,1.62,.50],[1.05,1.74,.58],[.10,1.80,.60],[-1.20,1.76,.59],[-1.30,1.64,.55]],func(row: Array) -> Array:
		var w: float = row[2]
		return [Vector2(w,row[1]-.13),Vector2(w*.97,row[1]-.03),Vector2(w*.7,row[1]+.02),Vector2(0,row[1]+.04)],"2f3238",.75)
	slab_in(root,Vector3(0,1.30,1.02),Vector3(.96,.60,.012),"8fa3a5",.08)
	for q: Array in [[Vector3(0,.80,-.75),Vector3(1.06,.14,.48)],[Vector3(0,1.10,-1.05),Vector3(1.06,.50,.12)],[Vector3(0,.78,.42),Vector3(.62,.12,.36)]]:
		slab_in(root,q[0],q[1],"a83a36",.55)
	car_rod(root,Vector3(-.32,1.04,.86),Vector3(.32,1.04,.86),.014,"2b2b2b",.5)

# --- 나무와 풀 -----------------------------------------------------------------

func green() -> void:
	# 옆채를 가리는 큰 떨기나무. 땅까지 잎이 내려온다.
	var foot := at_world(Vector2(82.9,264.3),103.3)
	for k in 7:
		var a := k*2.4
		bark_limb([foot,foot+Vector3(cos(a)*.35,1.2,sin(a)*.35),foot+Vector3(cos(a)*1.0,2.7,sin(a)*1.0)],.07,.02)
	leaf_mass(foot+Vector3(0,1.75,.1),Vector3(1.35,1.75,1.35),2600,["2f5426","3d6a2e","274a20","55803a","6b9446"],.5,.85)
	leaf_mass(foot+Vector3(-1.25,1.05,.75),Vector3(.8,1.0,.75),800,["2f5426","3d6a2e","55803a"],.45,.75)
	# 돌담 위에서 늘어진 떨기들
	for q: Array in [[76.6,267.2,104.95,.62],[77.8,265.9,105.0,.7],[79.2,265.3,105.1,.55],[80.6,265.0,105.3,.75],[81.6,264.8,105.4,.6],[76.4,269.6,105.6,.7],[79.6,267.0,106.0,.8],[82.2,266.6,106.6,.85],[77.6,268.6,106.0,.6],[84.9,265.6,106.6,.8]]:
		leaf_mass(at_world(Vector2(q[0],q[1]),q[2]),Vector3(q[3],q[3]*.62,q[3]),int(520*q[3]),["47682f","5d7f3b","385627","7f9a4c"],.40,.70)
	for k in 260:
		var t := dice.randf()
		var line := [Vector2(75.45,267.4),Vector2(75.85,266.35),Vector2(77.32,264.97),Vector2(80.0,263.82),Vector2(82.6,263.62)]
		var i := mini(int(t*4.),3)
		var p: Vector2 = (line[i] as Vector2).lerp(line[i+1],t*4.-i)
		var y: float = lerpf([104.72,104.45,104.28,104.45,105.2][i],[104.72,104.45,104.28,104.45,105.2][i+1],t*4.-i)
		sprig(at_world(p,y-dice.randf()*.35)+Vector3(-.10,0,.12),Vector3(-.5,-.4,.7),dice.randf()*TAU,dice.randf_range(.25,.5),["5d7f3b","7f9a4c","86713f","47682f"][k%4])
	# 주차장 흰 벽을 타고 내린 덩굴과 계단 옆 벽의 풀
	for k in 520:
		var u := pow(dice.randf(),1.5)
		var p := Vector2(72.7,255.12).lerp(Vector2(67.,256.2),u) if k%3 else Vector2(66.6,256.27).lerp(Vector2(68.6,255.9),u)
		sprig(at_world(p+Vector2(-.18,-.98)*.07,102.55-dice.randf()*(2.2-1.6*u)),Vector3(-.18,.25,1.),dice.randf_range(-.6,.6),dice.randf_range(.32,.6),["47682f","5d7f3b","385627","6f8f45"][k%4])
	for k in 150:
		var p := Vector2(72.9,255.1).lerp(Vector2(78.4,258.5),dice.randf())
		sprig(at_world(p+Vector2(.52,-.854)*.20,lerpf(100.4,102.1,(p.x-72.9)/5.5)+pow(dice.randf(),3.)*.8),Vector3(.5,.5,.8),dice.randf()*TAU,dice.randf_range(.2,.4),["5d7f3b","7f9a4c","47682f"][k%3])
	# 계단 왼쪽 비탈의 덤불과 벚나무
	for q: Array in [[71.9,254.2,100.75,.75],[70.7,254.6,100.85,.8],[69.4,254.9,100.7,.75],[72.3,252.9,100.2,.55],[70.9,253.1,99.9,.7],[69.4,253.2,99.5,.75],[68.0,254.6,99.9,.8],[70.0,251.6,99.2,.6]]:
		leaf_mass(at_world(Vector2(q[0],q[1]),q[2]),Vector3(q[3],q[3]*.6,q[3]),int(520*q[3]),["47682f","5d7f3b","385627","6f8f45"],.42,.75)
	var root := at_world(Vector2(71.6,253.5),100.1)
	for limb: Array in [[.13,[Vector3(.1,1.3,.1),Vector3(.5,2.7,.3),Vector3(1.4,3.9,.4),Vector3(2.7,4.7,.2)]],[.10,[Vector3(-.1,1.3,0),Vector3(-.6,2.6,-.3),Vector3(-1.5,3.8,-.5),Vector3(-2.7,4.6,-.4)]],[.085,[Vector3(0,1.2,-.1),Vector3(.2,2.7,-.7),Vector3(.3,4.0,-1.4),Vector3(.2,5.0,-2.1)]]]:
		var path := [root]
		for v: Vector3 in limb[1]:
			path.append(root+v)
		bark_limb(path,limb[0],float(limb[0])*.25)
		for k in 15:
			var from := along_line(path,.38+.62*k/14.)
			var a := k*2.4+float(limb[0])*50.
			var tip := from+Vector3(cos(a),.15+.3*absf(sin(k*1.9)),sin(a))*lerpf(1.4,.75,k/14.)
			leafy_limb([from,from.lerp(tip,.5)+Vector3.UP*.10,tip],.006,"3f372f",330,.62,CHERRY_LIGHT,.26,.44)
			for e: float in [-1.,1.]:
				var side_tip := from.lerp(tip,.45)+Vector3(-sin(a)*e,.25,cos(a)*e)*.62
				leafy_limb([from.lerp(tip,.25),side_tip],.004,"3f372f",170,.50,CHERRY_LIGHT,.26,.42)
	# 창고 옆과 블록담 끝을 가리는 떨기
	for q: Array in [[76.6,250.6,100.75,.55],[77.3,250.15,101.0,.6],[75.7,249.9,100.2,.5]]:
		leaf_mass(at_world(Vector2(q[0],q[1]),q[2]),Vector3(q[3],q[3]*.8,q[3]),620,["3d6a2e","55803a","2f5426","7a9a4a"],.42,.75)
