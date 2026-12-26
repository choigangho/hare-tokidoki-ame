extends "res://world/districts/east/ShopKit.gd"
## N277 둘레 본통 가게. 남쪽은 과일 가게, 가방 가게, 철판구이집, 자료관이고 북쪽은 흰 타일집과 흰 세로 살집이다.
## 칸 나눔과 높이는 N277 여덟 방향 사진에서 쟀다(눈높이 1.87 m). 상호는 모두 지어냈다. 내민 간판과 가게 앞 물건은 소품 쪽에서 놓는다.
const TIMBER := "503223"
const SIDING := "cbc5b4"
const FASCIA := "c09a68"
const DOOR := "b78c5a"
const TEAL := "46656f"
const OLIVE := "87836f"
const MAUVE := "7f7274"
const LATTICE := "a5382a"
const TILE := "b9b3a8"
const SCREEN := "c6bcab"
var marks: HareMarks

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	scans = MOUTH_SCANS
	marks = HareMarks.new(277)
	marks.name = "MidMarks"
	marks.ground = func(flat: Vector2) -> float: return level(flat,height,known)+.010
	add_child(marks)
	for house: Dictionary in world.houses:
		if house.id=="B2501":
			# 이 구간의 길 높이는 3.25~3.29 m다.
			var whole := face(house,4,3.24)
			# 사진에서 이 집은 옆집보다 층이 낮다(문 높이 약 2.2 m).
			wall.basis.y = Vector3.UP*.87
			griddle()
			wall.basis.y = Vector3.UP
			satchel()
			fruit()
			# 긴 집의 서쪽 끝 4.6 m
			archive(whole)
		elif house.id=="B2498":
			screen_shop(face(house,0,3.36))
		elif house.id=="B2497":
			tile_shop(face(house,0,3.36))
	marks.finish()

func soil(items: Array) -> void:
	for m: Array in items:
		marks.put(m[0],wall*Vector3(m[1],m[2],m[3]),wall.basis.z,Vector2(m[4],m[5]),m[6])

func hem(items: Array) -> void:
	for m: Array in items:
		marks.strip(m[0],PackedVector3Array([wall*Vector3(m[1],m[3],m[4]),wall*Vector3(m[2],m[3],m[4])]),wall.basis.z,m[5],m[6])

# 두께가 있는 굽은 널. 가운데 c, 반지름 r0~r1, 각도 a0~a1(도).
func arch(c: Vector3,r0: float,r1: float,a0: float,a1: float,deep: float,tint: String,skin := "wood",steps := 14) -> void:
	var paint := Color(tint)
	var seed := dice.randf()
	for i in steps:
		var s := deg_to_rad(lerpf(a0,a1,float(i)/steps))
		var e := deg_to_rad(lerpf(a0,a1,float(i+1)/steps))
		var p := Vector3(cos(s),sin(s),0)
		var q := Vector3(cos(e),sin(e),0)
		var up := Vector3(0,0,deep)
		var u0 := s*r1
		var u1 := e*r1
		quad(skin,[c+p*r0+up,c+p*r1+up,c+q*r1+up,c+q*r0+up],[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],
			[Vector2(u0,0),Vector2(u0,r1-r0),Vector2(u1,r1-r0),Vector2(u1,0)],paint,seed)
		quad(skin,[c+p*r1+up,c+p*r1,c+q*r1,c+q*r1+up],[p,p,q,q],[Vector2(u0,0),Vector2(u0,deep),Vector2(u1,deep),Vector2(u1,0)],paint,seed)
		if r0>.01:
			quad(skin,[c+p*r0,c+p*r0+up,c+q*r0+up,c+q*r0],[-p,-p,-q,-q],[Vector2(u0,0),Vector2(u0,deep),Vector2(u1,deep),Vector2(u1,0)],paint.darkened(.2),seed)

# 비스듬히 겹친 살. 사이로 어두운 속이 보인다.
func louvres(x0: float,x1: float,y0: float,y1: float,z: float,tint: String,pitch := .045,deep := .032) -> void:
	patch("plain",Vector3(x0,y0,z-.004),Vector3(x1-x0,0,0),Vector3(0,y1-y0,0),Color("15120f"),.6)
	var count := int((y1-y0)/pitch)
	var tilt := Basis(Vector3.RIGHT,.62)
	for i in count:
		solid("wood",(x0+x1)*.5,y0+(i+.5)*(y1-y0)/count,z+deep*.5,x1-x0,pitch*.86,.007,tint,.001,tilt)

# 이음매가 보이는 큰 타일
func tiles(area: Array,z: float,tint: String,holes := [],size := Vector2(.86,.74),skin := "tile",dulled := 0.) -> void:
	var base := Color(tint)
	for c: Array in open_columns(area,holes):
		patch("plain",Vector3(c[0],c[2],z-.003),Vector3(c[1]-c[0],0,0),Vector3(0,c[3]-c[2],0),Color("4f4a40"),.8)
		for i in range(floori((c[0]-area[0])/size.x),ceili((c[1]-area[0])/size.x)):
			for j in range(floori((c[2]-area[2])/size.y),ceili((c[3]-area[2])/size.y)):
				var x0 := maxf(c[0],area[0]+i*size.x+.004)
				var x1 := minf(c[1],area[0]+(i+1)*size.x-.004)
				var y0 := maxf(c[2],area[2]+j*size.y+.004)
				var y1 := minf(c[3],area[2]+(j+1)*size.y-.004)
				if x1-x0>.004 and y1-y0>.004:
					patch(skin,Vector3(x0,y0,z),Vector3(x1-x0,0,0),Vector3(0,y1-y0,0),base.darkened(.10*fposmod(sin(i*12.9+j*78.2)*43758.5,1.)),.3,-dulled)

# --- 남쪽: 흰 비늘판벽과 반원 살창, 나무 간판의 철판구이집 ---------------------

