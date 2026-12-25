class_name HareGrove
extends Node3D
## 신사 뒤 숲. 본당과 학교 사이 흙길을 구실잣밤나무가 덮고, 가장자리에는 대나무 덤불이, 바닥에는 낙엽과 맥문동, 고사리가 깔린다.
## 모형은 tools/trees/forest.py, 그림은 tools/trees/twigs.py 와 floor.py 가 만든다.
const TRAIL: Array[Vector2] = [Vector2(250,-209),Vector2(245,-213),Vector2(238,-219),Vector2(238,-229),Vector2(231,-232),Vector2(222,-234.5),Vector2(218,-235)]
const ROAD: Array[Vector2] = [Vector2(208,-222),Vector2(216,-229.5),Vector2(224,-229),Vector2(230,-222),Vector2(234,-212),Vector2(236,-204)]
## 숲이 덮는 땅
const WOOD: PackedVector2Array = [Vector2(234.6,-207.5),Vector2(247,-208.5),Vector2(247.5,-216),Vector2(244.5,-222),Vector2(243.5,-230),Vector2(246,-239),Vector2(262,-243.5),Vector2(262,-250),Vector2(254,-257),Vector2(238,-259),Vector2(224,-254),Vector2(217.5,-244),Vector2(219,-236.5),Vector2(223,-231.2),Vector2(228.4,-224.4),Vector2(231.6,-215)]
const CELL := .2
const CORNER := Vector2(216,-260)
const WIDE := 235
const DEEP := 262
## 고운 모형이 서는 거리. 그 너머는 가벼운 모형이 선다.
const NEAR := 34.
## 껍질 굴곡까지 있는 줄기가 서는 거리. 나무 한가운데까지 잰다.
const TOUCH := 11.5
## 풀과 대나무, 낙엽이 잎을 휘지 않은 판(_thin)으로 바뀌는 거리. 묶음 한가운데까지 잰다.
const THIN := {"take":17.,"shrub":15.,"tuft":14.,"litter":13.,"stone":18.}
## 모형이 그림으로 바뀌는 거리. 나무 한가운데까지 재고, 둘 사이에서 점점이 섞인다.
const CARD_SWAP := {"oak":Vector2(16,21),"matsu":Vector2(16,21),"sugi":Vector2(16,21),"shii":Vector2(13,17),"momiji":Vector2(12,16),"young":Vector2(10,13)}
var land := PackedFloat32Array()
var trunks: Array[Vector3] = []   # x, z, 걸을 때 막는 반지름
var camera: Camera3D
var shade: ShaderMaterial
var under := 0.
var was_inside := false
## 숲에 들고 날 때 한 번씩 부른다.
var crossed: Callable
var scans := scanned()
var coats: Array[ShaderMaterial] = []
var cards := HareCards.read()
var line := PackedVector2Array()
var spots: Array[Vector3] = []   # x, z, 비워 둘 반지름
var rng := RandomNumberGenerator.new()

static func covers(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p,WOOD)

## 구운 숲 자료가 없는 옛 지도에서는 숲 없이 그대로 둔다.
static func ready() -> bool:
	return FileAccess.file_exists(ProjectSettings.globalize_path("res://generated/forest/sugi0_far.glb"))

func build(soil: Array[Node]) -> void:
	survey(soil)
	var bend := Curve2D.new()
	for i in TRAIL.size():
		var a := TRAIL[maxi(i-1,0)]; var b := TRAIL[mini(i+1,TRAIL.size()-1)]
		bend.add_point(TRAIL[i],(a-b)*.17,(b-a)*.17)
	line = bend.tessellate(4,3.)
	rng.seed = 20261224
	# 한곳만 찍을 때는 먼 땅을 비운 채 켜진다. 딛고 설 땅이 없으면 숲도 세우지 않는다.
	if Array(land).all(func(h: float) -> bool: return h==-INF): return
	lay_floor(); plant(); scatter(); motes()

