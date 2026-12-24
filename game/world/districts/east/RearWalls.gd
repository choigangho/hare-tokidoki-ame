extends "res://world/districts/east/ShopKit.gd"
## 뒷골목 어귀(N301·N306)의 두 벽. 사진 여덟 장을 벽면에 펴서 칸 자리를 읽었다.
## 서쪽은 자주색 겹판자와 덧칸 둘, 동쪽은 뿜칠벽과 갈색 띠 함석이다.
## 관·계량기·실외기·가스통·차양처럼 벽에 달린 물건은 RearGoods.gd가 놓는다.
const BASE := 2.85
const FACE := .13
const ROW := .180
const MAUVE := "4b4245"
const PINK := "b59792"
const TIN := "594a37"
const TIN_GREY := "4c473e"
const SPRAY := "84847f"
const DARK := "241d1e"
const DOOR_GREY := "686e69"
const BRICKS := ["7f4a29","915930","6b3c28","9c6636","754226"]
var marks: HareMarks
var feet := PackedVector3Array()

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	marks = HareMarks.new(301)
	marks.name = "RearMarks"
	marks.ground = func(flat: Vector2) -> float: return level(flat,height,{})+.055
	add_child(marks)
	for house: Dictionary in world.houses:
		if house.id=="B2559":
			siding(face(house,3,BASE))
		elif house.id=="B2566":
			spray_wall(face(house,3,BASE))
			tin_wall()
			tower()
			pole(height)
	mouth(world,height)
	marks.finish()

# 벽 좌표에 자국을 붙인다.
func mark(kind: String,x: float,y: float,z: float,w: float,h: float,strength := 1.,turn := 0.,tint := Color.TRANSPARENT) -> void:
	marks.put(kind,wall*Vector3(x,y,z),wall.basis.z,Vector2(w,h),strength,turn,tint)

# --- 겹판자 --------------------------------------------------------------

# 나뭇결을 눌러 찍은 외장 판. 아래턱이 앞으로 나와 줄마다 그늘이 진다.
# along 은 벽 좌표에서 판이 뻗는 쪽, out 은 바라보는 쪽이다.
func laps(from: Vector3,along: Vector3,out: Vector3,length: float,low: float,high: float,holes := [],tint := MAUVE) -> void:
	var paint := Color(tint)
	const LIP := .013
	for i in range(floori(low/ROW),ceili(high/ROW)):
		var y0 := maxf(low,i*ROW)
		var y1 := minf(high,(i+1)*ROW)
		if y1-y0<.004:
			continue
		for c: Array in open_columns([0.,length,y0,y1],holes):
			var a: float = c[0]
			while a<c[1]-.002:
				# 3.64 m 판을 줄마다 어긋나게 잇는다.
				var shift := fposmod(sin(i*12.9898)*43758.5453,1.)*3.64
				var stop := minf(c[1],(floorf((a+shift+.004)/3.64)+1.)*3.64-shift)
				if stop-a<.004:
					break
				var tone := 1.+.07*(fposmod(sin(i*7.31+floorf((a+shift)/3.64)*3.7)*9173.,1.)-.5)
				var shown := Color(paint.r*tone,paint.g*tone,paint.b*tone)
				var o := from+along*a
				var u := along*(stop-a-.0025)
				# 판 사이의 홈. 위에서 내려다봐도 검은 줄이 보인다.
				var seat: float = .010 if absf(c[2]-i*ROW)<.002 else 0.
				var h: float = c[3]-c[2]-seat
				var lift: float = LIP*(1.-(c[2]-i*ROW)/ROW)
				var drop: float = LIP*h/ROW
				patch("lap",o+Vector3.UP*(c[2]+seat)+out*lift,u,Vector3.UP*h-out*drop,shown,.45,float(i%17)/17.,Vector2(a+i*1.37,c[2]))
				if seat>0.:
					patch("plain",o+Vector3.UP*(c[2]+seat)-out*.004,u,out*(lift+.004),shown.darkened(.8),1.2)
					patch("plain",o+Vector3.UP*c[2]-out*.001,u,Vector3.UP*(seat+.001),shown.darkened(.82),1.2)
				if stop<c[1]-.01:
					patch("plain",o+u+Vector3.UP*c[2]-out*.002,along*.0025,Vector3.UP*h,shown.darkened(.75),.6)
				a = stop

# 벽에 뚫은 창 한 짝. 안쪽 어둠과 커튼, 알루미늄 틀을 넣는다.
func opening(x0: float,x1: float,y0: float,y1: float,z: float,splits: Array,cloth: String,rim := "3a2f2f",skin := "bare",metal := "6f6d69") -> void:
	var w := x1-x0
	var h := y1-y0
	var x := (x0+x1)*.5
	var y := (y0+y1)*.5
	patch("plain",Vector3(x0,y0,z-.10),Vector3(w,0,0),Vector3(0,h,0),Color("23282a"),.6)
	if cloth!="":
		curtain(x0+.04,x0+w*.46,y0+.03,y1-.02,z-.075,cloth,.11,.012,x0)
		curtain(x0+w*.60,x1-.04,y0+.03,y1-.02,z-.075,Color(cloth).darkened(.10).to_html(false),.12,.012,x1)
	for s: float in [0.,1.]:
		patch("steel",Vector3(x0 if s==0. else x1,y0,z if s==0. else z-.10),Vector3(0,0,-.10 if s==0. else .10),Vector3(0,h,0),Color(rim))
	patch("steel",Vector3(x0,y0,z),Vector3(w,0,0),Vector3(0,0,-.10),Color(rim))
	patch("steel",Vector3(x0,y1,z-.10),Vector3(w,0,0),Vector3(0,0,.10),Color(rim).darkened(.4))
	frame(x,y,z-.045,w-.07,h-.07,splits,metal,skin,.034,[],false)
	# 바깥 테와 빗물받이 턱
	for s: float in [-1.,1.]:
		solid("steel",x+s*(w*.5+.022),y,z+.018,.044,h+.09,.050,rim,.004)
	solid("steel",x,y1+.024,z+.026,w+.10,.048,.066,rim,.004)
	solid("steel",x,y0-.030,z+.040,w+.14,.040,.105,rim,.005,Basis(Vector3.RIGHT,.10))

