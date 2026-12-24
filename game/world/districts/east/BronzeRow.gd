extends "res://world/districts/east/PathHouse.gd"
## 큰길 남쪽의 좁은 삼층집 두 채(N158·N164). 옛 B2537 동쪽 절반과 B2538 자리다. 옛 벽은 tools/world/avenue_corner.py가 걷는다.
## 서쪽 집은 크림색 앞면에 옆이 구릿빛 골판이고, 아래층에 이발소(Barber.gd)가 그대로 들어 있다. 사진의 아래층은 살림집이다.
## 동쪽 집은 앞이 온통 구릿빛 골판이고 아래가 차고다. 차고 안과 뒷면은 지어냈다.
const BARBER_AT := Vector3(348.54,5.,-130.86)
const BARBER_OUT := Vector3(-.42405,0,-.9056)
const BARBER_X := Vector3(-.9056,0,.42405)
const BOX_EAST := Vector2(351.98,132.42)
const BOX_WEST := Vector2(348.86,131.06)
const COPPER := "4b3930"
const COPPER_LIT := "47302a"
## 볕을 정면으로 받는 서쪽 옆면은 더 짙은 값을 줘야 사진의 검은 밤색으로 보인다.
const COPPER_DEEP := "2b221e"
const SOOT := "24201e"
const PALE := "b3a68f"
const PALE_TRIM := "8d8069"
const RUST_IRON := "4a3a30"
const HOUSE_W := 4.02
const HOUSE_DEEP := 6.9

func build_row(village: Node3D,height: Callable) -> void:
	start(village,height)
	dice.seed = 1580
	cream_front()
	close("BronzeCream_")
	copper_side()
	close("BronzeSide_")
	garage_box(height)
	close("BronzeBox_")
	soot_house()
	close("BronzeSoot_")
	finish_coats()
	gear.finish()

# 벽 좌표의 네모 덩어리를 바깥 면만 세운다.
func hull(x0: float,x1: float,y0: float,y1: float,front: float,back: float,tint: String,skin := "skin_paint") -> void:
	solid(skin,(x0+x1)*.5,(y0+y1)*.5,(front+back)*.5,x1-x0,y1-y0,front-back,tint,.006)