# 흙 삼각형을 20cm 칸에 옮겨 땅 높이를 읽는다.
func survey(soil: Array[Node]) -> void:
	land.resize(WIDE*DEEP); land.fill(-INF)
	var span := Rect2(CORNER,Vector2(WIDE,DEEP)*CELL)
	for node: MeshInstance3D in soil:
		var box := node.global_transform*node.get_aabb()
		if not span.intersects(Rect2(box.position.x,box.position.z,box.size.x,box.size.z)): continue
		var tri := node.mesh.get_faces()
		for i in range(0,tri.size(),3):
			var a := node.global_transform*tri[i]; var b := node.global_transform*tri[i+1]; var c := node.global_transform*tri[i+2]
			var low := (Vector2(minf(a.x,minf(b.x,c.x)),minf(a.z,minf(b.z,c.z)))-CORNER)/CELL; var high := (Vector2(maxf(a.x,maxf(b.x,c.x)),maxf(a.z,maxf(b.z,c.z)))-CORNER)/CELL
			if high.x<0. or high.y<0. or low.x>WIDE-1 or low.y>DEEP-1: continue
			var area := (b.z-c.z)*(a.x-c.x)+(c.x-b.x)*(a.z-c.z)
			if absf(area)<1e-7: continue
			for z in range(maxi(0,ceili(low.y)),mini(DEEP-1,floori(high.y))+1):
				for x in range(maxi(0,ceili(low.x)),mini(WIDE-1,floori(high.x))+1):
					var p := CORNER+Vector2(x,z)*CELL
					var u := ((b.z-c.z)*(p.x-c.x)+(c.x-b.x)*(p.y-c.z))/area; var v := ((c.z-a.z)*(p.x-c.x)+(a.x-c.x)*(p.y-c.z))/area
					if u>=-.001 and v>=-.001 and u+v<=1.001: land[z*WIDE+x] = maxf(land[z*WIDE+x],u*a.y+v*b.y+(1.-u-v)*c.y)

func height(x: float,z: float) -> float:
	var g := (Vector2(x,z)-CORNER)/CELL; var i := clampi(floori(g.x),0,WIDE-2); var j := clampi(floori(g.y),0,DEEP-2); var f := g-Vector2(i,j); var k := j*WIDE+i
	return lerpf(lerpf(land[k],land[k+1],f.x),lerpf(land[k+WIDE],land[k+WIDE+1],f.x),f.y)

func blocks(at: Vector2) -> bool:
	if not covers(at): return false
	for t in trunks:
		if Vector2(t.x,t.y).distance_squared_to(at)<t.z*t.z: return true
	return false

# 잎 사이마다 틈으로 읽혀 푸르게 덮이는 접촉 그늘을 숲 안에서만 줄인다.
func _process(delta: float) -> void:
	if not camera or not shade: return
	var inside := 1. if covers(Vector2(camera.global_position.x,camera.global_position.z)) else 0.
	if was_inside!=(inside>0.):
		was_inside = inside>0.
		if crossed.is_valid(): crossed.call(was_inside)
	if under==inside: return
	under = move_toward(under,inside,delta*.8)
	shade.set_shader_parameter("crease_most",lerpf(.52,.10,under))

func picture(name: String,normal := false) -> ImageTexture:
	return HarePictures.file(ProjectSettings.globalize_path("res://%s" % (name.replace("forest/","generated/forest/") if name.begins_with("forest/") else "assets/textures/"+name)),normal)

## 잎의 얇기는 법선 그림의 파란 칸에 담겨 있다. 법선을 압축하면 그 칸이 사라지므로 절반 크기로 따로 떼어 둔다. 한 장에 0.2MB 가 안 된다.
func thinness(name: String) -> ImageTexture:
	var path := ProjectSettings.globalize_path("res://%s" % name.replace("forest/","generated/forest/"))
	var held := HarePictures.known(path+"|thin")
	if held: return held
	var image := Image.load_from_file(path)
	if not image: return null
	image.convert(Image.FORMAT_RGB8)
	# 두 칸을 밀어 파란 칸이 첫 칸에 오게 한다. 한 칸만 담는 압축은 첫 칸을 쓴다.
	var raw := image.get_data().slice(2); raw.append_array(PackedByteArray([0,0]))
	image = Image.create_from_data(image.get_width(),image.get_height(),false,Image.FORMAT_RGB8,raw)
	image.resize(image.get_width()/2,image.get_height()/2,Image.INTERPOLATE_BILINEAR); image.generate_mipmaps()
	if HarePictures.fits(image) and not HarePictures.plain: image.compress_from_channels(Image.COMPRESS_S3TC,Image.USED_CHANNELS_R)
	return HarePictures.keep(path+"|thin",image)

