extends "res://world/districts/east/SchoolPass.gd"
## 체육관 북쪽의 타일 길. N099·N095·N087·N082·N076·N071·N069 사진에서 읽었다. 높이와 칸 수는 추정이다.
## 북쪽은 막돌 석축 위의 흙벽과 기와, 남쪽은 낮은 돌담이고 그 너머 3~5m 아래에 체육관 마당이 있다.
## s는 체육관 북쪽 벽의 동쪽 끝에서 서쪽으로 잰다. 바닥 자리는 tools/world/gym_lane.py와 같다.
const CENTER := [Vector3(248.6,22.60,-184.17),Vector3(250.44,22.71,-184.95),Vector3(251.82,22.76,-185.55),Vector3(253.2,22.78,-186.15),Vector3(254.58,22.89,-186.75),Vector3(255.96,22.92,-187.35),
	Vector3(257.34,22.98,-187.95),Vector3(258.72,23.18,-188.55),Vector3(260.1,23.33,-189.15),Vector3(261.48,23.31,-189.75),Vector3(262.86,23.26,-190.35),Vector3(264.24,23.29,-190.95),
	Vector3(265.62,23.40,-191.55),Vector3(267.05,23.40,-192.01),Vector3(268.49,23.31,-192.43),Vector3(269.94,23.27,-192.86),Vector3(271.2,23.32,-192.98)]
const HALL := Vector3(269.7,0,-185.2)
const HALL_X := Vector3(-.9656,0,.2602)
const HALL_LONG := 25.75
const COURT := 18.42
const RIBBED := "6#cdc2a0"
const HALL_PANEL := "2#b9a487"
const COLUMN := "2#c3ae90"

