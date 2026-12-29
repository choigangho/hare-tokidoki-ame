extends "res://pixel/RoofHyogo.gd"
## 오노미치 상점가 사진을 따른 세모지붕(2026-12-29 21:29 사용자). 거리 끝까지 한 디자인이다.
## 양옆은 가는 널을 댄 휜 천장, 가운데는 골진 띠를 두른 천창. 납작한 철판 보를 세로로 세워 촘촘히 건너지르고 그 위에 투명 골판을 얹는다.
## 지붕은 구간마다 한 단씩 높낮이가 바뀌고, 그 사이는 골판으로 막는다. 간격마다 당김줄, 종 모양 등, 장대에 매단 확성기. 시장 표시는 천 현수막.
## 어귀의 문과 기둥, 가게마다 다른 세로 간판은 RoofHyogo.gd 것을 그대로 쓴다. 그림은 tools/pixel/own/sato.py
const OPEN_ := 1.80      # 천창의 반 너비
const LIP := 7.46        # 휜 천장이 끝나고 띠가 서는 높이
const RIM_ := 8.16       # 유리의 처마
const RIDGE_ := .66      # 유리가 솟은 높이(물매 20도)
const DEEP := .37        # 유리에서 보 밑면까지
const STEP_ := .925
const SHEEN := .34       # 바닥이 비치는 세기. 0이면 비치지 않는다(2026-12-29 22:53 사용자: 살짝만, 젖은 느낌은 말고)
const LIFT := .46
const RISERS := [-20.6,-5.8,13.6,31.2,46.0,61.4,76.2,90.6,105.4,120.2,135.,149.8,164.6,179.4]      # 지붕 높이가 바뀌는 자리. 57 너머는 촬영용으로 늘린 거리(--longer)에서만 쓴다
var steps_ := []
const FLAGS_ := [["in",-17.6],["mid",3.4],["alley",24.4],["far",44.4]]

# 낮은 집과 골목 위의 덧지붕: 서쪽 끝, 동쪽 끝, 쪽, 뒤 끝의 높이. 원본 거리 사진대로 두 가지다.
# 높이가 0 이면 골목과 모퉁이(N252·N297): 처마에서 골판을 세로로 내리고 그 끝에서 뒤로 투명 지붕을 잇는다.
# 아니면 줄 가운데 낀 낮은 집(N233): 골판 없이 처마에서 바로 휜 투명 지붕이 그 집 지붕 위로 내려앉는다.
# 처마만큼 높은 집은 비스듬한 골판(eaves)으로 틈만 덮고, 마당은 비운다
const LEANS := [[-28.5,-25.0,0,0.],[16.5,22.45,0,4.75],[22.45,26.95,0,6.0],[26.95,30.05,0,0.],[30.05,35.4,0,4.72],[-16.5,-11.7,1,4.75],[8.95,14.85,1,5.2]]
func brims(side: int,west: float,east: float) -> Array:
	var all := []
	for r: Array in super(side,west,east):
		var x: float = r[0]
		for k: Array in LEANS:
			if k[2]!=side or k[0]>=r[1] or k[1]<=x: continue
			if k[0]-x>.3: all.append([x,k[0]])
			x = k[1]
		all.append([x,r[1]])
	return all

func lift(x: float) -> float:
	var n := 0
	for r: float in RISERS: n += int(x>=r)
	return LIFT if n%2==0 else 0.

func slope(d: float) -> float: return RIM_+RIDGE_*(1.-absf(d)/OPEN_)

func side_h(t: float) -> Vector2: return Vector2(lerpf(HALF,OPEN_,t),EAVE+(LIP-EAVE)*sqrt(1.-(1.-t)*(1.-t)))

func bend(side: int,t: float,drop := 0.) -> Vector2:
	var p := side_h(clampf(t*2.2/(HALF-OPEN_),0.,1.))
	return Vector2(MID+out_of(side)*p.x,p.y-drop)

