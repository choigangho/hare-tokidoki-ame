extends "res://world/districts/east/HillEnd.gd"
## 신사 북동쪽 모퉁이와 동쪽으로 도는 골목. N036·N035·N034 사진에서 읽었다. 높이와 울타리 폭은 추정이다.
## 북쪽은 윗집을 받치는 석축 위에 판자·골판·발을 이어 세웠고, 남쪽은 붉은 갈색 골판 집과 낮은 텃밭이다.
## 자리는 tools/world/shrine_corner.py와 같다.
const TURN_NORTH := [Vector2(304.80,246.85),Vector2(306.0,247.72),Vector2(306.85,248.00),Vector2(308.35,248.20),Vector2(309.75,248.40),Vector2(311.25,248.80),Vector2(312.65,249.20),Vector2(314.15,249.60),Vector2(315.55,250.00),Vector2(317.05,250.50),Vector2(318.45,250.90),Vector2(319.95,251.30),Vector2(321.35,251.70)]
const TURN_SOUTH := [Vector2(305.88,245.22),Vector2(313.57,247.06),Vector2(314.65,248.00),Vector2(316.05,248.65),Vector2(317.55,249.15),Vector2(318.95,249.60),Vector2(320.45,250.00),Vector2(321.85,250.40)]
const NOOK := Vector2(304.236,246.509)
const NOOK_UP := Vector2(-.42,.9075)
const NOOK_COUNT := 12
const NOOK_RUN := .275
const NOOK_WIDE := 1.10
# 텃밭 위 긴 집(B2099)을 길에서 물린 깊이와 집의 깊이. tools/world/shrine_corner.py의 set_back과 같다.
const LONG_BACK := 1.6
const LONG_DEEP := 11.2
const NOOK_LOW := 23.06
const NOOK_TOP := 25.93
const RED_SHEET := "6#7a5b4b"
const RED_BOARD := "4#6d5243"

