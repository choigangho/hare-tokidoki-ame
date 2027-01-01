extends RefCounted
# 한적한 자리의 발 디딜 높이와 막힘(Quiet.gd 가 부른다). 구운 자리표(village_walk.bin)는 옛 땅이라 새로 지은 데만 여기서 덮어쓴다.
# 바닥은 floor_() 가 식으로 주고, 막힘은 지어 놓은 물건의 세모에서 저절로 잰다. 물건을 옮기거나 더해도 따로 적을 것이 없다.
# 바닥이 새로 생기면 floor_() 에 한 줄을 더한다. 살피기: tools/pixel/quiet_walk.gd
const CELL := .125
const AREA := Rect2(-136.,-110.,155.,100.)
const LOW := .32       # 이보다 낮은 것은 넘어가고
const TALL := 1.30     # 이보다 높이 걸린 것(포렴, 빨래, 처마) 밑은 지나간다
const Bath := preload("res://pixel/QuietBath.gd")
const Tofu := preload("res://pixel/QuietTofu.gd")
const Clinic := preload("res://pixel/QuietClinic.gd")
const Koshi := preload("res://pixel/QuietKoshi.gd")
const Corner := preload("res://pixel/QuietCorner.gd")
const Vacant := preload("res://pixel/QuietVacant.gd")
const Boat := preload("res://pixel/QuietBoat.gd")
const Radio := preload("res://pixel/QuietRadio.gd")
const Print := preload("res://pixel/QuietPrint.gd")
const Dye := preload("res://pixel/QuietDye.gd")
const Plot := preload("res://pixel/QuietPlot.gd")
const School := preload("res://pixel/QuietPath.gd")
const Camphor := preload("res://pixel/QuietCamphor.gd")
const Bank := preload("res://pixel/QuietBank.gd")
const Seat := preload("res://pixel/QuietSeat.gd")
const Spring := preload("res://pixel/QuietSpring.gd")
const Under := preload("res://pixel/QuietUnder.gd")
const Cycle := preload("res://pixel/QuietCycle.gd")
const White := preload("res://pixel/QuietWhite.gd")
const HOUSE := Vector3(-91.03,0.,-74.25)
const SHOP := Vector3(-61.07,0.,-66.93)
var midway: GDScript = load("res://pixel/Midway1.gd")
var town: Control
var wide := roundi(AREA.size.x/CELL)
var tall := roundi(AREA.size.y/CELL)
var grid := PackedFloat32Array()      # NAN 이면 구운 자리표를 따른다
var home_in: Transform3D
var shop_in: Transform3D

func build(quiet: RefCounted) -> void:
	town = quiet.town
	home_in = Transform3D(Basis(Vector3.UP,.2),HOUSE).affine_inverse()
	shop_in = Transform3D(Basis(Vector3.UP,atan2(.2236,-.9747)),SHOP).affine_inverse()
	var base := PackedFloat32Array()      # 막힘을 잴 바닥. 구운 땅도 함께
	base.resize(wide*tall)
	grid.resize(wide*tall)
	for j in tall:
		for i in wide:
			var p := Vector3(AREA.position.x+(i+.5)*CELL,0.,AREA.position.y+(j+.5)*CELL)
			var y := floor_(p.x,p.z)
			grid[j*wide+i] = y
			base[j*wide+i] = town.village.height(p) if is_nan(y) else y
	var hit := PackedByteArray()
	hit.resize(wide*tall)
	for node: MeshInstance3D in quiet.life.node.find_children("*","MeshInstance3D",true,false): solid(node,base,hit)
	for node: MeshInstance3D in quiet.life.stay: disc(node.position,.16,base,hit)
	for k: Array in quiet.life.yard.bushes: disc(k[0],k[1]*.7,base,hit)
	for j in tall:      # 몸의 반너비만큼 물러선다
		for i in wide:
			if not hit[j*wide+i]: continue
			for b in range(maxi(j-1,0),mini(j+2,tall)):
				for a in range(maxi(i-1,0),mini(i+2,wide)): grid[b*wide+a] = -INF

# 자리표가 없는 데는 NAN
func height(p: Vector3) -> float:
	var i := floori((p.x-AREA.position.x)/CELL)
	var j := floori((p.z-AREA.position.y)/CELL)
	return grid[j*wide+i] if i>=0 and j>=0 and i<wide and j<tall and grid else NAN

