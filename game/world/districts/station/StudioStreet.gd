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
			cover(4.106,7.912,GREEN,"煎 茶　・　ほ う じ 茶")
			cabinet(10.015,3.43,edges)
			tea()
		"B2410":
			cover(.1,5.007,BLUE,"")
			mural()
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

func tea() -> void:
	piece(Vector3(10.014,2.718,.91),Vector3(3.54,.48,.127),GREEN)
	letter("山 み ち 茶 舗",Vector3(10.014,2.723,.985),.279,PAPER)
	for side: float in [-1.,1.]:
		piece(Vector3(10.014+side*1.431,2.656,.435),Vector3(.063,.069,.89),DARK)
	# 큰 양철 통은 위 칸, 소포장과 작은 차통은 아래 칸.
	piece(Vector3(10.015,1.026,.389),Vector3(3.393,.053,.503),WOOD)
	for j in 5:
		var x := 8.768+.623*j
		var dye: String = [GREEN,RUST,BLUE,GREEN,RUST][j]
		tube(rounds,Vector3(x,1.415,.388),.199,.72,dye)
		for y: float in [1.081,1.704,1.765]:
			tube(rounds,Vector3(x,y,.388),.205,.032,GOLD)
		tube(rounds,Vector3(x,1.801,.388),.045,.043,GOLD)
		piece(Vector3(x,1.403,.59),Vector3(.135,.407,.016),PAPER)
		letter(["煎\n茶","番\n茶","玉\n露","抹\n茶","玄\n米\n茶"][j],Vector3(x,1.407,.602),.081,INK,0.,14.)
		for k in 3:
			var u := x+.162*(k-1)
			var h := .229+.052*((j+k)%3)
			tube(rounds,Vector3(u,.338+h*.5,.481),.073,h,dye)
			tube(rounds,Vector3(u,.338+h,.481),.075,.037,GOLD)
			tube(rounds,Vector3(u,.35+h*.46,.481),.074,.068,PAPER)
			tube(rounds,Vector3(u,.35+h*.46,.555),.024,.009,RUST,0.,PI*.5)
	# 오래된 미닫이문 위에 짧은 가게 휘장.
	piece(Vector3(2.,2.139,.48),Vector3(3.49,.037,.043),WOOD)
	for x: float in [.364,3.636]:
		piece(Vector3(x,2.13,.257),Vector3(.05,.057,.462),DARK)
	for i in 5:
		var x := .701+.65*i
		piece(Vector3(x,1.768,.486),Vector3(.63,.748,.02),GREEN)
		piece(Vector3(x,1.449,.498),Vector3(.63,.013,.005),PAPER)
		if i==2:
			tube(rounds,Vector3(x,1.787,.501),.24,.006,PAPER,0.,PI*.5)
			letter("茶",Vector3(x,1.789,.509),.332,GREEN)
	piece(Vector3(7.462,1.485,.14),Vector3(.37,.153,.026),WOOD)
	letter("定休日",Vector3(7.462,1.484,.16),.088,PAPER,0.,12.)

func mural() -> void:
	# 해협 계단 입구의 작은 법랑 길패. 양쪽에서 처마 밖으로 보이게 건다.
	for y: float in [2.41,3.136]:
		piece(Vector3(5.062,y,.566),Vector3(.033,.038,1.188),DARK)
	piece(Vector3(5.062,2.742,1.18),Vector3(.097,.925,.066),DARK)
	piece(Vector3(5.062,2.776,1.434),Vector3(.071,.891,.454),BLUE)
	for s: float in [-1.,1.]:
		var angle := PI*.5*s
		letter("海\n峡\n坂",Vector3(5.062+.043*s,2.67,1.434),.142,PAPER,angle,31.)
		var axes := Basis(Vector3.UP,angle)
		var spot := Vector3(5.062+.041*s,3.061,1.434)
		tube(rounds,spot,.095,.013,PAPER,PI*.5)
		for d: float in [-1.,1.]:
			piece(spot+axes*Vector3(d*.061,.063,0),Vector3(.053,.078,.009),PAPER,
					axes*Basis(Vector3.BACK,-d*.218))
	var painting := MeshInstance3D.new()
	var panel := QuadMesh.new()
	panel.size = Vector2(3.797,1.954)
	painting.mesh = panel
	painting.position = Vector3(2.103,1.008,.068)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/HillCat.gdshader")
	painting.material_override = mat
	add_child(painting)
	piece(Vector3(4.556,1.48,.142),Vector3(.342,.139,.027),BLUE)
	letter("休業中",Vector3(4.556,1.48,.164),.082,PAPER,0.,14.)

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