func away(p: Vector2,way: PackedVector2Array) -> float:
	var best := INF
	for i in way.size()-1:
		best = minf(best,p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,way[i],way[i+1])))
	return sqrt(best)

## 메가스캔이 있는 컴퓨터에서는 흙과 낙엽 바닥을 그것으로 바꾼다. 풀과 나무는 유럽 종이라 쓰지 않는다. 원본은 저장소에 없다.
static func scanned() -> bool:
	return not "--no-scans" in OS.get_cmdline_user_args() and FileAccess.file_exists(ProjectSettings.globalize_path("res://assets/fab/scans/%s_Color.jpg" % "leaf_litter"))

func scan(name: String,channel: String) -> ImageTexture:
	return HarePictures.file(ProjectSettings.globalize_path("res://assets/fab/scans/%s_%s.jpg" % [name,channel]),channel!="Color")

func inset(p: Vector2) -> float:
	var ring := WOOD.duplicate(); ring.append(WOOD[0])
	return away(p,ring)*(1. if covers(p) else -1.)

func coat(shader: Shader,values: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = shader
	for k: String in values: m.set_shader_parameter(k,values[k])
	coats.append(m)
	return m

# 역광에서 비치는 세기(glow)는 해가 나무 바로 뒤에 있는 거리 사진에 맞췄다. 상록수의 두꺼운 잎은 거의 검고 단풍과 대나무는 환하다.
# 나무의 색을 바꾸면 먼 나무 그림도 다시 찍는다(tools/cards/cards.py --again).
func skins(kind: String) -> Array[ShaderMaterial]:
	var pine := kind.begins_with("sugi"); var rock := kind.begins_with("stone"); var maple := kind.begins_with("momiji"); var red := kind.begins_with("matsu"); var needle := pine or red
	var cane := kind.begins_with("take"); var tuft := kind.begins_with("tuft")
	var twig := "take" if cane else "matsu" if red else "sugi" if pine else ("momiji" if maple else ("fern" if kind.begins_with("fern") else "shii"))
	var bark := "bark_matsu" if red else ("bark_sugi" if pine else "bark_shii")
	var wood := coat(preload("res://shaders/GroveBark.gdshader"),{"bark":picture("forest/%s_Color.png" % bark) if not rock else picture("cc0/Concrete048/Concrete048_1K-JPG_Color.jpg"),
		"bark_way":picture("forest/%s_Normal.png" % bark,true) if not rock else picture("cc0/Concrete048/Concrete048_1K-JPG_NormalGL.jpg",true),
		"moss":picture("forest/moss_Color.png"),"moss_way":picture("forest/moss_Normal.png",true),"triplanar":1. if rock else 0.,
		"cover":0. if kind.begins_with("twigs") or cane else .95 if rock else (.62 if pine else (.2 if red else .55)),"foot":1.1 if pine else .8,"tint":Color(.55,.54,.50) if rock else (Color(.74,.92,.46) if cane else (Color.WHITE if needle or maple else Color(.80,.77,.72)))})
	if kind.begins_with("litter"):
		return [wood,coat(preload("res://shaders/GroveLeaf.gdshader"),{"foliage":picture("forest/litter_Color.png"),"facing":picture("forest/litter_Normal.png",true),"thin":thinness("forest/litter_Normal.png"),"bend":0.,"glow":.35,"gloss":.35})]
	if tuft:
		return [wood,coat(preload("res://shaders/GroveLeaf.gdshader"),{"foliage":picture("forest/blade_Color.png"),"facing":picture("forest/blade_Normal.png",true),"thin":thinness("forest/blade_Normal.png"),"bend":.02,"glow":.6,"gloss":.42})]
	return [wood,coat(preload("res://shaders/GroveLeaf.gdshader"),{"foliage":picture("forest/twig_%s_Color.png" % twig),"facing":picture("forest/twig_%s_Normal.png" % twig,true),"thin":thinness("forest/twig_%s_Normal.png" % twig),"thin_blank":.354 if needle else 0.,
		"deep":1. if kind.begins_with("fern") else 0.,"bend":.05 if needle else (.02 if kind.begins_with("fern") else .035),"glow":.4 if needle else (1. if maple else (.5 if cane else (.5 if kind.begins_with("fern") else .55))),"gloss":.3 if needle else (.12 if kind.begins_with("fern") else .36),"tint":Color(1.35,1.32,1.2) if needle else (Color(1.2,1.2,1.1) if maple else (Color(.86,.92,.62) if kind.begins_with("fern") else Color(1.22,1.2,1.02)))})]

func model(kind: String) -> ArrayMesh:
	var doc := GLTFDocument.new(); var state := GLTFState.new()
	if doc.append_from_file(ProjectSettings.globalize_path("res://generated/forest/%s.glb" % kind),state)!=OK:
		push_error("[grove] 모형 없음 "+kind); return null
	var mesh := (state.get_meshes()[0] as GLTFMesh).mesh.get_mesh(); var both := skins(kind)
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i,both[0 if mesh.surface_get_material(i).resource_name=="wood" else 1])
	return mesh

