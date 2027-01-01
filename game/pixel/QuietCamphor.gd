extends "res://pixel/QuietWhite.gd"
# 학교로 오르는 큰 계단 옆의 녹나무 쉼터(QuietLife.gd 가 부른다). 굵은 녹나무 한 그루가 자리를 다 덮고, 뿌리가 의자 밑으로 기어 나온다.
# 줄기를 반쯤 두른 긴 의자, 이 비탈의 자리들을 그린 마을 지도판, 물 마시는 수도, 의자에서 조는 고양이 한 마리.
# 낮은 해는 잎 밑까지 들지 못하므로, 잎 사이로 떨어지는 볕 조각은 그림을 끼운 빛 하나로 이 자리의 물건(LIT)에만 비춘다.
const ROOT_C := Vector3(-17.9,12.88,-75.8)
const SEAT := [1.40,1.80]      # 긴 의자의 안과 밖 반지름
const ARC := [-.15,PI+.15]      # 동쪽에서 남쪽을 지나 서쪽까지. 길은 그 바깥으로 지난다
# 쉼터의 두 끝: x, 담 밑의 z, 난간 밑의 z
const PAD := [[-23.6,-77.75,-73.25],[-19.,-77.35,-73.2],[-17.,-76.75,-72.75],[-15.,-76.2,-72.45],[-13.6,-75.6,-71.95],[-12.5,-74.5,-72.25]]
var bark_: SurfaceTool
var tips_: Array = []

static func pad_y(x: float) -> float: return 12.68+(-12.5-x)*.037
static func pad_z(x: float,k: int) -> float:
	for i in PAD.size()-1:
		if x<=PAD[i+1][0]: return remap(x,PAD[i][0],PAD[i+1][0],PAD[i][k],PAD[i+1][k])
	return PAD[-1][k]
static var soil_map := {}
static func data_() -> Dictionary:      # 큰길과 섬의 높이(tools/pixel/camphor_ground.py)
	if soil_map.is_empty(): soil_map = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/camphor.json"))
	return soil_map
