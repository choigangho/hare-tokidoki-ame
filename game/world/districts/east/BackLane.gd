extends "res://world/districts/east/HighStreet.gd"
## 본통에서 바다 쪽으로 내려가는 뒷골목의 바닥과 공용 도구. 어귀의 벽은 RearWalls.gd, 벽에 달린 물건은 RearGoods.gd에 있다.
## LaneSouth.gd와 LaneShore.gd가 이 파일을 이어받아 남쪽 절반을 만든다.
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
	"ribs": [2,"64503c"],
	"blush": [3,"c5a09d"],
	"flags": [4,"6d6b66"],
	"mossy": [5,"6f6d64"],
	"sill": [6,"77756d"]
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
		if house.id=="B2566":
			face(house,3,BASE)
			south_end()
			close("BackRust_")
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
	var made := HarePictures.keep(ticket,HarePictures.pressed(image,normal))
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

# --- 동쪽 집 남쪽 끝 ------------------------------------------------------

# 온수기, 배관 다발, 흰 벽과 유리문(N310 H090·H135)
func south_end() -> void:
	# 온수기와 계량기, 배관은 LaneSouth.gd의 rust_gear에서 단다.
	b(10.36,1.24,.17,.72,2.36,.06,"b5b1ab")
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

# 가운데는 회색 판석, 양쪽은 이끼 낀 물길, 벽 밑은 한 단 높은 콘크리트 턱이다.
# 폭은 N301·N306 바닥 사진을 위에서 본 그림으로 펴서 쟀다. 발 높이는 그대로라 높낮이를 6 cm 안에서만 준다.
const PAVE := .046
const DITCH := .012
const SHELF := .088
func lane(height: Callable) -> void:
	wall = Transform3D.IDENTITY
	var left := [Vector2(262.87,67.14),Vector2(266.58,53.43),Vector2(267.11,49.75),Vector2(267.9,49.5),Vector2(268.89,44.74)]
	var right := [Vector2(266.517,68.564),Vector2(270.077,57.794),Vector2(270.065,57.046),Vector2(271.625,49.696),Vector2(271.19,49.18),Vector2(272.09,44.74)]
	const STEP := .5
	var cache := {}
	var last := []
	var run := 0.
	var count := 47
	# 스캔한 이끼와 시멘트가 있으면 물길과 턱에 쓰고, 없으면 그려 넣은 무늬를 쓴다.
	var bed: SurfaceTool = null
	if HareScans.ready(["concrete_floor","mud_rocks","concrete_wall","forest_moss"]):
		bed = SurfaceTool.new()
		bed.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count+1:
		var y := lerpf(67.55,44.80,float(i)/count)
		var a := Vector2(edge_x(left,y),-y)
		var c := Vector2(edge_x(right,y),-y)
		var wide := smoothstep(54.5,57.5,y)
		var wave := .018*sin(y*2.7)+.012*sin(y*6.1)
		# 벽에서 턱 끝까지, 물길 끝까지의 거리
		var west := [lerpf(.40,1.05,wide)+wave,lerpf(.70,1.42,wide)]
		var east := [lerpf(.40,.52,wide)-wave,lerpf(.70,.94,wide)]
		var mid := level(a.lerp(c,.5),height,cache)
		# 물러난 동쪽 집(B2567)의 옛 집터가 벽 앞 85 cm까지 남아 있다. 턱을 그 위로 넓혀 덮는다.
		var plinth := 0.
		if y<57.9 and y>49.6:
			var broad := lerpf(1.02,1.24,smoothstep(56.6,57.0,y))
			east = [broad-wave*.3,broad+.20]
			for d: float in [.10,.40,.80]:
				plinth = maxf(plinth,level(c.move_toward(a,d),height,cache)+.014-mid)
			plinth = clampf(plinth,SHELF,.24)
		var row := []
		for item: Array in [[a,SHELF],[a.move_toward(c,west[0]-.03),SHELF],[a.move_toward(c,west[0]),SHELF-.018],[a.move_toward(c,west[0]+.012),DITCH],
				[a.move_toward(c,west[1]),DITCH+.012],[a.move_toward(c,west[1]+.004),PAVE],[a.lerp(c,.5),PAVE],[c.move_toward(a,east[1]+.004),PAVE],
				[c.move_toward(a,east[1]),DITCH+.012],[c.move_toward(a,east[0]+.012),DITCH],[c.move_toward(a,east[0]),SHELF-.018],[c.move_toward(a,east[0]-.03),SHELF],[c,SHELF]]:
			var t: Vector2 = item[0]
			# 벽 밑의 빈 칸과 문턱에 끌려가지 않게 가운데 높이를 따른다.
			var y3 := clampf(level(t,height,cache),mid-.02,mid+.03)+float(item[1])
			if plinth>0. and row.size()>9:
				y3 = mid+plinth-(.018 if row.size()==10 else 0.)
			row.append(Vector3(t.x,y3,t.y))
		if i>0:
			var next := run+(row[6] as Vector3).distance_to(last[6])
			for k in 12:
				var skin := "flags" if k in [5,6] else ("mossy" if k in [2,3,8,9] else "sill")
				# 판석 줄이 어긋나지 않게 가운데에서 잰다.
				var uv := []
				for item: Array in [[row,k,next],[row,k+1,next],[last,k+1,run],[last,k,run]]:
					var edge: Vector3 = item[0][item[1]]
					var spine: Vector3 = item[0][6]
					uv.append(Vector2(signf(float(item[1])-6.)*Vector2(edge.x,edge.z).distance_to(Vector2(spine.x,spine.z))+20.,item[2]))
				if bed and skin!="flags":
					scan_bed(bed,[row[k],row[k+1],last[k+1],last[k]],uv,[k,k+1,k+1,k])
				else:
					quad([row[k],row[k+1],last[k+1],last[k]],uv,skin)
			run = next
		last = row
	if bed:
		bed.generate_normals()
		bed.generate_tangents()
		var node := MeshInstance3D.new()
		node.name = "Back_scan"
		node.mesh = bed.commit()
		node.material_override = HareScans.blend([["concrete_floor",1.6,"f6f0e2",.55,1.4],["mud_rocks",.9,"f4ecdc",.55,1.0],["concrete_wall",1.4,"efeadb",.5,1.0],["forest_moss",.75,"dcd8b4",.52,1.05]])
		add_child(node)
	mouth_gap(right,height,cache)
	# 물길 점검 덮개
	for item: Array in [["manhole_plain",Vector2(268.05,55.1)]]:
		var p: Vector2 = item[1]
		var flat := Vector2(p.x,-p.y)
		gear.put(item[0],Transform3D(Basis(Vector3.UP,.3),Vector3(flat.x,level(flat,height,cache)+PAVE+.002,flat.y)))