# --- 서쪽 ----------------------------------------------------------------

const TOP := 12.52
const SEAM := 2.10
const NORTH := [10.67,.75,3.02]
const GOODS := [6.06,7.33,.80,3.20,.12]

func siding(w: float) -> void:
	begin(2559)
	var end := w+.06
	var windows := [
		[2.56,4.06,3.76,4.92,[.48],"4f5450"],
		[4.46,5.36,5.08,5.92,[.5],""],
		[6.02,7.92,4.68,5.84,[.33,.66],"8b897d"],
		[8.36,10.22,4.68,5.84,[.5],"8f9594"],
		[2.36,4.02,7.10,8.18,[.5],"6a685f"],
		[6.02,7.92,8.14,9.26,[.33,.66],""],
		[8.36,10.22,8.14,9.26,[.5],"7a7d77"],
		[2.36,4.02,10.35,11.42,[.5],""],
		[6.02,7.92,11.02,12.06,[.5],"6a685f"],
		[8.36,10.22,11.02,12.06,[.5],""]]
	var holes := []
	for item: Array in windows:
		holes.append([item[0]-SEAM,item[1]-SEAM,item[2],item[3]])
		ledge(item[0]-.1,item[1]+.1,item[2]-.04,1.3,.62)
		shade(item[0]-.1,item[1]+.1,item[3]+.03,.16,.35)
	# 분홍 벽
	var pink := [[.12,1.06,4.72,5.90],[.12,1.06,8.02,9.05],[.12,1.06,11.2,12.1]]
	for item: Array in pink:
		ledge(item[0]-.1,item[1]+.1,item[2]-.04,1.6,.75)
	ledge(-.1,SEAM,3.34,.4,.3)
	ledge(-.1,w,TOP,1.4,.8)
	ledge(SEAM,w,3.56,.5,.30)
	plaster("mortar",[-.05,SEAM,3.20,TOP],FACE+.030,PINK,pink)
	patch("mortar",Vector3(SEAM,3.20,FACE+.030),Vector3(0,0,-.05),Vector3(0,TOP-3.20,0),Color(PINK).darkened(.18))
	for item: Array in pink:
		opening(item[0],item[1],item[2],item[3],FACE+.030,[.5],"a8a69b","8a7672")
	laps(Vector3(SEAM,0,FACE),Vector3.RIGHT,Vector3.BACK,end-SEAM,-.36,TOP,holes)
	for item: Array in windows:
		opening(item[0],item[1],item[2],item[3],FACE,item[4],item[5])
	# 창 위에 짧게 내민 물끊기
	for item: Array in [windows[2],windows[3],windows[5],windows[6]]:
		solid("steel",(float(item[0])+float(item[1]))*.5,item[3]+.085,FACE+.08,float(item[1])-float(item[0])+.20,.022,.19,"3d3334",.004,Basis(Vector3.RIGHT,.18))
	solid("steel",(SEAM+end)*.5,TOP+.03,FACE*.5+.03,end-SEAM+.06,.09,.24,"514546",.010)
	solid("old",SEAM*.5-.02,TOP+.03,FACE*.5+.03,SEAM+.08,.10,.26,"9c8480",.010)
	# 벽 밑 콘크리트 띠
	solid("old",(SEAM+NORTH[0])*.5,-.13,FACE+.02,NORTH[0]-SEAM,.34,.10,"696762",.010)
	done("RearWest_")
	goods_bay()
	north_bay(end)
	for item: Array in [[2.7,3.66],[6.3,4.60],[7.6,4.60],[8.6,4.60]]:
		mark("drip",item[0],item[1],FACE+.022,.55,.95,.55)
	mark("rust",9.94,4.10,FACE+.022,.20,.62,.6)
	mark("drip",1.5,11.0,FACE+.040,.9,1.9,.55)
	mark("drip",.62,4.62,FACE+.040,.8,1.2,.60)

# 모서리를 감싸는 얇은 쇠 조각
func corner_trim(x: float,z: float,low: float,high: float,tint := "4c3e3e") -> void:
	solid("steel",x,(low+high)*.5,z,.046,high-low,.046,tint,.004)

# 앞으로 내민 덧칸의 앞과 옆을 두른다.
func box_laps(x0: float,x1: float,front: float,low: float,high: float,holes := []) -> void:
	laps(Vector3(x0,0,front),Vector3.RIGHT,Vector3.BACK,x1-x0,low,high,holes)
	laps(Vector3(x1,0,front),Vector3(0,0,-1),Vector3.RIGHT,front-FACE,low,high)
	laps(Vector3(x0,0,FACE),Vector3.BACK,Vector3.LEFT,front-FACE,low,high)
	corner_trim(x0,front,low,high)
	corner_trim(x1,front,low,high)

