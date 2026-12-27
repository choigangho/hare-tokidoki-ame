class_name HareGrave extends HareDigPatch
## 빈터의 파는 땅과 그 밑에 묻힌 기와지붕. 어디를 파도 기와가 나온다.
## 드러난 기와를 아홉 장 걷으면 판자가 나오고, 삽으로 깨면 집 안으로 구멍이 뚫린다. 나중에 도로 덮는다.
const SIZE := 4.8
const COL := .27
const ROW := .235
const PITCH := .4
const CAP := .17
const COLS := 18
const ROWS := 9
const DECK := .075
## 용마루 바로 밑. 집은 여기에 매달아 짓는다.
const RIDGE := HareSlope.TOP+.3-.45
var center := HareSlope.REST
var tiles: MultiMesh
var decks: MultiMesh
var places: Array[Transform3D] = []
var boards: Array[Transform3D] = []
var lifted := {}
var block: Array[int] = []
var hole := Rect2()
var cracks := 0
var broken := false
var covering := false
var filled := 0
var deck_solid: StaticBody3D
var points := PackedVector3Array()
var normals := PackedVector3Array()
var tints := PackedColorArray()
var order := PackedInt32Array()
var last := Vector3.INF
var dice := RandomNumberGenerator.new()
var shard: Material
## 판자가 뚫린 순간 한 번 부른다.
signal opened
signal cracked

func build(slope: HareSlope) -> void:
	dice.seed = 8
	roof()
	lay(center-Vector2.ONE*SIZE*.5,SIZE,slope.ground,under,slope.soil)
	redeck()

static func area() -> Rect2:
	return Rect2(HareSlope.REST-Vector2.ONE*SIZE*.5,Vector2.ONE*SIZE)

# --- 지붕 ---

func wave(u: float) -> float:
	return pow(.5+.5*sin((u+SIZE*.5)*TAU/COL),1.6)*.045

## 몇 번째 기와인가. 용마루 위와 바깥은 -1
func tile_at(x: float,z: float) -> int:
	var v := z-center.y
	var a := absf(v)-CAP
	var i := int((x-center.x+SIZE*.5)/COL)
	var k := int(a/ROW)
	if a<0. or i<0 or i>=COLS or k>=ROWS:
		return -1
	return ((0 if v>=0. else 1)*ROWS+k)*COLS+i

func plane(z: float) -> float:
	return RIDGE-absf(z-center.y)*PITCH

func under(x: float,z: float) -> float:
	var a := absf(z-center.y)
	if a<CAP:
		return RIDGE+.1-pow(a/CAP,2.)*.06
	if lifted.has(tile_at(x,z)):
		return plane(z)-DECK
	return plane(z)+wave(x-center.x)

