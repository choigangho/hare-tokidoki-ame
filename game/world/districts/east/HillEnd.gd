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

var stain := FastNoiseLite.new()

func build_hill_end(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 94
	stain.seed = 94
	stain.frequency = .35
	gear = HareStreetProps.new()
	gear.name = "HillEndGear"
	add_child(gear)
	rise_steps()
	close("HillEndSteps_")
	bank_stones()
	close("HillEndWall_")
	fill_gaps()
	close("HillEndFill_")
	half_slope()
	dark_road()
	close("HillEndSlope_")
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

func rise_steps() -> void:
	var turn := turn_of(Vector2.ZERO,Vector2(.958,.286))
	var rise := (RISE_TOP-RISE_LOW)/RISE_COUNT
	for k in range(1,RISE_COUNT+1):
		var y := RISE_LOW+rise*k
		var long := RISE_RUN if k<RISE_COUNT else .75
		var p := rise_at(0.,(k-1)*RISE_RUN+long*.5)
		piece(Vector3(p.x,y-.45,-p.y),Vector3(1.66,.90,long+.02),["w#5b5d5f","w#55575a"][k%2],turn)
		piece(Vector3(p.x,y-.018,-p.y),Vector3(1.64,.05,long+.035),"w#696b6d",turn)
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
	var foot_of := Vector3(a.x,RISE_LOW+.27,-a.y)
	var top_of := Vector3(c.x,RISE_TOP+.10,-c.y)
	# 짙은 관에 맨 아래 토막만 흰 새것으로 갈았다. 이음매와 벽에 물린 고리가 띄엄띄엄 있다.
	gear.pipe([foot_of,foot_of.lerp(top_of,.13)],.050,"a3a7a6",false)
	gear.pipe([foot_of.lerp(top_of,.13),top_of],.052,"57544d",false)
	for u: float in [.13,.40,.66,.90]:
		gear.pipe([foot_of.lerp(top_of,u-.004),foot_of.lerp(top_of,u+.006)],.062,"49463f",false)

# 계단 오른쪽 담(N097). 모퉁이는 아래가 잿빛 막돌, 위가 매끈하게 바른 시멘트이고 두 경계는 수평이다. 그 위에 흰 블록담이 선다.
func side_wall() -> void:
	const SEAM := RISE_LOW+2.02
	const HEAD := RISE_LOW+3.21
	# 턱이 지나는 자리를 촘촘히 나눈다.
	const VEIN := [0.,.05,.10,.15,.17,.19,.21,.25,.30,.36,.43,.50,.57,.64,.71,.78,.85,.92,1.]
	var slope := (RISE_TOP-RISE_LOW)/(RISE_COUNT*RISE_RUN)
	var level := func(s: float) -> float: return RISE_LOW+slope*maxf(s,0.)
	# 길 쪽 끝, 계단을 보는 면, 안쪽 끝을 한 줄로 두른다.
	var at_s := [0.,0.,1.1,2.1,3.2,4.2,5.3,6.4]
	var line := [rise_at(1.20,-.02)]
	for i in range(1,at_s.size()):
		line.append(rise_at(.86,at_s[i] if i>1 else -.02))
	var foot := at_s.map(func(s: float) -> float: return level.call(s)-.5)
	var seam := at_s.map(func(s: float) -> float: return maxf(SEAM,level.call(s)-.10))
	var head := at_s.map(func(s: float) -> float: return maxf(HEAD,level.call(s)+.16))
	var face := grey_stones(line,foot,seam,1.,.05,971)
	# 볕을 바로 받는 면이라 빛깔을 더 낮추고 돌마다 차이를 키운다.
	face.tones = ["4b4e4a","555750","434743","5c5a50","50524c","3f4341","585b56","625c4e"]
	# 모르타르가 돌과 비슷한 빛깔로 넓게 번져 돌 둘레가 또렷하지 않다.
	face.mud = Color(.30,.31,.295)
	face.mortar = .9
	face.shade = Vector2(.80,1.12)
	face.ragged = .012
	face.fill(.25,[],.011,.014)
	face.backing()
	face_up(face,"HillSideStone")
	scan_over(get_child(-1),"step_granite",1.3,1.)
	# 평평하게 바른 시멘트. 밑에서 한 뼘 위로 이어 바른 턱이 지나가고, 그 아래는 돌 위로 얇게 번졌다.
	var cells := []
	var near := -rise_at(1.,0.)+rise_at(0.,0.)
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		# 모퉁이 점은 두 면의 방향을 더해 틈 없이 돈다.
		var push_a := (-RISE_UP if i<2 else Vector2.ZERO)+(near if i>0 else Vector2.ZERO)
		var push_c := (-RISE_UP if i==0 else Vector2.ZERO)+near
		for k in 14:
			for j in 18:
				var spots := []
				var pts := []
				var hues := []
				for q: Array in [[0,0],[1,0],[1,1],[0,1]]:
					var u: float = (k+q[0])/14.
					var v: float = VEIN[j+q[1]]
					var y0: float = lerpf(seam[i],seam[i+1],u)-.05
					var y1: float = lerpf(head[i],head[i+1],u)
					var ledge := smoothstep(.16,.20,v)
					var g := a.lerp(c,u)+push_a.lerp(push_c,u)*lerpf(.006+.045*v,.026,ledge)
					# 턱은 곧고, 돌 위로 번진 밑단만 들쭉날쭉하다.
					var y := lerpf(y0,y1,v)+.05*stain.get_noise_2d((i+u)*30.,7.)*(1.-smoothstep(0.,.12,v))
					# 물때는 갓 밑과 턱 위에 넓게 앉고, 흘러내린 줄은 옅다.
					var damp := .05*(1.-smoothstep(.0,.35,y1-y))+.045*(1.-smoothstep(.0,.12,absf(v-.21)))
					var tone := .335+.022*stain.get_noise_2d((i+u)*5.,y*4.)+.020*stain.get_noise_2d((i+u)*16.,y*7.)-damp-.02*(1.-ledge)
					spots.append(Vector3(g.x,y,-g.y))
					pts.append(Vector2((i+u)*1.05,-y))
					hues.append(Color(tone*.96,tone,tone*1.02))
				cells.append([spots,pts,hues])
	var coat := scan_skin("concrete_wall",1.6,1.5)
	if coat:
		coat.cull_mode = BaseMaterial3D.CULL_DISABLED
	sheet(cells,coat if coat else rough_cement(),"HillSideCement")
	var back := rise_at(1.18,0.)-rise_at(.88,0.)
	for i in range(1,line.size()-1):
		var a: Vector2 = line[i]+(RISE_UP*.12 if i==1 else Vector2.ZERO)
		var c: Vector2 = line[i+1]
		prism([a+back*.45,a+back,c+back,c+back*.45],RISE_LOW-.5,minf(head[i],head[i+1])-.004,"s#7f7d74")
	# 흰 블록담. 여섯 단이고 얇은 갓을 얹었다.
	var turn := turn_of(Vector2.ZERO,RISE_UP)
	for j in 6:
		var y := HEAD+.10+j*.20
		for k in 16:
			var s := .03+k*.40+.20
			if y+.10>level.call(s)+.05:
				var p := rise_at(.98,s)
				piece(Vector3(p.x,y,-p.y),Vector3(.388,.188,.12),["w#9a9b97","w#a09f9a","w#959692","w#9d9e99"][(k*5+j*3)%4],turn)
	var mid := rise_at(.985,3.23)
	piece(Vector3(mid.x,HEAD+.60,-mid.y),Vector3(6.38,1.19,.106),"s#5f5e59",turn)
	piece(Vector3(mid.x,HEAD+1.225,-mid.y),Vector3(6.44,.05,.18),"w#99978e",turn)

# 어두운 잿빛 막돌. 모르타르는 얕게 메웠고 군데군데 이끼가 앉았다.
func grey_stones(line: Array,low: Array,high: Array,side: float,slant: float,seed_index: int) -> CarvedWall:
	var face := CarvedWall.new(line,low,high,side,slant,seed_index,.30)
	face.tones = ["66645d","737067","5a5b56","7c7568","6b655b","55574f","706a5d"]
	face.mortar = .8
	face.mud = Color(.36,.35,.31)
	face.roundness = .45
	face.drip = .30
	return face

# 창고집 뒤로 돌아 나가는 길. 바랜 콘크리트 바닥 가운데로 관을 묻고 덮은 짙은 아스팔트 띠가 비탈까지 이어진다(N097).
# 사진 맨 아래의 뿌연 판은 카메라 발밑 자국이라 만들지 않는다.
func dark_road() -> void:
	var near := [Vector2(345.95,182.72),Vector2(346.85,183.72),Vector2(348.8,184.76),Vector2(350.18,185.54),Vector2(351.52,186.26),Vector2(352.88,186.9),Vector2(354.28,187.53),Vector2(355.68,188.16)]
	var far := [Vector2(347.85,181.85),Vector2(348.55,182.55),Vector2(349.65,183.35),Vector2(350.75,184.3),Vector2(352.1,184.9),Vector2(353.45,185.5),Vector2(354.82,186.1),Vector2(356.2,186.7)]
	# 석축 밑은 젖어서 검푸르고 가운데는 바랬다.
	var worn := func(p: Vector2) -> Color:
		var bank := INF
		for i in near.size()-1:
			bank = minf(bank,p.distance_to(Geometry2D.get_closest_point_to_segment(p,near[i],near[i+1])))
		var damp := 1.-smoothstep(.05,.75,bank+.25*stain.get_noise_2d(p.x*4.,p.y*4.))
		var v := .52+.09*stain.get_noise_2d(p.x*2.,p.y*2.)+.06*stain.get_noise_2d(p.x*9.,p.y*9.)-.16*damp
		return Color(v*.97,v,v*1.04).lerp(Color(.30,.35,.25),.35*damp)
	carpet(near,far,old_floor(1.3),"HillRoad",.020,worn,.075)
	carpet([Vector2(345.68,182.8),Vector2(347.9,181.9)],[Vector2(345.72,178.35),Vector2(347.6,179.35)],old_floor(1.3),"HillLanding",.075,worn)
	# 짙은 띠와 석축 쪽으로 갈라진 짧은 가지
	# 둘레보다 조금 어두울 뿐인 오래된 띠. 가장자리는 닳아 바랬다.
	var tar := gen("p_asphalt_fine",1.1,true,"b4b7b8")
	tar.vertex_color_use_as_albedo = true
	tar.vertex_color_is_srgb = true
	tar.normal_scale = 1.6
	ribbon([Vector2(342.62,180.18),Vector2(343.6,180.58),Vector2(344.7,180.98),Vector2(345.6,181.36),Vector2(346.5,181.90),Vector2(347.45,182.42),Vector2(348.3,183.05),Vector2(349.35,183.92),Vector2(350.5,184.82),Vector2(351.8,185.50),Vector2(353.1,186.12)],.29,tar,"HillTar",.012)
	ribbon([Vector2(348.05,182.95),Vector2(347.75,183.25),Vector2(347.45,183.68)],.17,tar,"HillTarBranch",.016)
	# 한 번 끊고 새로 친 밝은 띠
	carpet([Vector2(349.72,185.22),Vector2(350.10,185.44)],[Vector2(350.18,184.02),Vector2(350.56,184.20)],gen("p_conc_rough",1.4,true,"a5a59e"),"HillBand",.036)
	for row: Array in [[Vector2(346.5,183.2),Vector2(347.1,182.7),Vector2(348.2,182.25)],[Vector2(351.9,186.35),Vector2(352.1,185.7),Vector2(352.5,185.2)],[Vector2(346.0,182.3),Vector2(346.35,181.4),Vector2(346.3,180.2),Vector2(346.6,179.2)]]:
		ribbon(row,.007,gen("p_asphalt_fine",1.,false,"4c4c48"),"HillJoint",.010)
	for at: Array in [[Vector2(348.62,184.18),.32],[Vector2(351.5,185.92),.24]]:
		var p: Vector2 = at[0]
		grate(Vector3(p.x,seen_y(p)+.022,-p.y),Vector2(-.49,.87),Vector2(.52,at[1]))

func old_floor(size: float) -> StandardMaterial3D:
	var skin := gen("p_conc_pebbled",size,true)
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.normal_scale = 1.5
	skin.roughness = .95
	return skin

# 눈에 보이는 바닥의 높이. 비탈은 RAMP의 면, 그 아래 참과 길은 걷는 바닥 위에 깐 판이다.
func seen_y(p: Vector2) -> float:
	if p.x<345.70:
		var t := clampf((p.x-342.65)/(345.70-342.65),0.,1.)
		return lerpf(RAMP[0].y,RAMP[2].y,t)+.012
	# 걷는 바닥은 잔 격자라 둘레에서 가장 높은 값을 써야 위에 얹은 띠가 묻히지 않는다.
	var y: float = level_of.call(Vector2(p.x,-p.y))
	for side: Vector2 in [Vector2(.15,0),Vector2(-.15,0),Vector2(0,.15),Vector2(0,-.15)]:
		var near: float = level_of.call(Vector2(p.x+side.x,-p.y-side.y))
		if is_finite(near) and near-y<.05:
			y = maxf(y,near)
	return y+lerpf(.075,.020,smoothstep(347.7,348.7,p.x))

# 가운데 선을 따라 까는 좁은 띠. 가장자리는 손으로 자른 듯 조금씩 어긋난다.
func ribbon(line: Array,half: float,mat: Material,title: String,lift: float) -> void:
	# 꺾인 데를 두 번 깎아 둥글린다.
	for turn in 2:
		var soft := [line[0]]
		for i in line.size()-1:
			soft.append((line[i] as Vector2).lerp(line[i+1],.25))
			soft.append((line[i] as Vector2).lerp(line[i+1],.75))
		soft.append(line[-1])
		line = soft
	var rail := []
	for i in line.size()-1:
		var parts := maxi(1,ceili((line[i] as Vector2).distance_to(line[i+1])/.14))
		for k in parts:
			rail.append((line[i] as Vector2).lerp(line[i+1],float(k)/parts))
	rail.append(line[-1])
	var sides := []
	for i in rail.size():
		var u: Vector2 = ((rail[mini(i+1,rail.size()-1)] as Vector2)-(rail[maxi(i-1,0)] as Vector2)).normalized()
		var out := Vector2(-u.y,u.x)*half
		var p: Vector2 = rail[i]
		sides.append([p+out*(1.+.05*stain.get_noise_2d(p.x*14.,3.)),p-out*(1.+.05*stain.get_noise_2d(p.x*14.,40.))])
	var cells := []
	for i in sides.size()-1:
		for k in 3:
			var pts := [
				(sides[i][0] as Vector2).lerp(sides[i][1],k/3.),(sides[i+1][0] as Vector2).lerp(sides[i+1][1],k/3.),
				(sides[i+1][0] as Vector2).lerp(sides[i+1][1],(k+1)/3.),(sides[i][0] as Vector2).lerp(sides[i][1],(k+1)/3.)]
			var spots := pts.map(func(p: Vector2) -> Vector3: return Vector3(p.x,seen_y(p)+lift,-p.y))
			if spots.all(func(v: Vector3) -> bool: return is_finite(v.y)):
				var hues := []
				for q in 4:
					var p: Vector2 = pts[q]
					var edge := 1. if (k==0 and q<2) or (k==2 and q>1) else 0.
					var v := .86+.10*stain.get_noise_2d(p.x*6.,p.y*6.)+.08*stain.get_noise_2d(p.x*21.,p.y*21.)+.20*edge
					hues.append(Color(v,v,v))
				cells.append([spots,pts,hues])
	sheet(cells,mat,title)

# 걷는 바닥 위에 얇게 깐다. 두 줄은 길의 양쪽 가장자리다. paint는 자리마다의 색, start는 첫머리의 높이다.
func carpet(near: Array,far: Array,mat: Material,title: String,lift := .020,paint := Callable(),start := -1.) -> void:
	const ALONG := 8
	const ACROSS := 12
	var cells := []
	for i in near.size()-1:
		for k in ALONG:
			for j in ACROSS:
				var pts := []
				var spots := []
				for q: Vector2 in [Vector2(k,j),Vector2(k+1,j),Vector2(k+1,j+1),Vector2(k,j+1)]:
					var t := q.x/ALONG
					var p := (near[i] as Vector2).lerp(near[i+1],t).lerp((far[i] as Vector2).lerp(far[i+1],t),q.y/ACROSS)
					var up := lift if start<0. or i>0 else lerpf(start,lift,t)
					pts.append(p)
					spots.append(Vector3(p.x,level_of.call(Vector2(p.x,-p.y))+up,-p.y))
				if spots.all(func(v: Vector3) -> bool: return is_finite(v.y)):
					cells.append([spots,pts,pts.map(paint)] if paint.is_valid() else [spots,pts])
	if cells:
		sheet(cells,mat,title)

func bank_stones() -> void:
	var face := grey_stones(HIGH_LINE_E,HIGH_LOW_E,HIGH_TOP_E,-1.,.30,972)
	face.tones = ["565954","62635b","4b4f4a","68655a","5b5a52","474a47","605f57"]
	face.mud = Color(.29,.295,.27)
	face.fill(.27,[],.008,.020)
	face.backing()
	face_up(face,"HillBank")
	scan_over(get_child(-1),"step_granite",1.3,1.)
	for i in HIGH_LINE_E.size()-1:
		var a: Vector2 = HIGH_LINE_E[i]
		var c: Vector2 = HIGH_LINE_E[i+1]
		var n := Vector2(-(c-a).y,(c-a).x).normalized()
		if i>0:
			prism([a,a+n*1.3,c+n*1.3,c],12.0,minf(HIGH_TOP_E[i],HIGH_TOP_E[i+1])-.12,"s#5f5b45")
		span(Vector3(a.x,HIGH_TOP_E[i]-.02,-a.y),Vector3(c.x,HIGH_TOP_E[i+1]-.02,-c.y),.34,.07,"s#6d6a60")
	bank_bushes()
	hang_meter()

# 석축 위에서 길 쪽으로 넘쳐 늘어진 떨기와, 돌 틈에 앉은 덩굴(N097)
func bank_bushes() -> void:
	var tall: Array[Transform3D] = []
	var trail := []
	var luck := RandomNumberGenerator.new()
	luck.seed = 97
	for i in HIGH_LINE_E.size()-1:
		var a: Vector2 = HIGH_LINE_E[i]
		var c: Vector2 = HIGH_LINE_E[i+1]
		var n := Vector2(-(c-a).y,(c-a).x).normalized()
		var many := ceili(a.distance_to(c)/.42)
		for k in many:
			var u := (k+luck.randf()*.6)/many
			# 흰 블록담에 붙은 첫 자리는 가지가 담을 뚫지 않게 비켜서 작게 심는다.
			var close := i==0 and u<.6
			if close and u<.3:
				continue
			var p := a.lerp(c,u)+n*luck.randf_range(.10,.55)
			var y := lerpf(HIGH_TOP_E[i],HIGH_TOP_E[i+1],u)
			var big := (luck.randf_range(.7,.85) if close else luck.randf_range(1.2,1.9))*(1. if i<6 else .75)
			tall.append(Transform3D(Basis(Vector3.UP,luck.randf()*TAU).scaled(Vector3.ONE*big),Vector3(p.x,y-.12,-p.y)))
			if luck.randf()<.55:
				var q := a.lerp(c,u)
				var turn := Basis(Vector3((c-a).normalized().x,0,-(c-a).normalized().y),Vector3.UP,Vector3(-n.x,0,n.y))
				trail.append(Transform3D(turn.scaled_local(Vector3.ONE*luck.randf_range(.45,.8)),Vector3(q.x,y-luck.randf_range(.1,1.1),-q.y)-Vector3(n.x,0,-n.y)*.12))
	HareBrush.scatter(self,"evergreen",tall)
	HareFlowers.scatter(self,"creeper",trail,60.,6.,17.)

func hang_meter() -> void:
	var turn := Basis(Vector3.UP,.72)
	gear.put("meter_dial",Transform3D(turn,Vector3(346.25,15.1,-182.98)),"c9cdcc")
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
	prism([Vector2(333.8,183.4),Vector2(337.9,184.9),Vector2(338.6,181.6),Vector2(335.0,180.3)],14.6,15.6,"s#5f5b45")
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
		piece(wall*Vector3(x,y+.42+.05*sin(i*2.7),.86),Vector3(.125,.98+.10*sin(i*1.9),.025),["a8a297","99938a","b3aea4","8e877c"][(i*3)%4],wall.basis*Basis(Vector3.BACK,.03*sin(i*4.1)))
	for y: float in [13.15,13.62]:
		b(3.4,y,.83,5.9,.06,.04,"6f685e")
	for i in 7:
		feet.append(wall*Vector3(.5+i*.95,13.1,.80))

# 북쪽 절반의 비탈과 남쪽 계단, 검은 손잡이와 낮은 막돌담(N094·N097)
func half_slope() -> void:
	wall = Transform3D.IDENTITY
	var uv := func(p: Vector3) -> Vector2: return Vector2(p.x,-p.z)
	# 미끄러지지 않게 가로로 긁어 놓은 거친 콘크리트. 골을 실제로 판다.
	const ROWS := 222
	const COLS := 14
	var spot := func(row: int,col: int) -> Vector3:
		var t := float(row)/ROWS
		var s := float(col)/COLS
		var p := RAMP[0].lerp(RAMP[1],s).lerp(RAMP[2].lerp(RAMP[3],s),t)
		var edge := minf(1.,minf(row,ROWS-row)/3.)
		var cut := [.0,.55,1.][(row+int(1.4*stain.get_noise_2d(col*3.,row*.2)))%3] as float
		p.y += .012-edge*.012*cut*clampf(.6+.9*stain.get_noise_2d(col*8.,row*1.7),.05,1.)
		return p
	var tone := func(row: int,col: int) -> Color:
		var cut := [.0,.55,1.][(row+int(1.4*stain.get_noise_2d(col*3.,row*.2)))%3] as float
		var v := .60-.17*cut*(.6+stain.get_noise_2d(col*6.,row*1.3))+.14*stain.get_noise_2d(col*5.,row*.8)+.07*stain.get_noise_2d(col*20.,row*7.)
		return Color(v*.97,v,v*1.04)
	var cells := []
	for row in ROWS:
		for col in COLS:
			var ring := [Vector2i(row+1,col),Vector2i(row+1,col+1),Vector2i(row,col+1),Vector2i(row,col)]
			var pts := ring.map(func(q: Vector2i) -> Vector3: return spot.call(q.x,q.y))
			cells.append([pts,pts.map(uv),ring.map(func(q: Vector2i) -> Color: return tone.call(q.x,q.y))])
	# 위쪽 끝은 길바닥까지 얇게 펴 바른다.
	var lip := [RAMP[0]+Vector3(0,.012,0),RAMP[1]+Vector3(0,.012,0),RAMP[1]-Vector3(.62,.07,0),RAMP[0]-Vector3(.62,.07,0)]
	var flat := Color(.57,.59,.60)
	cells.append([lip,lip.map(uv),[flat,flat,flat,flat]])
	sheet(cells,old_floor(1.1),"HillSlope")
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
	worn_beam(p,q,.27,.27)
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
	ivy_walls()
	lane_floor_end()

# 계단 남쪽의 두 단 담(N101·N094). 낮은 아랫담 위로 시멘트 턱이 비스듬히 오르고, 둥근 갓을 얹은 두꺼운 윗담이 뒤에 선다.
const LOW_WALL := [Vector2(341.9,177.38),Vector2(343.4,177.56),Vector2(344.8,177.78),Vector2(345.62,177.90)]
const LOW_WALL_TOP := [14.52,14.42,14.24,14.10]
const UP_WALL := [Vector2(341.35,176.46),Vector2(342.2,176.62),Vector2(343.6,176.84),Vector2(344.9,177.08),Vector2(345.58,177.22)]
const UP_WALL_FOOT := [14.80,14.78,14.68,14.54,14.44]
const UP_WALL_TOP := [15.36,15.36,15.30,15.22,15.16]
func ivy_walls() -> void:
	for i in LOW_WALL.size()-1:
		var u: Vector2 = LOW_WALL[i]
		var v: Vector2 = LOW_WALL[i+1]
		var back := Vector2((v-u).y,-(v-u).x).normalized()*.42
		prism([u,u+back,v+back,v],11.6,minf(LOW_WALL_TOP[i],LOW_WALL_TOP[i+1])-.05,"s#7a705d")
		if i>0:
			prism([v-back*.7,u-back*.7,u,v],11.6,[13.6,13.05,12.8][i],"s#6b665a")
	var low := CarvedWall.new(LOW_WALL,[13.9,13.2,12.6,12.2],LOW_WALL_TOP,1.,.08,941,.16)
	var high := CarvedWall.new(UP_WALL,UP_WALL_FOOT.map(func(y: float) -> float: return y-.15),UP_WALL_TOP,1.,.03,942,.12)
	for face: CarvedWall in [low,high]:
		face.tones = ["8c826c","807662","989078","766d5a","918876","857a62","7d776a"]
		face.roundness = .35
		face.mortar = .8
		face.mud = Color(.44,.41,.33)
		face.drip = .35
		face.fill(.46 if face==low else .52,[],.012,.016)
		face.backing()
		face_up(face,"HillLowWall" if face==low else "HillIvyWall")
		scan_over(get_child(-1),"step_granite",1.3,1.2)
	# 턱. 아랫담 앞선에서 윗담 밑까지 고르지 않게 발라 올린 시멘트
	const LONG := 48
	const DEEP := 10
	var front := func(s: float) -> Vector3: return along_wall(LOW_WALL,LOW_WALL_TOP,s)
	var behind := func(s: float) -> Vector3: return along_wall(UP_WALL,UP_WALL_FOOT,s)
	var spot := func(i: int,k: int) -> Vector3:
		var p := (front.call(float(i)/LONG) as Vector3).lerp(behind.call(float(i)/LONG),k/float(DEEP)*1.08-.03)
		return p+Vector3.UP*(.035*stain.get_noise_2d(p.x*9.,p.z*9.)+.02*sin(PI*k/DEEP)+.012)
	var tone := func(i: int,k: int) -> Color:
		var v := .50+.16*stain.get_noise_2d(i*2.6,k*5.)-.12*smoothstep(.75,1.,k/float(DEEP))
		return Color(v,v*.99,v*.95)
	var cells := []
	for i in LONG:
		for k in DEEP:
			var ring := [Vector2i(i,k),Vector2i(i+1,k),Vector2i(i+1,k+1),Vector2i(i,k+1)]
			var pts := ring.map(func(q: Vector2i) -> Vector3: return spot.call(q.x,q.y))
			cells.append([pts,pts.map(func(p: Vector3) -> Vector2: return Vector2(p.x,p.z)),ring.map(func(q: Vector2i) -> Color: return tone.call(q.x,q.y))])
	sheet(cells,old_floor(1.2),"HillIvyLedge")
	# 턱의 앞 단면과 윗담의 두 끝
	span(Vector3(341.62,14.25,-176.92),Vector3(341.9,14.02,-177.36),.10,.95,"s#7d7564")
	span(Vector3(345.60,13.93,-177.24),Vector3(345.60,13.56,-177.86),.06,.98,"s#7d7564")
	# 윗담의 몸과 둥근 갓
	const THICK := .36
	cells = []
	const STEP := 64
	const ROUND := 9
	var ring_at := func(i: int,k: int) -> Vector3:
		var s := float(i)/STEP
		var p := along_wall(UP_WALL,UP_WALL_TOP,s)
		var u := along_wall(UP_WALL,UP_WALL_TOP,minf(s+.02,1.))-along_wall(UP_WALL,UP_WALL_TOP,maxf(s-.02,0.))
		var n := Vector3(-u.z,0,u.x).normalized()
		var a := PI*k/ROUND
		var rough := .014*stain.get_noise_2d(p.x*14.,k*7.)
		return p+n*(THICK*.5-cos(a)*(THICK*.5+.035+rough))+Vector3.UP*(sin(a)*(.115+rough)-.03)
	var cap_tone := func(i: int,k: int) -> Color:
		var v := .47+.17*stain.get_noise_2d(i*3.1,k*4.)
		return Color(v,v*.98,v*.93)
	for i in STEP:
		for k in ROUND:
			var ring := [Vector2i(i,k),Vector2i(i+1,k),Vector2i(i+1,k+1),Vector2i(i,k+1)]
			var pts := ring.map(func(q: Vector2i) -> Vector3: return ring_at.call(q.x,q.y))
			cells.append([pts,ring.map(func(q: Vector2i) -> Vector2: return Vector2(q.x*.066,q.y*.07)),ring.map(func(q: Vector2i) -> Color: return cap_tone.call(q.x,q.y))])
	sheet(cells,old_floor(1.),"HillIvyCap")
	for i in UP_WALL.size()-1:
		var u: Vector2 = UP_WALL[i]
		var v: Vector2 = UP_WALL[i+1]
		var back := Vector2((v-u).y,-(v-u).x).normalized()
		prism([u+back*.03,u+back*THICK,v+back*THICK,v+back*.03],12.2,minf(UP_WALL_TOP[i],UP_WALL_TOP[i+1])-.01,"s#80755c")
	# 턱 위를 기는 담쟁이와 떨어진 잎
	for i in 520:
		var s := dice.randf()
		var t := pow(dice.randf(),.6)
		var p := (front.call(s) as Vector3).lerp(behind.call(s),t)+Vector3.UP*dice.randf_range(.03,.06)
		card(p,Vector3(.042,.05,.005),["4f6d33","6b7f3b","8a6a35","5b7a3a","7a4a2c"][dice.randi()%5],Basis.from_euler(Vector3(PI*.5+dice.randf_range(-.4,.4),dice.randf()*TAU,0)))
	finish_cards("HillIvy_",60.)

func along_wall(line: Array,tops: Array,s: float) -> Vector3:
	var f := clampf(s,0.,1.)*(line.size()-1)
	var i := mini(floori(f),line.size()-2)
	var p := (line[i] as Vector2).lerp(line[i+1],f-i)
	return Vector3(p.x,lerpf(tops[i],tops[i+1],f-i),-p.y)

# 비탈 위 골목의 낡은 바닥(N101·N094). 걷는 바닥 위에 얇게 깐 겉이고 서쪽 끝은 이웃 바닥 빛으로 옅어진다.
func lane_floor_end() -> void:
	const CELL := .22
	var region := PackedVector2Array([Vector2(337.6,175.75),Vector2(339.5,176.36),Vector2(341.94,177.06),Vector2(341.95,177.45),Vector2(342.86,177.75),Vector2(342.86,179.0),Vector2(342.43,181.0),Vector2(342.2,180.74),Vector2(340.52,180.06),Vector2(338.72,179.10),Vector2(337.6,178.5)])
	var cells := []
	for ix in 25:
		for iy in 26:
			var from := Vector2(337.6+ix*CELL,175.6+iy*CELL)
			for part: PackedVector2Array in Geometry2D.intersect_polygons(region,PackedVector2Array([from,from+Vector2(CELL,0),from+Vector2(CELL,CELL),from+Vector2(0,CELL)])):
				for k in range(1,part.size()-1):
					var pts := []
					var tint := []
					for p: Vector2 in [part[0],part[k],part[k+1],part[k+1]]:
						var y: float = level_of.call(Vector2(p.x,-p.y))
						for side: Vector2 in [Vector2(.12,0),Vector2(-.12,0),Vector2(0,.12),Vector2(0,-.12)]:
							var near: float = level_of.call(Vector2(p.x+side.x,-p.y-side.y))
							if p.x>341.9 and is_finite(near) and near-y<.05:
								y = maxf(y,near)
						pts.append(Vector3(p.x,y+.018,-p.y))
						var v := lerpf(.70,.44,smoothstep(337.7,339.6,p.x))+.10*stain.get_noise_2d(p.x*3.,p.y*3.)+.07*stain.get_noise_2d(p.x*16.,p.y*16.)
						tint.append(Color(v*.93,v*.96,v))
					if pts.all(func(q: Vector3) -> bool: return is_finite(q.y)):
						cells.append([pts,pts.map(func(q: Vector3) -> Vector2: return Vector2(q.x,q.z)),tint])
	sheet(cells,old_floor(1.2),"HillLaneFloor")

# 오래 닳아 모서리가 뭉개지고 길이로 골이 팬 허연 장대석
func worn_beam(from: Vector3,to: Vector3,wide: float,tall: float) -> void:
	const RINGS := 72
	const SIDES := 28
	var way := (to-from).normalized()
	var side := way.cross(Vector3.UP).normalized()
	var up := side.cross(way)
	var long := from.distance_to(to)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in RINGS+1:
		var s := long*j/RINGS
		var blunt := 1.-.20*pow(1.-clampf(minf(s,long-s)/.10,0.,1.),2.)
		for i in SIDES+1:
			var a := TAU*(i%SIDES)/SIDES
			var c := Vector2(cos(a),sin(a))
			var body := pow(pow(absf(c.x),5.)+pow(absf(c.y),5.),-.2)
			# 결은 길이로 길고 둘레로 촘촘하다.
			var groove := stain.get_noise_3d(s*1.6,c.x*24.,c.y*24.+7.)
			var dent := stain.get_noise_3d(s*9.,c.x*5.+30.,c.y*5.)
			var r := body*blunt*(1.+.075*groove+.055*dent)
			var bent := .012*sin(s*2.1+.6)
			var v := .60+.20*groove+.13*dent+.06*c.y-.16*(1.-smoothstep(-.95,-.35,c.y))
			tool.set_color(Color(v*.985,v*.99,v*.975))
			tool.set_uv(Vector2(s,a*.13))
			tool.add_vertex(from+way*s+side*(c.x*r*wide*.5+bent)+up*c.y*r*tall*.5)
	for j in RINGS:
		for i in SIDES:
			var k := j*(SIDES+1)+i
			for n: int in [k,k+SIDES+1,k+1,k+1,k+SIDES+1,k+SIDES+2]:
				tool.add_index(n)
	for end: int in [0,RINGS]:
		for i in range(1,SIDES-1):
			var k := end*(SIDES+1)
			for n: int in ([k,k+i,k+i+1] if end==0 else [k,k+i+1,k+i]):
				tool.add_index(n)
	tool.generate_normals()
	tool.generate_tangents()
	var skin := scan_skin("step_granite",.8,1.6)
	if not skin:
		skin = gen("p_stone_grain",1.2,true)
		skin.vertex_color_use_as_albedo = true
		skin.vertex_color_is_srgb = true
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.name = "HillBeam"
	node.mesh = tool.commit()
	node.material_override = skin
	add_child(node)
