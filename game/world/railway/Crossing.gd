class_name HareCrossing extends Node3D
## 서부 큰 건널목(N312·N319·N321·N314·N313). 굽은 선로와 자갈, 건널판과 턱, 차단기와 경보기, 전차선 철골을 만든다.
## 자리는 모두 건널목 틀로 적는다. s 는 아래쪽 선로를 따라 동북쪽, d 는 산 쪽이고 원점은 아래쪽 선로 가운데다.
## 소품 모양은 tools/mesh/street_crossing.py, 앞길의 오르막은 tools/world/road_grade.py 의 rail_ramp 가 만든다.
const ORIGIN := Vector3(192.35,3.740,-56.16)
const ALONG := Vector3(.8165,0,-.5774)
const ACROSS := Vector3(-.5774,0,-.8165)
const TILT := .0051
const START := -46.
const END := 44.
const STEP := .5
const HALF_GAUGE := .566
const PLATE := Vector2(-4.15,2.89)
const RAILS := ["w741234082","w679824249","w741237686"]
# 레일 단면. 옆으로, 머리 윗면에서 아래로. 첫 두 점 사이가 바퀴에 닳아 빛나는 면이다.
const HEAD := [Vector2(-.026,0.),Vector2(.026,0.)]
const BODY := [Vector2(.026,0.),Vector2(.0325,-.007),Vector2(.0325,-.034),Vector2(.009,-.048),Vector2(.008,-.118),Vector2(.0625,-.138),Vector2(.0625,-.152)]
const MAST := Vector2(-6.28,-2.61)
# 역 쪽 급전선이 넘어오는 끝점의 (s, d)와 높이
const FEEDER := Vector3(-36.7,-3.4,11.735)
const FAR_MAST := Vector2(-6.62,10.3)
# 차단기: 자리, 바닥 높이, 돌린 각. 앞의 둘은 Railway.gd 의 arms 와 짝을 이룬다.
const GATES := [[Vector2(-6.57,9.27),3.66,0.],[Vector2(6.81,-3.18),3.50,180.],[Vector2(-6.56,-3.16),3.50,0.],[Vector2(5.32,9.36),3.65,180.]]
const LIGHTS := [[Vector2(-6.71,-5.08),3.42,0.],[Vector2(7.74,-3.09),3.44,0.],[Vector2(-7.41,11.4),3.80,180.],[Vector2(6.54,9.13),3.65,180.]]
# 경보등의 렌즈: 옆, 앞뒤, 높이, 돌린 각, 켜지는 차례. street_crossing.py 의 LAMPS 와 같다.
const LAMPS := [[-.30,.10,2.32,0.,0],[.30,.10,2.32,0.,1],[-.30,-.10,2.32,180.,1],[.30,-.10,2.32,180.,0],[0.,.34,2.74,-62.,0]]
const STONES := ["6a6157","57504a","7b7368","46403a","8c8579","6b5848","524e4a"]
# 큰길 모퉁이의 판석. [철망 쪽 자리와 높이, 차도 쪽 자리와 높이]를 건널목에서 역 쪽으로 늘어놓는다.
const CORNER := [
	[Vector3(-3.65,-3.67,3.635),Vector3(-2.6,-3.9,3.605)],[Vector3(-4.4,-3.85,3.625),Vector3(-2.42,-4.5,3.56)],
	[Vector3(-5.2,-4.0,3.60),Vector3(-2.5,-5.1,3.50)],[Vector3(-5.8,-4.75,3.525),Vector3(-2.75,-5.8,3.42)],
	[Vector3(-6.35,-5.5,3.45),Vector3(-3.1,-6.4,3.362)],[Vector3(-6.75,-5.85,3.425),Vector3(-4.1,-7.4,3.292)],
	[Vector3(-7.2,-6.1,3.405),Vector3(-5.3,-8.2,3.25)],[Vector3(-8.5,-6.5,3.375),Vector3(-7.9,-9.0,3.105)],
	[Vector3(-10.,-6.9,3.345),Vector3(-9.8,-9.4,3.085)],[Vector3(-12.,-7.3,3.325),Vector3(-11.6,-9.7,3.07)],
	[Vector3(-14.,-7.8,3.27),Vector3(-14.2,-9.35,3.065)],[Vector3(-16.5,-8.5,3.09),Vector3(-16.5,-8.9,3.05)]]
