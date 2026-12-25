extends "res://world/districts/east/ShrineSteps.gd"
## N296·N283·N282·N293 본통 어귀 은행 앞 쉼터. 흰 타일을 붙인 낮은 담과 걸터앉는 단,
## 비스듬한 바위 판, 부채꼴 잔돌 포장, 둥근 화분과 돌 의자, 전화 부스.
## 담 앞선은 다섯 지점 방위로 구한 WestRoad.gd의 선이고, 높이와 화분 자리는 사진 비례로 추정했다.
## 바위 위에 앉은 동상은 실존 인물일 수 있어 만들지 않고, 지어낸 자연석 장식을 놓았다.
const FROM := Vector2(244.35,-69.0)
const TO := Vector2(230.9,-59.95)
const OUTER := .30
const TALL := .50
const GAP := .16
const SEAT := .36
const SEAT_TALL := .27
# 바위 판의 네 모서리(큰길 쪽 동·서, 안쪽 서·동)
const ROCK := [Vector2(244.40,-68.62),Vector2(241.55,-66.70),Vector2(242.45,-65.20),Vector2(245.20,-66.55)]
const FAN := [Vector2(.4,.86),Vector2(16.0,.86),Vector2(16.0,3.35),Vector2(3.2,3.35),Vector2(3.2,4.05),Vector2(.4,4.05)]
const STOOLS := [Vector2(3.95,2.25),Vector2(6.35,1.25),Vector2(7.1,1.75)]
# 담을 따라 서쪽으로 간 거리, 담에서 안쪽 거리, 심은 것
const POTS := [[4.55,3.10,"flower"],[6.45,3.05,"grass"],[7.75,2.75,"flower"],[8.85,2.35,"grass"],
	[10.8,2.45,"flower"],[12.3,2.35,"grass"],[9.75,1.45,"flower"]]
const BOOTH := Vector2(15.35,1.75)
const LINE_WEST := [Vector2(227.48,-62.15),Vector2(226.12,-61.47),Vector2(224.43,-60.37),Vector2(220.80,-57.65)]
const WORN := "626367"
const FAINT := "56575a"
const SCOOTER := Vector2(3.75,3.35)
const GRANITE := ["8e8c84","858279","979489"]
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
	rock()
	fan()
	stools()
	pots()
	booth()
	var gear := HareStreetProps.new()
	add_child(gear)
	park(gear)
	rail_boards()
	white_line()
	# 담 끝에서 포장 위로 비집고 나온 흙을 덮는 판석
	piece(at_level(244.95,-68.45),Vector3(.62,.05,.62),"2#6b665c",Basis(Vector3.UP,.38))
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
	tiled(tool,0.,length,0.,OUTER,TALL)
	# 바위 서쪽부터 안쪽에 한 단 낮은 걸터앉는 단이 붙는다. 사이는 좁은 도랑이다.
	tiled(tool,3.35,length-.05,OUTER+GAP,OUTER+GAP+SEAT,SEAT_TALL)
	tool.generate_tangents()
	add_mesh(tool,tile(0),"PlazaWall")
	guard_line(spot(0,.15),spot(length,.15))
	guard_line(spot(3.4,.62),spot(length-.05,.62))
	for i in 12:
		var a := lerpf(3.4,length-.1,i/12.)
		var c := lerpf(3.4,length-.1,(i+1)/12.)
		span(spot(a,OUTER+GAP*.5)+Vector3.UP*.05,spot(c,OUTER+GAP*.5)+Vector3.UP*.05,GAP+.02,.06,"3b3a35")

