extends RefCounted
## 상점가를 둘러싼 마을의 뼈대. 길, 계단, 높낮이, 집 자리는 본편 마을에서 가져왔고 집은 아직 단순한 덩어리다.
## 자료는 tools/pixel/town_bake.py 가 굽는다: village.json(집), art/village.bin(땅), art/village_walk.bin(걷는 높이), art/village_trees.json(나무).
##
## 집을 진짜로 바꿔 끼우기: game/pixel/homes/집이름.gd 를 두고 build(village, spec) 를 쓰면 그 집의 덩어리 대신 그것이 선다.
## 집 이름은 본편과 같다(B2371 같은 것). X 로 시작하는 것은 지도에 없던 집이고 뒤의 숫자가 자리다. 집 이름은 켜 둔 게임에서 T 로 볼 수 있다.
## spec: foot 땅에 묻힌 바닥, floor 문 앞 높이, front 길을 보는 앞면의 두 끝, blocks [{box:[가운데 x, z, 방향, 길이, 너비], eave 처마, ridge 용마루, roof, line 윤곽}]
const Midway := preload("res://pixel/Midway1.gd")      # 중간길 실험 1구간
const COATS := [["vg_grass","vg_wall",.76],["vg_tar","vg_conc",.5],["vg_tar","vg_conc",.5],["vg_conc","vg_wall",.5],["vg_conc","vg_conc",.5],["al_ballast","vg_wall",.5],["vg_step","vg_riser",.5]]
# 선으로 새로 그은 구간(town_ways.py)만 쓰는 재료: 닳은 돌계단, 시멘트 옹벽
const MORE := {101:["vg_worn","vg_worn",.5],102:["vg_conc","vg_form",.5]}
const WALLS := ["hu_clap","bw_wall","hu_char","hu_grey","hu_clap","hu_cream","hu_tin","hu_clapg","hu_char","hu_cream"]
const TILES := ["hu_tile","hu_tile","hu_tile","hu_seam","hu_tile","hu_seamr","hu_tinr"]
const BIG := 330.      # 이보다 넓은 덩어리는 학교나 창고 같은 콘크리트 건물로 본다(m²)
const SEA := -3.03
const ROAD := .125
var reach := 1300. if "--clear" in OS.get_cmdline_user_args() else 420.      # 하늘에서 찍을 때는 먼 공기를 걷는다
var town: Control
var hull: RefCounted
var homes := {}      # 이름 → 그 집의 노드
var specs := {}
var train: RefCounted      # 동상 뒤를 지나는 전철(Train.gd)
var land := PackedByteArray()
var corner := Vector2.ZERO
var wide := 0
var tall := 0
var tags: Array[Label3D] = []
var outside := {}

# 상점가 지붕 밖이면 1. 볕과 안개를 바깥에 맞춘다
func outdoors(p: Vector3) -> float:
	var d := maxf(maxf(-26.-p.x,p.x-54.),maxf(-6.-p.z,p.z-6.))
	return smoothstep(0.,9.,maxf(d,p.y-7.))

static func ready_() -> bool:
	return "--no-village" not in OS.get_cmdline_user_args() and FileAccess.file_exists("res://pixel/art/village.bin") and FileAccess.file_exists("res://pixel/art/village_map.png")

func unpack(title: String) -> PackedByteArray:
	var raw := FileAccess.get_file_as_bytes("res://pixel/art/%s.bin"%title)
	return raw.slice(4).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)

func build(owner_in: Control) -> void:
	town = owner_in
	hull = load("res://pixel/Hull.gd").new()
	hull.town = town
	var walk := unpack("village_walk")
	corner = Vector2(walk.decode_s32(0),walk.decode_s32(4))*ROAD
	wide = walk.decode_s32(8)
	tall = walk.decode_s32(12)
	land = walk.slice(16)
	tread()
	load("res://pixel/Frames.gd").wall(land)
	ground()
	sea()
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/village.json")).houses
	slope = load("res://pixel/Slope.gd").new(self)
	for k: String in OS.get_cmdline_user_args():
		if k.begins_with("--bones="): bare = k.trim_prefix("--bones=").split(",")
	slope.kit = load("res://pixel/Kit.gd").new().on(town)
	# 본편에서 골목 코드가 따로 짓던 집이라 구운 목록에 없다
	for k: Array in [["B2392",[-82.08,-32.85,-.283,9.,4.6],7.05],["B2388",[-92.29,-32.94,-.179,6.3,5.6],8.42]]:
		list.append({"id":k[0],"floor":.5,"foot":-.6,"blocks":[{"box":k[1],"eave":k[2],"ridge":k[2]+.6,"roof":"flat"}]})
	load("res://pixel/Frames.gd").build(town)
	if FileAccess.file_exists("res://pixel/art/frames/southwest.bin") and "--no-frames" not in OS.get_cmdline_user_args(): list = list.filter(func(h: Dictionary) -> bool: return h.id!="B2432")      # 본편은 20 m 높이라 뼈대 쪽이 맞다
	for spec: Dictionary in list:
		specs[spec.id] = spec
		if town.quiet and spec.id in ["B2393","B2394","B2383.2","B2395","B2363","B2360","B2364","B2365","B2361","B2356","B2376"]: continue      # 네거리 모퉁이의 의원(QuietClinic.gd), 골목의 집들(QuietKoshi.gd, QuietRow.gd), 가정집 서쪽의 두 집(QuietVacant.gd, QuietBoat.gd)
		home(spec)
	trees()
	gear()
	slope.green(banks)
	slope.crest()
	Midway.new().build(town)
	load("res://pixel/Yard.gd").new().build(self)