# 다시 굽지 않은 컴퓨터에는 가벼운 모형이 없다. 그때는 고운 모형을 그대로 쓴다.
func light(kind: String,plain: ArrayMesh) -> ArrayMesh:
	return model(kind+"_thin") if FileAccess.file_exists(ProjectSettings.globalize_path("res://generated/forest/%s_thin.glb" % kind)) else plain

func many(kind: String,at: Array[Transform3D],reach := 0.,casts := true,skin: Mesh = null,from := 0.,only_shade := false) -> void:
	if at.is_empty(): return
	var group := MultiMesh.new(); group.transform_format = MultiMesh.TRANSFORM_3D; group.mesh = skin if skin else model(kind); group.instance_count = at.size()
	for i in at.size(): group.set_instance_transform(i,at[i])
	var node := MultiMeshInstance3D.new(); node.name = "Grove_"+kind; node.set_meta("kind",kind); node.multimesh = group; node.visibility_range_end = reach; node.visibility_range_begin = from
	if not casts: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if only_shade: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(node)

func rooted(p: Vector2) -> bool:
	return is_finite(height(p.x-.4,p.y)+height(p.x+.4,p.y)+height(p.x,p.y-.4)+height(p.x,p.y+.4))

func slope(p: Vector2) -> Vector3:
	var h := height(p.x,p.y)
	return Vector3(h-height(p.x+.3,p.y),.3,h-height(p.x,p.y+.3)).normalized()

func stand(p: Vector2,turn: float,size: float,tilt := 0.) -> Transform3D:
	var b := Basis(Vector3.UP,turn)*size
	if tilt>0.:
		var up := Vector3.UP.lerp(slope(p),tilt).normalized(); var axis := Vector3.UP.cross(up)
		if axis.length()>1e-4: b = Basis(axis.normalized(),Vector3.UP.angle_to(up))*b
	return Transform3D(b,Vector3(p.x,height(p.x,p.y),p.y))

func roomy(p: Vector2,r: float) -> bool:
	for s in spots:
		if Vector2(s.x,s.y).distance_to(p)<s.z+r: return false
	return true

