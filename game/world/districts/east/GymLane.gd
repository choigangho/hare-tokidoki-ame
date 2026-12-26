extends "res://world/districts/east/SchoolPass.gd"
## 체육관 북쪽의 타일 길. N099·N095·N087·N082·N076·N071·N069 사진에서 읽었다. 높이와 칸 수는 추정이다.
## 북쪽은 막돌 석축 위의 흙벽과 기와, 남쪽은 낮은 돌담이고 그 너머 3~5m 아래에 체육관 마당이 있다.
## s는 체육관 북쪽 벽의 동쪽 끝에서 서쪽으로 잰다. 바닥 자리는 tools/world/gym_lane.py와 같다.
# 갈림길에서 신사 앞마당까지 곧게 오르는 길의 가운데. 사진 네 자리와 항공사진에서 쟀다(docs/world/lane_lock.md 3번).
# 원본은 동쪽 끝에서 여섯 단을 올라 앞마당에 든다. 앞마당이 아직 1.2m 낮아 지금은 평평하게 잇는다.
const CENTER := [Vector3(249.22,22.62,-182.76),Vector3(250.88,22.69,-183.43),Vector3(252.53,22.75,-184.1),Vector3(254.33,22.83,-184.82),Vector3(256.12,22.9,-185.55),Vector3(258.14,22.98,-186.43),
	Vector3(260.16,23.06,-187.3),Vector3(262.17,23.14,-188.18),Vector3(264.19,23.21,-189.06),Vector3(266.21,23.29,-189.94),Vector3(268.32,23.38,-190.85),Vector3(270.43,23.44,-191.77),
	Vector3(271.36,23.37,-192.18)]
# 타일 반폭, 담 발치까지, 남쪽 낮은 돌담의 가운데까지
const HALF := .68
const NORTH_FOOT := 1.22
const SOUTH_WALL := -1.02
const HALL := Vector3(269.7,0,-185.2)
const HALL_X := Vector3(-.9656,0,.2602)
const HALL_LONG := 25.75
const COURT := 18.42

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
	court_end()
	hall_front(village)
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
	var north := side_line(HALF)
	var south := side_line(-HALF)
	# 첫 줄은 갈림길 비탈의 끝 줄을 그대로 받는다.
	var last: Array = load("res://world/districts/east/NorthSteps.gd").plan().ramp[-1]
	north[0] = Vector2(last[0],last[1])
	south[0] = Vector2(last[2],last[3])
	var run := 0.
	for i in CENTER.size()-1:
		var y0: float = CENTER[i].y+.012
		var y1: float = CENTER[i+1].y+.012
		var long: float = Vector2(CENTER[i+1].x-CENTER[i].x,CENTER[i+1].z-CENTER[i].z).length()
		rows.append([[Vector3(north[i].x,y0,-north[i].y),Vector2(run,0.)*TILE_FIT],[Vector3(north[i+1].x,y1,-north[i+1].y),Vector2(run+long,0.)*TILE_FIT],
			[Vector3(south[i+1].x,y1,-south[i+1].y),Vector2(run+long,HALF*2.)*TILE_FIT],[Vector3(south[i].x,y0,-south[i].y),Vector2(run,HALF*2.)*TILE_FIT]])
		run += long
	HareLaneTiles.lay(self,rows,grain,"GymLaneTiles",HareLaneTiles.COARSE)
	# 길 밑을 채운다. 남쪽은 낮은 돌담의 막돌 면이 가린다.
	var bank := side_line(NORTH_FOOT+.1)
	var edge := side_line(SOUTH_WALL)
	bank[0] = Vector2(248.45,184.05)
	edge[0] = Vector2(249.84,181.68)
	for i in CENTER.size()-1:
		prism([edge[i],edge[i+1],bank[i+1],bank[i]],17.6,minf(CENTER[i].y,CENTER[i+1].y)-.03,"s#5d5a50")

