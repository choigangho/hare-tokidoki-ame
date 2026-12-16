extends "res://world/buildings/Structure.gd"
## LN144 윗집의 실제 기초선에서 계단 쪽으로 돌을 내고 가장 좁은 층계참은 비운다.
const STONE := ["8f897d","9c9484","a29c8e","918d86","a69c88"]
const CAP := "bbb3a1"
const JOINT := "605d56"
const WOOD := "624b3e"
const METAL := "545b5a"
var concrete: Texture2D
var timber: Texture2D
var placements: Array[Transform3D] = []

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in STONE or tint in [CAP,JOINT,WOOD]:
		mat.albedo_texture = timber if tint==WOOD else concrete
		mat.albedo_color *= Color(1.36,1.36,1.36)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE*.78
	return mat

func wall(a: Vector3,b: Vector3,top: float,rows: int) -> void:
	var axis := a.direction_to(b)
	var face := axis.cross(Vector3.UP)
	var frame := Basis(axis,Vector3.UP,face)
	var length := a.distance_to(b)
	var center := (a+b)*.5
	var height := rows*.303
	piece(center+Vector3.UP*(top-height*.5)-face*.053,Vector3(length,height,.21),JOINT,frame)
	var rng := RandomNumberGenerator.new()
	rng.seed = roundi(a.x*100)
	for row in range(rows):
		var start := 0.
		while start<length:
			var width := rng.randf_range(.52,.78)
			if start==0. and row%2==1:
				width = .31
			if start+width>length-.24:
				width = length-start
			var p := a+axis*(start+width*.5)+Vector3.UP*(top-.303*(row+.5))
			piece(p+face*.067,Vector3(width-.012,.291,rng.randf_range(.083,.099)),STONE[rng.randi_range(0,4)],frame)
			start += width
	piece(center+face*.03+Vector3.UP*(top+.04),Vector3(length+.012,.092,.22),CAP,frame)

func build(corner: Vector3,along: Vector3,stone: Texture2D,boards: Texture2D) -> void:
	concrete = stone
	timber = boards
	var face := along.cross(Vector3.UP)
	var frame := Basis(along,Vector3.UP,face)
	wall(corner-along*4.36,corner,9.35,11)
	# 두 집 사이 단차를 잇는 짧은 돌담 위에 세로 판재를 세운다.
	wall(Vector3(183.69,0,-85.55),Vector3(186.57,0,-85.55),8.27,10)
	for j in range(10):
		piece(Vector3(183.762+.109*j,9.026,-85.52),Vector3(.104,1.37,.038),WOOD)
	for y: float in [8.52,9.47]:
		piece(Vector3(184.25,y,-85.48),Vector3(1.16,.057,.056),WOOD)
	piece(Vector3(184.25,9.734,-85.51),Vector3(1.19,.056,.152),METAL)
	# 처마 끝에서 화단 뒤까지 이어지는 선홈통과 고정쇠
	var drain := corner-along*.19+face*.185
	piece(drain+Vector3.UP*9.33,Vector3(.079,5.29,.079),METAL,frame)
	span(drain+Vector3.UP*11.93,drain+Vector3.UP*12.026+face*.202,.081,.081,METAL)
	for y: float in [7.63,9.18,10.64,11.81]:
		piece(drain+Vector3.UP*y-face*.069,Vector3(.109,.043,.225),METAL,frame)
	# 화단은 계단 바깥선과 집 사이가 넓어지는 쪽부터 놓는다.
	var flowers := preload("res://world/buildings/Border.gd").new().build(true,false)
	var foliage := preload("res://world/buildings/Border.gd").new().build(false,false)
	for j in range(4):
		var depth := .255+.055*j
		var top := 7.39-.128*j
		var p := corner-along*(2.57-.65*j)+face*(.12+depth*.5)+Vector3.UP*top
		piece(p-Vector3.UP*(top-4.12+.035)*.5,Vector3(.65,top-4.12-.035,depth),STONE[j],frame)
		piece(p-Vector3.UP*.029,Vector3(.645,.065,depth+.022),CAP,frame)
		piece(p+Vector3.UP*.004,Vector3(.561,.014,depth-.065),"503c30",frame)
		for k in range(3):
			var plant := MeshInstance3D.new()
			plant.mesh = flowers if k==1 and j in [1,2] else foliage
			plant.position = p+along*(k-1)*.176
			plant.rotation.y = 1.7*j+.87*k
			plant.scale = Vector3.ONE*(.41+.068*j)
			add_child(plant)
	# 두 석축이 꺾이는 안쪽은 녹나무 화단까지 메운다.
	piece(Vector3(184.13,5.51,-85.066),Vector3(1.5,2.63,.913),STONE[1])
	piece(Vector3(184.13,6.85,-85.066),Vector3(1.51,.084,.93),CAP)
	piece(Vector3(184.13,6.9,-85.066),Vector3(1.4,.025,.81),"503c30")
	for j in range(7):
		var sprig := MeshInstance3D.new()
		sprig.mesh = flowers if j in [2,5] else foliage
		sprig.position = Vector3(183.58+.18*j,6.907,-85.06+.18*sin(j*2.))
		sprig.rotation.y = j*2.4
		sprig.scale = Vector3.ONE*(.68+.14*sin(j))
		add_child(sprig)
	# 화면 없는 검사에서는 MultiMesh의 변환을 다시 읽을 수 없어 그리기 직전 값을 보관한다.
	for tint: String in pieces:
		placements.append_array(pieces[tint])
	add_to_group("upper_masonry")
	finish_parts()

