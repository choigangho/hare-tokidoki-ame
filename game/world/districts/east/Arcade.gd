extends "res://world/districts/east/HighStreet.gd"
## 본통 아케이드. 서쪽 입구(N297·N295)부터 N222 동쪽까지. N277·N290 사진에서 길 방향 선의 기울기로 단면을 쟀다.
## 눈높이 1.87 m로 다시 쟀다(PHOTO_METHOD.md 2.3절). X는 길을 따라 동쪽, Z는 남쪽 가게 쪽이고 원점은 N277이다.
const WEST := -27.0
const EAST := 88.0
const PARTS := [FLARE,-8.,5.,20.,34.,48.,61.,74.5,EAST]
const EAVE := 6.6
# 서쪽 끝 토막은 FLARE 에서 남쪽 처마가 조금씩 벌어지고, 길을 비스듬히 가로질러 끝난다(N297 H180·H225·H270, N296 H135).
const FLARE := -17.5
const WIDE_AT := -26.
const SOUTH_WIDE := 4.1
const END_NORTH := -28.9
const END_SOUTH := -31.5
# 유리 지붕은 천장 안쪽 끝(INNER)에서 세로 테만큼 올라앉는다. N297 H270·H045 사진의 점을 끝 박공 면에 되짚어 쟀다.
const INNER := 7.80
const RIM := 8.16
const CROWN := 8.60
# 천장의 휜 단면. 처마(0)에서 유리(1)까지의 가로 자리와 높이. 처마 쪽에서 가파르고 안쪽은 거의 눕는다.
const CURVE := [Vector2(0.00,6.950),Vector2(0.06,7.049),Vector2(0.13,7.157),Vector2(0.21,7.270),Vector2(0.30,7.383),Vector2(0.40,7.494),Vector2(0.51,7.596),Vector2(0.64,7.690),Vector2(0.80,7.766),Vector2(1,INNER)]
const UPSTAND := "76805f"
const CAP := "b5a98a"
# 북쪽 처마, 유리 북쪽 끝, 용마루, 유리 남쪽 끝, 남쪽 처마
const NORTH := -2.95
const GLASS_N := -1.1
const RIDGE := .6
const GLASS_S := 2.2
const SOUTH := 3.6
# 사진의 천장은 회색 골판이다. N297은 그늘진 갈색, N290은 옅은 회색으로 찍혀 그 가운데(N277)에 맞춘다.
# 천장 판은 때 없는 회색이다. N297 H090 의 누런 느낌은 천창과 등의 빛이 만든다(Bounce.gd 의 AGED, Look.gd 의 등).
const SOFFIT := "7#86837f"
const FRAME := "5f7a43"
const EDGE_TINT := "6c7365"
# 굵은 아치 뼈대와 형광등의 간격(m). N297 H045 사진에서 눈높이로 거리를 되짚어 쟀다.
const ARCH_STEP := 3.7
const LAMP_STEP := 5.5
const LAMP_LONG := 2.4
const CLERESTORY := "35424a"
# 남쪽 기둥 자리(길을 따라). 나머지는 HighStreet.gd와 StreetMouth.gd의 기둥을 잇는다.
const SOUTH_POSTS := [1.4,8.7,13.2,24.4,35.3,44.9,49.2,57.7,70.4,80.2,85.2]
const NORTH_POSTS := [32.0,40.4,50.0,60.7,70.7,76.8,84.6]
var feet := PackedVector3Array()
var straight: Transform3D

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	var x := Vector3(ALONG.x,0,ALONG.y)
	wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),Vector3(278.6,3.28,-78.0))
	# 한 덩어리에 닿는 조명 수를 줄이고 안 보이는 칸을 그리지 않도록 나눈다.
	straight = wall
	for k in PARTS.size()-1:
		turn_at(PARTS[k])
		section(PARTS[k]-.06,PARTS[k+1])
	turn_at(WEST)
	mouth_roof()
	var frame := wall
	# 박공은 비스듬한 끝선 위에 세운다.
	var mid := (NORTH+SOUTH_WIDE)*.5
	wall = frame*Transform3D(Basis(Vector3.UP,-atan2(END_NORTH-END_SOUTH,SOUTH_WIDE-NORTH)),Vector3((END_NORTH+END_SOUTH)*.5,0,mid))*Transform3D(Basis.IDENTITY,Vector3(-WEST,0,-mid))
	west_gable()
	wall = frame
	crossing()
	stair_cover()
	side_glass()
	lane_cover()
	lights()
	wall = straight
	east_mouth()
	pendant()
	columns(height)

# 꺾이는 곳 서쪽이면 틀을 북쪽으로 조금 돌린다.
func turn_at(a: float) -> void:
	wall = straight
	if a<BEND-.1:
		wall = straight*Transform3D(Basis.IDENTITY,Vector3(BEND,0,0))*Transform3D(Basis(Vector3.UP,-atan(LEAN)),Vector3.ZERO)*Transform3D(Basis.IDENTITY,Vector3(-BEND,0,0))

func south_at(a: float) -> float:
	return lerpf(SOUTH,SOUTH_WIDE,clampf((a-FLARE)/(WIDE_AT-FLARE),0.,1.))

# 비스듬한 끝선 위에서 길 가로 z 에 해당하는 길 방향 자리
func end_at(z: float) -> float:
	return remap(z,NORTH,SOUTH_WIDE,END_NORTH,END_SOUTH)

# 볼록한 판 하나. ring 은 [길 방향, 높이, 길 가로]를 차례로 돈다.
func leaf(ring: Array,material: Material,title: String,up: bool,shadow := false) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,ring.size()-1):
		var tri := [ring[0],ring[i],ring[i+1]]
		var n: Vector3 = ((tri[2] as Vector3)-(tri[0] as Vector3)).cross((tri[1] as Vector3)-(tri[0] as Vector3)).normalized()
		if (n.y>0)!=up:
			tri.reverse()
			n = -n
		for q: Vector3 in tri:
			tool.set_normal(wall.basis*n)
			tool.set_uv(Vector2(q.x,q.z))
			tool.add_vertex(wall*q)
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# 상점가 지붕은 모두 칠한 쇠다. 색만 있는 부재에 쇠의 결을 준다(Finish.gd).
func part_material(tint: String) -> Material:
	var mat := super.part_material(tint)
	if mat is StandardMaterial3D and not mat.albedo_texture:
		mat.set_meta("part",0.)
	return mat

