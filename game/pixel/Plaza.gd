extends RefCounted
## 상점가 어귀의 바깥(원본 N293~N297). 잔돌 판을 깐 쉼터와 동상, 큰길의 난간과 표지, 상점가 안내판, 세모 창 카페, 흰 은행.
## 자리는 본편의 PlazaFront.gd 와 거리 사진에서 잰 것이다. 그림은 tools/pixel/own/plaza.py, 동상은 own/statue.py(모양)와 clay.gdshader(겉).
const PLINTH := [Vector2(-35.25,-1.73),Vector2(-35.13,-4.39),Vector2(-38.52,-3.66),Vector2(-38.32,-1.51)]      # 안쪽 앞, 큰길 앞, 큰길 뒤, 안쪽 뒤
const Floor := preload("res://pixel/Floor.gd")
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
	bollards()
	rail()
	signs()
	notice_board()
	cafe()
	bank()
	var outer: RefCounted = load("res://pixel/Outer.gd").new()
	outer.build(self)      # 가까이 보이는 화분, 전봇대, 벽에 붙은 살림
	town.pack()
	if town.village:
		for part in home.find_children("*","MeshInstance3D",true,false):
			part.material_override = town.village.airy(part.material_override)
	coffee.room()
	outer.money.room()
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
	var from := Vector2(-88.9,Floor.NORTH-48.) if title=="ar_open" else Vector2(-80.,-40.)      # 상점가 첫 줄눈(x -28.9)과 배수구 줄눈에 맞춘다
	quad(title,p,ring.map(func(q: Vector2) -> Vector2: return q-from))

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
	# 쉼터의 돌바닥. 큰길보다 한 뼘 못 되게 높다. 상점가 안쪽(Floor.gd)과 같은 돌이 줄눈까지 이어진다(2027-01-02 14:30 사용자)
	town.lanes.glossy("ar_open")
	town.skin("ar_open").set_shader_parameter("polish",load("res://pixel/RoofSato.gd").SHEEN)
	pave("ar_open",[Vector2(-38.3,-1.55),Vector2(-28.9,-1.55),Vector2(-28.9,5.4),Vector2(-38.3,5.4)],.012)
	pave("ar_open",[Vector2(-52.,1.9),Vector2(-38.3,1.9),Vector2(-38.3,5.4),Vector2(-52.,5.4)],.012)
	pave("pz_fan",[Vector2(-52.,-.62),Vector2(-38.3,-3.55),Vector2(-38.3,1.9),Vector2(-52.,1.9)],.012)
	pave("ar_open",[Vector2(-35.3,-1.75),Vector2(-28.9,-3.44),Vector2(-28.9,-1.55),Vector2(-35.3,-1.55)],.012)
	wall("pz_curb",Vector3(-52.,-.24,-.7),Vector3(-52.,-.24,5.4),.25)
	# 어귀 앞을 지나 큰길로 나가는 아스팔트와 그 경계의 쇠살 도랑
	pave("pz_tar",[Vector2(-36.,-10.1),Vector2(-28.7,-10.1),Vector2(-28.7,-3.4),Vector2(-35.1,-1.8)],.006)
	pave("pz_tar",[Vector2(-32.0,-11.0),Vector2(-28.7,-11.0),Vector2(-28.7,-10.1),Vector2(-32.0,-10.1)],.008)      # 난간을 따라 도는 모퉁이
	pave("pz_tar",[Vector2(-30.7,-12.4),Vector2(-28.7,-12.4),Vector2(-28.7,-11.0),Vector2(-32.0,-11.0)],.008)
	var a := Vector3(-35.2,.018,-2.30)
	var b := Vector3(-29.1,.018,-3.90)
	var r := (b-a).normalized()
	var down := r.cross(Vector3.DOWN).normalized()*-1.
	# 원본 N295·N297: 기둥 앞까지는 아연 쇠살, 기둥 옆은 푸른 무늬 쇠판, 가겟집 쪽은 좁은 홈
	town.face("pz_grate",a,r,down,Vector2(3.3,.5))
	town.face("pz_check",a+r*3.3-down*.05,r,down,Vector2(1.5,.62))
	town.face("pz_rail",a+r*4.8+down*.12,r,down,Vector2(a.distance_to(b)-4.8,.25))
	# 큰길로 나가는 차가 서는 닳은 흰 줄. 사용자가 준 사진에는 글자 없이 이 줄만 있다
	var cross := Vector3(.28,0,.96).normalized()
	town.face("pz_band",Vector3(-34.25,.022,-4.15)-cross*1.5,cross,Vector3(-cross.z,0,cross.x),town.extent("pz_band"))
	# 큰길 가장자리의 흰 줄
	var d := Vector3(TO.x-FROM.x,0,TO.y-FROM.y).normalized()
	for i in 3: town.face("pz_strip",Vector3(-37.2,.03-.02*i,-5.9)+d*5.*i,d,Vector3(-d.z,0,d.x),town.extent("pz_strip"))
	guide()
	# 가게 앞 배수구가 지붕 밖으로도 잠깐 이어진다
	town.face("fl_drain",Vector3(-36.2,.016,3.50),Vector3(1,0,-.05).normalized(),Vector3(.05,0,1).normalized(),Vector2(7.2,.09375))

