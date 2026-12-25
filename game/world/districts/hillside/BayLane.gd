extends "res://world/buildings/Structure.gd"
## 해협 계단 위 갈림길부터 염색집까지. x는 내리막 거리, +z는 바다 쪽.
const CarvedWall := preload("res://world/districts/east/CarvedWall.gd")
const F6 := preload("res://world/districts/hillside/F6Section.gd")
const BRICK_START := F6.ORIGIN
const BRICK_END := Vector3(107.29,30.22,-74.17)
const POLE := Vector3(4.57,30.08,-1.41)
const RUN := Vector3(11.34,0,-12.75)
const LEVELS := [29.13,29.12,29.11,29.08,29.05,28.99,28.90,28.78,28.65,28.50,28.34,28.18,28.02,27.85,27.68,27.50,27.32,27.15]
const PAINT := "819792"
const IRON := "444d4c"

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"old_wood":["493c31","584436","68503d","453d35","514d48","494743","514139","473934","473f39","53473d","694327","704e31","4c4036","443a35","695344","55453b","503d35"],
	"cement":["6a655d","58483d","827f76","857970","554f49","595451","665e55","5d5b54","918e85"],
	"plaster":["d0cfcc"],
	"painted":["b5b2a4","9a9995","444d4c","939699","85888a","747c83","808991","794c3c"],
	"brick":["7b4c3e"],
	"pane":["495d68","354044"]}

func grade(x: float) -> float:
	var t := x*(LEVELS.size()-1)/RUN.length()
	var i := clampi(floori(t),0,LEVELS.size()-2)
	return lerpf(LEVELS[i],LEVELS[i+1],t-i)

var finish: Callable
var verge_leaves := PackedVector3Array()

static func brick_texture(channel: String) -> Texture2D:
	return HarePictures.gen("p_tw_brick_english",channel)

# B2353 비탈의 마름모 줄눈. 두껍게 덧바른 회색 모르타르와 마모된 모서리.
func diamond_bank() -> Material:
	var mat := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
varying vec2 face;
void vertex(){
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	face = vec2(dot(p.xz,vec2(.8,-.6)),p.y);
}
float hash21(vec2 q){
	vec3 p = fract(q.xyx*vec3(.1031,.103,.0973));
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float grain(vec2 p){
	vec2 i=floor(p), f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),mix(hash21(i+vec2(0.,1.)),hash21(i+1.),f.x),f.y);
}
void fragment(){
	vec2 p=face;
	float fleck=grain(p*75.)-.5;
	float grit=grain(p*295.)-.5;
	float rough=grain(p*22.)-.5;
	vec2 warp=vec2(grain(p*3.7),grain(p*4.1+9.));
	vec2 q=p+vec2(.105,.084)*(vec2(grain(p*1.7+3.),grain(p*1.32-3.))-.5);
	vec2 uv=vec2(q.x+q.y,q.x-q.y)/.341 + .083*rough + .032*fleck + .21*warp;
	float repair=1.-smoothstep(132.85,133.64,p.x+.38*grain(p*3.));
	vec2 d=abs(fract(uv)-.5);
	float edge=.5-max(d.x,d.y)-.2*max(0.,d.x+d.y-.84);
	float seam=.014+.034*grain(p*2.)+.037*rough+.062*repair;
	float a=max(.009,fwidth(uv.x)*.45);
	float body=smoothstep(seam-a,seam+a,edge);
	vec3 rock=mix(vec3(.041,.045,.051),vec3(.106,.106,.117),hash21(floor(uv)));
	rock+=vec3(.035,.014,.002)*smoothstep(.68,.93,hash21(floor(uv)+31.));
	vec3 mortar=vec3(.32,.34,.37)*(.29+.82*grain(p*1.4)+.39*rough+.32*fleck);
	ALBEDO=mix(mortar*(.32+.82*repair),rock*(.69+.31*smoothstep(.04,.135,edge)),body)*(.92+.42*rough+.62*fleck+.43*grit+.27*grain(p*6.));
	ROUGHNESS=.94;
}
"""
	mat.shader=shader
	return mat

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint=="diamond_bank":
		return diamond_bank()
	if tint in ["west_block","bend_plaster"] or tint.begins_with("west_wood_"):
		var masonry := finish.call("938e80") as ShaderMaterial
		if not masonry:
			return finish.call("817e74")
		var shaded := masonry.duplicate() as ShaderMaterial
		if tint=="bend_plaster":
			shaded.set_shader_parameter("surface_type",1)
			shaded.set_shader_parameter("site_a",Vector3(82.,32.35,-71.))
			shaded.set_shader_parameter("paint",Color("656977"))
		elif tint=="west_block":
			shaded.set_shader_parameter("paint",Color("ab9a87"))
		else:
			shaded.set_shader_parameter("surface_type",2)
			shaded.set_shader_parameter("paint",Color(tint.trim_prefix("west_wood_")))
		return shaded
	if tint in ["east_bank","garden_bank","bend_bank","shaded_bank"]:
		var stone := finish.call("ridge_stone") as ShaderMaterial
		if stone:
			var wall := stone.duplicate() as ShaderMaterial
			wall.set_shader_parameter("garden_bank" if tint in ["bend_bank","shaded_bank"] else tint,true)
			if tint in ["bend_bank","shaded_bank"]:
				wall.set_shader_parameter("bend_bank",true)
			if tint=="shaded_bank":
				wall.set_shader_parameter("rock_tint",Vector3(.24,.24,.32))
			return wall
		return finish.call("938e80")
	if tint=="zinc" or tint=="zinc_fold":
		var sheet := ShaderMaterial.new()
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
uniform vec3 paint : source_color;
varying float across;
varying float depth;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	across=p.x;
	depth=(.5-VERTEX.y)*length(MODEL_MATRIX[1].xyz);
}
float hash(vec2 p){return fract(sin(dot(p,vec2(13.173,71.83)))*1471.5);}
float grain(vec2 p){
	vec2 i=floor(p), f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec2 uv=vec2(across-80.,depth);
	float grit=grain(uv*330.);
	float streak=grain(uv*vec2(104.,6.));
	float fall=.001+.061*pow(streak,7.)+.01*(grit-.5);
	float rust=1.-smoothstep(.0,.005,depth-fall);
	ALBEDO=mix(paint*(.76+.21*streak+.22*grit),vec3(.19,.06,.024)*(.56+grit),rust*.74);
	ROUGHNESS=.81;
}
"""
		sheet.shader = shader
		sheet.set_shader_parameter("paint",Color("9dabb4" if tint=="zinc" else "95a4af"))
		return sheet
	if tint=="brick":
		return brick_finish(tint)
	return finish.call(tint)

static func brick_finish(tint: String) -> Material:
	var brick := StandardMaterial3D.new()
	brick.albedo_texture = brick_texture("Color")
	brick.normal_texture = brick_texture("NormalGL")
	brick.normal_enabled = true
	brick.uv1_triplanar = true
	brick.uv1_world_triplanar = true
	brick.uv1_scale = Vector3.ONE*(.82 if tint=="rose_tile" else .47)
	brick.albedo_color = Color("a96d6a" if tint=="rose_tile" else "c29378")
	brick.roughness = .89
	return brick

