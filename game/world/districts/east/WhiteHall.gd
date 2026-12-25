extends "res://world/districts/east/HighStreet.gd"
## 본통 서쪽 어귀의 흰 건물(B2557). 유리 벽, 앞으로 나온 2층 띠, 서쪽 끝의 높은 탑.
## 앞면 치수는 N264·N268·N272·N293·N295 사진에서 읽었다. 옆면과 뒷면의 창은 추정이다.
const WHITE := "2#aeb4b9"
const SHADE := "2#979c9f"
const BRONZE := "2b2320"
const GLASS := "glass"
const STONE := "2#8d8b85"
const STEP := "2#5d5b57"
const RUSTY := "3b2920"
const TEAL := "1d5a58"
const TOP := 12.2
const TOWER := 19.4
const EAVE := 7.2
const LIP := 8.05
const REACH := 1.5
# 서쪽 탑의 가운데와 폭(N293 H135)
const TOWER_X := 13.1
const TOWER_W := 3.2
const FRAME := "3a312d"
const LEFT := 1.0
var feet := PackedVector3Array()
var marks: HareMarks

func part_material(tint: String) -> Material:
	if tint!=GLASS:
		return super.part_material(tint)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("38443c")
	mat.metallic = .3
	mat.metallic_specular = .9
	mat.roughness = .09
	return mat

