extends "res://world/buildings/Shop.gd"
## N290 둘레의 상점가 바닥과 앞면. 원본의 지붕은 Arcade.gd에서 만든다.
## 벽 위치는 기존 집 윤곽을 쓰고, 칸 나눔과 마감은 N290·N297·N277 수평 사진에서 읽었다.
const BEND := 5.
const LEAN := .05
const ORIGIN := Vector2(268.5,-73.8)
const ALONG := Vector2(.9285,-.3714)
# 뒷골목 어귀에 선 기둥(N301 H270)
const MOUTH_POST := Vector2(264.18,-68.07)
# 게임 지도 좌표(동쪽, 북쪽). 북쪽 집 앞줄, 육교 발치, 남쪽 집 앞줄 순서로 돈다.
const EDGE := [Vector2(252.9,73.37),Vector2(252.92,73.56),Vector2(255.05,74.45),Vector2(259.2,75.45),Vector2(262.62,76.95),Vector2(263.95,77.02),
	Vector2(265.0,77.70),Vector2(266.35,78.66),Vector2(268.45,80.02),Vector2(268.93,79.02),Vector2(270.26,78.47),
	Vector2(274.38,80.38),Vector2(279.94,82.74),Vector2(283.44,84.32),Vector2(291.54,87.62),
	Vector2(298.1,90.12),Vector2(301.93,91.83),Vector2(303.9,83.4),Vector2(302.5,83.2),Vector2(292.6,79.25),Vector2(273.4,71.3),Vector2(265.86,68.22),Vector2(266.08,67.45),Vector2(262.87,66.95),Vector2(255.9,64.2),Vector2(255.15,64.5)]
const SHUTTER := "0#b0a283"
const STEEL := "0#8d8d84"
const PANEL := "1#a8a498"
const GLOSS := "1#b9b9b4"
const STUCCO := "2#8f8a7d"
const LAP := "3#3b302a"
const SLAT := "4#5a3b27"
const PLASTER := "2#a39f93"
const BRICK := "5#c4beb0"
const GREEN := "24503f"
const PILLAR_GREEN := "20493a"
const PIPE := "d8d6cb"
const IRON := "3b3a36"
const ROOF := "3d4143"
const PANE := "2c3638"
var grain: Texture2D
var gothic := HareFonts.of(HareFonts.GOTHIC)
# 눈높이 1.5 m로 잰 높이를 1.87 m로 고치는 배율. 바닥에 놓는 물건은 low()를 부른 뒤 놓는다.
var tall := 1.
var wall := Transform3D.IDENTITY
var waiting := []

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	paving(village,height)

# 원본의 초록 기둥은 지붕을 받친다. Arcade.gd의 처마까지 올린다.
func posts(height: Callable) -> PackedVector3Array:
	var feet := PackedVector3Array()
	wall = Transform3D.IDENTITY
	var tubes := {}
	for spot: Array in [[Vector2(269.93,-77.60),1.],[Vector2(280.75,-82.04),1.],[Vector2(291.63,-86.87),1.],[Vector2(273.44,-72.06),-1.],[MOUTH_POST,-1.]]:
		var flat: Vector2 = spot[0]
		var y := level(flat,height,known)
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
	post_soil(feet,height)
	return feet

# 기둥 밑동의 시멘트 둘레에 앉은 흙때(N290 H045·N277 H135)
func post_soil(feet: PackedVector3Array,height: Callable) -> void:
	var soil := HareMarks.new(290)
	soil.name = "PostSoil"
	soil.ground = func(flat: Vector2) -> float: return crown(flat,height,known)+.015
	add_child(soil)
	for foot in feet:
		var base := PackedVector2Array()
		for i in 10:
			base.append(Vector2(foot.x,foot.z)+Vector2.from_angle(TAU*i/10.)*.165)
		soil.ring("foot",base,foot.y,.30,2.2,Color("0f0d0a"))
	soil.finish()

