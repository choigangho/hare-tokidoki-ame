extends "res://pixel/QuietKoshi.gd"
# 계단 골목 양옆의 살림집 두 채(QuietLife.gd 가 부른다). 들어가지 않는 집이라 네거리와 골목에서 보이는 면만 짓는다.
# 서쪽: 남색 기와에 바랜 푸른 널벽의 이층집(옛 B2383.2). 동쪽 아래: 갈색 널벽의 집(옛 B2395).
# 더 아래: 옛 두 집(B2391, B2397)의 민짜 벽에 널과 기둥, 창을 입힌다. 큰길 쪽 앞면은 그대로다.
# 면마다 [구멍, 창에 비치는 것]. 벽은 돌 밑동, 널, 회벽의 세 켜로 나누고 회벽은 비워 쉬게 한다.

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 2383
	start(life.village,Vector3.ZERO,0.)
	west_house()
	east_house()
	shelf()
	lower_west()
	lower_east()
	beds()
	mouth()

# 한 면. y 는 [밑, 돌 위, 널 위, 층 사이, 처마], art 는 [아래 널, 아래 벽, 위 벽]
func side_(o: Vector3,right: Vector3,long: float,y: Array,art: Array,holes: Array) -> void:
	go(o,right)
	var low := []
	var top := []
	for h: Array in holes: (low if (h[0] as Rect2).position.y<y[3] else top).append(h[0])
	kit.punched("kh_stone",0.,long,y[0],y[1],-.03,[],y[1])
	kit.box("mw_cope",0.,long,y[1]-.02,y[1]+.05,-.06,.0)
	kit.punched(art[1],0.,long,y[1],y[3],.0,low,y[3])
	kit.punched(art[2],0.,long,y[3],y[4],.0,top,y[4])
	var cuts := [0.]      # 허리 널은 문을 비켜 간다
	for h: Rect2 in low:
		if h.position.y<y[2]:
			cuts.append(h.position.x-.07)
			cuts.append(h.end.x+.07)
	cuts.append(long)
	for i in range(0,cuts.size(),2):
		kit.punched(art[0],cuts[i],cuts[i+1],y[1]+.05,y[2],-.03,[],y[2])
		kit.box("cf_beam",cuts[i],cuts[i+1],y[2],y[2]+.055,-.055,.0)
	kit.box("cf_beam",0.,long,y[3]-.06,y[3]+.06,-.05,.0)
	var n := maxi(1,roundi(long/2.2))
	for i in n+1: kit.box("cf_beam",clampf(long*i/n-.055,0.,long-.11),clampf(long*i/n+.055,.11,long),y[1]+.05,y[4],-.042,.02)
	for h: Array in holes:
		var r: Rect2 = h[0]
		frame_(r)
		board(h[1],r,.14)
		kit.casing("cf_beam",r,.05,Vector2i(maxi(2,roundi(r.size.x/.5)),2),.04,.05,.02)
		if h[1] in ["of_lace","of_drape0","of_drape1"]: town.lamp(kit.p(r.get_center().x,r.get_center().y,-.5),"ffc070",.4,1.8)
		if r.size.x>1.5 and r.position.y>y[3]:      # 위층 큰 창의 난간
			kit.box("cf_beam",r.position.x-.06,r.end.x+.06,r.position.y+.36,r.position.y+.395,-.22,-.185)
			kit.box("cf_beam",r.position.x-.06,r.end.x+.06,r.position.y-.02,r.position.y+.015,-.22,.0)
			for i in 11: kit.box("cf_beam",r.position.x-.05+i*(r.size.x+.08)/10.,r.position.x-.032+i*(r.size.x+.08)/10.,r.position.y,r.position.y+.36,-.21,-.195)

func dry_(a: float,b: float,y: float,list: Array) -> void:      # 창 앞에 걸친 장대와 빨래
	stick("vg_bamboo",kit.p(a,y,-.46),kit.p(b,y+.02,-.46),.034)
	for u: float in [a+.1,b-.1]: stick("cf_iron",kit.p(u,y+.02,.0),kit.p(u,y+.02,-.50),.022)
	var u := a+.18
	for k: Array in list:
		var e: Vector2 = town.extent(k[0])
		life.cloth(k[0],kit.p(u,y-.015,-.46),kit.right,Vector3.DOWN,Vector2(k[1],k[1]*e.y/e.x))
		u += k[1]+.05

