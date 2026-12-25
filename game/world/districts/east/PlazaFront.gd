extends "res://world/districts/east/ShrineSteps.gd"
## N296·N283·N282·N293 본통 어귀 은행 앞 쉼터. 흰 타일을 붙인 낮은 담과 걸터앉는 단,
## 타일을 두른 대좌와 물결을 새긴 화강암 판, 부채꼴 잔돌 포장, 둥근 화분과 돌 의자, 전화 부스.
## 담 앞선은 다섯 지점 방위로 구한 WestRoad.gd의 선이고, 높이와 화분 자리는 사진 비례로 추정했다.
## 원본의 앉은 동상은 실존 인물이라 본뜨지 않고, 같은 크기로 지어낸 청동(여행 가방과 양산, 고양이)을 놓았다.
const FROM := Vector2(244.35,-69.0)
const TO := Vector2(230.9,-59.95)
const OUTER := .30
const TALL := .50
const GAP := .16
const SEAT := .36
const SEAT_TALL := .27
# 대좌의 네 모서리. 담을 따라 서쪽으로 간 거리와 담에서 안쪽 거리로 적는다(앞 안쪽, 앞 큰길 쪽, 뒤 큰길 쪽, 뒤 안쪽)
const PLINTH := [Vector2(.66,2.55),Vector2(-.02,-.02),Vector2(3.45,-.02),Vector2(3.70,2.12)]
const PLINTH_TALL := .60
const CELL := .108
const FAN := [Vector2(.4,.86),Vector2(16.0,.86),Vector2(16.0,3.35),Vector2(10.6,3.45),Vector2(7.6,4.45),Vector2(.4,4.55)]
const STOOLS := [Vector2(3.95,2.25),Vector2(6.35,1.25),Vector2(7.1,1.75)]
# 담을 따라 서쪽으로 간 거리, 담에서 안쪽 거리, 심은 것
const POTS := [[4.55,3.10,"flower"],[6.45,3.05,"grass"],[7.75,2.75,"flower"],[8.85,2.35,"grass"],
	[10.8,2.45,"flower"],[12.3,2.35,"grass"],[9.75,1.45,"flower"]]
const BOOTH := Vector2(15.35,1.75)
const LINE_WEST := [Vector2(227.48,-62.15),Vector2(226.12,-61.47),Vector2(224.43,-60.37),Vector2(220.80,-57.65)]
const WORN := "626367"
const FAINT := "56575a"
const SCOOTER := Vector2(3.75,3.35)
const GRANITE := ["7b7b78","6f6e68","8a8a86"]
var pave: Texture2D
var ground: Callable
var levels := {}
var u := Vector2.ZERO
var back := Vector2.ZERO
var length := 0.