func griddle() -> void:
	const L := 11.75
	const R := 15.88
	const C := 13.55
	const F := .10
	var m := (L+R)*.5
	var w := R-L
	begin(2771)
	ledge(L,R,8.1,1.6,.45)
	ledge(C-1.35,C+1.35,3.66,.35,.6)
	shade(L,R,8.1,1.3,.5)
	shade(L,R,2.62,.55,.45)
	var bay := [C-.52,C+.52,3.74,4.98]
	var sides := [[C-1.20,C-.66,3.74,4.56],[C+.66,C+1.20,3.74,4.56]]
	boards([L+.02,R-.02,3.56,8.10],F-.045,SIDING,[bay,sides[0],sides[1]],.112,.013,.035,"plain")
	# 창 셋. 가운데는 위아래 두 짝이고, 가는 살이 가장자리로 몰려 귀퉁이 칸에만 색유리가 들었다.
	for hole: Array in [bay,sides[0],sides[1]]:
		var x: float = (hole[0]+hole[1])*.5
		var hw: float = hole[1]-hole[0]
		var y: float = (hole[2]+hole[3])*.5
		var hh: float = hole[3]-hole[2]
		patch("plain",Vector3(hole[0],hole[2],.010),Vector3(hw,0,0),Vector3(0,hh,0),Color("1b1f20"),.5)
		for s: float in [-.5,.5]:
			solid("wood",x+s*(hw+.03),y,F+.030,.115,hh+.13,.105,TIMBER,.007)
			solid("wood",x+s*hh*.0,y+s*(hh+.03),F+.032,hw+.16,.115,.115,TIMBER,.007)
			solid("wood",x+s*(hw-.10),y,F+.004,.045,hh-.06,.045,"5d3623",.004)
		pane(x,y,F-.012,hw-.08,hh-.08)
		var sashes := [[hole[2]+.04,y-.03],[y+.03,hole[3]-.04]] if hw>.8 else [[hole[2]+.04,hole[3]-.04]]
		if hw>.8:
			solid("wood",x,y,F+.006,hw-.06,.060,.050,"5d3623",.004)
		var left: float = hole[0]+.06
		var right: float = hole[1]-.06
		for sash: Array in sashes:
			var low: float = sash[0]
			var top: float = sash[1]
			for bar: float in [left+.10,right-.10]:
				solid("wood",bar,(low+top)*.5,F-.004,.018,top-low,.026,"5d3623",.003)
			for bar: float in [low+.11,top-.11]:
				solid("wood",x,bar,F-.004,right-left,.018,.026,"5d3623",.003)
			patch("plain",Vector3(left,top-.10,F-.006),Vector3(.09,0,0),Vector3(0,.10,0),Color("a8622c"),.4)
			patch("plain",Vector3(right-.09,low,F-.006),Vector3(.09,0,0),Vector3(0,.10,0),Color("c9b98a"),.4)
	solid("wood",C,3.62,F+.085,2.66,.075,.20,TIMBER,.010)
	solid("wood",C,3.565,F+.055,2.56,.045,.13,"3e2216",.006)
	# 창 위 처마. 세 겹으로 나온다.
	for item: Array in [[5.10,1.52,.10,.17],[5.18,1.76,.075,.27],[5.245,1.94,.055,.36]]:
		solid("wood",C,item[0],F+item[3]*.5-.02,item[1],item[2],item[3],TIMBER,.010)
	for s: float in [-1.,1.]:
		solid("wood",C+s*.64,4.98,F+.10,.075,.20,.17,TIMBER,.012)
	# 반원 살창
	const TOP := 5.28
	arch(Vector3(C,TOP,F-.02),.62,.73,0.,180.,.13,TIMBER,"wood",24)
	arch(Vector3(C,TOP,F-.02),.0,.63,0.,180.,.010,"1a1410","plain",20)
	solid("wood",C,TOP+.31,F+.040,.12,.62,.05,TIMBER,.005)
	for i in 14:
		var y := .035+i*.044
		var half := sqrt(maxf(0.,.62*.62-y*y))
		if half>.09:
			for s: float in [-1.,1.]:
				solid("wood",C+s*(half*.5+.030),TOP+y,F+.018,half-.060,.030,.007,"5a3622",.001,Basis(Vector3.RIGHT,.5))
	# 지붕 밑에서 활처럼 내려와 짧은 기둥에 얹히는 장식 나무(N277 H180)
	for s: float in [-1.,1.]:
		var post := C+s*1.70
		var edge := absf((L if s<0. else R)-post)
		arch(Vector3(C+s*.72,6.42,F-.03),.925,1.045,90. if s<0. else 0.,180. if s<0. else 90.,.075,TIMBER,"wood",16)
		arch(Vector3(post+s*(edge+.02),6.42,F-.03),edge-.05,edge+.05,0. if s<0. else 90.,90. if s<0. else 180.,.070,TIMBER,"wood",10)
		solid("wood",post,6.90,F+.010,.115,2.30,.085,TIMBER,.008)
		solid("wood",post,5.74,F+.018,.150,.075,.12,TIMBER,.018)
		# 기둥 밑동을 꿰고 벽 끝까지 가는 가로대. 창 쪽 끝은 둥글게 깎였다.
		solid("wood",post+s*(edge*.5-.12),5.93,F+.006,edge+.24,.105,.080,TIMBER,.012)
		solid("wood",post-s*.25,5.93,F+.010,.10,.080,.088,TIMBER,.030)
		solid("wood",post,5.65,F+.018,.085,.10,.085,TIMBER,.024)
	solid("wood",m,8.10,F+.02,w,.12,.12,TIMBER,.008)
	for x: float in [L+.05,R-.05]:
		solid("wood",x,5.84,F+.005,.085,4.54,.07,TIMBER,.006)
	# 나무 간판. 널 석 장을 이어 붙였다.
	for i in 3:
		solid("wood",m,2.79+i*.292,F+.055,w-.02,.289,.13,["c39d6a","bb9462","c6a272"][i],.004)
	solid("steel",m,3.515,F+.075,w+.02,.022,.20,"2f2a27",.004)
	solid("wood",m,2.62,F+.035,w-.02,.055,.15,"8d6a45",.006)
	brush_letters("お好み焼ともしび",m-1.62,m+1.68,3.06,F+.125,.62,.055,"d9d7d0")
	done("Griddle_")
	# 유리문 네 짝과 그 안
	const A := 12.62
	const B := 15.36
	const HEAD := 2.52
	inside(A,B,HEAD)
	for x: float in [A-.03,13.18,13.74,14.80,B+.03]:
		solid("wood",x,HEAD*.5,F-.005,.075,HEAD,.085,DOOR,.005)
	solid("wood",(A+B)*.5,HEAD+.015,F-.005,B-A+.13,.09,.09,DOOR,.005)
	solid("wood",(A+B)*.5,.055,F-.005,B-A+.13,.11,.09,"9b7448",.005)
	for item: Array in [[13.78,14.76],[A+.01,13.14]]:
		for x: float in item:
			solid("wood",x,1.28,F+.012,.055,2.32,.040,"c49a66",.004)
	pane((A+B)*.5,HEAD*.5+.05,F-.02,B-A,HEAD-.12)
	solid("wood",15.10,.52,F-.004,.46,.80,.030,"9c6034",.004)
	solid("bare",14.70,1.16,F+.055,.026,.46,.026,"2b2a28",.006)
	for y: float in [.98,1.34]:
		solid("bare",14.70,y,F+.035,.018,.018,.05,"2b2a28",.003)
	solid("plain",m,.0,F+.02,w,.05,.20,"a9a59a",.006)
	# 왼쪽 끝: 회색 세로살 문과 계량기
	patch("plain",Vector3(L,0,.012),Vector3(.86,0,0),Vector3(0,2.62,0),Color("3a3e3d"),.4)
	for i in 8:
		solid("steel",11.86+i*.083,1.13,F-.015,.030,2.24,.030,"8c9493",.004)
	for y: float in [.10,1.12,2.22]:
		solid("steel",12.15,y,F-.030,.66,.035,.022,"7c8483",.003)
	place_prop("meter_square",Vector3(12.10,2.275,F-.025),0.,"dad8ce")
	pipe([Vector3(11.96,2.60,F+.02),Vector3(11.96,2.42,F+.02),Vector3(12.00,2.36,F+.05)],.010,"3a3935")
	pipe([Vector3(12.20,2.27,F+.05),Vector3(12.20,2.10,F+.03),Vector3(12.28,2.02,F+.02)],.007,"2d2c2a")
	# 오른쪽 끝 회색 기둥벽
	patch("mortar",Vector3(B+.06,0,F-.03),Vector3(R-B-.06,0,0),Vector3(0,2.62,0),Color("9b9b93"),.3)
	done("GriddleDoor_")
	soil([["drip",C-1.05,3.58,F+.12,.5,.16,.3],["drip",L+.45,7.6,F-.02,.8,1.2,.3],["drip",R-.45,7.6,F-.02,.8,1.4,.3]])
	hem([["foot",B+.08,R,.0,F-.03,.45,.9]])

