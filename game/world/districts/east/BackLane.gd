extends "res://world/districts/east/HighStreet.gd"
## 본통에서 바다 쪽으로 내려가는 뒷골목(N301·N306). 두 지점의 사진을 벽 정면도로 펴서 칸을 읽었다.
## 두 사진의 어긋남이 최대 1.5 m라 칸 위치는 겹치는 물건의 가운데로 맞춘 추정값이다.
const BASE := 2.85
const FACE := .13
const TIN := "tin"
const BOARD := "board"
const PINK := "pink"
const MORTAR := "mortar"
const TILE := "tile"
const SLAB := "slab"
const MOSS := "moss"
# 재질: 직접 만든 그림 이름, 그림 한 장의 길이(m), 곱하는 색
const SKINS := {
	TIN: ["p_spandrel",1.4,"7a5b43"],
	BOARD: ["p_siding_wood",2.3,"6e6a70"],
	PINK: ["p_mortar_spray",2.4,"c5a09d"],
	MORTAR: ["p_mortar_old",2.6,"a9a8a4"],
	TILE: ["p_tw_n45_akacha",1.05,"ffd2a8"],
	SLAB: ["paving",1.9,"dfe0dc"],
	MOSS: ["p_conc_broom",1.3,"8f957b"]
}
# 받아 둔 퀵셀 재질. 파일은 재배포할 수 없어 저장소에 없고, 없으면 위의 그림을 쓴다.
const FAB := {TIN: ["rusty_corrugated",2.0,"dba56e"]}
const DARK := "2b2422"
const PVC := "a8a294"
const GREY := "777872"
const STEELY := "97978f"
const LINE_COLOR := "35332f"
var sheets := {}
var feet := PackedVector3Array()
var rods := {}

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	for house: Dictionary in world.houses:
		if house.id=="B2559":
			boards(house,height)
		elif house.id=="B2566":
			rust(house,height)
	mouth(height)
	lane(height)
	skins()

# 벽 좌표의 네모 한 장. 그림은 벽 왼쪽 아래를 원점으로 이어진다.
func clad(x0: float,x1: float,y0: float,y1: float,z: float,skin: String) -> void:
	quad([Vector3(x0,y0,z),Vector3(x1,y0,z),Vector3(x1,y1,z),Vector3(x0,y1,z)],[Vector2(x0,-y0),Vector2(x1,-y0),Vector2(x1,-y1),Vector2(x0,-y1)],skin)

# 앞으로 나온 칸. 앞면과 양 옆을 덮는다.
func bay(x0: float,x1: float,y0: float,y1: float,z0: float,z1: float,skin: String) -> void:
	clad(x0,x1,y0,y1,z1,skin)
	var d := z1-z0
	quad([Vector3(x0,y0,z0),Vector3(x0,y0,z1),Vector3(x0,y1,z1),Vector3(x0,y1,z0)],[Vector2(0,-y0),Vector2(d,-y0),Vector2(d,-y1),Vector2(0,-y1)],skin)
	quad([Vector3(x1,y0,z1),Vector3(x1,y0,z0),Vector3(x1,y1,z0),Vector3(x1,y1,z1)],[Vector2(0,-y0),Vector2(d,-y0),Vector2(d,-y1),Vector2(0,-y1)],skin)

func quad(points: Array,uv: Array,skin: String) -> void:
	if not sheets.has(skin):
		var fresh := SurfaceTool.new()
		fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
		sheets[skin] = fresh
	var tool: SurfaceTool = sheets[skin]
	var size: float = source(skin)[1]
	for k: int in [0,2,1,0,3,2]:
		tool.set_uv((uv[k] as Vector2)/size)
		tool.add_vertex(wall*(points[k] as Vector3))

func fab_path(key: String,channel: String) -> String:
	return ProjectSettings.globalize_path("res://assets/fab/%s_%s.png" % [key,channel])

func source(skin: String) -> Array:
	if FAB.has(skin) and FileAccess.file_exists(fab_path(FAB[skin][0],"Color")):
		return FAB[skin]
	return SKINS[skin]

