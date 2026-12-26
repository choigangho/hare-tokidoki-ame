extends "res://world/districts/west/ParkRow.gd"
## N357·N359. 흰 널을 댄 이층 책방. 자리는 두 지점 사진의 방향선을 겹쳐 쟀고, 지붕 뒤쪽과 안채의 깊이는 추정이다.
## 좌표는 NorthRow 를 따른다. x 는 길을 따라 동쪽, z 는 아래층 벽면에서 길 쪽으로 잰 거리.
const LINE := -4.08
const WHITE := "white_board"
const SEAM := "c9cac6"
const OLD_FRAME := "857a6d"
const STRAWS := ["c9a262","b98a4c","d6b878","b0683f","9c4f34","a9a15a"]
var glass_room := SurfaceTool.new()
var stalks := SurfaceTool.new()
var luck := RandomNumberGenerator.new()

func part_material(tint: String) -> Material:
	match tint:
		WHITE:
			return wall_coat(["dirty_plaster",2.4,"ececea","f8f8f5",Vector2(.14,.42),.03,"f3f3f0",.10])
		"blue_pane":
			return HarePartGrain.of("pane","26384f")
		"honey_board":
			return HareRowSkin.board("80583a","ab7f56",.08)
		"rust_board":
			return HareRowSkin.board("84452a","a85f36",.10)
		"clear_pane":
			var pane := StandardMaterial3D.new()
			pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			pane.albedo_color = Color(.13,.16,.16,.16)
			pane.roughness = .12
			return pane
	return super.part_material(tint)

func at(x: float,y: float,z: float) -> Vector3:
	return Vector3(x,y,LINE+z-setback)

func build(_edges: PackedVector2Array,wood: Texture2D) -> void:
	name = "WhiteShop"
	timber = wood
	luck.seed = 357
	load_type()
	add_child(gear)
	glass_room.begin(Mesh.PRIMITIVE_TRIANGLES)
	stalks.begin(Mesh.PRIMITIVE_TRIANGLES)
	upstairs()
	back_house()
	band()
	side_door()
	shop_window()
	shop_door()
	small_window()
	step()
	lights()
	roof_garden()
	doorstep_plants()
	finish_parts()
	finish_tubes(pipes,14)
	gear.finish()
	glass_room.set_material(HareInteriors.glass())
	var rooms := MeshInstance3D.new()
	rooms.name = "ShopRooms"
	rooms.mesh = glass_room.commit()
	add_child(rooms)
	var grass := MeshInstance3D.new()
	grass.name = "RoofGrass"
	grass.mesh = stalks.commit()
	var dry := StandardMaterial3D.new()
	dry.vertex_color_use_as_albedo = true
	dry.vertex_color_is_srgb = true
	dry.cull_mode = BaseMaterial3D.CULL_DISABLED
	dry.roughness = .9
	grass.material_override = dry
	add_child(grass)

func upstairs() -> void:
	const BACK := -.30
	block(-20.5,-14.68,2.45,5.98,-6.4,BACK,WHITE)
	# 좁은 세로 널. 이음매만 가늘게 패였다.
	for k in 58:
		var x := -20.46+.10*k
		if x>-18.28 and x<-14.80:
			block(x-.004,x+.004,3.2,3.92,BACK,BACK+.007,SEAM)
			block(x-.004,x+.004,4.88,5.9,BACK,BACK+.007,SEAM)
		else:
			block(x-.004,x+.004,3.2,5.9,BACK,BACK+.007,SEAM)
	# 가로로 긴 창. 좁은 창, 넓은 유리, 좁은 창
	block(-18.27,-14.82,3.94,4.86,BACK,BACK+.05,OLD_FRAME)
	for pane: Array in [[-18.21,-17.66],[-17.57,-15.38],[-15.29,-14.88]]:
		block(pane[0],pane[1],4.0,4.80,BACK+.05,BACK+.056,"blue_pane")
	for x: float in [-17.615,-15.335]:
		block(x-.045,x+.045,3.96,4.84,BACK+.05,BACK+.085,OLD_FRAME)
	block(-18.31,-14.78,3.90,3.95,BACK,BACK+.12,OLD_FRAME)
	# 기와 처마와 홈통
	setback = 1.62
	tiled_eave(-20.35,-14.05,5.60,2.24,.86)
	setback = 0.
	bar(-20.38,-14.02,5.545,.68,.045,"dcdcd6")
	bar(-20.38,-14.02,5.575,.68,.030,"8d8f8c")
	span(at(-20.0,5.53,.66),at(-19.62,5.28,-.20),.055,.055,"dcdcd6")
	pole(-19.62,3.2,5.30,-.22,.032,"dcdcd6")
	# 박공 쪽 널
	piece(at(-14.02,5.98,-.50),Vector3(.05,.20,2.42),"4a3a30",Basis(Vector3.RIGHT,.366))

