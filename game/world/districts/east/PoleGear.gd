extends "res://world/districts/east/ShopKit.gd"
## 상점가 서쪽 어귀, 은행 옆 전봇대의 꼭대기 장치. 어귀 길에서 올려다본 사진으로 모양과 차례를 읽었고 크기는 전봇대 굵기에 견주어 어림했다.
## 좌표는 전봇대 밑동이 원점, 길에서 보아 오른쪽이 x, 위가 y, 길 쪽이 z.
const R := Vector3(-.877,0,.480)
const F := Vector3(-.480,0,-.877)
const TOP := 13.0
const GALV := "8f9594"
const PALE := "b4b9b4"
const WHITE := "d9d8d0"
const BLACK := "1f2123"
const RED := "a8493a"
# 전선이 끝나는 자리(왼쪽 셋, 오른쪽 셋): [기둥에 매단 점, 전선이 닿는 점]
const LEFT := [[Vector3(.26,14.98,.0),Vector3(-1.02,15.12,-.10)],[Vector3(-.02,14.30,.30),Vector3(-1.34,14.36,.34)],[Vector3(.02,13.62,.12),Vector3(-1.22,13.74,.16)]]
const RIGHT := [[Vector3(.80,14.94,.0),Vector3(2.02,14.80,.06)],[Vector3(.80,14.16,.24),Vector3(1.98,13.96,.42)],[Vector3(.50,13.40,.14),Vector3(1.72,13.16,.30)]]

## 다른 파일이 전선을 이을 때 쓴다. foot 은 전봇대 밑동.
static func hook(foot: Vector3,right: bool,i: int) -> Vector3:
	var p: Vector3 = (RIGHT if right else LEFT)[i][1]
	return foot+R*p.x+Vector3.UP*p.y+F*p.z