# 타일 테두리 안에 놓인 바위. 세 갈래로 쪼갠 판이고 큰길 쪽이 높고 누렇다.
func rock() -> void:
	var foot: Array[Vector3] = []
	for p: Vector2 in ROCK:
		foot.append(Vector3(p.x,level(p,ground,levels),p.y))
	var base := 0.
	for p in foot:
		base = maxf(base,p.y)
	var middle := (foot[0]+foot[1]+foot[2]+foot[3])*.25
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RIM := .40
	for i in 4:
		var a := foot[i]
		var c := foot[(i+1)%4]
		var a_in := a.lerp(middle,.13)
		var c_in := c.lerp(middle,.13)
		var wide := a.distance_to(c)
		var ta := Vector3(a.x,base+RIM,a.z)
		var tc := Vector3(c.x,base+RIM,c.z)
		var ia := Vector3(a_in.x,base+RIM,a_in.z)
		var ic := Vector3(c_in.x,base+RIM,c_in.z)
		var down := Vector3.UP*(RIM+.15)
		# 모서리는 위에서 보아 반시계 방향으로 돈다.
		quad(tool,[tc,ta,ta-down,tc-down],[Vector2(wide,0),Vector2.ZERO,Vector2(0,RIM+.15),Vector2(wide,RIM+.15)],[RIM,RIM,-.12,-.12])
		quad(tool,[ta,tc,ic,ia],[Vector2.ZERO,Vector2(wide,0),Vector2(wide-.2,.2),Vector2(.2,.2)],[RIM,RIM,RIM,RIM])
		guard_line(a.lerp(middle,.1),c.lerp(middle,.1))
	add_mesh(tool,tile(0),"PlazaRockRim")
	feet.append(middle)
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.seed = 296
	noise.frequency = .55
	const N := 30
	const M := 22
	var grid := []
	for j in M+1:
		var line := []
		for i in N+1:
			var s := lerpf(.055,.945,float(i)/N)
			var t := lerpf(.055,.945,float(j)/M)
			var p := foot[0].lerp(foot[1],s).lerp(foot[3].lerp(foot[2],s),t)
			var ripple := noise.get_noise_2d(p.x*1.3,p.z*1.3)
			# 큰길 쪽 가운데가 가장 높고 안쪽과 서쪽으로 눕는다.
			var crest := smoothstep(.70,.12,t+.10*ripple)
			var y := .07+.17*crest*smoothstep(1.05,.35,s)+.06*(1.-t)+.03*ripple+.008*noise.get_noise_2d(p.x*7.,p.z*7.)
			if i==0 or j==0 or i==N or j==M:
				y = -.03
			line.append([Vector3(p.x,base+RIM+y,p.z),Color(ripple*.5+.5,0,0),Vector2(s,t)])
		grid.append(line)
	for j in M:
		for i in N:
			for c: Vector2i in [Vector2i(0,0),Vector2i(1,1),Vector2i(1,0),Vector2i(0,0),Vector2i(0,1),Vector2i(1,1)]:
				var v: Array = grid[j+c.y][i+c.x]
				stone.set_color(v[1])
				stone.set_uv(v[2])
				stone.add_vertex(v[0])
	stone.index()
	stone.generate_normals()
	add_mesh(stone,tile(2),"PlazaRock")
	standing_stones(grid[9][11][0],foot[1]-foot[0])

# 바위 판 위에 세운 자연석 셋. 원본의 동상 자리를 비워 두지 않으려고 지어낸 장식이다.
func standing_stones(at: Vector3,along: Vector3) -> void:
	var way := Vector3(along.x,0,along.z).normalized()
	var deep := way.cross(Vector3.UP)
	var turn := Basis(way,Vector3.UP,deep)
	for item: Array in [[Vector3(0,.36,0),Vector3(.33,.52,.22),.10,7],[Vector3(.52,.10,.10),Vector3(.24,.21,.21),-.5,19],[Vector3(-.50,.03,-.14),Vector3(.36,.13,.26),.3,31]]:
		pebble(at+turn*(item[0] as Vector3),item[1],turn*Basis(Vector3.UP,item[2])*Basis(Vector3.BACK,.06*signf(item[2])),item[3])

func pebble(center: Vector3,size: Vector3,turn: Basis,seed: int) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = .8
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 40
	const M := 24
	for j in M+1:
		for i in N+1:
			var a := TAU*(i%N)/N
			var b := PI*j/M
			var q := Vector3(sin(b)*cos(a),cos(b),sin(b)*sin(a))
			# 둥근 돌이지만 몇 군데는 깎인 듯 평평하다.
			var r := 1.+.16*noise.get_noise_3dv(q*1.1)+.05*noise.get_noise_3dv(q*4.)
			for cut: Vector3 in [Vector3(.8,.5,.33),Vector3(-.6,.2,.77),Vector3(-.3,.9,-.2),Vector3(.1,-.1,-1.)]:
				r = minf(r,.86/maxf(.05,q.dot(cut.normalized()))+.02*noise.get_noise_3dv(q*9.))
			tool.set_color(Color(.5+.5*noise.get_noise_3dv(q*2.),0,0))
			tool.set_uv(Vector2(float(i)/N,float(j)/M))
			tool.add_vertex(center+turn*(q*r*size))
	for j in M:
		for i in N:
			var k := j*(N+1)+i
			for q: int in [k,k+N+1,k+1,k+1,k+N+1,k+N+2]:
				tool.add_index(q)
	tool.generate_normals()
	add_mesh(tool,tile(2),"PlazaStone%d"%seed)

