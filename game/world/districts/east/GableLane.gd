extends "res://world/districts/east/GateHouse.gd"
## 참배길 찻집 아래로 꺾여 내려가는 골목. N105·N109(2014년)·N118·N113(2019년) 사진에서 읽었다.
## 분홍 박공집과 그 앞의 갈색 헛간, 흰 콘크리트 비탈, 블록담, 마름모로 쌓은 석축, 낡은 콘크리트 길, 흰 관 난간과 검은 철망이다.
## 골목과 담, 박공, 헛간의 자리는 두 사진을 함께 풀어 쟀다. 길과 턱의 자리는 tools/world/gable_lane.py와 같다. 헛간 옆면과 집터 바닥은 지어냈다.
const EAST := [Vector2(315.08,184.75),Vector2(315.85,183.55),Vector2(316.9,182.1),Vector2(318.0,180.6),Vector2(318.95,178.95),Vector2(319.6,177.2),Vector2(320.2,175.2),Vector2(320.75,173.4),Vector2(321.15,172.35),Vector2(321.6,171.75),Vector2(322.2,171.5),Vector2(322.85,171.6),Vector2(323.4,171.85),
	Vector2(326.0,172.95),Vector2(328.0,174.05),Vector2(330.0,175.1),Vector2(332.0,176.15),Vector2(334.0,177.15),Vector2(335.75,178.05)]
const WEST := [Vector2(313.62,179.55),Vector2(315.6,178.95),Vector2(317.0,178.55),Vector2(317.35,177.7),Vector2(317.85,176.1),Vector2(318.35,174.5),Vector2(318.8,173.0),Vector2(319.15,171.75),Vector2(319.2,170.95)]
const NORTH := [170.6,171.75,172.8,174.24,175.67,177.09,178.52,179.94,181.4,182.86,184.32,185.3]
const LEVEL := [16.36,16.42,16.54,16.81,17.12,17.49,17.91,18.19,18.36,18.54,18.72,18.82]
# 큰길 쪽으로 꺾인 뒤의 길 높이(동쪽 좌표, 높이)
const DOWN := [Vector2(322.,16.32),Vector2(326.,16.05),Vector2(330.,15.55),Vector2(334.,15.15),Vector2(338.,14.87)]
# 길 바깥 가장자리(철망 쪽)와 박공집 앞
const RIM := [Vector2(335.75,174.47),Vector2(334.84,174.06),Vector2(333.5,173.43),Vector2(332.12,172.79),Vector2(330.95,172.25),Vector2(329.8,171.73),Vector2(328.67,171.22),Vector2(327.38,170.61),Vector2(326.15,170.05),Vector2(324.95,169.5),Vector2(323.76,168.95),Vector2(322.45,168.35),Vector2(321.7,167.99),Vector2(320.9,167.62),Vector2(319.4,167.1),Vector2(318.05,167.35),Vector2(316.8,169.75)]
const PINK := "8b766d"
const GABLE_W := 8.27
const EAVE_Y := 20.35
const PEAK_Y := 21.95
const PIT_Y := 14.35
const SHEET := ["5a453a","614b3f","523e34","665044"]
const BLOCK := ["4d4e4b","494a47","515250","474845","4c4c49"]
const STONE_DARK := ["4e4c49","444341","575450","4a4642","5c564e","3f3e3d"]
const STONE_BROWN := ["5e5142","54493d","655644","4f463c"]
const STONE_PALE := ["7e7f7c","8a8b87","727472","93918a","666866","858179"]
const MORTAR := "5a5549"
const RAIL_WHITE := "d9d8d0"
const NET_IRON := "202325"
var line_at := PackedFloat32Array()

func build_gable(village: Node3D,height: Callable,fences: Array) -> void:
	start(village,height)
	dice.seed = 1050
	low()
	line_at.append(0.)
	for i in range(1,EAST.size()):
		line_at.append(line_at[i-1]+(EAST[i] as Vector2).distance_to(EAST[i-1]))
	pink_gable()
	shed()
	world_frame()
	white_slope()
	pit_floor()
	curb_side()
	block_wall()
	mortar_foot()
	diamond_wall()
	finish_coats()
	for node: MeshInstance3D in find_children("*rust*","MeshInstance3D",true,false):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	mesh_fences(fences)
	lane_road()

func world_frame() -> void:
	wall = Transform3D.IDENTITY
	ledges.clear()
	shades.clear()

func lane_y(north: float) -> float:
	for i in range(1,NORTH.size()):
		if north<=NORTH[i]:
			return lerpf(LEVEL[i-1],LEVEL[i],clampf((north-NORTH[i-1])/(NORTH[i]-NORTH[i-1]),0.,1.))
	return LEVEL[-1]

# 담을 따라 s(m) 지점의 자리와 길 쪽 방향
func along_wall(s: float) -> Array:
	var i := 1
	while i<EAST.size()-1 and s>line_at[i]:
		i += 1
	var t := (s-line_at[i-1])/(line_at[i]-line_at[i-1])
	var u: Vector2 = ((EAST[i] as Vector2)-EAST[i-1]).normalized()
	if t<.5 and i>1:
		u = u.lerp(((EAST[i-1] as Vector2)-EAST[i-2]).normalized(),.5-maxf(t,0.)).normalized()
	elif t>.5 and i<EAST.size()-1:
		u = u.lerp(((EAST[i+1] as Vector2)-EAST[i]).normalized(),minf(t,1.)-.5).normalized()
	return [(EAST[i-1] as Vector2).lerp(EAST[i],t),Vector2(u.y,-u.x)]

func foot_y(s: float) -> float:
	var p: Vector2 = along_wall(s)[0]
	if s<line_at[9]:
		return lane_y(p.y)
	var y := 16.36
	for i in range(1,DOWN.size()):
		if p.x>=DOWN[i-1].x:
			y = lerpf(DOWN[i-1].y,DOWN[i].y,clampf((p.x-DOWN[i-1].x)/(DOWN[i].x-DOWN[i-1].x),0.,1.))
	return y

# --- 분홍 박공집 ----------------------------------------------------------------

# 박공벽 틀: x는 남쪽 모서리에서 북쪽으로, z는 골목 쪽으로 잰다. 높이는 그대로 쓴다.
func gable_frame() -> void:
	var u := Vector3(-3.7,0,-7.4).normalized()
	wall = Transform3D(Basis(u,Vector3.UP,u.cross(Vector3.UP)),Vector3(317.72,0,-167.85))
	ledges.clear()
	shades.clear()

func gable_top(x: float) -> float:
	return PEAK_Y-(PEAK_Y-EAVE_Y)*absf(x-GABLE_W*.5)/(GABLE_W*.5)

