extends "res://pixel/QuietBath.gd"
# 두부 가게 동쪽의 네거리(QuietLife.gd 가 부른다). 비탈길이 두 계단과 만난다: 위로는 학교로 오르는 계단, 아래로는 큰길까지 내려가는 계단 골목.
# 모퉁이의 빈터에는 집을 짓지 않는다. 오르내리다 쉬는 자리라 걸터앉을 돌과 물 펌프만 둔다. 돌담 e(산 쪽), f·g(빈터의 축대)는 Midway1.gd 가 쌓는다.
const A := -58.45          # 계단 골목의 서쪽 끝(축대 앞면)
const B := -56.25          # 동쪽 끝
const TOP_ := -67.32       # 골목의 첫 단
const STEPS_ := 16
const RUN_ := .41
const LOWER := 11.76       # 옛 골목과 만나는 높이(z -60.76)
const BACK_ := -63.4       # 빈터의 뒤 끝
const FLAT := 14.88        # 빈터의 높이
const YARD_Y := [[-60.9,16.05],[-60.2,16.05],[-59.1,15.99],[-58.2,15.93],[-57.,15.93],[-55.8,15.97],[-55.,16.0]]
const FOOT := -70.42
const RISE := 7
const HEAD := 14.63

static func climb(z: float) -> float: return 14.93+(16.03-14.93)*clampf(ceilf((FOOT-z)/.24),0.,RISE)/RISE
static func down(z: float) -> float: return HEAD-(HEAD-LOWER)*clampf(floorf((z-TOP_)/RUN_)+1.,0.,STEPS_)/STEPS_
# 빈터의 바닥. 앞 한 걸음은 길의 기울기를 따르고 안은 평평하다
static func flat_y(x: float,z: float) -> float:
	var way: GDScript = load("res://pixel/Midway1.gd")
	return lerpf(way.road(x),FLAT,smoothstep(0.,1.1,z-way.sea(x)))+.004

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 515
	start(life.village,Vector3.ZERO,PI)      # u 는 서쪽(x = -u), d 는 z
	school()
	seam()
	alley_()
	rest()

func at(x: float,y: float,z: float) -> Vector3: return Vector3(x,y,z)

# --- 위로: 학교로 오르는 계단. 돌담 위에 누가 심어 둔 레몬나무 세 그루 ---------------------------------------------------
func school() -> void:
	var a: float = -midway.STAIR[1]
	var b: float = -midway.STAIR[0]
	for i in 2:      # 도랑을 건너는 돌판 두 장. 길의 기울기를 따른다
		var p: float = lerpf(a,b,i*.5)+.01
		var q: float = lerpf(a,b,i*.5+.5)-.01
		var y0: float = midway.road(-p)+.035
		var y1: float = midway.road(-q)+.035
		var z0: float = midway.hill(-p)
		var z1: float = midway.hill(-q)
		kit.quad("ot_granite",[at(-p,y0,z0+.46),at(-q,y1,z1+.46),at(-q,y1,z1-.10),at(-p,y0,z0-.10)],[Vector2(p,.56),Vector2(q,.56),Vector2(q,0),Vector2(p,0)])
		kit.quad("ot_granite",[at(-q,y1,z1+.46),at(-p,y0,z0+.46),at(-p,y0-.08,z0+.46),at(-q,y1-.08,z1+.46)],[Vector2(q,0),Vector2(p,0),Vector2(p,.08),Vector2(q,.08)])
	for i in RISE:      # 디딤면은 시멘트, 가장자리는 닳은 돌
		var y := climb(FOOT-i*.24-.1)
		var z := FOOT-i*.24
		kit.box("hu_conc",a,b,y-.6,y,z-.26,z)
		kit.box("mw_cope",a,b,y-.05,y+.004,z-.05,z+.018)
	for k: Array in [[58.95,a],[b,60.9]]:      # 계단 양옆의 담. 앞면은 돌담과 나란하다
		kit.box("hu_conc",k[0],k[1],14.3,16.12,-72.12,-70.36)
		kit.box("mw_cope",k[0]-.025,k[1]+.025,16.12,16.19,-72.12,-70.28)
	rail_([at(-a+.09,16.17,-70.46),at(-a+.09,16.17,-71.95)],.80)
	# 돌담 위의 윗마당. 옛 마당과 높이를 맞춰 잇는다
	var xs := [-58.95,-58.2,-57.,-55.8,-55.]
	for i in xs.size()-1:
		var p: float = xs[i]
		var q: float = xs[i+1]
		kit.quad("vg_conc",[at(p,midway.along(YARD_Y,p),-72.12),at(q,midway.along(YARD_Y,q),-72.12),at(q,15.94,midway.hill(q)-.2),at(p,15.95,midway.hill(p)-.2)],[Vector2(p,0),Vector2(q,0),Vector2(q,2.),Vector2(p,2.)])
	for i in 9:
		var x := dice.randf_range(-58.8,-55.3)
		town.loose("mw_weed%d"%(dice.randi()%4),at(x,15.93,midway.hill(x)-.30)).scale = Vector3.ONE*dice.randf_range(.5,.9)

	citrus(at(-57.75,15.93,-71.05),2.35,.88,1)
	citrus(at(-56.05,15.95,-71.15),2.0,.74,0)
	citrus(at(-61.75,16.0,-72.35),2.2,.80,0)