# 물건을 얹은 좁은 덧칸. 땅에서 조금 떠 있고 앞에 미닫이창이 있다(N306 H225).
func goods_bay() -> void:
	begin(306)
	var x0: float = GOODS[0]
	var x1: float = GOODS[1]
	var front: float = GOODS[2]
	var high: float = GOODS[3]
	var low: float = GOODS[4]
	var hole := [6.40,7.04,2.26,2.92]
	shade(x0-.1,x1+.1,high,.34,.55)
	ledge(x0,x1,2.20,.5,.35)
	box_laps(x0,x1,front,low,high,[[hole[0]-x0,hole[1]-x0,hole[2],hole[3]]])
	opening(hole[0],hole[1],hole[2],hole[3],front,[.55],"4a4e4b","46393a","steel","5d5a56")
	# 밑판과 들어간 받침
	patch("plain",Vector3(x0,low,FACE),Vector3(x1-x0,0,0),Vector3(0,0,front-FACE),Color("1a1617"),.6)
	solid("old",(x0+x1)*.5,-.06,(front+FACE)*.5-.05,x1-x0-.16,.40,front-FACE-.10,"565550",.02)
	# 얇은 함석 지붕과 앞 물받이 턱
	solid("steel",(x0+x1)*.5,high+.030,(front+FACE)*.5+.045,x1-x0+.16,.030,front-FACE+.15,"3a3232",.004,Basis(Vector3.RIGHT,.05))
	solid("steel",(x0+x1)*.5,high-.015,front+.095,x1-x0+.16,.075,.016,"322a2b",.003)
	for x: float in [x0-.07,x1+.07]:
		solid("steel",x,high-.005,(front+FACE)*.5+.03,.016,.060,front-FACE+.12,"322a2b",.003)
	# 두 덧칸 사이 벽 밑의 콘크리트 기초. 옛 집터의 흙을 덮는다.
	solid("old",(x1+NORTH[0])*.5,.01,FACE+.14,NORTH[0]-x1,.52,.36,"5d5c56",.02)
	done("RearGoodsBay_")
	mark("rust",6.62,2.14,front+.024,.24,.50,.55)
	mark("stain",6.8,.34,front+.024,.9,.55,.6,0.,Color("4d4a3c"))

# 본통 쪽 낮은 덧칸(N301 H225·H270)
func north_bay(end: float) -> void:
	begin(301)
	var x0: float = NORTH[0]
	var front: float = NORTH[1]
	var high: float = NORTH[2]
	var x1 := end-.10
	var hole := [12.40,13.84,2.34,2.86]
	shade(x0-.1,end,high,.62,.55)
	box_laps(x0,x1,front,-.36,high,[[hole[0]-x0,hole[1]-x0,hole[2],hole[3]]])
	opening(hole[0],hole[1],hole[2],hole[3],front,[.5],"","2f2728","steel","4b4746")
	# 창 앞의 가는 쇠막대 두 줄
	pipe([Vector3(12.34,2.44,front+.030),Vector3(13.60,2.44,front+.030)],.007,"85857f")
	pipe([Vector3(12.34,2.355,front+.045),Vector3(13.80,2.355,front+.045)],.009,"8f8f88")
	# 지붕과 어두운 처마널
	solid("steel",(x0+end)*.5,high+.055,(front+FACE)*.5+.06,end-x0+.14,.030,front-FACE+.20,"383031",.004,Basis(Vector3.RIGHT,.04))
	solid("wood",(x0+end)*.5,high-.035,front+.120,end-x0+.14,.150,.024,"2b2324",.004)
	solid("wood",x0-.055,high-.02,(front+FACE)*.5+.05,.024,.130,front-FACE+.16,"2b2324",.004)
	patch("plain",Vector3(x0-.05,high-.10,front),Vector3(end-x0+.1,0,0),Vector3(0,0,.11),Color("1b1617").darkened(.2),.6)
	# 본통과 만나는 모서리의 겹친 기둥
	solid("wood",end-.055,1.32,front-.03,.10,3.36,.13,"2c2526",.008)
	solid("steel",end-.130,1.32,front+.010,.030,3.36,.040,"6a5b5a",.004)
	# 벽 밑 물막이
	solid("old",(x0+end)*.5,-.12,front+.020,end-x0,.26,.07,"4d4b45",.012)
	done("RearNorthBay_")
	mark("stain",11.6,.16,front+.024,1.3,.7,.65,0.,Color("4c4b38"))
	mark("stain",13.2,.10,front+.024,1.1,.55,.6,0.,Color("4a4a36"))
	mark("drip",13.2,2.28,front+.024,.7,.6,.18)

# --- 동쪽: 뿜칠벽과 반쯤 내린 뒷문 -----------------------------------------

const SPRAY_END := 4.65
const SPRAY_TOP := 4.92
const GATE := [2.20,4.11,.30,3.02]

