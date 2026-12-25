class_name HareCarPark extends "res://world/districts/east/HighStreet.gd"
## 선로 위 길의 월세 주차장. 2025년 N223·N264·N268 사진에서 읽었고 치수는 N223 방위로 쟀다.
## 좌표 틀과 바닥 높이는 tools/world/car_park.py 와 같다: x 길을 따라 동쪽, z 선로 쪽.
const FRAME_AT := Vector3(235.11,0,-104.79)
const ROAD := [-14.,7.22,-12.,7.33,-10.,7.46,-8.,7.61,-6.,7.76,-4.,7.92,-2.,8.07,0.,8.2,2.,8.32,4.,8.5,6.,8.7,8.,8.9,10.,9.1,12.,9.3,14.,9.5,16.,9.6]
const EAST := 12.3
const LINE := "d9d8d0"
const RUST := "2#54403a"
const TWIG := "5a4030"
const PINK_STONE := ["d3c9bf","c2a99c","ddd6cd","b8a396","d6c8bd","c9b0a3","c8c1b7","b39f8b"]
const PINK_MUD := Color(.56,.48,.42)
const CarvedWall := preload("res://world/districts/east/CarvedWall.gd")

# 막돌 무늬의 잘기. 클수록 돌이 작다.
var stone_scale := 1.3

func ground(a: float,d: float) -> float:
	var road: float = ROAD[1]
	for i in range(2,ROAD.size(),2):
		if a>=ROAD[i-2]:
			road = lerpf(ROAD[i-1],ROAD[i+1],clampf((a-ROAD[i-2])/2.,0.,1.))
	return road+maxf(0.,-d)*lerpf(.03,.10,clampf((a+4.)/16.,0.,1.))

func spot(a: float,d: float) -> Vector3:
	return wall*Vector3(a,ground(a,d),d)

func lay(village: Node3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	var along := Vector3(8.57,0,-6.22).normalized()
	wall = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),FRAME_AT)
	white_wall()
	old_stones()
	block_fence()
	markings()
	gutter()
	lattice()
	stains()
	close("CarPark_")
	var van := preload("res://world/roads/KeiVan.gd").new()
	van.name = "Van"
	add_child(van)
	van.build(Color("7fb765"))
	var nose := wall.basis*Vector3(-.62,0,-.785)
	var tilt := (spot(5.5,-4.03)-spot(7.6,-1.37)).normalized()
	van.transform = Transform3D(Basis.looking_at(tilt if nose.dot(tilt)>0 else -tilt),spot(6.55,-2.70))