func poly_soil(o: Vector3) -> void:
	for i in 12:
		var a := TAU*i/12.
		var b := TAU*(i+1)/12.
		var v := [o+Vector3(0,.03,0),o+Vector3(cos(a)*.44,.025,sin(a)*.44),o+Vector3(cos(b)*.44,.025,sin(b)*.44)]
		kit._tri("ot_soil",v,v.map(func(q: Vector3) -> Vector2: return Vector2(q.x-o.x+.5,q.z-o.z+.5)),Vector3.UP)

# 레몬나무: 낮게 갈라진 줄기에 윤나는 짙은 잎. 유월이라 열매는 거의 푸르고 노란 것은 ripe 알뿐이다
func citrus(o: Vector3,high: float,r: float,ripe: int) -> void:
	poly_soil(o)
	for i in 9:
		var a := TAU*i/9.
		kit.turn("ot_granite",o+Vector3(cos(a),0.,sin(a))*.46,[[.07,.0],[.055,.10],[-.05,.13]],6)
	var fork := o+Vector3(.05,high*.30,.03)
	stick("cf_beam",o,fork,.085)
	var tips := []
	for i in 5:
		var a := TAU*i/5.+dice.randf()*.6
		var tip := fork+Vector3(cos(a)*r*.55,high*dice.randf_range(.26,.44),sin(a)*r*.55)
		stick("cf_beam",fork,tip,.045)
		tips.append(tip)
	var mid := o+Vector3.UP*high*.66
	for i in int(2300*r*r):
		var n := Vector3(dice.randfn(),dice.randfn(),dice.randfn()).normalized()
		var lump := 1.+.16*sin(n.x*6.+o.x)*cos(n.z*5.)+.10*sin(n.y*7.)
		var p := mid+n*Vector3(r,high*.36,r)*lump*sqrt(dice.randf_range(.30,1.))
		var way := (n+Vector3(dice.randfn(),dice.randfn()-.3,dice.randfn())*.5).normalized()
		var side := way.cross(Vector3.UP if absf(way.y)<.9 else Vector3.RIGHT).normalized().rotated(way,dice.randfn()*.7)*.032
		kit.quad("ot_leaf_hydra" if i%4 else "ot_leaf_camellia",[p+way*.10-side,p+way*.10+side,p+side*.7,p-side*.7],[Vector2(0,0),Vector2(.08,0),Vector2(.08,.11),Vector2(0,.11)])
	for i in 5+ripe:
		var a := dice.randf()*TAU
		var q := mid+Vector3(cos(a)*r*1.06,high*dice.randf_range(-.26,.12),sin(a)*r*1.06)
		if i>=5: q = mid+Vector3(.25,-high*.10,r*1.10)      # 노란 것은 길에서 보이는 쪽에
		kit.turn("mn_lemon" if i>=5 else "mn_lime",q,[[.055,.0],[.040,.030],[.0,.044],[-.036,.032],[-.056,.0]],7)

# 흰 관 난간. ps 는 밑동
func rail_(ps: Array,high: float,mids := 1) -> void:
	for p: Vector3 in ps:
		stick("mw_pipe",p+Vector3.DOWN*.03,p+Vector3.UP*high,.048)
		stick("mw_rust",p+Vector3.DOWN*.02,p+Vector3.UP*.05,.058)
	for i in ps.size()-1:
		for k in mids+1: stick("mw_pipe",ps[i]+Vector3.UP*high*(1.-k*.45),ps[i+1]+Vector3.UP*high*(1.-k*.45),.042)

