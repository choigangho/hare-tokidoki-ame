extends "res://world/districts/east/AlleyEast.gd"
## 학교 계단 아래의 갈색 널벽 집과 그 앞길. N110·N107·N103 사진에서 읽었다.
## 비대칭 박공집, 길 쪽으로 내어 지은 부엌채, 화강암 축대와 현관 계단, 도랑, 콘크리트 길바닥이다.
## 치수는 세 지점 사진을 함께 풀어 쟀다. 집 뒤쪽과 유리 안쪽은 지어냈다.
const HOME := Vector3(285.14,19.17,-181.28)
const RIGHT := Vector3(.41472,0,.90995)
const RED_WALL := "6a5040"
const TAN_WALL := "6b5038"
const DARK := "3b2e24"
const TIMBER := "352b23"
const RUST := ["4d3029","563930","462b26","5c4338","402823","524239"]
const WORN_RUST := ["5b3a32","684c43","51332c","6c5a54","57382f","5c5957"]
const STONE_GREY := ["505150","5a5a57","464746","62615c","4d4c49","545553"]
# 용마루 자리와 두 비탈. 북쪽 비탈이 길고 가파르다.
const RIDGE_X := 6.05
const RIDGE_Y := 4.96
const FALL_N := .5008
const FALL_S := .335
const BACK_Z := 10.2
const LEDGE_Z := 1.35
const FOOT_Z := 1.28
# 도랑의 가운데 선(집 틀의 x, z). tools/world/school_front.py의 DITCH와 같다.
const DITCH := [Vector2(-.72,-.1),Vector2(-.72,.85),Vector2(-.45,1.25),Vector2(.0,1.45),Vector2(4.70,1.45)]
const DITCH_SOUTH := [Vector2(6.98,1.52),Vector2(11.5,1.52)]
const HALF := .15
# 길바닥의 테두리(집 틀의 x, z)
const ROAD := [Vector2(-2.45,-9.),Vector2(.48,-9.),Vector2(.48,1.2),Vector2(4.72,1.35),Vector2(4.72,1.9),Vector2(6.80,1.9),Vector2(6.96,1.3),
	Vector2(11.6,1.3),Vector2(12.4,1.0),Vector2(19.4,1.0),Vector2(19.4,6.),Vector2(15.4,7.1),Vector2(11.15,7.3),Vector2(10.75,6.6),Vector2(8.9,6.25),Vector2(6.,6.45),Vector2(3.4,6.95),
	Vector2(1.75,7.35),Vector2(.0,7.3),Vector2(-3.4,7.45),Vector2(-3.6,7.75),Vector2(-5.42,7.95),Vector2(-5.05,1.60),Vector2(-5.3,.05),Vector2(-2.95,-.32),Vector2(-2.47,-.32)]

func build_house(record: Dictionary,village: Node3D,height: Callable) -> void:
	start(village,height)
	dice.seed = 1107
	low()
	wall = Transform3D(Basis(RIGHT,Vector3.UP,RIGHT.cross(Vector3.UP)),HOME)
	ledges.clear()
	shades.clear()
	front_wall()
	doorway()
	side_walls()
	main_roof()
	kitchen()
	cupboard()
	porch_roof()
	footing(village)
	steps()
	ditch(DITCH)
	ditch(DITCH_SOUTH)
	finish_coats()
	# 골함석이 제 골에 그림자를 드리우면 기와처럼 가로줄이 진다. 그늘은 처마 밑면이 대신 드리운다.
	for node: MeshInstance3D in find_children("*rust*","MeshInstance3D",true,false):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for node: MeshInstance3D in find_children("*_wood","MeshInstance3D",true,false):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	road_floor()
	if not record.is_empty():
		# 아래쪽은 학교 담이 가까워 비탈이 좁아진다.
		slope(record.lips.slice(0,22),0,1.78)
		slope(record.lips.slice(21),0,.50)
		slope(record.lips,1,2.2)

func roof_y(x: float) -> float:
	return RIDGE_Y-((RIDGE_X-x)*FALL_N if x<RIDGE_X else (x-RIDGE_X)*FALL_S)

# --- 벽 ------------------------------------------------------------------

# 나뭇결을 찍은 세로 골 외벽 판
func siding(area: Array,z: float,tint: String,holes := [],depth := .0) -> void:
	for c: Array in open_columns(area,holes):
		patch("plank",Vector3(c[0],c[2],z),Vector3(c[1]-c[0],0,0),Vector3(0,c[3]-c[2],0),Color(tint),.3,.091)
	if depth>0.:
		for hole: Array in holes:
			reveal("wood",hole,z,z-depth,DARK)

func front_wall() -> void:
	const BASE := 1.80
	shade(4.35,7.2,2.2,2.3,.42)
	ledge(6.96,11.36,.35,.35,.6)
	siding([-.10,11.36,-.05,BASE],.0,RED_WALL,[[4.90,6.86,-.05,1.78]],.10)
	# 지붕선까지 올라가는 윗벽
	var n := 48
	for i in n:
		var a := lerpf(-.10,11.36,float(i)/n)
		var c := lerpf(-.10,11.36,float(i+1)/n)
		var ya := maxf(BASE,roof_y(a)-.30)
		var yc := maxf(BASE,roof_y(c)-.30)
		var mid_a := lerpf(BASE,ya,.5)
		var mid_c := lerpf(BASE,yc,.5)
		for pair: Array in [[BASE,BASE,mid_c,mid_a],[mid_a,mid_c,yc,ya]]:
			var p := [Vector3(a,pair[0],0),Vector3(c,pair[1],0),Vector3(c,pair[2],0),Vector3(a,pair[3],0)]
			quad("plank",p,[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],p.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.y)),Color(RED_WALL),.091)
	# 판을 이은 자리의 가는 띠
	solid("wood",(7.3+11.36)*.5,2.06,.006,11.36-7.3,.012,.012,"4c3026",.002)
	solid("wood",11.35,1.35,.012,.055,2.8,.05,"553628",.004)

