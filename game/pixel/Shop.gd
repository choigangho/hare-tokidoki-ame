extends Node3D
## 드나드는 가게 한 칸. 방은 앞면 바로 뒤에 진짜로 서 있고, 평소에는 그림 한 장 두께로 눌려 있다.
## 다가가면 미닫이가 열리고, 눌린 그림이 뒤로 물러나며 물건을 제자리에 하나씩 남긴다. 화면을 가리거나 자리를 옮기지 않는다.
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
var cloths: Array[GeometryInstance3D] = []
var swing: Array[Node3D] = []
var spill: SpotLight3D
var greeter: MeshInstance3D
var say: MeshInstance3D
var said := -1.
var hold := -1.        # 영상에서 문을 억지로 여닫을 때(-1이면 스스로)
var near := false
var far_glow: MeshInstance3D

func setup(owner_in: Control,trade_in: String,x: float,front: float,side_in: float,hole: Vector2,room_deep := 5.) -> void:
	town = owner_in
	trade = trade_in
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
	if trade=="ramen":
		ramen()
	else:
		common()
	town.pack()
	for node in get_children().slice(before):
		if node is GeometryInstance3D:
			node.layers = LAYER
			node.extra_cull_margin = 6.
			skins.append(node)
	doorway()
	# 멀리서는 방을 세우지 않고 불 켜진 문간만 남긴다.
	var haze := StandardMaterial3D.new()
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.albedo_color = Color(town.trades[trade].light).darkened(.62)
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
	spill.light_color = Color(town.trades[trade].light)
	spill.light_cull_mask = STREET
	spill.shadow_enabled = trade=="ramen"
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
	var end := -1.38 if trade=="ramen" or town.trades[trade].style=="bar" else -1.75
	return absf(p.x)<wide*.5-(.35 if trade!="ramen" else .3) and p.z>maxf(end,-piston()+.45)

func ease_door(t: float) -> float:
	# 뻑뻑하게 버티다가 드르륵 밀리고 끝에서 살짝 되튄다.
	var a := smoothstep(0.,.16,t)*.035
	var b := smoothstep(.16,.92,t)
	return clampf(a+b*.965-.018*sin(clampf((t-.9)/.1,0.,1.)*PI),0.,1.)

func piston() -> float:
	var t := spread
	return (deep+1.1)*(t*t*(3.-2.*t))

func tick(delta: float,at: Vector3) -> void:
	var p := to_local(at)
	near = absf(p.x)<24. and p.z<14.
	if visible!=near or far_glow.visible==near:
		visible = near
		far_glow.visible = not near
	if not near:
		return
	if hold>=0.:
		wanted = hold>.5
	elif wanted:
		wanted = absf(p.x)<wide*.5+1.2 and p.z<3. and p.z>-deep
	else:
		wanted = absf(p.x)<leaf+.35 and p.z<2.2 and p.z>-deep
	# 문이 먼저 열리고 방이 따라 펼쳐진다. 닫힐 때는 방이 먼저 눌리고 문이 닫힌다.
	gap = move_toward(gap,1. if wanted or spread>.45 else 0.,delta/(.95 if wanted else 1.2))
	spread = move_toward(spread,1. if wanted and gap>.5 else 0.,delta/(3.2 if wanted else 1.5))
	settle()
	for i in cloths.size():
		var w := exp(-pow(maxf(0.,absf(p.z-.05)-.12)*1.9,2.))
		var from: float = cloths[i].get_meta("was",0.)
		w = lerpf(from,w,clampf(delta*7.,0.,1.))
		cloths[i].set_meta("was",w)
		cloths[i].set_instance_shader_parameter("push",Vector4(at.x,0,side*clampf(-p.z*4.+.6,-1.,1.),w))
	for i in swing.size():
		swing[i].rotation.z = .035*sin(town.clock*1.3+i*1.9)+.05*sin(town.clock*3.7+i)*gap*(1.-spread)
	if greeter:
		if said<0. and spread>.55:
			said = town.clock
		elif said>=0. and spread<.05:
			said = -1.
		var since: float = town.clock-said
		say.visible = said>=0. and since>.25 and since<2.6
		say.scale = Vector3.ONE*clampf((since-.25)*7.,.01,1.)
		town.play(greeter,"mate_bow" if said>=0. and since<1.6 else "mate_wipe",since if said>=0. and since<1.6 else -1.)

func settle() -> void:
	var fold := Vector4(global_position.z+side*.12,side,piston(),0.)
	for node in skins:
		fold.w = node.get_meta("hop",0.)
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