func build(world: Dictionary,village: Node3D,_height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	for house: Dictionary in world.houses:
		if house.id=="B2557":
			shell(house)
			var w := face(house,8,house.z)
			front(w)
			tower()
			entrance(w)
			weather(w)
			close("WhiteHall_")
			return
	push_error("[town] 흰 건물 집터 B2557 없음")

# 벽면마다 흰 벽을 덧대고 지붕을 한 층 높인다. 동쪽 골목의 1층은 원래 문과 화분을 남긴다.
func shell(house: Dictionary) -> void:
	for side in 10:
		var w := face(house,side,house.z)
		var low := 3.05 if side==9 else -.1
		b(w*.5,(TOP+low)*.5,.03,w+.10,TOP-low,.10,WHITE)
		b(w*.5,TOP+.03,-.10,w+.10,.06,.38,SHADE)
		if side in [0,4,9]:
			var count := int(w/3.3)
			for i in count:
				for y: float in [4.6,7.9]:
					slot(w*(i+.5)/count,y,1.45,1.05)
		# 벽마다 틀이 다르므로 무늬가 이어지도록 따로 묶는다.
		close("HallShell%d_" % side)
	var flat := PackedVector2Array()
	for i in 10:
		flat.append(Vector2(house.poly[i][0],-float(house.poly[i][1])))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in Geometry2D.triangulate_polygon(flat):
		tool.set_normal(Vector3.UP)
		tool.add_vertex(Vector3(flat[k].x,house.z+TOP-.35,flat[k].y))
	var roof := MeshInstance3D.new()
	roof.name = "HallRoof"
	roof.mesh = tool.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("8f908b")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	roof.material_override = mat
	add_child(roof)

func slot(x: float,y: float,w: float,h: float) -> void:
	b(x,y,.085,w,h,.02,GLASS)
	b(x,y,.10,.05,h,.03,"77797a")
	for side: float in [-1.,1.]:
		b(x+side*w*.5,y,.11,.05,h+.05,.07,"77797a")
		b(x,y+side*h*.5,.11,w+.05,.05,.07,"77797a")

func front(w: float) -> void:
	# 유리 벽. 여섯 칸 세 단이고 위아래 단에만 옅은 풀빛 가리개를 친다(N293 H135, N296 H180).
	var span_w := w-LEFT-.25
	var bay := span_w/6.
	b(LEFT+span_w*.5,(EAVE+.5)*.5,.10,span_w,EAVE-.5,.04,GLASS)
	b(LEFT*.5,EAVE*.5,.20,LEFT,EAVE+.2,.40,WHITE)
	b(w*.5,.22,.22,w,.60,.44,STONE)
	b(w*.5,EAVE-.12,.20,w,.28,.36,BRONZE)
	for i in 7:
		b(LEFT+bay*i,(EAVE+.5)*.5,.17,.09,EAVE-.5,.14,BRONZE)
	for y: float in [.56,1.02,3.05,4.62]:
		b(LEFT+span_w*.5,y,.16,span_w,.08,.12,BRONZE)
	const FOLDS := ["788177","838c81","6a7369","7d867c"]
	for i in 6:
		for row: Array in [[4.66,EAVE-.26],[.60,3.01]]:
			# 문이 있는 두 칸은 아래를 비운다.
			if i<2 and row[0]<1.:
				continue
			for k in 14:
				var tint: String = FOLDS[(k*3+i)%4]
				b(LEFT+bay*(i+(k+.5)/14.),((row[0] as float)+(row[1] as float))*.5,.125,bay/14.,(row[1] as float)-(row[0] as float),.01,tint)
	# 문 왼쪽은 집터에 딸린 옛 나무벽이 튀어나와 있어 어두운 유리 상자로 감싼다.
	b(1.66,1.80,.22,1.30,2.46,.34,GLASS)
	b(1.66,.60,.405,1.30,.08,.03,BRONZE)
	reflections(bay)
	# 앞으로 나온 2층 띠
	var z := REACH*.5+.05
	band(w)
	var from := .84
	var wide := w-.44-from
	var low := LIP+1.2
	var high := TOP-1.05
	b(from+wide*.5,(low+high)*.5,REACH+.055,wide,high-low,.02,GLASS)
	for i in 48:
		b(from+wide*(i+.5)/48.,(low+high)*.5-.02,REACH+.067,wide/48.-.02,high-low-.1,.006,["8f9994","7f8a85","98a29d"][i%3])
	for i in 10:
		b(from+wide*i/9.,(low+high)*.5,REACH+.08,.055,high-low,.06,FRAME)
	for y: float in [low+.03,high-.03]:
		b(from+wide*.5,y,REACH+.08,wide,.07,.07,FRAME)
	b(from+wide*.5,low-.02,REACH+.10,wide,.06,.14,SHADE)
	b(w*.5,TOP+.03,z,w+.04,.06,REACH+.04,SHADE)

# 띠의 옆모습을 가로로 밀어 만든다. 아랫면은 유리 위에서 바깥쪽으로 비스듬히 들린다.
func band(w: float) -> void:
	var z := REACH+.05
	var side := [Vector2(.05,EAVE),Vector2(z,LIP),Vector2(z,TOP),Vector2(.05,TOP)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,4):
		var p: Vector2 = side[i]
		var q: Vector2 = side[(i+1)%4]
		var out := Vector3(0,p.x-q.x,q.y-p.y).normalized()
		quad(tool,[Vector3(0,p.y,p.x),Vector3(w,p.y,p.x),Vector3(w,q.y,q.x),Vector3(0,q.y,q.x)],out)
	for x: float in [0.,w]:
		var ends: Array = []
		for p: Vector2 in side:
			ends.append(Vector3(x,p.y,p.x))
		quad(tool,ends,Vector3.LEFT if x==0. else Vector3.RIGHT)
	var node := MeshInstance3D.new()
	node.name = "HallBand"
	node.mesh = tool.commit()
	node.material_override = part_material(WHITE)
	add_child(node)
	# 그늘지는 아랫면
	var slope := side[1] as Vector2-(side[0] as Vector2)
	var turn := wall.basis*Basis(Vector3.RIGHT,-atan2(slope.y,slope.x))
	piece(wall*Vector3(w*.5,(EAVE+LIP)*.5-.01,z*.5+.02),Vector3(w,.04,slope.length()),"2#7b8186",turn)

func quad(tool: SurfaceTool,local: Array,out: Vector3) -> void:
	var order := [0,1,2,0,2,3]
	if (local[1]-local[0]).cross(local[2]-local[0]).dot(out)>0:
		order.reverse()
	for k: int in order:
		tool.set_normal(wall.basis*out)
		tool.add_vertex(wall*(local[k] as Vector3))

# 가리개가 없는 가운데 단은 속이 어둡고, 유리 전체에 건너편 비탈 마을과 하늘이 비친다(N295 H180, N293 H135).
func reflections(bay: float) -> void:
	for i in 6:
		b(LEFT+bay*(i+.5),3.835,.124,bay-.09,1.49,.006,"241f1b")
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/HillGlass.gdshader")
	mat.set_shader_parameter("along",wall.basis.x)
	mat.set_shader_parameter("outward",wall.basis.z)
	mat.set_shader_parameter("corner",wall*Vector3(LEFT,0,.155))
	mat.set_shader_parameter("bay",bay)
	mirror(LEFT,LEFT+bay*6.,.60,EAVE-.26,.155,mat)
	# 2층 띠창에는 하늘만 비친다.
	mirror(.90,.84+bay*6.,LIP+1.26,TOP-1.11,REACH+.074,mat)

func mirror(x0: float,x1: float,y0: float,y1: float,z: float,mat: Material) -> void:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(x1-x0,y1-y0)
	sheet.material = mat
	var node := MeshInstance3D.new()
	node.name = "HallMirror"
	node.mesh = sheet
	node.transform = wall*Transform3D(Basis.IDENTITY,Vector3((x0+x1)*.5,(y0+y1)*.5,z))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func tower() -> void:
	var x := TOWER_X
	var w := TOWER_W
	b(x,(TOWER-.4)*.5,-3.55,w,TOWER+.4,7.4,WHITE)
	b(x,TOWER+.23,-3.55,w+.06,.06,7.46,SHADE)
	# 층마다 끊어 친 벽의 이음 줄
	for y: float in [4.05,7.95,12.0]:
		b(x,y,.146,w,.018,.012,"8c9092")
	# 지붕 위로 보이는 동쪽 옆면의 세로 창
	b(x-w*.5-.01,15.6,-3.4,.03,4.6,1.1,GLASS)
	for z: float in [-3.95,-2.85]:
		b(x-w*.5-.02,15.6,z,.06,4.7,.06,"77797a")
	# 은빛 기둥에 단 세로 간판. 이름은 지어냈다.
	bar(Vector3(11.62,.10,.80),Vector3(11.62,7.05,.80),.055,"9a9e9f")
	b(11.62,5.0,.80,.36,3.9,.30,TEAL)
	b(11.62,6.98,.80,.40,.06,.34,"9a9e9f")
	for i in 6:
		raised("汐見信用金庫"[i],11.62,6.45-i*.56,.955,.27,"b9c9c4")
	# 유리 덮은 게시판과 벽에 붙은 길 안내
	b(13.25,1.56,.34,2.10,1.10,.10,"8a8678")
	b(13.25,1.56,.395,1.96,.96,.012,"c9cbc4")
	b(13.52,1.55,.404,1.24,.80,.006,"8fa3bd")
	for i in 14:
		b(12.98+(i*7%13)*.085,1.24+(i*5%9)*.075,.409,.15,.10,.004,["dfe5ea","5f78a0","a9b9cc","c98f8a","6f8a78"][i%5])
	for k in 6:
		b(12.58,1.88-k*.11,.404,.42-.06*(k%3),.028,.006,"6c7370")
	for side in 2:
		b(12.55+side*1.4,.62,.34,.08,.90,.08,"77766e")
	b(14.02,2.52,.18,1.16,.72,.05,"dfe2e1")
	b(14.02,2.19,.208,1.16,.05,.006,"3f6f86")
	b(14.02,2.77,.208,.96,.07,.006,"53809a")
	for part: Array in [[13.98,2.45,.86,.035,"4a4e50"],[13.80,2.53,.035,.30,"4a4e50"],[14.22,2.46,.035,.34,"b0493f"],[13.62,2.36,.14,.09,"4a4e50"],[14.40,2.58,.13,.08,"6d8a72"]]:
		b(part[0],part[1],.209,part[2],part[3],.008,part[4])
	b(TOWER_X,.10,.46,3.1,.32,.62,"2#6f665c")
	b(TOWER_X,.27,.46,2.94,.03,.48,"3b3128")
	line(Vector2(11.5,.45),Vector2(14.75,.45))
	line(Vector2(14.8,.1),Vector2(14.8,-1.7))

# 빗물이 난간과 창턱에서 흘러내린 자국. 사진에서는 옅고 가늘다.
func weather(w: float) -> void:
	marks = HareMarks.new(2557)
	marks.name = "HallMarks"
	add_child(marks)
	var out := wall.basis.z
	var face_z := REACH+.055
	marks.strip("cap",PackedVector3Array([wall*Vector3(.02,TOP,face_z),wall*Vector3(w-.02,TOP,face_z)]),out,.34,.7)
	marks.strip("cap",PackedVector3Array([wall*Vector3(.02,TOWER+.18,.155),wall*Vector3(TOWER_X+TOWER_W*.5,TOWER+.18,.155)]),out,.5,.4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 78
	for i in 16:
		marks.put("drip",wall*Vector3(rng.randf_range(.5,w-.4),LIP+1.16,face_z),out,Vector2(rng.randf_range(.25,.6),rng.randf_range(.5,1.0)),rng.randf_range(.18,.38))
	for i in 12:
		marks.put("drip",wall*Vector3(rng.randf_range(11.8,14.4),rng.randf_range(5.,TOWER),.155),out,Vector2(rng.randf_range(.4,.9),rng.randf_range(1.2,3.2)),rng.randf_range(.12,.28))
	# 계단 챌면에 흘러내린 물때와 디딤판에 밴 얼룩, 벽 밑 돌띠의 때
	for i in 3:
		var half := (5.1-i*.34)*.5
		var front_z := .88-i*.17+(1.5-i*.34)*.5
		var y := .165+i*.15
		marks.strip("cap",PackedVector3Array([wall*Vector3(3.35-half,y,front_z+.006),wall*Vector3(3.35+half,y,front_z+.006)]),out,.15,1.3)
		for k in 9:
			marks.put("drip",wall*Vector3(rng.randf_range(3.45-half,3.25+half),y,front_z+.006),out,Vector2(rng.randf_range(.15,.4),.15),rng.randf_range(.5,1.1))
		for k in 10:
			marks.put("stain",wall*Vector3(rng.randf_range(3.5-half,3.2+half),y+.026,front_z-rng.randf_range(.05,.16)),Vector3.UP,Vector2(rng.randf_range(.2,.6),rng.randf_range(.10,.2)),rng.randf_range(.4,.9),0.,Color(["24221e","8a857a","2b2822"][k%3]))
	marks.strip("cap",PackedVector3Array([wall*Vector3(.02,.52,.445),wall*Vector3(w-.02,.52,.445)]),out,.34,.9)
	marks.strip("foot",PackedVector3Array([wall*Vector3(.02,.0,.445),wall*Vector3(.82,.0,.445)]),out,.36,1.1)
	marks.strip("foot",PackedVector3Array([wall*Vector3(11.6,.27,.155),wall*Vector3(14.65,.27,.155)]),out,.7,.6)
	marks.finish()

func line(from: Vector2,to: Vector2) -> void:
	var count := maxi(1,ceili(from.distance_to(to)/.4))
	for i in count+1:
		var p := from.lerp(to,float(i)/count)
		feet.append(wall*Vector3(p.x,0,p.y))

func entrance(w: float) -> void:
	# 낮은 계단 세 단과 갈색 처마, 유리문
	for i in 3:
		var wide := 5.1-i*.34
		var deep := 1.5-i*.34
		b(3.35,.09+i*.15,.88-i*.17,wide,.17,deep,STEP)
		# 디딤 돌판은 앞으로 조금 나오고 한 자 남짓마다 이음이 있다(N295 H180).
		var plates := 7-i
		for k in plates:
			b(3.35+wide*((k+.5)/plates-.5),.178+i*.15,.88-i*.17+.012,wide/plates-.008,.022,deep+.02,["2#6d6b66","2#63625e","2#75726b"][(k*2+i)%3])
	b(3.1,3.02,.95,3.3,.28,1.5,RUSTY)
	b(3.1,2.86,.95,3.1,.04,1.34,"c9c3b0")
	for x: float in [1.55,4.65]:
		b(x,1.7,1.55,.09,2.5,.09,BRONZE)
	for x: float in [2.35,3.1,3.85]:
		b(x,1.68,.20,.07,2.3,.08,"8b8d8a")
	for x: float in [2.98,3.22]:
		b(x,1.6,.27,.03,.7,.03,"c4c6c2")
	b(1.28,1.55,.62,.42,1.5,.06,TEAL)
	# 처마 앞의 글자와 유리 안쪽 포스터. 이름과 그림은 지어냈다(N293·N296).
	raised("汐見信用金庫  駅前支店",3.1,3.03,1.712,.150,"d9d5c6")
	for i in 4:
		var x := LEFT+(w-LEFT-.25)*(i+2.5)/6.
		b(x,1.92,.135,.86,.62,.012,"e4e2da")
		b(x-.12,1.97,.143,.52,.44,.006,["7f93ab","8a86a8","9aa7a2","c9a93c"][i])
		b(x-.16+.05*(i%3),1.91,.148,.20,.24,.004,["dfe3e6","e6e0ea","6f7f7c","3f4348"][i])
		for k in 3:
			b(x+.29,2.10-k*.11,.143,.18-.03*k,.025,.006,"55606a")
	# 경사로의 흰 난간벽
	for i in 10:
		b(6.2+i*.5,.50-i*.022,1.32,.51,.95-i*.044,.14,WHITE)
	b(8.4,.12,.80,4.9,.24,.95,STONE)
	for y: float in [1.02,1.24]:
		bar(Vector3(5.95,y,1.30),Vector3(10.95,y-.22,1.30),.035,"a3a6a3")
	for i in 5:
		b(5.95+i*1.25,.92-i*.055,1.30,.035,.64,.035,"a3a6a3")
	# 앞에 놓인 긴 의자
	b(7.1,.43,1.83,1.75,.06,.42,"4b3a30")
	for x: float in [6.45,7.75]:
		b(x,.21,1.83,.10,.40,.36,"5d5f5e")
	line(Vector2(.85,1.45),Vector2(5.9,1.45))
	line(Vector2(6.1,1.3),Vector2(10.9,1.3))
	line(Vector2(6.3,1.83),Vector2(7.9,1.83))
