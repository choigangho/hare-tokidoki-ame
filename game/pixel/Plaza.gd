extends RefCounted
## 상점가 어귀의 바깥(원본 N293~N297). 잔돌 판을 깐 쉼터와 동상, 큰길의 난간과 표지, 할인 표 가게의 노란 간판, 세모 창 카페, 흰 은행.
## 자리는 본편의 PlazaFront.gd 와 거리 사진에서 잰 것이다. 그림은 tools/pixel/own/plaza.py, 동상은 own/statue.py(모양)와 clay.gdshader(겉).
const PLINTH := [Vector2(-35.25,-1.73),Vector2(-35.13,-4.39),Vector2(-38.52,-3.66),Vector2(-38.32,-1.51)]      # 안쪽 앞, 큰길 앞, 큰길 뒤, 안쪽 뒤
const TALL := .54
const FROM := Vector2(-38.52,-3.63)      # 흰 타일 낮은 담. 대좌에서 서쪽으로 큰길을 따라간다
const TO := Vector2(-50.99,-.96)
const BANK := 4.55      # 은행 앞선
const CAFE := 4.66
var town: Control

func build(owner_in: Control) -> void:
	town = owner_in
	var was: Array = [town.stage,town.bins]      # 지붕 밖이라 바깥 공기를 입힌다(Village.gd 의 airy)
	var home := Node3D.new()
	home.name = "Plaza"
	town.street.add_child(home)
	town.stage = home
	town.bins = {}
	ground()
	plinth()
	low_wall()
	pots()
	bollards()
	rail()
	signs()
	tickets()
	cafe()
	bank()
	town.pack()
	if town.village:
		for part in home.find_children("*","MeshInstance3D",true,false):
			part.material_override = town.village.airy(part.material_override)
	statue()
	town.stage = was[0]
	town.bins = was[1]

# ---- 연장
func quad(title: String,p: Array,uv: Array) -> void:
	# p 는 왼쪽 위, 오른쪽 위, 오른쪽 아래, 왼쪽 아래. uv 는 미터
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	var whole: Vector2 = town.extent(title)
	var r: Vector3 = ((p[1] as Vector3)-p[0]).normalized()
	var d: Vector3 = ((p[3] as Vector3)-p[0]).normalized()
	var n := r.cross(-d).normalized()
	for k: int in [0,1,2,0,2,3]:
		tool.set_normal(n)
		tool.set_tangent(Plane(r,1. if n.cross(r).dot(d)>0. else -1.))
		tool.set_uv((uv[k] as Vector2)/whole)
		tool.add_vertex(p[k])

func wall(title: String,a: Vector3,b: Vector3,high: float,from := 0.) -> void:
	# a 에서 b 로 가는 밑선 위에 세운 면. 보는 쪽에서 a 가 왼쪽
	var w := a.distance_to(b)
	var up := Vector3.UP*high
	quad(title,[a+up,b+up,b,a],[Vector2(from,0),Vector2(from+w,0),Vector2(from+w,high),Vector2(from,high)])

func top(title: String,ring: Array,y: float) -> void:
	# 납작한 윗면. 네 모서리는 위에서 보아 시계 방향이고 그림은 미터로 깐다
	var p := ring.map(func(q: Vector2) -> Vector3: return Vector3(q.x,y,q.y))
	quad(title,p,ring.map(func(q: Vector2) -> Vector2: return Vector2(q.x+80.,q.y+40.)))

func block(title: String,lid: String,ring: Array,y0: float,y1: float) -> void:
	for i in 4:
		var a: Vector2 = ring[i]
		var b: Vector2 = ring[(i+1)%4]
		wall(title,Vector3(b.x,y0,b.y),Vector3(a.x,y0,a.y),y1-y0)
	top(lid,ring,y1)