func pink_gable() -> void:
	gable_frame()
	const Z := .17
	const X0 := -.05
	const X1 := GABLE_W+.05
	ledge(X0,X1,17.9,1.2,.15)
	for item: Array in [[.86,2.16,19.75],[2.75,2.80,21.2],[5.5,5.55,21.2]]:
		ledge(item[0],item[1],item[2]-1.05,1.5,.18)
	# 지붕선 밑까지 스프레이로 뿜은 분홍 벽. 창 자리는 비운다.
	var window_at := [.98,2.04,18.78,19.66]
	var n := 44
	for i in n:
		var a := lerpf(X0,X1,float(i)/n)
		var c := lerpf(X0,X1,float(i+1)/n)
		var ya := gable_top(clampf(a,0.,GABLE_W))-.02
		var yc := gable_top(clampf(c,0.,GABLE_W))-.02
		var spans := [[PIT_Y-.2,18.6]]
		var mid := (a+c)*.5
		if mid>window_at[0] and mid<window_at[1]:
			spans = [[PIT_Y-.2,window_at[2]]]
			slope_quad("calm_stucco",a,c,window_at[3],window_at[3],ya,yc,Z,PINK)
		else:
			slope_quad("calm_stucco",a,c,18.6,18.6,ya,yc,Z,PINK)
		for part: Array in spans:
			patch("calm_stucco",Vector3(a,part[0],Z),Vector3(c-a,0,0),Vector3(0,float(part[1])-float(part[0]),0),Color(PINK),.35,0.,Vector2(a,part[0]))
	# 판을 나눈 세로 줄눈과 가로 줄눈
	for x: float in [2.77,5.52]:
		solid("plain",x,(PIT_Y+gable_top(x))*.5,Z+.001,.012,gable_top(x)-PIT_Y-.15,.004,"7a5c51",.001)
		solid("plain",x+.011,(PIT_Y+gable_top(x))*.5,Z+.003,.008,gable_top(x)-PIT_Y-.15,.006,"a5847a",.001)
	solid("plain",GABLE_W*.5,18.62,Z+.001,GABLE_W,.012,.004,"7d6056",.001)
	# 북쪽과 남쪽 모서리에서 돌아 들어간 면
	for side: Array in [[X1,1.,3.0],[X0,-1.,.6]]:
		var x: float = side[0]
		var deep: float = side[2]
		var top := EAVE_Y-.12
		if side[1]>0.:
			patch("calm_stucco",Vector3(x,PIT_Y-.2,Z),Vector3(0,0,-deep),Vector3(0,top-PIT_Y+.2,0),Color(PINK).darkened(.08),.5)
		else:
			patch("calm_stucco",Vector3(x,PIT_Y-.2,Z-deep),Vector3(0,0,deep),Vector3(0,top-PIT_Y+.2,0),Color(PINK).darkened(.08),.5)
	gable_window(window_at,Z)
	# 용마루 밑의 검은 살 환기창
	patch("plain",Vector3(GABLE_W*.5-.17,21.22,Z+.004),Vector3(.34,0,0),Vector3(0,.18,0),Color("15120f"),.4)
	for k in 7:
		solid("wood",GABLE_W*.5-.15+k*.05,21.31,Z+.012,.014,.18,.018,"33261d",.002)
	for y: float in [21.21,21.41]:
		solid("wood",GABLE_W*.5,y,Z+.012,.38,.022,.026,"3a2b20",.003)
	verge(Z)
	# 모서리의 흰 홈통과 처마 물받이 끝
	pipe([Vector3(GABLE_W-.10,20.02,Z+.40),Vector3(GABLE_W-.10,19.86,Z+.09),Vector3(GABLE_W-.10,PIT_Y+.1,Z+.09)],.036,"cfcdc4","steel",14,.10)
	for y: float in [19.4,18.0,16.6,15.2]:
		solid("steel",GABLE_W-.10,y,Z+.06,.105,.026,.10,"a9a79e",.003)
	pipe([Vector3(.06,20.0,Z+.36),Vector3(.06,19.80,Z+.08),Vector3(.06,16.4,Z+.08)],.034,"c5c2b8","steel",14,.10)
	for y: float in [19.1,17.7]:
		solid("steel",.06,y,Z+.055,.10,.026,.09,"a9a79e",.003)
	close("PinkGable_")

func slope_quad(skin: String,a: float,c: float,la: float,lc: float,ha: float,hc: float,z: float,tint: String) -> void:
	var rows_of := maxi(1,ceili((maxf(ha,hc)-minf(la,lc))/.4))
	for j in rows_of:
		var t := float(j)/rows_of
		var v := float(j+1)/rows_of
		var p := [Vector3(a,lerpf(la,ha,t),z),Vector3(c,lerpf(lc,hc,t),z),Vector3(c,lerpf(lc,hc,v),z),Vector3(a,lerpf(la,ha,v),z)]
		quad(skin,p,[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],p.map(func(q: Vector3) -> Vector2: return Vector2(q.x,q.y)),Color(tint))

func gable_window(h: Array,z: float) -> void:
	reveal("calm_stucco",h,z,z-.09,PINK)
	patch("plain",Vector3(h[0],h[2],z-.088),Vector3(h[1]-h[0],0,0),Vector3(0,h[3]-h[2],0),Color("23241f"),.4)
	frame((h[0]+h[1])*.5,(h[2]+h[3])*.5,z-.035,h[1]-h[0]-.05,h[3]-h[2]-.05,[.5],"aeb0a4","steel",.040,[],true)
	# 젖빛 유리에 비친 살림
	patch("plain",Vector3(h[0]+.05,h[2]+.05,z-.062),Vector3(.44,0,0),Vector3(0,.76,0),Color("6d7a6c"),.4)
	patch("plain",Vector3(h[0]+.55,h[2]+.05,z-.066),Vector3(.44,0,0),Vector3(0,.76,0),Color("57645b"),.4)
	# 분홍으로 칠한 얇은 눈썹지붕
	var tilt := Basis(Vector3.RIGHT,.16)
	solid("skin_paint",(h[0]+h[1])*.5,h[3]+.135,z+.17,h[1]-h[0]+.36,.035,.38,"8f6f60",.006,tilt)
	solid("wood",(h[0]+h[1])*.5,h[3]+.095,z+.345,h[1]-h[0]+.36,.05,.025,"806052",.004)
	for x: float in [h[0]+.02,h[1]-.02]:
		solid("wood",x,h[3]+.07,z+.13,.035,.06,.24,"806052",.004)

# 박공 끝의 지붕: 기와 두 줄, 살구색으로 칠한 박공널과 서까래 끝
func verge(z: float) -> void:
	const OUT := .52
	for side: float in [-1.,1.]:
		var top := Vector3(GABLE_W*.5,PEAK_Y+.10,0)
		var low_end := Vector3(GABLE_W*.5+side*(GABLE_W*.5+.62),PEAK_Y+.10-(PEAK_Y-EAVE_Y)*(GABLE_W*.5+.62)/(GABLE_W*.5),0)
		var run := low_end-top
		var long := run.length()
		var u := run/long
		var up := Vector3.BACK.cross(u)*(-side)
		if up.y<0.:
			up = -up
		var axes := Basis(u,up,u.cross(up))
		var m := (top+low_end)*.5
		solid("skin_paint",m.x,m.y-.045,z+OUT*.5-.12,long,.030,OUT+.24,"7f6d5c",.004,axes)
		solid("wood",m.x,m.y-.125,z+OUT-.03,long,.17,.030,"75624f",.006,axes)
		solid("steel",m.x,m.y-.025,z+OUT-.005,long,.035,.045,"6f665a",.004,axes)
		# 서까래처럼 벽에서 나온 도리 끝
		for k in 5:
			var p := top+u*(.55+k*(long-1.1)/4.)-up*.13
			solid("wood",p.x,p.y,z+OUT*.5-.02,.105,.12,OUT-.03,"7b6855",.010,axes)
		# 기와: 아래부터 겹쳐 올라간다.
		var count := ceili(long/.225)
		for i in count:
			var t := long-(i+.5)*long/count
			for row in 3:
				var tone := Color("4c4f52").darkened(dice.randf()*.22).to_html(false)
				var p := top+u*t+up*(.022+.010*(i%2)*0.)
				var turn := axes*Basis(Vector3.BACK,-side*.0-.055*side*side)
				solid("bare",p.x,p.y+.012,z+OUT-.115-row*.245,.262,.022,.235,tone,.007,turn)
				pipe([p+Vector3(0,.034,z+OUT-.235-row*.245)-u*.125,p+Vector3(0,.034,z+OUT-.235-row*.245)+u*.125],.032,tone,"bare",8)
			var edge := top+u*t+up*.018
			solid("bare",edge.x,edge.y-.035,z+OUT+.012,.255,.105,.022,Color("505356").darkened(dice.randf()*.2).to_html(false),.006,axes)
	# 용마루 끝의 도깨비기와
	for k in 3:
		solid("bare",GABLE_W*.5,PEAK_Y+.17+k*.055,z+.05,.30-k*.06,.055,1.0,["45484b","4d5053","54575a"][k],.012)
	pipe([Vector3(GABLE_W*.5,PEAK_Y+.34,z-.45),Vector3(GABLE_W*.5,PEAK_Y+.34,z+OUT)],.075,"4b4f52","bare",14)
	pipe([Vector3(GABLE_W*.5,PEAK_Y+.24,z+OUT-.02),Vector3(GABLE_W*.5,PEAK_Y+.24,z+OUT+.06)],.150,"3f4245","bare",20)
	pipe([Vector3(GABLE_W*.5,PEAK_Y+.24,z+OUT+.05),Vector3(GABLE_W*.5,PEAK_Y+.24,z+OUT+.075)],.095,"55585a","bare",16)

# --- 헛간 ---------------------------------------------------------------------

const SHED_Z := 2.42
const SHED_X := 5.0
const SHED_S := 2.42
const SHED_N := 8.62
const SHED_TOP := 18.24
const SHED_FALL := .555

