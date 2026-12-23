extends "res://world/districts/east/SchoolFront.gd"
## 학교 앞 큰 계단 밑의 찻길. N172 사진을 기준으로 읽고 N169·N179·N180·N189에서 이어지는 모양을 확인했다.
## 북쪽은 큰 계단을 받치는 자연석 석축과 화강암 갓돌, 물때 낀 콘크리트 담이고
## 남쪽은 흰 집 밑의 옥색 옹벽과 차고 옆 창고, 검은 난간이다. 거리와 높이는 사진 방위로 잰 추정이다.
## 석축 밑변과 낮은 옹벽의 자리는 tools/world/school_road.py와 같다.
const StoneFace := preload("res://world/districts/east/StoneFace.gd")
# 밑변(x, 길 높이, z)과 갓돌 밑(x, 높이, z)
const STONE_FEET := [Vector3(227.95,12.42,-130.80),Vector3(229.5,12.15,-130.42),Vector3(231.6,11.79,-129.98),Vector3(233.5,11.49,-129.80),Vector3(236.4,11.15,-129.76),Vector3(238.95,11.10,-129.74)]
const STONE_TOPS := [Vector3(227.95,14.30,-131.08),Vector3(229.5,14.20,-130.70),Vector3(231.6,14.12,-130.26),Vector3(233.7,14.08,-130.03),Vector3(236.4,12.96,-129.93),Vector3(238.95,11.86,-129.80)]
const CURB_FEET := [Vector3(234.04,11.24,-125.99),Vector3(231.9,11.56,-125.85),Vector3(229.4,11.99,-126.45),Vector3(227.4,12.31,-126.75)]
const CURB_TOPS := [12.72,12.80,12.86,12.90]
# N172 사진의 돌은 물기 먹은 잿빛이라 공통 색보다 어둡다.
const STONE_TONES := ["6b6863","767368","615f5b","7d7970","6f6a5d","595751","736f67","68665f"]
const TEAL := "2#7f9c9f"
const TEAL_CAP := "2#93adae"
const TEAL_FLOOR := "2#8a9d9c"
const DOOR_BROWN := "4a3b30"
const RAIL := "26282b"

