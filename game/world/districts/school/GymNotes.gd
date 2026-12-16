extends "res://world/buildings/Shop.gd"
## 체육관 계단참. 기존 다섯 종이의 중심과 폭, 높이에 그림과 글씨를 맞춘다.
const NAVY := "244560"
const CORAL := "bb5e42"
const IVORY := "fff1ce"
const LEAF := "396d60"
const PIN := "626963"

func build() -> void:
	position = Vector3(241.08,20.58,-164.078)
	load_type()
	var sheets := [[-.84,.082,.363,.54],[-.414,-.033,.384,.608],[.052,.155,.393,.462],
		[.486,.088,.331,.571],[.885,-.078,.275,.403]]
	var colors := ["e9dfbe","477694","edc775","e5e6d4","e0dcc3"]
	var titles := ["朝の体操","夏の星空","夕涼み会","花のたより","体育館"]
	var captions := ["朝 六時半　校庭","七月七日　校庭","土曜　午後五時","あじさいの季節","上ばきをお忘れなく"]
	for i in range(5):
		var sheet: Array = sheets[i]
		var w: float = sheet[2]-.008
		var h: float = sheet[3]-.009
		var center := Vector3(sheet[0],sheet[1],0)
		var ink := IVORY if i==1 else NAVY
		piece(center,Vector3(w,h,.006),colors[i])
		piece(center+Vector3(0,h*.5-.023,.009),Vector3(.015,.015,.015),CORAL if i%2 else PIN)
		letter(titles[i],center+Vector3(0,h*.5-.093,.009),.047,ink,0,14.)
		letter(captions[i],center+Vector3(0,-h*.5+.051,.009),.021,ink,0,9.)
		piece(center+Vector3(0,-h*.5+.089,.006),Vector3(w*.75,.003,.003),ink)
	# 첫 장의 아침 해와 체조하는 두 사람.
	disc(-.84,.108,.091,"dda449")
	for x: float in [-.899,-.781]:
		disc(x,.079,.018,NAVY)
		stroke(x,.058,x,-.009,NAVY,.015)
		for side: float in [-1.,1.]:
			stroke(x,.045,x+side*.049,.098,NAVY,.012)
			stroke(x,-.005,x+side*.035,-.063,NAVY,.012)
	# 여름의 대삼각형.
	var stars := [Vector2(-.493,.087),Vector2(-.301,-.022),Vector2(-.472,-.195)]
	for i in range(3):
		var a: Vector2 = stars[i]
		var b: Vector2 = stars[(i+1)%3]
		stroke(a.x,a.y,b.x,b.y,"94bac0",.003)
		disc(a.x,a.y,.012,IVORY)
	for j in range(23):
		disc(-.414+.147*sin(j*7.32),-.064+.149*cos(j*1.67),.002+.001*(j%3),IVORY)
	# 부채와 수국.
	disc(.052,.132,.076,CORAL)
	for j in range(-2,3):
		stroke(.052,.045,.052+j*.028,.15,IVORY,.004)
	stroke(.052,.044,.052,.013,NAVY,.013)
	for x: float in [.43,.532]:
		stroke(.49,-.078,x,.073,LEAF,.012)
		for j in range(16):
			var d := .014*sqrt(float(j))
			disc(x+d*sin(2.4*j),.053+d*cos(2.4*j),.019,["6289af","8897ba","5369a0"][j%3])
	# 실내화.
	for x: float in [.849,.921]:
		piece(Vector3(x,-.092,.009),Vector3(.049,.115,.005),LEAF)
		piece(Vector3(x,-.105,.013),Vector3(.037,.074,.005),IVORY)
		piece(Vector3(x,-.09,.017),Vector3(.04,.013,.003),LEAF)
	door()
	finish_parts()
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 24.

func stroke(x: float,y: float,u: float,v: float,tint: String,width: float) -> void:
	var axis := Vector2(u-x,v-y)
	piece(Vector3((x+u)*.5,(y+v)*.5,.014),Vector3(axis.length(),width,.003),tint,Basis(Vector3.BACK,axis.angle()))

func disc(x: float,y: float,r: float,tint: String) -> void:
	for j in range(4):
		piece(Vector3(x,y,.008),Vector3(1.86*r,.76*r,.003),tint,Basis(Vector3.BACK,j*PI/4.))

func door() -> void:
	var outward := Vector3(-.967427,0,.253149)
	var frame := Basis(Vector3(.253149,0,.967427),Vector3.UP,outward)
	var at := Vector3(245.35,19.01,-163.05)-position
	var angle := atan2(outward.x,outward.z)
	var sign_at := at+frame*Vector3(0,2.31,.285)
	piece(sign_at,Vector3(.92,.234,.045),LEAF,frame)
	letter("体 育 館",sign_at+outward*.028,.142,IVORY,angle,26.)
	for x: float in [-.51,.51]:
		piece(at+frame*Vector3(x,1.04,.199),Vector3(.97,.028,.013),IVORY,frame)
		piece(at+frame*Vector3(x,.16,.162),Vector3(.97,.195,.02),PIN,frame)
	piece(at+frame*Vector3(.56,1.54,.184),Vector3(.265,.158,.017),IVORY,frame)
	letter("土足厳禁",at+frame*Vector3(.56,1.54,.197),.049,CORAL,angle,9.)
