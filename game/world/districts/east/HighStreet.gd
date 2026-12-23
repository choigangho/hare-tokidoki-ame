extends "res://world/buildings/Shop.gd"
## N290 둘레의 상점가 바닥과 앞면. 원본의 지붕은 Arcade.gd에서 만든다.
## 벽 위치는 기존 집 윤곽을 쓰고, 칸 나눔과 마감은 N290·N297·N277 수평 사진에서 읽었다.
const BEND := 5.
const LEAN := .05
const ORIGIN := Vector2(268.5,-73.8)
const ALONG := Vector2(.9285,-.3714)
# 게임 지도 좌표(동쪽, 북쪽). 북쪽 집 앞줄, 육교 발치, 남쪽 집 앞줄 순서로 돈다.
const EDGE := [Vector2(253.6,72.9),Vector2(259.2,75.45),Vector2(262.62,76.95),Vector2(264.35,77.6),
	Vector2(265.75,77.05),Vector2(268.3,79.0),Vector2(268.93,79.02),Vector2(270.26,78.47),
	Vector2(274.38,80.38),Vector2(279.94,82.74),Vector2(283.44,84.32),Vector2(291.54,87.62),
	Vector2(298.1,90.12),Vector2(301.93,91.83),Vector2(303.9,83.4),Vector2(302.5,83.2),Vector2(292.6,79.25),Vector2(273.4,71.3),Vector2(265.75,68.15),Vector2(262.9,67.0),Vector2(255.9,64.2)]
const SHUTTER := "0#b0a283"
const STEEL := "0#8d8d84"
const PANEL := "1#a8a498"
const GLOSS := "1#b9b9b4"
const STUCCO := "2#8f8a7d"
const LAP := "3#3b302a"
const SLAT := "4#5a3b27"
const PLASTER := "2#a39f93"
const BRICK := "5#c4beb0"
const GREEN := "2f5b4a"
const PIPE := "d8d6cb"
const IRON := "3b3a36"
const ROOF := "3d4143"
const PANE := "2c3638"
var grain: Texture2D
var gothic := FontFile.new()
# 눈높이 1.5 m로 잰 높이를 1.87 m로 고치는 배율. 바닥에 놓는 물건은 low()를 부른 뒤 놓는다.
var tall := 1.
var wall := Transform3D.IDENTITY
var waiting := []

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	paving(village,height)
	var homes := {}
	for house: Dictionary in world.houses:
		if house.id in ["B2492","B2495","B2497","B2566","B2501"]:
			homes[house.id] = house
	corner_shop(homes.B2492)
	stair_shop(homes.B2495)
	tall = 1.25
	white_shop(homes.B2497)
	slat_house(homes.B2501)
	tall = 1.2
	record_row(homes.B2566)
	tall = 1.

# 원본의 초록 기둥은 지붕을 받친다. Arcade.gd의 처마까지 올린다.
func posts(height: Callable) -> PackedVector3Array:
	var feet := PackedVector3Array()
	wall = Transform3D.IDENTITY
	var tubes := {}
	for spot: Array in [[Vector2(269.93,-77.60),1.],[Vector2(280.75,-82.04),1.],[Vector2(291.63,-86.87),1.],[Vector2(273.44,-72.06),-1.],[Vector2(263.65,-67.70),-1.]]:
		var flat: Vector2 = spot[0]
		var y := level(flat,height,{})
		if not is_finite(y):
			push_error("[town] 상점가 기둥 자리의 바닥 높이 없음 "+str(flat))
			continue
		var foot := Vector3(flat.x,y,flat.y)
		feet.append(foot)
		# 길 안쪽으로 뻗는 팔
		var out := Vector3(-ALONG.y,0,ALONG.x)*(spot[1] as float)
		column(tubes,foot,3.28+6.6-y,out)
	finish_tubes(tubes,12)
	close("Posts_")
	return feet

