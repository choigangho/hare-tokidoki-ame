extends "res://world/districts/east/ShrineLane.gd"
## 신사 담. 막돌 석축 위에 시멘트 띠와 회벽을 올리고 물결 기와를 얹었다. N099·N095·N087·N082·N076 사진에서 읽었다. 높이와 돌 크기는 추정이다.
## 갈림길 쪽은 크기가 섞인 거친 막돌을 줄지어 쌓고, 체육관 뒤는 막돌을 비스듬히 끼워 시멘트로 메웠다.
const LIME := .66
const TILE_SHADE := Color(.335,.300,.235)

# line은 길을 오른쪽에 두고 걷는 차례다. road는 갈림길 모퉁이까지, coursed는 줄지어 쌓은 마지막 점의 차례다.
func raise(line: Array,low: Callable,top: Callable,road: int,coursed: int) -> void:
	wall = Transform3D.IDENTITY
	var face := pushed(line,.16)
	var lows := line.map(func(p: Vector2) -> float: return float(low.call(p))-.45)
	var tops := line.map(func(p: Vector2) -> float: return top.call(p))
	var stone := tops.map(func(y: float) -> float: return y-.24)
	var last := line.size()-1
	if road>0:
		masonry(face,lows,stone,0,road,1101,[1])
	if coursed>road:
		masonry(face,lows,stone,road,coursed,1102,[0] if road>0 else [])
	if last>coursed:
		rubble_wall(face,lows,stone,coursed,last,1103)
	lime_top(line,tops,road)
	close("TempleWall_")
	finish_tubes(tubes,12)
	tufts(face,stone)

func pushed(line: Array,d: float) -> Array:
	var out := []
	for i in line.size():
		var u: Vector2 = ((line[i]-line[i-1]) if i>0 else (line[1]-line[0])).normalized()
		var w: Vector2 = ((line[i+1]-line[i]) if i<line.size()-1 else (line[i]-line[i-1])).normalized()
		var n := Vector2(u.y,-u.x)
		var m := Vector2(w.y,-w.x)
		out.append((line[i] as Vector2)+(n+m)/maxf(1.+n.dot(m),.7)*d)
	return out

func near_of(line: Array,from: int,to: int) -> Array:
	return [line[from-1] if from>0 else null,line[to+1] if to<line.size()-1 else null]

# 크기가 섞인 어두운 막돌. 틈이 깊고 군데군데 시멘트가 빠졌다.
func masonry(line: Array,low: Array,high: Array,from: int,to: int,seed_index: int,corners: Array) -> void:
	var face := CarvedWall.new(line.slice(from,to+1),low.slice(from,to+1),high.slice(from,to+1),-1.,.17,seed_index,.14,near_of(line,from,to))
	face.tones = ["73695b","665d51","7e7260","5d564d","776d5e","6b6358","82786a","625b51"]
	face.roundness = .32
	face.mortar = .35
	face.mud = Color(.22,.205,.175)
	face.ragged = .012
	face.chip = .030
	face.drip = .35
	face.shade = Vector2(.78,1.08)
	face.quoin = Vector3(.27,.54,.32)
	face.backing()
	face.mixed(.31,corners,.008,.020,.20)
	face_up(face,"TempleStone%d" % from)
	scan_over(get_child(-1),"step_granite",1.35,1.35)

# 납작한 막돌을 비스듬히 끼우고 틈을 회색 시멘트로 메운 석축
func rubble_wall(line: Array,low: Array,high: Array,from: int,to: int,seed_index: int) -> void:
	var face := CarvedWall.new(line.slice(from,to+1),low.slice(from,to+1),high.slice(from,to+1),-1.,.17,seed_index,.30,near_of(line,from,to))
	face.tones = ["5b5752","524f4b","66615a","4b4846","605a52","595753","6d6860","524b47","5f5c58"]
	face.roundness = .32
	face.mortar = 1.
	face.mud = Color(.37,.37,.35)
	face.drip = .35
	face.shade = Vector2(.80,1.10)
	face.fill(.40,[],.016,.016)
	face.backing()
	face_up(face,"TempleRubble%d" % from)
	scan_over(get_child(-1),"step_granite",1.35,1.35)

# 시멘트 띠, 회벽, 기와
func lime_top(line: Array,tops: Array,road: int) -> void:
	var tiles := SurfaceTool.new()
	tiles.begin(Mesh.PRIMITIVE_TRIANGLES)
	var band := pushed(line,-.08)
	var body := pushed(line,-.09)
	var ridge := pushed(line,-.09)
	for i in line.size()-1:
		var more := .13 if road>0 and (i==road or i==road-1) else .01
		var a := Vector3(band[i].x,tops[i]-.12,-band[i].y)
		var c := Vector3(band[i+1].x,tops[i+1]-.12,-band[i+1].y)
		var u := (c-a).normalized()
		var from := a-u*(more if i==road else .01)
		var to := c+u*(more if i==road-1 else .01)
		span(from,to,.47,.26,"w#5e5d57")
		from = Vector3(body[i].x,tops[i]+LIME*.5,-body[i].y)
		to = Vector3(body[i+1].x,tops[i+1]+LIME*.5,-body[i+1].y)
		span(from-u*.01,to+u*.01,.29,LIME+.02,"2#efeadb")
		var peak := Vector3.UP*(LIME+.245)
		var p := Vector3(ridge[i].x,tops[i],-ridge[i].y)+peak
		var q := Vector3(ridge[i+1].x,tops[i+1],-ridge[i+1].y)+peak
		var flat := (q-p).cross(Vector3.UP).normalized()
		# 기와 밑을 층층이 채운 흙과 처마널. 비면 밑에서 하늘이 비친다.
		for bed: Vector3 in [Vector3(.74,.018,.046),Vector3(.42,.06,.016),Vector3(.48,.09,.088),Vector3(.27,.07,.160)]:
			var lift := Vector3.UP*(LIME*.5+bed.z)
			span(from+lift-u*.02,to+lift+u*.02,bed.x,bed.y,"2#d8d1c0" if bed.x>.4 and bed.x<.45 else "544d40")
		for side: float in [1.,-1.]:
			var down := (flat*side*.40+Vector3.DOWN*.185).normalized()
			pantiles(tiles,p-u*.02+flat*side*.02,(q-p).normalized(),down,p.distance_to(q)+.04,.43,8,PackedVector2Array(),TILE_SHADE,.45)
		span(p+Vector3.UP*.045-u*.02,q+Vector3.UP*.045+u*.02,.21,.05,"4d4639")
		span(p+Vector3.UP*.090-u*.02,q+Vector3.UP*.090+u*.02,.17,.045,"564e40")
		ridge_bar(tiles,p+Vector3.UP*.10,q+Vector3.UP*.10,flat)
	tiled(tiles,"TempleTiles",.9)

