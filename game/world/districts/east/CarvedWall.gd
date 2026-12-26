extends RefCounted
## 돌 하나하나가 튀어나온 석축 면. 벽을 (따라간 거리, 높이)로 펴서 돌을 나누고 다시 비스듬한 벽에 붙인다.
## 돌은 둘레가 깎이고 가운데가 부푼 덩어리라 옆에서 봐도 울퉁불퉁하고, 틈은 뒤로 물러난 어두운 면이 보인다.
## 재질은 p_stone_grain(줄눈 없는 화강암 결)이고 돌마다의 색과 물때는 점 색으로 넣는다.
const GRANITE := ["cfc6a8","c2bca6","d2c9ae","b2afa2","c8be9f","b8b5a8","cdbb92","aaa89d","c1baa5","c9aa80","bbb6a4","c6bfaa"]
## 볕 받은 자리에서 잰 신사 둘레 석축의 화강암 빛깔
const SHRINE_GRANITE := ["b0aca2","a29f97","bbb7ab","97958e","b3ab99","a7a59d","c0b9a8"]
## 돌 빛깔. 다른 담을 쌓을 때는 fill이나 courses를 부르기 전에 바꾼다.
var tones := GRANITE
var mud := Color(.40,.36,.27)
var line: Array
var low: Array
var high: Array
var outs: Array
var ends: Array[float] = []
var lean: float
var soot: float
var drip := 0.
## 줄의 밑이 땅에 묻힌 깊이
var rise := .3
## 1이면 둘레가 둥근 막돌, 작을수록 다듬어 빈틈없이 맞춘 돌이다.
var roundness := 1.
## 볕에 바랜 윗부분의 누런 빛. 0이면 없다.
var sunned := 0.
## 1이면 틈을 mud 빛깔의 모르타르로 거의 돌 앞면까지 메운다. 0이면 깊고 어두운 틈이다.
var mortar := 0.
## 모서리에 물리는 큰 돌의 키와 긴 쪽, 짧은 쪽 폭
var quoin := Vector3(.47,.86,.50)
## 블록 모서리를 깎은 폭. flat이면 깎은 자리 안쪽을 평평하게 두어 앞면이 베개처럼 둥글어 보이지 않는다.
var chamfer := .010
var flat := false
## 블록의 세로 줄눈이 줄마다 어긋나는 정도(0이면 위아래로 곧다)와, ashlar 줄눈이 기우는 정도
var bond := .5
var sway := Vector2(0.,1.)
## 0보다 크면 점 색의 알파에 담 윗선에서 내려온 깊이를 담는다. 이 깊이(m)가 0, 윗선이 1이다. 녹물을 그리는 셰이더가 읽는다.
var run_off := 0.
## 돌마다 다른 밝기의 폭
var shade := Vector2(.82,1.08)
## 볕과 비에 바랜 돌 빛깔. 담 윗선부터 이 빛깔이다가 아래로 갈수록 tones로 스민다. 비워 두면 쓰지 않는다.
var pale := []
## 바랜 빛이 내려오는 깊이(m). [시작 자리, 그 자리의 깊이, 끝 자리, 그 자리의 깊이]
var fade := [0.,1.,1.,1.]
## 돌 둘레가 들쭉날쭉한 폭과, 앞면에 떼어 낸 자국이 파인 깊이. chip이 0이면 앞면은 매끈하게 부푼다.
var ragged := .005
# 마름모 돌의 모서리가 제자리에서 벗어나는 정도(가로, 세로). 크면 크기와 모양이 고르지 않다.
var loose := Vector2(.17,.15)
var chip := 0.
## rubble의 위아래 줄이 같은 금을 나누어 쓴다. 켜면 줄 사이에 세모난 틈이 벌어지지 않는다.
var snug := false
## 줄눈 위에 모르타르를 덧바른 정도(0~1)를 벽면의 자리로 돌려주는 함수와 그 빛깔
var smear := Callable()
var plaster := Color(.62,.63,.64)
var facing: float
var held := []
var dice := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var tool := SurfaceTool.new()
# 쌓으라고 시킨 일. mesh() 를 부를 때 똑같은 벽을 저장해 둔 것이 있으면 쌓지 않고 그것을 쓴다(Vault.gd).
var jobs := []
var laying := false

## line은 (x, -z) 점들, inward는 담 쪽 방향의 부호, lean은 밑이 앞으로 나오는 거리다. near는 앞뒤로 이어지는 점이다.
func _init(points: Array,bottom: Array,top: Array,inward: float,slant: float,seed_index: int,dark := 0.,near := []) -> void:
	line = points.duplicate()
	low = bottom.duplicate()
	high = top.duplicate()
	lean = slant
	soot = dark
	facing = inward
	dice.seed = seed_index
	noise.seed = 7
	noise.frequency = .55
	var run := 0.
	for i in line.size():
		if i>0:
			run += (line[i-1] as Vector2).distance_to(line[i])
		ends.append(run)
		var from: Vector2 = line[i-1] if i>0 else (near[0] if near and near[0] else 2.*line[0]-line[1])
		var to: Vector2 = line[i+1] if i<line.size()-1 else (near[1] if near.size()>1 and near[1] else 2.*line[i]-line[i-1])
		var u: Vector2 = (line[i]-from).normalized()
		var w: Vector2 = (to-line[i]).normalized()
		var n := Vector2(-u.y,u.x)
		var m := Vector2(-w.y,w.x)
		outs.append((n+m)/maxf(1.+n.dot(m),.7)*inward)
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)

func part(s: float) -> int:
	for i in range(1,ends.size()-1):
		if s<ends[i]:
			return i-1
	return ends.size()-2