func drum(title: String,at: Vector3,low: float,high_: float,high: float,lid := "",n := 14) -> void:
	var long := TAU*maxf(low,high_)
	for i in n:
		var a := TAU*i/n
		var b := TAU*(i+1)/n
		var u := Vector3(sin(a),0,cos(a))
		var v := Vector3(sin(b),0,cos(b))
		var up := Vector3.UP*high
		quad(title,[at+u*high_+up,at+v*high_+up,at+v*low,at+u*low],[Vector2(long*i/n,0),Vector2(long*(i+1)/n,0),Vector2(long*(i+1)/n,high),Vector2(long*i/n,high)])
		if lid:
			var c := at+up-Vector3.UP*.03
			quad(lid,[c,c,c+v*high_*.93,c+u*high_*.93],[Vector2(.25,.25),Vector2(.25,.25),Vector2(.25+v.x*.2,.25+v.z*.2),Vector2(.25+u.x*.2,.25+u.z*.2)])

func pole(title: String,a: Vector3,b: Vector3,r: float,n := 8) -> void:
	var d := (b-a).normalized()
	var u := d.cross(Vector3(.31,.23,.92)).normalized()
	var w := u.cross(d)
	var long := a.distance_to(b)
	for i in n:
		var p := u*cos(TAU*i/n)+w*sin(TAU*i/n)
		var q := u*cos(TAU*(i+1)/n)+w*sin(TAU*(i+1)/n)
		quad(title,[b+p*r,b+q*r,a+q*r,a+p*r],[Vector2(.1875*i/n,0),Vector2(.1875*(i+1)/n,0),Vector2(.1875*(i+1)/n,long),Vector2(.1875*i/n,long)])

func shut(p: Vector2,r: float) -> void: town.solid.append(Rect2(p.x-r,p.y-r,r*2.,r*2.))

func shut_line(a: Vector2,b: Vector2,r: float) -> void:
	var n := ceili(a.distance_to(b)/.35)
	for i in n+1: shut(a.lerp(b,float(i)/n),r)

# 바닥에 까는 네모. 마을 뼈대의 걷는 높이도 같은 높이로 맞춘다
func pave(title: String,ring: Array,y: float,walk := true) -> void:
	top(title,ring,y)
	if not walk or not town.village:
		return
	var v: RefCounted = town.village
	var poly := PackedVector2Array(ring)
	var box := Rect2(ring[0],Vector2.ZERO)
	for q: Vector2 in ring: box = box.expand(q)
	for j in range(roundi((box.position.y-v.corner.y)*8.),roundi((box.end.y-v.corner.y)*8.)+1):
		for i in range(roundi((box.position.x-v.corner.x)*8.),roundi((box.end.x-v.corner.x)*8.)+1):
			if Geometry2D.is_point_in_polygon(Vector2(i,j)*.125+v.corner,poly):
				v.land.encode_s16((j*v.wide+i)*2,roundi(y*100.))

# ---- 바닥
func ground() -> void:
	# 쉼터의 잔돌 판. 큰길보다 한 뼘 못 되게 높다
	pave("pz_slab",[Vector2(-38.3,-1.55),Vector2(-29.4,-1.55),Vector2(-29.4,5.4),Vector2(-38.3,5.4)],.012)
	pave("pz_slab",[Vector2(-52.,1.9),Vector2(-38.3,1.9),Vector2(-38.3,5.4),Vector2(-52.,5.4)],.012)
	pave("pz_fan",[Vector2(-52.,-.62),Vector2(-38.3,-3.55),Vector2(-38.3,1.9),Vector2(-52.,1.9)],.012)
	pave("pz_slab",[Vector2(-35.3,-1.75),Vector2(-29.4,-3.3),Vector2(-29.4,-1.55),Vector2(-35.3,-1.55)],.012)
	wall("pz_curb",Vector3(-52.,-.24,-.7),Vector3(-52.,-.24,5.4),.25)
	# 어귀 앞을 지나 큰길로 나가는 아스팔트와 그 경계의 쇠살 도랑
	pave("pz_tar",[Vector2(-36.,-10.1),Vector2(-28.7,-10.1),Vector2(-28.7,-3.4),Vector2(-35.1,-1.8)],.006)
	var a := Vector3(-35.2,.018,-2.02)
	var b := Vector3(-29.1,.018,-3.62)
	var r := (b-a).normalized()
	town.face("pz_grate",a,r,r.cross(Vector3.DOWN).normalized()*-1.,Vector2(a.distance_to(b),.5))
	# 닳은 흰 글자. 어귀에서 큰길로 나가는 차가 읽는다
	var up := Vector3(-.50,0,-.866)
	var side := Vector3(.866,0,-.50)
	var c := Vector3(-32.0,.022,-5.5)
	town.face("pz_tomare",c-side*1.03+up*1.84,side,-up,town.extent("pz_tomare"))
	town.face("pz_band",c-side*1.84+up*2.85,side,-up,town.extent("pz_band"))
	# 큰길 가장자리의 흰 줄
	var d := Vector3(TO.x-FROM.x,0,TO.y-FROM.y).normalized()
	for i in 3: town.face("pz_strip",Vector3(-37.2,.03-.02*i,-5.9)+d*5.*i,d,Vector3(-d.z,0,d.x),town.extent("pz_strip"))
	# 노란 점자 띠
	for k: Array in [[Vector3(-52.,.02,2.9),Vector3(1,0,0),17.],[Vector3(-35.,.02,2.9),Vector3(1,0,-.10).normalized(),5.7]]:
		town.face("pz_tact",k[0],k[1],(k[1] as Vector3).cross(Vector3.UP)*-1.,Vector2(k[2],.3))

