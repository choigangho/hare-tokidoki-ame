class_name HareBodyHill extends HareBodyYard
## 몸을 시험하는 산비탈. 형태만 있다. 고르지 않은 산길 → 삽이 꽂힌 빈터(파면 기와) → 밧줄 → 둥근 관 → 산길 아래로 한 바퀴 돈다.
const LEAST := -15.
const GRID := .3
const SIDE := 100
const PIT := Rect2(-5.7,-7.8,5.4,5.4)
const WALL_X := 7.2
var heights := PackedFloat32Array()
var big := FastNoiseLite.new()
var small := FastNoiseLite.new()
var dice := RandomNumberGenerator.new()
var patch: HareDigPatch

func build() -> void:
	dice.seed = 5
	big.seed = 3
	big.frequency = .16
	big.fractal_octaves = 2
	small.seed = 9
	small.frequency = .5
	small.fractal_octaves = 2
	for k in range(SIDE+1):
		for i in range(SIDE+1):
			heights.append(shape(LEAST+i*GRID,LEAST+k*GRID))
	land()
	pit()
	stones()
	trees()
	gully()
	fence()

func settle_in() -> void:
	body.shovel.leave_at(Vector3(-1.6,ground(-1.6,-2.2)-.16,-2.2),Vector3(.14,1.,.08))
	body.place(Vector3(0,ground(0,12.6)+.05,12.6),0.)

func starts() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Vector2 in [Vector2(0,12),Vector2(-4,8),Vector2(3,4),Vector2(-10.5,2),Vector2(-3,-1.5),Vector2(-3,-5),Vector2(5,-8),Vector2(-8,-11)]:
		out.append(Vector3(p.x,ground(p.x,p.y)+.08,p.y))
	out.append_array([Vector3(11,.05,-10),Vector3(11,.05,11),Vector3(11,.2,3)])
	return out

func room() -> AABB:
	return AABB(Vector3(-15.2,-1.,-15.2),Vector3(30.4,16,30.4))

# --- 땅 ---

func shape(x: float,z: float) -> float:
	var climb := (clampf((13.-z)/14.,0.,1.)*.65+smoothstep(13.,-1.,z)*.35)*5.2
	var beyond := smoothstep(-8.5,-15.,z)*3.2
	var rough := big.get_noise_2d(x,z)*.62+small.get_noise_2d(x,z)*.2+small.get_noise_2d(x*2.3+40.,z*2.3)*.09
	# 빈터는 고르고, 산길 가운데는 조금 덜 울퉁불퉁하다.
	var clearing := smoothstep(4.6,2.4,Vector2(x+3.,z+5.1).length()*.8)
	var ledge := smoothstep(11.6,13.2,z)
	rough *= lerpf(1.,.12,maxf(clearing,ledge*.8))
	# 서쪽에는 낙엽이 쌓인 골이 있다.
	var chute := exp(-pow((x+10.6)/1.3,2.))*smoothstep(-3.,1.,z)*smoothstep(12.,8.,z)
	return maxf(.02,climb+beyond+rough-chute*1.+.25)

## 삼각형 두 장으로 나뉜 실제 땅 높이
func ground(x: float,z: float) -> float:
	var u := clampf((x-LEAST)/GRID,0.,SIDE-.001)
	var v := clampf((z-LEAST)/GRID,0.,SIDE-.001)
	var i := int(u)
	var k := int(v)
	u -= i
	v -= k
	var a := heights[k*(SIDE+1)+i]
	var b := heights[k*(SIDE+1)+i+1]
	var c := heights[(k+1)*(SIDE+1)+i]
	var d := heights[(k+1)*(SIDE+1)+i+1]
	return a+(b-a)*u+(d-b)*v if u>=v else a+(d-c)*u+(c-a)*v

func node(i: int,k: int) -> Vector3:
	return Vector3(LEAST+i*GRID,heights[k*(SIDE+1)+i],LEAST+k*GRID)

func grade(i: int,k: int) -> Vector3:
	var x := heights[k*(SIDE+1)+maxi(i-1,0)]-heights[k*(SIDE+1)+mini(i+1,SIDE)]
	var z := heights[maxi(k-1,0)*(SIDE+1)+i]-heights[mini(k+1,SIDE)*(SIDE+1)+i]
	return Vector3(x/(GRID*2.),1.,z/(GRID*2.)).normalized()

