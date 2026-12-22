extends "res://world/buildings/Shop.gd"
## 역 앞 사진관 서쪽. 기존 셔터 높이와 차양의 세 단을 따라 천을 씌운다.
const WOOD := "75472e"
const DARK := "432c24"
const GREEN := "315449"
const RUST := "984a36"
const BLUE := "385168"
const STRAW := "cfb778"
const GOLD := "c49a60"
var rounds := {}

func part_material(tint: String) -> Material:
	if tint in [WOOD,DARK]:
		return joinery(tint)
	if tint==STRAW:
		var weave := ShaderMaterial.new()
		weave.shader = preload("res://shaders/RushMat.gdshader")
		return weave
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==GOLD:
		mat.metallic = .43
		mat.roughness = .37
	return mat

func fit(id: String,wood: Texture2D,font: FontFile,edges: PackedVector2Array) -> void:
	timber = wood
	typeface = font
	match id:
		"B2406":
			tea(edges)
		"B2410":
			print_shop()
		"B2411":
			cover(.1,4.356,RUST,"畳　表 替 え　・　新 畳")
			cabinet(6.683,3.83,edges)
			mats()
			var side := HareStructure.new()
			add_child(side)
			var right := Vector3(2.41,0,6.72).normalized()
			side.global_transform = Transform3D(Basis(right,Vector3.UP,right.cross(Vector3.UP)),
					to_global(Vector3.ZERO)-right*Vector2(2.41,6.72).length())
			alley_windows(side)
			side.finish_parts()
			for part in side.get_children():
				if part is GeometryInstance3D:
					part.visibility_range_end = 29.
	finish_parts()
	finish_tubes(rounds,24)
	for node in get_children():
		if node is GeometryInstance3D and not node is Label3D:
			node.visibility_range_end = 65.

func cover(a: float,b: float,tint: String,words: String) -> void:
	var x := (a+b)*.5
	var w := b-a+.05
	var tilt := Basis(Vector3.RIGHT,.266)
	piece(Vector3(x,2.536,.507),Vector3(w,.178,1.063),tint,tilt)
	piece(Vector3(x,2.326,1.002),Vector3(w,.298,.067),tint)
	piece(Vector3(x,2.213,1.039),Vector3(w-.024,.018,.011),PAPER)
	for u: float in [a+.084,b-.084]:
		span(Vector3(u,2.161,.043),Vector3(u,2.353,.986),.024,.025,DARK)
	if words:
		letter(words,Vector3(x,2.339,1.042),.141,PAPER,0.,34.)
	else:
		for i in 15:
			var u := a+.164+i*.327
			tube(rounds,Vector3(u,2.197,1.002),.163,.062,tint,0.,PI*.5)

func cabinet(x: float,w: float,edges: PackedVector2Array) -> void:
	for side: float in [-1.,1.]:
		var u := x+side*w*.5
		var at := to_global(Vector3(u,0,.595))
		edges.append(Vector2(at.x,at.z))
		piece(Vector3(u,1.129,.329),Vector3(.082,2.236,.56),WOOD)
		piece(Vector3(u,-.113,.083),Vector3(.074,.278,.143),DARK)
		span(Vector3(u,-.218,.091),Vector3(u,.029,.493),.05,.059,DARK)
	piece(Vector3(x,1.125,.13),Vector3(w,2.219,.072),DARK)
	piece(Vector3(x,.148,.335),Vector3(w,.288,.544),WOOD)
	for y: float in [.304,2.195]:
		piece(Vector3(x,y,.356),Vector3(w+.145,.067,.61),DARK)
	for j in 18:
		piece(Vector3(x+(j-8.5)*w/18.,.152,.613),Vector3(.026,.253,.027),DARK)

func mats() -> void:
	piece(Vector3(6.682,2.807,.234),Vector3(4.04,.628,.196),WOOD)
	letter("畳　　小 島 畳 店",Vector3(6.608,2.815,.343),.304,PAPER)
	for j in 4:
		var x := 5.329+.902*j
		var trim: String = [GREEN,BLUE,RUST,INK][j]
		piece(Vector3(x,1.21,.309),Vector3(.874,1.742,.072),STRAW)
		for side: float in [-1.,1.]:
			piece(Vector3(x+side*.416,1.21,.314),Vector3(.048,1.742,.081),trim)
	# 색깔별 다다미 테두리 견본을 나무 막대에 감아 건다.
	for u: float in [4.967,8.382]:
		piece(Vector3(u,1.143,.461),Vector3(.046,.057,.296),DARK)
	tube(rounds,Vector3(6.67,1.142,.565),.026,3.64,WOOD,PI*.5)
	for j in 10:
		var x := 5.133+.343*j
		var dye: String = [RUST,INK,BLUE,GREEN,WOOD][j%5]
		piece(Vector3(x,.85,.592),Vector3(.238,.626,.022),dye)
		for y: float in [.589,1.113]:
			piece(Vector3(x,y,.606),Vector3(.237,.014,.006),GOLD)
		for k in 3:
			piece(Vector3(x,.691+k*.149,.608),Vector3(.062,.062,.008),GOLD,Basis(Vector3.BACK,PI*.25))