# ---- 대좌와 낮은 담
func plinth() -> void:
	block("pz_tile","pz_tilew",PLINTH,0.,TALL-.108)
	block("pz_tilew","pz_tilew",PLINTH,TALL-.108,TALL)
	var mid := Vector2(-36.8,-2.93)
	var foot := PLINTH.map(func(q: Vector2) -> Vector2: return mid+(q-mid)*1.065)
	block("pz_curb","pz_curb",foot,-.12,.07)
	for i in 4: shut_line(PLINTH[i],PLINTH[(i+1)%4],.12)
	town.solid.append(Rect2(-38.4,-3.9,3.2,2.2))

func low_wall() -> void:
	var u := (TO-FROM).normalized()
	var v := Vector2(-u.y,u.x)
	if v.y<0.: v = -v
	for k: Array in [[0.,.30,.50],[.46,.82,.27]]:
		var ring := [FROM+v*k[0],FROM+v*k[1],TO+v*k[1],TO+v*k[0]]
		ring.reverse()
		block("pz_tile","pz_tilew",ring,0.,k[2]-.108)
		block("pz_tilew","pz_tilew",ring,k[2]-.108,k[2])
	shut_line(FROM+v*.15,TO+v*.15,.2)
	shut_line(FROM+v*.6,TO+v*.6,.2)

func pots() -> void:
	var u := (TO-FROM).normalized()
	var v := Vector2(-u.y,u.x)*signf(-u.x)*-1.
	if v.y<0.: v = -v
	var n := 0
	for k: Array in [[.9,2.9,0],[2.6,2.75,3],[4.0,2.6,1],[5.4,2.4,3],[7.3,2.4,2],[8.9,2.3,3],[10.7,2.2,0]]:
		var p: Vector2 = FROM+u*k[0]+v*k[1]
		var at := Vector3(p.x,.012,p.y)
		drum("pz_pot",at,.27,.36,.50,"pz_soil")
		for i in 3:      # 세 장을 엇갈려 꽂아 어느 쪽에서 봐도 우거져 보인다
			var node: MeshInstance3D = town.loose("pz_plant%d"%k[2],at+Vector3(0,.44,0),false)
			node.rotation.y = i*PI/3.+n*.7
		shut(p,.36)
		n += 1
	for k: Vector2 in [Vector2(1.3,1.65),Vector2(3.4,1.5),Vector2(6.1,1.45)]:      # 돌 의자
		var p := FROM+u*k.x+v*k.y
		drum("pz_pot",Vector3(p.x,.012,p.y),.20,.21,.40,"pz_pot")
		shut(p,.22)