func west_house() -> void:
	const NE := Vector3(-59.05,0.,-54.55)
	const L := 12.95
	const D := 6.56
	var a := Vector3(cos(.18),0.,sin(.18))
	var b := Vector3(-sin(.18),0.,cos(.18))
	var se := NE+b*D
	var y := [7.6,10.72,11.75,13.20,15.55]
	var art := ["kh_char","mn_rest","mw_shipe"]
	side_(NE,-a,L,y,art,[[Rect2(1.0,13.85,1.65,1.1),"of_drape0"],[Rect2(4.6,13.85,1.65,1.1),"mn_night"],[Rect2(8.4,13.85,1.65,1.1),"of_lace"],[Rect2(1.4,12.0,1.1,.8),"of_lace"],[Rect2(5.2,12.0,1.1,.8),"mn_night"]])
	brow("mw_tile",-.25,L,13.42,.62,.26)
	dry_(4.4,6.5,15.02,[["bw_wash1",.44],["kh_tee2",.46],["kh_shorts",.42]])
	kit.pipe("mw_pipe",.12,-.10,9.,15.4,.034)
	# 골목 쪽: 부엌문과 높은 창, 가스통
	side_(se,-b,D,y,art,[[Rect2(4.45,10.72,.86,1.86),"of_lace"],[Rect2(1.3,11.95,1.3,.85),"of_drape1"],[Rect2(.9,13.85,1.65,1.1),"of_lace"],[Rect2(4.1,13.95,1.1,.9),"mn_night"]])
	brow("mw_tile",-.25,D+.25,13.42,.62,.26)
	kit.box("hu_conc",4.3,5.46,9.4,10.70,-.40,.0)
	kit.box("mw_cope",4.28,5.48,10.66,10.72,-.42,.0)
	for i in 2:
		kit.turn("sl_grey",kit.p(3.35+i*.40,9.86,-.20),[[1.18,.0],[1.18,.09],[1.06,.10],[1.02,.14],[.94,.16],[.05,.16],[.0,.14]],12)
	kit.box("hu_conc",3.1,4.05,9.2,9.87,-.42,.0)
	for i in 2:      # 가스통의 목과 띠, 벽에 맨 사슬
		var q: Vector3 = kit.p(3.35+i*.40,9.86,-.20)
		kit.turn("mw_rust",q,[[.30,.0],[.30,.164],[.25,.164],[.25,.0]],12)
		kit.turn("cf_brass",q,[[1.27,.0],[1.27,.03],[1.17,.03]],8)
	kit.box("cf_iron",3.12,4.0,10.62,10.645,-.375,-.355)
	for u: float in [3.12,3.98]: kit.box("cf_iron",u,u+.02,10.62,10.645,-.375,.0)
	stick("cf_brass",kit.p(3.55,11.12,-.20),kit.p(3.05,11.86,-.06),.018)
	# 벽 밑: 바람구멍, 틈의 풀
	for u: float in [1.0,2.3]:
		kit.box("cf_iron",u,u+.36,10.30,10.50,-.045,.0)
		for i in 5: kit.box("cf_grey",u+.03+i*.065,u+.055+i*.065,10.31,10.49,-.055,-.04)
	for i in 15:
		var u := dice.randf_range(.1,6.4)
		if u<4.2 or u>5.5:
			var o: Vector3 = kit.p(u,0.,-.10)
			town.loose("mw_weed%d"%(dice.randi()%4),Vector3(o.x,path_y(o.z)+.02,o.z))
	# 부엌 환기구의 갓과 그을음, 문패 옆 전등
	kit.box("ot_tin",2.95,3.40,12.42,12.74,-.24,.0)
	board("mn_drip",Rect2(2.98,11.9,.40,.52),-.012)
	kit.turn("cf_bulb",kit.p(4.88,12.86,-.16),[[.0,.0],[-.03,.06],[-.10,.05],[-.13,.0]],10)
	kit.box("cf_iron",4.86,4.90,12.86,12.89,-.17,.0)
	town.lamp(kit.p(4.88,12.6,-.45),"ffc478",.9,3.)
	kit.box("cf_grey",2.86,3.10,11.86,12.20,-.12,.0)
	kit.pipe("mw_pipe",D-.14,-.10,9.6,15.4,.034)
	board("mn_drip",Rect2(D-.36,10.9,.42,1.9),-.012)
	# 아래쪽과 뒤
	side_(se-a*L,a,L,y,art,[[Rect2(1.2,13.75,1.65,1.2),"of_drape1"],[Rect2(5.2,13.75,1.65,1.2),"of_lace"],[Rect2(9.4,13.75,1.65,1.2),"mn_night"],[Rect2(8.8,11.75,1.65,1.1),"of_drape0"]])
	brow("mw_tile",.0,L+.25,13.42,.62,.26)
	dry_(1.0,3.2,15.08,[["bw_wash1",.44],["bw_wash1",.44],["kh_tee1",.46]])
	go(NE-a*L,b)
	kit.punched("mn_rest",0.,D,8.,15.55,.0,[],15.55)
	go(NE,-a)
	roof_ = "mw_tile"
	hip(-.55,L+.5,-.55,D+.55,15.57,17.15)

