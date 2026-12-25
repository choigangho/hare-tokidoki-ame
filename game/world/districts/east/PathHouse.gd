extends "res://world/districts/east/GableGoods.gd"
## 참배 돌계단에서 동쪽으로 갈라지는 집 앞길. N137·N127(둘 다 2019년) 사진에서 읽었다.
## 길에서 물러난 크림색 집과 블록담, 녹슨 함석 헛간, 붉은 기둥 툇마루, 회색 타일 현관과 길 위에 걸린 빨래 방, 낡은 시멘트 길이다.
## x는 돌계단 쪽 모서리에서 동쪽으로, z는 언덕 아래쪽으로, y는 길바닥에서 잰다. 바닥 자리는 tools/world/upper_lane.py와 같다.
## 집 안과 헛간 뒤쪽, 빨래 방의 서쪽과 동쪽 면은 지어냈다.
const HOUSE_AT := Vector3(297.5,14.35,-156.4)
const HOUSE_AXIS := Vector3(.9024,0,-.4309)
const WALL_CREAM := "b3a78f"
const CREAM_Z := -1.05
const BROWN := "6a5f54"
const BROWN_Z := -.55
const PINK_WALL := "7f6863"
const POST_RED := "42251f"
const BOARD_DARK := "33281f"
const SILVER := "a6a9a7"
const PIPE_BLUE := "7f8d95"
const BLOCKS := ["57564f","51514b","5c5a52","4c4c47","555450"]
const BLACK_TILE := ["1c1d20","232428","17181b","292a2d"]
const GREY_TILE := ["3b4245","565d5d","687070","24292c","4b5353","2e3436","5f6665"]
const RED_RUST := ["6b4a36","7a5a42","5b3f30","836852","6f4a33","8a7762"]
# 난간이 끊기는 자리. 아파트 바깥 계단(HillTerrace.gd)이 올라온다.
const GAP_X := [16.05,17.45]

func build_path(village: Node3D,height: Callable) -> void:
	start(village,height)
	dice.seed = 1370
	home()
	cream_house()
	living_room()
	yard()
	low_wall()
	shed_west()
	shed_front()
	tatters()
	veranda_part()
	brown_house()
	entrance()
	canopy()
	drying_room()
	finish_coats()
	for node: MeshInstance3D in find_children("*rust*","MeshInstance3D",true,false):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	path_floor()
	stone_steps()
	edge_curb()
	finish_coats()

func home() -> void:
	wall = Transform3D(Basis(HOUSE_AXIS.normalized(),Vector3.UP,HOUSE_AXIS.normalized().cross(Vector3.UP)),HOUSE_AT)
	ledges.clear()
	shades.clear()

# 서쪽을 보는 옆벽 틀. x는 안쪽 벽(z0)에서 길 쪽으로 잰다.
func face_west(x: float,z0: float) -> void:
	home()
	wall = wall*Transform3D(Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT),Vector3(x,0,z0))

# 동쪽을 보는 옆벽 틀. x는 길 쪽(z1)에서 안쪽으로 잰다.
func face_east(x: float,z1: float) -> void:
	home()
	wall = wall*Transform3D(Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT),Vector3(x,0,z1))

# 골의 결이 살아 있는 함석 벽. 윗변은 자리마다 다르고 녹은 아래에서 번진다.
func tin_wall(x0: float,x1: float,low: Callable,high: Callable,z: float,tones: Array,skin := "tin") -> void:
	const PITCH := .076
	const PART := 6
	var strips := maxi(1,roundi((x1-x0)/PITCH))*PART
	for i in strips:
		var xs := [lerpf(x0,x1,float(i)/strips),lerpf(x0,x1,float(i+1)/strips)]
		var zs := []
		var ns := []
		for k in 2:
			var t := float((i+k)%PART)/PART*TAU
			zs.append(z+sin(t)*.012)
			ns.append(Vector3(-cos(t)*.95,0,1).normalized())
		var base := Color(tones[(i/PART/8)%tones.size()]).lerp(Color(tones[(i/PART)%tones.size()]),.3)
		var dip := .34*(.5-.5*sin((i%PART+.5)/PART*TAU))
		for j in 6:
			var p := []
			var hues := []
			for q: Array in [[0,0],[1,0],[1,1],[0,1]]:
				var x: float = xs[q[0]]
				var a: float = low.call(x)
				var c: float = high.call(x)
				var t := float(j+q[1])/6.
				var y := lerpf(a,c,t)
				p.append(Vector3(x,y,zs[q[0]]))
				var burn := smoothstep(.52,.95,noise(Vector2(x*3.1+z,y*5.))*.6+noise(Vector2(x*11.,y*7.))*.3+.35*(1.-t))
				hues.append(base.darkened(dip).lerp(Color("573927"),burn*.60))
			soft_quad(skin,p,[ns[0],ns[1],ns[1],ns[0]],p.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.y)),hues,.4)

# 큰 블록을 줄눈을 두고 쌓은 담. 윗면은 시멘트로 덧발랐고 이끼로 검다.
func block_run(x0: float,x1: float,top: float,z: float,thick: float,cap := true) -> void:
	const HIGH := .195
	var wide := (x1-x0)/maxf(1.,roundf((x1-x0)/.40))
	solid("skin_mud",(x0+x1)*.5,top*.5,z,x1-x0-.006,top-.01,thick-.016,"45433b",.002)
	var lines := ceili(top/HIGH)
	for r in lines:
		var hi := top-r*HIGH
		var lo := maxf(-.06,hi-HIGH)
		if hi-lo<.03:
			continue
		var x := x0-(wide*.5 if r%2 else 0.)
		while x<x1-.01:
			var a := maxf(x,x0)
			var c := minf(x+wide,x1)
			var tone := Color(BLOCKS[dice.randi()%BLOCKS.size()])
			var damp := noise(Vector2(a*.7+z*3.,hi*1.7+2.))*.6+noise(Vector2(a*2.1,hi*3.3))*.4
			tone = tone.lerp(Color("3d3d33"),.50*smoothstep(.45,.85,damp)+.18*smoothstep(.6,1.,1.-hi/top))
			if c-a>.03:
				solid("skin_mud",(a+c)*.5,(lo+hi)*.5,z,c-a-.007,hi-lo-.007,thick,tone.to_html(false),.004)
			x += wide
	if cap:
		var n := maxi(1,roundi((x1-x0)/.55))
		for i in n:
			var a := lerpf(x0,x1,float(i)/n)
			var c := lerpf(x0,x1,float(i+1)/n)
			solid("skin_mud",(a+c)*.5,top+.018,z,c-a+.004,.05+.008*dice.randf(),thick+.022,["45433c","3d3b35","4b4840","393832"][dice.randi()%4],.013)

# --- 크림색 집 ------------------------------------------------------------------

const GLASS_X := [1.30,4.90]
const GLASS_Y := [.19,2.34]

