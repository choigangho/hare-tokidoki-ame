extends "res://world/districts/west/ShadeFoot.gd"
## 비탈길 위 끝(N237). 돌계단 양옆의 석축, 구멍 난 블록 난간, 녹슨 전봇대, 함석 울타리와 칡덤불, 담 위의 크림색 집이다.
## 찍은 자리는 동 28.7, 북 100.0이고 게임 방위는 사진 방위에 52를 더한 값이다. 걷는 바닥은 upper_bend.py와 port_road.py가 그대로 굽는다.
## 옛 3층집(B2259)은 tools/world/shade_fork.py가 걷는다. 집의 동쪽과 북쪽, 담 뒤 마당은 사진에 보이지 않아 추정이다.
const DECK := 32.55
const LOT_TOP := 33.0
const PIER_TOP := 31.05
const STACK_TOP := 32.1
const WARM_STONE := ["b3a795","a4998a","c0b4a0","978c7b","aa8f70","b8ab96"]
const BLOCK_GREY := "s#8d897f"
const LEDGE := "s#9a9384"
const RED_PIPE := "6e4034"
const TILE_CREAM := "s#cbb68d"
## 오른쪽 큰 석축의 윗선. 계단 위쪽에서 내려와 모퉁이를 돌고 동쪽 길을 따라간다. [동, 북, 밑, 위, 밑이 앞으로 나온 길이]
const BIG_WALL := [[35.18,108.89,32.60,33.05,0.06],[35.25,107.54,31.80,33.00,0.28],[34.90,106.37,31.40,32.75,0.33],[34.45,105.44,31.00,32.55,0.39],[33.40,103.43,30.20,32.55,0.64],[32.48,101.45,29.10,32.55,0.69],[31.96,100.49,28.20,32.55,0.74],[31.90,100.22,28.20,32.55,0.74],[31.91,100.00,28.20,32.55,0.74],[31.94,99.79,28.20,32.55,0.74],[32.02,99.58,28.20,32.55,0.74],[32.13,99.40,28.20,32.55,0.74],[32.25,99.25,28.20,32.55,0.74],[33.40,98.36,28.70,32.55,0.78],[34.98,97.51,29.00,32.55,0.86],[36.87,96.81,29.20,32.55,0.95],[38.66,96.16,29.30,32.70,0.62],[41.00,95.62,29.30,32.80,0.12]]
## 모퉁이부터 그 석축의 밑선. Hill.gd가 걷는 이를 여기서 막는다.
const FOOT := [[31.25,100.71,28.55],[31.18,100.37,28.55],[31.16,100.02,28.55],[31.20,99.68,28.55],[31.31,99.35,28.55],[31.47,99.04,28.55],[31.68,98.76,28.55],[32.95,97.72,29.05],[34.60,96.74,29.35],[36.60,95.90,29.55],[38.60,95.55,29.65],[41.00,95.50,29.65]]
const FENCE_TURN := Vector2(29.5,98.75)
var crest := []

func raise_homes() -> void:
	vines = Kudzu.new(23701)
	big_wall()
	pierced_parapet()
	pier()
	granite_steps()
	power_pole()
	tin_corner()
	thicket()
	cream_house()
	yard_green()
	vines.finish(self,"ShadeTopKudzu")

# --- 석축 ----------------------------------------------------------------------

## 밑이 앞으로 나온 석축. 줄은 [동, 북, 밑, 위, 나온 길이]다. 윗선을 돌려준다.
func leaning(rows: Array,title: String,seed_index: int,size: float) -> Array:
	var top := rows.map(func(q: Array) -> Vector2: return Vector2(q[0],q[1]))
	var face := CarvedWall.new(top,rows.map(func(q: Array) -> float: return q[2]),rows.map(func(q: Array) -> float: return q[3]),-1.,1.,seed_index,.25)
	# 자리마다 기운 정도가 달라 바깥 방향의 길이로 넘긴다.
	for i in rows.size():
		face.outs[i] = (face.outs[i] as Vector2).normalized()*float(rows[i][4])
	face.tones = WARM_STONE
	face.mud = Color(.50,.465,.40)
	face.roundness = .16
	face.mortar = .93
	face.drip = .55
	face.sunned = .10
	face.ragged = .020
	face.sway = Vector2(.05,1.9)
	face.mixed(size,[],.010,.020)
	face.backing()
	face_up(face,title)
	stone_skin(title)
	return top