# 옥상 마당 뒤로 물러난 안채. 짙은 기와 처마 아래 그늘진 널벽.
func back_house() -> void:
	block(-14.68,-12.86,3.0,7.15,-6.3,-2.75,"3a2d24")
	for k in 9:
		block(-14.60+.2*k,-14.585+.2*k,3.1,7.1,-2.75,-2.735,"2a221e")
	block(-14.2,-13.45,3.95,4.75,-2.75,-2.70,"5a4c3f")
	block(-14.14,-13.51,4.0,4.70,-2.70,-2.694,"pane")
	setback = 4.4
	tiled_eave(-14.9,-12.55,6.75,2.45,1.02)
	setback = 0.
	bar(-14.9,-12.55,6.70,-1.90,.04,"c9ccc9")
	pole(-13.02,3.2,6.10,-2.55,.03,"dcdcd6")
	span(at(-13.02,6.10,-2.55),at(-12.72,6.65,-1.92),.055,.055,"dcdcd6")

func band() -> void:
	block(-20.48,-13.10,2.45,3.14,.0,.58,WHITE)
	for k in 5:
		block(-20.48,-13.10,2.572+.125*k,2.576+.125*k,.58,.583,SEAM)
	for x: float in [-19.1,-17.25,-15.3]:
		block(x-.002,x+.002,2.45,3.14,.58,.5825,SEAM)
	block(-20.50,-13.07,3.14,3.175,.28,.62,"5a5650")
	# 화단: 바랜 널로 짠 긴 상자
	block(-20.3,-13.25,3.14,3.20,-.28,.30,"6a5d4d")
	for box: Array in [[-19.0,-17.1],[-17.0,-15.3],[-15.2,-13.25]]:
		block(box[0],box[1],3.18,3.33,.06,.46,"8d8573")
		block(box[0]+.04,box[1]-.04,3.33,3.335,.10,.42,"3d3129")
	# 띠를 받치는 양 끝 흰 기둥벽
	block(-13.28,-13.10,-.05,2.45,-.4,.56,WHITE)
	block(-18.62,-18.48,-.05,2.45,-.5,.55,WHITE)
	letter("SHIOMACHI BUNKO",at(-14.42,2.72,.592),.17,"8f928f",0.,85.)

# 전봇대 뒤 쪽문. 가로 널벽에 우편함과 실외기
func side_door() -> void:
	block(-20.5,-18.55,-.05,2.45,-.5,.0,WHITE)
	for k in 17:
		block(-20.5,-18.62,.14+.135*k,.147+.135*k,.0,.012,SEAM)
	block(-19.68,-18.88,.02,2.10,.0,.045,"5a5650")
	block(-19.62,-18.94,.06,2.05,.045,.065,"5b4a3c")
	block(-19.55,-19.01,1.12,1.96,.065,.070,"pane")
	tube(pipes,at(-19.54,1.0,.10),.022,.05,"a7a295",0.,PI*.5)
	gear.put("mailbox_steel",Transform3D(Basis.IDENTITY,at(-20.02,1.16,.012)))
	gear.put("ac_blocks",Transform3D(Basis.IDENTITY,at(-20.02,-.02,.20)))
	gear.put("ac_round",Transform3D(Basis.from_scale(Vector3(.92,.98,.92)),at(-20.04,.055,.20)))
	block(-20.42,-18.62,-.06,.0,.0,.62,"concrete_strip")
	bar(-20.45,-19.75,2.16,.05,.018,"dcdcd6")