# 갈림길 모퉁이에서 길 끝까지 이어지는 신사 담(TempleWall.gd)
func north_wall() -> void:
	var line := ROAD_LINE.duplicate()
	line.reverse()
	var road := line.size()-1
	line.append_array(NORTH_LINE.slice(1,4))
	var coursed := line.size()-1
	line.append_array(side_line(NORTH_FOOT,1,11))
	# 돌문 기둥까지
	line.append(Vector2(272.6,194.22))
	var low := func(p: Vector2) -> float:
		if p.x<245.75 and p.y>182.6:
			return lerpf(22.45,22.90,clampf((p.y-183.)/4.5,0.,1.))
		return lerpf(22.25,22.62,clampf((p.x-245.7)/3.5,0.,1.)) if p.x<249.22 else center_height(p)
	var top := func(p: Vector2) -> float:
		return 24.75+.035*absf(p.x-245.7)+.02*(p.y-182.5) if p.x<253. else lerpf(25.20,25.75,clampf((p.x-255.)/14.,0.,1.))
	var masonry: Node3D = load("res://world/districts/east/TempleWall.gd").new()
	masonry.name = "TempleWall"
	add_child(masonry)
	masonry.grain = grain
	masonry.timber = timber
	masonry.rubble = rubble
	masonry.raise(line,low,top,road,coursed)
	# 석축과 낮은 담 밑으로 타일 가장자리를 덮은 시멘트 턱. 벽 쪽이 조금 높다.
	var inner := side_line(HALF-.03)
	inner[0] = Vector2(248.80,183.47)
	masonry.edge(side_line(NORTH_FOOT),inner,.12,.018,center_height)
	behind()
	masonry.edge(side_line(.03-HALF),side_line(SOUTH_WALL+.08),.018,.03,center_height)
	for p: Vector2 in line.slice(coursed+1):
		feet.append(Vector3(p.x,center_height(p),-p.y))
	# 석축에 기대 세운 콘크리트 기둥(N076)
	var post := Vector3(262.34,24.12,-189.35)
	var lie := Basis(Vector3.UP,.41)*Basis(Vector3.RIGHT,-.09)
	for side: float in [-1.,1.]:
		piece(post+lie*Vector3(side*.10,0,0),Vector3(.15,2.35,.24),"s#5a564e",lie)
	piece(post-lie*Vector3(0,0,.03),Vector3(.10,2.31,.20),"s#59554c",lie)

# 담을 길 쪽으로 옮긴 만큼 비는 담 뒤를 흙으로 채운다. 담 너머로만 보인다.
func behind() -> void:
	var front := side_line(NORTH_FOOT+.10,1,11)
	var back := side_line(NORTH_FOOT+.10,1,11)
	for i in back.size():
		# 옛 길의 북쪽 담이 서 있던 줄까지
		back[i] = Vector2(back[i].x-.75,maxf(back[i].y+.2,lerpf(186.6,194.6,clampf((back[i].x-250.4)/18.,0.,1.))))
	# 돌문 기둥 앞까지
	front.append(Vector2(271.7,193.75))
	back.append(Vector2(271.0,194.8))
	for i in front.size()-1:
		prism([front[i],front[i+1],back[i+1],back[i]],21.8,24.45,"s#5d5a40")

# 낮은 돌담. 바깥쪽은 체육관 마당까지 이어지는 석축이다.
func parapet_wall() -> void:
	var line := side_line(SOUTH_WALL,2,11)
	var masonry := get_node("TempleWall")
	masonry.kerb(line,center_height,COURT-.5)
	for i in line.size()-1:
		for k in 4:
			var p: Vector2 = (line[i] as Vector2).lerp(line[i+1],k/4.)
			feet.append(Vector3(p.x,center_height(p),-p.y))

# 체육관 뒤쪽 마당. 벽을 따라 붉은 벽돌 길이 난다.
func court() -> void:
	var line := side_line(SOUTH_WALL,2,11)
	line.push_front(Vector2(252.4,182.9))
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var wall_at := func(x: float) -> float: return 185.2-(269.7-x)*.2694-.1
		prism([a,c,Vector2(c.x,wall_at.call(c.x)),Vector2(a.x,wall_at.call(a.x))],17.2,COURT,"s#8a8069")
	frame(HALL,HALL_X)
	b(9.4,COURT+.012,1.05,19.4,.03,1.15,"5#7a4438")
	b(9.4,COURT+.03,1.66,19.4,.08,.10,"s#8a867b")
	for item: Array in [[2.6,2.5,"shrub"],[5.4,2.5,"shrub"]]:
		plant(preload("res://world/buildings/Border.gd").new().build(false),wall*Vector3(item[0],COURT,item[1]),1.8)

# 마당 동쪽 끝의 막돌 석축. 뒤는 앞마당 옆 풀밭까지 흙으로 채운다.
func court_end() -> void:
	var line := [Vector2(270.86,190.86),Vector2(270.62,189.1),Vector2(270.42,187.3),Vector2(270.22,185.6)]
	var tops := [23.2,22.9,22.4,21.8]
	get_node("TempleWall").rubble_wall(line,[COURT-.4,COURT-.4,COURT-.4,COURT-.4],tops,0,3,1107)
	var back := [Vector2(272.0,191.5),Vector2(271.75,189.4),Vector2(271.5,187.4),Vector2(271.2,185.6)]
	for i in 3:
		prism([line[i],back[i],back[i+1],line[i+1]],17.6,tops[i+1]-.04,"s#5d5a40")
	prism([Vector2(270.5,190.6),Vector2(270.1,192.3),Vector2(271.2,192.6),Vector2(271.9,191.3)],17.6,23.30,"s#5d5a40")

# 북쪽 벽
func hall_front(ground: Node3D) -> void:
	frame(HALL,HALL_X)
	# 벽과 창은 GymNorth.gd가 만든다. 서쪽 칸의 실외기는 PassProps.gd에 있다.
	HareGymNorth.raise(self,ground,HALL,HALL_X)
	for item: Array in [["ac_round",5.3],["ac_slat",9.0],["ac_round",13.2]]:
		hang(item[0],item[1],COURT,.78)