func side_walls() -> void:
	# 북쪽 벽의 서쪽 끝. 그 뒤로는 LaneRow.gd의 물러선 벽이 이어진다.
	var keep := turn_side(.0,2.72,false)
	ledge(0,2.72,.3,.35,.7)
	shade(0,2.72,1.7,.6,.35)
	siding([0,2.72,-.3,1.84],.0,"7a5a34",[[.40,1.09,1.25,1.66]],.05)
	sash(.40,1.09,1.25,1.66,-.03,2,"6d4d31")
	turn_back(keep)
	keep = turn_side(11.36,BACK_Z,true)
	shade(0,BACK_Z,2.7,1.1,.45)
	siding([0,BACK_Z,-1.9,roof_y(11.36)-.12],.0,"63402f",[[2.0,3.6,.9,1.9]],.06)
	sash(2.0,3.6,.9,1.9,-.03,2,"b8b9b2")
	turn_back(keep)
	var tall := RIDGE_Y-.2
	patch("plank",Vector3(11.36,-1.9,-BACK_Z),Vector3(.45-11.36,0,0),Vector3(0,tall*.5+1.9,0),Color("6a5040"),.8,.091)

# --- 지붕 -----------------------------------------------------------------

func main_roof() -> void:
	const OVER := .55
	const WEST := -.40
	const EAST := 12.05
	var keep := wall
	# 남쪽 비탈은 기와, 북쪽 비탈의 녹슨 골함석은 LaneRow.gd가 덮는다. 뒤쪽은 벽이 물러선 만큼 처마도 짧다.
	wall = keep*Transform3D(Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT),Vector3(RIDGE_X,0,0))
	eave(-OVER,BACK_Z+.1,roof_y(EAST)-.05,RIDGE_Y-.05,EAST-RIDGE_X,.0,"4f5153")
	wall = keep*Transform3D(Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT),Vector3(RIDGE_X,0,0))
	var run := RIDGE_X-WEST
	var fall_y := RIDGE_Y-roof_y(WEST)
	var short := (run-.72)/run
	patch("wood",Vector3(-2.75,RIDGE_Y-.07,0),Vector3(2.75+OVER,0,0),Vector3(0,-fall_y,run),Color("261d17"),.7)
	patch("wood",Vector3(-BACK_Z-.1,RIDGE_Y-.07,0),Vector3(BACK_Z+.1-2.75,0,0),Vector3(0,-fall_y,run)*short,Color("261d17"),.7)
	var tilt := Basis(Vector3.RIGHT,atan2(fall_y,run))
	var long := Vector2(run,fall_y).length()
	for i in 24:
		var z := lerpf(-BACK_Z,OVER-.10,i/23.)
		var part := 1. if z>-2.70 else short-.08
		solid("wood",z,RIDGE_Y-fall_y*.5*part-.10,run*.5*part,.05,.07,long*part-.05,TIMBER,.005,tilt)
	wall = keep
	# 박공 끝: 겹쳐 댄 널 두 장, 밖으로 나온 도리, 끝을 덮는 함석 띠
	for side: Array in [[WEST,FALL_N],[EAST,FALL_S]]:
		var x: float = side[0]
		var y := roof_y(x)
		bar_board(Vector3(RIDGE_X,RIDGE_Y-.13,OVER-.02),Vector3(x,y-.13,OVER-.02),.17,.030,"251c16")
		bar_board(Vector3(RIDGE_X,RIDGE_Y-.25,OVER-.12),Vector3(x,y-.25,OVER-.12),.15,.045,"1e1713")
		bar_board(Vector3(RIDGE_X,RIDGE_Y-.02,OVER+.01),Vector3(x,y-.02,OVER+.01),.07,.020,"6b4a3d" if x<0. else "56524b")
		var count := 6 if x<0. else 5
		for i in count:
			var t := (i+.55)/count
			var px := lerpf(RIDGE_X,x,t)
			solid("wood",px,roof_y(px)-.24,OVER*.5-.02,.11,.13,OVER+.06,"2a201a",.010)
	solid("wood",RIDGE_X,RIDGE_Y-.27,OVER*.5-.02,.13,.17,OVER+.06,"2a201a",.010)
	# 용마루와 둥근 마구리
	for k in 3:
		solid("bare",RIDGE_X,RIDGE_Y+.03+k*.052,(OVER-BACK_Z)*.5,.34-k*.07,.05,BACK_Z+OVER+.04,["484b4d","515457","5b5e60"][k],.012)
	pipe([Vector3(RIDGE_X,RIDGE_Y+.15,-BACK_Z),Vector3(RIDGE_X,RIDGE_Y+.15,OVER+.02)],.075,"565a5c","bare",14)
	pipe([Vector3(RIDGE_X,RIDGE_Y+.09,OVER-.02),Vector3(RIDGE_X,RIDGE_Y+.09,OVER+.07)],.165,"46423d","bare",22)
	pipe([Vector3(RIDGE_X,RIDGE_Y+.09,OVER+.06),Vector3(RIDGE_X,RIDGE_Y+.09,OVER+.085)],.105,"57524b","bare",18)

# 박공널처럼 비스듬히 선 긴 널. from과 to는 널 가운데를 지난다.
func bar_board(from: Vector3,to: Vector3,high: float,thick: float,tint: String) -> void:
	var along := (to-from).normalized()
	var up := Vector3.BACK.cross(along)
	if up.y<0.:
		up = -up
	var axes := Basis(along,up,along.cross(up))
	var m := (from+to)*.5
	solid("wood",m.x,m.y,m.z,from.distance_to(to),high,thick,tint,.005,axes)

