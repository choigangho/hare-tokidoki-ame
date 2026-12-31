extends RefCounted
## 어귀 바깥에서 카메라가 코앞까지 가는 것들: 잎을 한 장씩 세운 화분, 전봇대, 은행의 타일과 불 켜진 창, 흰 담에 붙은 살림.
## Plaza.gd 가 부른다. 그림은 tools/pixel/own/outer.py (1 m 에 192점. 안쪽 가게를 볼 때와 화면에서 점 굵기가 같다).
var town: Control
var plaza: RefCounted
var dice := RandomNumberGenerator.new()
var leafs := {}      # 잎 그림마다 모은 면

func build(plaza_in: RefCounted) -> void:
	plaza = plaza_in
	town = plaza.town
	town.set_meta("outer",self)      # 뒤에 부르는 neighbours() 까지 살아 있게
	dice.seed = 41
	garden()
	poles()
	bank()
	white_wall()
	cafe()
	sow()
	town.get_tree().process_frame.connect(neighbours,CONNECT_ONE_SHOT)      # 가게가 다 선 뒤에

# 우산 가게의 뒤채와 지붕은 상점가 지붕 밖에 나와 있다. 바깥 하늘빛을 받게 하고 창에 불을 켠다
func neighbours() -> void:
	var at_ := Node3D.new()
	town.street.add_child(at_)
	for shop: Node3D in town.shops:
		if shop.trade!="umbrella": continue
		for node: Node in shop.find_children("wg_*","MeshInstance3D",true,false):
			if String(node.name).trim_prefix("wg_") not in ["char","roof","mud","dark","deck","bars"] or ("room" in shop and shop.room and shop.room.is_ancestor_of(node)): continue
			var mat: ShaderMaterial = node.material_override.duplicate()
			mat.set_shader_parameter("open_sky",3.6)
			town.extra.append(mat)
			node.material_override = mat
		var was: Array = [town.stage,town.bins]
		town.stage = at_
		town.bins = {}
		dwell(shop)
		town.pack()
		town.stage = was[0]
		town.bins = was[1]
		for part in at_.find_children("*","MeshInstance3D",true,false): part.material_override = town.village.airy(part.material_override) if town.village else part.material_override

# 담 너머로 보이는 이웃집(Umbrella.gd 의 beyond)과 우산 가게의 박공에 널벽, 띠, 홈통, 불 켜진 창을 입힌다
func dwell(shop: Node3D) -> void:
	var n := 0
	for k: Array in [[-1.5,-15.,7.,5.5,4.3],[7.,-16.,8.,6.,5.2],[-11.,-17.,7.,6.,3.2],[-21.,-15.5,8.,5.5,3.0],[-6.,-26.,10.,6.,5.6]]:
		var c: Vector3 = shop.to_global(Vector3(k[0],0,k[1]))
		var x0: float = c.x-k[2]*.5
		var z0: float = c.z-k[3]*.5
		var z1: float = c.z+k[3]*.5
		var h: float = k[4]
		var coat: String = ["hu_clap","hu_cream","hu_clapg"][n%3]
		plaza.wall(coat,Vector3(x0,0,z1+.03),Vector3(x0+k[2],0,z1+.03),h)
		plaza.wall(coat,Vector3(x0-.03,0,z0),Vector3(x0-.03,0,z1),h)
		plaza.quad(coat,[Vector3(x0-.03,h+k[3]*.31-.06,c.z),Vector3(x0-.03,h+k[3]*.31-.06,c.z),Vector3(x0-.03,h,z1),Vector3(x0-.03,h,z0)],[Vector2(k[3]*.5,0),Vector2(k[3]*.5,0),Vector2(k[3],k[3]*.31),Vector2(0,k[3]*.31)])
		for y: float in [2.35,h-.12]:
			town.crate("wg_wood","wg_wood",Vector3(c.x,y,z1+.05),.06,0.,true,Vector2(k[2],.12))
			town.crate("wg_wood","wg_wood",Vector3(x0-.05,y,c.z),.06,-PI*.5,true,Vector2(k[3],.12))
		plaza.pole("ot_pipe",Vector3(x0-.10,0,z1+.10),Vector3(x0-.10,h-.1,z1+.10),.045,8)
		for i in int(k[2]/1.7):      # 길을 보는 쪽의 창. 집마다 몇 칸만 불이 켜져 있다
			for y: float in [.95,2.75]:
				if y+1.>h: continue
				var on := (i*3+n*5+int(y))%5<2
				glow(["hu_winw","hu_win","hu_bath"][(i+n)%3] if on else ["hu_wing","hu_wind"][(i+n)%2],Vector3(x0+.9+i*1.7,y,z1+.07),Vector3.RIGHT)
		for i in 2:
			for y: float in [.95,2.75]:
				if y+1.<h: glow(["hu_winw","hu_wing","hu_win","hu_bath"][(i+n+int(y))%4],Vector3(x0-.07,y,z1-1.3-i*2.2),Vector3.BACK)
		town.lamp(Vector3(x0+1.6,2.2,z1+.9),"ffb868",.8,3.6)
		n += 1
	# 우산 가게의 서쪽 박공
	var p: Vector3 = shop.to_global(Vector3(shop.MID,0,0))
	var back: float = shop.to_global(Vector3(0,0,shop.BACK-.15)).z
	var tip: float = shop.to_global(Vector3(0,0,shop.RIDGE.x)).z
	var x := p.x-.035
	plaza.quad("hu_clap",[Vector3(x,shop.RIDGE.y-.08,tip),Vector3(x,shop.RIDGE.y-.08,tip),Vector3(x,shop.EAVE,p.z-.1),Vector3(x,shop.EAVE,back+.1)],[Vector2(tip-back,0),Vector2(tip-back,0),Vector2(p.z-back,shop.RIDGE.y-shop.EAVE),Vector2(0,shop.RIDGE.y-shop.EAVE)])
	town.crate("wg_wood","wg_wood",Vector3(x-.02,shop.EAVE-.03,(p.z+back)*.5),.07,-PI*.5,true,Vector2(p.z-back,.13))
	glow("hu_winw",Vector3(x-.04,shop.EAVE+.18,tip),Vector3.BACK,.62)
	town.lamp(Vector3(x-1.,shop.EAVE+.5,tip),"ffb868",.7,3.)