# 서쪽 끝 토막의 지붕
func mouth_roof() -> void:
	var soffit := part_material(SOFFIT)
	var top := roof_skin(BESIDE,.7,Vector2.ONE,true)
	var solid := StandardMaterial3D.new()
	solid.cull_mode = BaseMaterial3D.CULL_DISABLED
	var inside := sky_pane()
	var outside := roof_skin(MIDDLE,.55)
	for side: float in [-1.,1.]:
		var inner := GLASS_N if side<0 else GLASS_S
		for i in CURVE.size()-1:
			var p: Vector2 = CURVE[i]
			var r: Vector2 = CURVE[i+1]
			var cuts := [FLARE,END_NORTH] if side<0 else [FLARE,WIDE_AT,END_SOUTH]
			for k in cuts.size()-1:
				var last: bool = k==cuts.size()-2
				var ring := func(lift: float) -> Array:
					var out := []
					for c: Array in [[r,k],[p,k],[p,k+1],[r,k+1]]:
						var to: Vector2 = c[0]
						var a: float = cuts[c[1]]
						var z := lerpf(NORTH if side<0 else south_at(a),inner,to.x)
						if last and c[1]==k+1:
							z = lerpf(NORTH if side<0 else SOUTH_WIDE,inner,to.x)
							a = end_at(z)
						out.append(Vector3(a,to.y+lift,z))
					return out
				leaf(ring.call(-.02),soffit,"ArcadeMouthSoffit",false)
				leaf(ring.call(.07),top,"ArcadeMouthTop",true)
				leaf(ring.call(.07),solid,"ArcadeMouthShade",true,true)
		# 천장 끝에 세운 테와 크림색 아랫단
		span(wall*Vector3(FLARE,(INNER+RIM)*.5,inner),wall*Vector3(end_at(inner),(INNER+RIM)*.5,inner),.045,RIM-INNER+.04,UPSTAND)
		span(wall*Vector3(FLARE,INNER-.02,inner+side*.02),wall*Vector3(end_at(inner),INNER-.02,inner+side*.01),.065,.030,CAP)
		span(wall*Vector3(FLARE,INNER-.02,inner+side*.055),wall*Vector3(end_at(inner),INNER-.02,inner+side*.055),.022,.022,"3b3a30")
	for side: float in [-1.,1.]:
		var edge := GLASS_N if side<0 else GLASS_S
		var ring := [Vector3(FLARE,CROWN+.02,RIDGE),Vector3(FLARE,RIM+.03,edge),Vector3(end_at(edge),RIM+.03,edge),Vector3(end_at(RIDGE),CROWN+.02,RIDGE)]
		leaf(ring,inside,"ArcadeGlass",false)
		leaf(ring,outside,"ArcadeGlassTop",true)
		leaf(ring,solid,"ArcadeGlassShade",true,true)
	# 처마 보와 물받이
	for line: Array in [[Vector3(FLARE,0,NORTH),Vector3(END_NORTH,0,NORTH),-1.],[Vector3(FLARE,0,SOUTH),Vector3(WIDE_AT,0,SOUTH_WIDE),1.],[Vector3(WIDE_AT,0,SOUTH_WIDE),Vector3(END_SOUTH,0,SOUTH_WIDE),1.]]:
		var a: Vector3 = line[0]
		var c: Vector3 = line[1]
		var out := Vector3(0,0,line[2])
		span(wall*(a+Vector3.UP*(EAVE-.03)),wall*(c+Vector3.UP*(EAVE-.03)),.14,.22,EDGE_TINT)
		span(wall*(a+Vector3.UP*(EAVE+.26)-out*.03),wall*(c+Vector3.UP*(EAVE+.26)-out*.03),.17,.46,EDGE_TINT)
		span(wall*(a+Vector3.UP*(EAVE+.32)-out*.09),wall*(c+Vector3.UP*(EAVE+.32)-out*.09),.05,.34,"6b745b")
		span(wall*(a+Vector3.UP*(EAVE-.10)+out*.21),wall*(c+Vector3.UP*(EAVE-.10)+out*.21),.34,.045,"5e675d")
		span(wall*(a+Vector3.UP*(EAVE-.03)+out*.38),wall*(c+Vector3.UP*(EAVE-.03)+out*.38),.035,.18,"6b7469")
	for z: float in [GLASS_N,GLASS_S]:
		span(wall*Vector3(FLARE,RIM,z),wall*Vector3(end_at(z),RIM,z),.08,.07,FRAME)
	span(wall*Vector3(FLARE,CROWN-.03,RIDGE),wall*Vector3(end_at(RIDGE),CROWN-.03,RIDGE),.17,.17,FRAME)
	for z: float in [(GLASS_N+RIDGE)*.5,(GLASS_S+RIDGE)*.5]:
		span(wall*Vector3(FLARE,(RIM+CROWN)*.5-.02,z),wall*Vector3(end_at(z),(RIM+CROWN)*.5-.02,z),.05,.05,FRAME)
	for i in 4:
		var a := WEST+(.4+(i*2-1)*ARCH_STEP*.5 if i else -1.85)
		if a>FLARE:
			continue
		if a>end_at(GLASS_N):
			bar(Vector3(a,RIM+.02,GLASS_N),Vector3(a,CROWN-.01,RIDGE),.035,"6f7f62")
		if a>end_at(RIDGE):
			bar(Vector3(a,CROWN-.01,RIDGE),Vector3(a,RIM+.02,GLASS_S),.035,"6f7f62")
	# 비스듬한 박공에 잘리는 마지막 살(N297 H270)
	bar(Vector3(-29.72,CROWN-.03,RIDGE),Vector3(-29.72,lerpf(CROWN,RIM,.51)-.03,-.27),.075,FRAME)
	joints(WEST-3.,FLARE)
	battens(END_NORTH,FLARE)
	span(wall*Vector3(FLARE,CROWN-.10,RIDGE+.115),wall*Vector3(end_at(RIDGE),CROWN-.10,RIDGE+.115),.05,.075,"cfcbb6")
	for k in 3:
		arch(WEST+.4+k*ARCH_STEP)
	# 레일과 전선은 처마가 벌어지는 만큼 토막토막 따라간다.
	const CUTS := [-28.8,-26.,-23.9,-21.8,-19.7,FLARE]
	for i in CUTS.size()-1:
		fittings(CUTS[i],CUTS[i+1])
	close("ArcadeRoof%d_" % roundi(WEST))
	clerestory(WEST,FLARE,[-1.])
	tubes_of_light(WEST,FLARE-WEST)

## 이 지붕 밑에 든 정도. 지붕 끝에서 2 m 에 걸쳐 0 에서 1 이 된다.
func within(p: Vector3) -> float:
	var q := straight.affine_inverse()*p
	if q.x<BEND:
		var bent := Vector3(q.x-BEND,q.y,q.z).rotated(Vector3.UP,atan(LEAN))
		q = Vector3(bent.x+BEND,bent.y,bent.z)
	if q.y<0. or q.y>CROWN:
		return 0.
	var edge := minf(minf(q.x-end_at(q.z),EAST-q.x),minf(q.z-NORTH,south_at(q.x)-q.z))
	return smoothstep(-1.,1.,edge)

## 언덕과 육교에서 내려다보이는 윗면. 가운데는 햇빛을 막는 하얀 골판이라 항공사진에서 희게 보이고,
## 양옆은 초록 유리로 건물 옥상까지 이어진다.
const MIDDLE := Color("d6d4c2")
const BESIDE := Color("4b6e55")
func roof_skin(tint: Color,dirt: float,size := Vector2.ONE,glass := false) -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/RoofTop.gdshader")
	skin.set_shader_parameter("grain",grain)
	skin.set_shader_parameter("tint",tint)
	skin.set_shader_parameter("dirt",dirt)
	skin.set_shader_parameter("glass",float(glass))
	skin.set_shader_parameter("size",size)
	return skin

