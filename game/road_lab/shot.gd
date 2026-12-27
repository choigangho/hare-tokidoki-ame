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
	if "--site" in OS.get_cmdline_user_args():
		views = [["long",Vector3(176.38,29.36,-184.66),Vector3(171.05,31.40,-189.20)],
				["short",Vector3(176.55,29.35,-182.68),Vector3(172.7,29.97,-182.65)],
				["roof",Vector3(144.65,39.47,-154.70),Vector3(144.25,38.44,-160.80)],
				["down",Vector3(167.94,35.12,-191.60),Vector3(173.6,29.90,-187.0)]]
	if "--match" in OS.get_cmdline_user_args():
		lab.eye.fov = 90
		for pose in [["rail-s-turn",71.92,1.17,23.83,188.0],
				["rail-n-turn",57.30,1.17,-3.43,296.0],
				["rail-mid-turn",65.92,1.17,12.65,288.0],
				["rail-s",73.36,1.17,26.51,242.5],
				["rail-n",55.84,1.17,-6.15,243.1],
				["rail-mid",64.73,1.17,10.43,242.4],
				["rail-top",54.73,4.66,15.66,154.0],
				["annex-down",179.04,40.13,-230.95,51.0],
				["annex-up",187.30,39.12,-237.70,224.0],
				["annex-end",183.13,39.52,-231.79,29.0],
				["N065",82.72,76.16,-195.59,268.0],
				["N065-side",82.72,76.16,-195.59,43.0],
				["N065-down",82.72,76.16,-195.59,88.0],
				["N084",89.01,71.91,-184.48,352.0],
				["N084-down",89.01,71.91,-184.48,172.0],
				["vine-bend",88.46,68.65,-175.41,1.0],
				["N048-up",46.10,85.87,-222.20,26.0],
				["N048-down",46.10,85.87,-222.20,206.0],
				["N048-sea",46.10,85.87,-222.20,116.0],
				["N045",49.80,87.54,-225.16,63.0],
				["N043",54.48,89.96,-227.32,82.0],
				["bamboo-west",36.21,82.04,-220.22,90.0],
				["N013",217.65,36.25,-261.55,341.0],
				["N013-lane",217.65,36.25,-261.55,71.0],
				["N027",212.42,36.39,-257.79,57.0],
				["N027-west",212.42,36.39,-257.79,192.0],
				["ridge-to-pass",232.51,36.27,-266.75,119.0],
				["pass-to-ridge",241.64,34.88,-259.4,285.0],
				["F345",171.1,4.27,44.8,90.0],
				["F355",177.6,4.15,53.3,0.0],
				["N363",-11.0,4.66,-20.8,0.0],
				["N375",-16.1,4.62,-17.35,45.0],
				["F345-turn",171.1,4.27,44.8,128.0],
				["school-south",175.511,29.601,-184.041,173.215],
				["west-double",-9.4,53.38,-175.68,228.0],
				["ridge-double",16.54,67.68,-197.31,125.0],
				["gate-double",241.51,24.44,-190.09,342.0],
				["N172",231.8,13.59,-128.1,270.0],
				["N180",221.14,15.21,-134.64,251.0],
				["N179",241.0,13.22,-131.7,270.0],
				["N189",241.4,13.02,-125.4,315.0],
				["N143",213.1,19.31,-154.1,135.0],
				["N144",204.3,21.05,-153.0,90.0],
				["F095",452.55,21.88,-272.9,347.0],
				["F103",453.02,21.59,-269.50,348.0],
				["F119",460.18,16.49,-244.23,344.0],
				["F086",450.3,24.24,-279.4,165.0],
				["fold-school",214.09,18.88,-152.25,309.0],
				["fold-bend",264.88,26.86,-211.77,142.0],
				["fold-hill",308.62,49.46,-323.20,142.0],
				["fold-east",451.0,23.78,-276.85,349.0],
				["curve-pass",268.3,39.51,-262.06,95.0],
				["curve-school",319.4,18.15,-172.9,341.0],
				["curve-rail",199.2,17.83,-109.3,54.0],
				["N216",180.423,20.27,-104.953,275.0],
				["N216east",180.423,20.27,-104.953,50.0],
				["N036",305.47,24.81,-245.84,348.0],
				["N204",202.77,16.5,-112.39,331.0],
				["back-bend",300.18,28.24,-256.89,332.0],
				["back-top",296.41,32.94,-263.2,144.0],
				["N202",197.65,17.97,-109.51,277.0],
				["N200",198.12,17.85,-109.21,87.0],
				["N203",202.47,16.55,-112.13,247.0],
				["N206",203.55,16.09,-111.39,171.0],
				["N224",205.21,14.41,-105.94,349.0],
				["N225",204.84,14.81,-107.53,169.0],
				["N240",133.49,28.18,-100.26,45.0],
				["N214",184.0,19.78,-106.54,52.0],
				["N201",200.52,17.62,-109.69,48.0],
				["N105",318.74,18.89,-175.24,341.0],
				["N109",319.25,18.42,-173.6,165.0],
				["N012",282.99,37.97,-267.66,353.0],
				["N017",245.7,35.25,-260.05,82.0],
				["N185",83.67,48.76,-125.74,24.0],
				["N191",77.79,46.04,-119.94,34.0],
				["N246",206.966,12.15,-98.51,357.0],
				["N114",98.05,65.45,-169.05,262.0],
				["N112",109.4,61.85,-173.56,269.0],
				["N276",64.38,33.05,-81.16,1.5],
				["N281",67.366,33.041,-79.377,326.118],
				["N142",150.95,37.45,-154.25,283.0],
				["N098",175.511,29.601,-184.041,308.215],
				["N067",168.22,35.55,-192.85,149.5]]:
			lab.eye.position = Vector3(pose[1],pose[2],pose[3])
			lab.eye.rotation = Vector3(deg_to_rad(-38 if pose[0].ends_with("-turn") else (0 if pose[0].begins_with("F") else -25)),-deg_to_rad(pose[4]),0)
			for i in 4:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(folder.path_join(pose[0]+".png"))
		quit()
		return
	if "--site" in OS.get_cmdline_user_args() or OS.get_cmdline_user_args().has("--hill") or "--shade" in OS.get_cmdline_user_args() or "--bend" in OS.get_cmdline_user_args():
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