func bricks(x0: float,x1: float,low: float,high: float,z: float) -> void:
	const COURSE := .0735
	const LONG := .222
	patch("old",Vector3(x0,low,z-.004),Vector3(x1-x0,0,0),Vector3(0,high-low,0),Color("a38a72"),.4)
	for i in ceili((high-low)/COURSE):
		var y0 := low+i*COURSE
		var y1 := minf(high,y0+COURSE-.008)
		if y1-y0<.012:
			continue
		var x := x0-LONG*(.5 if i%2 else 0.)
		while x<x1:
			var a := maxf(x0,x)
			var c := minf(x1,x+LONG-.008)
			if c-a>.012:
				var hue := Color(BRICKS[dice.randi()%BRICKS.size()]).lerp(Color("875230"),.35).darkened(.10*dice.randf())
				solid("tile",(a+c)*.5,(y0+y1)*.5,z+.002,c-a,y1-y0,.014,hue.to_html(false),.0035)
			x += LONG

func spray_wall(w: float) -> void:
	begin(2566)
	ledge(-.1,SPRAY_END,SPRAY_TOP,2.6,.78)
	ledge(1.0,1.6,2.60,.95,.92)
	ledge(-.1,GATE[0],1.14,.8,.35)
	ledge(1.84,2.05,2.24,.6,.85)
	shade(-.1,SPRAY_END,SPRAY_TOP,.25,.5)
	shade(GATE[0]-.06,GATE[1]+.06,3.02,1.7,.42)
	plaster("spray",[-.13,SPRAY_END,1.13,SPRAY_TOP],FACE,SPRAY,[GATE])
	plaster("spray",[-.13,SPRAY_END,-.36,1.13],FACE-.012,SPRAY,[GATE])
	reveal("mortar",GATE,FACE,.0,SPRAY)
	bricks(-.13,GATE[0]-.03,-.34,1.13,FACE)
	bricks(GATE[1]+.05,SPRAY_END-.10,-.34,1.10,FACE)
	solid("old",(GATE[0]-.16)*.5,1.142,FACE+.002,GATE[0]+.10,.020,.026,"a19c90",.004)
	# 미장이 갈라진 이음 두 줄과 덧바른 네모
	for item: Array in [[.98,2.62,.90],[.97,1.74,.60],[.44,1.72,3.0]]:
		patch("plain",Vector3(item[0],float(item[1])-float(item[2])*.5,FACE+.0015),Vector3(.0035,0,0),Vector3(0,item[2],0),Color("62605a"),.5)
	patch("spray",Vector3(1.32,1.38,FACE+.002),Vector3(.46,0,0),Vector3(0,.70,0),Color(SPRAY).lightened(.05),.3)
	# 위쪽 띠: 뿜칠과 함석이 겹치는 턱
	solid("steel",(SPRAY_END-.13)*.5,SPRAY_TOP+.01,FACE+.022,SPRAY_END+.14,.05,.050,"3b332b",.006)
	# 벽에 남은 옛 고리
	solid("steel",1.94,2.23,FACE+.022,.17,.040,.040,"35302c",.004)
	solid("steel",2.01,2.16,FACE+.012,.022,.16,.018,"6b4a34",.003)
	back_door()
	done("RearSpray_")
	mark("drip",1.30,2.56,FACE+.012,.55,.95,.50)
	mark("rust",1.98,2.12,FACE+.012,.11,.50,.60)
	mark("rust",1.05,2.55,FACE+.012,.10,.50,.40)
	mark("stain",1.7,.06,FACE+.022,1.3,.34,.55,0.,Color("3b3f28"))
	mark("stain",.4,.02,FACE+.022,.9,.30,.50,0.,Color("3b3f28"))

