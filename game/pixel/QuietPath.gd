extends "res://pixel/QuietSchool.gd"
# 구멍가게 앞을 지나 교문까지 오르는 학교 앞길(QuietLife.gd 가 부른다). 넓던 아스팔트를 돌담(midway1.json 의 path l·m·n)으로 좁히고,
# 담 뒤는 옛 땅과 이어지는 풀 비탈로 덮어 레몬나무를 심는다. 가게가 가린 저녁 볕은 이 길의 물건(LIT)에만 닿는 빛 하나로 되돌린다.
const LIT := 1<<19
# 담 앞의 선: z, x. 남에서 북으로
const WEST_P := [[-72.2,-61.1],[-73.8,-62.4],[-76.2,-60.4],[-79.5,-58.7],[-84.,-57.75],[-89.,-57.6],[-94.,-57.7],[-97.,-58.],[-99.3,-58.42],[-99.32,-58.1],[-102.7,-58.1]]
const EAST_P := [[-72.2,-54.35],[-80.7,-54.35],[-81.7,-52.95],[-92.,-52.95],[-93.4,-52.2],[-99.05,-52.6]]
const TOP_P := [[-73.8,16.75],[-76.2,17.45],[-79.5,17.95],[-84.,18.3],[-89.,18.65],[-94.,19.2],[-97.,19.55],[-99.3,19.75],[-102.7,19.75]]
# 비탈의 뒤 끝: z, x, 높이
const BACK_P := [[-73.8,-65.4,17.55],[-76.,-65.8,17.95],[-84.4,-66.4,18.1],[-87.6,-71.5,20.4],[-98.,-71.7,21.1],[-102.7,-71.7,21.9]]
const BED_P := Rect2(-54.3,-80.75,1.15,5.2)      # 텃밭 윗마당을 막는 꽃밭(x, z, 너비, 길이)
var leaf_p := {}

static func at_(list: Array,z: float,k := 1) -> float:
	for i in list.size()-1:
		if z>=list[i+1][0]: return remap(minf(z,list[i][0]),list[i][0],list[i+1][0],list[i][k],list[i+1][k])
	return list[-1][k]
static func holes() -> Array:
	var ring := PackedVector2Array()
	for k: Array in WEST_P:
		if k[0]>-99.1: ring.append(Vector2(k[1]-.25,k[0]-.05))
	ring.append_array([Vector2(-58.6,-98.95),Vector2(-52.72,-98.95)])
	for i in range(EAST_P.size()-2,-1,-1): ring.append(Vector2(EAST_P[i][1]-.10,EAST_P[i][0]-(.05 if i==0 else 0.)))
	return load("res://pixel/QuietDye.gd").pieces(ring)
static func step_g(x: float,z: float) -> float:
	var s: float = load("res://pixel/QuietSchool.gd").step_g(x,z)
	if not is_nan(s): return s
	if z<-73.6 and z>-102.6 and x<at_(WEST_P,z)+.10 and x>at_(BACK_P,z)-.3: return -INF
	if x>-54.45 and x<-44. and z>-80.8 and z<-78.7 or BED_P.grow(.08).has_point(Vector2(x,z)): return -INF
	return NAN

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 1313
	start(life.village,Vector3.ZERO,0.)
	var node := Node3D.new()
	node.name = "path"
	var was: Array = [town.stage,town.bins]
	was[0].add_child(node)
	town.stage = node
	town.bins = {}
	road_p()
	walls_p()
	hill_p()
	trees_p()
	things_p()
	bank_p()
	bed_p()
	stairs_s()
	gate_s()
	shop_()
	outside_s()
	town.pack()
	town.stage = was[0]
	town.bins = was[1]
	for part: GeometryInstance3D in node.find_children("*","GeometryInstance3D",true,false):
		part.layers |= LIT
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # 이 길은 거의 가게 그늘 안이라 해 그림자를 또 구울 까닭이 없다
	for title: String in leaf_p:
		life.quiet.scatter(title,leaf_p[title],false)
		town.street.get_child(-1).layers |= LIT
	sun_p()

