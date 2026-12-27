class_name HareGrave extends HareDigPatch
## 파기 시작한 자리의 땅과 그 밑. 숲이 누그러진 데면 어디를 파도 묻힌 기와지붕이 나온다.
## 기와 한 장을 처음 빼는 순간 집이 그 밑에 놓인다. 그 뒤에 딴 데를 파면 얕은 데서 뿌리에 걸리고, 같은 집 위면 그 지붕이 이어진다.
## 기와 한 장, 이어서 두 장 → 판자를 찔러 좁은 틈 → 들여다보기 → 나머지를 세 장씩 걷고 판자를 마저 부수면 몸이 들어간다. 나중에 도로 덮는다.
enum Kind { ROOF, SIDE, ROOTS }
const SIZE := 4.8
const COL := .27
const ROW := .235
const PITCH := .4
const CAP := .17
const COLS := 18
const ROWS := 9
const DECK := .075
const CAP_ROWS := 2
## 판자가 꺼질 때까지 찌르는 횟수. 한 번 누르면 두 번 찌른다.
const BLOWS := 2
## 집을 지을 때의 용마루 높이. 실제 높이는 땅을 보고 정한다(ridge).
const RIDGE := 0.
## 묻힌 기와까지의 흙 두께. 이보다 깊으면 팔 엄두가 나지 않는다.
const WALL := 2.6
const DEEPEST := .95
## 겨눈 자리에서 본 집의 자리. x 는 옆으로 옮긴 거리, y 는 겨눈 데가 용마루에서 몇째 줄인지
const SHIFTS: Array[Vector2] = [Vector2(0,2.5),Vector2(0,1.7),Vector2(0,3.4),Vector2(.5,2.5),Vector2(-.5,2.5),Vector2(.5,1.7),Vector2(-.5,1.7),Vector2(.5,3.4),Vector2(-.5,3.4)]
var kind := Kind.ROOTS
var size := 2.4
## 집 가운데와 용마루 높이, 기와 첫 줄의 x
var center := Vector2.ZERO
## 삽날이 단단한 것에 부딪힌 횟수
var knocks := 0
var stilled := false
var ridge := 0.
var first := 0.
var land: HareSlope
var trunks: Array[Vector3] = []
## 파기 전의 땅 높이
var top := PackedFloat32Array()
var knots := FastNoiseLite.new()
var tiles: MultiMesh
var decks: MultiMesh
var places: Array[Transform3D] = []
var boards: Array[Transform3D] = []
var lifted := {}
var block: Array[int] = []
## 처음 빼는 석 장. 이 밑의 판자를 부수면 들여다볼 틈이 난다.
var slit: Array[int] = []
## 드러난 판자를 찌른 횟수와 부서진 판자
var blows := 0
var gone := {}
## 틈으로 안을 들여다보았는가
var peered := false
## 다른 구덩이에 집이 놓여 여기서는 기와를 빼지 않는다.
var shut := false
var hole := Rect2()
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
## 차례대로: 첫 기와를 뺐다, 판자를 찔렀다(자리, 부서졌는가), 몸이 들어갈 만큼 뚫렸다
signal settled
signal cracked(at: Vector3,broke: bool)
signal opened

## 겨눈 데를 품는 네모를 잡고 그 밑에 무엇이 있을지 정한다. 이미 판 땅과 겹쳐 자리가 없으면 거짓
func choose(slope: HareSlope,aim: Vector2,house: HareGrave) -> bool:
	land = slope
	if house==null:
		size = SIZE
		# 겨눈 데서 기와가 알맞은 깊이에 나오도록 집을 조금씩 옮겨 본다.
		for by: Vector2 in SHIFTS:
			center = ((aim+Vector2(by.x,-CAP-ROW*by.y))/HareSlope.GRID).round()*HareSlope.GRID
			if roomy(center) and hang(aim):
				kind = Kind.ROOF
				first = center.x-SIZE*.5
				return true
	size = 2.4
	if house:
		center = house.center
		ridge = house.ridge
		first = house.first+COLS*COL*signf(aim.x-center.x)
		var by := (aim-center).abs()
		if by.x>SIZE*.5 and by.x<HareSunkenHouse.X+.2 and by.y<CAP+ROW*ROWS:
			kind = Kind.SIDE
	for n in range(49):
		# 가까운 데부터 겹치지 않는 자리를 찾는다.
		var by := Vector2(ceili((n%7)*.5)*(1 if n%2 else -1),ceili((n/7)*.5)*(1 if (n/7)%2 else -1))
		var at := ((aim/HareSlope.GRID).round()+by)*HareSlope.GRID
		var off := (aim-at).abs()
		if maxf(off.x,off.y)<size*.5-.33 and roomy(at):
			position = Vector3(at.x,0,at.y)
			return true
	return false