func build(beds: Array, material_for: Callable, ground: Callable) -> Array[PackedVector3Array]:
	finish = material_for
	name = "BayLane"
	position = Vector3(118.54,0,-84.34)
	var axis := RUN.normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	# 처마 밑 측구. 도로와 벽 사이가 넓어지는 만큼 뒷턱을 넓힌다.
	for i in range(1,10):
		var a := maxf(1.12,i*RUN.length()/17.)
		var b := minf(9.72,(i+1)*RUN.length()/17.)
		var p := Vector3(a,grade(a),1.53)
		var q := Vector3(b,grade(b),1.53)
		span(p+Vector3(0,-.053,-.12),q+Vector3(0,-.053,-.12),.087,.15,"918e85")
		span(p,q,.16,.016,"343737")
		var w := .17+.03*b
		var offset := Vector3(0,-.041,.08+w/2)
		span(p+offset,q+offset,w,.153,"827f76")
	for x: float in [1.5,4.96,9.29]:
		for j in 12:
			var u := x+j*.041
			piece(Vector3(u,grade(u)+.017,1.53),Vector3(.019,.019,.186),IRON)
	# 염색집 앞 배수로와 이어지는 짧은 콘크리트 턱. 양끝 기둥도 같은 선을 쓴다.
	var edge := PackedVector3Array()
	var pipes := {}
	var prev := Vector3.ZERO
	for x: float in [9.54,10.49,11.44]:
		var foot := Vector3(x,grade(x),1.439)
		edge.append(to_global(foot))
		if not prev.is_zero_approx():
			span(prev-Vector3.UP*.24,foot-Vector3.UP*.24,.224,.63,"827f76")
		prev = foot
	# 밭 위 담 바로 뒤로 보이는 가는 인입주. 발은 석축 안쪽에 둔다.
	var mast := Vector3(113.79,29.76,-79.92)
	tube(pipes,to_local(mast+Vector3.UP*3.8),.062,7.6,"716c65")
	for h: float in [5.42,6.84,7.28]:
		piece(to_local(mast+Vector3.UP*h),Vector3(.84,.044,.06),IRON)
	# 경사로 끝 난간의 바깥쪽에 회색 함석을 덧대 통로 폭과 기존 기둥은 유지한다.
	for i in 2:
		var x := 10.015+.95*i
		var panel := Vector3(x,grade(x)+.627,1.49)
		piece(panel,Vector3(.953,1.219,.038),"8794a0")
		for j in 19:
			piece(panel+Vector3((j-9)*.05,0,-.023),Vector3(.017,1.206,.017),"909da9")
	# N255의 담 끝 실외기와 관은 길 바깥쪽으로 물린다.
	var gear := HareStreetProps.new()
	add_child(gear)
	gear.put("ac_round",Transform3D(Basis.from_scale(Vector3(1.10,1.14,1.3)),Vector3(8.85,30.74,-.30)),"dcdacd")
	gear.finish()
	for h: float in [28.85,29.94,30.57]:
		tube(pipes,Vector3(8.472,h,-.036),.048,.043,IRON)
		piece(Vector3(8.472,h,-.087),Vector3(.029,.037,.11),IRON)
	for x: float in [8.53,9.21]:
		piece(Vector3(x,30.70,-.20),Vector3(.087,.07,.503),IRON)
	tube(pipes,Vector3(8.472,29.792,-.036),.042,2.79,"787977")
	span(Vector3(8.472,31.17,-.036),Vector3(8.68,31.17,-.255),.069,.069,IRON)
	var wall := terrace(beds)
	var west := west_bank(beds)
	var bend := brick_bend(beds,pipes,ground)
	var borders := shaded_turn(beds,ground)
	var alley := stone_alley(beds,ground)
	finish_tubes(pipes)
	finish_parts()
	return [edge,wall,west,bend,borders[0],borders[1],alley[0],alley[1]]

func terrace(beds: Array) -> PackedVector3Array:
	# 갈림길에서 염색집까지 돌담 위로 바람구멍이 난 블록담이 이어진다.
	const FACE := -.08
	const BACK := -1.72
	const START := -2.3
	const END := 10.65
	const PARAPET := 7.85
	var middle := (START+END)*.5
	piece(Vector3(middle,29.31,(FACE+BACK)*.5),Vector3(END-START,2.6,FACE-BACK),"diamond_bank")
	# 계단 옆면에서 시작해 모퉁이를 돌아 나온다(N271).
	var foot: Array = []
	for z: float in [-3.7,-1.9]:
		foot.append([to_global(Vector3(START,0,z)),grade(START)-.25,30.645])
	piece(Vector3(START+.36,29.31,-2.70),Vector3(.70,2.6,2.0),"diamond_bank")
	for i in 8:
		var x := lerpf(START,8.25,i/7.)
		foot.append([to_global(Vector3(x,0,FACE+.012)),grade(x)-.25,30.645])
	# 마름모 돌 위에 네모난 큰 돌 한 켜가 얹힌다(N267 H315).
	carve(foot,0.,2353,"TerraceStones",Callable(),[],[],true)
	# 검은 판벽 집 밑의 담은 줄눈이 밝고, 계단 모퉁이까지 휘어 이어진다(N255 N249).
	var turn := [Vector2(8.25,FACE),Vector2(9.4,FACE),Vector2(10.65,FACE),Vector2(12.,-.26),Vector2(13.4,-.64),Vector2(14.8,-.90),Vector2(16.2,-1.20)]
	var next: Array = []
	for p: Vector2 in turn:
		next.append([to_global(Vector3(p.x,0,p.y+.012)),grade(p.x)-.35,30.645])
	carve(next,0.,2354,"TerraceTurn",func(_p: Vector2) -> float: return .8,[],[],true)
	for i in range(2,turn.size()-1):
		var p: Vector2 = turn[i]
		var q: Vector2 = turn[i+1]
		var way := Vector3(q.x-p.x,0,q.y-p.y).normalized()
		var axes := Basis(way,Vector3.UP,way.cross(Vector3.UP))
		piece(Vector3((p.x+q.x)*.5,28.72,(p.y+q.y)*.5)-axes.z*.62,Vector3(p.distance_to(q)+.1,3.78,1.1),"diamond_bank",axes)
	var boundary := PackedVector3Array()
	# 양 끝의 돌담 두께도 막는다.
	for z: float in [-3.7,-1.9]:
		boundary.append(to_global(Vector3(START,grade(START),z)))
	for i in 9:
		var x := lerpf(START,END,i/8.)
		boundary.append(to_global(Vector3(x,grade(x),FACE)))
	for i in range(3,turn.size()):
		boundary.append(to_global(Vector3(turn[i].x,grade(turn[i].x),turn[i].y)))
	boundary.append_array(stair_corner(beds))
	# 이음새 너머로 하늘이 새지 않도록 줄눈을 블록 면보다 안쪽에 둔다.
	piece(Vector3((START+PARAPET)*.5,30.89,FACE-.146),Vector3(PARAPET-START-.02,.48,.125),"5a5a5b")
	piece(Vector3(START+.146,30.89,-1.85),Vector3(.125,.48,3.4),"5a5a5b")
	# 앞면 가운데가 도드라진 블록. 켜와 블록 사이의 줄눈은 물러나 있고 맨 위 켜는 하나 걸러 비운다(N267 H315).
	const BLOCK := "737375"
	for side: Array in [[Vector3(START,0,FACE),Basis.IDENTITY,PARAPET-START],[Vector3(START,0,-3.55),Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT),3.55+FACE]]:
		var base: Vector3 = side[0]
		var axes: Basis = side[1]
		var long: float = side[2]
		for row in 5:
			var shift := .2*(row%2)
			for i in ceili(long/.4)+1:
				var x0 := maxf(0.,i*.4-shift)
				var x1 := minf(long,(i+1)*.4-shift)
				if row==3:
					x1 -= .11
				if x1-x0<.05:
					continue
				var mid := base+axes*Vector3((x0+x1)*.5,0,-.119)+Vector3.UP*(30.73+row*.16)
				piece(mid,Vector3(x1-x0-.012,.150,.15),"626264",axes)
				piece(mid+axes.z*.078,Vector3(x1-x0-.05,.114,.02),BLOCK,axes)
	# 계단 모퉁이를 타고 내려오는 회색 홈통
	var spout := {}
	tube(spout,Vector3(START-.07,29.85,FACE-.16),.045,1.7,"787977")
	tube(spout,Vector3(START-.07,30.70,FACE-.42),.045,.54,"787977",0.,PI/2)
	finish_tubes(spout)
	for x: float in [1.73,2.04,4.79,7.86,8.02,8.32,9.21]:
		var p := to_global(Vector3(x,grade(x)-.036,FACE+.043))
		beds.append(["fern",p.x,p.y,p.z,.39+.13*sin(x*3.),x*4.])

	# 담 밑에서 자란 꽃덤불(N267 H000).
	for j in 5:
		var x := 5.3+.21*j
		var p := to_global(Vector3(x,grade(x)-.05+.14*(j%2),FACE+.12))
		beds.append(["ajisai" if j%2==0 else "shrub",p.x,p.y,p.z,.36+.09*sin(j*2.3),j*1.9])
	# 담 모퉁이 위의 벽돌 화단. 담쟁이와 관목이 담 앞으로 넘어온다(N249 N243).
	for row in 4:
		for j in 6:
			piece(Vector3(14.93+.215*j+.1*(row%2),30.69+.072*row,-1.36-.066*j),Vector3(.205,.062,.1),"7b4c3e",Basis(Vector3.UP,.30))
	for j in 9:
		var p := to_global(Vector3(14.75+.17*j,30.72-.16*(j%3),-1.22-.054*j+.12*(j%2)))
		beds.append(["fern" if j%3==2 else "shrub",p.x,p.y,p.z,.34+.10*cos(j*2.1),j*1.7])
	return boundary

