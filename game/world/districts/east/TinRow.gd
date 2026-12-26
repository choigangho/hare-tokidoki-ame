extends "res://world/districts/east/TeaLane.gd"
## 찻집 북쪽에 붙은 두 층 함석집과 그 서쪽의 낮은 함석지붕 집. N081·N077·N073 사진에서 읽었다.
## 골함석은 그림이 아니라 물결진 장을 한 장씩 겹쳐 붙이고, 녹은 못 자리와 겹친 끝에서 흘러내린다.
## 문과 창, 관의 자리는 세 지점의 사진 방향을 서로 맞춰 쟀다(오차 5cm쯤). 카메라는 N073 (1.46, 1.21), N077 (8.94, 2.42).
## 함석집의 x는 북동 모서리에서 서쪽, z는 골목 쪽이다. 낮은 집은 처마가 꺾이는 모서리에서 잰다.
## 집 속과 뒤쪽 지붕 모양은 추정이다.
const DOOR_Y := 19.47
const TIN_LONG := 8.4
const RIDGE_Z := -2.0
const RIDGE_Y := 25.80
const PITCH := .42
const LOW_HOUSE_AT := Vector3(301.28,0,-188.14)
const ROW_LONG := 7.20
const ROW_EAVE := 21.22
# 비스듬한 헛간 벽이 함석집에 닿는 자리와 그 바깥 방향. 낮은 집의 모서리에서 잰다.
const SHED_AT := Vector3(-1.24,0,-1.42)
const SHED_OUT := Vector3(-.753,0,.658)
# 헛간 위 지붕은 따로 기운 한 장이다. 처마 두 끝에서 안쪽으로 오른다.
const SHED_TIP := Vector3(-1.95,21.43,-1.01)
const SHED_BROW := Vector3(.10,21.22,.35)
const SHED_RISE := .40
# 작은 골함석 한 물결
const FINE := .032
const ROW_PITCH := .38
const ROW_RIDGE := -3.9
const WOOD_DARK := "3f3026"
const WHITE_PAINT := "98a1a4"
const CREAM_PAINT := "9f927a"