func build_road(village: Node3D,height: Callable,home: Transform3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	StoneFace.wall(self,village,STONE_FEET,STONE_TOPS,1.,.33,STONE_TONES,"SchoolStone",172)
	StoneFace.weeds(self,STONE_FEET,STONE_TOPS,1.,22,172)
	coping(village)
	stone_parapet(village)
	close("SchoolStoneCap_")
	soil()
	low_wall(village)
	house_ledge(home)
	close("SchoolLow_")
	wall = Transform3D.IDENTITY
	black_rail()
	gutter()
	road_cracks()
	signs()
	pines([[Vector3(230.55,14.05,-131.55),1.25],[Vector3(228.75,14.15,-131.75),.95]])
	round_bush(Vector3(238.35,19.95,-156.75),.78)
	finish_tubes(tubes,12)
	close("SchoolRoadSmall_")

# 갓돌 윗면을 따라가는 점. t는 0~1로 칸 안의 자리다.
func crest(i: int,t: float) -> Vector3:
	return (STONE_TOPS[i] as Vector3).lerp(STONE_TOPS[i+1],t)

# 붉은 기가 도는 화강암 갓돌. 길이와 앞뒤 자리가 돌마다 조금씩 다르고 앞으로 6cm 나온다.
func coping(village: Node3D) -> void:
	const TONES := ["94807a","8a7973","9c8a82","857872"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in STONE_TOPS.size()-1:
		var a := crest(i,0.)
		var c := crest(i,1.)
		var inward := Vector3.UP.cross((c-a).slide(Vector3.UP)).normalized()
		var n := maxi(1,roundi(a.distance_to(c)/.95))
		for k in n:
			var shift := inward*rng.randf_range(.135,.165)+Vector3.UP*rng.randf_range(-.008,.010)
			StoneFace.cement(st,a.lerp(c,float(k)/n)+shift,a.lerp(c,(k+.985)/n)+shift,.17,.42,rng,TONES[rng.randi()%4],"5d5347")
	StoneFace.cement_done(st,self,village,"SchoolCoping",true)

# 콘크리트 담과 기둥. 계단 옆에서는 담이 계단을 따라 내려가고 기둥은 곧게 선다.
func stone_parapet(village: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 72
	var posts := []
	for i in STONE_TOPS.size()-1:
		var a := crest(i,0.)
		var c := crest(i,1.)
		var inward := Vector3.UP.cross((c-a).slide(Vector3.UP)).normalized()
		var lift := inward*.17+Vector3.UP*.165
		var high := .92 if i<3 else .66
		StoneFace.cement(st,a+lift,c+lift,high,.17,rng,"7f796a","3f3b2f",.95)
		if i==0:
			posts.append([a+lift,.99])
		posts.append([a.lerp(c,.5)+lift,high+.07])
		posts.append([c+lift,(high if i!=2 else .92)+.07])
	for row: Array in posts:
		var p: Vector3 = row[0]
		StoneFace.cement(st,p-Vector3(.13,.1,0),p+Vector3(.13,-.1,0),(row[1] as float)+.1,.30,rng,"857f70","3f3b2f",.9)
	StoneFace.cement_done(st,self,village,"SchoolParapet")

# 석축 뒤의 흙과 화단. 계단 쪽은 갓돌 뒤를 시멘트로 메운다.
func soil() -> void:
	prism([Vector2(227.95,131.22),Vector2(229.5,130.84),Vector2(231.6,130.42),Vector2(231.8,130.40),Vector2(231.8,132.4),Vector2(230.9,131.9),Vector2(229.4,132.0),Vector2(227.95,131.75)],10.8,14.13,"4b4233")
	prism([Vector2(231.7,130.40),Vector2(233.6,130.2),Vector2(233.6,130.6),Vector2(231.7,130.6)],10.8,14.02,"s#7b776c")
	var last := STONE_TOPS.size()-1
	for i in range(3,last):
		var a := crest(i,0.)+Vector3(0,.10,-.30)
		var c := crest(i,1.)+Vector3(0,.10,-.30)
		span(a-Vector3.UP*.4,c-Vector3.UP*.4,.28,.95,"s#6d695f")
	# 석축이 끝나는 자리의 마구리 돌
	piece(Vector3(239.02,11.42,-129.93),Vector3(.26,1.15,.44),"s#6f665d")

# 아스팔트의 실금(N172 h315). 길을 비스듬히 건너는 굵은 금 하나와 잔금 몇 가닥이다. 자리는 추정이다.
func road_cracks() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 315
	for item: Array in [[Vector2(231.2,-129.2),Vector2(-.75,.66),3.1,.010],[Vector2(230.9,-129.6),Vector2(-.96,.12),3.0,.010],[Vector2(229.4,-129.4),Vector2(-.8,.6),1.6,.007],[Vector2(233.6,-128.7),Vector2(-.85,.5),2.4,.008],[Vector2(232.4,-127.9),Vector2(.5,.85),1.0,.006],[Vector2(228.6,-129.0),Vector2(-.2,.95),1.7,.007]]:
		var last: Vector2 = item[0]
		var n := int((item[2] as float)/.06)
		for i in n:
			var next := last+(item[1] as Vector2).rotated(rng.randf_range(-.95,.95))*.06
			var side := (next-last).orthogonal().normalized()*(item[3] as float)*rng.randf_range(.5,1.1)*(1.-.6*i/n)
			var pts := []
			for p: Vector2 in [last-side,last+side,next+side,next-side]:
				var y: float = level_of.call(p)
				if is_finite(y):
					pts.append(Vector3(p.x,y+.05,p.y))
			if pts.size()==4:
				for k: int in [0,2,1,0,3,2]:
					st.set_normal(Vector3.UP)
					st.add_vertex(pts[k])
			last = next
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("121314")
	mat.roughness = 1.
	mat.metallic_specular = 0.
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.name = "RoadCracks"
	node.mesh = st.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 30.
	add_child(node)

# --- 흰 집 쪽 -------------------------------------------------------------

func low_wall(village: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in CURB_FEET.size()-1:
		var a: Vector3 = CURB_FEET[i]
		var c: Vector3 = CURB_FEET[i+1]
		var back := Vector3.UP.cross((a-c).slide(Vector3.UP)).normalized()
		if back.z<0.:
			back = -back
		# 윗변이 거의 수평이라 짧게 끊어 높이를 맞춘다.
		var n := ceili(a.distance_to(c)/.8)
		for k in n:
			var p := a.lerp(c,float(k)/n)
			var q := a.lerp(c,(k+1.)/n)
			var low := minf(p.y,q.y)-.25
			var top := lerpf(CURB_TOPS[i],CURB_TOPS[i+1],(k+.5)/n)
			p.y = low
			q.y = low
			StoneFace.cement(st,p+back*.10,q+back*.10,top-low,.20,rng,"86a3a5","4f6157")
		var up: Vector3 = Vector3(a.x,CURB_TOPS[i]+.02,a.z)+back*.10
		var next: Vector3 = Vector3(c.x,CURB_TOPS[i+1]+.02,c.z)+back*.10
		span(up,next,.26,.05,TEAL_CAP)
	StoneFace.cement_done(st,self,village,"SchoolLowWall")

# 흰 집의 바깥 바닥, 차고 옆 창고와 가스 계량기. 좌표는 PlazaHouse.gd의 집 틀(s, o)이다.
func house_ledge(home: Transform3D) -> void:
	wall = home
	var spot := func(s: float,o: float) -> Vector2:
		var p := home*Vector3(s,0,o)
		return Vector2(p.x,-p.z)
	var front := []
	for p: Vector3 in CURB_FEET:
		front.append(Vector2(p.x,-p.z-.12))
	prism([front[0],front[1],front[2],front[3],spot.call(26.2,-13.6),spot.call(22.5,-13.6),spot.call(19.2,-8.0)],10.6,12.80,TEAL_FLOOR)
	# 집 벽 쪽으로 비스듬히 오르는 시멘트 바닥
	var slope := SurfaceTool.new()
	slope.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low: Array[Vector3] = [Vector3(front[0].x,12.80,-front[0].y),Vector3(front[1].x,12.83,-front[1].y),Vector3(front[2].x,12.88,-front[2].y)]
	var high: Array[Vector3] = [home*Vector3(20.05,13.08,-7.9),home*Vector3(21.8,13.04,-8.4),home*Vector3(24.3,12.95,-8.5)]
	for i in 2:
		for p: Vector3 in [low[i],low[i+1],high[i+1],low[i],high[i+1],high[i]]:
			slope.set_normal(Vector3.UP)
			slope.add_vertex(p)
	var skirt := MeshInstance3D.new()
	skirt.name = "SchoolLedge"
	skirt.mesh = slope.commit()
	skirt.material_override = part_material(TEAL_FLOOR)
	add_child(skirt)
	# 창고: 길 쪽 모서리를 비스듬히 자르고 그 면에 갈색 문을 달았다.
	var shed := [spot.call(20.02,-3.02),spot.call(20.80,-4.16),spot.call(20.05,-7.9),spot.call(19.4,-7.9),spot.call(19.4,-3.02)]
	prism(shed,10.6,13.40,TEAL)
	var lid := [spot.call(20.02,-2.92),spot.call(20.92,-4.18),spot.call(20.15,-8.0),spot.call(19.4,-8.0),spot.call(19.4,-2.92)]
	prism(lid,13.38,13.46,TEAL_CAP)
	var from := home*Vector3(20.02,0,-3.02)
	var to := home*Vector3(20.80,0,-4.16)
	var x := (from-to).normalized()
	wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),to)
	var step := road_at(Vector2(to.x,-to.z)+Vector2(.3,.5))
	if is_nan(step):
		step = 11.25
	b(.70,step+1.02,.012,.86,1.78,.03,DOOR_BROWN)
	for y: float in [step+.55,step+1.42]:
		b(.70,y,.03,.62,.62,.012,"55453a")
	for side: float in [.24,1.16]:
		b(side,step+1.02,.02,.06,1.86,.05,"3a2f27")
	b(.70,step+1.95,.02,.98,.06,.05,"3a2f27")
	b(1.03,step+.98,.05,.04,.10,.04,"b8b2a0")
	# 계량기와 배관은 창고 뒷벽(북쪽 면)에 붙는다.
	from = home*Vector3(20.80,0,-4.16)
	to = home*Vector3(20.05,0,-7.9)
	x = (from-to).normalized()
	wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),to)
	b(2.35,13.14,.09,.24,.30,.16,"b9bab2")
	b(2.35,13.20,.175,.14,.09,.01,"3a3f3f")
	b(2.35,12.94,.09,.05,.18,.05,"c4c4bb")
	b(2.60,13.02,.06,.035,.45,.035,"c4c4bb")
	b(2.10,13.02,.06,.035,.45,.035,"c4c4bb")
	wall = home
	# 집 밑을 따라 눕힌 흰 배수관
	bar(Vector3(21.7,12.98,-8.0),Vector3(24.2,12.92,-7.7),.09,"d3d2ca")

