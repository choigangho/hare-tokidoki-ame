extends "res://pixel/QuietCycle.gd"
# 시장에서 육교로 오르는 계단 어귀(QuietLife.gd 가 부른다). 물결 지붕과 초록 기둥, 벽보 담, 작은 타일과 쇠 격자는 거리 사진에서.
# 반장 할아버지가 고양이 찾는 벽보를 붙이고, 그 고양이는 네 걸음 옆 스쿠터 안장에서 쓰다듬을 받는다.
const W_D := -3.98      # 벽보 담의 앞면
const ROOF_D := [-16.02,-10.04,-3.32,-9.3,5.22,4.72]      # 서, 동, 남, 북, 남쪽 높이, 북쪽 높이
func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 2424
	start(life.village,Vector3.ZERO,0.)
	var node := Node3D.new()
	node.name = "down"
	var was: Array = [town.stage,town.bins]
	was[0].add_child(node)
	town.stage = node
	town.bins = {}
	roof_d()
	wall_d()
	floor_d()
	scooter_d()
	signs_d()
	for k: Array in [[-10.95,-5.0,1,.05],[-10.9,-5.75,0,-.04],[-11.0,-6.5,4,.06]]: cycle_(Vector3(k[0],.02,k[1]),Vector3(.55+k[3],0.,1.).normalized(),k[2])
	kit.stand(Vector3.ZERO,0.)
	town.pack()
	for k: Node in node.get_children():
		if k.name=="dn_mosaic": (k as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	town.stage = was[0]
	town.bins = was[1]
	# 시장 쪽 바닥은 Lanes.gd 가 막힌 자리를 본다: [서, 동, 북, 남, 높이]
	for k: Array in [[-11.95,-9.9,-5.,-3.20,0.],[-14.75,-13.42,-4.72,-2.92,0.],[-15.05,-14.7,-4.75,-4.2,0.]]: town.lanes.blocks.append(k)

func high_d(z: float) -> float: return lerpf(ROOF_D[4],ROOF_D[5],(ROOF_D[2]-z)/(ROOF_D[2]-ROOF_D[3]))
func roof_d() -> void:
	var w: float = ROOF_D[0]
	var e: float = ROOF_D[1]
	var s_: float = ROOF_D[2]
	var n: float = ROOF_D[3]
	# 물결판. 한 골마다 오르내린다
	var step := (e-w)/46.
	for i in 46:
		var a := w+i*step
		var b := a+step
		var ya := .022 if i%2 else -.022
		var v := [Vector3(a,high_d(n)+ya,n-.15),Vector3(b,high_d(n)-ya,n-.15),Vector3(b,high_d(s_)-ya,s_+.18),Vector3(a,high_d(s_)+ya,s_+.18)]
		var t := [Vector2(a+17.,0.),Vector2(b+17.,0.),Vector2(b+17.,6.3),Vector2(a+17.,6.3)]
		kit.quad("dn_wave",v,t)
		kit.quad("dn_wave",[v[1],v[0],v[3],v[2]],[t[1],t[0],t[3],t[2]])
	# 가로 도리와 세로 보
	for i in 7:
		var z := lerpf(s_-.05,n+.05,i/6.)
		kit.beam("br_rim",Vector3(w,high_d(z)-.09,z),Vector3(e,high_d(z)-.09,z),.06,.08)
	for x: float in [-15.9,-14.86,-11.74,-10.18]: kit.beam("br_rim",Vector3(x,high_d(s_)-.19,s_),Vector3(x,high_d(n)-.19,n),.09,.12)
	# 빗물받이와 내림관
	kit.beam("pk_tin",Vector3(w,high_d(s_)-.10,s_+.24),Vector3(e,high_d(s_)-.13,s_+.24),.12,.07)
	# 기둥: 두 줄 쇠를 지그재그로 엮은 것
	for x: float in [-14.88,-11.70]:
		for z: float in [-5.32,-8.95]:
			var top := high_d(z)-.24
			for d: float in [-.07,.07]: kit.beam("br_rim",Vector3(x,.0,z+d),Vector3(x,top,z+d),.05,.03)
			var k := int(top/.30)
			for i in k: stick("br_rim",Vector3(x,i*.30+.06,z+(-.07 if i%2 else .07)),Vector3(x,i*.30+.36,z+(.07 if i%2 else -.07)),.016)
			kit.stand(Vector3(x,0.,z),0.)
			kit.box("mw_cope",-.12,.12,.0,.07,-.15,.15)
			for side: float in [-1.,1.]: kit.beam("br_rim",Vector3(x,top-.55,z),Vector3(x+side*.5,top+.04,z),.04,.04)
	# 형광등
	for z: float in [-4.7,-7.6]:
		kit.stand(Vector3(-13.28,high_d(z)-.34,z),0.)
		kit.box("sl_ivory",-.62,.62,.05,.10,-.07,.07)
		kit.box("dn_tube",-.58,.58,.0,.04,-.02,.02)
		for u: float in [-.5,.5]: stick("bw_dark",kit.p(u,.10,.0),kit.p(u,.26,.0),.012)
	town.lamp(Vector3(-13.28,4.2,-4.9),"ffe9c4",1.5,5.2)

func wall_d() -> void:
	kit.stand(Vector3(0.,0.,W_D),0.)
	var u0 := -11.74
	var u1 := -10.16
	kit.box("dn_wall",u0,u1,.0,2.32,.0,.10)
	board("dn_wall",Rect2(u0,.0,u1-u0,2.32),-.004)
	kit.box("mw_cope",u0-.04,u1+.03,2.32,2.38,-.04,.14)
	kit.box("wb_pine",u0+.34,u1-.05,2.12,2.15,-.05,.0)
	# 벽보. 오래된 것 위에 새것이 겹친다
	for k: Array in [["dn_film",-11.34,1.34,.40,.02],["dn_abacus",-11.38,.86,.27,-.03],["ub_post",-11.05,.80,.31,.0],["dn_clean",-10.53,1.30,.30,-.01],["dn_duty",-10.46,.98,.26,.02],["dn_lost",-10.91,1.36,.33,.0]]:
		var z: Vector2 = town.extent(k[0])
		var w: float = k[3]
		var h := w*z.y/z.x
		if k[0]=="dn_lost":
			h = .46
			w = h*z.x/z.y
		var c: Vector3 = kit.p(k[1]+w*.5,k[2]+h*.5,-.012-.002*dice.randf())
		var x: Vector3 = (kit.right+Vector3.UP*k[4]).normalized()
		var y: Vector3 = kit.deep.cross(x).normalized()
		if y.y<0.: y = -y
		town.face(k[0],c-x*w*.5+y*h*.5,x,-y,Vector2(w,h),Vector2.ZERO,null,Vector2i.ONE,true)
	# 소화기 통
	kit.box("pz_red",-11.69,-11.43,.72,1.30,-.13,-.005)
	board("dn_fire",Rect2(-11.69,.72,.26,.58),-.136)
	# 반장님 자전거의 짐: 말아 둔 벽보와 풀
	life.later.append(["dn_warden_paste",Vector3(-10.84,.0,-3.52),PI])
	(town.loose("plant1",Vector3(-11.60,.0,-3.74)) as Node3D).scale = Vector3.ONE*.62

func floor_d() -> void:
	var v := [Vector3(-14.62,.022,-5.0),Vector3(-11.93,.022,-5.0),Vector3(-11.93,.022,-3.92),Vector3(-14.62,.022,-3.92)]
	kit.quad("dn_mosaic",v,v.map(func(o: Vector3) -> Vector2: return Vector2(o.x+15.,o.z+6.)))
	kit.stand(Vector3.ZERO,0.)
	kit.flat("dn_grate",-13.45,-11.95,3.46,3.90,.026)
	for k: Array in [[-13.49,-11.91,3.42,3.46],[-13.49,-11.91,3.90,3.94]]: kit.box("sl_grey",k[0],k[1],.0,.032,k[2],k[3])

# 가게 배달에 쓰는 낡은 초록 스쿠터. 뒤가 거리 쪽이다
func scooter_d() -> void:
	kit.stand(Vector3(-14.36,.0,-3.86),.07)      # u 가 너비, d 가 앞쪽
	var tilt := .035
	for d: float in [-.60,.62]:
		var c: Vector3 = kit.p(.0,.21,d)
		wheel("pk_tire",c,kit.deep,Vector3.UP,.185,.085,0)
		wheel("sl_grey",c,kit.deep,Vector3.UP,.10,.05,3)
	# 몸: 옆에서 본 단면을 너비만큼 밀어낸다 [d, 높이, 반너비]
	var tail := [[-.80,.50,.07],[-.74,.66,.11],[-.40,.70,.15],[-.06,.68,.14],[.02,.34,.15]]
	var low := [[-.80,.44,.07],[-.70,.38,.11],[-.40,.34,.15],[-.06,.28,.15],[.02,.24,.15]]
	for i in tail.size()-1:
		var a: Array = tail[i]
		var b: Array = tail[i+1]
		var c: Array = low[i]
		var e: Array = low[i+1]
		for side: float in [-1.,1.]: skin_d("dn_scoot",[kit.p(side*a[2],a[1],a[0]),kit.p(side*b[2],b[1],b[0]),kit.p(side*e[2],e[1],e[0]),kit.p(side*c[2],c[1],c[0])],kit.right*side)
		skin_d("dn_scoot",[kit.p(-a[2],a[1],a[0]),kit.p(-b[2],b[1],b[0]),kit.p(b[2],b[1],b[0]),kit.p(a[2],a[1],a[0])],Vector3.UP)
	skin_d("dn_scoot",[kit.p(-.07,.50,-.80),kit.p(.07,.50,-.80),kit.p(.07,.44,-.80),kit.p(-.07,.44,-.80)],-kit.deep)
	kit.box("bw_dark",-.13,.13,.70,.775,-.62,-.02)      # 안장
	kit.box("sl_grey",-.16,.16,.20,.25,-.02,.42)      # 발판
	# 앞 가리개와 손잡이
	skin_d("dn_scoot",[kit.p(-.19,.72,.40),kit.p(.19,.72,.40),kit.p(.15,.24,.46),kit.p(-.15,.24,.46)],-kit.deep)
	skin_d("dn_scoot",[kit.p(-.19,.72,.41),kit.p(.19,.72,.41),kit.p(.15,.24,.47),kit.p(-.15,.24,.47)],kit.deep)
	skin_d("dn_scoot",[kit.p(-.11,.50,.50),kit.p(.11,.50,.50),kit.p(.10,.40,.84),kit.p(-.10,.40,.84)],Vector3.UP)
	for side: float in [-1.,1.]: skin_d("dn_scoot",[kit.p(side*.11,.50,.50),kit.p(side*.10,.40,.84),kit.p(side*.10,.33,.84),kit.p(side*.11,.38,.50)],kit.right*side)
	stick("sl_grey",kit.p(.0,.26,.60),kit.p(.0,.92,.36),.05)
	kit.box("dn_scoot",-.13,.13,.84,.98,.30,.44)
	stick("bw_dark",kit.p(-.31,.95+tilt,.30),kit.p(.31,.95-tilt,.30),.034)
	for side: float in [-1.,1.]:
		stick("bw_dark",kit.p(side*.20,.97,.34),kit.p(side*.27,1.16,.34),.012)
		kit.box("bw_dark",side*.28-.055,side*.28+.055,1.13,1.22,.33,.35)
		kit.box("pz_red" if false else "gk_paint3",side*.10-.03,side*.10+.03,.50,.55,-.80,-.74)
	kit.box("pz_red",-.05,.05,.53,.60,-.815,-.76)      # 뒷등
	board("dn_plate",Rect2(-.09,.33,.18,.09),-.83)
	stick("sl_grey",kit.p(.17,.24,-.10),kit.p(.19,.28,-.80),.05)
	stick("bw_dark",kit.p(-.08,.26,-.16),kit.p(-.22,.01,-.20),.02)
	# 안장의 고양이
	var cat: Node3D = town.loose("cat2",kit.p(.0,.765,-.34))
	cat.scale = Vector3.ONE*.82
	life.later.append(["dn_girl_stroke",kit.p(.54,.0,-.30),-PI*.5+.07])
func skin_d(title: String,v: Array,out: Vector3) -> void:
	if (v[1]-v[0]).cross(v[2]-v[0]).dot(out)>0.: v = [v[1],v[0],v[3],v[2]]
	var w: float = v[0].distance_to(v[1])
	var h: float = v[1].distance_to(v[2])
	kit.quad(title,v,[Vector2(0,0),Vector2(w,0),Vector2(w,h),Vector2(0,h)])

func signs_d() -> void:
	# 지붕 앞 들보에 매단 길 안내
	kit.stand(Vector3(0.,0.,-3.40),0.)
	kit.box("bw_dark",-14.22,-12.34,4.02,4.53,.005,.03)
	board("dn_steps",Rect2(-14.22,4.02,1.88,.4976),.0)
	for u: float in [-14.0,-12.56]: stick("bw_dark",kit.p(u,4.52,.015),kit.p(u,5.05,.015),.016)
	# 난간 끝의 부탁 말씀, 붕어빵집의 칠판
	kit.stand(Vector3(0.,0.,-4.72),0.)
	board("dn_push",Rect2(-12.28,.78,.62,.186),-.0)
	kit.box("bw_dark",-12.28,-11.66,.78,.966,.004,.02)
	kit.stand(Vector3(-16.02,0.,0.),PI*.5)
	kit.box("wb_pine",3.44,3.86,.02,.62,-.09,-.06)
	board("dn_chalk",Rect2(3.44,.02,.42,.60),-.095)
	# 동쪽 기둥의 건널목 표지
	kit.stand(Vector3(-10.05,0.,-2.98),0.)
	kit.box("sl_grey",-.27,.27,2.72,3.26,.01,.03)
	board("dn_cross",Rect2(-.27,2.72,.54,.54),.0)
