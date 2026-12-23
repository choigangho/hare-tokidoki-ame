extends "res://world/buildings/Shop.gd"
## 역 남쪽 횡단보도 건너편. 기존 집 B2424의 유리문과 B2425의 닫힌 셔터를 남긴다.
const BASE := Vector3(183.795,2.96,-15.52)
const RIGHT := Vector3(-.672436,0,.740156)
const FACE := Vector3(-RIGHT.z,0,RIGHT.x)
const BEAM := "51392c"
const CEDAR := "926042"
const BLUE := "29465a"
const STONE := "999183"
const BRASS := "b39260"
const COLUMNS := [-7.1,-2.55,2.57,7.71,12.94,18.94]
var pipes := {}

static func blocked(at: Vector2) -> bool:
	var d := Vector3(at.x,0,at.y)-BASE
	var x := d.dot(RIGHT)
	var z := d.dot(FACE)
	if absf(z-2.52)<.37:
		for col: float in COLUMNS:
			if absf(x-col)<.37:
				return true
	if absf(x-16.78)<1.88 and z>0. and z<1.42:
		return true
	if absf(x-9.56)<.8 and z>-.1 and z<1.79:
		return true
	if z<-.1:
		return false
	if x< -3.12:
		return x> -9.1 and z<.97 and (x< -7.35 or x> -4.96)
	return (absf(x)<3.12 and z<.62) or (absf(x)<1.26 and z<1.29) or (absf(x)>1.49 and absf(x)<2.91 and z<.94)

func part_material(tint: String) -> Material:
	if tint in [BEAM,CEDAR]:
		return joinery(tint)
	return super.part_material(tint)

