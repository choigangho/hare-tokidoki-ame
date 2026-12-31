extends Node3D
## 드나드는 가게 한 칸. 방은 앞면 바로 뒤에 진짜로 서 있고, 평소에는 그림 한 장 두께로 눌려 있다.
## 다가가면 미닫이가 열리고, 걸어 들어간 만큼 눌린 그림이 뒤로 물러나며 물건을 제자리에 하나씩 남긴다.
## 화면을 가리거나 자리를 옮기지 않는다. 자기만의 모양을 가진 가게는 shops/ 에 파일을 따로 두고 이것을 잇는다.
## 이 노드의 +z 가 거리 쪽, -z 가 안쪽이다.
const LAYER := 8
const STREET := 3
var town: Control
var trade := ""
var wide := 4.125      # 트인 너비
var high := 2.56
var deep := 5.
var tall := 2.75
var leaf := 1.03
var side := 1.         # 안쪽이 세계 z 의 어느 쪽인가
var gap := 0.          # 문이 열린 정도
var spread := 0.       # 방이 펼쳐진 정도(0~1)
var wanted := false
var skins: Array[GeometryInstance3D] = []
var movers: Array[Node3D] = []
var panes: Array[GeometryInstance3D] = []
var cloths: Array[Node3D] = []
var swing: Array[Node3D] = []
var spill: SpotLight3D
var greeter: MeshInstance3D
var said := -1.
var own := false       # 자기 파일(shops/)로 지은 가게인가
var stride := 2.75     # 그림이 다 펼쳐질 때까지 걷는 거리(m)
var hold := -1.        # 영상에서 문을 억지로 여닫을 때(-1이면 스스로)
var near := false
var still := false     # 방을 접지 않고, 김과 역광이 걷히며 드러나는 가게인가
var far_glow: MeshInstance3D

var light := "ffd8a0"  # 문간에서 거리로 쏟아지는 빛의 색

# 자기 땅(LOT)을 가진 가게가 스스로 서는 곳. Street.gd 가 부른다. at 은 땅 앞면의 가운데.
# DOOR 는 앞면 그림에서 문 자리 [왼쪽, 위, 너비, 높이, 방 깊이](m), FRONT 는 앞면 그림, LIGHT 는 문간 빛의 색이다.
# 문을 여러 층에 두거나 이 틀이 안 맞는 가게는 통째로 다시 쓴다(shops/Uta.gd).
func open_up(town_in: Control,at: Vector3) -> void:
	var c: Dictionary = (get_script() as GDScript).get_script_constant_map()
	own = true
	light = c.get("LIGHT",light)
	var h: Array = c.DOOR
	var size_in: Vector2 = town_in.extent(c.FRONT)
	var x0: float = c.LOT[0]
	town_in.front(c.FRONT,x0,size_in.y,at.z,c.LOT[2])
	setup(town_in,String(get_script().resource_path.get_file().get_basename()).to_lower(),x0+(h[0]+h[2]*.5 if c.LOT[2]<0 else size_in.x-h[0]-h[2]*.5),at.z,float(c.LOT[2]),Vector2(h[2],h[3]),h[4])

# 골목이나 이웃집 지붕 너머로 보이는 옆벽, 뒷벽, 지붕은 Hull.gd 가 두른다
var clad_ := false
func _enter_tree() -> void:
	if not clad_:
		clad_ = true
		clad.call_deferred()

func clad() -> void:
	load("res://pixel/Hull.gd").new().build(self,String((get_script() as GDScript).resource_path.get_file().get_basename()))
	# 소리를 맡기는 가게(noises)는 거리의 귀(Ears.gd)에 이름을 올린다
	var ears: Node3D = load("res://pixel/Ears.gd").of(town)
	if ears and has_method("noises"):
		call("noises",ears)