func bollards() -> void:
	var u := (TO-FROM).normalized()
	for i in 6:
		var p := Vector2(-36.2,-5.35)+u*2.35*i
		drum("pz_bollard",Vector3(p.x,-.04,p.y),.062,.062,.82,"pz_steel",10)
		shut(p,.12)

# ---- 큰길 난간과 표지
func rail() -> void:
	var line := [Vector2(-29.9,-7.0),Vector2(-30.7,-8.1),Vector2(-30.9,-9.4),Vector2(-30.2,-10.7),Vector2(-28.6,-11.5),Vector2(-26.2,-11.9),Vector2(-23.2,-12.1),Vector2(-20.2,-12.2)]
	var curve := Curve2D.new()
	for i in line.size():
		var t: Vector2 = (line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)])/6.
		curve.add_point(line[i],-t,t)
	var pts := curve.tessellate_even_length(5,.4)
	var long := 0.
	for i in pts.size()-1:
		var a := Vector3(pts[i].x,.0,pts[i].y)
		var b := Vector3(pts[i+1].x,.0,pts[i+1].y)
		var o := (b-a).cross(Vector3.UP).normalized()
		var w := a.distance_to(b)
		for s: float in [-1.,1.]:
			var p := [a+o*s*.03,b+o*s*.03]
			if s<0.: p.reverse()
			wall("pz_guard",p[1]+Vector3.UP*.50,p[0]+Vector3.UP*.50,.33,long)
			p = [a+o*s*.17,b+o*s*.17]
			if s<0.: p.reverse()
			wall("pz_curb",p[1]-Vector3.UP*.05,p[0]-Vector3.UP*.05,.22,long)
		quad("pz_curb",[a+o*.17+Vector3.UP*.17,b+o*.17+Vector3.UP*.17,b-o*.17+Vector3.UP*.17,a-o*.17+Vector3.UP*.17],[Vector2(long,0),Vector2(long+w,0),Vector2(long+w,.10),Vector2(long,.10)])
		if i%5==0: pole("pz_ivory",a+Vector3.UP*.1,a+Vector3.UP*.80,.045)
		long += w
		shut(pts[i],.2)

# 테두리를 따라 오린 표지판. 앞은 그림, 뒤와 옆은 맨 쇠
func disc(title: String,at: Vector3,turn_in: float,corners := 24) -> void:
	var s: Vector2 = town.extent(title)
	var b := Basis(Vector3.UP,turn_in)
	var mid := at+Vector3.UP*s.y*.5
	town.face(title,at-b.x*s.x*.5+Vector3.UP*s.y+b.z*.012,b.x,Vector3.DOWN,s)
	var ring := []
	for i in corners:
		var a := TAU*i/corners
		ring.append(Vector2(sin(a),cos(a))*(s.x*.485))
	if corners==3: ring = [Vector2(-s.x*.47,s.y*.48),Vector2(s.x*.47,s.y*.48),Vector2(0,-s.y*.42)]
	for i in corners:
		var p: Vector2 = ring[i]
		var q: Vector2 = ring[(i+1)%corners]
		var u := mid+b.x*p.x+Vector3.UP*p.y
		var v := mid+b.x*q.x+Vector3.UP*q.y
		var o := b.z*.011
		for k: Array in [[mid,v,u],[mid+o,u+o,v+o]]:
			fan("pz_steel",k,b.z*(-1. if k[0]==mid else 1.),b.x,mid)
		quad("pz_steel",[u,v,v+o,u+o],[Vector2(0,0),Vector2(.05,0),Vector2(.05,.011),Vector2(0,.011)])

func fan(title: String,p: Array,n: Vector3,r: Vector3,mid: Vector3) -> void:
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	for v: Vector3 in p:
		tool.set_normal(n)
		tool.set_tangent(Plane(r,1.))
		tool.set_uv(Vector2(.09+(v-mid).dot(r)*.2,.4-(v-mid).y)/(town.extent(title) as Vector2))
		tool.add_vertex(v)