# --- 새 바닥과 옛 바닥의 이음: 길을 가로지르는 쇠살 배수구, 담 끝의 시멘트 기둥 ----------------------
func seam() -> void:
	var e: float = midway.hill(-55.1)
	kit.box("hu_conc",54.86,55.24,14.1,16.04,e-.5,e+.09)
	kit.box("mw_cope",54.83,55.27,16.04,16.11,e-.5,e+.12)
	var y: float = midway.road(-55.)
	kit.box("hu_conc",54.80,55.22,14.0,y+.012,e+.09,e+.47)
	kit.quad("pz_grate",[at(-54.84,y+.018,e+.44),at(-55.18,y+.018,e+.44),at(-55.18,y+.018,e+.13),at(-54.84,y+.018,e+.13)],[Vector2(0,0),Vector2(.34,0),Vector2(.34,.22),Vector2(0,.22)])
	kit.box("hu_conc",54.80,55.16,y-.5,y+.004,e+.47,-65.75)
	for i in 5:
		var z0 := lerpf(e+.50,-66.1,i/5.)
		var z1 := lerpf(e+.50,-66.1,(i+1)/5.)
		kit.quad("pz_grate",[at(-54.87,y+.010,z0),at(-54.87,y+.010,z1),at(-55.09,y+.010,z1),at(-55.09,y+.010,z0)],[Vector2(0,0),Vector2(z1-z0,0),Vector2(z1-z0,.22),Vector2(0,.22)])

	# 새 길의 시멘트를 옛 길 위로 들쭉날쭉 덧발라 끝을 흐린다. 높이는 옛 땅을 따른다
	var ends := [.55,1.35,2.10,1.75,2.45,1.15,1.9,.7]
	for i in ends.size():
		var z0 := lerpf(e+.52,-68.35,float(i)/ends.size())
		var z1 := lerpf(e+.52,-68.35,float(i+1)/ends.size())
		var x := -54.80
		while x<-54.80+ends[i]:
			var q := minf(x+.35,-54.80+ends[i])
			var v := [at(x,0.,z0),at(q,0.,z0),at(q,0.,z1),at(x,0.,z1)].map(func(o: Vector3) -> Vector3: return Vector3(o.x,life.village.height(o)+.012,o.z))
			if not v.any(func(o: Vector3) -> bool: return not is_finite(o.y)): kit.quad("mw_road",v,[Vector2(x+70.,z0+72.),Vector2(q+70.,z0+72.),Vector2(q+70.,z1+72.),Vector2(x+70.,z1+72.)])
			x = q
	for i in 14:
		var o := at(dice.randf_range(-54.7,-49.),0.,e+.30+dice.randf()*.12)
		o.y = life.village.height(o+Vector3(0,0,.3))
		if is_finite(o.y): town.loose("mw_weed%d"%(dice.randi()%4),o).scale = Vector3.ONE*dice.randf_range(.3,.6)

