class_name HareTracks extends "res://world/buildings/Structure.gd"
## 선로 옆길 조각 바깥의 침목, 도상, 레일. 선로 원자료의 진행 방향과 높이를 그대로 따른다.
const HALF_GAUGE := 0.5335
const BED := "736c60"
const STEEL := "514035"
const CROWN := "92918b"
const CLIP := Rect2(-36,-329,492,366)
const FIRST := Rect2(150,-90,50,50)
const SPACING := 0.60

var gravel: Texture2D
var edge := PackedVector2Array()
var fence_posts := PackedVector3Array()

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"cement":["7b7164","6c655b","868279","968b79","837c70","666762"],
	"painted":["514035","92918b","463632","585754","483c35","52766b"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint==BED and gravel:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/TrackBed.gdshader")
		mat.set_shader_parameter("stones",gravel)
		mat.set_shader_parameter("tone",Color(.56,.48,.42))
		return mat
	return super.part_material(tint)

func build(track: Dictionary,crossing: Vector2,texture: Texture2D) -> void:
	gravel = texture
	var pts := PackedVector3Array()
	var lengths := PackedFloat32Array([0.0])
	for pt: Array in track.pts:
		var p := Vector3(pt[0],pt[2],-float(pt[1]))
		if not pts.is_empty():
			lengths.append(lengths[-1]+pts[-1].distance_to(p))
		pts.append(p)
	var idx := 1
	var last := Vector3.ZERO
	var valid := false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(track.id)
	for i in range(floori(lengths[-1]/SPACING)):
		var distance := (i+0.5)*SPACING
		while idx<lengths.size()-1 and lengths[idx]<distance:
			idx += 1
		var p := pts[idx-1].lerp(pts[idx],inverse_lerp(lengths[idx-1],lengths[idx],distance))
		var flat := Vector2(p.x,p.z)
		if not CLIP.has_point(flat) or FIRST.has_point(flat) or HareCrossing.covers(track.id,flat):
			valid = false
			continue
		var axis := (pts[idx]-pts[idx-1]).normalized()
		var side := axis.cross(Vector3.UP).normalized()
		var basis_track := Basis(axis,side.cross(axis),side)
		var across := Geometry2D.get_closest_point_to_segment(flat,crossing+Vector2(-2.15,-2.24),crossing+Vector2(1.09,4.15)).distance_to(flat)<1.58
		if not across:
			piece(p+Vector3.UP*0.067,Vector3(0.62,0.254,2.91),BED,basis_track)
			piece(p+Vector3.UP*0.218,Vector3(0.213,0.083,2.08),(["7b7164","6c655b"] if p.x<224. else ["968b79","837c70"])[0 if rng.randf()<0.65 else 1],basis_track)
		else:
			piece(p+Vector3.UP*0.246,Vector3(0.61,0.016,2.58),"4c4743",basis_track)
		if valid:
			for sign_x: float in [-1,1]:
				var off := side*HALF_GAUGE*sign_x
				if not across:
					var mid := off+Vector3.UP*0.322
					span(last+mid,p+mid,0.05,0.137,STEEL)
					piece(p+off+Vector3.UP*0.265,Vector3(0.205,0.026,0.19),STEEL,basis_track)
				var top := off+Vector3.UP*(0.394 if not across else 0.26)
				span(last+top,p+top,0.075,0.032,CROWN)
		last = p
		valid = true
	# 레일 머리와 침목이 이미 그림자를 드리운다. 그 아래 붙은 레일 몸통과 자갈 바닥은 그림자를 뺀다.
	var tints := pieces.keys()
	var before := get_child_count()
	finish_parts()
	for i in tints.size():
		if tints[i] in [STEEL,BED]:
			(get_child(before+i) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if track.id in ["w741234082","w679824249"]:
		embankment(pts,track.id=="w741234082")
	if track.id=="w741234082":
		boundary(pts)
		boundary(pts,true)
	finish_parts()

const WireSpan := preload("res://world/roads/WireSpan.gd")

# 역 구내에서는 측선이 갈라진다. 바깥 기둥은 양쪽 울타리 안에 두고
# 긴 가로보의 가운데 기둥은 승강장 지붕을 함께 받친다.
const STATION_FRAMES := [
	[Vector3(143.26,3.28,-18.39),Vector3(130.24,3.15,-25.10)],
	[Vector3(136.21,3.33,-12.84),Vector3(127.59,3.15,-24.60)],
	[Vector3(102.0,3.17,8.45),Vector3(87.39,3.06,-19.13)],
	[Vector3(74.05,3.29,23.74),Vector3(60.51,2.95,-1.24)],
	[Vector3(50.95,3.20,36.03),Vector3(38.28,2.94,9.63)],
	[Vector3(23.62,3.05,49.73),Vector3(11.65,2.94,21.47)],
	[Vector3(-.53,3.04,59.98),Vector3(-13.51,3.01,29.32)]]
var station_posts := PackedVector3Array()
# N307 철골의 팔 끝. 건널목 쪽 급전선이 여기로 온다.
var west_arm := PackedVector3Array()

func station_span(wires: WireSpan, a: Vector3,b: Vector3,width: float,sag: float,lower_a:=Vector3.ZERO,lower_b:=Vector3.ZERO) -> void:
	var last := a
	for j in range(1,13):
		var t := j/12.
		var p := a.lerp(b,t)-Vector3.UP*(4.*sag*t*(1.-t))
		wires.segment(last,p,width)
		if lower_a!=Vector3.ZERO and j%3==0:
			wires.segment(p,lower_a.lerp(lower_b,t),.006)
		last = p

func station_frame(a: Vector3,b: Vector3,deck: float) -> void:
	var rusty := (b.x>127. and b.x<131.) or is_equal_approx(b.x,152.9)
	if rusty and b.x<128.:
		# 신호기 점검 사다리는 철망 안쪽 기둥에 붙인다.
		for dx: float in [.21,.66]:
			piece(b+Vector3(dx,2.66,-.11),Vector3(.041,5.36,.042),"736c5d")
		for k in 17:
			piece(b+Vector3(.435,.19+k*.308,-.1),Vector3(.49,.039,.045),"8d826e")
		piece(b+Vector3(-.22,4.91,0),Vector3(.61,.09,.09),"484a46")
		piece(b+Vector3(-.38,4.94,0),Vector3(.18,.99,.41),"e0ddd1")
		for y in [4.63,4.94,5.25]:
			piece(b+Vector3(-.49,y,0),Vector3(.24,.23,.29),"282a29")
	var posts := [a,b]
	if a.distance_to(b)>27.:
		var mid := a+a.direction_to(b)*14.7
		mid.y = 3.05
		posts.append(mid)
	for foot: Vector3 in posts:
		station_posts.append(foot)
		var h := deck+1.23-foot.y
		if foot==a and is_equal_approx(b.x,152.9):
			lattice_mast(foot,h+1.1)
			continue
		piece(foot+Vector3.UP*(h*.5-.16),Vector3(.18,h+.32,.18),"666762")
		piece(foot+Vector3.UP*.18,Vector3(.42,.78,.42),"969489")
		piece(foot+Vector3.UP*(h-.21),Vector3(.29,.10,.29),"454944")
	a.y = deck
	b.y = deck
	# 신호기 쪽은 횡단선으로 매달아 옆 철골 보와 겹치지 않게 한다.
	if rusty and b.x<128.:
		span(a,b,.046,.046,"514943")
		return
	var rise := Vector3.UP*(.89 if rusty else .62)
	for end: Vector3 in [a,b]:
		piece(end+Vector3.UP*.82,Vector3(.15,.36,.15),"bebaae")
	for dy: Vector3 in [Vector3.ZERO,rise]:
		span(a+dy,b+dy,.126,.094,"6a4a3c" if rusty else "53524f")
	var count := ceili(a.distance_to(b)/.68)
	for j in count:
		var start := a.lerp(b,float(j)/count)+rise*(j%2)
		var end := a.lerp(b,float(j+1)/count)+rise*((j+1)%2)
		span(start,end,.052,.048,"6f4d3c" if rusty else "504f4b")

func lattice_mast(foot: Vector3,h: float) -> void:
	piece(foot+Vector3.UP*.1,Vector3(.8,.5,.8),"969489")
	var corners := [Vector3(-.21,0,-.21),Vector3(.21,0,-.21),Vector3(.21,0,.21),Vector3(-.21,0,.21)]
	for c: Vector3 in corners:
		piece(foot+c+Vector3.UP*h*.5,Vector3(.07,h,.07),"6a4a3c")
	var cells := ceili(h/.55)
	for i in 4:
		var c: Vector3 = corners[i]
		var d: Vector3 = corners[(i+1)%4]
		for k in cells:
			var low := foot+Vector3.UP*h*k/cells
			var high := foot+Vector3.UP*h*(k+1)/cells
			span(low+(c if k%2 else d),high+(d if k%2 else c),.035,.035,"6f4d3c")
			if k%4==0:
				span(high+c,high+d,.05,.11,"6a4a3c")

# N326. 선로를 가로지르는 녹슨 보와 번호판. 접촉선 높이는 기존 선로를 따른다.
func eastern_signal_frame() -> void:
	# N308·N311 의 철골은 Crossing.gd 가 세운다.
	var near := Vector3(152.9,3.51,-43.65)
	# 생울타리와 철망 뒤의 붉은 격자 탑(N371 H315, N354 H270)
	var far := Vector3(163.3,3.2,-31.6)
	station_frame(far,near,10.24)
	var along := near.direction_to(Vector3(far.x,near.y,far.z))
	var upper := near+Vector3.UP*8.75
	piece(near+Vector3.UP*8.15,Vector3(.26,2.74,.26),"624d41")
	for gap: float in [1.,3.3,7.65,8.51]:
		piece(upper+along*gap-Vector3.UP*.58,Vector3(.086,1.28,.086),"674435")
	for pair: Vector2 in [Vector2(1.,3.3),Vector2(7.65,8.51)]:
		span(upper+along*pair.x,upper+along*pair.y,.075,.081,"724633")
	piece(near+Vector3(-.13,2.94,.09),Vector3(.059,.48,.46),"dad7cd")

func station_wires(wires: WireSpan,world: Dictionary) -> void:
	# 건널목 구역의 마지막 접촉선·조가선·양쪽 급전선 단면 중심.
	var contact := [Vector3(167.1953,8.755755,-38.27934),Vector3(155.8731,8.672256,-37.96419)]
	var upper := [Vector3(167.2556,9.642135,-38.19591),Vector3(155.8495,9.435,-38.)]
	var feeder := [Vector3(164.3473,11.73518,-32.20584),Vector3(156.8211,11.73517,-42.93889)]
	for frame: Array in STATION_FRAMES:
		var a: Vector3 = frame[0]
		var b: Vector3 = frame[1]
		var deck := b.y+6.94
		station_frame(a,b,deck)
		for j in 2:
			var tip: Vector3 = frame[j]
			tip.y = deck+1.23
			station_span(wires,feeder[j],tip,.024,.49)
			feeder[j] = tip
		# 가로보와 본선이 만나는 지점에서만 선을 매단다.
		for line: Dictionary in world.rails:
			if line.id not in ["w741234082","w24463611","w679824249"]:
				continue
			var j := 0 if line.id=="w741234082" else 1
			for i in range(1,line.pts.size()):
				var p: Array = line.pts[i-1]
				var q: Array = line.pts[i]
				var u := Vector2(p[0],-p[1])
				var v := Vector2(q[0],-q[1])
				var hit: Variant = Geometry2D.segment_intersects_segment(u,v,Vector2(a.x,a.z),Vector2(b.x,b.z))
				if hit==null:
					continue
				var cross_at: Vector2 = hit
				var y := lerpf(p[2],q[2],u.distance_to(cross_at)/u.distance_to(v))
				var low := Vector3(cross_at.x,y+5.45,cross_at.y)
				var high := low+Vector3.UP*.98
				piece(high+Vector3.UP*((deck-high.y)*.5),Vector3(.06,deck-high.y,.06),DARK_WIRE)
				for ring in 3:
					piece(high+Vector3.UP*(.08+.09*ring),Vector3(.16,.046,.16),"c3c2b7")
				wires.segment(contact[j],low,.016)
				station_span(wires,upper[j],high,.014,.37,contact[j],low)
				upper[j] = high
				contact[j] = low
				break

func gantry(world: Dictionary) -> void:
	# 본선 두 줄을 가로지르는 전선 지지대. 육교 부근에서는 전선이 상판 밑을 지난다.
	var pair := PackedVector3Array()
	var north := PackedVector3Array()
	for line: Dictionary in world.rails:
		if line.id not in ["w679824249","w741234082"]:
			continue
		for pt: Array in line.pts:
			var pos := Vector3(pt[0],pt[2],-float(pt[1]))
			if line.id == "w679824249":
				north.append(pos)
			else:
				pair.append(pos)
	var spans := WireSpan.new()
	station_wires(spans,world)
	eastern_signal_frame()
	var last_wires := PackedVector3Array([Vector3(201.64,9.04,-70.2),Vector3(201.93,9.01,-63.58)])
	var last_pole := Vector3.ZERO
	var masts_left: Array[Vector3] = [WEST_MAST,MAST,EAST_MAST,HILL_MAST]
	var mast := Vector3.ZERO
	var feeder := PackedVector3Array()
	for i in range(1,north.size()):
		var p := north[i]
		var big := false
		# 육교 앞뒤에서는 사진의 받침 자리에만 세운다.
		if p.x>222. and p.x<HILL_MAST.x+2.:
			if masts_left.is_empty() or p.x<masts_left[0].x-5.:
				continue
			mast = masts_left.pop_front()
			for j in range(1,north.size()):
				var v := Geometry3D.get_closest_point_to_segment(mast,north[j-1],north[j])
				if j==1 or v.distance_squared_to(mast)<p.distance_squared_to(mast):
					p = v
			big = true
		elif p.x<207.8 or p.x>CLIP.end.x or absf(p.x-254)<6 or absf(p.x-304)<6 or p.distance_to(last_pole)<25:
			continue
		var west := not big and p.x<222.
		if west and i+1<north.size():
			p = p.move_toward(north[i+1],1.16)
		var q := pair[0]
		for j in range(1,pair.size()):
			var v := Geometry3D.get_closest_point_to_segment(p,pair[j-1],pair[j])
			if v.distance_squared_to(p)<q.distance_squared_to(p):
				q = v
		var side := p.direction_to(q)
		var low := p.x>220 and p.x<284
		var last_mast := mast==EAST_MAST
		var hill_mast := big and mast==HILL_MAST
		var h := 4.41 if low else 5.28
		var a := p-side*1.86
		var b := q+side*1.86
		# N307 0도와 N314 45도에서 보이는 첫 철제 지지대.
		var contact_height := h
		if west:
			h += 2.08
		var tint := "463632" if west else "585754"
		if west:
			# N274 쪽 다리만 둑 쪽으로 벌리고 N307 반대편 다리와 접촉선은 보존한다.
			a = Vector3(205.97,a.y,-77.62)
			var upright := b+Vector3.UP*(h+.81)
			# 밑동은 철망 안에 두고 0도와 45도에서 보이는 윗기둥 길이를 맞춘다.
			const EXTENSION := 3.98
			const PITCH := EXTENSION/4.
			var arm := upright+Vector3.UP*EXTENSION
			piece((upright+arm)*.5,Vector3(.093,EXTENSION,.093),tint)
			span(arm,arm-side*1.92,.072,.068,tint)
			west_arm = PackedVector3Array([arm-side*1.69-Vector3.UP*.32,arm-side*.32-Vector3.UP*.32])
			for offset: float in [.32,1.69]:
				piece(arm-side*offset-Vector3.UP*.16,Vector3(.12,.32,.12),"48443e")
			for j in 4:
				span(upright+Vector3.UP*(j*PITCH)-side*.42*(j%2),upright+Vector3.UP*((j+1)*PITCH)-side*.42*((j+1)%2),.041,.04,tint)
			piece((upright+arm)*.5-side*.42,Vector3(.048,EXTENSION,.05),tint)
		if big:
			b = Vector3(mast.x,q.y,mast.z)
			if mast==WEST_MAST:
				a = Vector3(WEST_POLE.x,a.y,WEST_POLE.z)
				tension_mast(a,b,h,Vector4(6.1,7.65,5.05,5.5),false)
				var out := a.direction_to(b)
				var turn := Basis.looking_at(Vector3(out.x,0.,out.z))
				# 낮은 담과 거의 같은 높이의 좁은 받침(N264·N268)
				piece(b+Vector3.UP*.12,Vector3(.66,1.44,.66),"4c4a43",turn)
				piece(b+Vector3.UP*.86,Vector3(.68,.05,.68),"64625a",turn)
				station_posts.append(b)
				feeder = tall_pole(a,b)
			elif hill_mast:
				tension_mast(a,b,h,Vector4(6.25,7.8,6.3,7.3),false)
				station_posts.append(b)
				feeder_arms(a,b,feeder)
			else:
				if last_mast:
					# 곧은 격자보가 높이 걸린다. N186 사진처럼 검은 갈색이다. 받침은 보도 위로 드러난 콘크리트 덩어리다.
					tension_mast(a,b,h,Vector4(8.0,9.0,8.0,8.7),false)
					var across := a.direction_to(b)
					var base := Basis.looking_at(Vector3(across.x,0.,across.z))
					piece(b+Vector3.UP*.18,Vector3(.86,1.5,.86),"77736a",base)
					piece(b+Vector3.UP*.94,Vector3(.88,.03,.88),"8a867b",base)
					station_posts.append(b)
				else:
					tension_mast(a,b,h,Vector4(5.75,7.95,6.35,6.80),true)
				var next := tall_pole(a,b)
				for k in 2:
					var prev := feeder[k]
					for j in range(1,13):
						var t := j/12.
						var at := feeder[k].lerp(next[k],t)-Vector3.UP*.75*4.*t*(1.-t)
						span(prev,at,.022,.022,DARK_WIRE)
						prev = at
		for foot: Vector3 in ([] if big else [a,b]):
			if west and foot==a:
				var pipes := {}
				tube(pipes,foot+Vector3.UP*(h/2+.34),.163,h+1.47,tint)
				for band: float in [2.05,2.24,2.44,2.95,3.14,7.56]:
					tube(pipes,foot+Vector3.UP*band,.17,.032,"898178")
				finish_tubes(pipes)
			else:
				piece(foot+Vector3.UP*(h/2+0.34),Vector3(0.15,h+1.47,0.15),tint)
			piece(foot+Vector3.UP*0.22,Vector3(0.41,0.88,0.41),"827c70")
		for y: float in ([] if big else [h+0.38,h+0.81]):
			span(a+Vector3.UP*y,b+Vector3.UP*y,0.097,0.077,tint)
		var count := 0 if big else ceili(a.distance_to(b)/0.49)
		for j in range(count):
			var base := a.lerp(b,float(j)/count)
			var tip := a.lerp(b,float(j+1)/count)
			span(base+Vector3.UP*(0.38+h+0.43*(j%2)),tip+Vector3.UP*(0.81+h-0.43*(j%2)),0.03,0.033,tint)
			if west:
				span(base+Vector3.UP*(h+.81-.43*(j%2)),tip+Vector3.UP*(h+.38+.43*(j%2)),.042,.042,tint)
		var wires := PackedVector3Array([p+Vector3.UP*contact_height,q+Vector3.UP*contact_height])
		for j in range(2):
			var contact := wires[j]
			if west:
				var anchor := Geometry3D.get_closest_point_to_segment(contact,a,b)+Vector3.UP*(h+.38)
				span(anchor,contact+Vector3.UP*(h-contact_height+.38),.055,.056,tint)
				piece(contact+Vector3.UP*(.375+(h-contact_height)*.5),Vector3(.041,h-contact_height+.01,.041),tint)
			piece(contact+Vector3.UP*0.19,Vector3(0.055,0.41,0.055),DARK_WIRE)
			for ring in range(3):
				piece(contact+Vector3.UP*(0.12+ring*0.08),Vector3(0.14,0.04,0.14),"c8c5ae")
			spans.segment(last_wires[j],contact,.017)
		last_pole = p
		last_wires = wires
	spans.finish(self)
	finish_parts()

const DARK_WIRE := "383b3b"
# N226. 보도 가장자리 콘크리트 받침 위의 전차선 기둥 자리
const MAST := Vector3(275.74,4.3,-112.57)
# N193. 보도와 울타리 사이의 콘크리트 받침 위에 선다(추정)
const EAST_MAST := Vector3(300.35,4.3,-126.55)
# N264·N268·N272 세 사진의 방위가 만나는 자리. 북쪽 가는 기둥은 N223·N264·N232 방위의 가운데다.
# N158·N164·N173 세 사진의 방위가 만나는 자리. 게임의 울타리가 사진보다 선로에 붙어 있어 울타리 안쪽으로 맞췄다.
const HILL_MAST := Vector3(331.35,4.6,-142.)
const WEST_MAST := Vector3(241.62,4.0,-88.62)
const WEST_POLE := Vector3(235.15,4.1,-98.7)

# 양쪽 기둥 머리에서 꺾여 나온 팔과 매달린 애자 두 개씩. 급전선은 먼 쪽 기둥으로 온다(N158·N173).
func feeder_arms(far: Vector3,near: Vector3,from: PackedVector3Array) -> void:
	const GRAY := "7d7b74"
	var bells := {}
	var out := far.direction_to(Vector3(near.x,far.y,near.z))
	for item: Array in [[near,out,9.6,1.75],[far,-out,7.4,1.5]]:
		var foot: Vector3 = item[0]
		var way: Vector3 = item[1]
		var root: float = item[2]
		var high: float = root+1.55
		piece(foot+Vector3.UP*(root+high)*.5,Vector3(.09,high-root+.5,.09),GRAY)
		span(foot+Vector3.UP*high,foot+way*item[3]+Vector3.UP*high,.075,.075,GRAY)
		for d: float in [.55,1.0]:
			var tip: Vector3 = foot+way*float(item[3])*d+Vector3.UP*(high-.08)
			for k in 4:
				tube(bells,tip-Vector3.UP*(.06+.075*k),.062-.022*(k%2),.05,"cfcabb" if k%2==0 else "6d5a4c")
			if foot!=far or from.size()<2:
				continue
			var low := tip-Vector3.UP*.34
			var start := from[0 if d<.8 else 1]
			var prev := start
			for j in range(1,17):
				var t := j/16.
				var at := start.lerp(low,t)-Vector3.UP*.9*4.*t*(1.-t)
				span(prev,at,.020,.020,DARK_WIRE)
				prev = at
	finish_tubes(bells,14)
	# 노란 띠와 붉은 번호판(숫자 없음)
	piece(near+out*.20+Vector3.UP*3.35,Vector3(.24,.34,.24),"b8402f")
	piece(near+out*.20+Vector3.UP*2.85,Vector3(.23,.52,.23),"d9ddd6")

# 북쪽 가는 기둥 위로 더 올라간 사다리꼴 철틀과 전선 두 줄의 애자(N223·N272).
func tall_pole(foot: Vector3,other: Vector3) -> PackedVector3Array:
	const STEEL_GRAY := "8a8a84"
	var tubes := {}
	tube(tubes,foot+Vector3.UP*4.45,.13,8.9,"594436")
	var out := foot.direction_to(Vector3(other.x,foot.y,other.z))
	for side: float in [-.17,.17]:
		piece(foot+out*side+Vector3.UP*10.0,Vector3(.06,4.0,.06),STEEL_GRAY)
	for i in 8:
		span(foot-out*.17+Vector3.UP*(8.2+i*.5),foot+out*.17+Vector3.UP*(8.2+i*.5),.04,.04,STEEL_GRAY)
	var tips := PackedVector3Array()
	span(foot-out*.75+Vector3.UP*12.0,foot+out*.75+Vector3.UP*12.0,.07,.07,STEEL_GRAY)
	for side: float in [-.72,.72]:
		var tip := foot+out*side+Vector3.UP*12.0
		tube(tubes,tip+Vector3.UP*.16,.05,.26,"cfcabb")
		tips.append(tip+Vector3.UP*.30)
	finish_tubes(tubes,12)
	return tips

# 굵은 콘크리트 기둥에서 붉은 격자보가 선로 너머 가는 기둥으로 내려가며 좁아진다. 옆에는 전선을 당기는 바퀴와 추가 달린다.
# beam: 굵은 기둥 쪽 아래·위 높이, 가는 기둥 쪽 아래·위 높이
func tension_mast(far: Vector3,near: Vector3,wire: float,beam: Vector4,wheel: bool,rusty := wheel) -> void:
	var red := "6d4438" if rusty else "4d3f38"
	var red_dark := "54352c" if rusty else "40352f"
	var masts := {}
	var top := 9.7
	tube(masts,near+Vector3.UP*(top*.5),.19,top,"68635a")
	for i in 7:
		tube(masts,near+Vector3.UP*(1.9+i*1.05),.197,.035,"8b877c")
	tube(masts,far+Vector3.UP*(beam.w+.4)*.5,.11,beam.w+.4,"8b8983")
	piece(far+Vector3.UP*.22,Vector3(.5,.88,.5),"827c70")
	var u := near.direction_to(far)
	u.y = 0.
	u = u.normalized()
	var side := u.cross(Vector3.UP)
	var reach := Vector2(near.x,near.z).distance_to(Vector2(far.x,far.z))
	var n := 9
	for wing: float in [-.17,.17]:
		var prev_low := Vector3.ZERO
		var prev_high := Vector3.ZERO
		for i in n+1:
			var t := float(i)/n
			var at := near+u*(.18+t*(reach-.25))+side*wing
			var low := at+Vector3.UP*(lerpf(beam.x,beam.z,smoothstep(0.,.28 if wheel else 1.,t)))
			var high := at+Vector3.UP*lerpf(beam.y,beam.w,t)
			if i>0:
				span(prev_low,low,.07,.07,red)
				span(prev_high,high,.07,.07,red)
				span(prev_low if i%2 else prev_high,high if i%2 else low,.035,.035,red_dark)
			prev_low = low
			prev_high = high
	for i in n+1:
		var t := float(i)/n
		var at := near+u*(.18+t*(reach-.25))+Vector3.UP*lerpf(beam.y,beam.w,t)
		span(at-side*.17,at+side*.17,.035,.035,red_dark)
	for y: float in [beam.x,beam.y]:
		tube(masts,near+Vector3.UP*y,.215,.20,red)
	# 전선을 매단 봉
	for d: float in [1.95,reach-1.9]:
		var hang := near+u*d
		piece(hang+Vector3.UP*(wire+beam.z)*.5,Vector3(.045,beam.z-wire,.045),DARK_WIRE)
	if not wheel:
		finish_tubes(masts,18)
		return
	# 당김 바퀴와 추. 선로를 따라 동쪽을 본다.
	var along := side if side.x>0. else -side
	var hub := near+along*.95+Vector3.UP*6.15
	span(near+along*.15+Vector3.UP*6.75,hub+Vector3.UP*.05,.06,.06,"7d8486")
	span(near+along*.15+Vector3.UP*5.55,hub-Vector3.UP*.05,.05,.05,"7d8486")
	for r: float in [.50,.22]:
		for i in 20:
			var a := TAU*i/20.
			var c := TAU*(i+1)/20.
			span(hub+along*cos(a)*r+Vector3.UP*sin(a)*r,hub+along*cos(c)*r+Vector3.UP*sin(c)*r,.05,.035,"7d8486")
	for i in 3:
		var a := PI*i/3.
		span(hub-(along*cos(a)+Vector3.UP*sin(a))*.5,hub+(along*cos(a)+Vector3.UP*sin(a))*.5,.03,.025,"7d8486")
	for x: float in [.42,.54]:
		piece(near+along*x+Vector3.UP*4.67,Vector3(.018,2.65,.018),DARK_WIRE)
	tube(masts,near+along*.48+Vector3.UP*2.75,.17,1.25,"4f3a32")
	var pull := hub+along*7.5-Vector3.UP*.55
	span(hub+Vector3.UP*.4,pull,.022,.022,DARK_WIRE)
	for i in 5:
		var bead := (hub+Vector3.UP*.4).lerp(pull,.18+i*.018)
		piece(bead,Vector3(.11,.11,.11),"cfc9bb" if i%2==0 else "a8553c")
	finish_tubes(masts,18)

# 두 건널목 사이의 낮은 철망. 선로를 기준으로 도로 쪽에만 놓는다.
func boundary(pts: PackedVector3Array,east := false) -> void:
	var posts := PackedVector3Array()
	for i in range(1,pts.size()-1):
		var p := pts[i]
		# 건널목부터 x 353까지는 RailWalk.gd가 갈색 울타리를 세운다.
		if east and (p.x<353 or p.x>454):
			continue
		if not east and (p.x<198.8 or p.x>304.):
			continue
		var outward := (pts[i+1]-pts[i-1]).cross(Vector3.UP).normalized()
		if outward.z<0:
			outward = -outward
		var at := p+outward*2.27
		if not east:
			edge.append(Vector2(at.x,at.z))
		posts.append(at)
	if east:
		wire_fence(posts)
		return
	# 큰길 옆(x 232~300)은 사진처럼 녹슨 가로대 울타리다. 서쪽은 철망 그대로 둔다.
	# 동쪽 끝은 건널목 포장 앞에서 멈춘다.
	const END_X := 304.55
	if posts[0].x<END_X:
		var dir := posts[0]-posts[1]
		if dir.x>0.:
			var end := posts[0]+dir*((END_X-posts[0].x)/dir.x)
			if end.distance_to(posts[0])<.5:
				posts[0] = end
				edge[0] = Vector2(end.x,end.z)
			else:
				posts.insert(0,end)
				edge.insert(0,Vector2(end.x,end.z))
	fence_posts = posts.duplicate()
	fence_posts.reverse()
	var run := PackedVector3Array()
	var pipe := false
	for at in posts:
		var next := at.x>232. and at.x<306.
		run.append(at)
		if run.size()==1:
			pipe = next
		elif next!=pipe:
			# 종류가 바뀌는 기둥은 양쪽이 함께 쓴다.
			fence_run(run,pipe)
			run = PackedVector3Array([at])
			pipe = next
	fence_run(run,pipe)

func fence_run(posts: PackedVector3Array,pipe: bool) -> void:
	if pipe:
		pipe_fence(posts)
	else:
		wire_fence(posts)

# N264·N253 선로 옆의 낡은 갈색 강관 울타리. 기둥 간격은 추정이다.
func pipe_fence(posts: PackedVector3Array) -> void:
	for i in posts.size():
		var at := posts[i]
		piece(at+Vector3.UP*.42,Vector3(.075,1.38,.075),"44322a")
		piece(at+Vector3.UP*1.125,Vector3(.10,.035,.10),"4d3d31")
		if i==0:
			continue
		var last := posts[i-1]
		# 동쪽(N193)은 받침이 낮아 맨 아래 가로대가 발목 높이까지 내려온다.
		var bare := minf(last.x,at.x)>284.
		var sink := .43 if bare else .16
		span(last-Vector3.UP*sink,at-Vector3.UP*sink,.16,.54,"6b665c" if bare else "47433b")
		for y: float in ([.02,.53,1.05] if bare else [.30,.68,1.05]):
			span(last+Vector3.UP*y,at+Vector3.UP*y,.042,.045,"49342b")

func wire_fence(posts: PackedVector3Array) -> void:
	var panels: Array[Transform3D] = []
	var last := Vector3.ZERO
	for at in posts:
		var west := at.x>198. and at.x<230.
		var metal := "483c35" if west else "52766b"
		piece(at+Vector3.UP*.51,Vector3(.06,1.36,.06),metal)
		piece(at+Vector3.UP*1.197,Vector3(.076,.035,.076),metal if west else "63867c")
		if not last.is_zero_approx():
			span(last-Vector3.UP*.16,at-Vector3.UP*.16,.16,.54,"868279")
			for y: float in [.148,1.132]:
				span(last+Vector3.UP*y,at+Vector3.UP*y,.037,.037,metal)
			var along := at-last
			var back := along.cross(Vector3.UP).normalized()
			panels.append(Transform3D(Basis(along,Vector3.UP*.985,back),(at+last)*.5+Vector3.UP*.64))
		last = at
	if panels.is_empty():
		return
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/LineMesh.gdshader")
	var panel := QuadMesh.new()
	panel.material = mat
	var batch := MultiMesh.new()
	batch.mesh = panel
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.instance_count = panels.size()
	for i in panels.size():
		batch.set_instance_transform(i,panels[i])
	var wire := MultiMeshInstance3D.new()
	wire.multimesh = batch
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wire)

# 철길 두 줄의 높이가 달라지는 동쪽 경계. 양쪽 노반이 각자의 레일 높이를 따른다.
func embankment(pts: PackedVector3Array,front: bool) -> void:
	for i in range(1,pts.size()):
		var a := pts[i-1]
		var b := pts[i]
		if minf(a.x,b.x)>456. or maxf(a.x,b.x)<361.:
			continue
		var face := (b-a).cross(Vector3.UP).normalized()
		if face.z<0.:
			face = -face
		# 두꺼운 기초를 비스듬히 기울이면 앞뒤가 어긋나므로 얇은 윗판과 수직 몸통을 나눈다.
		var axis := Vector3(b.x-a.x,0,b.z-a.z)
		var depth := maxf(a.y,b.y)-.6
		var base := (a+b)*.5
		base.y = minf(a.y,b.y)-depth*.5-.13
		piece(base,Vector3(4.37,depth,axis.length()+.035),"726e65",Basis.looking_at(axis))
		span(a-Vector3.UP*.31,b-Vector3.UP*.31,4.4,.55,"817b71")
		if not front:
			continue
		var left := a+face*2.265
		var right := b+face*2.265
		span(left-Vector3.UP*.025,right-Vector3.UP*.025,.35,.143,"afa899")
		var post := Vector3(a.x,base.y,a.z)+face*2.213
		piece(post,Vector3(.116,depth,.079),"595952",Basis.looking_at(axis))
		for j in range(1,ceili(minf(a.y,b.y)-4.55)):
			var down := Vector3.UP*(j-.22)
			span(left-down-face*.067,right-down-face*.067,.04,.039,"595952")