func roomy(at: Vector2) -> bool:
	for gap in land.gaps:
		if gap.grow(-.01).intersects(Rect2(at-Vector2.ONE*size*.5,Vector2.ONE*size)):
			return false
	return true

# 집이 어디서도 땅 위로 나오지 않게 용마루를 낮춘다. 너무 깊어지거나 나무 밑이면 집을 둘 만한 데가 아니다.
func hang(aim: Vector2) -> bool:
	if land.trunk_near(aim)<.45:
		return false
	ridge = INF
	for k in range(-5,6):
		for i in range(-7,8):
			ridge = minf(ridge,land.ground(center.x+i*.7,center.y+k*.56)+absf(k)*.56*PITCH-.17)
	var deep := land.ground(aim.x,aim.y)-(ridge-absf(aim.y-center.y)*PITCH)
	ridge -= maxf(0.,.38-deep)
	return deep<DEEPEST

func build() -> void:
	broad = 1.45
	dice.seed = 8
	knots.seed = 5
	knots.frequency = .9
	var middle := center if kind==Kind.ROOF else Vector2(position.x,position.z)
	for one in land.trunks:
		if Vector2(one.x,one.y).distance_to(middle)<size+.8:
			trunks.append(one)
	if kind!=Kind.ROOTS:
		roof()
	var corner := middle-Vector2.ONE*size*.5
	land.open_up(Rect2(corner,Vector2.ONE*size))
	lay(corner,size,land.ground,under,land.soil)
	top = high.duplicate()
	if kind==Kind.ROOF:
		redeck()
	else:
		tangle(corner)

func area() -> Rect2:
	return Rect2(position.x,position.z,size,size)

# 흙 밑에 얽힌 뿌리. 삽은 이것을 자르지 못한다.
func tangle(corner: Vector2) -> void:
	var form := HareForm.new()
	add_child(form)
	form.top_level = true
	for n in range(9):
		var p := corner+Vector2(dice.randf(),dice.randf())*size
		var way := Vector2.from_angle(dice.randf()*TAU)
		var points := PackedVector3Array()
		var thick := PackedFloat32Array()
		var r := dice.randf_range(.012,.034)
		for i in range(10):
			if not Rect2(corner,Vector2.ONE*size).grow(-.1).has_point(p):
				break
			points.append(Vector3(p.x,float(under(p.x,p.y))-.01+r*.3,p.y))
			thick.append(r*lerpf(1.,.4,i/9.))
			way = way.rotated(dice.randf_range(-.35,.35))
			p += way*.13
		if points.size()>2 and points[0].y<land.ground(points[0].x,points[0].z)-.06:
			form.root("bark",points,thick,false)
	form.pour()

# --- 지붕 ---

func wave(u: float) -> float:
	return pow(.5+.5*sin((u+SIZE*.5)*TAU/COL),1.6)*.045

## 몇 번째 기와인가. 용마루 위와 바깥은 -1
func tile_at(x: float,z: float) -> int:
	var v := z-center.y
	var a := absf(v)-CAP
	var i := floori((x-first)/COL)
	var k := int(a/ROW)
	if a<0. or i<0 or i>=COLS or k>=ROWS or absf(x-center.x)>HareSunkenHouse.X+.3:
		return -1
	return ((0 if v>=0. else 1)*ROWS+k)*COLS+i

func plane(z: float) -> float:
	return ridge-absf(z-center.y)*PITCH

