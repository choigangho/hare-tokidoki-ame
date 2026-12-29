extends "res://pixel/Canopy.gd"
## 원본 거리의 지붕(2026-12-29 사용자가 고름). 휜 골판 천장, 가운데 유리 천창과 연두 아치, 짙은 풀색 기둥, 두 줄 형광등, 낮고 넓은 흰 박공.
## 단면은 본편 Arcade.gd 의 CURVE·INNER·RIM·CROWN(사진에서 잰 값)을 이 거리의 폭에 맞춰 폈다.
const ROUND := [Vector2(0.00,6.850),Vector2(0.06,6.96),Vector2(0.13,7.08),Vector2(0.21,7.21),Vector2(0.30,7.34),Vector2(0.40,7.47),Vector2(0.51,7.585),Vector2(0.64,7.685),Vector2(0.80,7.765),Vector2(1,7.80)]
const RIM := 8.16
const CROWN := 8.60
const FLAT := [Vector2(0.,6.85),Vector2(.25,7.13),Vector2(.5,7.39),Vector2(.75,7.62),Vector2(1.,7.80)]
# 실제 거리는 상점회마다 지붕을 따로 올려(1957~66년) 구간이 바뀌면 골조 색과 기둥, 등이 달라진다. 공식 누리집과 답사 사진에서 옮긴 세 구간.
# 어귀 구간: 연두 아치와 풀색 기둥, 형광등 / 가운데: 잿빛 쇠와 세 알 유리등 / 동쪽: 민트 칠이 벗겨진 기둥과 집집이 매단 흰 간판등
const PARTS := [
	{"to":-9.9,"leaf":"mo_leaf","post":"mo_green","foot":"mo_foot","ceil":"mo_ceil","beam":"mo_beam","round":true},
	{"to":27.,"leaf":"mo_steel","post":"mo_grey","foot":"mo_foot","ceil":"mo_ceil2","beam":"mo_beam2","round":true},
	{"to":999.,"leaf":"mo_cream","post":"mo_mint","foot":"mo_foot","ceil":"mo_ceil3","beam":"mo_beam3","round":false}]
# 동쪽 구간에 매단 간판등: 그림, x, 쪽
const PLATES := [["a",31.9,0],["f",35.0,1],["b",37.6,0],["f",40.4,1],["g",43.4,0],["c",46.8,1],["d",50.4,0],["g",51.2,1],["e",54.4,1],["f",55.2,0]]
# 기둥 위쪽에 길 쪽으로 내민 세로 간판: 그림, x, 쪽. 어귀와 가운데의 실제 사진에 줄지어 있다
const SIGNS := [["umbrella",-28.4,0],["taiyaki",-20.7,0],["ramen",-28.4,1],["tailor",-20.3,1],["flower",-16.7,1],["bag",-11.5,1],
	["toy",-4.1,0],["drug",1.4,0],["book",11.4,0],["record",16.4,0],["tea",22.4,0],["sake",-4.5,1],["clock",.3,1],["candy",8.8,1],["shoe",20.3,1]]
const LIT := ["toy","record","clock","shoe"]      # 속에 불이 든 네모 간판
# 가운데 구간 천장 양옆의 칠석 대나무 장식
const BAMBOO := [-7.2,-2.2,3.9,10.1,13.2,18.3,23.8]
var CURVE: Array = ROUND
var st: Dictionary = PARTS[0]
var east_ := 0.
var west_ := 0.

func rod(p: Vector3,q: Vector3,w: float,title := "mo_white") -> void: lanes.bar(title,p,q,w)

# 둥근 기둥(여덟 모)
func round_post(title: String,at_: Vector3,r: float,high: float) -> void:
	var side := 2.*r*tan(PI/8.)
	for i in 8:
		var b := Basis(Vector3.UP,PI*i/4.)
		town.face(title,at_+b*Vector3(-side*.5,high,r),b.x,Vector3.DOWN,Vector2(side,high))

func sheet_at(title: String,x: float,long: float,p: Vector2,q: Vector2,since := 0.) -> void:
	var d := Vector3(0,q.y-p.y,q.x-p.x)
	town.face(title,at(x,p),Vector3.RIGHT,d.normalized(),Vector2(long,d.length()),Vector2(0,since))

