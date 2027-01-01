extends "res://pixel/QuietCycle.gd"
# 전철 보는 자리 앞의 빵집(QuietLife.gd 가 부른다). 옛 벽돌집(homes/B2397.gd)을 걷어 낸 터의 서쪽 반.
# 집이 통째로 벽돌 화덕 모양이다. 둥근 구리 지붕, 앞면 전체를 도려낸 큰 아치, 그 안쪽 끝에서 진짜 화덕이 탄다. 저녁 다섯 시에 한 번 더 굽는다.
# 여기 좌표는 옛 벽돌집의 것 그대로다: u 는 길을 따라 동쪽, y 는 4.92 m 에서 잰 높이, d 는 안쪽. 앞벽은 d=-1.
const AT_B := Vector3(-57.186,4.92,-33.105)
const WAY_B := .267
const MID_B := 4.3
const SPRING := .9                  # 아치가 시작하는 높이
const OUT_B := 4.25                 # 앞벽 바깥 반지름
const HOLE_B := 2.75                # 유리창 반지름
const FLOOR_B := -1.05
const BACK_B := 5.2
const GLASS_B := -.52

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 5005
	start(life.village,Vector3.ZERO,0.)
	var node := Node3D.new()
	node.name = "bread"
	var was: Array = [town.stage,town.bins]
	was[0].add_child(node)
	town.stage = node
	town.bins = {}
	face_b()
	front_b()
	roof_b()
	sign_b()
	hearth_b()
	shelves_b()
	street_b()
	town.pack()
	for h: Array in [[MID_B-HOLE_B,3.50],[5.10,MID_B+HOLE_B]]: kit.glass([Vector2(h[0],1.1),Vector2(h[1],1.1),Vector2(h[1],-.32),Vector2(h[0],-.32)],GLASS_B,node,.10)
	kit.glass(bow(MID_B,1.26,HOLE_B-.10),GLASS_B,node,.12)
	town.stage = was[0]
	town.bins = was[1]
	for title: String in leaf_p: life.quiet.scatter(title,leaf_p[title],false)
func face_b() -> void: kit.stand(AT_B,WAY_B)
func bow(u: float,y: float,r: float,n := 20) -> Array:      # 반달. 왼쪽부터 시계 방향
	return range(n+1).map(func(i: int) -> Vector2: return Vector2(u-cos(PI*i/n)*r,y+sin(PI*i/n)*r))

# 반달 모양으로 도려낸 벽. 반지름 ro 에서 ri 까지, 아래로 low 까지 곧게 내려온다
func arch_(title: String,u: float,y: float,ro: float,ri: float,d: float,low: float,n := 28) -> void:
	for i in n:
		var a := PI*i/n
		var b := PI*(i+1)/n
		kit.slab(title,[Vector2(u-cos(a)*ro,y+sin(a)*ro),Vector2(u-cos(b)*ro,y+sin(b)*ro),Vector2(u-cos(b)*ri,y+sin(b)*ri),Vector2(u-cos(a)*ri,y+sin(a)*ri)],d,y+ro)
	for s: float in [-1.,1.]:
		var l := minf(u+s*ro,u+s*ri)
		var r := maxf(u+s*ro,u+s*ri)
		kit.slab(title,[Vector2(l,y),Vector2(r,y),Vector2(r,low),Vector2(l,low)],d,y+ro)
# 아치의 안쪽 면(도려낸 두께)
func throat(title: String,u: float,y: float,r: float,d0: float,d1: float,low: float,n := 28) -> void:
	for i in n:
		var a := PI*i/n
		var b := PI*(i+1)/n
		kit.quad(title,[kit.p(u-cos(a)*r,y+sin(a)*r,d1),kit.p(u-cos(b)*r,y+sin(b)*r,d1),kit.p(u-cos(b)*r,y+sin(b)*r,d0),kit.p(u-cos(a)*r,y+sin(a)*r,d0)],[Vector2(i*r*PI/n,0),Vector2((i+1)*r*PI/n,0),Vector2((i+1)*r*PI/n,d1-d0),Vector2(i*r*PI/n,d1-d0)])
	kit.flank(title,u-r,low,y,d0,d1,1.)
	kit.flank(title,u+r,low,y,d0,d1,-1.)
