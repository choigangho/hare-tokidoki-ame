extends RefCounted
## N275 H090 돌계단을 정면으로 둔다. N278은 석조물과 철판 담의 다른 시기 사진.
const START := .89
const DEPTH := .2545
const Z := -8.13
const ROCK := "8c8372"
const TREAD := "aaa38e"
const WOOD := "664938"
const METAL := "e0ded1"
var roof_lane := preload("res://world/west/RoofLane.gd").new()
var origin: Vector2
var across: Vector2
var uphill: Vector2
var trail: Array[Vector2] = []
var branches := []

func p(x: float,y: float) -> Vector2:
	return origin+across*x+uphill*y

func build(scene,crossing) -> void:
	origin = crossing.p(-2.8,-20.8)
	uphill = crossing.north.rotated(deg_to_rad(-39.))
	across = uphill.orthogonal()
	trail.clear()
	branches.clear()
	var a: Vector2 = crossing.p(-.78,-6.1)
	var b: Vector2 = crossing.p(.04,-6.1)
	var z := -2.46
	# 사진이 없는 두 굽이 사이는 표고차를 나누어 놓은 임시 연결이다.
	for row in [[8.2,-.64,.29,-3.03],[10.52,-.48,.42,-3.56]]:
		var d: Vector2 = crossing.p(row[1],-row[0])
		var c: Vector2 = crossing.p(row[2],-row[0])
		scene.strip(a,b,c,d,z,row[3],"776f61")
		scene.wall(a,d,z,row[3],.39,ROCK)
		scene.wall(b,c,z,row[3],1.37,"846454")
		trail.append((c+d)*.5)
		a = d
		b = c
		z = row[3]
	for i in 14:
		var d: Vector2 = a-crossing.north*.281
		var c: Vector2 = b-crossing.north*.281
		scene.strip(a,b,c,d,z,z,TREAD)
		scene.quad(scene.xyz(d,z),scene.xyz(c,z),scene.xyz(c,z-.18),scene.xyz(d,z-.18),ROCK)
		scene.beam(a,d,-13.,z-.11,.45,ROCK)
		scene.wall(a,d,z,z-.167,.26,ROCK)
		scene.wall(b,c,z,z-.167,1.53,ROCK)
		scene.rail(a,d,z+.82,z+.653,METAL)
		a = d
		b = c
		z -= .167
	trail.append((a+b)*.5)
	var end := START+12*DEPTH
	for row in [[crossing.p(-.67,-15.82),crossing.p(.35,-15.82),-6.02],
			[p(-.84,end),p(.22,end),Z+12*.168]]:
		scene.strip(a,b,row[1],row[0],z,row[2],TREAD)
		scene.wall(a,row[0],z,row[2],1.13,ROCK)
		scene.wall(b,row[1],z,row[2],.46,ROCK)
		a = row[0]
		b = row[1]
		z = row[2]
		trail.append((a+b)*.5)
	steps(scene)
	trail.append(p(-.31,.68))
	trail.append(origin)
	scene.strip(p(-.84,-.48),p(.84,-.48),p(.84,.68),p(-.84,.68),Z,Z,"756958")
	scene.beam(p(.62,1.01),p(1.24,1.01),Z-.19,Z+.11,.42,ROCK)
	scene.beam(p(.68,1.05),p(1.18,1.05),Z+.11,Z+.57,.29,TREAD)
	scene.beam(p(.56,1.05),p(1.27,1.05),Z+.57,Z+.69,.48,"575955")
	side_paths(scene)
	roof_lane.build(scene,self,crossing,branches[1])
	# 사면 아래를 닫고 위쪽 보행면이 공중에 노출되지 않게 한다.
	scene.beam(p(-6.,2.23),p(7.,2.23),-15.,Z-.26,5.7,"736755")
	for x in [-1.,.24]:
		var outer := -5.7 if x<0. else 6.8
		scene.quad(scene.xyz(p(x,.68),Z),scene.xyz(p(outer,.68),Z),
			scene.xyz(p(outer,4.3),Z+2.44),scene.xyz(p(x,4.3),Z+2.08),"67634a")
	scene.beam(p(-6.,6.75),p(7.,6.75),-15.,Z+1.59,5.12,"655c4d")
	for x in [1.61,3.1,5.15,-2.27,-4.29]:
		for y in [2.32,4.68]:
			crossing.shrub(scene,p(x,y),Z+2.04+y*.23)
			crossing.shrub(scene,p(x,y),Z+3.85+y*.22)
	for pos in [p(2.1,.72),p(3.8,.82),p(5.7,.66),p(7.4,.77)]:
		crossing.shrub(scene,pos,Z+2.82)
		crossing.shrub(scene,pos,Z+4.12)
	for x in [-4.22,-2.45,.7,2.22,4.1]:
		crossing.shrub(scene,p(x,1.77),Z+4.64)
		var crown := SphereMesh.new()
		crown.radial_segments = 9
		crown.rings = 4
		scene.mesh(crown,"576841",scene.xyz(p(x,.21),Z+3.86)).scale = Vector3(3.88,2.16,4.85)
	for i in range(3,trail.size()-2):
		for hand in [-1.,1.]:
			crossing.shrub(scene,trail[i]+crossing.east*1.81*hand,-4.07)
	for pos in [p(-2.,2.35),p(2.,2.),p(-1.79,4.51),p(2.09,4.35)]:
		crossing.shrub(scene,pos,Z+2.34)
		crossing.shrub(scene,pos,Z+4.06)