## 돌담이 모퉁이를 지나 계단 아래 굽이를 감싸고, 안쪽 면은 위 계단을 따라 오른다(N249 N243). 난간이 없는 대신 담이 막는다.
func stair_corner(beds: Array) -> PackedVector3Array:
	const TOP := 30.645
	var out := Vector3(.571,0,.821)
	var line := [Vector3(128.17,0,-97.42),Vector3(129.14,0,-98.10),Vector3(129.80,0,-98.56),Vector3(130.22,0,-98.85),Vector3(130.52,0,-99.06)]
	var high := [TOP,TOP,TOP,30.05,28.6]
	var front := []
	for i in line.size():
		# 첫 점은 돌담이 끝난 자리 그대로라 틈이 나지 않는다.
		front.append([line[i]+out*.27 if i>0 else Vector3(128.41,0,-97.24),26.7,high[i]])
	carve(front,0.,136,"StairCorner",func(_p: Vector2) -> float: return .8,[],[],true)
	var inner := []
	for i in [3,2,1,0]:
		inner.append([line[i]+out*.03,27.6,high[i]])
	inner.append([Vector3(128.14,0,-97.45),28.6,TOP])
	for p: Vector2 in [Vector2(127.60,98.14),Vector2(126.82,99.12),Vector2(126.07,99.87),Vector2(125.12,100.83),Vector2(124.6,101.35)]:
		inner.append([Vector3(p.x,0,-p.y),28.8,TOP])
	carve(inner,0.,137,"StairInner",func(_p: Vector2) -> float: return .8,[],[],true)
	for i in 3:
		var a: Vector3 = line[i]+out*.10
		var b: Vector3 = line[i+1]+out*.10
		var top: float = minf(high[i],high[i+1])-.03
		var axes := basis.inverse()*Basis((b-a).normalized(),Vector3.UP,(b-a).normalized().cross(Vector3.UP))
		piece(to_local((a+b)*.5+Vector3.UP*(26.7+top)*.5),Vector3(a.distance_to(b)+.02,top-26.7,.20),"6b6966",axes)
	for i in range(4,inner.size()-1):
		var a: Vector3 = inner[i][0]
		var b: Vector3 = inner[i+1][0]
		var way := (b-a).normalized()
		var axes := Basis(way,Vector3.UP,way.cross(Vector3.UP))
		piece(to_local((a+b)*.5-axes.z*.22+Vector3.UP*29.65),Vector3(a.distance_to(b)+.02,1.93,.36),"6b6966",basis.inverse()*axes)
	# 담에 기대 선 잘린 콘크리트 전주(N249 H000)
	var stump := {}
	tube(stump,Vector3(15.30,28.50,-.74),.13,3.3,"6a655d",-.045,-.07)
	finish_tubes(stump,16)
	# 담 위 화단에서 넘어온 덤불
	for j in 9:
		var p := (line[0] as Vector3).lerp(line[2],j/8.)+out*(.20 if j%2 else .05)
		beds.append(["fern" if j%3==1 else "shrub",p.x,TOP-.02-.10*(j%3),p.z,.30+.09*cos(j*2.6),j*1.3])
	var edge := PackedVector3Array()
	for p: Vector3 in [line[0]+out*.27,line[4]+out*.27,line[4]]:
		edge.append(Vector3(p.x,27.2,p.z))
	return edge

# 마름모로 물린 돌 하나하나. rows는 윗선의 [자리, 밑 높이, 윗 높이]이고 길은 가는 방향의 오른쪽이다.
# smear는 줄눈에 회색 모르타르를 덧바른 정도다. 벽면의 (거리, 높이)를 받는다.
# corners에는 모서리 돌을 물릴 끝(0은 앞, 1은 뒤), near에는 그 너머 이웃한 면의 자리를 적는다.
func carve(rows: Array,lean: float,index: int,label: String,smear := Callable(),corners := [],near := [],varied := false) -> void:
	var flat := rows.map(func(r: Array) -> Vector2: return Vector2(r[0].x,-r[0].z))
	var face := CarvedWall.new(flat,rows.map(func(r: Array) -> float: return r[1]),rows.map(func(r: Array) -> float: return r[2]),-1.,lean,index,.38,near.map(func(r: Variant) -> Variant: return Vector2(r[0].x,-r[0].z) if r else null))
	face.tones = ["7b7875","767471","827e79","72716f","807b75","797672","7d7974","87817a","757371","7f7c78","7b7570"]
	face.mud = Color("6b6966")
	face.plaster = Color("72767b")
	face.mortar = 1.
	face.roundness = .32
	face.ragged = .012
	face.chip = .012
	face.sunned = .22
	face.drip = .30
	face.shade = Vector2(.86,1.10)
	face.smear = smear
	face.quoin = Vector3(.42,.80,.48)
	if varied:
		face.loose = Vector2(.30,.27)
		face.diamonds(.33,.009,.030,.30,corners)
	else:
		face.diamonds(.27,.011,.026,.21,corners)
	face.backing()
	var maker := preload("res://world/districts/east/GateStone.gd").new()
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = face.mesh()
	node.material_override = maker.grit_skin(.9,.9,.10,1.1,"step_granite",.85)
	maker.free()
	node.visibility_range_end = 160.
	add_child(node)
	node.global_transform = Transform3D.IDENTITY

# 맞은편 골목은 B2354의 긴 벽을 따라 돌담이 다가왔다가 기와 계단 앞에서 물러난다.
func west_bank(beds: Array) -> PackedVector3Array:
	var axis := Vector3(9.53,0,-8.57).normalized()
	var frame := Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(109.41,0,-72.95))
	var local := global_transform.affine_inverse()*frame
	var edge := PackedVector3Array()
	# N289 철제 계단 맞은편은 전주 옆부터 좁아진다. 기존 석축의 두 끝을 잇는다.
	var inv := frame.affine_inverse()
	var last_post := Vector3.ZERO
	var profile := [inv*Vector3(108.15,30.21,-76.29),Vector3(2.66,30.16,-2.91),
		Vector3(4.12,30.02,-2.53),Vector3(5.57,29.86,-2.07),
		Vector3(9.18,29.5,-2.07),Vector3(10.24,29.4,-3.55)]
	for i in range(1,profile.size()):
		var a: Vector3 = profile[i-1]
		var b: Vector3 = profile[i]
		var count := ceili(a.distance_to(b)/1.1)
		for j in count:
			edge.append(frame*a.lerp(b,float(j)/count))
		var run := Vector3(b.x-a.x,0,b.z-a.z)
		var side := run.normalized().cross(Vector3.UP)
		var axes := local.basis*Basis(run.normalized(),Vector3.UP,side)
		# N289부터 N271까지 윗집의 기단이 골목을 가린다. 양 끝은 계단 쪽으로 접는다.
		# 갓돌과 기단이 같은 경사를 공유하도록 두 끝 높이를 보간한다.
		var heights := [0.,1.67,1.49,1.28,1.08,.88,.78]
		var lift: float = (heights[i]+heights[i+1])*.5
		var fall: float = (heights[i+1]-heights[i])/run.length()
		var rake := Basis(Vector3(1.,fall,0.),Vector3.UP,Vector3.BACK)
		var center := Vector3((a.x+b.x)*.5,30.1+lift*.5,(a.z+b.z)*.5)
		# 길 쪽 발밑은 기존 경계에 맞추고 석축과 윗돌은 집 쪽으로 물린다.
		var lean := Basis(Vector3.RIGHT,Vector3(0,1,-.18),Vector3.BACK)
		var setback := (center.y-(a.y+b.y)*.5)*.18
		var seam := .66 if i==1 else 0.
		# 모서리 돌 뒤의 속채움은 모서리에서 물려 앞으로 비치지 않게 한다.
		var shy: float = {4:.30,5:-.30}.get(i,0.)
		piece(local*(center-side*(.22+setback)-run.normalized()*(seam*.5+shy)),Vector3(run.length()+seam+(-2.*absf(shy) if i>=4 else .095),1.9+lift,.44),"6a655d",axes*lean*rake)
		piece(local*(center-side*(.31+setback+.09*lift)+Vector3.UP*(.958+.5*lift)),Vector3(run.length()+(.18 if i==4 else .118),.035,.244),"69645d",axes*rake)
		if i<=3:
			var top := local*(center-side*(.38+setback+.09*lift)+Vector3.UP*(1.05+.5*lift))
			for j in 7:
				var post := top+axes*rake*Vector3((j/6.-.5)*run.length(),0,0)
				piece(post+Vector3.UP*.269,Vector3(.011,.608,.011),"4d211d",axes)
				if j==0 and i>1:
					for y: float in [.08,.56]:
						span(last_post+Vector3.UP*y,post+Vector3.UP*y,.013,.013,"4d211d")
				last_post = post
			for y: float in [.08,.56]:
				piece(top+Vector3.UP*y,Vector3(run.length()+.018,.013,.013),"4d211d",axes*rake)
		if i==4:
			var fence := local*(center-side*(.38+setback+.09*lift)+Vector3.UP*(.5*lift))
			for y: float in [.08,.56]:
				var start := fence+axes*rake*Vector3(-1.746,1.05+y,0)
				span(last_post+Vector3.UP*y,start,.013,.013,"4d211d")
			for j in 27:
				piece(fence+axes*rake*Vector3((j-13)*.134,1.377,0),Vector3(.010,.732,.010),"4d211d",axes)
			for h: float in [1.117,1.73]:
				piece(fence+Vector3.UP*h,Vector3(3.54,.018,.016),"4d211d",axes*rake)
	# 돌은 하나씩 빚어 석축 앞면에 붙인다. 서쪽은 회색 모르타르를 두껍게 덧발라 돌이 조금만 보인다(N284 H270·H315).
	const TOPS := [1.67,1.49,1.28,1.08,.88,.78]
	var rows: Array = []
	for k in 6:
		var p: Vector3 = profile[k]
		var before := (p-(profile[k-1] as Vector3)).slide(Vector3.UP).normalized() if k>0 else Vector3.ZERO
		var after := ((profile[k+1] as Vector3)-p).slide(Vector3.UP).normalized() if k<5 else Vector3.ZERO
		if k==0:
			before = after
		elif k==5:
			after = before
		var out := (before+after).normalized().cross(Vector3.UP)
		out /= maxf(out.dot(after.cross(Vector3.UP)),.7)
		var peak: float = 31.05+TOPS[k]
		rows.append([frame*(p-out*(.18*(peak-p.y)-.012)),p.y-.28,peak])
	# 서쪽 끝은 전주 뒤 석축까지 조금 더 간다.
	var first: Array = rows[0]
	var tail := ((rows[0][0] as Vector3)-(rows[1][0] as Vector3)).slide(Vector3.UP).normalized()
	rows.push_front([(first[0] as Vector3)+tail*.66,first[1],first[2]])
	var seam := .66+(((rows[1][0] as Vector3)-(rows[2][0] as Vector3))*Vector3(1,0,1)).length()*.50
	carve(rows.slice(0,6),.50,284,"BankStones",func(q: Vector2) -> float:
		return (1.-smoothstep(seam-.10,seam+.16,q.x+.10*sin(q.y*5.)))*lerpf(.22,1.,smoothstep(29.8,31.0,q.y)),[1],[null,rows[6]])
	# 돌계단 쪽으로 꺾이는 옆면. 모서리에는 네모난 큰 돌이 두 면에 번갈아 물린다(N271 H270).
	carve(rows.slice(5),.50,271,"BankReturn",Callable(),[0],[rows[4],null])
	edge.append(frame*profile[-1])
	piece(local*Vector3(7.375,30.07,-3.1),Vector3(3.65,1.9,1.37),"ridge_stone",local.basis)
	for x: float in [5.82,6.11,6.36,7.98,8.43,8.81]:
		var p := frame*Vector3(x,30.98,-2.7)
		beds.append(["shrub" if x>8. else "fern",p.x,p.y,p.z,.54+.09*sin(x*5.),x*3.])
	return edge

