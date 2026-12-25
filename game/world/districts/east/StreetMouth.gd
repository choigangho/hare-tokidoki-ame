extends "res://world/districts/east/ShopKit.gd"
## N297 본통 서쪽 어귀. 골함석 3층집, 갈색 널벽집과 모르타르집, 노란 점자 줄.
## N297 카메라를 다시 맞추고(눈높이 2.05 m) 벽을 정면으로 펴서 칸을 쟀다. 골함석집의 전체 높이는 N293·N264 사진에서 쟀다.
## 간판은 크기와 자리를 사진에 맞추고 상호는 지어냈다.
const TIN := "6#586a7e"
# 볕이 드는 쪽은 같은 칠이 더 푸르게 바랬다(N295 H045).
const ROAD := "49535f"
const FLASH := "465361"
const BOARD := "3#5d3b2b"
const MORTAR := "2#b39a6d"
const RIB := "6#a5a397"
const CLOTHS := "8f7f52"
const YELLOW := "c8a544"
const BLUE := "2f5f9e"
# 육교 계단과 골함석집 사이의 나무 전봇대
const POLE := Vector2(260.1,-84.36)
const END_POST := Vector2(250.97,-62.85)
var marks: HareMarks
# 점자 줄: 남쪽 집 앞에서 어귀를 가로질러 북쪽 모퉁이로
const GUIDE := [[Vector2(234.5,-58.31),Vector2(256.92,-66.2)],[Vector2(256.92,-66.2),Vector2(254.54,-72.49)],
	# 배수로 너머 아스팔트를 건너는 바랜 줄. 앞의 줄과 한 줄로 곧고 연석과 나란하다(N297 H315).
	[Vector2(254.06,-73.61),Vector2(251.76,-78.72)]]
# 본통 끝을 가로지르는 쇠 배수로 덮개
const GUTTER := [Vector2(253.28,-72.20),Vector2(255.58,-73.12)]

# 이 토막의 기둥은 눈앞에서 보인다. 쌍기둥에 빗물관, 조임쇠, 밑동 덮개와 전선을 붙인다.
func column(tubes: Dictionary,foot: Vector3,high: float,out: Vector3) -> void:
	var saved := wall
	var side := Vector3.UP.cross(out).normalized()
	wall = Transform3D(Basis(side,Vector3.UP,out.normalized()),foot)
	begin(int(foot.x*10.))
	ledge(-1.,1.,2.4,1.1,.5)
	for x: float in [-.075,.075]:
		pipe([Vector3(x,-.1,0),Vector3(x,high,0)],.055,GREEN,"steel",14)
	# 빗물관은 처마 홈통에서 꺾여 내려와 밑동 옆에서 끝난다.
	pipe([Vector3(.0,high-.06,.30 if high<6.9 else .105),Vector3(.0,high-.42,.105),Vector3(.0,.42,.105),Vector3(.0,.30,.16)],.043,"2f5a49","steel",12)
	HareWeatherSound.spout(self,wall*Vector3(.0,.2,.2))
	for y: float in [1.35,3.0,4.6]:
		if y<high-.6:
			pipe([Vector3(.0,y-.05,.105),Vector3(.0,y+.05,.105)],.050,"3a6453","steel",12)
	for y: float in [.62,2.52,4.42,6.32]:
		if y>high-.3:
			continue
		solid("steel",0,y,.002,.275,.030,.128,"1e4435",.006)
		solid("steel",0,y,.108,.108,.030,.105,"1e4435",.006)
		for x: float in [-.112,.112]:
			stud(Vector3(x,y,.068),.011,Color("6d7a72"),"tin")
	# 밑동 덮개와 볼트
	pipe([Vector3(0,-.1,0),Vector3(0,.055,0)],.150,"274f40","steel",18)
	solid("tin",0,.022,0,.36,.014,.36,"3b4a42",.003)
	for x: float in [-.17,.17]:
		for z: float in [-.17,.17]:
			pipe([Vector3(x,.0,z),Vector3(x,.045,z)],.013,"8a8d86","tin",6)
	# 기둥을 타고 오르는 전선 다발. 케이블 띠로 묶여 군데군데 배가 부르다.
	for i in 5:
		var line := []
		var at := -.6+i*.32
		var y := .9+i*.22
		while y<high-.35:
			line.append(Vector3(-.075+.064*sin(at)+.006*sin(y*2.3+i*1.7),y,.012+.064*cos(at)+.006*sin(y*1.9+i)))
			y += .42
		pipe(line,.0065 if i%2 else .009,["1d1e1c","33362f","24413a","4b4a43","1a1b1a"][i],"plain",6)
	for i in ceili((high-1.45)/.84):
		pipe([Vector3(-.075,1.245+i*.84,.006),Vector3(-.075,1.257+i*.84,.006)],.074,"15161a","plain",14)
	# 빗물관을 잇는 굵은 이음관
	pipe([Vector3(.0,2.50,.105),Vector3(.0,2.66,.105)],.056,"8e948c","steel",14)
	# 뒤로 늘어진 전선과 작은 스위치함
	pipe([Vector3(.10,high-.3,-.062),Vector3(.15,2.9,-.066),Vector3(.12,1.74,-.064)],.007,"23211f","plain",6)
	pipe([Vector3(.11,high-.3,-.066),Vector3(.13,3.3,-.075),Vector3(.115,1.74,-.064)],.006,"8d8a80","plain",6)
	solid("steel",.10,1.62,-.105,.12,.22,.085,"7c827b",.008)
	solid("plain",-.076,1.36,.058,.082,.27,.004,"dcd5c4",.001)
	solid("plain",-.076,1.455,.0605,.070,.055,.003,"cf5a2d",.0008)
	for i in 4:
		solid("plain",-.076,1.395-i*.034,.0605,.056,.010,.002,"6f685b",.0004)
	wall = saved
	var s := (foot.x-278.6)*-ALONG.y+(foot.z+78.)*ALONG.x
	var a := (foot.x-278.6)*ALONG.x+(foot.z+78.)*ALONG.y
	var reach := maxf(-s-2.95-lean(a),s-4.5+lean(a))
	if reach>.05:
		span(foot+Vector3.UP*(high-.10),foot+out*(reach+.1)+Vector3.UP*(high-.10),.09,.14,GREEN)
	# 네거리 쪽 북쪽 기둥에는 판 없이 팔만 남아 있고(N297 H315), 끝 기둥에는 주차 금지 표지가 달렸다.
	if foot.x>255.:
		street_disc(foot,out)
	elif foot.z< -70.:
		span(foot+Vector3.UP*3.47,foot+out*.62+Vector3.UP*3.47,.030,.030,"3f5c68")
	else:
		no_parking(foot)

# 기둥에 띠로 묶은 둥근 주차 금지 표지. 상점가 쪽을 본다(N297 H225).
func no_parking(foot: Vector3) -> void:
	var saved := wall
	var look := Vector3(.80,0,-.60)
	wall = Transform3D(Basis(Vector3.UP.cross(look),Vector3.UP,look),foot+Vector3.UP*2.95)
	pipe([Vector3(0,0,.10),Vector3(0,0,.118)],.30,"8f928e","steel",40)
	pipe([Vector3(0,0,.112),Vector3(0,0,.122)],.292,"a8322b","plain",40)
	pipe([Vector3(0,0,.116),Vector3(0,0,.126)],.232,"2d4c8f","plain",40)
	solid("plain",0,0,.1265,.062,.47,.004,"a8322b",.001,Basis(Vector3.BACK,.785))
	for y: float in [-.16,.16]:
		solid("steel",0,y,.05,.20,.030,.11,"7f8480",.004)
	wall = saved

# 곧게 선 막대는 바라볼 방향이 없어 따로 놓는다.
func span(a: Vector3,c: Vector3,w: float,h: float,tint: String) -> void:
	var d := c-a
	if Vector2(d.x,d.z).length()<.001:
		piece((a+c)*.5,Vector3(w,absf(d.y),h),tint,wall.basis)
	else:
		super.span(a,c,w,h,tint)

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	scans = MOUTH_SCANS
	marks = HareMarks.new(297)
	marks.name = "MouthMarks"
	# 상점가 포장은 땅보다 1.4 cm 높고 돌마다 기운다. 그대로 두면 얼룩이 판석에 묻혀 잘린다.
	marks.ground = func(flat: Vector2) -> float: return crown(flat,height,known)+.015
	add_child(marks)
	for house: Dictionary in world.houses:
		if house.id=="B2491":
			tin_tower(house)
		elif house.id=="B2492":
			exchange(house)
			tin_shed(house)
			road_pole(height)
		elif house.id=="B2559":
			south_row(house)
	floor_soil()
	marks.finish()
	guide(height)

# 벽 좌표로 붙이는 공통 자국(docs/world/MARKS.md). [종류, x, y, z, 폭, 높이, 짙기]
func soil(items: Array) -> void:
	for m: Array in items:
		marks.put(m[0],wall*Vector3(m[1],m[2],m[3]),wall.basis.z,Vector2(m[4],m[5]),m[6])

# 벽을 따라 옆으로 이어지는 띠. [종류, 왼쪽, 오른쪽, y, z, 높이, 짙기]
func hem(items: Array) -> void:
	for m: Array in items:
		marks.strip(m[0],PackedVector3Array([wall*Vector3(m[1],m[3],m[4]),wall*Vector3(m[2],m[3],m[4])]),wall.basis.z,m[5],m[6])

# 가게 앞 바닥에 밴 얼룩. [x, 벽에서 나온 거리, 폭, 깊이, 짙기]
func trodden(items: Array) -> void:
	for m: Array in items:
		marks.put("stain",wall*Vector3(m[0],.0,m[1]),Vector3.UP,Vector2(m[2],m[3]),m[4]*.7,m[0]*2.3)

# 어귀 바닥에 밴 때. 사람이 밟고 다니는 가운데는 옅고 처마 물이 떨어지는 끝과 기둥 둘레가 짙다.
func floor_soil() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 2970
	# 비스듬한 지붕 끝에서 물이 떨어지는 줄
	for i in 13:
		var p := Vector2(250.6,-71.2).lerp(Vector2(250.6,-64.0),i/12.)+Vector2(luck.randf_range(-.25,.25),0)
		marks.put("stain",Vector3(p.x,0,p.y),Vector3.UP,Vector2(luck.randf_range(.7,1.3),luck.randf_range(.5,.9)),luck.randf_range(.18,.34),luck.randf()*TAU,Color("3d3a33"))
	# 자전거와 손수레가 다니며 끌린 자국, 쏟은 물이 마른 자리
	for i in 22:
		var p := Vector2(luck.randf_range(252.5,266.),0)
		p.y = -71.2-(p.x-257.5)*.40+luck.randf_range(-3.0,3.4)
		marks.put("stain",Vector3(p.x,0,p.y),Vector3.UP,Vector2(luck.randf_range(.25,.75),luck.randf_range(.18,.5)),luck.randf_range(.16,.36),luck.randf()*TAU,Color(["37332c","453d31","2f2d2a"][i%3]))
	# 눌어붙은 껌
	for i in 70:
		var p := Vector2(luck.randf_range(251.5,268.),0)
		p.y = -71.2-(p.x-257.5)*.40+luck.randf_range(-3.6,3.8)
		var wide := luck.randf_range(.025,.055)
		marks.put("stain",Vector3(p.x,0,p.y),Vector3.UP,Vector2(wide,wide*luck.randf_range(.7,1.)),.9,luck.randf()*TAU,Color("26241f" if i%4 else "8d877a"))

