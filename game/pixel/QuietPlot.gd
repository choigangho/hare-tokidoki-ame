extends "res://pixel/QuietPrint.gd"
# 의원 동쪽의 텃밭과 그 앞길(QuietLife.gd 가 부른다). 돌담 위의 남향 땅을 세 단으로 고르고, 의원과 이웃집들이 이랑 하나씩을 나눠 짓는다.
# 장마가 갠 유월 끝이라 토마토는 막 익고 감자와 양파는 캐는 중이다. 돌담 h·i·j·k 는 midway1.json 의 plot, 그림과 사람은 own/plot.py.
# 자리: u 는 x 그대로, d 는 -z(산 쪽이 양수). 서쪽 단이 가장 높고 동쪽으로 갈수록 80 cm 씩 낮다.
const X0 := -53.1
const X1 := -49.5
const X2 := -46.9
const X3 := -43.9
const T1 := 15.90
const T2 := 15.10
const T3 := 14.30
const BACK_G := 78.7
const STAIR_G := Vector2(-46.85,-45.75)      # 길에서 오르는 돌계단
const FOOT_G := 71.47
const RISE_G := 8
const FACE_G := [[-54.86,69.95],[-53.2,70.0],[-52.4,70.25],[-51.2,70.7],[-49.5,71.1],[-46.9,71.4],[-45.75,71.5],[-43.9,71.67],[-41.,72.12],[-38.,72.35],[-35.5,72.4]]
const ROAD_G := [[-54.9,14.54],[-54.,14.51],[-53.,14.46],[-52.,14.38],[-51.,14.11],[-50.,13.86],[-49.,13.61],[-48.,13.37],[-47.,13.13],[-46.,12.89],[-45.,12.65],[-44.,12.41],[-43.,12.19],[-42.,12.01],[-41.,11.85],[-40.,11.70],[-39.,11.54],[-38.,11.38],[-37.,11.23],[-36.,11.04],[-35.,10.79]]
const SOUTH_G := [[-54.9,67.55],[-54.,67.70],[-44.2,69.55],[-43.2,69.12],[-42.,69.10],[-41.,69.28],[-39.,69.48],[-37.,69.70],[-35.,69.86]]      # 길의 바다 쪽 끝(d)
const REAR := [[-53.1,16.21],[-52.,16.23],[-51.,16.28],[-50.,16.26],[-49.5,16.23],[-48.5,16.14],[-47.5,16.02],[-46.9,15.93],[-46.,15.70],[-45.,15.13],[-44.4,14.63],[-43.9,14.25]]
const BANK_G := [[-43.9,13.56],[-43.,13.42],[-42.,13.32],[-41.,13.27],[-40.,13.27],[-39.,13.30],[-38.,13.32],[-37.,13.30],[-36.,13.22],[-35.5,13.1]]
const TOPS := [[-43.9,13.40],[-41.,12.95],[-38.,12.55],[-35.5,12.10]]
# 이랑: x0, x1, d0, d1, 단의 높이
const BEDS := [[-52.75,-49.85,71.35,72.05,T1],[-52.75,-49.85,72.85,73.45,T1],[-49.2,-47.2,71.75,72.45,T2],[-49.2,-47.2,72.8,73.45,T2],[-45.45,-44.15,71.95,72.55,T3],[-49.2,-47.2,76.7,77.4,T2],[-46.6,-44.3,76.6,77.3,T3]]
var life_leaf := {}      # 잎 그림마다 놓을 자리
var tapes: Array = []
var strings: Array = []

static func line_(list: Array,x: float) -> float:
	for i in list.size()-1:
		if x<=list[i+1][0]: return remap(maxf(x,list[i][0]),list[i][0],list[i+1][0],list[i][1],list[i+1][1])
	return list[-1][1]
static func face_g(x: float) -> float: return line_(FACE_G,x)
static func holes() -> Array:      # 옛 비탈을 걷어 낼 조각들
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for p: Array in FACE_G:
		if p[0]<=X3: a.append(Vector2(p[0],-p[1]+1.1))      # 옛 돌담의 밑동까지. 새 길바닥이 덮는다
		if p[0]>=X3: b.append(Vector2(p[0],-p[1]+1.0))
	a.append_array([Vector2(X3,-BACK_G),Vector2(X0,-BACK_G),Vector2(X0,-71.2),Vector2(-54.86,-71.2)])
	b.append_array([Vector2(-35.5,-74.2),Vector2(X3,-74.2)])
	var dye: GDScript = load("res://pixel/QuietDye.gd")
	return dye.pieces(a)+dye.pieces(b)
