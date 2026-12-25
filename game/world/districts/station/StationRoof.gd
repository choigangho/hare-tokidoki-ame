extends "res://world/buildings/Structure.gd"
## 승강장(N414)의 골함석 박공지붕. 두 줄 기둥 위에 둥근 보를 걸고, 승강기 집과 매단 물건을 단다.
## 걸어 들어갈 수 없는 배경이지만 공원 쪽 길에서 12 m 앞까지 보인다. (s, 옆, 높이)는 승강장 선을 따라 잰다. 옆은 북쪽이 +.
const IVORY := "d8cfb4"
const SHADE := "b9ae92"
const IRON := "3b3d3e"
const EAVE := 3.25
const POST := 1.75
const RIDGE := 4.12
const FALL := .37
const BAY := 3.
const WAVE := .13
## 사진을 찍은 자리(48.5, 18.9)
const EYE := Vector3(48.5,0,18.9)

var line: Array = []
var mark := PackedFloat32Array([0.])
var norms: Array = []
var pipes: Dictionary = {}

func rise(axis: Array) -> void:
	line = axis
	for i in line.size():
		var ahead: Vector3 = line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]
		norms.append(ahead.normalized().cross(Vector3.UP))
		if i>0:
			mark.append(mark[i-1]+line[i-1].distance_to(line[i]))
	var long := mark[-1]
	var eye := 0.
	var best := INF
	for k in 400:
		var gap := on(long*k/400.,0.,0.).distance_to(Vector3(EYE.x,line[0].y,EYE.z))
		if gap<best:
			best = gap
			eye = long*k/400.
	sheets(long)
	var first := fposmod(eye-1.1,BAY)
	var bays := int((long-first)/BAY)
	for k in bays+1:
		frame(first+k*BAY,k)
		if k<bays:
			run(first+k*BAY,first+(k+1)*BAY,k)
	run(.05,first,1)
	run(first+bays*BAY,long-.05,1)
	hut(eye+6.6,eye+11.4)
	for off: float in [-46.,-22.6,1.7,25.7]:
		if eye+off>3. and eye+off<long-3.:
			board(eye+off)
	kiosk(eye)
	finish_tubes(pipes,8)
	finish_parts()

func on(s: float,u: float,v: float) -> Vector3:
	var i := 1
	while i<line.size()-1 and mark[i]<s:
		i += 1
	var t := (s-mark[i-1])/(mark[i]-mark[i-1])
	return line[i-1].lerp(line[i],t)+norms[i-1].lerp(norms[i],clampf(t,0.,1.)).normalized()*u+Vector3.UP*v

func way(s: float) -> Basis:
	var x := (on(s+.1,0.,0.)-on(s-.1,0.,0.)).normalized()
	return Basis(x,Vector3.UP,x.cross(Vector3.UP))

func box(s: float,u: float,v: float,extent: Vector3,tint: String) -> void:
	piece(on(s,u,v),extent,tint,way(s))

func pitch(u: float) -> float:
	return RIDGE-FALL*absf(u)

func pole(a: Vector3,b: Vector3,r: float,tint: String) -> void:
	if not pipes.has(tint):
		pipes[tint] = []
	var y := (b-a).normalized()
	var x := y.cross(Vector3.UP if absf(y.y)<.9 else Vector3.RIGHT).normalized()
	pipes[tint].append(Transform3D(Basis(x*r,y*a.distance_to(b),x.cross(y)*r),(a+b)*.5))