func build_front(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	pave = village.surface_texture("Concrete034")
	ground = height
	length = FROM.distance_to(TO)
	u = (TO-FROM)/length
	back = Vector2(-u.y,u.x)
	if back.y<0:
		back = -back
	low_wall()
	plinth()
	fan()
	stools()
	pots()
	booth()
	var gear := HareStreetProps.new()
	add_child(gear)
	park(gear)
	rail_boards()
	white_line()
	gear.finish()
	finish_tubes(tubes,20)
	wall = Transform3D.IDENTITY
	close("PlazaFront_")
	finish_cards("PlazaFrontLeaves",90.)

func spot(a: float,d: float) -> Vector3:
	var p := FROM+u*a+back*d
	return Vector3(p.x,level(p,ground,levels),p.y)

func guard_line(a: Vector3,c: Vector3) -> void:
	var count := maxi(1,ceili(a.distance_to(c)/.4))
	for i in count+1:
		feet.append(a.lerp(c,float(i)/count))

func tile(kind: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/PlazaTile.gdshader")
	mat.set_shader_parameter("kind",kind)
	mat.set_shader_parameter("grain",pave)
	return mat

# 네 점은 바깥에서 보아 반시계 방향으로 받는다. 엔진은 시계 방향을 앞면으로 그리므로 뒤집어 넣는다. UV는 미터, UV2.x는 바닥에서 잰 높이.
func quad(tool: SurfaceTool,p: Array,uv: Array,rise: Array) -> void:
	var normal: Vector3 = ((p[1] as Vector3)-(p[0] as Vector3)).cross((p[2] as Vector3)-(p[0] as Vector3)).normalized()
	for k: int in [0,2,1,0,3,2]:
		tool.set_normal(normal)
		tool.set_uv(uv[k])
		tool.set_uv2(Vector2(rise[k],0))
		tool.add_vertex(p[k])

func add_mesh(tool: SurfaceTool,mat: Material,label: String,shadow := true) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = tool.commit()
	node.material_override = mat
	node.visibility_range_end = 160.
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# 타일을 붙인 긴 상자. a0..a1 구간을 d0..d1 깊이, tall 높이로 세운다.
func tiled(tool: SurfaceTool,a0: float,a1: float,d0: float,d1: float,tall: float) -> void:
	var parts := maxi(1,roundi((a1-a0)/1.35))
	for i in parts:
		var x0 := lerpf(a0,a1,float(i)/parts)
		var x1 := lerpf(a0,a1,(i+1.)/parts)
		var f0 := spot(x0,d0); var f1 := spot(x1,d0)
		var r0 := spot(x0,d1); var r1 := spot(x1,d1)
		# 윗면은 앞뒤가 같은 높이다.
		var h0 := maxf(f0.y,r0.y)+tall
		var h1 := maxf(f1.y,r1.y)+tall
		var top := [Vector3(f0.x,h0,f0.z),Vector3(f1.x,h1,f1.z),Vector3(r1.x,h1,r1.z),Vector3(r0.x,h0,r0.z)]
		var sunk := Vector3.UP*.12
		quad(tool,[top[1],top[0],f0-sunk,f1-sunk],
			[Vector2(x1,0),Vector2(x0,0),Vector2(x0,tall+.12),Vector2(x1,tall+.12)],[tall,tall,-.12,-.12])
		quad(tool,[top[3],top[2],r1-sunk,r0-sunk],
			[Vector2(x0,0),Vector2(x1,0),Vector2(x1,tall+.12),Vector2(x0,tall+.12)],[tall,tall,-.12,-.12])
		quad(tool,[top[0],top[1],top[2],top[3]],
			[Vector2(x0,0),Vector2(x1,0),Vector2(x1,d1-d0),Vector2(x0,d1-d0)],[tall,tall,tall,tall])
		if i==0:
			quad(tool,[top[0],top[3],r0-sunk,f0-sunk],
				[Vector2(0,0),Vector2(d1-d0,0),Vector2(d1-d0,tall+.12),Vector2(0,tall+.12)],[tall,tall,-.12,-.12])
		if i==parts-1:
			quad(tool,[top[2],top[1],f1-sunk,r1-sunk],
				[Vector2(0,0),Vector2(d1-d0,0),Vector2(d1-d0,tall+.12),Vector2(0,tall+.12)],[tall,tall,-.12,-.12])

func low_wall() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tiled(tool,3.40,length,0.,OUTER,TALL)
	# 대좌 서쪽부터 안쪽에 한 단 낮은 걸터앉는 단이 붙는다. 사이는 좁은 도랑이다.
	tiled(tool,3.60,length-.05,OUTER+GAP,OUTER+GAP+SEAT,SEAT_TALL)
	tool.generate_tangents()
	add_mesh(tool,tile(0),"PlazaWall")
	guard_line(spot(0,.15),spot(length,.15))
	guard_line(spot(3.4,.62),spot(length-.05,.62))
	for i in 12:
		var a := lerpf(3.4,length-.1,i/12.)
		var c := lerpf(3.4,length-.1,(i+1)/12.)
		span(spot(a,OUTER+GAP*.5)+Vector3.UP*.05,spot(c,OUTER+GAP*.5)+Vector3.UP*.05,GAP+.02,.06,"3b3a35")

# 대좌 위의 한 점. s 는 안쪽 0 에서 큰길 1, t 는 앞 0 에서 뒤 1, y 는 땅에서 잰 높이
var plinth_floor := 0.
func on_plinth(s: float,t: float,y: float) -> Vector3:
	var flat: Vector2 = (PLINTH[0] as Vector2).lerp(PLINTH[1],s).lerp((PLINTH[3] as Vector2).lerp(PLINTH[2],s),t)
	var p := FROM+u*flat.x+back*flat.y
	return Vector3(p.x,plinth_floor+y,p.y)

# 다섯 줄로 붙인 쪼갠 돌 타일의 상자. 맨 윗줄과 모서리 줄, 윗면은 매끈한 타일이다(사용자 사진).
func plinth() -> void:
	plinth_floor = -INF
	for p: Vector2 in PLINTH:
		plinth_floor = maxf(plinth_floor,spot(p.x,p.y).y)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
	for i in 4:
		var a: Vector2 = ring[i]
		var c: Vector2 = ring[(i+1)%4]
		var ta := on_plinth(a.x,a.y,PLINTH_TALL)
		var tc := on_plinth(c.x,c.y,PLINTH_TALL)
		# 타일이 잘리지 않게 폭을 장수에 맞춘다.
		var count := roundf(ta.distance_to(tc)/CELL)
		var wide := count*CELL
		var deep := PLINTH_TALL+.20
		var down := Vector3.UP*deep
		slate(tool,[tc,ta,ta-down,tc-down],[Vector2(wide,0),Vector2.ZERO,Vector2(0,deep),Vector2(wide,deep)],count)
		guard_line(on_plinth(lerpf(a.x,.5,.1),lerpf(a.y,.5,.1),0),on_plinth(lerpf(c.x,.5,.1),lerpf(c.y,.5,.1),0))
	var across := roundf(on_plinth(0,0,0).distance_to(on_plinth(1,0,0))/CELL)*CELL
	var along := roundf(on_plinth(0,0,0).distance_to(on_plinth(0,1,0))/CELL)*CELL
	slate(tool,[on_plinth(0,0,PLINTH_TALL),on_plinth(1,0,PLINTH_TALL),on_plinth(1,1,PLINTH_TALL),on_plinth(0,1,PLINTH_TALL)],
		[Vector2.ZERO,Vector2(across,0),Vector2(across,along),Vector2(0,along)],0.)
	tool.generate_tangents()
	add_mesh(tool,tile(4),"PlazaPlinth")
	feet.append(on_plinth(.5,.5,0))
	carved()
	footing()
	bronze()

func slate(tool: SurfaceTool,p: Array,uv: Array,count: float) -> void:
	var normal: Vector3 = ((p[1] as Vector3)-(p[0] as Vector3)).cross((p[2] as Vector3)-(p[0] as Vector3)).normalized()
	for k: int in [0,2,1,0,3,2]:
		tool.set_normal(normal)
		tool.set_uv(uv[k])
		tool.set_uv2(Vector2((p[k] as Vector3).y-plinth_floor,count))
		tool.add_vertex(p[k])

# 두 단으로 놓인 화강암. 안쪽 절반은 밀려오는 물결을 거칠게 새겼고, 큰길 쪽은 둥글게 솟은 물가다.
const SLAB_S := Vector2(.11,.88)
const SLAB_T := Vector2(.065,.95)
const LOWER := .14
func shore(s: float,t: float) -> float:
	# 물결과 물가가 만나는 턱. 앞에서는 가운데보다 안쪽, 뒤로 갈수록 큰길 쪽이다.
	return .40+.13*t+.035*sin(t*7.+.6)+.012*sin(t*23.)-s

func slab_rise(s: float,t: float,noise: FastNoiseLite) -> float:
	var gap := shore(s,t)
	if gap<0.:
		var far := clampf(-gap/.58,0.,1.)
		return .165+.13*sin(PI*pow(far,.72)*.86)-.03*absf(t-.45)+.004*noise.get_noise_2d(s*60.,t*60.)
	# 턱 바로 앞에서 말려 오르는 물마루와 그 뒤의 잔물결
	var roll := .075*exp(-pow((gap-.045)/.035,2.))
	var swell := .022*sin((gap*2.1+.10*noise.get_noise_2d(s*6.,t*6.))*TAU*2.2)
	return .125+roll+swell*smoothstep(.02,.12,gap)+.026*noise.get_noise_2d(s*15.,t*6.)+.006*noise.get_noise_2d(s*60.,t*26.)

func carved() -> void:
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.seed = 296
	noise.frequency = .6
	const N := 60
	const M := 44
	var put := func(p: Vector3,wave: float) -> void:
		stone.set_color(Color(wave,0,0))
		stone.set_uv(Vector2(p.x,p.z))
		stone.add_vertex(p)
	# 아랫단과 윗단의 옆면. 윗단은 1.2 cm 안으로 들어가고 앞면의 윗선이 물결을 따라 오르내린다.
	var ring := [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
	var at := func(q: Vector2,inset: float) -> Vector2:
		return Vector2(lerpf(SLAB_S.x+inset,SLAB_S.y-inset,q.x),lerpf(SLAB_T.x+inset,SLAB_T.y-inset,q.y))
	for i in 4:
		for k in N:
			var a: Vector2 = (ring[i] as Vector2).lerp(ring[(i+1)%4],float(k)/N)
			var c: Vector2 = (ring[i] as Vector2).lerp(ring[(i+1)%4],(k+1.)/N)
			for step in 2:
				var inset := .006*step
				var qa: Vector2 = at.call(a,inset)
				var qc: Vector2 = at.call(c,inset)
				var low := PLINTH_TALL-.01 if step==0 else PLINTH_TALL+LOWER
				var ha := PLINTH_TALL+LOWER-.006 if step==0 else low+slab_rise(a.x,a.y,noise)
				var hc := PLINTH_TALL+LOWER-.006 if step==0 else low+slab_rise(c.x,c.y,noise)
				var p := [on_plinth(qc.x,qc.y,hc),on_plinth(qa.x,qa.y,ha),on_plinth(qa.x,qa.y,low),on_plinth(qc.x,qc.y,low)]
				stone.set_smooth_group(-1)
				for v: int in [0,2,1,0,3,2]:
					put.call(p[v],0.)
	for i in 1:
		var p := []
		for q: Vector2 in ring:
			var v: Vector2 = at.call(q,0.)
			p.append(on_plinth(v.x,v.y,PLINTH_TALL+LOWER-.006))
		stone.set_smooth_group(-1)
		for v: int in [0,2,1,0,3,2]:
			put.call(p[v],0.)
	stone.set_smooth_group(1)
	for j in M:
		for i in N:
			var quad_at := []
			for q: Vector2 in [Vector2(i,j),Vector2(i+1,j),Vector2(i+1,j+1),Vector2(i,j+1)]:
				var v := Vector2(q.x/N,q.y/M)
				var w: Vector2 = at.call(v,.006)
				quad_at.append([on_plinth(w.x,w.y,PLINTH_TALL+LOWER+slab_rise(v.x,v.y,noise)),smoothstep(-.004,.010,shore(v.x,v.y))])
			for v: int in [0,2,1,0,3,2]:
				put.call(quad_at[v][0],quad_at[v][1])
	stone.generate_normals()
	add_mesh(stone,tile(5),"PlazaCarved")

# 앞면 밑의 시멘트 턱과 그 앞의 납작한 판석, 큰길 모서리의 밝은 돌, 안쪽에 기대 놓은 검은 돌판
func footing() -> void:
	var front := (on_plinth(1,0,0)-on_plinth(0,0,0)).normalized()
	var out := front.cross(Vector3.UP).normalized()
	if out.dot(on_plinth(.5,0,0)-on_plinth(.5,1,0))<0.:
		out = -out
	var turn := Basis(front,Vector3.UP,front.cross(Vector3.UP))
	var wide := on_plinth(0,0,0).distance_to(on_plinth(1,0,0))
	for i in 4:
		var x := lerpf(.11,1.015,(i+.5)/4.)
		piece(on_plinth(x,0,.035)+out*.055,Vector3(wide*.905/4.-.008,.17,.13),["77756e","6d6b64","7a7871","716f68"][i],turn)
	for i in 5:
		var x := lerpf(.11,1.04,(i+.5)/5.)
		var p := on_plinth(x,0,0)+out*.30
		piece(Vector3(p.x,level(Vector2(p.x,p.z),ground,levels)+.004,p.z),Vector3(wide*.93/5.-.009,.05,.36),["6b6a66","73726c","686762","76756f","6e6d68"][i],turn)
	var corner := on_plinth(1.12,0,0)+out*.26
	piece(Vector3(corner.x,level(Vector2(corner.x,corner.z),ground,levels)+.002,corner.z),Vector3(.46,.05,.44),"a09e96",turn*Basis(Vector3.UP,.10))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := (on_plinth(0,.2,0)-on_plinth(1,.2,0)).normalized()
	var a := on_plinth(0,.02,0)
	var c := on_plinth(0,.40,0)
	var top := Vector3.UP*.40
	var low := side*.46-Vector3.UP*.08
	quad(tool,[c+low,a+low,a+top,c+top],[Vector2(1.2,0),Vector2.ZERO,Vector2(0,.6),Vector2(1.2,.6)],[0,0,.4,.4])
	quad(tool,[a+low,a-Vector3.UP*.08,a+top,a+top],[Vector2.ZERO,Vector2(.4,0),Vector2(.4,.4),Vector2(.4,.4)],[0,0,.4,.4])
	quad(tool,[c-Vector3.UP*.08,c+low,c+top,c+top],[Vector2.ZERO,Vector2(.4,0),Vector2(.4,.4),Vector2(.4,.4)],[0,0,.4,.4])
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("34373a")
	dark.roughness = .38
	dark.metallic_specular = .6
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	add_mesh(tool,dark,"PlazaPlaque")
	feet.append(a.lerp(c,.5)+side*.12)

# 지어낸 청동상. 끈으로 묶은 여행 가방 위에 고양이가 앉아 물결을 보고, 접은 양산이 기대 서 있다.
var metal: SurfaceTool
func bronze() -> void:
	metal = SurfaceTool.new()
	metal.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot := on_plinth(.665,.40,PLINTH_TALL+LOWER+.262)
	# 가방은 넓은 면을 앞으로 두고, 고양이는 안쪽 물결을 본다.
	var gaze := (on_plinth(.3,.40,0)-on_plinth(.7,.40,0)).normalized()
	var front := gaze.cross(Vector3.UP)
	if front.dot(on_plinth(.5,0,0)-on_plinth(.5,1,0))<0.:
		front = -front
	var trunk := Transform3D(Basis(Vector3.UP.cross(front),Vector3.UP,front)*Basis(Vector3.UP,.16),foot)
	var inland := signf((trunk.basis.inverse()*gaze).x)
	wall = trunk
	loaf(Vector3(0,.215,0),Vector3(.76,.43,.40),.055)
	loaf(Vector3(0,.300,0),Vector3(.785,.030,.425),.012)
	for x: float in [-.21,.21]:
		loaf(Vector3(x,.215,0),Vector3(.050,.452,.422),.012)
		loaf(Vector3(x,.235,.214),Vector3(.078,.062,.020),.008)
	limb([Vector3(-.10,.30,.205),Vector3(-.085,.262,.250),Vector3(.085,.262,.250),Vector3(.10,.30,.205)],[.014,.015,.015,.014])
	for x: float in [-1.,1.]:
		for y: float in [.035,.395]:
			for z: float in [-1.,1.]:
				blob(Vector3(x*.345,y,z*.165),Vector3(.050,.050,.050))
	# 보자기로 싼 꾸러미
	blob(Vector3(-inland*.23,.52,-.03),Vector3(.165,.115,.15))
	limb([Vector3(-inland*.23,.60,-.03),Vector3(-inland*.20,.665,-.02),Vector3(-inland*.15,.69,.01)],[.040,.030,.012])
	limb([Vector3(-inland*.23,.60,-.03),Vector3(-inland*.27,.66,-.04),Vector3(-inland*.33,.675,-.02)],[.040,.028,.010])
	# 고양이
	wall = trunk*Transform3D(Basis(Vector3.UP,inland*(PI*.5-.30)),Vector3(inland*.13,.43,-.01))
	var c := Vector3.ZERO
	blob(c+Vector3(0,.125,-.055),Vector3(.118,.130,.135))
	limb([c+Vector3(0,.13,-.04),c+Vector3(0,.235,.010),c+Vector3(0,.325,.035),c+Vector3(0,.385,.045)],[.112,.092,.066,.050])
	for x: float in [-1.,1.]:
		blob(c+Vector3(x*.082,.075,.000),Vector3(.050,.080,.105))
		limb([c+Vector3(x*.048,.225,.050),c+Vector3(x*.044,.110,.098),c+Vector3(x*.042,.022,.102)],[.040,.026,.022])
		blob(c+Vector3(x*.042,.016,.118),Vector3(.027,.018,.038))
		blob(c+Vector3(x*.085,.018,.080),Vector3(.030,.020,.055))
		limb([c+Vector3(x*.040,.440,.035),c+Vector3(x*.056,.480,.034),c+Vector3(x*.063,.512,.032)],[.034,.020,.003])
	blob(c+Vector3(0,.420,.055),Vector3(.080,.070,.076))
	blob(c+Vector3(0,.402,.112),Vector3(.034,.025,.028))
	limb([c+Vector3(.03,.035,-.17),c+Vector3(-.10,.028,-.16),c+Vector3(-.165,.024,-.06),c+Vector3(-.150,.022,.06),c+Vector3(-.085,.022,.13)],[.030,.027,.025,.023,.014])
	# 접은 양산. 가방의 큰길 쪽 끝에 기댄다.
	wall = trunk*Transform3D(Basis(Vector3(-inland,0,0),Vector3.UP,Vector3(0,0,1)),Vector3.ZERO)
	limb([Vector3(.47,.015,.16),Vector3(.455,.10,.145),Vector3(.41,.42,.085),Vector3(.375,.66,.04),Vector3(.360,.76,.02)],[.007,.022,.048,.030,.012])
	limb([Vector3(.360,.76,.02),Vector3(.338,.92,-.010),Vector3(.320,.965,-.012),Vector3(.285,.965,-.006),Vector3(.272,.925,.0)],[.010,.011,.012,.012,.011])
	wall = Transform3D.IDENTITY
	metal.generate_normals()
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("3d3a33")
	skin.metallic = .35
	skin.roughness = .50
	add_mesh(metal,skin,"PlazaBronze")
	metal = null

# 둥근 덩어리. 반지름 셋을 받는다.
func blob(center: Vector3,size: Vector3) -> void:
	const N := 20
	const M := 12
	var grid := []
	for j in M+1:
		for i in N+1:
			var a := TAU*(i%N)/N
			var h := PI*j/M
			grid.append(wall*(center+Vector3(sin(h)*cos(a),cos(h),sin(h)*sin(a))*size))
	skin_over(grid,N,M)

func skin_over(grid: Array,n: int,m: int) -> void:
	metal.set_smooth_group(1)
	for j in m:
		for i in n:
			var k := j*(n+1)+i
			for q: int in [k,k+n+1,k+1,k+1,k+n+1,k+n+2]:
				metal.add_vertex(grid[q])

# 굵기가 바뀌는 매끄러운 가지
func limb(points: Array,sizes: Array) -> void:
	var line: Array[Vector3] = []
	var wide: Array[float] = []
	for i in points.size()-1:
		for k in 6:
			var t := k/6.
			line.append((points[i] as Vector3).cubic_interpolate(points[i+1],points[maxi(i-1,0)],points[mini(i+2,points.size()-1)],t))
			wide.append(lerpf(sizes[i],sizes[i+1],smoothstep(0.,1.,t)))
	line.append(points[-1])
	wide.append(sizes[-1])
	const N := 14
	var grid := []
	var side := Vector3.RIGHT
	for j in line.size():
		var way := (line[mini(j+1,line.size()-1)]-line[maxi(j-1,0)]).normalized()
		side = (side-way*side.dot(way))
		side = way.cross(Vector3.FORWARD if absf(way.z)<.8 else Vector3.UP).normalized() if side.length()<.05 else side.normalized()
		var up := side.cross(way)
		for i in N+1:
			var a := TAU*(i%N)/N
			grid.append(wall*(line[j]+(side*cos(a)+up*sin(a))*wide[j]))
	skin_over(grid,N,line.size()-1)
	for end in 2:
		blob(line[-1 if end else 0],Vector3.ONE*wide[-1 if end else 0])

# 모서리를 둥글린 상자
func loaf(center: Vector3,size: Vector3,round: float) -> void:
	const N := 32
	const M := 12
	var grid := []
	var core := size*.5-Vector3.ONE*round
	for j in M+1:
		for i in N+1:
			var a := TAU*((i%N)+.5)/N
			var h := PI*j/M
			var q := Vector3(sin(h)*cos(a),cos(h),sin(h)*sin(a))
			if j==0 or j==M:
				q = Vector3(0,signf(cos(h)),0)
			var part := Vector3(clampf(q.x*9.,-1.,1.),1. if j<=M/2-1 else -1. if j>=M/2+1 else 0.,clampf(q.z*9.,-1.,1.))
			if j==0 or j==M:
				part = Vector3(0,part.y,0)
			grid.append(wall*(center+core*part+q*round))
	skin_over(grid,N,M)

func fan() -> void:
	var outline := PackedVector2Array(FAN)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const PATCH := .5
	for i in range(0,34):
		for j in range(1,10):
			var a := Vector2(i,j)*PATCH
			for part: PackedVector2Array in Geometry2D.intersect_polygons(PackedVector2Array([a,a+Vector2(PATCH,0),a+Vector2(PATCH,PATCH),a+Vector2(0,PATCH)]),outline):
				var tri := Geometry2D.triangulate_polygon(part)
				for k in range(0,tri.size(),3):
					var pts: Array[Vector2] = [part[tri[k]],part[tri[k+1]],part[tri[k+2]]]
					var world: Array[Vector3] = []
					for p in pts:
						world.append(spot(p.x,p.y)+Vector3.UP*.062)
					if (world[1]-world[0]).cross(world[2]-world[0]).y>0:
						pts.reverse()
						world.reverse()
					for m in 3:
						tool.set_normal(Vector3.UP)
						tool.set_uv(pts[m])
						tool.add_vertex(world[m])
	add_mesh(tool,tile(1),"PlazaFan",false)
	# 잔돌과 넓은 돌판 사이의 가는 테두리. 동쪽 끝은 테 없이 돌판과 맞닿는다(N295 H180·N296 H180).
	for run: Array in [[Vector2(.4,4.58),Vector2(7.6,4.48)],[Vector2(7.6,4.48),Vector2(10.6,3.48)],[Vector2(10.6,3.48),Vector2(16.0,3.38)]]:
		var a: Vector2 = run[0]
		var c: Vector2 = run[1]
		var count := maxi(1,roundi(a.distance_to(c)/.9))
		for i in count:
			var p := a.lerp(c,float(i)/count)
			var q := a.lerp(c,(i+1.)/count)
			span(spot(p.x,p.y)+Vector3.UP*.050,spot(q.x,q.y)+Vector3.UP*.050,.07,.03,"6f6d66")

func stools() -> void:
	for s: Vector2 in STOOLS:
		var p := spot(s.x,s.y)
		tube(tubes,p+Vector3.UP*.20,.235,.40,GRANITE[0])
		tube(tubes,p+Vector3.UP*.405,.215,.02,GRANITE[2])
		tube(tubes,p+Vector3.UP*.02,.245,.05,"5e5c55")
		feet.append(p)

# 흰 콘크리트 화분. 가로 골 두 줄로 세 층이 나뉜다(사용자 사진).
func pots() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2960
	for item: Array in POTS:
		var p := spot(item[0],item[1])
		var r := .31 if item[2]=="flower" else .35
		for k in 3:
			tube(tubes,p+Vector3.UP*(.090+k*.140),r*1.02,.126,["84837d","98978f","9f9e97"][k])
			tube(tubes,p+Vector3.UP*(.160+k*.140),r*.985,.018,"5f5d56")
		tube(tubes,p+Vector3.UP*.447,r*1.03,.036,"a5a49d")
		tube(tubes,p+Vector3.UP*.462,r*.90,.012,"3a3026")
		feet.append(p)
		if item[2]=="flower":
			for k in 120:
				var v := Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*r*1.0
				var q := p+Vector3(v.x,.47+rng.randf()*.17*(1.-v.length()/r*.5),v.y)
				var bloom := rng.randf()<.22
				card(q,Vector3(.055,.05,.004) if bloom else Vector3(.05,.10,.004),
					["e2b32e","edc64a","d98a2b"][rng.randi()%3] if bloom else ["46602f","577338","394f29"][rng.randi()%3],
					Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-1.3,.2)))
			continue
		# 꽃이 거의 진 화분. 가는 잎만 성글게 서 있다(N293 H180).
		for k in 150:
			var v := Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*r*.9
			var tall := rng.randf_range(.10,.26)
			var lean := Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-.6,.6))
			card(p+Vector3(v.x,.46+tall*.5,v.y),Vector3(.022,tall,.003),["46552f","5b6638","6f6a42","39472a"][rng.randi()%4],lean)
	bank_bed(rng)

