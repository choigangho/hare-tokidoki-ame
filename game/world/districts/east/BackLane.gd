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
# AlleyWall.gdshader로 그리는 면: 무늬 번호와 바탕색
const DRAWN := {
	"lap": [0,"41383a"],
	"plaster": [1,"9b9b97"],
	"ribs": [2,"665240"],
	"blush": [3,"c5a09d"],
	"flags": [4,"8f8c84"],
	"mossy": [5,"85837a"]
}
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
var gear: HareStreetProps

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	gear = HareStreetProps.new()
	add_child(gear)
	for house: Dictionary in world.houses:
		if house.id=="B2559":
			boards(house,height)
		elif house.id=="B2566":
			rust(house,height)
	mouth(height)
	lane(height)
	skins()
	gear.finish()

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
	var size: float = 1. if DRAWN.has(skin) else source(skin)[1]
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
		if DRAWN.has(skin):
			var drawn := ShaderMaterial.new()
			drawn.shader = preload("res://shaders/AlleyWall.gdshader")
			drawn.set_shader_parameter("kind",DRAWN[skin][0])
			drawn.set_shader_parameter("tint",Color(DRAWN[skin][1] as String))
			drawn.set_shader_parameter("grain",grain)
			tool.set_material(drawn)
			var sheet := MeshInstance3D.new()
			sheet.name = "Back_"+skin
			sheet.mesh = tool.commit()
			add_child(sheet)
			continue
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
	return HarePictures.keep(ticket,image)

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

# --- 거리 소품으로 다는 것 ------------------------------------------------

# 함께 쓰는 거리 소품을 벽 좌표에 단다.
func hang(key: String,x: float,y: float,z: float,tint:="ffffff",turn:=0.) -> void:
	gear.put(key,wall*Transform3D(Basis(Vector3.UP,turn),Vector3(x,y,z)),tint)

# 꺾이는 곳이 둥근 관
func conduit(points: Array,r: float,tint: String) -> void:
	var line := []
	for p: Vector3 in points:
		line.append(wall*p)
	gear.pipe(line,r,tint,r>.015,8 if r<.03 else 12)

# 벽 고정쇠 사이로 늘어진 전선 다발
func cables(x0: float,x1: float,y: float,z: float,count:=5) -> void:
	var clips := maxi(1,roundi((x1-x0)/1.5))
	for k in count:
		for i in clips:
			var a := wall*Vector3(lerpf(x0,x1,float(i)/clips),y+k*.030,z+.012*(k%2))
			var c := wall*Vector3(lerpf(x0,x1,(i+1.)/clips),y+k*.030,z+.012*(k%2))
			gear.wire(a,c,.012+.014*((i*3+k*5)%4),.013 if k%3 else .020)
	for i in clips+1:
		b(lerpf(x0,x1,float(i)/clips),y+count*.015,z-.01,.035,count*.034+.03,.05,"6d6c66")

