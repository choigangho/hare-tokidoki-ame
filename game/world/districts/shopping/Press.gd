class_name HarePress extends "res://world/buildings/Shop.gd"
## 목욕탕 서쪽 굽이에서 보이는 판화 작업실과 바닷길.
const Corner := preload("res://world/districts/hillside/OrchardCorner.gd")
var street_inverse := Corner.street().affine_inverse()
var wall_inverse := Corner.wall().affine_inverse()
const TEAL := "476967"
const WOOD := "70503c"
const RIM := "978876"
const RED := "b33d2c"
const DARK := "383934"
const BRASS := "b39868"
var prints: Array[SurfaceTool] = []
var edge := PackedVector3Array()
var road := PackedVector3Array()
var box_at := Vector3.ZERO
var frontage := Transform3D.IDENTITY

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"wood":["70503c","815e47","76543d","6f513c","443832","392e29","2f2825"],
	"painted":["476967","383934","636679","868e96","842823","b33d2c","978876","394641"],
	"cement":["716d67","817d71"],
	"pane":["3b444d","78908b"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	return super.part_material(tint)

func build(roads: Array,ground_height: Callable) -> void:
	for item: Dictionary in roads:
		var pts: Array = item.pts
		if pts.size()<2 or pts[0][0]!=145.09 or pts[0][1]!=104.61:
			continue
		for p: Array in pts:
			road.append(Vector3(p[0],p[2],-float(p[1])))
	if road.size()<8:
		push_error("[town] 목욕탕 서쪽 도로 누락")
		return
	# 안쪽 굽이는 도로 중심선의 각진 모서리 대신 석축 윗선을 따라 돈다.
	for at: Vector2 in [Vector2(137.03,-100.58),Vector2(138.10,-101.36),
			Vector2(139.2,-101.96),Vector2(140.36,-102.52),Vector2(141.53,-102.85),Vector2(142.75,-103.01),Vector2(143.67,-103.14),
			Vector2(144.25,-102.94),Vector2(144.57,-102.65)]:
		edge.append(Vector3(at.x,0,at.y))
	for i in range(2,7):
		var before := (road[i]-road[i-1]).cross(Vector3.UP).normalized()
		var after := (road[i+1]-road[i]).cross(Vector3.UP).normalized()
		var offset := (before+after)/(1.+before.dot(after))
		# 굽이 끝 기둥은 두 직선의 교차점이 포장 밖으로 나가므로 안으로 물린다.
		edge.append(road[i]+offset*(1.16 if i==3 else 1.235))
	for i in edge.size():
		var at := edge[i]
		var h: float = ground_height.call(Vector2(at.x,at.z))
		if not is_finite(h):
			push_error("[town] 판화 공방 난간 아래 보행면 누락 "+str(at))
			return
		edge[i].y = h
	rail()
	box_at = Vector3(147.65,23.12,-100.786)
	hose_box()
	service_corner()
	finish_parts()
	var shop := HarePress.new()
	add_child(shop)
	var axis := Vector3(-8.46,0,4.87).normalized()
	shop.position = Vector3(157.43,22.47,-104.12)
	shop.basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	frontage = shop.transform.affine_inverse()
	shop.roof_edge()
	# 판화와 간판은 바다를 향한 아래층에 둔다. 윗길의 충돌은 위의 원래 축을 쓴다.
	var lower := HarePress.new()
	shop.add_child(lower)
	lower.position = Vector3(10.34,-4.74,-4.13)
	lower.rotation.y = PI
	lower.studio()

func blocked(pos: Vector2) -> bool:
	if absf(pos.x-POLE.x)<.46 and absf(pos.y-POLE.z)<.46:
		return true
	if pos.x<136.6 or pos.x>158. or pos.y< -109. or pos.y> -99.:
		return false
	var at := Vector3(pos.x,0,pos.y)
	var local := wall_inverse*at
	var pt := Vector2(local.x,local.z)
	if pt.distance_squared_to(pt.clamp(Corner.BED.position,Corner.BED.end))<.23*.23:
		return true
	var street := street_inverse*at
	var site := Vector2(street.x,street.z)
	if site.distance_squared_to(site.clamp(Corner.SHELF.position,Corner.SHELF.end))<.23*.23:
		return true
	for pot: Vector3 in Corner.POTS:
		if site.distance_squared_to(Vector2(pot.x,pot.z))<.405*.405:
			return true
	if absf(pos.x-BOOTH.x)<.57 and absf(pos.y-BOOTH.z)<.61:
		return true
	if pos.y< -105.:
		return false
	var p := frontage*at
	if p.x>-.19 and p.x<10. and p.z>-.2 and p.z<.587:
		return true
	var nearest := Vector2(clampf(pos.x,box_at.x-.368,box_at.x+.368),clampf(pos.y,box_at.z-.2,box_at.z+.17))
	if pos.distance_squared_to(nearest)<.226*.226:
		return true
	for i in range(1,edge.size()):
		var a := edge[i-1]
		var b := edge[i]
		var hit := Geometry2D.get_closest_point_to_segment(pos,Vector2(a.x,a.z),Vector2(b.x,b.z))
		if pos.distance_squared_to(hit)<.326*.326:
			return true
	return false

# 경사에 맞춰 상자를 돌리면 두꺼운 아래쪽 벽이 기둥 너머까지 튀어나온다.
# 축대와 갓돌의 단면을 수직으로 세우고 굽이마다 하나의 단면을 공유한다.
func curb() -> void:
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	var profile := [Vector2(-.113,-1.19),Vector2(.113,-1.19),Vector2(.113,.039),
		Vector2(.13,.039),Vector2(.13,.093),Vector2(.115,.108),Vector2(-.115,.108),
		Vector2(-.13,.093),Vector2(-.13,.039),Vector2(-.113,.039)]
	for i in edge.size():
		var a := (edge[maxi(i,1)]-edge[maxi(i,1)-1]).cross(Vector3.UP).normalized()
		var b := (edge[mini(i+1,edge.size()-1)]-edge[mini(i,edge.size()-2)]).cross(Vector3.UP).normalized()
		var miter := (a+b)/(1.+a.dot(b))
		var section := PackedVector3Array()
		for p: Vector2 in profile:
			section.append(edge[i]+miter*p.x+Vector3.UP*p.y)
		if i>0:
			for j in section.size():
				var k := (j+1)%section.size()
				strip.set_color(Color("b3a896" if j>=2 and j<=8 else "837d70"))
				for pt: Vector3 in [prev[j],section[k],section[j],prev[j],prev[k],section[k]]:
					strip.add_vertex(pt)
		if i==0 or i==edge.size()-1:
			for ids: Array in [[0,1,2,9],[8,3,4,7],[7,4,5,6]]:
				strip.set_color(Color("837d70" if ids[0]==0 else "b3a896"))
				if i==0:
					ids.reverse()
				for j: int in [0,1,2,0,2,3]:
					strip.add_vertex(section[ids[j]])
		prev = section
	strip.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .89
	strip.set_material(mat)
	var node := MeshInstance3D.new()
	node.mesh = strip.commit()
	add_child(node)

func rail() -> void:
	curb()
	for i in range(edge.size()):
		var at := edge[i]
		piece(at+Vector3.UP*.55,Vector3(.064,1.01,.064),TEAL)
		piece(at+Vector3.UP*.135,Vector3(.133,.148,.133),DARK)
		piece(at+Vector3.UP*1.058,Vector3(.086,.065,.086),RIM)
		if i==0: continue
		var a := edge[i-1]
		# 설비 문 앞은 난간을 꺾어 양 문설주에서 끝낸다. 낮은 턱의 충돌은 유지한다.
		if a.x<BOOTH.x+.44 and at.x>BOOTH.x-.44:
			for side: float in [-1.,1.]:
				var start := a if side<0. else at
				var x := BOOTH.x+side*.44
				if (start.x-x)*side<=0.:
					continue
				var end := a.lerp(at,(x-a.x)/(at.x-a.x))
				piece(end+Vector3.UP*.54,Vector3(.064,1.06,.064),TEAL)
				panel(start,end)
				panel(end,Vector3(x,end.y,BOOTH.z-.405))
		else:
			panel(a,at)

func panel(a: Vector3,at: Vector3) -> void:
	for h: float in [.298,.925,1.04]:
		var off := Vector3.UP*h
		span(a+off,at+off,.045,.039,TEAL if h<1. else RIM)
	var count := ceili(a.distance_to(at)/.169)
	for j in range(1,count):
		piece(a.lerp(at,float(j)/count)+Vector3.UP*.61,Vector3(.019,.637,.019),TEAL)

# N228·231에서 겹쳐 보이는 철탑과 파란 문. 난간 밖에서 아래 집터까지 받친다.
const POLE := Vector3(146.77,22.71,-97.82)
const BOOTH := Vector3(149.17,22.64,-99.77)

func service_corner() -> void:
	var steel := "636679"
	var legs: Array[Vector3] = []
	for side: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var leg := POLE+Vector3(side.x*.235,0.,side.y*.235)
		legs.append(leg)
		piece(leg+Vector3.UP*1.09,Vector3(.042,13.3,.042),steel)
		piece(leg-Vector3.UP*3.97,Vector3(.158,3.2,.158),"78726e")
	for i in 4:
		var a := legs[i]
		var b := legs[(i+1)%4]
		for n in 22:
			var off := Vector3.UP*(n*.493-3.1)
			span(a+off,b+off+Vector3.UP*.493,.023,.019,steel)
			span(b+off,a+off+Vector3.UP*.493,.023,.019,steel)
			if n%3==0:
				span(a+off,b+off,.034,.028,"484957")
	var tubes := {}
	for y: float in [3.54,5.,6.19,7.32]:
		piece(POLE+Vector3.UP*y,Vector3(1.81,.07,.08),DARK)
		for side: float in [-1.,1.]:
			span(POLE+Vector3(.22*side,y-.39,0.),POLE+Vector3(.74*side,y,0.),.037,.031,steel)
			tube(tubes,POLE+Vector3(.765*side,y+.112,0.),.054,.17,"aaa896")
	for x: float in [-.45,.45]:
		var can := POLE+Vector3(x,5.58,-.19)
		tube(tubes,can,.231,.88,"84847e")
		for h: float in [-.45,.445]:
			tube(tubes,can+Vector3.UP*h,.244,.049,DARK)
		for i in 13:
			var t := i*.48
			piece(can+Vector3(cos(t)*.236,0.,sin(t)*.236),Vector3(.022,.685,.033),DARK)
	finish_tubes(tubes)
	for h: float in [3.54,6.19,7.32]:
		var a := POLE+Vector3(-.761,h+.14,0.)
		var b := Vector3(157.86,27.37,-104.3)
		for i in 8:
			var t := float(i)/8.
			var u := t+.125
			span(a.lerp(b,t)-Vector3.UP*(1.52*t*(1.-t)),a.lerp(b,u)-Vector3.UP*(1.52*u*(1.-u)),.011,.011,"302f35")
	piece(Vector3(157.86,24.9,-104.3),Vector3(.071,5.05,.062),"565047")
	piece(BOOTH+Vector3(0.,.12,-.712),Vector3(.904,.302,.72),"817d71")
	piece(BOOTH-Vector3.UP*2.782,Vector3(.914,5.55,.842),"716d67")
	piece(BOOTH+Vector3.UP*1.012,Vector3(.793,2.08,.756),"868e96")
	piece(BOOTH+Vector3.UP*2.091,Vector3(.832,.127,.809),"d6d5bc")
	piece(BOOTH+Vector3(0.,1.036,-.392),Vector3(.704,1.903,.046),"3b444d")
	piece(BOOTH+Vector3(0.,1.036,-.429),Vector3(.638,1.833,.042),"315d85")
	for j in 9:
		piece(BOOTH+Vector3(-.25+j*.062,1.049,-.459),Vector3(.011,1.68,.015),"38688e")
	piece(BOOTH+Vector3(-.255,1.016,-.487),Vector3(.044,.163,.049),"a49c89")
	for side: float in [-1.,1.]:
		for j in 4:
			piece(BOOTH+Vector3(side*.402,1.044,-.24+j*.16),Vector3(.014,1.717,.027),"747b82")

func hose_box() -> void:
	# N231·236. 판문 두 짝과 경사진 덮개가 있는 소방 호스함.
	piece(box_at+Vector3.UP*.646,Vector3(.734,1.104,.337),"842823")
	for side: float in [-1.,1.]:
		piece(box_at+Vector3(side*.268,.092,0),Vector3(.074,.311,.27),DARK)
		piece(box_at+Vector3(side*.179,.652,-.185),Vector3(.351,1.037,.041),RED)
		piece(box_at+Vector3(side*.043,.655,-.222),Vector3(.02,.122,.037),BRASS)
		for h: float in [.293,.94]:
			piece(box_at+Vector3(side*.339,h,-.212),Vector3(.035,.065,.014),BRASS)
	piece(box_at+Vector3.UP*1.222,Vector3(.806,.063,.491),"a9322c",Basis(Vector3.RIGHT,-.36))
	letter("ホース箱",box_at+Vector3(0,.971,-.232),.092,PAPER,PI)

func roof_edge() -> void:
	# 북쪽 물받이와 아래층 윗창. 길이 기울어 서쪽 끝에서는 거의 가려진다.
	for i in 13:
		piece(Vector3(.46+i*.882,-.343,.026),Vector3(.857,1.94,.064),"443832")
		piece(Vector3(.04+i*.882,-.338,.082),Vector3(.055,1.995,.081),"2f2825")
	piece(Vector3(5.73,.514,.262),Vector3(11.72,.136,.556),"392e29")
	piece(Vector3(5.73,.526,.559),Vector3(11.72,.112,.105),"394641")
	for x: float in [1.95,7.65]:
		piece(Vector3(x,-.228,.183),Vector3(.084,1.421,.078),"546665")
		span(Vector3(x,.456,.17),Vector3(x,.51,.621),.084,.09,"546665")
	finish_parts()

func studio() -> void:
	load_type()
	for i in range(3):
		var page := SurfaceTool.new()
		var ink := ShaderMaterial.new()
		ink.shader = preload("res://shaders/Print.gdshader")
		ink.set_shader_parameter("plate",i)
		page.begin(Mesh.PRIMITIVE_TRIANGLES)
		page.set_material(ink)
		prints.append(page)
	# 도로보다 낮은 층의 옛 가게 마감이 새 벽을 뚫지 않도록 덧댄 판벽.
	piece(Vector3(4.88,1.65,.117),Vector3(9.761,4.027,.226),WOOD)
	for i in range(62):
		var x := .079+i*.157
		piece(Vector3(x,1.78,.239),Vector3(.153,3.78,.042),[WOOD,"815e47","76543d","6f513c"][(i*7+i/5)%4])
	for x: float in [.07,2.415,4.88,7.3,9.65]:
		piece(Vector3(x,1.846,.256),Vector3(.092,3.76,.102),DARK)
	for h: float in [1.016,2.609,3.612]:
		piece(Vector3(4.879,h,.283),Vector3(9.824,.119,.103),DARK)
	piece(Vector3(4.889,3.74,.32),Vector3(9.864,.094,.84),TEAL,Basis(Vector3.RIGHT,.116))
	for i in range(4):
		var x := 1.27+i*2.395
		piece(Vector3(x,3.066,.277),Vector3(2.129,.558,.06),"78908b")
		for j in range(15):
			piece(Vector3(x+(j-7)*.142,3.066,.322),Vector3(.023,.578,.033),DARK)
		piece(Vector3(x,3.074,.324),Vector3(2.15,.025,.034),DARK)
	for i in range(3):
		var x := 3.65+i*2.396
		piece(Vector3(x,1.811,.305),Vector3(2.175,1.411,.084),DARK)
		piece(Vector3(x,1.811,.353),Vector3(2.086,1.327,.026),"a89170")
		piece(Vector3(x,1.098,.382),Vector3(2.212,.053,.232),WOOD)
		piece(Vector3(x,1.817,.381),Vector3(.862,1.172,.02),PAPER)
		sheet(Vector3(x,1.83,.394),.762,1.044,i)
		for s: int in [-1,1]:
			for j in range(3):
				var at := Vector3(x+s*.758,1.441+j*.342,.376)
				piece(at,Vector3(.328,.239,.022),PAPER)
				sheet(at+Vector3.UP*.012+Vector3.BACK*.013,.285,.18,(i+j+s+3)%3)
				piece(at+Vector3.UP*.103+Vector3.BACK*.023,Vector3.ONE*.02,DARK)
	piece(Vector3(1.29,1.312,.273),Vector3(1.68,2.49,.109),DARK)
	for i in range(14):
		piece(Vector3(.533+i*.116,1.32,.35),Vector3(.059,2.422,.049),WOOD)
	piece(Vector3(1.31,1.711,.383),Vector3(.449,1.428,.074),PAPER)
	letter("海\n坂\n版\n画\n室",Vector3(1.31,1.717,.426),.19,INK)
	for side: int in [-1,1]:
		letter("版\n画",Vector3(8.95+side*.065,2.94,.807),.227,PAPER,side*PI/2)
	piece(Vector3(8.95,2.94,.807),Vector3(.119,.782,.544),RED)
	for h: float in [2.644,3.23]:
		piece(Vector3(8.95,h,.414),Vector3(.064,.052,.382),DARK)
	for page in prints:
		var node := MeshInstance3D.new()
		node.mesh = page.commit()
		node.visibility_range_end = 42.
		add_child(node)
	prints.clear()
	finish_parts()

func sheet(at: Vector3,w: float,h: float,plate: int) -> void:
	var page := prints[plate]
	for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		page.set_normal(Vector3.BACK)
		page.set_uv(uv)
		page.add_vertex(at+Vector3((uv.x-.5)*w,(.5-uv.y)*h,0))