## 피아노 골목 윗집. 남쪽 앞마당에서 도로 쪽으로 꺾이는 돌담과 낮은 철책.
func piano_yard(stone: Texture2D,hill: Node3D,rock: Material) -> void:
	if rock:
		fork_bank(rock)
	concrete = stone
	var start := Vector3(.61,0,-76.68)
	var turn := Vector3(5.22,0,-72.07)
	var end := Vector3(8.12,0,-75.46)
	var along := start.direction_to(turn)
	var face := along.cross(Vector3.UP)
	# 옆집 보도와 연결된 앞마당의 철책은 아래 차도보다 최대 5 m 높다.
	var line := PackedVector3Array()
	var bounds := Rect2(Vector2(start.x,start.z),Vector2.ZERO)
	wall(start,turn,19.65,17)
	wall(turn-turn.direction_to(end)*.09,end,19.65,13)
	for pair: Array in [[start,turn],[turn,end]]:
		var a: Vector3 = pair[0]+Vector3.UP*19.73
		var b: Vector3 = pair[1]+Vector3.UP*19.73
		var divisions := ceili(a.distance_to(b)/1.42)
		for i in range(divisions*10):
			var p := a.lerp(b,float(i)/(divisions*10))
			if i%10==0:
				line.append(p-Vector3.UP*.08)
				bounds = bounds.expand(Vector2(p.x,p.z))
				piece(p+Vector3.UP*.41,Vector3(.044,.85,.044),METAL)
			else:
				piece(p+Vector3.UP*.437,Vector3(.013,.69,.013),METAL)
		for h: float in [.105,.79]:
			span(a+Vector3.UP*h,b+Vector3.UP*h,.033,.031,METAL)
	line.append(end+Vector3.UP*19.65)
	hill.rails.append(line)
	hill.limits.append(bounds.expand(Vector2(end.x,end.z)).grow(.35))
	piece(end+Vector3.UP*20.14,Vector3(.044,.85,.044),METAL)
	var ivy := preload("res://world/nature/BankPlants.gd").new()
	add_child(ivy)
	ivy.basis = Basis(along,Vector3.UP,face)
	ivy.position = start+face*.119+Vector3.UP*20.123
	ivy.leaves.rng.seed = 2253
	ivy.trailing(1.52,0,1.67,1.14)
	ivy.trailing(5.17,0,1.85,1.78)
	ivy.finish_vines()
	ivy.finish_parts()
	var blooms := preload("res://world/buildings/Border.gd").new().build(true)
	for j in range(3):
		var pot := MeshInstance3D.new()
		pot.mesh = blooms
		pot.position = turn-along*(.53+.47*j)-face*.39+Vector3.UP*19.65
		pot.rotation.y = 1.73*j
		add_child(pot)
	# 돌담 밑 비탈의 높이는 piano_lane.bank의 흙 표면과 맞춘다.
	var foliage := preload("res://world/buildings/Border.gd").new().build(false,false)
	for i in range(26):
		var x := 1.04+.15*i
		var depth := .44+.21*sin(i*1.91)
		var tuft := MeshInstance3D.new()
		tuft.mesh = foliage
		tuft.position = Vector3(x,18.72-.083*x-.84*depth,x+depth-77.29)
		tuft.rotation.y = 2.37*i
		tuft.scale = Vector3.ONE*(1.38+.49*sin(.51*i)+.24*cos(i*1.71))
		add_child(tuft)
	finish_parts()
	for child: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 88.
		child.visibility_range_end_margin = 6.


