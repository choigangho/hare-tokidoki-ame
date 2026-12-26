extends "res://world/districts/east/ShopKit.gd"
## 본통 동쪽 가게를 짓는 공통 부품(EastStreet.gd, EastSouth.gd).
## 자리는 Arcade.gd와 같이 잰다. a는 N277에서 길을 따라 동쪽, s는 남쪽 거리(m)다.
## 앞면은 z=0, 가게 안쪽은 -z다. 집 벽보다 앞에 세워 움푹한 입구와 진열창에 깊이가 생긴다.
const START := Vector2(278.6,-78.0)
# 이름: [ShopSkin 재질 종류, 녹, gen 그림, 한 장의 크기 m, 칠한 색]
const COATS := {
	"coat_cream": [3,0.,"p_lithin",2.4,"827966"],
	"coat_plaster": [3,0.,"p_shikkui",2.4,"888071"],
	"coat_stain": [3,0.,"p_mortar_old",2.6,"797264"],
	"coat_grey": [3,0.,"p_mortar_spray",2.4,"7e796d"],
	"coat_orange": [3,0.,"p_wood_fade",1.5,"784b26"],
	"coat_shingle": [3,0.,"p_siding_wood",1.5,"44382d"],
	"coat_black": [2,0.,"p_siding_rib",1.0,"23201e"],
	"coat_brick": [2,0.,"p_tw_brick_stretcher",1.2,"452d23"],
	"coat_white_brick": [2,0.,"p_tile_square",1.2,"9b998f"],
	"coat_tile": [2,0.,"p_tw_m50_beige",0.7,"7e786a"],
	"coat_slate": [3,0.,"p_granite_tread",1.6,"85837b"],
	"coat_panel": [3,0.,"p_siding_stone",2.4,"867c65"],
	"coat_rib": [2,0.,"p_siding_rib",1.4,"89877c"],
	"coat_hotel": [3,0.,"p_alc",2.4,"9da6bd"],
	"coat_oak": [3,0.,"p_wood_fade",1.1,"684928"],
	"coat_wood": [3,0.,"p_wood_fade",1.4,"3c251a"],
	"coat_asphalt": [3,0.,"p_asphalt_patched",3.0,"7a8a9b"],
	"coat_concrete": [3,0.,"p_conc_broom",2.4,"6f6a60"],
}
var gear: HareStreetProps
var feet := PackedVector3Array()
var panes_of := {}
var ground: Callable

