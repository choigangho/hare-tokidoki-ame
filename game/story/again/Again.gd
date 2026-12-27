class_name HareAgain extends HareTrek
## 휴가 둘째 날, 혼자 다시 찾은 산. 덮은 자리를 확인하고, 낙엽 비탈을 미끄러져 내려가 흙에 묻힌 집을 한 채 더 본다.
## 창을 차고 들어가 둘러보는 사이 아내의 전화가 온다. 켜기: Godot --path game res://story/again/Again.tscn
const TOP := 14.
const GRID := .8
const WIDE := 20.
## 묻힌 집이 앉은 자리(위에서 본 네모)와 그 바닥 높이
const HOUSE := Rect2(-3.2,-49.6,6.4,8.8)
const FLOOR := -.3
const FRONT := -40.8
const GRAVE := Vector3(-1.2,TOP+.2,2.4)
var rough := FastNoiseLite.new()
var heaps: Array[HareRough] = []
var cleared := 0
var sash: HareRough
var kicks := 0
var seen_things := 0
var inside_for := 0.
var ringing := false
var ring_next := 0.
var card: Control
var sun: DirectionalLight3D
var indoors := 0.

func ground(x: float,z: float) -> float:
	var h := TOP+(z+6.)*.03
	if z<-6.:
		h = lerpf(TOP,0.,clampf((-6.-z)/20.,0.,1.))
	var w := lerpf(7.,2.7,smoothstep(-2.,-8.,z))
	w = lerpf(w,6.,smoothstep(-24.,-29.,z))
	var middle := sin(z*.23)*1.6*smoothstep(-5.,-10.,z)*(1.-smoothstep(-22.,-28.,z))
	h += clampf(absf(x-middle)-w,0.,9.)*1.6
	h += clampf(z-11.,0.,6.)*1.7
	h += clampf(FRONT-.1-z,0.,12.)*1.7+(2.7 if z<FRONT-.1 else 0.)
	return h+rough.get_noise_2d(x,z)*.22

func build() -> void:
	rough.frequency = .16
	rough.seed = 4
	air.background_color = Color(.52,.55,.54)
	air.fog_light_color = Color(.52,.55,.54)
	air.fog_density = .034
	air.ambient_light_color = Color(.62,.66,.68)
	air.ambient_light_energy = .75
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58,28,0)
	sun.light_color = Color(.96,.94,.86)
	sun.light_energy = .75
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 32.
	add_child(sun)
	land()
	woods()
	house()
	dressing()
	# 덮어 둔 자리. 흙빛이 조금 다르고 기와 조각이 비어져 나와 있다.
	hump(form,GRAVE-Vector3(0,.1,0),1.35,.42,"clay")
	for i in range(5):
		var at := GRAVE+Vector3(cos(i*2.1)*.8,.17,sin(i*2.1)*.6)
		form.slab("tile",Transform3D(Basis.from_euler(Vector3(.2,i*1.3,.15)),at),Vector3(.27,.025,.2),false)

func land() -> void:
	var n := int(WIDE*2./GRID)
	for k in range(int(66./GRID)):
		for i in range(n):
			var x := -WIDE+i*GRID
			var z := -52.+k*GRID
			if HOUSE.grow(-.2).has_point(Vector2(x+GRID*.5,z+GRID*.5)):
				continue
			var p := func(u: float,v: float) -> Vector3: return Vector3(u,ground(u,v),v)
			var steep := z<-6.5 and z>-27.
			form.quad("leaves" if steep or rough.get_noise_2d(x*2.+70.,z*2.)>.16 else ("grass" if rough.get_noise_2d(x*1.6,z*1.6+40.)>-.12 else "soil"),p.call(x,z),p.call(x+GRID,z),p.call(x+GRID,z+GRID),p.call(x,z+GRID))

func hump(into: HareForm,at: Vector3,r: float,tall: float,kind: String,solid := true) -> void:
	var p := func(a: int,t: int) -> Vector3:
		var turn := (a%9)*TAU/9.
		var far: float = [r,r*.66,0.][t]*(1.+.16*sin(a%9*2.3+at.x*3.))
		return at+Vector3(cos(turn)*far,[-.05,tall*.68,tall][t],sin(turn)*far)
	for k in range(9):
		for t in range(2):
			into.quad(kind,p.call(k,t),p.call(k+1,t),p.call(k+1,t+1),p.call(k,t+1),solid)