static func covers(x: float,z: float) -> bool: return x>X0-.6 and x<X3+.3 and z<-69. and z>-79.3 or x>=X3 and x<-34.5 and z<-69. and z>-74.6
static func step_g(x: float,z: float) -> float:      # 상관없는 자리는 NAN
	var d := -z
	if x<-54.86 or x>-35.: return NAN
	var f := face_g(x)
	if d<f:
		return line_(ROAD_G,x) if d>f-1.1 else NAN
	if x>X3: return -INF if d<74.2 else NAN
	if x<X0: return 16.0 if d>f+.30 and d<71.2 else NAN if d>=71.2 else -INF
	if d>BACK_G: return NAN
	if x>STAIR_G.x and x<STAIR_G.y and d<FOOT_G+RISE_G*.27+.02: return line_(ROAD_G,-46.3)+(T3-line_(ROAD_G,-46.3))*ceilf((d-FOOT_G)/.27)/RISE_G if x>STAIR_G.x+.08 and x<STAIR_G.y-.08 else -INF
	if d<f+.35 or d>BACK_G-.15: return -INF
	for b: Array in BEDS:
		if x>b[0]-.05 and x<b[1]+.05 and d>b[2]-.05 and d<b[3]+.05: return -INF
	if x<X1: return T1
	if x<X1+.84 and d>73.8 and d<74.8: return T1-.2*(floorf((x-X1)/.28)+1.)
	if x<X2: return T2 if x>X1+.12 else -INF
	if x<X2+.84 and d>74.3 and d<75.2: return T2-.2*(floorf((x-X2)/.28)+1.)
	return T3 if x>X2+.12 and x<X3-.2 else -INF

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 1406
	start(life.village,Vector3.ZERO,0.)
	road_g()
	walls_g()
	ground_g()
	for i in BEDS.size(): ridge_(BEDS[i],i)
	crops()
	shed()
	rest_g()
	tape_()
	bank_g()
	for title: String in life_leaf: life.quiet.scatter(title,life_leaf[title])

# --- 앞길: 네거리의 바닥을 동쪽 끝까지 잇는다 ----------------------------------------------
func road_g() -> void:
	var n := 40
	for i in n:
		var a := lerpf(-54.80,-35.1,float(i)/n)
		var b := lerpf(-54.80,-35.1,float(i+1)/n)
		var ya := line_(ROAD_G,a)+.03
		var yb := line_(ROAD_G,b)+.03
		var v := [Vector3(a,ya,-face_g(a)),Vector3(b,yb,-face_g(b)),Vector3(b,yb,-line_(SOUTH_G,b)),Vector3(a,ya,-line_(SOUTH_G,a))]
		kit.quad("mw_road",v,v.map(func(q: Vector3) -> Vector2: return Vector2(q.x+112.2,q.z+72.)))
		if dice.randf()<.8 and (a>STAIR_G.y or b<STAIR_G.x):      # 담 밑의 풀
			var o := Vector3(a+dice.randf()*.4,0.,0.)
			o = Vector3(o.x,line_(ROAD_G,o.x)+.02,-face_g(o.x)+.10)
			town.loose(["qt_grass0","qt_fern","qt_fern","mw_weed2"][dice.randi()%4],o).scale = Vector3.ONE*dice.randf_range(.35,.75)
		if a>-43.4:      # 바다 쪽의 낮은 턱
			var s := [Vector3(a,ya+.12,-line_(SOUTH_G,a)-.02),Vector3(b,yb+.12,-line_(SOUTH_G,b)-.02),Vector3(b,yb+.12,-line_(SOUTH_G,b)+.18),Vector3(a,ya+.12,-line_(SOUTH_G,a)+.18)]
			kit.quad("mw_cope",s,[Vector2(a+60.,.1),Vector2(b+60.,.1),Vector2(b+60.,.3),Vector2(a+60.,.3)])
			kit.quad("mw_cope",[s[1],s[0],s[0]+Vector3.DOWN*.13,s[1]+Vector3.DOWN*.13],[Vector2(b+60.,.02),Vector2(a+60.,.02),Vector2(a+60.,.15),Vector2(b+60.,.15)])
			kit.quad("hu_conc",[s[3],s[2],s[2]+Vector3.DOWN*1.9,s[3]+Vector3.DOWN*1.9],[Vector2(a+60.,0),Vector2(b+60.,0),Vector2(b+60.,1.9),Vector2(a+60.,1.9)])

# --- 돌담과 단 --------------------------------------------------------------
func walls_g() -> void:
	var mason: RefCounted = midway.new()
	mason.town = town
	mason.kit = kit
	for part: Dictionary in midway.data().east.plot: mason.wall(part)
	kit.stand(Vector3.ZERO,0.)
	# 단과 단 사이, 동쪽 끝, 뒤의 돌담
	for k: Array in [[X1,T2-.1,T1+.05],[X2,12.5,T2+.05],[X3,12.3,T3+.05]]:
		kit.flank("kh_stone",k[0],k[1],k[2],face_g(k[0])+.05,BACK_G,1.)
		var gap: Array = {X1:[73.8,74.8],X2:[74.3,75.2],X3:[90.,91.]}[k[0]]
		kit.box("mw_cope",k[0]-.20,k[0]+.03,k[2]-.08,k[2]+.02,face_g(k[0])+.1,minf(gap[0],BACK_G))
		if gap[1]<BACK_G: kit.box("mw_cope",k[0]-.20,k[0]+.03,k[2]-.08,k[2]+.02,gap[1],BACK_G)
	kit.flank("kh_stone",STAIR_G.y,12.5,T3+.05,FOOT_G,FOOT_G+RISE_G*.27,-1.)
	kit.box("mw_cope",STAIR_G.y-.02,STAIR_G.y+.20,T3-.02,T3+.07,FOOT_G+.05,FOOT_G+RISE_G*.27)
	kit.flank("kh_stone",X0,T1-.1,16.0,71.0,75.4,1.)      # 윗마당에서 들어오는 어귀는 트여 있다
	kit.flank("kh_stone",X0,T1-.1,16.24,75.4,BACK_G,1.)
	kit.box("mw_cope",X0-.22,X0+.02,16.0,16.26,75.4,BACK_G)
	for i in REAR.size()-1:
		var a: Array = REAR[i]
		var b: Array = REAR[i+1]
		var low: float = T1 if b[0]<=X1 else T2 if b[0]<=X2 else T3
		kit.quad("kh_stone",[kit.p(a[0],a[1]+.05,BACK_G),kit.p(b[0],b[1]+.05,BACK_G),kit.p(b[0],low-.1,BACK_G),kit.p(a[0],low-.1,BACK_G)],[Vector2(a[0]+60.,-a[1]),Vector2(b[0]+60.,-b[1]),Vector2(b[0]+60.,-low),Vector2(a[0]+60.,-low)])
		kit.quad("mw_cope",[kit.p(a[0],a[1]+.05,BACK_G+.22),kit.p(b[0],b[1]+.05,BACK_G+.22),kit.p(b[0],b[1]+.05,BACK_G-.03),kit.p(a[0],a[1]+.05,BACK_G-.03)],[Vector2(a[0]+60.,.1),Vector2(b[0]+60.,.1),Vector2(b[0]+60.,.35),Vector2(a[0]+60.,.35)])
	# 길에서 오르는 계단
	var y0 := line_(ROAD_G,-46.3)
	for i in RISE_G:
		var y := y0+(T3-y0)*(i+1)/RISE_G
		kit.box("mw_cope",STAIR_G.x-.03,STAIR_G.y,y-.6,y,FOOT_G+i*.27,FOOT_G+i*.27+.30)
	rail_g([Vector3(STAIR_G.y+.09,T3+.05,-FOOT_G-.12),Vector3(STAIR_G.y+.09,T3+.05,-FOOT_G-2.05)],.82)
	# 단을 오르내리는 돌 세 칸씩
	for k: Array in [[X1,T2,73.8,74.8],[X2,T3,74.3,75.2]]:
		for i in 3: kit.box("mw_cope",k[0]-.02,k[0]+.28*(3-i),k[1]-.1,k[1]+.2*(i+1),k[2],k[3])