# 양옆 굽은 판의 윗면을 토막마다 한 덩어리로 덮는다.
func upper(west: float,east: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.,1.]:
		var eave := NORTH if side<0 else SOUTH
		var inner := GLASS_N if side<0 else GLASS_S
		for i in CURVE.size()-1:
			var ring := []
			for c: Array in [[CURVE[i],west],[CURVE[i],east],[CURVE[i+1],east],[CURVE[i+1],west]]:
				ring.append(Vector3(c[1],c[0].y+.125,lerpf(eave,inner,c[0].x)))
			for t: Array in [[0,1,2],[0,2,3]]:
				var tri := [ring[t[0]],ring[t[1]],ring[t[2]]]
				var n: Vector3 = ((tri[2] as Vector3)-(tri[0] as Vector3)).cross((tri[1] as Vector3)-(tri[0] as Vector3)).normalized()
				if n.y<0.:
					tri.reverse()
					n = -n
				for q: Vector3 in tri:
					tool.set_normal(wall.basis*n)
					tool.set_uv(Vector2(q.x,q.z))
					tool.add_vertex(wall*q)
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "ArcadeUpper"
	node.mesh = tool.commit()
	node.material_override = roof_skin(BESIDE,.7,Vector2.ONE,true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# 유리를 누르는 쫄대. 네 칸마다 굵은 이음이 지붕을 가로지른다.
func battens(west: float,east: float) -> void:
	for k in range(ceili((west-WEST-.4)/ARCH_STEP*2.),ceili((east-WEST-.4)/ARCH_STEP*2.)):
		var at := WEST+.4+k*ARCH_STEP*.5
		var thick := posmod(k,8)==0
		var wide := .16 if thick else .055
		var tint := "6d6854" if thick else "8f8a70"
		if at<=end_at(GLASS_N)+.1 or at<=end_at(GLASS_S)+.1:
			continue
		span(wall*Vector3(at,RIM+.05,GLASS_N),wall*Vector3(at,CROWN+.04,RIDGE),wide,.035,tint)
		span(wall*Vector3(at,CROWN+.04,RIDGE),wall*Vector3(at,RIM+.05,GLASS_S),wide,.035,tint)
	for z: float in [GLASS_N,GLASS_S]:
		b((west+east)*.5,RIM+.055,z,east-west,.03,.10,"b9b49c")
	b((west+east)*.5,CROWN+.055,RIDGE,east-west,.05,.24,"a9a488")

func section(west: float,east: float) -> void:
	var mid := (west+east)*.5
	var run := east-west
	for side: float in [-1.,1.]:
		var eave := NORTH if side<0 else SOUTH
		var inner := GLASS_N if side<0 else GLASS_S
		for i in CURVE.size()-1:
			var p := Vector2(lerpf(eave,inner,CURVE[i].x),CURVE[i].y)
			var r := Vector2(lerpf(eave,inner,CURVE[i+1].x),CURVE[i+1].y)
			if side<0:
				slab(mid,run,p,r,SOFFIT)
				slab(mid,run,p+Vector2(0,.08),r+Vector2(0,.08),"8b908f")
			else:
				slab(mid,run,r,p,SOFFIT)
				slab(mid,run,r+Vector2(0,.08),p+Vector2(0,.08),"8b908f")
		b(mid,(INNER+RIM)*.5,inner,run,RIM-INNER+.04,.045,UPSTAND)
		b(mid,INNER-.045,inner+side*.01,run,.030,.065,CAP)
		b(mid,INNER-.045,inner+side*.055,run,.022,.022,"3b3a30")
	# 등을 매단 레일과, 처마 밖으로 넓게 붙은 회록색 물받이(N290 H270, N295 H090)
	for k in 2:
		var side := -1. if k==0 else 1.
		var eave := NORTH if k==0 else SOUTH
		b(mid,EAVE-.10,eave+side*.21,run,.045,.34,"5e675d")
		b(mid,EAVE-.03,eave+side*.38,run,.18,.035,"6b7469")
	for z: float in [NORTH,SOUTH]:
		b(mid,EAVE+.18,z,run,.64,.15,EDGE_TINT)
		b(mid,EAVE+.32,z+(.09 if z<0. else -.09),run,.34,.05,"6b745b")
	for z: float in [GLASS_N,GLASS_S]:
		b(mid,RIM,z,run,.07,.08,FRAME)
	b(mid,CROWN-.07,RIDGE,run,.17,.17,FRAME)
	b(mid,CROWN-.10,RIDGE+.115,run,.075,.05,"cfcbb6")
	joints(west,east)
	upper(west,east)
	battens(west,east)
	for z: float in [(GLASS_N+RIDGE)*.5,(GLASS_S+RIDGE)*.5]:
		b(mid,(RIM+CROWN)*.5-.02,z,run,.05,.05,FRAME)
	# 유리 칸을 나누는 가는 살
	for k in range(ceili((west-WEST-.4)/ARCH_STEP*2.),ceili((east-WEST-.4)/ARCH_STEP*2.)):
		if posmod(k,2)==0:
			continue
		var at := WEST+.4+k*ARCH_STEP*.5
		bar(Vector3(at,RIM+.02,GLASS_N),Vector3(at,CROWN-.01,RIDGE),.035,"6f7f62")
		bar(Vector3(at,CROWN-.01,RIDGE),Vector3(at,RIM+.02,GLASS_S),.035,"6f7f62")
	for k in range(ceili((west-WEST-.4)/ARCH_STEP),ceili((east-WEST-.4)/ARCH_STEP)):
		arch(WEST+.4+k*ARCH_STEP)
	fittings(west,east)
	close("ArcadeRoof%d_" % roundi(west))
	clerestory(west,east)
	panes(mid,run)
	tubes_of_light(west,run)

# 유리 밑을 활처럼 지나는 굵은 뼈대. 얇은 배판 위아래에 넓은 날개를 붙인 ㅍ자를 눕힌 쇠다.
func arch(at: float) -> void:
	const COUNT := 14
	var last := []
	for i in COUNT+1:
		var u := 2.*i/COUNT-1.
		var z := (GLASS_N+GLASS_S)*.5+u*(GLASS_S-GLASS_N)*.5
		var y := lerpf(CROWN-.14,RIM-.02,(sqrt(u*u+.05)-.2236)/.8011)
		var now := [Vector3(at,y,z),Vector3(at,y-.135,z),Vector3(at,y-.27,z)]
		if last:
			span(wall*(last[0] as Vector3),wall*(now[0] as Vector3),.18,.022,FRAME)
			span(wall*(last[1] as Vector3),wall*(now[1] as Vector3),.026,.26,FRAME)
			span(wall*(last[2] as Vector3),wall*(now[2] as Vector3),.18,.022,FRAME)
		last = now
	# 처마 쪽 받침판과 볼트
	for side: float in [-1.,1.]:
		var z := GLASS_N if side<0 else GLASS_S
		b(at,RIM-.16,z-side*.032,.24,.30,.016,FRAME)
		for p: Vector2 in [Vector2(-.08,-.05),Vector2(.08,-.05),Vector2(-.08,-.21),Vector2(.08,-.21)]:
			b(at+p.x,RIM+p.y-.03,z-side*.046,.026,.026,.018,"3c4a30")

# 천장 경사면 위의 점. t 는 처마(0)에서 유리(1)까지, down 은 면에서 아래로 띄운 거리다.
func under(at: float,side: float,t: float,down: float) -> Vector3:
	var eave := NORTH if side<0 else south_at(at)
	var inner := GLASS_N if side<0 else GLASS_S
	var i := 0
	while i<CURVE.size()-2 and t>CURVE[i+1].x:
		i += 1
	var y := remap(t,CURVE[i].x,CURVE[i+1].x,CURVE[i].y,CURVE[i+1].y)
	var turn := tilt(side,t)
	return Vector3(at,y-cos(turn)*(.03+down),lerpf(eave,inner,t)+sin(-turn)*(.03+down))

# 천장 그 자리의 기울기. 길 방향 축으로 돌리는 각이다.
func tilt(side: float,t: float) -> float:
	var i := 0
	while i<CURVE.size()-2 and t>CURVE[i+1].x:
		i += 1
	var run := (GLASS_N-NORTH) if side<0 else (SOUTH-GLASS_S)
	var steep := atan2(CURVE[i+1].y-CURVE[i].y,run*(CURVE[i+1].x-CURVE[i].x))
	return -steep if side<0 else steep

# 유리 칸 가운데에서 살이 만나는 둥근 이음쇠, 용마루 띠의 못, 아치 어깨의 받침
func joints(west: float,east: float) -> void:
	for k in range(ceili((west-WEST-.4)/ARCH_STEP*2.),ceili((east-WEST-.4)/ARCH_STEP*2.)):
		var at := WEST+.4+k*ARCH_STEP*.5
		for z: float in [(GLASS_N+RIDGE)*.5,(GLASS_S+RIDGE)*.5]:
			b(at,(RIM+CROWN)*.5-.055,z,.10,.035,.10,"4c6638")
			b(at,(RIM+CROWN)*.5-.080,z,.045,.03,.045,"3a4e2c")
		b(at,CROWN-.165,RIDGE,.26 if posmod(k,2) else .34,.016,.21,"4f6a3a")
	for k in range(ceili((west-WEST)/.62),ceili((east-WEST)/.62)):
		b(WEST+k*.62,CROWN-.10,RIDGE+.142,.022,.022,.010,"8d8a78")

# 올려다보면 바로 보이는 것들: 판을 누르는 쫄대와 나사, 등을 단 긴 레일, 전선관과 늘어진 전선, 물받이 걸이
func fittings(west: float,east: float) -> void:
	var mid := (west+east)*.5
	for side: float in [-1.,1.]:
		var axes := wall.basis*Basis(Vector3.RIGHT,tilt(side,.55))
		piece(wall*under(mid,side,.012,.010),Vector3(east-west,.022,.05),"7d7568",wall.basis*Basis(Vector3.RIGHT,tilt(side,.012)))
		for k in range(ceili((west-WEST-1.3)/1.85),ceili((east-WEST-1.3)/1.85)):
			var at := WEST+1.3+k*1.85
			for i in CURVE.size()-1:
				var from: float = lerpf(CURVE[i].x,CURVE[i+1].x,.001)
				var to: float = lerpf(CURVE[i].x,CURVE[i+1].x,.999)
				span(wall*under(at,side,from,.006),wall*under(at,side,to,.006),.022,.008,"776e63")
			for i in 6:
				piece(wall*under(at,side,.08+i*.168,.014),Vector3(.016,.010,.016),"8a8272",wall.basis*Basis(Vector3.RIGHT,tilt(side,.08+i*.168)))
			b(at+.4,EAVE-.135,(NORTH if side<0 else south_at(at+.4))+side*.21,.028,.022,.39,"4a5349")
			b(at+.4,EAVE-.06,(NORTH if side<0 else south_at(at+.4))+side*.392,.028,.17,.014,"4a5349")
		# 등 뒤로 끊이지 않고 이어지는 레일(ㄷ자)과 전선관
		piece(wall*under(mid,side,.55,.022),Vector3(east-west,.030,.062),"776f60",axes)
		for edge: float in [-1.,1.]:
			piece(wall*under(mid,side,.55+edge*.0145,.040),Vector3(east-west,.022,.006),"817a6b",axes)
		if east<=FLARE+.1:
			# N297 사진의 어귀 천장에는 등 레일 하나뿐이다.
			continue
		piece(wall*under(mid,side,.70,.020),Vector3(east-west,.021,.021),"7b7363",axes)
		for k in range(ceili((west-WEST-.9)/2.6),ceili((east-WEST-.9)/2.6)):
			var at := WEST+.9+k*2.6
			piece(wall*under(at,side,.70,.021),Vector3(.030,.028,.062),"a59d8b",axes)
			if k%3==1:
				# 갈라지는 네모 함과 등으로 내려오는 줄
				piece(wall*under(at+.5,side,.70,.035),Vector3(.13,.062,.13),"958d7c",axes)
				span(wall*under(at+.5,side,.69,.030),wall*under(at+.5,side,.565,.030),.013,.013,"3a352c")
		# 처마 안쪽에 걸친 검은 전선 두 가닥. 걸이 사이에서 처진다.
		for line in 2:
			var t := .055+line*.022
			for k in range(ceili((west-WEST)/3.7),ceili((east-WEST)/3.7)):
				var at := WEST+k*3.7
				var end := minf(at+3.7,EAST)
				var sag := .07+.05*fposmod(sin(k*12.99+line*4.1+side)*437.5,1.)
				for i in 8:
					var u := i/8.
					var v := (i+1)/8.
					span(wall*(under(lerpf(at,end,u),side,t,.03)+Vector3.DOWN*sag*4.*u*(1.-u)),wall*(under(lerpf(at,end,v),side,t,.03)+Vector3.DOWN*sag*4.*v*(1.-v)),.014,.014,"1d1c1a")
				piece(wall*under(at,side,t,.018),Vector3(.02,.036,.03),"6d675b",axes)

# 단면의 두 점(길 가로, 높이)을 잇는 긴 판
func slab(x: float,run: float,from: Vector2,to: Vector2,tint: String) -> void:
	var d := to-from
	var c := (from+to)*.5
	piece(wall*Vector3(x,c.y,c.x),Vector3(run,.06,d.length()),tint,wall.basis*Basis(Vector3.RIGHT,-atan2(d.y,d.x)))

# 처마와 가게 벽 사이로 하늘이 보이는 어두운 살 유리
func clerestory(west: float,east: float,sides := [-1.,1.]) -> void:
	var run := east-west
	for side: float in sides:
		var z := NORTH if side<0 else SOUTH
		var count := roundi(run/.9)
		for i in count+1:
			var at := lerpf(west,east,float(i)/count)
			bar(Vector3(at,EAVE+.05,z),Vector3(at,EAVE+.85,z+side*.36),.035,CLERESTORY)
		for t: float in [.5,1.]:
			b((west+east)*.5,EAVE+.05+.8*t,z+side*.36*t,run,.04,.04,CLERESTORY)
	var before := get_child_count()
	close("ArcadeSash%d_" % roundi(west))
	# 가는 살의 그림자가 가게 벽에 진한 줄로 지지 않게 한다.
	for i in range(before,get_child_count()):
		var mesh := get_child(i) as GeometryInstance3D
		if mesh:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# 세로 골판으로 막은 입구 박공과 바깥 간판(N297 서쪽, N272 남동쪽)
func roof_at(z: float,south := SOUTH) -> float:
	if z<GLASS_N: return curve_at(inverse_lerp(NORTH,GLASS_N,z))
	if z<RIDGE: return remap(z,GLASS_N,RIDGE,RIM,CROWN)
	if z<GLASS_S: return remap(z,RIDGE,GLASS_S,CROWN,RIM)
	return curve_at(inverse_lerp(south,GLASS_S,z))

func curve_at(t: float) -> float:
	t = clampf(t,0.,1.)
	for i in CURVE.size()-1:
		if t<=CURVE[i+1].x:
			return remap(t,CURVE[i].x,CURVE[i+1].x,CURVE[i].y,CURVE[i+1].y)
	return INNER

func mouth(at:=WEST,side:=-1.) -> void:
	var count := 40
	var step := (SOUTH-NORTH)/count
	for i in count:
		var z := NORTH+(i+.5)*step
		var top := roof_at(z)+.04
		b(at-side*(.0 if i%2 else .025),(EAVE+top)*.5,z,.04,top-EAVE,step,"b9bcaf" if i%2 else "aeb1a4")
	b(at,EAVE-.03,(NORTH+SOUTH)*.5,.14,.22,SOUTH-NORTH+.14,EDGE_TINT)
	b(at+side*.17,EAVE+.75,RIDGE,.14,1.12,6.3,"e2e1da")
	for y: float in [.17,1.33]:
		b(at+side*.17,EAVE+y,RIDGE,.17,.05,6.36,"8b928f")
	close("ArcadeMouth_")
	bold("汐 見 本 通 り",wall*Vector3(at+side*.25,EAVE+.75,RIDGE),.80,"33403f",facing(side),160.,5)

# 큰길에서 보이는 서쪽 입구. 지붕 폭을 다 덮는 완만한 박공에 흰 골판을 대고 글자를 바로 붙인다(N293·N296 H135).
func west_gable() -> void:
	# 사진처럼 낮고 넓게 보이도록 지붕보다 옆으로 내밀고, 뒤로 유리 지붕의 등이 조금 보이게 둔다.
	const SIDE := 7.62
	const PEAK := 9.02
	const COUNT := 128
	var from := NORTH-.55
	var to := SOUTH_WIDE+.60
	var step := (to-from)/COUNT
	for i in COUNT:
		var z := from+(i+.5)*step
		var top := lerpf(PEAK,SIDE,(RIDGE-z)/(RIDGE-from) if z<RIDGE else (z-RIDGE)/(to-RIDGE))
		# 양 끝은 아래가 안으로 접힌 사다리꼴이다(N296 H135).
		var foot := EAVE+maxf(0.,.42-minf(z-from,to-z))*1.9
		b(WEST-(.10 if (i>>1)%2 else .12),(foot+top)*.5,z,.05,top-foot,step,"d3d5d2" if (i>>1)%2 else "dcdedb")
	for end: float in [from,to]:
		bar(Vector3(WEST-.10,SIDE,end),Vector3(WEST-.10,PEAK,RIDGE),.13,"c3c7c4")
		var inner := end+signf(RIDGE-end)*.42
		bar(Vector3(WEST-.10,EAVE,inner),Vector3(WEST-.10,EAVE+.80,end),.09,"c3c7c4")
		b(WEST-.10,(EAVE+.80+SIDE)*.5,end,.09,SIDE-EAVE-.80,.09,"c3c7c4")
	b(WEST-.10,EAVE-.04,(from+to)*.5,.20,.20,to-from-.80,"3f5a45")
	# 박공 뒤로 접혀 지붕에 닿는 양옆 막음판
	for end: float in [from,to]:
		b(WEST+.22,EAVE+.91,end,.62,.22,.05,"b6bab6")
	# 완만한 박공 위로 휘어 오른 유리 지붕의 끝을 안쪽에서 막는다(N297 H225·H270).
	const FINE := 224
	var stretch := Vector2(SOUTH_WIDE-NORTH,END_NORTH-END_SOUTH).length()/(SOUTH_WIDE-NORTH)
	var mid := (NORTH+SOUTH_WIDE)*.5
	for i in FINE:
		# 끝선이 비스듬해 가로가 그만큼 길다.
		var u := (i+.5)/FINE
		var z := lerpf(NORTH,SOUTH_WIDE,u)
		var top := roof_at(z,SOUTH_WIDE)+.03
		var out := mid+(z-mid)*stretch
		var step_wide := (SOUTH_WIDE-NORTH)*stretch/FINE
		var low := minf(top,INNER+.02)
		b(WEST-.03-(0. if i%4 else .022),(EAVE+low)*.5,out,.04,maxf(low-EAVE,.02),step_wide,"7d7d75" if i%4 else "4f4f4a")
		if top>INNER+.03:
			b(WEST-.075-(0. if (i+2)%4 else .012),(INNER+top)*.5,out,.03,top-INNER,step_wide,"8e8a79" if (i+2)%4 else "6b685b")
	# 천장과 만나는 곳의 붉은 갈색 몰딩, 유리와 만나는 곳의 검은 틈막이
	for side: float in [-1.,1.]:
		var eave := NORTH if side<0 else SOUTH_WIDE
		var inner := GLASS_N if side<0 else GLASS_S
		for i in CURVE.size()-1:
			var za := lerpf(eave,inner,CURVE[i].x)
			var zc := lerpf(eave,inner,CURVE[i+1].x)
			bar(Vector3(WEST+.012,CURVE[i].y-.05,mid+(za-mid)*stretch),Vector3(WEST+.012,CURVE[i+1].y-.05,mid+(zc-mid)*stretch),.042,"6b625a")
		bar(Vector3(WEST-.03,RIM-.03,mid+(inner-mid)*stretch),Vector3(WEST-.03,CROWN-.03,mid+(RIDGE-mid)*stretch),.06,"22241f")
		bar(Vector3(WEST+.0,RIM-.08,mid+(inner-mid)*stretch),Vector3(WEST+.0,CROWN-.08,mid+(RIDGE-mid)*stretch),.025,"8f8a76")
	# 안에서 보이는 아랫단은 바깥의 초록 보를 감싼 회색 판이다.
	b(WEST+.035,EAVE-.03,mid,.05,.26,(SOUTH_WIDE-NORTH)*stretch,"85847d")
	b(WEST-.07,EAVE-.155,mid,.26,.03,(SOUTH_WIDE-NORTH)*stretch,"7d7c75")
	close("ArcadeMouth_")
	thick_words("汐見本通り",Vector3(WEST-.185,EAVE+.98,RIDGE+.10),1.12,"262c33")
	sign_lamps(from,to,SIDE,PEAK)

# 판에서 한 뼘 두께로 도드라진 간판 글자. 옆면까지 칠한 쇠다(사용자 사진).
func thick_words(words: String,at: Vector3,metres: float,tint: String) -> void:
	bold(words,wall*at,metres,tint,facing(-1.),160.,9)
	var flat := get_child(get_child_count()-1) as Label3D
	var shape := TextMesh.new()
	shape.text = words
	shape.font = flat.font
	shape.font_size = 96
	shape.pixel_size = flat.pixel_size*flat.font_size/96.
	shape.depth = .11
	shape.curve_step = 1.5
	var mat := part_material(tint)
	shape.material = mat
	var node := MeshInstance3D.new()
	node.name = "ArcadeSignLetters"
	node.mesh = shape
	node.transform = flat.transform
	node.visibility_range_end = 160.
	remove_child(flat)
	flat.queue_free()
	add_child(node)

# 간판 윗선에서 길 쪽으로 내민 가는 막대 끝의 흰 등. 밤에 켜져 글자판을 비춘다. 넷 가운데 둘은 어귀 길 사진에 보이고 나머지는 맞짝으로 두었다.
func sign_lamps(from: float,to: float,low: float,high: float) -> void:
	const ARM := 1.15
	var spots := PackedVector4Array()
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/SignWash.gdshader")
	glass.set_shader_parameter("lens",1.)
	glass.set_shader_parameter("power",2.2)
	for z: float in [RIDGE-3.7,RIDGE-1.25,RIDGE+1.25,RIDGE+3.7]:
		var top := lerpf(high,low,(RIDGE-z)/(RIDGE-from) if z<RIDGE else (z-RIDGE)/(to-RIDGE))+.02
		var root := Vector3(WEST-.10,top,z)
		var tip := root+Vector3(-ARM,.10,0)
		bar(root,tip,.034,"d6d5cd")
		bar(root+Vector3(0,.26,0),root+Vector3(-ARM*.55,.05,0),.014,"b9bab4")
		b(root.x,root.y+.12,root.z,.07,.32,.07,"b9bab4")
		# 등갓은 간판 가운데를 돌아본다. 뒤쪽 원통, 목, 넓은 갓, 유리 차례다.
		var aim := (Vector3(WEST-.12,EAVE+.95,z)-tip).normalized()
		var turn := wall.basis.orthonormalized()*Basis.looking_at(aim,Vector3.BACK)*Basis(Vector3.RIGHT,PI*.5)
		for part: Array in [[-.10,.050,.16,"d9d8d0"],[.01,.062,.06,"4a4d4c"],[.07,.082,.08,"e0dfd8"],[.13,.112,.05,"e6e5de"]]:
			var shell := CylinderMesh.new()
			shell.top_radius = part[1]
			shell.bottom_radius = part[1]
			shell.height = part[2]
			shell.radial_segments = 20
			shell.material = part_material(part[3])
			var node := MeshInstance3D.new()
			node.mesh = shell
			node.transform = Transform3D(turn,wall*(tip+aim*(part[0] as float)))
			node.visibility_range_end = 60.
			add_child(node)
		for lit in 2:
			var face := CylinderMesh.new()
			face.top_radius = .102-.004*lit
			face.bottom_radius = face.top_radius
			face.height = .012
			face.radial_segments = 20
			face.material = glass if lit else part_material("f2f1ea")
			var node := MeshInstance3D.new()
			node.mesh = face
			node.transform = Transform3D(turn,wall*(tip+aim*(.158+.010*lit)))
			node.visibility_range_end = 120.
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
		spots.append(Vector4(z,top+.02,ARM,0))
	close("ArcadeSignArm_")
	var wash := SurfaceTool.new()
	wash.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := [Vector2(from+.42,EAVE),Vector2(from,EAVE+.80),Vector2(from,low),Vector2(RIDGE,high),Vector2(to,low),Vector2(to,EAVE+.80),Vector2(to-.42,EAVE)]
	for i in range(1,rim.size()-1):
		for k: int in [0,i+1,i]:
			wash.set_uv(rim[k])
			wash.add_vertex(wall*Vector3(WEST-.165,rim[k].y,rim[k].x))
	var light := ShaderMaterial.new()
	light.shader = glass.shader
	light.render_priority = -1
	# 글자(Label3D)보다 먼저 그려 글자는 검게 남는다.
	light.set_shader_parameter("lamps",spots)
	light.set_shader_parameter("power",.30)
	var sheet_lit := MeshInstance3D.new()
	sheet_lit.name = "ArcadeSignLight"
	sheet_lit.mesh = wash.commit()
	sheet_lit.material_override = light
	sheet_lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet_lit)