# 골함석 비탈. 왼쪽과 오른쪽 끝을 비스듬히 접을 수 있다(left, right는 접히는 폭).
# 골마다 녹의 짙기가 다르고 장이 겹치는 줄은 어둡다.
func rust_slope(x0: float,x1: float,front_z: float,back_z: float,low_y: float,high_y: float,left: float,right: float,tones: Array) -> void:
	const PITCH := .076
	const PART := 6
	var n := Vector3(0,front_z-back_z,high_y-low_y).normalized()
	var waves := maxi(1,roundi((x1-x0)/PITCH))
	var strips := waves*PART
	var long := Vector2(front_z-back_z,high_y-low_y).length()
	var lines := maxi(3,ceili(long/.55))
	var hues := []
	for w in waves:
		var tone := Color(tones[dice.randi()%tones.size()])
		if w%9==0:
			tone = tone.darkened(.2)
		# 골 하나하나보다 여러 골에 걸친 얼룩이 크게 보이도록 이웃 색과 섞는다.
		tone = tone.lerp(Color(tones[(w/7)%tones.size()]),.65)
		hues.append(tone.darkened(.07*dice.randf()))
	var spots := []
	for w in waves:
		spots.append([dice.randf(),dice.randf()])
	for i in strips:
		var xs := [lerpf(x0,x1,float(i)/strips),lerpf(x0,x1,float(i+1)/strips)]
		var hs := []
		var ns := []
		for k in 2:
			var t := float((i+k)%PART)/PART*TAU
			hs.append(sin(t)*.0115)
			ns.append((n+Vector3(-cos(t)*.8,0,0)).normalized())
		var w := i/PART
		for j in lines:
			var ts := [float(j)/lines,float(j+1)/lines]
			var p := []
			for q: Array in [[0,0],[1,0],[1,1],[0,1]]:
				var x: float = xs[q[0]]
				var cap := 1.
				if left>0.:
					cap = minf(cap,clampf((x-x0)/left,0.,1.))
				if right>0.:
					cap = minf(cap,clampf((x1-x)/right,0.,1.))
				var t: float = minf(ts[q[1]],cap)
				p.append(Vector3(x,lerpf(low_y,high_y,t),lerpf(front_z,back_z,t))+n*float(hs[q[0]]))
			if (p[0] as Vector3).distance_to(p[3])<.001 and (p[1] as Vector3).distance_to(p[2])<.001:
				continue
			# 아래 끝과 겹친 자리에 녹이 짙고, 군데군데 옅은 바탕이 남는다.
			var tone: Color = hues[w]
			if float(spots[w][1])>.82:
				tone = tone.lerp(Color("8b7a70"),.35*smoothstep(.0,1.,ts[0]))
			tone = tone.darkened(.14*(1.-smoothstep(.0,.35,ts[0])))
			quad("rust",p,[ns[0],ns[1],ns[1],ns[0]],[Vector2(xs[0],ts[0]*long),Vector2(xs[1],ts[0]*long),Vector2(xs[1],ts[1]*long),Vector2(xs[0],ts[1]*long)],tone,spots[w][0])

# --- 부엌채 ----------------------------------------------------------------

func kitchen() -> void:
	const X0 := .45
	const X1 := 3.87
	const Z := 1.10
	const EAVE := 1.95
	const TOP := 2.80
	const REACH := 1.50
	var keep := wall
	wall = keep*Transform3D(Basis.IDENTITY,Vector3(0,0,Z))
	shade(X0,X1,2.05,.95,.5)
	ledge(X0,X1,.30,.38,.8)
	var holes := [[.57,2.12,1.19,1.98],[2.22,3.71,1.19,1.99]]
	siding([X0,X1,-.08,2.12],.0,TAN_WALL,holes,.05)
	for k in 2:
		var h: Array = holes[k]
		dim_window(h,k)
		solid("steel",(h[0]+h[1])*.5,h[2]-.012,.035,h[1]-h[0]+.04,.020,.075,"b9b4a2",.004)
	# 창 사이의 어두운 기둥, 벽 밑의 토대
	solid("wood",2.17,1.58,.006,.10,.86,.03,DARK,.004)
	pipe([Vector3(3.04,.93,.036),Vector3(3.04,1.075,.034)],.024,"6d7376","steel",14)
	solid("wood",(X0+X1)*.5,-.105,-.03,X1-X0+.02,.055,.10,"5a4a3b",.005)
	for x: float in [X0+.02,X1-.02]:
		solid("wood",x,1.0,.010,.05,2.15,.035,"3f2c21",.004)
	wall = keep
	ledges.clear()
	shades.clear()
	keep = turn_side(X1,Z,true)
	# 남쪽 옆면. 앞벽 끝에서 본채까지다.
	wall = keep*Transform3D(Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT),Vector3(X1,0,Z))
	shade(0,Z,2.6,1.2,.45)
	siding([0,Z,-.08,2.55],.0,"4b352b")
	turn_back(keep)
	keep = wall
	wall = keep*Transform3D(Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT),Vector3(X0,0,0))
	# 북쪽 옆면의 널문
	shade(0,Z,2.0,.9,.5)
	siding([0,Z,-.08,2.05],.0,"33271f",[[.12,.92,-.05,1.72]],.05)
	boards([.14,.90,-.04,1.70],-.035,"4a3427",[],.127,.012)
	for y: float in [.25,1.35]:
		solid("wood",.52,y,-.012,.72,.075,.022,"3f2c21",.004)
	for x: float in [.115,.925]:
		solid("wood",x,.84,.012,.05,1.80,.04,DARK,.004)
	pipe([Vector3(.80,.88,-.02),Vector3(.80,.88,.045)],.020,"8d8a80","steel",12)
	turn_back(keep)
	# 앞과 북쪽으로 흐르는 골함석. 귀마루에는 흰 띠를 씌웠다.
	const WEST := -.38
	const HIP := 2.17
	rust_slope(WEST,4.30,REACH,.0,EAVE,TOP,HIP,0.,RUST)
	keep = wall
	wall = keep*Transform3D(Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT),Vector3.ZERO)
	rust_slope(.0,REACH,-WEST,WEST+.38-HIP-WEST,EAVE,TOP,0.,REACH,RUST)
	wall = keep
	var tip := Vector3(WEST,EAVE+.03,REACH)
	var peak := Vector3(WEST+HIP,TOP+.03,0)
	bar_flat(tip,peak,.17,"b9b2a6")
	# 처마 밑면과 서까래, 앞 도리
	var under := func(x: float,t: float) -> Vector3: return Vector3(x,lerpf(EAVE,TOP,t)-.05,lerpf(REACH,0.,t))
	for p: Array in [[under.call(WEST,0.),under.call(WEST+HIP,0.),under.call(WEST+HIP,1.),under.call(WEST+HIP*.5,.5)],[under.call(WEST+HIP,0.),under.call(4.30,0.),under.call(4.30,1.),under.call(WEST+HIP,1.)]]:
		quad("wood",[p[3],p[2],p[1],p[0]],[Vector3.DOWN,Vector3.DOWN,Vector3.DOWN,Vector3.DOWN],[p[3],p[2],p[1],p[0]].map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.z)),Color("2b211a"))
	var tilt := Basis(Vector3.RIGHT,atan2(TOP-EAVE,REACH))
	var long := Vector2(REACH,TOP-EAVE).length()
	for i in 11:
		var x := lerpf(X0-.6,4.22,i/10.)
		var reach := clampf((x-WEST)/HIP,.0,1.)
		if reach>.12:
			solid("wood",x,lerpf(EAVE,TOP,reach*.5)-.085,REACH*(1.-reach*.5),.045,.055,long*reach-.06,"2c221b",.005,tilt)
	solid("wood",(X0+X1)*.5,2.10,Z+.02,X1-X0+.25,.10,.09,"3a2c22",.006)
	solid("wood",(WEST+4.30)*.5,EAVE-.045,REACH-.03,4.30-WEST-.04,.045,.035,"33271f",.005)
	solid("wood",WEST+.03,EAVE-.045,REACH*.5,.035,.045,REACH-.04,"33271f",.005)
	# 지붕 옆 끝의 널
	bar_board(Vector3(4.29,TOP-.06,.0),Vector3(4.29,TOP-.06,.0)+Vector3(.001,EAVE-TOP,REACH),.09,.025,"33271f")