func under(x: float,z: float) -> float:
	for one in trunks:
		if Vector2(one.x-x,one.y-z).length()<one.z+.3:
			return land.ground(x,z)-.05
	if kind==Kind.ROOTS or kind==Kind.SIDE and tile_at(x,z)<0:
		return land.ground(x,z)-.15-.12*absf(knots.get_noise_2d(x,z))
	var a := absf(z-center.y)
	if a<CAP:
		return ridge+.1-pow(a/CAP,2.)*.06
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
		var at := Vector3(first+(i+.5)*COL,ridge-a*PITCH,center.y+a*s)
		if s<0.:
			turn = turn*Basis(Vector3.UP,PI)
		turn = turn*Basis.from_euler(Vector3(dice.randf_range(-.012,.012),dice.randf_range(-.02,.02),dice.randf_range(-.01,.01)))
		places.append(Transform3D(turn,at+Vector3.UP*dice.randf_range(-.004,.006)))
		boards.append(Transform3D(Basis(Vector3.RIGHT,tilt*s),at-Vector3.UP*DECK))
		tiles.set_instance_transform(n,places[n])
		decks.set_instance_transform(n,boards[n])
		if kind==Kind.SIDE:
			# 집의 지붕 판자는 HareSunkenHouse 에 붙어 있다.
			for group: MultiMesh in [tiles,decks]:
				if group==decks or absf(at.x-center.x)>HareSunkenHouse.X+.3:
					group.set_instance_transform(n,Transform3D(Basis.from_scale(Vector3.ONE*.0001),at))
	if kind==Kind.SIDE:
		return
	# 용마루: 납작한 기와 두 켜 위에 둥근 기와
	var tops := HareForm.new()
	tops.kinds = {"tile":["gen/p_kawara_ibushi",.9,Color(.33,.34,.36),.62,"tile"]}
	for k in range(17):
		var x := center.x-SIZE*.5+k*.29
		for row in range(2):
			tops.box("tile",Vector3(x+row*.1,ridge-.02+row*.035,center.y-.16+row*.02),Vector3(x+row*.1+.284,ridge+.012+row*.035,center.y+.16-row*.02),false)
		var made := tops.tool("tile",false)
		for i in range(8):
			for c: Vector2i in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(1,0)]:
				var a := (i+c.y)/8.*PI
				var r := .085+(.008 if c.x==0 else 0.)
				made.set_normal(Vector3(0,sin(a),cos(a)))
				made.add_vertex(Vector3(x+c.x*.3,ridge+.035+sin(a)*r*.8,center.y+cos(a)*r))
	add_child(tops)
	tops.top_level = true
	tops.pour()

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

## 흙 밖으로 드러난 정도. 아홉 군데 가운데 몇 군데가 보이는가
func showing(n: int) -> int:
	var at := places[n].origin
	var out := 0
	for k in range(-1,2):
		for i in range(-1,2):
			var p := at+Vector3(i*.09,0,k*.075)
			if height(p)-float(under(p.x,p.z))<.03:
				out += 1
	return out

## 지금 들어낼 수 있는 기와. 없으면 -1
func pick(look: Vector3) -> int:
	if kind!=Kind.ROOF or shut or broken or covering:
		return -1
	var best := -1
	var least := .5 if block.is_empty() else .8
	for n: int in (range(places.size()) if block.is_empty() else (block if peered else slit)):
		if lifted.has(n):
			continue
		var row := (n/COLS)%ROWS
		if block.is_empty() and (n%COLS<1 or n%COLS>COLS-2 or row<1 or row>4):
			continue
		var at := places[n].origin
		var far := Vector2(at.x-look.x,at.z-look.z).length()
		if far<least and inside(at) and (peered or worked_at(at)>.3) and showing(n)>=3:
			least = far
			best = n
	return best

## 집 자리가 정해진 뒤 다음에 걷을 기와. 흙에 덮여 있어도 된다. 지금 걷을 것이 없으면 -1
func next_tile() -> int:
	if shut or broken or covering:
		return -1
	for n: int in (block if peered else slit):
		if not lifted.has(n):
			return n
	return -1

func lure(p: Vector3) -> Vector3:
	# 지붕 끝이나 용마루를 겨눴으면 기와를 뺄 수 있는 줄로 당겨 판다. 몇 삽을 파도 아무것도 안 나오는 데가 없게 한다.
	if kind==Kind.ROOF and block.is_empty() and not shut:
		var by := p.z-center.y
		var far := clampf(absf(by),CAP+1.5*ROW,CAP+4.5*ROW)
		var x := clampf(p.x,first+1.5*COL,first+(COLS-1.5)*COL)
		return Vector3(x,0,center.y+(far if by>=0. else -far))
	var best := p
	# 이미 드러났거나 걷어 낸 자리를 겨눴으면 남은 데를 찾아 판다.
	var here := tile_at(p.x,p.z)
	var least := 1.05 if here>=0 and here in block and (lifted.has(here) or showing(here)>=3) else .42
	for n: int in (block if peered else slit):
		if lifted.has(n) or showing(n)>=3:
			continue
		var at := places[n].origin
		var far := Vector2(at.x-p.x,at.z-p.z).length()
		if far<least and inside(at):
			least = far
			best = at
	return best

