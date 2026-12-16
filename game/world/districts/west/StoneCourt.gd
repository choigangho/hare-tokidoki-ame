extends "res://world/buildings/Shop.gd"
## B2302 처마에서 옹벽까지. 지도상 막힌 자리에 작은 지장당과 참배석을 연출한다.
const AREA := Rect2(32.27,-35.92,4.53,11.24)
const LEVEL := 2.694
const CENTER := 34.53
const SLATE := "8c8980"
const ASH := "96938a"
const CEDAR := "754e37"
const IRON := "475754"
const POSTS := [Vector2(33.47,-25.46),Vector2(33.46,-26.86),Vector2(36.55,-25.49),Vector2(36.54,-26.89)]
const STEPS := [31.04,31.44,31.84]
const RISE := .144
const WIDTH := 1.8
var concrete: Texture2D
var tubes := {}

static func floor_at(p: Vector2,base: float) -> float:
	if absf(p.x-CENTER)>WIDTH*.5 or p.y> -24.8:
		return base
	var h := LEVEL
	for n: float in STEPS:
		if -p.y>=n:
			h += RISE
	return h

static func blocked(p: Vector2) -> bool:
	for post: Vector2 in POSTS:
		if post.distance_squared_to(p)<.275*.275:
			return true
	if -p.y>33.46:
		return true
	if -p.y>30.72:
		return absf(p.x-CENTER)>.744
	if -p.y>27.28:
		return p.x<33.59 or p.x>35.55
	return p.y< -25.19 and (p.x<33.21 or p.x>36.05)

func part_material(tint: String) -> Material:
	if tint==CEDAR:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in [SLATE,ASH]:
		mat.albedo_texture = concrete
		mat.uv1_world_triplanar = true
		mat.uv1_triplanar = true
		mat.albedo_color *= Color(1.48,1.48,1.48)
	return mat