func floor_at(s: float) -> float:
	var i := part(s)
	return lerpf(low[i],low[i+1],clampf((s-ends[i])/(ends[i+1]-ends[i]),0.,1.))

func top_at(s: float) -> float:
	var i := part(s)
	return lerpf(high[i],high[i+1],clampf((s-ends[i])/(ends[i+1]-ends[i]),0.,1.))

func spot(q: Vector2,lift: float) -> Vector3:
	var i := part(q.x)
	var f := clampf((q.x-ends[i])/(ends[i+1]-ends[i]),0.,1.)
	var v := (q.y-lerpf(low[i],low[i+1],f))/(lerpf(high[i],high[i+1],f)-lerpf(low[i],low[i+1],f))
	var p: Vector2 = (line[i] as Vector2).lerp(line[i+1],f)+(outs[i] as Vector2).lerp(outs[i+1],f)*(lean*(1.-v)+lift)
	return Vector3(p.x,q.y,-p.y)

# 밑과 군데군데에 앉은 검은 물때. drip은 담 윗선에서 흘러내린 자국의 짙기다.
func grime(q: Vector2) -> Color:
	var h := q.y-floor_at(q.x)-rise
	var w := spot(q,0.)
	var dark := soot*(1.-smoothstep(.4,2.5,h+2.2*noise.get_noise_3d(w.x*2.6,w.y*1.8,w.z*2.6)))
	dark = maxf(dark,soot*.85*smoothstep(.05,.34,noise.get_noise_3d(w.x*2.4+40.,w.y*1.3,w.z*2.4)))
	if drip>0.:
		var fall := .25+1.1*maxf(0.,noise.get_noise_2d(w.x*4.+w.z*3.,7.))
		dark = maxf(dark,drip*(1.-smoothstep(fall*.3,fall,top_at(q.x)-q.y)))
	var warm := sunned*smoothstep(1.2,2.8,h+1.2*noise.get_noise_3d(w.x*1.8,w.y*1.8,w.z*1.8))*(1.-dark)
	return Color(1.-dark,1.-dark*.98-warm*.05,1.-dark*.94-warm*.20)

# 점 셋이 모이면 바깥에서 보이는 차례로 넣는다.
func put(q: Vector2,lift: float,tone: Color,shift: Vector2,over := Vector2.ZERO) -> void:
	var g := grime(q)
	# 돌마다 다른 번호. 틈을 메운 뒤판은 0이다.
	var own := 0. if shift==Vector2.ZERO else .02+.98*fposmod(shift.x*1.37+shift.y*2.71,1.)
	var wet := clampf(1.-(top_at(q.x)-q.y)/run_off,0.,1.) if run_off>0. else 1.
	held.append([Color(tone.r*g.r,tone.g*g.g,tone.b*g.b,wet),Vector2(q.x+over.x,-q.y-over.y)+shift,spot(q,lift),lift,own])
	if held.size()<3:
		return
	if facing<0.:
		held.reverse()
	for point: Array in held:
		tool.set_color(point[0])
		tool.set_uv(point[1])
		# 돌 앞면에서 솟은 높이(m). 겉면 셰이더가 틈으로 꺾이는 옆면을 가려낸다.
		tool.set_uv2(Vector2(point[3],point[4]))
		tool.add_vertex(point[2])
	held.clear()

## corners에는 모서리가 있는 끝(0은 앞, 1은 뒤)을 적는다. 그 자리에는 네모난 큰 돌이 번갈아 물린다.
func fill(size: float,corners := [],gap := .006,bulge := .034) -> void:
	if later(&"fill",[size,corners,gap,bulge]):
		return
	var total: float = ends[-1]
	var region := PackedVector2Array()
	for i in ends.size():
		region.append(Vector2(ends[i],low[i]))
	for i in range(ends.size()-1,-1,-1):
		region.append(Vector2(ends[i],high[i]))
	var keys := quoins(corners,gap,bulge)
	var sites: Array[Vector2] = []
	var step := size*.60
	var base := INF
	var peak := -INF
	for q in region:
		base = minf(base,q.y)
		peak = maxf(peak,q.y)
	for j in range(-1,ceili((peak-base)/step)+2):
		for k in range(-1,ceili(total/size)+2):
			if dice.randf()<.07:
				continue
			sites.append(Vector2((k+(.5 if j%2 else 0.))*size+dice.randf_range(-.24,.24)*size,base+j*step+dice.randf_range(-.20,.20)*size))
	for a in sites:
		var cell := PackedVector2Array([a+Vector2(-1,-1)*size,a+Vector2(1,-1)*size,a+Vector2(1,1)*size,a+Vector2(-1,1)*size])
		for c in sites:
			if c!=a and a.distance_squared_to(c)<4.*size*size:
				cell = halve(cell,(a+c)*.5,c-a)
		var shapes: Array = Geometry2D.intersect_polygons(cell,region)
		for r in keys:
			if not r.grow(size).has_point(a):
				continue
			var left := []
			for shape: PackedVector2Array in shapes:
				left.append_array(Geometry2D.clip_polygons(shape,PackedVector2Array([r.position,r.position+Vector2(r.size.x,0),r.end,r.position+Vector2(0,r.size.y)])))
			shapes = left
		for shape: PackedVector2Array in shapes:
			for inner: PackedVector2Array in Geometry2D.offset_polygon(shape,-gap,Geometry2D.JOIN_MITER):
				stone(inner,bulge)