# --- 아래로: 큰길로 내려가는 계단 골목 -----------------------------------------------------
func alley_() -> void:
	kit.box("mw_cope",-B,-A,13.9,HEAD+.02,TOP_-.16,TOP_+.01)      # 길과 만나는 첫 돌
	for i in STEPS_:
		var z := TOP_+i*RUN_
		var y := down(z+.1)
		kit.box("hu_conc",-B,-A,y-.5,y,z-.01,z+RUN_-.06)
		var cut := lerpf(-B,-A,.38+.24*(i%2))      # 단 끝의 돌은 두 장. 이음매가 줄지어 서지 않는다
		for k: Array in [[-B,cut-.005],[cut+.005,-A]]: kit.box("mw_cope",k[0],k[1],y-.14,y+.005,z+RUN_-.075,z+RUN_+.012)
		if i%3==1: town.loose("mw_weed%d"%(i%4),at(B-.05-.06*(i%2),y,z+.06)).scale = Vector3.ONE*.7
		if i%4==2: town.loose("mw_weed%d"%((i+1)%4),at(A+.07,y,z+.06)).scale = Vector3.ONE*.8
	# 동쪽: 빗물 도랑과 이웃집 밑의 좁은 화단. 계단을 따라 낮아진다
	for i in 8:
		var z := TOP_+i*RUN_*2.
		var y := down(z+.1)
		kit.box("hu_conc",-B-.12,-B,y-1.1,y+.09,z,z+RUN_*2.)
		kit.box("mw_cope",-B-.13,-B+.01,y+.09,y+.13,z,z+RUN_*2.)
		if i>1: kit.box("ot_soil",-B-1.2,-B-.12,y-1.1,y+.05,z,z+RUN_*2.)
		if i>1 and i%2: for k in 3: town.loose("qt_fern",at(B+.30+dice.randf()*.16,y+.03,z+.15+k*.26)).scale = Vector3.ONE*dice.randf_range(.45,.7)
	# 모퉁이: 이웃집 앞의 시멘트. 전봇대가 여기 선다
	for i in 2:
		var p := lerpf(B,-55.16,i/2.)
		var q := lerpf(B,-55.16,(i+1)/2.)
		kit.quad("hu_conc",[at(p,midway.road(p)+.004,-65.65),at(q,midway.road(q)+.004,-65.55),at(q,midway.road(q)+.004,midway.sea(q)-.02),at(p,midway.road(p)+.004,midway.sea(p)-.02)],[Vector2(p,0),Vector2(q,0),Vector2(q,1.7),Vector2(p,1.7)])
	# 축대 뒤의 비탈. 옛 땅과 새 땅 사이의 틈을 메운다
	var low := [[-62.7,13.26],[-61.8,13.24],[-61.,13.08],[-60.2,12.69],[-59.4,12.32],[-58.6,11.94],[-58.2,11.80]]
	for i in low.size()-1:
		var p: Array = low[i]
		var q: Array = low[i+1]
		kit.quad("ot_soil",[at(p[0],p[1]+.45,BACK_),at(q[0],q[1]+.55,BACK_),at(q[0],q[1]-.03,-60.45),at(p[0],p[1]-.03,-60.45)],[Vector2(p[0]+70.,0),Vector2(q[0]+70.,0),Vector2(q[0]+70.,3.),Vector2(p[0]+70.,3.)])
	kit.box("hu_conc",57.9,59.0,10.6,11.70,-61.1,-60.1)
	for i in 16:
		var x := dice.randf_range(-62.2,-58.8)
		var t := dice.randf()
		town.loose("qt_fern" if i%3 else "mw_weed1",at(x,midway.along(low,x)+.42-.44*t,lerpf(BACK_+.1,-60.6,t))).scale = Vector3.ONE*dice.randf_range(.6,1.1)
	# 축대 위를 따라 내려가는 난간
	var ps := []
	for i in 5: ps.append(at(A-.13,14.97,lerpf(TOP_+.55,BACK_-.14,i/4.)))
	rail_(ps,.80)
	rail_([ps[-1],at(-60.1,14.97,BACK_-.14),at(-61.75,14.97,BACK_-.14)],.80)
	var hold := []
	for i in 4:
		var z := TOP_+.3+i*2.0
		hold.append(at(B-.06,down(z)+.0,z))
	rail_(hold,.84,0)

