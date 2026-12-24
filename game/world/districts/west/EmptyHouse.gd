extends "res://world/districts/west/RidgeLane.gd"
## 3장의 빈집과 텃밭. 길·석축·난간·계단은 N218 사진에서 읽었다. 석축 위의 집은 처마 끝만 사진에 보여 나머지는 지어냈다.
## 텃밭은 이야기에서 할머니가 가꾸는 곳이라 사진의 칡밭 서쪽 반에 층을 지어 넣었다.
## 자리는 길을 따라 북서로 가는 s와 산 쪽으로 들어가는 t(m)로 적는다. 줄은 tools/world/empty_house.py와 같다.
const HOME_AT := Vector2(30.2,101.9)
const S := Vector2(-.8111,.5849)
const T := Vector2(.5849,.8111)
const RUN := [0.,2.,6.,10.,14.,18.,20.,22.,30.]
const LEVELS := [28.5,28.4,28.3,28.4,28.6,28.9,29.0,29.1,29.1]
const SEA := [Vector2(1.4,-3.55),Vector2(3.0,-2.6),Vector2(4.6,-1.75),Vector2(15.,-1.75),Vector2(25.4,-1.75),Vector2(27.0,-2.6),Vector2(28.4,-3.55)]
const YARD := 30.7
const BEDS := [[-6.6,-3.9,27.20],[-9.4,-6.9,26.55],[-12.2,-9.7,25.90]]
const FLIGHTS := [[-1.75,-4.15,28.53,27.20,8],[-6.30,-7.20,27.20,26.55,4],[-9.10,-10.00,26.55,25.90,4]]
const STAIR := Vector2(12.4,13.6)
const BACK := [Vector3(29.5,9.9,32.3),Vector3(24.,9.9,32.6),Vector3(20.5,9.9,33.1),Vector3(18.4,9.9,34.2),Vector3(8.,9.9,34.2),Vector3(5.6,9.9,33.7),Vector3(3.5,9.75,33.8),Vector3(2.0,8.1,32.85),Vector3(1.4,7.1,32.5),Vector3(1.4,3.85,31.3),Vector3(.86,3.62,31.1)]
const HEDGE := ["365a30","4a6f38","5f8541","2c4a28","6f9148"]
const KUDZU := ["4f8a35","6aa544","3f7330","84bb55","5b9a3c"]
const BROWN := "6e3f33"
## 방 안에 들어가면 숨기는 집 모형. 방 모형(akiya)이 그 자리에 선다.
var shell: Array[Node3D] = []

func place(s: float,t: float) -> Vector2:
	return HOME_AT+S*s+T*t

func high(s: float,t: float,y: float) -> Vector3:
	var p := place(s,t)
	return Vector3(p.x,y,-p.y)

func line_level(s: float) -> float:
	var i := 0
	while i<RUN.size()-2 and s>RUN[i+1]:
		i += 1
	return lerpf(LEVELS[i],LEVELS[i+1],clampf((s-RUN[i])/(RUN[i+1]-RUN[i]),0.,1.))

func yard_level(s: float) -> float:
	return YARD+clampf((s-17.)/11.,0.,1.)

func along(p: Vector2) -> Vector2:
	return Vector2((p-HOME_AT).dot(S),(p-HOME_AT).dot(T))

func build_house(village: Node3D,height: Callable) -> void:
	start(village,height,"HouseGear",218)
	lane()
	stone_wall()
	white_rail()
	slope()
	garden()
	steps()
	old_yard()
	close("EmptyWall_")
	var before := get_child_count()
	house()
	close("EmptyShell_")
	for i in range(before,get_child_count()):
		shell.append(get_child(i))
	wall = Transform3D.IDENTITY
	hedge()
	kudzu()
	weeds()
	aging(height)
	finish_cards("EmptyLeaves",60.)
	finish_masses("EmptyGreen")
	finish_sprigs("EmptySprigs")
	finish_tubes(tubes,12)
	gear.finish()
	close("EmptySmall_")

# --- 길과 석축 ----------------------------------------------------------------

func lane() -> void:
	var level := func(p: Vector2) -> float: return line_level(along(p).x)
	var sea := SEA.map(func(q: Vector2) -> Vector2: return place(q.x,q.y))
	var hill := SEA.map(func(q: Vector2) -> Vector2: return place(q.x,-.12))
	sheet(floor_cells(hill,sea,level),floor_skin(Color(1.22,1.17,1.16),"p_asphalt_fine",1.5),"EmptyLane")
	# 옛 길과의 이음매
	for s: float in [1.38,28.42]:
		span(high(s,-3.5,line_level(s)+.002),high(s,-.2,line_level(s)+.002),.05,.012,"s#5d5a55")
	# 석축 밑에 고인 낙엽과 흙
	for i in 150:
		var s := dice.randf_range(3.,27.)
		var t := -.22-absf(dice.randfn())*.16
		if i%4==0:
			t = dice.randf_range(-1.6,-.3)
		card(high(s,t,line_level(s)+.012),Vector3(.045,.004,.03)*dice.randf_range(.7,1.3),["c6a94a","a88b3c","8b6b34","d4bd62"][i%4],Basis(Vector3.UP,dice.randf()*TAU)*Basis(Vector3.RIGHT,dice.randf_range(-.2,.2)))

