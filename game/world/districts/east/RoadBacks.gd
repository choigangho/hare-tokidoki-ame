extends "res://world/districts/east/RearWalls.gd"
## 큰길에서 보이는 상점가 북쪽 세 집의 뒷벽(N247 H090~H180). 크림색 두 층 집, 갈색 네 층 집, 베이지 찻집과 차고.
## 벽·창·셔터·홈통만 만든다. 실외기·계량기·배너·화분처럼 벽 앞에 놓이거나 달린 물건은 AvenueBacks.gd에 있다.
const CREAM_WALL := "c6c2b1"
const BROWN_WALL := "9a8c86"
const TEA_WALL := "ada396"
const LIME_WALL := "a5a8a4"
const STONE := "bdbcb6"
const SILVER := "92948f"
const BRONZE := "45413d"
# 큰길을 따라 벽 앞에 이어지는 점자 줄의 꺾이는 점
var guide: Array[Vector3] = []
const GRIME := Color("37382c")

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	marks = HareMarks.new(247)
	marks.name = "RoadMarks"
	add_child(marks)
	var homes := {}
	for house: Dictionary in world.houses:
		if house.id in ["B2493","B2495","B2497","B2499"]:
			homes[house.id] = house
	var span_of := {}
	for item: Array in [["B2495",3,3.70],["B2497",2,3.75],["B2499",2,3.93]]:
		var w := face(homes[item[0]],item[1],item[2])
		span_of[item[0]] = [wall*Vector3(0,0,1.32),wall*Vector3(w,0,1.32)]
		match item[0]:
			"B2495":
				cream(w)
				gutter_band(height)
			"B2497": brown(w)
			"B2499": tea(w)
	var q: Array = homes.B2497.poly
	var near := Vector2(q[2][0],q[2][1])
	var inner := near+near.direction_to(Vector2(q[1][0],q[1][1]))*6.4
	face({"poly":[[inner.x,inner.y],[near.x,near.y]]},0,3.4)
	begin(2498)
	ledge(-.1,6.5,12.2,2.6,.75)
	plaster("coat",[-.02,6.42,.0,12.2],.06,"989090",[])
	done("RoadGable_")
	for i in 8:
		mark("drip",.5+i*.78,11.0-.35*(i%3),.072,.95,2.2,.22)
	var a := Vector2(homes.B2499.poly[2][0],homes.B2499.poly[2][1])
	var c := Vector2(homes.B2497.poly[3][0],homes.B2497.poly[3][1])+Vector2(.02,.02)
	face({"poly":[[c.x,c.y],[a.x,a.y]]},0,3.88)
	garage(a.distance_to(c))
	var far_w := face(homes.B2493,4,3.95)
	white(far_w)
	var far_span := [wall*Vector3(0,0,1.62),wall*Vector3(far_w,0,1.42)]
	wall = Transform3D.IDENTITY
	guide = [far_span[0],far_span[1],span_of.B2499[0],span_of.B2499[1].lerp(span_of.B2497[0],.5),span_of.B2497[1].lerp(span_of.B2495[0],.5),span_of.B2495[1]]
	begin(230)
	tactile(height)
	done("RoadGuide_",60.)
	begin(54)
	track_wall()
	kerb_joints()
	done("RoadTrack_",120.)
	begin(88)
	for run: Array in preload("res://world/districts/east/AvenueBacks.gd").RAILS:
		fence_run(run[0],run[1],height)
	done("RoadRail_",90.)
	anchor_marks()
	marks.finish()

# 선로 쪽 콘크리트 받침 둘에 흘러내린 검은 때와 거친 면(N230 H315·H000). 자리는 AvenueBacks.gd의 anchors()와 같다.
func anchor_marks() -> void:
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	for item: Array in [[99.8,1.55,8.22],[90.3,1.85,8.40]]:
		var t: float = item[0]
		var k := floori(t)
		var out: Vector3 = avenue.sides[k]
		var along := out.cross(Vector3.UP).normalized()
		var at: Vector3 = avenue.line[k].lerp(avenue.line[k+1],t-k)+out*(item[2] as float)
		var half: float = float(item[1])*.5
		var front := at-out*.545
		for i in 5:
			marks.put("drip",front+along*lerpf(-half+.2,half-.2,i/4.)+Vector3.UP*.92,-out,Vector2(.55,.85+.25*absf(sin(i*2.7))),.8)
		for i in 3:
			marks.put("lichen",front+along*lerpf(-half+.3,half-.3,i/2.)+Vector3.UP*(.55+.3*absf(sin(i*1.9))),-out,Vector2(.6,.5),.6)
		for s: float in [-1.,1.]:
			marks.put("drip",at+along*s*(half+.02)+Vector3.UP*.95,along*s,Vector2(.8,.9),.75)