# --- 바닥 -----------------------------------------------------------------
func floor_(x: float,z: float) -> float:
	if x>-56. and x<-47. and z>-33. and z<-27.:      # 전철 보는 자리
		var e := Seat.step_e(x,z)
		if not is_nan(e): return e
	if z>-20.3:      # 육교 밑의 보도
		return Under.step_u(x,z)
	if x>-66.5 and x<-63. and z>-34. and z<-31.7:      # 샘물 자리
		var g := Spring.step_sp(x,z)
		if not is_nan(g): return g
	if x>-29.5 and z>-38. and z<-22.:      # 철길 쪽 보도
		var n := Under.step_n(x,z)
		if not is_nan(n): return n
	if x>-43.5 and x<-34. and z>-50. and z<-40.:      # 자전거 맡기는 집
		var c := Cycle.step_y(x,z)
		if not is_nan(c): return c
	if z<-73.6 and x>-72.5:      # 학교 앞길: 구멍가게, 돌담 뒤의 비탈, 교문의 돌계단
		var s := School.step_g(x,z)
		if not is_nan(s): return s
	if x>-35.1:      # 텃밭 길 끝에서 큰길까지
		var b := Bank.step_g(x,z)      # 학교 밑 축대
		if not is_nan(b): return b
		var c := Camphor.step_g(x,z)
		if not is_nan(c): return c
		if Camphor.on_road(x,z): return Camphor.land(x,z)+.012 if is_finite(town.village.height(Vector3(x,0.,z))) else -INF      # 막힘은 구운 자리표를 따른다
		var w := White.step_g(x,z)
		if not is_nan(w): return w
	if z<-77. and x<-55. and x>-114.: return NAN
	if x>Plot.X0-1.8 and z<-68.8:      # 의원 동쪽의 텃밭과 앞길
		var y := Plot.step_g(x,z)
		if not is_nan(y): return y
	if z<-77. and x>-114.: return NAN
	var inn := clinic_(x,z)
	if not is_nan(inn): return inn
	if x<midway.W: return dye_(x,z)
	if z>-60.76: return koshi_(x,z)
	if x<-92.: return west_(x,z)
	if x>midway.E: return NAN
	var road: float = midway.road(x)
	var hill: float = midway.hill(x)
	var sea: float = midway.sea(x)
	if x>-60.9: return corner_(x,z,road,hill,sea)
	if z<hill+.30:
		var h := home_in*Vector3(x,0.,z)
		var d := -h.z      # 앞벽 안쪽이 양수
		if x>-91.4 and x<-90.1 and z>hill-.45: return lerpf(18.,road,clampf((z+76.6)/(hill+76.6),0.,1.))      # 도랑에 걸친 돌판으로 든다
		if x<-91.7 or x>-75.2 or z>hill-.40 or d>-.16 and h.x>-.2: return -INF
		return lerpf(18.,road,clampf((z+76.6)/(hill+76.6),0.,1.)) if x<-89.9 else 18.02
	if x>Bath.EAST:      # 두부 가게
		var s := shop_in*Vector3(x,0.,z)
		var u := s.x
		var d := -s.z
		var low: float = midway.road(SHOP.x-.9747*u-.2236*Tofu.EDGE)
		if d>Tofu.EDGE-.34 and d<=Tofu.EDGE and u>.35 and u<1.55: return midway.road(SHOP.x-.9747*.95-.2236*Tofu.EDGE)+.20      # 디딤돌
		if d>Tofu.EDGE:
			if u<.12 or d>(-.20 if u<Tofu.LONG+.2 else 3.1): return -INF
			return lerpf(minf(low,Tofu.FL-.03),Tofu.FL-.03,clampf((d-Tofu.EDGE)/.17,0.,1.)) if low>Tofu.FL-.12 else Tofu.FL-.03
		return road
	if x>-76.79:      # 목욕탕: 앞마당, 신 벗는 바닥, 마루
		var u := Bath.EAST-x
		var d := z+67.95
		if z<sea-.03: return road
		if d<-.18: return lerpf(road,Bath.COURT,clampf((z-sea+.03)/.39,0.,1.)) if u<8.8 else -INF
		if d<1.42: return Bath.DOMA if (u>2.7 and u<6.7 if d<.35 else u>.5 and u<8.9) else -INF
		return Bath.UP if d<4.75 and u>.5 and u<8.9 else -INF
	var top: float = midway.road(-87.)
	var z0: float = midway.sea(-87.)-.03
	var foot := z0+.22+17*.245
	if x>-87.38 and x<-86.60 and z>sea-.2 and z<foot: return lerpf(top,Bath.LOW,clampf((z-z0-.1)/(foot-z0-.1),0.,1.))      # 불 때는 마당으로 내려가는 계단
	if x>-Bath.WEST+.15 and x<-Bath.NEAR-.15 and z>=foot-.02 and z<-60.4: return Bath.LOW+maxf(0.,.205*floorf((z+61.7)/.24+1.))
	return road if z<sea-.17 else -INF

