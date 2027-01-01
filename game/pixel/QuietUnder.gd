extends "res://pixel/QuietCycle.gd"
# 육교 밑(QuietLife.gd 가 부른다). 사진처럼 시장 쪽에 넓은 보도와 흰 가드레일을 두고, 철길 쪽 보도는 육교에 가까워지며 넓어진다.
# 차로: 시장 어귀 앞은 셋(철길 쪽 둘, 시장 쪽 하나)이고, 바깥 차로가 좁아져 육교 밑부터 둘이 된다. 찻길 안에는 기둥이 없다.
# 계단 밑은 비를 맞지 않는 데라 해가 기울면 라멘 수레가 선다. 양옆은 붕어빵집과 오락실의 뒤: 밀가루 포대와 팥 깡통, 고치다 만 오락기.
const CURB_U := [[-20.05,-12.3],[-20.5,-13.6],[-20.3,-15.2],[-19.5,-16.4],[-18.0,-17.3],[-13.3,-18.5],[-8.,-19.55],[-4.,-20.1],[-1.6,-19.9],[.6,-18.9],[2.6,-17.4],[4.1,-16.1]]
const BACK_U := [[3.6,-15.65],[-3.9,-14.35],[-3.9,-10.0],[-20.05,-10.0]]
const Bridge := preload("res://pixel/QuietBridge.gd")
const SEA_U := -10.2      # 이보다 남쪽은 상점가의 땅
const AT_U := Vector2(-13.3,-14.55)      # 수레 앞판의 한가운데. 손님은 길을 등진다
static var low_u := {}
static func ring_u() -> PackedVector2Array: return PackedVector2Array((CURB_U+BACK_U).map(func(k: Array) -> Vector2: return Vector2(k[0],k[1])))
static func old_u(x: float,z: float) -> float:      # 재어 둔 옛 땅
	var i := floori(x)
	var j := floori(z)
	var at := func(a: int,b: int) -> float: return low_u.get(Vector2i(a,b),.35)
	return lerpf(lerpf(at.call(i,j),at.call(i+1,j),x-i),lerpf(at.call(i,j+1),at.call(i+1,j+1),x-i),z-j)
static func lie_u(x: float,z: float) -> float:      # 차도에서 한 턱 높고, 가게 뒤로 가면 시장 바닥까지 내려간다
	var flat := old_u(x,minf(z,-14.5))+.13
	return lerpf(flat,.03,smoothstep(-12.2,SEA_U,z)) if z>-14.5 else flat
static func step_u(x: float,z: float) -> float:
	if z>SEA_U or x<-20.6 or x>4.2 or z<-20.2: return NAN
	return lie_u(x,z) if Geometry2D.is_point_in_polygon(Vector2(x,z),ring_u()) else NAN