# 물결은 지붕 경사를 따라 흐른다. 한 장(0.8 m)마다 바랜 정도가 다르고 겹친 자리와 용마루 밑이 검다.
func sheets(long: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .93
	var step := WAVE/4.
	var count := int(long/step)
	var us: Array[float] = [0.,1.62,1.68,EAVE]
	var chunk := count/4+1
	for part in 4:
		for side: float in [-1.,1.]:
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			var from := part*chunk
			var to := mini(from+chunk,count)
			for k in range(from,to+1):
				var s := k*step
				var wave: float = [0.,.021,0.,-.021][k%4]
				var plate := int(s/.8)
				var tone := .78+.22*fposmod(sin(plate*12.9898+side*4.1)*43758.5,1.)
				var streak := .93+.14*fposmod(sin((k/4)*7.233+side)*9631.7,1.)
				for j in us.size():
					var tint := Color("857b6a").lerp(Color("a99f8b"),clampf(us[j]/EAVE,0.,1.))*tone*streak
					if j==1 or j==2:
						tint *= .72 if j==1 else .92
					if wave<0.:
						tint *= .86
					tint.a = 1.
					tool.set_color(tint)
					tool.add_vertex(on(s,us[j]*side,pitch(us[j])+.115+wave-(.012 if j>1 else 0.)))
			for k in to-from:
				for j in us.size()-1:
					var a := k*us.size()+j
					var b := a+us.size()
					for q: int in ([a,b,a+1,b,b+1,a+1] if side>0. else [a,a+1,b,b,a+1,b+1]):
						tool.add_index(q)
			tool.generate_normals()
			var node := MeshInstance3D.new()
			node.mesh = tool.commit()
			node.material_override = mat
			add_child(node)

func frame(s: float,k: int) -> void:
	var cut := func(a: Vector2,b: Vector2,w: float,h: float,tint: String) -> void:
		span(on(s,a.x,a.y),on(s,b.x,b.y),w,h,tint)
	for side: float in [-1.,1.]:
		# ㄷ자 쇠 둘을 맞댄 기둥
		var u := POST*side
		box(s,u,1.33,Vector3(.05,2.66,.13),SHADE)
		for face: float in [-1.,1.]:
			box(s,u+face*.066,1.33,Vector3(.125,2.66,.018),IVORY)
		box(s,u,.03,Vector3(.17,.06,.17),"9a927c")
		cut.call(Vector2(0,RIDGE),Vector2(EAVE*side,pitch(EAVE)),.06,.11,IVORY)
		# 기둥 사이 둥근 보와 바깥 처마를 받치는 굽은 까치발
		for j in 5:
			var a := PI*.5*j/5.
			var b := PI*.5*(j+1)/5.
			cut.call(Vector2(POST*cos(a)*side,2.52+.95*sin(a)),Vector2(POST*cos(b)*side,2.52+.95*sin(b)),.055,.09,IVORY)
			cut.call(Vector2((POST+1.25*(1.-cos(a)))*side,2.02+.88*sin(a)),Vector2((POST+1.25*(1.-cos(b)))*side,2.02+.88*sin(b)),.05,.05,IVORY)
		box(s,.95*side,(3.32+pitch(.95))*.5,Vector3(.045,pitch(.95)-3.32,.05),IVORY)
		box(s,u,2.60,Vector3(.15,.30,.20),IVORY)
		if k%3==0:
			box(s,u+.09*side,1.62,Vector3(.16,.34,.09),"d9d8d0")
			pole(on(s,u+.08*side,1.8),on(s,u+.08*side,2.6),.014,"8d8b84")
	box(s,0.,(3.46+RIDGE)*.5,Vector3(.05,RIDGE-3.46,.06),IVORY)
	if k%4==1:
		box(s,POST-.12,1.12,Vector3(.15,.21,.13),"d9a92b")
		box(s,POST-.12,1.55,Vector3(.17,.17,.05),"e6e2d8")
		box(s,POST-.12,1.72,Vector3(.17,.17,.05),"b5453b")
	if k%5==2:
		box(s,-POST,2.95,Vector3(.24,.20,.30),"6f6c66")

func run(from: float,to: float,k: int) -> void:
	var bar := func(u: float,v: float,w: float,h: float,tint: String) -> void:
		span(on(from,u,v),on(to,u,v),w,h,tint)
	for side: float in [-1.,1.]:
		# 물결을 덮는 용마루 덮개
		var cap := (on(from,.11*side,RIDGE+.125)+on(to,.11*side,RIDGE+.125))*.5
		piece(cap,Vector3(on(from,0,0).distance_to(on(to,0,0))+.02,.02,.26),"a0977f",way((from+to)*.5)*Basis(Vector3.RIGHT,atan(FALL)*side))
		for u: float in [.14,1.12,2.14,3.12]:
			bar.call(u*side,pitch(u)+.067,.045,.055,SHADE)
		bar.call(POST*side,2.77,.10,.13,IVORY)
		# 처마 홈통
		pole(on(from,3.31*side,2.90),on(to,3.31*side,2.90),.055,"a9a69a")
		if absf(to-from-BAY)<.01:
			var mid := (from+to)*.5
			for end: float in [from,to]:
				pole(on(end,POST*side,2.12),on(mid,POST*side,2.70),.010,SHADE)
	# 전선을 얹은 사다리 받침
	for u: float in [.62,.98]:
		bar.call(u,3.02,.025,.075,IRON)
	bar.call(.74,3.05,.13,.05,"24211f")
	bar.call(.89,3.04,.08,.04,"4b3a30")
	var rungs := maxi(1,roundi((to-from)/.38))
	for j in rungs:
		var s := lerpf(from,to,(j+.5)/rungs)
		box(s,.80,3.0,Vector3(.03,.02,.36),IRON)
	pole(on(from,1.36,2.98),on(to,1.36,2.98),.018,"8d8b84")
	pole(on(from,-1.30,3.02),on(to,-1.30,3.02),.018,"8d8b84")
	if to-from>2. and k%2==0:
		# 긴 형광등
		for u: float in [-.95,1.2]:
			var s := (from+to)*.5
			box(s,u,2.80,Vector3(1.26,.05,.09),"77756e")
			box(s,u,2.76,Vector3(1.18,.03,.035),"e9ebe6")
			for end: float in [-.5,.5]:
				pole(on(s+end,u,2.82),on(s+end,u,pitch(u)+.05),.007,"6c6a62")

# 승강기 집. 앞면(동쪽)에 문, 위는 지붕까지 살을 댄 막음벽.
func hut(from: float,to: float) -> void:
	var mid := (from+to)*.5
	var deep := to-from
	const HALF := 1.12
	box(mid,0.,1.36,Vector3(deep,2.72,HALF*2.),"dedcd2")
	for v: Array in [[.45,"8f979c"],[.75,"a2a9ac"],[1.05,"8f979c"],[1.35,"9aa1a5"]]:
		box(mid,0.,v[0],Vector3(deep+.02,.285,HALF*2.+.02),v[1])
	box(mid,0.,2.70,Vector3(deep+.08,.10,HALF*2.+.08),IVORY)
	box(from-.02,-.05,1.05,Vector3(.05,2.10,1.02),"c9c7bd")
	box(from-.05,-.05,1.02,Vector3(.03,2.02,.90),"6f7375")
	for u: float in [-.27,.17]:
		box(from-.07,u,1.25,Vector3(.02,1.25,.16),"2c3133")
	box(from-.05,.0,2.36,Vector3(.05,.26,.95),"d9b23a")
	box(from-.03,.80,1.62,Vector3(.03,.42,.30),"d9b23a")
	box(from-.03,.80,1.20,Vector3(.03,.26,.22),"e9e7df")
	for end: float in [from,to]:
		for j in 13:
			var u := (j-6)*.25
			var top := pitch(u)
			if absf(u)<POST-.2:
				box(end,u,(2.74+top)*.5,Vector3(.05,top-2.74,.05),IVORY)
		for j in 8:
			var v := 2.80+j*.16
			var wide := minf(1.5,(RIDGE-v-.10)/FALL)
			box(end+.01,0.,v,Vector3(.03,.13,wide*2.),"5d5c57")
	# 집 앞 노란 점자 줄
	box(from-.75,-.75,.022,Vector3(.30,.02,2.0),"cca14c")
	box(from-.40,.10,.022,Vector3(.42,.02,.30),"cca14c")

# 지붕에 매단 안내판. 역 이름은 비운다.
func board(s: float) -> void:
	box(s,-1.05,2.42,Vector3(1.86,.66,.14),"ecebe4")
	box(s,-1.05,2.22,Vector3(1.87,.20,.15),"2f6fae")
	box(s,-1.05,2.42,Vector3(1.90,.70,.12),"8f8d86")
	for side: float in [-1.,1.]:
		for lean: float in [-1.,1.]:
			var tip := on(s-.80,-1.05+side*.078,2.22)
			span(tip,tip+way(s).x*.09+Vector3.UP*.055*lean,.012,.016,"ecebe4")
		var stem := on(s-.80,-1.05+side*.078,2.22)
		span(stem,stem+way(s).x*.20,.012,.016,"ecebe4")
		pole(on(s+side*.72,-1.05,2.76),on(s+side*.72,-1.05,pitch(1.05)+.05),.013,"8d8b84")

# 사진 자리 곁의 짙은 풀빛 상자, 흰 통, 바닥의 갈매기 줄
func kiosk(eye: float) -> void:
	var s := eye-2.25
	box(s,.95,.80,Vector3(1.10,1.44,.70),"1f4a3a")
	for face: float in [-1.,1.]:
		box(s,.95+face*.355,.92,Vector3(1.02,1.12,.012),"5f9fc4")
		box(s,.95+face*.362,.58,Vector3(1.02,.44,.012),"3f7f8f")
	box(s,.95,1.54,Vector3(1.16,.05,.76),"d8d6cc")
	box(s,.95,.06,Vector3(1.20,.07,.80),"d3a92e")
	box(eye-1.0,1.28,.56,Vector3(.36,1.12,.36),"e4e4de")
	box(eye-.815,1.28,.86,Vector3(.01,.16,.26),"3a3c3d")
	for k in 34:
		var at := eye-1.4-k*.62
		if at<1.:
			break
		for side: float in [-1.,1.]:
			var turned := way(at)*Basis(Vector3.UP,side*.42)
			piece(on(at,.18+side*.22,.022),Vector3(.10,.006,.46),"dcdedb",turned)
			piece(on(at,.18+side*.22,.024),Vector3(.045,.006,.38),"6d93ae",turned)