func stone_wall() -> void:
	var line := []
	var low := []
	var top := []
	for s: float in [28.1,24.,20.,16.,12.,8.,4.,1.45]:
		line.append(place(s,0.))
		low.append(line_level(s)-.25)
		top.append(yard_level(s)-.02)
	line.append(place(1.42,2.4))
	low.append(29.9)
	top.append(YARD-.02)
	var face := CarvedWall.new(line,low,top,-1.,.22,218,.34)
	face.sunned = .08
	face.drip = .55
	mortared(face,["96958f","8b8c89","a5a298","7f8283","95928a","a8a49a","767a7b","a39882","88847c","8f918e"],Color(.60,.605,.59))
	face.fill(.38,[7],.026,.026)
	face_up(face,"EmptyStones")
	# 윗줄에 바른 시멘트와 그 뒤의 흙
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var n := Vector2((c-a).y,-(c-a).x).normalized()
		var parts := maxi(1,roundi(a.distance_to(c)/1.1))
		for k in parts:
			var p := a.lerp(c,float(k)/parts)-n*.10
			var q := a.lerp(c,float(k+1)/parts)-n*.10
			var y0 := lerpf(top[i],top[i+1],float(k)/parts)+.012*sin(k*2.1+i)
			var y1 := lerpf(top[i],top[i+1],float(k+1)/parts)+.012*sin((k+1)*2.1+i)
			span(Vector3(p.x,y0-.05,-p.y),Vector3(q.x,y1-.05,-q.y),.22,.13,["s#8d887a","s#969080","s#858072"][k%3])
	# 흰 배수관
	for i in 11:
		var s := 2.9+i*2.35
		for y: float in [.45,1.15]:
			if y>1. and i%2:
				continue
			var from := high(s+y*.4,.12,line_level(s)+y+.05*sin(i*1.7))
			gear.pipe([from,from-Vector3(T.x,0,-T.y)*(.30-.09*y)],.026,"d8d6cc",false)
	# 물받이로 세워 둔 흰 대롱
	gear.pipe([high(6.2,-.10,31.0),high(6.0,-.36,28.35)],.024,"d5cfb4",false)

func white_rail() -> void:
	const PALE := "dfe2df"
	for part: Array in [[SEA[2]+Vector2(-1.4,-.72),SEA[2],Vector2(12.3,-1.75)],[Vector2(13.75,-1.75),SEA[4],SEA[5]]]:
		var posts := []
		for i in part.size()-1:
			var a: Vector2 = part[i]+Vector2(0,.09)
			var c: Vector2 = part[i+1]+Vector2(0,.09)
			var n := maxi(1,roundi(a.distance_to(c)/1.95))
			for k in n+(1 if i==part.size()-2 else 0):
				posts.append(a.lerp(c,float(k)/n))
		for i in posts.size():
			var p: Vector2 = posts[i]
			var y := line_level(p.x)
			gear.pipe([high(p.x,p.y,y-.12),high(p.x,p.y,y+.86)],.030,PALE,false)
			piece(high(p.x,p.y,y+.02),Vector3(.16,.06,.16),"s#9d9a90",Basis(Vector3.UP,atan2(T.x,-T.y)))
			if i:
				var q: Vector2 = posts[i-1]
				for rail: Array in [[.88,.030],[.60,.020],[.32,.020]]:
					gear.pipe([high(q.x,q.y,line_level(q.x)+rail[0]),high(p.x,p.y,y+rail[0])],rail[1],PALE,false)
		# 턱
		for i in posts.size()-1:
			var a: Vector2 = posts[i]
			var c: Vector2 = posts[i+1]
			span(high(a.x,a.y-.06,line_level(a.x)-.10),high(c.x,c.y-.06,line_level(c.x)-.10),.20,.24,["s#8b877b","s#949083"][i%2])

# --- 바다 쪽 비탈과 텃밭 ---------------------------------------------------------

func soil(gain: Color,size := 1.6) -> StandardMaterial3D:
	return floor_skin(gain,"p_soil_weedy",size)

## s와 t의 격자로 나눈 땅. level 은 s, t 를 받는다.
func earth(s0: float,s1: float,t0: float,t1: float,level: Callable,mat: Material,title: String,step := .5) -> void:
	var blot := FastNoiseLite.new()
	blot.seed = 218
	blot.frequency = .6
	var cells := []
	var m := maxi(1,roundi((s1-s0)/step))
	var n := maxi(1,roundi((t1-t0)/step))
	for i in m:
		for j in n:
			var points := []
			var uvs := []
			var tones := []
			for q: Vector2 in [Vector2(i,j),Vector2(i,j+1),Vector2(i+1,j+1),Vector2(i+1,j)]:
				var s := lerpf(s0,s1,q.x/m)
				var t := lerpf(t0,t1,q.y/n)
				points.append(high(s,t,level.call(s,t)))
				uvs.append(Vector2(s,t))
				var d := clampf(.12+.30*blot.get_noise_2d(s,t)+.14*blot.get_noise_2d(s*5.,t*5.),0.,.5)
				tones.append(Color(1.-d,1.-d,1.-d*.95))
			cells.append([points,uvs,tones])
	sheet(cells,mat,title)

func bank_level(s: float,t: float) -> float:
	var foot := 27.10+.75*smoothstep(25.,28.4,s)
	var edge: float = -1.75-1.8*clampf(maxf((4.6-s)/3.2,(s-25.4)/3.0),0.,1.)
	var f := clampf((edge+.04-t)/maxf(edge+3.75,.12),0.,1.)
	return lerpf(line_level(s)-.05,foot,f)+.06*sin(s*2.3)*sin(f*PI)

func slope() -> void:
	earth(1.4,STAIR.x,-4.1,-1.70,func(s: float,t: float) -> float: return bank_level(s,maxf(t,-3.75))-(.25 if t<-3.8 else 0.),soil(Color(1.04,1.08,1.10)),"EmptyBankEast",.35)
	earth(STAIR.y,28.4,-3.95,-1.70,func(s: float,t: float) -> float: return bank_level(s,t),soil(Color(1.04,1.08,1.10)),"EmptyBankWest",.35)

func bed_level(k: int,s: float,t: float) -> float:
	var row: Array = BEDS[k]
	var y: float = row[2]
	# 밭둑은 평평하고, 밭에는 길을 따라 이랑이 나 있다
	var tilled := smoothstep(14.1,14.5,s)*(1.-smoothstep(25.2,25.6,s))*smoothstep(row[0]+.12,row[0]+.35,t)*(1.-smoothstep(row[1]-1.15,row[1]-.95,t))
	return y+tilled*(.02+[.05,.05,.11][k]*cos((t-row[0])*TAU/.72+PI))+.012*sin(s*3.1+t*4.)

