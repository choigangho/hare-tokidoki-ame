extends "res://world/districts/east/ShopKit.gd"
## N277 둘레 본통 가게. 남쪽은 과일 가게, 가방 가게, 철판구이집, 자료관이고 북쪽은 흰 타일집과 흰 세로 살집이다.
## 칸 나눔과 높이는 N277 여덟 방향 사진에서 쟀다(눈높이 1.87 m). 상호는 모두 지어냈다. 내민 간판과 가게 앞 물건은 소품 쪽에서 놓는다.
const TIMBER := "4f2c1c"
const SIDING := "cbc5b4"
const FASCIA := "c09a68"
const DOOR := "b78c5a"
const TEAL := "2f5866"
const OLIVE := "87836f"
const MAUVE := "7f7274"
const LATTICE := "a5382a"
const TILE := "d3d0c6"
const SCREEN := "d6d3c8"
var marks: HareMarks

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	marks = HareMarks.new(277)
	marks.name = "MidMarks"
	marks.ground = func(flat: Vector2) -> float: return level(flat,height,{})+.010
	add_child(marks)
	for house: Dictionary in world.houses:
		if house.id=="B2501":
			# 이 구간의 길 높이는 3.25~3.29 m다.
			var whole := face(house,4,3.24)
			griddle()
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
func tiles(area: Array,z: float,tint: String,holes := [],size := Vector2(.86,.74)) -> void:
	var base := Color(tint)
	for c: Array in open_columns(area,holes):
		patch("plain",Vector3(c[0],c[2],z-.003),Vector3(c[1]-c[0],0,0),Vector3(0,c[3]-c[2],0),Color("6d685d"),.8)
		for i in range(floori((c[0]-area[0])/size.x),ceili((c[1]-area[0])/size.x)):
			for j in range(floori((c[2]-area[2])/size.y),ceili((c[3]-area[2])/size.y)):
				var x0 := maxf(c[0],area[0]+i*size.x+.0025)
				var x1 := minf(c[1],area[0]+(i+1)*size.x-.0025)
				var y0 := maxf(c[2],area[2]+j*size.y+.0025)
				var y1 := minf(c[3],area[2]+(j+1)*size.y-.0025)
				if x1-x0>.004 and y1-y0>.004:
					patch("tile",Vector3(x0,y0,z),Vector3(x1-x0,0,0),Vector3(0,y1-y0,0),base.darkened(.05*fposmod(sin(i*12.9+j*78.2)*43758.5,1.)),.3)

# --- 남쪽: 흰 비늘판벽과 반원 살창, 나무 간판의 철판구이집 ---------------------