# 셔터 함 밑으로 어두운 살창과 잿빛 철문이 들어가 있다(N306 H045).
func back_door() -> void:
	var x0: float = GATE[0]
	var x1: float = GATE[1]
	var m := (x0+x1)*.5
	var w := x1-x0
	# 집의 옛 벽(z 0)보다 앞에 있어야 보인다.
	const BACK := .010
	patch("plain",Vector3(x0,GATE[2],BACK),Vector3(w,0,0),Vector3(0,GATE[3]-float(GATE[2]),0),Color("0f0e0e"),.6)
	# 기둥 둘
	for x: float in [x0+.045,x1-.045]:
		solid("steel",x,1.66,.075,.090,2.72,.150,"2a2625",.006)
	# 위쪽 뿜칠 판
	patch("mortar",Vector3(x0+.09,2.36,BACK+.055),Vector3(w-.18,0,0),Vector3(0,.66,0),Color("6f726b"),.25)
	solid("steel",m,2.355,BACK+.07,w-.18,.035,.07,"312d2b",.004)
	# 앞으로 비켜 선 나무 살. 길이가 조금씩 다르다.
	for i in 17:
		var low := 1.40+.05*(i%2)+.012*sin(i*2.3)
		solid("wood",x0+.14+i*(w-.28)/16.,(low+2.33)*.5,BACK+.090,.040,2.33-low,.026,["2c2523","332a27","27211f"][i%3],.004,Basis(Vector3.BACK,.008*sin(i*1.7)))
	for y: float in [1.56,2.24]:
		solid("wood",m,y,BACK+.060,w-.20,.050,.024,"241e1d",.004)
	# 회색 철판 문: 가로로 옅게 눌린 자국이 있다.
	patch("steel",Vector3(x0+.09,GATE[2],BACK+.030),Vector3(w-.18,0,0),Vector3(0,1.16,0),Color(DOOR_GREY),.14)
	solid("steel",m,1.46,BACK+.040,w-.18,.030,.030,"6d726d",.004)
	solid("steel",m,float(GATE[2])+.03,BACK+.045,w-.18,.060,.030,"5d615c",.004)
	solid("steel",m,.82,BACK+.036,.012,1.10,.010,"676c67",.002)
	solid("bare",m-.10,.86,BACK+.046,.045,.11,.018,"4e4f4b",.004)
	# 셔터 함. 앞이 높고 밑면이 벽 쪽으로 비스듬히 내려간다.
	var a := x0-.02
	var c := x1+.05
	const Z := .54
	var cream := Color("8d8a80")
	patch("steel",Vector3(a,3.10,Z),Vector3(c-a,0,0),Vector3(0,.40,0),cream)
	patch("steel",Vector3(a,3.02,FACE),Vector3(c-a,0,0),Vector3(0,.08,Z-FACE),cream.darkened(.22))
	patch("steel",Vector3(a,3.50,Z),Vector3(c-a,0,0),Vector3(0,.05,FACE-Z),cream.lightened(.05))
	for x: float in [a,c]:
		var ring := [Vector3(x,3.02,FACE),Vector3(x,3.10,Z),Vector3(x,3.50,Z),Vector3(x,3.55,FACE)]
		var n := Vector3.RIGHT if x==c else Vector3.LEFT
		if x==c:
			ring = [ring[1],ring[0],ring[3],ring[2]]
		quad("steel",ring,[n,n,n,n],ring.map(func(v: Vector3) -> Vector2: return Vector2(v.z,v.y)),Color("4e585c"))
	solid("steel",(a+c)*.5,3.505,Z+.006,c-a+.02,.020,.020,"6d6b63",.003)
	solid("steel",(a+c)*.5,3.095,Z+.004,c-a+.02,.018,.016,"6d6b63",.003)
	# 작은 타일을 붙인 디딤
	var top: float = GATE[2]
	var sx0 := x0+.03
	var sx1 := 4.50
	const OUT := .52
	solid("old",(sx0+sx1)*.5,top-.33,OUT*.5-.08,sx1-sx0,.62,OUT+.14,"76766f",.012)
	const CELL := .098
	var nx := roundi((sx1-sx0)/CELL)
	var cw := (sx1-sx0)/nx
	for i in nx:
		for j in 6:
			var tone := Color("8d918c").darkened(.16*dice.randf()).to_html(false)
			solid("tile",sx0+(i+.5)*cw,top-.004,OUT-.028-j*CELL,cw-.007,.016,CELL-.007,tone,.003)
		for j in 3:
			var tone := Color("83877f").darkened(.22*dice.randf()).to_html(false)
			solid("tile",sx0+(i+.5)*cw,top-.060-j*CELL,OUT+.004,cw-.007,CELL-.007,.014,tone,.003)

# --- 동쪽: 띠 함석 ---------------------------------------------------------

# 평평한 바탕에 좁은 띠가 솟은 함석판. 위 판이 아래 판을 덮는다.
func battens(area: Array,z: float,tint: String,holes := [],pitch := .0935) -> void:
	var paint := Color(tint)
	var shape := [[0.,0.],[.004,.011],[.015,.011],[.019,0.],[pitch,0.]]
	for c: Array in open_columns(area,holes):
		patch("ribfar",Vector3(c[0],c[2],z+.002),Vector3(c[1]-c[0],0,0),Vector3(0,c[3]-c[2],0),paint,.6,pitch)
		var ys := rows(c[2],c[3])
		for k in range(floori(c[0]/pitch),ceili(c[1]/pitch)):
			var tone := 1.+.13*(fposmod(sin(floorf(k/7.)*12.9898+area[2])*43758.5453,1.)-.5)+.05*(fposmod(sin(k*7.31)*9173.,1.)-.5)
			var shown := Color(paint.r*tone,paint.g*tone,paint.b*tone)
			for m in shape.size()-1:
				var x0 := maxf(c[0],k*pitch+float(shape[m][0]))
				var x1 := minf(c[1],k*pitch+float(shape[m+1][0]))
				if x1-x0<.0004:
					continue
				var z0: float = z+shape[m][1]
				var z1: float = z+shape[m+1][1]
				var n := Vector3(-(z1-z0),0,x1-x0).normalized()
				var hue := shown.lightened(.05) if m==1 else (shown.darkened(.55) if m==2 else shown)
				for j in ys.size()-1:
					quad("rib",[Vector3(x0,ys[j],z0),Vector3(x1,ys[j],z1),Vector3(x1,ys[j+1],z1),Vector3(x0,ys[j+1],z0)],[n,n,n,n],
						[Vector2(x0,ys[j]),Vector2(x1,ys[j]),Vector2(x1,ys[j+1]),Vector2(x0,ys[j+1])],hue)

# 가까이서는 골을 새긴 판, 멀리서는 골을 그린 판을 쓴다. 판을 짧게 나눠 거리가 맞게 한다.
func tin_done(label: String) -> void:
	var from := get_child_count()
	done(label)
	for i in range(from,get_child_count()):
		var node := get_child(i) as GeometryInstance3D
		if node.name==label+"rib":
			node.visibility_range_end = 15.
		elif node.name==label+"ribfar":
			node.visibility_range_begin = 15.

const LOFT := 5.20
const LOFT_TOP := 9.05
const HOOD_WINDOW := [6.30,8.62,5.02,6.10]
const LATTICE := [9.06,10.36,1.95,2.98]