func setup(owner_in: Control,trade_in: String,x: float,front: float,side_in: float,hole: Vector2,room_deep := 5.) -> void:
	town = owner_in
	trade = trade_in
	if trade in town.trades:
		light = town.trades[trade].light
	side = side_in
	wide = hole.x
	high = hole.y
	deep = room_deep
	position = Vector3(x,0,front)
	rotation.y = PI if side>0. else 0.
	name = "%s_%d"%[trade,int(x*10.)]
	town.street.add_child(self)
	var kept: Dictionary = town.bins
	town.bins = {}
	town.stage = self
	town.lamp_layers = LAYER
	leaf = wide*.5/ceilf(wide*.5/1.06)
	var before := get_child_count()
	build()
	town.pack()
	for node in get_children().slice(before):
		if node is GeometryInstance3D:
			node.layers = LAYER
			node.extra_cull_margin = 6.
			skins.append(node)
	doorway()
	outside()
	# 멀리서는 방을 세우지 않고 불 켜진 문간만 남긴다.
	var haze := StandardMaterial3D.new()
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.albedo_color = Color(light).darkened(.62)
	far_glow = MeshInstance3D.new()
	far_glow.mesh = QuadMesh.new()
	far_glow.mesh.size = Vector2(wide,high)
	far_glow.material_override = haze
	far_glow.position = Vector3(x,high*.5,front+side*.1)
	far_glow.rotation.y = rotation.y
	town.street.add_child(far_glow)
	spill = SpotLight3D.new()
	spill.position = Vector3(0,2.3,-2.1)
	spill.rotation = Vector3(-.42,PI,0)
	spill.spot_range = 9.5
	spill.spot_angle = 52.
	spill.spot_attenuation = .8
	spill.light_color = Color(light)
	spill.light_cull_mask = STREET
	spill.shadow_enabled = own
	spill.shadow_bias = .05
	spill.light_volumetric_fog_energy = 1.4
	add_child(spill)
	town.stage = town.street
	town.lamp_layers = 0
	town.bins = kept
	settle()

func is_open() -> bool: return gap>.72

# 방 안에서 갈 수 있는 자리(가게 기준 좌표)
func allows(p: Vector3) -> bool:
	if p.z>-.35:
		return absf(p.x)<leaf*(ease_door(gap))-.26
	return p.z>-piston()+.45 and inside(p)

# 이 자리를 이 가게가 맡는가
func covers(p: Vector3) -> bool:
	return near and p.z<.5 and p.z>-deep and absf(p.x)<wide*.5+.3 and p.y<3.

# 서 있는 바닥의 높이
func stand(_p: Vector3) -> float: return 0.

func inside(p: Vector3) -> bool:
	return absf(p.x)<wide*.5-.35 and p.z>(-1.38 if town.trades.get(trade,{}).get("style","")=="bar" else -1.75)

# 가게마다 다시 쓰는 자리: 방 짓기, 앞으로 나온 건물, 가게만의 움직임
func build() -> void: common()
func outside() -> void: pass
func live(_delta: float,_at: Vector3) -> void: pass

func ease_door(t: float) -> float:
	# 뻑뻑하게 버티다가 드르륵 밀리고 끝에서 살짝 되튄다.
	var a := smoothstep(0.,.16,t)*.035
	var b := smoothstep(.16,.92,t)
	return clampf(a+b*.965-.018*sin(clampf((t-.9)/.1,0.,1.)*PI),0.,1.)

func piston() -> float:
	return deep+1.1 if still else (deep+1.1)*pow(spread,1.6)

