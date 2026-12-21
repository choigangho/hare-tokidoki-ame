extends RefCounted
## RD026에서 경계 밖 촬영점까지. 거리, 계곡 쪽과 산 쪽 위치, 높이(m).
## N218 이후 N183까지 직접 촬영이 없다. 폭은 임시로만 두고 표고와 방향을 잇는다.
const LINK := [
	[35.,4.32,5.26,-.14],[40.5,5.09,5.98,.13],[45.5,5.87,6.82,.64],
	[50.8,6.27,7.11,1.25],[55.7,6.25,7.08,2.17],[60.3,5.7,6.68,3.38],
	[63.9,4.85,5.86,4.05],[68.,4.39,5.36,3.91],[72.,4.46,5.51,3.51]
]
# N183 H000과 H180. 양쪽에 작물이 있는 낮은 담과 바깥쪽 철제 난간.
const PLOTS := [
	[75.1,5.09,6.01,3.09],[77.3,5.31,6.17,2.87],[78.7,5.4,6.23,2.71],
	[80.,5.48,6.32,2.54],[81.45,5.46,6.29,2.39],[83.4,5.23,6.05,2.17],
	[85.7,5.04,5.9,1.82],[88.1,5.42,6.26,1.33]
]
# N175 H270에서 내려다본 급한 사면, N174 H000의 콘크리트 옹벽.
const ENTRY := [94.25,-.24,1.38,-1.36]
const BANK := [
	[96.1,-.51,1.13,-2.29],[97.94,-.32,1.31,-3.21],[99.6,-.23,1.49,-3.71],
	[102.,-.42,1.36,-4.36],[104.9,-.57,.49,-5.24],[106.6,-.53,.43,-5.51],
	[108.25,-.41,.59,-5.85],[110.6,1.05,2.99,-6.37],
	[112.32,3.22,5.29,-6.84],[113.14,5.73,7.31,-7.18]
]
const WHITE := "e1e0d4"
const SOIL := "83815b"
var route: Array[Vector2] = []
var base: Vector2
var axis: Vector2
var inward: Vector2

func p(s: float,t: float) -> Vector2:
	return base+axis*s+inward*t