# 네거리: 학교로 오르는 계단, 길, 걸터앉을 돌이 있는 빈터, 아래로 내려가는 계단 골목
func corner_(x: float,z: float,road: float,hill: float,sea: float) -> float:
	if z<hill+.30:
		if x>midway.STAIR[0]+.08 and x<midway.STAIR[1]-.08 and z>-72.2: return maxf(Corner.climb(z),road if z>Corner.FOOT else 0.)
		return NAN if z<hill-.35 and (x>-58.9 or z<-72.2) else -INF
	if z>-60.75: return NAN
	if z<sea: return road
	if x>Corner.A+.1 and x<Corner.B-.06: return Corner.down(z)
	if x<Corner.A-.22 and z<Corner.BACK_-.2: return Corner.flat_y(x,z) if (shop_in*Vector3(x,0.,z)).x<-.1 else -INF
	return road if x>Corner.B and z<-66.0 else -INF

# 계단 골목의 윗부분과 격자문 집의 마당
func koshi_(x: float,z: float) -> float:
	if z>-33.2 or x>-45.: return NAN
	var lee := Koshi.lee_(z)
	if z>Koshi.TURN:
		var rim := Koshi.rim_(z)
		return NAN if x<lee-.2 or x>rim+.5 else Koshi.path_y(z) if x>lee and x<rim else -INF
	if x<lee: return NAN
	var q: Vector2 = Koshi.local(x,z)
	if x<Koshi.rim_(z)+.02: return Koshi.path_y(z)
	if q.x>Koshi.OPEN_.x and q.x<Koshi.OPEN_.y and q.y<.16: return lerpf(Koshi.path_y(z),Koshi.YARD_,clampf((q.y+.5)/.3,0.,1.))
	if q.x>.1 and q.x<Koshi.LOT-.14 and q.y>.15 and q.y<Koshi.BACK2-.05: return Koshi.YARD_
	return -INF

# 의원: 문 앞의 두 단, 신 벗는 바닥, 마루, 골목 쪽 살림집 앞의 터. 상관없는 자리는 NAN
func clinic_(x: float,z: float) -> float:
	var o: Vector3 = Vector3(x,0.,z)-Clinic.NZ
	var u := o.dot(Clinic.NR)
	var d := o.dot(Clinic.ND)
	if u<-5.6 or u>Clinic.WIDE_+2.2 or d<-.40 or d>7.: return NAN
	var cut := u-d-(Clinic.WIDE_-Clinic.CUT)      # 모퉁이의 문 바깥이 양수
	if d<0.: return 14.71 if u>5.56 and u<7.14 and d>-.36 else (NAN if d<-.12 else -INF)
	if u>=Clinic.WIDE_:
		if d<4.75 or d>6.9 or u>Clinic.WIDE_+2.16 or u<Clinic.WIDE_+.14: return NAN
		return Clinic.LOW_ if u<Clinic.WIDE_+1.45 else NAN if d>6.15 else Clinic.LOW_-(.17 if u<Clinic.WIDE_+1.82 else .37)
	if cut>.10: return Clinic.PORCH if u<Clinic.WIDE_-.12 else -INF
	var along_: float = (u-(Clinic.WIDE_-Clinic.CUT)+d)/sqrt(2.)      # 문을 따라 잰 자리
	if cut>-.30: return Clinic.DO if along_>Clinic.DOOR.position.x+.08 and along_<Clinic.DOOR.end.x-.08 else -INF
	if u<Clinic.PART+.08 or u>Clinic.WIDE_-.2 or d<.2 or d>Clinic.MID-.06: return -INF
	return Clinic.DO if cut>-Clinic.STEP_IN*sqrt(2.) else Clinic.FL

