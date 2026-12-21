extends RefCounted
## N302를 원점으로 경사 아래 방향 거리, 오른쪽·왼쪽 경계, 높이.
## H045 위쪽, H225 아래쪽, H180 기와집 옆 난간. N275 사이의 굽이는 임시.
const STONE := "988a78"
const CAP := "505665"
const WHITE := "ecebe2"
const CAMERA_Z := -13.36
const STREET := [
	[-8.1,-.12,.78,-10.83],[-6.2,-.08,.84,-11.61],
	[-4.4,-.14,.79,-12.21],[-2.6,-.38,.59,-12.69],
	[-1.48,-.43,.56,-12.99],[-.84,-.38,.51,-13.14],
	[0.,-.56,.61,CAMERA_Z],[1.27,-.43,.62,-13.65],
	[2.46,-.49,.66,-14.02],[3.64,-.48,.72,-14.36],
	[5.1,-.17,.88,-14.74],[7.6,.16,1.05,-15.49],
	[9.52,.35,1.28,-16.08],
	# LN130. 사진에서 보이는 지붕 옆을 지나 낮은 길로 굽는다. 뒷부분의 폭은 잠정치.
	[11.12,.78,1.76,-16.89],[12.82,1.72,2.89,-17.92],
	[14.36,3.28,4.56,-18.76],[15.12,5.31,6.11,-19.39]
]
var origin: Vector2
var down: Vector2
var left: Vector2

func p(s: float,r: float) -> Vector2:
	return origin+down*s+left*r

func build(scene,fork,crossing,route: Array) -> void:
	origin = fork.p(14.63,-11.24)
	down = fork.across.rotated(deg_to_rad(-65.))
	left = -down.orthogonal()
	var a: Vector2 = fork.p(5.65,-.78)
	var b: Vector2 = fork.p(5.65,.09)
	var z: float = fork.Z-.85
	var pieces: Array = [
		[fork.p(7.12,-.99),fork.p(7.38,-.15),-9.36],
		[fork.p(8.58,-1.66),fork.p(9.06,-.87),-9.91],
		[fork.p(9.97,-2.78),fork.p(10.69,-2.23),-10.36]
	]
	for row in STREET:
		pieces.append([p(row[0],row[1]),p(row[0],row[2]),row[3]])
	for i in pieces.size():
		var d: Vector2 = pieces[i][0]
		var c: Vector2 = pieces[i][1]
		var h: float = pieces[i][2]
		scene.strip(a,b,c,d,z,h,"83786c")
		scene.beam((a+b)*.5,(c+d)*.5,-22.,minf(z,h)-.22,1.38,"867660")
		scene.wall(a,d,z,h,.73 if i<11 else .24,STONE)
		if i<8:
			scene.wall(b,c,z,h,1.36,STONE)
			crossing.shrub(scene,c+left*1.58,h+1.51)
			crossing.shrub(scene,c+left*2.36,h+3.46)
		else:
			scene.wall(b,c,z,h,.06,STONE)
		if i>=7:
			for dh in [.34,.62,.93]:
				scene.rail(b,c,z+dh,h+dh,WHITE)
			var posts := ceili(b.distance_to(c)/1.7)
			for j in posts:
				var f := float(j)/posts
				var v := lerpf(z,h,f)
				scene.block(b.lerp(c,f),Vector2(.043,.043),v,v+.93,WHITE)
		if i<=9:
			scene.beam(b+left*1.8,c+left*1.8,-21.,minf(z,h)-.48,3.62,"888066")
			scene.beam(a-left*1.7,d-left*1.7,-21.,minf(z,h)-1.11,3.45,"78805c")
		if i<8:
			crossing.shrub(scene,c+left*1.38,h+2.06)
		if i<=8:
			crossing.shrub(scene,d-left*1.7,h-1.24)
		route.append((c+d)*.5)
		a = d
		b = c
		z = h
	route[-1] = route[-1].lerp(route[-2],.19)
	# 사선으로 열린 끝은 다음 구간과 접속할 자리다.
	scene.rail(a,b,z+.75,z+.75,WHITE)
	for post in [a,b]:
		scene.block(post,Vector2(.04,.04),z,z+.75,WHITE)
	outlook(scene,crossing)
	# 집 벽은 길과 분리하고 처마를 담 가까이 당긴다.
	home(scene,3.15,8.13,-6.62,-1.03,-12.82,"916850")
	home(scene,1.48,5.87,3.34,8.63,-13.65,"e1d9c5")
	home(scene,-11.62,-8.75,-7.74,-1.44,-8.92,"b29473")
	scene.beam(p(2.94,-.83),p(4.4,-.73),-16.2,-13.45,.3,"846f5d")
	scene.block(p(2.98,-.73),Vector2(.38,.38),-15.4,-13.24,STONE)
	scene.quad(scene.xyz(p(1.77,-1.07),-14.65),scene.xyz(p(1.77,-5.6),-14.65),
		scene.xyz(p(3.22,-5.6),-13.75),scene.xyz(p(3.22,-1.07),-13.75),"82685b")
	scene.beam(p(2.,-3.26),p(3.23,-3.26),-18.62,-14.8,4.57,"865f4c")
	scene.beam(p(2.,-6.),p(9.,-6.),-21.,-15.25,7.92,"63724f")
	for i in 4:
		crossing.shrub(scene,p(2.6+i*.81,2.83),-15.24)
		crossing.shrub(scene,p(-3.-i,-2.8),-13.44)
	scene.beam(p(6.,1.67),p(9.84,2.26),-21.,-16.35,2.14,"797958")
	for i in 5:
		crossing.shrub(scene,p(6.4+.76*i,2.58),-15.37-.2*i)
	# 남쪽 주택 너머의 빈 공간을 닫는 임시 비탈
	scene.beam(p(11.,-8.),p(11.,8.),-25.,-19.9,5.1,"8a8a68")

