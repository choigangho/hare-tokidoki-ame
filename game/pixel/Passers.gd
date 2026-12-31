extends Node3D
## 길을 오가는 사람들. 몸, 머리, 팔, 든 것을 섞어 한 사람을 만들고(그림은 tools/pixel/passers.py), 갈 곳을 정해 걷게 한다.
## 상점가에 매이지 않는다. 다른 거리에서 쓰려면 gates(드나드는 길), visits(들어갈 가게), stands(구경할 자리)만 새로 채우면 된다.
## 켤 때: --folk=사람수, --no-folk, --folk-line(줄 세워 보기), --folk-scene(새 동작을 정해진 자리에서), --folk-list(누가 어디 있는지 적기)
const FULL := 9.          # 이보다 가까운 사람만 큰 그림을 쓴다(m)
const SEEN := 75.         # 이보다 멀면 그리지 않는다
const WALKS := 12
const BROLLY := preload("res://pixel/Brolly.gd")
const SAME := 60          # 이만큼의 사람이 지나가기 전에는 같은 몸과 머리의 짝이 다시 나오지 않는다
# 몸마다 어울리는 머리의 갈래(y 젊은이 m 중년 o 노인, m 남 f 여), 드는 것 [이름, 팔의 자세]. 자세가 -1 이면 몸에 멘다
const FITS := {
	"office":[["ym_side","ym_glass","ym_short","mm_slick","mm_part","mm_plain","mm_mask","mm_tache"],[["brief",0],["brief",0],["phone",7],["tote",-1],["plastic",0]]],
	"tee":[["ym_block","ym_mess","ym_cap","ym_short","ym_glass"],[["pack",-1],["cross",-1],["phone",7],["plastic",0]]],
	"camp":[["mm_tache","mm_beard","mm_buzz","ym_cap","om_straw","mm_plain"],[["fan",11],["plastic",0],["cross",-1],["paper",0]]],
	"belly":[["mm_plain","mm_wrap","mm_buzz","om_bald","mm_beard","mm_slick"],[["plastic",0],["fan",11],["leek",0],["box",0]]],
	"student":[["ym_side","ym_block","ym_mess","ym_glass","ym_short"],[["cross",-1],["pack",-1],["brief",0]]],
	"elder":[["om_bald","om_hunt","om_bucket","om_straw"],[["paper",0],["fan",11],["plastic",0],["",0]]],
	"keeper":[["mm_wrap","mm_buzz","mm_beard","ym_block","mm_tache"],[["box",0],["leek",0],["",0]]],
	"parka":[["ym_cap","ym_mess","mm_part","mm_mask","ym_short","om_bucket"],[["phone",7],["cross",-1],["pack",-1],["paper",0]]],
	"raincoat":[["yf_hood"],[["leek",0],["cross",-1],["purse",6]]],
	"dress":[["yf_long","yf_bob","yf_bun","yf_mask","mf_low","yf_pony"],[["purse",6],["flowers",6],["paper",0],["tote",-1],["phone",7]]],
	"blouse":[["mf_low","yf_short","mf_bob","yf_bun","yf_long","mf_tail"],[["tote",-1],["purse",6],["phone",7],["paper",0]]],
	"schoolf":[["yf_pony","yf_bob","yf_short","yf_long"],[["tote",-1],["pack",-1],["brief",0]]],
	"skirt":[["mf_bob","mf_tail","mf_low","mf_perm","yf_bob"],[["leek",0],["purse",6],["paper",0],["flowers",6],["tote",-1]]],
	"mama":[["mf_perm","mf_visor","mf_tail","mf_bob"],[["leek",0],["plastic",0],["paper",0],["fan",11]]],
	"granny":[["of_perm","of_bun","of_bucket","of_wrap"],[["cart",10],["leek",0],["cart",10]]]}
const PAIRS := [["schoolf","schoolf"],["schoolf","student"],["student","student"],["dress","blouse"],["office","office"],["tee","dress"],["elder","granny"],["mama","granny"],["mama","skirt"],["belly","camp"],["camp","dress"],["tee","tee"],["blouse","office"]]
const TIES := ["office","tee","camp","student","parka","blouse","belly","keeper"]      # 바지 입은 사람만 쪼그려 앉는다
const PACE := {"elder":.62,"granny":.48,"belly":.88,"mama":.92,"raincoat":1.0,"skirt":1.02,"camp":1.0}

class Folk extends RefCounted:
	var node: MeshInstance3D
	var shadow: MeshInstance3D
	var mat: ShaderMaterial
	var body := ""
	var head := ""
	var coat := 0             # 옷장에서 고른 묶음
	var size_ := 1.
	var gear := ["","",""]    # +x 손, -x 손, 몸에 멘 것
	var held := [-1,-1]       # 두 팔의 자세. -1 이면 흔들며 걷는다
	var at := Vector2.ZERO
	var y := 0.
	var vel := Vector2.ZERO
	var pace := 1.2
	var heading := 0.
	var phase := 0.
	var way: Array = []       # 남은 갈 곳들 {p, act, …}
	var wait := 0.
	var face := INF           # 멈춰서 볼 쪽
	var mate: Folk = null     # 나란히 걷는 짝
	var lead := true
	var side := 1.
	var gaze := 0.            # 고개가 돌아간 만큼
	var aim := 0.
	var next_look := 0.
	var blink := 0.
	var talk := 0.
	var gone := 1.
	var leaving := false
	var goal := Vector2.INF
	var nearest := INF
	var tries := 0
	var plan_ := Vector2.ZERO # 고른 걸음의 쪽과 빠르기
	var think := 0.           # 다음에 다시 고를 때까지
	var held_up := 0.         # 길이 막혀 기다린 시간
	var rank := 0.            # 서로 막히면 작은 쪽이 양보한다
	var act := ""             # 하고 있는 동작
	var act_t := 0.
	var act_len := 0.
	var acts: Array = []      # 이어서 할 동작 [이름, 길이]
	var met := {}             # 이미 인사한 사람
	var from := ""
	var age := 0.
	var brolly: Array = []
	var grip := Vector3.ZERO
	var up := Vector3.UP
	var um: Array = []
	var fold := 23.           # 우산 팔의 장. 0 이면 편 우산, 23 이면 접어 든 우산
	var turn_from := INF      # 접거나 펴기 시작한 걸음의 때
	var opening := false
	var shade := false        # 비를 맞으면 우산을 펴는 사람인가
	var drawn := -1
	var used: Array = []

var town: Control
var book := {}
var folk: Array[Folk] = []
var many := 56
var dice := RandomNumberGenerator.new()
var recent: Array = []
var loud: Array = []      # 요즘 나온 사람의 눈에 띄는 무늬와 짐
const MOTIF := {"belly":"줄","keeper":"줄","skirt":"줄","blouse":"줄","camp":"잎","mama":"잎","tee":"띠","dress":"점"}
var sheets := {}          # 이름 -> [큰 그림, 절반 그림]
var asked := {}           # 뒤에서 읽는 일
var parcel := {}
var lock := Mutex.new()
var blank: Texture2D
var gates := {}
var visits: Array = []
var stands: Array = []
var busy := {}            # 누가 서 있는 자리
var doors := {}
var clock := 0.
var warm := false
var off := false          # 홍보 컷이 자기 사람만 세울 때
var rain_from := -29.4    # 여기보다 서쪽은 지붕이 없다
var wet := false
var east := 55.4
var next_in := 0.
var sure: Array = []      # 만나면 꼭 인사하는 둘