# 벽돌담 끝과 B2354 사이의 낮은 담 위로만 수로가 보인다.
func brick_bend(beds: Array,pipes: Dictionary,ground: Callable) -> PackedVector3Array:
	var run := (BRICK_END-BRICK_START)*Vector3(1,0,1)
	var axis := run.normalized()
	var frame := Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(BRICK_START.x,0,BRICK_START.z))
	var local := global_transform.affine_inverse()*frame
	var length := run.length()
	# 벽돌담 첫머리도 낮아진 노면으로 내리고 먼 끝 높이는 유지한다.
	var slope_x := F6.DROP/length
	var rake := local.basis*Basis(Vector3(1.,slope_x,0.),Vector3.UP,Vector3.BACK)
	var split := length-1.16
	piece(local*Vector3(split*.5,30.12-F6.DROP+slope_x*split*.5,.045),Vector3(split,1.64,.222),"brick",rake)
	piece(local*Vector3(length-.58,29.91-slope_x*.58,.045),Vector3(1.16,1.22,.222),"5d5b54",rake)
	# 담 너머 비탈은 아래쪽 집을 가릴 만큼 자란 관목으로 잇는다.
	for i in 24:
		var crown := frame*Vector3(2.65+.094*i,30.08+.35*sin(i*1.9),1.55+.33*cos(i*2.56))
		beds.append(["shrub",crown.x,crown.y,crown.z,1.02+.16*cos(i),i*1.37])
	var cap := length/31.
	for i in 31:
		if (i+.5)*cap<split:
			piece(local*Vector3((i+.5)*cap,30.963+.003*sin(i)-F6.DROP*(1.-(i+.5)/31.),.045),Vector3(cap-.005,.072,.264),"7b4c3e",rake)
	if ground.is_valid():
		brick_verge(local,frame,ground,length)
	# 굽이 안쪽 돌담과 철책. 양 끝은 집 쪽으로 되접는다.
	var edge := PackedVector3Array()
	# N291·N292. 발밑의 경계는 남기고 석축 머리를 산 쪽으로 약 30 cm 물린다.
	var slope := Basis(Vector3.RIGHT,Vector3(0,1,-.17),Vector3.BACK)
	piece(local*Vector3(2.075,30.56-F6.DROP*.5,-2.285),Vector3(3.15,2.44+F6.DROP,1.34),"ridge_stone",local.basis*slope)
	# 전신주 뒤 모퉁이까지 높아지는 석축. 보행면 쪽 밑선은 기존 경계를 따른다.
	var rising := Basis(Vector3(1.,.25,0.),Vector3.UP,Vector3.BACK)
	piece(local*Vector3(5.64,30.87,-2.52),Vector3(4.16,2.67,1.34),"diamond_bank",local.basis*slope*rising)
	var bend: Array = []
	for x: float in [3.56,4.95,6.35,7.72]:
		var peak := 32.205+.25*(x-5.64)
		bend.append([frame*Vector3(x,0,-1.85-.17*(peak-30.87)+.012),29.78+.057*x,peak])
	carve(bend,.43,291,"BendStones",func(q: Vector2) -> float: return lerpf(.2,.85,smoothstep(30.3,31.4,q.y)))
	for i in 16:
		var x := 3.68+i*.26
		var root := frame*Vector3(x,31.68+.25*(x-3.55),-2.55-.23*sin(i))
		beds.append(["shrub",root.x,root.y,root.z,.72+.17*cos(i*3.7),i*1.8])
	edge.append(frame*Vector3(.5,29.84,-2.86))
	for i in 8:
		var x := .5+7.15*i/7.
		if i==4:
			for dx: float in [-.21,.21]:
				edge.append(frame*(POLE+Vector3(dx,0,.19)))
		else:
			edge.append(frame*Vector3(x,29.84+.4*i/7.,-1.52))
		piece(local*Vector3(lerpf(.585,3.61,i/7.),32.084,-1.88),Vector3(.035,.64,.035),"794c3c",local.basis)
	edge.append(frame*Vector3(7.65,30.22,-2.86))
	for h: float in [31.805,32.26]:
		piece(local*Vector3(2.1,h,-1.88),Vector3(3.09,.034,.034),"794c3c",local.basis)
	# 가는 철봉 한 쌍을 위에서 둥글게 잇는다.
	for i in 9:
		var x := .585+(i+.5)*3.02/9.
		for dx: float in [-.124,.124]:
			piece(local*Vector3(x+dx,32.045,-1.88),Vector3(.015,.55,.015),"794c3c",local.basis)
		var last := Vector3(x+.124,32.32,-1.88)
		for j in range(1,7):
			var angle := PI*j/6.
			var next := Vector3(x+.124*cos(angle),32.32+.124*sin(angle),-1.88)
			span(local*last,local*next,.015,.015,"794c3c")
			last = next
	# 담 너머 잎이 낮은 전망 틈으로 넘어가지 않게 한다.
	# N291·N292. 판담 쪽에서 시작한 잎이 벽돌담을 따라 점차 낮아진다.
	for i in 12:
		var foot := Vector3(.22+i*.389,30.78,.48+.054*cos(i))
		var tip := foot+Vector3(.16*sin(i),.52-.037*i+.14*cos(i*1.7),-.24)
		span(local*foot,local*tip,.039,.036,"514338")
		for j in 4:
			var sprig := tip+Vector3(.22*cos(j+i),.14*j,.21*sin(j*2.4+i))
			span(local*tip,local*sprig,.018,.018,"514338")
			var pos := frame*sprig
			beds.append(["shrub",pos.x,pos.y,pos.z,.47+.14*sin(i+j),i+j*.87])
		var runner := tip
		for k in 2+i%4:
			var leaf := Vector3(foot.x+.08*sin(k+i),30.99-.121*k,.05+.035*sin(i))
			span(local*runner,local*leaf,.013,.014,"514338")
			var p := frame*leaf
			beds.append(["shrub",p.x,p.y,p.z,.233-.025*k,i+k*.77])
			runner = leaf
	piece(local*Vector3(2.61,29.14,.65),Vector3(4.94,3.28,1.),"ridge_stone",local.basis)
	piece(local*Vector3(2.61,30.79,.65),Vector3(4.94,.04,1.),"493c31",local.basis)
	for i in 8:
		var p := frame*Vector3(.44+.58*i,30.72,1.05+.04*sin(i))
		beds.append(["shrub",p.x,p.y,p.z,.68+.07*cos(i*2.),i*1.61])
	for x: float in [.585,3.61]:
		for h: float in [31.805,32.26]:
			piece(local*Vector3(x,h,-2.355),Vector3(.034,.034,.98),"794c3c",local.basis)
		for i in 7:
			piece(local*Vector3(x,32.086,-1.99-.135*i),Vector3(.023,.652,.023),"794c3c",local.basis)
	service_pole(local,pipes)
	for x: float in [1.38,2.12,5.42,6.14]:
		var p := frame*Vector3(x,31.73,-2.02)
		beds.append(["fern",p.x,p.y,p.z,.47+.15*cos(x),x*4.])
	return edge