# 세워 쌓은 벽돌 한 바퀴
func ring_b(u: float,y: float,r: float,long: float,d: float,low: float,thick := .12) -> void:
	var n := roundi(PI*r/.105)
	for i in n:
		var a := PI*(i+.5)/n
		var q := Vector2(-cos(a),sin(a))
		kit.beam("of_solid",kit.p(u+q.x*(r+.01),y+q.y*(r+.01),d),kit.p(u+q.x*(r+long),y+q.y*(r+long),d),.092,thick)
	var m := roundi((y-low)/.105)
	for i in m:
		for s: float in [-1.,1.]: kit.box("of_solid",minf(u+s*(r+.01),u+s*(r+long)),maxf(u+s*(r+.01),u+s*(r+long)),low+i*(y-low)/m+.006,low+(i+1)*(y-low)/m-.006,d-thick*.5,d+thick*.5)

func front_b() -> void:
	arch_("of_brick",MID_B,SPRING,OUT_B,3.42,-1.0,-2.4)
	throat("of_solid",MID_B,SPRING,3.42,-1.0,-.84,-2.4)
	# 화덕 아가리처럼 세 겹으로 파고든 벽돌 테
	for j in 3: ring_b(MID_B,SPRING,3.20-j*.225,.22,-.84+j*.12,-1.45)
	arch_("of_solid",MID_B,SPRING,3.44,HOLE_B,-.50,-1.45)
	# 앞벽의 갓돌과 이맛돌
	for i in 34:
		var a := PI*(i+.5)/34.
		var q := Vector2(-cos(a),sin(a))
		var t := Vector2(sin(a),cos(a))*.205
		kit.beam("of_step",kit.p(MID_B+q.x*(OUT_B+.05)-t.x,SPRING+q.y*(OUT_B+.05)-t.y,-.94),kit.p(MID_B+q.x*(OUT_B+.05)+t.x,SPRING+q.y*(OUT_B+.05)+t.y,-.94),.13,.36)
	kit.prism("of_step",[Vector2(MID_B-.24,SPRING+3.62),Vector2(MID_B+.24,SPRING+3.62),Vector2(MID_B+.15,SPRING+2.72),Vector2(MID_B-.15,SPRING+2.72)],-1.10,-.5,5.)
	for s: float in [-1.,1.]:
		kit.box("of_step",MID_B+s*3.83-.50,MID_B+s*3.83+.50,SPRING-.09,SPRING+.07,-1.09,-.8)
		kit.box("of_base",MID_B+s*3.83-.46,MID_B+s*3.83+.46,-2.4,-.95,-1.07,-.8)
	# 창 밑의 벽과 문턱, 디딤돌
	for h: Array in [[MID_B-HOLE_B-.05,3.50],[5.10,MID_B+HOLE_B+.05]]:
		kit.slab("of_brick",[Vector2(h[0],-.36),Vector2(h[1],-.36),Vector2(h[1],-2.4),Vector2(h[0],-2.4)],-.62,3.)
		kit.box("of_step",h[0],h[1],-.42,-.34,-.76,-.40)
		kit.casing("cf_frame",Rect2(h[0],-.34,h[1]-h[0],1.46),GLASS_B,Vector2i(3,1),.06,.11,.032)
		for e: Array in [[h[0]+.02,1.],[h[1]-.02,-1.]]: kit.flank("of_brick",e[0],-2.4,-.36,-.62,-.3,-e[1])
	kit.box("of_step",3.44,5.16,-2.,-1.08,-1.28,-.30)
	kit.box("of_step",3.30,5.30,-2.,-1.28,-1.58,-1.0)
	# 안으로 젖힌 두 짝 문
	for s: float in [-1.,1.]:
		go(kit.p(4.3+s*.80,0.,GLASS_B),(kit.deep*.93+kit.right*-s*.36)*(1. if s<0. else -1.))
		var a := 0. if s<0. else -.78
		kit.casing("cf_frame",Rect2(a,-1.04,.78,2.12),.0,Vector2i(1,3),.07,.05,.03)
		kit.box("cf_frame",a+.06,a+.72,-1.0,-.42,-.014,.014)
		kit.box("cf_brass",a+(.66 if s<0. else .08),a+(.70 if s<0. else .12),-.12,.16,-.06,.06)
		face_b()
	kit.box("cf_frame",MID_B-HOLE_B,MID_B+HOLE_B,1.10,1.28,-.64,-.40)
	# 부챗살 창
	for r: float in [HOLE_B-.05,1.72,.66]:
		var ps := bow(MID_B,1.26,r,18)
		for i in 18: kit.beam("cf_frame" if r>2. else "cf_iron",kit.p(ps[i].x,ps[i].y-(.36 if r>2. else 0.)*0.,GLASS_B),kit.p(ps[i+1].x,ps[i+1].y,GLASS_B),.10 if r>2. else .04,.10 if r>2. else .05)
	for i in range(1,8):
		var a := PI*i/8.
		kit.beam("cf_iron",kit.p(MID_B-cos(a)*.66,1.26+sin(a)*.66,GLASS_B),kit.p(MID_B-cos(a)*(HOLE_B-.06),1.26+sin(a)*(HOLE_B-.06),GLASS_B),.04,.05)
	# 어깨의 벽등
	for u: float in [.50,8.10]:
		kit.box("cf_iron",u-.05,u+.05,.18,.56,-1.05,-1.0)
		stick("cf_iron",kit.p(u,.48,-1.03),kit.p(u,.52,-1.24),.03)
		kit.turn("cf_iron",kit.p(u,.42,-1.26),[[.10,.0],[.05,.12],[.03,.125],[.03,.0]],8)
		kit.turn("cf_bulb",kit.p(u,.16,-1.26),[[.28,.0],[.28,.075],[.03,.055],[.0,.0]],8)
		town.lamp(kit.p(u,.25,-1.55),"ffb466",1.0,2.6)

