extends "res://world/buildings/Shop.gd"
## 역 앞 사진관 서쪽. 인쇄소와 다다미 가게 사이의 좁은 길을 열어 둔다.
const WOOD := "75472e"
const DARK := "432c24"
const BLUE := "385168"
const GOLD := "c49a60"
var rounds := {}

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"wood":["3a312b","5b332b","41372f","2b2622","4f4841","1b1817","1d1613","4b4640","302a25"],
	"cement":["484440","514f49","555459"],
	"painted":["35312e","4a4d50","c3c9c8","aeb0a6","2b2a27","c2b7a7"],
	"glazed":["54514e","494949"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint=="sheer":
		var pane := ShaderMaterial.new()
		pane.shader = preload("res://shaders/SheerPane.gdshader")
		return pane
	if WALLS.has(tint):
		return wall_skin(tint)
	var skin := HareRowSkin.of(tint)
	if skin:
		return skin
	if tint in [WOOD,DARK]:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==GOLD:
		mat.metallic = .43
		mat.roughness = .37
	return mat

# 이 세 집과 서쪽 차고집(PaperToys.gd)의 벽. [단색, 스캔, 크기, 어두운 색, 밝은 색]. 때는 넣지 않고 요철만 스캔에서 가져온다.
# 햇빛이 누래서 사진의 흰 벽은 색을 조금 푸르게 준다.
const WALLS := {"lime":["cdd2d9","spray_mortar",1.6,"b4bac4","d0d5dd"],
	"lime_foot":["bcb8b6","spray_mortar",1.6,"a5a19f","c0bcba"],
	"bright":["e2e6ec","dirty_plaster",2.4,"d2d7df","e6e9ef"],
	"side_white":["ccd6e6","dirty_plaster",2.4,"bcc7d9","d0dae9"],
	"ripple":["9f9c90","spray_mortar",1.1,"8d8a7f","a7a498"],
	"slab":["a2a2a0","concrete_floor",2.2,"8f8f8e","a9a9a7"],
	"ashlar":["aea79a","worn_cement",2.7,"9c9589","b5aea1"],
	"rib_white":["d3d8d6","spray_mortar",3.,"c2c8c7","d6dbda"]}

static func wall_skin(tint: String) -> Material:
	var row: Array = WALLS[tint]
	if not HareScans.ready([row[1]]):
		var flat := StandardMaterial3D.new()
		flat.albedo_color = Color(row[0])
		flat.roughness = .9
		return flat
	var mat := HareScans.wall(row[1],row[2],row[3],row[4],Vector2(.12,.42))
	mat.set_shader_parameter("grime",0.)
	mat.set_shader_parameter("stain",0.)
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

# N318의 판벽과 N311에서 보이는 유리 미닫이문. 뒤채 깊이는 기존 대지에서 추정.
func mats() -> void:
	var stone := "ashlar"
	piece(Vector3(6.68,3.56,-2.61),Vector3(13.36,7.53,3.22),stone)
	piece(Vector3(6.68,5.35,-.48),Vector3(13.36,3.96,1.12),stone)
	piece(Vector3(5.02,3.55,-5.21),Vector3(10.04,7.47,2.08),stone)
	piece(Vector3(6.68,7.38,-2.05),Vector3(13.6,.15,4.68),"514f49")
	piece(Vector3(5.02,7.35,-5.26),Vector3(10.23,.14,2.25),"514f49")
	for j in 6:
		piece(Vector3(6.68,3.44+.66*j,.092),Vector3(13.36,.019,.024),"887c6c")
	# 돌 판은 줄마다 반 장씩 어긋난다.
	for row in 5:
		for j in 12:
			piece(Vector3(.04+j*1.17+.585*(row%2),3.77+.66*row,.091),Vector3(.014,.66,.021),"7d705d")
	piece(Vector3(6.68,6.66,.161),Vector3(13.57,.42,.42),stone)
	piece(Vector3(6.68,6.42,.255),Vector3(13.57,.046,.24),"655a4d")
	for x: float in [2.42,5.43,8.48,11.48]:
		sash(x,4.94,1.95,1.81,4 if x>8. else 2,true,"5b332b")
		piece(Vector3(x,5.93,.248),Vector3(2.22,.12,.48),"706658")
	# 서쪽 현관은 벽 뒤로 약 90cm 물린다.
	piece(Vector3(11.71,1.55,-.48),Vector3(3.30,3.55,1.04),stone)
	for block: Vector2 in [Vector2(0,1.35),Vector2(4.41,10.06)]:
		var x := (block.x+block.y)*.5
		piece(Vector3(x,1.55,-.48),Vector3(block.y-block.x,3.55,1.04),"bright")
	# 아랫벽의 세로 널. 폭과 튀어나온 정도가 조금씩 다르다.
	for j in 95:
		var x := .06+.1052*j
		if x>1.33 and x<4.43:
			continue
		piece(Vector3(x,.452+.006*sin(j*3.7),.078+.004*sin(j*5.1)),Vector3(.103,1.03,.05),"skirt_board")
	piece(Vector3(.68,.985,.085),Vector3(1.34,.045,.085),"skirt_board")
	piece(Vector3(7.2,.985,.085),Vector3(5.55,.045,.085),"skirt_board")
	# 두 층 사이의 긴 널 다섯 줄. 이은 자리가 줄마다 다르고, 비바람에 결이 드러났다.
	for row in 6:
		var start := .44
		var j := 0
		while start<9.98:
			var length := minf(3.9+1.2*sin(row*2.9+j*1.7),9.98-start)
			if 9.98-start-length<.5:
				length = 9.98-start
			var lean := Basis(Vector3.RIGHT,-.10+.02*sin(row*4.1+j))*Basis(Vector3.BACK,.0025*sin(row+j*2.3))
			piece(Vector3(start+length*.5,2.655+.141*row+.004*sin(j*2.7+row),.29+.012*sin(row*1.9+j*3.1)),Vector3(length-.006,.152,.032),"eave_board",lean)
			start += length
			j += 1
	piece(Vector3(5.2,2.99,.14),Vector3(9.55,.84,.24),"1d1613")
	# 골목 모퉁이의 흰 기둥은 땅에서 판벽 위까지 한 번에 올라간다.
	piece(Vector3(.21,1.68,.04),Vector3(.42,3.40,.40),"bright")
	piece(Vector3(5.22,3.46,.17),Vector3(9.59,.035,.35),"eave_board")
	# 널 아래로 삐져나온 삼나무 껍질
	for j in range(6,150):
		piece(Vector3(.05+.0665*j,2.555+.008*sin(j*2.3),.27),Vector3(.062,.028+.014*absf(sin(j*4.7)),.17+.05*absf(sin(j*1.3))),"eave_board",Basis(Vector3.UP,.12*sin(j*3.3)))
	piece(Vector3(5.22,2.52,.17),Vector3(9.59,.05,.36),"221a16")
	for x: float in [.79,6.06,8.45]:
		var w := .54 if x<1. else .87
		piece(Vector3(x,1.54,.082),Vector3(w,1.07,.053),"door_board")
		for col in 2:
			for row in 3:
				piece(Vector3(x+(col-.5)*w*.46,1.54+.323*(row-1),.111),Vector3(w*.41,.28,.016),"1d2122")
		piece(Vector3(x,.993,.117),Vector3(w+.074,.075,.19),"door_board")
	for x: float in [1.36,4.39]:
		var turn := 1. if x<2. else -1.
		var axes := Basis(Vector3.UP,-turn*.49)
		piece(Vector3(x+.24*turn,1.29,-.42),Vector3(.074,2.53,1.09),"bright",axes)
		piece(Vector3(x+.29*turn,.466,-.42),Vector3(.061,.99,1.09),"skirt_board",axes)
	# 여닫이문 두 짝. 위 두 칸 세 줄은 유리, 아래는 판자이고 손잡이는 비스듬한 막대다.
	for x: float in [1.985,3.775]:
		piece(Vector3(x,1.12,-.90),Vector3(.09,2.27,.17),"door_board")
	piece(Vector3(2.88,2.25,-.90),Vector3(1.88,.09,.17),"door_board")
	for j in 2:
		var x := 2.46+.84*j
		piece(Vector3(x,1.09,-.93),Vector3(.828,2.19,.06),"door_board")
		for dx: float in [-.35,.35]:
			piece(Vector3(x+dx,1.09,-.89),Vector3(.125,2.19,.05),"door_board")
		for y: float in [.13,.86,2.10]:
			piece(Vector3(x,y,-.89),Vector3(.62,.17,.046),"door_board")
		piece(Vector3(x,.49,-.892),Vector3(.44,.42,.03),"door_board")
		for k in 6:
			piece(Vector3(x-.143+.286*(k%2),1.125+.357*floorf(k/2.),-.893),Vector3(.262,.326,.012),"202425")
		piece(Vector3(x,1.48,-.882),Vector3(.034,1.09,.044),"door_board")
		for y: float in [1.303,1.66]:
			piece(Vector3(x,y,-.882),Vector3(.59,.034,.044),"door_board")
		var tip := 1.-2.*j
		piece(Vector3(x+.17*tip,1.10,-.825),Vector3(.026,.46,.026),"b9a88f",Basis(Vector3.BACK,-.72*tip))
	piece(Vector3(2.88,1.09,-.868),Vector3(.022,2.19,.03),"cfc9bb")
	for j in 10:
		for k in 5:
			piece(Vector3(1.52+.301*j,.033,-.87+.245*k),Vector3(.292,.075,.238),"5c3a31" if (j+k)%3 else "50332b")
	piece(Vector3(1.77,1.53,-.932),Vector3(.56,.3,.079),DARK)
	letter("小島畳店",Vector3(1.77,1.53,-.88),.117,"ecdfba")
	mats_front()
	# 동쪽 벽의 가는 창과 흰 문
	for j in 2:
		piece(Vector3(13.387,4.91,-1.05-.96*j),Vector3(.07,1.78,.89),"52545a")
		for k in 4:
			piece(Vector3(13.448,4.91,-.65-.96*j-.265*k),Vector3(.057,1.79,.048),"694337")
		for y: float in [4.43,5.46]:
			piece(Vector3(13.454,y,-1.05-.96*j),Vector3(.063,.053,.91),"694337")
	# 흰 칠이 닳은 여닫이 두 짝. 위는 뿌연 유리, 아래는 거멓게 물든 판자다.
	piece(Vector3(13.385,1.62,-1.32),Vector3(.06,3.12,2.02),"8f887a")
	for j in 2:
		var z := -.84-.94*j
		piece(Vector3(13.42,1.16,z),Vector3(.05,2.24,.90),"c9c4b6")
		piece(Vector3(13.449,1.55,z),Vector3(.012,1.26,.70),"a5adab")
		piece(Vector3(13.449,.50,z),Vector3(.012,.60,.70),"b3ad9d")
		for k in 5:
			piece(Vector3(13.456,.50,z-.28+.14*k),Vector3(.005,.60,.008),"857f72")
		piece(Vector3(13.451,.12,z),Vector3(.012,.17,.88),"8b8475")
		piece(Vector3(13.47,1.08,z+(-.36 if j==0 else .36)),Vector3(.035,.13,.025),"6d675c")
		piece(Vector3(13.42,2.76,z),Vector3(.03,.60,.86),"6b756e")
		for dz: float in [-.24,.24]:
			piece(Vector3(13.44,2.76,z+dz),Vector3(.014,.60,.013),"b8b3a2")
	for y: float in [2.36,3.10]:
		piece(Vector3(13.43,y,-1.31),Vector3(.09,.08,2.02),"9b958a")
	for y: float in [3.32,3.99,4.65,5.31,5.97,6.62]:
		piece(Vector3(13.371,y,-2.09),Vector3(.019,.021,4.2),"877f72")
	piece(Vector3(13.5,5.91,-1.52),Vector3(.46,.11,2.34),"756b5a")

# 다다미 가게 동쪽의 유리 미닫이 넉 짝. 위는 살을 댄 고창, 아래는 놋빛 판이고 유리 안에 색이 다른 커튼을 쳤다.
func mats_front() -> void:
	const FRAME := "7d6c55"
	const PLATE := "8c7a61"
	piece(Vector3(11.69,1.6,.05),Vector3(3.34,3.2,.06),"2b2a27")
	piece(Vector3(10.03,1.62,.16),Vector3(.13,3.24,.22),"bright")
	piece(Vector3(13.26,1.62,.10),Vector3(.24,3.24,.20),"ashlar")
	# 모퉁이 기둥의 붉은 표찰. 글자는 비운다.
	piece(Vector3(13.28,2.02,.206),Vector3(.13,.62,.010),"9d4a3d")
	piece(Vector3(13.28,2.02,.212),Vector3(.10,.55,.004),"b25b4a")
	for y: float in [.05,2.30,2.46,3.16]:
		piece(Vector3(11.62,y,.15),Vector3(3.06,.085,.17),FRAME)
	for j in 5:
		piece(Vector3(10.13+.745*j,2.82,.16),Vector3(.06,.68,.15),FRAME)
	var cloths := [["6f6c5b","7f7b68"],["4d576d","404a5e"],["66807b","76918a"],["483f52","3b3345"]]
	for j in 4:
		var x := 10.503+.745*j
		# 고창. 뿌연 유리에 가는 살이 한쪽으로 몰려 있다.
		piece(Vector3(x,2.81,.115),Vector3(.69,.62,.012),"6b756e")
		for dx: float in [-.20,.20]:
			piece(Vector3(x+dx,2.81,.127),Vector3(.013,.62,.014),"b8b3a2")
		for dy: float in [-.13,.13]:
			piece(Vector3(x,2.81+dy,.127),Vector3(.69,.011,.014),"b8b3a2")
		# 미닫이 두 줄이 앞뒤로 엇갈린다.
		var z := .145+.05*(j%2)
		piece(Vector3(x,.61,z),Vector3(.72,1.05,.028),PLATE)
		piece(Vector3(x,1.70,z-.012),Vector3(.70,1.12,.010),"56605f")
		for k in 14:
			var bend := .5+.5*sin(k*2.4+j*1.9)
			piece(Vector3(x-.325+.05*k,1.69,z-.006),Vector3(.052,1.12,.004+.004*bend),cloths[j][0 if bend>.45 else 1])
		for dx: float in [-.352,.352]:
			piece(Vector3(x+dx,1.17,z+.008),Vector3(.036,2.2,.04),FRAME)
		for y: float in [.09,1.12,1.71,2.24]:
			piece(Vector3(x,y,z+.008),Vector3(.72,.022 if y==1.71 else .045,.036),FRAME)
		piece(Vector3(x+(.29 if j%2 else -.29),1.22,z+.030),Vector3(.018,.13,.012),"4a4035")
	# 길가를 덮은 쇠판. 찻집 널벽 앞은 시멘트 뚜껑과 섞이고 유리문 앞은 짙은 녹빛이다.
	for j in 10:
		var x := .68+1.336*j
		var mid := Vector3(x,.018,.31)
		piece(mid-Vector3.UP*.018,Vector3(1.32,.03,.47),"3f3029")
		HareRowSkin.tread(self,mid+Vector3.UP*.006,1.318,.46,["573a30","5f4337","52362d"][j%3] if j<7 else ["523127","5a362a","4b2d25"][j%3])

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
func sash(x: float,y: float,w: float,h: float,n: int,grille: bool,frame := "3a312b") -> void:
	piece(Vector3(x,y,.112),Vector3(w+.10,h+.10,.12),frame)
	var step := w/n
	for j in n:
		var u := x-w*.5+(j+.5)*step
		piece(Vector3(u,y,.207),Vector3(step-.041,h,.039),"sheer")
		piece(Vector3(u,y+h*.24,.24),Vector3(step,.05,.046),frame)
		piece(Vector3(u,y+h*.37,.232),Vector3(.022,h*.24,.024),frame)
		piece(Vector3(u-step*.5,y,.235),Vector3(.045,h,.05),frame)
	piece(Vector3(x+w*.5,y,.235),Vector3(.045,h,.05),frame)
	for side: float in [-1.,1.]:
		piece(Vector3(x,y+side*(h*.5+.01),.225),Vector3(w+.10,.045,.09),frame)
	if grille:
		var low := y-h*.48
		var high := low+(.94 if y<3. else .51)
		for level: float in [low,high]:
			piece(Vector3(x,level,.354),Vector3(w+.14,.038,.041),"35312e")
		var count := ceili(w/(.083 if y<3. else .128))
		for j in range(count+1):
			piece(Vector3(x-w*.5+w*j/count,(low+high)*.5,.35),Vector3(.017,high-low,.022),"35312e")

func shutter(x: float,w: float,tint: String="8e9294") -> void:
	piece(Vector3(x,1.34,.087),Vector3(w+.14,2.73,.142),"4f4841")
	piece(Vector3(x,1.35,.176),Vector3(w,2.6,.03),"slat_"+tint)
	for side: float in [-.5,.5]:
		piece(Vector3(x+side*(w+.05),1.34,.2),Vector3(.055,2.66,.085),"8d8a82")
	piece(Vector3(x,.045,.2),Vector3(w,.07,.06),"77756e")
	piece(Vector3(x,2.68,.225),Vector3(w+.14,.21,.25),"82796c")

func tea(edges: PackedVector2Array) -> void:
	piece(Vector3(6.,2.81,-3.32),Vector3(12.,5.86,6.73),"lime")
	piece(Vector3(6.,.38,.05),Vector3(12.,.96,.06),"lime_foot")
	# 서쪽 골판과 양쪽 박공. 지붕 뒤쪽은 처마와 같은 경사로 추정.
	for j in 86:
		var z := -.03-j*.078
		var h := 5.79+1.23*(1.-absf(z+3.35)/3.35)
		piece(Vector3(-.055,h*.5-.07,z),Vector3(.115,h,.082),"char_board")
		piece(Vector3(-.122,h*.5-.07,z),Vector3(.041,h,.017),"1b1817")
		piece(Vector3(11.94,(5.64+h)*.5-.06,z),Vector3(.093,h-5.64,.086),"c2b7a7")
	for side: float in [-1.,1.]:
		var axes := Basis(Vector3.RIGHT,side*.352)
		var mid := Vector3(6.,6.295,-3.35+side*1.99)
		piece(mid,Vector3(12.54,.153,4.25),"484440",axes)
		for j in 63:
			tube(rounds,mid+Vector3(.2*j-6.2,.082,0),.063,4.25,"54514e" if j%4 else "494949",0.,PI*.5+side*.352)
	tube(rounds,Vector3(6.,7.12,-3.35),.143,12.66,"474340",PI*.5)
	piece(Vector3(6.,5.51,.603),Vector3(12.45,.11,.135),"494440")
	# 처마 밑의 넓은 회벽 반자
	piece(Vector3(6.,5.455,.27),Vector3(12.3,.05,.56),"lime")
	for x: float in [.09,11.86]:
		tube(rounds,Vector3(x,2.74,.156),.054,5.62,"7d7669")
	sash(1.93,4.25,1.86,1.65,2,true)
	sash(7.86,4.25,7.25,1.65,8,true)
	piece(Vector3(6.,2.94,.391),Vector3(12.25,.096,.91),"lime",Basis(Vector3.RIGHT,.173))
	piece(Vector3(6.,2.855,.827),Vector3(12.25,.05,.05),"5f463b")
	shutter(1.63,2.75)
	sash(5.57,1.76,3.77,1.57,4,true)
	HareStreetProps.attach(self,[["meter_slim",HareStreetProps.spot(Vector3(3.35,1.84,.15)),"a7a79f"]])
	# 2점에서 함께 보이는 실외기와 그 앞의 배수로.
	for u: float in [5.38,6.13]:
		piece(Vector3(u,.095,.384),Vector3(.12,.215,.42),"77726d")
	HareStreetProps.attach(self,[["ac_grid",HareStreetProps.spot(Vector3(5.76,.2,.17),Vector3(1.18,1.18,1.2)),"dedcd4"]])
	for x: float in [5.21,6.31]:
		var pt := to_global(Vector3(x,0,.625))
		edges.append(Vector2(pt.x,pt.z))
	# 셔터부터 찻집 문 앞까지 한 줄로 이어진 녹슨 창살 덮개. 그 동쪽은 시멘트 뚜껑이다.
	for i in 4:
		piece(Vector3(8.3+i,.013,.89),Vector3(.99,.027,.198),"88837b")
	piece(Vector3(3.75,.006,.89),Vector3(8.06,.022,.25),"2c2826")
	for z: float in [.775,1.005]:
		piece(Vector3(3.75,.026,z),Vector3(8.06,.018,.022),"6a5b50")
	for k in 9:
		piece(Vector3(-.27+k*1.005,.026,.89),Vector3(.03,.018,.23),"6a5b50")
	for k in 9:
		piece(Vector3(3.75,.024,.80+.0225*k),Vector3(8.04,.014,.008),["5d4f46","6b5a4e","53473f"][k%3])
	piece(Vector3(8.48,1.33,.102),Vector3(1.36,2.74,.11),DARK)
	for x: float in [8.18,8.78]:
		# 세로로 긴 유리 세 줄이 난 갈색 문짝. 아래는 두 칸 판이다.
		piece(Vector3(x,1.17,.182),Vector3(.57,2.18,.06),"41372f")
		for j in 3:
			piece(Vector3(x+.155*(j-1),1.56,.214),Vector3(.088,1.06,.008),"1d2428")
			for y: float in [1.27,1.56,1.85]:
				piece(Vector3(x+.155*(j-1),y,.220),Vector3(.09,.012,.012),"4a3d32")
		for y: float in [.34,.78]:
			piece(Vector3(x,y,.215),Vector3(.44,.36 if y<.5 else .30,.014),"352c25")
			piece(Vector3(x,y,.222),Vector3(.36,.28 if y<.5 else .22,.012),"463b32")
		piece(Vector3(lerpf(x,8.48,.68),1.18,.29),Vector3(.026,.59,.048),"8f8a80")
	# 벽 밑의 시멘트 바닥
	piece(Vector3(6.,.0,.27),Vector3(12.,.23,.54),"slab")
	piece(Vector3(6.,.0,.67),Vector3(12.,.09,.3),"slab")
	# 문 앞의 잔돌 박은 황토색 디딤판과 양옆으로 이어지는 녹슨 쇠판
	piece(Vector3(8.48,.10,.40),Vector3(1.52,.08,.62),"5d5148")
	for j in 60:
		piece(Vector3(7.76+.0245*j,.141,.13+.55*fposmod(j*.618,1.)),Vector3(.022,.003,.017),["6a5e54","8b8178","5a4f47"][j%3],Basis(Vector3.UP,j*1.1))
	for j in 3:
		HareRowSkin.tread(self,Vector3([7.0,8.48,9.4][j],.048 if j!=1 else .036,.67 if j!=1 else .86),[1.36,1.5,1.0][j],.30 if j!=1 else .24,["6d4538","59382f","644034"][j])
	# 문 위의 어두운 고창과 문 옆의 작은 표찰
	piece(Vector3(8.48,2.47,.182),Vector3(1.16,.30,.03),"1d2428")
	piece(Vector3(8.48,2.30,.20),Vector3(1.24,.05,.05),"41372f")
	piece(Vector3(7.62,1.62,.145),Vector3(.15,.40,.03),"dcdcd6")
	for j in 5:
		letter("山みち茶舗"[j],Vector3(7.62,1.76-.07*j,.163),.055,"3b332c")
	# 소나무 둘레의 붉은 벽돌 바닥
	for j in 15:
		for k in 5:
			piece(Vector3(9.95+.151*j,.082+.0105*(.95+.151*j),.86+.125*k),Vector3(.149,.03,.122),"49352e" if (j+k)%3 else "443029")
	sash(10.78,1.6,1.88,1.56,2,true)
	var pine := preload("res://world/districts/station/PotPine.gd").new()
	add_child(pine)
	pine.position = Vector3(10.36,.2,.50)
	pine.build()
	# 뿌리를 두른 자연석. 크기와 기울기가 제각각이다.
	var stones := []
	for j in 9:
		var turn := Basis(Vector3.UP,j*2.1)*Basis(Vector3.RIGHT,.2*sin(j*3.7))
		stones.append([["xing_rock_a","xing_rock_b","xing_rock_c"][j%3],Transform3D(turn.scaled(Vector3(1.,.9+.3*sin(j*1.3),.9)*.14),Vector3(9.94+.125*j,.13+.02*sin(j*1.9),.70+.05*sin(j*2.7))),["6f685b","5d584e","7a7263"][j%3]])
	stones.append(["ac_slat",HareStreetProps.spot(Vector3(11.30,.11,.24),Vector3(.84,1.4,1.5)),"b4bac2"])
	HareStreetProps.attach(self,stones)
	piece(Vector3(10.45,.13,.42),Vector3(1.02,.2,.5),"4c4033")

## 벽에서 둥글게 내려오는 비닐 차양. 살마다 천이 조금 꺼지고 양 끝이 막혀 있다.
func hood(from: float,to: float) -> void:
	const STEPS := 12
	const TOP := 3.12
	const DROP := .60
	const OUT := .86
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cloth := func(u: float,k: int) -> Vector3:
		var turn := PI*.5*k/STEPS
		var bay := fposmod(u*6.,1.)
		var sag := .018*sin(PI*bay)*sin(2.*turn)
		return Vector3(lerpf(from,to,u),TOP-(DROP-sag)*(1.-cos(turn)),.05+(OUT-sag)*sin(turn))
	for i in 36:
		for k in STEPS:
			var quad := [cloth.call(i/36.,k),cloth.call((i+1)/36.,k),cloth.call(i/36.,k+1),cloth.call((i+1)/36.,k+1)]
			for n: int in [0,1,2,1,3,2]:
				tool.set_smooth_group(0)
				tool.add_vertex(quad[n])
	for u: float in [0.,1.]:
		for k in STEPS:
			tool.set_smooth_group(-1)
			for p: Vector3 in [Vector3(lerpf(from,to,u),TOP-DROP,.05),cloth.call(u,k),cloth.call(u,k+1)]:
				tool.add_vertex(p)
	# 앞자락
	for i in 36:
		var a: Vector3 = cloth.call(i/36.,STEPS)
		var b: Vector3 = cloth.call((i+1)/36.,STEPS)
		var low := Vector3.DOWN*.13
		tool.set_smooth_group(-1)
		for p: Vector3 in [a,b,a+low,b,b+low,a+low]:
			tool.add_vertex(p)
	tool.index()
	tool.generate_normals()
	var vinyl := StandardMaterial3D.new()
	vinyl.albedo_color = Color("176338")
	vinyl.roughness = .30
	vinyl.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = vinyl
	add_child(node)
	for i in 7:
		for k in STEPS:
			span(cloth.call(i/6.,k)+Vector3.UP*.004,cloth.call(i/6.,k+1)+Vector3.UP*.004,.016,.01,"185c36")

func print_shop() -> void:
	piece(Vector3(2.31,4.51,-3.15),Vector3(5.54,9.48,6.39),"rib_white")
	piece(Vector3(2.31,9.29,-3.14),Vector3(5.79,.18,6.89),"555459")
	for j in 77:
		piece(Vector3(-.417+j*.071,4.65,.064),Vector3(.018,9.13,.037),"c3c9c8")
	for y: float in [4.38,7.49]:
		sash(2.25,y,4.51,1.58,4,false,"4a4d50")
	shutter(1.73,3.91,"7b776f")
	piece(Vector3(2.31,.0,.27),Vector3(5.3,.23,.54),"slab")
	piece(Vector3(4.42,1.23,.127),Vector3(.84,2.55,.136),"474b48")
	piece(Vector3(4.42,1.32,.214),Vector3(.685,1.71,.032),"495555")
	hood(-.40,4.72)
	# 2층 유리 안쪽에 붙인 흰 안내지. 푸른 글씨에 아래쪽만 붉은 띠다.
	for j in 2:
		var x := 1.69+1.128*j
		piece(Vector3(x,4.24,.232),Vector3(1.05,1.14,.006),"dfe6ee")
		letter(["印刷","製版"][j],Vector3(x,4.52,.24),.30,"1c3c78")
		letter(["名刺・封筒","帳票・はがき"][j],Vector3(x,4.18,.24),.15,"1c3c78")
		piece(Vector3(x,3.84,.237),Vector3(1.05,.20,.006),"b8505a")
	# 골목 쪽의 흰 옆벽. 길가의 넓은 기둥 뒤로 2층 창이 물러나 어둡고 밑동은 시멘트다.
	piece(Vector3(5.083,4.62,-3.15),Vector3(.02,9.25,6.40),"side_white")
	piece(Vector3(5.10,.24,-3.15),Vector3(.03,.50,6.42),"lime_foot")
	piece(Vector3(5.095,4.35,-2.55),Vector3(.016,2.05,2.3),"2b3035")
	for z: float in [-1.40,-2.55,-3.70]:
		piece(Vector3(5.108,4.35,z),Vector3(.03,2.05,.05),"8d9194")
	piece(Vector3(5.108,3.32,-2.55),Vector3(.05,.05,2.35),"8d9194")
	piece(Vector3(4.80,4.62,.03),Vector3(.52,9.25,.10),"side_white")
	piece(Vector3(4.62,6.88,.55),Vector3(.20,2.0,.92),"d9dee4")
	for side: float in [-1.,1.]:
		for k in 3:
			letter("青坂堂"[k],Vector3(4.62+.109*side,7.44-.56*k,.55),.44,"24406b",side*PI*.5)
	# 인쇄소 동쪽 골목의 회색 계량기와 배선.
	HareStreetProps.attach(self,[["meter_four",HareStreetProps.spot(Vector3(5.075,1.38,-.96),Vector3.ONE,PI*.5),"e6e5de"]])
	for z: float in [-.98,-1.04]:
		tube(rounds,Vector3(5.115,2.77,z),.017,1.35,"b9b8b0")
	piece(Vector3(5.104,3.45,-2.23),Vector3(.06,.065,4.48),"696962")