func cream_front() -> void:
	wall = Transform3D(Basis(BARBER_X,Vector3.UP,BARBER_OUT),BARBER_AT)
	begin(1581)
	const Z := .10
	const TOP := 7.05
	const BELT := 3.42
	const W := HOUSE_W
	ledge(-.05,W,TOP-.02,1.7,.55)
	ledge(-.05,W,BELT-.05,.9,.4)
	# 이발소 앞면 둘레: 양쪽 기둥과 간판 위, 살창 뒤의 어두운 가게와 젖빛 천
	for pier: Array in [[-.06,.27],[3.73,W]]:
		plaster("skin_paint",[pier[0],pier[1],-.62,BELT],Z,PALE)
	plaster("skin_paint",[.27,3.73,2.25,BELT],Z-.03,PALE)
	plaster("skin_mud",[-.06,W,-.62,.03],Z-.02,"857d70")
	reveal("skin_paint",[.27,3.73,.03,2.25],Z,-.16,PALE_TRIM)
	patch("plain",Vector3(.27,.03,-.15),Vector3(3.46,0,0),Vector3(0,2.22,0),Color("24211c"),.4)
	for i in 4:
		var x := .30+.85*i
		curtain(x+.02,x+.80,.86,1.98,-.02,"cfc6ae",.11,.012,i*1.3)
		pane(x+.42,1.37,.085,.79,1.16)
		pane(x+.42,2.12,.085,.79,.15)
	# 이층: 가로로 이은 벽판, 창 하나와 녹슨 난간, 널어 둔 이불
	var window := [1.18,2.92,4.35,5.62]
	plaster("skin_paint",[-.06,W,BELT,TOP],Z,PALE,[window])
	reveal("skin_paint",window,Z,Z-.13,PALE_TRIM)
	for y: float in [4.10,5.02,5.94]:
		solid("plain",W*.5-.03,y,Z+.001,W+.05,.007,.003,"8b7f6a",.0008)
	solid("skin_paint",W*.5-.03,BELT,Z+.07,W+.14,.13,.22,PALE_TRIM,.010)
	solid("skin_mud",W*.5-.03,BELT+.075,Z+.07,W+.16,.022,.24,"6a6052",.004)
	# 지붕 난간벽의 테두리
	solid("skin_paint",W*.5-.03,TOP-.30,Z+.018,W+.06,.030,.035,"9d907a",.004)
	solid("steel",W*.5-.03,TOP+.03,Z-.09,W+.10,.055,.30,"6b6255",.006)
	patch("plain",Vector3(window[0],window[2],Z-.13),Vector3(window[1]-window[0],0,0),Vector3(0,window[3]-window[2],0),Color("2a2823"),.4)
	curtain(window[0]+.05,window[1]-.92,window[2]+.04,window[3]-.05,Z-.10,"7f9184",.10,.012)
	curtain(window[1]-.80,window[1]-.04,window[2]+.04,window[3]-.05,Z-.10,"56504a",.12,.012,1.)
	frame((window[0]+window[1])*.5,(window[2]+window[3])*.5,Z-.05,window[1]-window[0]-.06,window[3]-window[2]-.06,[.5],"5b4334","steel",.045)
	# 창 위의 작은 차양
	solid("steel",2.05,5.80,Z+.20,2.15,.022,.46,"57493d",.004,Basis(Vector3.RIGHT,.16))
	for x: float in [1.05,2.05,3.05]:
		pipe([Vector3(x,5.68,Z+.01),Vector3(x,5.76,Z+.36)],.008,"4a3e34","steel",6)
	for y: float in [4.40,5.02]:
		pipe([Vector3(.98,y,Z+.30),Vector3(3.12,y,Z+.30)],.014,RUST_IRON,"steel",8)
	for i in 19:
		var x := .98+i*2.14/18.
		pipe([Vector3(x,4.40,Z+.30),Vector3(x,5.02,Z+.30)],.0065,RUST_IRON,"steel",6)
	for x: float in [.98,3.12]:
		for y: float in [4.40,5.02]:
			pipe([Vector3(x,y,Z),Vector3(x,y,Z+.30)],.011,RUST_IRON,"steel",6)
	quilt(1.12,2.02,5.04,3.92,Z+.315)
	# 빗물관과 전선관, 실외기, 계량기
	pipe([Vector3(3.92,TOP-.1,Z+.05),Vector3(3.92,3.7,Z+.05)],.032,"7a6d5b","steel",10)
	pipe([Vector3(-.0,6.4,Z+.05),Vector3(-.0,-.3,Z+.05)],.036,"5a4032","steel",10)
	solid("steel",-.0,6.42,Z+.06,.16,.17,.15,"5a4032",.008)
	pipe([Vector3(2.55,TOP-.15,Z+.022),Vector3(2.55,5.98,Z+.022),Vector3(2.62,5.90,Z+.06),Vector3(2.66,5.93,Z+.10)],.013,"d0c8b4","plain",8)
	outdoor_unit(Vector3(.36,3.78,Z+.30))
	pipe([Vector3(.12,3.62,Z+.16),Vector3(.10,3.52,Z+.05),Vector3(.10,3.0,Z+.05)],.018,"cfc7b3","plain",8)
	for i in 3:
		pipe([Vector3(3.6-.9*i,TOP-.5-.2*i,Z+.02),Vector3(3.2-.9*i,5.4-.1*i,Z+.05),Vector3(3.66,3.52+.03*i,Z+.03)],.004,"25231f","plain",5)
	# 물러앉은 삼층과 옥상 난간
	hull(.05,W-.05,6.7,8.32,-1.75,-HOUSE_DEEP,"8d8576")
	patch("plain",Vector3(-.02,TOP-.42,Z-.02),Vector3(W,0,0),Vector3(0,0,-1.85),Color("6b675e"),.4)
	solid("steel",W*.5,8.42,-4.2,W+.24,.12,5.75,"3c352f",.012)
	solid("steel",W*.5,8.33,-1.45,W+.24,.05,.60,"4a4038",.006)
	patch("plain",Vector3(.4,7.15,-1.735),Vector3(2.9,0,0),Vector3(0,.98,0),Color("2b2c2b"),.4)
	frame(1.85,7.64,-1.70,2.9,.98,[.25,.5,.75],"9ba09f","steel",.04)
	for x: float in [.15,1.35,2.6,3.85]:
		pipe([Vector3(x,TOP,-.28),Vector3(x,7.85,-.28)],.014,"4b443c","steel",6)
	pipe([Vector3(.15,7.85,-.28),Vector3(3.85,7.85,-.28)],.014,"4b443c","steel",6)
	# 뒷벽과 동쪽 옆벽
	hull(-.05,W-.12,-.7,6.7,-.30,-HOUSE_DEEP,"8d8576")

