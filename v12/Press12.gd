class_name Press12 extends "res://Shop12.gd"
## 목욕탕 서쪽 굽이에서 보이는 판화 작업실과 바닷길.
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

func build(roads: Array) -> void:
	for item: Dictionary in roads:
		var pts: Array = item.pts
		if pts.size()<2 or pts[0][0]!=145.09 or pts[0][1]!=104.61:
			continue
		for p: Array in pts:
			road.append(Vector3(p[0],p[2],-float(p[1])))
	if road.size()<8:
		push_error("[town12] 목욕탕 서쪽 도로 누락")
		return
	for i in range(2,7):
		var before := (road[i]-road[i-1]).cross(Vector3.UP).normalized()
		var after := (road[i+1]-road[i]).cross(Vector3.UP).normalized()
		var offset := (before+after)/(1.+before.dot(after))
		edge.append(road[i]+offset*1.235)
	rail()
	box_at = Vector3(148.556,23.134,-100.764)
	postbox()
	finish_parts()
	var shop := Press12.new()
	add_child(shop)
	var axis := Vector3(-8.46,0,4.87).normalized()
	shop.position = Vector3(157.43,22.47,-104.12)
	shop.basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	frontage = shop.transform.affine_inverse()
	shop.studio()

func blocked(pos: Vector2) -> bool:
	if pos.x<144. or pos.x>158. or pos.y< -105. or pos.y> -99.:
		return false
	var at := Vector3(pos.x,0,pos.y)
	var p := frontage*at
	if p.x>-.19 and p.x<10. and p.z>-.2 and p.z<.587:
		return true
	if pos.distance_squared_to(Vector2(box_at.x,box_at.z))<.515*.515:
		return true
	for i in range(1,edge.size()):
		var a := edge[i-1]
		var b := edge[i]
		var hit := Geometry2D.get_closest_point_to_segment(pos,Vector2(a.x,a.z),Vector2(b.x,b.z))
		if pos.distance_squared_to(hit)<.326*.326:
			return true
	return false

func rail() -> void:
	for i in range(edge.size()):
		var at := edge[i]
		piece(at+Vector3.UP*.55,Vector3(.064,1.01,.064),TEAL)
		piece(at+Vector3.UP*.135,Vector3(.133,.148,.133),DARK)
		piece(at+Vector3.UP*1.058,Vector3(.086,.065,.086),RIM)
		if i==0: continue
		var a := edge[i-1]
		span(a-Vector3.UP*.553,at-Vector3.UP*.553,.227,1.27,"837d70")
		span(a+Vector3.UP*.072,at+Vector3.UP*.072,.258,.071,"b3a896")
		for h: float in [.298,.925,1.04]:
			var off := Vector3.UP*h
			span(a+off,at+off,.045,.039,TEAL if h<1. else RIM)
		var count := ceili(a.distance_to(at)/.169)
		for j in range(1,count):
			piece(a.lerp(at,float(j)/count)+Vector3.UP*.61,Vector3(.019,.637,.019),TEAL)

func postbox() -> void:
	# 골목 쪽으로 투입구를 낸 주철 우체통. 우편 회사 표식은 넣지 않는다.
	for band: Array in [[-.2,.082,.274,.27,"817d74"],[.08,.155,.16,.135,DARK],
			[.15,.577,.09,.091,RED],[.54,.63,.18,.241,RED],[.62,1.313,.236,.236,RED],
			[1.31,1.349,.269,.267,"923629"],[1.346,1.411,.27,.209,RED],[1.41,1.462,.21,.083,RED]]:
		var mesh := CylinderMesh.new()
		mesh.height = band[1]-band[0]
		mesh.bottom_radius = band[2]
		mesh.top_radius = band[3]
		mesh.radial_segments = 24
		mesh.material = part_material(band[4])
		var part := MeshInstance3D.new()
		part.position = box_at+Vector3.UP*(band[0]+band[1])*.5
		part.mesh = mesh
		add_child(part)
	var rot := Basis(Vector3.UP,PI)
	piece(box_at+Vector3(0,1.191,-.212),Vector3(.321,.157,.104),RED)
	piece(box_at+Vector3(0,1.196,-.268),Vector3(.26,.054,.014),DARK)
	piece(box_at+Vector3(0,1.27,-.248),Vector3(.354,.031,.147),"8e362b",Basis(Vector3.RIGHT,-.17))
	piece(box_at+Vector3(0,.854,-.225),Vector3(.202,.256,.053),"943427")
	piece(box_at+Vector3(0,.893,-.255),Vector3(.157,.121,.01),PAPER)
	load_type()
	letter("集 荷",box_at+Vector3(0,.92,-.266),.033,INK,PI)
	letter("10時　16時",box_at+Vector3(0,.872,-.266),.023,INK,PI)
	for i in range(4):
		piece(box_at+rot*Vector3(.083*(1 if i%2 else -1),.755 if i<2 else .96,.259),Vector3.ONE*.012,BRASS)

func studio() -> void:
	load_type()
	for i in range(3):
		var page := SurfaceTool.new()
		var ink := ShaderMaterial.new()
		ink.shader = preload("res://Print12.gdshader")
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
	# 낮은 집 옆면과 돌출부 사이에 세로 판벽과 좁은 차양을 단다.
	piece(Vector3(9.969,.531,-1.795),Vector3(.17,6.268,3.79),WOOD)
	for j in range(22):
		piece(Vector3(10.067,.536,-.015-j*.17),Vector3(.04,6.27,.164),WOOD if j%3 else "805c42")
	for h: float in [-2.52,-.35,1.816,3.625]:
		piece(Vector3(10.102,h,-1.8),Vector3(.094,.079,3.825),DARK)
	piece(Vector3(10.115,3.706,-1.802),Vector3(.454,.082,3.89),TEAL,Basis(Vector3.BACK,-.16))
	piece(Vector3(10.143,1.421,-1.872),Vector3(.118,3.695,.969),TEAL)
	letter("海\n坂\n版\n画\n室",Vector3(10.211,1.49,-1.873),.471,PAPER,PI*.5)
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