# 바닥 가까이 내려온 큰 유리. 안에 화분 나무와 작은 탁자가 있다.
func shop_window() -> void:
	block(-18.48,-15.62,.05,.42,-.5,.0,"8d8573")
	block(-18.48,-15.62,2.38,2.45,-.5,.0,WHITE)
	HareInteriors.shop(glass_room,Transform3D(Basis.IDENTITY,at(-17.05,1.40,-.46)),Vector2(2.86,1.98),"cafe",.35)
	block(-18.48,-15.62,.42,.445,-.46,.0,"6a5d4d")
	gear.put("tea_navy_shrub",Transform3D(Basis(Vector3.UP,.8).scaled(Vector3(.95,1.12,.52)),at(-16.06,.44,-.23)))
	block(-17.35,-16.55,1.02,1.05,-.42,-.12,"e4e3dd")
	block(-16.98,-16.92,.44,1.02,-.30,-.24,"4a4038")
	for x: float in [-17.20,-16.72]:
		block(x-.11,x+.11,1.05,1.09,-.36,-.20,"9a6b3f")
	block(-18.46,-15.66,.45,2.38,-.008,.0,"clear_pane")
	block(-15.70,-15.55,.05,2.45,-.5,.06,OLD_FRAME)
	block(-18.48,-15.62,.40,.47,-.04,.05,OLD_FRAME)
	# 창 앞의 좁고 긴 나무 선반. 오른쪽 끝은 널 한 장이 그대로 다리가 된다.
	block(-17.95,-15.70,.98,1.025,.22,.44,"honey_board")
	block(-15.76,-15.70,.10,.98,.22,.44,"honey_board")
	block(-17.90,-17.85,.10,.98,.27,.36,"honey_board")
	block(-15.98,-15.82,.10,.27,.27,.40,"5b3626")

# 가운데 문. 허리에 묵은 널을 가로지르고, 안쪽 흰 천을 오른쪽으로 묶었다.
func shop_door() -> void:
	const L := -15.55
	const R := -14.74
	HareInteriors.shop(glass_room,Transform3D(Basis.IDENTITY,at((L+R)*.5,1.24,-.46)),Vector2(R-L,2.28),"cafe",.62)
	block(L-.02,L+.07,.10,2.40,-.10,.05,OLD_FRAME)
	block(R-.07,R+.02,.10,2.40,-.10,.05,OLD_FRAME)
	block(L,R,2.29,2.40,-.10,.05,OLD_FRAME)
	block(L,R,.10,.19,-.10,.05,OLD_FRAME)
	block(L+.01,R-.01,.98,1.13,-.04,.075,"6f6254")
	block(L+.06,R-.06,.19,2.30,-.03,-.022,"clear_pane")
	block(L,R,2.38,2.45,-.5,.0,WHITE)
	for k in 13:
		var t := k/12.
		var high := at(lerpf(L+.12,R-.09,t),2.28,-.10+.012*(k%2))
		var tied := at(R-.12-.035*(1.-t),1.42+.05*t,-.10+.010*(k%2))
		var bow := high.lerp(tied,.55)+Vector3(.05*(1.-t),-.07*(1.-t),0)
		var tone: String = ["e6e4dc","d8d6cd"][k%2]
		span(high,bow,.060,.014,tone)
		span(bow,tied,.042,.014,tone)
		span(tied,at(R-.20+.012*k,.32+.03*sin(k*2.),-.10+.010*(k%2)),.026,.014,tone)

func small_window() -> void:
	block(-14.74,-14.36,.05,2.45,-.5,.0,WHITE)
	block(-13.46,-13.28,.05,2.45,-.5,.0,WHITE)
	block(-14.36,-13.46,.05,1.26,-.5,.0,WHITE)
	block(-14.36,-13.46,2.30,2.45,-.5,.0,WHITE)
	# 문과 창 사이에만 가로 널이 드러난다.
	for k in 18:
		block(-14.72,-14.52,.20+.125*k,.206+.125*k,.0,.012,SEAM)
	HareInteriors.shop(glass_room,Transform3D(Basis.IDENTITY,at(-13.91,1.78,-.46)),Vector2(.9,1.04),"cafe",.85)
	for edge: Array in [[-14.36,-14.32,1.26,2.30],[-13.50,-13.46,1.26,2.30],[-14.36,-13.46,2.26,2.30],[-14.36,-13.46,1.26,1.30]]:
		block(edge[0],edge[1],edge[2],edge[3],-.06,.022,"6f6254")
	block(-14.32,-13.50,1.30,2.26,-.03,-.024,"clear_pane")
	block(-14.32,-13.50,1.24,1.28,-.44,-.06,"6a5d4d")
	# 창턱에 세운 책과 나무 궤
	for k in 6:
		var h := .17+.06*absf(sin(k*1.85))
		block(-14.26+.052*k,-14.214+.052*k,1.28,1.28+h,-.30,-.15,["6a5d4d","d9d4c6","7a4b3a","c9b08a","566066","e0dccf"][k])
	block(-13.90,-13.72,1.28,1.50,-.24,-.12,"e4dfd0")
	block(-13.70,-13.52,1.28,1.41,-.28,-.10,"honey_board")
	for k in 3:
		tube(pipes,at(-13.66+.05*k,1.47,-.19),.020,.12,"ece9e0")
	# 벽에 붙인 선반과 다리 셋
	block(-14.60,-13.29,.985,1.03,.0,.24,"honey_board")
	for x: float in [-14.565,-13.93,-13.325]:
		block(x-.035,x+.035,.10,.985,.03,.21,"honey_board")
	for k in 3:
		var lean := Basis(Vector3.RIGHT,-.28)
		var mid := at(-14.38+.27*k,1.115,.10)
		piece(mid,Vector3(.225,.17,.012),"4a4038",lean)
		piece(mid+lean.z*.007,Vector3(.205,.15,.004),"2b302f",lean)
		for j in 4:
			piece(mid+lean*Vector3(-.03+.02*(j%2),.045-.03*j,.010),Vector3(.10+.03*sin(j*2.+k),.005,.001),"b9beba",lean)

