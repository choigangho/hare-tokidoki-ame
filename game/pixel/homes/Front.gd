extends RefCounted
# 겉과 창 안만 짓는 집들이 함께 쓰는 부품. 새 집은 이 파일을 이어받아(extends) build 만 쓴다. 본은 B2392.gd, B2388.gd.
# 자리는 모두 Kit 의 좌표(u 오른쪽, y 위, d 벽 안쪽)다. 켜 둘 방은 begin() 과 finish() 사이에서 짓는다.
var town: Control
var kit: RefCounted
var home: Node3D
var panes: Array = []      # [창, 유리의 깊이]
var was: Array = []

func start(village: RefCounted,zero: Vector3,way: float) -> void:
	town = village.town
	kit = load("res://pixel/Kit.gd").new()
	kit.town = town
	kit.stand(zero,way)

# 옆벽을 앞벽처럼 다루는 Kit. east 면 오른쪽 벽
func turned(u: float,east := true) -> RefCounted:
	var side: RefCounted = load("res://pixel/Kit.gd").new()
	side.town = town
	side.zero = kit.p(u,0.,0.)
	side.right = kit.deep if east else -kit.deep
	side.deep = -kit.right if east else kit.right
	return side

func board(title: String,h: Rect2,d: float) -> void:      # 그림 한 장을 네모에 꼭 맞게
	town.face(title,kit.p(h.position.x,h.end.y,d),kit.right,Vector3.DOWN,h.size)

# 벽 두께만큼 들어간 미닫이창. n 은 짝 수
func window(h: Rect2,d: float,n := 2,frame := "of_alu",wall := "fr_side",lit := true) -> void:
	for s: float in [1.,-1.]: kit.flank(wall,h.position.x if s>0. else h.end.x,h.position.y,h.end.y,d,d+.2,s)
	kit.flat(wall,h.position.x,h.end.x,d,d+.2,h.end.y,true)
	kit.flat(wall,h.position.x,h.end.x,d,d+.2,h.position.y)
	kit.casing(frame,h,d+.07,Vector2i(1,1),.05,.13)
	var w := (h.size.x-.10)/n
	for i in n: kit.casing(frame,Rect2(h.position.x+.05+i*w-.01,h.position.y+.05,w+.02,h.size.y-.10),d+(.10 if i%2 else .05),Vector2i(1,1),.034,.032)
	kit.box(frame,h.position.x-.06,h.end.x+.06,h.position.y-.05,h.position.y,d-.09,d+.12)
	if lit: panes.append([h,d+.08])

func begin(title: String) -> void:
	was = [town.stage,town.bins]
	home = Node3D.new()
	home.name = title
	town.street.add_child(home)
	town.stage = home
	town.bins = {}

func finish() -> void:
	town.pack()
	for k: Array in panes:
		var h: Rect2 = k[0]
		kit.glass([Vector2(h.position.x,h.end.y),h.end,Vector2(h.end.x,h.position.y),h.position],k[1],home,.16)
	town.stage = was[0]
	town.bins = was[1]

# 창 뒤의 방 한 칸. holes 는 이 방을 들여다보는 창들
func room(u0: float,u1: float,y0: float,y1: float,d0: float,d1: float,holes: Array,back: String,wall := "of_lap",floor_ := "of_plank") -> void:
	town.face(back,kit.p(u0,y1,d1),kit.right,Vector3.DOWN,Vector2(u1-u0,y1-y0))
	kit.punched(wall,u0,u1,y0,y1,d0,holes,y1)
	kit.flat("bk_ceil",u0,u1,d0,d1,y1,true)
	kit.flat(floor_,u0,u1,d0,d1,y0)
	kit.flank(wall,u0,y0,y1,d0,d1,1.)
	kit.flank(wall,u1,y0,y1,d0,d1,-1.)

func drape(title: String,u0: float,u1: float,h: Rect2,d: float,low := 0.) -> void:
	kit.slab(title,[Vector2(u0,h.end.y),Vector2(u1,h.end.y),Vector2(u1,h.position.y+low),Vector2(u0,h.position.y+low)],d,h.end.y)

# 천장에서 늘어뜨린 갓등
func pendant(u: float,y: float,d: float,top: float,tint: String,power: float,far := 3.8) -> void:
	kit.turn("cf_bulb",kit.p(u,y,d),[[.16,.0],[.14,.10],[.02,.17],[.0,.0]],12)
	kit.box("cf_iron",u-.008,u+.008,y+.16,top,d-.008,d+.008)
	town.lamp(kit.p(u,y-.1,d),tint,power,far)