# 꼬치구이집 덕트 둘레 함석의 기울기
func lean(t: float) -> float: return (bend(1,t+.03).y-bend(1,t-.03).y)/(.06*2.2)

func pane(x0: float,x1: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := lift((x0+x1)*.5)
	var a := Vector2(MID+.02,slope(.02)-.02+up)
	var b := Vector2(MID+OPEN_,slope(OPEN_)-.02+up)
	var all := [at(x0,a),at(x1,a),at(x1,b),at(x0,b)]
	for k: int in [0,1,2,0,2,3]: tool.add_vertex(all[k])
	return tool.commit()

func build(owner_in: Control,west: float,east: float,north: Array,south: Array) -> void:
	town = owner_in
	lanes = town.lanes
	west_ = west
	east_ = east
	steps_ = RISERS.filter(func(r: float) -> bool: return r<east-2.)
	eaves("vault",west,east)
	posts_ = 0
	for side in 2:
		for x: float in [north,south][side]: column(x,side)
	lanes.wet("ar_pave",Vector3(west+.1,.006,MID-3.69),Vector2(east-west-.2,7.375))      # 지붕 밑은 비를 안 맞아 마른 돌바닥. 닳아서 은은하게만 비친다
	town.skin("ar_pave").set_shader_parameter("polish",SHEEN)
	sides(west,east)
	for k: Array in LEANS:
		if k[3]>0.: arch(k[0],k[1],k[2],k[3])
		else: lean_to(k[0],k[1],k[2])
	var from := west
	for r: float in steps_+[east]:
		skylight(from,r)
		if r<east: riser(r)
		from = r
	fittings(west,east)
	for side in 2: stays([north,south][side],side)
	for k: Array in SIGNS+EAST_SIGNS: post_sign(k[0],k[1],k[2])
	for k: Array in FLAGS_: banner(k[0],k[1])
	above(west,east)
	for k: Array in BIKES:
		var at_ := Vector3(k[1],0,MID+out_of(k[2])*3.05)
		var bike: MeshInstance3D = town.loose(k[0],at_,false)
		bike.rotation.y = k[3]
		town.solid.append(Rect2(at_.x-.8,at_.z-.22,1.6,.44))
	var b := Vector3(west+.5,0,2.55)
	town.crate("tk_push","mo_foot",b,.22,-PI*.5,true)
	town.solid.append(Rect2(b.x-.3,b.z-.45,.6,.9))

# 양옆의 휜 천장과 천창을 두른 띠
func sides(west: float,east: float) -> void:
	for side in 2:
		var o := out_of(side)
		var since := 0.
		var last := side_h(1.)
		for i in range(9,-1,-1):
			var p := side_h(pow(i/10.,1.5))
			strip("ar_slat",west,east,Vector2(MID+o*last.x,last.y),Vector2(MID+o*p.x,p.y),since)
			since += last.distance_to(p)
			last = p
		var z := MID+o*OPEN_
		town.face("ar_band",Vector3(west if o<0. else east,LIP+.38,z),Vector3.RIGHT*-o,Vector3.DOWN,Vector2(east-west,.40))
		rod(Vector3(west,LIP-.02,z-o*.01),Vector3(east,LIP-.02,z-o*.01),.055,"mo_steel")
		rod(Vector3(west,LIP+.39,z-o*.02),Vector3(east,LIP+.39,z-o*.02),.05,"ar_beam")

# 천창 한 구간
func skylight(x0: float,x1: float) -> void:
	var up := lift((x0+x1)*.5)
	for side in 2:
		var o := out_of(side)
		var z := MID+o*OPEN_
		strip("ar_glass",x0,x1,Vector2(MID,slope(0.)+up),Vector2(z,slope(OPEN_)+up))
		strip("ar_outer",x0,x1,Vector2(MID,slope(0.)+up+.05),Vector2(MID+o*(OPEN_+.16),slope(OPEN_+.16)+up+.05))
		rod(Vector3(x0,slope(OPEN_*.5)+up-.05,MID+o*OPEN_*.5),Vector3(x1,slope(OPEN_*.5)+up-.05,MID+o*OPEN_*.5),.055,"ar_beam")
		rod(Vector3(x0,RIM_+up-.04,z-o*.03),Vector3(x1,RIM_+up-.04,z-o*.03),.07,"ar_beam")
		# 띠와 유리 사이: 낮은 구간은 좁은 틈, 높은 구간은 트러스가 선다
		town.face("ar_corr",Vector3(x0,RIM_+up,z+o*.05),Vector3.RIGHT,Vector3.DOWN,Vector2(x1-x0,RIM_+up-LIP-.36))
		if up>0.:
			var x := x0+.1
			var k := 0
			while x<x1-.1:
				var n := minf(x+STEP_*.5,x1-.05)
				var lo := Vector3(x,LIP+.40,z-o*.03)
				var hi := Vector3(n,RIM_+up-.06,z-o*.03)
				if k%2: rod(Vector3(x,hi.y,lo.z),Vector3(n,lo.y,lo.z),.032,"ar_beam")
				else: rod(lo,hi,.032,"ar_beam")
				rod(Vector3(x,lo.y,lo.z),Vector3(x,hi.y,lo.z),.045,"ar_beam")
				x += STEP_*.5
				k += 1
	var x := x0+.12
	while x<x1-.05:
		beam(x,up)
		x += STEP_

# 세로로 세운 H형강 보(2026-12-29 23:05 사용자). 얇은 웹의 위아래에 넓은 날개가 붙고, 꼭대기 밑은 둥글게 휘어 춤이 깊어진다.
# 유리는 보에 바로 얹히지 않는다. 보 위에 토막 받침을 놓고 가는 살을 한 줄 더 얹어, 그 사이로 틈이 보인다
const WEB := .013      # 웹 두께의 반
const WING := .062     # 날개 너비의 반
const GAP := .085      # 유리에서 보 윗면까지
func beam(x: float,up: float) -> void:
	var ds := [OPEN_-.02,1.2,.66,.42,.2,0.]
	var low := func(d: float) -> float:
		if d>=.66: return slope(d)-DEEP
		return slope(.66)-DEEP+RIDGE_/OPEN_*.66*.5*(1.-(d/.66)*(d/.66))
	for o: float in [-1.,1.]:
		for i in ds.size()-1:
			var near: float = ds[i] if o<0. else ds[i+1]
			var far: float = ds[i+1] if o<0. else ds[i]
			var a := Vector2(MID+o*near,slope(near)+up-GAP)
			var b := Vector2(MID+o*far,slope(far)+up-GAP)
			var a2 := Vector2(a.x,low.call(near)+up)
			var b2 := Vector2(b.x,low.call(far)+up)
			quad("ar_web",at(x-WEB,a),at(x-WEB,b),at(x-WEB,b2),at(x-WEB,a2))
			quad("ar_web",at(x+WEB,b),at(x+WEB,a),at(x+WEB,a2),at(x+WEB,b2))
			wing(x,a,b)
			wing(x,a2+Vector2(0,.02),b2+Vector2(0,.02))
		rod(at(x,Vector2(MID+o*OPEN_,slope(OPEN_)+up-.02)),at(x,Vector2(MID,slope(0.)+up-.02)),.04,"ar_beam")
		for d: float in [1.62,.95,.16]:      # 토막 받침
			town.crate("ar_beam","ar_beam",Vector3(x,slope(d)+up-GAP-.01,MID+o*d),.07,0.,true,Vector2(.10,.07))
	# 용마루 이음판: 웹 양쪽에서 날개 끝까지
	for o: float in [-1.,1.]:
		var top := Vector2(MID+o*.012,slope(0.)+up-GAP)
		var foot := Vector2(top.x,low.call(0.)+up)
		quad("ar_beam",at(x-o*WING,top),at(x+o*WING,top),at(x+o*WING,foot),at(x-o*WING,foot))

# 날개 한 장. a·b 는 윗면의 두 끝(b 의 z 가 크다)
func wing(x: float,a: Vector2,b: Vector2) -> void:
	var t := Vector2(0,.02)
	quad("ar_beam",at(x-WING,a),at(x-WING,b),at(x+WING,b),at(x+WING,a))
	quad("ar_wing",at(x+WING,b-t),at(x+WING,a-t),at(x-WING,a-t),at(x-WING,b-t))
	quad("ar_beam",at(x-WING,a),at(x-WING,b),at(x-WING,b-t),at(x-WING,a-t))
	quad("ar_beam",at(x+WING,b),at(x+WING,a),at(x+WING,a-t),at(x+WING,b-t))

# 지붕 높이가 바뀌는 자리: 누운 골판, 세 기둥과 세모 덧판
func riser(x: float) -> void:
	var west_high := lift(x-.1)>lift(x+.1)
	for o: float in [-1.,1.]:
		var a := Vector2(MID+o*OPEN_,slope(OPEN_))
		var b := Vector2(MID,slope(0.))
		if o>0.:
			var t := a
			a = b
			b = t
		var u := Vector2(0,LIFT)
		quad("ar_corr",at(x-.01,a+u),at(x-.01,b+u),at(x-.01,b),at(x-.01,a))
		quad("ar_corr",at(x+.01,b+u),at(x+.01,a+u),at(x+.01,a),at(x+.01,b))
	var s := -.05 if west_high else .05
	for d: float in [-OPEN_+.03,-OPEN_*.5,0.,OPEN_*.5,OPEN_-.03]:
		rod(Vector3(x+s,slope(d)-.02,MID+d),Vector3(x+s,slope(d)+LIFT,MID+d),.06,"ar_beam")
		for w: float in [-1.,1.]:
			if absf(d+w*.12)>OPEN_: continue
			var p := Vector3(x+s*1.3,slope(d)+LIFT-.02,MID+d)
			var q := Vector3(x+s*1.3,slope(d+w*.13)+LIFT-.02,MID+d+w*.13)
			quad("ar_beam",p,q,p-Vector3(0,.16,0),p-Vector3(0,.15,0))
	for o: float in [-1.,1.]:
		for h: float in [0.,LIFT]: rod(at(x+s,Vector2(MID+o*OPEN_,slope(OPEN_)+h-.02)),at(x+s,Vector2(MID,slope(0.)+h-.02)),.065,"ar_beam")

# 여덟 모 갓. 위 반지름과 아래 반지름이 다르다
func cone(title: String,p: Vector3,r0: float,r1: float,high: float) -> void:
	for i in 8:
		var a := Vector3(sin(TAU*i/8.),0,cos(TAU*i/8.))
		var b := Vector3(sin(TAU*(i+1)/8.),0,cos(TAU*(i+1)/8.))
		quad(title,p+a*r0,p+b*r0,p+b*r1-Vector3(0,high,0),p+a*r1-Vector3(0,high,0))

# 용마루를 따라 달리는 것: 전선 받침, 종 모양 등, 확성기, 시계
func fittings(west: float,east: float) -> void:
	var from := west
	for r: float in steps_+[east]:
		var y := slope(0.)+lift((from+r)*.5)-.54
		for z: float in [-.09,.09]: rod(Vector3(from,y,MID+z),Vector3(r,y,MID+z),.032,"mo_foot")
		for k: Array in [[-.03,.05],[.04,.04]]: rod(Vector3(from,y+k[1],MID+k[0]),Vector3(r,y+k[1]-.01,MID+k[0]),.026,"mo_foot")
		var x := from+.3
		while x<r:
			rod(Vector3(x,y,MID-.09),Vector3(x,y,MID+.09),.03,"mo_foot")
			x += .46
		from = r
	var x := west+2.2
	var n := 0
	while x<east-1.:
		var y := slope(0.)+lift(x)-.56
		var p := Vector3(x,y,MID)
		rod(p,p-Vector3(0,.13,0),.03,"mo_foot")
		town.crate("mo_steel","mo_foot",p-Vector3(0,.12,0),.07,0.,true,Vector2(.05,.07))
		p.y -= .13
		cone("ar_bell",p,.075,.085,.30)
		cone("ar_bell",p-Vector3(0,.30,0),.09,.225,.30)
		cone("ar_bell",p-Vector3(0,.60,0),.235,.235,.045)
		for k in 4:      # 갓을 잡는 네 다리
			var out := Vector3(sin(PI*k*.5+.4),0,cos(PI*k*.5+.4))
			rod(p-Vector3(0,.22,0)+out*.09,p-Vector3(0,.42,0)+out*.16,.022,"ar_bell")
		for k in 8:
			var a := Vector3(sin(TAU*k/8.),0,cos(TAU*k/8.))*.21
			var b := Vector3(sin(TAU*(k+1)/8.),0,cos(TAU*(k+1)/8.))*.21
			var c := p-Vector3(0,.63,0)
			quad("ar_bulb" if k%1==0 else "",c+a,c+b,c,c)
		town.lamp(p-Vector3(0,.95,0),"ffe9c6",2.3 if town.gloomy else 1.45,9.5)
		if n%3==1: speaker(x+1.3,-.32 if n%2 else .34)
		x += 4.62
		n += 1
	# 시계는 확성기처럼 장대에 매단다
	var c: Vector2 = town.extent("clock")
	var cx := -12.6
	rod(Vector3(cx,slope(0.)+lift(cx)-.4,MID),Vector3(cx,5.62+c.y,MID),.035,"ar_beam")
	for s: float in [-1.,1.]:
		town.face("clock",Vector3(cx+s*.05,5.62+c.y,MID+s*c.x*.5),Vector3(0,0,-s),Vector3.DOWN,c)
	for k: Array in [[-9.0,-1.4],[22.1,.7],[38.4,1.1]]:      # 보 위의 새 둥지
		town.loose("ar_nest",Vector3(k[0],slope(k[1])+lift(k[0])-DEEP+.03,MID+k[1]))

func speaker(x: float,z: float) -> void:
	var top := slope(z)+lift(x)-.1
	rod(Vector3(x,6.62,MID+z),Vector3(x,top,MID+z),.035,"ar_beam")
	town.crate("ar_speaker","ar_side",Vector3(x,6.26,MID+z),.26,PI*.5,true)
	for q: float in [-.18,.18]: rod(Vector3(x,6.64,MID+z),Vector3(x,6.60,MID+z+q),.02,"mo_foot")
	rod(Vector3(x+.03,top,MID+z+.03),Vector3(x+.06,6.6,MID+z+.05),.014,"mo_foot")

# 낮은 집 위의 휜 투명 지붕. 가는 살 두 가닥씩이 처마에서 내려오고, 긴 살은 가운데 하나뿐이라 훤하다
func arch(x0: float,x1: float,side: int,foot: float) -> void:
	var o := out_of(side)
	var all := []
	for i in 7:
		var t := i/6.
		all.append(Vector2(MID+o*(HALF+.12+3.0*t),lerpf(7.0,foot,t*.45+t*t*.55)))
	for i in 6:
		strip("ar_clear",x0,x1,all[i],all[i+1],i*.6)
		strip("ar_outer",x0,x1,all[i]+Vector2(0,.05),all[i+1]+Vector2(0,.05),i*.6)
	for i: int in [0,3,6]: rod(at(x0,all[i]),at(x1,all[i]),.05,"mo_foot")
	var n := maxi(1,roundi((x1-x0)/1.7))
	for i in n+1:
		var x := lerpf(x0+.03,x1-.03,float(i)/n)
		for q: float in ([-.09,.09] if i>0 and i<n else [0.]):
			for k in 6: rod(at(x+q,all[k]-Vector2(0,.03)),at(x+q,all[k+1]-Vector2(0,.03)),.026,"mo_foot")

func lean_to(x0: float,x1: float,side: int) -> void:
	var o := out_of(side)
	var top := Vector2(MID+o*(HALF+.16),6.90)
	var low := Vector2(top.x,5.86)
	var back := Vector2(MID+o*(HALF+3.5),6.34)      # 뒤가 조금 높아 빗물이 처마 홈통으로 흐른다
	strip("mo_side",x0,x1,top,low)
	strip("ar_glass",x0,x1,back,low)
	strip("ar_outer",x0,x1,back+Vector2(0,.05),low+Vector2(0,.05))
	for p: Vector2 in [top,top.lerp(low,.5),low,low.lerp(back,.34),low.lerp(back,.67),back]: rod(at(x0,p),at(x1,p),.05,"mo_foot")
	var n := int(ceilf((x1-x0)/.95))
	for i in n+1:
		var x := lerpf(x0,x1,float(i)/n)
		rod(at(x,top),at(x,low),.035,"mo_foot")
		rod(at(x,low-Vector2(0,.04)),at(x,back-Vector2(0,.04)),.045,"mo_foot")
		if i%3==0: rod(at(x,top+Vector2(0,.1)),at(x,low.lerp(back,.67)),.03,"mo_foot")      # 처마에서 비스듬히 당긴 버팀대

# 현수막이나 장식을 오르내리는 줄(2026-12-29 22:46 사용자: 위가 아니라 아래로 이어진다). 사진대로 천창 띠의 작은 도르래에서
# 두 가닥이 가파르게 내려와 기둥의 손 닿을 만한 데(2.6m쯤)에 감겨 묶이고, 남은 줄은 다발로 늘어진다. 기둥마다 하나
func stays(posts: Array,side: int) -> void:
	var o := out_of(side)
	for i in posts.size():
		var x: float = posts[i]
		var way := 1. if i<posts.size()-1 else -1.
		var hook := Vector3(x+way*1.75,LIP+.16,MID+o*(OPEN_-.04))
		var a := hook-Vector3(0,.17,0)
		var b := Vector3(x+way*.15,2.62,MID+o*(HALF-.47))
		rod(hook,a+Vector3(0,.05,0),.022,"mo_foot")
		town.crate("mo_foot","mo_foot",a-Vector3(0,.04,0),.03,0.,true,Vector2(.07,.10))
		rod(a+Vector3(-.03,0,0),b+Vector3(0,.03,0),.017,"tk_white")
		rod(a+Vector3(.03,0,0),b-Vector3(0,.03,0),.017,"tk_white")
		# 기둥을 감은 세 바퀴와 매듭, 늘어진 다발
		var c := Vector3(x,0,MID+o*(HALF-.3))
		for y: float in [2.56,2.60,2.64]:
			for k in 4:
				var p := Vector3([-.15,.15,.15,-.15][k],y,[-.15,-.15,.15,.15][k])
				var q := Vector3([.15,.15,-.15,-.15][k],y,[-.15,.15,.15,-.15][k])
				rod(c+p,c+q,.026,"tk_white")
		town.crate("tk_white","tk_white",b-Vector3(0,.06,0),.07,0.,true,Vector2(.07,.10))
		for k: Array in [[-.03,.62],[0.,.50],[.03,.70]]:
			rod(b+Vector3(k[0]*.4,-.04,0),b+Vector3(k[0],-k[1]*.55,-o*.02),.018,"tk_white")
			rod(b+Vector3(k[0],-k[1]*.55,-o*.02),b+Vector3(k[0]*.3,-k[1],0),.018,"tk_white")

# 시장이 함께 쓰는 풀색 현수막. 장대에 매어 줄로 띠에 걸고 아래 귀도 줄로 당긴다. 앞뒤 글이 다르다
func banner(kind: String,x: float) -> void:
	var s: Vector2 = town.extent("ar_flag_"+kind+"_w")
	var y := 6.62
	rod(Vector3(x,y,MID-s.x*.5-.35),Vector3(x,y,MID+s.x*.5+.35),.04,"ar_beam")
	var node: MeshInstance3D = town.loose("ar_flag_"+kind+"_e",Vector3(x+.03,y-.05-s.y,MID),false)
	node.set_meta("turn",PI*.5)
	node.set_meta("sway",.02)
	town.cloths.append(node)
	var back: MeshInstance3D = town.loose("ar_flag_"+kind+"_w",Vector3.ZERO,false)
	back.reparent(node,false)
	back.transform = Transform3D(Basis(Vector3.UP,PI),Vector3(0,0,-.02))
	for o: float in [-1.,1.]:
		for q: float in [.17,.5]: rod(Vector3(x,y,MID+o*s.x*q),Vector3(x,y-.06,MID+o*s.x*q),.03,"mo_foot")
		rod(Vector3(x,y,MID+o*(s.x*.5+.2)),Vector3(x+.5,LIP+.05,MID+o*OPEN_),.016,"mo_steel")
		rod(Vector3(x,y,MID+o*(s.x*.5+.2)),Vector3(x-.5,LIP+.05,MID+o*OPEN_),.016,"mo_steel")
		rod(Vector3(x,y-s.y,MID+o*s.x*.5),Vector3(x,4.75,MID+o*(HALF-.1)),.014,"mo_steel")

# 지붕 바깥: 휜 천장을 덮은 함석, 점검 통로와 난간, 홈통, 지붕을 넘는 다리
func above(west: float,east: float) -> void:
	for side in 2:
		var o := out_of(side)
		var skin := [Vector2(OPEN_+.08,7.86),Vector2(3.35,7.52),Vector2(HALF+.14,6.90)]
		for i in 2: strip("mo_steel",west,east,Vector2(MID+o*skin[i].x,skin[i].y),Vector2(MID+o*skin[i+1].x,skin[i+1].y))
		var z := MID+o*3.0
		town.face("tk_grate",Vector3(west,7.80,z-.34),Vector3.RIGHT,Vector3.BACK,Vector2(east-west,.68))
		for q: float in [-.34,.34]: rod(Vector3(west,7.77,z+q),Vector3(east,7.77,z+q),.06,"mo_steel")
		var rail := z+o*.34
		for y: float in [8.26,8.70]: rod(Vector3(west,y,rail),Vector3(east,y,rail),.035,"mo_steel")
		rod(Vector3(west,6.93,MID+o*(HALF+.22)),Vector3(east,6.93,MID+o*(HALF+.22)),.14,"mo_steel")
		var x := west+.3
		while x<east:
			rod(Vector3(x,7.5,rail),Vector3(x,8.70,rail),.04,"mo_steel")
			rod(Vector3(x,7.6,z-o*.34),Vector3(x,7.77,z-o*.34),.05,"mo_steel")
			x += 1.85
	var from := west
	for r: float in steps_+[east]:
		var y := slope(0.)+lift((from+r)*.5)+.07
		rod(Vector3(from,y,MID),Vector3(r,y,MID),.12,"mo_steel")      # 용마루 덮개
		var x := from+.12
		while x<r:
			for o: float in [-1.,1.]: rod(Vector3(x,y-.02,MID),Vector3(x,slope(OPEN_+.16)+y-slope(0.)-.01,MID+o*(OPEN_+.16)),.035,"mo_steel")
			x += STEP_*2.
		from = r
	for bx: float in [-17.,3.5,23.,43.]: crossing(bx,7.82)