func build(town_in: Control) -> void:
	town = town_in
	book = town.note("passers")
	dice.seed = 11
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--folk="): many = int(a.trim_prefix("--folk="))
		if a.begins_with("--folk-seed="): dice.seed = int(a.trim_prefix("--folk-seed="))
	wet = town.gloomy or "--rain" in OS.get_cmdline_user_args()
	var im := Image.create(1,1,false,Image.FORMAT_RGBA8)
	blank = ImageTexture.create_from_image(im)
	if town.longer:
		east = 120.
		many = roundi(many*1.7)
	routes()
	# 처음부터 거리가 차 있게 두 분쯤 미리 걸려 둔다
	warm = true
	for i in 600: step(.2)
	warm = false
	if "--folk-scene" in OS.get_cmdline_user_args(): scene()
	if "--folk-list" in OS.get_cmdline_user_args():
		for f in folk: print("행인 %s %s %d (%.1f, %.1f) 속도 %.2f 나이 %.0f"%[f.body,f.head,f.coat,f.at.x,f.at.y,f.vel.length(),f.age])
	if "--folk-line" in OS.get_cmdline_user_args(): line()

# 영상을 찍을 때: 새 동작을 하는 사람들을 정해진 자리에서 시작하게 한다
func scene() -> void:
	for f in folk.duplicate():
		if absf(f.at.x+9.)<2.6 or f.at.x<-33. and absf(f.at.x+36.7)<3.5 or busy.get("statue")==f or f.mate and busy.get("statue")==f.mate: drop(f)
	busy.erase("statue")
	var a := place("dress","yf_bob",0,["tote",-1],Vector2(-36.7,1.3),PI)      # 동상 앞의 두 사람
	var b := place("tee","ym_mess",1,["pack",-1],Vector2(-36.7,-.7),0.)
	a.mate = b
	b.mate = a
	b.lead = false
	busy["statue"] = a
	a.way = [{"p":Vector2(-36.7,1.35),"q":Vector2(-36.7,-.75),"act":"photo","spot":"statue","turn":0,"time":0.},{"p":Vector2(-28.4,.9),"loose":true},{"p":Vector2(20.,1.2)}]
	var c := place("belly","mm_part",0,["plastic",0],Vector2(-12.3,.5),PI*.5)      # 마주쳐 인사하는 두 사람
	var d := place("skirt","mf_perm",2,["purse",6],Vector2(-6.4,.35),-PI*.5)
	c.way = [{"p":Vector2(20.,.6)}]
	d.way = [{"p":Vector2(-28.4,.9),"loose":true},{"p":Vector2(-47.,.9)}]
	sure = [c,d]
	var e := place("student","ym_short",0,["cross",-1],Vector2(-10.6,2.3),PI*.5)      # 신발 끈을 묶는 학생
	e.way = [{"p":Vector2(-9.2,2.75),"act":"look","face":PI*.5,"time":4.6,"do":"tie"},{"p":Vector2(20.,1.4)}]

func place(b: String,h: String,c: int,g: Array,at: Vector2,way_: float) -> Folk:
	var f := make(b,h,c,g)
	folk.append(f)
	f.gear[0] = f.gear[0] if f.gear[0]!="furled" else ""
	f.gear[1] = f.gear[1] if f.gear[1]!="furled" else ""
	for i in 2: if f.gear[i]=="": f.held[i] = -1
	f.at = at
	f.heading = way_
	f.gone = 0.
	f.from = "west"
	return f

# 모습을 볼 때: 열다섯 몸을 두 줄로 세운다. 앞줄은 걷는 중이고 뒷줄은 서 있다
func line() -> void:
	for f in folk.duplicate(): drop(f)
	off = true
	for i in 15:
		var f := pick(FITS.keys()[i])
		folk.append(f)
		f.at = Vector2(-7.+(i%8)*.8+(.4 if i>7 else 0.),-1. if i>7 else .35)
		f.gone = 0.
		f.heading = [0.,.8,-.8,1.6,-1.6,2.6][i%6]
		f.gaze = [0.,-.6,.6][i%3]
		if i<8: f.vel = Vector2(0,1)
		f.phase = i*.13

func routes() -> void:
	# 드나드는 길: 거리에 닿는 점부터 바깥 끝까지
	gates = {
		"west":[Vector2(-28.4,.9),Vector2(-33.,.9),Vector2(-47.,.9)],
		"east":[Vector2(east-1.,.2),Vector2(east,.2)],
		"north1":[Vector2(28.5,-2.2),Vector2(28.5,-15.9),Vector2(40.,-16.4)],
		"north2":[Vector2(46.95,-2.2),Vector2(46.95,-15.9),Vector2(36.,-16.4)],
		"stair":[Vector2(-15.4,-2.2),Vector2(-15.4,-15.6),Vector2(-27.,-16.4)],
		"south1":[Vector2(-18.6,3.),Vector2(-18.6,17.),Vector2(-19.1,19.6),Vector2(-20.2,29.)],
		"south2":[Vector2(26.3,3.),Vector2(26.3,12.8),Vector2(31.4,13.4)]}
	# 들어갈 가게: 가게 파일의 WALK 앞 네 점(거리에서 문, 안쪽)
	for shop: Node3D in town.shops:
		var c: Dictionary = shop.get_script().get_script_constant_map()
		var title: String = shop.get_script().resource_path.get_file().get_basename()
		if not c.has("WALK") or not c.has("LOT") and title!="Ramen" or title=="Uta" or shop.global_position.x>57.: continue
		if visits.any(func(v: Dictionary) -> bool: return v.shop.get_script()==shop.get_script()): continue
		var x: float = town.drift(shop.get_script())
		var path: Array = c.WALK.slice(0,4).map(func(p: Vector2) -> Vector2: return p+Vector2(x,0))
		visits.append({"shop":shop,"path":path})
		var out := signf(-shop.global_position.z)      # 거리 쪽
		for s: float in [-1.35,1.35]:
			var p := Vector2(path[0].x+s,shop.global_position.z+out*1.25)
			if clear_(p): stands.append({"p":p,"face":PI if out>0. else 0.})
	
# 막힌 자리를 1 m 칸으로 나눠 담아 두고 그 칸만 살핀다
var grid := {}
var gridded := -1
func clear_(p: Vector2) -> bool:
	if gridded!=town.solid.size():
		grid.clear()
		gridded = town.solid.size()
		for r: Rect2 in town.solid:
			var g := r.grow(.22)
			for x in range(floori(g.position.x),floori(g.end.x)+1): for y in range(floori(g.position.y),floori(g.end.y)+1): (grid.get_or_add(Vector2i(x,y),[]) as Array).append(g)
	for g: Rect2 in grid.get(Vector2i(floori(p.x),floori(p.y)),[]):
		if g.has_point(p): return false
	return true

