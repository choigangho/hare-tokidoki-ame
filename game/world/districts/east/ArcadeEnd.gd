extends "res://world/districts/east/ShopKit.gd"
## 상점가 동쪽 끝의 임시 가림막(2026-12-25 사용자 요청). 지붕 밑까지 막아 지도 끝이 하얗게 뚫려 보이지 않게 한다.
## 사진에 없는 지어낸 물건이다. 상점가를 동쪽으로 더 이으면 Town.gd 의 ArcadeEnd 묶음과 이 파일을 지운다.
## 가로 x는 길 남쪽으로 재고(Arcade.gd의 s), z는 서쪽이 앞이다. 북쪽에 한 번 꺾인 보행 통로를 두어 길은 이어지고 밖은 안 보인다.
const START := Vector3(278.6,0.,-78.0)
const AT := 87.45
const LEFT := -6.30
const RIGHT := 6.50
const GATE := [-2.75,-1.30]
const EXIT := [.05,1.50]
const NOOK := -2.95
const DEEP := 1.75
const HEAD := 2.25
const LOW := 3.0
const EAVES := 6.42
const SHEET := "adb0a7"
const PIPE_TINT := "8d9190"
const NET := "55655f"
const GREEN_TINT := "3f7358"

var marks: HareMarks
var gear: HareStreetProps
var feet := PackedVector3Array()

func stand(village: Node3D,height: Callable,hill: Node3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	var x := Vector3(-ALONG.y,0,ALONG.x)
	var spot := START+Vector3(ALONG.x,0,ALONG.y)*AT
	spot.y = height.call(Vector2(spot.x,spot.z))
	wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),spot)
	marks = HareMarks.new(88)
	marks.name = "EndMarks"
	add_child(marks)
	gear = HareStreetProps.new()
	gear.name = "EndGear"
	add_child(gear)
	begin(88)
	ledge(LEFT,RIGHT,LOW-.04,.9,.35)
	fence()
	sheets()
	passage()
	notices()
	cones()
	done("ArcadeEnd_",220.)
	for node: Node in get_children():
		if node is GeometryInstance3D:
			(node as GeometryInstance3D).visibility_range_end = 220.
	rust()
	marks.finish()
	gear.finish()
	for line: Array in [[Vector3(LEFT,0,0),Vector3(GATE[0],0,0)],[Vector3(GATE[1],0,0),Vector3(RIGHT,0,0)],
			[Vector3(NOOK,0,0),Vector3(NOOK,0,-DEEP),Vector3(EXIT[0],0,-DEEP)],[Vector3(EXIT[1],0,0),Vector3(EXIT[1],0,-DEEP)]]:
		hill.call("wall_boundary",PackedVector3Array(line.map(func(p: Vector3) -> Vector3: return wall*p)))

# 골진 강판을 이어 세운 아랫단. 판마다 이음 쇠가 있고 뒤에서 비계 관이 받친다.
func fence() -> void:
	ribbed([LEFT,RIGHT,.03,LOW],0.,SHEET,[[GATE[0],GATE[1],-.1,HEAD]],.15,.018)
	for part: Array in [[LEFT,GATE[0],.0,LOW],[GATE[1],RIGHT,.0,LOW],[GATE[0],GATE[1],HEAD,LOW]]:
		b((part[0]+part[1])*.5,(part[2]+part[3])*.5,-.045,part[1]-part[0],part[3]-part[2],.03,"a9aca5")
	var x := LEFT
	while x<RIGHT:
		if x<GATE[0]-.05 or x>GATE[1]+.05:
			solid("steel",x,LOW*.5,.008,.034,LOW,.030,"b2b5ae")
		x += .90
	solid("steel",(LEFT+RIGHT)*.5,LOW+.02,-.01,RIGHT-LEFT,.05,.10,"9fa39e")
	for part: Array in [[LEFT,GATE[0]],[GATE[1],RIGHT]]:
		solid("steel",(part[0]+part[1])*.5,.05,.01,part[1]-part[0],.09,.06,"8a8d88")
		solid("coat",(part[0]+part[1])*.5,2.52,.012,part[1]-part[0]-.02,.26,.014,GREEN_TINT,.002)
	solid("coat",(GATE[0]+GATE[1])*.5,2.52,.012,GATE[1]-GATE[0],.26,.014,GREEN_TINT,.002)
	for i in 5:
		var at := LEFT+.7+i*2.05
		if at>GATE[0]-.2 and at<GATE[1]+.2:
			continue
		pipe([Vector3(at,.02,-.12),Vector3(at,LOW+.3,-.12)],.024,PIPE_TINT)
		pipe([Vector3(at,2.3,-.12),Vector3(at,.05,-1.35)],.024,PIPE_TINT)

