extends "res://pixel/RoofTaka.gd"
## 상점가 하나를 한 디자인으로 끝까지 덮은 지붕(2026-12-29 18:14 사용자가 사진을 주며 "하나의 디자인으로 쫙").
## 본은 다카마쓰 兵庫町: 흰 판 처마 천장과 둥근 등, 둥글게 부푼 흰 도리, 사다리 난간, 둥근 유리 천장, 갓등 밑의 방패 간판, 벽돌 무늬 타일.
## 구간마다 달리한 앞의 안은 RoofTaka.gd(--roof=RoofTaka)
const TOP := 7.56      # 둥근 천장이 서는 높이
const RISE_ := 1.42      # 천장이 솟은 높이. 반원(2.35)보다 완만하다(2026-12-29 20:39 사용자)
# 가게마다 다른 세로 간판(RoofTown 의 SIGNS)에 동쪽 집들을 더한다
const EAST_SIGNS := [["coffee",27.3,1],["fish",30.1,0],["photo",35.5,0],["old",45.3,1],["meat",48.6,0],["print",52.2,1]]
# 시장이 함께 쓰는 머리 위 안내판. 갈림길 앞마다 하나: 서쪽을 보는 면, 동쪽을 보는 면, x
const GUIDES := [["mid",5.2],["alley",25.2],["yard",35.9],["far",44.2]]
const BIKES := [["bike_b",32.2,1,.12],["bike_s",34.2,1,-.10],["bike_r",42.9,1,.08],["bike_s",42.6,0,-.1],["bike_b",55.2,0,.1]]

func arc_h(t: float,less := 0.) -> Vector2: return Vector2(MID-cos(t)*(VR-less),TOP+sin(t)*(RISE_-less))

# 처마 천장의 단면. 꼬치구이집 덕트가 뚫고 나가는 자리를 여기에 묻는다
func bend(side: int,t: float,drop := 0.) -> Vector2:
	var u := HALF-1.8*t
	return Vector2(MID+out_of(side)*u,EAVE+(HALF-u)*.057-drop)

