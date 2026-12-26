extends "res://world/districts/east/SchoolPass.gd"
## 북쪽 타일 계단과 갈림길. 곧게 열일곱 단을 오른 뒤 부채꼴로 돌며 넓어지고,
## 왼쪽은 두 단 더 올라 신사 뒤 윗길로, 오른쪽은 좁은 비탈로 체육관 뒤 길에 이어진다.
## 자리와 높이는 NorthSteps.json 하나에 있다. tools/world/school_pass.py가 같은 값으로 걷는 바닥을 굽는다.
## 난간·돌기둥·쇠 덮개는 PassProps.gd가 놓는다.
const PLAN := "res://world/districts/east/NorthSteps.json"
const LANDING_UP := Vector2(-.34,.94)
const RAMP_WAY := Vector2(.869,.495)

static func plan() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(PLAN))

func climb_steps(village: Node3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	var spots := plan()
	flight(village,spots)
	landing(spots.landing)
	plates(spots.plate,spots.landing)
	ramp(spots)
	kerb(village,spots.kerb)
	behind()
	close("NorthSteps_")

func flight(village: Node3D,spots: Dictionary) -> void:
	HareTileSteps.turned(self,village,spots.steps,spots.low,spots.rise,"NorthFlight")
	# 단 속을 채우는 콘크리트. 앞면은 타일 뒤로 물린다.
	for item: Dictionary in spots.steps:
		var y: float = spots.low+spots.rise*item.level-.012
		for i in (item.front as Array).size()-1:
			var ring := []
			for q: Array in [[i,.12],[i+1,.12],[i+1,1.05],[i,1.05]]:
				ring.append(flat(item.front[q[0]]).lerp(flat(item.back[q[0]]),q[1]))
			prism(ring,17.4,y,"s#57534c")
	# 석축이 계단에서 물러나는 첫 세 단의 왼쪽 틈
	for i in 3:
		var left := flat(spots.steps[i].front[0])
		var next := flat(spots.steps[i].back[0])
		prism([Vector2(241.5,left.y),left+Vector2(.03,.02),next+Vector2(.03,.02),Vector2(241.6,next.y)],18.2,spots.low+spots.rise*(i+1)+.03,CONCRETE)

static func flat(p: Array) -> Vector2:
	return Vector2(p[0],p[1])

static func rise_to(p: Vector2,y: float) -> Vector3:
	return Vector3(p.x,y,-p.y)

# 바닥 네모 한 칸. 타일 줄은 way를 따르고 이웃 칸과 이어진다.
func tiles(ring: Array,way: Vector2) -> Array:
	var side := Vector2(way.y,-way.x)
	return ring.map(func(p: Vector3) -> Array: return [p,Vector2(Vector2(p.x,-p.z).dot(way),Vector2(p.x,-p.z).dot(side))*TILE_FIT])

func landing(rows: Array) -> void:
	var way := LANDING_UP.normalized()
	var cells := []
	for i in rows.size()-1:
		var a: Array = rows[i]
		var c: Array = rows[i+1]
		cells.append(tiles([rise_to(Vector2(a[0],a[1]),a[4]+.012),rise_to(Vector2(c[0],c[1]),c[4]+.012),rise_to(Vector2(c[2],c[3]),c[4]+.012),rise_to(Vector2(a[2],a[3]),a[4]+.012)],way))
		prism([Vector2(a[0],a[1]),Vector2(a[2],a[3]),Vector2(c[2],c[3]),Vector2(c[0],c[1])],21.2,a[4]-.02,DARK_CONCRETE)
	HareLaneTiles.lay(self,cells,grain,"NorthLanding",HareLaneTiles.COARSE)

# 층계참에서 윗길까지 도랑을 덮은 긴 철판(N102 h000)
func plates(line: Array,rows: Array) -> void:
	var a := up_at(line[0])
	var c := up_at(line[1])
	var n := roundi(a.distance_to(c)/.92)
	for i in n:
		var from := on_landing(a.lerp(c,float(i)/n),rows)
		var to := on_landing(a.lerp(c,(i+1.)/n),rows)
		var turn := Basis.looking_at(to-from)
		var at := (from+to)*.5
		piece(at,Vector3(.44,.014,a.distance_to(c)/n-.012),["s#5b5e5f","s#626566"][i%2],turn)
		for side: float in [-.2,.2]:
			piece(at+turn*Vector3(side,.004,0),Vector3(.03,.012,a.distance_to(c)/n-.012),"s#4a4c4d",turn)

# 층계참 타일 바로 위. 줄마다 양 끝 북쪽 자리가 달라 가운데로 잰다.
static func on_landing(p: Vector3,rows: Array) -> Vector3:
	for i in rows.size()-1:
		var n0: float = (rows[i][1]+rows[i][3])*.5
		var n1: float = (rows[i+1][1]+rows[i+1][3])*.5
		if -p.z<=n1 or i==rows.size()-2:
			return Vector3(p.x,lerpf(rows[i][4],rows[i+1][4],clampf((-p.z-n0)/(n1-n0),0.,1.))+.030,p.z)
	return p

static func up_at(p: Array) -> Vector3:
	return Vector3(p[0],p[2],-p[1])

func ramp(spots: Dictionary) -> void:
	var way := RAMP_WAY.normalized()
	var cells := []
	var rows: Array = spots.ramp
	for i in rows.size()-1:
		var a: Array = rows[i]
		var c: Array = rows[i+1]
		cells.append(tiles([rise_to(Vector2(a[0],a[1]),a[4]+.012),rise_to(Vector2(c[0],c[1]),c[4]+.012),rise_to(Vector2(c[2],c[3]),c[4]+.012),rise_to(Vector2(a[2],a[3]),a[4]+.012)],way))
		var out := Vector2(way.y,-way.x)*.30
		prism([Vector2(a[0],a[1])-out*1.6,Vector2(a[2],a[3])+out,Vector2(c[2],c[3])+out,Vector2(c[0],c[1])-out*1.6],17.4,a[4]-.02,DARK_CONCRETE)
	HareLaneTiles.lay(self,cells,grain,"NorthRamp",HareLaneTiles.COARSE)
	# 돌기둥이 선 자리의 타일 조각
	var patch: Array = spots.plinth
	var level: float = spots.marker[2]
	cells = []
	for i in range(1,patch.size()-1):
		cells.append(tiles([rise_to(flat(patch[0]),level),rise_to(flat(patch[i+1]),level),rise_to(flat(patch[i]),level),rise_to(flat(patch[i]),level)],way))
	HareLaneTiles.lay(self,cells,grain,"NorthPlinth",HareLaneTiles.COARSE)
	prism(patch.map(flat),21.2,level-.02,DARK_CONCRETE)
	# 비탈과 신사 담 사이의 시멘트 턱. 담 쪽이 조금 높다.
	var bank := []
	for i in (spots.gutter as Array).size()-1:
		var a: Array = spots.gutter[i]
		var c: Array = spots.gutter[i+1]
		var y0: float = rows[i+1][4]
		var y1: float = rows[i+2][4]
		var ring := [rise_to(Vector2(a[2],a[3]),y0+(.0 if i==0 else .07)),rise_to(Vector2(c[2],c[3]),y1+.07),rise_to(Vector2(c[0],c[1]),y1+.018),rise_to(Vector2(a[0],a[1]),y0+(-.03 if i==0 else .018))]
		bank.append([ring,ring.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.z))])
	wall = Transform3D.IDENTITY
	sheet(bank,part_material("w#4c4943"),"NorthRampEdge")