# 앞쪽 양옆 막이판의 두 끝
const GUARDS := [[Vector2(-4.80,-2.38),Vector2(-5.54,-4.66)],[Vector2(5.39,-2.29),Vector2(7.33,-3.71)]]
const FENCE := [Vector3(-6.35,-5.36,3.40),Vector3(-7.22,-5.98,3.37),Vector3(-8.52,-6.38,3.345),Vector3(-10.02,-6.78,3.32),Vector3(-12.,-7.17,3.30),Vector3(-14.,-7.66,3.25)]
const CORNER_AREA := Rect2(177.,-58.,18.,20.)
var gear: HareStreetProps
var feet := PackedVector3Array()
var tracks: Array[PackedVector3Array] = []

static func world_at(s: float,d: float,y := 0.) -> Vector3:
	var p := ORIGIN+ALONG*s+ACROSS*d
	p.y = y
	return p

static func local_at(p: Vector3) -> Vector2:
	var q := p-ORIGIN
	return Vector2(q.x*ALONG.x+q.z*ALONG.z,q.x*ACROSS.x+q.z*ACROSS.z)

static func deck(s: float) -> float:
	return ORIGIN.y+TILT*s

## 선로 원자료를 0.5 m 마다 다시 나눠 꺾인 곳을 펴고, 건널목에서 레일 머리가 건널판 높이가 되게 낮춘다.
## 돌려주는 것은 (s, d, 레일 머리 높이)이며 s 가 작은 쪽부터 늘어선다.
static func smooth(rail: Dictionary) -> PackedVector3Array:
	var raw := PackedVector3Array()
	for pt: Array in rail.pts:
		var at := local_at(Vector3(pt[0],0,-float(pt[1])))
		if absf(at.x)<72. and absf(at.y)<30.:
			raw.append(Vector3(at.x,at.y,float(pt[2])+.41))
	if raw[0].x>raw[-1].x:
		raw.reverse()
	var first := maxf(START,raw[0].x)
	var out := PackedVector3Array()
	for i in range(floori((END-first)/STEP)+1):
		var s := first+i*STEP
		var here := lookup(raw,s)
		var total := 0.
		var mean := Vector2.ZERO
		for k in range(-14,15):
			var t := k*.9
			var weight := exp(-t*t/40.)
			var p := lookup(raw,s+t)
			mean += Vector2(p.y,p.z)*weight
			total += weight
		# 양 끝은 이웃 선로에 그대로 잇는다.
		var keep := smoothstep(0.,9.,minf(s-first,END-s))
		var d := lerpf(here.y,mean.x/total,keep)
		var y := lerpf(here.z,mean.y/total,keep)
		y = lerpf(deck(s)+.030,y,smoothstep(6.,42.,absf(s+.6)))
		out.append(Vector3(s,d,y))
	return out

static func lookup(line: PackedVector3Array,s: float) -> Vector3:
	if s<=line[0].x:
		return line[0]
	for i in range(1,line.size()):
		if line[i].x>=s:
			return line[i-1].lerp(line[i],inverse_lerp(line[i-1].x,line[i].x,s))
	return line[-1]

## 열차가 따라갈 점들. 원자료의 차례를 지키고 새 선로 구간만 갈아 끼운다.
static func route(rail: Dictionary) -> PackedVector3Array:
	var bed := smooth(rail)
	var fresh := PackedVector3Array()
	for p in bed:
		fresh.append(world_at(p.x,p.y,p.z))
	var out := PackedVector3Array()
	var done := false
	var last := INF
	for pt: Array in rail.pts:
		var at := Vector3(pt[0],float(pt[2])+.41,-float(pt[1]))
		var here := local_at(at)
		if absf(here.y)<30. and here.x>START and here.x<END:
			if not done:
				if last>0.:
					fresh.reverse()
				out.append_array(fresh)
				done = true
			continue
		last = here.x
		out.append(at)
	return out