func plant(u: float,y: float,d: float,r: float,high: float,k: int,tall := 1.) -> void:
	kit.turn(["ot_pot_clay","ot_pot_glaze","ot_pot_conc"][k%3],kit.p(u,y,d),[[high,.0],[high,r*.86],[high,r],[high-.04,r],[high-.04,r*.9],[.0,r*.66],[.0,.0]],10)
	leaves(kit.p(u,y+high,d),r,k,tall,roundi(22*maxf(tall,1.)))

func leaves(at: Vector3,r: float,k: int,tall: float,n: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(at)
	for i in n:
		var a := dice.randf()*TAU
		var out: Vector3 = kit.right*cos(a)+kit.deep*sin(a)
		var o: Vector3 = at+out*r*dice.randf()*.7+Vector3.UP*dice.randf()*(tall-1.)*.5*maxf(tall-1.,0.)
		var tip := o+out*dice.randf_range(.05,.17)*maxf(tall,1.)+Vector3.UP*dice.randf_range(.06,.28)
		var side := out.cross(Vector3.UP)*dice.randf_range(.035,.06)*maxf(tall*.8,1.)
		var leaf := i%4>0 or k%3==1
		kit.quad("ot_leaf_herb" if leaf else "ot_fl_red",[tip-side,tip+side,o+side*.7,o-side*.7],[Vector2(0,0),Vector2(.05,0),Vector2(.05,.07),Vector2(0,.07)])

# 벽에 매단 실외기
func cooler(u: float,y: float,d := 0.) -> void:
	kit.box("pz_ivory",u-.39,u+.39,y,y+.54,d-.36,d-.06)
	kit.turn_flat("cf_iron",u-.09,y+.27,d-.365,.215)
	for i in 7:
		var q := -.18+i*.06
		var w := sqrt(maxf(.0,.21*.21-q*q))
		kit.box("of_alu",u-.09-w,u-.09+w,y+.27+q-.006,y+.27+q+.006,d-.385,d-.372)
	for x: float in [-.30,.30]: kit.box("cf_iron",u+x-.02,u+x+.02,y-.05,y,d-.38,d)

# 지붕 위의 물고기뼈 안테나
func aerial(u: float,y: float,d: float,high := 2.) -> void:
	kit.box("cf_iron",u-.02,u+.02,y,y+high,d-.02,d+.02)
	kit.box("cf_iron",u-.75,u+.75,y+high-.10,y+high-.075,d-.012,d+.012)
	for i in 8: kit.box("cf_iron",u-.7+i*.2,u-.685+i*.2,y+high-.094,y+high-.08,d-.36+i*.02,d+.36-i*.02)
	for s: float in [-1.,1.]: kit.beam("cf_iron",kit.p(u,y+high*.7,d),kit.p(u+s*.8,y,d+.4),.012,.012)

# 집 앞의 시멘트 바닥. foot(u) 가 그 자리의 높이다
func apron(u0: float,u1: float,d0: float,foot: Callable) -> void:
	var n := ceili((u1-u0)/1.5)
	for i in n:
		var a := u0+(u1-u0)*i/n
		var b := u0+(u1-u0)*(i+1)/n
		var y: float = foot.call(a)
		var z: float = foot.call(b)
		kit.quad("hu_conc",[kit.p(a,y,.02),kit.p(b,z,.02),kit.p(b,z-.05,d0),kit.p(a,y-.05,d0)],[Vector2(a,0),Vector2(b,0),Vector2(b,-d0),Vector2(a,-d0)])
		kit.quad("hu_conc",[kit.p(a,y-.05,d0),kit.p(b,z-.05,d0),kit.p(b,z-.6,d0),kit.p(a,y-.6,d0)],[Vector2(a,0),Vector2(b,0),Vector2(b,.55),Vector2(a,.55)])

# 장대에 넌 빨래. list 는 [그림, 너비, 길이]
func washing(u: float,y: float,d: float,list: Array) -> void:
	for k: Array in list:
		var sag: float = .05*sin(u*3.)
		for f: float in [0.,1.]: kit.quad(k[0],[kit.p(u+f*k[1],y,d+f*.01),kit.p(u+k[1]-f*k[1],y,d+f*.01),kit.p(u+k[1]-f*k[1],y-k[2],d-sag+f*.01),kit.p(u+f*k[1],y-k[2],d+sag+f*.01)],[Vector2(0,0),Vector2(k[1],0),Vector2(k[1],k[2]),Vector2(0,k[2])])
		u += k[1]+.07
