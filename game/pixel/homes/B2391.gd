extends RefCounted
# 흰 이층집 왼쪽의 크림색 집. 앞으로 나온 단층과 돌출 현관, 기와를 얹은 이층. 자리는 본편의 뼈대(Bones.gd, 본편 RailGarden.gd)에서 쟀다.
# Kit 의 좌표: u 는 앞벽을 따라 오른쪽, y 는 거리의 높이 그대로, d 는 벽 안쪽(이층 앞벽 -4.86, 단층 앞벽 -6.06, 현관 앞벽 -6.97).
const ZERO := Vector3(-75.853,0.,-43.655)
const WAY := -.3
const U0 := 4.54
const U1 := 15.37
const F2 := -4.86
const F1 := -6.06
const FE := -6.97
const BACK := 4.72
const SILL := 5.42
const EAVE := 11.10
const UPPERS := [Rect2(12.255,9.52,1.65,1.1),Rect2(5.45,9.62,1.65,1.0)]
const LOWER := Rect2(12.255,6.72,1.65,1.1)
const SHOW := Rect2(4.96,5.99,3.72,2.13)
const PORCH := [8.83,12.25]
var town: Control
var kit: RefCounted

func build(village: RefCounted,_spec: Dictionary) -> void:
	town = village.town
	kit = load("res://pixel/Kit.gd").new()
	kit.town = town
	kit.stand(ZERO,WAY)
	walls()
	roof()
	wing()
	porch()
	hang()
	rooms()
	bank()

# 집 앞 축대. 원본(N285)처럼 평평한 앞면이 조금 뒤로 눕고, 돌계단이 앞면을 따라 비스듬히 오른다. 점은 [x,z,땅,꼭대기]
const LEAN := .09
func bank() -> void:
	rock([[-76.0,-35.6,1.3,5.36],[-76.0,-32.95,1.3,5.36],[-71.3,-32.3,1.6,5.36],[-70.7,-32.24,1.7,5.36],[-67.45,-31.9,2.1,2.98]],"st_bank_a")
	rock([[-71.25,-33.2,2.4,5.36],[-66.6,-32.85,2.1,5.36],[-66.5,-32.42,2.1,5.36],[-65.2,-32.5,2.3,5.30],[-62.5,-32.62,2.4,5.18],[-61.95,-32.9,2.4,5.14],[-61.95,-36.4,2.6,5.30]],"st_bank_b")
	# 마당: 축대 위의 흙과 마른 풀
	for q: Array in [[[-76.0,-36.4],[-76.0,-33.0],[-71.3,-32.4],[-71.25,-36.4]],[[-71.25,-36.4],[-71.25,-33.25],[-66.55,-32.9],[-66.55,-36.4]],[[-66.55,-36.4],[-66.55,-32.5],[-62.5,-32.7],[-61.95,-36.4]],[[-61.95,-36.4],[-62.5,-32.7],[-61.98,-32.95],[-61.95,-34]]]:
		var v: Array = q.map(func(e: Array) -> Vector3: return Vector3(e[0],5.33,e[1]))
		kit.quad("sl_earth",v,v.map(func(e: Vector3) -> Vector2: return Vector2(e.x,e.z)))
	# 물 관: 마당에서 나와 계단을 따라 비스듬히 내려오다 길가에서 꺾인다
	var out := Vector3(0,0,.13) if FileAccess.file_exists("res://pixel/art/st_bank_a.mesh") else Vector3.ZERO      # 빚은 담은 돌이 튀어나온 만큼 띄운다
	var a := Vector3(-72.2,4.95,-32.36)+out
	var b := Vector3(-68.6,2.95,-31.78)+out
	kit.beam("fr_tube",a,b,.11,.11)
	kit.beam("fr_tube",b,Vector3(-68.35,2.0,-31.72)+out,.11,.11)
	for t: float in [.05,.5,.95]: kit.beam("of_alu",a.lerp(b,t)+Vector3(-.03,.01,0),a.lerp(b,t)+Vector3(.03,-.01,0),.15,.15)
	# 녹슨 손잡이. 계단 바깥쪽을 따라 오른다
	var foot := Vector3(-67.55,2.95,-32.02)
	var head := Vector3(-70.75,5.36,-32.36)
	for i in 5:
		var o := foot.lerp(head,i/4.)
		kit.beam("vg_pipe",o,o+Vector3.UP*.85,.04,.04)
	for y: float in [.45,.85]: kit.beam("vg_pipe",foot+Vector3.UP*y,head+Vector3.UP*y,.04,.04)

	# 축대 위의 마른 덤불과 발치의 풀
	var dice := RandomNumberGenerator.new()
	dice.seed = 2391
	for i in 30:
		var t := dice.randf()
		var up := i<20
		var o := Vector3(lerpf(-75.8,-71.4,t),5.3,lerpf(-33.2,-32.6,t)) if i<9 else Vector3(lerpf(-66.3,-62.2,t),5.25,-32.85) if up else Vector3(lerpf(-75.8,-69.,t),lerpf(1.58,2.15,t),lerpf(-32.5,-31.62,t)) if i<25 else Vector3(lerpf(-66.2,-62.4,t),lerpf(2.36,2.69,t),lerpf(-32.05,-32.2,t))
		var title: String = "sl_dry" if up and i%4!=3 else "sl_lush"
		var s: Vector2 = town.extent(title)*dice.randf_range(.5,.8)*(1. if up else .42)
		for w: float in [.35,-.8]:
			var r := Vector3(cos(w),0,sin(w))
			town.face(title,o-r*s.x*.5+Vector3.UP*s.y,r,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)