func big_wall() -> void:
	crest = leaning(BIG_WALL,"ShadeTopWall",2371,.45)
	# 윗돌과 난간 사이의 흙
	var bed := PackedVector2Array()
	for i in range(1,crest.size()-1):
		bed.append(crest[i])
	bed.append_array([Vector2(38.4,97.3),Vector2(35.9,98.9),Vector2(34.0,100.9),Vector2(35.3,106.3)])
	ground_sheet(bed,func(p: Vector2) -> float: return DECK-.03+.03*wide_noise(at_world(p,0),1.4),green_soil,"ShadeTopBed",grit_skin(1.2,.8,0.,1.2,"granite",.5),.3)

func green_soil(v: Vector3) -> Color:
	var tone := .17*(1.+.4*wide_noise(v,1.7))
	return Color(tone*1.05,tone*.98,tone*.66).lerp(Color(.13,.17,.06),smoothstep(-.1,.35,wide_noise(v+Vector3.ONE*4.,.9)))

## 줄을 따라 같은 간격으로 자리를 낸다. [자리, 가는 쪽]
func paced(line: Array,step: float) -> Array:
	var rows := []
	var left := step*.5
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var long := a.distance_to(c)
		while left<long:
			rows.append([a.lerp(c,left/long),a.direction_to(c)])
			left += step
		left -= long
	return rows

func facing_way(way: Vector2) -> Basis:
	return Basis(Vector3(way.x,0,-way.y),Vector3.UP,Vector3(way.y,0,way.x))

## 시멘트 턱 위에 블록 세 켜. 가운데 켜는 한 장씩 걸러 비어 있다.
func pierced_parapet() -> void:
	var line := crest.slice(3,crest.size()-1)
	var level := func(k: int) -> Array: return line.map(func(_p: Vector2) -> float: return DECK+[.0,.10,.29,.48,.66][k])
	var set_back := func(d: float) -> Array:
		var rows := []
		for i in line.size():
			var way: Vector2 = ((line[mini(i+1,line.size()-1)] as Vector2)-line[maxi(i-1,0)]).normalized()
			rows.append((line[i] as Vector2)-Vector2(way.y,-way.x)*d)
		return rows
	cast_strip(set_back.call(.06),level.call(1),line.map(func(_p: Vector2) -> float: return DECK-.05),.38,"ShadeTopLedge",.42,.45)
	var row: Array = set_back.call(.10)
	var bricks := paced(row,.405)
	for i in bricks.size():
		var p: Vector2 = bricks[i][0]
		var turn := facing_way(bricks[i][1])
		var hue: String = ["s#8d897f","s#827e74","s#979286","s#88837a"][i%4]
		piece(at_world(p,DECK+.195),Vector3(.396,.184,.15),hue,turn)
		if i%2==0:
			piece(at_world(p,DECK+.385),Vector3(.396,.184,.15),["s#7f7b72","s#928d81"][i/2%2],turn)
		piece(at_world(p,DECK+.575),Vector3(.396,.184,.15),["s#928d81","s#858177","s#8c887d"][i%3],turn)
	cast_strip(row,line.map(func(_p: Vector2) -> float: return DECK+.71),line.map(func(_p: Vector2) -> float: return DECK+.665),.19,"ShadeTopCoping",.40,.5)
	# 계단 쪽 끝의 기둥
	var end: Vector2 = row[0]
	var turn := facing_way(bricks[0][1])
	piece(at_world(end,DECK+.40),Vector3(.32,1.05,.32),BLOCK_GREY,turn)
	piece(at_world(end,DECK+.95),Vector3(.38,.07,.38),LEDGE,turn)
	# 난간 뒤에 세운 녹슨 관 울타리
	var pipe := []
	for q: Array in paced(set_back.call(.75).slice(0,4),1.15):
		var foot := at_world(q[0],DECK)
		gear.pipe([foot,foot+Vector3.UP*1.35],.020,RED_PIPE,false)
		pipe.append(foot)
	for y: float in [.95,1.33]:
		gear.pipe(pipe.map(func(p: Vector3) -> Vector3: return p+Vector3.UP*y),.018,RED_PIPE,false)
	# 모퉁이에 단 길 안내판. 화살표만 있다.
	var at := Vector2(31.42,99.74)
	var out := Vector2(-.95,-.31).normalized()
	var sign_turn := facing_way(Vector2(-out.y,out.x))*Basis(Vector3.RIGHT,-.32)*Basis(Vector3.BACK,-.10)
	var spot := at_world(at+out*.055,29.95)
	piece(spot,Vector3(.27,.33,.012),"e3e2da",sign_turn)
	piece(spot+sign_turn*Vector3(-.02,-.07,.009),Vector3(.15,.035,.006),"c8505c",sign_turn)
	for s: float in [-1.,1.]:
		piece(spot+sign_turn*Vector3(.055,-.07+s*.022,.009),Vector3(.075,.028,.006),"c8505c",sign_turn*Basis(Vector3.BACK,-s*.6))