# 선로 쪽 보도 끝의 낮은 담(N254·N264 H315). 오래 젖어 검게 변한 모르타르에 덧바른 자리가 군데군데 떨어졌다.
func track_wall() -> void:
	const FROM := 54
	const TO := 74
	const ROWS := 7
	const HALF := .13
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	var road := get_parent().get_node("WestRoad")
	var rng := RandomNumberGenerator.new()
	rng.seed = 254
	var stops: Array[Array] = []
	var gone := 0.
	var prev := Vector3.ZERO
	for i in range(FROM,TO):
		for k in 6:
			if i==TO-1 and k>0:
				break
			var t := k/6.
			var q: Vector3 = (avenue.line[i]+avenue.sides[i]*(road.fence_at(i)-.24)).lerp(avenue.line[i+1]+avenue.sides[i+1]*(road.fence_at(i+1)-.24),t)
			q.y = lerpf(avenue.line[i].y,avenue.line[i+1].y,t)
			if not stops.is_empty():
				gone += prev.distance_to(q)
			var tall := lerpf(.42,1.05,smoothstep(FROM,FROM+4,i+t))+.012*sin(gone*2.3)+.008*sin(gone*7.1)
			stops.append([q,-(avenue.sides[i] as Vector3),tall,gone])
			prev = q
	# 배가 살짝 나오고 우툴두툴한 앞면
	var bump := func(u: float,v: float) -> float:
		return .010*sin(u*1.7+v*2.)+.006*sin(u*5.3-v*4.1)+.004*sin(u*13.7+v*9.)
	for i in stops.size()-1:
		var a: Array = stops[i]
		var c: Array = stops[i+1]
		for j in ROWS:
			var points := []
			var normals := []
			var uv := []
			for corner: Array in [[a,j],[c,j],[c,j+1],[a,j+1]]:
				var at: Array = corner[0]
				var v: float = (float(at[2])+.10)*float(corner[1])/ROWS-.10
				var u: float = at[3]
				var d: float = HALF+bump.call(u,v)
				points.append(at[0]+at[1]*d+Vector3.UP*v)
				var along: Vector3 = (at[1] as Vector3).cross(Vector3.UP)
				normals.append((at[1]-along*(bump.call(u+.03,v)-bump.call(u-.03,v))/.06-Vector3.UP*(bump.call(u,v+.03)-bump.call(u,v-.03))/.06).normalized())
				uv.append(Vector2(u,v))
			var paint := Color("54524a").darkened(.42*(1.-smoothstep(.0,.45,float(j)/ROWS)))
			quad("old",points,normals,uv,paint)
		# 이끼 낀 윗면과 선로 쪽 면
		var up := [Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP]
		var lift_a: Vector3 = a[0]+Vector3.UP*a[2]
		var lift_c: Vector3 = c[0]+Vector3.UP*c[2]
		var da: float = HALF+bump.call(a[3],a[2])
		var dc: float = HALF+bump.call(c[3],c[2])
		quad("old",[lift_a+a[1]*da,lift_c+c[1]*dc,lift_c-c[1]*HALF,lift_a-a[1]*HALF],up,
			[Vector2(a[3],0),Vector2(c[3],0),Vector2(c[3],.26),Vector2(a[3],.26)],Color("4f4e42"))
		var back := [-a[1],-c[1],-c[1],-a[1]]
		quad("old",[c[0]-c[1]*HALF-Vector3.UP*.1,a[0]-a[1]*HALF-Vector3.UP*.1,lift_a-a[1]*HALF,lift_c-c[1]*HALF],back,
			[Vector2(c[3],-.1),Vector2(a[3],-.1),Vector2(a[3],a[2]),Vector2(c[3],c[2])],Color("4a4840"))
	# 양 끝 마구리
	for at: Array in [stops[0],stops[-1]]:
		var across: Vector3 = (at[1] as Vector3)
		var mid: Vector3 = at[0]+Vector3.UP*(float(at[2])*.5-.05)
		solid("old",mid.x,mid.y,mid.z,.03,float(at[2])+.09,HALF*2.,"4f4d45",.006,Basis(Vector3.UP.cross(across),Vector3.UP,across))
	# 물때, 떨어진 덧칠, 이끼
	for i in range(2,stops.size()-2,2):
		var at: Array = stops[i]
		var face_at: Vector3 = at[0]+at[1]*(HALF+.018)
		var tall: float = at[2]
		marks.put("drip",face_at+Vector3.UP*tall*.70,at[1],Vector2(rng.randf_range(.5,.9),tall*.62),.55)
		if rng.randf()<.16:
			marks.put("peel",face_at+Vector3.UP*tall*rng.randf_range(.45,.70),at[1],Vector2(rng.randf_range(.35,.95),tall*rng.randf_range(.25,.48)),.5,0.,Color("77746a"))
		if rng.randf()<.45:
			marks.put("lichen",face_at+Vector3.UP*tall*rng.randf_range(.35,.85),at[1],Vector2(.45,.35),.6)
		if rng.randf()<.35:
			marks.put("crack",face_at+Vector3.UP*tall*.5,at[1],Vector2(.45,tall*.9),.6)

# 선로 쪽 연석은 60 cm 블록을 이어 놓은 것이다. 이음매만 어둡게 긋는다.
func kerb_joints() -> void:
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	for i in range(40,112):
		var a: Vector3 = avenue.lane(i,2)+avenue.sides[i]*.05
		var c: Vector3 = avenue.lane(i+1,2)+avenue.sides[i+1]*.05
		var way := a.direction_to(c)
		var axes := Basis(way,Vector3.UP,way.cross(Vector3.UP).normalized()).orthonormalized()
		var parts := maxi(1,roundi(a.distance_to(c)/.6))
		for k in parts:
			var m := a.lerp(c,float(k)/parts)+Vector3.UP*.052
			solid("plain",m.x,m.y,m.z,.009,.182,.246,"3b3a36",.001,axes)