func roof() -> void:
	var clay := HareForm.skin(["gen/p_kawara_ibushi",.9,Color(.36,.37,.39),.62,"tile"],false)
	shard = clay
	var one := tile_mesh()
	one.surface_set_material(0,clay)
	var plank := BoxMesh.new()
	plank.size = Vector3(COL-.001,.02,ROW-.006)
	plank.material = HareForm.skin(HareForm.KINDS.plank,false)
	tiles = many(one,1)
	decks = many(plank,3)
	var count := COLS*ROWS*2
	tiles.instance_count = count
	decks.instance_count = count
	var tilt := atan(PITCH)
	for n in range(count):
		var i := n%COLS
		var k := (n/COLS)%ROWS
		var s := 1. if n<COLS*ROWS else -1.
		var a := CAP+(k+.5)*ROW
		var turn := Basis(Vector3.RIGHT,tilt*s)
		var at := Vector3(center.x-SIZE*.5+(i+.5)*COL,RIDGE-a*PITCH,center.y+a*s)
		if s<0.:
			turn = turn*Basis(Vector3.UP,PI)
		turn = turn*Basis.from_euler(Vector3(dice.randf_range(-.012,.012),dice.randf_range(-.02,.02),dice.randf_range(-.01,.01)))
		places.append(Transform3D(turn,at+Vector3.UP*dice.randf_range(-.004,.006)))
		boards.append(Transform3D(Basis(Vector3.RIGHT,tilt*s),at-Vector3.UP*DECK))
		tiles.set_instance_transform(n,places[n])
		decks.set_instance_transform(n,boards[n])
	# 용마루: 납작한 기와 두 켜 위에 둥근 기와
	var ridge := HareForm.new()
	ridge.kinds = {"tile":["gen/p_kawara_ibushi",.9,Color(.33,.34,.36),.62,"tile"]}
	for k in range(17):
		var x := center.x-SIZE*.5+k*.29
		for row in range(2):
			ridge.box("tile",Vector3(x+row*.1,RIDGE-.02+row*.035,center.y-.16+row*.02),Vector3(x+row*.1+.284,RIDGE+.012+row*.035,center.y+.16-row*.02),false)
		var made := ridge.tool("tile",false)
		for i in range(8):
			for c: Vector2i in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(1,0)]:
				var a := (i+c.y)/8.*PI
				var r := .085+(.008 if c.x==0 else 0.)
				made.set_normal(Vector3(0,sin(a),cos(a)))
				made.add_vertex(Vector3(x+c.x*.3,RIDGE+.035+sin(a)*r*.8,center.y+cos(a)*r))
	add_child(ridge)
	ridge.pour()

func many(shape: Mesh,layer: int) -> MultiMesh:
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.mesh = shape
	var node := MultiMeshInstance3D.new()
	node.multimesh = group
	node.layers = layer
	node.top_level = true
	add_child(node)
	return group

# 물결 진 기와 한 장. 두께가 있고 아래쪽 끝이 앞 장 위로 겹친다.
func tile_mesh() -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ACROSS := 12
	var spot := func(i: int,end: float,low: float) -> Vector3:
		var u := (i/float(ACROSS)-.5)*COL
		return Vector3(u,wave(u+COL*.5-SIZE*.5)-low+(.014 if end>0. else -.004),end*(ROW*.5+(.022 if end>0. else .03)))
	for i in range(ACROSS):
		for low: float in [0.,.016]:
			var a: Vector3 = spot.call(i,-1.,low)
			var b: Vector3 = spot.call(i+1,-1.,low)
			var c: Vector3 = spot.call(i+1,1.,low)
			var d: Vector3 = spot.call(i,1.,low)
			for p: Vector3 in ([a,b,c,a,c,d] if low==0. else [a,c,b,a,d,c]):
				made.set_smooth_group(int(low*100.))
				made.add_vertex(p)
		for end: float in [-1.,1.]:
			var a: Vector3 = spot.call(i,end,0.)
			var b: Vector3 = spot.call(i+1,end,0.)
			var down := Vector3.DOWN*.016
			for p: Vector3 in ([a,b,b+down,a,b+down,a+down] if end<0. else [a,b+down,b,a,a+down,b+down]):
				made.set_smooth_group(7)
				made.add_vertex(p)
	for i: int in [0,ACROSS]:
		var a: Vector3 = spot.call(i,-1.,0.)
		var b: Vector3 = spot.call(i,1.,0.)
		var down := Vector3.DOWN*.016
		for p: Vector3 in ([a,b,b+down,a,b+down,a+down] if i>0 else [a,b+down,b,a,a+down,b+down]):
			made.set_smooth_group(9)
			made.add_vertex(p)
	made.generate_normals()
	return made.commit()

# --- 걷어 내기 ---

func bare(n: int) -> float:
	var at := places[n].origin
	var most := 0.
	for by: Vector2 in [Vector2.ZERO,Vector2(.08,0),Vector2(-.08,0),Vector2(0,.07),Vector2(0,-.07)]:
		var p := at+Vector3(by.x,0,by.y)
		most = maxf(most,height(p)-float(under(p.x,p.z)))
	return most