# 둥근 구리 지붕과 굴뚝, 옆벽과 뒷벽
func roof_b() -> void:
	const R := 4.02
	const N := 22
	for i in N:
		var a := PI*i/N
		var b := PI*(i+1)/N
		for k: Array in [[R,false,"bd_copper",BACK_B+.2],[R-.16,true,"of_brick",BACK_B]]:
			var r: float = k[0]
			var v := [kit.p(MID_B-cos(a)*r,SPRING+sin(a)*r,k[3]),kit.p(MID_B-cos(b)*r,SPRING+sin(b)*r,k[3]),kit.p(MID_B-cos(b)*r,SPRING+sin(b)*r,-.9),kit.p(MID_B-cos(a)*r,SPRING+sin(a)*r,-.9)]
			var t := [Vector2(0,i*R*PI/N),Vector2(0,(i+1)*R*PI/N),Vector2(6.1,(i+1)*R*PI/N),Vector2(6.1,i*R*PI/N)]
			if k[1]:
				v = [v[1],v[0],v[3],v[2]]
				t = [t[1],t[0],t[3],t[2]]
			kit.quad(k[2],v,t)
	for s: float in [-1.,1.]:
		kit.flank("of_brick",MID_B+s*3.98,-2.4,SPRING+.05,-1.,BACK_B,s)
		kit.flank("hu_cream",MID_B+s*3.84,FLOOR_B,SPRING+.05,-.5,BACK_B,-s)
		kit.beam("ot_tin",kit.p(MID_B+s*4.08,SPRING+.02,-.7),kit.p(MID_B+s*4.08,SPRING-.03,BACK_B),.11,.10)
		kit.flank("of_base",MID_B+s*4.02,-2.4,-1.1,-1.,BACK_B,s)
	# 뒷벽: 위 골목에서 보인다
	go(kit.p(MID_B*2.,0.,BACK_B),-kit.right)
	arch_("of_brick",MID_B,SPRING,R+.05,1.05,.0,-2.4)
	kit.slab("of_brick",[Vector2(MID_B-1.06,SPRING),Vector2(MID_B+1.06,SPRING),Vector2(MID_B+1.06,-2.4),Vector2(MID_B-1.06,-2.4)],.0,5.)
	kit.slab("wb_cur",bow(MID_B,SPRING,1.05,14),.10,2.)
	ring_b(MID_B,SPRING,1.05,.22,-.03,SPRING-.05)
	for i in range(1,4): kit.beam("cf_frame",kit.p(MID_B,SPRING,.04),kit.p(MID_B-cos(PI*i/4.)*1.05,SPRING+sin(PI*i/4.)*1.05,.04),.05,.05)
	kit.box("of_step",MID_B-1.3,MID_B+1.3,SPRING-.10,SPRING,-.12,.1)
	for i in 30:
		var a := PI*(i+.5)/30.
		var q := Vector2(-cos(a),sin(a))*(R+.09)
		var t := Vector2(sin(a),cos(a))*.22
		kit.beam("of_step",kit.p(MID_B+q.x-t.x,SPRING+q.y-t.y,.02),kit.p(MID_B+q.x+t.x,SPRING+q.y+t.y,.02),.12,.28)
	face_b()
	# 굴뚝. 화덕 등에서 곧장 올라와 지붕을 뚫는다
	const C := MID_B
	const D := 3.7
	for k: Array in [[1.55,5.6,.62],[5.6,8.3,.55],[8.3,9.5,.49]]:
		var w: float = k[2]
		kit.slab("of_brick",[Vector2(C-w,k[1]),Vector2(C+w,k[1]),Vector2(C+w,k[0]),Vector2(C-w,k[0])],D-w,10.)
		for s: float in [-1.,1.]: kit.flank("of_brick",C+s*w,k[0],k[1],D-w,D+w,s)
		go(kit.p(C+w,0.,D+w),-kit.right)
		kit.slab("of_brick",[Vector2(0.,k[1]),Vector2(w*2.,k[1]),Vector2(w*2.,k[0]),Vector2(0.,k[0])],.0,10.)
		face_b()
		kit.box("of_step",C-w-.05,C+w+.05,k[1]-.10,k[1]+.02,D-w-.05,D+w+.05)
	kit.box("of_solid",C-.60,C+.60,9.5,9.72,D-.60,D+.60)
	kit.box("of_step",C-.66,C+.66,9.72,9.82,D-.66,D+.66)
	for s: float in [-.25,.25]: kit.turn("ot_pot_clay",kit.p(C+s,9.82,D),[[.46,.0],[.46,.15],[.40,.17],[.0,.19]],10)
	for y: float in [6.1,7.9]: kit.box("cf_iron",C-.585,C+.585,y,y+.06,D-.585,D+.585)
	board("bd_stack",Rect2(C-.40,5.72,.80,2.5),D-.565)
	go(kit.p(C+.55,0.,D-.55),kit.deep)
	board("bd_stack",Rect2(.15,5.72,.80,2.5),-.015)
	face_b()
	for i in 12: kit.box("cf_iron",C+.56,C+.66,5.3+i*.36,5.33+i*.36,D-.16,D+.16)
	life.vents.append([kit.p(C,10.4,D),16,3.0,.34,1.3])
	# 지붕의 둥근 환기창
	for d: float in [.9,2.6]:
		kit.turn("ot_tin",kit.p(MID_B-1.2,SPRING+3.72,d),[[.62,.0],[.52,.24],[.46,.24],[.46,.15],[.0,.15]],12)

