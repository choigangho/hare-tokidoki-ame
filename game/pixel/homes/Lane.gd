extends "res://pixel/homes/Front.gd"
# 중간길 집들이 함께 쓰는 부품: 맞배지붕, 눈썹지붕, 홈통, 살문, 수국. 자리는 Front.gd 와 같은 u, y, d.

# 용마루가 앞벽과 나란한 맞배지붕. 서까래와 처마 홈통, 박공벽까지
func gable(tile: String,u0: float,u1: float,d1: float,eave: float,peak: float,over: float,wall: String,ends := .45,wood := "cf_beam") -> void:
	var mid := d1*.5
	var a := u0-ends
	var b := u1+ends
	var fall := (peak-eave)/mid*over
	for s: float in [-1.,1.]:
		var e := mid+s*(mid+over)
		var long := Vector2(mid+over,peak-eave+fall).length()
		var q := [kit.p(a,peak,mid),kit.p(b,peak,mid),kit.p(b,eave-fall,e),kit.p(a,eave-fall,e)]
		if s>0.: q = [q[1],q[0],q[3],q[2]]
		var t := [Vector2(0,0),Vector2(b-a,0),Vector2(b-a,long),Vector2(0,long)]
		kit.quad(tile,q,t)
		var v := q.map(func(x: Vector3) -> Vector3: return x-Vector3.UP*.13)
		kit.quad("of_plank",[v[3],v[2],v[1],v[0]],t)
		kit.box(wood,a,b,eave-fall-.14,eave-fall+.01,e-.02,e+.02)
		kit.beam("ot_tin",kit.p(a,eave-fall-.07,e+s*.07),kit.p(b,eave-fall-.10,e+s*.07),.10,.10)
		for g: float in [a,b]: kit.beam(wood,kit.p(g,eave-fall-.07,e),kit.p(g,peak-.07,mid),.05,.20)
	var n := ceili((b-a)/.46)
	for i in n: kit.beam(wood,kit.p(a+.1+i*(b-a-.2)/(n-1),eave-fall-.10,-over+.03),kit.p(a+.1+i*(b-a-.2)/(n-1),eave-.10,0.),.055,.075)
	for g: float in [u0,u1]:
		var f: float = -1. if g==u0 else 1.
		var t := [kit.p(g,peak-.1,mid),kit.p(g,eave-.1,0.),kit.p(g,eave-.1,d1)]
		if f<0.: t = [t[0],t[2],t[1]]
		kit._tri(wall,t,[Vector2(mid,0),Vector2(0. if f>0. else d1,peak-eave),Vector2(d1 if f>0. else 0.,peak-eave)],kit.right*f)
	kit.box("hu_post",a-.03,b+.03,peak-.05,peak+.15,mid-.14,mid+.14)
	kit.box("hu_post",a-.03,b+.03,peak-.10,peak+.05,mid-.22,mid+.22)

# 창이나 문 위에 덧댄 좁은 지붕
func brow(tile: String,u0: float,u1: float,y: float,out: float,fall := .22) -> void:
	kit.quad(tile,[kit.p(u0,y,0.),kit.p(u1,y,0.),kit.p(u1,y-fall,-out),kit.p(u0,y-fall,-out)],[Vector2(0,0),Vector2(u1-u0,0),Vector2(u1-u0,out),Vector2(0,out)])
	kit.quad("of_plank",[kit.p(u0,y-fall-.05,-out),kit.p(u1,y-fall-.05,-out),kit.p(u1,y-.05,0.),kit.p(u0,y-.05,0.)],[Vector2(0,0),Vector2(u1-u0,0),Vector2(u1-u0,out),Vector2(0,out)])
	kit.box("cf_beam",u0,u1,y-fall-.07,y-fall+.005,-out-.01,-out+.02)
	var n := maxi(2,roundi((u1-u0)/1.1)+1)
	for i in n:
		var u := lerpf(u0+.07,u1-.07,float(i)/(n-1))
		kit.beam("cf_beam",kit.p(u,y-fall-.38,0.),kit.p(u,y-fall-.06,-out+.06),.045,.045)

# 미닫이 살문. 아래는 널, 위는 젖빛 유리 앞의 가는 살
func sliding(h: Rect2,wood := "cf_beam",wall := "fr_side") -> void:
	for s: float in [1.,-1.]: kit.flank(wall,h.position.x if s>0. else h.end.x,h.position.y,h.end.y,0.,.16,s)
	kit.casing(wood,h,.0,Vector2i(1,1),.07,.14)
	var w := (h.size.x-.14)/2.
	for i in 2:
		var o := h.position.x+.07+i*w
		var d := .07+.045*i
		board("of_lace",Rect2(o,h.position.y+.55,w,h.size.y-.62),d+.02)
		kit.box("of_plank",o,o+w,h.position.y+.02,h.position.y+.56,d-.01,d+.02)
		for x: float in [o,o+w-.05]: kit.box(wood,x,x+.05,h.position.y+.02,h.end.y-.07,d-.02,d+.02)
		for y: float in [.02,.54,h.size.y-.13]: kit.box(wood,o,o+w,h.position.y+y,h.position.y+y+.055,d-.02,d+.02)
		for k in 6: kit.box(wood,o+.05+(k+1)*(w-.1)/7.-.007,o+.05+(k+1)*(w-.1)/7.+.007,h.position.y+.58,h.end.y-.1,d-.012,d+.012)
	kit.box("of_step",h.position.x-.05,h.end.x+.05,h.position.y-.07,h.position.y,-.12,.16)

# 수국 한 포기: 넓은 잎과 둥근 꽃송이. bloom 은 꽃송이 수
func hydra(at: Vector3,r: float,high: float,flower: String,bloom: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(at)
	for i in roundi(60*r/.3):
		var a := dice.randf()*TAU
		var lift := dice.randf()
		var out: Vector3 = Vector3(cos(a),0,sin(a))
		var o := at+out*r*sqrt(dice.randf())*.75+Vector3.UP*high*lift
		var tip := o+out*dice.randf_range(.09,.15)+Vector3.UP*dice.randf_range(-.02,.08)
		var side := out.cross(Vector3.UP)*dice.randf_range(.04,.06)
		kit.quad("ot_leaf_hydra",[tip-side,tip+side,o+side*.8,o-side*.8],[Vector2(0,0),Vector2(.08,0),Vector2(.08,.11),Vector2(0,.11)])
	for i in bloom:
		var a := dice.randf()*TAU
		var o := at+Vector3(cos(a),0,sin(a))*r*dice.randf_range(.2,.95)+Vector3.UP*high*dice.randf_range(.75,1.12)
		for j in 16:
			var n := Vector3(dice.randfn(),dice.randfn()+.4,dice.randfn()).normalized()
			var x := n.cross(Vector3.UP).normalized()*.032
			var y := n.cross(x).normalized()*.032
			var c := o+n*.062
			kit.quad(flower,[c-x-y,c+x-y,c+x+y,c-x+y],[Vector2(0,0),Vector2(.06,0),Vector2(.06,.06),Vector2(0,.06)])

func pot(u: float,y: float,d: float,r: float,k: int,flower: String,bloom := 4) -> void:
	kit.turn(["ot_pot_clay","ot_pot_glaze","ot_pot_conc","ot_foam"][k%4],kit.p(u,y,d),[[r*1.5,.0],[r*1.5,r*.88],[r*1.5,r],[r*1.38,r],[.0,r*.72],[.0,.0]],10)
	hydra(kit.p(u,y+r*1.4,d),r*1.25,r*1.7,flower,bloom)