# ---- 사람 고르기
func pick(want := "") -> Folk:
	var best := {}
	var least := INF
	for i in 40:
		var b: String = want if want!="" else FITS.keys()[dice.randi()%FITS.size()]
		var h: String = FITS[b][0][dice.randi()%FITS[b][0].size()]
		var c := dice.randi()%int(book.closet[b].size())
		var g: Array = FITS[b][1][dice.randi()%FITS[b][1].size()]
		var bad := dice.randf()
		var twin := recent.find([b,h])
		if twin>=0: bad += 30.*(1.-float(twin)/SAME)
		for k in mini(12,recent.size()):      # 잇달아 나온 사람은 거리에서도 가까이 있다. 같은 몸이나 머리를 피한다
			if recent[k][0]==b: bad += 16.*(1.-k/12.)
			if recent[k][1]==h: bad += 16.*(1.-k/12.)
		for q: String in marks(b,c,g[0]):      # 눈에 띄는 무늬와 짐은 한 화면에 하나쯤만
			var k := loud.find(q)
			if k>=0: bad += 26.*(1.-k/26.)
		for f in folk:
			if f.head==h: bad += 14.
			if f.body==b: bad += 3.+(12. if f.coat==c else 0.)
			if g[0]!="" and g[0] in f.gear: bad += .7
		if bad<least:
			least = bad
			best = {"b":b,"h":h,"c":c,"g":g}
	recent.push_front([best.b,best.h])
	if recent.size()>SAME: recent.pop_back()
	for q: String in marks(best.b,best.c,best.g[0])+[""]: loud.push_front(q)      # 빈 것도 넣어 사람 수를 센다
	loud.resize(mini(loud.size(),26))
	return make(best.b,best.h,best.c,best.g)

func marks(b: String,c: int,thing: String) -> Array:
	var kit: Dictionary = book.closet[b][c]
	var out := []
	if MOTIF.has(b) and kit.has("top2") and kit.top2!=kit.get("top",""): out.append(MOTIF[b])
	if thing in ["fan","leek","flowers","cart","box"]: out.append(thing)
	return out

func make(b: String,h: String,c: int,g: Array) -> Folk:
	var f := Folk.new()
	f.body = b
	f.head = h
	f.coat = c
	f.size_ = dice.randf_range(.965,1.04)
	f.pace = PACE.get(b,1.18)*dice.randf_range(.90,1.12)
	f.phase = dice.randf()
	f.rank = dice.randf()
	f.next_look = dice.randf()*4.
	f.blink = dice.randf()*4.
	var hand := dice.randi()%2
	if g[0]!="":
		if g[1]<0: f.gear[2] = g[0]
		else:
			f.gear[hand] = g[0]
			f.held[hand] = g[1]
	if wet and g[0] in ["paper","leek","plastic","phone","fan","flowers","box"] and b!="raincoat":      # 우산을 접고 펴려면 두 손이 비어야 한다
		f.gear[hand] = ""
		f.held[hand] = -1
	if b!="raincoat" and g[0]!="cart" and dice.randf()<(.9 if wet else .45):      # 접은 우산. 장마철이라 비가 안 와도 많이 들고 다닌다
		var other := 1-hand
		f.gear[other] = "furled"
		f.held[other] = 0
		f.shade = true
	f.mat = ShaderMaterial.new()
	f.mat.shader = load("res://pixel/passer.gdshader")
	f.mat.set_shader_parameter("ramp",ImageTexture.create_from_image(colors(f)))
	f.mat.set_shader_parameter("canvas",Vector2(book.canvas[0],book.canvas[1]))
	f.mat.set_shader_parameter("fine",float(town.fine))
	town.extra.append(f.mat)
	f.shadow = MeshInstance3D.new()
	f.shadow.mesh = blot()
	f.shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.shadow.visible = false
	if not town.gloomy:
		var long := MeshInstance3D.new()
		long.mesh = streak()
		long.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		long.top_level = true
		f.shadow.add_child(long)
	add_child(f.shadow)
	f.node = MeshInstance3D.new()
	var quad := QuadMesh.new()
	var ppm: float = book.ppm
	quad.size = Vector2(book.canvas[0],book.canvas[1])/ppm
	quad.center_offset = Vector3(0,(book.canvas[1]*.5-book.foot)/ppm,0)
	f.node.mesh = quad
	f.node.material_override = f.mat
	f.node.scale = Vector3.ONE*f.size_
	f.node.visible = false
	add_child(f.node)
	return f

# 발밑의 부드러운 그늘. 지붕 밑의 흐린 빛에는 또렷한 그림자가 없어 이것이 발을 땅에 붙인다. 한 장을 모두가 나눠 쓴다
var blot_: PlaneMesh
func blot() -> PlaneMesh:
	if blot_: return blot_
	var im := Image.create(64,64,false,Image.FORMAT_RGBA8)
	for y in 64: for x in 64:
		var p := Vector2(x-31.5,y-31.5)/32.
		var wide := pow(clampf(1.-p.length(),0.,1.),1.1)*.60      # 몸이 가린 넓고 옅은 그늘
		var core := pow(clampf(1.-(p*Vector2(1.8,2.0)).length(),0.,1.),.7)*.66      # 신발 둘레의 짙은 그늘
		im.set_pixel(x,y,Color(.030,.022,.034,1.-(1.-wide)*(1.-core)))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.render_priority = 1
	blot_ = PlaneMesh.new()
	blot_.size = Vector2(1.2,1.06)
	blot_.material = m
	return blot_

var streak_: PlaneMesh
func streak() -> PlaneMesh:
	if streak_: return streak_
	var im := Image.create(32,96,false,Image.FORMAT_RGBA8)
	for y in 96: for x in 32:
		var t := y/95.
		var half_ := lerpf(.42,.72,t)      # 발에서 멀수록 넓고 흐리다
		var edge := smoothstep(half_,half_*lerpf(.45,.0,t),absf(x-15.5)/16.)
		im.set_pixel(x,y,Color(.030,.022,.034,.40*edge*pow(1.-t,1.1)*smoothstep(0.,.05,t)))
	var m: StandardMaterial3D = blot().material.duplicate()
	m.albedo_texture = ImageTexture.create_from_image(im)
	streak_ = PlaneMesh.new()
	streak_.size = Vector2(.62,2.1)
	streak_.center_offset = Vector3(0,0,1.0)
	streak_.material = m
	return streak_

# 바탕색 하나에서 일곱 단. tools/pixel/people.py 의 ramp 와 같은 식
func shades(hex: String) -> Array:
	var c := Color(hex)
	var m := .3*c.r+.55*c.g+.15*c.b
	c = Color((m+(c.r-m)*.74)*.97,(m+(c.g-m)*.74)*.91,(m+(c.b-m)*.74)*.80)
	var out := []
	for k in 7:
		var t := (k-4)/4.
		var q := Color.from_hsv(c.h,minf(1.,c.s*(1.-.22*t)),minf(1.,c.v*(1.+(.78 if t<0. else .62)*t)))
		var d := maxf(0.,-t)
		var l := maxf(0.,t)
		out.append(Color(q.r*(1.-.2*d)+.17*.2*d*(.4+c.v)+.05*l,q.g*(1.-.2*d)+.09*.2*d*(.4+c.v)+.03*l,q.b*(1.-.2*d)+.13*.2*d*(.4+c.v)-.01*l).clamp())
	return out

