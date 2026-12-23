extends "res://world/districts/east/HighStreet.gd"
## 본통 동쪽 가게를 짓는 공통 부품(EastStreet.gd, EastSouth.gd).
## 자리는 Arcade.gd와 같이 잰다. a는 N277에서 길을 따라 동쪽, s는 남쪽 거리(m)다.
## 앞면은 z=0, 가게 안쪽은 -z다. 집 벽보다 앞에 세워 움푹한 입구와 진열창에 깊이가 생긴다.
const START := Vector2(278.6,-78.0)
# 이름: [gen 재질, 한 장의 크기 m, 곱하는 색]
const SKINS := {
	"cream": ["p_lithin",2.4,"c8bea8"],
	"plaster": ["p_shikkui",2.4,"c9c3b5"],
	"stain": ["p_mortar_old",2.6,"b9b3a4"],
	"grey": ["p_mortar_spray",2.4,"aaa598"],
	"orange": ["p_wood_fade",1.5,"ff9a55"],
	"shingle": ["p_siding_wood",1.5,"8f7a62"],
	"black": ["p_tw_n45_akacha",1.5,"4a4543"],
	"brick": ["p_tw_brick_stretcher",1.2,"d8b9a2"],
	"white_brick": ["p_tile_square",1.2,"d2d0c8"],
	"tile": ["p_tw_m50_beige",.7,"b3aa9b"],
	"slate": ["p_granite_tread",1.6,"b5b2a9"],
	"panel": ["p_siding_stone",2.4,"cbc5b6"],
	"rib": ["p_siding_rib",1.4,"c4c0b2"],
	"hotel": ["p_alc",2.4,"bcc4d6"],
	"wood": ["p_wood_fade",1.4,"8a5a3c"],
	"asphalt": ["p_asphalt_patched",3.0,"b9b9b6"],
	"concrete": ["p_conc_broom",2.4,"cfcabd"],
}
var gear: HareStreetProps
var feet := PackedVector3Array()
var coats := {}
var panes_of := {}
var ground: Callable
var ready_skins := {}