func rock(ps: Array,title: String) -> void:
	var carved := FileAccess.file_exists("res://pixel/art/%s.mesh"%title)      # tools/pixel/stone.py 가 빚은 담. 없으면 판판한 담
	if carved:
		var wall: Node3D = load("res://pixel/stone/Stone.gd").stand(title,town.stage)
		var coat: ShaderMaterial = wall.get_child(0).material_override
		coat.set_shader_parameter("rake",1.)      # 해를 등진 자리라 노을빛이 옆에서 스치게 한다
		coat.set_shader_parameter("speckle",.35)
		coat.set_shader_parameter("tint",Color(.86,.84,.84))
	var along := 0.
	for i in ps.size()-1:
		var a := Vector3(ps[i][0],0,ps[i][1])
		var b := Vector3(ps[i+1][0],0,ps[i+1][1])
		var x := (b-a).normalized()
		var out := Vector3(-x.z,0,x.x)
		var long := a.distance_to(b)
		var at := func(o: Vector3,n: int,y: float,d := 0.) -> Vector3:      # 모서리는 이웃 벽과 만나도록 두 벽의 바깥쪽을 더해 민다
			var push := out
			var k := i+n
			if k>0 and k<ps.size()-1:
				var p := Vector3(ps[k][0]-ps[k-1][0],0,ps[k][1]-ps[k-1][1]).normalized()
				var q := Vector3(ps[k+1][0]-ps[k][0],0,ps[k+1][1]-ps[k][1]).normalized()
				var m := Vector3(-p.z-q.z,0,p.x+q.x).normalized()
				push = m/maxf(.5,m.dot(out))
			return o+push*(LEAN*(5.36-y)+d)+Vector3.UP*y
		var g0: float = ps[i][2]
		var g1: float = ps[i+1][2]
		var t0: float = ps[i][3]
		var t1: float = ps[i+1][3]
		if not carved: kit.quad("fr_rock",[at.call(a,0,t0),at.call(b,1,t1),at.call(b,1,g1),at.call(a,0,g0)],[Vector2(along,6.-t0),Vector2(along+long,6.-t1),Vector2(along+long,6.-g1),Vector2(along,6.-g0)])
		along += long
		if carved and absf(t0-t1)<.5: continue      # 빚은 담의 평평한 꼭대기는 돌과 풀로 끝난다. 계단 옆만 시멘트로 마감
		# 위 끝을 마감한 시멘트 띠: 앞면과 윗면
		kit.quad("hu_conc",[at.call(a,0,t0+.05,.05),at.call(b,1,t1+.05,.05),at.call(b,1,t1-.10,.05),at.call(a,0,t0-.10,.05)],[Vector2(along,0),Vector2(along+long,0),Vector2(along+long,.15),Vector2(along,.15)])
		kit.quad("hu_conc",[at.call(a,0,t0+.05,-.28),at.call(b,1,t1+.05,-.28),at.call(b,1,t1+.05,.05),at.call(a,0,t0+.05,.05)],[Vector2(along,.2),Vector2(along+long,.2),Vector2(along+long,.53),Vector2(along,.53)])
		kit.quad("hu_conc",[at.call(b,1,t1+.05,-.28),at.call(a,0,t0+.05,-.28),at.call(a,0,t0-.3,-.28),at.call(b,1,t1-.3,-.28)],[Vector2(0,0),Vector2(long,0),Vector2(long,.35),Vector2(0,.35)])