func garden() -> void:
	var tones := [Color(.98,1.02,.98),Color(.92,.95,.90),Color(.86,.80,.74)]
	for k in 3:
		var row: Array = BEDS[k]
		earth(STAIR.y,25.95,row[0],row[1],func(s: float,t: float) -> float: return bed_level(k,s,t),soil(tones[k],1.3),"EmptyBed%d"%k,.12 if k==2 else .18)
		# 층을 받치는 낮은 돌담
		var foot: float = BEDS[k+1][2] if k<2 else 24.7
		var line := [place(26.0,row[0]+.02),place(20.,row[0]-.03),place(STAIR.y+.02,row[0]+.02)]
		var face := CarvedWall.new(line,[foot-.15,foot-.15,foot-.15],[row[2]+.05,row[2]+.03,row[2]+.05],-1.,.12,320+k,.4)
		mortared(face,["8f8672","a1967e","7d7767","9b8b6c","867f70"])
		face.mud = Color(.30,.26,.19)
		face.fill(.30,[],.014,.05)
		face_up(face,"EmptyLedge%d"%k)
		if k<2:
			earth(STAIR.y,26.0,BEDS[k+1][1]-.05,row[0]+.05,func(_s: float,_t: float) -> float: return foot-.02,soil(tones[k]),"EmptyGutter%d"%k)
	# 서쪽 끝에서 둘레의 땅과 잇는 흙
	earth(25.85,26.5,-12.3,-3.6,func(s: float,t: float) -> float:
		var f := clampf((s-25.85)/.65,0.,1.)
		var inner: float = BEDS[0][2] if t>-6.75 else (BEDS[1][2] if t>-9.55 else BEDS[2][2])
		return lerpf(inner-.02,lerpf(25.6,28.0,smoothstep(-12.,-3.6,t)),f),soil(Color(0.93,1.00,0.97)),"EmptyBedSide")
	# 맨 아래 밭: 덮다 만 비닐, 말뚝과 끈, 남은 두루마리
	var film := StandardMaterial3D.new()
	film.albedo_color = Color(.90,.93,.93,.55)
	film.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	film.roughness = .25
	film.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rows := [-11.84,-11.12]
	for r in 2:
		var t0: float = rows[r]
		var reach := 24.6 if r==0 else 19.3
		var cells := []
		var n := roundi((reach-14.8)/.18)
		for i in n:
			for j in 10:
				var points := []
				for q: Vector2i in [Vector2i(i,j),Vector2i(i,j+1),Vector2i(i+1,j+1),Vector2i(i+1,j)]:
					var s := 14.8+q.x*.18
					var a := PI*q.y/10.
					# 활대 사이에서 비닐이 처진다
					var sag := .030*pow(absf(sin(s*PI/.9)),1.5)*sin(a)
					var end := minf(1.,.12+2.4*minf(s-14.8,1.)) if s<15.8 else 1.
					points.append(high(s+.012*sin(q.y*5.+s*9.),t0-cos(a)*.27,25.96+(sin(a)*.34-sag)*end+.006*sin(q.y*9.+q.x*2.7)))
				cells.append([points,points.map(func(p: Vector3) -> Vector2: return Vector2(p.x,p.z))])
		sheet(cells,film,"EmptyFilm%d"%r)
	for r in 2:
		for i in 12:
			var s := 14.85+i*.9
			if s>24.7:
				break
			var bow := []
			for j in 9:
				var a := PI*j/8.
				bow.append(high(s,rows[r]-cos(a)*.265,25.94+sin(a)*.335))
			gear.pipe(bow,.0055,"6f7a55",false)
	# 비닐을 누른 흙과 돌
	for i in 60:
		var r := i%2
		var s := dice.randf_range(14.9,24.4 if r==0 else 19.2)
		var side := -.29 if dice.randf()<.5 else .29
		piece(high(s,rows[r]+side,25.96),Vector3(.12,.05,.08)*dice.randf_range(.6,1.5),["5a4a36","6b5a43","4c3f2f"][i%3],Basis(Vector3.UP,dice.randf()*TAU)*Basis(Vector3.RIGHT,dice.randf_range(-.4,.4)))
	# 남은 비닐 두루마리와 풀려 나온 자락
	gear.pipe([high(19.55,-11.55,26.03),high(19.62,-10.65,26.03)],.085,"dfe5e4",false)
	gear.pipe([high(19.54,-11.70,26.03),high(19.63,-10.50,26.03)],.022,"a08a62",false)
	# 새싹과 파, 양배추
	for i in 26:
		var s := 19.9+i*.19
		if s>24.8:
			break
		var at_of := high(s,-11.12+.02*sin(i*2.),26.03)
		for m in 6:
			var turn := Basis(Vector3.UP,m*1.05+i)*Basis(Vector3.RIGHT,.55)
			card(at_of+turn.y*.07,Vector3(.055,.13,.004),["7fb04c","95c25a","6a9b40"][(i+m)%3],turn)
	for i in 34:
		var at_of := high(14.8+i*.29,-10.42,26.0)
		for m in 5:
			var turn := Basis(Vector3.UP,m*1.3+i*.7)*Basis(Vector3.RIGHT,.08+.05*m)
			card(at_of+turn.y*.20,Vector3(.016,.42,.012),["4f8a5a","5f9a62","3f7850"][m%3],turn)
	# 콩 넝쿨을 올리던 묵은 장대
	for i in 5:
		var s := 15.2+i*.62
		var top_at := high(s,-8.25,28.15)
		for t: float in [-8.6,-7.9]:
			gear.pipe([high(s+.03*sin(i*3.+t),t,26.45),top_at],.012,"9a8256",false)
	gear.pipe([high(14.9,-8.25,28.12),high(18.0,-8.25,28.10)],.013,"9a8256",false)
	for i in 130:
		var s := dice.randf_range(15.,17.9)
		var h := dice.randf()
		var side := (1.-h)*(.35 if i%2 else -.35)
		sprig(high(s,-8.25+side,26.6+1.5*h),Vector3(T.x*signf(side+.01),.5,-T.y*signf(side+.01)),dice.randf()*TAU,dice.randf_range(.25,.45),leafy(["8a8a45","6d8a3c","a59a55"]))
	# 물통과 물뿌리개, 엎어 둔 양동이
	gear.pipe([high(14.15,-10.25,25.9),high(14.15,-10.25,26.72)],.29,"3f6f9c",false,20)
	gear.pipe([high(14.15,-10.25,26.55),high(14.15,-10.25,26.60)],.302,"375f86",false,20)
	gear.pipe([high(14.75,-10.05,25.9),high(14.75,-10.05,26.12)],.12,"a9aca6",false,16)

