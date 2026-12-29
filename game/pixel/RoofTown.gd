extends "res://pixel/Canopy.gd"
## 원본 거리의 지붕(2026-12-29 사용자가 고름). 휜 골판 천장, 가운데 유리 천창과 연두 아치, 짙은 풀색 기둥, 두 줄 형광등, 낮고 넓은 흰 박공.
## 단면은 본편 Arcade.gd 의 CURVE·INNER·RIM·CROWN(사진에서 잰 값)을 이 거리의 폭에 맞춰 폈다.
const CURVE := [Vector2(0.00,6.850),Vector2(0.06,6.96),Vector2(0.13,7.08),Vector2(0.21,7.21),Vector2(0.30,7.34),Vector2(0.40,7.47),Vector2(0.51,7.585),Vector2(0.64,7.685),Vector2(0.80,7.765),Vector2(1,7.80)]
const RIM := 8.16
const CROWN := 8.60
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
	var long := east-west
	for side in 2:
		var out := -1. if side==0 else 1.
		var since := 0.
		for k in CURVE.size()-1:
			var a := bend(side,CURVE[k].x)
			var b := bend(side,CURVE[k+1].x)
			sheet_at("mo_ceil",west,long,a,b,since)
			since += a.distance_to(b)
			sheet_at("hu_seam",west,long,bend(side,CURVE[k].x,-.09),bend(side,CURVE[k+1].x,-.09))
		# 천창의 세로 테와 연두 모서리
		town.face("mo_green",Vector3(west,RIM+.02,RISE[side].x),Vector3.RIGHT,Vector3.DOWN,Vector2(long,.40))
		rod(Vector3(west,7.80,RISE[side].x-out*.03),Vector3(east,7.80,RISE[side].x-out*.03),.12,"mo_leaf")
		rod(Vector3(west,RIM,RISE[side].x-out*.03),Vector3(east,RIM,RISE[side].x-out*.03),.08,"mo_leaf")
		sheet_at("mo_glass",west,long,glass_at(float(side)),glass_at(.5))
		# 처마 도리: 안쪽, 바닥, 바깥
		var z: float = [NORTH.x,SOUTH.x][side]
		for q: float in [z-out*.10,z+out*.14]:
			town.face("mo_beam",Vector3(west,6.88,q),Vector3.RIGHT,Vector3.DOWN,Vector2(long,.375))
		town.face("mo_green",Vector3(west,6.506,z-out*.10),Vector3.RIGHT,Vector3(0,0,out),Vector2(long,.24))
		rod(Vector3(west,6.40,z-out*.3),Vector3(east,6.40,z-out*.3),.12,"mo_green")
		# 처마 바깥에서 가게 지붕 위로 오르는 뿌연 골판과 짙은 살. 마당 앞만 비운다
		for r: Array in [[west+.3,east]] if side==0 else [[west+.3,31.2],[45.2,east]]:
			var lo := Vector2(z+out*.14,6.86)
			var hi := Vector2(z+out*1.35,7.62)
			sheet_at("mo_side",r[0],r[1]-r[0],hi,lo)
			var x: float = r[0]
			while x<=r[1]:
				rod(at(x,lo),at(x,hi),.045,"mo_green")
				x += .92
			for t: float in [.0,.5,1.]:
				rod(at(r[0],lo.lerp(hi,t)),at(r[1],lo.lerp(hi,t)),.05,"mo_green")
		# 천장에 바로 붙은 두 줄 형광등
		var x := west+1.2
		while x<east-2.4:
			var c := at(x,bend(side,.46))
			var d := (at(x,bend(side,.52))-at(x,bend(side,.40))).normalized()
			var n := d.cross(Vector3.RIGHT).normalized()
			if n.y>0.: n = -n
			town.face("mo_white",c+n*.05-d*.07,Vector3.RIGHT,d,Vector2(2.5,.14))
			for f: float in [-.07,.07]:
				town.face("mo_white",c+d*f,Vector3.RIGHT,n,Vector2(2.5,.05))
			for f: Array in [[n*.12-d*.025,d,.05],[n*.07-d*.025,n,.05],[n*.07+d*.025,n,.05]]:
				town.face("mo_tube",c+f[0]+Vector3(.06,0,0),Vector3.RIGHT,f[1],Vector2(2.375,f[2]))
			if side==0:
				town.lamp(Vector3(x+1.2,6.35,.4),"ffe6bd",1.35,9.5)
			x += 5.5
		# 천장 판 사이로 지나는 전선관
		rod(at(west,bend(side,.47,.03)),at(east,bend(side,.47,.03)),.022,"mo_foot")
		var i := 0
		for px: float in [north,south][side]:
			var p := Vector3(px,0,z-out*.3)
			round_post("mo_green",p,.115,6.4)
			round_post("mo_foot",p,.135,.95)
			round_post("mo_green",p+Vector3(.19,0,out*.02),.045,6.4)      # 빗물 내려오는 관
			for y: float in [1.5,3.4,5.3]:
				rod(p+Vector3(-.02,y,0),p+Vector3(.24,y,0),.05,"mo_foot")
			rod(p+Vector3(0,6.0,0),Vector3(px,6.55,z),.07,"mo_green")
			for w: float in [-.42,.42]:
				rod(p+Vector3(0,5.95,0),p+Vector3(w,6.36,0),.05,"mo_green")
			if i%2==side:
				var a := p+Vector3(0,3.55,-out*.10)
				rod(a+Vector3(0,.30,0),a+Vector3(0,.30,-out*.62),.028,"mo_foot")
				town.crate("mo_disc","mo_green",a+Vector3(0,-.28,-out*.34),.03,PI*.5,true)
			else:
				town.crate("mo_box","mo_foot",p+Vector3(0,2.1,-out*.17),.11,PI if out>0. else 0.)
			i += 1
	# 아치 뼈대와 유리 살
	var x := west+.45
	while x<east:
		for side in 2:
			for k in CURVE.size()-1:      # 천장 판의 굵은 이음
				rod(at(x,bend(side,CURVE[k].x,.012)),at(x,bend(side,CURVE[k+1].x,.012)),.035,"mo_foot")
			rod(at(x,Vector2(RISE[side].x,7.80)),at(x,glass_at(float(side),.06)),.17,"mo_leaf")
			rod(at(x,glass_at(float(side),.10)),at(x,glass_at(.5,.10)),.17,"mo_leaf")
			for k in [1,2]:
				if x+BAY*k/3.<east:
					rod(at(x+BAY*k/3.,glass_at(float(side),.03)),at(x+BAY*k/3.,glass_at(.5,.03)),.045,"mo_leaf")
		x += BAY
	for u: float in [.17,.33,.5,.67,.83]:
		rod(at(west,glass_at(u,.03)),at(east,glass_at(u,.03)),.09 if u==.5 else .045,"mo_leaf")

func mouth() -> void:
	var s: Vector2 = town.extent("mo_gable")
	var x := west_-.30
	town.face("mo_gable",Vector3(x,8.50,.4-s.x*.5),Vector3.BACK,Vector3.DOWN,s)
	town.face("mo_white",Vector3(x+.05,8.0,.4+s.x*.5-.3),Vector3.FORWARD,Vector3.DOWN,Vector2(s.x-.6,1.5))
	town.face("mo_green",Vector3(x,6.46,.4-s.x*.5+.3),Vector3.BACK,Vector3.RIGHT,Vector2(s.x-.6,.34))
	for w: float in [-2.4,0.,2.4]:      # 간판을 비추는 등
		rod(Vector3(x,8.2,.4+w),Vector3(x-.75,8.55,.4+w),.035,"mo_foot")
		town.lamp(Vector3(x-1.2,8.2,.4+w),"fff0d6",.7,5.)
