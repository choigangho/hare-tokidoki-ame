extends SceneTree
const Lab = preload("res://road_lab/roads.gd")
var lab := Lab.new()

func _initialize() -> void:
	lab.testing = true
	root.add_child.call_deferred(lab)
	run.call_deferred()

func run() -> void:
	var folder := OS.get_cmdline_user_args()[-1]
	await physics_frame
	await physics_frame
	var views := [["fork",Vector3(13.25,22.02,-78.58),Vector3(19.5,22.5,-84.2)],
				["branch",Vector3(16.18,22.64,-82.33),Vector3(22.7,23.55,-82.16)]]
	if "--bend" in OS.get_cmdline_user_args():
		views = [["foot",Vector3(151.05,37.47,-154.33),Vector3(146.25,37.80,-154.46)],
				["top",Vector3(145.65,39.48,-154.44),Vector3(149.40,36.88,-154.37)]]
	if "--hill" in OS.get_cmdline_user_args():
		views = [["gate",Vector3(307.15,24.08,-224.67),Vector3(305.1,23.96,-231)],
				["pass",Vector3(241.4,34.88,-259.35),Vector3(248,35.4,-260.6)],
				["fork",Vector3(78.4,46.38,-122.35),Vector3(82,46.8,-125.4)],
				["ridge",Vector3(98,65.49,-169.5),Vector3(104,62.8,-172.2)]]
	if OS.get_cmdline_user_args().has("--hill") or "--shade" in OS.get_cmdline_user_args() or "--bend" in OS.get_cmdline_user_args():
		for view in views:
			lab.eye.position = view[1]
			lab.eye.look_at(view[2])
			for i in 4:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(folder.path_join(view[0]+".png"))
		quit()
		return
	for cfg in [["tile-s",.02],["upper-lane",.15],["LN066",.08],["osm_307662526.0",.82],["R38",.2],["R44e",.2],["LN119",.5],["N142",.1],["BathLane",.15],["R39",.2],["school-pass",.25],["LN094",.05],["osm_307662547.0",.3],["osm_465927337.0:0",.12],["osm_679798425.0",.2],["osm_1033108545.0:11",.3]]:
		for e in lab.edges:
			if e.id != cfg[0]:
				continue
			var rows: Array = e.rows
			var k := int(cfg[1]*rows.size())
			lab.foot = lab.point(rows[k])
			lab.eye.position = lab.foot+Vector3.UP*1.57
			lab.face(lab.point(rows[mini(k+6,rows.size()-1)]))
			lab.eye.rotation = Vector3(-.25,lab.yaw,0)
			Input.action_press("ui_up")
			for tick in 12:
				lab.walk(1.0/60)
			Input.action_release("ui_up")
			lab.eye.position = lab.foot+Vector3.UP*1.57
			for i in 4:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(folder.path_join(str(cfg[0])+".png"))
	quit()
