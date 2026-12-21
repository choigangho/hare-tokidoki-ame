extends RefCounted
## N237 H000을 북쪽으로 잡은 사거리. 북쪽 돌계단, 서쪽 난간길, 남쪽 내리막.
const BASE := -.98
const STONE := "a09581"
const WHITE := "f0f2ee"
const GREEN := "617251"
# H270 p-25의 난간 바닥과 돌담 아래. 원거리 굽이는 추정이다.
const LEDGE := [
	[.58,-.58,.59,BASE],[1.,-.06,.71,-1.01],[2.,.07,.83,-1.03],
	[3.8,.16,1.04,-1.06],[6.2,.45,1.29,-1.12],[9.,.61,1.48,-1.18]
]
# H180 p-25의 배수로 안쪽과 산 쪽 경계. 사진에 가려진 아래쪽은 별도 제작한다.
const DOWN := [
	[.58,-.58,.56,BASE],[1.4,-.53,.36,-1.14],[2.65,-.49,.27,-1.45],
	[4.2,-.64,.18,-1.87],[6.1,-.78,.04,-2.46]
]
var center: Vector2
var north: Vector2
var east: Vector2

func p(x: float,y: float) -> Vector2:
	return center+east*x+north*y

func build(scene,view: Array) -> void:
	center = view[0]
	east = Vector2.DOWN.rotated(deg_to_rad(13.-view[1]))
	north = -east.orthogonal()
	scene.strip(p(-.58,-.58),p(.56,-.58),p(.56,.59),p(-.58,.59),BASE,BASE,"716961")
	scene.wall(p(-.58,.59),p(-.16,.59),BASE,BASE,2.72,STONE)
	var pole := CylinderMesh.new()
	pole.top_radius = .063
	pole.bottom_radius = .085
	pole.height = 7.
	scene.mesh(pole,"879092",scene.xyz(p(-.24,.52),BASE+3.5))
	stair(scene)
	ledge(scene)
	downhill(scene)

func stair(scene) -> void:
	# N237 H000에서 보이는 단과 참. 깊이와 단수는 추정치.
	var y := .59
	var z := BASE
	for i in 12:
		var next := y+(.272 if i<2 else .228)
		var top := z+(.142 if i<2 else .166)
		scene.quad(scene.xyz(p(-.16,y),z-.035),scene.xyz(p(.56,y),z-.035),
			scene.xyz(p(.56,y),top),scene.xyz(p(-.16,y),top),"887d70")
		scene.strip(p(-.16,y),p(.56,y),p(.56,next),p(-.16,next),top,top,"bfb9a9")
		y = next
		z = top
	scene.strip(p(-.16,y),p(.56,y),p(.56,y+.95),p(-.16,y+.95),z,z,STONE)
	for x in [-.16,.56]:
		scene.wall(p(x,.59),p(x,y),BASE,z,2.3,STONE)
		scene.wall(p(x,y),p(x,y+.95),z,z,1.57,STONE)
	scene.rail(p(-.10,.69),p(-.10,y),BASE+.76,z+.76,"6d4734")
	scene.beam(p(-.16,y+.95),p(.56,y+.95),z-.2,z+1.4,.15,STONE)

func ledge(scene) -> void:
	for i in range(1,LEDGE.size()):
		var a: Array = LEDGE[i-1]
		var b: Array = LEDGE[i]
		var l := p(-a[0],a[1])
		var r := p(-a[0],a[2])
		var end_l := p(-b[0],b[1])
		var end_r := p(-b[0],b[2])
		scene.strip(l,r,end_r,end_l,a[3],b[3],"4d4a46")
		scene.wall(r,end_r,a[3],b[3],2.18,STONE)
		scene.wall(l,end_l,a[3],b[3],.08,STONE)
		for h in [.43,.87]:
			if i>1:
				scene.rail(l,end_l,a[3]+h,b[3]+h,WHITE)
		var count := ceili(l.distance_to(end_l)/1.5)
		for k in (count if i>1 else 0):
			var f := float(k)/count
			var z := lerpf(a[3],b[3],f)
			scene.block(l.lerp(end_l,f),Vector2(.045,.045),z,z+.87,WHITE)
		if i>1:
			shrub(scene,end_l-north*1.96,b[3]-.88)
		if i>1:
			shrub(scene,end_r+north*1.77,b[3]+2.41)
	scene.beam(p(-9.,.61),p(-9.,1.48),-2.,-.14,.1,STONE)

func downhill(scene) -> void:
	for i in range(1,DOWN.size()):
		var a: Array = DOWN[i-1]
		var b: Array = DOWN[i]
		var l := p(a[1],-a[0])
		var r := p(a[2],-a[0])
		var end_l := p(b[1],-b[0])
		var end_r := p(b[2],-b[0])
		scene.strip(l,r,end_r,end_l,a[3],b[3],"554f49")
		scene.wall(r,end_r,a[3],b[3],1.86,"924f3d")
		scene.wall(l,end_l,a[3],b[3],.11,STONE)
		shrub(scene,end_l-east*1.54,b[3]-.17)
		shrub(scene,end_r+east*1.35,b[3]+2.32)
	scene.beam(p(-.78,-6.1),p(.04,-6.1),-3.1,-1.65,.1,STONE)

func shrub(scene,at: Vector2,z: float) -> void:
	var crown := SphereMesh.new()
	crown.radial_segments = 8
	crown.rings = 4
	scene.mesh(crown,GREEN,scene.xyz(at,z)).scale = Vector3(2.88,2.41,2.82)
	scene.block(at,Vector2(.16,.16),z-5.,z,"655341")

func check(scene) -> int:
	var west := [center]
	var south := [center]
	for row in LEDGE:
		west.append(p(-row[0],(row[1]+row[2])*.5))
	for row in DOWN:
		south.append(p((row[1]+row[2])*.5,-row[0]))
	for route in [west,south]:
		route[-1] = route[-1].lerp(route[-2],.18)
	for route in [west,south,[center,p(.2,.48),p(.2,3.92)]]:
		for direction in 2:
			for target: Vector2 in route:
				while scene.foot.distance_to(target)>.001:
					if not scene.move_to(scene.foot.move_toward(target,.02)):
						push_error("N237 막힘 %s → %s" % [scene.foot,target])
						return 1
			route.reverse()
	print("N237 three branches OK")
	return 0