func tick(delta: float,at: Vector3) -> void:
	var p := to_local(at)
	near = town.in_sight(p)
	if visible!=near or far_glow.visible==near:
		visible = near
		far_glow.visible = not near
	if not near:
		return
	if hold>=0.:
		wanted = hold>.5
	elif wanted:
		wanted = (absf(p.x)<wide*.5+.5 or p.z<0.) and p.z<3. and p.z>-deep
	else:
		wanted = p.y<3. and absf(p.x)<leaf+.35 and p.z<2.6 and p.z>-deep
	# 문은 스스로 열리지만, 그림은 내가 걸어 들어간 만큼만 깊어진다. 멈추면 멈추고 물러나면 다시 납작해진다.
	gap = move_toward(gap,1. if wanted or spread>.04 else 0.,delta/(.95 if wanted else 1.2))
	var step := clampf((1.45-p.z)/stride,0.,1.) if wanted and gap>.45 else 0.
	if still:       # 문이 열리는 만큼 김이 빠지고, 다가선 만큼 눈이 익는다. 눈은 조금 늦게 따라온다.
		step = clampf((2.7-p.z)/stride,0.,1.)*ease_door(gap) if wanted else 0.
	spread = lerpf(spread,step,1.-exp(-delta*(2.6 if still else 7.)))
	if absf(spread-step)<.0005:
		spread = step
	settle()
	for node in cloths:
		var half := leaf*ease_door(gap)
		node.move(delta,p,Vector2(-half,half))
	for i in swing.size():
		swing[i].rotation.z = .035*sin(town.clock*1.3+i*1.9)+.05*sin(town.clock*3.7+i)*gap*(1.-spread)
	if greeter:
		if said<0. and spread>.72:
			said = town.clock
		elif said>=0. and spread<.02:
			said = -1.
	live(delta,at)

func settle() -> void:
	var fold := Vector4(global_position.z+side*.12,side,piston(),0.)
	if still:
		fold.z = lerpf(.85,.012,smoothstep(0.,1.,pow(spread,.8)))
	if has_meta("clear"): fold.z = minf(fold.z,get_meta("clear"))      # 영상(Reel.gd): 문간의 김을 걷어 안이 보이게
	for node in skins:
		fold.w = -1. if still else node.get_meta("hop",0.)
		node.set_instance_shader_parameter("fold",fold)
	var e := ease_door(gap)
	for node in movers:
		node.position.x = node.get_meta("home")+node.get_meta("way")*leaf*.965*e
		node.position.y = .006*sin(gap*60.)*(1. if gap>.02 and gap<.98 else 0.)
	for node in panes:
		node.set_instance_shader_parameter("mist",lerpf(1.,.45,spread))
	spill.light_energy = lerpf(1.1,3.6,e)

func thing(title: String,at: Vector3,hop := .05,pin := false) -> MeshInstance3D:
	var node: MeshInstance3D = town.loose(title,at,not pin)
	node.set_meta("hop",hop)
	return node

func one(node: MeshInstance3D,hop: float) -> MeshInstance3D:
	node.set_meta("hop",hop)
	return node

# 사람 머리 위에 뜨는 대사 한 줄. utter() 로 말하게 한다.
func voice(line: String,at: Vector3) -> MeshInstance3D:
	var im: Image = town.picture("say_"+line)
	var s := Vector2(im.get_size())*.0047
	im.generate_mipmaps()
	var quad := QuadMesh.new()
	quad.size = s
	quad.center_offset = Vector3(s.x*.5-.06,s.y*.5,0)
	var node := MeshInstance3D.new()
	node.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/say.gdshader")
	mat.set_shader_parameter("art",ImageTexture.create_from_image(im))
	mat.set_shader_parameter("dots",Vector2(im.get_size()))
	var l: Array = town.note("say")[line]
	mat.set_shader_parameter("line",Vector3(l[0],l[1],l[2]))
	mat.render_priority = 5
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	node.visible = false
	add_child(node)
	town.boards.append(node)
	return node

func utter(node: MeshInstance3D,since: float,stay: float) -> void:
	if "--reel" in OS.get_cmdline_user_args(): return      # 홍보 컷에는 말풍선을 띄우지 않는다
	node.visible = since>=0. and since<stay+.5
	if node.visible:
		node.set_instance_shader_parameter("when",Vector2(since,stay))

