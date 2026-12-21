extends RefCounted
## N237 H000을 북쪽으로 잡은 사거리. 북쪽 돌계단, 서쪽 난간길, 남쪽 내리막.
const BASE := -.98
const STONE := "a09581"
const WHITE := "f0f2ee"
const GREEN := "617251"
# H270 p-25의 난간 바닥과 돌담 아래. 원거리 굽이는 추정이다.
const LEDGE := [
	[.58,-.58,.59,BASE],[1.,-.06,.71,-1.01],[2.,.07,.83,-1.03],
	[3.8,.16,1.04,-1.06],[6.2,.45,1.29,-1.12],[9.,.61,1.48,-1.18],
	# N218 H090·270 P-25. 흰 난간 바닥에서 석축 하단까지.
	[10.7,.79,1.57,-1.17],[12.32,.98,1.71,-1.12],
	[13.42,1.04,1.8,-1.09],[14.6,1.09,1.86,-1.06],
	[16.3,1.21,1.98,-1.02],[18.6,1.38,2.16,-.93],
	[20.4,1.74,2.46,-.86],[23.1,2.39,3.16,-.7],
	# RD028 끝과 LN097 접점은 사진이 없어 임시로 둔다.
	[26.3,2.96,3.84,-.52],[30.5,3.58,4.46,-.41]
]
# H180 p-25의 배수로 안쪽과 산 쪽 경계. 사진에 가려진 아래쪽은 별도 제작한다.
const DOWN := [
	[.58,-.58,.56,BASE],[1.4,-.53,.36,-1.14],[2.65,-.49,.27,-1.45],
	[4.2,-.64,.18,-1.87],[6.1,-.78,.04,-2.46]
]
var lower := preload("res://world/west/LowerFork.gd").new()
var outer := preload("res://world/west/OuterHill.gd").new()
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
		var height := 2.18 if i<6 else 1.93
		scene.wall(r,end_r,a[3],b[3],height,STONE)
		if i>=5:
			scene.quad(scene.xyz(r,a[3]+height),scene.xyz(end_r,b[3]+height),
				scene.xyz(end_r,b[3]+height+.57),scene.xyz(r,a[3]+height+.57),GREEN)
		scene.wall(l,end_l,a[3],b[3],.08,STONE)
		for h in [.26,.58,.91]:
			if i>1:
				scene.rail(l,end_l,a[3]+h,b[3]+h,WHITE)
		var count := ceili(l.distance_to(end_l)/1.5)
		for k in (count if i>1 else 0):
			var f := float(k)/count
			var z := lerpf(a[3],b[3],f)
			scene.block(l.lerp(end_l,f),Vector2(.045,.045),z,z+.91,WHITE)
		if i>1:
			shrub(scene,end_l-north*1.96,b[3]-.88)
			shrub(scene,end_r+north*1.77,b[3]+2.41)
		if i>=5:
			scene.beam(l-north*2.,end_l-north*2.,-9.,minf(a[3],b[3])-2.4,5.1,"747559")
			for k in 2:
				shrub(scene,l.lerp(end_l,k*.5)-north*(2.66+.37*k),b[3]-.58+.45*sin(i*4.1+k))
				shrub(scene,r.lerp(end_r,k*.5)+north*(1.37+.15*k),b[3]+2.56+.25*cos(i*2.4+k))
	outer.build(scene,self,LEDGE[-1])
	shrub(scene,p(-1.92,-2.24),.14)
	shrub(scene,p(-5.34,-2.94),-.18)
	for at in [p(-6.18,-.17),p(-18.7,.64)]:
		var pole := CylinderMesh.new()
		pole.bottom_radius = .11
		pole.top_radius = .083
		pole.height = 8.
		scene.mesh(pole,"98968d",scene.xyz(at,1.27))
	scene.rail(p(-6.18,-.17),p(-18.7,.64),4.68,4.87,"514d44")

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
		scene.beam((l+r)*.5,(end_l+end_r)*.5,-9.,minf(a[3],b[3])-.35,1.2,"807566")
		shrub(scene,end_l-east*1.54,b[3]-.17)
		shrub(scene,end_r+east*1.35,b[3]+2.32)
	lower.build(scene,self)

func shrub(scene,at: Vector2,z: float) -> void:
	var crown := SphereMesh.new()
	crown.radial_segments = 8
	crown.rings = 4
	scene.mesh(crown,GREEN,scene.xyz(at,z)).scale = Vector3(2.88,2.41,2.82)
	scene.block(at,Vector2(.16,.16),z-5.,z,"655341")

func ledge_view(h: int) -> Array:
	return [p(-13.42,1.25),h+9.,-1.09,"N218_%03d" % h]

func ledge_fit(scene) -> int:
	# H090과 H270에서 석축 하단만 비교한다. 난간에 가려진 반대쪽은 제외한다.
	var errors := 0
	for h in [90,270]:
		var view := ledge_view(h)
		var eye: Vector3 = scene.xyz(view[0],view[2]+scene.EYE)
		var inverse := Basis.from_euler(Vector3(deg_to_rad(-25.),deg_to_rad(13.-view[1]),0.)).inverse()
		var peak := 0.
		for sample in [[380,317,425],[480,257,449],[580,213,487]]:
			var prev := Vector2.ZERO
			var found := false
			for i in (range(8,-1,-1) if h==90 else range(8,LEDGE.size())):
				var row: Array = LEDGE[i]
				var ray: Vector3 = inverse*(scene.xyz(p(-row[0],row[2]),row[3])-eye)
				if ray.z>=0.:
					continue
				var uv := Vector2(320.,320.)+Vector2(ray.x,-ray.y)*320./(-ray.z)
				if prev.y>=sample[0] and uv.y<=sample[0]:
					var x := lerpf(prev.x,uv.x,inverse_lerp(prev.y,uv.y,sample[0]))
					peak = maxf(peak,absf(x-sample[1 if h==90 else 2]))
					found = true
					break
				prev = uv
			if not found:
				errors += 1
		print("%s stone peak %.1f px" % [view[3],peak])
		if peak>25.:
			errors += 1
	return errors

func check(scene) -> int:
	var west := [center]
	var south := [center]
	for row in LEDGE:
		west.append(p(-row[0],(row[1]+row[2])*.5))
	for row in DOWN:
		south.append(p((row[1]+row[2])*.5,-row[0]))
	west.append_array(outer.route)
	south.append_array(lower.trail)
	for branch in lower.branches:
		south.append_array(branch)
		var back: Array = branch.duplicate()
		back.reverse()
		south.append_array(back)
	for route in [west,south,[center,p(.2,.48),p(.2,3.92)]]:
		for direction in 2:
			for target: Vector2 in route:
				while scene.foot.distance_to(target)>.001:
					if not scene.move_to(scene.foot.move_toward(target,.02)):
						push_error("N237 막힘 %s → %s" % [scene.foot,target])
						return 1
			route.reverse()
	print("N237 three branches OK")
	return ledge_fit(scene)+outer.rail_check(scene)+lower.check_lips(scene)+lower.roof_lane.check(scene)