# 지붕을 받치는 쌍기둥
func column(tubes: Dictionary,foot: Vector3,high: float,out: Vector3) -> void:
	for x: float in [-.075,.075]:
		var q := foot+Vector3(ALONG.x,0,ALONG.y)*x
		tube(tubes,q+Vector3.UP*high*.5,.055,high,GREEN)
	for i in int(high/.5):
		piece(foot+Vector3.UP*(.35+i*.5),Vector3(.17,.035,.05),GREEN,Basis.looking_at(out))
	tube(tubes,foot+Vector3.UP*.16,.15,.32,"65706a")
	# 처마보다 바깥에 선 기둥은 처마까지 가로대를 뻗는다.
	var s := (foot.x-278.6)*-ALONG.y+(foot.z+78.)*ALONG.x
	var a := (foot.x-278.6)*ALONG.x+(foot.z+78.)*ALONG.y
	var reach := maxf(-s-2.95-lean(a),s-3.6+lean(a))
	if reach>.05:
		span(foot+Vector3.UP*(high-.12),foot+out*reach+Vector3.UP*(high-.02),.09,.14,GREEN)
	street_disc(foot,out)

# 아케이드 지붕은 N277 동쪽 5 m부터 서쪽으로 갈수록 북쪽 집에 다가간다(N297 사진, 입구에서 약 1.5 m).
func lean(a: float) -> float:
	return maxf(0.,BEND-a)*LEAN

func mast(tubes: Dictionary,foot: Vector3,out: Vector3) -> void:
	for x: float in [-.075,.075]:
		var q := foot+Vector3(ALONG.x,0,ALONG.y)*x
		tube(tubes,q+Vector3.UP*2.35,.047,4.7,GREEN)
	for i in 9:
		piece(foot+Vector3.UP*(.35+i*.5),Vector3(.17,.035,.05),GREEN,Basis.looking_at(out))
	tube(tubes,foot+Vector3.UP*.16,.15,.32,"65706a")
	span(foot+Vector3.UP*4.62,foot+out*1.05+Vector3.UP*4.74,.06,.07,GREEN)
	piece(foot+out*1.02+Vector3.UP*4.68,Vector3(.17,.05,.62),"e9e4d2",Basis.looking_at(out))
	street_disc(foot,out)

# 둥근 거리 표지. 거리 이름은 지어낸 것이다.
func street_disc(foot: Vector3,out: Vector3) -> void:
	if typeface.data.is_empty():
		load_type()
	for side: float in [-1.,1.]:
		letter("汐見\n本通り",foot+out*.42+Vector3.UP*3.05+Vector3(ALONG.x,0,ALONG.y)*side*.06,.125,"efeee6",atan2(ALONG.x*side,ALONG.y*side),32.)
	var plate := foot+out*.42+Vector3.UP*3.05
	span(foot+Vector3.UP*3.44,plate+out*.12+Vector3.UP*.39,.025,.03,IRON)
	var disc := CylinderMesh.new()
	disc.top_radius = .25
	disc.bottom_radius = .25
	disc.height = .045
	disc.material = super.part_material("2b2725")
	var node := MeshInstance3D.new()
	node.mesh = disc
	node.transform = Transform3D(Basis(out,Vector3(ALONG.x,0,ALONG.y),out.cross(Vector3(ALONG.x,0,ALONG.y))),plate)
	add_child(node)

func outline_points() -> Array:
	return EDGE

# --- 바닥 ---------------------------------------------------------------

func paving(village: Node3D,height: Callable) -> void:
	var outline := PackedVector2Array()
	for p: Vector2 in outline_points():
		outline.append(Vector2(p.x,-p.y))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	const CELL := .5
	var levels := {}
	var least := outline[0]
	var most := outline[0]
	for p: Vector2 in outline:
		least = least.min(p)
		most = most.max(p)
	for i in range(floori(least.x/CELL),ceili(most.x/CELL)):
		for j in range(floori(least.y/CELL),ceili(most.y/CELL)):
			var a := Vector2(i,j)*CELL
			var square := PackedVector2Array([a,a+Vector2(CELL,0),a+Vector2(CELL,CELL),a+Vector2(0,CELL)])
			for part: PackedVector2Array in Geometry2D.intersect_polygons(square,outline):
				var tri := Geometry2D.triangulate_polygon(part)
				for k in range(0,tri.size(),3):
					var pts := [part[tri[k]],part[tri[k+1]],part[tri[k+2]]]
					# 위에서 보아 시계 방향이 앞면이다.
					if (pts[1]-pts[0]).cross(pts[2]-pts[0])<0:
						pts.reverse()
					for p: Vector2 in pts:
						tool.set_normal(Vector3.UP)
						tool.add_vertex(Vector3(p.x,level(p,height,levels)+.014,p.y))
	var node := MeshInstance3D.new()
	node.name = "Paving"
	node.mesh = tool.commit()
	node.material_override = slab_material(village)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func slab_material(village: Node3D) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/StreetSlab.gdshader")
	mat.set_shader_parameter("grain",village.surface_texture("Concrete034"))
	mat.set_shader_parameter("stone",grain)
	mat.set_shader_parameter("origin",ORIGIN)
	mat.set_shader_parameter("along",ALONG)
	mat.set_shader_parameter("iron",ORIGIN+Vector2(.75,.82))
	return mat

