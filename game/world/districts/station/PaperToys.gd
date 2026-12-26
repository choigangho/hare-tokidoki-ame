extends "res://world/buildings/Shop.gd"
## N338. 문 닫은 종이 장난감 가게와 동쪽 차고. 원점은 B2403 남서 모서리.
var pipes := {}

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"plaster":["98a5b6"],
	"cement":["494744","8b8985","67655f","8b8a86","676257","aaa6a0","b2afa1"],
	"wood":["534e46"],
	"painted":["9ba0a4","4a453f","3f3a35","868a8f","7f8286"],
	"pane":["1f2b2e","3a4147"]}
const Street := preload("res://world/districts/station/StudioStreet.gd")

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if Street.WALLS.has(tint):
		return Street.wall_skin(tint)
	if tint=="sheer":
		var pane := ShaderMaterial.new()
		pane.shader = preload("res://shaders/SheerPane.gdshader")
		pane.set_shader_parameter("head",0.)
		return pane
	if tint.begins_with("cloth_"):
		return cloth_skin(tint.trim_prefix("cloth_"))
	var skin := HareRowSkin.of(tint)
	return skin if skin else super.part_material(tint)

# 무늬 없는 차양 천. 색은 그대로 두고 올의 요철만 준다.
static func cloth_skin(dye: String) -> ShaderMaterial:
	return HarePartGrain.of("plaster",dye)