func cream_house() -> void:
	var hole := [GLASS_X[0],GLASS_X[1],GLASS_Y[0],GLASS_Y[1]]
	ledge(-.1,5.2,3.4,.55,.35)
	ledge(1.2,5.0,.19,.2,.5)
	shade(-.1,5.2,3.46,.75,.40)
	plaster("calm_stucco",[-.05,5.14,-.2,3.47],CREAM_Z,WALL_CREAM,[hole],.13)
	patch("calm_stucco",Vector3(-.05,-1.,-3.2),Vector3(0,0,3.2+CREAM_Z),Vector3(0,4.45,0),Color(WALL_CREAM),.5)
	# 판을 이은 자리와 창턱 아래 시멘트
	for x: float in [2.72,3.95]:
		solid("calm_stucco",x,2.93,CREAM_Z+.001,.008,1.05,.004,"7d715c",.001)
	solid("skin_mortar",3.18,.085,CREAM_Z+.022,3.94,.17,.05,"77756b",.008)
	solid("plain",3.55,.090,CREAM_Z+.049,.40,.115,.006,"141412",.001)
	for i in 9:
		solid("steel",3.375+i*.044,.090,CREAM_Z+.056,.012,.115,.012,"4a4742",.002)
	# 네 짝 창. 둘째 짝만 맑은 유리라 방이 보이고 나머지는 무늬 유리다.
	var w: float = GLASS_X[1]-GLASS_X[0]
	var h: float = GLASS_Y[1]-GLASS_Y[0]
	var z := CREAM_Z-.045
	frame((GLASS_X[0]+GLASS_X[1])*.5,(GLASS_Y[0]+GLASS_Y[1])*.5,z,w-.07,h-.07,[.25,.5,.75],SILVER,"steel",.050,[],true)
	var part := w/4.
	for i in 4:
		var a: float = GLASS_X[0]+part*i
		solid("steel",a+part*.5,GLASS_Y[0]+h*(.47 if i==1 else .50),z+(.014 if i%2 else -.004),part-.08,.058,.024,SILVER,.003)
		if i==1:
			continue
		var x0 := a+.05
		var x1 := a+part-.05
		var cut := lerpf(x0,x1,[.62,0.,1.,.36][i])
		var back := z-.022
		frost(x0,cut,GLASS_Y[0]+.05,GLASS_Y[1]-.05,back,"4c5f5c" if i==0 else "3c3f36",false)
		if i==3:
			# 유리에 비친 연두색 커튼
			for k in 6:
				var c0 := lerpf(cut,x1,k/6.)
				var c1 := lerpf(cut,x1,(k+1)/6.)
				frost(c0,c1,GLASS_Y[0]+.05,GLASS_Y[1]-.05,back,["58664c","74845f","879a70","7d8f68","66765a","4c5a47"][k],false)
		elif i==0:
			for k in 3:
				frost(lerpf(cut,x1,k/3.),lerpf(cut,x1,(k+1)/3.),GLASS_Y[0]+.05,GLASS_Y[1]-.05,back,["52645a","667a63","5a6d5c"][k],false)
	# 창 위를 가로질러 모서리로 내려오는 베이지색 관
	var tan := "9d937c"
	pipe([Vector3(2.62,2.66,CREAM_Z+.085),Vector3(2.92,2.655,CREAM_Z+.085)],.056,tan,"steel",14)
	pipe([Vector3(2.90,2.655,CREAM_Z+.085),Vector3(5.02,2.55,CREAM_Z+.085),Vector3(5.02,.02,CREAM_Z+.085)],.040,tan,"steel",14,.09)
	for y: float in [.55,1.55]:
		collar(Vector3(5.02,y,CREAM_Z+.085),Vector3(5.02,y+.028,CREAM_Z+.085),.044,"7d7867")
		solid("steel",5.02,y+.014,CREAM_Z+.03,.022,.026,.06,"7d7867",.002)
	# 검은 유약 타일과 흰 테두리
	bricks(-.03,1.13,.17,1.44,CREAM_Z+.004,.150,BLACK_TILE)
	solid("steel",1.19,1.24,CREAM_Z+.018,.085,2.26,.05,"9b998f",.004)
	solid("skin_paint",.55,1.462,CREAM_Z+.016,1.18,.026,.035,"9b998f",.003)
	# 계량기
	solid("plain",.40,1.70,CREAM_Z+.055,.21,.29,.11,"6e6a5e",.022)
	solid("plain",.40,1.735,CREAM_Z+.113,.12,.12,.008,"4b4d49",.006)
	pipe([Vector3(.40,1.84,CREAM_Z+.04),Vector3(.40,3.44,CREAM_Z+.04)],.013,"8a8474","steel",8)
	# 처마: 미장한 밑면, 갈색 홈통
	flat_top("calm_stucco",-.22,5.32,3.47,-1.6,-.46,"7f776a",false)
	solid("wood",2.55,3.50,-.445,5.56,.13,.03,"5a4636",.004)
	pipe([Vector3(-.24,3.47,-.375),Vector3(5.36,3.44,-.375)],.058,"3d2f27","steel",14)
	pipe([Vector3(5.32,3.44,-.375),Vector3(5.44,3.34,-.40),Vector3(5.44,3.05,-.55)],.038,"3d2f27","steel",12,.05)
	eave(-.24,5.34,3.56,4.02,1.22,-1.62,"5b5a56")

# 맑은 유리 너머의 방: 널마루, 낮은 탁자와 보, 걸상, 말아 둔 초록 자리, 걸어 둔 흰 셔츠
func living_room() -> void:
	const BACK := -3.7
	const FLOOR := .20
	patch("wood",Vector3(1.0,FLOOR,CREAM_Z-.12),Vector3(4.0,0,0),Vector3(0,0,BACK-CREAM_Z+.12),Color("47331f"),.4)
	patch("plain",Vector3(1.0,FLOOR,BACK),Vector3(4.0,0,0),Vector3(0,2.5,0),Color("2f332f"),.5)
	patch("plain",Vector3(1.0,FLOOR,BACK),Vector3(0,2.5,0),Vector3(0,0,CREAM_Z-.12-BACK),Color("34352f"),.5)
	patch("plain",Vector3(5.0,FLOOR,CREAM_Z-.12),Vector3(0,2.5,0),Vector3(0,0,BACK-CREAM_Z+.12),Color("34352f"),.5)
	flat_top("wood",1.0,5.0,2.62,BACK,CREAM_Z-.12,"2c241b",false)
	solid("cloth",2.7,FLOOR+.012,-2.5,2.2,.02,1.3,"55605c",.004)
	# 탁자와 천
	solid("wood",2.55,.86,-2.65,.95,.035,.65,"46301f",.006)
	for q: Vector2 in [Vector2(-.42,-.27),Vector2(.42,-.27),Vector2(-.42,.27),Vector2(.42,.27)]:
		solid("wood",2.55+q.x,.53,-2.65+q.y,.045,.64,.045,"38261a",.004)
	curtain(2.12,2.52,.50,.885,-2.30,"8d8a7a",.10,.018,.7)
	solid("cloth",2.32,.884,-2.47,.40,.008,.34,"8d8a7a",.003)
	for i in 4:
		solid("cloth",2.80,.89+i*.022,-2.70,.20,.020,.27,["7c4a38","46605c","96896a","58483c"][i],.003)
	# 등받이 걸상
	solid("wood",3.25,.62,-2.75,.42,.03,.40,"49331f",.006)
	for q: Vector2 in [Vector2(-.18,-.17),Vector2(.18,-.17),Vector2(-.18,.17),Vector2(.18,.17)]:
		solid("wood",3.25+q.x,(.42 if q.y>0. else .62),-2.75+q.y,.03,(.42 if q.y>0. else .84),.03,"3f2c1b",.003)
	solid("wood",3.25,.98,-2.93,.38,.10,.02,"49331f",.004)
	# 말아 둔 자리
	pipe([Vector3(2.55,FLOOR+.055,-1.62),Vector3(3.10,FLOOR+.055,-1.50)],.050,"5d6b4c","cloth",14)
	for t: float in [.2,.8]:
		pipe([Vector3(2.55+.55*t-.01,FLOOR+.055,-1.62+.12*t),Vector3(2.55+.55*t+.01,FLOOR+.055,-1.62+.12*t)],.0525,"b0a98e","cloth",14)
	shirt(Vector3(2.62,1.98,CREAM_Z-.24))