# --- 땅 -------------------------------------------------------------------

func coat(k: int) -> ShaderMaterial:
	var key := "land%d"%k
	if key in town.skins:
		return town.skins[key]
	var c: Array = COATS[0] if k==100 else MORE[k] if k in MORE else COATS[k]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/land.gdshader")
	mat.set_shader_parameter("reach",reach)
	for i in 2:
		var im: Image = town.raw(c[i])
		mat.set_shader_parameter("dots_side" if i else "dots",Vector2(im.get_size()))
		mat.set_shader_parameter("ppm_side" if i else "ppm",town.sizes.get(c[i],96.)*(1.35 if k==3 and i else 1.))
		im.generate_mipmaps()
		mat.set_shader_parameter("side" if i else "art",ImageTexture.create_from_image(im))
	if k<3:
		mat.set_shader_parameter("mixed",true)
		mat.set_shader_parameter("grassy",k==0)
		mat.set_shader_parameter("chart",ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://pixel/art/village_map.png"))))
		for t: Array in [["art_g","vg_grass"],["art_t","vg_tar"],["art_s","vg_slab"],["art_c","vg_conc"],["art_y","vg_yard"]]:
			var im: Image = town.raw(t[1])
			im.generate_mipmaps()
			mat.set_shader_parameter(t[0],ImageTexture.create_from_image(im))
	var earth: Image = town.raw("sl_earth")
	if earth:
		mat.set_shader_parameter("dots_e",Vector2(earth.get_size()))
		earth.generate_mipmaps()
		mat.set_shader_parameter("art_e",ImageTexture.create_from_image(earth))
		mat.set_shader_parameter("earthy",true)
	mat.set_shader_parameter("lying",-1. if k==100 else c[2])
	mat.set_shader_parameter("tread",.76 if k==6 else .86 if k==101 else 1.)
	mat.set_shader_parameter("fine",float(town.fine))
	town.extra.append(mat)
	town.skins[key] = mat
	return mat

# 새로 쌓은 축대가 대신하는 자리(x0,x1,z0,z1,높이의 위 끝,겉의 번호). 이 안의 옛 흙 비탈과 돌은 세우지 않는다
const CUTS := [[-76.2,-61.95,-36.4,-32.28,5.6,[0,3]],[-88.,-66.,-27.6,-20.5,2.2,[3,4,6]]]
func cut(v: PackedVector3Array,index: PackedInt32Array,kind: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in range(0,index.size(),3):
		var c := (v[index[i]]+v[index[i+1]]+v[index[i+2]])/3.
		if not CUTS.any(func(q: Array) -> bool: return kind in q[5] and c.x>q[0] and c.x<q[1] and c.z>q[2] and c.z<q[3] and c.y<q[4]):
			out.append_array([index[i],index[i+1],index[i+2]])
	return out

# 찻집 옆 축대 앞의 길: 예전 계단을 매끈하게 이으며 부풀었던 바닥을 길 높이로 낮춘다. [x,높이]
const LEVEL := [[-73.,1.66],[-70.,1.94],[-68.,2.16],[-66.,2.39],[-64.,2.58],[-62.,2.73],[-61.,2.79]]
const LEVEL_IN := Rect2(-73.5,-33.,12.5,3.7)
func levelled(p: Vector3) -> float:
	if not LEVEL_IN.has_point(Vector2(p.x,p.z)): return p.y
	for i in LEVEL.size()-1:
		if p.x<=LEVEL[i+1][0]: return minf(p.y,remap(p.x,LEVEL[i][0],LEVEL[i+1][0],LEVEL[i][1],LEVEL[i+1][1]))
	return p.y

# 축대가 새로 선 자리의 발 디딜 높이: 앞 길은 낮추고, 돌담 속은 막고, 축대 위 마당은 걷게 한다
const SHUT := [[[-76.3,-36.4],[-76.3,-32.6],[-71.3,-31.98],[-67.4,-31.6],[-67.4,-31.95],[-70.7,-32.26],[-71.4,-32.6],[-76.,-33.3]],[[-66.65,-34.],[-66.65,-32.1],[-65.2,-32.15],[-62.5,-32.3],[-61.7,-32.7],[-61.7,-34.]]]
const YARD := [[-75.6,-36.2],[-75.6,-33.35],[-71.5,-32.7],[-70.9,-32.6],[-70.9,-33.4],[-69.9,-33.85],[-73.6,-36.2]]
func tread() -> void:
	var flat := func(a: Array) -> PackedVector2Array: return PackedVector2Array(a.map(func(q: Array) -> Vector2: return Vector2(q[0],q[1])))
	var shut := SHUT.map(flat)
	var yard: PackedVector2Array = flat.call(YARD)
	for j in range(roundi((-36.5-corner.y)/ROAD),roundi((-29.3-corner.y)/ROAD)):
		for i in range(roundi((-76.4-corner.x)/ROAD),roundi((-61.-corner.x)/ROAD)):
			var at := (j*wide+i)*2
			var o := Vector2(corner.x+i*ROAD,corner.y+j*ROAD)
			var y := land.decode_s16(at)
			if Geometry2D.is_point_in_polygon(o,yard): y = 533
			elif shut.any(func(q: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(o,q)): y = -32768
			elif o.x>-67.95 and o.x<-67.4 and o.y>-32.3 and o.y<-31.9: y = -32768      # 첫 단 옆에 남은 옛 둔덕
			elif y!=-32768 and y<400 and not (o.x<-66.7 and o.y<(-32.3 if o.x>-67.4 else -31.95-(-67.4-o.x)*.094)): y = roundi(levelled(Vector3(o.x,y*.01,o.y))*100.)
			land.encode_s16(at,y)

func ground() -> void:
	var raw := unpack("village")
	var n := raw.decode_u32(0)
	var at := 4+n
	for k: Array in JSON.parse_string(raw.slice(4,at).get_string_from_utf8()):
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = raw.slice(at,at+int(k[1])*12).to_vector3_array()
		at += int(k[1])*12
		a[Mesh.ARRAY_INDEX] = raw.slice(at,at+int(k[2])*4).to_int32_array()
		at += int(k[2])*4
		if int(k[0])==1:
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in v.size():
				if v[i].x>-73.5 and v[i].x<-61.: v[i].y = levelled(v[i])
			a[Mesh.ARRAY_VERTEX] = v
		var left := Midway.carve(a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_INDEX],[Midway.STOKE,Midway.EAST,Midway.CORNER,Midway.ALLEY]+Midway.strip()+load("res://pixel/QuietDye.gd").holes()+load("res://pixel/QuietPlot.gd").holes()+load("res://pixel/QuietSchool.gd").holes()+load("res://pixel/QuietPath.gd").holes()+load("res://pixel/QuietWhite.gd").holes()+load("res://pixel/QuietCamphor.gd").holes()+load("res://pixel/QuietBank.gd").holes()+load("res://pixel/QuietCycle.gd").holes()+load("res://pixel/QuietSpring.gd").holes() if town.quiet else [])
		a[Mesh.ARRAY_VERTEX] = left[0]
		a[Mesh.ARRAY_INDEX] = left[1]
		if int(k[0]) in [0,3,4,6]:
			a[Mesh.ARRAY_INDEX] = cut(a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_INDEX],int(k[0]))
			if a[Mesh.ARRAY_INDEX].is_empty(): continue
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		var node := MeshInstance3D.new()
		node.name = "land_%d"%town.street.get_child_count()
		node.mesh = mesh
		node.material_override = coat(int(k[0]))
		if k[0]==100:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		town.street.add_child(node)

func sea() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-3000,3000,300):
		for z in range(-1500,3300,300):
			town.face("al_sea",Vector3(x,SEA,z),Vector3.RIGHT,Vector3.BACK,Vector2(300,300),Vector2.ZERO,tool)
	var node := MeshInstance3D.new()
	node.name = "sea"
	node.mesh = tool.commit()
	node.material_override = airy(town.skin("al_sea"))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	town.street.add_child(node)