func fit(wood: Texture2D,font: FontFile,edges: PackedVector2Array) -> void:
	timber = wood
	typeface = font
	for pt: Vector2 in [Vector2(.06,.67),Vector2(4.11,.67),Vector2(5.12,.34),Vector2(6.89,.34)]:
		var q := to_global(Vector3(pt.x,0,pt.y))
		edges.append(Vector2(q.x,q.z))
	piece(Vector3(2.08,3.22,-2.92),Vector3(4.14,6.68,6.16),"ripple")
	piece(Vector3(2.08,.46,.18),Vector3(4.14,1.12,.12),"slab")
	piece(Vector3(2.08,1.05,.24),Vector3(4.14,.068,.09),"64574a")
	piece(Vector3(2.08,6.59,-2.92),Vector3(4.63,.14,7.18),"494744")
	piece(Vector3(2.08,6.505,-2.92),Vector3(4.5,.03,7.05),"lime")
	for side: float in [.12,4.05]:
		piece(Vector3(side,3.03,.224),Vector3(.073,6.25,.12),"67655f")
	# 2층 미닫이창
	piece(Vector3(2.34,5.67,.208),Vector3(1.98,1.12,.11),"9ba0a4")
	for j in 2:
		piece(Vector3(1.86+.96*j,5.67,.276),Vector3(.86,1.0,.04),"3a4147" if j else "sheer")
		piece(Vector3(1.40+.96*j,5.67,.29),Vector3(.045,1.08,.05),"9ba0a4")
	piece(Vector3(2.34,5.10,.29),Vector3(2.02,.05,.13),"9ba0a4")
	# 셔터와 계량기
	piece(Vector3(2.48,1.32,.265),Vector3(1.95,2.65,.15),"534e46")
	piece(Vector3(2.48,1.33,.35),Vector3(1.82,2.56,.03),"slat_b0aca1")
	piece(Vector3(2.48,.05,.37),Vector3(1.82,.07,.05),"77756e")
	for x: float in [1.54,3.42]:
		piece(Vector3(x,1.34,.379),Vector3(.074,2.61,.081),"d3cec0")
	HareStreetProps.attach(self,[["cover_box",HareStreetProps.spot(Vector3(.80,1.63,.24)),"cbb98c"],["meter_slim",HareStreetProps.spot(Vector3(1.12,1.64,.24)),"e9d8bf"]])
	# 벽에서 내려오는 줄무늬 천 차양. 윗면은 볕에 바랬고 앞자락은 물결로 재단했다.
	piece(Vector3(2.12,3.06,.27),Vector3(4.2,.10,.16),"4a453f")
	for i in 20:
		var x := .37+i*.194
		piece(Vector3(x,2.80,.76),Vector3(.196,.025,1.13),"cloth_5d8071" if i%2 else "cloth_b3b8ae",Basis(Vector3.RIGHT,.36))
		for k in 3:
			var long := .47+(.045 if k==1 else 0.)
			piece(Vector3(x+(k-1)*.065,2.62-long*.5,1.285+.006*sin(i*2.1+k)),Vector3(.066,long,.012),"cloth_12382b" if i%2 else "cloth_a08a4c")
	piece(Vector3(2.21,2.61,1.27),Vector3(3.94,.03,.04),"868a8f")
	for x: float in [.61,1.73]:
		piece(Vector3(x,.17,.66),Vector3(.16,.37,.65),"86847d")
	piece(Vector3(1.32,.37,.67),Vector3(1.62,.079,.78),"b08a64")
	var pole := Vector3(.34,0,1.07)
	tube(pipes,pole+Vector3.UP*3.34,.129,6.84,"8b8a86")
	# 붙였다 뗀 종이와 쇠띠 자국. 길 쪽 면에만 얼룩덜룩 남았다.
	for k in 46:
		var turn := 1.3*sin(k*k*1.13)
		var frame := Basis(Vector3.UP,turn)
		var h := 1.75+1.35*fposmod(k*.618,1.)
		piece(pole+Vector3.UP*h+frame.z*.1300,Vector3(.024+.022*absf(sin(k*1.7)),.03+.10*absf(sin(k*3.1)),.004),["6a4c3c","c9c5ba","7d6351","b9b5aa"][k%4],frame*Basis(Vector3.BACK,.12*sin(k*4.3)))
	for h: float in [2.52,4.35]:
		tube(pipes,pole+Vector3.UP*h,.1315,.022,"d8d8d2")
	tube(pipes,pole+Vector3.UP*.84,.149,.89,"d2a338")
	for j in 10:
		var t := j*PI*.2
		piece(pole+Vector3(.15*sin(t),.84,.15*cos(t)),Vector3(.049,.89,.012),"242627",Basis(Vector3.UP,t))
	for h: float in [.34,1.34,3.71,5.42,6.39]:
		tube(pipes,pole+Vector3.UP*h,.154,.093,"4e4a45")
	for j in 4:
		var a := pole+Vector3.UP*(5.4+j*.22)
		for k in range(1,13):
			var u := k/12.
			var b := pole+Vector3(20.*u,5.4+j*.22-2.9*u*(1.-u),-.9*u)
			span(a,b,.024,.024,"292725")
			a = b
	# 차고 위 베란다와 안쪽의 긴 창.
	piece(Vector3(4.164,4.57,-2.16),Vector3(.055,1.69,3.45),"434445")
	for j in 4:
		piece(Vector3(4.20,4.57,-.55-j*.99),Vector3(.063,1.68,.049),"bfb69e")
	piece(Vector3(4.76,3.64,-2.33),Vector3(1.49,.15,5.08),"9b9280")
	piece(Vector3(5.45,4.24,-2.33),Vector3(.097,1.19,5.08),"ripple")
	piece(Vector3(4.76,4.24,.16),Vector3(1.48,1.19,.11),"ripple")
	piece(Vector3(5.45,4.86,-2.33),Vector3(.12,.046,5.13),"635749")
	# 차고의 안쪽 창고와 차양
	piece(Vector3(6.45,.005,-2.77),Vector3(4.58,.06,6.4),"slab")
	piece(Vector3(6.45,1.24,-5.32),Vector3(4.58,2.63,1.45),"676257")
	piece(Vector3(6.45,2.69,-5.31),Vector3(4.75,.12,2.12),"555453",Basis(Vector3.RIGHT,.23))
	for i in 13:
		piece(Vector3(6.45,.12+.156*i,-4.05),Vector3(4.58,.135,.082),"b2afa1")
	for x: float in [4.31,6.5,8.62]:
		piece(Vector3(x,1.,-4.11),Vector3(.074,2.07,.084),"726b5d")
	for j in 25:
		var dye := "cloth_3f6b5b" if j/2%2 else "cloth_b3b8ae"
		piece(Vector3(5.19,2.86,.08-j*.143),Vector3(2.11,.053,.144),dye,Basis(Vector3.BACK,-.25))
		piece(Vector3(6.21,2.5,.08-j*.143),Vector3(.044,.216,.144),dye)
	# 주차 자리 앞의 강철 격자 배수로
	piece(Vector3(4.4,.0,.18),Vector3(8.9,.24,.40),"slab")
	piece(Vector3(2.05,.0,.27),Vector3(4.15,.30,.56),"slab")
	piece(Vector3(4.4,.0,.55),Vector3(8.9,.075,.4),"slab")
	piece(Vector3(6.45,.075,.40),Vector3(4.58,.05,.13),"slab",Basis(Vector3.RIGHT,.5))
	piece(Vector3(6.45,.03,.55),Vector3(4.58,.02,.30),"262826")
	for j in 115:
		piece(Vector3(4.18+.0398*j,.043,.55),Vector3(.009,.014,.29),"8f928d")
	for z: float in [.40,.55,.70]:
		piece(Vector3(6.45,.044,z),Vector3(4.58,.016,.014),"8f928d")
	# 보닛 있는 네모난 경차와 일곱 사람 타는 승합차
	var car := preload("res://world/roads/CityCar.gd").new()
	add_child(car)
	car.make("wagon",Color("8a9098"))
	car.transform = Transform3D(Basis(Vector3.UP,PI-.08),Vector3(6.02,.035,-1.46))
	var blue_car := preload("res://world/roads/CityCar.gd").new()
	add_child(blue_car)
	blue_car.make("mini",Color("7d8691"))
	blue_car.transform = Transform3D(Basis(Vector3.UP,PI+.02),Vector3(7.93,.035,-1.86))
	bindery_front()
	finish_parts()
	finish_tubes(pipes,18)