## 새 선로가 맡는 범위. Tracks.gd 가 이 안에는 옛 침목과 레일을 놓지 않는다.
static func covers(id: String,at: Vector2) -> bool:
	var p := local_at(Vector3(at.x,0,at.y))
	return id in RAILS and p.x>START-.3 and p.x<END and absf(p.y-4.)<9.

## 옛 거리 자료에서 걷어낼 면인지 본다. 전선과 애자, 뒷길 도랑과 철망은 남긴다.
static func replaced(key: String,p: Vector3) -> bool:
	if key=="X_porcelain~v":
		return absf(local_at(p).x-10.3)<1.3 and local_at(p).y<10.5
	var at := local_at(p)
	if key.begins_with("X_wire") or key.begins_with("X_cable"):
		# 옛 급전선은 동쪽 끝이 허공에서 끊겨 있었다. 새 기둥 꼭대기로 다시 건다.
		return p.y>10.9 and at.x<14.5 and (at.x>FEEDER.x-.4 and absf(at.y+3.4)<.5 or at.x>-6.7 and absf(at.y-9.75)<.45)
	if at.x<START or at.x>END:
		return false
	if at.y>-2.6 and at.y<8.7 and (p.y<4.3 or absf(at.x)<16.):
		return true
	# 갈라져 나온 곁선로
	if at.x<-29. and at.y>5.9 and at.y<8.2-.24*(at.x+29.) and at.y<12. and p.y<3.9 and key in ["F_ballast~v","H_rail","X_conc_pole~v","X_steel~v"]:
		return true
	# 판석 모퉁이가 덮는 옛 연석과 배수로
	if key in ["W_kiso~v","F_hole~v","X_steel~v","F_line_white~v"] and p.y<3.6 and at.x>-15.4 and at.x<-5. and at.y>-9. and at.y<-6.2:
		return true
	if absf(at.x)>12. or at.y<-6.8 or at.y>13.:
		return false
	# 전선 세 줄을 받치는 꼭대기 가로대는 새 기둥이 이어받는다.
	if at.y>9. and at.x<-5. and p.y>12.9:
		return false
	if at.y<0.:
		return true
	if key=="X_steel~v" and p.y<5. and at.y>9.8 and at.y<10.4:
		return at.x>-7.4 and at.x<5.9
	if at.x>8.:
		return at.y<9.5
	return key in ["X_paint~v","X_lamp_red~v","X_plate~v","X_transformer~v","X_conc_pole~v","X_steel~v"] and p.y>4. or at.y<10.2