func posts(height: Callable) -> PackedVector3Array:
	var feet := PackedVector3Array()
	wall = Transform3D.IDENTITY
	var tubes := {}
	# 마지막은 지붕 서쪽 끝을 받치는 남쪽 기둥(N297 H225, N296 H135)
	for flat: Vector2 in [Vector2(259.87,-73.75),Vector2(255.3,-64.6),Vector2(252.52,-71.0),END_POST]:
		var foot := Vector3(flat.x,height.call(flat),flat.y)
		if not is_finite(foot.y):
			push_error("[town] 본통 어귀 기둥 자리의 바닥 높이 없음 "+str(flat))
			continue
		feet.append(foot)
		var north: bool = flat.y< -70.
		column(tubes,foot,3.28+(7.02 if flat==END_POST else 6.6)-foot.y,Vector3(-ALONG.y,0,ALONG.x)*(1. if north else -1.))
	feet.append(Vector3(POLE.x,height.call(POLE),POLE.y))
	finish_tubes(tubes,12)
	done("MouthPosts_")
	post_soil(feet,height)
	return feet

func guide(height: Callable) -> void:
	for run: Array in GUIDE:
		var a: Vector2 = run[0]
		var c: Vector2 = run[1]
		var count := roundi(a.distance_to(c)/.3)
		# 끝 장이 배수로에 딱 닿게 간격을 고르게 나눈다.
		var step := a.distance_to(c)/count
		var dir := (c-a).normalized()
		var turn := Basis(Vector3(dir.x,0,dir.y),Vector3.UP,Vector3(-dir.y,0,dir.x))
		# 전봇대나 화분 둘레처럼 보행 지도가 빈 자리에서도 띠가 끊기지 않게 가까운 높이를 잇는다.
		var raw := PackedFloat32Array()
		var found := []
		for i in count:
			var flat := a+dir*(i+.5)*step
			var cache := {}
			# 배수로 너머는 옆 턱에 끌려 올라가지 않게 제자리 높이를 쓴다.
			raw.append(level(flat,height,cache) if run==GUIDE[2] else crown(flat,height,cache))
			found.append(run==GUIDE[1] or not is_equal_approx(cache[flat],3.3))
		for i in count:
			if not found[i]:
				continue
			var flat := a+dir*(i+.5)*step
			# 칸마다 잰 높이의 잔 턱을 펴야 줄이 어긋나 보이지 않는다(N295 H180).
			var ground := 0.
			var used := 0
			for k in range(maxi(0,i-3),mini(count,i+4)):
				if not found[k]:
					continue
				var most := raw[k]
				for m in range(maxi(0,k-2),mini(count,k+3)):
					if found[m] and raw[m]-raw[k]<.07:
						most = maxf(most,raw[m])
				ground += most
				used += 1
			if run==GUIDE[2]:
				# 고른 아스팔트 위라 두 끝을 곧게 잇는다.
				ground = lerpf(raw[0],raw[count-1],i/(count-1.))*used
			var at := Vector3(flat.x,ground/used+(.012 if run==GUIDE[2] else .021),flat.y)
			# 장마다 닳고 때 탄 정도가 다르다. 건너편 줄은 더 바랬다.
			var worn := fposmod(sin(i*12.9898+a.x)*43758.5453,1.)
			var tint := Color(YELLOW).lerp(Color("8f7b45"),.10+.28*worn*worn)
			if run==GUIDE[2]:
				tint = Color("948b69").lerp(Color("716a53"),worn)
			elif run==GUIDE[1] and i>=count-5:
				# 배수로 앞의 몇 장은 볕을 받아 더 바랬다.
				tint = tint.lerp(Color("aa9c6c"),.55)
			piece(at-Vector3.UP*.004,Vector3(step+.002,.010,.302),"7a6a38",turn)
			piece(at,Vector3(.290,.012,.290),tint.to_html(false),turn)
			for k in 4:
				piece(at+turn.z*(-.108+k*.072)+Vector3.UP*.008,Vector3(.27,.008,.028),tint.lightened(.10).to_html(false),turn)
	gutter(height)
	close("Guide_")

# 쇠 배수로 덮개와, 그 너머 바랜 노랑·흰 정사각 블록 세 줄
func gutter(height: Callable) -> void:
	var a: Vector2 = GUTTER[0]
	var c: Vector2 = GUTTER[1]
	var dir := (c-a).normalized()
	var turn := Basis(Vector3(dir.x,0,dir.y),Vector3.UP,Vector3(-dir.y,0,dir.x))
	var long := a.distance_to(c)
	var count := roundi(long/.5)
	var level := func(flat: Vector2) -> float:
		var most := -INF
		for off: Vector2 in [Vector2.ZERO,Vector2(.15,0),Vector2(-.15,0),Vector2(0,.15),Vector2(0,-.15)]:
			var h: float = height.call(flat+off)
			if is_finite(h):
				most = maxf(most,h)
		return most
	for i in count:
		var flat := a+dir*(i+.5)*long/count
		var y: float = level.call(flat)
		if not is_finite(y):
			continue
		var mid := Vector3(flat.x,y+.030,flat.y)
		var wide := long/count
		piece(mid,Vector3(wide,.012,.35),"26282a",turn)
		for side: float in [-.180,.180]:
			piece(mid+turn.z*side+Vector3.UP*.004,Vector3(wide,.018,.024),"b4b8b6",turn)
		for k in 7:
			piece(mid+turn.z*(-.141+k*.047)+Vector3.UP*.004,Vector3(wide-.012,.014,.013),"767c80",turn)
		for k in 5:
			piece(mid+turn.x*wide*((k+.5)/5.-.5)+Vector3.UP*.002,Vector3(.010,.014,.33),"6b7073",turn)
	var from := Vector2(254.33,-73.01)
	for j in 2:
		for i in 3:
			var flat := from+dir*(i-1)*.302+Vector2(dir.y,-dir.x)*j*.302
			var y: float = level.call(flat)
			if not is_finite(y):
				continue
			var mid := Vector3(flat.x,y+.012,flat.y)
			piece(mid-Vector3.UP*.003,Vector3(.302,.010,.302),"55524a",turn)
			piece(mid,Vector3(.292,.012,.292),"a3a196" if i==1 else "a1946c",turn)
			if i==1:
				continue
			for u in 5:
				for v in 5:
					piece(mid+turn.x*(-.112+u*.056)+turn.z*(-.112+v*.056)+Vector3.UP*.007,Vector3(.024,.007,.024),"a0905c",turn)

# --- 골함석 3층집 --------------------------------------------------------

func hooded(x: float,y: float,w: float,h: float) -> void:
	const FRAME_TINT := "565d61"
	# 유리 안쪽에 반쯤 내린 누런 가리개
	patch("plain",Vector3(x-w*.5,y-h*.5,.108),Vector3(w,0,0),Vector3(0,h,0),Color("1f2425"),.4)
	blinds(x-w*.46,x-w*.03,y-h*.22,y+h*.47,.122,"8a8468")
	blinds(x+w*.04,x+w*.46,y+h*.10,y+h*.47,.122,"7c785f")
	frame(x,y,.142,w,h,[.5],FRAME_TINT,"steel",.036,[],true)
	# 비막이 챙과 받침
	solid("tin",x,y+h*.5+.17,.25,w+.34,.022,.32,FLASH,.004,Basis(Vector3.RIGHT,.16))
	solid("tin",x,y+h*.5+.13,.405,w+.34,.05,.014,FLASH,.003)
	for side: float in [-1.,1.]:
		solid("steel",x+side*(w*.5+.12),y+h*.5+.12,.22,.016,.05,.24,"4a5054",.003)

# 큰길 쪽 창(N264 H135, N254 H135). 검은 테에 어두운 유리, 위에 얇은 챙이 길게 나온다.
func road_window(x: float,y: float,w: float,h: float) -> void:
	const RIM := "2f363c"
	patch("plain",Vector3(x-w*.5,y-h*.5,.108),Vector3(w,0,0),Vector3(0,h,0),Color("1b2022"),.4)
	curtain(x+w*.03,x+w*.47,y-h*.47,y+h*.47,.118,"4a4c4a",.13,.008,x+y)
	frame(x,y,.142,w,h,[.5],RIM,"steel",.040,[],true)
	solid("tin",x,y+h*.5+.12,.205,w+.40,.020,.22,"3b454e",.004,Basis(Vector3.RIGHT,.14))
	solid("tin",x,y+h*.5+.095,.312,w+.40,.050,.014,"343d45",.003)