# 세 줄 검은 관 난간. 기둥 윗부분에 주황·노랑 띠를 감았다.
func black_rail() -> void:
	var line := []
	for i in CURB_FEET.size():
		var p: Vector3 = CURB_FEET[i]
		line.append(p+Vector3(0,0,-.22))
	line[0] = (line[0] as Vector3).lerp(line[1],.28)
	line[3] = (line[3] as Vector3).lerp(line[2],.05)
	var k := 0
	for i in line.size()-1:
		var a: Vector3 = line[i]
		var c: Vector3 = line[i+1]
		for h: float in [.34,.62,.90]:
			rod(a+Vector3.UP*h,c+Vector3.UP*h,.026,RAIL)
		var n := maxi(1,roundi(a.distance_to(c)/1.55))
		for j in range(0 if i==0 else 1,n+1):
			var p := a.lerp(c,float(j)/n)
			tube(tubes,p+Vector3.UP*.46,.040,1.0,RAIL)
			tube(tubes,p+Vector3.UP*.965,.043,.03,"3b3e42")
			tube(tubes,p+Vector3.UP*.80,.042,.10,"d9742c" if k%2 else "d6a534")
			tube(tubes,p+Vector3.UP*.02,.075,.04,"4a4c4e")
			feet.append(p)
			k += 1