func griddle() -> void:
	const L := 11.75
	const R := 15.88
	const C := 13.55
	const F := .10
	var m := (L+R)*.5
	var w := R-L
	begin(2771)
	ledge(L,R,7.05,1.6,.45)
	ledge(C-1.2,C+1.2,3.66,.35,.6)
	shade(L,R,7.05,1.3,.5)
	shade(L,R,2.62,.55,.45)
	var bay := [C-.49,C+.49,3.72,5.66]
	var sides := [[C-1.20,C-.56,3.72,4.98],[C+.56,C+1.20,3.72,4.98]]
	boards([L+.02,R-.02,3.56,7.05],F-.045,SIDING,[bay,sides[0],sides[1]],.112,.013,.035)
	# 창 셋. 가운데 창이 높고 위쪽 칸에는 색유리가 섞였다.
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
		var cols := 3 if hw>.8 else 2
		for i in range(1,cols):
			solid("wood",hole[0]+hw*i/cols,y,F-.004,.024,hh-.08,.028,"5d3623",.003)
		var bars := [.18,.36,.68,.84] if hw>.8 else [.30,.74]
		for t: float in bars:
			solid("wood",x,hole[2]+hh*t,F-.004,hw-.10,.024,.028,"5d3623",.003)
		pane(x,y,F-.012,hw-.08,hh-.08)
		for i in cols:
			patch("amber",Vector3(hole[0]+.06+(hw-.12)*i/cols,hole[3]-hh*(.15 if hw>.8 else .24),.050),Vector3((hw-.12)/cols-.02,0,0),Vector3(0,hh*(.12 if hw>.8 else .19),0),Color(["7a4a1c","5d6a35","7a4a1c"][i]),.4)
	solid("wood",C,3.62,F+.085,2.62,.075,.20,TIMBER,.010)
	solid("wood",C,3.565,F+.055,2.50,.045,.13,"3e2216",.006)
	# 창 위 처마. 세 겹으로 나온다.
	for item: Array in [[5.79,1.52,.10,.17],[5.87,1.74,.075,.27],[5.935,1.92,.055,.36]]:
		solid("wood",C,item[0],F+item[3]*.5-.02,item[1],item[2],item[3],TIMBER,.010)
	for s: float in [-1.,1.]:
		solid("wood",C+s*.62,5.67,F+.10,.075,.20,.17,TIMBER,.012)
	# 반원 살창
	const TOP := 5.97
	arch(Vector3(C,TOP,F-.02),.60,.74,0.,180.,.13,TIMBER,"wood",24)
	arch(Vector3(C,TOP,F-.02),.0,.61,0.,180.,.010,"1a1410","plain",20)
	solid("wood",C,TOP+.30,F+.040,.055,.60,.05,TIMBER,.005)
	for i in 13:
		var y := .035+i*.044
		var half := sqrt(maxf(0.,.60*.60-y*y))
		if half>.09:
			for s: float in [-1.,1.]:
				solid("wood",C+s*(half*.5+.014),TOP+y,F+.018,half-.028,.036,.007,"6b4128",.001,Basis(Vector3.RIGHT,.6))
	# 판벽을 가로지르는 굽은 장식 나무와 끝의 매듭
	for s: float in [-1.,1.]:
		arch(Vector3(C+s*.86,7.14,F-.03),1.0,1.085,270. if s>0. else 180.,360. if s>0. else 270.,.075,TIMBER,"wood",14)
		solid("wood",C+s*1.90,6.60,F+.010,.095,1.02,.085,TIMBER,.008)
		solid("wood",C+s*1.90,6.08,F+.018,.135,.075,.11,TIMBER,.018)
		solid("wood",C+s*1.90,6.00,F+.018,.075,.085,.08,TIMBER,.022)
	solid("wood",m,7.08,F+.02,w,.12,.12,TIMBER,.008)
	for x: float in [L+.05,R-.05]:
		solid("wood",x,5.32,F+.005,.085,3.50,.07,TIMBER,.006)
	# 나무 간판. 널 석 장을 이어 붙였다.
	for i in 3:
		solid("wood",m,2.79+i*.292,F+.055,w-.02,.289,.13,["c39d6a","bb9462","c6a272"][i],.004)
	solid("steel",m,3.515,F+.075,w+.02,.022,.20,"2f2a27",.004)
	solid("wood",m,2.62,F+.035,w-.02,.055,.15,"8d6a45",.006)
	cut_letters("お好み焼 ともしび",m+.05,3.09,F+.128,.46,.030,"dcdad3",.0,.012)
	done("Griddle_")
	# 유리문 네 짝과 그 안
	const A := 12.62
	const B := 15.36
	const HEAD := 2.52
	depths(A,B,HEAD)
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
	solid("steel",12.10,2.40,F+.04,.20,.27,.13,"b8b6ac",.012)
	pipe([Vector3(11.96,2.60,F+.02),Vector3(11.96,2.42,F+.02),Vector3(12.00,2.36,F+.05)],.010,"3a3935")
	pipe([Vector3(12.20,2.27,F+.05),Vector3(12.20,2.10,F+.03),Vector3(12.28,2.02,F+.02)],.007,"2d2c2a")
	# 오른쪽 끝 회색 기둥벽
	patch("mortar",Vector3(B+.06,0,F-.03),Vector3(R-B-.06,0,0),Vector3(0,2.62,0),Color("9b9b93"),.3)
	done("GriddleDoor_")
	soil([["drip",C-1.05,3.58,F+.12,.5,.16,.3],["drip",L+.45,6.6,F-.02,.8,1.2,.3],["drip",R-.45,6.6,F-.02,.8,1.4,.3]])
	hem([["foot",B+.08,R,.0,F-.03,.45,.9]])