func raise_gear(foot: Vector3,village: Node3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	begin(628)
	wall = Transform3D(Basis(R,Vector3.UP,F),foot)
	switch_box()
	for i in 3:
		dead_end(LEFT[i][0],LEFT[i][1])
		dead_end(RIGHT[i][0],RIGHT[i][1])
	loops()
	arms()
	transformer(Vector3(-.50,11.38,.06),.235,.72,"30")
	transformer(Vector3(.66,10.70,.10),.275,.98,"50")
	boxes()
	bundle()
	straps()
	guys(foot)
	risers()
	done("PoleGear_",170.)

# --- 부품 ---------------------------------------------------------------

func beam(a: Vector3,c: Vector3,w: float,h: float,tint: String,skin := "steel") -> void:
	var up := Vector3.UP if absf((c-a).normalized().y)<.95 else Vector3.BACK
	var m := (a+c)*.5
	solid(skin,m.x,m.y,m.z,w,h,a.distance_to(c),tint,.006,Basis.looking_at(c-a,up))

func rod(a: Vector3,c: Vector3,r: float,tint: String,skin := "steel",sides := 14) -> void:
	pipe([a,c],r,tint,skin,sides)

# 두 점 사이에서 늘어지거나 부풀어 오르는 검은 전선
func cable(a: Vector3,c: Vector3,out: Vector3,r := .014,tint := BLACK) -> void:
	var line := []
	for k in 13:
		var t := k/12.
		line.append(a.lerp(c,t)+out*sin(PI*t))
	pipe(line,r,tint,"plain",7)

# 갓이 겹친 흰 애자. a 에서 c 로 선다.
func porcelain(a: Vector3,c: Vector3,r: float,skirts := 2,band := true) -> void:
	rod(a,c,r*.52,WHITE,"satin")
	for i in skirts:
		var t := (i+.5)/skirts
		var m := a.lerp(c,t)
		var d := (c-a)*(.30/skirts)
		rod(m-d,m+d*.2,r,WHITE,"satin")
		rod(m+d*.2,m+d,r*.78,"c9c7bd","satin")
	if band:
		rod(a.lerp(c,.02),a.lerp(c,.09),r*.86,"8a4a34","satin")

# 장력 애자 둘과 검은 절연 덮개
func dead_end(from: Vector3,to: Vector3) -> void:
	var u := from.direction_to(to)
	var long := from.distance_to(to)
	rod(from,from+u*(long-.40),.012,"6f7473")
	porcelain(from+u*.20,from+u*.34,.062,2)
	porcelain(from+u*.46,from+u*.60,.052,2)
	rod(from+u*.12,from+u*.20,.026,"5c605f")
	rod(from+u*.37,from+u*.44,.024,"5c605f")
	var s := from+u*(long-.52)
	beam(s,to,.075,.115,BLACK,"plain")
	beam(s-u*.05,s+u*.05,.055,.075,BLACK,"plain")
	beam(to-u*.03,to+u*.07,.036,.046,BLACK,"plain")
	# 덮개를 잠근 주황색 마개
	for k: float in [.12,.40]:
		var m := s.lerp(to,k/.52)
		rod(m+Vector3.DOWN*.045,m+Vector3.DOWN*.085,.013,"b4602f","plain",8)

func tag(words: String,at: Vector3,metres: float,tint: String,axes := Basis.IDENTITY) -> void:
	paint(words,at.x,at.y,at.z,metres,tint)
	var label := get_child(-1) as Label3D
	label.font = gothic
	label.transform = wall*Transform3D(axes,at)

# --- 꼭대기 개폐기 --------------------------------------------------------

func switch_box() -> void:
	const C := Vector3(.38,14.48,.02)
	solid("steel",C.x,C.y,C.z,.74,.60,.44,PALE,.05)
	solid("steel",C.x,C.y+.31,C.z,.78,.045,.48,"a3a8a4",.015)
	solid("steel",C.x,C.y-.32,C.z,.70,.05,.40,"8d928f",.01)
	for x: float in [-.22,.22]:
		solid("steel",C.x+x,C.y,C.z+.225,.028,.52,.02,"a3a8a4",.004)
	tag("28",Vector3(C.x+.02,C.y+.05,C.z+.229),.20,RED)
	solid("steel",C.x,14.10,C.z+.18,.94,.075,.075,GALV,.006)
	solid("steel",C.x,14.10,C.z-.18,.94,.075,.075,GALV,.006)
	# 전봇대 꼭대기에서 비스듬히 벌어져 상자를 받치는 앵글
	for item: Array in [[Vector3(-.15,12.42,.10),Vector3(.02,14.08,.20)],[Vector3(.13,12.35,.12),Vector3(.38,14.08,.20)],[Vector3(.16,12.40,.02),Vector3(.72,14.08,.18)],
		[Vector3(-.13,12.50,-.10),Vector3(.10,14.08,-.18)],[Vector3(.14,12.45,-.10),Vector3(.62,14.08,-.18)]]:
		beam(item[0],item[1],.065,.05,["a59a88",GALV,"9b9688"][int(absf(item[1].x)*10.)%3],"tin")
	beam(Vector3(-.02,13.25,.17),Vector3(.52,13.25,.17),.045,.045,GALV)
	# 지붕 위에 솟은 짧은 기둥
	for x: float in [.24,.80]:
		solid("tin",x,14.93,.0,.075,.34,.075,"a59f92",.006)
		solid("steel",x,15.11,.0,.11,.05,.11,GALV,.008)
	# 옆구리에서 나온 검은 슬리브. 뿌리는 흰 애자.
	for side: float in [-1.,1.]:
		for i in 3:
			var from := Vector3(C.x+side*.36,C.y+.17-i*.15,C.z-.13+i*.13)
			var u := Vector3(side,.10-.12*i if side<0. else -.16-.06*i,.10*(i-1)).normalized()
			rod(from,from+u*.09,.058,WHITE,"satin")
			rod(from+u*.08,from+u*.17,.047,"c9c7bd","satin")
			rod(from+u*.15,from+u*.55,.042,"34373a","plain")
			rod(from+u*.54,from+u*.62,.028,BLACK,"plain")
	# 앞쪽 받침 위의 작은 애자 셋
	for i in 3:
		var x := .16+i*.22
		porcelain(Vector3(x,14.13,.27),Vector3(x,14.33,.27),.052,3,false)
		rod(Vector3(x,14.32,.27),Vector3(x,14.37,.27),.014,"5c605f")

# 덮개와 개폐기를 잇는 둥근 점퍼선
func loops() -> void:
	cable(Vector3(-.52,15.05,-.06),Vector3(-.20,14.72,-.10),Vector3(-.80,.62,.05),.018)
	cable(Vector3(-.80,14.33,.32),Vector3(-.18,14.50,.03),Vector3(-.10,.05,.10),.017)
	cable(Vector3(-.70,13.69,.14),Vector3(-.20,14.30,.17),Vector3(-1.15,-.05,.12),.018)
	cable(Vector3(1.50,14.86,.03),Vector3(1.30,14.46,-.14),Vector3(1.25,-.34,.05),.018)
	cable(Vector3(1.50,14.04,.36),Vector3(1.28,14.25,.03),Vector3(.30,.16,.10),.017)
	cable(Vector3(1.24,13.26,.24),Vector3(1.24,14.02,.18),Vector3(.95,-.34,.12),.018)
	# 가는 조작선과 접지선
	for item: Array in [[Vector3(-.95,15.10,-.08),Vector3(.02,13.35,.16),Vector3(-.25,-.62,.2)],[Vector3(-.90,13.72,.15),Vector3(.55,13.10,.2),Vector3(0,-.42,.15)],[Vector3(.60,14.05,.25),Vector3(.72,12.75,.25),Vector3(.16,.0,.1)],[Vector3(.35,14.05,.25),Vector3(.18,12.4,.2),Vector3(-.12,0,.08)],[Vector3(1.35,13.25,.26),Vector3(.98,12.82,.26),Vector3(.12,-.06,.1)]]:
		cable(item[0],item[1],item[2],.006)

# --- 가운데 가로대 --------------------------------------------------------

func arms() -> void:
	# 녹이 앉은 묵은 가로대와 새 가로대가 왼쪽으로 뻗는다.
	beam(Vector3(-1.18,13.02,.20),Vector3(-.02,12.72,.16),.085,.075,"84786a","tin")
	beam(Vector3(-.98,12.52,.28),Vector3(-.10,12.16,.18),.075,.075,"9a9a90","tin")
	beam(Vector3(-.10,12.56,.24),Vector3(1.22,12.44,.26),.08,.08,GALV)
	beam(Vector3(.70,12.92,.32),Vector3(.12,11.10,.22),.075,.06,"7d8382")
	beam(Vector3(.12,12.30,-.18),Vector3(1.05,12.30,-.20),.075,.075,GALV)
	# 둘째 개폐기
	solid("steel",.60,12.04,-.12,.54,.46,.40,"a9aeaa",.04)
	solid("steel",.60,12.28,-.12,.58,.04,.44,"979d99",.012)
	for x: float in [.70,.86]:
		rod(Vector3(x,12.28,-.02),Vector3(x+.10,12.72,.04),.040,"34373a","plain")
		rod(Vector3(x+.10,12.72,.04),Vector3(x+.13,12.86,.05),.024,BLACK,"plain")
	# 가로대 위의 큰 핀 애자
	for p: Vector3 in [Vector3(.16,12.62,.25),Vector3(.72,12.96,.33),Vector3(.98,12.52,.26)]:
		rod(p,p+Vector3.UP*.08,.016,"5c605f")
		porcelain(p+Vector3.UP*.07,p+Vector3.UP*.27,.085,3,false)
		rod(p+Vector3.UP*.27,p+Vector3.UP*.30,.032,BLACK,"plain")
	# 가로대에 매달린 원통 차단기
	for p: Vector3 in [Vector3(-.22,12.36,.30),Vector3(.62,12.40,.32),Vector3(1.08,12.36,.32)]:
		porcelain(p,p+Vector3.DOWN*.20,.056,2,false)
		rod(p+Vector3.DOWN*.18,p+Vector3.DOWN*.40,.062,BLACK,"plain")
		rod(p+Vector3.DOWN*.40,p+Vector3.DOWN*.46,.030,"5c605f")
		beam(p+Vector3(0,.05,0),p+Vector3(0,.05,-.12),.03,.02,GALV)
	# 오른쪽 끝에 홀로 나온 피뢰기
	rod(Vector3(.90,11.55,.14),Vector3(1.32,11.62,.16),.014,"5c605f")
	porcelain(Vector3(1.32,11.70,.16),Vector3(1.32,11.48,.16),.066,3)
	rod(Vector3(1.32,11.48,.16),Vector3(1.29,11.30,.16),.014,"5c605f")
	cable(Vector3(1.32,11.74,.16),Vector3(.86,11.80,.15),Vector3(0,.12,0),.007)

# --- 변압기 --------------------------------------------------------------

# p 는 바닥 가운데. 세로 날개가 촘촘히 두르고 아래는 매끈한 통이다.
func transformer(p: Vector3,r: float,h: float,words: String) -> void:
	const SKIN := "a2a9a8"
	rod(p,p+Vector3.UP*h,r,SKIN,"steel",32)
	rod(p+Vector3.DOWN*.012,p+Vector3.UP*.02,r+.012,"7d8483","steel",32)
	rod(p+Vector3.UP*h,p+Vector3.UP*(h+.035),r+.030,"6c7271","steel",32)
	rod(p+Vector3.UP*(h+.03),p+Vector3.UP*(h+.075),r*.80,"5b605f","steel",32)
	var n := int(r*110.)
	for i in n:
		var a := TAU*i/n
		var out := Vector3(sin(a),0,cos(a))
		# 앞의 이름표 자리는 날개가 없다.
		if absf(wrapf(a-.35,-PI,PI))<.34:
			continue
		var m := p+out*(r+.036)+Vector3.UP*(h*.55)
		solid("steel",m.x,m.y,m.z,.014,h*.70,.085,"adb3b1",.003,Basis(Vector3.UP,a))
	var turn := Basis(Vector3.UP,.35)
	var plate := p+turn*Vector3(0,h*.52,r+.045)
	solid("satin",plate.x,plate.y,plate.z,.17,.17,.02,"d6d6cd",.004,turn)
	tag(words,p+turn*Vector3(0,h*.52,r+.058),.125,RED,turn)
	# 바닥은 때가 앉아 어둡고 붉은 숫자가 있다.
	rod(p+Vector3.DOWN*.016,p+Vector3.DOWN*.008,r*.96,"565a5b","steel",32)
	tag(words,p+Vector3.DOWN*.019,r*.75,RED,Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN))
	# 뚜껑 위의 검은 덮개를 쓴 단자와 어깨의 저압 단자
	for x: float in [-.5,.5]:
		var from := p+Vector3(x*r,h+.06,.04)
		porcelain(from,from+Vector3.UP*.13,.045,2,false)
		rod(from+Vector3.UP*.12,from+Vector3.UP*.24,.040,BLACK,"plain")
		cable(from+Vector3.UP*.22,Vector3(from.x*.75,12.0,.30) if words=="30" else Vector3(.62+.46*(x+.5),11.95,.32),Vector3(.10*signf(x),.05,.10),.010)
	for i in 3:
		# 전봇대 쪽 어깨에서 나와 기둥을 타고 내려간다.
		var from := p+Vector3(-signf(p.x)*r*.86,h*.86,.08+.06*i)
		cable(from,Vector3(signf(p.x)*(.16-.03*i),p.y-.30-.10*i,.15+.02*i),Vector3(signf(p.x)*.02,-.04,.09),.013)
	# 전봇대에 매다는 받침
	for y: float in [.16,h-.10]:
		beam(p+Vector3(-signf(p.x)*r,y,-.06),Vector3(signf(p.x)*.10,p.y+y,-.06),.09,.06,GALV,"tin")
		beam(p+Vector3(-signf(p.x)*r,y,.08),Vector3(signf(p.x)*.10,p.y+y,.08),.05,.06,GALV,"tin")

