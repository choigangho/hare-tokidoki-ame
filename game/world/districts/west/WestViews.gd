extends RefCounted
## 서부 F6의 원본 대조용 추정 시점과 연결 구간 촬영 순서.
const Walk := preload("res://player/Walk.gd")

static func configure(town,air_count: int) -> void:
	var views: Array = town.views
	var camera: Camera3D = town.camera
	var walker = town.walker
	# 인쇄소에서 목조집까지 굽이마다 양방향을 보행 눈높이로 찍는다.
	if "--f6" in OS.get_cmdline_user_args():
		views.clear()
		var lane := PackedVector2Array([Vector2(79.39,-70.51),Vector2(88.38,-70.70),
			Vector2(93.35,-71.36),Vector2(99.36,-72.31)])
		for direction: int in [1,-1]:
			for step in range(lane.size()-1):
				var i := step if direction>0 else lane.size()-1-step
				var p := lane[i]
				var aim := lane[i+direction]
				var eye := Vector3(p.x,walker.height_at(p)+Walk.EYE,p.y)
				views.append([eye,Vector3(aim.x,walker.height_at(aim)+Walk.EYE-.35,aim.y)])
	if "--high-windows" in OS.get_cmdline_user_args():
		views.clear()
		for aim: Array in [[110.43,76.93,114.1,78.2,30.45],[109.68,76.18,112.04,75.47,31.36],
				[115.42,80.05,113.6,77.6,30.25],[117.84,83.62,114.9,79.42,30.55],
				[110.43,76.93,109.92,73.85,29.56],[112.74,77.66,111.66,75.12,31.03],
				[111.4,75.55,113.4,78.2,30.43],[120.48,81.19,119.8,80.56,27.35]]:
			var flat := Vector2(aim[0],-aim[1])
			var h: float = walker.height_at(flat)
			assert(is_finite(h),str(flat))
			views.append([Vector3(flat.x,h+Walk.EYE,flat.y),Vector3(aim[2],aim[4],-aim[3])])
	if "--brick-bend" in OS.get_cmdline_user_args():
		views.clear()
		for aim: Array in [[99.36,72.31,104.03,73.68,31.1],[103.25,73.38,108.32,75.4,31.5],
				[109.68,76.18,106.1,71.6,30.94],[110.43,76.93,105.2,74.1,31.25],
				[104.03,73.68,99.36,72.31,31.05]]:
			var flat := Vector2(aim[0],-aim[1])
			var h: float = walker.height_at(flat)
			assert(is_finite(h),str(flat))
			views.append([Vector3(flat.x,h+Walk.EYE,flat.y),Vector3(aim[2],aim[4],-aim[3])])
	if "--press-bend" in OS.get_cmdline_user_args():
		views.clear()
		for aim: Array in [[67.7,77.92,64.8,82.6,32.55],[65.13,80.42,64.8,85.45,33.46],
				[64.88,84.97,65.1,80.59,31.88],[62.16,81.81,67.6,79.18,32.61],
				[69.49,75.85,64.56,81.11,32.53]]:
			var flat := Vector2(aim[0],-aim[1])
			var h: float = walker.height_at(flat)
			assert(is_finite(h),str(flat))
			views.append([Vector3(flat.x,h+Walk.EYE,flat.y),Vector3(aim[2],aim[4],-aim[3])])
	if "--fork-light" in OS.get_cmdline_user_args():
		views.clear()
		camera.fov = 59.
		town.add_reference_view(Vector2(93.63,-71.69),-27.,-4.)
		town.add_reference_view(Vector2(93.55,-72.09),-68.,4.)
		town.add_reference_view(Vector2(93.55,-72.09),35.,-9.)
		town.add_reference_view(Vector2(92.81,-71.4),-7.,1.)
		town.add_reference_view(Vector2(89.32,-73.48),96.,-25.)
		views.append([Vector3(92.,47.,-82.),Vector3(79.,28.,-25.)])
	if "--air-study" in OS.get_cmdline_user_args():
		views.clear()
		camera.fov = 55.
		for i in air_count:
			views.append([Vector3(92.,47.,-82.),Vector3(79.,28.,-25.)])
			town.add_reference_view(Vector2(93.63,-71.69),-27.,-4.)
	if "--n288" in OS.get_cmdline_user_args():
		views.clear()
		camera.fov = 90.
		# N287과 N291 쪽 통행로를 기준으로 원본 방위를 한 번만 회전한다.
		var flat := Vector2(93.55,-72.09)
		var heading := -24.
		var args := OS.get_cmdline_user_args()
		var angles := [Vector2(0,0),Vector2(315,-25),Vector2(0,-25),Vector2(45,-25)]
		if "--west-fit" in args:
			angles = [Vector2(270,0),Vector2(270,-25),Vector2(315,-25)]
		if "--bed" in args:
			angles = [Vector2(315,-25),Vector2(270,0)]
		if "--ring" in args:
			angles.clear()
			for i in 8:
				angles.append(Vector2(i*45,0))
		elif "--sides" in args:
			angles = [Vector2(270,0),Vector2(135,0),Vector2(0,0)]
		for angle: Vector2 in angles:
			town.add_reference_view(flat,wrapf(heading+angle.x,0.,360.),angle.y,31.20)
		if "--bed" in args:
			town.add_reference_view(Vector2(89.83,-73.49),103.,-48.)
			town.add_reference_view(Vector2(93.05,-73.05),288.,-38.)
		if "--west-fit" in args:
			town.add_reference_view(Vector2(90.37,-71.27),268.,-18.)
			town.add_reference_view(Vector2(85.39,-70.38),104.,-16.)
		if "--landing" in args:
			town.add_reference_view(Vector2(89.32,-73.48),96.,-25.)
	if "--upper-fork" in OS.get_cmdline_user_args():
		views.clear()
		const Steps := preload("res://world/districts/harbor/GardenSteps.gd")
		for aim: Vector3 in [Vector3(0,7.5,14),Vector3(4.95,7.5,13),Vector3(10.82,179,-19),Vector3(10.82,7.5,-8)]:
			var foot := Steps.FOOT+Steps.UPHILL*Steps.TURN+Steps.RIGHT*aim.x
			town.add_reference_view(Vector2(foot.x,foot.z),aim.y,aim.z)
		camera.fov = 90.
		town.add_reference_view(Vector2(93.55,-72.09),246.,0.)
		town.add_reference_view(Vector2(93.55,-72.09),291.,0.)
	if "--press-reference" in OS.get_cmdline_user_args():
		if "--n288" not in OS.get_cmdline_user_args():
			views.clear()
		camera.fov = 90.
		if "--survey" in OS.get_cmdline_user_args():
			town.add_reference_view(Vector2(65.8,-80.2),90.,0.)
			town.add_reference_view(Vector2(65.8,-80.2),135.,-25.)
			town.add_reference_view(Vector2(67.7,-77.),315.,-25.)
		else:
			town.add_reference_view(Vector2(64.38,-80.76),-43.5,0.,33.39)
			town.add_reference_view(Vector2(64.38,-80.76),1.5,-25.,33.39)
			town.add_reference_view(Vector2(65.67,-80.53),91.,-25.,33.33)
	if "--garden-steps" in OS.get_cmdline_user_args():
		views.clear()
		for aim: Array in [[93.35,71.06,93.46,73.8,31.72],[92.88,72.04,90.3,75.1,31.9],
				[89.32,73.48,93.55,72.09,30.92],[90.37,70.96,93.55,72.09,31.3],
				[93.04,71.18,93.61,72.68,30.13],[94.28,71.58,93.55,72.09,30.52]]:
			var flat := Vector2(aim[0],-aim[1])
			views.append([Vector3(flat.x,walker.height_at(flat)+Walk.EYE,flat.y),Vector3(aim[2],aim[4],-aim[3])])