# 부엌채와 현관 사이에 놓인 키 낮은 찬장. 위에 살림살이가 얹혀 있다(HillGoods.gd).
func cupboard() -> void:
	const L := 3.90
	const R := 4.74
	const FRONT := .98
	var keep := wall
	wall = keep*Transform3D(Basis.IDENTITY,Vector3(0,0,FRONT))
	shade(L,R,.02,.45,.8)
	patch("plank",Vector3(L,-.09,0),Vector3(R-L,0,0),Vector3(0,.69,0),Color("3a2c22"),.2,.14)
	for y: float in [.02,.55]:
		solid("wood",(L+R)*.5,y,.010,R-L,.060,.022,"2e221a",.004)
	wall = keep*Transform3D(Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT),Vector3(R,0,FRONT))
	patch("plank",Vector3(0,-.09,0),Vector3(FRONT-.12,0,0),Vector3(0,.69,0),Color("33261d"),.2,.14)
	wall = keep
	solid("wood",(L+R)*.5,.615,FRONT*.5+.06,R-L+.06,.034,FRONT-.06,"4a3a2e",.006)

# 알루미늄 두 짝 창. 안은 어둡고 한쪽에만 바랜 천이 비친다.
func dim_window(h: Array,k: int) -> void:
	var tint := "aca690" if k==0 else "b7b3a6"
	var mid := (float(h[0])+float(h[1]))*.5
	patch("plain",Vector3(h[0],h[2],-.075),Vector3(h[1]-h[0],0,0),Vector3(0,h[3]-h[2],0),Color("1b1a17"),.4)
	frame(mid,(h[2]+h[3])*.5,-.004,h[1]-h[0]-.058,h[3]-h[2]-.058,[.5],tint,"steel",.042,[],true)
	if k==0:
		curtain(mid+.05,float(h[1])-.06,float(h[2])+.05,float(h[3])-.05,-.052,"6f6853",.09,.007,.4)
		solid("steel",mid+.36,(h[2]+h[3])*.5,-.012,.030,h[3]-h[2]-.08,.018,tint,.003)
	else:
		patch("plain",Vector3(mid+.04,h[2]+.05,-.050),Vector3(h[1]-mid-.10,0,0),Vector3(0,(h[3]-h[2])*.34,0),Color("4f4a40"),.3)
		for i in 5:
			var x := mid+.12+i*.115
			pipe([Vector3(x,h[2]+.05,-.040),Vector3(x,h[2]+.17+.05*(i%3),-.040)],.026+.006*(i%2),["8b8370","6d7568","9a917c","77604a","858783"][i],"plain",10)

# 비스듬한 귀마루를 덮는 접은 함석 띠
func bar_flat(from: Vector3,to: Vector3,wide: float,tint: String) -> void:
	var along := (to-from).normalized()
	var side := along.cross(Vector3.UP).normalized()
	var up := side.cross(along).normalized()
	for s: float in [-1.,1.]:
		var lean := Basis(along,s*.42)
		var axes := Basis(along,lean*up,lean*side)
		var m := (from+to)*.5+side*s*wide*.23
		solid("steel",m.x,m.y,m.z,from.distance_to(to),.012,wide*.52,tint,.003,axes)

# --- 현관 -------------------------------------------------------------------

func porch_roof() -> void:
	const X0 := 4.38
	const X1 := 7.18
	const LOW := 2.20
	const HIGH := 2.69
	const REACH := 1.05
	rust_slope(X0,X1,REACH,.0,LOW,HIGH,0.,0.,["5b352c","66402f","4f2e27","6f5144","5a4640"])
	patch("wood",Vector3(X0,HIGH-.05,0),Vector3(X1-X0,0,0),Vector3(0,LOW-HIGH,REACH),Color("35281f"),.5)
	var tilt := Basis(Vector3.RIGHT,atan2(HIGH-LOW,REACH))
	var long := Vector2(REACH,HIGH-LOW).length()
	for i in 7:
		solid("wood",lerpf(X0+.08,X1-.08,i/6.),(LOW+HIGH)*.5-.085,REACH*.5,.05,.06,long-.05,"2c221b",.005,tilt)
	solid("wood",(X0+X1)*.5,LOW-.10,REACH-.22,X1-X0-.05,.10,.09,"2d221a",.007)
	solid("wood",(X0+X1)*.5,HIGH+.02,.02,X1-X0,.06,.05,"33271f",.005)
	# 벽에 붙은 기둥과 휜 까치발
	for x: float in [4.82,6.95]:
		solid("wood",x,1.05,.055,.115,2.25,.11,"3a2a20",.010)
		var curve := []
		for k in 7:
			var a := k/6.*PI*.5
			curve.append(Vector3(x,1.62+.50*sin(a),.10+.74*(1.-cos(a))))
		for k in 6:
			var p: Vector3 = curve[k]
			var q: Vector3 = curve[k+1]
			solid("wood",x,(p.y+q.y)*.5,(p.z+q.z)*.5,.075,p.distance_to(q)+.03,.10,"3a2a20",.012,Basis(Vector3.RIGHT,atan2(q.z-p.z,q.y-p.y)))