func colors(f: Folk) -> Image:
	var fem: bool = book.bodies[f.body].fem
	var old := f.head[0]
	var one := func(list: Array) -> String: return list[dice.randi()%list.size()]
	var hair: String = one.call(book.hair[old])
	var skin_: String = one.call(book.skin)
	var bag: String = one.call(book.gear.bag)
	var hat: String = "cdb988" if f.head=="om_straw" else one.call(book.gear.hat)
	var pal := {"skin":skin_,"hair":hair,"sole":"2a2630","trim":"e8dcc4","lip":"b0645a" if fem else "a86a58","dark":"3a1a1c","brow":"8e8a86" if old=="o" else hair,"lash":"17110f","white":"e9e2d8","iris":"4a2e22","frame":one.call(["30303c","5a3a2a","6a6a70"]),"wire":"b9bcc4","lace":"e4dfd2","sole2":"a39c8e","sock":skin_,"sock2":"3a3a40","belt":"3a2a22","tie":one.call(["7a2a30","b85a4a","3a5a4a","c8964a"]),"hat":hat,"hat2":Color(hat).darkened(.25).to_html(false),"bag":bag,"bag2":Color(bag).darkened(.32).to_html(false),"leaf":"6f9a48","mask":one.call(["e8e8e6","dfe6ea","3a3a42"]),"phone":"22222c","glow":"bedcff","paper":one.call(book.gear.paper),"um":one.call(book.gear.um),"scarf":"e4e0d6"}
	pal.merge(book.closet[f.body][f.coat],true)
	if not pal.has("top"): pal.top = pal.over
	var im := Image.create(256,1,false,Image.FORMAT_RGB8)
	for i in book.mats.size():
		var s := shades(pal.get(book.mats[i],"888888"))
		for k in 7: im.set_pixel(1+i*7+k,0,s[k])
	f.set_meta("um",pal.um)
	return im

# ---- 갈 곳 정하기
func lane(dir: float) -> float: return clampf((1.35 if dir>0. else -.35)+dice.randfn(0.,.75),-1.7,2.5)      # 왼쪽으로 걷는 버릇만 조금

func enter(first := "") -> void:
	var pair := dice.randf()<.34 and first==""
	var names: Array = [""]
	if pair:      # 요즘 덜 나온 몸끼리 짝을 짓는다
		var least := INF
		for i in 5:
			var two: Array = PAIRS[dice.randi()%PAIRS.size()]
			var n := dice.randf()+(3. if two[0]==two[1] else 0.)
			for f in folk: if f.body in two: n += 1.
			for k in mini(12,recent.size()): if recent[k][0] in two: n += 3.
			if n<least:
				least = n
				names = two
	var f := pick(names[0])
	folk.append(f)
	var from: String = first if first!="" else door_in()
	for i in 6:      # 드나드는 끝에 아직 누가 있으면 다른 길로 든다
		var end: Vector2 = gates[from][-1]
		if folk.all(func(o: Folk) -> bool: return o==f or o.at.distance_to(end)>1.6): break
		from = door_in()
	var g: Array = gates[from]
	f.at = g[-1]
	plan(f,from,pair)
	if pair:
		var m := pick(names[1])
		folk.append(m)
		m.mate = f
		f.mate = m
		m.lead = false
		m.side = 1. if dice.randf()<.5 else -1.
		m.at = f.at+Vector2(.3,.6)
		m.pace = minf(f.pace,m.pace)
		f.pace = m.pace
		for q: Folk in [f,m]:      # 나란히 걸을 때는 짝 쪽 손에 큰 짐을 들지 않는다
			q.talk = dice.randf()*3.

func door_in() -> String:
	var r := dice.randf()
	if r<.32: return "west"
	if r<.58: return "east"
	return ["north1","north2","stair","south1","south2"][dice.randi()%5]

func plan(f: Folk,from: String,pair: bool) -> void:
	f.from = from
	var g: Array = gates[from]
	var to := from
	while to==from or absf(gates[to][0].x-g[0].x)<14.: to = door_in()
	var x: float = g[0].x
	var end: float = gates[to][0].x
	var z := lane(end-x)
	for i in range(g.size()-2,-1,-1): f.way.append({"p":g[i]+(Vector2(0,(clampf(z,-.6,1.6) if from=="west" else z)-g[i].y) if from in ["west","east"] else Vector2(-.3 if from=="south2" else -.5,0))})
	# 가는 길에 있는 가게와 구경할 자리 가운데 하나둘에 들른다
	var stops := []
	var lo := minf(x,end)
	var hi := maxf(x,end)
	if dice.randf()<.62:
		var some := stands.filter(func(s: Dictionary) -> bool: return s.p.x>lo+2. and s.p.x<hi-2. and not busy.has(s))
		for i in (2 if dice.randf()<.3 else 1):
			if some.is_empty(): break
			var one: Dictionary = some.pop_at(dice.randi()%some.size())
			busy[one] = f
			stops.append([one,false])
	if not pair and dice.randf()<.42 and f.body!="keeper":
		var some := visits.filter(func(v: Dictionary) -> bool: return v.path[0].x>lo+2. and v.path[0].x<hi-2. and not busy.has(v.shop))
		if some:
			var one: Dictionary = some[dice.randi()%some.size()]
			busy[one.shop] = f
			stops.append([one,true])
	if pair and not wet and to=="west" and not busy.has("statue") and dice.randf()<.75:      # 입구의 동상 앞에서 번갈아 사진을 찍어 준다
		busy["statue"] = f
		stops.append([{"p":Vector2(-36.7,1.35),"q":Vector2(-36.7,-.75),"spot":"statue"},false])
	if dice.randf()<.12 and not pair and TIES.has(f.body) and f.gear[0]=="" and f.gear[1]=="":      # 길가로 비켜 신발 끈을 묶는다
		stops.append([{"p":Vector2(dice.randf_range(lo+3.,hi-3.),(-2.1 if dice.randf()<.5 else 2.9)),"tie":1},false])
	stops.sort_custom(func(a: Array,b: Array) -> bool: return (key_x(a)<key_x(b))==(end>x))
	for s: Array in stops:
		var k: float = key_x(s)
		f.way.append({"p":Vector2(k-signf(end-x)*1.1,z),"loose":true})
		if s[1]:
			var p: Array = s[0].path
			f.way.append({"p":p[0],"act":"door","shop":s[0].shop})
			for i in range(1,p.size()): f.way.append({"p":p[i],"in":s[0].shop})
			f.way[-1].act = "look"
			f.way[-1].time = dice.randf_range(7.,22.)
			for i in range(p.size()-2,0,-1): f.way.append({"p":p[i],"in":s[0].shop})
			f.way[-1].act = "door"
			f.way[-1].shop = s[0].shop
			f.way.append({"p":p[0],"in":s[0].shop})
		elif s[0].has("q"): f.way.append({"p":s[0].p,"q":s[0].q,"act":"photo","spot":"statue","turn":0,"time":0.})
		elif s[0].has("tie"): f.way.append({"p":s[0].p,"act":"look","face":PI*.5*signf(end-x),"time":4.6,"do":"tie"})
		else: f.way.append({"p":s[0].p,"act":"look","face":s[0].face,"time":dice.randf_range(6.,16.),"spot":s[0],"do":["","snap","point","crouch",""][dice.randi()%5]})
		z = lane(end-x)
	var last: Array = gates[to]
	var side_ := Vector2(.3 if to=="south2" else .5,0)      # 골목에서는 나가는 사람과 들어오는 사람이 좌우로 나뉜다
	if not to in ["west","east"]: f.way.append({"p":Vector2(end-signf(end-x)*1.6,z),"loose":true})
	for i in last.size(): f.way.append({"p":last[i]+(Vector2(0,(clampf(z,-.6,1.6) if to=="west" else z)-last[i].y) if to in ["west","east"] else side_*(1. if i<last.size()-1 else 0.)),"loose":i==0})