static func survey_u(village: Object) -> void:
	for x in range(-23,7):
		for z in range(-23,-9):
			var y: float = village.height(Vector3(x,1.6,z))
			if is_finite(y) and y<1.2 and z<-12: low_u[Vector2i(x,z)] = y
	for turn in 10:
		var more := {}
		for x in range(-23,7):
			for z in range(-23,-9):
				if Vector2i(x,z) in low_u: continue
				var sum := 0.
				var n := 0
				for d: Vector2i in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
					if Vector2i(x,z)+d in low_u:
						sum += low_u[Vector2i(x,z)+d]
						n += 1
				if n: more[Vector2i(x,z)] = sum/n
		low_u.merge(more)

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 2323
	start(life.village,Vector3.ZERO,0.)
	survey_u(life.village)
	var node := Node3D.new()
	node.name = "under"
	var was: Array = [town.stage,town.bins]
	was[0].add_child(node)
	town.stage = node
	town.bins = {}
	walk_u()
	guard_u()
	north_n()
	pier_u()
	cart_u()
	sweet_u()
	games_u()
	bikes_u()
	green_u()
	town.pack()
	for k: Node in node.get_children():
		if k.name in ["ub_pave","br_walk"]: (k as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	town.stage = was[0]
	town.bins = was[1]
	for title: String in leaf_p: life.quiet.scatter(title,leaf_p[title],false)
func s(x: float,z: float,y := 0.) -> Vector3: return Vector3(x,lie_u(x,z)+y,z)

func walk_u() -> void:
	lay_c("ub_pave",ring_u(),func(x: float,z: float) -> float: return lie_u(x,z))
	for i in CURB_U.size()-1:
		var a := Vector2(CURB_U[i][0],CURB_U[i][1])
		var b := Vector2(CURB_U[i+1][0],CURB_U[i+1][1])
		var n := ceili(a.distance_to(b)/.95)
		for j in n:      # 한 장씩 놓은 경계석
			var p := a.lerp(b,(j+.012)/n)
			var q := a.lerp(b,(j+.988)/n)
			kit.stand(s(p.x,p.y),atan2(-(q-p).y,(q-p).x))
			kit.beam("mw_cope",s(p.x,p.y,-.075),s(q.x,q.y,-.075),.19,.17)
		# 차도의 흰 가장자리 줄과 빗물받이
		var out := (b-a).normalized().orthogonal()
		if out.y>0.: out = -out
		for j in n:
			var p := a.lerp(b,float(j)/n)+out*.42
			var q := a.lerp(b,float(j+1)/n)+out*.42
			var v := [q+out*.07,q-out*.07,p-out*.07,p+out*.07].map(func(o: Vector2) -> Vector3: return Vector3(o.x,old_u(o.x,o.y)+.035,o.y))
			if (v[1]-v[0]).cross(v[2]-v[0]).y>0.: v = [v[1],v[0],v[3],v[2]]
			if i>2: kit.quad("vg_line",v,[Vector2(0,0),Vector2(.14,0),Vector2(.14,.9),Vector2(0,.9)])

# 물결 모양 철판 두 줄의 흰 가드레일
func guard_u() -> void:
	var ps := []
	for i in range(0,CURB_U.size()-1):
		var a := Vector2(CURB_U[i][0],CURB_U[i][1])
		var b := Vector2(CURB_U[i+1][0],CURB_U[i+1][1])
		var n := maxi(1,roundi(a.distance_to(b)/1.1))
		for j in n: ps.append(a.lerp(b,float(j)/n))
	for i in ps.size()-1:
		var a: Vector2 = ps[i]
		var b: Vector2 = ps[i+1]
		if a.x>-11.2 and a.x<-8.9: continue      # 짐을 내리는 틈
		var n := (b-a).normalized().orthogonal()
		if n.y<0.: n = -n
		var p := s(a.x,a.y)+Vector3(n.x,0.,n.y)*.26
		var q := s(b.x,b.y)+Vector3(n.x,0.,n.y)*.26
		kit.stand(p,atan2(-(q-p).z,(q-p).x))
		kit.turn("pz_ivory",p+Vector3.UP*.0,[[.80,.0],[.80,.045],[-.05,.05]],8)
		if b.x>-11.2 and b.x<-8.9: continue
		var long := p.distance_to(q)
		# 앞으로 두 번 불룩한 단면
		var cut := [[.76,.045],[.69,.10],[.62,.10],[.58,.06],[.54,.10],[.47,.10],[.40,.045]]
		for k in cut.size()-1:
			var hi: Array = cut[k]
			var lo: Array = cut[k+1]
			var v := [p+Vector3.UP*hi[0]+kit.deep*hi[1],q+Vector3.UP*hi[0]+kit.deep*hi[1],q+Vector3.UP*lo[0]+kit.deep*lo[1],p+Vector3.UP*lo[0]+kit.deep*lo[1]]
			var t := [Vector2(0,(.76-hi[0])*.95),Vector2(long,(.76-hi[0])*.95),Vector2(long,(.76-lo[0])*.95),Vector2(0,(.76-lo[0])*.95)]
			kit.quad("ub_beam",v,t)
			kit.quad("ub_beam",[v[1],v[0],v[3],v[2]],[t[1],t[0],t[3],t[2]])

# --- 차로와 철길 쪽 보도 -----------------------------------------------------------
# 철길 쪽의 길가 선(village_gear.json)에서 시장 쪽으로 f 만큼 들어온 자리로 적는다
const WALL_N := [-30.,-17.4]      # 낮은 시멘트 담의 서쪽 끝과 동쪽 끝. 그 동쪽은 철망 울타리
const SIDE_N := Vector3(.2,0.,.98)
const LAST_N := 40.      # 보도를 까는 동쪽 끝
static var line_n_: Array = []
static func line_n(x: float) -> Vector3:
	if not line_n_:
		var most: Array = []
		for k: Array in JSON.parse_string(FileAccess.get_file_as_string("res://pixel/village_gear.json")).lines:
			if k[0][0]<-70. and k.size()>most.size(): most = k
		line_n_ = most.map(func(k: Array) -> Vector3: return Vector3(k[0],k[1],k[2]))
	for i in line_n_.size()-1:
		if line_n_[i+1].x>=x: return line_n_[i].lerp(line_n_[i+1],clampf((x-line_n_[i].x)/maxf(line_n_[i+1].x-line_n_[i].x,.001),0.,1.))
	return line_n_[-1]
static func off_n(x: float,f: float,y := 0.) -> Vector3: return line_n(x)+SIDE_N*f+Vector3.UP*y
static func kerb_n(x: float) -> float: return lerpf(-.45,1.8,smoothstep(-28.,-14.5,x))      # 보도의 턱
static func orange_n(x: float) -> float: return lerpf(4.8,5.6,smoothstep(-30.,-14.5,x))      # 중앙선
static func dash_n(x: float) -> float: return maxf(2.2,kerb_n(x)+.85)      # 바깥 차로의 점선. 차로가 없어지면 가장자리 줄이 된다
static var ring_n_ := PackedVector2Array()
static func ring_n() -> PackedVector2Array:
	if not ring_n_:
		for i in range(-29,int(LAST_N)+1):
			var o := off_n(i,kerb_n(i))
			ring_n_.append(Vector2(o.x,o.z))
		for i in range(int(LAST_N),-30,-1):
			var o := off_n(i,-.98)
			ring_n_.append(Vector2(o.x,o.z))
	return ring_n_
static func step_n(x: float,z: float) -> float:
	if x<-29.5 or x>LAST_N: return NAN
	var f := (z-line_n(x).z)/.98
	if f<-1.1 or f>2.2 or not Geometry2D.is_point_in_polygon(Vector2(x,z),ring_n()): return NAN
	if Vector2(x,z).distance_to(Bridge.PIER_)<.68 or f<-.72: return -INF
	return line_n(x).y+.17
func north_n() -> void:
	lay_c("br_walk",ring_n(),func(x: float,_z: float) -> float: return line_n(x).y+.17)
	for i in range(-29,int(LAST_N)):      # 한 장씩 놓은 경계석
		var a := off_n(i,kerb_n(i),.085)
		var b := off_n(i+1,kerb_n(i+1),.085)
		kit.stand(a,atan2(-(b-a).z,(b-a).x))
		kit.beam("mw_cope",a.lerp(b,.008),b.lerp(a,.008),.21,.19)
	# 원본처럼 육교 못 미쳐까지는 낮은 시멘트 담, 그 밑에 도랑 뚜껑
	var x: float = WALL_N[0]
	while x<WALL_N[1]-.1:
		var e := minf(x+2.1,WALL_N[1])
		var a := off_n(x,-1.02,.30)
		var b := off_n(e,-1.02,.30)
		kit.stand(a,atan2(-(b-a).z,(b-a).x))
		kit.beam("hu_conc",a,b.lerp(a,.004),1.06,.18)
		kit.beam("mw_cope",a+Vector3.UP*.55,b.lerp(a,.004)+Vector3.UP*.55,.06,.24)
		for j in 3:
			var p := off_n(lerpf(x,e,j/3.)+.02,-.74,.168)
			var q := off_n(lerpf(x,e,(j+1)/3.)-.02,-.74,.168)
			kit.beam("hu_conc" if (roundi(x*3.)+j)%7 else "dn_grate",p,q,.03,.34)
		x = e
	for i in 46:      # 담 밑과 울타리 밑의 풀
		var w := lerpf(WALL_N[0],14.,pow(dice.randf(),1.3))
		blade_p(["qt_grass0","mw_weed2","mw_weed1"][i%3],off_n(w,-.90+dice.randf()*.06,.15),dice.randf_range(.2,.5))
	# 굵은 기둥의 번호
	kit.stand(Vector3(Bridge.PIER_.x,line_n(Bridge.PIER_.x).y+.17,Bridge.PIER_.y),0.)
	board("ub_num",Rect2(-.15,1.62,.30,.30),-.462)
	# 턱 밑의 빗물받이
	for w: float in [-22.,-9.,4.]:
		var o := off_n(w,kerb_n(w)+.34,.05)
		kit.stand(o,.17)
		kit.flat("dn_grate",-.42,.42,-.16,.16,.0)

# 다리 옆판과 계단 머리 기둥에 붙은 것
func pier_u() -> void:
	for side: float in [-1.,1.]:
		kit.stand(Vector3(-13.275+side*(Bridge.half_(-23.)+.055),0.,-23.),side*PI*.5)
		board("ub_limit",Rect2(-.62,5.79,1.24,.394),-.02)
		kit.box("bw_dark",-.62,.62,5.79,6.184,-.015,.01)
	# 서쪽 기둥의 불꽃놀이 알림과 두 기둥의 번호. 길과 시장에서 보인다
	kit.stand(Vector3(Bridge.LEGS[0].x,lie_u(-14.85,-16.1),Bridge.LEGS[0].y),0.)
	board("ub_post",Rect2(-.17,1.20,.34,.489),-.292)
	for k: Vector2 in Bridge.LEGS:
		kit.stand(Vector3(k.x,lie_u(k.x,k.y),k.y),PI)
		board("ub_num",Rect2(-.13,1.72,.26,.26),-.292)

# --- 라멘 수레 -------------------------------------------------------------
func cart_u() -> void:
	var g := lie_u(AT_U.x,AT_U.y)
	var o := Vector3(AT_U.x,g,AT_U.y)
	kit.stand(o,PI)      # 앞은 길 쪽, u 는 서쪽으로 는다
	# 바퀴 둘과 받침
	for e: float in [-.98,.98]:
		wheel("wb_pine",kit.p(e,.36,.52),kit.deep,Vector3.UP,.33,.05,4)
		wheel("pk_tire",kit.p(e,.36,.52),kit.deep,Vector3.UP,.36,.03,0)
		for d: float in [.10,.92]: kit.box("wb_pine",e*.86-.035,e*.86+.035,-.02,.66,d-.035,d+.035)
	stick("cf_iron",kit.p(-1.0,.36,.52),kit.p(1.0,.36,.52),.04)
	# 몸통: 앞판, 옆판, 조리대
	kit.box("wb_pine",-.92,.92,.30,.72,.02,.98)
	board("ub_front",Rect2(-.90,.10,1.80,.66),-.005)
	kit.box("bw_dark",-.90,.90,.10,.76,.0,.05)
	kit.box("wb_pine",-1.06,1.06,.76,.80,-.30,.14)      # 손님 쪽 상
	kit.box("sl_ivory",-.94,.94,.72,.745,.14,1.02)
	for e: float in [-.90,.90]: kit.box("wb_pine",e-.03,e+.03,.72,1.98,.10,.16)
	for e: float in [-.90,.90]: kit.box("wb_pine",e-.03,e+.03,.72,2.10,.94,1.0)
	# 지붕: 함석 맞배
	var y := 2.14
	for side: float in [-1.,1.]:
		var a: Vector3 = kit.p(-1.18,y+.26,.50)
		var b: Vector3 = kit.p(1.18,y+.26,.50)
		var d: float = .50+side*.98
		var v := [a,b,kit.p(1.18,y-.10,d),kit.p(-1.18,y-.10,d)]
		if side>0.: v = [b,a,v[3],v[2]]
		var t := [Vector2(0,0),Vector2(2.36,0),Vector2(2.36,1.04),Vector2(0,1.04)]
		kit.quad("pk_tin",v,t)
		kit.quad("wb_pine",[v[1]+Vector3.DOWN*.03,v[0]+Vector3.DOWN*.03,v[3]+Vector3.DOWN*.03,v[2]+Vector3.DOWN*.03],t)
		kit.beam("wb_pine",v[3]+Vector3.DOWN*.02,v[2]+Vector3.DOWN*.02,.06,.03)
	for e: float in [-1.0,1.0]:
		kit.stand(o,PI)
		for side: float in [1.,-1.]:
			var q := [kit.p(e,y+.22,.50),kit.p(e,y-.08,1.36),kit.p(e,y-.08,-.36)]
			if side<0.: q = [q[0],q[2],q[1]]
			kit._tri("wb_pine",q,[Vector2(.9,0),Vector2(0,.3),Vector2(1.8,.3)],kit.right*side*signf(e)*(1. if e<0. else -1.))
	kit.box("wb_pine",-1.06,1.06,y-.12,y-.06,-.36,-.30)
	kit.box("wb_pine",-.96,.96,y-.14,y-.08,.10,.16)
	# 포렴: 다섯 폭이 저마다 조금씩 흔들려 있다
	for i in 5:
		var u := -.845+i*.338
		var lean := (dice.randf()-.5)*.10
		for side: float in [1.,-1.]:
			var v := [kit.p(u,y-.12,-.34),kit.p(u+.332,y-.12,-.34),kit.p(u+.332,y-.50,-.34-lean),kit.p(u,y-.50,-.34-lean*.6)]
			var t := [Vector2(i*.3375,0),Vector2(i*.3375+.3375,0),Vector2(i*.3375+.3375,.344),Vector2(i*.3375,.344)]
			kit.quad("ub_noren",v if side>0. else [v[1],v[0],v[3],v[2]],t if side>0. else [t[1],t[0],t[3],t[2]])
	# 초롱과 전구
	for e: float in [-1.22,1.22]:
		var c: Vector3 = kit.p(e,y-.46,-.30)
		stick("bw_dark",kit.p(e,y-.06,-.30),kit.p(e,y-.16,-.30),.012)
		stick("wb_pine",kit.p(e*.80,y-.08,-.30),kit.p(e*1.03,y-.06,-.30),.03)
		lantern_u(c)
		town.lamp(c-kit.deep*.25,"ff8a5a",1.1,2.6)
	for u: float in [-.38,.42]:
		stick("bw_dark",kit.p(u,y+.06,.42),kit.p(u,y-.16,.42),.012)
		kit.turn("br_globe",kit.p(u,y-.24,.42),[[.09,.0],[.07,.03],[.0,.05],[-.05,.0]],9)
	town.lamp(kit.p(.0,y-.34,.34),"ffd08c",3.2,5.2)
	pots_u(y)
	# 손님과 주인
	for k: Array in [[-.56,0],[.10,1],[.72,2]]: stool_u(k[0],-.74)
	life.later.append(["ub_man_slurp",kit.p(-.56,.0,-.70),0.])
	life.later.append(["ub_uncle_sake",kit.p(.10,.0,-.70),0.])
	for i in 5: kit.box("wb_pine",-.80,.80,.0,.045,1.16+i*.13,1.27+i*.13)
	life.later.append(["ub_cook_boil",kit.p(.16,.045,1.42),PI])
	# 곁에 둔 것: 물통, 가스통, 빈 병 상자, 벗어 둔 윗도리와 가방
	kit.turn("sl_grey",kit.p(-1.36,.0,1.02),[[1.02,.0],[1.02,.05],[.96,.06],[.92,.15],[.08,.155],[.0,.12]],12)
	kit.turn("cf_iron",kit.p(-1.36,.0,1.02),[[1.10,.0],[1.10,.07],[1.02,.07]],8)
	stick("pz_red",kit.p(-1.30,1.0,.98),kit.p(-.90,.62,.86),.022)
	for k: Array in [[1.34,.96],[1.34,1.36]]: pail_u(kit.p(k[0],.0,k[1]))
	for j in 2: kit.box("pk_mikan" if j else "gd_crate",1.16,1.60,j*.28,.02+j*.28+.24,.12,.50)
	for i in 6: kit.turn("gk_paint1" if i%3 else "gk_paint3",kit.p(1.23+.11*(i%4),.50,.22+.16*(i/4)),[[.22,.0],[.22,.014],[.16,.016],[.11,.034],[.0,.034]],8)
	town.loose("br_bag",kit.p(-.98,.0,-.86))
	life.vents.append([kit.p(.44,.98,.58),12,1.5,.16,.55])

func lantern_u(c: Vector3) -> void:
	var r := [[.22,.07],[.18,.12],[.10,.155],[.0,.165],[-.10,.155],[-.18,.12],[-.22,.07]]
	var n := 16
	for j in r.size()-1:
		for i in n:
			var a := TAU*i/n
			var b := TAU*(i+1)/n
			var at := func(q: float,k: Array) -> Vector3: return c+(kit.right*-cos(q)-kit.deep*sin(q))*k[1]+Vector3.UP*k[0]
			var t := func(q: int,k: Array) -> Vector2: return Vector2(fposmod(q*2./n,1.0001)*.6875 if q%8 or q==0 else (.6875 if q==i+1 else 0.),(.22-k[0])/.44*.625)
			kit.quad("ub_lamp",[at.call(a,r[j]),at.call(b,r[j]),at.call(b,r[j+1]),at.call(a,r[j+1])],[t.call(i,r[j]),t.call(i+1,r[j]),t.call(i+1,r[j+1]),t.call(i,r[j+1])])
	for k: float in [.22,-.25]: kit.turn("bw_dark",c+Vector3.UP*k,[[.03,.0],[.03,.075],[.0,.075],[.0,.0]],12)

func stool_u(u: float,d: float) -> void:
	kit.turn("pz_red",kit.p(u,.0,d),[[.50,.0],[.50,.15],[.48,.165],[.44,.16],[.44,.0]],14)
	for i in 4:
		var w: Vector3 = (kit.right*cos(PI*.25+PI*.5*i)+kit.deep*sin(PI*.25+PI*.5*i))
		stick("ot_tin",kit.p(u,.45,d)+w*.10,kit.p(u,.0,d)+w*.17,.022)
func pail_u(o: Vector3) -> void:
	kit.turn("gk_paint3",o,[[.05,.0],[.05,.12],[.30,.15],[.30,.16],[.0,.12]],12)
	kit.turn("kg_water0",o,[[.24,.0],[.24,.143]],12)
func bowl_u(u: float,d: float,full: bool) -> void:
	var o: Vector3 = kit.p(u,.80,d)
	kit.turn("pz_ivory",o,[[.07,.10],[.03,.07],[.0,.045]],12)
	if full: town.face("ub_soup",o+Vector3.UP*.058-kit.right*.09+kit.deep*.09,kit.right,-kit.deep,Vector2(.18,.18),Vector2.ZERO,null,Vector2i.ONE,true)
func pots_u(y: float) -> void:
	# 국수 솥과 국물 솥, 오뎅 냄비
	for k: Array in [[.44,.58,.21,.26],[-.02,.66,.17,.20]]:
		var o: Vector3 = kit.p(k[0],.745,k[1])
		kit.turn("sl_grey",o,[[k[3],k[2]+.01],[k[3]-.02,k[2]],[.0,k[2]-.02]],16)
		kit.turn("ub_soup" if false else "kg_water0",o,[[k[3]-.04,.0],[k[3]-.04,k[2]-.01]],16)
	kit.box("sl_grey",-.84,-.26,.745,.86,.40,.78)
	town.face("ub_oden",kit.p(-.83,.862,.77),kit.right,-kit.deep,Vector2(.56,.36),Vector2.ZERO,null,Vector2i.ONE,true)
	# 상 위: 그릇, 젓가락 통, 양념
	bowl_u(.72,-.10,true)
	for k: Array in [[-.14,-.02],[.42,-.02]]:
		kit.turn("bs_bamboo",kit.p(k[0],.80,k[1]),[[.11,.0],[.11,.035],[.0,.035]],9)
		for i in 5: stick("wb_pine",kit.p(k[0]-.02+i*.01,.88,k[1]),kit.p(k[0]-.035+i*.018,1.0,k[1]+.01),.007)
	for i in 3: kit.turn(["pz_red","gk_paint3","bw_dark"][i],kit.p(-.02+i*.07,.80,.04),[[.12,.0],[.12,.012],[.08,.022],[.0,.024]],8)
	kit.turn("gk_paint1",kit.p(.26,.80,.02),[[.34,.0],[.34,.018],[.25,.022],[.20,.045],[.0,.045]],10)      # 큰 술병
	for i in 5: kit.turn("pz_ivory",kit.p(.80,.745+i*.045,.34),[[.07,.095],[.0,.05]],12)
	# 값 적은 종이. 들보에 나란히
	for i in 4:
		for e: float in [1.,-1.]:
			var u := -.62+i*.36
			if e>0.: board("ub_menu%d"%i,Rect2(u,y-.60,.15,.45),.09)

# --- 붕어빵집의 뒤 ------------------------------------------------------------
func sweet_u() -> void:
	var z := -9.93
	var o := Vector3(0.,0.,z)
	kit.stand(o,PI)      # 벽을 등지고 길을 본다. u 는 -x
	var at := func(x: float) -> float: return lie_u(x,z-.3)
	kit.box("ub_door",16.55,17.43,.0,1.98,-.05,.0)
	board("ub_door",Rect2(16.55,.02,.875,1.94),-.055)
	kit.box("mw_cope",16.45,17.55,.0,.14,-.42,.0)
	for side: float in [1.,-1.]:
		var v := [kit.p(16.35,2.34,.0),kit.p(17.65,2.34,.0),kit.p(17.65,2.14,-.62),kit.p(16.35,2.14,-.62)]
		kit.quad("pk_tin",v if side>0. else [v[1],v[0],v[3],v[2]],[Vector2(0,0),Vector2(1.3,0),Vector2(1.3,.65),Vector2(0,.65)])
	for u: float in [16.42,17.58]: kit.beam("bw_dark",kit.p(u,1.86,.0),kit.p(u,2.12,-.56),.025,.025)
	kit.turn("br_globe",kit.p(17.0,2.02,-.14),[[.07,.0],[.06,.04],[.0,.055],[-.03,.0]],9)
	town.lamp(kit.p(17.0,1.9,-.30),"ffcf92",1.4,3.2)
	# 밀가루 포대: 판 위에 엇갈려 쌓았다
	for i in 4: kit.box("wb_pine",17.95,19.0,.10,.13,-.80+i*.19,-.66+i*.19)
	for u: float in [18.02,18.92]: kit.box("wb_pine",u-.04,u+.04,.0,.10,-.80,-.10)
	for j in 4:
		for i in (2 if j<3 else 1):
			var u := 17.97+i*.52+.03*(j%2)
			var q := .13+j*.155
			kit.box("sl_ivory",u,u+.49,q,q+.15,-.78+.02*(j%3),-.12)
			board("ub_sack",Rect2(u+.01,q+.005,.47,.14),-.785+.02*(j%3))
	var top := .13+3*.155+.155
	town.face("ub_sack",kit.p(18.0,top+.003,-.12),kit.right,-kit.deep,Vector2(.46,.62),Vector2.ZERO,null,Vector2i.ONE,true)
	# 팥 깡통: 빈 것은 씻어 엎어 두고 하나는 국화가 산다
	for k: Array in [[19.30,-.30,0.],[19.62,-.30,0.],[19.46,-.28,.34],[19.94,-.32,0.]]:
		var c: Vector3 = kit.p(k[0],k[2]+.02,k[1])
		can_u(c,.155,.34)
	for i in 7: blade_p("br_flower%d"%(i%3),kit.p(19.94,.34,-.32)+Vector3(dice.randfn(),0.,dice.randfn())*.05,dice.randf_range(.8,1.1))
	# 빗자루와 대걸레, 물 뺀 양동이
	stick("bs_bamboo",kit.p(17.72,.05,-.16),kit.p(17.66,1.45,-.04),.028)
	kit.box("sl_dry" if false else "wb_pine",17.62,17.84,.02,.20,-.24,-.12)
	pail_u(kit.p(16.25,.02,-.34))
func can_u(o: Vector3,r: float,h: float) -> void:
	var n := 14
	for i in n:
		var a := TAU*i/n
		var b := TAU*(i+1)/n
		var w := func(q: float,y: float) -> Vector3: return o+(kit.right*-cos(q)-kit.deep*sin(q))*r+Vector3.UP*y
		kit.quad("ub_can",[w.call(a,h),w.call(b,h),w.call(b,0.),w.call(a,0.)],[Vector2(.625*((i*2)%n)/n,0),Vector2(.625*((i*2)%n+2)/n,0),Vector2(.625*((i*2)%n+2)/n,.406),Vector2(.625*((i*2)%n)/n,.406)])
	kit.turn("sl_grey",o,[[h-.01,.0],[h-.01,r],[h+.01,r]],n)

# --- 오락실의 뒤 --------------------------------------------------------------
func games_u() -> void:
	kit.stand(Vector3(0.,0.,-9.93),PI)
	# 가게 안 오락기 자리가 벽 밖으로 나온 만큼 덧댄 함석 칸
	kit.box("pk_tin",7.22,9.17,-.05,2.26,-.95,.02)
	for k: Array in [[7.22,7.28],[9.11,9.17],[8.16,8.22]]: kit.box("wb_pine",k[0],k[1],-.05,2.26,-.975,-.945)
	for side: float in [1.,-1.]:
		var v := [kit.p(7.12,2.52,.02),kit.p(9.27,2.52,.02),kit.p(9.27,2.27,-1.16),kit.p(7.12,2.27,-1.16)]
		kit.quad("pk_tin",v if side>0. else [v[1],v[0],v[3],v[2]],[Vector2(0,0),Vector2(2.15,0),Vector2(2.15,1.2),Vector2(0,1.2)])
	kit.beam("wb_pine",kit.p(7.12,2.24,-1.14),kit.p(9.27,2.24,-1.14),.06,.05)
	for u: float in [7.55,8.6]:      # 눌러 둔 돌
		kit.turn("mw_cope",kit.p(u,2.36,-.74),[[.09,.0],[.07,.07],[.0,.09]],7)
	# 뒤판을 뗀 오락기. 비 안 맞는 처마 밑에서 고친다
	for k: Array in [[6.50,-.62,true],[9.27,-.50,false]]:
		var u: float = k[0]
		var d: float = k[1]
		kit.box("bw_dark",u,u+.69,.10,1.72,d,d+.48)
		kit.box("wb_pine",u+.02,u+.67,.02,.10,d+.04,d+.44)
		if k[2]:
			board("ub_guts",Rect2(u+.002,.10,.686,1.62),d-.01)
			board("ub_fix",Rect2(u+.17,1.44,.36,.27),d-.02)
		else:      # 비닐 천을 씌우고 끈으로 묶은 것
			for q: Array in [[u-.05,u+.74,d-.05,-1.],[u-.05,u+.74,d+.50,1.]]:
				kit.quad("ub_sheet",[kit.p(q[0],1.79,q[2]),kit.p(q[1],1.79,q[2]),kit.p(q[1]+.06,.34,q[2]+.05*q[3]),kit.p(q[0]-.05,.42,q[2]+.05*q[3])],[Vector2(0,0),Vector2(.79,0),Vector2(.85,1.),Vector2(0,1.)])
			for e: float in [-1.,1.]: kit.flank("ub_sheet",u-.05 if e<0. else u+.74,.38,1.79,d-.05,d+.50,e)
			kit.flat("ub_sheet",u-.05,u+.74,d-.05,d+.50,1.79)
			for h: float in [.78,1.30]: kit.beam("sl_ivory",kit.p(u-.06,h,d-.065),kit.p(u+.75,h+.03,d-.065),.02,.02)
	# 떼어 낸 뒤판, 공구함, 쪼그려 앉는 상자
	kit.beam("bw_dark",kit.p(4.55,.02,-.50),kit.p(4.55,1.52,-.16),.62,.02)
	kit.box("pz_red",6.02,6.42,.02,.20,-1.10,-.90)
	stick("ot_tin",kit.p(6.08,.25,-1.0),kit.p(6.36,.25,-1.0),.02)
	kit.box("gd_crate",6.62,7.02,.02,.30,-1.42,-1.06)
	# 라무네 상자 더미: 내일 가져갈 빈 병
	for j in 4:
		for i in (2 if j<3 else 1):
			var u := 5.10+i*.50+.02*(j%2)
			kit.box(["gk_paint3","pz_red","gk_paint1"][(i+j)%3],u,u+.46,.02+j*.27,.27+j*.27,-.46,-.10)
			for q in 4: kit.turn("gk_paint1",kit.p(u+.08+q*.10,.27+j*.27,-.38),[[.045,.0],[.045,.015],[-.02,.018]],7)
	kit.turn("br_globe",kit.p(6.6,2.28,-.10),[[.07,.0],[.06,.04],[.0,.055],[-.03,.0]],9)
	stick("bw_dark",kit.p(6.6,2.35,.0),kit.p(6.6,2.35,-.12),.02)
	town.lamp(kit.p(6.6,2.1,-.35),"ffcf92",1.6,3.4)

# 장 보러 온 사람들의 자전거. 계단 밑 동쪽, 차례로 비스듬히 댔다
func bikes_u() -> void:
	for k: Array in [[-10.75,-13.2,2,.05],[-10.15,-13.3,0,-.03],[-9.5,-13.15,4,.08],[-8.3,-13.4,1,-.10]]:
		cycle_(s(k[0],k[1]),Vector3(.18+k[3],0.,1.).normalized(),k[2])
	kit.stand(Vector3.ZERO,0.)

func green_u() -> void:
	for i in 60:
		var x := dice.randf_range(-20.,-4.2)
		if x>-17.5 and x<-9.2 or x<-17.9 and x>-19.1: continue
		blade_p(["qt_grass0","mw_weed2","qt_fern"][i%3],s(x,-10.06-.06*absf(dice.randfn()),-.02),dice.randf_range(.2,.45))
	for i in 46:
		var j := dice.randi()%(CURB_U.size()-1)
		var q := Vector2(CURB_U[j][0],CURB_U[j][1]).lerp(Vector2(CURB_U[j+1][0],CURB_U[j+1][1]),dice.randf())
		blade_p(["qt_grass0","mw_weed2"][i%2],Vector3(q.x,old_u(q.x,q.y)-.01,q.y)+Vector3(0.,0.,-.11),dice.randf_range(.15,.38))