# 지붕이 끝나는 동쪽 입구. 안에서도 잘린 단면 대신 테두리와 살이 보이게 마감한다.
func east_mouth() -> void:
	mouth(EAST,1.)
	for z: float in [-1.7,RIDGE,2.4]:
		b(EAST-.06,(EAVE+roof_at(z))*.5,z,.06,roof_at(z)-EAVE,.07,FRAME)
	b(EAST-.06,EAVE+.12,(NORTH+SOUTH)*.5,.07,.08,SOUTH-NORTH,FRAME)
	b(EAST-.06,INNER-.05,(GLASS_N+GLASS_S)*.5,.07,.08,GLASS_S-GLASS_N,FRAME)
	# 처마와 양쪽 가게 사이로 드러나던 틈
	for side: float in [-1.,1.]:
		var z := NORTH if side<0 else SOUTH
		b(EAST,EAVE+.42,z+side*.20,.05,.86,.40,CLERESTORY)
	close("ArcadeEastEnd_")

# 멀리서도 읽히도록 같은 색 테두리로 획을 굵게 한다.
func bold(words: String,at: Vector3,metres: float,tint: String,angle: float,limit: float,weight: int) -> void:
	letter(words,at,metres,tint,angle,limit)
	var label := get_child(get_child_count()-1) as Label3D
	label.outline_size = weight
	label.outline_modulate = Color(tint)