func build(wood: Texture2D) -> void:
	timber = wood
	load_type()
	transform = Transform3D(Basis(RIGHT,Vector3.UP,FACE),BASE)
	# 보도에서 54cm 높은 미닫이. 맨 위 디딤판이 문턱까지 들어간다.
	for i in 3:
		piece(Vector3(0,.09*(i+1),.891-.341*i),Vector3(1.98,.18*(i+1),.35),STONE)
	piece(Vector3(0,.544,.18),Vector3(1.92,.017,.276),BRASS)
	for side: float in [-1.,1.]:
		piece(Vector3(side*1.91,.40,.13),Vector3(1.86,.46,.36),BEAM)
		for i in 14:
			piece(Vector3(side*(1.04+i*.131),1.63,.124),Vector3(.034,2.09,.069),CEDAR)
		for y: float in [.67,1.15,2.61]:
			piece(Vector3(side*1.92,y,.166),Vector3(1.88,.064,.059),BEAM)
		for x: float in [.956,2.84]:
			piece(Vector3(side*x,1.55,.18),Vector3(.122,2.59,.172),BEAM)
			piece(Vector3(side*x,.204,.18),Vector3(.159,.445,.203),STONE)
		piece(Vector3(side*.47,.79,.095),Vector3(.92,.43,.071),CEDAR)
		piece(Vector3(side*.044,1.65,.109),Vector3(.062,2.21,.086),BEAM)
		piece(Vector3(side*.11,1.4,.16),Vector3(.028,.29,.033),BRASS)
		span(Vector3(side*2.84,2.35,.21),Vector3(side*2.84,2.77,.82),.07,.074,BEAM)
	piece(Vector3(0,2.736,.475),Vector3(5.95,.112,.81),BEAM)
	tube(pipes,Vector3(0,2.6,.76),.025,2.54,CEDAR,PI/2)
	for side: float in [-1.,1.]:
		piece(Vector3(side*1.2,2.637,.76),Vector3(.044,.116,.065),BRASS)
	# 남색 천 사이로 문살이 보이는 다섯 폭 가림막.
	for i in 5:
		var x := (i-2)*.453
		var drop := sin(i*1.9)*.017
		piece(Vector3(x,2.222+drop,.76),Vector3(.438,.739,.019),BLUE,Basis(Vector3.RIGHT,drop*4.))
		for j in 2:
			piece(Vector3(x-.15+j*.3,2.589,.76),Vector3(.066,.098,.068),BLUE)
		if i in [0,4]:
			tube(pipes,Vector3(x,2.24,.79),.134,.013,PAPER,0,PI/2)
			tube(pipes,Vector3(x+.035,2.263,.8),.106,.013,BLUE,0,PI/2)
		else:
			letter(["汐","月","堂"][i-1],Vector3(x,2.23,.804),.271,PAPER)
	piece(Vector3(0,4.32,.118),Vector3(4.59,.91,.236),BEAM)
	piece(Vector3(0,4.32,.241),Vector3(4.4,.762,.046),CEDAR)
	letter("御菓子司　 汐 月 堂",Vector3(0,4.32,.275),.407,PAPER)
	for i in 3:
		var x := (i-1)*1.63
		span(Vector3(x,4.88,0),Vector3(x,4.88,.58),.031,.031,BEAM)
		tube(pipes,Vector3(x,4.799,.58),.123,.104,BEAM)
		tube(pipes,Vector3(x,4.74,.58),.091,.026,PAPER)
	# 처마 옆 돌출 간판은 보도를 따라 걸을 때 양쪽에서 보인다.
	for y: float in [2.95,4.09]:
		piece(Vector3(-2.91,y,.61),Vector3(.065,.063,1.29),BEAM)
	piece(Vector3(-2.91,3.52,.99),Vector3(.162,1.103,.55),BLUE)
	for side: float in [-1.,1.]:
		for j in 3:
			letter(["汐","月","堂"][j],Vector3(-2.91+.085*side,3.83-.31*j,.99),.245,PAPER,side*PI/2,39.)
	# 이웃집 창 아래에는 낮은 나무 받침과 화분, 벽 끝에는 빗물관을 놓는다.
	tube(pipes,Vector3(-3.97,3.09,.358),.052,6.21,"676863")
	for i in 4:
		tube(pipes,Vector3(-3.97,.59+1.66*i,.358),.066,.055,BEAM)
		piece(Vector3(-3.97,.59+1.66*i,-.03),Vector3(.042,.05,.776),BEAM)
	span(Vector3(-3.97,6.17,.358),Vector3(-3.97,6.4,-.16),.104,.104,"676863")
	for x: float in [-8.16,-4.08]:
		piece(Vector3(x,.26,.374),Vector3(1.24,.065,.425),CEDAR)
		for side: float in [-1.,1.]:
			piece(Vector3(x+.493*side,.1,.374),Vector3(.08,.28,.328),BEAM)
	var flowers := preload("res://world/buildings/Border.gd").new().build(true)
	var leaves := preload("res://world/buildings/Border.gd").new()
	leaves.rng.seed = 642
	for i in 34:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		leaves.leaf(Vector3.UP*.26+axis*.042,axis,leaves.rng.randf_range(.21,.44),.22,.031,Color("718f41"))
	leaves.pot()
	var foliage := leaves.mesh_from_faces(.305,.024,.46)
	for xy: Vector2 in [Vector2(-8.47,.29),Vector2(-7.85,.29),Vector2(-4.36,.29),Vector2(-3.8,.29),
			Vector2(-2.48,0),Vector2(-1.98,0),Vector2(2.34,0)]:
		var pot := MeshInstance3D.new()
		pot.mesh = foliage if xy.x< -8. or (xy.x> -4. and xy.x< -2.2) else flowers
		pot.position = Vector3(xy.x,xy.y,.42 if xy.y>0. else .56)
		pot.rotation.y = xy.x*7.
		pot.scale = Vector3.ONE*(.93+.18*sin(xy.x*6.))
		pot.visibility_range_end = 55.
		add_child(pot)
	station_front()
	finish_parts()
	finish_tubes(pipes)

func closed_shop(wood: Texture2D,font: FontFile) -> void:
	timber = wood
	typeface = font
	var axis := Vector3(-4.64,0,4.84).normalized()
	transform = Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(179.34,2.96,-10.75))
	piece(Vector3(0,4.22,.083),Vector3(5.09,.76,.196),"46685f")
	letter("帆 布 ・ 船 具",Vector3(0,4.22,.197),.39,PAPER)
	for i in 2:
		piece(Vector3(0,3.915+i*.61,.19),Vector3(4.96,.026,.02),BRASS)
	for i in 4:
		piece(Vector3(2.77,.068*(i+1),1.225-i*.337),Vector3(.96,.136*(i+1),.34),STONE)
	for i in 2:
		piece(Vector3(-.367,.62+i*2.14,.146),Vector3(5.32,.061,.085),"565758")
	finish_parts()