# --- 모퉁이의 빈터: 흙바닥에 납작돌 몇, 걸터앉을 돌, 물 펌프 --------------------------------------
func rest() -> void:
	var zs := [0.,.35,.7,1.1,2.2,3.92]
	var xs := [-62.2,-61.3,-60.6,-59.8,-59.1,A-.22]
	for i in xs.size()-1:
		for j in zs.size()-1:
			var v := []
			for k: Array in [[i,j+1],[i+1,j+1],[i+1,j],[i,j]]:
				var x: float = xs[k[0]]
				var z: float = minf(midway.sea(x)-.02+zs[k[1]],BACK_-.2)
				v.append(at(x,flat_y(x,z),z))
			kit.quad("mw_yard",v,v.map(func(q: Vector3) -> Vector2: return Vector2(q.x+70.,q.z+80.)))
	kit.box("hu_conc",-A,-A+.24,14.3,14.97,TOP_,BACK_)      # 축대의 마감 안쪽
	kit.box("hu_conc",-A,62.0,14.3,14.97,BACK_-.24,BACK_)
	# 길에서 펌프로 가는 납작돌
	for k: Array in [[-59.35,-67.05,.30],[-59.75,-66.45,.27],[-60.15,-65.85,.29],[-59.35,-65.75,.24]]:
		var o: Vector3 = at(k[0],flat_y(k[0],k[1]),k[1])
		var ring := []
		for i in 8:
			var r: float = k[2]*(1.+.13*sin(i*2.3+k[0]*9.)+.07*sin(i*4.1))
			ring.append(o+Vector3(cos(TAU*i/8.)*r*1.15,.022,sin(TAU*i/8.)*r))
		for i in range(1,7): kit._tri("mw_cope",[ring[0],ring[i],ring[i+1]],[ring[0],ring[i],ring[i+1]].map(func(q: Vector3) -> Vector2: return Vector2(q.x-o.x+2.,(q.z-o.z)*.5+.25)),Vector3.UP)
		for i in 8: kit.quad("ot_granite",[ring[(i+1)%8],ring[i],ring[i]+Vector3.DOWN*.05,ring[(i+1)%8]+Vector3.DOWN*.05],[Vector2(0,0),Vector2(.2,0),Vector2(.2,.05),Vector2(0,.05)])
	# 걸터앉는 돌: 받침 둘에 얹은 긴 돌. 앉는 데가 닳아 둥글다. 골목 아래와 바다를 등지지 않게 축대 쪽을 본다
	var y := FLAT
	for z: float in [-65.35,-64.25]: kit.box("ot_granite",59.02,59.38,y-.05,y+.27,z-.13,z+.13)
	kit.box("ot_granite",58.96,59.44,y+.27,y+.40,-65.62,-63.98)
	kit.box("mw_cope",58.98,59.42,y+.395,y+.412,-65.58,-64.02)
	pump(at(-60.55,y,-64.65))
	# 두부 가게의 가스통이 서는 턱
	for k in 2:
		var o := Transform3D(Basis(Vector3.UP,atan2(.2236,-.9747)),Vector3(-61.07,0.,-66.93))*Vector3(-.24,0.,-(1.2+k*.42))
		kit.turn("hu_conc",at(o.x,0.,o.z),[[15.505,.0],[15.505,.24],[14.6,.25]],8)
	for k: Array in [[-61.55,-64.2],[-61.35,-65.0],[-60.2,-63.75],[-58.8,-63.72],[-58.78,-66.5],[-61.0,-66.0]]:      # 풀은 담과 만나는 가장자리에만
		for i in 3: town.loose("mw_weed%d"%(dice.randi()%4),at(k[0]+dice.randfn()*.10,y,k[1]+dice.randfn()*.08)).scale = Vector3.ONE*dice.randf_range(.6,1.1)

# 손으로 누르는 물 펌프. 시멘트 물받이와 양동이
func pump(o: Vector3) -> void:
	var was: Array = [kit.zero,kit.right,kit.deep]
	kit.stand(o,PI*.72)
	kit.box("hu_conc",-.42,.42,-.05,.10,-.78,.30)
	for q: Array in [[-.42,-.34,-.78,.30],[.34,.42,-.78,.30],[-.42,.42,-.78,-.70],[-.42,.42,.22,.30]]: kit.box("mw_cope",q[0],q[1],.10,.18,q[2],q[3])
	kit.flat("kg_water0",-.34,.34,-.70,.22,.118)
	kit.turn("cf_iron",kit.p(0.,.10,.05),[[.42,.0],[.42,.055],[.04,.055],[.03,.11],[.0,.11]],10)
	kit.turn("pz_green",kit.p(0.,.50,.05),[[.44,.0],[.44,.10],[.41,.11],[.38,.085],[.05,.085],[.02,.11],[.0,.11]],12)
	stick("pz_green",kit.p(0.,.74,.0),kit.p(0.,.72,-.26),.062)
	stick("pz_green",kit.p(0.,.735,-.24),kit.p(0.,.63,-.27),.056)
	life.cloth("sl_ivory",kit.p(-.032,.66,-.30),kit.right,Vector3.DOWN,Vector2(.064,.13))      # 주둥이에 묶은 헝겊
	stick("cf_iron",kit.p(0.,.90,.05),kit.p(0.,1.10,.05),.026)
	stick("cf_iron",kit.p(0.,.92,.13),kit.p(0.,1.08,.15),.030)
	stick("cf_iron",kit.p(0.,1.10,.03),kit.p(0.,1.02,.36),.030)
	stick("cf_iron",kit.p(0.,1.02,.36),kit.p(0.,.66,.56),.030)
	stick("cf_beam",kit.p(0.,.74,.52),kit.p(0.,.62,.585),.040)
	tub("sl_grey",kit.p(.10,.12,-.50),.135,.22,.76)
	kit.flat("kg_water0",.02,.18,-.58,-.42,.29)
	kit.zero = was[0]
	kit.right = was[1]
	kit.deep = was[2]