func build_corner(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 36
	gear = HareStreetProps.new()
	gear.name = "CornerGear"
	add_child(gear)
	turn_paving()
	nook_steps()
	close("CornerPave_")
	turn_wall()
	close("CornerWall_")
	fence_patchwork()
	close("CornerFence_")
	# B2107의 북쪽, 동쪽, 서쪽 오목한 면
	frame(Vector3(313.57,0,-246.99),Vector3(-.974,0,.226))
	red_house_north()
	close("CornerNorth_")
	frame(Vector3(315.12,0,-240.13),Vector3(-.22,0,-.975))
	red_house_east()
	close("CornerEast_")
	frame(Vector3(307.77,0,-245.63),Vector3(.23,0,.973))
	red_house_porch()
	close("CornerPorch_")
	wall = Transform3D.IDENTITY
	red_house_yard()
	close("CornerYard_")
	old_house()
	close("CornerOld_")
	wall = Transform3D.IDENTITY
	kitchen_garden()
	finish_cards("CornerFlowers",60.)
	corner_mirror()
	finish_tubes(tubes,12)
	gear.finish()
	close("CornerSmall_")

func turn_y(x: float) -> float:
	const AT_X := [304.,306.,314.,318.,321.8]
	const AT_Y := [23.05,23.08,23.20,23.42,23.60]
	for i in 4:
		if x<=AT_X[i+1]:
			return lerpf(AT_Y[i],AT_Y[i+1],clampf((x-AT_X[i])/(AT_X[i+1]-AT_X[i]),0.,1.))
	return AT_Y[4]

func along(line: Array,x: float) -> float:
	for i in line.size()-1:
		if x<=line[i+1].x:
			return lerpf(line[i].y,line[i+1].y,clampf((x-line[i].x)/(line[i+1].x-line[i].x),0.,1.))
	return line[-1].y

func turn_paving() -> void:
	var rows := []
	# 모퉁이
	rows.append([[Vector3(302.75,23.08,-244.15),Vector2(0,0)],[Vector3(304.75,23.08,-244.15),Vector2(2.,0)],[Vector3(305.95,23.10,-245.55),Vector2(3.2,1.4)],[Vector3(302.80,23.08,-246.1),Vector2(0,2.)]])
	rows.append([[Vector3(302.80,23.08,-246.1),Vector2(0,2.)],[Vector3(305.95,23.10,-245.55),Vector2(3.2,1.4)],[Vector3(305.95,23.11,-247.55),Vector2(3.2,3.4)],[Vector3(304.7,23.09,-246.85),Vector2(2.,2.7)]])
	var from := 305.95
	while from<321.7:
		var to := minf(from+.9,321.8)
		var y0 := turn_y(from)+.03
		var y1 := turn_y(to)+.03
		var n0 := along(TURN_NORTH,from)-.16
		var n1 := along(TURN_NORTH,to)-.16
		var s0 := along(TURN_SOUTH,from)+.16
		var s1 := along(TURN_SOUTH,to)+.16
		# 줄눈은 골목을 따라 흐른다.
		var r0 := (from-321.8)*1.035
		var r1 := (to-321.8)*1.035
		rows.append([[Vector3(from,y0,-s0),Vector2(r0,0)],[Vector3(to,y1,-s1),Vector2(r1,0)],[Vector3(to,y1,-n1),Vector2(r1,n1-s1)],[Vector3(from,y0,-n0),Vector2(r0,n0-s0)]])
		span(Vector3(from,y0-.12,-s0+.10),Vector3(to,y1-.12,-s1+.10),.24,.26,"s#66675a")
		span(Vector3(from,y0-.14,-n0-.10),Vector3(to,y1-.14,-n1-.10),.24,.24,"s#5b594e")
		from = to
	HareLaneTiles.lay(self,rows.slice(0,2),grain,"CornerTilesA")
	HareLaneTiles.lay(self,rows.slice(2),grain,"CornerTilesB")
	prism([Vector2(302.4,246.6),Vector2(304.9,247.4),Vector2(306.4,247.6),Vector2(306.4,244.9),Vector2(302.4,243.8)],21.6,22.96,"s#6b6860")
	for i in 5:
		var a := 305.9+i*3.2
		var c := a+3.2
		prism([Vector2(a,along(TURN_NORTH,a)+.1),Vector2(c,along(TURN_NORTH,c)+.1),Vector2(c,along(TURN_SOUTH,c)-.1),Vector2(a,along(TURN_SOUTH,a)-.1)],21.2,turn_y(a)-.10,"s#6b6860")
	gear.put("manhole_plain",Transform3D(Basis(Vector3.UP,.3),Vector3(307.3,turn_y(307.3)+.032,-246.9)))
	grate(Vector3(312.2,turn_y(312.2)+.05,-248.3),Vector2(-.27,.96),Vector2(.9,.40))

# 전봇대에 두른 띠. 검은 바탕에 세로로 노란 줄이 선다.
func pole_band(at: Vector3,radius: float) -> void:
	# 모형에 그려진 띠(밑에서 .6~1.26)를 다 덮는 키
	tube(tubes,at,radius,.68,"24262a")
	for i in 11:
		var facing := Basis(Vector3.UP,TAU*i/11.)
		piece(at+facing*Vector3(0,0,radius+.001),Vector3(.045,.55,.012),"c9a63c",facing)

# 물결 골판. UV에 골의 자리(cos, sin)를 담고 꼭짓점에서 접는다.
# 화면에서 골 하나가 서너 픽셀보다 좁아지면 물결무늬가 어른거리므로 그만큼 골을 눕힌다.
const FENCE_WAVE := """shader_type spatial;
render_mode cull_disabled;
const float PITCH = .048;
const float DEEP = .0085;
uniform vec4 tint : source_color = vec4(.47,.36,.30,1.);
uniform float gloss = 1.;
varying float crest;
varying vec3 world_at;
void vertex() {
	world_at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 out_way = normalize(NORMAL);
	vec3 along = normalize(cross(vec3(0.,1.,0.),out_way));
	vec3 to_eye = (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz-VERTEX;
	float far = max(length(to_eye),.05);
	float wide = PITCH*abs(dot(to_eye/far,out_way))/far*VIEWPORT_SIZE.y*.5*abs(PROJECTION_MATRIX[1][1]);
	float keep = smoothstep(2.5,7.,wide);
	VERTEX += out_way*DEEP*keep*UV.x;
	crest = keep*gloss;
	NORMAL = normalize(out_way+along*DEEP*6.2832/PITCH*keep*UV.y);
}
void fragment() {
	// 볕에 바랜 플라스틱이라 뒤가 어렴풋이 비친다. 비스듬히 보거나 골의 옆면일수록 짙다.
	float edge = 1.-abs(dot(normalize(NORMAL),normalize(VIEW)));
	// 볼록한 등마다 볕이 희게 맺히고, 군데군데 끊긴다.
	// 눌리고 휜 자리마다 볕 맺힌 곳이 옮겨 가고 길이가 다르다.
	float dent = sin(world_at.x*2.3+world_at.y*3.1)*.5+sin(world_at.x*5.9-world_at.y*4.7+1.7)*.3+sin(world_at.x*11.3+world_at.y*9.1)*.2;
	float rib = fract(sin(floor(world_at.x/.0466)*12.9898)*43758.5453);
	dent += .55*sin(world_at.y*(5.+rib*7.)+rib*6.28);
	float shine = smoothstep(.70,.98,UV.x)*crest*mix(.30,1.,smoothstep(-.35,.55,dent))*mix(.65,1.,rib);
	float side = smoothstep(.70,.98,UV.y)*crest*smoothstep(.2,.9,-dent)*.30;
	shine = max(shine,side);
	// 골은 등보다 그늘져 세로줄이 또렷하다.
	ALBEDO = mix(tint.rgb*COLOR.rgb*mix(1.,mix(.50,1.12,.5+.5*UV.x),step(.001,crest)),vec3(.90,.94,.98),shine*.95);
	ROUGHNESS = .16;
	SPECULAR = .60;
	ALPHA = mix(.58,.95,max(smoothstep(.05,.85,edge),shine*.9));
}
"""
# 갈색 골판 울타리. 세로 골을 실제로 접고 위에 녹슨 쇠관을 얹는다. foot와 tall은 점마다의 밑 높이와 키다.
func wave_fence(line: Array,foot: Array,tall: Array,title: String,tin := "",blocks := true,bare := false) -> void:
	const PITCH := .048
	const FOLDS := 6
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	var run := 0.
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var u := (c-a).normalized()
		var out := Vector3(-u.y,0,-u.x)*-1.
		var long := a.distance_to(c)
		var n := int(ceil(long/PITCH*FOLDS))
		for k in n+1:
			var t := float(k)/n
			var p := a.lerp(c,t)
			var s := run+long*t
			var phase := s/PITCH*TAU
			# 판은 80 cm마다 겹치고 장마다 바랜 정도가 다르다.
			var plate := floorf(s/.8)
			var age := .5+.5*sin(plate*2.39+1.)
			var at := Vector3(p.x,0,-p.y)+out*.006*fposmod(plate,2.)
			var low: float = lerpf(foot[i],foot[i+1],t)
			var high: float = low+lerpf(tall[i],tall[i+1],t)+.035*sin(plate*2.7)
			for h in 4:
				# 비치는 골판이라 아래쪽에는 뒤의 시멘트 블록 단이 누렇게 어리고, 위는 볕에 바랜다.
				var share: float = [0.,.27,.30,1.][h]
				var tone: float = [.72,1.20,.84,1.14][h]*lerpf(.74,1.18,age)
				var pale := .30 if h<2 else 0.
				if tin:
					# 함석은 비치지 않으니 장마다 조금만 다르고, 밑동은 흙물로 어둡다.
					tone = [.80,.96,.97,1.06][h]*lerpf(.93,1.05,age)
					pale = 0.
				tool.set_normal(out)
				tool.set_uv(Vector2(cos(phase),sin(phase)))
				tool.set_color(Color(tone,tone*(lerpf(.93,1.05,age)+pale*.7),tone*(lerpf(.90,1.10,age)+pale)))
				tool.add_vertex(Vector3(at.x,lerpf(low,high,share),at.z))
			if k>0:
				for h in 3:
					var q := count+(k-1)*4+h
					for m: int in [q,q+5,q+4,q,q+1,q+5]:
						tool.add_index(m)
		count += (n+1)*4
		# 녹슨 쇠관과 기둥
		var from := Vector3(a.x,foot[i]+tall[i]+.03,-a.y)+out*.045
		var to := Vector3(c.x,foot[i+1]+tall[i+1]+.03,-c.y)+out*.045
		if not bare:
			gear.pipe([from,to],.021,"5b4238",false)
			gear.pipe([Vector3(from.x,foot[i]+.01,from.z),from],.019,"5b4238",false)
		run += long
	var shader := Shader.new()
	shader.code = FENCE_WAVE
	if tin:
		# 비치지 않는 함석. 바랜 칠이라 덜 반짝인다.
		shader.code = HareSwap.text(FENCE_WAVE,["ALPHA =","float unused_edge =","ROUGHNESS = .16","ROUGHNESS = .62","SPECULAR = .60","SPECULAR = .35",
			# 골이 그늘져 세로줄이 멀리서도 남는다.
			"smoothstep(2.5,7.,wide)","smoothstep(1.4,4.,wide)","tint.rgb*COLOR.rgb*mix(1.,mix(.50,1.12,.5+.5*UV.x),step(.001,crest)),","tint.rgb*COLOR.rgb*mix(.62,1.16,.5+.5*UV.x),"])
	var skin := ShaderMaterial.new()
	skin.shader = shader
	if tin:
		skin.set_shader_parameter("tint",Color(tin))
		skin.set_shader_parameter("gloss",0.)
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = skin
	# 잔골이 제 그림자를 받으면 비스듬한 볕에서 물결무늬가 진다. 그림자는 뒤에 세운 납작한 판이 대신 드리운다.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var flat := SurfaceTool.new()
	flat.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var u := (c-a).normalized()
		var back := Vector3(-u.y,0,-u.x)*.035
		var p := Vector3(a.x,foot[i],-a.y)+back
		var q := Vector3(c.x,foot[i+1],-c.y)+back
		var p_top: Vector3 = p+Vector3.UP*tall[i]
		var q_top: Vector3 = q+Vector3.UP*tall[i+1]
		for v: Vector3 in [p,q,q_top,p,q_top,p_top]:
			flat.add_vertex(v)
	bolts(line,foot,title)
	if not tin and blocks:
		# 비치는 골판 뒤에 선 시멘트 블록 한 단 반
		var inner := []
		for i in line.size():
			var u: Vector2 = ((line[mini(i+1,line.size()-1)] as Vector2)-line[maxi(i-1,0)]).normalized()
			inner.append((line[i] as Vector2)+Vector2(-u.y,u.x)*.13)
		strip_sheet(inner,foot.map(func(y: float) -> float: return y-.12),foot.map(func(y: float) -> float: return y+.46),-1.,0.,gen("p_block_stained",2.4,true),title+"Blocks")
	var shade := MeshInstance3D.new()
	shade.name = title+"Shade"
	shade.mesh = flat.commit()
	var plain := StandardMaterial3D.new()
	plain.cull_mode = BaseMaterial3D.CULL_DISABLED
	shade.material_override = plain
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(shade)

# 골판 밑동을 붙든 둥근 못머리. 45 cm쯤마다 하나다.
func bolts(line: Array,foot: Array,title: String) -> void:
	var dome := SphereMesh.new()
	dome.radius = .017
	dome.height = .022
	dome.radial_segments = 10
	dome.rings = 5
	var tool := SurfaceTool.new()
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var u := (c-a).normalized()
		var out := Vector3(u.y,0,u.x)
		var n := int(a.distance_to(c)/.45)
		for k in n:
			var t := (k+.5)/n
			var p := a.lerp(c,t)
			var turn := Basis(Vector3(u.x,0,-u.y),out,Vector3.UP)
			tool.append_from(dome,0,Transform3D(turn,Vector3(p.x,lerpf(foot[i],foot[i+1],t)+.075+.012*sin(k*2.7),-p.y)+out*.018))
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("6f665e")
	skin.roughness = .5
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.name = title+"Bolts"
	node.mesh = tool.commit()
	node.material_override = skin
	add_child(node)

func nook_at(a: float,s: float) -> Vector2:
	return NOOK+Vector2(.9075,.42)*a+NOOK_UP*s

# 윗길로 오르는 열다섯 단. 왼쪽은 석축과 블록담, 오른쪽은 석축 모서리다.
func nook_steps() -> void:
	var turn := turn_of(Vector2.ZERO,Vector2(.9075,.42))
	stone_flight(nook_at(0.,0.),NOOK_UP,NOOK_COUNT,NOOK_LOW,NOOK_TOP,.50,NOOK_RUN,NOOK_WIDE)
	# 계단과 왼쪽 석축 사이를 메운 비탈진 시멘트 턱
	var sill := (NOOK_TOP-NOOK_LOW)/(NOOK_COUNT*NOOK_RUN)
	span(Vector3(nook_at(-.47,-.12).x,NOOK_LOW+.12-.12*sill,-nook_at(-.47,-.12).y),Vector3(nook_at(-.47,3.42).x,NOOK_LOW+.12+3.42*sill,-nook_at(-.47,3.42).y),.17,.46,"s#86847c")
	# 신사 뒤뜰을 받치는 왼쪽 석축은 골목에서 꺾여 계단을 따라 오른다.
	var bend := [Vector2(302.40,243.1),Vector2(302.62,244.3),Vector2(302.85,245.3),nook_at(-.76,.0),nook_at(-.76,1.7),nook_at(-.76,3.4)]
	var mid := [24.95,24.96,24.97,24.98,25.42,25.95]
	# N036에서 이 담은 북쪽 담과 한 줄로 이어진 큰 막돌과 큰 블록이다.
	var stones := CarvedWall.new(bend,[22.9,22.9,22.9,22.9,23.7,25.3],mid,-1.,.24,1048,.20)
	stones.tones = CarvedWall.SHRINE_GRANITE
	stones.roundness = .26
	stones.mud = Color(.36,.35,.31)
	stones.mortar = .5
	stones.shade = Vector2(.88,1.06)
	stones.ragged = .008
	stones.chip = .016
	stones.snug = true
	stones.rubble(.86,.56,[],.005,.044)
	stones.backing()
	face_up(stones,"NookStones")
	stone_skin("NookStones")
	var crest := [26.45,26.42,26.40,26.40,27.0,27.45]
	var tier := bend.map(func(p: Vector2) -> Vector2: return p+Vector2(-.03,-.02))
	var blocks := CarvedWall.new(tier,mid.map(func(y: float) -> float: return y-.04),crest,-1.,.0,1038,.0)
	blocks.tones = ["a6a498","a09f94","aaa89b"]
	blocks.mud = Color(.70,.69,.64)
	blocks.flat = true
	blocks.bond = 0.
	blocks.shade = Vector2(.95,1.03)
	blocks.mortar = 1.25
	blocks.drip = .13
	blocks.courses(.62,.36,.006,.004)
	blocks.backing()
	face_up(blocks,"CornerBlocks")
	(get_node("CornerBlocks") as MeshInstance3D).material_override = grit_skin(.30,.35,.75,.5)
	strip_sheet(bend.map(func(p: Vector2) -> Vector2: return p+Vector2(-.17,-.02)),mid.map(func(y: float) -> float: return y-.04),crest,1.,0.,gen("p_block_stained",3.6,true),"CornerBlocksBack")
	sweep(tier.slice(0,4),0.,[[.05,24.90],[.072,24.97],[.066,25.03],[.071,25.09],[.062,25.14],[.040,25.185],[-.02,25.21]],grit_skin(.36,.8,.55,.6),"CornerCement",Color(.60,.615,.61),.018)
	for i in bend.size()-1:
		span(Vector3(bend[i].x-.10,[26.48,26.45,26.43,26.43,27.02][i],-bend[i].y),Vector3(bend[i+1].x-.10,[26.45,26.43,26.43,27.02,27.47][i],-bend[i+1].y),.24,.09,"s#a9a598")
	prism([bend[0]+Vector2(-.3,0),bend[1]+Vector2(-.3,0),bend[2]+Vector2(-.3,0),bend[3]+Vector2(-.32,.05),bend[5]+Vector2(-.3,-.1),bend[5]+Vector2(-1.1,-.4),Vector2(301.3,245.8),Vector2(301.3,243.1)],21.8,25.75,"s#6b645a")
	# 오른쪽은 윗집을 받치는 석축. 골목 석축의 첫 모서리로 이어진다.
	var right := [nook_at(.60,3.4),nook_at(.60,1.7),nook_at(.60,.35),Vector2(304.80,246.85)]
	cut_stones(right,[25.3,23.7,22.9,22.9],[26.02,25.12,24.96,24.78],.08,36,"NookRight",[null,TURN_NORTH[1]])
	for i in 3:
		span(Vector3(right[i].x,[26.06,25.18,25.02][i],-right[i].y),Vector3(right[i+1].x,[25.18,25.02,24.90][i],-right[i+1].y),.17,.10,"s#7f7b71")
	silver_grass()
	for k in 14:
		var p := nook_at(-.92,1.55)
		piece(Vector3(p.x,26.45+k*.16,-p.y),Vector3(.12,.13,3.5),["6a5644","7b6852","57473a"][k%3],turn)

# 담 위의 억새. 어른 키만 한 포기 다섯이 이어져 있고, 밑동은 푸르고 끝은 볏짚빛이다(N036 270도).
# 잎은 포기 가운데서 곧게 서고 가장자리로 갈수록 눕는다. 네 마디로 꺾어 활처럼 휜다.
func silver_grass() -> void:
	const GREEN := ["66753f","74814a","59693a","7f8a55"]
	const STRAW := ["b9a878","a89f6c","c9bb90","99965e"]
	for i in 1900:
		var clump := i%5
		var turn := dice.randf()*TAU
		var out := sqrt(dice.randf())
		var root := Vector3(301.98+.06*(clump%2)+cos(turn)*out*.20,25.98,-243.75-clump*.56+sin(turn)*out*.27)
		var tall := dice.randf_range(1.30,2.55)*(1.-.20*out)
		var lean := Vector3(cos(turn),0,sin(turn))*(.04+.30*out)+Vector3(dice.randf_range(-.08,.12),0,dice.randf_range(-.10,.10))
		var droop := dice.randf_range(.10,.62)+(.7 if dice.randf()<.16 else 0.)
		var dry := dice.randf()<.45
		var from := root
		for part in 4:
			var way := (Vector3.UP*(1.-.22*part*droop)+lean*(1.+part*.9*droop)).normalized()
			var long := tall*[.34,.28,.22,.16][part] as float
			var side := way.cross(Vector3(.3,.1,1.)).normalized()
			var tint: String = STRAW[i%4] if dry or part==3 else GREEN[(i+part)%4]
			card(from+way*long*.5,Vector3([.023,.022,.018,.010][part],long*1.04,.004),tint,Basis(side,way,side.cross(way)))
			from += way*long
		# 드문드문 핀 이삭
		if i%60==0:
			for q in 9:
				var way := Vector3(lean.x*.6+dice.randf_range(-.35,.35),1.,lean.z*.6+dice.randf_range(-.35,.35)).normalized()
				var side := way.cross(Vector3(.3,.1,1.)).normalized()
				card(from+way*.09,Vector3(.008,.20,.004),"c9c0aa",Basis(side,way,side.cross(way)))

# 한 계단: 발치, 오르는 쪽, 단 수, 아래와 위 높이, 참 길이
func stone_flight(foot: Vector2,up: Vector2,count: int,low: float,top: float,rest: float,run := .30,wide := 1.0) -> void:
	var across := Vector2(up.y,-up.x)
	var turn := turn_of(Vector2.ZERO,across)
	var rise := (top-low)/count
	for k in range(1,count+1):
		var y := low+rise*k
		var long := run if k<count else rest
		var p := foot+up*((k-1)*run+long*.5)
		piece(Vector3(p.x,y-.62,-p.y),Vector3(wide,1.0,long+.02),"s#6f6858",turn)
		# 한 단은 크기와 놓인 각도가 조금씩 다른 화강암 두 장이다. 발 높이는 그대로 둔다.
		var cut := [.36,.62,.50,.44][k%4] as float
		for part: Array in [[-.51,-.51+1.02*cut],[-.51+1.02*cut,.51]]:
			var q: Vector2 = p+across*((part[0]+part[1])*.5*wide)+up*(.024+.008*sin(k*2.3+part[0]*5.))
			var skew := turn*Basis(Vector3.UP,.022*sin(k*3.1+part[1]*7.))
			piece(Vector3(q.x,y-.016-rise*.52,-q.y),Vector3((part[1]-part[0])*wide-.010,rise*1.04,long+.03),["s#7b776f","s#6e6a63","s#837f76","s#74706a"][(k*3+int(part[0]>-.5))%4],skew)

	# 오래 밟혀 모가 닳은 화강암 디딤면을 덧씌운다.
	var worn := WornSteps.new(int(foot.x*7.))
	worn.wander = .035
	worn.grime = .55
	var left := -across*.495*wide
	var right := across*.495*wide
	var bend := foot+up*(count-1)*run
	var last := bend+up*rest
	worn.run([foot+right,foot+left],low-.018,[[bend+right,bend+left,count-1,top-rise-.018],[last+right,last+left,1,top-.018]])
	var node := MeshInstance3D.new()
	node.name = "EastWornSteps"
	node.mesh = worn.mesh()
	var skin := scan_skin("step_granite",1.5,1.0,"a19e97")
	if not skin:
		skin = gen("p_stone_grain",1.4,true,"a7a39b")
		skin.vertex_color_use_as_albedo = true
	node.material_override = skin
	add_child(node)

# 녹물이 흘러내리는 가장 긴 거리(m)
const STAIN_DEEP := .9
const STONE_STAIN := """shader_type spatial;
#include "res://shaders/StoneSkin.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dents : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float dent_depth = 1.;
uniform vec2 uv_scale = vec2(1.);
uniform vec3 tint = vec3(1.);
varying vec3 stain_at;
varying vec3 stain_way;
float stain_hash(vec2 p) {
	p = fract(p*vec2(.1031,.1030));
	p += dot(p,p.yx+33.33);
	return fract((p.x+p.y)*p.x*7.13);
}
float stain_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p-i;
	f = f*f*(3.-2.*f);
	return mix(mix(stain_hash(i),stain_hash(i+vec2(1.,0.)),f.x),mix(stain_hash(i+vec2(0.,1.)),stain_hash(i+1.),f.x),f.y);
}
void vertex() {
	stain_at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	stain_way = normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
}
void fragment() {
	// 돌의 옆면과 모서리에서 결이 빗살처럼 늘어나지 않게 세계 자리에서 세 방향으로 입힌다.
	vec3 w = pow(abs(normalize(stain_way)),vec3(5.));
	w /= w.x+w.y+w.z;
	vec2 qx = vec2(stain_at.z,-stain_at.y)*uv_scale;
	vec2 qy = stain_at.xz*uv_scale;
	vec2 qz = vec2(stain_at.x,-stain_at.y)*uv_scale;
	vec3 col = (texture(skin,qx).rgb*w.x+texture(skin,qy).rgb*w.y+texture(skin,qz).rgb*w.z)*tint*pow(COLOR.rgb,vec3(2.2));
	// 통로 석축과 같은 알갱이, 정 자국, 벗겨진 자리
	float cut_front = smoothstep(-.012,.012,UV2.x);
	float cut_stone = step(.0001,UV2.y);
	vec2 cut_slope;
	float cut_soot;
	float cut_blot;
	float cut_speck;
	stone_skin(col,vec2(UV.x,-UV.y),vec2(stain_at.x-stain_at.z*.6,stain_at.y),UV2.y,cut_front,.5*cut_stone,.75*mix(.5,1.,cut_stone),cut_slope,cut_soot,cut_blot,cut_speck);
	col *= mix(1.,1.16,cut_stone);
	float down = (1.-COLOR.a)*.9;
	vec2 q = vec2(stain_at.x-stain_at.z*.6,stain_at.y)+100.;
	float broad = stain_noise(q*vec2(1.7,.6));
	float fine = stain_noise(q*vec2(17.,2.2))*.6+stain_noise(q*vec2(41.,6.))*.4;
	float spot = stain_noise(q*23.)*.55+stain_noise(q*57.)*.45;
	// 갓 바로 밑은 띠로 번지고, 군데군데 가는 줄기로 더 흘러내린다.
	float reach = .04+.24*broad*broad+.10*fine;
	float band = (1.-smoothstep(reach*.35,reach,down))*smoothstep(.22,.62,broad*.7+fine*.45);
	float trail = smoothstep(.60,.78,fine)*smoothstep(.45,.72,broad)*(1.-smoothstep(.15,.85,down));
	float rust = clamp(max(band*.85,trail*.6)*(.55+.75*spot)*.6,0.,.9);
	float light = dot(col,vec3(.3,.6,.1));
	col = mix(col,vec3(.86,.40,.20)*(light*.62+.012),rust);
	// 볕이 덜 드는 자리에 얼룩덜룩하게 앉은 검은 돌이끼
	float moss = smoothstep(.54,.70,stain_noise(q*3.1+40.)*.62+spot*.38);
	col *= mix(vec3(1.),vec3(.50,.51,.49),moss*.40);
	ALBEDO = col;
	ROUGHNESS = .9;
	SPECULAR = .35;
	vec2 sx = (texture(dents,qx).rg*2.-1.)*dent_depth;
	vec2 sy = (texture(dents,qy).rg*2.-1.)*dent_depth;
	vec2 sz = (texture(dents,qz).rg*2.-1.)*dent_depth;
	vec3 push = vec3(0.,sx.y,sx.x)*w.x+vec3(sy.x,0.,-sy.y)*w.y+vec3(sz.x,sz.y,0.)*w.z;
	// 틈으로 꺾이는 옆면은 요철을 줄이고 어둡게 눌러 톱니처럼 번쩍이지 않게 한다.
	float front = smoothstep(.004,.020,UV2.x);
	vec3 stain_n = normalize(stain_way);
	vec3 up_wall = normalize(vec3(0.,1.,0.)-stain_n*stain_n.y+vec3(0.,1e-4,1e-5));
	push -= cross(up_wall,stain_n)*cut_slope.x+up_wall*cut_slope.y;
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(push*mix(.18,1.,front),0.)).xyz);
	ALBEDO *= mix(.62,1.,front);
	AO = mix(.5,1.,cut_front);
	AO_LIGHT_AFFECT = .25;
}
"""
# 크게 깎은 화강암을 줄눈 없이 맞춰 쌓은 석축. rough이면 크기가 섞인 막돌을 시멘트로 메운다.
func cut_stones(line: Array,low: Array,high: Array,lean: float,seed_index: int,title: String,near := [],rough := false,filled := false,boulder := false,diamond := false,dry := false) -> void:
	var face := CarvedWall.new(line,low,high,-1.,lean,seed_index,.10,near)
	# 앞뒤 담이 모두 같은 화강암이다. 사진에서 어둡게 보이는 담은 그늘진 것이라 빛깔은 볕 받은 돌에서 재고, 밝고 어두운 것은 조명에 맡긴다.
	face.tones = CarvedWall.SHRINE_GRANITE
	face.drip = .20
	face.sway = Vector2(.16,2.2)
	face.shade = Vector2(.90,1.06)
	face.roundness = .42
	if rough:
		face.mortar = .55
		face.mud = Color(.55,.54,.51)
	if diamond:
		# 마름모로 물린 돌. 틈을 시멘트로 메웠다.
		face.mortar = .45
		face.mud = Color(.46,.45,.42)
		face.loose = Vector2(.23,.20)
		face.ragged = .010
		face.chip = .018
		# 서쪽 아래로 갈수록 회반죽을 덧발라 허옇다.
		var blot := FastNoiseLite.new()
		blot.seed = seed_index
		blot.frequency = .55
		face.plaster = Color(.90,.90,.87)
		face.smear = func(q: Vector2) -> float: return clampf(smoothstep(-.10,.22,blot.get_noise_2dv(q)+.52-.19*q.x-.30*(q.y-low[0]-1.1)),0.,1.)*.62
	if boulder:
		# 큰 막돌. 모서리가 둥글고 틈이 깊다.
		face.mortar = .30
		face.mud = Color(.36,.35,.31)
		face.roundness = .62
		face.ragged = .010
		face.chip = .020
	if filled:
		# 틈을 밝은 회반죽으로 메운 담
		face.mortar = .94
		face.mud = Color(.68,.67,.64)
		face.sway = Vector2(.13,2.6)
		face.ragged = .008
		face.chip = .014
	# 갓을 얹지 않은 담에는 녹물이 흐르지 않는다. 0으로 두면 셰이더가 담 전체를 윗선으로 읽어 온통 녹이 배니 아주 얕게 준다.
	face.run_off = .001 if rough or boulder or filled or diamond or dry else STAIN_DEEP
	face.backing()
	if rough:
		# 네댓 모가 난 돌을 크기를 섞어 가는 틈으로 맞물린다(N030).
		face.mixed(.46,[],.005,.034,.17)
	elif diamond:
		face.diamonds(.40,.007,.030)
	elif dry:
		# 큰 돌을 줄눈 없이 두세 줄로 눕혀 쌓았다(N030).
		face.ragged = .010
		face.chip = .022
		face.ashlar(.86,.56,.007,.046)
	elif boulder:
		face.rubble(.92,.56,[],.010,.070)
	else:
		if filled:
			# 네모에 가까운 돌이 줄을 이루고 줄눈이 허옇게 드러난다(N028).
			face.ashlar(.60,.47,.008,.026)
		else:
			face.ashlar(.66,.44,.005,.040)
	face_up(face,title)
	var stones := get_child(-1) as MeshInstance3D
	var grit := gen("p_stone_grain",1.6,true)
	if HareScans.ready(["step_granite"]):
		# 떼어 낸 화강암의 결. 색은 돌마다의 점 색이 정하고 스캔의 어두운 바탕만 끌어올린다.
		grit = HareScans.skin("step_granite",1.7)
		grit.albedo_color = Color(1.68,1.83,2.02)
		grit.vertex_color_use_as_albedo = true
		grit.vertex_color_is_srgb = true
		grit.normal_scale = 1.5
		stones.material_override = grit
	stones.material_override = stained(grit)

# 돌 재질에 갓 밑에서 번진 녹물과 검은 돌이끼를 더한다. 그림과 요철은 받은 재질의 것을 그대로 쓴다.
func stained(from: StandardMaterial3D) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = STONE_STAIN
	var skin := ShaderMaterial.new()
	skin.shader = shader
	skin.set_shader_parameter("skin",from.albedo_texture)
	skin.set_shader_parameter("dents",from.normal_texture)
	skin.set_shader_parameter("dent_depth",from.normal_scale)
	skin.set_shader_parameter("uv_scale",Vector2(from.uv1_scale.x,from.uv1_scale.y))
	skin.set_shader_parameter("tint",Vector3(from.albedo_color.srgb_to_linear().r,from.albedo_color.srgb_to_linear().g,from.albedo_color.srgb_to_linear().b))
	return skin

# 돌 위에 손으로 바른 시멘트 갓. 아랫선이 돌을 따라 들쭉날쭉하고, 쇠기둥에서 흐른 녹과 금이 있다.
func cement_cap(line: Array,base: Array,tall: float,wide: float,title: String) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 34
	noise.frequency = .9
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROWS := 6
	var count := 0
	var run := 0.
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var inside: Vector2 = turn_out(a,c)
		var before: Vector2 = turn_out(line[i-1],a) if i>0 else inside
		var after: Vector2 = turn_out(c,line[i+2]) if i<line.size()-2 else inside
		var long := a.distance_to(c)
		var n := int(ceil(long/.07))
		for k in n+1:
			var t := float(k)/n
			var s := run+long*t
			var p := a.lerp(c,t)
			var into := (before+inside).normalized().lerp((inside+after).normalized(),t)
			var y := lerpf(base[i],base[i+1],t)
			var hang := .028*noise.get_noise_1d(s*2.6)+.018*noise.get_noise_1d(s*8.+50.)
			# 녹은 60~90 cm마다 한 줄기씩 흐른다.
			var rust := smoothstep(.22,.5,noise.get_noise_1d(s*3.1+200.))
			var split := smoothstep(.045,0.,absf(noise.get_noise_1d(s*1.7+90.)))
			for j in ROWS:
				var v: float = [0.,.10,.55,.93,1.,1.][j]
				var back: float = [.05,-.004,-.012,-.012,-.004,wide][j]
				var high := y+hang*(1.-v)+tall*v+.012*noise.get_noise_2d(s*6.,j*3.)
				back += .008*noise.get_noise_2d(s*7.,v*5.+20.)
				var spot := p+into*back
				var tone := .86+.16*noise.get_noise_2d(s*4.,v*3.)-.28*split*(1. if j<4 else .4)-.18*(1.-v)
				# 돌과 만나는 아랫선을 따라 녹이 길게 배어 있다.
				var seep: float = [1.,1.,.30,0.,0.,0.][j]*smoothstep(-.30,.12,noise.get_noise_1d(s*1.3+300.))
				var iron: float = maxf(rust*[.9,.8,.5,.35,.3,.1][j]*.55,seep*.85)
				tool.set_color(Color(tone,tone*.985,tone*.95).lerp(Color(.42,.27,.19),iron*.45))
				tool.set_uv(Vector2(s,-high-(wide if j==ROWS-1 else 0.)))
				tool.add_vertex(Vector3(spot.x,high,-spot.y))
			if k>0:
				for j in ROWS-1:
					var q := count+(k-1)*ROWS+j
					for m: int in [q,q+ROWS+1,q+ROWS,q,q+1,q+ROWS+1]:
						tool.add_index(m)
		count += (n+1)*ROWS
		run += long
	tool.generate_normals()
	tool.generate_tangents()
	var skin := gen("p_conc_pebbled",1.1,true,"e4e6e4")
	skin.normal_scale = .8
	if HareScans.ready(["aggregate"]):
		skin = HareScans.skin("aggregate",.75)
		skin.albedo_color = Color(1.0,1.05,1.07)
		skin.normal_scale = .7
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = skin
	add_child(node)

func turn_wall() -> void:
	var low := TURN_NORTH.map(func(p: Vector2) -> float: return turn_y(p.x)-.12)
	var top := TURN_NORTH.map(func(p: Vector2) -> float: return turn_y(p.x)+1.89)
	cut_stones(TURN_NORTH,low,top,.08,34,"CornerStones",[nook_at(.60,.35),null])
	cement_cap(TURN_NORTH,top.map(func(y: float) -> float: return y-.03),.14,.24,"CornerCap")
	for i in TURN_NORTH.size()-1:
		var a: Vector2 = TURN_NORTH[i]
		var c: Vector2 = TURN_NORTH[i+1]
		var n := Vector2(-(c-a).y,(c-a).x).normalized()
		# 석축 뒤와 집 앞을 메우는 흙
		if i>0:
			prism([a+n*.03,a+n*1.9,c+n*1.9,c+n*.03],21.8,turn_y(a.x)+1.70,"s#5f5b45")
	# 모퉁이와 계단 사이를 채운 돌
	prism([Vector2(304.80,246.9),nook_at(.54,3.3),Vector2(304.9,250.2),Vector2(306.2,248.9),Vector2(306.0,247.72)],21.8,24.80,"s#5f5b45")

# 줄을 따라 걸을 때 왼쪽(담 안쪽)
func turn_out(a: Vector2,c: Vector2) -> Vector2:
	var u := (c-a).normalized()
	return Vector2(-u.y,u.x)

# 석축 위에 제각각 이어 붙인 울타리
# 비바람에 바랜 삼나무 널 한 장. 낱장마다 나뭇결과 짙기가 다르고, 겉은 평평하다.
var plank_skins := {}
func plank(at: Vector3,size: Vector3,turn: Basis,paint := "937c6b",bare := "a08c7b",worn := .45) -> void:
	if not plank_skins.has(paint):
		plank_skins[paint] = HareRowSkin.board(paint,bare,worn)
	var node := MeshInstance3D.new()
	node.mesh = BoxMesh.new()
	node.material_override = plank_skins[paint]
	node.transform = Transform3D(turn.orthonormalized()*Basis.from_scale(size),at)
	add_child(node)

func fence_patchwork() -> void:
	# 모퉁이에서 계단 오른쪽을 따라 오르는 낮은 널담(N037)
	for i in 19:
		var t := -.04+i*.19
		var p := nook_at(.62,t)
		var low := lerpf(24.95,25.95,smoothstep(.35,3.4,t))
		plank(Vector3(p.x,low+.50,-p.y),Vector3(.184,1.00+.04*sin(i*2.3),.024),turn_of(nook_at(.62,0.),nook_at(.62,1.)))
	var sets := [[304.86,307.0,1.75,"board"],[307.0,308.9,1.55,"board"],[308.9,312.9,1.85,"clear"],[312.9,314.2,2.35,"tall"],[314.2,316.0,.86,"rust"],[316.0,319.0,2.05,"reed"],[319.0,321.3,.92,"rust"]]
	for item: Array in sets:
		var a := Vector2(item[0],along(TURN_NORTH,item[0])+.05)
		var c := Vector2(item[1],along(TURN_NORTH,item[1])+.05)
		var turn := turn_of(a,c)
		var long := a.distance_to(c)
		var y := (turn_y(a.x)+turn_y(c.x))*.5+2.0
		var tall: float = item[2]
		var m := Vector3((a.x+c.x)*.5,y+tall*.5,-(a.y+c.y)*.5)
		if item[3] in ["board","tall"]:
			var n := int(long/.19)
			for i in n:
				var h := tall+.05*sin(i*2.3)
				plank(m+turn.x*((i+.5)*long/n-long*.5)+Vector3.UP*(h-tall)*.5+turn.z*.004*(i%2),Vector3(long/n-.006,h,.024),turn)
			piece(m+turn.z*-.03,Vector3(long,.05,.05),"4a3a30",turn)
			if item[3]=="tall":
				# 널 밑에 드러난 시멘트 턱
				piece(m+turn.z*.035+Vector3.DOWN*(tall*.5-.10),Vector3(long,.40,.05),"s#8b8c85",turn)
		elif item[3]=="clear":
			# 안쪽 나무 창틀이 비치는 골판. 밑에는 시멘트 블록 한 단이 드러난다.
			var bends := [a]
			for q: Vector2 in TURN_NORTH:
				if q.x>a.x+.2 and q.x<c.x-.2:
					bends.append(q+Vector2(0,.05))
			bends.append(c)
			var level := bends.map(func(q: Vector2) -> float: return turn_y(q.x))
			var side := turn_out(a,c)
			wave_fence(bends.map(func(q: Vector2) -> Vector2: return q-side*.09),level.map(func(h: float) -> float: return h+2.31),level.map(func(_h: float) -> float: return tall-.31),"CornerWave","",false)
			# 골판 뒤로 어렴풋이 비치는 갈색 널
			for k in bends.size()-1:
				var from: Vector2 = bends[k]+side*.55
				var to: Vector2 = bends[k+1]+side*.55
				var middle := (from+to)*.5
				piece(Vector3(middle.x,level[k]+2.72,-middle.y),Vector3(from.distance_to(to)+.02,.80,.03),"7a5233",turn_of(from,to))
				if k%2==0:
					# 볕이 드는 덧창 유리와 창살
					piece(Vector3(middle.x,level[k]+2.78,-middle.y)+turn_of(from,to).z*.03,Vector3(from.distance_to(to)*.72,.52,.02),"d9c79c",turn_of(from,to))
					for bar_at: float in [-.36,0.,.36]:
						piece(Vector3(middle.x,level[k]+2.78,-middle.y)+turn_of(from,to)*Vector3(bar_at*from.distance_to(to),0,.05),Vector3(.06,.62,.04),"4a3226",turn_of(from,to))
				piece(Vector3(middle.x,level[k]+2.42,-middle.y)+turn_of(from,to).z*.04,Vector3(from.distance_to(to)+.02,.16,.05),"33251d",turn_of(from,to))
			# 골판을 가로질러 붙든 녹슨 쇠관
			gear.pipe(range(bends.size()).map(func(k: int) -> Vector3: return Vector3(bends[k].x-side.x*.13,level[k]+2.86,-bends[k].y+side.y*.13)),.022,"5b4238",false)
			strip_sheet(bends.map(func(q: Vector2) -> Vector2: return q-side*.05),level.map(func(h: float) -> float: return h+1.95),level.map(func(h: float) -> float: return h+2.34),-1.,0.,gen("p_conc_rough",1.4,true,"a7adac"),"CornerSill")
			continue
		elif item[3]=="rust":
			# 집터 턱이 비치지 않게 담 앞쪽으로 당긴다.
			wave_fence([a-turn_out(a,c)*.08,c-turn_out(a,c)*.08],[turn_y(a.x)+2.,turn_y(c.x)+2.],[tall,tall],"CornerWave")
			continue
		else:
			# 발 앞에도 같은 골판이 이어진다.
			wave_fence([a-turn_out(a,c)*.09,c-turn_out(a,c)*.09],[turn_y(a.x)+2.,turn_y(c.x)+2.],[.86,.90],"CornerWave")
			var n := int((tall-.9)/.022)
			for i in n:
				piece(m+Vector3.UP*(.9-tall*.5+(i+.5)*.022),Vector3(long,.017,.012),["9f9178","8d7f67","afa189"][i%3],turn)
			for i in 6:
				piece(m+turn.x*(i*long/5.-long*.5)+turn.z*.02+Vector3.UP*.12,Vector3(.035,tall+.25,.035),"b3a181",turn)
		# 녹슨 쇠관 손잡이
		piece(m+turn.z*.12+Vector3.DOWN*(tall*.5-.62),Vector3(long+.02,.045,.045),"5b4238",turn)
		piece(m-turn.x*long*.5+turn.z*.10+Vector3.DOWN*(tall*.5-.30),Vector3(.045,.75,.045),"5b4238",turn)

# x는 북동 모서리에서 서쪽으로
func red_house_north() -> void:
	const L := 5.96
	b(L*.5,24.95,.05,L,4.0,.10,RED_SHEET)
	tin_cladding(L,23.22,26.95,.106)
	b(L*.5,22.98,.12,L,.5,.16,"s#77746a")
	# 환기창, 작은 창, 배기 갓
	b(2.55,25.75,.13,.42,.26,.05,"8a805c")
	for i in 3:
		b(2.55,25.67+i*.08,.17,.38,.03,.05,"6b6348")
	b(5.0,24.75,.12,.55,.62,.05,"b9b5a4")
	b(5.0,24.75,.15,.45,.52,.02,"7f8b86")
	hang("vent_hood",1.2,26.2,.11,"b9b8b0")
	pipe_at([Vector3(4.35,26.8,.32),Vector3(4.35,25.6,.32),Vector3(4.35,25.35,.14),Vector3(4.35,24.8,.12)],.075,"aab0b0")
	hang("meter_dial",3.4,24.6,.11)
	for x: float in [1.2,3.0,4.4,5.7]:
		feet.append(wall*Vector3(x,23.1,.34))

func red_house_east() -> void:
	const L := 7.03
	b(L*.5,24.65,.05,L,4.5,.10,RED_SHEET)
	b(L*.5,22.75,.10,L,1.5,.16,"s#a09c90")
	tin_cladding(L,23.5,26.9,.108)
	for x: float in [3.1,4.55]:
		b(x,25.0,.12,1.25,1.15,.05,"8f9a96")
		b(x,25.0,.15,1.12,1.02,.02,"55706c")
		for i in 7:
			b(x-.54+i*.18,25.0,.22,.024,1.12,.024,"2f4a45")
	b(3.9,26.05,.16,.30,.22,.14,"c9b48a")
	pipe_at([Vector3(5.6,24.9,.18),Vector3(6.35,24.9,.18),Vector3(6.35,22.4,.18)],.045,"8f8f8c")
	pipe_at([Vector3(6.35,24.3,.18),Vector3(6.75,24.3,.18),Vector3(6.75,22.4,.18)],.04,"9d9c98")
	pipe_at([Vector3(5.2,24.1,.16),Vector3(5.2,23.4,.16),Vector3(6.3,23.3,.16)],.03,"a5a39e")
	hang("hose_coil",5.9,22.1,.35)
	# 모퉁이에 기대 둔 헌 창짝 둘
	for i in 2:
		var turn := wall.basis*Basis(Vector3.RIGHT,-.30)*Basis(Vector3.BACK,.05-.12*i)
		var at := wall*Vector3(6.35+i*.42,22.95+.05*i,.46+.07*i)
		piece(at,Vector3(.74,1.02,.012),"93a09c",turn)
		for side: float in [-1.,1.]:
			piece(at+turn.x*side*.37,Vector3(.045,1.06,.035),"4#7b6650",turn)
			piece(at+turn.y*side*.51,Vector3(.78,.045,.035),"4#7b6650",turn)
		piece(at,Vector3(.72,.03,.03),"4#7b6650",turn)

# 붉은 함석집의 벽. 11 cm마다 골이 하나씩 솟은 함석 판을 실제로 접어 덧댄다. 판마다 바랜 정도가 다르고 밑은 흙이 튀어 짙다.
func tin_cladding(long: float,low: float,high: float,z: float) -> void:
	const RIB := .11
	var cells := []
	var n := int(ceil(long/RIB))
	for i in n:
		var x := i*long/n
		var w := long/n
		var plate := floorf(i/7.)
		var age := .5+.5*sin(plate*2.4+long)
		var pale := Color(1.,.98,.95).lerp(Color(.80,.76,.74),age)
		# 넓은 면은 가운데가 살짝 배부르고 골은 둥글어, 비친 하늘이 세로 띠로 번진다.
		var line := [Vector2(0,0),Vector2(w*.20,.0022),Vector2(w*.45,.0030),Vector2(w*.66,.0008),Vector2(w*.72,.004),Vector2(w*.78,.012),Vector2(w*.84,.0155),Vector2(w*.90,.012),Vector2(w*.96,.004),Vector2(w,0)]
		for part: Array in [[low,low+.5,.62,.95],[low+.5,high,.95,1.06]]:
			for k in line.size()-1:
				var a: Vector2 = line[k]
				var c: Vector2 = line[k+1]
				var y0: float = part[0]
				var y1: float = part[1]
				# 꼭짓점 색은 1 에서 잘리니 셋으로 나눠 담고 칠 색을 그만큼 밝힌다.
				# 골 등성이는 칠이 닳아 밝고, 볕을 등진 옆면은 짙다. 넓은 면은 한쪽으로 갈수록 옅게 밝아진다.
				var gleam: float = [.85,.93,1.02,1.08,.40,.72,2.00,2.60,1.30][k]/3.
				var under := pale.lerp(Color(.86,.90,.88),.35)*float(part[2])*gleam
				var upper := pale*float(part[3])*gleam
				cells.append([[Vector3(x+a.x,y0,z+a.y),Vector3(x+c.x,y0,z+c.y),Vector3(x+c.x,y1,z+c.y),Vector3(x+a.x,y1,z+a.y)],[Vector2(x+a.x,-y0),Vector2(x+c.x,-y0),Vector2(x+c.x,-y1),Vector2(x+a.x,-y1)],[under,under,upper,upper]])
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(.70,.47,.40)
	if HareScans.ready(["enamel_metal"]):
		# 칠한 쇠판의 긁힘과 얼룩. 색은 붉은 갈색으로 눌러 쓴다.
		skin = HareScans.skin("enamel_metal",1.6)
		skin.albedo_color = Color(1.25,1.03,1.08)
		skin.normal_scale = .10
		skin.roughness_texture = null
	skin.vertex_color_use_as_albedo = true
	# 칠이 남은 쇠판이라 골을 따라 하늘빛이 길게 비친다.
	skin.roughness = .24
	skin.metallic = 0.
	skin.metallic_specular = 1.
	sheet(cells,skin,"TinCladding")
	# 위아래 판이 겹친 자리. 판마다 높이가 조금씩 다르고 골을 따라 접힌다.
	var laps := []
	for i in n:
		var x := i*long/n
		var w := long/n
		var plate := int(i/7.)
		var y: float = 25.05+[0.,-.06,.03,-.02][plate%4]
		var line := [Vector2(0,0),Vector2(w*.70,0),Vector2(w*.78,.016),Vector2(w*.92,.016),Vector2(w,0)]
		for k in 4:
			var a: Vector2 = line[k]
			var c: Vector2 = line[k+1]
			var dark := Color(.13,.12,.12)
			laps.append([[Vector3(x+a.x,y-.007,z+a.y+.004),Vector3(x+c.x,y-.007,z+c.y+.004),Vector3(x+c.x,y+.007,z+c.y+.001),Vector3(x+a.x,y+.007,z+a.y+.001)],[Vector2(x+a.x,-y),Vector2(x+c.x,-y),Vector2(x+c.x,-y-.014),Vector2(x+a.x,-y-.014)],[dark,dark,dark,dark]])
	sheet(laps,skin,"TinLap")

# 울타리 뒤 오래된 나무집(B2099)의 길 쪽 면. 짙은 세로 널, 기둥 사이의 미닫이창, 처마 밑 서까래.
func long_in(d: float) -> float:
	return LONG_BACK+d*(LONG_DEEP-LONG_BACK)/LONG_DEEP if d>0. else LONG_BACK+d

func long_y(y: float) -> float:
	return 26.+(y-26.)*.80 if y<28.74 else 28.192+(y-28.74)*.60

func long_at(p: Vector2) -> Vector2:
	var v := Vector2(-.332,.943)
	var d := (p-Vector2(306.28,248.64)).dot(v)
	return p+v*(long_in(d)-d)

# 높이만 .8로 누른 벽 틀
func long_frame(from: Vector2,u: Vector2) -> void:
	frame(Vector3(from.x,26.*.2,-from.y),Vector3(u.x,0,-u.y))
	wall.basis.y *= .80

func old_house() -> void:
	const EAVE := 28.74
	for item: Array in [[Vector2(311.93,251.15),Vector2(314.88,252.16)],[Vector2(315.26,251.18),Vector2(322.75,253.59)],[Vector2(322.37,254.69),Vector2(326.92,256.21)],[Vector2(327.17,255.60),Vector2(328.25,255.95)]]:
		var here := long_at(item[0])
		var there := long_at(item[1])
		var u := (there-here).normalized()
		var long := here.distance_to(there)
		long_frame(here,u)
		var bays := maxi(1,roundi(long/1.85))
		var w := long/bays
		for i in int(long/.19):
			var x := (i+.5)*long/int(long/.19)
			b(x,26.36,.115+.006*(i%2),.182,1.0,.03,["4#43342a","4#4b3b2f","4#3d2f26"][(i*5)%3])
		for i in bays+1:
			b(clampf(i*w,.06,long-.06),27.4,.15,.12,2.7,.12,"4#3a2c23")
		b(long*.5,26.90,.17,long,.10,.14,"4#3f3026")
		b(long*.5,28.02,.17,long,.13,.14,"4#3a2c23")
		b(long*.5,28.38,.10,long,.60,.05,"2#8f826c")
		for i in bays:
			var x := (i+.5)*w
			b(x,27.45,.10,w-.10,1.04,.04,"2f312f")
			for side: float in [-1.,1.]:
				var at := x+side*(w-.12)*.25
				var out := .145 if side>0. else .118
				b(at,27.14,out,(w-.12)*.5,.40,.024,"b9ae93" if (i+int(side))%3 else "8d846f")
				b(at,27.64,out,(w-.12)*.5,.58,.012,"4c5654")
				for k: float in [-.5,0.,.5]:
					b(at+k*((w-.12)*.5-.03),27.45,out+.014,.035,1.0,.02,"4#4a392d")
				for y: float in [26.96,27.35,27.64,27.94]:
					b(at,y,out+.014,(w-.12)*.5,.032,.018,"4#4a392d")
	# 처마: 지붕 밑면에 댄 널과 서까래, 끝의 홈통
	var from := long_at(Vector2(311.65,250.0))
	var to := long_at(Vector2(328.45,255.41))
	var u := (to-from).normalized()
	var long := from.distance_to(to)
	long_frame(from,u)
	var pitch := wall.basis*Basis(Vector3.RIGHT,.42)
	piece(wall*Vector3(long*.5,EAVE-.125,.29),Vector3(long,.02,.70),"4#4b3a2e",pitch)
	b(long*.5,EAVE,-.62,long,.02,1.30,"4#4b3a2e")
	for i in int(long/.33):
		piece(wall*Vector3((i+.5)*.33,EAVE-.165,.27),Vector3(.05,.07,.74),"4#33271f",pitch)
	pipe_at([Vector3(0,28.50,.70),Vector3(long,28.44,.70)],.045,"6a5a4c")
	wall = Transform3D.IDENTITY

# 붉은 집의 길 쪽 면. 벽은 짙은 세로 널이고 길게 나온 처마가 덮는다. x는 모퉁이에서 남쪽으로
func red_house_porch() -> void:
	const L := 3.45
	const EDGE := 1.40
	b(L*.5,24.9,.03,L,4.1,.06,"3d2a20")
	var n := int(L/.12)
	for i in n:
		plank(wall*Vector3((i+.5)*L/n,24.9,.07),Vector3(L/n-.012,4.1,.022),wall.basis,"64402f","7d5a47",.25)
	# 미닫이창 넉 장과 창틀
	b(.86,24.85,.09,1.40,1.42,.04,"1f1a17")
	for i in 4:
		b(.34+i*.35,24.85,.115,.30,1.26,.012,"5a605c")
		b(.17+i*.35,24.85,.13,.045,1.42,.05,"6b4a38")
	b(1.57,24.85,.13,.045,1.42,.05,"6b4a38")
	for y: float in [24.13,25.58]:
		b(.87,y,.14,1.50,.06,.09,"6b4a38")
	# 접힌 짙은 골판 덧문
	for i in 22:
		b(1.72+i*.062,24.15,.13+.03*(i%2),.056,2.0,.02,["2b2623","3a332e"][i%2])
	b(2.38,25.5,.09,1.36,.55,.03,"2a231f")
	b(2.38,25.2,.12,1.40,.06,.06,"4a2f22")
	b(3.25,24.75,.13,.09,.24,.10,"d8d6cc")
	b(1.70,26.0,.10,.10,.24,.02,"c0953c")
	b(3.12,24.2,.10,.06,.10,.02,"c0953c")
	# 처마: 서까래와 널, 바랜 쇠띠, 앞의 홈통
	var down := Basis(Vector3.RIGHT,.16)
	piece(wall*Vector3(L*.5+.1,26.86,EDGE*.5),Vector3(L+.5,.05,EDGE+.10),"3f2a1f",wall.basis*down)
	piece(wall*Vector3(L*.5+.1,26.93,EDGE*.5),Vector3(L+.54,.035,EDGE+.16),"m#6d5148",wall.basis*down)
	for i in 6:
		bar(Vector3(.05+i*.68,26.90,.02),Vector3(.05+i*.68,26.68,EDGE-.04),.07,"4a3024")
	bar(Vector3(-.15,26.70,EDGE-.10),Vector3(L+.3,26.70,EDGE-.10),.09,"4a3024")
	b(L*.5+.1,26.74,EDGE+.05,L+.54,.17,.02,"m#6d5148")
	piece(wall*Vector3(-.17,26.86,EDGE*.5),Vector3(.02,.20,EDGE+.12),"m#6d5148",wall.basis*down)
	pipe_at([Vector3(-.15,26.62,EDGE+.13),Vector3(L+.35,26.58,EDGE+.13)],.055,"2f2b28")
	pipe_at([Vector3(L+.22,26.55,EDGE+.10),Vector3(L+.22,26.36,EDGE-.05),Vector3(L+.22,25.9,.95),Vector3(L+.22,23.0,.95)],.045,"3a3532")
	# 창 밑 선반에 선 흰 배기통
	pipe_at([Vector3(.60,24.10,.62),Vector3(.60,26.72,.62)],.062,"d3d1c8")

# 창 밑으로 길까지 나온 함석 덮은 선반과 접이식 쇠살문, 시멘트 마당
func red_house_yard() -> void:
	var rim := [Vector2(307.78,245.62),Vector2(306.60,245.22),Vector2(306.28,244.80),Vector2(306.18,244.05),Vector2(307.98,244.45)]
	prism([Vector2(305.08,238.05),Vector2(305.02,241.5),Vector2(304.95,243.3),Vector2(305.75,244.2),Vector2(306.6,245.2),Vector2(307.9,245.6),Vector2(307.1,238.4)],21.8,22.98,"s#77746d")
	prism(rim,22.7,24.02,"3b261c")
	# 눌러 둔 옛 이층 위를 덮는 바랜 함석지붕
	prism([Vector2(307.72,245.90),Vector2(313.72,247.32),Vector2(314.55,243.75),Vector2(308.50,242.36)],26.93,27.02,"m#6d5148")
	prism(rim.map(func(p: Vector2) -> Vector2: return p+(p-Vector2(307.2,244.8))*.03),24.02,24.10,"m#5a5356")
	for k in 3:
		var a: Vector2 = rim[k]
		var c: Vector2 = rim[k+1]
		var turn := turn_of(a,c)
		var long := a.distance_to(c)
		var n := maxi(1,int(long/.12))
		for i in n:
			var p := a.lerp(c,(i+.5)/n)
			plank(Vector3(p.x,23.36,-p.y),Vector3(long/n-.010,1.32,.03),turn,"6a4433","86604c",.3)
	# 널집이 앞으로 나온 만큼의 옆벽
	var near := Vector2(306.86,242.44)
	var far := Vector2(308.42,242.79)
	for i in 13:
		var p := near.lerp(far,(i+.5)/13.)
		plank(Vector3(p.x,24.7,-p.y),Vector3(.112,3.7,.024),turn_of(near,far),"64402f","7d5a47",.25)
	# 접이식 쇠살문. 끝마다 흰 마개가 있다.
	var from := Vector2(306.12,243.95)
	var to := Vector2(304.92,243.08)
	for i in 12:
		var p := from.lerp(to,i/11.)+Vector2(.045*(i%2),-.045*(i%2))
		var foot := Vector3(p.x,23.0,-p.y)
		gear.pipe([foot,foot+Vector3.UP*1.12],.013,"5c463c",false)
		piece(foot+Vector3.UP*1.13,Vector3(.05,.05,.05),"c9c7be",turn_of(from,to))
		if i<11:
			var q := from.lerp(to,(i+1)/11.)
			gear.pipe([foot+Vector3.UP*.18,Vector3(q.x,23.95,-q.y)],.009,"5c463c",false)
			gear.pipe([foot+Vector3.UP*.95,Vector3(q.x,23.18,-q.y)],.009,"5c463c",false)

# 구운 땅이 길 쪽으로 불룩해 텃밭 흙을 그 위에 얹는다. 줄은 x 315.3부터 .9m 마다, 칸은 길가에서 안쪽으로 SOIL_IN(m).
const SOIL_IN := [.2,.4,.6,.8,1.,1.3,1.6,2.,2.5,3.]
const SOIL_HIGH := [[23.47,23.25,23.02,22.79,22.58,22.37,22.28,22.17,22.10,22.08],[23.25,23.13,22.98,22.80,22.62,22.35,22.25,22.15,22.05,22.03],[22.92,22.79,22.65,22.53,22.45,22.33,22.20,22.12,22.06,22.03],[22.76,22.64,22.53,22.41,22.30,22.21,22.17,22.10,22.08,22.06],[22.75,22.57,22.48,22.41,22.34,22.23,22.17,22.13,22.08,22.08],[22.81,22.70,22.56,22.47,22.41,22.31,22.22,22.16,22.09,22.07],[22.85,22.78,22.69,22.60,22.53,22.43,22.34,22.23,22.15,22.07]]

func soil_y(x: float,z: float) -> float:
	var deep := along(TURN_SOUTH,x)-z
	var high := 0.
	var row := clampf((x-315.3)/.9,0.,5.999)
	var part := row-int(row)
	for k in 2:
		var line: Array = SOIL_HIGH[int(row)+k]
		var y: float = line[0]
		for i in SOIL_IN.size()-1:
			if deep>SOIL_IN[i]:
				y = lerpf(line[i],line[i+1],clampf((deep-SOIL_IN[i])/(SOIL_IN[i+1]-SOIL_IN[i]),0.,1.))
		high += y*(part if k else 1.-part)
	# 호미질한 흙이라 바닥이 고르지 않다.
	var lump := .5+.25*sin(x*5.3+z*2.1)+.25*sin(z*6.7-x*3.9)
	var clod := .5+.5*sin(x*23.+sin(z*17.)*1.7)*sin(z*21.+sin(x*13.)*1.9)
	return maxf(high+.03,22.108)+lump*.028+clod*.012

func garden_soil() -> void:
	const ACROSS := 110
	const DOWN := 118
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in DOWN+1:
		for i in ACROSS+1:
			var v := float(j)/DOWN
			var x := lerpf(lerpf(313.62,314.85,v),321.6,float(i)/ACROSS)
			var z := lerpf(along(TURN_SOUTH,x)-.22,241.9,v)
			# 젖은 자리는 짙고 마른 자리는 옅다.
			var damp := .5+.3*sin(x*1.7+sin(z*1.3)*1.4)+.2*sin(z*3.1+x*2.3)
			var tone := lerpf(.62,1.,clampf(damp,0.,1.))*(.88+.12*dice.randf())
			# 밭이랑을 뺀 마당에는 이끼와 짧은 풀이 앉아 푸르스름하다.
			var green := .55*smoothstep(247.6,246.4,z)*smoothstep(321.,319.6,x)*(.6+.4*sin(x*2.1+z*1.3))
			tool.set_color(Color(tone,tone*.985,tone*.96).lerp(Color(tone*.80,tone*.98,tone*.62),green))
			tool.set_uv(Vector2(x,z))
			# 붉은 집 옆구리는 구운 땅이 더 높아 흙을 조금 돋운다.
			tool.add_vertex(Vector3(x,soil_y(x,z)+.10*smoothstep(315.4,314.4,x),-z))
	for j in DOWN:
		for i in ACROSS:
			var k := j*(ACROSS+1)+i
			for n: int in [k,k+1,k+ACROSS+1,k+1,k+ACROSS+2,k+ACROSS+1]:
				tool.add_index(n)
	tool.generate_normals()
	tool.generate_tangents()
	var skin := gen("p_soil_weedy",1.3,true)
	skin.albedo_color = Color(.92,.95,1.)
	skin.vertex_color_use_as_albedo = true
	skin.normal_scale = 1.6
	if HareScans.ready(["mud_rocks"]):
		skin.normal_texture = HareScans.picture("mud_rocks","NormalGL")
	var node := MeshInstance3D.new()
	node.name = "GardenSoil"
	node.mesh = tool.commit()
	node.material_override = skin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	# 마른 풀잎과 어린 잡초
	for k in 420:
		var x := dice.randf_range(315.5,321.4)
		var z := along(TURN_SOUTH,x)-dice.randf_range(.3,7.4)
		if z<242.:
			continue
		var dry := k%3>0
		card(Vector3(x,soil_y(x,z)+(.006 if dry else .025),-z),Vector3(.012 if dry else .02,.07 if dry else .06,.004),["66793f","9a8a62","7f6f4c"][k%3],Basis.from_euler(Vector3(-PI*.5+dice.randf_range(-.2,.2) if dry else dice.randf_range(-.6,.6),dice.randf()*TAU,0)))

# 말뚝 넷에 걸쳐 축 늘어진 초록 그물. 서쪽 자락은 아래로 흘러내린다.
func garden_net() -> void:
	const ACROSS := 26
	const DOWN := 16
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in DOWN+1:
		for i in ACROSS+1:
			var u := float(i)/ACROSS
			var v := float(j)/DOWN
			# 앞의 네 칸은 말뚝 너머로 드리운 자락이다.
			var over := maxf(0.,.16-u)/.16
			var t := maxf(0.,(u-.16)/.84)
			var sag := .20*sin(PI*t)*(.55+.45*sin(PI*v))+.05*sin(v*13.+u*5.)*(1.-over)*sin(PI*t)
			tool.set_uv(Vector2(u*2.1,v*1.2))
			tool.add_vertex(Vector3(318.58+1.75*t-.05*over+.03*over*sin(v*17.),23.28-sag-over*(.42+.14*sin(v*9.+1.)),-244.58-1.14*v))
	for j in DOWN:
		for i in ACROSS:
			var q := j*(ACROSS+1)+i
			for n: int in [q,q+1,q+ACROSS+1,q+1,q+ACROSS+2,q+ACROSS+1]:
				tool.add_index(n)
	tool.generate_normals()
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_disabled;
void fragment() {
	// 그물코는 2 cm다. 멀면 평균만 남긴다.
	vec2 cell = UV/.02;
	vec2 px = fwidth(cell);
	vec2 near_line = smoothstep(vec2(.36)-px,vec2(.36)+px,abs(fract(cell)-.5));
	float knit = mix(max(near_line.x,near_line.y),.5,smoothstep(.25,.8,max(px.x,px.y)));
	ALBEDO = vec3(.035,.36,.235);
	ROUGHNESS = .75;
	ALPHA = mix(.18,.92,knit);
}
"""
	var skin := ShaderMaterial.new()
	skin.shader = shader
	var node := MeshInstance3D.new()
	node.name = "GardenNet"
	node.mesh = tool.commit()
	node.material_override = skin
	add_child(node)

# 벽에 기대 감아 둔 굵은 호스
func hose_coil(at: Vector3) -> void:
	var tool := SurfaceTool.new()
	for i in 6:
		var ring := TorusMesh.new()
		ring.inner_radius = .150+.008*(i%2)
		ring.outer_radius = .196+.008*(i%2)
		ring.rings = 28
		ring.ring_segments = 8
		var lean := Basis(Vector3.UP,.7)*Basis(Vector3.RIGHT,1.15+.03*sin(i*2.1))
		tool.append_from(ring,0,Transform3D(lean,at+lean.y*(i*.036)+Vector3(.006*sin(i*3.),0,0)))
	var node := MeshInstance3D.new()
	node.name = "GardenHose"
	node.mesh = tool.commit()
	node.material_override = part_material("c4b99c")
	add_child(node)

# 밟혀 성긴 마당 풀. 볕이 드는 가운데에 이끼 섞인 짧은 풀이 군데군데 남았다.
func turf() -> void:
	var tuft := SurfaceTool.new()
	tuft.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var turn := Basis(Vector3.UP,i*2.4)
		var root := turn*Vector3(.004+.0035*i,0,0)
		var tip := root+turn*Vector3(.020+.004*(i%4),.022+.009*(i%3),0)
		var side := turn*Vector3(0,0,.0032)
		for v: Vector3 in [root-side,root+side,tip]:
			tuft.set_normal(Vector3.UP)
			tuft.add_vertex(v)
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.roughness = .9
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var spots: Array[Transform3D] = []
	var noise := FastNoiseLite.new()
	noise.seed = 35
	noise.frequency = .55
	for k in 9000:
		var x := dice.randf_range(315.3,320.4)
		var z := dice.randf_range(242.1,247.6)
		if z>along(TURN_SOUTH,x)-.5 or noise.get_noise_2d(x,z)+dice.randf_range(-.35,.35)<-.08:
			continue
		spots.append(Transform3D(Basis(Vector3.UP,dice.randf()*TAU).scaled(Vector3.ONE*dice.randf_range(.7,1.5)),Vector3(x,soil_y(x,z)-.002,-z)))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = tuft.commit()
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i,spots[i])
		many.set_instance_color(i,Color(["4c5832","595f3a","6b6846","424f2c"][i%4] as String))
	var node := MultiMeshInstance3D.new()
	node.name = "GardenTurf"
	node.multimesh = many
	node.material_override = skin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 28.
	add_child(node)

# 골목보다 낮은 텃밭. 말뚝에 줄을 매고 화분과 초록 그물을 두었다.
func kitchen_garden() -> void:
	prism([Vector2(313.7,247.0),Vector2(314.7,247.95),Vector2(321.7,250.05),Vector2(321.7,241.8),Vector2(315.3,241.8)],20.8,22.10,"s#776a50")
	garden_soil()
	var last := Vector3.ZERO
	for i in 9:
		var x := 314.75+i*.85
		var p := Vector3(x,turn_y(x),-along(TURN_SOUTH,x)+.06)
		piece(p+Vector3.UP*.35,Vector3(.055,.9,.055),["8d8272","7c7263"][i%2],Basis(Vector3.UP,i*.4))
		if i>0:
			for h: float in [.42,.70]:
				span(last+Vector3.UP*h,p+Vector3.UP*h,.012,.012,"c9c4b0")
		last = p
		feet.append(p)
	# 길 가장자리를 받치는 낮은 돌
	for i in 7:
		var x0 := 314.7+i*1.0
		var a := Vector3(x0,22.55,-along(TURN_SOUTH,x0)+.12)
		var c := Vector3(x0+1.0,22.6,-along(TURN_SOUTH,x0+1.0)+.12)
		span(a,c,.30,1.35,"rubble")
	# 사진처럼 한 줄로 이어 놓은 상자 화분 넷. 꽃 없이 어린 푸성귀만 자란다.
	var low := Vector3(317.62,22.10,-246.38)
	var high := Vector3(319.88,22.10,-247.00)
	var turn := Basis(Vector3.UP,atan2(-(high.z-low.z),high.x-low.x))
	for i in 4:
		var mid := low.lerp(high,(i+.5)/4.)+turn.z*dice.randf_range(-.03,.03)
		var tone: String = ["8a745c","96805f","b5616b","3f8d80"][i]
		for side: float in [-1.,1.]:
			piece(mid+turn*Vector3(0,.10,side*.105),Vector3(.55,.20,.018),tone,turn)
			piece(mid+turn*Vector3(side*.268,.10,0),Vector3(.018,.20,.20),tone,turn)
			piece(mid+turn*Vector3(0,.195,side*.115),Vector3(.58,.022,.026),tone,turn)
		piece(mid+Vector3(0,.085,0),Vector3(.53,.16,.20),"s#4a3d2e",turn)
		for k in 34:
			var root := mid+turn*Vector3((floorf(k/9.)-1.4)*.15+dice.randf_range(-.03,.03),.19,dice.randf_range(-.05,.05))
			card(root,Vector3(.028,dice.randf_range(.05,.11),.004),["5f8a3c","77a04a","4d7434"][k%3],Basis.from_euler(Vector3(dice.randf_range(-.9,.9),dice.randf()*TAU,0)))
	# N034 사진에 보이는 국화. 막대에 묶은 노란 꽃과 흰 꽃, 밑에 낮게 핀 연분홍과 주황.
	var mums := {}
	# [x, z, 종류, 크기]
	for q: Array in [[319.72,248.50,0,1.06],[319.40,248.50,0,.88],[320.05,248.55,5,1.],[319.86,248.74,5,.82],[319.42,248.15,2,1.],[318.62,247.88,3,1.],[318.25,247.72,3,.80],[317.05,247.32,4,1.],[316.72,247.20,3,.72],[316.10,247.10,1,1.]]:
		if not mums.has(q[2]):
			mums[q[2]] = []
		mums[q[2]].append(Transform3D(Basis(Vector3.UP,q[0]*2.7).scaled(Vector3.ONE*q[3]),Vector3(q[0],soil_y(q[0],q[1])-.02,-q[1])))
	for look: int in mums:
		HareFlowers.stand(self,"garden",mums[look],look,45.,5.,14.)
	# 그물을 걸친 말뚝
	for i in 2:
		for k in 2:
			piece(Vector3(318.6+i*1.7,22.7,-244.6-k*1.1),Vector3(.04,1.2,.04),"9a8b6a")
	garden_net()
	hose_coil(Vector3(316.0,22.34,-245.75))
	var shrubs: Array[Transform3D] = []
	for q: Array in [[321.15,247.7,.42],[321.25,246.6,.50],[321.2,245.4,.38],[321.1,248.6,.34],[320.6,249.0,.30]]:
		shrubs.append(Transform3D(Basis(Vector3.UP,q[0]*5.+q[1]*3.).scaled(Vector3.ONE*q[2]),Vector3(q[0],soil_y(q[0],q[1])-.03,-q[1])))
	HareBrush.scatter(self,"round",shrubs,40.,8.)
	turf()
	gear.put("watering_can",Transform3D(Basis(Vector3.UP,1.1),Vector3(320.55,22.12,-247.15)),"3f8f6a")
	for q: Vector2 in [Vector2(320.35,-246.75),Vector2(320.75,-246.2)]:
		gear.put("bucket",Transform3D(Basis.IDENTITY.scaled(Vector3(1.15,.62,1.15)),Vector3(q.x,22.12,q.y)),"3a9c78")
	gear.put("bucket",Transform3D(Basis.IDENTITY,Vector3(320.15,22.12,-247.45)),"4a86b4")

# 전봇대(GateLane.gd)에 단 볼록거울과 글 없는 돌기둥, 담에 붙인 붉은 널
func corner_mirror() -> void:
	var at_pole := Vector3(305.20,25.95,-246.78)
	var turn := Basis(Vector3.UP,-.30)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("9fb3bd")
	glass.metallic = .9
	glass.roughness = .12
	var dome := SphereMesh.new()
	dome.radius = .37
	dome.height = .22
	dome.is_hemisphere = false
	var node := MeshInstance3D.new()
	node.name = "CornerMirror"
	node.mesh = dome
	node.material_override = glass
	node.transform = Transform3D(turn*Basis(Vector3.RIGHT,PI*.5),at_pole+turn.z*.30)
	add_child(node)
	var rim := TorusMesh.new()
	rim.inner_radius = .355
	rim.outer_radius = .415
	rim.material = part_material("3c332d")
	var ring := MeshInstance3D.new()
	ring.name = "CornerMirrorRim"
	ring.mesh = rim
	ring.transform = Transform3D(turn*Basis(Vector3.RIGHT,PI*.5),at_pole+turn.z*.30)
	add_child(ring)
	pole_band(Vector3(305.20,24.00,-246.78),.128)
	# 전봇대에 단 갓 가로등(N037)
	var bulb := Vector3(305.50,28.46,-246.62)
	gear.pipe([Vector3(305.27,27.45,-246.76),Vector3(305.30,27.75,-246.74),bulb+Vector3(.02,-.45,.0),bulb+Vector3(0,-.10,0)],.026,"4b4640")
	lamp_shade(Vector3.ZERO)
	var shade := get_child(get_child_count()-1) as MeshInstance3D
	shade.transform = Transform3D(Basis.from_scale(Vector3(1.5,1.2,1.5)),bulb)
	((shade.material_override if shade.material_override else shade.mesh.surface_get_material(0)) as StandardMaterial3D).albedo_color = Color("a3968a")
	tube(tubes,bulb-Vector3(0,.20,0),.05,.11,"efe6c8")
	HareLamps.mark(self,bulb-Vector3(0,.22,0),Vector3(.14,.13,.14))
	# 석축 위 울타리에 매단 녹슨 둥근 판(N036)
	var plate := CylinderMesh.new()
	plate.top_radius = .15
	plate.bottom_radius = .15
	plate.height = .02
	plate.material = part_material("5a3226")
	var round_plate := MeshInstance3D.new()
	round_plate.name = "CornerRoundPlate"
	round_plate.mesh = plate
	round_plate.transform = Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(307.6,turn_y(307.6)+2.02,-along(TURN_NORTH,307.6)+.16))
	add_child(round_plate)
	piece(Vector3(305.68,23.55,-247.05),Vector3(.19,.95,.19),"s#8f8b80",Basis(Vector3.UP,.5))
	piece(Vector3(305.68,24.06,-247.05),Vector3(.12,.07,.12),"s#99958a",Basis(Vector3.UP,.5))
	feet.append(Vector3(305.62,23.1,-247.0))
	# 모퉁이 블록담에 붙인 글씨 없는 붉은 널과, 그 밑 석축에 기대 세운 시멘트 덮개(N036)
	var near := Vector2(302.85,245.3)
	var far := nook_at(-.76,.0)
	var out := (far-near).normalized()
	out = Vector2(out.y,-out.x)
	var on := near.lerp(far,.50)+Vector2(-.03,-.02)+out*.03
	var facing := turn_of(near,far)
	piece(Vector3(on.x,25.60,-on.y),Vector3(1.02,.52,.022),"7a3a2a",facing)
	var head := Vector3(on.x+out.x*.12,25.05,-on.y-out.y*.12)
	var heel := Vector3(on.x+out.x*.36,23.00,-on.y-out.y*.36)
	var rise := (head-heel).normalized()
	var across := facing.x.normalized()
	var stand := Basis(across,rise,across.cross(rise))
	piece((head+heel)*.5,Vector3(.27,head.distance_to(heel),.16),"s#b9bdbe",stand)
	piece((head+heel)*.5-across*.16,Vector3(.06,head.distance_to(heel)-.06,.10),"s#abafb0",stand)