func rail_g(ps: Array,high: float) -> void:
	for p: Vector3 in ps: stick("mw_pipe",p+Vector3.DOWN*.03,p+Vector3.UP*high,.048)
	for i in ps.size()-1: stick("mw_pipe",ps[i]+Vector3.UP*high,ps[i+1]+Vector3.UP*high,.042)

func ground_g() -> void:
	var lay_ := func(title: String,x0: float,x1: float,y: float,near: float,far: float) -> void:      # near 가 음수면 담을 따라간다
		var n := maxi(1,ceili((x1-x0)/.8))
		for i in n:
			var a := lerpf(x0,x1,float(i)/n)
			var b := lerpf(x0,x1,float(i+1)/n)
			var da := face_g(a)+.2 if near<0. else near
			var db := face_g(b)+.2 if near<0. else near
			kit.quad(title,[kit.p(a,y,far),kit.p(b,y,far),kit.p(b,y,db),kit.p(a,y,da)],[Vector2(a+60.,-far+90.),Vector2(b+60.,-far+90.),Vector2(b+60.,-db+90.),Vector2(a+60.,-da+90.)])
	lay_.call("vg_conc",-54.86,X0,16.0,-1.,71.2)
	lay_.call("gd_path",X0,X1,T1,-1.,BACK_G)
	lay_.call("gd_path",X1,X2,T2,-1.,BACK_G)
	lay_.call("gd_path",X2,STAIR_G.y,T3,FOOT_G+RISE_G*.27,BACK_G)
	lay_.call("gd_path",STAIR_G.y,X3,T3,-1.,BACK_G)
	# 담 끝의 낮은 대울. 키가 낮아 길에서는 밭이 그대로 보인다
	for k: Array in [[-54.7,-49.6,16.04],[-49.4,-47.0,15.24],[-45.6,-44.0,14.44]]:
		var n := ceili((k[1]-k[0])/1.25)
		for i in n+1:
			var u := lerpf(k[0],k[1],float(i)/n)
			stick("dy_pole",kit.p(u,k[2]-.1,face_g(u)+.12),kit.p(u,k[2]+.34,face_g(u)+.12),.034)
			if i<n:
				var w := lerpf(k[0],k[1],float(i+1)/n)
				stick("dy_pole",kit.p(u,k[2]+.30,face_g(u)+.12),kit.p(w,k[2]+.30,face_g(w)+.12),.026)
	for i in 46:      # 가장자리의 풀. 다니는 길에는 없다
		var x := dice.randf_range(X0+.1,X3-.2)
		var y: float = T1 if x<X1-.1 else T2 if x<X2-.1 else T3
		if absf(x-X1)<.2 or absf(x-X2)<.95: continue
		var d := BACK_G-.12-dice.randf()*.12 if i%3 else face_g(x)+.30
		if i%3==0 and x>STAIR_G.x-.1 and x<STAIR_G.y+.3: continue
		town.loose(["mw_weed0","mw_weed1","mw_weed2","qt_grass0"][dice.randi()%4],kit.p(x,y,d)).scale = Vector3.ONE*dice.randf_range(.4,.8)

