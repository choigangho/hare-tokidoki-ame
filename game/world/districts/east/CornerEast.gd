extends "res://world/districts/east/ShrineCorner.gd"
## 신사 북동쪽 골목에서 동쪽으로 이어지는 길. N033·N032·N031·N030·N028 사진에서 읽었다. 높이와 폭은 추정이다.
## 북쪽은 석축과 골판 울타리, 그 사이로 돌계단 둘. 남쪽은 녹슨 울타리 너머 낮은 기와집, 회벽 이층집, 붉은 골함석 집이다.
## 자리는 tools/world/corner_east.py와 같다.
const EAST_MID := [Vector2(321.8,251.1),Vector2(323.5,251.65),Vector2(325.,252.0),Vector2(326.4,252.45),Vector2(327.8,253.0),Vector2(329.2,253.6),Vector2(330.6,254.05),Vector2(332.,254.4),Vector2(333.5,254.7),Vector2(334.9,255.0),Vector2(336.4,255.4),Vector2(337.8,255.8),Vector2(339.2,256.15),Vector2(340.7,256.5),Vector2(342.2,256.7),Vector2(343.7,256.9),Vector2(345.2,257.1),Vector2(346.7,257.3),Vector2(348.2,257.5)]
const EAST_AT := [321.8,326.,328.,332.,336.,340.,344.,348.4]
const EAST_Y := [23.60,23.66,23.55,23.37,23.42,23.42,23.27,23.54]
const LOW_AT := Vector2(317.69,230.34)
const LOW_U := Vector2(.975,.2235)
const LOW_V := Vector2(-.2235,.975)
const SAPLING := ["5d7f3b","76964c","4b6b31"]
# 사진의 은빛 기와는 볕에서도 푸른빛 도는 짙은 회색이다.
const SLATE_TILE := Color(.095,.108,.130)
const BOARD_DARK := "6#2e241c"