# --- 길바닥 ----------------------------------------------------------------
func road_p() -> void:
	var zs := []
	var z := -72.2
	while z>-99.05:
		zs.append(z)
		z -= .5
	zs.append(-99.05)
	for i in zs.size()-1:
		var a: float = zs[i]
		var b: float = zs[i+1]
		for j in 8:
			var v := []
			for q: Vector2 in [Vector2(j,b),Vector2(j+1,b),Vector2(j+1,a),Vector2(j,a)]:
				var x := lerpf(at_(WEST_P,q.y),at_(EAST_P,q.y),q.x/8.)
				v.append(Vector3(x,soil(x,q.y)+.012,q.y))
			kit.quad("mw_road",v,v.map(func(o: Vector3) -> Vector2: return Vector2(o.x+112.2,o.z+172.)))
		if a>-74.2: continue
		# 담 밑의 배수로. 군데군데 쇠살을 덮는다
		var g := []
		for k: Array in [[.02,b],[.34,b],[.34,a],[.02,a]]:
			var x := at_(WEST_P,k[1])+float(k[0])
			g.append(Vector3(x,soil(x,k[1])+.028,k[1]))
		var grate := i%7<2
		kit.quad("pz_grate" if grate else "hu_conc",g,[Vector2(0,b+172.),Vector2(.32,b+172.),Vector2(.32,a+172.),Vector2(0,a+172.)])
		for k: float in [.02,.34]:
			var p := Vector3(at_(WEST_P,a)+k,soil(at_(WEST_P,a)+k,a)+.02,a)
			var q := Vector3(at_(WEST_P,b)+k,soil(at_(WEST_P,b)+k,b)+.02,b)
			kit.beam("mw_cope",p,q,.055,.05)
		for k in (0 if grate else 3):
			var t := lerpf(a,b,dice.randf())
			var x := at_(WEST_P,t)+.07+dice.randf()*.05
			town.loose(["mw_weed0","qt_fern","mw_weed2","qt_grass0","qt_fern"][dice.randi()%5],Vector3(x,soil(x,t)+.02,t)).scale = Vector3.ONE*dice.randf_range(.3,.72)

func walls_p() -> void:
	var mason: RefCounted = midway.new()
	mason.town = town
	mason.kit = kit
	mason.wound = true
	for part: Dictionary in midway.data().east.path: mason.wall(part)
	kit.stand(Vector3.ZERO,0.)
	# 담 끝에서 계단을 따라 비탈을 받치는 면
	kit.flank("kh_stone",-58.30,17.4,19.72,99.2,104.2,1.)
	kit.flat("sl_lush",-58.6,-58.30,99.0,99.5,19.68)
	kit.beam("mw_cope",Vector3(-58.36,19.72,-99.1),Vector3(-58.36,19.72,-103.4),.14,.18)
	for i in 26:      # 담 위에서 늘어지는 풀
		var z := dice.randf_range(-76.,-98.6)
		var o := Vector3(at_(WEST_P,z)-.12,at_(TOP_P,z)+.0,z)
		blade_p("qt_grass%d"%(i%2),o,.55+.3*dice.randf())

# --- 담 뒤의 풀 비탈과 레몬나무 -----------------------------------------------------
func hill(x: float,z: float) -> float:
	var t := clampf((at_(WEST_P,z)-.2-x)/(at_(WEST_P,z)-.2-at_(BACK_P,z)),0.,1.)
	return lerpf(at_(TOP_P,z)-.05,at_(BACK_P,z,2),t)+sin(PI*t)*(.30+.16*sin(z*.9+x*.5)+.10*sin(x*1.7))

func blade_p(title: String,o: Vector3,big: float) -> void:
	if title not in leaf_p: leaf_p[title] = []
	var way := Basis(Vector3.UP,dice.randf()*TAU).scaled(Vector3.ONE*big)
	leaf_p[title].append(Transform3D(way,o+Vector3.UP*town.extent(title).y*.46*big))

func hill_p() -> void:
	const N := 10
	for i in 29:
		var a := -73.8-i
		var b := maxf(a-1.,-102.7)
		for j in N:
			var v := []
			for q: Array in [[(j+1.)/N,b],[float(j)/N,b],[float(j)/N,a],[(j+1.)/N,a]]:
				var x := lerpf(at_(WEST_P,q[1])-.2,at_(BACK_P,q[1]),q[0])
				v.append(Vector3(x,hill(x,q[1]),q[1]))
			kit.quad("gk_turf",v,v.map(func(o: Vector3) -> Vector2: return Vector2(o.x+80.,o.z+110.)))
	for i in 420:      # 풀. 담 가까이가 촘촘하다
		var z := dice.randf_range(-74.4,-102.4)
		var t := pow(dice.randf(),1.7)
		var x := lerpf(at_(WEST_P,z)-.3,at_(BACK_P,z),t)
		if z<-98.2 and x>-60.2: continue      # 계단 난간 바로 옆에서는 눈앞에서 어른거린다
		blade_p(["qt_grass0","qt_grass1","qt_grass0","mw_weed0","qt_fern"][i%5],Vector3(x,hill(x,z)-.03,z),dice.randf_range(.7,1.2))

