extends "res://world/districts/east/GableLane.gd"
## 블록담 너머의 기와집 B2119(N105·N109). 처마가 깊은 팔작지붕, 살을 가로로 댄 덧문, 남쪽의 유리 툇마루를 사진에서 읽었다.
## 몸체는 옛 집을 그대로 두고 서쪽과 남쪽 벽, 지붕을 덧씌운다. 북쪽과 동쪽 지붕은 골목에서 보이지 않아 추정이다.
const CORNER := Vector3(319.41,0,-182.61)
const WEST_LONG := 11.11
const SOUTH_LONG := 9.9
const REACH := .85
const SKIRT := 2.6
const LOW := 23.30
const RISE := .57
const POST := "35291f"
const LIME := "bab6aa"
const LATTICE := ["2a2623","2f2a26","332d28"]
const TILE_HUE := "464645"
var south := Transform3D.IDENTITY

func build_tile_house(village: Node3D,height: Callable) -> void:
	start(village,height)
	dice.seed = 2119
	var u := Vector3(.914,0,-.405).normalized()
	south = Transform3D(Basis(u,Vector3.UP,u.cross(Vector3.UP)),CORNER)
	wall = side_frame(3)
	west_wall()
	close("LaneHouseWest_")
	wall = south
	south_wall()
	close("LaneHouseSouth_")
	for k in 4:
		wall = side_frame(k)
		tile_slope(WEST_LONG if k%2 else SOUTH_LONG,k%2==1)
		close("LaneHouseRoof%d_"%k)
	ridges()
	close("LaneHouseRidge_")

# 0 남, 1 동, 2 북, 3 서. x는 바깥에서 보아 왼쪽에서 오른쪽, z는 바깥쪽이다.
func side_frame(k: int) -> Transform3D:
	var origin: Vector3 = [Vector3.ZERO,Vector3(SOUTH_LONG,0,0),Vector3(SOUTH_LONG,0,-WEST_LONG),Vector3(0,0,-WEST_LONG)][k]
	return south*Transform3D(Basis(Vector3.UP,k*PI*.5),origin)

# --- 벽 ------------------------------------------------------------------------

func band(x0: float,x1: float,top_glass: bool) -> void:
	# 처마 밑의 회벽과 그 아래 가로로 긴 살창
	patch("skin_paint",Vector3(x0,22.92,.10),Vector3(x1-x0,0,0),Vector3(0,.62,0),Color(LIME),.4)
	solid("wood",(x0+x1)*.5,22.90,.135,x1-x0,.075,.10,POST,.005)
	if not top_glass:
		return
	patch("plain",Vector3(x0,22.42,.085),Vector3(x1-x0,0,0),Vector3(0,.46,0),Color("4d5653"),.4)
	var panes := maxi(2,roundi((x1-x0)/.92))
	for i in panes+1:
		solid("wood",lerpf(x0,x1,float(i)/panes),22.65,.115,.045,.46,.05,POST,.004)
	solid("wood",(x0+x1)*.5,22.65,.108,x1-x0,.022,.035,POST,.003)
	solid("wood",(x0+x1)*.5,22.40,.135,x1-x0,.080,.11,POST,.005)