# --- 상자와 전선 다발 -----------------------------------------------------

func boxes() -> void:
	solid("steel",-.15,10.42,.25,.30,.54,.20,"c3c7c3",.02)
	solid("steel",-.15,10.71,.26,.33,.03,.24,"a9aeaa",.008)
	for y: float in [10.22,10.62]:
		solid("steel",-.02,y,.352,.03,.05,.012,"6f7473",.003)
	solid("steel",.24,10.38,.20,.20,.32,.16,"b2b7b4",.012)
	solid("plain",.24,10.44,.283,.12,.12,.008,"2b2f31",.003)
	# 통신 중계함. 세로로 긴 둥근 통이고 밑은 검은 그물이다.
	var p := Vector3(.27,8.72,.24)
	rod(p,p+Vector3.UP*.88,.205,"bcc1be","steel",32)
	rod(p+Vector3.UP*.88,p+Vector3.UP*.91,.19,"a3a8a5","steel",32)
	rod(p+Vector3.DOWN*.02,p+Vector3.UP*.03,.214,"868c8a","steel",32)
	rod(p+Vector3.DOWN*.10,p+Vector3.DOWN*.02,.175,"25282a","cast",24)
	for i in 9:
		solid("steel",p.x-.16+i*.04,p.y-.105,p.z,.006,.008,.30,"4b4f50",.001)
	for y: float in [.22,.62]:
		solid("steel",p.x+.05,p.y+y,p.z+.200,.05,.09,.018,"8f9593",.004)
	solid("plain",p.x+.05,p.y+.76,p.z+.200,.13,.05,.014,"4a4e4f",.003)
	for y: float in [.15,.75]:
		beam(p+Vector3(-.10,y,-.10),Vector3(.0,p.y+y,.05),.05,.05,GALV)