# 은행 탑 밑 화단의 성근 떨기나무. 게시판 다리 사이로 잔가지와 잎이 비어져 나온다(N293 H135).
func bank_bed(rng: RandomNumberGenerator) -> void:
	for item: Array in [[11.75,.58,.62],[12.15,.52,.80],[12.95,.55,.40],[13.75,.56,.46],[14.35,.56,.62]]:
		var x: float = item[0]
		var d: float = item[1]
		var tall: float = item[2]
		var flat := Vector2(247.39-.915*x-.403*d,-60.97+.403*x-.915*d)
		var p := Vector3(flat.x,level(flat,ground,levels)+.24,flat.y)
		for k in 9:
			var tip := p+Vector3(rng.randf_range(-.34,.34),tall*rng.randf_range(.65,1.),rng.randf_range(-.16,.16))
			span(p+Vector3(rng.randf_range(-.06,.06),0,0),tip,.012,.012,"4a3d2f")
			for j in 22:
				var q := p.lerp(tip,rng.randf_range(.35,1.05))+Vector3(rng.randfn(0.,.055),rng.randfn(0.,.05),rng.randfn(0.,.05))
				card(q,Vector3(.034,.062,.002),["3d4a2a","4f5a33","5e5636","333f26"][rng.randi()%4],
					Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-1.2,.6)))