# N338. 제본소(渚製本所) 앞면. 2층은 큰 회청색 판, 1층은 잔 타일 기둥과 물러앉은 유리 미닫이문이다.
const PANEL := "98a5b6"
const JOINT := "5f6972"
const DOOR := "39424e"

## 세워 둔 스쿠터의 앞뒤 끝(세계 좌표). 걷는 경계는 가게 진열창 뒤에 붙는 NorthRow.gd 가 두 점씩 더한다.
static var parked := PackedVector3Array()

func bindery_front() -> void:
	parked.clear()
	# 앞면은 흰 옆벽과 같은 높이까지 올라가고 간판 띠와 거의 한 면이다.
	piece(Vector3(-2.29,1.45,.07),Vector3(4.46,3.2,.29),PANEL)
	piece(Vector3(-2.29,6.95,.17),Vector3(4.46,8.2,.49),PANEL)
	# 뒤로 이어진 몸채
	piece(Vector3(-2.20,5.42,-3.6),Vector3(4.2,11.1,7.1),PANEL)
	for y: float in [3.72,4.36,6.42,7.02,9.06,10.1]:
		piece(Vector3(-2.29,y,.417),Vector3(4.45,.016,.006),JOINT)
	for x: float in [-3.62,-2.15,-.66]:
		piece(Vector3(x,7.35,.417),Vector3(.016,7.3,.006),JOINT)
	bindery_window(5.33)
	bindery_window(8.02)
	# 간판 띠와 기둥은 같은 잔 타일
	piece(Vector3(-2.29,3.286,.432),Vector3(4.44,.80,.47),"8b8985")
	for j in 16:
		piece(Vector3(-2.29,2.91+.05*j,.669),Vector3(4.44,.009,.006),"67655f")
	for j in 88:
		piece(Vector3(-4.48+.05*j,3.286,.669),Vector3(.007,.79,.006),"67655f")
	letter("渚製本所",Vector3(-1.22,3.40,.70),.24,"292e38")
	for x: float in [-4.315,-.205]:
		piece(Vector3(x,1.45,.46),Vector3(.39,2.96,.57),"8b8985")
		for j in 58:
			piece(Vector3(x,.03+j*.05,.748),Vector3(.392,.007,.006),"67655f")
			piece(Vector3(x,.03+j*.05,.46),Vector3(.396,.007,.566),"67655f")
		for dx: float in [-.15,-.10,-.05,0.,.05,.10,.15]:
			piece(Vector3(x+dx,1.46,.748),Vector3(.008,2.92,.006),"67655f")
	# 물러앉은 안쪽 벽과 짙은 문틀
	piece(Vector3(-2.26,1.45,.19),Vector3(3.74,2.9,.06),"c6b99f")
	piece(Vector3(-2.26,2.42,.26),Vector3(3.72,.055,.10),DOOR)
	piece(Vector3(-2.26,2.62,.235),Vector3(3.72,.36,.03),"22262a")
	for x: float in [-4.09,-2.98,-1.93,-.86,-.44]:
		piece(Vector3(x,2.62,.27),Vector3(.05,.38,.08),DOOR)
	for x: float in [-2.98,-1.93,-.86]:
		piece(Vector3(x,1.22,.30),Vector3(.09,2.36,.14),DOOR)
	piece(Vector3(-1.92,.115,.30),Vector3(2.2,.05,.16),"6c7075")
	for side in 2:
		var x := -2.45+1.055*side
		var front := .285+.04*side
		piece(Vector3(x,1.24,front),Vector3(.97,2.26,.02),"1f2b2e")
		# 유리 안쪽에 반쯤 내린 발. 살마다 빛이 조금씩 다르다.
		for j in 41:
			piece(Vector3(x,.30+.051*j,front+.013),Vector3(.86,.034,.008),["4d6663","56706b","465d5b"][(j*5+side)%3],Basis(Vector3.RIGHT,.5))
		for edge: float in [-.455,.455]:
			piece(Vector3(x+edge,1.24,front+.022),Vector3(.062,2.26,.036),DOOR)
		for y: float in [.17,2.35]:
			piece(Vector3(x,y,front+.022),Vector3(.97,.075 if y>1. else .13,.036),DOOR)
		piece(Vector3(x+(.40 if side==0 else -.40),1.12,front+.048),Vector3(.022,.19,.018),"a9aaa6")
	# 왼쪽 문의 흰 안내문, 오른쪽 문의 주황 그림 지도와 위에 건 액자
	paper(Vector3(-2.40,1.66,.322),Vector2(.40,.50),"d9d8cf",9)
	poster(Vector3(-1.44,1.60,.362),Vector2(.46,.60))
	framed(Vector3(-1.13,2.36,.40),Vector2(.32,.42),"b9a988")
	framed(Vector3(-3.55,1.52,.235),Vector2(.32,.38),"4a3527")
	# 차양은 옆이 막힌 천. 가운데 버팀대 하나가 받친다.
	awning(-4.42,-.30)
	piece(Vector3(-1.90,1.36,1.26),Vector3(.042,2.6,.042),"b6b1a4")
	# 천을 씌운 낮은 나무 의자
	piece(Vector3(-3.42,.45,.60),Vector3(.86,.10,.36),"c9d0c8")
	piece(Vector3(-3.42,.505,.60),Vector3(.80,.03,.32),"d6dcd3")
	piece(Vector3(-3.42,.34,.60),Vector3(.82,.13,.32),"7a4128")
	for x: float in [-3.79,-3.05]:
		for z: float in [.46,.74]:
			piece(Vector3(x,.19,z),Vector3(.045,.22,.045),"6b3823")
	# 바퀴 달린 흰 선반과 등이 둥근 나무장
	for y: float in [.22,.50,.80]:
		piece(Vector3(-.95,y,.62),Vector3(.24,.018,.34),"cfd0ca")
	for x: float in [-1.06,-.84]:
		for z: float in [.47,.77]:
			piece(Vector3(x,.47,z),Vector3(.018,.76,.018),"b9bbb6")
	piece(Vector3(-.95,.29,.62),Vector3(.18,.12,.26),"8d8f8c")
	piece(Vector3(-.60,.58,.60),Vector3(.36,.86,.40),"b0733c")
	for k in 20:
		var t := k/19.
		piece(Vector3(-.60,1.005+.14*t,.60),Vector3(.36,.012,.40*sqrt(1.-.72*t*t)),"b0733c")
	for y: float in [.45,.74]:
		piece(Vector3(-.60,y,.803),Vector3(.33,.006,.006),"6e431f")
	# 잔 타일 디딤과 길로 기운 녹슨 줄무늬 쇠판
	piece(Vector3(-2.26,.035,.45),Vector3(4.5,.11,.62),"8f8a80")
	for j in 42:
		piece(Vector3(-4.46+.106*j,.091,.45),Vector3(.006,.003,.62),"6d6961")
	for j in 6:
		piece(Vector3(-2.26,.091,.20+.1*j),Vector3(4.48,.003,.006),"6d6961")
	piece(Vector3(-2.26,.03,.78),Vector3(4.5,.13,.06),"aaa498")
	for part in 3:
		var x := -3.75+1.49*part
		HareRowSkin.tread(self,Vector3(x,.036,1.03),1.478,.46,["5a3a33","613f36","53352f"][part],Basis(Vector3.RIGHT,.165))
	# 문 앞에 세운 스쿠터 두 대
	for ride: Array in [[Vector3(-1.98,-.005,1.24),PI*.5+.5,"8f8c84"],[Vector3(-1.36,.09,.99),PI*.5+.8,"1c1e21"]]:
		var stand := Transform3D(Basis(Vector3.UP,ride[1]),ride[0])
		HareStreetProps.attach(self,[["scooter",stand,ride[2]]])
		for end: float in [-.72,.72]:
			parked.append(to_global(stand*Vector3(0,0,end)))