# 아치를 따라 두른 글자와 매단 식빵
func sign_b() -> void:
	for i in 7:
		var a := deg_to_rad(156.-i*22.)
		var n: Vector3 = kit.right*cos(a)+Vector3.UP*sin(a)
		var x: Vector3 = kit.right*sin(a)-Vector3.UP*cos(a)
		var c: Vector3 = kit.p(MID_B,SPRING,-1.03)+n*3.84
		for j in 5: town.face("bd_b%d"%i if j<4 else "bd_a%d"%i,c+n*.41-x*.41-kit.deep*(.018*j),x,-n,Vector2(.82,.82),Vector2.ZERO,null,Vector2i.ONE,true)
	for i in 4:      # 글자를 비추는 등
		var a := deg_to_rad(144.-i*36.)
		var q: Vector3 = kit.p(MID_B+cos(a)*4.36,SPRING+sin(a)*4.36,-1.0)
		stick("cf_iron",q,q+Vector3.UP*.10-kit.deep*.62,.025)
		kit.turn("gk_paint1",q-kit.deep*.66-Vector3.UP*.05,[[.13,.0],[.11,.05],[.03,.13],[.0,.14]],10)
		town.lamp(q-kit.deep*.75-Vector3.UP*.22,"ffd9a0",.6,1.9)
	# 식빵 한 쪽 모양의 돌출 간판
	go(kit.p(.18,0.,-1.02),-kit.deep)
	var ring := [Vector2(.14,2.42),Vector2(.24,2.54),Vector2(.42,2.60),Vector2(.62,2.60),Vector2(.80,2.54),Vector2(.90,2.42),Vector2(.90,2.26),Vector2(.84,2.14),Vector2(.84,1.66),Vector2(.20,1.66),Vector2(.20,2.14),Vector2(.14,2.26)]
	for s: float in [-1.,1.]:
		go(kit.p(0. if s<0. else 1.04,0.,0.),kit.right*-s)
		kit.prism("bd_loaf",ring,-.11,.0,2.62,"bd_bun")
		board("bd_slice",Rect2(.24,1.70,.56,.58),-.118)
		face_b()
		go(kit.p(.18,0.,-1.02),-kit.deep)
	face_b()
	stick("cf_iron",kit.p(.18,2.78,-1.0),kit.p(.18,2.78,-2.02),.035)
	for d: float in [-1.28,-1.78]: stick("cf_iron",kit.p(.18,2.56,d),kit.p(.18,2.78,d),.02)
	stick("cf_iron",kit.p(.18,2.35,-1.0),kit.p(.18,2.76,-1.45),.025)