func key_x(s: Array) -> float: return s[0].path[0].x if s[1] else s[0].p.x

# ---- 걷기
func tick(delta: float) -> void:
	if off: return
	clock += delta
	step(minf(delta,.1))

func step(dt: float) -> void:
	next_in -= dt
	if folk.size()<many and next_in<=0.:
		next_in = .25 if warm else .8
		enter()
	for f in folk: move(f,dt)
	for f in folk.duplicate():
		if f.leaving and f.gone>=1.: drop(f)
	for shop: Node3D in doors.keys():
		doors[shop] -= dt
		if doors[shop]<=0.:
			shop.hold = -1.
			doors.erase(shop)

func drop(f: Folk) -> void:
	folk.erase(f)
	if f.mate: f.mate.mate = null
	town.extra.erase(f.mat)
	for k in busy.keys(): if busy[k]==f: busy.erase(k)
	f.node.queue_free()
	f.shadow.queue_free()
	if f.brolly: f.brolly[0].queue_free()

func ask(shop: Node3D) -> bool:      # 문을 열어 달라고 한다. 다 열렸으면 참
	if warm or not shop.near: return true
	if shop.hold>=0. and not doors.has(shop): return shop.gap>.75
	shop.hold = 1.
	doors[shop] = 1.3
	return shop.gap>.75

# 동작을 시작한다. 남은 손이 있어야 하는 것은 없으면 하지 않는다
func perform(f: Folk,list: Array) -> void:
	f.acts = list.duplicate()
	f.act = ""

func free_hand(f: Folk) -> int: return 0 if f.held[0]<0 and f.gear[0]=="" else 1 if f.held[1]<0 and f.gear[1]=="" else -1

func move(f: Folk,dt: float) -> void:
	f.age += dt
	f.gone = move_toward(f.gone,1. if f.leaving else 0.,dt/.6)
	if f.leaving: return
	if f.act!="":
		f.act_t += dt
		if f.act_t>=f.act_len:
			if f.acts.is_empty() and f.act in ["bow","wave","chat"]: f.face = INF
			f.act = ""
	if f.act=="" and f.acts:
		var next: Array = f.acts.pop_front()
		f.act = next[0]
		f.act_len = next[1]
		f.act_t = 0.
	var goal := f.at
	var stop := false
	var inside := false
	var acting := f.act!="" and f.act!="talk_walk"
	var m := f.mate
	if not f.lead and m:      # 짝은 앞사람 옆에서 걷는다
		if m.leaving: f.leaving = true
		var k: Dictionary = m.way[0] if m.way else {}
		if k.get("act","")=="photo" and k.get("here",false):      # 사진 찍고 찍히기
			goal = k.q if k.turn%2==0 else k.p
			f.face = 0. if k.turn%2==0 else PI
			stop = goal.distance_to(f.at)<.16
		elif m.vel.length()<.1 and m.face<INF:
			goal = m.at+Vector2(cos(m.face),-sin(m.face))*f.side*.68
			f.face = m.face
			stop = goal.distance_to(f.at)<.14
		else:
			f.face = INF
			var ahead := Vector2(sin(m.heading),cos(m.heading))
			var room := m.at+Vector2(ahead.y,-ahead.x)*f.side*.66
			if absf(m.at.y)<3.2 and (room.y<-2.2 or room.y>3.) or not clear_(room) or absf(m.at.y)>4. or m.held_up>.3: room = m.at-ahead*.8      # 좁으면 뒤로 선다
			goal = room+ahead*.6
			if m.vel.length()<.1 and goal.distance_to(f.at)<.75: stop = true
	else:
		if f.way.is_empty():
			f.leaving = true
			return
		var k: Dictionary = f.way[0]
		goal = k.p
		inside = k.has("in")
		if k.get("act","")=="photo" and m:
			if k.turn%2==1: goal = k.q
			if k.get("here",false) or goal.distance_to(f.at)<.2:
				k.here = true
				f.face = PI if k.turn%2==0 else 0.
				stop = goal.distance_to(f.at)<.16
				if stop and m.at.distance_to(k.q if k.turn%2==0 else k.p)<.2:
					var shot: Folk = f if k.turn%2==0 else m
					var star: Folk = m if k.turn%2==0 else f
					if k.time==0.:
						perform(shot,[["",.6],["snap",4.2]])
						perform(star,[["",.3],["pose",4.4]])
					k.time += dt
					if k.time>5.2:
						k.turn += 1
						k.time = 0.
						if k.turn>1:
							f.way.pop_front()
							f.face = INF
							m.face = INF
							busy.erase("statue")
		else:
			var close: bool = goal.distance_to(f.at)<(.16 if k.has("act") or inside else .5) or k.get("loose",false) and absf(goal.x-f.at.x)<.6
			if close and not k.get("here",false):
				if k.get("act","")=="look":
					k.here = true
					f.wait = k.time
					f.face = k.get("face",f.heading)
					match k.get("do",""):
						"snap": if free_hand(f)>=0: perform(f,[["",1.4],["snap",3.4]])
						"point": if m and free_hand(f)>=0: perform(f,[["",1.],["point",2.2]])
						"crouch": if TIES.has(f.body) and f.gear[0]=="" and f.gear[1]=="": perform(f,[["",.8],["crouch",k.time-1.8]])
						"tie": perform(f,[["",.2],["crouch",4.2]])
				elif k.get("act","")=="door": k.here = true
				elif k.get("act","")=="photo": f.way.pop_front()
				else: f.way.pop_front()
			if k.get("here",false):
				stop = true
				if k.act=="door":
					if ask(k.shop):
						f.way.pop_front()
						if not (f.way and f.way[0].has("in")): pass
				else:
					f.wait -= dt
					if f.wait<=0. and not acting:
						f.way.pop_front()
						f.face = INF
						busy.erase(k.get("spot"))
			elif inside and not warm and k.in.near and absf(f.at.y-k.in.global_position.z)<1.1: ask(k.in)
			if inside and f.way.size()>1 and not f.way[1].has("in") and close: busy.erase(k.in)
	if f.act in ["bow","chat","wave"]: stop = true
	var out := wet and f.at.x<rain_from+.9
	if wet and f.shade: brolly(f,dt)
	var want := goal-f.at
	var far := want.length()
	var dir := want/maxf(far,.001)
	var pace := f.pace*(.85 if out else 1.)
	if not f.lead and m: pace = clampf(m.vel.length()+(far-.6)*1.2,.35,f.pace*1.35) if far>.12 else 0.
	elif m and m.at.distance_to(f.at)>1.7: pace *= .55      # 뒤처진 짝을 기다린다
	if inside or f.lead and far<.7 and f.way and f.way[0].has("act"): pace = minf(pace,maxf(.35,far*1.7))
	if stop: f.plan_ = Vector2.ZERO
	elif inside: f.plan_ = dir*pace
	else:
		f.think -= dt
		if f.think<=0.:
			f.think = dice.randf_range(.10,.16) if not warm else .2
			f.plan_ = choose(f,dir*pace)
	f.vel = f.vel.lerp(f.plan_,1.-exp(-dt*5.))
	if f.plan_==Vector2.ZERO and f.vel.length()<.12: f.vel = Vector2.ZERO
	var to := f.at+f.vel*dt
	if not inside and not clear_(to) and clear_(f.at):      # 기둥에 닿으면 미끄러진다
		if clear_(Vector2(to.x,f.at.y)): to.y = f.at.y
		elif clear_(Vector2(f.at.x,to.y)): to.x = f.at.x
		else: to = f.at
	if not inside and f.at.x>-29. and f.at.x<town.EAST and to.y>-3. and to.y<3.8 and goal.y>-2.6 and goal.y<3.3 and not (m and not f.lead and (m.at.y<-2.6 or m.at.y>3.4)): to.y = clampf(to.y,-2.45,3.25)
	# 막혀서 기다리는 시간. 오래 막히면 옆으로 돌아 나오고, 그래도 안 되면 온 길로 돌아선다
	if stop or not f.lead or f.goal!=goal:
		f.goal = goal
		f.nearest = INF
		f.held_up = 0.
	elif far<f.nearest-.1:
		f.nearest = far
		f.held_up = 0.
	else: f.held_up += dt
	if f.held_up>2.8 and f.lead:
		f.held_up = 0.
		f.nearest = INF
		f.tries += 1
		if inside or f.tries>5: f.leaving = true
		elif f.tries==3: turn_back(f)
		elif f.at.x>-29. and absf(f.at.y)<4.: f.way.push_front({"p":Vector2(f.at.x+signf(goal.x-f.at.x)*dice.randf_range(.2,1.4),dice.randf_range(-1.2,2.)),"loose":false})
		elif f.way.size()>1: f.way.pop_front()
	var step_ := to.distance_to(f.at)
	f.at = to
	var turn: float = f.face if stop and f.face<INF else atan2(f.vel.x,f.vel.y) if f.vel.length()>.22 else f.heading
	f.heading = rotate_toward(f.heading,turn,dt*3.2)
	f.phase += step_/(float(book.bodies[f.body].step)*f.size_)
	if f.lead and not m and not stop and not inside and not warm and not out: greet(f)
	look(f,dt,stop)
	if not warm: f.y = ground(f)