## 지금 들어낼 수 있는 기와. 없으면 -1
func pick(look: Vector3) -> int:
	if broken or covering:
		return -1
	if lifted.is_empty() and seen_tiles()<3:
		return -1
	var best := -1
	var least := .55 if block.is_empty() else 1.3
	for n: int in (block if not block.is_empty() else range(places.size())):
		if lifted.has(n):
			continue
		var at := places[n].origin
		var far := Vector2(at.x-look.x,at.z-look.z).length()
		if far<least and inside(at) and (not block.is_empty() or bare(n)<.055):
			least = far
			best = n
	return best

# 흙에서 거의 다 드러난 기와의 수. 셋이 보여야 걷어 낼 마음이 든다.
func seen_tiles() -> int:
	var out := 0
	for n in range(places.size()):
		if inside(places[n].origin) and worked_at(places[n].origin)>.3 and bare(n)<.055:
			out += 1
	return out

func worked_at(p: Vector3) -> float:
	return worked[spot(clampi(int((p.x-position.x)/CELL),0,count),clampi(int((p.z-position.z)/CELL),0,count))]

func lift(n: int) -> void:
	if block.is_empty():
		var i := clampi(n%COLS,3,COLS-4)
		var k := clampi((n/COLS)%ROWS,1,4)
		var s := n/(COLS*ROWS)
		for row in range(k-1,k+2):
			for col in range(i-1,i+2):
				block.append((s*ROWS+row)*COLS+col)
		var a := CAP+(k-1)*ROW
		hole = Rect2(center.x-SIZE*.5+(i-1)*COL,center.y+a if s==0 else center.y-a-ROW*3.,COL*3.,ROW*3.)
	lifted[n] = true
	tiles.set_instance_transform(n,Transform3D(Basis.from_scale(Vector3.ONE*.0001),places[n].origin+Vector3.DOWN*.3))
	settle_bed(places[n].origin)

func settle_bed(at: Vector3) -> void:
	for k in range(count+1):
		for i in range(count+1):
			var x := position.x+i*CELL
			var z := position.z+k*CELL
			if absf(x-at.x)<.5 and absf(z-at.z)<.5:
				bed[spot(i,k)] = maxf(-INF,under(x,z)-.03)
				# 기와를 들면 그 위와 둘레에 얹혀 있던 흙도 함께 쓸려 나간다.
				if lifted.size()>0:
					var far := maxf(absf(x-at.x)-COL*.5,absf(z-at.z)-ROW*.5)
					var to := under(x,z)+(-.02 if lifted.has(tile_at(x,z)) else .004+maxf(far,0.)*.8)
					if high[spot(i,k)]>to:
						high[spot(i,k)] = to
						worked[spot(i,k)] = 1.
	last = at
	slump()
	rebuild()

func ready_to_break() -> bool:
	return not broken and lifted.size()>=9

func over_hole(p: Vector3,more := 0.) -> bool:
	return block.size()>0 and hole.grow(more).has_point(Vector2(p.x,p.z))

func hole_middle() -> Vector3:
	var c := hole.get_center()
	return Vector3(c.x,plane(c.y)-DECK,c.y)

func knock_sound(p: Vector3) -> String:
	return "board" if lifted.has(tile_at(p.x,p.z)) else "tile"

func scoop(p: Vector3,way: Vector3,deep: float,scrape: bool) -> float:
	if ready_to_break() and over_hole(p,.3):
		cracks += 1
		cracked.emit()
		for n: int in block:
			if places[n].origin.distance_to(p)<.5:
				var bent := boards[n]
				bent.basis = bent.basis*Basis.from_euler(Vector3(dice.randf_range(-.16,.16),dice.randf_range(-.06,.06),dice.randf_range(-.2,.2)))
				bent.origin.y -= dice.randf_range(.005,.03)
				decks.set_instance_transform(n,bent)
		if cracks>=3:
			break_through()
		return 0.
	last = p
	return super(p,way,deep,scrape)