func trees_p() -> void:
	var c: RefCounted = load("res://pixel/QuietCorner.gd").new()
	c.life = life
	c.dice.seed = 77
	c.start(life.village,Vector3.ZERO,PI)
	# 앞줄은 담 바로 뒤에 서서 가지를 길 위로 내민다. 뒷줄은 비탈 위로 드문드문
	for k: Array in [[-.95,-77.6,2.7,1.15],[-.80,-81.9,3.0,1.42],[-.85,-86.0,2.7,1.18],[-.75,-91.2,3.1,1.5],[-.95,-96.3,2.8,1.25],[-4.6,-79.6,2.6,1.1],[-5.6,-85.,2.8,1.2],[-4.4,-89.4,2.5,1.05],[-6.4,-93.8,2.9,1.2],[-4.2,-99.6,2.6,1.1]]:
		var x: float = at_(WEST_P,k[1])+k[0]
		var o := Vector3(x,hill(x,k[1]),k[1])
		c.citrus(o,k[2],k[3],0)
		for i in 7:      # 노랗게 남은 열매
			var a := dice.randf()*TAU
			kit.turn("mn_lemon",o+Vector3(cos(a)*k[3]*1.02,k[2]*(.66+dice.randf_range(-.24,.10)),sin(a)*k[3]*1.02),[[.062,.0],[.044,.034],[.0,.050],[-.040,.036],[-.064,.0]],7)
	for i in 34:      # 길에 떨어진 잎
		var z := dice.randf_range(-76.,-97.)
		var x := at_(WEST_P,z)+.4+absf(dice.randfn())*.7
		var s := Vector3(cos(i),0.,sin(i))*.035
		var w := Vector3(-s.z,0.,s.x)*2.6
		var o := Vector3(x,soil(x,z)+.026,z)
		kit.quad("ot_leaf_hydra" if i%3 else "gk_paint2",[o-s-w,o+s-w,o+s+w,o-s+w],[Vector2(0,0),Vector2(.07,0),Vector2(.07,.11),Vector2(0,.11)])

# --- 길에 놓인 것 -------------------------------------------------------------
func things_p() -> void:
	paint_("gk_road",-56.5,-54.3,-83.9,-81.9)
	for i in 8:      # 가게 쪽의 흰 줄
		var z := -80.9-i*2.15
		var x := at_(EAST_P,z-.8)-.42
		if z<-96.: continue
		var s: Vector2 = town.extent("gk_line")
		var v := []
		for q: Vector2 in [Vector2(x+.055,z-1.75),Vector2(x+.055,z),Vector2(x-.055,z),Vector2(x-.055,z-1.75)]: v.append(Vector3(q.x,soil(q.x,q.y)+.03,q.y))
		kit.quad("gk_line",v,[Vector2(0,0),Vector2(s.x,0),s,Vector2(0,s.y)])
	paint_("gk_hop",-56.2,-55.15,-96.4,-93.5)
	paint_("gk_doodle",-56.9,-55.3,-92.4,-91.3)
	# 가게 건너편 담의 그림 타일. 아이들이 하나씩 칠했다
	kit.stand(Vector3(-57.63,0.,-85.7),PI*.5)
	kit.box("hu_conc",-.06,3.02,17.30,18.10,-.075,.02)
	for i in 16: board("gk_tile%d"%((i*3+i/8*5)%8),Rect2(.02+(i%8)*.373,17.335+.378*float(1-i/8),.345,.345),-.085)
	# 계단 밑 담 앞의 학교 알림판
	kit.stand(Vector3(-57.62,0.,-95.0),PI*.5+.10)
	var g := soil(-57.3,-96.)
	for u: float in [.0,1.86]: kit.box("wb_board",u,u+.08,g-.2,g+1.95,-.04,.04)
	board("gk_notice",Rect2(.06,g+.80,1.80,1.02),-.055)
	kit.box("wb_board",.04,1.90,g+.78,g+1.84,-.045,.0)
	kit.box("wr_roof",-.14,2.08,g+1.95,g+2.0,-.24,.20)
	kit.stand(Vector3.ZERO,0.)
	# 아이들이 다닌다는 표지
	var p := Vector3(-54.62,soil(-54.62,-81.0),-81.0)
	stick("mw_pipe",p,p+Vector3.UP*2.35,.055)
	board("gk_warn",Rect2(p.x-.34,p.y+1.68,.68,.68),-p.z-.045)
	# 교문 옆에 모아 둔 나팔꽃 화분
	for i in 4: glory(Vector3(-59.58+.36*i,TOP_S,-104.66-.05*(i%2)),i)
	for i in 3: glory(Vector3(-59.45+.38*i,TOP_S,-104.36),i+2)
	for i in 3: glory(Vector3(-55.32+.36*i,TOP_S,-104.66),i+1)