func outlook(scene,crossing) -> void:
	# N302 H180·225의 산 능선, 선로 건너 실루엣과 가까운 지붕. 원경은 보행 자료에서 제외한다.
	var ridge := [[-130.,-7.],[-89.,-5.],[-64.,2.],[-47.,-1.],[-26.,4.],[-12.,1.],
		[9.,-4.],[29.,-6.],[45.,-4.],[78.,2.],[112.,-3.],[190.,-5.]]
	for i in range(1,ridge.size()):
		var a: Array = ridge[i-1]
		var b: Array = ridge[i]
		var start := p(97.,a[0])
		var end := p(97.,b[0])
		scene.quad(scene.xyz(start,-41.),scene.xyz(end,-41.),scene.xyz(end,b[1]),scene.xyz(start,a[1]),"99adb4")
	scene.beam(p(38.,-48.),p(38.,98.),-38.,-24.8,50.,"888b7c")
	for box in [[34.,-13.,-9.2,8.4,"b6b0a4"],[31.,-3.,-10.9,6.,"b8b4ad"],
			[37.,6.,-8.6,8.,"a0afb1"],[32.,15.,-7.3,7.8,"b8b4a8"],
			[32.,24.,-4.8,10.7,"b09e89"],[40.,36.,-6.,11.,"bdb8b2"],
			[33.,49.,-9.,8.,"9ba6a4"],[37.,59.,-7.,9.,"bfb6a5"]]:
		var point := p(box[0]*1.5,box[1]*1.26)
		scene.beam(point-down*3.,point+down*3.,-25.,box[2],box[3]*1.2,box[4])
		for j in 4:
			var y: float = box[2]-1.1-j*1.65
			var front := point-down*3.04
			scene.beam(front-left*box[3]*.43,front+left*box[3]*.43,y-.33,y,.09,"788582")
	home(scene,13.9,19.3,-6.3,-.34,-16.42,"ae9783")
	home(scene,18.5,23.4,2.2,7.5,-17.52,"9e806a")
	home(scene,13.2,18.3,8.3,14.7,-16.22,"ded8c9")
	for i in 5:
		crossing.shrub(scene,p(10.1+i*.54,3.6+i*.79),-16.58-.22*i)
		crossing.shrub(scene,p(15.72+i*.67,.08),-18.29)
	scene.beam(p(2.,5.7),p(7.,6.),-25.,-17.,10.,"726f59")
	scene.beam(p(13.,-9.),p(13.,13.),-25.,-20.64,5.,"7d815c")

func home(scene,start: float,end: float,r: float,l: float,z: float,color: String) -> void:
	var mid := (l+r)*.5
	var high := z+1.06
	scene.beam(p(start,mid),p(end,mid),z-5.8,z,l-r,color)
	for side in [r-.25,l+.25]:
		scene.quad(scene.xyz(p(start-.28,side),z),scene.xyz(p(end+.28,side),z),
			scene.xyz(p(end+.28,mid),high),scene.xyz(p(start-.28,mid),high),CAP)
	for s in [start,end]:
		var top: Vector3 = scene.xyz(p(s,mid),high)
		scene.quad(scene.xyz(p(s,r),z),scene.xyz(p(s,l),z),top,scene.xyz(p(s,(mid+r)*.5),z+.53),color)
	scene.beam(p(start-.29,mid),p(end+.29,mid),high-.04,high+.07,.15,CAP)

func view(h: int) -> Array:
	return [origin,h-9.,CAMERA_Z,"N302_%03d" % h]

func check(scene) -> int:
	# H045 왼쪽과 H225 오른쪽 담의 바닥 경계. 가려진 난간 쪽은 제외한다.
	var errors := 0
	for h in [45,225]:
		var camera := view(h)
		var inv := Basis.from_euler(Vector3(deg_to_rad(-25.),deg_to_rad(13.-camera[1]),0.)).inverse()
		var peak := 0.
		for sample in [[380,220,350],[480,210,377],[580,205,390]]:
			var prev := Vector2.ZERO
			var found := false
			for i in (range(6,-1,-1) if h==45 else range(6,STREET.size())):
				var row: Array = STREET[i]
				var ray: Vector3 = inv*scene.xyz(p(row[0],row[1])-origin,row[3]-CAMERA_Z-scene.EYE)
				if ray.z>=0.:
					continue
				var uv := Vector2(320.,320.)+Vector2(ray.x,-ray.y)*320./(-ray.z)
				if prev.y>=sample[0] and uv.y<=sample[0]:
					var x := lerpf(prev.x,uv.x,inverse_lerp(prev.y,uv.y,sample[0]))
					peak = maxf(peak,absf(x-sample[1 if h==45 else 2]))
					found = true
					break
				prev = uv
			if not found:
				errors += 1
		print("%s edge peak %.1f px" % [camera[3],peak])
		if peak>22.:
			errors += 1
	return errors