## 계단 왼쪽. 거친 석축 위에 시멘트 블록을 쌓은 담이다. 위쪽 끝은 빈집 마당 어귀에서 멈춘다.
func pier() -> void:
	const LINE := [[28.98,102.80,27.9],[29.88,101.88,28.0],[30.20,102.55,29.1],[30.72,103.62,29.7],[31.10,104.28,30.1],[30.2,105.0,30.1]]
	leaning(LINE.slice(0,2).map(func(q: Array) -> Array: return [q[0],q[1],q[2],PIER_TOP,.12]),"ShadePierWest",2372,.46)
	leaning(LINE.slice(1).map(func(q: Array) -> Array: return [q[0],q[1],q[2],PIER_TOP,.05]),"ShadePierStair",2373,.42)
	var line := LINE.map(func(q: Array) -> Vector2: return Vector2(q[0],q[1]))
	cast_strip([line[0]+Vector2(.08,.10),line[1]+Vector2(.02,.14)],[PIER_TOP+.05,PIER_TOP+.05],[PIER_TOP-.1,PIER_TOP-.1],.24,"ShadePierCap",.38,.5)
	var inner := [line[0].lerp(line[1],.42)+Vector2(.07,.09),line[1]+Vector2(-.02,.16),line[2]+Vector2(-.10,.05),line[3]+Vector2(-.10,.05),line[4]+Vector2(-.10,.0),line[5]]
	for part: Array in [inner.slice(0,2),inner.slice(1)]:
		for k in 5:
			var n := 0
			for q: Array in paced(part,.40):
				var p: Vector2 = q[0]
				piece(at_world(p+(q[1] as Vector2)*(.05 if k%2 else -.05),PIER_TOP+.14+.205*k),Vector3(.392,.197,.15),["s#8a8780","s#96938a","s#7e7b74","s#908c83"][(n*3+k)%4],facing_way(q[1]))
				n += 1
	for part: Array in [inner.slice(0,2),inner.slice(1)]:
		cast_strip(part,part.map(func(_p: Vector2) -> float: return STACK_TOP+.06),part.map(func(_p: Vector2) -> float: return STACK_TOP),.20,"ShadePierCoping%d"%part.size(),.36,.6)
	piece(at_world(inner[1],PIER_TOP+.62),Vector3(.33,1.25,.33),BLOCK_GREY,facing_way((inner[2]-inner[1]).normalized()))
	piece(at_world(inner[1],PIER_TOP+1.27),Vector3(.38,.06,.38),LEDGE,facing_way((inner[2]-inner[1]).normalized()))
	# 기둥 밑동 앞의 포장. 옛 비탈 흙을 걷은 자리다.
	ground_sheet(PackedVector2Array([Vector2(28.95,102.85),Vector2(29.92,101.88),Vector2(29.62,101.02),Vector2(28.75,101.55),Vector2(28.35,102.45)]),
		func(p: Vector2) -> float: return 28.42+.09*(p.x-28.)+.008*wide_noise(at_world(p,0),1.3),
		func(v: Vector3) -> Color:
			var tone := .21*(1.+.26*wide_noise(v,.9)+.14*wide_noise(v,5.))
			return Color(tone*1.02,tone,tone*.97),"ShadePierFoot",grit_skin(1.3,.6,.1,.9,"worn_cement",.5))
	# 서쪽 석축 위의 붉은 벽돌 한 줄과 튀어나온 옛 관
	for q: Array in paced([Vector2(26.0,105.05),line[0]+Vector2(.05,.07)],.235):
		piece(at_world(q[0],PIER_TOP+.02),Vector3(.222,.06,.11),["s#8c4a37","s#7a4133","s#955542"][int(q[0].x*9.)%3],facing_way(q[1]))
	gear.pipe([at_world(Vector2(29.62,102.22),30.86),at_world(Vector2(29.42,101.98),30.86),at_world(Vector2(29.62,101.80),30.86)],.022,"8a6444",false)