func signs() -> void:
	var west := -PI*.5
	# 붉은 소화전 기둥
	pole("pz_red",Vector3(-29.75,0,-6.6),Vector3(-29.75,3.75,-6.6),.038)
	disc("pz_hyd",Vector3(-29.79,3.1,-6.6),west)
	# 보행자 전용, 시간, 멈춤
	var p := Vector3(-30.05,0,-6.15)
	pole("pz_steel",p,p+Vector3.UP*3.35,.032)
	disc("pz_ped",p+Vector3(-.05,2.72,0),west)
	town.crate("pz_sub","pz_steel",p+Vector3(-.05,2.44,0),.02,west)
	disc("pz_stop",p+Vector3(-.05,1.70,0),west,3)
	for q: Vector3 in [Vector3(-29.75,0,-6.6),p]: shut(Vector2(q.x,q.z),.12)
	# 어귀 문기둥 곁의 풀색 쌍기둥과 붉은 소화 배관. 밑은 은빛 덮개를 씌웠다
	for z: float in [-3.92,-3.66]:
		pole("pz_green",Vector3(-30.95,0,z),Vector3(-30.95,5.3,z),.072,12)
	for y: float in [.35,1.9,3.5,5.2]: pole("pz_green",Vector3(-30.95,y,-3.92),Vector3(-30.95,y,-3.66),.04)
	var red := Vector3(-31.13,0,-3.70)
	pole("pz_red",red,red+Vector3.UP*4.2,.034,10)
	pole("pz_steel",red,red+Vector3.UP*.62,.066,12)
	for k: Array in [[.62,.09,.052],[1.02,.10,.056],[1.30,.34,.050],[1.62,.07,.062],[2.35,.10,.054]]: pole("pz_red",red+Vector3.UP*k[0],red+Vector3.UP*(k[0]+k[1]),k[2],10)
	pole("pz_red",red+Vector3.UP*1.12,red+Vector3(-.16,1.12,0),.045,10)      # 호스를 잇는 주둥이
	pole("pz_steel",red+Vector3(-.16,1.12,0),red+Vector3(-.19,1.12,0),.05,10)
	for y: float in [.9,2.2,3.8]: pole("pz_steel",red+Vector3.UP*y,Vector3(-30.95,y,-3.67),.014,6)
	pole("pz_red",red+Vector3.UP*4.2,Vector3(-30.95,4.3,-3.67),.034,10)
	shut(Vector2(-31.0,-3.79),.24)
	# 어귀 앞의 파란 안내판
	town.crate("pz_stand","pz_steel",Vector3(-30.1,.012,-1.0),.05,west+.3,true)
	shut(Vector2(-30.1,-1.0),.3)

# 북쪽 모퉁이 벽의 할인 표 가게 간판
func tickets() -> void:
	var s: Vector2 = town.extent("pz_ticket")
	town.crate("pz_ticket","pz_steel",Vector3(-28.80,1.02,-6.75),.10,-PI*.5)
	town.lamp(Vector3(-29.6,3.5,-6.7),"ffd9a0",.9,3.4)

# ---- 남쪽 모퉁이의 세모 창 카페
func cafe() -> void:
	var s: Vector2 = town.extent("pz_cafe")
	var x := -29.4-s.x
	town.front("pz_cafe",x,s.y,CAFE,1.)
	for q: float in [x,x+s.x]:
		var a := Vector3(q,0,CAFE)
		var b := Vector3(q,0,CAFE+8.)
		if q==x: wall("pz_plaster",b,a,s.y)
		else: wall("pz_plaster",a,b,s.y)
	quad("rooftile",[Vector3(x-.2,s.y+1.5,CAFE+4.),Vector3(x+s.x+.2,s.y+1.5,CAFE+4.),Vector3(x+s.x+.2,s.y-.06,CAFE-.55),Vector3(x-.2,s.y-.06,CAFE-.55)],[Vector2(0,0),Vector2(s.x+.4,0),Vector2(s.x+.4,4.8),Vector2(0,4.8)])
	quad("rooftile",[Vector3(x+s.x+.2,s.y+1.5,CAFE+4.),Vector3(x-.2,s.y+1.5,CAFE+4.),Vector3(x-.2,s.y-.06,CAFE+8.5),Vector3(x+s.x+.2,s.y-.06,CAFE+8.5)],[Vector2(0,0),Vector2(s.x+.4,0),Vector2(s.x+.4,4.8),Vector2(0,4.8)])
	for q: float in [x,x+s.x]: quad("pz_plaster",[Vector3(q,s.y+1.45,CAFE+4.),Vector3(q,s.y+1.45,CAFE+4.),Vector3(q,s.y,CAFE+8.),Vector3(q,s.y,CAFE)],[Vector2(1,0),Vector2(1,0),Vector2(3,1.4),Vector2(0,1.4)])
	town.lamp(Vector3(-32.6,2.0,CAFE-.7),"ffb866",1.1,4.2)
	# 전봇대(Street.gd)에 단 병원 안내
	for side: Array in [[-PI*.5,Vector3(-.2,0,0)],[PI,Vector3(0,0,-.2)]]: town.crate("pz_clinic","pz_steel",Vector3(-35.3,2.6,3.6)+(side[1] as Vector3),.05,side[0])