# 유리문 안. 왼쪽 조리대와 선반, 오른쪽 긴 상과 걸상, 빨간 등. 안쪽 물건 자리는 사진에서 어림했다.
func depths(a: float,c: float,high: float) -> void:
	var boxes := [
		[0.,0.,1.3,.62,.95,4.2,"c9c5ba"],[0.,.95,1.25,.68,1.0,4.25,"b98b58"],[0.,1.45,1.6,.26,1.49,4.0,"8a623c"],[0.,1.80,1.6,.26,1.84,4.0,"8a623c"],
		[2.10,.68,.9,2.74,.74,5.2,"c49a66"],[2.60,.0,.95,2.70,.68,5.1,"ddd9cf"],[.95,.0,5.7,1.75,2.0,5.98,"d8c7a2"],[1.32,.0,5.66,1.36,2.0,5.69,"6b4a30"]]
	for i in 5:
		boxes.append([1.72,.44,1.15+i*.82,2.02,.49,1.45+i*.82,"3a4d63"])
		boxes.append([1.85,.0,1.28+i*.82,1.89,.44,1.32+i*.82,"9a9a96"])
	for i in 7:
		var h: float = [.17,.12,.21,.14,.19,.11,.16][i]
		boxes.append([.05,1.49,1.7+i*.31,.15,1.49+h,1.82+i*.31,["e9e4d6","b84a3a","3f6f8a","d9b25a","56704a","e9e4d6","8a3b2c"][i]])
	for i in 4:
		boxes.append([2.70,1.35,1.4+i*.85,2.73,1.75,1.68+i*.85,["efe6cf","d9b25a","efe6cf","c8604a"][i]])
	boxes.append([.52,1.52,1.18,.78,1.86,1.44,"c22f22"])
	boxes.append([.62,1.86,1.29,.65,2.6,1.32,"2a2826"])
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ShopDepth.gdshader")
	var low := PackedVector3Array()
	var top := PackedVector3Array()
	var tints := PackedColorArray()
	for item: Array in boxes:
		low.append(Vector3(item[0],item[1],item[2]))
		top.append(Vector3(item[3],item[4],item[5]))
		tints.append(Color(item[6] as String))
	mat.set_shader_parameter("room",Vector3(c-a,2.6,6.))
	mat.set_shader_parameter("count",boxes.size())
	mat.set_shader_parameter("low",low)
	mat.set_shader_parameter("high",top)
	mat.set_shader_parameter("paint",tints)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2 in [Vector2(0,0),Vector2(c-a,high),Vector2(c-a,0),Vector2(0,0),Vector2(0,high),Vector2(c-a,high)]:
		tool.set_normal(Vector3.BACK)
		tool.set_uv(p)
		tool.add_vertex(Vector3(p.x,p.y,0))
	var node := MeshInstance3D.new()
	node.name = "GriddleRoom"
	node.mesh = tool.commit()
	node.material_override = mat
	node.transform = wall*Transform3D(Basis.IDENTITY,Vector3(a,0,.055))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 60.
	add_child(node)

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

# --- 푸른 셔터 석 짝과 나무 간판, 미닫이 창의 과일 가게 ----------------------