func bend(side: int,t: float,drop := 0.) -> Vector2:
	var k := 0
	while k<CURVE.size()-2 and CURVE[k+1].x<t:
		k += 1
	var a: Vector2 = CURVE[k]
	var b: Vector2 = CURVE[k+1]
	return Vector2(lerpf([NORTH.x,SOUTH.x][side],RISE[side].x,t),lerpf(a.y,b.y,(t-a.x)/(b.x-a.x))-drop)

func glass_at(u: float,drop := 0.) -> Vector2: return Vector2(lerpf(RISE[0].x,RISE[1].x,u),lerpf(RIM,CROWN,1.-absf(u*2.-1.))-drop)

func build(owner_in: Control,west: float,east: float,north: Array,south: Array) -> void:
	town = owner_in
	lanes = town.lanes
	west_ = west
	east_ = east
	var x := west
	for s: Dictionary in PARTS:
		var to := minf(s.to,east)
		st = s
		CURVE = ROUND if s.round else FLAT
		var mine := func(p: float) -> bool: return p>=x-.2 and p<to-.2 or p>=east-1. and to==east
		span(x,to,north.filter(mine),south.filter(mine))
		if x>west: joint(x)
		x = to

# 두 지붕이 맞닿는 자리: 흰 골판을 댄 두툼한 테
func joint(x: float) -> void:
	for side in 2:
		for k in CURVE.size()-1:
			var a := bend(side,CURVE[k].x,.10)
			var b := bend(side,CURVE[k+1].x,.10)
			var d := Vector3(0,b.y-a.y,b.x-a.x)
			for f: float in [-.14,.14]:
				town.face("mo_rib",at(x+f,a)+d.normalized().cross(Vector3.RIGHT)*(.17 if d.cross(Vector3.RIGHT).y>0. else -.17),d.normalized(),-d.normalized().cross(Vector3.RIGHT)*(1. if d.cross(Vector3.RIGHT).y>0. else -1.),Vector2(d.length()+.03,.42))
			rod(at(x,bend(side,CURVE[k].x,.33)),at(x,bend(side,CURVE[k+1].x,.33)),.30,"mo_white")
		rod(at(x,Vector2(RISE[side].x,7.5)),at(x,glass_at(float(side),.02)),.24,"mo_white")
		rod(at(x,glass_at(float(side),.06)),at(x,glass_at(.5,.06)),.24,"mo_white")

# 가운데 구간의 등: 용마루에서 내린 대 하나에 휜 팔 셋, 끝마다 유리알 하나
func globes(x: float) -> void:
	var top := Vector3(x,7.15,.4)
	rod(Vector3(x,8.5,.4),top-Vector3(0,.12,0),.035,"mo_steel")
	for k: Array in [[0.,.62,6.62],[PI*.72,.56,6.36],[-PI*.72,.56,6.86]]:
		var out := Vector3(sin(k[0]+.5),0,cos(k[0]+.5))
		var p := top
		for i in 7:
			var u := (i+1)/7.
			var q: Vector3 = top+out*k[1]*(1.-cos(u*PI))*.5+Vector3(0,.30*sin(u*PI)+(k[2]+.33-top.y)*u*u,0)
			rod(p,q,.026,"mo_steel")
			p = q
		town.loose("mo_globe",Vector3(p.x,k[2]-.02,p.z))

# 길을 가로질러 걸린 천. 거리의 깃발처럼 조금씩 흔들린다
func cloth(title: String,p: Vector3) -> void:
	var node: MeshInstance3D = town.loose(title,p+Vector3(0,0,town.extent(title).x*.5),false,true)
	node.set_meta("turn",PI*.5)
	town.cloths.append(node)

# 동쪽 구간에 집집이 매단 흰 간판등과 그 밑의 작은 천
func plate(kind: String,x: float,side: int) -> void:
	var z: float = [-1.95,2.75][side]
	var s: Vector2 = town.extent("mo_plate_"+kind)
	var y := 4.62
	town.crate("mo_plate_"+kind,"mo_plate_side",Vector3(x,y,z),.20,PI*.5,true)
	for f: float in [-.36,.36]:
		var t := absf(z+f-[NORTH.x,SOUTH.x][side])/absf(RISE[side].x-[NORTH.x,SOUTH.x][side])
		rod(Vector3(x,y+s.y-.02,z+f),at(x,bend(side,minf(t,1.))),.026,"mo_steel")
		town.crate("mo_steel","mo_steel",at(x,bend(side,minf(t,1.),.07)),.09,0.,true,Vector2(.09,.06))
	cloth("mo_cloth%d"%posmod(int(x),2),Vector3(x,y-.60,z))