# 지붕을 받치는 쌍기둥
func column(tubes: Dictionary,foot: Vector3,high: float,out: Vector3) -> void:
	# 굵은 관과 가는 관을 띠쇠로 묶었다. 관은 두세 토막을 고리로 이었고 밑동은 시멘트로 감쌌다(N242·N233).
	var along := Vector3(ALONG.x,0,ALONG.y)
	var turn := Basis.looking_at(out)
	tube(tubes,foot-along*.045+Vector3.UP*high*.5,.078,high,PILLAR_GREEN)
	tube(tubes,foot+along*.090+Vector3.UP*high*.5,.044,high,PILLAR_GREEN)
	for y: float in [1.92,3.95,5.90]:
		if y<high-.2:
			tube(tubes,foot-along*.045+Vector3.UP*y,.096,.030,PILLAR_GREEN)
			tube(tubes,foot-along*.045+Vector3.UP*(y+.045),.088,.060,PILLAR_GREEN)
			tube(tubes,foot+along*.090+Vector3.UP*(y+.10),.054,.05,PILLAR_GREEN)
	for i in int(high/1.15):
		piece(foot+along*.022+Vector3.UP*(.80+i*1.15),Vector3(.30,.045,.172),"1c3f31",turn)
		for side: float in [-1.,1.]:
			piece(foot+along*(.022+side*.158)+Vector3.UP*(.80+i*1.15),Vector3(.022,.060,.05),"3a3f39",turn)
	tube(tubes,foot+along*.01+Vector3.UP*.22,.165,.44,"7d786b")
	tube(tubes,foot+along*.01+Vector3.UP*.45,.150,.03,"6c675b")
	# 처마보다 바깥에 선 기둥은 처마까지 가로대를 뻗는다.
	var s := (foot.x-278.6)*-ALONG.y+(foot.z+78.)*ALONG.x
	var a := (foot.x-278.6)*ALONG.x+(foot.z+78.)*ALONG.y
	var reach := maxf(-s-2.95-lean(a),s-3.6+lean(a))
	if reach>.05:
		span(foot+Vector3.UP*(high-.12),foot+out*reach+Vector3.UP*(high-.02),.09,.14,GREEN)
	# 뒷골목 어귀 기둥에는 거리 깃발만 걸린다(N301).
	if Vector2(foot.x,foot.z)!=MOUTH_POST:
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
	if not typeface:
		load_type()
	for side: float in [-1.,1.]:
		letter("汐見\n本通り",foot+out*.42+Vector3.UP*3.05+Vector3(ALONG.x,0,ALONG.y)*side*.06,.100,"efeee6",atan2(ALONG.x*side,ALONG.y*side),32.)
		# 획이 가늘어 몇 걸음만 떨어져도 끊겨 보인다. 같은 색으로 한 겹 굵힌다.
		var words := get_child(get_child_count()-1) as Label3D
		words.outline_size = 12
		words.outline_modulate = words.modulate
	var plate := foot+out*.42+Vector3.UP*3.05
	# 기둥에서 뻗은 가는 쇠관 끝에 고리 둘로 매단 달걀꼴 판. 흰 테를 둘렀다(N297 H045).
	var line := Vector3(ALONG.x,0,ALONG.y)
	var parts := {}
	var arm := Basis(Quaternion(Vector3.UP,out.normalized()))
	for item: Array in [[foot+out*.33+Vector3.UP*3.47,.014,.66],[foot+out*.665+Vector3.UP*3.47,.020,.02],[foot+out*.10+Vector3.UP*3.47,.026,.05]]:
		if not parts.has("8f918b"):
			parts["8f918b"] = []
		parts["8f918b"].append(Transform3D(arm*Basis.from_scale(Vector3(item[1],item[2],item[1])),item[0]))
	for x: float in [-.10,.10]:
		tube(parts,plate+out*x+Vector3.UP*.355,.005,.13,"5b5d58")
	finish_tubes(parts,12)
	for item: Array in [[.225,.300,.034,"d9d6ca"],[.205,.280,.044,"242a30"]]:
		var disc := CylinderMesh.new()
		disc.top_radius = 1.
		disc.bottom_radius = 1.
		disc.height = item[2]
		disc.radial_segments = 48
		disc.rings = 1
		disc.material = super.part_material(item[3])
		var node := MeshInstance3D.new()
		node.mesh = disc
		node.transform = Transform3D(Basis(out.normalized()*item[0],line.normalized(),out.normalized().cross(line.normalized())*item[1]),plate)
		add_child(node)