func walls() -> void:
	kit.punched("of_cream",U0,U1,8.6,EAVE+.1,F2,UPPERS,EAVE+.1)
	kit.punched("of_cream",10.8,U1,SILL,8.6,F2,[LOWER],EAVE+.1)
	for h: Rect2 in UPPERS+[LOWER]: window(h,F2)
	kit.box("sl_grey",10.8,U1+.03,8.62,8.70,F2-.05,F2)
	kit.flank("of_cream",U0,SILL,EAVE,F2,BACK,-1.)
	kit.flank("of_cream",U1,SILL,EAVE,F2,BACK,1.)
	kit.quad("of_cream",[kit.p(U1,EAVE,BACK),kit.p(U0,EAVE,BACK),kit.p(U0,SILL,BACK),kit.p(U1,SILL,BACK)],[Vector2(0,0),Vector2(10.8,0),Vector2(10.8,5.7),Vector2(0,5.7)])
	# 굽: 물기가 올라온 시멘트와 그 밑의 막돌
	for f: Array in [[U0,10.8,F1],[10.8,U1,F2]]:
		kit.slab("of_base",[Vector2(f[0]-.03,SILL+.42),Vector2(f[1]+.03,SILL+.42),Vector2(f[1]+.03,SILL-.5),Vector2(f[0]-.03,SILL-.5)],f[2]-.05,SILL+.42)
		kit.flat("of_step",f[0]-.03,f[1]+.03,f[2]-.05,f[2],SILL+.42)
		kit.slab("al_stone",[Vector2(f[0]-.05,SILL-.4),Vector2(f[1]+.05,SILL-.4),Vector2(f[1]+.05,2.2),Vector2(f[0]-.05,2.2)],f[2]-.10,SILL-.4)
	for e: Array in [[U0-.05,-1.],[U1+.05,1.]]:
		kit.flank("of_base",e[0],SILL-.5,SILL+.42,F2-.05,BACK,e[1])
		kit.flank("al_stone",e[0],2.0,SILL-.4,F2-.05,BACK,e[1])
	# 동쪽 벽의 창 둘과 부엌 환풍구
	var side: RefCounted = load("res://pixel/Kit.gd").new()
	side.town = town
	side.zero = kit.p(U1,0.,F2)
	side.right = kit.deep
	side.deep = -kit.right
	var was := kit
	kit = side
	for h: Rect2 in [Rect2(1.5,9.52,1.65,1.1),Rect2(1.6,6.8,.9,.7),Rect2(6.2,9.7,.75,.6)]:
		kit.slab("of_shop",[Vector2(h.position.x,h.end.y),h.end,Vector2(h.end.x,h.position.y),h.position],-.012,h.end.y+.4)
		frame(h,-.03,2 if h.size.x>1. else 1)
		eyebrow(h,0.)
	kit.box("ot_tin",3.4,3.78,7.9,8.28,-.20,0.)
	kit.pipe("sl_grey",.18,-.08,3.2,EAVE,.045)
	ac(4.6,8.85)
	kit = was