# 옷걸이에 건 흰 셔츠. 앞판 둘과 소매를 주름지게 늘어뜨린다.
func shirt(at: Vector3) -> void:
	var cloth := Color("b2bac6")
	const COLS := 26
	const LINES := 12
	for face: float in [1.,-1.]:
		var pts := []
		for j in LINES+1:
			var t := float(j)/LINES
			var row := []
			for i in COLS+1:
				var u := float(i)/COLS*2.-1.
				var half := lerpf(.060,.205,smoothstep(0.,.085,t))+.025*t
				var y := -.72*t-.060*u*u*(1.-smoothstep(.0,.35,t))-.03*u*u*t
				var fold := .014*sin(u*7.+t*2.5)*t+.003*sin(u*17.+3.*t)*t
				row.append(at+Vector3(u*half,y,face*(.052*(1.-u*u)+.008)+fold))
			pts.append(row)
		drape(pts,face,cloth)
	for side: float in [-1.,1.]:
		var pts := []
		for j in 11:
			var t := j/10.
			var row := []
			var mid := at+Vector3(side*lerpf(.118,.275,smoothstep(.0,.62,t)),-.034-.60*t,.01)
			var r := lerpf(.060,.048,t)*smoothstep(-.10,.10,t)
			for i in 11:
				var a := TAU*i/10.
				row.append(mid+Vector3(cos(a)*r*(1.+.12*sin(t*17.+a)),0,sin(a)*r*.62+.006*sin(t*23.)))
			pts.append(row)
		drape(pts,0.,cloth)
	# 깃과 단추 줄, 옷걸이
	for side: float in [-1.,1.]:
		solid("cloth",at.x+side*.036,at.y-.012,at.z+.052,.066,.034,.008,"b4bac2",.003,Basis(Vector3.BACK,side*.12))
	solid("cloth",at.x,at.y-.36,at.z+.064,.026,.66,.004,"b3b9c0",.002)
	for i in 6:
		stud(Vector3(at.x,at.y-.08-i*.105,at.z+.067),.005,Color("8b8f94"),"plain")
	pipe([at+Vector3(-.17,-.05,0),at+Vector3(0,.035,0),at+Vector3(.17,-.05,0)],.006,"4b3a2b","wood",8)
	pipe([at+Vector3(0,.03,0),at+Vector3(0,.10,0),at+Vector3(.03,.13,0),at+Vector3(.0,.16,0),at+Vector3(-.025,.135,0)],.003,"8d8f8d","steel",6)
	pipe([Vector3(1.35,at.y+.155,at.z),Vector3(4.85,at.y+.155,at.z)],.012,"8d8f8d","steel",8)

# 점의 줄을 이어 천을 만든다. face가 0이면 둥글게 감긴 통이다.
func drape(pts: Array,face: float,tint: Color) -> void:
	for j in pts.size()-1:
		for i in (pts[j] as Array).size()-1:
			var p := [pts[j+1][i],pts[j+1][i+1],pts[j][i+1],pts[j][i]]
			var n := (p[1]-p[0] as Vector3).cross(p[3]-p[0]).normalized()
			var out := Vector3(0,0,face)
			if face==0.:
				var ring: Array = pts[j]
				out = (p[0]+p[2] as Vector3)*.5-(ring[0]+ring[(ring.size()-1)/2] as Vector3)*.5
				out.y = 0.
			if n.dot(out)<0.:
				n = -n
				p = [p[1],p[0],p[3],p[2]]
			quad("cloth",p,[n,n,n,n],p.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.y)),tint.darkened(.10*(.5-.5*n.x)))

# 집과 담 사이: 시멘트 바닥, 타일 앞의 단과 둥근 뚜껑, 비스듬히 선 관, 검은 접이문, 실외기
func yard() -> void:
	patch("skin_mortar",Vector3(-.6,.012,.14),Vector3(5.85,0,0),Vector3(0,0,-1.2),Color("66645a"),.25)
	solid("skin_mortar",.56,.085,CREAM_Z+.36,1.26,.17,.70,"77766c",.02)
	pipe([Vector3(.78,.165,CREAM_Z+.42),Vector3(.78,.180,CREAM_Z+.42)],.125,"4d4b46","skin_mud",24)
	pipe([Vector3(.78,.178,CREAM_Z+.42),Vector3(.78,.186,CREAM_Z+.42)],.10,"5a5852","skin_mud",24)
	pipe([Vector3(.42,.17,-.62),Vector3(-.22,3.40,-.60)],.052,PIPE_BLUE,"steel",16)
	collar(Vector3(.424,.165,-.62),Vector3(.41,.23,-.62),.062,"6e7a80")
	# 접힌 검은 쇠문
	for i in 9:
		var x := -.40+.012*(i%2)
		var z := -.98+i*.115
		solid("steel",x,.52,z,.026,.98,.026,"17181a",.003)
		if i<8:
			for s: float in [0.,1.]:
				bar(Vector3(x,.12+s*.78,z),Vector3(x,.50+s*.0+(.0 if s==0. else .02),z+.115),.014,"17181a")
				bar(Vector3(x,.50,z),Vector3(x,.12+s*.78,z+.115),.014,"17181a")
	gear.put("ac_round",wall*Transform3D(Basis(Vector3.UP,.10),Vector3(4.12,.10,-.60)),"a3a7a8")
	for x: float in [3.84,4.40]:
		solid("skin_mortar",x,.055,-.60,.12,.09,.40,"6b6a62",.008)
	pipe([Vector3(4.48,.40,-.80),Vector3(4.72,.42,-.90),Vector3(4.90,1.2,-.98)],.022,"a7a598","plain",10,.06)
	# 마른 가지와 흙
	for i in 9:
		var x := 3.2+dice.randf()*.7
		bar(Vector3(x,.03,-.80+dice.randf()*.3),Vector3(x+dice.randf_range(-.2,.2),.05+dice.randf()*.16,-.45+dice.randf()*.35),.009,"4e3a26")

# --- 길가 블록담 -----------------------------------------------------------------

const LOW_TOP := .90

func low_wall() -> void:
	block_run(-.50,10.12,LOW_TOP,.205,.15)
	solid("skin_mud",-.60,.62,.205,.22,1.34,.22,"5d5a50",.015)

# --- 함석 헛간 ------------------------------------------------------------------

const SHED := [5.20,10.10]
const SHED_FRONT := .12

func shed_roof(z: float) -> float:
	return remap(z,.40,-1.8,2.66,3.22)