# --- 막힘 -----------------------------------------------------------------
func mark(p: Vector3,base: PackedFloat32Array,hit: PackedByteArray) -> void:
	var i := floori((p.x-AREA.position.x)/CELL)
	var j := floori((p.z-AREA.position.y)/CELL)
	if i<0 or j<0 or i>=wide or j>=tall: return
	var up := p.y-base[j*wide+i]
	if up>LOW and up<TALL: hit[j*wide+i] = 1

func disc(o: Vector3,r: float,base: PackedFloat32Array,hit: PackedByteArray) -> void:
	for a in range(-2,3):
		for b in range(-2,3):
			if Vector2(a,b).length()*CELL<=r+.01: mark(o+Vector3(a*CELL,.6,b*CELL),base,hit)

func solid(node: MeshInstance3D,base: PackedFloat32Array,hit: PackedByteArray) -> void:
	if not node.mesh or not node.is_visible_in_tree(): return
	var at := node.global_transform
	var box: AABB = at*node.get_aabb()
	if not AREA.intersects(Rect2(box.position.x,box.position.z,maxf(box.size.x,.01),maxf(box.size.z,.01))): return
	if node in town.boards:      # 나를 따라 도는 그림(화분, 우산): 밑동만 막는다
		if box.size.y>LOW: disc(at.origin,minf(box.size.x*.35,.2),base,hit)
		return
	for n in node.mesh.get_surface_count():
		var a := node.mesh.surface_get_arrays(n)
		var v: PackedVector3Array = at*(a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var index: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array()
		for i in range(0,index.size() if index else v.size(),3):
			var p := v[index[i]] if index else v[i]
			if p.x<AREA.position.x-3. or p.x>AREA.end.x+3. or p.z<AREA.position.y-3. or p.z>AREA.end.y: continue
			var q := v[index[i+1]] if index else v[i+1]
			var r := v[index[i+2]] if index else v[i+2]
			var long := maxf(p.distance_to(q),maxf(p.distance_to(r),q.distance_to(r)))
			var k := clampi(ceili(long/.11),1,120)
			for b in k+1:
				for c in k+1-b: mark(p+(q-p)*(float(b)/k)+(r-p)*(float(c)/k),base,hit)

# 가정집 서쪽: 빈집의 마당, 두 집 사이의 돌계단, 배 목수의 일터
func west_(x: float,z: float) -> float:
	if z>midway.sea(x)-.60: return shore_(x,z)
	if z>midway.hill(x)+.26: return NAN
	var v := Vacant.local(x,z)
	if v.x>.0 and v.x<8.4 and v.y>-1.4 and v.y<7.: return Vacant.land_(v.x,v.y)
	if x>-102.12 and x<-100.62: return Boat.climb(z) if x>-102.02 and x<-100.72 and z>-77.6 else -INF if z>-77.8 and not (z<-74.36 and z>-75.4 and x<-101.9) else Boat.YARD-.06 if z>-77.8 else NAN
	var b := Boat.local(x,z)
	if b.x>-.2 and b.x<10.1 and b.y>-.5 and b.y<9.: return Boat.deck_(b.x,b.y)
	return NAN

# 길 아래 바다 쪽: 라디오집의 널 마루, 판화 작업실의 문과 계단과 안
func shore_(x: float,z: float) -> float:
	var p := Print.local(x,z)
	if p.x>-.4 and p.x<9.2 and p.y>-1.7 and p.y<5.: return edge_(Print.walk_y(p.x,p.y,x),x,z)
	var r := Radio.local(x,z)
	if r.x>-.4 and r.x<14.2 and r.y>-1.7 and r.y<4.8: return edge_(Radio.walk_y(r.x,r.y,x),x,z)
	return NAN
func edge_(y: float,x: float,z: float) -> float: return y if y>-1000. or z>midway.sea(x)-.10 else NAN      # 난간이 있는 데는 구운 자리표대로

# 서쪽 끝 염색집의 마당과 작업장. 꺾인 길은 구운 자리표를 그대로 쓴다
func dye_(x: float,z: float) -> float:
	var p := Dye.in_(x,z)
	if p.x>-.3 and p.x<8.2 and p.y>-6.9 and p.y<6.6:
		var y := Dye.walk_y(p.x,p.y,x)
		if y>-1000.: return y
	return NAN