# 어두운 갈색 틀의 전화 부스.
func booth() -> void:
	var p := spot(BOOTH.x,BOOTH.y)
	var along := Vector3(u.x,0,u.y)
	wall = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),p)
	HareStreetProps.attach(self,[["phone_booth",wall]])
	feet.append(p)
	for x: float in [-.3,.3]:
		for z: float in [-.3,.3]:
			feet.append(wall*Vector3(x,0,z))
	wall = Transform3D.IDENTITY

func park(gear: HareStreetProps) -> void:
	var p := spot(SCOOTER.x,SCOOTER.y)
	gear.put("scooter",Transform3D(Basis(Vector3.UP,.95),p),"2f3440")
	feet.append(p)
	feet.append(p+Vector3(.35,0,-.2))
	feet.append(p-Vector3(.35,0,-.2))

# 선로 울타리에 건 흰 안내판 셋과 보행자 횡단 금지 표지(N293·N286 방위의 교점). 글은 알아볼 수 없어 줄만 넣었다.
func rail_boards() -> void:
	var along := Vector3(5.2,0,-3.8).normalized()
	var out := Vector3(-along.z,0,along.x)
	var axes := Basis(along,Vector3.UP,out)
	for item: Array in [[Vector2(226.7,-79.5),.80,.74],[Vector2(224.8,-78.1),.86,.72],[Vector2(221.5,-75.7),.78,.70]]:
		var flat: Vector2 = item[0]
		var y := level(flat+Vector2(out.x,out.z)*.9,ground,levels)
		wall = Transform3D(axes,Vector3(flat.x,y,flat.y))
		var w: float = item[1]
		var h: float = item[2]
		b(0,.92,.05,w,h,.022,"dcdcd6")
		for x: float in [-1.,1.]:
			b(x*(w*.5-.012),.92,.055,.024,h,.034,"a3a5a0")
			b(x*w*.32,.70,.02,.035,1.15,.035,"8b8d88")
		for z: float in [-1.,1.]:
			b(0,.92+z*(h*.5-.012),.055,w,.024,.034,"a3a5a0")
		for k in 6:
			b(-.03 if k%2 else 0.,.92+h*(.30-k*.115),.063,w*(.70-.09*(k%3)),.016,.004,"8e9296")
	var spot_flat := Vector2(223.95,-76.72)
	var foot := Vector3(spot_flat.x,level(spot_flat,ground,levels),spot_flat.y)
	feet.append(foot)
	wall = Transform3D(axes*Basis(Vector3.BACK,-.035),foot)
	b(0,1.62,0,.058,3.24,.058,"dedfda")
	b(0,2.86,.045,.60,.72,.02,"e6e7e3")
	b(0,2.90,.056,.54,.56,.01,"3e6ea6")
	walker(Vector3(0,2.90,.066),.40,"e6e7e3")
	bar(Vector3(-.24,3.14,.078),Vector3(.24,2.66,.078),.045,"b3282d")
	b(0,2.55,.056,.50,.05,.01,"6a6e72")
	close("RailBoards_")
	wall = Transform3D.IDENTITY