# 길을 따라 서쪽(-1)이나 동쪽(1)을 보는 글자의 방향
func facing(side: float) -> float:
	return atan2(wall.basis.x.x*side,wall.basis.x.z*side)

# 육교 앞 네거리 위의 가로 안내판. 가운데에 둥근 시계(N277 서쪽)
func crossing() -> void:
	# N297 과 N277 에서 함께 풀었다. 너비 5.1 m, 가운데 높이 5.2 m
	const X := -9.3
	const Y := 5.20
	const LONG := 2.05
	const BAR := 6.67
	for z: float in [-.85,2.15]:
		b(X,Y,z,.10,.70,LONG,"29334f")
		for side: float in [-1.,1.]:
			b(X,Y+.34*side,z,.12,.03,LONG,"d5d7d2")
		for end: float in [-1.,1.]:
			b(X,Y,z+end*LONG*.5,.12,.71,.03,"d5d7d2")
		for side: float in [-1.,1.]:
			for end: float in [-1.,1.]:
				for y: float in [-.27,.27]:
					b(X+side*.054,Y+y,z+end*(LONG*.5-.09),.012,.026,.026,"8d918e")
	for z: float in [-1.55,-.05,1.35,2.85]:
		b(X,(Y+.34+BAR)*.5,z,.03,BAR-Y-.34,.03,GREEN)
		# 매다는 쇠를 무는 집게
		b(X,BAR-.02,z,.085,.10,.07,"33493a")
		b(X,Y+.37,z,.14,.05,.08,"33493a")
	b(X,BAR,.65,.06,.06,6.9,GREEN)
	var tubes := {}
	var saved := wall
	var hub := saved*Vector3(X,Y,.65)
	wall = Transform3D.IDENTITY
	tube(tubes,hub,.52,.17,"4d5653",PI/2,0.)
	tube(tubes,hub,.46,.19,"efeee6",PI/2,0.)
	finish_tubes(tubes,28)
	wall = saved
	# tube는 북쪽을 향해 눕는다. 길 방향으로 돌린다.
	for side: float in [-1.,1.]:
		b(X+side*.11,Y+.155,.6,.025,.31,.025,"2c302f")
		bar(Vector3(X+side*.11,Y,.6),Vector3(X+side*.11,Y+.10,.6+side*.20),.03,"2c302f")
	close("ArcadeCrossing_")
	for side: float in [-1.,1.]:
		var x := X+side*.065
		bold("山手小径 入口",wall*Vector3(x,Y,-.85),.29,"f0efe6",facing(side),70.,9)
		bold("汐見本通り",wall*Vector3(x,Y,2.15),.33,"f0efe6",facing(side),70.,9)