func step() -> void:
	block(-18.48,-13.10,-.10,.10,-.5,.50,"concrete_strip")
	block(-18.48,-13.10,-.10,.035,.50,.74,"concrete_strip")
	# 디딤대: 흰 돌널 다섯 장을 시멘트 토막에 얹었다. 길 쪽으로 조금 기운다.
	var tilt := Basis(Vector3.RIGHT,.07)
	for k in 5:
		piece(at(-14.50+.292*k,.115+.003*(k%2),.76),Vector3(.284,.045,.54),"dcdcd6",tilt)
	for k in 5:
		block(-14.60+.30*k,-14.44+.30*k,-.05,.075,.80,.98,"aaa596")
	# 접어 세운 안내판: 붉은 널과 잿빛 쇠다리
	var face := Basis(Vector3.UP,.55)*Basis(Vector3.RIGHT,-.30)
	var foot := at(-16.86,-.01,.98)
	piece(foot+face*Vector3(0,.37,0),Vector3(.30,.74,.022),"rust_board",face)
	piece(foot+face*Vector3(.02,.58,.014),Vector3(.13,.17,.004),"e6e4dc",face)
	var rear := Basis(Vector3.UP,.55)*Basis(Vector3.RIGHT,.34)
	var hind := foot+Basis(Vector3.UP,.55)*Vector3(0,0,-.46)
	for x: float in [-.19,.19]:
		piece(hind+rear*Vector3(x,.38,0),Vector3(.032,.78,.022),"8a9392",rear)
	for y: float in [.16,.74]:
		piece(hind+rear*Vector3(0,y,0),Vector3(.38,.030,.020),"8a9392",rear)

# 띠 아래로 늘어뜨린 전구 줄
func lights() -> void:
	var hooks := [at(-16.55,2.40,.62),at(-15.42,2.66,.62),at(-13.42,2.66,.62),at(-13.14,2.42,.60)]
	for j in 3:
		var a: Vector3 = hooks[j]
		var b: Vector3 = hooks[j+1]
		var deep: float = [.10,.20,.03][j]
		var old := a
		for k in 10:
			var t := (k+1)/10.
			var q := a.lerp(b,t)-Vector3.UP*4.*deep*t*(1.-t)
			span(old,q,.010,.010,"252623")
			if (j==1 and k in [0,2,4,6,8]) or (j==0 and k in [2,6]):
				tube(pipes,q-Vector3.UP*.055,.014,.07,"252623")
				tube(pipes,q-Vector3.UP*.115,.024,.055,"d9d6c8")
			old = q

func stalk_blade(foot: Vector3,lean: Vector3,high: float,wide: float,color: Color) -> void:
	var side := Vector3(lean.z,0,-lean.x).normalized()*wide
	var facing := lean.normalized().slerp(Vector3.UP,.5)
	var spot := func(k: int,s: float) -> Vector3:
		var t := k/5.
		return foot+Vector3.UP*high*(t-.34*t*t*t)+lean*t*t+side*s*(1.-.9*t)
	for k in 5:
		for c: Array in [[k,-.5],[k+1,-.5],[k,.5],[k,.5],[k+1,-.5],[k+1,.5]]:
			stalks.set_color(color.lerp(Color("a5563a"),.32*pow(c[0]/5.,1.6)))
			stalks.set_normal(facing)
			stalks.add_vertex(spot.call(c[0],c[1]))

func tuft(x: float,z: float,count: int,high: float,spread: float,tones: Array) -> void:
	for i in count:
		var turn := luck.randf()*TAU
		var out := Vector3(cos(turn),0,sin(turn))
		var tall := high*luck.randf_range(.55,1.12)
		stalk_blade(at(x,3.32,z)+out*luck.randf_range(0.,.10),out*tall*spread*luck.randf_range(.3,1.),tall,luck.randf_range(.007,.012),Color(tones[luck.randi()%tones.size()] as String))