# 점들을 매끄럽게 잇는 선
func flow(points: Array,r: float,tint: String,skin := "plain") -> void:
	var line := []
	for i in points.size()-1:
		var a: Vector3 = points[maxi(i-1,0)]
		var b0: Vector3 = points[i]
		var c: Vector3 = points[i+1]
		var d: Vector3 = points[mini(i+2,points.size()-1)]
		for k in 5:
			line.append(b0.cubic_interpolate(c,a,d,k/5.))
	line.append(points[-1])
	pipe(line,r,tint,skin,7)

# 기둥 겉면의 한 점. a 는 길 쪽이 0, 왼쪽이 음수, out 은 겉면에서 뜬 거리.
func skin_at(a: float,y: float,out := 0.) -> Vector3:
	return Vector3(sin(a)*(girth(y)+out),y,cos(a)*(girth(y)+out))

func bundle() -> void:
	var tints := [BLACK,"2a4a40","26303a","35584a","3b3d3c",BLACK]
	# 두 상자 밑의 단자 구멍
	for x: float in [-.25,-.19,-.13,-.07]:
		rod(Vector3(x,10.16,.27),Vector3(x,10.10,.27),.017,"5b4a40","plain",8)
	# 오른쪽 상자 밑에서 뭉쳐 왼쪽으로 처졌다가 기둥 왼쪽을 감아 도는 굵은 다발
	for i in 30:
		var w := dice.randf_range(-.045,.045)
		var h := dice.randf_range(-.065,.065)
		var drop := dice.randf_range(0.,.17)
		flow([Vector3(.32-.008*i,10.26,.22+w),Vector3(.24+w,10.10+h,.27+w),Vector3(.06,10.03+h,.29+w),Vector3(-.10,9.94+h-drop*.5,.27+w),Vector3(-.22+w,9.80+h-drop,.20+w),Vector3(-.25+w,9.82-drop,.06),Vector3(-.12,9.96+h,-.12)],dice.randf_range(.008,.015),tints[i%6])
	# 다발에 섞여 햇빛에 번들거리는 은빛 피복선. 왼쪽에서 크게 휘어 되돌아온다.
	for i in 5:
		var w := i*.030
		flow([Vector3(.10-w,10.08-w*.4,.33),Vector3(-.03-w*.3,9.94-w,.36),Vector3(-.11,9.76-w,.36),Vector3(-.20-w*.2,9.63-w*.8,.31),Vector3(-.29-w*.2,9.64-w*.6,.22),Vector3(-.31,9.76-w*.4,.13),Vector3(-.23,9.90,.05)],.0135,["c9ccc8","a9ada9","d6d8d3","8f9490","bfc3bf"][i],"satin")
	# 왼쪽 상자 옆에서 나와 크게 돌아 기둥으로 돌아오는 굵은 선. 끝은 검은 고리로 붙든다.
	flow([Vector3(-.28,10.52,.24),Vector3(-.46,10.58,.25),Vector3(-.64,10.40,.25),Vector3(-.72,10.05,.23),Vector3(-.66,9.72,.20),Vector3(-.48,9.52,.17),Vector3(-.30,9.50,.14),Vector3(-.19,9.56,.10)],.022,"2a3440")
	rod(Vector3(-.205,9.66,.10),Vector3(-.195,9.32,.10),.017,"2c3036")
	rod(Vector3(-.225,9.72,.06),Vector3(-.225,9.60,.06),.012,BLACK)
	# 왼쪽 위에서 오는 초록 피복 다발의 끝
	for i in 6:
		flow([Vector3(-1.15,10.31+.008*i,.75),Vector3(-.80,10.32+.012*i,.52),Vector3(-.52+.03*i,10.38+.015*i,.20),Vector3(-.38+.02*i,10.22+.03*i,.22)],.008,"2f5a45" if i%2 else BLACK)
	flow([Vector3(-.60,10.82,.10),Vector3(-.52,10.62,.14),Vector3(-.36,10.68,.2),Vector3(-.28,10.60,.24)],.016,BLACK)
	# 오른쪽으로 늘어져 이음 덮개가 달린 선
	for i in 4:
		var x := .44+.055*i
		var low := 9.86-.05*i
		flow([Vector3(.31,10.40-.03*i,.22),Vector3(x-.02,10.22,.28),Vector3(x+.03,low+.12,.31),Vector3(x-.03,low-.02,.31),Vector3(x-.16,low+.03,.29),Vector3(.26,10.02-.03*i,.25)],.010,BLACK if i%2 else "26303a")
		rod(Vector3(x+.03,low+.20,.31),Vector3(x+.035,low+.07,.31),.019,BLACK,"plain",8)
	# 원통함 밑 그물에서 쏟아져 나와 기둥 앞을 비스듬히 감고 왼쪽 관으로 들어가는 다발
	for i in 22:
		var h := dice.randf_range(-.07,.09)
		var out := dice.randf_range(.012,.060)
		var from := Vector3(.27+dice.randf_range(-.13,.10),8.64,.24+dice.randf_range(-.10,.10))
		flow([from,Vector3(lerpf(from.x,.10,.5),8.46+h*.5,.27),skin_at(.20,8.33+h,out+.03),skin_at(-.35,8.17+h,out+.02),skin_at(-.85,7.99+h,out+.01),skin_at(-1.25,7.82+h*.6,out),Vector3(-.222+dice.randf_range(-.02,.02),7.60,.075+dice.randf_range(-.03,.03))],dice.randf_range(.006,.012),tints[i%6])
	# 다발을 묶은 띠와 오른쪽으로 빠져나온 고리
	for a: float in [-.30,-.95]:
		var m := skin_at(a,8.17+(.0 if a>-.5 else -.18),.075)
		solid("plain",m.x,m.y,m.z,.03,.17,.03,"15171a",.006,Basis(Vector3.UP,a)*Basis(Vector3.BACK,-.6))
	for i in 5:
		flow([Vector3(.30,8.62,.20),Vector3(.33+.015*i,8.44-.03*i,.19),Vector3(.27+.01*i,8.24-.03*i,.17),Vector3(.18,8.26,.14),Vector3(.10,8.32,.16)],.006,tints[i])
	# 기둥 앞면을 따라 내려오는 초록 접지선 둘
	for a: float in [-.95,-.62]:
		var line := []
		for k in 15:
			line.append(skin_at(a+.05*sin(k*1.7),9.72-k*.30,.012))
		flow(line,.0045,"3f7a62")