static func select(key: String,add_view: Callable) -> bool:
	match key:
		"N335_000_0", "N335_045_0", "N335_090_0", "N335_135_0", "N335_180_0", "N335_225_0", "N335_270_0", "N335_315_0":
			add_view.call(Vector2(135.85,-40.93),float(key.get_slice("_",1)),0.,5.52)
		"N382_000_0", "N382_045_0", "N382_090_0", "N382_135_0", "N382_180_0", "N382_225_0", "N382_270_0", "N382_315_0":
			add_view.call(Vector2(158.42,-1.98),float(key.get_slice("_",1)),0.,5.28)
		"N377_000_0", "N377_045_0", "N377_090_0", "N377_135_0", "N377_180_0", "N377_225_0", "N377_270_0", "N377_315_0":
			add_view.call(Vector2(166.,-9.1),float(key.get_slice("_",1)),0.,5.28)
		"N308_000_0", "N308_045_0", "N308_090_0", "N308_135_0", "N308_180_0", "N308_225_0", "N308_270_0", "N308_315_0":
			add_view.call(Vector2(178.2,-61.6),float(key.get_slice("_",1))-10.,0.,5.38)
		"N224_000_0", "N224_045_0", "N224_090_0", "N224_135_0", "N224_180_0", "N224_225_0", "N224_270_0", "N224_315_0":
			add_view.call(Vector2(205.228,-105.941),float(key.get_slice("_",1))-3.,0.,14.52)
		"N225_000_0", "N225_045_0", "N225_090_0", "N225_135_0", "N225_180_0", "N225_225_0", "N225_270_0", "N225_315_0":
			add_view.call(Vector2(204.902,-107.529),float(key.get_slice("_",1))-3.,0.,14.78)
		"N244_000_0", "N244_045_0", "N244_090_0", "N244_135_0", "N244_180_0", "N244_225_0", "N244_270_0", "N244_315_0":
			add_view.call(Vector2(207.253,-97.237),float(key.get_slice("_",1))-4.,0.,11.96)
		"N245_000_0", "N245_045_0", "N245_090_0", "N245_135_0", "N245_180_0", "N245_225_0", "N245_270_0", "N245_315_0":
			add_view.call(Vector2(209.043,-91.061),float(key.get_slice("_",1))-8.,0.,8.55)
		"N246_000_0", "N246_045_0", "N246_090_0", "N246_135_0", "N246_180_0", "N246_225_0", "N246_270_0", "N246_315_0":
			add_view.call(Vector2(206.966,-98.51),float(key.get_slice("_",1))-3.,0.,12.15)
		"N256_000_0", "N256_045_0", "N256_090_0", "N256_135_0", "N256_180_0", "N256_225_0", "N256_270_0", "N256_315_0":
			add_view.call(Vector2(211.04,-85.14),float(key.get_slice("_",1))+2.,0.,7.66)
		"N257_000_0", "N257_045_0", "N257_090_0", "N257_135_0", "N257_180_0", "N257_225_0", "N257_270_0", "N257_315_0":
			add_view.call(Vector2(209.3787,-89.4965),float(key.get_slice("_",1))+1.,0.,8.47)
		"N285_000_0", "N285_045_0", "N285_090_0", "N285_135_0", "N285_180_0", "N285_225_0", "N285_270_0", "N285_315_0":
			add_view.call(Vector2(195.375,-75.64),float(key.get_slice("_",1))+2.,0.,6.59)
		"N274_000_0", "N274_045_0", "N274_090_0", "N274_135_0", "N274_180_0", "N274_225_0", "N274_270_0", "N274_315_0":
			add_view.call(Vector2(205.7,-81.28),float(key.get_slice("_",1))+3.,0.,7.18)
		"N208_000_0", "N208_045_0", "N208_090_0", "N208_135_0", "N208_180_0", "N208_225_0", "N208_270_0", "N208_315_0":
			add_view.call(Vector2(197.569,-110.661),float(key.get_slice("_",1))-4.,0.,18.14)
		"N200_000_0", "N200_045_0", "N200_090_0", "N200_135_0", "N200_180_0", "N200_225_0", "N200_270_0", "N200_315_0":
			add_view.call(Vector2(200.152,-111.545),float(key.get_slice("_",1))-14.,0.,17.66)
		"N201_000_0", "N201_045_0", "N201_090_0", "N201_135_0", "N201_180_0", "N201_225_0", "N201_270_0", "N201_315_0":
			add_view.call(Vector2(201.133,-111.891),float(key.get_slice("_",1))-11.,0.,17.08)
		"N202_000_0", "N202_045_0", "N202_090_0", "N202_135_0", "N202_180_0", "N202_225_0", "N202_270_0", "N202_315_0":
			add_view.call(Vector2(198.96,-111.623),float(key.get_slice("_",1))-4.,0.,18.00)
		"N203_000_0", "N203_045_0", "N203_090_0", "N203_135_0", "N203_180_0", "N203_225_0", "N203_270_0", "N203_315_0":
			add_view.call(Vector2(201.825,-112.123),float(key.get_slice("_",1))-13.,0.,16.73)
		"N204_000_0", "N204_045_0", "N204_090_0", "N204_135_0", "N204_180_0", "N204_225_0", "N204_270_0", "N204_315_0":
			add_view.call(Vector2(202.767,-112.396),float(key.get_slice("_",1))-16.,0.,16.42)
		"N206_000_0", "N206_045_0", "N206_090_0", "N206_135_0", "N206_180_0", "N206_225_0", "N206_270_0", "N206_315_0":
			add_view.call(Vector2(203.555,-111.39),float(key.get_slice("_",1))-1.,0.,15.99)
		"N209_000_0", "N209_045_0", "N209_090_0", "N209_135_0", "N209_180_0", "N209_225_0", "N209_270_0", "N209_315_0":
			add_view.call(Vector2(194.21,-109.72),float(key.get_slice("_",1))+6.,0.,18.32)
		"N210_000_0", "N210_045_0", "N210_090_0", "N210_135_0", "N210_180_0", "N210_225_0", "N210_270_0", "N210_315_0":
			add_view.call(Vector2(192.04,-108.94),float(key.get_slice("_",1))+10.,0.,18.87)
		"N211_000_0", "N211_045_0", "N211_090_0", "N211_135_0", "N211_180_0", "N211_225_0", "N211_270_0", "N211_315_0":
			add_view.call(Vector2(188.39,-107.76),float(key.get_slice("_",1))+3.,0.,19.35)
		"N213_000_0", "N213_045_0", "N213_090_0", "N213_135_0", "N213_180_0", "N213_225_0", "N213_270_0", "N213_315_0":
			add_view.call(Vector2(186.08,-106.87),float(key.get_slice("_",1))+1.,0.,19.83)
		"N255_000_0", "N255_045_0", "N255_090_0", "N255_135_0", "N255_180_0", "N255_225_0", "N255_270_0", "N255_315_0":
			add_view.call(Vector2(124.99,-90.554),float(key.get_slice("_",1)),0.,30.12)
		"N261_000_0", "N261_045_0", "N261_090_0", "N261_135_0", "N261_180_0", "N261_225_0", "N261_270_0", "N261_315_0":
			add_view.call(Vector2(123.316,-88.792),float(key.get_slice("_",1)),0.,30.44)
		"N267_000_0", "N267_045_0", "N267_090_0", "N267_135_0", "N267_180_0", "N267_225_0", "N267_270_0", "N267_315_0":
			add_view.call(Vector2(121.636,-86.873),float(key.get_slice("_",1)),0.,30.65)
		"N240_000_0", "N240_045_0", "N240_090_0", "N240_135_0", "N240_180_0", "N240_225_0", "N240_270_0", "N240_315_0":
			add_view.call(Vector2(133.786,-99.233),float(key.get_slice("_",1)),0.,28.31)
		"N243_000_0", "N243_045_0", "N243_090_0", "N243_135_0", "N243_180_0", "N243_225_0", "N243_270_0", "N243_315_0":
			add_view.call(Vector2(132.086,-98.033),float(key.get_slice("_",1)),0.,28.46)
		"N249_000_0", "N249_045_0", "N249_090_0", "N249_135_0", "N249_180_0", "N249_225_0", "N249_270_0", "N249_315_0":
			add_view.call(Vector2(129.701,-96.209),float(key.get_slice("_",1)),0.,28.87)
		"N236_000_0", "N236_045_0", "N236_090_0", "N236_135_0", "N236_180_0", "N236_225_0", "N236_270_0", "N236_315_0":
			add_view.call(Vector2(152.05,-102.91),float(key.get_slice("_",1))+10.,0.,24.41)
		"N231_000_0", "N231_045_0", "N231_090_0", "N231_135_0", "N231_180_0", "N231_225_0", "N231_270_0", "N231_315_0":
			add_view.call(Vector2(148.36,-101.45),float(key.get_slice("_",1)),0.,24.77)
		"N228_000_0", "N228_045_0", "N228_090_0", "N228_135_0", "N228_180_0", "N228_225_0", "N228_270_0", "N228_315_0":
			add_view.call(Vector2(145.95,-102.77),float(key.get_slice("_",1)),0.,25.34)
		# 운동장 모서리와 두 계단 입구를 함께 맞춘 추정 시점.
		"N098_000_0", "N098_045_0", "N098_090_0", "N098_135_0", "N098_180_0", "N098_225_0", "N098_270_0", "N098_315_0":
			add_view.call(Vector2(175.65,-184.95),float(key.get_slice("_",1))+109.,0.,29.28)
		# 윗길 지붕과 계단 갈림에서 추정.
		"N067_000_0", "N067_045_0", "N067_090_0", "N067_135_0", "N067_180_0", "N067_225_0", "N067_270_0", "N067_315_0":
			add_view.call(Vector2(167.94,-192.36),float(key.get_slice("_",1))+19.,0.,35.15)
		# 학교 위 세 갈래와 계단 두 축으로 추정한 전망 위치.
		"N060_000_0", "N060_045_0", "N060_090_0", "N060_135_0", "N060_180_0", "N060_225_0", "N060_270_0", "N060_315_0":
			add_view.call(Vector2(160.25,-205.92),float(key.get_slice("_",1))-44.,0.,42.64)
		"N216_000_0", "N216_045_0", "N216_090_0", "N216_135_0", "N216_180_0", "N216_225_0", "N216_270_0", "N216_315_0":
			add_view.call(Vector2(180.423,-104.953),float(key.get_slice("_",1))+5.,0.,20.27)
		"N214_000_0", "N214_045_0", "N214_090_0", "N214_135_0", "N214_180_0", "N214_225_0", "N214_270_0", "N214_315_0":
			add_view.call(Vector2(184.,-106.34),float(key.get_slice("_",1))+7.,0.,19.91)
		"N251_000_0", "N251_045_0", "N251_090_0", "N251_135_0", "N251_180_0", "N251_225_0", "N251_270_0", "N251_315_0":
			add_view.call(Vector2(227.14,-94.02),float(key.get_slice("_",1))+2.,0.,8.91)
		"N260_000_0", "N260_045_0", "N260_090_0", "N260_135_0", "N260_180_0", "N260_225_0", "N260_270_0", "N260_315_0":
			add_view.call(Vector2(217.554,-86.746),float(key.get_slice("_",1))+2.,0.,8.24)
		"N286_000_0", "N286_045_0", "N286_090_0", "N286_135_0", "N286_180_0", "N286_225_0", "N286_270_0", "N286_315_0":
			add_view.call(Vector2(230.15,-71.85),float(key.get_slice("_",1))+1.,0.,5.47)
		"N298_000_0", "N298_045_0", "N298_090_0", "N298_135_0", "N298_180_0", "N298_225_0", "N298_270_0", "N298_315_0":
			add_view.call(Vector2(222.0,-65.6),float(key.get_slice("_",1)),0.,5.22)
		"N303_000_0", "N303_045_0", "N303_090_0", "N303_135_0", "N303_180_0", "N303_225_0", "N303_270_0", "N303_315_0":
			add_view.call(Vector2(223.45,-62.75),float(key.get_slice("_",1))-3.,0.,4.85)
		"N305_000_0", "N305_045_0", "N305_090_0", "N305_135_0", "N305_180_0", "N305_225_0", "N305_270_0", "N305_315_0":
			add_view.call(Vector2(213.6,-57.5),float(key.get_slice("_",1))+1.,0.,4.90)
		"N307_000_0", "N307_045_0", "N307_090_0", "N307_135_0", "N307_180_0", "N307_225_0", "N307_270_0", "N307_315_0":
			add_view.call(Vector2(210.,-55.),float(key.get_slice("_",1))-4.,0.,5.35)
		"N314_000_0", "N314_045_0", "N314_090_0", "N314_135_0", "N314_180_0", "N314_225_0", "N314_270_0", "N314_315_0":
			add_view.call(Vector2(201.1,-48.8),float(key.get_slice("_",1))-4.,0.,5.28)
		"N313_000_0", "N313_045_0", "N313_090_0", "N313_135_0", "N313_180_0", "N313_225_0", "N313_270_0", "N313_315_0":
			add_view.call(Vector2(206.,-51.),float(key.get_slice("_",1))-6.,0.,5.46)
		"N319_000_0", "N319_045_0", "N319_090_0", "N319_135_0", "N319_180_0", "N319_225_0", "N319_270_0", "N319_315_0":
			add_view.call(Vector2(196.45,-45.95),float(key.get_slice("_",1))-5.,0.,5.45)
		"N312_000_0", "N312_045_0", "N312_090_0", "N312_135_0", "N312_180_0", "N312_225_0", "N312_270_0", "N312_315_0":
			add_view.call(Vector2(192.2,-56.2),float(key.get_slice("_",1)),0.,5.93)
		"N311_000_0", "N311_045_0", "N311_090_0", "N311_135_0", "N311_180_0", "N311_225_0", "N311_270_0", "N311_315_0":
			add_view.call(Vector2(169.5,-56.6),float(key.get_slice("_",1)),0.,5.32)
		"N318_000_0", "N318_045_0", "N318_090_0", "N318_135_0", "N318_180_0", "N318_225_0", "N318_270_0", "N318_315_0":
			add_view.call(Vector2(157.74,-51.13),float(key.get_slice("_",1)),0.,5.60)
		"N326_000_0", "N326_045_0", "N326_090_0", "N326_135_0", "N326_180_0", "N326_225_0", "N326_270_0", "N326_315_0":
			add_view.call(Vector2(144.27,-45.22),float(key.get_slice("_",1)),0.,5.52)
		"N338_000_0", "N338_045_0", "N338_090_0", "N338_135_0", "N338_180_0", "N338_225_0", "N338_270_0", "N338_315_0":
			add_view.call(Vector2(127.4,-38.2),float(key.get_slice("_",1)),0.,5.48)
		"N344_000_0", "N344_045_0", "N344_090_0", "N344_135_0", "N344_180_0", "N344_225_0", "N344_270_0", "N344_315_0":
			add_view.call(Vector2(115.,-33.4),float(key.get_slice("_",1)),0.,5.39)
		"N347_000_0", "N347_045_0", "N347_090_0", "N347_135_0", "N347_180_0", "N347_225_0", "N347_270_0", "N347_315_0":
			add_view.call(Vector2(106.17,-31.083),fposmod(float(key.get_slice("_",1))-1.,360.),0.,5.34)
		"N350_000_0", "N350_045_0", "N350_090_0", "N350_135_0", "N350_180_0", "N350_225_0", "N350_270_0", "N350_315_0":
			add_view.call(Vector2(102.018,-29.92),fposmod(float(key.get_slice("_",1))-1.,360.),0.,5.32)
		"N359_000_0", "N359_045_0", "N359_090_0", "N359_135_0", "N359_180_0", "N359_225_0", "N359_270_0", "N359_315_0":
			add_view.call(Vector2(80.3,-24.),float(key.get_slice("_",1)),0.,5.17)
		"N357_000_0", "N357_045_0", "N357_090_0", "N357_135_0", "N357_180_0", "N357_225_0", "N357_270_0", "N357_315_0":
			add_view.call(Vector2(88.896,-26.745),fposmod(float(key.get_slice("_",1)),360.),0.,5.22)
		"N291_090_0": add_view.call(Vector2(102.85,-73.22),59.,0.)
		"N292_270_0": add_view.call(Vector2(103.93,-73.64),233.,0.)
		"N289_090_0": add_view.call(Vector2(107.95,-75.25),75.,0.)
		# B2353과 B2354의 모서리 및 철제 계단참. 보행 가능한 위치에서 맞춘다.
		"N284_000_0","N284_045_0","N284_090_0","N284_135_0","N284_180_0","N284_225_0","N284_270_0","N284_315_0":
			add_view.call(Vector2(109.12,-76.24),fposmod(float(key.get_slice("_",1))+8.,360.),0.)
		"N271_270_0": add_view.call(Vector2(116.32,-81.84),270.,0.)
		# 교문과 축대 사이 거리 차이가 있어 돌담 대조용 근접 시점은 따로 둔다.
		"bank_steps": add_view.call(Vector2(178.63,-150.64),260.,0.)
		"bank_corner": add_view.call(Vector2(178.63,-150.64),305.,0.)
		"N149_270_0": add_view.call(Vector2(178.75,-151.47),237.,0.,26.2)
		"N149_315_0": add_view.call(Vector2(178.75,-151.47),282.,0.,26.2)
		"bank_lane": add_view.call(Vector2(178.35,-151.77),349.,0.)
		# 주차장 쪽은 반사경과 담 모서리로 추정한 별도 촬영 위치. 보행 시점도 함께 본다.
		"N148_225_0": add_view.call(Vector2(181.28,-150.24),191.,0.,25.82)
		"N148_270_0": add_view.call(Vector2(181.28,-150.24),236.,0.,25.82)
		"N149_225_0": add_view.call(Vector2(179.72,-149.67),181.,0.,26.12)
		"school_rim_walk": add_view.call(Vector2(180.3,-151.2),185.,0.,25.83)
		# N148은 양 문주와 교사 모서리를 기준으로 방위를 추정했다.
		"N148_090_0": add_view.call(Vector2(183.2,-151.4),0.,0.)
		"N149_090_0": add_view.call(Vector2(180.3,-151.2),90.,0.)
		# 2014년 N152. 색인에서는 돌담을 향하므로 과자점·학교 담·반사경을 기준으로 추정.
		"N152_000_0","N152_045_0","N152_090_0","N152_135_0","N152_180_0","N152_225_0","N152_270_0","N152_315_0":
			add_view.call(Vector2(206.79,-153.35),float(key.get_slice("_",1)),0.,20.52)
		# N143은 반사경이 두 담 사이에 보이도록 굽이 안쪽에서 촬영.
		"N143_000_0","N143_045_0","N143_090_0","N143_135_0","N143_180_0","N143_225_0","N143_270_0","N143_315_0":
			add_view.call(Vector2(213.1,-154.1),float(key.get_slice("_",1)),0.,19.31)
		"N144_000_0","N144_045_0","N144_090_0","N144_135_0","N144_180_0","N144_225_0","N144_270_0","N144_315_0":
			add_view.call(Vector2(204.3,-153.),float(key.get_slice("_",1)),0.,21.05)
		# N145 가로등과 교문 반사경으로 촬영 위치 추정.
		"N145_000_0","N145_045_0","N145_090_0","N145_135_0","N145_180_0","N145_225_0","N145_270_0","N145_315_0":
			add_view.call(Vector2(187.25,-152.76),float(key.get_slice("_",1)),0.,24.21)
		# 2014년 N150. 색인보다 서쪽에서 양 문주·반사경·파란 방수포가 함께 맞는다.
		"N150_000_0","N150_045_0","N150_090_0","N150_135_0","N150_180_0","N150_225_0","N150_270_0","N150_315_0":
			add_view.call(Vector2(185.09,-153.49),float(key.get_slice("_",1)),0.,24.49)
		# N151은 교문과 반사경이 보이는 비탈에서 돌담과 난간까지 거리로 추정.
		"N151_000_0","N151_045_0","N151_090_0","N151_135_0","N151_180_0","N151_225_0","N151_270_0","N151_315_0":
			add_view.call(Vector2(189.7,-152.98),float(key.get_slice("_",1)),0.,23.57)
		# N155 색인은 윗길에 걸려 반사경·처마와 측구가 함께 보이는 아래 비탈에서 추정.
		"N155_000_0","N155_045_0","N155_090_0","N155_135_0","N155_180_0","N155_225_0","N155_270_0","N155_315_0":
			add_view.call(Vector2(216.05,-148.62),float(key.get_slice("_",1)),0.,18.82)
		# 학교 아래 석축과 맞은편 집 사이에서 측구와 굽이를 기준으로 추정.
		"N159_000_0","N159_045_0","N159_090_0","N159_135_0","N159_180_0","N159_225_0","N159_270_0","N159_315_0":
			add_view.call(Vector2(218.08,-142.45),float(key.get_slice("_",1)),0.,17.82)
		# N163 색인은 위 계단에 걸려 있어 석축이 꺾이고 삼거리가 열리는 곳에서 추정.
		"N163_000_0","N163_045_0","N163_090_0","N163_135_0","N163_180_0","N163_225_0","N163_270_0","N163_315_0":
			add_view.call(Vector2(220.36,-136.84),float(key.get_slice("_",1)),0.,15.67)
		# N169의 옹벽·반사경·갈림길은 위쪽 계단보다 아래 삼거리에서 일치한다.
		"N169_000_0","N169_045_0","N169_090_0","N169_135_0","N169_180_0","N169_225_0","N169_270_0","N169_315_0":
			add_view.call(Vector2(221.62,-134.11),float(key.get_slice("_",1)),0.,15.02)
		# N180은 N169와 같은 반사경과 수거대가 보이는 2025년 시점으로 추정.
		"N180_000_0","N180_045_0","N180_090_0","N180_135_0","N180_180_0","N180_225_0","N180_270_0","N180_315_0":
			add_view.call(Vector2(221.14,-134.64),float(key.get_slice("_",1)),0.,15.21)
		# 전망길 갈림과 윗집 층계 방향으로 추정. 같은 자리의 V07은 색인 화각 40도로 별도 촬영한다.
		# N142는 사용자 촬영이라 사진 0도가 북쪽이 아니다. 집 모서리 방위로 자리와 -77도를 함께 풀었다.
		"N142_000_0","N142_045_0","N142_090_0","N142_135_0","N142_180_0","N142_225_0","N142_270_0","N142_315_0":
			add_view.call(Vector2(150.95,-154.25),fposmod(float(key.get_slice("_",1))-77.,360.),0.,37.45)
		"N171_000_0": add_view.call(Vector2(127.73,-136.24),337.,0.)
		"N167_045_0": add_view.call(Vector2(123.67,-137.29),349.,0.)
		"N178_000_0": add_view.call(Vector2(124.9,-132.7),12.,0.)
		"N114_135_0": add_view.call(Vector2(98.9,-169.7),267.,0.)
		"V07_000_0": add_view.call(Vector2(98.9,-169.7),132.,0.)
		"N112_135_0": add_view.call(Vector2(109.4,-172.3),254.,0.)
		"N185_000_0": add_view.call(Vector2(83.67,-125.74),24.,0.)
		"N185_180_0": add_view.call(Vector2(83.67,-125.74),204.,0.)
		"N191_315_-25": add_view.call(Vector2(77.79,-119.94),34.,-25.)
		"N191_000_0": add_view.call(Vector2(77.79,-119.94),79.,0.)
		"N191_090_-25": add_view.call(Vector2(77.79,-119.94),169.,-25.)
		"N191_180_0": add_view.call(Vector2(77.79,-119.94),259.,0.)
		"N191_270_0": add_view.call(Vector2(77.79,-119.94),349.,0.)
		"N197_000_0": add_view.call(Vector2(77.06,-117.57),19.,0.)
		"N197_180_0": add_view.call(Vector2(77.06,-117.57),199.,0.)
		"N197_180_-25": add_view.call(Vector2(77.06,-117.57),199.,-25.)
		"N281_315_-25": add_view.call(Vector2(66.12,-79.94),103.,-25.,33.36)
		"N281_135_0": add_view.call(Vector2(66.12,-79.94),283.,0.,33.36)
		"N276_090_0": add_view.call(Vector2(64.38,-81.16),315.,0.,33.42)
		"N276_135_-25": add_view.call(Vector2(64.38,-81.16),360.,-25.,33.42)
		"N294_270_0": add_view.call(Vector2(88.52,-71.06),283.,0.)
		"N294_270_-25": add_view.call(Vector2(88.52,-71.06),283.,-25.)
		"N294_090_0": add_view.call(Vector2(88.52,-71.06),103.,0.)
		"N299_270_0": add_view.call(Vector2(80.5,-70.41),19.,0.)
		"N299_090_0": add_view.call(Vector2(80.5,-70.41),199.,0.)
		"N299_000_0": add_view.call(Vector2(80.5,-70.41),109.,0.)
		"N299_180_0": add_view.call(Vector2(80.5,-70.41),289.,0.)
		# 골판 너머 회벽집 양 끝과 창틀을 기준으로 방향을 보정했다.
		"N300_000_0","N300_045_0","N300_090_0","N300_135_0","N300_180_0","N300_225_0","N300_270_0","N300_315_0":
			add_view.call(Vector2(82.44,-70.13),fposmod(float(key.get_slice("_",1))+120.,360.),0.)
		# 붉은 집 모서리와 석축 양 끝을 대조했다. 기존 보정값을 유지한다.
		"N287_000_0","N287_045_0","N287_090_0","N287_135_0","N287_180_0","N287_225_0","N287_270_0","N287_315_0","N287_270_-25":
			add_view.call(Vector2(89.22,-71.12),fposmod(float(key.get_slice("_",1))-28.,360.),float(key.get_slice("_",2)))
		"F6_270_0": add_view.call(Vector2(93.55,-72.09),246.,0.,31.20)
		"F6_315_-25": add_view.call(Vector2(93.55,-72.09),291.,-25.,31.20)
		"F6_315_0": add_view.call(Vector2(93.55,-72.09),291.,0.,31.20)
		"F6_000_-25": add_view.call(Vector2(93.55,-72.09),336.,-25.,31.20)
		"F6_135_0": add_view.call(Vector2(93.55,-72.09),111.,0.,31.20)
		"F6_135_-25": add_view.call(Vector2(93.55,-72.09),111.,-25.,31.20)
		"F6_090_0": add_view.call(Vector2(93.55,-72.09),66.,0.,31.20)
		"F6_180_0": add_view.call(Vector2(93.55,-72.09),156.,0.,31.20)
		"inside": add_view.call(Vector2(96.82,-72.16),82.,-16.)
		"back": add_view.call(Vector2(100.12,-72.47),270.,-12.)
		_: return false
	return true