# 천장에 매단 납작한 고리 장식(N265 동쪽, N233 동쪽)
func pendant() -> void:
	for x: float in [31.4,74.0]:
		hang_ring(x)

func hang_ring(X: float) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = .42
	ring.outer_radius = 1.05
	ring.rings = 40
	ring.ring_segments = 14
	ring.material = part_material("7f8481")
	var node := MeshInstance3D.new()
	node.name = "ArcadePendant"
	node.mesh = ring
	node.transform = Transform3D(Basis.from_scale(Vector3(1,.35,1)),wall*Vector3(X,7.6,RIDGE))
	add_child(node)
	for k in 4:
		var dir := Vector3(cos(k*PI/2),0,sin(k*PI/2))
		var high := roof_at(RIDGE+dir.z*.7)-7.65
		b(X+dir.x*.7,7.6+high*.5,RIDGE+dir.z*.7,.02,high,.02,"7d8783")
	close("ArcadePendant_")

# 육교 계단 앞을 덮는 물결 투명판과 갈색 뼈대(N290 북쪽). 환전집 처마 밑 높이에서 골목 안쪽으로 낮아진다.
# 길 쪽 끝은 환전집 앞면과 한 줄이고, 그 위를 허연 골판 벽이 막는다. 자리와 기울기는 N297 H045 와 N290 H315 에서 쟀다.
func stair_cover() -> void:
	const A := -15.2
	const Z := -8.7
	const NEAR := Vector2(-3.46,5.08)
	const FAR := Vector2(-7.2,4.05)
	const TOP := 6.42
	var brown := "352b26"
	var pale := "7d6a48"
	var run := Z-A
	# 골이 흐르는 쪽의 굵은 보 셋. 한쪽에 누런 각목이 덧붙어 있다.
	for t: float in [.0,.31,.66,1.]:
		var at := lerpf(A+.05,Z-.05,t)
		bar(Vector3(at,NEAR.y-.06,NEAR.x),Vector3(at,FAR.y-.06,FAR.x),.12,brown)
		if t>0. and t<1.:
			bar(Vector3(at+.10,NEAR.y+.005,NEAR.x),Vector3(at+.10,FAR.y+.005,FAR.x),.06,pale)
	for t: float in [.155,.48,.83]:
		var at := lerpf(A,Z,t)
		bar(Vector3(at,NEAR.y+.01,NEAR.x),Vector3(at,FAR.y+.01,FAR.x),.055,pale)
	for k in 6:
		var p := NEAR.lerp(FAR,k/5.)
		b((A+Z)*.5,p.y-.02,p.x,run,.065,.055,brown)
	# 칸마다 엇갈린 가는 쇠줄
	for pair: Array in [[0.,.31],[.31,.66],[.66,1.]]:
		for turned: bool in [false,true]:
			var a := lerpf(A+.05,Z-.05,pair[1] if turned else pair[0])
			var c := lerpf(A+.05,Z-.05,pair[0] if turned else pair[1])
			var p := NEAR.lerp(FAR,.04)
			var q := NEAR.lerp(FAR,.96)
			bar(Vector3(a,p.y-.10,p.x),Vector3(c,q.y-.10,q.x),.012,"1f1c1a")
	# 낮은 끝의 물받이와 앞끝 함석 띠
	b((A+Z)*.5,FAR.y-.05,FAR.x-.09,run+.1,.10,.11,"5b5148")
	close("StairCover_")
	var tin := ShaderMaterial.new()
	tin.shader = preload("res://shaders/RibRoof.gdshader")
	tin.set_shader_parameter("size",Vector2(run,NEAR.distance_to(FAR)))
	tin.set_shader_parameter("tint",Color("b4b9b4"))
	tin.set_shader_parameter("glow",.20)
	tin.set_shader_parameter("soot",.95)
	tin.set_shader_parameter("grain",grain)
	sheet(NEAR+Vector2(0,.06),FAR+Vector2(0,.06),(A+Z)*.5,run,tin,"StairCoverSheet",false)
	sheet(NEAR+Vector2(0,.06),FAR+Vector2(0,.06),(A+Z)*.5,run,tin,"StairCoverSheet",true)
	# 덮개 위로 아케이드 처마 밑까지 세워 막은 허연 골판과 녹슨 뼈대
	var wall_tin := ShaderMaterial.new()
	wall_tin.shader = preload("res://shaders/RibRoof.gdshader")
	wall_tin.set_shader_parameter("size",Vector2(Z-A,TOP-NEAR.y))
	wall_tin.set_shader_parameter("tint",Color("cfcdc0"))
	wall_tin.set_shader_parameter("glow",.16)
	wall_tin.set_shader_parameter("soot",.75)
	wall_tin.set_shader_parameter("grain",grain)
	for under: bool in [false,true]:
		sheet(Vector2(NEAR.x+.02,TOP),Vector2(NEAR.x,NEAR.y),(A+Z)*.5,Z-A,wall_tin,"StairCoverWall",under)
	for i in 6:
		var at := lerpf(A+.03,Z-.03,i/5.)
		bar(Vector3(at,TOP,NEAR.x+.05),Vector3(at,NEAR.y-.04,NEAR.x+.03),.075 if i==0 else .028,"5b3b2c" if i==0 else "8a6a50")
	# 가운데를 가로지르는 가는 관과 위아래 테
	b((A+Z)*.5,lerpf(NEAR.y,TOP,.52),NEAR.x+.055,Z-A,.022,.022,"5b3b2c")
	b((A+Z)*.5,TOP-.01,NEAR.x+.04,Z-A,.035,.04,"3f3a30")
	b((A+Z)*.5,NEAR.y-.02,NEAR.x+.03,Z-A,.09,.08,"3a2c25")
	# 처마와 골판 벽, 환전집 뿌연 유리 사이를 잇는 어두운 올리브빛 막이
	const LEFT := -19.2
	var lip := StandardMaterial3D.new()
	lip.albedo_color = Color("4c5138")
	lip.roughness = .85
	for under: bool in [false,true]:
		sheet(Vector2(NORTH-.12,EAVE+.05),Vector2(NEAR.x+.03,TOP-.01),(LEFT+Z)*.5,Z-LEFT,lip,"StairCoverLip",under)
	close("StairCoverWall_")