func tin_wall() -> void:
	# 판마다 아랫단이 어긋난 이음. [왼쪽, 오른쪽, 이음 높이]
	var sheets := [[SPRAY_END,5.70,2.30],[5.70,6.70,2.35],[6.70,7.94,2.27],[7.94,9.02,2.36],[9.02,10.40,2.33],[10.40,11.40,2.30]]
	for i in sheets.size():
		var s: Array = sheets[i]
		begin(700+i)
		ledge(s[0]-.1,s[1]+.1,4.4,1.5,.40)
		ledge(6.0,7.3,1.02,1.1,.70)
		ledge(6.0,6.7,3.0,.8,.60)
		ledge(HOOD_WINDOW[0],HOOD_WINDOW[1],HOOD_WINDOW[2],1.2,.70)
		shade(s[0]-.1,s[1]+.1,s[2],.05,.35)
		battens([s[0],s[1],.24,float(s[2])+.03],FACE-.012,["51442f","4a4843",TIN_GREY,TIN_GREY,"50442f",TIN][i],[LATTICE])
		battens([s[0],s[1],s[2],LOFT_TOP if float(s[0])>=5.7 else 6.86],FACE,TIN,[LATTICE,HOOD_WINDOW,[7.24,8.20,8.02,8.78],[10.50,11.10,5.40,6.24]])
		if i==0:
			# 뿜칠벽 위로 이어지는 함석
			battens([-.13,SPRAY_END,SPRAY_TOP,6.86],FACE+.010,TIN)
			solid("steel",SPRAY_END+.02,1.98,FACE+.012,.030,5.6,.030,"4c4035",.004)
		solid("old",(float(s[0])+float(s[1]))*.5,-.06,FACE-.035,float(s[1])-float(s[0]),.62,.06,"34322d",.004)
		tin_done("RearTin%d_"%i)
	begin(720)
	# 구멍을 막은 검은 함석 조각과 그 밑 띠
	solid("steel",6.34,3.27,FACE+.024,.74,.50,.010,"33373a",.003,Basis(Vector3.BACK,.035))
	solid("steel",6.30,3.00,FACE+.028,.84,.050,.014,"40403d",.003,Basis(Vector3.BACK,-.03))
	solid("steel",7.46,.67,FACE+.016,.10,.40,.008,"4a4541",.003)
	# 살창
	lattice()
	# 차양이 달린 위층 창(N301 H135·H180)
	opening(HOOD_WINDOW[0],HOOD_WINDOW[1],HOOD_WINDOW[2],HOOD_WINDOW[3],FACE,[.33,.66],"7d817c","41362c")
	hood(HOOD_WINDOW[0]-.12,HOOD_WINDOW[1]+.10,6.16,6.62,.56)
	opening(7.24,8.20,8.02,8.78,FACE,[.5],"84867f","41362c")
	opening(10.50,11.10,5.40,6.24,FACE,[.5],"6a6e6a","41362c")
	done("RearTinParts_")
	mark("rust",6.55,.98,FACE+.014,.60,.60,.28)
	mark("drip",6.9,4.9,FACE+.014,1.0,1.7,.55)

# 두 볼과 비스듬한 지붕을 함석으로 접은 창 차양
func hood(x0: float,x1: float,low: float,high: float,out: float) -> void:
	var tint := Color("4a3a2c")
	var drop := low-.16
	patch("tin",Vector3(x0,drop+.10,FACE+out),Vector3(x1-x0,0,0),Vector3(0,high-drop-.10,-out),tint,.3)
	patch("plain",Vector3(x1,drop+.08,FACE+out-.01),Vector3(x0-x1,0,0),Vector3(0,high-drop-.10,-out+.01),tint.darkened(.55),.4)
	solid("steel",(x0+x1)*.5,drop+.07,FACE+out,x1-x0+.02,.080,.014,"3d3025",.003)
	for x: float in [x0,x1]:
		var ring := [Vector3(x,low-.10,FACE),Vector3(x,drop+.04,FACE+out),Vector3(x,drop+.12,FACE+out),Vector3(x,high,FACE)]
		for n: Vector3 in [Vector3.LEFT,Vector3.RIGHT]:
			var points := ring.duplicate()
			if n==Vector3.RIGHT:
				points = [ring[1],ring[0],ring[3],ring[2]]
			quad("tin",points,[n,n,n,n],points.map(func(v: Vector3) -> Vector2: return Vector2(v.z,v.y)),tint.darkened(.25))

func lattice() -> void:
	var x0: float = LATTICE[0]
	var x1: float = LATTICE[1]
	var y0: float = LATTICE[2]
	var y1: float = LATTICE[3]
	var m := (x0+x1)*.5
	var y := (y0+y1)*.5
	patch("plain",Vector3(x0,y0,FACE-.09),Vector3(x1-x0,0,0),Vector3(0,y1-y0,0),Color("1c1e1e"),.5)
	reveal("wood",LATTICE,FACE,FACE-.09,"2f2620")
	frame(m,y,FACE-.06,x1-x0-.06,y1-y0-.06,[.5],"57504a","wood",.040,[],false)
	patch("plain",Vector3(x0+.10,y0+.12,FACE-.052),Vector3(.30,0,0),Vector3(0,y1-y0-.26,0),Color("5f7470"),.5)
	for i in 12:
		solid("wood",lerpf(x0+.04,x1-.04,i/11.),y,FACE+.075,.036,y1-y0+.02+.03*sin(i*1.9),.026,["2e2620","362c25","28211c"][i%3],.004)
	for h: float in [y0+.10,y1-.10]:
		solid("wood",m,h,FACE+.048,x1-x0+.06,.045,.030,"2b231e",.004)
	for x: float in [x0,x1]:
		for h: float in [y0+.10,y1-.10]:
			solid("steel",x,h,FACE+.03,.030,.030,.07,"3a332d",.003)
	solid("steel",m,y0-.035,FACE+.055,x1-x0+.10,.030,.14,"77756d",.004)

