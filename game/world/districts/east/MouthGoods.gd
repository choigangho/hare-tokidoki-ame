extends "res://world/districts/east/HighStreet.gd"
## 상점가 서쪽 입구(N297·N295)의 물건. 깃발, 표 파는 기계, 파란 아치, 송수구, 난간 끝 표지, 라멘집 그림판, 간판 조명.
## 자리는 N297 카메라(258.1, 69.6, 눈높이 2.05 m)에서 본 방위와 발치 높이로 구했다. 모양은 tools/mesh/street_mouth.py가 만든다.
## 사진에 없는 것: 라멘집 접이식 입간판. 깃발과 안내판의 글과 그림도 지어냈다.
const NORTH_POST := Vector2(252.52,-71.0)
const FLAG_POST := Vector2(259.87,-73.75)
const SOUTH_POST := Vector2(255.3,-64.6)
# 아치 안내판은 폭 1.2 m, 높이 1.2 m로 쟀다. 모형을 그만큼 늘린다.
const ARCH := Vector3(1.62,1.24,.96)
const INFO := Vector2(252.34,-72.15)
var feet := PackedVector3Array()
var gear := HareStreetProps.new()
var marks := HareMarks.new(297)

func build_mouth(world: Dictionary,height: Callable) -> void:
	recall(height)
	add_child(gear)
	marks.name = "MouthMarks"
	marks.ground = func(flat: Vector2) -> float: return crown(flat,height,known)+.015
	add_child(marks)
	street(height)
	posts_gear(height)
	rail_end(height)
	for house: Dictionary in world.houses:
		if house.id=="B2491":
			tower(house,height)
		elif house.id=="B2559":
			ramen(house,height)
	house_front(world,height)
	marks.rest(gear,.20,1.4,"foot",Color("0f0d0a"))
	gear.finish()
	marks.finish()
	remember()
	wall = Transform3D.IDENTITY

# 어귀 북쪽 두 집은 구운 보행 지도보다 1.4 m 길 쪽에 선다(tools/world/street_line.py). 마을을 다시 구울 때까지 앞벽을 따라 막는다.
func house_front(world: Dictionary,height: Callable) -> void:
	for house: Dictionary in world.houses:
		if house.id not in ["B2491","B2492"]:
			continue
		for side in 2:
			var a := Vector2(house.poly[side][0],-house.poly[side][1])
			var c := Vector2(house.poly[side+1][0],-house.poly[side+1][1])
			var into := (Vector2(-ALONG.y,ALONG.x))*-.22
			# 서쪽 벽과 비스듬한 동쪽 벽은 새로 나온 1.8 m 만 막는다.
			if side==(1 if house.id=="B2491" else 0):
				var corner := a if house.id=="B2491" else c
				var far := c if house.id=="B2491" else a
				a = corner
				c = corner.move_toward(far,1.8)
				into = Vector2.ZERO
			var count := ceili(a.distance_to(c)/.36)
			for i in count+1:
				var flat := a.lerp(c,float(i)/count)+into
				var y := level(flat,height,{})
				if is_finite(y):
					feet.append(Vector3(flat.x,y,flat.y))

## out 은 물건의 앞(+Z)이 바라보는 쪽이다. blocks 는 걸을 때 막을 자리(물건의 좌우 거리)다.
func stand(key: String,flat: Vector2,out: Vector2,height: Callable,blocks: Array,lift := 0.,tint := "ffffff",size := Vector3.ONE) -> void:
	var foot := Vector3(flat.x,level(flat,height,known)+.014,flat.y)
	var turn := Basis(Vector3.UP,atan2(out.x,out.y))
	gear.put(key,Transform3D(turn*Basis.from_scale(size),foot+Vector3.UP*lift),tint)
	for x: float in blocks:
		feet.append(foot+turn.x*x)