func surface(plain: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/RailWall.gdshader")
	mat.set_shader_parameter("grain",grain)
	if plain:
		mat.set_shader_parameter("smooth_tone",Vector3(.60,.605,.60))
		mat.set_shader_parameter("moss_amount",.07)
		mat.set_shader_parameter("streaks",.13)
	else:
		mat.set_shader_parameter("rock_dark",Vector3(.185,.150,.110))
		mat.set_shader_parameter("rock_light",Vector3(.41,.345,.26))
		mat.set_shader_parameter("moss_amount",.35)
	return mat

# rows: 밑에서 위로 [높이를 돌려주는 함수, z]
func skin(a0: float,a1: float,rows: Array,plain: bool,rough: float,label: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(label)
	var columns := ceili((a1-a0)/.4)
	var high := []
	for r in rows.size()-1:
		for k in 4:
			high.append([r,k/4.])
	high.append([rows.size()-2,1.])
	for i in columns+1:
		var a := lerpf(a0,a1,float(i)/columns)
		var base: float = rows[0][0].call(a)
		var top: float = rows[-1][0].call(a)
		for h: Array in high:
			var from: Array = rows[h[0]]
			var to: Array = rows[h[0]+1]
			var y := lerpf(from[0].call(a),to[0].call(a),h[1])
			var back: float = to[1].call(a) if to[1] is Callable else to[1]
			var z := lerpf(from[1],back,h[1])+rng.randf_range(-rough,rough)
			st.set_uv(Vector2(a,y-base)*(1. if plain else stone_scale))
			st.set_color(Color(1. if plain else 0.,clampf((top-y)/4.,0.,1.),0.))
			st.add_vertex(wall*Vector3(a,y,z))
	var n := high.size()
	for i in columns:
		for j in n-1:
			var q := i*n+j
			for k: int in [0,1,n,1,n+1,n]:
				st.add_index(q+k)
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = st.commit()
	var mat := surface(plain)
	if label == "OldStones":
		mat.set_shader_parameter("rock_dark",Vector3(.31,.19,.14))
		mat.set_shader_parameter("rock_light",Vector3(.62,.52,.45))
	node.material_override = mat
	add_child(node)

# 돌을 하나씩 튀어나오게 쌓은 담을 준비한다. line 은 이 틀의 (x, z), 서쪽에서 동쪽으로. 돌은 선로 쪽(+z)을 본다.
func masonry(line: Array,foot: Callable,top: Callable,lean: float,index: int,tones: Array,mud: Color) -> CarvedWall:
	var flat := line.map(func(p: Vector2) -> Vector2:
		var q := wall*Vector3(p.x,0,p.y)
		return Vector2(q.x,-q.z))
	var face := CarvedWall.new(flat,line.map(func(p: Vector2) -> float: return foot.call(p.x)),
		line.map(func(p: Vector2) -> float: return top.call(p.x)),-1.,lean,index,.20)
	face.tones = tones
	face.mud = mud
	face.roundness = .40
	face.ragged = .010
	face.chip = .014
	face.drip = .30
	face.shade = Vector2(.78,1.12)
	return face

func rough_stone(size: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	if HareScans.ready(["step_granite"]):
		# 떼어 낸 화강암의 결만 빌린다. 빛깔은 돌마다의 점 색이 정한다.
		mat = HareScans.skin("step_granite",size)
		mat.albedo_color = Color(1.75,1.89,2.06)
	else:
		mat.albedo_texture = grain
		mat.albedo_color = Color(1.5,1.5,1.5)
		mat.roughness = .92
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	return mat

func set_stones(face: CarvedWall,label: String) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = face.mesh()
	node.material_override = rough_stone(1.35)
	node.visibility_range_end = 220.
	add_child(node)

func top_line(a: float) -> float:
	return 12.24-.17*smoothstep(8.,EAST,a)

# 새로 부은 흰 콘크리트 옹벽. 서쪽 밑동은 두껍게 나오고 동쪽으로 갈수록 낮아진다.
func white_wall() -> void:
	var foot := func(a: float) -> float: return ground(a,-4.6)-.2
	skin(-.05,EAST,[[foot,-4.56],[top_line,-5.02]],true,0.,"WhiteWall")
	var toe := func(a: float) -> float: return ground(a,-4.4)+lerpf(.95,.16,clampf((a+.35)/7.8,0.,1.))
	var toe_back := func(a: float) -> float: return toe.call(a)+.05
	skin(-.35,7.6,[[foot,-4.14],[toe,-4.22],[toe_back,-4.70]],true,0.,"Toe")
	# 위 두께와 서쪽 끝 면
	for i in 12:
		var a := lerpf(-.05,EAST,(i+.5)/12.)
		b(a,top_line(a)-.04,-5.14,(EAST+.05)/12.+.01,.09,.26,"2#c4c5c3")
	b(-.12,ground(-.1,-4.6)+1.75,-5.02,.16,4.1,.42,"2#c0c1bf")
	b(-.38,ground(-.4,-4.5)+.42,-4.54,.10,1.05,.78,"2#c0c1bf")
	b(EAST+.06,ground(EAST,-4.8)+.95,-4.96,.14,2.6,.50,"2#a19c90")
	# 이음매, 틀 구멍, 물 빠짐 구멍
	for i in 7:
		var a := 2.3+i*1.55
		var y0 := ground(a,-4.6)
		bar(Vector3(a,y0+.1,-4.585),Vector3(a,top_line(a),-5.012),.006,"a3a4a0")
		for k in 3:
			var t := .25+k*.28
			b(a+.72,lerpf(y0,top_line(a),t),lerpf(-4.575,-5.0,t),.035,.035,.03,"6b6b67")
	# 월세 주차장 표지
	var y := ground(3.,-4.6)+1.28
	b(3.,y,-4.66,.52,.42,.03,"2f6d4c")
	b(3.,y,-4.64,.46,.36,.02,"dfe3da")
	paint("月極",3.,y+.085,-4.606,.15,"2f6d4c")
	paint("駐車場",3.,y-.085,-4.606,.13,"2f6d4c")

# 옹벽 윗선에서 가늘게 흘러내린 빗물 자국. 길이와 폭이 저마다 다르다(N223 H315, N238 H000).
func stains() -> void:
	var marks := HareMarks.new(2231)
	marks.name = "WallMarks"
	add_child(marks)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2231
	var out := (wall.basis*Vector3(0,.12,1.)).normalized()
	var rim := PackedVector3Array()
	for i in 9:
		var a := EAST*i/8.
		rim.append(wall*Vector3(a,top_line(a)-.01,-5.005))
	marks.strip("cap",rim,out,.55,.75)
	for i in 46:
		var a := rng.randf_range(.1,EAST-.2)
		var down := rng.randf_range(0.,.25)
		var base := ground(a,-4.6)-.2
		var t := 1.-down/(top_line(a)-base)
		marks.put("drip",wall*Vector3(a,top_line(a)-down,lerpf(-4.56,-5.02,t)+.012),out,Vector2(rng.randf_range(.22,.60),rng.randf_range(.5,1.9)),rng.randf_range(.25,.70))
	for i in 14:
		var a := rng.randf_range(-.2,7.2)
		marks.put("drip",wall*Vector3(a,ground(a,-4.4)+lerpf(.95,.16,clampf((a+.35)/7.8,0.,1.))-.02,-4.20),out,Vector2(rng.randf_range(.2,.5),rng.randf_range(.2,.5)),rng.randf_range(.2,.5))
	# 윗집 블록담. 갓 밑에서 검은 물때가 줄지어 흐르고 맨 윗줄은 얼룩덜룩하다(N238 H315).
	for i in 70:
		var a := rng.randf_range(-9.2,9.2)
		marks.put("drip",wall*Vector3(a,13.40-rng.randf_range(.0,.05),-5.203),out,Vector2(rng.randf_range(.18,.55),rng.randf_range(.25,.72)),rng.randf_range(.35,.85))
	for i in 40:
		var a := rng.randf_range(-9.2,9.0)
		marks.put(["stain","lichen"][i%2],wall*Vector3(a,rng.randf_range(13.12,13.36) if i%3 else rng.randf_range(12.72,13.1),-5.203),out,Vector2(rng.randf_range(.25,.7),rng.randf_range(.14,.30)),rng.randf_range(.5,.95),0.,Color("4b463b") if i%2 else Color.TRANSPARENT)
	marks.finish()

# 옹벽 위와 서쪽에 남은 옛 집터 돌담
func old_stones() -> void:
	var foot := func(a: float) -> float: return ground(a,-4.6)-.3
	var high := func(a: float) -> float: return lerpf(10.95,12.62,smoothstep(-13.,-9.4,a))
	var lip := func(a: float) -> float: return lerpf(-5.04,-5.22,smoothstep(-8.,-3.,a))
	# 돌은 하나씩 쌓고, 이 면은 틈 뒤만 채운다. 동쪽은 StoneNiche.gd의 둥근 담이 이어받는다.
	skin(-13.2,-8.9,[[foot,-4.72],[high,func(a: float) -> float: return lip.call(a)-.10]],false,.0,"OldStones")
	var face := masonry([Vector2(-13.2,-5.04),Vector2(-11.7,-5.04),Vector2(-10.6,-5.04),Vector2(-9.7,-5.04),Vector2(-8.9,-5.04)],foot,high,.42,2511,PINK_STONE,PINK_MUD)
	# 돌 크기가 들쭉날쭉하고 틈은 모르타르로 얕게 메웠다(N238 H315).
	face.mortar = .92
	face.chip = .012
	face.loose = Vector2(.37,.34)
	face.backing()
	face.diamonds(.27,.008,.026)
	set_stones(face,"OldMasonry")
	# N251에서 보이는 담 서단. 턱은 주차장 뒤 충돌선 안에 둔다.
	for j in 9:
		var x := -8.6+j*.47
		b(x,ground(x,-4.6)+.09,-4.59,.466,.36,.2,"2#99907c")
	var vines := RandomNumberGenerator.new()
	vines.seed = 251
	for i in 48:
		var x := vines.randf_range(-11.1,-8.25)
		var h := vines.randf_range(.3,2.65)-.39*(x+10.)
		var y := ground(x,-4.6)
		var prev := Vector3(x,y,-4.48)
		for j in 9:
			var t := h*(j+1)/9.
			var pt := Vector3(x+.17*sin(t*5.+i),y+t,-4.5-.083*t)
			bar(prev,pt,.015,TWIG)
			b(pt.x,pt.y,pt.z,.103,.067,.09,["79613e","736844","91694e","524b32"][(i+3*j)%4])
			prev = pt
		b(x,y+.05,-4.5,.18,.14,.14,"55572b")
	# 흰 옹벽 위 한 줄
	var rng := RandomNumberGenerator.new()
	rng.seed = 223
	b(6.4,12.42,-5.24,11.9,.40,.16,"2#c1bcab")
	var a := .85
	while a<11.9:
		var w := rng.randf_range(.26,.50)
		b(a+w*.5,12.43+rng.randf_range(-.015,.015),-5.15,w-.055,rng.randf_range(.28,.34),.09,["2#958872","2#857a68","2#a1947d","2#8c806d"][rng.randi()%4])
		a += w

# 윗집 마당을 두르는 오래된 블록담. 동쪽 끝에서 길을 따라 낮아진다.
func block_fence() -> void:
	const TINTS := ["2#8c887e","2#949086","2#848077"]
	for k in 4:
		var y := 12.72+k*.19
		var to := 9.4+(3-k)*.8
		var a := -9.4+.2*(k%2)
		while a<to:
			var w := minf(.4,to-a)
			b(a+w*.5,y,-5.27,w-.012,.178,.13,TINTS[(k*2+roundi(a*7.3))%3])
			a += w
	b(.0,13.42,-5.27,18.9,.05,.19,"2#8b8474")
	bar(Vector3(9.5,13.42,-5.27),Vector3(12.3,12.66,-5.27),.10,"2#8b8474")

func stripe(from: Vector2,to: Vector2,width:=.13) -> void:
	var n := maxi(1,ceili(from.distance_to(to)/.6))
	for i in n:
		var p := from.lerp(to,float(i)/n)
		var q := from.lerp(to,float(i+1)/n)
		span(spot(p.x,p.y)+Vector3.UP*.006,spot(q.x,q.y)+Vector3.UP*.006,width,.012,LINE)

func markings() -> void:
	for run: Array in [[Vector2(-.05,-4.2),Vector2(.35,-1.05)],[Vector2(-.05,-4.1),Vector2(1.5,-1.0)],[Vector2(2.75,-4.2),Vector2(5.45,-1.15)],
			[Vector2(7.3,-4.35),Vector2(9.6,-1.5)],[Vector2(9.6,-1.5),Vector2(12.4,-1.25)],[Vector2(8.3,-1.0),Vector2(9.75,-1.62)]]:
		stripe(run[0],run[1])
	# 바퀴 멈춤턱
	for item: Array in [[10.6,-3.2]]:
		var turn := wall.basis*Basis(Vector3.UP,-.55 if item[0]<9. else -.25)
		piece(spot(item[0],item[1])+Vector3.UP*.05,Vector3(.60,.11,.14),"2#b1ada0",turn)

# 길가 도랑을 덮은 녹슨 철판과 낮은 턱
func gutter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2230
	var a := -3.6
	while a<12.6:
		var w := .96
		# 쇠살 덮개와 턱은 말뚝 못 미쳐 끝나고, 그 서쪽은 아스팔트가 이어진다(N238 H000·H315).
		var grate := a>-1.3
		if grate:
			span(spot(a,-.69),spot(a+w,-.69),.15,.09,"2#aca592")
			var p := spot(a,-.42)
			var q := spot(a+w-.02,-.42)
			var tint: String = [RUST,RUST,"2#4c3d38","2#5c4840"][rng.randi()%4]
			span(p+Vector3.UP*.012,q+Vector3.UP*.012,.36,.05,tint)
			for k in 4:
				var off := wall.basis.z*(-.12+k*.08)
				span(p+off+Vector3.UP*.04,q+off+Vector3.UP*.04,.022,.008,"3a2e2a")
		a += w

# 서쪽 빈터를 막은 접이식 나무 울타리. 갈색 말뚝과 줄, 돌단은 StoneNiche.gd에 있다.
func lattice() -> void:
	var from := Vector2(-4.6,-.95)
	var to := Vector2(-4.6,-4.6)
	const N := 13
	for i in N+1:
		var t := float(i)/N
		for lean: float in [-1.,1.]:
			var u := t+lean*2./N
			if u<-.001 or u>1.001:
				continue
			var p := from.lerp(to,t)
			var q := from.lerp(to,u)
			span(spot(p.x,p.y)+Vector3.UP*.12+wall.basis.x*lean*.012,spot(q.x,q.y)+Vector3.UP*.92+wall.basis.x*lean*.012,.045,.016,TWIG)
	for t: float in [0.,1.]:
		var p := from.lerp(to,t)
		piece(spot(p.x,p.y)+Vector3.UP*.52,Vector3(.05,1.04,.05),TWIG)