func east_house() -> void:
	const NW := Vector3(-56.30,0.,-50.02)
	const L := 11.0
	const D := 6.75
	var a := Vector3(cos(-.03),0.,sin(-.03))
	var b := Vector3(-sin(-.03),0.,cos(-.03))
	var y := [4.8,8.55,9.55,10.62,12.85]
	var art := ["kh_char","mn_rest","hu_clap"]
	side_(NW,b,D,y,art,[[Rect2(.9,11.2,1.65,1.1),"of_lace"],[Rect2(4.3,11.2,1.65,1.1),"of_drape1"],[Rect2(1.0,9.72,.9,.58),"mn_night"],[Rect2(4.5,9.6,1.3,.8),"of_drape0"]])
	brow("mw_tileb",-.25,D+.25,10.86,.55,.22)
	kit.pipe("mw_pipe",.14,-.10,7.2,12.7,.034)
	board("mn_drip",Rect2(.0,8.7,.42,1.4),-.012)
	life.pots(kit.p(3.2,7.45,-.42),1.6,4,.9)
	side_(NW+a*L,-a,L,y,art,[[Rect2(1.4,11.2,1.65,1.1),"mn_night"],[Rect2(4.9,11.2,1.65,1.1),"of_lace"],[Rect2(8.4,11.35,1.1,.9),"of_drape0"]])
	dry_(1.2,3.4,12.42,[["kh_tee2",.46],["bw_wash1",.44]])
	side_(NW+b*D,a,L,y,art,[[Rect2(1.2,11.1,1.65,1.2),"of_drape0"],[Rect2(5.0,11.1,1.65,1.2),"of_lace"],[Rect2(8.6,11.1,1.65,1.2),"mn_night"],[Rect2(2.6,9.62,1.65,.8),"of_lace"]])
	brow("mw_tileb",-.25,L,10.86,.55,.22)
	dry_(4.8,7.0,12.48,[["bw_wash1",.44],["kh_shorts",.42],["bw_wash1",.44]])
	go(NW+a*L+b*D,-b)
	kit.punched("mn_rest",0.,D,6.,12.85,.0,[],12.85)
	go(NW+a*L,-a)
	roof_ = "mw_tileb"
	hip(-.5,L+.55,-.55,D+.55,12.87,14.45)

# 쉬는 터 아래의 축대: 잘려 있던 흙 끝을 돌로 막고 위에 풀을 심는다
func shelf() -> void:
	const TOP := 12.92
	go(Vector3(-67.2,0.,-58.9),Vector3.RIGHT)
	kit.punched("kh_stone",0.,8.35,8.6,TOP,.0,[],TOP)
	kit.box("mw_cope",-.02,8.42,TOP,TOP+.12,-.06,.26)
	go(Vector3(-58.85,0.,-58.9),Vector3.FORWARD)
	kit.punched("kh_stone",0.,1.86,8.6,TOP,.0,[],TOP)
	kit.box("mw_cope",-.02,1.86,TOP,TOP+.12,-.06,.26)
	kit.quad("ot_soil",[Vector3(-67.2,TOP+.02,-60.7),Vector3(-58.9,TOP+.02,-60.7),Vector3(-58.9,TOP+.02,-59.),Vector3(-67.2,TOP+.02,-59.)],[Vector2(0,0),Vector2(8.3,0),Vector2(8.3,1.7),Vector2(0,1.7)])
	for i in 34:
		var o := Vector3(dice.randf_range(-66.8,-59.2),TOP+.02,dice.randf_range(-60.5,-59.25))
		town.loose("mw_weed%d"%(dice.randi()%4),o)

# 벽에서 튀어나오는 것만으로 살을 붙인다: 길이 벽에 바짝 붙어 있어 두께를 더할 수 없는 데
func thin(o: Vector3,right: Vector3,a: float,b: float,y: Array,holes: Array) -> void:
	go(o,right)
	kit.punched("mn_rest",a,b,y[0],y[2],-.015,[],y[2])
	kit.punched("kh_char",a,b,y[0],y[1],-.03,[],y[1])
	kit.box("cf_beam",a,b,y[1],y[1]+.055,-.055,.0)
	var n := maxi(1,roundi((b-a)/1.9))
	for i in n+1: kit.box("cf_beam",clampf(lerpf(a,b,float(i)/n)-.055,a,b-.11),clampf(lerpf(a,b,float(i)/n)+.055,a+.11,b),y[0],y[2],-.042,.0)
	for h: Array in holes:
		var r: Rect2 = h[0]
		board(h[1],r,-.05)
		kit.casing("cf_beam",r.grow(.04),-.055,Vector2i(3,2),.05,.07,.02)
		kit.box("cf_beam",r.position.x-.1,r.end.x+.1,r.position.y-.09,r.position.y-.03,-.14,.0)
		if h[1]!="mn_night": town.lamp(kit.p(r.get_center().x,r.get_center().y,-.5),"ffc070",.4,1.8)