# 발 디딜 높이. 없으면 -INF
func height(p: Vector3) -> float:
	if town and town.quiet and town.quiet.walk:      # 한적한 자리에 새로 지은 바닥과 물건(QuietWalk.gd)
		var own: float = town.quiet.walk.height(p)
		if not is_nan(own): return own
	var i := roundi((p.x-corner.x)/ROAD)
	var j := roundi((p.z-corner.y)/ROAD)
	if i<0 or j<0 or i>=wide or j>=tall:
		return -INF
	var v := land.decode_s16((j*wide+i)*2)
	return -INF if v==-32768 else v*.01

# --- 집 -------------------------------------------------------------------

var slope: RefCounted      # Slope.gd
var bare: PackedStringArray = []
var banks: Array = []      # 시장 맞은편 돌축대의 끝선
func home(spec: Dictionary) -> void:
	var node := Node3D.new()
	node.name = spec.id
	town.street.add_child(node)
	homes[spec.id] = node
	var was: Array = [town.stage,town.bins]
	town.stage = node
	town.bins = {}
	hull.home = node
	var file := "res://pixel/homes/%s.gd"%spec.id
	if spec.id in bare:      # --bones=B2397,B2391 이면 그 집은 본편의 뼈대만 단색으로 세운다
		load("res://pixel/Bones.gd").stand(town.street,spec.id)
	elif "--no-homes" in OS.get_cmdline_user_args() and slope.takes(spec): slope.build(spec)      # 견줄 때: 지은 집 대신 Slope.gd 의 집
	elif ResourceLoader.exists(file):
		load(file).new().build(self,spec)
	elif slope.takes(spec):      # 큰길에서 보이는 비탈. 겉만 원본처럼
		slope.build(spec)
	else:
		var dice := RandomNumberGenerator.new()
		dice.seed = hash(spec.id)
		for b: Dictionary in spec.blocks:
			block(b,spec,dice)
	town.pack()
	town.stage = was[0]
	town.bins = was[1]
	for part in node.find_children("*","MeshInstance3D",true,false):
		part.material_override = airy(part.material_override)