# 난간에 넌 큰 수건 두 장. 가장자리에 푸른 줄이 있고 바람에 접혀 늘어진다.
func quilt(x0: float,x1: float,top: float,low: float,z: float) -> void:
	for n in 2:
		var left := lerpf(x0,x1,.52*n)
		var right := left+(x1-x0)*.47
		var hem := low+.16*n
		var at := func(i: int,j: int) -> Vector3:
			var t := i/28.
			var v := j/18.
			var fold := .024*sin(t*14.+n*2.+v*1.2)*(.25+v)+.012*sin(t*31.+n)*v
			var pull := .05*v*v*sin(t*PI)
			return Vector3(lerpf(left,right,t)+.02*sin(v*3.+n)*v-(t-.5)*.05*v,lerpf(top,hem,v)-pull,z+.02+fold+.03*v)
		var band := func(from: int,to: int,down: int,up: int,tint: String) -> void:
			var sheet := []
			for j in range(down,up+1):
				var line := []
				for i in range(from,to+1):
					line.append(at.call(i,j))
				sheet.append(line)
			drape(sheet,1.,Color(tint))
		var cloth: String = ["c7ccca","a9bcc6"][n]
		var stripe: String = ["6f8ea3","dfe2dd"][n]
		band.call(0,28,0,13,cloth)
		band.call(0,28,13,14,stripe)
		band.call(0,28,14,15,cloth)
		band.call(0,28,15,16,stripe)
		band.call(0,28,16,18,cloth)
		var back := []
		for j in 5:
			var line := []
			for i in 13:
				line.append(Vector3(lerpf(left,right,i/12.),top-.30*j/4.,z-.045))
			back.append(line)
		drape(back,1.,Color(cloth).darkened(.12))
		solid("cloth",(left+right)*.5,top+.004,z-.012,right-left,.018,.06,cloth,.006)
		for x: float in [left+.07,right-.07]:
			solid("plain",x,top+.03,z,.022,.07,.05,["c96f5c","dfe3e2"][n],.004)

func outdoor_unit(at: Vector3) -> void:
	solid("skin_paint",at.x,at.y,at.z,.74,.54,.27,"c3beb0",.018)
	for k in 9:
		var r := .035+.020*k
		var ring := []
		for i in 25:
			ring.append(Vector3(at.x-.10+cos(TAU*i/24.)*r,at.y+sin(TAU*i/24.)*r,at.z+.142))
		pipe(ring,.0028,"6d6b64","steel",5)
	patch("plain",Vector3(at.x-.32,at.y-.215,at.z+.137),Vector3(.44,0,0),Vector3(0,.43,0),Color("3a3a37"),.5)
	for x: float in [-.28,.28]:
		pipe([Vector3(at.x+x,at.y-.30,at.z-.32),Vector3(at.x+x,at.y-.30,at.z+.16)],.014,"8a857a","steel",6)
		pipe([Vector3(at.x+x,at.y-.62,at.z-.30),Vector3(at.x+x,at.y-.30,at.z+.12)],.010,"8a857a","steel",6)