# 본통 쪽 앞면. N297 H000 사진의 칸 나눔을 따른다. 판 겉면은 벽에서 9 cm.
func tin_front(house: Dictionary,top: float,z: float) -> void:
	const PAINT := "706d63"
	const TRIM := "605d55"
	const DARK := "43342a"
	const F := .09
	const PITCH := .106
	const DEEP := .74
	var w := face(house,0,z)
	begin(2491)
	# 턱과 창 밑에서 흘러내린 때
	ledge(0.,.62,2.78,1.1,.35)
	ledge(3.42,w,2.66,.9,.3)
	ledge(1.2,3.1,4.14,.7,.28)
	ledge(0.,1.25,4.08,.8,.35)
	ledge(.5,3.7,top,2.4,.5)
	shade(0.,1.26,4.10,.45,.35)
	shade(.55,3.45,2.52,.30,.55)
	var bay := [1.16,3.06,4.20,5.72]
	pressed([0.,w,2.98,6.4],F,PAINT,[bay],PITCH)
	ribbed([0.,w,6.4,top],F,PAINT,[],PITCH,.010)
	pressed([0.,.55,-.16,2.98],F,PAINT,[],PITCH)
	pressed([3.49,w,-.16,2.98],F,PAINT,[],PITCH)
	# 살 사이로 뒤가 비치지 않게 셔터 뒤를 막는다.
	solid("plain",2.77,1.25,F-.075,1.34,2.62,.03,"1d1915",.002)
	# 모서리 덮개와 판이 겹치는 턱
	for x: float in [.012,w-.012]:
		solid("satin",x,(top-.16)*.5,F-.014,.030,top+.16,.050,TRIM,.004)
	solid("satin",.31,2.80,F+.012,.66,.030,.045,TRIM,.004)
	solid("satin",.64,2.885,F+.012,.030,.20,.045,TRIM,.004)
	solid("satin",2.10,2.985,F+.022,2.98,.034,.075,TRIM,.004)
	solid("satin",3.72,2.70,F+.012,.54,.030,.045,TRIM,.004)
	# 간판 띠. 앞으로 조금 나오고 글자는 두께가 있다.
	solid("satin",2.05,2.735,F+.018,3.02,.44,.085,"5e5a52",.005)
	solid("satin",2.05,2.522,F+.030,3.02,.020,.075,TRIM,.003)
	cut_letters("しおみ荷物預り",2.02,2.735,F+.072,.265,.034,"cfcabb",.05,.011)
	for i in 8:
		stud(Vector3(.62+i*.408,2.93,F+.062),.007,Color(TRIM))
	# 표 파는 기계가 놓이는 칸. 천장과 옆벽이 있고 뒤는 어두운 널이다.
	var gap := [.55,2.04,-.16,2.52]
	reveal("plain",gap,F,-DEEP,"38352f")
	boards([.55,2.04,-.16,2.52],-DEEP+.004,DARK,[],.24,.007,.2)
	# 칸 안쪽 옆벽의 널과 천장 가로대, 바닥
	for y: float in [.55,1.20,1.85]:
		solid("wood",.565,y,-DEEP*.5,.022,.09,DEEP-.04,"3a2b22",.003)
		solid("wood",2.025,y,-DEEP*.5,.022,.09,DEEP-.04,"3a2b22",.003)
	solid("wood",1.30,2.46,-DEEP*.5,1.47,.07,.08,"3a2b22",.004)
	solid("plain",1.30,-.10,-DEEP*.5+.02,1.48,.16,DEEP,"57534a",.004)
	solid("steel",1.30,2.44,.060,1.49,.05,.060,"3d3c39",.004)
	solid("wood",1.30,2.30,.030,1.49,.05,.030,"4a372c",.004)
	curtain(1.77,2.02,.05,2.20,-.06,"a08a1c",.085,.026,1.3)
	pipe([Vector3(.58,2.21,-.06),Vector3(2.02,2.21,-.06)],.007,"8d8e88")
	solid("plain",1.30,-.06,.06,1.49,.24,.12,"6a5f55",.006)
	# 철기둥과 셔터. 살은 곧다.
	for x: float in [2.075,3.455]:
		solid("steel",x,1.18,F-.010,.075,2.70,.085,"6c7177",.006)
		solid("steel",x,.02,F-.006,.11,.10,.10,"4b4d4f",.005)
	ledges.append([2.12,3.42,2.52,.75,.12])
	roller(2.135,1.265,-.02,2.52,F-.018,"8f8672","6a6f74",.001,.074,.52)
	ledges.pop_back()
	solid("tin",2.77,-.06,F-.02,1.32,.08,.09,"6b3d30",.006)
	# 바람막이 배관: 왼쪽 위에서 내려와 꺾여 모서리로 나간다.
	pipe([Vector3(.42,3.82,F+.03),Vector3(.42,2.66,F+.03),Vector3(.30,2.60,F+.03),Vector3(-.10,2.60,F+.03)],.009,"6a675c")
	pipe([Vector3(-.05,2.86,F+.045),Vector3(.60,2.86,F+.045)],.010,"3f3e3a")
	for y: float in [3.05,3.62]:
		clip(.42,y,F+.02,.013,"8b887f")
	solid("plain",.42,3.84,F+.03,.05,.06,.05,"77756d",.008)
	pipe([Vector3(.30,3.60,F+.03),Vector3(.30,3.42,F+.03)],.004,"25231f")
	# 낮게 튀어나온 하얀 마개
	solid("plain",3.72,.52,F+.006,.075,.095,.014,"c9c6ba",.004)
	pipe([Vector3(3.72,.53,F-.01),Vector3(3.72,.53,F+.075)],.028,"d6d3c8","plain",12)
	pipe([Vector3(3.72,.52,F+.045),Vector3(3.72,.46,F+.052)],.017,"c9c6ba","plain",10)
	# 오른쪽 모서리의 작은 상자와 전선
	solid("steel",w-.10,2.76,F+.05,.13,.26,.10,"66675f",.006)
	pipe([Vector3(w-.10,2.62,F+.03),Vector3(w-.10,2.30,F+.03),Vector3(w-.03,2.24,F+.03)],.009,"33322e")
	# 2층: 나무 창틀에 누런 무늬유리
	reveal("wood",bay,F,.020,"2f2720")
	matt_window(bay,F)
	# 밑이 좁아지는 나무 창살 돌출창
	lattice(.02,1.12,4.110,5.730,F,.46)
	# 위층 창
	hooded(2.75,8.85,1.10,.92)
	done("TinFront_")
	soil([["drip",1.55,4.10,F,.8,1.05,.5],["drip",2.62,4.10,F,.9,.8,.42],["drip",.45,4.04,F,.9,1.1,.42],
		["rust",.42,3.60,F,.16,.55,.5],["rust",.42,3.03,F,.15,.42,.5],["rust",3.10,4.12,F,.18,.7,.42],["rust",3.72,.46,F,.14,.40,.9]])
	hem([["foot",.0,.55,-.12,F,.62,.9],["foot",3.50,w,-.10,F,.62,.9],["cap",.0,w,top-.05,F,1.2,.7]])
	# 처마 밑 어두운 자리에서 셔터 윗단에 밴 그을음과 검붉은 녹
	for m: Array in [["stain",2.77,2.26,1.30,.62,1.,"241812"],["drip",2.45,2.42,.55,.85,.7,"1f1511"],["drip",3.10,2.42,.62,.95,.8,"26160f"],
			["stain",2.70,.12,1.25,.42,.7,"3a3328"],["stain",2.55,.92,.7,.5,.35,"3b352b"]]:
		marks.put(m[0],wall*Vector3(m[1],m[2],F),wall.basis.z,Vector2(m[3],m[4]),m[5],0.,Color(m[6]))
	trodden([[1.0,F+.45,1.1,.7,.45],[2.35,F+.35,.9,.55,.4],[3.1,F+.8,1.3,.8,.3]])

# 눌러 접은 좁은 골이 약 10 cm마다 선 함석판. 골과 판은 곧다. 사진에서 휘어 보이는 것은 360도 카메라의 이음매 오류다(사용자 확인).
func pressed(area: Array,z: float,tint: String,holes := [],pitch := .106) -> void:
	var paint := Color(tint)
	# [골에서 잰 거리, 깊이]: 골 바닥, 비탈, 살짝 솟은 턱, 넓은 판
	var line := [[0.,-.011],[.007,-.011],[.012,.0025],[.018,0.],[pitch*.55,.0015],[pitch-.004,0.],[pitch,-.011]]
	for c: Array in open_columns(area,holes):
		patch("plain",Vector3(c[0],c[2],z-.024),Vector3(c[1]-c[0],0,0),Vector3(0,c[3]-c[2],0),paint.darkened(.72),.8)
		var ys := [c[2]]
		while ys[-1]<c[3]-.001:
			ys.append(minf(c[3],ys[-1]+.90))
		for k in range(floori(c[0]/pitch)-1,ceili(c[1]/pitch)+1):
			var tone := 1.+.07*(fposmod(sin(floorf(k/6.)*12.9898)*43758.5453,1.)-.5)+.05*(fposmod(sin(k*7.31)*9173.,1.)-.5)
			var shown := Color(paint.r*tone,paint.g*tone,paint.b*tone)
			for m in line.size()-1:
				var hue := shown.darkened(.62) if m==0 else (shown.darkened(.40) if m==5 else (shown.lightened(.10) if m==2 else shown))
				for j in ys.size()-1:
					var p := []
					var n := []
					for at: Array in [[m,j],[m+1,j],[m+1,j+1],[m,j+1]]:
						var y: float = ys[at[1]]
						var x: float = k*pitch+float(line[at[0]][0])
						x = clampf(x,c[0],c[1])
						p.append(Vector3(x,y,z+float(line[at[0]][1])))
						var fold := (float(line[m+1][1])-float(line[m][1]))/maxf(.001,float(line[m+1][0])-float(line[m][0]))
						n.append(Vector3(-fold,0,1.).normalized())
					if p[1].x-p[0].x<.0004 and p[2].x-p[3].x<.0004:
						continue
					quad("satin",p,n,[Vector2(p[0].x,p[0].y),Vector2(p[1].x,p[1].y),Vector2(p[2].x,p[2].y),Vector2(p[3].x,p[3].y)],hue)
			if k%3==0:
				for y: float in [.42,1.30,2.20,3.12,3.92,4.80,5.68]:
					var x := (k+.5)*pitch
					var held: bool = y>c[2]+.03 and y<c[3]-.03 and x>c[0]+.02 and x<c[1]-.02
					if held:
						stud(Vector3(x,y,z),.0055,paint.darkened(.35),"satin")

# 미닫이 네 짝. 뒤에서 누런 천이 비치는 뿌연 유리라 무늬 없이 위쪽만 부옇게 밝다.
func matt_window(bay: Array,f: float) -> void:
	const TIMBER := "3a2a1f"
	var w: float = bay[1]-bay[0]
	var h: float = bay[3]-bay[2]
	var mid: float = bay[0]+w*.5
	for i in 4:
		var x: float = bay[0]+w*i*.25
		var z := .026 if i in [0,3] else .012
		for j in 12:
			var t := (j+.5)/12.
			var tone := Color("4a3c22").lerp(Color("86693a"),smoothstep(.30,1.,t)*(.30+.23*i))
			patch("plain",Vector3(x,bay[2]+h*j/12.,z),Vector3(w*.25,0,0),Vector3(0,h/12.,0),tone,.24)
	# 짝마다 테두리와 가는 살. 가운데 두 짝은 한 겹 뒤에 있다.
	for i in 2:
		var x0: float = bay[0]+w*.5*i
		for x: float in [x0+.022,x0+w*.5-.022]:
			solid("wood",x,bay[2]+h*.5,.052,.044,h,.034,TIMBER,.004)
		solid("wood",x0+w*.25,bay[2]+h*.5,.046,.022,h,.022,TIMBER,.003)
		for y: float in [bay[2]+.030,bay[3]-.030]:
			solid("wood",x0+w*.25,y,.052,w*.5,.055,.034,TIMBER,.004)
		solid("wood",x0+w*.25,bay[2]+h*.36,.044,w*.5,.018,.020,TIMBER,.003)
		solid("wood",x0+w*.25,bay[2]+h*.70,.044,w*.5,.018,.020,TIMBER,.003)
	solid("wood",mid,bay[2]+h*.5,.064,.060,h,.030,"3a271b",.004)
	# 함석을 접어 두른 겉틀과 물끊기
	for x: float in [bay[0]-.022,bay[1]+.022]:
		solid("tin",x,bay[2]+h*.5,f+.006,.050,h+.10,.050,"615e52",.004)
	solid("tin",mid,bay[3]+.030,f+.020,w+.16,.050,.075,"615e52",.004)
	solid("tin",mid,bay[2]-.018,f+.022,w+.14,.026,.085,"6d6a5c",.004)