# 계단과 비탈 오른쪽의 콘크리트 턱과 그 아래 체육관 마당 쪽 막돌 면
func kerb(village: Node3D,line: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var chance := RandomNumberGenerator.new()
	chance.seed = 111
	var feet_line := []
	var tops_line := []
	var outer := HareTileSteps.offset_line(line.map(flat),.12)
	for i in line.size():
		feet_line.append(rise_to(outer[i],17.95))
		tops_line.append(rise_to(outer[i],maxf(18.0,line[i][2]-.42)))
		if i==line.size()-1:
			break
		var a := rise_to(flat(line[i]),line[i][2]-.62)
		var c := rise_to(flat(line[i+1]),line[i+1][2]-.62)
		StoneFace.cement(st,a,c,.62,.29,chance,"8e8a80","4a463c",.55)
		for k in maxi(1,ceili(a.distance_to(c)/.3)):
			feet.append(a.lerp(c,k*.3/a.distance_to(c))+Vector3.UP*.62)
	StoneFace.cement_done(st,self,village,"NorthKerb")
	StoneFace.wall(self,village,feet_line,tops_line,1.,.30,StoneFace.RUST,"NorthKerbStone",112,1.,.8,{"laid":-30.,"plain":true})

# 신사 담을 길 쪽으로 옮긴 만큼 비는 담 뒤를 흙으로 채운다. 담 너머로만 보인다.
func behind() -> void:
	var front := [Vector2(246.0,183.0),Vector2(247.4,183.65),Vector2(248.7,184.4),Vector2(249.9,185.15),Vector2(251.35,185.95),Vector2(253.7,187.3),Vector2(255.15,188.1),Vector2(256.5,188.9),Vector2(257.9,189.7),Vector2(259.3,190.4)]
	var back := [Vector2(245.5,185.4),Vector2(246.9,185.8),Vector2(248.3,186.2),Vector2(249.9,186.8),Vector2(252.2,187.8),Vector2(253.9,188.5),Vector2(255.3,189.1),Vector2(256.7,189.7),Vector2(258.1,190.3),Vector2(259.3,190.7)]
	for i in front.size()-1:
		prism([front[i],front[i+1],back[i+1],back[i]],21.5,24.30+.02*i,"s#5d5a40")
	prism([Vector2(246.0,183.0),Vector2(245.95,183.6),Vector2(245.5,185.4)],21.5,24.3,"s#5d5a40")
	prism([Vector2(245.5,185.4),Vector2(244.0,189.4),Vector2(244.9,189.4),Vector2(246.5,185.7)],21.5,24.3,"s#5d5a40")