## 옛 거리 자료 한 조각에서 새것으로 바꾼 면을 뺀다.
static func clear(src: ArrayMesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	var changed := false
	for j in src.get_surface_count():
		var mat := src.surface_get_material(j)
		var data := src.surface_get_arrays(j)
		if not mat.resource_name.begins_with("X_grass"):
			var pts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
			var keep := PackedInt32Array()
			for i in range(0,indices.size(),3):
				if not replaced(mat.resource_name,(pts[indices[i]]+pts[indices[i+1]]+pts[indices[i+2]])/3.):
					keep.append_array([indices[i],indices[i+1],indices[i+2]])
			if keep.size()!=indices.size():
				changed = true
				if keep.is_empty():
					continue
				data[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		out.surface_set_material(out.get_surface_count()-1,mat)
	return out if changed else src

func build(world: Dictionary,stones: Texture2D,skins: Array) -> void:
	name = "Crossing"
	gear = HareStreetProps.new()
	add_child(gear)
	for id: String in RAILS:
		for rail: Dictionary in world.rails:
			if rail.id==id:
				tracks.append(smooth(rail))
	for i in tracks.size():
		rails(tracks[i],i==2)
		ties(i)
	ballast(stones)
	gravel()
	gear.put("xing_base",place(Vector2.ZERO,ORIGIN.y)*Transform3D(Basis(Vector3.BACK,TILT),Vector3.ZERO))
	masts()
	goods()
	corner(skins)
	fence()
	gear.finish()

## 건널목 틀에 맞춘 자리. 돌린 각은 위에서 볼 때 반시계 방향(도)이다.
static func place(at: Vector2,y: float,yaw := 0.) -> Transform3D:
	return Transform3D(Basis(ALONG,Vector3.UP,-ACROSS)*Basis(Vector3.UP,deg_to_rad(yaw)),world_at(at.x,at.y,y))

func stand(key: String,at: Vector2,y: float,yaw := 0.,solid := true) -> void:
	gear.put(key,place(at,y,yaw))
	if solid:
		feet.append(world_at(at.x,at.y,y))

# ---------------------------------------------------------------- 선로

func rails(line: PackedVector3Array,branch: bool) -> void:
	var body := SurfaceTool.new()
	var crown := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	crown.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 312
	for side: float in [-1.,1.]:
		var rings: Array[Transform3D] = []
		var tones := PackedFloat32Array()
		for i in line.size():
			# 갈라지는 곳에서는 안쪽 레일이 본선 레일을 넘지 않는다.
			if branch and i<4:
				continue
			var a := line[maxi(i-1,0)]
			var b := line[mini(i+1,line.size()-1)]
			var way := (world_at(b.x,b.y,b.z)-world_at(a.x,a.y,a.z)).normalized()
			var out := way.cross(Vector3.UP).normalized()*side
			var edge := smoothstep(0.,6.,minf(line[i].x-line[0].x,line[-1].x-line[i].x))
			var at := world_at(line[i].x,line[i].y,line[i].z)+out*lerpf(.5335,HALF_GAUGE,edge)
			rings.append(Transform3D(Basis(out,out.cross(way)*side,way),at))
			tones.append(rng.randf_range(.78,1.12))
		for part: Array in [[HEAD,crown],[BODY,body],[mirror(),body]]:
			var shape: Array = part[0]
			var tool: SurfaceTool = part[1]
			for i in rings.size()-1:
				for j in shape.size()-1:
					strip(tool,rings[i],rings[i+1],shape[j],shape[j+1],tones[i],tones[i+1],side)
	for item: Array in [[body,"4f382b",.9,.1],[crown,"a8a39a",.30,.85]]:
		var node := MeshInstance3D.new()
		node.mesh = (item[0] as SurfaceTool).commit()
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(item[1])
		paint.roughness = item[2]
		paint.metallic = item[3]
		paint.vertex_color_use_as_albedo = true
		node.material_override = paint
		add_child(node)

static func mirror() -> Array:
	var out := []
	for i in range(BODY.size()-1,-1,-1):
		out.append(Vector2(-BODY[i].x,BODY[i].y))
	return out

static func strip(tool: SurfaceTool,a: Transform3D,b: Transform3D,p: Vector2,q: Vector2,ta: float,tb: float,side: float) -> void:
	var slope := (q-p).normalized()
	var face := Vector3(-slope.y,slope.x,0)
	var pts := [a*Vector3(p.x,p.y,0),b*Vector3(p.x,p.y,0),b*Vector3(q.x,q.y,0),a*Vector3(q.x,q.y,0)]
	var outs := [a.basis*face,b.basis*face]
	var order := [0,1,2,0,2,3] if side>0. else [0,2,1,0,3,2]
	for k: int in order:
		var first := k==0 or k==3
		var tone := ta if first else tb
		tool.set_normal(outs[0] if first else outs[1])
		tool.set_color(Color(tone,tone,tone))
		tool.add_vertex(pts[k])

func ties(i: int) -> void:
	var line := tracks[i]
	var rng := RandomNumberGenerator.new()
	rng.seed = 97+i
	var s := line[0].x+.3
	while s<line[-1].x:
		var p := lookup(line,s)
		var q := lookup(line,s+.5)
		var turn := rad_to_deg(atan2(q.y-p.y,.5))
		s += .6
		if p.x>PLATE.x+.1 and p.x<PLATE.y-.1:
			continue
		# 갈라지는 자리의 곁선로 침목은 본선 침목이 대신한다.
		if i==2 and p.y-lookup(tracks[1],p.x).y<2.1:
			continue
		var tone := Color.WHITE*rng.randf_range(.82,1.06)
		gear.put("xing_tie",place(Vector2(p.x,p.y),p.z,turn+rng.randf_range(-.7,.7)),tone.to_html(false))

## 자갈 윗면의 높이. 선로 밑은 평평하고 바깥은 비탈로 내려가며, 두 선로 사이는 조금 꺼진다.
func bed(s: float,d: float) -> float:
	var best := -INF
	for i in tracks.size():
		if s<tracks[i][0].x or s>tracks[i][-1].x:
			continue
		var p := lookup(tracks[i],s)
		var gap := absf(d-p.y)
		var level := p.z-.186
		var y := level-maxf(gap-1.42,0.)*.55
		if i<2 and (d>p.y if i==0 else d<p.y):
			y = level-.09*smoothstep(1.2,2.6,gap)
		# 차단기와 기둥이 서는 앞쪽은 자갈을 넓게 깐다.
		if i==0 and d<p.y:
			var wide := maxf(1.-smoothstep(2.6,4.4,absf(s+6.6)),1.-smoothstep(2.6,4.2,absf(s-6.4)))
			y = level-maxf(gap-1.42,0.)*lerpf(.55,.035,wide)-.55*wide*maxf(gap-3.3,0.)
		best = maxf(best,y)
	return best

func ballast(stones: Texture2D) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.seed = 319
	noise.frequency = .9
	const LOW := -4.4
	const FINE := .25
	var rows := 84
	var columns := roundi((END-START)/STEP)
	for i in columns+1:
		var s := START+i*STEP
		for j in rows+1:
			var d := LOW+j*FINE
			var y := bed(s,d)
			var p := world_at(s,d,(y if is_finite(y) else 2.5)+noise.get_noise_2d(s*2.,d*2.)*.035)
			tool.add_vertex(p)
	for i in columns:
		for j in rows:
			var a := i*(rows+1)+j
			for k: int in [a,a+1,a+rows+1,a+1,a+rows+2,a+rows+1]:
				tool.add_index(k)
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	if stones:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/TrackBed.gdshader")
		mat.set_shader_parameter("stones",stones)
		mat.set_shader_parameter("base",true)
		mat.set_shader_parameter("tone",Color(.70,.60,.52))
		node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

## 건널목 가까이의 돌은 하나하나 모형이다. 멀어지면 그림만 남긴다.
func gravel() -> void:
	var pile := HareStreetProps.new()
	add_child(pile)
	var rng := RandomNumberGenerator.new()
	rng.seed = 321
	var s := -23.
	while s<22.:
		var gap := maxf(PLATE.x-s,s-PLATE.y)
		var count := 0 if gap<-1. else roundi(12.6*.5*lerpf(250.,90.,smoothstep(8.,18.,gap)))
		for k in count:
			var at := Vector2(s+rng.randf()*.5,rng.randf_range(-3.9,8.7))
			if at.x>PLATE.x-.12 and at.x<PLATE.y+.12:
				continue
			# 차도 쪽 턱과 경사 차로를 피한다.
			if at.y<-1.55 and (at.x>road(at.y).x-.30 and at.x<road(at.y).y+.30):
				continue
			if at.y>1.6 and at.y<5. and at.x>PLATE.x-.36 and at.x<PLATE.y+.36:
				continue
			if at.y>7.9 and at.x>-4.9 and at.x<3.6:
				continue
			var skip := false
			for i in 2:
				var p := lookup(tracks[i],at.x)
				var off := absf(at.y-p.y)
				if absf(off-HALF_GAUGE)<.10 or off<1.02 and absf(fposmod(at.x-tracks[i][0].x-.3+.3,.6)-.3)<.125 and rng.randf()<.93:
					skip = true
			if skip:
				continue
			var size := rng.randf_range(.017,.036)
			var turn := Basis.from_euler(Vector3(rng.randf_range(-.7,.7),rng.randf()*TAU,rng.randf_range(-.7,.7))).scaled(Vector3.ONE*size)
			var shade := Color(STONES[rng.randi()%STONES.size()]).srgb_to_linear()*rng.randf_range(.72,1.12)
			pile.put(["xing_rock_a","xing_rock_b","xing_rock_c"][k%3],Transform3D(turn,world_at(at.x,at.y,bed(at.x,at.y)+size*.22)),shade.to_html(false))
		s += .5
	pile.finish()
	for node: GeometryInstance3D in pile.get_children():
		node.visibility_range_end = 32.
		node.visibility_range_end_margin = 4.

## 건널목 앞 차도의 두 가장자리. 큰길로 갈수록 벌어진다.
static func road(d: float) -> Vector2:
	return Vector2(-4.42-maxf(-1.6-d,0.)*.42,3.14+maxf(-1.6-d,0.)*1.02)

# ---------------------------------------------------------------- 판석 모퉁이와 철망

## 판석을 촘촘히 나눈 단면. 0 이 철망 쪽, 1 이 차도 쪽이다.
static func corner_row(u: float) -> Array:
	var last := CORNER.size()-1
	var i := clampi(floori(u),0,last-1)
	var out := []
	for side in 2:
		var pre: Vector3 = CORNER[maxi(i-1,0)][side]
		var a: Vector3 = CORNER[i][side]
		var b: Vector3 = CORNER[i+1][side]
		var post: Vector3 = CORNER[mini(i+2,last)][side]
		out.append(a.cubic_interpolate(b,pre,post,u-i))
	return out

## 판석 위의 발 높이. 판석 밖이면 원래 바닥을 그대로 돌려준다.
static func corner_floor(flat: Vector2,ground: float) -> float:
	var at := local_at(Vector3(flat.x,0,flat.y))
	if at.y>-3.6 or at.x>-2.3:
		return ground
	for i in CORNER.size()-1:
		var a: Vector3 = CORNER[i][0]
		var b: Vector3 = CORNER[i+1][0]
		var c: Vector3 = CORNER[i+1][1]
		var d: Vector3 = CORNER[i][1]
		for tri: Array in [[a,b,c],[a,c,d]]:
			var p := Vector2(tri[0].x,tri[0].y)
			var q := Vector2(tri[1].x,tri[1].y)-p
			var r := Vector2(tri[2].x,tri[2].y)-p
			var area := q.cross(r)
			var u := (at-p).cross(r)/area
			var v := q.cross(at-p)/area
			if u>=-.002 and v>=-.002 and u+v<=1.002:
				return tri[0].z+u*(tri[1].z-tri[0].z)+v*(tri[2].z-tri[0].z)
	return ground

func corner(skins: Array) -> void:
	const SPLIT := 6
	const ACROSS_CELLS := 12
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := (CORNER.size()-1)*SPLIT
	var run := 0.
	var before := Vector2.INF
	for i in count+1:
		var row := corner_row(float(i)/SPLIT)
		var a: Vector3 = row[0]
		var b: Vector3 = row[1]
		var rim := Vector2(b.x,b.y)
		if before.is_finite():
			run += before.distance_to(rim)
		before = rim
		# 마지막 두 줄은 차도 쪽으로 선 옆면이다. 모서리가 둥글게 번지지 않게 점을 따로 둔다.
		for j in ACROSS_CELLS+3:
			var p := a.lerp(b,minf(float(j)/ACROSS_CELLS,1.))
			if j>ACROSS_CELLS+1:
				p.z -= .09
			tool.set_uv(Vector2(p.x,p.y))
			tool.set_uv2(Vector2(Vector2(p.x,p.y).distance_to(rim),run))
			tool.set_color(Color(1.-smoothstep(0.,.16,float(j)/ACROSS_CELLS),0,0))
			tool.add_vertex(world_at(p.x,p.y,p.z))
	for i in count:
		for j in ACROSS_CELLS+2:
			if j==ACROSS_CELLS:
				continue
			var k := i*(ACROSS_CELLS+3)+j
			var n := k+ACROSS_CELLS+3
			for v: int in [k,k+1,n,k+1,n+1,n]:
				tool.add_index(v)
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Flagstone.gdshader")
	mat.set_shader_parameter("grain",skins[0])
	mat.set_shader_parameter("stain",skins[1])
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	stand("xing_turn_sign",Vector2(-3.92,-5.57),3.45,176.)
	gear.put("xing_drain",place(Vector2(-3.55,-7.62),3.277,-42.)*Transform3D(Basis(Vector3.RIGHT,.035),Vector3.ZERO))
	gear.put("xing_height_plate",place(Vector2(-8.28,-4.81),6.10,0.))

## 막이판 앞에서 멈춘다. 차단기가 열려 있어도 남는다.
static func by_guard(flat: Vector2) -> bool:
	var at := local_at(Vector3(flat.x,0,flat.y))
	for pair: Array in GUARDS:
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at,pair[0],pair[1]))<.30:
			return true
	return false