# 이랑 하나: 옆이 비스듬한 흙 두둑. 이름표는 가운뎃길 쪽 끝에 꽂는다
func ridge_(b: Array,k: int) -> void:
	const H := .17
	var n := ceili((b[1]-b[0])/.5)
	var y: float = b[4]
	for i in n:
		var u0 := lerpf(b[0],b[1],float(i)/n)
		var u1 := lerpf(b[0],b[1],float(i+1)/n)
		var h0 := H+.025*sin(u0*7.+k)
		var h1 := H+.025*sin(u1*7.+k)
		var t := [Vector2(u0+60.,0),Vector2(u1+60.,0),Vector2(u1+60.,.4),Vector2(u0+60.,.4)]
		kit.quad("gd_soil",[kit.p(u0,y+h0,b[3]-.12),kit.p(u1,y+h1,b[3]-.12),kit.p(u1,y+h1,b[2]+.12),kit.p(u0,y+h0,b[2]+.12)],t)
		kit.quad("gd_soil",[kit.p(u0,y+h0,b[2]+.12),kit.p(u1,y+h1,b[2]+.12),kit.p(u1,y-.02,b[2]-.03),kit.p(u0,y-.02,b[2]-.03)],t)
		kit.quad("gd_soil",[kit.p(u1,y+h1,b[3]-.12),kit.p(u0,y+h0,b[3]-.12),kit.p(u0,y-.02,b[3]+.03),kit.p(u1,y-.02,b[3]+.03)],t)
	for e: Array in [[b[0],-.06,-1.],[b[1],.06,1.]]:
		var q := [kit.p(e[0],y+H,b[2]+.12),kit.p(e[0],y+H,b[3]-.12),kit.p(e[0]+e[1],y-.02,b[3]+.03),kit.p(e[0]+e[1],y-.02,b[2]-.03)]
		if e[2]<0.: q = [q[1],q[0],q[3],q[2]]
		kit.quad("gd_soil",q,[Vector2(0,0),Vector2(.5,0),Vector2(.5,.2),Vector2(0,.2)])

func tag(n: int,u: float,y: float,d: float,north: bool) -> void:
	stick("wb_pine",kit.p(u,y,d),kit.p(u,y+.62,d),.030)
	const W := .36
	const HI := .25
	var s: Vector2 = town.extent("gd_tag%d"%n)
	var e := -.018 if not north else .018
	var q := [kit.p(u-W*.5,y+.66,d+e),kit.p(u+W*.5,y+.66,d+e),kit.p(u+W*.5,y+.66-HI,d+e),kit.p(u-W*.5,y+.66-HI,d+e)]
	if north: q = [q[1],q[0],q[3],q[2]]
	kit.quad("gd_tag%d"%n,q,[Vector2(0,0),Vector2(s.x,0),s,Vector2(0,s.y)])
	kit.box("wb_pine",u-W*.5,u+W*.5,y+.66-HI,y+.66,d-.013,d+.013)

# --- 작물 -----------------------------------------------------------------
# 잎 한 장. out 은 잎 끝이 가는 쪽
func blade(title: String,o: Vector3,out: Vector3,big: float) -> void:
	var up := (out+Vector3(dice.randfn()*.25,dice.randfn()*.2,dice.randfn()*.25)).normalized()
	var n := (Vector3.UP*.8+Vector3(dice.randfn(),0.,dice.randfn())*.5)
	n = (n-up*n.dot(up)).normalized()
	var x := up.cross(n).normalized()
	if title not in life_leaf: life_leaf[title] = []
	life_leaf[title].append(Transform3D(Basis(x*big,up*big,n*big),o+up*town.extent(title).y*.5*big))

func ball(title: String,o: Vector3,r: float,long := 1.) -> void: kit.turn(title,o,[[r*long,.0],[r*.7*long,r*.72],[.0,r],[-r*.7*long,r*.72],[-r*long,.0]],7)

func round_(a: float) -> Vector3: return Vector3(cos(a),0.,sin(a))

func tomato(o: Vector3,high: float,k: int) -> void:
	stick("dy_pole",o+Vector3.DOWN*.1,o+Vector3.UP*(high+.22),.026)
	stick("gd_cuke",o+Vector3(.03,0,0),o+Vector3(.02,high,.01),.020)
	for i in int(high*44.):
		var t := (i+dice.randf())/(high*44.)
		var a := i*2.4
		blade("gd_ltom",o+Vector3.UP*high*(.06+.94*t)+round_(a)*.05*(1.-t*.4),round_(a)+Vector3.UP*(.25-.55*(1.-t)),dice.randf_range(.75,1.1)*(1.-.35*t))
	for i in 4:      # 송이마다 아래가 먼저 익는다
		var y := high*(.20+.21*i)
		var a := i*2.1+k
		var c := o+Vector3.UP*y+round_(a)*.125
		stick("gd_cuke",o+Vector3.UP*(y+.05),c+Vector3.UP*.04,.010)
		for j in 3-int(i>2):
			var title: String = "gd_red" if i*3+j<7 else "gd_orange" if i*3+j<9 else "gd_green"
			ball(title,c+Vector3(.045*cos(j*2.1),-.035*j,.045*sin(j*2.1)),.040-.005*float(i>2))

func net(u0: float,u1: float,y: float,d: float,high: float) -> void:      # 오이와 완두가 타는 그물
	for u: float in [u0,(u0+u1)*.5,u1]: stick("dy_pole",kit.p(u,y-.1,d),kit.p(u,y+high+.1,d),.032)
	stick("dy_pole",kit.p(u0-.1,y+high,d),kit.p(u1+.1,y+high,d),.028)
	life.cloth("gd_net",kit.p(u0,y+high,d),Vector3.RIGHT,Vector3.DOWN,Vector2(u1-u0,high-.1))

