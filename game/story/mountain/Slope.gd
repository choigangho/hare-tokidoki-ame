class_name HareSlope extends Node3D
## 새벽 산비탈. 운전 장면이 차를 세우는 갓길(HareStoryRoad)의 왼쪽 산이다. 길은 없다.
## 옹벽이 끊긴 데서 얕은 골이 굽어 오르고, 다 오르면 땅이 누그러지는 숲이 넓게 이어진다. 어디나 조릿대와 덤불로 덮여 있고
## 묻을 자리라고 따로 표가 나는 데는 없다. 양옆이 가팔라지는 것과 나무 사이가 트이는 것만으로 갈 데를 알게 한다.
const WIDE := Vector2(-30,30)
const DEEP := Vector2(-60,16)
const GRID := .4
const PIECE := 24
## 다 오른 높이와, 거기까지 오르는 거리. 끌고 가는 길이 지루하지 않게 짧다.
const TOP := 4.8
const RUN := 10.5
## 골을 다 오르면 나오는, 기울기가 누그러진 숲의 가운데와 반쪽 크기
const SHELF := Vector2(-.5,-29.)
const BROAD := Vector2(8.5,9.5)
## 골이 굽어 오르는 줄. 땅과 나무를 놓을 때만 쓰고 눈에는 보이지 않는다.
const HOLLOW: Array[Vector2] = [Vector2(.2,-7.6),Vector2(-1.2,-11.),Vector2(-3.6,-14.4),Vector2(-3.4,-18.6),Vector2(-1.4,-23.),Vector2(-.6,-29.)]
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
## 파는 땅(HareDigPatch)이 대신하는 네모들
var gaps: Array[Rect2] = []
## 나무줄기의 자리와 굵기(x, z, 반지름)
var trunks: Array[Vector3] = []
var normals := PackedVector3Array()
var tints := PackedColorArray()
## 땅을 조각내어 둔다. 파기 시작한 조각만 다시 만든다. 조각 번호 → [그림, 충돌]
var pieces := {}
var thicket: ShaderMaterial
## 아직 서 있는 조릿대. 한 칸(1m)마다 [자리, 묶음들, 번호]
var stalks := {}
## 삽이 닿으면 걷히는 나머지 풀과 낙엽. 모양은 위와 같다.
var litter := {}

## 두 주 뒤의 같은 산. 동쪽에 산책로가 새로 났고, 서쪽으로 내려가는 골이 이어진다. 나무와 풀은 그 자리만 비고 나머지는 그날과 똑같다.
var later := false
const TRAIL := [Vector3(26,5.2,-31.5),Vector3(20,5.2,-32),Vector3(13,5.05,-30.5),Vector3(7,5.,-30.)]
const GULLY := [Vector3(-9.6,4.9,-31.),Vector3(-12.8,3.5,-33.2),Vector3(-16.6,1.9,-33.2),Vector3(-19.4,.7,-34.6),Vector3(-22.6,-1.2,-36.6),Vector3(-25.,-2.4,-38.),Vector3(-27.6,-2.5,-38.)]
## 골이 끝나는 우묵한 데와 거기 묻힌 둘째 집의 앞줄(z), 덮인 높이
const POCKET := Vector3(-25.6,-2.5,-38.2)
const NOOK := [Vector3(-17.,1.9,-32.4),Vector3(-17.4,2.05,-30.6)]
const FRONT := -40.8
const ROOFED := .7