# 갈 수 있는 걸음 열다섯 가지를 견주어 하나를 고른다. 2초 남짓 앞을 내다보아 부딪칠 걸음은 비싸고, 멈춰 기다리는 것도 한 가지 걸음이다
func choose(f: Folk,want: Vector2) -> Vector2:
	var pace := want.length()
	if pace<.05: return Vector2.ZERO
	var near_: Array = []      # [떨어진 만큼, 속도, 지킬 거리, 무게]
	for o in folk:
		if o==f or o.leaving or absf(o.at.x-f.at.x)>3.6 or absf(o.at.y-f.at.y)>3.6: continue
		if o==f.mate: near_.append([o.at-f.at,o.vel,.44,.5])
		else: near_.append([o.at-f.at,o.vel,.62 if o.vel==Vector2.ZERO else .56,1.35 if o.rank>f.rank else .8])
	if not warm and absf(town.eye.position.y-1.6-f.y)<1.2:
		var r := Vector2(town.eye.position.x,town.eye.position.z)-f.at
		if r.length()<3.6: near_.append([r,Vector2.ZERO,.85,1.6])
	var best := Vector2.ZERO
	var least := INF
	for i in 16:
		var v := Vector2.ZERO
		if i<15: v = want.rotated([0.,-.35,.35,-.75,.75,-1.25,1.25,0.][i%8])*(1. if i<8 else .5) if i!=7 else want*.75
		var cost := (v-want).length()/pace+(v-f.plan_).length()/pace*.35
		if i<15:
			for t: float in [.3,.75,1.2]:
				if not clear_(f.at+v*t): 
					cost += 1.6/(t+.3)
					break
			if absf(f.at.y)<3.6 and f.at.x>-29. and absf(want.y)<pace*.8:      # 길 밖으로 밀려나지 않게
				var z := f.at.y+v.y*.8
				if z<-2.4 or z>3.2: cost += .8
		for n: Array in near_:
			var r: Vector2 = n[0]
			var u: Vector2 = v-n[1]      # 상대가 보는 내 속도
			var gap := r.length()
			if gap<n[2]:      # 이미 너무 가까우면 떨어지는 걸음이 싸다
				cost += n[3]*4.*maxf(0.,1.-(r-u*.5).length()/n[2])
				continue
			var b: float = r.dot(u)
			var a: float = u.length_squared()
			if b<=0. or a<.0001: continue
			var h: float = b*b-a*(gap*gap-n[2]*n[2])
			if h<0.: continue
			var t: float = (b-sqrt(h))/a
			if t<2.4: cost += n[3]*1.5*(1.-t/2.4)/(t+.35)
		if cost<least:
			least = cost
			best = v
	return best

# 길이 끝내 안 열리면 온 쪽으로 돌아선다
func turn_back(f: Folk) -> void:
	for k in busy.keys(): if busy[k]==f: busy.erase(k)
	f.way.clear()
	var g: Array = gates[f.from]
	var dir := signf(g[0].x-f.at.x)
	f.way.append({"p":Vector2(g[0].x-dir*1.6,lane(dir)),"loose":true})
	for i in g.size(): f.way.append({"p":g[i],"loose":i==0})

# 마주 오던 사람을 알아보고 꾸벅 인사한다. 더러는 서서 몇 마디 나누고 손을 흔들며 헤어진다
func greet(f: Folk) -> void:
	for o in folk:
		if o==f or not o.lead or o.mate or o.act!="" or f.act!="" or f.met.has(o) or o.leaving or o.vel.length()<.3 or o.way.is_empty() or o.way[0].has("in"): continue
		var r := o.at-f.at
		var d := r.length()
		if d>2.3 or d<1.2 or f.vel.dot(r)<.5*d*f.vel.length() or o.vel.dot(r)>-.5*d*o.vel.length(): continue
		f.met[o] = 1
		o.met[f] = 1
		if not (f in sure and o in sure) and dice.randf()>.22 or absf(f.at.y)>3.4: continue
		f.face = atan2(r.x,r.y)
		o.face = f.face+PI
		var long := f in sure or dice.randf()<.45
		var chat := dice.randf_range(4.,9.)
		for q: Folk in [f,o]:
			var list := [["bow",dice.randf_range(1.2,1.6)]]
			if long: list += [["chat",chat],["wave",1.5] if free_hand(q)>=0 and "eyo".find(q.head[0])<2 else ["bow",1.3]]
			perform(q,list)

# 접기는 걸음의 절반에서, 펴기는 걸음의 처음에서 시작해 한 바퀴 반 동안 한다. 그래야 발과 손이 맞는다
func brolly(f: Folk,dt: float) -> void:
	var street_ := f.at.y>-4. and f.at.y<4.
	var ahead: Array = (f if f.lead or not f.mate else f.mate).way.slice(0,2)
	var leaving_ := ahead.any(func(k: Dictionary) -> bool: return k.p.x<rain_from)      # 가게 앞에 서려는 사람은 펴지 않는다
	var need := f.at.x<rain_from+(3.9 if leaving_ else -.2) and street_
	if warm and f.age<1.:
		f.fold = 0. if need else 23.
		return
	if f.turn_from==INF:
		if need and f.fold>22.:
			f.opening = true
			f.turn_from = ceilf(f.phase)
		elif not need and f.fold<1.:
			f.opening = false
			f.turn_from = ceilf(f.phase-.5)+.5
	else:
		if f.vel.length()<.3: f.turn_from -= dt*.94      # 멈춰 선 채로도 하던 것은 마친다
		var t := (f.phase-f.turn_from)/1.5
		if t<0.: return
		f.fold = 23.*(unfurl(t) if f.opening else minf(t,1.))
		if t>=1.: f.turn_from = INF