# 앞이 둥근 환풍기 덮개
func bonnet(x: float,y: float,z: float,w:=.40,tint:="b9b09a") -> void:
	var side := [Vector2(0,.17),Vector2(.06,.168),Vector2(.13,.145),Vector2(.19,.10),Vector2(.225,.04),Vector2(.235,-.05),Vector2(.235,-.13)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in side.size()-1:
		var p: Vector2 = side[i]
		var q: Vector2 = side[i+1]
		var out := Vector3(0,q.x-p.x,p.y-q.y).normalized()
		face_of(tool,[Vector3(-w*.5,p.y,p.x),Vector3(w*.5,p.y,p.x),Vector3(w*.5,q.y,q.x),Vector3(-w*.5,q.y,q.x)],out)
		for s: float in [-1.,1.]:
			var foot := Vector3(s*w*.5,-.13,0)
			face_of(tool,[foot,Vector3(s*w*.5,p.y,p.x),Vector3(s*w*.5,q.y,q.x)],Vector3(s,0,0))
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = part_material(tint)
	node.transform = wall*Transform3D(Basis.IDENTITY,Vector3(x,y,z))
	node.visibility_range_end = 60.
	add_child(node)
	b(x,y+.02,z+.006,w+.05,.40,.014,"8f887a")
	b(x,y-.125,z+.11,w-.03,.012,.20,"2b2826")

# 볼록한 다각형 한 장. 보이는 쪽은 out이다.
func face_of(tool: SurfaceTool,points: Array,out: Vector3) -> void:
	for i in range(1,points.size()-1):
		var tri := [points[0],points[i],points[i+1]]
		if ((tri[1] as Vector3)-(tri[0] as Vector3)).cross((tri[2] as Vector3)-(tri[0] as Vector3)).dot(out)>0:
			tri.reverse()
		for p: Vector3 in tri:
			tool.set_normal(out)
			tool.add_vertex(p)

# 알루미늄 미닫이창 두 짝. 창살이 밖으로 나오고 안쪽에 젖빛 유리가 있다.
func slider(x: float,y: float,w: float,h: float,z: float,tint:="646663") -> void:
	b(x,y,z+.012,w,h,.02,"4a5250")
	for s: float in [-1.,1.]:
		b(x+s*(w*.5+.018),y,z+.035,.045,h+.08,.08,tint)
		b(x,y+s*(h*.5+.018),z+.035,w+.08,.045,.08,tint)
		# 왼짝이 바깥 홈을 탄다.
		var d := z+(.052 if s<0 else .030)
		var c := x+s*w*.25
		for e: float in [-1.,1.]:
			b(c+e*(w*.25-.012),y,d,.030,h,.022,tint)
			b(c,y+e*(h*.5-.018),d,w*.5,.034,.022,tint)
	b(x,y-h*.5-.055,z+.06,w+.14,.028,.15,tint)

# --- 서쪽: 자주색 판벽집과 분홍 벽 --------------------------------------

func boards(house: Dictionary,height: Callable) -> void:
	var w := face(house,3,BASE)
	const TOP := 9.75
	const SEAM := 4.46
	clad(-.05,SEAM,3.30,TOP,FACE,"blush")
	clad(SEAM,w+.13,-.35,TOP,FACE,"lap")
	b(w*.5,TOP+.02,.10,w+.26,.09,.22,"5b5654")
	b((SEAM+w)*.5,-.12,.17,w-SEAM,.30,.10,"6f716a")
	b(SEAM,5.,.16,.05,9.6,.06,"6b5450")
	# 위층 창
	slider(2.35,4.72,1.05,.95,FACE)
	slider(2.35,7.55,1.05,.95,FACE)
	b(2.35,5.31,.27,1.4,.05,.30,"9a7f7c")
	for item: Array in [[5.85,4.02,1.35,.92],[9.6,4.95,1.25,.95],[12.6,5.0,1.25,.95],[6.4,7.5,1.3,.95],[9.7,7.5,1.3,.95],[12.6,7.5,1.3,.95]]:
		slider(item[0],item[1],item[2],item[3],FACE)
		b(item[0],item[1]+item[3]*.5+.12,.27,item[2]+.24,.045,.32,DARK)
	# 물건을 얹은 덧칸. 앞에 온수기가 달렸다(N306 H225).
	bay(6.95,8.25,-.35,3.52,FACE,.50,"lap")
	b(7.6,3.56,.33,1.50,.05,.52,DARK)
	b(7.6,3.525,.575,1.50,.09,.03,"3a3134")
	for x: float in [6.97,8.23]:
		b(x,1.6,.505,.05,3.86,.025,"3b2f33")
	slider(7.60,2.72,.86,.70,.50,"858884")
	b(7.6,3.18,.56,1.06,.04,.16,DARK)
	hang("heater",7.22,.74,.50)
	conduit([Vector3(7.30,.76,.62),Vector3(7.30,.56,.62),Vector3(7.02,.54,.60)],.030,PVC)
	conduit([Vector3(7.36,.80,.58),Vector3(7.62,.80,.535),Vector3(8.10,.76,.535),Vector3(8.20,.98,.535),Vector3(8.20,2.0,.535)],.013,PVC)
	conduit([Vector3(6.98,2.06,.53),Vector3(8.24,2.06,.53)],.017,STEELY)
	conduit([Vector3(7.86,.66,.60),Vector3(8.20,.62,.60),Vector3(8.20,.02,.60)],.040,PVC)
	hang("ac_round",7.50,3.585,.24,"cfcabb")
	# 왼쪽 위를 비스듬히 지나는 굵은 배기관(N306 H225)
	conduit([Vector3(4.62,3.18,.20),Vector3(6.92,3.30,.20)],.022,PVC)
	conduit([Vector3(4.62,3.27,.20),Vector3(6.92,3.40,.20)],.014,GREY)
	conduit([Vector3(5.05,4.72,.34),Vector3(6.42,5.02,.30)],.070,"a39a86")
	conduit([Vector3(6.42,5.02,.30),Vector3(6.62,4.82,.22),Vector3(6.72,3.62,.20)],.028,PVC)
	# 계량기를 모은 철문. 경첩과 손잡이, 칸마다 붙은 이름표
	b(9.05,1.42,.145,.98,2.04,.03,"2c2325")
	b(9.05,1.42,.168,.92,1.98,.03,"43333a")
	for x: float in [8.59,9.51]:
		b(x,1.42,.186,.018,1.98,.012,"30262a")
	for y: float in [.62,2.20]:
		b(8.60,y,.195,.035,.13,.025,"6b6262")
	b(9.10,1.36,.192,.05,.12,.02,"8d8a82")
	for k in 6:
		for c in 2:
			b(9.24+c*.17,.98+k*.20,.186,.12,.035,.006,"b7a877" if (k+c)%3 else "8f8c80")
			b(9.24+c*.17,.90+k*.20,.186,.085,.075,.004,"251e21")
	bonnet(9.12,2.74,FACE,.34)
	b(8.72,2.98,.145,.11,.11,.02,"b9b5a8")
	# 전기 계량기 셋과 어두운 단자함
	hang("meter_box",10.42,2.02,FACE)
	hang("meter_box",11.02,2.06,FACE,"dcd8cc")
	hang("meter_dial",10.72,1.62,FACE)
	b(10.12,1.62,.20,.20,.24,.14,"4e5355")
	b(10.12,1.75,.21,.22,.02,.17,"3f4446")
	for x: float in [8.36,8.50]:
		b(x,1.98,.20,.12,.20,.14,"3a3436")
		b(x,2.09,.21,.13,.02,.16,"2a2527")
	b(8.40,2.36,.20,.17,.24,.13,"4a4240")
	conduit([Vector3(8.40,3.55,.17),Vector3(8.40,2.48,.17)],.018,PVC)
	conduit([Vector3(8.86,3.42,.17),Vector3(8.86,2.72,.17),Vector3(8.62,2.44,.17),Vector3(8.62,1.96,.17)],.024,GREY)
	conduit([Vector3(9.70,.22,.18),Vector3(9.70,1.95,.18),Vector3(9.80,2.42,.18),Vector3(10.18,2.62,.18)],.032,PVC)
	conduit([Vector3(9.74,.78,.17),Vector3(10.16,.82,.17),Vector3(10.16,1.50,.17)],.014,PVC)
	conduit([Vector3(10.42,2.44,.17),Vector3(10.42,3.36,.17),Vector3(9.30,3.44,.17)],.015,PVC)
	conduit([Vector3(10.80,2.40,.17),Vector3(10.80,7.9,.17)],.024,STEELY)
	conduit([Vector3(11.36,.0,.18),Vector3(11.36,9.4,.18)],.040,PVC)
	conduit([Vector3(9.16,3.62,.17),Vector3(9.16,6.8,.17)],.026,PVC)
	conduit([Vector3(9.30,3.62,.17),Vector3(9.30,6.8,.17)],.018,STEELY)
	cables(SEAM+.3,11.6,3.62,.19,6)
	# 가스통 넷과 바닥 실외기 둘
	for x: float in [10.22,11.14]:
		for side: float in [-.22,.22]:
			stand(x+side,.37,height)
		hang("gas_pair",x,stand(x,.37,height),FACE+.02)
	for item: Array in [[8.66,"ac_slat","ffffff"],[9.46,"ac_round","ffffff"]]:
		var x: float = item[0]
		var y := stand(x,.40,height)
		hang("ac_blocks",x,y,.24)
		hang(item[1],x,y+.075,.26,item[2])
	# 본통 쪽 낮은 덧칸(N301 H225)
	bay(11.75,w+.13,-.35,3.12,FACE,.34,"lap")
	b(13.02,3.16,.27,2.66,.05,.42,DARK)
	b(13.02,3.115,.475,2.66,.08,.03,"3a3134")
	b(11.77,1.4,.345,.05,3.4,.025,"3b2f33")
	b(w+.09,1.4,.345,.08,3.4,.03,"2f2729")
	# 가로로 긴 어두운 미닫이창
	b(13.30,2.62,.345,1.36,.50,.02,"1f2223")
	slider(13.30,2.62,1.30,.44,.34,"4a3f40")
	conduit([Vector3(12.66,2.46,.44),Vector3(13.90,2.46,.44)],.012,GREY)
	bonnet(12.02,2.64,.34,.34)
	bonnet(12.46,2.68,.34,.44)
	conduit([Vector3(11.86,-.05,.42),Vector3(11.86,1.30,.42),Vector3(13.35,1.24,.42)],.042,"c9bf9f")
	conduit([Vector3(13.46,1.18,.37),Vector3(13.46,.12,.37),Vector3(13.86,-.10,.37)],.016,GREY)
	b(13.46,1.20,.375,.05,.06,.04,"77746c")
	# 벽보. 글자 대신 줄만 넣었다.
	b(13.86,1.62,.345,.36,.30,.010,"d8d6c4")
	b(13.86,1.725,.352,.32,.05,.004,"6b8f86")
	for k in 5:
		b(13.84-(k%2)*.02,1.665-k*.034,.352,.28-.05*(k%3),.010,.004,"8b8f88")
	b(13.96,1.53,.352,.08,.06,.004,"b98f5a")
	hang("ac_round",12.35,3.185,.20,"d6d2c4")
	conduit([Vector3(12.80,3.40,.30),Vector3(13.05,3.45,.17),Vector3(13.05,5.70,.17)],.030,STEELY)
	conduit([Vector3(13.95,3.75,.18),Vector3(13.95,4.30,.18),Vector3(12.95,4.62,.18),Vector3(12.95,6.60,.18)],.038,"8d9499")
	cables(11.9,w+.05,3.32,.19,4)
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
	# 기둥에 기대 둔 자전거 셋(N301 H270)
	for item: Array in [[Vector2(262.78,-67.98),.30,"8f8f8c"],[Vector2(263.02,-68.62),.44,"3a3533"],[Vector2(262.20,-68.42),.20,"6b4a44"]]:
		var flat: Vector2 = item[0]
		var y: float = level(flat,height,{})
		gear.put("bike_city",Transform3D(Basis(Vector3.UP,item[1]),Vector3(flat.x,y,flat.y)),item[2])
		feet.append(Vector3(flat.x,y,flat.y))
	# 기둥에 단 노랑과 회색 천 깃발. 무늬는 지어냈다.
	wall = Transform3D(Basis(x,Vector3.UP,out),Vector3(post.x,level(post,height,{}),post.y))
	bar(Vector3(-.05,3.02,.0),Vector3(-.74,3.02,.0),.022,"a7aaa5")
	for k in 6:
		b(-.15-k*.095,2.58+.004*sin(k*2.1),.012*sin(k*1.7),.097,.86,.010,"c9a437" if k in [0,1,5] else "7d8388")
	b(-.39,2.32,.0,.58,.15,.022,"c9a437")
	close("BackFlag_")
	wall = Transform3D.IDENTITY

# --- 동쪽: 회벽 모퉁이와 갈색 골함석 -------------------------------------

func rust(house: Dictionary,height: Callable) -> void:
	var w := face(house,3,BASE)
	const TOP := 5.66
	const EDGE_X := 4.42
	clad(-.13,EDGE_X,-.35,4.12,FACE,"plaster")
	clad(-.13,EDGE_X,4.12,TOP,FACE,"ribs")
	clad(EDGE_X,w+.05,-.35,TOP,FACE,"ribs")
	b(2.15,4.14,.16,4.6,.05,.10,"75736d")
	# 주황 타일 허리벽
	clad(-.13,2.36,-.35,1.26,.155,TILE)
	clad(3.98,EDGE_X,-.35,1.26,.155,TILE)
	b(1.115,1.268,.145,2.49,.018,.035,"a9a59a")
	for x: float in [2.36,3.98]:
		b(x,.45,.14,.02,1.62,.035,"8b5a3c")
	# 모퉁이 홈통과 가는 전선관, 벽을 따라 기운 굵은 관(N301 H090)
	conduit([Vector3(.36,-.1,.20),Vector3(.36,2.95,.20)],.042,DARK)
	b(.36,1.55,.20,.11,.035,.10,"3a3532")
	conduit([Vector3(.66,.0,.17),Vector3(.62,.9,.17),Vector3(.50,1.5,.17),Vector3(.50,2.95,.17)],.011,GREY)
	b(.54,3.06,.17,.12,.14,.08,"8a8578")
	conduit([Vector3(.70,4.0,.19),Vector3(.98,3.72,.19),Vector3(1.70,3.62,.19),Vector3(4.3,3.34,.19)],.036,"8b8984")
	conduit([Vector3(1.62,3.20,.165),Vector3(4.2,3.02,.165)],.012,GREY)
	bonnet(1.36,2.62,FACE,.44)
	hang("vent_round",1.76,2.50,FACE)
	b(1.95,2.02,.14,.15,.05,.03,"5b5852")
	# 반쯤 내린 뒷문과 검은 살
	b(3.17,1.38,.15,1.54,2.56,.06,DARK)
	b(3.17,.80,.19,1.36,1.30,.03,"0#85867f")
	b(3.17,2.42,.19,1.36,.44,.03,"0#85867f")
	b(3.17,1.83,.17,1.36,.74,.03,"171413")
	for i in 15:
		b(2.52+i*.093,1.80,.21,.030,.78 if i%2 else .70,.03,"211c1a")
	for y: float in [1.46,2.12]:
		b(3.17,y,.21,1.40,.04,.04,"211c1a")
	b(3.17,-.02,.36,1.75,.24,.46,"2#8e8f88")
	# 디딤 윗면의 작은 타일
	b(3.17,.10,.36,1.79,.03,.50,"5#b4b5ad")
	# 셔터 함
	b(3.17,2.98,.36,1.98,.34,.46,"2#8b8a83")
	piece(wall*Vector3(3.17,2.86,.60),Vector3(2.02,.03,.20),"6f6e68",wall.basis*Basis(Vector3.RIGHT,.75))
	b(3.17,3.17,.37,2.04,.03,.52,"6f6e68")
	# 계량기와 배선관
	hang("meter_box",4.20,2.12,FACE)
	b(4.18,1.42,.20,.26,.36,.13,"66717a")
	b(4.18,1.61,.21,.28,.02,.16,"535d66")
	conduit([Vector3(4.10,3.3,.165),Vector3(4.10,2.5,.165)],.014,PVC)
	conduit([Vector3(4.24,3.5,.165),Vector3(4.24,2.5,.165)],.018,PVC)
	conduit([Vector3(4.16,1.24,.165),Vector3(4.16,.0,.165)],.018,PVC)
	conduit([Vector3(4.36,3.4,.165),Vector3(4.36,.0,.165)],.014,PVC)
	# 초록 번지판. 글은 흐려서 비웠다.
	b(4.60,1.78,.175,.11,.66,.012,"2f5d4c")
	for k in 6:
		b(4.60,2.00-k*.095,.183,.045,.055,.004,"c4cbbd")
	# 골함석 위의 덧댄 조각과 벽 밑
	b(6.05,2.92,.150,.78,.34,.018,"2b2a29")
	b((EDGE_X+w)*.5,-.16,.19,w-EDGE_X,.34,.14,"2#6e7068")
	conduit([Vector3(5.72,2.74,.21),Vector3(5.72,.72,.21),Vector3(6.24,.80,.21),Vector3(6.24,.42,.21)],.050,"cbbdb4")
	b(5.72,2.76,.21,.13,.08,.13,"cbbdb4")
	conduit([Vector3(8.02,3.5,.17),Vector3(8.02,.20,.17),Vector3(6.6,.06,.17)],.017,"7c858c")
	conduit([Vector3(4.62,2.86,.17),Vector3(6.5,2.98,.17),Vector3(8.9,2.78,.17)],.016,"8d8f8c")
	b(8.02,3.02,.19,.12,.14,.09,"7c858c")
	var cool := stand(5.35,.40,height)
	hang("ac_blocks",5.35,cool,.24)
	hang("ac_slat",5.35,cool+.075,.26,"d8d3c6")
	# 살창
	b(8.90,2.56,.15,1.32,.90,.05,"3a2c22")
	b(8.90,2.56,.18,1.20,.78,.02,"4a5250")
	for i in 11:
		b(8.36+i*.108,2.56,.22,.030,.86,.03,"33251d")
	for y: float in [2.14,2.98]:
		b(8.90,y,.22,1.30,.045,.05,"33251d")
	south_end()
	for item: Array in [[6.15,4.86,1.6,.82],[9.9,4.9,.9,.8]]:
		slider(item[0],item[1],item[2],item[3],FACE,"5a5049")
		b(item[0],item[1]+item[3]*.5+.10,.28,item[2]+.3,.045,.34,DARK)
	cables(.9,w,3.72,.20,5)
	close("BackRust_")
	# 벽에 붙어 선 전봇대. 북쪽 상점가 처마로 선이 간다.
	var y := stand(8.60,.34,height)
	var top := wall*Vector3(8.60,y,.34)
	var saved := wall
	wall = Transform3D.IDENTITY
	var tubes := {}
	tube(tubes,top+Vector3.UP*4.1,.095,8.2,"8f8f89")
	for h: float in [1.25,2.2,4.4,6.3]:
		tube(tubes,top+Vector3.UP*h,.101,.05,"5d5f5c")
	# 노랑 검정 띠와 번호표
	for k in 4:
		tube(tubes,top+Vector3.UP*(.66+k*.11),.099,.11,"b5922f" if k%2 else "2c2b29")
	tube(tubes,top+Vector3.UP*2.55,.099,.26,"c8c9c4")
	finish_tubes(tubes,16)
	wall = saved
	b(8.60,7.4,.34,.10,.10,1.1,"6b6f6c")
	for z: float in [-.12,.80]:
		b(8.60,7.49,z,.06,.10,.06,"d7d6cf")
	close("BackPole_")
	for k in 3:
		gear.wire(top+Vector3.UP*(7.05-k*.30),wall*Vector3(.2,5.40-k*.12,.22),.22+.06*k,.016)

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
				var skin := "mossy" if k==0 or k==4 else "flags"
				var u0 := a.distance_to(Vector2(row[k].x,row[k].z))
				var u1 := a.distance_to(Vector2(row[k+1].x,row[k+1].z))
				quad([row[k],row[k+1],last[k+1],last[k]],[Vector2(u0,next),Vector2(u1,next),Vector2(u1,run),Vector2(u0,run)],skin)
			run = next
		last = row
	# 물길 점검 덮개
	for p: Vector2 in [Vector2(265.75,63.6),Vector2(268.05,55.1)]:
		var flat := Vector2(p.x,-p.y)
		gear.put("manhole_plain",Transform3D(Basis(Vector3.UP,.3),Vector3(flat.x,level(flat,height,cache)+.024,flat.y)))

# 남북으로 내려가는 벽 선의 가로 위치
func edge_x(points: Array,y: float) -> float:
	for i in points.size()-1:
		var a: Vector2 = points[i]
		var c: Vector2 = points[i+1]
		if y>=c.y or i==points.size()-2:
			return lerpf(a.x,c.x,(a.y-y)/(a.y-c.y))
	return points[-1].x