# 앞뒤로 두께가 있는 물건 하나를 따로 세운다(제자리를 잡을 때 저마다 튄다).
func box(title: String,flank: String,at: Vector3,thick: float,turned := 0.,hop := .03,size_in := Vector2.ZERO) -> Node3D:
	var kept: Dictionary = town.bins
	town.bins = {}
	town.crate(title,flank,at,thick,turned,false,size_in)
	var before := get_child_count()
	town.pack()
	for node in get_children().slice(before):
		node.set_meta("hop",hop)
	town.bins = kept
	return get_child(before)

# 벽·바닥·천장. 안쪽으로 잘게 나누어 그림이 물러나는 자리에서만 접힌다.
func shell(back: String,left: String,right: String,ground: String,over: String,w: float) -> void:
	var n := int(deep/.07)
	var h := w*.5
	var bs: Vector2 = town.extent(back)
	town.face(back,Vector3(-h,tall,-deep),Vector3.RIGHT,Vector3.DOWN,Vector2(w,tall),Vector2((bs.x-w)*.5,bs.y-tall))
	town.face(left,Vector3(-h,tall,0),Vector3.FORWARD,Vector3.DOWN,Vector2(deep,tall),Vector2(0,town.extent(left).y-tall),null,Vector2i(n,1))
	town.face(right,Vector3(h,tall,-deep),Vector3.BACK,Vector3.DOWN,Vector2(deep,tall),Vector2(0,town.extent(right).y-tall),null,Vector2i(n,1))
	town.face(ground,Vector3(-h,.02,-deep),Vector3.RIGHT,Vector3.BACK,Vector2(w,deep),Vector2.ZERO,null,Vector2i(1,n))
	town.face(over,Vector3(-h,tall,-deep),Vector3.RIGHT,Vector3.BACK,Vector2(w,deep),Vector2.ZERO,null,Vector2i(1,n))

func steam(at: Vector3,size_in: Vector2,thick: float,seed_in: float,tint := "ffe6c2") -> void:
	var quad := QuadMesh.new()
	quad.size = size_in
	var node := MeshInstance3D.new()
	node.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/steam.gdshader")
	mat.set_shader_parameter("size",size_in)
	mat.set_shader_parameter("thick",thick)
	mat.set_shader_parameter("seed",seed_in)
	mat.set_shader_parameter("tint",Color(tint))
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at+Vector3(0,size_in.y*.5,0)
	add_child(node)
	town.boards.append(node)

func hang(at: Vector3,tint: String,energy: float,reach: float,shadow := false) -> void:
	# 끈 끝에 매달려 조금씩 흔들리는 등
	var pivot := Node3D.new()
	pivot.position = Vector3(at.x,tall,at.z)
	add_child(pivot)
	swing.append(pivot)
	town.stage = pivot
	var drop := tall-at.y
	var kept: Dictionary = town.bins
	town.bins = {}
	town.crate("metal","metal",Vector3(0,-drop+.3,0),.014,0.,false,Vector2(.014,drop-.3))
	town.pack()
	town.bins = kept
	town.loose("rm_lamp",Vector3(0,-drop,0))
	town.lamp(Vector3(0,-drop-.1,.03),tint,energy,reach,shadow)
	town.stage = self
	for node in pivot.get_children():
		if node is GeometryInstance3D:
			node.layers = LAYER
			node.extra_cull_margin = 6.
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			skins.append(node)

func person(clip: String,at: Vector3,heading: float,start: float) -> MeshInstance3D:
	var node: MeshInstance3D = town.actor(clip,at,heading,start)
	return node