# 골목 남쪽에서 한 층 더 올라간 뒤채. 집의 낮은 지붕 위로 나온다.
func tower() -> void:
	begin(721)
	var front := wall
	const X0 := 5.70
	const X1 := 11.40
	const DEEP := 4.20
	# 뒤채의 나머지 세 면
	var side := func(origin: Vector3,along: Vector3,length: float,low: float) -> void:
		var x := front.basis*along
		wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),front*origin)
		patch("ribfar",Vector3(0,low,0),Vector3(length,0,0),Vector3(0,LOFT_TOP-low,0),Color(TIN).darkened(.06),.6,.0935)
	side.call(Vector3(X1,0,FACE),Vector3(0,0,-1),DEEP,4.6)
	side.call(Vector3(X0,0,-DEEP+FACE),Vector3(0,0,1),DEEP,5.4)
	side.call(Vector3(X1,0,-DEEP+FACE),Vector3(-1,0,0),X1-X0,5.4)
	wall = front
	var from := get_child_count()
	done("RearLoftSides_")
	for i in range(from,get_child_count()):
		(get_child(i) as GeometryInstance3D).visibility_range_begin = 0.
	# 길 쪽으로 낮아지는 함석 지붕, 처마널과 물받이
	begin(722)
	var m := (X0+X1)*.5
	var z := FACE-DEEP*.5
	solid("steel",m,LOFT_TOP+.34,z+.06,X1-X0+.34,.035,DEEP+.74,"6c5d4c",.004,Basis(Vector3.RIGHT,.115))
	for i in 15:
		solid("steel",lerpf(X0-.1,X1+.1,i/14.),LOFT_TOP+.368,z+.06,.030,.030,DEEP+.74,"5c4f41",.004,Basis(Vector3.RIGHT,.115))
	solid("wood",m,LOFT_TOP+.05,FACE+.02,X1-X0+.10,.14,.06,"43372c",.006)
	solid("wood",m,LOFT_TOP+.045,FACE+.355,X1-X0+.34,.11,.024,"3b3027",.005)
	patch("wood",Vector3(X0-.1,LOFT_TOP+.02,FACE),Vector3(X1-X0+.2,0,0),Vector3(0,.0,.36),Color("33291f"),.6)
	for x: float in [X0-.12,X1+.12]:
		solid("wood",x,LOFT_TOP+.30,z+.06,.026,.15,DEEP+.70,"3b3027",.005,Basis(Vector3.RIGHT,.115))
	# 낮은 앞채의 처마 밑 마감
	solid("wood",X0*.5,6.86,FACE+.03,X0+.2,.12,.06,"43372c",.006)
	pipe([Vector3(X0-.1,LOFT_TOP-.02,FACE+.40),Vector3(X1+.1,LOFT_TOP-.06,FACE+.40)],.048,"4a4038","steel",8)
	pipe([Vector3(X1-.10,LOFT_TOP-.06,FACE+.40),Vector3(X1-.10,LOFT_TOP-.42,FACE+.08),Vector3(X1-.10,3.0,FACE+.08)],.034,"6a6055","steel",8)
	done("RearLoft_")

# 도랑 옆에 선 전봇대(N306 H135·H180)
func pole(height: Callable) -> void:
	begin(730)
	const X := 9.62
	const Z := .67
	var p := wall*Vector3(X,0,Z)
	var ground := level(Vector2(p.x,p.z),height,{})
	var y := ground-BASE
	feet.append(Vector3(p.x,ground,p.z))
	pipe([Vector3(X,y-.2,Z),Vector3(X,y+2.05,Z)],.118,"7d8287","steel",18)
	pipe([Vector3(X,y+2.0,Z),Vector3(X,y+9.2,Z)],.106,"868a8d","steel",18)
	pipe([Vector3(X,y+1.98,Z),Vector3(X,y+2.06,Z)],.124,"6d7276","steel",18)
	# 노랑 검정 띠와 물에 바랜 종이
	for k in 6:
		pipe([Vector3(X,y+.30+k*.075,Z),Vector3(X,y+.375+k*.075,Z)],.1205,"8a7434" if k%2 else "35322e","plain",18)
	pipe([Vector3(X,y+.94,Z),Vector3(X,y+1.20,Z)],.1200,"a5a8a4","plain",18)
	for h: float in [2.9,4.6,6.4]:
		pipe([Vector3(X,y+h,Z),Vector3(X,y+h+.035,Z)],.113,"55595b","steel",18)
	# 발판 볼트, 가로대와 애자
	for k in 8:
		var s := 1. if k%2 else -1.
		solid("steel",X+s*.17,y+3.3+k*.45,Z,.16,.020,.020,"5a5d5e",.003)
	for h: float in [7.7,8.45]:
		solid("steel",X,y+h,Z+.10,.075,.075,1.35,"6b6f70",.005)
		for z: float in [-.50,.10,.70]:
			solid("tile",X,y+h+.10,Z+z,.075,.13,.075,"d5d3c8",.020)
	solid("steel",X-.02,y+6.0,Z+.22,.24,.52,.26,"73787a",.020)
	done("RearPole_")
	var gear := HareStreetProps.new()
	gear.name = "RearWires"
	add_child(gear)
	for item: Array in [[7.86,-.50,.018,.35],[7.86,.10,.018,.38],[7.86,.70,.018,.42],[8.60,.10,.022,.30]]:
		gear.wire(wall*Vector3(X,y+float(item[0]),Z+float(item[1])),wall*Vector3(-.4,6.55,.30+float(item[1])*.2),item[3],item[2])
	gear.finish()