func build_row(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 77
	gear = HareStreetProps.new()
	gear.name = "RowGear"
	add_child(gear)
	frame(NORTH_AT,NORTH_X)
	tin_walls()
	tin_roof_tiles()
	tin_details()
	close("TinHouse_")
	frame(LOW_HOUSE_AT,BACK_X)
	row_roof()
	row_front()
	row_utilities()
	row_plaster()
	row_goods()
	close("TinRow_")
	wall = Transform3D.IDENTITY
	finish_tubes(tubes,16)
	gear.finish()

func ribbed_skin(paint_hue: String,pitch := FINE,gloss := .5,metal := 0.,nails := 1.,soot := .4) -> ShaderMaterial:
	var key := ["wave",paint_hue,pitch,gloss,metal,nails,soot]
	if not skins.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/TinWave.gdshader")
		for item: Array in [["paint",Color(paint_hue)],["pitch",pitch],["amp",pitch*.14],["gloss",gloss],["metal",metal],["nails",nails],["grime",soot]]:
			mat.set_shader_parameter(item[0],item[1])
		skins[key] = mat
	return skins[key]

# 골이 작은 함석. 물결의 음영은 셰이더가 점마다 계산하고, 모형은 겹친 끝의 구불구불한 선과 두께를 만든다.
func ribbed(face: Transform3D,poly: PackedVector2Array,rows: Array,skin: ShaderMaterial,age: Callable,title: String,holes := [],pitch := FINE,amp := .0045) -> void:
	const PARTS := 6
	const LAP := .07
	var ribs := roundi(.64/pitch)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := Rect2(poly[0],Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(title)
	var step := pitch/PARTS
	var wide := pitch*ribs
	var flat := face.basis.z.normalized()
	var along := face.basis.x.normalized()
	tool.set_normal(flat)
	tool.set_tangent(Plane(along,1.))
	for s in ceili(box.size.x/wide):
		for r in rows.size():
			var shift := luck.randf_range(-.022,.022)
			var under: float = rows[r]-((LAP-shift) if r>0 else 0.)
			var over: float = rows[r+1] if r<rows.size()-1 else box.end.y
			var seed_of := luck.randf()
			var years := clampf(age.call(box.position.x+(s+.5)*wide,r)+luck.randf_range(-.05,.05),0.,1.)
			var puff := luck.randf_range(0.,.004)
			for k in ribs*PARTS:
				var x0 := box.position.x+s*wide+k*step
				var x1 := minf(x0+step,box.end.x)
				if x1<=x0+.0001:
					break
				var e0 := cross_poly(poly,clampf(x0,box.position.x+.0002,box.end.x-.0002))
				var e1 := cross_poly(poly,clampf(x1,box.position.x+.0002,box.end.x-.0002))
				if e0.x==INF or e1.x==INF:
					continue
				var parts := [[under,over]]
				var mid := (x0+x1)*.5
				for hole: Rect2 in holes:
					if mid<hole.position.x or mid>hole.end.x:
						continue
					var next := []
					for part: Array in parts:
						if hole.position.y>part[0]:
							next.append([part[0],minf(part[1],hole.position.y)])
						if hole.end.y<part[1]:
							next.append([maxf(part[0],hole.end.y),part[1]])
					parts = next
				for part: Array in parts:
					var y00 := maxf(part[0],e0.x)
					var y01 := maxf(minf(part[1],e0.y),y00)
					var y10 := maxf(part[0],e1.x)
					var y11 := maxf(minf(part[1],e1.y),y10)
					if y01<=y00 and y11<=y10:
						continue
					var q := [[x0,y00,0],[x1,y10,1],[x1,y11,1],[x0,y01,0]]
					for i: int in [0,2,1,0,3,2]:
						var x: float = q[i][0]
						var y: float = q[i][1]
						var t := clampf((over-y)/(over-under),0.,1.)
						tool.set_uv(Vector2(x,y))
						tool.set_uv2(Vector2(over-y,y-under))
						tool.set_color(Color(seed_of,years,float(k+int(q[i][2]))/(ribs*PARTS)))
						tool.add_vertex(face*Vector3(x,y,amp*(1.+cos(x/pitch*TAU))+(.011*t if r>0 else 0.)+puff))
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = skin
	add_child(node)

func flat_pane(x0: float,y0: float,x1: float,y1: float,z: float,tint: String,rough := .08) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = rough
	mat.metallic_specular = .8
	mat.set_meta("part",4.)
	sheet(turned([[[Vector3(x0,y0,z),Vector3(x1,y0,z),Vector3(x1,y1,z),Vector3(x0,y1,z)],[Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]]]),mat,"RowPane")

# 벽에 파묻힌 알루미늄 창. 유리는 테보다 안쪽에 있다.
func deep_window(x0: float,y0: float,x1: float,y1: float,tint := "b9beb8",glass := "46514f",leaves := 2) -> void:
	var w := x1-x0
	var h := y1-y0
	for x: float in [x0,x1]:
		b(x,(y0+y1)*.5,.012,.05,h+.05,.085,tint)
	for y: float in [y0,y1]:
		b((x0+x1)*.5,y,.012,w+.05,.05,.085,tint)
	flat_pane(x0,y0,x1,y1,-.030,glass)
	for i in leaves:
		var a := x0+w*i/leaves
		var c := x0+w*(i+1)/leaves
		var z := -.012+.014*(i%2)
		for x: float in [a+.022,c-.022]:
			b(x,(y0+y1)*.5,z,.038,h-.04,.022,tint)
		for y: float in [y0+.035,y1-.035]:
			b((a+c)*.5,y,z,c-a,.036,.022,tint)

# --- 두 층 함석집 ---------------------------------------------------------------

func tin_walls() -> void:
	# 속을 막는 어두운 몸체. 창 안이 비쳐도 바깥이 보이지 않는다.
	prism([at(.10,-.10),at(TIN_LONG-.10,-.10),at(TIN_LONG-.10,-3.25),at(.25,-4.30)],18.2,24.55,"2b2622")
	var y := DOOR_Y
	var openings := [Rect2(5.16,y-.3,.78,2.24),Rect2(5.18,y+1.95,.80,.53),Rect2(6.17,y+1.95,.76,.53),Rect2(5.98,y+1.40,.95,.52),Rect2(1.92,y+1.14,2.24,.55),
		Rect2(5.95,y+3.40,1.98,1.08),Rect2(1.09,y+3.33,1.94,1.12)]
	var white := ribbed_skin(WHITE_PAINT)
	var sunned := ribbed_skin(CREAM_PAINT,FINE,.55,0.,1.,.55)
	# 문 높이까지는 푸른 흰 칠이 남았고, 그 위는 누렇게 바랬다.
	ribbed(wall,box_poly(0,18.5,TIN_LONG,y+2.50),[18.5,y+1.46],white,func(x: float,r: int) -> float:
		if x<.3:
			return .80
		if r==0:
			return .52 if x>6.55 and x<7.1 else .34 if x>7.1 else .16 if x>3.4 else .26
		return .44 if x>3. and x<4.9 else .30,"TinNorth",openings)
	# 창 밑은 창턱에서 흐른 물로 삭았다.
	var upper := wall*Transform3D(Basis.IDENTITY,Vector3(0,0,.012))
	# 동쪽은 칠이 덜 바래 희끗하다.
	ribbed(upper*Transform3D(Basis.IDENTITY,Vector3(0,0,.003)),box_poly(0,y+2.44,3.12,25.05),[y+2.44,y+3.98],ribbed_skin("a5a59b",FINE,.5,0.,1.,.6),func(x: float,r: int) -> float: return .74 if x<.62 else .46-.10*r,"TinNorthEast",openings)
	ribbed(upper,box_poly(3.07,y+2.44,TIN_LONG,25.05),[y+2.44,y+3.98],sunned,func(x: float,r: int) -> float:
		if x<5.9:
			return .20
		return ([.50,.62,.80,.88,.9][clampi(int((x-5.9)/.6),0,4)] if r==0 else .45),"TinNorthHigh",openings)
	# 두 창 사이에 덧댄 붉은 장. 칠이 거의 벗겨졌다.
	ribbed(wall*Transform3D(Basis.IDENTITY,Vector3(0,0,.030)),box_poly(3.07,y+2.47,5.25,25.05),[y+2.47],sunned,func(x: float,_r: int) -> float: return .78 if x<4.4 else .90,"TinRustPanel")
	# 차양 밑의 덜 바랜 띠
	ribbed(wall*Transform3D(Basis.IDENTITY,Vector3(0,0,.024)),box_poly(4.55,y+2.40,TIN_LONG,y+2.98),[y+2.40],ribbed_skin("7f7e70"),func(_x: float,_r: int) -> float: return .10,"TinUnderHood")
	# 문짝 자리를 덮은 판. 위와 옆에 녹슨 쇠테를 둘렀다.
	var lid := wall*Transform3D(Basis.IDENTITY,Vector3(0,0,.022))
	ribbed(lid,box_poly(.30,y-.2,1.80,y+2.24),[y-.2,y+1.52],ribbed_skin("9ba4a8"),func(_x: float,r: int) -> float: return [.10,.06][r],"TinPatch")
	bar(Vector3(.22,y+2.25,.055),Vector3(1.84,y+2.25,.055),.045,"4a2d22")
	b(1.84,y+1.66,.055,.045,1.20,.045,"3d2c27")
	b(1.84,y+2.25,.058,.07,.07,.055,"b9b7ab")
	b(1.84,y+1.07,.062,.07,.06,.05,"3a2923")
	# 아래쪽에 덧댄 갈색 장과 짙게 삭은 장
	ribbed(wall*Transform3D(Basis.IDENTITY,Vector3(0,0,.034)),PackedVector2Array([Vector2(.02,y-.2),Vector2(1.09,y-.2),Vector2(1.09,y+1.10),Vector2(.02,y+1.20)]),[y-.2],ribbed_skin("75583c"),func(_x: float,_r: int) -> float: return .15,"TinBrownPatch")
	ribbed(lid,box_poly(2.84,y-.3,3.48,y+.93),[y-.3],ribbed_skin("8b7a66"),func(_x: float,_r: int) -> float: return .99,"TinDarkPatch")
	# 서쪽 박공. 볕을 받는 쪽이라 칠이 누렇게 바랬다. x는 북서 모서리에서 남쪽으로 잰다.
	var aged := ribbed_skin("b9b19c")
	var west := wall*Transform3D(Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT),Vector3(TIN_LONG,0,0))
	var high := func(x: float) -> float: return RIDGE_Y-PITCH*absf(x+RIDGE_Z)-.05
	ribbed(west,PackedVector2Array([Vector2(0,18.6),Vector2(3.35,18.6),Vector2(3.35,high.call(3.35)),Vector2(-RIDGE_Z,high.call(-RIDGE_Z)),Vector2(0,high.call(0.))]),[18.6,y+1.9,y+3.6],aged,
		func(x: float,r: int) -> float: return [.70,.86,.74,.92,.88,.84][clampi(int(x/.608),0,5)]-.07*(2-r),"TinWest")
	# 남쪽 반을 덮은 바랜 칸과 그 앞모서리의 짙은 녹판, 따로 걸린 처마
	var bump := west*Transform3D(Basis.IDENTITY,Vector3(0,0,.16))
	ribbed(bump,box_poly(1.62,18.6,3.36,y+4.86),[18.6,y+2.6],ribbed_skin("c3bba6"),func(x: float,_r: int) -> float: return .97 if x<2.2 else .50,"TinBump")
	var cheek := wall*Transform3D(Basis.IDENTITY,Vector3(0,0,-1.62))
	ribbed(cheek,box_poly(TIN_LONG-.02,18.6,TIN_LONG+.17,y+4.86),[18.6,y+2.6],aged,func(_x: float,_r: int) -> float: return .97,"TinCheek")
	piece(west*Vector3(2.56,y+4.93,.17),Vector3(2.10,.05,.42),"5b4a3a",west.basis*Basis(Vector3.RIGHT,.16))
	pipe_at([Vector3(TIN_LONG+.40,y+4.92,-1.46),Vector3(TIN_LONG+.40,y+4.84,-3.62)],.038,"a5917c")
	pipe_at([Vector3(TIN_LONG+.40,y+4.84,-3.54),Vector3(TIN_LONG+.40,y+4.66,-3.54),Vector3(TIN_LONG+.22,y+4.50,-3.44),Vector3(TIN_LONG+.22,21.9,-3.44)],.030,"a5917c")
	# 찻집 지붕 위로 드러나는 남쪽 벽
	var from := Vector3(.05,0,-4.42)
	var to := Vector3(TIN_LONG-.02,0,-3.36)
	var along := from.direction_to(to)
	var rear := wall*Transform3D(Basis(-along,Vector3.UP,(-along).cross(Vector3.UP)),to)
	var wide := from.distance_to(to)
	ribbed(rear,PackedVector2Array([Vector2(0,20.5),Vector2(wide,20.5),Vector2(wide,24.72),Vector2(0,25.15)]),[20.5,22.4,24.1],ribbed_skin("5f4433",FINE,.62),func(x: float,r: int) -> float: return .45+.2*sin(x*2.+r),"TinSouth")
	# 비탈길 쪽 벽. 찻집 벽과 같은 갈색 칠이다.
	frame(TEA_AT,TEA_X)
	ribbed(wall,PackedVector2Array([Vector2(2.98,18.),Vector2(7.52,18.),Vector2(7.52,24.96),Vector2(5.45,25.78),Vector2(2.98,24.75)]),[18.,20.3,22.1,23.9],ribbed_skin("5f4433",FINE,.62),
		func(x: float,r: int) -> float: return .22+.10*r+.12*sin(x*5.+r),"TinEast",[Rect2(4.42,22.34,1.26,.82)])
	deep_window(4.42,22.34,5.68,23.16)
	piece(wall*Vector3(5.05,23.36,.24),Vector3(1.75,.025,.50),"5a3f31",wall.basis*Basis(Vector3.RIGHT,.22))
	frame(NORTH_AT,NORTH_X)

func tin_roof_tiles() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ink := Color(.150,.158,.165)
	var x0 := -.45
	var x1 := TIN_LONG+.48
	var tilt := Vector2(1.,PITCH).normalized()
	var ridge := RIDGE_Y+.07
	pantiles(tool,wall*Vector3(x0,ridge,RIDGE_Z),wall.basis*Vector3.RIGHT,wall.basis*Vector3(0,-tilt.y,tilt.x),x1-x0,2.46/tilt.x,8,PackedVector2Array(),ink,.35)
	# 남쪽 비탈은 동쪽이 더 길다.
	var keep := PackedVector2Array([Vector2(-.1,-.1),Vector2(x1-x0+.1,-.1),Vector2(x1-x0+.1,1.72/tilt.x),Vector2(-.1,2.85/tilt.x)])
	pantiles(tool,wall*Vector3(x1,ridge,RIDGE_Z),wall.basis*Vector3.LEFT,wall.basis*Vector3(0,-tilt.y,-tilt.x),x1-x0,2.85/tilt.x,8,
		PackedVector2Array([Vector2(-.1,-.1),Vector2(-.1,1.72/tilt.x),Vector2(x1-x0+.1,2.85/tilt.x),Vector2(x1-x0+.1,-.1)]),ink,.35)
	tiled(tool,"TinRoofTiles",.62)
	((get_child(-1) as MeshInstance3D).material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	# 지붕 밑널과 박공 끝의 널. 남쪽 비탈은 동쪽으로 갈수록 길다.
	for side: float in [-1.,1.]:
		var long_east := 2.42 if side>0. else 2.80
		var long_west := 2.42 if side>0. else 1.70
		var corner := func(x: float,long: float,drop: float) -> Vector3: return Vector3(x,ridge-drop-PITCH*long,RIDGE_Z+side*long)
		var board := StandardMaterial3D.new()
		board.albedo_color = Color("3d3026")
		board.roughness = .9
		var under := [corner.call(x0,0.,.05),corner.call(x1,0.,.05),corner.call(x1,long_west,.05),corner.call(x0,long_east,.05)]
		var cells := [[under,[Vector2(0,0),Vector2(9,0),Vector2(9,2),Vector2(0,2)]]]
		sheet(cells if side>0. else turned(cells),board,"TinSoffit")
		for item: Array in [[x0+.03,long_east],[x1-.03,long_west]]:
			var a: Vector3 = corner.call(item[0],0.,.10)
			var c: Vector3 = corner.call(item[0],item[1],.10)
			var turn := wall.basis*Basis(Vector3.RIGHT,side*atan(PITCH))
			piece(wall*((a+c)*.5),Vector3(.035,.17,a.distance_to(c)+.03),WOOD_DARK,turn)
	bar(Vector3(x0,ridge-.10-PITCH*2.78,RIDGE_Z-2.78),Vector3(x1,ridge-.10-PITCH*1.68,RIDGE_Z-1.68),.05,WOOD_DARK)
	var count := 20
	for i in count+1:
		var x := lerpf(x0+.12,x1-.12,float(i)/count)
		bar(Vector3(x,ridge-.12-PITCH*1.85,RIDGE_Z+1.85),Vector3(x,ridge-.12-PITCH*2.38,RIDGE_Z+2.38),.045,WOOD_DARK)
	b((x0+x1)*.5,ridge-.10-PITCH*2.42,RIDGE_Z+2.42,x1-x0,.09,.03,WOOD_DARK)
	# 용마루: 얇은 기와를 세 겹 얹고 둥근 기와로 덮었다.
	for i in 3:
		b((x0+x1)*.5,ridge+.035+i*.038,RIDGE_Z,x1-x0+.02-.02*i,.032,.25-.03*i,["4b4f52","565a5c","45494c"][i])
	for i in 31:
		var x := lerpf(x0+.13,x1-.13,i/30.)
		tube(tubes,wall*Vector3(x,ridge+.150,RIDGE_Z),.072,.29,["4a4e51","53575a"][i%2],PI*.5+atan2(-NORTH_X.z,NORTH_X.x)*0.,0.)
		tubes[["4a4e51","53575a"][i%2]][-1] = wall*Transform3D(Basis(Vector3.BACK,PI*.5)*Basis.from_scale(Vector3(.072,.29,.072)),Vector3(x,ridge+.145,RIDGE_Z))
	# 처마 홈통. 대나무처럼 바랜 색이고 서쪽 끝에서 굽어 내려온다.
	var eave := ridge-PITCH*2.46-.10
	pipe_at([Vector3(x0-.02,eave,RIDGE_Z+2.53),Vector3(x1+.02,eave-.05,RIDGE_Z+2.53)],.048,"b9a88c")
	for i in 11:
		var x := lerpf(x0+.2,x1-.2,i/10.)
		bar(Vector3(x,eave+.02,RIDGE_Z+2.40),Vector3(x,eave-.055,RIDGE_Z+2.53),.012,"4a443c")

func tin_details() -> void:
	var y := DOOR_Y
	# 유리문. 위는 무늬유리, 아래는 푸른 잿빛 판이다.
	const FRAME := "m#8f9797"
	const FROST := "5c6765"
	const DOOR := 5.55
	flat_pane(5.17,y+.92,5.93,y+1.86,-.035,"3f5252",.22)
	for x: float in [5.185,5.915]:
		b(x,y+.95,.004,.045,1.96,.075,"m#959c9b")
	for x: float in [5.232,5.868]:
		b(x,y+.93,-.008,.050,1.84,.040,FRAME)
	for item: Array in [[.05,.11],[.91,.065],[1.35,.022],[1.845,.055]]:
		b(DOOR,y+item[0],-.008,.62,item[1],.040,FRAME)
	b(DOOR,y+1.905,.004,.78,.055,.085,"m#959c9b")
	b(DOOR,y+.48,-.020,.60,.80,.018,"m#62717a")
	b(DOOR,y-.03,.03,.80,.05,.13,"m#8b908d")
	# 돌림쇠와 자물쇠 판
	b(5.83,y+.93,.020,.036,.12,.010,"m#77797a")
	tube(tubes,wall*Vector3(5.83,y+.96,.045),.022,.045,"b7b4a8",0.,PI*.5)
	pipe_at([Vector3(5.83,y+.96,.062),Vector3(5.75,y+.955,.066)],.009,"c0bdb1")
	# 고창 두 칸. 칸마다 두 짝이다.
	for item: Array in [[5.18,5.98],[6.17,6.93]]:
		deep_window(item[0]+.02,y+1.98,item[1]-.02,y+2.45,"b3b3aa",FROST)
	b(6.075,y+2.21,.004,.15,.54,.05,"6b5a4a")
	# 문틀 옆의 짙은 기둥과 문 앞 두꺼비집
	b(5.115,y+.95,.010,.05,1.96,.06,"4c423a")
	b(5.985,y+.70,.012,.055,1.42,.06,"3b302a")
	b(5.02,y+.33,.055,.12,.62,.05,"m#596568")
	for k in 7:
		b(5.02,y+.08+k*.085,.082,.12,.012,.012,"m#47535a")
	b(5.02,y+1.94,.07,.06,.14,.05,"c9c3a6")
	# 살창 둘. 흰 나무 살이 벽 앞에 떠 있다.
	for item: Array in [[1.93,4.15,1.14,1.68,24,"adaea6",.024],[5.99,6.93,1.40,1.93,8,"b3b3aa",.034]]:
		var a: float = item[0]
		var c: float = item[1]
		var low: float = y+item[2]
		var top: float = y+item[3]
		deep_window(a,low,c,top,"8f928b","34443f",3 if c-a>1.5 else 2)
		for x: float in [a-.02,c+.02]:
			b(x,(low+top)*.5,.10,.040,top-low+.06,.040,item[5])
			b(x,low+.03,.055,.03,.04,.10,item[5])
		for t: float in [.09,.90]:
			b((a+c)*.5,lerpf(low,top,t),.085,c-a+.05,.045,.022,item[5])
		for i: int in item[4]:
			b(lerpf(a+.03,c-.03,float(i)/(item[4]-1)),(low+top)*.5+.005,.112,item[6],top-low+.05,.024,item[5])
	# 살창 위의 함석 갓과 밑 테
	piece(wall*Vector3(2.98,y+1.765,.11),Vector3(2.38,.014,.24),"m#66605d",wall.basis*Basis(Vector3.RIGHT,.16))
	b(2.98,y+1.735,.225,2.38,.035,.010,"m#5a5350")
	b(3.04,y+1.06,.05,2.30,.030,.10,"7f7d74")
	# 문 위의 긴 차양. 함석을 얹은 널이고 앞 끝에 짙은 나무를 댔다.
	piece(wall*Vector3(6.38,y+2.90,.18),Vector3(3.74,.018,.38),"5b4a40",wall.basis*Basis(Vector3.RIGHT,.30))
	piece(wall*Vector3(6.38,y+2.865,.18),Vector3(3.70,.030,.36),"3a2c24",wall.basis*Basis(Vector3.RIGHT,.30))
	b(6.38,y+2.80,.355,3.74,.085,.028,"3f2f27")
	b(6.38,y+2.965,.02,3.74,.05,.05,"4a382e")
	for x: float in [4.62,5.55,6.48,7.41,8.18]:
		bar(Vector3(x,y+2.86,.03),Vector3(x,y+2.77,.33),.040,"35281f")
	# 위층 창과 그 위의 짧은 처마. 큰 창에는 볕에 누렇게 뜬 막이 쳐져 있다.
	deep_window(5.97,y+3.42,7.91,y+4.46,"acafaa","77756a")
	deep_window(1.11,y+3.35,3.01,y+4.43,"bfc3bf","75868c")
	for item: Array in [[6.94,4.78,2.62],[2.06,4.74,2.36]]:
		var skin := ribbed_skin("6b5344",FINE,.7)
		var hood := wall*Transform3D(Basis(Vector3.RIGHT,-PI*.5+.42),Vector3(0,y+item[1],.02))
		ribbed(hood,box_poly(item[0]-item[2]*.5,-.36,item[0]+item[2]*.5,.0),[-.36],skin,func(_x: float,_r: int) -> float: return .7,"TinHood%d"%int(item[0]))
		for off: float in [-.45,0.,.45]:
			bar(Vector3(item[0]+off*item[2],y+item[1]-.28,.03),Vector3(item[0]+off*item[2],y+item[1]-.17,.31),.03,WOOD_DARK)
		b(item[0],y+item[1]-.16,.335,item[2],.06,.022,WOOD_DARK)
	# 물 내리는 흰 관. 벽을 따라 가다 문 옆 세로 관에 붙는다.
	const PIPE := "b9b5a3"
	var slope := func(x: float) -> float: return y+.90-.036*x
	pipe_at([Vector3(-.05,slope.call(0.),.13),Vector3(4.52,slope.call(4.52),.13)],.036,PIPE)
	pipe_at([Vector3(3.30,y+1.02,.02),Vector3(3.30,y+1.02,.13),Vector3(3.55,y+1.02,.13),Vector3(3.55,slope.call(3.55),.13)],.036,PIPE)
	pipe_at([Vector3(4.86,y+2.24,.02),Vector3(4.86,y+2.24,.12),Vector3(4.52,y+2.22,.12),Vector3(4.52,y+.20,.12),Vector3(4.66,y+.16,.10)],.038,PIPE)
	for spot: Array in [[1.2,true],[2.6,true],[3.72,true]]:
		tubes_ring(Vector3(spot[0],slope.call(spot[0]),.13),spot[1],.042,.065,PIPE)
	for h: float in [.42,1.30,2.05]:
		tubes_ring(Vector3(4.52,y+h,.12),false,.044,.06,PIPE)
	for x: float in [.7,1.7,2.7,4.1]:
		b(x,slope.call(x)-.03,.075,.020,.11,.12,"8a6a55")
	b(4.52,y+1.62,.07,.11,.022,.12,"7d776a")
	# 벽 밑에 덧대어 바른 시멘트 단. 골목보다 한 뼘 높고 앞이 닳아 둥글다.
	for i in 27:
		var x := .15+i*.30
		var base := lerpf(19.86,19.45,clampf(x/6.4,0.,1.))
		b(x,base+.012+.006*sin(x*5.),.215+.02*sin(x*1.9),.302,.13,.17+.03*sin(x*2.7),["w#6d6c67","w#66655f","w#71706a"][i%3])
	# 우편함
	rounded(4.26,y+1.13,.145,.25,.27,.15,.012,"8f3226",.5)
	piece(wall*Vector3(4.26,y+1.285,.155),Vector3(.29,.018,.21),"7b2a21",wall.basis*Basis(Vector3.RIGHT,.18))
	b(4.26,y+1.19,.222,.17,.028,.006,"241815")
	b(4.26,y+1.09,.222,.13,.09,.004,"d9d4c6")
	# 모서리의 전력 계량기. 동네 이름판은 넣지 않는다.
	gear.put("meter_box",wall*Transform3D(Basis.from_scale(Vector3(1.06,1.15,1.15)),Vector3(.17,y+2.12,.02)),"9aa1a9")
	pipe_at([Vector3(.117,y+2.50,.07),Vector3(.117,25.0,.06)],.014,"77766e")
	# 벽 밑의 시멘트 턱. 골목 바닥을 따라 서쪽으로 낮아진다.
	for i in 21:
		var x := .2+i*.4
		var base := lerpf(19.90,19.47,clampf(x/6.4,0.,1.))
		b(x,base-.62,.07,.402,1.22+.02*sin(x*7.),.14+.025*sin(x*3.1),["2#8c887c","2#827e72","2#959184"][i%3])
	# 굴뚝관 둘. 하나는 문 옆 벽에, 하나는 낮은 지붕을 뚫고 섰다.
	const FLUE := "96938b"
	pipe_at([Vector3(7.27,19.40,.16),Vector3(7.11,y+3.0,.48),Vector3(6.95,y+6.0,.80)],.050,FLUE)
	pipe_at([Vector3(8.95,19.40,1.18),Vector3(8.95,y+1.80,1.18)],.050,"b9b6ab")
	pipe_at([Vector3(8.95,y+1.78,1.18),Vector3(8.93,y+4.3,1.15),Vector3(8.88,y+5.75,1.12)],.052,FLUE)
	for item: Array in [[Vector3(6.95,y+6.08,.81),.080],[Vector3(8.88,y+5.85,1.12),.09]]:
		tube(tubes,wall*(item[0] as Vector3),item[1],.17,"7e6a58")
		tube(tubes,wall*((item[0] as Vector3)+Vector3.UP*.11),item[1]*1.25,.035,"6a5848")
	tubes_ring(Vector3(7.09,y+3.42,.525),false,.056,.07,"a98f76")
	for h: float in [3.0,4.4]:
		tubes_ring(Vector3(8.94,y+h,1.165),false,.058,.09,"a98f76")
	for x: float in [.5,1.6,2.8,4.0,5.2,6.2,7.2]:
		feet.append(wall*Vector3(x,19.7,.16))

# 관 이음의 굵은 고리
func tubes_ring(p: Vector3,flat_way: bool,r: float,long: float,tint: String) -> void:
	tube(tubes,wall*p,r,long,tint)
	if flat_way:
		tubes[tint][-1] = wall*Transform3D(Basis(Vector3.BACK,PI*.5)*Basis.from_scale(Vector3(r,long,r)),p)

# --- 낮은 함석지붕 집 -------------------------------------------------------------

# 헛간 지붕의 높이
func shed_y(p: Vector3) -> float:
	var way := Vector2(SHED_BROW.x-SHED_TIP.x,SHED_BROW.z-SHED_TIP.z)
	var long := way.length()
	way /= long
	var q := Vector2(p.x-SHED_TIP.x,p.z-SHED_TIP.z)
	return lerpf(SHED_TIP.y,SHED_BROW.y,q.dot(way)/long)+SHED_RISE*q.dot(Vector2(way.y,-way.x))

func row_y(z: float) -> float:
	return ROW_EAVE+ROW_PITCH*(.35-z)

# 앞쪽 비탈은 한 평면이고 동쪽 끝의 처마가 비스듬히 잘린다. 회갈색, 밝은 함석, 붉은 칠이 차례로 이어진다.
func row_roof() -> void:
	const GAP := .060
	var lean := sqrt(1.+ROW_PITCH*ROW_PITCH)
	var up := Vector3(0,ROW_PITCH,-1.).normalized()
	var face := wall*Transform3D(Basis(Vector3.RIGHT,up,Vector3.RIGHT.cross(up)),Vector3(0,ROW_EAVE,.35))
	var v := func(z: float) -> float: return (.35-z)*lean
	var top: float = v.call(ROW_RIDGE)
	var last := Vector2(.08,top)
	var parts := [[PackedVector2Array([Vector2(.08,0.),Vector2(1.93,0),Vector2(1.93,top),last]),ribbed_skin("57504e",GAP,.70,.0,.8,.35),.12,"RowBrown"],
		[PackedVector2Array([Vector2(1.93,-.03),Vector2(2.95,-.03),Vector2(2.95,top),Vector2(1.93,top)]),ribbed_skin("a5a5a3",GAP,.40,.45,.6,.35),.05,"RowBright"],
		[PackedVector2Array([Vector2(2.95,.02),Vector2(3.78,.02),Vector2(3.78,top),Vector2(2.95,top)]),ribbed_skin("453c3a",GAP,.66,.0,.6,.45),.34,"RowDark"],
		[PackedVector2Array([Vector2(3.78,.0),Vector2(ROW_LONG+.12,.0),Vector2(ROW_LONG+.12,top),Vector2(3.78,top)]),ribbed_skin("42251e",GAP,.66,.0,.6,.45),.12,"RowRed"]]
	for i in parts.size():
		var item: Array = parts[i]
		var old: float = item[2]
		var lifted := face*Transform3D(Basis.IDENTITY,Vector3(0,0,.004*(i%2)))
		(item[1] as ShaderMaterial).set_shader_parameter("old",.75)
		ribbed(lifted,item[0],[-.05,1.62,3.30],item[1],func(x: float,r: int) -> float: return clampf(old+.10*sin(x*3.7+r*2.),0.,1.),item[3],[],GAP,.0095)
	# 헛간 지붕. 골이 비스듬한 처마에 곧게 내려온다.
	var way := (SHED_BROW-SHED_TIP).normalized()
	var back := Vector3(.55,0,-.835)
	back = (back-way*back.dot(way)).normalized()
	back.y = 0.
	back = Vector3(back.x,shed_y(SHED_TIP+back)-SHED_TIP.y,back.z).normalized()
	back = (back-way*back.dot(way)).normalized()
	var lean_to := wall*Transform3D(Basis(way,back,way.cross(back)),SHED_TIP)
	var spread := func(x: float,z: float) -> Vector2:
		var p := Vector3(x,0,z)
		p.y = shed_y(p)
		return Vector2((p-SHED_TIP).dot(way),(p-SHED_TIP).dot(back))
	ribbed(lean_to,PackedVector2Array([spread.call(-1.95,-1.01),spread.call(.12,.35),spread.call(.12,-2.9),spread.call(-.30,-1.55),spread.call(-1.90,-1.80)]),[-.05],ribbed_skin("57504e",GAP,.70,.0,.8,.35),func(_x: float,_r: int) -> float: return .14,"ShedRoof",[],GAP,.0095)
	# 뒤 비탈
	var down := Vector3(0,-ROW_PITCH,-1.).normalized()
	var rear := wall*Transform3D(Basis(Vector3.LEFT,-down,Vector3.LEFT.cross(-down)),Vector3(0,row_y(ROW_RIDGE),ROW_RIDGE))
	ribbed(rear,box_poly(-ROW_LONG-.12,-3.6*lean,-.08,0.),[-3.6*lean,-1.9],ribbed_skin("564b46",GAP,.58,.12,.7,.45),func(x: float,_r: int) -> float: return .25+.2*sin(x*2.),"RowRear",[],GAP,.0095)
	# 접은 함석으로 덮은 용마루
	for i in 8:
		var x := .45+i*.83
		for side: float in [-1.,1.]:
			piece(wall*Vector3(x,row_y(ROW_RIDGE)+.045-.03,ROW_RIDGE+side*.085),Vector3(.86,.012,.20),["5c4a40","6e3a30","54443c"][i%3],wall.basis*Basis(Vector3.RIGHT,side*.36))
	# 처마 밑: 서까래, 도리, 처마 끝 널
	for i in 15:
		var x := .10+i*.46
		var z0 := .27
		bar(Vector3(x,row_y(z0)-.065,z0),Vector3(x,row_y(-.35)-.065,-.35),.055,"40352b")
	for i in 5:
		var t := (i+.4)/5.
		var a := SHED_AT.lerp(Vector3.ZERO,t)
		var out := SHED_OUT
		var p := a+out*.24
		var q := a-out*.3
		bar(Vector3(p.x,shed_y(p)-.050,p.z),Vector3(q.x,shed_y(q)-.050,q.z),.05,"40352b")
	bar(Vector3(-.05,ROW_EAVE-.045,.32),Vector3(ROW_LONG,ROW_EAVE-.045,.32),.035,"4a3e33")
	bar(SHED_TIP+Vector3(.05,-.035,-.03),SHED_BROW+Vector3(-.04,-.035,-.04),.040,"4a3e33")
	bar(SHED_TIP+Vector3(.17,-.05,-.27),SHED_BROW+Vector3(-.05,.0,-.28),.085,"33291f")
	bar(Vector3(-.02,ROW_EAVE-.20,.10),Vector3(ROW_LONG,ROW_EAVE-.20,.10),.09,"392f26")
	# 도리와 지붕 사이를 막은 널
	b(ROW_LONG*.5,ROW_EAVE-.075,.06,ROW_LONG,.31,.03,"4#33291f")
	# 짙은 홈통과 걸쇠, 모서리의 빗물받이
	gutter(Vector3(-.02,ROW_EAVE-.055,.41),Vector3(2.98,ROW_EAVE-.085,.41),.046,"313231")
	gutter(Vector3(3.3,ROW_EAVE-.065,.41),Vector3(ROW_LONG+.1,ROW_EAVE-.10,.41),.040,"6c716f")
	gutter(SHED_TIP+Vector3(-.10,-.035,.0),SHED_BROW+Vector3(-.13,-.055,.05),.042,"30383c")
	for i in 4:
		var t := .1+i*.27
		var hold := SHED_TIP.lerp(SHED_BROW,t)+Vector3(-.03,-.03,.03)
		var hug := [hold+Vector3(.06,.03,-.08)]
		for k in 9:
			hug.append(hold+Vector3(-.753,0,.658)*(-.055*cos(PI*k/8.))+Vector3.DOWN*.055*sin(PI*k/8.))
		pipe_at(hug,.0036,"8d918c")
	for i in 7:
		var x := .35+i*.42
		var hug := [Vector3(x,ROW_EAVE-.005,.30)]
		for k in 9:
			hug.append(Vector3(x,ROW_EAVE-.068-.058*sin(PI*k/8.),.41-.058*cos(PI*k/8.)))
		pipe_at(hug,.0036,"7b7f7b")
	rounded(-.06,ROW_EAVE-.19,.38,.17,.16,.14,.02,"343535",.5)
	pipe_at([Vector3(-.06,ROW_EAVE-.26,.38),Vector3(-.06,ROW_EAVE-.40,.38),Vector3(.03,ROW_EAVE-.50,.16),Vector3(.10,ROW_EAVE-.56,.08),Vector3(.10,19.45,.08)],.034,"7a7c78")
	# 굴뚝관이 뚫고 나온 자리의 그을린 테
	var hole := Vector3(.045,row_y(-.02)+.03,-.03)
	tube(tubes,wall*hole,.085,.05,"3a2c24",0.,0.)

# 반으로 가른 홈통. 안이 비어 위에서도 골이 보인다.
func gutter(a: Vector3,c: Vector3,r: float,tint: String) -> void:
	const N := 10
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var way := (c-a).normalized()
	var side := way.cross(Vector3.UP).normalized()
	var rise := side.cross(way)
	for i in N:
		var t0 := PI*i/N
		var t1 := PI*(i+1)/N
		for shell: Array in [[r,1.],[r-.004,-1.]]:
			var n0 := side*cos(t0)-rise*sin(t0)
			var n1 := side*cos(t1)-rise*sin(t1)
			var points := [a+n0*shell[0],c+n0*shell[0],c+n1*shell[0],a+n1*shell[0]]
			var normals := [n0,n0,n1,n1]
			for k: int in [0,1,2,0,2,3]:
				tool.set_normal(wall.basis*(normals[k] as Vector3)*float(shell[1]))
				tool.add_vertex(wall*(points[k] as Vector3))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = .42
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.name = "Gutter"
	node.mesh = tool.commit()
	node.material_override = mat
	add_child(node)
	for t: float in [0.,1.]:
		var p := a.lerp(c,t)
		tube(tubes,wall*p,.001,.001,tint)

func row_front() -> void:
	const FLOOR := 19.45
	# 속을 막는 몸체와 뒤쪽 벽
	prism([at(.06,-.12),at(1.92,-.12),at(1.92,-7.2),at(.95,-7.2),at(-.62,-1.5)],18.5,ROW_EAVE-.05,"2a2420")
	prism([at(1.9,-.30),at(3.0,-.30),at(3.0,-7.2),at(1.9,-7.2)],18.5,ROW_EAVE-.05,"2a2420")
	prism([at(3.0,-.75),at(ROW_LONG,-.75),at(ROW_LONG,-7.2),at(3.0,-7.2)],18.5,ROW_EAVE-.05,"2#8f8b80")
	# 서쪽 옆면의 세모난 벽
	var end := wall*Transform3D(Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT),Vector3(ROW_LONG+.01,0,0))
	ribbed(end,PackedVector2Array([Vector2(0,ROW_EAVE-.35),Vector2(7.2,ROW_EAVE-.35),Vector2(7.2,row_y(ROW_RIDGE)-1.25),Vector2(-ROW_RIDGE,row_y(ROW_RIDGE)-.03),Vector2(0,row_y(0.)-.03)]),[ROW_EAVE-.35],ribbed_skin("83766c"),
		func(_x: float,_r: int) -> float: return .62,"RowEnd")
	# 비스듬한 헛간 벽의 세로 널
	var a := SHED_AT
	var long := a.length()
	var way := -a/long
	var out := SHED_OUT
	var turn := wall.basis*Basis(way,Vector3.UP,way.cross(Vector3.UP))
	var boards := 12
	for i in boards:
		var t := (i+.5)*long/boards
		var p := a+way*t+out*(.012+.001*(i%2))
		var top := shed_y(p)-.03
		piece(wall*Vector3(p.x,(FLOOR-.25+top)*.5,p.z),Vector3(long/boards-.0015,top-FLOOR+.25,.022),["4#665340","4#5e4c39","4#6c5944","4#62503d"][(i*5)%4],turn)
	piece(wall*(a+way*long*.5-out*.01+Vector3.UP*20.3),Vector3(long,2.0,.012),"2a1e17",turn)
	for p: Vector3 in [a+out*.03,Vector3(.0,0,.02)]:
		b(p.x,20.32,p.z,.09,2.05,.09,"3d2d22")
	# 미닫이 창과 문. 문은 위가 무늬유리, 아래가 갈색 판이다.
	const DARK := "2f2620"
	var frost := StandardMaterial3D.new()
	# 자잘하게 간 흐린 유리. 안쪽은 어둡고 푸른 회색으로 가라앉아 있다.
	frost.albedo_color = Color("6b716e")
	frost.set_meta("part",4.)
	frost.normal_enabled = true
	frost.normal_texture = HarePictures.gen("p_plaster_smooth","NormalGL")
	frost.uv1_scale = Vector3(5.,5.,1.)
	frost.normal_scale = .25
	frost.roughness = .34
	frost.metallic_specular = .6
	for x: float in [.13,.95,1.86]:
		b(x,20.32,.02,.085,1.95,.12,DARK)
	b(1.0,21.23,.02,1.82,.09,.12,DARK)
	b(1.0,19.50,.03,1.82,.10,.16,"2#8d897d")
	var glaze := func(x0: float,y0: float,x1: float,y1: float,z: float) -> void:
		sheet(turned([[[Vector3(x0,y0,z),Vector3(x1,y0,z),Vector3(x1,y1,z),Vector3(x0,y1,z)],[Vector2(x0,-y0),Vector2(x1,-y0),Vector2(x1,-y1),Vector2(x0,-y1)]]]),frost,"RowFrost")
	# 창: 두 짝
	glaze.call(.17,20.10,.91,21.19,-.03)
	b(.54,19.80,-.01,.74,.52,.03,"33281f")
	for i in 2:
		var mid := .355+i*.37
		var z := -.010+i*.026
		for x: float in [mid-.18,mid+.18]:
			b(x,20.64,z,.036,1.06,.022,"382c23")
		for y: float in [20.12,21.17]:
			b(mid,y,z,.38,.045,.022,"382c23")
	# 문
	glaze.call(1.0,20.42,1.82,21.18,.0)
	b(1.41,19.98,.012,.82,.84,.024,"2f231c")
	for x: float in [1.02,1.80]:
		b(x,20.36,.022,.05,1.64,.032,"3a2d25")
	for y: float in [19.58,20.41,21.17]:
		b(1.41,y,.022,.80,.05,.032,"3a2d25")
	b(1.735,20.36,.045,.032,.15,.012,"b5b2a6")
	b(1.735,20.72,.041,.040,.19,.004,"ece8dc")
	# 세탁기와 감아 얹은 파란 호스
	var spin := Basis(Vector3.UP,.05)
	const TUB := Vector3(.55,0,.30)
	b(TUB.x,19.50,TUB.z,.60,.10,.52,"2#8b877b")
	gear.put("washer",wall*Transform3D(spin*Basis.from_scale(Vector3(1.,.96,1.)),Vector3(TUB.x,19.55,TUB.z)))
	var hose := []
	for i in 33:
		var t := i/32.
		# 뒤쪽 꼭지에서 나와 뚜껑 가장자리를 한 번 휘돌아 옆으로 늘어진다.
		hose.append(Vector3(TUB.x+.16-.40*t,20.492+.010*sin(t*PI),TUB.z-.10+.20*sin(t*PI*.8)))
	hose.append(Vector3(TUB.x-.31,20.42,TUB.z+.08))
	hose.append(Vector3(TUB.x-.31,19.70,TUB.z+.02))
	hose.append(Vector3(TUB.x-.28,19.53,TUB.z-.16))
	pipe_at(hose,.011,"2a4f9e")
	feet.append(wall*Vector3(TUB.x,19.6,TUB.z-.05))

# 문 옆의 온수기와 계량기, 소화기 통. 배관이 얽혀 있다.
func row_utilities() -> void:
	const BROWN := "46301f"
	b(2.42,20.05,-.13,1.05,1.32,.04,"4#4a3627")
	b(2.42,20.95,-.18,1.05,.72,.04,"2f2620")
	for i in 7:
		b(1.97+i*.15,20.98,-.135,.055,.64,.045,["5d5044","382a20","7d7a71","40301f"][i%4])
	b(2.42,20.70,-.09,1.06,.035,.14,BROWN)
	b(2.42,21.30,-.10,1.08,.09,.10,"2f2620")
	# 콘센트와 늘어진 전선
	rounded(2.03,20.86,-.08,.085,.13,.05,.008,"d9d5c8",.5)
	pipe_at([Vector3(2.02,20.80,-.07),Vector3(1.97,20.66,-.02),Vector3(2.03,20.55,.01),Vector3(1.96,20.46,.02),Vector3(2.02,20.36,.02)],.006,"d5d0c2")
	pipe_at([Vector3(2.05,20.80,-.07),Vector3(2.08,20.60,-.02),Vector3(1.99,20.50,.01),Vector3(2.04,20.36,.02)],.006,"c9c3b2")
	# 소화기 통과 낡은 나무 상자
	gear.put("extinguisher_case",wall*Transform3D(Basis.IDENTITY,Vector3(2.22,20.72,-.085)))
	b(2.47,20.95,-.05,.27,.36,.16,"4a2a1c")
	b(2.47,20.91,.034,.21,.22,.006,"5a3322")
	# 온수기
	gear.put("heater_slim",wall*Transform3D(Basis.IDENTITY,Vector3(2.20,19.92,-.095)))
	for i in 4:
		tube(tubes,wall*Vector3(2.07+i*.085,19.88,.02),.012,.10,"9aa09d")
		pipe_at([Vector3(2.07+i*.085,19.86,.02),Vector3(2.07+i*.085,19.62,.0),Vector3(2.07+i*.085,19.58,-.10)],.011,["d7d3c6","8f9692","d7d3c6","b88a5a"][i])
	# 가스 계량기와 회색 배관
	const STEEL := "8a918f"
	pipe_at([Vector3(2.44,19.48,-.02),Vector3(2.44,20.34,-.02),Vector3(2.72,20.34,-.02),Vector3(2.72,20.02,-.01)],.017,STEEL)
	pipe_at([Vector3(2.52,19.48,-.01),Vector3(2.52,20.24,-.01),Vector3(2.62,20.24,-.01),Vector3(2.62,20.02,-.01)],.015,STEEL)
	gear.put("gas_white",wall*Transform3D(Basis.IDENTITY,Vector3(2.67,19.775,-.08)))
	# 주물 가스 조정기와 내려가는 두 관
	gear.put("gas_cast",wall*Transform3D(Basis.IDENTITY,Vector3(2.86,20.79,-.08)))
	pipe_at([Vector3(2.82,20.85,-.02),Vector3(2.82,19.48,-.02)],.018,STEEL)
	pipe_at([Vector3(2.92,20.85,-.02),Vector3(2.92,20.55,-.02),Vector3(2.98,20.50,.02),Vector3(2.98,19.48,.02)],.021,"777d7b")
	for y: float in [19.9,20.45]:
		tubes_ring(Vector3(2.82,y,-.02),false,.024,.05,"6f7573")
	# 처마 밑 낡은 함석 통과 기운 굵은 관
	rounded(3.06,21.10,.30,.24,.26,.20,.025,"a9aeaa",.4)
	pipe_at([Vector3(3.06,21.0,.30),Vector3(3.10,20.90,.28),Vector3(3.02,20.45,.18)],.060,"4e5352")
	pipe_at([Vector3(3.02,20.46,.18),Vector3(3.0,20.30,.16)],.042,"9aa09d")

# 서쪽 반은 회색 회벽이다. 창살을 친 창이 안으로 물러난 칸에 있고 그 밑에 온수기가 걸렸다.
func row_plaster() -> void:
	# 흙손 자국만 남은 회벽. 나뭇결처럼 보이는 그림 대신 시멘트 결을 옅게 쓴다.
	var lime := scan_skin("concrete_wall",1.4,.7,"83878a")
	if not lime:
		lime = gen("p_mortar_spray",1.3,true,"878b8f")
	const LOW := 19.0
	var high := ROW_EAVE-.16
	const A := 3.02
	const B0 := 3.52
	const B1 := 4.42
	const DEEP := -.42
	var cells := []
	var slab_of := func(x0: float,z0: float,x1: float,z1: float,y0: float,y1: float) -> void:
		var run := Vector2(x1-x0,z1-z0).length()
		cells.append([[Vector3(x0,y0,z0),Vector3(x1,y0,z1),Vector3(x1,y1,z1),Vector3(x0,y1,z0)],[Vector2(x0+z0,-y0),Vector2(x0+z0+run,-y0),Vector2(x0+z0+run,-y1),Vector2(x0+z0,-y1)]])
	slab_of.call(A,-.5,A,.05,LOW,high)
	slab_of.call(A,.05,B0,.05,LOW,high)
	slab_of.call(B0,.05,B0,DEEP,LOW,high-.16)
	slab_of.call(B0,DEEP,B1,DEEP,LOW,high-.16)
	slab_of.call(B1,DEEP,B1,.05,LOW,high-.16)
	slab_of.call(B0,.05,B1,.05,high-.16,high)
	slab_of.call(B1,.05,ROW_LONG,.05,LOW,high)
	slab_of.call(ROW_LONG,.05,ROW_LONG,-3.,LOW,high+.25)
	cells.append([[Vector3(B0,high-.16,.05),Vector3(B1,high-.16,.05),Vector3(B1,high-.16,DEEP),Vector3(B0,high-.16,DEEP)],[Vector2(0,0),Vector2(.9,0),Vector2(.9,.5),Vector2(0,.5)]])
	sheet(turned(cells),lime,"RowPlaster")
	# 창과 굵은 나무 살
	flat_pane(B0+.12,20.42,B1-.14,21.06,DEEP+.012,"2c2a26",.3)
	b((B0+B1)*.5-.01,20.40,DEEP+.05,.72,.05,.10,"30261f")
	b((B0+B1)*.5-.01,21.08,DEEP+.05,.72,.05,.10,"30261f")
	for i in 7:
		b(B0+.17+i*.096,20.74,DEEP+.06,.042,.66,.045,["3a2c22","31251d","43332a"][i%3])
	# 온수기와 흰 보온관
	gear.put("heater_slim",wall*Transform3D(Basis.from_scale(Vector3(1.05,.93,1.)),Vector3(B0+.42,19.70,DEEP+.015)))
	pipe_at([Vector3(B0+.70,20.20,DEEP+.10),Vector3(B0+.70,19.5,DEEP+.10)],.026,"ded7bd")
	# 벽 밑의 턱과 물때
	for i in 9:
		b(A+.2+i*.40,19.32,.13,.402,.34+.02*sin(i*2.),.20,["2#807c70","2#767266","2#8a867a"][i%3])
	for x: float in [3.3,4.0,4.8,5.6,6.3]:
		feet.append(wall*Vector3(x,19.6,-.02))

# 벽 앞에 놓인 물건(N077·N081): 나무 상자 위의 도자기 화분, 배수구 덮개, 시멘트 뚜껑들
func row_goods() -> void:
	var floor_y := 19.49
	b(3.24,floor_y+.17,.28,.30,.34,.27,"4#5f3a2b")
	for y: float in [.05,.17,.29]:
		b(3.24,floor_y+y,.420,.30,.085,.012,"4#6b4232")
	bowl(Vector3(3.24,floor_y+.34,.28))
	gear.put("bucket_zinc",wall*Transform3D(Basis(Vector3.UP,.7),Vector3(4.72,floor_y+.03,.42)))
	gear.put("broom_set",wall*Transform3D(Basis.IDENTITY,Vector3(6.05,floor_y+.03,.24)))
	# 문 앞의 둥근 하수 뚜껑과 모서리의 덧댄 턱
	for x: float in [-.42,.02]:
		tube(tubes,wall*Vector3(x,19.505,.62),.155,.035,"77756c")
		tube(tubes,wall*Vector3(x,19.523,.62),.125,.012,"5f5e57")
	for i in 5:
		b(3.75+i*.52,floor_y+.005,.78,.49,.07,.34,["2#8d897d","2#7f7b70","2#969286"][i%3])
	feet.append(wall*Vector3(3.24,19.6,.16))

# 잿빛 유약을 바른 배부른 도자기 화분. 흙만 담겨 있다.
func bowl(at_base: Vector3) -> void:
	const RIM := [[.075,.0],[.082,.012],[.125,.055],[.150,.105],[.152,.140],[.135,.180],[.128,.192],[.150,.206],[.154,.214],[.146,.220],[.126,.210],[.118,.175]]
	const SIDES := 28
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in RIM.size():
		for i in SIDES+1:
			var a := TAU*i/SIDES
			var tone := Color("9a9483").lerp(Color("5d5647"),clampf(.35+.35*sin(a*3.+j*.9)*sin(a*5.+1.)+(.35 if j in [6,7] else 0.),0.,1.))
			tool.set_color(tone)
			tool.add_vertex(wall*(at_base+Vector3(cos(a)*RIM[j][0],RIM[j][1],sin(a)*RIM[j][0])))
	for j in RIM.size()-1:
		for i in SIDES:
			var k := j*(SIDES+1)+i
			for n: int in [k,k+1,k+SIDES+1,k+1,k+SIDES+2,k+SIDES+1]:
				tool.add_index(n)
	tool.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .38
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.name = "GlazedBowl"
	node.mesh = tool.commit()
	node.material_override = mat
	add_child(node)
	tube(tubes,wall*(at_base+Vector3(0,.178,0)),.120,.012,"4a4033")