func rod(a: Vector3,c: Vector3,r: float,tint: String) -> void:
	var way := (c-a).normalized()
	var side := way.cross(Vector3.UP).normalized()
	if not tubes.has(tint):
		tubes[tint] = []
	tubes[tint].append(Transform3D(Basis(side*r,way*a.distance_to(c),side.cross(way)*r),(a+c)*.5))

# 난간 밑 ㄴ자 경계석과 쇠살 덮개
func gutter() -> void:
	const TONES := ["s#75746f","s#6e6d68","s#7b7a74"]
	var n := 0
	for i in CURB_FEET.size()-1:
		var a: Vector3 = CURB_FEET[i]+Vector3(0,0,-.40)
		var c: Vector3 = CURB_FEET[i+1]+Vector3(0,0,-.40)
		var count := roundi(a.distance_to(c)/.61)
		for k in count:
			var p := a.lerp(c,(k+.01)/count)
			var q := a.lerp(c,(k+.985)/count)
			var side := (q-p).cross(Vector3.UP).normalized()
			if side.z>0.:
				side = -side
			if n in [3,4,5]:
				span(p+Vector3.UP*.005,q+Vector3.UP*.005,.40,.05,"3c4144")
				for bar_at in 13:
					var m := p.lerp(q,(bar_at+.5)/13.)
					span(m-side*.18+Vector3.UP*.034,m+side*.18+Vector3.UP*.034,.018,.014,"6d7477")
			else:
				span(p-side*.10+Vector3.UP*.045,q-side*.10+Vector3.UP*.045,.24,.13,TONES[n%3])
				span(p+side*.14+Vector3.UP*.012,q+side*.14+Vector3.UP*.012,.26,.06,TONES[(n+1)%3])
			n += 1

# 석축 끝의 표지 기둥. 자전거·보행자 표지는 그림만 두고 글은 넣지 않는다.
func signs() -> void:
	var foot := Vector3(238.45,11.09,-129.42)
	var y := road_at(Vector2(foot.x,-foot.z))
	if not is_nan(y):
		foot.y = y
	tube(tubes,foot+Vector3.UP*1.45,.030,2.95,"a7aaa8")
	tube(tubes,foot+Vector3.UP*.02,.09,.05,"7b7a74")
	for row: Array in [[2.70,"2f63a6"],[2.18,"2f63a6"],[1.68,"d8dad6"]]:
		for side: float in [0.,1.]:
			var at := foot+Vector3(.040+.012*side,row[0],0)
			if not tubes.has(row[1] if side else "9a9d9b"):
				tubes[row[1] if side else "9a9d9b"] = []
			tubes[row[1] if side else "9a9d9b"].append(Transform3D(Basis(Vector3(0,0,.21),Vector3(.012,0,0),Vector3(0,.21,0)),at))
	piece(foot+Vector3(.062,2.74,0),Vector3(.006,.16,.07),"eef0ee")
	piece(foot+Vector3(.062,2.20,0),Vector3(.006,.05,.24),"eef0ee")
	feet.append(foot)

# 학교 옆길 낮은 단 위의 둥글게 깎은 나무(N129)
func round_bush(at: Vector3,r: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 156
	tube(tubes,at-Vector3.UP*r*1.15,.05,r*.9,"57483a")
	var ball := SphereMesh.new()
	ball.radius = r*.90
	ball.height = r*1.72
	ball.radial_segments = 20
	ball.rings = 10
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("2f4a24")
	mat.roughness = 1.
	var node := MeshInstance3D.new()
	node.name = "RoundBush"
	node.mesh = ball
	node.position = at
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	needles(leaf_shade(150,.13),[Transform3D(Basis.from_scale(Vector3.ONE*r*.95),at)],"2f4a24",true)
	# 상자 잎 대신 솔잎과 같은 가벼운 다발을 겉에 두른다.
	var tufts := {"3f6230":[],"4b7038":[],"36562b":[],"6b8a48":[]}
	for i in 900:
		var out := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
		var side := out.cross(Vector3(rng.randfn(),rng.randfn(),rng.randfn())).normalized()
		tufts[tufts.keys()[i%4]].append(Transform3D(Basis(side,out,side.cross(out)).scaled_local(Vector3(1.9,1.,1.9)*rng.randf_range(.075,.11)),at+out*r*rng.randf_range(.84,.93)))
	for tint: String in tufts:
		needles(needle_tuft(),tufts[tint],tint,false)