# 닳은 노란 점자 블록 한 줄
func tactile(height: Callable) -> void:
	for k in guide.size()-1:
		var a := guide[k]
		var way := a.direction_to(guide[k+1])
		way.y = 0.
		way = way.normalized()
		var side := way.cross(Vector3.UP).normalized()
		var long := Vector2(a.x,a.z).distance_to(Vector2(guide[k+1].x,guide[k+1].z))
		for i in ceili(long/.302):
			var m := a+way*(.151+i*.302)
			var y0: float = height.call(Vector2(m.x,m.z)-Vector2(way.x,way.z)*.15)
			var y1: float = height.call(Vector2(m.x,m.z)+Vector2(way.x,way.z)*.15)
			if not is_finite(y0) or not is_finite(y1) or absf(y1-y0)>.08:
				continue
			m.y = (y0+y1)*.5
			var ahead := (way*.30+Vector3.UP*(y1-y0)).normalized()
			var lay := Basis(ahead,side.cross(ahead).normalized(),side)
			var paint: String = ["87794e","807249","8f8156","766a4a"][absi(hash(k*97+i))%4]
			solid("old",m.x,m.y+.004,m.z,.297,.020,.297,paint,.003,lay)
			for j in 4:
				var q := m+lay*Vector3(0,.0165,(j-1.5)*.070)
				solid("old",q.x,q.y,q.z,.262,.007,.024,Color(paint).lightened(.10).to_html(false),.003,lay)

# 크림색 집 문 앞에서 차도 쪽으로 보도를 가로지르는 콘크리트 띠와 쇠살 배수 뚜껑
func gutter_band(height: Callable) -> void:
	begin(2496)
	for i in 6:
		var z := 1.66+i*.36
		var at := wall*Vector3(4.62,0,z)
		var y: float = height.call(Vector2(at.x,at.z))
		if not is_finite(y):
			continue
		y -= wall.origin.y
		for x: float in [-.27,.27]:
			solid("old",4.62+x,y+.001,z,.25,.018,.355,"83837d",.002)
		solid("steel",4.62,y-.003,z,.285,.016,.36,"232423",.001)
		for j in 9:
			solid("steel",4.62,y+.006,z-.16+j*.040,.27,.010,.012,"50524f",.001)
	done("RoadDrain_",40.)

# 얇은 알루미늄 창. 주름진 회색 천이 유리 가득 드리운다. cover 는 천이 가린 만큼(0~1).
func sash(o: Array,z: float,splits: Array,cloth: String,metal := "9a9c97",cover := 1.,skin := "bare") -> void:
	var x0: float = o[0]
	var x1: float = o[1]
	var y0: float = o[2]
	var y1: float = o[3]
	var w := x1-x0
	var h := y1-y0
	patch("plain",Vector3(x0,y0,z-.12),Vector3(w,0,0),Vector3(0,h,0),Color("1d2122"),.6)
	reveal("old",o,z,z-.12,"7d7a6c")
	if cloth!="":
		var edges := [0.]
		edges.append_array(splits)
		edges.append(1.)
		for i in edges.size()-1:
			var a := x0+w*float(edges[i])+.03
			var c := x0+w*float(edges[i+1])-.03
			var wide := (c-a)*minf(1.,cover+.25*fposmod(sin(a*13.7+y0*5.)*917.,1.)*(0. if cover>=1. else 1.))
			var left := i%2==0
			curtain(a if left else c-wide,a+wide if left else c,y0+.02+.03*(i%2),y1-.03,z-.085,Color(cloth).darkened(.12*(i%2)).to_html(false),.095+.035*fposmod(sin(a*7.1+y1*3.)*517.,1.),.013,a*3.)
	frame((x0+x1)*.5,(y0+y1)*.5,z-.028,w-.07,h-.07,splits,metal,skin,.030,[],false)
	solid(skin,(x0+x1)*.5,y0-.012,z+.022,w+.05,.022,.075,metal,.004,Basis(Vector3.RIGHT,.12))

# 보도 가장자리의 검은 관 난간과 때 탄 콘크리트 턱
func fence_run(from: float,to: float,height: Callable) -> void:
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	var count := maxi(1,roundi((to-from)*.86/1.9))
	var prev := Vector3.ZERO
	for i in count+1:
		var t := lerpf(from,to,float(i)/count)
		var k := floori(t)
		var q := avenue.lane(k,-2).lerp(avenue.lane(k+1,-2),t-k)
		var y: float = height.call(Vector2(q.x,q.z))
		var p := Vector3(q.x,y if is_finite(y) else q.y,q.z)
		pipe([p+Vector3.UP*.12,p+Vector3.UP*.955],.036,"141516","steel",12)
		stud(p+Vector3.UP*.955,.034,Color("141516"),"steel")
		pipe([p+Vector3.UP*.135,p+Vector3.UP*.150],.060,"2c2d2f","steel",12)
		if i>0:
			var way := prev.direction_to(p)
			var axes := Basis(way,Vector3.UP,way.cross(Vector3.UP).normalized()).orthonormalized()
			var parts := maxi(1,roundi(prev.distance_to(p)/.95))
			for s in parts:
				var m := prev.lerp(p,(s+.5)/parts)
				solid("old",m.x,m.y+.045,m.z,prev.distance_to(p)/parts-.004,.20,.235,["5d5c57","62615b","575651"][(s+i)%3],.010,axes)
			for h: float in [.40,.64,.88]:
				pipe([prev+Vector3.UP*h,p+Vector3.UP*h],.024,"141516","steel",10)
		prev = p

# 창턱 두 끝에서 흘러내린 가는 물때
func weep(x0: float,x1: float,y: float,z: float,long: float,strength := .5) -> void:
	for x: float in [x0+.03,x1-.03]:
		mark("drip",x,y-long*.5,z,.16,long,strength)
	mark("drip",(x0+x1)*.5,y-long*.32,z,(x1-x0)*.9,long*.64,strength*.55)