# ---- 흰 은행: 키 큰 유리벽 위로 흰 위층이 비스듬히 내밀었다
func bank() -> void:
	const L := -51.6
	const R := -35.9
	const G := BANK+.95      # 유리벽
	const O := BANK-1.15      # 내민 위층의 앞선
	const LOW := .46
	const EAVE := 5.58
	const LIP := 6.55
	const HIGH := 10.9
	var g: Vector2 = town.extent("pz_glass")
	var e := func(x0: float,x1: float,y0: float,y1: float,z: float,title: String,at := Vector2.ZERO) -> void:
		quad(title,[Vector3(x1,y1,z),Vector3(x0,y1,z),Vector3(x0,y0,z),Vector3(x1,y0,z)],[at,at+Vector2(x1-x0,0),at+Vector2(x1-x0,y1-y0),at+Vector2(0,y1-y0)])
	e.call(L+1.1,R-1.5,LOW,EAVE,G,"pz_glass")
	for k: Array in [[R-1.5,R],[L,L+1.1]]:      # 양 끝의 굵은 흰 벽
		e.call(k[0],k[1],0.,EAVE,BANK,"pz_white")
		for x: float in k:
			var out: bool = x==k[1]
			var p := [Vector3(x,0,BANK),Vector3(x,0,G+.1)]
			if not out: p.reverse()
			wall("pz_white",p[0],p[1],EAVE)
	quad("pz_soffit",[Vector3(R,EAVE,G),Vector3(L,EAVE,G),Vector3(L,LIP,O),Vector3(R,LIP,O)],[Vector2.ZERO,Vector2(R-L,0),Vector2(R-L,2.3),Vector2(0,2.3)])
	e.call(L,R,LIP,7.75,O,"pz_white")
	e.call(L,R,7.75,9.19,O+.16,"pz_ribbon")
	quad("pz_white",[Vector3(R,7.75,O+.16),Vector3(L,7.75,O+.16),Vector3(L,7.75,O),Vector3(R,7.75,O)],[Vector2.ZERO,Vector2(R-L,0),Vector2(R-L,.16),Vector2(0,.16)])
	quad("pz_soffit",[Vector3(R,9.19,O),Vector3(L,9.19,O),Vector3(L,9.19,O+.16),Vector3(R,9.19,O+.16)],[Vector2.ZERO,Vector2(R-L,0),Vector2(R-L,.16),Vector2(0,.16)])
	e.call(L,R,9.19,HIGH,O,"pz_white",Vector2(0,1.2))
	for x: float in [L,R]:      # 옆모습
		var out: bool = x==R
		var p := [Vector3(x,EAVE,G),Vector3(x,EAVE,27.3)]
		if not out: p.reverse()
		wall("pz_white",p[0],p[1],HIGH-EAVE)
		p = [Vector3(x,0,G),Vector3(x,0,27.3)]
		if not out: p.reverse()
		wall("pz_white",p[0],p[1],EAVE)
		var side := [Vector3(x,HIGH,O),Vector3(x,HIGH,G),Vector3(x,EAVE,G),Vector3(x,LIP,O)]
		var uv := [Vector2(0,0),Vector2(2.1,0),Vector2(2.1,HIGH-EAVE),Vector2(0,HIGH-LIP)]
		quad("pz_white",side,uv)
	quad("pz_white",[Vector3(L,HIGH-.25,27.3),Vector3(R,HIGH-.25,27.3),Vector3(R,HIGH-.25,O+.2),Vector3(L,HIGH-.25,O+.2)],[Vector2.ZERO,Vector2(16,0),Vector2(16,24),Vector2(0,24)])
	block("pz_white","pz_white",[Vector2(L+.6,G+1.),Vector2(L+5.,G+1.),Vector2(L+5.,G+6.),Vector2(L+.6,G+6.)],HIGH-.3,HIGH+2.1)      # 옥상 탑
	# 바닥 턱과 디딤단, 현관
	block("pz_step","pz_step",[Vector2(L+1.1,G-.3),Vector2(R-1.5,G-.3),Vector2(R-1.5,G+.05),Vector2(L+1.1,G+.05)],0.,LOW)
	for i in 3: block("pz_step","pz_step",[Vector2(-42.6-i*.05,BANK-.55+i*.32),Vector2(-37.6+i*.05,BANK-.55+i*.32),Vector2(-37.6+i*.05,G+.02),Vector2(-42.6-i*.05,G+.02)],0.,.15*(i+1))
	town.crate("pz_bank_door","pz_steel",Vector3(-40.1,LOW,G-.07),.1,PI)
	town.crate("pz_bank_eave","pz_black",Vector3(-40.1,3.10,BANK+.25),1.3,PI)
	town.crate("pz_bank_sign","pz_green",Vector3(L-.02,3.0,BANK-.55),.22,PI*.5,true)
	for k: Array in [[-37.05,.012],[-36.45,.012]]: town.crate("pz_board","pz_steel",Vector3(k[0]+.25,.75,BANK-.04),.05,PI)
	block("pz_step","pz_step",[Vector2(-47.4,BANK-.30),Vector2(-45.4,BANK-.30),Vector2(-45.4,BANK+.1),Vector2(-47.4,BANK+.1)],.28,.42)      # 돌 걸상
	for x: float in [-47.1,-45.7]: town.crate("pz_step","pz_step",Vector3(x,0,BANK-.1),.3,PI,true,Vector2(.16,.28))
	town.lamp(Vector3(-40.1,2.8,BANK-.4),"ffe0b0",1.3,5.5)
	town.lamp(Vector3(-46.5,3.4,G-.9),"ffe6c4",.8,6.)
	town.solid.append(Rect2(L,BANK-.05,R-L,3.))
	town.solid.append(Rect2(-47.4,BANK-.4,2.,.6))