# 앞과 양옆에 세로 살을 촘촘히 댄 돌출창. 아래 한 뼘은 안으로 기운다.
func lattice(x0: float,x1: float,y0: float,y1: float,z: float,out: float) -> void:
	const BAR := "54463c"
	# 안으로 기운 아래쪽은 볕을 등져 거의 검다.
	const UNDER := "1d1714"
	var w := x1-x0
	var low := y0+.13
	# 안쪽은 어두워 거의 안 보인다. 뒤판을 살 가까이 세워 틈으로 벽이 비치지 않게 한다.
	solid("wood",(x0+x1)*.5,(y0+y1)*.5,z+out*.45,w-.05,y1-y0-.02,.012,"15100e",.002)
	for k in 6:
		var y := lerpf(low,y1-.03,k/5.)
		solid("wood",(x0+x1)*.5,y,z+out-.026,w,.034,.030,BAR,.004)
		for x: float in [x0+.02,x1-.02]:
			solid("wood",x,y,z+out*.5,.030,.034,out-.02,BAR,.004)
	solid("wood",(x0+x1)*.5,y1+.03,z+out*.5+.03,w+.12,.045,out+.12,"33251d",.005)
	solid("wood",(x0+x1)*.5,y1+.07,z+out*.5+.03,w+.16,.012,out+.17,"5b5f5f",.002)
	var count := roundi(w/.054)
	for i in count+1:
		var tone := Color(BAR).lightened(.10*dice.randf()).darkened(.14*dice.randf()).to_html(false)
		var x := x0+.018+(w-.036)*i/count
		solid("wood",x,(low+y1)*.5,z+out,.026,y1-low+.03,.022,tone,.003)
		# 안으로 기운 아랫부분
		var a := Vector3(x,low,z+out)
		var c := Vector3(x,y0,z+out*.52)
		var tilt := Basis(Vector3.RIGHT,-atan2(a.z-c.z,a.y-c.y)*-1.)
		solid("wood",x,(a.y+c.y)*.5,(a.z+c.z)*.5,.026,a.distance_to(c),.022,UNDER,.003,tilt)
	for i in 6:
		var d := z+.03+(out-.05)*i/5.
		var stop := y0 if d<z+out*.52 else lerpf(y0,low,(d-z-out*.52)/(out*.48))
		for x: float in [x0+.004,x1-.004]:
			solid("wood",x,(stop+y1)*.5,d,.020,y1-stop,.028,BAR,.003)
	solid("wood",(x0+x1)*.5,y0+.01,z+out*.26,w+.02,.045,out*.54,"2a1e18",.004)

# --- 갈색 환전집(両替) ----------------------------------------------------

# N297 H000·H045 와 N290 H270 사진. 긴 타일 띠와 기둥, 짧은 널, 앞으로 나온 갈색 처마, 흰 관을 엮은 틀.
func exchange(house: Dictionary) -> void:
	const TILE := "b7a57c"
	const LAPS := "35281f"
	const EAVE := "66401f"
	const WHITE := "cfcabb"
	const F := .12
	for side: int in [1,0]:
		var w := face(house,side,3.35)
		begin(2492+side)
		var front := side==1
		var door := [.36,w-.44,-.36,2.36] if front else [.30,w-.10,-.36,2.30]
		var top := 5.55
		var hole := [1.02,2.42,3.30,4.36] if front else [1.42,2.72,3.42,4.50]
		ledge(0.,w,2.98,.75,.55)
		ledge(hole[0],hole[1],hole[2]-.08,.5,.75)
		ledge(0.,w,4.92,1.0,.5)
		shade(-.1,w+.1,4.90,1.15,.62)
		# 아래층 타일과 띠
		if front:
			# 기둥 앞은 벽에 붙고, 셔터 위 띠는 한 뼘 앞으로 나와 밑이 그늘진다.
			laid([-.03,door[0],-.36,2.44],F,TILE)
			laid([door[1],w+.03,-.36,2.44],F,TILE)
			for x: float in [door[0],door[1]]:
				patch("plain",Vector3(x,-.36,F if x<1. else F-.055),Vector3(0,0,-.055 if x<1. else .055),Vector3(0,2.80,0),Color(TILE).darkened(.35))
			laid([-.05,w+.05,2.44,3.02],F+.11,TILE)
			solid("plain",w*.5,2.425,F+.03,w+.10,.030,.17,"3c3225",.003)
			solid("plain",w*.5,3.030,F*.5+.05,w+.10,.024,F+.13,"8a7a58",.004)
			for x: float in [-.05,w+.05]:
				solid("plain",x,2.73,F+.035,.016,.58,.15,"6f6248",.003)
		else:
			plaster("border",[-.03,w+.03,-.36,2.36],.06,"bdb8aa",[door],.03)
			solid("tin",w*.5,2.72,.085,w+.06,.62,.05,"b7b1a0",.006)
			solid("tin",1.62,2.48,.17,w-.42,.30,.22,"c3bda9",.05)
		ledges.append([door[0],door[1],2.36,.40,.62])
		roller(door[0]+.05,door[1]-door[0]-.10,-.03,2.40 if front else 2.34,.082 if front else .075,"cdc5b2","99958a",.001)
		ledges.pop_back()
		solid("plain",(door[0]+door[1])*.5,-.20,.08,door[1]-door[0],.33,.12,"6f6a60",.006)
		# 위층: 한 자 남짓한 짧은 널이 줄마다 어긋난다.
		shingles([-.04,w+.04,3.0,5.0],.055,LAPS,[hole])
		for x: float in [.0,w]:
			solid("wood",x,3.98,.062,.055,1.98,.062,"3a2820",.005)
		if not front:
			solid("wood",w*.5,3.03,.10,w+.08,.07,.12,"33241d",.005)
		# 살 많은 어두운 창과 붉은 틀
		var c: float = (hole[0]+hole[1])*.5
		var wide: float = hole[1]-hole[0]
		var mid: float = (hole[2]+hole[3])*.5
		var high: float = hole[3]-hole[2]
		reveal("wood",hole,.07,.012,"2f211a")
		patch("plain",Vector3(hole[0],hole[2],.012),Vector3(wide,0,0),Vector3(0,high,0),Color("1d1c1a"),.3)
		# 안쪽에 비치는 화분 받침과 하얀 새 장식
		solid("wood",c,hole[2]+.10,.026,wide*.9,.022,.03,"4a3a2e",.003)
		for item: Array in [[-.42,.16,"9d6a4a"],[-.18,.11,"d8d4c6"],[.12,.19,"51604a"],[.40,.13,"b9a684"]]:
			solid("plain",c+item[0],hole[2]+.11+item[1]*.5,.030,.085,item[1],.02,item[2],.012)
		for i in 9:
			solid("wood",lerpf(hole[0]+.02,hole[1]-.02,i/8.),mid,.060,.042 if i in [0,4,8] else .018,high,.026,"2b1f19",.003)
		for i in 4:
			solid("wood",c,lerpf(hole[2]+.02,hole[3]-.02,i/3.),.062,wide,.042 if i in [0,3] else .018,.024,"2b1f19",.003)
		for x: float in [hole[0]-.03,hole[1]+.03]:
			solid("wood",x,mid,.085,.075,high+.12,.055,"6b2e22" if x>c or not front else "3a2820",.006)
		solid("wood",c,hole[3]+.04,.095,wide+.20,.075,.085,"3a2820",.006)
		if front:
			solid("wood",c,hole[2]-.045,.105,wide+.20,.07,.10,"3a2820",.006)
		else:
			# 배처럼 둥근 붉은 창턱
			solid("wood",c,hole[2]-.06,.17,wide+.26,.06,.26,"6b2e22",.012)
			solid("wood",c,hole[2]-.13,.15,wide+.12,.09,.20,"5f281e",.03)
			solid("wood",c,hole[2]-.20,.12,wide-.10,.06,.14,"54231b",.02)
		# 앞으로 나온 처마 판. 옆면은 골목 지붕(Arcade.gd)이 벽에 바로 붙는다.
		if front:
			solid("steel",w*.5,5.22,.36,w+.34,.66,.05,EAVE,.006)
			solid("wood",w*.5,4.885,.20,w+.30,.030,.36,"2b1d17",.004)
			solid("wood",w*.5,5.57,.22,w+.40,.05,.40,"4a2b21",.006)
			for x: float in [w*.33,w*.67]:
				solid("wood",x,5.22,.387,.010,.64,.004,"2f1b14",.001)
			for x: float in [-.15,w+.15]:
				solid("wood",x,5.22,.19,.05,.66,.34,EAVE,.006)
		# 흰 칠이 벗겨진 관 틀. 앞 난간은 타일 띠 끝에 발을 두고 벽 쪽으로 누웠다(N297 H045 와 N290 H315 에서 반대로 기울어 보인다).
		var low := 2.44 if front else 2.92
		var high_rail := 3.98
		var near := .58 if front else .16
		var far := .20 if front else .30
		var rise := 5.46
		pipe([Vector3(-.10,low,near),Vector3(w+.10,low,near)],.017,WHITE,"steel",8)
		pipe([Vector3(-.10,high_rail,far),Vector3(w+.10,high_rail,far)],.020,WHITE,"steel",8)
		pipe([Vector3(-.10,lerpf(low,high_rail,.52),lerpf(near,far,.52)),Vector3(w+.10,lerpf(low,high_rail,.52),lerpf(near,far,.52))],.013,WHITE,"steel",8)
		var count := 5 if front else 4
		for i in count:
			var x := lerpf(-.08,w+.08,float(i)/(count-1))
			if front:
				pipe([Vector3(x+.03,low,near),Vector3(x-.02,high_rail,far)],.014,WHITE,"steel",8)
			else:
				pipe([Vector3(x+.05,low,near),Vector3(x-.03,high_rail,far)],.016,WHITE,"steel",8)
		# 처마까지 올라가는 가늘고 녹슨 관
		if front:
			for i in 4:
				var x := lerpf(.10,w+.10,i/3.)
				pipe([Vector3(x,low+.60,.44),Vector3(x,rise,.415)],.011,"94705a","tin",7)
			pipe([Vector3(.05,4.62,.42),Vector3(w+.10,4.62,.42)],.010,"94705a","tin",7)
		else:
			# 골목 지붕이 처마 밑에 붙어, 옆면은 모퉁이에 한 줄만 선다(N297 H045).
			pipe([Vector3(w-.02,low+.06,near+.02),Vector3(w-.02,4.75,.40)],.020,"7a4a35","tin",7)
		for x: float in [.10,w*.5,w-.05]:
			pipe([Vector3(x,high_rail,far),Vector3(x,high_rail+.02,.06)],.010,"8d8778","steel",6)
			pipe([Vector3(x,low,near),Vector3(x,low+.02,.06)],.010,"8d8778","steel",6)
		if front:
			# 벽을 타는 전선과 문패 자리
			pipe([Vector3(.06,2.30,F+.02),Vector3(.10,1.60,F+.02),Vector3(.08,.40,F+.02)],.008,"3b3631")
			for y: float in [.7,1.4,2.1]:
				clip(.09,y,F,.008,"77736a")
			glazing(w)
			solid("plain",w-.22,1.55,F+.012,.13,.19,.022,"d3cebf",.004)
			solid("plain",w-.22,1.57,F+.026,.09,.08,.004,"8c5046",.001)
		else:
			solid("wood",.15,1.10,.10,.22,2.5,.10,"24201d",.006)
			solid("steel",.17,1.98,.20,.24,.42,.13,"bcb8ab",.008)
			pipe([Vector3(.17,2.18,.18),Vector3(.17,2.80,.18),Vector3(.30,2.86,.12)],.012,"4c4a44")
		done("Exchange%d_"%side)
		if front:
			# 처마 판에 구름처럼 번진 녹
			for i in 16:
				var t := (i*.381)-floorf(i*.381)
				marks.put("stain",wall*Vector3(lerpf(-.1,w+.1,t),5.04+.36*absf(sin(i*2.1)),.392),wall.basis.z,Vector2(.9+.5*absf(sin(i*1.3)),.42),.30,i*1.7,Color(["4a2816","22130d","3d2112"][i%3]))
			soil([["rust",.10,2.42,F,.13,.50,.8],["rust",w-.05,2.42,F,.13,.45,.8],["rust",w*.5,2.98,F,.14,.40,.7],["drip",w*.72,2.98,F,.7,.55,.7],
				["drip",.55,2.98,F,.6,.5,.6],["paper",.20,1.72,F,.22,.26,.8]])
			hem([["foot",.0,.34,-.16,F,.55,1.],["foot",w-.42,w,-.16,F,.55,1.]])
		else:
			# 말아 올린 통 밑에서 셔터로 번진 녹물과 살마다 앉은 때(N290 H270)
			var left: float = door[0]+.08
			var right: float = door[1]-.08
			hem([["cap",left,right,2.33,.090,.30,1.2],["foot",left,right,-.02,.090,.50,1.2]])
			soil([["rust",left+.18,2.33,.092,.42,.36,1.5],["rust",left+.50,2.33,.092,.35,.26,1.2],["stain",left+.30,2.24,.092,.60,.20,1.0],
				["rust",lerpf(left,right,.48),2.33,.092,.18,.20,.9],["rust",lerpf(left,right,.72),2.33,.092,.26,.30,1.],["rust",right-.15,2.33,.092,.30,.42,1.2]])
			# 감아 둔 통 바로 밑, 물이 늘 맺히는 윗살 몇 장은 붉게 삭았다.
			for i in 13:
				var t := (i+.5)/13.
				soil([["rust",lerpf(left,right,t),2.36,.093,.30,.10+.09*absf(sin(i*1.7)),2.2],["stain",lerpf(left,right,t),2.33,.093,.26,.09,1.1]])
			for i in 16:
				var t := (i+.5)/16.
				soil([["drip",lerpf(left,right,t),2.10-.12*(i*5%7),.092,.34,.55+.3*absf(sin(i*2.3)),.14]])
				if i%2==0:
					soil([["rust",lerpf(left,right,t),1.9-.22*(i*3%8),.092,.12,.14,1.1]])
			# 윗살에 넓게 번진 누런 갈색 녹. 흘림 자국만으로는 검게 보여 얼룩을 한 겹 깐다.
			for item: Array in [[.02,2.30,.55,.34,1.1],[.10,2.16,.42,.22,.8],[.22,2.31,.50,.20,.9],[.36,2.32,.40,.16,.7],[.50,2.31,.45,.18,.8],[.66,2.32,.40,.15,.7],[.80,2.30,.50,.24,.9],[.96,2.28,.42,.34,1.]]:
				marks.put("stain",wall*Vector3(lerpf(left+.1,right-.1,item[0]),item[1],.093),wall.basis.z,Vector2(item[2],item[3]),item[4],0.,Color("7a4522"))
			for i in 11:
				marks.put("stain",wall*Vector3(lerpf(left,right,(i+.5)/11.),1.95-.13*(i*5%9),.0925),wall.basis.z,Vector2(.38,.07),.55,0.,Color("4c3a2a"))
			for i in 7:
				soil([["rust",lerpf(1.62-(w-.42)*.5+.1,1.62+(w-.42)*.5-.1,i/6.),2.60,.326,.22,.20,.9]])
			soil([["rust",w*.45,2.99,.12,.16,.45,.8],["rust",w-.2,2.99,.12,.15,.40,.8],["drip",w*.7,2.99,.12,.8,.55,.7]])