# --- 크림색 두 층 집 -----------------------------------------------------

func cream(w: float) -> void:
	const Z := .15
	const HIGH := 5.62
	const BAND := 2.46
	begin(2495)
	var upper := [[.10,1.67,3.58,4.50],[1.84,3.57,3.58,4.50],[3.76,4.52,3.62,4.50]]
	var lower := [[.10,1.66,1.52,2.06],[2.52,3.26,1.30,2.08],[4.74,5.38,1.54,2.06]]
	var vent := [1.80,2.25,.32,.82]
	var door := [3.55,4.35,.10,2.04]
	ledge(-.1,w+.1,HIGH,.8,.30)
	ledge(-.1,w+.1,BAND,.45,.38)
	for item: Array in upper+lower:
		ledge(item[0]-.08,item[1]+.08,item[2]-.05,.55,.36)
	ledge(vent[0],vent[1],vent[2],.3,.5)
	shade(-.1,w+.1,HIGH,.22,.30)
	shade(-.1,w+.1,.35,.4,.25)
	plaster("spray",[-.05,w+.05,BAND,HIGH],Z,CREAM_WALL,upper)
	plaster("spray",[-.05,w+.05,-.40,BAND],Z+.012,CREAM_WALL,lower+[vent,door])
	# 양 옆 모서리
	patch("spray",Vector3(-.05,-.4,-.05),Vector3(0,0,Z+.05),Vector3(0,HIGH+.4,0),Color(CREAM_WALL))
	patch("spray",Vector3(w+.05,-.4,Z),Vector3(0,0,-Z-.05),Vector3(0,HIGH+.4,0),Color(CREAM_WALL))
	# 층 사이의 얇은 띠와 처마 물받이
	solid("old",w*.5,BAND+.015,Z+.022,w+.12,.045,.060,"8d876f",.006)
	solid("steel",w*.5,HIGH+.055,Z+.060,w+.26,.105,.250,"83877d",.012,Basis(Vector3.RIGHT,.06))
	solid("steel",w*.5,HIGH+.115,Z-.02,w+.22,.022,.42,"6f736b",.005)
	pipe([Vector3(w+.13,HIGH+.10,Z+.17),Vector3(-.13,HIGH+.06,Z+.17)],.030,"8d918a","steel",10)
	for i in upper.size():
		sash(upper[i],Z,[.48] if i<2 else [.5],["6d6c6a","74736f","6a6967"][i])
	sash(lower[0],Z+.012,[.5],"")
	sash(lower[1],Z+.012,[.5],"a3a9a6")
	sash(lower[2],Z+.012,[.5],"949c99")
	sash(vent,Z+.012,[.5],"","2e2e2b")
	# 벽 속으로 들어앉은 철문: 위는 유리, 아래는 우그러진 철판
	var m: float = (door[0]+door[1])*.5
	reveal("steel",door,Z+.012,Z-.075,"74756d")
	solid("steel",m,.62,Z-.050,.76,1.00,.030,"6b6a64",.006)
	solid("steel",m,1.145,Z-.040,.78,.055,.045,"85867e",.005)
	patch("plain",Vector3(door[0]+.05,1.16,Z-.070),Vector3(.70,0,0),Vector3(0,.83,0),Color("1f2324"),.5)
	pane(m,1.58,Z-.050,.70,.82)
	for x: float in [door[0]+.03,door[1]-.03]:
		solid("steel",x,1.07,Z-.030,.060,1.94,.060,"85867e",.005)
	solid("steel",m,2.015,Z-.030,.80,.050,.060,"85867e",.005)
	stud(Vector3(door[1]-.12,1.05,Z-.020),.030,Color("a7a79d"),"steel")
	solid("old",m,-.02,Z+.17,1.04,.22,.36,"7f7b6d",.02)
	# 환기 그릴 둘
	for x: float in [.42,2.66]:
		solid("steel",x,2.27,Z+.03,.25,.145,.05,"3a3834",.004)
		for i in 4:
			solid("steel",x,2.22+i*.033,Z+.06,.23,.008,.022,"56534c",.002,Basis(Vector3.RIGHT,.5))
	# 벽 밑으로 두꺼워진 덧바름
	solid("old",w*.5,-.06,Z+.012,w+.12,.34,.06,"6f6b5c",.02)
	# 집 사이의 홈통
	pipe([Vector3(-.06,HIGH-.02,Z+.17),Vector3(-.06,HIGH-.22,Z+.09),Vector3(-.06,.06,Z+.09)],.046,"5d5148","steel",12,.10)
	solid("steel",-.06,HIGH-.05,Z+.16,.17,.16,.15,"4f443c",.02)
	for y: float in [.7,2.0,3.3,4.6]:
		clip(-.06,y,Z+.09,.048,"4b4039")
	# 창 사이를 지나는 가는 전선
	pipe([Vector3(.2,2.53,Z+.05),Vector3(1.9,2.51,Z+.05),Vector3(w-.1,2.545,Z+.05)],.007,"8b8879","plain",6)
	done("RoadCream_")
	for item: Array in upper:
		weep(item[0],item[1],float(item[2])-.06,Z+.012,.50,.24)
	for item: Array in lower:
		weep(item[0],item[1],float(item[2])-.06,Z+.024,.45,.26)
	for item: Array in [[.9,5.35,1.3,.30,.18],[4.6,2.05,1.0,.6,.16]]:
		mark("drip",item[0],item[1],Z+.012,item[2],item[3],item[4])
	for i in 7:
		mark("stain",.4+i*w/7.,.10,Z+.045,1.1,.36,.42,0.,GRIME)
	mark("crack",2.2,3.1,Z+.012,.7,.9,.5)
	mark("crack",4.1,2.8,Z+.012,.5,.8,.4)
	mark("rust",.42,2.10,Z+.024,.22,.42,.4)
	mark("rust",2.66,2.10,Z+.024,.22,.42,.4)