# 붓으로 쓴 글씨를 두껍게 깎아 붙인 것처럼. 글자마다 크기와 기울기가 다르고 획이 통통하다.
func brush_letters(words: String,x0: float,x1: float,y: float,z: float,metres: float,deep: float,tint: String) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = .55
	mat.metallic = .15
	var sizes := []
	var total := 0.
	for i in words.length():
		# 한자는 크게, 가나는 작게
		var size: float = (1.16 if words.unicode_at(i)>0x4e00 else .90)*(1.+.10*sin(i*2.7+.6))
		sizes.append(size)
		total += size
	var x := x0
	for i in words.length():
		var part: float = sizes[i]/total*(x1-x0)
		var slant := FontVariation.new()
		slant.base_font = typeface
		slant.variation_transform = Transform2D(Vector2(1.,.05+.05*sin(i*1.9)),Vector2(.13,1.),Vector2.ZERO)
		var mesh := TextMesh.new()
		mesh.font = slant
		mesh.font_size = 48
		mesh.pixel_size = metres*float(sizes[i])/48.
		mesh.depth = deep
		mesh.curve_step = 1.5
		mesh.text = words[i]
		mesh.material = mat
		var turn := Basis(Vector3.BACK,.07*sin(i*4.1+1.))
		var at := Vector3(x+part*.5,y+.045*sin(i*2.3),z+deep*.5)
		for k in 8:
			var a := TAU*k/8.
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.transform = wall*Transform3D(turn,at+Vector3(cos(a)*.030,sin(a)*.018,0)*metres)
			node.visibility_range_end = 60.
			add_child(node)
		x += part

# 유리문 안. 모형은 tools/rooms/griddle.py 가 짓고 빛까지 굽는다.
func inside(a: float,c: float,high: float) -> void:
	var room := HarePeek.new()
	room.name = "GriddleRoom"
	var lamps := PackedVector4Array()
	for z: float in [-1.35,-3.45]:
		for x: float in [.92,1.90]:
			lamps.append(Vector4(x,2.52,z,.62))
	room.build("griddle",Vector2(c-a,high),lamps)
	room.transform = wall*Transform3D(Basis.IDENTITY,Vector3(a,0,.030))
	add_child(room)

# --- 붉은 팔각 살창 기둥, 물결 모양 테를 두른 살창, 청록 셔터 석 짝의 가방 가게 ---

func satchel() -> void:
	const L := 8.32
	const R := 11.75
	const X := 9.42
	const F := .17
	begin(2772)
	ledge(L,R,7.05,2.2,.8)
	ledge(X,R,3.62,.6,.7)
	shade(L,R,7.05,1.0,.45)
	shade(X,R,2.55,.35,.4)
	# 자줏빛 기둥벽
	patch("mortar",Vector3(L+.06,2.62,.30),Vector3(X-L-.08,0,0),Vector3(0,4.4,0),Color(MAUVE),.25)
	for s: float in [0.,1.]:
		var x := L+.06 if s==0. else X-.02
		patch("mortar",Vector3(x,2.62,.0 if s==0. else .30),Vector3(0,0,.30 if s==0. else -.30),Vector3(0,4.4,0),Color(MAUVE).darkened(.12),.3)
	patch("mortar",Vector3(L+.06,2.62,.0),Vector3(X-L-.08,0,0),Vector3(0,0,.30),Color(MAUVE).darkened(.4),.3)
	patch("mortar",Vector3(L,0,F),Vector3(X-L+.02,0,0),Vector3(0,2.64,0),Color("5a4744"),.3)
	for y: float in [3.92,5.72]:
		octagon(Vector3((L+X)*.5+.02,y,.30),.36,.60)
	# 위 벽과 살창
	plaster("mortar",[X,R,5.42,7.05],F-.02,OLIVE)
	louvres(X+.04,R-.04,3.74,5.44,.100,"5a4b3a",.050,.036)
	for i in 2:
		var a := X+.02+i*(R-X-.02)*.5
		scallop(a,a+(R-X-.04)*.5,5.46,F)
	for x: float in [X+.03,(X+R)*.5,R-.03]:
		solid("wood",x,4.52,F-.005,.085,1.72,.060,"857a60",.005)
	# 살창 앞의 가는 난간
	for y: float in [3.86,4.32]:
		pipe([Vector3(X+.04,y,F+.20),Vector3(R-.04,y,F+.20)],.013,"4a4438","steel",8)
	for i in 19:
		var x := X+.08+i*(R-X-.16)/18.
		pipe([Vector3(x,3.74,F+.20),Vector3(x,4.52 if i%6==0 else 4.42,F+.20)],.0075,"4a4438","steel",6)
	for x: float in [X+.10,R-.10]:
		pipe([Vector3(x,3.86,F),Vector3(x,3.86,F+.20)],.010,"4a4438","steel",6)
	# 상호 띠
	solid("plain",(X+R)*.5,3.12,F+.08,R-X-.01,.98,.24,"8b8874",.012)
	solid("steel",(X+R)*.5,3.63,F+.10,R-X+.01,.030,.30,"5f5b4c",.005)
	solid("steel",(X+R)*.5,2.62,F+.09,R-X+.01,.035,.24,"5f5b4c",.005)
	cut_letters("ミナカミ",R-.78,3.02,F+.205,.30,.030,"e6e3d8",.02,.018)
	cut_letters("かばん",R-1.72,3.28,F+.205,.150,.012,"b2402f",.0,.014)
	done("Satchel_")
	for i in 3:
		var w := (R-X-.10)/3.
		roller(X+.07+i*w,w-.05,-.02,2.56,F-.02,TEAL,"9a988c",.007)
	solid("plain",(X+R)*.5,1.02,F+.002,R-X-.16,.040,.014,"b9b7ac",.003)
	solid("plain",(X+R)*.5,-.02,F+.01,R-X,.07,.16,"77746a",.006)
	solid("steel",(X+R)*.5,2.585,F+.015,R-X-.02,.075,.13,"5f5b4c",.004)
	done("SatchelShutter_")
	soil([["rust",X+.07,1.0,F+.04,.14,.6,.7],["rust",X+.85,.70,F+.02,.18,.5,.6],["drip",X+.9,7.0,F-.02,1.1,1.5,.6],["drip",R-.5,7.0,F-.02,.9,1.2,.5],
		["drip",(L+X)*.5,5.05,.30,.7,.5,.6],["drip",(L+X)*.5,3.26,.30,.7,.5,.6],["drip",X+.6,2.62,F+.0,.7,.45,.4]])
	hem([["foot",L+.02,X,.0,F,.55,1.]])