## 물건 둘레 바닥에 앉은 때. 비질이 닿지 않는 자리라 조금 짙다. 앞에서 벗어난 거리는 물건 기준(오른쪽, 앞).
func grime(flat: Vector2,out: Vector2,shift: Vector2,size: Vector2,strength := 1.,tint := Color("1a1612")) -> void:
	out = out.normalized()
	var p := flat+Vector2(out.y,-out.x)*shift.x+out*shift.y
	marks.put("stain",Vector3(p.x,0,p.y),Vector3.UP,size,strength*.55,atan2(out.x,out.y),tint)

func street(height: Callable) -> void:
	var south := Vector2(-ALONG.y,ALONG.x)
	stand("flag_bag",Vector2(256.47,-72.25),south,height,[0.])
	stand("flag_tape",Vector2(263.32,-74.92),Vector2(-.60,.80),height,[0.])
	stand("base_white",Vector2(262.87,-75.12),south.rotated(.3),height,[],0.,"f4f0e6")
	# 두 발은 나란히 길을 가로지르고, 판은 기둥에 바짝 붙어 길 가운데를 바라본다(N297 H270, N295 H045).
	var arch := Vector2(253.29,-70.98)
	var face_out := Vector2(.30,.95).normalized()
	stand("arch_sign",arch,face_out,height,[-.58,0.,.58],0.,"ffffff",ARCH)
	# 흰 물통 받침은 거리 사진에도 깃발 없이 놓여 있다.
	grime(Vector2(256.47,-72.25),south,Vector2(.07,-.05),Vector2(.62,.56),1.5)
	grime(Vector2(263.77,-75.15),Vector2(-.60,.80),Vector2(.05,-.04),Vector2(.60,.54),1.3)
	grime(Vector2(262.87,-75.12),south,Vector2(.04,-.06),Vector2(.78,.60),1.3)
	# 받침 없이 기둥에 묶은 깃발
	stand("flag_money",FLAG_POST+ALONG*.13+south*.22,south.rotated(.55),height,[])

func posts_gear(height: Callable) -> void:
	var south_side := Vector2(-ALONG.y,ALONG.x)
	for flat: Vector2 in [NORTH_POST,FLAG_POST,SOUTH_POST]:
		# 북쪽 집 모퉁이 기둥은 초록 관이 그대로 바닥에 닿고(N297 H000), 나머지는 쇠판을 둘렀다(N295 H045).
		if flat!=FLAG_POST:
			stand("post_sleeve",flat,Vector2(.4+flat.y*.7,1.).normalized(),height,[])
		grime(flat,south_side,Vector2.ZERO,Vector2(.82,.76),1.5)
	var west := -ALONG
	stand("siamese",NORTH_POST+west*.05,west,height,[])
	stand("post_notice",NORTH_POST,Vector2(.80,.60),height,[])
	stand("post_notice",FLAG_POST,Vector2(-.25,.97),height,[])
	# 남쪽 기둥에 묶은 계량기 상자와 관(N295 H090)
	var foot := Vector3(SOUTH_POST.x,level(SOUTH_POST,height,known),SOUTH_POST.y)
	var side := Vector3(west.x,0,west.y)
	var turn := Basis(Vector3.UP,atan2(west.x,west.y))
	gear.put("meter_box",Transform3D(turn,foot+side*.13+Vector3.UP*2.25),"e6e6de")
	gear.put("meter_box",Transform3D(turn.scaled(Vector3(.86,.80,.9)),foot+side*.13+Vector3.UP*1.30),"c9ccc8")
	var lane := foot+side*.155+turn.x*.10
	gear.pipe([lane+Vector3.UP*4.6,lane+Vector3.UP*.02],.016,"b9bab2")
	lane -= turn.x*.20
	gear.pipe([lane+Vector3.UP*5.4,lane+Vector3.UP*1.62],.013,"2b2d2e")

