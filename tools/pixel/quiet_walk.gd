extends SceneTree
# 한적한 자리(--quiet)를 자판으로 눌러 걸어 본다. 그림은 필요 없다.
#   godot --headless --fixed-fps 60 --path game --script ../tools/pixel/quiet_walk.gd -- --quiet --only=Tea --no-frames --no-folk
# --old-walk 를 붙이면 구운 자리표만으로 걷는다(견주기). --map=파일 이면 높이와 막힘을 json 으로 남긴다.
# 길: [이름, 갈 수 있어야 하나, 점(x,z)…]. 앞 점에서 다음 점까지 곧장 걷고, 끝에서 되돌아온다.
const WAYS := [
	["길 끝에서 끝", true, [-92.6,-71.8],[-90.,-71.8],[-86.,-71.9],[-82.,-71.7],[-78.,-71.5],[-74.,-71.3],[-70.,-71.],[-66.,-70.],[-62.,-69.2],[-58.5,-68.7]],
	["길 산 쪽", true, [-90.,-72.1],[-86.,-72.3],[-80.,-72.6],[-78.6,-72.3],[-77.,-72.6],[-73.,-72.0],[-70.5,-72.1],[-66.,-71.],[-62.,-70.]],
	["길 바다 쪽", true, [-90.,-71.3],[-86.3,-71.4],[-83.,-70.8],[-79.,-70.4],[-77.4,-70.3]],
	["가정집 마당", true, [-90.7,-71.8],[-90.7,-73.3],[-89.4,-73.7],[-88.2,-74.05],[-86.94,-74.31],[-86.3,-74.31],[-85.06,-74.56],[-84.44,-74.44],[-83.2,-74.44],[-81.3,-75.06],[-79.4,-75.19],[-78.2,-75.69],[-77.,-75.44]],
	["목욕탕 앞마당", true, [-74.,-71.],[-74.,-69.2],[-72.5,-69.2],[-71.2,-69.3],[-70.4,-70.]],
	["목욕탕 현관과 마루", true, [-72.3,-70.6],[-72.3,-69.2],[-72.3,-67.2],[-72.2,-66.5],[-70.9,-65.3],[-69.8,-64.2]],
	["불 때는 마당", true, [-87.,-71.6],[-87.,-70.],[-87.,-67.2],[-87.2,-66.2],[-87.45,-65.2],[-87.5,-64.2],[-87.4,-62.4]],
	["두부 가게 앞마당", true, [-68.4,-70.5],[-67.2,-70.4],[-66.5,-70.],[-65.9,-69.4],[-65.2,-69.1],[-64.4,-69.06],[-63.8,-68.94],[-63.,-68.1]],
	["두부 가게 동쪽 디딤돌", true, [-62.,-69.2],[-62.1,-68.3],[-62.3,-67.75]],
	["네거리에서 학교 쪽으로", true, [-61.5,-69.2],[-60.2,-69.3],[-59.88,-70.2],[-59.88,-72.4],[-58.8,-76.],[-57.3,-80.5]],
	["네거리에서 계단 골목으로", true, [-58.,-68.7],[-57.35,-67.8],[-57.35,-64.],[-57.35,-60.4],[-57.5,-57.5],[-57.6,-54.],[-58.,-50.5]],
	["네거리의 쉬는 자리", true, [-60.4,-69.],[-59.7,-67.7],[-59.7,-66.],[-59.75,-65.3]],
	["네거리에서 길 끝으로", true, [-60.,-69.2],[-57.,-68.6],[-55.4,-68.6]],
	["의원 문으로 대기실까지", true, [-57.4,-68.6],[-56.2,-68.2],[-55.6,-67.1],[-55.35,-66.25],[-55.45,-64.9],[-54.4,-64.15],[-53.5,-63.4],[-53.1,-62.9]],
	["골목에서 큰길까지", true, [-57.6,-54.],[-57.8,-51.2],[-58.05,-50.0],[-58.4,-47.6],[-58.7,-45.4],[-59.2,-41.8],[-59.7,-38.4],[-60.2,-34.8],[-60.42,-33.0],[-60.4,-31.4]],
	["계단 난간 너머로", false, [-58.5,-46.8],[-56.6,-46.8]],
	["빈집 대문으로 수국까지", true, [-97.96,-71.55],[-98.14,-72.64],[-98.21,-73.54],[-97.99,-74.26],[-96.11,-74.47],[-94.92,-74.64]],
	["빈집 울타리 너머로", false, [-95.30,-72.08],[-95.49,-74.27]],
	["돌계단으로 배 목수네 일터까지", true, [-101.36,-71.4],[-101.36,-72.4],[-101.36,-74.75],[-102.80,-74.72],[-104.99,-74.46],[-107.97,-74.12]],
	["배 목수네 담 밖으로", false, [-106.74,-72.47],[-106.48,-70.49]],
	["라디오집 창 앞까지", true, [-97.24,-71.16], [-97.15,-70.37], [-97.11,-70.07], [-94.95,-70.47], [-94.46,-70.17]],
	["라디오집 창 너머로", false, [-97.11,-70.07],[-96.93,-68.48]],
	["판화 작업실 안까지", true, [-111.02,-69.55],[-110.90,-68.55],[-110.82,-67.86],[-110.74,-67.16],[-110.46,-64.88],[-109.02,-64.95],[-108.42,-66.64]],
	["판화 작업실 난간 너머로", false, [-107.14,-69.41],[-106.90,-67.43]],
	["염색집 마당과 작업장까지", true, [-109.5,-69.5],[-112.6,-70.0],[-113.58,-71.11],[-114.89,-70.62],[-117.32,-69.70],[-120.74,-68.84],[-121.37,-67.70],[-123.25,-66.99]],
	["염색집 마당에서 바다 쪽 끝까지", false, [-114.89,-70.62],[-117.69,-69.56],[-115.22,-68.67],[-114.34,-66.33]],
	["꺾인 윗길로", true, [-109.5,-69.5],[-112.6,-70.4],[-113.9,-72.2],[-115.6,-74.5],[-121.,-75.2],[-127.,-73.9],[-133.,-71.6]],
	["윗길 난간 너머로", false, [-120.,-75.],[-120.,-72.5]],
	["네거리에서 동쪽 길로", true, [-57.0,-68.9],[-53.5,-68.9],[-50.,-69.9],[-46.3,-70.6],[-43.,-70.6],[-38.,-71.],[-35.6,-71.2]],
	["길에서 텃밭을 지나 윗마당으로", true, [-46.3,-70.6],[-46.3,-73.95],[-45.4,-74.75],[-47.6,-74.7],[-48.4,-74.3],[-50.6,-74.3],[-52.2,-74.4],[-54.2,-74.4]],
	["네거리에서 레몬나무 계단으로 구멍가게 앞까지", true, [-59.9,-68.6],[-59.9,-73.0],[-56.8,-76.0],[-56.6,-84.0],[-53.5,-86.6]],
	["학교 앞길의 담 밑을 따라", true, [-60.4,-74.4],[-58.9,-77.6],[-57.1,-83.0],[-56.9,-90.0],[-57.0,-94.2]],
	["학교 앞길의 돌담 너머로", false, [-56.6,-88.0],[-59.6,-88.0]],
	["구멍가게 옆 자전거 대는 자리로", true, [-54.6,-96.6],[-53.0,-97.6],[-51.0,-98.6],[-47.0,-98.7]],
	["텃밭 옆 꽃밭 너머로", false, [-55.4,-77.6],[-52.4,-77.6]],
	["구멍가게 안까지", true, [-53.6,-87.5],[-52.0,-87.5],[-50.4,-87.45],[-49.6,-87.2],[-48.0,-87.1]],
	["구멍가게에서 교문 지나 운동장까지", true, [-55.0,-88.0],[-56.6,-96.0],[-57.0,-98.6],[-57.0,-104.0],[-57.0,-105.8],[-56.6,-108.4]],
	["계산대와 빵 진열장은 막혀 있다", false, [-49.6,-87.3],[-49.6,-91.5]],
	["텃밭 평상과 헛간 앞까지", true, [-52.2,-74.4],[-51.5,-75.4],[-52.3,-75.9]],
	["텃밭 끝의 돌담 너머로", false, [-44.6,-74.6],[-44.6,-73.2],[-44.6,-71.]],
	["골목에서 격자문 집 마당으로", true, [-57.5,-57.],[-57.2,-54.6],[-55.9,-54.5],[-54.9,-54.7],[-54.3,-55.6],[-54.2,-56.9]],
	["격자문 집 마당 끝까지", true, [-54.9,-54.7],[-54.3,-54.0],[-54.0,-53.0]],
	["골목에서 닫힌 격자문으로", false, [-57.3,-55.6],[-54.6,-56.0]],
	["골목에서 블록담으로", false, [-57.2,-52.8],[-54.3,-52.6]],
	["골목에서 살림집 문으로", true, [-57.35,-61.2],[-57.4,-60.],[-56.4,-60.1],[-55.7,-60.2]],
	["의원 벽으로", false, [-54.,-67.6],[-53.5,-64.8]],
	["모퉁이 난간 너머로", false, [-55.5,-65.9],[-57.2,-65.2]],
	["쉬는 자리에서 골목으로", false, [-59.6,-66.8],[-57.6,-66.6]],
	["쉬는 자리에서 뒤로", false, [-59.9,-65.6],[-59.7,-61.5]],
	["윗마당에서 길로", false, [-57.2,-72.5],[-57.2,-68.8]],
	["돌담 속으로", false, [-84.,-71.8],[-84.,-74.]],
	["난간 너머로", false, [-81.,-71.5],[-81.,-68.5]],
	["마당 끝에서 길로", false, [-83.6,-74.6],[-83.6,-72.4]],
	["목욕탕 벽으로", false, [-69.3,-69.2],[-69.3,-66.5]],
	["목욕탕 서쪽 담으로", false, [-76.,-69.3],[-78.,-69.3]],
	["番台 로", false, [-72.3,-66.],[-72.5,-63.6]],
	["두부 가게 물통으로", false, [-65.2,-69.],[-64.9,-66.8]],
	["아궁이로", false, [-87.2,-64.8],[-85.6,-64.8]],
	["나무 더미로", false, [-87.2,-64.5],[-89.,-64.5]],
	["툇마루로", false, [-76.,-76.4],[-76.,-78.6]],
]
func key(down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_W
	e.keycode = KEY_W
	e.pressed = down
	Input.parse_input_event(e)

# 못 가고 멈추면 false. 한 장에 30 cm 넘게 오르거나 60 cm 넘게 꺼지면 적는다
func go(town: Control,to: Vector2,said: Array) -> bool:
	var stuck := 0
	var left := 60+roundi((to-Vector2(town.eye.position.x,town.eye.position.z)).length()*110.)      # 벽을 비비며 끝없이 맴도는 것도 멈춘 것으로 센다
	key(true)
	while stuck<40 and left>0:
		left -= 1
		var d := to-Vector2(town.eye.position.x,town.eye.position.z)
		if d.length()<.12: break
		town.turn = Vector2(atan2(-d.x,-d.y),0.)
		var was: Vector3 = town.eye.position
		await process_frame
		var now: Vector3 = town.eye.position
		if absf(now.y-was.y)>.30: said.append("턱 %.2f m (%.2f, %.2f)"%[now.y-was.y,now.x,now.z])
		stuck = stuck+1 if Vector2(now.x-was.x,now.z-was.z).length()<.006 else 0
	key(false)
	return stuck<40 and left>0

func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var town: Control = load("res://pixel/Street.tscn").instantiate()
	root.add_child(town)
	await process_frame
	print("켜기 %.1f초"%((Time.get_ticks_msec()-t0)/1000.))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--who="): who(town,a.trim_prefix("--who=").split_floats(","))
	if town.quiet:      # 걷는 셈만 남기고 사람, 김, 잎은 쉬게 한다
		town.quiet.life = null
		town.quiet.air = null
	town.cast.clear()
	town.boards.clear()
	town.cloths.clear()
	town.frames.clear()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map="): chart(town,a.trim_prefix("--map="))
	var bad := 0
	var part := PackedStringArray()      # --ways=0,9 : 길의 앞 번호와 끝 번호. 나눠 돌릴 때
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ways="): part = a.trim_prefix("--ways=").split(",")
	for w: Array in WAYS.slice(int(part[0]),int(part[1])) if part else WAYS:
		for back: bool in ([false,true] if w[1] else [false]):
			var ps: Array = w.slice(2)
			if back: ps.reverse()
			var o := Vector3(ps[0][0],0.,ps[0][1])
			var y: float = town.village.height(o)
			if not is_finite(y): y = load("res://pixel/Midway1.gd").road(o.x)
			town.eye.position = o+Vector3.UP*(y+1.6)
			var said := []
			var ok := true
			for q: Array in ps.slice(1):
				if not await go(town,Vector2(q[0],q[1]),said):
					ok = false
					said.append("멈춤 (%.2f, %.2f, 발 %.2f) → (%.1f, %.1f)"%[town.eye.position.x,town.eye.position.z,town.eye.position.y-1.6,q[0],q[1]])
					break
			var good: bool = ok==w[1] and not said.any(func(s: String) -> bool: return s.begins_with("턱"))
			bad += int(not good)
			print("%s %s%s  끝 (%.2f, %.2f, %.2f)  %s"%["ok " if good else "BAD",w[0]," 되돌아" if back else "",town.eye.position.x,town.eye.position.y-1.6,town.eye.position.z," / ".join(said)])
	print("걸린 곳 ",bad)
	quit(mini(bad,1))

func chart(town: Control,path: String) -> void:
	var rows := []
	for j in 144:
		var row := []
		for i in 432:
			var y: float = town.village.height(Vector3(-113.+(i+.5)*.125,0.,-77.5+(j+.5)*.125))
			row.append(snappedf(y,.01) if is_finite(y) else -99.)
		rows.append(row)
	FileAccess.open(path,FileAccess.WRITE).store_string(JSON.stringify(rows))

# --who=x,z : 그 자리(12 cm 안)를 막는 물건의 그림 이름과 높이
func who(town: Control,q: PackedFloat64Array) -> void:
	for node: MeshInstance3D in town.quiet.life.node.find_children("*","MeshInstance3D",true,false):
		if not node.mesh: continue
		var y := []
		for n in node.mesh.get_surface_count():
			var a := node.mesh.surface_get_arrays(n)
			var v: PackedVector3Array = node.global_transform*(a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var index: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
			for i in range(0,index.size(),3):
				var k := clampi(ceili(maxf(v[index[i]].distance_to(v[index[i+1]]),v[index[i]].distance_to(v[index[i+2]]))/.11),1,120)
				for b in k+1:
					for c in k+1-b:
						var p := v[index[i]]+(v[index[i+1]]-v[index[i]])*(float(b)/k)+(v[index[i+2]]-v[index[i]])*(float(c)/k)
						if absf(p.x-q[0])<.12 and absf(p.z-q[1])<.12: y.append(snappedf(p.y,.01))
		if y: print("막는 것 ",node.name," ",y.min(),"~",y.max())