# 여덟모 창에 끼운 붉은 격자
func octagon(c: Vector3,half_w: float,half_h: float) -> void:
	var cut := half_w*.45
	var ring := [Vector2(-half_w+cut,-half_h),Vector2(half_w-cut,-half_h),Vector2(half_w,-half_h+cut),Vector2(half_w,half_h-cut),
		Vector2(half_w-cut,half_h),Vector2(-half_w+cut,half_h),Vector2(-half_w,half_h-cut),Vector2(-half_w,-half_h+cut)]
	for i in 8:
		var a: Vector2 = ring[i]
		var e: Vector2 = ring[(i+1)%8]
		quad("plain",[c+Vector3(0,0,.004),c+Vector3(a.x,a.y,.004),c+Vector3(e.x,e.y,.004),c+Vector3(0,0,.004)],[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],
			[Vector2.ZERO,a,e,Vector2.ZERO],Color("6e2219"))
		var m := (a+e)*.5
		var d := e-a
		solid("wood",c.x+m.x,c.y+m.y,c.z+.018,d.length()+.03,.055,.050,"5b4a47",.006,Basis(Vector3.BACK,d.angle()))
	var span_at := func(t: float,flat: float,tall_half: float) -> float:
		return tall_half-maxf(0.,absf(t)-(flat-cut))
	for i in range(-3,4):
		var x := i*half_w*2./8.
		solid("wood",c.x+x,c.y,c.z+.014,.014,2.*float(span_at.call(x,half_w,half_h))-.03,.014,LATTICE,.002)
	for i in range(-6,7):
		var y := i*half_h*2./14.
		solid("wood",c.x,c.y+y,c.z+.020,2.*float(span_at.call(y,half_h,half_w))-.03,.014,.012,LATTICE,.002)

# 아래가 물결처럼 들고 나는 가림널
func scallop(x0: float,x1: float,y: float,z: float) -> void:
	var steps := 28
	var drop := func(t: float) -> float: return .10+.24*pow(absf(cos(t*PI)),1.6)+.05*absf(sin(t*PI*4.))
	var paint := Color("8b8064")
	for i in steps:
		var a := float(i)/steps
		var e := float(i+1)/steps
		var xa := lerpf(x0,x1,a)
		var xe := lerpf(x0,x1,e)
		var ya: float = y-drop.call(a)
		var ye: float = y-drop.call(e)
		quad("wood",[Vector3(xa,ya,z+.03),Vector3(xe,ye,z+.03),Vector3(xe,y,z+.03),Vector3(xa,y,z+.03)],[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],
			[Vector2(xa,ya),Vector2(xe,ye),Vector2(xe,y),Vector2(xa,y)],paint,.3)
		var n := Vector3(ye-ya,-(xe-xa),0).normalized()
		quad("wood",[Vector3(xa,ya,z),Vector3(xe,ye,z),Vector3(xe,ye,z+.03),Vector3(xa,ya,z+.03)],[n,n,n,n],
			[Vector2(xa,0),Vector2(xe,0),Vector2(xe,.03),Vector2(xa,.03)],paint.darkened(.3),.3)

# --- 푸른 셔터와 좁은 널 간판, 위층 유리창 줄의 과일 가게 ---------------------