## 철망을 지나가지 못하게 한다.
static func blocked(flat: Vector2) -> bool:
	var at := local_at(Vector3(flat.x,0,flat.y))
	if at.y>-3.5 or at.x>-4.9:
		return false
	var before := Vector2(-5.25,-3.95)
	for p: Vector3 in FENCE:
		var next := Vector2(p.x,p.y)
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at,before,next))<.28:
			return true
		before = next
	return false

## 판석 안쪽 끝을 따라 서는 낮은 철망과 그 뒤의 마른 풀
func fence() -> void:
	var line := FENCE
	var reach := 0.
	var grass := preload("res://world/buildings/Border.gd").new()
	grass.rng.seed = 319
	for i in line.size()-1:
		var a: Vector3 = line[i]
		var b: Vector3 = line[i+1]
		var flat := Vector2(b.x-a.x,b.y-a.y)
		var length := flat.length()
		var count := maxi(1,roundi(length/2.))
		for k in count:
			var p := a.lerp(b,float(k)/count)
			gear.put("xing_fence",place(Vector2(p.x,p.y),p.z,rad_to_deg(flat.angle()))*Transform3D(Basis.from_scale(Vector3(length/count/2.,1,1)),Vector3.ZERO))
		# 선로 쪽
		var side := Vector2(flat.y,-flat.x)/length
		for k in roundi(length*30.):
			var t := grass.rng.randf()
			var back: float = grass.rng.randf_range(-.04,1.3)
			var foot := Vector2(a.x,a.y).lerp(Vector2(b.x,b.y),t)+side*back
			var thick := clampf(1.-absf(reach+t*length-2.6)/3.6,.16,1.)
			if grass.rng.randf()>thick:
				continue
			var tint := Color("7c7a45").lerp(Color("b99a5c"),grass.rng.randf()).lerp(Color("55702f"),.7*thick*grass.rng.randf())
			var height: float = grass.rng.randf_range(.30,.78)*(.6+.5*thick)
			var root := world_at(foot.x,foot.y,lerpf(a.z,b.z,t)-.03)
			for j in 11:
				grass.leaf(root,Vector3.RIGHT.rotated(Vector3.UP,j*2.39+k),height,grass.rng.randf_range(.07,.30),.017,tint)
		reach += length
	var clumps := MeshInstance3D.new()
	clumps.mesh = grass.mesh_from_faces()
	clumps.visibility_range_end = 60.
	add_child(clumps)