func unfurl(t: float) -> float:      # own/reel.py 의 unfurl
	const KEYS := [[0.,1.],[.10,.93],[.34,.64],[.46,.545],[.62,.30],[.68,.24],[1.,0.]]
	for i in KEYS.size()-1:
		if t<KEYS[i+1][0]: return lerpf(KEYS[i][1],KEYS[i+1][1],smoothstep(KEYS[i][0],KEYS[i+1][0],t))
	return 0.

func ground(f: Folk) -> float:
	if town.longer and f.at.x>56.6:
		return lerpf(.13,.38,clampf((f.at.x-60.)/40.,0.,1.)) if f.at.x>60. else (f.at.x-56.6)*.038
	if f.at.x>-29.6 and f.at.x<town.EAST and f.at.y>-3. and f.at.y<3.8: return 0.
	if f.at.x<-29.6 and absf(f.at.y)<4.: return 0.
	if f.way and f.way[0].has("in") and f.way[0].in.near:
		var shop: Node3D = f.way[0].in
		return shop.stand(shop.to_local(Vector3(f.at.x,1.6+f.y,f.at.y)))
	return town.footing(Vector3(f.at.x,1.6+f.y,f.at.y))

# 고개: 가게를 힐끗 보고, 짝과 이야기하고, 물건을 들여다본다
func look(f: Folk,dt: float,stop: bool) -> void:
	f.next_look -= dt
	f.blink -= dt
	f.talk -= dt
	if f.blink<-.13: f.blink = dice.randf_range(1.6,5.)
	if f.mate and f.talk<0.: f.talk = dice.randf_range(3.,8.)
	if f.next_look<0.:
		var r := dice.randf()
		if f.mate and r<.62:
			var to := f.mate.at-f.at
			f.aim = clampf(wrapf(atan2(to.x,to.y)-f.heading,-PI,PI),-1.15,1.15)
			f.next_look = dice.randf_range(1.,2.6)
		elif r<.35:
			f.aim = (1. if dice.randf()<.5 else -1.)*dice.randf_range(.45,1.1)*(.6 if stop else 1.)
			f.next_look = dice.randf_range(.8,2.2)
		else:
			f.aim = 0.
			f.next_look = dice.randf_range(1.5,5.)
	f.gaze = lerpf(f.gaze,f.aim,1.-exp(-dt*7.))

# ---- 그리기
func bring(id: String,half_: bool) -> Image:
	var small := "res://pixel/art/w_%s.half.png"%id
	var ready_ := half_ and FileAccess.file_exists(small)
	var im := Image.load_from_file(ProjectSettings.globalize_path(small if ready_ else "res://pixel/art/w_%s.png"%id))
	if half_ and not ready_: im.resize(im.get_width()/2,im.get_height()/2,Image.INTERPOLATE_NEAREST)
	var w := im.get_width()
	var h := im.get_height()
	var data := im.get_data()
	var one := im.duplicate()
	while w>1 or h>1:      # 번호를 섞으면 안 되니 점을 솎아 낸 작은 그림을 손수 붙인다
		w = maxi(1,w/2)
		h = maxi(1,h/2)
		one.resize(w,h,Image.INTERPOLATE_NEAREST)
		data.append_array(one.get_data())
	return Image.create_from_data(im.get_width(),im.get_height(),true,Image.FORMAT_RGBA8,data)

func fetch(id: String,half_: bool) -> void:
	var im := bring(id,half_)
	lock.lock()
	parcel[[id,half_]] = im
	lock.unlock()

# 그림과 절반 그림인지. 아직이면 뒤에서 읽어 두고 있는 것을 준다
func sheet(id: String,near_: bool) -> Array:
	var have: Array = sheets.get_or_add(id,[null,null])
	var slot := 0 if near_ else 1
	if have[slot]==null:
		var key := [id,not near_]
		if town.filming: have[slot] = ImageTexture.create_from_image(bring(id,not near_))
		elif asked.has(key):
			if WorkerThreadPool.is_task_completed(asked[key]):
				WorkerThreadPool.wait_for_task_completion(asked[key])
				asked.erase(key)
				have[slot] = ImageTexture.create_from_image(parcel[key])
				parcel.erase(key)
		elif asked.size()<3: asked[key] = WorkerThreadPool.add_task(fetch.bind(id,not near_))
	if have[slot]: return [have[slot],not near_]
	return [have[1-slot],near_] if have[1-slot] else []

func _exit_tree() -> void:
	for id: int in asked.values(): WorkerThreadPool.wait_for_task_completion(id)

var tidy := 0.
var fresh := {}      # 그림마다 마지막으로 쓴 때
func pose() -> void:
	if not visible: return
	var seen := {}
	var eye: Vector3 = town.eye.position
	for f in folk:
		var here := Vector3(f.at.x,f.y,f.at.y)
		var d := here.distance_to(eye)
		var behind: bool = town.eye.to_local(here+Vector3(0,1,0)).z>1.6
		f.node.visible = d<SEEN and f.gone<1. and not (behind and d>4.)
		f.shadow.visible = f.node.visible and d<34.
		if not f.node.visible:
			umbrella(f)
			continue
		f.node.position = here
		if f.shadow.visible:      # 걸음에 따라 앞뒤로 늘고 준다
			var low_ := f.act=="crouch"
			var stride := absf(cos(f.phase*TAU)) if f.vel.length()>.13 else 0.
			f.shadow.transform = Transform3D(Basis(Vector3.UP,f.heading)*Basis.from_scale(Vector3(1.15 if low_ else 1.,1.,(1.+.45*stride)*(1.5 if low_ else 1.))*f.size_),here+Vector3(0,.012,0))
			f.shadow.transparency = f.gone
			if f.shadow.get_child_count():      # 낮은 볕이 드는 쪽에서 반대쪽으로 흐리게 눕는 그림자
				var long: MeshInstance3D = f.shadow.get_child(0)
				var way_: Vector3 = -town.sunlight.global_basis.z
				long.visible = true
				long.global_transform = Transform3D(Basis(Vector3.UP,atan2(way_.x,way_.z))*Basis.from_scale(Vector3(f.size_,1.,f.size_*(.6 if low_ else 1.))),here+Vector3(0,.010,0))
				long.transparency = f.gone
		draw(f,eye,d<FULL,seen)
		umbrella(f)
	for key: Array in seen: fresh[key] = clock
	if clock>tidy:      # 스무 초 넘게 안 쓴 그림은 내려놓는다
		tidy = clock+3.
		for id: String in sheets:
			for slot in 2: if fresh.get([id,slot],-99.)<clock-20.: sheets[id][slot] = null