# --- 돌계단 --------------------------------------------------------------------

## 폭이 좁은 거친 화강암 단. 오른쪽은 비스듬한 시멘트 턱, 왼쪽은 붉게 녹슨 손잡이다.
func granite_steps() -> void:
	var record := {}
	for row: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json")):
		if row.lane=="upper_bend":
			record = row
	var lips := []
	var levels := []
	var curb := []
	var tops := []
	var hand := []
	for i in range(25,-1,-1):
		var q: Array = record.lips[i]
		var right := Vector2(q[0],q[1])
		var left := Vector2(q[3],q[4])
		var way := Vector2(q[6],q[7])
		var across := left.direction_to(right)
		var ahead := way*(-.025+.012*sin(i*2.1))
		var a := right-across*.20+ahead
		var c := left-across*.05+ahead
		var h: float = float(q[2])+.012
		if i==25:
			lips.append([a.x+way.x*.45,a.y+way.y*.45,h,c.x+way.x*.45,c.y+way.y*.45,h,way.x,way.y])
			levels.append(h)
		lips.append([a.x,a.y,h,c.x,c.y,h,way.x,way.y])
		levels.append(h)
		curb.append(right-across*.02)
		tops.append(h+.10)
		if i<11 and i%3==1:
			hand.append(at_world(left-across*.10,h-.05))
	levels.append(float(record.lips[0][2])-.17)
	stone_flight(lips,levels,1,.20,STAIR_HUE,"ShadeTopSteps",2374)
	cast_strip(curb,tops,tops.map(func(h: float) -> float: return h-.6),.36,"ShadeTopCurb",.42,.35)
	hand.append(hand[-1]+Vector3(hand[-1].x-hand[0].x,-.55,hand[-1].z-hand[0].z).normalized()*.62)
	for i in hand.size()-1:
		gear.pipe([hand[i],hand[i]+Vector3.UP*.78],.020,RED_PIPE,false)
	gear.pipe(hand.map(func(p: Vector3) -> Vector3: return p+Vector3.UP*.78),.026,RED_PIPE,false)

# --- 전봇대 --------------------------------------------------------------------

