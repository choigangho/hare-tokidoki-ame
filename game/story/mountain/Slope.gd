class_name HareSlope extends Node3D
## 새벽 산비탈. 운전 장면이 차를 세우는 갓길(HareStoryRoad)의 왼쪽 산이다. 길은 없다.
## 옹벽이 끊긴 데서 얕은 골이 굽어 오르고 그 끝에 둔덕진 빈터가 있다. 골 바닥도 조릿대와 덤불로 덮여 있고,
## 양옆이 가팔라지는 것과 나무 사이가 트이는 것만으로 갈 데를 알게 한다.
const WIDE := Vector2(-30,30)
const DEEP := Vector2(-60,16)
const GRID := .4
const TOP := 12.
## 빈터 한가운데
const REST := Vector2(0,-43.6)
## 골이 굽어 오르는 줄. 땅과 나무를 놓을 때만 쓰고 눈에는 보이지 않는다.
const HOLLOW: Array[Vector2] = [Vector2(.2,-7.6),Vector2(-1.4,-12.),Vector2(-5.2,-16.5),Vector2(-6.6,-21.5),Vector2(-2.6,-26.3),Vector2(3.2,-30.8),Vector2(3.2,-36.5),Vector2(.4,-39.8),Vector2(0,-41.6)]
## 차가 선 자리. 도로를 여기에 맞춰 놓는다.
const CAR := Vector3(5.7,.02,-4.95)
## 도로 건너 골짜기 쪽 비탈의 단면(z, 높이). HareStoryRoad 의 길섶과 같다.
const VALLEY := [Vector2(3.65,0),Vector2(5.,.03),Vector2(7.4,-1.),Vector2(14.4,-6.),Vector2(30.4,-17.)]
var big := FastNoiseLite.new()
var small := FastNoiseLite.new()
var dice := RandomNumberGenerator.new()
var line := PackedVector2Array()
var level := PackedFloat32Array()
var across := 0
var along := 0
var heights := PackedFloat32Array()
var form := HareForm.new()
var grove: HareGrove
var soil: ShaderMaterial
var spots: Array[Vector3] = []
## 비워 두는 땅(빈터의 파는 자리)
var gap := Rect2()
var thicket: ShaderMaterial
## 아직 서 있는 조릿대. 한 칸(1m)마다 [자리, 묶음들, 번호]
var stalks := {}

func build(open: Rect2) -> void:
	gap = open
	dice.seed = 20261227
	big.seed = 3
	big.frequency = .075
	big.fractal_octaves = 3
	small.seed = 9
	small.frequency = .5
	small.fractal_octaves = 2
	var bend := Curve2D.new()
	for i in range(HOLLOW.size()):
		var a := HOLLOW[maxi(i-1,0)]
		var b := HOLLOW[mini(i+1,HOLLOW.size()-1)]
		bend.add_point(HOLLOW[i],(a-b)*.17,(b-a)*.17)
	line = bend.tessellate(3,6.)
	for p in line:
		level.append(rise(p.x,p.y))
	across = roundi((WIDE.y-WIDE.x)/GRID)
	along = roundi((DEEP.y-DEEP.x)/GRID)
	for k in range(along+1):
		for i in range(across+1):
			heights.append(shape(WIDE.x+i*GRID,DEEP.x+k*GRID))
	soil = ShaderMaterial.new()
	soil.shader = preload("Soil.gdshader")
	add_child(form)
	lay()
	verge_solids()
	roots()
	wood()
	bamboo_grass()
	form.pour()
	fence()
	hills()

# --- 땅의 모양 ---

static func seat_of_car() -> Transform3D:
	return Transform3D(Basis(Vector3.UP,-PI/2.),CAR)

## 다른 장면이 이 산을 제 도로 옆에 놓을 때의 자리
static func seat(road: HareStoryRoad) -> Transform3D:
	return road.global_transform*road.parked()*seat_of_car().affine_inverse()