func skins() -> void:
	for skin: String in sheets:
		var tool: SurfaceTool = sheets[skin]
		tool.generate_normals()
		tool.generate_tangents()
		var from := source(skin)
		var scanned: bool = FAB.has(skin) and from==FAB[skin]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(from[2])
		if skin==TILE:
			mat.albedo_color = Color(1.25,1.10,.74)
		mat.albedo_texture = picture(from[0],"Color",false,scanned)
		mat.normal_enabled = true
		mat.normal_texture = picture(from[0],"Normal" if scanned else "NormalGL",true,scanned)
		if skin==BOARD:
			mat.normal_scale = 2.2
		mat.roughness = .86
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		tool.set_material(mat)
		var node := MeshInstance3D.new()
		node.name = "Back_"+skin
		node.mesh = tool.commit()
		add_child(node)

func picture(key: String,channel: String,normal: bool,scanned: bool) -> Texture2D:
	var path := fab_path(key,channel) if scanned else ProjectSettings.globalize_path("res://assets/textures/gen/%s_%s.png" % [key,channel])
	var ticket := path+("|back" if scanned else "")+("|n" if normal else "")
	var ready := HarePictures.known(ticket)
	if ready:
		return ready
	var image := Image.load_from_file(path)
	if not image:
		push_error("[town] 뒷골목 재질 없음 "+key)
		return null
	if normal and scanned:
		# 언리얼용 법선은 초록 채널이 반대다.
		image.convert(Image.FORMAT_RGB8)
		var data := image.get_data()
		for i in range(1,data.size(),3):
			data[i] = 255-data[i]
		image = Image.create_from_data(image.get_width(),image.get_height(),false,Image.FORMAT_RGB8,data)
	if scanned and not normal:
		# 사진의 벽은 고른 갈색이라 붉은 줄과 회색 줄의 차이를 누른다.
		image.adjust_bcs(1.25,.42,.12)
	image.generate_mipmaps(normal)
	var made := HarePictures.keep(ticket,image)
	made.set_meta("file",path)
	return made

# 벽 앞에 놓인 물건은 걸을 때 막는다.
func stand(x: float,z: float,height: Callable) -> float:
	var p := wall*Vector3(x,0,z)
	var y: float = level(Vector2(p.x,p.z),height,{})
	feet.append(Vector3(p.x,y,p.z))
	return y-wall.origin.y

func window(x: float,y: float,w: float,h: float,z: float,tint: String) -> void:
	b(x,y,z+.02,w+.10,h+.10,.05,tint)
	b(x,y,z+.05,w,h,.02,"3d484c")
	b(x,y,z+.065,.045,h,.03,tint)
	b(x,y-h*.5-.06,z+.06,w+.16,.04,.14,tint)

func hood(x: float,y: float,z: float,w:=.42) -> void:
	rod(Vector3(x-w*.5,y,z+.06),Vector3(x+w*.5,y,z+.06),.13,PVC)
	b(x,y-.07,z+.10,w,.12,.20,"918a7c")

# 둥근 관 한 토막
func rod(from: Vector3,to: Vector3,r: float,tint: String) -> void:
	var a := wall*from
	var c := wall*to
	var up := (c-a).normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x)<.8 else Vector3.UP).normalized()
	if not rods.has(tint):
		rods[tint] = []
	rods[tint].append(Transform3D(Basis(side*r,up*a.distance_to(c),side.cross(up)*r),(a+c)*.5))

func close(label: String) -> void:
	finish_tubes(rods,10)
	rods.clear()
	super.close(label)

func outdoor(x: float,y: float,z: float,w:=.80,h:=.62) -> void:
	b(x,y+h*.5,z,w,h,.30,"aaa89e")
	b(x-w*.14,y+h*.5,z+.155,w*.58,h*.80,.012,"6d7170")
	for k in 6:
		b(x-w*.14,y+h*(.17+.13*k),z+.165,w*.58,.012,.012,"b0b0a8")
	for side: float in [-.36,.36]:
		b(x+w*side,y+.0,z,.07,.06,.32,"55534d")

func pipe(points: Array,r: float,tint: String) -> void:
	for i in points.size()-1:
		rod(points[i],points[i+1]+(points[i+1]-points[i]).normalized()*r,r,tint)