func shed_west() -> void:
	face_west(SHED[0],CREAM_Z)
	var wide := SHED_FRONT-CREAM_Z
	# 아래는 페인트가 벗겨진 세로 널, 가운데는 철망 유리 창, 위는 푸른 함석과 녹슨 지붕 끝
	var n := 9
	for i in n:
		var a := wide*i/n
		solid("wood",a+wide/n*.5,.31,-.010+.004*(i%2),wide/n-.006,.66,.018,["7b7d6c","6f7566","858572","686b5e"][i%4],.002)
	var lattice_back := Color("26343b")
	patch("plain",Vector3(.10,.66,-.055),Vector3(wide-.20,0,0),Vector3(0,1.15,0),lattice_back,.4)
	for i in 3:
		for k in 3:
			frost(.12+(wide-.24)*k/3.,.12+(wide-.24)*(k+1)/3.,.68+.37*i,.68+.37*(i+1),-.030,["4a5c64","43545c","52646a","3e4f57"][(i*2+k)%4],false)
	for x: float in [.06,wide-.055]:
		solid("wood",x,1.25,-.004,.10,1.22,.05,"6e7472",.005)
	for k in [1,2]:
		solid("wood",.12+(wide-.24)*k/3.,1.235,-.012,.028,1.12,.034,"7b7a6c",.003)
	for i in 4:
		solid("wood",wide*.5,.67+.373*i,-.010,wide-.16,.034,.036,"7b7a6c",.003)
	solid("wood",wide*.5,1.86,.012,wide+.04,.10,.07,"6b6353",.006)
	var top := func(x: float) -> float: return shed_roof(x+CREAM_Z)-.05
	tin_wall(0.,wide+.02,func(_x: float) -> float: return 1.89,func(x: float) -> float: return float(top.call(x))-.36,.030,["6f7b7e","7a8483","687477"])
	tin_wall(-.05,wide+.30,func(x: float) -> float: return float(top.call(x))-.44+.02*sin(x*9.),func(x: float) -> float: return float(top.call(x))+.07,.055,["8d7c62","9a886c","7a684f"])
	home()

func shed_front() -> void:
	const TOP := 2.52
	shade(5.2,10.2,2.6,.8,.35)
	patch("calm_stucco",Vector3(SHED[0],LOW_TOP-.05,SHED_FRONT-.07),Vector3(SHED[1]-SHED[0],0,0),Vector3(0,TOP-LOW_TOP+.1,0),Color(PINK_WALL).darkened(.35),.3)
	# 담 위에 얹은 분홍 턱
	solid("calm_stucco",6.62,LOW_TOP+.09,.185,2.68,.11,.19,PINK_WALL,.012)
	solid("calm_stucco",9.4,LOW_TOP+.07,.185,1.4,.09,.17,PINK_WALL,.012)
	# 검게 바랜 기둥과 가로대 사이의 뿌연 유리
	var posts := [5.27,6.10,6.98,7.86]
	for x: float in posts:
		solid("wood",x,(LOW_TOP+TOP)*.5+.07,SHED_FRONT+.02,.10,TOP-LOW_TOP-.05,.10,BOARD_DARK,.006)
	for i in 3:
		var a: float = posts[i]+.05
		var c: float = posts[i+1]-.05
		solid("wood",(a+c)*.5,2.38,SHED_FRONT,c-a,.26,.04,["40332a","4a3d33","3a2f27"][i],.004)
		for y: float in [1.23,1.60,2.23]:
			solid("wood",(a+c)*.5,y,SHED_FRONT+.005,c-a,.045,.045,"3d3026",.004)
		solid("wood",(a+c)*.5,1.73,SHED_FRONT,.030,1.02,.035,"3d3026",.003)
		for k in 2:
			var g0 := lerpf(a,c,k*.5)+.012
			var g1 := lerpf(a,c,(k+1)*.5)-.012
			frost(g0,g1,1.25,1.58,SHED_FRONT-.018,["8b8a7c","7b7d72","6c706a"][(i+k)%3],true)
			frost(g0,g1,1.62,2.21,SHED_FRONT-.018,["7d7d70","88877a","62675f"][(i*2+k)%3],true)
	# 분홍 칠한 기둥벽
	for item: Array in [[7.92,.74,.31]]:
		var x: float = item[0]
		var w: float = item[1]
		var z: float = item[2]
		patch("calm_stucco",Vector3(x,LOW_TOP-.02,z),Vector3(w,0,0),Vector3(0,TOP-LOW_TOP+.12,0),Color(PINK_WALL),.25)
		patch("calm_stucco",Vector3(x,LOW_TOP-.02,0),Vector3(0,0,z),Vector3(0,TOP-LOW_TOP+.12,0),Color(PINK_WALL),.25)
		patch("calm_stucco",Vector3(x+w,LOW_TOP-.02,z),Vector3(0,0,-z),Vector3(0,TOP-LOW_TOP+.12,0),Color(PINK_WALL),.25)
		flat_top("calm_stucco",x,x+w,LOW_TOP-.02,0.,z,PINK_WALL,false)
	# 동쪽 반: 때 탄 널벽과 작은 창
	for i in 8:
		solid("wood",8.75+i*.17,(LOW_TOP+TOP)*.5+.08,SHED_FRONT-.005+.004*(i%2),.164,TOP-LOW_TOP-.08,.02,["453629","3b2f25","4f3e30","403227"][i%4],.003)
	solid("plain",9.35,1.78,SHED_FRONT+.012,.62,.52,.01,"23282a",.002)
	frame(9.35,1.78,SHED_FRONT+.028,.60,.50,[.5],"6d5a48","wood",.034,[],true)
	frost(9.07,9.33,1.55,2.01,SHED_FRONT+.022,"6d736c",false)
	solid("wood",SHED[1]-.04,1.80,.20,.10,1.55,.10,BOARD_DARK,.006)
	patch("skin_paint",Vector3(SHED[1],0.,.27),Vector3(0,0,-2.1),Vector3(0,3.0,0),Color("55524a"),.4)
	# 지붕과 밑면
	rust_slope(SHED[0]-.12,SHED[1]+.10,.40,-1.8,shed_roof(.40),shed_roof(-1.8),0.,0.,RED_RUST)
	patch("wood",Vector3(SHED[0]-.10,shed_roof(-.9)-.05,-.9),Vector3(SHED[1]-SHED[0]+.18,0,0),Vector3(0,shed_roof(.40)-shed_roof(-.9),1.30),Color("2a221b"),.4)
	for i in 9:
		var x := lerpf(SHED[0]+.05,SHED[1]-.05,i/8.)
		bar(Vector3(x,shed_roof(-.2)-.07,-.2),Vector3(x,shed_roof(.36)-.07,.36),.045,"3a2d23")
	# 담을 타고 넘는 푸른 잿빛 홈통
	pipe([Vector3(5.50,2.60,.40),Vector3(5.50,2.35,.34),Vector3(5.50,1.98,.22),Vector3(5.50,1.90,.22)],.040,PIPE_BLUE,"steel",14,.06)
	pipe([Vector3(5.50,1.92,.22),Vector3(5.50,1.22,.22),Vector3(5.50,1.17,.36),Vector3(5.50,.04,.36)],.046,PIPE_BLUE,"steel",14,.06)
	collar(Vector3(5.50,1.86,.22),Vector3(5.50,1.94,.22),.056,"748289")
	collar(Vector3(5.50,1.02,.36),Vector3(5.50,1.10,.36),.056,"748289")
	pipe([Vector3(5.1,2.63,.445),Vector3(7.2,2.60,.445)],.045,"6e5b4c","steel",12)