# --- 기둥에 두른 것 --------------------------------------------------------

func girth(y: float) -> float:
	return .186-(y-3.55)/1.45*.007

# 띠: [높이, 폭, 구멍(0 없음, 1 앞쪽 일부, 2 빙 둘러), 색]
const BANDS_ON := [[4.70,.05,1,"aab0ae"],[5.25,.05,2,"b4b9b6"],[5.82,.05,1,"b4b9b6"],[6.42,.055,2,"c2c6c2"],[6.98,.05,2,"c2c6c2"],[7.10,.05,1,"b9bebb"],[7.19,.030,2,"8b908c"],
	[7.52,.007,0,"a9ada8"],[7.68,.055,2,"c2c6c2"],[8.42,.09,2,"767c7a"],[8.56,.05,2,"9da3a0"],[8.72,.055,2,"b4b9b6"],[8.86,.018,0,"d2d4ce"],[8.95,.016,0,"d2d4ce"],[9.05,.055,2,"c2c6c2"],[9.24,.050,0,"c9ccc7"],[9.36,.085,0,"858b86"],[9.46,.02,0,"aab0ae"],
	[9.95,.05,2,"aab0ae"],[10.95,.05,2,"aab0ae"],[11.75,.05,2,"aab0ae"],[12.10,.05,2,"aab0ae"],[12.45,.05,2,"aab0ae"]]