# 길 양옆의 콘크리트 띠와 석축 아래 쌓인 잎. 지면의 실제 높이를 따른다.
func brick_verge(local: Transform3D,frame: Transform3D,ground: Callable,length: float) -> void:
	for side in [Vector3(1.08,-.25,.39),Vector3(.5,-1.43,.22)]:
		var prev := Vector3.ZERO
		for i in 17:
			var end := length if side.y> -1. else 7.65
			var p := Vector3(lerpf(side.x,end,i/16.),0,side.y)
			var q := frame*p
			p.y = ground.call(Vector2(q.x,q.z))
			if i>0 and is_finite(prev.y) and is_finite(p.y):
				var sink := Vector3.DOWN*.031
				span(local*(prev+sink),local*(p+sink),side.z,.09,"817e74")
				if side.y< -1.:
					for j in 6:
						var k := i*6+j
						var leaf := prev.lerp(p,(j+.5+.38*cos(k))/6.)+Vector3(0,.014,.08*sin(k*4.7))
						verge_leaves.append(frame*leaf)
			prev = p

# 석축 끝 전신주에서 산 쪽 두 집 처마로 이어지는 인입선.
func service_pole(frame: Transform3D,pipes: Dictionary) -> void:
	tube(pipes,frame*(POLE+Vector3.UP*3.18),.126,6.62,"85888a")
	piece(frame*(POLE+Vector3(0,.072,-.046)),Vector3(.44,.42,.43),"807c71",frame.basis)
	for h: float in [.31,.38,.59,.71,.84,1.62,3.52,4.4,5.59,6.12]:
		tube(pipes,frame*(POLE+Vector3.UP*h),.132,.042,IRON)
	for i in 9:
		var off := .186 if i%2 else -.186
		piece(frame*(POLE+Vector3(off,2.27+.34*i,0)),Vector3(.155,.024,.024),IRON,frame.basis)
	piece(frame*(POLE+Vector3(0,1.41,.127)),Vector3(.104,.206,.022),"ded7bd",frame.basis)
	for tip: Vector3 in [Vector3(3.37,34.55,-4.2),Vector3(10.42,34.77,-4.7)]:
		var start := POLE+Vector3.UP*(5.59 if tip.x<POLE.x else 6.12)
		var prev := frame*start
		for i in range(1,9):
			var t := i/8.
			var point := frame*(start.lerp(tip,t)-Vector3.UP*(1.1*t*(1.-t)))
			span(prev,point,.018,.018,"343737")
			prev = point

# 벽돌담이 끝나면 낡은 판자 울타리와 나무 그늘 뒤로 여덟 단이 드러난다.
func shade_frame() -> Transform3D:
	return F6.frame()

func shaded_turn(beds: Array,ground: Callable) -> Array[PackedVector3Array]:
	var frame := shade_frame()
	var local := global_transform.affine_inverse()*frame
	var fence := F6.edge(1)
	var bank := F6.edge(2)
	for i in range(1,fence.size()):
		var a := to_local(fence[i-1])
		var b := to_local(fence[i])
		var along := (b-a).slide(Vector3.UP).normalized()
		var behind := Vector3.UP.cross(along)
		var axes := Basis(along,Vector3.UP,-behind)
		var length := a.distance_to(b)
		var n := ceili(length/.118)
		var foot := .44+F6.lowering(Vector2(fence[i-1].x,fence[i-1].z))
		piece((a+b)*.5+behind*.24-Vector3.UP*.58,Vector3(length+.045,1.4,.46),"ridge_stone",axes)
		for j in n:
			var q := a.lerp(b,(j+.5)/n)
			var h := (1.06 if i==7 else 1.31)+.035*sin(i*11+j*.92)
			piece(q+behind*.04+Vector3.UP*((h-foot)*.5),Vector3(length/n-.002,h+foot,.066),["493c31","584436","68503d","453d35"][(i+j*3)%4],axes)
		for h: float in [.22,1.24,1.33]:
			var rail := h-.25 if i==7 and h>1. else h
			span(a+Vector3.UP*rail,b+Vector3.UP*rail,.07,.068,"584436" if h<1.3 else "64665f")
		piece(b+Vector3.UP*.54,Vector3(.073,1.04 if i==7 else 1.67,.083),"493c31",axes)
		# 석축의 밑동을 내밀고 위에는 녹슨 철책을 세운다.
		a = to_local(bank[i-1])
		b = to_local(bank[i])
		along = (b-a).slide(Vector3.UP).normalized()
		var uphill := along.cross(Vector3.UP)
		length = a.distance_to(b)
		axes = Basis(along,Vector3.UP,uphill)
		var lean := Basis(along,Vector3.UP+uphill*.103,uphill)
		var mid := (a+b)*.5
		var top := 30.92+.13*minf(i/4.,1.)
		var height := top-mid.y
		piece(mid+Vector3.UP*(height*.5-.41)+uphill*.28,Vector3(length+.035,height+.82,.50),"east_bank",lean)
		var sill := mid+Vector3.UP*height+uphill*.365
		piece(sill,Vector3(length+.022,.072,.47),"938e80",axes)
		if i<=5:
			for h: float in [.13,.52,.69]:
				piece(sill+Vector3.UP*h-uphill*.118,Vector3(length+.025,.018,.021),"794c3c",axes)
			for k in 7:
				var post := sill+along*length*(k/7.-.5)-uphill*.118
				piece(post+Vector3.UP*.375,Vector3(.015,.73,.018),"794c3c",axes)
			beds.append(["fern",bank[i].x,top+.07,bank[i].z-.54,.28,1.6*i])
		if i==5:
			var unit := sill+Vector3.UP*.37+uphill*.39
			piece(unit,Vector3(.8,.64,.34),"b5b2a4",axes)
			for k in 13:
				piece(unit+Vector3.UP*(k*.037-.218)-uphill*.174,Vector3(.61,.018,.012),"474946",axes)
	# 계단과 축대 사이에 남는 노출 단면.
	var heel := to_local(bank[-1])
	piece(heel+local.basis*Vector3(-.06,.45,.056),Vector3(.119,2.10,.12),"east_bank",local.basis)
	# 판자담이 꺾인 뒤의 낮은 덮개와 접어 내린 빗물받이.
	var end := F6.ROWS[-1] as Array
	var cap := local*Vector3(end[0]+.74,.54,end[1]-.17)
	piece(cap-Vector3.UP*.56,Vector3(1.48,1.09,.19),"493c31",local.basis)
	piece(cap,Vector3(1.53,.034,.26),"817e74",local.basis)
	for side: float in [-1.,1.]:
		piece(cap+local.basis*Vector3(0,-.025,.128*side),Vector3(1.53,.051,.009),"64665f",local.basis)
	for offset: float in [-.33,.32]:
		piece(cap+local.basis*Vector3(offset,.019,0),Vector3(.014,.006,.263),"584436",local.basis)
	var inner := fence.duplicate()
	inner.reverse()
	inner.insert(0,Vector3(93.81,29.60,-71.12))
	inner.insert(0,Vector3(93.22,29.60,-71.17))
	if ground.is_valid() and DisplayServer.get_name()!="headless":
		west_paving(inner,ground,true)
		var marks := PackedVector3Array()
		for x: float in [6.66,7.20]:
			var pos := frame*Vector3(x,0.,F6.ROWS[-1][1]+.16+(x-6.64)*.063)
			pos.y = ground.call(Vector2(pos.x,pos.z))+.121
			piece(to_local(pos+Vector3.UP*.024),Vector3(.196,.048,.196),"2b3542",local.basis)
			cone(global_transform.affine_inverse(),pos,.62)
			marks.append(to_local(pos+Vector3.UP*.277)+local.basis.z*.049)
		span(marks[0],marks[1],.026,.033,"b5b2a4")
		piece((marks[0]+marks[1])*.5+Vector3.UP*.018,Vector3(.405,.212,.022),"d2c9af",local.basis)
		for k in 5:
			piece((marks[0]+marks[1])*.5+local.basis*Vector3((k-2)*.078,.018,.013),Vector3(.036,.20,.006),"993931",local.basis*Basis(Vector3.BACK,-.21))
		for point in marks:
			piece(point+Vector3.UP*.121,Vector3(.054,.054,.054),"a03527")
	var pole := local*Vector3(1.12,-F6.DROP,1.326)
	# 콘크리트 전주에 달린 점검 덮개와 고정띠.
	var pipes := {}
	tube(pipes,pole+Vector3.UP*3.72,.086,8.04,"939699")
	for h: float in [.43,.48,1.84,2.63,3.12,3.18]:
		tube(pipes,pole+Vector3.UP*h,.089,.013,"64665f")
	piece(pole+local.basis*Vector3(.091,1.45,0.),Vector3(.024,.268,.085),"817e74",local.basis)
	for h: float in [.97,1.12,4.68,5.56,6.26]:
		tube(pipes,pole+Vector3.UP*h,.094,.046,"444d4c")
		if h>4.:
			piece(pole+Vector3.UP*h,Vector3(.056,.045,1.24),"625140",local.basis)
	for j in 3:
		var start := pole+local.basis*Vector3(0,6.26,j*.43-.43)
		var last := start
		for k in range(1,13):
			var t := k/12.
			var next := start+local.basis*Vector3(-8.*t,.43*t-.32*sin(t*PI),-.24*t)
			span(last,next,.013,.013,"3f3a37")
			last = next
		var base := pole+local.basis*Vector3(0,6.26,j*.43-.43)
		tube(pipes,base+Vector3.UP*.064,.041,.123,"625140")
	finish_tubes(pipes)
	return [fence,bank]