func alley_windows(side: HareStructure) -> void:
	# 골목으로 난 첫 창의 대발. 맞은편 우편함 쪽으로는 돌출되지 않는다.
	var straw := "be9561"
	for i in 33:
		side.piece(Vector3(5.354,2.01-i*.022,.098),Vector3(1.74,.019,.012),straw)
	for x: float in [4.574,4.998,5.71,6.134]:
		side.piece(Vector3(x,1.659,.106),Vector3(.011,.725,.009),DARK)
	for x: float in [4.606,6.101]:
		side.piece(Vector3(x,2.03,.064),Vector3(.038,.043,.133),WOOD)
	side.piece(Vector3(5.354,1.284,.096),Vector3(1.76,.038,.036),WOOD)
	side.piece(Vector3(5.354,2.03,.104),Vector3(1.79,.033,.027),WOOD)
	for y: float in [.814,1.276]:
		side.piece(Vector3(1.785,y,.12),Vector3(1.802,.039,.029),DARK)
		for x: float in [.913,2.649]:
			side.piece(Vector3(x,y,.068),Vector3(.045,.045,.138),DARK)
	for j in 15:
		side.piece(Vector3(.97+j*.116,1.046,.144),Vector3(.025,.561,.025),WOOD)

# N335 정면과 N326의 서북쪽에서 같이 보이는 집. X는 처마를 따라 동쪽, Z는 길 쪽.
func sash(x: float,y: float,w: float,h: float,n: int,grille: bool) -> void:
	piece(Vector3(x,y,.112),Vector3(w+.12,h+.12,.16),"443e38")
	var step := w/n
	for j in n:
		var u := x-w*.5+(j+.5)*step
		piece(Vector3(u,y,.207),Vector3(step-.041,h,.039),"465569" if j%3 else "586577")
		piece(Vector3(u,y+h*.357,.24),Vector3(step,.048,.046),"413b36")
		if j%3:
			for k in 6:
				piece(Vector3(u+step*(k-2.5)/6.,y-.12,.23),Vector3(.017,h-.35,.012),"818084")
	if grille:
		var low := y-h*.48
		var high := low+(.94 if y<3. else .51)
		for level: float in [low,high]:
			piece(Vector3(x,level,.354),Vector3(w+.14,.038,.041),"433e37")
		var count := ceili(w/(.083 if y<3. else .128))
		for j in range(count+1):
			piece(Vector3(x-w*.5+w*j/count,(low+high)*.5,.35),Vector3(.017,high-low,.022),"463e36")

func shutter(x: float,w: float,tint: String="a09b91") -> void:
	piece(Vector3(x,1.34,.087),Vector3(w+.14,2.73,.142),"4f4841")
	for k in 42:
		piece(Vector3(x,.08+.062*k,.181),Vector3(w,.058,.035),tint,Basis(Vector3.RIGHT,.12))
	piece(Vector3(x,2.68,.225),Vector3(w+.14,.21,.25),"82796c")