func post_sign(kind: String,x: float,side: int) -> void:
	var out: float = [-1.,1.][side]
	var s: Vector2 = town.extent("mo_v_"+kind)
	var z: float = [NORTH.x,SOUTH.x][side]-out*(.46+s.x*.5)
	var y := 6.22-s.y
	town.crate("mo_v_"+kind,"mo_plate_side" if kind in LIT else "mo_foot",Vector3(x,y,z),.22 if kind in LIT else .08,PI*.5,true)
	for h: float in [.14,s.y-.14]:
		rod(Vector3(x,y+h,[NORTH.x,SOUTH.x][side]-out*.3),Vector3(x,y+h,z+out*s.x*.5),.04,st.foot)

# 천장 가에 묶은 댓가지와 종이 술. 술은 저마다 따로 흔들린다
func bamboo(x: float,side: int) -> void:
	var out: float = [-1.,1.][side]
	var p := at(x,bend(side,.42,.05))
	var n := absi(roundi(x*3.))+side
	for k in 2:
		var twig: MeshInstance3D = town.loose("mo_bamboo%d"%((n+k)%2),p+Vector3(.12*k,-1.16-.10*k,-out*.12*k),false)
		twig.rotation.y = PI*.5+[.5,-.45][k]
	for k in 5:
		var title := "mo_paper%d"%((n+k)%5)
		cloth(title,p+Vector3(-.5+.26*k,-.62-.16*((k*2+n)%3)-town.extent(title).y,out*(.42-.21*((k*3+n)%5))))
	rod(p+Vector3(0,.05,0),p+Vector3(0,-.5,0),.02,"mo_steel")

# 어귀 구간: 길바닥의 흰 돌띠, 기둥 옆 깃발, 보행자 표지, 육교 쪽 화살표
func entry() -> void:
	for i in 7:
		lanes.wet("mo_band",Vector3(west_+1.1+i*1.12,.006,-2.1 if i%2 else -1.3),Vector2(.46,4.2))
	for k: Array in [["mo_nobori0",-20.7,0],["mo_nobori2",-20.3,1],["mo_nobori2",-16.3,0],["mo_nobori1",-16.7,1]]:
		var out: float = [-1.,1.][k[2]]
		var p := Vector3(k[1]+.24,0,[NORTH.x,SOUTH.x][k[2]]-out*.42)
		rod(p,p+Vector3(0,2.72,0),.028)
		town.crate("mo_foot","mo_foot",p,.30,0.,false,Vector2(.30,.10))
		var s: Vector2 = town.extent(k[0])
		rod(p+Vector3(0,2.68,0),p+Vector3(0,2.68,-out*(s.x+.04)),.022)
		cloth(k[0],p+Vector3(0,2.66-s.y,-out*(s.x*.5+.02)))
	var b := Vector3(west_-.1,0,2.75)
	town.crate("mo_walk","mo_foot",b,.05,PI*.5,true)
	town.solid.append(Rect2(b.x-.35,b.z-.75,.7,1.5))
	town.crate("mo_way","mo_foot",Vector3(-16.3,3.95,NORTH.x+1.02),.05,PI*.5,true)
	rod(Vector3(-16.3,4.2,NORTH.x+.3),Vector3(-16.3,4.2,NORTH.x+.7),.035,"mo_foot")