func woods() -> void:
	var spots: Array[Vector3] = []
	for tried in range(900):
		if spots.size()>=95:
			break
		var x := dice.randf_range(-15.,15.)
		var z := dice.randf_range(-44.,14.)
		var middle := sin(z*.23)*1.6*smoothstep(-5.,-10.,z)*(1.-smoothstep(-22.,-28.,z))
		if absf(x-middle)<(2.3 if z<-3. and z>-28. else 3.2) and dice.randf()<.86 or Vector2(x-GRAVE.x,z-GRAVE.z).length()<2.6 or absf(x)<4.4 and z<-32. or absf(x-middle)<1.5 and z<-3. or Vector2(x-3.,z-8.5).length()<2.:
			continue
		if spots.any(func(q: Vector3) -> bool: return Vector2(q.x-x,q.z-z).length()<1.5):
			continue
		spots.append(Vector3(x,ground(x,z),z))
	for at in spots:
		var r := dice.randf_range(.11,.24)
		var tall := dice.randf_range(8.,12.)
		var lean := Vector3(dice.randf_range(-.4,.4),0,dice.randf_range(-.4,.4))
		form.root("bark",PackedVector3Array([at-Vector3.UP*.3,at+Vector3.UP*.5,at+lean+Vector3.UP*tall]),PackedFloat32Array([r*1.6,r,r*.35]))
		for k in range(3):
			var y := lerpf(tall*.42,tall*1.04,k/2.4)
			var far := lerpf(2.1,.9,k/2.)
			for a in range(6):
				var one := at+lean*y/tall+Vector3(cos(a*TAU/6.)*far,y-.9,sin(a*TAU/6.)*far)
				var two := at+lean*y/tall+Vector3(cos((a+1)*TAU/6.)*far,y-.9,sin((a+1)*TAU/6.)*far)
				var tip := at+lean*y/tall+Vector3.UP*(y+.9)
				form.quad("grass",one,two,tip,tip,false)
				form.quad("grass",two,one,at+lean*y/tall+Vector3.UP*(y-.5),at+lean*y/tall+Vector3.UP*(y-.5),false)
	tufts()

func tufts() -> void:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(6):
		var turn := i*TAU/6.
		var out := Vector3(cos(turn),0,sin(turn))
		var side := out.cross(Vector3.UP)*.035
		for p: Vector3 in [out*.04-side,out*.04+side,out*(.16+.05*(i%3))+Vector3.UP*(.28+.09*(i%2))]:
			made.set_normal(Vector3.UP)
			made.add_vertex(p)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = made.commit()
	many.instance_count = 2600
	for i in range(many.instance_count):
		var x := dice.randf_range(-11.,11.)
		var z := dice.randf_range(-40.4,13.)
		var at := Vector3(x,ground(x,z)-.02,z)
		if Vector2(x-GRAVE.x,z-GRAVE.z).length()<1.6 or z<-37.5 and absf(x)<3. or z<-6. and z>-29. and absf(x)<4. and i%5>0:
			at.y -= 3.
		many.set_instance_transform(i,Transform3D(Basis(Vector3.UP,dice.randf()*TAU).scaled(Vector3.ONE*dice.randf_range(.7,1.9)),at))
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(.30,.35,.17)
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.roughness = 1.
	shown.material_override = skin
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shown)

