extends "res://Shop12.gd"
## B2517의 폭 3.86 m 가게. 역 쪽은 미닫이문, 항구 샛길 쪽은 짐 내리는 마당.
const CREAM := "f3e4c0"
const CANVAS := "bf5331"
const OCHRE := "d3973f"
const LEAF := "236153"
const TRIM := "634132"
const GLASS := "365563"
const WHITE := "e3e2d5"
const RUBBER := "32383a"
const TREES := [["kusu",371.1,4.79,-139.1,.85,1.76],["kaki",376.8,4.67,-142.4,.72,.48],
	["kaki",371.9,4.44,-131.3,.82,2.5],["lemon",362.45,4.68,-135.45,1.16,-1.1],
	["shrub",361.85,4.62,-132.6,.95,1.7],["shrub",374.3,4.67,-143,.92,2.07]]
var tubes: Dictionary = {}

func build() -> void:
	var front := Vector3(-1.75,0,-3.44).normalized()
	transform = Transform3D(Basis(Vector3.UP.cross(front),Vector3.UP,front),Vector3(355.78,4.55,-134.37))
	load_type()
	piece(Vector3(1.93,3.63,.132),Vector3(3.83,.91,.087),LEAF)
	letter("瀬 戸 の 果 実",Vector3(1.93,3.64,.185),.387,CREAM,0,83.)
	for i in range(13):
		var tint := CANVAS if i%2==0 else CREAM
		var x := .16+i*.295
		piece(Vector3(x,2.733,.824),Vector3(.296,.048,1.64),tint,Basis(Vector3.RIGHT,.309))
		piece(Vector3(x,2.374,1.6),Vector3(.294,.227,.034),tint)
	for x: float in [.115,3.75]:
		span(Vector3(x,2.03,.055),Vector3(x,2.46,1.58),.033,.037,TRIM)
		piece(Vector3(x,.845,.08),Vector3(.145,1.64,.16),TRIM)
	piece(Vector3(1.93,.019,.59),Vector3(3.86,.206,1.28),"a89f8d")
	piece(Vector3(1.93,.275,.31),Vector3(3.78,.32,.675),"aaa391")
	piece(Vector3(3.21,.252,.89),Vector3(1.24,.255,.5),"c5b8a1")
	for x: float in [.29,1.12,1.93,2.75,3.56]:
		piece(Vector3(x,1.54,.101),Vector3(.055,2.21,.079),TRIM)
	for y: float in [.479,1.32,2.45]:
		piece(Vector3(1.93,y,.095),Vector3(3.3,.064,.081),TRIM)
	piece(Vector3(2.83,1.475,.164),Vector3(.036,.35,.045),CREAM)
	for i in range(3):
		var x := .546+.747*i
		piece(Vector3(x,.57,.83),Vector3(.73,.865,.63),TRIM)
		for j in range(4):
			piece(Vector3(x,.26+j*.205,1.161),Vector3(.703,.177,.04),"ac7745")
		crate(Vector3(x,1.02,.892),i)
	for i in range(2):
		crate(Vector3(-.55,.201+.346*i,-.03),i)
	# 길 쪽에서 한눈에 보이는 손글씨 천 깃발.
	var post := Vector3(-.246,.18,.83)
	tube(tubes,post+Vector3.UP*1.32,.023,2.64,WHITE)
	piece(post+Vector3.UP*.078,Vector3(.39,.156,.39),"777671")
	piece(post+Vector3(-.32,2.58,0),Vector3(.72,.025,.025),WHITE)
	piece(post+Vector3(-.336,1.698,0),Vector3(.544,1.74,.025),OCHRE)
	letter("み\nか\nん",post+Vector3(-.34,1.73,.021),.317,TRIM,0,69.)
	yard()
	corner_garden()
	finish_parts()
	finish_tubes(tubes)

func crate(p: Vector3,kind: int) -> void:
	var tint := OCHRE if kind%2==0 else LEAF
	piece(p+Vector3.UP*.131,Vector3(.678,.255,.551),tint)
	piece(p+Vector3.UP*.254,Vector3(.697,.042,.57),tint)
	piece(p+Vector3(0,.15,.282),Vector3(.22,.063,.012),TRIM)
	for i in range(4):
		for j in range(3):
			var at := p+Vector3((i-1.5)*.151,.279+.024*sin(i+kind+j),(j-1)*.155)
			tube(tubes,at,.072,.106,"e9b330" if kind==1 else "e58021",0,.23*(j-1))