# 처마와 아케이드 지붕 사이를 막은 붉은 쇠살의 뿌연 유리. 옆 골목의 골판 벽(Arcade.gd)과 위아래 줄이 이어진다.
func glazing(w: float) -> void:
	const RED := "4a2b28"
	var low := Vector3(0,5.58,.34)
	var high := Vector3(0,6.38,.42)
	var tilt := Basis(Vector3.RIGHT,atan2(high.z-low.z,high.y-low.y))
	var c := (low+high)*.5
	var sheet := QuadMesh.new()
	sheet.size = Vector2(w+.3,low.distance_to(high))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(.80,.82,.84,.86)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = true
	mat.emission = Color(.80,.85,.92)
	mat.emission_energy_multiplier = .28
	mat.roughness = .4
	sheet.material = mat
	var node := MeshInstance3D.new()
	node.name = "MouthGlazing"
	node.mesh = sheet
	node.transform = wall*Transform3D(tilt,Vector3(w*.5,c.y,c.z))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	for i in 5:
		solid("tin",lerpf(-.12,w+.12,i/4.),c.y,c.z,.075,low.distance_to(high),.07,RED,.004,tilt)
		if i<4:
			solid("steel",lerpf(-.12,w+.12,(i+.5)/4.),c.y,c.z,.022,low.distance_to(high),.03,"6d6a6a",.003,tilt)
	for t: float in [.05,.58,.95]:
		var q := low.lerp(high,t)
		solid("tin",w*.5,q.y,q.z+.01,w+.3,.07,.07,RED,.004,tilt)

# 줄눈을 위아래로 맞춰 쌓은 가는 긴 타일. 장마다 색이 다르고 어두운 줄눈이 깊다.
func laid(area: Array,z: float,tint: String) -> void:
	const LONG := .205
	const TALL := .052
	const GAP := .009
	var base := Color(tint)
	patch("plain",Vector3(area[0],area[2],z-.007),Vector3(area[1]-area[0],0,0),Vector3(0,area[3]-area[2],0),base.darkened(.70),.5)
	var across := maxi(1,roundi((area[1]-area[0])/LONG))
	var wide: float = (area[1]-area[0])/across
	var y: float = area[2]+GAP*.5
	while y<area[3]-.012:
		var stop := minf(area[3]-GAP*.5,y+TALL-GAP)
		for i in across:
			var x: float = area[0]+wide*i+GAP*.4
			var tone := 1.+.20*(dice.randf()-.5)
			var shown := Color(base.r*tone,base.g*tone*(1.+.04*(dice.randf()-.5)),base.b*tone*(1.+.14*(dice.randf()-.5)))
			var lift := z+dice.randf_range(-.0012,.0012)
			var u := Vector3(wide-GAP*.8,0,0)
			patch("plain",Vector3(x,y,lift),u,Vector3(0,stop-y,0),shown,1.)
			patch("plain",Vector3(x,stop,lift),u,Vector3(0,0,-.007),shown.darkened(.10),1.)
			patch("plain",Vector3(x+u.x,y,lift),Vector3(0,0,-.007),Vector3(0,stop-y,0),shown.darkened(.35),1.)
		y += TALL

# 길이가 한 자쯤 되는 널을 벽돌처럼 어긋나게 붙인 벽
func shingles(area: Array,z: float,tint: String,holes := []) -> void:
	const HIGH := .105
	const LONG := .46
	var base := Color(tint)
	for i in ceili((area[3]-area[2])/HIGH):
		var y0: float = area[2]+i*HIGH
		var y1 := minf(area[3],y0+HIGH)
		var x: float = area[0]-LONG*fposmod(i*.381,1.)
		while x<area[1]:
			var a := maxf(area[0],x)
			# 널마다 폭이 다르다(N290 H270).
			var long := LONG*dice.randf_range(.55,1.15)
			var c := minf(area[1],x+long)
			x += long
			if c-a<.01:
				continue
			var parts := [[a,c]]
			for hole: Array in holes:
				if y1<=hole[2]+.02 or y0>=hole[3]-.02:
					continue
				if c<=hole[0] or a>=hole[1]:
					continue
				parts = []
				if a<hole[0]:
					parts.append([a,hole[0]])
				if c>hole[1]:
					parts.append([hole[1],c])
			for p: Array in parts:
				if p[1]-p[0]<.012:
					continue
				# 볕에 바랜 널과 젖어 검은 널이 섞여 한 장씩 갈려 보인다(N290 H270).
				var tone := 1.+.19*(dice.randf()*2.-1.)
				var shown := Color(base.r*tone,base.g*tone,base.b*tone).lerp(Color("85796d"),.28 if dice.randf()<.14 else 0.)
				var seed := dice.randf()
				var lift := z+dice.randf_range(0.,.004)
				var u := Vector3(p[1]-p[0]-.005,0,0)
				patch("wood",Vector3(p[0],y0,lift+.020),u,Vector3(0,y1-y0+.004,-.016),shown,.5,seed)
				patch("wood",Vector3(p[0],y0,lift-.004),u,Vector3(0,0,.024),shown.darkened(.70),.5,seed)
				patch("wood",Vector3(p[0]+u.x,y0,lift+.020),Vector3(0,0,-.024),Vector3(0,y1-y0,0),shown.darkened(.5),1.,seed)
	# 틈 뒤로 비치는 어두운 바탕
	for c: Array in open_columns(area,holes):
		patch("wood",Vector3(c[0],c[2],z-.002),Vector3(c[1]-c[0],0,0),Vector3(0,c[3]-c[2],0),base.darkened(.7),1.)