# 용마루에 엎어 이은 둥근 기와. 토막마다 끝이 조금 벌어진다.
func ridge_bar(tool: SurfaceTool,a: Vector3,c: Vector3,flat: Vector3) -> void:
	var count := maxi(1,roundi(a.distance_to(c)/.29))
	for k in count:
		var from := a.lerp(c,float(k)/count)
		var to := a.lerp(c,(k+1.04)/count)
		var tone := .88+.22*dice.randf()
		var tint := Color(TILE_SHADE.r*tone,TILE_SHADE.g*tone,TILE_SHADE.b*tone)
		for j in 8:
			var n0 := flat*cos(PI*j/8.)+Vector3.UP*sin(PI*j/8.)
			var n1 := flat*cos(PI*(j+1)/8.)+Vector3.UP*sin(PI*(j+1)/8.)
			tile_face(tool,[from+n0*.072,from+n1*.072,to+n1*.080,to+n0*.080],[n0,n1,n1,n0],n0+n1,[tint,tint,tint,tint])

# 시멘트 띠 밑과 돌 틈에 돋은 풀
func tufts(face: Array,stone: Array) -> void:
	dice.seed = 1104
	for i in face.size()-1:
		var a: Vector2 = face[i]
		var c: Vector2 = face[i+1]
		var u := (c-a).normalized()
		var out := Vector3(u.y,0,u.x)
		for k in roundi(a.distance_to(c)*.55):
			var t := dice.randf()
			var p := a.lerp(c,t)
			var drop := dice.randf()*.06 if dice.randf()<.6 else dice.randf_range(.3,1.7)
			var at := Vector3(p.x,lerpf(stone[i],stone[i+1],t)-drop,-p.y)+out*(.02+drop*.07)
			for j in dice.randi_range(4,10):
				var way := (out+Vector3(dice.randf_range(-.7,.7),dice.randf_range(.1,1.),dice.randf_range(-.7,.7))).normalized()
				sprig(at+way*.015+Vector3(u.x,0,-u.y)*dice.randf_range(-.16,.16),way,dice.randf()*TAU,dice.randf_range(.16,.34),["6f8a45","7d944e","5e7a3b","8a9a5a"][dice.randi()%4])
	finish_sprigs("TempleTufts")

# 길 남쪽의 낮은 담. 안쪽은 이끼 낀 블록, 바깥은 체육관 마당까지 내려가는 막돌 석축이다.
func kerb(line: Array,level: Callable,under: float) -> void:
	wall = Transform3D.IDENTITY
	var tops := line.map(func(p: Vector2) -> float: return float(level.call(p))+.82)
	var inner := pushed(line,-.15)
	var face := CarvedWall.new(inner,line.map(func(p: Vector2) -> float: return float(level.call(p))-.10),tops,1.,.0,1105,.35)
	face.tones = ["6b665b","625d52","736d61","676256"]
	face.shade = Vector2(.86,1.06)
	face.mud = Color(.30,.29,.26)
	face.mortar = .6
	face.chamfer = .008
	face.flat = true
	face.drip = .5
	face.courses(.39,.19,.005,.006)
	face.backing()
	face_up(face,"GymKerbBlocks","p_conc_rough",.9)
	scan_over(get_child(-1),"aggregate",.9,1.3)
	rubble_wall(pushed(line,.17),line.map(func(_p: Vector2) -> float: return under),tops.map(func(y: float) -> float: return y-.02),0,line.size()-1,1106)
	for i in line.size()-1:
		var a := Vector3(line[i].x,tops[i]+.04,-line[i].y)
		var c := Vector3(line[i+1].x,tops[i+1]+.04,-line[i+1].y)
		var n := maxi(1,roundi(a.distance_to(c)/.75))
		for k in n:
			span(a.lerp(c,float(k)/n),a.lerp(c,(k+.992)/n),.37,.10,["w#5f5b52","w#58544b","w#67625a"][(i+k*2)%3])
	close("GymKerb_")

func edge(left: Array,right: Array,left_up: float,right_up: float,level: Callable) -> void:
	var cells := []
	for i in left.size()-1:
		var ring := []
		for q: Array in [[left[i],left_up],[left[i+1],left_up],[right[i+1],right_up],[right[i],right_up]]:
			var p: Vector2 = q[0]
			ring.append(Vector3(p.x,float(level.call(p))+float(q[1]),-p.y))
		cells.append([ring,ring.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.z))])
	sheet(cells,part_material("w#47453f"),"GymEdge")
