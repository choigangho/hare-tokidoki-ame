extends HareStructure
## B2432. 현관 쪽 모서리에서 꽃집 샛길 방향으로 x가 증가하고 보도 쪽은 -z.
const AREA := Rect2(195.,-43.,19.,16.)
const STONE := "a09888"
const POST := "51493d"
const RAIL := "686f69"
const BOARDS := ["79634d","725b46","876e54"]
const SIDE := Rect2(-2.54,-1.94,1.68,4.5)
const APRON_END := 24.6
const ENTRY := Rect2(.215,0.,3.30,2.58)
## B2432 외벽의 45×95 mm 타일. 햇빛에서 붉은 갈색, 발코니 안쪽은 한 단 어둡다.
const BRICK := "755e55"
const DARK := "573f34"
# 옆벽도 앞면과 같은 벽돌이다. 사진마다 달라 보이는 것은 볕과 그늘이다(N312·N319).
const RUSSET := "755e55"
# 보도 지붕의 골함석 앞판과 밑면, 화단의 낮은 벽돌담
const SKIN := "d3cbd4"
const CEILING := "93868c"
# 발코니 천장. 아래에서 올려다보는 면이라 바닥에서 튄 빛을 받아도 그늘로 남게 짙게 둔다.
const SOFFIT := "7d6347"
const EDGING := "70675f"
const ASHLAR := "85868a"
var cement: Texture2D
var timber: Texture2D
var pipes := {}
var canopy_post: Vector3

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"painted":["2c2d2e","604d47","8d786c","595550","7d5a47","efe6cf"],
	"painted_wood":["7d6347"],
	"cement":["a18e66","7b726a","94806c","b7aa9f","55565a"],
	"stone":["85868a"],
	"pane":["35373b","232c31"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint in BOARDS or tint==POST:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/Joinery.gdshader")
		mat.set_shader_parameter("paint",Color(tint))
		mat.set_shader_parameter("timber",timber)
		return mat
	if tint in [BRICK,DARK,EDGING,RUSSET]:
		var tile := ShaderMaterial.new()
		tile.shader = preload("res://shaders/WallTile.gdshader")
		tile.set_shader_parameter("paint",Color(tint))
		tile.set_shader_parameter("grime",cement)
		# 벽돌과 밝기가 비슷하면 줄눈이 묻힌다. 사진처럼 줄눈을 한 단 밝게 둔다.
		if tint!=DARK:
			tile.set_shader_parameter("mortar",Color("9a8a80") if tint==BRICK else Color("8d857d"))
		return tile
	if tint in [SKIN,CEILING]:
		var tin := ShaderMaterial.new()
		tin.shader = preload("res://shaders/RibFascia.gdshader")
		tin.set_shader_parameter("tint",Color(tint))
		tin.set_shader_parameter("pitch",.17 if tint==SKIN else .11)
		tin.set_shader_parameter("under",tint==CEILING)
		return tin
	var material := super.part_material(tint) as StandardMaterial3D
	if tint in [STONE,"896151","684a40"]:
		material.albedo_texture = cement
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.albedo_color = Color(.82,.82,.79) if tint==STONE else Color(tint)*1.44
	return material

func local_point(at: Vector2) -> Vector2:
	var p := to_local(Vector3(at.x,position.y,at.y))
	return Vector2(p.x,-p.z)

func floor_at(at: Vector2) -> float:
	var xy := local_point(at)
	if SIDE.has_point(xy):
		return position.y+side_level(xy.y)
	if not ENTRY.has_point(xy):
		return NAN
	return position.y+(.014 if xy.y<1.72 else -.003)

func blocked(at: Vector2) -> bool:
	var xy := local_point(at)
	if Rect2(-1.026,-.13,1.398,2.385).has_point(xy):
		return true
	# 현관의 돌벽
	if xy.x>1.93 and xy.x<3.70 and xy.y>-.12 and xy.y<.62:
		return true
	return xy.x>3.42 and xy.x<19.12 and xy.y>-.12 and xy.y<fence_depth(clampf(xy.x,2.25,18.81))+.29

func fence_depth(x: float) -> float:
	return 2.23+.036*(x-2.25)

func build(house: Dictionary,wood: Texture2D,stone: Texture2D) -> void:
	var a: Array = house.poly[8]
	var b: Array = house.poly[9]
	position = Vector3(a[0],house.z,-float(a[1]))
	var along := position.direction_to(Vector3(b[0],position.y,-float(b[1])))
	basis = Basis(along,Vector3.UP,along.cross(Vector3.UP))
	cement = stone
	timber = wood
	entrance()
	side_path()
	fence()
	apron()
	beds()
	balcony()
	covered_walk()
	frontage()
	finish_parts()
	finish_tubes(pipes)
	for node: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		node.visibility_range_end = 145. if node is MultiMeshInstance3D else 74.
		node.visibility_range_end_margin = 5.

# 흙띠를 가로질러 안쪽 좁은 콘크리트 골목으로 이어지는 판석.
func side_level(d: float) -> float:
	return .075-.031*maxf(0.,d+.44)

func side_path() -> void:
	for j in 9:
		var d := SIDE.position.y+.25+j*.5
		var tilt := Basis(Vector3.RIGHT,-atan(.031) if j>=3 else 0.)
		var origin := Vector3(SIDE.position.x,side_level(d),-d)
		for i in 3:
			piece(origin+tilt*Vector3(.25+i*.5,-.091,0),Vector3(.495,.182,.496),STONE,tilt)
		# 가장자리의 폭 좁은 배수로와 두 군데 쇠살 덮개.
		var cover := origin+tilt*Vector3(1.59,0,0)
		if j in [2,7]:
			piece(cover+tilt*Vector3(0,-.103,0),Vector3(.177,.17,.5),POST,tilt)
			for k in 12:
				piece(cover+tilt*Vector3(0,-.009,(k-5.5)*.0415),Vector3(.174,.021,.018),RAIL,tilt)
		else:
			piece(cover+tilt*Vector3(0,-.092,0),Vector3(.173,.184,.491),STONE,tilt)
			for sign_z: float in [-1.,1.]:
				piece(cover+tilt*Vector3(0,.001,sign_z*.186),Vector3(.076,.003,.018),POST,tilt)

func entrance() -> void:
	for i in 5:
		for j in 6:
			var at := Vector3(ENTRY.position.x+(i+.5)*ENTRY.size.x/5.,-.104 if j<4 else -.121,-(j+.5)*.43)
			piece(at,Vector3(ENTRY.size.x/5.-.007,.236,.424),"55565a")
	# 잿빛 돌벽돌 현관. 가는 창 셋과 두 짝 유리문, 문 양쪽의 벽등.
	for row in 8:
		var y := .2+.395*row
		for col in 6:
			var from := .10+.62*col-(.31 if row%2 else 0.)
			var to := minf(from+.612,3.62)
			from = maxf(from,-.12)
			if to-from<.05:
				continue
			# 문과 창 자리는 비운다.
			var cut := to
			if y<2.45 and to>.42 and from<1.92:
				if from<.42:
					cut = .42
				elif to>1.92:
					from = 1.92
				else:
					continue
			piece(Vector3((from+cut)*.5,y,-.20),Vector3(cut-from-.012,.383,.34+.006*sin(row*3.+col*5.)),ASHLAR)
	piece(Vector3(1.75,1.7,-.12),Vector3(3.72,3.4,.24),"55565a")
	for x: float in [2.25,2.72,3.19]:
		piece(Vector3(x,1.55,-.385),Vector3(.17,1.45,.03),"222a2e")
		piece(Vector3(x,.80,-.39),Vector3(.22,.05,.06),RAIL)
	piece(Vector3(1.17,1.25,-.27),Vector3(1.5,2.5,.05),"232c31")
	piece(Vector3(1.17,2.42,-.33),Vector3(1.54,.11,.12),"b9bcbb")
	for x: float in [.44,1.17,1.90]:
		piece(Vector3(x,1.22,-.33),Vector3(.055,2.4,.1),"b9bcbb")
	for x: float in [1.05,1.29]:
		piece(Vector3(x,1.2,-.39),Vector3(.025,.95,.03),"d0d2d0")
	for h: float in [.85,1.02,1.62]:
		piece(Vector3(1.17,h,-.30),Vector3(1.42,.035,.012),"6f7a7c")
	for x: float in [.24,2.07]:
		piece(Vector3(x,2.17,-.44),Vector3(.12,.25,.12),"2c2d2e")
		piece(Vector3(x,2.34,-.44),Vector3(.17,.05,.17),"2c2d2e")
		piece(Vector3(x,2.00,-.44),Vector3(.08,.09,.08),"2c2d2e")

func fence() -> void:
	# 보도와 평행한 얕은 기초. 각 칸마다 바닥 높이를 따라 한 단씩 올린다.
	for i in 13:
		var x := 2.25+1.38*i
		var p := Vector3(x,.012+i*.008,-fence_depth(x))
		if i==0:
			# N339 H135. 화단은 현관의 가는 창을 지나서 시작한다.
			piece(Vector3(3.63,.12,-1.32),Vector3(.17,.50,2.0),EDGING)
			piece(Vector3(3.63,.383,-1.32),Vector3(.20,.05,2.0),"7b726a")
			continue
		if i in [10,11]:
			continue # 자판기 앞 두 칸은 보도에서 열어 둔다.
		if i==12:
			piece(p+Vector3(0,.16,1.39),Vector3(.14,.5,2.8),EDGING)
			break
		var q := Vector3(x+1.38,p.y,-fence_depth(x+1.38))
		span(p+Vector3.UP*.11,q+Vector3.UP*.11,.17,.50,EDGING)
		span(p+Vector3.UP*.375,q+Vector3.UP*.375,.20,.05,"7b726a")

## 화단 앞 보도의 안쪽 한 줄. 구운 보도와 화단 사이에 흙과 아스팔트가 드러나던 틈을 덮는다.
## 높이는 구운 보도에서 잰 [세계 x, 높이]를 잇는다.
const PAVED := [[198.,3.050],[200.,3.066],[201.8,3.089],[203.6,3.105],[204.8,3.114],[206.,3.120],[207.,3.129],[208.,3.130],[211.,3.130],[213.,3.120]]
func paved(x: float) -> float:
	for i in PAVED.size()-1:
		if x<PAVED[i+1][0]:
			return lerpf(PAVED[i][1],PAVED[i+1][1],clampf(inverse_lerp(PAVED[i][0],PAVED[i+1][0],x),0.,1.))
	return PAVED[-1][1]

func apron() -> void:
	const N := 40
	const PATCH := [0,1,3,1,4,3,1,2,4,2,5,4]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var frame := Transform3D(basis,position)
	for i in N+1:
		var x := lerpf(3.52,APRON_END,float(i)/N)
		for k in 3:
			var d: float = fence_depth(x)+([-.05,1.22,1.26] as Array)[k]
			var p := Vector3(x,0.,-d)
			p.y = paved((frame*p).x)+(.026 if k<2 else -.03)-position.y
			tool.set_normal(Vector3.UP)
			tool.set_tangent(Plane(1.,0.,0.,1.))
			tool.set_uv(Vector2(x,d))
			tool.add_vertex(p)
	for i in N:
		for n in PATCH.size():
			tool.add_index(i*3+PATCH[n])
	var slab := ShaderMaterial.new()
	slab.shader = preload("res://shaders/WalkSlab.gdshader")
	slab.set_shader_parameter("tint",Color("76787a"))
	slab.set_shader_parameter("slab",Vector2(.6,.6))
	slab.set_shader_parameter("grime",cement)
	var node := MeshInstance3D.new()
	node.name = "Apron"
	node.mesh = tool.commit()
	node.material_override = slab
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func beds() -> void:
	# 현관과 측구 사이에 남은 기초 끝은 작은 화단의 바닥으로 쓴다.
	piece(Vector3(-.33,-.01,-1.07),Vector3(.858,.262,1.81),"584838")
	for x: float in [-.783,.123]:
		piece(Vector3(x,.021,-1.07),Vector3(.096,.33,1.983),STONE)
	for z: float in [-.131,-2.008]:
		piece(Vector3(-.33,.021,z),Vector3(.833,.33,.096),STONE)
	var leaves: Array[Transform3D] = []
	for i in 5:
		var pos := Vector3(-.33+.113*sin(i*4.),.111,-.42-.32*i)
		var batch := leaves
		batch.append(Transform3D(Basis(Vector3.UP,i*1.7)*1.13,pos))
	for i in 34:
		var x := 2.87+i*.465
		if x<3.9 or absf(x-6.06)<.56 or x>15.9:
			continue
		var batch := leaves
		var rot := Basis(Vector3.UP,i*2.39)*(1.45+.44*sin(i*1.37))
		var pos := Vector3(x,-.117+.054*sin((x-5.)*.37),-fence_depth(x)+.656+.098*sin(i*1.61))
		batch.append(Transform3D(rot,pos))
	plant_group(HareBorder.new().build(false,false),leaves)
	for x: float in [5.698,17.243]:
		tube(pipes,Vector3(x,2.956,-.096),.051,6.07,RAIL)
		for h: float in [.36,1.81,3.32,4.97]:
			piece(Vector3(x,h,-.056),Vector3(.148,.051,.137),POST)
			tube(pipes,Vector3(x,h,-.096),.062,.04,POST)

func plant_group(mesh: Mesh,plants: Array[Transform3D]) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = plants.size()
	for i in plants.size():
		batch.set_instance_transform(i,plants[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	add_child(node)

# N312·N319. 현관과 마당은 살리고 도로에서 보이는 여섯 층의 발코니를 덧댄다.
# B2432 앞면 길이 20.07m. 안쪽 깊이와 뒷창 위치는 추정.
func balcony() -> void:
	const FRAME := "604d47"
	const PANE := "35373b"
	const STEP := 2.69
	var roof := 4.06+6.*STEP
	piece(Vector3(10.04,(roof+4.)*.5,4.66),Vector3(20.08,roof-4.,9.59),DARK)
	piece(Vector3(18.69,(roof+3.6)*.5,-.98),Vector3(2.8,roof-3.6,1.9),BRICK)
	piece(Vector3(20.09,(roof+4.)*.5,4.62),Vector3(.05,roof-4.,9.70),RUSSET)
	piece(Vector3(10.04,roof,3.72),Vector3(20.43,.29,11.72),BRICK)
	piece(Vector3(10.04,roof+.18,3.72),Vector3(20.5,.084,11.8),"7d5a47")
	for floor_id in 6:
		var y := 4.06+floor_id*STEP
		piece(Vector3(8.59,y,-1.02),Vector3(17.46,.23,2.18),BRICK)
		piece(Vector3(8.59,y-.124,-1.0),Vector3(17.40,.02,2.08),SOFFIT)
		piece(Vector3(8.59,y+1.15,-2.045),Vector3(17.46,.07,.17),"7d5a47")
		for bay in 4:
			var x := 2.15+4.31*bay
			piece(Vector3(x,y+.573,-2.015),Vector3(4.265,1.104,.125),BRICK)
			piece(Vector3(x,y+1.22,-.175),Vector3(2.51,2.18,.135),FRAME)
			piece(Vector3(x,y+1.22,-.252),Vector3(2.36,2.04,.046),PANE)
			piece(Vector3(x,y+1.22,-.292),Vector3(.046,2.06,.047),"b49c86")
			piece(Vector3(x+1.51,y+2.29,-.26),Vector3(.36,.203,.17),"c2af91")
			piece(Vector3(x,y+1.49,9.49),Vector3(1.57,1.04,.092),PANE)
			if bay:
				piece(Vector3(x-2.15,y+1.33,-.78),Vector3(.089,2.41,1.42),"94806c")
		corner_balcony(y,STEP)
		# 옆벽 뒤쪽 끝으로 살짝 보이는 작은 발코니
		piece(Vector3(19.05,y+.55,9.93),Vector3(1.9,1.06,.95),RUSSET)
		piece(Vector3(19.05,y+.02,9.93),Vector3(1.96,.12,1.0),"6f5140")
		if floor_id<5:
			side_pane(Vector3(20.11,y+1.55,7.05),1.02,.92,.05)
		else:
			side_pane(Vector3(20.11,y+1.66,7.0),1.95,.84,.30)
			side_pane(Vector3(20.11,y+1.66,3.55),1.95,.84,.30)
	corner_shell(roof)
	# 층마다 가로 줄눈 한 줄과 앞 모서리의 홈통
	for floor_id in range(1,6):
		piece(Vector3(20.115,4.06+floor_id*STEP,4.62),Vector3(.012,.03,9.68),"6b4633")
	tube(pipes,Vector3(20.19,(roof+4.)*.5,-.10),.045,roof-4.,"8b7264")
	# 최상층 계단실은 외벽이 발코니 끝까지 나와 작은 창을 받친다.
	piece(Vector3(15.55,roof-1.33,-1.05),Vector3(5.53,2.65,2.08),BRICK)
	for j in 4:
		var pane := Vector3(13.46+1.36*j,roof-1.56,-2.134)
		piece(pane,Vector3(1.18,.64,.094),FRAME)
		piece(pane-Vector3.BACK*.062,Vector3(1.09,.54,.046),"787573")
		piece(pane-Vector3.BACK*.1,Vector3(.044,.54,.042),FRAME)

# N354·N371. 남쪽 옆벽으로 돌아가는 발코니 두 줄. 가운데는 벽기둥이고 뒤쪽 끝은 비스듬히 깎인 벽이다.
const WING := 1.55
const PIER := Vector2(2.35,3.20)
const BEVEL := Vector2(4.75,8.10)
func corner_balcony(y: float,step: float) -> void:
	for run: Vector2 in [Vector2(-2.11,PIER.x),Vector2(PIER.y,BEVEL.x)]:
		var mid := (run.x+run.y)*.5
		var l := run.y-run.x
		piece(Vector3(-WING*.5,y,mid),Vector3(WING,.23,l),RUSSET)
		piece(Vector3(-WING*.5,y-.124,mid),Vector3(WING-.06,.02,l-.06),SOFFIT)
		piece(Vector3(-WING+.0625,y+.573,mid),Vector3(.125,1.104,l),RUSSET)
		piece(Vector3(-WING+.07,y+1.15,mid),Vector3(.17,.07,l),"7d5a47")
	piece(Vector3(-WING*.5,y+.573,-2.045),Vector3(WING,1.104,.125),RUSSET)
	piece(Vector3(-WING*.5,y+1.15,-2.04),Vector3(WING,.07,.17),"7d5a47")
	# 발코니 안쪽의 유리문과 칸막이, 처마 밑 등
	for item: Array in [[.35,1.72],[3.98,1.30]]:
		var z: float = item[0]
		var w: float = item[1]
		piece(Vector3(-.03,y+1.22,z),Vector3(.10,2.18,w+.14),"604d47")
		piece(Vector3(-.09,y+1.22,z),Vector3(.05,2.04,w),"35373b")
		piece(Vector3(-.12,y+1.22,z),Vector3(.045,2.06,.046),"b49c86")
		piece(Vector3(-WING*.5,y+step-.17,z),Vector3(.24,.08,.24),"c2af91")
	piece(Vector3(-WING*.5,y+step-.32,-1.02),Vector3(WING-.3,.36,.16),RUSSET)

func corner_shell(roof: float) -> void:
	var low := 3.94
	piece(Vector3(-WING*.5-.01,(roof+low)*.5,(PIER.x+PIER.y)*.5),Vector3(WING+.02,roof-low,PIER.y-PIER.x),RUSSET)
	prism(PackedVector2Array([Vector2(.02,BEVEL.x),Vector2(-WING,BEVEL.x),Vector2(-WING,BEVEL.x+.35),Vector2(.02,BEVEL.y)]),low,roof,RUSSET)
	for band: Array in [[-.145,.145,.12,BRICK],[.14,.225,.17,"7d5a47"]]:
		var lip: float = band[2]
		prism(PackedVector2Array([Vector2(.02,-2.14-lip),Vector2(-WING-lip,-2.14-lip),Vector2(-WING-lip,BEVEL.x+.40),Vector2(.02,BEVEL.y+lip*1.6)]),roof+float(band[0]),roof+float(band[1]),band[3])
	piece(Vector3(-.02,(roof+low)*.5,8.9),Vector3(.06,roof-low,1.36),RUSSET)
	# 앞뒤로 내려오는 흰 물받이관
	for at: Vector2 in [Vector2(2.2,-2.17),Vector2(10.9,-2.17),Vector2(-WING-.07,PIER.x+.1)]:
		tube(pipes,Vector3(at.x,(roof+low)*.5,at.y),.042,roof-low,"cfc4b8")
		for k in 6:
			tube(pipes,Vector3(at.x,low+.9+2.69*k,at.y),.055,.05,"9c8f84")

## 위에서 본 모양을 그대로 세운 기둥. outline 은 (x, z)이고 low 에서 high 까지 올린다.
func prism(outline: PackedVector2Array,low: float,high: float,tint: String) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if Geometry2D.is_polygon_clockwise(outline):
		outline.reverse()
	var n := outline.size()
	for i in n:
		var a := outline[i]
		var b := outline[(i+1)%n]
		var out := Vector3(b.y-a.y,0,a.x-b.x).normalized()
		tool.set_normal(out)
		for p: Vector3 in [Vector3(a.x,low,a.y),Vector3(b.x,low,b.y),Vector3(b.x,high,b.y),Vector3(a.x,low,a.y),Vector3(b.x,high,b.y),Vector3(a.x,high,a.y)]:
			tool.add_vertex(p)
	for i in range(1,n-1):
		tool.set_normal(Vector3.UP)
		for k: int in [0,i,i+1]:
			tool.add_vertex(Vector3(outline[k].x,high,outline[k].y))
		tool.set_normal(Vector3.DOWN)
		for k: int in [0,i+1,i]:
			tool.add_vertex(Vector3(outline[k].x,low,outline[k].y))
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = part_material(tint)
	add_child(node)

# 옆벽의 창. 꼭대기 층은 벽에서 상자처럼 내민 틀 안에 들어 있다.
func side_pane(at: Vector3,w: float,h: float,deep: float) -> void:
	for y: float in [-.5,.5]:
		piece(at+Vector3(deep*.5,y*(h+.10),0),Vector3(deep,.07,w+.17),"8a5d45")
	for z: float in [-.5,.5]:
		piece(at+Vector3(deep*.5,0,z*(w+.10)),Vector3(deep,h+.03,.07),"8a5d45")
	piece(at+Vector3(.012,0,0),Vector3(.02,h,w),"c9ccc8")
	piece(at+Vector3(.020,.02,w*.25),Vector3(.02,h-.12,w*.5-.10),"6d757a")
	piece(at+Vector3(.020,.02,-w*.25),Vector3(.02,h-.12,w*.5-.10),"a9b0ae")
	piece(at+Vector3(.034,0,0),Vector3(.02,h,.045),"d6d8d4")

# 보행로와 샛길은 비우고 수국 울타리 기둥에서 보도 위로 내민다.
func covered_walk() -> void:
	# 서쪽 ShoreRow 차양과 끝만 겹치고 꽃집 앞은 기존 벽 기울기를 따른다.
	const LENGTH := 53.2
	const MID := 14.86
	# 이음부터 동쪽은 앞판과 밑면이 길을 따라 조금씩 낮아진다(N282·N303 H180, N298 H180).
	const JOINT := 30.06
	var mid := (MID-LENGTH*.5+JOINT)*.5
	var long := JOINT-MID+LENGTH*.5
	piece(Vector3(mid,3.78,-2.48),Vector3(long,.10,4.51),CEILING)
	piece(Vector3(mid,4.09,-4.73),Vector3(long,1.02,.146),SKIN)
	for h: float in [3.58,4.6]:
		piece(Vector3(mid,h,-4.73),Vector3(long,.065,.22),"b7aa9f")
	# N303 샛길 쪽 끝막이와 빗물관. 보행 충돌은 큰길의 기둥 목록에 등록한다.
	var cap := Vector3(MID+LENGTH*.5,0,-4.67)
	canopy_post = to_global(cap)
	piece(cap+Vector3.UP*1.441,Vector3(.123,2.96,.139),"b6b3ac")
	for y: float in [.36,2.52]:
		piece(cap+Vector3(-.073,y,-.024),Vector3(.257,.036,.111),"827870")
	var last := preload("res://world/districts/shopping/CanopyEnd.gd").new()
	last.name = "CanopyEnd"
	add_child(last)
	last.stand(cement,timber,JOINT,cap.x)
	for j in 14:
		var x := -10.95+j*3.8
		var dy := maxf(0.,x-JOINT)*last.FALL
		piece(Vector3(x,3.59-dy,-2.46),Vector3(.137,.21,4.33),"595550")
		piece(Vector3(x+1.23,3.642-dy,-3.48),Vector3(1.34,.082,.27),"efe6cf")
	# 화단 뒤는 허리 위에서 한 번 물러나는 벽돌벽이다. 정원수 사이마다 누런 블록을
	# 둥글게 내어 쌓았다(N339 H135, N319 H135).
	piece(Vector3(11.18,.94,-.26),Vector3(15.13,1.80,.24),BRICK)
	piece(Vector3(11.18,1.865,-.27),Vector3(15.13,.05,.28),"7d5a47")
	piece(Vector3(11.18,2.72,-.18),Vector3(15.13,1.72,.12),DARK)
	for x: float in [6.75,10.4,13.6]:
		piece(Vector3(x,2.44,-.26),Vector3(1.50,.98,.05),"604d47")
		for side: float in [-.365,.365]:
			piece(Vector3(x+side,2.44,-.29),Vector3(.66,.86,.02),"35373b")
		for row in 5:
			for k in 11:
				var turn := PI*(k+(.5 if row%2 else 0.))/11.
				var at := Vector3(x-.80*cos(turn),.40+.125*row,-.40-.42*sin(turn))
				piece(at,Vector3(.185,.105,.10),"a18e66",Basis(Vector3.UP,atan2(.42*cos(turn),.80*sin(turn))))

# 차양 아래 마지막 칸은 자판기 전면까지 기존 화단 경계 안에 둔다.
func frontage() -> void:
	var gear := HareStreetProps.new()
	add_child(gear)
	gear.put("vending",Transform3D(Basis(Vector3.UP,PI),Vector3(17.42,.11,-2.27)),"17246e")
	# 전봇대와 자판기 둘레의 바닥과 낮은 흰 난간, 파란 통(N313 H135·N314 H135)
	piece(Vector3(17.42,.02,-1.46),Vector3(2.62,.16,2.92),STONE)
	for rail: Array in [[17.98,18.52],[16.42,16.88]]:
		for x: float in rail:
			tube(pipes,Vector3(x,.62,-2.02),.019,1.06,"cfcdc4")
		for k in 7:
			var h := .30+.135*k
			span(Vector3(rail[0],h,-2.02),Vector3(rail[1],h,-2.02),.016,.016,"cfcdc4")
	tube(pipes,Vector3(16.50,.44,-1.52),.245,.68,"2f6f96")
	tube(pipes,Vector3(16.50,.80,-1.52),.262,.05,"3a7ea6")
	# 두 그루씩 짝지은 둥근 정원수
	var shrubs := []
	for x: float in [4.35,5.45,8.1,9.15,11.6,12.65,14.5,15.5]:
		var s := .98+.10*sin(x*3.1)
		shrubs.append([Vector3(x,.12,-1.25),[[.50*s,.50*s,.0,.0],[.74*s,1.62*s,.10*sin(x),.0],[.60*s,2.06*s,-.16*cos(x),.05],[.52*s,1.30*s,.30*cos(x),-.05]]])
	var first := get_child_count()
	HareRoundShrub.build(self,shrubs,339,"2c3312","626a2c",1.5)
	# 그늘에서 잎이 하늘빛을 되비쳐 파랗게 뜨지 않게 한다.
	for i in range(first,get_child_count()):
		((get_child(i) as GeometryInstance3D).material_override as StandardMaterial3D).metallic_specular = .05
	# N314. 골목 입구는 비워 두고 마지막 기둥을 변압기 지지대로 쓴다.
	var pole := Transform3D(Basis(Vector3.UP,PI*.5)*1.07,Vector3(18.81,.11,-fence_depth(18.81)))
	gear.put("pole",pole)
	gear.put("pole_trans",pole)
	var corner := to_local(Vector3(213.7,3.18,-49.35))
	for h: float in [5.78,6.15]:
		gear.wire(pole*Vector3(.22,h,0),corner+Vector3.UP*h,.09,.021)
	gear.finish()
	# 녹색 세로 깃발과 잎사귀 무늬
	var post := Vector3(14.9,.09,-2.96)
	tube(pipes,post+Vector3.UP*1.35,.021,2.7,"dbd8c9")
	piece(post+Vector3(.28,1.69,0),Vector3(.52,1.91,.026),"528642")
	for k in 4:
		var side := 1. if k%2 else -1.
		piece(post+Vector3(.28+.064*side,1.2+.33*k,-.021),Vector3(.118,.297,.02),"ebefca",Basis(Vector3.BACK,-side*.54))