# 노란 점자 블록(2027-01-02 사용자: "벽에 딱 붙는 느낌이 맞나 … 제대로 설계 후 깔자"). 까는 법과 기준은 Tactile.gd.
# 은행 앞 보도 → 어귀 기둥 안쪽에서 직각으로 꺾음 → 어귀를 가로지름 → 큰길 보도의 모퉁이 → 육교. 길의 차례는 원본 N295·N297 그대로다.
const TURN := Vector2(-30.4,2.48)      # 전봇대에서 60cm, 어귀 기둥에서 60cm
const WALK := [Vector2(-30.4,-4.05),Vector2(-30.4,-11.4)]      # 도랑 건너 보도의 첫머리, 모퉁이
const EDGE_X := -20.05                 # 이 동쪽은 육교 밑 보도(QuietUnder.gd)가 잇는다
func guide() -> void:
	var way: RefCounted = load("res://pixel/Tactile.gd").new(quad,func(x: float,z: float) -> float:
		if town.quiet and z<-3.5: return load("res://pixel/QuietUnder.gd").lie_w(town.village,x,z)
		var y: float = town.village.height(Vector3(x,1.6,z)) if town.village else .012
		return maxf(y,.012) if is_finite(y) and y<.5 else .012)
	way.stop(Vector2(-51.4,TURN.y),Vector2.RIGHT,2,4)      # 보도가 끝나는 턱에서 30cm 앞
	way.route([Vector2(-51.4,TURN.y),TURN])
	way.stop(TURN,Vector2.RIGHT)
	way.line(TURN+Vector2(0,-.3),Vector2(TURN.x,-3.02))
	way.stop(WALK[0],Vector2.UP,2,4)                       # 보도에서 차가 드나드는 어귀로 나서는 자리
	way.route(WALK)
	way.stop(WALK[1],Vector2.UP)
	way.line(WALK[1]+Vector2(.3,0),Vector2(EDGE_X,WALK[1].y))
	square("fl_pit",TURN+Vector2(-.75,-.95),.5,.016)

func square(title: String,mid: Vector2,wide: float,y := .023) -> void:
	town.face(title,Vector3(mid.x-wide*.5,y,mid.y-wide*.5),Vector3.RIGHT,Vector3.BACK,Vector2(wide,wide))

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

func bollards() -> void:
	var u := (TO-FROM).normalized()
	for i in 6:
		var p := Vector2(-36.2,-5.35)+u*2.35*i
		drum("pz_bollard",Vector3(p.x,-.04,p.y),.062,.062,.82,"pz_steel",10)
		shut(p,.12)