func yard() -> void:
	# 택배 짐칸 뒤쪽은 이웃집 담과 간격을 둔다.
	piece(Vector3(-3.05,.062,-1.36),Vector3(6.04,.271,4.81),"998f7c")
	piece(Vector3(-5.98,.48,-1.87),Vector3(.178,.92,3.97),"938f87")
	piece(Vector3(-5.98,.965,-1.87),Vector3(.214,.082,4.02),"bab1a1")
	for i in range(4):
		crate(Vector3(-4.97,.2+.303*(i%2),-.45-.65*floori(i*.5)),i)
	# 경트럭. 앞유리와 보닛은 차 앞쪽(+Z)으로 기울인다.
	var p := Vector3(-2.615,.199,-1.014)
	piece(p+Vector3(0,.39,0),Vector3(1.29,.217,3.14),RUBBER)
	piece(p+Vector3(0,.593,-.615),Vector3(1.45,.149,2.055),WHITE)
	for x: float in [-.72,.72]:
		piece(p+Vector3(x,.805,-.618),Vector3(.054,.319,2.055),WHITE)
		piece(p+Vector3(x,1.24,.496),Vector3(.047,.98,.046),WHITE)
	for y: float in [.99,1.39,1.72]:
		piece(p+Vector3(0,y,.499),Vector3(1.48,.047,.044),WHITE)
	for i in range(4):
		crate(p+Vector3(.35 if i%2 else -.35,.668,-1.286+floori(i*.5)*.617),i)
	piece(p+Vector3(0,.793,1.06),Vector3(1.456,.66,1.208),WHITE)
	piece(p+Vector3(0,1.376,.975),Vector3(1.409,.65,.916),GLASS)
	piece(p+Vector3(0,1.367,1.469),Vector3(1.398,.668,.091),GLASS,Basis(Vector3.RIGHT,-.28))
	piece(p+Vector3(0,1.738,.98),Vector3(1.473,.113,.991),WHITE)
	piece(p+Vector3(0,.483,1.66),Vector3(1.464,.154,.109),RUBBER)
	piece(p+Vector3(0,.71,1.681),Vector3(.746,.205,.048),RUBBER)
	piece(p+Vector3(0,.532,1.727),Vector3(.338,.17,.024),OCHRE)
	for i in range(3):
		piece(p+Vector3(0,.662+.045*i,1.71),Vector3(.691,.013,.024),"78817b")
	for side: float in [-1.,1.]:
		var x := side*.699
		piece(p+Vector3(.44*side,1.104,1.619),Vector3(.422,.025,.026),RUBBER,Basis(Vector3.BACK,.09))
		piece(p+Vector3(.68*side,.884,1.675),Vector3(.069,.115,.039),OCHRE)
		piece(p+Vector3(.733*side,.998,.77),Vector3(.02,.052,.186),RUBBER)
		piece(p+Vector3(.735*side,.79,1.047),Vector3(.022,.035,1.037),LEAF)
		piece(p+Vector3(side*.55,.56,-1.62),Vector3(.268,.134,.053),CANVAS)
		span(p+Vector3(x,1.075,1.576),p+Vector3(x,1.719,1.403),.069,.069,WHITE)
		piece(p+Vector3(x,1.37,.568),Vector3(.054,.665,.089),WHITE)
		piece(p+Vector3(x*.782,.813,1.682),Vector3(.291,.204,.043),CREAM)
		piece(p+Vector3(x*1.144,1.283,1.45),Vector3(.184,.193,.074),RUBBER)
		for z: float in [-1.086,1.116]:
			tube(tubes,p+Vector3(x*.882,.275,z),.28,.184,RUBBER,PI*.5)
			tube(tubes,p+Vector3(x*1.018,.275,z),.158,.025,"aba99e",PI*.5)

func corner_garden() -> void:
	# 항구 방향으로 보이는 길을 비우고 보도 모서리에만 그늘과 안내판을 둔다.
	var a := to_local(Vector3(371.1,4.86,-139.1))
	piece(a-Vector3.UP*.188,Vector3(8.41,.39,3.94),"ae9f89")
	for end: float in [-1.,1.]:
		piece(a+Vector3(end*3.96,.195,0),Vector3(.478,.397,3.97),"948978")
		piece(a+Vector3(end*3.96,.421,0),Vector3(.495,.065,4.),"c5baa1")
	for x: float in [-2.21,2.21]:
		for dx: float in [-.695,.695]:
			piece(a+Vector3(x+dx,.195,.59),Vector3(.137,.41,.404),"767671")
			piece(a+Vector3(x+dx,.463,.365),Vector3(.065,.893,.068),TRIM)
		for j in range(4):
			piece(a+Vector3(x,.429,.438+j*.114),Vector3(1.83,.069,.096),TRIM)
		for j in range(2):
			piece(a+Vector3(x,.699+j*.147,.394),Vector3(1.83,.125,.052),"905b42")
	for dx: float in [-.8,.8]:
		piece(a+Vector3(dx,.188,0),Vector3(.147,.39,1.74),"948978")
		piece(a+Vector3(0,.188,dx),Vector3(1.54,.39,.147),"948978")
	piece(a+Vector3(0,.119,0),Vector3(1.454,.248,1.454),"645344")
	var sign_at := a+Vector3(2.49,1.998,1.51)
	tube(tubes,sign_at-Vector3.UP*.986,.056,2.07,"78817b")
	piece(sign_at,Vector3(1.72,.63,.074),"306175")
	letter("渡 船 場",sign_at+Vector3(-.22,0,.044),.241,CREAM,0.,74.)
	piece(sign_at+Vector3(.55,0,.044),Vector3(.053,.39,.014),CREAM)
	for flip: float in [-1.,1.]:
		piece(sign_at+Vector3(.55+flip*.071,.119,.044),Vector3(.049,.235,.016),CREAM,Basis(Vector3.BACK,.73*flip))
