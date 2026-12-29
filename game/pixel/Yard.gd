extends RefCounted
## 학교 운동장. 흙바닥은 재료 지도(town_trim.py 의 schoolyard)가 칠하고, 여기서는 석회 선과 놀이기구, 그물 울타리를 세운다.
## 물건을 옮기면 town_trim.py 의 YARD_BLOCKS 도 같이 옮긴다.
const MID := Vector2(-30.,-121.)
const LONG := 8.5      # 트랙의 곧은 데 절반
const ROUND := 9.
var v: RefCounted

func build(village: RefCounted) -> void:
	v = village
	var town: Control = v.town
	var node := Node3D.new()
	node.name = "yard"
	town.street.add_child(node)
	var was: Array = [town.stage,town.bins]
	town.stage = node
	town.bins = {}
	v.hull.home = node
	marks()
	goal(Vector2(-53.4,-121.),1.)
	goal(Vector2(-9.2,-121.),-1.)
	podium()
	for x: float in [-31.,-28.6]:
		flag(Vector2(x,-138.6))
	bars()
	gym()
	pit()
	for k in 7:
		tire(Vector2(-37.6+k*.95,-103.8))
	fence([Vector2(-48.5,-143.),Vector2(-61.6,-107.6)])
	fence([Vector2(-55.,-104.4),Vector2(-44.4,-101.2),Vector2(-24.5,-100.6)])
	town.pack()
	town.stage = was[0]
	town.bins = was[1]
	for part in node.find_children("*","MeshInstance3D",true,false):
		part.material_override = v.airy(part.material_override)

func on(p: Vector2,up := 0.) -> Vector3:
	var y: float = v.height(Vector3(p.x,0,p.y))
	return Vector3(p.x,(y if y>10. else 19.98)+up,p.y)

func post(p: Vector2,high: float,w: float,art := "vg_iron") -> void:
	v.town.crate(art,art,on(p,-.1),w,0.,true,Vector2(w,high+.1))

func marks() -> void:
	for k in 4:      # 네 줄이면 세 레인
		var r := ROUND+k*1.05
		var ring := []
		for i in 25:
			ring.append(MID+Vector2(LONG,0)+Vector2.from_angle(-PI*.5+PI*i/24.)*r)
		for i in 25:
			ring.append(MID-Vector2(LONG,0)+Vector2.from_angle(PI*.5+PI*i/24.)*r)
		ring.append(ring[0])
		line(ring)
	line([MID+Vector2(-3.,ROUND),MID+Vector2(-3.,ROUND+3.15)])
	line([MID+Vector2(0,-ROUND),MID+Vector2(0,ROUND)])
	var ring := []
	for i in 25:
		ring.append(MID+Vector2.from_angle(TAU*i/24.)*3.)
	line(ring)

func line(ps: Array) -> void:
	v.stripe(ps.map(func(p: Vector2) -> Vector3: return on(p,.02)),.09,"vg_chalk")

func goal(p: Vector2,way: float) -> void:
	const W := 2.5
	const HIGH := 2.
	for s: float in [-W,W]:
		post(p+Vector2(0,s),HIGH,.09,"vg_white")
		v.bar(on(p+Vector2(0,s),HIGH),on(p+Vector2(-way*1.3,s),.05),.05,"vg_white")
		v.bar(on(p+Vector2(0,s),.05),on(p+Vector2(-way*1.3,s),.05),.05,"vg_white")
		v.hull.corner("vg_net",[on(p+Vector2(0,s),.0),on(p+Vector2(-way*1.3,s),.0),on(p+Vector2(0,s),HIGH)],Vector3(way,0,0),Vector3.UP)
	v.bar(on(p+Vector2(0,-W),HIGH),on(p+Vector2(0,W),HIGH),.09,"vg_white")
	v.bar(on(p+Vector2(-way*1.3,-W),.05),on(p+Vector2(-way*1.3,W),.05),.05,"vg_white")
	v.hull.corner("vg_net",[on(p+Vector2(-way*1.3,-W)),on(p+Vector2(-way*1.3,W)),on(p+Vector2(0,W),HIGH),on(p+Vector2(0,-W),HIGH)],Vector3(0,0,way),Vector3(way*.5,.8,0).normalized())