# 같은 그림이되 바깥 공기 속에 선 재질
func airy(mat: Material) -> Material:
	if mat not in outside:
		var other: ShaderMaterial = mat.duplicate()
		other.set_shader_parameter("reach",reach)
		other.set_shader_parameter("open_sky",3.5)
		town.extra.append(other)
		outside[mat] = other
	return outside[mat]

func block(b: Dictionary,spec: Dictionary,dice: RandomNumberGenerator) -> void:
	var box: Array = b.box
	var mid := Vector2(box[0],box[1])
	var u := Vector2.from_angle(box[2])
	var v := Vector2(-u.y,u.x)
	var half := Vector2(box[3],box[4])*.5
	var big: bool = box[3]*box[4]>BIG
	var wall: String = "hu_grey" if big else WALLS[dice.randi()%WALLS.size()]
	var tile: String = "hu_seam" if big else TILES[dice.randi()%TILES.size()]
	var low: float = spec.foot
	var eave: float = b.eave
	var ring := PackedVector2Array()
	if "line" in b:
		for p: Array in b.line:
			ring.append(Vector2(p[0],p[1]))
	else:
		ring = [mid-u*half.x-v*half.y,mid+u*half.x-v*half.y,mid+u*half.x+v*half.y,mid-u*half.x+v*half.y]
	if Geometry2D.is_polygon_clockwise(ring):
		ring.reverse()
	for i in ring.size():
		side(ring[i],ring[(i+1)%ring.size()],spec,low,eave,wall,dice,big)
	var up := func(p: Vector2,y: float) -> Vector3: return Vector3(p.x,y,p.y)
	if b.roof=="flat":
		# 납작한 지붕과 낮은 난간
		var tri := Geometry2D.triangulate_polygon(ring)
		var x := Vector3(u.x,0,u.y)
		var y := Vector3(v.x,0,v.y)
		for i in range(0,tri.size(),3):
			hull.corner("hu_conc" if big else tile,[up.call(ring[tri[i]],eave-.02),up.call(ring[tri[i+1]],eave-.02),up.call(ring[tri[i+2]],eave-.02)],x,-y)
		return
	var out := .42
	var a := half.x+(.30 if b.roof=="gable" else out)
	var c := half.y+out
	var ridge: float = b.ridge
	var fall: float = (ridge-eave)/half.y*out
	var back := minf(half.y*.95,half.x*.8) if b.roof=="hip" else 0.
	for way: float in [-1.,1.]:
		var e: Array = [up.call(mid+u*a*-1.+v*c*way,eave-fall),up.call(mid+u*a+v*c*way,eave-fall)]
		var r: Array = [up.call(mid-u*(a-back),ridge),up.call(mid+u*(a-back),ridge)]
		var x := Vector3(u.x,0,u.y)*-way
		var y: Vector3 = (up.call(mid,ridge)-up.call(mid+v*c*way,eave-fall)).normalized()
		hull.corner(tile,[e[0],e[1],r[1],r[0]],x,y)
		# 처마 두께
		hull.corner("hu_post",[e[0],e[1],e[1]+Vector3.DOWN*.10,e[0]+Vector3.DOWN*.10],x,Vector3.UP)
		if b.roof=="hip":
			var g: Array = [up.call(mid+u*a*way+v*c,eave-fall),up.call(mid+u*a*way-v*c,eave-fall),up.call(mid+u*(a-back)*way,ridge)]
			hull.corner(tile,g,Vector3(-v.x,0,-v.y)*way*-1.,(g[2]-(g[0]+g[1])*.5).normalized())
		else:
			# 박공벽과 그 처마 끝
			var q := mid+u*half.x*way
			hull.corner(wall,[up.call(q-v*half.y,eave),up.call(q+v*half.y,eave),up.call(q,ridge-.04)],Vector3(-v.x,0,-v.y)*way*-1.,Vector3.UP)
			for s: float in [-1.,1.]:
				hull.beam(up.call(mid+u*a*way+v*c*s,eave-fall-.05),up.call(mid+u*a*way,ridge-.05),.12)
	hull.beam(up.call(mid-u*(a-back),ridge+.04),up.call(mid+u*(a-back),ridge+.04),.24)