# 높이는 N269 남쪽 사진에서 바닥선을 기준으로 쟀다. 왼쪽 끝의 좁은 셔터 한 장은 세로 간판에 가려 있다(N269 H225).
func fruit() -> void:
	const L := 4.99
	const R := 8.32
	const F := .16
	const POST := .26
	const GREY := "857c69"
	var m := (L+R)*.5
	var w := R-L
	var right := R-POST
	begin(2773)
	ledge(L,R,7.05,1.8,.8)
	ledge(L,right,4.79,.35,.8)
	shade(L,R,7.05,1.0,.45)
	shade(L,right,4.79,.40,.6)
	shade(L,right,2.12,.35,.45)
	# 양쪽 기둥과 가로보
	solid("mortar",R-POST*.5,3.52,F-.05,POST,7.06,.20,GREY,.012)
	solid("mortar",L+.06,3.52,F-.05,.12,7.06,.20,GREY,.012)
	solid("mortar",(L+right)*.5,4.955,F-.03,right-L,.33,.20,GREY,.012)
	solid("wood",(L+right)*.5,5.14,F-.01,right-L,.045,.13,"675b47",.005)
	# 위쪽의 가는 대나무빛 널
	patch("wood",Vector3(L+.12,5.12,.03),Vector3(right-L-.12,0,0),Vector3(0,1.90,0),Color("4d3a24"),.4)
	var x := L+.12
	var tones := ["7a532c","865d33","6c4926","8f683a","755028"]
	while x<right-.01:
		var stop := minf(right,x+dice.randf_range(.050,.072))
		solid("wood",(x+stop)*.5,6.08,.055+dice.randf_range(0.,.006),stop-x-.004,1.86,.030,tones[dice.randi()%5],.005)
		x = stop
	# 뿌연 유리창 줄
	var low := 2.98
	patch("plain",Vector3(L+.12,low,.030),Vector3(right-L-.12,0,0),Vector3(0,4.79-low,0),Color("6b6355"),.4)
	frame((L+.12+right)*.5,(low+4.79)*.5,F-.075,right-L-.20,4.79-low-.08,[.27,.52,.76],"8f8671","wood",.045,[.52])
	# 쇠 난간: 엇갈린 마름모 살
	const IRONS := "3c352a"
	var out := F+.20
	for y: float in [3.00,3.86,3.93]:
		pipe([Vector3(L+.10,y,out),Vector3(right+.06,y,out)],.012 if y<3.9 else .016,IRONS,"steel",8)
	for s: float in [L+.10,(L+right)*.5,right+.06]:
		pipe([Vector3(s,2.96,out),Vector3(s,3.95,out)],.013,IRONS,"steel",8)
	for s: float in [L+.12,right+.05]:
		for y: float in [3.00,3.93]:
			pipe([Vector3(s,y,F-.04),Vector3(s,y,out)],.011,IRONS,"steel",6)
	for lean: float in [-1.,1.]:
		var start := L-.32
		while start<right+.40:
			# 난간 양 끝을 넘는 살은 끝에서 자른다.
			var from := 0.
			var to := 1.
			var end := start+lean*.42
			for side: float in [L+.10,right+.06]:
				var t := (side-start)/(end-start)
				if (start<side)==(side<(L+right)*.5) and (end<side)==(side<(L+right)*.5):
					from = 2.
				elif t>0. and t<1.:
					if (start<side)==(side<(L+right)*.5):
						from = maxf(from,t)
					else:
						to = minf(to,t)
			if from<to:
				pipe([Vector3(lerpf(start,end,from),lerpf(3.00,3.86,from),out+lean*.006),Vector3(lerpf(start,end,to),lerpf(3.00,3.86,to),out+lean*.006)],.0055,IRONS,"steel",5)
			start += .125
	# 난간 앞에 매단 주황 등 셋
	for ball: Array in [[L+.62,3.42],[L+1.50,3.36],[R-.52,3.33]]:
		pipe([Vector3(ball[0],3.93,out+.02),Vector3(ball[0],ball[1]+.10,out+.13)],.004,"2c2721","steel",5)
		orange(Vector3(ball[0],ball[1],out+.13),.112,"b58235")
	done("Fruit_")
	# 가는 널을 이은 간판. 아래 끝은 들쭉날쭉하다.
	x = L+.04
	while x<right+.02:
		var stop := minf(right+.03,x+dice.randf_range(.045,.085))
		var drop := dice.randf_range(0.,.035)
		solid("wood",(x+stop)*.5,2.54-drop*.5,F+.050+dice.randf_range(0.,.008),stop-x-.004,.84-drop,.030,["9c7a50","8f6b43","a58559","88653f"][dice.randi()%4],.004)
		x = stop
	solid("wood",(L+right)*.5,2.54,F+.018,right-L-.04,.74,.030,"4a3826",.004)
	cut_letters("くだもの",m-.62,2.62,F+.078,.26,.022,"3f5a35",.02,.014)
	cut_letters("日和",m+.50,2.56,F+.078,.32,.030,"e9e4d6",.03,.020)
	done("FruitSign_")
	roller(L+.13,.30,-.02,2.09,F-.04,"466572","4a4840",.008)
	var sw := (right-L-.48)/3.
	for i in 3:
		roller(L+.48+i*sw,sw-.05,-.02,2.09,F-.04,"466572","4a4840",.008)
	solid("plain",L+.48+sw*1.5,.80,F-.018,sw-.06,.055,.014,"b3b1a5",.003)
	solid("steel",(L+right)*.5,2.115,F-.01,right-L,.06,.12,"4a4236",.005)
	solid("plain",m,-.02,F+.01,w,.07,.16,"77746a",.006)
	done("FruitShutter_")
	fruit_plate(R)
	soil([["rust",L+.22,.60,F+.01,.14,.45,.8],["rust",L+1.1,1.4,F+.0,.16,.6,.5],["drip",R-.13,4.6,F+.055,.24,1.4,.5],["drip",L+1.0,4.80,F+.075,1.0,.3,.5],["drip",R-.13,1.9,F+.055,.24,.9,.5]])
	hem([["cap",L,right,5.13,F+.02,.5,.7],["foot",right,R,.0,F+.055,.4,.8]])

# 감귤 모양의 둥근 등
func orange(c: Vector3,r: float,tint: String) -> void:
	const AROUND := 14
	const UP := 8
	var spot := func(i: int,k: int) -> Vector3:
		var a := PI*k/UP
		var t := TAU*i/AROUND
		return Vector3(sin(a)*sin(t),cos(a)*.93,sin(a)*cos(t))
	for k in UP:
		for i in AROUND:
			var n: Array = [spot.call(i,k+1),spot.call(i+1,k+1),spot.call(i+1,k),spot.call(i,k)]
			quad("plain",n.map(func(v: Vector3) -> Vector3: return c+v*r),n.map(func(v: Vector3) -> Vector3: return v.normalized()),
				n.map(func(v: Vector3) -> Vector2: return Vector2(v.x+v.z,v.y)*r),Color(tint),.3)
	solid("wood",c.x,c.y+r*.95,c.z,.03,.03,.03,"4a4326",.006)

# 이웃 가방 가게 쪽으로 내민 연둣빛 작은 간판. 위에는 귤나무 화분 모양을 얹었다.
func fruit_plate(at: float) -> void:
	const OUT := .78
	const FROM := .24
	solid("plain",at,2.94,FROM+OUT*.5,.090,.46,OUT,"9cc096",.008)
	for y: float in [2.72,3.16]:
		solid("steel",at,y,FROM+OUT*.5,.100,.022,OUT+.01,"6f8a68",.004)
	solid("wood",at,3.215,FROM+OUT*.5,.13,.075,OUT-.06,"b07a4c",.008)
	solid("wood",at,3.285,FROM+OUT*.42,.11,.050,OUT*.55,"a56f45",.008)
	for item: Array in [[.26,.055],[.40,.060],[.55,.050]]:
		orange(Vector3(at-.035,3.345,FROM+item[0]),item[1],"c07f33")
	for i in 9:
		var turn := Basis(Vector3.UP,dice.randf()*TAU)*Basis(Vector3.RIGHT,dice.randf_range(.3,1.1))
		solid("plain",at+dice.randf_range(-.04,.04),3.36+dice.randf()*.05,FROM+.18+i*.055,.045,.006,.095,["4c6a34","5b7a3c","405a2e"][i%3],.002,turn)
	for y: float in [2.80,3.08]:
		pipe([Vector3(at,y,.0),Vector3(at,y,FROM+.02)],.014,"5f5b4c","steel",8)
	var kept := wall
	for side: float in [-1.,1.]:
		wall = kept*Transform3D(Basis(Vector3.UP,side*PI*.5),Vector3(at+side*.046,0,FROM+OUT*.5))
		cut_letters("くだもの",-.08,3.03,0.,.150,.006,"23402c",.0,.012)
		cut_letters("日和",.14,2.84,0.,.165,.006,"23402c",.02,.012)
	wall = kept
	done("FruitPlate_")