func fruit() -> void:
	const L := 5.35
	const R := 8.32
	const F := .16
	var m := (L+R)*.5
	var w := R-L
	begin(2773)
	ledge(L,R,7.05,1.8,.8)
	ledge(L+.2,R-.2,3.78,.5,.8)
	shade(L,R,7.05,1.0,.45)
	shade(L,R,2.52,.35,.45)
	var hole := [L+.22,R-.42,3.86,5.02]
	plaster("mortar",[L,R,2.50,5.24],F-.02,"8f8a7a",[hole],.07)
	patch("plain",Vector3(hole[0],hole[2],.056),Vector3(hole[1]-hole[0],0,0),Vector3(0,hole[3]-hole[2],0),Color("22211e"),.5)
	curtain(hole[0]+.04,hole[0]+.92,hole[2]+.03,hole[3]-.02,.074,"b7ad95",.10,.008)
	curtain(hole[1]-.70,hole[1]-.04,hole[2]+.03,hole[3]-.02,.074,"b7ad95",.09,.008,2.)
	frame((hole[0]+hole[1])*.5,(hole[2]+hole[3])*.5,F-.045,hole[1]-hole[0]-.07,hole[3]-hole[2]-.07,[.25,.5,.75],"8f918c")
	# 창 아래 낮은 쇠 난간
	for y: float in [3.90,4.20]:
		pipe([Vector3(hole[0]-.04,y,F+.17),Vector3(hole[1]+.04,y,F+.17)],.012,"5f5a4c","steel",8)
	for i in 17:
		var x: float = lerpf(hole[0],hole[1],i/16.)
		pipe([Vector3(x,3.80,F+.17),Vector3(x,4.20,F+.17)],.0065,"5f5a4c","steel",6)
	# 위쪽 갈색 세로 널
	var seen := 0
	var x := L
	while x<R-.02:
		var stop := minf(R,x+dice.randf_range(.13,.17))
		solid("wood",(x+stop)*.5,6.17,F-.010,stop-x-.006,1.80,.030,["7d5b3b","86643f","735135"][seen%3],.003)
		x = stop
		seen += 1
	solid("wood",m,5.255,F+.02,w,.075,.12,"5f4630",.006)
	# 널빤지 간판
	for i in 13:
		var a := L+.05+i*(w-.10)/13.
		solid("wood",a+(w-.10)/26.,2.88,F+.055,(w-.10)/13.-.005,.60,.050,["8d693f","96724a","83603a"][(i*2)%3],.004)
	for y: float in [2.62,3.14]:
		solid("wood",m,y,F+.085,w-.06,.040,.030,"5d4329",.004)
	cut_letters("くだもの日和",m+.02,2.88,F+.088,.30,.022,"ece6d4",.02,.014)
	done("Fruit_")
	for i in 3:
		var sw := (w-.34)/3.
		roller(L+.20+i*sw,sw-.05,-.02,2.42,F-.02,"2b4d60","56656a",.008)
	solid("wood",m,2.49,F+.02,w-.08,.10,.12,"54422f",.006)
	solid("plain",m,-.02,F+.01,w,.07,.16,"77746a",.006)
	for s: float in [L+.07,R-.05]:
		solid("mortar",s,1.22,F-.01,.13 if s<m else .09,2.46,.09,"827c6e",.008)
	done("FruitShutter_")
	soil([["rust",L+.22,.60,F+.03,.14,.45,.8],["rust",L+1.1,1.4,F+.02,.16,.6,.5],["drip",L+.6,3.80,F-.02,.7,.6,.6],["drip",R-.6,3.80,F-.02,.8,.6,.6]])
	hem([["cap",L,R,5.22,F-.02,.5,.7]])

# --- 자료관: 검은 기와 차양, 흰 벽의 살창 셋, 갈색 세로 살 --------------------

