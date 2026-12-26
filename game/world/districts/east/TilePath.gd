extends "res://world/districts/east/AlleyRow.gd"
## 고정한 길이다. 길의 폭·방향·높이는 docs/world/lane_lock.md 를 보고, 사용자 허락 없이 바꾸지 않는다.
## 큰 계단 앞에서 체육관 밑으로 올라가는 타일 길. N160·N154·N136 사진에서 읽었다.
## 서쪽은 높은 석축, 동쪽은 돌 기단 위의 갈색 널벽 집이고 집과 석축 사이에 골판 지붕을 걸쳤다.
## x는 집의 북쪽 모서리에서 남쪽으로, z는 길 쪽으로 잰다. 집 몸체와 지붕은 기존 B2482를 쓴다. 치수는 사진 비례로 추정했다.
const HOUSE_NW := Vector3(243.2,0,-150.4)
const HOUSE_S := Vector3(.1577,0,.9875)
const DEEP_BROWN := "4#432e27"
const PALE_SLAT := "4#86704f"
# 길 가운데 선(동, 북)
const ROUTE := [Vector2(240.4,131.6),Vector2(241.4,134.4),Vector2(242.35,137.0),Vector2(243.1,139.6),Vector2(243.15,142.0),Vector2(242.85,144.2),Vector2(242.5,146.2),Vector2(242.25,148.1),Vector2(242.1,150.0),Vector2(241.75,152.4),Vector2(241.34,155.3)]
# 석축 앞면의 발치와 길 동쪽 끝. 사진(N160·N154·N136)의 타일 줄눈을 한 장씩 따라가며 쟀다. 길 폭은 타일 수(갈색 집 앞 19장, 2.1m)에 맞추고, 집 자리는 그대로 두어 북 140~149의 석축은 사진보다 0.6~0.9m 서쪽에 섰다.
const WEST_FOOT := [Vector2(239.6,135.3),Vector2(240.9,136.1),Vector2(241.65,137.6),Vector2(242.05,139.6),Vector2(242.1,142.),Vector2(241.82,144.),Vector2(241.52,146.),Vector2(241.34,148.),Vector2(241.28,149.5),Vector2(241.19,151.),Vector2(240.92,152.6),Vector2(240.55,154.2),Vector2(240.43,155.4)]
const EAST_FOOT := [Vector2(242.2,131.),Vector2(242.45,134.),Vector2(242.85,136.),Vector2(243.1,137.),Vector2(243.6,138.2),Vector2(244.85,138.6),Vector2(242.95,150.4),Vector2(243.75,150.7),Vector2(243.75,153.3),Vector2(243.1,153.7),Vector2(242.45,154.5),Vector2(242.2,155.5)]
# 이 길의 타일은 줄눈까지 한 장에 11cm다. 줄눈 좌표에 곱한다.
const TILE_FIT := HareLaneTiles.TILE/.11
const MORTAR_WALL := "2#a3957c"
const BALCONY_RED := "7a3f2e"
const Stones := preload("res://world/districts/east/StoneFace.gd")
# 그늘진 갈색과 잿빛이 섞인 돌(N160·N154)
const DUSK := ["7d756b","6f6a64","837a6d","6b6862","76695c","8a8175","625f5a","746c62"]
var rubble: Material
var level_of: Callable
var surface_from: Node3D

func part_material(tint: String) -> Material:
	if tint=="rubble" and rubble:
		return rubble
	return super.part_material("8a8172" if tint=="rubble" else tint)