func break_through() -> void:
	broken = true
	for n: int in block:
		decks.set_instance_transform(n,Transform3D(Basis.from_scale(Vector3.ONE*.0001),boards[n].origin))
	for row in range(3):
		for half in range(2):
			splinter(boards[block[row*3+1]]*Transform3D(Basis.IDENTITY,Vector3(-.2+half*.4,-.03,0)),Vector3(.38,.018,ROW-.01))
	redeck()
	refill_order()
	crumble()
	rebuild()
	opened.emit()

# 판자가 꺼질 때 둘레 흙도 흘러 들어가 비스듬해진다. 곧은 흙벽과 구멍 사이에 몸이 끼지 않는다.
func crumble() -> void:
	for k in range(1,count):
		for i in range(1,count):
			var p := Vector2(position.x+i*CELL,position.z+k*CELL)
			var near := p.clamp(hole.position,hole.end)
			var to := maxf(plane(near.y)+.03+p.distance_to(near)*.42,bed[spot(i,k)])
			if high[spot(i,k)]>to:
				high[spot(i,k)] = to
				worked[spot(i,k)] = 1.

func splinter(at: Transform3D,size: Vector3) -> void:
	var thing := RigidBody3D.new()
	thing.mass = 1.2
	thing.collision_layer = 4
	thing.set_meta("surface","wood")
	var shape := BoxShape3D.new()
	shape.size = size
	var holder := CollisionShape3D.new()
	holder.shape = shape
	thing.add_child(holder)
	var shown := MeshInstance3D.new()
	var plank := BoxMesh.new()
	plank.size = size
	shown.mesh = plank
	shown.material_override = HareForm.skin(HareForm.KINDS.plank,true)
	thing.add_child(shown)
	thing.top_level = true
	add_child(thing)
	thing.global_transform = at
	thing.angular_velocity = Vector3(dice.randf_range(-3,3),0,dice.randf_range(-3,3))

# 집 안에서 머리가 지붕을 뚫지 않게 하는 판자 면. 구멍만 비운다.
func redeck() -> void:
	if deck_solid:
		deck_solid.queue_free()
	var faces := PackedVector3Array()
	var x0 := center.x-SIZE*.5
	for n in range(places.size()+COLS*2):
		var a: float
		var i := n%COLS
		var s := 1.
		if n<places.size():
			if broken and n in block:
				continue
			a = CAP+((n/COLS)%ROWS)*ROW
			s = 1. if n<COLS*ROWS else -1.
		else:
			a = CAP-ROW
			s = 1. if n<places.size()+COLS else -1.
		var from := maxf(a,0.)
		var to := a+ROW
		var p := func(col: int,far: float) -> Vector3:
			return Vector3(x0+col*COL,RIDGE-far*PITCH-DECK-.03,center.y+far*s)
		faces.append_array([p.call(i,from),p.call(i+1,from),p.call(i+1,to),p.call(i,from),p.call(i+1,to),p.call(i,to)])
	deck_solid = HareForm.body_of(faces,"wood")
	deck_solid.top_level = true
	# 흙이 걷힌 판자를 삽으로 겨눌 수 있게 한다.
	deck_solid.set_meta("dig",self)
	add_child(deck_solid)

# --- 도로 덮기 ---

func close_over(n: int) -> void:
	decks.set_instance_transform(n,boards[n])
	tiles.set_instance_transform(n,places[n])
	lifted.erase(n)
	if lifted.is_empty():
		broken = false
		covering = true
		redeck()
		refill_order()
		settle_bed(Vector3(hole.get_center().x,0,hole.get_center().y))

func dump_spot(from: Vector3,side: Vector3,way: Vector3) -> Vector3:
	if covering:
		var spread := hole.grow(.1)
		var p := Vector3(dice.randf_range(spread.position.x,spread.end.x),0,dice.randf_range(spread.position.y,spread.end.y))
		p.y = height(p)
		return p
	# 파낸 흙은 되도록 드러난 지붕을 비켜 쌓는다.
	var best := super(from,side,way)
	best += Vector3(dice.randf_range(-.4,.4),0,dice.randf_range(-.4,.4))
	if inside(best):
		best.y = height(best)
	if not block.is_empty() and hole.grow(.3).has_point(Vector2(best.x,best.z)):
		var other := from-side*(best-from).dot(side)+way*.1
		if inside(other):
			other.y = height(other)
			return other
	return best