func tea(edges: PackedVector2Array) -> void:
	piece(Vector3(6.,2.81,-3.32),Vector3(12.,5.86,6.73),"dad6ca")
	piece(Vector3(6.,.38,.05),Vector3(12.,.96,.06),"b9afa0")
	# 서쪽 골판과 양쪽 박공. 지붕 뒤쪽은 처마와 같은 경사로 추정.
	for j in 86:
		var z := -.03-j*.078
		var h := 5.79+1.23*(1.-absf(z+3.35)/3.35)
		piece(Vector3(-.055,h*.5-.07,z),Vector3(.115,h,.082),"493930" if j%3 else "584538")
		piece(Vector3(-.122,h*.5-.07,z),Vector3(.041,h,.017),"352f2c")
		piece(Vector3(11.94,(5.64+h)*.5-.06,z),Vector3(.093,h-5.64,.086),"c2b7a7")
	for side: float in [-1.,1.]:
		var axes := Basis(Vector3.RIGHT,side*.352)
		var mid := Vector3(6.,6.295,-3.35+side*1.99)
		piece(mid,Vector3(12.54,.153,4.25),"484440",axes)
		for j in 63:
			tube(rounds,mid+Vector3(.2*j-6.2,.082,0),.063,4.25,"54514e" if j%4 else "494949",0.,PI*.5+side*.352)
	tube(rounds,Vector3(6.,7.12,-3.35),.143,12.66,"474340",PI*.5)
	piece(Vector3(6.,5.51,.603),Vector3(12.45,.11,.135),"494440")
	for x: float in [.09,11.86]:
		tube(rounds,Vector3(x,2.74,.156),.054,5.62,"7d7669")
	sash(1.93,4.25,1.86,1.65,2,true)
	sash(7.86,4.25,7.25,1.65,8,true)
	piece(Vector3(6.,2.94,.391),Vector3(12.25,.096,.91),"777369",Basis(Vector3.RIGHT,.173))
	piece(Vector3(6.,2.855,.827),Vector3(12.25,.109,.066),"514a43")
	shutter(1.63,2.75)
	sash(5.57,1.76,3.77,1.57,4,true)
	piece(Vector3(3.35,2.06,.241),Vector3(.244,.38,.183),"766958")
	piece(Vector3(3.35,2.12,.342),Vector3(.135,.13,.043),"323633")
	# 2점에서 함께 보이는 실외기와 그 앞의 배수로.
	for u: float in [5.38,6.13]:
		piece(Vector3(u,.095,.384),Vector3(.12,.215,.42),"77726d")
	piece(Vector3(5.76,.514,.349),Vector3(1.046,.676,.465),"c7c5be")
	piece(Vector3(5.65,.516,.59),Vector3(.667,.55,.04),"686860")
	for k in 19:
		piece(Vector3(5.355+k*.033,.52,.623),Vector3(.014,.533,.026),"bdbbb1")
	for x: float in [5.21,6.31]:
		var pt := to_global(Vector3(x,0,.625))
		edges.append(Vector2(pt.x,pt.z))
	for i in 12:
		piece(Vector3(.5+i,.013,.89),Vector3(.99,.027,.198),"88837b")
	for x: float in [2.6,6.95,10.21]:
		piece(Vector3(x,.03,.89),Vector3(.55,.02,.21),"4a4944")
		for k in 12:
			piece(Vector3(x-.25+k*.045,.044,.89),Vector3(.019,.012,.19),"787571")
	piece(Vector3(8.48,1.33,.102),Vector3(1.36,2.74,.11),DARK)
	for x: float in [8.18,8.78]:
		piece(Vector3(x,1.22,.182),Vector3(.57,2.23,.06),"463831")
		piece(Vector3(x,1.51,.221),Vector3(.48,1.24,.035),"687173")
		for j in 3:
			piece(Vector3(x+.14*(j-1),1.51,.249),Vector3(.022,1.27,.033),DARK)
		for k in 4:
			piece(Vector3(x,1.14+k*.245,.252),Vector3(.49,.028,.03),DARK)
		piece(Vector3(x,.51,.223),Vector3(.464,.54,.037),"382d29")
		piece(Vector3(x,.51,.247),Vector3(.39,.46,.023),"504037")
		piece(Vector3(lerpf(x,8.48,.68),1.18,.29),Vector3(.026,.59,.048),"b29b70")
	piece(Vector3(8.32,.059,.419),Vector3(1.81,.066,.76),"713c2f")
	letter("山みち茶舗",Vector3(8.48,2.5,.18),.16,"dbccad")
	sash(10.78,1.6,1.88,1.56,2,true)
	tube(rounds,Vector3(10.44,1.27,.49),.112,1.96,"554731")
	for j in 6:
		piece(Vector3(10.03+.18*j,.208,.473),Vector3(.174,.34,.648),"757269" if j%2 else "888377")
	piece(Vector3(11.22,.46,.471),Vector3(.62,.77,.48),"cbc9c1")
	for j in 15:
		piece(Vector3(11.22,.21+.037*j,.722),Vector3(.49,.016,.033),"66635e")

func print_shop() -> void:
	piece(Vector3(2.31,4.51,-3.15),Vector3(5.54,9.48,6.39),"c6c5b8")
	piece(Vector3(2.31,9.29,-3.14),Vector3(5.79,.18,6.89),"555459")
	for j in 77:
		piece(Vector3(-.417+j*.071,4.65,.064),Vector3(.018,9.13,.037),"a3a397")
	for y: float in [4.38,7.49]:
		sash(2.25,y,4.51,1.58,5,false)
	shutter(1.73,3.91,"615d53")
	piece(Vector3(4.42,1.23,.127),Vector3(.84,2.55,.136),"474b48")
	piece(Vector3(4.42,1.32,.214),Vector3(.685,1.71,.032),"495555")
	tube(rounds,Vector3(1.83,2.42,.74),.38,4.46,"318758",PI*.5)
	piece(Vector3(1.83,2.69,.39),Vector3(4.46,.19,.83),"318758")
	for j in 3:
		var x := .786+j*1.438
		piece(Vector3(x,4.31,.31),Vector3(.93,.63,.061),"d6d7cf")
		letter(["印刷","製版","青坂堂"][j],Vector3(x,4.36,.349),.188,BLUE)
		piece(Vector3(x,4.128,.35),Vector3(.65,.041,.022),"8f4937")
	piece(Vector3(4.62,6.88,.68),Vector3(.22,1.53,1.34),"e9e8dd")
	for side: float in [-1.,1.]:
		letter("青坂堂",Vector3(4.62+.119*side,6.88,.68),.276,BLUE,side*PI*.5)