# 벽 한 면. 밑단은 시멘트, 층마다 창 자리에 불을 드문드문 켠다
func side(p: Vector2,q: Vector2,spec: Dictionary,low: float,eave: float,wall: String,dice: RandomNumberGenerator,big: bool) -> void:
	var long := p.distance_to(q)
	if long<.05:
		return
	var d := (q-p)/long
	var x := Vector3(-d.x,0,-d.y)
	var n := Vector2(-d.y,d.x)*-1.
	var sill := maxf(spec.floor+.35,low+.3)
	var up := func(k: Vector2,y: float) -> Vector3: return Vector3(k.x,y,k.y)
	hull.corner(wall,[up.call(p,sill),up.call(q,sill),up.call(q,eave),up.call(p,eave)],x,Vector3.UP)
	hull.corner("hu_conc",[up.call(p+n*.03,low),up.call(q+n*.03,low),up.call(q+n*.03,sill),up.call(p+n*.03,sill)],x,Vector3.UP)
	if long<2.2:
		return
	var mid := (p+q)*.5
	var street_side := false
	if "front" in spec:
		var f := (Vector2(spec.front[0],spec.front[1])+Vector2(spec.front[2],spec.front[3]))*.5
		street_side = Geometry2D.get_closest_point_to_segment(f,p,q).distance_to(f)<1.2
	var floors := maxi(1,roundi((eave-spec.floor)/2.9))
	var step := 3.4 if big else 2.7
	var many := int((long-.6)/step)
	for level in floors:
		var y: float = spec.floor+level*(eave-spec.floor)/floors
		for i in many:
			var s := (i+.5-many*.5)*step+dice.randf_range(-.25,.25)*float(not big)
			if level==0 and street_side and i==many/2:      # 길을 보는 문
				put("al_shut" if dice.randf()<.35 else "bw_door",mid+d*s,n,y+.05,x,1.9)
				continue
			if dice.randf()<(.12 if street_side or big else .45):
				continue
			var lit := dice.randf()<.5
			put(["hu_win","hu_winw","hu_bath"][dice.randi()%3] if lit else ["hu_wing","hu_wind","hu_slit"][dice.randi()%3],mid+d*s,n,y+(1.0 if level==0 else .75),x,1.)

func put(title: String,at: Vector2,n: Vector2,y: float,x: Vector3,high: float) -> void:
	var s: Vector2 = town.extent(title)*(high if high==1. else 1.)
	if high!=1.:
		s *= high/s.y
	var p := Vector3(at.x+n.x*.05,y+s.y,at.y+n.y*.05)+x*-s.x*.5
	town.face(title,p,x,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)

# --- 나무 -----------------------------------------------------------------