func straps() -> void:
	for item: Array in BANDS_ON:
		var y: float = item[0]
		var wide: float = item[1]
		var r := girth(y)+.004
		rod(Vector3(0,y-wide*.5,0),Vector3(0,y+wide*.5,0),r,item[3],"steel",28)
		if item[2]>0:
			for i in 26:
				var a := wrapf(TAU*(i+.5)/26.,-PI,PI)
				if item[2]==1 and absf(a-.15)>.55:
					continue
				var out := Vector3(sin(a),0,cos(a))
				var u := Vector3(cos(a),0,-sin(a))
				patch("plain",out*(r+.0015)+Vector3.UP*(y-wide*.22)-u*.008,u*.016,Vector3.UP*wide*.44,Color("23211e"))
		if wide<.03:
			continue
		var a := dice.randf_range(-1.2,1.2)
		var turn := Basis(Vector3.UP,a)
		var m := turn*Vector3(0,y,r+.02)
		solid("steel",m.x,m.y,m.z,.035,wide*.9,.05,"8b908e",.004,turn)
		rod(turn*Vector3(-.05,y,r+.03),turn*Vector3(.05,y,r+.03),.007,"6f7473","steel",8)
	# 두꺼운 조임쇠의 두 귀와 볼트
	for x: float in [-1.,1.]:
		solid("steel",x*.185,9.36,.02,.07,.10,.035,"7b817c",.006)
		rod(Vector3(x*.195,9.36,-.04),Vector3(x*.195,9.36,.09),.011,"4b4f50","steel",8)
	# 왼쪽과 오른쪽으로 튀어나온 발 디딤 볼트와 작은 걸이: [방향, 높이, 길이]
	for item: Array in [[-1.45,8.72,.17],[-1.35,8.98,.09],[-1.50,8.28,.20],[-1.30,8.14,.15],[-1.55,7.98,.13],[-1.40,6.42,.20],[1.35,6.98,.16],[1.45,6.72,.10],[1.40,5.82,.10],[-.10,5.86,.05],[.35,5.28,.05],[.25,7.13,.05],[1.45,5.60,.10]]:
		var out := Vector3(sin(item[0]),.12,cos(item[0])).normalized()
		var from := skin_at(item[0],item[1])
		rod(from,from+out*(item[2] as float),.009,"3d4144","steel",8)
		rod(from+out*((item[2] as float)-.015),from+out*(item[2] as float),.017,"33373a","steel",8)
	# 다발 옆 선반쇠와 볼트가 뭉친 자리
	for y: float in [8.22,8.02]:
		solid("steel",-.235,y,.06,.11,.045,.05,"4a4f55",.005,Basis(Vector3.BACK,-.35))
		solid("steel",-.29,y+.03,.06,.03,.07,.06,"3a3f46",.004)
	# 당김선을 붙든 고리와 끝을 말아 올린 철사
	for y: float in [9.14,7.04,6.10]:
		solid("steel",-.205,y,.05,.07,.06,.05,"6a6f70",.006)
		flow([Vector3(-.23,y,.05),Vector3(-.27,y-.05,.06),Vector3(-.31,y-.01,.06),Vector3(-.30,y+.10,.06)],.007,"3b3f45")
	flow([skin_at(1.3,7.68,.01),Vector3(.27,7.68,.08),Vector3(.33,7.73,.08),Vector3(.37,7.80,.08),Vector3(.42,7.80,.08)],.005,"6f7473","steel")
	flow([Vector3(.35,7.76,.08),Vector3(.40,7.73,.08),Vector3(.42,7.70,.08)],.005,"6f7473","steel")