func cucumber(u0: float,u1: float,y: float,d: float,high: float) -> void:
	net(u0,u1,y,d,high)
	var n := roundi((u1-u0)/.36)
	for i in n:
		var u := lerpf(u0+.12,u1-.12,float(i)/maxi(n-1,1))
		var top := high*dice.randf_range(.82,1.)
		var was: Vector3 = kit.p(u,y,d)
		for j in range(1,9):
			var now: Vector3 = kit.p(u+.06*sin(j*1.3+i),y+top*j/8.,d-.02)
			stick("gd_cuke",was,now,.016)
			for s in 5:
				var side_ := 1. if s%2 else -1.
				blade("gd_lvine",was.lerp(now,s/5.)+Vector3(dice.randfn()*.05,0.,side_*.02),Vector3(dice.randfn()*.8,-.15+dice.randfn()*.3,side_*.9),dice.randf_range(.7,1.05)*(1.-.03*j))
			was = now
		for j in 3:
			var o: Vector3 = kit.p(u+dice.randf_range(-.12,.12),y+top*(.30+.2*j),d+(.06 if j%2 else -.07))
			kit.turn("gd_cuke",o,[[.10,.006],[.085,.017],[-.07,.019],[-.095,.006]],6)
			if j==2 or dice.randf()<.5: blade("gd_bloom",o+Vector3.UP*.18,Vector3(0,.3,1. if j%2==0 else -1.),1.)

func eggplant(o: Vector3) -> void:
	stick("dy_pole",o+Vector3(.03,-.1,0),o+Vector3(-.02,.78,0),.020)
	for i in 5:
		var a := TAU*i/5.+dice.randf()
		var tip := o+round_(a)*.20+Vector3.UP*dice.randf_range(.42,.68)
		stick("gd_nasu",o+Vector3.UP*.12,tip,.016)
		for j in 9: blade("gd_lnas",(o+Vector3.UP*.12).lerp(tip,.35+.08*j),round_(a+dice.randfn()*1.1)+Vector3.UP*dice.randf_range(-.3,.5),dice.randf_range(.65,1.))
		if i<3:
			var c := o.lerp(tip,.7)+round_(a)*.09
			c.y = o.y+.27+.06*i
			kit.turn("gd_green",c,[[.085,.006],[.078,.022],[.055,.024]],6)
			kit.turn("gd_nasu",c,[[.06,.020],[.02,.028],[-.05,.036],[-.085,.024],[-.10,.0]],8)

func crops() -> void:
	# 가장 높은 단의 담 쪽: 의원의 토마토. 길에서 올려다보면 하늘에 붉은 열매가 걸린다
	for i in 7: tomato(kit.p(-52.5+i*.40,T1+.15,71.70),dice.randf_range(1.15,1.4),i)
	life.later.append(["gd_elder_tie",kit.p(-51.12,T1,72.36),0.])
	tag(0,-49.95,T1+.12,72.22,true)
	# 같은 단의 안쪽: 양파. 반은 뽑아 줄지어 말린다
	for i in 9:
		var o: Vector3 = kit.p(-52.6+i*.14,T1+.16,73.0+.26*(i%2))
		ball("gd_onion",o+Vector3.UP*.01,.042,.9)
		for j in 5: blade("gd_lnegi",o+Vector3.UP*.03,round_(j*1.3)*(.5 if i<5 else 1.6)+Vector3.UP*.9,dice.randf_range(.7,.95))
	for i in 13:
		var o: Vector3 = kit.p(-51.15+i*.095,T1+.20,73.10+.02*(i%3))
		ball("gd_onion",o,.043,.9)
		for j in 3: blade("gd_lnegi",o+Vector3(0,.0,-.03),Vector3(dice.randfn()*.18,-.02,-1.),.7)
	tag(5,-52.9,T1,73.62,true)
	# 가운데 단: 가지, 그리고 캐는 중인 감자
	for i in 4: eggplant(kit.p(-48.95+i*.52,T2+.15,72.10))
	tag(2,-47.05,T2+.05,72.55,true)
	for i in 3:
		var o: Vector3 = kit.p(-49.0+i*.32,T2+.16,73.12)
		for j in 26: blade("gd_ltom",o+round_(j*2.4)*.05+Vector3.UP*.05*(j%4),round_(j*2.4)+Vector3.UP*dice.randf_range(.1,1.1),dice.randf_range(.8,1.15))
	for i in 17:
		var o: Vector3 = kit.p(dice.randf_range(-47.95,-47.3),T2+.19,dice.randf_range(72.92,73.34))
		ball("gd_potato",o,dice.randf_range(.026,.044),.8)
	for i in 5: ball("gd_soil",kit.p(-47.9+i*.15,T2+.15,73.1+.1*(i%2)),.09,.6)
	tag(3,-47.05,T2,73.60,true)
	# 감자를 담는 나무 상자와 꽂아 둔 쇠스랑
	box_(-48.62,T2,75.75,.16)
	fork(kit.p(-47.62,T2+.10,73.22))
	# 가운데 단의 안쪽: 오이
	cucumber(-49.1,-47.3,T2+.14,77.05,1.62)
	tag(1,-47.05,T2,76.5,false)
	# 가장 낮은 단: 담 쪽은 채송화와 토마토 둘, 안쪽은 완두. 끝물이라 아래 꼬투리가 여물었다
	for i in 3: tomato(kit.p(-45.2+i*.42,T3+.15,72.25),dice.randf_range(.8,1.05),i+3)
	net(-46.5,-44.4,T3+.14,76.95,1.35)
	for i in 9:
		var u := -46.4+i*.24
		var top := dice.randf_range(1.0,1.36)
		for j in 26:
			var y := top*(j+.5)/26.
			var s := 1. if j%2 else -1.
			blade("gd_lpea",kit.p(u+.05*sin(y*7.+i),T3+.14+y,76.95-.02*s),Vector3(dice.randfn(),.25+dice.randfn()*.3,s*.8),dice.randf_range(.8,1.15))
			if j%5==2: blade("gd_pod",kit.p(u+.07*sin(y*5.),T3+.14+y,76.95-.05*s),Vector3(dice.randfn()*.2,-1.,s*.25),1.)
	tag(4,-44.15,T3,76.4,false)