func worked_at(p: Vector3) -> float:
	return worked[spot(clampi(int((p.x-position.x)/CELL),0,count),clampi(int((p.z-position.z)/CELL),0,count))]

func lift(n: int) -> void:
	if block.is_empty():
		var i := n%COLS
		var k := (n/COLS)%ROWS
		var s := n/(COLS*ROWS)
		for row in range(k-1,k+2):
			for col in range(i-1,i+2):
				block.append((s*ROWS+row)*COLS+col)
				if row==k:
					slit.append(block[-1])
		var a := CAP+(k-1)*ROW
		hole = Rect2(first+(i-1)*COL,center.y+a if s==0 else center.y-a-ROW*3.,COL*3.,ROW*3.)
		settled.emit()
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
					var to := under(x,z)+(-.02 if lifted.has(tile_at(x,z)) else .004+maxf(far,0.)*2.2)
					if high[spot(i,k)]>to:
						high[spot(i,k)] = to
						worked[spot(i,k)] = 1.
	last = at
	slump()
	rebuild()

func all_in(these: Array[int],where: Dictionary) -> bool:
	return not these.is_empty() and these.all(func(n: int) -> bool: return where.has(n))

func slit_open() -> bool:
	return all_in(slit,gone)

## 겨눈 데서 가까운, 삽으로 찔러 부술 판자. 없으면 -1
func board_near(p: Vector3) -> int:
	var best := -1
	if broken or covering or not all_in(slit,lifted) or slit_open() and not (peered and all_in(block,lifted)):
		return best
	var least := 1.
	for n in block:
		if lifted.has(n) and not gone.has(n):
			var far := Vector2(boards[n].origin.x-p.x,boards[n].origin.z-p.z).length()
			if far<least:
				least = far
				best = n
	return best

func over_hole(p: Vector3,more := 0.) -> bool:
	return block.size()>0 and hole.grow(more).has_point(Vector2(p.x,p.z))

func hole_middle() -> Vector3:
	var c := hole.get_center()
	return Vector3(c.x,plane(c.y)-DECK,c.y)

func knock_sound(p: Vector3) -> String:
	knocks += 1
	var found := "board" if kind==Kind.ROOTS or kind==Kind.SIDE and tile_at(p.x,p.z)<0 or lifted.has(tile_at(p.x,p.z)) else "tile"
	# 처음 기와에 닿는 순간 숲이 조용해진다.
	if found=="tile" and not stilled:
		stilled = true
		var air := HareStoryAir.of(self)
		if air:
			air.hush(.05)
			get_tree().create_timer(5.).timeout.connect(air.back.bind(7.))
	return found

## 덮을 때는 겉흙만 떠서 단단한 것에 걸리지 않는다.
func cover(p: Vector3) -> float:
	return 1. if covering else super(p)

func scoop(p: Vector3,way: Vector3,deep: float,scrape: bool) -> float:
	last = p
	var out := 0.
	if covering:
		# 숨기려고 뜨는 흙이라 새 기와를 드러내지 않게 그 위로 한 뼘은 남긴다.
		var was := bed.duplicate()
		for k in range(count+1):
			for i in range(count+1):
				var x := position.x+i*CELL
				var z := position.z+k*CELL
				if absf(x-p.x)<.5 and absf(z-p.z)<.5:
					bed[spot(i,k)] = minf(high[spot(i,k)],maxf(bed[spot(i,k)],under(x,z)+.08))
		out = maxf(super(p,way,minf(deep,.1),false),.006)
		bed = was
	else:
		out = super(p,way,deep*1.35,scrape)
	land.mow(self,p)
	# 딛고 선 앞쪽의 풀은 발에 밟혀 옆으로 눕는다.
	for far: float in [.45,.85]:
		land.flatten(p-way*far,Vector3(-way.z,0,way.x),.4)
	return out

