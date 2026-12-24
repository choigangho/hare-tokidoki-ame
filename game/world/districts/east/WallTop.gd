extends "res://world/districts/east/SchoolFront.gd"
## 큰 계단 옆 높은 석축 위의 나무와 울타리. N179·N160 사진에서 읽었다.
## 벽 위로 넘친 관목과 갓돌에 꽂은 낮은 철사 고리다. 관목의 자리는 추정이다. 다듬은 소나무는 StepsProps.gd가 세운다.
# 가운데와 반지름
const SHRUBS := [[Vector3(231.9,16.4,-136.6),Vector3(.8,.6,.55)],[Vector3(234.6,16.9,-136.0),Vector3(.7,.5,.5)],[Vector3(237.6,17.35,-135.85),Vector3(.75,.62,.5)],[Vector3(239.5,17.5,-136.65),Vector3(.5,.6,.55)],[Vector3(240.1,17.4,-138.6),Vector3(.5,.5,.6)],[Vector3(240.15,17.3,-142.6),Vector3(.55,.7,.7)],
	[Vector3(233.2,16.55,-136.25),Vector3(.75,.55,.5)],[Vector3(236.2,17.2,-135.95),Vector3(.6,.45,.45)],[Vector3(238.95,17.25,-136.15),Vector3(.55,.5,.5)],
	[Vector3(239.75,17.3,-137.6),Vector3(.5,.62,.7)],[Vector3(240.15,17.2,-139.75),Vector3(.55,.72,.85)],[Vector3(240.25,17.15,-141.4),Vector3(.5,.55,.7)],[Vector3(240.0,17.3,-143.9),Vector3(.55,.6,.9)]]

## crest는 갓돌 윗면의 앞쪽 모서리를 따라가는 점, inward는 점마다 벽 안쪽 방향이다.
func grow(crest: Array,inward: Array) -> void:
	hoops(crest,inward)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1795
	var leaves := {"4c6b2f":[],"5f7d36":[],"3b5828":[],"7b8f45":[]}
	var cores: Array[Transform3D] = []
	for item: Array in SHRUBS:
		shrub(item[0],item[1],leaves,cores,rng)
	needles(leaf_shade(150,.13),cores,"2c4420",true)
	for tint: String in leaves:
		needles(sprig(),leaves[tint],tint,false)

# 잎 일곱 장이 붙은 잔가지. 뿌리는 원점이고 길이는 1이다.
func sprig() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var t := .25+i*.11
		var turn := Basis(Vector3.UP,i*2.4)*Basis(Vector3.RIGHT,.85-.09*i)
		var root := Vector3.UP*t*.7
		var q := [root,root+turn*Vector3(.13,.24,.03),root+turn*Vector3(0,.52,0),root+turn*Vector3(-.13,.24,.03)]
		st.set_normal((turn*Vector3(0,.5,.6)+Vector3.UP*.7).normalized())
		for k: int in [0,1,2,0,2,3]:
			st.add_vertex(q[k])
	return st.commit()

func shrub(at: Vector3,r: Vector3,leaves: Dictionary,cores: Array[Transform3D],rng: RandomNumberGenerator) -> void:
	cores.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(r*.86),at))
	var lump := FastNoiseLite.new()
	lump.seed = rng.randi()
	lump.frequency = .9
	var keys := leaves.keys()
	for i in int(900*r.x*r.z/.3):
		var out := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
		if out.y<-.55:
			continue
		var side := out.cross(Vector3(rng.randfn(),rng.randfn(),rng.randfn())).normalized()
		# 겉이 울퉁불퉁하고 새순은 밖으로 삐죽 나온다.
		var push := 1.+.42*lump.get_noise_3dv(out*1.6)+(.16 if rng.randf()<.08 else 0.)
		leaves[keys[3 if out.y>.2 and rng.randf()<.35 else rng.randi()%3]].append(Transform3D(Basis(side,out,side.cross(out)).scaled_local(Vector3.ONE*rng.randf_range(.10,.17)),at+out*r*push*rng.randf_range(.80,.95)))

# 갓돌에 꽂은 낮은 철사 고리. 옆 고리와 조금씩 겹친다.
func hoops(crest: Array,inward: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const TURNS := 12
	const SIDES := 5
	const THICK := .0055
	var ring := []
	for i in TURNS+1:
		var a := PI*i/TURNS
		var p := Vector3(-cos(a)*.21,sin(a)*.30-.03,0)
		var way := Vector3(sin(a)*.21,cos(a)*.30,0).normalized()
		var row := []
		for j in SIDES:
			var b := TAU*j/SIDES
			var out := way.cross(Vector3.BACK)*cos(b)+Vector3.BACK*sin(b)
			row.append([p+out*THICK,out])
		ring.append(row)
	for i in TURNS:
		for j in SIDES:
			var k := (j+1)%SIDES
			for v: Array in [ring[i][j],ring[i+1][k],ring[i+1][j],ring[i][j],ring[i][k],ring[i+1][k]]:
				st.set_normal(v[1])
				st.add_vertex(v[0])
	var spots: Array = []
	var rest := 0.
	for i in crest.size()-1:
		var a: Vector3 = crest[i]+(inward[i] as Vector3)*.20
		var c: Vector3 = crest[i+1]+(inward[i+1] as Vector3)*.20
		var way := (c-a).slide(Vector3.UP).normalized()
		var long := a.distance_to(c)
		while rest<long:
			# 몇 개는 기울었다.
			var lean := .07*sin(spots.size()*4.7)
			var turn := Basis(way,Vector3.UP,way.cross(Vector3.UP))*Basis(Vector3.RIGHT,lean)*Basis(Vector3.UP,.06*sin(spots.size()*2.9))
			spots.append(Transform3D(turn,a.lerp(c,rest/long)))
			rest += .33
		rest -= long
	needles(st.commit(),spots,"a9b7a4",false)