# 집 벽에 붙은 칸은 보행 지도가 비어 있다. 가장 가까운 길의 높이를 벽 밑까지 잇는다.
func level(p: Vector2,height: Callable,cache: Dictionary) -> float:
	if cache.has(p):
		return cache[p]
	var h: float = height.call(p)
	for r in range(1,14):
		if is_finite(h):
			break
		var best := INF
		for k in 16:
			var near: float = height.call(p+Vector2.from_angle(TAU*k/16.)*r*.12)
			if is_finite(near):
				best = minf(best,near)
		if is_finite(best):
			h = best
	cache[p] = h if is_finite(h) else 3.3
	return cache[p]

# --- 앞면 공통 ----------------------------------------------------------

func part_material(tint: String) -> Material:
	if tint.contains("#"):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/ShopFront.gdshader")
		mat.set_shader_parameter("kind",int(tint.get_slice("#",0)))
		mat.set_shader_parameter("tint",Color(tint.get_slice("#",1)))
		mat.set_shader_parameter("grain",grain)
		mat.set_shader_parameter("wall_inverse",wall.affine_inverse())
		return mat
	return super.part_material(tint)

# 벽의 왼쪽 끝을 원점으로, 밖에서 보아 오른쪽을 +X, 길 쪽을 +Z 로 잡는다.
func face(house: Dictionary,side: int,z: float) -> float:
	var a: Array = house.poly[(side+1)%house.poly.size()]
	var b: Array = house.poly[side]
	var from := Vector3(a[0],z,-float(a[1]))
	var axis := Vector3(b[0],z,-float(b[1]))-from
	var x := axis.normalized()
	wall = Transform3D(Basis(x,Vector3.UP*tall,x.cross(Vector3.UP)),from)
	return axis.length()

func low() -> void:
	wall.basis.y = Vector3.UP

func b(x: float,y: float,z: float,w: float,h: float,d: float,tint: String) -> void:
	piece(wall*Vector3(x,y,z),Vector3(w,h,d),tint,wall.basis)

func bar(from: Vector3,to: Vector3,w: float,tint: String) -> void:
	span(wall*from,wall*to,w,w,tint)

func close(label: String) -> void:
	var before := get_child_count()
	finish_parts()
	for i in range(before,get_child_count()):
		get_child(i).name = label+str(i)
		(get_child(i) as GeometryInstance3D).visibility_range_end = 140.
	if not waiting.is_empty():
		var goods := HareStreetProps.new()
		goods.name = label+"Props"
		add_child(goods)
		for item: Array in waiting:
			goods.put(item[0],item[1],item[2])
		goods.finish()
		waiting.clear()

func shutter(x: float,w: float,low: float,high: float,tint: String,z:=.075) -> void:
	b(x+w*.5,(low+high)*.5,z,w-.05,high-low,.03,tint)
	for side: float in [0.,w]:
		b(x+side,(low+high)*.5,z+.02,.055,high-low,.075,"77756b")
	b(x+w*.5,low+.03,z+.022,w-.06,.06,.035,"6e6d65")
	b(x+w*.5,low+.72,z+.028,.16,.028,.02,"55544e")
	b(x+w*.5,high+.13,z+.045,w+.06,.27,.17,PIPE)

# 함께 쓰는 거리 소품을 벽 좌표에 놓는다. 벽의 높이 배율은 받지 않는다. close()가 한꺼번에 만든다.
func place_prop(key: String,at: Vector3,turn := 0.,tint := "ffffff") -> void:
	waiting.append([key,Transform3D(wall.basis.orthonormalized()*Basis(Vector3.UP,turn),wall*at),tint])