# --- 자료관: 검은 기와 차양, 흰 벽의 살창 셋, 갈색 세로 살 --------------------

func archive(whole: float) -> void:
	const W := 4.6
	const F := .10
	wall.origin += wall.basis.x*(whole-W)
	wall.origin.y = 2.98
	begin(2774)
	ledge(0.,W,6.22,1.2,.5)
	shade(0.,W,6.37,1.3,.62)
	shade(0.,W,2.68,.6,.5)
	var holes := []
	for i in 3:
		holes.append([.62+i*1.34,1.50+i*1.34,4.30,5.84])
	plaster("mortar",[.0,W,3.96,6.80],F-.02,"d2cec1",holes,.06)
	for hole: Array in holes:
		var c: float = (hole[0]+hole[1])*.5
		var y: float = (hole[2]+hole[3])*.5
		var hh: float = hole[3]-hole[2]
		for s: float in [-1.,1.]:
			solid("wood",c+s*.475,y,F+.012,.075,hh+.12,.075,"4d3529",.006)
			solid("wood",c,y+s*(hh*.5+.035),F+.014,1.03,.075,.085,"4d3529",.006)
			# 짝마다 비스듬한 살, 가운데를 가르는 띠
			var a := c-.42 if s<0 else c+.015
			louvres(a+.035,a+.370,hole[2]+.04,hole[3]-.04,.040,"5b5244",.043,.030)
			for px: float in [a+.018,a+.387]:
				solid("wood",px,y,.072,.036,hh-.02,.034,"b3a992",.004)
			for t: float in [.0,.33,.66,1.]:
				solid("wood",a+.2025,lerpf(hole[2]+.022,hole[3]-.022,t),.074,.34,.034,.030,"b3a992",.004)
		solid("wood",c,hole[2]-.085,F+.06,1.16,.045,.17,"3a2217",.006)
	for px: float in [.045,W-.045]:
		solid("wood",px,5.38,F+.01,.09,2.76,.09,"3a2217",.006)
	solid("wood",W*.5,6.75,F+.02,W,.10,.11,"3a2217",.006)
	# 앞에 덧댄 가는 세로 살
	patch("plain",Vector3(.0,2.66,F-.02),Vector3(W,0,0),Vector3(0,1.36,0),Color("1c1410"),.5)
	var count := 64
	for i in count:
		solid("wood",.036+i*(W-.072)/(count-1.),3.34,F+.030,.040,1.38,.055,["67503d","5c4635","705845"][(i*7)%3],.004)
	for y: float in [2.70,4.01]:
		solid("wood",W*.5,y,F+.035,W+.02,.075,.10,"4b3627",.006)
	# 살 위에 단 작은 등 받침
	for i in 4:
		pipe([Vector3(.66+i*1.1,4.06,F+.05),Vector3(.66+i*1.1,4.14,F+.16),Vector3(.66+i*1.1,4.10,F+.27)],.011,"2c2a28","steel",8)
		solid("steel",.66+i*1.1,4.08,F+.28,.11,.045,.055,"2c2a28",.008)
	eaves(W)
	done("Archive_")
	# 아래층: 게시판 벽, 안으로 어두운 문간, 밝은 나무 판
	patch("mortar",Vector3(.10,0,.030),Vector3(1.86,0,0),Vector3(0,2.68,0),Color("a88f6c"),.3)
	patch("plain",Vector3(1.96,0,.016),Vector3(1.26,0,0),Vector3(0,2.68,0),Color("14100e"),.4)
	for px: float in [.06,1.98,3.22,W-.05]:
		solid("wood",px,1.33,F-.005,.11,2.70,.12,"38241a",.007)
	solid("wood",W*.5,2.61,F-.005,W,.12,.11,"38241a",.007)
	# 문간 안에 반쯤 열린 살문
	for i in 9:
		solid("wood",2.09+i*.062,1.30,.040,.018,2.40,.018,"4d3324",.002)
	for y: float in [.12,.86,1.62,2.46]:
		solid("wood",2.33,minf(y,2.42),.048,.54,.040,.020,"4d3324",.003)
	solid("wood",2.60,2.50,.058,1.18,.055,.05,"38241a",.004)
	solid("wood",3.90,1.28,F-.030,1.22,2.54,.035,"a8703f",.006)
	for y: float in [.08,2.52]:
		solid("wood",3.90,y,F-.004,1.24,.06,.045,"8a572f",.005)
	solid("mortar",W*.5,.03,F+.02,W,.10,.20,"8b867a",.010)
	# 이름을 새긴 나무판
	solid("wood",2.90,3.24,F+.085,1.24,.46,.045,"96562f",.010)
	for s: float in [-1.,1.]:
		solid("wood",2.90,3.24+s*.215,F+.112,1.24,.030,.022,"6d3a1f",.004)
		solid("wood",2.90+s*.605,3.24,F+.112,.030,.42,.022,"6d3a1f",.004)
	cut_letters("汐見ことば資料館",2.90,3.22,F+.108,.125,.010,"2b1a12",.0,.010)
	poster_box(4.06)
	done("ArchiveFoot_")
	soil([["drip",.30,4.75,F-.02,.4,.5,.4],["drip",2.0,4.75,F-.02,.4,.5,.4],["drip",W-.35,4.75,F-.02,.4,.5,.4]])
	hem([["foot",.12,1.95,.05,.030,.5,.9]])

# 문간 오른쪽의 나무 함. 앞에 전시 안내지를 붙였다(그림은 지어냄).
func poster_box(x: float) -> void:
	const W := .66
	const Z := .10
	const DEEP := .26
	solid("wood",x,1.10,Z+DEEP*.5,W,1.92,DEEP,"a06a3e",.010)
	solid("wood",x,2.075,Z+DEEP*.5,W+.03,.030,DEEP+.03,"8a572f",.005)
	solid("steel",x,.13,Z+DEEP*.5,W-.06,.10,DEEP-.04,"3a342c",.004)
	var face_z := Z+DEEP
	# [가로, 높이, 폭, 키, 바탕, 그림]
	for sheet: Array in [[-.06,1.66,.34,.48,"c9d3dc","5f82a6"],[-.09,1.12,.26,.36,"ddd6cd","b98f8a"],[.16,1.10,.18,.26,"e0dccf","8b9a80"]]:
		solid("plain",x+sheet[0],sheet[1],face_z+.003,sheet[2],sheet[3],.004,sheet[4],.001)
		solid("plain",x+sheet[0],sheet[1]+sheet[3]*.12,face_z+.006,sheet[2]*.78,sheet[3]*.46,.003,sheet[5],.001)
		for i in 3:
			solid("plain",x+sheet[0]-.02,sheet[1]-sheet[3]*(.20+i*.09),face_z+.006,sheet[2]*(.62-.10*i),.012,.002,"4b4a48",.0005)
	solid("steel",x-.07,.66,face_z+.004,.26,.13,.012,"2b2a28",.003)
	solid("steel",x+.24,1.62,face_z+.006,.05,.10,.014,"26282a",.003)