func cone(frame: Transform3D,base: Vector3, size := 1.) -> void:
	var bands := [.048,.212,.28,.382,.45,.586]
	for i in range(1,bands.size()):
		var lo: float = bands[i-1]
		var hi: float = bands[i]
		var mesh := CylinderMesh.new()
		mesh.radial_segments = 12
		mesh.rings = 1
		mesh.height = hi-lo
		mesh.bottom_radius = .146-.2*lo
		mesh.top_radius = .146-.2*hi
		mesh.cap_bottom = false
		mesh.cap_top = i==bands.size()-1
		mesh.material = part_material("275387" if i%2 else "dddcd3")
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.scale = Vector3.ONE*size
		node.position = frame*(base+Vector3.UP*(.048+((lo+hi)*.5-.048)*size))
		add_child(node)

# 목조집 서쪽. F6 사진의 석축과 블록담 사이로 길이 좁아진다.
# 도로 중심의 표고를 따라가되 담의 윗선은 수평으로 단을 나눈다.
func stone_alley(beds: Array,ground: Callable) -> Array[PackedVector3Array]:
	var ridge := PackedVector3Array()
	var garden := PackedVector3Array()
	var centers := PackedVector3Array([
		Vector3(77.4,31.26,-70.82),Vector3(78.39,31.24,-70.66),
		Vector3(79.39,31.21,-70.51),Vector3(80.38,31.18,-70.42),
		Vector3(81.39,31.15,-70.38),Vector3(82.39,31.12,-70.35),
		Vector3(83.39,31.08,-70.31),Vector3(84.4,31.03,-70.27),
		Vector3(85.39,30.97,-70.30),Vector3(86.39,30.88,-70.43),
		Vector3(87.38,30.76,-70.57),Vector3(88.38,30.61,-70.70),
		Vector3(89.37,30.42,-70.83),Vector3(90.37,30.21,-70.96),
		Vector3(91.36,30.,-71.10),Vector3(92.04,29.87,-71.19),
		Vector3(93.35,29.63,-71.36),Vector3(94.35,29.51,-71.49)])
	const SHEETS := 8
	bend_eaves()
	for i in centers.size():
		# 세계 좌표 Z. 서쪽 골판에서 N288까지 석축과 울타리 밑동을 독립 지정.
		var cuts := [
			[-71.74,-69.89],[-71.28,-70.03],[-71.09,-69.91],[-70.96,-69.82],
			[-70.91,-69.78],[-70.87,-69.81],[-70.84,-69.84],[-70.83,-69.73],
			[-70.94,-69.83],[-71.17,-70.09],[-71.43,-70.36],[-71.60,-70.57],
			[-71.59,-70.69],[-71.61,-70.85],[-71.78,-70.98],[-72.07,-71.12],
			[-72.19,-71.24],[-72.20,-70.97]]
		var c := centers[i]
		if i<=14:
			ridge.append(Vector3(c.x,c.y,cuts[i][0]))
		garden.append(Vector3(c.x,c.y,cuts[i][1]))
	garden.append(F6.edge(1)[-1])
	# 충돌선과 식생은 지도 좌표, 담과 골판의 위치·방향은 BayLane 내부 좌표다.
	for i in range(1,ridge.size()):
		var a := to_local(ridge[i-1])
		var run := (to_local(ridge[i])-a).slide(Vector3.UP)
		var side := run.normalized().cross(Vector3.UP)
		var axes := Basis(run.normalized(),Vector3.UP,side)
		var base := a+run*.5
		var length := run.length()
		if i>SHEETS+4:
			# 화단의 경사 석축 아래에서 노면을 따라가는 낮은 기초.
			var delta_y := ridge[i].y-ridge[i-1].y
			var footing := Basis(axes.x+Vector3.UP*delta_y/length,Vector3.UP,side)
			piece(base+Vector3.UP*(delta_y*.5-.24)-side*.145,Vector3(length+.022,.56,.24),"garden_bank",footing)
			continue
		var top := 32.39 if i<12 else 31.78
		if i<8:
			top -= .13*(1.-smoothstep(3.,8.,i))
		var height := top-a.y+.55+(.18 if i<=8 else 0.)
		# 석축 밑동이 길 쪽으로 나오고 흰 담은 안쪽으로 물러난다.
		var batter := .205 if i>=9 else .16
		var lean := Basis(axes.x,Vector3.UP-side*batter,side)
		piece(base+Vector3.UP*(height*.5-.55)-side*((.34 if i>=9 else .405)+.5*batter*height),
			Vector3(length+.13,height,.996),"shaded_bank" if i<=8 else ("bend_bank" if i<12 else "garden_bank"),lean)
		var sill := base+Vector3.UP*(top-a.y)-side*(.46 if i>=9 and i<12 else .44)
		piece(sill+Vector3.UP*.478,Vector3(length+.065,.96,.28),"bend_plaster" if i<=8 else "b5b2a4",axes)
		if i>8:
			piece(sill+Vector3.UP*.096,Vector3(length+.067,.21,.295),"938e80",axes)
		piece(sill+Vector3.UP*.989,Vector3(length+.055,.079,.39),"444d4c",axes)
		for j in 5:
			var crown := sill+axes.x*length*(j-2)*.2+Vector3.UP*1.035
			piece(crown,Vector3(.082,.043,.421),"515653",axes)
			for face: float in [-1.,1.]:
				var tile := Basis(axes.x-Vector3.UP*face*.53,Vector3.UP,side)
				piece(crown+axes.x*(.059*face)-Vector3.UP*.021,Vector3(.052,.038,.425),"545856",tile)
		if i==12:
			# 계단 화단이 끝나는 자리에서 석축과 회벽 사이의 틈을 메운다.
			var corner := sill+axes.x*(length*.5+.065)
			piece(corner-Vector3.UP*.65-side*.095,Vector3(.23,1.31,.61),"garden_bank",lean)
			piece(corner+Vector3.UP*.461-side*.126,Vector3(.18,.953,.498),"b5b2a4",axes)
			piece(corner+Vector3.UP*.978-side*.126,Vector3(.221,.088,.556),"444d4c",axes)
		if i>=9 and i<=12:
			for k in range(3 if i==12 else 4):
				var y := .24+.42*k+.095*sin(i+k)
				var at := to_global(a+run*(.22+.44*absf(sin(i*1.8+k)))+Vector3.UP*y-side*((.55+y)*batter-.158))
				beds.append(["fern",at.x,at.y,at.z,.145+.035*sin(k),k*2.1+i])
		if i in [1,3,6,10,12]:
			var p := to_global(a+run*.44-side*(height*.16-.11)+Vector3.UP*(top-a.y-.04))
			beds.append(["fern",p.x,p.y,p.z,.29+.05*sin(i),i*2.1])
	for i in range(1,garden.size()):
		var a := to_local(garden[i-1])
		var run := (to_local(garden[i])-a).slide(Vector3.UP)
		var side := run.normalized().cross(Vector3.UP)
		var axes := Basis(run.normalized(),Vector3.UP,side)
		var length := run.length()
		if i<SHEETS:
			tin_panel(a,run,axes,i)
			continue
		if i>=14:
			if i in [14,16,18]:
				piece(a+Vector3.UP*.37+side*.028,Vector3(.079,1.46,.091),"493c31",axes)
			var count := ceili(length/.11)
			for j in count:
				var foot := a+(run+Vector3.UP*(garden[i].y-garden[i-1].y))*((j+.5)/count)
				var h := 1.02+.043*sin(i*12.5+j*3.91)
				piece(foot+side*.085+Vector3.UP*(h*.5-.23),Vector3(length/count-.004,h+.46,.059),["west_wood_786253","west_wood_826850","west_wood_685442"][(i+j)%3],axes)
			var dy := garden[i].y-garden[i-1].y
			var base := a+Vector3.UP*1.02
			var end := base+run+Vector3.UP*dy
			span(base,end,.108,.085,"684932")
			for k in 19:
				var v := base.lerp(end,(k+.5)/19.)
				piece(v+Vector3.UP*(.044+.002*sin(k*5.3)),Vector3(length/19.+.008,.009,.088),"west_wood_b9a385" if k%4 else "817e74",axes)
				if (k+i)%5!=0:
					piece(v-side*.057,Vector3(length/19.,.036+.022*sin(k),.006),"628080" if k%3 else "817e74",axes)
			for h: float in [.18,.84]:
				span(a+Vector3.UP*h+side*.104,a+run+Vector3.UP*(h+dy)+side*.104,.076,.086,"625140")
			continue
		# N287 서쪽 원본에서 첫 두 장은 낮게 끝나고 담 위로 수관이 열린다.
		var top := 31.66+.023*(13-i)+.16*maxi(0,11-i)
		if i==SHEETS:
			# 골판과 블록담 사이에 낮은 판문이 끼어 있다.
			for t: float in [0.,.72]:
				piece(a+axes.x*t+Vector3.UP*.72,Vector3(.062,1.59,.074),"314b4c",axes)
			for j in 9:
				var board := a+axes.x*(.072*j+.072)+side*.022
				piece(board+Vector3.UP*.55,Vector3(.071,1.34,.034),"west_wood_685442",axes)
			for h: float in [1.22,1.46]:
				piece(a+axes.x*.36+Vector3.UP*h,Vector3(.71,.05,.05),"314b4c",axes)
			block_run(a+axes.x*.75,axes,length-.75,top)
			continue
		if i==13:
			block_run(a,axes,.61,top)
			block_run(a+axes.x*.61,axes,.188,top-.245)
			block_run(a+axes.x*.798,axes,length-.798,top-1.14)
		else:
			block_run(a,axes,length,top)
		# 낮은 담 너머 뿌리가 닿는 비탈과 관목의 흙받이.
		piece(a+run*.5+side*1.36-Vector3.UP*1.19,Vector3(length+.16,1.22,2.68),"58483d",axes)
		piece(a+run*.27+side*.75+Vector3.UP*(top-a.y-1.32),Vector3(length*.53,1.84,.78),"493c31",axes)
		var p := to_global(a+run*.34+side*.62)
		beds.append(["shrub",p.x,top-.26,p.z,.27+.06*cos(i*1.6),i*1.4])
		beds.append(["fern",p.x,top-.046,p.z-.39,.17,i*.83])
	# N300 돌담 위로 보이는 가지. 담 뒤 줄기 위치는 추정.
	for j in 3:
		var root := Vector3(80.68+j*1.88,31.9,-72.29-.32*sin(j*2.))
		var fork := root+Vector3(.21*cos(j),1.62+.35*sin(j*3.),.15)
		span(to_local(root),to_local(fork),.115,.106,"514737")
		for k in 6:
			var crown := fork+Vector3(.89*cos(2.4*k+j),.57+.24*k,.66*sin(2.4*k+j))
			span(to_local(fork),to_local(crown),.038,.033,"4b4035")
			beds.append(["shrub",crown.x,crown.y,crown.z,.88+.19*cos(j+k*3.),k*1.76+j])
	# N287 남쪽 판담 뒤로 비치는 밝은 바닥을 낮은 관목으로 가린다.
	for j in 11:
		var x := 89.18+.29*j
		var z := -68.76+.18*sin(j*1.83)
		var base_y := 30.12-.17*(x-90.)
		var root_pos := to_local(Vector3(x,base_y,z))
		var tip := root_pos+Vector3(.18*cos(j),1.08+.32*sin(j*1.59),.16*sin(j))
		span(root_pos-Vector3.UP*.74,tip,.038,.04,"493c31")
		for k in 3:
			var leaf := tip+Vector3(.24*cos(k*2.+j),.31*k,.23*sin(k*2.+j))
			span(tip,leaf,.017,.016,"584436")
			var pos := to_global(leaf)
			beds.append(["shrub",pos.x,pos.y,pos.z,.52+.09*cos(j*2.+k),j*1.74+k])
	# N299 서쪽으로 이어지는 골판담. 사진에 안 잡힌 끝은 인쇄소 앞 화분과 통행선을 피해 추정.
	for q: Vector3 in [Vector3(76.4,31.26,-70.32),Vector3(75.46,31.22,-70.59),
			Vector3(74.53,31.14,-70.96),Vector3(73.65,31.11,-71.31)]:
		var a := to_local(q)
		var run := (to_local(garden[0])-a).slide(Vector3.UP)
		var axis := run.normalized()
		var back := axis.cross(Vector3.UP)
		var frame := Basis(axis,Vector3.UP,back)
		tin_panel(a,run,frame,0)
		piece(a+back*.045+Vector3.UP*.65,Vector3(.084,1.62,.093),"493c31",frame)
		piece(a+run*.5+back*.088+Vector3.UP*1.38,Vector3(run.length()+.03,.051,.073),"584436",frame)
		var root := a+run*.42+back*.44
		piece(root+Vector3.UP*.51,Vector3(.054,1.36,.048),"514338",frame)
		var shrub := to_global(root)
		beds.append(["shrub",shrub.x,q.y+.93,shrub.z,.53+.17*sin(q.x*4.),q.x])
		garden.insert(0,q)
	if ground.is_valid() and DisplayServer.get_name()!="headless":
		west_paving(garden.slice(0,garden.size()-1),ground)
	return [ridge,garden]