# 처마 끝에서 가게 지붕 위로 비스듬히 올라가는 뿌연 골판. 낮은 가게 위와 샛길 어귀로 하늘이 새지 않게 한다.
# 사진은 상점가 끝까지 이렇게 막혀 있고, 남쪽 나무 마당(30~45.2 m)만 트여 있다(N252 H180·H225).
func side_glass() -> void:
	const OUT := 3.0
	const LIFT := .95
	var saved := wall
	for run: Array in [[-1.,-8.7,5.],[-1.,5.,20.],[-1.,20.,34.],[-1.,34.,48.5],[-1.,48.5,61.],[-1.,61.,74.5],[-1.,74.5,EAST],
			[1.,-14.9,5.],[1.,5.,20.],[1.,20.,30.],[1.,45.2,61.],[1.,61.,74.5],[1.,74.5,EAST]]:
		var side: float = run[0]
		var a: float = run[1]
		var c: float = run[2]
		# 처마는 BEND 에서 꺾인다. 서쪽 토막은 꺾인 틀을 쓴다.
		turn_at(a)
		var near := Vector2((NORTH if side<0 else SOUTH)+side*.34,EAVE+.02)
		var far := near+Vector2(side*OUT,LIFT)
		var pane := ShaderMaterial.new()
		pane.shader = preload("res://shaders/RibRoof.gdshader")
		pane.set_shader_parameter("size",Vector2(c-a,near.distance_to(far)))
		pane.set_shader_parameter("tint",Color("b3cdbd"))
		pane.set_shader_parameter("grain",grain)
		for under: bool in [true,false]:
			# 위에서 보면 지붕 양옆의 초록 유리가 가게 옥상까지 그대로 이어진다.
			var skin := pane if under else roof_skin(BESIDE,.7,Vector2(c-a,near.distance_to(far)),true)
			sheet(near,far,(a+c)*.5,c-a,skin,"ArcadeSideGlass",under)
		var count := roundi((c-a)/.92)
		for i in count+1:
			var at := lerpf(a+.02,c-.02,float(i)/count)
			bar(Vector3(at,near.y-.035,near.x),Vector3(at,far.y-.035,far.x),.032,CLERESTORY)
		for t: float in [0.,.34,.68,1.]:
			var p := near.lerp(far,t)
			b((a+c)*.5,p.y-.06,p.x,c-a,.05,.045,CLERESTORY)
		close("ArcadeSideSash%d_" % roundi(a))
	wall = saved

# 음반 가게와 널벽집 사이 샛길 어귀를 덮은 누런 골판과 녹슨 철골(N297 H135, N290 H180·H225).
# 낮은 끝은 RearWalls.gd 의 세워 둔 골판에 닿는다.
func lane_cover() -> void:
	const A := -18.75
	const Z := -14.85
	const NEAR := Vector2(SOUTH+.30,6.58)
	const FAR := Vector2(6.05,5.70)
	var saved := wall
	turn_at(A)
	var rust := "4a3228"
	var tin := ShaderMaterial.new()
	tin.shader = preload("res://shaders/RibRoof.gdshader")
	tin.set_shader_parameter("size",Vector2(Z-A,NEAR.distance_to(FAR)))
	tin.set_shader_parameter("tint",Color("cdc3a0"))
	tin.set_shader_parameter("soot",.8)
	tin.set_shader_parameter("grain",grain)
	for under: bool in [true,false]:
		sheet(NEAR,FAR,(A+Z)*.5,Z-A,tin,"LaneCoverSheet",under)
	for i in 6:
		var at := lerpf(A+.05,Z-.05,i/5.)
		var thick := .085 if i%5==0 or i==3 else .045
		bar(Vector3(at,NEAR.y-.07,NEAR.x),Vector3(at,FAR.y-.07,FAR.x),thick,rust)
	for t: float in [.02,.34,.67,.98]:
		var p := NEAR.lerp(FAR,t)
		b((A+Z)*.5,p.y-.045,p.x,Z-A,.055,.05,rust)
	# 물이 모이는 낮은 끝의 물받이
	b((A+Z)*.5,FAR.y-.06,FAR.x+.06,Z-A,.10,.11,"5b5148")
	close("LaneCover_")
	wall = saved

func glass_material(tint: Color,glow: float) -> StandardMaterial3D:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = tint
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = .55
	if glow>0.:
		glass.emission_enabled = true
		glass.emission = Color(.84,.88,.87)
		glass.emission_energy_multiplier = glow
	return glass

# 두 점 사이 판 하나. under면 아래에서만, 아니면 위에서만 보인다.
func sheet(from: Vector2,to: Vector2,x: float,run: float,material: Material,title: String,under: bool) -> void:
	var d := to-from
	var c := (from+to)*.5
	var plane := PlaneMesh.new()
	plane.size = Vector2(run,d.length())
	plane.material = material
	var turn := Basis(Vector3.RIGHT,-atan2(d.y,d.x))
	if (turn.y.y>0)==under:
		turn = turn*Basis(Vector3.RIGHT,PI)
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = plane
	node.transform = Transform3D(wall.basis*turn,wall*Vector3(x,c.y,c.x))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	if under:
		return
	# 뿌연 유리는 직사광을 흩뜨린다. 반투명 재질은 그림자를 만들지 않으므로 그림자만 내는 판을 둔다.
	var shade := PlaneMesh.new()
	shade.size = plane.size
	var solid := StandardMaterial3D.new()
	solid.cull_mode = BaseMaterial3D.CULL_DISABLED
	shade.material = solid
	var veil := MeshInstance3D.new()
	veil.name = title+"Shade"
	veil.mesh = shade
	veil.transform = node.transform
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(veil)