func west_wall() -> void:
	const L := WEST_LONG
	shade(-1.,L+1.,23.6,1.0,.55)
	patch("skin_paint",Vector3(0,18.0,.09),Vector3(L,0,0),Vector3(0,5.6,0),Color(LIME),.45)
	for x: float in [.06,1.55,3.05,4.95,6.85,8.75,L-.07]:
		solid("wood",x,20.75,.125,.125,5.5,.10,POST,.006)
	band(3.05,L-.1,true)
	band(.06,3.05,false)
	# 덧문 네 짝. 가는 살을 가로로 촘촘히 댔다.
	for k in 4:
		var x0 := 3.12+k*1.90
		var wide := 1.82 if k<3 else 1.72
		var out := .155+.018*(k%2)
		patch("wood",Vector3(x0,19.55,out),Vector3(wide,0,0),Vector3(0,2.80,0),Color("1f1c1a"),.5)
		var y := 19.60
		while y<22.33:
			solid("wood",x0+wide*.5,y,out+.014,wide-.05,.030,.024,LATTICE[dice.randi()%3],.004)
			y += .049
		for x: float in [x0+.02,x0+wide*.5,x0+wide-.02]:
			solid("wood",x,20.95,out+.026,.042,2.82,.040,"2b2521",.004)
		for y2: float in [19.56,22.34]:
			solid("wood",x0+wide*.5,y2,out+.026,wide,.050,.045,"2b2521",.004)
	# 덧문을 넣어 두는 집
	solid("wood",2.62,20.95,.22,.86,2.85,.26,"3a322b",.008)
	for k in 6:
		solid("wood",2.25+k*.15,20.95,.355,.010,2.80,.006,"241f1b",.002)
	# 낮은 널과 돌 기초
	solid("wood",L*.5,19.42,.14,L,.10,.12,"3f352c",.005)
	solid("skin_mud",L*.5,18.55,.13,L,1.6,.10,"5a5852",.006)
	# 모서리의 흰 홈통
	pipe([Vector3(L+.02,23.18,REACH-.06),Vector3(L+.02,22.86,.24),Vector3(L+.02,20.2,.24),Vector3(L-.02,20.05,.24),Vector3(L-.32,19.98,.26),Vector3(L-.34,19.2,.26)],.034,"c4c3bc","steel",14,.08)
	for y: float in [22.4,21.4,20.4]:
		solid("steel",L+.02,y,.19,.10,.022,.12,"8d8c85",.003)

func south_wall() -> void:
	const L := SOUTH_LONG
	shade(-1.,L+1.,23.6,1.0,.5)
	patch("skin_paint",Vector3(0,18.0,.09),Vector3(L,0,0),Vector3(0,5.6,0),Color(LIME),.45)
	for x: float in [.07,1.95,3.85,5.75,7.1,L-.07]:
		solid("wood",x,20.75,.125,.125,5.5,.10,POST,.006)
	band(.1,5.75,true)
	band(5.75,L-.1,false)
	# 툇마루의 유리문. 안쪽에 흰 커튼이 걸렸다.
	patch("plain",Vector3(.13,20.0,.012+.09),Vector3(5.56,0,0),Vector3(0,2.36,0),Color("2b2c2a"),.5)
	for k in 6:
		var x0 := .15+k*.925
		var out := .150+.030*(k%2)
		if k!=3:
			curtain(x0+.05,x0+.87,20.62,22.32,.112,"b9bab4",.16)
		for x: float in [x0+.022,x0+.90]:
			solid("wood",x,21.17,out,.045,2.36,.034,"5b5046",.004)
		for y: float in [20.03,20.60,20.95,22.33]:
			solid("wood",x0+.462,y,out,.90,.050 if y<20.1 or y>22. else .026,.034,"5b5046",.004)
		solid("wood",x0+.462,20.32,out-.008,.86,.52,.012,"6a5d50",.003)
		pane(x0+.462,21.46,out-.004,.84,1.70)
	solid("wood",2.9,19.93,.19,5.7,.10,.20,"4a3f35",.006)
	solid("skin_mud",L*.5,18.85,.13,L,1.9,.10,"6b675e",.006)
	pipe([Vector3(L-.1,23.18,REACH-.06),Vector3(L-.1,22.86,.22),Vector3(L-.1,19.0,.22)],.034,"c4c3bc","steel",14,.08)

# --- 지붕 ----------------------------------------------------------------------

func roof_y(d: float) -> float:
	# 처마로 갈수록 조금 눕는다.
	return LOW+RISE*d-.10*sin(PI*clampf(d/5.8,0.,1.))