func frame(h: Rect2,d: float,n: int) -> void:
	kit.casing("of_alu",h,d,Vector2i(1,1),.05,.13)
	var w := (h.size.x-.10)/n
	for i in n: kit.casing("of_alu",Rect2(h.position.x+.05+i*w-.01,h.position.y+.05,w+.02,h.size.y-.10),d+(.03 if i%2 else -.01),Vector2i(1,1),.034,.032)
	kit.box("of_alu",h.position.x-.06,h.end.x+.06,h.position.y-.05,h.position.y,d-.16,d+.05)

func eyebrow(h: Rect2,d: float) -> void:      # 창 위의 함석 눈썹지붕
	kit.quad("hu_seam",[kit.p(h.position.x-.22,h.end.y+.32,d),kit.p(h.end.x+.22,h.end.y+.32,d),kit.p(h.end.x+.22,h.end.y+.14,d-.52),kit.p(h.position.x-.22,h.end.y+.14,d-.52)],[Vector2(0,0),Vector2(h.size.x+.44,0),Vector2(h.size.x+.44,.55),Vector2(0,.55)])
	kit.box("cf_frame",h.position.x-.22,h.end.x+.22,h.end.y+.10,h.end.y+.15,d-.53,d-.49)
	for u: float in [h.position.x-.12,h.end.x+.12]: kit.beam("cf_frame",kit.p(u,h.end.y-.10,d),kit.p(u,h.end.y+.14,d-.45),.035,.035)

func window(h: Rect2,d: float) -> void:
	for s: float in [1.,-1.]: kit.flank("of_side",h.position.x if s>0. else h.end.x,h.position.y,h.end.y,d,d+.2,s)
	kit.flat("of_side",h.position.x,h.end.x,d,d+.2,h.end.y,true)
	kit.flat("of_side",h.position.x,h.end.x,d,d+.2,h.position.y)
	frame(h,d+.07,2)
	eyebrow(h,d)
	# 쇠 난간에 얹은 화분
	kit.box("cf_iron",h.position.x-.05,h.end.x+.05,h.position.y-.10,h.position.y-.075,d-.36,d-.02)
	kit.box("cf_iron",h.position.x-.05,h.end.x+.05,h.position.y+.24,h.position.y+.265,d-.37,d-.345)
	for i in 9: kit.box("cf_iron",h.position.x-.05+i*h.size.x/7.7,h.position.x-.034+i*h.size.x/7.7,h.position.y-.09,h.position.y+.25,d-.365,d-.35)
	for i in 3: plant(h.position.x+.28+i*.52,h.position.y-.075,d-.20,.10,.17,i)

func plant(u: float,y: float,d: float,r: float,high: float,k: int) -> void:
	kit.turn(["ot_pot_clay","ot_pot_glaze","ot_pot_conc"][k%3],kit.p(u,y,d),[[high,.0],[high,r*.86],[high,r],[high-.04,r],[high-.04,r*.9],[.0,r*.66],[.0,.0]],10)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(u+y)
	for i in 22:
		var a := dice.randf()*TAU
		var out: Vector3 = kit.right*cos(a)+kit.deep*sin(a)
		var o: Vector3 = kit.p(u,y+high,d)+out*r*dice.randf()*.6
		var tip := o+out*dice.randf_range(.05,.17)+Vector3.UP*dice.randf_range(.06,.28)
		var side := out.cross(Vector3.UP)*dice.randf_range(.035,.06)
		var leaf := i<16 or k==1
		kit.quad("ot_leaf_herb" if leaf else "ot_fl_red",[tip-side,tip+side,o+side*.7,o-side*.7],[Vector2(0,0),Vector2(.05,0),Vector2(.05,.07),Vector2(0,.07)])