func shed_top(x: float) -> float:
	return SHED_TOP-SHED_FALL*absf(x-SHED_X)

# 갈색 골함석 벽과 납작한 푸른 잿빛 함석지붕. 바닥은 길보다 두 길쯤 낮다.
func shed() -> void:
	gable_frame()
	ledge(SHED_S,SHED_N,18.2,2.6,.35)
	corrugate(Vector3(SHED_S,0,SHED_Z),Vector3.RIGHT,SHED_N-SHED_S,Vector3.BACK,func(x: float) -> Vector2: return Vector2(PIT_Y-.05,shed_top(SHED_S+x)-.05))
	corrugate(Vector3(SHED_N,0,SHED_Z),Vector3.FORWARD,SHED_Z-.17,Vector3.RIGHT,func(_x: float) -> Vector2: return Vector2(PIT_Y-.05,shed_top(SHED_N)-.05))
	corrugate(Vector3(SHED_S,0,.17),Vector3.BACK,SHED_Z-.17,Vector3.LEFT,func(_x: float) -> Vector2: return Vector2(PIT_Y-.05,shed_top(SHED_S)-.05))
	# 골함석을 붙든 띠장 못자리에 남은 가로 이음
	for y: float in [16.45]:
		for i in 34:
			var x := SHED_S+.1+i*.182
			if y<shed_top(x)-.12 and x<SHED_N:
				stud(Vector3(x,y,SHED_Z+.013),.010,Color("2c1e17"))
	for side: float in [-1.,1.]:
		var end := (SHED_X-SHED_S+.34) if side<0. else (SHED_N-SHED_X+.42)
		var top := Vector3(SHED_X,SHED_TOP+.03,0)
		var foot := Vector3(SHED_X+side*end,SHED_TOP+.03-SHED_FALL*end,0)
		var long := top.distance_to(foot)
		var u := (foot-top)/long
		var up := Vector3(side*SHED_FALL,1,0).normalized()
		var axes := Basis(u,up,u.cross(up))
		var m := (top+foot)*.5
		# 지붕 판은 잔골이 처마 쪽으로 흐르고 0.9 m마다 겹쳐 이었다.
		tin_field(top+Vector3(0,0,SHED_Z+.40),u,long,up)
		solid("plain",m.x,m.y-.035,(SHED_Z+.40)*.5+.06,long,.045,SHED_Z+.34,"2b2723",.004,axes)
		solid("wood",m.x,m.y-.105,SHED_Z+.385,long+.02,.155,.030,"2e2a26",.005,axes)
		solid("steel",m.x,m.y+.004,SHED_Z+.398,long+.02,.030,.055,"b3b5b1",.004,axes)
		# 벽에 닿는 곳을 덮은 함석
		solid("steel",m.x,m.y+.05,.215,long,.12,.03,"868f93",.004,axes)
		# 처마 끝의 널
		solid("wood",foot.x-side*.02,foot.y-.075,(SHED_Z+.40)*.5+.06,.03,.10,SHED_Z+.34,"332e29",.005)
	pipe([Vector3(SHED_X,SHED_TOP+.045,.20),Vector3(SHED_X,SHED_TOP+.045,SHED_Z+.42)],.050,"8b959a","steel",12)
	close("LaneShed_")

# 골함석 벽. o에서 u로 펼치고 바깥은 out이다. span은 자리마다의 아래와 위 높이다.
func corrugate(o: Vector3,u: Vector3,wide: float,out: Vector3,span_of: Callable) -> void:
	const PITCH := .076
	const PART := 6
	var waves := maxi(1,roundi(wide/PITCH))
	var strips := waves*PART
	for i in strips:
		var tone := Color(SHEET[(i/PART/9)%SHEET.size()]).lerp(Color(SHEET[(i/PART)%SHEET.size()]),.3)
		var xs := [wide*i/strips,wide*(i+1)/strips]
		var push := []
		var ns := []
		for k in 2:
			var t := float((i+k)%PART)/PART*TAU
			push.append(sin(t)*.0135)
			ns.append((out-u*cos(t)*1.1).normalized())
		var ends := [span_of.call(xs[0]),span_of.call(xs[1])]
		var rows_of := 5
		for j in rows_of:
			var p := []
			var uv := []
			for q: Array in [[0,0],[1,0],[1,1],[0,1]]:
				var e: Vector2 = ends[q[0]]
				var y := lerpf(e.x,e.y,float(j+q[1])/rows_of)
				p.append(o+u*float(xs[q[0]])+out*float(push[q[0]])+Vector3.UP*y)
				uv.append(Vector2(xs[q[0]],y-PIT_Y))
			# 골 바닥에는 빛이 덜 들고 때가 앉는다.
			var deep := .42*(.5-.5*sin((i%PART+.5)/PART*TAU))
			quad("bare",p,[ns[0],ns[1],ns[1],ns[0]],uv,tone.darkened(deep),.3)

# 처마 쪽으로 잔골이 흐르는 옅은 함석. o는 용마루 앞 끝, u는 내려가는 쪽이다.
func tin_field(o: Vector3,u: Vector3,long: float,up: Vector3) -> void:
	const PITCH := .064
	var deep := SHED_Z+.40-.20
	var waves := roundi(deep/PITCH)
	for i in waves:
		var sheet_of := floori(i/14.)
		var tone := Color("66645f").lerp(Color("585752"),fposmod(sin(sheet_of*7.3)*43.,1.)*.6)
		var lift := .003 if i%14==0 else 0.
		for m in 3:
			var part: Array = [[0.,.36,0.,0.],[.36,.68,0.,.0075],[.68,1.,.0075,0.]][m]
			var za := o.z-(i+float(part[0]))*PITCH
			var zc := o.z-(i+float(part[1]))*PITCH
			var ha: float = part[2]+lift
			var hc: float = part[3]+lift
			var rows_of := 6
			for j in rows_of:
				var a := u*(long*j/rows_of)
				var c := u*(long*(j+1)/rows_of)
				var base := Vector3(o.x,o.y,0)
				var p := [base+a+up*ha+Vector3(0,0,za),base+a+up*hc+Vector3(0,0,zc),base+c+up*hc+Vector3(0,0,zc),base+c+up*ha+Vector3(0,0,za)]
				var n := (p[1]-p[0] as Vector3).cross(p[3]-p[0]).normalized()
				if n.dot(up)<0.:
					n = -n
					p = [p[0],p[3],p[2],p[1]]
				quad("tin",p,[n,n,n,n],p.map(func(q: Vector3) -> Vector2: return Vector2(q.z,q.y*2.)),tone.darkened(.10*float(j)/rows_of),.2)

# --- 파낸 자리와 흰 비탈 -----------------------------------------------------------

# 처마 끝 비탈: 위쪽 턱(찻집 밑)과 아래쪽 발치의 점들
const SLOPE_TOP := [Vector3(309.6,18.55,-178.25),Vector3(311.0,18.50,-178.45),Vector3(312.4,18.42,-178.62),Vector3(313.8,18.26,-178.75),Vector3(315.3,18.05,-178.62),Vector3(316.75,17.86,-178.35)]
const SLOPE_FOOT := [Vector3(310.35,14.25,-175.35),Vector3(311.5,14.25,-175.55),Vector3(312.75,14.25,-175.85),Vector3(314.0,14.25,-176.2),Vector3(315.3,14.25,-176.4),Vector3(316.55,14.25,-176.5)]

func slope_at(a: float,t: float) -> Vector3:
	var k := clampf(a,0.,.9999)*(SLOPE_TOP.size()-1)
	var i := floori(k)
	var top := (SLOPE_TOP[i] as Vector3).lerp(SLOPE_TOP[i+1],k-i)
	var foot := (SLOPE_FOOT[i] as Vector3).lerp(SLOPE_FOOT[i+1],k-i)
	var p := top.lerp(foot,t)
	# 뿜어 붙인 콘크리트의 완만한 물결과 어깨의 둥근 모서리
	var bulge := .20*sin(PI*pow(t,.75))+.05*(noise(Vector2(a*4.,t*3.))-.5)+.014*(noise(Vector2(a*15.,t*9.+4.))-.5)
	return p+Vector3(.15,.55,.82).normalized()*bulge