# 한 면의 기와. d는 처마 끝에서 안쪽으로 잰 수평 거리이고 모서리에서는 추녀를 따라 자른다.
func tile_slope(long: float,full: bool) -> void:
	const PITCH := .245
	const COURSE := .235
	const SHAPE := [[0.,.044],[.22,.008],[.60,.006],[.78,.042],[.92,.057],[1.,.044]]
	var last := (SOUTH_LONG+REACH*2.)*.5 if full else SKIRT
	var rows_of := ceili(last/COURSE)
	var base := Color(TILE_HUE)
	var limit := func(d: float) -> float: return -REACH+(d if d<SKIRT else SKIRT-.42)
	for r in rows_of:
		var d0 := r*COURSE
		var d1 := minf(last,d0+COURSE)
		var x0: float = limit.call(d0+COURSE*.4)
		var x1 := long-x0
		var count := maxi(1,roundi((x1-x0)/PITCH))
		# 줄마다 골이 이어지도록 같은 격자에서 고른다.
		var i := ceili((x0+REACH-.02)/PITCH)
		var stop := floori((x1+REACH+.02)/PITCH)
		var along := Vector3(0,roof_y(d1)-roof_y(d0),d0-d1).normalized()
		var up := Vector3.RIGHT.cross(along)
		if up.y<0.:
			up = -up
		var low := Vector3(0,roof_y(d0)+.02,REACH-d0)
		var high := Vector3(0,roof_y(d1)+.004,REACH-d1)+along*.03
		while i<stop and count>0:
			var tone := base.lerp(Color("5f625f"),.35*noise(Vector2(i*.31,r*.27))).darkened(.16*dice.randf())
			var seed := dice.randf()
			var x := -REACH+i*PITCH
			for m in SHAPE.size()-1:
				var xa: float = x+float(SHAPE[m][0])*PITCH
				var xb: float = x+float(SHAPE[m+1][0])*PITCH
				var ha: Vector3 = up*float(SHAPE[m][1])
				var hb: Vector3 = up*float(SHAPE[m+1][1])
				var a := low+ha+Vector3(xa,0,0)
				var c := low+hb+Vector3(xb,0,0)
				var d := high+hb+Vector3(xb,0,0)
				var e := high+ha+Vector3(xa,0,0)
				var n := (c-a).cross(e-a).normalized()
				quad("bare",[a,c,d,e],[n,n,n,n],[Vector2(xa,0),Vector2(xb,0),Vector2(xb,.2),Vector2(xa,.2)],tone,seed)
				var drop := up*(.020 if r>0 else .040)
				quad("bare",[a-drop,c-drop,c,a],[-along,-along,-along,-along],[Vector2(xa,0),Vector2(xb,0),Vector2(xb,.02),Vector2(xa,.02)],tone.darkened(.35),seed)
			if r==0:
				# 처마 끝의 둥근 막새
				var hub := low+up*.030+Vector3(x+PITCH*.90,0,0)
				pipe([hub-along*.024,hub+along*.05],.043,tone.darkened(.05).to_html(false),"bare",12)
			i += 1
	# 처마 밑널과 서까래, 평고대, 물받이
	var tilt := Basis(Vector3.RIGHT,atan(RISE*.86))
	var span := long+REACH*2.
	solid("wood",long*.5,roof_y(.55)-.055,REACH-.55,span-1.0,.024,1.25,"3a2f26",.003,tilt)
	for k in ceili(span/.42):
		var x := -REACH+.12+k*.42
		var near := minf(x+REACH,long+REACH-x)
		var run := clampf(near+.25,.3,1.2)
		solid("wood",x,roof_y(run*.5)-.10,REACH-run*.5-.03,.055,.065,run*1.1,"463829",.005,tilt)
	solid("wood",long*.5,roof_y(0.)-.035,REACH-.03,span-.04,.070,.034,"33291f",.005)
	gutter(-REACH+.04,long+REACH-.04,LOW-.085,REACH+.055)