func trees() -> void:
	var dye: GDScript = load("res://pixel/QuietDye.gd")
	var plot: GDScript = load("res://pixel/QuietPlot.gd")
	var white: GDScript = load("res://pixel/QuietWhite.gd")
	const ART := ["vg_tree0","vg_tree1","vg_bush","vg_bamboo"]
	var piles := {}
	for k: Array in JSON.parse_string(FileAccess.get_file_as_string("res://pixel/art/village_trees.json")):
		if town.longer and k[1]>100. and absf(k[3])<10.: continue      # 촬영용으로 늘린 거리가 지나는 자리
		var key := Vector3i(int(k[0]),floori(k[1]/60.),floori(k[3]/60.))
		if key not in piles:
			piles[key] = []
		if not Midway.inside(Vector3(k[1],k[2],k[3])) and not Midway.blocks(k[1],k[3],2.3) and not (town.quiet and (dye.covers(k[1],k[3]) or plot.covers(k[1],k[3]) or white.covers(k[1],k[3]) or load("res://pixel/QuietCamphor.gd").covers(k[1],k[3]) or load("res://pixel/QuietBank.gd").covers(k[1],k[3]))): piles[key].append(k)
	for key: Vector3i in piles:
		var title: String = ART[key.x]
		town.skin(title,"tree").set_shader_parameter("reach",reach)
		var s: Vector2 = town.extent(title)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for turn_ in 2:      # 두 장을 엇갈려 세운다
			var x := Vector3.RIGHT.rotated(Vector3.UP,turn_*PI*.5)
			town.face(title,Vector3.UP-x*.5*s.x/s.y,x,Vector3.DOWN,Vector2(s.x/s.y,1.),Vector2.ZERO,tool,Vector2i.ONE,true)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = tool.commit()
		many.instance_count = piles[key].size()
		for i in many.instance_count:
			var k: Array = piles[key][i]
			many.set_instance_transform(i,Transform3D(Basis(Vector3.UP,fmod(k[1]*7.+k[3]*3.,TAU)).scaled(Vector3(1,1,1)*k[4]),Vector3(k[1],k[2],k[3])))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = town.skin(title)
		town.street.add_child(node)

# --- 난간, 전봇대, 전선 -----------------------------------------------------

