extends "res://world/districts/east/HighStreet.gd"
## 육교 동쪽 큰길에서 보이는 본통 북쪽 집들의 뒷면과 보도 난간. N247·N230·N241·N226 사진에서 쟀다.
## 카메라는 집터 모서리 방향으로 맞췄다(N247 눈높이 약 2.0 m, N230 약 1.65 m, 추정).
const MAUVE := "2#989090"
const BEIGE := "2#c6b7a6"
const WHITE_TILE := "1#cfcdc6"
const ALU := "b9bab3"
const RUST := "6f5244"
const BLACK := "2b2b2b"
const KERB := "a29f94"
# 검은 난간. 사이는 사람이 드나드는 틈과 전봇대 자리다.
const RAILS := [[78.6,83.5],[88.6,93.2],[94.2,106.]]
var feet := PackedVector3Array()

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	var homes := {}
	for house: Dictionary in world.houses:
		if house.id in ["B2497","B2499","B2493"]:
			homes[house.id] = house
	brown_house(homes.B2497)
	tea_back(homes.B2499,homes.B2497)
	white_block(homes.B2493)
	wall = Transform3D.IDENTITY
	for run: Array in RAILS:
		railing(run[0],run[1],height)
	anchors(height)
	speed_mark(105.5,height)
	close("AvenueRail_")

# 바닥 모양대로 세운 덩어리. 점은 위에서 보아 시계 방향(지도 동·북)이다.
func prism(points: Array,low: float,high: float,tint: String) -> void:
	# 점을 거꾸로 돌려 주면 윗면이 아래를 보아 새까맣게 나온다. 도는 방향을 맞춘다.
	var area := 0.
	for i in points.size():
		area += (points[i] as Vector2).cross(points[(i+1)%points.size()])
	if area>0.:
		points = points.duplicate()
		points.reverse()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := points.size()
	for i in n:
		var a := Vector3(points[i].x,0,-points[i].y)
		var c := Vector3(points[(i+1)%n].x,0,-points[(i+1)%n].y)
		st.set_normal((c-a).cross(Vector3.UP).normalized()*-1.)
		var q := [a+Vector3.UP*low,a+Vector3.UP*high,c+Vector3.UP*high,c+Vector3.UP*low]
		for k: int in [0,2,1,0,3,2]:
			st.add_vertex(q[k])
	st.set_normal(Vector3.UP)
	for i in range(1,n-1):
		for k: int in [0,i,i+1]:
			st.add_vertex(Vector3(points[k].x,high,-points[k].y))
	var mat := part_material(tint).duplicate()
	if mat is BaseMaterial3D:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body := MeshInstance3D.new()
	body.mesh = st.commit()
	body.material_override = mat
	body.name = "Block"
	add_child(body)

func pane(x0: float,x1: float,low: float,high: float,z: float,sheets: int,tint:=ALU) -> void:
	var m := (x0+x1)*.5
	var y := (low+high)*.5
	b(m,y,z,x1-x0,high-low,.03,"5d6462")
	for i in sheets+1:
		b(lerpf(x0,x1,float(i)/sheets),y,z+.03,.05,high-low+.05,.05,tint)
	for at: float in [low,high]:
		b(m,at,z+.03,x1-x0+.05,.05,.06,tint)
	b(m,low-.05,z+.06,x1-x0+.12,.04,.14,"8d8977")

