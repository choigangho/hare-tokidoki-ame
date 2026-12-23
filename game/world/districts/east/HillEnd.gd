extends "res://world/districts/east/GateLane.gd"
## 위 골목 동쪽 끝의 돌계단 어귀. N094·N097 사진에서 읽었고 걷는 범위 밖(N089·N083)은 보이는 면만 맞췄다. 높이는 추정이다.
## 석축 모서리에서 북쪽 집 마당으로 스물두 단이 오르고, 그 동쪽은 높은 석축, 맞은편은 콘크리트 창고집의 옆면이다.
## 자리는 tools/world/hill_end.py와 같다.
## 아파트 비탈에서 내려오는 어귀의 비탈. 위 북·남, 아래 북·남 차례이고 높이까지 hill_end.py의 RAMP와 같다.
const RAMP := [Vector3(342.43,14.365,-181.25),Vector3(342.86,14.365,-179.0),Vector3(345.70,13.14,-181.42),Vector3(345.70,13.14,-179.41)]
const RISE_FOOT := Vector2(344.95,182.35)
const RISE_UP := Vector2(-.286,.958)
const RISE_COUNT := 22
const RISE_RUN := .27
const RISE_LOW := 13.14
const RISE_TOP := 16.98
const HIGH_LINE_E := [Vector2(345.85,182.75),Vector2(346.75,183.8),Vector2(348.72,184.85),Vector2(350.1,185.65),Vector2(351.45,186.38),Vector2(352.8,187.02),Vector2(354.2,187.65),Vector2(355.6,188.28),Vector2(357.0,188.85),Vector2(358.6,189.2),Vector2(360.6,189.65)]
const HIGH_LOW_E := [13.0, 12.9, 13.05, 13.2, 13.2, 13.0, 12.85, 12.7, 12.6, 12.4, 12.1]
const HIGH_TOP_E := [16.35, 16.35, 16.35, 16.33, 16.25, 16.1, 15.95, 15.75, 15.5, 15.2, 14.9]
## 아래로 내려가는 돌계단(LN017)의 가운데 선과 높이
const DOWN_LINE := [Vector3(346.2,13.05,-179.9),Vector3(347.0,12.5,-178.6),Vector3(347.8,11.8,-177.4),Vector3(348.6,11.2,-176.0),Vector3(349.2,10.7,-174.6),Vector3(349.7,10.2,-173.2),Vector3(350.6,9.4,-170.6),Vector3(351.6,8.7,-167.8)]