# 텃밭 윗마당 뒤: 옆집과의 사이를 풀 둑과 레몬나무로 닫는다
func bed_p() -> void:
	var b := BED_P
	for k: Array in [[b.position.x-.06,b.position.x+.06,b.position.y,b.end.y],[b.position.x,b.end.x,b.end.y-.06,b.end.y+.06],[b.end.x-.06,b.end.x+.06,-78.7,b.end.y]]:
		kit.box("mw_cope",k[0],k[1],15.9,16.42,-k[3],-k[2])
	var lift := func(x: float,z: float) -> float: return 16.36+.30*smoothstep(-78.6,-80.6,z)+.05*sin(x*2.3+z)-1.15*smoothstep(-46.6,-44.4,x)
	var xs := []
	for i in 13: xs.append(lerpf(b.position.x,-44.4,i/12.))
	for i in 12:
		for j in 8:
			var z0 := lerpf(b.end.y,b.position.y,j/8.)
			var z1 := lerpf(b.end.y,b.position.y,(j+1)/8.)
			if i>0 and z0>-78.75: continue
			var x1: float = minf(xs[i+1],b.end.x) if i==0 and z0>-78.75 else xs[i+1]
			var v := [Vector2(xs[i],z1),Vector2(x1,z1),Vector2(x1,z0),Vector2(xs[i],z0)].map(func(q: Vector2) -> Vector3: return Vector3(q.x,lift.call(q.x,q.y),q.y))
			kit.quad("gk_turf",v,v.map(func(o: Vector3) -> Vector2: return Vector2(o.x+80.,o.z+110.)))
	for i in 150:
		var far := i%4
		var x := dice.randf_range(b.position.x+.1,b.end.x-.1) if far==0 else dice.randf_range(-54.2,-44.6)
		var z := dice.randf_range(b.position.y+.1,b.end.y-.1) if far==0 else dice.randf_range(-78.9,-80.7)
		blade_p(["qt_grass0","qt_grass1","mw_weed1","qt_fern"][i%4],Vector3(x,lift.call(x,z)-.03,z),dice.randf_range(.45,.95))
	var c: RefCounted = load("res://pixel/QuietCorner.gd").new()
	c.life = life
	c.dice.seed = 78
	c.start(life.village,Vector3.ZERO,PI)
	for k: Array in [[-53.72,-77.0,2.3,.86],[-51.6,-79.75,2.6,1.0],[-48.7,-79.8,2.5,.96],[-46.2,-79.7,2.3,.88]]: c.citrus(Vector3(k[0],lift.call(k[0],k[1]),k[1]),k[2],k[3],1)
	for k: Array in [[-53.7,-78.7,"ot_fl_violet"],[-53.75,-75.95,"ot_fl_blue"],[-50.2,-79.3,"ot_fl_blue"],[-47.5,-79.3,"ot_fl_pink"]]: hydra(Vector3(k[0],lift.call(k[0],k[1])+.28,k[1]),.40,.58,k[2],6)

# 계단 동쪽, 운동장 담 밑의 맨땅도 풀 둑으로 덮고 수국을 심는다
func bank_p() -> void:
	var lift := func(x: float,t: float) -> float: return lerpf(remap(x,-55.6,-44.,18.55,17.35),20.05,pow(t,.68))+.06*sin(x*1.9+t*5.)
	var back := func(x: float) -> float: return -104.25 if x<-52.3 else remap(x,-52.3,-44.6,-104.2,-101.8)
	for i in 14:
		var x0 := lerpf(-55.62,-44.,i/14.)
		var x1 := lerpf(-55.62,-44.,(i+1)/14.)
		for j in 7:
			var v := []
			for q: Vector2 in [Vector2(x0,(j+1)/7.),Vector2(x1,(j+1)/7.),Vector2(x1,j/7.),Vector2(x0,j/7.)]: v.append(Vector3(q.x,lift.call(q.x,q.y),lerpf(-99.35,back.call(q.x),q.y)))
			kit.quad("gk_turf",v,v.map(func(o: Vector3) -> Vector2: return Vector2(o.x+80.,o.z+110.)))
		kit.beam("mw_cope",Vector3(x0,lift.call(x0,0.)-.02,-99.30),Vector3(x1,lift.call(x1,0.)-.02,-99.30),.14,.34)
	for i in 80:
		var x := dice.randf_range(-55.2,-44.4)
		var t := pow(dice.randf(),1.3)
		blade_p(["qt_grass0","qt_grass1","qt_fern","qt_grass0"][i%4],Vector3(x,lift.call(x,t)-.03,lerpf(-99.5,back.call(x),t)),dice.randf_range(.45,.95))
	for k: Array in [[-54.5,.42,"ot_fl_blue"],[-52.9,.55,"ot_fl_violet"],[-51.2,.40,"ot_fl_blue"],[-49.3,.55,"ot_fl_pink"],[-47.2,.42,"ot_fl_violet"]]: hydra(Vector3(k[0],lift.call(k[0],k[1])+.28,lerpf(-99.35,back.call(k[0]),k[1])),.44,.62,k[2],7)