# 바람에 뜯긴 검은 처마. 서까래 위에 남은 널 사이로 하늘이 보인다.
func tatters() -> void:
	var y := func(z: float) -> float: return 2.60-.16*(z-.3)
	for i in 6:
		var x := 6.75+i*.52
		bar(Vector3(x,float(y.call(.2)),.2),Vector3(x,float(y.call(.98)),.98),.05,"241d17")
	for k in 6:
		var z := .36+k*.115
		var x := 6.62
		while x<9.45:
			var long := dice.randf_range(.35,.95)
			if dice.randf()<.80:
				var tone := Color(["211b16","2a231c","1b1713","332a22"][dice.randi()%4])
				if dice.randf()<.10:
					tone = Color("77705f")
				solid("wood",x+long*.5,float(y.call(z))+.036+dice.randf()*.012,z,long,.014,.108,tone.to_html(false),.002,Basis(Vector3.BACK,dice.randf_range(-.02,.02)))
			x += long+.01
	for i in 5:
		var x := 6.9+i*.55+dice.randf()*.2
		solid("wood",x,float(y.call(1.0))-.03,1.0,.30+dice.randf()*.25,.05,.014,"2a231c",.002,Basis(Vector3.BACK,dice.randf_range(-.10,.10)))

# --- 툇마루 --------------------------------------------------------------------

const PORCH := [10.98,13.36]
const PORCH_BACK := -1.76

func veranda_part() -> void:
	# 헛간과 툇마루 사이의 푸르스름한 미장 벽과 살문
	block_of_mortar(10.10,10.46,-.05,1.42,-.10,.12)
	for i in 6:
		solid("wood",10.51+i*.078,.60,.015+.006*(i%2),.050,1.02,.022,["533027","482a22","5b382c"][i%3],.004)
	for y: float in [.28,.92]:
		solid("wood",10.71,y,-.010,.50,.05,.028,"54302a",.004)
	# 바닥과 걸터앉는 단
	patch("skin_mud",Vector3(10.1,.02,.0),Vector3(3.4,0,0),Vector3(0,0,PORCH_BACK),Color("6a6255"),.25)
	solid("skin_mortar",11.92,.19,PORCH_BACK+.24,2.88,.36,.48,"7c7a70",.012)
	solid("wood",11.92,.385,PORCH_BACK+.25,2.90,.035,.52,"573626",.006)
	solid("plain",11.75,.20,PORCH_BACK+.482,.13,.09,.006,"191815",.001)
	# 안벽과 창
	var hole := [11.55,13.02,.44,2.04]
	shade(10.,13.6,3.1,1.1,.45)
	plaster("calm_stucco",[10.1,13.60,-.1,3.35],PORCH_BACK,"99917f",[hole],.09)
	patch("plain",Vector3(hole[0],hole[2],PORCH_BACK-.085),Vector3(hole[1]-hole[0],0,0),Vector3(0,hole[3]-hole[2],0),Color("231c17"),.4)
	frame((hole[0]+hole[1])*.5,(hole[2]+hole[3])*.5,PORCH_BACK-.03,hole[1]-hole[0]-.07,hole[3]-hole[2]-.07,[.5],"b3b3ad","steel",.042,[],true)
	for k in 2:
		var a: float = lerpf(hole[0],hole[1],k*.5)+.05
		var c: float = lerpf(hole[0],hole[1],(k+1)*.5)-.05
		frost(a,c,1.24,1.97,PORCH_BACK-.058,"3b3833",false)
		frost(a,c,.50,1.20,PORCH_BACK-.058,"553c2b",false)
		solid("steel",(a+c)*.5,1.22,PORCH_BACK-.022+.018*k,c-a,.06,.024,"b9bab6",.003)
	patch("calm_stucco",Vector3(10.46,0,-.06),Vector3(0,0,PORCH_BACK+.06),Vector3(0,3.1,0),Color("857d6d"),.3)
	patch("calm_stucco",Vector3(13.55,0,PORCH_BACK),Vector3(0,0,BROWN_Z-PORCH_BACK),Vector3(0,3.35,0),Color(BROWN),.3)
	# 낮은 블록담과 나무 갓
	block_run(10.93,13.42,.70,.015,.13,false)
	solid("wood",12.17,.735,.015,2.56,.055,.18,"49322a",.008)
	face_east(13.42,-.05)
	block_run(.0,1.32,.70,-.065,.13,false)
	home()
	solid("wood",13.355,.735,-.72,.18,.055,1.30,"49322a",.008)
	# 붉은 기둥, 도리, 버팀대
	for p: Vector2 in [Vector2(PORCH[1],.015),Vector2(PORCH[0],.015),Vector2(PORCH[0],-1.62),Vector2(PORCH[1],-1.62)]:
		var low := .76 if p.y>-.5 else .05
		solid("wood",p.x,(low+2.60)*.5,p.y,.105,2.60-low,.105,POST_RED,.006)
	for z: float in [.015,-1.62]:
		solid("wood",12.17,2.62,z,2.86,.15,.075,POST_RED,.005)
	for x: float in [PORCH[0],PORCH[1]]:
		solid("wood",x,2.52,-.70,.07,.13,1.75,POST_RED,.005)
		bar(Vector3(x,2.05,-.02),Vector3(x,2.50,-.51),.075,POST_RED)
	bar(Vector3(PORCH[1]-.03,2.02,.015),Vector3(PORCH[1]-.55,2.56,.015),.075,POST_RED)
	bar(Vector3(PORCH[0]+.03,2.02,.015),Vector3(PORCH[0]+.55,2.56,.015),.075,POST_RED)
	# 서까래와 군데군데 빠진 골판 지붕
	var roof := func(z: float) -> float: return remap(z,.75,PORCH_BACK,2.72,3.12)
	for i in 6:
		var x := lerpf(PORCH[0]-.10,PORCH[1]+.10,i/5.)
		bar(Vector3(x,float(roof.call(PORCH_BACK)),PORCH_BACK+.02),Vector3(x,float(roof.call(.72)),.72),.052,"5f3a2e")
	for z: float in [.68,.05,-.55,-1.15]:
		solid("wood",12.17,float(roof.call(z))+.045,z,2.95,.035,.045,"6a4536",.004)
	for item: Array in [[10.72,11.42,-.0,"a4643cd8"],[11.40,12.10,.35,"9a8467c0"],[12.55,13.62,.0,"a08a6cc8"]]:
		clear_sheet(item[0],item[1],.80-float(item[2]),PORCH_BACK,roof,item[3])
	# 처마 끝 구리빛 덮개, 접속함, 등, 통나무 빨랫대
	solid("wood",12.17,2.70,.79,3.0,.09,.022,"4d3b30",.004)
	solid("plain",PORCH[1]-.02,2.12,.095,.105,.24,.075,"8f8d83",.010)
	pipe([Vector3(PORCH[1]-.02,2.24,.085),Vector3(PORCH[1]-.02,2.62,.085),Vector3(PORCH[1]-.30,2.70,.08)],.009,"3b3a37","plain",6)
	pipe([Vector3(PORCH[1]-.02,2.0,.085),Vector3(PORCH[1]-.03,.80,.085)],.008,"8f8d83","plain",6)
	solid("plain",12.35,2.62,.52,.34,.15,.17,"1b1b1c",.02,Basis(Vector3.RIGHT,.25))
	limb([Vector3(10.80,2.10,-1.40),Vector3(12.1,2.13,-1.39),Vector3(13.44,2.09,-1.40)],[.050,.046,.042])
	pipe([Vector3(12.0,2.02,-1.05),Vector3(13.5,2.05,-1.02)],.020,"7a4a38","wood",10)