const POLE := 8.4
const KEPT := 27
func gear() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/village_gear.json"))
	var was: Array = [town.stage,town.bins]
	var plots := {}      # 60 m 칸마다 따로 묶어 안 보이는 데는 그리지 않는다
	var plot := func(p: Vector3) -> void:
		var key := Vector2i(floori(p.x/60.),floori(p.z/60.))
		if key not in plots:
			var node := Node3D.new()
			town.street.add_child(node)
			plots[key] = [node,{}]
		town.stage = plots[key][0]
		town.bins = plots[key][1]
		hull.home = plots[key][0]
	for line: Array in Midway.trim(data.rails,town.quiet!=null):
		var ps: Array = line.map(func(k: Array) -> Vector3: return Vector3(k[0],k[1],k[2]))
		if ps[0].z>-42. and ps[0].z<-24. and ps[0].x>-80. and ps[0].x<0.:      # 시장 맞은편 돌축대 위의 흰 난간
			plot.call(ps[ps.size()/2])
			banks.append(ps)
			var runs: Array = [ps]
			if town.quiet:      # 전철 보는 자리(QuietSeat.gd)에서는 난간이 밖으로 돌아 나간다
				var gap := ps.filter(func(q: Vector3) -> bool: return q.x>-54.6 and q.x<-48.6)
				if gap.size()>1: runs = [ps.slice(0,ps.find(gap[0])+1),ps.slice(ps.find(gap[-1]))]
			for run: Array in runs: load("res://pixel/Kit.gd").new().on(town).fence("fr_tube",run,1.05,1.8)
			continue
		for i in ps.size():
			plot.call(ps[i])
			town.crate("vg_pipe","vg_pipe",ps[i]+Vector3.DOWN*.2,.06,0.,true,Vector2(.06,1.12))
			if i+1<ps.size():
				for y: float in [.46,.88]:
					bar(ps[i]+Vector3.UP*y,ps[i+1]+Vector3.UP*y,.045)
	for line: Array in data.lines:
		var ps: Array = line.map(func(k: Array) -> Vector3: return Vector3(k[0],k[1]+.022,k[2]))
		for i in range(0,ps.size()-1,8):
			plot.call(ps[i])
			var part := ps.slice(i,i+9)
			if town.quiet: part = part.filter(func(q: Vector3) -> bool: return q.x<-32. or q.x>4. or q.z<-12.5 or q.z>-9.)      # 난간 안쪽 보도 위로는 찻길 줄이 지나지 않는다
			if part.size()>1: stripe(part,.15,"vg_line")
	var kit: RefCounted = load("res://pixel/Kit.gd").new()
	kit.town = town
	kit.right = Vector3.RIGHT
	# 시장 앞 큰길 건너: 철길을 따라 길턱과 흰 울타리
	for line: Array in data.lines:
		var ps: Array = line.map(func(k: Array) -> Vector3: return Vector3(k[0],k[1],k[2])).filter(func(q: Vector3) -> bool: return q.x>-78. and q.x<(40. if town.quiet else -8.) and q.z<-11.8-(q.x+76.)*.2)
		if ps.size()<4: continue
		if ps[0].x>ps[-1].x: ps.reverse()
		var back := func(far: float) -> Array: return ps.map(func(q: Vector3) -> Vector3: return q+Vector3(-.24,0,-.97)*far)
		plot.call(ps[ps.size()/2])
		if town.quiet:      # 육교에 가까워지면 보도가 넓어지고 차로가 셋에서 둘이 된다. 그 보도와 담은 QuietUnder.gd 가 짓는다
			kit.curb("pz_curb",back.call(.45).filter(func(q: Vector3) -> bool: return q.x<-28.6))
			kit.fence("rl_steel",back.call(.95).filter(func(q: Vector3) -> bool: return q.x<-29.6),.80,1.9)
			kit.fence("rl_steel",back.call(.95).filter(func(q: Vector3) -> bool: return q.x>-18.4),.92,1.9)
		else:
			kit.curb("pz_curb",back.call(.45))
			kit.fence("rl_steel",back.call(.95),.80,1.9)
		var spot := func(x: float,far: float) -> Vector3:      # 길가 선을 따라 x 인 자리
			var row: Array = back.call(far)
			for i in row.size()-1:
				if row[i].x<=x and row[i+1].x>=x: return row[i].lerp(row[i+1],(x-row[i].x)/maxf(row[i+1].x-row[i].x,.001))
			return row[0]
		const WAY := .24      # 길이 놓인 방향
		kit.busstop(spot.call(-40.1,.68),WAY)      # 원본 N296: 흰 이층집 오른쪽 끝 앞의 정류장
		kit.halt(spot.call(-39.2,.62),WAY)
		kit.bench(spot.call(-38.1,.40)+Vector3.UP*.10,WAY)
		for x: float in [-52.5,-48.5]: kit.board(spot.call(x,.88),WAY)
		kit.right = Vector3.RIGHT
		if town.quiet:
			var under: GDScript = load("res://pixel/QuietUnder.gd")
			stripe(ps.map(func(q: Vector3) -> Vector3: return under.off_n(q.x,under.orange_n(q.x),.05)),.16,"rl_yellow")
			for i in range(0,ps.size()-1):
				if i%3 and ps[i].x<-16.: continue      # 육교 밑부터는 끊기지 않는 가장자리 줄
				stripe([ps[i],ps[i+1]].map(func(q: Vector3) -> Vector3: return under.off_n(q.x,under.dash_n(q.x),.05)),.14,"vg_line")
		else:
			stripe(back.call(-3.3).map(func(q: Vector3) -> Vector3: return q+Vector3.UP*.03),.16,"rl_yellow")
			var lane: Array = back.call(-6.7)
			for i in range(0,lane.size()-1,3): stripe([lane[i]+Vector3.UP*.03,lane[i+1]+Vector3.UP*.03],.14,"vg_line")
		var rail: RefCounted = load("res://pixel/Rail.gd").new()
		rail.town = town
		rail.build(ps,plot)
		train = load("res://pixel/Train.gd").new()
		train.build(town,rail.aside(ps,rail.TRACKS[0][0],rail.TRACKS[0][1]+.211))
	var tops: Array = []
	for i in data.poles.size():
		var k: Array = data.poles[i]
		var p := Midway.pole(i,Vector3(k[0],k[1],k[2]))
		plot.call(p)
		var way := 0.
		for w: Array in data.wires:
			if i in [int(w[0]),int(w[1])]:
				var a: Array = data.poles[int(w[0])]
				var b: Array = data.poles[int(w[1])]
				way = atan2(b[0]-a[0],b[2]-a[2])
				break
		tops.append([p,way])
		if i==KEPT: continue      # 어귀의 전봇대는 Outer.gd 가 둥글게 세운다
		kit.post(p,POLE,way,i%3==0)
		if i%2==0 and not (town.quiet and Midway.inside(p)):      # 가로등. 한적한 자리의 것은 QuietYard.gd 가 단다
			var o := Basis(Vector3.UP,way).x*(1. if i%4==0 else -1.)
			bar(p+Vector3.UP*4.6,p+Vector3.UP*4.9+o*.8,.05)
			town.crate("vg_lamp","vg_lamp",p+Vector3.UP*4.74+o*.95,.20,way,true,Vector2(.42,.14))
			var l: OmniLight3D = town.lamp(p+Vector3.UP*4.5+o*.95,"ffc47c",2.2,7.5)
			l.distance_fade_enabled = true
			l.distance_fade_begin = 34.
			l.distance_fade_length = 14.
	for key: Vector2i in plots:
		plots[key][0].name = "gear_%d_%d"%[key.x,key.y]
		town.stage = plots[key][0]
		town.bins = plots[key][1]
		town.pack()
		for part in plots[key][0].find_children("*","MeshInstance3D",true,false):
			part.material_override = airy(part.material_override)
	town.stage = was[0]
	town.bins = was[1]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for w: Array in data.wires:
		if town.quiet and data.poles[int(w[0])][2]<-144. and data.poles[int(w[1])][2]<-144.: continue      # 먼 산의 줄은 한데 겹쳐 굵은 띠로 보인다
		var a: Array = tops[int(w[0])]
		var b: Array = tops[int(w[1])]
		if town.quiet and over_bridge(a[0],b[0]): continue
		var x := Basis(Vector3.UP,a[1]).x
		var y := Basis(Vector3.UP,b[1]).x
		y *= signf(x.dot(y)+.0001)
		for s: Array in [[-.66,POLE-.24],[0.,POLE-.24],[.66,POLE-.24],[-.4,POLE-.9],[.4,POLE-.9]]:
			town.wire(tool,a[0]+Vector3.UP*s[1]+x*s[0],b[0]+Vector3.UP*s[1]+y*s[0],.35+.02*a[0].distance_to(b[0]))
	var node := MeshInstance3D.new()
	node.name = "wires"
	node.mesh = tool.commit()
	node.material_override = town.thin(0,Color("0b0a14"))
	node.custom_aabb = AABB(Vector3(-330,-10,-300),Vector3(500,140,460))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	town.street.add_child(node)