func outline_points() -> Array:
	return EDGE

# --- 바닥 ---------------------------------------------------------------

func paving(village: Node3D,height: Callable) -> void:
	var outline := PackedVector2Array()
	for p: Vector2 in outline_points():
		outline.append(Vector2(p.x,-p.y))
	var levels := {}
	var node := MeshInstance3D.new()
	node.name = "Paving"
	node.mesh = HareSlabs.build(outline,crown.bind(height,levels),height,[preload("res://world/districts/east/HighStreet.gd")])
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
	mat.set_shader_parameter("iron",HareSlabs.back(Vector2(HareSlabs.LIDS[0][0],HareSlabs.LIDS[0][1])))
	var stone := ProjectSettings.globalize_path("res://assets/fab/scans/%s_Color.jpg" % "granite")
	var bumps := ProjectSettings.globalize_path("res://assets/fab/scans/%s_NormalGL.jpg" % "granite")
	if FileAccess.file_exists(stone) and FileAccess.file_exists(bumps):
		mat.set_shader_parameter("scan",HarePictures.file(stone))
		mat.set_shader_parameter("scan_relief",HarePictures.file(bumps,true))
		mat.set_shader_parameter("scanned",true)
	HareFinish.polished.append(mat)
	return mat

# 칸 사이에서 땅이 볼록하면 포장을 뚫고 검게 비친다. 둘레의 높은 쪽에 맞추되 턱은 넘지 않는다.
# 이 구역을 짓는 동안 한 번 물은 땅 높이. 자국마다 같은 자리를 되풀이해 묻는다.
var known := {}
var known_as := ""

## 벽 속까지 땅 높이를 찾는 일이 오래 걸려, 지난번에 물은 답을 파일에서 꺼낸다. 다 지은 뒤 remember() 를 부른다.
## 땅이 그대로인지는 보행 지도와 걷는 코드, 그리고 상점가 땅을 50cm 마다 견줘 정한다.
func recall(height: Callable) -> void:
	var level := PackedFloat32Array()
	for x in range(490,740):
		for z in range(-250,-100):
			var p := Vector2(x,z)*.5
			if absf(HareSlabs.along(p).y)<9.:
				level.append(height.call(p))
	known_as = HareVault.ticket([get_script(),HareSlabs,HareWalk,HareMarks],[level,FileAccess.get_md5("res://generated/walk.bin")])
	var kept: Variant = HareVault.fetch(known_as) if known_as else null
	if kept!=null:
		known = kept
		known_as = ""

func remember() -> void:
	if known_as:
		HareVault.keep(known_as,known)
		known_as = ""

func crown(p: Vector2,height: Callable,cache: Dictionary) -> float:
	var base := level(p,height,cache)
	var most := base
	for step: Vector2 in [Vector2(.5,0),Vector2(-.5,0),Vector2(0,.5),Vector2(0,-.5),Vector2(.5,.5),Vector2(-.5,.5),Vector2(.5,-.5),Vector2(-.5,-.5)]:
		var near := level(p+step,height,cache)
		if near-base<.07:
			most = maxf(most,near)
	return most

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
func place_prop(key: String,at: Vector3,turn := 0.,tint := "ffffff",size := 1.) -> void:
	waiting.append([key,Transform3D((wall.basis.orthonormalized()*Basis(Vector3.UP,turn)).scaled(Vector3.ONE*size),wall*at),tint])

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