# 용마루와 추녀마루, 남북의 흰 박공
func ridges() -> void:
	wall = south
	var half := SOUTH_LONG*.5
	var top := roof_y(half+REACH)
	var from := Vector3(half,top,REACH-SKIRT+.42)
	var to := Vector3(half,top,-WEST_LONG-REACH+SKIRT-.42)
	var long := from.z-to.z
	for k in 4:
		solid("bare",half,top+.06+k*.062,(from.z+to.z)*.5,.34-k*.05,.062,long,["3a3d40","45484b","3f4346","4a4e51"][k],.012)
	pipe([from+Vector3(0,.33,.02),to+Vector3(0,.33,-.02)],.080,"484c4f","bare",16)
	for side: Array in [[south,SOUTH_LONG],[side_frame(2),SOUTH_LONG]]:
		wall = side[0]
		var z := REACH-SKIRT
		var foot := roof_y(SKIRT)
		# 도깨비기와
		pipe([Vector3(half,top+.24,z+.42),Vector3(half,top+.24,z+.52)],.17,"3a3d40","bare",18)
		pipe([Vector3(half,top+.40,z+.38),Vector3(half,top+.52,z+.46)],.07,"404346","bare",12)
		for s: float in [-1.,1.]:
			# 박공의 회벽 반쪽과 붉은 갈색 널
			var a := Vector3(half,foot-.05,z)
			var c := Vector3(half+s*(half+REACH-SKIRT),foot-.05,z)
			var p := [a,c,c+Vector3(0,.04,0),Vector3(half,top-.10,z)]
			if s<0.:
				p = [c,a,p[3],p[2]]
			quad("skin_paint",p,[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],p.map(func(q: Vector3) -> Vector2: return Vector2(q.x,q.y)),Color("c2beb2"))
			var before := Vector3.ZERO
			for k in 9:
				var d := lerpf(half+REACH,SKIRT-.35,k/8.)
				var at := Vector3(half+s*(half+REACH-d),roof_y(d),z+.40)
				if k>0:
					var u := (at-before).normalized()
					var axes := Basis(u,u.cross(Vector3.BACK)*-1.,Vector3.BACK).orthonormalized()
					var m := (at+before)*.5
					solid("wood",m.x,m.y-.13,z+.37,at.distance_to(before)+.02,.20,.045,"70503c",.006,axes)
					solid("wood",m.x,m.y-.05,z+.19,at.distance_to(before)+.01,.022,.40,"8b7a66",.003,axes)
					pipe([before+Vector3(0,.075,-.03),at+Vector3(0,.075,-.03)],.060,TILE_HUE,"bare",12)
					pipe([before+Vector3(0,.10,-.27),at+Vector3(0,.10,-.27)],.052,"4a4e51","bare",10)
					solid("bare",m.x,m.y+.01,z+.415,at.distance_to(before)+.01,.10,.022,"505457",.005,axes)
				before = at
			# 추녀마루
			var tip := Vector3(half+s*(half+REACH-.10),roof_y(.10),z+SKIRT-.10)
			var head := Vector3(half+s*(half+REACH-SKIRT),roof_y(SKIRT),z)
			for k in 2:
				var lift := Vector3(0,.05+k*.075,0)
				pipe([tip+lift,(tip+head)*.5+lift+Vector3(0,-.09,0),head+lift],.105-k*.02,["3c4043","484c50"][k],"bare",12)
			var way := (tip-head).normalized()
			pipe([tip+Vector3(0,.13,0),tip+Vector3(0,.13,0)+way*.09],.125,"383b3e","bare",16)
			pipe([tip+Vector3(0,.24,0)-way*.06,tip+Vector3(0,.33,0)+way*.05],.055,"404447","bare",10)
	# 담장 안에 낮게 세운 안테나
	wall = south
	pipe([Vector3(-.75,18.2,.9),Vector3(-.75,20.35,.9)],.016,"b5b4ad","steel",8)
	pipe([Vector3(-1.15,20.3,.9),Vector3(-.2,20.42,.9)],.010,"a9a8a1","steel",6)
	for k in 6:
		pipe([Vector3(-1.1+k*.17,20.31+k*.02,.65+.02*k),Vector3(-1.1+k*.17,20.31+k*.02,1.15-.02*k)],.005,"a9a8a1","steel",5)
	world_frame()