# --- 갈색 네 층 집 -------------------------------------------------------

func brown(w: float) -> void:
	const Z := .13
	const FRONT := .20
	const HIGH := 12.0
	begin(2497)
	var glass := []
	for y: float in [4.05,7.05]:
		glass.append([.58,5.46,y,y+(2.15 if y<5. else 2.25)])
	for y: float in [3.22,6.62,9.72]:
		ledge(-.05,w+.05,y-.24,1.1,.80)
		ledge(-.05,w+.05,y+.42,.35,.75)
	for item: Array in glass:
		ledge(item[0],item[1],item[2]-.05,.7,.45)
	ledge(-.05,w+.05,HIGH,1.2,.6)
	plaster("coat",[-.02,w+.02,2.86,HIGH],Z,BROWN_WALL,glass)
	# 층마다 두른 둥근 띠
	for y: float in [3.22,6.62,9.72]:
		roll(.02,w-.30,y,Z,.27)
	# 두 층의 어두운 청동색 창
	for i in 2:
		var g: Array = glass[i]
		sash(g,Z,[.2,.4,.6,.8],"a7adab" if i==0 else "949b9c",BRONZE,.72,"steel")
		for k: float in [.4,.8]:
			solid("steel",lerpf(g[0],g[1],k),(float(g[2])+float(g[3]))*.5,Z-.015,.070,float(g[3])-float(g[2]),.075,"3b3734",.006)
	# 창 하나를 막은 판과 환풍기 구멍
	solid("plain",1.98,5.86,Z-.03,.90,.62,.03,"6d6558",.004)
	# 왼쪽 돌출 기둥과 오른쪽 홈통
	solid("mortar",.12,7.3,Z+.10,.30,9.2,.22,"8f8683",.012)
	pipe([Vector3(w-.05,11.9,Z+.12),Vector3(w-.05,.08,Z+.12)],.052,"8a7b74","plain",12)
	pipe([Vector3(w-.19,9.45,Z+.10),Vector3(w-.19,6.95,Z+.10)],.030,"8a766c","steel",10)
	for i in 9:
		clip(w-.05,.7+i*1.35,Z+.12,.054,"6d605a")
	solid("steel",w*.5,HIGH+.05,Z+.05,w+.10,.14,.26,"65544d",.01)
	# 흰 돌판을 붙인 아래층과 셔터 둘
	var left := [.74,3.14,.0,2.40]
	var right := [4.16,5.38,.0,2.40]
	facing(w,FRONT,[left,right])
	for item: Array in [left,right]:
		reveal("tile",item,FRONT,FRONT-.13,"8f8e88")
	roller(left[0],left[1]-left[0],0.,2.40,FRONT-.10,"a5a49c","77756b",.010)
	roller(right[0],right[1]-right[0],0.,2.40,FRONT-.10,"a09e94","77756b",.008)
	done("RoadBrown_")
	for y: float in [3.22,6.62,9.72]:
		for i in 9:
			mark("drip",.5+i*(w-.8)/8.,y-.34,Z+.27,.62,.34,.60)
		mark("drip",w*.35,y-.75,Z+.012,2.4,.80,.28)
	for item: Array in glass:
		weep(item[0],item[1],float(item[2])-.06,Z+.012,.55,.55)
	for x: float in [.36,3.65,5.65]:
		mark("stain",x,.10,FRONT+.012,.9,.40,.45,0.,GRIME)
	# 닳아 벗겨진 옛 가게 이름 자리. 글자는 알아볼 수 없다.
	mark("peel",1.94,1.34,FRONT-.06,1.9,.42,.55,0.,Color("4b6690"))

# 가운데가 둥글게 불거진 띠. 위에는 먼지가 앉고 밑은 그늘진다.
func roll(x0: float,x1: float,y: float,z: float,r: float) -> void:
	const SIDES := 14
	var paint := Color("8a7d77")
	for k in ceili((x1-x0)/.6):
		var a := x0+k*.6
		var c := minf(x1,a+.6)
		for i in SIDES:
			var t0 := lerpf(-PI*.5,PI*.5,float(i)/SIDES)
			var t1 := lerpf(-PI*.5,PI*.5,float(i+1)/SIDES)
			var p0 := Vector3(0,sin(t0)*r,cos(t0)*r*.82)
			var p1 := Vector3(0,sin(t1)*r,cos(t1)*r*.82)
			var n0 := Vector3(0,sin(t0),cos(t0))
			var n1 := Vector3(0,sin(t1),cos(t1))
			var o := Vector3(0,y,z)
			quad("coat",[o+p0+Vector3(a,0,0),o+p0+Vector3(c,0,0),o+p1+Vector3(c,0,0),o+p1+Vector3(a,0,0)],[n0,n0,n1,n1],
				[Vector2(a,t0*r),Vector2(c,t0*r),Vector2(c,t1*r),Vector2(a,t1*r)],paint)
	for x: float in [x0,x1]:
		solid("steel",x,y,z+r*.38,.03,r*1.9,r*.80,"84766f",.02)