func white_slope() -> void:
	const NA := 64
	const NT := 44
	var pts := []
	for i in NA+1:
		var row := []
		for j in NT+1:
			row.append(slope_at(float(i)/NA,float(j)/NT))
		pts.append(row)
	for i in NA:
		for j in NT:
			var p := [pts[i][j+1],pts[i+1][j+1],pts[i+1][j],pts[i][j]]
			var ns := []
			for q: Array in [[i,j+1],[i+1,j+1],[i+1,j],[i,j]]:
				var a: Vector3 = pts[mini(q[0]+1,NA)][q[1]]-pts[maxi(q[0]-1,0)][q[1]]
				var c: Vector3 = pts[q[0]][maxi(q[1]-1,0)]-pts[q[0]][mini(q[1]+1,NT)]
				ns.append(a.cross(c).normalized())
			# 위 가장자리의 때와 흘러내린 물자국, 발치의 그늘진 이끼
			var tones := []
			for q: Array in [[i,j+1],[i+1,j+1],[i+1,j],[i,j]]:
				var t := float(q[1])/NT
				var run := noise(Vector2(q[0]*.42,q[1]*.05+3.))*noise(Vector2(q[0]*.17+9.,q[1]*.03))
				var soot := .34*(1.-smoothstep(.0,.10,t))+.42*smoothstep(.30,.62,run)*(1.-t*.6)+.45*smoothstep(.70,1.,t)
				tones.append(Color("9c9d9a").lerp(Color("50504a"),clampf(soot,0.,.85)).darkened(.08*noise(Vector2(q[0]*.9,q[1]*.9))))
			soft_quad("skin_mud",p,ns,p.map(func(q: Vector3) -> Vector2: return Vector2(q.x,q.y-q.z*.4)),tones)
	# 비탈 위쪽 턱에 박힌 돌과 낮은 블록담
	var before := Vector3.ZERO
	for i in 15:
		var t := (i+.5)/15.
		var p := slope_at(t,0.)
		var big := dice.randf_range(.22,.40)
		lump(p+Vector3(0,-.02,-.10),Vector3(big*1.25,big*.72,big*.8),Color(["74654f","6a5d4c","7d6d57","5f564a"][dice.randi()%4]))
	const COURSE := .20
	var from := Vector3(309.0,0,-178.66)
	var to := Vector3(313.35,0,-179.36)
	var u := (to-from).normalized()
	var long := from.distance_to(to)
	wall = Transform3D(Basis(u,Vector3.UP,u.cross(Vector3.UP)),Vector3(from.x,18.62,from.z))
	ledges = [[-1.,long+1.,.62,.5,.7]]
	solid("skin_mud",long*.5,.29,-.075,long,.60,.10,"55524a",.004)
	for r in 3:
		for k in range(-1,ceili(long/.4)+1):
			var x0 := maxf(0.,k*.4+(.2 if r%2 else 0.))
			var x1 := minf(long,k*.4+.4+(.2 if r%2 else 0.))
			if x1-x0>.05:
				solid("skin_mud",(x0+x1)*.5,(r+.5)*COURSE,-.06,x1-x0-.010,COURSE-.010,.15,BLOCK[dice.randi()%BLOCK.size()],.007)
	solid("skin_mud",long*.5,.615,-.06,long+.02,.03,.17,"66625a",.008)
	world_frame()
	# 비탈 서쪽 끝에 기대 놓은 사다리
	var foot := Vector3(310.75,14.3,-174.95)
	var head := Vector3(310.35,18.35,-177.75)
	var side := (head-foot).cross(Vector3.UP).normalized()*.19
	for s: float in [-1.,1.]:
		pipe([foot+side*s+Vector3(0,.0,.05),head+side*s+Vector3(0,.12,.05)],.021,"8b8a83","steel",10)
	for k in 13:
		var p := foot.lerp(head,(k+.6)/13.)+Vector3(0,.0,.05)
		pipe([p-side,p+side],.013,"807f78","steel",8)
	close("WhiteSlope_")

func noise(q: Vector2) -> float:
	var c := q.floor()
	var f := q-c
	f = f*f*(Vector2(3.,3.)-2.*f)
	var dot := func(p: Vector2) -> float: return fposmod(sin(p.x*127.1+p.y*311.7)*43758.5453,1.)
	return lerpf(lerpf(dot.call(c),dot.call(c+Vector2(1,0)),f.x),lerpf(dot.call(c+Vector2(0,1)),dot.call(c+Vector2(1,1)),f.x),f.y)

# 꼭짓점마다 색을 달리 준 네모. 얼룩이 네모 자국 없이 번진다.
func soft_quad(skin: String,p: Array,n: Array,uv: Array,tones: Array,seed := 0.) -> void:
	var tool := tool_for(skin)
	for k: int in [0,2,1,0,3,2]:
		dot_at(tool,p[k],n[k],uv[k],tones[k],seed)

# 각이 조금 죽은 자연석 한 덩이
func lump(at: Vector3,size: Vector3,tone: Color) -> void:
	const RING := 9
	const TALL := 6
	var seed := dice.randf()*40.
	var pts := []
	for j in TALL+1:
		var row := []
		var v := PI*j/TALL
		for i in RING:
			var a := TAU*i/RING
			var n := Vector3(sin(v)*cos(a),cos(v),sin(v)*sin(a))
			var r := .82+.34*noise(Vector2(n.x*1.7+seed,n.y*1.9+n.z*2.3))
			# 네모난 쪽으로 눌러 깬 돌처럼 만든다.
			n /= pow(pow(absf(n.x),3.)+pow(absf(n.y),3.)+pow(absf(n.z),3.),1./3.)
			row.append(at+n*r*size*.5)
		pts.append(row)
	for j in TALL:
		for i in RING:
			var k := (i+1)%RING
			var p := [pts[j+1][i],pts[j+1][k],pts[j][k],pts[j][i]]
			var n: Vector3 = (p[2]-p[0] as Vector3).cross(p[3]-p[1]).normalized()
			if n.dot((p[0]+p[2])*.5-at)<0.:
				n = -n
				p = [p[1],p[0],p[3],p[2]]
			quad("skin_stone",p,[n,n,n,n],p.map(func(q: Vector3) -> Vector2: return Vector2(q.x+q.z*.6,q.y+q.z*.4)),tone.darkened(.12*(1.-n.y)),seed)

# 헛간 둘레의 어두운 흙바닥
func pit_floor() -> void:
	patch("skin_mud",Vector3(309.5,PIT_Y,-168.6),Vector3(10.4,0,0),Vector3(0,0,-9.6),Color("4a463b"),.8)

# --- 길 서쪽 턱과 난간 ------------------------------------------------------------

func curb_side() -> void:
	# 난간 밑의 콘크리트 턱. 바깥 면은 파낸 바닥까지 내려간다.
	for i in WEST.size()-1:
		var a: Vector2 = WEST[i]
		var c: Vector2 = WEST[i+1]
		var ya := lane_y(a.y)
		var yc := lane_y(c.y)
		var from := Vector3(a.x,0,-a.y)
		var to := Vector3(c.x,0,-c.y)
		var u := (to-from).normalized()
		var long := from.distance_to(to)
		# u는 남쪽, 바깥(파낸 쪽)은 서쪽이다.
		wall = Transform3D(Basis(u,Vector3.UP,u.cross(Vector3.UP)),from)
		var n := maxi(1,ceili(long/.45))
		for k in n:
			var x0 := long*k/n
			var x1 := long*(k+1)/n
			var y0 := lerpf(ya,yc,float(k)/n)
			var y1 := lerpf(ya,yc,float(k+1)/n)
			# 닳아서 이가 빠진 윗면, 안쪽과 바깥쪽 모서리
			var w0 := .10+.025*noise(Vector2(i*3.+k*.9,1.))
			var ring := func(x: float,y: float,chip: float) -> Array:
				return [Vector3(x,y-.05,-.02),Vector3(x,y+.055-chip,-.015),Vector3(x,y+.075-chip*.5,.02),Vector3(x,y+.072,.22),Vector3(x,y+.050,.25),Vector3(x,PIT_Y-.1,.25)]
			var chip_a := .03*noise(Vector2(i*5.+k*1.3,7.))
			var chip_c := .03*noise(Vector2(i*5.+(k+1)*1.3,7.))
			var ra: Array = ring.call(x0-.004,y0,chip_a)
			var rc: Array = ring.call(x1+.004,y1,chip_c)
			for j in ra.size()-1:
				var p := [ra[j],rc[j],rc[j+1],ra[j+1]]
				var out: Vector3 = [Vector3(0,.2,-1),Vector3(0,.8,-.6),Vector3.UP,Vector3(0,.7,.7),Vector3.BACK][j].normalized()
				if (p[1]-p[0] as Vector3).cross(p[3]-p[0]).dot(out)<0.:
					p = [p[1],p[0],p[3],p[2]]
				var tone := Color("79746a").darkened(.10*noise(Vector2(i+k*.7,j)))
				if j==4:
					tone = Color("55514a").darkened(.12*noise(Vector2(k*.6+i,2.)))
				quad("skin_mud",p,[out,out,out,out],p.map(func(q: Vector3) -> Vector2: return Vector2(q.x+long*i,q.y+q.z)),tone)
	world_frame()
	# 전봇대 곁 비탈머리의 돌덩이
	for item: Array in [[Vector3(316.55,17.98,-178.55),Vector3(.52,.30,.38),"6f6250"],[Vector3(316.0,18.02,-178.72),Vector3(.42,.28,.36),"5f564a"],[Vector3(315.35,18.12,-178.80),Vector3(.55,.36,.40),"77684f"],[Vector3(314.6,18.18,-178.92),Vector3(.46,.30,.36),"665b4c"],[Vector3(313.95,18.28,-179.05),Vector3(.50,.34,.38),"73664f"]]:
		lump(item[0],item[1],Color(item[2]))
	pipe_rail()
	close("LaneCurb_")