func steps() -> void:
	var mid := (STAIR.x+STAIR.y)*.5
	var turn := Basis(Vector3(S.x,0,-S.y),Vector3.UP,Vector3(S.x,0,-S.y).cross(Vector3.UP))
	for f: Array in FLIGHTS:
		var deep: float = (f[0]-f[1])/f[4]
		var each: float = (f[2]-f[3])/f[4]
		# 위 바닥과 첫 단 사이의 턱
		piece(high(mid,f[0]+.07,f[2]-.24),Vector3(1.26,.44,.18),"s#a19c8e",turn)
		for i: int in f[4]:
			var t: float = f[0]-(i+.5)*deep
			var y: float = f[2]-(i+1)*each
			piece(high(mid+.006*sin(i*2.7),t-.01,y-.16),Vector3(1.20,.32,deep+.05),["s#a19c8e","s#979285","s#aaa596"][i%3],turn*Basis(Vector3.UP,.008*sin(i*1.9)))
			# 닳은 앞턱
			piece(high(mid,t-deep*.5+.01,y-.012),Vector3(1.19,.03,.03),"s#b9b4a5",turn)
	# 계단 사이의 길. 위쪽에는 골함석을 깔았다.
	for k in 3:
		var from: float = FLIGHTS[k][1]
		var to: float = FLIGHTS[k+1][0] if k<2 else -12.25
		earth(STAIR.x-.35,STAIR.y+.05,to-.05,from+.05,func(s: float,t: float) -> float: return BEDS[k][2]-.004+.012*sin(s*7.+t*5.),soil(Color(1.19,1.18,1.10)),"EmptyPath%d"%k,.25)
	# 계단 옆의 흙. 동쪽은 칡밭 높이로 잇는다.
	earth(11.9,STAIR.x+.04,-12.3,-1.75,func(s: float,t: float) -> float:
		var inner := 28.50
		for f: Array in FLIGHTS:
			if t<f[0]:
				inner = lerpf(f[2],f[3],clampf((f[0]-t)/(f[0]-f[1]),0.,1.))
		var outer := lerpf(27.0,26.4,clampf((-3.7-t)/3.,0.,1.)) if t<-3.7 else bank_level(s,t)
		return lerpf(outer-.12,inner-.03,clampf((s-11.9)/.45,0.,1.)),soil(Color(1.11,1.12,1.03)),"EmptyStairSide",.22)
	var tin := SurfaceTool.new()
	tin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lie := Basis(turn.x,-turn.z,Vector3.UP) if turn.z.dot(Vector3(T.x,0,-T.y))>0. else Basis(turn.x,turn.z,Vector3.DOWN)
	lie = Basis(turn.x,Vector3(-T.x,0,T.y),turn.x.cross(Vector3(-T.x,0,T.y)))
	if lie.z.y>0.:
		lie = Basis(-lie.x,lie.y,-lie.z)
	for q: Array in [[13.0,-4.22,27.215,2.0],[13.04,-7.24,26.565,1.86]]:
		tin_sheet(tin,high(q[0],q[1],q[2]),lie,.80,q[3],Color("9aa0a0"))
	tin_up(tin,"EmptyTinPath")
	# 붉게 칠한 갈색 손잡이
	for f: Array in [FLIGHTS[0]]:
		var a := high(12.44,f[0]+.05,f[2]+.82)
		var c := high(12.44,f[1]-.15,f[3]+.82)
		gear.pipe([high(12.44,f[0]+.05,f[2]-.05),a,c,high(12.44,f[1]-.15,f[3]-.05)],.024,BROWN,false)
		gear.pipe([a+Vector3.DOWN*.40,c+Vector3.DOWN*.40],.018,BROWN,false)
		var m := a.lerp(c,.5)
		gear.pipe([m,m+Vector3.DOWN*.92],.020,BROWN,false)
	# 벽돌로 쌓은 네모난 화덕
	var hearth := high(11.35,-4.7,27.02)
	for r in 4:
		for side in 4:
			var out := turn*Basis(Vector3.UP,side*PI*.5)
			for k in 3:
				var off := (k-1)*.215+(.05 if r%2 else -.05)
				piece(hearth+out*Vector3(off,.04+r*.066,.30),Vector3(.205,.058,.10),["8a6250","96705c","7c594a","a07f6c"][(r*3+k+side)%4],out)
	piece(hearth+Vector3.UP*.05,Vector3(.52,.06,.52),"1b1714",turn)
	for i in 7:
		gear.pipe([hearth+turn*Vector3(-.2+.06*i,.10,-.2),hearth+turn*Vector3(.18-.05*i,.17,.22)],.012,"3a2d22",false)
	# 길가에 쌓아 둔 널조각과 돌
	for i in 16:
		var q := high(11.75+.3*sin(i*2.1),-2.3-.16*i,bank_level(11.8,-2.3-.16*i)+.05)
		piece(q,Vector3(.10+.25*absf(sin(i*1.3)),.03+.05*(i%2),.12),["a59a83","8f8676","b5aa92"][i%3],Basis(Vector3.UP,i*1.1)*Basis(Vector3.RIGHT,.25*sin(i*3.)))

# --- 석축 위의 마당 -------------------------------------------------------------