func box_(u: float,y: float,d: float,fill: float) -> void:      # 캔 감자가 담긴 상자
	for k: Array in [[u,u+.75,d,d+.02],[u,u+.75,d+.36,d+.38],[u,u+.02,d,d+.38],[u+.73,u+.75,d,d+.38]]: kit.box("gd_crate",k[0],k[1],y,y+.30,k[2],k[3])
	kit.flat("gd_potato",u+.02,u+.73,d+.02,d+.36,y+fill)
	for i in 26: ball("gd_potato",kit.p(u+.07+(i%7)*.10,y+fill+.02+dice.randf()*.05,d+.07+.08*(i%4)),dice.randf_range(.034,.05),.8)

func fork(o: Vector3) -> void:
	stick("wb_pine",o+Vector3.UP*.30,o+Vector3(.05,1.12,.12),.032)
	stick("wb_pine",o+Vector3(-.02,1.12,.12),o+Vector3(.12,1.12,.12),.030)
	stick("cf_iron",o+Vector3(-.10,.30,.0),o+Vector3(.10,.30,.0),.022)
	for i in 4: stick("cf_iron",o+Vector3(-.10+i*.067,.30,.0),o+Vector3(-.10+i*.067,-.02,-.02),.014)

# --- 연장 헛간, 빗물 통 ----------------------------------------------------------
func shed() -> void:
	const A := -52.95
	const B := -51.25
	const F0 := 76.75
	const F1 := 78.45
	var y := T1
	kit.box("mw_cope",A-.05,B+.05,y-.05,y+.10,F0-.05,F1)
	var door := Rect2(A+.18,y+.10,.86,1.72)
	kit.stand(Vector3.ZERO,0.)
	kit.punched("gd_board",A,B,y+.10,y+2.12,F0,[door],y+2.12)
	kit.flank("gd_board",A,y+.1,y+1.92,F0,F1,-1.)
	kit.flank("gd_board",B,y+.1,y+1.92,F0,F1,1.)
	for u: float in [A,B]:      # 옆벽 위의 세모
		var q := [kit.p(u,y+2.12,F0),kit.p(u,y+1.92,F1),kit.p(u,y+1.92,F0)]
		kit._tri("gd_board",q,[Vector2(0,0),Vector2(1.7,.2),Vector2(0,.2)],Vector3.LEFT if u==A else Vector3.RIGHT)
	kit.flank("gd_board",A+.03,y+.1,y+1.95,F0+.03,F1-.05,1.)
	kit.flank("gd_board",B-.03,y+.1,y+1.95,F0+.03,F1-.05,-1.)
	kit.punched("gd_board",A,B,y+.1,y+1.95,F1-.05,[],y+2.)
	kit.flat("wb_pine",A,B,F0,F1,y+.105)
	for k: Array in [[door.position.x-.05,door.position.x],[door.end.x,door.end.x+.05]]: kit.box("wb_pine",k[0],k[1],y+.1,door.end.y+.05,F0-.03,F0+.03)
	kit.box("wb_pine",door.position.x-.05,door.end.x+.05,door.end.y,door.end.y+.05,F0-.03,F0+.03)
	# 양철 지붕. 뒤로 기울어 있다
	var r := [kit.p(A-.14,y+1.95,F1+.08),kit.p(B+.14,y+1.95,F1+.08),kit.p(B+.14,y+2.20,F0-.32),kit.p(A-.14,y+2.20,F0-.32)]
	kit.quad("hu_tin",r,[Vector2(0,0),Vector2(1.98,0),Vector2(1.98,2.1),Vector2(0,2.1)])
	kit.quad("wb_pine",[r[1]+Vector3.DOWN*.03,r[0]+Vector3.DOWN*.03,r[3]+Vector3.DOWN*.03,r[2]+Vector3.DOWN*.03],[Vector2(0,0),Vector2(1.98,0),Vector2(1.98,2.1),Vector2(0,2.1)])
	kit.box("wb_pine",A-.14,B+.14,y+2.10,y+2.19,F0-.335,F0-.30)
	# 안: 선반의 끈과 화분, 벽에 건 연장
	kit.box("wb_pine",A+.05,B-.05,y+1.02,y+1.06,F1-.42,F1-.06)
	for i in 4: kit.turn("ot_pot_clay",kit.p(A+.3+i*.30,y+1.06,F1-.24),[[.13,.05],[.13,.075],[.0,.055]],8)
	for i in 3: stick("wb_pine",kit.p(A+.35+i*.24,y+.12,F1-.30+.02*i),kit.p(A+.40+i*.24,y+1.0,F1-.45),.030)
	kit.box("sl_ivory",B-.62,B-.18,y+.11,y+.40,F1-.55,F1-.15)
	town.lamp(kit.p(A+.75,y+1.75,F0+.55),"ffc98a",.55,2.4)
	ball("cf_bulb",kit.p(A+.75,y+1.80,F0+.55),.035)
	stick("cf_iron",kit.p(A+.75,y+1.83,F0+.55),kit.p(A+.75,y+2.05,F0+.55),.010)
	# 문 옆: 밀짚모자 둘, 기대 놓은 괭이와 갈퀴, 장화 두 켤레, 물뿌리개
	for k: Array in [[B-.38,1.52,.40],[B-.22,1.18,.34]]: board("gd_hat",Rect2(k[0]-k[2]*.5,y+k[1]-k[2]*.5,k[2],k[2]),F0-.035)
	for k: Array in [[B-.52,1.45,.0],[B-.10,1.62,.02]]: stick("wb_pine",kit.p(k[0],y,F0-.22),kit.p(k[0]+.04,y+k[1],F0-.02),.030)
	kit.box("cf_iron",B-.62,B-.42,y+1.40,y+1.44,F0-.08,F0-.01)
	kit.box("cf_iron",B-.20,B+.02,y+.0,y+.05,F0-.26,F0-.20)
	for k: Array in [[A+1.14,"pz_green",.27],[A+1.29,"pz_green",.27]]: boot(kit.p(k[0],y,F0-.36),k[1],k[2])
	for k: Array in [[A+.02,"hu_tinb",.22],[A+.16,"hu_tinb",.22]]: boot(kit.p(k[0],y,F0-.30),k[1],k[2])
	can_(kit.p(A+1.62,y,F0-.62),"hu_tinb")
	# 빗물 통: 지붕 물받이에서 관이 내려온다
	stick("mw_pipe",kit.p(B+.12,y+1.97,F1+.02),kit.p(A-.10,y+2.0,F1+.02),.06)
	stick("mw_pipe",kit.p(B+.12,y+1.98,F1+.0),kit.p(B+.38,y+1.02,F1-.28),.05)
	kit.turn("gd_drum",kit.p(B+.40,y+.08,F1-.32),[[.86,.27],[.86,.30],[.60,.30],[.58,.31],[.56,.30],[.30,.30],[.28,.31],[.26,.30],[.0,.29]],16)
	town.face("dy_water",kit.p(B+.12,y+.88,F1-.04),Vector3.RIGHT,Vector3.BACK,Vector2(.56,.56))
	kit.turn("dy_water",kit.p(B+.40,y+.08,F1-.32),[[.80,.0],[.80,.275]],16)
	for e: float in [.16,.55]: kit.box("ot_granite",B+e,B+e+.12,y,y+.08,F1-.55,F1-.08)
	stick("cf_brass",kit.p(B+.40,y+.22,F1-.62),kit.p(B+.40,y+.20,F1-.72),.03)