# 문짝, 유리, 천
func doorway() -> void:
	var n := int(roundf(wide/leaf))
	var door_high := 2.
	for i in n:
		var moving := i==n/2-1 or i==n/2
		var root := Node3D.new()
		var home := -wide*.5+leaf*i
		root.position = Vector3(home,0,-.035 if moving else -.085)
		add_child(root)
		town.stage = root
		var kept: Dictionary = town.bins
		town.bins = {}
		var title := "rm_door%s%d"%["" if moving else "_in",0 if i<n/2 else 1]
		var s := Vector2(leaf+.03,door_high)
		town.face(title,Vector3(0,door_high,.0),Vector3.RIGHT,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
		town.face("rm_door_in%d"%(1 if i<n/2 else 0),Vector3(s.x,door_high,-.035),Vector3.LEFT,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
		for x: float in [0.,s.x]:
			town.face("rm_beam",Vector3(x,door_high,0),Vector3.FORWARD,Vector3.DOWN,Vector2(.035,door_high))
		town.pack()
		for node in root.get_children():
			node.layers = 4|LAYER
		town.bins = kept
		var glass := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(s.x*.83,1.32)
		glass.mesh = quad
		var mat := ShaderMaterial.new()
		mat.shader = load("res://pixel/pane.gdshader")
		mat.set_shader_parameter("size",quad.size)
		mat.set_shader_parameter("tint",Color(light))
		glass.material_override = mat
		glass.position = Vector3(s.x*.5,door_high-.75,-.017)
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(glass)
		glass.set_instance_shader_parameter("shift",float(i)*.37+position.x)
		panes.append(glass)
		if moving:
			root.set_meta("home",home)
			root.set_meta("way",-1. if i<n/2 else 1.)
			movers.append(root)
	town.stage = self
	curtains()

func curtains() -> void: pass

# 문에 거는 천. w·h 는 천의 크기(m), top 은 봉의 높이, parts 는 갈라진 폭 수. 그림은 cloth.py 의 noren() 으로 찍는다.
func curtain(title: String,w: float,h: float,top: float,parts: int) -> Node3D:
	var node: Node3D = load("res://pixel/Noren.gd").new()
	add_child(node)
	node.hang(town,title,Vector2(w,h),top+.018,parts,4|LAYER)
	cloths.append(node)
	var kept: Dictionary = town.bins
	var before: Node3D = town.stage
	town.bins = {}
	town.stage = node
	town.crate("rm_beam","rm_beam",Vector3(0,top-.012,.072),.026,0.,false,Vector2(w+.2,.026))
	town.pack()
	town.stage = before
	town.bins = kept
	return node

# 천을 지날 때 고개를 숙이는 정도(0~1)
func nod(p: Vector3) -> float:
	var most := 0.
	for node in cloths:
		most = maxf(most,node.nod(p))
	return most

# 라멘집 말고 다른 가게들: 업종 자료 한 줄로 벽과 진열대, 사람을 놓는다.
func common() -> void:
	var info: Dictionary = town.trades[trade]
	var t := "in_"+trade
	var w := wide+.22
	var h := w*.5
	tall = 2.95
	shell(t+"_back",t+"_left",t+"_right","in_floor_"+info.floor,"in_ceil",w)
	for z: float in [-1.,-2.5,-4.]:
		box("rm_beam","rm_beam",Vector3(0,tall-.18,z),.14,0.,0.,Vector2(w,.18))
	var start := fposmod(position.x*.37,1.)
	match info.style:
		"bar":
			var cw := w-.75
			var cx := -h+cw*.5
			table(t,Vector3(cx,0,-2.45),cw,.6,0.,[0,1],[-.1,.14])
			person("clerk_idle",Vector3(cx+.1,0,-3.35),0.,start)
			table(t,Vector3(cx,0,-deep+.3),cw,.5,0.,[2],[0.])
			for k in 2:
				box("in_pot","rm_steel",Vector3(cx-.7+k*.8,.94,-deep+.34),.42,0.,.04)
				steam(Vector3(cx-.7+k*.8,1.7,-deep+.6),Vector2(.8,1.1),.4,k+start)
			var seats := int((cw-.3)/.78)
			var sitting := ["suit_eat","girl_eat","student_talk","worker_drink","grandpa_sit"]
			for k in seats:
				var x := -h+.5+k*.78
				thing("rm_stool",Vector3(x,0,-1.86),.05)
				if (k+int(absf(position.x)))%3!=1:
					person(sitting[(k+int(absf(position.x)*3.))%5],Vector3(x,.19,-1.88),PI,fposmod(k*.31+start,1.))
		"game":
			var n := int(w/.78)
			for k in n:
				box("in_cab%d"%(k%4),"in_cab%d_side"%(k%4),Vector3(-h+.45+k*.78,0,-deep+.45),.75,0.,.02)
			for k in 3:
				box("in_cab%d"%((k+1)%4),"in_cab%d_side"%((k+1)%4),Vector3(-h+.42,0,-3.6+k*.8),.75,PI*.5,.02)
				box("in_cab%d"%((k+2)%4),"in_cab%d_side"%((k+2)%4),Vector3(h-.42,0,-3.6+k*.8),.75,-PI*.5,.02)
			person("student_read",Vector3(-.5,0,-3.6),PI,start)
			person("girl_browse",Vector3(.7,0,-3.7),PI,start+.3)
		"barber":
			for k in 3:
				thing("in_chair",Vector3(-h+.8+k*1.35,0,-3.1),.03)
			person("grandpa_sit",Vector3(-h+2.15,.12,-3.05),0.,start)
			person("clerk_idle",Vector3(-h+2.7,0,-3.5),-.9,start)
			table(t,Vector3(0,0,-deep+.25),w-.5,.45,0.,[0,1],[0.])
		"locker":
			table(t,Vector3(-.3,0,-2.9),2.2,.6,0.,[0],[0.])
			person("suit_idle",Vector3(1.2,0,-3.7),PI,start)
			person("aunt_browse",Vector3(-1.4,0,-3.9),PI,start)
			box("vending","vending_side",Vector3(h-.5,0,-1.7),.7,-PI*.5,.03)
		_:
			var left := minf(2.2,w*.42)
			table(t,Vector3(-h*.36,0,-2.75),left,.95,0.,[0,1,2],[-.3,0.,.3])
			var cw := minf(1.9,w*.36)
			table(t,Vector3(h-cw*.5-.1,0,-3.7),cw,.5,0.,[1],[.05])
			person("clerk_idle",Vector3(h-cw*.5-.1,0,-4.2),0.,start)
			table(t,Vector3(-h*.3,0,-deep+.28),w*.6,.45,0.,[1],[.05])
			var who: Array = ["girl_browse","coat_browse","aunt_browse","grandpa_read","student_read"]
			person(who[int(absf(position.x))%5],Vector3(-h*.36-.5,0,-2.),PI,start)
			if w>4.:
				person(who[(int(absf(position.x))+2)%5],Vector3(h*.2,0,-3.),PI*.5,start+.4)
			thing("plant0",Vector3(h-.35,0,-.5),.05)
	for k in 3:
		hang(Vector3((k-1)*w*.31,2.1,-2.5+.3*(k%2)),info.light,1.05,4.)
	town.lamp(Vector3(0,2.3,-3.9),info.light,.8,4.)
	town.lamp(Vector3(0,2.3,-.9),info.light,.6,3.6)
	# 문 위 창살
	town.face("rm_over",Vector3(-wide*.5,high,-.02),Vector3.RIGHT,Vector3.DOWN,Vector2(wide,high-2.),Vector2(0,.75-(high-2.)))

func table(t: String,at: Vector3,w: float,thick: float,turned: float,which: Array,depths: Array) -> void:
	box(t+"_desk","in_floor_plank",at,thick,turned,.0,Vector2(w,.9375))
	var b := Basis(Vector3.UP,turned)
	for i in depths.size():
		var x := -w*.5+.05
		var k := i
		while x<w*.5-.3:
			var s := Vector2(minf(2.375,w*.5-x),.9375)
			town.face("%s_row%d"%[t,which[k%which.size()]],at+b*Vector3(x,1.875,depths[i]),b.x,Vector3.DOWN,s)
			x += 2.375
			k += 1