# ---- 기와지붕. 처마 밑 서까래와 홈통, 용마루
func roof() -> void:
	const A := 4.29
	const B := 15.73
	const MID := -.03
	const TOP := 13.55
	for s: float in [-1.,1.]:
		var e := MID+s*5.42
		var low := EAVE-.02
		var long := Vector2(5.42,TOP-low).length()
		var q := [kit.p(A,TOP,MID),kit.p(B,TOP,MID),kit.p(B,low,e),kit.p(A,low,e)]
		if s>0.: q = [q[1],q[0],q[3],q[2]]
		kit.quad("hu_tile",q,[Vector2(0,0),Vector2(B-A,0),Vector2(B-A,long),Vector2(0,long)])
		var u := q.map(func(p: Vector3) -> Vector3: return p-Vector3.UP*.16)
		kit.quad("of_plank",[u[3],u[2],u[1],u[0]],[Vector2(0,0),Vector2(B-A,0),Vector2(B-A,long),Vector2(0,long)])
		kit.box("cf_frame",A,B,low-.17,low-.01,e-.02,e+.02)
		kit.box("ot_tin",A-.04,B+.04,low-.16,low-.05,e+s*.03-.05,e+s*.03+.05)
		if s<0.:
			for i in 26: kit.box("cf_frame",A+.1+i*.45,A+.16+i*.45,low-.10,low-.02,e+.02,F2)
		for g: float in [A,B]:      # 박공 끝의 널
			kit.beam("cf_frame",kit.p(g,low-.10,e),kit.p(g,TOP-.10,MID),.05,.20)
			kit.beam("hu_post",kit.p(g+(.05 if g==A else -.05),low+.05,e),kit.p(g+(.05 if g==A else -.05),TOP+.05,MID),.16,.09)
	for g: float in [U0,U1]:
		var f: float = -1. if g==U0 else 1.
		var t := [kit.p(g,TOP-.18,MID),kit.p(g,EAVE,MID-4.9),kit.p(g,EAVE,MID+4.75)]
		if f<0.: t = [t[0],t[2],t[1]]
		kit._tri("of_lap",t,[Vector2(4.9,0),Vector2(9.7 if f>0. else 0.,2.4),Vector2(0. if f>0. else 9.7,2.4)],kit.right*f)
		kit.turn("ot_tin",kit.p(g,12.0,MID),[[.4,.0],[.4,.03],[.0,.03],[.0,.0]],6)
	kit.box("hu_post",A-.06,B+.06,TOP-.06,TOP+.10,MID-.17,MID+.17)
	kit.beam("hu_post",kit.p(A-.08,TOP+.15,MID),kit.p(B+.08,TOP+.15,MID),.17,.14)
	for g: float in [A-.06,B+.06]: kit.box("hu_post",g-.07,g+.07,TOP-.12,TOP+.36,MID-.16,MID+.16)