func plant() -> void:
	var lots := {}
	var put := func(kind: String,p: Vector2,size: float,keep: float) -> void:
		spots.append(Vector3(p.x,p.y,keep)); trunks.append(Vector3(p.x,p.y,({"oak0":.88,"oak1":.72,"oak2":.62,"oak3":.52}.get(kind,.72) if kind.begins_with("oak") else .72 if kind.begins_with("sugi") else .22 if kind.begins_with("young") else .45 if kind.begins_with("matsu") else (.55 if kind.begins_with("shii") else .36))*size)); lots.get_or_add(kind,[] as Array[Transform3D]).append(stand(p,rng.randf()*TAU,size))
	# [수, 길에서 떨어진 거리, 서로 떨어진 거리, 숲 가장자리에서 들어온 거리, 종류]
	# 세토 내해 신사 숲처럼 잣밤나무가 주인이고, 원본 사진의 본당 마당처럼 소나무와 침엽수가 몇 그루 섞인다.
	for rule: Array in [[11,2.7,3.6,1.3,["oak0"]],[26,2.2,2.3,.9,["oak1","oak2","oak3"]],[5,2.0,2.2,.8,["matsu0","matsu1"]],[3,2.6,2.4,1.0,["sugi0","sugi2"]],[26,3.0,1.5,.6,["shii0","shii1"]],[8,1.7,1.3,.5,["momiji0","momiji1"]],[42,2.3,.75,.4,["young0","young1","young1"]]]:
		var made := 0
		for k in 4000:
			if made>=rule[0]: break
			var p := Vector2(rng.randf_range(217,262),rng.randf_range(-259,-208.5)); var d := away(p,line)
			if inset(p)<rule[3] or d<rule[1] or away(p,PackedVector2Array(ROAD))<3.0 or not roomy(p,rule[2]) or not rooted(p): continue
			# 길가부터 빽빽하게
			if rng.randf()>exp(-maxf(d-6.,0.)/9.): continue
			var kinds: Array = rule[4]; put.call(kinds[rng.randi()%kinds.size()],p,rng.randf_range(.80,1.18),rule[2]); made += 1
	# 북쪽 아파트와 본당 옆에는 낮은 상록수를 울타리처럼 둘러 숲 밖이 비치지 않게 한다.
	for k in 420:
		var p := Vector2(rng.randf_range(217,262),rng.randf_range(-259,-208.5)); var e := inset(p); var d := away(p,line)
		if e<.35 or d<3.2 or not (p.y<-243. or p.x>241.5) or away(p,PackedVector2Array(ROAD))<3. or not rooted(p) or not roomy(p,.55): continue
		put.call("shii1" if k%3 else "momiji1",p,rng.randf_range(.38,.72),.75)
	# 멀고 가까운 모형이 무리마다 따로 바뀌게 14m 칸으로 나눈다.
	for kind: String in lots:
		var near := model(kind); var cells := {}
		for t: Transform3D in lots[kind]: cells.get_or_add(Vector2i((Vector2(t.origin.x,t.origin.z)/14.).floor()),[] as Array[Transform3D]).append(t)
		var pine := kind.begins_with("sugi") or kind.begins_with("oak") or kind.begins_with("matsu"); var close: ArrayMesh = model(kind+"_close") if pine else null
		if cards.has(kind):
			var swap: Vector2 = CARD_SWAP[kind.rstrip("0123456789")]; var middle := near.get_aabb().get_center(); var flat := HareCards.stand(cards[kind],kind,near.get_aabb(),swap); coats.append(flat.material)
			for i in near.get_surface_count(): (near.surface_get_material(i) as ShaderMaterial).set_shader_parameter("middle",middle); (near.surface_get_material(i) as ShaderMaterial).set_shader_parameter("swap",swap)
			# 그림자는 눈앞의 나무까지 모두 그림이 드리운다. 잎 수천 장이 겹쳐 찍히던 것이 그루마다 한 장이 되고, 바닥의 볕 무늬는 그대로다.
			# 줄기는 그림이 다 들어설 때까지 그대로 두었다가 그 뒤에서 치운다. 잎만 점점이 자리를 내준다.
			var gone := swap.y+.5
			for c: Vector2i in cells:
				for t: Transform3D in cells[c]:
					var one: Array[Transform3D] = [t]
					if close: many(kind+"_close",one,TOUCH,false,close)
					many(kind,one,gone,false,near,TOUCH if close else 0.)
				many(kind+"_card",cells[c],470.,true,flat)
			continue
		# 그림자는 잎의 수와 자리가 같고 면만 줄인 모형이 대신 드리운다.
		var far := model(kind+"_far"); var thin := light(kind,near)
		for c: Vector2i in cells:
			# 큰 나무 줄기는 눈앞에서 껍질 굴곡까지 있는 모형으로 바뀐다.
			if pine:
				for t: Transform3D in cells[c]:
					var one: Array[Transform3D] = [t]
					many(kind+"_close",one,TOUCH,false,close); many(kind,one,NEAR+3.,false,near,TOUCH); many(kind+"_thin",one,NEAR+3.,true,thin,0.,true)
				many(kind+"_far",cells[c],470.,true,far,NEAR); continue
			many(kind,cells[c],NEAR,false,near); many(kind+"_thin",cells[c],NEAR,true,thin,0.,true); many(kind+"_far",cells[c],470.,true,far,NEAR)