func power_pole() -> void:
	var foot := at_world(Vector2(29.30,101.52),27.9)
	var head := foot+Vector3(-.10,8.9,.05)
	gear.pipe([foot,head],.105,"9da3a5",false,20)
	var toward := Vector3(28.7-foot.x,0,-100.-foot.z).normalized()
	var side := Vector3.UP.cross(toward)
	var turn := Basis(side,Vector3.UP,toward)
	# 볕이 드는 쪽으로 길게 흘러내린 녹
	for q: Array in [[.040,.038,2.7,8.6,"9a7450"],[.018,.020,2.0,6.2,"86664b"],[.066,.018,3.4,7.8,"a3835f"]]:
		var a: float = (q[2]+q[3])*.5
		piece(foot.lerp(head,a/8.9)+side*float(q[0])+toward*(.102-float(q[0])*.35),Vector3(q[1],float(q[3])-float(q[2]),.012),q[4],turn*Basis(Vector3.UP,float(q[0])*8.))
	# 글자 없는 표지와 띠, 밑동 양옆의 검은 전선 덮개
	for q: Array in [[2.45,.115,.36,"dcdcd4"],[2.05,.12,.10,"c9d6cf"],[1.68,.15,.10,"d9d6c4"]]:
		piece(foot+Vector3.UP*float(q[0])+toward*.112,Vector3(q[1],q[2],.008),q[3],turn)
	for q: Array in [[2.54,.07],[2.45,.05],[2.36,.06]]:
		piece(foot+Vector3.UP*float(q[0])+toward*.118,Vector3(q[1],.012,.004),"6c6c68",turn)
	piece(foot+Vector3.UP*1.68+toward*.118+side*.03,Vector3(.045,.045,.004),"c9a23a",turn)
	for s: float in [-1.,1.]:
		piece(foot+Vector3.UP*.95+side*s*.135-toward*.03,Vector3(.045,1.45,.12),"3a3d40",turn)
	for y: float in [3.2,3.9,4.6,5.3]:
		var s := 1. if int(y*10.)%14<7 else -1.
		gear.pipe([foot+Vector3.UP*y,foot+Vector3.UP*y+side*s*.30],.010,"7a5a42",false,6)
	# 서쪽 비탈에 선 다음 전봇대와 그 사이의 줄
	var far := at_world(Vector2(3.9,112.4),23.)
	gear.pipe([far,far+Vector3.UP*14.6],.15,"8d8a83",false,16)
	var row := (far-foot).slide(Vector3.UP).normalized()
	var arm := Vector3.UP.cross(row)
	for y: float in [13.1,14.1]:
		span(far+Vector3.UP*y-arm*.85,far+Vector3.UP*y+arm*.85,.09,.09,"77736b")
	for y: float in [7.7,8.6]:
		span(foot+Vector3.UP*y-arm*.6,foot+Vector3.UP*y+arm*.6,.07,.07,"8a8d8d")
	for q: Array in [[8.66,14.16,-.55],[8.66,14.16,.0],[8.66,14.16,.55],[7.76,13.16,-.45],[7.76,13.16,.45]]:
		var a := foot+Vector3.UP*float(q[0])+arm*float(q[2])
		var c := far+Vector3.UP*float(q[1])+arm*float(q[2])*1.4
		var line := []
		for k in 13:
			var t := k/12.
			line.append(a.lerp(c,t)+Vector3.DOWN*4.*t*(1.-t)*.55)
		gear.pipe(line,.011,"24262a",false,5)

# --- 울타리와 덤불 ---------------------------------------------------------------

## 동쪽 길의 바다 쪽 난간 자리. 가까운 데는 붉은 함석, 멀어지면 잿빛 판이다.
func tin_corner() -> void:
	const LINE := [[29.5,98.75,28.42],[30.61,97.64,28.86],[31.43,97.06,29.03],[32.26,96.48,29.17],[33.08,95.9,29.29],[33.96,95.28,29.40],[34.91,94.77,29.49],
		[35.8,94.29,29.57],[36.87,93.76,29.62],[38.02,93.53,29.66],[38.99,93.34,29.71],[39.99,93.14,29.72],[40.98,92.95,29.74]]
	const HUES := ["6a4a3e","63463c","6d4c3f","6f4f42","66493e","c3c8cb","b4babd","2b3148","c9cdcf","b9bfc2","c5cacc","bcc2c5"]
	for i in LINE.size()-1:
		var a: Array = LINE[i]
		var c: Array = LINE[i+1]
		tin_panel(Vector2(a[0],a[1]),Vector2(c[0],c[1]),a[2],c[2],1.80 if i<5 else 1.72,1.80 if i<4 else 1.72,20+i,1.,HUES[i])
	# 모퉁이에서 내리막 쪽으로 꺾여 단을 지어 낮아진다.
	var from := FENCE_TURN
	var to := Vector2(28.32,97.0)
	for q: Array in [[0.,.17,1.80],[.17,.40,1.42],[.40,.70,1.18],[.70,1.,1.18]]:
		var a := from.lerp(to,q[0])
		var c := from.lerp(to,q[1])
		tin_panel(a,c,lerpf(28.40,27.75,q[0]),lerpf(28.40,27.75,q[1]),q[2],q[2],40+int(float(q[0])*10.),1.,["86604f","7f5b4c","8a6453"][int(float(q[0])*10.)%3])