func doorway() -> void:
	const L := 4.93
	const M := 5.92
	const R := 6.84
	const TOP := 1.75
	const Z := -.09
	patch("plain",Vector3(L-.03,-.05,Z-.03),Vector3(R-L+.06,0,0),Vector3(0,TOP+.05,0),Color("1c1814"),.5)
	solid("wood",(L+R)*.5,TOP+.005,-.02,R-L+.06,.055,.14,DARK,.005)
	solid("skin_stone",(L+R)*.5,-.03,.02,R-L+.10,.07,.26,"6f6a60",.010)
	for x: float in [L-.012,R+.012]:
		solid("wood",x,.86,-.02,.045,1.76,.13,DARK,.005)
	# 왼쪽: 금빛 알루미늄 방충문. 안쪽의 띠살 창이 비친다.
	var gold := "93764a"
	for x: float in [L+.035,M-.02]:
		solid("steel",x,.87,Z+.075,.045,1.68,.03,gold,.004)
	for item: Array in [[.05,.075],[.93,.045],[1.69,.05]]:
		solid("steel",(L+M)*.5,item[0],Z+.075,M-L-.02,item[1],.028,gold,.004)
	patch("plain",Vector3(L+.05,.08,Z+.045),Vector3(M-L-.08,0,0),Vector3(0,.72,0),Color("4a3a2b"),.3)
	patch("plain",Vector3(L+.05,.80,Z+.045),Vector3(M-L-.08,0,0),Vector3(0,.88,0),Color("3a3027"),.3)
	for x: float in [L+.43,L+.55]:
		solid("wood",x,.87,Z+.055,.040,1.62,.016,"241a14",.003)
	for y: float in [.42,.78,1.22]:
		solid("wood",(L+M)*.5,y,Z+.054,M-L-.10,.035 if y!=.78 else .085,.014,"2c2019",.003)
	# 오른쪽: 붉은 갈색 나무문. 유리 안에 흰 커튼이 드리웠다.
	var brown := "5b3527"
	for x: float in [M+.04,M+.44,M+.52,R-.035]:
		solid("wood",x,.87,Z+.045,.050,1.68,.034,brown,.004)
	for item: Array in [[.06,.11],[.73,.085],[1.68,.06]]:
		solid("wood",(M+R)*.5,item[0],Z+.044,R-M-.03,item[1],.032,brown,.004)
	for item: Array in [[M+.065,M+.415],[M+.545,R-.06]]:
		curtain(item[0],item[1],.26,1.66,Z+.012,"b9b8ae",.075,.010,dice.randf()*TAU)
		patch("plain",Vector3(item[0],.11,Z+.008),Vector3(float(item[1])-float(item[0]),0,0),Vector3(0,.17,0),Color("5d5a52"),.3)
	glaze(M+.06,R-.055,.11,1.66,Z+.036)
	solid("steel",R-.05,.76,Z+.068,.030,.11,.012,"b7b2a4",.003)

# --- 축대와 계단 --------------------------------------------------------------

func road_y(x: float,z: float) -> float:
	var p := wall*Vector3(x,0,z)
	var y: float = ground.call(Vector2(p.x,p.z))
	return y-HOME.y if is_finite(y) else NAN

func footing(village: Node3D) -> void:
	# [왼쪽, 오른쪽, 윗면, 앞면, 갓돌 두께, 돌 크기]
	for part: Array in [[-.05,4.74,-.10,FOOT_Z,.21,.46],[6.96,11.40,.0,LEDGE_Z,.10,.33]]:
		var x0: float = part[0]
		var x1: float = part[1]
		var top: float = part[2]
		var z: float = part[3]
		var thick: float = part[4]
		var bases := []
		var tops := []
		var n := 12
		for i in n+1:
			var x := lerpf(x0,x1,float(i)/n)
			var low_y := road_y(x,1.95)
			if is_nan(low_y):
				low_y = lerpf(-.35,-1.32,clampf(x/11.4,0.,1.))
			bases.append(wall*Vector3(x,low_y-.30,z-.03))
			tops.append(wall*Vector3(x,top-thick+.01,z-.045))
		Stone.wall(self,village,bases,tops,1.,part[5],STONE_GREY,"HouseFooting",roundi(x0*10.)+111,1.,.75,{"laid":-1.,"plain":true})
		# 윗면과 속. 앞쪽은 갓돌이나 시멘트로 마감했다.
		solid("skin_mud",(x0+x1)*.5,top-.06,(z-.34)*.5,x1-x0,.12,z-.30,"55534c",.012)
		if thick>.15:
			var x := x0
			while x<x1-.01:
				var w := minf(dice.randf_range(1.05,1.75),x1-x)
				if x1-x-w<.5:
					w = x1-x
				solid("skin_stone",x+w*.5,top-thick*.5+.004*dice.randf(),z-.17+.010*dice.randf(),w-.010,thick,.36,["4d4e4c","565754","474846"][dice.randi()%3],.018)
				x += w
		else:
			# 덧바른 시멘트 끝. 길게 부어 이음이 드물다.
			var cuts := [x0,x0+1.35,x0+2.05,x0+3.45,x1]
			for i in 4:
				solid("skin_mud",(cuts[i]+cuts[i+1])*.5,top-.055+.003*(i%2),z-.17+.008*(i%2),cuts[i+1]-cuts[i]+.002,.115,.35,["525350","565753","4e4f4c","545451"][i],.024)
	# 북쪽 옆면과 뒤로 이어지는 시멘트 바닥
	solid("skin_mud",-.03,-.40,.45,.05,.62,1.66,"504e47",.010)
	solid("skin_mud",.21,-.16,.62,.50,.12,1.28,"54514a",.012)
	# 남쪽 끝의 콘크리트 기둥과 블록담
	solid("skin_mud",9.98,.56,LEDGE_Z-.30,.26,1.16,.26,"68665e",.014)
	solid("skin_mud",10.75,.42,LEDGE_Z-.30,1.30,.86,.13,"5f5d56",.010)

func steps() -> void:
	const X0 := 4.76
	const X1 := 6.94
	# 문 앞 바닥
	solid("skin_mud",(X0+X1)*.5,-.065,.47,X1-X0,.13,.94,"55524b",.012)
	for i in 4:
		var top := -.005-STEP_RISE*i
		var nose := .95+STEP_RUN*i
		var cuts := [X0,lerpf(X0,X1,[.58,.40,.66,.47][i]),X1]
		for k in 2:
			var w: float = cuts[k+1]-cuts[k]
			solid("skin_stone",(cuts[k]+cuts[k+1])*.5,top-.13+.003*k,nose-.20+.006*k,w-.007,.26,.42,["585955","4f504e","5d5e5a","535451"][(i+k)%4],.016)
	# 계단 양옆을 막은 돌
	for x: float in [X0-.09,X1+.05]:
		for i in 3:
			solid("skin_stone",x,-.30-.27*i,.86+.12*i,.17,.265,1.05+.25*i,["4e4e4b","464644","525250"][i],.016)

const STEP_RISE := .225
const STEP_RUN := .33
const Stone := preload("res://world/districts/east/StoneFace.gd")