# 물결 기와를 얹은 차양. 골마다 둥근 등이 솟고 석 줄이 겹친다.
func eaves(w: float) -> void:
	const STEP := .215
	const PER := 8
	var tint := Color("4b4d50")
	var down := Vector3(0,-.94,.34).normalized()
	var out := Vector3(0,.34,.94).normalized()
	var top := Vector3(0,6.80,.14)
	var count := roundi((w+.16)/STEP)
	var step := (w+.16)/count
	for row in 3:
		for i in count:
			var tone := tint.darkened(.12*dice.randf())
			for k in PER:
				var t0 := float(k)/PER
				var t1 := float(k+1)/PER
				var wave := func(t: float) -> float: return .034*sin(t*TAU)+(.012 if t>.5 else 0.)*sin(t*TAU)
				var x0 := -.08+(i+t0)*step
				var x1 := -.08+(i+t1)*step
				var a := top+down*(row*.285)+out*.016
				var e := top+down*(row*.285+.315)+out*.040
				var h0: float = wave.call(t0)
				var h1: float = wave.call(t1)
				var n0 := (out-Vector3.RIGHT*cos(t0*TAU)*.95).normalized()
				var n1 := (out-Vector3.RIGHT*cos(t1*TAU)*.95).normalized()
				quad("plain",[Vector3(x0,0,0)+e+out*h0,Vector3(x1,0,0)+e+out*h1,Vector3(x1,0,0)+a+out*h1,Vector3(x0,0,0)+a+out*h0],[n0,n1,n1,n0],
					[Vector2(x0,0),Vector2(x1,0),Vector2(x1,.3),Vector2(x0,.3)],tone.darkened(.35*(.5-.5*sin((t0+t1)*.5*TAU))))
				# 앞 끝의 두께
				quad("plain",[Vector3(x0,0,0)+e+out*(h0-.026),Vector3(x1,0,0)+e+out*(h1-.026),Vector3(x1,0,0)+e+out*h1,Vector3(x0,0,0)+e+out*h0],[down,down,down,down],
					[Vector2(x0,0),Vector2(x1,0),Vector2(x1,.02),Vector2(x0,.02)],tone.darkened(.45))
	# 처마 밑 판과 서까래
	var low := top+down*.86
	quad("wood",[Vector3(-.06,top.y-.10,.10),Vector3(w+.06,top.y-.10,.10),Vector3(w+.06,low.y-.035,low.z-.02),Vector3(-.06,low.y-.035,low.z-.02)],
		[-out,-out,-out,-out],[Vector2(0,0),Vector2(w,0),Vector2(w,.8),Vector2(0,.8)],Color("38271c"),.4)
	for i in 11:
		var px := .06+i*(w-.12)/10.
		solid("wood",px,(top.y+low.y)*.5-.10,(top.z+low.z)*.5-.01,.050,.055,.80,"3d2a1e",.004,Basis(Vector3.RIGHT,atan2(.94,.34)))
	solid("wood",w*.5,low.y-.045,low.z-.02,w+.14,.075,.035,"33231a",.005)

# --- 북쪽: 흰 세로 살을 두른 2층과 셔터 두 짝 -------------------------------

func screen_shop(w: float) -> void:
	const F := .10
	begin(2498)
	ledge(0.,w,7.05,2.0,.7)
	ledge(0.,w,4.12,.7,.6)
	shade(0.,w,7.05,1.1,.45)
	shade(0.,w,2.95,.4,.45)
	plaster("mortar",[-.02,w+.02,2.90,7.05],F-.02,"c9c5b8")
	patch("plain",Vector3(.06,4.30,F-.005),Vector3(w-.12,0,0),Vector3(0,2.16,0),Color("77746a"),.5)
	var count := int((w-.24)/.135)
	for i in count+1:
		solid("steel",.12+i*(w-.24)/count,5.38,F+.115,.052,2.16,.105,SCREEN,.005)
	for item: Array in [[4.27,.12,.25],[6.50,.13,.25]]:
		solid("steel",w*.5,item[0],F+.115,w-.08,item[1],item[2],SCREEN,.008)
	for y: float in [4.95,5.80]:
		solid("steel",w*.5,y,F+.045,w-.12,.045,.035,"b5b2a7",.004)
	# 띠 벽과 붉은 갈색 보
	solid("plain",w*.5,3.72,F+.02,w,.78,.09,"dad7cc",.008)
	solid("wood",w*.5,3.19,F+.06,w+.02,.28,.17,"7a3d27",.010)
	solid("steel",w*.5,3.345,F+.08,w+.02,.022,.22,"4e4a42",.004)
	for x: float in [.10,w-.24]:
		solid("mortar",x,1.52,F-.005,.20,3.06,.10,"d0ccc0",.010)
	# 홈통. 위에는 깔때기 받이가 있다.
	var gx := w-.07
	solid("steel",gx,6.36,F+.13,.26,.20,.22,"b9ab88",.030)
	solid("steel",gx,6.20,F+.12,.16,.16,.15,"b9ab88",.030)
	pipe([Vector3(gx,6.14,F+.12),Vector3(gx,5.90,F+.12),Vector3(gx,5.70,F+.07),Vector3(gx,.10,F+.07)],.044,"b9ab88","steel",12)
	for i in 6:
		clip(gx,.6+i*.95,F+.02,.044,"8d8268")
	done("Screen_")
	var sw := (w-.60)*.5
	for i in 2:
		roller(.24+i*(sw+.03),sw-.03,.0,3.02,F-.02,"c3b8a8","8f877a",.006)
	solid("plain",w*.5,-.03,F+.01,w,.09,.16,"8e8a7e",.008)
	done("ScreenShutter_")
	soil([["rust",.30,.62,F+.03,.15,.5,.7],["drip",.6,7.0,F-.02,1.,1.2,.5],["drip",w-.8,4.18,F+.065,.8,.8,.5],["rust",gx,1.5,F+.12,.12,.5,.6]])
	hem([["cap",0.,w,4.10,F+.066,.5,.6]])

# --- 북쪽: 윤나는 흰 타일을 붙인 앞면. 셔터는 한 뼘 안으로 들어가 있다 --------