## 울타리 뒤에서 넘어오는 칡과 그 뒤의 큰 나무
func thicket() -> void:
	var inward := Vector2(-.60,-.80)
	# [가운데, 반지름, 밑, 꼭대기]
	for q: Array in [[Vector2(29.3,97.3),.75,27.4,30.1],[Vector2(30.2,96.6),.95,27.4,31.4],[Vector2(31.2,95.7),1.1,27.3,32.3],[Vector2(32.4,94.7),1.1,27.4,32.0],
			[Vector2(33.7,93.9),1.0,27.6,31.7],[Vector2(35.2,93.1),.9,28.,31.6],[Vector2(29.4,95.6),1.2,27.,31.2],[Vector2(28.2,95.2),.85,26.7,29.6],[Vector2(27.2,93.6),.9,26.2,29.0],
			[Vector2(36.8,92.4),.9,28.2,31.6],[Vector2(38.6,91.8),.9,28.4,31.4]]:
		var mid: Vector2 = q[0]
		var low: float = q[2]
		var tall: float = float(q[3])+.45-low
		var center := at_world(mid,low+tall*.45)
		leaf_mass(center,Vector3(float(q[1])*.85,tall*.42,float(q[1])*.85),300,SHADE_LEAF,.65,1.15)
		for k in int(230.*float(q[1])*tall/3.):
			var up := dice.randf_range(-.35,1.)
			var out := Vector2.from_angle(dice.randf()*TAU)*sqrt(1.-up*up)
			var at := center+Vector3(out.x*float(q[1]),up*tall*.55,-out.y*float(q[1]))*dice.randf_range(.86,1.10)
			vines.put(at,Vector3(out.x,up+.35,-out.y),dice.randf_range(.32,.62),["3f6b2a","4f8033","5d8f3c","35602a","6b9a45","2f5421"][dice.randi()%6])
	# 울타리 위로 넘어 늘어진 줄기
	for q: Array in [[Vector2(29.15,98.25),29.75,.9],[Vector2(28.75,97.65),29.2,.9],[Vector2(30.9,97.42),30.65,.5],[Vector2(32.3,96.45),30.95,.4],[Vector2(34.,95.25),31.1,.35]]:
		hanging(q[0],q[1],q[2],Vector2(-.82,.57) if q[0].x<29.3 else -inward,46)
	# 하늘로 뻗은 덩굴 끝
	for k in 7:
		var at := at_world(Vector2(29.9+k*.42,96.8-k*.38),31.1+.45*sin(k*2.1))
		for j in 9:
			vines.put(at+Vector3(.10*sin(j+k),j*.13,.12*cos(j*1.3+k)),Vector3(sin(j*2.),.6,cos(j*2.)),.26,"7aa048")
	# 내리막 길 왼쪽에서 가지를 뻗은 큰 상록수
	for q: Array in [[Vector2(25.2,89.8),8.8,.20],[Vector2(26.8,91.6),7.2,.15]]:
		var foot := at_world(q[0],25.6)
		var line := [foot]
		for k in 5:
			line.append(foot+Vector3(-.28*k*sin(k*1.3),float(q[1])*(k+1)/5.,.18*cos(k*2.1)))
		bark_limb(line,q[2],float(q[2])*.35,.2,.20)
		for k in 17:
			var t := .34+.66*k/16.
			var root := along_line(line,t)
			var a := k*2.39996
			var reach := lerpf(2.7,.7,smoothstep(.45,1.,t))*float(q[1])/8.8
			var tip := root+Vector3(cos(a),.22,sin(a))*reach
			bark_limb([root,root.lerp(tip,.5)+Vector3.UP*.12,tip],.05,.015,.2,.20)
			for j in 2:
				var size := lerpf(1.05,.75,t)*(1.-.15*j)
				leaf_mass(root.lerp(tip,.95-.42*j)+Vector3.UP*.2*j,Vector3(size,size*.62,size),190,SHADE_LEAF if (k+j)%3 else GLOSS_LEAF,.60,1.05)