func house() -> void:
	var burrow := HareBurrow.new(form)
	burrow.dig(Vector2(-2.4,-45.2),Vector2(2.4,-41.2),HareBurrow.flat(FLOOR),2.3,["mat","wall","dark"])
	burrow.dig(Vector2(-1.6,-45.6),Vector2(-.8,-45.2),HareBurrow.flat(FLOOR),1.85,["wood","dark","dark"])
	burrow.dig(Vector2(-2.4,-48.4),Vector2(1.6,-45.6),HareBurrow.flat(FLOOR),2.3,["wood","wall","dark"])
	burrow.dig(Vector2(-.8,-41.2),Vector2(.8,-40.8),HareBurrow.flat(FLOOR+.5),1.2,["wood","wood","wood"])
	burrow.pass_through(Vector2(-.8,-40.8),Vector2(.8,-40.4))
	burrow.build()
	# 바깥에서 보이는 벽과 처마
	var z := FRONT+.02
	form.box("wall",Vector3(-3.2,-.6,z-.1),Vector3(-.8,2.6,z))
	form.box("wall",Vector3(.8,-.6,z-.1),Vector3(3.2,2.6,z))
	form.box("wall",Vector3(-.8,-.6,z-.1),Vector3(.8,FLOOR+.5,z))
	form.box("wall",Vector3(-.8,FLOOR+1.7,z-.1),Vector3(.8,2.6,z))
	for x: float in [-3.15,-.86,.86,3.15]:
		form.box("dark",Vector3(x-.06,-.6,z-.04),Vector3(x+.06,2.6,z+.04))
	form.slab("tile",Transform3D(Basis(Vector3.RIGHT,.42),Vector3(0,2.62,z+.05)),Vector3(7.4,.12,1.5))
	form.slab("tile",Transform3D(Basis(Vector3.RIGHT,.42),Vector3(-3.6,2.72,z+.05)),Vector3(.2,.16,1.6))
	form.box("dark",Vector3(-3.5,2.32,z),Vector3(3.5,2.42,z+.1))
	# 집을 덮은 산. 지붕 위와 양옆
	for i in range(8):
		var a := -4.+i
		form.quad("soil",Vector3(a,5.6,z-1.4),Vector3(a+1.,5.6,z-1.4),Vector3(a+1.,2.75+.1*sin(i+1.),z-.35),Vector3(a,2.75+.1*sin(i),z-.35))
	hump(form,Vector3(-4.5,-.2,z+.2),1.7,2.5,"soil")
	hump(form,Vector3(4.2,-.2,z+.1),2.1,3.3,"soil")
	hump(form,Vector3(2.4,-.2,z+.4),1.35,1.6,"soil")
	# 손으로 치울 흙. 위에서부터 차례로 무너뜨린다.
	for row: Array in [[Vector3(.9,-.2,z+.35),1.9,3.25],[Vector3(-1.3,-.2,z+.45),1.6,2.45],[Vector3(0.,-.2,z+.6),1.35,1.5]]:
		heaps.append(piece(row[0],func(into: HareRough) -> void: hump(into,Vector3.ZERO,row[1],row[2],"soil")))
	sash = piece(Vector3(0,FLOOR+.5,z-.06),func(into: HareRough) -> void:
		for x: float in [-.77,0.,.77]:
			into.box("dark",Vector3(x-.03,0,-.03),Vector3(x+.03,1.2,.03))
		for y: float in [.03,.6,1.17]:
			into.box("dark",Vector3(-.8,y-.03,-.03),Vector3(.8,y+.03,.03))
		into.box("black",Vector3(-.77,0,-.008),Vector3(.77,1.2,.008)))

func dressing() -> void:
	var y := FLOOR
	# 밥상
	form.box("wood",Vector3(-.5,y+.28,-43.6),Vector3(.7,y+.34,-42.7))
	for p: Vector2 in [Vector2(-.42,-43.5),Vector2(.62,-43.5),Vector2(-.42,-42.8),Vector2(.62,-42.8)]:
		form.box("wood",Vector3(p.x-.03,y,p.y-.03),Vector3(p.x+.03,y+.28,p.y+.03))
		form.box("white",Vector3(p.x*.7-.06,y+.34,p.y*.7-43.15*.3-.06),Vector3(p.x*.7+.06,y+.41,p.y*.7-43.15*.3+.06),false)
	# 텔레비전, 장롱, 벽시계, 달력
	form.box("wood",Vector3(1.75,y,-44.9),Vector3(2.35,y+.45,-44.1))
	form.box("black",Vector3(1.8,y+.45,-44.8),Vector3(2.3,y+.9,-44.2))
	form.box("dark",Vector3(-2.38,y,-44.6),Vector3(-1.85,y+1.75,-43.1))
	form.box("wood",Vector3(.6,y+1.45,-45.18),Vector3(.9,y+1.95,-45.08),false)
	form.box("white",Vector3(.65,y+1.65,-45.09),Vector3(.85,y+1.88,-45.06),false)
	form.box("white",Vector3(-.35,y+1.2,-45.19),Vector3(0.,y+1.75,-45.16),false)
	form.box("red",Vector3(-.35,y+1.62,-45.17),Vector3(0.,y+1.75,-45.155),false)
	# 부엌
	form.box("iron",Vector3(-2.35,y,-48.35),Vector3(-.4,y+.8,-47.75))
	form.box("white",Vector3(.9,y,-48.35),Vector3(1.55,y+1.5,-47.7))
	for i in range(7):
		form.slab("tile",Transform3D(Basis.from_euler(Vector3(.1*i,i*1.7,0)),Vector3(-1.9+i*.55,y+.02,-41.9-fmod(i*1.37,1.4))),Vector3(.2,.02,.14),false)