func roof_garden() -> void:
	# 바늘잎이 빽빽한 푸른 떨기가 띠 위로 넘친다.
	for bush: Array in [[-18.62,.28,.62,.3],[-18.28,.40,.74,1.9],[-17.95,.30,.60,3.1],[-16.02,.32,.62,.9],[-15.68,.42,.78,2.6],[-15.30,.34,.80,4.1],[-14.95,.44,.76,5.2],[-14.66,.28,.70,.5]]:
		gear.put("lane_bed_feather",Transform3D(Basis(Vector3.UP,bush[3])*Basis(Vector3.RIGHT,.22).scaled(Vector3(bush[2]*1.25,bush[2],bush[2]*1.1)),at(bush[0],3.24,bush[1])))
	# 상자 앞턱을 넘어 늘어진 잔풀
	for spill: Array in [[-18.2,.62],[-15.7,.70],[-14.6,.58]]:
		gear.put("lane_weed_spill",Transform3D(Basis.from_scale(Vector3(spill[1],spill[1],spill[1])),at(spill[0],3.32,.32)))
	gear.put("hill_dry_bush",Transform3D(Basis(Vector3.UP,1.1).scaled(Vector3(.62,.95,.55)),at(-14.45,3.30,.16)))
	for x: float in [-17.45,-17.1,-16.75,-16.4]:
		tuft(x,.30,75,.52,1.15,["b08a68","a06a50","c0966c","a9805a"])
	# 오른쪽 끝 억새. 가운데는 누렇게 서고 둘레는 붉게 휘어 처진다.
	tuft(-14.02,.26,210,1.30,.42,["c9a262","b98a4c","d6b878","a9a15a","c9a262"])
	tuft(-13.74,.28,110,.86,.85,["c9a262","b57a4c","a5654a","b98a4c"])
	tuft(-13.45,.34,90,.52,1.35,["b57a4c","a05a42","94604a"])
	# 모서리를 타고 내리는 마른 덩굴
	for v in 9:
		var old := at(-13.12+.05*luck.randf(),3.30,.38+.18*luck.randf())
		var drift := luck.randf_range(-.035,.055)
		var steps := 9+v%4
		for k in steps:
			var y := 3.30-(3.30-.42)*(k+1)/steps*(1. if v<5 else .55)
			var q := at(-13.03+drift*k*.35+.05*sin(k*1.7+v*2.1),y,.46+.10*sin(k*1.1+v))
			var r := lerpf(.013,.006,float(v)/9.)
			span(old,q,r,r,["6f5a48","5b4a3c","7b5a48"][v%3])
			if k%2==v%2:
				span(q,q+Vector3(luck.randf_range(-.20,.26),luck.randf_range(-.05,.16),luck.randf_range(-.02,.14)),.005,.005,"7b5a48")
			old = q

func doorstep_plants() -> void:
	# 큰 흰 화분 둘: 은빛 잎나무와 노르스름한 떨기
	gear.put("tea_tall_canes",Transform3D(Basis(Vector3.UP,.6).scaled(Vector3(1.25,1.42,1.15)),at(-18.12,-.01,.62)))
	tube(pipes,at(-18.12,.17,.62),.42,.40,"e6e5df")
	for pot: Array in [[-18.55,.98,.25],[-17.72,1.0,.27]]:
		tube(pipes,at(pot[0],.18,pot[1]),pot[2],.38,"e6e5df")
		tube(pipes,at(pot[0],.37,pot[1]),pot[2]+.018,.035,"efeee9")
		tube(pipes,at(pot[0],.392,pot[1]),pot[2]-.02,.012,"3d3129")
	for bush: Array in [[-18.66,.96,.2],[-18.42,1.08,2.1],[-17.86,.94,3.3],[-17.58,1.08,1.2],[-18.2,.82,.7]]:
		gear.put("hill_dry_bush",Transform3D(Basis(Vector3.UP,bush[2]).scaled(Vector3(.56,.70,.52)),at(bush[0],.38,bush[1])),"b9d58a")
	# 벽 모서리의 짙은 화분과 마른 떨기
	tube(pipes,at(-12.98,.21,.74),.26,.46,"3b3f42")
	tube(pipes,at(-12.98,.43,.74),.275,.04,"46494b")
	tube(pipes,at(-12.98,.447,.74),.25,.012,"4a3a30")
	gear.put("lane_dry_canes",Transform3D(Basis(Vector3.UP,.7).scaled(Vector3(.62,.36,.62)),at(-12.98,.43,.74)))
