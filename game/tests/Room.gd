extends SceneTree
## 실내의 눈높이 그림을 찍는다. 창이나 가상 화면이 필요하다.
## --room kiriya, --out 폴더, --airs 0,2, --only door,board, --near(먼 물건을 지우고 찍기), --alone(마을 없이 방만)
const Alley := preload("res://world/Alley.gd")
const Town := preload("res://world/Town.gd")
# 서는 자리와 보는 곳(방 좌표 m). 높이는 눈높이
const VIEWS := {
	science={
		door=[Vector3(1.0,1.56,6.35),Vector3(5.6,1.15,.0)],
		board=[Vector3(1.5,1.56,3.6),Vector3(11.,1.35,3.0)],
		club=[Vector3(2.35,1.5,2.6),Vector3(.2,1.15,1.1)],
		window=[Vector3(2.5,1.5,1.35),Vector3(2.2,1.35,-4.)],
		back=[Vector3(10.4,1.70,2.6),Vector3(.0,1.0,3.4)],
		hall=[Vector3(-.2,1.56,7.95),Vector3(9.,1.25,7.7)],
		dark=[Vector3(12.1,1.56,4.55),Vector3(14.3,1.15,1.2)],
		bench=[Vector3(4.6,1.35,3.4),Vector3(3.0,.85,4.7)],
		stones=[Vector3(1.35,1.45,3.7),Vector3(.2,1.15,3.3)],
		chalk=[Vector3(9.6,1.45,2.3),Vector3(11.1,1.1,2.9)],
		books=[Vector3(5.3,1.25,1.5),Vector3(5.2,.35,.2)],
		photos=[Vector3(1.25,1.5,1.5),Vector3(.0,1.5,1.5)],
		scope=[Vector3(6.55,1.25,2.75),Vector3(6.6,.9,1.8)],
		lens=[Vector3(6.25,1.22,2.2),Vector3(6.6,.90,1.85)],
		page=[Vector3(3.6,1.35,3.95),Vector3(3.3,.84,4.7)],
		film=[Vector3(12.6,1.6,3.2),Vector3(13.6,1.35,4.3)],
		sink=[Vector3(5.2,1.45,7.5),Vector3(6.6,.75,8.9)],
		notice=[Vector3(12.8,1.5,8.3),Vector3(13.4,1.5,6.9)],
		trays=[Vector3(13.3,1.5,3.0),Vector3(14.6,.85,2.3)],
		prints=[Vector3(13.0,1.6,3.4),Vector3(13.7,1.85,1.5)],
		rack=[Vector3(12.7,1.5,3.4),Vector3(14.3,.95,5.3)],
	},
	stairs={
		shoes=[Vector3(-6.75,1.0,2.2),Vector3(-7.9,.65,2.1)],
		board=[Vector3(-6.2,1.56,7.4),Vector3(-7.85,1.45,7.5)],
		door=[Vector3(-5.05,1.44,.7),Vector3(-4.2,.9,8.)],
		out=[Vector3(-4.4,1.56,7.6),Vector3(-5.9,.7,.0)],
		first=[Vector3(-3.0,1.56,8.2),Vector3(-1.2,1.3,2.)],
		landing=[Vector3(-2.7,6.40,.9),Vector3(-.9,7.2,5.)],
		second=[Vector3(-2.2,4.60,6.4),Vector3(-7.,3.9,1.2)],
		third=[Vector3(-2.4,8.20,7.4),Vector3(-6.6,7.4,1.2)],
		down=[Vector3(-1.3,11.80,5.2),Vector3(-2.4,8.8,1.)],
		fourth=[Vector3(-6.6,11.80,5.4),Vector3(-1.2,11.3,7.8)],
		library=[Vector3(-4.0,4.60,6.6),Vector3(-7.85,4.0,3.4)],
		cart=[Vector3(-3.6,4.60,7.4),Vector3(-.2,3.6,5.2)],
		specimens=[Vector3(-4.0,8.20,6.4),Vector3(-7.85,7.5,3.4)],
		model=[Vector3(-2.0,8.20,6.6),Vector3(-.3,7.3,5.4)],
		paintings=[Vector3(-4.2,11.80,6.8),Vector3(-7.85,11.5,3.4)],
		easel=[Vector3(-3.4,11.80,7.2),Vector3(-.4,11.0,5.6)],
		pair=[Vector3(-7.0,.95,2.6),Vector3(-7.7,.55,2.2)],
		nosing=[Vector3(-1.0,1.50,4.9),Vector3(-1.0,.55,3.2)],
		rail=[Vector3(-2.6,2.75,.75),Vector3(-1.75,2.2,1.9)],
		basin=[Vector3(-5.0,4.65,1.5),Vector3(-5.8,3.75,.2)],
		corner=[Vector3(-2.7,4.55,5.7),Vector3(-3.6,3.75,4.3)],
		jamb=[Vector3(-2.2,4.55,7.0),Vector3(-.87,3.8,7.0)],
		mat=[Vector3(-5.0,1.4,3.6),Vector3(-6.2,-.1,1.0)],
		atom=[Vector3(-1.05,7.75,5.75),Vector3(-.3,7.42,5.5)],
	},
	kiriya={
		front=[Vector3(4.0,1.56,.75),Vector3(2.9,1.15,4.6)],
		owner=[Vector3(3.95,1.5,3.9),Vector3(1.4,1.25,1.7)],
		counter=[Vector3(3.75,1.5,2.5),Vector3(2.55,.95,2.75)],
		nook=[Vector3(3.6,1.5,2.0),Vector3(5.9,1.05,3.9)],
		through=[Vector3(4.2,1.56,4.6),Vector3(3.6,1.4,.0)],
		store=[Vector3(4.6,1.56,8.9),Vector3(3.0,1.15,6.0)],
		back=[Vector3(4.2,1.56,6.1),Vector3(3.6,1.1,9.4)],
		till=[Vector3(3.35,1.5,1.55),Vector3(2.7,1.15,1.95)],
		sacks=[Vector3(3.5,1.56,7.2),Vector3(5.0,.95,8.0)],
		weave=[Vector3(4.35,1.15,7.55),Vector3(5.0,.42,7.75)],
		bean=[Vector3(2.35,1.0,7.0),Vector3(1.81,.28,6.24)],
		bar=[Vector3(3.25,1.42,2.55),Vector3(2.6,.97,2.75)],
		case=[Vector3(3.75,1.15,3.1),Vector3(2.9,.70,2.5)],
		window=[Vector3(2.9,1.55,3.3),Vector3(1.6,1.4,1.0)],
		glass=[Vector3(3.2,1.55,2.2),Vector3(2.7,1.4,.1)],
		lane=[Vector3(3.9,1.56,.6),Vector3(3.6,.3,3.2)],
		aprons=[Vector3(4.25,1.45,7.75),Vector3(5.1,1.15,7.95)],
		foot=[Vector3(3.6,1.0,7.0),Vector3(4.9,.15,6.2)],
		roaster=[Vector3(3.85,1.35,6.95),Vector3(3.05,.75,6.42)],
		straps=[Vector3(4.75,1.56,3.5),Vector3(5.25,1.45,2.3)],
		beam=[Vector3(3.75,1.38,4.6),Vector3(2.35,1.08,1.6)],
		cup=[Vector3(3.35,1.28,4.15),Vector3(2.86,1.10,3.55)],
	},
	boiler={
		top=[Vector3(1.75,4.40,.25),Vector3(1.5,1.6,4.6)],
		fire=[Vector3(2.35,1.56,1.7),Vector3(1.0,1.15,4.4)],
		wood=[Vector3(2.7,1.56,3.6),Vector3(.5,1.0,1.4)],
		steps=[Vector3(1.5,1.56,3.4),Vector3(3.4,1.5,.8)],
		bath=[Vector3(1.6,1.56,1.2),Vector3(3.3,1.4,5.2)],
		mouth=[Vector3(1.75,1.35,2.75),Vector3(1.0,.65,3.95)],
		logs=[Vector3(1.75,1.35,2.2),Vector3(.7,.55,2.2)],
		seat=[Vector3(1.7,1.45,3.6),Vector3(3.3,1.0,4.2)],
		pump=[Vector3(1.75,1.45,3.5),Vector3(2.4,.45,5.0)],
		boots=[Vector3(1.7,1.4,1.6),Vector3(1.7,.35,.1)],
		tubs=[Vector3(1.3,1.35,1.2),Vector3(.1,.75,.55)],
		valves=[Vector3(1.0,1.5,1.2),Vector3(.0,1.35,1.75)],
		over=[Vector3(2.0,1.56,1.4),Vector3(.7,2.9,2.8)],
		tread=[Vector3(3.3,4.0,1.6),Vector3(3.3,1.2,3.6)],
	},
	backstairs={
		top=[Vector3(.62,10.51,18.6),Vector3(.7,6.6,11.)],
		middle=[Vector3(.60,7.47,12.4),Vector3(.72,3.6,5.)],
		moss=[Vector3(.98,1.56,1.62),Vector3(.0,1.12,.80)],
		foot=[Vector3(.62,1.56,.55),Vector3(.68,4.6,8.)],
		rest=[Vector3(.62,4.60,7.2),Vector3(.75,2.2,1.0)],
		end=[Vector3(.70,1.95,2.4),Vector3(.62,1.0,.0)],
		back=[Vector3(.75,10.0,17.2),Vector3(.68,9.9,19.5)],
		stone=[Vector3(.45,6.0,9.6),Vector3(1.4,5.3,10.4)],
		side=[Vector3(.95,6.4,10.6),Vector3(.0,5.9,9.6)],
		tread=[Vector3(.60,4.4,6.6),Vector3(.62,3.3,7.6)],
		sky=[Vector3(.62,6.1,9.8),Vector3(.7,8.6,8.4)],
	},
	akiya={
		porch=[Vector3(1.8,1.96,.45),Vector3(1.7,1.35,4.6)],
		along=[Vector3(.45,1.96,.55),Vector3(6.,1.1,.5)],
		room=[Vector3(3.2,2.0,1.4),Vector3(.8,1.0,4.6)],
		leak=[Vector3(1.4,2.0,1.9),Vector3(3.0,.7,3.7)],
		ceiling=[Vector3(1.9,1.9,2.4),Vector3(3.0,2.9,3.6)],
		six=[Vector3(3.5,2.0,2.7),Vector3(5.8,1.0,2.5)],
		tansu=[Vector3(4.9,1.95,2.6),Vector3(4.6,1.1,4.5)],
		machine=[Vector3(1.6,1.75,2.3),Vector3(.3,1.05,1.5)],
		look=[Vector3(1.9,2.0,3.7),Vector3(1.8,1.1,.0)],
		paper=[Vector3(1.8,1.75,1.7),Vector3(.7,1.35,.95)],
		marks=[Vector3(1.7,1.8,3.6),Vector3(1.81,1.62,4.5)],
		doma=[Vector3(6.9,1.8,2.7),Vector3(9.2,.8,3.6)],
		sink=[Vector3(8.0,1.56,3.2),Vector3(8.7,.9,5.3)],
		tools=[Vector3(9.0,1.56,3.6),Vector3(7.0,.6,.9)],
		sprouts=[Vector3(8.5,1.45,3.4),Vector3(8.45,.15,2.35)],
	},
	gym={
		door=[Vector3(-1.89,1.41,8.7),Vector3(-1.6,.9,12.6)],
		lost=[Vector3(-2.3,1.41,10.3),Vector3(-.3,.8,10.0)],
		into=[Vector3(-.6,1.56,12.),Vector3(14.,2.2,8.)],
		hall=[Vector3(1.2,1.56,15.6),Vector3(20.,3.2,5.)],
		windows=[Vector3(12.6,1.56,12.4),Vector3(10.,4.8,.0)],
		east=[Vector3(8.,1.56,9.1),Vector3(25.3,3.6,9.1)],
		west=[Vector3(20.,1.56,6.),Vector3(.0,2.6,11.)],
		store=[Vector3(.6,1.56,14.7),Vector3(-3.0,.7,16.4)],
		tables=[Vector3(11.,1.56,13.4),Vector3(15.6,.8,17.2)],
		gear=[Vector3(-1.1,1.56,16.6),Vector3(-3.3,1.45,14.6)],
		shelf=[Vector3(-1.0,1.56,15.0),Vector3(-3.4,1.6,16.8)],
		floor=[Vector3(9.0,1.56,11.5),Vector3(12.6,.0,8.6)],
		rim=[Vector3(3.6,1.56,9.1),Vector3(.6,3.2,9.1)],
		pad=[Vector3(6.2,1.45,2.3),Vector3(4.6,.9,.1)],
		wall=[Vector3(9.5,1.5,2.4),Vector3(11.5,1.2,.0)],
		chairs=[Vector3(16.6,1.5,14.6),Vector3(18.4,.6,16.8)],
		cover=[Vector3(22.6,1.5,2.6),Vector3(24.0,.7,1.0)],
		stack=[Vector3(3.2,1.45,2.5),Vector3(2.1,.55,1.0)],
		vault=[Vector3(-1.5,1.45,15.3),Vector3(-2.8,.7,14.7)],
	},
}