static func ring_(title: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k: Array in data_()[title]: out.append(Vector2(k[0],k[1]))
	return out
static func land(x: float,z: float) -> float:
	var d := data_()
	var u := clampf((x-d.at[0])/d.step,0.,d.wide-1.001)
	var v := clampf((z-d.at[1])/d.step,0.,d.high.size()/d.wide-1.001)
	var i := int(v)*int(d.wide)+int(u)
	return lerpf(lerpf(d.high[i],d.high[i+1],fposmod(u,1.)),lerpf(d.high[i+d.wide],d.high[i+d.wide+1],fposmod(u,1.)),fposmod(v,1.))
const PIT := [[-16.3,-71.9],[-13.6,-71.9],[-13.4,-69.1],[-15.1,-69.0],[-16.3,-69.7]]      # 계단과 흰 건물 사이의 꺼진 땅
static func holes() -> Array:
	var dye: GDScript = load("res://pixel/QuietDye.gd")
	var pit := PackedVector2Array()
	for k: Array in PIT: pit.append(Vector2(k[0],k[1]))
	return dye.pieces(ring_("road"))+dye.pieces(ring_("isle"))+dye.pieces(pit)
static func on_road(x: float,z: float) -> bool: return x>-25.2 and x<-4. and z<-48.2 and z>-69.8 and Geometry2D.is_point_in_polygon(Vector2(x,z),ring_("road"))
static func covers(x: float,z: float) -> bool:      # 마을의 덤불과 나무가 비킬 자리
	return x>-22.5 and x<-5.8 and z>-72.6 and z<-66.3 or x>-23.6 and x<-12.4 and z>-78. and z<-72. or x>-16.5 and x<-5.8 and z>-62. and z<-50.
static func step_g(x: float,z: float) -> float:
	if z>-62.5 and z<-50. and x>-16.6 and x<-8.8 and Geometry2D.is_point_in_polygon(Vector2(x,z),ring_("isle")): return -INF
	if z>-69.8 and z<-66.9 and x>-10.6 and x<-6.: return -INF if z<-67.1 else NAN
	if x<-23.4 or x>-12.7 or z<pad_z(x,1)-.6 or z>pad_z(x,2)+.5: return NAN
	return pad_y(x)+.03 if z>pad_z(x,1)+.22 and z<pad_z(x,2)-.14 else -INF

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 1616
	start(life.village,Vector3.ZERO,0.)
	var node := Node3D.new()
	node.name = "camphor"
	var was: Array = [town.stage,town.bins]
	was[0].add_child(node)
	town.stage = node
	town.bins = {}
	floor_c()
	tree_c()
	bench_c()
	map_c()
	tap_c()
	green_c()
	road_c()
	isle_c()
	banks_c()
	town.pack()
	town.stage = was[0]
	town.bins = was[1]
	for part: GeometryInstance3D in node.find_children("*","GeometryInstance3D",true,false):
		if not "cn_map" in String(part.name): part.layers |= LIT      # 지도는 볕 조각에 글씨가 날아가지 않게 둔다
	for title: String in leaf_p:
		life.quiet.scatter(title,leaf_p[title],title.begins_with("cn_leaf"))
		town.street.get_child(-1).layers |= LIT
	life.later.append(["cn_cat",ring_c(1.95,1.60,.445),.35])
	light_c()

func slab_c(title: String,o: Vector3,r: float,turn: float) -> void:
	for i in 9:
		var a := Vector3(sin(TAU*i/9.),0.,cos(TAU*i/9.))*r
		var b := Vector3(sin(TAU*(i+1)/9.),0.,cos(TAU*(i+1)/9.))*r
		kit._tri(title,[o,o+a,o+b],[Vector2(.5,.1),Vector2(.5+a.x,.1+a.z).rotated(turn*0.),Vector2(.5+b.x,.1+b.z)],Vector3.UP)

func ring_c(a: float,r: float,y: float) -> Vector3:      # 줄기에서 잰 자리. 0 은 동쪽, 반시계로 남쪽(PI/2)
	var o := ROOT_C+Vector3(cos(a)*r,0.,sin(a)*r)
	return Vector3(o.x,pad_y(o.x)+y,o.z)

# --- 바닥: 다져진 흙, 서쪽 계단에서 수도까지 놓은 돌, 붉은 묵은 잎 ------------------------------
func floor_c() -> void:
	const N := 22
	for i in N:
		var a := lerpf(-23.55,-12.5,float(i)/N)
		var b := lerpf(-23.55,-12.5,float(i+1)/N)
		for j in 5:
			var v := []
			for q: Array in [[a,j],[b,j],[b,j+1],[a,j+1]]: v.append(Vector3(q[0],pad_y(q[0])+.025,lerpf(pad_z(q[0],1),pad_z(q[0],2),q[1]/5.)))
			kit.quad("kg_gravel" if j==3 else "ot_soil",v,v.map(func(o: Vector3) -> Vector2: return Vector2(o.x+40.,o.z+90.)))
	for i in 15:      # 디딤돌
		var x := -23.0+i*.68
		var z := lerpf(pad_z(x,1),pad_z(x,2),.80)+.10*sin(i*2.1)
		var o := Vector3(x,pad_y(x)+.03,z)
		var r := dice.randf_range(.24,.33)
		kit.turn("mw_cope",o,[[.03,r*.95],[-.03,r]],9)
		slab_c("mw_cope",o+Vector3.UP*.03,r*.95,i*.7)
	for i in 420:
		var x := dice.randf_range(-23.4,-12.7)
		var t := dice.randf()
		var z := lerpf(pad_z(x,1)+.1,pad_z(x,2)-.1,t*t*.5 if i%3 else t)
		var title: String = "cn_fall%d"%[0,0,1,2,0][i%5]
		if title not in leaf_p: leaf_p[title] = []
		leaf_p[title].append(Transform3D(Basis(Vector3.UP,dice.randf()*TAU)*Basis(Vector3.RIGHT,-PI*.5+dice.randfn()*.15)*dice.randf_range(.8,1.3),Vector3(x,pad_y(x)+.045,z)))
	for i in 130:      # 담 밑과 난간 밑의 풀
		var x := dice.randf_range(-23.3,-12.8)
		var z := pad_z(x,1)+absf(dice.randfn())*.14+.02 if i%4 else pad_z(x,2)-absf(dice.randfn())*.08
		blade_p(["qt_fern","qt_grass0","mw_weed1","qt_grass1","mw_weed2"][i%5],Vector3(x,pad_y(x),z),dice.randf_range(.3,.75))

# --- 나무 -----------------------------------------------------------------
# 굽은 통나무 하나. ps 는 [자리, 반지름]. 골이 져 매끈하지 않다
func stem_(ps: Array,sides: int,groove := .0) -> void:
	var rings := []
	var run := 0.
	for i in ps.size():
		var p: Vector3 = ps[i][0]
		var w: Vector3 = ((ps[mini(i+1,ps.size()-1)][0] as Vector3)-ps[maxi(i-1,0)][0]).normalized()
		var x := w.cross(Vector3(.13,.1,.98)).normalized()
		var y := x.cross(w).normalized()
		if i: run += p.distance_to(ps[i-1][0])
		var ring := []
		for k in sides+1:
			var a := TAU*k/sides
			var n := x*cos(a)+y*sin(a)
			ring.append([p+n*ps[i][1]*(1.+groove*sin(a*5.+run*.5)+groove*.6*sin(a*9.-run)),n,Vector2(a*ps[0][1]*.8,run)])
		rings.append(ring)
	for i in rings.size()-1:
		for k in sides:
			var q := [rings[i][k],rings[i][k+1],rings[i+1][k+1],rings[i+1][k]]
			for j: int in [0,1,2,0,2,3]:
				bark_.set_normal(q[j][1])
				bark_.set_tangent(Plane(Vector3.UP.cross(q[j][1]).normalized() if absf(q[j][1].y)<.95 else Vector3.RIGHT,1.))
				bark_.set_uv(Vector2(q[j][2].x,q[j][2].y)/town.extent("cn_bark"))
				bark_.add_vertex(q[j][0])

func branch_(o: Vector3,way: Vector3,long: float,r: float,deep: int) -> void:
	var ps := []
	var p := o
	var w := way.normalized()
	var n := 6
	for i in n+1:
		ps.append([p,r*(1.-.45*i/n)])
		w = (w+Vector3(dice.randfn(),dice.randfn()*.5+.10,dice.randfn())*.13).normalized()
		p += w*long/n
	stem_(ps,10 if r>.14 else 6,.05 if r>.14 else 0.)
	if deep==0:
		tips_.append(ps[-1][0])
		return
	if deep==1: tips_.append(ps[4][0])
	var spin := dice.randf()*TAU
	for k in 3:
		var x := w.cross(Vector3(.2,.9,.3)).normalized()
		var y := x.cross(w).normalized()
		var a := spin+TAU*k/3.+dice.randfn()*.25
		branch_(ps[-1][0],w+(x*cos(a)+y*sin(a))*dice.randf_range(.65,1.0)+Vector3.UP*.10,long*dice.randf_range(.62,.80),r*.5,deep-1)

func tree_c() -> void:
	bark_ = SurfaceTool.new()
	bark_.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o := ROOT_C
	stem_([[o+Vector3(0,-.15,0),1.12],[o+Vector3(0,.12,0),.94],[o+Vector3(.01,.45,0),.76],[o+Vector3(.03,.95,.02),.66],[o+Vector3(.06,1.6,.05),.62],[o+Vector3(.08,2.3,.10),.66],[o+Vector3(.10,2.9,.14),.62],[o+Vector3(.10,3.3,.16),.30]],20,.07)
	var fork := o+Vector3(.09,2.55,.12)
	for k: Array in [[Vector3(-.86,.72,.22),2.7,.36],[Vector3(.80,.80,.18),2.8,.37],[Vector3(.05,.90,.72),2.5,.32],[Vector3(-.12,1.25,-.10),2.9,.34],[Vector3(.30,1.0,-.42),2.3,.26]]: branch_(fork+k[0]*.25,k[0],k[1],k[2],2)
	# 뿌리: 의자 밑으로 기어 나오고, 북쪽은 담 밑으로 파고든다
	for i in 11:
		var a := TAU*i/11.+.2
		var out := Vector3(cos(a),0.,sin(a))
		var long := 2.5+.7*sin(i*2.3)
		if out.z>.3: long = minf(long,2.2/out.z*.92)
		if out.z<-.25: long = minf(long,1.12/-out.z)      # 담 밑으로 파고든다
		var ps := []
		for j in 9:
			var t := j/8.
			var side := out.cross(Vector3.UP)*(.34*sin(t*4.+i*1.7)*t)
			var q := o+out*(.50+long*t)+side
			var y := pad_y(q.x)+.50*pow(1.-t,3.)+.03-.10*t
			ps.append([Vector3(q.x,y,q.z),lerpf(.30,.045,pow(t,.7))])
		stem_(ps,8,.05)
	var node := MeshInstance3D.new()
	node.name = "cn_bark"
	node.mesh = bark_.commit()
	node.material_override = town.skin("cn_bark")
	town.stage.add_child(node)
	# 잎: 가지 끝마다 뭉게뭉게 부푼 덩이. 사이가 비어 하늘이 샌다
	var sun: Vector3 = life.quiet.SUN.normalized()
	for t: Vector3 in tips_:
		if t.z<-78.3 or t.y<15.3: continue      # 뒤 아파트의 벽과 사람 키
		var r := dice.randf_range(.75,1.15)
		for i in int(58*r*r):
			var n := Vector3(dice.randfn(),dice.randfn()*.8+.25,dice.randfn()).normalized()
			var q := t+Vector3(n.x,n.y*.62,n.z)*r*pow(dice.randf(),.33)
			if q.z<-78.5 or q.y<15.0: continue
			var face := (n+Vector3(dice.randfn(),dice.randfn()+.4,dice.randfn())*.55).normalized()
			var x := face.cross(Vector3(dice.randfn(),dice.randfn(),dice.randfn())).normalized()
			var hot := clampf(.40+n.dot(sun)*.40+n.y*.16+dice.randfn()*.14,0.,.999)
			var title: String = "cn_leaf%d"%int(hot*3.)
			if title not in leaf_p: leaf_p[title] = []
			leaf_p[title].append(Transform3D(Basis(x,face.cross(x).normalized(),face)*dice.randf_range(.75,1.15),q))

# --- 줄기를 두른 긴 의자 --------------------------------------------------------
func bench_c() -> void:
	const N := 18
	for i in N:
		var a := lerpf(ARC[0],ARC[1],float(i)/N)+.008
		var b := lerpf(ARC[0],ARC[1],float(i+1)/N)-.008
		for j in 3:      # 세 줄의 널
			var r0 := lerpf(SEAT[0],SEAT[1],j/3.)+.008
			var r1 := lerpf(SEAT[0],SEAT[1],(j+1)/3.)-.008
			var t := [ring_c(a,r0,.44),ring_c(b,r0,.44),ring_c(b,r1,.44),ring_c(a,r1,.44)]
			var u := (r1-r0)
			var l := (b-a)*r1
			kit.quad("wb_pine",[t[0],t[1],t[2],t[3]],[Vector2(i*.37,j*.2),Vector2(i*.37+l,j*.2),Vector2(i*.37+l,j*.2+u),Vector2(i*.37,j*.2+u)])
			if j==2: kit.quad("wb_pine",[t[3],t[2],t[2]-Vector3.UP*.05,t[3]-Vector3.UP*.05],[Vector2(i*.37,0),Vector2(i*.37+l,0),Vector2(i*.37+l,.05),Vector2(i*.37,.05)])
			if j==0: kit.quad("wb_pine",[t[1],t[0],t[0]-Vector3.UP*.05,t[1]-Vector3.UP*.05],[Vector2(0,0),Vector2(l,0),Vector2(l,.05),Vector2(0,.05)])
		if i%3==0 or i==N-1:
			var c := a if i%3==0 else b
			for r: float in [SEAT[0]+.07,SEAT[1]-.07]: stick("wb_pine",ring_c(c,r,-.02),ring_c(c,r,.40),.07)
			stick("wb_pine",ring_c(c,SEAT[0]+.03,.36),ring_c(c,SEAT[1]-.03,.36),.06)
	# 누가 두고 간 보리차 물통과 읽다 만 책
	kit.turn("kg_enamel" if town.sizes.has("kg_enamel") else "ot_tin",ring_c(1.15,1.60,.44),[[.20,.0],[.20,.032],[.15,.036],[.14,.048],[.0,.048]],10)
	var o := ring_c(.92,1.60,.452)
	lying("gf_note",o,.5,.34)
	# 낮은 가지의 풍경
	var bell := Node3D.new()
	bell.position = ROOT_C+Vector3(-1.55,3.05,1.05)
	town.stage.add_child(bell)
	stick("cf_beam",ROOT_C+Vector3(-.35,2.75,.35),ROOT_C+Vector3(-1.75,3.12,1.12),.07)
	var part: MeshInstance3D = town.loose("rm_furin",Vector3.ZERO,false)
	part.reparent(bell,false)
	part.position = Vector3(0.,-town.extent("rm_furin").y,0.)
	bells.append([bell,.6])

# --- 마을 지도판 ------------------------------------------------------------
func map_c() -> void:
	var o := Vector3(-21.35,pad_y(-21.35)+.02,-77.05)
	kit.stand(o,.10)
	for x: float in [-1.14,1.14]:
		kit.box("cf_beam",x-.06,x+.06,-.1,2.16,-.06,.06)
		kit.box("mw_cope",x-.13,x+.13,-.06,.10,-.13,.13)
	kit.box("of_plank",-1.08,1.08,.70,2.00,-.005,.045)
	board("cn_map",Rect2(-1.02,.74,2.04,1.22),-.012)
	for k: Array in [[-1.10,1.10,.67,.74],[-1.10,1.10,1.96,2.03]]: kit.box("cf_beam",k[0],k[1],k[2],k[3],-.04,.05)
	# 작은 지붕
	kit.beam("cf_beam",kit.p(-1.42,2.16,0.),kit.p(1.42,2.16,0.),.09,.10)
	for k: float in [1.,-1.]:
		var v := [kit.p(-1.45*k,2.50,0.),kit.p(1.45*k,2.50,0.),kit.p(1.45*k,2.24,-.46*k),kit.p(-1.45*k,2.24,-.46*k)]
		kit.quad("sl_rtile" if town.sizes.has("sl_rtile") else "ot_tin",v,[Vector2(0,0),Vector2(2.9,0),Vector2(2.9,.53),Vector2(0,.53)])
		kit.quad("of_plank",[v[3],v[2],v[1],v[0]].map(func(o: Vector3) -> Vector3: return o-Vector3.UP*.03),[Vector2(0,0),Vector2(2.9,0),Vector2(2.9,.53),Vector2(0,.53)])
		stick("cf_beam",v[3],v[2],.05)
	for x: float in [-1.14,1.14]:
		for k: float in [1.,-1.]: stick("cf_beam",kit.p(x,1.98,0.),kit.p(x,2.25,-.42*k),.05)
	kit.turn("cf_bulb",kit.p(0.,2.08,-.24),[[.07,.0],[.05,.03],[.0,.042],[-.035,.022]],8)
	town.lamp(kit.p(0.,1.95,-.55),"ffcf8a",.3,2.2)
	board("gf_note",Rect2(-1.0,.34,.24,.31),-.02)
	hydra(kit.p(-1.7,.28,.02),.34,.46,"ot_fl_blue",5)
	hydra(kit.p(1.75,.28,.02),.36,.50,"ot_fl_violet",6)
	kit.stand(Vector3.ZERO,0.)

# --- 물 마시는 수도 -----------------------------------------------------------
func tap_c() -> void:
	var o := Vector3(-14.05,pad_y(-14.05)+.02,-74.55)
	kit.stand(o,-PI*.42)
	kit.box("hu_conc",-.55,.55,-.05,.06,-.62,.34)
	for q: Array in [[-.55,-.47,-.62,.34],[.47,.55,-.62,.34],[-.55,.55,-.62,-.54],[-.55,.55,.26,.34]]: kit.box("mw_cope",q[0],q[1],.06,.14,q[2],q[3])
	kit.flat("kg_water0",-.47,.47,-.54,.26,.075)
	kit.box("cn_tile",-.26,.26,.06,.86,-.16,.20)
	kit.box("mw_cope",-.31,.31,.86,.92,-.21,.25)
	kit.turn("sl_grey",kit.p(0.,.92,.02),[[.03,.0],[.012,.13],[.045,.17],[.045,.20],[.0,.17]],12)
	kit.turn("pz_ivory",kit.p(0.,.93,.10),[[.13,.0],[.13,.020],[.0,.022]],8)      # 위로 솟는 꼭지
	stick("pz_ivory",kit.p(0.,1.05,.10),kit.p(0.,1.07,.03),.022)
	wheel("cf_iron",kit.p(.13,1.00,.10),kit.right,kit.deep,.045,.014)
	stick("pz_ivory",kit.p(0.,.60,-.16),kit.p(0.,.60,-.29),.034)      # 아래쪽 수도꼭지
	stick("pz_ivory",kit.p(0.,.61,-.28),kit.p(0.,.52,-.30),.030)
	wheel("cf_iron",kit.p(0.,.66,-.23),kit.right,kit.deep,.05,.014)
	stick("kg_water0",kit.p(0.,.52,-.30),kit.p(0.,.08,-.30),.012)
	# 그물에 담아 매단 비누와 양동이
	stick("yt_rope" if town.sizes.has("yt_rope") else "wb_pine",kit.p(.22,.86,-.20),kit.p(.22,.66,-.20),.010)
	kit.turn("ot_fl_pink" if false else "sl_ivory",kit.p(.22,.60,-.20),[[.05,.0],[.02,.03],[-.02,.028],[-.045,.0]],7)
	kit.stand(Vector3.ZERO,0.)
	town.loose("cl_pail",Vector3(-14.55,pad_y(-14.5)+.02,-75.25)).scale = Vector3.ONE*.8

# --- 둘레의 푸른 것: 동쪽 끝의 수국, 난간 밑의 비탈 ----------------------------------------
const DROP := [[-22.,11.45,10.90],[-20.,11.40,10.70],[-18.,11.30,10.30],[-16.,11.0,10.15]]      # x, z -72 의 높이, z -70 의 높이
func drop(x: float,z: float) -> float:
	for i in DROP.size()-1:
		if x<=DROP[i+1][0]:
			var t: float = (x-DROP[i][0])/(DROP[i+1][0]-DROP[i][0])
			return lerpf(lerpf(DROP[i][1],DROP[i+1][1],t),lerpf(DROP[i][2],DROP[i+1][2],t),(z+72.)/2.)
	return 10.5
func green_c() -> void:
	for k: Array in [[-13.3,-73.1,.46,"ot_fl_blue"],[-13.15,-74.1,.42,"ot_fl_violet"],[-13.9,-75.55,.38,"ot_fl_blue"],[-15.4,-76.05,.36,"ot_fl_pink"],[-23.0,-77.35,.40,"ot_fl_pink"]]: hydra(Vector3(k[0],pad_y(k[0])+.26,k[1]),k[2],k[2]*1.3,k[3],8)
	for i in 230:
		var x := dice.randf_range(-21.9,-16.1)
		var z := dice.randf_range(-72.6,-69.9)
		blade_p(["qt_fern","qt_grass0","qt_grass1","qt_fern","mw_weed1"][i%5],Vector3(x,drop(x,z)-.03,z),dice.randf_range(.55,1.2))
	for k: Array in [[-21.3,-71.3,.50,"ot_fl_blue"],[-19.9,-70.5,.44,"ot_fl_violet"],[-18.5,-71.6,.52,"ot_fl_blue"],[-17.2,-70.7,.48,"ot_fl_pink"],[-16.3,-71.8,.44,"ot_fl_blue"]]: hydra(Vector3(k[0],drop(k[0],k[1])+.28,k[1]),k[2],k[2]*1.3,k[3],9)

# --- 잎 사이로 떨어지는 볕 조각 ----------------------------------------------------
func light_c() -> void:
	var l := SpotLight3D.new()
	var mid := Vector3(-18.,12.9,-75.)
	town.stage.add_child(l)
	l.look_at_from_position(mid+Vector3(1.,.62,.30).normalized()*30.,mid)
	l.light_color = Color("ffa04e")
	l.light_energy = 4.2
	l.spot_range = 48.
	l.spot_angle = 13.5
	l.spot_attenuation = 0.
	l.spot_angle_attenuation = .2
	l.light_volumetric_fog_energy = 0.
	l.light_cull_mask = LIT
	l.shadow_enabled = true      # 그림을 비출 자리를 셈하려고 켠다. 가리는 물건은 없다
	l.shadow_caster_mask = 1<<18
	const N := 512
	var im := Image.create(N,N,false,Image.FORMAT_RGB8)
	im.fill(Color(.02,.02,.04))
	for i in 46:      # 큰 틈 둘레에 잔 틈이 모인다
		var o := Vector2(dice.randf_range(.12,.88),dice.randf_range(.12,.88))*N
		for j in 7:
			var q := o+Vector2(dice.randfn()*26.,dice.randfn()*13.)
			var r := Vector2(dice.randf_range(3.,15.),0.)
			r.y = r.x*dice.randf_range(.35,.8)
			var lean := dice.randf_range(-.6,.6)
			for a in range(-int(r.x),int(r.x)+1):
				for b in range(-int(r.x),int(r.x)+1):
					var e := Vector2(a,b).rotated(lean)
					var at := Vector2i(q)+Vector2i(a,b)
					if (e/r).length_squared()<=1. and Rect2i(0,0,N,N).has_point(at): im.set_pixelv(at,Color.WHITE)
	l.light_projector = ImageTexture.create_from_image(im)

func tick(now: float) -> void:
	if town.eye.position.distance_squared_to(ROOT_C)>900.: return
	var beat := floorf(now*15.)/15.
	for k: Array in bells: k[0].rotation = Vector3(.10*sin(beat*1.7+k[1]),.3*sin(beat*.5),.14*sin(beat*1.2+k[1]))

# --- 큰길: 걷는 폭을 아스팔트와 흰 줄로 긋는다 ---------------------------------------------
# 여러모꼴을 50 cm 칸으로 잘라 땅의 높이에 앉힌다
func lay_c(title: String,ring: PackedVector2Array,lift: Callable) -> void:
	var box := Rect2(ring[0],Vector2.ZERO)
	for p in ring: box = box.expand(p)
	for x_ in range(floori(box.position.x*2.),ceili(box.end.x*2.)):
		for z_ in range(floori(box.position.y*2.),ceili(box.end.y*2.)):
			var x := x_*.5
			var z := z_*.5
			for part: PackedVector2Array in Geometry2D.intersect_polygons(ring,PackedVector2Array([Vector2(x,z),Vector2(x+.5,z),Vector2(x+.5,z+.5),Vector2(x,z+.5)])):
				var t := Geometry2D.triangulate_polygon(part)
				for i in range(0,t.size(),3):
					var v := []
					var u := []
					for k in 3:
						var q := part[t[i+k]]
						v.append(Vector3(q.x,lift.call(q.x,q.y),q.y))
						u.append(q+Vector2(80.,110.))
					kit._tri(title,v,u,Vector3.UP)
func stripe_(title: String,ps: Array,out: float,wide: float,lift: float) -> void:      # 길섶을 따르는 띠. out 은 오른쪽으로 비킨 거리
	var run := 0.
	for i in ps.size()-1:
		var a := Vector2(ps[i][0],ps[i][1])
		var b := Vector2(ps[i+1][0],ps[i+1][1])
		var n := (b-a).normalized().orthogonal()
		var m := ceili(a.distance_to(b)/.5)
		for j in m:
			var p := a.lerp(b,float(j)/m)
			var q := a.lerp(b,float(j+1)/m)
			var v := [p+n*out,q+n*out,q+n*(out+wide),p+n*(out+wide)].map(func(o: Vector2) -> Vector3: return Vector3(o.x,land(o.x,o.y)+lift,o.y))
			var l := p.distance_to(q)
			if ((v[1]-v[0]) as Vector3).cross(v[3]-v[0]).y>0.: v = [v[3],v[2],v[1],v[0]]
			kit.quad(title,v,[Vector2(run,0),Vector2(run+l,0),Vector2(run+l,wide),Vector2(run,wide)])
			run += l
func road_c() -> void:
	lay_c("mw_road",ring_("road"),func(x: float,z: float) -> float: return land(x,z)+.012)
	var r: Array = data_().road
	var n := r.size()
	stripe_("pz_ivory",r.slice(0,2),-.46,.10,.024)
	stripe_("pz_grate",r.slice(0,2),-.02,.26,.020)
	stripe_("pz_ivory",r.slice(n-4,n-1),-.34,.10,.024)
	stripe_("pz_ivory",r.slice(n-7,n-3),-.34,.10,.024)
	for k: Array in [[-17.4,-55.2],[-12.2,-64.3]]:      # 맨홀 뚜껑
		var o := Vector3(k[0],land(k[0],k[1])+.02,k[1])
		var s: Vector2 = town.extent("cn_hole")*.5
		kit.quad("cn_hole",[o+Vector3(-s.x,0,-s.y),o+Vector3(s.x,0,-s.y),o+Vector3(s.x,0,s.y),o+Vector3(-s.x,0,s.y)],[Vector2.ZERO,Vector2(s.x*2.,0),s*2.,Vector2(0,s.y*2.)])
	# 집 쪽 길섶의 풀
	for i in 60:
		var t := dice.randf()
		var p := Vector2(r[0][0],r[0][1]).lerp(Vector2(r[1][0],r[1][1]),t)+Vector2(-.10-.15*dice.randf(),.05)
		blade_p(["qt_grass0","mw_weed2","qt_fern"][i%3],Vector3(p.x,land(p.x,p.y)-.02,p.y),dice.randf_range(.25,.55))

# --- 두 길 사이의 푸른 섬 --------------------------------------------------------
func isle_y(x: float,z: float) -> float:
	var far := 9.
	var ring := ring_("isle")
	for i in ring.size(): far = minf(far,Geometry2D.get_closest_point_to_segment(Vector2(x,z),ring[i],ring[(i+1)%ring.size()]).distance_to(Vector2(x,z)))
	return land(x,z)+.24+.55*(1.-exp(-far*.7))
func isle_c() -> void:
	var ring := ring_("isle")
	lay_c("gk_turf",ring,isle_y)
	for i in ring.size():      # 둘레돌
		var a := ring[i]
		var b := ring[(i+1)%ring.size()]
		var m := ceili(a.distance_to(b)/.62)
		for j in m:
			var p := a.lerp(b,(j+.03)/m)
			var q := a.lerp(b,(j+.97)/m)
			kit.beam("mw_cope",Vector3(p.x,land(p.x,p.y)+.13,p.y),Vector3(q.x,land(q.x,q.y)+.13,q.y),.38,.24)
	var box := Rect2(ring[0],Vector2.ZERO)
	for p in ring: box = box.expand(p)
	var inner: PackedVector2Array = Geometry2D.offset_polygon(ring,-.25)[0]
	for i in 620:
		var p := box.position+Vector2(dice.randf(),dice.randf())*box.size
		if not Geometry2D.is_point_in_polygon(p,inner): continue
		blade_p(["qt_grass0","qt_grass1","qt_grass0","qt_fern","mw_weed1","mw_weed0"][i%6],Vector3(p.x,isle_y(p.x,p.y)-.03,p.y),dice.randf_range(.45,1.0))
	for k: Array in [[-15.3,-58.6,.55,0],[-14.6,-60.2,.60,1],[-12.9,-60.7,.50,0],[-14.5,-56.3,.48,2],[-10.1,-60.6,.55,1],[-9.8,-57.7,.52,0],[-13.3,-53.0,.45,1],[-10.8,-54.2,.46,2]]:
		var at := Vector3(k[0],isle_y(k[0],k[1])+.24,k[1])
		crown_([at],at.y-.3,k[2]*.9,k[2]*.9,190.,"qt_leaf")      # 잎이 둥글게 우거진 위로 꽃이 나온다
		hydra(at+Vector3.UP*.06,k[2],k[2]*1.3,["ot_fl_blue","ot_fl_violet","ot_fl_pink"][k[3]],12)
	# 유월의 벚나무 한 그루. 꽃은 지고 잎이 짙다
	bark_ = SurfaceTool.new()
	bark_.begin(Mesh.PRIMITIVE_TRIANGLES)
	tips_ = []
	var o := Vector3(-12.3,isle_y(-12.3,-57.6)-.08,-57.6)
	stem_([[o,.27],[o+Vector3(.02,.3,0),.20],[o+Vector3(.10,1.1,.05),.165],[o+Vector3(.06,1.9,.12),.16],[o+Vector3(.10,2.3,.12),.10]],10,.05)
	for k: Array in [[Vector3(-.8,.75,.35),1.5,.12],[Vector3(.75,.8,-.3),1.5,.12],[Vector3(.1,1.1,.7),1.4,.10],[Vector3(-.1,1.2,-.6),1.4,.10]]: branch_(o+Vector3(.07,1.85,.11),k[0],k[1],k[2],2)
	var node := MeshInstance3D.new()
	node.name = "sakura"
	node.mesh = bark_.commit()
	node.material_override = town.skin("al_bark")
	town.stage.add_child(node)
	crown_(tips_,o.y+2.1,.55,.85,62.,"qt_leaf")
	# 갈림길의 나무 푯말과 볼록 거울
	sign_c(Vector3(-15.35,isle_y(-15.35,-59.6)-.05,-59.6))

func crown_(tips: Array,low: float,small: float,big: float,thick: float,title: String) -> void:
	var sun: Vector3 = life.quiet.SUN.normalized()
	for t: Vector3 in tips:
		var r := dice.randf_range(small,big)
		for i in int(thick*r*r):
			var n := Vector3(dice.randfn(),dice.randfn()*.8+.25,dice.randfn()).normalized()
			var q := t+Vector3(n.x,n.y*.65,n.z)*r*pow(dice.randf(),.33)
			if q.y<low: continue
			var face := (n+Vector3(dice.randfn(),dice.randfn()+.4,dice.randfn())*.55).normalized()
			var x := face.cross(Vector3(dice.randfn(),dice.randfn(),dice.randfn())).normalized()
			var art := title+str(int(clampf(.42+n.dot(sun)*.40+n.y*.16+dice.randfn()*.14,0.,.999)*3.))
			if art not in leaf_p: leaf_p[art] = []
			leaf_p[art].append(Transform3D(Basis(x,face.cross(x).normalized(),face)*dice.randf_range(.75,1.1),q))

func sign_c(o: Vector3) -> void:
	kit.stand(o,-.55)
	kit.box("wb_pine",-.05,.05,0.,2.05,-.05,.05)
	kit.turn("cf_beam",kit.p(0.,2.05,0.),[[.07,.0],[.0,.08]],4)
	for k: Array in [[1.70,"cn_way0",.0],[1.42,"cn_way1",.0],[1.14,"cn_way2",.0]]: board(k[1],Rect2(-.42,k[0],.84,.21),-.056)
	kit.stand(Vector3.ZERO,0.)

# --- 계단 양옆의 꺼진 땅을 받치는 돌담과 풀 둑 ---------------------------------------------
func banks_c() -> void:
	var mason: RefCounted = midway.new()
	mason.town = town
	mason.kit = kit
	mason.wound = true
	var parts: Array = midway.data().east.camphor
	for part: Dictionary in parts: mason.wall(part)
	kit.stand(Vector3.ZERO,0.)
	for k: Array in [[parts[0].line,[[-16.5,-72.1,11.1],[-15.1,-72.1,11.2],[-13.5,-72.0,11.3]],.55],[parts[1].line,[[-10.7,-69.5,9.40],[-9.5,-69.3,9.80],[-7.6,-69.3,9.90],[-6.0,-69.3,9.95]],.35]]:
		var a: Array = k[0]
		var b: Array = k[1]
		for i in a.size()-1:
			var c := func(x: float,t: float) -> Vector3:
				var p := Vector3(lerpf(a[i][0],a[i+1][0],x),lerpf(a[i][2],a[i+1][2],x)-.04,lerpf(a[i][1],a[i+1][1],x))
				return p.lerp(Vector3(lerpf(b[i][0],b[i+1][0],x),lerpf(b[i][2],b[i+1][2],x),lerpf(b[i][1],b[i+1][1],x)),t)+Vector3.UP*.16*sin(t*PI)
			for m in 3:
				for n in 4:
					var v := [c.call(m/3.,(n+1)/4.),c.call((m+1)/3.,(n+1)/4.),c.call((m+1)/3.,n/4.),c.call(m/3.,n/4.)]
					kit.quad("gk_turf",v,v.map(func(o: Vector3) -> Vector2: return Vector2(o.x+80.,o.z+110.)))
			kit.beam("mw_cope",Vector3(a[i][0],a[i][2]-.02,a[i][1]-.06),Vector3(a[i+1][0],a[i+1][2]-.02,a[i+1][1]-.06),.14,.32)
			for m in 30: blade_p(["qt_fern","qt_grass0","qt_grass1","mw_weed1","qt_fern"][m%5],c.call(dice.randf(),dice.randf_range(.08,.95))-Vector3.UP*.03,dice.randf_range(.5,1.1))
			hydra(c.call(.5,k[2])+Vector3.UP*.30,.48,.64,["ot_fl_blue","ot_fl_violet","ot_fl_pink"][i],9)
	# 흰 건물로 드는 길의 동쪽 턱
	kit.beam("mw_cope",Vector3(-10.72,8.95,-67.3),Vector3(-10.72,9.42,-69.6),.34,.5)
	# 옛 축대의 끝: 풀과 수국으로 덮는다
	for i in 150:
		var x := dice.randf_range(-8.7,-6.1)
		var z := dice.randf_range(-61.2,-55.8)
		blade_p(["qt_fern","qt_grass0","qt_grass1"][i%3],Vector3(x,land(x,z)-.04,z),dice.randf_range(.5,1.1))