# ---- 큰길 난간과 표지
func rail() -> void:
	# 사용자가 그어 준 선(2027-01-02): 안내판 벽과 나란히 곧게, 모퉁이만 한 번 둥글게, 다시 큰길을 따라 곧게
	const SIDE := -32.02
	const FRONT := -12.42
	const BEND := 1.5
	var pts := PackedVector2Array()
	var add := func(p: Vector2,q: Vector2) -> void:
		var n := roundi(p.distance_to(q)/.4)
		for i in n: pts.append(p.lerp(q,float(i)/n))
	add.call(Vector2(SIDE,-4.25),Vector2(SIDE,FRONT+BEND))
	for i in 10: pts.append(Vector2(SIDE+BEND,FRONT+BEND)+Vector2(-BEND,0.).rotated(PI*.5*i/10.))
	add.call(Vector2(SIDE+BEND,FRONT),Vector2(-20.2,FRONT))
	pts.append(Vector2(-20.2,FRONT))
	var long := 0.
	for i in pts.size()-1:
		var a := Vector3(pts[i].x,.0,pts[i].y)
		var b := Vector3(pts[i+1].x,.0,pts[i+1].y)
		var o := (b-a).cross(Vector3.UP).normalized()
		var w := a.distance_to(b)
		for s: float in [-1.,1.]:
			var p := [a+o*s*.03,b+o*s*.03]
			if s<0.: p.reverse()
			wall("pz_guard",p[1]+Vector3.UP*.76,p[0]+Vector3.UP*.76,.36,long)
			p = [a+o*s*.17,b+o*s*.17]
			if s<0.: p.reverse()
			wall("pz_curb",p[1]-Vector3.UP*.05,p[0]-Vector3.UP*.05,.22,long)
		quad("pz_curb",[a+o*.17+Vector3.UP*.17,b+o*.17+Vector3.UP*.17,b-o*.17+Vector3.UP*.17,a-o*.17+Vector3.UP*.17],[Vector2(long,0),Vector2(long+w,0),Vector2(long+w,.10),Vector2(long,.10)])
		if i%5==0: pole("pz_ivory",a+Vector3.UP*.1,a+Vector3.UP*1.06,.05)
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
	# 난간 턱 위에 선 붉은 소화전 기둥과 보행자·멈춤 표지. 자리와 높이는 사용자가 준 사진에서 쟀다
	var red_post := Vector3(-31.95,0,-5.16)
	pole("pz_red",red_post,red_post+Vector3(.02,3.95,.10),.036)
	disc("pz_hyd",red_post+Vector3(-.03,3.62,.10),west)
	var p := Vector3(-31.80,0,-4.52)
	pole("pz_steel",p,p+Vector3.UP*3.52,.032)
	disc("pz_ped",p+Vector3(-.05,2.90,0),west)
	town.crate("pz_sub","pz_steel",p+Vector3(-.05,2.66,0),.02,west)
	disc("pz_stop",p+Vector3(-.05,2.27,0),west,3)
	for q: Vector3 in [red_post,p]: shut(Vector2(q.x,q.z),.12)
	# 어귀 북쪽 풀색 기둥(Gate.gd)에 붙은 붉은 소화 배관
	var red := Vector3(-31.40,0,-3.12)
	pole("pz_red",red+Vector3.UP*.5,red+Vector3.UP*3.4,.030,10)
	for k: Array in [[1.02,.10,.056],[1.12,.52,.050],[1.64,.07,.066],[1.71,.16,.046],[2.35,.10,.050]]: pole("pz_red",red+Vector3.UP*k[0],red+Vector3.UP*(k[0]+k[1]),k[2],10)
	pole("pz_steel",red+Vector3.UP*1.88,red+Vector3.UP*1.98,.044,10)
	for y: float in [1.10,1.27]:      # 호스를 잇는 주둥이 둘
		pole("pz_red",red+Vector3.UP*y,red+Vector3(-.10,y,-.10),.042,10)
		pole("pz_steel",red+Vector3(-.10,y,-.10),red+Vector3(-.125,y,-.125),.048,10)
	for y: float in [.7,2.2,3.3]: pole("pz_steel",red+Vector3.UP*y,red+Vector3(.12,y,-.0),.014,6)
	pole("pz_red",red+Vector3.UP*3.4,red+Vector3(.12,3.5,0),.030,10)
	shut(Vector2(red.x,red.z),.1)
	# 어귀 앞의 파란 안내판
	town.crate("pz_stand","pz_steel",Vector3(-29.3,.012,-2.35),.05,west+.15,true)
	shut(Vector2(-29.3,-2.35),.3)