func build(poly: Array,wood: Texture2D,cement: Texture2D,wall: Material) -> Array:
	concrete = cement
	timber = wood
	var plants := []
	# 기존 지붕 아래 면 5.369 m. 같은 윤곽으로 합판 밑면과 네 귀의 보를 잇는다.
	var roof := preload("res://world/districts/station/StationPlatform.gd").new()
	add_child(roof)
	roof.fit_canopy(poly,5.369)
	for q: Vector2 in POSTS:
		var a := Vector3(q.x,LEVEL,q.y)
		piece(a+Vector3.UP*1.23,Vector3(.106,2.77,.105),IRON)
		piece(a+Vector3.UP*.023,Vector3(.214,.382,.214),SLATE)
		piece(a+Vector3.UP*2.552,Vector3(.169,.117,.174),CEDAR)
		var sign_x := 1. if q.x<35. else -1.
		span(a+Vector3.UP*2.113,a+Vector3(.47*sign_x,2.576,0),.062,.068,IRON)
	for j in 2:
		var a: Vector2 = POSTS[j]
		var b: Vector2 = POSTS[j+2]
		span(Vector3(a.x,5.258,a.y),Vector3(b.x,5.258,b.y),.118,.19,CEDAR)
	lantern(Vector3(33.955,5.176,-25.475))
	# 가게 뒤 실외기와 처마 사이. 통풍을 위해 세로살 사이를 띄운다.
	for n: float in [27.6,29.12,30.64]:
		piece(Vector3(35.89,3.192,-n),Vector3(.067,1.33,.064),IRON)
		piece(Vector3(35.89,2.663,-n),Vector3(.141,.202,.147),SLATE)
	for j in 34:
		piece(Vector3(35.834,3.24,-27.61-j*.091),Vector3(.041,1.094,.059),CEDAR)
	for h: float in [2.799,3.686]:
		piece(Vector3(35.872,h,-29.12),Vector3(.043,.052,3.116),IRON)
	piece(Vector3(35.856,3.831,-29.12),Vector3(.168,.061,3.196),IRON)
	# 돌판은 주택 양옆 배수로를 남긴다. 바닥 이음매를 엇갈리게 둔다.
	piece(Vector3(CENTER,LEVEL-.17,-27.92),Vector3(WIDTH,.292,6.24),SLATE)
	for i in 12:
		var cut := -.19 if i%2 else .21
		for side: float in [-1.,1.]:
			var edge := side*WIDTH*.5
			piece(Vector3(CENTER+(edge+cut)*.5,LEVEL-.143,-25.06-i*.52),Vector3(absf(edge-cut)-.01,.286,.51),SLATE if (i+int(side))%3 else ASH)
	for i in STEPS.size():
		var n: float = STEPS[i]
		var depth := .4 if i<2 else 2.95
		var y := LEVEL+RISE*(i+1)
		piece(Vector3(CENTER,y-.43,-n-depth*.5),Vector3(WIDTH,.86,depth),ASH)
		for j in 2:
			piece(Vector3(CENTER,y+.001,-n-.044-j*.023),Vector3(1.63,.003,.008),SLATE)
	for side: float in [-1.,1.]:
		var x := CENTER+side*.96
		piece(Vector3(x,LEVEL-.114,-27.92),Vector3(.124,.296,6.24),SLATE)
		span(Vector3(x,LEVEL-.136,-31.04),Vector3(x,LEVEL+.296,-32.24),.158,.71,SLATE)
		piece(Vector3(x,LEVEL+.173,-33.46),Vector3(.156,.925,2.49),SLATE)
		piece(Vector3(CENTER+side*1.108,2.604,-26.05),Vector3(.164,.04,2.51),IRON)
		for j in 39:
			piece(Vector3(CENTER+side*1.108,2.631,-24.827-j*.064),Vector3(.17,.018,.032),SLATE)
		for i in 6:
			plants.append(["sedge" if i%3 else "meadow",CENTER+side*1.169,2.56,-27.68-i*.55,.74+.17*sin(i),i*2.19])
		for i in 3:
			plants.append(["bloom",CENTER+side*.714,LEVEL+3*RISE,-33.26-i*.403,.63+.13*i,i*1.5])
	var shrine := preload("res://world/roads/Roadside.gd").new()
	add_child(shrine)
	shrine.build(wood,wall,cement)
	shrine.transform = Transform3D(Basis.IDENTITY,Vector3(CENTER,LEVEL+RISE*3+.472,-34.51))
	backdrop()
	finish_tubes(tubes,24)
	finish_parts()
	return plants

func lantern(top: Vector3) -> void:
	tube(tubes,top-Vector3.UP*.084,.012,.18,IRON)
	var c := top-Vector3.UP*.4
	tube(tubes,c,.142,.419,"be4932")
	for j in 17:
		tube(tubes,c+Vector3.UP*(j-8)*.024,.146,.005,"933824")
	for side: float in [-1.,1.]:
		tube(tubes,c+Vector3.UP*side*.215,.119,.042,IRON)
		tube(tubes,c+Vector3.UP*side*.194,.144,.021,PAPER)

func backdrop() -> void:
	var vines := HareGlory.new()
	add_child(vines)
	vines.position = Vector3(CENTER,2.656,-35.244)
	vines.leaves.rng.seed = 2302
	for j in 19:
		var x := (j-9)*.148
		var h := 3.24+.082*sin(j*2.83)
		vines.piece(Vector3(x,h*.5,0),Vector3(.134,h,.052),vines.WOOD if j%3 else "795841")
		if j<5 or j>13:
			vines.climb(Vector3(x,.069,.174),2.72+.41*cos(j*1.48),.018,j)
	for y: float in [.49,1.82,2.99]:
		vines.piece(Vector3(0,y,.052),Vector3(2.8,.058,.052),vines.FRAME)
	vines.finish_vines()
	vines.finish_parts()