# ---------------------------------------------------------------- 기둥과 기기

func masts() -> void:
	const TALL := Vector3(1,.86,1)
	for at: Vector2 in [MAST,FAR_MAST]:
		var turn := 90. if at==MAST else -90.
		var y := 3.40 if at==MAST else 3.55
		gear.put("xing_ohl_mast",place(at,y,turn)*Transform3D(Basis.from_scale(TALL),Vector3.ZERO))
		feet.append(world_at(at.x,at.y,y))
	var way := FAR_MAST-MAST
	gear.put("xing_ohl_beam",place(MAST,9.75,rad_to_deg(way.angle()))*Transform3D(Basis.from_scale(Vector3(way.length()/13.,1,1)),Vector3.ZERO))
	gear.put("xing_wood_pole",place(Vector2(8.82,-3.1),3.42)*Transform3D(Basis.from_scale(Vector3(1.1,.75,1.1)),Vector3.ZERO))
	gear.put("xing_wood_pole",place(Vector2(-8.28,-4.65),3.36)*Transform3D(Basis.from_scale(Vector3(1,.92,1)),Vector3.ZERO))
	feet.append(world_at(8.82,-3.1,3.42))
	feet.append(world_at(-8.28,-4.65,3.36))

## 급전선 두 줄. 역 쪽 끝점에서 앞 기둥 꼭대기를 거쳐 동쪽 철골의 팔 끝까지 잇는다.
func feeders(ends: PackedVector3Array) -> void:
	var lines := HareStreetProps.new()
	add_child(lines)
	for i in mini(2,ends.size()):
		var side := .56 if i==0 else -.56
		var top := world_at(MAST.x,MAST.y+side,3.40+.86*(11.0-side*.2+.19))
		lines.wire(world_at(FEEDER.x,FEEDER.y+side*.2,FEEDER.z),top,.45,.024)
		lines.wire(top,ends[i],.42,.024)
	lines.finish()