func glow(title: String,at: Vector3,right: Vector3,size_in := 1.) -> void:
	var s: Vector2 = town.extent(title)*size_in
	town.face(title,at-right*s.x*.5+Vector3.UP*s.y,right,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)

func r(a: float,b: float) -> float: return dice.randf_range(a,b)

# ---- 잎: 밑동 at 에서 along 으로 뻗는 한 장. face 는 잎이 보는 쪽, bow 는 끝이 처지는 정도. 빛은 덤불 바깥쪽(out)으로 받아 덩어리가 둥글게 읽힌다
func leaf(title: String,at: Vector3,along: Vector3,face: Vector3,size_in: float,bow: float,out: Vector3,folds := 2) -> void:
	if title not in leafs:
		leafs[title] = SurfaceTool.new()
		leafs[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = leafs[title]
	var s: Vector2 = town.extent(title)*size_in
	var a := along.normalized()
	var side := a.cross(face).normalized()
	if side.length()<.5: side = a.cross(Vector3(.3,.2,.9)).normalized()
	var p := at
	for i in folds:
		var q := p+a*s.y/folds
		var n := side.cross(a).normalized()
		if n.dot(out)<0.: n = -n
		n = (n*.55+out).normalized()
		var v0 := 1.-float(i)/folds
		var v1 := 1.-float(i+1)/folds
		tool.set_normal(n)
		tool.set_tangent(Plane(side,1.))
		for k: Array in [[p,-1.,v0],[p,1.,v0],[q,1.,v1],[p,-1.,v0],[q,1.,v1],[q,-1.,v1]]:
			tool.set_uv(Vector2(.5+k[1]*.5,k[2]))
			tool.add_vertex(k[0]+side*s.x*.5*k[1])
		p = q
		a = (a+Vector3.DOWN*bow/folds).normalized()

func sow() -> void:
	for title: String in leafs:
		var node := MeshInstance3D.new()
		node.name = title
		node.mesh = leafs[title].commit()
		node.material_override = town.skin(title)
		town.stage.add_child(node)
	leafs = {}

var bushy := -.45
func ball() -> Vector3:      # 고른 방향. bushy 는 가장 낮은 쪽
	var y := r(bushy,1.)
	var a := r(0.,TAU)
	var w := sqrt(maxf(0.,1.-y*y))
	return Vector3(cos(a)*w,y,sin(a)*w)

func bush(at: Vector3,wide: float,high: float,title: String,many: int,size_in: float,flower := "",blooms := 0) -> void:
	bushy = -.95 if high>.5 else -.45
	# at 은 흙 위. 가지 몇이 갈라지고 잎은 덤불 겉과 그 안쪽 두 겹
	var mid := at+Vector3.UP*high*.55
	for i in 9:
		var o := ball()
		stick(at+Vector3(r(-.05,.05),0,r(-.05,.05)),mid+Vector3(o.x*wide*.8,absf(o.y)*high*.36,o.z*wide*.8),.006)
	for i in many:
		var o := ball()
		var deep := r(.45,.78) if i%3==0 else r(.82,1.06)
		var lump := 1.+.16*sin(o.x*7.+at.x*3.)*cos(o.z*6.+o.y*5.)
		var p := mid+Vector3(o.x*wide,o.y*high*.5,o.z*wide)*deep*lump
		var along := (o+Vector3(r(-.7,.7),r(-.35,.45),r(-.7,.7))).normalized()
		leaf(title,p,along,Vector3.UP+o*.6,size_in*r(.72,1.2),r(.3,.9),o if deep>.8 else -Vector3.UP*.4+o*.3)
	for i in blooms:
		var o := ball()
		if o.y<-.05: o.y = -o.y*.8
		o = o.normalized()
		head(mid+Vector3(o.x*wide,o.y*high*.5,o.z*wide)*(1.17 if flower=="hydra" else 1.06),o,flower)

func head(p: Vector3,o: Vector3,flower: String) -> void:
	if flower=="hydra":      # 수국: 작은 꽃이 둥글게 모인 송이
		var hue: Array = [["ot_fl_blue","ot_fl_violet"],["ot_fl_violet","ot_fl_pink"],["ot_fl_blue","ot_fl_blue"]][dice.randi()%3]
		var big := r(.085,.115)
		for i in 130:
			var d := ball()
			if d.dot(o)<-.35: continue
			petal(hue[int(dice.randf()<.35)],p+d*big*Vector3(1,.84,1),d,r(.62,.85),d)
	elif flower=="gera":      # 제라늄: 꽃대 끝에 모인 붉은 꽃
		stick(p-o*.05-Vector3.UP*.12,p+Vector3.UP*.03,.004)
		for i in 17:
			var d := ball()
			petal("ot_fl_red",p+Vector3.UP*.04+d*.034,d,r(.55,.75),d)
	else: petal(flower,p+o*.012,o+Vector3(r(-.3,.3),.1,r(-.3,.3)),r(.85,1.1),o)

func petal(title: String,p: Vector3,look: Vector3,size_in: float,out: Vector3) -> void:
	var n := look.normalized()
	var u := n.cross(Vector3(r(-1,1),r(-1,1),r(-1,1))).normalized()
	var s: Vector2 = town.extent(title)*size_in
	leaf(title,p-u*s.y*.5,u,n,size_in,0.,out,1)

func stick(a: Vector3,b: Vector3,w: float) -> void:
	plaza.pole("ot_twig",a,b,w,4)

# 물레로 돌린 그릇. line 은 [반지름, 높이] 를 위에서 아래로
func spin(title: String,at: Vector3,line: Array,n := 40) -> void:
	var fat := 0.
	for k: Array in line: fat = maxf(fat,k[0])
	var down := 0.
	for i in line.size()-1:
		var a: Array = line[i]
		var b: Array = line[i+1]
		var long := Vector2(a[0]-b[0],a[1]-b[1]).length()
		for j in n:
			var u := Vector3(sin(TAU*j/n),0,cos(TAU*j/n))
			var v := Vector3(sin(TAU*(j+1)/n),0,cos(TAU*(j+1)/n))
			var x0 := TAU*fat*j/n
			var x1 := TAU*fat*(j+1)/n
			plaza.quad(title,[at+u*a[0]+Vector3.UP*a[1],at+v*a[0]+Vector3.UP*a[1],at+v*b[0]+Vector3.UP*b[1],at+u*b[0]+Vector3.UP*b[1]],[Vector2(x0,down),Vector2(x1,down),Vector2(x1,down+long),Vector2(x0,down+long)])
		down += long

func pot(kind: String,at: Vector3,wide: float,high: float) -> Vector3:
	# 입술이 도톰하고 배가 살짝 부른 화분. 흙 높이를 돌려준다
	var w := wide
	var belly := {"ot_pot_clay":[1.,1.,.93,.86,.74],"ot_pot_glaze":[1.,1.02,1.05,1.,.72],"ot_pot_conc":[1.,1.,.94,.88,.82]}[kind] as Array
	spin(kind,at,[[w*belly[0]*.90,high-.02],[w*belly[0]*.93,high],[w*belly[0]*1.03,high],[w*belly[1]*1.04,high*.86],[w*belly[1]*.97,high*.85],[w*belly[2]*.97,high*.60],[w*belly[3]*.95,high*.34],[w*belly[4],.02],[w*belly[4]*.98,0.]])
	var soil := at+Vector3.UP*(high-.045)
	for j in 24:
		var u := Vector3(sin(TAU*j/24),0,cos(TAU*j/24))
		var v := Vector3(sin(TAU*(j+1)/24),0,cos(TAU*(j+1)/24))
		plaza.quad("ot_soil",[soil+Vector3.UP*.012,soil+Vector3.UP*.012,soil+v*w*.93,soil+u*w*.93],[Vector2(.37,.37),Vector2(.37,.37),Vector2(.37+v.x*w,.37+v.z*w),Vector2(.37+u.x*w,.37+u.z*w)])
	return soil

func fountain(at: Vector3,many: int,size_in: float,title: String,rise := 1.1,bow := 1.5) -> void:      # 길게 휘는 잎이 한자리에서 뿜어 나온다
	for i in many:
		var a := TAU*i/many*2.4+r(-.3,.3)
		var o := Vector3(cos(a),0,sin(a))
		leaf(title,at+o*r(.0,.07),(o*r(.25,.9)+Vector3.UP*rise).normalized(),Vector3.UP-o*.3,size_in*r(.65,1.1),r(.6,1.)*bow,(o*.7+Vector3.UP*.6).normalized(),5)

func spill(at: Vector3,out: Vector3,long: float,title: String,size_in: float,spread := .1) -> void:      # 벽이나 화분 가장자리를 타고 늘어지는 덩굴 한 줄기
	var p := at
	var d := (out*.4+Vector3.DOWN).normalized()
	var side := out.cross(Vector3.UP).normalized()
	var n := int(long/.045)
	for i in n:
		p += (d*.045+side*r(-spread,spread)*.3)
		if i==3: d = Vector3.DOWN
		for k in 2: leaf(title,p+side*r(-.03,.03)+out*r(.0,.03),(side*r(-1.,1.)+Vector3.DOWN*r(.1,1.)+out*.35).normalized(),out,size_in*r(.7,1.15)*(1.-.4*float(i)/n),.3,(out+Vector3.UP*.35).normalized(),1)

# ---- 쉼터의 화분. 동상 앞은 낮은 것만 두어 카메라에서 동상이 가리지 않는다
func garden() -> void:
	# [x, z, 화분, 반지름, 높이, 심은 것]
	for k: Array in [[-39.15,-.62,"ot_pot_glaze",.33,.46,"hydra"],[-38.45,-.98,"ot_pot_clay",.21,.32,"gera"],[-39.85,-.28,"ot_pot_clay",.17,.25,"fern"],[-39.55,.10,"ot_pot_conc",.15,.20,"herb"],[-40.55,-.78,"ot_pot_conc",.34,.30,"low"],
			[-41.05,-.05,"ot_pot_clay",.15,.20,"gera_low"],[-42.05,-.62,"ot_pot_glaze",.30,.44,"camellia"],[-43.7,-.35,"ot_pot_conc",.36,.50,"hydra"],[-45.5,.05,"ot_pot_clay",.33,.48,"long"],[-47.3,.45,"ot_pot_conc",.36,.50,"camellia"],[-49.2,.8,"ot_pot_glaze",.33,.46,"hydra"]]:
		var at := Vector3(k[0],.012,k[1])
		var w: float = k[3]
		var top := pot(k[2],at,w,k[4])
		match k[5]:
			"hydra": bush(top,.40,.62,"ot_leaf_hydra",420,1.05,"hydra",17)
			"camellia": bush(top,.36,.85,"ot_leaf_camellia",620,1.,"ot_fl_camellia",15)
			"gera": bush(top,.21,.30,"ot_leaf_herb",300,1.1,"gera",9)
			"gera_low": bush(top,.15,.17,"ot_leaf_herb",170,1.,"gera",5)
			"herb": bush(top,.17,.16,"ot_leaf_herb",220,.9,"ot_fl_white",22)
			"low": bush(top,.33,.20,"ot_leaf_ivy",420,1.05,"ot_fl_violet",30)
			"fern": fountain(top,30,1.05,"ot_leaf_fern",1.,1.7)
			"long": fountain(top,34,1.7,"ot_leaf_long",1.8,1.1)
		if k[5] in ["low","herb"]: for i in 9:
			var a := TAU*i/9.+r(-.2,.2)
			var o := Vector3(sin(a),0,cos(a))
			spill(top+o*w*1.0+Vector3.UP*.05,o,r(.10,.24),"ot_leaf_ivy",.8)
		plaza.shut(Vector2(k[0],k[1]),w)
	# 물뿌리개 대신 함석 대야 하나. 화분 사이 바닥에 떨어진 꽃잎과 잎
	spin("ot_tin",Vector3(-38.05,.012,-.42),[[.185,.15],[.20,.16],[.215,.16],[.20,.02],[.19,0.]],28)
	plaza.top("ot_iron",ring(Vector2(-38.05,-.42),.19),.10)
	for i in 120:
		var p := Vector3(-39.7+r(-1.9,1.9),.022,-.35+r(-.75,.75))
		var u := Vector3(r(-1,1),0,r(-1,1)).normalized()
		leaf(["ot_leaf_wilt","ot_fl_violet","ot_leaf_wilt","ot_leaf_herb","ot_fl_camellia" if i%4==0 else "ot_fl_blue"][i%5],p,u,Vector3.UP,r(.6,1.),-.03,Vector3.UP,1)
	for k: Vector2 in [Vector2(-40.8,-1.28),Vector2(-42.9,-.95)]:      # 돌 의자
		spin("ot_pot_conc",Vector3(k.x,.012,k.y),[[.0,.40],[.20,.40],[.215,.385],[.205,.20],[.215,.03],[.215,0.]],28)

func ring(c: Vector2,w: float) -> Array: return [c+Vector2(-w,-w)*.7,c+Vector2(w,-w)*.7,c+Vector2(w,w)*.7,c+Vector2(-w,w)*.7]

# ---- 전봇대 둘. 하나는 둥근 시멘트 기둥(본편 자리), 하나는 어귀 앞의 나무 기둥
func poles() -> void:
	var p := Vector3(-38.75,0,3.62)
	spin("vg_pole",p,[[.10,9.2],[.125,4.5],[.150,0.]],20)
	for y: float in [2.52,2.62,4.02,5.3,7.6]: spin("ot_iron",p+Vector3.UP*y,[[.137,.035],[.158,.035],[.158,0.],[.137,0.]],16)
	# 전선 관이 기둥을 타고 내려오고, 배관함과 동네 이름표가 붙는다
	plaza.pole("ot_iron",p+Vector3(-.12,.0,-.13),p+Vector3(-.10,5.4,-.11),.022,8)
	plaza.pole("pz_ivory",p+Vector3(-.165,.0,-.05),p+Vector3(-.14,3.2,-.05),.017,8)
	town.crate("ot_box","pz_steel",p+Vector3(-.24,3.62,-.02),.17,-PI*.5)
	town.crate("ot_en_street","pz_steel",p+Vector3(-.165,1.55,.03),.012,-PI*.5)
	plaza.pole("ot_iron",p+Vector3(0,4.55,-.1),p+Vector3(-.22,4.86,-.95),.022,8)
	lantern(p+Vector3(-.24,4.80,-1.05),1.15,7.5)
	for y: float in [8.2,8.85]: town.crate("hu_post","hu_post",p+Vector3.UP*y,.09,PI*.5,true,Vector2(1.5,.09))
	spin("vg_pole",p+Vector3(.34,6.5,0),[[.0,.80],[.19,.78],[.21,.74],[.21,.05],[.19,0.]],20)
	# 나무 전봇대: 둥근 삼나무. 쇠띠와 발판못, 밑동의 시멘트
	var q := Vector3(-35.3,0,3.6)
	spin("pole_wood",q,[[.12,10.],[.145,5.],[.165,0.]],18)
	spin("ot_pot_conc",q,[[.17,.30],[.20,.28],[.215,0.]],18)
	for y: float in [2.52,4.16,5.42,7.1]: spin("ot_iron",q+Vector3.UP*y,[[.15,.04],[.172,.04],[.172,0.],[.15,0.]],16)
	for i in 9: plaza.pole("ot_iron",q+Vector3(0,3.4+i*.42,(-.13 if i%2 else .13)),q+Vector3(0,3.42+i*.42,(-.29 if i%2 else .29)),.010,6)
	plaza.pole("ot_iron",q+Vector3(-.10,.0,-.13),q+Vector3(-.08,6.4,-.11),.024,8)
	town.crate("ot_meter","pz_steel",q+Vector3(-.21,1.62,.02),.12,-PI*.5)
	town.crate("ot_en_white","pz_steel",q+Vector3(-.18,1.15,.0),.012,-PI*.5,false)

# 쇠갓을 쓴 등 하나. 유백색 알이 갓 밑으로 보인다
func lantern(p: Vector3,power: float,far: float,wide := .17) -> void:
	spin("ot_iron",p,[[.02,.15],[.035,.12],[wide*.55,.07],[wide,.0]],18)
	spin("ot_bulb",p-Vector3.UP*.07,[[.0,.075],[.045,.07],[.062,.03],[.045,-.012],[.0,-.025]],12)
	town.lamp(p+Vector3.DOWN*.22,"ffc684",power,far)

# 벽에서 목을 구부려 내민 갓등
func gooseneck(p: Vector3,out: Vector3,power: float,far: float) -> void:
	var a := p+Vector3.UP*.18+out*.14
	var b := p+Vector3.UP*.20+out*.34
	var c := p+Vector3.UP*.06+out*.46
	plaza.pole("ot_iron",p,a,.012,6)
	plaza.pole("ot_iron",a,b,.012,6)
	plaza.pole("ot_iron",b,c,.012,6)
	lantern(c-Vector3.UP*.10,power,far,.13)

# ---- 은행: 옅은 타일과 화강암 밑단, 불 켜진 청동 창
func bank() -> void:
	const G := 5.5
	const Z := 4.55
	const E := 5.58
	var see := func(title: String,x0: float,x1: float,y0: float,y1: float,z: float,fit := false) -> void:      # 북쪽을 보는 면. x1 이 왼쪽
		town.face(title,Vector3(x1,y1,z),Vector3.LEFT,Vector3.DOWN,Vector2(x1-x0,y1-y0),Vector2.ZERO,null,Vector2i.ONE,fit)
	# 현관 옆 굵은 벽
	see.call("ot_tile",-37.42,-35.9,.80,E,Z-.012)
	see.call("ot_granite",-37.46,-35.86,0.,.81,Z-.05)
	plaza.top("ot_granite",[Vector2(-37.46,Z-.05),Vector2(-35.86,Z-.05),Vector2(-35.86,Z),Vector2(-37.46,Z)],.81)
	town.face("ot_granite",Vector3(-37.46,.81,G),Vector3.FORWARD,Vector3.DOWN,Vector2(1.,.81))
	town.face("ot_tile",Vector3(-37.42,E,G),Vector3.FORWARD,Vector3.DOWN,Vector2(.95,E-.8))
	# 물러난 벽: 타일 위에 창을 끼웠다
	see.call("ot_tile",-50.5,-37.4,.46,E,G-.03)
	for i in 3:
		var x := -43.45-i*2.35
		see.call("ot_bankwin%d"%(i%2),x-.97,x+.97,1.0,3.31,G-.09)
		town.crate("ot_bronze","ot_bronze",Vector3(x,.90,G-.12),.22,PI,true,Vector2(2.1,.10))
		town.crate("ot_bronze","ot_bronze",Vector3(x,3.31,G-.12),.16,PI,true,Vector2(2.1,.10))
	for i in 6:
		var x := -38.35-i*2.1
		see.call("ot_bankwin%d"%((i+1)%2),x-.80,x+.80,3.95,5.30,G-.08,true)
		town.crate("ot_bronze","ot_bronze",Vector3(x,3.85,G-.12),.20,PI,true,Vector2(1.76,.10))
	for x: float in [-38.4,-41.6]: town.lamp(Vector3(x,3.75,G-.7),"ffcf90",.55,3.2)
	# 알림 상자와 그 위의 등, 구리 홈통, 벽을 타는 관
	see.call("ot_case",-37.27,-36.03,1.22,2.12,Z-.14,true)
	for k: Array in [[-37.31,-35.99,1.16,1.22],[-37.31,-35.99,2.12,2.18]]: town.crate("ot_bronze","ot_bronze",Vector3((k[0]+k[1])*.5,k[2],Z-.08),.15,PI,true,Vector2(k[1]-k[0],k[3]-k[2]))
	for x: float in [-37.29,-36.01]: town.crate("ot_bronze","ot_bronze",Vector3(x,1.2,Z-.08),.15,PI,true,Vector2(.05,.95))
	town.lamp(Vector3(-36.65,1.9,Z-.6),"ffe2b4",.5,2.2)
	gooseneck(Vector3(-36.65,2.5,Z-.02),Vector3(0,0,-1),.9,3.4)
	plaza.pole("ot_pipe",Vector3(-35.98,.0,Z-.10),Vector3(-35.98,E+.6,Z-.10),.045,10)
	for y: float in [1.0,2.9,4.8]: spin("ot_iron",Vector3(-35.98,y,Z-.10),[[.046,.05],[.056,.05],[.056,0.],[.046,0.]],10)
	plaza.pole("ot_iron",Vector3(-37.2,2.75,Z-.035),Vector3(-37.2,E,Z-.035),.014,6)
	plaza.pole("ot_iron",Vector3(-37.2,2.75,Z-.035),Vector3(-36.7,2.75,Z-.035),.014,6)
	town.crate("ot_en_blue","pz_steel",Vector3(-36.28,3.0,Z-.03),.02,PI,false)
	# 계단 옆 난간과 우산꽂이, 낮은 화분
	for x: float in [-42.5,-37.75]:
		plaza.pole("ot_bronze",Vector3(x,0.,4.05),Vector3(x,.92,4.05),.02,8)
		plaza.pole("ot_bronze",Vector3(x,.45,5.3),Vector3(x,1.36,5.3),.02,8)
		plaza.pole("ot_bronze",Vector3(x,.92,4.05),Vector3(x,1.36,5.3),.024,8)
	for k: Array in [[-37.12,.17,.26,"fern"],[-36.62,.15,.22,"gera"],[-36.2,.13,.19,"herb"]]:
		var top := pot("ot_pot_clay" if k[3]!="fern" else "ot_pot_glaze",Vector3(k[0],.012,4.22),k[1],k[2])
		if k[3]=="fern": fountain(top,24,.9,"ot_leaf_fern",1.2,1.4)
		else: bush(top,.17,.24,"ot_leaf_herb",240,1.,"gera" if k[3]=="gera" else "ot_fl_white",8)

# ---- 흰 블록 담: 계량기와 관, 덩굴, 간판을 비추는 갓등, 에어컨
func white_wall() -> void:
	const X := -28.98
	const S := -3.43
	var out := Vector3.LEFT
	var at := func(z: float,y: float,o := .0) -> Vector3: return Vector3(X-o,y,z)
	# 담 머리의 시멘트 갓돌과 물받이
	town.crate("ot_pot_conc","ot_pot_conc",Vector3(X+.12,4.10,-6.89),.40,-PI*.5,true,Vector2(7.0,.10))
	plaza.pole("ot_pipe",at.call(-3.62,0.,.07),at.call(-3.62,4.1,.07),.042,10)
	for y: float in [.7,2.1,3.5]: spin("ot_iron",at.call(-3.62,y,.07),[[.043,.05],[.054,.05],[.054,0.],[.043,0.]],10)
	# 전기: 계량기 둘과 상자, 꺾여 오르는 관
	for i in 2: town.crate("ot_meter","pz_steel",at.call(-3.98,1.52+i*.44,.07),.12,-PI*.5)
	town.crate("ot_box","pz_steel",at.call(-3.98,2.52,.09),.16,-PI*.5)
	for k: Array in [[Vector2(-3.98,3.08),Vector2(-3.98,3.86)],[Vector2(-3.98,3.86),Vector2(-9.9,3.86)],[Vector2(-3.90,.0),Vector2(-3.90,1.52)],[Vector2(-7.3,3.86),Vector2(-7.3,2.8)],[Vector2(-3.98,1.88),Vector2(-3.98,1.96)]]: plaza.pole("pz_ivory",at.call(k[0].x,k[0].y,.03),at.call(k[1].x,k[1].y,.03),.013,6)
	# 노란 간판 위의 함석 챙과 갓등 셋
	var tin := [Vector3(X,2.86,-9.25),Vector3(X,2.86,-4.28),Vector3(X-.42,2.68,-4.28),Vector3(X-.42,2.68,-9.25)]
	plaza.quad("hu_tinr",tin,[Vector2(0,0),Vector2(4.97,0),Vector2(4.97,.46),Vector2(0,.46)])
	plaza.quad("ot_bronze",[tin[3],tin[2],tin[2]+Vector3.DOWN*.05,tin[3]+Vector3.DOWN*.05],[Vector2(0,0),Vector2(4.97,0),Vector2(4.97,.05),Vector2(0,.05)])
	for i in 5: plaza.pole("ot_iron",at.call(-9.1+i*1.17,2.42,.0),at.call(-9.1+i*1.17,2.70,.38),.012,6)
	for z: float in [-8.3,-6.75,-5.2]: gooseneck(at.call(z,2.98,.0),out,.95,3.0)
	# 불 켜진 작은 살창, 에어컨과 그 물 빠지는 관, 법랑 간판
	town.face("hu_winw",at.call(-5.35,3.80,.03)+Vector3(0,0,-.45),Vector3.BACK,Vector3.DOWN,Vector2(.9,.62),Vector2.ZERO,null,Vector2i.ONE,true)
	town.crate("ot_bronze","ot_bronze",at.call(-5.35,3.12,.05),.12,-PI*.5,true,Vector2(1.0,.06))
	town.crate("aircon","metal",at.call(-8.55,3.18,.2),.32,-PI*.5)
	for z: float in [-8.95,-8.15]: plaza.pole("ot_iron",at.call(z,3.16,.0),at.call(z,3.16,.4),.014,6)
	plaza.pole("pz_ivory",at.call(-9.05,3.2,.05),at.call(-9.05,.1,.05),.014,6)
	town.crate("ot_en_red","pz_steel",at.call(-9.62,1.95,.02),.02,-PI*.5)
	town.crate("ot_en_blue","pz_steel",at.call(-10.05,1.75,.02),.02,-PI*.5)
	# 담을 넘어온 덩굴
	for i in 34:
		var z: float = [-3.5,-10.2,-6.4][i%3]+r(-.05,.9)*(1. if i%3 else -1.)
		spill(at.call(z,4.22,.05),out,r(.35,1.5) if i%3 else r(.5,1.9),"ot_leaf_ivy",1.05,.16)
	# 담 밑: 스티로폼 상자와 화분에 가꾼 것
	for k: Array in [[-9.2,"foam"],[-8.35,"clay"],[-7.0,"foam"],[-6.1,"glaze"],[-5.35,"foam"],[-4.62,"clay"]]:
		var p: Vector3 = at.call(k[0],0.,.34)
		if k[1]=="foam":
			town.crate("ot_foam","ot_foam",p,.40,-PI*.5,true)
			plaza.top("ot_soil",[Vector2(p.x-.18,p.z-.38),Vector2(p.x+.18,p.z-.38),Vector2(p.x+.18,p.z+.38),Vector2(p.x-.18,p.z+.38)],.352)
			for z: float in [-.2,.2]: bush(p+Vector3(0,.33,z),.19,r(.22,.36),["ot_leaf_herb","ot_leaf_hydra"][int(z>0.)],150,.8,["gera","ot_fl_white"][int(z>0.)],6)
		else:
			var top := pot("ot_pot_"+k[1],p,.19,.28)
			if k[1]=="clay": fountain(top,24,1.2,"ot_leaf_long",1.8,1.)
			else: bush(top,.24,.42,"ot_leaf_hydra",220,.85,"hydra",7)

# ---- 카페: 창 밑 화분대, 매단 둥근 간판, 처마 물받이
func cafe() -> void:
	const Z := 4.66
	var x0: float = -30.13-town.extent("pz_cafe").x
	plaza.pole("ot_pipe",Vector3(x0-.15,5.86,Z-.56),Vector3(-30.05,5.86,Z-.56),.055,10)
	plaza.pole("ot_pipe",Vector3(x0+.08,5.86,Z-.5),Vector3(x0+.08,5.4,Z-.08),.04,8)
	plaza.pole("ot_pipe",Vector3(x0+.08,5.4,Z-.08),Vector3(x0+.08,0.,Z-.08),.04,8)
	var mid := -30.13-103./32.
	town.crate("ot_bronze","ot_bronze",Vector3(mid,.62,Z-.14),.24,PI,true,Vector2(1.2,.19))
	for i in 6: bush(Vector3(mid-.5+i*.2,.78,Z-.15),.12,.20,"ot_leaf_herb",90,.9,"gera",4)
	gooseneck(Vector3(-30.13-61./32.,2.35,Z-.02),Vector3(0,0,-1),1.1,3.4)
	gooseneck(Vector3(mid-.1,2.35,Z-.02),Vector3(0,0,-1),.9,3.)
	var top := pot("ot_pot_glaze",Vector3(-30.13-31./32.,.012,Z-.36),.20,.34)
	bush(top,.24,.75,"ot_leaf_camellia",330,.95,"ot_fl_camellia",7)
	top = pot("ot_pot_clay",Vector3(x0+.45,.012,Z-.34),.18,.28)
	fountain(top,26,1.3,"ot_leaf_long",1.9,.9)
	for i in 14: spill(Vector3(x0+r(-.02,.9),5.5-r(0.,.3),Z-.03),Vector3.FORWARD,r(.6,2.6),"ot_leaf_ivy",1.05,.14)