func start(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	dice.seed = 2330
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
	ledges.clear()
	shades.clear()
	var y := level(Vector2(p.x+out.x*.7,p.z+out.z*.7),ground,{})
	wall = Transform3D(Basis(right,Vector3.UP,out),Vector3(p.x,y,p.z))

func spot(a: float,s: float) -> Vector3:
	return Vector3(START.x+ALONG.x*a-ALONG.y*s,0,START.y+ALONG.y*a+ALONG.x*s)

# --- 재질을 입힌 면 -------------------------------------------------------

func recipe(skin: String) -> Array:
	return COATS[skin] if COATS.has(skin) else super.recipe(skin)

func skin_material(skin: String) -> ShaderMaterial:
	var mat := super.skin_material(skin)
	mat.set_shader_parameter("soft",1.)
	return mat

# 때가 턱 아래로 번지도록 잘게 나누어 놓는다.
func leaf(points: Array,uv: Array,skin: String) -> void:
	var name_of := "coat_"+skin
	var tint := Color(COATS[name_of][4])
	var p: Array[Vector3] = [points[0],points[1],points[2],points[3]]
	var n := (p[1]-p[0]).cross(p[3]-p[0]).normalized()
	var nu := clampi(ceili(p[0].distance_to(p[1])/.36),1,40)
	var nv := clampi(ceili(p[0].distance_to(p[3])/.36),1,40)
	var at := func(i: int,j: int) -> Array:
		var s := float(i)/nu
		var t := float(j)/nv
		var q: Vector2 = (uv[0] as Vector2).lerp(uv[1],s).lerp((uv[3] as Vector2).lerp(uv[2],s),t)
		return [p[0].lerp(p[1],s).lerp(p[3].lerp(p[2],s),t),Vector2(q.x,-q.y)]
	for i in nu:
		for j in nv:
			var c := [at.call(i,j),at.call(i+1,j),at.call(i+1,j+1),at.call(i,j+1)]
			quad(name_of,[c[0][0],c[1][0],c[2][0],c[3][0]],[n,n,n,n],[c[0][1],c[1][1],c[2][1],c[3][1]],tint)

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
	# 창턱 아래와 벽 꼭대기에서 물때가 흘러내리고, 창 위 턱에는 그을음이 앉는다.
	for h: Rect2 in holes:
		if h.position.y>.3:
			ledge(h.position.x-.04,h.end.x+.04,h.position.y,1.1,.85)
	ledge(x0,x1,y1,(y1-y0)*1.05,.86)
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

# --- 상자를 모서리 깎은 부재로 ----------------------------------------------

# 색을 보고 나무, 쇠, 칠한 판으로 가른다.
func stuff(tint: String) -> String:
	var c := Color(tint)
	if c.s>.22 and c.h>.02 and c.h<.13 and c.v<.68:
		return "wood"
	if c.s<.16 and c.v<.66:
		return "steel"
	return "plain"

# 아케이드 지붕 아래의 바랜 흰색. 새 페인트처럼 뜨지 않게 누른다.
func faded(tint: String) -> String:
	var c := Color(tint)
	c = c.darkened(.08+.18*smoothstep(.50,.85,c.get_luminance())+.16*smoothstep(.55,.8,c.s)*c.v)
	if stuff(tint)=="wood":
		c.s *= .68
		c = c.darkened(.10)
	return c.to_html(false)

func b(x: float,y: float,z: float,w: float,h: float,d: float,tint: String) -> void:
	if tint.contains("#"):
		var hue := faded(tint.get_slice("#",1))
		if tint.begins_with("0#") and h>.5:
			roller(x-w*.5,w,y-h*.5,y+h*.5,z+d*.5-.006,hue,"77756b",.006,.083,.62)
		else:
			solid("mortar" if tint.begins_with("2#") else "plain",x,y,z,w,h,d,hue)
		return
	var skin := stuff(tint)
	# 손톱만 한 것과 종이처럼 얇은 것은 깎아도 보이지 않는다.
	var least := minf(w,minf(h,d))
	if skin=="plain" and least>.05 and w*h>.5:
		slab(x,y,z,w,h,d,faded(tint))
		return
	solid(skin,x,y,z,w,h,d,faded(tint),clampf(least*.16,.0012,.009))

# 큰 판. 앞면을 잘게 나누어 물때가 아래로 번진다. 빛깔이 짙은 판은 칠한 철판 간판이라 이음매와 접은 테, 나사, 귀퉁이의 녹이 있다.
func slab(x: float,y: float,z: float,w: float,h: float,d: float,tint: String) -> void:
	const R := .009
	var hue := Color(tint)
	var sign := hue.s>.42 and w>.9 and h>.6
	var skin := "satin" if sign else "coat" if w*h>1.2 else "plain"
	solid("plain",x,y,z-.0006,w,h,d,tint,R)
	patch(skin,Vector3(x-w*.5+R,y-h*.5+R,z+d*.5),Vector3(w-R*2.,0,0),Vector3(0,h-R*2.,0),hue,.3)
	if not sign:
		return
	var face_z := z+d*.5
	var rim := hue.darkened(.22).to_html(false)
	for side: float in [-1.,1.]:
		solid("steel",x,y+side*(h*.5-.014),face_z+.006,w,.026,.020,rim,.003)
		solid("steel",x+side*(w*.5-.014),y,face_z+.006,.026,h-.05,.020,rim,.003)
	var sheets := maxi(1,roundi(w/1.25))
	for i in range(1,sheets):
		solid("steel",x-w*.5+w*i/sheets,y,face_z+.0005,.005,h-.05,.002,hue.darkened(.45).to_html(false),.0005)
	for i in sheets+1:
		for side: float in [-1.,1.]:
			var px := clampf(x-w*.5+w*i/sheets,x-w*.5+.05,x+w*.5-.05)
			stud(Vector3(px,y+side*(h*.5-.055),face_z+.001),.009,hue.darkened(.35))

func bar(from: Vector3,to: Vector3,w: float,tint: String) -> void:
	var way := to-from
	if way.length()<.001:
		return
	var m := (from+to)*.5
	solid(stuff(tint),m.x,m.y,m.z,w,w,way.length()+.004,faded(tint),w*.14,Basis.looking_at(way,Vector3.UP if absf(way.normalized().y)<.98 else Vector3.RIGHT))

func shutter(x: float,w: float,low: float,high: float,tint: String,z := .075) -> void:
	roller(x+.025,w-.05,low,high,z+.012,faded(tint.get_slice("#",1)),"77756b",.006,.083,.62)
	# 셔터를 감는 통
	slab(x+w*.5,high+.13,z+.045,w+.02,.25,.16,"a9a697")
	solid("steel",x+w*.5,high+.012,z+.128,w+.01,.022,.012,"6e6d65",.003)

func close(label: String) -> void:
	if first.is_empty() and panes_glass.is_empty():
		super.close(label)
	else:
		done(label)

func finish_coats() -> void:
	close("Rest_")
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

# 창틀과 유리. 짝마다 앞뒤 홈에 끼운다. 어두운 방에는 창마다 다르게 커튼을 친다.
func sash(x0: float,x1: float,y0: float,y1: float,z: float,count: int,tint: String,back := "39464b",thick := .05) -> void:
	var w := x1-x0
	var h := y1-y0
	var splits := []
	for i in range(1,count):
		splits.append(float(i)/count)
	patch("plain",Vector3(x0,y0,z-.052),Vector3(w,0,0),Vector3(0,h,0),Color(back).darkened(.12),.6)
	var paint := faded(tint)
	frame(x0+w*.5,y0+h*.5,z-.004,w-thick,h-thick,splits,paint,"steel" if Color(tint).s<.25 else "wood",thick*.72,[],y0>.6)
	if y0>1. and Color(back).get_luminance()>.60:
		# 밝은 창에는 가로 블라인드를 내렸다.
		for i in count:
			slat_blind(x0+w*i/count+.03,x0+w*(i+1)/count-.03,y0+h*(0. if dice.randf()<.7 else .25)+.03,y1-.03,z-.038)
	elif y0>1.:
		var cloth: String = ["b7ae98","a9a99c","c0b8a6","9c9384"][dice.randi()%4]
		for i in count:
			var a := x0+w*i/count
			var c := x0+w*(i+1)/count
			var cover := dice.randf_range(.25,1.)
			if dice.randf()<.5:
				curtain(a+.02,lerpf(a,c,cover)-.02,y0+.03,y1-.03,z-.036,cloth,.075,.008,dice.randf()*TAU)
			else:
				curtain(lerpf(c,a,cover)+.02,c-.02,y0+.03,y1-.03,z-.036,cloth,.075,.008,dice.randf()*TAU)

# 넓은 살 블라인드. 가는 살은 몇 걸음만 떨어져도 물결무늬로 어른거린다.
func slat_blind(x0: float,x1: float,y0: float,y1: float,z: float) -> void:
	var count := maxi(1,roundi((y1-y0)/.052))
	var step := (y1-y0)/count
	for i in count:
		var tone := Color("8f9088").darkened(.12*dice.randf())
		patch("plain",Vector3(x0,y0+i*step,z+.006),Vector3(x1-x0,0,0),Vector3(0,step*.80,-.012),tone,1.2)
		patch("plain",Vector3(x0,y0+(i+.80)*step,z-.008),Vector3(x1-x0,0,0),Vector3(0,step*.20,0),tone.darkened(.45),1.2)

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
	var count := maxi(1,roundi((x1-x0-.1)/(h*.80)))
	var step := (x1-x0-.1)/count
	for i in count:
		var x := x0+.05+i*step
		bar(Vector3(x,y0+.05,z+.03),Vector3(x+step,y1-.05,z+.03),.042,"dedbd0")
		bar(Vector3(x,y1-.05,z+.034),Vector3(x+step,y0+.05,z+.034),.042,"dedbd0")
	for y: float in [y0,y1]:
		b((x0+x1)*.5,y,z+.02,x1-x0,.05,.07,"dedbd0")

# 기와를 한 장씩 얹은 처마. low는 앞 끝 높이, high는 벽에 닿는 높이다.
# 물결진 기와가 줄마다 겹치고, 앞 끝에는 둥근 막새, 밑에는 서까래와 물받이가 있다.
func eave(x0: float,x1: float,low: float,high: float,reach: float,z: float,tint := "5b5a56") -> void:
	const LIFT := .024
	const THICK := .017
	var width := x1-x0
	var count := maxi(1,roundi(width/.235))
	var pitch := width/count
	var slope := Vector3(0,high-low,-reach)
	var long := slope.length()
	var along := slope/long
	var up := Vector3.RIGHT.cross(along).normalized()
	if up.y<0.:
		up = -up
	var foot := Vector3(0,low,z+reach)
	var rows_of := maxi(1,ceili(long/.215))
	var step := long/rows_of
	var base := Color(tint)
	# 한 장의 단면: 얕은 골에서 둥근 등으로 넘어간다.
	var shape := [[0.,.044],[.10,.027],[.22,.008],[.42,.0],[.60,.006],[.72,.027],[.82,.049],[.92,.057],[1.,.044]]
	for r in rows_of:
		for i in count:
			var tone := 1.+.20*(dice.randf()-.5)
			var hue := Color(base.r*tone,base.g*tone,base.b*tone)
			var seed := dice.randf()
			var tip := dice.randf_range(-.002,.003)
			for m in shape.size()-1:
				var xa: float = x0+(i+float(shape[m][0]))*pitch
				var xb: float = x0+(i+float(shape[m+1][0]))*pitch
				var ha: float = shape[m][1]
				var hb: float = shape[m+1][1]
				var a := foot+along*(r*step)+up*(ha+LIFT+tip)+Vector3(xa,0,0)
				var c := foot+along*(r*step)+up*(hb+LIFT+tip)+Vector3(xb,0,0)
				var d := foot+along*((r+1)*step+.03)+up*hb+Vector3(xb,0,0)
				var e := foot+along*((r+1)*step+.03)+up*ha+Vector3(xa,0,0)
				var n := (c-a).cross(e-a).normalized()
				quad("bare",[a,c,d,e],[n,n,n,n],[Vector2(a.x,0),Vector2(c.x,0),Vector2(c.x,.2),Vector2(a.x,.2)],hue,seed)
				var drop := up*(THICK if r>0 else .034)
				quad("bare",[a-drop,c-drop,c,a],[-along,-along,-along,-along],[Vector2(a.x,0),Vector2(c.x,0),Vector2(c.x,.02),Vector2(a.x,.02)],hue.darkened(.35),seed)
	# 막새
	for i in count+1:
		var hub := foot+up*(.030+LIFT)+Vector3(x0+i*pitch-pitch*.09,0,0)
		if i==0:
			hub.x = x0+.02
		pipe([hub-along*.022,hub+along*.05],.040,base.darkened(.05).to_html(false),"bare",12)
		pipe([hub-along*.026,hub-along*.020],.024,base.lightened(.08).to_html(false),"bare",10)
	# 벽에 닿는 곳의 너새
	solid("bare",(x0+x1)*.5,high+.055,z+.03,width,.07,.10,base.darkened(.08).to_html(false),.012)
	# 옆 마구리, 밑널, 서까래, 평고대
	var tilt := Basis(Vector3.RIGHT,atan2(high-low,reach))
	var m := foot+slope*.5
	solid("wood",(x0+x1)*.5,m.y-.020,m.z,width-.02,.022,long-.02,"43352a",.003,tilt)
	var ribs := maxi(2,roundi(width/.33))
	for i in ribs+1:
		solid("wood",lerpf(x0+.05,x1-.05,float(i)/ribs),m.y-.058,m.z-.02,.045,.055,long-.06,"4d3c2e",.005,tilt)
	solid("wood",(x0+x1)*.5,low-.012,z+reach-.025,width,.052,.030,"3d3027",.005)
	# 반달 물받이
	gutter(x0,x1,low-.048,z+reach+.050)

func gutter(x0: float,x1: float,y: float,z: float) -> void:
	const R := .046
	const N := 8
	var hue := Color("6b665c")
	for i in N:
		var a := PI+PI*i/N
		var c := PI+PI*(i+1)/N
		var na := Vector3(0,sin(a),cos(a))
		var nc := Vector3(0,sin(c),cos(c))
		var o := Vector3(x0,y,z)
		var e := Vector3(x1,y,z)
		quad("steel",[o+na*R,o+nc*R,e+nc*R,e+na*R],[na,nc,nc,na],[Vector2(0,0),Vector2(0,.02),Vector2(x1-x0,.02),Vector2(x1-x0,0)],hue)
		quad("steel",[e+na*R*.94,e+nc*R*.94,o+nc*R*.94,o+na*R*.94],[-na,-nc,-nc,-na],[Vector2(0,0),Vector2(0,.02),Vector2(x1-x0,.02),Vector2(x1-x0,0)],hue.darkened(.4))
	pipe([Vector3(x0,y,z+R),Vector3(x1,y,z+R)],.006,"77736a","steel",6)
	for i in maxi(2,roundi((x1-x0)/.9)):
		var x := lerpf(x0+.12,x1-.12,float(i)/maxf(1.,maxi(2,roundi((x1-x0)/.9))-1.))
		solid("steel",x,y+.004,z,.018,.008,R*2.+.02,"55524a",.001)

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