# 흰 관 두 줄 난간. 지주 머리가 녹슬었다.
func pipe_rail() -> void:
	var line := []
	for i in range(2,WEST.size()):
		var p: Vector2 = WEST[i]
		line.append(Vector3(p.x-.10,lane_y(p.y)+.06,-p.y))
	line.append(Vector3(317.0,16.42,-169.86))
	var posts := []
	for i in line.size():
		posts.append(line[i])
	var before := Vector3.ZERO
	for i in posts.size():
		var foot: Vector3 = posts[i]
		var head := foot+Vector3.UP*.78
		pipe([foot-Vector3.UP*.12,head],.030,RAIL_WHITE,"steel",14)
		solid("steel",foot.x,foot.y+.012,foot.z,.11,.024,.11,"b9b3a5",.004)
		# 녹이 번진 지주 머리와 이음 고리
		pipe([head-Vector3.UP*.035,head+Vector3.UP*.012],.0325,"8e5a3b","rust",12)
		pipe([head+Vector3.UP*.008,head+Vector3.UP*.022],.026,"7a4629","rust",12)
		for h: float in [.36,.70]:
			pipe([foot+Vector3.UP*(h-.026),foot+Vector3.UP*(h+.026)],.040,"cbc8bd","steel",14)
		if i>0:
			for h: float in [.36,.70]:
				pipe([before+Vector3.UP*h,foot+Vector3.UP*h],.0235,RAIL_WHITE,"steel",12)
				# 이음매 옆에서 벗겨진 칠
				if dice.randf()<.45:
					var u := (foot-before).normalized()
					var at := before.lerp(foot,dice.randf_range(.2,.8))+Vector3.UP*h
					pipe([at,at+u*dice.randf_range(.02,.05)],.0238,"a08672","steel",10)
		before = foot

# --- 블록담 -------------------------------------------------------------------

const WALL_END := 14.9

# 담 윗면. 내리막을 따라 한 줄이나 두 줄씩 낮아진다.
func wall_top(s: float) -> float:
	var north: float = along_wall(s)[0].y
	if s>13.95:
		return 18.47
	# 찻집 앞(N100)과 골목(N105) 두 사진을 함께 보면 담이 눈높이를 따라 올라간다.
	if north>182.9:
		return 20.05
	if north>180.9:
		return 19.85
	if north>178.6:
		return 19.65
	if north>177.2:
		return 19.45
	return 19.05 if north>175.03 else 18.70

# 블록 밑을 받치는 덧바른 돌 기단의 윗면
func band_top(s: float) -> float:
	var north: float = along_wall(s)[0].y
	if s>line_at[8]:
		return 17.80
	for item: Array in [[176.,1.9],[178.,.40],[180.,.24],[190.,.16]]:
		if north<=item[0]:
			if item[0]==176.:
				return minf(lane_y(north)+lerpf(.40,.62,smoothstep(176.,174.6,north))+.75*smoothstep(174.4,172.3,north),17.80)
			return lane_y(north)+float(item[1])
	return lane_y(north)+.16

func block_wall() -> void:
	const COURSE := .20
	const BLOCK_W := .40
	var count := ceili(WALL_END/BLOCK_W)
	var last_top := 0.
	for r_shift in 1:
		for k in count:
			var s0 := k*BLOCK_W
			var s1 := minf(WALL_END,s0+BLOCK_W)
			var from: Vector2 = along_wall(s0+.001)[0]
			var to: Vector2 = along_wall(s1-.001)[0]
			var top := wall_top((s0+s1)*.5)
			var low := minf(band_top(s0),band_top(s1))-.10
			var a := Vector3(from.x,0,-from.y)
			var c := Vector3(to.x,0,-to.y)
			var u := (c-a).normalized()
			var long := a.distance_to(c)
			wall = Transform3D(Basis(u,Vector3.UP,u.cross(Vector3.UP)),a)
			ledges = [[-1.,2.,top+.01,.42,.62+.25*noise(Vector2(s0*.9,3.))],[-1.,2.,low+.55,.9,-.0]]
			# 담 안쪽까지 막은 속
			solid("skin_mud",long*.5,(low+top)*.5,-.064,long+.03,top-low,.13,"413f39",.002)
			var rows_of := ceili((top-low)/COURSE)
			for r in rows_of:
				var hi := top-r*COURSE
				var lo := maxf(low,hi-COURSE)
				if hi-lo<.04:
					continue
				var tone := Color(BLOCK[(r*7+k*5+(r*k)%3)%BLOCK.size()])
				# 빗물이 스민 검은 자리. 이웃 블록까지 이어진다.
				var damp := noise(Vector2(s0*.55,hi*1.6+2.))*.6+noise(Vector2(s0*1.7,hi*2.9))*.4
				tone = tone.lerp(Color("34342f"),.42*smoothstep(.48,.86,damp))
				solid("skin_mud",long*.5,(lo+hi)*.5,-.062,long-.008,hi-lo-.008,.15,tone.to_html(false),.0035)
			# 덧바른 윗면
			solid("skin_mud",long*.5,top+.012,-.075,long+.004,.030,.172,"4a4842",.009)
			if k>0 and absf(top-last_top)>.02:
				# 담이 낮아지는 자리의 마구리
				var high := maxf(top,last_top)
				var low_end := minf(top,last_top)
				var x := .010 if top>last_top else -.010
				solid("skin_mud",x,(high+low_end)*.5+.005,-.075,.030,high-low_end+.03,.172,"4d4a44",.008)
			last_top = top
			# 고르게 흐른 줄눈 밖으로 삐져나온 시멘트
			if dice.randf()<.45:
				solid("skin_mud",dice.randf_range(.05,long-.05),top-COURSE*dice.randi_range(1,4),.013,dice.randf_range(.05,.16),.016,.010,"55524b",.004)
	ledges.clear()
	world_frame()
	close("LaneBlocks_")