func shine(from: Vector2,to: Vector2,z: float,tint: String,strength: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.emission_enabled = true
	mat.emission = Color(tint)
	mat.emission_energy_multiplier = strength
	var box := BoxMesh.new()
	box.size = Vector3(to.x-from.x,to.y-from.y,.012)
	box.material = mat
	var node := MeshInstance3D.new()
	node.name = "DrugLight"
	node.mesh = box
	node.transform = wall*Transform3D(Basis.IDENTITY,Vector3((from.x+to.x)*.5,(from.y+to.y)*.5,z))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func cooler(x: float,y: float,z: float) -> void:
	place_prop("ac_round",Vector3(x,y-.28/wall.basis.y.length(),z),0.,"e9e6dc")
	for side: float in [-1,1]:
		b(x+side*.3,y-.33,z,.05,.1,.34,IRON)

# --- 간판 글자 -----------------------------------------------------------

# 벽에 붙은 글자
func paint(words: String,x: float,y: float,z: float,metres: float,tint: String) -> void:
	letter(words,wall*Vector3(x,y,z),metres*wall.basis.y.length(),tint,atan2(wall.basis.z.x,wall.basis.z.z),70.)

# 띄워 붙인 글자. 뒤에 어두운 그림자를 한 겹 둔다.
func raised(words: String,x: float,y: float,z: float,metres: float,tint: String) -> void:
	paint(words,x+.012,y-.014,z-.008,metres,"2d3336")
	paint(words,x,y,z,metres,tint)

# 둥근 획의 굵은 간판체. 명조만 쓰면 가게가 모두 같은 집처럼 보인다.
func block(words: String,x: float,y: float,z: float,metres: float,tint: String,weight:=7) -> Label3D:
	if gothic.data.is_empty() and gothic.load_dynamic_font(ProjectSettings.globalize_path("res://assets/fonts/PretendardJP-Medium.otf").simplify_path())!=OK:
		push_error("[town] 굵은 간판 글꼴을 읽지 못함")
	paint(words,x,y,z,metres,tint)
	var label := get_child(-1) as Label3D
	label.font = gothic
	label.outline_size = weight
	label.outline_modulate = Color(tint)
	label.line_spacing = -14.
	return label

# 벽에서 옆으로 내민 간판의 양면. thick는 판 두께의 절반이다.
func flag(words: String,x: float,y: float,z: float,thick: float,metres: float,tint: String,weight:=7) -> void:
	for side: float in [-1.,1.]:
		var label := block(words,x+side*(thick+.006),y,z,metres,tint,weight)
		label.rotation.y += side*PI*.5

func disc(at: Vector3,r: float,h: float,tint: String) -> void:
	var plate := CylinderMesh.new()
	plate.top_radius = r
	plate.bottom_radius = r
	plate.height = h
	plate.radial_segments = 32
	plate.material = part_material(tint)
	var node := MeshInstance3D.new()
	node.mesh = plate
	node.transform = wall*Transform3D(Basis(Vector3.RIGHT,PI/2),at)
	add_child(node)

# 걷는 사람 그림. at은 몸 가운데, size는 키.
func walker(at: Vector3,size: float,tint:="f0f1ee") -> void:
	disc(at+Vector3(0,size*.42,0),size*.10,.006,tint)
	var hip := at-Vector3(0,size*.05,0)
	var neck := at+Vector3(0,size*.27,0)
	var w := size*.13
	b(at.x,at.y+size*.11,at.z,w*1.2,size*.34,.006,tint)
	for side: float in [-1.,1.]:
		bar(hip,hip+Vector3(side*size*.17,-size*.42,0),w*.75,tint)
		bar(neck,neck+Vector3(side*size*.20,-size*.24,0),w*.55,tint)

# 원본 소품에 색이 비어 있어 부품마다 칠한다.
func bike_finish() -> Dictionary:
	var out := {}
	for item: Array in [["P_tire","25262a",.9,0.],["P_chrome","b9bcbc",.35,.6],["P_bike_frame","3f5f8a",.4,.2],["P_saddle","5a3a28",.7,0.],
			["P_grip","4a2f22",.8,0.],["P_basket","77706a",.7,.2],["P_rack","8f9393",.45,.5],["P_fender","aeb2b2",.4,.5]]:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(item[1])
		mat.roughness = item[2]
		mat.metallic = item[3]
		out[item[0]] = mat
	return out

# 화분에 심은 야자. tall은 잎 끝 높이다.
func palm(x: float,z: float,tall: float,pot: String,seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in 4:
		b(x,.04+i*.07,z,.20+i*.022,.072,.20+i*.022,pot)
	b(x,.325,z,.29,.035,.29,pot)
	b(x,.335,z,.23,.02,.23,"3a2f26")
	for i in 11:
		var turn := TAU*i/11.+rng.randf_range(-.2,.2)
		var out := Vector3(cos(turn),0,sin(turn)*.72)
		var rise := tall*rng.randf_range(.62,.98)-.33
		var reach := rng.randf_range(.20,.42)*tall*.62
		var last := Vector3(x,.33,z)
		for k in range(1,6):
			var t := k/5.
			var q := Vector3(x,.33,z)+out*reach*t*t+Vector3.UP*rise*(t-.18*t*t)/.82
			bar(last,q,.012,"5d7a3c")
			if k>1:
				var along := last.direction_to(q)
				var side := along.cross(out.rotated(Vector3.UP,.4)).normalized()
				for s: float in [-1.,1.]:
					for m: float in [.2,.7]:
						var root := last.lerp(q,m)
						var tip := root+side*s*.15*(1.15-t*.5)+along*.07-Vector3.UP*.035
						span(wall*root,wall*tip,.030,.006,["4f7d35","5f8f3e","456f31"][(i+k)%3])
			last = q

# --- 북서 모퉁이: 어두운 널벽 2층과 흰 셔터 ------------------------------

func corner_shop(house: Dictionary) -> void:
	for side: int in [1,0]:
		var w := face(house,side,3.35)
		b(w*.5,1.32,.03,w+.06,2.9,.06,BRICK)
		b(w*.5,4.15,.045,w+.09,2.72,.09,LAP)
		b(w*.5,2.80,.085,w+.12,.13,.17,PIPE)
		b(w*.5,5.52,.07,w+.12,.10,.16,"5b3a2c")
		if side==1:
			shutter(.62,w-1.05,.06,2.36,SHUTTER)
		else:
			shutter(.16,w-.36,.06,2.42,SHUTTER)
			b(w-.09,1.25,.09,.17,2.5,.12,IRON)
		var mid := w*(.47 if side==1 else .60)
		b(mid,4.12,.10,1.34,.98,.05,PIPE)
		b(mid,4.12,.115,1.22,.86,.05,PANE)
		for k: float in [-.31,0.,.31]:
			b(mid+k,4.12,.145,.028,.86,.02,PIPE)
		b(mid,4.12,.145,1.22,.028,.02,PIPE)
		b(mid,3.55,.24,1.36,.17,.30,"6f3a2d")
		# 벽에서 띄운 흰 파이프 틀
		for y: float in [2.92,3.98,4.98]:
			bar(Vector3(-.06,y,.36),Vector3(w+.06,y,.36),.036,PIPE)
		var count := ceili(w/.82)
		for i in count+1:
			var x := lerpf(0.,w,float(i)/count)
			b(x,3.94,.36,.032,2.12,.032,PIPE)
			if i%2==0:
				bar(Vector3(x,4.98,.06),Vector3(x,4.98,.36),.03,PIPE)
				bar(Vector3(x,2.92,.06),Vector3(x,2.92,.36),.03,PIPE)
		close("Corner%d_"%side)

# --- 육교 동쪽: 낡은 흰 옆벽, 셔터 세 칸과 움푹한 발코니 ------------------

func stair_shop(house: Dictionary) -> void:
	var w := face(house,0,3.38)
	b(w*.5,1.42,.04,w+.06,2.86,.08,PANEL)
	b(w*.5,4.35,.05,w+.08,3.02,.10,PLASTER)
	for i in 3:
		shutter(.34+i*1.29,1.27,.04,2.40,SHUTTER,.09)
	b(w*.5,2.84,.10,w+.10,.10,.13,"a39b88")
	# 발코니: 어두운 안쪽, 난간살, 갈색 차양
	var c := 2.72
	b(c,4.42,.12,2.30,1.36,.05,"a9a498")
	b(c,4.42,.135,2.02,1.14,.04,PANE)
	b(c,4.40,.16,.05,1.14,.03,IRON)
	b(c,3.66,.30,2.44,.12,.46,PLASTER)
	b(c,5.18,.34,2.52,.13,.54,PLASTER)
	b(c,4.24,.50,2.36,.05,.05,IRON)
	b(c,3.78,.50,2.36,.04,.04,IRON)
	for i in 17:
		b(c-1.14+i*.1425,4.01,.50,.045,.46,.045,"6b5a48")
	piece(wall*Vector3(c+.2,3.42,.42),Vector3(1.9,.05,.62),"5d4334",wall.basis*Basis(Vector3.RIGHT,.42))
	close("StairFront_")
	# 모퉁이와 계단 쪽 옆벽
	w = face(house,1,3.38)
	b(w*.5,1.45,.04,w+.06,2.92,.08,STUCCO)
	b(w*.5,4.35,.05,w+.06,3.02,.10,PLASTER)
	for item: Array in [[.36,1.62,.24,.36,"b8b09b"],[.72,1.55,.30,.42,"d8d3c4"],[1.08,1.66,.22,.30,"8c5648"],[.55,1.08,.36,.26,"cfc8b4"]]:
		b(item[0],item[1],.088,item[2],item[3],.008,item[4])
	b(w*.5,2.93,.16,w+.1,.05,.26,"8a857a")
	close("StairCorner_")
	w = face(house,2,3.38)
	b(w*.5,1.45,.03,w,2.92,.06,"4#c3c0b6")
	for x: float in [w-1.15,w-1.72]:
		b(x,1.55,.12,.30,.42,.18,"55594f")
		b(x,2.33,.09,.03,1.14,.03,IRON)
	b(w-2.3,1.38,.10,.26,.36,.14,"9d3a2c")
	close("StairSide_")

# --- 그 옆: 윤나는 흰 판재와 넓은 셔터 두 짝 -------------------------------

func white_shop(house: Dictionary) -> void:
	var w := face(house,0,3.36)
	b(w*.5,1.4,.05,w+.05,2.86,.10,GLOSS)
	b(w*.5,4.45,.06,w+.05,3.28,.12,GLOSS)
	b(w*.5,2.80,.10,w+.06,.07,.15,"9c998e")
	shutter(1.36,2.02,.04,2.50,SHUTTER,.11)
	shutter(3.38,2.02,.04,2.50,SHUTTER,.11)
	b(.62,1.18,.11,.86,2.32,.03,STEEL)
	for x: float in [.12,1.20,w-.13]:
		b(x,1.4,.13,.22,2.86,.12,GLOSS)
	close("White_")

# --- 남쪽: 음반 가게와 미장 셔터집 ----------------------------------------

func record_row(house: Dictionary) -> void:
	# 남쪽 벽은 길에서 보면 동쪽 끝이 왼쪽이다.
	var w := face(house,4,2.94)
	var top := 5.72
	var split := 4.25
	# 음반 가게
	b(split*.5,4.42,.09,split,2.98,.18,PANEL)
	b(split*.5,1.40,.05,split,2.86,.10,PANEL)
	b(split*.5+.02,2.78,.24,split-.18,.24,.30,"b8b9b2")
	b(split*.5+.02,2.64,.40,split-.18,.03,.03,GREEN)
	shutter(.36,1.76,.05,2.46,STEEL,.11)
	shutter(2.12,1.76,.05,2.46,STEEL,.11)
	b(2.12,1.25,.19,.10,2.42,.07,"5f605a")
	# 왼쪽 위의 덧댄 판
	b(1.12,4.55,.19,1.0,1.5,.02,"1#bdb9ab")
	# 원본처럼 처마 위에 글자를 띄워 붙인다. 가게 이름은 지어냈다.
	block("汐音レコード",2.30,3.22,.215,.27,"33302c",10)
	raised("カセット  音楽テープ",2.28,3.62,.215,.105,"4a4640")
	paint("音盤・楽譜・ビデオソフト",2.14,2.785,.396,.135,"2f5b4a")
	# 미장한 셔터집: 좁은 창살문, 셔터, 실외기 두 대가 놓인 창
	var x0 := split
	var ww := w-split
	b(x0+ww*.5,3.30,.06,ww,1.12,.12,STUCCO)
	b(x0+ww*.5,1.40,.04,ww,2.86,.08,STUCCO)
	b(x0+ww*.5,4.92,.03,ww,2.12,.06,PLASTER)
	b(x0+ww*.5,top-.10,.17,ww+.05,.20,.36,"c8c2b4")
	b(x0+ww*.5,top-.36,.10,ww+.03,.16,.22,"b9b2a2")
	b(x0+.16,.98,.10,.20,2.0,.10,"5#a65a36")
	b(x0+.70,1.12,.085,.82,2.16,.02,"26282a")
	for i in 15:
		b(x0+.70,.20+i*.135,.11,.76,.035,.03,"8f918b")
	for x: float in [x0+.29,x0+1.11]:
		b(x,1.12,.115,.045,2.2,.05,"8f918b")
	shutter(x0+1.24,ww-1.36,.05,2.24,SHUTTER,.09)
	# 셔터에 붙인 휴업 안내
	b(x0+ww*.70,1.34,.150,.27,.32,.02,"2b2725")
	b(x0+ww*.70,1.34,.162,.22,.27,.006,"e6e2d6")
	paint("休業中",x0+ww*.70,1.38,.168,.062,"a3422f")
	b(x0+ww*.70,1.27,.167,.15,.010,.004,"77736a")
	b(x0+ww*.55,4.42,.075,2.5,.98,.05,PANE)
	for i in 4:
		b(x0+ww*.55-1.23+i*.82,4.42,.11,.05,1.0,.05,"6e6b62")
	b(x0+ww*.55,3.92,.24,2.72,.05,.40,"8d887b")
	b(x0+ww*.55,4.20,.44,2.72,.03,.03,IRON)
	cooler(x0+1.42,4.24,.28)
	cooler(x0+2.42,4.24,.28)
	close("Record_")

# --- 기념관 자리의 목조 앞면: 세로 살, 흰 2층, 검은 기와 처마 ---------------

func slat_house(house: Dictionary) -> void:
	var whole := face(house,4,2.98)
	# 긴 집의 서쪽 끝 4.6 m 만 다룬다.
	var w := 4.6
	wall.origin += wall.basis.x*(whole-w)
	b(w*.5,2.92,.07,w,1.22,.14,SLAT)
	b(w*.5,4.42,.05,w,1.78,.10,PLASTER)
	b(w*.5,1.18,.03,w,2.30,.06,"4#4a3325")
	for i in 3:
		var x := 1.0+i*1.3
		b(x,4.38,.12,.98,1.22,.07,"5a3f2c")
		for side: float in [-.23,.23]:
			b(x+side,4.38,.16,.40,1.08,.04,"8a6b4a")
			for k in 9:
				b(x+side,3.92+k*.115,.185,.34,.03,.02,"5d452f")
		b(x,3.72,.18,1.1,.07,.16,"4b3526")
	# 기와 처마
	var tilt := wall.basis*Basis(Vector3.RIGHT,.52)
	piece(wall*Vector3(w*.5,5.52,.38),Vector3(w+.2,.07,.95),ROOF,tilt)
	for i in 21:
		piece(wall*Vector3(.06+i*.224,5.565,.385),Vector3(.075,.07,.96),"4a4f51",tilt)
	b(w*.5,5.30,.80,w+.24,.10,.07,"33383a")
	# 아래층: 게시판, 어두운 들어간 문, 밝은 판
	b(1.12,1.42,.09,1.3,1.42,.05,"8d6f4c")
	for i in 5:
		b(.72+(i%3)*.38,1.72-.55*(i/3),.12,.28,.38,.01,["d8d2bf","b8c0ba","cdb99a"][i%3])
	b(2.55,1.14,.075,1.15,2.16,.05,"1d1916")
	b(2.05,1.14,.12,.09,2.2,.09,"5a3f2c")
	b(3.12,1.14,.12,.09,2.2,.09,"5a3f2c")
	b(3.82,1.24,.10,.86,1.86,.06,"b07a45")
	b(3.82,1.42,.14,.58,.98,.02,"d8d2bf")
	b(2.6,2.95,.19,1.25,.34,.06,"a0653a")
	close("Slat_")