func build_path(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	surface_from = village
	gear = HareStreetProps.new()
	gear.name = "TileGear"
	add_child(gear)
	paving_strip()
	west_wall(village)
	close("TileWall_")
	frame(HOUSE_NW,HOUSE_S)
	brown_front()
	var front := preload("res://world/districts/east/LaneHouse.gd").new()
	front.name = "LaneHouse"
	add_child(front)
	front.build_house(village,wall)
	close("TileHouse_")
	wall = Transform3D.IDENTITY
	finish_tubes(tubes,12)
	gear.finish()

func floor_y(p: Vector2,fallback: float) -> float:
	var y: float = level_of.call(Vector2(p.x,-p.y))
	return y if is_finite(y) else fallback

func route_at(t: float) -> Vector2:
	var i := clampi(int(t),0,ROUTE.size()-2)
	return (ROUTE[i] as Vector2).lerp(ROUTE[i+1],t-i)

# p에서 way 쪽으로 가다 line을 만나는 거리. 안 만나거나 far보다 멀면 far다.
func reach(p: Vector2,way: Vector2,line: Array,far: float) -> float:
	var best := far
	for i in line.size()-1:
		var hit: Variant = Geometry2D.segment_intersects_segment(p,p+way*far,line[i],line[i+1])
		if hit!=null:
			best = minf(best,p.distance_to(hit))
	return best

func route_side(t: float) -> Vector2:
	var a := route_at(maxf(0.,t-.3))
	var c := route_at(minf(ROUTE.size()-1.,t+.3))
	var u := (c-a).normalized()
	return Vector2(-u.y,u.x)

# 네모 타일을 한 장씩 놓는다. 줄눈은 길 방향을 따르고 학교 밑 통로(SchoolPass.gd)까지 이어진다.
func paving_strip() -> void:
	var rows := []
	var run := 0.
	var steps := 60
	var last := route_at(0.)
	for i in steps+1:
		var t := float(i)/steps*(ROUTE.size()-1)
		var p := route_at(t)
		# 끝에서는 통로 타일(SchoolPass.gd)과 같은 동서 방향으로 줄을 돌려 이음이 꺾여 보이지 않게 한다.
		var n := route_side(t).lerp(Vector2.LEFT,smoothstep(ROUTE.size()-2.4,ROUTE.size()-1.,t)).normalized()
		run += p.distance_to(last)
		last = p
		var middle := floor_y(p,14.)
		var row := []
		var west := reach(p,n,WEST_FOOT,1.8)
		var east := reach(p,-n,EAST_FOOT,1.75)
		for d: float in [west+.12,west-.12,west*.45,0.,-east*.45,-east+.12,-east]:
			var q := p+n*d
			# 앞마당 쪽은 난간 밑의 턱을 넘어 풀밭 위에 뜨지 않게 당긴다.
			while p.y<137.6 and d<-.8 and absf(floor_y(q,-9.)-middle)>.16:
				d += .06
				q = p+n*d
			var y := floor_y(q,middle) if absf(d)<1.4 else middle
			if absf(y-middle)>.16:
				y = middle
			row.append([Vector3(q.x,y+.036,-q.y),Vector2(run,d)*TILE_FIT])
		rows.append(row)
	var cells := []
	for i in steps:
		for j in 6:
			cells.append([rows[i][j],rows[i+1][j],rows[i+1][j+1],rows[i][j+1]])
	HareLaneTiles.lay(self,cells,grain,"TilePaving",HareLaneTiles.COARSE,24,6)
	# 광장 네모돌과 만나는 자리의 화강암 띠, 울타리 첫 기둥 밑의 갓돌
	var band := SurfaceTool.new()
	band.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 131
	for item: Array in [[Vector2(239.32,131.86),Vector2(242.28,131.04),5,.20,.0],[Vector2(242.34,131.02),Vector2(242.40,132.05),2,.20,.05]]:
		for k in item[2]:
			var a: Vector2 = (item[0] as Vector2).lerp(item[1],(k+.01)/item[2])
			var c: Vector2 = (item[0] as Vector2).lerp(item[1],(k+.99)/item[2])
			var from := Vector3(a.x,floor_y(a+Vector2(-.3,0) if a.x>242. else a,11.4)-.045+item[4],-a.y)
			var to := Vector3(c.x,floor_y(c+Vector2(-.3,0) if c.x>242. else c,11.4)-.045+item[4],-c.y)
			Stones.block(band,Transform3D(Basis.looking_at(to-from),(from+to)*.5),Vector3(item[3],.20,from.distance_to(to)),Color(["8d8f90","97999a","838688"][rng.randi()%3]),rng,.012)
	Stones.blocks_done(band,self,surface_from,"TileBand",true)

# 길 서쪽의 높은 석축. 큰 계단 쪽으로 꺾인다.
func west_wall(village: Node3D) -> void:
	var line := []
	var bases := []
	var tops := []
	var crest := []
	var inward := []
	var norths := []
	var caps := SurfaceTool.new()
	caps.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1790
	for corner: Vector2 in [Vector2(231.9,135.75),Vector2(234.0,135.3),Vector2(236.4,135.0),Vector2(238.6,134.95)]:
		line.append(corner)
	# 돌면이 WEST_FOOT에 오도록 돌 두께와 기울기만큼 뒤로 물린 줄
	var face := PackedVector2Array(HareTileSteps.offset_line(WEST_FOOT,-.30))
	for i in face.size()-2:
		var n := maxi(1,roundi(face[i].distance_to(face[i+1])/.9))
		for k in n:
			line.append(face[i].lerp(face[i+1],float(k)/n))
	# 학교 옆 석축(SchoolPass.gd)의 첫 점까지 잇는다.
	line.append(face[-2])
	line.append(Vector2(240.27,155.15))
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var mid := (a+c)*.5
		var u := (c-a).normalized()
		var axis := Vector3(u.x,0,-u.y)
		var turn := Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
		var top := lerpf(16.7,18.6,clampf((mid.y-135.)/20.,0.,1.))
		var low := floor_y(mid-Vector2(-u.y,u.x)*.8,12.) if i>3 else 11.4+(238.7-mid.x)*.42
		# 아래로 갈수록 조금 나온다.
		var lean := turn*Basis(Vector3.RIGHT,-.07)
		# 길이 좁아지며 비운 옛 길 자리를 벽 높이까지 흙으로 채운다.
		if i>3:
			var back := Vector2(-u.y,u.x)
			prism([a+back*.10,c+back*.10,c+back*2.2,a+back*2.2],10.5,top-.03,"s#6f6a5c")
		# 마지막 칸은 SchoolPass.gd의 돌면이 앞을 지나므로 갓돌만 얹는다.
		if i<line.size()-2:
			piece(Vector3(mid.x,(low-.4+top)*.5,-mid.y),Vector3(a.distance_to(c)+.10,top-low+.4,.24),"rubble",lean)
		var count := maxi(1,roundi(a.distance_to(c)/.62))
		for k in count:
			var p := a.lerp(c,(k+.5)/count)
			# 모퉁이 둘레는 네모 돌을 세 줄 얹고(N179), 안쪽은 한 줄이다.
			for row in (3 if i<11 else 1):
				var shift := (.5 if row%2 else 0.)*a.distance_to(c)/count*(.6 if k<count-1 else .3)
				var long := a.distance_to(c)/count
				Stones.block(caps,Transform3D(turn*Basis(Vector3.UP,rng.randf_range(-.05,.05))*Basis(Vector3.RIGHT,rng.randf_range(-.03,.03)),Vector3(p.x,top+.12+row*.25,-p.y)-turn.z*(.02+.03*row+rng.randf_range(-.02,.02))+turn.x*shift),
					Vector3(long-rng.randf_range(.008,.03),.245+rng.randf_range(-.012,.012),.36),Color(["7c7268","6f675d","847a6e","8a8176","736e69"][rng.randi()%5]),rng)
		# 앞면은 돌을 하나씩 쌓는다. 꺾인 자리는 두 칸의 방향을 섞는다.
		for end: Array in ([[a,line[i-1] if i>0 else a,c]] if i<line.size()-2 else [[a,line[i-1],c],[c,a,c]]):
			var p: Vector2 = end[0]
			var way := ((end[2] as Vector2)-(end[1] as Vector2)).normalized()
			var out := Vector3(way.y,0,way.x)
			bases.append(Vector3(p.x,low-.1,-p.y)+out*(.20+.035*(top-low)))
			tops.append(Vector3(p.x,top,-p.y)+out*(.20-.035*(top-low)))
			crest.append(Vector3(p.x,top+(.745 if i<10 else .245),-p.y)+out*.16)
			inward.append(-out)
			norths.append(p.y)
		var points := ceili(a.distance_to(c)/.35)
		if i>3:
			for j in points:
				var q := a.lerp(c,float(j)/points)
				feet.append(Vector3(q.x,low,-q.y))
	# N160·N154. 갈색으로 묵은 둥근 막돌이고 밝은 화강암은 섞이지 않는다.
	# 여기서 북쪽 끝까지는 SchoolPass.gd가 통로와 한 벽으로 쌓는다(N136).
	var turn_at := norths.find_custom(func(n: float) -> bool: return n>149.4)
	Stones.wall(self,village,bases.slice(0,turn_at+1),tops.slice(0,turn_at+1),1.,.36,["665a4f","5c5148","70635a","574e47","6b5d50","62574e","4f4842","756a5f"],"TileStoneWest",160,1.,1.,{"plain":true})
	Stones.blocks_done(caps,self,village,"TileCrest")
	# 갓돌 틈의 풀과 벽 위의 나무
	Stones.weeds(self,crest,crest,1.,46,1791)
	var top_green := preload("res://world/districts/east/WallTop.gd").new()
	top_green.name = "WallTop"
	add_child(top_green)
	top_green.grow(crest,inward)

# 집의 길 쪽. 북쪽부터 노란 커튼의 유리문, 흰 커튼의 큰 창, 널벽, 빛바랜 판벽 순서다.
func brown_front() -> void:
	const LONG := 12.05
	var base := func(x: float) -> float: return lerpf(14.42,12.7,clampf((x-1.)/11.,0.,1.))
	# 돌 기단
	for i in 12:
		var x := (i+.5)*LONG/12.
		var y: float = base.call(x)
		if 14.42-y>.12:
			b(x,(y-.4+14.42)*.5,.16,LONG/12.+.01,14.82-y,.34,"rubble")
	b(LONG*.5+1.9,14.44,.18,LONG-3.8,.07,.36,"s#4a463e")
	b(LONG*.5,15.95,.04,LONG+.1,3.05,.12,DEEP_BROWN)
	# 남쪽 끝 한 칸은 볕에 바랜 세로 널벽이다(N160 h090).
	planks(10.16,12.07,14.44,17.40,.13)
	# 위층은 앞으로 나온다.
	b(6.6,18.45,.36,11.0,1.95,.80,"2#9a8a6c")
	b(6.6,17.44,.40,11.0,.10,.92,"33281f")
	for i in 37:
		b(1.2+i*.3,17.37,.40,.10,.05,.90,"3f3026")
	b(6.6,19.42,.40,11.1,.12,.95,"4a3b30")
	for x: float in [2.6,6.6]:
		pane(x-1.2,x+1.2,17.95,19.05,.77,3,"6b5a49")
	planks(9.40,12.10,17.50,19.38,.775)
	bar(Vector3(1.05,19.38,.88),Vector3(LONG+.1,19.38,.88),.10,"4a3c34")
	b(2.15,14.30,.24,4.2,.08,.34,"s#9a978d")
	# 석축 쪽으로 튀어나와 길을 좁히는 콘크리트 턱(N160·N154)
	b(5.25,14.12,.46,1.90,.80,.50,"s#74777a")
	# 판벽 모서리와 처마를 받치는 빗대, 홈통
	b(10.10,15.9,.15,.10,3.0,.14,"5a4030")
	pipe_at([Vector3(12.0,19.2,.86),Vector3(12.05,17.2,.62),Vector3(12.05,16.6,.24),Vector3(12.05,12.75,.24)],.05,"8d979f")
	bar(Vector3(11.9,16.4,.15),Vector3(11.9,17.4,.80),.11,"6b4c2f")
	# 모서리 기둥 밑으로 튀어나온 주춧돌
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 160
	Stones.block(st,wall*Transform3D(Basis(Vector3.UP,.10),Vector3(10.22,14.24,.46)),Vector3(.56,.30,.44),Color("7f6d55"),rng,.055)
	Stones.blocks_done(st,self,surface_from,"HouseCornerStone")
	south_end()
	frame(HOUSE_NW,HOUSE_S)

# 낡은 세로 널벽. 널마다 빛깔과 두께, 밑단이 조금씩 다르다.
func planks(x0: float,x1: float,low: float,high: float,z: float) -> void:
	const FADED := ["75634a","6b5a42","7e6a4d","65553f","716047"]
	var n := roundi((x1-x0)/.155)
	var wide := (x1-x0)/n
	b((x0+x1)*.5,(low+high)*.5,z-.03,x1-x0,high-low,.05,"2f2519")
	for i in n:
		var drop := .012*((i*5)%3)
		b(x0+(i+.5)*wide,(low+high-drop)*.5,z+.003*((i*7)%4),wide-.007,high-low+drop,.03,FADED[(i*3+i/4)%5])

# 나무 틀에 갈대발을 내린 창. 발은 가운데가 조금 처지고 밑단이 창턱 위에 뜬다.
func blind(x: float,y: float,z: float,wide: float,high: float) -> void:
	b(x,y,z-.02,wide,high,.02,"2b2620")
	for side: float in [-1.,1.]:
		b(x+side*(wide*.5+.03),y,z+.02,.07,high+.14,.09,"54402f")
	b(x,y+high*.5+.035,z+.02,wide+.13,.07,.09,"54402f")
	b(x,y-high*.5-.045,z+.05,wide+.22,.07,.16,"5e4a37")
	var n := int(high*.93/.030)
	for i in n:
		var t := (i+.5)/n
		b(x,y+high*.5-t*high*.93,z+.045+.012*sin(PI*t)+.002*sin(i*2.7),wide-.04,.019,.012,["a87f49","98713f","b48b55","8c6737"][(i*7+i/5)%4])
	b(x,y+high*.5-high*.94,z+.05,wide-.02,.04,.022,"6f5030")
	for side: float in [-.32,.32]:
		b(x+side*wide,y+high*.03,z+.064,.012,high*.94,.004,"d0c3a2")

# 광장을 보는 남쪽 끝(N179 h045). 회반죽 이층, 붉은 밑판의 철 발코니와 골판 차양, 돌 기단 위의 블록 담이다.
# 발코니의 깊이와 차양 기울기, 창 안쪽은 추정이다.
func south_end() -> void:
	const WIDE := 6.745
	frame(Vector3(245.1,0,-138.5),Vector3(6.5,0,-1.8)/WIDE)
	b(3.4,15.95,.05,6.8,3.05,.12,MORTAR_WALL)
	b(3.4,18.45,.20,6.9,1.95,.5,MORTAR_WALL)
	b(3.4,13.0,.10,6.9,2.9,.32,"rubble")
	# 층 사이 띠와 모서리 물막이
	b(3.4,17.46,.30,6.95,.10,.36,"5a4636")
	b(-.02,16.9,.40,.10,4.9,.10,"7c705c")
	blind(1.75,16.0,.13,1.75,1.45)
	pane(4.0,5.6,15.35,16.75,.13,2,"54402f")
	b(4.8,15.28,.18,1.8,.07,.18,"5e4a37")
	# 이층 문 두 짝과 발코니
	pane(2.7,5.9,17.62,19.12,.47,4,"6b5a49")
	const X0 := 1.7
	const X1 := 6.55
	const DEEP := 1.45
	const DECK := 17.42
	b((X0+X1)*.5,DECK,DEEP*.5+.22,X1-X0,.05,DEEP-.45,"8d8a80")
	b((X0+X1)*.5,DECK-.05,DEEP,X1-X0+.06,.20,.05,BALCONY_RED)
	for x: float in [X0,X1]:
		b(x,DECK-.05,DEEP*.5+.22,.05,.20,DEEP-.45,BALCONY_RED)
	for i in 6:
		var x := lerpf(X0+.1,X1-.1,i/5.)
		b(x,DECK-.10,DEEP*.5+.22,.06,.09,DEEP-.48,BALCONY_RED)
	for x: float in [X0+.15,(X0+X1)*.5,X1-.15]:
		bar(Vector3(x,DECK-.95,.14),Vector3(x,DECK-.14,DEEP-.10),.055,"6b3a2c")
	const STEEL := "a9b0b3"
	for y: float in [DECK+.12,DECK+.92]:
		bar(Vector3(X0,y,DEEP),Vector3(X1,y,DEEP),.045,STEEL)
		for x: float in [X0,X1]:
			bar(Vector3(x,y,.45),Vector3(x,y,DEEP),.045,STEEL)
	for i in 41:
		b(lerpf(X0,X1,i/40.),DECK+.52,DEEP,.020,.80,.020,STEEL)
	for x: float in [X0,X1]:
		for i in 8:
			b(x,DECK+.52,.55+i*.12,.020,.80,.020,STEEL)
	# 차양 기둥과 서까래, 골판
	for x: float in [X0,(X0+X1)*.5,X1]:
		bar(Vector3(x,DECK,DEEP),Vector3(x,DECK+1.86,DEEP),.05,STEEL)
	for i in 8:
		var x := lerpf(X0-.05,X1+.05,i/7.)
		bar(Vector3(x,DECK+2.16,.42),Vector3(x,DECK+1.80,DEEP+.28),.045,"7a4b3a")
	for k in 4:
		var t := (k+.3)/3.6
		bar(Vector3(X0-.12,lerpf(DECK+2.19,DECK+1.84,t),lerpf(.42,DEEP+.28,t)),Vector3(X1+.12,lerpf(DECK+2.19,DECK+1.84,t),lerpf(.42,DEEP+.28,t)),.035,"7a4b3a")
	wavy(X0-.15,X1+.15,DECK+2.24,.40,DECK+1.86,DEEP+.36)
	# 빨래 막대와 널어 둔 수건 두 장
	bar(Vector3(X0+.1,DECK+1.50,DEEP-.22),Vector3(X1-.1,DECK+1.50,DEEP-.22),.028,"b8bec0")
	for item: Array in [[4.9,.42,"c9c3b4"],[5.5,.38,"8fa3ad"]]:
		b(item[0],DECK+1.18,DEEP-.22,item[1],.66,.018,item[2])
	# 접시 안테나. 상표는 없다.
	var dish := CylinderMesh.new()
	dish.top_radius = .23
	dish.bottom_radius = .13
	dish.height = .07
	dish.radial_segments = 28
	var plate := StandardMaterial3D.new()
	plate.albedo_color = Color("cfcfca")
	plate.roughness = .5
	var bowl := MeshInstance3D.new()
	bowl.name = "BalconyDish"
	bowl.mesh = dish
	bowl.material_override = plate
	bowl.transform = wall*Transform3D(Basis(Vector3.UP,-.5)*Basis(Vector3.RIGHT,1.05),Vector3(X0-.10,DECK+1.30,DEEP+.22))
	bowl.visibility_range_end = 80.
	add_child(bowl)
	bar(Vector3(X0,DECK+1.12,DEEP),Vector3(X0-.10,DECK+1.27,DEEP+.18),.03,"8b8f90")
	bar(Vector3(X0-.10,DECK+1.10,DEEP+.22),Vector3(X0-.17,DECK+1.36,DEEP+.52),.016,"8b8f90")
	b(X0-.17,DECK+1.37,DEEP+.53,.05,.05,.08,"d8d8d2")
	# 홈통
	pipe_at([Vector3(X0-.35,19.3,.50),Vector3(X0-.35,17.5,.50),Vector3(X0-.35,17.2,.20),Vector3(X0-.35,14.5,.20)],.045,"b9bcbc")
	hang("ac_slat",6.15,15.0,.62)
	base_stones()
	frame(Vector3(245.1,0,-138.5),Vector3(6.5,0,-1.8)/WIDE)
	# 기단 위의 블록 담 네 줄. 앞면과 길 쪽으로 꺾인다.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2482
	for row in 4:
		var x := -.12-(.2 if row%2 else 0.)
		while x<WIDE:
			var end := minf(x+.40,WIDE)
			var from := maxf(x,-.12)
			if end-from>.05:
				var at := wall*Vector3((from+end)*.5,14.52+row*.195,.36+rng.randf_range(-.006,.006))
				Stones.block(st,Transform3D(wall.basis,at),Vector3(end-from-.012,.183,.13),Color(["96928a","8a877f","a19c92","7f7c76"][rng.randi()%4]),rng,.012)
			x += .40
	for i in 18:
		var from := -.14+i*.385
		Stones.block(st,Transform3D(wall.basis,wall*Vector3(from+.19,15.27,.36)),Vector3(.375,.06,.19),Color("8f8b83"),rng,.012)
	Stones.blocks_done(st,self,surface_from,"HouseBlocks")
	# 담 뒤에서 넘어온 단풍나무 가지
	maple()

# 납작한 막돌을 하나씩 놓고 틈을 시멘트로 넓게 메운 면
func flat_stones(low: Array,high: Array,size: float,title: String,seed_index: int) -> void:
	var line := low.map(func(p: Vector3) -> Vector2: return Vector2(p.x,-p.z))
	var face: RefCounted = preload("res://world/districts/east/CarvedWall.gd").new(line,low.map(func(p: Vector3) -> float: return p.y),high.map(func(p: Vector3) -> float: return p.y),-1.,.03,seed_index,.18)
	# 갈색과 풀빛 도는 잿빛 돌이 섞이고, 돌과 같은 높이로 메운 넓은 시멘트가 밝다(N160).
	face.tones = ["6d6151","5f6157","7a6b58","555a52","82786a","665a4c","6f7064","594f45"]
	face.mud = Color(.47,.475,.435)
	face.mortar = 1.
	face.roundness = .40
	face.ragged = .010
	face.drip = .30
	face.fill(size,[],.017,.012)
	face.backing()
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = face.mesh()
	var scanned := HareScans.ready(["step_granite"])
	var skin := HareScans.skin("step_granite",1.3) if scanned else StandardMaterial3D.new()
	if scanned:
		skin.albedo_color = Color(1./.214,1./.187,1./.159).linear_to_srgb()
	else:
		skin.albedo_texture = HarePictures.gen("p_stone_grain","Color")
		skin.normal_enabled = true
		skin.normal_texture = HarePictures.gen("p_stone_grain","NormalGL")
		skin.roughness = .9
		skin.uv1_scale = Vector3(1./1.6,1./1.6,1.)
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	node.material_override = skin
	add_child(node)

# 집 기단과 그 아래 옛 옹벽의 앞면을 돌 하나하나로 덮는다. 막는 선은 그대로다.
func base_stones() -> void:
	var house := Transform3D(Basis(HOUSE_S,Vector3.UP,HOUSE_S.cross(Vector3.UP)),HOUSE_NW)
	var low := []
	var high := []
	for x: float in [4.4,6.4,8.4,10.2,11.98]:
		var p := house*Vector3(x,0,.345)
		low.append(Vector3(p.x,lerpf(14.42,12.7,clampf((x-1.)/11.,0.,1.))-.12,p.z))
		high.append(Vector3(p.x,14.40,p.z))
	for x: float in [.02,2.2,4.4,6.72]:
		var p := wall*Vector3(x,0,.27)
		low.append(Vector3(p.x,12.95,p.z))
		high.append(Vector3(p.x,14.40,p.z))
	flat_stones(low,high,.40,"HouseBaseStone",2483)
	Stones.weeds(self,low,high,1.,14,2484)
	low.clear()
	high.clear()
	for p: Vector2 in [Vector2(243.35,-136.94),Vector2(244.85,-137.36),Vector2(246.6,-137.84),Vector2(249.45,-138.62),Vector2(251.5,-138.77)]:
		low.append(Vector3(p.x,11.35,p.y))
		high.append(Vector3(p.x,13.08,p.y))
	flat_stones(low,high,.44,"HouseTerraceStone",2485)
	Stones.weeds(self,low,high,1.,16,2486)

# 물결 골판 차양 한 장. 두 끝의 높이와 앞뒤 자리를 받는다.
func wavy(x0: float,x1: float,y0: float,z0: float,y1: float,z1: float) -> void:
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int((x1-x0)/.018)
	for i in n:
		var q := []
		var slope := []
		for k in 2:
			var x := lerpf(x0,x1,float(i+k)/n)
			var up := .014*sin(x*TAU/.076)
			q.append([Vector3(x,y0+up,z0),Vector3(x,y1+up,z1)])
			slope.append(Vector3(-.014*TAU/.076*cos(x*TAU/.076),1,.25).normalized())
		for v: Array in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
			sheet.set_normal(slope[v[0]])
			sheet.add_vertex(q[v[0]][v[1]])
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(.70,.62,.50,.72)
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.roughness = .45
	var node := MeshInstance3D.new()
	node.name = "BalconyAwning"
	node.mesh = sheet.commit()
	node.material_override = skin
	node.transform = wall
	add_child(node)

func maple() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 45
	var root := Vector3(.75,15.0,.12)
	var tips := []
	for i in 7:
		var a := lerpf(-1.1,1.0,i/6.)
		var mid := root+Vector3(sin(a)*.5,.75+.1*cos(i*2.),.15)
		var tip := root+Vector3(sin(a)*1.15,1.0+.75*cos(a)+.12*sin(i*3.),.42+.12*sin(i*1.7))
		bar(root,mid,.030,"5b4a3c")
		bar(mid,tip,.017,"5b4a3c")
		tips.append(tip)
		tips.append(mid.lerp(tip,.55))
	# 다섯 갈래 잎 한 장
	var leaf := SurfaceTool.new()
	leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaf.set_normal(Vector3(0,.8,.6))
	for i in 5:
		var turn := Basis(Vector3.BACK,(i-2)*.62)
		for p: Vector3 in [Vector3(-.10,.25,0),Vector3(.10,.25,0),Vector3(0,.95-.13*absf(i-2),.10)]:
			leaf.add_vertex(turn*p)
		for p: Vector3 in [Vector3(-.10,.25,0),Vector3(0,0,0),Vector3(.10,.25,0)]:
			leaf.add_vertex(turn*p)
	var mesh := leaf.commit()
	for k in 4:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = 260
		for i in many.instance_count:
			var at: Vector3 = tips[rng.randi()%tips.size()]+Vector3(rng.randfn()*.20,rng.randfn()*.09,rng.randfn()*.15)
			many.set_instance_transform(i,wall*Transform3D(Basis(Vector3.UP,rng.randf_range(-1.2,1.2))*Basis(Vector3.RIGHT,rng.randf_range(.5,2.2))*Basis.from_scale(Vector3.ONE*rng.randf_range(.055,.085)),at))
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(["7d8a3c","9a7f35","5f7431","a9602f"][k])
		mat.roughness = .9
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var node := MultiMeshInstance3D.new()
		node.name = "MapleLeaves"
		node.multimesh = many
		node.material_override = mat
		node.visibility_range_end = 70.
		add_child(node)