# 주차장을 마주한 서쪽 옆면. x는 길에서 안쪽으로, z는 서쪽으로 잰다.
func copper_side() -> void:
	var corner := BARBER_AT+BARBER_X*HOUSE_W+BARBER_OUT*.10
	wall = Transform3D(Basis(-BARBER_OUT,Vector3.UP,BARBER_X),corner)
	begin(1582)
	const LOW := -.62
	const STEP := 4.75
	const PARAPET := 7.08
	const SET := 1.62
	const HIGH := 8.36
	const L := HOUSE_DEEP+.10
	ledge(0.,L,HIGH-.05,2.4,.35)
	ledge(0.,SET,STEP-.05,2.0,.45)
	var hole := [5.55,6.35,5.3,6.25]
	# 앞쪽 아랫단은 볕에 바래 붉고, 안쪽과 위는 검은 밤색이다.
	ribbed([0.,SET,LOW,STEP],.075,COPPER_LIT,[],.150,.014)
	ribbed([0.,SET,STEP,PARAPET],.045,"352824",[],.150,.014)
	ribbed([SET,L,LOW,HIGH],.055,COPPER_DEEP,[hole],.150,.014)
	solid("steel",SET*.5,STEP+.02,.085,SET+.04,.05,.09,"35291f",.004)
	solid("steel",SET*.5,PARAPET,.0,SET+.02,.06,.22,"4a3a30",.005)
	solid("steel",(SET+L)*.5,HIGH+.03,.02,L-SET+.06,.10,.20,"3a302a",.006)
	solid("steel",.0,(LOW+PARAPET)*.5,.045,.07,PARAPET-LOW,.11,"5a4334",.005)
	solid("steel",L,(LOW+HIGH)*.5,.02,.07,HIGH-LOW,.12,"3a302a",.005)
	solid("skin_mud",L*.5,LOW+.12,.05,L,.30,.10,"77716a",.010)
	patch("plain",Vector3(hole[0],hole[2],-.02),Vector3(hole[1]-hole[0],0,0),Vector3(0,hole[3]-hole[2],0),Color("2c2f30"),.4)
	frame((hole[0]+hole[1])*.5,(hole[2]+hole[3])*.5,.05,hole[1]-hole[0],hole[3]-hole[2],[.5],"8f9492","steel",.035)
	pipe([Vector3(L-.18,HIGH-.1,.13),Vector3(L-.18,LOW+.3,.13)],.034,"9b9a92","plain",10)
	for y: float in [1.2,3.4,5.6]:
		solid("steel",L-.18,y,.11,.10,.03,.08,"6d6a62",.003)
	# 접시 안테나와 버팀대
	pipe([Vector3(SET-.25,PARAPET+.02,.02),Vector3(SET-.25,PARAPET+.55,.02),Vector3(SET-.42,PARAPET+.62,.20)],.014,"8b8d8a","steel",8)
	var dish := Transform3D(Basis(Vector3.UP,.5)*Basis(Vector3.RIGHT,-.75),Vector3(SET-.50,PARAPET+.68,.30))
	for k in 5:
		for i in 20:
			var p := []
			var n := []
			for c: Vector2 in [Vector2(k,i),Vector2(k+1,i),Vector2(k+1,i+1),Vector2(k,i+1)]:
				var r := .045*c.x
				p.append(dish*Vector3(cos(TAU*c.y/20.)*r,sin(TAU*c.y/20.)*r,r*r*1.1))
				n.append(dish.basis.z)
			quad("plain",p,n,[Vector2.ZERO,Vector2(.05,0),Vector2(.05,.05),Vector2(0,.05)],Color("c9c7bd"))
	# 벽 밑의 화분에 심은 향나무
	for x: float in [-.32]:
		feet.append(wall*Vector3(x,-.5,.35))