# --- 담 위의 집 ------------------------------------------------------------------

func cream_house() -> void:
	const WIDE := 5.7
	const DEEP := 10.6
	const EAVE := 35.55
	const RIDGE := 36.78
	stand(Vector2(36.0,107.5),283.4)
	mass(0.,WIDE,32.7,EAVE,-DEEP,0.,TILE_CREAM)
	mass(-.03,WIDE+.03,32.7,33.22,-DEEP-.03,.03,"s#8f8a7f")
	tile_roof(0.,WIDE,-DEEP,0.,EAVE,RIDGE,.62,"ShadeTopTiles")
	gable(0.,WIDE,EAVE,RIDGE,.0,1.,TILE_CREAM)
	gable(0.,WIDE,EAVE,RIDGE,-DEEP,-1.,TILE_CREAM)
	# 벽을 나눈 갈색 기둥과 띠, 처마 밑 서까래
	for x: float in [.06,2.35,WIDE-.06]:
		mass(x-.055,x+.055,33.2,EAVE+.02,-.01,.025,"w#6b5540")
	mass(0.,WIDE,EAVE-.05,EAVE+.05,-.01,.03,"w#6b5540")
	for k in 6:
		var x := .35+k*1.0
		var y := lerpf(RIDGE,EAVE,absf(x-WIDE*.5)/(WIDE*.5))
		mass(x-.04,x+.04,y-.16,y-.06,.02,.34,"w#5c4836")
	# 푸른 커튼이 비치는 창과 그 옆의 흰 창
	fit_window(Vector3(3.35,34.5,.0),1.75,1.30,Vector3.BACK,2,"4a4642","3f7fae")
	mass(3.42,4.16,33.92,35.08,.030,.044,"d6dbd8")
	fit_window(Vector3(1.2,34.65,.0),.9,.85,Vector3.BACK,2,"4a4642","59676c",.5)
	piece(home*Vector3(3.35,35.32,.24),Vector3(2.0,.035,.50),"8d8778",home.basis*Basis(Vector3.RIGHT,.18))
	for k in 3:
		fit_window(Vector3(WIDE,34.4,-1.8-3.3*k),1.7,1.35,Vector3.RIGHT,2,"4a4642","59676c",.4)
		fit_window(Vector3(0.,34.5,-1.8-3.3*k),1.3,1.0,Vector3.LEFT,2,"4a4642","59676c",.5)
	gear.pipe([home*Vector3(WIDE+.60,EAVE-.28,.5),home*Vector3(WIDE+.60,EAVE-.32,-DEEP-.4)],.05,"6a5f57",false)
	gear.pipe([home*Vector3(WIDE+.04,EAVE-.1,.06),home*Vector3(WIDE+.04,33.05,.06)],.032,"8f8a80",false)
	# 마당에 내놓은 흰 널 난간
	mass(WIDE-.6,WIDE+1.5,33.25,33.75,.75,.80,"d9d8d0")
	mass(WIDE-.6,WIDE+1.5,33.80,33.86,.72,.83,"c9c8c0")