func begin(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	ground = height
	gear = HareStreetProps.new()
	gear.name = "EastGear"
	add_child(gear)

# 밖에서 보아 왼쪽 끝을 원점으로 잡는다. 북쪽 가게는 서쪽 끝, 남쪽 가게는 동쪽 끝이다.
func plot(a: float,s: float,north: bool) -> void:
	aim(a,s,Vector3(ALONG.x,0,ALONG.y)*(1. if north else -1.))

func aim(a: float,s: float,right: Vector3) -> void:
	var p := spot(a,s)
	var out := right.cross(Vector3.UP)
	var y := level(Vector2(p.x+out.x*.7,p.z+out.z*.7),ground,{})
	wall = Transform3D(Basis(right,Vector3.UP,out),Vector3(p.x,y,p.z))

func spot(a: float,s: float) -> Vector3:
	return Vector3(START.x+ALONG.x*a-ALONG.y*s,0,START.y+ALONG.y*a+ALONG.x*s)

# --- 재질을 입힌 면 -------------------------------------------------------

func leaf(points: Array,uv: Array,skin: String) -> void:
	if not coats.has(skin):
		var fresh := SurfaceTool.new()
		fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
		coats[skin] = fresh
	var tool: SurfaceTool = coats[skin]
	var size: float = SKINS[skin][1]
	for k: int in [0,2,1,0,3,2]:
		tool.set_uv(Vector2(uv[k].x,-uv[k].y)/size)
		tool.add_vertex(wall*(points[k] as Vector3))

func flat(x0: float,x1: float,y0: float,y1: float,z: float,skin: String) -> void:
	leaf([Vector3(x0,y0,z),Vector3(x1,y0,z),Vector3(x1,y1,z),Vector3(x0,y1,z)],[Vector2(x0,y0),Vector2(x1,y0),Vector2(x1,y1),Vector2(x0,y1)],skin)

# 앞·양옆·위·아래를 덮은 덩어리
func block_of(x0: float,x1: float,y0: float,y1: float,z0: float,z1: float,skin: String) -> void:
	flat(x0,x1,y0,y1,z1,skin)
	edge(x0,y0,y1,z0,z1,-1.,skin)
	edge(x1,y0,y1,z0,z1,1.,skin)
	shelf(x0,x1,y1,z0,z1,1.,skin)
	shelf(x0,x1,y0,z0,z1,-1.,skin)

func edge(x: float,y0: float,y1: float,z0: float,z1: float,side: float,skin: String) -> void:
	var a := z0 if side<0. else z1
	var c := z1 if side<0. else z0
	leaf([Vector3(x,y0,a),Vector3(x,y0,c),Vector3(x,y1,c),Vector3(x,y1,a)],[Vector2(0,y0),Vector2(absf(c-a),y0),Vector2(absf(c-a),y1),Vector2(0,y1)],skin)

func shelf(x0: float,x1: float,y: float,z0: float,z1: float,side: float,skin: String) -> void:
	var a := z1 if side>0. else z0
	var c := z0 if side>0. else z1
	leaf([Vector3(x0,y,a),Vector3(x1,y,a),Vector3(x1,y,c),Vector3(x0,y,c)],[Vector2(x0,0),Vector2(x1,0),Vector2(x1,absf(z1-z0)),Vector2(x0,absf(z1-z0))],skin)

# 네모 구멍을 뚫은 앞벽. 구멍 둘레에는 깊이 deep의 안쪽 면을 붙인다.
func front(x0: float,x1: float,y0: float,y1: float,holes: Array,deep: float,skin: String) -> void:
	var xs := [x0,x1]
	var ys := [y0,y1]
	for h: Rect2 in holes:
		xs.append_array([h.position.x,h.end.x])
		ys.append_array([h.position.y,h.end.y])
	xs.sort()
	ys.sort()
	for i in xs.size()-1:
		for j in ys.size()-1:
			if xs[i+1]-xs[i]<.002 or ys[j+1]-ys[j]<.002:
				continue
			var middle := Vector2(xs[i]+xs[i+1],ys[j]+ys[j+1])*.5
			if not holes.any(func(h: Rect2) -> bool: return h.has_point(middle)):
				flat(xs[i],xs[i+1],ys[j],ys[j+1],0.,skin)
	for h: Rect2 in holes:
		edge(h.position.x,h.position.y,h.end.y,-deep,0.,1.,skin)
		edge(h.end.x,h.position.y,h.end.y,-deep,0.,-1.,skin)
		shelf(h.position.x,h.end.x,h.end.y,-deep,0.,-1.,skin)
		if h.position.y>.05:
			shelf(h.position.x,h.end.x,h.position.y,-deep,0.,1.,skin)

func gap(x0: float,x1: float,y0: float,y1: float) -> Rect2:
	return Rect2(x0,y0,x1-x0,y1-y0)

# 집 벽까지 이어지는 옆벽과 윗면. 옛 지붕 처마는 이 위로 남는다.
func wrap_up(x0: float,x1: float,top: float,deep: float,skin: String) -> void:
	edge(x0,-.3,top,-deep,0.,-1.,skin)
	edge(x1,-.3,top,-deep,0.,1.,skin)
	shelf(x0,x1,top,-deep,0.,1.,skin)
	leaf([Vector3(x1,4.5,-deep),Vector3(x0,4.5,-deep),Vector3(x0,top,-deep),Vector3(x1,top,-deep)],[Vector2(x1,4.5),Vector2(x0,4.5),Vector2(x0,top),Vector2(x1,top)],skin)

func coat_material(skin: String) -> StandardMaterial3D:
	var from: Array = SKINS[skin]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(from[2])
	for channel: String in ["Color","NormalGL"]:
		var path := "%s_%s" % [from[0],channel]
		if not ready_skins.has(path):
			var image := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/gen/%s.png" % path))
			if not image:
				push_error("[town] 동쪽 상점가 재질 없음 "+path)
				return mat
			image.generate_mipmaps(channel!="Color")
			ready_skins[path] = ImageTexture.create_from_image(image)
		if channel=="Color":
			mat.albedo_texture = ready_skins[path]
		else:
			mat.normal_enabled = true
			mat.normal_texture = ready_skins[path]
	mat.roughness = .86
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat

func finish_coats() -> void:
	for skin: String in coats:
		var tool: SurfaceTool = coats[skin]
		tool.generate_normals()
		tool.generate_tangents()
		tool.set_material(coat_material(skin))
		var node := MeshInstance3D.new()
		node.name = "Coat_"+skin
		node.mesh = tool.commit()
		add_child(node)
	coats.clear()
	for tint: String in panes_of:
		var tool: SurfaceTool = panes_of[tint]
		tool.generate_normals()
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(tint)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness = .12
		glass.metallic_specular = .6
		glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		tool.set_material(glass)
		var node := MeshInstance3D.new()
		node.name = "Glass_"+tint
		node.mesh = tool.commit()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	panes_of.clear()
	gear.finish()

# --- 창과 불빛 -----------------------------------------------------------

func glaze(x0: float,x1: float,y0: float,y1: float,z: float,tint := "8fa3a640") -> void:
	film([Vector3(x0,y0,z),Vector3(x1,y0,z),Vector3(x1,y1,z),Vector3(x0,y1,z)],tint)

func film(points: Array,tint: String) -> void:
	if not panes_of.has(tint):
		var fresh := SurfaceTool.new()
		fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
		panes_of[tint] = fresh
	for k: int in [0,2,1,0,3,2]:
		panes_of[tint].add_vertex(wall*(points[k] as Vector3))

# 닫힌 셔터의 살림: 종이 안내문, 우편구, 자물쇠와 손잡이, 밑단의 고무띠.
# notes는 안내문의 [x,y], panels는 셔터 짝의 가운데 x, broad는 한 짝의 폭이다.
func shut_notes(notes: Array,z: float,words: String,panels: Array,broad: float,label: String) -> void:
	var odds := HareShopDisplay.new(wall)
	for i in notes.size():
		odds.paper(Vector3(notes[i][0],notes[i][1],z),Vector2(.32,.24),i+panels.size()*7,"eceae2",.62)
		block(words,notes[i][0],notes[i][1]+.045,z+.008,minf(.055,.27/words.length()),"8a2f28" if i==0 else "3a3833",2)
	broad = minf(broad,1.60)
	for i in panels.size():
		var x: float = panels[i]
		odds.box(Vector3(x,.72,z),Vector3(.20,.055,.010),"5c5b55")
		odds.box(Vector3(x,.735,z+.010),Vector3(.13,.014,.016),"b5b5ae")
		odds.box(Vector3(x+.17,.72,z+.004),Vector3(.045,.045,.012),"8d8a7e")
		odds.box(Vector3(x,.022,z+.012),Vector3(broad-.03,.044,.03),"3a3936")
	if panels.is_empty():
		odds.done(label)
		add_child(odds)
		return
	var slot: float = panels[-1]
	odds.box(Vector3(slot,1.12,z),Vector3(.30,.085,.014),"a9aaa4")
	odds.box(Vector3(slot,1.12,z+.009),Vector3(.24,.030,.006),"3a3b39")
	odds.done(label)
	add_child(odds)

# 창틀과 유리. 뒤에 어두운 판이나 커튼을 둔다.
func sash(x0: float,x1: float,y0: float,y1: float,z: float,count: int,tint: String,back := "39464b",thick := .05) -> void:
	var m := (x0+x1)*.5
	var y := (y0+y1)*.5
	b(m,y,z-.05,x1-x0,y1-y0,.02,back)
	for i in count+1:
		b(clampf(lerpf(x0,x1,float(i)/count),x0+thick*.5,x1-thick*.5),y,z,thick,y1-y0,.06,tint)
	for at: float in [y0+thick*.5,y1-thick*.5]:
		b(m,at,z,x1-x0,thick,.065,tint)
	glaze(x0,x1,y0,y1,z-.015,"9fb4b838")

func glow(tint: String,strength: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.emission_enabled = true
	mat.emission = Color(tint)
	mat.emission_energy_multiplier = strength
	mat.roughness = .9
	return mat

func lit(x0: float,x1: float,y0: float,y1: float,z: float,mat: Material) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(x1-x0,y1-y0,.02)
	box.material = mat
	var node := MeshInstance3D.new()
	node.name = "Lit"
	node.mesh = box
	node.transform = wall*Transform3D(Basis.IDENTITY,Vector3((x0+x1)*.5,(y0+y1)*.5,z))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func lamp(x: float,y: float,z: float,reach: float,energy: float,tint := "ffd9a0") -> void:
	var light := OmniLight3D.new()
	light.position = wall*Vector3(x,y,z)
	light.light_color = Color(tint)
	light.light_energy = energy
	light.omni_range = reach
	light.distance_fade_enabled = true
	light.distance_fade_begin = 28.
	light.distance_fade_length = 10.
	add_child(light)

# --- 자주 쓰는 앞면 부품 ----------------------------------------------------

# 세로 살을 촘촘히 세운 띠
func slats(x0: float,x1: float,y0: float,y1: float,z: float,step: float,thick: float,tint: String) -> void:
	var count := maxi(1,roundi((x1-x0)/step))
	for i in count+1:
		b(lerpf(x0,x1,float(i)/count),(y0+y1)*.5,z,thick,y1-y0,thick*1.2,tint)

# 마름모 격자 흰 줄을 두른 회색 띠(나마코 벽)
func lattice(x0: float,x1: float,y0: float,y1: float,z: float) -> void:
	b((x0+x1)*.5,(y0+y1)*.5,z,x1-x0,y1-y0,.05,"5f5d58")
	var h := y1-y0-.10
	var count := maxi(1,roundi((x1-x0-.1)/h))
	var step := (x1-x0-.1)/count
	for i in count:
		var x := x0+.05+i*step
		bar(Vector3(x,y0+.05,z+.03),Vector3(x+step,y1-.05,z+.03),.042,"dedbd0")
		bar(Vector3(x,y1-.05,z+.034),Vector3(x+step,y0+.05,z+.034),.042,"dedbd0")
	for y: float in [y0,y1]:
		b((x0+x1)*.5,y,z+.02,x1-x0,.05,.07,"dedbd0")

# 기와를 얹은 처마. low는 앞 끝 높이, high는 벽에 닿는 높이다.
func eave(x0: float,x1: float,low: float,high: float,reach: float,z: float,tint := "5b5a56") -> void:
	var m := (x0+x1)*.5
	var slope := Vector2(reach,high-low)
	var tilt := wall.basis*Basis(Vector3.RIGHT,atan2(high-low,reach))
	piece(wall*Vector3(m,(low+high)*.5,z+reach*.5),Vector3(x1-x0,.06,slope.length()),"4a4946",tilt)
	var count := roundi((x1-x0)/.22)
	for i in count+1:
		piece(wall*Vector3(lerpf(x0+.05,x1-.05,float(i)/count),(low+high)*.5+.045,z+reach*.5),Vector3(.085,.055,slope.length()+.02),tint,tilt)
	b(m,low-.03,z+reach-.03,x1-x0,.09,.06,"3a3633")

# 접이식 안내판. 글은 분필로 쓴 줄처럼 보이는 가는 띠다.
func easel(x: float,z: float,turn: float,tint: String,title: String,ink: String,seed: int) -> void:
	var saved := wall
	wall = saved*Transform3D(Basis(Vector3.UP,turn),Vector3(x,0,z))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for side: float in [-1.,1.]:
		var tilt := wall.basis*Basis(Vector3.RIGHT,-side*.20)
		piece(wall*Vector3(0,.50,side*.12),Vector3(.52,.92,.025),tint,tilt)
		for leg: float in [-.25,.25]:
			piece(wall*Vector3(leg,.47,side*.125),Vector3(.035,1.0,.035),"6b4a33",tilt)
	var face_tilt := wall.basis*Basis(Vector3.RIGHT,-.20)
	for i in 6:
		var w := rng.randf_range(.16,.38)
		piece(wall*Vector3(-.2+w*.5,.62-i*.085,.112+i*.0172),Vector3(w,.018,.006),ink,face_tilt)
	letter(title,wall*Vector3(0,.80,.098),.105,ink,atan2(wall.basis.z.x,wall.basis.z.z),30.)
	(get_child(-1) as Label3D).rotation.x = -.20
	feet.append(wall.origin)
	wall = saved

# 세로 깃발
func banner(x: float,z: float,turn: float,words: String,cloth: String,ink: String) -> void:
	var saved := wall
	wall = saved*Transform3D(Basis(Vector3.UP,turn),Vector3(x,0,z))
	b(0,.06,0,.36,.12,.36,"3d4a57")
	b(0,1.25,0,.022,2.4,.022,"d8d8d0")
	b(.25,2.42,0,.52,.018,.018,"d8d8d0")
	b(.27,1.50,0,.46,1.78,.008,cloth)
	flag_text(words,.27,1.50,ink)
	feet.append(wall.origin)
	wall = saved

func flag_text(words: String,x: float,y: float,ink: String) -> void:
	for side: float in [-1.,1.]:
		var label := block(words,x,y,side*.008,.27,ink,5)
		label.line_spacing = -20.
		if side<0.:
			label.rotation.y += PI