func tin_tower(house: Dictionary) -> void:
	const TOP := 11.0
	const Z := 3.2
	tin_front(house,TOP,Z)
	# 도로 쪽. 골함석이 땅까지 내려온다(N268 H090·H135).
	var w := face(house,1,Z)
	begin(2494)
	ledge(0.,w,TOP,2.6,.6)
	ledge(w-1.5,w-.4,4.80,1.4,.75)
	ledge(w-1.5,w-.4,8.10,1.4,.75)
	ribbed([-.09,w+.03,-.45,TOP],.10,ROAD)
	solid("tin",-.075,(TOP-.45)*.5,.085,.04,TOP+.45,.05,FLASH,.004)
	solid("tin",w*.5,2.72,.112,w+.10,.028,.022,FLASH,.003)
	for y: float in [1.12,2.10]:
		b(w-.62,y,.105,.72,.02,.02,FLASH)
	for x: float in [w-.98,w-.26]:
		b(x,.98,.105,.018,2.24,.02,FLASH)
	b(w-.36,1.06,.13,.05,.16,.05,"8a9094")
	b(.42,.62,.13,.14,.10,.07,"c3c6c4")
	for y: float in [5.45,8.75]:
		road_window(w-.98,y,1.04,1.24 if y>7. else 1.10)
	bar(Vector3(.05,4.05,.09),Vector3(w,4.05,.09),.035,FLASH)
	done("TinRoad_")
	soil([["rust",w-1.45,4.62,.10,.18,.8,.9],["rust",w-.52,4.62,.10,.18,.6,.9],
		["rust",w*.35,2.70,.10,.20,.6,.7]])
	hem([["foot",0.,w,-.10,.10,.75,1.],["moss",.2,w-.3,-.10,.10,.32,.6],["cap",0.,w,TOP-.05,.10,.5,.25]])
	w = face(house,2,Z)
	begin(2495)
	ledge(0.,w,TOP,2.6,.6)
	ledge(w*.5-.6,w*.5+.6,5.35,1.4,.75)
	ledge(w*.5-.6,w*.5+.6,8.55,1.4,.75)
	ribbed([-.09,w+.03,-.45,TOP],.10,ROAD)
	solid("tin",-.075,(TOP-.45)*.5,.085,.04,TOP+.45,.05,FLASH,.004)
	solid("tin",w*.5,2.72,.112,w+.08,.028,.022,FLASH,.003)
	bar(Vector3(0,4.05,.13),Vector3(w,4.02,.13),.045,FLASH)
	bar(Vector3(.12,3.86,.12),Vector3(w,3.90,.12),.022,"2f3336")
	# 배관과 포개 둔 검은 상자
	pipe([Vector3(w*.46,-.10,.13),Vector3(w*.46,3.80,.13)],.016,"77828a")
	for y: float in [.55,1.75,2.95]:
		clip(w*.46,y,.115,.016,"5b6468")
	solid("plain",w*.46,3.84,.13,.09,.11,.07,"6d777c",.008)
	for i in 7:
		b(w*.26,.06+i*.075,.34,.62,.062,.40,"24282b")
		b(w*.26,.06+i*.075,.545,.50,.022,.012,"15181a")
	b(.62,1.62,.112,.40,.16,.012,"d2c7a8")
	paint("霧屋倉庫",.62,1.62,.122,.080,"3b3a36")
	for y: float in [5.75,8.95]:
		road_window(w*.5,y,1.46,1.02 if y>7. else .66)
	done("TinNorth_")
	soil([["rust",w*.5-.5,5.35,.10,.2,.8,.9],
		["rust",w*.24,2.70,.10,.2,.55,.7]])
	hem([["foot",0.,w,.0,.10,.75,1.],["moss",.1,w-.1,.0,.10,.34,.7],["cap",0.,w,TOP-.05,.10,.5,.25]])
	w = face(house,3,Z)
	b(w*.5,(TOP+2.6)*.5,.03,w+.06,TOP-2.6,.06,TIN)
	close("TinEast_")
	# 지붕 바닥과 비어 있는 철틀
	var tip: Array[Vector3] = []
	for i in 4:
		tip.append(Vector3(house.poly[i][0],Z+TOP,-float(house.poly[i][1])))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in [0,1,2,0,2,3]:
		tool.set_normal(Vector3.UP)
		tool.add_vertex(tip[k])
	var node := MeshInstance3D.new()
	node.name = "TinRoof"
	node.mesh = tool.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("6b6f6e")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	add_child(node)
	wall = Transform3D.IDENTITY
	var up := Vector3.UP*1.55
	# 계단 쪽 모서리에는 벽이 옥상 위로 한 폭 더 올라간다(N264 H135, N254 H135).
	var corner_to := tip[2].lerp(tip[3],.0)
	var inner_to := tip[3].lerp(tip[2],.30)
	var panel := tip[3].direction_to(corner_to)
	var mid := (tip[3]+inner_to)*.5+up*.5
	piece(mid,Vector3(.10,1.60,tip[3].distance_to(inner_to)),"4b5661",Basis.looking_at(panel))
	for i in 4:
		var p := tip[i]
		var q := tip[(i+1)%4]
		span(p,p+up,.07,.07,"77828a")
		span(p+up,q+up,.07,.07,"77828a")
		span(p+up*.5,q+up*.5,.04,.04,"77828a")
		span(p+Vector3.UP*.04,q+Vector3.UP*.04,.14,.10,FLASH)
		for k in range(1,5):
			var m := p.lerp(q,k/5.)
			span(m,m+up,.04,.04,"77828a")
	for k in range(1,6):
		span(tip[0].lerp(tip[1],k/6.)+up,tip[3].lerp(tip[2],k/6.)+up,.045,.045,"77828a")
	for k in range(1,5):
		span(tip[1].lerp(tip[2],k/5.)+up,tip[0].lerp(tip[3],k/5.)+up,.04,.04,"77828a")
	close("TinFrame_")

# --- 남쪽: 갈색 널벽집, 모르타르집, 세로 살 가림벽 --------------------------

# N297 H135·H180 과 N290 H225 사진. 왼쪽이 널벽집(はなむら洋裁), 오른쪽이 모르타르집이다.
func south_row(house: Dictionary) -> void:
	const TOP := 8.30
	const F := .12
	var w := face(house,2,3.08)
	var m := 3.0
	begin(2559)
	sewing(m,TOP,F)
	done("Sewing_")
	soil([["rust",.34,2.28,.063,.12,.42,.7],["rust",1.14,2.27,.063,.13,.12,.7],["drip",1.1,4.34,F,1.0,.65,.7],["drip",2.2,4.34,F,.9,.6,.6],
		["paper",.32,1.46,.063,.26,.30,.8],["paper",2.84,1.62,.063,.18,.24,.7]])
	hem([["foot",.04,.60,-.05,.063,.55,1.],["foot",2.74,2.96,-.05,.063,.55,1.]])
	begin(2560)
	ramen(m,w,TOP,F)
	done("Ramen_")
	soil([["crack",6.80,5.10,F,1.0,1.3,.8],["crack",3.55,6.38,F,.8,.6,.7],["crack",5.75,6.35,F,.9,.7,.6],["drip",3.45,4.50,F,.5,.30,.45],
		["drip",6.40,4.50,F,.6,1.0,.4],["drip",6.90,5.60,F,.6,1.3,.4],["rust",7.02,4.60,F,.15,.6,.8]])
	hem([["cap",m+.05,w,TOP-.06,F,.55,.45],["foot",7.28,w,-.05,F,.5,1.]])
	trodden([[m+1.0,F+.5,1.2,.75,.45],[m+2.3,F+.45,1.0,.6,.4],[m+3.2,F+1.0,1.4,.9,.3]])

func sewing(m: float,top: float,f: float) -> void:
	const BOARD_TINT := "6b5040"
	const CREAM := "d0bd96"
	var hole := [.40,2.76,4.44,5.66]
	ledge(hole[0],hole[1],4.36,.75,.8)
	ledge(.5,2.6,5.86,.25,.5)
	ledge(0.,m,3.60,.55,.45)
	ledge(0.,m,2.66,.55,.55)
	shade(0.,m,top,.5,.35)
	shade(0.,m,2.66,.30,.45)
	boards([0.,m,3.64,top],f-.018,BOARD_TINT,[hole],.176,.016,.09)
	for x: float in [.022,m-.022]:
		solid("wood",x,5.2,f+.006,.045,top-3.64,.040,"62432f",.004)
	# 네 짝 알루미늄 창과 누렇게 바랜 천
	reveal("wood",hole,f,.030,"3a2720")
	for i in 4:
		var a := lerpf(hole[0],hole[1],i/4.)
		slack(a,lerpf(hole[0],hole[1],(i+1)/4.),hole[2],hole[3],.046,["a4966a","aa9c70","9f9165","ad9f72"][i],i*1.7)
	var before := glass_own.size()
	frame(1.58,5.05,.108,2.36,1.22,[.25,.5,.75],"8f8c80","bare",.026,[],false)
	dull(before)
	# 창 둘레는 널을 자른 자리라 어두운 틈이 남는다.
	solid("wood",1.58,4.405,f+.004,2.44,.030,.050,"4b3328",.004)
	solid("tin",1.58,5.74,f+.05,2.60,.022,.16,"5e4a40",.004)
	# 바랜 자주색 간판. 금박 글자가 군데군데 벗겨졌다.
	board_sign(1.52,6.19,f+.045,2.36,.70,.040,"66323c","4e252d")
	block("はなむら洋裁",1.56,6.20,f+.071,.30,"ab935a",3)
	paint("仕立て　直し　承ります",1.30,6.45,f+.071,.095,"96805a")
	paint("教室　火・木・土",1.92,5.94,f+.071,.085,"96805a")
	for i in 26:
		solid("plain",dice.randf_range(.5,2.55),dice.randf_range(5.92,6.44),f+.0665,dice.randf_range(.02,.11),dice.randf_range(.004,.020),.012,["5d2b34","6a3a40","55262f"][i%3],.002)
	for x: float in [.45,2.60]:
		for y: float in [5.90,6.48]:
			stud(Vector3(x,y,f+.066),.008,Color("8b8172"))
	# 1층과 2층 사이의 물결 함석
	wavy([0.,m,2.74,3.62],f-.018,"c9c7bd",.044,.0065)
	solid("tin",m*.5,3.63,f+.014,m,.034,.055,"6b5247",.004)
	solid("wood",m*.5,2.70,f+.024,m+.02,.075,.10,"c0ad83",.006)
	# 아래층: 크림색 세로 널, 나무 문, 어두운 셔터
	var door := [.66,1.42,-.14,2.10]
	var shut := [1.62,2.70,-.14,2.42]
	upright([0.,m,-.16,2.66],.055,CREAM,[door,shut],.30,"plain")
	for x: float in [.03,m-.03]:
		solid("wood",x,1.26,.075,.07,2.84,.075,"bba87f",.006)
	# 환기구 둘
	for item: Array in [[.34,2.40,.22,.16],[1.14,2.42,.30,.24]]:
		solid("steel",item[0],item[1],.082,item[2]+.04,item[3]+.04,.030,"8b7d60",.004)
		solid("plain",item[0],item[1],.092,item[2],item[3],.014,"2a241c",.002)
		for i in 6:
			solid("steel",item[0],item[1]-item[3]*.5+item[3]*(i+.5)/6.,.103,item[2],.012,.012,"8b7d60",.002,Basis(Vector3.RIGHT,.6))
	# 유리를 끼운 나무 문
	var c := 1.04
	solid("wood",c,2.13,.085,.90,.075,.09,"6d4a2f",.006)
	for x: float in [.64,1.44]:
		solid("wood",x,.98,.085,.065,2.24,.09,"6d4a2f",.006)
	solid("wood",c,.50,.052,.73,1.16,.030,"a06b3a",.004)
	for x: float in [.735,1.345]:
		solid("wood",x,1.58,.052,.12,1.02,.034,"a06b3a",.004)
	solid("wood",c,2.045,.052,.73,.10,.034,"a06b3a",.004)
	solid("wood",c,1.09,.056,.73,.09,.036,"94602f",.004)
	patch("cloth",Vector3(.79,1.13,.022),Vector3(.50,0,0),Vector3(0,.87,0),Color("2f2c26"),.3)
	curtain(.79,1.29,1.13,1.72,.030,"cbbf9f",.09,.007,.4)
	pane(c,1.56,.048,.50,.87)
	pipe([Vector3(1.335,.94,.070),Vector3(1.335,.95,.118),Vector3(1.335,1.16,.118),Vector3(1.335,1.17,.070)],.009,"a58d56","bare",8)
	solid("plain",c,1.36,.055,.24,.16,.004,"e2dccb",.001)
	paint("本日休み",c,1.36,.060,.052,"7a3a30")
	solid("plain",c,-.02,.12,.86,.09,.16,"857f72",.008)
	ledges.append([1.6,2.7,2.42,.5,.8])
	roller(1.66,1.00,-.02,2.40,.070,"85837a","6c6a62",.001)
	ledges.pop_back()
	solid("steel",2.16,2.50,.13,1.18,.17,.16,"7b776b",.014)
	pipe([Vector3(m,.0,f+.05),Vector3(m,top,f+.05)],.034,"7a705c")
	for i in 5:
		clip(m,.5+i*1.35,f+.02,.034,"655d4d")