func old_yard() -> void:
	var ground := func(s: float,t: float) -> float:
		# 집 밑은 부엌 흙바닥을 뚫고 올라오지 않게 고르고 낮춘다.
		var inside := minf(minf(s-6.,16.-s),t-3.6)
		var bump := .035*sin(s*1.7)*sin(t*1.9)*smoothstep(0.,.8,absf(t-2.4)-.7)*(1.-smoothstep(-.9,-.3,inside))
		return yard_level(s)-.02+bump-.16*smoothstep(-.1,.35,inside)
	earth(1.4,29.5,.16,9.95,ground,soil(Color(1.04,1.12,1.07),2.1),"EmptyYard",.45)
	# 돌계단 중간에서 마당으로 건너는 디딤판
	var turn := Basis(Vector3(S.x,0,-S.y),Vector3.UP,Vector3(S.x,0,-S.y).cross(Vector3.UP))
	piece(high(1.08,2.96,YARD-.76),Vector3(.86,1.5,1.32),"s#a19c8e",turn)
	# 돌계단에서 들어오는 자리의 디딤돌과 툇마루 앞 댓돌
	for q: Array in [[1.75,2.86,.62,.44],[2.6,2.72,.50,.40],[3.4,2.45,.55,.42],[4.25,2.3,.48,.40],[5.1,2.2,.56,.42],[6.0,2.35,.50,.40],[6.9,2.55,.54,.44],[9.7,2.6,.50,.38],[10.8,2.7,.52,.42],[11.9,2.75,.48,.40],[13.,2.85,.55,.42],[14.0,3.0,.5,.42]]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		field_slab(high(q[0],q[1],YARD-.03),q[2],q[3])
	# 뒤를 받친 돌담. 윗길 밑이라 늘 젖어 있다.
	var line := BACK.map(func(q: Vector3) -> Vector2: return place(q.x,q.y))
	var low := BACK.map(func(q: Vector3) -> float: return yard_level(q.x)-.25)
	var face := CarvedWall.new(line,low,BACK.map(func(q: Vector3) -> float: return q.z),-1.,.16,412,.55)
	mortared(face,["7e7a6c","8c8674","6f6c61","978d76","7a745f"])
	face.mud = Color(.36,.35,.28)
	face.drip = .7
	face.fill(.46,[],.018,.055)
	face_up(face,"EmptyBackStones")
	for i in BACK.size()-1:
		var a: Vector3 = BACK[i]
		var c: Vector3 = BACK[i+1]
		var out := Vector2(0,.75) if i<5 else Vector2(-.3,.25)
		var cell := [high(a.x,a.y,a.z-.02),high(c.x,c.y,c.z-.02),high(c.x+out.x,c.y+out.y,c.z+.05),high(a.x+out.x,a.y+out.y,a.z+.05)]
		sheet([[cell,cell.map(func(p: Vector3) -> Vector2: return Vector2(p.x,p.z)),[Color(.8,.8,.75),Color(.8,.8,.75),Color.WHITE,Color.WHITE]]],soil(Color(0.90,1.00,0.93)),"EmptyBackTop")
	# 집 서쪽: 무너진 닭장과 빨래 기둥, 엎어진 화분
	frame(high(19.6,8.2,yard_level(19.6)),-Vector3(S.x,0,-S.y))
	for q: Array in [[0.,0.,1.5],[1.9,0.,1.35],[0.,1.1,1.15],[1.9,1.1,1.5]]:
		bar(Vector3(q[0],-.1,q[1]),Vector3(q[0]+.06,q[2],q[1]+.05),.06,"w#7b6a54")
	piece(wall*Vector3(1.0,1.42,.5),Vector3(2.3,.03,1.5),"n#8a5a42",wall.basis*Basis(Vector3.RIGHT,.16)*Basis(Vector3.BACK,.05))
	for k in 7:
		bar(Vector3(.05+k*.3,.02,1.12),Vector3(.05+k*.3+.02*sin(k*2.),1.2,1.13),.022,"8d7c62")
	wall = Transform3D.IDENTITY
	for s: float in [17.6,20.6]:
		gear.pipe([high(s,2.2,yard_level(s)-.1),high(s,2.2,yard_level(s)+1.75)],.028,"8d9490",false)
		gear.pipe([high(s,2.0,yard_level(s)+1.68),high(s,2.4,yard_level(s)+1.68)],.016,"8d9490",false)
	gear.pipe([high(17.2,2.2,32.42),high(21.0,2.2,32.70)],.017,"b5a873",false)
	for i in 6:
		var p := high(5.2+.36*i,3.95+.12*sin(i*2.),YARD+.09)
		var tip := Basis(Vector3.RIGHT,1.4) if i in [1,4] else Basis.IDENTITY
		gear.pipe([p-tip.y*.09,p+tip.y*.10],.10+.02*(i%2),["9a5a40","8a4c36","6f6a62"][i%3],false,14)

