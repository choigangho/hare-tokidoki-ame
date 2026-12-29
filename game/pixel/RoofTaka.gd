extends "res://pixel/RoofTown.gd"
## 다카마쓰 중앙상점가를 본뜬 지붕(2026-12-29 사용자가 고름). 여덟 상점가가 저마다 다른 지붕을 이은 곳이라 우리 거리도 세 구간으로 잇는다.
## 어귀: 젖빛 둥근 천장과 푸른 테의 반달 문(兵庫町·片原町·南新町) / 가운데: 접은 삼각 지붕과 지그재그 등(ライオン通)
## 동쪽: 가지 벌린 흰 쇠기둥과 엇갈린 살의 유리 지붕, 마당 앞의 둥근 유리 돔(丸亀町)
## 실제 길 폭은 7~11m, 돔은 지름 26m 높이 32m. 우리 길(7.6m)과 집 높이에 맞춰 줄였다. 그림은 tools/pixel/own/taka.py
const MID := .4                # 길 한가운데 z
const HALF := 3.8
const EAVE := 6.85
const TAKA := [{"to":-9.9,"kind":"vault"},{"to":27.,"kind":"fold"},{"to":999.,"kind":"tree"}]
const DOME := Vector3(38.5,0,1.2)
const DOME_R := 4.6
const DOME_LOW := 10.95
const IRONS := [["umbrella",-28.4,0],["taiyaki",-20.7,0],["ramen",-28.4,1],["tailor",-20.3,1],["flower",-16.7,1],["bag",-11.5,1]]
const TAGS := [["toy",-4.1,0],["drug",1.4,0],["book",11.4,0],["record",16.4,0],["tea",22.4,0],["sake",-4.5,1],["clock",.3,1],["candy",8.8,1],["shoe",20.3,1]]
const BOXES := [["coffee",27.3,1],["fish",30.1,0],["photo",35.5,0],["old",45.3,1],["meat",48.6,0],["print",52.2,1]]
const FLAGS := ["beer","sea","oden","sale"]
const DROPS := [[-13.2,2],[6.2,0],[19.6,1],[50.2,1]]      # 길을 가로질러 건 천: x, 그림

# 앞뒤에서 모두 바로 읽히도록 등을 맞댄 두 장
func cloth(title: String,p: Vector3) -> void:
	super(title,p)
	var back: MeshInstance3D = town.loose(title,Vector3.ZERO,false,true)
	back.reparent(town.cloths.back(),false)
	back.transform = Transform3D(Basis(Vector3.UP,PI),Vector3(town.extent(title).x,0,-.02))

func out_of(side: int) -> float: return -1. if side==0 else 1.