func roof_line(x: float) -> float:
	for part: Array in [[-2.95,6.6,-1.1,8.7],[-1.1,8.7,.6,9.25],[.6,9.25,2.2,8.7],[2.2,8.7,3.6,6.6]]:
		if x<part[2] and x>=part[0]:
			return remap(x,part[0],part[2],part[1],part[3])-.24
	return 7.7

# 윗단은 비계에 회녹색 가림 천을 매달아 유리 지붕 바로 밑까지 막는다. 뒤에는 빛이 새지 않게 판을 댄다.
func sheets() -> void:
	var count := 48
	var step := (RIGHT-LEFT)/count
	for i in count:
		var x := LEFT+(i+.5)*step
		var top := maxf(roof_line(x-step*.5),roof_line(x+step*.5))+.03
		b(x,(LOW+top)*.5,-.07,step+.004,top-LOW,.05,"3f4a46")
	var poles := [LEFT+.06,-3.6,-1.8,0.,1.8,3.6,RIGHT-.06]
	for i in poles.size()-1:
		var a: float = poles[i]
		var c: float = poles[i+1]
		curtain(a+.045,c-.045,LOW+.10,4.68,.0,NET,.92,.013,i*1.7)
		curtain(a+.045,c-.045,4.78,EAVES,.0,NET,.86,.012,i*2.3+1.)
		# 천을 기둥에 묶은 끈
		for k in 8:
			var y := LOW+.25+k*.42
			solid("cloth",a+.045,y,.03,.10,.012,.012,"c9c7b8",.003)
	# 박공 자리의 천은 지붕 선을 따라 비스듬히 잘라 댄다.
	for i in range(1,poles.size()-2):
		var a: float = poles[i]
		var c: float = poles[i+1]
		for k in 6:
			var u := lerpf(a,c,k/6.)
			var v := lerpf(a,c,(k+1)/6.)
			var hi := minf(roof_line(u),roof_line(v))
			if hi>EAVES+.12:
				curtain(u,v,EAVES+.08,hi-.02,.0,NET,.86,.010,1.)
	for x: float in poles:
		pipe([Vector3(x,LOW,.05),Vector3(x,maxf(roof_line(x)-.03,LOW+.5),.05)],.0243,PIPE_TINT)
	for y: float in [LOW+.12,4.73,EAVES+.03]:
		pipe([Vector3(LEFT,y,.10),Vector3(RIGHT,y,.10)],.0243,PIPE_TINT)
		for x: float in poles:
			solid("steel",x,y,.076,.075,.085,.075,"6f7371",.012)
	pipe([Vector3(-1.8,7.72,.10),Vector3(3.0,7.72,.10)],.0243,PIPE_TINT)
	pipe([Vector3(-3.6,LOW+.12,.13),Vector3(0.,EAVES,.13)],.0243,PIPE_TINT)
	pipe([Vector3(3.6,LOW+.12,.13),Vector3(0.,EAVES,.13)],.0243,PIPE_TINT)