func steps(scene) -> void:
	scene.strip(p(-.84,.68),p(.22,.68),p(.22,START),p(-.84,START),Z,Z,TREAD)
	for i in 12:
		var y := START+DEPTH*i
		var z := Z+i*.168
		scene.quad(scene.xyz(p(-.84,y),z-.02),scene.xyz(p(.22,y),z-.02),
			scene.xyz(p(.22,y),z+.168),scene.xyz(p(-.84,y),z+.168),ROCK)
		scene.strip(p(-.84,y),p(.22,y),p(.22,y+DEPTH),p(-.84,y+DEPTH),z+.168,z+.168,TREAD)
	for x in [-.84,.22]:
		scene.wall(p(x,.68),p(x,3.944),Z,Z+2.016,1.53 if x<0. else .24,ROCK)
	scene.rail(p(.19,START),p(.19,3.944),Z+.78,Z+2.796,WOOD)
	for i in [0,4,8,12]:
		scene.block(p(.19,START+i*DEPTH),Vector2(.033,.033),Z+i*.168,Z+i*.168+.78,WOOD)

func side_paths(scene) -> void:
	# N275 H000 오래된 집 옆과 H180 나무 아래는 폭과 경사를 따로 둔다.
	for path in [[[-.84,-.48,.68,Z],[-1.54,-.32,.53,Z+.03],[-3.15,-.28,.47,Z+.16],[-5.1,-.23,.56,Z+.34]],
			[[.84,-.48,.68,Z],[1.57,-.48,.51,Z-.14],[3.41,-.57,.29,Z-.39],[5.65,-.78,.09,Z-.85]]]:
		var route := [origin]
		var old: Array = path[0]
		var house: bool = old[0]<0.
		for row in path.slice(1):
			var a := p(old[0],old[1])
			var b := p(old[0],old[2])
			var d := p(row[0],row[1])
			var c := p(row[0],row[2])
			scene.strip(a,b,c,d,old[3],row[3],"706658")
			if house or row[0]>1.6:
				scene.wall(b,c,old[3],row[3],2.14 if house else 1.04,ROCK if house else "906250")
			else:
				scene.wall(b,c,old[3],row[3],.12,ROCK)
			if house and row[0]<-2.:
				scene.wall(a,d,old[3],row[3],3.4,"b2a89b")
				scene.beam(a-uphill,d-uphill,Z-3.,Z+3.4,1.91,"aaa190")
				scene.beam(a-uphill,d-uphill,Z+3.4,Z+3.54,2.24,"494543")
			else:
				for h in [.42,.87]:
					scene.rail(a,d,old[3]+h,row[3]+h,METAL)
				scene.block(d,Vector2(.04,.04),row[3],row[3]+.87,METAL)
			route.append((d+c)*.5)
			old = row
		if house:
			route[-1] = route[-1].lerp(route[-2],.21)
			scene.beam(p(old[0],old[1]),p(old[0],old[2]),old[3]-.2,old[3]+1.4,.12,ROCK)
		branches.append(route)
	scene.rail(p(-.84,-.48),p(.84,-.48),Z+.88,Z+.88,METAL)
	scene.rail(p(-.84,-.48),p(.84,-.48),Z+.44,Z+.44,METAL)
	scene.beam(p(-4.,-2.76),p(6.1,-2.76),Z-5.,Z-.31,4.2,"906b50")
	for y in [-.56,-4.98]:
		scene.quad(scene.xyz(p(-4.,y),Z-.31),scene.xyz(p(6.1,y),Z-.31),
			scene.xyz(p(6.1,-2.77),Z+.75),scene.xyz(p(-4.,-2.77),Z+.75),"565862")

func view(h: int) -> Array:
	return [p(.42,-.31),h-29.4,Z,"N275_%03d" % h]

func check_lips(scene) -> int:
	# N275 H090 P-25. 아래에서 판독 가능한 여섯 단의 오른쪽 끝.
	var info := view(90)
	var inverse := Basis.from_euler(Vector3(deg_to_rad(-25.),deg_to_rad(13.-info[1]),0.)).inverse()
	var eye: Vector3 = scene.xyz(info[0],Z+scene.EYE)
	var peak := 0.
	for sample in [[0,250,471],[1,253,418],[2,259,370],[3,262,325],[4,266,298],[5,269,266]]:
		var i: int = sample[0]
		var edge: Vector3 = scene.xyz(p(.22,START+i*DEPTH),Z+(i+1)*.168)
		var ray := inverse*(edge-eye)
		var uv := Vector2(320.,320.)+Vector2(ray.x,-ray.y)*320./(-ray.z)
		peak = maxf(peak,uv.distance_to(Vector2(sample[1],sample[2])))
	print("N275 H090 lower steps peak %.1f px" % peak)
	return 1 if peak>22. else 0
