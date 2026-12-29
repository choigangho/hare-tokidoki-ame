extends "res://pixel/homes/Room.gd"
## 서예 교실 夕坂書道教室의 안쪽. 봉당에 아이들 신발이 늘어섰고, 한 단 오르면 긴 앉은뱅이책상이 세 줄이다.
## 왼쪽에서는 아이들이 붓을 들고, 오른쪽 큰 창 앞에서는 선생님이 붉은 먹으로 동그라미를 그려 준다. 창 너머는 광장과 상점가, 바다다.
const F := .35
const WAY := [-.05,Vector2(1.7,2.3),Vector2(1.4,1.0),Vector2(1.35,-.8),Vector2(1.3,-2.2),Vector2(1.1,-3.9),Vector2(1.0,-2.0),Vector2(-.1,-.9),Vector2(-2.4,-.9),Vector2(-4.4,-.9),Vector2(-1.0,-.9),Vector2(1.3,-2.1),Vector2(2.6,-1.0),Vector2(4.4,-.9),Vector2(2.6,-1.0),Vector2(1.4,-2.1),Vector2(1.35,-.8),Vector2(1.4,1.0),Vector2(3.0,1.35),Vector2(5.1,1.4),Vector2(5.75,-.3),Vector2(5.1,1.4),Vector2(3.0,1.35),Vector2(1.7,2.3)]
const FLOORS := [[.55,2.15,-1.80,.25,.0,.0],[-4.7,4.7,-4.15,-.35,F,F],[.35,2.65,.1,1.95,0.,0.],[2.55,3.65,.22,2.1,0.,0.],[3.55,6.05,.22,2.6,0.,0.],[5.25,6.05,-4.4,.4,0.,0.]]
const STUFF := [[-1.75,-.45,-4.5,-1.62],[-3.2,-1.90,-4.5,-1.62],[-4.9,-3.35,-4.5,-1.62],[2.35,4.4,-3.25,-1.65],[4.2,4.9,-4.5,-3.3],[3.4,4.75,.7,1.45],[2.55,3.75,.2,.75],[4.4,6.1,1.9,2.6],[5.2,5.7,-3.4,-1.85],[-.9,.05,-4.5,-3.9]]

func furnish() -> void:
	ambient = 1.5
	ways = FLOORS
	blocks = STUFF
	shell_()
	entry()
	pupils()
	teacher()
	lights()

func shade() -> void:
	for x: float in [-4.5,-2.2]:
		town.face("bs_win",Vector3(x,2.32,-.12),Vector3.RIGHT,Vector3.DOWN,Vector2(1.8,.92),Vector2.ZERO,null,Vector2i.ONE,true)
	town.face("bs_win",Vector3(3.02,2.25,-.12),Vector3.RIGHT,Vector3.DOWN,Vector2(1.4,1.2),Vector2.ZERO,null,Vector2i.ONE,true)
	for i in 2:
		town.face("bs_door%d"%i,Vector3(.45+i*.9,2.10,-.12),Vector3.RIGHT,Vector3.DOWN,Vector2(.9,2.10),Vector2.ZERO,null,Vector2i.ONE,true)
	town.face("bs_win",Vector3(4.96,2.35,-.85),Vector3.FORWARD,Vector3.DOWN,Vector2(2.85,1.35),Vector2.ZERO,null,Vector2i.ONE,true)

# ---- 벽과 바닥
func shell_() -> void:
	for i in 6:
		for j in 4:
			var x := -4.95+i*1.65
			var z := -4.43+j*1.0775
			if j==3 and i in [3,4]:      # 봉당 자리
				continue
			town.face("ch_tatami",Vector3(x,F,z),Vector3.RIGHT,Vector3.BACK,Vector2(1.65,1.0775),Vector2.ZERO,null,Vector2i.ONE,true)
	flat_("bs_wood",-.02,.42,-1.72,-.1,F+.002)      # 봉당 둘레의 마루
	flat_("bs_wood",2.28,3.32,-1.72,-.1,F+.002)
	flat_("bs_wood",-.02,3.32,-1.95,-1.68,F+.003)
	flat_("ch_earth",.42,2.28,-1.70,-.05,.004)
	bit("bs_dark",Vector3(1.35,0,-1.72),Vector3(1.90,F,.05))
	for x: float in [.42,2.28]:
		bit("bs_dark",Vector3(x,0,-.9),Vector3(1.62,F,.05),PI*.5)
	bit("bs_wood",Vector3(1.35,0,-1.52),Vector3(1.3,.17,.30))
	flat_("ch_ceil",-4.96,4.96,-4.45,-.1,CEIL,true)
	end_("bs_room",-4.43,-4.95,4.95,F,CEIL,true)
	side_("bs_room",-4.95,-4.43,-.12,F,CEIL,false)
	for k: Array in [[-4.95,-4.5,F,CEIL],[-2.7,-2.2,F,CEIL],[-.4,.45,0.,CEIL],[2.25,3.02,0.,CEIL],[4.42,4.95,F,CEIL],[-4.5,-2.7,F,1.40],[-4.5,-2.7,2.32,CEIL],[-2.2,-.4,F,1.40],[-2.2,-.4,2.32,CEIL],[.45,2.25,2.10,CEIL],[3.02,4.42,F,1.05],[3.02,4.42,2.25,CEIL]]:
		end_("bs_room",-.12,k[0],k[1],k[2],k[3],false)
	for k: Array in [[-4.43,-3.70,F,CEIL],[-.85,-.12,F,CEIL],[-3.70,-.85,F,1.0],[-3.70,-.85,2.35,CEIL]]:
		side_("bs_room",4.95,k[0],k[1],k[2],k[3],true)
	# 벽 밑동에 덧바른 연습 종이
	town.face("bs_koshi",Vector3(-4.94,F+.69,-4.42),Vector3.RIGHT,Vector3.DOWN,Vector2(9.88,.6875))
	town.face("bs_koshi",Vector3(-4.94,F+.69,-.13),Vector3.FORWARD,Vector3.DOWN,Vector2(4.3,.6875),Vector2(2.,0))
	town.face("bs_koshi",Vector3(-.02,F+.69,-.13),Vector3.LEFT,Vector3.DOWN,Vector2(4.92,.6875),Vector2(1.,0))
	# 기둥과 인방
	for k: Array in [[-4.90,-4.38],[-4.90,-.17],[-1.65,-4.38],[1.65,-4.38],[4.90,-4.38],[4.90,-.17],[.0,-.17],[2.62,-.17],[-2.45,-.17]]:
		bit("bs_wood",Vector3(k[0],F if k[0]<-.1 or k[1]<-1. else 0.,k[1]),Vector3(.12,CEIL-F if k[0]<-.1 or k[1]<-1. else CEIL,.12))
	bit("bs_wood",Vector3(0,2.36,-4.40),Vector3(9.9,.09,.06))
	bit("bs_wood",Vector3(0,2.37,-.15),Vector3(9.9,.09,.06))
	for x: float in [-1.65,1.65]:
		bit("bs_wood",Vector3(x,2.52,-2.27),Vector3(4.3,.20,.14),PI*.5)
	# 창틀
	for k: Array in [[-4.5,-2.7,1.40,2.32],[-2.2,-.4,1.40,2.32],[3.02,4.42,1.05,2.25]]:
		bit("bs_wood",Vector3((k[0]+k[1])*.5,k[2]-.05,-.10),Vector3(k[1]-k[0]+.14,.05,.24))
		for x: float in [k[0],k[1]]:
			bit("bs_wood",Vector3(x,k[2],-.07),Vector3(.05,k[3]-k[2],.16))
	bit("bs_wood",Vector3(4.92,.95,-2.275),Vector3(3.0,.05,.26),PI*.5)
	for z: float in [-3.70,-2.75,-1.80,-.85]:
		bit("bs_wood",Vector3(4.98,1.0,z),Vector3(.06,1.35,.10),PI*.5)