## 모난 돌을 마름모로 세워 비스듬히 물린 쌓기(谷積み). size는 돌 한 변이다.
## crown을 주면 맨 윗줄은 그 키만큼 네모난 돌을 세워 눕힌다. smear가 있으면 그 자리의 줄눈에 모르타르를 덧바른다.
func diamonds(size: float,gap := .012,bulge := .030,crown := 0.,corners := []) -> void:
	if later(&"diamonds",[size,gap,bulge,crown,corners]):
		return
	var total: float = ends[-1]
	var region := PackedVector2Array()
	for i in ends.size():
		region.append(Vector2(ends[i],low[i]))
	for i in range(ends.size()-1,-1,-1):
		region.append(Vector2(ends[i],high[i]-crown))
	var keys := quoins(corners,gap,bulge)
	if crown>0.:
		var s := .45 if 0 in corners else 0.
		var stop := total-(.45 if 1 in corners else 0.)
		while s<stop-.02:
			var wide := minf(crown*dice.randf_range(.85,1.9),stop-s)
			if stop-s-wide<crown*.5:
				wide = stop-s
			var a := s
			var b := s+wide
			for shape: PackedVector2Array in without([PackedVector2Array([Vector2(a,top_at(a)-crown),Vector2(b,top_at(b)-crown),Vector2(b,top_at(b)-.004),Vector2(a,top_at(a)-.004)])],keys):
				wedge(shape,gap,bulge)
			s = b
	var base: float = low.min()
	var tall: float = high.max()-base
	var half := size*.7071
	var spots := {}
	var knot := func(j: int,k: int) -> Vector2:
		var key := Vector2i(j,k)
		if not spots.has(key):
			spots[key] = Vector2((j-k)*half,base+(j+k)*half)+Vector2(dice.randf_range(-loose.x,loose.x),dice.randf_range(-loose.y,loose.y))*size
		return spots[key]
	var reach := ceili((total+tall)/half)+2
	for j in range(-reach,reach):
		for k in range(-reach,reach):
			var x := (j-k)*half
			var y := (j+k)*half
			if x<-size or x>total+size or y<-2.*size or y>tall+size:
				continue
			var cell := PackedVector2Array([knot.call(j,k),knot.call(j+1,k),knot.call(j+1,k+1),knot.call(j,k+1)])
			for shape: PackedVector2Array in without(Geometry2D.intersect_polygons(cell,region),keys):
				wedge(shape,gap,bulge)

# 모서리 돌이 차지한 자리를 도려낸다.
func without(shapes: Array,keys: Array[Rect2]) -> Array:
	for r in keys:
		var left := []
		for shape: PackedVector2Array in shapes:
			left.append_array(Geometry2D.clip_polygons(shape,PackedVector2Array([r.position,r.position+Vector2(r.size.x,0),r.end,r.position+Vector2(0,r.size.y)])))
		shapes = left
	return shapes

# 돌 하나와 그 둘레의 줄눈. 덧바른 자리의 돌은 납작하게 놓아 모르타르가 가장자리를 들쭉날쭉 덮게 한다.
func wedge(shape: PackedVector2Array,gap: float,bulge: float) -> void:
	var cover := 0.
	if smear.is_valid():
		for q in shape:
			cover = maxf(cover,smear.call(q))
	for inner: PackedVector2Array in Geometry2D.offset_polygon(shape,-gap,Geometry2D.JOIN_MITER):
		stone(inner,lerpf(bulge,minf(bulge,.017),cover))
	if cover>.02:
		trowel(shape)

# 줄눈을 따라 흙손으로 두껍게 덧바른 모르타르. 이웃한 돌과 둘레의 점이 같아 이어진다.
# 고리마다 [둘레에서 들어간 거리, 솟은 높이, 밝기]. 둘레 한가운데에는 줄눈을 그은 가는 홈이 있다.
func trowel(shape: PackedVector2Array) -> void:
	var rim := PackedVector2Array()
	var mid := Vector2.ZERO
	var area := 0.
	for i in shape.size():
		var a := shape[i]
		var c := shape[(i+1)%shape.size()]
		mid += a/shape.size()
		area += a.cross(c)
		var parts := maxi(1,roundi(a.distance_to(c)/.03))
		for k in parts:
			rim.append(a.lerp(c,float(k)/parts))
	if area<0.:
		rim.reverse()
	# 귀퉁이일수록 넓게 덮어 드러난 돌이 둥그스름해진다.
	var near := INF
	for q in rim:
		near = minf(near,q.distance_to(mid))
	var wide := dice.randf_range(.45,.95)
	var rows := []
	for ring: Array in [[0.,.014,.46],[.0035,.022,.96],[.020,.026,1.03],[.038,.022,1.],[.054,.013,.95],[.070,.002,.88],[.092,-.022,.78]]:
		var row := []
		for q in rim:
			var m: float = smear.call(q)
			var p := q.move_toward(mid,minf(ring[0]*(wide*m*pow(q.distance_to(mid)/maxf(near,.02),1.5) if ring[0]>.004 else 1.),q.distance_to(mid)*.9))
			var rough := .010*noise.get_noise_2d(p.x*26.,p.y*26.)+.006*noise.get_noise_2d(p.x*70.,p.y*70.)
			var cut := smoothstep(-.08,.12,noise.get_noise_2d(q.x*3.+60.,q.y*3.)) if ring[0]<.001 else 1.
			var v: float = lerpf(1.,ring[2],cut)*(1.+.35*noise.get_noise_2d(p.x*7.+5.,p.y*7.))
			row.append([p,lerpf(-.030,(ring[1] if cut>=1. else lerpf(.022,ring[1],cut))+rough,smoothstep(0.,.6,m)),Color(plaster.r*v,plaster.g*v,plaster.b*v)])
		rows.append(row)
	for r in rows.size()-1:
		for i in rim.size():
			var j := (i+1)%rim.size()
			for q: Array in [rows[r][i],rows[r][j],rows[r+1][j],rows[r][i],rows[r+1][j],rows[r+1][i]]:
				put(q[0],q[1],q[2],Vector2.ZERO)