# 북쪽 모퉁이 벽의 상점가 안내판. 사진에는 노란 할인 표 간판이 늘어섰지만 글씨가 너무 세어 걷어 냈고,
# 한 가게의 물건보다 시장 전체의 것이 맞다고 하셔서(2027-01-02 사용자) 알림, 지도, 행사 세 칸으로 지었다. 그림은 own/sidewin.py
func notice_board() -> void:
	block_wall()
	var kit: RefCounted = load("res://pixel/Kit.gd").new()
	kit.town = town
	kit.stand(Vector3(-28.98,0.,0.),-PI*.5)      # u 는 z 그대로, 길은 d 가 음수인 쪽
	const LOW := .86
	const TOP := 2.20
	const BAYS := [[-8.90,-7.66,"yq_news"],[-7.56,-5.60,"yq_map"],[-5.50,-4.26,"yq_fest"]]
	for i in 3:
		var l: float = BAYS[i][0]
		var r: float = BAYS[i][1]
		town.face(BAYS[i][2],kit.p(l,TOP,-.045),kit.right,Vector3.DOWN,Vector2(r-l,TOP-LOW))
		kit.box("yq_wood",l-.01,r+.01,LOW-.01,TOP+.01,-.04,.0)
		for k: Array in [[LOW-.07,LOW],[TOP,TOP+.07]]: kit.box("yq_wood",l-.05,r+.05,k[0],k[1],-.10,.0)
	# 기둥 넷은 땅에 박혀 판을 받치고, 밑은 물이 튀지 않게 돌을 댔다
	for u: float in [-8.95,-7.61,-5.55,-4.21]:
		kit.box("yq_wood",u-.05,u+.05,.05,TOP+.16,-.12,.0)
		kit.box("mw_cope",u-.09,u+.09,.0,.10,-.16,.0)
	# 알림 칸만 미닫이 유리: 가운데에서 겹치는 두 짝과 자물쇠
	kit.box("pz_steel",-8.30,-8.26,LOW,TOP,-.085,-.055)
	for y: float in [LOW+.012,TOP-.012]: kit.box("pz_steel",-8.90,-7.66,y-.012,y+.012,-.085,-.05)
	kit.box("pz_steel",-8.305,-8.255,1.46,1.52,-.10,-.08)
	kit.glass([Vector2(-8.90,TOP),Vector2(-7.66,TOP),Vector2(-7.66,LOW),Vector2(-8.90,LOW)],-.075,town.stage,.4)
	# 얕은 지붕: 서까래 일곱, 널, 동판
	for i in 7:
		var u := lerpf(-8.95,-4.21,i/6.)
		kit.beam("yq_wood",kit.p(u,TOP+.20,.0),kit.p(u,TOP+.10,-.34),.045,.05)
	var a := [kit.p(-9.08,TOP+.25,.0),kit.p(-4.08,TOP+.25,.0),kit.p(-4.08,TOP+.13,-.40),kit.p(-9.08,TOP+.13,-.40)]
	kit.quad("ot_bronze",a,[Vector2(0,0),Vector2(5.,0),Vector2(5.,.42),Vector2(0,.42)])
	var under := a.map(func(v: Vector3) -> Vector3: return v-Vector3.UP*.025)
	kit.quad("yq_wood",[under[1],under[0],under[3],under[2]],[Vector2(5.,0),Vector2(0,0),Vector2(0,.42),Vector2(5.,.42)])
	kit.quad("ot_bronze",[a[3],a[2],under[2],under[3]],[Vector2(0,0),Vector2(5.,0),Vector2(5.,.025),Vector2(0,.025)])