func scatter() -> void:
	var lots := {}
	var trees := spots.duplicate()
	for rule: Array in [["fern",200,.95,.55],["shrub",90,1.5,.6],["take",150,1.7,.35],["tuft",2600,.72,.15],["litter",1300,.0,.15],["twigs",70,.3,.4],["stone",34,1.15,.4]]:
		var made := 0; var kind: String = rule[0]
		for k in 9000:
			if made>=rule[1]: break
			var p := Vector2(rng.randf_range(217,262),rng.randf_range(-259,-208.5)); var d := away(p,line)
			if inset(p)<rule[3] or d<rule[2] or away(p,PackedVector2Array(ROAD))<(.8 if kind in ["litter","tuft","twigs"] else 2.0) or not rooted(p): continue
			if rng.randf()>exp(-maxf(d-4.,0.)/7.): continue
			if kind=="litter" and d<.7 and rng.randf()<.6: continue
			# 대나무는 숲 가장자리에서만 띠를 이룬다. 원본의 뒷길처럼 바깥으로 갈수록 키가 크다.
			if kind=="take" and (inset(p)>2.6 or sin(p.x*.55+p.y*.4)<-.55): continue
			if kind=="tuft" and sin(p.x*1.7+1.1*sin(p.y*1.2))*sin(p.y*1.5+p.x*.6)<rng.randf_range(-.55,.45): continue
			# 고사리는 무리 지어 자란다
			if kind=="fern" and sin(p.x*.9+1.3*sin(p.y*.5))+sin(p.y*1.1+p.x*.3)<.35-rng.randf(): continue
			if not kind in ["litter","tuft"] and trees.any(func(s: Vector3) -> bool: return Vector2(s.x,s.y).distance_to(p)<.55): continue
			var size := rng.randf_range(.75,1.35)
			if kind=="stone": size *= rng.randf_range(.35,1.3)
			var spot := stand(p,rng.randf()*TAU,size,.95 if kind in ["litter","twigs"] else .4)
			if kind=="stone": spot.origin.y += .03*size
			if kind in ["litter","twigs"]: spot.origin.y += .012
			var which := rng.randi()%(2 if kind in ["shrub","twigs"] else 3)
			if kind=="take": which = 2 if d<3. else rng.randi()%2
			lots.get_or_add(kind+str(which),[] as Array[Transform3D]).append(spot); made += 1
	# 한 덩어리로 두면 등 뒤와 먼 곳의 풀과 낙엽까지 늘 그린다.
	for kind: String in lots:
		var reach := 0. if kind.begins_with("stone") else (60. if kind.begins_with("take") else 38.)
		var casts := not (kind.begins_with("litter") or kind.begins_with("tuft") or kind.begins_with("twigs"))
		var shape := model(kind); var cells := {}
		for t: Transform3D in lots[kind]: cells.get_or_add(Vector2i((Vector2(t.origin.x,t.origin.z)/10.).floor()),[] as Array[Transform3D]).append(t)
		var small := kind.rstrip("0123456789"); var turn: float = THIN.get(small,0.)
		var thin := light(kind,shape) if turn>0. else null
		for c: Vector2i in cells:
			many(kind,cells[c],turn if turn>0. else reach,casts and not thin,shape)
			if turn>0.: many(kind+"_thin",cells[c],reach,false,thin,turn)
			if casts and thin: many(kind+"_thin",cells[c],reach,true,thin,0.,true)