# ---- 봉당
func entry() -> void:
	bit("bs_door0",Vector3(1.80,.0,-.06),Vector3(.90,2.08,.035))      # 한 짝은 열려 있다
	bit("bs_door1",Vector3(1.88,.0,-.11),Vector3(.90,2.08,.035))
	for k: Array in [[0,.68,-1.10,.1],[1,.98,-1.16,-.12],[2,.72,-.72,.35],[3,2.08,-1.12,.05],[4,2.05,-.70,-.2],[0,1.92,-1.42,.0]]:
		lay("bs_kutsu%d"%k[0],Vector3(k[1],.012 if k[2]>-1.4 else .012,k[2]),k[3])
	town.loose("umbrellas",Vector3(.56,.0,-.32)).scale = Vector3.ONE*.55
	for k: Array in [[0,2.62,-1.30],[1,2.95,-1.36],[0,3.25,-1.30]]:
		town.crate("bs_bag%d"%k[0],"bs_dark",Vector3(k[1]+.0,F,-.36),.16,PI+.1*(k[1]-2.9))
	works([[4,2.42,1.95],[6,2.72,1.93]],-.135,true)

func works(list: Array,z: float,back := false) -> void:      # 벽에 붙인 글씨 [번호, x, 위 높이]
	for k: Array in list:
		var s: Vector2 = town.extent("bs_work%d"%k[0])*1.12
		town.face("bs_work%d"%k[0],Vector3(k[1]+(s.x*.5 if back else -s.x*.5),k[2],z),Vector3.LEFT if back else Vector3.RIGHT,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)

# ---- 아이들 자리
func desk(at: Vector3,long: float) -> void:      # 긴 쪽이 z
	bit("bs_wood",at+Vector3(0,.25,0),Vector3(long,.035,.44),PI*.5)
	town.face("bs_desk",at+Vector3(.22,.287,-long*.5),Vector3.BACK,Vector3.LEFT,Vector2(long,.44),Vector2.ZERO,null,Vector2i.ONE,true)
	for z: float in [-long*.5+.14,long*.5-.14]:
		bit("bs_dark",at+Vector3(0,0,z),Vector3(.36,.25,.05),PI*.5)

func place(n: int,at: Vector3,way := 1.) -> void:      # 종이의 위가 +x (way 가 -1 이면 -x)
	var title := "bs_marked" if n<0 else "bs_place%d"%n
	var s: Vector2 = town.extent(title)
	town.face(title,at+Vector3(s.y*.5*way,.292,-s.x*.5*way),Vector3.BACK*way,Vector3.LEFT*way,s,Vector2.ZERO,null,Vector2i.ONE,true)

func pupils() -> void:
	for x: float in [-.80,-2.25,-3.70]:
		desk(Vector3(x,F,-3.0),2.62)
	for k: Array in [["bskid0_write",0,-.80,-3.66,.0],["bskid3_write",1,-.80,-2.36,.3],["bskid1_write",2,-2.25,-3.60,.5],["bskid0_write",0,-3.70,-2.40,.55],["bskid1_write",1,-3.70,-3.66,.15]]:
		seat(Vector3(k[2]-.50,F,k[3]),len(k[0])%3)
		place(k[1],Vector3(k[2],F,k[3]+.12))
		town.actor(k[0],Vector3(k[2]-.50,F+.03,k[3]),PI*.5,k[4])
	seat(Vector3(-2.75,F,-2.36),1)      # 선생님께 간 아이의 빈자리
	place(3,Vector3(-2.25,F,-2.24))
	# 줄에 널어 말리는 글씨
	bit("bs_dark",Vector3(-1.55,2.115,-4.18),Vector3(6.5,.012,.012))
	bit("bs_dark",Vector3(-4.72,2.115,-2.3),Vector3(4.1,.012,.012),PI*.5)
	for i in 17:
		var s: Vector2 = town.extent("bs_work0")*1.08
		var n := (i*7+2)%10
		town.face("bs_work%d"%n,Vector3(-4.55+i*.37,2.11,-4.17+.02*(i%2)),Vector3.RIGHT,Vector3(0,-1,.05*((i*3)%4-1.5)).normalized(),s,Vector2.ZERO,null,Vector2i.ONE,true)
		bit("bw_wood",Vector3(-4.55+i*.37+s.x*.5,2.08,-4.17),Vector3(.016,.06,.03))
	for i in 9:
		var s: Vector2 = town.extent("bs_work0")*1.08
		town.face("bs_work%d"%((i*3+1)%10),Vector3(-4.71,2.11,-.75-i*.40),Vector3.FORWARD,Vector3(.05*((i*3)%4-1.5),-1,0).normalized(),s,Vector2.ZERO,null,Vector2i.ONE,true)
	works([[3,-2.45,2.05]],-.24,true)
	# 방바닥에 펴 놓은 갓 쓴 글씨
	for k: Array in [[7,-.10,-3.55,1.5],[9,-.12,-3.05,1.7]]:
		lay("bs_work%d"%k[0],Vector3(k[1],F+.006,k[2]),k[3],1.1)