## 구멍 자리를 덮은 흙의 평균 두께
func buried_by() -> float:
	var sum := 0.
	for k in range(4):
		for i in range(4):
			var p := Vector3(hole.position.x+hole.size.x*(i+.5)/4.,0,hole.position.y+hole.size.y*(k+.5)/4.)
			sum += height(p)-under(p.x,p.z)
	return sum/16.

func inside(p: Vector3) -> bool:
	if covering and over_hole(p,-.05):
		return false
	return super(p)

func heap(p: Vector3,size: float) -> void:
	last = p
	if covering:
		filled += 1
		size = maxf(size,.006)*2.4
	super(p,size)

# --- 한 삽마다 건드린 둘레만 다시 고친다 ---

func slump() -> void:
	var low := Vector2i(1,1)
	var far := Vector2i(count-1,count-1)
	if last.is_finite():
		var c := Vector2i(int((last.x-position.x)/CELL),int((last.z-position.z)/CELL))
		low = (c-Vector2i.ONE*13).clamp(low,far)
		far = (c+Vector2i.ONE*13).clamp(low,far)
	var row := count+1
	var steep := CELL*FIRM
	var soft := CELL*LOOSE
	for turn in range(12):
		var stir := false
		for k in range(low.y,far.y+1):
			for i in range(low.x,far.x+1):
				var a := k*row+i
				if worked[a]<=0.:
					continue
				for b: int in [a+1,a-1,a+row,a-row]:
					var over := high[b]-high[a]
					var from := b
					var to := a
					var limit := soft if worked[b]>0. else steep
					if over<0.:
						over = -over
						from = a
						to = b
						limit = soft
					var line := b%row
					if over>limit and line>0 and line<count and b>count and b<count*row:
						var part := minf((over-limit)*.2,high[from]-bed[from])
						if part>.0004:
							high[from] -= part
							high[to] += part
							worked[to] = maxf(worked[to],.6)
							stir = true
		if not stir:
			return

func refill_order() -> void:
	order.clear()
	for k in range(count):
		for i in range(count):
			if broken and hole.grow(-.012).has_point(Vector2(position.x+(i+.5)*CELL,position.z+(k+.5)*CELL)):
				continue
			var a := spot(i,k)
			order.append_array([a,a+1,a+count+2,a,a+count+2,a+count+1])

func rebuild() -> void:
	var low := Vector2i.ZERO
	var far := Vector2i(count,count)
	if points.is_empty():
		points.resize(high.size())
		normals.resize(high.size())
		tints.resize(high.size())
		refill_order()
	elif last.is_finite():
		var c := Vector2i(int((last.x-position.x)/CELL),int((last.z-position.z)/CELL))
		low = (c-Vector2i.ONE*15).clamp(Vector2i.ZERO,far)
		far = (c+Vector2i.ONE*15).clamp(Vector2i.ZERO,far)
	for k in range(low.y,far.y+1):
		for i in range(low.x,far.x+1):
			var a := spot(i,k)
			points[a] = Vector3(i*CELL,high[a],k*CELL)
			normals[a] = Vector3((high[spot(maxi(i-1,0),k)]-high[spot(mini(i+1,count),k)])/(CELL*2.),1.,(high[spot(i,maxi(k-1,0))]-high[spot(i,mini(k+1,count))])/(CELL*2.)).normalized()
			tints[a] = Color(0,worked[a],.1)
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_NORMAL] = normals
	parts[Mesh.ARRAY_COLOR] = tints
	parts[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
	shown.mesh = mesh
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	hull.set_faces(mesh.get_faces())

func patch_near(p: Vector3) -> bool:
	return area().grow(.6).has_point(Vector2(p.x,p.z))