# 간판이 걸린 흰 블록 담. 우산 가게의 서쪽을 2층 마루 난간까지 가린다
func block_wall() -> void:
	const X := -28.98
	const HIGH := 4.12
	const N := -10.35
	const S := -3.43
	wall("pz_block",Vector3(X,0,N),Vector3(X,0,S),HIGH)
	wall("pz_block",Vector3(X,0,S),Vector3(X+.24,0,S),HIGH,1.)
	wall("pz_block",Vector3(X+.24,0,N),Vector3(X,0,N),HIGH,2.)
	wall("pz_block",Vector3(X+.24,2.9,S),Vector3(X+.24,2.9,N),HIGH-2.9)
	quad("pz_curb",[Vector3(X-.04,HIGH,S+.03),Vector3(X-.04,HIGH,N-.03),Vector3(X+.28,HIGH,N-.03),Vector3(X+.28,HIGH,S+.03)],[Vector2(0,0),Vector2(S-N,0),Vector2(S-N,.3),Vector2(0,.3)])
	town.solid.append(Rect2(X-.05,N,.3,S-N))
	town.solid.append(Rect2(-29.65,-9.6,.7,5.5))

# ---- 남쪽 모퉁이의 세모 창 카페
var coffee: RefCounted      # Cafe.gd
func cafe() -> void:
	coffee = load("res://pixel/Cafe.gd").new()
	coffee.build(self,Vector3(-30.13,0,CAFE))      # 라멘집이 옆 골목까지 넓어져 그만큼 비켜 앉았다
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
	var e := func(x0: float,x1: float,y0: float,y1: float,z: float,title: String,at := Vector2.ZERO) -> void:
		quad(title,[Vector3(x1,y1,z),Vector3(x0,y1,z),Vector3(x0,y0,z),Vector3(x1,y0,z)],[at,at+Vector2(x1-x0,0),at+Vector2(x1-x0,y1-y0),at+Vector2(0,y1-y0)])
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
	town.crate("pz_bank_eave","pz_black",Vector3(-40.1,3.10,BANK+.25),1.3,PI)
	town.crate("pz_bank_sign","pz_green",Vector3(L-.02,3.0,BANK-.55),.22,PI*.5,true)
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
	clay.stand(town,"st_shore",Transform3D(Basis.from_scale(Vector3(1.,1.146,1.)),Vector3(-36.8,TALL-.01,-2.85)),["8d8b86","5c5b5a","252527", "a39c8c","776f60","2c2820"],{"wax":.10,"open_sky":2.4,"carve":1.0,"deep":.8,"grain":.45})
	var q := on_plinth(.70,.42)
	var fwd := Vector3(-.279,0,.960).normalized()      # 물결 쪽(안쪽)을 보며 살짝 서쪽으로 튼다
	var b := Basis(fwd,Vector3.UP,fwd.cross(Vector3.UP))
	clay.stand(town,"st_traveler",Transform3D(b,Vector3(q.x+.08,TALL+.46,q.y-.05)),
		["7f9da3","666c74","3b383b", "8a908f","645e5c","332d2d", "7b9093","57595d","2b282d", "76817d","55595a","2d2c2e", "788c8a","575b5d","302e30"],{"ppm":150.,"skin":2.2,"rusty":.30,"rust":Color("8d6a62"),"wax":.20,"carve":.76,"deep":.40,"grain":.10,"open_sky":3.2})