# 블록 밑의 막돌에 시멘트를 거칠게 덧바른 기단. 물기로 검게 얼룩졌다.
func mortar_foot() -> void:
	const STEP := .07
	const TALL := 12
	var end := line_at[7]+.55
	var count := ceili(end/STEP)
	var pts := []
	for i in count+1:
		var s := minf(end,i*STEP)
		var at: Array = along_wall(s)
		var p: Vector2 = at[0]
		var n: Vector2 = at[1]
		var low := lane_y(p.y)-.10
		var high := band_top(s)+.05*sin(s*5.1)+.07*(noise(Vector2(s*2.3,5.))-.5)
		var row := []
		for j in TALL+1:
			var t := float(j)/TALL
			var y := lerpf(low,high,t)
			var big := noise(Vector2(s*3.1,y*4.3))
			var fine := noise(Vector2(s*13.,y*15.+4.))
			var out := .022+.052*(1.-t)*clampf(high-low,.2,.8)+.024*big+.008*fine
			out *= (1. if t<.92 else .55)*smoothstep(0.,.5,end-s+.02)
			if j==TALL:
				out = -.01
			row.append(Vector3(p.x+n.x*out,y,-(p.y+n.y*out)))
		pts.append(row)
	for i in count:
		for j in TALL:
			var p := [pts[i][j],pts[i+1][j],pts[i+1][j+1],pts[i][j+1]]
			var ns := []
			for q: Array in [[i,j],[i+1,j],[i+1,j+1],[i,j+1]]:
				var a: Vector3 = pts[mini(q[0]+1,count)][q[1]]-pts[maxi(q[0]-1,0)][q[1]]
				var c: Vector3 = pts[q[0]][mini(q[1]+1,TALL)]-pts[q[0]][maxi(q[1]-1,0)]
				ns.append(a.cross(c).normalized())
			var tones := []
			for q: Array in [[i,j],[i+1,j],[i+1,j+1],[i,j+1]]:
				var s: float = q[0]*STEP
				var y := float(q[1])/TALL
				var black := noise(Vector2(s*1.5,y*2.2+7.))*.45+noise(Vector2(s*5.5,y*4.))*.35+noise(Vector2(s*14.,y*9.))*.20
				tones.append(Color("55534c").lerp(Color("23231f"),.80*smoothstep(.40,.66,black+.12*y)))
			soft_quad("skin_mud",p,ns,p.map(func(q: Vector3) -> Vector2: return Vector2(q.x*.4-q.z,q.y+q.x*.4)),tones)
	close("LaneFoot_")

# --- 마름모 석축 ----------------------------------------------------------------

func stone_top(s: float) -> float:
	if s<line_at[8]:
		return band_top(s)
	# 담이 끝나는 굽이까지는 담을 받치고, 그다음은 대문까지 윗선이 거의 평평하다. 길이 내려가는 만큼 담이 높아진다.
	var p: Vector2 = along_wall(s)[0]
	return lerpf(17.80,18.18,smoothstep(WALL_END-.25,WALL_END+3.2,s)) if p.x>321.3 else 17.80

func on_stone(p: Vector2,out: float) -> Vector3:
	var at: Array = along_wall(p.x)
	var q: Vector2 = at[0]
	var n: Vector2 = at[1]
	var y := foot_y(p.x)
	var push := out+.02-(p.y-y)*.055
	return Vector3(q.x+n.x*push,p.y,-(q.y+n.y*push))

# 45도로 세운 막돌을 맞물리고 줄눈을 도톰하게 덧그린 석축
func diamond_wall() -> void:
	const HALF_W := .285
	const HALF_H := .255
	var first := line_at[7]+.25
	var last := line_at[-1]
	# 쌓은 면의 테두리(담을 따라 잰 거리, 높이)
	var ring := PackedVector2Array()
	var n := 60
	for i in n+1:
		var s := lerpf(first,last,float(i)/n)
		ring.append(Vector2(s,foot_y(s)-.12))
	for i in range(n,-1,-1):
		var s := lerpf(first,last,float(i)/n)
		ring.append(Vector2(s,stone_top(s)-.03))
	# 시멘트 바탕
	for i in n*2:
		var s0 := lerpf(first,last,i/(n*2.))
		var s1 := lerpf(first,last,(i+1)/(n*2.))
		for j in 6:
			var p := []
			for q: Array in [[s0,j],[s1,j],[s1,j+1],[s0,j+1]]:
				p.append(on_stone(Vector2(q[0],lerpf(foot_y(q[0])-.12,stone_top(q[0]),float(q[1])/6.)),.0))
			var out := (p[1]-p[0] as Vector3).cross(p[3]-p[0]).normalized()
			quad("skin_mud",p,[out,out,out,out],p.map(func(q: Vector3) -> Vector2: return Vector2(q.x-q.z*.4,q.y)),Color("6a6358").darkened(.2*noise(Vector2(s0*1.3,j*.5))))
	# 흔들어 놓은 격자점. 이웃한 돌이 같은 점을 나눠 가진다.
	var base := foot_y(last)-.6
	var node := func(i: int,j: int) -> Vector2:
		var c := Vector2(first+(i-j)*HALF_W,base+(i+j)*HALF_H)
		var h := func(k: float) -> float: return fposmod(sin(i*12.9898+j*78.233+k)*43758.5453,1.)-.5
		return c+Vector2(float(h.call(1.))*.20,float(h.call(7.))*.17)
	var span_i := ceili((last-first)/HALF_W)+16
	for i in range(-12,span_i):
		for j in range(-span_i,14):
			var middle := Vector2(first+(i-j)*HALF_W,base+(i+j+1)*HALF_H)
			if middle.x<first-.6 or middle.x>last+.6 or middle.y<foot_y(clampf(middle.x,first,last))-.6 or middle.y>19.2:
				continue
			var corner := [node.call(i,j),node.call(i+1,j),node.call(i+1,j+1),node.call(i,j+1)]
			var center := Vector2.ZERO
			for q: Vector2 in corner:
				center += q*.25
			# 줄눈 폭만큼 안으로 들인다.
			var cell := PackedVector2Array()
			for q: Vector2 in corner:
				cell.append(q+(center-q).normalized()*.022)
			var cuts := Geometry2D.intersect_polygons(cell,ring)
			var seed := dice.randf()
			var brown := clampf(1.-(center.x-first)/2.6,0.,.9)
			if dice.randf()<.10:
				brown = maxf(brown,.75)
			var tone := Color((STONE_BROWN if dice.randf()<brown else STONE_DARK)[dice.randi()%4]).darkened(dice.randf()*.12)
			# 굽이를 돌면 볕에 바랜 회색 화강암으로 바뀐다.
			tone = tone.lerp(Color(STONE_PALE[dice.randi()%STONE_PALE.size()]).darkened(dice.randf()*.16),.88*smoothstep(first+4.,first+8.,center.x))
			var swell := dice.randf_range(.022,.050)
			for cut: PackedVector2Array in cuts:
				if cut.size()>=3 and polygon_size(cut)>.004:
					boulder(cut,on_stone,swell,tone,seed)
			for edge: Array in [[corner[0],corner[1]],[corner[0],corner[3]]]:
				for piece_of: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array(edge),ring):
					if piece_of.size()>=2:
						joint(piece_of[0],piece_of[-1])
	# 윗면의 시멘트 턱
	for i in n:
		var s0 := lerpf(first,last,float(i)/n)
		var s1 := lerpf(first,last,float(i+1)/n)
		if s1<line_at[8]:
			continue
		var a := on_stone(Vector2(s0,stone_top(s0)),-.10)
		var c := on_stone(Vector2(s1,stone_top(s1)),-.10)
		var u := (c-a).normalized()
		var side := u.cross(Vector3.UP).normalized()
		solid("skin_mud",(a.x+c.x)*.5,(a.y+c.y)*.5-.015,(a.z+c.z)*.5,a.distance_to(c)+.012,.085,.27,["5c574c","635e53","565147"][i%3],.018,Basis(u,side.cross(u),side))
	close("Diamonds_")

func polygon_size(p: PackedVector2Array) -> float:
	var total := 0.
	for i in p.size():
		total += p[i].cross(p[(i+1)%p.size()])
	return absf(total)*.5

# 돌 사이로 도톰하게 솟은 줄눈 한 가닥
func joint(a: Vector2,c: Vector2) -> void:
	var u := (c-a).normalized()
	var v := Vector2(-u.y,u.x)
	var n := maxi(1,ceili(a.distance_to(c)/.10))
	var before := []
	for i in n+1:
		var p := a.lerp(c,float(i)/n)
		var wide := .016+.010*noise(p*7.)
		var row := [on_stone(p-v*wide*1.25,.004),on_stone(p-v*wide*.55,.022),on_stone(p+v*wide*.55,.022),on_stone(p+v*wide*1.25,.004)]
		if i>0:
			var tone := Color(MORTAR).lerp(Color("a09f98"),smoothstep(19.,22.5,p.x)).lerp(Color("3b3831"),.75*smoothstep(.42,.75,noise(p*1.7+Vector2(3.,9.))))
			for k in 3:
				var q := [before[k],row[k],row[k+1],before[k+1]]
				var out := (q[1]-q[0] as Vector3).cross(q[3]-q[0]).normalized()
				quad("skin_mud",q,[out,out,out,out],[p,p+Vector2(.1,0),p+Vector2(.1,.03),p+Vector2(0,.03)],tone)
		before = row