func goods() -> void:
	for item: Array in GATES:
		stand("xing_gate",item[0],item[1],item[2])
	for item: Array in LIGHTS:
		stand("xing_light",item[0],item[1],item[2])
	stand("xing_guard",Vector2(-5.17,-3.52),3.50,72.,false)
	stand("xing_guard",Vector2(6.36,-3.0),3.50,-36.,false)
	stand("xing_stop_sign",Vector2(-6.86,-4.2),3.42,8.)
	stand("xing_stop_sign",Vector2(-8.52,8.68),3.55,188.)
	stand("xing_mesh_low",Vector2(-5.80,-4.88),3.40,49.,false)
	for item: Array in [[7.38,2.12,200.],[7.12,4.27,-70.],[9.95,4.13,160.],[9.23,8.2,-100.],[-9.13,-2.06,10.],[-11.2,2.6,20.]]:
		stand("xing_track_lamp",Vector2(item[0],item[1]),bed(item[0],item[1])-.02,item[2],false)
	for item: Array in [[15.72,9.55],[17.35,9.62]]:
		stand("xing_cabinet",Vector2(item[0],item[1]),3.62,0.,false)

## 차단봉과 켜지는 등을 Railway.gd 에 넘긴다. 봉은 [넷], 등은 두 차례로 나눈다.
static func moving(owner: Node3D,lights: Array[Node3D]) -> Array[Node3D]:
	var arms: Array[Node3D] = []
	for i in GATES.size():
		var item: Array = GATES[i]
		var arm := Node3D.new()
		arm.transform = place(item[0],item[1],item[2])*Transform3D(Basis.IDENTITY,Vector3(.245,.98,.02))
		owner.add_child(arm)
		arms.append(arm)
		var pole := MeshInstance3D.new()
		pole.mesh = HareStreetProps.mesh("xing_arm_in" if i==2 else "xing_arm")
		arm.add_child(pole)
		if i==2:
			# 위로 전차선이 지나는 앞쪽 하나는 가운데에서 꺾여 바깥 절반이 늘 누워 있다.
			var tip := MeshInstance3D.new()
			tip.name = "Tip"
			tip.mesh = HareStreetProps.mesh("xing_arm_out")
			tip.position = Vector3(3.35,0,0)
			arm.add_child(tip)
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color("ff381d")
	var lens := SphereMesh.new()
	lens.radius = .112
	lens.height = .224
	lens.radial_segments = 20
	lens.rings = 8
	for item: Array in LIGHTS:
		for spot: Array in LAMPS:
			var lamp := MeshInstance3D.new()
			lamp.mesh = lens
			lamp.material_override = red
			lamp.transform = place(item[0],item[1],item[2])*Transform3D(Basis(Vector3.UP,deg_to_rad(spot[3])),Vector3(spot[0],spot[2],spot[1]))*Transform3D(Basis.from_scale(Vector3(1,1,.42)),Vector3(0,0,.012))
			lights[int(spot[4])].add_child(lamp)
	return arms

## 봉 넷을 함께 여닫는다. open 은 0 이 닫힘, 1 이 열림이다.
static func swing(arms: Array[Node3D],rest: Array[Basis],open: float) -> void:
	for i in arms.size():
		arms[i].basis = rest[i]*Basis(Vector3.BACK,1.514*open)
		if arms[i].has_node("Tip"):
			(arms[i].get_node("Tip") as Node3D).rotation.z = -1.49*open