func fan() -> void:
	var outline := PackedVector2Array(FAN)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const CELL := .5
	for i in range(0,34):
		for j in range(1,9):
			var a := Vector2(i,j)*CELL
			for part: PackedVector2Array in Geometry2D.intersect_polygons(PackedVector2Array([a,a+Vector2(CELL,0),a+Vector2(CELL,CELL),a+Vector2(0,CELL)]),outline):
				var tri := Geometry2D.triangulate_polygon(part)
				for k in range(0,tri.size(),3):
					var pts: Array[Vector2] = [part[tri[k]],part[tri[k+1]],part[tri[k+2]]]
					var world: Array[Vector3] = []
					for p in pts:
						world.append(spot(p.x,p.y)+Vector3.UP*.022)
					if (world[1]-world[0]).cross(world[2]-world[0]).y>0:
						pts.reverse()
						world.reverse()
					for m in 3:
						tool.set_normal(Vector3.UP)
						tool.set_uv(pts[m])
						tool.add_vertex(world[m])
	add_mesh(tool,tile(1),"PlazaFan",false)
	# 잔돌과 넓은 돌판 사이의 가는 테두리. 동쪽 끝은 테 없이 돌판과 맞닿는다(N295 H180·N296 H180).
	for run: Array in [[Vector2(3.2,3.38),Vector2(16.0,3.38)]]:
		var a: Vector2 = run[0]
		var c: Vector2 = run[1]
		var count := maxi(1,roundi(a.distance_to(c)/.9))
		for i in count:
			var p := a.lerp(c,float(i)/count)
			var q := a.lerp(c,(i+1.)/count)
			span(spot(p.x,p.y)+Vector3.UP*.016,spot(q.x,q.y)+Vector3.UP*.016,.07,.03,"6f6d66")

func stools() -> void:
	for s: Vector2 in STOOLS:
		var p := spot(s.x,s.y)
		tube(tubes,p+Vector3.UP*.20,.235,.40,GRANITE[0])
		tube(tubes,p+Vector3.UP*.405,.215,.02,GRANITE[2])
		tube(tubes,p+Vector3.UP*.02,.245,.05,"5e5c55")
		feet.append(p)

# 배가 살짝 부른 흰 콘크리트 화분. 세로 골은 얇은 띠로 낸다.
func pots() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2960
	for item: Array in POTS:
		var p := spot(item[0],item[1])
		var r := .31 if item[2]=="flower" else .35
		for k in 4:
			var bulge: float = [.90,1.,1.02,.98][k]
			tube(tubes,p+Vector3.UP*(.055+k*.105),r*bulge,.107,"a7a498" if k else "8b887d")
		tube(tubes,p+Vector3.UP*.44,r*1.06,.05,"b1aea3")
		tube(tubes,p+Vector3.UP*.462,r*.90,.012,"3a3026")
		for k in 18:
			var turn := Basis(Vector3.UP,TAU*k/18.)
			piece(p+turn.x*r*1.01+Vector3.UP*.21,Vector3(.016,.30,.035),"969388",turn)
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

# 어두운 갈색 틀의 전화 부스. 안에 회색 전화기와 선반이 있다.
func booth() -> void:
	const FRAME := "2b2622"
	var p := spot(BOOTH.x,BOOTH.y)
	var along := Vector3(u.x,0,u.y)
	wall = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),p)
	b(0,.06,0,.98,.12,.98,"6e6b64")
	for x: float in [-.44,.44]:
		for z: float in [-.44,.44]:
			b(x,1.18,z,.07,2.12,.07,FRAME)
	b(0,2.30,0,1.04,.20,1.04,FRAME)
	b(0,2.42,0,.90,.05,.90,"3a342e")
	for y: float in [.24,1.12]:
		for z: float in [-.44,.44]:
			b(0,y,z,.82,.05,.045,FRAME)
		for x: float in [-.44,.44]:
			b(x,y,0,.045,.05,.82,FRAME)
	b(0,1.02,-.30,.62,.05,.26,"8b8b84")
	b(0,1.28,-.34,.34,.46,.16,"7f8a86")
	b(-.10,1.30,-.24,.07,.30,.06,"2a2c2c")
	b(.07,1.36,-.255,.13,.08,.02,"b9c4b4")
	b(.07,1.22,-.255,.12,.12,.02,"c9c9c2")
	bar(Vector3(-.10,1.14,-.22),Vector3(-.04,.98,-.24),.014,"1d1e1e")
	block("でんわ",0,2.30,.525,.11,"d9d6c6",4)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(.55,.62,.60,.22)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = .08
	glass.metallic_specular = .8
	for item: Array in [[Vector3(0,1.18,.44),0.],[Vector3(0,1.18,-.44),PI],[Vector3(.44,1.18,0),PI*.5],[Vector3(-.44,1.18,0),-PI*.5]]:
		var pane := QuadMesh.new()
		pane.size = Vector2(.82,2.05)
		pane.material = glass
		var node := MeshInstance3D.new()
		node.mesh = pane
		node.transform = wall*Transform3D(Basis(Vector3.UP,item[1]),item[0])
		node.visibility_range_end = 60.
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	feet.append(p)
	for x: float in [-.3,.3]:
		for z: float in [-.3,.3]:
			feet.append(wall*Vector3(x,0,z))
	close("PlazaBooth_")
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