# --- 검은 철망 ------------------------------------------------------------------

func mesh_fences(all: Array) -> void:
	world_frame()
	var fences := all.map(func(item: Array) -> Array: return [before_ivy_wall(item[0]),item[1]])
	for item: Array in fences:
		if not item[1]:
			continue
		var path: PackedVector3Array = item[0]
		if path.size()<2:
			continue
		for i in range(1,path.size()):
			worn_curb(path[i-1],path[i])
	close("MeshCurb_")
	for item: Array in fences:
		if not item[1]:
			continue
		var path: PackedVector3Array = item[0]
		for i in path.size():
			var foot := path[i]
			pipe([foot-Vector3.UP*.05,foot+Vector3.UP*1.10],.030,NET_IRON,"steel",12)
			pipe([foot+Vector3.UP*1.095,foot+Vector3.UP*1.115],.036,NET_IRON,"steel",12)
			if i>0:
				net(path[i-1],foot)
	close("MeshNet_")
	for node: MeshInstance3D in find_children("MeshNet_*","MeshInstance3D",true,false):
		node.visibility_range_end = 60.

# 철망은 두 단 담(HillEnd.gd)이 서는 자리 앞에서 끝난다(N101).
func before_ivy_wall(path: PackedVector3Array) -> PackedVector3Array:
	const END := 341.45
	var kept := PackedVector3Array()
	for i in path.size():
		var past := path[i].x>END and path[i].x<346. and absf(path[i].z+177.2)<1.6
		if i>0 and past!=(path[i-1].x>END) and absf(path[i].z+177.2)<1.6:
			kept.append(path[i-1].lerp(path[i],(END-path[i-1].x)/(path[i].x-path[i-1].x)))
		if not past:
			kept.append(path[i])
	return kept

# 윗단이 삼각으로 접힌 용접 철망 한 칸
func net(a: Vector3,c: Vector3) -> void:
	var u := (c-a).normalized()
	var out := Vector3(u.z,0,-u.x).normalized()
	# 접힌 단면: [높이, 앞으로 나온 거리]
	var shape := [[.07,.0],[.84,.0],[.92,.055],[1.02,.0],[.93,-.035]]
	for h: float in [.07,.22,.37,.52,.67]:
		wire_bar(a+Vector3.UP*h,c+Vector3.UP*h,.0036)
	for s: Array in shape.slice(1):
		wire_bar(a+Vector3.UP*float(s[0])+out*float(s[1]),c+Vector3.UP*float(s[0])+out*float(s[1]),.0036)
	var n := maxi(2,roundi(a.distance_to(c)/.052))
	for k in range(1,n):
		var p := a.lerp(c,float(k)/n)
		for j in shape.size()-1:
			wire_bar(p+Vector3.UP*float(shape[j][0])+out*float(shape[j][1]),p+Vector3.UP*float(shape[j+1][0])+out*float(shape[j+1][1]),.0024)

func wire_bar(a: Vector3,c: Vector3,r: float) -> void:
	var u := (c-a).normalized()
	var side := u.cross(Vector3.UP if absf(u.y)<.9 else Vector3.RIGHT).normalized()
	var up := side.cross(u)
	for k in 3:
		var n0 := side*cos(TAU*k/3.)+up*sin(TAU*k/3.)
		var n1 := side*cos(TAU*(k+1)/3.)+up*sin(TAU*(k+1)/3.)
		var p := [a+n0*r,a+n1*r,c+n1*r,c+n0*r]
		var out := (n0+n1).normalized()
		if (p[1]-p[0] as Vector3).cross(p[3]-p[0]).dot(out)<0.:
			p = [p[1],p[0],p[3],p[2]]
		quad("steel",p,[out,out,out,out],[Vector2.ZERO,Vector2(.01,0),Vector2(.01,.1),Vector2(0,.1)],Color(NET_IRON))

# 귀가 닳은 길가의 콘크리트 턱
func worn_curb(a: Vector3,c: Vector3) -> void:
	var u := ((c-a)*Vector3(1,0,1)).normalized()
	var side := u.cross(Vector3.UP)
	var long := a.distance_to(c)
	var n := maxi(1,ceili(long/.25))
	var before := []
	for k in n+1:
		var p := a.lerp(c,float(k)/n)
		var ring := []
		var wear := noise(Vector2(p.x*2.1,p.z*2.1))
		for q: Array in [[-.13,-.35],[-.125,.045],[-.085-.02*wear,.095-.02*wear],[.06,.105-.015*wear],[.105,.06],[.115,-.9]]:
			ring.append(p+side*float(q[0])+Vector3.UP*float(q[1]))
		if k>0:
			var center: Vector3 = p+Vector3.DOWN*.1
			for j in ring.size()-1:
				var q := [before[j],ring[j],ring[j+1],before[j+1]]
				var out := (q[1]-q[0] as Vector3).cross(q[3]-q[0]).normalized()
				if out.dot((q[0]+q[2])*.5-center)<0.:
					out = -out
					q = [q[1],q[0],q[3],q[2]]
				var tone := Color("7e786c").darkened(.30*smoothstep(.45,.8,noise(Vector2(p.x*1.3+j,p.z*1.7))))
				quad("skin_mud",q,[out,out,out,out],q.map(func(v: Vector3) -> Vector2: return Vector2(v.x-v.z,v.y+v.z*.2)),tone)
		before = ring

# --- 길바닥 --------------------------------------------------------------------

# 담 밑에서 잰 거리로 줄을 긋는 낡은 콘크리트 길. UV는 담을 따라 잰 거리와 담까지의 거리(m)다.
func lane_road() -> void:
	const CELL_M := .25
	var area := PackedVector2Array([Vector2(312.75,183.95)])
	for p: Vector2 in EAST:
		area.append(p)
	for p: Vector2 in RIM:
		area.append(p)
	for i in range(WEST.size()-1,-1,-1):
		area.append(WEST[i])
	area.append(Vector2(313.45,180.0))
	var box := Rect2(area[0],Vector2.ZERO)
	for p: Vector2 in area:
		box = box.expand(p)
	var strip := func(p: Vector2) -> Vector2:
		var best := INF
		var out := Vector2.ZERO
		for i in range(1,EAST.size()):
			var q := Geometry2D.get_closest_point_to_segment(p,EAST[i-1],EAST[i])
			var d := q.distance_to(p)
			if d<best:
				best = d
				out = Vector2(line_at[i-1]+q.distance_to(EAST[i-1]),d)
		return out
	var known := {}
	var level_at := func(p: Vector2) -> float:
		var key := Vector2i((p*200.).round())
		if known.has(key):
			return known[key]
		var y: float = ground.call(Vector2(p.x,-p.y))
		var near: Vector2 = strip.call(p)
		if near.x<line_at[9]:
			if near.y<1.3:
				y = lane_y(p.y)
		elif near.y<.75:
			y = foot_y(near.x)
		if not is_finite(y) or y<13.5:
			# 못 걷는 가장자리는 가까운 바닥 높이를 따른다.
			y = NAN
			for reach: float in [.12,.24,.4,.6,.9]:
				var total := 0.
				var count := 0
				for k in 12:
					var q := p+Vector2.from_angle(TAU*k/12.)*reach
					var h: float = ground.call(Vector2(q.x,-q.y))
					if is_finite(h) and h>13.5:
						total += h
						count += 1
				if count>0:
					y = total/count
					break
		known[key] = y
		return y
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var from := box.position.floor()
	var counts := Vector2i(((box.end-from)/CELL_M).ceil())
	for j in counts.y:
		for i in counts.x:
			var a := from+Vector2(i,j)*CELL_M
			var cell := PackedVector2Array([a,a+Vector2(CELL_M,0),a+Vector2(CELL_M,CELL_M),a+Vector2(0,CELL_M)])
			for part: PackedVector2Array in Geometry2D.intersect_polygons(cell,area):
				var order := Geometry2D.triangulate_polygon(part)
				for k in range(0,order.size(),3):
					var tri := [part[order[k]],part[order[k+1]],part[order[k+2]]]
					if (tri[1]-tri[0]).cross(tri[2]-tri[0])>0.:
						tri.reverse()
					for p: Vector2 in tri:
						var y: float = level_at.call(p)
						if is_nan(y):
							y = 16.3
						st.set_uv(strip.call(p))
						st.set_uv2(p)
						st.add_vertex(Vector3(p.x,y+.016,-p.y))
	st.index()
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.name = "GableRoad"
	node.mesh = st.commit()
	node.material_override = lane_coat()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 120.
	add_child(node)
	red_plates()