# 벽 밑(0)에서 판석(5)까지 이끼와 흙이 끼는 정도. 물길 바닥과 턱 모서리에 이끼가 많다.
const BED_MOSS := [.42,.30,.50,.62,.50,.54]
const BED_SILT := [.10,.0,.0,.46,.40,.10]

# 이끼가 얼룩지게 네모를 잘게 나눈다. at 은 네 귀의 단면 번호다.
func scan_bed(tool: SurfaceTool,points: Array,uv: Array,at: Array) -> void:
	const ALONG := 4
	const ACROSS := 3
	for j in ALONG:
		for i in ACROSS:
			for c: Array in [[0,0],[1,1],[1,0],[0,0],[0,1],[1,1]]:
				var u := float(i+c[0])/ACROSS
				var v := float(j+c[1])/ALONG
				var p := (points[0] as Vector3).lerp(points[1],u).lerp((points[3] as Vector3).lerp(points[2],u),v)
				var q := (uv[0] as Vector2).lerp(uv[1],u).lerp((uv[3] as Vector2).lerp(uv[2],u),v)
				var a := mini(at[0],12-at[0])
				var b := mini(at[1],12-at[1])
				var patchy := .5*sin(p.x*3.1+1.7*sin(p.z*1.9))*sin(p.z*2.3+1.3*sin(p.x*4.1))+.32*sin(p.z*7.3+2.*sin(p.x*6.7))
				tool.set_uv(q)
				tool.set_color(Color(clampf(lerpf(BED_SILT[a],BED_SILT[b],u)-.35*patchy,0.,1.),0.,clampf(lerpf(BED_MOSS[a],BED_MOSS[b],u)+.45*patchy,0.,1.)))
				tool.add_vertex(p)

# 동쪽 벽을 사진대로 물리면서 본통 판석과 골목 바닥 사이에 남은 벽 밑 빈 칸
func mouth_gap(right: Array,height: Callable,cache: Dictionary) -> void:
	var last := []
	for y: float in [68.62,68.35,68.05,67.75,67.45]:
		var c := Vector2(edge_x(right,y),-y)
		var row := []
		for d: float in [0.,1.]:
			var t := c+Vector2(-d,0)
			var h: float = level(c+Vector2(-1.1,0),height,cache)+.006
			row.append(Vector3(t.x,h,t.y))
		if last:
			quad([row[1],row[0],last[0],last[1]],[Vector2(19.,y),Vector2(20.,y),Vector2(20.,y+.3),Vector2(19.,y+.3)],"sill")
		last = row

# 남북으로 내려가는 벽 선의 가로 위치
func edge_x(points: Array,y: float) -> float:
	for i in points.size()-1:
		var a: Vector2 = points[i]
		var c: Vector2 = points[i+1]
		if y>=c.y or i==points.size()-2:
			return lerpf(a.x,c.x,(a.y-y)/(a.y-c.y))
	return points[-1].x