# 세로로 세운 좁은 널
func upright(area: Array,z: float,tint: String,holes := [],pitch := .125,skin := "wood") -> void:
	var base := Color(tint)
	for c: Array in open_columns(area,holes):
		patch("wood",Vector3(c[0],c[2],z-.006),Vector3(c[1]-c[0],0,0),Vector3(0,c[3]-c[2],0),base.darkened(.7),.6)
		for k in range(floori(c[0]/pitch),ceili(c[1]/pitch)):
			var a := maxf(c[0],k*pitch)
			var e := minf(c[1],(k+1)*pitch)-.006
			if e-a<.01:
				continue
			var tone := 1.+.14*(fposmod(sin(k*12.9898)*43758.5453,1.)-.5)
			var shown := Color(base.r*tone,base.g*tone,base.b*tone)
			solid(skin,(a+e)*.5,(c[2]+c[3])*.5,z,e-a,c[3]-c[2],.012,shown.to_html(false),.003)

func ramen(x0: float,x1: float,top: float,f: float) -> void:
	const WALL := "bfa678"
	const WHITE := "d9d8d2"
	const BLACK := "3b3733"
	var hole := [3.18,6.18,4.56,6.00]
	ledge(hole[0],hole[1],4.50,.7,.7)
	ledge(x0,x1,top,1.0,.55)
	ledge(6.3,7.1,5.70,1.6,.7)
	ledge(x0,x1,2.60,.8,.5)
	shade(x0,x1,top,.6,.35)
	plaster("mortar",[x0+.04,x1,2.52,top],f,WALL,[hole],.09)
	# 미장 이음매와 실금
	for x: float in [4.46,6.34]:
		solid("plain",x,(6.03+top)*.5 if x<6.2 else (2.6+top)*.5,f+.0005,.007,top-6.03 if x<6.2 else top-2.6,.003,"5d4f38",.0005)
	solid("plain",(x0+x1)*.5,6.30,f+.0005,x1-x0,.006,.003,"6b5b42",.0005)
	crack(Vector2(6.42,5.55),Vector2(7.05,4.30),f+.0015)
	crack(Vector2(3.62,6.72),Vector2(3.46,6.05),f+.0015)
	crack(Vector2(5.60,6.05),Vector2(5.95,6.62),f+.0015)
	# 흰 알루미늄 창과 노란 블라인드
	blinds(hole[0],hole[1],hole[2],hole[3],.050,"c9ab45")
	solid("plain",4.62,4.98,.066,1.50,.022,.006,"f1ead0",.002)
	var before := glass_own.size()
	frame(4.68,5.28,.112,2.92,1.36,[.18,.80],WHITE,"steel",.052,[],true)
	dull(before)
	for item: Array in [[3.30,5.78,.15,.14,"b8342a"],[3.31,5.62,.11,.13,"d9d3c4"],[6.00,4.80,.14,.12,"b8342a"]]:
		solid("plain",item[0],item[1],.128,item[2],item[3],.003,item[4],.0005)
	solid("plain",3.31,5.62,.130,.06,.06,.003,"c2523c",.0005)
	pipe([Vector3(7.02,2.66,f+.03),Vector3(7.02,5.2,f+.03),Vector3(6.92,5.32,f+.03),Vector3(6.72,5.32,f+.03)],.010,"4a443a")
	# 음악다방 간판: 짙은 갈색 천을 씌운 판
	board_sign(4.76,4.03,f+.085,3.30,.86,.13,"423b35","5a5048","plain")
	music_mark(3.38,4.05,f+.155)
	block("坂のうた",4.62,4.02,f+.156,.40,"d2cdc1",9)
	paint("音楽喫茶　レコードと珈琲",4.60,3.72,f+.156,.105,"b9b0a0")
	block("２Ｆ",6.08,4.26,f+.156,.15,"c9c1b1",3)
	paint("昼一時より\n月曜休",6.02,3.95,f+.156,.095,"b9b0a0")
	# 라멘집 간판: 살짝 우는 검은 천, 붓글씨, 붉은 네모
	banner_cloth(3.06,6.60,2.64,3.50,f+.10,BLACK)
	solid("steel",4.83,3.515,f+.07,3.58,.035,.11,"55524c",.004)
	solid("steel",4.83,2.625,f+.07,3.58,.035,.11,"55524c",.004)
	block("中華そば",3.98,3.09,f+.126,.42,"cfcabf",12)
	block("満天丸",5.98,3.09,f+.126,.36,"cfcabf",11)
	for item: Array in [[5.06,3.43,.46,.022],[5.06,2.73,.46,.022],[4.84,3.08,.022,.70],[5.28,3.08,.022,.70]]:
		solid("plain",item[0],item[1],f+.124,item[2],item[3],.004,"b5352a",.001)
	block("汐\n見",5.06,3.08,f+.126,.27,"c23b2e",6)
	# 옆 칸의 작은 빛바랜 간판
	board_sign(6.99,3.06,f+.07,.70,.74,.10,"a39478","77694f")
	block("貸し稽古場",6.99,3.12,f+.128,.115,"4a4038",3)
	paint("お問合せは２階へ",6.99,2.90,f+.128,.062,"5b5046")
	plaster("mortar",[x0+.04,3.16,-.16,2.56],f,WALL)
	# 문간: 붉은 안벽, 나무 미닫이, 짧은 천
	shade(x0,x1,2.60,.55,.60)
	var gap := [3.16,6.34,-.16,2.56]
	reveal("wood",gap,f,.010,"5a2a20")
	room(gap[0],gap[1],-.10,gap[3],.018)
	# 유리문으로 새어 나온 불빛이 문 앞 바닥에 떨어진다.
	var spill := OmniLight3D.new()
	spill.position = wall*Vector3(4.75,1.25,.62)
	spill.light_color = Color("ffb56a")
	spill.light_energy = .55
	spill.omni_range = 3.2
	spill.omni_attenuation = 1.3
	spill.distance_fade_enabled = true
	spill.distance_fade_begin = 30.
	spill.distance_fade_length = 10.
	add_child(spill)
	for i in 4:
		var x := 3.56+i*.79
		var z := .060 if i%2 else .036
		solid("wood",x,.24,z,.74,.76,.024,"5c3b28",.004)
		for px: float in [x-.365,x+.365]:
			solid("wood",px,.98,z+.004,.055,2.20,.030,"6b4630",.004)
		for y: float in [.62,1.22,1.86,2.05]:
			solid("wood",x,y,z+.003,.70,.045 if y<1. or y>1.8 else .020,.024,"6b4630",.003)
		pane(x,1.24,z+.002,.68,1.22)
	solid("wood",4.75,2.12,.075,3.18,.07,.09,"57382a",.005)
	solid("wood",4.75,-.03,.085,3.18,.07,.12,"4a3428",.005)
	for x: float in [3.17,6.33]:
		solid("wood",x,1.20,.085,.075,2.72,.10,"57382a",.006)
	pipe([Vector3(3.24,2.47,.17),Vector3(6.26,2.47,.17)],.013,"8a6b4a","wood")
	for i in 6:
		# 양옆 붉은 그림판(MouthGoods.gd) 앞을 지나는 짧은 천
		curtain(3.30+i*.49,3.30+i*.49+.475,1.98,2.49,.17,"8e2a22",.24,.010,i*2.1)
	for i in 3:
		paint(["満","天","丸"][i],4.03+i*.98-.0,2.23,.186,.27,"ece6d8")
	# 오른쪽 좁은 셔터
	plaster("mortar",[6.34,x1,-.16,2.56],f,WALL,[[6.42,7.28,-.16,2.40]],.05)
	ledges.append([6.4,7.3,2.4,.6,.85])
	roller(6.47,.76,-.02,2.40,f-.050,"8d7b5e","6d6250",.001)
	ledges.pop_back()
	solid("tin",(x0+x1)*.5,top-.02,f+.05,x1-x0+.05,.06,.18,"5f584b",.005)
	pipe([Vector3(x1-.04,.0,f+.05),Vector3(x1-.04,top,f+.05)],.036,"8a7f69")
	for i in 5:
		clip(x1-.04,.6+i*1.4,f+.02,.036,"6d6453")
	# 모서리를 타고 내린 검은 전선 다발과 계량기 둘레의 이음함(N297 H180·H225)
	for k in 5:
		var run := []
		var cx := x1-.16-k*.042
		for i in 15:
			var y := lerpf(top-.25,[1.95,2.30,2.75,1.70,3.05][k],i/14.)
			run.append(Vector3(cx+.022*sin(y*2.3+k*1.7)+.010*sin(y*6.1+k),y,f+.030+.012*(k%2)))
		pipe(run,[.011,.008,.013,.007,.009][k],["1f1d1b","2a2724","191817","4a453c","232120"][k],"plain",8)
	for y: float in [6.1,5.2,4.35,3.55,2.85]:
		solid("steel",x1-.245,y,f+.040,.24,.022,.040,"5d584d",.003)
	pipe([Vector3(x1-.30,5.75,f+.04),Vector3(x1-.62,5.98,f+.05),Vector3(x1-.95,5.92,f+.04),Vector3(x1-1.02,6.12,f+.03),Vector3(x1-.90,6.22,f+.03)],.007,"23211e","plain",8,.05)
	for item: Array in [[x1-.20,3.18,.17,.24,.10,"8a8578"],[x1-.30,2.62,.13,.17,.09,"3a3935"],[x1-.16,2.12,.15,.20,.11,"a19c8e"]]:
		solid("steel",item[0],item[1],f+.03+item[4]*.5,item[2],item[3],item[4],item[5],.008)