# 얕은 시멘트 도랑. 바닥과 두 옆면만 있고 길 높이를 따라 기운다.
func ditch(line: Array) -> void:
	const DOWN := .22
	var rows_of := []
	var along := 0.
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var n := maxi(1,ceili(a.distance_to(c)/.3))
		for k in n+(1 if i==line.size()-2 else 0):
			var t := float(k)/n
			var u := (c-a).normalized()
			if k==0 and i>0:
				u = (u+(a-(line[i-1] as Vector2)).normalized()).normalized()
			rows_of.append([a.lerp(c,t),Vector2(-u.y,u.x),along+a.distance_to(c)*t])
		along += a.distance_to(c)
	var before := []
	var bed := PackedVector3Array()
	for row: Array in rows_of:
		var p: Vector2 = row[0]
		var out: Vector2 = row[1]
		var y := floor_y(p)
		bed.append(wall*Vector3(p.x,y-DOWN-.02,p.y))
		var ring := []
		var in_stone := p.x>.12
		for q: Array in [[-HALF,.012 if not in_stone else -DOWN-.01],[-HALF+.012 if not in_stone else -HALF-.08,-DOWN],[0.,-DOWN-.02],[HALF-.012,-DOWN],[HALF,.012]]:
			var at := p+out*float(q[0])
			ring.append(Vector3(at.x,y+float(q[1]),at.y))
		if before:
			for j in 4:
				var a: Vector3 = before[0][j]
				var c: Vector3 = ring[j]
				var d: Vector3 = ring[j+1]
				var e: Vector3 = before[0][j+1]
				var face := (d-a).cross(c-a).normalized()
				var mid := Vector3(p.x,y,p.y)-(a+d)*.5
				var list := [a,e,d,c]
				if face.dot(mid)<0.:
					face = -face
				if (list[1]-list[0]).cross(list[2]-list[0]).dot(face)<0.:
					list = [a,c,d,e]
				var tint := Color("2b2a23") if j in [1,2] else Color("45453b")
				quad("skin_mud",list,[face,face,face,face],list.map(func(v: Vector3) -> Vector2: return Vector2(v.x+v.z,v.y+v.z*.3)),tint,.0)
		before = [ring]
	HareRunnel.lay(self,bed,HALF-.012)

