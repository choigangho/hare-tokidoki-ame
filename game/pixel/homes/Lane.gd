extends "res://pixel/homes/Front.gd"
# 중간길 집들이 함께 쓰는 부품: 기와를 입체로 얹은 박공지붕, 창과 커튼, 눈썹지붕, 덧문.

func pic(title: String,h: Rect2,d: float) -> void:      # 그림 한 장을 네모에 맞춰 늘린다
	town.face(title,kit.p(h.position.x,h.end.y,d),kit.right,Vector3.DOWN,h.size,Vector2.ZERO,null,Vector2i.ONE,true)

# 용마루가 u 를 따라가는 박공지붕. k 는 그 벽의 Kit, long 은 벽 길이, wide 는 깊이
func roof(k: RefCounted,long: float,wide: float,eave: float,ridge: float,tile: String,coat: String,out := .55,verge := .34) -> void:
	var half := wide*.5
	var fall := (ridge-eave)/half*out
	var slope := Vector2(half+out,ridge-eave+fall).length()
	for s: float in [-1.,1.]:
		var d := half+s*(half+out)
		var a: float = -verge if s<0. else long+verge
		var b: float = long+verge if s<0. else -verge
		var q := [k.p(a,ridge,half),k.p(b,ridge,half),k.p(b,eave-fall,d),k.p(a,eave-fall,d)]
		k.quad(tile,q,[Vector2(a,0),Vector2(a+long+verge*2.,0),Vector2(a+long+verge*2.,slope),Vector2(a,slope)])
		var low := q.map(func(e: Vector3) -> Vector3: return e-Vector3.UP*.09)
		k.quad("hu_post",[low[1],low[0],low[3],low[2]],[Vector2(0,0),Vector2(long,0),Vector2(long,slope),Vector2(0,slope)])
		var n := roundi((long+verge*2.)/.27)
		for i in n+1:      # 기왓골
			var u := lerpf(-verge,long+verge,float(i)/n)
			k.beam(tile,k.p(u,ridge+.02,half),k.p(u,eave-fall+.02,d),.085,.07)
		k.beam("hu_post",k.p(-verge,eave-fall-.08,d-s*.03),k.p(long+verge,eave-fall-.08,d-s*.03),.13,.05)
		k.beam("cf_iron",k.p(-verge,eave-fall-.08,d+s*.06),k.p(long+verge,eave-fall-.11,d+s*.06),.09,.11)      # 물받이
		for u: float in [-verge,long+verge]: k.beam("hu_post",k.p(u,ridge-.10,half),k.p(u,eave-fall-.10,d),.17,.05)
	k.beam(tile,k.p(-verge-.03,ridge+.11,half),k.p(long+verge+.03,ridge+.11,half),.20,.24)
	for e: Array in [[0.,-1.],[long,1.]]:
		k._tri(coat,[k.p(e[0],ridge-.06,half),k.p(e[0],eave,0.),k.p(e[0],eave,wide)],[Vector2(half,0),Vector2(0,ridge-eave),Vector2(wide,ridge-eave)],k.right*e[1])

# 창 뒤에 커튼을 친 창
func curtained(h: Rect2,d: float,lit: bool,n := 2,frame := "of_alu",wall := "of_side") -> void:
	window(h,d,n,frame,wall)
	if lit:
		pic("of_lace",h,d+.19)
	else:
		kit.slab("cf_iron",[Vector2(h.position.x,h.end.y),h.end,Vector2(h.end.x,h.position.y),h.position],d+.24,h.end.y)
		for s: float in [0.,.74]: pic("of_drape1",Rect2(h.position.x+h.size.x*s,h.position.y,h.size.x*.26,h.size.y),d+.20)

func brow(u0: float,u1: float,y: float,d: float,out := .55,title := "hu_seam",down := .2) -> void:      # 눈썹지붕
	kit.quad(title,[kit.p(u0,y,d),kit.p(u1,y,d),kit.p(u1,y-down,d-out),kit.p(u0,y-down,d-out)],[Vector2(0,0),Vector2(u1-u0,0),Vector2(u1-u0,out),Vector2(0,out)])
	kit.quad("hu_post",[kit.p(u1,y-.04,d),kit.p(u0,y-.04,d),kit.p(u0,y-down-.04,d-out),kit.p(u1,y-down-.04,d-out)],[Vector2(0,0),Vector2(u1-u0,0),Vector2(u1-u0,out),Vector2(0,out)])
	kit.box("cf_frame",u0,u1,y-down-.05,y-down+.01,d-out-.02,d-out+.02)
	for u: float in [u0+.12,u1-.12]: kit.beam("cf_frame",kit.p(u,y-down-.28,d),kit.p(u,y-down-.03,d-out*.85),.04,.04)

func slat(u0: float,u1: float,y0: float,y1: float,d: float,n := 7,title := "of_alu") -> void:      # 비늘창
	kit.slab("cf_iron",[Vector2(u0,y1),Vector2(u1,y1),Vector2(u1,y0),Vector2(u0,y0)],d-.01,y1)
	kit.casing(title,Rect2(u0,y0,u1-u0,y1-y0),d-.03,Vector2i.ONE,.04,.08)
	for i in n:
		var y := lerpf(y0+.05,y1-.05,(i+.5)/n)
		kit.beam(title,kit.p(u0+.03,y,d-.03),kit.p(u1-.03,y,d-.03),.035,.05)

# 발밑의 풀. 자리는 세계 좌표
func weed(o: Vector3,size_in: float,title := "sl_lush") -> void:
	var s: Vector2 = town.extent(title)*size_in
	for w: float in [.35,-.8]:
		var r := Vector3(cos(w+o.x),0,sin(w+o.x))
		town.face(title,o-r*s.x*.5+Vector3.UP*s.y,r,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
