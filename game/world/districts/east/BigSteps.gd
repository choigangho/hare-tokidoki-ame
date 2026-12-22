extends "res://world/districts/east/SchoolFront.gd"
## 학교 앞 큰 계단. N179·N189 사진에서 읽었다.
## 넓은 화강암 단, 도로 쪽의 낮은 담, 석축 쪽의 긴 갓돌, 지붕 달린 마을 지도판과 붉은 가로등이다.
## 단의 자리와 높이는 tools/world/grove_steps.py를 따른다. 지도판의 글과 그림은 지어낸 것이다.

func build_big(records: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	if not records.has("LN039") or not records.has("LN039_upper"):
		push_error("[town] 큰 계단 자료 누락")
		return
	treads(records.LN039.lips)
	treads(records.LN039_upper.lips)
	edges(records.LN039.lips)
	upper_edges(records.LN039_upper.lips)
	# 석축 뒤로 땅이 비는 곳을 메운다.
	prism([Vector2(231.6,135.6),Vector2(239.3,134.95),Vector2(239.9,136.6),Vector2(240.0,138.2),Vector2(231.6,137.6)],10.6,15.2,"s#6f6a5c")
	close("BigSteps_")
	map_board()
	red_lamp()
	pines([[Vector3(231.6,13.6,-129.6),1.15],[Vector3(229.4,14.2,-129.2),.9],[Vector3(231.0,14.6,-137.4),1.1]])
	finish_tubes(tubes,14)
	close("BigStepsFoot_")

func foot_of(lip: Array,k: int) -> Vector3:
	return Vector3(lip[k*3],lip[k*3+2],-lip[k*3+1])

# 아래 계단 양쪽. 왼쪽(도로 쪽)은 옆면을 돌로 쌓고 윗부분을 시멘트 담으로 막았다.
func edges(lips: Array) -> void:
	var first := foot_of(lips[0],0)
	var last := foot_of(lips[-1],0)
	var out := (foot_of(lips[0],0)-foot_of(lips[0],1)).normalized()
	for i in lips.size():
		var a := foot_of(lips[i],0)+out*.20
		var next := (foot_of(lips[mini(i+1,lips.size()-1)],0)+out*.20) if i+1<lips.size() else a+Vector3(-1.75,0,0)
		var road := road_at(Vector2(a.x,-a.z)+Vector2(0,-1.1))
		if is_nan(road):
			road = 11.4
		var mid := (a+next)*.5
		var w := absf(next.x-a.x)
		piece(Vector3(mid.x,(road-.3+a.y+.02)*.5,mid.z),Vector3(w+.01,a.y+.32-road,.30),"rubble")
	var from := first+out*.20+Vector3(-1.2,.86,0)
	var to := last+out*.20+Vector3(-.2,.62,0)
	span(from,to,.24,.62,CEMENT)
	span(from+Vector3.UP*.33,to+Vector3.UP*.33,.32,.07,"s#6a675f")
	span(to,to+Vector3(-1.6,0,0),.24,.62,CEMENT)
	span(to+Vector3.UP*.33,to+Vector3(-1.6,.33,0),.32,.07,"s#6a675f")
	# 아래 끝의 낮은 갓돌
	span(first+out*.20+Vector3(.12,.02,0),from+Vector3(.02,-.52,0),.30,.24,"s#8a877e")
	# 석축 쪽의 길고 넓은 화강암 갓돌
	var side := -out
	var low := foot_of(lips[0],1)+side*.30+Vector3(.15,.06,0)
	var high := foot_of(lips[-1],1)+side*.30+Vector3(0,.10,0)
	for i in 5:
		span(low.lerp(high,i/5.),low.lerp(high,(i+.985)/5.),.40,.26,STONE[(i*2)%5])

# 위쪽 굽은 계단의 낮은 담. 막는 선은 옛 난간 자리와 같다.
func upper_edges(lips: Array) -> void:
	for k in 2:
		var prev := Vector3.ZERO
		for i in range(0,lips.size(),2):
			var a := foot_of(lips[i],k)
			var other := foot_of(lips[i],1-k)
			var out := (a-other)
			out.y = 0.
			var p := a+out.normalized()*.27
			if i>0 and not (k==0 and i>=20 and i<=23):
				span(prev+Vector3.UP*.08,p+Vector3.UP*.08,.30,.72,"rubble")
				span(prev+Vector3.UP*.47,p+Vector3.UP*.47,.36,.09,STONE[(i>>1)%5])
			prev = p

# 지붕을 얹은 마을 지도판, 물확 화단과 작은 돌기둥
func map_board() -> void:
	var foot := Vector3(239.62,11.45,-135.0)
	var y := road_at(Vector2(240.6,134.4))
	if not is_nan(y):
		foot.y = y
	var look := Basis(Vector3.UP,.62)
	const WOOD := "4b372b"
	for x: float in [-.82,.82]:
		piece(foot+look*Vector3(x,1.25,0),Vector3(.11,2.6,.11),WOOD,look)
	piece(foot+look*Vector3(0,1.72,0),Vector3(1.55,1.10,.07),WOOD,look)
	piece(foot+look*Vector3(0,1.72,.04),Vector3(1.44,.98,.02),"cfd9c6",look)
	# 바다, 선로, 길, 집을 색 조각으로만 그린다.
	piece(foot+look*Vector3(0,1.34,.052),Vector3(1.44,.20,.006),"7fa9bd",look)
	piece(foot+look*Vector3(0,1.50,.054),Vector3(1.40,.018,.006),"4a4d50",look*Basis(Vector3.BACK,.05))
	for i in 7:
		piece(foot+look*Vector3(-.6+i*.2,1.82+.10*sin(i*2.1),.054),Vector3(.30,.014,.006),"d8b06a",look*Basis(Vector3.BACK,sin(i*1.7)))
	for i in 16:
		piece(foot+look*Vector3(-.62+fmod(i*.387,1.24),1.60+fmod(i*.231,.52),.056),Vector3(.045,.045,.006),["b8553f","6f8a55","5a6f8f"][i%3],look)
	piece(foot+look*Vector3(0,1.02,.02),Vector3(1.55,.26,.06),"2f5f9c",look)
	piece(foot+look*Vector3(-.12,1.02,.055),Vector3(1.05,.05,.006),"e6e9ea",look)
	piece(foot+look*Vector3(.60,1.02,.055),Vector3(.20,.05,.006),"e6e9ea",look)
	for side: float in [-1.,1.]:
		var turn := look*Basis(Vector3.RIGHT,side*.36)
		piece(foot+look*Vector3(0,2.62,side*.24),Vector3(2.15,.06,.56),"5f7464",turn)
		for i in 8:
			piece(foot+look*Vector3(-.95+i*.27,2.665,side*.24),Vector3(.035,.03,.56),"738a78",turn)
	piece(foot+look*Vector3(0,2.74,0),Vector3(2.2,.09,.14),"53655a",look)
	feet.append(foot)
	feet.append(foot+look*Vector3(.7,0,0))
	feet.append(foot+look*Vector3(-.7,0,0))
	# 네모 돌 화단과 풀
	var bed := foot+look*Vector3(1.25,0,-.10)
	piece(bed+Vector3.UP*.30,Vector3(.80,.66,.70),"s#7d7b74",look)
	piece(bed+Vector3.UP*.635,Vector3(.66,.02,.56),"4a4033",look)
	plant(preload("res://world/buildings/Border.gd").new().build(false,false),bed+Vector3.UP*.62,1.15)
	feet.append(bed)
	# 작은 돌기둥. 글은 새기지 않았다.
	var post := foot+look*Vector3(-.55,0,.72)
	piece(post+Vector3.UP*.42,Vector3(.20,.95,.20),"s#8f8c84",look)
	piece(post+Vector3.UP*.91,Vector3(.14,.06,.14),"s#8f8c84",look)
	feet.append(post)

# 왼쪽 아래 모서리의 붉은 갓등
func red_lamp() -> void:
	const RED := "7a3a34"
	var foot := Vector3(239.55,11.2,-129.75)
	var y := road_at(Vector2(239.7,129.4))
	if not is_nan(y):
		foot.y = y
	tube(tubes,foot+Vector3.UP*.45,.12,.95,RED)
	tube(tubes,foot+Vector3.UP*.95,.15,.10,RED)
	tube(tubes,foot+Vector3.UP*2.55,.062,3.3,RED)
	for h: float in [1.6,3.0,4.1]:
		tube(tubes,foot+Vector3.UP*h,.085,.07,RED)
	# 갈고리처럼 휘어 내려온 팔
	var hook := foot+Vector3.UP*4.2
	var prev := hook
	for i in range(1,13):
		var a := PI*i/12.
		var p := hook+Vector3(-.30+.30*cos(a),.34*sin(a),0)
		span(prev,p,.05,.05,RED)
		prev = p
	tube(tubes,prev-Vector3.UP*.10,.05,.20,RED)
	tube(tubes,prev-Vector3.UP*.22,.20,.10,RED)
	tube(tubes,prev-Vector3.UP*.30,.26,.05,RED)
	var ball := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = .17
	shape.height = .32
	ball.mesh = shape
	ball.position = prev-Vector3.UP*.44
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("d9d6c8")
	glass.roughness = .3
	ball.material_override = glass
	add_child(ball)
	feet.append(foot)