# 문으로 들어가 남쪽으로 꺾어 나가는 지붕 덮인 통로. 상점가 쪽에서는 안쪽 벽만 보인다.
func passage() -> void:
	b((NOOK+EXIT[0])*.5,HEAD*.5+.04,-DEEP,EXIT[0]-NOOK,HEAD+.08,.05,"b4b6ae")
	b(NOOK,HEAD*.5+.04,-DEEP*.5,.05,HEAD+.08,DEEP,"b4b6ae")
	b(EXIT[1],HEAD*.5+.04,-DEEP*.5,.05,HEAD+.08,DEEP,"b4b6ae")
	b((NOOK+EXIT[1])*.5,HEAD+.10,-DEEP*.5,EXIT[1]-NOOK+.16,.05,DEEP+.16,"8f938d")
	for x: float in [NOOK+.03,-2.05,-1.15,-.25,EXIT[0]]:
		b(x,HEAD*.5,-DEEP+.045,.035,HEAD,.035,"8a8d88")
	b((NOOK+EXIT[0])*.5,1.02,-DEEP+.075,EXIT[0]-NOOK,.05,.05,"d0b23c")
	# 문틀과 노랑·검정 띠
	for x: float in [GATE[0],GATE[1]]:
		solid("steel",x,HEAD*.5,.0,.07,HEAD,.12,"d3b23a")
		for k in 7:
			b(x,.16+k*.30,.061,.072,.13,.004,"24231f")
	solid("steel",(GATE[0]+GATE[1])*.5,HEAD+.03,.0,GATE[1]-GATE[0]+.07,.08,.12,"d3b23a")
	for k in 5:
		b(GATE[0]+.17+k*.28,HEAD+.03,.061,.13,.082,.004,"24231f")
	# 꺾이는 쪽을 가리키는 판
	board_sign(-2.02,1.50,-DEEP+.075,.92,.34,.016,"e8e6dc","8a8d88")
	block("出口 →",-2.02,1.50,-DEEP+.090,.20,"25603f",8)

func notices() -> void:
	board_sign((GATE[0]+GATE[1])*.5,2.52,.035,1.30,.25,.016,"ece9dd","8a8d88")
	block("歩行者通路",(GATE[0]+GATE[1])*.5,2.52,.050,.165,"20569a",8)
	board_sign(1.55,1.62,.035,1.75,1.05,.02,"ece9dd","7d807b")
	block("工事中",1.55,1.93,.052,.30,"b03325",10)
	block("ご迷惑をおかけします",1.55,1.60,.052,.115,"2f2f2c",5)
	block("汐見本通り 東口改修",1.55,1.36,.052,.125,"2f2f2c",5)
	board_sign(-4.05,1.60,.035,.62,.88,.016,"ece9dd","7d807b")
	block("お知らせ",-4.05,1.93,.050,.095,"2f2f2c",5)
	for i in 6:
		b(-4.05-.03*(i%3),1.80-i*.085,.047,.44-.06*(i%3),.012,.002,"77766e")
	board_sign(3.38,1.55,.035,.60,.84,.016,"e7e4d8","7d807b")
	block("安全\n第一",3.38,1.50,.050,.19,"25603f",8)
	b(3.38,1.82,.048,.13,.045,.003,"25603f")
	b(3.38,1.82,.048,.045,.13,.003,"25603f")

# 앞에 세운 고깔과 가로막대. 통로 앞은 비운다.
func cones() -> void:
	var last := Vector3.INF
	for x: float in [-.30,1.35,2.95]:
		var at := Vector3(x,0,.72+.05*sin(x*3.))
		gear.put("cone",wall*Transform3D(Basis(Vector3.UP,x),at))
		feet.append(wall*at)
		if last!=Vector3.INF:
			var a := last+Vector3.UP*.56
			var c := at+Vector3.UP*.56
			for k in 6:
				bar(a.lerp(c,k/6.),a.lerp(c,(k+1)/6.),.032,"d8b43a" if k%2 else "2a2924")
		last = at

func rust() -> void:
	var out := wall.basis.z
	for i in 14:
		var x := LEFT+.35+i*.68
		if x>GATE[0]-.3 and x<GATE[1]+.3:
			continue
		marks.put("rust" if i%3==0 else "drip",wall*Vector3(x,2.05-.5*absf(sin(i*1.9)),.024),out,Vector2(.28,.9),.30 if i%3==0 else .22)
	for i in 9:
		var x := LEFT+.5+i*1.08
		if x>GATE[0]-.4 and x<GATE[1]+.4:
			continue
		marks.put("stain",wall*Vector3(x,.24,.024),out,Vector2(1.0,.5),.30)
