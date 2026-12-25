extends "res://world/districts/east/CornerEast.gd"
## 텃밭 골목 동쪽의 오르막 타일 길. N026·N025·N024·N023 사진에서 읽었다. 길바닥과 서쪽 석축은 CornerEast.gd가 깐다.
## 자리와 높이는 tools/world/corner_east.py의 RISE와 같다. 북쪽은 마름모로 쌓은 높은 옹벽, 남쪽은 산울타리와 헛간이다.
const DRAIN_OUT := 1.02
const BANK_AT := [351.05,353.,355.5,358.,360.,362.35]
const BANK_HIGH := [27.25,27.45,27.75,28.0,28.1,28.1]

func build_rise(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 25
	gear = HareStreetProps.new()
	gear.name = "RiseGear"
	add_child(gear)
	high_wall()
	close("RiseWall_")
	drain()
	north_gap()
	south_steps()
	close("RiseSteps_")
	low_shed()
	close("RiseShed_")
	seam_fence()
	close("RiseFence_")
	lamp_pole()
	hedges()
	finish_tubes(tubes,12)
	gear.finish()
	close("RiseSmall_")

func bank_top(x: float) -> float:
	for i in BANK_AT.size()-1:
		if x<=BANK_AT[i+1]:
			return lerpf(BANK_HIGH[i],BANK_HIGH[i+1],clampf((x-BANK_AT[i])/(BANK_AT[i+1]-BANK_AT[i]),0.,1.))
	return BANK_HIGH[-1]

# 아래는 마름모, 위 두 줄은 네모난 돌로 쌓고 밝은 시멘트를 얹었다.
func high_wall() -> void:
	var west := [Vector2(350.95,262.6),Vector2(351.0,261.0)]
	var parts := [[west+stretch(DRAIN_OUT,351.10,362.35)+[beside(362.35,DRAIN_OUT+1.9)],0.],[[beside(364.1,DRAIN_OUT+1.9)]+stretch(DRAIN_OUT,364.1,367.2),1.]]
	for k in 2:
		var line: Array = parts[k][0]
		var tops := []
		for p: Vector2 in line:
			tops.append(bank_top(maxf(p.x,351.05)) if k==0 else 27.55-clampf((p.x-364.)/3.2,0.,1.)*.55)
		var mids := tops.map(func(y: float) -> float: return y-.86)
		var low := line.map(func(p: Vector2) -> float: return minf(east_y(p.x)-.35,24.0 if p.x<351.05 else 99.))
		cut_stones(line,low,mids,.16,71+k,"RiseStones%d" % k,[],false,false,false,true)
		cut_stones(line,mids,tops,.02,74+k,"RiseCourse%d" % k,[],false,true)
		for i in line.size()-1:
			span(Vector3(line[i].x,tops[i]+.05,-line[i].y),Vector3(line[i+1].x,tops[i+1]+.05,-line[i+1].y),.36,.13,"s#a5a39a")
	# 옹벽 뒤의 흙
	for item: Array in [[351.2,353.,26.95],[353.,355.5,27.2],[355.5,358.,27.5],[358.,362.3,27.75]]:
		# 서쪽 끝은 북쪽 길로 비어져 나오지 않게 곧게 자른다.
		var near: Array = stretch(DRAIN_OUT+.10,item[0],item[1]).map(inside)
		var far: Array = stretch(4.4,item[0],item[1]).map(inside)
		far.reverse()
		prism(near+far,22.5,item[2],"s#5a5638")
	var near := stretch(DRAIN_OUT+.10,364.15,367.2)
	var far := stretch(3.0,364.15,367.2)
	far.reverse()
	prism(near+far,23.5,26.85,"s#5a5638")

func inside(p: Vector2) -> Vector2:
	return Vector2(maxf(p.x,351.35),p.y)

# 옹벽 밑의 좁은 도랑과 길 남쪽의 시멘트 턱
func drain() -> void:
	var line := stretch((SIDE+DRAIN_OUT)*.5+.03,351.05,367.2)
	for i in line.size()-1:
		var a := Vector3(line[i].x,east_y(line[i].x)-.16,-line[i].y)
		var c := Vector3(line[i+1].x,east_y(line[i+1].x)-.16,-line[i+1].y)
		span(a,c,.30,.06,"s#4c4b45")
	var kerb := stretch(SIDE+.05,351.05,367.2)
	for i in kerb.size()-1:
		span(Vector3(kerb[i].x,east_y(kerb[i].x)-.05,-kerb[i].y),Vector3(kerb[i+1].x,east_y(kerb[i+1].x)-.05,-kerb[i+1].y),.10,.24,"s#8a897f")
	# 길을 가로지르는 배수 덮개(N023)
	var at := beside(360.7,0.)
	grate(Vector3(at.x,east_y(at.x)+.045,-at.y),Vector2(-.31,.95),Vector2(1.36,.24),0.)
	# 남쪽 가장자리의 시멘트 턱과 그 아래 비탈
	for part: Array in [[347.6,349.45],[351.3,367.2]]:
		var edge := stretch(-SIDE-.12,part[0],part[1])
		for i in edge.size()-1:
			span(Vector3(edge[i].x,east_y(edge[i].x)-.25,-edge[i].y),Vector3(edge[i+1].x,east_y(edge[i+1].x)-.25,-edge[i+1].y),.20,.62,"s#8b8a82")
	for x in range(351,367,2):
		var near := stretch(-SIDE-.1,maxf(x,351.35),x+2.)
		var mid := stretch(-1.7,maxf(x,351.35),x+2.)
		var far := stretch(-2.9,maxf(x,351.35),x+2.)
		mid.reverse()
		prism(near+mid,21.5,east_y(x)-.32,"s#55512f")
		mid.reverse()
		far.reverse()
		prism(mid+far,21.5,east_y(x)-.75,"s#4f4c2d")

# 북쪽 집들로 오르는 좁은 비탈과 검은 쇠 난간
func north_gap() -> void:
	var west := [beside(349.2,SIDE-.05),Vector2(349.10,259.7),Vector2(349.05,261.0)]
	var east := [beside(350.98,SIDE-.05),Vector2(350.95,259.7),Vector2(350.90,261.0)]
	var rise := [24.07,24.21,24.33]
	var cells := []
	for i in 2:
		var cell := []
		for q: Array in [[west[i],i],[east[i],i],[east[i+1],i+1],[west[i+1],i+1]]:
			cell.append([Vector3(q[0].x,rise[q[1]],-q[0].y),q[0]*.6])
		cells.append(cell)
		prism([west[i],east[i],east[i+1],west[i+1]],22.0,rise[i]-.06,"s#7f7c72")
	floor_sheet(cells,"RiseGap")
	var rail := []
	for i in 7:
		var p: Vector2 = (west[0]+Vector2(.16,.12)).lerp(west[2]+Vector2(.12,0),i/6.)
		var y := lerpf(rise[0],rise[2],i/6.)
		rail.append(Vector3(p.x,y+.92,-p.y))
		gear.pipe([Vector3(p.x,y,-p.y),rail[-1]],.018,"25272a",false)
	gear.pipe(rail,.026,"25272a",false)
	gear.pipe(rail.map(func(p: Vector3) -> Vector3: return p-Vector3.UP*.72),.014,"25272a",false)

# 길에서 남쪽 뒷길로 내려가는 여섯 단
func south_steps() -> void:
	stone_flight(Vector2(350.35,255.0),Vector2(.03,.9995),6,23.09,24.05,.45,.35,1.75)
	for x: float in [349.36,351.36]:
		prism([Vector2(x-.09,254.9),Vector2(x+.09,254.9),Vector2(x+.09,257.2),Vector2(x-.09,257.2)],22.2,24.12,"s#7f7c72")

# 길보다 낮은 터에 선 헛간. 갈색 골함석 지붕이 길가까지 내려온다(N025).
func low_shed() -> void:
	var u := (beside(357.2,0.)-beside(353.,0.)).normalized()
	var from := beside(353.4,-1.15)
	frame(Vector3(from.x,0,-from.y),Vector3(u.x,0,-u.y))
	b(1.7,23.35,1.6,3.3,2.9,2.9,"2#3f3028")
	piece(wall*Vector3(1.7,25.22,1.55),Vector3(3.9,.05,3.9),"r#6b5145",wall.basis*Basis(Vector3.RIGHT,-.20))
	for i in 27:
		piece(wall*Vector3(-.12+i*.14,25.25,1.55),Vector3(.05,.035,3.92),"6b5145",wall.basis*Basis(Vector3.RIGHT,-.20))

# 사거리 남서쪽: 세로 이음 함석 울타리와, 붉은 집의 길 쪽을 덮은 같은 재료의 지붕(N026)
func seam_fence() -> void:
	var line := stretch(-SIDE-.16,347.95,349.3)
	line.append(Vector2(349.3,255.4))
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var turn := turn_of(a,c)
		var long := a.distance_to(c)
		var foot := east_y(maxf(a.x,c.x))
		var m := (a+c)*.5
		smooth(Transform3D(turn,Vector3(m.x,foot+.53,-m.y)),Vector3(long+.01,1.88,.05),"4a5259")
		smooth(Transform3D(turn,Vector3(m.x,foot+1.49,-m.y)),Vector3(long+.06,.05,.12),"5d656b")
		for k in int(long/.13):
			var p := a.lerp(c,(k+.5)/int(long/.13))
			smooth(Transform3D(turn,Vector3(p.x,foot+.53,-p.y)),Vector3(.022,1.88,.095),"434a50")
	frame(Vector3(348.75,0,-256.19),Vector3(-.973,0,.231))
	const DEEP := 3.1
	const PITCH_UP := .37
	var tilt := wall.basis*Basis(Vector3.RIGHT,atan(PITCH_UP))
	var middle := Vector3(4.15,25.73+PITCH_UP*DEEP*.5,.50-DEEP*.5)
	var slope := DEEP*sqrt(1.+PITCH_UP*PITCH_UP)
	smooth(Transform3D(tilt,wall*middle),Vector3(8.9,.035,slope),"87939b")
	for i in 21:
		smooth(Transform3D(tilt,wall*(middle+Vector3(-4.42+i*.442,.035,0))),Vector3(.030,.05,slope),"78838b")
	b(4.15,25.69,.51,8.95,.07,.03,"4a3a33")
	for x: float in [-.27,8.57]:
		for i in 8:
			var z := .45-(i+.5)*DEEP/8.
			b(x,25.65+PITCH_UP*(.50-z)*.5,z,.05,PITCH_UP*(.50-z)+.04,DEEP/8.+.01,"3d2a25")

# 접어 만든 매끈한 칠함석. 물결이 없고 하늘빛을 넓게 되비춘다.
var smooth_skins := {}
func smooth(at: Transform3D,size: Vector3,tint: String) -> void:
	if not smooth_skins.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		mat.metallic = .35
		mat.roughness = .38
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE*.8
		mat.normal_enabled = true
		mat.normal_scale = .55
		mat.normal_texture = gen("p_paint_metal",1.,true).normal_texture
		smooth_skins[tint] = mat
	var box := BoxMesh.new()
	box.size = size
	var node := MeshInstance3D.new()
	node.mesh = box
	node.material_override = smooth_skins[tint]
	node.transform = Transform3D(at.basis.orthonormalized(),at.origin)
	add_child(node)

# 띠 두른 전봇대와 갓을 쓴 옛 가로등(N028·N025)
func lamp_pole() -> void:
	var p := beside(352.9,-SIDE-.16)
	var foot := Vector3(p.x,east_y(p.x)-.02,-p.y)
	var pole := Transform3D(Basis(Vector3.UP,1.87),foot)
	steel_pole(pole)
	pole_band(foot+Vector3.UP*.94,.128)
	feet.append(foot)
	var arm := foot+Vector3(0,4.55,0)
	var way := Vector3(-.95,0,-.10)
	gear.pipe([arm,arm+way*.55+Vector3.UP*.16,arm+way],.022,"6d6f6b",false)
	tube(tubes,arm+way+Vector3.DOWN*.10,.21,.05,"5d5347")
	tube(tubes,arm+way+Vector3.DOWN*.04,.12,.08,"665b4e")
	tube(tubes,arm+way+Vector3.DOWN*.20,.065,.15,"e9e2cd")
	# 글씨 없는 갈색 안내판
	piece(foot+Vector3(-.17,2.35,.05),Vector3(.03,.75,.16),"7a4a36")
	var west := Transform3D(Basis(Vector3.UP,1.871),Vector3(beside(333.6,SIDE-.16).x,east_y(333.6)-.02,-beside(333.6,SIDE-.16).y))
	gear.link(west,pole)

func hedges() -> void:
	# 옹벽 위의 산울타리
	var top: Array[Transform3D] = []
	for i in 420:
		var x := dice.randf_range(351.4,362.1)
		var deep := dice.randf_range(.10,1.0)
		var p := beside(x,DRAIN_OUT+deep)
		var y := bank_top(x)+dice.randf_range(-.05,.75)*sin(clampf(deep,.12,.9)*PI)
		top.append(tuft(Vector3(p.x,y,-p.y),dice.randf_range(1.0,1.7),.9))
	HareBrush.scatter(self,"evergreen",top,70.,12.)
	# 길 남쪽에 줄지어 선 짙은 바늘잎나무
	var firs: Array[Transform3D] = []
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(.055,.085,.045)
	dark.roughness = 1.
	for i in 13:
		var x := 357.4+i*.72
		var p := beside(x,-SIDE-.75-.25*absf(sin(i*1.9)))
		var foot := Vector3(p.x,east_y(x)-.75,-p.y)
		var tall := 3.5+.5*sin(i*2.3)
		bar(foot,foot+Vector3.UP*tall*.8,.07,"4d3d30")
		# 잎 사이로 하늘이 비치지 않게 속을 어두운 원뿔로 채운다.
		var core := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = .02
		cone.bottom_radius = .56
		cone.height = tall*.92
		cone.radial_segments = 9
		core.mesh = cone
		core.material_override = dark
		core.position = foot+Vector3.UP*(.25+tall*.46)
		add_child(core)
		for k in 120:
			var f := pow((k+.5)/120.,.85)
			var wide := .74*pow(1.-f,.7)+.05
			var turn := k*2.39996
			firs.append(tuft(foot+Vector3(cos(turn)*wide*.72,.25+f*tall,sin(turn)*wide*.72),1.55*(1.15-f*.5),.35))
	HareBrush.scatter(self,"evergreen",firs,90.,10.)
	# 헛간 옆 동백. 붉은 꽃이 드문드문 핀다.
	var bush: Array[Transform3D] = []
	var root := beside(357.0,-2.0)
	for i in 90:
		var out := Vector3(dice.randf_range(-1,1),dice.randf_range(-.6,1),dice.randf_range(-1,1)).normalized()
		var at := Vector3(root.x,25.4,-root.y)+out*Vector3(.95,1.2,.85)*dice.randf_range(.6,1.)
		bush.append(tuft(at,1.4,1.2))
		if i%9==0:
			piece(at+out*.22,Vector3(.085,.06,.085),"c8325f",Basis(Vector3.UP,i*1.3))
	HareBrush.scatter(self,"round",bush,70.,10.)

	# 헛간 뒤와 옹벽 위의 단풍나무(N026·N030)
	maple_tree(Vector3(356.2,23.0,-252.9),6.6,Vector3(2.6,2.4,2.4),360)
	maple_tree(Vector3(353.2,27.0,-264.6),4.0,Vector3(2.2,1.4,2.0),260)
	maple_tree(Vector3(352.9,22.6,-249.6),5.2,Vector3(2.2,1.9,2.1),330,"evergreen")
	maple_tree(Vector3(360.6,23.2,-254.0),5.0,Vector3(2.4,1.9,1.9),330,"evergreen")
	maple_tree(Vector3(357.8,22.8,-249.4),4.2,Vector3(2.4,1.7,2.0),300,"evergreen")
	# 헛간 앞 비탈을 덮은 덩굴과 풀
	var vines: Array[Transform3D] = []
	for i in 260:
		var p := beside(dice.randf_range(351.6,357.),-SIDE-dice.randf_range(.30,1.15))
		vines.append(tuft(Vector3(p.x,east_y(p.x)-.42-dice.randf()*.25,-p.y),dice.randf_range(.6,1.1),1.0))
	# 헛간의 서쪽 벽과 비탈을 덮어 내린 덩굴
	for i in 230:
		var p := beside(dice.randf_range(352.7,353.4),-dice.randf_range(1.2,3.6))
		vines.append(tuft(Vector3(p.x,22.6+dice.randf()*1.8,-p.y),dice.randf_range(.8,1.4),1.2))
	HareBrush.scatter(self,"evergreen",vines,60.,9.)

# 줄기에서 갈라진 가지 끝마다 잎이 모인다. 가지 사이로는 하늘이 조금 비친다.
func maple_tree(foot: Vector3,tall: float,spread: Vector3,count: int,kind := "maple") -> void:
	var fork := foot+Vector3(.15,tall*.34,-.1)
	bar(foot,fork,.19,"4b4038")
	var heart := foot+Vector3.UP*(tall-spread.y)
	var ends: Array[Vector3] = []
	for i in 22:
		var y := 1.-1.7*(i+.5)/22.
		var turn := i*2.39996
		var out := Vector3(cos(turn)*sqrt(1.-y*y),y,sin(turn)*sqrt(1.-y*y))
		var tip := heart+out*spread*dice.randf_range(.62,.88)
		var mid := fork.lerp(tip,.55)+Vector3.UP*.18
		bar(fork,mid,.065,"4b4038")
		bar(mid,tip,.032,"54483e")
		ends.append(tip)
	var leaves: Array[Transform3D] = []
	for i in count:
		var tip := ends[i%ends.size()]
		var at := tip+Vector3(dice.randfn(0.,.36),dice.randfn(0.,.22),dice.randfn(0.,.36))
		leaves.append(tuft(at,dice.randf_range(1.5,2.3),1.1))
	HareBrush.scatter(self,kind,leaves,110.,14.)

func tuft(at: Vector3,size: float,tip: float) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(dice.randf_range(-tip,tip),dice.randf()*TAU,dice.randf_range(-tip,tip))).scaled(Vector3.ONE*size),at)