## 키가 다른 줄을 물결치듯 쌓고 귀퉁이에 잔돌을 끼운 석축. size는 돌의 보통 키, top_band는 납작한 돌만 얹은 맨 윗줄의 키다.
## 줄 위의 자리마다 크기를 주고 그 크기만큼 경계를 밀어(가중 보로노이) 네댓 모가 난 돌이 빈틈없이 맞물린다.
func mixed(size: float,corners := [],gap := .005,bulge := .040,top_band := .20) -> void:
	if later(&"mixed",[size,corners,gap,bulge,top_band]):
		return
	var total: float = ends[-1]
	var region := PackedVector2Array()
	var base := INF
	var peak := -INF
	for i in ends.size():
		region.append(Vector2(ends[i],low[i]))
		base = minf(base,low[i])
		peak = maxf(peak,high[i])
	for i in range(ends.size()-1,-1,-1):
		region.append(Vector2(ends[i],high[i]))
	var keys := quoins(corners,gap,bulge)
	var sites: Array[Vector3] = []
	var y := base-size
	while y<peak+size:
		var tall := size*dice.randf_range(.72,1.30)
		var s := -size*dice.randf_range(1.,2.)
		var swell := dice.randf()*90.
		while s<total+size*2.:
			var wide := tall*dice.randf_range(.72,1.62)
			var at := Vector2(s+wide*.5,y+tall*.5+size*.42*noise.get_noise_2d(s*2.2,swell)+dice.randf_range(-.09,.09)*tall)
			s += wide
			if top_band>0. and at.y>top_at(clampf(at.x,0.,total))-top_band-tall*.28:
				continue
			var luck := dice.randf()
			if luck<.15:
				# 위아래로 나뉜 작은 돌 둘
				var part_up := dice.randf_range(.34,.62)
				sites.append(Vector3(at.x+dice.randf_range(-.05,.05),at.y-tall*(1.-part_up)*.5,tall*part_up*.5))
				sites.append(Vector3(at.x+dice.randf_range(-.05,.05),at.y+tall*part_up*.5,tall*(1.-part_up)*.5))
			else:
				sites.append(Vector3(at.x,at.y,tall*.5*dice.randf_range(.86,1.14)))
			if dice.randf()<.24:
				# 귀퉁이에 박은 잔돌
				sites.append(Vector3(at.x+wide*.5+dice.randf_range(-.03,.03),at.y+tall*.5*(1. if dice.randf()<.5 else -1.),dice.randf_range(.10,.22)*size))
		y += tall
	if top_band>0.:
		var s := 0.
		while s<total+.4:
			var wide := top_band*dice.randf_range(1.1,2.9)
			sites.append(Vector3(s+wide*.5,top_at(clampf(s,0.,total))-top_band*dice.randf_range(.38,.56),top_band*.5))
			s += wide
	var reach := size*2.
	for a in sites:
		var at := Vector2(a.x,a.y)
		var cell := PackedVector2Array([at+Vector2(-reach,-reach),at+Vector2(reach,-reach),at+Vector2(reach,reach),at+Vector2(-reach,reach)])
		for c in sites:
			var way := Vector2(c.x-a.x,c.y-a.y)
			var far := way.length()
			if far>.0001 and far<reach*2. and not cell.is_empty():
				cell = halve(cell,at+way/far*(far*far+a.z*a.z-c.z*c.z)/(2.*far),way)
		if cell.size()<3:
			continue
		var shapes: Array = Geometry2D.intersect_polygons(cell,region)
		for r in keys:
			if not r.grow(reach).has_point(at):
				continue
			var left := []
			for shape: PackedVector2Array in shapes:
				left.append_array(Geometry2D.clip_polygons(shape,PackedVector2Array([r.position,r.position+Vector2(r.size.x,0),r.end,r.position+Vector2(0,r.size.y)])))
			# 모서리돌에 깎여 ㄴ자로 남은 자리는 볼록한 돌 여럿으로 나눈다. 그대로 두면 뾰족하게 선다.
			shapes = []
			for shape: PackedVector2Array in left:
				var clean := PackedVector2Array()
				for q in shape:
					if clean.is_empty() or (q.distance_to(clean[-1])>.012 and q.distance_to(clean[0])>.012):
						clean.append(q)
				if clean.size()>2:
					shapes.append_array(Geometry2D.decompose_polygon_in_convex(clean))
		for shape: PackedVector2Array in shapes:
			for inner: PackedVector2Array in Geometry2D.offset_polygon(shape,-gap,Geometry2D.JOIN_MITER):
				# 모서리돌 옆에 남는 부스러기는 돌로 세우지 않고 틈으로 둔다.
				var area := 0.
				var around := 0.
				for n in inner.size():
					area += inner[n].cross(inner[(n+1)%inner.size()])*.5
					around += inner[n].distance_to(inner[(n+1)%inner.size()])
				if absf(area)>maxf(.012,around*.028):
					stone(inner,bulge)