func boot(o: Vector3,title: String,high: float) -> void:
	kit.turn(title,o,[[high,.040],[high,.052],[.06,.046],[.0,.048]],9)
	kit.box(title,o.x-.046,o.x+.046,o.y,o.y+.075,-o.z-.15,-o.z+.02)
	kit.box("sl_ivory",o.x-.050,o.x+.050,o.y,o.y+.018,-o.z-.155,-o.z+.05)

func can_(o: Vector3,title: String) -> void:      # 물뿌리개
	kit.turn(title,o,[[.24,.0],[.24,.10],[.0,.115]],12)
	stick(title,o+Vector3(.10,.06,0),o+Vector3(.34,.30,0),.030)
	kit.turn(title,o+Vector3(.35,.29,0),[[.05,.0],[.05,.05],[.0,.018]],9)
	stick(title,o+Vector3(-.10,.20,0),o+Vector3(-.02,.34,0),.018)
	stick(title,o+Vector3(-.02,.34,0),o+Vector3(.09,.24,0),.018)

# --- 평상: 오이 그물 곁의 그늘. 엮은 양파를 매달아 말린다 --------------------------------------
func rest_g() -> void:
	const A := -50.88
	const B := -49.78
	const D0 := 75.7
	const D1 := 77.5
	# 빗물 통 앞으로 놓은 낮은 마루
	for u: float in [A+.06,B-.12]:
		for d: float in [D0+.08,D1-.16]: kit.box("wb_pine",u,u+.07,T1,T1+.34,d,d+.07)
	kit.box("wb_pine",A,B,T1+.32,T1+.40,D0,D1)
	kit.quad("gd_mat",[kit.p(A+.04,T1+.412,D1-.05),kit.p(A+.04,T1+.412,D0+.05),kit.p(B-.04,T1+.412,D0+.05),kit.p(B-.04,T1+.412,D1-.05)].map(func(q: Vector3) -> Vector3: return q),[Vector2(0,0),Vector2(1.7,0),Vector2(1.7,.62),Vector2(0,.62)])
	# 쟁반: 보리차 주전자와 잔 둘, 막 딴 토마토
	kit.box("cf_red",A+.30,A+.72,T1+.41,T1+.43,D0+.45,D0+.75)
	kit.turn("cf_brass",kit.p(A+.42,T1+.43,D0+.62),[[.17,.0],[.16,.03],[.13,.075],[.04,.085],[.0,.06]],12)
	stick("cf_brass",kit.p(A+.36,T1+.50,D0+.62),kit.p(A+.29,T1+.57,D0+.62),.020)
	stick("cf_iron",kit.p(A+.36,T1+.56,D0+.62),kit.p(A+.48,T1+.64,D0+.62),.012)
	for k: Array in [[.58,.54],[.64,.66]]: kit.turn("sl_ivory",kit.p(A+k[0],T1+.43,D0+k[1]),[[.02,.024],[.075,.030],[.075,.034],[.0,.024]],9)
	for i in 5: ball("gd_red" if i<4 else "gd_orange",kit.p(A+.80+.075*(i%3),T1+.45,D0+.52+.08*(i/3)),.040)
	town.face("gd_hat",kit.p(A+.52,T1+.425,D1-.32),Vector3.RIGHT,Vector3.BACK,Vector2(.42,.42),Vector2.ZERO,null,Vector2i.ONE,true)
	# 대나무 시렁과 매단 양파
	for u: float in [A-.02,B+.02]:
		for d: float in [D0-.02,D1]: stick("dy_pole",kit.p(u,T1-.05,d),kit.p(u,T1+2.05,d),.045)
	for u: float in [A-.02,B+.02]: stick("dy_pole",kit.p(u,T1+2.0,D0-.2),kit.p(u,T1+2.04,D1+.2),.038)
	for i in 5: stick("dy_pole",kit.p(A-.2,T1+2.04,D0+.02+i*.44),kit.p(B+.2,T1+2.05,D0+.02+i*.44),.026)
	var sh: Vector2 = town.extent("fy_sudare")
	kit.quad("fy_sudare",[kit.p(A-.12,T1+2.09,D1+.1),kit.p(B+.12,T1+2.09,D1+.1),kit.p(B+.12,T1+2.08,D0+.5),kit.p(A-.12,T1+2.08,D0+.5)],[Vector2(0,0),Vector2(sh.x,0),sh,Vector2(0,sh.y)])
	for i in 4:
		var s: Vector2 = town.extent("fy_onion")
		var node := Node3D.new()
		town.stage.add_child(node)
		node.position = kit.p(A+.12+i*.28,T1+2.02,D0+.02)
		node.rotation.y = .3*(i-1.5)
		for k in 2:
			var part: MeshInstance3D = town.loose("fy_onion",Vector3.ZERO,false)
			part.reparent(node,false)
			part.position = Vector3(0,-s.y,0)
			part.rotation.y = PI*.5*k
		life.bath.hung.append([node,.05,i*.8])