func land() -> void:
	for k in range(SIDE):
		for i in range(SIDE):
			var x := LEAST+(i+.5)*GRID
			var z := LEAST+(k+.5)*GRID
			if PIT.has_point(Vector2(x,z)) or x>WALL_X+.3:
				continue
			var leafy := absf(x+10.6)<1.5 and z>-2. and z<10.
			var made := tool("leaves" if leafy else "dirt")
			for c: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				made.set_normal(grade(i+c.x,k+c.y))
				made.add_vertex(node(i+c.x,k+c.y))

# --- 묻힌 기와지붕 ---

func tile_top(x: float,z: float) -> float:
	var u := x+3.+.18*(z+5.)
	var v := z+5.1-.18*(x+3.)
	if absf(u)>1.75 or absf(v)>1.7:
		return -INF
	# 물결 진 골과, 한 장마다 겹쳐 생기는 단
	var ridge := ground(-3.,-5.1)-.33
	var wave := pow(.5+.5*sin(u*TAU/.27),1.6)*.055
	var row := fposmod(v,.24)/.24
	return ridge-absf(v)*.42+wave+(row if v>0. else 1.-row)*.034-.03

func pit() -> void:
	var skin := paint("dirt")
	skin.vertex_color_use_as_albedo = true
	patch = HareDigPatch.new()
	add_child(patch)
	patch.lay(PIT.position,PIT.size.x,ground,tile_top,skin)
	var step := .034
	var made := tool("tile")
	var spots := {}
	var lift := func(i: int,k: int) -> Vector3:
		var key := Vector2i(i,k)
		if not spots.has(key):
			var x := PIT.position.x+i*step
			var z := PIT.position.y+k*step
			spots[key] = Vector3(x,tile_top(x,z),z)
		return spots[key]
	for k in range(int(PIT.size.y/step)):
		for i in range(int(PIT.size.x/step)):
			var a: Vector3 = lift.call(i,k)
			var b: Vector3 = lift.call(i+1,k)
			var c: Vector3 = lift.call(i+1,k+1)
			var d: Vector3 = lift.call(i,k+1)
			if is_inf(a.y) or is_inf(b.y) or is_inf(c.y) or is_inf(d.y):
				continue
			for p: Vector3 in [a,b,c,a,c,d]:
				var n := Vector3(tile_top(p.x-.012,p.z)-tile_top(p.x+.012,p.z),.024,tile_top(p.x,p.z-.012)-tile_top(p.x,p.z+.012))
				made.set_normal(n.normalized() if n.is_finite() else Vector3.UP)
				made.add_vertex(p)

# --- 돌과 뿌리, 나무 ---

func lump(kind: String,at: Vector3,size: Vector3,turn: float) -> void:
	var made := tool(kind)
	var wobble := FastNoiseLite.new()
	wobble.seed = dice.randi()
	wobble.frequency = .9
	var spin := Basis(Vector3.UP,turn)
	var point := func(i: int,k: int) -> Vector3:
		var a := i/12.*TAU
		var b := k/7.*PI
		var way := Vector3(sin(b)*cos(a),cos(b),sin(b)*sin(a))
		return at+spin*(way*size*(1.+wobble.get_noise_3dv(way*1.4)*.45))
	for k in range(7):
		for i in range(12):
			var a: Vector3 = point.call(i,k)
			var b: Vector3 = point.call((i+1)%12,k)
			var c: Vector3 = point.call((i+1)%12,k+1)
			var d: Vector3 = point.call(i,k+1)
			for three: Array in [[a,b,c],[a,c,d]]:
				var n: Vector3 = (three[2]-three[0]).cross(three[1]-three[0])
				if n.length()<.000001:
					continue
				made.set_normal(n.normalized())
				for p: Vector3 in three:
					made.add_vertex(p)

func stones() -> void:
	for i in range(74):
		var x := dice.randf_range(-14.,6.3)
		var z := dice.randf_range(-13.,11.5)
		if PIT.grow(.5).has_point(Vector2(x,z)) or absf(x+10.6)<1.6:
			continue
		var r := dice.randf_range(.12,.42)
		lump("stone",Vector3(x,ground(x,z)-r*.18,z),Vector3(r,r*dice.randf_range(.45,.8),r*dice.randf_range(.7,1.2)),dice.randf()*TAU)

