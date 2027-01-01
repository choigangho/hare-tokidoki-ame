extends SceneTree
# 한적한 자리를 걸으며 찍거나 잰다(맥에서 창 없이. 켜는 법은 game/pixel/README.md).
#   -- --quiet … --tour=폴더       길을 자판으로 걸으며 장마다 png(--fixed-fps 30 과 함께)
#   -- --quiet … --still=폴더      느린 걸음과 고개 돌리기를 90장씩(자글거림 견주기)
#   -- --quiet … --fps             정한 자리마다 3초씩 장 시간을 잰다(--fixed-fps 없이)
#   -- --quiet … --looks=폴더      LOOKS 의 자리를 한 장씩
# 점: x, z, 멈춰 볼 곳(x, 높이, z)과 초. 집 마당 → 길 → 목욕탕 마루 → 두부 가게
const PATH := [[-86.94,-74.31],[-88.2,-74.05],[-89.4,-73.7],[-90.7,-73.2],[-90.4,-71.9],[-86.,-71.8],[-82.,-71.6],[-78.,-71.4],[-74.3,-71.],[-72.3,-70.2],[-72.3,-68.6],[-72.3,-67.2],[-72.3,-66.1,[-72.2,16.9,-63.],2.],[-72.3,-67.3],[-72.2,-69.2],[-70.5,-70.4],[-67.4,-69.9],[-65.2,-69.7,[-64.6,16.6,-66.6],2.5],[-62.4,-69.2]]
const STILLS := {"bank":[[6.,-55.5],[4.6,-55.7],0.],"banktop":[[-4.,-64.],[-2.6,-63.6],0.],"camphor":[[-22.8,-74.1],[-21.4,-74.1],0.],"campback":[[-14.6,-73.3],[-15.9,-73.6],0.],"camproad":[[-16.1,-52.],[-16.6,-53.4],-20.],"white":[[-15.3,-54.5],[-16.1,-55.7],60.],"whitelane":[[-33.5,-70.1],[-32.2,-69.4],0.],"school":[[-54.4,-83.6],[-53.4,-86.0],0.],"gate":[[-57.2,-96.6],[-57.,-98.2],0.],"plot":[[-47.6,-74.7],[-48.9,-74.3],0.],"plotlane":[[-53.4,-69.],[-51.9,-69.3],0.],"dye":[[-108.6,-69.9],[-110.0,-69.75],0.0],"dyeyard":[[-116.76,-69.91],[-117.97,-69.45],0.0],"bend":[[-119.0,-75.1],[-120.4,-75.1],0.0],"radio":[[-96.24,-71.27],[-97.64,-71.12],75.],"print":[[-105.76,-69.68],[-107.15,-69.51],75.],"press":[[-110.3,-64.7],[-109.01,-64.85],0.],"vacant":[[-99.6,-71.35],[-98.2,-71.45],60.],"boat":[[-108.6,-69.9],[-107.2,-70.1],70.],"carpenter":[[-103.6,-74.6],[-104.6,-74.5],0.],"alley":[[-57.6,-61.],[-57.7,-59.7],0.],"steps":[[-58.2,-49.],[-58.4,-47.6],0.],"clinic":[[-58.8,-69.4],[-57.9,-69.],-40.],"wait":[[-54.2,-64.3],[-53.6,-63.8],0.],"corner":[[-60.6,-69.4],[-59.5,-69.2],-55.],"road":[[-88.,-71.8],[-86.4,-71.7],0.],"wall":[[-82.,-71.2],[-80.9,-71.2],55.],"yard":[[-86.94,-74.31],[-88.1,-74.07],-30.],"lobby":[[-72.3,-67.2],[-72.3,-66.1],0.],"bath":[[-74.4,-71.4],[-73.2,-71.2],-60.],"tofu":[[-66.4,-69.9],[-65.4,-69.7],-70.]}
const LOOKS := {"bk_wall":[2,8.3,-55.5,-6,8.1,-60],"bk_tile":[-1,8.3,-55.6,-1.2,8.0,-59],"bk_tree":[19,8.3,-54,12,8.6,-61],"bk_up":[-10,8.6,-50,-1,8.5,-63],"bk_top":[-12,10.1,-63.5,-2,9,-62],"bk_end":[24,8.3,-56,8,8.4,-60],"cm_road":[-15.5,8.9,-54,-19,9.5,-66],"cm_low":[-15.2,8.5,-48.5,-17.3,7.6,-56],"cm_tree":[-23.6,14.6,-74.2,-16,13.5,-75.2],"cm_seat":[-16.2,14.3,-73.6,-18.6,13.2,-74.2],"cm_map":[-21.2,14.5,-74.9,-21.4,14.2,-77],"cm_tap":[-15.6,14.4,-73.6,-14,13.3,-74.7],"cm_up":[-19,14.3,-73.5,-17.5,19,-76],"cm_sign":[-17.2,9.4,-57.4,-15.3,8.9,-59.6],"cm_bank":[-15,9.8,-62,-12.5,9,-69],"wh_front":[-15.96,9.75,-58.75,-22.95,10.95,-54.47],"wh_gate":[-20.18,8.95,-56.26,-21.83,7.95,-57.07],"wh_bowls":[-24.33,11.15,-52.94,-22.11,9.85,-51.69],"wh_tank":[-24.6,11.1,-56.23,-27.2,10.45,-56.09],"wh_poi":[-26.04,11.05,-48.35,-26.91,10.25,-46.89],"wh_lane":[-31,11.3,-68.6,-22,9,-64.5],"sc_turn":[-57.5,17.7,-74.5,-53,17.6,-86],"sc_tile":[-54.2,18.4,-86.4,-58,17.9,-87.6],"sc_hop":[-55.4,19.0,-90.8,-56.5,17.6,-97],"sc_bike":[-53.2,19.9,-98.6,-49.6,18.0,-95.8],"g_bed":[-51.2,17.7,-74.0,-54.2,16.6,-78.6],"sc_lane":[-56.8,18.0,-79.5,-53.5,18.2,-95],"sc_front":[-56.2,18.3,-87.0,-50,18.0,-87.0],"sc_near":[-53.6,18.4,-88.2,-49,17.6,-86.2],"sc_jar":[-52.2,18.3,-85.2,-50.2,17.5,-86.3],"sc_kids":[-54.4,18.3,-84.2,-51.2,17.4,-84.6],"sc_bench":[-54.6,18.3,-90.4,-51.6,17.4,-92.0],"sc_in":[-49.6,18.5,-87.5,-47.9,17.9,-89.3],"sc_down":[-56.6,20.2,-97.5,-53,16.8,-82],"sc_foot":[-57.6,19.9,-95.5,-57,21,-105],"sc_gate":[-57.4,20.6,-100.4,-56.8,21.4,-106],"sc_top":[-57,21.7,-104.4,-54,17.2,-88],"g_lane":[-54.5,16.4,-69.0,-40,14.5,-71.5],"g_wall":[-52.8,16.0,-68.6,-50.2,16.6,-72.0],"g_east":[-38,15.6,-71.5,-50,16.6,-73.5],"g_stair":[-45.9,14.45,-69.6,-46.8,15.6,-75],"g_low":[-45.6,15.9,-74.2,-49.5,16.2,-74.6],"g_mid":[-47.6,16.7,-74.6,-52.4,16.9,-74.2],"g_shed":[-50.6,17.5,-73.9,-52.0,16.9,-77.5],"g_sea":[-50.4,17.3,-75.4,-50.0,16.8,-70],"g_onion":[-51.9,17.4,-74.4,-51.7,16.0,-72.6],"g_peas":[-45.2,15.8,-74.6,-46.2,15.0,-77.4],"d_far":[-101,20.9,-70.6,-113,20.6,-69.0],"d_lane":[-106.5,21.1,-69.9,-116,20.8,-67.5],"d_end":[-110.8,21.4,-69.6,-120,20.6,-66.5],"d_gate":[-114.61,21.8,-70.72,-122.25,21.6,-68.59],"d_yard":[-116.48,20.9,-69.16,-122.26,21.2,-69.76],"d_hall":[-120.64,20.9,-68.14,-123.0,20.0,-67.77],"d_sea":[-119.34,20.9,-71.07,-115.3,20.0,-64.9],"d_up":[-116.18,20.9,-71.2,-120.94,26.5,-70.79],"d_trough":[-118.77,20.9,-69.58,-118.0,19.6,-72.65],"d_road":[-120,24.1,-74.6,-130,25.4,-74.4],"d_back":[-124,25,-74.8,-113,20.5,-69],"p_carve":[-106.96,19.6,-65.4,-105.59,18.5,-64.06],"p_shelf":[-105.33,19.65,-65.3,-102.88,19.2,-65.8],"p_damp":[-105.77,19.7,-66.45,-104.14,18.4,-67.96],"p_west":[-108.05,19.6,-65.27,-111.1,19.1,-63.8],"r_front":[-97.54,20.45,-72.03,-96.95,20.4,-69.48],"r_shop":[-97.03,20.35,-70.23,-96.78,20.0,-67.99],"r_side":[-93.05,20.3,-71.54,-97.22,20.2,-69.25],"r_roof":[-101.5,22.6,-72.0,-96.5,24.4,-68.5],"p_lane":[-106.68,21.0,-69.77,-106.24,19.6,-66.1],"p_rail":[-107.44,21.0,-68.57,-105.69,19.0,-65.76],"p_door":[-110.46,21.3,-70.22,-110.55,20.5,-67.59],"p_in":[-110.3,19.65,-64.7,-105.24,19.0,-66.22],"p_basin":[-108.12,19.7,-66.67,-109.35,18.8,-63.5],"p_pots":[-110.5,21.2,-69.6,-104,21.3,-73.2],"v_gate":[-98.2,20.45,-70.2,-98.3,20.6,-76],"v_yard":[-97.6,21.2,-73.8,-94.6,20.3,-74.6],"v_water":[-95.9,21.1,-73.3,-95.35,19.95,-74.4],"b_lane":[-106.5,20.9,-69.2,-107,21.5,-75],"b_work":[-106.6,22.4,-71.4,-106.6,21.5,-75],"b_side":[-103.2,22.4,-73.6,-108,21.3,-73.6],"b_steps":[-101.36,21.9,-73.4,-103.8,21.2,-75.4],"r_mouth":[-59.6,5.3,-39.5,-60.6,4,-32],"r_in":[-60.5,4.5,-30.8,-59.6,5.4,-38],"r_mid":[-58,11.1,-50.5,-59,7.5,-43],"r_low":[-59,7.8,-43,-60,4,-36],"r_up":[-59,7.8,-43,-58,11,-52],"r_road":[-60,5.0,-34,-59,7,-43],"k_down":[-57.6,14.2,-62.6,-56.6,11.6,-55.],"k_gate":[-58.3,12.2,-54.9,-55.,11.8,-55.],"k_yard":[-55.1,12.1,-54.9,-52.5,11.8,-55.2],"k_up":[-58.,11.2,-50.3,-56.6,12.2,-56.],"m_corner":[-58.6,16.5,-70.,-54.,16.5,-64.5],"m_alley":[-57.5,13.3,-60.2,-55.,14.6,-63.6],"m_east":[-41.,13.6,-71.2,-50.5,15.6,-66.5],"m_wait":[-53.9,16.65,-63.9,-51.6,15.9,-64.4],"m_desk":[-53.2,16.65,-64.8,-54.,15.9,-61.5],"m_lemon":[-58.2,16.3,-67.,-57.6,16.6,-72.],"x_corner":[-58.4,16.25,-70.,-59.4,15.,-64.],"x_down":[-57.3,16.2,-68.9,-57.5,12.4,-61.],"x_up":[-57.4,13.5,-61.2,-58.,15.2,-68.],"x_lemon":[-58.2,16.3,-67.,-59.2,16.,-72.],"x_rest":[-59.3,16.3,-67.4,-60.6,15.4,-64.4],"x_east":[-54.6,16.1,-68.6,-60.,15.9,-67.4],"c_yu":[-74.6,17.3,-59.9,-74.6,16.7,-55.],"c_yu2":[-73.3,17.2,-59.8,-76.6,16.3,-57.6],"c_wear":[-70.2,17.3,-62.7,-70.3,16.6,-57.],"c_wear2":[-75.6,17.2,-62.7,-72.6,16.6,-60.6],"c_fire":[-87.,15.9,-67.2,-86.6,15.1,-63.5],"c_fire2":[-86.9,15.7,-62.6,-86.9,15.1,-66.],"c_desk":[-72.5,17.2,-67.2,-72.5,16.9,-62.],"c_rest":[-70.,17.3,-64.6,-75.6,16.8,-64.],"c_rest2":[-74.6,17.3,-64.6,-68.4,16.8,-65.4],"c_out":[-72.5,17.1,-71.6,-72.5,17.0,-67.9],"c_out2":[-75.6,17.1,-71.2,-76.6,16.8,-67.9],"c_out3":[-69.6,17.,-70.8,-68.2,16.8,-67.9],"c_roof":[-79.8,20.8,-60.,-72.5,18.8,-58.8],"c_east":[-66.2,17.,-69.4,-67.8,16.8,-67.],"b_front":[-73.4,17.,-72.3,-72.3,16.9,-68.],"b_west":[-76.9,17.4,-71.6,-71.5,16.6,-68.2],"b_east":[-68.6,17.1,-71.2,-73.4,16.6,-68.],"b_porch":[-72.3,17.2,-69.3,-72.3,16.6,-63.],"b_desk":[-72.4,17.3,-66.5,-71.8,16.7,-63.],"b_left":[-72.,17.3,-66.,-76.,16.4,-63.6],"b_right":[-73.,17.3,-66.,-68.4,16.5,-63.6],"b_back":[-72.6,17.3,-63.9,-71.8,16.5,-68.],"b_men":[-74.8,17.3,-63.4,-74.6,16.5,-58.],"b_wall":[-86.6,15.9,-68.6,-86.9,15.3,-62.],"yard":[-90.6,19.75,-73.3,-83.,18.8,-75.6],"yard2":[-80.5,19.6,-74.6,-88.,18.7,-74.8],"stair":[-87.,19.05,-71.4,-87.,14.8,-64.5],"stoke":[-87.1,15.9,-66.6,-87.1,15.6,-60.4],"court":[-76.2,17.2,-71.2,-70.,16.6,-68.],"lobby":[-72.3,17.3,-67.6,-72.2,16.8,-63.],"tofu":[-67.2,17.05,-70.4,-63.6,16.5,-67.4],"east":[-65.5,17.,-70.,-57.,16.2,-68.5],"gap":[-68.4,17.1,-70.8,-67.2,16.4,-67.6],"west":[-62.2,16.8,-69.4,-72.,17.,-71.]}
var town: Control
var folder := ""
func key(down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_W
	e.keycode = KEY_W
	e.pressed = down
	Input.parse_input_event(e)

func ask(k: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k): return a.trim_prefix(k)
	return ""

func shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	town.get_viewport().get_texture().get_image().save_png("%s/%s.png"%[folder,title])

func _init() -> void:
	var t0 := Time.get_ticks_msec()
	town = load("res://pixel/Street.tscn").instantiate()
	root.add_child(town)
	await process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	town.below.render_target_update_mode = SubViewport.UPDATE_DISABLED      # 젖은 상점가 바닥은 여기서 안 보인다
	print("켜기 %.1f초"%((Time.get_ticks_msec()-t0)/1000.))
	if ask("--tour="): await tour(ask("--tour="))
	if ask("--still="): await stills(ask("--still="))
	if ask("--looks="): await looks(ask("--looks="))
	if "--fps" in OS.get_cmdline_user_args(): await pace()
	OS.kill(OS.get_process_id())

func settle() -> void:
	for i in 40: await process_frame

func start_(x: float,z: float) -> void: town.eye.position = Vector3(x,town.village.height(Vector3(x,0,z))+1.6,z)

func aim(at: Vector3) -> Vector2:
	var d: Vector3 = at-town.eye.position
	return Vector2(atan2(-d.x,-d.z),atan2(d.y,Vector2(d.x,d.z).length()))

func toward(want: Vector2,much: float) -> void:
	town.turn.x = lerp_angle(town.turn.x,want.x,much)
	town.turn.y = lerpf(town.turn.y,want.y,much)

# 점을 부드러운 곡선으로 이어 1.4 m/s 로 간다. 막힘은 quiet_walk.gd 가 자판으로 살핀다
func tour(out: String) -> void:
	folder = out
	var line := Curve2D.new()
	line.bake_interval = .05
	var stops := []
	for k in PATH.size():
		var p := Vector2(PATH[k][0],PATH[k][1])
		var way := Vector2.ZERO
		if k>0 and k<PATH.size()-1: way = (Vector2(PATH[k+1][0],PATH[k+1][1])-Vector2(PATH[k-1][0],PATH[k-1][1])).limit_length(minf(p.distance_to(Vector2(PATH[k-1][0],PATH[k-1][1])),p.distance_to(Vector2(PATH[k+1][0],PATH[k+1][1])))*2.)/6.
		line.add_point(p,-way,way)
		if PATH[k].size()>2: stops.append([line.get_closest_offset(p) if k<PATH.size()-1 else line.get_baked_length(),PATH[k]])
	start_(PATH[0][0],PATH[0][1])
	town.turn = aim(Vector3(PATH[2][0],town.eye.position.y-.12,PATH[2][1]))
	await settle()
	var n := 0
	var at := 0.
	while at<line.get_baked_length():
		at += 1.4/30.
		var q := line.sample_baked(at)
		var ahead := line.sample_baked(minf(at+1.7,line.get_baked_length()))
		var y: float = town.village.height(Vector3(q.x,0,q.y))
		if not is_finite(y): print("BAD 막힌 자리 ",q)
		else: town.eye.position = Vector3(q.x,lerpf(town.eye.position.y,y+1.6,.22),q.y)
		if ahead.distance_to(q)>.3: toward(aim(Vector3(ahead.x,town.eye.position.y-.12,ahead.y)),.09)
		await shot("t_%04d"%n)
		n += 1
		if stops and at>=stops[0][0]:
			var p: Array = stops.pop_front()[1]
			for i in int(p[3]*30.):
				toward(aim(Vector3(p[2][0],p[2][1],p[2][2])),.07)
				await shot("t_%04d"%n)
				n += 1
	print("장 ",n)

# 느린 걸음 90장, 제자리에서 고개만 30도 90장. 도트 한 점이 png 한 점(640×360)
func stills(out: String) -> void:
	folder = out
	for title: String in STILLS:
		if ask("--spot=") and title not in ask("--spot=").split(","): continue
		var s: Array = STILLS[title]
		start_(s[0][0],s[0][1])
		var way := atan2(-(s[1][0]-s[0][0]),-(s[1][1]-s[0][1]))+deg_to_rad(s[2])
		town.turn = Vector2(way,-.03)
		await settle()
		for i in 90:
			var q := Vector2(s[0][0],s[0][1]).lerp(Vector2(s[1][0],s[1][1]),i/90.)
			start_(q.x,q.y)
			await RenderingServer.frame_post_draw
			town.world.get_texture().get_image().save_png("%s/%s_walk_%03d.png"%[folder,title,i])
		for i in 90:
			town.turn.x = way+deg_to_rad(30.)*i/90.
			await RenderingServer.frame_post_draw
			town.world.get_texture().get_image().save_png("%s/%s_turn_%03d.png"%[folder,title,i])

func looks(out: String) -> void:
	folder = out
	for title: String in LOOKS:
		if ask("--spot=") and title not in ask("--spot=").split(","): continue
		var k: Array = LOOKS[title]
		town.eye.position = Vector3(k[0],k[1],k[2])
		town.turn = aim(Vector3(k[3],k[4],k[5]))
		for i in 25: await process_frame
		await shot(title)

# 켜자마자 길을 빠른 걸음(3 m/s)으로 끝까지 가며 가장 길게 멈칫한 장들을 잰다. 사람 그림을 올리는 순간이 여기서 드러난다
func hitch() -> void:
	var list := []
	var last := Time.get_ticks_usec()
	for k in range(4,PATH.size()):
		var a := Vector2(PATH[k-1][0],PATH[k-1][1])
		var b := Vector2(PATH[k][0],PATH[k][1])
		var went := 0.
		while went<a.distance_to(b):
			var q := a.move_toward(b,went)
			var y: float = town.village.height(Vector3(q.x,0,q.y))
			if is_finite(y): town.eye.position = Vector3(q.x,y+1.6,q.y)
			toward(aim(Vector3(b.x,town.eye.position.y-.12,b.y)),.09)
			await process_frame
			var now := Time.get_ticks_usec()
			list.append((now-last)/1000.)
			if now-last>40000: print("긴 장 %d번째 %.0f ms (%.1f, %.1f)"%[list.size(),(now-last)/1000.,q.x,q.y])
			went += (now-last)*3e-6
			last = now
	list.sort()
	list.reverse()
	print("걷기  긴 장 ",list.slice(0,6).map(func(v: float) -> int: return roundi(v))," ms  40 ms 넘은 장 ",list.filter(func(v: float) -> bool: return v>40.).size()," / ",list.size(),"  그림 %d MB"%(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.))

func pace() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await settle()      # 켠 뒤의 첫 장과 화면 방식을 바꾼 장은 걷기와 상관없다
	await hitch()
	for title: String in STILLS:
		var s: Array = STILLS[title]
		start_(s[0][0],s[0][1])
		town.turn = Vector2(atan2(-(s[1][0]-s[0][0]),-(s[1][1]-s[0][1])),0.)
		await settle()
		var list := []
		var last := Time.get_ticks_usec()
		var from := last
		while Time.get_ticks_usec()-from<3000000:
			town.turn.x += .004
			await process_frame
			var now := Time.get_ticks_usec()
			list.append((now-last)/1000.)
			last = now
		list.sort()
		print("%s  평균 %.1f fps  느린 장 %.0f ms  그림 %d MB  그리는 묶음 %d  세모 %d만"%[title,list.size()/3.,list[int(list.size()*.99)],Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/10000.])