# --- 새 쫓는 반짝이 줄. 바람에 꼬이며 번쩍인다 -------------------------------------------
func tape_() -> void:
	for k: Array in [[-52.85,-49.70,T1+1.90,71.70],[-49.3,-47.05,T2+1.36,72.10],[-45.62,-44.05,T3+1.62,72.25],[-52.85,-49.70,T1+.98,73.55]]:
		for u: float in [k[0],k[1]]: stick("dy_pole",kit.p(u,k[2]-1.95 if k[2]-1.95>12. else k[2]-1.5,k[3]),kit.p(u,k[2]+.06,k[3]),.030)
		strings.append([kit.p(k[0],k[2],k[3]),kit.p(k[1],k[2],k[3])])
	var total := 0
	for s: Array in strings: total += int((s[0] as Vector3).distance_to(s[1])/.12)
	for side_ in 2:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var f := 1. if side_==0 else -1.
		town.face("gd_tape%d"%side_,Vector3(-.06,.016*f,0.),Vector3.RIGHT,Vector3.DOWN*f,Vector2(.122,.032),Vector2.ZERO,tool,Vector2i.ONE,true)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = tool.commit()
		many.instance_count = total
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = town.skin("gd_tape%d"%side_)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		town.stage.add_child(node)
		tapes.append(many)
	tick(0.)

func tick(now: float) -> void:
	if town.eye and town.eye.position.distance_to(Vector3(-49.,16.,-72.))>45. and now>0.: return
	var i := 0
	for k in strings.size():
		var a: Vector3 = strings[k][0]
		var b: Vector3 = strings[k][1]
		var n := int(a.distance_to(b)/.12)
		for j in n:
			var t := (j+.5)/n
			var hang_ := 4.*t*(1.-t)
			var o := a.lerp(b,t)+Vector3.DOWN*.10*hang_+Vector3.BACK*sin(now*1.7+k+t*4.)*.05*hang_
			var spin := j*.55+sin(now*1.1+k)*2.2+now*(1.2+.3*k)
			var pose := Transform3D(Basis(Vector3.RIGHT,spin),o)
			for m: MultiMesh in tapes: m.set_instance_transform(i,pose)
			i += 1

# --- 동쪽 이웃집 앞의 둑: 낮은 돌담 위의 풀과 수국 ---------------------------------------------
func bank_g() -> void:
	for i in 14:
		var a := lerpf(X3,-35.5,i/14.)
		var b := lerpf(X3,-35.5,(i+1)/14.)
		var ya := line_(TOPS,a)-.06
		var yb := line_(TOPS,b)-.06
		var v := [Vector3(a,line_(BANK_G,a),-74.2),Vector3(b,line_(BANK_G,b),-74.2),Vector3(b,yb,-face_g(b)-.2),Vector3(a,ya,-face_g(a)-.2)]
		kit.quad("sl_lush",v,v.map(func(q: Vector3) -> Vector2: return Vector2(q.x+60.,q.z+80.)))
		for j in 5:
			var t := dice.randf()
			var x := lerpf(a,b,dice.randf())
			var o := Vector3(x,lerpf(line_(TOPS,x)-.06,line_(BANK_G,x),t),lerpf(-face_g(x)-.3,-74.2,t))
			town.loose(["qt_grass0","qt_grass1","qt_fern","mw_weed0"][dice.randi()%4],o).scale = Vector3.ONE*dice.randf_range(.45,.9)
	for k: Array in [[-42.6,.42,.62,"ot_fl_blue",8],[-41.4,.36,.52,"ot_fl_violet",6],[-38.6,.44,.64,"ot_fl_blue",8],[-36.6,.34,.5,"ot_fl_pink",5]]:
		var d := face_g(k[0])+.65
		hydra(Vector3(k[0],line_(TOPS,k[0])+.12,-d),k[1],k[2],k[3],k[4])