func block_run(a: Vector3,axes: Basis,length: float,top: float) -> void:
	var cap := a+Vector3.UP*(top-a.y)
	var side := axes.z
	piece(cap+axes.x*length*.5+side*.054-Vector3.UP*2.04,Vector3(length-.012,2.84,.092),"817e74",axes)
	var count := maxi(1,roundi(length/.37))
	var unit := length/count
	for row in 9:
		var stagger := .5 if row%2==1 and count>1 else 0.
		for j in count+int(stagger>0.):
			var left := maxf(0.,j-stagger)*unit
			var right := minf(count,j+1.-stagger)*unit
			var center := cap+axes.x*((left+right)*.5)+side*.055-Vector3.UP*(.092+row*.184)
			var width := right-left-.006
			if row>0:
				piece(center,Vector3(width,.176,.11),"west_block",axes)
				continue
			# 맨 윗단의 빈 구멍 두 개. 가까이 내려다볼 때 안쪽 벽이 보인다.
			for sign_z: float in [-1.,1.]:
				piece(center+side*.042*sign_z,Vector3(width,.176,.026),"west_block",axes)
			for k in range(-1,2):
				piece(center+axes.x*k*(width*.5-.014),Vector3(.028,.176,.059),"west_block",axes)
			piece(center-Vector3.UP*.063,Vector3(width-.048,.045,.055),"493c31",axes)

# N299·N300. 골판 너머의 회벽과 목재 기둥, 낮은 함석 덮개.
func bend_eaves() -> void:
	var axes := basis.inverse()
	var origin := to_local(Vector3(80.11,31.16,-68.59))
	var along := axes.x
	var back := axes.z
	var up := Vector3.UP
	piece(origin+along*.91+back*.53+up*1.37,Vector3(5.02,2.84,1.06),"d0cfcc",axes)
	for x: float in [-1.6,-.73,.14,.98,1.79,2.49,3.42]:
		piece(origin+along*x+up*1.44,Vector3(.071,2.9,.074),"473934",axes)
	var window := origin+along*2.14+up*1.94
	piece(window-back*.045,Vector3(.61,.52,.076),"493d38",axes)
	for x: float in [-.137,.137]:
		piece(window+along*x-back*.09,Vector3(.25,.43,.024),"344041",axes)
	piece(window-up*.277-back*.094,Vector3(.68,.034,.119),"594941",axes)
	for x: float in [-.285,0.,.285]:
		piece(window+along*x-back*.103,Vector3(.022,.47,.018),"988e83",axes)
	piece(origin+up*2.56+along*.91-back*.09,Vector3(5.58,.096,.14),"443a35",axes)
	var roof := Basis(along,up,back+up*.32)
	for j in 60:
		var edge := origin+along*(j*.094-1.85)+up*2.78+back*.34
		piece(edge,Vector3(.096,.065,1.63),"514d48" if j%3 else "494743",roof)
		piece(edge-up*.039-back*.8-up*.256,Vector3(.098,.092,.09),"3a3634",axes)
		if j%4==0:
			piece(edge-up*.10,Vector3(.063,.082,1.57),"514139",roof)
	# 골판담 안쪽으로 돌아 나온 작은 방. 지붕 뒤 깊이는 추정.
	var wing := origin-along*1.82-back*.94
	piece(wing+back*.98+up*1.36,Vector3(1.49,2.84,1.96),"d0cfcc",axes)
	piece(wing+back*.94+up*2.83,Vector3(1.89,.101,2.31),"53473d",axes)
	for j in 19:
		piece(wing+back*.94+up*2.89+along*(j*.099-.89),Vector3(.038,.034,2.32),"473f39",axes)
	for x: float in [-.74,.74]:
		piece(wing+along*x+up*1.39,Vector3(.056,2.78,.06),"503d35",axes)
	var pane := wing+along*.756+up*1.87+back*.47
	piece(pane,Vector3(.043,.55,.78),"473934",axes)
	for z: float in [-.175,.175]:
		piece(pane+along*.031+back*z,Vector3(.022,.46,.321),"354044",axes)
	piece(pane+along*.043-up*.294,Vector3(.126,.041,.87),"615348",axes)