# --- 저녁 볕 ----------------------------------------------------------------
# 해는 낮게 동쪽에 있고 가게와 뒷집이 이 길을 통째로 가린다. 같은 방향의 빛을 하나 더 두되, 이 길의 물건(LIT)에만 닿게 하고
# 지붕과 나뭇잎의 그늘은 그림으로 그려 빛에 끼운다. 그림자를 새로 굽지 않으니 값이 들지 않는다
const SHADE := [[-79.4,-73.0,17.0,1.1],[-91.2,-83.9,17.9,1.2],[-98.6,-95.3,19.7,.4]]      # 건너편 담에 비치는 지붕: z 의 두 끝, 처마, 용마루까지
func sun_p() -> void:
	var way: Vector3 = life.quiet.SUN.normalized()
	var l := SpotLight3D.new()
	var mid := Vector3(-57.5,18.,-89.5)
	town.stage.add_child(l)
	l.look_at_from_position(mid+way*46.,mid)
	l.light_color = Color("ff9c4c")
	l.light_energy = 3.4
	l.spot_range = 90.
	l.spot_angle = 21.
	l.spot_attenuation = 0.
	l.spot_angle_attenuation = .1
	l.light_volumetric_fog_energy = 0.
	l.light_cull_mask = LIT
	l.shadow_enabled = true      # 그림을 비출 자리를 그림자 행렬로 셈하므로 켜 둔다. 가리는 물건은 없다
	l.shadow_caster_mask = 1<<18
	l.light_projector = mask_p(l,mid)

func mask_p(l: SpotLight3D,mid: Vector3) -> ImageTexture:
	const N := 512
	var leaf := []      # 나뭇잎 사이로 새는 볕과 잎 그늘
	for i in 46:      # 가지 하나마다 잎이 비스듬히 몰린다
		var o := Vector2(dice.randf_range(-104.5,-72.),dice.randf_range(15.8,21.5))
		var way_ := Vector2(1.,dice.randf_range(-.5,.5))*dice.randf_range(.35,.9)
		for j in 22:
			var q := o+way_*dice.randfn()*.7+Vector2(dice.randfn(),dice.randfn())*.13
			leaf.append(Vector3(q.x,q.y,dice.randf_range(.02,.085)))
	var im := Image.create(N,N,false,Image.FORMAT_RGB8)
	var wide := tan(deg_to_rad(l.spot_angle))
	var at: Vector3 = l.position
	var dot := func(z: float,y: float) -> Vector2i:      # 담 앞 면의 (z, y)가 그림의 어디인가
		var o: Vector3 = l.transform.affine_inverse()*Vector3(mid.x,y,z)
		return Vector2i(int((.5+.5*o.x/(-o.z*wide))*N),int((.5-.5*o.y/(-o.z*wide))*N))
	im.fill(Color.WHITE)
	for py in N:
		for px in N:
			var d: Vector3 = l.basis*Vector3((px+.5)/N*2.-1.,1.-(py+.5)/N*2.,-1./wide)
			var o: Vector3 = at+d*((mid.x-at.x)/d.x)
			for s: Array in SHADE:
				if o.z>s[0] and o.z<s[1] and o.y<s[2]+s[3]*(1.-absf((o.z-s[0])/(s[1]-s[0])*2.-1.)): im.set_pixel(px,py,Color(.03,.03,.05))
	for q: Vector3 in leaf:
		var c: Vector2i = dot.call(q.x,q.y)
		var r := int(q.z/(wide*92.)*N)
		for a in range(-r,r+1):
			for b in range(-r,r+1):
				if a*a+b*b<=r*r+1 and Rect2i(0,0,N,N).has_point(c+Vector2i(a,b)): im.set_pixelv(c+Vector2i(a,b),Color(.10,.09,.10))
	return ImageTexture.create_from_image(im)