# 안쪽 끝의 화덕. 창 밖에서 불이 바로 보인다
func hearth_b() -> void:
	kit.flat("dg_doma",MID_B-3.9,MID_B+3.9,-.6,BACK_B,FLOOR_B)
	const Y := .02
	const D := 2.95
	arch_("of_brick",MID_B,Y,1.95,.66,D,FLOOR_B)
	kit.slab("of_brick",[Vector2(MID_B-.67,Y-.18),Vector2(MID_B+.67,Y-.18),Vector2(MID_B+.67,FLOOR_B),Vector2(MID_B-.67,FLOOR_B)],D,3.)
	throat("of_solid",MID_B,Y,.66,D,D+.75,Y-.18)
	ring_b(MID_B,Y,.66,.24,D-.03,Y-.15)
	ring_b(MID_B,Y,1.74,.20,D-.02,FLOOR_B)
	kit.box("of_step",MID_B-.95,MID_B+.95,Y-.26,Y-.17,D-.22,D+.7)
	board("bd_fire",Rect2(MID_B-.68,Y-.2,1.36,.90),D+.72)
	for i in 16:      # 둥근 등
		var a := PI*i/16.
		var b := PI*(i+1)/16.
		kit.quad("of_brick",[kit.p(MID_B-cos(a)*1.95,Y+sin(a)*1.95,BACK_B),kit.p(MID_B-cos(b)*1.95,Y+sin(b)*1.95,BACK_B),kit.p(MID_B-cos(b)*1.95,Y+sin(b)*1.95,D),kit.p(MID_B-cos(a)*1.95,Y+sin(a)*1.95,D)],[Vector2(0,0),Vector2(.38,0),Vector2(.38,2.2),Vector2(0,2.2)])
	town.lamp(kit.p(MID_B,Y+.2,D+.15),"ff8a3c",3.0,3.6)
	town.lamp(kit.p(MID_B,Y+.3,D-.9),"ff9a4c",1.2,3.0)
	# 아궁이의 쇠문, 굽는 중인 빵
	for s: float in [-1.,1.]: kit.turn("cf_iron",kit.p(MID_B+s*.98,Y+.35,D-.08),[[.09,.0],[.09,.03],[.0,.03]],8)
	kit.box("cf_iron",MID_B-.34,MID_B+.34,-.72,-.42,D-.05,D)
	board("gk_clock",Rect2(MID_B-.21,Y+1.12,.42,.42),D-.05)
	for i in 5: bread_b(1,kit.p(MID_B-.42+i*.21,Y-.17,D+.10+.06*(i%2)),kit.right,1.15)
	for w: Array in [[MID_B-3.82,MID_B-1.95],[MID_B+1.95,MID_B+3.82]]:
		board("bd_back",Rect2(w[0],FLOOR_B,w[1]-w[0],2.3),3.6)
	kit.slab("of_brick",bow(MID_B,SPRING+.2,3.72,22),3.66,5.)
	for d: float in [.55,2.35]: throat("of_solid",MID_B,SPRING,3.76,d-.14,d+.14,FLOOR_B)      # 둥근 천장의 벽돌 갈비
	for s: float in [-1.,1.]:      # 천장을 비추는 등
		for d: float in [.2,1.5,2.9]: town.lamp(kit.p(MID_B+s*2.1,2.75,d),"ff9f58",1.15,2.9)
	# 시렁에 매단 밀 이삭 다발과 빵 굽는 삽
	stick("cf_beam",kit.p(MID_B-3.3,2.95,1.2),kit.p(MID_B+3.3,2.95,1.2),.07)
	for i in 11:
		var o: Vector3 = kit.p(MID_B-2.9+i*.58,2.92,1.2)
		for j in 5: stick("bd_long",o,o+Vector3((j-2)*.045,-.44-.03*(j%2),.05*((j*3)%4-1.5)),.022)
		stick("cf_red",o-Vector3.UP*.14-kit.right*.035,o-Vector3.UP*.14+kit.right*.035,.06)
	# 반죽대와 밀가루 자루, 식힘 선반
	kit.box("bd_wood",1.0,3.1,-.24,-.16,1.25,2.05)
	for u: float in [1.1,2.9]: for d: float in [1.32,1.95]: kit.box("cf_beam",u,u+.09,FLOOR_B,-.24,d,d+.09)
	for i in 9: kit.turn("of_lace",kit.p(1.25+(i%5)*.27,-.16,1.45+.28*(i/5)),[[.085,.0],[.07,.05],[.025,.095],[.0,.08]],8)
	for i in 4:
		for k in 2: kit.box("bd_sack",.58+k*.50,1.04+k*.50,FLOOR_B+i*.17,FLOOR_B+.16+i*.17,2.7+.03*(i%2),3.35)
	for y: float in [-.55,-.15,.25,.65]:
		kit.box("cf_iron",6.35,7.95,y-.02,y,2.35,2.95)
		for i in 6: bread_b([1,0,2,3][int((y+.6)*2.5)%4],kit.p(6.55+i*.25,y,2.55),kit.deep,1.)
	for u: float in [6.33,7.93]: for d: float in [2.35,2.92]: kit.box("cf_iron",u,u+.03,FLOOR_B,.95,d,d+.03)
	# 둥근 천장에서 내려온 등
	for q: Vector2 in [Vector2(2.5,.7),Vector2(6.1,.7),Vector2(4.3,1.6)]:
		stick("cf_iron",kit.p(q.x,3.6,q.y),kit.p(q.x,2.36,q.y),.014)
		kit.turn("gk_white",kit.p(q.x,2.10,q.y),[[.22,.0],[.20,.05],[.05,.22],[.03,.23]],14)
		kit.turn("br_globe",kit.p(q.x,2.05,q.y),[[.08,.0],[.07,.05],[.0,.06],[-.05,.0]],10)
		town.lamp(kit.p(q.x,1.75,q.y),"ffcf8c",1.7,3.8)
	life.later.append(["bd_baker_peel",kit.p(MID_B-.10,FLOOR_B,1.55),WAY_B+PI])
	life.later.append(["bd_girl_sell",kit.p(5.85,FLOOR_B,.72),WAY_B+.1])

