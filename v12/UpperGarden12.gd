extends "res://Structure12.gd"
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
	var flowers := preload("res://Border12.gd").new().build(true,false)
	var foliage := preload("res://Border12.gd").new().build(false,false)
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