# N377에서 전봇대 너머로 보이는 상층부. B2427 길 쪽 선에 맞추고 옆 골목은 비운다.
func station_front() -> void:
	for i in 4:
		var y := 7.18+i*2.65
		piece(Vector3(-7.78,y,-3.61),Vector3(6.12,2.66,5.81),"8b5944")
		for j in 3:
			var x := -9.78+2.*j
			piece(Vector3(x,y,-.68),Vector3(1.69,1.94,.14),"4a3f3a")
			piece(Vector3(x,y,-.59),Vector3(1.48,1.81,.08),"403d3c")
			piece(Vector3(x,y,-.52),Vector3(.065,1.81,.09),"af9781")
			piece(Vector3(-4.71,y,-5.53+j*1.92),Vector3(.09,1.41,1.17),"493e38")
		piece(Vector3(-4.36,y-1.32,-3.68),Vector3(.86,.19,5.53),"be8963")
		piece(Vector3(-3.99,y-.81,-3.68),Vector3(.14,.93,5.53),"91573c")
		piece(Vector3(-7.78,y-1.31,-.31),Vector3(6.33,.24,1.13),"e0b388")
		piece(Vector3(-7.78,y-.81,.21),Vector3(6.33,.91,.13),"aa694a")
		piece(Vector3(-7.78,y-.32,.21),Vector3(6.4,.075,.17),"e6c7a1")
	piece(Vector3(-7.78,16.55,-3.25),Vector3(6.49,.28,7.21),"b17c5f")
	# 보행선과 골목 입구를 피해서 바깥쪽에만 기둥을 둔다.
	piece(Vector3(6.1,3.64,1.19),Vector3(26.7,.18,3.04),"786c61")
	piece(Vector3(6.1,4.06,2.66),Vector3(26.7,1.05,.14),"e0cfb7")
	for h: float in [3.53,4.59]:
		piece(Vector3(6.1,h,2.68),Vector3(26.76,.065,.2),"b5a58d")
	for i in 107:
		piece(Vector3(-7.16+.25*i,4.06,2.741),Vector3(.033,1.02,.036),"c5b49d")
	for col: float in COLUMNS:
		tube(pipes,Vector3(col,1.69,2.52),.071,3.75,"d8cebd")
		tube(pipes,Vector3(col,.081,2.52),.114,.46,"928578")
	for i in 9:
		var x := -7.11+3.29*i
		piece(Vector3(x,3.48,1.29),Vector3(.114,.15,2.64),BEAM)
		piece(Vector3(x+1.5,3.51,1.49),Vector3(1.31,.07,.21),"eee3cc")
	# 점포별로 높이가 달라지는 벽과 옥탑. 기존 셔터 앞은 얕은 진열창으로 쓴다.
	for section in [[6.16,6.35,6.68,"bb855f"],[11.39,4.11,7.31,"dcccb3"],[16.11,5.33,6.83,"e6ddc8"]]:
		var mid: float = section[0]
		var w: float = section[1]
		var high: float = section[2]
		piece(Vector3(mid,(high+3.5)*.5,-1.46),Vector3(w,high-3.5,3.47),section[3])
		piece(Vector3(mid,high,-1.46),Vector3(w+.07,.118,3.68),"897968")
		for j in 2:
			var at := Vector3(mid+(j-.5)*w*.44,5.17,.313)
			piece(at,Vector3(w*.35,.93,.12),"b3aa98")
			piece(at+Vector3.BACK*.08,Vector3(w*.33,.8,.065),"4a4742")
			piece(at+Vector3.BACK*.126,Vector3(.038,.82,.038),"c6bdaa")
	piece(Vector3(15.95,7.51,-1.79),Vector3(4.59,1.66,2.96),"d7c8af")
	piece(Vector3(15.95,8.39,-1.79),Vector3(4.97,.16,3.49),"64564b")
	for side in 2:
		var x := 5.8 if side==0 else 16.78
		var width := 4.42 if side==0 else 3.24
		# B2423은 모서리가 보도 쪽으로 나온다.
		var front := .234 if side==0 else 1.04
		piece(Vector3(x,1.66,front),Vector3(width,2.28,.125),"493b31")
		for j in 3:
			var mid := x+(j-1)*width/3.
			piece(Vector3(mid,1.73,front+.081),Vector3(width/3.-.09,1.83,.068),"705441" if side==0 else "aba76b")
			if side==0:
				for k in 3:
					piece(Vector3(mid,.9+.46*k,.397),Vector3(1.4,.047,.21),CEDAR)
					for n in 5:
						var height := .21+.12*sin(n+2*k+j)
						piece(Vector3(mid+(n-2)*.242,.93+.46*k+height*.5,.403),Vector3(.196,height,.14),["c8944f","b45931","e2c596"][(n+k+j)%3])
		for offset: float in [-1.,1.]:
			piece(Vector3(x+offset,3.32,1.64),Vector3(.035,.42,.035),BEAM)
		piece(Vector3(x,2.97,1.64),Vector3(width,.47,.15),BEAM)
		letter("潮路 帆布店" if side==0 else "凪原 洋裁室",Vector3(x,2.98,1.726),.31,"f8e5bb")