# 난간 끝에 선 표지 둘과 길 안내판(N295 H045, N297 H315)
func rail_end(height: Callable) -> void:
	# 충돌은 Avenue.gd가 같은 자리에 잡아 둔다.
	var post: Vector3 = (get_parent().get_node("Avenue") as HareAvenue).stop_sign.position
	# 큰길에서 어귀로 꺾는 차를 바라본다. 어귀 안(N297 H270)에서는 회색 뒷면이 비스듬히 보인다.
	stand("sign_walk",Vector2(post.x,post.z),Vector2(-.90,.44),height,[],0.,"ffffff",Vector3.ONE*1.18)
	stand("hydrant_hoop",Vector2(251.49,-72.92),Vector2(.31,.95),height,[],.10,"b49a94",Vector3(1.14,1.34,1.14))
	stand("info_arch",INFO,Vector2(.51,.86),height,[-.24,0.,.24],0.,"ffffff",Vector3(1.08,1.2,1.))
	grime(Vector2(post.x,post.z),Vector2(-.90,.44),Vector2.ZERO,Vector2(.34,.32),1.3)
	for x: float in [-.24,.24]:
		grime(INFO,Vector2(.51,.86),Vector2(x,0.),Vector2(.24,.24),1.,Color("2b241c"))

func hang(key: String,x: float,y: float,z: float,turn := 0.,tint := "ffffff") -> void:
	gear.put(key,Transform3D(wall.basis*Basis(Vector3.UP,turn),wall*Vector3(x,y,z)),tint)

func ground(x: float,z: float,height: Callable) -> float:
	var p := wall*Vector3(x,0,z)
	return level(Vector2(p.x,p.z),height,{})+.014-wall.origin.y

func tower(house: Dictionary,height: Callable) -> void:
	face(house,0,3.2)
	# 벽 안 칸에 들어가 앞면이 골함석과 거의 나란하다(N297 H315).
	gear.put("ticket_machine",Transform3D(wall.basis.scaled(Vector3(1.06,1.09,1.)),wall*Vector3(1.24,ground(1.30,.35,height)+.01,-.55)))
	for x: float in [1.0,1.30,1.60]:
		feet.append(wall*Vector3(x,ground(x,.2,height),.14))
	var w := face(house,1,3.2)
	hang("flood_box",.62,4.36,.10)
	hang("cable_coil",w-.16,4.25,.10)
	w = face(house,2,3.2)
	hang("meter_box",w*.70,1.72,.10,0.,"b4bcc0")
	hang("meter_dial",w*.70+.42,1.78,.10)
	gear.pipe([wall*Vector3(w*.70-.05,2.10,.13),wall*Vector3(w*.70-.05,4.0,.13)],.014,"6d777c")
	gear.pipe([wall*Vector3(w*.70+.42,1.98,.13),wall*Vector3(w*.70+.42,3.86,.13)],.011,"2b2f31")

func ramen(house: Dictionary,height: Callable) -> void:
	face(house,2,3.08)
	hang("sign_spot",3.05,3.92,.12)
	hang("sign_spot_left",6.62,3.92,.12)
	hang("duct_box",6.86,5.92,.12)
	# 문 양옆의 붉은 그림판. 짧은 천 밑에 들어가도록 조금 줄인다.
	for x: float in [3.40,6.14]:
		var at := wall*Vector3(x,ground(x,.3,height),.14)
		gear.put("ramen_pillar",Transform3D(wall.basis.scaled(Vector3.ONE*.88),at))
	var side := Vector2(wall.basis.z.x,wall.basis.z.z)
	var p := wall*Vector3(6.90,0,.80)
	stand("ramen_board",Vector2(p.x,p.z),side.rotated(.25),height,[-.2,.2])
	p = wall*Vector3(5.72,0,.62)
	stand("base_white",Vector2(p.x,p.z),side,height,[0.])
	grime(Vector2(p.x,p.z),side,Vector2(-.04,-.05),Vector2(.78,.60),1.3)