## 옹벽 밑동의 z. 갓길에서는 산 쪽으로 물러난다.
func verge(x: float) -> float:
	return -4.55-4.2*HareStoryRoad.bay(x-CAR.x+HareStoryRoad.PARK.x)

## 옹벽이 끊긴 정도. 1이면 옹벽 없이 비탈이 갓길로 곧장 이어진다.
func gate(x: float) -> float:
	return HareStoryRoad.gate(x-CAR.x+HareStoryRoad.PARK.x)

func rise(x: float,z: float) -> float:
	var deep := verge(x)-z+.3
	if deep<=0.:
		return 0.
	var t := deep/30.
	var h := TOP*(t*.82+.18*(1.-pow(1.-t,3.))) if t<1. else TOP
	return h+maxf(0.,-49.-z)*.5

func shape(x: float,z: float) -> float:
	if z>VALLEY[0].x:
		for i in range(VALLEY.size()-1):
			if z<=VALLEY[i+1].x:
				return remap(z,VALLEY[i].x,VALLEY[i+1].x,VALLEY[i].y,VALLEY[i+1].y)
		return VALLEY[-1].y
	var deep := verge(x)-z
	var open := gate(x)
	if deep<.4 and open<.9:
		return -.3
	if deep<-.3:
		return -.03
	var p := Vector2(x,z)
	var near := INF
	var height_there := 0.
	for i in range(line.size()-1):
		var q := Geometry2D.get_closest_point_to_segment(p,line[i],line[i+1])
		var d := q.distance_to(p)
		if d<near:
			near = d
			height_there = lerpf(level[i],level[i+1],q.distance_to(line[i])/maxf(line[i].distance_to(line[i+1]),.01))
	var free := smoothstep(0.,4.,deep)
	var clearing := smoothstep(7.5,3.8,Vector2((x-REST.x)*.8,z-REST.y).length())
	var h := rise(x,z)
	# 옹벽 위에서 이어지는 가파른 산. 골은 그 사이를 파고든다.
	var steep := lerpf(2.88,.02,open)+.85*maxf(deep-.55,0.)
	h += (clampf(steep-h,0.,6.5))*smoothstep(3.2,13.,near)*(1.-clearing)
	h = lerpf(h,steep,maxf(smoothstep(20.,29.,absf(x)),(1.-open)*smoothstep(9.,1.,deep)))
	h += big.get_noise_2d(x,z)*2.2*free*(1.-clearing)
	h = lerpf(h,height_there,smoothstep(2.4,.4,near)*(1.-clearing)*.75*smoothstep(-8.,-10.,z))
	# 빈터는 가운데가 지붕처럼 조금 솟았다.
	h = lerpf(h,TOP+.3-minf(absf(z-REST.y),3.2)*.18-maxf(0.,absf(x-REST.x)-3.6)*.06,clearing)
	var rough := small.get_noise_2d(x,z)*.17+small.get_noise_2d(x*2.4+40.,z*2.4)*.07
	return h+rough*free*lerpf(1.,.42,clearing)

func ground(x: float,z: float) -> float:
	var u := clampf((x-WIDE.x)/GRID,0.,across-.001)
	var v := clampf((z-DEEP.x)/GRID,0.,along-.001)
	var i := int(u)
	var k := int(v)
	u -= i
	v -= k
	var a := heights[k*(across+1)+i]
	var b := heights[k*(across+1)+i+1]
	var c := heights[(k+1)*(across+1)+i]
	var d := heights[(k+1)*(across+1)+i+1]
	return a+(b-a)*u+(d-b)*v if u>=v else a+(d-c)*u+(c-a)*v

func away(p: Vector2) -> float:
	var best := INF
	for i in range(line.size()-1):
		best = minf(best,p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,line[i],line[i+1])))
	return sqrt(best)