# --- 골목 어귀 -------------------------------------------------------------

# 아케이드 처마와 골목 사이를 막은 반투명 골판(N306 H000·H315)
func mouth(world: Dictionary,height: Callable) -> void:
	var ends := {}
	for house: Dictionary in world.houses:
		if house.id=="B2559":
			face(house,3,BASE)
			ends.a = wall*Vector3(12.46,0,FACE)
			ends.pipe = [wall*Vector3(13.95,3.10,.60),wall*Vector3(14.42,3.02,.62)]
		elif house.id=="B2566":
			face(house,3,BASE)
			ends.c = wall*Vector3(1.52,0,FACE)
	var a: Vector3 = ends.a
	var c: Vector3 = ends.c
	var x := a.direction_to(c)
	var w := a.distance_to(c)
	wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),a)
	const LOW := 4.76
	const HIGH := 5.94
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const PITCH := .076
	var count := ceili(w/PITCH*6.)
	for i in count:
		var x0 := w*i/count
		var x1 := w*(i+1)/count
		var za := sin(x0/PITCH*TAU)*.010
		var zc := sin(x1/PITCH*TAU)*.010
		var rise := .10
		var pts := [Vector3(x0,LOW+rise*x0/w,za),Vector3(x1,LOW+rise*x1/w,zc),Vector3(x1,HIGH+rise*x1/w,zc),Vector3(x0,HIGH+rise*x0/w,za)]
		for k: int in [0,2,1,0,3,2]:
			var t := float(pts[k].x)/PITCH*TAU
			tool.set_normal(wall.basis*Vector3(-cos(t)*.010*TAU/PITCH,0,1).normalized())
			tool.add_vertex(wall*(pts[k] as Vector3))
	var film := StandardMaterial3D.new()
	film.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	film.albedo_color = Color(.60,.64,.61,.50)
	film.cull_mode = BaseMaterial3D.CULL_DISABLED
	film.roughness = .42
	film.backlight_enabled = true
	film.backlight = Color(.35,.37,.34)
	tool.set_material(film)
	var node := MeshInstance3D.new()
	node.name = "RearFilm"
	node.mesh = tool.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 90.
	add_child(node)
	begin(740)
	# 앞에 댄 납작쇠 두 줄과 못
	for y: float in [LOW+.20,HIGH-.24]:
		pipe([Vector3(0,y,.016),Vector3(w,y+.10,.016)],.012,"9fa39f","steel",6)
		for i in 9:
			var px := lerpf(.12,w-.12,i/8.)
			solid("steel",px,y+.10*px/w,.030,.034,.034,.010,"85898a",.004)
	pipe([Vector3(-.10,HIGH+.03,.05),Vector3(w+.12,HIGH+.15,.05)],.055,"3c4346","steel",12)
	solid("steel",w*.5,HIGH+.02,-.05,w,.05,.05,"4e5552",.004)
	# 왼쪽 끝에서 덧칸 지붕으로 내려오는 흰 홈통
	pipe([Vector3(-.02,HIGH,.09),Vector3(-.05,LOW+.4,.12),Vector3(-.12,3.22,.20)],.034,"a5aaa8","steel",10)
	done("RearFilm_")
	# 덧칸 지붕에서 기둥으로 가는 홈통(N301 H270). 기둥에 닿아 초록으로 칠한 관이 된다.
	var from: Array = ends.pipe
	wall = Transform3D(Basis.IDENTITY,Vector3(0,BASE,0))
	begin(741)
	var post := Vector3(MOUTH_POST.x,0,MOUTH_POST.y)
	var one := Vector3((from[0] as Vector3).x,(from[0] as Vector3).y-BASE,(from[0] as Vector3).z)
	# 카메라에서 보아 기둥의 왼쪽 앞에서 꺾인다.
	var elbow := Vector3(post.x+.02,3.14,post.z+.20)
	pipe([one,elbow,Vector3(elbow.x+.004,2.52,elbow.z)],.036,"3d4547","steel",14)
	pipe([Vector3(elbow.x+.004,2.56,elbow.z),Vector3(elbow.x+.01,2.04,elbow.z),Vector3(post.x+.04,1.70,post.z+.05),Vector3(post.x+.04,1.50,post.z+.03)],.045,"182c25","steel",14)
	for y: float in [2.54,2.06]:
		pipe([Vector3(elbow.x+.007,y-.03,elbow.z),Vector3(elbow.x+.007,y+.03,elbow.z)],.051,"14251f","steel",14)
	done("RearSpout_")
	wall = Transform3D.IDENTITY