# ---- 앞으로 나온 단층. 넓은 미닫이 유리문과 빨래 너는 옥상
func wing() -> void:
	kit.punched("of_cream",U0,10.8,SILL,9.0,F1,[SHOW],EAVE)
	kit.flank("of_cream",U0,SILL,9.0,F1,F2,-1.)
	kit.flank("of_cream",10.8,SILL,9.0,F1,F2,1.)
	kit.flat("hu_conc",U0,10.8,F1,F2,8.66)
	kit.box("of_alu",U0-.08,10.88,8.98,9.05,F1-.08,F1+.12)
	kit.box("sl_grey",U0-.03,10.83,8.36,8.42,F1-.06,F1)
	kit.casing("of_alu",SHOW,F1+.08,Vector2i(1,1),.06,.16)
	for i in 4: kit.casing("of_alu",Rect2(SHOW.position.x+.05+i*.905,SHOW.position.y+.05,.93,2.03),F1+(.10 if i%2 else .05),Vector2i(1,1),.042,.036)
	kit.box("of_step",SHOW.position.x-.1,SHOW.end.x+.1,SHOW.position.y-.09,SHOW.position.y,F1-.14,F1+.2)
	# 줄무늬 천 차양
	var a := SHOW.position.x-.15
	var b := SHOW.end.x+.05
	for i in 12:
		var u := a+(b-a)*i/12.
		var w := (b-a)/12.
		var cloth := "sl_ivory" if i%2 else "of_drape1"
		kit.quad(cloth,[kit.p(u,8.34,F1),kit.p(u+w,8.34,F1),kit.p(u+w,8.02,F1-.78),kit.p(u,8.02,F1-.78)],[Vector2(0,0),Vector2(w,0),Vector2(w,.84),Vector2(0,.84)])
		kit.quad(cloth,[kit.p(u,8.02,F1-.78),kit.p(u+w,8.02,F1-.78),kit.p(u+w,7.88,F1-.79),kit.p(u,7.88,F1-.79)],[Vector2(0,0),Vector2(w,0),Vector2(w,.14),Vector2(0,.14)])
	# 옥상 난간과 빨래
	for i in 9: kit.box("pz_ivory",U0+.1+i*.5,U0+.13+i*.5,9.05,9.62,F1+.04,F1+.07)
	for y: float in [9.32,9.60]: kit.box("pz_ivory",U0+.05,8.80,y,y+.035,F1+.03,F1+.08)
	for u: float in [U0+.35,8.4]: kit.box("rl_steel",u-.02,u+.02,8.66,10.35,-5.52,-5.48)
	kit.box("of_alu",U0+.2,8.6,10.28,10.31,-5.515,-5.485)
	var at := U0+.6
	for k: Array in [["of_lace",.62,.86],["sl_ivory",.50,.60],["of_drape1",.46,.66],["of_lace",.34,.40],["cf_slate",.52,.72],["sl_ivory",.36,.42]]:
		var sag: float = .05*sin(at*3.)
		for f: float in [0.,1.]: kit.quad(k[0],[kit.p(at+f*k[1],10.29,-5.5+f*.01),kit.p(at+k[1]-f*k[1],10.29,-5.5+f*.01),kit.p(at+k[1]-f*k[1],10.29-k[2],-5.5-sag+f*.01),kit.p(at+f*k[1],10.29-k[2],-5.5+sag+f*.01)],[Vector2(0,0),Vector2(k[1],0),Vector2(k[1],k[2]),Vector2(0,k[2])])
		at += k[1]+.07
	for i in 4: plant(5.2+i*.86,SILL-.38,F1-.28,.14,.24,i)