# ---- 동상
func on_plinth(s: float,t: float) -> Vector2: return (PLINTH[0] as Vector2).lerp(PLINTH[1],s).lerp((PLINTH[3] as Vector2).lerp(PLINTH[2],s),t)

func statue() -> void:
	var clay: GDScript = load("res://pixel/Clay.gd")
	clay.stand(town,"st_shore",Transform3D(Basis.IDENTITY,Vector3(-36.8,TALL-.01,-2.85)),["8d8b86","5c5b5a","252527", "88847a","5c5850","26241f"],{"wax":.10,"open_sky":2.4,"carve":2.4,"deep":1.,"grain":.55})
	var q := on_plinth(.70,.42)
	var fwd := Vector3(.12,0,1.).normalized()      # 물결 쪽(안쪽)을 본다
	var b := Basis(fwd,Vector3.UP,fwd.cross(Vector3.UP))
	clay.stand(town,"st_traveler",Transform3D(b,Vector3(q.x,TALL+.385,q.y)),
		["7f978b","41574f","0c1312", "8a9d8f","50645a","121917", "687f75","32443e","0a100f", "77826f","414a3f","0f100d", "5f6c64","2f3a36","0a0c0b"],{"rusty":.50,"wax":.30,"carve":2.2,"deep":1.,"open_sky":3.5})