func build(scene,crossing,first: Array) -> void:
	base = crossing.center
	axis = -crossing.east
	inward = crossing.north
	route.clear()
	var a := first
	for b in LINK+PLOTS+BANK:
		if b==BANK[0]:
			fork(scene,crossing)
			a = ENTRY
		var l := p(a[0],a[1])
		var r := p(a[0],a[2])
		var end_l := p(b[0],b[1])
		var end_r := p(b[0],b[2])
		var outside := -inward
		if b[0]>108.:
			outside = ((end_l+end_r)-(l+r)).normalized().orthogonal()*-1.
		var z: float = a[3]
		var h: float = b[3]
		scene.strip(l,r,end_r,end_l,z,h,"847665" if b[0]<92. else "786f61")
		scene.wall(l,end_l,z,h,.065,"9d9582")
		scene.beam((l+r)*.5,(end_l+end_r)*.5,-26.,minf(z,h)-.32,1.6,SOIL)
		var hill := 1.63 if b[0]<72. else (.36 if b[0]<92. else .15)
		var bank := 3.75 if b[0]>92. else .24
		var lip := 2.26 if b[0]>92. else .20
		scene.wall(r,end_r,z,h,hill,"a99985" if b[0]<72. else "a59f84")
		var high := r+inward*lip
		var high_end := end_r+inward*lip
		scene.quad(scene.xyz(r,z+hill),scene.xyz(end_r,h+hill),scene.xyz(high_end,h+hill+bank),scene.xyz(high,z+hill+bank),"978b78" if b[0]>92. else SOIL)
		scene.quad(scene.xyz(high,z+hill+bank),scene.xyz(high_end,h+hill+bank),scene.xyz(high_end+inward*13.,h+hill+bank+4.),scene.xyz(high+inward*13.,z+hill+bank+4.),"727d50")
		scene.quad(scene.xyz(l,z-.12),scene.xyz(end_l,h-.12),scene.xyz(end_l-inward*15.,h-11.),scene.xyz(l-inward*15.,z-11.),"767952")
		var level := .14 if b[0]>=77.3 and b[0]<86. else .88
		if b[0]==77.3:
			scene.block(l,Vector2(.043,.043),z,z+.88,WHITE)
		for dh in [level*.5,level]:
			scene.rail(l,end_l,z+dh,h+dh,WHITE)
		var count := ceili(l.distance_to(end_l)/1.74)
		if b[0]>94. and b[0]<100.:
			for dh in [.44,.87]:
				scene.rail(r,end_r,z+dh,h+dh,WHITE)
			scene.block(end_r,Vector2(.042,.042),h,h+.87,WHITE)
		for j in count:
			var f := float(j)/count
			var v := lerpf(z,h,f)
			scene.block(l.lerp(end_l,f),Vector2(.043,.043),v,v+level,WHITE)
			var bush := l.lerp(end_l,f)+outside*(1.57+.44*absf(sin(b[0])))
			if b[0]<94. or b[0]>102.:
				crossing.shrub(scene,bush,v-.84+.42*sin(a[0]+j))
			crossing.shrub(scene,bush+outside*1.66,v-1.84+.33*cos(b[0]*1.7))
			crossing.shrub(scene,high.lerp(high_end,f)+inward*1.62,v+hill+bank+.24*sin(a[0]))
			if b[0]>72. and b[0]<84.:
				var plant := high.lerp(high_end,f)+inward*.56
				scene.block(plant,Vector2(.037,.037),v+.35,v+1.3,"697438")
				var head := SphereMesh.new()
				head.radial_segments = 7
				head.rings = 3
				scene.mesh(head,"d7b34e",scene.xyz(plant,v+1.31)).scale = Vector3(.16,.2,.18)
		if b[0]<71. or b[0]>=104.9:
			tree(scene,end_l+outside*(2.38 if b[0]>=104.9 else 3.35),h-2.14)
		if b[0]>81. and b[0]<86.:
			tree(scene,end_r+inward*2.1,h+.46)
		route.append((end_l+end_r)*.5)
		a = b
	# 길이 꺾인 뒤 수관 뒤로 사라지는 지점. 멀리서 보이는 종료 벽을 만들지 않는다.
	route[-1] = route[-1].lerp(route[-2],.24)
	for side in [4.9,6.5,8.2]:
		tree(scene,p(116.6,side),-8.7)
		crossing.shrub(scene,p(115.3,side+1.),-6.51)
	var tip_l := p(113.14,5.73)
	var tip_r := p(113.14,7.31)
	var bend_l := p(114.35,8.06)
	var bend_r := p(113.33,8.38)
	scene.strip(tip_l,tip_r,bend_r,bend_l,-7.18,-7.53,"786f61")
	scene.wall(tip_r,bend_r,-7.18,-7.53,.92,"968a74")
	scene.beam(p(113.84,7.41),p(113.84,10.1),-23.,-7.67,2.38,SOIL)
	scene.quad(scene.xyz(p(106.,9.),-7.86),scene.xyz(p(127.,9.),-7.86),
		scene.xyz(p(127.,36.),-16.),scene.xyz(p(106.,36.),-16.),"71825a")
	for j in 6:
		crossing.shrub(scene,p(108.+j*2.12,11.+cos(j)), -8.3)
	scene.beam(p(121.,-12.),p(121.,39.),-41.,-11.,13.,"707d56")
	scene.quad(scene.xyz(p(53.,71.),-28.),scene.xyz(p(151.,71.),-28.),
		scene.xyz(p(151.,71.),8.),scene.xyz(p(53.,71.),1.),"92a4a1")
	for h in [.44,.88]:
		scene.rail(tip_l,bend_l,-7.18+h,-7.53+h,WHITE)
		scene.rail(bend_l,bend_r,-7.53+h,-7.53+h,WHITE)
	for spot in [bend_l,bend_r]:
		scene.block(spot,Vector2(.046,.046),-7.54,-6.65,WHITE)
	route.append(p(113.14,6.52))
	route.append(p(113.75,7.88))
	for v in [[76.32,4.57,2.97],[86.7,7.68,1.52]]:
		var pole := CylinderMesh.new()
		pole.top_radius = .076
		pole.bottom_radius = .12
		pole.height = 7.6
		scene.mesh(pole,"8a9288",scene.xyz(p(v[0],v[1]),v[2]+3.73))
	scene.rail(p(76.32,4.57),p(86.7,7.68),9.85,7.91,"525356")
	skyline(scene)