# 연기가 비치는 유리 칸(꼬치구이집). 둥근 천장의 남쪽 아래 칸들을 따라 휜다
func pane(x0: float,x1: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in [11,12,13,14]:
		var a := arc_h(PI*i/16.,.015)
		var b := arc_h(PI*(i+1)/16.,.015)
		var all := [at(x0,a),at(x1,a),at(x1,b),at(x0,b)]
		for k: int in [0,1,2,0,2,3]: tool.add_vertex(all[k])
	return tool.commit()

func build(owner_in: Control,west: float,east: float,north: Array,south: Array) -> void:
	town = owner_in
	lanes = town.lanes
	west_ = west
	east_ = east
	eaves("vault",west,east)
	posts_ = 0
	for side in 2:
		for x: float in [north,south][side]: column(x,side)
	hall(west,east)
	for k: Array in SIGNS+EAST_SIGNS: post_sign(k[0],k[1],k[2])
	for k: Array in GUIDES: guide(k[0],k[1])
	outside(west,east)
	for k: Array in BIKES:
		var at_ := Vector3(k[1],0,MID+out_of(k[2])*3.05)
		var bike: MeshInstance3D = town.loose(k[0],at_,false)
		bike.rotation.y = k[3]
		town.solid.append(Rect2(at_.x-.8,at_.z-.22,1.6,.44))
	var b := Vector3(west+.5,0,2.55)
	town.crate("tk_push","mo_foot",b,.22,-PI*.5,true)
	town.solid.append(Rect2(b.x-.3,b.z-.45,.6,.9))

# 기둥: 돌 받침, 잿빛 모자이크 타일 밑동과 두 겹 테, 홈 파인 철판 몸통과 볼트로 조인 띠쇠, 지붕을 받는 휜 까치발,
# 밖으로 뺀 빗물관(片原町東部는 기둥 속 빗물관이 삭아 밖으로 새로 냈다), 번호판과 확성기, 소화기, 벽보
var posts_ := 0
func column(x: float,side: int) -> void:
	var o := out_of(side)
	var p := Vector3(x,0,MID+o*(HALF-.3))
	var n := posts_
	posts_ += 1
	var turn_ := PI if o>0. else 0.
	var block := func(title: String,y: float,w: float,h: float) -> void: town.crate(title,title,p+Vector3(0,y,0),w,turn_,true,Vector2(w,h))
	block.call("tk_plinth",0.,.42,.13)
	block.call("tk_mosaic",.13,.32,1.05)
	for sx: float in [-.16,.16]:      # 타일 모서리를 감싼 쇠
		for sz: float in [-.16,.16]: rod(p+Vector3(sx,.13,sz),p+Vector3(sx,1.18,sz),.026,"mo_steel")
	block.call("tk_mold",1.18,.40,.07)
	block.call("tk_mold",1.25,.33,.05)
	block.call("tk_shaft",1.30,.25,4.75)
	for y: float in [2.72,4.30]: block.call("tk_collar",y,.29,.11)
	block.call("tk_mold",6.02,.32,.07)
	block.call("tk_white",6.09,.29,.30)
	block.call("tk_mold",6.37,.42,.10)
	# 까치발: 길 방향 양쪽과 길 안쪽으로 휘어 오른다
	for d: Array in [[Vector3(1,0,0),.82],[Vector3(-1,0,0),.82],[Vector3(0,0,-o),.92]]:
		var way: Vector3 = d[0]
		var long: float = d[1]
		var prev := p+way*.13+Vector3(0,5.30,0)
		for i in range(1,7):
			var t := PI*.5*i/6.
			var q := p+way*(.13+long*(1.-cos(t)))+Vector3(0,5.30+1.16*sin(t),0)
			rod(prev,q,.075,"tk_white")
			if i in [2,4]: rod(q,Vector3(q.x,6.47,q.z),.04,"tk_white")
			prev = q
		rod(p+way*.13+Vector3(0,6.47,0),p+way*(.16+long)+Vector3(0,6.47,0),.08,"tk_white")
	if o<0.: rod(p+Vector3(0,6.47,-o*.95),p+Vector3(0,6.80,-o*1.05),.05,"tk_white")
	else: rod(p+Vector3(0,6.47,-.95),p+Vector3(0,6.80,-1.05),.05,"tk_white")
	# 빗물관: 처마 홈통에서 꺾여 내려와 받침 옆 뚜껑으로 든다
	var r := p+Vector3(.21,0,o*.07)
	rod(Vector3(r.x,6.62,p.z+o*.24),r+Vector3(0,6.30,0),.075,"tk_white")
	round_post("tk_white",r,.045,6.30)
	for y: float in [.42,1.75,3.3,4.9]:
		town.crate("tk_collar","mo_steel",r+Vector3(-.03,y,0),.115,turn_,true,Vector2(.17,.05))
	round_post("mo_steel",r,.062,.34)
	town.crate("mo_foot","mo_foot",r+Vector3(.02,0,0),.24,0.,true,Vector2(.24,.02))
	# 전선관과 배선함
	rod(p+Vector3(-.15,2.5,o*.05),p+Vector3(-.15,6.4,o*.05),.026,"mo_steel")
	town.crate("mo_box","mo_foot",p+Vector3(-.02,2.12,o*.19),.11,PI-turn_)
	# 길 쪽 면
	var face_ := p+Vector3(0,0,-o*.145)
	town.crate("tk_num%d"%(n%8),"mo_foot",face_+Vector3(0,2.02,0),.02,turn_)
	if n%3==1:
		town.crate("tk_fire","mo_foot",p+Vector3(0,.24,-o*.25),.16,turn_)
	elif n%3==2:
		town.face("tk_bill%d"%(n/3%3),face_+Vector3(-.14*(1. if o<0. else -1.),1.90,-o*.006),Vector3.RIGHT*(1. if o<0. else -1.),Vector3.DOWN,town.extent("tk_bill0"))
	if n%4==0:
		town.crate("tk_horn","mo_steel",p+Vector3(0,4.72,-o*.30),.20,turn_)
		rod(p+Vector3(0,4.80,-o*.12),p+Vector3(0,4.80,-o*.24),.04,"mo_steel")

func hall(west: float,east: float) -> void:
	# 처마 천장 끝에서 아래로 둥글게 부푼 흰 도리
	var edge := [Vector2(2.92,6.90),Vector2(2.80,6.74),Vector2(2.62,6.69),Vector2(2.46,6.76),Vector2(2.38,6.94),Vector2(2.36,7.12)]
	for side in 2:
		var o := out_of(side)
		var of := func(p: Vector2) -> Vector2: return Vector2(MID+o*p.x,p.y)
		strip("tk_soffit",west,east,of.call(Vector2(2.92,6.90)),of.call(Vector2(HALF,EAVE)))
		for i in edge.size()-1:
			var a: Vector2 = of.call(edge[i])
			var b: Vector2 = of.call(edge[i+1])
			strip("tk_white2",west,east,a,b)
		strip("tk_milk",west,east,of.call(Vector2(VR+.02,TOP)),of.call(Vector2(VR+.02,7.10)))
		for y: float in [7.13,7.35,TOP]: rod(Vector3(west,y,MID+o*(VR-.10)),Vector3(east,y,MID+o*(VR-.10)),.06 if y!=7.35 else .035,"tk_white")
		var x := west+.3
		while x<east:      # 도리 위 사다리 난간
			rod(Vector3(x,7.12,MID+o*(VR-.10)),Vector3(x,TOP,MID+o*(VR-.10)),.04,"tk_white")
			x += .62
		x = west+.9
		while x<east-.3:
			town.crate("tk_spot","mo_foot",Vector3(x,6.868,MID+o*3.36),.16,0.,true,Vector2(.16,.02))
			town.face("tk_spot",Vector3(x-.07,6.862,MID+o*3.36-.07),Vector3.RIGHT,Vector3.BACK,Vector2(.14,.14))
			x += 1.85
	var n := 16
	for i in n:
		var a := arc_h(PI*i/n)
		var b := arc_h(PI*(i+1)/n)
		var skin := "tk_clear" if i in [5,6,9,10] else "tk_milk"
		if a.y<b.y: strip(skin,west,east,b,a)
		else: strip(skin,west,east,a,b)
		if i%2==0 and i>0: rod(at(west,arc_h(PI*i/n,.03)),at(east,arc_h(PI*i/n,.03)),.032,"tk_white")
	var x := west+.2
	var k := 0
	while x<east:
		for i in n: rod(at(x,arc_h(PI*i/n,.05)),at(x,arc_h(PI*(i+1)/n,.05)),.15 if k%4==0 else .05,"tk_white")
		x += .925
		k += 1
	x = west+2.4
	while x<east-1.:
		town.lamp(Vector3(x,6.6,MID),"ffe9c6",1.35,9.5)
		x += 5.

# 시장 안내판. 어귀의 시계 달린 안내판(Street.gd 의 sign_hang)과 같은 크기, 같은 높이로 건다
func guide(kind: String,x: float) -> void:
	var s: Vector2 = town.extent("tk_guide_"+kind+"_w")
	town.face("tk_guide_"+kind+"_w",Vector3(x-.09,4.55+s.y,MID-s.x*.5),Vector3.BACK,Vector3.DOWN,s)
	town.face("tk_guide_"+kind+"_e",Vector3(x+.09,4.55+s.y,MID+s.x*.5),Vector3.FORWARD,Vector3.DOWN,s)
	for y: float in [0.,s.y]: town.face("metal",Vector3(x-.09,4.55+y,MID-s.x*.5),Vector3.BACK,Vector3.RIGHT,Vector2(s.x,.18))
	for o: float in [-1.,1.]:
		town.face("metal",Vector3(x-.09,4.55+s.y,MID+o*s.x*.5),Vector3.RIGHT,Vector3.DOWN,Vector2(.18,s.y))
		town.crate("metal","metal",Vector3(x,4.55+s.y,MID+o*2.6),.05,0.,false,Vector2(.05,6.8-4.55-s.y))

# 지붕 바깥(片原町·常磐町을 위에서 본 사진): 푸른 골판과 쇠 살, 양옆의 철망 통로와 난간, 지붕을 넘는 다리, 처마 홈통
func outside(west: float,east: float) -> void:
	var long := east-west
	var n := 12
	for i in n:
		var a := arc_h(PI*i/n,-.09)
		var b := arc_h(PI*(i+1)/n,-.09)
		if a.y<b.y: strip("tk_outer",west,east,b,a)
		else: strip("tk_outer",west,east,a,b)
	var x := west+.2
	while x<east:
		for i in n: rod(at(x,arc_h(PI*i/n,-.12)),at(x,arc_h(PI*(i+1)/n,-.12)),.05,"mo_steel")
		x += 1.85
	for side in 2:
		var o := out_of(side)
		strip("mo_steel",west,east,Vector2(MID+o*(VR+.05),7.10),Vector2(MID+o*(HALF+.14),6.90))      # 처마 천장의 윗면
		strip("mo_steel",west,east,Vector2(MID+o*(VR+.09),TOP),Vector2(MID+o*(VR+.09),7.08))
		var z := MID+o*3.12
		town.face("tk_grate",Vector3(west,7.34,z-.36),Vector3.RIGHT,Vector3.BACK,Vector2(long,.72))
		for q: float in [-.36,.36]: rod(Vector3(west,7.31,z+q),Vector3(east,7.31,z+q),.06,"mo_steel")
		var rail := z+o*.36
		for y: float in [7.84,8.30]: rod(Vector3(west,y,rail),Vector3(east,y,rail),.035,"mo_steel")
		rod(Vector3(west,6.93,MID+o*(HALF+.22)),Vector3(east,6.93,MID+o*(HALF+.22)),.14,"mo_steel")      # 홈통
		x = west+.3
		var k := 0
		while x<east:
			rod(Vector3(x,7.0,rail),Vector3(x,8.30,rail),.04,"mo_steel")
			rod(Vector3(x,6.95,z-o*.36),Vector3(x,7.31,z-o*.36),.05,"mo_steel")
			if x+1.85<east: rod(Vector3(x if k%2 else x+1.85,6.98,rail),Vector3(x+1.85 if k%2 else x,7.30,rail),.03,"mo_steel")
			x += 1.85
			k += 1
	for bx: float in [-17.,3.5,23.,43.]: crossing(bx)
	x = west+6.
	while x<east-3.:      # 용마루의 연기 빼는 통
		town.crate("tk_louver","mo_steel",Vector3(x,TOP+RISE_+.08,MID),.62,0.,true,Vector2(1.5,.34))
		x += 9.25

func crossing(x: float,foot := 7.36) -> void:
	var top := TOP+RISE_+.52
	for s: float in [-1.,1.]:
		var a := Vector3(x,foot,MID+s*2.86)
		var b := Vector3(x,top,MID+s*1.35)
		for q: float in [-.34,.34]:
			var e := Vector3(q,0,0)
			rod(a+e,b+e,.07,"mo_steel")
			for y: float in [.46,.92]: rod(a+e+Vector3(0,y,0),b+e+Vector3(0,y,0),.032,"mo_steel")
			for t: float in [0.,.5,1.]: rod(a.lerp(b,t)+e,a.lerp(b,t)+e+Vector3(0,.92,0),.036,"mo_steel")
		for i in range(1,7):
			var p := a.lerp(b,i/7.)
			town.face("tk_grate",p+Vector3(-.34,0,-.12),Vector3.RIGHT,Vector3.BACK,Vector2(.68,.24))
	town.face("tk_grate",Vector3(x-.34,top,MID-1.35),Vector3.RIGHT,Vector3.BACK,Vector2(.68,2.7))
	for q: float in [-.34,.34]:
		for y: float in [-.03,.46,.92]: rod(Vector3(x+q,top+y,MID-1.35),Vector3(x+q,top+y,MID+1.35),.036 if y>0. else .07,"mo_steel")
		rod(Vector3(x+q,top,MID),Vector3(x+q,top+.92,MID),.036,"mo_steel")

func mouth() -> void:
	load("res://pixel/Gate.gd").new().build(self,west_)      # 서쪽은 원본 거리의 세모 간판
	shell(east_+.1,PI)

# 어귀의 문(兵庫町): 조개껍데기를 겹친 듯한 세 겹의 흰 판. 바깥 반원, 그 안에 뾰족한 활 두 겹이 차례로 앞으로 나온다.
# 겹 사이에는 빛이 드는 유리 띠, 가장자리에는 푸른 세 줄, 밑동은 가운데가 가장 앞으로 나오고 가장 낮다. 별무늬 타일 기둥 둘이 받친다.
# turn_ 0 은 서쪽, PI 는 동쪽을 본다
const R0 := 4.0        # 바깥 반원
const R1 := 3.5        # 테 안쪽
const SHELLS := [[2.15,1.75,-.62],[1.12,1.85,-1.02]]      # 밑너비의 반, 활의 중심이 물러난 거리, 앞으로 나온 만큼
func shell(x: float,turn_: float) -> void:
	var m := Basis(Vector3.UP,turn_)
	var hub := Vector3(x,6.62,MID)
	var p := func(d: float,z: float,y: float) -> Vector3: return hub+m*Vector3(d,y,z)
	var n := 28
	# 바깥 반원의 두툼한 흰 테
	for i in n:
		var a := Vector2(-cos(PI*i/n),sin(PI*i/n))
		var b := Vector2(-cos(PI*(i+1)/n),sin(PI*(i+1)/n))
		quad("tk_white2",p.call(-.95,a.x*R0,a.y*R0),p.call(-.95,b.x*R0,b.y*R0),p.call(-.95,b.x*R1,b.y*R1),p.call(-.95,a.x*R1,a.y*R1))
		quad("tk_panel",p.call(-.95,a.x*R0,a.y*R0),p.call(-.95,b.x*R0,b.y*R0),p.call(.35,b.x*R0,b.y*R0),p.call(.35,a.x*R0,a.y*R0))
		quad("tk_white2",p.call(-.95,a.x*R1,a.y*R1),p.call(-.95,b.x*R1,b.y*R1),p.call(-.22,b.x*R1,b.y*R1),p.call(-.22,a.x*R1,a.y*R1))
		quad("tk_slit",p.call(-.24,a.x*R1,a.y*R1),p.call(-.24,b.x*R1,b.y*R1),p.call(-.20,b.x*(R1-.36),b.y*(R1-.36)),p.call(-.20,a.x*(R1-.36),a.y*(R1-.36)))
		for k: Array in [[R1+.02,.075],[R1-.08,.05],[R1-.16,.04]]: rod(p.call(-.97+(R1+.02-k[0]),a.x*k[0],a.y*k[0]),p.call(-.97+(R1+.02-k[0]),b.x*k[0],b.y*k[0]),k[1],"tk_blue")
		rod(p.call(-.22,a.x*(R1-.37),a.y*(R1-.37)),p.call(-.22,b.x*(R1-.37),b.y*(R1-.37)),.06,"tk_white")
		rod(p.call(-.23,a.x*R1,a.y*R1),p.call(-.23,a.x*(R1-.36),a.y*(R1-.36)),.035,"tk_white")
	# 반원 안의 흰 판과 뒷면
	var inner := func(y: float) -> Vector2: return Vector2(-1,1)*sqrt(maxf(0.,(R1-.36)*(R1-.36)-y*y))
	var whole := func(y: float) -> Vector2: return Vector2(-1,1)*sqrt(maxf(0.,R0*R0-y*y))
	leaf(p,inner,R1-.36,-.18)
	leaf(p,whole,R0,.35)
	for s: Array in SHELLS:
		var w: float = s[0]
		var c: float = s[1]
		var edge := func(y: float,less := 0.) -> float: return sqrt(maxf(0.,(w+c-less)*(w+c-less)-y*y))-c
		var front: float = s[2]
		leaf(p,func(y: float) -> Vector2: return Vector2(-1,1)*maxf(0.,edge.call(y,.24)),sqrt((w+c-.24)*(w+c-.24)-c*c),front+.22)
		var r := w+c
		var peak := acos(c/r)      # 두 활이 만나는 각
		var stop := peak      # 왼쪽 활은 꼭대기를 넘어 바깥 겹에 닿을 때까지 흐른다
		var outer: Array = SHELLS[0]
		while stop<PI*.95:
			stop += .02
			var q := Vector2(c-r*cos(stop),r*sin(stop))
			if (q.length()>R1-.42) if s==outer else (Vector2(q.x+outer[1],q.y).length()>outer[0]+outer[1]-.30): break
		for side: float in [-1.,1.]:
			var steps := 14 if side>0. else 20
			var last := peak if side>0. else stop
			for i in steps:
				var t0 := last*i/steps
				var t1 := last*(i+1)/steps
				var a := Vector2(side*(r*cos(t0)-c),r*sin(t0))
				var b := Vector2(side*(r*cos(t1)-c),r*sin(t1))
				var past := side<0. and t1>peak
				rod(p.call(front,a.x,a.y),p.call(front,b.x,b.y),.13,"tk_white")
				for k: Array in [[.07,.075],[.02,.05]]: rod(p.call(front-.075,a.x-side*k[0],a.y-k[0]*.3),p.call(front-.075,b.x-side*k[0],b.y-k[0]*.3),k[1],"tk_blue")
				if past:
					quad("tk_white2",p.call(front,a.x,a.y),p.call(front,b.x,b.y),p.call(front+.09,b.x,b.y),p.call(front+.09,a.x,a.y))
					continue
				var in_ := func(v: Vector2) -> Vector2: return Vector2(side*maxf(0.,sqrt(maxf(0.,(r-.24)*(r-.24)-v.y*v.y))-c),v.y)
				var a2: Vector2 = in_.call(a)
				var b2: Vector2 = in_.call(b)
				quad("tk_white2",p.call(front,a.x,a.y),p.call(front,b.x,b.y),p.call(front+.55,b.x,b.y),p.call(front+.55,a.x,a.y))
				quad("tk_slit",p.call(front+.10,a.x,a.y),p.call(front+.10,b.x,b.y),p.call(front+.20,b2.x,b2.y),p.call(front+.20,a2.x,a2.y))
				rod(p.call(front+.18,a2.x,a2.y),p.call(front+.18,b2.x,b2.y),.045,"tk_white")
				if i%2==0: rod(p.call(front+.10,a.x,a.y),p.call(front+.19,a2.x,a2.y),.03,"tk_white")
	# 밑동: 다섯 칸으로 꺾인 띠. 가운데로 갈수록 앞으로 나오고 낮아진다
	var wide := 4.42
	var plan := [[-wide,-1.12,.42],[-2.75,-1.12,.42],[-2.20,-1.24,.60],[-1.45,-1.24,.60],[-1.10,-1.42,.80],[1.10,-1.42,.80],[1.45,-1.24,.60],[2.20,-1.24,.60],[2.75,-1.12,.42],[wide,-1.12,.42]]
	for i in plan.size()-1:
		var a: Array = plan[i]
		var b: Array = plan[i+1]
		quad("tk_panel",p.call(a[1],a[0],.16),p.call(b[1],b[0],.16),p.call(b[1],b[0],-b[2]),p.call(a[1],a[0],-a[2]))
		quad("tk_panel",p.call(-.1,a[0],.16),p.call(-.1,b[0],.16),p.call(b[1],b[0],.16),p.call(a[1],a[0],.16))
		quad("tk_soffit",p.call(a[1],a[0],-a[2]),p.call(b[1],b[0],-b[2]),p.call(.35,b[0],-.42),p.call(.35,a[0],-.42))
		for k: Array in [[.02,.075],[.11,.05],[.19,.04]]: rod(p.call(a[1]-.03+k[0]*.2,a[0],-a[2]+k[0]),p.call(b[1]-.03+k[0]*.2,b[0],-b[2]+k[0]),k[1],"tk_blue")
	town.face("tk_panel",p.call(.35,wide,.16),m*Vector3.FORWARD,Vector3.DOWN,Vector2(wide*2.,.58))
	for o: float in [-1.,1.]:
		quad("tk_panel",p.call(-1.12,o*wide,.16),p.call(.35,o*wide,.16),p.call(.35,o*wide,-.42),p.call(-1.12,o*wide,-.42))
		quad("tk_panel",p.call(-1.12,o*wide,.16),p.call(.35,o*wide,.16),p.call(.35,o*(R0-.1),.16),p.call(-1.12,o*(R0-.1),.16))
		var foot: Vector3 = p.call(-.70,o*4.10,0.)
		foot.y = 0.
		town.crate("tk_star","tk_star",foot,.46,0.,true,Vector2(.46,6.2))
		town.crate("mo_foot","mo_foot",foot,.54,0.,true,Vector2(.54,.22))
		town.solid.append(Rect2(foot.x-.27,foot.z-.27,.54,.54))
		for z: float in [1.0,3.0]:
			var q: Vector3 = p.call(-.55,o*z,-.46 if z>2. else -.62)
			town.crate("tk_spot","mo_foot",q-Vector3(0,.02,0),.18,0.,true,Vector2(.18,.03))
	# 이름과 반달 위에 선 글자
	for i in 5:
		var g: Vector2 = town.extent("tk_n%d"%i)
		town.face("tk_n%d"%i,p.call(-1.46,(i-2)*.42-g.x*.5,.04),m*Vector3.BACK,Vector3.DOWN,g)
	var words := "SHIOMI HONDORI"
	for i in words.length():
		if words[i]==" ": continue
		var a := (i-(words.length()-1)*.5)*.122
		var up := Vector3(0,cos(a),sin(a))
		var right := Vector3(0,-sin(a),cos(a))
		var g: Vector2 = town.extent("tk_l_"+words[i])
		town.face("tk_l_"+words[i],hub+m*(Vector3(-.80,0,0)+up*(R0+.14+g.y)-right*g.x*.5),m*right,m*-up,g)
		rod(hub+m*(Vector3(-.77,0,0)+up*R0),hub+m*(Vector3(-.77,0,0)+up*(R0+.3)),.03,"tk_white")
	for w: float in [-2.6,2.6]: town.lamp(p.call(-2.6,w,.7),"ffe6c4",.30,5.)
	town.lamp(p.call(-.9,0.,-1.3),"ffe9c6",.8,6.)

# 좌우 너비가 높이마다 달라지는 흰 판. 가로 줄눈을 맞춰 한 줄씩 댄다
func leaf(p: Callable,span_: Callable,high: float,d: float) -> void:
	var y := 0.
	while y<high-.01:
		var y1 := minf(y+.25,high)
		var a: Vector2 = span_.call(y)
		var b: Vector2 = span_.call(y1)
		quad("tk_panel",p.call(d,b.x,y1),p.call(d,b.y,y1),p.call(d,a.y,y),p.call(d,a.x,y))
		y = y1