func build() -> void:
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
	var t := deep/RUN
	var h := TOP*(t*.82+.18*(1.-pow(1.-t,3.))) if t<1. else TOP
	return h+clampf(deep-RUN,0.,20.)*.05+maxf(0.,-52.-z)*.6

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
	# 다 오른 데서는 가파른 산이 물러나고 땅이 누그러진다.
	var open_wood := smoothstep(4.5,0.,off_shelf(p))
	near = minf(near,off_shelf(p)*1.2)
	var h := rise(x,z)
	# 옹벽 위에서 이어지는 가파른 산. 골은 그 사이를 파고든다.
	var steep := lerpf(2.88,.02,open)+.85*maxf(deep-.55,0.)
	h += (clampf(steep-h,0.,6.5))*smoothstep(3.2,13.,near)
	h = lerpf(h,steep,maxf(smoothstep(20.,29.,absf(x)),(1.-open)*smoothstep(9.,1.,deep)))
	h += big.get_noise_2d(x,z)*2.2*free*lerpf(1.,.2,open_wood)
	h = lerpf(h,height_there,smoothstep(2.4,.4,near)*(1.-open_wood)*.75*smoothstep(-8.,-10.,z))
	var rough := small.get_noise_2d(x,z)*.17+small.get_noise_2d(x*2.4+40.,z*2.4)*.07
	h += rough*free*lerpf(1.,.6,open_wood)
	return carve(Vector2(x,z),h,rough) if later else h

## 길과 골의 한가운데 줄까지의 거리와 그 자리의 높이
static func along_line(p: Vector2,points: Array) -> Vector2:
	var best := Vector2(INF,0.)
	for i in range(points.size()-1):
		var a := Vector2(points[i].x,points[i].z)
		var b := Vector2(points[i+1].x,points[i+1].z)
		var q := Geometry2D.get_closest_point_to_segment(p,a,b)
		if q.distance_to(p)<best.x:
			best = Vector2(q.distance_to(p),lerpf(points[i].y,points[i+1].y,q.distance_to(a)/a.distance_to(b)))
	return best

func carve(p: Vector2,h: float,rough: float) -> float:
	var trail := along_line(p,TRAIL)
	trail.x = minf(trail.x,maxf(0.,p.distance_to(Vector2(22.,-32.))-3.6))
	h = lerpf(trail.y+rough*.3,h,smoothstep(1.1,4.,trail.x))
	var down := along_line(p,GULLY)
	var bowl := maxf(0.,p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2(-28.,-38.4),Vector2(-25.,-38.6)))-1.8)
	# 큰 나무가 선 옆자리
	var nook := along_line(p,NOOK)
	h = lerpf(nook.y+rough*.4,h,smoothstep(1.5,4.,nook.x)) if nook.x<4. else h
	h = lerpf(POCKET.y+rough,h,smoothstep(.6,3.4,bowl))
	h = lerpf(down.y+rough,h,smoothstep(.8,2.2+2.4*smoothstep(0.,3.,minf(bowl,nook.x-1.5)),down.x))
	if p.y<FRONT-.3 and p.x<-19.:
		h = maxf(h,ROOFED+rough+(FRONT-p.y)*.35)
	return h

## 새로 난 길과 골에서 벗어난 거리
func cut(p: Vector2) -> float:
	if not later:
		return INF
	return minf(minf(along_line(p,TRAIL).x,p.distance_to(Vector2(22.,-32.))-3.),minf(along_line(p,GULLY).x,minf(along_line(p,NOOK).x-1.2,p.distance_to(Vector2(POCKET.x,POCKET.z))-2.6)))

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

## 누그러진 숲에서 벗어난 거리. 안이면 0
func off_shelf(p: Vector2) -> float:
	var by := (p-SHELF).abs()-BROAD
	return Vector2(maxf(by.x,0.),maxf(by.y,0.)).length()

func away(p: Vector2) -> float:
	var best := INF
	for i in range(line.size()-1):
		best = minf(best,p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,line[i],line[i+1])))
	return sqrt(best)

func lay() -> void:
	for k in range(along+1):
		for i in range(across+1):
			var p := Vector2(WIDE.x+i*GRID,DEEP.x+k*GRID)
			var x := heights[k*(across+1)+maxi(i-1,0)]-heights[k*(across+1)+mini(i+1,across)]
			var z := heights[maxi(k-1,0)*(across+1)+i]-heights[mini(k+1,along)*(across+1)+i]
			normals.append(Vector3(x/(GRID*2.),1.,z/(GRID*2.)).normalized())
			tints.append(Color(0.,smoothstep(.62,1.3,Vector2(x,z).length()/(GRID*2.))*.5,clampf(big.get_noise_2d(p.x*2.,p.y*2.+90.)+.35,0.,1.)))
	for k in range(ceili(along/float(PIECE))):
		for i in range(ceili(across/float(PIECE))):
			piece(Vector2i(i,k))

