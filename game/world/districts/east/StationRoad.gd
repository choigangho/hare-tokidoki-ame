extends "res://world/districts/east/HighStreet.gd"
## N295·N296·N297·N293 상점가 어귀와 큰길이 만나는 자리의 바닥과 머리 위. 돌바닥과 아스팔트 사이의 긴 쇠살 덮개,
## 깨진 시멘트 테, 아스팔트의 금과 덧바른 자국, 전봇대 사이의 굵은 통신선과 고압선.
## 덮개의 선과 전선이 지나는 높이는 네 지점 사진의 방위와 올려본각으로 풀었다. 살의 간격과 두께는 추정이다.
const WEST := Vector2(245.10,-66.75)
const EAST := Vector2(253.90,-72.50)
# 길 쪽(북)으로 덮개의 폭
const WIDE := .72
const SLICE := .995
const LIFT := .030
const SEAMS := [
	[Vector2(247.64,-70.55),Vector2(245.30,-71.64),Vector2(243.24,-72.68),Vector2(242.07,-73.37),Vector2(241.69,-73.46)],
	[Vector2(247.6,-78.0),Vector2(246.14,-76.80),Vector2(245.13,-76.01),Vector2(244.20,-75.37),Vector2(242.84,-74.28),Vector2(241.69,-73.46),Vector2(240.93,-72.81),Vector2(240.27,-72.12),Vector2(239.60,-71.56)],
	[Vector2(244.01,-72.39),Vector2(243.10,-71.81),Vector2(242.29,-71.13),Vector2(241.70,-70.51)],
	[Vector2(242.67,-70.51),Vector2(242.26,-71.11),Vector2(242.02,-71.78),Vector2(242.08,-72.66)],
	[Vector2(249.78,-73.41),Vector2(247.52,-74.66),Vector2(245.87,-75.53),Vector2(245.03,-75.91)],
	[Vector2(247.21,-76.65),Vector2(248.77,-76.44),Vector2(247.93,-75.26),Vector2(247.16,-74.83)]]
const LAYER_EAST := [Vector2(249.78,-73.41),Vector2(247.52,-74.66),Vector2(245.87,-75.53),Vector2(245.03,-75.91),Vector2(246.14,-76.80),Vector2(247.6,-78.0),Vector2(251.4,-75.4)]
const LAYER_ROAD := [Vector2(247.6,-78.0),Vector2(246.14,-76.80),Vector2(245.13,-76.01),Vector2(244.20,-75.37),Vector2(242.84,-74.28),Vector2(241.69,-73.46),Vector2(240.93,-72.81),Vector2(240.27,-72.12),Vector2(239.60,-71.56),Vector2(238.6,-73.0),Vector2(246.5,-79.0)]
const LIDS := [Vector2(247.22,-76.01),Vector2(249.95,-76.50)]
const STEEL_TOP := Color(.36,.37,.365)
const MOUTH_POLE := Vector2(248.95,-63.35)
const BRIDGE_POLE := Vector2(260.1,-84.36)
const SHOP_POLE := Vector2(213.7,-49.35)
var ground: Callable
var levels := {}
var along := Vector2.ZERO
var out := Vector2.ZERO
var length := 0.
var dice := RandomNumberGenerator.new()

func build_road(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	ground = height
	dice.seed = 297
	length = WEST.distance_to(EAST)
	along = (EAST-WEST)/length
	out = Vector2(along.y,-along.x)
	if out.y>0.:
		out = -out
	grate()
	lips()
	cracks()
	stop_letters()
	lid_frame()
	var gear := HareStreetProps.new()
	gear.name = "StationWires"
	add_child(gear)
	overhead(gear)
	gear.finish()

## 덮개를 따라 a, 길 쪽으로 d 인 자리. 높이는 바닥에서 y 만큼 위다.
func spot(a: float,d: float,y := 0.) -> Vector3:
	var p := WEST+along*a+out*d
	return Vector3(p.x,smooth_level(a)+y,p.y)

# 보행 지도의 잔 턱을 따라 덮개가 울퉁불퉁해지지 않도록 1 m 마다 잰 높이를 잇는다.
func smooth_level(a: float) -> float:
	var k := clampf(a/length,0.,1.)*9.
	var i := mini(floori(k),8)
	return lerpf(mark_level(i),mark_level(i+1),k-i)

func mark_level(i: int) -> float:
	if not levels.has(i):
		var cache := {}
		var p := WEST+along*length*i/9.+out*WIDE*.5
		levels[i] = crown(p,ground,cache)
	return levels[i]

func plate(tool: SurfaceTool,a: Vector3,b_at: Vector3,c: Vector3,d: Vector3,normal: Vector3,tint: Color) -> void:
	# 시계 방향이 앞면이다.
	var turn := [a,b_at,c,a,c,d]
	if (b_at-a).cross(c-a).dot(normal)>0.:
		turn = [a,c,b_at,a,d,c]
	for p: Vector3 in turn:
		tool.set_normal(normal)
		tool.set_color(tint)
		tool.add_vertex(p)

# 납작한 쇠막대. 윗면과 양 옆면만 있다.
func flat_bar(tool: SurfaceTool,a: Vector2,c: Vector2,wide: float,top: float,deep: float,tint: Color) -> void:
	var go := (c-a).normalized()
	var side := Vector2(-go.y,go.x)*wide*.5
	var ends := []
	for p: Vector2 in [a-side,a+side,c+side,c-side]:
		ends.append(spot(p.x,p.y,top))
	var down := Vector3.UP*deep
	plate(tool,ends[0],ends[1],ends[2],ends[3],Vector3.UP,tint)
	var face_out: Vector3 = (ends[1]-ends[0]).normalized()
	plate(tool,ends[1],ends[2],ends[2]-down,ends[1]-down,face_out,tint*.55)
	plate(tool,ends[3],ends[0],ends[0]-down,ends[3]-down,-face_out,tint*.55)

func grate() -> void:
	var pit := SurfaceTool.new()
	pit.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steel := SurfaceTool.new()
	steel.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := floori(length/SLICE)
	for i in 18:
		var a := length*i/18.
		var c := length*(i+1.)/18.
		plate(pit,spot(a,0.,.004),spot(c,0.,.004),spot(c,WIDE,.004),spot(a,WIDE,.004),Vector3.UP,Color.WHITE)
	for i in count:
		var a := length*i/count+.006
		var c := length*(i+1.)/count-.006
		# 판마다 닳고 녹슨 정도가 다르다. 차가 밟는 가운데는 더 반들거린다.
		var tint := STEEL_TOP*dice.randf_range(.80,1.12)
		if dice.randf()<.18:
			tint = tint.lerp(Color(.27,.19,.13),.34)
		tint.a = 1.
		var sit := LIFT+dice.randf_range(-.003,.003)
		for d: float in [.012,WIDE-.012]:
			flat_bar(steel,Vector2(a,d),Vector2(c,d),.024,sit,.026,tint*.92)
		for e: float in [a+.006,c-.006]:
			flat_bar(steel,Vector2(e,.02),Vector2(e,WIDE-.02),.012,sit,.026,tint*.9)
		# 길을 가로지르는 촘촘한 살과 그 위를 잇는 가는 봉
		var rows := roundi((c-a)/.034)
		for k in range(1,rows):
			var x := lerpf(a,c,float(k)/rows)
			flat_bar(steel,Vector2(x,.024),Vector2(x,WIDE-.024),.0085,sit-.002,.024,tint*dice.randf_range(.86,1.08))
		for k in range(1,8):
			var d := WIDE*k/8.
			flat_bar(steel,Vector2(a+.01,d),Vector2(c-.01,d),.0095,sit+.0005,.007,tint*1.08)
	joint(steel)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(.012,.012,.012)
	dark.roughness = 1.
	show_mesh("GratePit",pit,dark)
	var iron := StandardMaterial3D.new()
	iron.vertex_color_use_as_albedo = true
	iron.metallic = .35
	iron.roughness = .52
	show_mesh("Grate",steel,iron)

# 넓은 덮개 끝에서 본통을 가로지르는 좁은 배수로(StreetMouth.gd GUTTER)로 이어지는 사다리꼴 미끄럼막이 철판(N297 H270·H315)
const JOINT := [Vector2(253.90,-72.50),Vector2(252.78,-72.63),Vector2(252.72,-73.47),Vector2(253.70,-73.88)]
func joint(steel: SurfaceTool) -> void:
	var ring := PackedVector2Array()
	for p: Vector2 in JOINT:
		ring.append(Vector2((p-WEST).dot(along),(p-WEST).dot(out)))
	var tint := STEEL_TOP*.66
	tint.a = 1.
	var top := []
	var cache := {}
	var rise := 0.
	for i in 4:
		var p := ring[i]
		# 배수로 쪽은 돌바닥이 조금 높다. 판이 그 밑에 묻히지 않게 가장 높은 데에 맞춘다.
		rise = maxf(rise,crown(JOINT[i],ground,cache)-smooth_level(p.x))
	for p in ring:
		top.append(spot(p.x,p.y,LIFT+.004+rise))
	plate(steel,top[0],top[3],top[2],top[1],Vector3.UP,tint)
	for i in 4:
		flat_bar(steel,ring[i],ring[(i+1)%4],.016,LIFT+.007+rise,.036+rise,tint*.8)
	# 엇갈린 돋을무늬
	var box := Rect2(ring[0],Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	for i in ceili(box.size.x/.05):
		for j in ceili(box.size.y/.05):
			var c := box.position+Vector2(i+.5,j+.5)*.05
			if not Geometry2D.is_point_in_polygon(c,ring):
				continue
			var half := Vector2(.017,.017 if (i+j)%2 else -.017)
			flat_bar(steel,c-half,c+half,.008,LIFT+.0085+rise,.006,tint*1.22)

func show_mesh(title: String,tool: SurfaceTool,mat: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# 덮개 양쪽의 시멘트 테. 돌바닥 쪽은 가늘고 길 쪽은 차바퀴에 깨져 들쭉날쭉하다(N295 H225·H315).
func lips() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.seed = 295
	noise.frequency = 1.6
	noise.fractal_octaves = 4
	for item: Array in [[0.,-1.,.030,.012],[WIDE,1.,.040,.050]]:
		var last := []
		var steps := ceili(length/.045)
		for i in steps+1:
			var a := length*i/steps
			# 깨진 데는 몇 군데만 크게 파이고 나머지는 가늘게 이어진다.
			var ragged := maxf(0.,noise.get_noise_2d(a*.55,(item[1] as float)*9.)-.02)
			var chip := noise.get_noise_2d(a*4.7,(item[1] as float)*31.)
			var reach := maxf(.012,(item[2] as float)*(1.+.9*chip)+(item[3] as float)*ragged*(3.2+2.4*chip))
			var from: float = item[0]
			var sign_out: float = item[1]
			var row := [spot(a,from,LIFT-.004),spot(a,from+sign_out*reach*.8,LIFT-.007),spot(a,from+sign_out*reach,-.004)]
			var tone := Color(.118,.121,.125)*(1.+.5*noise.get_noise_2d(a*3.3,77.))
			tone.a = 1.
			if last:
				for k in 2:
					var normal := Vector3.UP if k==0 else Vector3(out.x*sign_out,.7,out.y*sign_out).normalized()
					plate(tool,last[k],row[k],row[k+1],last[k+1],normal,tone if k==0 else tone*.6)
			last = row
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = grain
	mat.albedo_color = Color(1.35,1.38,1.45)
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE*.9
	mat.roughness = .95
	show_mesh("GrateLips",tool,mat)

# --- 아스팔트 -------------------------------------------------------------
# 차가 드나드는 어귀의 금(N295 H270·H315, N282 H180). x 는 덮개를 따라, y 는 길 쪽으로 간 거리다.
func road_spot(p: Vector2,y: float) -> Vector3:
	var q := WEST+along*p.x+out*p.y
	var cache := {}
	var h := level(q,ground,cache)
	return Vector3(q.x,h+y,q.y)

func ribbon(tool: SurfaceTool,points: PackedVector2Array,wide: float,lift: float,tint: Color,tail := .15) -> void:
	var last := []
	var thick := .8
	for i in points.size():
		var side := (points[mini(points.size()-1,i+1)]-points[maxi(0,i-1)]).orthogonal().normalized()
		var end := minf(i,points.size()-1-i)
		thick = lerpf(thick,.4+.9*dice.randf(),.3)
		var w := wide*thick*clampf(end/3.,tail,1.)
		var row := [road_spot(points[i]-side*w*.5,lift),road_spot(points[i]+side*w*.5,lift)]
		if last:
			plate(tool,last[0],row[0],row[1],last[1],Vector3.UP,tint)
		last = row

# tail 은 양 끝이 가늘어지는 정도. 이어진 금의 마디에서는 1 에 가깝게 두어 끊겨 보이지 않게 한다.
func crack(tool: SurfaceTool,from: Vector2,to: Vector2,wide: float,lift: float,fork := .05,sway := .06,tail := .15) -> void:
	var count := maxi(3,ceili(from.distance_to(to)/.09))
	var side := (to-from).orthogonal().normalized()
	var points := PackedVector2Array()
	var drift := 0.
	for i in count+1:
		var t := float(i)/count
		drift = drift*.86+dice.randf_range(-sway,sway)*.6
		var p := from.lerp(to,t)+side*drift*sin(PI*clampf(t,.04,.96))*1.6
		points.append(p)
		if dice.randf()<fork and i>2 and i<count-2:
			var go := (to-from).normalized().rotated((1. if dice.randf()<.5 else -1.)*dice.randf_range(.6,1.4))
			crack(tool,p,p+go*dice.randf_range(.2,.9),wide*.6,lift,0.,sway)
	ribbon(tool,points,wide,lift,Color.WHITE,tail)

func cracks() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 바위 단 모서리에서 어귀를 가로질러 곧게 이어진 두 줄과, 그 사이를 잇는 줄
	for run: Array in [[Vector2(1.2,1.05),Vector2(8.6,1.75),.020],[Vector2(.3,2.5),Vector2(7.6,3.6),.017],[Vector2(-.6,4.3),Vector2(9.0,5.4),.014],
			[Vector2(2.1,.85),Vector2(2.7,4.7),.017],[Vector2(4.9,.9),Vector2(5.3,3.3),.014],[Vector2(6.9,1.6),Vector2(7.6,5.2),.015],[Vector2(3.4,2.9),Vector2(6.2,1.5),.011]]:
		crack(tool,run[0],run[1],run[2],.019,.05)
	# 바위 화단 모서리 앞에서 만나 차도로 번지는 금(N282 H180)
	for line: Array in [[.017,Vector2(2.21,5.15),Vector2(1.52,6.42),Vector2(1.06,7.37),Vector2(-.21,7.36),Vector2(-1.13,7.28)],
			[.013,Vector2(-.03,4.86),Vector2(.31,6.34),Vector2(.80,6.89),Vector2(1.06,7.37)],
			[.011,Vector2(2.09,5.69),Vector2(1.46,5.59),Vector2(.78,5.47),Vector2(.06,5.30)],[.012,Vector2(1.06,7.37),Vector2(1.73,7.45),Vector2(2.78,7.92)]]:
		for i in range(2,line.size()):
			crack(tool,line[i-1],line[i],float(line[0])*1.9,.019,.06,.06,.8)
	var seal := StandardMaterial3D.new()
	seal.albedo_color = Color(.0065,.0065,.007)
	seal.roughness = 1.
	# 비스듬히 볼 때 하늘이 비쳐 누렇게 뜨지 않게 한다.
	seal.metallic_specular = 0.
	# 어귀 앞 차도를 가로지르는 이음매와 거기서 갈라진 금(N282 H135)
	for line: Array in SEAMS:
		for i in line.size()-1:
			crack(tool,in_frame(line[i]),in_frame(line[i+1]),.052,.020,.07,.035,.8)
	show_mesh("MouthCracks",tool,seal)
	new_layer()
	var gear := HareStreetProps.new()
	gear.name = "MouthLids"
	add_child(gear)
	for q: Vector2 in LIDS:
		gear.put("manhole_plain",Transform3D(Basis(Vector3.UP,.6)*.72,road_spot(in_frame(q),.016)))
	gear.finish()
	# 때와 기름이 앉아 거의 검어진 쇠(N282 H135)
	var film := SurfaceTool.new()
	film.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Vector2 in LIDS:
		var core := in_frame(q)
		for k in 28:
			var a := road_spot(core+Vector2.from_angle(TAU*k/28.)*.25,.036)
			var c := road_spot(core+Vector2.from_angle(TAU*(k+1)/28.)*.25,.036)
			plate(film,road_spot(core,.036),a,c,c,Vector3.UP,Color.WHITE)
	var soot := StandardMaterial3D.new()
	soot.albedo_color = Color(.012,.011,.010,.68)
	soot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soot.roughness = .6
	soot.cull_mode = BaseMaterial3D.CULL_DISABLED
	show_mesh("MouthLidSoot",film,soot)

func in_frame(q: Vector2) -> Vector2:
	return Vector2((q-WEST).dot(along),(q-WEST).dot(out))

# 나중에 덧깐 자리는 둘레보다 조금 짙다. 이음매를 경계로 얇은 그늘 한 겹을 깐다(N282 H135).
func new_layer() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for item: Array in [[LAYER_EAST,.15],[LAYER_ROAD,.10]]:
		var ring := PackedVector2Array(item[0])
		var box := Rect2(ring[0],Vector2.ZERO)
		for q in ring:
			box = box.expand(q)
		var x := floorf(box.position.x)
		while x<box.end.x:
			var y := floorf(box.position.y)
			while y<box.end.y:
				for part: PackedVector2Array in Geometry2D.intersect_polygons(PackedVector2Array([Vector2(x,y),Vector2(x+.5,y),Vector2(x+.5,y+.5),Vector2(x,y+.5)]),ring):
					var tri := Geometry2D.triangulate_polygon(part)
					for k in range(0,tri.size(),3):
						var p: Array[Vector3] = []
						for m in 3:
							p.append(road_spot(in_frame(part[tri[k+m]]),.0125))
						if (p[1]-p[0]).cross(p[2]-p[0]).y>0.:
							p.reverse()
						for v in p:
							tool.set_normal(Vector3.UP)
							tool.set_color(Color(.01,.01,.012,item[1]))
							tool.add_vertex(v)
				y += .5
			x += .5
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = .95
	show_mesh("MouthLayer",tool,mat)

# 상점가에서 나오는 차가 읽는 止まれ. 글자 밑이 덮개를 보고 서에서 동으로 놓였다. 앞의 정지선은 반쯤 지워졌다(N296 H090, N295 H270).
func stop_letters() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/WornLetters.gdshader")
	paint.set_shader_parameter("worn",.45)
	var mark := preload("res://world/roads/StopMark.gd").new()
	mark.name = "StopLetters"
	add_child(mark)
	mark.stand(Vector3.ZERO,Vector3(-out.x,0,-out.y))
	var height := func(q: Vector2) -> float: return level(q,ground,{})
	for j in 3:
		mark.paint_glyph("止まれ"[j],road_spot(Vector2(2.05+j*1.36,1.86),0.),paint,height)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		var a := lerpf(.6,5.6,i/14.)
		var c := lerpf(.6,5.6,(i+1)/14.)
		plate(tool,road_spot(Vector2(a,3.62),.017),road_spot(Vector2(c,3.62),.017),road_spot(Vector2(c,3.92),.017),road_spot(Vector2(a,3.92),.017),Vector3.UP,Color.WHITE)
	var line := paint.duplicate() as ShaderMaterial
	line.set_shader_parameter("worn",.58)
	show_mesh("StopLine",tool,line)

# 빵집 앞 돌바닥에 끼운 네모 뚜껑. 뚜껑도 같은 돌이라 둘레의 가는 쇠테만 보인다(N295 H180, N297 H270).
func lid_frame() -> void:
	const AT := Vector2(250.72,-66.80)
	const HALF := Vector2(.34,.29)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := ALONG
	var v := Vector2(-u.y,u.x)
	var cache := {}
	var y := crown(AT,ground,cache)+.0275
	for side: Array in [[u,v,HALF.x,HALF.y],[v,u,HALF.y,HALF.x]]:
		for s: float in [-1.,1.]:
			var go: Vector2 = side[0]
			var over: Vector2 = side[1]
			var mid := AT+over*s*(side[3] as float)
			var ends := []
			for k: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				var p := mid+go*k.x*((side[2] as float)+.011)+over*k.y*.011
				ends.append(Vector3(p.x,y,p.y))
			plate(tool,ends[0],ends[1],ends[2],ends[3],Vector3.UP,Color.WHITE)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(.36,.34,.31)
	iron.roughness = .7
	show_mesh("LidFrame",tool,iron)

# --- 머리 위 ------------------------------------------------------------------
func pole_top(flat: Vector2,y: float) -> Vector3:
	var cache := {}
	return Vector3(flat.x,level(flat,ground,cache)+y,flat.y)

## 받침줄에 가는 줄로 칭칭 묶은 통신선. 처진 만큼 받침줄도 함께 처진다.
func lashed(gear: Node3D,a: Vector3,c: Vector3,sag: float,wide: float) -> void:
	gear.wire(a+Vector3.UP*.07,c+Vector3.UP*.07,sag,.012)
	gear.wire(a,c,sag,wide)
	var side := (c-a).cross(Vector3.UP).normalized()
	gear.wire(a+side*.045-Vector3.UP*.02,c+side*.045-Vector3.UP*.02,sag*1.03,wide*.55)

func overhead(gear: Node3D) -> void:
	# 과일 가게 앞 전봇대에서 은행 옆 전봇대로 가는 고압선 셋과 그 밑의 통신선(N293 H225, N295 H225)
	var road := (MOUTH_POLE-SHOP_POLE).normalized()
	var side := Vector3(-road.y,0,road.x)
	for k: float in [-.8,-.4,.8]:
		gear.wire(pole_top(SHOP_POLE,9.75)+side*k,pole_top(MOUTH_POLE,14.02)+side*k,.55,.017)
	for k: float in [-.4,.4]:
		gear.wire(pole_top(SHOP_POLE,8.75)+side*k,pole_top(MOUTH_POLE,12.82)+side*k,.70,.016)
	lashed(gear,pole_top(SHOP_POLE,6.4)+side*.2,pole_top(MOUTH_POLE,6.9)+side*.2,.75,.036)
	gear.wire(pole_top(SHOP_POLE,5.9)+side*.2,pole_top(MOUTH_POLE,6.3)+side*.2,.95,.024)
	# 큰길 위를 비스듬히 가로질러 육교 계단 옆 나무 전봇대로 가는 굵은 두 줄
	lashed(gear,pole_top(SHOP_POLE,8.0),pole_top(BRIDGE_POLE,8.7),1.15,.044)
	lashed(gear,pole_top(SHOP_POLE,7.35),pole_top(BRIDGE_POLE,8.0),1.30,.040)
	# 은행 옆 전봇대에서 나무 전봇대로 이어지는 통신선
	# 낮게 걸면 아케이드 박공과 천장을 뚫는다. 용마루(9.25 m) 위로 넘긴다.
	lashed(gear,pole_top(MOUTH_POLE,10.3),pole_top(BRIDGE_POLE,10.1),.12,.034)