func build_hill_end(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 94
	gear = HareStreetProps.new()
	gear.name = "HillEndGear"
	add_child(gear)
	corner_stones()
	rise_steps()
	close("HillEndSteps_")
	bank_stones()
	close("HillEndWall_")
	fill_gaps()
	close("HillEndFill_")
	half_slope()
	dark_road()
	close("HillEndSlope_")
	store_front()
	# 창고집의 골목 쪽 옆면. x는 북동 모서리에서 서쪽으로
	frame(Vector3(354.92,0,-183.67),Vector3(-.952,0,.306))
	store_side()
	close("HillEndStore_")
	wall = Transform3D.IDENTITY
	finish_tubes(tubes,12)
	gear.finish()
	close("HillEndSmall_")

func rise_at(a: float,s: float) -> Vector2:
	return RISE_FOOT+Vector2(.958,.286)*a+RISE_UP*s

# 옛 석축(LaneEnd.gd) 앞에 밝은 자연석 면을 덧대고 계단 모서리까지 잇는다.
func corner_stones() -> void:
	var skin := gen("p_stone_yatsumi",2.5,true,"c6c8c5")
	skin.normal_scale = 1.5
	var line := [Vector2(338.92,179.18),Vector2(340.52,180.12),Vector2(342.2,180.80),Vector2(343.25,181.12),rise_at(-.93,-.18),rise_at(-.93,2.4),rise_at(-.93,5.9)]
	var low := [14.7,14.55,14.15,13.4,12.9,14.5,16.2]
	var top := [16.75,16.65,16.42,16.42,16.42,16.75,17.35]
	var cells := []
	var run := 0.
	for i in line.size()-1:
		var from := wall_edge(line,low,top,i)
		var to := wall_edge(line,low,top,i+1)
		var next: float = run+(line[i] as Vector2).distance_to(line[i+1])
		cells.append([[from[0],to[0],to[1],from[1]],[Vector2(run,-low[i]),Vector2(next,-low[i+1]),Vector2(next,-top[i+1]),Vector2(run,-top[i])]])
		run = next
	cells = turned(cells)
	# 꺾인 자리에서 빛도 꺾이도록 앞면, 비스듬한 면, 계단 쪽을 따로 만든다.
	sheet(cells.slice(0,3),skin,"HillCorner")
	sheet(cells.slice(3,4),skin,"HillCornerTurn")
	sheet(cells.slice(4),skin,"HillCornerSide")
	for i in range(2,line.size()-1):
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var y := (top[i]+top[i+1]) as float*.5
		var turn := turn_of(a,c)
		var m := Vector3((a.x+c.x)*.5,0,-(a.y+c.y)*.5)-turn.z*.20
		piece(m+Vector3.UP*((12.6+y)*.5),Vector3(a.distance_to(c)+.05,y-12.6,.36),"s#77736a",turn)
		span(Vector3(a.x,top[i]+.38,-a.y)-turn.z*.16,Vector3(c.x,top[i+1]+.38,-c.y)-turn.z*.16,.34,.78,"s#a09c90")
	quoin_stones(line,low,top,4)

# 모서리돌. 사진처럼 다듬은 돌이 벽과 한 면으로 물리므로 벽에 붙는 얇은 면으로 그린다. 돌 바깥은 비친다.
func quoin_stones(line: Array,low: Array,top: Array,turn: int) -> void:
	const HALF := .85
	const TALL := 3.42
	var skin := cutout("p_stone_quoin","c9cac6",1.5)
	for side in 2:
		var other := turn-1+side*2
		var part := HALF/(line[turn] as Vector2).distance_to(line[other])
		var corner := wall_edge(line,low,top,turn,.006)
		var far := wall_edge(line,low,top,other,.006)
		var ends := [corner,[corner[0].lerp(far[0],part),corner[1].lerp(far[1],part)]]
		if side==0:
			ends.reverse()
		var u := side*.5
		var v := func(p: Vector3) -> float: return (top[turn]-p.y)/TALL
		sheet(turned([[[ends[0][0],ends[1][0],ends[1][1],ends[0][1]],
			[Vector2(u,v.call(ends[0][0])),Vector2(u+.5,v.call(ends[1][0])),Vector2(u+.5,v.call(ends[1][1])),Vector2(u,v.call(ends[0][1]))]]]),skin,"HillQuoin")

# 아래로 갈수록 앞으로 나오는 벽의 한 자리를 아래, 위 차례로 돌려준다. 꺾인 자리는 두 면이 만나는 데까지 나와 틈이 없다.
func wall_edge(line: Array,low: Array,top: Array,i: int,out := 0.) -> Array:
	var before := ((line[maxi(i,1)]-line[maxi(i,1)-1]) as Vector2).normalized()
	var after := ((line[mini(i+1,line.size()-1)]-line[mini(i+1,line.size()-1)-1]) as Vector2).normalized()
	var n := Vector2(before.y,-before.x)
	var m := Vector2(after.y,-after.x)
	var miter := (n+m)/(1.+n.dot(m))
	var foot: Vector2 = line[i]+miter*(.14+out)
	var head: Vector2 = line[i]+miter*out
	return [Vector3(foot.x,low[i],-foot.y),Vector3(head.x,top[i],-head.y)]

func rise_steps() -> void:
	var turn := turn_of(Vector2.ZERO,Vector2(.958,.286))
	var rise := (RISE_TOP-RISE_LOW)/RISE_COUNT
	for k in range(1,RISE_COUNT+1):
		var y := RISE_LOW+rise*k
		var long := RISE_RUN if k<RISE_COUNT else .75
		var p := rise_at(0.,(k-1)*RISE_RUN+long*.5)
		piece(Vector3(p.x,y-.45,-p.y),Vector3(1.66,.90,long+.02),["s#8c897f","s#838076"][k%2],turn)
		piece(Vector3(p.x,y-.018,-p.y),Vector3(1.64,.05,long+.035),"s#9c998f",turn)
	var foot := rise_at(0.,-.35)
	piece(Vector3(foot.x,RISE_LOW-.42,-foot.y),Vector3(1.9,.86,.8),"s#75736b",turn)
	# 오른쪽 담: 아래는 막돌, 위는 계단을 따라 꺾이는 시멘트
	side_wall()
	# 왼쪽 흰 손잡이와 오른쪽의 굵은 물받이 관
	var low := rise_at(-.62,.35)
	var high := rise_at(-.62,RISE_COUNT*RISE_RUN)
	var from := Vector3(low.x,RISE_LOW+.2,-low.y)
	var to := Vector3(high.x,RISE_TOP,-high.y)
	for t: float in [0.,.33,.66,1.]:
		var p := from.lerp(to,t)
		gear.pipe([p,p+Vector3.UP*.88],.021,"d9dad6",false)
	gear.pipe([from+Vector3.UP*.88,to+Vector3.UP*.88],.024,"d9dad6",false)
	var a := rise_at(.74,.05)
	var c := rise_at(.74,RISE_COUNT*RISE_RUN)
	gear.pipe([Vector3(a.x,RISE_LOW+.27,-a.y),Vector3(c.x,RISE_TOP+.10,-c.y)],.055,"a9b0b2",false)

# 계단 오른쪽 담. 아래는 막돌, 위는 물때 낀 시멘트이고 윗면이 계단과 나란히 오른다.
func side_wall() -> void:
	var slope := (RISE_TOP-RISE_LOW)/(RISE_COUNT*RISE_RUN)
	var stone := gen("p_stone_aged",2.4,true,"c9c2b2")
	stone.normal_scale = 1.3
	var cement := gen("p_block_stained",2.4,true,"c4c5c0")
	var level := func(s: float) -> float: return RISE_LOW+slope*maxf(s,0.)
	# 길 쪽 끝, 계단을 보는 면, 안쪽 끝을 한 줄로 두른다.
	var line := [rise_at(1.20,-.02),rise_at(.86,-.02),rise_at(.86,2.1),rise_at(.86,4.2),rise_at(.86,6.4)]
	var at_s := [0.,0.,2.1,4.2,6.4]
	var foot := at_s.map(func(s: float) -> float: return level.call(s)-.5)
	var seam := at_s.map(func(s: float) -> float: return level.call(s)+1.25)
	var head := at_s.map(func(s: float) -> float: return level.call(s)+2.35)
	strip_sheet(line,foot,seam,-1.,.05,stone,"HillSideStone")
	strip_sheet(line,seam,head,-1.,0.,cement,"HillSideWall")
	for i in range(1,line.size()-1):
		var a: Vector2 = line[i]+(RISE_UP*.05 if i==1 else Vector2.ZERO)
		var c: Vector2 = line[i+1]
		var back := rise_at(1.18,0.)-rise_at(.88,0.)
		prism([a+back*.05,a+back,c+back,c+back*.05],RISE_LOW-.5,head[i]-.02,"s#7f7d74")
		span(Vector3(a.x,head[i],-a.y)+Vector3(back.x,0,-back.y)*.5-(Vector3(RISE_UP.x,slope,-RISE_UP.y)*.12 if i==1 else Vector3.ZERO),Vector3(c.x,head[i+1],-c.y)+Vector3(back.x,0,-back.y)*.5,.40,.08,"s#8b8a82")

# 위 골목이 창고집 뒤로 돌아 나가는 길의 어두운 아스팔트. 걷는 바닥의 높이를 그대로 따른다.
func dark_road() -> void:
	var near := [Vector2(345.95,182.72),Vector2(346.85,183.72),Vector2(348.8,184.76),Vector2(350.18,185.54),Vector2(351.52,186.26),Vector2(352.88,186.9),Vector2(354.28,187.53),Vector2(355.68,188.16)]
	var far := [Vector2(347.85,181.85),Vector2(348.55,182.55),Vector2(349.65,183.35),Vector2(350.75,184.3),Vector2(352.1,184.9),Vector2(353.45,185.5),Vector2(354.82,186.1),Vector2(356.2,186.7)]
	carpet(near,far,gen("p_asphalt_worn",1.6,true,"d6d9dc"),"HillRoad")
	# 계단 앞 참은 바랜 시멘트
	carpet([Vector2(345.68,182.8),Vector2(347.9,181.9)],[Vector2(345.72,178.35),Vector2(347.6,179.35)],gen("p_conc_rough",2.4,true,"a9a8a2"),"HillLanding",.045)

# 걷는 바닥 위에 얇게 깐다. 두 줄은 길의 양쪽 가장자리다.
func carpet(near: Array,far: Array,mat: Material,title: String,lift := .020) -> void:
	var cells := []
	for i in near.size()-1:
		for k in 4:
			for j in 6:
				var pts := []
				for q: Vector2 in [Vector2(k,j),Vector2(k+1,j),Vector2(k+1,j+1),Vector2(k,j+1)]:
					var t := q.x/4.
					pts.append((near[i] as Vector2).lerp(near[i+1],t).lerp((far[i] as Vector2).lerp(far[i+1],t),q.y/6.))
				var spots := pts.map(func(p: Vector2) -> Vector3: return Vector3(p.x,level_of.call(Vector2(p.x,-p.y))+lift,-p.y))
				if spots.all(func(v: Vector3) -> bool: return is_finite(v.y)):
					cells.append([spots,pts])
	if cells:
		sheet(cells,mat,title)

# 창고집 앞면에 덧바른 낡은 시멘트. LaneEnd.gd의 창과 가림천은 이 면보다 앞에 있다.
func store_front() -> void:
	frame(Vector3(348.95,0,-181.65),Vector3(2.8,0,8.7)/9.14)
	var skin := gen("p_mortar_old",3.1,true,"a4a5a2")
	var face := func(y0: float,y1: float) -> Array:
		return [[Vector3(-.1,y0,.127),Vector3(9.3,y0,.127),Vector3(9.3,y1,.127),Vector3(-.1,y1,.127)],[Vector2(0,-y0),Vector2(9.4,-y0),Vector2(9.4,-y1),Vector2(0,-y1)]]
	sheet(turned([face.call(9.6,17.1)]),skin,"HillStoreFront")
	wall = Transform3D.IDENTITY

func bank_stones() -> void:
	var skin := gen("p_stone_aged",2.4,true,"8f8d86")
	skin.normal_scale = 1.4
	strip_sheet(HIGH_LINE_E,HIGH_LOW_E,HIGH_TOP_E,-1.,.30,skin,"HillBank")
	for i in HIGH_LINE_E.size()-1:
		var a: Vector2 = HIGH_LINE_E[i]
		var c: Vector2 = HIGH_LINE_E[i+1]
		var n := Vector2(-(c-a).y,(c-a).x).normalized()
		if i>0:
			prism([a,a+n*1.3,c+n*1.3,c],12.0,minf(HIGH_TOP_E[i],HIGH_TOP_E[i+1])-.12,"s#5f5b45")
		span(Vector3(a.x,HIGH_TOP_E[i]-.02,-a.y),Vector3(c.x,HIGH_TOP_E[i+1]-.02,-c.y),.42,.20,"s#8a867b")
	hang_meter()

func hang_meter() -> void:
	var turn := Basis(Vector3.UP,.72)
	gear.put("meter_box",Transform3D(turn,Vector3(346.25,15.1,-182.98)),"c9cdcc")
	gear.pipe([Vector3(346.25,14.7,-182.95),Vector3(346.32,13.1,-182.80)],.028,"5a5c5a",false)

# 계단과 집터 옆으로 땅속이 비치던 틈을 받친다.
func fill_gaps() -> void:
	for i in DOWN_LINE.size()-1:
		var a: Vector3 = DOWN_LINE[i]
		var c: Vector3 = DOWN_LINE[i+1]
		var u := Vector2(c.x-a.x,-(c.z-a.z)).normalized()
		# 내려가는 쪽을 보고 왼쪽이 창고집이다.
		var left := Vector2(-u.y,u.x)
		var p := Vector2(a.x,-a.z)
		var q := Vector2(c.x,-c.z)
		var y := minf(a.y,c.y)-.16
		var wide := lerpf(2.7,1.9,clampf(i/3.,0.,1.)) if i<5 else 1.0
		for side: float in [1.,-1.]:
			var inner := .55
			var outer := inner+.67+(wide if side>0. else .95)
			var pts := [p+left*side*inner,p+left*side*outer,q+left*side*outer,q+left*side*inner]
			if side<0.:
				pts.reverse()
			prism(pts,y-2.6,y,["s#7b776c","s#736f65"][i%2])
	# 옛 집터 북쪽과 대문 뒤, 동쪽 갈림길
	prism([Vector2(338.4,176.0),Vector2(340.3,176.0),Vector2(342.6,168.4),Vector2(340.6,167.8)],8.8,10.9,"s#5f5b45")
	prism([Vector2(333.8,183.4),Vector2(337.9,184.9),Vector2(338.6,181.6),Vector2(335.0,180.3)],14.6,16.3,"s#5f5b45")
	prism([Vector2(360.4,192.2),Vector2(364.8,191.6),Vector2(364.6,188.6),Vector2(360.4,188.4)],10.4,11.95,"s#6b6860")
	prism([Vector2(341.6,182.2),Vector2(344.6,183.0),Vector2(345.6,181.6),Vector2(343.6,180.4)],11.8,12.98,"s#6b6860")

# 굵은 기둥 사이의 큰 창 둘과 처마 판, 골목 가의 낡은 널울타리
func store_side() -> void:
	const L := 6.45
	b(L*.5,13.6,.06,L,5.4,.12,"2#aca596")
	b(L*.5,17.0,.06,L,1.6,.12,"6#b7a57c")
	b(L*.5,16.02,.50,L-.1,.30,1.0,"s#8f8a7e")
	b(L*.5,15.80,.42,L-.2,.14,.86,"s#7d786d")
	for x: float in [.22,2.35,4.5,L-.2]:
		b(x,14.0,.18,.34,3.6,.22,"2#a39c8d")
	for x: float in [3.42,5.4]:
		b(x,14.45,.13,1.62,1.75,.05,"b0a07c")
		b(x,14.88,.16,1.48,.74,.02,"7d8078")
		b(x,14.05,.16,1.48,.72,.02,"8b9690")
		b(x,14.47,.18,1.6,.06,.04,"b9bab4")
		b(x,14.05,.18,.05,.74,.04,"b9bab4")
		b(x,13.60,.20,1.7,.06,.12,"b9bab4")
	b(1.3,14.0,.13,.85,2.0,.05,"8a4a2c")
	b(1.3,14.55,.16,.18,.12,.02,"d9c9a0")
	pipe_at([Vector3(.75,15.7,.25),Vector3(1.9,15.45,.25),Vector3(1.95,12.9,.25)],.045,PVC)
	pipe_at([Vector3(2.4,13.1,.32),Vector3(6.3,13.0,.32)],.028,"9a9c98")
	b(L*.5,12.9,.30,L,.14,.55,"s#8a867b")
	for i in 38:
		var x := .5+i*.155
		var y := 13.0-.0*i
		piece(wall*Vector3(x,y+.42+.05*sin(i*2.7),.86),Vector3(.125,.98+.10*sin(i*1.9),.025),["8d8478","7c7469","998f82","6f685e"][(i*3)%4],wall.basis*Basis(Vector3.BACK,.03*sin(i*4.1)))
	for y: float in [13.15,13.62]:
		b(3.4,y,.83,5.9,.06,.04,"6f685e")
	for i in 7:
		feet.append(wall*Vector3(.5+i*.95,13.1,.80))

# 북쪽 절반의 비탈과 남쪽 계단, 검은 손잡이와 낮은 막돌담(N094·N097)
func half_slope() -> void:
	wall = Transform3D.IDENTITY
	var uv := func(p: Vector3) -> Vector2: return Vector2(p.z,p.x)
	var top := [RAMP[2],RAMP[3],RAMP[1],RAMP[0]]
	# 위쪽 끝은 길바닥까지 얇게 펴 바른다.
	var lip := [RAMP[0],RAMP[1],RAMP[1]-Vector3(.62,.07,0),RAMP[0]-Vector3(.62,.07,0)]
	sheet([[top,top.map(uv)],[lip,lip.map(uv)]],gen("p_asphalt_worn",1.6,true,"e2e4e6"),"HillSlope")
	# 계단과 비탈 사이의 턱, 비탈의 옆면
	var a: Vector3 = RAMP[1]
	var c: Vector3 = RAMP[3]
	span(a+Vector3(-.02,-.17,.05),c+Vector3(.02,-.17,.05),.13,.40,"s#aba79c")
	var n: Vector3 = RAMP[0]
	var m: Vector3 = RAMP[2]
	span(n+Vector3(0,-.21,0),m+Vector3(0,-.21,0),.06,.40,"s#77736a")
	# 석축 밑에 뉘어 둔 화강암 장대
	var at := func(x: float,z: float) -> float: return RAMP[0].y+(RAMP[2].y-RAMP[0].y)*clampf((x-342.45)/3.2,0.,1.)
	var p := Vector3(342.75,at.call(342.75,0.)+.12,-180.72)
	var q := Vector3(344.55,at.call(344.55,0.)+.12,-181.12)
	span(p,q,.27,.26,"s#b3afa6")
	span(p+Vector3(0,.135,0),q+Vector3(0,.135,0),.21,.03,"s#c2beb4")
	# 남쪽 가장자리의 검은 손잡이. 아래 끝은 둥글게 되돌아온다.
	var hand := []
	for i in 4:
		var t := i/3.
		var foot := Vector3(lerpf(342.85,345.25,t),lerpf(14.29,13.12,t),-lerpf(177.83,178.22,t))
		gear.pipe([foot-Vector3.UP*.1,foot+Vector3.UP*.86],.028,"24272a",false)
		hand.append(foot+Vector3.UP*.86)
	var tip: Vector3 = hand[-1]
	hand.append_array([tip+Vector3(.30,-.13,-.04),tip+Vector3(.38,-.22,-.05),tip+Vector3(.36,-.32,-.05),tip+Vector3(.24,-.36,-.03)])
	gear.pipe(hand,.026,"24272a",false)
	# 계단 남쪽의 낮은 막돌담. 뒤로 비치던 땅속도 함께 막는다.
	var skin := gen("p_stone_rubble",1.7,true,"b9ab92")
	skin.normal_scale = 1.5
	var line := [Vector2(341.9,177.38),Vector2(343.4,177.56),Vector2(344.8,177.78),Vector2(345.62,177.90)]
	var high := [14.72,14.68,14.60,14.48]
	strip_sheet(line,[13.9,13.2,12.6,12.2],high,1.,.08,skin,"HillLowWall")
	for i in line.size()-1:
		var u: Vector2 = line[i]
		var v: Vector2 = line[i+1]
		var back := Vector2((v-u).y,-(v-u).x).normalized()*.42
		prism([u,u+back,v+back,v],11.6,minf(high[i],high[i+1])-.03,"s#7a705d")
		if i>0:
			prism([v-back*.7,u-back*.7,u,v],11.6,[13.6,13.05,12.8][i],"s#6b665a")
		span(Vector3(u.x+back.x*.5,high[i],-u.y-back.y*.5),Vector3(v.x+back.x*.5,high[i+1],-v.y-back.y*.5),.46,.09,"s#8d8470")
	# 담 위로 늘어진 담쟁이
	for i in 760:
		var t := pow(dice.randf(),.8)
		var x := lerpf(342.0,345.5,t)
		var y := lerpf(14.76,14.52,t)
		var edge := -lerpf(177.40,177.89,t)
		var fall := dice.randf()*dice.randf()*.62
		var root := Vector3(x,y-fall+.06*sin(x*9.),edge-.10-dice.randf()*.05) if i%3 else Vector3(x,y+dice.randf()*.12,edge+dice.randf()*.42)
		card(root,Vector3(.045,.055,.006),["4f6d33","6b7f3b","8a6a35","5b7a3a"][dice.randi()%4],Basis.from_euler(Vector3(dice.randf_range(-.9,.4),dice.randf_range(-.7,.7)+PI,dice.randf()*TAU)))
	finish_cards("HillIvy_",60.)