# 왼쪽 옆을 타고 내려오는 흰 관들. 위 끝은 다발이 들어가는 자리이고 기둥에서 조금 떨어져 있다.
func risers() -> void:
	for item: Array in [[-.262,.055,.022,"c3c2bb",7.62],[-.225,.105,.022,"b9b0aa",7.70],[-.215,.030,.014,"a88f86",7.66],[-.196,.130,.010,"2c3430",7.80]]:
		pipe([Vector3(item[0]-.05,3.1,item[1]),Vector3(item[0]-.025,5.2,item[1]),Vector3(item[0],7.2,item[1]),Vector3(item[0]+.05,item[4],item[1]+.03)],item[2],item[3],"steel",12,.12)
	for y: float in [3.6,4.72,5.84,7.00]:
		solid("steel",-.245,y,.07,.12,.022,.13,"3c4043" if y>6. else "8b908e",.004)

# 어귀 지붕 뒤 처마 끝으로 건너가는 당김선 셋과 그 사이에 늘어진 통신선
func guys(foot: Vector3) -> void:
	var far := wall.affine_inverse()*Vector3(255.55,foot.y,-62.95)
	for item: Array in [[9.14,8.35,.10,.007],[7.04,7.30,.16,.007],[6.10,7.10,.10,.006]]:
		cable(Vector3(-.23,item[0],.05),Vector3(far.x,item[1],far.z),Vector3.DOWN*item[2],item[3],"4a4f55")
	cable(Vector3(-.19,8.42,.08),Vector3(far.x,8.30,far.z),Vector3.DOWN*.55,.012,"26303a")
	cable(Vector3(-.23,6.00,.05),Vector3(far.x,7.05,far.z),Vector3.DOWN*.22,.012,"26303a")
