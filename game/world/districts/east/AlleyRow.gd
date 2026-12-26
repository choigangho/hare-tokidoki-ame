extends "res://world/districts/east/ShrineSteps.gd"
## 학교 옹벽과 마주 보는 골목(LN059)의 집들. N117·N120·N126·N130 사진에서 읽었다.
## 동쪽부터 회색 널벽 집 뒤쪽, 둥근 까치발을 댄 주황 2층집, 푸른 골함석 담, 흰 널벽 별채, 갈색 2층집이다.
## x는 골목 동쪽 끝에서 서쪽으로, z는 골목 쪽으로 잰다. 자리는 tools/world/school_front.py의 ROW와 같다. 뒤쪽은 추정이다.
const ROW_AT := Vector3(285.5,0,-165.6)
const ROW_X := Vector3(-.9581,0,.2864)
const ORANGE := "4#734838"
const ORANGE_PLAIN := "2#80594a"
const BLUE_TIN := "6#6f7d8b"
const PLASTER_WHITE := "2#c9c7be"
const GUTTER := "4a3c34"
var gear: HareStreetProps

func build_row(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	gear = HareStreetProps.new()
	gear.name = "AlleyGear"
	add_child(gear)
	frame(ROW_AT,ROW_X)
	floors()
	brown_end()
	row_odds()
	close("AlleyRow_")
	var brown := preload("res://world/districts/east/AlleyBrown.gd").new()
	brown.name = "AlleyBrown"
	add_child(brown)
	brown.build_house(village,wall)
	var east := preload("res://world/districts/east/AlleyEast.gd").new()
	east.name = "AlleyEast"
	add_child(east)
	east.build_east(village,height)
	var shed := preload("res://world/districts/east/AlleyShed.gd").new()
	shed.name = "AlleyShed"
	add_child(shed)
	shed.build_shed(village,wall)
	frame(Vector3(253.7,0,-154.9),Vector3(-.9294,0,.3688))
	west_end()
	west_odds()
	var cream := preload("res://world/districts/east/AlleyCream.gd").new()
	cream.name = "AlleyCream"
	add_child(cream)
	cream.build_house(village,wall)
	close("AlleyWest_")
	gallery()
	var school := preload("res://world/districts/east/AlleySchool.gd").new()
	school.name = "AlleySchool"
	add_child(school)
	school.build_glass(village,wall)
	close("SchoolGallery_")
	wall = Transform3D.IDENTITY
	alley_pole()
	finish_tubes(tubes,12)
	gear.finish()

func hang(key: String,x: float,y: float,z: float,tint := "ffffff") -> void:
	gear.put(key,wall*Transform3D(Basis.IDENTITY,Vector3(x,y,z)),tint)

func pipe_at(points: Array,r: float,tint: String) -> void:
	var line := []
	for p: Vector3 in points:
		line.append(wall*p)
	gear.pipe(line,r,tint)

# 가는 쇠창살 한 가닥
func rod(a: Vector3,c: Vector3,r: float) -> void:
	gear.pipe([wall*a,wall*c],r,"b9bdbf",false)

# 갈색 집의 문패. 이름은 지어냈다.
func row_odds() -> void:
	var odds := HareHouseOdds.new(wall)
	odds.plate(Vector3(31.42,19.32,-.094))
	block_name("小 鳥",Vector3(31.42,19.32,-.081),.052)
	odds.done("AlleyOdds")
	add_child(odds)

func west_odds() -> void:
	var odds := HareHouseOdds.new(wall)
	odds.crack(Vector3(5.85,16.45,.137),Vector2(.2,-1.),1.05,41,"7d6d48")
	odds.crack(Vector3(4.55,15.80,.137),Vector2(-.1,-1.),.6,42,"7d6d48")
	odds.crack(Vector3(9.6,16.25,.027),Vector2(.35,-1.),1.3,45,"8d8b84")
	odds.patch(Vector3(9.35,15.05,.026),Vector2(.80,.52),46,"b5b3aa")
	odds.done("AlleyWestOdds")
	add_child(odds)

func block_name(words: String,at: Vector3,metres: float) -> void:
	letter(words.replace(" ","\n") if metres<.056 else words,wall*at,metres*1.25,"33291f",atan2(wall.basis.z.x,wall.basis.z.z),24.)

# 집터 바닥. 앞쪽 시멘트 띠와 골목 바닥은 AlleyEast.gd에서 깐다.
func floors() -> void:
	prism([at(.0,-.03),at(15.05,-.03),at(15.05,-9.5),at(.0,-9.5)],12.6,17.86,"s#6b6860")
	prism([at(15.05,-.45),at(26.6,-.24),at(26.6,-11.0),at(15.05,-11.0)],12.6,17.72,"s#77736a")
	# 헐어 낸 집터의 뒤쪽 바닥
	prism([at(8.1,-9.4),at(18.2,-9.4),at(18.2,-12.6),at(8.1,-12.6)],12.4,17.0,"s#6b6860")
	prism([at(18.,-10.),at(26.8,-10.),at(26.8,-12.9),at(18.,-12.9)],12.4,16.9,"s#77736a")
	prism([at(26.4,-.2),at(33.6,-.55),at(33.6,-13.4),at(26.4,-13.4)],12.4,17.2,"s#6b6860")

# 경사가 한쪽인 기와지붕. 골목 쪽 처마에서 뒤로 올라간다.
func shed_roof(x0: float,x1: float,front: float,back: float,eave: float,peak: float,tint: String,rib: String,pitch := .27) -> void:
	var a := Vector3(0,eave,front)
	var c := Vector3(0,peak,back)
	var length := a.distance_to(c)
	var turn := wall.basis*Basis(Vector3.RIGHT,atan2(peak-eave,front-back))
	var mid := (a+c)*.5+Vector3((x0+x1)*.5,0,0)
	piece(wall*mid,Vector3(x1-x0,.09,length),tint,turn)
	var count := int((x1-x0)/pitch)
	for i in count:
		piece(wall*(mid+Vector3((i+.5)*(x1-x0)/count-(x1-x0)*.5,.06,0)),Vector3(pitch*.36,.05,length),rib,turn)

func ridge_roof(x0: float,x1: float,front: float,back: float,eave: float,peak: float,tint: String,rib: String) -> void:
	var mid := (front+back)*.5
	shed_roof(x0,x1,front,mid,eave,peak,tint,rib)
	shed_roof(x0,x1,back,mid,eave,peak,tint,rib)
	b((x0+x1)*.5,peak+.09,mid,x1-x0+.05,.18,.24,"33373a")

# 널빤지 담과 자전거, 골목보다 낮은 터에 선 갈색 2층집
func brown_end() -> void:
	bike_nook()
	# 갈색 2층집
	prism([at(28.9,-.62),at(34.0,-.95),at(33.8,-13.),at(28.9,-13.)],13.4,22.6,"6#6d4a37")
	ridge_roof(28.5,34.3,.0,-13.6,22.6,25.0,TILE,"4a4f53")
	for x: float in [28.95,33.85]:
		for i in 18:
			var z := -1.0-i*.68
			var high := 2.2*(1.-absf(z+6.8)/6.4)
			if high>0.:
				b(x,22.6+high*.5,z,.08,high,.70,"6#6d4a37")

# 갈색 집 동쪽의 자전거 자리(N132 h090): 비치는 골판 차양, 군데군데 벗겨진 벽, 기댄 널빤지
func bike_nook() -> void:
	old_loft()
	# 기존 집의 널벽(-0.72) 바로 앞에 사진의 벗겨진 벽을 세운다.
	const BACK := -.70
	# 안쪽 낮은 집: 때 탄 크림색 벽과 푸른 기와
	# 동쪽은 널빤지 담까지 이어지고, 담 바로 옆은 잿빛 골함석을 덧대었다(N128 h135).
	b(27.15,18.26,BACK-.01,3.5,2.32,.08,"2#8d8a82")
	b(25.87,18.30,BACK+.045,.93,2.24,.03,"6#6b7074")
	b(26.33,18.30,BACK+.06,.07,2.24,.06,"3f2e25")
	worn_wall(26.32,28.86,17.2,19.42,BACK+.035)
	shed_roof(25.45,28.88,BACK+.28,-3.6,19.38,20.45,"39424f","4a5563",.24)
	b(27.17,19.32,BACK+.30,3.4,.09,.08,GUTTER)
	# 갈대발이 비뚤게 걸린 좁은 창과 굵은 나무 창살. 문과 창 사이에는 벗겨진 회벽이 넓게 보인다.
	b(28.52,18.85,BACK+.055,.54,.74,.03,"1d1815")
	piece(wall*Vector3(28.46,18.88,BACK+.068),Vector3(.36,.66,.010),"6b3d22",wall.basis*Basis(Vector3.BACK,.09))
	for i in 15:
		piece(wall*Vector3(28.31+i*.0215,18.88,BACK+.076),Vector3(.006,.64,.006),"83502e",wall.basis*Basis(Vector3.BACK,.09))
	for i in 5:
		b(28.32+i*.105,18.85,BACK+.10,.034,.82,.030,["3a2a20","45332a"][i%2])
	for y: float in [18.46,19.25]:
		b(28.52,y,BACK+.09,.60,.055,.06,"3f2e24")
	for x: float in [27.40,28.22,28.82]:
		b(x,18.30,BACK+.07,.075,2.20,.07,"3f2e25")
	# 흐린 유리문과 골판 지붕은 AlleyShed.gd에서 만든다.
	b(27.6,17.44,.17,2.4,.08,.16,"s#6f6b62")

# 자전거 자리 뒤로 솟은 낡은 집(N128 h135·h180): 녹 밴 널벽, 옆으로 긴 창, 처진 기와 처마. 뒷면은 지어냈다.
func old_loft() -> void:
	const X0 := 25.0
	const X1 := 28.86
	const Z := -5.4
	const EAVE := 23.0
	prism([at(X0,Z),at(X1,Z),at(X1,-9.4),at(X0,-9.4)],15.5,EAVE,"6#77503b")
	ridge_roof(X0-.35,X1+.02,Z+.55,-9.9,EAVE,24.3,TILE,"4a4f53")
	for i in 16:
		var z := Z-.12-i*.25
		var high := 1.25*(1.-absf(z+7.4)/2.1)
		if high>0.:
			b(X0+.05,EAVE+high*.5,z,.08,high,.26,"6#77503b")
	b((X0+X1)*.5,EAVE-.06,Z+.55,X1-X0+.3,.10,.09,GUTTER)
	b((X0+X1)*.5,EAVE-.10,Z+.27,X1-X0+.2,.04,.52,"5b4a3b")
	# 널 이음매와 기둥
	for i in 9:
		b(X0+.24+i*.45,22.1,Z+.02,.03,1.75,.03,"573424")
	# 햇볕에 누렇게 바랜 종이를 안쪽에 댄 유리창
	b(27.05,22.21,Z+.05,1.95,.84,.04,"6f664b")
	for x: float in [26.70,27.38]:
		b(x,22.21,Z+.09,.045,.84,.04,"45301f")
	for y: float in [21.76,22.66]:
		b(27.05,y,Z+.08,2.06,.07,.10,"45301f")
	for x: float in [26.05,28.05]:
		b(x,22.21,Z+.08,.07,.90,.10,"45301f")
	b(27.05,22.21,Z+.10,1.9,.035,.03,"6a5a45")
	# 아래층 지붕이 푸른 기와 뒤로 이어진다.
	shed_roof(X0+.2,X1,-3.45,Z,20.55,21.35,TILE,"3d4042",.24)
	prism([at(X0+.3,-3.7),at(X1,-3.7),at(X1,Z),at(X0+.3,Z)],15.5,20.5,"6#735040")

# 회벽이 군데군데 벗겨져 속이 드러난 벽(N128 h180). 위는 때 탄 크림색, 가운데는 회색 바탕과 황토, 아래는 시멘트다.
func worn_wall(x0: float,x1: float,low: float,high: float,z: float) -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
#define PART_KIND 3
varying vec3 at;
uniform sampler2D grain: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
float dice(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float wash(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(dice(i),dice(i+vec2(1,0)),f.x),mix(dice(i+vec2(0,1)),dice(i+vec2(1,1)),f.x),f.y);
}
void vertex() { at = VERTEX; }
void fragment() {
	vec2 p = at.xy;
	float ragged = wash(p*5.)*.55+wash(p*13.)*.30+wash(p*37.)*.15;
	float h = p.y+(ragged-.5)*.55;
	float fine = texture(grain,p*.9).r;
	vec3 cream = mix(vec3(.44,.42,.35),vec3(.33,.30,.23),smoothstep(.45,.85,wash(p*vec2(3.,1.2))));
	vec3 base = mix(vec3(.105,.115,.125),vec3(.17,.175,.175),ragged);
	vec3 mud = vec3(.30,.215,.125)*(.75+.5*wash(p*21.));
	vec3 cement = mix(vec3(.20,.20,.19),vec3(.29,.285,.265),wash(p*2.3));
	vec3 col = mix(mud,base,smoothstep(18.46,18.49,h));
	col = mix(col,cream,smoothstep(18.78,18.80,h));
	col = mix(cement,col,smoothstep(18.20,18.22,p.y+(ragged-.5)*.12));
	col *= .78+.42*fine;
	ALBEDO = col*mix(.50,.80,smoothstep(17.3,18.2,p.y))*mix(1.,.55,smoothstep(18.9,19.5,p.y));
	ROUGHNESS = .95;
	SPECULAR = .2;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",grain)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3(x0,low,z),Vector3(x0,high,z),Vector3(x1,high,z),Vector3(x0,low,z),Vector3(x1,high,z),Vector3(x1,low,z)]:
		st.set_normal(Vector3.BACK)
		st.add_vertex(v)
	var node := MeshInstance3D.new()
	node.name = "NookWall"
	node.mesh = st.commit()
	node.material_override = mat
	node.transform = wall
	add_child(node)

# 골목 서쪽 끝(N139·N138). 크림색 박공집의 창살 창과 알루미늄 문, 그 옆 흰 벽 집의 나무 창살
func west_end() -> void:
	const CREAM_WALL2 := "2#b8ad92"
	const EAVE := 18.35
	const MID := 3.4
	b(4.1,(13.4+EAVE)*.5,.06,5.4,EAVE-13.4,.14,CREAM_WALL2)
	for i in 28:
		var x := -.1+i*.25
		var high := 21.0-2.45*absf(x+.125-MID)/3.6
		if high>EAVE:
			b(x+.125,(EAVE+high)*.5,.04,.252,high-EAVE,.12,"2#a4966f")
	for side: float in [-1.,1.]:
		var turn := wall.basis*Basis(Vector3.BACK,-side*atan(2.45/3.6))
		piece(wall*Vector3(MID+side*1.92,19.88,.26),Vector3(4.65,.10,.62),"4#564b38",turn)
		piece(wall*Vector3(MID+side*1.92,19.84,.58),Vector3(4.65,.24,.05),"2#978867",turn)
	# 동쪽 모서리의 움푹한 자전거 칸. 스쿠터와 화분은 AlleyProps.gd에서 놓는다.
	b(.05,16.4,-.5,.12,3.9,1.2,"4#4a3426")
	b(.72,16.6,-1.0,1.4,3.5,.06,"4#3f2e24")
	prism([at(-.1,.05),at(1.42,.05),at(1.42,-1.1),at(-.1,-1.1)],13.4,15.72,"s#6b6860")
	apron()
	# 흰 벽 집의 몸체와 지붕. 앞면은 AlleyCream.gd에서 만든다.
	const LOW_EAVE := 17.45
	prism([at(6.9,.02),at(11.0,.02),at(11.0,-2.4),at(6.9,-2.4)],12.8,LOW_EAVE,PLASTER_WHITE)
	shed_roof(6.8,11.3,.62,-2.6,LOW_EAVE+.02,18.6,TILE,"4a4f53")
	b(9.0,LOW_EAVE-.05,.58,4.4,.12,.10,GUTTER)
	pipe_at([Vector3(10.9,17.35,.5),Vector3(10.92,17.1,.2),Vector3(10.92,14.2,.12)],.05,"7f8790")
	pipe_at([Vector3(6.88,17.6,.2),Vector3(6.88,14.9,.2)],.05,"7f8790")

# 집 앞에 맨흙처럼 드러나던 띠를 덮는 시멘트 바닥. 골목 바닥의 높이를 따라간다.
func apron() -> void:
	const FALL := [Vector2(1.38,15.65),Vector2(2.,15.55),Vector2(3.,15.46),Vector2(4.,15.31),Vector2(5.,15.15),Vector2(6.,14.95),Vector2(7.,14.73),Vector2(8.,14.62),Vector2(9.,14.62),Vector2(11.05,14.62)]
	# 덮개 씌운 스쿠터가 선 칸 앞은 칸 바닥과 높이를 맞춘다.
	piece(wall*Vector3(.80,15.66,.47),Vector3(1.26,.16,.86),"s#77746c")
	for i in FALL.size()-1:
		var a: Vector2 = FALL[i]
		var c: Vector2 = FALL[i+1]
		var slope := atan2(c.y-a.y,c.x-a.x)
		piece(wall*Vector3((a.x+c.x)*.5,(a.y+c.y)*.5-.035,.47),Vector3(a.distance_to(c)+.01,.12,.86),["s#77746c","s#7d7a71"][i%2],wall.basis*Basis(Vector3.BACK,slope))

# 옹벽 안쪽 마당에 선 종려나무
func tall_palm(foot: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 139
	for i in 14:
		tube(tubes,foot+Vector3(.03*sin(i*.7),.17+i*.33,.02*cos(i*.9)),.15-.003*i+(.03 if i%2 else 0.),.35,["6b5a45","5a4b3a","776650"][i%3])
	var crown := foot+Vector3.UP*4.85
	for i in 26:
		var turn := i*2.4
		var lift := rng.randf_range(-.75,.95)
		var out := Vector3(cos(turn),0,sin(turn))
		var tip := crown+out*rng.randf_range(.55,.8)+Vector3.UP*lift*.6
		span(crown,tip,.025,.025,"6f7d3f")
		for k in 11:
			var a := (k-5)*.24
			var dir := (out.rotated(Vector3.UP,a)+Vector3.UP*(lift*.6-absf(a)*.25)).normalized()
			span(tip,tip+dir*rng.randf_range(.42,.62),.035,.008,["3f5b2c","4d6b34","5f7a3d"][(i+k)%3])

# 체육관 남쪽 벽을 따라 도는 콘크리트 복도 바닥. 밑에 큰 창이 이어진다.
func gallery() -> void:
	frame(Vector3(246.3,0,-159.5),Vector3(.9651,0,-.2619))
	const DECK := 22.55
	b(13.6,DECK,.95,25.8,.18,1.7,"2#b9a98a")
	b(13.6,DECK-.02,1.78,25.8,.34,.12,"2#c4b492")
	for i in 10:
		var x := 1.4+i*2.75
		piece(wall*Vector3(x,DECK-.38,.85),Vector3(.26,.42,1.6),"2#a5946f",wall.basis*Basis(Vector3.RIGHT,.16))
		b(x,(18.4+DECK)*.5,.12,.42,DECK-18.4,.24,"2#c2bba8")
		if i<9 and i%3==1:
			hang("ac_round",x+1.2,18.86,.45)
	for h: float in [.55,1.05]:
		bar(Vector3(.8,DECK+.1+h,1.78),Vector3(26.4,DECK+.1+h,1.78),.035,"4f4a44")
	for i in 129:
		b(.8+i*.2,DECK+.65,1.78,.016,1.05,.016,"4f4a44")
	prism([at(.4,.0),at(29.3,.0),at(29.3,1.9),at(.4,1.9)],16.6,18.86,"s#7b776d")
	prism([Vector2(242.7,157.),Vector2(242.8,155.6),Vector2(243.2,154.65),Vector2(244.6,153.97),Vector2(250.1,156.1),Vector2(254.5,158.1),Vector2(258.9,160.8),Vector2(262.,161.6),Vector2(262.,163.9),Vector2(246.2,159.6)],14.0,19.2,"s#7f7868")

# 옹벽 안쪽 모서리의 전봇대
func alley_pole() -> void:
	var foot := Transform3D(Basis(Vector3.UP,.55),Vector3(282.75,18.75,-169.4))
	gear.put("pole",foot)
	gear.put("pole_lamp",foot)
	gear.guy(foot*Vector3(0,7.2,0),Vector3(284.35,17.85,-170.4))
	var top := foot*Vector3(0,8.2,0)
	for item: Array in [[Vector3(275.75,28.6,-182.95),.5],[Vector3(270.9,23.2,-161.4),.35],[Vector3(290.95,26.2,-153.05),.6],[Vector3(285.4,23.6,-181.0),.3],[Vector3(256.0,22.6,-156.6),.8]]:
		gear.wire(top,item[0],item[1])
		gear.wire(top-Vector3.UP*.5,(item[0] as Vector3)-Vector3.UP*.45,item[1]*1.25)