# 네 꼭짓점을 이은 면. 돔처럼 위로 갈수록 좁아지는 칸에 쓴다
func quad(title: String,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	if title not in town.bins: town.face(title,a,(b-a).normalized(),(d-a).normalized(),Vector2.ZERO)
	var tool: SurfaceTool = town.bins[title]
	var s: Vector2 = town.extent(title)
	var right := (b-a).normalized() if a.distance_to(b)>.01 else (c-d).normalized()
	var n := right.cross((a-d).normalized()).normalized()
	var wide := maxf(a.distance_to(b),d.distance_to(c))
	var high := a.distance_to(d)
	var pin := (wide-a.distance_to(b))*.5
	var uv := [Vector2(pin,0),Vector2(wide-pin,0),Vector2(wide,high),Vector2(0,high)]
	var all := [a,b,c,d]
	for k: int in [0,1,2,0,2,3]:
		tool.set_normal(n)
		tool.set_tangent(Plane(right,1.))
		tool.set_uv(uv[k]/s)
		tool.add_vertex(all[k])

# 길 방향으로 뻗은 띠. p 가 위, q 가 아래
func strip(title: String,x0: float,x1: float,p: Vector2,q: Vector2,since := 0.) -> void:
	if x1-x0>.02: sheet_at(title,x0,x1-x0,p,q,since)

func build(owner_in: Control,west: float,east: float,north: Array,south: Array) -> void:
	town = owner_in
	lanes = town.lanes
	west_ = west
	east_ = east
	var x := west
	for s: Dictionary in TAKA:
		var to := minf(s.to,east)
		eaves(s.kind,x,to)
		for side in 2:
			var i := 0
			for px: float in [north,south][side]:
				if (px>=x-.2 and px<to-.2) or (to==east and px>=east-1.):
					pillar(s.kind,px,side,i)
					i += 1
		call(s.kind,x,to)
		if x>west: seam(x)
		x = to
	for k: Array in DROPS: drop(k[0],k[1])

# 처마 도리와 그 바깥. 낮은 집 위로는 반투명 골판을 비스듬히 대고 마당 앞은 비운다
func brims(side: int,west: float,east: float) -> Array: return [[west+.3,east]] if side==0 else [[west+.3,31.2],[45.2,east]]

func eaves(kind: String,west: float,east: float) -> void:
	var skin: String = "tk_beam2" if kind=="fold" else "tk_beam"
	var paint: String = {"vault":"tk_white","fold":"tk_kiwi","tree":"tk_white"}[kind]
	var long := east-west
	for side in 2:
		var o := out_of(side)
		var z := MID+o*HALF
		for q: float in [z-o*.10,z+o*.14]: town.face(skin,Vector3(west,6.88,q),Vector3.RIGHT,Vector3.DOWN,Vector2(long,.375))
		town.face(paint,Vector3(west,6.506,z-o*.10),Vector3.RIGHT,Vector3(0,0,o),Vector2(long,.24))
		for r: Array in brims(side,west,east):
			if r[1]-r[0]<.3: continue
			var lo := Vector2(z+o*.14,6.86)
			var hi := Vector2(z+o*1.35,7.62)
			var a: float = maxf(r[0],west)
			var b: float = minf(r[1],east)
			if b<=a: continue
			strip("mo_side",a,b,hi,lo)
			var x := a
			while x<=b:
				rod(at(x,lo),at(x,hi),.045,paint)
				x += .92
			for t: float in [0.,.5,1.]: rod(at(a,lo.lerp(hi,t)),at(b,lo.lerp(hi,t)),.05,paint)

func pillar(kind: String,x: float,side: int,i: int) -> void:
	var o := out_of(side)
	var p := Vector3(x,0,MID+o*(HALF-.3))
	if kind=="tree":
		limbs(p,o)
	else:
		var paint := "tk_white" if kind=="vault" else "tk_kiwi"
		town.crate(paint,paint,p,.20,0.,true,Vector2(.20,6.5))
		town.crate("mo_foot","mo_foot",p,.26,0.,true,Vector2(.26,.62))
		town.crate(paint,paint,p+Vector3(0,.62,0),.24,0.,true,Vector2(.24,.05))
		rod(p+Vector3(.16,0,o*.05),p+Vector3(.16,6.5,o*.05),.07,paint)
		town.crate("mo_box","mo_foot",p+Vector3(0,2.1,-o*.16),.11,PI if o>0. else 0.)
	for k: Array in IRONS+TAGS+BOXES:
		if k[2]==side and absf(k[1]-x)<.15:
			if k in IRONS: iron(k[0],x,o)
			elif k in TAGS: tag(k[0],p,o)
			else: box(k[0],p,o)
	if kind=="fold":      # 기둥마다 길 쪽으로 내건 천
		var a := p+Vector3(0,4.55,-o*.10)
		rod(a,a+Vector3(0,0,-o*.74),.026,"tk_kiwi")
		cloth("tk_flag_"+FLAGS[(i*2+side)%4],a+Vector3(0,-town.extent("tk_flag_beer").y,-o*.42))
	elif kind=="vault" and i%2==1:
		town.crate("mo_stop" if side else "mo_disc","tk_white",p+Vector3(0,2.75,-o*.40),.03,PI*.5,true)
		rod(p+Vector3(0,3.03,0),p+Vector3(0,3.03,-o*.66),.026,"tk_white")

# 천장에서 내린 쇠막대에 매단 검은 쇠 간판(南新町)
func iron(kind: String,x: float,o: float) -> void:
	var s: Vector2 = town.extent("tk_iron_"+kind)
	var p := Vector3(x,4.55,MID+o*(HALF-.92))
	town.crate("tk_iron_"+kind,"tk_iron",p,.05,PI*.5,true)
	rod(p+Vector3(0,s.y-.05,0),p+Vector3(0,2.36,0),.03,"tk_iron")
	town.crate("tk_white","tk_white",p+Vector3(0,2.30,0),.12,0.,true,Vector2(.12,.08))
	rod(p+Vector3(0,s.y*.5,o*s.x*.5),Vector3(x,p.y+s.y*.5,MID+o*(HALF-.4)),.03,"tk_iron")

# 기둥에서 내민 두 칸 표찰(ライオン通)
func tag(kind: String,p: Vector3,o: float) -> void:
	var s: Vector2 = town.extent("tk_tag_"+kind)
	var a := p+Vector3(0,4.95,-o*(.14+s.x*.5))
	town.crate("tk_tag_"+kind,"tk_kiwi",a,.07,PI*.5,true)
	for y: float in [.08,s.y-.08]: rod(p+Vector3(0,4.95+y,0),a+Vector3(0,y,o*s.x*.5),.03,"tk_kiwi")

# 얇은 불빛 상자(丸亀町)
func box(kind: String,p: Vector3,o: float) -> void:
	var s: Vector2 = town.extent("tk_box_"+kind)
	var a := p+Vector3(0,3.36,-o*(.16+s.x*.5))
	town.crate("tk_box_"+kind,"tk_white",a,.14,PI*.5,true)
	rod(p+Vector3(0,3.36+s.y*.5,0),a+Vector3(0,s.y*.5,o*s.x*.5),.05,"tk_white")

func drop(x: float,n: int) -> void:
	var s: Vector2 = town.extent("tk_drop%d"%n)
	var y := 6.05
	rod(Vector3(x,y,MID-HALF),Vector3(x,y,MID+HALF),.022,"tk_iron")
	for w: float in [-.46,.46]: rod(Vector3(x,y,MID+w*s.x),Vector3(x,y-.10,MID+w*s.x),.02,"tk_iron")
	cloth("tk_drop%d"%n,Vector3(x,y-.09-s.y,MID))

# ---- 어귀: 둥근 천장
const VR := 2.35
const VY := 7.40
func arc_v(t: float,less := 0.) -> Vector2: return Vector2(MID-cos(t)*(VR-less),VY+sin(t)*(VR-less))

func vault(west: float,east: float) -> void:
	for side in 2:
		var o := out_of(side)
		strip("tk_soffit",west,east,Vector2(MID+o*VR,7.04),Vector2(MID+o*HALF,EAVE))
		strip("tk_white",west,east,Vector2(MID+o*VR,VY),Vector2(MID+o*VR,7.0))
		for y: float in [7.02,VY]: rod(Vector3(west,y,MID+o*(VR-.03)),Vector3(east,y,MID+o*(VR-.03)),.09,"tk_white")
		rod(Vector3(west,7.22,MID+o*(VR-.16)),Vector3(east,7.22,MID+o*(VR-.16)),.035,"tk_white")
		var x := west+.9
		while x<east-.3:      # 처마 천장에 박은 둥근 등
			town.face("tk_spot",Vector3(x-.09,6.915,MID+o*3.07-.09),Vector3.RIGHT,Vector3.BACK,Vector2(.18,.18))
			rod(Vector3(x,7.02,MID+o*(VR-.05)),Vector3(x,7.22,MID+o*(VR-.18)),.03,"tk_white")
			x += 1.85
	var n := 14
	for i in n:
		var a := arc_v(PI*i/n)
		var b := arc_v(PI*(i+1)/n)
		if a.y<b.y: strip("tk_milk",west,east,b,a)
		else: strip("tk_milk",west,east,a,b)
		if i%2==0 and i>0: rod(at(west,arc_v(PI*i/n,.03)),at(east,arc_v(PI*i/n,.03)),.035,"tk_white")
	var x := west+.2
	var k := 0
	while x<east:
		for i in n: rod(at(x,arc_v(PI*i/n,.06)),at(x,arc_v(PI*(i+1)/n,.06)),.13 if k%3==0 else .06,"tk_white")
		x += 1.233
		k += 1
	x = west+2.4
	while x<east-1.: 
		town.lamp(Vector3(x,6.7,MID),"ffe9c6",1.35,9.5)
		x += 5.
	# 자전거는 밀고 가라는 판
	var b := Vector3(west_+.5,0,2.55)
	town.crate("tk_push","mo_foot",b,.22,-PI*.5,true)
	town.solid.append(Rect2(b.x-.3,b.z-.45,.6,.9))

# ---- 가운데: 접은 삼각 지붕
func fold(west: float,east: float) -> void:
	var w := 2.2
	var low := 7.62
	var top := 9.72
	for side in 2:
		var o := out_of(side)
		var a := Vector2(MID+o*w,7.45)
		var e := Vector2(MID+o*HALF,EAVE)
		strip("tk_soffit2",west,east,a,e)
		strip("tk_kiwi",west,east,Vector2(a.x,low),a)
		strip("tk_milk",west,east,Vector2(MID,top),Vector2(a.x,low))
		rod(Vector3(west,7.47,a.x-o*.04),Vector3(east,7.47,a.x-o*.04),.09,"tk_kiwi")
		for t: float in [.34,.68]: rod(at(west,Vector2(a.x,low).lerp(Vector2(MID,top),t)-Vector2(0,.05)),at(east,Vector2(a.x,low).lerp(Vector2(MID,top),t)-Vector2(0,.05)),.05,"tk_truss")
		# 처마 천장의 지그재그 등
		var d := (e-a).normalized()
		var drop_ := Vector2(-d.y*-o,-absf(d.x))*.05
		var x := west+.5
		var step := .92
		while x+step*2.<east-.2:
			var p := at(x,a.lerp(e,.10)+drop_)
			var q := at(x+step,a.lerp(e,.66)+drop_)
			var r := at(x+step*2.,a.lerp(e,.10)+drop_)
			for m: Array in [[p,q],[q,r]]:
				rod(m[0]+Vector3(0,.03,0),m[1]+Vector3(0,.03,0),.085,"tk_kiwi")
				rod(m[0],m[1],.045,"tk_zig")
			x += step*2.
	rod(Vector3(west,top-.05,MID),Vector3(east,top-.05,MID),.12,"tk_truss")
	# 삼각 뼈대. 앞뒤 뼈대 사이를 비스듬한 살이 이어 접은 종이처럼 보인다
	var x := west+.35
	while x<east:
		for side in 2:
			var o := out_of(side)
			var foot := Vector3(x,low-.05,MID+o*w)
			rod(foot,Vector3(x,top-.08,MID),.09,"tk_truss")
			if x+1.85<east:
				rod(foot,Vector3(x+.925,top-.10,MID),.05,"tk_truss")
				rod(foot+Vector3(1.85,0,0),Vector3(x+.925,top-.10,MID),.05,"tk_truss")
		rod(Vector3(x,low+.42,MID-1.78),Vector3(x,low+.42,MID+1.78),.05,"tk_truss")
		for m: float in [-.9,.9]: rod(Vector3(x,low+.42,MID),Vector3(x,low+1.05,MID+m*1.3),.04,"tk_truss")
		x += 1.85
	x = west+2.6
	while x<east-1.:
		town.lamp(Vector3(x,6.5,MID),"fff0d8",1.3,9.)
		x += 5.
	# 구간 어귀의 이름 들보
	var s: Vector2 = town.extent("tk_mid")
	town.crate("tk_mid","tk_kiwi",Vector3(west+.28,6.32,MID),.12,-PI*.5,true)
	for m: float in [-.44,.44]: rod(Vector3(west+.28,6.8,MID+m*s.x),Vector3(west+.28,7.5,MID+m*s.x*.68),.06,"tk_kiwi")

# ---- 동쪽: 가지 기둥과 유리 지붕
const TW := 3.42
const TY := 7.75
const TH := 2.75
func arc_t(t: float,less := 0.) -> Vector2: return Vector2(MID-cos(t)*(TW-less),TY+sin(t)*(TH-less))

func limbs(p: Vector3,o: float) -> void:
	round_post("tk_white",p,.115,4.3)
	round_post("mo_foot",p,.15,.30)
	town.crate("tk_white","tk_white",p+Vector3(0,4.22,0),.34,0.,true,Vector2(.34,.10))
	var top := p+Vector3(0,4.3,0)
	for m: float in [-1.,1.]:
		if p.x+m*1.75<east_ and p.x+m*1.75>27.: 
			rod(top,Vector3(p.x+m*1.75,TY,MID+o*TW),.10)
	rod(top,Vector3(p.x,TY,MID+o*TW),.12,"tk_white")
	if absf(p.x-DOME.x)>DOME_R-.2:
		var q := arc_t(PI*.24 if o<0. else PI*.76,.08)
		rod(top,at(p.x,q),.10,"tk_white")

func gap_at(z: float) -> float:      # 돔 안에 드는 자리의 반 너비
	return sqrt(maxf(0.,DOME_R*DOME_R-(z-DOME.z)*(z-DOME.z)))

func tree(west: float,east: float) -> void:
	for side in 2:
		var o := out_of(side)
		var z := MID+o*TW
		var hole := gap_at(z)
		for r: Array in [[west,DOME.x-hole],[DOME.x+hole,east]]:
			strip("tk_louver",r[0],r[1],Vector2(z,TY),Vector2(MID+o*HALF,6.88))
			rod(Vector3(r[0],TY,z-o*.03),Vector3(r[1],TY,z-o*.03),.12,"tk_white")
	var n := 12
	for i in n:
		var a := arc_t(PI*i/n)
		var b := arc_t(PI*(i+1)/n)
		var hole := gap_at((a.x+b.x)*.5)
		for r: Array in [[west,DOME.x-hole],[DOME.x+hole,east]]:
			if a.y<b.y: strip("tk_clear",r[0],r[1],b,a)
			else: strip("tk_clear",r[0],r[1],a,b)
	# 엇갈린 살
	var cell := 1.25
	var m := floori((east-west)/cell)
	for i in m:
		for j in n:
			var x := west+cell*i
			var a := arc_t(PI*j/n,.05)
			var b := arc_t(PI*(j+1)/n,.05)
			if absf(x+cell*.5-DOME.x)<gap_at((a.x+b.x)*.5)+.2: continue
			var up := (i+j)%2==0
			rod(at(x if up else x+cell,a),at(x+cell if up else x,b),.055,"tk_white")
			if i%3==0: rod(at(x,a),at(x,b),.09,"tk_white")
	var x := west+2.4
	while x<east-1.:
		if absf(x-DOME.x)>3.: town.lamp(Vector3(x,6.6,MID),"ffe9cc",1.25,9.5)
		x += 5.
	dome()

func ring(y: float,r: float,w: float,n := 36) -> void:
	for i in n: rod(DOME+Vector3(cos(TAU*i/n)*r,y,sin(TAU*i/n)*r),DOME+Vector3(cos(TAU*(i+1)/n)*r,y,sin(TAU*(i+1)/n)*r),w,"tk_white")

# 마당 앞의 둥근 유리 돔. 길 쪽은 양옆 지붕이 물려 들고, 마당 쪽으로 반쯤 내민다
func dome() -> void:
	var n := 36
	var spot := func(i: int,r: float,y: float) -> Vector3: return DOME+Vector3(cos(TAU*i/n)*r,y,sin(TAU*i/n)*r)
	var edge := func(p: Vector3) -> float:
		var u := (p.z-MID)/TW
		return TY+TH*sqrt(1.-u*u) if absf(u)<1. else 6.72
	for i in n:
		var a: Vector3 = spot.call(i,DOME_R,0.)
		var b: Vector3 = spot.call(i+1,DOME_R,0.)
		var ya: float = edge.call(a)
		var yb: float = edge.call(b)
		quad("tk_clear",a+Vector3.UP*DOME_LOW,b+Vector3.UP*DOME_LOW,b+Vector3.UP*yb,a+Vector3.UP*ya)
		rod(a+Vector3.UP*ya,b+Vector3.UP*yb,.13,"tk_white")
		if i%2==0: rod(a+Vector3.UP*ya,a+Vector3.UP*DOME_LOW,.07,"tk_white")
	ring(DOME_LOW,DOME_R-.04,.20)
	ring(DOME_LOW-.9,DOME_R-.04,.06)
	var steps := 7
	var line := func(k: int) -> Vector2:      # 반지름, 높이
		var t := lerpf(0.,1.32,float(k)/steps)
		return Vector2(DOME_R*cos(t),DOME_LOW+3.3*sin(t))
	for k in steps:
		var p: Vector2 = line.call(k)
		var q: Vector2 = line.call(k+1)
		for i in n:
			quad("tk_clear",spot.call(i,q.x,q.y),spot.call(i+1,q.x,q.y),spot.call(i+1,p.x,p.y),spot.call(i,p.x,p.y))
			if i%2==0 or k<4: rod(spot.call(i,p.x-.05,p.y-.02),spot.call(i,q.x-.05,q.y-.02),.10 if i%6==0 else .045,"tk_white")
		ring(q.y-.02,q.x-.05,.05 if k<steps-1 else .16)
	var cap: Vector2 = line.call(steps)
	for i in n: quad("tk_milk",DOME+Vector3.UP*(cap.y+.35),DOME+Vector3.UP*(cap.y+.35),spot.call(i+1,cap.x,cap.y),spot.call(i,cap.x,cap.y))
	# 마당 쪽으로 내민 테를 기둥에서 받친다
	for px: float in [36.6,40.6]:
		var from := Vector3(px,4.6,MID+HALF-.3)
		for dx: float in [-1.1,.5]:
			var x := px+(dx if px<DOME.x else -dx)
			rod(from,Vector3(x,6.75,DOME.z+gap_z(x)),.10,"tk_white")
	town.lamp(DOME+Vector3(0,8.6,0),"ffe3bd",1.9,10.)
	town.lamp(DOME+Vector3(0,12.4,0),"ffd9b0",1.1,7.)
	for i in 12: 
		var a := TAU*(i+.5)/12.
		town.crate("tk_spot","tk_white",DOME+Vector3(cos(a)*(DOME_R-.18),DOME_LOW-.22,sin(a)*(DOME_R-.18)),.14,PI*.5-a,true,Vector2(.14,.14))
	var s: Vector2 = town.extent("tk_plaza")
	lanes.wet("tk_plaza",Vector3(DOME.x-s.x*.5,.007,MID-s.y*.5),s)

func gap_z(x: float) -> float: return sqrt(maxf(0.,DOME_R*DOME_R-(x-DOME.x)*(x-DOME.x)))

# 지붕과 지붕이 만나는 자리: 두 단면의 틈을 가리는 흰 막벽
func seam(x: float) -> void:
	var n := 24
	for i in n:
		var z0 := MID-TW+TW*2.*i/n
		var z1 := MID-TW+TW*2.*(i+1)/n
		var y0 := under((z0-MID),x)
		var y1 := under((z1-MID),x)
		for q: float in [-.10,.10]: quad("tk_soffit",Vector3(x+q,over(z0-MID,x),z0),Vector3(x+q,over(z1-MID,x),z1),Vector3(x+q,y1,z1),Vector3(x+q,y0,z0))
		rod(Vector3(x,y0,z0),Vector3(x,y1,z1),.20,"tk_white")

func over(u: float,x: float) -> float: return maxf(under(u,x),under(u,x,true))+.12

func under(u: float,x: float,high := false) -> float:
	var v := absf(u)
	var a := 7.0 if v>VR else VY+sqrt(VR*VR-v*v)
	var b := lerpf(7.45,6.85,(v-2.2)/1.6) if v>2.2 else lerpf(9.72,7.62,v/2.2)
	var c := TY+TH*sqrt(maxf(0.,1.-v*v/(TW*TW)))
	if high: return maxf(a,b) if x<0. else maxf(b,c)
	return minf(a,b) if x<0. else minf(b,c)

func mouth() -> void:
	gate(west_-.35,0.)
	# 동쪽 끝: 유리 지붕의 단면이 그대로 드러난 어귀와 이름 들보
	var e := east_+.05
	for i in 12:
		for q: float in [.05,.42]: rod(at(e,arc_t(PI*i/12,q)),at(e,arc_t(PI*(i+1)/12,q)),.12,"tk_white")
		rod(at(e,arc_t(PI*i/12,.05)),at(e,arc_t(PI*(i+1)/12,.42)),.05,"tk_white")
	town.crate("tk_east","tk_white",Vector3(e+.1,6.75,MID),.22,PI*.5,true)
	town.lamp(Vector3(e+1.8,7.6,MID),"ffe9c8",.9,6.)

# 반달 문. turn_ 0 은 서쪽, PI 는 동쪽을 본다. 그림 앞뒤 사이에 두툼한 테를 두른다
func gate(x: float,turn_: float) -> void:
	var s: Vector2 = town.extent("tk_gate")
	var u := 1./32.
	var m := Basis(Vector3.UP,turn_)
	var hub := Vector3(x,6.30+s.y-136.*u,MID)
	var top := s.y-(s.y-136.*u)
	town.face("tk_gate",hub+m*Vector3(-.30,top,-s.x*.5),m*Vector3.BACK,Vector3.DOWN,s)
	town.face("tk_gate_back",hub+m*Vector3(.30,top,s.x*.5),m*Vector3.FORWARD,Vector3.DOWN,s)
	var r := 128.*u
	var n := 28
	for i in n:
		var a := Vector3(0,sin(PI*i/n)*r,-cos(PI*i/n)*r)
		var b := Vector3(0,sin(PI*(i+1)/n)*r,-cos(PI*(i+1)/n)*r)
		var f := Vector3(.34,0,0)
		quad("tk_white",hub+m*(a-f),hub+m*(a+f),hub+m*(b+f),hub+m*(b-f))
		rod(hub+m*(a-f*.94),hub+m*(b-f*.94),.09,"tk_white")
		var k := 1.-15.*u/r
		rod(hub+m*(a*k-f*.97),hub+m*(b*k-f*.97),.07,"tk_blue")
	for y: float in [-.27,.01]: town.face("tk_white",hub+m*Vector3(-.30,y,-s.x*.5+.05),m*Vector3.BACK,m*Vector3.RIGHT,Vector2(s.x-.1,.60))
	for o: float in [-1.,1.]: town.face("tk_white",hub+m*Vector3(-.30,0,o*(s.x*.5-.05)),m*Vector3.RIGHT,Vector3.DOWN,Vector2(.6,.28))
	# 반달 위에 선 글자
	var words := "SHIOMI HONDORI"
	for i in words.length():
		if words[i]==" ": continue
		var a := (i-(words.length()-1)*.5)*.118
		var up := Vector3(0,cos(a),sin(a))
		var right := Vector3(0,-sin(a),cos(a))
		var g: Vector2 = town.extent("tk_l_"+words[i])
		town.face("tk_l_"+words[i],hub+m*(Vector3(-.30,0,0)+up*(r+.16+g.y)-right*g.x*.5),m*right,m*-up,g)
		rod(hub+m*(Vector3(-.27,0,0)+up*r),hub+m*(Vector3(-.27,0,0)+up*(r+.3)),.03,"tk_white")
	for w: float in [-2.7,0.,2.7]:      # 문을 비추는 등
		rod(hub+m*Vector3(-.3,-.1,w),hub+m*Vector3(-1.,.05,w),.035,"tk_white")
		town.lamp(hub+m*Vector3(-1.5,1.,w),"ffe6c4",.28,5.)