func build_east(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 33
	gear = HareStreetProps.new()
	gear.name = "EastGear"
	add_child(gear)
	east_paving()
	east_walls()
	close("EastWall_")
	east_steps()
	close("EastSteps_")
	east_fences()
	close("EastFence_")
	frame(Vector3(LOW_AT.x,0,-LOW_AT.y),Vector3(LOW_U.x,0,-LOW_U.y))
	low_house()
	close("EastLow_")
	frame(Vector3(340.63,0,-254.26),Vector3(-.9756,0,.2195))
	mortar_house()
	close("EastMortar_")
	frame(Vector3(348.75,0,-256.19),Vector3(-.973,0,.231))
	red_shop()
	# 이층집의 서쪽 면. 낮은 지붕 위로 올라선 짙은 판자벽이다.
	frame(Vector3(332.63,0,-252.46),Vector3(.209,0,.978))
	b(4.63,25.25,.05,9.27,6.1,.10,BOARD_DARK)
	for i in 20:
		b(4.63,28.3+(i+.5)*.105,.05,9.27*(1.-(i+.8)/20.),.11,.10,BOARD_DARK)
	b(4.63,28.0,.12,9.27,.07,.06,"4d3a2d")
	close("EastRed_")
	wall = Transform3D.IDENTITY
	sapling()
	var shapes := {}
	for tint: String in SAPLING:
		shapes[tint] = "leaf"
	finish_cards("EastLeaves",60.,shapes)
	finish_tubes(tubes,12)
	gear.finish()
	close("EastSmall_")

func east_y(x: float) -> float:
	for i in EAST_AT.size()-1:
		if x<=EAST_AT[i+1]:
			return lerpf(EAST_Y[i],EAST_Y[i+1],clampf((x-EAST_AT[i])/(EAST_AT[i+1]-EAST_AT[i]),0.,1.))
	return EAST_Y[-1]

# 가운데 선에서 북쪽으로 d만큼 옮긴 점들. from~to는 EAST_MID의 번호다.
func shifted(d: float,from: int,to: int) -> Array:
	var line := []
	for i in range(from,to+1):
		var u: Vector2 = (EAST_MID[mini(i+1,EAST_MID.size()-1)]-EAST_MID[maxi(i-1,0)]).normalized()
		line.append(EAST_MID[i]+Vector2(-u.y,u.x)*d)
	return line

func over(line: Array,rise: float) -> Array:
	return line.map(func(p: Vector2) -> float: return east_y(p.x)+rise)

func coping(line: Array,rise: float,wide: float,tall: float,tint := "s#a29e92") -> void:
	for i in line.size()-1:
		span(Vector3(line[i].x,east_y(line[i].x)+rise,-line[i].y),Vector3(line[i+1].x,east_y(line[i+1].x)+rise,-line[i+1].y),wide,tall,tint)

func quad3(a: Vector2,c: Vector2,d: Vector2,e: Vector2,rise: float) -> Array:
	var cell := []
	for p: Vector2 in [a,c,d,e]:
		cell.append([Vector3(p.x,east_y(p.x)+rise,-p.y),p*.46])
	return cell

func east_paving() -> void:
	var rows := []
	var south := shifted(-.62,0,18)
	var north := shifted(.70,0,18)
	var run := 0.
	for i in south.size()-1:
		var cell := quad3(south[i],south[i+1],north[i+1],north[i],.03)
		var next: float = run+EAST_MID[i].distance_to(EAST_MID[i+1])
		for k in 4:
			cell[k][1] = Vector2(run if k in [0,3] else next,0. if k<2 else 1.32)*.78
		rows.append(cell)
		run = next
	# 두 계단 사이의 오목한 자리
	rows.append([[Vector3(330.35,23.46,-254.75),Vector2(152.,117.2)],[Vector3(333.35,23.42,-255.3),Vector2(153.3,117.4)],[Vector3(332.9,23.42,-256.5),Vector2(153.1,118.)],[Vector3(329.9,23.46,-255.75),Vector2(151.8,117.6)]])
	lane_tiles(rows,"EastTiles")
	for item: Array in [[-.82,.46,"s#87837a"],[.84,.32,"s#6f6c62"]]:
		var line := shifted(item[0],0,18)
		for i in line.size()-1:
			span(Vector3(line[i].x,east_y(line[i].x)-.10,-line[i].y),Vector3(line[i+1].x,east_y(line[i+1].x)-.10,-line[i+1].y),item[1],.26,item[2])
	# 길 밑과 집 앞의 빈 곳을 메운다.
	for i in range(0,18,3):
		var s := shifted(-1.9,i,i+3)
		var n := shifted(.9,i,i+3)
		n.reverse()
		prism(s+n,21.0,minf(east_y(s[0].x),east_y(s[-1].x))-.13,"s#6b6860")
	grate(Vector3(340.0,east_y(340.)+.05,-256.2),Vector2(-.25,.97),Vector2(.8,.38))
	gear.put("manhole_plain",Transform3D(Basis(Vector3.UP,.25),Vector3(326.2,east_y(326.2)+.032,-252.3)))

func east_walls() -> void:
	# 서쪽: 큰 화강암
	var a := [Vector2(321.30,251.88)]+shifted(.92,1,4)+[Vector2(327.2,254.25),Vector2(326.95,254.9)]
	cut_stones(a,over(a,-.12),over(a,1.72),.14,31,"EastStonesA")
	cement_cap(a,over(a,1.69),.22,.24,"EastCapA")
	# 가운데: 계단 뒤의 노란 막돌. 위에는 시멘트를 얹었다.
	var m := shifted(1.83,4,9)
	cut_stones(m,over(m,-.12),over(m,2.45),.16,32,"EastStonesB",[],true)
	coping(shifted(1.92,4,9),2.56,.42,.24,"s#a8a498")
	# 동쪽 마당 뒤와 앞
	var back := shifted(2.32,9,12)
	granite(back,back.map(func(_p: Vector2) -> float: return 24.45),back.map(func(_p: Vector2) -> float: return 25.35),-1.,.05,2,"EastStonesC")
	var front := shifted(.92,8,12)
	cut_stones(front,over(front,-.12),over(front,1.22),.12,33,"EastStonesD")
	coping(front,1.29,.30,.14,"s#aaa69b")
	var c := shifted(.92,12,17)
	cut_stones(c,over(c,-.12),over(c,1.85),.14,37,"EastStonesE")
	cement_cap(c,over(c,1.82),.20,.24,"EastCapE")
	prism([Vector2(326.6,254.0),Vector2(327.35,253.95),Vector2(328.6,254.35),Vector2(328.2,255.5),Vector2(326.4,254.9)],21.6,24.9,"s#6b6860")
	# 석축 뒤의 흙
	var fills := [[shifted(.96,0,4),shifted(3.1,0,4),25.32],[shifted(2.0,4,9),shifted(3.0,4,9),25.75],[shifted(2.36,9,12),shifted(3.2,9,12),25.3],[shifted(.96,12,17),shifted(3.2,12,17),25.12],[shifted(.96,9,12),shifted(2.34,9,12),24.53]]
	for item: Array in fills:
		var far: Array = item[1].duplicate()
		far.reverse()
		prism(item[0]+far,21.6,item[2],"s#8f8b80" if item[2]<24.6 else "s#5f5b45")

# 한 계단: 발치, 오르는 쪽, 단 수, 아래와 위 높이, 참 길이
func stone_flight(foot: Vector2,up: Vector2,count: int,low: float,top: float,rest: float) -> void:
	var across := Vector2(up.y,-up.x)
	var turn := turn_of(Vector2.ZERO,across)
	var rise := (top-low)/count
	for k in range(1,count+1):
		var y := low+rise*k
		var long := .30 if k<count else rest
		var p := foot+up*((k-1)*.30+long*.5)
		piece(Vector3(p.x,y-.62,-p.y),Vector3(1.0,1.0,long+.02),"s#6f6858",turn)
		# 한 단은 크기와 놓인 각도가 조금씩 다른 화강암 두 장이다. 발 높이는 그대로 둔다.
		var cut := [.36,.62,.50,.44][k%4] as float
		for part: Array in [[-.51,-.51+1.02*cut],[-.51+1.02*cut,.51]]:
			var q: Vector2 = p+across*((part[0]+part[1])*.5)+up*(.024+.008*sin(k*2.3+part[0]*5.))
			var skew := turn*Basis(Vector3.UP,.022*sin(k*3.1+part[1]*7.))
			piece(Vector3(q.x,y-.016-rise*.52,-q.y),Vector3(part[1]-part[0]-.010,rise*1.04,long+.03),["s#7d7364","s#6f675a","s#857b69","s#756e61"][(k*3+int(part[0]>-.5))%4],skew)

	# 오래 밟혀 모가 닳은 화강암 디딤면을 덧씌운다.
	var worn := WornSteps.new(int(foot.x*7.))
	worn.wander = .035
	worn.grime = .55
	var left := -across*.495
	var right := across*.495
	var bend := foot+up*(count-1)*.30
	var last := bend+up*rest
	worn.run([foot+right,foot+left],low-.018,[[bend+right,bend+left,count-1,top-rise-.018],[last+right,last+left,1,top-.018]])
	var node := MeshInstance3D.new()
	node.name = "EastWornSteps"
	node.mesh = worn.mesh()
	var skin := scan_skin("step_granite",1.5,1.0,"a0968a")
	if not skin:
		skin = gen("p_stone_grain",1.4,true,"a79c8a")
		skin.vertex_color_use_as_albedo = true
	node.material_override = skin
	add_child(node)

# 디딤돌 안쪽 틈에 난 작은 풀
func step_weeds(foot: Vector2,up: Vector2,count: int,low: float,top: float) -> void:
	var across := Vector2(up.y,-up.x)
	for k: int in [1,2,3,5,6]:
		var p := foot+up*(k*.30-.05)-across*(.36+.05*sin(k*4.))*signf(across.y)*-1.
		var at := Vector3(p.x,low+(top-low)/count*k,-p.y)
		for i in 16:
			var turn := Basis.from_euler(Vector3(dice.randf_range(-1.2,-.2),dice.randf()*TAU,0))
			card(at+Vector3(dice.randf_range(-.09,.09),dice.randf_range(.01,.07),dice.randf_range(-.07,.07)),Vector3(.022,.045,.006),SAPLING[i%3],turn)

func east_steps() -> void:
	var foot := Vector2(330.50,255.42)
	var up := Vector2(-.940,-.341)
	stone_flight(foot,up,8,23.42,25.34,.95)
	var skirt := [foot+up*3.3+Vector2(.341,-.940)*.52,foot+up*1.6+Vector2(.341,-.940)*.52,foot+up*.0+Vector2(.341,-.940)*.52]
	granite(skirt,[23.4,23.4,23.3],[25.36,24.72,23.72],-1.,.05,3,"EastSkirtA")
	var a := foot+Vector2(.341,-.940)*.40
	var c := a+up*2.5
	gear.pipe([Vector3(a.x,23.5,-a.y),Vector3(a.x,24.55,-a.y),Vector3(c.x,26.28,-c.y),Vector3(c.x,25.3,-c.y)],.020,"34363a",false)
	step_weeds(foot,up,8,23.42,25.34)
	foot = Vector2(332.62,255.86)
	up = Vector2(.968,.252)
	stone_flight(foot,up,5,23.37,24.57,1.0)
	a = foot+up*.1+Vector2(.252,-.968)*.44
	c = foot+up*1.6+Vector2(.252,-.968)*.44
	var line := [Vector3(a.x,24.35,-a.y),Vector3(c.x,25.42,-c.y)]
	gear.pipe([Vector3(a.x,23.45,-a.y),line[0],line[1]],.022,"3c3a38",false)
	var rail := shifted(.92,9,12)
	var tops := [line[1]]
	for p: Vector2 in rail:
		tops.append(Vector3(p.x,east_y(p.x)+1.98,-p.y))
		gear.pipe([Vector3(p.x,east_y(p.x)+1.2,-p.y),Vector3(p.x,east_y(p.x)+1.98,-p.y)],.02,"3c3a38",false)
	gear.pipe(tops,.022,"3c3a38",false)
	# 마당에서 윗집으로 오르는 넓은 돌 세 단
	var at := Vector2(337.2,257.95)
	var turn := turn_of(Vector2.ZERO,Vector2(.966,.26))
	for k in 3:
		piece(Vector3(at.x-.26*k*.28,24.62+k*.24,-at.y-k*.28),Vector3(1.7,.26,.34),["s#a39e92","s#969185","s#aea99c"][k],turn)
	# 윗집 어귀의 나무 기둥과 처마
	for s: float in [-1.05,1.05]:
		piece(Vector3(at.x-.2+s*.966,26.4,-at.y-.75-s*.26),Vector3(.13,2.6,.13),"6f543a",turn)
	piece(Vector3(at.x-.2,27.7,-at.y-.80),Vector3(2.9,.09,1.2),"5b4a3a",turn*Basis(Vector3.RIGHT,.14))
	piece(Vector3(at.x-.2,27.77,-at.y-.80),Vector3(2.95,.05,1.25),"43474b",turn*Basis(Vector3.RIGHT,.14))
	var post := Vector3(335.15,24.3,-256.05)
	var pole := Transform3D(Basis(Vector3.UP,1.871),post)
	gear.put("pole",pole)
	# 모퉁이 전봇대에서 골목을 따라 건너온 전선과 집으로 내린 인입선
	gear.link(CORNER_POLE,pole)
	for item: Array in [[pole,6.15,Vector3(337.75,28.05,-253.75),.10],[pole,5.78,Vector3(337.95,27.95,-253.80),.16],[CORNER_POLE,5.78,Vector3(332.45,28.15,-252.25),.85],[CORNER_POLE,5.30,Vector3(332.47,27.95,-252.05),1.0]]:
		gear.wire(item[0]*Vector3(.22,item[1],0),item[2],item[3],.018)
	for i in 5:
		tube(tubes,post+Vector3.UP*(.75+i*.12),.19,.12,["d8b13a","26282a"][i%2])
	feet.append(post)

func fence_run(line: Array,rise: float,tall: float,tints: Array,back := 0.) -> void:
	for i in line.size()-1:
		var p: Vector2 = line[i]
		var q: Vector2 = line[i+1]
		var turn := turn_of(p,q)
		var y := (east_y(p.x)+east_y(q.x))*.5+rise
		var h := tall+.04*sin(i*2.7)
		var mid := Vector3((p.x+q.x)*.5,y+h*.5,-(p.y+q.y)*.5)+turn.z*back
		piece(mid,Vector3(p.distance_to(q)+.02,h,.03),tints[i%tints.size()],turn)
		piece(mid+Vector3.UP*h*.5,Vector3(p.distance_to(q)+.03,.05,.06),"5d4334",turn)
		var foot := Vector3(p.x,y,-p.y)+turn.z*(back+.04)
		piece(foot+Vector3.UP*h*.5,Vector3(.045,h+.1,.045),"5a3324",turn)

func east_fences() -> void:
	var brown := shifted(.91,0,4)
	# 서쪽 울타리(ShrineCorner.gd)의 끝에서 바로 이어 받는다.
	brown[0] = Vector2(321.3,along(TURN_NORTH,321.3)-.08)
	wave_fence(brown,over(brown,1.86),[1.25,1.30,1.35,1.35,1.35],"EastWave")
	var tan := shifted(2.02,4,8)
	wave_fence(tan,over(tan,2.64),[1.45,1.5,1.5,1.45,1.4],"EastTan","7c6c5d")
	fence_run(shifted(2.42,9,10)+[],1.95,1.25,["6#a08f78"])
	fence_run(shifted(1.0,12,17),1.98,1.30,["4#4b4038","6#aeb0aa","r#b9bdb8","r#c2c5c0","r#b4b8b4"])
	# 남쪽의 녹슨 골판. 아래는 길보다 낮은 마당이다.
	rust_fence(shifted(-.96,0,7),-.35,1.78)

# 녹슨 골함석을 한 장씩 조금씩 어긋나게 세운다.
func rust_fence(line: Array,rise: float,tall: float) -> void:
	var cells := []
	var run := 0.
	for i in line.size()-1:
		var p: Vector2 = line[i]
		var q: Vector2 = line[i+1]
		var n := int(ceil(p.distance_to(q)/.76))
		var out := Vector3(q.y-p.y,0,q.x-p.x).normalized()
		for k in n:
			var a := p.lerp(q,float(k)/n)
			var c := p.lerp(q,float(k+1)/n+.02)
			var top := tall+.035*sin((i*3+k)*2.3)
			var shift := out*.008*(k%2)
			var low := Vector3(a.x,east_y(a.x)+rise,-a.y)+shift
			var end := Vector3(c.x,east_y(c.x)+rise,-c.y)+shift
			var wide := a.distance_to(c)
			var drop := .37*((i*5+k*3)%5)
			cells.append([[low,low+Vector3.UP*top,end+Vector3.UP*(top+.012*cos(i*4.1+k)),end],[Vector2(run,drop+top),Vector2(run,drop),Vector2(run+wide,drop),Vector2(run+wide,drop+top)]])
			run += wide
	sheet(cells,gen("p_fence_rust",1.92,true,"ffffff"),"EastRust")
	# 사진의 녹은 짙은 밤색이 아니라 볕에 바랜 붉은 갈색이다.
	((get_child(-1) as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(1.2,1.24,1.28)

func low_at(u: float,v: float) -> Vector2:
	return LOW_AT+LOW_U*u+LOW_V*v

# 용마루가 u 방향인 맞배지붕과 양쪽 박공. v0과 v1은 벽 자리, out은 처마가 나온 길이다.
func long_roof(u0: float,u1: float,v0: float,v1: float,eave: float,peak: float,out: Vector2,parts: int,board: String,title: String) -> void:
	var mid := (v0+v1)*.5
	var fall := (peak-eave)/(mid-v0)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.,1.]:
		var reach := (mid-v0)+(out.x if side<0. else out.y)
		var z_low := -(mid+side*reach)
		var y_low := peak-fall*reach
		var slope := Vector2(reach,fall*reach).length()
		var long := u1-u0+.7
		pantiles(tool,wall*Vector3(u0-.35,peak+.10,-mid),wall.basis*Vector3.RIGHT,wall.basis*Vector3(0,-fall,-side).normalized(),long,slope,parts,PackedVector2Array(),SLATE_TILE,.45)
		var turn := wall.basis*Basis(Vector3.RIGHT,-side*atan(fall))
		var middle := Vector3((u0+u1)*.5,(y_low+peak)*.5,(z_low-mid)*.5)
		piece(wall*(middle+Vector3.UP*.03),Vector3(long,.10,slope),"5a4a3c",turn)
		b((u0+u1)*.5,y_low+.02,z_low,long,.13,.05,"4a3b30")
	tiled(tool,title)
	# 용마루와 끝 기와
	b((u0+u1)*.5,peak+.20,-mid,u1-u0+.74,.20,.24,"34383b")
	b((u0+u1)*.5,peak+.33,-mid,u1-u0+.78,.07,.15,"3d4145")
	for u: float in [u0-.36,u1+.36]:
		b(u,peak+.27,-mid,.10,.36,.34,"2f3336")
	for u: float in [u0,u1]:
		for i in 9:
			var h := (peak-eave)/9.
			b(u,eave+(i+.5)*h,-mid,.10,h+.01,(v1-v0)*(1.-(i+.45)/9.),board)

func low_house() -> void:
	var plaster := "2#a89e8a"
	# 남쪽 채
	prism([low_at(.12,.12),low_at(15.4,.12),low_at(15.4,10.3),low_at(.12,10.3)],20.2,24.85,plaster)
	long_roof(.12,15.4,.12,10.3,24.85,27.75,Vector2(.55,.6),4,plaster,"EastRoofSouth")
	# 길 쪽 채
	prism([low_at(9.6,9.6),low_at(18.5,9.6),low_at(18.5,17.2),low_at(9.6,17.2)],20.6,24.25,BOARD_DARK)
	long_roof(9.6,18.5,9.6,17.2,24.25,26.95,Vector2(.45,.35),6,BOARD_DARK,"EastRoofNorth")
	# 지붕에 덧댄 푸른 함석과 연통
	var fall := (26.95-24.25)/3.8
	piece(wall*Vector3(12.9,26.95-fall*2.75+.21,-16.15),Vector3(1.9,.03,2.0),"6#3a404c",wall.basis*Basis(Vector3.RIGHT,-atan(fall)))
	for u: float in [10.1,14.75]:
		pipe_at([Vector3(u,24.0,-17.3),Vector3(u,26.0,-17.3)],.055,"b5b8b6")
		tube(tubes,wall*Vector3(u,26.08,-17.3),.09,.12,"9ea19f")
	# 텃밭을 보는 박공벽. 짙은 판자와 창 하나
	b(9.52,22.3,-13.4,.06,.7,7.7,"s#8a8679")
	b(9.50,23.35,-12.6,.07,.9,1.3,"8c8e88")
	b(9.47,23.35,-12.6,.05,.78,1.16,"46504e")
	b(9.45,23.35,-12.6,.05,.8,.04,"8c8e88")
	# 텃밭을 보는 남쪽 채의 툇마루와 미닫이. 함석 차양을 달았다.
	b(4.2,22.35,-10.38,7.9,.5,.14,"s#8a8679")
	for i in 4:
		var u := 1.0+i*1.72
		b(u+.86,23.55,-10.36,1.66,1.86,.06,"6b5138")
		for k in 2:
			b(u+.45+k*.82,23.75,-10.40,.72,1.25,.05,"7f8a84" if (i+k)%3 else "c9c2ae")
		b(u+.86,23.0,-10.40,1.6,.45,.05,"7a5d40")
	b(4.2,22.62,-10.75,7.2,.07,.75,"8b7355")
	piece(wall*Vector3(4.2,24.66,-11.0),Vector3(7.8,.04,1.5),"6#b7bab4",wall.basis*Basis(Vector3.RIGHT,-.16))
	for u: float in [.6,4.2,7.7]:
		b(u,23.45,-11.55,.07,2.3,.07,"6b5a45")
	b(7.0,23.9,-10.44,.5,.4,.12,"c9cbc6")
	hang("bucket",2.0,22.68,-10.8,"4a86b4")
	# 남쪽 길을 보는 면: 옛 계단 위의 문과 창
	b(8.6,23.55,.10,1.5,2.15,.08,"5b4630")
	for k in 2:
		b(8.25+k*.70,23.55,.15,.62,1.95,.04,"3f3a30")
		for j in 4:
			b(8.02+k*.70+j*.155,23.55,.18,.03,1.9,.03,"7b6143")
	piece(wall*Vector3(8.6,24.80,.45),Vector3(2.1,.05,.8),"6#5f6a6c",wall.basis*Basis(Vector3.RIGHT,.2))
	for u: float in [2.4,5.2,12.4]:
		tin_window(u,23.6,.06,1.5,1.05)
	b(7.7,21.0,.06,15.2,1.3,.12,"s#8a8679")
	# 동북쪽 귀퉁이의 낮은 곁채. 길에서 손이 닿을 듯한 처마다.
	var lean := .30
	for i in 4:
		b(16.9,25.0+i*.17,-17.55+i*.28,3.3,.18,2.3-i*.56,"6#8d8d84")
	b(16.9,23.9,-17.60,3.3,2.1,2.4,"6#8d8d84")
	piece(wall*Vector3(16.9,25.42,-17.70),Vector3(3.7,.08,2.1),"4a3b30",wall.basis*Basis(Vector3.RIGHT,-lean))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var down := Vector3(0,-sin(lean),-cos(lean))
	pantiles(tool,wall*(Vector3(15.04,25.47,-17.70)-down*1.03),wall.basis*Vector3.RIGHT,wall.basis*down,3.72,2.10,6,PackedVector2Array(),SLATE_TILE,.45)
	tiled(tool,"EastLeanRoof")
	torn_eave()
	# 앞뜰과 텃밭 쪽 바닥
	prism([low_at(7.6,10.2),low_at(9.8,10.2),low_at(9.8,17.4),low_at(7.6,17.4)],20.6,22.08,"s#5a5040")
	prism([low_at(8.3,16.9),low_at(18.6,16.9),low_at(18.6,18.9),low_at(8.3,18.9)],20.8,22.3,"s#6b6860")

# 곁채 처마 끝에 덧댄 흰 골함석. 끝이 삭아 들쭉날쭉하고 못 자리마다 녹이 번졌다.
func torn_eave() -> void:
	const PITCH := .076
	var noise := FastNoiseLite.new()
	noise.seed = 31
	noise.frequency = 1.
	var cells := []
	var n := int(3.8/PITCH*6.)
	var at := func(i: int,j: int) -> Array:
		var x := 15.0+3.8*i/n
		# 겹친 판의 이음매마다 끝선이 달라지고, 삭은 자리는 깊게 파인다.
		var plate := floorf((x-15.)/.66)
		var reach := .40+.05*sin(plate*2.6)+.035*noise.get_noise_1d(x*9.)-.22*smoothstep(.28,.5,noise.get_noise_1d(x*2.3+40.))
		var s := reach*j/4.
		var spot := Vector3(x,25.115-s*.42+.009*cos((x-15.)/PITCH*TAU)+.004*fposmod(plate,2.),-18.58-s*.90)
		var rust := clampf(smoothstep(.05,.5,noise.get_noise_2d(x*3.,s*6.))*.7+smoothstep(.55,1.,j/4.)*.35*(.6+noise.get_noise_1d(x*7.)),0.,.85)
		var tone := .92+.12*noise.get_noise_2d(x*1.5,s*2.+9.)-.10*fposmod(plate,2.)
		return [spot,Vector2(x,s),Color(tone,tone,tone*.98).lerp(Color(.47,.30,.20),rust)]
	for i in n:
		for j in 4:
			var ring := [at.call(i,j),at.call(i+1,j),at.call(i+1,j+1),at.call(i,j+1)]
			cells.append([ring.map(func(q: Array) -> Vector3: return q[0]),ring.map(func(q: Array) -> Vector2: return q[1]),ring.map(func(q: Array) -> Color: return q[2])])
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("c9c8c2")
	skin.roughness = .55
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	sheet(cells,skin,"EastTornEave")

# 거친 뿜칠 벽에 앉은 때. 아래층은 밑동과 턱 밑이 검고, 가로 이음매가 한 자 반마다 지난다.
func dirty_stucco(long: float,low: float,high: float,z: float) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 30
	noise.frequency = .5
	var tone := func(x: float,y: float) -> Color:
		var drip := maxf(0.,noise.get_noise_2d(x*5.,y*.5))
		var dark := .30*smoothstep(.9,0.,y-low)+.42*drip*smoothstep(1.6,0.,high-y)+.22*maxf(0.,noise.get_noise_2d(x*1.6+50.,y*1.6))
		return Color(1.-dark,1.-dark*.97,1.-dark*.92)
	var cells := []
	const STEP := .2
	var across := int(ceil(long/STEP))
	var up := int(ceil((high-low)/STEP))
	for i in across:
		for j in up:
			var x0 := long*i/across
			var x1 := long*(i+1)/across
			var y0 := lerpf(low,high,float(j)/up)
			var y1 := lerpf(low,high,float(j+1)/up)
			cells.append([[Vector3(x0,y0,z),Vector3(x1,y0,z),Vector3(x1,y1,z),Vector3(x0,y1,z)],[Vector2(x0,-y0),Vector2(x1,-y0),Vector2(x1,-y1),Vector2(x0,-y1)],[tone.call(x0,y0),tone.call(x1,y0),tone.call(x1,y1),tone.call(x0,y1)]])
	var skin := scan_skin("pebbledash",1.6,1.3,"a89d8c")
	if not skin:
		skin = gen("p_conc_pebbled",1.2,true,"a89d8c")
		skin.vertex_color_use_as_albedo = true
	sheet(cells,skin,"EastStucco")
	for k in range(1,int((high-low)/.46)):
		b(long*.5,low+k*.46,z+.001,long,.010,.006,"6d6558")

# 회벽 이층집의 길 쪽 면. x는 동쪽 끝에서 서쪽으로
func mortar_house() -> void:
	const L := 8.2
	b(L*.5,24.6,.05,L,4.7,.10,STAINED)
	dirty_stucco(L,22.3,26.94,.104)
	# 위층은 누런 흙벽 사이로 짙은 기둥과 인방이 드러난다.
	b(L*.5,27.50,.05,L,1.40,.10,"2#a48b60")
	for i in 9:
		b(.06+i*(L-.12)/8.,27.50,.09,.11,1.40,.06,"3a2c22")
	for y: float in [26.86,28.14]:
		b(L*.5,y,.09,L,.12,.07,"3a2c22")
	for x: float in [1.6,4.1,6.6]:
		b(x,27.45,.12,1.7,1.0,.07,"6a4b30")
		b(x,27.45,.16,1.56,.86,.03,"3d4744")
		b(x,27.45,.18,.05,.86,.03,"6a4b30")
	b(L*.5,22.95,.12,L,1.1,.14,"s#87837a")
	# 위아래층 사이의 녹슨 물받이와 턱
	b(L*.5,26.12,.24,L+.05,.07,.40,"8f8b80")
	b(L*.5,26.02,.44,L+.05,.09,.09,"57302a")
	# 유리문과 창
	b(1.95,24.55,.12,1.62,2.12,.08,"6a4b30")
	b(1.95,24.90,.17,1.36,1.22,.03,"56605c")
	b(1.95,24.02,.17,1.36,.52,.03,"b59a6c")
	b(1.95,25.80,.15,1.6,.30,.05,"4c5653")
	for x: float in [1.95,1.27,2.63]:
		b(x,24.55,.19,.05,2.05,.04,"7d5a39")
	for item: Array in [[.55,25.05,.62,.52],[3.55,25.15,.72,.50],[5.05,25.05,1.35,.55],[6.75,24.95,.9,.7]]:
		b(item[0],item[1],.12,item[2]+.12,item[3]+.12,.07,"6a4b30")
		b(item[0],item[1],.16,item[2],item[3],.03,"58635f")
		b(item[0],item[1],.18,.045,item[3],.03,"6a4b30")
	# 급탕기와 배관, 마름모 살
	b(5.35,24.35,.27,.42,.62,.28,"d9d9d2")
	b(5.35,24.42,.42,.20,.10,.02,"a9aaa5")
	for i in 3:
		pipe_at([Vector3(5.22+i*.12,24.05,.26),Vector3(5.22+i*.12,23.65,.24),Vector3(5.5+i*.10,23.5,.16)],.016,["e2ddcf","4e5a66","c9c4b4"][i])
	for i in 7:
		piece(wall*Vector3(6.05+i*.02,24.3,.20),Vector3(.022,1.35,.02),"8a5b38",wall.basis*Basis(Vector3.BACK,.5-i*.03))
		piece(wall*Vector3(6.05+i*.02,23.8+i*.17,.21),Vector3(.75,.022,.02),"8a5b38",wall.basis*Basis(Vector3.BACK,.35))
	pipe_at([Vector3(4.55,28.0,.16),Vector3(4.55,23.4,.16)],.045,"cfcabd")
	pipe_at([Vector3(7.7,28.0,.16),Vector3(7.7,23.4,.16)],.04,"b7b2a4")
	hang("meter_dial",4.1,24.5,.14)
	# 문 앞 받침돌과 파란 화분 상자
	b(1.95,23.42,.42,1.5,.16,.55,"s#908c81")
	b(3.35,23.62,.40,.30,.62,.34,"s#6c6f70")
	b(7.0,23.45,.45,2.0,.30,.42,"s#55524c")
	for i in 3:
		b(6.35+i*.62,23.70,.45,.54,.18,.32,"2f6fa8")
		for k in 26:
			card(wall*Vector3(6.12+i*.62+dice.randf()*.46,23.80+dice.randf()*.16,.33+dice.randf()*.24),Vector3(.03,.10,.006),["4f7a38","6a9148"][k%2],Basis.from_euler(Vector3(dice.randf_range(-.6,.6),dice.randf()*TAU,0)))
	for x: float in [1.4,2.5,3.35,6.3,7.0,7.7]:
		feet.append(wall*Vector3(x,23.4,.5))

# 좁은 골이 진 세로 판. 골은 가는 검은 줄로 낸다.
func siding(x0: float,x1: float,y0: float,y1: float,z: float,tint: String) -> void:
	b((x0+x1)*.5,(y0+y1)*.5,z,x1-x0,y1-y0,.10,tint)
	for i in range(1,int((x1-x0)/.19)):
		b(x0+i*.19,(y0+y1)*.5,z+.051,.010,y1-y0,.004,"352b28")

# 붉은 골함석 단층집 앞면. 뒤로 회색 골판 이층이 올라선다. x는 동쪽 끝에서 서쪽으로
func red_shop() -> void:
	const L := 8.35
	const SIDING := "2#7d665c"
	const DARK := "2f2a28"
	siding(0.,L,22.95,25.42,.05,SIDING)
	siding(0.,L,26.25,27.65,.05,"2#8d857a")
	b(L*.5,22.9,.10,L,1.0,.16,"s#77736a")
	# 창과 문 위로 한 뼘 나온 이마벽. 아래 끝에 검은 띠가 돈다.
	siding(0.,L,25.42,26.20,.17,SIDING)
	b(L*.5,25.40,.14,L+.02,.05,.24,DARK)
	# 단층 지붕의 앞 끝과 물받이
	piece(wall*Vector3(L*.5,26.30,.30),Vector3(L+.2,.05,.95),"6#5a453f",wall.basis*Basis(Vector3.RIGHT,.12))
	pipe_at([Vector3(-.05,26.17,.80),Vector3(L+.05,26.17,.80)],.055,"6b4a42")
	# 푸른 커튼이 비치는 넓은 창
	b(3.45,24.52,.12,2.36,1.44,.08,DARK)
	for k in 2:
		b(2.88+k*1.14,24.52,.165,1.06,1.30,.02,"2c4450")
		# 커튼 주름과 바랜 얼룩
		for i in 9:
			b(2.42+k*1.14+i*.115,24.52,.178,.035+.03*float(i%3==0),1.28,.008,["35525f","263c48","426070"][(i*2+k)%3])
		b(2.88+k*1.14,24.52,.19,.035,.02,.02,"8d8f8c")
	for x: float in [2.31,3.45,4.59]:
		b(x,24.52,.19,.045,1.40,.04,"4a3f38")
	for y: float in [23.84,25.20]:
		b(3.45,y,.19,2.32,.045,.04,"4a3f38")
	b(3.45,23.76,.20,2.52,.06,.20,DARK)
	# 문간: 회벽 윗부분과 유리 미닫이 두 짝
	b(5.85,24.42,.115,1.72,2.00,.03,DARK)
	b(5.85,25.19,.12,1.72,.38,.05,"2#6d6a5f")
	for k in 2:
		b(5.44+k*.82,24.18,.14,.78,1.54,.02,"56605c")
		for x: float in [-.37,-.13,.12,.37]:
			b(5.44+k*.82+x,24.18,.165,.055 if absf(x)>.3 else .03,1.56,.035,"4b3a30")
		for y: float in [23.42,24.02,24.94]:
			b(5.44+k*.82,y,.165,.78,.07 if y<24.9 else .05,.035,"4b3a30")
	b(5.85,23.36,.36,1.8,.14,.52,"s#908c81")
	# 문 옆의 소화기함과 꽃 한 단지
	b(4.82,24.45,.17,.13,.62,.12,"7a3e30")
	b(4.82,24.83,.18,.16,.05,.15,"68362b")
	b(7.45,23.98,.26,1.05,.05,.30,"4a4038")
	for x: float in [7.05,7.85]:
		b(x,23.70,.22,.05,.55,.20,"4a4038")
	tube(tubes,wall*Vector3(7.30,24.09,.27),.065,.16,"b9b6ad")
	for i in 34:
		var up := Vector3(dice.randf_range(-.14,.14),dice.randf_range(.0,.24),dice.randf_range(-.10,.10))
		card(wall*(Vector3(7.30,24.18,.27)+up),Vector3(.035,.035,.006) if i%2 else Vector3(.02,.07,.006),"e9e7de" if i%2 else "5d7f3b",Basis.from_euler(Vector3(dice.randf_range(-.8,.4),dice.randf()*TAU,0)))
	b(7.45,24.75,.12,.95,.75,.07,DARK)
	b(7.45,24.75,.16,.82,.62,.03,"55625e")
	# 튀어나온 회색 창고
	b(1.05,24.55,.38,.86,2.5,.62,"6#6e6f70")
	b(1.05,25.86,.40,.95,.05,.74,"57595a")
	hang("meter_box",6.84,24.95,.10,"4f625c")
	pipe_at([Vector3(8.2,26.1,.14),Vector3(8.2,23.4,.14)],.04,"9f6a55")
	for x: float in [.7,1.1,1.5,5.2,6.3]:
		feet.append(wall*Vector3(x,23.4,.42))

# 울타리 너머로 자란 어린 나무
func sapling() -> void:
	var root := Vector3(325.75,22.2,-250.65)
	for i in 4:
		var way := Vector3(dice.randf_range(-.5,.5),1.,dice.randf_range(-.35,.35))
		var tip := root+Vector3(way.x*1.3,3.05+dice.randf()*.65,way.z*1.3)
		span(root,tip,.017,.017,"6a5a42")
		# 줄기 위쪽에서 잔가지가 갈라지고 잎은 가지를 따라 붙는다.
		for j in 9:
			var from := root.lerp(tip,.48+j*.062)
			var out := Vector3(dice.randf_range(-1.,1.),dice.randf_range(.2,1.),dice.randf_range(-1.,1.)).normalized()*dice.randf_range(.25,.52)
			span(from,from+out,.007,.007,"6a5a42")
			for k in 22:
				var p := from+out*dice.randf_range(.15,1.08)+Vector3(dice.randf_range(-.06,.06),dice.randf_range(-.06,.05),dice.randf_range(-.06,.06))
				card(p,Vector3(.026,.058,.006),SAPLING[k%3],Basis.from_euler(Vector3(dice.randf_range(-1.5,.3),dice.randf()*TAU,dice.randf_range(-.5,.5))))
