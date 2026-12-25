extends "res://world/districts/east/TinRow.gd"
## 신사 갈림길 골목의 남쪽을 채운 낮은 집. N096·N091·N086 사진에서 읽었다.
## 서쪽 끝의 갈색 골판 칸이 골목 쪽으로 나와 있고, 나머지 벽은 60cm 물러서서 창과 발, 격자, 배관이 이어진다.
## 지붕은 한 비탈이고 나온 만큼 처마가 낮다. x는 갈림길에서 10m 들어간 자리에서 서쪽, z는 골목 쪽이다.
## 벽 안쪽과 지붕 뒤는 추정이다. 갈색 칸의 벽은 GateHouse.gd가 세운다.
const TURN_X := 7.28
const ROOF_END := 10.55
const LINE := -.62
const NOOK := -.90
const BROW_Z := .40
const BACK_BROW := -.30
const BROW_Y := 20.90
const FALL := .5008
const TOP_Z := -6.05
const FRAME_BROWN := "3f2c1e"
const PIPE_CREAM := "b9b29b"

func build_lane_row(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 91
	gear = HareStreetProps.new()
	gear.name = "LaneRowGear"
	add_child(gear)
	frame(FORK_AT+FORK_X*10.,BACK_X)
	lane_roof()
	lane_brow()
	lane_plaster()
	lane_windows()
	lane_door()
	lane_pipes()
	lane_strip()
	close("LaneRow_")
	frame(FORK_AT,FORK_X)
	fan_wall()
	close("FanWall_")
	wall = Transform3D.IDENTITY
	finish_tubes(tubes,16)
	gear.finish()

# "t#색"은 비바람에 삭은 각재. 결이 언제나 가장 긴 쪽으로 흐른다.
static var beam_code: Shader
func part_material(tint: String) -> Material:
	if not tint.begins_with("t#"):
		return super.part_material(tint)
	if not beam_code:
		beam_code = Shader.new()
		beam_code.code = """shader_type spatial;
uniform vec3 beam_tint : source_color;
varying vec3 spot;
varying vec3 size;
varying flat float beam_seed;
float hash(vec2 c) { return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 c) {
	vec2 i = floor(c);
	vec2 f = fract(c);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
void vertex() {
	size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	spot = VERTEX*size;
	beam_seed = fract(dot(MODEL_MATRIX[3].xyz,vec3(3.17,7.31,5.93)))*40.;
}
void fragment() {
	vec2 way = size.x>=size.y && size.x>=size.z ? vec2(spot.x,spot.y+spot.z*1.3) : (size.y>=size.z ? vec2(spot.y,spot.x+spot.z*1.3) : vec2(spot.z,spot.x+spot.y*1.3));
	way.y += .004*(noise(vec2(way.x*3.,beam_seed))-.5);
	float close = 1.-smoothstep(.0015,.006,fwidth(way.y));
	float broad = noise(vec2(way.x*1.7+beam_seed,way.y*24.+beam_seed));
	float fine = noise(vec2(way.x*5.+beam_seed,way.y*260.));
	float split = smoothstep(.80,.90,noise(vec2(way.x*2.6+beam_seed*2.,way.y*150.)))*close;
	vec3 col = mix(beam_tint,vec3(dot(beam_tint,vec3(.4,.4,.2))),.22)*(.80+.34*broad+.22*(fine-.5)*close);
	// 볕에 바랜 겉
	col = mix(col,vec3(dot(col,vec3(.33)))*1.12,.30*smoothstep(.45,.8,noise(vec2(way.x*.9,way.y*9.+beam_seed))));
	ALBEDO = col*(1.-.55*split);
	ROUGHNESS = .88;
	SPECULAR = .3;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = beam_code
	mat.set_shader_parameter("beam_tint",Color(tint.get_slice("#",1)))
	return mat

func brow_y(z: float) -> float:
	return BROW_Y+FALL*(BROW_Z-z)

func walk_y(x: float) -> float:
	return lane_y(10.-x)

# 붉게 삭은 장, 푸른 회색 장, 허옇게 바랜 장, 붉은 장이 서쪽부터 이어진다.
func lane_roof() -> void:
	const GAP := .046
	var lean := sqrt(1.+FALL*FALL)
	var up := Vector3(0,FALL,-1.).normalized()
	var face := wall*Transform3D(Basis(Vector3.RIGHT,up,Vector3.RIGHT.cross(up)),Vector3(0,BROW_Y,BROW_Z))
	var high := (BROW_Z-TOP_Z)*lean
	var step := (BROW_Z-BACK_BROW)*lean
	var strips := [[8.75,ROOF_END,0.,"3f241e",.12,"LaneRust",.12],[TURN_X-.12,8.75,0.,"3c241f",.10,"LaneRustEast",.1],[5.35,TURN_X-.12,step,"565e64",.06,"LaneBlue",.45],
		[2.35,5.35,step,"7f7e78",.05,"LanePale",.5],[-.34,2.35,step+.02,"40221d",.08,"LaneRed",.12]]
	for i in strips.size():
		var item: Array = strips[i]
		var old: float = item[4]
		var low: float = item[2]
		var lifted := face*Transform3D(Basis.IDENTITY,Vector3(0,0,.005*(i%2)))
		var skin := ribbed_skin(item[3],GAP,.72,item[6],.8,.45)
		skin.set_shader_parameter("tin_deep",.8)
		ribbed(lifted,box_poly(item[0],low,item[1],high),[low-.02,low+1.55,low+3.2,low+4.85],skin,
			func(x: float,r: int) -> float: return clampf(old+.09*sin(x*2.9+r*2.1)+.05*sin(x*7.+r),0.,1.),item[5],[],GAP,.0062)

# 처마 밑: 서까래, 도리, 홈통
func lane_brow() -> void:
	for i in 17:
		var x := .0+i*.455
		if x<TURN_X-.1:
			bar(Vector3(x,brow_y(BACK_BROW-.05)-.065,BACK_BROW-.05),Vector3(x,brow_y(LINE-.35)-.065,LINE-.35),.055,"5d4938")
	for i in 7:
		var x := TURN_X+.10+i*.52
		bar(Vector3(x,brow_y(BROW_Z-.05)-.06,BROW_Z-.05),Vector3(x,brow_y(-.25)-.06,-.25),.050,"4b3729")
	var eave_y := brow_y(BACK_BROW)
	bar(Vector3(-.3,eave_y-.05,BACK_BROW-.03),Vector3(TURN_X-.02,eave_y-.05,BACK_BROW-.03),.04,"6b5745")
	bar(Vector3(TURN_X-.02,BROW_Y-.05,BROW_Z-.03),Vector3(ROOF_END-.05,BROW_Y-.05,BROW_Z-.06),.035,"3f3025")
	# 문 위의 굵은 도리와 벽 위를 막은 널
	bar(Vector3(-.3,eave_y-.19,BACK_BROW-.13),Vector3(2.4,eave_y-.19,BACK_BROW-.13),.12,"t#4c3422")
	b((TURN_X+2.4)*.5,brow_y(LINE)-.15,LINE+.012,TURN_X-2.4,.22,.025,"t#40322a")
	b(1.0,brow_y(NOOK)-.21,NOOK+.012,2.7,.32,.025,"t#3a2d22")
	b((TURN_X+ROOF_END-.55)*.5,BROW_Y+.10,.012,ROOF_END-.55-TURN_X,.14,.03,"t#4b3728")
	# 물러선 칸의 옆막이
	b(TURN_X-.012,20.05,LINE*.5,.024,2.25,-LINE,"6#6b4a2c")
	b(TURN_X-.03,20.02,LINE*.5-.02,.02,1.72,.50,"8d918c")
	for z: float in [LINE*.5-.27,LINE*.5+.23]:
		b(TURN_X-.035,20.02,z,.03,1.78,.04,"b4b7b1")
	b(TURN_X-.045,20.02,LINE*.5+.14,.02,.11,.03,"5a5e5c")
	# 홈통. 회색과 크림빛이 토막마다 다르고 조금씩 기운다.
	gutter(Vector3(TURN_X-.08,BROW_Y-.030,BROW_Z+.060),Vector3(ROOF_END-.02,BROW_Y-.055,BROW_Z+.060),.050,"6f7371")
	gutter(Vector3(4.55,eave_y-.030,BACK_BROW+.060),Vector3(TURN_X-.06,eave_y-.070,BACK_BROW+.060),.048,"b9b4a4")
	gutter(Vector3(2.45,eave_y-.025,BACK_BROW+.060),Vector3(4.62,eave_y-.060,BACK_BROW+.060),.052,PIPE_CREAM)
	gutter(Vector3(-.30,eave_y-.030,BACK_BROW+.060),Vector3(2.38,eave_y-.050,BACK_BROW+.060),.044,"4b4f50")
	for i in 16:
		var x := .1+i*.66
		var deep: float = BROW_Z if x>TURN_X else BACK_BROW
		var y := brow_y(deep)-.045
		var hug := [Vector3(x,y+.065,deep-.05)]
		for k in 9:
			hug.append(Vector3(x,y-.056*sin(PI*k/8.),deep+.055-.056*cos(PI*k/8.)))
		pipe_at(hug,.0036,"7b7f7b")
	# 서쪽 끝의 빗물받이와 홈통 관
	rounded(9.98,BROW_Y-.17,BROW_Z+.03,.16,.17,.14,.02,"5f6462",.45)
	pipe_at([Vector3(9.98,BROW_Y-.24,BROW_Z+.03),Vector3(9.98,BROW_Y-.36,BROW_Z),Vector3(9.95,BROW_Y-.55,.08),Vector3(9.95,walk_y(9.95)+.02,.08)],.036,"646968")

func wall_skin(tint: String) -> StandardMaterial3D:
	var lime := scan_skin("concrete_wall",1.4,.9,tint)
	if not lime:
		lime = gen("p_mortar_spray",1.3,true,tint)
	lime.vertex_color_use_as_albedo = true
	return lime

# 빗물 튄 밑과 처마 그늘이 짙은 회벽 한 칸. 잘게 나누어 얼룩을 점 색으로 준다.
func stained(cells: Array,x0: float,x1: float,y0: float,y1: float,z: float) -> void:
	var across := maxi(1,ceili((x1-x0)/.14))
	var tall := maxi(1,ceili((y1-y0)/.14))
	var shade_of := func(x: float,y: float) -> Color:
		var low := 1.-smoothstep(.0,.55,y-walk_y(x))
		var run: float = .5+.5*sin(x*5.3+2.*sin(x*2.1))
		var tone := 1.-.34*low-.14*run*smoothstep(19.7,21.1,y)+.06*sin(x*9.+y*7.)
		return Color(tone,tone*(1.-.03*low),tone*(1.-.09*low))
	for i in across:
		for j in tall:
			var p := []
			var uv := []
			var hue := []
			for q: Array in [[0,0],[1,0],[1,1],[0,1]]:
				var x := lerpf(x0,x1,float(i+q[0])/across)
				var y := lerpf(y0,y1,float(j+q[1])/tall)
				p.append(Vector3(x,y,z))
				uv.append(Vector2(x,-y))
				hue.append(shade_of.call(x,y))
			cells.append([p,uv,hue])

# 창 자리를 비운 벽. [x0, x1, y0, y1] 구멍들은 x가 겹치지 않는다.
func pierced(cells: Array,x0: float,x1: float,z: float,holes: Array) -> void:
	const LOW := 19.0
	var high := brow_y(z)-.05
	var x := x0
	for h: Array in holes:
		stained(cells,x,h[0],LOW,high,z)
		stained(cells,h[0],h[1],LOW,h[2],z)
		stained(cells,h[0],h[1],h[3],high,z)
		x = h[1]
	stained(cells,x,x1,LOW,high,z)

const HOLES := [[1.98,2.44,20.62,21.05],[2.96,3.30,20.46,21.08],[3.50,3.78,20.62,21.02],[4.52,5.00,20.60,21.02]]

func lane_plaster() -> void:
	# 속을 막는 어두운 몸체
	prism([at(-.3,NOOK-.12),at(1.68,NOOK-.12),at(1.68,LINE-.14),at(TURN_X,LINE-.14),at(TURN_X,-7.),at(-.3,-7.)],18.4,21.2,"2a2521")
	var cells := []
	pierced(cells,1.66,TURN_X-.02,LINE,HOLES)
	sheet(turned(cells),wall_skin("8c8473"),"LanePlaster")
	# 문간 옆면
	b(1.67,20.1,(LINE+NOOK)*.5,.03,2.3,LINE-NOOK+.02,"2#7f7869")
	# 격자창 밑에 드러난 시멘트 바탕과 덧댄 널
	b(2.18,20.37,LINE+.010,.96,.42,.022,"2#77746a")
	for i in 5:
		var y := 20.08-i*.155
		var skew := Basis(Vector3.BACK,.012*sin(i*4.))
		piece(wall*Vector3(2.17+.02*sin(i*3.),y,LINE+.016+.004*(i%2)),Vector3(.94-.05*(i%3),.150,.020),["2#968f80","2#857c6b","2#9c9586","2#6f543d","2#8b8273"][i],wall.basis*skew)
	b(2.66,20.12,LINE+.018,.075,1.95,.055,"t#55402f")
	b(1.70,20.12,LINE+.018,.070,1.95,.055,"t#4f3b2b")

# 나무 테를 두른 작은 창. 안에 쌓아 둔 두루마리가 비친다.
func wood_sash(h: Array) -> void:
	var w: float = h[1]-h[0]
	var x: float = (h[0]+h[1])*.5
	var y: float = (h[2]+h[3])*.5
	flat_pane(h[0],h[2],h[1],h[3],LINE-.07,"39403c",.12)
	for side: float in [h[0],h[1]]:
		b(side,y,LINE+.0,.05,h[3]-h[2]+.08,.12,"t#"+FRAME_BROWN)
	b(x,h[3]+.02,LINE,w+.10,.05,.12,"t#"+FRAME_BROWN)
	b(x,h[2]-.025,LINE+.03,w+.18,.045,.17,"t#4a3323")
	b(x+.02,y,LINE-.035,.035,h[3]-h[2],.03,"t#"+FRAME_BROWN)

func lattice(x0: float,x1: float,y0: float,y1: float,count: int) -> void:
	b((x0+x1)*.5,(y0+y1)*.5,LINE+.012,x1-x0,y1-y0,.02,"2a2622")
	for i in count:
		var x := lerpf(x0+.02,x1-.02,float(i)/(count-1))
		b(x,(y0+y1)*.5,LINE+.055,.030,y1-y0,.034,["t#46301f","t#3d2a1c","t#4d3625"][i%3])
	for y: float in [y0,y1]:
		b((x0+x1)*.5,y,LINE+.05,x1-x0+.05,.040,.055,"t#3f2c1e")

# 갈대발. 가는 살을 하나씩 늘어놓고 끈으로 엮었다.
func reed_blind(x0: float,x1: float,y0: float,y1: float,z: float) -> void:
	var count := ceili((y1-y0)/.0085)
	for i in count:
		var y := lerpf(y1,y0,float(i)/count)
		var sway := .004*sin(i*1.7)+.012*sin(PI*float(i)/count)
		var p := wall*Vector3((x0+x1)*.5,y,z+sway)
		piece(p,Vector3(x1-x0,.0062,.006),["5d4632","624a35","58422f","5f4833"][(i*7)%4],wall.basis)
	for k in 4:
		var x := lerpf(x0+.06,x1-.06,k/3.)
		pipe_at([Vector3(x,y1,z+.008),Vector3(x,(y0+y1)*.5,z+.020),Vector3(x,y0,z+.008)],.0014,"4c3a2a")
	bar(Vector3(x0-.02,y1+.01,z),Vector3(x1+.02,y1+.01,z),.024,"5d452f")

func lane_windows() -> void:
	wood_sash(HOLES[0])
	for i in 3:
		tube(tubes,wall*Vector3(2.07+i*.12,20.72,LINE-.055),.050,.13,"d9d5c8")
	lattice(1.74,1.93,20.56,21.10,4)
	# 발을 드리운 창과 알루미늄 창
	reed_blind(2.72,3.00,20.44,21.10,LINE+.06)
	var keep := wall
	wall = keep*Transform3D(Basis.IDENTITY,Vector3(0,0,LINE))
	deep_window(2.98,20.48,3.28,21.06,"b9beb8","4b5552",1)
	deep_window(4.54,20.62,4.98,21.0,"aeb3ad","59635f",2)
	wall = keep
	wood_sash(HOLES[2])
	reed_blind(3.84,4.50,20.52,21.10,LINE+.06)
	lattice(5.08,6.45,20.62,21.04,17)
	# 발 위의 짧은 물결 차양
	for part: Array in [[2.66,3.36],[3.44,5.05]]:
		var tilt := Vector3(0,.30,-1.).normalized()
		var face := wall*Transform3D(Basis(Vector3.RIGHT,tilt,Vector3.RIGHT.cross(tilt)),Vector3(0,21.10,LINE+.24))
		ribbed(face,box_poly(part[0],0.,part[1],.25),[0.],ribbed_skin("6f5a4b",.045,.75,.0,.5,.4),func(x: float,_r: int) -> float: return .45+.2*sin(x*5.),"LaneAwning",[],.045,.006)
	# 창대 밑의 물 빠진 판
	b(4.42,20.50,LINE+.02,1.2,.035,.05,"t#5b4836")

# 움푹한 문간. 왼쪽은 위가 유리고 아래가 갈색 판인 문, 오른쪽은 은빛 테에 망을 친 덧문이다.
func lane_door() -> void:
	var sill := walk_y(1.)+.06
	var top := 21.06
	b(.68,sill-.10,(NOOK+LINE)*.5+.14,2.0,.20,.62,"2#87837a")
	b(-.17,20.1,NOOK+.01,.30,2.3,.05,"2#83857f")
	var mid := (sill+top)*.5
	for x: float in [.0,.78]:
		b(x,mid,NOOK+.03,.065,top-sill,.10,"t#3f2d21")
	b(.72,top+.03,NOOK+.03,1.95,.08,.12,"t#4a3526")
	flat_pane(.03,sill+.72,.75,top-.02,NOOK+.012,"33332f",.18)
	b(.39,sill+.36,NOOK+.022,.70,.68,.022,"3c2a23")
	b(.39,sill+.72,NOOK+.032,.70,.050,.030,"3b281d")
	b(.39,sill+.05,NOOK+.032,.70,.060,.030,"3b281d")
	b(.695,sill+.80,NOOK+.045,.020,.12,.022,"a9aaa3")
	b(1.24,mid,NOOK+.004,.88,top-sill,.012,"6f6b5e")
	for x: float in [.83,1.62]:
		b(x,mid,NOOK+.026,.040,top-sill,.030,"b7bab4")
	for y: float in [sill+.03,sill+.74,top-.03]:
		b(1.225,y,NOOK+.026,.78,.040,.030,"b7bab4")
	# 문 위에 걸린 흰 차단기와 우편함 구실을 하는 통
	rounded(.80,21.10,NOOK+.11,.30,.17,.09,.010,"e4e2da",.4)
	for i in 3:
		b(.72+i*.08,21.12,NOOK+.158,.045,.022,.004,"54585a")

func lane_pipes() -> void:
	# 온수기 두 대와 배관
	rounded(2.82,20.03,LINE+.125,.35,.56,.23,.012,"dedcd3",.35)
	b(2.82,20.22,LINE+.243,.24,.034,.006,"232625")
	b(2.86,19.90,LINE+.243,.09,.07,.003,"f0eee6")
	for i in 3:
		pipe_at([Vector3(2.73+i*.08,19.76,LINE+.10),Vector3(2.73+i*.08,19.55,LINE+.10),Vector3(2.73+i*.08,19.50,LINE+.02)],.012,["d9d4c4","9aa09d","d9d4c4"][i])
	pipe_at([Vector3(3.06,19.45,LINE+.07),Vector3(3.06,20.10,LINE+.07),Vector3(3.16,20.18,LINE+.07),Vector3(3.20,20.18,LINE+.07),Vector3(3.24,20.10,LINE+.07),Vector3(3.24,19.45,LINE+.07)],.026,PIPE_CREAM)
	pipe_at([Vector3(3.40,21.12,LINE+.06),Vector3(3.40,19.42,LINE+.06)],.028,PIPE_CREAM)
	pipe_at([Vector3(3.40,19.98,LINE+.07),Vector3(3.70,20.02,LINE+.07),Vector3(4.30,20.12,LINE+.07),Vector3(4.34,20.16,LINE+.07),Vector3(4.34,20.48,LINE+.07)],.024,PIPE_CREAM)
	pipe_at([Vector3(4.62,20.56,LINE+.06),Vector3(4.62,19.42,LINE+.06)],.026,"a4a69f")
	# 흰 가스 계량기와 매단 쪽지
	pipe_at([Vector3(3.56,21.0,LINE+.06),Vector3(3.56,20.50,LINE+.07)],.013,"70756f")
	pipe_at([Vector3(3.70,20.86,LINE+.06),Vector3(3.70,20.50,LINE+.07)],.013,"70756f")
	rounded(3.63,20.36,LINE+.11,.22,.25,.14,.045,"dcdcd6",.35)
	rounded(3.63,20.41,LINE+.183,.13,.07,.012,.004,"eceae4",.3)
	b(3.63,20.41,LINE+.191,.09,.030,.004,"262a29")
	piece(wall*Vector3(3.55,20.30,LINE+.195),Vector3(.10,.15,.002),"efece2",wall.basis*Basis(Vector3.BACK,.25))
	# 골목 안쪽의 계량함과 빗자루
	rounded(6.72,20.42,LINE+.10,.30,.40,.17,.012,"b7b3a4",.45)
	b(6.72,20.46,LINE+.187,.14,.12,.004,"3b403e")
	pipe_at([Vector3(6.66,20.22,LINE+.06),Vector3(6.66,19.40,LINE+.06)],.018,"8d918c")
	pipe_at([Vector3(6.80,20.22,LINE+.06),Vector3(6.80,19.75,LINE+.06),Vector3(7.05,19.66,LINE+.06),Vector3(7.05,19.35,LINE+.06)],.018,PIPE_CREAM)
	# 갈색 칸을 따라 꺾여 내려가는 두 줄 하수관
	pipe_at([Vector3(TURN_X-.02,20.10,.075),Vector3(8.02,20.06,.075),Vector3(8.08,20.02,.075),Vector3(8.08,19.80,.075),Vector3(8.02,19.76,.075)],.042,PIPE_CREAM)
	pipe_at([Vector3(TURN_X-.02,19.86,.085),Vector3(8.0,19.76,.085),Vector3(9.0,19.62,.085),Vector3(9.86,19.50,.085)],.042,PIPE_CREAM)
	for x: float in [7.6,8.6,9.4]:
		tubes_ring(Vector3(x,20.08 if x<8. else lerpf(19.68,19.57,(x-8.6)/.8),.08),true,.047,.05,"b8b29d")
	# 갓을 쓴 회색 배기관
	pipe_at([Vector3(6.34,walk_y(6.34)-.05,-.08),Vector3(6.34,22.05,-.08)],.046,"9b9d98")
	pipe_at([Vector3(6.34,walk_y(6.34)+.05,-.08),Vector3(6.44,walk_y(6.34)+.03,-.30),Vector3(6.46,walk_y(6.34)+.04,LINE+.03)],.040,"9b9d98")
	tube(tubes,wall*Vector3(6.34,22.06,-.08),.060,.06,"8a7a63")
	tube(tubes,wall*Vector3(6.34,22.14,-.08),.105,.10,"8f6f50")
	tube(tubes,wall*Vector3(6.34,22.21,-.08),.085,.03,"6f5137")
	pipe_at([Vector3(6.34,21.12,-.08),Vector3(6.34,21.16,BACK_BROW)],.007,"6f7573")
	# 문 앞에서 엇갈려 솟는 두 굵은 관
	for pair: Array in [[Vector3(1.66,walk_y(1.7),-.24),Vector3(1.40,24.2,-.20)],[Vector3(2.46,walk_y(2.4),-.22),Vector3(1.02,24.7,-.12)]]:
		var a: Vector3 = pair[0]
		var c: Vector3 = pair[1]
		pipe_at([a,a.lerp(c,.40)],.052,"b9a98c")
		pipe_at([a.lerp(c,.40),c],.050,"c4bca4")
		# 이음매와 거기서 흘러내린 녹
		for t: float in [.22,.40,.72]:
			var p := a.lerp(c,t)
			var q := a.lerp(c,t+.012)
			pipe_at([p,q],.057,"9a8f79")
			pipe_at([p+Vector3(.030,.0,.030),a.lerp(c,t-.10)+Vector3(.030,0,.030)],.016,"8a5a38")
		tube(tubes,wall*(c+Vector3.UP*.03),.11,.10,"8a7a63")
	# 두 관을 묶은 철사
	pipe_at([Vector3(1.55,21.36,-.27),Vector3(1.98,21.36,-.27)],.004,"5d5f5c")

# 벽과 골목 물길 사이의 낡은 시멘트 바닥. 깨진 판과 돌기둥, 세탁기, 접는 자전거가 놓였다.
func lane_strip() -> void:
	mossy_strip()
	# 짧은 돌기둥과 기대어 놓은 깨진 판
	b(3.98,walk_y(4.)+.34,LINE+.30,.095,.72,.095,"2#8a8578")
	for item: Array in [[3.72,.42,.05,-.35],[4.22,.36,.12,.28],[4.42,.25,.18,.12]]:
		var x: float = item[0]
		var turn := wall.basis*Basis(Vector3.UP,float(item[3]))*Basis(Vector3.RIGHT,-.30)
		piece(wall*Vector3(x,walk_y(x)+float(item[1])*.5+.02,LINE+.22+float(item[2])),Vector3(.30,item[1],.045),["2#7d796e","2#6e6a60","2#88847a"][int(x*10.)%3],turn)
	# 세탁기
	var at_y := walk_y(5.62)+.03
	b(5.62,at_y+.03,-.27,.60,.06,.54,"2#77736a")
	rounded(5.62,at_y+.50,-.27,.54,.84,.48,.035,"dfdfda",.38)
	rounded(5.62,at_y+.945,-.27,.545,.07,.485,.030,"e8e8e4",.30)
	rounded(5.62,at_y+.982,-.22,.46,.014,.32,.006,"cfd3d2",.25)
	rounded(5.62,at_y+.995,-.44,.46,.05,.10,.018,"cfd1d0",.35)
	pipe_at([Vector3(5.87,at_y+.9,-.50),Vector3(5.93,at_y+.7,-.52),Vector3(5.91,at_y+.1,-.45),Vector3(5.99,at_y+.03,-.2)],.013,"9ea3a1")
	# 자전거와 화분, 양동이
	gear.put("bike_city",wall*Transform3D(Basis(Vector3.UP,.10),Vector3(1.02,walk_y(1.)+.05,-.20)),"dfe2e2")
	gear.put("bucket_zinc",wall*Transform3D(Basis(Vector3.UP,.7),Vector3(4.92,walk_y(4.9)+.03,-.40)))
	gear.put("broom_set",wall*Transform3D(Basis.IDENTITY,Vector3(6.95,walk_y(6.95)+.03,LINE+.12)))
	for p: Vector2 in [Vector2(.6,-.25),Vector2(1.3,-.25),Vector2(2.46,-.22),Vector2(2.82,-.45),Vector2(3.98,-.32),Vector2(5.62,-.27),Vector2(6.34,-.08)]:
		feet.append(wall*Vector3(p.x,19.,p.y))

# 여러 번 덧발라 고르지 않은 검푸른 시멘트. 판마다 높이가 조금씩 다르고 깨진 금과 벽 밑에 이끼가 낀다.
func mossy_strip() -> void:
	const CELL := .055
	const EDGE := .65
	const SEAMS := [1.10,2.46,3.58,4.66,5.92,7.35,8.80]
	var mould := FastNoiseLite.new()
	mould.seed = 63
	mould.frequency = 1.
	var row_of := func(from: float,to: float) -> Array:
		var count := ceili((to-from)/CELL)
		return range(count+1).map(func(i: int) -> float: return lerpf(from,to,float(i)/count))
	var xs: Array = row_of.call(.0,10.)
	# 골목 쪽 끝은 물길 턱에서 옆으로 떨어진다.
	var zs: Array = row_of.call(LINE,EDGE)
	zs.append(EDGE+.005)
	var grid := []
	for x: float in xs:
		var line := []
		for z: float in zs:
			var crack := INF
			var slab := 0
			for k in SEAMS.size():
				var at_x: float = SEAMS[k]+.05*mould.get_noise_2d(z*3.,k*9.)+.018*mould.get_noise_2d(z*14.,k*5.)
				crack = minf(crack,absf(x-at_x))
				if x>at_x:
					slab = k+1
			# 판을 가로지르는 금 하나
			crack = minf(crack,absf(z+.30+.10*mould.get_noise_1d(x*1.6)+.02*mould.get_noise_1d(x*11.))+(.0 if slab in [2,4] else 1.))
			# 바깥쪽 반은 나중에 덧댄 판이라 길게 이음이 난다.
			crack = minf(crack,absf(z-.06-.03*mould.get_noise_1d(x*1.3+50.)-.01*mould.get_noise_1d(x*9.)))
			var gone := 1.-smoothstep(.004,.030,crack)
			var foot := 1.-smoothstep(.0,.15,z-(LINE if x<TURN_X else 0.))
			var y: float = walk_y(x)+.050+[.0,.008,-.004,.010,-.006,.006,.0,.008][slab]+.010*mould.get_noise_2d(x*2.6,z*3.)+.0035*mould.get_noise_2d(x*13.,z*13.)-.014*gone+.045*foot*foot
			if z>EDGE+.001:
				y = walk_y(x)-.05
			var damp := clampf(.30+.9*mould.get_noise_2d(x*1.7+20.,z*3.)+.55*foot+.8*gone,0.,1.)
			var v: float = .50+.08*mould.get_noise_2d(x*5.,z*6.)+.06*mould.get_noise_2d(x*19.,z*19.)+[.0,.02,.05,-.02,.03,.0,.04,-.02][slab]
			var hue := Color(v*1.02,v*.98,v*.89).lerp(Color(.285,.285,.195),.66*damp)
			line.append([Vector3(x,y,z),hue*Color(1.-.35*gone,1.-.35*gone,1.-.35*gone)])
		grid.append(line)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in xs.size()-1:
		for j in zs.size()-1:
			for q: Array in [grid[i][j],grid[i+1][j],grid[i+1][j+1],grid[i][j],grid[i+1][j+1],grid[i][j+1]]:
				tool.set_color(q[1])
				tool.set_uv(Vector2(q[0].x,q[0].z))
				tool.add_vertex(wall*(q[0] as Vector3))
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "LaneMossyFloor"
	node.mesh = tool.commit()
	node.material_override = rough_cement()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# --- 맞은편 석축 위의 블록담 -----------------------------------------------------

const FAN_LONG := .40
const FAN_TALL := .20

# 줄눈이 얇은 여섯 단 블록담. 맨 밑단은 바른 회반죽에 덮였고, 위에서 두 번째 단에 부채꼴 구멍 블록이 띄엄띄엄 끼어 있다.
func fan_wall() -> void:
	var line := [Vector2(-.24,-4.6),Vector2(-.06,-3.4),Vector2(.30,WALL_D-.10),Vector2(WALL_END+.02,WALL_D-.10)]
	var mould := FastNoiseLite.new()
	mould.seed = 31
	mould.frequency = 1.
	var luck := RandomNumberGenerator.new()
	luck.seed = 91
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var back := []
	var run := 0.
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var u := (c-a).normalized()
		var n := Vector2(-u.y,u.x)
		var long := a.distance_to(c)
		for j in 6:
			var y1 := BLOCK_TOP-j*FAN_TALL
			var y0 := y1-FAN_TALL-(.10 if j==5 else 0.)
			var k := floori(run/FAN_LONG-1.)
			# 세로 줄눈이 위아래로 이어진다.
			while k*FAN_LONG<run+long:
				var from := k*FAN_LONG-run
				k += 1
				var s0 := maxf(from,0.)
				var s1 := minf(from+FAN_LONG,long)
				if s1-s0<.01:
					continue
				var middle := (s0+s1)*.5
				var fan := i==2 and j==1 and k%5==0 and s1-s0>FAN_LONG-.01
				if fan:
					fan_hole(a+u*middle+n*.075,(y0+y1)*.5)
					continue
				var tone := luck.randf_range(.94,1.05)
				var xs := grooved(s0,s1,5)
				var ys := grooved(y0,y1,4)
				var grid := []
				for y: float in ys:
					var row := []
					for x: float in xs:
						var s := run+x
						var d := minf(minf(x-s0,s1-x),minf(y-y0,y1-y))
						# 밑단의 회반죽. 윗선이 물결친다.
						var smear := 1.-smoothstep(-.02,.02,y-TERRACE-.23-.07*mould.get_noise_1d(s*1.3)-.03*mould.get_noise_1d(s*6.))
						var joint := (1.-smoothstep(.0015,.0045,d))*(1.-smear)*(.55+.45*smoothstep(-.3,.2,mould.get_noise_2d(s*2.,y*3.+7.)))
						var lift := -.0025*joint+.006*smear+.0012*mould.get_noise_2d(s*9.,y*11.)
						# 갓에서 흘러내린 물때는 줄마다 길이가 다르다.
						var deep := BLOCK_TOP-y
						var streak := smoothstep(.0,.35,mould.get_noise_1d(s*5.3)+.45*mould.get_noise_1d(s*17.))*(1.-smoothstep(.05,.75+.4*mould.get_noise_1d(s*2.+40.),deep))
						var patch_of := mould.get_noise_2d(s*1.6,y*2.4+20.)
						var v := (.56+.07*patch_of)*tone
						v = lerpf(v,.68+.07*mould.get_noise_2d(s*3.,y*5.),smear)
						v *= (1.-.16*joint)*(1.-.34*streak)
						var hue := Color(v,v*.99,v*.95).lerp(Color(v*.86,v*.93,v*.78),.45*clampf(streak+.6*patch_of,0.,1.))
						var p := a+u*x+n*(.075+lift)
						row.append([Vector3(p.x,y,p.y),hue,Vector2(s,-y)])
					grid.append(row)
				for q in ys.size()-1:
					for w in xs.size()-1:
						var four := [grid[q][w],grid[q][w+1],grid[q+1][w+1],grid[q+1][w]]
						for h: int in [0,2,1,0,3,2]:
							tool.set_color(four[h][1])
							tool.set_uv(four[h][2])
							tool.add_vertex(wall*(four[h][0] as Vector3))
		var e := a-n*.075
		var g := c-n*.075
		back.append([[Vector3(g.x,TERRACE-.1,g.y),Vector3(g.x,BLOCK_TOP,g.y),Vector3(e.x,BLOCK_TOP,e.y),Vector3(e.x,TERRACE-.1,e.y)],[Vector2(run+long,.1),Vector2(run+long,-1.2),Vector2(run,-1.2),Vector2(run,.1)]])
		# 앞으로 조금 나온 얇은 갓
		var parts := maxi(1,roundi(long/1.0))
		for m in parts:
			var p0 := a+u*long*m/parts
			var p1 := a+u*long*(m+.994)/parts
			span(wall*Vector3(p0.x,BLOCK_TOP+.028,p0.y),wall*Vector3(p1.x,BLOCK_TOP+.028,p1.y),.225,.056,["2#8f8a7a","2#857f70","2#989382"][m%3])
		run += long
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "FanBlocks"
	node.mesh = tool.commit()
	node.material_override = rough_cement()
	node.visibility_range_end = 140.
	add_child(node)
	sheet(back,gen("p_plaster_smooth",1.3,true,"98937f"),"FanBack")
	b(WALL_END+.02,(TERRACE+BLOCK_TOP)*.5-.05,WALL_D-.10,.02,BLOCK_TOP-TERRACE+.1,.15,"2#a19c8b")

# 줄눈 쪽은 촘촘하고 가운데는 성긴 눈금
func grooved(from: float,to: float,parts: int) -> Array:
	var row := [from,from+.0015,from+.0045,from+.010,from+.030]
	for i in range(1,parts):
		row.append(lerpf(from+.030,to-.030,float(i)/parts))
	row.append_array([to-.030,to-.010,to-.0045,to-.0015,to])
	return row

# 물결 비늘 무늬로 뚫린 블록. 살은 둥근 띠 여섯 가닥이고 안은 어둡다.
func fan_hole(spot: Vector2,y: float) -> void:
	var z := spot.y
	const HALF_W := .197
	const HALF_H := .097
	b(spot.x,y,z-.11,FAN_LONG,FAN_TALL,.02,"1d1e1a")
	for side: float in [-1.,1.]:
		b(spot.x+side*(HALF_W-.008),y,z-.05,.016,FAN_TALL-.004,.10,"2#a09d92")
		b(spot.x,y+side*(HALF_H-.007),z-.05,FAN_LONG-.006,.014,.10,"2#a09d92")
	for scale_of: Array in [[-.098,-.092,.096],[.098,-.092,.096],[.0,.0,.096],[-.196,.0,.096],[.196,.0,.096],[-.098,-.092,.045],[.098,-.092,.045],[.0,.0,.045]]:
		var ring: float = scale_of[2]
		for k in 12:
			var ends_of := []
			for t: float in [k/12.,(k+1.06)/12.]:
				ends_of.append(Vector2(float(scale_of[0])+cos(PI*t)*ring,float(scale_of[1])+sin(PI*t)*ring))
			if ends_of.any(func(p: Vector2) -> bool: return absf(p.x)>HALF_W or absf(p.y)>HALF_H):
				continue
			span(wall*Vector3(spot.x+ends_of[0].x,y+ends_of[0].y,z-.035),wall*Vector3(spot.x+ends_of[1].x,y+ends_of[1].y,z-.035),.060,.013,"2#a8a59a")