# N165 H090, H180, H315. 석축 아래 포장 길에서 밭 사이로 분기한다.
func fork(scene,crossing) -> void:
	var start := p(88.1,5.42)
	scene.block(start,Vector2(.043,.043),1.33,2.21,WHITE)
	var stop := p(89.44,5.42)
	var a := start
	var b := p(88.1,6.26)
	var z := 1.33
	var branch: Array[Vector2] = []
	for row in [[89.44,5.42,6.26,1.33],[91.,5.47,6.19,1.31],[93.,5.77,6.52,1.25],
			[95.,6.44,7.26,1.13],[97.,7.48,8.33,1.04],[98.7,9.04,10.13,.91]]:
		var c := p(row[0],row[1])
		var d := p(row[0],row[2])
		var h: float = row[3]
		scene.strip(a,b,d,c,z,h,"68676a")
		scene.wall(b,d,z,h,1.83,"aa9d87")
		scene.quad(scene.xyz(b,z+1.83),scene.xyz(d,h+1.83),scene.xyz(d+inward*9.,h+2.6),scene.xyz(b+inward*9.,z+2.6),SOIL)
		if c!=stop:
			scene.wall(a,c,z,h,.06,"acaa95")
			scene.quad(scene.xyz(a,z),scene.xyz(c,h),scene.xyz(c-inward*3.2,h-2.4),scene.xyz(a-inward*3.2,z-2.4),"738250")
			crossing.shrub(scene,c-inward*1.14,h-.67)
		branch.append((c+d)*.5)
		a = c
		b = d
		z = h
	branch[-1] = branch[-1].lerp(branch[-2],.31)
	route.append_array(branch)
	branch.reverse()
	route.append_array(branch)
	route.append(p(88.77,5.84))
	scene.beam(p(89.85,8.43),p(94.12,8.82),3.,6.2,4.05,"c2b8a2")
	scene.beam(p(89.57,8.43),p(94.39,8.82),6.2,6.38,4.47,"6b706f")
	tree(scene,p(99.,12.),.6)
	tree(scene,p(86.2,8.45),1.18)
	scene.block(p(87.1,6.54),Vector2(.16,.16),1.21,7.66,"897d6b")
	tree(scene,p(101.,9.),-.6)
	# N165 → N175. 두 가장자리의 굽이를 따로 기록한다.
	a = start
	b = stop
	z = 1.33
	for row in [[88.09,4.26,89.34,4.36,.95],[88.18,2.94,89.68,3.46,.49],
			[88.68,1.56,90.27,2.83,.08],[90.08,.76,90.97,2.45,-.35],
			[91.86,.39,92.11,2.11,-.89],[ENTRY[0],ENTRY[1],ENTRY[0],ENTRY[2],ENTRY[3]]]:
		var c := p(row[0],row[1])
		var d := p(row[2],row[3])
		var h: float = row[4]
		scene.strip(a,b,d,c,z,h,"998c78")
		scene.wall(a,c,z,h,.03,SOIL)
		scene.wall(b,d,z,h,.08,SOIL)
		if row[0]>88.5:
			for dh in [.46,.86]:
				scene.rail(a,c,z+dh,h+dh,WHITE)
			scene.block(a,Vector2(.044,.044),z,z+.86,WHITE)
		else:
			crossing.shrub(scene,c-axis*1.1,h-.32)
		var edge := (d-c).normalized()
		scene.quad(scene.xyz(b,z),scene.xyz(d,h),scene.xyz(d+edge*2.,h+.93),scene.xyz(b+edge*2.,z+.93),SOIL)
		scene.quad(scene.xyz(a,z),scene.xyz(c,h),scene.xyz(c-edge*6.,h-6.),scene.xyz(a-edge*6.,z-6.),"657551")
		crossing.shrub(scene,d+edge*1.09,h+.19)
		route.append((c+d)*.5)
		a = c
		b = d
		z = h
	scene.block(p(ENTRY[0],ENTRY[2]),Vector2(.042,.042),ENTRY[3],ENTRY[3]+.87,WHITE)
	scene.block(p(93.68,-.26),Vector2(.14,.14),-1.68,5.51,"497369")
	scene.beam(p(92.3,1.97),p(93.08,1.97),-.43,.18,.05,"b7bcb6")
	for s in [92.38,93.]:
		scene.block(p(s,1.97),Vector2(.04,.04),-1.17,-.42,WHITE)