# 바닥에 묻힌 납작한 돌
func field_slab(at_of: Vector3,wide: float,deep: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	field_stone(tool,at_of,Vector3(wide*.5,.055,deep*.5),["8b8a84","979389","7f7f7c"][dice.randi()%3])
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "EmptySlab"
	node.mesh = tool.commit()
	var skin := gen("p_stone_grain",1.3,true)
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	node.material_override = skin
	add_child(node)

# 공을 찌그러뜨려 면마다 깎은 막돌
func field_stone(tool: SurfaceTool,at_of: Vector3,half: Vector3,tint: String) -> void:
	var tone := Color(tint)
	var cuts := []
	for i in 7:
		cuts.append([Vector3(dice.randfn(),dice.randfn()*.5,dice.randfn()).normalized(),dice.randf_range(.62,.92)])
	var turn := Basis(Vector3.UP,dice.randf()*TAU)
	var point := func(i: int,j: int) -> Array:
		var a := TAU*i/14.
		var h := PI*j/8.
		var p := Vector3(cos(a)*sin(h),cos(h),sin(a)*sin(h))
		for c: Array in cuts:
			var over: float = p.dot(c[0])-c[1]
			if over>0.:
				p -= c[0]*over
		p.y = minf(p.y,.72)
		return [at_of+turn*(p*half),tone*clampf(.8+.3*p.y,.5,1.05),Vector2(p.x*half.x,p.z*half.z)]
	for i in 14:
		for j in 8:
			for q: Vector2i in [Vector2i(0,0),Vector2i(1,1),Vector2i(1,0),Vector2i(0,0),Vector2i(0,1),Vector2i(1,1)]:
				var v: Array = point.call(i+q.x,j+q.y)
				tool.set_color(v[1])
				tool.set_uv(v[2])
				tool.add_vertex(v[0])

# --- 빈집 바깥 모습 --------------------------------------------------------------
# x는 방(tools/rooms/akiya.py)의 x를 뒤집은 10-x, z는 밖으로 나오는 쪽이다. 높이는 마당에서 잰다.

func r(x: float,y: float,z: float,w: float,h: float,d: float,tint: String) -> void:
	b(10.-x,y,-z,w,h,d,tint)

func boards(x0: float,x1: float,y0: float,y1: float,z: float,tints: Array) -> void:
	var n := maxi(1,roundi((y1-y0)/.19))
	for k in n:
		var y := lerpf(y0,y1,(k+.5)/n)
		piece(wall*Vector3((x0+x1)*.5,y,z+.012),Vector3(x1-x0,(y1-y0)/n+.02,.014),tints[k%tints.size()],wall.basis*Basis(Vector3.RIGHT,-.05))
	for x: float in [x0,(x0+x1)*.5,x1]:
		b(x,(y0+y1)*.5,z+.035,.03,y1-y0,.02,tints[0])

func house() -> void:
	const L := 10.
	const D := 5.5
	const RIDGE := 4.02
	const FALL := .46
	const OUT := .95
	const WOOD := "w#6d5c48"
	const GREY := ["w#8b8274","w#7d7466","w#948a7a"]
	frame(high(16.,3.6,YARD),-Vector3(S.x,0,-S.y))
	var front := wall
	var clay := bright("p_juraku",1.6,Color(.80,.84,.88))
	# 방 안이 들여다보이는 자리: 다다미와 뒷벽, 장지문
	r(3.25,.25,2.7,6.5,.38,3.6,"w#8a7a50")
	r(3.2,1.55,4.6,6.6,2.6,.06,"5f5849")
	for x: float in [2.25,3.05]:
		r(x,1.34,4.54,.86,1.76,.03,"b9ad8f")
	r(3.68,1.6,2.7,.10,2.5,3.6,"5d5545")
	r(3.25,2.86,2.7,6.5,.05,3.7,"4b4030")
	# 툇마루 널과 밑의 동자기둥
	for k in 8:
		r(3.25,.41,.06+k*.115,6.5,.03,.108,GREY[k%3])
	r(3.25,.32,.02,6.5,.13,.04,"w#6a5d4c")
	for x: float in [.05,1.4,2.75,4.1,5.4,6.45]:
		r(x,.16,.06,.09,.36,.09,WOOD)
		r(x,.0,.06,.24,.10,.24,"s#8a877e")
	r(3.25,.18,.55,6.4,.34,.05,"241f1a")
	r(1.8,.10,-.42,.86,.22,.40,"s#8f8d85")
	# 기둥과 가로대, 문 위의 흙벽
	for x: float in [.03,2.73,4.56,6.47,9.95]:
		r(x,1.28,.05,.11,2.56,.11,WOOD)
	r(5.,2.24,.05,10.,.10,.10,"w#5b4c3c")
	r(3.25,.48,.03,6.5,.05,.08,WOOD)
	panel(0,L,2.28,2.78,-.02,clay,"EmptyLintelWall")
	# 닫힌 덧문 여섯 짝과 하나만 밀린 자리
	for q: Array in [[.05,.88],[2.78,.90],[3.68,.90],[5.50,.92]]:
		var x0: float = 10.-q[0]-q[1]
		for k in 5:
			b(x0+(k+.5)*q[1]/5.,1.36,-.04+.004*(k%2),q[1]/5.-.006,1.70,.016,GREY[(k+int(q[0]*3.))%3])
		for y: float in [.56,1.0,1.45,1.9,2.17]:
			b(x0+q[1]*.5,y,-.02,q[1],.045,.022,"w#6f6557")
	# 떨어져 툇마루에 비스듬히 기댄 덧문
	var lean := front*Transform3D(Basis(Vector3.UP,.12)*Basis(Vector3.RIGHT,-.62)*Basis(Vector3.BACK,.10),Vector3(6.75,.78,.52))
	for k in 5:
		piece(lean*Vector3(-.36+k*.18,0,0),Vector3(.172,1.74,.016),GREY[k%3],lean.basis)
	for y: float in [-.82,-.4,.05,.5,.82]:
		piece(lean*Vector3(0,y,.018),Vector3(.90,.045,.022),"w#6a6052",lean.basis)
	# 살만 남은 장지문
	for x0: float in [.95,2.05]:
		for k in 4:
			r(x0+k*.21,1.36,.92,.014,1.72,.02,"6b563e")
		for k in 6:
			r(x0+.31,.62+k*.30,.92,.64,.012,.02,"6b563e")
		r(x0+.31,1.0,.93,.62,.55,.004,"c9bd9c")
	# 부엌: 널벽과 유리 끼운 문
	boards(0.,.84,.12,2.24,-.03,GREY)
	boards(1.70,3.43,.12,2.24,-.03,GREY)
	r(8.23,.05,.02,3.5,.14,.16,"s#8d8a80")
	r(8.73,1.16,.06,.86,2.12,.03,"4d4234")
	for x: float in [8.30,9.16]:
		r(x,1.18,.02,.07,2.14,.12,WOOD)
	for x: float in [8.36,8.73,9.10]:
		r(x,1.16,.03,.05,2.06,.035,"w#75654f")
	for y: float in [.16,.92,1.36,1.82,2.18]:
		r(8.73,y,.03,.80,.05,.035,"w#75654f")
	for x: float in [8.545,8.915]:
		for y: float in [1.14,1.59,2.0]:
			r(x,y,.045,.33,.40,.006,"6d7b78")
		r(x,.54,.045,.33,.72,.012,"w#7d6c55")
	# 양옆과 뒤
	for side in 3:
		match side:
			0: frame(front*Vector3(L,0,0),-front.basis.z)
			1: frame(front*Vector3(0,0,-D),front.basis.z)
			2: frame(front*Vector3(L,0,-D),-front.basis.x)
		var wide := D if side<2 else L
		panel(0,wide,-.2,2.80,.0,clay,"EmptySide%d"%side)
		if side<2:
			var peak := RIDGE-.10
			gable_face(0,wide,2.78,2.80,peak,0.,clay,"EmptyGable%d"%side)
			b(wide*.5,3.22,.03,.62,.46,.05,"3c342a")
			for k in 6:
				b(wide*.5,3.04+k*.075,.06,.60,.02,.05,"w#6b5d4a")
			bar(Vector3(-.1,2.72,.05),Vector3(wide+.1,2.72,.05),.13,WOOD)
		boards(0.,wide,-.05,1.15,.0,GREY)
		for k in roundi(wide/1.82)+1:
			b(minf(k*1.82,wide),1.35,.02,.11,2.80,.08,WOOD)
	# 서쪽 벽의 개수대 창과 연기 구멍
	frame(front*Vector3(0,0,-D),front.basis.z)
	sash(2.1,1.60,.03,1.60,.72,"6a5c49",4,"7b8480")
	frame(front*Vector3(L,0,-D),-front.basis.x)
	sash(8.0,1.7,.03,1.2,.8,"6a5c49",2,"6f7672")
	wall = front
	roof(L,D,RIDGE,FALL,OUT)

func roof(long_side: float,deep: float,peak: float,fall: float,out: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slope_of := Vector2(1.,fall).length()
	var mid := -deep*.5
	var reach := deep*.5+out
	var shade := Color(.34,.335,.33)
	# 서쪽 끝 한 귀퉁이는 기와가 흘러내려 바탕 널이 드러났다
	var gone := PackedVector2Array([Vector2(-1,-1),Vector2(long_side+2.,-1),Vector2(long_side+2.,5.),Vector2(2.7,5.),Vector2(2.7,reach*slope_of-.72),Vector2(1.85,reach*slope_of-.95),Vector2(1.6,reach*slope_of-.45),Vector2(1.06,reach*slope_of-.45),Vector2(1.06,5.),Vector2(-1,5.)])
	pantiles(tool,wall*Vector3(long_side+.6,peak,mid),-wall.basis.x,wall.basis*Vector3(0,-fall,1.).normalized(),long_side+1.2,reach*slope_of,8,gone,shade,.7)
	pantiles(tool,wall*Vector3(-.6,peak,mid),wall.basis.x,wall.basis*Vector3(0,-fall,-1.).normalized(),long_side+1.2,(deep*.5+.7)*slope_of,4,PackedVector2Array(),shade,.7)
	tiled(tool,"EmptyTiles",.8)
	var turn := wall.basis*Basis(Vector3.RIGHT,atan(fall))
	piece(wall*Vector3(long_side*.5,peak-fall*reach*.5-.06,mid+reach*.5),Vector3(long_side+1.1,.04,reach*slope_of-.03),"w#5f5140",turn)
	var back := deep*.5+.7
	piece(wall*Vector3(long_side*.5,peak-fall*back*.5-.06,mid-back*.5),Vector3(long_side+1.1,.04,back*slope_of-.03),"w#5f5140",wall.basis*Basis(Vector3.RIGHT,-atan(fall)))
	# 처마 밑 서까래와 처마 끝
	for k in 25:
		var x := -.45+k*(long_side+.9)/24.
		bar(Vector3(x,peak-fall*(deep*.5-.4)-.12,mid+deep*.5-.4),Vector3(x,peak-fall*(reach-.06)-.12,mid+reach-.06),.055,"w#6a5a47")
	b(long_side*.5,peak-fall*reach-.04,mid+reach,long_side+1.15,.07,.03,"w#74685a")
	for side: float in [-.58,long_side+.58]:
		piece(wall*Vector3(side,peak-fall*reach*.5-.06,mid+reach*.5),Vector3(.04,.17,reach*slope_of),"w#6b5f50",turn)
		piece(wall*Vector3(side,peak-fall*back*.5-.06,mid-back*.5),Vector3(.04,.17,back*slope_of),"w#6b5f50",wall.basis*Basis(Vector3.RIGHT,-atan(fall)))
	# 용마루
	for j in 4:
		b(long_side*.5,peak+.03+j*.05,mid,long_side+1.1,.042,.30-.02*j,["3f3d3b","4a4744","383634"][j%3])
	gear.pipe([wall*Vector3(-.6,peak+.24,mid),wall*Vector3(long_side+.6,peak+.24,mid)],.075,"3d3b39",false)
	for x: float in [-.6,long_side+.6]:
		b(x,peak+.16,mid,.07,.42,.34,"3a3836")
	# 한쪽이 떨어져 늘어진 물받이
	var eave := peak-fall*reach-.10
	pipe_at([Vector3(long_side+.5,eave,mid+reach+.05),Vector3(4.4,eave-.05,mid+reach+.05)],.045,"7b7468")
	pipe_at([Vector3(4.2,eave-.06,mid+reach+.05),Vector3(2.4,eave-.62,mid+reach+.10)],.045,"6e675c")
	pipe_at([Vector3(long_side+.2,eave,mid+reach+.05),Vector3(long_side+.12,eave-.3,.08),Vector3(long_side+.12,.05,.08)],.032,"7b7468")

# --- 풀과 나무 -----------------------------------------------------------------

func hedge() -> void:
	# 사람 키 넘게 웃자란 생울타리. 툇마루에서 비스듬히 내다보는 자리(s 9~11)는 낮게 꺾여 맨 아래 텃밭과 바다가 보인다.
	var s := 2.0
	while s<28.2:
		var dip := 1.-smoothstep(1.2,1.8,absf(s-10.0))
		var tall := lerpf(1.02+.22*sin(s*1.3)+.12*sin(s*3.1),.20,dip)
		var y := yard_level(s)
		if dip>.6:
			# 부러진 가지만 석축 위로 늘어져 있다
			bush(high(s,-.10,y-.16),Vector3(.55,.18,.22),520,HEDGE,.30)
			masses.pop_back()
			s += .72
			continue
		bush(high(s,.52+.10*sin(s*2.2),y+tall*.72),Vector3(.92,tall,.62),lerpf(6200,1500,dip) as int,HEDGE,.36)
		# 길에서 가까이 올려다보므로 어두운 속이 잎 사이로 드러나지 않게 줄인다.
		masses[-1] = masses[-1].scaled_local(Vector3.ONE*lerpf(.62,.85,dip))
		# 길 쪽으로 흘러내린 가지
		if fmod(s*1.37,1.)<.62:
			bush(high(s+.2,-.02,y+.12+.10*sin(s*4.)),Vector3(.55,.30,.30),640,HEDGE,.36)
			masses.pop_back()
		# 위로 솟은 새 가지
		for i in 7:
			if dip>.5:
				break
			var at_of := high(s+dice.randf_range(-.5,.5),.5+dice.randf_range(-.3,.3),y+tall*1.5)
			var grow := Vector3(dice.randfn()*.22,1.,dice.randfn()*.22).normalized()
			var long := dice.randf_range(.3,.85)
			gear.pipe([at_of-grow*.35,at_of+grow*long*.96],.0045,"6d7344",false,5)
			for k in 16:
				var side := Vector3(dice.randfn(),.4,dice.randfn()).normalized()
				sprig(at_of+grow*(long*k/15.-.12)+side*.035,side,dice.randf()*TAU,.36-.010*k,leafy(["7f9f4a","92ad55","6c8f40"]))
		s += .72
	drape(high(26.,-.06,yard_level(26.)),high(17.5,-.06,yard_level(17.5)),Vector3(-T.x,0,T.y),.45,1500,HEDGE)

func kudzu() -> void:
	# 난간 아래를 덮은 칡. 사진에서는 길에서 골짜기까지 한 덩어리다.
	for i in 40:
		var s := 2.9+fmod(i*.618,1.)*8.3
		var t := -3.4-7.8*(i+.5)/40.
		var big := .8+.5*absf(sin(i*2.4))
		var y := 27.0-.10*maxf(-t-7.,0.)
		if s>9.9 and t>-5.8:
			continue
		bush(high(s,t,y+.30*big),Vector3(1.15*big,.62*big,.95*big),1500,KUDZU,1.15)
	for i in 16:
		var s := 14.2+i*.86
		if s>27.6:
			break
		bush(high(s,-3.05,bank_level(s,-3.05)+.12),Vector3(.62,.30+.10*sin(i*1.9),.42),500,KUDZU if i%3 else HEDGE,.85)
	# 텃밭 서쪽을 막은 덤불과 붉게 마른 가지
	for q: Array in [[26.9,-5.2,27.6,1.1],[27.2,-7.4,27.0,1.25],[27.0,-9.6,26.6,1.1],[27.3,-11.6,26.2,1.2],[26.8,-3.7,28.2,.8]]:
		shrub(high(q[0],q[1],q[2]),Vector3(1.0,1.1,1.1)*q[3],3200,["4a7332","5b8a3c","3b5e2b","72a048"],1.05)
	bush(high(26.6,-6.3,28.2),Vector3(.5,.4,.45),360,["9a5236","b0693f","86442f"],.8)
	# 아래 끝: 두 집 사이를 막은 덤불
	for q: Array in [[13.0,-12.9,26.2,1.0],[11.6,-12.6,26.1,1.1],[14.6,-13.0,25.6,.8]]:
		shrub(high(q[0],q[1],q[2]),Vector3(1.0,.85,.7)*q[3],2600,KUDZU,1.05)

func weeds() -> void:
	# 뒤 석축에서 늘어진 덩굴과 집 옆의 덤불
	drape(high(28.,9.80,32.45),high(21.,9.80,33.0),Vector3(-T.x,0,T.y),1.3,2600,GREENS)
	drape(high(7.6,9.80,34.2),high(2.0,9.80,33.3),Vector3(-T.x,0,T.y),1.5,2400,GREENS)
	for q: Array in [[2.6,5.6,.9],[2.9,8.4,1.1],[4.6,9.0,.9],[17.4,9.0,.9],[23.8,8.6,1.2],[26.4,7.2,1.1],[28.2,5.0,1.0],[25.2,3.0,.8],[28.3,2.6,.9]]:
		shrub(high(q[0],q[1],yard_level(q[0])+.55*q[2]),Vector3(.95,.80,.85)*q[2],2000,GREENS,1.)
	# 처마까지 오른 담쟁이
	for i in 760:
		var h := dice.randf()
		sprig(high(5.92-.05*dice.randf(),4.6+dice.randfn()*.55*(1.1-h),YARD+.05+2.5*h),Vector3(-S.x,.25,S.y)*1.,dice.randf()*TAU,dice.randf_range(.34,.62),leafy(["4c7a34","629545","3d662c"]))
	# 석축 밑과 계단 틈의 잡초
	for i in 90:
		var s := dice.randf_range(3.,27.5)
		var y := line_level(s)
		var tall := dice.randf_range(.06,.18)
		for m in 7:
			var turn := Basis(Vector3.UP,dice.randf()*TAU)*Basis(Vector3.RIGHT,dice.randf_range(.1,.85))
			card(high(s,-.2+dice.randfn()*.02,y)+turn.y*tall*.45,Vector3(.009,tall,.003),GREENS[(i+m)%4],turn)

func aging(height: Callable) -> void:
	var marks := HareMarks.new(218)
	marks.name = "EmptyMarks"
	marks.ground = func(p: Vector2) -> float: return height.call(p)
	add_child(marks)
	var sea := Vector3(-T.x,.09,T.y)
	# 석축 윗줄의 물때와 배수관 밑의 물 자국
	for i in 12:
		var s := 2.4+i*2.1
		marks.put("drip",high(s,-.04,yard_level(s)-.10),sea,Vector2(.9,1.2),.7,0.)
	for i in 12:
		var s := 2.6+i*2.1
		marks.strip("moss",PackedVector3Array([high(s,-.25,line_level(s)),high(s+1.2,-.25,line_level(s+1.2))]),sea,.35,.6)
	for q: Array in [[7.5,-1.0,1.3],[10.6,-.7,1.0],[15.5,-1.1,1.4],[19.8,-.9,1.2],[23.5,-1.0,1.5]]:
		marks.put("leaves",high(q[0],q[1],line_level(q[0])),Vector3.UP,Vector2(q[2]*.5,q[2]*.45),.8,q[0])
	for q: Array in [[9.0,-1.0,.9,1.8],[21.4,-.9,1.0,2.2]]:
		marks.put("tarmac",high(q[0],q[1],line_level(q[0])),Vector3.UP,Vector2(q[2],q[3]),.7,.62)
	marks.finish()