# 보도를 낮추며 드러난 철망 받침. 낡은 턱과 갈색 아랫단으로 가린다(x 220~233, 동쪽은 WestRoad.gd의 보도 끝과 만난다).
func fence_foot(posts: PackedVector3Array) -> void:
	for i in posts.size()-1:
		var a := posts[i]
		var c := posts[i+1]
		if minf(a.x,c.x)<220. or maxf(a.x,c.x)>234.:
			continue
		var side := a.direction_to(c).cross(Vector3.UP).normalized()
		if side.z<0.:
			side = -side
		var low_a := level(Vector2(a.x,a.z)+Vector2(side.x,side.z)*.5,ground,levels)
		var low_c := level(Vector2(c.x,c.z)+Vector2(side.x,side.z)*.5,ground,levels)
		var foot_a := Vector3(a.x,low_a,a.z)+side*.10
		var foot_c := Vector3(c.x,low_c,c.z)+side*.10
		span(foot_a+Vector3.UP*.05,foot_c+Vector3.UP*.05,.10,.16,"6f6a5e")
		span((foot_a+Vector3(a.x,a.y+.1,a.z)+side*.10)*.5+Vector3.UP*.04,(foot_c+Vector3(c.x,c.y+.1,c.z)+side*.10)*.5+Vector3.UP*.04,.05,maxf(.1,a.y+.02-low_a),"3f3a33")
		for t: float in [.16,.38]:
			span(foot_a+side*.03+Vector3.UP*t,foot_c+side*.03+Vector3.UP*t,.026,.026,"5d4636")
		var count := roundi(a.distance_to(c)/.16)
		for k in count:
			var p := foot_a.lerp(foot_c,float(k)/count)+side*.03
			piece(p+Vector3.UP*.27,Vector3(.012,.34,.012),"5d4636")
	close("FenceFoot_")

