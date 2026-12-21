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
	[8.52,.41,1.49,-1.59,"N271"],
	[10.04,.61,1.51,-1.59,"N271"],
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
			wall(left,a,height,z,3.15 if i<7 else 2.05,ROCK)
			if i<7:
				for dz in [3.23,3.62,3.96]:
					rail(left,a,height+dz,z+dz,"784e43")
				block(a,Vector2(.042,.042),z+3.14,z+4.,"784e43")
			else:
				wall(left,a,height+2.05,z+2.05,.63,"a89c89")
		wall(right,b,height,z,.83 if i==0 else (.53 if i==1 else .025), "95503b" if i==0 else STONE)
		left = a
		right = b
		height = z
	beam(left,right,height-1.,height+2.6,.12,PLASTER)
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
	beam(at(-1.5,-2.54),at(8.47,-1.59),1.54,6.21,3.78,"ae6752")
	beam(at(10.22,-1.54),at(15.71,-2.07),.35,4.21,3.8,"a8a79b")

func stairs() -> void:
	# N271 H315 P-25. 아래 단은 윤곽 추정, 참 뒤는 잠정치.
	var z := -1.59
	var r := .39
	wall(at(10.04,.39),at(10.04,.61),z,z,2.68,ROCK)
	wall(at(8.52,.39),at(8.52,.41),z,z,3.15,ROCK)
	strip(at(8.52,.41),at(10.04,.61),at(10.04,.39),at(8.52,.39),z,z,STONE)
	for flight_index in 2:
		var count := 11 if flight_index==0 else 9
		var depth := .238 if flight_index==0 else .215
		var rise := .166 if flight_index==0 else .169
		var start := r
		var base := z
		for i in count:
			var a := at(8.52,r)
			var b := at(10.04,r)
			r -= depth
			quad(xyz(a,z-.02),xyz(b,z-.02),xyz(b,z+rise),xyz(a,z+rise),ROCK)
			z += rise
			strip(a,b,at(10.04,r),at(8.52,r),z,z,"bfb8aa")
		rail(at(8.58,start),at(8.58,r),base+.72,z+.72,PLASTER)
		for side in [8.52,10.04]:
			wall(at(side,start),at(side,r),base,z,1.38,ROCK)
			if flight_index==0:
				wall(at(side,start),at(side,r),base+1.38,z+1.38,1.3,ROCK)
			wall(at(side,r),at(side,r-.94),z,z,1.38,ROCK)
		strip(at(8.52,r),at(10.04,r),at(10.04,r-.94),at(8.52,r-.94),z,z,STONE)
		r -= .94
	beam(at(8.52,r),at(10.04,r),z-.46,z+2.3,.12,PLASTER)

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
	for route in [path,[at(9.45,.96),at(9.45,-5.74)]]:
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
	return edge_check()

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