func lay() -> void:
	var at := PackedVector3Array()
	var normals := PackedVector3Array()
	var tints := PackedColorArray()
	var order := PackedInt32Array()
	for k in range(along+1):
		for i in range(across+1):
			var n := k*(across+1)+i
			var p := Vector2(WIDE.x+i*GRID,DEEP.x+k*GRID)
			at.append(Vector3(p.x,heights[n],p.y))
			var x := heights[k*(across+1)+maxi(i-1,0)]-heights[k*(across+1)+mini(i+1,across)]
			var z := heights[maxi(k-1,0)*(across+1)+i]-heights[mini(k+1,along)*(across+1)+i]
			normals.append(Vector3(x/(GRID*2.),1.,z/(GRID*2.)).normalized())
			tints.append(Color(0.,smoothstep(.62,1.3,Vector2(x,z).length()/(GRID*2.))*.5,clampf(big.get_noise_2d(p.x*2.,p.y*2.+90.)+.35,0.,1.)))
	for k in range(along):
		for i in range(across):
			var middle := Vector2(WIDE.x+(i+.5)*GRID,DEEP.x+(k+.5)*GRID)
			# 도로와 그 건너는 HareStoryRoad 가 그린다.
			if gap.has_point(middle) or middle.y>verge(middle.x)+.5:
				continue
			var n := k*(across+1)+i
			order.append_array([n,n+1,n+across+2,n,n+across+2,n+across+1])
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = at
	parts[Mesh.ARRAY_NORMAL] = normals
	parts[Mesh.ARRAY_COLOR] = tints
	parts[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
	var shown := MeshInstance3D.new()
	shown.name = "Land"
	shown.mesh = mesh
	shown.material_override = soil
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(shown)
	add_child(HareForm.body_of(mesh.get_faces(),"dirt"))

# --- 도로와 갓길에서 발과 몸이 닿는 면. 보이는 것은 HareStoryRoad 가 만든다. ---

func verge_solids() -> void:
	wall_off(Vector3(WIDE.x,-.5,-2.9),Vector3(WIDE.y,.02,4.4),"asphalt")
	wall_off(Vector3(WIDE.x,-.5,-9.4),Vector3(WIDE.y,.025,-2.9),"gravel")
	wall_off(Vector3(WIDE.x,-.5,4.16),Vector3(WIDE.y,.9,4.4),"metal")
	var x := WIDE.x
	while x<WIDE.y:
		var high := 2.9*(1.-gate(x+.5))
		if high>.1:
			var z := (verge(x)+verge(x+1.))*.5
			wall_off(Vector3(x,-.3,z-.7),Vector3(x+1.,high,z-.18),"stone")
		x += 1.

func wall_off(from: Vector3,to: Vector3,surface := "") -> void:
	var solid := StaticBody3D.new()
	if surface:
		solid.set_meta("surface",surface)
	solid.position = (from+to)*.5
	var shape := BoxShape3D.new()
	shape.size = to-from
	var holder := CollisionShape3D.new()
	holder.shape = shape
	solid.add_child(holder)
	add_child(solid)

# --- 골을 가로지르는 뿌리, 쓰러진 나무 ---

func roots() -> void:
	for spot: Array in [[10.,1.],[17.5,-1.],[26.,1.],[33.,1.],[37.5,-1.]]:
		var at := on_hollow(spot[0])
		var way := (on_hollow(spot[0]+.5)-at).normalized()
		var side := Vector2(-way.y,way.x)*float(spot[1])
		for n in range(3):
			var points := PackedVector3Array()
			var thick := PackedFloat32Array()
			var bent := dice.randf_range(-.3,.3)
			for i in range(9):
				var t := i/8.
				var p := at-side*(1.5-t*2.9)+way*(n*.34+bent*sin(t*3.)+dice.randf_range(-.05,.05))
				points.append(Vector3(p.x,ground(p.x,p.y)+lerpf(.05,-.06,t)+.03*sin(t*9.+n),p.y))
				thick.append(lerpf(.085,.022,t)*(1. if n==0 else .7))
			form.root("bark",points,thick)
	# 반쯤 묻힌 통나무. 넘어서 끌고 간다.
	var at := on_hollow(22.)
	var way := (on_hollow(22.5)-at).normalized()
	var side := Vector2(-way.y,way.x).rotated(.25)
	var points := PackedVector3Array()
	var thick := PackedFloat32Array()
	for i in range(9):
		var p := at+side*(i/8.*5.2-2.2)
		points.append(Vector3(p.x,maxf(ground(p.x,p.y),ground(at.x,at.y)-.1)-.03,p.y))
		thick.append(.13-.004*i)
	form.root("bark",points,thick)

func on_hollow(far: float) -> Vector2:
	for i in range(line.size()-1):
		var step := line[i].distance_to(line[i+1])
		if far<=step:
			return line[i].lerp(line[i+1],far/step)
		far -= step
	return line[-1]

# --- 숲. 모형은 신사 뒤 숲(HareGrove)의 것을 쓴다. ---

func wood() -> void:
	grove = HareGrove.new()
	add_child(grove)
	var ready := HareGrove.ready()
	if ready:
		for key: Array in [["fallen","forest/floor_Color.png",false],["fallen_way","forest/floor_Normal.png",true],["moss","forest/moss_Color.png",false],
				["earth","cc0/Ground037/Ground037_1K-JPG_Color.jpg",false],["earth_way","cc0/Ground037/Ground037_1K-JPG_NormalGL.jpg",true]]:
			soil.set_shader_parameter(key[0],grove.picture(key[1],key[2]))
	var lots := {}
	# [수, 골 바닥에서 떨어진 거리, 서로 떨어진 거리, 줄기 반지름, 종류]
	for rule: Array in [[185,1.15,2.3,.3,["sugi0","sugi1","sugi2"]],[18,1.6,2.4,.2,["shii0","shii1"]],[80,1.8,1.,.05,["young0","young1"]]]:
		var made := 0
		for n in range(5000):
			if made>=rule[0]:
				break
			var p := Vector2(dice.randf_range(-28,28),dice.randf_range(-58,13.5))
			var far := away(p)
			if far<rule[1] or not roomy(p,rule[2]) or p.distance_to(REST)<4.9 or (p.y>verge(p.x)-1.3 and p.y<5.6) or (p.y>5. and made%4):
				continue
			var size := dice.randf_range(.72,1.15)
			spots.append(Vector3(p.x,p.y,rule[2]*.5))
			var which: String = rule[4][dice.randi()%(rule[4] as Array).size()]
			var stand := Transform3D(Basis.from_euler(Vector3(dice.randf_range(-.03,.03),dice.randf()*TAU,dice.randf_range(-.03,.03))).scaled(Vector3.ONE*size),Vector3(p.x,ground(p.x,p.y)-.06,p.y))
			lots.get_or_add(which,[] as Array[Transform3D]).append(stand)
			stem(stand.origin,float(rule[3])*size)
			made += 1
	for rule: Array in [["fern",420,.2,3],["shrub",150,1.5,2],["tuft",420,.3,3],["litter",420,.5,3],["twigs",60,.7,2],["stone",30,1.1,3]]:
		var kind: String = rule[0]
		var made := 0
		for n in range(6000):
			if made>=rule[1]:
				break
			var p := Vector2(dice.randf_range(-24,24),dice.randf_range(-56,8))
			var far := away(p)
			if far<rule[2] or far>13. or p.y>verge(p.x)-.5 and p.y<5. or gap.grow(.35 if kind in ["litter","twigs","tuft"] else .9).has_point(p):
				continue
			if dice.randf()>exp(-maxf(far-4.,0.)/7.):
				continue
			var size := dice.randf_range(.75,1.35)*(dice.randf_range(.4,1.2) if kind=="stone" else 1.)
			# 골 바닥의 떨기는 낮다. 눈앞을 막지 않고 헤치고 갈 만하다.
			if kind=="shrub":
				size *= lerpf(.45,1.,smoothstep(.8,2.6,far))
			var slope := Vector3(ground(p.x-.3,p.y)-ground(p.x+.3,p.y),.6,ground(p.x,p.y-.3)-ground(p.x,p.y+.3)).normalized()
			var up := Vector3.UP.slerp(slope,.95 if kind in ["litter","twigs","stone"] else .35)
			var x := up.cross(Vector3.FORWARD.rotated(Vector3.UP,dice.randf()*TAU)).normalized()
			lots.get_or_add(kind+str(dice.randi()%int(rule[3])),[] as Array[Transform3D]).append(Transform3D(Basis(x,up,x.cross(up))*size,Vector3(p.x,ground(p.x,p.y)+.015,p.y)))
			made += 1
	if ready:
		for kind: String in lots:
			plant(kind,lots[kind])

# 산 바닥을 덮은 조릿대. 골 바닥에서는 무릎께, 비탈로 갈수록 허리를 넘는다.
func bamboo_grass() -> void:
	thicket = ShaderMaterial.new()
	thicket.shader = preload("Thicket.gdshader")
	var cells := {}
	for n in range(15000):
		var p := Vector2(dice.randf_range(-20,20),dice.randf_range(-54,-6.5))
		if n%5<2:
			p = on_hollow(dice.randf_range(0.,38.))+Vector2(dice.randf_range(-3.2,3.2),dice.randf_range(-1.,1.))
		var far := away(p)
		if p.y>verge(p.x)-.35 or p.y>verge(p.x)-1. and gate(p.x)<.5 or p.distance_to(REST)<4.3 or gap.grow(.5).has_point(p):
			continue
		var thick := smoothstep(-.72,-.3,big.get_noise_2d(p.x*2.3+50.,p.y*2.3))*exp(-maxf(far-5.,0.)/5.)
		if dice.randf()>thick:
			continue
		var size := dice.randf_range(.8,1.15)*lerpf(.62,1.2,smoothstep(.3,3.,far))
		var turned := Basis.from_euler(Vector3(dice.randf_range(-.12,.12),dice.randf()*TAU,dice.randf_range(-.12,.12))).scaled(Vector3(size*1.25,size,size*1.25))
		cells.get_or_add(Vector3i(floori(p.x/4.),floori(p.y/4.),dice.randi()%3),[] as Array[Transform3D]).append(Transform3D(turned,Vector3(p.x,ground(p.x,p.y)-.03,p.y)))
	for cell: Vector3i in cells:
		var here: Array[Transform3D] = cells[cell]
		var both: Array[MultiMesh] = []
		for far in 2:
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = HareBrush.shape("sasa",cell.z,far==1)
			batch.instance_count = here.size()
			for i in here.size():
				batch.set_instance_transform(i,here[i])
			both.append(batch)
			reed(batch,5. if far else 0.,28. if far else 5.,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		# 그림자는 가까운 데서만, 잎 수가 적은 모양이 맡는다.
		reed(both[1],0.,8.,GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		for i in here.size():
			var p := here[i].origin
			stalks.get_or_add(Vector2i(floori(p.x),floori(p.z)),[]).append([here[i],both,i])

func reed(batch: MultiMesh,from: float,to: float,shade: GeometryInstance3D.ShadowCastingSetting) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = thicket
	node.visibility_range_begin = from
	node.visibility_range_end = to
	node.cast_shadow = shade
	add_child(node)

## 무거운 것이 지나간 자리의 조릿대는 그쪽으로 눕고 다시 서지 않는다.
func flatten(p: Vector3,way: Vector3,reach := .42) -> void:
	way.y = 0.
	if way.length()<.05:
		return
	var axis := Vector3.UP.cross(way.normalized())
	for i in range(-1,2):
		for k in range(-1,2):
			var cell := Vector2i(floori(p.x)+i,floori(p.z)+k)
			var left: Array = []
			for one: Array in stalks.get(cell,[]):
				var at: Transform3D = one[0]
				if Vector2(at.origin.x-p.x,at.origin.z-p.z).length()>reach:
					left.append(one)
					continue
				at.basis = Basis(axis,1.12+.22*sin(at.origin.x*31.+at.origin.z*17.))*at.basis
				for batch: MultiMesh in one[1]:
					batch.set_instance_transform(one[2],at)
			if stalks.has(cell):
				stalks[cell] = left

func roomy(p: Vector2,r: float) -> bool:
	for s in spots:
		if Vector2(s.x,s.y).distance_to(p)<s.z+r*.5:
			return false
	return true

func stem(at: Vector3,r: float) -> void:
	var solid := StaticBody3D.new()
	solid.set_meta("surface","wood")
	solid.position = at+Vector3.UP*2.
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = 5.
	var holder := CollisionShape3D.new()
	holder.shape = shape
	solid.add_child(holder)
	add_child(solid)

# 등불 아래에서 줄기의 이끼가 형광빛으로 뜨지 않게 줄인다.
func calm(mesh: ArrayMesh) -> ArrayMesh:
	for i in range(mesh.get_surface_count()):
		var skin := mesh.surface_get_material(i) as ShaderMaterial
		if skin and skin.get_shader_parameter("cover"):
			skin.set_shader_parameter("cover",float(skin.get_shader_parameter("cover"))*.5)
	return mesh

func plant(kind: String,at: Array[Transform3D]) -> void:
	var tree := kind.begins_with("sugi") or kind.begins_with("shii") or kind.begins_with("young")
	if not tree:
		var casts := not (kind.begins_with("litter") or kind.begins_with("tuft") or kind.begins_with("twigs"))
		var cells := {}
		for t in at:
			cells.get_or_add(Vector2i((Vector2(t.origin.x,t.origin.z)/10.).floor()),[] as Array[Transform3D]).append(t)
		var skin := calm(grove.model(kind))
		for c: Vector2i in cells:
			grove.many(kind,cells[c],22.,casts,skin)
		return
	var near := calm(grove.model(kind))
	var far := calm(grove.model(kind+"_far"))
	# 그림자를 그릴 때는 거리별 모형이 함께 그려진다. 가벼운 쪽에만 그림자를 맡긴다.
	for t in at:
		var one: Array[Transform3D] = [t]
		grove.many(kind,one,9.,false,near)
		grove.many(kind+"_far",one,0.,true,far,9.)

# --- 바깥 ---

# 숲 끝과 도로 끝은 보이지 않는 벽으로 막는다. 길 끝은 안개와 어둠에 묻힌다.
func fence() -> void:
	for block: Array in [[Vector3(-30,-12,-61),Vector3(-26,40,17)],[Vector3(26,-12,-61),Vector3(30,40,17)],[Vector3(-31,-12,-61),Vector3(31,40,-55)],[Vector3(-31,-12,4.2),Vector3(31,40,8.)]]:
		wall_off(block[0],block[1])

# 골짜기 건너 산줄기. 멀수록 하늘빛에 가깝다.
func hills() -> void:
	for ring: Array in [[90.,6.,Color(.030,.042,.058)],[190.,20.,Color(.052,.070,.092)],[360.,46.,Color(.085,.112,.142)]]:
		var made := SurfaceTool.new()
		made.begin(Mesh.PRIMITIVE_TRIANGLES)
		var last := Vector3.ZERO
		for i in range(97):
			var a := i/96.*TAU
			var way := Vector3(cos(a),0,sin(a))
			var top := way*float(ring[0])+Vector3.UP*(float(ring[1])*(1.+big.get_noise_2d(way.x*22.+ring[0],way.z*22.)*1.5+small.get_noise_2d(i*1.7,ring[0])*.12)+(18. if way.z<0. else 0.)*smoothstep(0.,.5,-way.z))
			if i>0:
				for p: Vector3 in [last,top,top+Vector3.DOWN*120.,last,top+Vector3.DOWN*120.,last+Vector3.DOWN*120.]:
					made.add_vertex(p)
			last = top
		var shown := MeshInstance3D.new()
		shown.mesh = made.commit()
		var tone := StandardMaterial3D.new()
		tone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tone.albedo_color = ring[2]
		tone.cull_mode = BaseMaterial3D.CULL_DISABLED
		tone.disable_fog = true
		shown.material_override = tone
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.set_meta("tone",ring[2])
		shown.add_to_group("far_hills")
		add_child(shown)