# 느슨하게 매단 천. 위 두 귀에서 비스듬히 처진 주름 몇 줄뿐이고 거의 평평하다.
func slack(x0: float,x1: float,y0: float,y1: float,z: float,tint: String,phase: float) -> void:
	var base := Color(tint)
	var w := x1-x0
	var h := y1-y0
	var deep := func(u: float,v: float) -> float:
		var out := .010*sin(u*3.3+phase)*sin(v*2.4+phase)
		for k in 4:
			var from := .06 if k%2==0 else .94
			var to := fposmod(.37*k+phase*.21,1.)
			var line := lerpf(to,from,pow(maxf(v,0.),.8))
			out += .010*(.5+.5*sin(k*2.1+phase))*exp(-pow((u-line)/.035,2.))*smoothstep(0.,.35,v)
		return out
	var tool := tool_for("cloth")
	const ACROSS := 36
	const UP := 16
	for i in ACROSS:
		for j in UP:
			for c: Array in [[0,0],[1,1],[1,0],[0,0],[0,1],[1,1]]:
				var u := float(i+c[0])/ACROSS
				var v := float(j+c[1])/UP
				var d: float = deep.call(u,v)
				var side: float = (deep.call(u+.01,v)-deep.call(u-.01,v))/(.02*w)
				var up: float = (deep.call(u,v+.01)-deep.call(u,v-.01))/(.02*h)
				var tone := base.darkened(clampf(.10*(1.-v)+.42*maxf(0.,side)+.12*absf(side),0.,.34))
				dot_at(tool,Vector3(x0+w*u,y0+h*v,z+d),Vector3(-side,-up,1.).normalized(),Vector2(x0+w*u,y0+h*v),tone,0.)

# 방금 세운 창의 유리에서 비침을 뺀다. 저녁에 켜지는 것은 그대로다.
func dull(from: int) -> void:
	for i in range(from,glass_own.size()):
		glass_own[i].x = -absf(glass_own[i].x)

# 붓으로 그린 듯한 음표 하나. 원본의 악기 그림 자리다.
func music_mark(x: float,y: float,z: float) -> void:
	const INK := "c8683c"
	pipe([Vector3(x-.10,y-.26,z),Vector3(x-.02,y-.22,z),Vector3(x-.02,y+.24,z),Vector3(x+.20,y+.30,z),Vector3(x+.20,y-.14,z)],.012,INK,"plain",6)
	for p: Vector2 in [Vector2(x-.07,y-.24),Vector2(x+.15,y-.15)]:
		solid("plain",p.x,p.y,z,.13,.085,.010,INK,.03,Basis(Vector3.BACK,.35))

# 틀에 당겨 묶은 천 간판. 가운데가 조금 울고 가장자리에 주름이 잡힌다.
func banner_cloth(xa: float,xb: float,ya: float,yb: float,z: float,tint: String) -> void:
	var at := func(u: float,v: float) -> Vector3:
		var edge := 4.*v*(1.-v)
		return Vector3(lerpf(xa,xb,u),lerpf(ya,yb,v),z+.012*edge*sin(u*9.+v*2.)+.005*(1.-edge)*sin(u*70.)+.004)
	var nu := 72
	var nv := 8
	for i in nu:
		for j in nv:
			var p := []
			var n := []
			var uv := []
			for c: Array in [[0,0],[1,0],[1,1],[0,1]]:
				var u := float(i+c[0])/nu
				var v := float(j+c[1])/nv
				var q: Vector3 = at.call(u,v)
				var du: Vector3 = at.call(u+.004,v)-q
				var dv: Vector3 = at.call(u,v+.02)-q
				p.append(q)
				n.append(du.cross(dv).normalized())
				uv.append(Vector2(q.x,q.y))
			quad("plain",p,n,uv,Color(tint))
	solid("plain",(xa+xb)*.5,(ya+yb)*.5,z-.03,xb-xa,yb-ya,.05,tint,.004)

# 벽에 간 실금
func crack(a: Vector2,c: Vector2,z: float) -> void:
	var last := a
	for i in range(1,12):
		var t := i/11.
		var q := a.lerp(c,t)+Vector2(dice.randf_range(-.05,.05),dice.randf_range(-.02,.02))*(1. if i<11 else 0.)
		var d := q-last
		solid("plain",(q.x+last.x)*.5,(q.y+last.y)*.5,z,d.length()+.004,.0035,.002,"4b3f2d",.0002,Basis(Vector3.BACK,d.angle()))
		last = q

# 골함석집 동쪽의 낮은 집. 큰길 쪽 벽만 N268 H045·H090 사진에서 읽었다.
func tin_shed(house: Dictionary) -> void:
	const TOP := 5.2
	var w := face(house,3,3.35)
	b(w*.5+.35,TOP*.5-.1,.03,w-.66,TOP+.2,.06,TIN)
	# 동쪽 모서리에는 누렇게 바랜 옛 벽이 남아 있다.
	b(.35,TOP*.5-.1,.035,.74,TOP+.2,.07,MORTAR)
	b(w*.5,TOP+.02,.12,w+.16,.26,.24,"3#6b5541")
	b(w*.5,TOP+.17,.16,w+.22,.05,.34,"33363a")
	coffee(1.38,2.5)
	# 옛 간판 틀에 단 霧屋 판
	b(2.72,3.72,.36,3.50,1.30,.04,"d9c79f")
	b(2.72,3.72,.355,3.60,1.40,.03,"4a3429")
	paint("霧 屋 珈 琲",2.72,3.90,.386,.56,"3a2c24")
	paint("自家焙煎　中古カメラ",2.72,3.34,.386,.23,"6b3d2b")
	for y: float in [2.82,4.62]:
		bar(Vector3(.10,y,.34),Vector3(4.55,y,.34),.05,"dfe1de")
	for x: float in [.10,1.05,2.10,3.35,4.55]:
		b(x,3.72,.34,.05,1.85,.05,"dfe1de")
	for x: float in [.10,2.10,4.55]:
		for y: float in [2.82,4.62]:
			bar(Vector3(x,y,.06),Vector3(x,y,.34),.04,"b9bcb8")
	# 처마에서 내려오는 물받이 관
	bar(Vector3(.82,5.02,.10),Vector3(1.25,5.02,.10),.10,"cfd2ce")
	bar(Vector3(.82,0,.10),Vector3(.82,5.0,.10),.09,"5f6970")
	cooler(4.2,4.95,.24)
	b(4.72,1.75,.13,.34,.42,.18,"3f474c")
	bar(Vector3(4.72,1.95,.10),Vector3(4.72,5.0,.10),.03,"33383b")
	for x: float in [.38,.66]:
		b(x,.50,.24,.25,1.0,.25,"a8aca9")
		b(x,1.04,.24,.12,.09,.12,"7d8380")
	close("TinShed_")

func road_pole(height: Callable) -> void:
	wall = Transform3D.IDENTITY
	var foot := Vector3(POLE.x,height.call(POLE),POLE.y)
	if not is_finite(foot.y):
		push_error("[town] 골함석집 옆 전봇대 자리의 바닥 높이 없음")
		return
	var tubes := {}
	for i in 5:
		tube(tubes,foot+Vector3.UP*(1.+i*2.),.15-i*.011,2.03,"544c43")
	finish_tubes(tubes,14)
	var top := foot+Vector3.UP*9.6
	piece(top,Vector3(.09,.09,1.3),"4b4640")
	# 서쪽 어귀 전봇대로 이어지는 전선
	var ends := preload("res://world/districts/east/PoleGear.gd")
	var next: float = height.call(Vector2(248.95,-63.35))
	for i in 3:
		var a := top+Vector3(0,.12,-.5+i*.5)
		var c := ends.hook(Vector3(248.95,next if is_finite(next) else 3.25,-63.35),false,i)
		var last := a
		for k in range(1,13):
			var t := k/12.
			var q := a.lerp(c,t)-Vector3.UP*sin(PI*t)*.7
			span(last,q,.024,.024,"2a2b2c")
			last = q
	close("RoadPole_")

# 霧屋의 길가 커피 창. 사진의 셔터 칸을 반쯤 걷어 올린 모습이다.
func coffee(x: float,w: float) -> void:
	const WOOD := "684836"
	const DARK := "392d26"
	const CREAM := "e6dcc4"
	var c := x+w*.5
	for side: float in [0.,w]:
		b(x+side,1.26,.095,.055,2.52,.075,"77756b")
	b(c,2.33,.075,w-.05,.38,.03,SHUTTER)
	b(c,2.15,.10,w-.06,.05,.05,"6e6d65")
	b(c,2.65,.12,w+.06,.27,.17,PIPE)
	for i in 11:
		b(x+w*(i+.5)/11,.42,.085,w/11-.012,.84,.05,WOOD if i%3 else "76543d")
	b(c,1.48,.065,w-.08,1.28,.02,"2f2620")
	# 안쪽 선반과 원두 통
	b(c,1.62,.10,w-.2,.03,.06,WOOD)
	for i in 9:
		b(x+.28+i*.243,1.71,.10,.13,.15,.05,["955738","836144","745341","4c5a4a"][i%4])
		b(x+.28+i*.243,1.80,.10,.10,.03,.05,"ae8655")
	for i in 5:
		b(x+w*i/4.,1.48,.155,.05,1.30,.05,DARK)
	b(c,.87,.25,w+.10,.06,.42,WOOD)
	b(c,.83,.45,w+.10,.10,.02,DARK)
	# 짧은 천과 차림표
	b(c,2.10,.21,w-.05,.025,.025,DARK)
	for i in 5:
		b(x+.25+i*.50,1.93,.21,.485,.32,.012,"345558")
	paint("喫　茶　・　珈　琲",c,1.93,.222,.17,CREAM)
	b(x+w-.34,1.28,.18,.44,.62,.03,"243737")
	paint("ブレンド\nアイス珈琲\nトースト",x+w-.34,1.28,.20,.075,CREAM)
	# 놓아 둔 잔과 원두 가는 기계
	var tubes := {}
	var saved := wall
	var at := func(px: float,py: float,pz: float) -> Vector3: return saved*Vector3(px,py,pz)
	wall = Transform3D.IDENTITY
	for item: Array in [[.42,CREAM],[.66,"b56646"]]:
		tube(tubes,at.call(x+item[0],.907,.30),.085,.014,CREAM)
		tube(tubes,at.call(x+item[0],.955,.30),.045,.08,item[1])
		tube(tubes,at.call(x+item[0],.996,.30),.038,.004,DARK)
	tube(tubes,at.call(x+1.05,1.0,.27),.07,.20,"745341")
	tube(tubes,at.call(x+1.05,1.13,.27),.085,.07,"ae8655")
	finish_tubes(tubes,16)
	wall = saved
	bar(Vector3(x+1.05,1.18,.27),Vector3(x+1.19,1.20,.27),.018,DARK)
	# 창 안에서 새어 나오는 등불
	var lamp := OmniLight3D.new()
	lamp.position = wall*Vector3(c,1.85,.55)
	lamp.light_color = Color("ffdc9c")
	lamp.light_energy = .8
	lamp.omni_range = 2.2
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 20.
	lamp.distance_fade_length = 8.
	add_child(lamp)