func lay_floor() -> void:
	var from := CORNER; var wide := WIDE; var deep := DEEP
	var at := PackedVector3Array(); var tone := PackedColorArray(); var index := PackedInt32Array(); var live := PackedByteArray()
	at.resize(wide*deep); tone.resize(wide*deep); live.resize(wide*deep)
	for j in deep:
		for i in wide:
			var p := from+Vector2(i,j)*CELL; var k := j*wide+i; var e := inset(p)
			if e<-.6: at[k] = Vector3(p.x,0,p.y); continue
			var d := away(p,line); var h := height(p.x,p.y)
			var lump := sin(p.x*1.9+sin(p.y*1.3))*sin(p.y*2.3+1.)*.5+sin(p.x*5.1+p.y*3.7)*.22
			var off := smoothstep(.5,1.4,d)
			at[k] = Vector3(p.x,h+.006+(.008+off*(.022+.022*lump))*smoothstep(.2,1.6,e),p.y)
			var road := away(p,PackedVector2Array(ROAD))
			tone[k] = Color(maxf(1.-smoothstep(.25,1.05,d),.85-.85*smoothstep(.45,1.5,road)),clampf(e/1.6+.5,0.,1.),smoothstep(3.,.8,d)*.5)
			live[k] = 1 if h>1. else 0
	for j in deep-1:
		for i in wide-1:
			var k := j*wide+i
			if live[k] and live[k+1] and live[k+wide] and live[k+wide+1]:
				index.append_array([k,k+1,k+wide,k+1,k+wide+1,k+wide])
	var normal := PackedVector3Array(); normal.resize(at.size()); normal.fill(Vector3.UP)
	for j in range(1,deep-1):
		for i in range(1,wide-1):
			var k := j*wide+i
			if live[k-1] and live[k+1] and live[k-wide] and live[k+wide]:
				normal[k] = Vector3(at[k-1].y-at[k+1].y,CELL*2.,at[k-wide].y-at[k+wide].y).normalized()
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = at; a[Mesh.ARRAY_NORMAL] = normal; a[Mesh.ARRAY_COLOR] = tone; a[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var node := MeshInstance3D.new(); node.name = "GroveFloor"; node.mesh = mesh; node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = coat(preload("res://shaders/GroveFloor.gdshader"),{"fallen":picture("forest/floor_Color.png"),"fallen_way":picture("forest/floor_Normal.png",true),
		"moss":picture("forest/moss_Color.png"),"moss_way":picture("forest/moss_Normal.png",true),"earth":scan("mud_rocks","Color") if scans else picture("cc0/Ground037/Ground037_1K-JPG_Color.jpg"),"earth_way":scan("mud_rocks","NormalGL") if scans else picture("cc0/Ground037/Ground037_1K-JPG_NormalGL.jpg",true),
		"crumb":scan("leaf_litter","Color") if scans else picture("forest/floor_Color.png"),"crumb_way":scan("leaf_litter","NormalGL") if scans else picture("forest/floor_Normal.png",true),
		"crumb_size":.85 if scans else 1.9,"earth_size":1.5 if scans else 1.8,"earth_tint":Color("d8b795") if scans else Color(.5,.40,.32),"crumb_gain":1.9 if scans else .8})
	add_child(node)

func motes() -> void:
	var group := MultiMesh.new(); group.use_custom_data = true; group.transform_format = MultiMesh.TRANSFORM_3D
	var quad := QuadMesh.new(); group.mesh = quad; group.instance_count = 2600
	for i in group.instance_count: group.set_instance_transform(i,Transform3D(Basis(),Vector3(238,30,-232))); group.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	var node := MultiMeshInstance3D.new(); node.name = "GroveMotes"; node.multimesh = group; node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-40,-20,-40),Vector3(80,60,80)); node.material_override = coat(preload("res://shaders/GroveMotes.gdshader"),{})
	add_child(node)