# 푸른 골판의 골과 못에서 흐른 녹.
func tin_panel(start: Vector3,run: Vector3,axes: Basis,index: int) -> void:
	var side := axes.z
	var length := run.length()
	var height := 1.43+.012*index+.011*sin(index*1.8)
	if index in [4,5,6,7]:
		height = 32.595-start.y+.003*sin(index*2.)
	var center := start+run*.5
	piece(center+side*.18-Vector3.UP*1.86,Vector3(length+.046,3.68,.36),"ridge_stone",axes)
	piece(center+side*.082+Vector3.UP*(height*.5-.065),Vector3(.062,height+.06,.11),"4c4036",axes)
	for h: float in [.28,1.23]:
		piece(center+side*.061+Vector3.UP*h,Vector3(length+.036,.062,.057),"4c4036",axes)
	var panel := center+Vector3.UP*(height*.5-.076)
	piece(panel+side*.018,Vector3(length+.018,height+.152,.026),"zinc",axes)
	# N299 서쪽 처마 아래에는 골판 한 칸 안쪽으로 작은 닫힌 문이 보인다.
	if index==2:
		var width := length-.17
		var jamb := center-side*.023+Vector3.UP*(height-.11)
		piece(jamb,Vector3(width+.065,.04,.036),"4c4036",axes)
		piece(jamb+Vector3.UP*.021,Vector3(width+.091,.012,.047),"865c47",axes)
		for edge: float in [-.5,.5]:
			var post := jamb+axes.x*width*edge
			piece(post-Vector3.UP*.68,Vector3(.024,1.36,.028),"4c4036",axes)
			piece(post-Vector3.UP*.68-side*.015,Vector3(.013,1.36,.009),"817e74",axes)
	var ribs := roundi(length/.045)
	for j in ribs:
		var foot := start+run*((j+.5)/ribs)
		var seam := foot+Vector3.UP*(height*.5-.076)
		piece(seam,Vector3(.018,height+.152,.014),"zinc_fold",axes)
		if (j+index)%4!=0:
			continue
		for h: float in [.28,1.23]:
			var pin := foot+Vector3.UP*h-side*.012
			piece(pin,Vector3(.009,.01,.011),"633e2e",axes)
			var drip := .014+.17*pow(absf(sin(index+j*4.+h)),4.)
			piece(pin-Vector3.UP*(drip*.5),Vector3(.004,drip,.004),"8c5841",axes)
	piece(center+side*.012+Vector3.UP*height,Vector3(length+.012,.007,.025),"754634",axes)

# 거친 포장, 배수로와 판자담 아래 콘크리트 덧댐. 기존 노면을 따라간다.
func west_paving(edge: PackedVector3Array,ground: Callable,east := false) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 288270
	var prev := PackedVector3Array()
	for j in range(1,edge.size()):
		var delta := edge[j]-edge[j-1]
		var n := ceili(delta.x/.115)
		for k in range(0 if j==1 else 1,n+1):
			var q := edge[j-1]+delta*float(k)/n
			var width := .30+.036*sin(q.x*2.5)+.005*cos(q.x*15.)
			if not east and q.x<90.5:
				width += .082*smoothstep(85.,87.,q.x)*(1.-smoothstep(89.8,90.5,q.x))
			if east:
				width = .234+.014*sin(q.x*2.5)+.10*smoothstep(99.35,100.55,q.x)
			var row := PackedVector3Array()
			for d: float in [-.024,.052,width,width+.014,.43,.49+.051*sin(q.x*1.5),.78,1.14,1.31]:
				# 골판담이 시작되는 굽이의 포장은 맞은편 배수로 앞에서 끝난다.
				var apron := (.78-.13*smoothstep(73.65,76.4,q.x))*(1.-smoothstep(77.02,78.41,q.x)) if not east else 0.
				var p := Vector3(q.x,q.y,q.z-d-apron*maxf(d-.43,0.)/.88)
				if east and q.x<95.:
					p.z-=maxf(d-.78,0.)*.41
				var y: float = ground.call(Vector2(p.x,p.z))
				if east:
					p.y -= F6.lowering(Vector2(p.x,p.z))
				p.y = (y if is_finite(y) and absf(y-p.y)<(.34 if east else .18) else p.y)+.035
				if east: p.y += .071*(1.-smoothstep(94.8,96.,q.x))
				if d<=width: p.y+=.017
				row.append(to_local(p))
			if not prev.is_empty():
				for i in 8:
					var shade: Color = [Color("534d43"),Color("978b7b"),Color("726656"),Color("74625a"),Color("6b5c57"),Color("71615a"),Color("716158"),Color("504739")][i]
					if not east:
						var light := 1.-smoothstep(89.,92.4,q.x)
						shade = shade.lerp(Color("b7a08c" if i<2 else "8e7874"),light*.68)
						var bend := smoothstep(78.,80.,q.x)*(1.-smoothstep(84.,87.8,q.x))
						shade = shade.lerp(Color("6d6862" if i<2 else "423e40"),bend*.95)
						var join := smoothstep(73.66,75.25,q.x+.037*i)
						shade = Color("313238").lerp(shade,join)
					if east and i in [3,4,5]:
						shade = Color("594e4c").lerp(Color("776c65"),smoothstep(97.,100.8,q.x))
					if east and i>=6:
						shade = Color("6c6059")
					if east and i==1:
						shade = Color("70635a").lerp(Color("6f6a62"),smoothstep(97.2,100.2,q.x))
					# 담 쪽은 어둡고 굽이의 배수 덮개 쪽은 밝다.
					if east and i<=3:
						shade = shade.darkened(.16*(1.-smoothstep(96.,99.8,q.x)))
					var tone := shade.srgb_to_linear()*rng.randf_range(.982,1.023)
					tone.a=1.
					for point in [prev[i],row[i],row[i+1],prev[i],row[i+1],prev[i+1]]:
						surface.set_color(tone)
						surface.set_normal(Vector3.UP)
						surface.add_vertex(point)
				for i in rng.randi_range(11 if east else 5,19 if east else 11):
					var a := rng.randi_range(0,7)
					if east and i%3!=0: a = 6 if i%3==1 else 2
					var p := row[a].lerp(row[a+1],rng.randf()).lerp(prev[a],rng.randf())+Vector3.UP*.004
					var dir := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(.012,.052)
					var side := dir.cross(Vector3.UP)*.21
					var tint := Color("956e41").lerp(Color("cfad71"),rng.randf()).srgb_to_linear()
					for off in [dir,side,-dir,dir,-dir,-side]:
						surface.set_color(tint)
						surface.set_normal(Vector3.UP)
						surface.add_vertex(p+off)
			prev = row
	if not east:
		var marker := Vector3(92.84,0,-71.355)
		marker.y = ground.call(Vector2(marker.x,marker.z))+.052
		var local := global_transform.affine_inverse()
		piece(to_local(marker+Vector3.UP*.024),Vector3(.31,.048,.31),"2b3542",local.basis)
		cone(local,marker)
	var mat := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform bool west;
uniform sampler2D aggregate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 uv=pos.xz;
	vec3 grain=texture(aggregate,uv*.61).rgb;
	float wet=texture(aggregate,uv*.19+grain.r*.17).r;
	float fleck=fract(sin(dot(floor(uv*285.),vec2(78.23,57.61)))*4715.);
	float shade=mix(.71,1.,smoothstep(89.,93.5,pos.x));
	if (west) {
		// 나무 아래 벽 가장자리의 간접광과 드문 빛 틈.
		float cover = smoothstep(85.6,89.,pos.x)*(1.-smoothstep(89.1,93.35,pos.x));
		float opening = smoothstep(.13,.29,wet+.49*grain.g);
		float canopy = texture(aggregate,uv*.32+grain.gb*.09).g;
		float rim = smoothstep(.09,.22,canopy+.16*grain.r);
		shade *= mix(1.,.29+.21*opening+.28*rim,cover);
		shade *= mix(1.88,1.,smoothstep(85.,89.,pos.x))+.11*smoothstep(91.,93.6,pos.x);
	}
	ALBEDO=COLOR.rgb*(.66+grain*3.7+wet*1.1+fleck*.39)*shade;
	ROUGHNESS=clamp(.56+wet*2.,.53,.98);
}
"""
	mat.shader = shader
	mat.set_shader_parameter("west",not east)
	mat.set_shader_parameter("aggregate",HarePictures.gen("asphalt","Color"))
	surface.set_material(mat)
	var node := MeshInstance3D.new()
	node.mesh = surface.commit()
	add_child(node)