# 주차장 안쪽의 검은 이층집(N164). 벽돌색 건물의 아랫도리를 가린다. 뒤쪽과 지붕은 지어냈다.
func soot_house() -> void:
	const FLOOR := 4.45
	const HIGH := 6.9
	var line := [Vector2(347.95,122.95),Vector2(347.78,121.36),Vector2(344.86,120.06),Vector2(347.22,113.80)]
	for k in 3:
		var a: Vector2 = line[k]
		var c: Vector2 = line[k+1]
		var u := Vector3(c.x-a.x,0,a.y-c.y).normalized()
		wall = Transform3D(Basis(u,Vector3.UP,u.cross(Vector3.UP)),Vector3(a.x,FLOOR,-a.y))
		begin(1590+k)
		var w := a.distance_to(c)
		ledge(0.,w,HIGH-.05,1.8,.35)
		var hole: Array = [[],[1.25,2.45,4.35,5.35],[1.3,2.5,4.3,5.3]][k]
		ribbed([0.,w,0.,HIGH],.03,SOOT,[hole] if hole else [],.100,.012)
		solid("steel",w*.5,HIGH+.04,-.04,w+.10,.10,.26,"1e1b19",.006)
		solid("skin_mud",w*.5,.13,.03,w,.26,.07,"5d5a53",.008)
		solid("steel",w-.02,HIGH*.5,.02,.07,HIGH,.09,"2a2422",.005)
		if hole:
			var mid: float = (hole[0]+hole[1])*.5
			patch("plain",Vector3(hole[0],hole[2],-.05),Vector3(hole[1]-hole[0],0,0),Vector3(0,hole[3]-hole[2],0),Color("25282a"),.4)
			curtain(hole[0]+.04,mid,hole[2]+.03,hole[3]-.04,-.035,"8d8b80",.10,.010,k*1.)
			frame(mid,(hole[2]+hole[3])*.5,.03,hole[1]-hole[0],hole[3]-hole[2],[.5],"9a9d9b","steel",.04)
			solid("steel",mid,hole[3]+.14,.22,hole[1]-hole[0]+.3,.022,.44,"2f2a27",.004,Basis(Vector3.RIGHT,.15))
		if k==1:
			# 이층 앞의 좁은 난간과 아래의 문
			solid("steel",w*.5,3.72,.34,w-.5,.09,.62,"37312d",.006)
			for i in 15:
				pipe([Vector3(.32+i*(w-.64)/14.,3.76,.62),Vector3(.32+i*(w-.64)/14.,4.62,.62)],.008,"4c4641","steel",6)
			pipe([Vector3(.30,4.62,.62),Vector3(w-.30,4.62,.62)],.016,"4c4641","steel",8)
			for x: float in [.30,w-.30]:
				pipe([Vector3(x,4.62,.62),Vector3(x,4.62,.04)],.014,"4c4641","steel",8)
			solid("steel",.85,1.02,.05,.80,1.98,.05,"4e4a45",.006)
			solid("steel",1.14,1.0,.085,.03,.12,.03,"8d8f8c",.004)
			outdoor_unit(Vector3(2.35,.36,.30))
		if k==2:
			pipe([Vector3(.35,HIGH-.1,.09),Vector3(.35,.2,.09)],.034,"8f8d85","plain",10)
	# 옆 차고와의 좁은 틈을 막은 함석 판
	var gap := Vector3(-.65,0,.30).normalized()
	wall = Transform3D(Basis(gap,Vector3.UP,gap.cross(Vector3.UP)),Vector3(345.27,FLOOR,-119.25))
	begin(1595)
	ribbed([0.,.74,-.1,2.3],.02,"3a3532",[],.100,.012)
	solid("steel",.37,2.32,.0,.78,.05,.08,"2a2624",.004)
	# 평평한 지붕
	wall = Transform3D(Basis.IDENTITY,Vector3.ZERO)
	var top := FLOOR+HIGH-.06
	var up := Vector3.UP
	var far := [Vector2(353.6,116.6),Vector2(352.4,123.6)]
	for ring: Array in [[far[0],line[1],line[2],line[3]],[far[0],far[1],line[0],line[1]]]:
		quad("plain",ring.map(func(p: Vector2) -> Vector3: return Vector3(p.x,top,-p.y)),[up,up,up,up],ring,Color("3b3a37"))