# 유리에 비치는 커튼. 짝마다 조금씩 덜 닫히고 주름이 진다.
func curtain(x0: float,x1: float,low: float,high: float,z: float,sheets: int,tint: String,seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var one := (x1-x0)/sheets
	for i in sheets:
		var from := x0+one*i+.03
		var wide := (one-.06)*(1. if rng.randf()<.6 else rng.randf_range(.55,.85))
		if i%2==1:
			from += one-.06-wide
		var folds := maxi(3,roundi(wide/.085))
		for k in folds:
			var tone := Color(tint).darkened(.07*float(k%2)+rng.randf()*.07)
			b(from+(k+.5)*wide/folds,(low+high)*.5+.01,z+.020,wide/folds+.002,high-low-.05,.006,tone.to_html(false))

# 갈색 집의 몸통과 벽 앞 물건. 벽면은 RoadBacks.gd에 있다.
func brown_house(house: Dictionary) -> void:
	var p: Array = house.poly
	var east := Vector2(p[3][0],p[3][1])
	var west := Vector2(p[2][0],p[2][1])
	var inner_west := west+(Vector2(p[1][0],p[1][1])-west).normalized()*6.4
	var inner_east := east+(Vector2(p[4][0],p[4][1])-east).normalized()*6.4
	var w := face(house,2,3.75)
	prism([west,east,inner_east,inner_west],3.4,15.6,MAUVE)
	west_gable(inner_west,west)
	close("BrownBack_")

# 베이지 찻집과 차고 앞의 물건. 벽면과 지어낸 이름 小瀬茶舗는 RoadBacks.gd에 있다.
func tea_back(house: Dictionary,neighbor: Dictionary) -> void:
	var w := face(house,2,3.93)
	b(4.05,3.05-.62,.18,.22,.16,.08,"4a3a30")
	cooler(6.98,2.72,.32)
	bar(Vector3(6.98,2.70,.19),Vector3(6.98,2.20,.19),.045,"d8d4c8")
	place_prop("meter_dial",Vector3(5.32,1.66,.16))
	place_prop("vent_round",Vector3(7.72,1.9,.16))
	greenery(w)
	close("TeaBack_")
	# 옆집과의 틈을 채우는 차고
	var a := Vector2(house.poly[2][0],house.poly[2][1])
	var c := Vector2(neighbor.poly[3][0],neighbor.poly[3][1])+Vector2(.02,.02)
	face({"poly":[[c.x,c.y],[a.x,a.y]]},0,3.88)
	prism([c,a,Vector2(280.55,91.95),Vector2(277.05,90.55)],3.5,11.75,BEIGE)
	for i in 11:
		var p := a.lerp(c,i/10.)
		feet.append(Vector3(p.x,3.88,-p.y)+wall.basis.z*-.25)

# 육교 너머로 보이는 4층집 옆벽. 큰길 쪽이 한 단 높고 끝에 어두운 갓을 씌웠다(N268 H045).
func west_gable(from: Vector2,to: Vector2) -> void:
	var saved := wall
	face({"poly":[[from.x,from.y],[to.x,to.y]]},0,3.4)
	var w := from.distance_to(to)
	const TINT := "2#75695f"
	b(w*.5,12.22,.02,w+.10,.07,.20,"3f3b39")
	var x := w*.21 if (wall*Vector3(0,0,0)).distance_to(Vector3(to.x,3.4,-to.y))<1. else w*.79
	b(x,12.85,-.45,w*.40,1.20,.90,TINT)
	b(x,13.48,-.45,w*.40+.10,.07,1.0,"3f3b39")
	b(w*.5,11.1,.17,.62,.46,.26,"a5a49d")
	wall = saved

# 찻집 벽 밑에 늘어선 화분과 통(N230 H135). 모양은 tools/mesh/street_tea.py에 있고 사진처럼 꽃은 없다.
func greenery(w: float) -> void:
	for item: Array in [["tea_trough_green",.95,.40,.05],["tea_trough_bare",2.02,.38,-.03],["tea_yellow_shrub",2.42,.52,.4],["tea_blue_pot",2.72,.44,.0],
			["tea_bins",3.26,.46,.03],["tea_basket",3.80,.50,.3],["tea_tubs",4.13,.42,-.06],["tea_red_leaf",5.36,.50,.0],
			["tea_nandina",5.90,.54,.5],["tea_tall_canes",6.42,.56,1.1],["tea_thin_canes",6.86,.50,.2],["tea_navy_shrub",7.28,.54,2.0]]:
		if item[1]>w-.2:
			continue
		var at := Vector3(item[1],.02,item[2])
		place_prop(item[0],at,item[3])
		feet.append(wall*at)
	# 문 앞에 깐 푸른 발판
	b(4.86,.024,.60,.46,.012,.28,"56666f")

# N226 찻집 옆의 흰 3층집: 몸통과 실외기, 옥상 난간과 유리 지붕
func white_block(house: Dictionary) -> void:
	const WHITEWASH := "2#a9aba7"
	const HIGH := 10.45
	var ground := 3.95
	var w := face(house,4,ground)
	# 구워 둔 벽과 가게 앞장식을 덮을 만큼 앞으로 낸다.
	const OUT := .63
	var corner := func(x: float,z: float) -> Vector2:
		var p := wall*Vector3(x,0,z)
		return Vector2(p.x,-p.z)
	prism([corner.call(w,OUT-.06),corner.call(0.,OUT-.06),corner.call(0.,-6.),corner.call(w,-6.)],3.4,ground+HIGH,WHITEWASH)
	var z := OUT+.11
	# 찻집과의 틈으로 나온 옛 지붕 모서리를 덮는 기둥
	b(w+.13,HIGH*.5,OUT-.39,.28,HIGH,.66,WHITEWASH)
	# 약국과의 좁은 틈. 구워 둔 옆벽의 처마와 계량기가 비어져 나오지 않게 채운다. 사진에서도 두 집은 맞붙어 있다.
	b(-.31,HIGH*.5,OUT-.34-2.9,.64,HIGH,5.8,WHITEWASH)
	# 창과 문, 홈통이 있는 앞판은 RoadBacks.gd에 있다.
	cooler(2.55,3.10,z+.18)
	place_prop("meter_dial",Vector3(5.42,1.44,z))
	place_prop("vent_round",Vector3(4.70,2.62,z))
	place_prop("vent_round",Vector3(6.02,2.66,z))
	place_prop("vent_round",Vector3(.42,2.58,z))
	# 옥상 난간
	var rail := "4b5257"
	for run: Array in [[Vector3(.08,HIGH,OUT-.12),Vector3(w-.08,HIGH,OUT-.12)],[Vector3(w-.08,HIGH,OUT-.12),Vector3(w-.08,HIGH,-5.8)],[Vector3(.08,HIGH,OUT-.12),Vector3(.08,HIGH,-5.8)]]:
		var from: Vector3 = wall*(run[0] as Vector3)
		var to: Vector3 = wall*(run[1] as Vector3)
		var count := ceili(from.distance_to(to)/1.35)
		for i in count+1:
			piece(from.lerp(to,float(i)/count)+Vector3.UP*.42,Vector3(.05,.84,.05),rail)
		for h: float in [.45,.84]:
			span(from+Vector3.UP*h,to+Vector3.UP*h,.05,.05,rail)
	# 옥상 뒤쪽의 비스듬한 골판 지붕
	for i in 6:
		b(w-2.4+i*.42,HIGH+1.35,-3.1,.05,.05,2.4,rail)
	piece(wall*Vector3(w-1.35,HIGH+1.42,-3.1),Vector3(2.5,.03,2.5),"8d9691",wall.basis*Basis(Vector3.RIGHT,.22))
	for x: float in [w-2.5,w-.2]:
		b(x,HIGH+.7,-2.0,.05,1.4,.05,rail)
		b(x,HIGH+.7,-4.2,.05,1.4,.05,rail)
	close("WhiteBlock_")
	for i in 18:
		feet.append(wall*Vector3(w*i/17.,0,OUT-.2))

# 선로 쪽 보도에 걸친 콘크리트 받침 둘. 동쪽 것에는 전차선 기둥이 선다(Tracks.gd의 MAST).
func anchors(height: Callable) -> void:
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	for item: Array in [[99.8,1.55],[90.3,1.85]]:
		var t: float = item[0]
		var k := floori(t)
		var out: Vector3 = avenue.sides[k]
		var along := out.cross(Vector3.UP).normalized()
		var turn := Basis(along,Vector3.UP,along.cross(Vector3.UP))
		var at: Vector3 = avenue.line[k].lerp(avenue.line[k+1],t-k)+out*(8.22 if t>95. else 8.40)
		var long: float = item[1]
		piece(at+Vector3.UP*.60,Vector3(long,1.45,1.06),"2#5b584d",turn)
		piece(at+Vector3.UP*1.335,Vector3(long+.012,.03,1.072),"2#6c695d",turn)
		piece(at+Vector3.UP*.10,Vector3(long+.02,.42,1.08),"2#3f3c34",turn)
		var count := ceili(long/.35)
		for i in count+1:
			for d: float in [-.35,.1]:
				feet.append(at+along*(long*i/count-long*.5)+out*d)

# 동쪽으로 가는 차로의 제한 속도 글자
func speed_mark(t: float,height: Callable) -> void:
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	var k := floori(t)
	var at := (avenue.lane(k,0)+avenue.lane(k,2)-avenue.sides[k]*.8)*.5
	var ahead := (avenue.line[k+1]-avenue.line[k]).normalized()
	if ahead.x<0.:
		ahead = -ahead
	letter("40",at,1.5,"a2622a")
	var sign := get_child(-1) as Label3D
	sign.font = gothic
	var right := ahead.cross(Vector3.UP).normalized()
	sign.transform = Transform3D(Basis(right*.80,ahead*5.2,Vector3.UP),at+Vector3.UP*.03)

# 걸리는 자리만 잡는다. 모양은 RoadBacks.gd의 fence_run()이 만든다.
func railing(from: float,to: float,height: Callable) -> void:
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	var count := maxi(1,roundi((to-from)*.86/1.9))
	var prev := Vector3.ZERO
	for i in count+1:
		var t := lerpf(from,to,float(i)/count)
		var k := floori(t)
		var q := avenue.lane(k,-2).lerp(avenue.lane(k+1,-2),t-k)
		var y: float = height.call(Vector2(q.x,q.z))
		var p := Vector3(q.x,y if is_finite(y) else q.y,q.z)
		if i>0:
			var steps := ceili(prev.distance_to(p)/.4)
			for s in steps+1:
				feet.append(prev.lerp(p,float(s)/steps))
		prev = p