func _initialize() -> void:
	call_deferred("run")

func option(flag: String,fallback: String) -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(flag)
	return args[i+1] if i>=0 and i+1<args.size() else fallback

func run() -> void:
	var out := option("--out","/tmp/room")
	var which := option("--room","science")
	var only := option("--only","")
	DirAccess.make_dir_recursive_absolute(out)
	var args := OS.get_cmdline_user_args()
	var room: HareRoom
	var town: Node3D
	if "--alone" in args:
		# 방만 놓고 본다. 창밖은 하늘뿐이라 몇 초면 끝난다.
		# 하늘(Sky.gd)이 마을에서 읽는 값만 빈 채로 더한다.
		var bare := GDScript.new()
		bare.source_code = 'extends "res://world/Alley.gd"\nvar preview := true\nvar fresh_look: Node3D\nvar sunbeams: Node3D\n'
		bare.reload()
		town = bare.new()
		root.add_child(town)
		var env: Environment = town.camera.environment
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
		env.adjustment_contrast = 1.07
		env.adjustment_saturation = 1.03
		town.camera.cull_mask &= ~HareCover.SCREEN
		room = HareRoom.new()
		room.transform = HareRooms.frame(which)
		town.add_child(room)
		room.build(which)
		if room.facts.get("closed",false):
			town.camera.cull_mask = HareRoom.INSIDE
	else:
		town = Town.new()
		root.add_child(town)
		town.preview = true
		town.set_physics_process(false)
		if "--near" in args:
			# 클라우드에서는 보이지 않을 먼 물건을 지우고, 움직이는 것도 세운다. --old-look 이면 새 마감 없이 빨리, --finish 를 더하면 남은 것에만 마감을 입힌다.
			town.process_mode = Node.PROCESS_MODE_DISABLED
			trim(town,AABB(HareRooms.frame(which).origin,Vector3.ZERO).grow(float(option("--near","70"))))
		if not town.fresh_look and "--finish" in args:
			town.toggle_look()
			town.fresh_look.process_mode = Node.PROCESS_MODE_ALWAYS
		town.rooms.load_room(which)
		room = town.rooms.room
	print("[room] 준비 ",Time.get_ticks_msec())
	for air: String in option("--airs","0").split(","):
		town.set_air(int(air))
		room.set_air(int(air))
		for key: String in VIEWS[which]:
			if only!="" and key not in only.split(","):
				continue
			var frame: Transform3D = room.transform
			town.camera.fov = 75.
			town.camera.position = frame*VIEWS[which][key][0]
			town.camera.look_at(frame*VIEWS[which][key][1])
			room.look_from(town.camera.position)
			# 따라다니는 반사 상자가 이 자리를 다 찍을 때까지 기다린다.
			root.scaling_3d_scale = .25
			for k in 20 if "--finish" in args else 2:
				await RenderingServer.frame_post_draw
			root.scaling_3d_scale = 1.
			for k in 1:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s_%s.png" % [key,air]))
			print("[room] ",key," ",air," ",Time.get_ticks_msec())
	# 소프트웨어 렌더러에서는 정리하다 멈출 때가 있다.
	OS.kill(OS.get_process_id())

func trim(town: Node3D,keep: AABB) -> void:
	# 한 번도 그리기 전에 바로 비워야 메모리가 모자라지 않는다.
	for node in town.find_children("*","GeometryInstance3D",true,false):
		if is_instance_valid(node) and node.get_parent()!=town.camera and not keep.intersects(node.global_transform*node.get_aabb()):
			node.free()