func span(west: float,east: float,north: Array,south: Array) -> void:
	var long := east-west
	for side in 2:
		var out := -1. if side==0 else 1.
		var since := 0.
		for k in CURVE.size()-1:
			var a := bend(side,CURVE[k].x)
			var b := bend(side,CURVE[k+1].x)
			sheet_at(st.ceil,west,long,a,b,since)
			since += a.distance_to(b)
			sheet_at("hu_seam",west,long,bend(side,CURVE[k].x,-.09),bend(side,CURVE[k+1].x,-.09))
		# 천창의 세로 테와 연두 모서리
		town.face(st.post,Vector3(west,RIM+.02,RISE[side].x),Vector3.RIGHT,Vector3.DOWN,Vector2(long,.40))
		rod(Vector3(west,7.80,RISE[side].x-out*.03),Vector3(east,7.80,RISE[side].x-out*.03),.12,st.leaf)
		rod(Vector3(west,RIM,RISE[side].x-out*.03),Vector3(east,RIM,RISE[side].x-out*.03),.08,st.leaf)
		sheet_at("mo_glass",west,long,glass_at(float(side)),glass_at(.5))
		# 처마 도리: 안쪽, 바닥, 바깥
		var z: float = [NORTH.x,SOUTH.x][side]
		for q: float in [z-out*.10,z+out*.14]:
			town.face(st.beam,Vector3(west,6.88,q),Vector3.RIGHT,Vector3.DOWN,Vector2(long,.375))
		town.face(st.post,Vector3(west,6.506,z-out*.10),Vector3.RIGHT,Vector3(0,0,out),Vector2(long,.24))
		rod(Vector3(west,6.40,z-out*.3),Vector3(east,6.40,z-out*.3),.12,st.post)
		# 처마 바깥에서 가게 지붕 위로 오르는 뿌연 골판과 짙은 살. 마당 앞만 비운다
		for r: Array in [[west+.3,east]] if side==0 else [[west+.3,31.2],[45.2,east]]:
			var lo := Vector2(z+out*.14,6.86)
			var hi := Vector2(z+out*1.35,7.62)
			sheet_at("mo_side2" if st.leaf=="mo_steel" else "mo_side",r[0],r[1]-r[0],hi,lo)
			var x: float = r[0]
			while x<=r[1]:
				rod(at(x,lo),at(x,hi),.045,st.post)
				x += .92
			for t: float in [.0,.5,1.]:
				rod(at(r[0],lo.lerp(hi,t)),at(r[1],lo.lerp(hi,t)),.05,st.post)
		# 천장에 바로 붙은 두 줄 형광등
		var x := west+1.2
		while x<east-2.4:
			if side==0:
				town.lamp(Vector3(x+1.2,6.35 if st.leaf=="mo_leaf" else 6.0,.4),"ffe6bd",1.35,9.5)
				if st.leaf=="mo_steel": globes(x+1.2)
				if st.leaf=="mo_cream":      # 용마루에 매단 갓등
					rod(Vector3(x+1.2,8.5,.4),Vector3(x+1.2,8.16,.4),.03,"mo_steel")
					town.loose("mo_cone",Vector3(x+1.2,7.86,.4))
			if st.leaf!="mo_leaf":
				x += 5.5
				continue
			var c := at(x,bend(side,.46))
			var d := (at(x,bend(side,.52))-at(x,bend(side,.40))).normalized()
			var n := d.cross(Vector3.RIGHT).normalized()
			if n.y>0.: n = -n
			town.face("mo_white",c+n*.05-d*.07,Vector3.RIGHT,d,Vector2(2.5,.14))
			for f: float in [-.07,.07]:
				town.face("mo_white",c+d*f,Vector3.RIGHT,n,Vector2(2.5,.05))
			for f: Array in [[n*.12-d*.025,d,.05],[n*.07-d*.025,n,.05],[n*.07+d*.025,n,.05]]:
				town.face("mo_tube",c+f[0]+Vector3(.06,0,0),Vector3.RIGHT,f[1],Vector2(2.375,f[2]))
			x += 5.5
		# 천장 판 사이로 지나는 전선관
		rod(at(west,bend(side,.47,.03)),at(east,bend(side,.47,.03)),.022,st.foot)
		var i := 0
		for px: float in [north,south][side]:
			var p := Vector3(px,0,z-out*.3)
			round_post(st.post,p,.115,6.4)
			round_post(st.foot,p,.135,.95)
			round_post(st.post,p+Vector3(.19,0,out*.02),.045,6.4)      # 빗물 내려오는 관
			for y: float in [1.5,3.4,5.3]:
				rod(p+Vector3(-.02,y,0),p+Vector3(.24,y,0),.05,st.foot)
			rod(p+Vector3(0,6.0,0),Vector3(px,6.55,z),.07,st.post)
			for w: float in [-.42,.42]:
				rod(p+Vector3(0,5.95,0),p+Vector3(w,6.36,0),.05,st.post)
			if st.leaf=="mo_leaf":      # 어귀 구간의 노란 깃발
				var a := p+Vector3(0,4.35,-out*.10)
				rod(a,a+Vector3(0,0,-out*.72),.028,st.foot)
				cloth("mo_banner",a+Vector3(0,-town.extent("mo_banner").y,-out*.42))
			elif st.leaf=="mo_steel" and i%2==side:
				var a := p+Vector3(0,3.55,-out*.10)
				rod(a+Vector3(0,.30,0),a+Vector3(0,.30,-out*.62),.028,st.foot)
				town.crate("mo_stop" if i%4==side else "mo_disc",st.post,a+Vector3(0,-.28,-out*.34),.03,PI*.5,true)
			else:
				town.crate("mo_box",st.foot,p+Vector3(0,2.1,-out*.17),.11,PI if out>0. else 0.)
			i += 1
	# 아치 뼈대와 유리 살
	var x := west+.45
	while x<east:
		for side in 2:
			for k in CURVE.size()-1:      # 천장 판의 굵은 이음
				rod(at(x,bend(side,CURVE[k].x,.012)),at(x,bend(side,CURVE[k+1].x,.012)),.035,st.foot)
			rod(at(x,Vector2(RISE[side].x,7.80)),at(x,glass_at(float(side),.06)),.17,st.leaf)
			rod(at(x,glass_at(float(side),.10)),at(x,glass_at(.5,.10)),.17,st.leaf)
			for k in [1,2]:
				if x+BAY*k/3.<east:
					rod(at(x+BAY*k/3.,glass_at(float(side),.03)),at(x+BAY*k/3.,glass_at(.5,.03)),.045,st.leaf)
		x += BAY
	for u: float in [.17,.33,.5,.67,.83]:
		rod(at(west,glass_at(u,.03)),at(east,glass_at(u,.03)),.09 if u==.5 else .045,st.leaf)

	for k: Array in SIGNS:
		if k[1]>=west-.3 and k[1]<east-.3: post_sign(k[0],k[1],k[2])
	if st.leaf=="mo_leaf": entry()
	if st.leaf=="mo_steel":
		for b: float in BAMBOO:
			for side in 2: bamboo(b,side)
	if st.leaf=="mo_cream":
		for k: Array in PLATES: plate(k[0],k[1],k[2])