func ramen() -> void:
	var w := 4.66
	shell("rm_back","rm_left","rm_right","rm_floor","rm_ceil",w)
	for z: float in [-.9,-2.,-3.1,-4.2]:
		box("rm_beam","rm_beam",Vector3(0,tall-.17,z),.12,0.,0.,Vector2(w,.17))
	# 카운터와 그 위
	var cw := 3.8
	var cx := -w*.5+cw*.5
	town.face("rm_counter",Vector3(cx-cw*.5,1.,-2.15),Vector3.RIGHT,Vector3.DOWN,Vector2(cw,1.))
	town.face("rm_countertop",Vector3(cx-cw*.5,1.,-2.77),Vector3.RIGHT,Vector3.BACK,Vector2(cw,.62),Vector2.ZERO,null,Vector2i(1,9))
	town.face("rm_ledge",Vector3(cx-cw*.5,1.25,-2.77),Vector3.RIGHT,Vector3.DOWN,Vector2(cw,.25))
	town.face("rm_ledge",Vector3(cx-cw*.5,1.25,-3.),Vector3.RIGHT,Vector3.BACK,Vector2(cw,.23),Vector2.ZERO,null,Vector2i(1,4))
	town.face("rm_counter",Vector3(cx+cw*.5,1.,-2.15),Vector3.FORWARD,Vector3.DOWN,Vector2(.85,1.),Vector2.ZERO,null,Vector2i(12,1))
	for k: Array in [["rm_set",-1.55,-2.6],["rm_set",.16,-2.6],["rm_set",1.02,-2.62],["rm_pitcher",-.72,-2.58],["rm_glass",-2.02,-2.42],["rm_glass",-.98,-2.36],["rm_glass",.78,-2.34],["rm_glass",1.44,-2.4],["rm_beer",-1.36,-2.5]]:
		thing(k[0],Vector3(k[1],1.,k[2]),.06)
	thing("rm_bowl",Vector3(-1.86,1.25,-2.88),.07)
	thing("rm_bowl",Vector3(1.42,1.25,-2.9),.07)
	steam(Vector3(-1.86,1.36,-2.86),Vector2(.4,.5),.45,3.)
	steam(Vector3(1.42,1.36,-2.88),Vector2(.4,.5),.45,5.)
	for x: float in [-1.92,-1.12,-.32,.5,1.24]:
		thing("rm_stool",Vector3(x,0,-1.78),.05)
	person("grandpa_sit",Vector3(-1.92,.19,-1.8),PI,.0)
	person("worker_drink",Vector3(-1.12,.19,-1.8),PI-.05,.3)
	person("girl_eat",Vector3(.5,.19,-1.8),PI+.12,.5)
	person("suit_eat",Vector3(1.24,.19,-1.8),PI-.08,.1)
	# 부엌
	box("rm_stove","rm_steel",Vector3(-.62,0,-3.42),.5,0.,0.,Vector2(1.25,.875))
	for k in 2:
		var at := Vector3(-.88+k*.55,.875,-3.42)
		box("in_pot","rm_steel",at,.42,0.,.04,Vector2(.44,.30))
		var quad := PlaneMesh.new()
		quad.size = Vector2(.4,.4)
		var pool := MeshInstance3D.new()
		pool.mesh = quad
		pool.material_override = ShaderMaterial.new()
		pool.material_override.shader = load("res://pixel/boil.gdshader")
		pool.position = at+Vector3(0,.31,0)
		add_child(pool)
		steam(at+Vector3(0,.3,.05),Vector2(.95,1.35),.62,k*2.+1.)
	person("chef_toss",Vector3(-.5,.14,-3.86),.06,.0)
	greeter = person("mate_wipe",Vector3(.92,.0,-3.5),-.1,.4)
	say = thing("rm_say",Vector3(.92,1.63,-2.45),0.)
	box("rm_fridge","rm_ticket_side",Vector3(-1.92,0,-deep+.42),.6,0.,.0)
	# 부엌 앞에 내린 판자와 나무패
	box("rm_header","rm_beam",Vector3(0,2.02,-2.98),.05,0.,.0,Vector2(w,.73))
	for i in 13:
		var tag := thing("rm_tag%d"%i,Vector3(-2.02+i*.336,2.05,-2.93),.05,true)
		tag.rotation.z = .03*sin(i*2.7)
	# 들머리: 식권 기계, 우산통, 텔레비전
	box("rm_ticket","rm_ticket_side",Vector3(2.0,0,-1.75),.5,-.0,.03)
	thing("rm_umbrellas",Vector3(-2.02,0,-.42),.05)
	thing("plant0",Vector3(2.0,0,-.5),.05)
	box("rm_beam","rm_beam",Vector3(1.98,2.0,-2.45),.4,0.,.0,Vector2(.72,.04))
	var tv := thing("rm_tv0",Vector3(1.98,2.04,-2.3),.04,true)
	tv.rotation.y = -.3
	var reel: Array = []
	for i in 8:
		reel.append("rm_tv%d"%i)
	for i in 5:
		reel.append("rm_tv7" if i%2 else "rm_tv0")
	town.frames[tv] = [reel,6.]
	town.lamp(Vector3(1.9,2.15,-1.95),"8fd0a0",.35,2.)
	for k in 3:
		hang(Vector3(-1.5+k*1.32,1.98,-2.15),"ffc98c",1.05,3.7,k==1)
	town.lamp(Vector3(-.6,2.35,-3.9),"ffe2b0",1.25,3.6)
	town.lamp(Vector3(1.1,2.3,-3.7),"ffd29a",.8,3.)
	town.lamp(Vector3(0,2.3,-.8),"ffbd84",.7,3.6)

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
		mat.set_shader_parameter("tint",Color(town.trades[trade].light))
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
	if trade=="ramen":
		curtain("rm_noren",2.375,.5625,2.24,4)

func curtain(title: String,w: float,h: float,top: float,parts: int) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in parts:
		var a := w/parts
		town.face(title,Vector3(-w*.5+a*i,top,.07),Vector3.RIGHT,Vector3.DOWN,Vector2(a,h),Vector2(a*i,0),tool,Vector2i(5,7))
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	var mat: ShaderMaterial = town.skin(title).duplicate()
	town.extra.append(mat)
	mat.set_shader_parameter("strips",float(parts))
	node.material_override = mat
	node.layers = 4|LAYER
	node.extra_cull_margin = 1.
	add_child(node)
	cloths.append(node)
	var kept: Dictionary = town.bins
	town.bins = {}
	town.crate("rm_beam","rm_beam",Vector3(0,top-.02,.07),.03,0.,false,Vector2(w+.2,.035))
	town.pack()
	town.bins = kept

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