func yard_green() -> void:
	ground_sheet(PackedVector2Array([Vector2(34.3,101.2),Vector2(37.0,112.1),Vector2(50.,109.1),Vector2(47.4,99.2)]),
		func(p: Vector2) -> float: return LOT_TOP+.02+.02*wide_noise(at_world(p,0),1.4),green_soil,"ShadeTopYard",grit_skin(1.2,.8,0.,1.2,"granite",.5),.45)
	# 담 모퉁이 위의 배롱나무. 원본에 핀 분홍 꽃이다.
	var foot := at_world(Vector2(34.0,102.75),DECK-.1)
	for limb: Array in [[Vector3(-.15,.9,-.05),Vector3(-.45,1.7,.15)],[Vector3(.1,.95,.2),Vector3(.2,1.85,.55)],[Vector3(.05,.8,-.25),Vector3(-.1,1.65,-.7)]]:
		bark_limb([foot,foot+limb[0],foot+limb[1]],.05,.015,.2,.30)
		leaf_mass(foot+(limb[1] as Vector3)+Vector3.UP*.15,Vector3(.55,.42,.55),150,GLOSS_LEAF,.35,.60)
		for k in 7:
			var tip := foot+(limb[1] as Vector3)+Vector3(dice.randf_range(-.6,.6),dice.randf_range(.25,.75),dice.randf_range(-.6,.6))
			leaf_mass(tip,Vector3(.10,.15,.10),20,["c4567c","d36f90","b2456c","dc87a2"],.22,.38)
	# 길 쪽 담 위의 둥글게 깎은 나무 둘
	for q: Array in [[Vector2(33.35,100.0),.62,1.05],[Vector2(34.9,98.75),.78,1.05]]:
		var at := at_world(q[0],DECK)
		bark_limb([at,at+Vector3.UP*float(q[2])],.06,.04,.2,.25)
		for k in 3:
			leaf_mass(at+Vector3(.12*sin(k*2.),float(q[2])+.28*k,.12*cos(k*2.)),Vector3(q[1],float(q[1])*.75,q[1])*(1.-.12*k),330,GLOSS_LEAF if k else SHADE_LEAF,.42,.72)
	for k in 9:
		var p: Vector2 = Vector2(36.4,97.6).lerp(Vector2(41.5,97.0),k/8.)
		leaf_mass(at_world(p,DECK+.55),Vector3(.5,.5,.45),150,GLOSS_LEAF if k%2 else SHADE_LEAF,.45,.80)
	# 집 뒤뜰의 소나무
	var pine := at_world(Vector2(38.7,110.4),LOT_TOP-.1)
	var trunk := [pine,pine+Vector3(.15,2.2,.1),pine+Vector3(-.1,4.4,.25),pine+Vector3(.1,6.3,.05),pine+Vector3(.05,8.0,0)]
	bark_limb(trunk,.16,.04,.3,.22)
	for k in 15:
		var t := .30+.70*k/14.
		var at := along_line(trunk,t)
		var a := k*2.4
		var reach := lerpf(1.9,.35,(t-.30)/.70)
		var tip := at+Vector3(cos(a),.12,sin(a))*reach
		bark_limb([at,at.lerp(tip,.5)+Vector3.UP*.08,tip],.045,.015,.2,.20)
		for j in 2:
			leaf_mass(at.lerp(tip,.55+.45*j),Vector3(.55,.26,.55)*lerpf(1.1,.7,t),120,["2c4a2a","3a5c34","244022","486a3d"],.40,.70)
	# 왼쪽 석축 위로 솟은 붉은 새잎의 덤불과 늘어진 덩굴
	for q: Array in [[28.2,104.1,31.5,.75],[29.1,103.3,31.7,.7],[28.9,103.9,32.5,.8],[27.4,104.7,31.4,.7],[29.8,103.6,32.2,.6]]:
		leaf_mass(at_world(Vector2(q[0],q[1]),q[2]),Vector3(q[3],float(q[3])*.85,q[3]),210,["5b7a34","8f5a36","6f8a3c","a5663c","4a682d","9a7a3f"],.38,.70)
	for q: Array in [[Vector2(28.55,103.15),31.1,1.1],[Vector2(27.6,103.95),31.05,.6]]:
		hanging(q[0],q[1],q[2],Vector2(-.6,-.8),26)