func lower_west() -> void:
	var a := Vector3(cos(-.3),0.,-sin(-.3))
	var b := Vector3(a.z,0.,-a.x)      # 벽 안쪽(북)
	var o := Vector3(-75.853,0.,-43.655)
	var ne := o+a*15.37+b*4.72
	var y := [4.6,8.35,9.15,9.30,11.05]
	side_(ne+b*.16,-a,10.83,y,["kh_char","mn_rest","mn_rest"],[[Rect2(1.2,9.6,1.65,1.1),"of_lace"],[Rect2(4.9,9.6,1.65,1.1),"mn_night"],[Rect2(8.4,9.75,1.1,.9),"of_drape1"]])
	kit.pipe("mw_pipe",.3,-.10,7.,11.,.034)
	life.pots(kit.p(3.4,8.1,-.45),1.5,3,.85)
	thin(o+a*15.385-b*4.86,b,7.2,9.6,[5.86,8.7,11.05],[[Rect2(7.75,9.5,1.1,.85),"of_drape0"]])
	# 옛 창 둘 사이의 빈 벽: 허리 널과 가로 부재, 기둥
	kit.punched("kh_char",.0,7.2,5.86,6.62,-.03,[],6.62)
	for h: float in [6.62,9.26]: kit.box("cf_beam",.0,7.2,h,h+.055,-.055,.0)
	for u: float in [.0,1.2,3.95,5.75]: kit.box("cf_beam",u,u+.11,5.86,11.05,-.042,.0)
	street_lamp(-45.25)
	street_lamp(-36.6)

# 골목의 외등: 나무 기둥에 법랑 갓
func street_lamp(z: float) -> void:
	var o := Vector3(lee_(z)-.17,path_y(z)-.3,z)
	stick("cf_beam",o,o+Vector3.UP*3.35,.13)
	var e := o+Vector3(.52,3.12,0.)
	stick("cf_iron",o+Vector3.UP*3.05,e+Vector3.UP*.10,.03)
	kit.turn("cf_iron",e,[[.12,.0],[.11,.05],[.0,.19],[-.02,.19]],12)
	kit.turn("cf_bulb",e,[[.02,.0],[.0,.06],[-.07,.065],[-.12,.0]],10)
	town.lamp(e+Vector3.DOWN*.25,"ffc478",1.5,5.5)

func lower_east() -> void:
	var a := Vector3(cos(.267),0.,-sin(.267))
	var b := Vector3(a.z,0.,-a.x)
	var o := Vector3(-57.186,0.,-33.105)
	side_(o+a*15.5+b*5.36,-a,15.5,[2.4,7.0,7.85,8.7,11.7],["kh_char","mn_rest","mn_rest"],[[Rect2(1.4,9.6,1.65,1.1),"mn_night"],[Rect2(5.2,9.6,1.65,1.1),"of_lace"],[Rect2(8.9,9.6,1.65,1.1),"of_drape1"],[Rect2(12.7,9.6,1.65,1.1),"of_lace"]])
	dry_(8.6,10.9,10.95,[["bw_wash1",.44],["kh_tee1",.46],["kh_shorts",.42]])
	kit.pipe("mw_pipe",15.2,-.10,5.,11.6,.034)
	board("mn_drip",Rect2(15.0,7.3,.42,1.4),-.012)
	# 골목에 붙은 옆벽: 벽돌 위의 흰 벽
	thin(o-a*.015+b*5.2,-b,0.,6.17,[7.19,7.75,10.0],[[Rect2(.7,8.35,1.1,.85),"of_lace"],[Rect2(3.6,8.35,1.1,.85),"mn_night"]])

# 돌로 받친 담 한 토막. a 에서 b 로, 보는 쪽에서 왼쪽이 a
func dike(a: Vector2,b: Vector2,y0: float,y1: float,art := "kh_stone") -> void:
	var way := (b-a).normalized()
	go(Vector3(a.x,0.,a.y),Vector3(way.x,0.,way.y))
	var long := a.distance_to(b)
	kit.punched(art,0.,long,y0,y1,.0,[],y1)
	kit.box("mw_cope",-.03,long+.03,y1-.03,y1+.07,-.05,.24)