# 큰 돌판을 이음매가 보이게 붙인 벽
func facing(w: float,z: float,holes: Array) -> void:
	patch("plain",Vector3(0,-.4,z-.012),Vector3(w,0,0),Vector3(0,.42,0),Color("4a4844"))
	for area: Array in open_columns([-.02,w+.02,-.30,2.86],holes):
		var across := maxi(1,roundi((float(area[1])-float(area[0]))/.92))
		for i in across:
			for j in range(floori(float(area[2])/.62),ceili(float(area[3])/.62)):
				var y0 := maxf(area[2],j*.62)
				var y1 := minf(area[3],(j+1)*.62)
				if y1-y0<.02:
					continue
				var a := lerpf(area[0],area[1],float(i)/across)
				var c := lerpf(area[0],area[1],float(i+1)/across)
				var tone := Color(STONE).darkened(.05*fposmod(sin(i*5.1+j*9.7+float(area[0])*3.)*431.,1.))
				solid("tile",(a+c)*.5,(y0+y1)*.5,z-.012,c-a-.006,y1-y0-.006,.024,tone.to_html(false),.003)
	solid("steel",w*.5,2.875,z+.02,w+.04,.035,.09,"8a8983",.005)

# --- 베이지 찻집 ----------------------------------------------------------

func tea(w: float) -> void:
	const Z := .15
	const HIGH := 7.28
	begin(2499)
	var upper := [[.55,2.25,2.86,4.10],[3.92,6.60,2.86,4.14]]
	var lower := [[.82,2.70,1.18,1.84],[2.96,4.30,1.18,1.84],[5.56,6.40,1.18,1.84],[6.68,7.50,1.18,1.84]]
	var door := [4.40,5.14,.02,1.86]
	ledge(-.1,w,HIGH,1.1,.34)
	ledge(-.1,w,2.10,.5,.30)
	for item: Array in upper+lower:
		ledge(item[0]-.06,item[1]+.06,item[2]-.05,.6,.28)
	shade(-.1,w,HIGH,.25,.4)
	shade(-.1,w,.40,.45,.35)
	plaster("coat",[-.02,w+.02,-.40,HIGH],Z,TEA_WALL,upper+lower+[door])
	# 판을 이은 가는 줄눈. 창과 문을 비켜 간다.
	for x: float in [1.46,2.53,3.88,5.18,6.62,7.77]:
		if x<w:
			for run: Array in open_columns([x-.005,x+.005,.0,HIGH],upper+lower+[door]):
				patch("plain",Vector3(run[0],run[2],Z+.0015),Vector3(run[1]-run[0],0,0),Vector3(0,run[3]-run[2],0),Color("877a6d"),.6)
	for y: float in [1.06,2.72,4.30]:
		for run: Array in open_columns([.0,w,y-.005,y+.005],upper+lower+[door]):
			patch("plain",Vector3(run[0],run[2],Z+.0015),Vector3(run[1]-run[0],0,0),Vector3(0,run[3]-run[2],0),Color("877a6d"),.6)
	solid("steel",w*.5,HIGH+.03,Z-.03,w+.10,.075,.26,"6c6158",.008)
	for i in upper.size():
		var o: Array = upper[i]
		sash(o,Z,[.5] if i==0 else [.25,.5,.75],"8a8f8d")
	for item: Array in lower:
		if float(item[1])>w-.1:
			continue
		sash(item,Z,[.5],"")
		var count := roundi((float(item[1])-float(item[0]))/.10)
		for i in count+1:
			solid("steel",lerpf(item[0],item[1],float(i)/count),1.51,Z+.095,.014,.74,.014,"66665f",.002)
		for y: float in [1.20,1.82]:
			solid("steel",(float(item[0])+float(item[1]))*.5,y,Z+.095,float(item[1])-float(item[0])+.05,.018,.020,"66665f",.002)
	# 함석을 씌운 좁은 차양
	for item: Array in [[1.40,2.10,4.36],[5.26,3.10,4.40]]:
		canopy(item[0],item[1],item[2],Z,.34)
	canopy(w*.5+.2,w-.5,2.12,Z,.24)
	reveal("wood",door,Z,Z-.06,"8d897d")
	# 흰 칠을 한 철문. 왼쪽에 좁고 긴 유리, 그 아래 둥근 손잡이
	solid("plain",4.77,.93,Z-.045,.72,1.82,.035,"c6c2b7",.006)
	solid("plain",4.63,1.38,Z-.026,.175,.62,.012,"a9a69c",.004)
	solid("plain",4.63,1.38,Z-.019,.125,.57,.004,"3c4241",.001)
	pane(4.63,1.38,Z-.014,.125,.57)
	solid("steel",4.485,.93,Z-.024,.05,.12,.008,"8f8f88",.003)
	pipe([Vector3(4.485,.95,Z-.022),Vector3(4.485,.95,Z+.018)],.011,"9c9c95")
	stud(Vector3(4.485,.95,Z+.018),.026,Color("9c9c95"),"steel")
	# 벽을 따라 가로지르다 땅으로 내려가는 홈통
	pipe([Vector3(w-.14,1.12,Z+.055),Vector3(w-.14,.94,Z+.055),Vector3(5.34,.92,Z+.055),Vector3(5.34,.02,Z+.055)],.030,"b3a493","plain",12,.06)
	pipe([Vector3(6.54,2.08,Z+.055),Vector3(6.54,.93,Z+.055)],.030,"b3a493","plain",12)
	for x: float in [5.75,6.98,7.40]:
		if x<w-.1:
			clip(x,.93,Z+.055,.032,"9d8f80")
	pipe([Vector3(.62,5.55,Z+.10),Vector3(.62,5.28,Z+.10),Vector3(.14,5.02,Z+.07),Vector3(.14,.05,Z+.07)],.045,"54392e","steel",12,.08)
	solid("steel",.62,5.62,Z+.10,.24,.20,.20,"47322a",.02)
	for y: float in [.6,2.3,4.0]:
		clip(.14,y,Z+.07,.047,"412d26")
	# 벽 밑 환기 그릴
	patch("plain",Vector3(.26,.21,Z+.004),Vector3(.72,0,0),Vector3(0,.42,0),Color("24221f"))
	for i in 8:
		solid("steel",.62,.24+i*.052,Z+.018,.74,.010,.030,"57534b",.002,Basis(Vector3.RIGHT,.6))
	cut_letters("茶・茶道具",3.2,6.22,Z+.02,.34,.03,"35513b",.05)
	cut_letters("小瀬茶舗",5.13,5.55,Z+.02,.62,.04,"35513b",.30)
	done("RoadTea_")
	for item: Array in upper+lower:
		if float(item[1])<w-.1:
			weep(item[0],item[1],float(item[2])-.06,Z+.012,.40,.22)
	for i in 6:
		mark("stain",.6+i*w/6.,.10,Z+.012,1.1,.42,.34,0.,GRIME)
	mark("rust",.62,5.0,Z+.012,.18,.7,.4)