# 세 칸 창. 왼쪽은 가는 가로발, 가운데는 베이지 가림천, 오른쪽은 짙은 푸른 유리만 비친다.
func bindery_window(Y: float) -> void:
	piece(Vector3(-2.42,Y,.427),Vector3(2.42,1.42,.03),"d2d6d6")
	for k in 3:
		var x := -3.20+.78*k
		piece(Vector3(x,Y,.443),Vector3(.70,1.30,.02),["2b3034","b1a28b","1f2b4a"][k])
		if k==0:
			for j in 26:
				piece(Vector3(x,Y-.62+.05*j,.455),Vector3(.68,.010,.012),"585d60")
		if k==1:
			piece(Vector3(x,Y+.62,.457),Vector3(.68,.05,.02),"9c8e78")
	for x: float in [-3.62,-2.81,-2.03,-1.22]:
		piece(Vector3(x,Y,.467),Vector3(.045,1.43,.06),"dfe2e1")
	piece(Vector3(-2.42,Y+.70,.467),Vector3(2.44,.045,.06),"dfe2e1")
	piece(Vector3(-2.42,Y-.715,.490),Vector3(2.50,.045,.11),"c9cdcc")

func paper(at: Vector3,size: Vector2,tone: String,rows: int) -> void:
	piece(at,Vector3(size.x,size.y,.004),tone)
	for j in rows:
		var long := size.x*(.72-.16*absf(sin(j*2.7)))
		piece(at+Vector3(-.5*(size.x*.76-long),size.y*(.38-.76*j/rows),.004),Vector3(long,.012,.002),"6b6a66")