# ---- 돌출 현관: 유리 네 짝과 붉은 나무문, 위에는 세 짝 창
func porch() -> void:
	var a: float = PORCH[0]
	var b: float = PORCH[1]
	const G := 5.25
	kit.slab("of_lap",[Vector2(a,10.56),Vector2(b,10.56),Vector2(b,G),Vector2(a,G)],FE,10.56)
	kit.flank("of_lap",a,G,10.56,FE,F2,-1.)
	kit.flank("of_lap",b,G,10.56,FE,F2,1.)
	for u: float in [a,b]: kit.box("cf_frame",u-.05,u+.05,G,10.5,FE-.03,FE+.05)
	kit.box("cf_frame",a,b,7.80,7.90,FE-.04,FE)
	kit.box("al_stone",a-.1,b+.1,2.6,G,FE-.22,F1)
	kit.box("of_step",a-.12,b+.12,G-.07,G,FE-.26,F1)
	for i in 4:
		var h := Rect2(a+.10+i*.53,G+.29,.52,1.84)
		kit.slab("of_shop",[Vector2(h.position.x,h.end.y),h.end,Vector2(h.end.x,h.position.y),h.position],FE-.012,h.end.y+.2)
		kit.casing("cf_frame",h,FE-.04,Vector2i(1,3),.042,.09,.028)
	town.face("of_door",kit.p(b-.86,G+1.97,FE-.02),kit.right,Vector3.DOWN,Vector2(.594,1.94))
	kit.casing("cf_frame",Rect2(b-.92,G,.72,2.05),FE-.04,Vector2i(1,1),.06,.12)
	kit.quad("hu_seam",[kit.p(a-.08,G+2.55,FE),kit.p(b+.08,G+2.55,FE),kit.p(b+.08,G+2.28,FE-.78),kit.p(a-.08,G+2.28,FE-.78)],[Vector2(0,0),Vector2(3.58,0),Vector2(3.58,.83),Vector2(0,.83)])
	kit.box("cf_frame",a-.08,b+.08,G+2.21,G+2.29,FE-.80,FE-.75)
	for u: float in [a+.1,(a+b)*.5,b-.1]: kit.beam("cf_frame",kit.p(u,G+2.05,FE),kit.p(u,G+2.28,FE-.66),.05,.05)
	for i in 3:
		var h := Rect2((a+b)*.5-1.+i*.736-.366,G+3.22,.732,1.384)
		kit.slab("of_shop" if i<2 else "of_lace",[Vector2(h.position.x,h.end.y),h.end,Vector2(h.end.x,h.position.y),h.position],FE-.012,h.end.y+.1)
		if i<2: kit.slab("of_lace",[Vector2(h.position.x+.04,h.end.y),Vector2(h.position.x+.30,h.end.y),Vector2(h.position.x+.22,h.position.y),Vector2(h.position.x+.04,h.position.y)],FE-.018,h.end.y)
		kit.casing("cf_frame",h,FE-.04,Vector2i(1,2),.045,.10,.03)
	kit.box("cf_frame",a+.35,b-.45,G+3.15,G+3.22,FE-.14,FE)
	# 비스듬한 지붕
	kit.quad("hu_tile",[kit.p(a-.22,10.86,F2),kit.p(b+.22,10.86,F2),kit.p(b+.22,10.54,FE-.62),kit.p(a-.22,10.54,FE-.62)],[Vector2(0,0),Vector2(3.86,0),Vector2(3.86,2.8),Vector2(0,2.8)])
	kit.quad("of_plank",[kit.p(a-.22,10.44,FE-.62),kit.p(b+.22,10.44,FE-.62),kit.p(b+.22,10.70,F2),kit.p(a-.22,10.70,F2)],[Vector2(0,0),Vector2(3.86,0),Vector2(3.86,2.8),Vector2(0,2.8)])
	kit.box("cf_frame",a-.24,b+.24,10.42,10.56,FE-.65,FE-.61)
	kit.box("ot_tin",a-.24,b+.24,10.46,10.56,FE-.74,FE-.65)
	kit.pipe("ot_tin",b-.06,FE-.10,G,10.46,.038)
	# 문등
	kit.turn("cf_bulb",kit.p(b-.10,G+1.86,FE-.14),[[.16,.0],[.16,.06],[.02,.05],[.0,.0]],8)
	town.lamp(kit.p(b-.4,G+1.8,FE-.5),"ffb866",1.3,3.4)
	for k: Array in [[a+.2,.15,.26,0],[a+.75,.12,.2,2],[b-1.15,.13,.24,1]]: plant(k[0],G,FE-.14,k[1],k[2],k[3])

func ac(u: float,y: float) -> void:
	kit.box("pz_ivory",u-.39,u+.39,y,y+.54,-.36,-.06)
	kit.turn_flat("cf_iron",u-.09,y+.27,-.365,.215)
	for i in 7:
		var q := -.18+i*.06
		var w := sqrt(maxf(.0,.21*.21-q*q))
		kit.box("of_alu",u-.09-w,u-.09+w,y+.27+q-.006,y+.27+q+.006,-.385,-.372)
	for x: float in [-.30,.30]: kit.box("cf_iron",u+x-.02,u+x+.02,y-.05,y,-.38,0.)

# ---- 앞벽에 붙은 것
func hang() -> void:
	kit.pipe("sl_grey",U1-.14,F2-.07,3.2,EAVE,.045)
	kit.pipe("sl_grey",U0+.14,F1-.07,3.2,8.98,.045)
	kit.box("ot_box",14.62,14.90,6.9,7.32,F2-.16,F2)
	kit.pipe("cf_iron",14.76,F2-.05,7.32,EAVE,.014)
	kit.box("ot_meter",14.62,14.86,6.4,6.74,F2-.12,F2)
	kit.turn("ot_tin",kit.p(14.3,8.05,F2-.05),[[.12,.0],[.12,.09],[.0,.10],[.0,.0]],10)