# 전선 다발. 벽을 따라 조금씩 처진다.
func bundle(x0: float,x1: float,y: float,z: float) -> void:
	for k in 4:
		var last := Vector3(x0,y+k*.035,z)
		var count := roundi((x1-x0)/.9)
		for i in range(1,count+1):
			var t := float(i)/count
			var next := Vector3(lerpf(x0,x1,t),y+k*.035-.03*(i%2)-.012*((i+k)%3),z)
			bar(last,next,.016,LINE_COLOR)
			last = next

# --- 서쪽: 자주색 판벽집과 분홍 벽 --------------------------------------

func boards(house: Dictionary,height: Callable) -> void:
	var w := face(house,3,BASE)
	const TOP := 9.75
	const SEAM := 4.46
	clad(-.05,SEAM,3.30,TOP,FACE,PINK)
	clad(SEAM,w+.13,-.35,TOP,FACE,BOARD)
	b(w*.5,TOP+.02,.10,w+.26,.09,.22,"5b5654")
	b((SEAM+w)*.5,-.12,.17,w-SEAM,.30,.10,"6f716a")
	b(SEAM,5.,.16,.05,9.6,.06,"6b5450")
	# 위층 창
	window(2.35,4.72,1.05,.95,FACE,"8d8f8b")
	window(2.35,7.55,1.05,.95,FACE,"8d8f8b")
	b(2.35,5.31,.27,1.4,.05,.30,"9a7f7c")
	for item: Array in [[5.85,4.02,1.35,.92],[9.6,4.95,1.25,.95],[12.6,5.0,1.25,.95],[6.4,7.5,1.3,.95],[9.7,7.5,1.3,.95],[12.6,7.5,1.3,.95]]:
		window(item[0],item[1],item[2],item[3],FACE,"85817c")
		b(item[0],item[1]+item[3]*.5+.12,.27,item[2]+.24,.045,.32,DARK)
	# 물건을 얹은 덧칸. 앞에 온수기가 달렸다.
	bay(6.95,8.25,-.35,3.52,FACE,.50,BOARD)
	b(7.6,3.56,.33,1.46,.07,.50,DARK)
	window(7.72,2.72,.78,.72,.50,"3c3734")
	b(7.22,1.52,.60,.48,.88,.20,"98958d")
	b(7.22,1.84,.705,.34,.05,.012,"4a4a48")
	pipe([Vector3(7.12,1.08,.58),Vector3(7.12,.72,.58),Vector3(6.85,.72,.58)],.03,PVC)
	pipe([Vector3(7.32,1.08,.58),Vector3(7.32,.60,.58),Vector3(8.2,.62,.58)],.022,PVC)
	outdoor(7.55,3.66,.34)
	# 배전반 문과 계량기
	b(9.05,1.42,.15,.92,1.98,.05,"3a2a2b")
	for k in 7:
		b(9.36,.75+k*.2,.18,.13,.05,.012,"b7a877" if k%3 else "9c9a8e")
	b(9.05,2.68,.22,.36,.20,.18,"bcb6a6")
	for item: Array in [[10.35,1.72,.26,.34],[10.85,1.95,.24,.32],[11.0,1.38,.22,.26]]:
		b(item[0],item[1],.22,item[2],item[3],.16,STEELY)
		b(item[0],item[1]+.03,.305,item[2]*.6,item[3]*.4,.012,"53605f")
	pipe([Vector3(8.62,3.3,.17),Vector3(8.62,2.45,.17),Vector3(8.42,2.2,.17),Vector3(8.42,1.3,.17)],.025,GREY)
	pipe([Vector3(9.72,.55,.18),Vector3(9.72,2.2,.18),Vector3(9.98,2.55,.18),Vector3(10.25,2.55,.18)],.035,PVC)
	pipe([Vector3(10.35,1.9,.17),Vector3(10.42,3.3,.17)],.022,PVC)
	pipe([Vector3(10.85,2.1,.17),Vector3(10.85,7.9,.17)],.030,STEELY)
	pipe([Vector3(11.05,3.0,.17),Vector3(11.05,9.4,.17)],.045,PVC)
	bundle(SEAM+.3,11.3,3.55,.20)
	# 가스통 넷과 바닥 실외기 둘
	var tubes := {}
	var saved := wall
	var bottles := []
	for k in 4:
		var x := 10.06+k*.37
		var y := stand(x,.37,height)
		bottles.append(saved*Vector3(x,y,.37))
		pipe([Vector3(x,y+1.36,.37),Vector3(x,y+1.52,.24),Vector3(10.62,1.95,.20)],.009,"6a4a40")
	wall = Transform3D.IDENTITY
	for foot: Vector3 in bottles:
		tube(tubes,foot+Vector3.UP*.60,.172,1.16,"8d9190")
		tube(tubes,foot+Vector3.UP*1.21,.135,.10,"8d9190")
		tube(tubes,foot+Vector3.UP*1.29,.055,.12,"6f7270")
	finish_tubes(tubes,16)
	wall = saved
	b(10.61,.85,.555,1.5,.022,.012,"77746c")
	for x: float in [8.62,9.42]:
		outdoor(x,stand(x,.40,height)+.10,.40,.74,.56)
	# 본통 쪽 낮은 덧칸
	bay(11.75,w+.13,-.35,3.12,FACE,.34,BOARD)
	b(13.02,3.16,.27,2.62,.07,.40,DARK)
	b(13.36,2.62,.35,1.12,.44,.03,"4c5152")
	for y: float in [2.38,2.86]:
		b(13.36,y,.37,1.22,.05,.07,DARK)
	hood(11.98,2.66,.34)
	hood(12.52,2.66,.34)
	pipe([Vector3(11.82,.05,.42),Vector3(11.82,1.27,.42),Vector3(13.45,1.22,.42)],.045,PVC)
	b(13.72,1.62,.345,.36,.30,.012,"d8d6c4")
	b(13.72,1.70,.353,.30,.04,.012,"6b8f86")
	outdoor(12.35,3.22,.33,.86,.66)
	pipe([Vector3(12.9,3.35,.30),Vector3(13.3,3.55,.17),Vector3(13.3,5.9,.17),Vector3(12.95,6.1,.17)],.035,STEELY)
	menu_board(height)
	close("BackBoards_")