# 찻집 옆 흰 세 층 집(N230 H090·H135). 몸통과 옥상, 실외기는 AvenueBacks.gd에 있고 여기서는 앞판을 10cm 내어 창을 안으로 들인다.
func white(w: float) -> void:
	const Z := .74
	const HIGH := 10.45
	const BACK := .57
	const PIPE := "5a3d33"
	var right := w+.27
	begin(2493)
	var windows := []
	for y: float in [4.55,7.95]:
		for x: float in [.35,3.40]:
			windows.append([x,x+2.72,y,y+1.12])
	var bars := [[.30,3.05,1.36,2.22],[4.66,5.86,1.36,2.22]]
	var door := [3.72,4.42,.04,2.10]
	ledge(-.1,right,HIGH,1.4,.55)
	for item: Array in windows+bars:
		ledge(item[0]-.05,item[1]+.05,item[2]-.14,1.1,.50)
	shade(-.1,right,.35,.40,.35)
	plaster("coat",[-.02,right,-.40,HIGH],Z,LIME_WALL,windows+bars+[door])
	for x: float in [-.02,right]:
		solid("plain",x,HIGH*.5-.2,(Z+BACK)*.5-.006,.012,HIGH+.4,Z-BACK,"a3a199",.002)
	solid("plain",(right-.02)*.5,HIGH+.02,Z-.06,right+.08,.07,.20,"8f8d85",.010)
	# 층마다 가른 줄눈과 판 이음
	for y: float in [3.55,6.95,9.62]:
		for run: Array in open_columns([.0,right,y-.004,y+.004],windows+bars+[door]):
			patch("plain",Vector3(run[0],run[2],Z+.0015),Vector3(run[1]-run[0],0,0),Vector3(0,run[3]-run[2],0),Color("77756d"),.6)
	for x: float in [1.05,2.10,3.23,4.28,5.32,6.16]:
		for run: Array in open_columns([x-.005,x+.005,.0,HIGH],windows+bars+[door]):
			patch("plain",Vector3(run[0],run[2],Z+.0015),Vector3(run[1]-run[0],0,0),Vector3(0,run[3]-run[2],0),Color("858782"),.6)
	for i in windows.size():
		var o: Array = windows[i]
		sash(o,Z,[.25,.5,.75],"8d8677" if i%2==0 else "96958e","a3a59f",.72)
		# 창 아랫도리를 막은 검붉은 쇠 난간. 살은 위가 살짝 안으로 휜다.
		var x0: float = o[0]
		var x1: float = o[1]
		var y: float = o[2]
		for i2 in 23:
			var x := lerpf(x0+.02,x1-.02,i2/22.)
			pipe([Vector3(x,y-.10,Z+.17),Vector3(x,y+.12,Z+.19),Vector3(x,y+.40,Z+.17)],.007,"40332e","steel",5)
		for at: float in [-.10,.40]:
			solid("steel",(x0+x1)*.5,y+at,Z+.17,x1-x0+.08,.024,.030,"40332e",.003)
			for x: float in [x0-.03,x1+.03]:
				solid("steel",x,y+at,Z+.085,.024,.024,.19,"40332e",.003)
	for item: Array in bars:
		sash(item,Z,[.33,.67],"")
		var count := roundi((float(item[1])-float(item[0]))/.095)
		for i in count+1:
			solid("steel",lerpf(item[0],item[1],float(i)/count),1.79,Z+.095,.016,.98,.016,"8b8c86",.002)
		for y: float in [1.34,2.24]:
			solid("steel",(float(item[0])+float(item[1]))*.5,y,Z+.095,float(item[1])-float(item[0])+.05,.022,.022,"8b8c86",.002)
	# 왼쪽 살창 안에 세워 둔 갈색 발과 종이 상자
	solid("cloth",1.62,1.76,Z-.04,.88,.72,.02,"5e5048",.004)
	solid("cloth",2.36,1.72,Z-.05,.46,.64,.03,"85694f",.004)
	# 알루미늄 문. 위는 유리, 아래는 막힌 판
	reveal("coat",door,Z,Z-.10,LIME_WALL)
	solid("steel",4.07,1.07,Z-.075,.68,2.04,.035,"8f918d",.006)
	solid("plain",4.07,1.48,Z-.055,.54,1.02,.006,"4b5453",.002)
	pane(4.07,1.48,Z-.050,.54,1.02)
	solid("plain",4.07,.48,Z-.056,.54,.80,.010,"a5a6a2",.004)
	solid("steel",4.07,.93,Z-.050,.68,.06,.02,"9a9c97",.004)
	stud(Vector3(3.80,1.02,Z-.048),.024,Color("6c6e6b"),"steel")
	solid("mortar",4.35,.0,Z+.36,1.75,.05,.74,"a3a29a",.012)
	# 문 옆 벽 밑의 환기 그릴
	patch("plain",Vector3(4.78,.10,Z+.004),Vector3(.44,0,0),Vector3(0,.60,0),Color("232423"))
	for i in 9:
		solid("steel",5.0,.15+i*.062,Z+.018,.46,.010,.030,"4c4e4c",.002,Basis(Vector3.RIGHT,.6))
	# 붉게 녹슨 홈통. 옥상 모서리에서 꺾여 땅까지 곧게 내려간다.
	pipe([Vector3(right+.12,HIGH-1.05,Z+.02),Vector3(w-.30,HIGH-.98,Z+.075),Vector3(w-.30,.04,Z+.075)],.042,PIPE,"steel",14,.10)
	for y: float in [.7,2.5,4.3,6.1,7.9]:
		clip(w-.30,y,Z+.075,.044,"46312a")
	# 전기선과 얇은 흰 관
	pipe([Vector3(5.42,1.02,Z+.03),Vector3(5.42,.10,Z+.03)],.016,"a3a19a","plain",8)
	pipe([Vector3(5.42,1.58,Z+.03),Vector3(5.42,1.30,Z+.03)],.016,"a3a19a","plain",8)
	pipe([Vector3(3.10,3.0,Z+.03),Vector3(3.36,3.0,Z+.03),Vector3(3.36,1.10,Z+.03),Vector3(.26,1.08,Z+.03)],.018,"a9a79f","plain",8,.05)
	pipe([Vector3(5.62,2.62,Z+.02),Vector3(5.10,2.66,Z+.05),Vector3(4.62,2.46,Z+.04),Vector3(4.55,1.80,Z+.03),Vector3(4.58,1.20,Z+.03),Vector3(5.34,1.16,Z+.03)],.009,"26282a","plain",6,.10)
	done("RoadWhite_")
	for item: Array in windows+bars:
		weep(item[0],item[1],float(item[2])-.13,Z+.012,.75,.42)
	for i in 5:
		mark("drip",.8+i*1.35,HIGH-.75,Z+.012,1.2,1.4,.34)
		mark("stain",.7+i*1.35,.12,Z+.012,1.25,.45,.26,0.,GRIME)
	for item: Array in [[5.75,3.10,.55,1.1,.2],[4.35,2.75,.5,.9,-.3],[6.10,7.35,.45,.9,.1],[2.0,7.2,.5,.8,.4],[1.1,.75,.6,.6,-.2],[3.25,5.9,.35,1.2,.0]]:
		mark("crack",item[0],item[1],Z+.012,item[2],item[3],.65,item[4])
	mark("rust",w-.30,2.4,Z+.013,.30,1.6,.35)