func tree(scene,spot: Vector2,z: float) -> void:
	scene.block(spot,Vector2(.21,.24),z-2.1,z+4.54,"665341")
	var ball := SphereMesh.new()
	ball.radial_segments = 9
	ball.rings = 5
	scene.mesh(ball,"4f6244",scene.xyz(spot,z+4.01)).scale = Vector3(5.31,4.69,5.25)

func skyline(scene) -> void:
	# N183 H000·N175 H270 바깥 굽이의 원경. 오를 수 있는 지면과 구분한다.
	var ridge := [[-174.,11.],[-109.,19.],[-72.,8.],[-49.,12.],[-26.,18.],
		[-4.,13.],[18.,9.],[44.,15.],[128.,4.]]
	for i in range(1,ridge.size()):
		var a: Array = ridge[i-1]
		var b: Array = ridge[i]
		var s := p(202.,a[0])
		var t := p(202.,b[0])
		scene.quad(scene.xyz(s,-40.),scene.xyz(t,-40.),scene.xyz(t,b[1]),scene.xyz(s,a[1]),"899fa2")
	scene.beam(p(109.,-120.),p(109.,-16.),-48.,-19.,180.,"87928a")
	for i in range(1,ridge.size()):
		var a: Array = ridge[i-1]
		var b: Array = ridge[i]
		var s := p(87.+a[0],-101.)
		var t := p(87.+b[0],-101.)
		scene.quad(scene.xyz(s,-42.),scene.xyz(t,-42.),scene.xyz(t,b[1]),scene.xyz(s,a[1]),"899fa2")
	for row in [[78.,-24.,-5.,6.],[89.,-27.,-5.1,4.],[97.,-31.,-6.,5.],
			[84.,-36.,-2.,6.],[94.,-45.,-1.5,7.],[103.,-40.,-3.,8.],
			[110.,-6.2,-7.94,4.5],[116.,-11.5,-6.65,5.4],[122.,-18.,-6.12,6.1],[118.,-3.7,-3.46,5.1],[120.,-11.,-7.9,6.7],[125.,-2.,-5.1,7.1],
			[129.,-17.,-8.5,10.2],[141.,-7.,-6.4,8.8],[143.,-21.,-4.1,7.9],
			[156.,-12.,-5.2,14.],[160.,-30.,-2.2,12.]]:
		var point := p(row[0],row[1])
		scene.beam(point-axis*3.,point+axis*3.,-21.,row[2],row[3],"c3b6a4")
		scene.beam(point-axis*3.26,point+axis*3.26,row[2],row[2]+.46,row[3]+.48,"69737a")

func views() -> Array:
	return [[p(88.77,5.84),197.,1.33,"N165_180"],[p(88.77,5.84),294.,1.33,"N165_315"],
		[p(88.77,5.84),109.,1.33,"N165_090"],[p(80.,5.89),288.,2.54,"N183_000"],[p(80.,5.89),118.,2.54,"N183_180"],
		[p(ENTRY[0],1.07),284.,ENTRY[3],"N175_270"],[p(104.9,-.31),282.,-5.24,"N174_000"],
		[p(110.6,2.02),339.,-6.37,"hill_end"],[p(113.14,6.52),358.,-7.18,"hill_bend"]]