func piece(which: Vector2i) -> void:
	for old: Node in pieces.get(which,[]):
		old.queue_free()
	pieces.erase(which)
	var at := PackedVector3Array()
	var up := PackedVector3Array()
	var tone := PackedColorArray()
	var order := PackedInt32Array()
	var from := which*PIECE
	var to := (from+Vector2i.ONE*PIECE).min(Vector2i(across,along))
	var wide := to.x-from.x+1
	for k in range(from.y,to.y+1):
		for i in range(from.x,to.x+1):
			var n := k*(across+1)+i
			at.append(Vector3(WIDE.x+i*GRID,heights[n],DEEP.x+k*GRID))
			up.append(normals[n])
			tone.append(tints[n])
			if i==to.x or k==to.y:
				continue
			var middle := Vector2(WIDE.x+(i+.5)*GRID,DEEP.x+(k+.5)*GRID)
			# 도로와 그 건너는 HareStoryRoad 가 그린다.
			if middle.y>verge(middle.x)+.5 or dug_over(middle):
				continue
			var a := (k-from.y)*wide+i-from.x
			order.append_array([a,a+1,a+wide+1,a,a+wide+1,a+wide])
	if order.is_empty():
		return
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = at
	parts[Mesh.ARRAY_NORMAL] = up
	parts[Mesh.ARRAY_COLOR] = tone
	parts[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.material_override = soil
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(shown)
	var solid := HareForm.body_of(mesh.get_faces(),"dirt")
	add_child(solid)
	pieces[which] = [shown,solid]

func dug_over(p: Vector2) -> bool:
	for gap in gaps:
		if gap.has_point(p):
			return true
	return false

## 이 네모의 땅을 비운다. 그 자리는 HareDigPatch 가 맡는다. 네모는 GRID 에 맞춘다.
func open_up(gap: Rect2) -> void:
	gaps.append(gap)
	var cut := PackedVector3Array()
	for one: Rect2 in gaps.slice(-6):
		cut.append(Vector3(one.get_center().x,one.get_center().y,one.size.x*.5))
	cut.resize(6)
	for one: ShaderMaterial in grove.coats:
		if one.shader==preload("res://shaders/GroveBark.gdshader"):
			one.set_shader_parameter("dug",cut)
	var low := Vector2i(((gap.position-Vector2(WIDE.x,DEEP.x)+Vector2.ONE*.01)/GRID/PIECE).floor())
	var high := Vector2i(((gap.end-Vector2(WIDE.x,DEEP.x)-Vector2.ONE*.01)/GRID/PIECE).floor())
	for k in range(low.y,high.y+1):
		for i in range(low.x,high.x+1):
			piece(Vector2i(i,k))

## 가장 가까운 줄기의 겉까지
func trunk_near(p: Vector2) -> float:
	var best := INF
	for one in trunks:
		best = minf(best,Vector2(one.x,one.y).distance_to(p)-one.z)
	return best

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
	for spot: Array in [[6.5,1.]]:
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
	for rule: Array in [[150,1.7,2.3,.3,["sugi0","sugi1","sugi2"]],[18,1.9,2.4,.2,["shii0","shii1"]],[60,1.8,1.,.05,["young0","young1"]]]:
		var made := 0
		for n in range(5000):
			if made>=rule[0]:
				break
			var p := Vector2(dice.randf_range(-28,28),dice.randf_range(-58,13.5))
			var far := away(p)
			if far<rule[1] or not roomy(p,rule[2]) or (p.y>verge(p.x)-1.3 and p.y<5.6) or (p.y>5. and made%4):
				continue
			var size := dice.randf_range(.72,1.15)
			spots.append(Vector3(p.x,p.y,rule[2]*.5))
			var which: String = rule[4][dice.randi()%(rule[4] as Array).size()]
			var stand := Transform3D(Basis.from_euler(Vector3(dice.randf_range(-.03,.03),dice.randf()*TAU,dice.randf_range(-.03,.03))).scaled(Vector3.ONE*size),Vector3(p.x,ground(p.x,p.y)-.06,p.y))
			made += 1
			if cut(p)<1.7:
				continue
			lots.get_or_add(which,[] as Array[Transform3D]).append(stand)
			trunks.append(Vector3(p.x,p.y,float(rule[3])*size))
			stem(stand.origin,float(rule[3])*size)
	for rule: Array in [["fern",260,.2,3],["shrub",110,1.5,2],["tuft",220,.3,3],["litter",200,.5,3],["twigs",40,.7,2],["stone",30,1.1,3]]:
		var kind: String = rule[0]
		var made := 0
		for n in range(6000):
			if made>=rule[1]:
				break
			var p := Vector2(dice.randf_range(-24,24),dice.randf_range(-56,8))
			var far := away(p)
			if off_shelf(p)<=0. and n%2:
				far = 1.6
			if far<rule[2] or far>13. or p.y>verge(p.x)-.5 and p.y<5.:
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
			var one := kind+str(dice.randi()%int(rule[3]))
			made += 1
			if cut(p)<(.5 if kind in ["litter","twigs"] else 1.3):
				continue
			lots.get_or_add(one,[] as Array[Transform3D]).append(Transform3D(Basis(x,up,x.cross(up))*size,Vector3(p.x,ground(p.x,p.y)+.015,p.y)))
	if ready:
		for kind: String in lots:
			plant(kind,lots[kind])
		for one: ShaderMaterial in grove.coats:
			if one.shader==preload("res://shaders/GroveBark.gdshader"):
				one.set_shader_parameter("moss_light",.38)

# 산 바닥을 덮은 조릿대. 골 바닥에서는 무릎께, 비탈로 갈수록 허리를 넘는다.
func bamboo_grass() -> void:
	thicket = ShaderMaterial.new()
	thicket.shader = preload("Thicket.gdshader")
	var cells := {}
	for n in range(11000):
		var p := Vector2(dice.randf_range(-20,20),dice.randf_range(-54,-6.5))
		if n>=8000:
			p = SHELF+Vector2(dice.randf_range(-1.,1.),dice.randf_range(-1.,1.))*(BROAD+Vector2.ONE*2.)
		elif n%5<2:
			p = on_hollow(dice.randf_range(0.,20.))+Vector2(dice.randf_range(-3.2,3.2),dice.randf_range(-1.,1.))
		var far := minf(away(p),off_shelf(p)+1.4)
		if p.y>verge(p.x)-.35 or p.y>verge(p.x)-1. and gate(p.x)<.5:
			continue
		var thick := smoothstep(-.72,-.3,big.get_noise_2d(p.x*2.3+50.,p.y*2.3))*exp(-maxf(far-5.,0.)/5.)
		if dice.randf()>thick:
			continue
		var size := dice.randf_range(.8,1.15)*lerpf(.62,1.2,smoothstep(.3,3.,far))
		var turned := Basis.from_euler(Vector3(dice.randf_range(-.12,.12),dice.randf()*TAU,dice.randf_range(-.12,.12))).scaled(Vector3(size*1.25,size,size*1.25))
		var form_of := dice.randi()%3
		if cut(p)<.75:
			continue
		cells.get_or_add(Vector3i(floori(p.x/4.),floori(p.y/4.),form_of),[] as Array[Transform3D]).append(Transform3D(turned,Vector3(p.x,ground(p.x,p.y)-.03,p.y)))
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

## 그 둘레의 풀과 떨기를 가운데에서 바깥으로 눕힌다. 파려는 자리가 풀에 가리지 않는다.
func spread(p: Vector3,reach: float) -> void:
	for shelf: Dictionary in [stalks,litter]:
		for i in range(-2,3):
			for k in range(-2,3):
				var cell := Vector2i(floori(p.x)+i,floori(p.z)+k)
				var left: Array = []
				for one: Array in shelf.get(cell,[]):
					var at: Transform3D = one[0]
					var out := (at.origin-p)*Vector3(1,0,1)
					if out.length()>reach or one.size()>3:
						left.append(one)
						continue
					out = out.normalized() if out.length()>.05 else Vector3.RIGHT
					# 누우며 바깥으로 조금 밀려난다. 큰 떨기는 납작해진다.
					at.basis = Basis(Vector3.UP.cross(out),1.25)*at.basis*(.6 if shelf==litter else 1.)
					at.origin += out*.18
					for batch: MultiMesh in one[1]:
						batch.set_instance_transform(one[2],at)
					# 누운 것도 삽이 닿으면 걷히게 남겨 둔다.
					left.append([at,one[1],one[2],true])
				if shelf.has(cell):
					shelf[cell] = left

## 사람이 드나드는 구멍 둘레의 풀은 모두 걷는다. 옆에서 드리운 큰 잎이 구멍을 가리지 않는다.
func clear_round(p: Vector3,reach: float) -> void:
	for i in range(-2,3):
		for k in range(-2,3):
			var cell := Vector2i(floori(p.x)+i,floori(p.z)+k)
			var left: Array = []
			for one: Array in stalks.get(cell,[]):
				var at: Transform3D = one[0]
				if Vector2(at.origin.x-p.x,at.origin.z-p.z).length()>reach*clampf(at.basis.y.length(),1.,1.5):
					left.append(one)
					continue
				for batch: MultiMesh in one[1]:
					batch.set_instance_transform(one[2],Transform3D(Basis.from_scale(Vector3.ONE*.0001),at.origin+Vector3.DOWN*2.))
			if stalks.has(cell):
				stalks[cell] = left

## 삽이 지나간 둘레의 풀을 걷는다. 날이 닿은 것, 뿌리가 드러난 것, 흙에 덮인 것만 사라지고 나머지는 그대로 서 있다.
func mow(patch: HareDigPatch,p: Vector3,reach := 1.1) -> void:
	for shelf: Dictionary in [stalks,litter]:
		for i in range(-2,3):
			for k in range(-2,3):
				var cell := Vector2i(floori(p.x)+i,floori(p.z)+k)
				var left: Array = []
				for one: Array in shelf.get(cell,[]):
					var at: Transform3D = one[0]
					var far := Vector2(at.origin.x-p.x,at.origin.z-p.z).length()
					var sunk := at.origin.y-patch.height(at.origin)
					# 키 큰 떨기는 조금 떨어져 있어도 구덩이를 가려 함께 뽑는다.
					if far>reach or far>.5*clampf(at.basis.y.length(),1.,1.5) and absf(sunk)<.07:
						left.append(one)
						continue
					for batch: MultiMesh in one[1]:
						batch.set_instance_transform(one[2],Transform3D(Basis.from_scale(Vector3.ONE*.0001),at.origin+Vector3.DOWN*2.))
				if shelf.has(cell):
					shelf[cell] = left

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
			var batch := (grove.get_child(-1) as MultiMeshInstance3D).multimesh
			for i in range(cells[c].size()):
				var p: Vector3 = cells[c][i].origin
				litter.get_or_add(Vector2i(floori(p.x),floori(p.z)),[]).append([cells[c][i],[batch],i])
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
	for block: Array in [[Vector3(-30,-12,-35.2 if later else -61.),Vector3(-26,40,17)],[Vector3(26,-12,-61),Vector3(30,40,17)],[Vector3(-31,-12,-61),Vector3(31,40,-55)],[Vector3(-31,-12,4.2),Vector3(31,40,8.)]]:
		wall_off(block[0],block[1])
	if later:
		wall_off(Vector3(-32,-12,-61),Vector3(-29.2,40,-35.2))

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