# 붉은 길을 그린 주황 그림 지도. 글자는 비운다.
func poster(at: Vector3,size: Vector2) -> void:
	piece(at,Vector3(size.x,size.y,.004),"dca35a")
	piece(at,Vector3(size.x*.90,size.y*.92,.006),"d98a42")
	piece(at+Vector3(0,size.y*.38,.004),Vector3(size.x*.62,.035,.002),"6d3320")
	for j in 15:
		var spot := Vector3(size.x*.36*sin(j*2.4),size.y*(.24-.60*j/15.),.004)
		piece(at+spot,Vector3(.045+.05*absf(sin(j*1.3)),.017,.002),"b2402a" if j%4 else "f0d9a6",Basis(Vector3.BACK,sin(j*1.9)*.8))

func framed(at: Vector3,size: Vector2,wood: String) -> void:
	piece(at,Vector3(size.x,size.y,.03),wood)
	piece(at+Vector3(0,0,.013),Vector3(size.x*.80,size.y*.84,.01),"ddd5c1")
	piece(at+Vector3(0,.01,.017),Vector3(size.x*.52,size.y*.56,.006),"6f5a48")

# 물매가 있는 천 차양. 윗면, 앞자락, 양옆 세모를 한 장씩 짠다.
func awning(left: float,right: float) -> void:
	const TOP := Vector2(3.02,.68)
	const LIP := Vector2(2.66,1.62)
	const HEM := 2.44
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	cloth.set_smooth_group(-1)
	var sheet := func(a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
		# 밑에서 올려다봐도 천이 보이게 안팎을 다 짠다.
		for v: Vector3 in [a,b,c,a,c,d,a,c,b,a,d,c]:
			cloth.add_vertex(v)
	var bays := 6
	for k in bays:
		var x0 := lerpf(left,right,float(k)/bays)
		var x1 := lerpf(left,right,float(k+1)/bays)
		var xm := (x0+x1)*.5
		# 살 사이의 천은 조금 처진다.
		for half in 2:
			var p: float = x0 if half==0 else xm
			var q: float = xm if half==0 else x1
			var dp := 0. if half==0 else .022
			var dq := .022 if half==0 else 0.
			var mid := (TOP+LIP)*.5
			sheet.call(Vector3(p,TOP.x,TOP.y),Vector3(q,TOP.x,TOP.y),Vector3(q,mid.x-dq,mid.y),Vector3(p,mid.x-dp,mid.y))
			sheet.call(Vector3(p,mid.x-dp,mid.y),Vector3(q,mid.x-dq,mid.y),Vector3(q,LIP.x,LIP.y),Vector3(p,LIP.x,LIP.y))
			sheet.call(Vector3(p,LIP.x,LIP.y),Vector3(q,LIP.x,LIP.y),Vector3(q,HEM-dq*.6,LIP.y+.01),Vector3(p,HEM-dp*.6,LIP.y+.01))
	for x: float in [left,right]:
		sheet.call(Vector3(x,TOP.x,TOP.y),Vector3(x,LIP.x,LIP.y),Vector3(x,HEM,LIP.y+.01),Vector3(x,HEM+.06,TOP.y))
	cloth.generate_normals()
	var canvas := cloth_skin("a39a82")
	var node := MeshInstance3D.new()
	node.name = "BinderyAwning"
	node.mesh = cloth.commit()
	node.material_override = canvas
	add_child(node)
	piece(Vector3((left+right)*.5,TOP.x+.02,TOP.y),Vector3(right-left+.04,.05,.06),"8e877a")
	piece(Vector3((left+right)*.5,LIP.x-.02,LIP.y-.02),Vector3(right-left,.025,.025),"9a9488")