func archive(whole: float) -> void:
	const W := 4.6
	const F := .10
	wall.origin += wall.basis.x*(whole-W)
	wall.origin.y = 2.98
	begin(2774)
	ledge(0.,W,6.40,1.2,.5)
	shade(0.,W,6.55,1.3,.62)
	shade(0.,W,2.98,.6,.5)
	var holes := []
	for i in 3:
		holes.append([.62+i*1.34,1.50+i*1.34,4.56,6.00])
	plaster("mortar",[.0,W,4.16,6.95],F-.02,"d2cec1",holes,.06)
	for hole: Array in holes:
		var c: float = (hole[0]+hole[1])*.5
		var y: float = (hole[2]+hole[3])*.5
		var hh: float = hole[3]-hole[2]
		for s: float in [-1.,1.]:
			solid("wood",c+s*.475,y,F+.012,.075,hh+.12,.075,"45291c",.006)
			solid("wood",c,y+s*(hh*.5+.035),F+.014,1.03,.075,.085,"45291c",.006)
			# 짝마다 비스듬한 살, 가운데를 가르는 띠
			var a := c-.42 if s<0 else c+.015
			louvres(a+.035,a+.370,hole[2]+.04,hole[3]-.04,.040,"6d5a40",.043,.030)
			for px: float in [a+.018,a+.387]:
				solid("wood",px,y,.072,.036,hh-.02,.034,"b7ab8c",.004)
			for t: float in [.0,.33,.66,1.]:
				solid("wood",a+.2025,lerpf(hole[2]+.022,hole[3]-.022,t),.074,.34,.034,.030,"b7ab8c",.004)
		solid("wood",c,hole[2]-.085,F+.06,1.16,.045,.17,"3a2217",.006)
	for px: float in [.045,W-.045]:
		solid("wood",px,5.65,F+.01,.09,2.55,.09,"3a2217",.006)
	solid("wood",W*.5,6.93,F+.02,W,.10,.11,"3a2217",.006)
	# 앞에 덧댄 가는 세로 살
	patch("plain",Vector3(.0,2.98,F-.02),Vector3(W,0,0),Vector3(0,1.22,0),Color("1c1410"),.5)
	var count := 64
	for i in count:
		solid("wood",.036+i*(W-.072)/(count-1.),3.58,F+.030,.040,1.24,.055,["5d3b26","553422","653f29"][(i*7)%3],.004)
	for y: float in [3.03,4.16]:
		solid("wood",W*.5,y,F+.035,W+.02,.075,.10,"40281b",.006)
	# 살 위에 단 작은 등 받침
	for i in 4:
		pipe([Vector3(.66+i*1.1,4.22,F+.05),Vector3(.66+i*1.1,4.30,F+.16),Vector3(.66+i*1.1,4.26,F+.27)],.011,"2c2a28","steel",8)
		solid("steel",.66+i*1.1,4.24,F+.28,.11,.045,.055,"2c2a28",.008)
	eaves(W)
	done("Archive_")
	# 아래층: 게시판 벽, 안으로 어두운 문간, 밝은 나무 판
	patch("mortar",Vector3(.10,0,.030),Vector3(1.86,0,0),Vector3(0,2.98,0),Color("b09a78"),.3)
	patch("plain",Vector3(1.96,0,.016),Vector3(1.26,0,0),Vector3(0,2.98,0),Color("14100e"),.4)
	for px: float in [.06,1.98,3.22,W-.05]:
		solid("wood",px,1.47,F-.005,.11,2.98,.12,"38241a",.007)
	solid("wood",W*.5,2.93,F-.005,W,.12,.11,"38241a",.007)
	# 문간 안에 반쯤 열린 살문
	for i in 9:
		solid("wood",2.09+i*.062,1.30,.040,.018,2.40,.018,"4d3324",.002)
	for y: float in [.12,.86,1.62,2.46]:
		solid("wood",2.33,y,.048,.54,.040,.020,"4d3324",.003)
	solid("wood",2.60,2.56,.058,1.18,.055,.05,"38241a",.004)
	solid("wood",3.90,1.38,F-.030,1.22,2.72,.035,"a8703f",.006)
	for y: float in [.08,2.70]:
		solid("wood",3.90,y,F-.004,1.24,.06,.045,"8a572f",.005)
	solid("mortar",W*.5,.03,F+.02,W,.10,.20,"8b867a",.010)
	# 이름을 새긴 나무판
	solid("wood",2.62,3.56,F+.085,1.24,.46,.045,"96562f",.010)
	for s: float in [-1.,1.]:
		solid("wood",2.62,3.56+s*.215,F+.112,1.24,.030,.022,"6d3a1f",.004)
		solid("wood",2.62+s*.605,3.56,F+.112,.030,.42,.022,"6d3a1f",.004)
	cut_letters("汐見ことば資料館",2.62,3.54,F+.108,.125,.010,"2b1a12",.0,.010)
	done("ArchiveFoot_")
	soil([["drip",.30,4.95,F-.02,.4,.5,.4],["drip",2.0,4.95,F-.02,.4,.5,.4],["drip",W-.35,4.95,F-.02,.4,.5,.4]])
	hem([["foot",.12,1.95,.05,.030,.5,.9]])