# 바랜 골판(플라스틱). 비쳐 보이는 판에 골마다 가는 줄을 얹는다.
func clear_sheet(x0: float,x1: float,front_z: float,back_z: float,roof: Callable,tint: String) -> void:
	const PITCH := .076
	var n := roundi((x1-x0)/PITCH)
	for i in n:
		var a := lerpf(x0,x1,float(i)/n)
		var c := lerpf(x0,x1,float(i+1)/n)
		var m := (a+c)*.5
		var y0: float = float(roof.call(front_z))+.07
		var y1: float = float(roof.call(back_z))+.07
		film([Vector3(a,y0,front_z),Vector3(m,y0+.016,front_z),Vector3(m,y1+.016,back_z),Vector3(a,y1,back_z)],tint)
		film([Vector3(m,y0+.016,front_z),Vector3(c,y0,front_z),Vector3(c,y1,back_z),Vector3(m,y1+.016,back_z)],tint)

# --- 갈색 집 -------------------------------------------------------------------

const DOOR := [14.57,16.30,.045,2.14]
const LAST := 19.72

func brown_house() -> void:
	var small := [16.62,17.32,1.53,2.07]
	var side_door := [18.36,19.16,.045,2.05]
	shade(13.5,17.8,3.2,1.3,.45)
	ledge(13.5,LAST,2.52,.35,.35)
	plaster("calm_stucco",[13.55,LAST,-.1,3.5],BROWN_Z,BROWN,[DOOR,small,side_door],.10)
	patch("calm_stucco",Vector3(LAST,-.2,BROWN_Z),Vector3(0,0,-1.2),Vector3(0,3.7,0),Color(BROWN),.3)
	bricks(13.60,14.53,.02,1.47,BROWN_Z+.006,.128,GREY_TILE)
	bricks(16.34,17.52,.02,1.47,BROWN_Z+.006,.128,GREY_TILE)
	bricks(19.22,LAST-.01,.02,1.47,BROWN_Z+.006,.128,GREY_TILE)
	# 처마 밑으로 계단지게 나온 미장 띠
	solid("calm_stucco",(13.55+LAST)*.5,2.60,BROWN_Z+.08,LAST-13.55,.13,.20,"5e544a",.01)
	solid("calm_stucco",(13.55+LAST)*.5,2.76,BROWN_Z+.20,LAST-13.55,.20,.44,"544b43",.012)
	# 위층 앞의 얕은 지붕
	rust_slope(17.7,LAST+.15,-.05,-1.72,3.10,3.62,0.,0.,WORN_RUST)
	patch("wood",Vector3(17.7,3.06,-.55),Vector3(LAST-17.55,0,0),Vector3(0,-.12,.50),Color("33291f"),.4)
	# 작은 창과 옆문
	patch("plain",Vector3(small[0],small[2],BROWN_Z-.095),Vector3(small[1]-small[0],0,0),Vector3(0,small[3]-small[2],0),Color("202524"),.4)
	frame((small[0]+small[1])*.5,(small[2]+small[3])*.5,BROWN_Z-.03,small[1]-small[0]-.06,small[3]-small[2]-.06,[.5],"8f8468","steel",.032,[],true)
	frost(small[0]+.05,(small[0]+small[1])*.5-.02,small[2]+.05,small[3]-.05,BROWN_Z-.055,"51605f",false)
	patch("plain",Vector3(side_door[0],side_door[2],BROWN_Z-.095),Vector3(.8,0,0),Vector3(0,2.0,0),Color("23211d"),.4)
	frame(18.76,1.047,BROWN_Z-.04,.74,1.94,[],"8f8468","steel",.055,[.42],false)
	frost(18.44,19.08,.88,1.95,BROWN_Z-.060,"5a6460",false)
	solid("steel",18.76,.48,BROWN_Z-.050,.62,.74,.014,"8a8068",.004)
	# 기운 자국처럼 남은 창 옆 스위치와 초인종
	solid("plain",16.46,1.98,BROWN_Z+.030,.075,.12,.055,"1f3338",.010)
	solid("plain",16.60,1.36,BROWN_Z+.022,.042,.11,.016,"b4b2a8",.004)
	solid("plain",16.60,1.10,BROWN_Z+.022,.040,.13,.012,"a9a79c",.004)