func earth(ps: Array,y: float,n: int) -> void:      # 담 위의 풀밭. 세모나 네모
	var c := Vector2.ZERO
	for p: Vector2 in ps: c += p/ps.size()
	for i in range(1,ps.size()-1):
		var t := [ps[0],ps[i],ps[i+1]]
		kit._tri("vg_grass",t.map(func(p: Vector2) -> Vector3: return Vector3(p.x,y,p.y)),t.map(func(p: Vector2) -> Vector2: return p+Vector2(70,70)),Vector3.UP)
	for i in n:
		var u := dice.randf()
		var v := dice.randf()*(1.-u)
		var k := 1+dice.randi()%(ps.size()-2)
		var q: Vector2 = c.lerp(ps[0]*(1.-u-v)+ps[k]*u+ps[k+1]*v,.88)
		var node: MeshInstance3D = town.loose(["mw_weed0","mw_weed1","qt_fern","mw_weed3"][dice.randi()%4],Vector3(q.x,y,q.y))
		node.scale = Vector3.ONE*dice.randf_range(.5,.95)

# 계단 동쪽의 풀밭을 두 단으로 고른다. 옛 땅이 두 겹이라 번쩍이던 자리다
func beds() -> void:
	var edge := func(z: float) -> Vector2: return Vector2(mid_(z)+1.24,z)
	for k: Array in [[-45.9,-40.3,7.34],[-40.3,-38.3,5.7]]:
		dike(edge.call(k[0]),edge.call(k[1]),k[2]-4.,k[2])
		earth([edge.call(k[0]),edge.call(k[1]),Vector2(-55.2,k[1]),Vector2(-55.2,k[0])],k[2]-.02,7)
		dike(edge.call(k[1]),Vector2(-55.2,k[1]),k[2]-2.,k[2])
	# 서쪽: 옛 돌이 비어져 나온 비탈을 두 단으로 받친다
	var lee := func(z: float) -> Vector2: return Vector2(mid_(z)-1.13,z)
	for k: Array in [[-49.7,-46.9,9.98],[-46.9,-43.95,8.22]]:
		dike(lee.call(k[1]),lee.call(k[0]),k[2]-4.,k[2])
		dike(Vector2(-63.5,k[1]),lee.call(k[1]),k[2]-3.,k[2])
		earth([lee.call(k[0]),lee.call(k[1]),Vector2(-63.5,k[1]),Vector2(-63.5,k[0])],k[2]-.02,8)
	for k: Array in [[-57.3,-44.8,.38,"ot_fl_violet",7],[-57.0,-43.6,.34,"ot_fl_blue",6],[-57.7,-41.6,.30,"ot_fl_pink",5]]: hydra(Vector3(k[0],7.33,k[1]),k[2],k[2]*1.7,k[3],k[4])

# 골목 어귀: 큰길과 만나는 두 담. 서쪽은 큰길의 돌담을 이어 돌리고 동쪽은 화단을 둔다
func mouth() -> void:
	var w := func(z: float) -> Vector2: return Vector2(mid_(z)-1.08,z)
	var e := func(z: float) -> Vector2: return Vector2(mid_(z)+1.21,z)
	const HIGH := 5.42
	var turn := Vector2(-62.08,-32.52)
	dike(turn,w.call(-33.3),1.8,HIGH,"fr_rock")
	dike(w.call(-33.3),w.call(-40.6),2.4,HIGH,"fr_rock")
	earth([w.call(-33.3),w.call(-40.6),Vector2(-62.7,-34.4),turn],HIGH-.02,12)
	const BED := 4.56
	var corner := Vector2(-57.0,-31.95)
	dike(e.call(-38.2),e.call(-32.8),2.4,BED)
	dike(e.call(-32.8),corner,1.6,BED)
	dike(corner,Vector2(-57.0,-33.3),1.6,BED)
	earth([e.call(-32.8),corner,Vector2(-57.0,-33.4),e.call(-38.2)],BED-.02,8)
	# 내려온 이를 맞는 수국. 벽돌집 사람이 심었다
	for k: Array in [[-57.55,-33.0,.44,"ot_fl_blue",9],[-58.35,-33.35,.36,"ot_fl_violet",7],[-58.2,-34.6,.40,"ot_fl_blue",8],[-58.6,-36.1,.27,"ot_fl_pink",5]]:
		hydra(Vector3(k[0],BED,k[1]),k[2],k[2]*1.7,k[3],k[4])