# 빵 하나. 0 둥근 단팥빵, 1 식빵, 2 긴 빵, 3 밀가루 뿌린 시골빵
func bread_b(k: int,o: Vector3,x: Vector3,big := 1.) -> void:
	var up := Vector3.UP
	match k:
		0: kit.turn("bd_bun",o,[[.065*big,.0],[.055*big,.035*big],[.025*big,.062*big],[.0,.052*big]],8)
		1:
			kit.beam("bd_loaf",o-x*.13*big+up*.06*big,o+x*.13*big+up*.06*big,.12*big,.12*big)
			for s: float in [-.065,.065]: kit.turn("bd_bun",o+x*s*big+up*.10*big,[[.055*big,.0],[.045*big,.045*big],[.0,.068*big]],8)
		2:
			var a := o+x*.24*big+up*.035*big
			var b := o-x*.24*big+up*.035*big
			kit.beam("bd_long",b,a,.062*big,.062*big)
			kit.beam("bd_long",b.lerp(a,.12)+up*.012,b.lerp(a,.88)+up*.012,.078*big,.066*big)
		3: kit.turn("bd_round",o,[[.10*big,.0],[.085*big,.06*big],[.04*big,.11*big],[.0,.10*big]],10)

# 길가 진열창: 계단처럼 세 단으로 올린 빵
func shelves_b() -> void:
	for h: Array in [[MID_B-HOLE_B+.06,3.44,0],[5.16,MID_B+HOLE_B-.06,1]]:
		var a: float = h[0]
		var b: float = h[1]
		for j in 3:
			var y := -.30+j*.25
			var d := -.40+j*.25
			kit.box("bd_wood",a,b,y-.03,y,d,d+.27)
			kit.box("bd_wood",a,b,-.36,y,d+.24,d+.27)
			var k: int = [[0,2,3],[1,0,2]][h[2]][j]
			var gap: float = [.145,.30,.155,.25][k]
			var n := floori((b-a-.1)/gap)
			for i in n:
				if dice.randf()<.10: continue
				var o: Vector3 = kit.p(a+.05+gap*(i+.5),y,d+.12)
				if k==0:
					for q in 2: bread_b(0,o+kit.deep*(.055-.12*q)+kit.right*.02*q,kit.right,1.05)
					if i%2: bread_b(0,o+Vector3.UP*.055,kit.right,1.)
				elif k==2:
					bread_b(2,o,kit.deep*.55+kit.right*.12+Vector3.UP*.28,.9)
				else: bread_b(k,o,kit.deep if k==1 else kit.right,1.15)
			for i in 2: town.face("bd_tag",kit.p(a+.35+i*.95,y+.03,d-.012),kit.right,Vector3.DOWN,Vector2(.20,.13),Vector2.ZERO,null,Vector2i.ONE,true)
		town.lamp(kit.p((a+b)*.5,.92,-.18),"ffd498",1.1,1.7)
		kit.box("cf_bulb",a+.2,b-.2,1.05,1.08,-.34,-.30)