# 단팥집 입간판(N306 H180). 붉은 디딤은 TeaDoor.gd에 있다.
func menu_board(height: Callable) -> void:
	var y := stand(4.84,.66,height)
	for side: float in [-1.,1.]:
		piece(wall*Vector3(4.84+side*.085,y+.42,.66),Vector3(.025,.86,.46),"5b4031",wall.basis*Basis(Vector3.BACK,side*.12))
		piece(wall*Vector3(4.84+side*.100,y+.45,.66),Vector3(.012,.66,.38),"26302c",wall.basis*Basis(Vector3.BACK,side*.12))
	flag("本日の甘味\n\nおしるこ\n豆かん\n葛もち",4.84,y+.45,.66,.125,.075,"e6e2d2",0)

# --- 골목 어귀 ----------------------------------------------------------

# 아케이드 처마 밑을 막은 반투명 골판 띠와 기둥의 보행자 표지, 세워 둔 자전거.
# 띠의 두 끝은 N306 H000의 방위와 아케이드 방향으로 구했다. 높이는 눈높이 2 m로 잰 추정값이다.
func mouth(height: Callable) -> void:
	var a := Vector3(263.10,BASE,-66.20)
	var c := Vector3(266.10,BASE,-67.40)
	var x := a.direction_to(c)
	var w := a.distance_to(c)
	wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),a)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(w,.82)
	var film := StandardMaterial3D.new()
	film.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	film.albedo_color = Color(.70,.76,.76,.62)
	film.cull_mode = BaseMaterial3D.CULL_DISABLED
	film.roughness = .55
	sheet.material = film
	var node := MeshInstance3D.new()
	node.name = "BackFilm"
	node.mesh = sheet
	node.transform = wall*Transform3D(Basis.IDENTITY,Vector3(w*.5,5.16,0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var folds := roundi(w/.076)
	for i in folds:
		b((i+.5)*w/folds,5.16,.008,.018,.82,.012,"a9b3b1")
	for y: float in [4.78,5.16,5.54]:
		b(w*.5,y,-.03,w,.035,.035,"4c5552")
	rod(Vector3(-.10,5.66,.04),Vector3(w+.10,5.60,.04),.055,"4a524f")
	pipe([Vector3(-.02,5.62,.06),Vector3(-.02,4.6,.10),Vector3(-.02,3.4,.12)],.040,"8f9a93")
	close("BackFilm_")
	# 기둥의 둥근 보행자 표지. 골목 안쪽을 본다.
	var post := Vector2(263.65,-67.70)
	var out := Vector3(.30,0,.95).normalized()
	x = Vector3.UP.cross(out)
	wall = Transform3D(Basis(x,Vector3.UP,out),Vector3(post.x,level(post,height,{}),post.y))
	disc(Vector3(.0,3.62,.12),.30,.02,"e8e9e6")
	disc(Vector3(.0,3.62,.127),.275,.02,"2d5f9e")
	walker(Vector3(-.08,3.62,.142),.30)
	walker(Vector3(.10,3.58,.142),.22)
	b(.0,3.20,.12,.42,.11,.02,"e8e9e6")
	close("BackSign_")
	wall = Transform3D.IDENTITY
	for item: Array in [[Vector2(262.78,-67.98),.30,"3f5f8a"],[Vector2(263.02,-68.62),.44,"3a3533"]]:
		var flat: Vector2 = item[0]
		var y: float = level(flat,height,{})
		var paint_job := bike_finish()
		(paint_job.P_bike_frame as StandardMaterial3D).albedo_color = Color(item[2] as String)
		prop("bicycle",Vector3(flat.x,y,flat.y),1.,Basis(Vector3.UP,item[1])*Basis(Vector3.RIGHT,.07),paint_job)
		feet.append(Vector3(flat.x,y,flat.y))

# --- 동쪽: 회벽 모퉁이와 갈색 골함석 -------------------------------------

func rust(house: Dictionary,height: Callable) -> void:
	var w := face(house,3,BASE)
	const TOP := 5.66
	const EDGE_X := 4.42
	clad(-.13,EDGE_X,-.35,4.12,FACE,MORTAR)
	clad(-.13,EDGE_X,4.12,TOP,FACE,TIN)
	clad(EDGE_X,w+.05,-.35,TOP,FACE,TIN)
	b(2.15,4.14,.16,4.6,.05,.10,"75736d")
	b(2.15,3.34,.15,4.6,.035,.06,"8b8984")
	# 주황 타일 허리벽
	clad(-.13,2.36,-.35,1.26,.155,TILE)
	clad(3.98,EDGE_X,-.35,1.26,.155,TILE)
	for x: float in [2.36,3.98]:
		b(x,.45,.14,.02,1.62,.035,"8b5a3c")
	pipe([Vector3(.36,-.1,.20),Vector3(.36,3.1,.20)],.040,DARK)
	pipe([Vector3(.62,.0,.17),Vector3(.62,.9,.17),Vector3(.50,1.4,.17),Vector3(.50,2.9,.17)],.012,GREY)
	hood(1.32,2.55,FACE,.46)
	b(1.80,2.10,.14,.16,.06,.03,"5b5852")
	# 반쯤 내린 뒷문과 검은 살
	b(3.17,1.38,.15,1.54,2.56,.06,DARK)
	b(3.17,.80,.19,1.36,1.30,.03,"7d7f7b")
	b(3.17,2.42,.19,1.36,.44,.03,"7d7f7b")
	b(3.17,1.83,.17,1.36,.74,.03,"171413")
	for i in 15:
		b(2.52+i*.093,1.80,.21,.034,.78 if i%2 else .70,.03,"211c1a")
	b(3.17,1.46,.21,1.40,.05,.04,"211c1a")
	b(3.17,-.02,.36,1.75,.24,.46,"8e8f88")
	b(3.17,.10,.36,1.79,.03,.50,"a3a49c")
	piece(wall*Vector3(3.2,2.98,.42),Vector3(2.2,.05,.62),"85847e",wall.basis*Basis(Vector3.RIGHT,.52))
	for x: float in [2.12,4.28]:
		b(x,2.95,.33,.03,.36,.40,"74736d")
	# 계량기와 배선관
	b(4.12,2.15,.21,.24,.30,.14,STEELY)
	b(4.12,1.58,.21,.26,.36,.14,"75807d")
	pipe([Vector3(4.08,3.3,.17),Vector3(4.08,.2,.17)],.018,PVC)
	pipe([Vector3(4.30,3.1,.17),Vector3(4.30,.0,.17)],.022,PVC)
	b(4.56,1.62,.15,.10,.52,.012,"2f5d4c")
	# 골함석의 세로 골
	for i in 30:
		b(EDGE_X+.12+i*.232,(TOP-.35)*.5,.14,.026,TOP+.33,.030,"4d3a29")
	# 골함석의 이음과 덧댄 조각
	for y: float in [2.24,4.0]:
		b((EDGE_X+w)*.5,y,.15,w-EDGE_X,.022,.035,"4b3524")
	for item: Array in [[6.0,2.92,.72,.32],[9.0,.62,.5,.9]]:
		b(item[0],item[1],.15,item[2],item[3],.02,"2d2724")
	b((EDGE_X+w)*.5,-.16,.19,w-EDGE_X,.34,.14,"6e7068")
	pipe([Vector3(5.72,2.74,.21),Vector3(5.72,.92,.21),Vector3(6.22,.88,.21),Vector3(6.22,.0,.21)],.052,"b9b4a6")
	pipe([Vector3(8.02,3.5,.17),Vector3(8.02,.14,.17),Vector3(6.3,.16,.17)],.018,GREY)
	outdoor(5.35,stand(5.35,.40,height)+.10,.40,.76,.56)
	# 살창
	b(8.90,2.56,.15,1.32,.90,.05,"3a2c22")
	b(8.90,2.56,.18,1.20,.78,.02,"2a3032")
	for i in 11:
		b(8.36+i*.108,2.56,.22,.034,.86,.03,"33251d")
	for y: float in [2.14,2.98]:
		b(8.90,y,.22,1.30,.045,.05,"33251d")
	south_end()
	for item: Array in [[6.15,4.86,1.6,.82],[9.9,4.9,.9,.8]]:
		window(item[0],item[1],item[2],item[3],FACE,"3b332d")
		b(item[0],item[1]+item[3]*.5+.10,.28,item[2]+.3,.045,.34,DARK)
	bundle(.3,w,3.50,.21)
	close("BackRust_")
	# 벽에 붙어 선 전봇대
	var y := stand(8.60,.34,height)
	var foot := wall*Vector3(8.60,y,.34)
	var saved := wall
	wall = Transform3D.IDENTITY
	var tubes := {}
	tube(tubes,foot+Vector3.UP*4.1,.095,8.2,"8f8f89")
	for h: float in [2.2,4.4,6.3]:
		tube(tubes,foot+Vector3.UP*h,.101,.05,"5d5f5c")
	finish_tubes(tubes,16)
	wall = saved
	b(8.60,7.4,.34,.10,.10,1.1,"6b6f6c")
	close("BackPole_")

# 온수기, 배관 다발, 흰 벽과 유리문(N310 H090·H135)
func south_end() -> void:
	b(9.13,1.86,.24,.44,.62,.22,"c9c8be")
	b(9.13,2.05,.355,.34,.035,.012,"4a4a48")
	b(9.13,1.62,.355,.30,.05,.012,"8d8d86")
	b(9.28,1.70,.357,.09,.05,.010,"a4372f")
	for x: float in [9.02,9.10,9.24]:
		pipe([Vector3(x,1.55,.24),Vector3(x,-.05,.22)],.026,PVC)
	b(9.50,1.98,.22,.19,.26,.15,"b5b3a7")
	b(9.50,2.02,.30,.12,.09,.012,"4d5554")
	pipe([Vector3(9.50,3.3,.18),Vector3(9.50,.3,.18)],.018,STEELY)
	pipe([Vector3(9.68,-.05,.20),Vector3(9.68,3.08,.20),Vector3(10.05,3.12,.20),Vector3(10.05,3.62,.20),Vector3(10.7,3.62,.20)],.042,PVC)
	pipe([Vector3(9.79,-.05,.20),Vector3(9.79,2.92,.20),Vector3(10.6,2.98,.20),Vector3(10.6,3.9,.20)],.036,PVC)
	b(10.36,1.24,.17,.72,2.36,.06,"b5b1ab")
	b(10.36,1.30,.27,.40,.30,.15,"2a2826")
	b(10.36,1.42,.35,.40,.03,.02,"4a4744")
	b(10.10,2.24,.21,.14,.08,.012,"3d5a86")
	hood(10.56,2.30,.20,.13)
	b(11.02,1.22,.17,.62,2.32,.06,DARK)
	b(11.02,1.40,.20,.50,1.76,.02,"53605d")
	for i in 3:
		b(10.86+i*.16,1.40,.22,.022,1.76,.02,DARK)
	for i in 6:
		b(11.02,.56+i*.34,.22,.50,.022,.02,DARK)
	b(10.75,1.52,.23,.05,.30,.05,"6d4630")
	piece(wall*Vector3(10.7,2.66,.40),Vector3(1.55,.05,.58),"353838",wall.basis*Basis(Vector3.RIGHT,.34))
	b(11.0,-.02,.36,.66,.20,.44,"84847c")

# --- 바닥 ---------------------------------------------------------------

# 양쪽 벽 밑은 이끼 낀 콘크리트, 가운데는 물길을 덮은 회색 판석이다.
func lane(height: Callable) -> void:
	wall = Transform3D.IDENTITY
	var left := [Vector2(262.87,67.14),Vector2(266.58,53.43),Vector2(267.11,49.75),Vector2(267.9,49.5),Vector2(268.89,44.74)]
	var right := [Vector2(265.82,68.28),Vector2(269.38,57.51),Vector2(269.38,56.9),Vector2(270.94,49.55),Vector2(271.19,49.18),Vector2(272.09,44.74)]
	const STEP := .5
	const GUTTER := .52
	var cache := {}
	var last := []
	var run := 0.
	var count := 47
	for i in count+1:
		var y := lerpf(67.55,44.80,float(i)/count)
		var a := Vector2(edge_x(left,y),-y)
		var c := Vector2(edge_x(right,y),-y)
		var row := []
		for t: Vector2 in [a,a.move_toward(c,GUTTER),a.lerp(c,.4),a.lerp(c,.6),c.move_toward(a,GUTTER),c]:
			# 디딤돌과 문턱 위로 올라타지 않게 가운데 높이를 넘기지 않는다.
			var top := level(a.lerp(c,.5),height,cache)+.03
			row.append(Vector3(t.x,minf(level(t,height,cache),top)+.022,t.y))
		if i>0:
			var next := run+(row[2] as Vector3).distance_to(last[2])
			for k in 5:
				var skin := MOSS if k==0 or k==4 else SLAB
				var u0 := a.distance_to(Vector2(row[k].x,row[k].z))
				var u1 := a.distance_to(Vector2(row[k+1].x,row[k+1].z))
				quad([row[k],row[k+1],last[k+1],last[k]],[Vector2(u0,next),Vector2(u1,next),Vector2(u1,run),Vector2(u0,run)],skin)
			run = next
		last = row
	# 물길 점검 덮개
	for p: Vector2 in [Vector2(265.75,63.6),Vector2(268.05,55.1)]:
		var flat := Vector2(p.x,-p.y)
		var tubes := {}
		tube(tubes,Vector3(flat.x,level(flat,height,cache)+.022,flat.y),.30,.012,"4c4d49")
		tube(tubes,Vector3(flat.x,level(flat,height,cache)+.026,flat.y),.25,.012,"5d5e58")
		finish_tubes(tubes,24)
	close("BackLids_")

# 남북으로 내려가는 벽 선의 가로 위치
func edge_x(points: Array,y: float) -> float:
	for i in points.size()-1:
		var a: Vector2 = points[i]
		var c: Vector2 = points[i+1]
		if y>=c.y or i==points.size()-2:
			return lerpf(a.x,c.x,(a.y-y)/(a.y-c.y))
	return points[-1].x