func mouth() -> void:
	var s: Vector2 = town.extent("mo_gable")
	var x := west_-.30
	town.face("mo_gable",Vector3(x,8.50,.4-s.x*.5),Vector3.BACK,Vector3.DOWN,s)
	town.face("mo_white",Vector3(x+.05,8.0,.4+s.x*.5-.3),Vector3.FORWARD,Vector3.DOWN,Vector2(s.x-.6,1.5))
	town.face("mo_green",Vector3(x,6.46,.4-s.x*.5+.3),Vector3.BACK,Vector3.RIGHT,Vector2(s.x-.6,.34))
	# 동쪽 끝: 무지개 띠를 두른 휜 간판. 다음 동네에서 들어오는 쪽을 본다
	var r: Vector2 = town.extent("mo_arch")
	town.face("mo_arch",Vector3(east_+.34,9.12,.4+r.x*.5),Vector3.FORWARD,Vector3.DOWN,r)
	town.face("mo_arch_back",Vector3(east_+.26,9.12,.4-r.x*.5),Vector3.BACK,Vector3.DOWN,r)
	for w: float in [-2.6,2.6]:
		rod(Vector3(east_-.1,7.2,.4+w),Vector3(east_+.3,7.2,.4+w),.10,"mo_cream")
	town.lamp(Vector3(east_+1.8,7.6,.4),"ffe9c8",.9,6.)
	for w: float in [-2.4,0.,2.4]:      # 간판을 비추는 등
		rod(Vector3(x,8.2,.4+w),Vector3(x-.75,8.55,.4+w),.035,"mo_foot")
		town.lamp(Vector3(x-1.2,8.2,.4+w),"fff0d6",.7,5.)