## 삽 끝으로 판자를 찌른다. 썩은 나무라 몇 번이면 드러난 것이 한꺼번에 꺼진다.
func poke(n: int) -> void:
	blows += 1
	var bare: Array[int] = []
	for one in block:
		if lifted.has(one) and not gone.has(one):
			bare.append(one)
	if blows<BLOWS:
		for one in bare:
			var bent := boards[one]
			bent.basis = bent.basis*Basis.from_euler(Vector3(dice.randf_range(-.1,.1),dice.randf_range(-.05,.05),dice.randf_range(-.16,.16)))
			bent.origin.y -= .02*blows
			decks.set_instance_transform(one,bent)
		cracked.emit(boards[n].origin,false)
		return
	blows = 0
	for one in bare:
		gone[one] = true
		decks.set_instance_transform(one,Transform3D(Basis.from_scale(Vector3.ONE*.0001),boards[one].origin))
		for half in range(2):
			splinter(boards[one]*Transform3D(Basis.from_euler(Vector3(0,dice.randf_range(-.2,.2),0)),Vector3(-.066+half*.132,-.03,0)),Vector3(.12,.018,ROW-.02))
	broken = gone.size()>=block.size()
	redeck()
	refill_order()
	last = boards[n].origin
	if broken:
		last = Vector3.INF
		crumble()
	rebuild()
	cracked.emit(boards[n].origin,true)
	if broken:
		opened.emit()

# 판자가 꺼질 때 둘레 흙도 흘러 들어가 비스듬해진다. 곧은 흙벽과 구멍 사이에 몸이 끼지 않는다.
func crumble() -> void:
	for k in range(1,count):
		for i in range(1,count):
			var p := Vector2(position.x+i*CELL,position.z+k*CELL)
			var near := p.clamp(hole.position,hole.end)
			var to := maxf(plane(near.y)+.03+p.distance_to(near)*.95,bed[spot(i,k)])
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
	var x0 := first
	for n in range(places.size()+COLS*2):
		var a: float
		var i := n%COLS
		var s := 1.
		if n<places.size():
			if gone.has(n):
				continue
			a = CAP+((n/COLS)%ROWS)*ROW
			s = 1. if n<COLS*ROWS else -1.
		else:
			a = CAP-ROW
			s = 1. if n<places.size()+COLS else -1.
		var from := maxf(a,0.)
		var to := a+ROW
		var p := func(col: int,far: float) -> Vector3:
			return Vector3(x0+col*COL,ridge-far*PITCH-DECK-.03,center.y+far*s)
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
	gone.erase(n)
	if lifted.is_empty():
		broken = false
		covering = true
		redeck()
		refill_order()
		settle_bed(Vector3(hole.get_center().x,0,hole.get_center().y))

func dump_spot(from: Vector3,side: Vector3,way: Vector3) -> Vector3:
	if covering:
		# 기와가 가장 많이 드러난 데로 던진다.
		var p := Vector3(hole.get_center().x,0,hole.get_center().y)
		var least := INF
		for one: Vector3 in bare(.16):
			var thin := one.y+dice.randf()*.03
			if thin<least:
				least = thin
				p = one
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