## 네모지게 거칠게 깬 막돌을 줄이 물결치듯 쌓은 석축. mixed보다 줄이 살아 있고 벌집처럼 여섯모가 나지 않는다.
## long과 tall은 돌의 보통 크기다. 큰 돌 사이에 둘로 쪼갠 돌과 귀퉁이에 박은 잔돌이 섞인다.
func rubble(long: float,tall: float,corners := [],gap := .005,bulge := .035) -> void:
	if later(&"rubble",[long,tall,corners,gap,bulge]):
		return
	var total: float = ends[-1]
	var region := PackedVector2Array()
	var base := INF
	var peak := -INF
	for i in ends.size():
		region.append(Vector2(ends[i],low[i]))
		base = minf(base,low[i])
		peak = maxf(peak,high[i])
	for i in range(ends.size()-1,-1,-1):
		region.append(Vector2(ends[i],high[i]))
	var keys := quoins(corners,gap,bulge)
	# 줄 사이의 금. 자리마다 오르내려 한 줄 안에서도 돌의 키가 달라진다.
	var seam := func(j: int,s: float) -> float:
		return base+tall*(j-.5+.62*noise.get_noise_2d(s*1.9,j*17.)+.30*noise.get_noise_2d(s*6.5,j*31.+90.))
	# 금을 고른 간격의 마디로 꺾어, 마디 사이는 곧게 잇는다. 위 돌과 아래 돌이 같은 마디를 지난다.
	var knot := long*.42
	var edge := func(j: int,from: float,to: float) -> Array:
		var out := []
		var at := func(s: float) -> Vector2:
			var k := floorf(s/knot)
			return Vector2(s,lerpf(seam.call(j,k*knot),seam.call(j,(k+1.)*knot),s/knot-k))
		out.append(at.call(from))
		for k in range(floori(from/knot)+1,ceili(to/knot)):
			if k*knot-from>.03 and to-k*knot>.03:
				out.append(at.call(k*knot))
		out.append(at.call(to))
		return out
	for j in ceili((peak-base)/tall)+2:
		var s := -dice.randf()*long
		var lean_of := dice.randf_range(-.16,.16)*tall
		while s<total+long*.5:
			var wide := long*dice.randf_range(.55,1.55)
			var next := s+wide
			var tip := dice.randf_range(-.20,.20)*tall
			var a := Vector2(s-lean_of,seam.call(j,s-lean_of))
			var c := Vector2(next-tip,seam.call(j,next-tip))
			var d := Vector2(next+tip,seam.call(j+1,next+tip))
			var e := Vector2(s+lean_of,seam.call(j+1,s+lean_of))
			var under := Vector2((a.x+c.x)*.5,seam.call(j,(a.x+c.x)*.5))
			var above := Vector2((d.x+e.x)*.5,seam.call(j+1,(d.x+e.x)*.5))
			var luck := dice.randf()
			var parts := []
			if snug:
				var foot: Array = edge.call(j,minf(a.x,c.x-.05),c.x)
				var head: Array = edge.call(j+1,minf(e.x,d.x-.05),d.x)
				head.reverse()
				if luck<.20 and wide>long*.8:
					var left: Vector2 = foot[0].lerp(head[-1],dice.randf_range(.40,.60))
					var right: Vector2 = foot[-1].lerp(head[0],dice.randf_range(.40,.60))
					parts = [foot+[right,left],[left,right]+head]
				else:
					parts = [foot+head]
			elif luck<.20 and wide>long*.8:
				# 위아래로 포갠 납작한 돌 둘
				var f := dice.randf_range(.38,.62)
				var g := clampf(f+dice.randf_range(-.18,.18),.3,.7)
				var left := a.lerp(e,f)
				var right := c.lerp(d,g)
				parts = [[a,under,c,right,left],[left,right,d,above,e]]
			elif luck<.44:
				# 귀퉁이에 박은 세모난 잔돌
				var cut := dice.randf_range(.28,.46)
				var q := d.lerp(above,cut*1.3)
				var r := d.lerp(c,cut)
				parts = [[a,under,c,r,q,above,e],[r,d,q]]
			else:
				parts = [[a,under,c,d,above,e]]
			for part_of: Array in parts:
				lay(PackedVector2Array(part_of),region,keys,gap,bulge)
			lean_of = tip
			s = next

# 돌 하나의 자리를 담 테두리와 모서리돌에 맞춰 깎아 세운다.
func lay(cell: PackedVector2Array,region: PackedVector2Array,keys: Array[Rect2],gap: float,bulge: float) -> void:
	var shapes: Array = Geometry2D.intersect_polygons(cell,region)
	for r in keys:
		var left := []
		for shape: PackedVector2Array in shapes:
			left.append_array(Geometry2D.clip_polygons(shape,PackedVector2Array([r.position,r.position+Vector2(r.size.x,0),r.end,r.position+Vector2(0,r.size.y)])))
		shapes = left
	for shape: PackedVector2Array in shapes:
		for inner: PackedVector2Array in Geometry2D.offset_polygon(shape,-gap,Geometry2D.JOIN_MITER):
			var area := 0.
			var around := 0.
			for n in inner.size():
				area += inner[n].cross(inner[(n+1)%inner.size()])*.5
				around += inner[n].distance_to(inner[(n+1)%inner.size()])
			if absf(area)>maxf(.004,around*.016):
				stone(inner,bulge)

# 모서리에 물리는 큰 돌을 놓고 그 자리를 돌려준다.
func quoins(corners: Array,gap: float,bulge: float) -> Array[Rect2]:
	var total: float = ends[-1]
	var keys: Array[Rect2] = []
	for side: int in corners:
		var s := total*side
		var count := roundi((top_at(s)-floor_at(s))/quoin.x)
		var tall := (top_at(s)-floor_at(s))/count
		for j in count:
			# 두 면에서 긴 쪽과 짧은 쪽이 서로 엇갈린다.
			var wide := (quoin.y if (j+side)%2==0 else quoin.z)+.05*sin(j*2.7+side)
			keys.append(Rect2(0. if side==0 else total-wide,floor_at(s)+j*tall,wide,tall))
			corner(keys[-1],side,j,gap,bulge)
	return keys