func entrance() -> void:
	const TINT := "43342a"
	var x0: float = DOOR[0]
	var x1: float = DOOR[1]
	var z := BROWN_Z-.035
	var split := 1.68
	patch("plain",Vector3(x0,DOOR[2],BROWN_Z-.096),Vector3(x1-x0,0,0),Vector3(0,DOOR[3]-DOOR[2],0),Color("1d1b18"),.5)
	for x: float in [x0+.03,x1-.03]:
		solid("steel",x,(DOOR[2]+DOOR[3])*.5,z+.03,.06,DOOR[3]-DOOR[2],.10,TINT,.004)
	solid("steel",(x0+x1)*.5,DOOR[3]-.025,z+.03,x1-x0,.05,.10,TINT,.004)
	solid("steel",(x0+x1)*.5,split,z+.035,x1-x0-.1,.085,.11,TINT,.004)
	solid("steel",(x0+x1)*.5,DOOR[2]+.012,z+.035,x1-x0-.1,.03,.12,"77766f",.003)
	solid("steel",(x0+x1)*.5,1.90,z+.02,.05,.40,.05,TINT,.003)
	for k in 2:
		var a := lerpf(x0,x1,k*.5)+(.07 if k==0 else .035)
		var c := lerpf(x0,x1,(k+1)*.5)-(.035 if k==0 else .07)
		frost(a,c,1.73,2.08,z-.005,["666d6c","565d5d"][k],false)
	# 미닫이 두 짝: 무늬 유리와 갈색 가로대, 놋쇠빛 세로 살
	for k in 2:
		var a := lerpf(x0+.05,x1-.05,k*.5)-(.02 if k==1 else 0.)
		var c := lerpf(x0+.05,x1-.05,(k+1)*.5)+(.02 if k==0 else 0.)
		var d := z+(.028 if k==0 else -.002)
		for x: float in [a+.028,c-.028]:
			solid("steel",x,.86,d,.056,1.56,.030,TINT,.004)
		solid("steel",(a+c)*.5,1.605,d,c-a-.1,.06,.030,TINT,.004)
		solid("steel",(a+c)*.5,.125,d,c-a-.1,.11,.030,TINT,.004)
		solid("wood",(a+c)*.5,.80,d-.012,c-a-.1,.075,.014,"4d3625",.003)
		frost(a+.05,c-.05,.17,.77,d-.012,"3c4642",false)
		frost(a+.05,c-.05,.83,1.58,d-.012,"4d504a",false)
		var bars := [a+.12,a+.19,a+.26,c-.13] if k==0 else [a+.14,c-.26,c-.19,c-.12]
		for i in 4:
			var x: float = bars[i]
			var pts := [Vector3(x,.16,d+.034),Vector3(x,1.57,d+.034)]
			if k==0 and i<2:
				# 손잡이로 쓰는 두 줄은 허리 높이에서 한 번 꺾인다.
				pts = [Vector3(x+.035,.16,d+.040),Vector3(x+.035,1.12,d+.040),Vector3(x,1.24,d+.040),Vector3(x,1.57-.08*(1-i),d+.040)]
			pipe(pts,.0115,"bdb8ac","steel",10,.05)
	solid("steel",(x0+x1)*.5+.055,.76,z+.050,.030,.13,.012,"8c8a80",.004)
	# 붉은 우편함, 노란 표지, 계량기와 전선관
	solid("plain",14.24,1.33,BROWN_Z+.068,.40,.26,.11,"663a30",.018)
	solid("plain",14.24,1.452,BROWN_Z+.080,.42,.022,.13,"704236",.008)
	for x: float in [14.14,14.34]:
		solid("plain",x,1.245,BROWN_Z+.125,.085,.026,.004,"150f0d",.001)
	solid("skin_paint",14.47,1.93,BROWN_Z+.030,.105,.52,.022,"9a6c1c",.004)
	solid("skin_paint",14.47,1.90,BROWN_Z+.034,.107,.075,.024,"1d1b18",.004)
	for i in 5:
		solid("skin_paint",14.43+i*.020,2.07,BROWN_Z+.043,.006,.22,.003,"7d5615",.001)
	solid("plain",13.86,1.60,BROWN_Z+.075,.20,.27,.13,"6c6d62",.030)
	solid("plain",13.86,1.63,BROWN_Z+.143,.12,.12,.010,"454a48",.010)
	var white := "a3a49e"
	pipe([Vector3(13.99,1.48,BROWN_Z+.035),Vector3(13.99,2.30,BROWN_Z+.035)],.017,white,"steel",10)
	pipe([Vector3(13.6,2.31,BROWN_Z+.035),Vector3(17.56,2.40,BROWN_Z+.035)],.014,white,"steel",10)
	pipe([Vector3(13.99,2.26,BROWN_Z+.035),Vector3(13.99,2.37,BROWN_Z+.035)],.040,white,"steel",14)
	# 서쪽 홈통과 동쪽의 비스듬한 굵은 홈통
	pipe([Vector3(13.60,3.0,.45),Vector3(13.66,2.88,-.05),Vector3(13.67,2.70,BROWN_Z+.13),Vector3(13.67,.05,BROWN_Z+.13)],.048,"9aa19f","steel",16,.09)
	collar(Vector3(13.67,1.02,BROWN_Z+.13),Vector3(13.67,1.05,BROWN_Z+.13),.051,"74452f")
	pipe([Vector3(13.9,2.83,.66),Vector3(15.6,2.82,.44),Vector3(17.24,2.80,.24),Vector3(17.34,2.62,.20),Vector3(17.06,.13,-.27),Vector3(16.80,.075,-.30)],.055,"a5a6a0","steel",16,.12)
	collar(Vector3(17.095,.42,-.217),Vector3(17.099,.46,-.210),.058,"8a5a40")
	# 늘어진 전선과 둥근 뚜껑
	pipe([Vector3(15.2,2.98,.35),Vector3(15.23,2.45,.34),Vector3(15.18,2.22,.36)],.005,"8a7a56","plain",6)
	for item: Array in [[17.10,.02,.20],[17.52,-.16,.14]]:
		pipe([Vector3(item[0],.010,item[1]),Vector3(item[0],.026,item[1])],item[2],"2f302f","skin_mud",28)
		pipe([Vector3(item[0],.020,item[1]),Vector3(item[0],.031,item[1])],float(item[2])*.84,"3a3b39","skin_mud",28)

# --- 길 위의 지붕과 빨래 방 ----------------------------------------------------------

const CANOPY := [13.58,17.72]
const OUTER := 1.82

func canopy() -> void:
	var y := func(z: float) -> float: return remap(z,BROWN_Z,OUTER,3.20,2.98)
	const IRON := "54382e"
	patch("skin_paint",Vector3(CANOPY[0],float(y.call(BROWN_Z)),BROWN_Z),Vector3(CANOPY[1]-CANOPY[0],0,0),Vector3(0,float(y.call(OUTER))-float(y.call(BROWN_Z)),OUTER-BROWN_Z),Color("2a2521"),.35)
	# 골함석의 골이 밑에서 비친다.
	var n := roundi((CANOPY[1]-CANOPY[0])/.152)
	for i in n:
		var x: float = CANOPY[0]+(i+.5)*(CANOPY[1]-CANOPY[0])/n
		bar(Vector3(x,float(y.call(BROWN_Z))-.006,BROWN_Z+.02),Vector3(x,float(y.call(OUTER))-.006,OUTER-.02),.026,["352e28","2d2722","3d342c"][i%3])
	for z: float in [-.15,.42,1.0,1.55]:
		solid("wood",(CANOPY[0]+CANOPY[1])*.5,float(y.call(z))-.050,z,CANOPY[1]-CANOPY[0],.075,.045,"2b211b",.003)
	for x: float in [CANOPY[0]+.04,15.6,CANOPY[1]-.04]:
		bar(Vector3(x,float(y.call(BROWN_Z))-.12,BROWN_Z+.05),Vector3(x,float(y.call(OUTER))-.12,OUTER-.02),.075,IRON)
	solid("steel",(CANOPY[0]+CANOPY[1])*.5,2.93,OUTER-.02,CANOPY[1]-CANOPY[0]+.06,.11,.06,IRON,.004)
	for x: float in [13.84,17.60]:
		solid("steel",x,1.46,1.70,.085,2.92,.070,IRON,.004)
		solid("rust",x-.055,1.46,1.70,.012,2.90,.085,"4b3027",.002)
		solid("rust",x+.055,1.46,1.70,.012,2.90,.085,"4b3027",.002)
		pipe([Vector3(x,.015,1.70),Vector3(x,.075,1.70)],.135,"6b3a28","rust",22)
		bar(Vector3(x,2.45,1.70),Vector3(x,2.92,1.25),.05,IRON)
	# 초록 빨랫대와 집게, 받침 쇠
	var teal := "2f7f6b"
	solid("steel",15.96,1.46,1.76,.045,2.92,.045,"3f332c",.003)
	for item: Array in [[1.12,1.02],[2.02,1.90]]:
		pipe([Vector3(13.45,item[0],1.78),Vector3(16.22,item[1],1.82)],.017,teal,"steel",12)
		for x: float in [13.45,16.22]:
			var t := inverse_lerp(13.45,16.22,x)
			pipe([Vector3(x-.03,lerpf(item[0],item[1],t),1.78+.04*t),Vector3(x+.03,lerpf(item[0],item[1],t),1.78+.04*t)],.020,"a9aaa4" if x<14. else "1d1f1f","plain",12)
		for x: float in [13.86,15.96]:
			var t := inverse_lerp(13.45,16.22,x)
			var h := lerpf(item[0],item[1],t)
			solid("plain",x,h+.022,1.80,.030,.07,.045,"b2b2aa",.008)
			pipe([Vector3(x,h-.03,1.80),Vector3(x+.01,h-.05,1.845),Vector3(x,h+.01,1.86)],.005,"8a8c88","steel",6)