func sky_pane() -> ShaderMaterial:
	var pane := HareLook.pane(grain)
	pane.set_shader_parameter("bend",BEND)
	pane.set_shader_parameter("lean",LEAN)
	return pane

func panes(x: float,run: float) -> void:
	var inside := sky_pane()
	var outside := roof_skin(MIDDLE,.55,Vector2(run,2.))
	for pair: Array in [[Vector2(GLASS_N,RIM+.03),Vector2(RIDGE,CROWN+.02)],[Vector2(RIDGE,CROWN+.02),Vector2(GLASS_S,RIM+.03)]]:
		sheet(pair[0],pair[1],x,run,inside,"ArcadeGlass",true)
		sheet(pair[0],pair[1],x,run,outside,"ArcadeGlassTop",false)

# 경사 천장 가운데 두 줄. 등은 1.2 m 길이로 끊어 단다.
# 이따금 깜빡이는 형광등의 차례(서쪽 끝부터)와 줄(-1 북쪽, 1 남쪽). 두 등 가운데 동쪽 것이다.
const TIRED_TUBE := Vector2i(6,1)

func tubes_of_light(west: float,run: float) -> void:
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("8a7a60")
	glow.emission_enabled = true
	glow.emission = Color("ffca84")
	# 화면에서 하얗게 타지 않고 전구 빛깔이 남는 밝기
	glow.emission_energy_multiplier = 4.
	var rod := CylinderMesh.new()
	rod.top_radius = .026
	rod.bottom_radius = .026
	rod.height = LAMP_LONG*.5-.05
	rod.radial_segments = 14
	rod.rings = 1
	rod.material = glow
	var spots: Array[Transform3D] = []
	var halos: Array[Transform3D] = []
	for k in range(ceili((west-WEST-2.2)/LAMP_STEP),ceili((west+run-WEST-2.2)/LAMP_STEP)):
		var at := WEST+2.2+k*LAMP_STEP
		for side: float in [-1.,1.]:
			var axes := wall.basis*Basis(Vector3.RIGHT,tilt(side,.55))
			# 흰 갓 하나에 등 두 개가 한 줄로 이어진다. 등 양 끝에 소켓이 있다.
			piece(wall*under(at,side,.55,.062),Vector3(LAMP_LONG+.06,.020,.105),"b9b2a0",axes)
			for edge: float in [-1.,1.]:
				piece(wall*under(at,side,.55+edge*.0185,.072),Vector3(LAMP_LONG+.06,.030,.006),"d9d4c6",axes)
			halos.append(wall*Transform3D(Basis(Vector3.RIGHT,tilt(side,.55)),under(at,side,.55,.028)))
			for part: float in [-1.,1.]:
				var x := at+part*LAMP_LONG*.25
				var place := Transform3D(wall.basis*Basis(Vector3.BACK,PI*.5),wall*under(x,side,.55,.102))
				if k==TIRED_TUBE.x and side==TIRED_TUBE.y and part>0.:
					HareLamps.tire_tube(self,rod,glow,place)
				else:
					spots.append(place)
				for end: float in [-1.,1.]:
					piece(wall*under(x+end*(LAMP_LONG*.25-.014),side,.55,.092),Vector3(.022,.058,.054),"e4e0d3",axes)
	close("ArcadeLamps%d_" % roundi(west))
	if spots.is_empty():
		return
	var rods := MultiMesh.new()
	rods.transform_format = MultiMesh.TRANSFORM_3D
	rods.mesh = rod
	rods.instance_count = spots.size()
	for i in spots.size():
		rods.set_instance_transform(i,spots[i])
	var node := MultiMeshInstance3D.new()
	node.name = "ArcadeTubes"
	node.multimesh = rods
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	# 등 둘레의 천장에 번지는 빛
	var leaf := PlaneMesh.new()
	leaf.size = Vector2(LAMP_LONG+1.4,1.5)
	leaf.subdivide_depth = 7
	leaf.flip_faces = true
	var warm := ShaderMaterial.new()
	warm.shader = preload("res://shaders/TubeHalo.gdshader")
	warm.set_shader_parameter("size",leaf.size)
	warm.set_shader_parameter("long",LAMP_LONG)
	leaf.material = warm
	var veil := MultiMesh.new()
	veil.transform_format = MultiMesh.TRANSFORM_3D
	veil.mesh = leaf
	veil.instance_count = halos.size()
	for i in halos.size():
		veil.set_instance_transform(i,halos[i])
	var haze := MultiMeshInstance3D.new()
	haze.name = "ArcadeHalo"
	haze.multimesh = veil
	haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(haze)

func lights() -> void:
	const COUNT := 13
	for i in COUNT:
		var lamp := OmniLight3D.new()
		var at := lerpf(WEST,EAST,(i+.5)/COUNT)
		turn_at(at)
		lamp.position = wall*Vector3(at,EAVE+.1,RIDGE)
		lamp.light_color = Color("ffe3bd")
		# 천창으로 드는 낮빛은 하늘빛 지도(SkyMap.gd)가 맡는다. 여기서는 형광등 몫만 비춘다.
		lamp.light_energy = 1.
		lamp.omni_attenuation = .7
		lamp.omni_range = 11.
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 45.
		lamp.distance_fade_length = 15.
		lamp.add_to_group("arcade_lamps")
		add_child(lamp)

# 찻집 어귀의 기둥만 굵은 관 하나다. 시멘트 밑동과 거리 이름판이 없고 가는 전선관이 붙어 있다(N269 H180).
func stout(tubes: Dictionary,foot: Vector3,high: float) -> void:
	var along := Vector3(ALONG.x,0,ALONG.y)
	tube(tubes,foot+Vector3.UP*high*.5,.19,high,"17433a")
	tube(tubes,foot+Vector3.UP*.02,.215,.04,"3a4a40")
	tube(tubes,foot+Vector3.UP*4.35,.197,.035,"17433a")
	tube(tubes,foot+along*.235+Vector3.UP*high*.5,.024,high,"17433a")
	for y: float in [1.1,2.6,4.3,5.6]:
		tube(tubes,foot+Vector3.UP*y,.194,.014,"2f5a48")
		piece(foot+along*.215+Vector3.UP*y,Vector3(.09,.022,.055),"2f5a48",Basis(Vector3.UP,atan2(-along.z,along.x)))
	# 전단을 붙였던 흰 테이프
	for y: float in [2.90,3.06]:
		tube(tubes,foot+Vector3.UP*y,.1925,.022,"c9cbc2")

func columns(height: Callable) -> void:
	var saved := wall
	var tubes := {}
	var spots := []
	for s: float in SOUTH_POSTS:
		# 찻집 어귀의 기둥은 흰 벽기둥보다 길 쪽에 선다(N269 H180).
		spots.append(Vector3(s,0,SOUTH-(.52 if is_equal_approx(s,8.7) else 0.)))
	for s: float in NORTH_POSTS:
		spots.append(Vector3(s,0,NORTH-.05))
	for spot: Vector3 in spots:
		var p := saved*spot
		var y := level(Vector2(p.x,p.z),height,{})
		if not is_finite(y):
			push_error("[town] 아케이드 기둥 자리의 바닥 높이 없음 "+str(p))
			continue
		p.y = y
		feet.append(p)
		var high := saved.origin.y+maxf(EAVE,roof_at(spot.z)-.04)-y
		if is_equal_approx(spot.x,8.7):
			stout(tubes,p,high)
		else:
			column(tubes,p,high,saved.basis.z*(-1. if spot.z>0 else 1.))
	wall = Transform3D.IDENTITY
	finish_tubes(tubes,12)
	close("ArcadePosts_")
	wall = saved