func trunk(kind: String,line: Array[Vector3],thick: Array[float]) -> void:
	var made := tool(kind)
	var rings: Array[PackedVector3Array] = []
	for i in range(line.size()):
		var along := (line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
		var x := along.cross(Vector3(.31,.2,.93)).normalized()
		var z := along.cross(x)
		var ring := PackedVector3Array()
		for k in range(9):
			ring.append(line[i]+(x*cos(k*TAU/8.)+z*sin(k*TAU/8.))*thick[i])
		rings.append(ring)
	for i in range(line.size()-1):
		for k in range(8):
			var four := [rings[i][k],rings[i][k+1],rings[i+1][k+1],rings[i+1][k]]
			var from := [line[i],line[i],line[i+1],line[i+1]]
			for c: int in [0,1,2,0,2,3]:
				made.set_normal((four[c]-from[c]).normalized())
				made.add_vertex(four[c])

func trees() -> void:
	for spot: Vector2 in [Vector2(-1.6,8.6),Vector2(2.6,6.),Vector2(-4.6,4.4),Vector2(.6,1.7),Vector2(4.8,1.4),Vector2(-7.2,8.),Vector2(-7.8,1.),
			Vector2(-12.9,5.),Vector2(-7.4,-4.),Vector2(2.4,-4.6),Vector2(-4.,-10.),Vector2(1.,-11.),Vector2(-10.,-8.),Vector2(5.,-12.)]:
		var at := Vector3(spot.x,ground(spot.x,spot.y)-.3,spot.y)
		var lean := Vector3(dice.randf_range(-.5,.5),7.,dice.randf_range(-.5,.5))
		var r := dice.randf_range(.13,.24)
		trunk("wood",[at,at+lean*.06,at+lean*.3,at+lean],[r*1.7,r*1.1,r*.9,r*.6])
		# 땅 위로 드러난 뿌리
		for i in range(4):
			var way := Vector2.from_angle(dice.randf()*TAU)
			var line: Array[Vector3] = [at+Vector3.UP*.36]
			var thick: Array[float] = [r*.75]
			for step in range(1,6):
				way = way.rotated(dice.randf_range(-.4,.4))
				var p := Vector2(line[-1].x,line[-1].z)+way*.34
				line.append(Vector3(p.x,ground(p.x,p.y)+(.03 if step<5 else -.08)+dice.randf_range(-.03,.03),p.y))
				thick.append(r*lerpf(.5,.14,step/5.))
			if not PIT.grow(.3).has_point(Vector2(line[-1].x,line[-1].z)):
				trunk("wood",line,thick)

# --- 돌벽 아래 물길과 둥근 관 ---

func tube(path: PackedVector3Array,inner: PackedFloat32Array,wall: float) -> void:
	var skin := tool("concrete")
	var around := 20
	var rows := []
	for i in range(path.size()):
		var along := (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		var x := along.cross(Vector3.UP).normalized()
		var y := x.cross(along)
		var row := [PackedVector3Array(),PackedVector3Array()]
		for k in range(around+1):
			var a := k*TAU/around
			var way := x*cos(a)+y*sin(a)
			row[0].append(path[i]+way*inner[i])
			row[1].append(path[i]+way*(inner[i]+wall))
		rows.append(row)
	for i in range(path.size()-1):
		for layer in [0,1]:
			for k in range(around):
				var four := [rows[i][layer][k],rows[i][layer][k+1],rows[i+1][layer][k+1],rows[i+1][layer][k]]
				var from := [path[i],path[i],path[i+1],path[i+1]]
				for c: int in [0,1,2,0,2,3]:
					skin.set_normal((four[c]-from[c]).normalized()*(-1. if layer==0 else 1.))
					skin.add_vertex(four[c])
	for i in [0,path.size()-1]:
		for k in range(around):
			quad("concrete",rows[i][0][k],rows[i][0][k+1],rows[i][1][k+1],rows[i][1][k])

func gully() -> void:
	box("dirt",Vector3(WALL_X-.6,-.6,-15),Vector3(15,0,15))
	# 산 땅의 끝단을 바닥까지 막아 밑으로 들어가지 못하게 한다.
	var last := roundi((WALL_X+.3-LEAST)/GRID)
	for k in range(SIDE):
		var a := node(last,k)
		var b := node(last,k+1)
		quad("dirt",a,b,Vector3(b.x,-.1,b.z),Vector3(a.x,-.1,a.z))
	# 산과 물길을 나누는 돌벽. 아래쪽 끝은 트여 있다.
	for i in range(26):
		var z := -15.+i
		var top := maxf(ground(WALL_X,z),ground(WALL_X,z+1.))+.12
		box("stone",Vector3(WALL_X,-.4,z),Vector3(WALL_X+.35,top,z+1.))
	# 밧줄은 벽 위로 나온 통나무에 묶여 있다.
	var z := -9.4
	var top := ground(WALL_X-.4,z)
	box("wood",Vector3(WALL_X-.5,top-.6,z-.75),Vector3(WALL_X-.3,top+2.15,z-.57))
	box("wood",Vector3(WALL_X-.7,top+1.98,z-.72),Vector3(WALL_X+1.,top+2.12,z-.58))
	box("wood",Vector3(WALL_X+.72,top+1.98,z-.7),Vector3(WALL_X+.86,top+2.12,z+.1))
	add_child(HareBodyHold.line(Vector3(WALL_X+.79,top+2.,z),Vector3.RIGHT,top+1.85,Vector3(WALL_X-.35,maxf(top,ground(WALL_X,z))+.14,z)))
	# 좁은 관은 기어서, 넓은 관은 허리를 굽혀 지난다. 가운데에서 한 번 굽는다.
	var path := PackedVector3Array()
	var inner := PackedFloat32Array()
	for i in range(25):
		var t := i/24.
		path.append(Vector3(10.6+sin(t*PI)*1.1,.46+.05,-6.+t*7.2))
		inner.append(.46)
	tube(path,inner,.06)
	var wide := PackedVector3Array()
	var broad := PackedFloat32Array()
	for i in range(13):
		wide.append(Vector3(10.6,.72+.05,2.6+i*.5))
		broad.append(.72)
	tube(wide,broad,.08)
	# 관 옆을 막아 관으로만 지나가게 한다.
	for block: Array in [[Vector3(WALL_X+.35,0,-6.),Vector3(10.05,2.4,-5.6)],[Vector3(11.15,0,-6.),Vector3(15,2.4,-5.6)],[Vector3(10.05,1.05,-6.),Vector3(11.15,2.4,-5.6)],
			[Vector3(WALL_X+.35,0,2.6),Vector3(9.78,2.4,3.)],[Vector3(11.42,0,2.6),Vector3(15,2.4,3.)],[Vector3(9.78,1.6,2.6),Vector3(11.42,2.4,3.)]]:
		box("stone",block[0],block[1])
	collar(Vector3(10.6,.51,-6.),.5,Vector2(10.05,0.),Vector2(11.15,1.05))
	collar(Vector3(10.6,.77,2.6),.78,Vector2(9.78,0.),Vector2(11.42,1.6))

# 벽의 네모난 구멍과 둥근 관 사이를 메운다.
func collar(middle: Vector3,r: float,low: Vector2,high: Vector2) -> void:
	var around := 40
	for face: float in [0.,.4]:
		for k in range(around):
			var four := []
			for a: float in [k*TAU/around,(k+1)*TAU/around]:
				var way := Vector2(cos(a),sin(a))
				var far := INF
				for edge: Vector2 in [Vector2(high.x-middle.x,way.x),Vector2(low.x-middle.x,way.x),Vector2(high.y-middle.y,way.y),Vector2(low.y-middle.y,way.y)]:
					if edge.x*edge.y>.0001:
						far = minf(far,edge.x/edge.y)
				four.append(middle+Vector3(way.x*r,way.y*r,face))
				four.append(middle+Vector3(way.x*maxf(far,r),way.y*maxf(far,r),face))
			quad("stone",four[0],four[1],four[3],four[2])

# 그늘을 드리우지 않는 바깥 벽
func fence() -> void:
	for block: Array in [[Vector3(-15.4,-1,-15.4),Vector3(-14.8,13,15.4)],[Vector3(14.6,-1,-15.4),Vector3(15.2,13,15.4)],
			[Vector3(-15.4,-1,-15.4),Vector3(15.2,13,-14.8)],[Vector3(-15.4,-1,14.6),Vector3(15.2,13,15.2)]]:
		var wall := StaticBody3D.new()
		wall.position = (block[0]+block[1])*.5
		var form := BoxShape3D.new()
		form.size = block[1]-block[0]
		var holder := CollisionShape3D.new()
		holder.shape = form
		wall.add_child(holder)
		var shown := MeshInstance3D.new()
		var sheet := BoxMesh.new()
		sheet.size = form.size
		shown.mesh = sheet
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.material_override = paint("plaster")
		wall.add_child(shown)
		add_child(wall)
