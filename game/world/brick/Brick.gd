extends "res://world/f6/F6.gd"
## N289 → N284 → N271. N289 H045 수평 방향을 따라 거리, 좌우 경계, 상대 높이(m).
## H045 P-25 원본에서 각각 추정. 촬영 간 거리는 위치 기록을 참고했다.
const SECTIONS := [
	[-1.15,-.65,.51,-1.32,"N289"],
	[0.,-.43,.48,-1.36,"N289"],
	[1.25,-.32,.61,-1.38,"N289"],
	[3.,-.14,.84,-1.42,"N284"],
	[5.1,.04,1.14,-1.48,"N284"],
	[7.6,.27,1.32,-1.56,"N284"],
	[8.10,.34,1.49,-1.59,"N271"],
	[9.60,.56,1.51,-1.59,"N271"],
	[11.7,.76,1.61,-1.65,"N271"],
	[13.3,.61,1.63,-1.76,"N271"],
	[15.5,.34,1.36,-1.94,"N271"]
]
const VIEWS := [[289,0.,.035,-1.36],[284,3.,.35,-1.42],[271,9.45,.96,-1.59]]
const FACE := Vector2(.529919,.848048)
const SIDE := Vector2(.848048,-.529919)
const JOIN := Vector2(17.,2.145)
const ORIGIN := JOIN+FACE*2.55+SIDE*.74
const BLUE := "738398"
const ROCK := "887e72"

func at(s: float, r: float) -> Vector2:
	return ORIGIN+FACE*s+SIDE*r

func east_end() -> void:
	var left := point(ROAD.size()-1,2)
	var right := point(ROAD.size()-1,0)
	var height := -1.31
	for i in SECTIONS.size():
		var row: Array = SECTIONS[i]
		var a := at(row[0],row[1])
		var b := at(row[0],row[2])
		var z: float = row[3]
		strip(left,right,b,a,height,z,"686463")
		quad(xyz(right,height+.005),xyz(right-SIDE*.13,height+.005),xyz(b-SIDE*.13,z+.005),xyz(b,z+.005),STONE)
		if i!=7:
			wall(left,a,height,z,3.15 if i<7 else 1.67,ROCK)
			if i<7:
				for dz in [3.23,3.62,3.96]:
					rail(left,a,height+dz,z+dz,"784e43")
				block(a,Vector2(.042,.042),z+3.14,z+4.,"784e43")
			else:
				quad(xyz(left,height+1.67),xyz(a,z+1.67),xyz(a,z+2.68),xyz(left,height+2.68),"a89c89")
		wall(right,b,height,z,.83 if i==0 else (.53 if i==1 else .025), "95503b" if i==0 else STONE)
		left = a
		right = b
		height = z
	brick_end(left,right,height)
	var pole := CylinderMesh.new()
	pole.top_radius = .107
	pole.bottom_radius = .14
	pole.height = 8.
	mesh(pole,"989288",xyz(at(-1.15,-.67),2.68))
	for k in 5:
		var canopy := SphereMesh.new()
		canopy.radial_segments = 9
		canopy.rings = 5
		mesh(canopy,"647950" if k%2 else "4f6543",xyz(at(-3.7+k*.68,2.55),-.54+k*.18)).scale = Vector3(2.1,2.8,2.23)
	beam(at(-.6,3.93),at(7.54,4.67),-5.,-4.2,7.3,"777567")
	homes()
	stairs()

func brick_end(left: Vector2,right: Vector2,height: float) -> void:
	beam(left,right,height-1.,height+2.6,.12,PLASTER)

func homes() -> void:
	# N289 H090, N284 H090. 도로보다 낮은 집과 외부 출입 계단.
	beam(at(-.6,3.93),at(7.54,4.67),-5.,1.9,3.96,"d4cbbd")
	beam(at(-.9,3.93),at(7.82,4.67),1.9,2.09,4.52,CAP)
	beam(at(2.21,2.12),at(3.22,2.3),-1.22,.82,.13,"807974")
	beam(at(2.13,1.81),at(4.,1.93),-1.41,-1.23,1.16,BLUE)
	rail(at(2.13,1.23),at(4.,1.35),-.37,-.37,BLUE)
	for i in 7:
		block(at(2.13+.31*i,1.23+.02*i),Vector2(.035,.035),-1.24,-.37,BLUE)
	for t in [2.22,3.84]:
		block(at(t,1.4),Vector2(.095,.095),-4.5,-1.4,BLUE)
	for i in 6:
		var z := -1.23-.17*(i+1)
		beam(at(4.1+.23*i,1.43),at(4.1+.23*i,2.26),z-.1,z,.24,BLUE)
	rail(at(4.,1.35),at(5.45,1.35),-.37,-1.39,BLUE)
	beam(at(11.35,4.53),at(15.6,4.32),-4.8,2.34,4.12,"d6c5b5")
	beam(at(11.08,4.53),at(15.85,4.32),2.34,2.51,4.57,CAP)
	beam(at(-1.5,-2.54),at(8.04,-1.62),1.54,6.21,3.78,"ae6752")
	beam(at(10.12,-1.64),at(15.71,-2.07),.35,4.21,3.8,"a8a79b")

# H315 P-25에서 보이는 아래 12단의 앞 모서리. 참 너머 단수는 가림 때문에 잠정치다.
var noses: Array[Vector3] = []