# 항구로 갈리는 비탈. 기단은 양쪽 난간 안쪽을 돌아가고 윗돌은 밭 쪽으로 물린다.
# 단면마다 밑점, 윗점, 뒤쪽 흙과 만나는 점을 같은 순서로 잇는다.
func fork_bank(rock: ShaderMaterial) -> void:
	var rows := [
		[Vector3(6.24,15.2,-67.68),Vector3(6.61,18.18,-67.4),Vector3(7.85,18.18,-67.1)],
		[Vector3(4.99,15.1,-66.86),Vector3(5.29,18.02,-66.6),Vector3(6.54,18.02,-66.28)],
		[Vector3(2.88,14.2,-64.26),Vector3(3.17,17.53,-64.12),Vector3(4.71,17.53,-64.)],
		[Vector3(2.05,13.8,-62.92),Vector3(2.63,17.33,-62.92),Vector3(4.44,17.33,-63.)],
		[Vector3(2.31,13.8,-61.97),Vector3(2.83,17.31,-62.26),Vector3(4.47,17.31,-62.67)],
		[Vector3(3.92,13.4,-60.75),Vector3(4.24,17.32,-61.23),Vector3(5.21,17.32,-62.31)],
		[Vector3(6.77,12.6,-59.77),Vector3(6.85,17.54,-60.32),Vector3(6.97,17.54,-61.37)],
		[Vector3(9.4,12.1,-59.58),Vector3(9.4,17.58,-60.12),Vector3(9.4,17.58,-61.25)],
		[Vector3(10.4,12.,-61.26),Vector3(10.4,17.58,-61.46),Vector3(10.45,17.58,-61.6)]]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var distance := 0.
	for i in range(rows.size()-1):
		var a: Array = rows[i]
		var b: Array = rows[i+1]
		var edge: Vector3 = b[1]-a[1]
		var length := edge.length()
		for j in 2:
			var along: Vector3 = b[j]-a[j]
			var normal := along.cross(a[j+1]-a[j]).normalized()
			for index: int in [0,2,1,2,3,1]:
				surface.set_normal(normal)
				surface.set_uv(Vector2(distance+length*(index%2),1))
				surface.add_vertex((a if index%2==0 else b)[j+(index>>1)])
		distance += length
		span(a[1],b[1],.24,.105,CAP)
		if i in [0,1,3,5,6]:
			var ivy := preload("res://world/nature/BankPlants.gd").new()
			add_child(ivy)
			ivy.position = a[1]+edge*.49+Vector3.UP*.46
			ivy.rotation.y = atan2(-edge.z,edge.x)
			ivy.rotate_object_local(Vector3.RIGHT,-.105)
			ivy.leaves.rng.seed = 4100+i
			ivy.trailing(0,.114,length*.81,1.43 if i!=3 else 2.05)
			ivy.finish_vines()
			ivy.finish_parts()

	var face := MeshInstance3D.new()
	face.mesh = surface.commit()
	var stone := rock.duplicate() as ShaderMaterial
	stone.set_shader_parameter("along_path",true)
	face.material_override = stone
	add_child(face)
