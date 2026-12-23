extends "res://world/districts/east/SchoolFront.gd"
## 큰 계단 옆 높은 석축 위의 나무와 울타리. N179·N160 사진에서 읽었다.
## 층층이 다듬은 소나무, 벽 위로 넘친 관목, 갓돌에 꽂은 낮은 철사 고리다. 나무의 자리와 가지 모양은 추정이다.
const Bark := preload("res://world/districts/east/PineBark.gd")
# 밑동(동, 높이, 북), 키, 기운 방향
const PINES := [[Vector3(237.75,15.9,-136.75),7.2,.4],[Vector3(235.0,15.3,-136.7),6.1,2.6],[Vector3(239.05,15.8,-138.9),6.9,1.4],[Vector3(239.25,15.6,-142.0),6.2,5.2],[Vector3(236.6,16.0,-139.6),8.0,3.6]]
# 가운데와 반지름
const SHRUBS := [[Vector3(231.9,16.4,-136.6),Vector3(.8,.6,.55)],[Vector3(234.6,16.9,-136.0),Vector3(.7,.5,.5)],[Vector3(237.6,17.35,-135.85),Vector3(.75,.62,.5)],[Vector3(239.5,17.5,-136.65),Vector3(.5,.6,.55)],[Vector3(240.1,17.4,-138.6),Vector3(.5,.5,.6)],[Vector3(240.15,17.3,-142.6),Vector3(.55,.7,.7)],
	[Vector3(233.2,16.55,-136.25),Vector3(.75,.55,.5)],[Vector3(236.2,17.2,-135.95),Vector3(.6,.45,.45)],[Vector3(238.95,17.25,-136.15),Vector3(.55,.5,.5)],
	[Vector3(239.75,17.3,-137.6),Vector3(.5,.62,.7)],[Vector3(240.15,17.2,-139.75),Vector3(.55,.72,.85)],[Vector3(240.25,17.15,-141.4),Vector3(.5,.55,.7)],[Vector3(240.0,17.3,-143.9),Vector3(.55,.6,.9)]]

## crest는 갓돌 윗면의 앞쪽 모서리를 따라가는 점, inward는 점마다 벽 안쪽 방향이다.
func grow(crest: Array,inward: Array) -> void:
	hoops(crest,inward)
	var bark := Bark.bark("6d5f52","2c251f",9.,7.)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1795
	var tufts := {"35552a":[],"436630":[],"2b4826":[],"547338":[]}
	var shades: Array[Transform3D] = []
	for tree: Array in PINES:
		pine(tree[0],tree[1],tree[2],bark,tufts,shades,rng)
	needles(leaf_shade(46,.15),shades,"24391d",true)
	for tint: String in tufts:
		needles(needle_tuft(),tufts[tint],tint,false)
	var leaves := {"4c6b2f":[],"5f7d36":[],"3b5828":[],"7b8f45":[]}
	var cores: Array[Transform3D] = []
	for item: Array in SHRUBS:
		shrub(item[0],item[1],leaves,cores,rng)
	needles(leaf_shade(150,.13),cores,"2c4420",true)
	for tint: String in leaves:
		needles(sprig(),leaves[tint],tint,false)

func pine(foot: Vector3,tall: float,turn: float,bark: Material,tufts: Dictionary,shades: Array[Transform3D],rng: RandomNumberGenerator) -> void:
	# 두 번 굽어 오르는 줄기
	var spine := [foot-Vector3.UP*.5,foot]
	for k in 5:
		var t := (k+1)/5.
		spine.append(foot+Vector3(cos(turn+k*1.9),0,sin(turn+k*1.9))*.30*(1.-t*.5)+Vector3.UP*tall*t*.93)
	add_child(Bark.trunk(spine,.155,.035,foot.y,bark))
	var keys := tufts.keys()
	for k in 13:
		var t := lerpf(.40,1.,k/12.)
		var at := t*5.+1.
		var n := mini(int(at),spine.size()-2)
		var root := (spine[n] as Vector3).lerp(spine[n+1],minf(1.,at-n))
		var angle := turn+k*2.4+rng.randf_range(-.3,.3)
		var reach := lerpf(1.55,.35,smoothstep(.40,1.,t))*rng.randf_range(.8,1.15)
		if k==12:
			reach = .05
		var tip := root+Vector3(cos(angle)*reach,rng.randf_range(.10,.32),sin(angle)*reach)
		if reach>.1:
			var bend := root.lerp(tip,.5)+Vector3(0,-.10,0)
			add_child(Bark.trunk([root,bend,tip],.045,.018,root.y-9.,bark))
		# 구름처럼 납작하게 다듬은 잎판. 가운데가 높고 밑은 평평하다.
		var wide := lerpf(.72,.46,t)*rng.randf_range(.9,1.12)
		for m in 4:
			var off := Vector3(cos(m*2.09+k),0,sin(m*2.09+k))*(wide*.52 if m else 0.)
			var r := wide*(.62 if m else .78)
			var center := tip+off+Vector3.UP*(.03 if m else .10)
			shades.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(r*.92,r*.34,r*.92)),center))
			for q in 62:
				var a := rng.randf()*TAU
				var h := sqrt(rng.randf())
				var up := sqrt(maxf(0.,1.-h*h))
				var low := rng.randf()<.28
				var out := Vector3(cos(a)*(h+.1),(-.25 if low else up*.9+.25),sin(a)*(h+.1)).normalized()
				var side := out.cross(Vector3(sin(a*3.),.1,cos(a*3.))).normalized()
				tufts[keys[rng.randi()%(3 if low else 4)]].append(Transform3D(Basis(side,out,side.cross(out)).scaled_local(Vector3(1.25,1.,1.25)*rng.randf_range(.13,.19)),center+Vector3(cos(a)*h*r*.9,(-.12 if low else up*.36)*r,sin(a)*h*r*.9)))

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