func prepare() -> void:
	torch.visible = false
	halo.visible = false
	stages = [
		{"name":"grave","goal":"덮어 둔 자리가 그대로인지 본다","at":Vector3(3.,ground(3.,8.5)+.05,8.5),"yaw":.55,"beacon":GRAVE+Vector3.UP*.6},
		{"name":"down","goal":"아래쪽을 둘러본다","at":Vector3(0,ground(0,-1.)+.05,-1.),"yaw":0.,"beacon":Vector3(0,TOP+.4,-7.)},
		{"name":"corner","goal":"흙에서 비어져 나온 것을 살펴본다","at":Vector3(0,ground(0,-31.)+.05,-31.),"yaw":0.,"beacon":Vector3(-2.2,2.2,FRONT+1.1)},
		{"name":"window","goal":"창을 깨고 들어간다","at":Vector3(0,ground(0,-38.8)+.05,-38.8),"yaw":0.,"beacon":Vector3(0,.9,FRONT+.3),"ready":open_heaps},
		{"name":"inside","goal":"집 안을 둘러본다","at":Vector3(0,FLOOR+.03,-42.),"yaw":0.,"ready":break_in},
	]
	thing(GRAVE,"덮은 자리 살펴보기",check_grave,1.9,func() -> bool: return stage==0)
	thing(Vector3(-.5,1.3,FRONT+1.),"손으로 흙 치우기",clear_heap,2.6,func() -> bool: return stage==2)
	thing(Vector3(0,.75,FRONT+.1),"발로 차기",kick_in,1.6,func() -> bool: return stage==3 and kicks<3)
	thing(Vector3(0,.6,FRONT+.1),"안으로 들어가기",climb_in,1.6,func() -> bool: return stage==3 and kicks>=3)
	var y := FLOOR
	look_at_it(Vector3(.1,y+.4,-43.15),"밥상 보기","밥그릇이 네 개. 먹다 만 그대로다.",noticed.bind("table"))
	look_at_it(Vector3(.75,y+1.7,-45.1),"벽시계 보기","두 시 십사 분.",noticed.bind("clock"))
	look_at_it(Vector3(-.17,y+1.5,-45.1),"달력 보기","팔월에서 안 넘어갔다.",noticed.bind("calendar"))
	look_at_it(Vector3(2.,y+.7,-44.5),"텔레비전 켜 보기","…켜질 리가 없지.",noticed.bind("tv"))
	look_at_it(Vector3(1.2,y+1.,-47.7),"냉장고 열어 보기","안 여는 게 낫겠다.",noticed.bind("fridge"))
	zone(Vector3(-4,TOP-3.,-9.),Vector3(4,TOP+3.,-5.8),func() -> void: think("저 아래에 뭐가 있나."))
	zone(Vector3(-8,-2,-34.),Vector3(8,4,-28.),func() -> void:
		reach("corner")
		think("저거… 기와 아니야?"))

func check_grave() -> void:
	begin_quietly()
	work(2.6,func(t: float) -> void: scrape(GRAVE+Vector3.UP*.12,t),after_grave,.9)

# 확인하는 동안 같은 일이 다시 뜨지 않게 한다.
func begin_quietly() -> void:
	goal = ""
	beacon = Vector3.INF

func after_grave() -> void:
	say("…그대로다. 아무도 안 왔어.")
	body.busy = 4.6
	await get_tree().create_timer(2.6,false,true).timeout
	chirp([[1320,.09],[0,.05],[1760,.14]])
	card = phone([[15,"총무부 · 방금"],[21,"이달의 우수사원으로 뽑히셨습니다. 축하드립니다!"],[15,"안테나 ▂▄▆█"]])
	await get_tree().create_timer(1.8,false,true).timeout
	if stage==0:
		reach("down")
	await get_tree().create_timer(3.4,false,true).timeout
	card.queue_free()
	think("산속인데 잘만 터지네.")