## 네모난 블록을 반씩 어긋나게 쌓은 면. long과 tall은 블록 하나의 크기다.
func courses(long: float,tall: float,gap := .004,bulge := .012) -> void:
	if later(&"courses",[long,tall,gap,bulge]):
		return
	var region := PackedVector2Array()
	var base := INF
	var peak := -INF
	for i in ends.size():
		region.append(Vector2(ends[i],low[i]))
		base = minf(base,low[i])
		peak = maxf(peak,high[i])
	for i in range(ends.size()-1,-1,-1):
		region.append(Vector2(ends[i],high[i]))
	base = floorf(base/tall)*tall
	var total: float = ends[-1]
	for j in ceili((peak-base)/tall):
		for k in range(-1,ceili(total/long)+1):
			var at := Vector2((k+(bond if j%2 else 0.))*long,base+j*tall)
			var cell := PackedVector2Array([at,at+Vector2(long,0),at+Vector2(long,tall),at+Vector2(0,tall)])
			# 꺾이는 자리에서 블록이 두 면에 걸치면 그 자리에서 자른다.
			var cuts := [at.x]
			for s in ends:
				if s>at.x+.01 and s<at.x+long-.01:
					cuts.append(s)
			cuts.append(at.x+long)
			for c in cuts.size()-1:
				var piece := PackedVector2Array([Vector2(cuts[c],at.y),Vector2(cuts[c+1],at.y),Vector2(cuts[c+1],at.y+tall),Vector2(cuts[c],at.y+tall)])
				for shape: PackedVector2Array in Geometry2D.intersect_polygons(piece,region):
					for inner: PackedVector2Array in Geometry2D.offset_polygon(shape,-gap,Geometry2D.JOIN_MITER):
						block(inner,bulge)

## 앞면을 거칠게 떼어 낸 네모난 돌을 줄 맞춰 쌓은 석축. 줄마다 키가 다르고 돌마다 길이가 다르다.
## 줄의 높이는 절대 높이로 정해 모서리의 두 면이 이어진다.
func ashlar(long: float,tall: float,gap := .006,bulge := .035,corners := []) -> void:
	if later(&"ashlar",[long,tall,gap,bulge,corners]):
		return
	var keys := quoins(corners,gap,bulge)
	var region := PackedVector2Array()
	var base := INF
	var peak := -INF
	for i in ends.size():
		region.append(Vector2(ends[i],low[i]))
		base = minf(base,low[i])
		peak = maxf(peak,high[i])
	for i in range(ends.size()-1,-1,-1):
		region.append(Vector2(ends[i],high[i]))
	var y := base
	var j := 0
	while y<peak:
		var top := y+tall*(1.+.22*sin(j*2.3+1.)+.10*sin(j*5.1))
		if peak-top<tall*.5:
			top = peak
		var s := -dice.randf()*long
		while s<ends[-1]:
			var next := s+long*dice.randf_range(.62,1.45)
			var cuts := [s]
			for e in ends.slice(1,-1):
				if e>s+.12 and e<next-.12:
					cuts.append(e)
				elif absf(e-next)<=.12:
					next = e
			cuts.append(next)
			for c in cuts.size()-1:
				# 줄눈은 자로 그은 듯 곧지 않고 돌마다 조금씩 기운다.
				var q := PackedVector2Array([Vector2(cuts[c],y),Vector2(cuts[c+1],y),Vector2(cuts[c+1],top),Vector2(cuts[c],top)])
				for k in 4:
					var from := q[k]
					q[k].y += .032*sway.y*noise.get_noise_2d(from.x*2.2,from.y*3.)
					if sway.x>0.:
						q[k].x += sway.x*noise.get_noise_2d(from.x*4.+60.,from.y*7.)
				var shapes: Array = Geometry2D.intersect_polygons(q,region)
				for r in keys:
					var left := []
					for shape: PackedVector2Array in shapes:
						left.append_array(Geometry2D.clip_polygons(shape,PackedVector2Array([r.position,r.position+Vector2(r.size.x,0),r.end,r.position+Vector2(0,r.size.y)])))
					shapes = left
				for shape: PackedVector2Array in shapes:
					for inner: PackedVector2Array in Geometry2D.offset_polygon(shape,-gap,Geometry2D.JOIN_MITER):
						stone(inner,bulge)
			s = next
		y = top
		j += 1

# 모서리만 살짝 깎인 블록 하나
func block(shape: PackedVector2Array,bulge: float) -> void:
	var mid := Vector2.ZERO
	var area := 0.
	for i in shape.size():
		mid += shape[i]/shape.size()
		area += shape[i].cross(shape[(i+1)%shape.size()])*.5
	if absf(area)<.0012:
		return
	if area<0.:
		shape.reverse()
	var tone := tone_of()
	var dim := Color(tone.r*.40,tone.g*.39,tone.b*.36)
	var shift := Vector2(dice.randf(),dice.randf())*4.
	var tilt := Vector2(dice.randf_range(-.012,.012),dice.randf_range(-.012,.012))
	var push := dice.randf_range(-.0025,.0025)
	# 납작한 블록은 조금만 기울여도 귀가 줄눈 뒤로 숨는다.
	if flat:
		tilt *= .3
		push *= .3
	var last := []
	var steps := [[0.,-.022,dim],[.0015,bulge*.35+push,tone.lerp(dim,.35)],[chamfer,bulge+push,tone]]
	if flat:
		steps.append([chamfer+.004,bulge+push,tone])
	for ring: Array in steps:
		var row := []
		for i in shape.size():
			var a := (shape[i]-shape[i-1]).normalized()
			var c := (shape[(i+1)%shape.size()]-shape[i]).normalized()
			var n := Vector2(-a.y,a.x)
			var m := Vector2(-c.y,c.x)
			var p: Vector2 = shape[i]+(n+m)/maxf(1.+n.dot(m),.4)*ring[0]
			row.append([p,ring[1]+((p-mid).dot(tilt) if ring[1]>0. else 0.),ring[2]])
		if last:
			for i in shape.size():
				var j := (i+1)%shape.size()
				for q: Array in [last[i],last[j],row[j],last[i],row[j],row[i]]:
					put(q[0],q[1],q[2],shift)
		last = row
	for i in range(1,shape.size()-1):
		for q: Array in [last[0],last[i],last[i+1]]:
			put(q[0],q[1],q[2],shift)