# 계단 양옆의 시멘트 비탈. 단의 앞선보다 조금 높고 바깥 끝은 턱으로 막았다.
func slope(lips: Array,side: int,wide: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out := Vector3(-.9375,0,.3481)*(1. if side==0 else -1.)
	var top: Array = lips[0]
	var low: Array = lips[-1]
	var a := Vector3(top[side*3],top[side*3+2]+.03,-top[side*3+1])+out*(.0 if side==0 else .18)
	var c := Vector3(low[side*3],low[side*3+2]-.12,-low[side*3+1])+out*(.0 if side==0 else .18)-Vector3(-.3481,0,-.9375)*.25
	var n := 32
	for i in n:
		for j in 6:
			var ring := []
			for q: Array in [[0,0],[1,0],[1,1],[0,1]]:
				var t := float(i+q[0])/n
				var d := wide*float(j+q[1])/6.
				var p := a.lerp(c,t)+out*d+Vector3.UP*(.012*sin(t*17.+d*2.)+.05*d/wide)
				ring.append([p,Vector2(t*7.6+20.,d+6.2)])
			var face: Vector3 = (ring[1][0]-ring[0][0]).cross(ring[2][0]-ring[0][0])
			for k: int in ([0,2,1,0,3,2] if face.y>0. else [0,1,2,0,2,3]):
				st.set_uv(ring[k][1])
				st.add_vertex(ring[k][0])
	st.index()
	st.generate_normals()
	st.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "StepSlope"
	node.mesh = st.commit()
	node.material_override = road_skin()
	add_child(node)
	# 바깥 턱과 아래 끝
	var keep := wall
	wall = Transform3D.IDENTITY
	var m := (a+c)*.5+out*(wide+.06)
	var u := (a-c).normalized()
	var axes := Basis(u,u.cross(out)*(1. if u.cross(out).y>0. else -1.),out)
	if axes.determinant()<0.:
		axes.z = -axes.z
	solid("skin_mud",m.x,m.y-.18,m.z,a.distance_to(c),.62,.14,"57544c",.012,axes)
	var e := c+out*wide*.5
	solid("skin_mud",e.x,e.y-.20,e.z,wide,.44,.10,"57544c",.012,Basis(-out,Vector3.UP,(-out).cross(Vector3.UP)))
	close("Slope_")
	wall = keep

# --- 길바닥 ------------------------------------------------------------------

const CELL := .2
const FROM := Vector2(-5.6,-9.2)
const COUNTS := Vector2i(126,88)
var levels := PackedFloat32Array()

# 보행 높이를 격자로 읽고, 못 걷는 가장자리는 옆 칸 높이로 채운다.
func survey() -> void:
	levels.resize((COUNTS.x+1)*(COUNTS.y+1))
	var ring := PackedVector2Array(ROAD)
	var wide := Geometry2D.offset_polygon(ring,.05)[0]
	for j in COUNTS.y+1:
		for i in COUNTS.x+1:
			var p := FROM+Vector2(i,j)*CELL
			var y := road_y(p.x,p.y) if Geometry2D.is_point_in_polygon(p,wide) else NAN
			# 계단 쪽 끝에서는 단의 높이를 따라 올라가지 않는다.
			levels[j*(COUNTS.x+1)+i] = minf(y,-.30) if p.x< -2.6 and not is_nan(y) else y
	for step in 24:
		var made := levels.duplicate()
		var left := false
		for j in COUNTS.y+1:
			for i in COUNTS.x+1:
				if not is_nan(levels[j*(COUNTS.x+1)+i]):
					continue
				var total := 0.
				var count := 0
				for d: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
					var q := Vector2i(i,j)+d
					if q.x>=0 and q.y>=0 and q.x<=COUNTS.x and q.y<=COUNTS.y:
						var y := levels[q.y*(COUNTS.x+1)+q.x]
						if not is_nan(y):
							total += y
							count += 1
				if count>0:
					made[j*(COUNTS.x+1)+i] = total/count
					left = true
		levels = made
		if not left:
			break

func floor_y(p: Vector2) -> float:
	if levels.is_empty():
		survey()
	var q := (p-FROM)/CELL
	var i := clampi(floori(q.x),0,COUNTS.x-1)
	var j := clampi(floori(q.y),0,COUNTS.y-1)
	var f := q-Vector2(i,j)
	var w := COUNTS.x+1
	return lerpf(lerpf(levels[j*w+i],levels[j*w+i+1],f.x),lerpf(levels[(j+1)*w+i],levels[(j+1)*w+i+1],f.x),f.y)

func road_floor() -> void:
	if levels.is_empty():
		survey()
	var road := PackedVector2Array(ROAD)
	var holes := []
	for line: Array in [DITCH,DITCH_SOUTH]:
		holes.append_array(Geometry2D.offset_polyline(PackedVector2Array(line),HALF-.005,Geometry2D.JOIN_ROUND,Geometry2D.END_BUTT))
	# 축대와 도랑 사이에 남는 실오라기 같은 바닥도 뺀다.
	holes.append(PackedVector2Array([Vector2(.05,.6),Vector2(4.74,.6),Vector2(4.74,1.47),Vector2(.05,1.47)]))
	holes.append(PackedVector2Array([Vector2(6.97,.6),Vector2(11.5,.6),Vector2(11.5,1.54),Vector2(6.97,1.54)]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in COUNTS.y:
		for i in COUNTS.x:
			var a := FROM+Vector2(i,j)*CELL
			var cell := PackedVector2Array([a,a+Vector2(CELL,0),a+Vector2(CELL,CELL),a+Vector2(0,CELL)])
			var parts := Geometry2D.intersect_polygons(cell,road)
			for hole: PackedVector2Array in holes:
				var next: Array[PackedVector2Array] = []
				for part: PackedVector2Array in parts:
					next.append_array(Geometry2D.clip_polygons(part,hole))
				parts = next
			for part: PackedVector2Array in parts:
				var order := Geometry2D.triangulate_polygon(part)
				for k in range(0,order.size(),3):
					var tri := [part[order[k]],part[order[k+1]],part[order[k+2]]]
					if (tri[1]-tri[0]).cross(tri[2]-tri[0])<0.:
						tri.reverse()
					for p: Vector2 in tri:
						var y := floor_y(p)
						st.set_uv(p)
						st.add_vertex(wall*Vector3(p.x,y+.014+.016*(1.-smoothstep(.0,.8,p.y))+.004*sin(p.x*1.9+p.y)*sin(p.y*2.3),p.y))
	st.index()
	st.generate_normals()
	st.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "GateRoad"
	node.mesh = st.commit()
	node.material_override = road_skin()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 110.
	add_child(node)

# 잔돌이 드러난 낡은 콘크리트. 이음 줄, 덧바른 자리, 실금이 있다. UV는 집 틀의 x, z(m)다.
func road_skin() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform sampler2D grit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
float gr_dot(vec2 c) {
	return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453);
}
float gr_noise(vec2 q) {
	vec2 c = floor(q);
	vec2 f = q-c;
	f = f*f*(3.-2.*f);
	return mix(mix(gr_dot(c),gr_dot(c+vec2(1.,0.)),f.x),mix(gr_dot(c+vec2(0.,1.)),gr_dot(c+vec2(1.,1.)),f.x),f.y);
}
float gr_cloud(vec2 q) {
	return gr_noise(q)*.5+gr_noise(q*2.13+7.1)*.3+gr_noise(q*4.7+3.3)*.2;
}
float gr_line(float d,float w) {
	float px = fwidth(d);
	return 1.-smoothstep(w,w+px+.004,abs(d));
}
void fragment() {
	vec2 gr_p = UV;
	float gr_broad = gr_cloud(gr_p*vec2(.45,.6)+4.);
	float gr_patch = gr_cloud(gr_p*2.6+3.);
	float gr_sand = texture(grit,gr_p/.31).r/.29;
	float gr_coarse = texture(grit,gr_p.yx/.83).r/.29;
	vec3 col = mix(vec3(.118,.115,.110),vec3(.215,.208,.198),gr_broad)*mix(.86,1.12,gr_patch)*mix(1.,gr_sand*gr_coarse,.55);
	// 이음 줄로 나뉜 판. 판마다 부은 때가 달라 색이 조금 다르다.
	float gr_sway = (gr_noise(gr_p*.8)-.5)*.10;
	float gr_mid = 4.15+gr_sway-.06*gr_p.x;
	float gr_side = step(gr_mid,gr_p.y);
	float gr_cut = gr_p.x+(gr_side>.5 ? 1.35 : 0.)+gr_sway;
	float gr_slab = floor(gr_cut/3.1);
	col *= mix(.86,1.10,gr_dot(vec2(gr_slab,gr_side)));
	float gr_joint = max(gr_line(gr_p.y-gr_mid,.007),gr_line((fract(gr_cut/3.1+.5)-.5)*3.1,.007));
	// 군데군데 매끈하게 덧바른 자리
	float gr_skin = gr_cloud(gr_p*vec2(.33,.45)+19.);
	float gr_mend = smoothstep(.600,.622,gr_skin);
	col = mix(col,vec3(.135,.133,.130)*mix(1.,gr_sand,.28),gr_mend*.62);
	col *= 1.-.22*(1.-smoothstep(.0,.010,abs(gr_skin-.608)));
	// 길게 갈라진 금과 잔금
	float gr_vein = abs(gr_noise(gr_p*vec2(.75,.95)+vec2(gr_patch*.45,gr_noise(gr_p*4.)*.12)+31.)-.5);
	float gr_open = smoothstep(.42,.62,gr_cloud(gr_p*.5+11.));
	float gr_crack = (1.-smoothstep(.003,.006+fwidth(gr_vein),gr_vein))*gr_open;
	float gr_thin = abs(gr_noise(gr_p*vec2(2.1,1.8)+gr_patch*.5+53.)-.5);
	gr_crack = max(gr_crack,(1.-smoothstep(.002,.005+fwidth(gr_thin),gr_thin))*smoothstep(.55,.7,gr_broad)*.6);
	col *= 1.-.62*max(gr_joint*.85,gr_crack);
	// 물이 고이다 마른 얼룩과 이음 옆의 때
	float gr_stain = smoothstep(.52,.74,gr_cloud(gr_p*vec2(.8,.5)+37.));
	col *= 1.-.24*gr_stain;
	// 옆 골목과 도랑 가의 이끼 낀 자리
	float gr_wet = 1.-smoothstep(.0,.42+.25*gr_patch,abs(gr_p.y-1.62)) ;
	gr_wet = max(gr_wet*step(-.6,gr_p.x)*step(gr_p.x,11.6),(1.-smoothstep(-.6,1.6,gr_p.y))*.75);
	// 처마 밑은 늘 젖어 있어 판의 경계도 묻히고 검푸르다.
	float gr_eave = (1.-smoothstep(1.15,1.62,gr_p.y+.25*(gr_patch-.5)))*step(-.6,gr_p.x);
	gr_wet = max(gr_wet,gr_eave*(1.05+.45*gr_patch));
	col = mix(col,mix(vec3(.078,.074,.062),vec3(.060,.068,.040),smoothstep(.45,.7,gr_patch))*mix(1.,gr_sand,.5),min(gr_wet*.62,.93));
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	NORMAL_MAP = texture(relief,gr_p/.31).rgb;
	NORMAL_MAP_DEPTH = mix(.9,.35,gr_mend);
	ROUGHNESS = mix(.95,.86,gr_mend);
	SPECULAR = .2;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grit",HarePictures.gen("gravel","Color"))
	mat.set_shader_parameter("relief",HarePictures.gen("gravel","NormalGL"))
	return mat

func recipe(skin: String) -> Array:
	return super.recipe("skin_siding") if skin in ["plank","rust"] else super.recipe(skin)

func skin_material(skin: String) -> ShaderMaterial:
	if skin=="rust":
		return rust_skin()
	if skin!="plank":
		return super.skin_material(skin)
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform sampler2D wood_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec4 gp_paint;
void vertex() {
	gp_paint = CUSTOM0;
}
float gp_dot(vec2 c) {
	return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453);
}
float gp_noise(vec2 q) {
	vec2 c = floor(q);
	vec2 f = q-c;
	f = f*f*(3.-2.*f);
	return mix(mix(gp_dot(c),gp_dot(c+vec2(1.,0.)),f.x),mix(gp_dot(c+vec2(0.,1.)),gp_dot(c+vec2(1.,1.)),f.x),f.y);
}
void fragment() {
	float gp_wide = max(gp_paint.a,.05);
	float gp_rib = UV.x/gp_wide;
	float gp_board = floor(gp_rib);
	float gp_s = fract(gp_rib);
	float gp_px = max(fwidth(gp_rib),.001);
	// 널마다 다른 자리의 나뭇결을 세로로 찍었다.
	vec2 gp_q = vec2(UV.y*.60+gp_dot(vec2(gp_board,2.))*5.,UV.x*1.7+gp_dot(vec2(gp_board,7.)));
	vec3 gp_mean = textureLod(wood_map,gp_q,9.).rgb;
	vec3 gp_grain = texture(wood_map,gp_q).rgb/max(gp_mean,vec3(.01));
	float gp_fine = texture(wood_map,gp_q*vec2(1.7,5.)).g/max(gp_mean.g,.01);
	vec3 col = gp_paint.rgb*mix(vec3(1.),vec3(gp_grain.g),.58)*mix(1.,gp_fine,.50);
	col *= mix(.88,1.10,gp_dot(vec2(gp_board,13.)));
	// 볕에 바랜 자리와 빗물이 흘러 어두운 줄
	col *= mix(.80,1.16,gp_noise(vec2(UV2.x*.6,UV2.y*.45)+3.)*.6+gp_noise(vec2(UV2.x*2.3,UV2.y*.8))*.4);
	float gp_run = gp_noise(vec2(UV2.x*9.,UV2.y*.5)+17.)*gp_noise(vec2(UV2.x*2.1,UV2.y*.4)+5.);
	col *= 1.-.32*smoothstep(.36,.70,gp_run);
	col = mix(col,vec3(dot(col,vec3(.33)))*1.25,.16+.22*smoothstep(.5,.85,gp_noise(vec2(UV2.x*1.1,UV2.y*.9)+29.)));
	// 널 사이의 골
	float gp_near = min(gp_s,1.-gp_s);
	float gp_groove = 1.-smoothstep(.030,.066+gp_px,gp_near);
	float gp_seen = clamp(1.7-gp_px*3.,0.,1.);
	col *= 1.-mix(.05,.42*gp_groove,gp_seen);
	col *= 1.-.60*COLOR.a*(.55+.75*gp_noise(vec2(UV2.x*6.,UV2.y*3.)));
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	float gp_lean = (smoothstep(.0,.09,gp_s)-1.)*step(gp_s,.09)+(1.-smoothstep(.0,.09,1.-gp_s))*step(.91,gp_s);
	NORMAL_MAP = vec3(.5+.34*gp_lean*gp_seen,.5,1.);
	NORMAL_MAP_DEPTH = 1.;
	ROUGHNESS = .74;
	SPECULAR = .32;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("wood_map",timber)
	return mat

# 골을 따라 길게 흘러내린 녹. UV는 처마 방향과 비탈 방향의 길이(m)다.
func rust_skin() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
#define PART_KIND 0
varying vec4 rs_paint;
void vertex() {
	rs_paint = CUSTOM0;
}
float rs_dot(vec2 c) {
	return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453);
}
float rs_noise(vec2 q) {
	vec2 c = floor(q);
	vec2 f = q-c;
	f = f*f*(3.-2.*f);
	return mix(mix(rs_dot(c),rs_dot(c+vec2(1.,0.)),f.x),mix(rs_dot(c+vec2(0.,1.)),rs_dot(c+vec2(1.,1.)),f.x),f.y);
}
void fragment() {
	vec2 rs_p = UV;
	// 폭 65 cm짜리 장이 옆으로 겹치고 1.8 m마다 위아래로 겹친다.
	float rs_sheet = floor(rs_p.x/.65);
	float rs_row = rs_p.y/1.8+rs_dot(vec2(rs_sheet,3.))*.12;
	float rs_lap = fract(rs_row);
	float rs_long = rs_noise(vec2(rs_p.x*27.,rs_p.y*.9))*.55+rs_noise(vec2(rs_p.x*61.,rs_p.y*1.9)+9.)*.45;
	float rs_wide = rs_noise(rs_p*vec2(2.3,.8)+21.);
	float rs_grain = rs_noise(rs_p*vec2(210.,90.))*.6+rs_noise(rs_p*vec2(95.,37.)+5.)*.4;
	vec3 col = rs_paint.rgb*mix(.62,1.30,rs_long)*mix(.80,1.14,rs_wide)*mix(.86,1.12,rs_grain);
	col *= mix(.84,1.12,rs_dot(vec2(rs_sheet,floor(rs_row))));
	// 아연이 남은 옅은 줄과 붉게 뜬 자리
	col = mix(col,vec3(.235,.205,.185)*mix(.7,1.2,rs_grain),smoothstep(.62,.86,rs_long*.6+rs_wide*.5)*.55);
	col = mix(col,vec3(.120,.052,.032)*mix(.7,1.3,rs_grain),smoothstep(.52,.80,rs_noise(rs_p*vec2(13.,1.6)+47.))*.40);
	col *= 1.-.55*(1.-smoothstep(.004,.016+fwidth(rs_row),rs_lap));
	col *= 1.-.30*(1.-smoothstep(.0,.05,rs_p.y));
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	ROUGHNESS = .82;
	SPECULAR = .25;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat
