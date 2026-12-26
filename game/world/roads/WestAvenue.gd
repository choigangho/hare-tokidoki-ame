extends "res://world/roads/Avenue.gd"
## 공원에서 건널목까지. 선로 쪽 배수 덮개와 울타리도 같은 굽이를 따른다.
const WORN_BITS := [Vector2(50.,63.75),Vector2(64.05,64.3),Vector2(64.6,64.74),Vector2(65.0,65.35),Vector2(65.6,66.),Vector2(66.4,66.85),Vector2(67.1,67.53),Vector2(67.8,68.3),Vector2(68.75,70.1),Vector2(70.4,72.),Vector2(72.35,72.95),Vector2(73.25,73.7),Vector2(74.1,75.)]
const JOINS := [Vector2(9.18,21.24),Vector2(44.82,20.99),Vector2(127.03,37.78),Vector2(164.46,55.1)]
# 선로와 난간 사이 흙면을 따라 심는다. 역 앞 시야에는 키 작은 풀만 둔다.
const TREES := [
	["sedge",59.22,2.82,-16.88,0.74,2.15],["sedge",60.19,2.82,-17.28,1.13,-1.46],
	["meadow",62.23,2.87,-17.08,1.12,-0.73],["meadow",63.26,2.90,-17.07,1.09,-2.89],
	["sedge",64.24,2.91,-17.13,1.05,1.22],["meadow",69.20,2.93,-17.93,0.80,1.06],
	["sedge",80.14,3.02,-19.01,1.16,-2.33],["sedge",81.15,3.04,-19.16,0.96,1.39],
	["meadow",82.07,3.12,-19.67,1.07,1.12],["meadow",86.82,3.09,-21.24,1.14,1.86],
	["ajisai",97.50,3.21,-24.13,1.34,1.58],["ajisai",98.57,3.23,-23.94,1.18,-1.75],
	["meadow",99.51,3.25,-24.30,0.91,-3.00],["sedge",101.42,3.23,-25.02,1.08,-1.66],
	["meadow",105.23,3.25,-26.22,1.02,1.57],["meadow",107.31,3.22,-26.35,1.03,-2.64],
	["sedge",121.83,3.30,-31.03,0.79,3.09],["meadow",122.76,3.26,-31.36,1.03,-0.04],
	["sedge",123.84,3.21,-31.25,1.03,-1.37],["meadow",126.73,3.29,-32.20,0.93,2.12],
	["meadow",127.61,3.32,-32.73,1.17,-0.05],["sedge",130.04,3.35,-33.34,0.99,1.11],
	["meadow",130.80,3.32,-34.15,1.25,-2.12],["sedge",139.11,3.40,-37.76,0.93,1.73],
	["meadow",140.14,3.44,-37.88,1.35,1.94],["meadow",141.09,3.44,-38.25,1.17,1.71],
	["sedge",142.81,3.48,-39.35,1.17,1.67]]
var road_material: Material
var split := 0
var covers := PackedVector3Array()
var guard := PackedVector3Array()
const STEP_LINE := 50.37
var shop_line := PackedVector3Array()
var track_line := PackedVector3Array()

func part_material(tint: String) -> Material:
	if tint in ["rubbed_line","thin_line"]:
		var bare := ShaderMaterial.new()
		bare.shader = preload("res://shaders/WornLine.gdshader")
		bare.set_shader_parameter("left",.47 if tint=="rubbed_line" else .30)
		return bare
	if tint==PAINT:
		# 자동차가 밟아 군데군데 벗겨진 흰 선
		var worn := ShaderMaterial.new()
		worn.shader = preload("res://shaders/Avenue.gdshader")
		worn.set_shader_parameter("grain",grain)
		worn.set_shader_parameter("paint",Color("c9c7bf"))
		worn.set_shader_parameter("stripe",true)
		worn.set_shader_parameter("peel",1.)
		return worn
	if tint!="north_lot":
		return super.part_material(tint)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Avenue.gdshader")
	mat.set_shader_parameter("grain",grain)
	mat.set_shader_parameter("paint",Color("615e5d"))
	mat.set_shader_parameter("stripe",false)
	return mat

func build(roads: Array,walker: Walk,asphalt: Texture2D) -> void:
	grain = asphalt
	for j in range(1,JOINS.size()):
		var before := line.size()
		for road: Dictionary in roads:
			var pts: Array = road.pts
			if pts.is_empty() or Vector2(pts[0][0],pts[0][1]).distance_to(JOINS[j])>.02:
				continue
			if Vector2(pts[-1][0],pts[-1][1]).distance_to(JOINS[j-1])>.02:
				continue
			for k in range(pts.size()-1 if j==1 else pts.size()-2,-1,-1):
				line.append(walker.point(pts[k]))
			break
		if line.size()==before:
			push_error("[town] 서쪽 상점길 중심선 누락")
			return
	for i in range(line.size()-1):
		var p := line[i]
		if p.x>152.:
			break
		var u := (p-line[maxi(0,i-1)]).cross(Vector3.DOWN).normalized()
		var v := (line[i+1]-p).cross(Vector3.DOWN).normalized()
		var side := (u+v)/(1.+u.dot(v))
		var pinch := smoothstep(41.,60.,p.x)*(1.-smoothstep(68.,81.,p.x))
		var width := lerpf(2.22,2.62,smoothstep(116.,141.,p.x))
		# N347 꽃집 앞은 전봇대에서 한 뼘 반 떨어져 곧게 지난다.
		var lot := lerpf(.47*smoothstep(90.,105.,p.x),1.,smoothstep(107.,112.,p.x))*(1.-smoothstep(122.,125.,p.x))
		# N362. 세 집 앞에서는 흰 선이 처마 쪽으로 붙는다.
		var inn := smoothstep(48.,59.,p.x)*(1.-smoothstep(73.,82.,p.x))
		# N366·N369·N370. 서쪽 끝 여섯 집 앞에서도 집 쪽 도랑 덮개에 바짝 붙는다.
		var close := .32*(1.-smoothstep(33.,42.,p.x))
		# N365. 돌계단 앞에서는 어귀의 땅 끝에 바짝 붙는다.
		close += .66*smoothstep(48.,50.2,p.x)*(1.-smoothstep(57.,63.,p.x))
		shop_line.append(p+side*(width+close+1.05*inn-.79*lot+.98*smoothstep(150.,152.8,p.x)))
		if p.x<148.:
			track_line.append(p-side*(3.11+.18*pinch+.73*smoothstep(141.,149.,p.x)))
		if p.x>=57. and p.x<149.:
			var row := smoothstep(97.,102.,p.x)*(1.-smoothstep(109.,115.,p.x))
			var foot := p-side*(4.025+1.9*row)
			# 5장 역 지하도 앞의 대기 공간. 선로 쪽으로 돌아 나와 건물 쪽 접근로를 비운다.
			if foot.x>=93.4 and foot.x<96.8:
				if guard[-1].x<93.4:
					guard.append(Vector3(93.42,3.20,-23.83))
					guard.append(Vector3(93.56,3.24,-22.04))
					split = guard.size()
					guard.append_array(PackedVector3Array([
						Vector3(94.23,3.21,-19.78),Vector3(95.,3.21,-19.81),
						Vector3(96.45,3.21,-19.83),Vector3(96.58,3.21,-23.21),
						Vector3(96.74,3.24,-24.76)]))
			else:
				guard.append(foot)
		if p.x<142.:
			var cover := p-side*3.65
			if i>0 and p.x<56.:
				channel(covers[-1],cover,i)
			covers.append(cover)
	# N326. 인쇄소 앞에서 꺾이지 않고 다다미 가게 앞 선까지 한 굽이로 이어진다.
	while shop_line[-1].x>140.5:
		shop_line.remove_at(shop_line.size()-1)
	var bend := shop_line[-1]
	var finish := Vector3(151.248,3.692,-51.14)
	var reach := bend.distance_to(finish)
	var enter := shop_line[-3].direction_to(bend)*reach/3.
	var leave := Vector3(.874,.007,-.485)*reach/3.
	for j in range(1,13):
		shop_line.append(bend.bezier_interpolate(bend+enter,finish-leave,finish,j/12.))
	# N318의 다다미 가게 옆 닳은 흰 선. 사진관 앞에 이르러 끊긴다.
	for j in 28:
		var start := Vector3(151.248+.483*j,3.705+.0039*j,-51.14-.268*j)
		var end := start+Vector3(.482,.0039,-.268)
		if j%6==3:
			end = start.lerp(end,.72)
		span(start,end,.108+.018*cos(j),.014,PAINT)
	# 사진관 앞에서 끊겼다 이어지는 백선. 진입로는 비운다.
	for j in 19:
		if j in [2,14]:
			continue
		var start := Vector3(165.2+.57*j,3.762+.0032*j,-57.45-.357*j)
		span(start,start+Vector3(.562,.0032,-.35),.109,.007,PAINT)
	# 차도와 같은 높이의 격자 배수로와 녹슨 덮개.
	var grid := Basis(Vector3.UP,.56)
	for j in 25:
		var at := Vector3(165.14+.389*j,3.754+.0022*j,-58.53-.244*j)
		if j%5==1:
			piece(at,Vector3(.452,.021,.328),"885846",grid)
			continue
		piece(at,Vector3(.452,.021,.328),"414543",grid)
		for k in 8:
			piece(at+grid*Vector3(.055*(k-3.5),.013,0),Vector3(.023,.011,.31),"777972",grid)
	track_line.append(Vector3(150.369,3.598,-43.698))
	for edge: PackedVector3Array in [shop_line,track_line]:
		for i in range(1,edge.size()):
			# N338. 철망 쪽은 흰 선도 덮개도 없이 아스팔트가 풀 밑까지 간다.
			if edge==track_line and edge[i].x>80.:
				continue
			# N362. 덮밥집에서 벽돌집 사이는 칠이 닳아 토막만 남았다.
			if edge==shop_line and edge[i-1].x<STEP_LINE and edge[i].x>46.5:
				# N365. 흰 3층집 앞은 칠이 없고 전봇대 앞에서 다시 시작한다.
				if edge[i].x>STEP_LINE:
					var start := edge[i-1].lerp(edge[i],inverse_lerp(edge[i-1].x,edge[i].x,STEP_LINE))
					span(start+Vector3.UP*.009,edge[i]+Vector3.UP*.009,.145,.012,PAINT)
				continue
			if edge==shop_line and edge[i].x<50.:
				worn_edge(edge[i-1],edge[i])
				continue
			if edge==shop_line and edge[i].x>63. and edge[i-1].x<72.:
				# N362 사진에서 잰 토막. 벽돌집 앞까지는 이어지고 차고 앞에서 부스러진다.
				for bit: Vector2 in WORN_BITS:
					var a := maxf(bit.x,edge[i-1].x)
					var b := minf(bit.y,edge[i].x)
					if b-a>.02:
						var wide := .145 if bit.y-bit.x>.42 else .075
						span(edge[i-1].lerp(edge[i],inverse_lerp(edge[i-1].x,edge[i].x,a))+Vector3.UP*.009,edge[i-1].lerp(edge[i],inverse_lerp(edge[i-1].x,edge[i].x,b))+Vector3.UP*.009,wide,.012,"b9b7ae")
				continue
			if edge==shop_line and edge[i].x>63.5 and edge[i].x<79.:
				var bits := maxi(1,roundi(edge[i-1].distance_to(edge[i])/.34))
				for k in bits:
					if (k*7+i*3)%5<3:
						span(edge[i-1].lerp(edge[i],float(k)/bits)+Vector3.UP*.009,edge[i-1].lerp(edge[i],(k+.55+.09*((k*5+i)%5))/bits)+Vector3.UP*.009,.115+.02*((k+i)%2),.012,"b9b7ae")
				continue
			if edge==shop_line and edge[i].x>118.:
				# N338~N318. 폭이 고르지 않고 몇 걸음마다 토막토막 떨어져 나간 선
				var bits := maxi(1,roundi(edge[i-1].distance_to(edge[i])/.52))
				for k in bits:
					var chip := (k*5+i*3)%7
					var gap := .30 if chip==0 else (.13 if chip in [2,5] else .02)
					span(edge[i-1].lerp(edge[i],float(k)/bits)+Vector3.UP*.009,edge[i-1].lerp(edge[i],(k+1.-gap)/bits)+Vector3.UP*.009,.105+.012*((k*3+i)%3),.012,PAINT)
				continue
			span(edge[i-1]+Vector3.UP*.009,edge[i]+Vector3.UP*.009,.145,.012,PAINT)
	# N326·N318·N311. 선로 쪽 빈자리를 나누던 닳은 흰 선
	for row: Array in [[148.7,-46.4,149.7,-44.7],[162.2,-53.1,163.,-51.6],[167.2,-55.5,167.85,-54.5]]:
		var a := Vector2(row[0],row[1])
		var b := Vector2(row[2],row[3])
		for k in 4:
			var p := a.lerp(b,k*.25)
			var q := a.lerp(b,k*.25+.21)
			span(Vector3(p.x,walker.height_at(p)+.012,p.y),Vector3(q.x,walker.height_at(q)+.012,q.y),.11,.012,PAINT)
	parking_strip()
	rail_apron(walker)
	var cracks := preload("res://world/roads/RoadCracks.gd").new()
	add_child(cracks)
	cracks.build(line)
	# N362. 덮밥집 서쪽 세 집 앞
	var west_cracks := preload("res://world/roads/RoadCracks.gd").new()
	add_child(west_cracks)
	west_cracks.shelf = .0105
	west_cracks.resin = Color("34393e")
	west_cracks.build(line,53.,79.)
	# 철망 너머 주차 공터. 선로로 갈수록 폭이 줄어드는 삼각형 땅.
	for j in 13:
		var x := 59.+j
		var depth := 5.7-.29*j
		piece(Vector3(x,2.99+.007*j,-16.85-.055*j+depth*.5),Vector3(1.001,.19,depth),"north_lot")
	# 철도 쪽 빈터는 난간 바깥에 두고 진입로와 분리한다.
	var axes := Basis(Vector3.UP,.18)
	var center := Vector3(72.7,3.08,-15.92)
	piece(center,Vector3(10.1,.17,4.67),"north_lot",axes)
	for j in 5:
		piece(center+axes*Vector3(-4.88+j*2.44,.093,0),Vector3(.081,.012,4.14),PAINT,axes)
	for j in [0,1,3]:
		var van := preload("res://world/roads/KeiVan.gd").new()
		add_child(van)
		van.build(Color(["e2e0d7","888f92","434948","505965"][j]))
		van.transform = Transform3D(axes,center+axes*Vector3(-3.66+j*2.44,.086,.04))
	park_approach(roads,walker)
	finish_parts()

# N344~N359. 철망 앞 자전거 자리까지 차도와 같은 아스팔트가 이어진다.
# 양 끝점을 공유해 굽이에서 직사각형 포장이 톱니처럼 튀어나오지 않게 한다.
func parking_strip() -> void:
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := PackedVector3Array()
	for i in range(1,line.size()-1):
		var p := line[i]
		if p.x<78. or p.x>117. or (p.x>92.4 and p.x<96.):
			previous.clear()
			continue
		var axis := (line[i+1]-line[i-1]).normalized()
		var side := Vector3.DOWN.cross(axis).normalized()
		var apron := smoothstep(97.,102.,p.x)*(1.-smoothstep(109.,115.,p.x))
		var at := p+Vector3.UP*.02
		var edge := PackedVector3Array([at+side*1.47,at+side*(4.01+1.9*apron)])
		if not previous.is_empty():
			for v in [previous[0],edge[0],edge[1],previous[0],edge[1],previous[1]]:
				# UV.y -512 는 차도 재질 표식, UV.x 는 포장 끝까지의 거리다. 철망 밑에만 흙먼지가 낀다.
				strip.set_uv(Vector2(3. if v==previous[0] or v==edge[0] else .25,-512.))
				strip.set_normal(Vector3.UP)
				strip.add_vertex(v)
		previous = edge
	var pavement := MeshInstance3D.new()
	pavement.mesh = strip.commit()
	pavement.material_override = road_material
	add_child(pavement)

# N326~N311. 옛 경계석을 걷은 자리까지 아스팔트를 잇고, 철망 밑은 흙이 낮게 내려간다.
func rail_apron(walker: Walk) -> void:
	var tar := SurfaceTool.new()
	var soil := SurfaceTool.new()
	tar.begin(Mesh.PRIMITIVE_TRIANGLES)
	soil.begin(Mesh.PRIMITIVE_TRIANGLES)
	soil.set_smooth_group(0)
	var last := []
	for i in 63:
		var x := 149.6+.5*i
		var z := -51.51-.616*(x-166.) if x>166. else -43.05-.533*(x-150.4)
		var out := Vector2(.496,.868) if x>158. else Vector2(.47,.883)
		var foot := Vector2(x,z)
		var inner := foot-out*(1.15+.35*smoothstep(176.,180.,x))
		var y := walker.height_at(inner)
		if not is_finite(y):
			y = 3.62+.0075*(x-150.)
		# 포장 끝은 풀에 먹혀 고르지 않다.
		var rag := .07*sin(x*2.9)+.05*sin(x*7.3)
		var ring := [Vector3(inner.x,y+.006,inner.y)]
		for step: Vector2 in [Vector2(.05+rag,.012),Vector2(.32+rag,-.03),Vector2(1.,-.12),Vector2(2.3,-.34)]:
			var q := foot+out*step.x
			ring.append(Vector3(q.x,y+step.y+.02*sin(x*3.7+step.x*5.),q.y))
		if last:
			for k in 4:
				var tool := tar if k==0 else soil
				for v: Vector3 in [last[k],ring[k],ring[k+1],last[k],ring[k+1],last[k+1]]:
					if k==0:
						tool.set_uv(Vector2(3. if v==last[0] or v==ring[0] else .25,-512.))
						tool.set_normal(Vector3.UP)
					tool.add_vertex(v)
		last = ring
	soil.generate_normals()
	for j in 2:
		var node := MeshInstance3D.new()
		node.name = ["RailApron","RailSoil"][j]
		node.mesh = [tar,soil][j].commit()
		if j==0:
			node.material_override = road_material
		else:
			var earth: Material = HareScans.wall("dry_soil",1.4,"40372b","6f624e",Vector2(.14,.2)) if HareScans.ready(["dry_soil"]) else super.part_material("594e3f")
			node.material_override = earth
		add_child(node)

func channel(a: Vector3,b: Vector3,i: int) -> void:
	var axis := (b-a).normalized()
	var side := axis.cross(Vector3.DOWN).normalized()
	var up := Vector3.UP
	span(a-up*.021,b-up*.021,.411,.054,"474640")
	for sign_side: float in [-1.,1.]:
		var shift := side*.185*sign_side
		span(a+shift-up*.021,b+shift-up*.021,.042,.068,"88867c")
	for j in 2:
		var start := a.lerp(b,j*.5)+axis*.008
		var end := a.lerp(b,(j+1)*.5)-axis*.008
		if i%8==3 and j==0:
			for k in 12:
				var at := start.lerp(end,(k+.5)/12.)+up*.012
				span(at-side*.16,at+side*.16,.019,.012,"74807c")
		else:
			span(start-up*.013,end-up*.013,.314,.056,"b2ae9e" if i%7 else "88867c")
			for sign_side: float in [-1.,1.]:
				var at := (start+end)*.5+side*.114*sign_side+up*.016
				span(at-axis*.041,at+axis*.041,.023,.004,"474640")

# 공원 앞 삼거리. 양쪽 길이 겹치는 넓은 포장까지는 원래 도로 중심선을 따른다.
const PARK_WEST := Vector2(-10.92,21.4)
const PARK_X := -4.62
const PARK_POSTS := [
	Vector3(-12.46,2.74,-25.63),
	Vector3(17.72,2.67,-24.42),Vector3(34.21,2.68,-23.69),Vector3(50.17,2.78,-25.29)]
const SHOP_HOOKS := [
	Vector3(-13.1,7.07,-26.7),
	Vector3(16.68,7.61,-26.34),Vector3(32.09,7.33,-25.4),Vector3(48.95,8.4,-25.9)]
var park_covers := PackedVector3Array()
var park_branch := PackedVector3Array()

func park_approach(roads: Array,walker: Walk) -> void:
	var street := PackedVector3Array()
	var side_lane := PackedVector3Array()
	for road: Dictionary in roads:
		var pts: Array = road.pts
		if pts.is_empty():
			continue
		var start := Vector2(pts[0][0],pts[0][1])
		var end := Vector2(pts[-1][0],pts[-1][1])
		if end==PARK_WEST and start==JOINS[0]:
			for p: Array in pts:
				street.append(walker.point(p))
		elif end==PARK_WEST and start==Vector2(-39.85,-19.64):
			for i in range(pts.size()-1,-1,-1):
				if pts[i][0]< -29.8:
					break
				park_branch.append(walker.point(pts[i]))
		elif start==Vector2(-11.56,23.73) and end==Vector2(-34.23,34.18):
			for p: Array in pts:
				if p[0]< -23.6:
					break
				side_lane.append(walker.point(p))
	if street.is_empty() or park_branch.is_empty() or side_lane.is_empty():
		push_error("[town] 공원 앞 삼거리 중심선 누락")
		return
	var a := shop_line[0]
	var b := track_line[0]
	park_covers.append(covers[0])
	for i in range(1,street.size()):
		var p := street[i]
		var towards := (p-street[i-1]).cross(Vector3.UP).normalized()
		var near_shop := p+towards*(2.22+.32*smoothstep(-8.,-1.,p.x))
		var near_park := p-towards*3.11
		var drain := p-towards*3.65
		if p.x< -8.:
			break
		if minf(a.x,near_shop.x)>-2.6:
			worn_edge(near_shop,a)
		else:
			crossing_edge(a,near_shop)
		crossing_edge(b,near_park)
		a = near_shop
		b = near_park
		park_covers.append(drain)
	# 공원 모퉁이는 쇠울타리를 비켜 남서쪽 도로로 접어든다.
	for v: Vector3 in [Vector3(-9.64,2.75,-17.69),Vector3(-11.05,2.74,-17.54),
			Vector3(-12.39,2.72,-17.06),Vector3(-13.56,2.71,-16.29),
			Vector3(-14.58,2.70,-15.28)]:
		park_covers.append(v)
		var next := v+(v-park_covers[-2]).cross(Vector3.UP).normalized()*.51
		paint_edge(b,next)
		b = next
	for i in range(1,park_branch.size()):
		var p := park_branch[i]
		if p.z< -16.:
			continue
		var normal := (p-park_branch[i-1]).cross(Vector3.UP).normalized()
		park_covers.append(p-normal*2.36)
	# 서북쪽 좁은 골목의 어귀. 흰 실선이 끝나고 끊긴 선이 건너며, 골목 안에는 멈춤선만 있다.
	paint_edge(a,Vector3(-11.24,2.75,-24.28))
	for dash: Array in [[-11.75,-24.47,-12.25,-24.38],[-12.73,-24.33,-13.25,-24.22],[-13.7,-24.10,-14.2,-23.95],
			[-14.62,-23.78,-15.08,-23.53],[-15.5,-23.38,-15.82,-23.08],[-16.0,-25.80,-15.42,-27.25]]:
		var from := Vector3(dash[0],2.752,dash[1])
		var to := Vector3(dash[2],2.744,dash[3])
		span(from,to,.21,.014,PAINT)
	lids(walker)
	var rim := PackedVector3Array([Vector3(-17.96,2.72,-19.57)])
	for v: Vector3 in [Vector3(-17.08,2.73,-20.88),Vector3(-16.49,2.74,-21.87),
			Vector3(-16.46,2.74,-22.47),Vector3(-16.76,2.74,-23.08),Vector3(-17.53,2.73,-23.94)]:
		rim.append(v)
	for i in range(2,side_lane.size()):
		var p := side_lane[i]
		var side := (p-side_lane[i-1]).cross(Vector3.UP).normalized()
		if p.x< -17.8:
			var edge := p-side*1.57
			rim.append(edge)
	bent_channel(rim)
	for i in range(1,rim.size()):
		var shift := (rim[i]-rim[i-1]).cross(Vector3.DOWN).normalized()*.287-Vector3.UP*.038
		span(rim[i-1]+shift,rim[i]+shift,.153,.332,"88867c")
	bent_channel(park_covers)
	park_crossing()
	# N366·N369·N370. 서쪽 끝 여섯 집 앞의 메운 금
	var way := PackedVector3Array()
	for i in range(street.size()-1,0,-1):
		way.append(street[i])
	way.append_array(line)
	var cracks := preload("res://world/roads/RoadCracks.gd").new()
	add_child(cracks)
	cracks.shelf = .0105
	cracks.bold = 1.1
	cracks.resin = Color("34383b")
	cracks.build(way,-3.,52.)

# 동쪽에서 서쪽으로 이어지는 두 선을 각자 횡단보도 경계에서 자른다.
func crossing_edge(a: Vector3,b: Vector3) -> void:
	var limit := PARK_X+1.74 if a.x>PARK_X else PARK_X-1.74
	if b.x>=PARK_X+1.74 or a.x<=PARK_X-1.74:
		paint_edge(a,b)
	elif b.x<limit and a.x>limit:
		var cut := a.lerp(b,inverse_lerp(a.x,b.x,limit))
		if limit>PARK_X:
			paint_edge(a,cut)
		else:
			paint_edge(cut,b)

## N366·N369·N370. 서쪽 끝 여섯 집 앞 흰 선. 새 칠이 남은 토막과 닳아 부스러진 토막, 지워진 자리를
## 사진 세 자리에서 잰 x 로 나눈다. [어디까지, 남은 정도]
const WEAR := [[-1.5,1.],[1.72,.35],[2.90,1.],[3.60,0.],[7.2,.62],[12.6,.45],[17.5,.72],[18.5,.95],[19.35,0.],
	[21.6,1.],[22.3,0.],[24.1,.5],[24.5,1.],[27.2,.55],[28.4,.15],[33.5,.4],[37.,.7],[41.,.5],[47.,.75]]
func worn_edge(a: Vector3,b: Vector3) -> void:
	var bits := maxi(1,ceili(a.distance_to(b)/.10))
	var start := 0
	var last := ""
	for k in bits+1:
		var tint := ""
		if k<bits:
			var x := lerpf(a.x,b.x,(k+.5)/bits)
			var left := 0.
			for row: Array in WEAR:
				if x<row[0]:
					left = row[1]
					break
			# 닳은 자리는 선이 이어진 채 잔돌 사이로 부스러지고, 군데군데만 한 뼘씩 떨어져 나간다.
			var chip := fposmod(sin(floorf(x/.27)*78.233)*437.585,1.)
			if left>=1.:
				tint = PAINT
			elif chip<left+.30 and left>0.:
				tint = "rubbed_line" if left>=.5 else "thin_line"
		if tint!=last:
			if last!="":
				span(a.lerp(b,float(start)/bits)+Vector3.UP*.009,a.lerp(b,float(k)/bits)+Vector3.UP*.009,.125 if last==PAINT else .105,.012,last)
			start = k
			last = tint

func paint_edge(a: Vector3,b: Vector3) -> void:
	span(a+Vector3.UP*.011,b+Vector3.UP*.011,.104,.014,PAINT)

## 볕이 바로 드는 큰길 전봇대는 사진처럼 푸른 잿빛으로 낮춘다.
func cool_posts(posts: Node) -> void:
	for body: MultiMeshInstance3D in posts.find_children("*","MultiMeshInstance3D",true,false):
		var skin := body.multimesh.mesh.surface_get_material(0) as ShaderMaterial
		if skin and skin.shader.resource_path.ends_with("Pole.gdshader"):
			skin.set_shader_parameter("cast",Vector3(.72,.78,.84))

## 삼거리의 둥근 맨홀과 노란 테를 두른 소화전 뚜껑
func lids(walker: Walk) -> void:
	var gear := HareStreetProps.new()
	add_child(gear)
	for row: Array in [["manhole_plain",-12.02,-23.42,1.],["manhole_plain",-8.51,-23.87,.36],["manhole_plain",-12.18,-24.88,.36],
			["manhole_plain",-14.89,-23.73,.36],["manhole_plain",-17.02,-25.27,.44],["lid_hydrant",-17.95,-25.68,1.]]:
		gear.put(row[0],Transform3D(Basis(Vector3.UP,.4).scaled(Vector3(row[3],1.,row[3])),Vector3(row[1],2.747,row[2])))
	# N369·N370. 여섯 집 앞 차도 가운데의 맨홀. 두 자리 사진에서 잰 곳이 서로 맞는다.
	var road_lids := [[23.6,-21.4,.62,.10],[33.5,-21.5,.58,-.06],[-.8,-19.1,0.,.3]]
	for row: Array in road_lids:
		gear.put("manhole_plain",Transform3D(Basis(Vector3.UP,row[3]),Vector3(row[0],walker.height_at(Vector2(row[0],row[1]))+.020,row[1])))
	gear.finish()
	# 큰 뚜껑 둘레에 네모로 때운 시멘트
	var collar := SurfaceTool.new()
	collar.begin(Mesh.PRIMITIVE_TRIANGLES)
	collar.set_material(HarePartGrain.of("cement","6b6a65"))
	for q: Vector2 in [Vector2(-12.56,-23.28),Vector2(-12.17,-23.97),Vector2(-11.47,-23.58),Vector2(-12.56,-23.28),Vector2(-11.47,-23.58),Vector2(-11.90,-22.90)]:
		collar.set_normal(Vector3.UP)
		collar.set_uv(q)
		collar.add_vertex(Vector3(q.x,2.7515,q.y))
	for row: Array in road_lids:
		var half: float = row[2]
		if half<=0.:
			continue
		var turn := Basis(Vector3.UP,row[3])
		for q: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(-1,1)]:
			var w := turn*Vector3(q.x*half,0,q.y*half*.86)+Vector3(row[0],0,row[1])
			collar.set_normal(Vector3.UP)
			collar.set_uv(Vector2(w.x,w.z))
			collar.add_vertex(Vector3(w.x,walker.height_at(Vector2(w.x,w.z))+.0195,w.z))
	var patch := MeshInstance3D.new()
	patch.mesh = collar.commit()
	add_child(patch)

func park_crossing() -> void:
	# 공원 난간 사이의 입구에서 골목을 향해 건넌다.
	var mid := Vector3(PARK_X,2.742,-20.799)
	for i in 7:
		var p := mid+Vector3(0,.012,(i-3)*.76)
		span(p+Vector3.LEFT*1.46,p+Vector3.RIGHT*1.46,.414,.014,PAINT)
	for s: float in [-1.,1.]:
		var bar := mid+Vector3(s*2.49,.012,s*1.265)
		span(bar-Vector3.BACK*1.235,bar+Vector3.BACK*1.235,.296,.015,PAINT)
		for i in 6:
			for j in 2:
				var p := mid+Vector3((i-2.5)*.3+.28,0,s*(3.15+.3*j))
				if s>0:
					p.z += .26
				piece(p,Vector3(.296,.036,.296),"ce9f44")
				for u in range(-2,3):
					for v in range(-2,3):
						piece(p+Vector3(u*.058,.021,v*.058),Vector3(.024,.007,.024),"e1b45b")


# 꺾인 곳의 두 단면을 맞댄다. 배수구가 있는 곧은 구간은 기존 쇠창살을 그대로 쓴다.
func bent_channel(points: PackedVector3Array) -> void:
	var halves := PackedVector3Array()
	for i in points.size():
		var left := (points[i]-points[maxi(0,i-1)]).cross(Vector3.DOWN).normalized()
		var right := (points[mini(i+1,points.size()-1)]-points[i]).cross(Vector3.DOWN).normalized()
		halves.append((left+right)/(1.+left.dot(right)))
	var slabs := SurfaceTool.new()
	slabs.begin(Mesh.PRIMITIVE_TRIANGLES)
	slabs.set_material(part_material("b2ae9e"))
	for i in range(1,points.size()):
		var a := points[i-1]
		var b := points[i]
		var u := halves[i-1]
		var v := halves[i]
		if u.distance_to(v)<.05 and i%8==3:
			channel(a,b,i)
			continue
		span(a-Vector3.UP*.033,b-Vector3.UP*.033,.355,.072,"474640")
		for side: float in [-.185,.185]:
			span(a+u*side-Vector3.UP*.065,b+v*side-Vector3.UP*.065,.046,.158,"88867c")
		var count := maxi(1,roundi(a.distance_to(b)/.52))
		for j in count:
			var axis := a.direction_to(b)
			var t := float(j)/count
			var end := float(j+1)/count
			var p := a.lerp(b,t)+axis*.006+Vector3.UP*.016
			var q := a.lerp(b,end)-axis*.006+Vector3.UP*.016
			var start_side := u.lerp(v,t)*.159
			var end_side := u.lerp(v,end)*.159
			slabs.set_normal(Vector3.UP)
			for at: Vector3 in [p-start_side,p+start_side,q-end_side,p+start_side,q+end_side,q-end_side]:
				slabs.add_vertex(at)
			for sign_side: float in [-1.,1.]:
				var slot := (p+q)*.5+(start_side+end_side)*.35*sign_side
				span(slot-axis*.042,slot+axis*.042,.024,.007,"474640")
	var deck := MeshInstance3D.new()
	deck.mesh = slabs.commit()
	deck.visibility_range_end = 112.
	add_child(deck)