## 파헤친 자리에서 흙이 thick 보다 얇게 덮인 점들. y 에는 둘레까지 고른 두께를 담는다.
func bare(thick: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in range(3,count-2,2):
		for i in range(3,count-2,2):
			var p := Vector3(position.x+i*CELL,0,position.z+k*CELL)
			if worked[spot(i,k)]<=0. or not (hole.grow(.02).has_point(Vector2(p.x,p.z)) or tile_at(p.x,p.z)>=0 and high[spot(i,k)]-under(p.x,p.z)<.03):
				continue
			var sum := 0.
			for off: Vector2 in [Vector2.ZERO,Vector2(.12,0),Vector2(-.12,0),Vector2(0,.12),Vector2(0,-.12)]:
				var q := p+Vector3(off.x,0,off.y)
				sum += clampf(height(q)-under(q.x,q.z),0.,.4)
			if sum/5.<thick:
				out.append(Vector3(p.x,sum/5.,p.z))
	return out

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
		size = maxf(size,.006)*5.5
	super(p,size)
	land.mow(self,p,.6)

# --- 한 삽마다 건드린 둘레만 다시 고친다 ---

func slump() -> void:
	var low := Vector2i(1,1)
	var far := Vector2i(count-1,count-1)
	if last.is_finite():
		var c := Vector2i(int((last.x-position.x)/CELL),int((last.z-position.z)/CELL))
		low = (c-Vector2i.ONE*13).clamp(low,far)
		far = (c+Vector2i.ONE*13).clamp(low,far)
	var row := count+1
	# 쌓인 흙은 흘러내리고, 파 내려간 옆벽은 뿌리가 붙들어 꽤 곧게 선다.
	var steep := CELL*WALL
	var soft := CELL*LOOSE
	if covering:
		# 도로 던져 넣은 흙은 뿌리가 없어 구덩이 안에서도 평평하게 퍼진다.
		steep = CELL*.42
		soft = CELL*.42
	for turn in range(40 if covering else 12):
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
					var limit := soft if high[b]>top[b]+.015 else steep
					if over<0.:
						over = -over
						from = a
						to = b
						limit = soft if high[a]>top[a]+.015 else steep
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
			if not gone.is_empty() and gone.has(tile_at(position.x+(i+.5)*CELL,position.z+(k+.5)*CELL)):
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
	return area().grow(-.2).has_point(Vector2(p.x,p.z))

# --- 그날의 모양을 남기고 되살리기 ---

## 판 자리의 모양. 저장할 수 있게 수와 배열만 담는다. dirt 는 [칸 번호, 높이(mm)] 를 이어 적은 것
func keep() -> Dictionary:
	var dirt: Array = []
	for n in range(high.size()):
		if worked[n]>0.:
			dirt.append_array([n,roundi(high[n]*1000.)])
	return {"center":[center.x,center.y],"ridge":ridge,"block":block,"hole":[hole.position.x,hole.position.y,hole.size.x,hole.size.y],"dirt":dirt}

## keep() 이 남긴 자리를 그대로 다시 놓는다. land 는 같은 산이어야 한다.
func restore(slope: HareSlope,kept: Dictionary) -> void:
	land = slope
	size = SIZE
	kind = Kind.ROOF
	center = Vector2(kept.center[0],kept.center[1])
	ridge = kept.ridge
	first = center.x-SIZE*.5
	build()
	for n: Variant in kept.block:
		block.append(int(n))
	hole = Rect2(kept.hole[0],kept.hole[1],kept.hole[2],kept.hole[3])
	for i in range(0,(kept.dirt as Array).size(),2):
		var at := int(kept.dirt[i])
		high[at] = float(kept.dirt[i+1])*.001
		worked[at] = 1.
	last = Vector3.INF
	rebuild()

## 새벽 산을 건너뛰어 남은 것이 없을 때, 흔한 자리에 팠다가 덮은 것으로 한다.
func pretend(slope: HareSlope) -> void:
	choose(slope,Vector2(-1.3,-25.2),null)
	build()
	lift(CAP_ROWS*COLS+COLS/2)
	for n: int in block:
		close_over(n)
	loosen(1.)

## 덮은 흙을 걷어 낸 정도. 1 이면 덮인 그대로, 0 이면 기와와 판자가 드러난다.
func loosen(left: float) -> void:
	for k in range(1,count):
		for i in range(1,count):
			var p := Vector2(position.x+i*CELL,position.z+k*CELL)
			var far := p.distance_to(p.clamp(hole.position,hole.end))
			if far>1.1:
				continue
			var low := under(p.x,p.y)+.01+far*.8
			var a := spot(i,k)
			if left>=1.:
				high[a] = minf(top[a],low+.13)
			else:
				high[a] = minf(high[a],maxf(low,lerpf(low,high[a],left)))
			worked[a] = 1.
	last = Vector3.INF
	rebuild()

## 기와와 판자를 한꺼번에 들어내 구멍을 연다.
func burst() -> void:
	covering = false
	for n: int in block:
		lifted[n] = true
		gone[n] = true
		for group: MultiMesh in [tiles,decks]:
			group.set_instance_transform(n,Transform3D(Basis.from_scale(Vector3.ONE*.0001),places[n].origin+Vector3.DOWN*.3))
	broken = true
	redeck()
	refill_order()
	crumble()
	last = Vector3.INF
	rebuild()

## 덮은 흙이 밑에서 한 번 들썩인다.
func heave(tall: float) -> void:
	var was := high.duplicate()
	var c := hole.get_center()
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_method(func(t: float) -> void:
		for k in range(1,count):
			for i in range(1,count):
				var far := Vector2(position.x+i*CELL-c.x,position.z+k*CELL-c.y).length()
				if far<.9:
					high[spot(i,k)] = was[spot(i,k)]+tall*sin(t*PI)*(1.-smoothstep(.15,.9,far))
		last = Vector3.INF
		rebuild(),0.,1.,.55)