func halve(cell: PackedVector2Array,at: Vector2,way: Vector2) -> PackedVector2Array:
	var left := PackedVector2Array()
	for i in cell.size():
		var a := cell[i]
		var c := cell[(i+1)%cell.size()]
		var da := (a-at).dot(way)
		var dc := (c-at).dot(way)
		if da<=0.:
			left.append(a)
		if (da<0. and dc>0.) or (da>0. and dc<0.):
			left.append(a.lerp(c,da/(da-dc)))
	return left

func tone_of() -> Color:
	var tone := Color(tones[dice.randi()%tones.size()] as String)
	var gain := dice.randf_range(shade.x,shade.y)
	return Color(tone.r*gain,tone.g*gain,tone.b*gain)

# 담 윗선에서 내려온 깊이에 따라 바랜 빛을 섞는다. 경계는 돌마다 들쭉날쭉해 띠로 보이지 않는다.
func bleached(tone: Color,at: Vector2) -> Color:
	var light := Color(pale[dice.randi()%pale.size()] as String)
	var gain := dice.randf_range(shade.x,shade.y)
	var reach := lerpf(fade[1],fade[3],smoothstep(fade[0],fade[2],at.x))
	var deep := top_at(at.x)-at.y-reach+dice.randf_range(-.38,.38)+.5*noise.get_noise_2d(at.x*2.+30.,at.y*2.)
	return tone.lerp(Color(light.r*gain,light.g*gain,light.b*gain),1.-smoothstep(-.35,.45,deep))

# 둘레를 잘게 나누고 뾰족한 귀를 깎아, 틈에서 솟아 가운데가 부푼 돌을 만든다.
func stone(shape: PackedVector2Array,bulge: float) -> void:
	if later(&"stone",[shape,bulge]):
		return
	var area := 0.
	var mid := Vector2.ZERO
	for i in shape.size():
		var a := shape[i]
		var c := shape[(i+1)%shape.size()]
		area += a.cross(c)*.5
		mid += (a+c)*a.cross(c)/6.
	if absf(area)<.004:
		return
	mid /= area
	var rim := PackedVector2Array()
	for i in shape.size():
		var a := shape[i]
		var c := shape[(i+1)%shape.size()]
		var parts := maxi(1,roundi(a.distance_to(c)/.10))
		for k in parts:
			rim.append(a.lerp(c,float(k)/parts))
	var soft := PackedVector2Array()
	for i in rim.size():
		soft.append(rim[i].lerp((rim[i-1]+rim[(i+1)%rim.size()])*.5,.20*roundness)+Vector2(dice.randf_range(-ragged,ragged),dice.randf_range(-ragged,ragged)))
	if area<0.:
		soft.reverse()
	var tone := tone_of()
	if pale:
		tone = bleached(tone,mid)
	var dim := Color(tone.r*.42,tone.g*.40,tone.b*.36).lerp(mud,mortar)
	var shift := Vector2(dice.randf(),dice.randf())*4.
	var tilt := Vector2(dice.randf_range(-.07,.07),dice.randf_range(-.07,.07))*roundness
	var high_of := bulge*dice.randf_range(.65,1.25)*clampf(sqrt(absf(area))/.36,.45,1.15)
	# 고리마다 [안으로 들어간 거리, 솟은 정도, 색]
	var rings := []
	var steps := [[0.,lerpf(-.050,-.012,mortar),dim],[.004*roundness,high_of*.35,tone.lerp(dim,.22)],[.017*roundness,high_of*.82,tone],[.075,high_of,tone]]
	if chip>0.:
		# 앞면 안쪽에도 점을 두어 정으로 떼어 낸 자국을 실제로 파낸다. 셋째 값 뒤는 가운데까지의 비율이다.
		steps.append([.0,high_of,tone,.55])
		steps.append([.0,high_of,tone,.78])
	for ring: Array in steps:
		var row := []
		for q in soft:
			var far := q.distance_to(mid)
			var p := q.move_toward(mid,minf(ring[0],far*.62))
			if chip>0. and ring[0]>.05:
				p = q.move_toward(mid,minf(.05,far*.34))
			elif ring.size()>3:
				p = q.lerp(mid,ring[3])
			var rise: float = ring[1]
			if rise>0.:
				rise += (p-mid).dot(tilt)+.030*noise.get_noise_2d(p.x*13.+shift.x*9.,p.y*13.)
				if chip>0. and ring[1]>=high_of:
					rise += chip*(noise.get_noise_2d(p.x*24.+shift.y*31.,p.y*24.)+.7*noise.get_noise_2d(p.x*52.,p.y*52.+shift.x*31.))
			# 옆면은 앞면의 그림이 늘어나지 않게 파고든 깊이만큼 그림 자리를 밀어 준다.
			row.append([p,maxf(rise,.004) if ring[1]>0. else rise,ring[2],(q-mid).normalized()*(.06 if ring[1]<0. else .02 if ring[0]<.01 else 0.)])
		rings.append(row)
	var last := rings.size()-1
	for r in last:
		for i in soft.size():
			var j := (i+1)%soft.size()
			for q: Array in [rings[r][i],rings[r][j],rings[r+1][j],rings[r][i],rings[r+1][j],rings[r+1][i]]:
				put(q[0],q[1],q[2],shift,q[3])
	for i in soft.size():
		for q: Array in [rings[last][i],rings[last][(i+1)%soft.size()],[mid,high_of*1.04,tone]]:
			put(q[0],q[1],q[2],shift)