# 담 밑에 줄지어 박힌 붉은 요철판
func red_plates() -> void:
	world_frame()
	for item: Array in [[15.6,18.3,.10],[20.2,22.0,.10]]:
		var s: float = item[0]
		while s<item[1]-.1:
			var at: Array = along_wall(s+.15)
			var q: Vector2 = at[0]
			var n: Vector2 = at[1]
			var p := q+n*(float(item[2])+.15)
			var y := foot_y(s+.15)
			var ahead: Vector2 = along_wall(s+.65)[0]
			var u := (Vector3(ahead.x,foot_y(s+.65),-ahead.y)-Vector3(q.x,foot_y(s+.15),-q.y)).normalized()
			var z := Vector3(n.x,0,-n.y).normalized()
			z = (z-u*z.dot(u)).normalized()
			var axes := Basis(u,z.cross(u),z)
			var tone := Color(["7a332c","6d2d28","85392f"][dice.randi()%3]).darkened(.12*dice.randf())
			solid("skin_paint",p.x,y+.022,-p.y,.292,.030,.292,tone.to_html(false),.004,axes)
			for i in 5:
				for j in 5:
					var c := Vector3(p.x,y+.022,-p.y)+axes*Vector3((i-2)*.054,.015,(j-2)*.054)
					solid("skin_paint",c.x,c.y+.002,c.z,.030,.008,.030,tone.darkened(.06).to_html(false),.003,axes)
			s += .30
	close("RedPlates_")

func lane_coat() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform sampler2D grit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bend = 13.0;
float gl_dot(vec2 c) {
	return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453);
}
float gl_noise(vec2 q) {
	vec2 c = floor(q);
	vec2 f = q-c;
	f = f*f*(3.-2.*f);
	return mix(mix(gl_dot(c),gl_dot(c+vec2(1.,0.)),f.x),mix(gl_dot(c+vec2(0.,1.)),gl_dot(c+vec2(1.,1.)),f.x),f.y);
}
float gl_cloud(vec2 q) {
	return gl_noise(q)*.5+gl_noise(q*2.13+7.1)*.3+gl_noise(q*4.7+3.3)*.2;
}
float gl_line(float d,float w) {
	float px = fwidth(d);
	return (1.-smoothstep(w,w+px+.004,abs(d)))*clamp(w*3./max(px,.0001),0.,1.);
}
void vertex() {
	TANGENT = vec3(1.,0.,0.);
	BINORMAL = vec3(0.,0.,-1.);
}
void fragment() {
	vec2 gl_p = UV2;
	float gl_s = UV.x;
	float gl_d = UV.y;
	float gl_broad = gl_cloud(gl_p*.5+4.);
	float gl_patch = gl_cloud(gl_p*2.6+3.);
	float gl_sand = texture(grit,gl_p/.27).r/.29;
	float gl_coarse = texture(grit,gl_p.yx/.61).r/.29;
	// 잔돌이 드러난 갈색 도는 콘크리트
	vec3 col = mix(vec3(.108,.104,.095),vec3(.182,.176,.162),gl_broad)*mix(.84,1.12,gl_patch)*mix(1.,gl_sand*gl_coarse,.46);
	float gl_sway = (gl_noise(gl_p*.9)-.5)*.12;
	// 담 밑의 매끈한 시멘트 띠
	float gl_gutter = 1.-smoothstep(.40,.43,gl_d+gl_sway*.5);
	vec3 gl_smooth = mix(vec3(.108,.107,.098),vec3(.150,.147,.135),gl_patch)*mix(1.,gl_sand,.25);
	col = mix(col,gl_smooth,gl_gutter);
	// 판을 나눈 줄과 가로로 끊은 줄
	float gl_mid = 1.38+gl_sway+.10*sin(gl_s*.7);
	float gl_side = step(gl_mid,gl_d);
	float gl_cut = gl_s+(gl_side>.5 ? 1.55 : 0.)+gl_sway;
	float gl_slab = floor(gl_cut/3.4);
	col *= mix(.86,1.10,gl_dot(vec2(gl_slab,gl_side)));
	float gl_joint = max(gl_line(gl_d-gl_mid,.006),gl_line((fract(gl_cut/3.4+.5)-.5)*3.4,.006));
	gl_joint = max(gl_joint,gl_line(gl_d+gl_sway*.5-.415,.008)*.8);
	// 덧바른 자리
	float gl_skin = gl_cloud(gl_p*vec2(.42,.37)+19.);
	float gl_mend = smoothstep(.60,.62,gl_skin)*(1.-gl_gutter);
	col = mix(col,vec3(.146,.141,.126)*mix(1.,gl_sand,.28),gl_mend*.62);
	col *= 1.-.22*(1.-smoothstep(.0,.010,abs(gl_skin-.608)));
	// 갈라진 금
	float gl_vein = abs(gl_noise(gl_p*vec2(.75,.95)+vec2(gl_patch*.45,gl_noise(gl_p*4.)*.12)+31.)-.5);
	float gl_open = smoothstep(.40,.60,gl_cloud(gl_p*.5+11.));
	float gl_crack = (1.-smoothstep(.003,.006+fwidth(gl_vein),gl_vein))*gl_open;
	float gl_thin = abs(gl_noise(gl_p*vec2(2.1,1.8)+gl_patch*.5+53.)-.5);
	gl_crack = max(gl_crack,(1.-smoothstep(.002,.005+fwidth(gl_thin),gl_thin))*smoothstep(.55,.7,gl_broad)*.6);
	// 관을 묻고 메운 아스팔트 띠. 굽이 위쪽에서 시작해 담을 따라 꺾여 내려간다.
	float gl_ragged = (gl_noise(gl_p*9.)-.5)*.025+(gl_noise(gl_p*31.)-.5)*.012;
	float gl_wide = mix(.44,.52,smoothstep(bend-3.,bend+2.,gl_s));
	float gl_tar = smoothstep(.0,.008,min(gl_d-.50+gl_ragged,.50+gl_wide-gl_d+gl_ragged));
	gl_tar *= smoothstep(6.6,6.61,gl_s+gl_ragged);
	float gl_box = smoothstep(.0,.008,min(min(gl_s-8.05,9.0-gl_s),min(gl_d-.50,1.32-gl_d))+gl_ragged);
	gl_tar = max(gl_tar,gl_box);
	vec3 gl_black = mix(vec3(.050,.050,.052),vec3(.078,.077,.076),gl_patch)*mix(.75,1.25,gl_sand*.55);
	col = mix(col,gl_black,gl_tar);
	col *= 1.-.62*max(gl_joint*.85,gl_crack)*(1.-gl_tar);
	// 물이 흐르다 마른 얼룩, 담 밑과 가장자리의 이끼
	float gl_stain = smoothstep(.50,.74,gl_cloud(gl_p*vec2(.8,.6)+37.));
	col *= 1.-.26*gl_stain;
	float gl_wet = 1.-smoothstep(.0,.16+.22*gl_patch,gl_d);
	col = mix(col,mix(vec3(.052,.050,.042),vec3(.045,.055,.028),smoothstep(.45,.7,gl_patch))*mix(1.,gl_sand,.5),gl_wet*.72);
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	NORMAL_MAP = texture(relief,gl_p/.27).rgb;
	NORMAL_MAP_DEPTH = mix(mix(1.0,.35,max(gl_mend,gl_gutter)),.7,gl_tar);
	ROUGHNESS = mix(.95,.88,max(gl_mend,gl_gutter));
	SPECULAR = .2;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grit",HarePictures.gen("gravel","Color"))
	mat.set_shader_parameter("relief",HarePictures.gen("gravel","NormalGL"))
	mat.set_shader_parameter("bend",line_at[9])
	return mat

# 분홍 벽은 사진에서 물자국이 거의 없어 같은 뿜칠을 옅은 얼룩으로 쓴다.
func recipe(skin: String) -> Array:
	return super.recipe("stucco" if skin=="calm_stucco" else skin)

func skin_material(skin: String) -> ShaderMaterial:
	if skin!="calm_stucco":
		return super.skin_material(skin)
	var made := super.skin_material(skin).duplicate() as ShaderMaterial
	made.set_shader_parameter("calm",.85)
	return made