func garage_box(height: Callable) -> void:
	var from := Vector3(BOX_EAST.x,0,-BOX_EAST.y)
	var to := Vector3(BOX_WEST.x,0,-BOX_WEST.y)
	var u := (to-from).normalized()
	var out := u.cross(Vector3.UP)
	var mid := (from+to)*.5+out*.35
	var floor_y: float = height.call(Vector2(mid.x,mid.z))
	if not is_finite(floor_y):
		floor_y = 4.55
	from.y = floor_y
	wall = Transform3D(Basis(u,Vector3.UP,out),from)
	begin(1583)
	var w := (to-from-Vector3.UP*(to.y-from.y)).length()
	const HEAD := 2.42
	const TOP := 9.05
	const DEEP := 7.3
	const Z := .16
	ledge(0.,w,TOP-.05,2.2,.30)
	# 앞면: 넓은 골판에 세로 이음이 다섯 줄
	ribbed([0.,w,HEAD,TOP],Z,COPPER,[],.150,.014)
	for i in 6:
		solid("steel",.02+i*(w-.04)/5.,(HEAD+TOP)*.5,Z+.010,.022,TOP-HEAD,.016,"7b6658",.002)
	solid("steel",w*.5,TOP+.04,Z-.10,w+.08,.10,.34,"3a2e27",.006)
	solid("steel",w*.5,HEAD-.02,Z-.02,w+.04,.09,.16,"35291f",.005)
	# 옆벽: 서쪽은 크림색 회벽, 동쪽은 앞과 같은 골판
	hull(.02,w-.02,HEAD,TOP,Z-.03,-DEEP,"a99a78")
	for side: float in [0.,w]:
		solid("steel",side+(.05 if side==0. else -.05),HEAD*.5-.1,Z-.10,.16,HEAD+.2,.30,"54382b",.006)
	# 차고 속
	patch("skin_mud",Vector3(0,.012,Z),Vector3(w,0,0),Vector3(0,0,-4.6),Color("4a4844"),.3)
	patch("plain",Vector3(0,0,-4.4),Vector3(w,0,0),Vector3(0,HEAD,0),Color("171513"),.4)
	patch("plain",Vector3(.03,0,Z),Vector3(0,0,-4.4-Z),Vector3(0,HEAD,0),Color("2a2521"),.4)
	patch("plain",Vector3(w-.03,0,-4.4),Vector3(0,0,4.4+Z),Vector3(0,HEAD,0),Color("2a2521"),.4)
	patch("plain",Vector3(0,HEAD-.07,-4.4),Vector3(w,0,0),Vector3(0,0,4.4+Z),Color("1d1a17"),.4)
	hull(0.,w,0.,HEAD,-4.42,-DEEP,"5c4a3f")
	for k in 4:
		solid("wood",.42,.45+k*.52,-2.7,.52,.035,1.9,"5a4c3d",.004)
	for z: float in [-1.8,-2.7,-3.6]:
		solid("wood",.66,1.15,z,.05,2.1,.05,"4d4134",.004)
	for i in 9:
		var y := .47+.52*(i%4)
		solid(["cloth","plain","wood"][i%3],.42,y+.15,-1.95-.19*i,.34,.27,.17,["6a7a80","8a7a5c","9a5b43","59624f","a39a88"][i%5],.012)
	# 접어 여닫는 철문이 낮게 닫혀 있다.
	for i in 12:
		var x0 := .12+i*(w-.24)/12.
		var x1 := .12+(i+1)*(w-.24)/12.
		pipe([Vector3(x0,.10,Z+.02),Vector3(x1,.98,Z+.02)],.009,"a5a8a5","steel",6)
		pipe([Vector3(x0,.98,Z+.035),Vector3(x1,.10,Z+.035)],.009,"a5a8a5","steel",6)
		pipe([Vector3(x0,.06,Z+.028),Vector3(x0,1.04,Z+.028)],.013,"b4b7b3","steel",8)
	pipe([Vector3(w-.12,.06,Z+.028),Vector3(w-.12,1.10,Z+.028)],.020,"b4b7b3","steel",8)
	# 철문에 매단 작은 표지 두 장(글자 없음)
	for x: float in [.52,.84]:
		solid("skin_paint",x,.74,Z+.058,.27,.22,.006,"cfcdc2",.002)
		solid("plain",x,.74,Z+.0625,.20,.035,.002,"8a8f90",.0005)
		for side: float in [-.10,.10]:
			pipe([Vector3(x+side,.84,Z+.058),Vector3(x+side,.985,Z+.045)],.002,"8b8d8a","plain",5)
	# 지붕 뒤로 보이는 주황색 회벽의 박공
	const G := -2.2
	hull(.5,w+1.2,TOP-1.2,TOP+.15,G,G-4.2,"b0703f")
	for i in 14:
		var y := TOP+.15+i*.075
		var cut := i/14.
		solid("skin_paint",lerpf(.5,w+1.2,.5),y+.037,G-2.1,(w+.7)*(1.-cut),.075,4.2,"b0703f",.002)
	for side: float in [-1.,1.]:
		var c := (w+1.7)*.5
		var half := (w+.7)*.5
		var slope := atan2(1.08,half)
		solid("steel",c+side*half*.5,TOP+.15+.54+.06,G-2.0,Vector2(half,1.08).length()+.35,.09,4.8,"4a4a47",.010,Basis(Vector3.BACK,-side*slope))
	for i in 5:
		feet.append(wall*Vector3(.1+i*(w-.2)/4.,0,.02))