# 육교 위를 머리 높이로 지나는 줄인가(한적한 길에서는 걷지 않는다)
func over_bridge(a: Vector3,b: Vector3) -> bool:
	if (a.x+13.3)*(b.x+13.3)>=0.: return false
	var p := a.lerp(b,(-13.3-a.x)/(b.x-a.x))
	return p.z>-41. and p.z<-16. and p.y+POLE-2.<6.29+3.

# 바닥에 그은 선. 꺾인 자리에서 벌어지지 않게 모서리를 나눠 쓴다
func stripe(ps: Array,w: float,art: String) -> void:
	var sides := []
	for i in ps.size():
		var d: Vector3 = ps[mini(i+1,ps.size()-1)]-ps[maxi(i-1,0)]
		if ps.size()>3 and i in [0,ps.size()-1] and ps[0].distance_to(ps[-1])<.01:
			d = ps[1]-ps[-2]
		d.y = 0.
		sides.append(d.normalized().cross(Vector3.UP)*w*.5)
	for i in ps.size()-1:
		var x: Vector3 = (ps[i+1]-ps[i]).normalized()
		hull.corner(art,[ps[i]-sides[i],ps[i]+sides[i],ps[i+1]+sides[i+1],ps[i+1]-sides[i+1]],x,Vector3.UP.cross(x).normalized())

# 두 점을 잇는 네모난 관
func bar(a: Vector3,b: Vector3,w: float,art := "vg_bar") -> void:
	var x := (b-a).normalized()
	var side_ := x.cross(Vector3.UP).normalized()*w*.5
	var up := side_.cross(x).normalized()*w*.5
	for k: Array in [[side_,up],[-side_,up],[up,side_],[-up,side_]]:
		hull.corner(art,[a+k[0]-k[1],b+k[0]-k[1],b+k[0]+k[1],a+k[0]+k[1]],x,x.cross(k[0]).normalized())

# --- 집 이름표 --------------------------------------------------------------

func names() -> void:
	if tags:
		for tag in tags:
			tag.queue_free()
		tags = []
		return
	for id: String in specs:
		var b: Dictionary = specs[id].blocks[0]
		var tag := Label3D.new()
		tag.text = id
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.font_size = 64
		tag.pixel_size = .012
		tag.position = Vector3(b.box[0],b.ridge+1.,b.box[1])
		tag.visibility_range_end = 60.
		town.street.add_child(tag)
		tags.append(tag)