func tile_shop(w: float) -> void:
	const OUT := .34
	const BACK := .03
	const HEAD := 3.16
	begin(2497)
	ledge(0.,w,7.05,1.4,.45)
	ledge(0.,w,HEAD,.4,.3)
	shade(0.,w,7.05,.9,.4)
	# 셔터 자리: 왼쪽 좁은 칸, 가운데 넓은 두 짝. 기둥은 타일 두께만큼 나온다.
	var side := [.46,1.24,-.02,2.66]
	var wide := [1.52,w-.34,-.02,HEAD]
	tiles([.0,w,-.02,7.05],OUT,TILE,[side,wide],Vector2(.80,.78),"gloss")
	for hole: Array in [side,wide]:
		for s in 2:
			var x: float = hole[s]
			patch("tile",Vector3(x,hole[2],OUT if s==0 else BACK),Vector3(0,0,(BACK-OUT) if s==0 else (OUT-BACK)),Vector3(0,hole[3]-hole[2],0),Color(TILE).darkened(.06),.3)
		patch("tile",Vector3(hole[0],hole[3],BACK),Vector3(hole[1]-hole[0],0,0),Vector3(0,0,OUT-BACK),Color(TILE).darkened(.35),.3)
		# 안쪽 바닥의 작은 타일
		porch(hole[0],hole[1],BACK,OUT)
	for s: float in [0.,1.]:
		var x := 0. if s==0. else w
		patch("tile",Vector3(x,-.02,0. if s==0. else OUT),Vector3(0,0,OUT if s==0. else -OUT),Vector3(0,7.07,0),Color(TILE).darkened(.10),.5)
	solid("steel",w*.5,7.06,OUT*.5,w+.04,.05,OUT+.06,"8d8b83",.006)
	done("TileShop_")
	# 셔터 집과 두 짝 사이의 기둥
	roller(side[0]+.05,side[1]-side[0]-.10,.0,2.64,BACK+.02,"b9ab93","9c917f",.010,.074,.5)
	var half: float = (wide[1]-wide[0])*.5
	for i in 2:
		roller(wide[0]+.05+i*half,half-.10,.0,2.86,BACK+.02,"c5b9a4","b3a896",.008,.082,.6)
		# 말려 올라간 위쪽은 볕을 덜 받아 칠이 짙게 남았다.
		roller(wide[0]+.05+i*half,half-.10,2.87,HEAD-.01,BACK+.012,"9d9382","b3a896",.0,.058,.5)
	solid("steel",(wide[0]+wide[1])*.5,HEAD*.5,BACK+.055,.085,HEAD,.055,"b3aa98",.006)
	# 비상 정지 단추 상자 둘
	for item: Array in [[(wide[0]+wide[1])*.5,BACK+.10],[1.38,OUT+.012]]:
		solid("plain",item[0],1.36,item[1],.075,.26,.035,"8f9490",.006)
		solid("plain",item[0],1.45,item[1]+.022,.030,.030,.022,"b3281f",.007)
		solid("plain",item[0],1.31,item[1]+.019,.050,.10,.006,"e4e1d6",.002)
	# 파란 문패와 떼다 남은 테이프
	solid("plain",w-.17,1.92,OUT+.004,.085,.050,.006,"3d8aa0",.002)
	done("TileShutter_")
	soil([["paper",1.38,2.02,OUT,.13,.12,.6],["paper",w-.17,2.42,OUT,.14,.13,.6],
		["paper",.22,1.95,OUT,.16,.15,.6],["drip",w*.35,7.0,OUT,1.1,1.0,.28],["rust",(wide[0]+wide[1])*.5,1.16,BACK+.09,.13,.40,.8]])
	hem([["foot",.02,.44,.0,OUT,.35,.6],["foot",1.26,1.50,.0,OUT,.35,.6],["foot",w-.32,w,.0,OUT,.35,.6]])
	# 간판을 떼고 남은 못구멍과 둘레의 녹(N277 H000). [벽 너비에서의 자리, 높이, 녹이 번진 크기]
	for hole: Array in [[.06,3.62,.05],[.17,3.98,.04],[.24,3.44,.07],[.335,3.60,.10],[.340,3.50,.12],[.39,4.62,.04],[.45,3.72,.07],[.50,3.80,.05],
		[.57,4.22,.06],[.60,4.05,.05],[.66,3.55,.05],[.71,4.74,.05],[.76,3.40,.05],[.80,4.10,.07],[.86,3.78,.05],[.91,4.36,.08],[.94,3.50,.05],[.965,4.92,.06]]:
		solid("steel",w*hole[0],hole[1],OUT+.001,.013,.013,.004,"33261c",.003)
		speck(w*hole[0],hole[1],OUT,Vector2.ONE*hole[2],.8)
	done("TileNails_")
	# 기둥에 뭉쳐 남은 접착제와 녹. 오른쪽은 셔터를 마주 보는 안쪽 면에 있다.
	for spot: Array in [[2.62,.13,.15],[2.12,.17,.24],[1.74,.12,.13]]:
		speck(1.38,spot[0],OUT,Vector2(spot[1],spot[2]),1.8)
	for spot: Array in [[2.52,.13,.17],[2.36,.05,.05],[2.10,.12,.14],[1.98,.12,.17],[1.44,.13,.18],[1.27,.11,.22]]:
		speck(w-.34,spot[0],.19,Vector2(spot[1],spot[2]),1.8,-wall.basis.x.normalized())

# 셔터 앞 문간 바닥: 때가 앉은 갈색 타일 두 줄
func porch(x0: float,x1: float,back: float,front: float) -> void:
	patch("old",Vector3(x0,.030,front),Vector3(x1-x0,0,0),Vector3(0,0,back-front),Color("7d7060"),.3)
	patch("old",Vector3(x0,-.05,front),Vector3(x1-x0,0,0),Vector3(0,.08,0),Color("978773"),.3)
	var count := roundi((x1-x0)/.16)
	var step := (x1-x0)/count
	var deep := (front-back)*.5
	for i in count:
		for k in 2:
			solid("old",x0+(i+.5)*step,.030,back+(k+.5)*deep,step-.007,.016,deep-.007,["b09e88","b8a690","a6957f","ad9d89"][dice.randi()%4],.002)

# 녹이 배어 얼룩진 자리. out 은 벽이 바라보는 쪽
func speck(x: float,y: float,z: float,size: Vector2,strength: float,out := wall.basis.z) -> void:
	marks.put("stain",wall*Vector3(x,y,z),out,size,strength*.8,0.,Color("443b2c"))
	marks.put("lichen",wall*Vector3(x,y,z)+out*.002,out,size*.8,strength*1.6,0.,Color("2c2418"))