func draw(f: Folk,eye: Vector3,near_: bool,seen: Dictionary) -> void:
	var yaw := atan2(eye.x-f.at.x,eye.z-f.at.y)
	f.node.global_rotation = Vector3(0,yaw,0)
	f.node.scale = Vector3.ONE*f.size_
	var row := posmod(roundi((f.heading-yaw)/TAU*16.),16)
	var walking := f.vel.length()>.13
	var kind := "b_"+f.body if walking else "s_"+f.body
	var frame := posmod(int(f.phase*WALKS),WALKS) if walking else posmod(int(clock*2.2+f.pace*9.),4)
	var bent := -1
	if f.act=="bow": bent = [-1,0,1,1,1,0,-1][clampi(int(f.act_t/f.act_len*7.),0,6)]
	elif f.act=="crouch": bent = 3 if minf(f.act_t,f.act_len-f.act_t)<.28 else 4
	if bent>=0 and not walking:
		kind = "x_"+f.body
		frame = bent
	var turn := posmod(roundi((f.heading+f.gaze*(0. if bent>=0 or f.act in ["snap","pose"] else 1.)-yaw)/TAU*16.),16)
	var arm: String = book.bodies[f.body].arm
	var beat := int(clock*6.+f.pace*31.)
	var chat := f.act=="chat" and int(clock*.4+f.rank*2.)%2==0 or f.mate!=null and f.talk<2.2 and f.talk>.2
	var mug := 1 if f.blink<0. else 3 if chat and beat%3==1 else 2 if f.held.has(7) or not walking and f.face<INF and f.mate==null and int(clock*.35+f.pace*7.)%3!=0 else 0
	if bent>=0: mug = 2
	var spare := free_hand(f)
	var layers := []      # [그림, 칸, 줄, 뒤집기, 옮길 점, 깊이]
	var note_: Dictionary = book.sheets[kind]
	var n: int = note_.n
	var flip := row>8
	layers.append([kind,(frame+n/2)%n if flip and walking else frame,16-row if flip else row,flip,Vector3.ZERO])
	var body: Dictionary = note_.at[frame]
	var chin := v(body.chin)
	var chest := v(body.chest)
	var left := v(body.sh)
	var sh: Dictionary = book.sheets["h_"+f.head]
	layers.append(["h_"+f.head,mug,turn,false,seen_from(chin,row)-seen_from(v(sh.at[mug].chin),turn)])
	var grip: int = f.gear.find("furled") if f.shade and wet and f.fold<22.5 else -1      # 우산을 다루는 손
	var busy_ := grip>=0 and f.fold>.5      # 두 손이 다 우산에 가 있다
	var lead_ := Vector3.ZERO
	for i in ([0,1] if grip!=1 else [1,0]):
		var root := left if i==0 else Vector3(2.*chest.x-left.x,left.y,2.*chest.z-left.z)
		if i==grip or busy_:
			var name_ := "u_%s_%s"%[arm,"l" if i==grip else "r"]
			var cell_ := clampi(roundi(f.fold),0,23)
			var b: Dictionary = book.sheets[name_].at[cell_]
			var side_ := Vector3(-1 if grip==1 else 1,1,1)
			var move_ := root-v(b.sh)*side_
			if i==grip:
				lead_ = move_
				f.grip = (root+(v(b.grip)-v(b.sh))*side_)*f.size_
				f.up = v(b.up)*side_
				f.um = b.um
			else: move_ = move_.lerp(lead_,b.on[0])
			layers.append([name_,cell_,row if grip==0 else (16-row)%16,grip==1,seen_from(move_,row)])
			continue
		var hold: int = f.held[i]
		var thing: String = f.gear[i]
		if not walking and hold<0 and thing=="":
			match f.act:
				"snap":
					hold = 13
					if i==spare: thing = "phone"
				"pose": hold = 14 if i==spare else 17
				"wave": if i==spare: hold = 14+int(f.act_t*5.)%2
				"point": if i==spare: hold = 9
				"crouch": hold = 16 if f.act_len<5. else 0
				"chat": if i==spare and int(clock*.5+f.rank*5.)%3==0: hold = 9 if int(clock*3.)%2==0 else 7
		if hold==11 and not (int(clock*5.+f.pace*13.)%2==0 or walking): hold = 12
		var swing_ := hold<0 and walking
		var id := ("w_" if swing_ else "a_")+arm
		var cell := maxi(hold,0) if not swing_ else (frame if i==0 else (frame+WALKS/2)%WALKS)
		var a: Dictionary = book.sheets[id].at[cell]
		var from := v(a.sh)
		var hand := v(a.hand)-from
		if i==1:
			from.x = -from.x
			hand.x = -hand.x
		layers.append([id,cell,row if i==0 else (16-row)%16,i==1,seen_from(root-from,row)])
		if thing!="":
			var bob := Vector3(0,0,.012*sin(f.phase*TAU+i)) if walking else Vector3.ZERO
			layers.append(["p_"+thing,0,row,false,seen_from(root+hand+bob-Vector3(0,1,0),row)])
	if f.gear[2]!="": layers.append(["p_"+f.gear[2],0,row,false,seen_from(chest-Vector3(0,1,0),row)])
	var part := []
	var spot := PackedVector4Array()
	var box := PackedVector4Array()
	var bend := PackedVector4Array()
	var ppm: float = book.ppm
	for i in 7:
		var l: Array = layers[i] if i<layers.size() else []
		var tex: Array = sheet(l[0],near_) if l else []
		if tex.is_empty():
			if i==0:
				f.node.visible = false
				return
			part.append(blank)
			spot.append(Vector4.ZERO)
			box.append(Vector4.ZERO)
			bend.append(Vector4.ZERO)
			continue
		seen[[l[0],int(tex[1])]] = true
		if tex[1]==near_: seen[[l[0],int(not near_)]] = true
		var c: Array = book.sheets[l[0]].cell
		part.append(tex[0])
		spot.append(Vector4(l[1]*c[2],l[2]*c[3],roundf(l[4].x*ppm),roundf(-l[4].y*ppm)))
		box.append(Vector4(c[0],c[1],c[2],c[3]))
		bend.append(Vector4(l[4].z,float(l[3]),float(tex[1]),0))
	f.mat.set_shader_parameter("part",part)
	f.mat.set_shader_parameter("spot",spot)
	f.mat.set_shader_parameter("box",box)
	f.mat.set_shader_parameter("bend",bend)
	f.mat.set_shader_parameter("gone",f.gone)
	f.mat.set_shader_parameter("open_sky",2.2 if f.at.x<rain_from or f.at.y<-5. or f.at.y>6. and not (f.way and f.way[0].has("in")) else 1.)

func v(a: Array) -> Vector3: return Vector3(a[0],a[1],a[2])
func seen_from(p: Vector3,row: int) -> Vector3:
	var a := TAU*row/16.
	return Vector3(p.x*cos(a)+p.z*sin(a),p.y,-p.x*sin(a)+p.z*cos(a))

# ---- 우산. 모양은 Brolly.gd 것을 모두가 나누어 쓰고 빛깔만 사람마다 다르다
func umbrella(f: Folk) -> void:
	var on := f.shade and wet and f.fold<22.5 and f.node.visible
	if not on or f.um.is_empty():
		if f.brolly: f.brolly[0].visible = false
		return
	if f.brolly.is_empty():
		f.brolly = BROLLY.make(town,String(f.get_meta("um")),1.6)
		add_child(f.brolly[0])
	f.brolly[0].visible = true
	var wind := Callable()
	if town.has_meta("wind"): wind = func(k: float) -> Basis: return town.get_meta("wind").lean(clock,k)
	BROLLY.stand(f.brolly,Vector3(f.at.x,f.y,f.at.y),f.heading,f.grip,f.up,f.um,wind,f.size_)