# 물결 기와를 얹은 차양. 골마다 둥근 등이 솟고 석 줄이 겹친다.
func eaves(w: float) -> void:
	const STEP := .215
	const PER := 8
	var tint := Color("40464a")
	var down := Vector3(0,-.94,.34).normalized()
	var out := Vector3(0,.34,.94).normalized()
	var top := Vector3(0,6.98,.14)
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
		roller(.24+i*(sw+.03),sw-.03,.0,3.02,F-.02,"c4c1b6","8c8a80",.006)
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
	tiles([.0,w,-.02,7.05],OUT,TILE,[side,wide],Vector2(.80,.78))
	for hole: Array in [side,wide]:
		for s in 2:
			var x: float = hole[s]
			patch("tile",Vector3(x,hole[2],OUT if s==0 else BACK),Vector3(0,0,(BACK-OUT) if s==0 else (OUT-BACK)),Vector3(0,hole[3]-hole[2],0),Color(TILE).darkened(.06),.3)
		patch("tile",Vector3(hole[0],hole[3],BACK),Vector3(hole[1]-hole[0],0,0),Vector3(0,0,OUT-BACK),Color(TILE).darkened(.35),.3)
		# 안쪽 바닥의 작은 타일
		patch("plain",Vector3(hole[0],.012,OUT),Vector3(hole[1]-hole[0],0,0),Vector3(0,0,BACK-OUT),Color("6f6558"),.4)
	for s: float in [0.,1.]:
		var x := 0. if s==0. else w
		patch("tile",Vector3(x,-.02,0. if s==0. else OUT),Vector3(0,0,OUT if s==0. else -OUT),Vector3(0,7.07,0),Color(TILE).darkened(.10),.5)
	solid("steel",w*.5,7.06,OUT*.5,w+.04,.05,OUT+.06,"8d8b83",.006)
	done("TileShop_")
	# 셔터 집과 두 짝 사이의 기둥
	roller(side[0]+.05,side[1]-side[0]-.10,.0,2.48,BACK+.02,"bdb5a2","8f8b7f",.010)
	solid("steel",(side[0]+side[1])*.5,2.57,BACK+.05,side[1]-side[0]-.02,.18,.10,"9c988c",.006)
	var half: float = (wide[1]-wide[0])*.5
	for i in 2:
		roller(wide[0]+.05+i*half,half-.10,.0,2.90,BACK+.02,"c9c4b6","a5a196",.008,.082)
	solid("steel",(wide[0]+wide[1])*.5,3.03,BACK+.06,wide[1]-wide[0]-.02,.26,.12,"9a968a",.006)
	solid("steel",(wide[0]+wide[1])*.5,1.45,BACK+.055,.085,2.90,.055,"b9b5a9",.006)
	# 비상 정지 단추 상자 둘
	for item: Array in [[(wide[0]+wide[1])*.5,BACK+.10],[1.38,OUT+.012]]:
		solid("plain",item[0],1.36,item[1],.075,.26,.035,"8f9490",.006)
		solid("plain",item[0],1.45,item[1]+.022,.030,.030,.022,"b3281f",.007)
		solid("plain",item[0],1.31,item[1]+.019,.050,.10,.006,"e4e1d6",.002)
	# 파란 문패와 떼다 남은 테이프
	solid("plain",w-.17,1.92,OUT+.004,.085,.050,.006,"3d8aa0",.002)
	done("TileShutter_")
	soil([["rust",1.38,2.12,OUT,.14,.20,.6],["rust",w-.17,2.56,OUT,.13,.22,.6],["rust",w-.16,1.72,OUT,.12,.22,.6],["paper",1.38,2.02,OUT,.13,.12,.6],["paper",w-.17,2.42,OUT,.14,.13,.6],
		["paper",.22,1.95,OUT,.16,.15,.6],["drip",w*.35,7.0,OUT,1.1,1.0,.28],["rust",(wide[0]+wide[1])*.5,1.16,BACK+.09,.13,.40,.8]])
	hem([["foot",.02,.44,.0,OUT,.35,.6],["foot",1.26,1.50,.0,OUT,.35,.6],["foot",w-.32,w,.0,OUT,.35,.6]])