func stairs() -> void:
	noses.clear()
	var z := -1.59
	var r := .197
	wall(at(9.60,r),at(9.60,.56),z,z,1.70,ROCK)
	beam(at(8.04,-3.55),at(8.03,-5.17),1.04,4.12,1.07,PLASTER)
	wall(at(8.10,r),at(8.10,.34),z,z,3.15,ROCK)
	strip(at(8.10,.34),at(9.60,.56),at(9.60,r),at(8.10,r),z,z,STONE)
	for flight in [[8.10,9.60,12,.215,.144,.89],[8.62,9.77,9,.226,.17,.58],[8.97,9.77,9,.21,.167,.76]]:
		var left: float = flight[0]
		var right: float = flight[1]
		var start := r
		var base := z
		for i in flight[2]:
			var a := at(left,r)
			var b := at(right,r)
			if left==8.10:
				right += .17/12.
			r -= flight[3]
			quad(xyz(a,z-.02),xyz(b,z-.02),xyz(b,z+flight[4]),xyz(a,z+flight[4]),"756c62")
			z += flight[4]
			noses.append(xyz(b,z))
			if left>8.10:
				beam(a,b,z-.021,z,.022,"afa392")
			strip(a,b,at(right,r),at(left,r),z,z,"aaa192")
		var landing := r
		r -= flight[5]
		strip(at(left,landing),at(right,landing),at(right,r),at(left,r),z,z,STONE)
		for side in [left,right]:
			var height := 3.12 if side==left else 1.70
			var near: float = left if side==left else flight[1]
			wall(at(near,start),at(side,landing),base,z,height,ROCK)
			wall(at(side,landing),at(side,r),z,z,height,ROCK)
		if left==8.10:
			rail(at(8.16,start),at(8.16,landing),base+.19,z+.105,PLASTER)
			rail(at(9.56,start),at(9.73,landing),base+.19,z+.105,PLASTER)
			wall(at(left,r),at(8.62,r),z,z,2.65,ROCK)
		elif left==8.62:
			wall(at(left,r),at(8.97,r),z,z,1.93,ROCK)
	beam(at(8.97,r),at(9.77,r),z-.46,z+2.3,.12,"657550")

func stair_check() -> int:
	var rows := [565,490,434,382,340,303,270,240,215,193,173,155]
	var inverse := Basis.from_euler(Vector3(deg_to_rad(-25.),deg_to_rad(13.-315.),0.)).inverse()
	var eye := xyz(at(VIEWS[2][1],VIEWS[2][2]),VIEWS[2][3]+EYE)
	var peak := Vector2.ZERO
	for i in rows.size():
		var ray := inverse*(noses[i]-eye)
		var uv := Vector2(320,320)+Vector2(ray.x,-ray.y)*320./(-ray.z)
		peak = peak.max((uv-Vector2(357,rows[i])).abs())
	print("N271 H315 lower flight peak x/y ",peak)
	return int(peak.x>10. or peak.y>10.)

# 640px 원본에서 벽의 하단과 오른쪽 턱 외측을 판독. 다른 구역에는 적용하지 않는다.
func edge_check() -> int:
	var samples := [
		[[580,236,448],[480,266,429],[380,297,412]],
		[[580,214,445],[480,251,429],[380,279,410]],
		[[580,248,469],[480,267,431],[380,290,388]]
	]
	var errors := 0
	var inverse := Basis.from_euler(Vector3(deg_to_rad(-25.),deg_to_rad(-32.),0.)).inverse()
	for i in VIEWS.size():
		var view: Array = VIEWS[i]
		var eye := xyz(at(view[1],view[2]),view[3]+EYE)
		var peak := 0.
		for row in samples[i]:
			for side in [1,2]:
				var prev := Vector2.ZERO
				var found := false
				for section in SECTIONS:
					var ray := inverse*(xyz(at(section[0],section[side]),section[3])-eye)
					if ray.z>=0.:
						continue
					var uv := Vector2(320,320)+Vector2(ray.x,-ray.y)*320./(-ray.z)
					if prev.y>=row[0] and uv.y<=row[0]:
						var x := lerpf(prev.x,uv.x,inverse_lerp(prev.y,uv.y,row[0]))
						peak = maxf(peak,absf(x-row[side]))
						found = true
						break
					prev = uv
				if not found:
					errors += 1
		print("N%d H045 edge peak %.1f px" % [view[0],peak])
		if peak>25.:
			errors += 1
	return errors

func extra_checks() -> int:
	var path := [Vector2(15.5,1.91),JOIN]
	for row in SECTIONS:
		path.append(at(row[0],(row[1]+row[2])*.5))
	path[-1] = at(15.17,.85)
	for route in [path,[at(9.45,.96),at(9.13,.45),at(9.13,-3.),at(9.34,-5.45),at(9.34,-8.1)]]:
		foot = route[0]
		level = -1.30 if route==path else -1.59
		for direction in 2:
			for target: Vector2 in route:
				while foot.distance_to(target)>.001:
					if not move_to(foot.move_toward(target,.02)):
						push_error("동쪽 보행 중단 %s %s" % [foot,level])
						return 1
			route.reverse()
	print("N289–N271 lane and stairs round trips OK")
	return edge_check()+stair_check()

func _ready() -> void:
	super()
	if reviewing or not OS.get_cmdline_user_args().has("--brick-survey"):
		return
	reviewing = true
	cam.fov = 90.
	for row in VIEWS:
		foot = at(row[1],row[2])
		level = floor_at(foot,row[3])
		for heading in [45,225,315]:
			yaw = heading
			pitch = -25
			pose()
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://N%d_%03d.png" % [row[0],heading])
	get_tree().quit()