func open_heaps() -> void:
	cleared = heaps.size()
	for one in heaps:
		hush(one,true)

func clear_heap() -> void:
	var which := heaps[cleared]
	var at := Vector3(which.position.x*.6-.2,1.1-cleared*.3,FRONT+1.05)
	var from := which.position
	var hit := [false]
	body.sound.play_made("tear",.5,.8)
	work(1.9,func(t: float) -> void:
		scrape(at,t)
		which.position = from+Vector3(0,-2.9*smoothstep(.25,1.,t),.25*t)
		if t>.5 and not hit[0]:
			hit[0] = true
			body.sound.play_made("tear",.6,.65),func() -> void:
		hush(which,true)
		cleared = maxi(cleared,heaps.find(which)+1)
		if cleared==1:
			say("지붕이다. 여기도 집이 있어.")
		elif cleared>=heaps.size():
			say("창문이네.")
			reach("window"),.25)

func kick_in() -> void:
	boot(Vector3(.1,.55,FRONT+.12),func() -> void:
		kicks += 1
		body.sound.thud("wood",.9)
		body.sound.play_made("tile",.35+kicks*.2,1.5-kicks*.1)
		if kicks<3:
			sash.rotation.x = -.05*kicks
			sash.position.z -= .03
		else:
			shatter()
			body.sound.play_made("tile",.9,1.7)
			body.sound.play_made("board",.7,1.)
			hush(sash,true))

func shatter() -> void:
	var bits := CPUParticles3D.new()
	bits.amount = 46
	bits.lifetime = 1.6
	bits.one_shot = true
	bits.explosiveness = 1.
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bits.emission_box_extents = Vector3(.7,.5,.03)
	bits.direction = Vector3(0,.2,-1)
	bits.initial_velocity_min = .8
	bits.initial_velocity_max = 2.8
	bits.angular_velocity_max = 300.
	var one := PrismMesh.new()
	one.size = Vector3(.09,.12,.006)
	bits.mesh = one
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(.55,.66,.66)
	bits.material_override = skin
	bits.position = Vector3(0,.8,FRONT-.05)
	bits.emitting = true
	add_child(bits)

func climb_in() -> void:
	if body.climb_to(Vector3(0,FLOOR,-42.),1.5):
		torch.visible = true
		halo.visible = true
		reach("inside")

func break_in() -> void:
	kicks = 3
	hush(sash,true)
	torch.visible = true
	halo.visible = true

func noticed(what: String) -> void:
	if not said.has("see "+what):
		said["see "+what] = true
		seen_things += 1

func step(dt: float) -> void:
	var here := body.global_position
	var into := 1. if here.z<FRONT-.3 else 0.
	indoors = move_toward(indoors,into,dt*.8)
	air.ambient_light_energy = lerpf(.75,.16,indoors)
	air.fog_density = lerpf(.034,.012,indoors)
	air.fog_light_color = Color(.52,.55,.54).lerp(Color(.05,.05,.05),indoors)
	if stage<4 or over:
		return
	inside_for += dt
	if not ringing and (seen_things>=3 and inside_for>9. or inside_for>42.):
		ringing = true
		goal = "전화를 받는다"
		think("땅속인데 안테나가 꽉 찼다.")
		card = phone([[15,"전화"],[26,"아내"],[15,"안테나 ▂▄▆█"]])
	if ringing and card:
		guide.hint = "E  전화 받기"
		offer = answer
		ring_next -= dt
		if ring_next<=0.:
			ring_next = 2.2
			chirp([[880,.12],[1108,.12],[880,.12],[1108,.12],[0,.2],[880,.12],[1108,.12],[880,.12],[1108,.12]],-16.)

func answer() -> void:
	if not card or over:
		return
	card.queue_free()
	card = null
	speaker.stop()
	goal = ""
	body.busy = 60.
	for line: Array in [["여보, 지금 어디야?","아내"],["잠깐 바람 쐬러.","나"],["애가 없어졌어.","아내"],["…뭐?","나"],["놀이방에 있었는데 없어. 빨리 와. 빨리.","아내"]]:
		say(line[0],0.,line[1])
		await quiet(1.5+(line[0] as String).length()*.1)
		if over:
			return
	await veil(1.,1.2)
	finish()

func room() -> AABB:
	return AABB(Vector3(-17,-1.2,-50),Vector3(34,34,66))