func build_gym_lane(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	gear = HareStreetProps.new()
	gear.name = "GymLaneGear"
	add_child(gear)
	path_tiles()
	north_wall()
	close("GymLaneWall_")
	parapet_wall()
	close("GymLanePara_")
	court()
	hall_front()
	close("GymHall_")
	wall = Transform3D.IDENTITY
	finish_tubes(tubes,12)
	gear.finish()

# 길 가운데 선에서 북쪽으로 d만큼 떨어진 줄
func side_line(d: float,first := 0,last := 99) -> Array:
	var out := []
	for i in range(first,mini(last,CENTER.size()-1)+1):
		var a: Vector3 = CENTER[maxi(i-1,0)]
		var c: Vector3 = CENTER[mini(i+1,CENTER.size()-1)]
		var u := Vector2(c.x-a.x,-(c.z-a.z)).normalized()
		out.append(Vector2(CENTER[i].x,-CENTER[i].z)+Vector2(-u.y,u.x)*d)
	return out

func center_height(p: Vector2) -> float:
	for i in range(1,CENTER.size()):
		if p.x<=CENTER[i].x:
			return lerpf(CENTER[i-1].y,CENTER[i].y,clampf((p.x-CENTER[i-1].x)/(CENTER[i].x-CENTER[i-1].x),0.,1.))
	return CENTER[-1].y

func path_tiles() -> void:
	var rows := []
	var north := side_line(1.18)
	var south := side_line(-1.10)
	var run := 0.
	for i in CENTER.size()-1:
		var y0: float = CENTER[i].y+.028
		var y1: float = CENTER[i+1].y+.028
		var long: float = Vector2(CENTER[i+1].x-CENTER[i].x,CENTER[i+1].z-CENTER[i].z).length()
		rows.append([[Vector3(south[i].x,y0,-south[i].y),Vector2(run,0.)],[Vector3(south[i+1].x,y1,-south[i+1].y),Vector2(run+long,0.)],
			[Vector3(north[i+1].x,y1,-north[i+1].y),Vector2(run+long,2.28)],[Vector3(north[i].x,y0,-north[i].y),Vector2(run,2.28)]])
		run += long
	tile_sheet(rows,"GymLaneTiles")
	# 석축 밑 물길과 덮개
	var edge := side_line(1.02)
	for i in edge.size()-1:
		var a: Vector2 = edge[i]
		var c: Vector2 = edge[i+1]
		span(Vector3(a.x,center_height(a)+.035,-a.y),Vector3(c.x,center_height(c)+.035,-c.y),.22,.02,"5a5852")
	grate(Vector3(257.6,23.04,-187.9),Vector2(.917,.399),Vector2(.5,.42))
	grate(Vector3(267.3,23.43,-191.95),Vector2(.95,.31),Vector2(.5,.42))

func north_wall() -> void:
	var line := [Vector2(254.7,188.18)]
	line.append_array(side_line(1.36,5,16))
	plaster_wall(line,center_height,func(p: Vector2) -> float: return lerpf(25.20,25.75,clampf((p.x-255.)/14.,0.,1.)),1.)
	for p: Vector2 in line:
		feet.append(Vector3(p.x,center_height(p),-p.y))
	# 석축에 끼운 콘크리트 기둥과 물구멍(N076)
	var post := Vector3(263.6,24.25,-191.97)
	piece(post,Vector3(.46,2.3,.34),"s#8b8579",Basis(Vector3.UP,.41)*Basis(Vector3.RIGHT,-.07))
	for i in 5:
		var p: Vector2 = line[1+i*2]
		piece(Vector3(p.x,center_height(p)+1.1,-p.y+.13),Vector3(.13,.10,.12),"22201d",Basis(Vector3.UP,.41))

# 낮은 돌담. 바깥쪽은 체육관 마당까지 이어지는 석축이다.
func parapet_wall() -> void:
	var line := side_line(-1.32,2,16)
	stones(line,func(_p: Vector2) -> float: return COURT-.1,func(p: Vector2) -> float: return center_height(p)-.05,1.,.05,"")
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var turn := turn_of(a,c)
		var m := (a+c)*.5
		var y := center_height(m)
		var long := a.distance_to(c)
		var from := Vector3(a.x,center_height(a),-a.y)
		var to := Vector3(c.x,center_height(c),-c.y)
		span(from+Vector3.UP*.40,to+Vector3.UP*.40,.30,.92,"s#6d695f")
		span(from+Vector3.UP*.88,to+Vector3.UP*.88,.36,.10,"s#807b70")
		for k in 2:
			piece(Vector3(m.x,y+.40,-m.y)+turn*Vector3((k-.5)*long*.5,0,0),Vector3(.02,.82,.315),"4b4841",turn)
		for k in 4:
			var p := a.lerp(c,k/4.)
			feet.append(Vector3(p.x,center_height(p),-p.y))

# 체육관 뒤쪽 마당. 벽을 따라 붉은 벽돌 길이 난다.
func court() -> void:
	var line := side_line(-1.30,2,16)
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var wall_at := func(x: float) -> float: return 185.2-(269.7-x)*.2694-.1
		prism([a,c,Vector2(c.x,wall_at.call(c.x)),Vector2(a.x,wall_at.call(a.x))],17.2,COURT,"s#8a8069")
	frame(HALL,HALL_X)
	b(9.4,COURT+.012,1.05,19.4,.03,1.15,"5#7a4438")
	b(9.4,COURT+.03,1.66,19.4,.08,.10,"s#8a867b")
	for item: Array in [[2.6,3.2,"shrub"],[5.4,3.5,"shrub"]]:
		plant(preload("res://world/buildings/Border.gd").new().build(false),wall*Vector3(item[0],COURT,item[1]),1.8)

# 북쪽 벽. 아래층은 큰 유리창, 가운데는 골판과 작은 창, 위층은 긴 창 띠다. 다섯 칸으로 나뉜다.
func hall_front() -> void:
	frame(HALL,HALL_X)
	const W := HALL_LONG
	const Z := .34
	b(W*.5,20.15,Z-.10,W,3.6,.20,"2#b8a58d")
	b(W*.5,22.12,Z+.02,W+.1,.62,.34,HALL_PANEL)
	b(W*.5,23.55,Z-.08,W,2.4,.20,RIBBED)
	b(W*.5,24.86,Z+.02,W+.1,.34,.34,HALL_PANEL)
	b(W*.5,26.45,Z-.08,W,3.0,.20,HALL_PANEL)
	b(W*.5,28.05,Z-.04,W+.1,.75,.26,RIBBED)
	b(W*.5,28.46,Z+.12,W+.3,.12,.55,"8f8570")
	for i in 6:
		var x := .22+i*(W-.44)/5.
		b(x,23.35,Z+.10,.46,10.0,.42,COLUMN)
	var bay := (W-.44)/5.
	for i in 5:
		var m := .22+(i+.5)*bay
		# 아래층 창
		b(m,20.45,Z+.03,bay-1.1,1.75,.05,"2a2f31")
		for k in 5:
			b(m-(bay-1.1)*.5+k*(bay-1.1)/4.,20.45,Z+.08,.06,1.80,.07,"c9c4b4")
		for y: float in [19.58,20.72,21.34]:
			b(m,y,Z+.08,bay-1.0,.06,.07,"c9c4b4")
		if i%2==0:
			hang("ac_round",m-1.5,COURT,Z+.42)
		else:
			hang("ac_slat",m+1.4,COURT,Z+.42)
		# 가운데 층의 작은 창 둘과 빗대
		for item: Array in [[24.25,.42,2.0],[23.15,.62,2.0]]:
			b(m+.3,item[0],Z+.06,item[2],item[1],.05,"4a5357")
			b(m+.3,item[0],Z+.09,item[2]+.10,.05,.05,"bdb7a6")
			for k in 4:
				b(m+.3-item[2]*.5+k*item[2]/3.,item[0],Z+.09,.045,item[1]+.05,.05,"bdb7a6")
		if i in [0,4]:
			for s: float in [-1.,1.]:
				bar(Vector3(m-s*(bay*.5-.3),22.45,Z+.12),Vector3(m+s*(bay*.5-.3),24.65,Z+.12),.09,"b7a78a")
		# 위층의 긴 창 띠
		b(m,26.45,Z+.05,bay-.6,1.55,.05,"34434c")
		for k in 7:
			b(m-(bay-.6)*.5+k*(bay-.6)/6.,26.45,Z+.10,.055,1.60,.06,"c2bba8")
		for y: float in [25.66,27.24]:
			b(m,y,Z+.10,bay-.5,.07,.08,"c2bba8")
		for k in 6:
			b(m-(bay-.6)*.5+(k+.5)*(bay-.6)/6.,25.34,Z+.04,(bay-.6)/6.-.08,.46,.04,"c9bfae")
	for x: float in [.62,W-.62]:
		pipe_at([Vector3(x,28.2,Z+.30),Vector3(x,18.5,Z+.30)],.06,"b9ab92")
	pipe_at([Vector3(W-3.2,21.75,Z+.26),Vector3(W-1.4,21.75,Z+.26),Vector3(W-1.4,19.0,Z+.26)],.05,"d8d4c8")