func rooms() -> void:
	var was: Array = [town.stage,town.bins]
	var home := Node3D.new()
	home.name = "B2391_rooms"
	town.street.add_child(home)
	town.stage = home
	town.bins = {}
	for k in 3:
		var h: Rect2 = (UPPERS+[LOWER])[k]
		var a := h.position.x-.4
		var b := h.end.x+.4
		var y0 := h.position.y-.7
		var y1 := h.end.y+.4
		town.face("of_room",kit.p(a,y1,-2.9),kit.right,Vector3.DOWN,Vector2(b-a,y1-y0))
		kit.punched("of_lap",a,b,y0,y1,F2+.21,[h],y1)
		kit.flat("bk_ceil",a,b,F2+.21,-2.9,y1,true)
		kit.flank("of_lap",a,y0,y1,F2+.21,-2.9,1.)
		kit.flank("of_lap",b,y0,y1,F2+.21,-2.9,-1.)
		if k!=1: town.lamp(kit.p(h.get_center().x,h.end.y,-3.7),"ffc47e",1.6,3.)
		else: town.lamp(kit.p(h.get_center().x,h.end.y,-3.7),"9cb2d6",.5,3.)
		var c: String = ["of_drape0","of_drape1","of_drape0"][k]
		for f: Array in [[.02,.36],[h.size.x-.36,h.size.x-.02]]: kit.slab(c,[Vector2(h.position.x+f[0],h.end.y),Vector2(h.position.x+f[1],h.end.y),Vector2(h.position.x+f[1],h.position.y),Vector2(h.position.x+f[0],h.position.y)],F2+.17,h.end.y)
		kit.slab("of_lace",[Vector2(h.position.x+.3,h.end.y),Vector2(h.position.x+.85,h.end.y),Vector2(h.position.x+.85,h.position.y),Vector2(h.position.x+.3,h.position.y)],F2+.19,h.end.y)
	# 단층의 넓은 방: 책장이 선 작업실
	town.face("of_room",kit.p(U0+.1,8.4,-2.2),kit.right,Vector3.DOWN,Vector2(5.,2.9))
	kit.punched("of_lap",U0+.1,9.6,5.5,8.4,F1+.18,[SHOW],8.4)
	kit.flat("bk_ceil",U0+.1,9.6,F1+.18,-2.2,8.38,true)
	kit.flat("of_plank",U0+.1,9.6,F1+.18,-2.2,6.0)
	kit.flank("of_lap",U0+.1,5.5,8.4,F1+.18,-2.2,1.)
	kit.flank("of_lap",9.6,5.5,8.4,F1+.18,-2.2,-1.)
	kit.box("cf_beam",5.7,7.9,6.68,6.74,-4.6,-3.8)
	for u: float in [5.75,7.8]: kit.box("cf_frame",u,u+.06,6.0,6.68,-4.5,-3.9)
	for k: Array in [["cf_red",5.9,.24],["bk_paper",6.4,.05],["of_drape1",7.1,.34]]: kit.box(k[0],k[1],k[1]+.34,6.74,6.74+k[2],-4.4,-4.1)
	for u: float in [6.1,7.6]:
		kit.turn("cf_bulb",kit.p(u,7.62,-4.2),[[.16,.0],[.14,.10],[.02,.17],[.0,.0]],12)
		kit.box("cf_iron",u-.008,u+.008,7.78,8.38,-4.208,-4.192)
		town.lamp(kit.p(u,7.5,-4.2),"ffbe70",1.7,3.8)
	town.pack()
	for h: Rect2 in UPPERS+[LOWER]: kit.glass([Vector2(h.position.x,h.end.y),h.end,Vector2(h.end.x,h.position.y),h.position],F2+.08,home,.16)
	kit.glass([Vector2(SHOW.position.x,SHOW.end.y),SHOW.end,Vector2(SHOW.end.x,SHOW.position.y),SHOW.position],F1+.08,home,.16)
	town.stage = was[0]
	town.bins = was[1]