# 길가: 칠판, 빵 상자, 손님, 장작
func street_b() -> void:
	kit.beam("cf_beam",kit.p(7.50,-1.5,-1.22),kit.p(7.50,-.1,-1.04),.04,.04)
	kit.quad("bd_hours",[kit.p(7.20,-.12,-1.20),kit.p(7.90,-.12,-1.20),kit.p(7.90,-1.14,-1.42),kit.p(7.20,-1.14,-1.42)],[Vector2(0,0),Vector2(.97,0),Vector2(.97,1.375),Vector2(0,1.375)])
	kit.box("cf_beam",7.17,7.93,-.14,-.08,-1.24,-1.16)
	for i in 5:
		kit.box("bd_wood",.95,1.80,-1.55+i*.19,-1.38+i*.19,-1.36+.02*(i%2),-1.02)
		board("bd_box",Rect2(.97,-1.55+i*.19,.81,.17),-1.368+.02*(i%2))
	for i in 5: bread_b(0,kit.p(1.06+i*.16,-.60,-1.2),kit.right,1.1)
	life.later.append(["bd_guest_look",kit.p(6.1,-1.28,-1.42),WAY_B+PI+.15])
	# 서쪽 옆벽에 기댄 장작
	go(kit.p(MID_B-3.98,0.,BACK_B-.3),-kit.deep)
	kit.box("cf_beam",.2,4.6,-.12,-.06,-.50,.0)
	brow("bd_copper",.1,4.7,.72,.62,.16)
	for j in 5:
		for i in 26: kit.beam(["cf_beam","wb_pine","bw_dark"][(i*3+j)%3],kit.p(.30+i*.165,.02+j*.125-.0,-.42),kit.p(.30+i*.165,.02+j*.125,-.03),.115,.105)
	face_b()
