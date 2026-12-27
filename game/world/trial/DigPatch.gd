class_name HareDigPatch extends Node3D
## 삽으로 팔 수 있는 네모난 땅. 높이표 한 장이라 굴처럼 옆으로 파고들지는 못한다.
## 파낸 만큼 던진 자리에 쌓이고, 너무 가파르면 무너져 내린다. 밑에 묻힌 것보다 아래로는 파이지 않는다.
const CELL := .075
const FIRM := 1.7
const LOOSE := .85
const DEEP := 1.7
var count := 56
## 한 삽이 넓게 떠내고 쌓는 정도
var broad := 1.
var high := PackedFloat32Array()
var bed := PackedFloat32Array()
## 원래 겉흙이면 0, 파헤친 흙이면 1
var worked := PackedFloat32Array()
var solid: StaticBody3D
var shown: MeshInstance3D
var hull := ConcavePolygonShape3D.new()
var cover_was := 0.
var buried: Callable

## ground(x,z) 는 겉흙 높이, under(x,z) 는 묻힌 것의 윗면(없으면 -INF)
func lay(at: Vector2,size: float,ground: Callable,under: Callable,skin: Material) -> void:
	count = roundi(size/CELL)
	position = Vector3(at.x,0,at.y)
	buried = under
	for k in range(count+1):
		for i in range(count+1):
			var x := at.x+i*CELL
			var z := at.y+k*CELL
			var top: float = ground.call(x,z)
			high.append(top)
			bed.append(maxf(top-DEEP,float(under.call(x,z))-.05))
			worked.append(0.)
	solid = StaticBody3D.new()
	solid.set_meta("surface","dirt")
	solid.set_meta("dig",self)
	hull.backface_collision = true
	var holder := CollisionShape3D.new()
	holder.shape = hull
	solid.add_child(holder)
	shown = MeshInstance3D.new()
	shown.material_override = skin
	solid.add_child(shown)
	add_child(solid)
	rebuild()

func spot(i: int,k: int) -> int:
	return k*(count+1)+i

func height(p: Vector3) -> float:
	var x := clampf((p.x-position.x)/CELL,0.,count-.001)
	var z := clampf((p.z-position.z)/CELL,0.,count-.001)
	var i := int(x)
	var k := int(z)
	return lerpf(lerpf(high[spot(i,k)],high[spot(i+1,k)],x-i),lerpf(high[spot(i,k+1)],high[spot(i+1,k+1)],x-i),z-k)

func inside(p: Vector3) -> bool:
	var edge := .3
	var far := count*CELL-edge
	return p.x-position.x>edge and p.z-position.z>edge and p.x-position.x<far and p.z-position.z<far

## 겨눈 데를 조금 고쳐 준다. 파야 할 것이 바로 옆에 있으면 그쪽을 판다.
func lure(p: Vector3) -> Vector3:
	return p

## 묻힌 단단한 것을 칠 때 나는 소리(BodySound.play_made)
func knock_sound(_p: Vector3) -> String:
	return "tile"

## 묻힌 것까지 남은 흙 두께
func cover(p: Vector3) -> float:
	cover_was = maxf(0.,height(p)-float(buried.call(p.x,p.z)))
	return cover_was

func dump_spot(from: Vector3,side: Vector3,way: Vector3) -> Vector3:
	var best := from+side*1.25+way*.1
	# 가장자리를 넘으면 반대쪽에 던진다.
	if not inside(best):
		best = from-side*1.25+way*.1
	var far := count*CELL-.75
	best.x = clampf(best.x,position.x+.75,position.x+far)
	best.z = clampf(best.z,position.z+.75,position.z+far)
	best.y = height(best)
	return best

## 한 삽을 떠낸다. 돌려주는 값은 떠낸 부피(세제곱미터)
func scoop(p: Vector3,way: Vector3,deep: float,scrape: bool) -> float:
	var gone := 0.
	var side := Vector3(-way.z,0,way.x)
	var wide := (.2 if not scrape else .3)*broad
	var long := (.21 if not scrape else .32)*broad
	var top := height(p)
	for k in range(1,count):
		for i in range(1,count):
			var by := Vector3(position.x+i*CELL-p.x,0,position.z+k*CELL-p.z)
			if absf(by.x)>.4*broad or absf(by.z)>.4*broad:
				continue
			var far := Vector2(by.dot(side)/wide,(by.dot(way)-.04)/long).length()
			if far>=1.25:
				continue
			var at := spot(i,k)
			var goal := maxf(top-deep*(1.-smoothstep(.55,1.25,far)),bed[at])
			if scrape:
				goal = maxf(high[at]-.16*(1.-smoothstep(.6,1.25,far)),bed[at])
			if goal<high[at]:
				gone += (high[at]-goal)*CELL*CELL
				high[at] = goal
				worked[at] = 1.
	slump()
	rebuild()
	return gone

# 파낸 흙은 부풀어 1.25배로 쌓인다.
func heap(p: Vector3,size: float) -> void:
	var r := .2*broad
	var total := 0.
	var near := {}
	for k in range(1,count):
		for i in range(1,count):
			var far := Vector2(position.x+i*CELL-p.x,position.z+k*CELL-p.z).length()/r
			if far<1.6:
				var w := exp(-far*far*2.2)*(1.+.35*sin(i*2.3+k*1.7))
				near[spot(i,k)] = w
				total += w
	for at: int in near:
		high[at] += size*1.25*near[at]/total/(CELL*CELL)
		worked[at] = 1.
	slump()
	rebuild()

# 이웃보다 너무 높은 흙은 흘러내린다. 단단한 옛 흙은 거의 곧게 선다.
func slump() -> void:
	for turn in range(14):
		var stir := false
		for k in range(1,count):
			for i in range(1,count):
				var a := spot(i,k)
				if worked[a]<=0.:
					continue
				for b: int in [a+1,a-1,a+count+1,a-count-1]:
					var limit := CELL*(LOOSE if worked[b]>0. else FIRM)
					var over := high[b]-high[a]
					var from := b
					var to := a
					if over<0.:
						over = -over
						from = a
						to = b
						limit = CELL*LOOSE
					var line := b%(count+1)
					if over>limit and line>0 and line<count and b>count and b<spot(0,count):
						var part := minf((over-limit)*.2,high[from]-bed[from])
						if part>.0004:
							high[from] -= part
							high[to] += part
							if worked[to]<.6:
								worked[to] = .6
							stir = true
		if not stir:
			return

func rebuild() -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tints := PackedColorArray()
	var order := PackedInt32Array()
	var fresh := Color(.5,.4,.32)
	for k in range(count+1):
		for i in range(count+1):
			var a := spot(i,k)
			var x0 := high[spot(maxi(i-1,0),k)]
			var x1 := high[spot(mini(i+1,count),k)]
			var z0 := high[spot(i,maxi(k-1,0))]
			var z1 := high[spot(i,mini(k+1,count))]
			points.append(Vector3(i*CELL,high[a],k*CELL))
			var span := CELL*2.
			normals.append(Vector3((x0-x1)/span,1.,(z0-z1)/span).normalized())
			var speck := .92+.16*fposmod(sin(i*12.9+k*78.2)*43758.5,1.)
			tints.append((Color.WHITE.lerp(fresh,worked[a])*speck))
	for k in range(count):
		for i in range(count):
			var a := spot(i,k)
			order.append_array([a,a+1,a+count+2,a,a+count+2,a+count+1])
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_NORMAL] = normals
	parts[Mesh.ARRAY_COLOR] = tints
	parts[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
	shown.mesh = mesh
	hull.set_faces(mesh.get_faces())