func seat(at: Vector3,n: int) -> void:
	var title := "ch_zabu2" if n==1 else "ch_zabu"
	bit(title,at,Vector3(.46,.03,.46))
	town.face(title,at+Vector3(-.23,.032,-.23),Vector3.RIGHT,Vector3.BACK,Vector2(.46,.46),Vector2.ZERO,null,Vector2i.ONE,true)

# ---- 선생님 자리
func teacher() -> void:
	desk(Vector3(3.30,F,-2.45),1.45)
	place(-1,Vector3(3.30,F,-2.45),-1.)
	seat(Vector3(3.92,F,-2.45),1)
	town.actor("bsteacher_mark",Vector3(3.92,F+.03,-2.45),-PI*.5,0.)
	seat(Vector3(2.68,F,-2.45),0)
	town.actor("bskid2_show",Vector3(2.68,F+.03,-2.45),PI*.5,.1)
	town.loose("ch_cup",Vector3(3.42,F+.29,-1.90))
	# 뒷벽: 족자, 붓걸이, 선반, 시계
	town.face("bs_scroll",Vector3(2.35,2.28,-4.41),Vector3.RIGHT,Vector3.DOWN,town.extent("bs_scroll"))
	town.loose("ch_flower",Vector3(3.22,F,-4.22))
	town.crate("bs_shelf","bs_dark",Vector3(4.22,F,-4.24),.34)
	bit("bs_wood",Vector3(.75,F,-4.24),Vector3(1.5,.42,.32))
	town.crate("bs_brushes","bs_dark",Vector3(.45,F+.42,-4.24),.02,0.,true)
	town.loose("ch_pot",Vector3(1.22,F+.42,-4.22))
	works([[0,.05,2.22],[8,.42,2.22],[2,.79,2.22],[5,1.16,2.22]],-4.40)
	town.crate("bs_clock","bs_dark",Vector3(4.86,2.36,-2.275),.05,-PI*.5)
	for k: Array in [["plant0",-1.15,.36],["plant2",-3.45,.40]]:      # 창턱의 화분
		town.loose(k[0],Vector3(4.86,1.0,k[1])).scale = Vector3.ONE*k[2]

func lights() -> void:
	for k: Array in [[-3.0,-2.6,1.55,4.6],[.6,-2.6,1.35,4.4],[3.4,-2.5,1.2,3.8]]:
		bit("bw_hood",Vector3(k[0],2.40,k[1]),Vector3(1.15,.07,.24))
		bit("bs_dark",Vector3(k[0],2.47,k[1]),Vector3(1.15,.03,.26))
		for s: float in [-.4,.4]:
			bit("bs_dark",Vector3(k[0]+s,2.5,k[1]),Vector3(.012,CEIL-2.5,.012))
		town.lamp(Vector3(k[0],2.18,k[1]),"ffe2b4",k[2],k[3])
	town.lamp(Vector3(1.35,1.9,-.7),"ffc888",.7,2.6)
	# 길 쪽 창으로 드는 저녁볕
	for x: float in [-3.6,-1.3,3.7]:
		var sun := SpotLight3D.new()
		sun.transform = Transform3D(Basis.IDENTITY,Vector3(x+1.0,4.6,5.5)).looking_at(Vector3(x-.2,.6,-2.9),Vector3.UP)
		sun.spot_range = 12.
		sun.spot_angle = 7.5
		sun.spot_attenuation = .3
		sun.light_color = Color("ffae62")
		sun.light_energy = 2.8
		sun.light_cull_mask = ROOM
		room.add_child(sun)

func covers(p: Vector3) -> bool:
	if p.y>4.2 or p.y<-1.0 or p.x<-5.1 or p.x>6.3 or p.z<-4.6:
		return false
	return p.z<.02 or p.x>.32 and p.z<(1.8 if p.x<2.6 else 2.2 if p.x<3.6 else 2.85)