# 모서리를 감싸는 네모난 돌의 한 면. 모서리 쪽은 옆면과 이어지도록 깎지 않는다.
func corner(r: Rect2,side: int,j: int,gap: float,bulge: float) -> void:
	var dice_keep := dice.state
	dice.seed = 900+j
	var tone := tone_of()
	var shift := Vector2(dice.randf(),dice.randf())*4.
	dice.state = dice_keep
	var dim := Color(tone.r*.42,tone.g*.40,tone.b*.36).lerp(mud,mortar)
	var us := [0.,.05,.25,.55,.80,.93,.985,1.]
	var vs := [0.,.03,.11,.35,.65,.89,.97,1.]
	var grid := []
	for v: float in vs:
		var row := []
		for u: float in us:
			var from := u*(r.size.x-gap)
			var q := Vector2(r.position.x+from if side==0 else r.end.x-from,r.position.y+gap*.5+v*(r.size.y-gap))
			var edge := minf(minf(v,1.-v)*r.size.y,(1.-u)*r.size.x)
			var rise := -.055
			if edge>.001:
				rise = bulge*.9*(1.-exp(-edge/.022))+.014*noise.get_noise_2d(from*9.*(1. if side==0 else -1.),q.y*11.)
				if u==0.:
					rise -= .006
			row.append([q,rise,dim if edge<=.001 else tone])
		grid.append(row)
	for a in vs.size()-1:
		for b in us.size()-1:
			var c := [grid[a][b],grid[a][b+1],grid[a+1][b+1],grid[a+1][b]]
			if side==1:
				c = [c[1],c[0],c[3],c[2]]
			for q: Array in [c[0],c[1],c[2],c[0],c[2],c[3]]:
				put(q[0],q[1],q[2],shift)

## 돌 뒤로 물러나 틈을 채우는 흙과 이끼
func backing() -> void:
	if later(&"backing",[]):
		return
	for i in ends.size()-1:
		var parts := maxi(1,roundi((ends[i+1]-ends[i])/.5))
		for k in parts:
			var s0 := lerpf(ends[i],ends[i+1],float(k)/parts)
			var s1 := lerpf(ends[i],ends[i+1],float(k+1)/parts)
			for j in 6:
				var c := []
				for q: Vector2 in [Vector2(s0,j),Vector2(s1,j),Vector2(s1,j+1),Vector2(s0,j+1)]:
					c.append(Vector2(q.x,lerpf(floor_at(q.x),top_at(q.x),q.y/6.)))
				for q: Vector2 in [c[0],c[1],c[2],c[0],c[2],c[3]]:
					var moss := smoothstep(-.05,.3,noise.get_noise_2d(q.x*3.,q.y*3.+9.))
					put(q,lerpf(-.045,-.008,mortar),mud.lerp(Color(.31,.36,.17),moss*(1.-.85*mortar)),Vector2.ZERO)

# 벽을 쌓는 일을 바로 하지 않고 그때의 설정과 함께 적어 둔다.
func later(work: StringName,given: Array) -> bool:
	if laying:
		return false
	jobs.append([work,given.duplicate(true),settings()])
	return true

# 물려받은 벽이 더한 것까지, 모양을 정하는 값 모두
func settings() -> Dictionary:
	var all := {}
	for item: Dictionary in get_property_list():
		if item.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not item.name in ["tool","noise","dice","held","jobs","laying"]:
			var now: Variant = get(item.name)
			all[item.name] = now.duplicate() if now is Array else now
	return all

# 덧바른 자리는 함수로 받으므로 벽면을 10cm 마다 불러 본 값과 그 함수가 있는 코드로 견준다.
func smeared(patch: Callable) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var base: float = low.min()
	for i in ceili(ends[-1]*10.)+1:
		for j in ceili((float(high.max())-base)*10.)+1:
			out.append(patch.call(Vector2(i*.1,base+j*.1)))
	return out

# 다른 파일 안에서 물려받은 벽은 제 글을 모르므로 그 파일을 더해 돌려준다.
func code_of() -> Array:
	return [get_script()]

func mesh() -> ArrayMesh:
	var code := code_of()
	var given := [dice.seed,dice.state,noise.seed,noise.frequency]
	for job: Array in jobs:
		var had: Dictionary = job[2].duplicate()
		var patch: Callable = had.smear
		had.erase("smear")
		if patch.is_valid():
			var owner := patch.get_object()
			if not owner or not owner.get_script():
				return lay_all()
			if not owner.get_script() in code:
				code.append(owner.get_script())
			had["smeared"] = smeared(patch)
		given.append([job[0],job[1],had])
	return HareVault.mesh(code,given,lay_all)

# 줄눈이 곧은 시멘트 블록으로만 쌓은 담인지. 돌 재질을 입히지 않는다.
func blocks() -> bool:
	return jobs.any(func(job: Array) -> bool: return job[0]==&"courses")

func lay_all() -> ArrayMesh:
	laying = true
	for job: Array in jobs:
		for name: String in job[2]:
			set(name,job[2][name])
		callv(job[0],job[1])
	jobs.clear()
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	return tool.commit()