func podium() -> void:      # 조회대
	var p := Vector2(-24.,-137.6)
	v.town.crate("vg_iron","vg_iron",on(p,-.05),1.8,0.,true,Vector2(2.4,.95))
	v.town.crate("hu_post","hu_post",on(p,.9),2.,0.,true,Vector2(2.6,.06))
	for k in 3:
		v.town.crate("hu_post","hu_post",on(p+Vector2(1.75-k*.24,0),-.05),1.,0.,true,Vector2(.28,.3+k*.26))
	for x: float in [-1.2,1.2]:
		for z: float in [-.9,.9]:
			if x<0. or z<0.:
				v.bar(on(p+Vector2(x,z),.95),on(p+Vector2(x,z),1.8),.045,"vg_white")
	v.bar(on(p+Vector2(-1.2,-.9),1.8),on(p+Vector2(1.2,-.9),1.8),.045,"vg_white")
	v.bar(on(p+Vector2(-1.2,-.9),1.8),on(p+Vector2(-1.2,.9),1.8),.045,"vg_white")

func flag(p: Vector2) -> void:
	v.town.crate("vg_conc","vg_conc",on(p,-.05),.5,0.,true,Vector2(.5,.3))
	post(p,8.,.08,"vg_white")
	v.town.crate("vg_iron","vg_iron",on(p,8.),.14,0.,true,Vector2(.14,.14))

func bars() -> void:      # 키가 다른 철봉 셋
	for k in 4:
		post(Vector2(-51.+k*1.9,-106.4),[1.1,1.4,1.75,1.75][k],.09)
	for k in 3:
		var y: float = [1.05,1.35,1.7][k]
		v.bar(on(Vector2(-51.+k*1.9,-106.4),y),on(Vector2(-49.1+k*1.9,-106.4),y),.04,"vg_white")

func gym() -> void:      # 정글짐
	const N := 4
	const A := .62
	var o := Vector2(-13.6,-105.4)
	for i in N:
		for j in N:
			var high := A*3. if i in [0,3] or j in [0,3] else A*4.
			post(o+Vector2(i,j)*A,high,.05,["vg_iron","vg_rust","vg_iron","vg_rust"][i])
	for k in range(1,5):
		for i in N:
			if k==4 and i in [0,3]:
				continue
			var a := 1. if k==4 else 0.
			var b := 2. if k==4 else 3.
			v.bar(on(o+Vector2(i,a)*A,k*A),on(o+Vector2(i,b)*A,k*A),.045,"vg_iron")
			v.bar(on(o+Vector2(a,i)*A,k*A),on(o+Vector2(b,i)*A,k*A),.045,"vg_rust")

func pit() -> void:      # 모래밭
	var p := Vector2(-22.4,-104.4)
	v.town.face("vg_sand",on(p+Vector2(-2.4,-1.4),.05),Vector3.RIGHT,Vector3.BACK,Vector2(4.8,2.8))
	for k: Array in [[Vector2(0,-1.5),Vector2(5.2,.2)],[Vector2(0,1.5),Vector2(5.2,.2)],[Vector2(-2.5,0),Vector2(.2,2.8)],[Vector2(2.5,0),Vector2(.2,2.8)]]:
		v.town.crate("vg_conc","vg_conc",on(p+k[0],-.05),k[1].y,0.,true,Vector2(k[1].x,.2))

func tire(p: Vector2) -> void:      # 반쯤 묻은 타이어
	const N := 7
	for i in N:
		var a := PI*i/N
		var b := PI*(i+1)/N
		var e := func(t: float,r: float,z: float) -> Vector3: return on(p+Vector2(0,cos(t)*r),sin(t)*r)+Vector3(z,0,0)
		v.hull.corner("vg_tire",[e.call(a,.42,-.11),e.call(b,.42,-.11),e.call(b,.42,.11),e.call(a,.42,.11)],Vector3.RIGHT,Vector3.UP)
		for s: float in [-.11,.11]:
			v.hull.corner("vg_tire",[e.call(a,.42,s),e.call(b,.42,s),e.call(b,.22,s),e.call(a,.22,s)],Vector3.BACK,Vector3.UP)

func fence(ps: Array) -> void:      # 공이 길로 넘어가지 않게 두른 그물
	const HIGH := 3.6
	for i in ps.size()-1:
		var a: Vector2 = ps[i]
		var b: Vector2 = ps[i+1]
		var n := maxi(1,roundi(a.distance_to(b)/3.))
		var x := Vector3(b.x-a.x,0,b.y-a.y).normalized()
		for k in n+1:
			var p := a.lerp(b,float(k)/n)
			v.town.crate("vg_iron","vg_iron",Vector3(p.x,19.5,p.y),.08,0.,true,Vector2(.08,HIGH+.5))
			if k==n:
				break
			var q := a.lerp(b,float(k+1)/n)
			var e := func(c: Vector2,y: float) -> Vector3: return Vector3(c.x,20.+y,c.y)
			v.hull.corner("vg_net",[e.call(p,.05),e.call(q,.05),e.call(q,HIGH),e.call(p,HIGH)],x,Vector3.UP)
			for y: float in [.1,1.8,HIGH]:
				v.bar(e.call(p,y),e.call(q,y),.04,"vg_iron")