# 볼라드 바깥을 따라가다 어귀 쪽으로 감아 드는 흰 선
func white_line() -> void:
	var posts: Array = preload("res://world/districts/east/WestRoad.gd").BOLLARDS
	# 동쪽 끝은 닳아 없어졌다(N282 H180).
	var line := PackedVector2Array()
	for i in range(1,posts.size()-1):
		var u: Vector2 = ((posts[mini(i+1,posts.size()-1)] as Vector2)-(posts[i-1] as Vector2)).normalized()
		var out := Vector2(-u.y,u.x)
		if out.y>0.:
			out = -out
		line.append((posts[i] as Vector2)+out*1.15)
	# 볼라드가 끝난 뒤에도 가게 앞을 지나 이어진다(N303 H135·H180).
	line.append_array(LINE_WEST)
	for i in line.size()-1:
		var count := maxi(1,ceili(line[i].distance_to(line[i+1])/.6))
		for k in count:
			var p := line[i].lerp(line[i+1],float(k)/count)
			var q := line[i].lerp(line[i+1],(k+1.)/count)
			span(Vector3(p.x,level(p,ground,levels)+.012,p.y),Vector3(q.x,level(q,ground,levels)+.012,q.y),.11,.012,WORN)
	# 담 밑을 따라 희미하게 남은 가는 선(N293 H180)
	var count := ceili(length/.6)
	for k in count:
		var a := length*k/count
		var c := length*(k+1.)/count
		span(spot(a,-.36)+Vector3.UP*.012,spot(c,-.36)+Vector3.UP*.012,.06,.012,FAINT)

# 바퀴에 쓸려 가장자리가 해진 선
func part_material(tint: String) -> Material:
	if tint not in [WORN,FAINT]:
		return super.part_material(tint)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/WornLetters.gdshader")
	mat.set_shader_parameter("tint",Color(tint))
	mat.set_shader_parameter("worn",.33 if tint==WORN else .46)
	return mat

func at_level(x: float,z: float) -> Vector3:
	return Vector3(x,level(Vector2(x,z),ground,levels)+.02,z)
