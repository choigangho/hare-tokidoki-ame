extends "res://world/districts/west/ShadeHomes.gd"
## 비탈길 아래 끝(N302). 길에 붙은 서쪽 기와집과 녹슨 함석지붕, 풀밭 너머의 갈색 헛간, 동쪽의 흰 기와집이다.
## 집 자리와 지붕 방향은 항공사진과 지도 윤곽, 높이는 거리 사진 세 방향을 함께 풀어 맞췄다(찍은 자리 동 0.3, 북 62.84).
## 옛 상자집(B1655·B2290·B2252)은 tools/world/shade_fork.py가 걷는다. 길에서 보이지 않는 바다 쪽 면은 추정이다.
const TILE_OLD := Color(.150,.152,.158)
const TILE_NEW := Color(.118,.128,.158)
const TAN := "s#a87248"
const FOOT_PANEL := "s#cfc7b2"
const JOINT := "a39c8a"
const BROWN_BAR := "4b3a31"
const STEP_GREY := "s#5f5a4f"
const SHED_BROWN := "332e2b"

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const SHADE_FOOT_GRAINS := {"cement":["a39c8a"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(SHADE_FOOT_GRAINS,tint)
	if grained:
		return grained
	return super.part_material(tint)

func raise_homes() -> void:
	path_house()
	tin_yard()
	brown_shed()
	white_house()
	earth_bank()
	lot_grass()
	stair_edges()

## 지도 위의 모서리와 방위로 집의 틀을 잡는다. x는 앞면을 바라볼 때 오른쪽, z는 바깥, y는 해발 높이 그대로다.
func stand(corner: Vector2,facing: float) -> void:
	var out := Vector3(sin(deg_to_rad(facing)),0,-cos(deg_to_rad(facing)))
	home = Transform3D(Basis(Vector3.UP.cross(out),Vector3.UP,out),at_world(corner,0.))

## 처마 네모 위의 기와지붕. ends는 왼쪽과 오른쪽 끝에서 옆지붕이 들어온 깊이로, 0이면 맞배, 처마 폭의 절반이면 모임, 그 사이는 팔작이다.
func kawara_top(x0: float,x1: float,z0: float,z1: float,eave: float,ridge: float,ends: Array,title: String,hue: Color,trim: String) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide := x1-x0
	var half := (z1-z0)*.5
	var mid := (z0+z1)*.5
	var fall := (ridge-eave)/half
	var long := Vector2(half,ridge-eave).length()
	var lip := []
	for g: float in ends:
		lip.append(.30 if g>0. and g<half-.01 else 0.)
	var edge := func(k: int) -> Array:
		var g: float = ends[k]
		var o: float = lip[k]
		var full := g>half-.01
		var line := [Vector2(g-o,0.)]
		if g>0. and not full:
			line.append(Vector2(g-o,long*(1.-(g-o)/half)))
		line.append(Vector2(0.,long))
		return line
	var keep := PackedVector2Array(edge.call(0))
	var right: Array = edge.call(1)
	right.reverse()
	for q: Vector2 in right:
		keep.append(Vector2(wide-q.x,q.y))
	for s: float in [-1.,1.]:
		var run := (home.basis*Vector3(0,eave-ridge,s*half)).normalized()
		pantiles(tool,home*Vector3(x0,ridge,mid),home.basis.x,run,wide,long,8,keep,hue,.2,.26)
	for k in 2:
		var g: float = ends[k]
		if g<=0.:
			continue
		var s := -1. if k==0 else 1.
		var low := x0 if k==0 else x1
		var deep := Vector2(g,g*fall).length()
		var run := (home.basis*Vector3(s*g,-g*fall,0)).normalized()
		pantiles(tool,home*Vector3(low-s*g,eave+g*fall,z0),home.basis.z,run,half*2.,deep,8,PackedVector2Array([Vector2(g,0),Vector2(half*2.-g,0),Vector2(half*2.,deep),Vector2(0,deep)]),hue,.2,.26)
	tiled(tool,title,.62)
	# 처마 밑 널과 처마 끝
	for z: float in [z0,z1]:
		mass(x0+.02,x1-.02,eave-.06,eave-.02,z if z==z0 else z-.75,z+.75 if z==z0 else z,trim)
		mass(x0,x1,eave-.10,eave+.05,z-.02,z+.02,trim)
	for x: float in [x0,x1]:
		mass(x if x==x0 else x-.75,x+.75 if x==x0 else x,eave-.06,eave-.02,z0+.02,z1-.02,trim)
		mass(x-.02,x+.02,eave-.10,eave+.05,z0,z1,trim)
	# 기왓장을 쌓은 용마루와 귀면
	var dark := hue.darkened(.12).to_html(false)
	var pale := hue.lightened(.10).to_html(false)
	var a: float = x0+ends[0]-lip[0]
	var b: float = x1-ends[1]+lip[1]
	for k in 4:
		mass(a,b,ridge+.03+.055*k,ridge+.078+.055*k,mid-.16+.018*k,mid+.16-.018*k,dark if k%2 else pale)
	beads(home*Vector3(a,ridge+.27,mid),home*Vector3(b,ridge+.27,mid),.085,dark,pale)
	for x: float in [a,b]:
		mass(x-.06,x+.06,ridge-.04,ridge+.42,mid-.21,mid+.21,dark)
		mass(x-.05,x+.05,ridge+.42,ridge+.54,mid-.10,mid+.10,dark)
	for k in 2:
		var g: float = ends[k]
		var s := 1. if k==0 else -1.
		var low := x0 if k==0 else x1
		var peak: float = low+s*(g-lip[k])
		var rise: float = eave+(g-lip[k])*fall
		for t: float in [-1.,1.]:
			var z := mid+t*half
			if g>0.:
				var foot := home*Vector3(low+s*.10,eave+.10,z-t*.10)
				var head := home*Vector3(peak,rise+.05,z-t*(g-lip[k]))
				span(foot,head+Vector3.UP*.02,.24,.12,dark)
				beads(foot+Vector3.UP*.10,head+Vector3.UP*.12,.085,dark,pale)
				piece(foot+Vector3.UP*.10,Vector3(.22,.26,.22),dark,home.basis*Basis(Vector3.UP,PI*.25))
			if g<half-.01:
				# 박공 위를 타고 내려오는 내림마루와 널
				var base := home*Vector3(peak,rise,z-t*(g-lip[k]))
				var top := home*Vector3(peak,ridge,mid)
				beads(base+Vector3.UP*.12,top+Vector3.UP*.12,.075,dark,pale)
				span(base+Vector3.DOWN*.10,top+Vector3.DOWN*.10,.045,.20,trim)

## 둥근 마루기와를 한 장씩 겹쳐 잇는다.
func beads(a: Vector3,b: Vector3,thick: float,dark: String,pale: String) -> void:
	var count := maxi(1,roundi(a.distance_to(b)/.27))
	for k in count:
		var p := a.lerp(b,float(k)/count)
		var q := a.lerp(b,(k+1.)/count)
		gear.pipe([p,q],thick,pale if k%3==0 else dark,false,10)
		gear.pipe([q-(q-p).normalized()*.035,q],thick+.012,dark,false,10)

## 벽에 붙인 창. side는 창이 바라보는 쪽(+x, -x, +z), at은 창 가운데다.
func fit_window(at: Vector3,wide: float,tall: float,side: Vector3,parts: int,bar: String,glass := "46535a",frost := 0.) -> void:
	var turn := Basis(Vector3.UP.cross(side),Vector3.UP,side)
	var face := home*Transform3D(turn,at)
	var put := func(p: Vector3,size: Vector3,tint: String) -> void: piece(face*p,size,tint,face.basis)
	put.call(Vector3(0,0,.012),Vector3(wide,tall,.02),glass)
	if frost>0.:
		put.call(Vector3(0,-tall*(1.-frost)*.5,.02),Vector3(wide,tall*frost,.012),"a9b0ae")
	for y: float in [-.5,.5]:
		put.call(Vector3(0,y*tall,.035),Vector3(wide+.08,.05,.07),bar)
	for k in parts+1:
		put.call(Vector3(wide*(float(k)/parts-.5),0,.030),Vector3(.045,tall,.05),bar)
	put.call(Vector3(0,-tall*.5-.035,.055),Vector3(wide+.12,.03,.11),bar)

## 비탈길 서쪽 집. 길 쪽은 팔작지붕의 옆지붕과 누런 흙벽, 북쪽은 처마 밑으로 덧문과 유리문이 이어진다.
func path_house() -> void:
	const L := 10.4
	const D := 8.
	const EAVE := 14.8
	const RIDGE := 17.22
	const TOP := 15.05
	stand(Vector2(-5.46,59.8),35.)
	mass(0.,L,8.4,TOP,-D,0.,"s#a59a80")
	mass(-.015,.02,8.4,TOP,-D,0.,TAN)
	kawara_top(-.70,L+.55,-D-.70,.70,EAVE,RIDGE,[2.0,0.],"ShadePathTiles",TILE_OLD,"54483d")
	# 팔작의 박공. 깊은 그늘에 널과 살이 보인다.
	for x: float in [1.36,L-.01]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var half := 3.2 if x<2. else D*.5
		var foot := RIDGE-half*(RIDGE-EAVE)/(D*.5+.70)-.05
		var tri := [Vector3(x,foot,-D*.5-half),Vector3(x,RIDGE-.05,-D*.5),Vector3(x,foot,-D*.5+half)]
		if x>2.:
			tri.reverse()
		for v: Vector3 in tri:
			tool.set_uv(Vector2(v.z,v.y))
			tool.add_vertex(home*v)
		mould(tool,"ShadePathGable",part_material("w#54483c"))
	for k in 13:
		var z := -D*.5+(k-6)*.40
		mass(1.30,1.35,15.70,RIDGE-absf(z+D*.5)*.51-.16,z-.03,z+.03,"w#4b3d31")
	# 앞면: 기둥 사이에 덧문과 어두운 유리문이 번갈아 선다.
	mass(.02,L-.02,12.3,14.9,-.01,.02,DARK_BOARD[1])
	for k in 9:
		var x := lerpf(.06,L-.06,k/8.)
		mass(x-.06,x+.06,12.2,TOP,-.02,.07,POST)
	for k in 8:
		var a := lerpf(.06,L-.06,k/8.)+.07
		var b := lerpf(.06,L-.06,(k+1)/8.)-.07
		if k in [0,3,6]:
			for n in 6:
				var x := lerpf(a,b,(n+.5)/6.)
				mass(x-.095,x+.095,12.75,14.42,.02,.045,DARK_BOARD[(n+k)%4])
		else:
			mass(a,b,12.75,14.42,.02,.03,"1d2325")
			if k in [1,4]:
				mass(a+.05,(a+b)*.5,12.8,14.4,.012,.034,"4f493f")
			for x: float in [a+.02,(a+b)*.5,b-.02]:
				mass(x-.022,x+.022,12.75,14.42,.03,.06,POST)
			mass(a,b,13.25,13.29,.03,.055,POST)
	for y: float in [12.70,14.46]:
		mass(0.,L,y-.05,y+.05,.0,.08,POST)
	# 길 쪽 흙벽의 모서리 기둥과 물받이, 홈통
	for z: float in [-.05,-D+.05]:
		mass(-.03,.04,8.4,TOP,z-.055,z+.055,"5c4a3a")
	fit_window(Vector3(-.02,14.0,-.55),.34,1.05,Vector3.LEFT,1,POST,"2c3336")
	var gutter := "77706a"
	gear.pipe([home*Vector3(-.76,EAVE-.03,.76),home*Vector3(L+.5,EAVE-.09,.76)],.052,gutter,false)
	gear.pipe([home*Vector3(-.76,EAVE-.03,.76),home*Vector3(-.76,EAVE-.09,-D-.7)],.052,gutter,false)
	gear.pipe([home*Vector3(-.60,EAVE-.08,.70),home*Vector3(-.07,EAVE-.42,.07),home*Vector3(-.07,9.,.07)],.036,"d2cec4",false)
	gear.pipe([home*Vector3(5.1,EAVE-.10,.74),home*Vector3(5.1,EAVE-.45,.12),home*Vector3(5.1,12.75,.12),home*Vector3(5.6,12.62,2.7)],.034,"8d887c",false)
	# 흙벽 밑의 좁은 덧지붕
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := home.basis*Vector3(-1.05,-.46,0)
	pantiles(tool,home*Vector3(.02,12.58,-D+.1),home.basis.z,run.normalized(),D-.05,run.length(),8,PackedVector2Array(),TILE_OLD,.2,.30)
	tiled(tool,"ShadePathPent",.5)
	mass(-.94,0.,8.4,12.08,-D+.15,-.12,"s#8f8068")
	mass(-1.04,-.98,12.02,12.12,-D+.1,.05,POST)
	for k in 5:
		mass(-.97,-.93,9.,12.06,lerpf(-D+.2,-.2,k/4.)-.05,lerpf(-D+.2,-.2,k/4.)+.05,POST)
	# 바다 쪽 아래층 창은 추정이다.
	for k in 3:
		var turn := Vector3.FORWARD
		fit_window(Vector3(1.9+3.2*k,13.8,-D),1.7,1.1,turn,2,"8c8f8e")
		fit_window(Vector3(1.9+3.2*k,10.6,-D),1.7,1.2,turn,2,"8c8f8e","46535a",.5)

## 집과 풀밭 담 사이를 덮은 녹슨 함석지붕, 그 바깥을 막은 굽은 시멘트 담. 길가 끝은 두 단으로 높다.
func tin_yard() -> void:
	const HIGH := 12.72
	const LOW := 12.38
	const DEEP := 3.75
	var fall := Vector3(0,LOW-HIGH,DEEP)
	var up := -fall.normalized()
	var face := Transform3D(Basis(Vector3.RIGHT,up,Vector3.RIGHT.cross(up)),Vector3(0,HIGH,.03))
	var long := fall.length()
	ribbed(home*face,PackedVector2Array([Vector2(-.02,0),Vector2(-.35,-long*.92),Vector2(1.2,-long),Vector2(L_TIN,-long),Vector2(L_TIN,0)]),[-long,-long*.47],
		ribbed_skin("3d2925",.12,.85,.05,1.,.9),func(x: float,r: int) -> float: return .17+.12*sin(x*1.7+r*2.),"ShadeYardTin",[],.12,.010)
	piece(home*Vector3(L_TIN*.5,11.3,DEEP*.5),Vector3(L_TIN+.4,.1,DEEP),"s#3d372e",home.basis)
	mass(-.30,-.22,10.2,LOW+.12,.0,DEEP-.4,"w#4a3a2e")
	var line := [Vector2(-3.05,62.47),Vector2(-3.4,62.62),Vector2(-4.3,63.32),Vector2(-5.3,64.2),Vector2(-6.6,65.08),Vector2(-8.,65.95),Vector2(-10.,67.35),Vector2(-11.9,68.9)]
	cast_strip(line,[14.14,14.10,14.08,14.06,14.05,14.04,14.03,14.02],line.map(func(_p: Vector2) -> float: return 11.2),.20,"ShadeYardCope",.30,.75)
	cast_strip([Vector2(-2.02,61.42),Vector2(-2.36,61.76),Vector2(-2.70,62.12)],[15.60,15.56,15.58],[11.2,11.2,11.2],.19,"ShadeYardHigh",.30,.6)
	cast_strip([Vector2(-2.68,62.10),Vector2(-3.06,62.48)],[14.98,14.96],[11.2,11.2],.185,"ShadeYardMid",.30,.6)
	# 길가의 둥근 머리 기둥과 손잡이 쇠막대
	var post := at_world(Vector2(-.98,62.36),0.)
	var turn := Basis(Vector3.UP,.65)
	piece(post+Vector3.UP*14.9,Vector3(.27,1.7,.27),"s#514d44",turn)
	gear.pipe([post+Vector3.UP*15.68,post+Vector3.UP*15.92],.165,"5a554b",false,14)
	gear.pipe([post+Vector3.UP*15.92,post+Vector3.UP*15.99],.115,"544f46",false,14)
	gear.pipe([at_world(Vector2(-1.42,62.42),15.1),at_world(Vector2(-1.42,62.42),15.75)],.016,"c9c6bd",false,8)
	# 기둥 뒤에서 담을 따라 풀밭으로 내려가는 시멘트 디딤단
	for k in 6:
		var p := Vector2(-1.52,62.72).lerp(Vector2(-2.62,63.42),k/5.)
		piece(at_world(p,14.70-.14*k-.5),Vector3(.98,1.,.29),STEP_GREY,Basis(Vector3.UP,deg_to_rad(58.)))
	# 옛집 터에 남은 끊어진 시멘트 턱
	for q: Array in [[-1.35,63.55,-1.95,63.9],[-2.35,64.15,-3.3,64.75],[-3.7,65.0,-5.1,65.85]]:
		cast_strip([Vector2(q[0],q[1]),Vector2(q[2],q[3])],[14.16,14.13],[13.6,13.6],.17,"ShadeLotSill",.46,.45)

const L_TIN := 10.4

## 풀밭 안쪽의 갈색 헛간. 짧은 쪽 지붕이 길보다 높고 박공이 길을 본다.
func brown_shed() -> void:
	const W := 8.9
	const D := 7.
	const BASE := 13.4
	const LEFT := 16.15
	const RIGHT := 15.45
	const PEAK := 17.95
	const MID := 3.86
	const BARGE := "w#5b4038"
	stand(Vector2(-4.9,66.4),119.)
	var skin := ribbed_skin(SHED_BROWN,.032,.8,.0,0.,.7)
	var mild := func(_x: float,_r: int) -> float: return .0
	ribbed(home,PackedVector2Array([Vector2(0,BASE),Vector2(W,BASE),Vector2(W,RIGHT),Vector2(MID,PEAK),Vector2(0,LEFT)]),[BASE],skin,mild,"ShadeShedFront",[],.032,.004)
	for side: Array in [[0.,LEFT,Vector3.LEFT,-D],[W,RIGHT,Vector3.RIGHT,0.]]:
		var out: Vector3 = side[2]
		ribbed(home*Transform3D(Basis(Vector3.UP.cross(out),Vector3.UP,out),Vector3(side[0],0,side[3])),PackedVector2Array([Vector2(0,BASE),Vector2(D,BASE),Vector2(D,side[1]),Vector2(0,side[1])]),[BASE],skin,mild,"ShadeShedSide",[],.032,.004)
	mass(.05,W-.05,BASE,RIGHT,-D,-D+.04,"3d332c")
	# 벽 허리에 겹친 이음
	mass(3.1,W-.02,15.18,15.23,.0,.045,"4a3d35")
	mass(3.1,W-.02,BASE,15.2,.012,.03,"40352e")
	mass(MID-.08,MID+.08,17.15,17.5,.0,.03,"2a2420")
	for x: float in [.02,W-.02]:
		mass(x-.05,x+.05,BASE,LEFT if x<1. else RIGHT,-.02,.05,"4a3c34")
	# 결이 선 잿빛 함석지붕과 넓은 박공널
	for slope: Array in [[MID,0.,LEFT,-1.],[MID,W,RIGHT,1.]]:
		var s: float = slope[3]
		var run := Vector3(slope[1]-MID,slope[2]-PEAK,0.)
		run *= 1.+.42/absf(run.x)
		var down := run.normalized()
		var along := Vector3.BACK*(-s)
		var corner := Vector3(MID,PEAK+.09,-D*.5+s*(D*.5+.35))+run
		var long := run.length()
		ribbed(home*Transform3D(Basis(along,-down,along.cross(-down)),corner),PackedVector2Array([Vector2(0,0),Vector2(D+.7,0),Vector2(D+.7,long),Vector2(0,long)]),[0.],
			ribbed_skin("26282b",.23,.72,.05,1.,.6),func(_x: float,_r: int) -> float: return .03,"ShadeShedTin",[],.23,.016)
		for z: float in [.33,-D-.33]:
			span(home*Vector3(MID,PEAK-.05,z),home*(Vector3(MID,PEAK-.05,z)+run),.05,.30,BARGE)
			span(home*Vector3(MID,PEAK+.12,z),home*(Vector3(MID,PEAK+.12,z)+run),.10,.035,"4d3730")
		span(home*(Vector3(MID,PEAK-.03,-D-.3)+run),home*(Vector3(MID,PEAK-.03,.3)+run),.05,.16,BARGE)
	gear.pipe([home*Vector3(MID,PEAK+.12,-D-.34),home*Vector3(MID,PEAK+.12,.34)],.085,"5d5f61",false)
	# 왼쪽에 붙은 낮은 광. 누런 골판 벽에 젖빛 미닫이창, 밑은 시멘트다.
	mass(-2.2,0.,BASE,14.42,-4.2,-.25,"s#8a8577")
	ribbed(home*Transform3D(Basis.IDENTITY,Vector3(-2.2,0,-.24)),PackedVector2Array([Vector2(0,14.40),Vector2(2.2,14.40),Vector2(2.2,16.0),Vector2(0,15.72)]),[14.40],ribbed_skin("8b7550",.05,.7,0.,0.,.5),mild,"ShadeShedAnnex",[],.05,.006)
	mass(-2.2,-2.14,14.1,15.70,-4.2,-.24,"8a7450")
	fit_window(Vector3(-1.10,14.95,-.22),1.66,.70,Vector3.BACK,2,"d9d5c8","b89a62")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	pantiles(tool,home*Vector3(-2.5,16.42,-4.3),home.basis.x,(home.basis*Vector3(0,-.55,4.4)).normalized(),2.5,4.43,8,PackedVector2Array(),Color(.20,.135,.125),.2,.24)
	tiled(tool,"ShadeAnnexTiles",.45)
	mass(-2.5,0.,15.72,15.86,.06,.11,BARGE)

## 길 동쪽 아래의 흰 2층집. 검은 새 기와의 모임지붕이고 길에서 지붕을 내려다본다.
func white_house() -> void:
	const L := 10.8
	const D := 7.2
	const BASE := 8.2
	const EAVE := 14.95
	const RIDGE := 16.72
	stand(Vector2(2.01,58.36)+Vector2(.961,-.276)*L,16.)
	mass(0.,L,BASE,EAVE+.15,-D,0.,FOOT_PANEL)
	kawara_top(-.60,L+.60,-D-.60,.60,EAVE,RIDGE,[4.2,4.2],"ShadeWhiteTiles",TILE_NEW,"463d37")
	# 외장판의 이음. 가로는 세 줄, 세로는 판 폭마다 들어간다.
	for y: float in [10.4,11.35,12.3,13.25,14.2]:
		mass(-.004,L+.004,y-.006,y+.006,-D-.004,.004,JOINT)
	for k in 5:
		var x := L*(k+1)/6.
		mass(x-.006,x+.006,BASE,EAVE,-D-.004,.004,JOINT)
	for k in 3:
		var z := -D*(k+1)/4.
		mass(-.004,L+.004,BASE,EAVE,z-.006,z+.006,JOINT)
	for x: float in [0.,L]:
		for z: float in [-D,0.]:
			mass(x-.03,x+.03,BASE,EAVE,z-.03,z+.03,"d8d1bf")
	# 북쪽: 갈색 미닫이창과 늘어진 전선, 실외기
	fit_window(Vector3(L-2.8,13.45,.0),1.62,1.25,Vector3.BACK,2,BROWN_BAR,"3a3430")
	fit_window(Vector3(L-7.6,13.45,.0),1.2,.8,Vector3.BACK,2,BROWN_BAR,"3a3430")
	gear.pipe([home*Vector3(.7,14.85,.05),home*Vector3(.78,13.2,.06),home*Vector3(.66,11.4,.05)],.020,"2b2a28",false,6)
	gear.pipe([home*Vector3(L-.25,14.85,.06),home*Vector3(L-.25,BASE+1.,.06)],.034,"d9d3c4",false)
	# 길 쪽: 위층 난간창, 좁은 창, 갈색 차양 둘과 문
	fit_window(Vector3(L,13.45,-5.15),2.1,1.5,Vector3.RIGHT,2,"8a8174","5d6a64")
	for k in 15:
		mass(L+.30,L+.32,12.62,13.22,-6.28+k*.161-.008,-6.28+k*.161+.008,"5b4a40")
	for y: float in [12.62,13.22]:
		mass(L+.28,L+.34,y-.02,y+.02,-6.32,-3.98,"5b4a40")
		for z: float in [-6.30,-4.0]:
			mass(L,L+.32,y-.015,y+.015,z-.015,z+.015,"5b4a40")
	fit_window(Vector3(L,11.75,-1.25),.42,1.30,Vector3.RIGHT,1,BROWN_BAR,"3d4a4c")
	fit_window(Vector3(L,10.95,-2.75),.46,1.05,Vector3.RIGHT,1,BROWN_BAR,"3d4a4c")
	fit_window(Vector3(L,10.95,-5.0),1.7,1.25,Vector3.RIGHT,2,BROWN_BAR,"3d4a4c",.4)
	for q: Array in [[-2.75,.95],[-5.0,2.5]]:
		var head := home*Vector3(L,12.02,q[0])
		piece(head+home.basis*Vector3(.36,-.14,0),Vector3(.78,.035,q[1]),"76543f",home.basis*Basis(Vector3.BACK,-.36))
		piece(head+home.basis*Vector3(.72,-.30,0),Vector3(.03,.10,q[1]),"654737",home.basis)
	# 처마 물받이와 텔레비전 안테나
	for z: float in [.66,-D-.66]:
		gear.pipe([home*Vector3(-.6,EAVE-.05,z),home*Vector3(L+.6,EAVE-.07,z)],.05,"6a5f57",false)
	for x: float in [-.66,L+.66]:
		gear.pipe([home*Vector3(x,EAVE-.05,.6),home*Vector3(x,EAVE-.07,-D-.6)],.05,"6a5f57",false)
	# 바다 쪽 창은 추정이다.
	for k in 3:
		fit_window(Vector3(1.9+3.4*k,13.4,-D),1.7,1.3,Vector3.FORWARD,2,BROWN_BAR)
		fit_window(Vector3(1.9+3.4*k,10.9,-D),1.7,1.5,Vector3.FORWARD,2,BROWN_BAR,"46535a",.4)
	# 난간 밑에서 집 모서리와 벼랑 사이 골까지 우거진 덤불. 멀어질수록 성기다.
	for q: Array in [[-1.2,58.9,12.8],[-.4,58.7,12.7],[-.75,59.75,13.3],[-.1,59.65,13.3]]:
		shrub(Vector2(q[0],q[1]),q[2],.45)
	for k in 46:
		var t := pow(dice.randf(),1.7)
		var mid := Vector2(1.45,61.35).lerp(Vector2(8.4,58.75),t)
		var spread := lerpf(1.15,.35,smoothstep(0.,.5,t))
		var p := mid+Vector2(.36,.93)*dice.randf_range(-spread,spread)
		shrub(p,lerpf(14.35,13.0,smoothstep(.1,.75,t)),dice.randf_range(.36,.60)*lerpf(1.,.7,t))
	for q: Array in [[1.9,62.6,14.75],[2.5,62.9,14.8],[2.6,63.6,15.],[3.2,63.9,15.1],[3.6,64.6,15.3]]:
		shrub(Vector2(q[0],q[1]),q[2],.42)

## 잎이 넓은 덤불 한 포기. 볕을 받은 누런 잎과 물든 잎이 섞인다.
func shrub(p: Vector2,low: float,size: float) -> void:
	for k in 2:
		leaf_mass(at_world(p+Vector2.from_angle(dice.randf()*TAU)*.2,low+size*(.45+.5*k)),Vector3(size,size*.75,size),150,["7da03f","95b04c","5f8a36","a87a45"] if k else GLOSS_LEAF,.13,.25)

## 흰 집 뒤로 깎여 드러난 누런 흙 벼랑. 구운 비탈의 가파른 데만 덮고 완만해지는 가장자리는 땅속으로 들어간다.
func earth_bank() -> void:
	var g: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/districts/west/ShadeFoot.json"))
	var rows: Array = g.rows
	const FINE := 3
	var step: float = g.step/FINE
	var nx: int = ((rows[0] as Array).size()-1)*FINE
	var ny: int = (rows.size()-1)*FINE
	var rise := func(i: int,j: int) -> float:
		var a := clampi(i,0,nx-1)
		var b := clampi(j,0,ny-1)
		var u := a/FINE
		var v := b/FINE
		var four := [rows[v][u],rows[v][u+1],rows[v+1][u],rows[v+1][u+1]]
		if four.min()<9.:
			return 0.
		return lerpf(lerpf(four[0],four[1],float(a%FINE)/FINE),lerpf(four[2],four[3],float(a%FINE)/FINE),float(b%FINE)/FINE)
	var spots := {}
	for j in ny+1:
		for i in nx+1:
			var h: float = rise.call(i,j)
			var around := [rise.call(i-2,j),rise.call(i+2,j),rise.call(i,j-2),rise.call(i,j+2)]
			if h<9. or around.min()<9.:
				continue
			var lean := Vector2(around[0]-around[1],around[2]-around[3])/(4.*step)
			var steep := smoothstep(.55,1.25,lean.length())
			var p := at_world(Vector2(g.origin[0]+i*step,g.origin[1]+j*step),h)
			var out := Vector3(lean.x,1.,-lean.y).normalized()
			var crack := .16*wide_noise(p,1.1)+.09*wide_noise(p,3.1)+.04*wide_noise(p,8.)
			spots[Vector2i(i,j)] = [p+out*(lerpf(-.16,.15,steep)+crack*steep),steep]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for key: Vector2i in spots:
		var four := [key,key+Vector2i(1,0),key+Vector2i(1,1),key+Vector2i(0,1)]
		if not four.all(func(k: Vector2i) -> bool: return spots.has(k)) or four.all(func(k: Vector2i) -> bool: return spots[k][1]<=.0):
			continue
		for n: int in [0,2,1,0,3,2]:
			var p: Vector3 = spots[four[n]][0]
			var hue := Color(.40,.31,.21).lerp(Color(.27,.235,.18),smoothstep(-.25,.35,wide_noise(p,1.4))).lerp(Color(.40,.25,.14),.45*smoothstep(.12,.45,wide_noise(p+Vector3.ONE*17.,1.9)))
			hue = hue.lerp(Color(.16,.20,.08),smoothstep(17.1,18.1,p.y+.5*wide_noise(p,2.3)))
			tool.set_color(hue*(1.+.22*wide_noise(p,7.)))
			tool.set_uv(Vector2(p.x+p.z,p.y))
			tool.add_vertex(p)
	mould(tool,"ShadeEarth",grit_skin(1.5,1.,.15,1.,"worn_cement",.35))
	# 벼랑 끝에서 늘어진 풀과 틈에 뿌리내린 잡목
	for q: Array in [[4.1,62.6,17.3],[4.6,61.8,17.2],[5.4,61.5,17.5],[6.3,61.3,17.6],[7.4,61.1,17.6],[8.5,60.8,17.5],[9.8,60.7,17.6],[4.3,61.2,15.7],[6.0,60.4,15.0],[8.3,59.9,15.4]]:
		var size: float = .30+.10*sin(q[0]*5.)
		leaf_mass(Vector3(q[0],q[2],-q[1]),Vector3(size*1.5,size*.8,size),110,GLOSS_LEAF if int(q[0]*2.)%2 else SHADE_LEAF,.11,.22)

## 헛간 앞의 풀밭. 옛 집터라 구운 땅이 없는 데를 흙으로 메우고 풀을 심는다.
func lot_grass() -> void:
	const FLAT := 13.92
	var bare := PackedVector2Array([Vector2(-5.0,64.1),Vector2(-8.0,66.1),Vector2(-11.9,69.1),Vector2(-10.9,70.0),Vector2(-4.8,66.5),Vector2(-.4,74.4),Vector2(.9,73.0),Vector2(-1.2,68.2),Vector2(-3.6,63.9)])
	var soil := SurfaceTool.new()
	soil.begin(Mesh.PRIMITIVE_TRIANGLES)
	var order := Geometry2D.triangulate_polygon(bare)
	for k in range(0,order.size(),3):
		var tri := [bare[order[k]],bare[order[k+1]],bare[order[k+2]]]
		if (tri[1]-tri[0] as Vector2).cross(tri[2]-tri[0])>0.:
			tri.reverse()
		for p: Vector2 in tri:
			soil.set_uv(p)
			soil.add_vertex(at_world(p,FLAT-.02))
	mould(soil,"ShadeLotSoil",part_material("s#5a5038"))
	var plot := PackedVector2Array([Vector2(-3.0,62.75),Vector2(-5.2,64.45),Vector2(-8.0,66.3),Vector2(-10.6,68.4),Vector2(-10.4,69.4),Vector2(-7.,67.4),Vector2(-4.7,66.4),Vector2(-.4,74.3),Vector2(1.2,71.9),Vector2(2.9,69.6),Vector2(-.2,64.4),Vector2(-1.6,63.6)])
	var box := Rect2(plot[0],Vector2.ZERO)
	for p in plot:
		box = box.expand(p)
	var black := [[Vector2(-1.55,64.75),Vector2(-.95,65.35),.36],[Vector2(-.75,65.85),Vector2(.75,67.6),.42]]
	for q: Array in black:
		for k in 8:
			var a: Vector2 = (q[0] as Vector2).lerp(q[1],k/8.)
			var c: Vector2 = (q[0] as Vector2).lerp(q[1],(k+1)/8.)
			span(at_world(a,FLAT+.05+.014*sin(k*2.)),at_world(c,FLAT+.05+.014*sin(k*2.+2.)),q[2],.02,"25282b")
	var spots: Array[Array] = [[],[],[],[]]
	for i in 17000:
		var p := box.position+box.size*Vector2(dice.randf(),dice.randf())
		if not Geometry2D.is_point_in_polygon(p,plot):
			continue
		# 디딤단에서 헛간 쪽으로 난 맨땅과 잡초를 막는 검은 덮개
		if black.any(func(q: Array) -> bool: return Geometry2D.get_closest_point_to_segment(p,q[0],q[1]).distance_to(p)<float(q[2])*.55+.05*sin(i)):
			continue
		if Geometry2D.get_closest_point_to_segment(p,Vector2(-2.4,63.4),Vector2(-1.6,65.2)).distance_to(p)<.42+.12*sin(i):
			continue
		var lush := .60+.55*maxf(-.35,wide_noise(at_world(p,0.),.8))
		var turn := Basis(Vector3.UP,dice.randf()*TAU)*Basis(Vector3.RIGHT,dice.randf_range(-.14,.14))
		spots[i%4].append(Transform3D(turn.scaled(Vector3(1.,lush,1.)*dice.randf_range(.75,1.3)),at_world(p,FLAT-.02)))
	for kind in 4:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 3:
			tuft(tool,Vector3(dice.randf_range(-.06,.06),0,dice.randf_range(-.06,.06)),[.42,.30,.54,.36][kind],.0)
		tool.set_material(grass_skin(kind))
		var items: Array[Transform3D] = []
		items.assign(spots[kind])
		sprig_batch(tool.commit(),items,"ShadeLotGrass",GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for q: Array in [[.0,71.2,.62],[.74,69.6,.55],[1.1,71.4,.5],[-.6,72.6,.42]]:
		var p := Vector2(q[0],q[1])
		var size: float = q[2]
		for k in 3:
			leaf_mass(at_world(p+Vector2.from_angle(k*2.1)*size*.45,FLAT+size*(.75+.25*k)),Vector3(size,size*.8,size)*.75,190,["4f8a35","6da647","3f7a2e","82b557"],.14,.28)

## 흰 관 난간과, 집 쪽의 가장자리. 기둥 아래로는 발목 높이 턱, 위로는 허리 높이 시멘트 담이다.
func stair_edges() -> void:
	var hill_sides: Array[PackedVector3Array] = []
	var last: int = preload("res://world/districts/hillside/LemonBend.gd").LAST
	for record: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json")):
		if record.lane=="piano_lane":
			for k in 2:
				var edge := PackedVector3Array()
				for q: Array in record.rails[k]:
					edge.append(Vector3(q[0],q[2],-q[1]))
				hill_sides.append(edge.slice(last))
	edge_strip(hill_sides[0],.09,.16,false)
	triple_rail(Array(hill_sides[0]),4)
	# 항구 쪽 내리막의 막다른 끝
	triple_rail([at_world(Vector2(11.99,57.75),12.39),at_world(Vector2(11.93,56.95),12.39),at_world(Vector2(11.88,56.15),12.39)])
	var wall_side := hill_sides[1]
	var cut := wall_side.size()
	for i in wall_side.size():
		if -wall_side[i].z>62.3:
			cut = i
			break
	edge_strip(wall_side.slice(0,cut+1),.17,.24,true)
	# 담은 둥근 머리 기둥에서 시작한다.
	var upper := PackedVector3Array([at_world(Vector2(-.98,62.36),wall_side[cut].y-.10)])
	upper.append_array(wall_side.slice(cut))
	edge_strip(upper,.88,.15,true)
	ramp_skin(hill_sides[0],wall_side)

## 굽이 위의 비탈 포장. 볕에 바랜 아스팔트에 가로 이음과 붉은 흙 얼룩이 있다.
func ramp_skin(sea: PackedVector3Array,wall_side: PackedVector3Array) -> void:
	const ACROSS := 16
	const ALONG := 4
	var count := mini(sea.size(),wall_side.size())
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var run := 0.
	var at := func(i: int,t: float,u: float) -> Vector3:
		var p := sea[i].lerp(sea[i+1],t)
		var q := wall_side[i].lerp(wall_side[i+1],t)
		var v := p.lerp(q,-.06+1.12*u)
		return v+Vector3.UP*(.016+.007*wide_noise(v,1.3))
	var tint := func(v: Vector3) -> Color:
		var tone := .235*(1.+.26*wide_noise(v,.9)+.16*wide_noise(v,6.))
		var hue := Color(tone*1.02,tone,tone*.95)
		return hue.lerp(Color(.36,.17,.075),.52*smoothstep(.27,.52,wide_noise(v+Vector3.ONE*31.,2.2)+.22*wide_noise(v,8.)))
	for i in count-1:
		for j in ALONG:
			for k in ACROSS:
				var q := [at.call(i,float(j)/ALONG,float(k)/ACROSS),at.call(i,float(j)/ALONG,(k+1.)/ACROSS),at.call(i,(j+1.)/ALONG,(k+1.)/ACROSS),at.call(i,(j+1.)/ALONG,float(k)/ACROSS)]
				for n: int in [0,1,2,0,2,3] if ((q[1]-q[0]) as Vector3).cross(q[2]-q[0]).y<0. else [0,2,1,0,3,2]:
					tool.set_color(tint.call(q[n]))
					tool.set_uv(Vector2(q[n].x,q[n].z))
					tool.add_vertex(q[n])
		run += wall_side[i].distance_to(wall_side[i+1])
		if run>1.9 and i<count-2:
			run = 0.
			for k in ACROSS:
				span((at.call(i,.5,float(k)/ACROSS) as Vector3)-Vector3.UP*.003,(at.call(i,.5,(k+1.)/ACROSS) as Vector3)-Vector3.UP*.003,.016,.010,"4a443c")
	mould(tool,"ShadeRamp",grit_skin(1.3,.6,.1,.9,"worn_cement",.5))

func edge_strip(line: PackedVector3Array,tall: float,thick: float,crisp: bool) -> void:
	if line.size()<2:
		return
	var plan := []
	var tops := []
	var lows := []
	for p in line:
		plan.append(Vector2(p.x,-p.z))
		tops.append(p.y+tall)
		lows.append(p.y-.9)
	cast_strip(plan,tops,lows,thick,"ShadeKerb",.36,.5,crisp)