func canopy(x: float,w: float,y: float,z: float,out: float) -> void:
	solid("steel",x,y+.02,z+out*.5,w,.022,out+.03,"4d3c30",.004,Basis(Vector3.RIGHT,.16))
	solid("steel",x,y-.035,z+out,w+.01,.060,.016,"3f3128",.003)
	# 차양 밑은 벽과 같은 칠을 한 얕은 턱이다.
	solid("plain",x,y-.055,z+out*.46,w-.06,.075,out*.92,"a39685",.008,Basis(Vector3.RIGHT,.16))
	solid("plain",x,y-.125,z+out*.24,w-.14,.075,out*.48,"998c7c",.008)

# 찻집 옆 한 단 높은 차고. 옛 문패 글자 하나가 남아 있다.
func garage(w: float) -> void:
	const Z := .10
	const HIGH := 7.84
	begin(2500)
	var window := [1.26,2.60,3.46,4.44]
	var gate := [1.0,3.10,.0,2.20]
	ledge(-.1,w,HIGH,1.1,.34)
	ledge(-.1,w,2.55,.4,.30)
	ledge(window[0],window[1],window[2]-.05,.6,.28)
	shade(-.1,w,.40,.45,.35)
	plaster("coat",[-.01,w+.01,-.40,HIGH],Z,TEA_WALL,[window,gate])
	solid("steel",w*.5,HIGH+.03,Z-.02,w+.08,.075,.24,"6c6158",.008)
	sash(window,Z,[.5],"8a8f8d",SILVER,.35)
	canopy(1.94,1.80,4.74,Z,.30)
	solid("steel",w*.5,2.60,Z+.05,w,.08,.10,"4d3c30",.006)
	reveal("coat",gate,Z,Z-.12,TEA_WALL)
	roller(gate[0],gate[1]-gate[0],0.,2.20,Z-.09,"626768","55554f",.010)
	cut_letters("茶",1.95,5.75,Z+.02,1.05,.05,"2f5a3a")
	done("RoadGarage_")
	weep(window[0],window[1],3.40,Z+.012,.4,.25)