# 지붕 위로 올라간 빨래 방: 갈색 골함석 띠, 흰 살창, 납작한 지붕
func drying_room() -> void:
	const LOW := 3.03
	const MID := 3.92
	const HIGH := 6.36
	var flat := func(v: float) -> Callable: return func(_x: float) -> float: return v
	for side in 3:
		var wide := 0.
		home()
		if side==0:
			wall.origin = wall*Vector3(CANOPY[0],0,OUTER)
			wide = CANOPY[1]-CANOPY[0]
		elif side==1:
			face_west(CANOPY[0],-1.60)
			wide = OUTER+1.60
		else:
			face_east(CANOPY[1],OUTER)
			wide = OUTER+1.60
		tin_wall(0.,wide,flat.call(LOW),flat.call(MID),0.,["6a4a3c","734f40","604337"],"tin")
		patch("skin_paint",Vector3(0,MID,-.02),Vector3(wide,0,0),Vector3(0,HIGH-MID,0),Color("8f9190"),.4)
		var cells := roundi(wide/.46)
		for i in cells+1:
			solid("steel",wide*i/cells,(MID+HIGH)*.5,.010,.040,HIGH-MID,.040,"a3a39d",.003)
		for k in 6:
			solid("steel",wide*.5,lerpf(MID,HIGH,k/5.),.014,wide,.036,.036,"a3a39d",.003)
		solid("wood",wide*.5,MID-.02,.030,wide+.06,.06,.05,"5a3d31",.004)
		solid("wood",wide*.5,LOW-.01,.020,wide+.06,.08,.05,"4d342a",.004)
		for x: float in [0.,wide]:
			solid("wood",x,(LOW+HIGH)*.5,.0,.09,HIGH-LOW,.09,"5a3d31",.004)
	home()
	solid("steel",(CANOPY[0]+CANOPY[1])*.5,HIGH+.09,(OUTER-2.7)*.5,CANOPY[1]-CANOPY[0]+.42,.10,OUTER+2.7+.42,"463a34",.012)
	solid("steel",(CANOPY[0]+CANOPY[1])*.5,HIGH+.02,(OUTER-2.7)*.5,CANOPY[1]-CANOPY[0]+.26,.06,OUTER+2.7+.26,"2f2723",.006)
	pipe([Vector3(CANOPY[0]-.05,HIGH-.02,OUTER+.09),Vector3(CANOPY[0]-.05,LOW+.55,OUTER+.09),Vector3(CANOPY[0]+.55,LOW+.35,OUTER+.09)],.030,"a09f97","steel",12,.08)

# --- 바닥 --------------------------------------------------------------------

func path_floor() -> void:
	home()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for area: Array in [[-.26,10.12,.26,1.62,1.],[10.12,13.46,.05,1.62,.8],[13.46,18.32,-.56,1.62,.52],[18.32,19.74,-.56,.28,.52]]:
		var nx := ceili((float(area[1])-float(area[0]))/.25)
		var nz := ceili((float(area[3])-float(area[2]))/.17)
		for i in nx:
			for j in nz:
				for q: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
					var x := lerpf(area[0],area[1],float(i+q.x)/nx)
					var z := lerpf(area[2],area[3],float(j+q.y)/nz)
					var y := .010+.010*(noise(Vector2(x*1.3,z*1.9))-.5)
					var p := wall*Vector3(x,y,z)
					# 관을 메운 아스팔트 띠가 없는 쪽(음수)으로 길이를 민다.
					st.set_uv(Vector2(x-40.,(z-float(area[2]))*float(area[4])))
					st.set_uv2(Vector2(p.x,-p.z))
					st.add_vertex(p)
	st.index()
	st.generate_normals()
	line_at = PackedFloat32Array([0.,0.,0.,0.,0.,0.,0.,0.,0.,0.])
	var node := MeshInstance3D.new()
	node.name = "PathFloor"
	node.mesh = st.commit()
	# 사진의 길은 금이 가늘다.
	var coat := lane_coat()
	var thin := Shader.new()
	thin.code = HareSwap.text(coat.shader.code,["col *= 1.-.62*max(","col *= 1.-.34*max("])
	coat.shader = thin
	node.material_override = coat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 120.
	add_child(node)

# 돌계단에서 들어서는 네 단과 위 골목으로 오르는 열한 단
func stone_steps() -> void:
	const TONES := ["66635a","5e5b53","6d6a60","59574f"]
	for i in 4:
		solid("skin_mortar",-1.95+i*.55 if i==0 else -1.30+(i-1)*.35+.18,-.71+i*.18-.16,.98,.68 if i==0 else .40,.32,1.40,TONES[i],.022)
	for i in 11:
		var x := 18.30+i*.40
		var y := .17*(i+1)
		solid("skin_mortar",x+.225,y-.14,.80,.47,.28,1.15+.03*(i%3),TONES[(i*3)%4],.024)
		solid("skin_mud",x+.225,y-1.0,.80,.44,1.6,1.12,"4b4941",.004)

# 낭떠러지 쪽의 낮은 턱. 그 위와 옆에 못 쓰게 된 관과 난간, 널이 쌓였다.
func edge_curb() -> void:
	home()
	for run: Vector2 in [Vector2(-.25,GAP_X[0]),Vector2(GAP_X[1],18.35)]:
		worn_curb(Vector3(run.x,.05,1.74),Vector3(run.y,.05,1.74))

# 문과 창의 무늬 유리. 알갱이 유리보다 무늬가 크고 매끈하다.
func frost(x0: float,x1: float,y0: float,y1: float,z: float,tint: String,paper: bool) -> void:
	patch("pebble_paper" if paper else "frost",Vector3(x0,y0,z),Vector3(x1-x0,0,0),Vector3(0,y1-y0,0),Color(tint),.25,.37)

func recipe(skin: String) -> Array:
	return super.recipe("pebble" if skin=="frost" else skin)

func skin_material(skin: String) -> ShaderMaterial:
	if skin!="frost":
		return super.skin_material(skin)
	var made := super.skin_material("pebble").duplicate() as ShaderMaterial
	var shader := Shader.new()
	shader.code = HareSwap.text(made.shader.code,["pg_slope.x*1.6-pg_slope.y*2.2,-.55,1.2","pg_slope.x*.45-pg_slope.y*.6,-.25,.4","NORMAL_MAP_DEPTH = .8","NORMAL_MAP_DEPTH = .45","ROUGHNESS = .22","ROUGHNESS = .10"])
	made.shader = shader
	made.set_shader_parameter("pg_grain",21.)
	return made

# 관을 두른 고리
func collar(a: Vector3,c: Vector3,r: float,tint: String) -> void:
	const N := 18
	var way := (c-a).normalized()
	var side := way.cross(Vector3.BACK).normalized()
	var other := side.cross(way)
	for i in N:
		var n0 := side*cos(TAU*i/N)+other*sin(TAU*i/N)
		var n1 := side*cos(TAU*(i+1)/N)+other*sin(TAU*(i+1)/N)
		var p := [a+n0*r,a+n1*r,c+n1*r,c+n0*r]
		var ns := [n0,n1,n1,n0]
		if (p[1]-p[0] as Vector3).cross(p[3]-p[0]).dot(n0+n1)<0.:
			p = [p[1],p[0],p[3],p[2]]
			ns = [n1,n0,n0,n1]
		quad("steel",p,ns,[Vector2.ZERO,Vector2(.02,0),Vector2(.02,.04),Vector2(0,.04)],Color(tint))
