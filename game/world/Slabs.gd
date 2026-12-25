class_name HareSlabs
## 상점가의 돌바닥 모형. 돌 한 장이 저마다 평평한 판이고 이웃과 높이와 기울기가 조금씩 다르다.
## 길 가운데는 완만하게 볼록해 양쪽 배수선으로 물이 빠지고, 군데군데 꺼졌다. 판 나눔은 StreetSlab.gdshader 와 같다.
const ORIGIN := Vector2(268.5,-73.8)
const ALONG := Vector2(.9285,-.3714)
const ACROSS := Vector2(.3714,.9285)
## 굴곡을 넣는 범위(게임 x, z). 길 양 끝에서는 0으로 잦아든다.
const AREA := Rect2(253.,-112.,88.,48.)
const FROM := -13.
const TO := 58.
# 가운데가 배수선보다 높은 만큼과 꺼진 곳의 깊이(m). 사진의 비친 빛이 배수선 쪽으로 어두워지는 정도에서 어림했다.
const CROWN := .040
const DIP := .018
# 판마다 다른 높이와 기울기. 턱은 커도 7mm 안팎이라 걸리지 않는다.
const STEP := .0025
const TILT := .0065
# 바닥 자국과 물건까지 함께 올리는 높이. 기운 판의 낮은 귀로 땅이 비치지 않는다.
const BASE := .010
# 땅 위로 띄우는 높이
const OVER := .014
# 배수선 홈의 반 폭
const SLOT := .050
# 맨홀(ORIGIN 에서 게임 x, z 로). 사진 N290 H270 에서 서쪽 흰 돌 바로 너머에 있다.
const LID := Vector2(-4.47,.25)
# 바닥에 끼운 뚜껑(길을 따라, 가로질러, 두 쪽의 반 폭, 모서리 수, 쇠살인지). 자리는 사진 N277·N290 에서 쟀다.
const LIDS := [[-4.243,-1.428,.333,.333,40,false],[14.522,-1.838,.195,.195,4,false],
	# 횡단 흰 돌 사이의 맨홀(N290 H135), 길 가운데의 작은 둥근 뚜껑(N277 H045)
	[1.43,2.36,.32,.32,40,false],[12.77,-1.08,.17,.17,28,false],
	# 남쪽 배수선에 걸친 둘(N277 H135)
	[14.32,3.02,.215,.215,4,false],[11.93,2.93,.24,.15,4,false],
	# 셔터 앞의 쇠살과 작은 뚜껑(N277 H000). 사진보다 턱이 넓어 25cm 길 쪽으로 냈다.
	[13.60,-3.24,.15,.08,4,true],[13.17,-3.22,.055,.055,16,false]]
# 따로 끼운 흰 돌(왼쪽, 위, 오른쪽, 아래). 셰이더의 BANDS 와 같다.
const BANDS := [[-1.42,-3.89,1.62,-3.43],[-1.42,-2.90,2.09,-2.46],[-1.96,-2.08,2.15,-1.61],[-1.73,-1.15,2.22,-.69],
	[-1.91,-.21,2.24,.24],[-1.86,.73,2.26,1.18],[-1.70,1.64,2.33,2.09],[-1.40,2.43,1.06,2.88],[1.80,2.40,2.47,2.85],
	[-1.42,3.28,2.46,3.76],[-3.86,-2.25,-3.38,.46],[4.02,.38,4.48,3.04]]

# 서쪽 어귀(N297). 이 선의 서쪽은 판이 길을 가로질러 놓이고 배수선도 다른 자리에 있다. 사진을 바닥으로 펴서 쟀다.
const JOIN := -3.87
# 판의 크기(길을 따라, 가로질러)와 줄눈이 시작하는 자리
const WIDE := Vector2(.79,1.06)
const START := Vector2(-13.97,.02)
# 북쪽 배수선은 점자 줄 1m 앞에서 끝난다(N297 H315). 남쪽 끝은 사진에서 차에 가려 북쪽과 나란히 두었고, 두 끝은 모르타르로 막는다.
const WEST_NORTH := -2.38
const WEST_END := -12.3
const WEST_SOUTH := 3.12

static var facade := PackedVector2Array()

static func along(p: Vector2) -> Vector2:
	return Vector2((p-ORIGIN).dot(ALONG),(p-ORIGIN).dot(ACROSS))

static func back(q: Vector2) -> Vector2:
	return ORIGIN+ALONG*q.x+ACROSS*q.y

# 양쪽 배수선(북쪽, 남쪽). 셰이더의 north·south 와 같다.
static func north(x: float) -> float:
	return lerpf(lerpf(-3.10,-2.38,smoothstep(-13.,-4.,x)),-2.58,smoothstep(0.,21.,x))

static func south(x: float) -> float:
	return lerpf(3.12,2.80,smoothstep(0.,21.,x))

static func dice(c: Vector2) -> float:
	return fposmod(sin(c.dot(Vector2(127.1,311.7)))*43758.5453,1.)

static func swell(q: Vector2,size: Vector2) -> float:
	var u := q/size
	var c := u.floor()
	var f := u-c
	f = f*f*(Vector2(3.,3.)-2.*f)
	return lerpf(lerpf(dice(c),dice(c+Vector2(1,0)),f.x),lerpf(dice(c+Vector2(0,1)),dice(c+Vector2.ONE),f.x),f.y)

## 꺼진 정도 0~1. 물이 여기에 먼저 고인다.
static func hollow(q: Vector2) -> float:
	return smoothstep(.48,.86,swell(q+Vector2(3.,7.),Vector2(2.9,1.7))*.72+swell(q,Vector2(1.3,1.1))*.28)

## 구운 땅 위로 길이 볼록한 만큼(m). 늘 0 이상이라 땅이 비치지 않는다.
static func lift(p: Vector2) -> float:
	var q := along(p)
	var fade := ends(q.x)*(1.-smoothstep(4.7,5.6,absf(q.y)))
	if fade<=0.:
		return 0.
	var a := north(q.x)
	var b := south(q.x)
	var t := clampf((q.y-a)/(b-a),0.,1.)
	var arch := 4.*t*(1.-t)
	return fade*(BASE+maxf(0.,CROWN*arch-DIP*hollow(q)*minf(1.,arch*1.6)))

# 길 가운데의 땅 높이(길을 따라, m). 구운 땅은 샛길 어귀에서 1m 사이에 15cm 꺼져 돌이 구겨져 보였다.
const GRADE := [Vector2(-12.,3.10),Vector2(-9.,3.138),Vector2(-6.,3.165),Vector2(-4.,3.215),Vector2(-2.,3.268),Vector2(0.,3.325),Vector2(1.5,3.36)]

static func grade(x: float) -> float:
	for i in GRADE.size()-1:
		if x<GRADE[i+1].x:
			return lerpf(GRADE[i].y,GRADE[i+1].y,(x-GRADE[i].x)/(GRADE[i+1].x-GRADE[i].x))
	return GRADE[-1].y

## 걷는 바닥 높이. 남쪽 길가의 꺼진 땅을 길 가운데 높이로 메우고, 샛길(BackLane.gd)로는 2m 에 걸쳐 내려간다.
static func floor_at(p: Vector2,ground: float) -> float:
	var q := along(p)
	if is_finite(ground) and q.x>GRADE[0].x and q.x<GRADE[-1].x and q.y>-1.5 and q.y<4.7:
		var lane := smoothstep(-9.4,-7.,q.x)*(1.-smoothstep(-5.2,-2.6,q.x))*smoothstep(2.3,4.6,q.y)
		ground = maxf(ground,grade(q.x)-.20*lane-.20*(1.-smoothstep(-1.5,0.,q.y))-.10*(1.-smoothstep(-12.,-10.,q.x)))
	# 육교 계단 앞은 계단참(3.36m)까지 턱 없이 올라간다(N290 H000).
	if is_finite(ground) and q.x>-3.8 and q.x<1.5 and q.y>-5.6 and q.y<-3.2:
		var rise := smoothstep(-3.8,-2.2,q.x)*(1.-smoothstep(-4.8,-3.2,q.y))
		ground = maxf(ground,lerpf(grade(q.x)-.02,3.355,rise))
	return ground+lift(p)

static func ends(x: float) -> float:
	return smoothstep(FROM,FROM+3.,x)*(1.-smoothstep(TO-5.,TO,x))

## outline 은 게임 x, z. height 는 lift 가 든 바닥 높이, top 은 땅이 뚫고 나오지 않는 높이를 돌려준다.
## ground 는 걷는 높이 그대로다. 저장해 둔 바닥을 써도 되는지는 길 둘레의 땅 높이를 12.5cm 마다 견줘 정한다.
static func build(outline: PackedVector2Array,top: Callable,ground: Callable,code: Array) -> ArrayMesh:
	var box := Rect2(outline[0],Vector2.ZERO)
	for p in outline:
		box = box.expand(p)
	box = box.grow(2.)
	var near: PackedVector2Array = Geometry2D.offset_polygon(outline,2.)[0]
	var level := PackedFloat32Array()
	for i in range(floori(box.position.x*8.),ceili(box.end.x*8.)):
		# 이 줄에서 길 둘레에 드는 구간만 본다.
		for run in Geometry2D.intersect_polyline_with_polygon([Vector2(i*.125,box.position.y),Vector2(i*.125,box.end.y)],near):
			var from := minf(run[0].y,run[-1].y)
			var to := maxf(run[0].y,run[-1].y)
			for j in range(ceili(from*8.),floori(to*8.)+1):
				level.append(ground.call(Vector2(i,j)*.125))
	return HareVault.mesh([HareSlabs]+code,[outline,level],lay_out.bind(outline,top))

static func lay_out(outline: PackedVector2Array,top: Callable) -> ArrayMesh:
	var edge := PackedVector2Array()
	var least := Vector2(INF,INF)
	var most := -least
	for p in outline:
		var q := along(p)
		edge.append(q)
		least = least.min(q)
		most = most.max(q)
	# 배수선으로 나눈 세 띠. 가운데와 가장자리는 판 크기가 다르다.
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	var x := maxf(JOIN,floorf(least.x)-1.)
	while x<=most.x+1.:
		a.append(Vector2(x,north(x)))
		b.append(Vector2(x,south(x)))
		x += .5
	var hole: Array[PackedVector2Array] = []
	for c: Array in LIDS:
		hole.append(ring(Vector2(c[0],c[1]),Vector2(c[2],c[3]),c[4]))
	facade = PackedVector2Array()
	for i in edge.size():
		var p := edge[i]
		var n := edge[(i+1)%edge.size()]
		# 길을 따라 난 변만 가게 벽이다. 길을 가로지르는 끝은 뺀다.
		if absf((n-p).normalized().x)>.8:
			facade.append_array([p,n])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for band in 3 if a.size()>1 else 0:
		var size := Vector2(.9,.6) if band==1 else Vector2(.6,.6)
		var region := PackedVector2Array()
		if band==1:
			region = shifted(a,SLOT)
			var far := shifted(b,-SLOT)
			far.reverse()
			region.append_array(far)
		else:
			var y := least.y-1. if band==0 else most.y+1.
			region = shifted(a,-SLOT) if band==0 else shifted(b,SLOT)
			region.append(Vector2(region[-1].x,y))
			region.append(Vector2(region[0].x,y))
		for part: PackedVector2Array in Geometry2D.intersect_polygons(edge,region):
			lay(tool,part,size,band,top,hole)
	var mouth: Array[PackedVector2Array] = [PackedVector2Array([Vector2(least.x-1.,least.y-1.),Vector2(JOIN,least.y-1.),Vector2(JOIN,most.y+1.),Vector2(least.x-1.,most.y+1.)])]
	var drains := []
	for item: Array in [[WEST_END,WEST_NORTH],[WEST_END,WEST_SOUTH]]:
		var line := PackedVector2Array()
		var steps := ceili((JOIN-float(item[0]))/.5)
		for i in steps+1:
			line.append(Vector2(lerpf(item[0],JOIN,float(i)/steps),item[1]))
		drains.append(line)
		plug(tool,line[0],edge,top)
		var gap := PackedVector2Array([Vector2(item[0],item[1]-SLOT),Vector2(JOIN+1.,item[1]-SLOT),Vector2(JOIN+1.,item[1]+SLOT),Vector2(item[0],item[1]+SLOT)])
		var rest: Array[PackedVector2Array] = []
		for part in mouth:
			rest.append_array(Geometry2D.clip_polygons(part,gap))
		mouth = rest
	for part in mouth:
		for inner in Geometry2D.intersect_polygons(edge,part):
			across(tool,inner,top,hole)
	for i in BANDS.size():
		bar(tool,BANDS[i],i,edge,top,hole)
	for rail: Array in [[a,1.],[b,-1.],[drains[0],1.],[drains[1],-1.]]:
		gutter(tool,rail[0],rail[1],edge,top)
	for c: Array in LIDS:
		if Geometry2D.is_point_in_polygon(Vector2(c[0],c[1]),edge):
			lid(tool,Vector2(c[0],c[1]),Vector2(c[2],c[3]),c[4],c[5],top)
	return tool.commit()

# 흰 돌 띠. 90cm 안팎으로 끊어 저마다 조금 다른 높이로 놓는다.
static func bar(tool: SurfaceTool,r: Array,id: int,edge: PackedVector2Array,top: Callable,hole: Array[PackedVector2Array]) -> void:
	var from := Vector2(r[0],r[1])
	var size := Vector2(r[2],r[3])-from
	var lengthwise := size.x>size.y
	var count := maxi(1,roundi(maxf(size.x,size.y)/.9))
	var step := size/Vector2(count,1) if lengthwise else size/Vector2(1,count)
	for k in count:
		var at := from+(Vector2(step.x*k,0) if lengthwise else Vector2(0,step.y*k))
		for part in Geometry2D.intersect_polygons(PackedVector2Array([at,at+Vector2(step.x,0),at+step,at+Vector2(0,step.y)]),edge):
			for piece in without(part,hole):
				if piece.size()>2:
					stone(tool,piece,at+step*.5,step,Vector2(k+id*13.,71.),top)

# 구멍을 뺀 나머지. 구멍이 안에 통째로 들면 가운데를 갈라 두 조각으로 뺀다.
static func without(part: PackedVector2Array,cuts: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var rest: Array[PackedVector2Array] = [part]
	for cut in cuts:
		var left: Array[PackedVector2Array] = []
		for piece in rest:
			var got := Geometry2D.clip_polygons(piece,cut)
			if got.size()>1 and got.any(func(g: PackedVector2Array) -> bool: return Geometry2D.is_polygon_clockwise(g)):
				got.clear()
				var x := (cut[0].x+cut[cut.size()/2].x)*.5
				for from: float in [x-9.,x]:
					var side := PackedVector2Array([Vector2(from,-99),Vector2(from+9.,-99),Vector2(from+9.,99),Vector2(from,99)])
					for half in Geometry2D.intersect_polygons(piece,side):
						got.append_array(Geometry2D.clip_polygons(half,cut))
			left.append_array(got)
		rest = left
	return rest

static func shifted(row: PackedVector2Array,by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in row:
		out.append(q+Vector2(0,by))
	return out

# 반 폭이 1인 둘레의 i 번째 점
static func corner(i: int,sides: int) -> Vector2:
	return Vector2.from_angle(TAU*(i+.5)/sides)/cos(PI/sides)

static func ring(mid: Vector2,r: Vector2,sides: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in sides:
		out.append(mid+corner(i,sides)*r)
	return out

static func place(q: Vector2,down: float,top: Callable) -> Vector3:
	var flat := back(q)
	return Vector3(flat.x,top.call(flat)+OVER-down,flat.y)

# 배수선. 4mm 가라앉은 쇠판과 그 옆으로 길게 트인 틈. 틈은 구운 땅에 묻히지 않을 만큼만 파고 속을 검게 칠한다. inner 는 길 가운데 쪽.
static func gutter(tool: SurfaceTool,row: PackedVector2Array,inner: float,edge: PackedVector2Array,top: Callable) -> void:
	# 가로 자리, 깊이, 다음 면의 부품 번호
	var inside := [[-SLOT,-.002,1.],[-SLOT,.004,2.],[.026,.004,2.],[.026,.0115,3.],[.042,.0115,2.],[.042,.003,2.],[SLOT,.003,1.],[SLOT,-.002,0.]]
	# 서쪽 어귀는 작은 구멍이 송송 뚫린 쇠판이 홈을 채우고, 양옆에 실금 같은 틈만 남는다. 구멍은 셰이더가 그린다.
	var mouth := [[-SLOT,-.002,1.],[-SLOT,.010,3.],[-SLOT+.005,.010,2.],[-SLOT+.005,.002,2.],[SLOT-.005,.002,2.],[SLOT-.005,.010,3.],[SLOT,.010,1.],[SLOT,-.002,0.]]
	# 배수선에 걸친 뚜껑 자리는 끊는다.
	var spans := []
	for i in row.size()-1:
		var parts := [[row[i],row[i+1]]]
		for c: Array in LIDS:
			if absf(row[i].y-c[1])>c[3]+SLOT:
				continue
			var next := []
			for s: Array in parts:
				var from: float = s[0].x
				var to: float = s[1].x
				for cut: Array in [[from,minf(to,c[0]-c[2])],[maxf(from,c[0]+c[2]),to]]:
					if cut[1]-cut[0]>.001:
						next.append([s[0].lerp(s[1],(cut[0]-from)/(to-from)),s[0].lerp(s[1],(cut[1]-from)/(to-from))])
			parts = next
		spans.append_array(parts)
	for span: Array in spans:
		if not Geometry2D.is_point_in_polygon((span[0]+span[1])*.5,edge):
			continue
		var shape: Array = mouth if maxf(span[0].x,span[1].x)<JOIN+.01 else inside
		for k in shape.size()-1:
			var s: Array = shape[k]
			var n: Array = shape[k+1]
			var a := place(span[0]+Vector2(0,s[0]*inner),s[1],top)
			var b := place(span[1]+Vector2(0,s[0]*inner),s[1],top)
			var c := place(span[1]+Vector2(0,n[0]*inner),n[1],top)
			var d := place(span[0]+Vector2(0,n[0]*inner),n[1],top)
			# 홈 안쪽에서 보이는 쪽이 앞이다.
			var see := Vector3.UP
			if is_equal_approx(s[0],n[0]):
				var side := ACROSS*inner*(1. if n[1]>s[1] else -1.)
				see = Vector3(side.x,0,side.y)
			for tri: Array in [[a,b,c],[a,c,d]]:
				face(tool,tri,Vector3.UP,Vector2(.5,s[2]),see)

# 배수선 끝을 막은 모르타르
static func plug(tool: SurfaceTool,at: Vector2,edge: PackedVector2Array,top: Callable) -> void:
	if not Geometry2D.is_point_in_polygon(at,edge):
		return
	var pts := []
	for off: Vector2 in [Vector2(-.012,-SLOT-.006),Vector2(.075,-SLOT-.002),Vector2(.066,SLOT+.004),Vector2(-.009,SLOT+.003)]:
		pts.append(place(at+off,-.003,top))
	face(tool,[pts[0],pts[1],pts[2]],Vector3.UP,Vector2(.5,5.),Vector3.UP)
	face(tool,[pts[0],pts[2],pts[3]],Vector3.UP,Vector2(.5,5.),Vector3.UP)

# 맨홀. 길과 같은 잔돌을 채운 뚜껑이 쇠테 안에 3mm 가라앉아 조금 기울어 있다.
static func lid(tool: SurfaceTool,mid: Vector2,r: Vector2,sides: int,grate: bool,top: Callable) -> void:
	var base: float = top.call(back(mid))+OVER
	var lean := Vector2(.007,-.005)
	# 둘레에서 들어온 거리, 깊이, 다음 면의 부품 번호
	var row := [[0.,.022,4.],[0.,-.001,4.],[.013,-.001,4.],[.013,.010,3.],[.019,.010,4.],[.019,.0025,4.],[.029,.0025,5.],[.029,.0045,5.],[INF,.0045,5.]]
	if r.x<.1:
		# 손바닥만 한 것은 돌을 채우지 않은 무쇠 뚜껑이다.
		row = [[0.,.022,4.],[0.,-.001,4.],[.008,-.001,4.],[.008,.003,4.],[INF,.003,4.]]
	if grate:
		row = [[0.,.022,4.],[0.,-.001,4.],[.013,-.001,4.],[.013,.010,3.],[INF,.010,3.]]
		var wide := r.x-.013
		for k in range(1,9):
			var x := lerpf(-wide,wide,k/9.)
			var flat := []
			for off: Vector2 in [Vector2(x-.006,-r.y+.013),Vector2(x+.006,-r.y+.013),Vector2(x+.006,r.y-.013),Vector2(x-.006,r.y-.013)]:
				var p := back(mid+off)
				flat.append(Vector3(p.x,base-.0005,p.y))
			face(tool,[flat[0],flat[1],flat[2]],Vector3.UP,Vector2(.6,4.),Vector3.UP)
			face(tool,[flat[0],flat[2],flat[3]],Vector3.UP,Vector2(.6,4.),Vector3.UP)
	for i in sides:
		var u := corner(i,sides)
		var v := corner(i+1,sides)
		for k in row.size()-1:
			var s: Array = row[k]
			var n: Array = row[k+1]
			var tilt := lean if k>3 else Vector2.ZERO
			var pts := []
			for item: Array in [[u,s],[v,s],[v,n],[u,n]]:
				var off: Vector2 = item[0]*(r-Vector2.ONE*item[1][0]) if is_finite(item[1][0]) else Vector2.ZERO
				var flat := back(mid+off)
				pts.append(Vector3(flat.x,base-item[1][1]+tilt.dot(off),flat.y))
			var see := Vector3.UP
			if is_equal_approx(s[0],n[0]):
				# 테의 바깥 옆면과 안쪽 옆면
				var way := back(mid+u+v)-back(mid)
				see = Vector3(way.x,0,way.y)*(1. if k in [0,4] else -1.)
			face(tool,[pts[0],pts[1],pts[2]],Vector3.UP,Vector2(.6,s[2]),see)
			if is_finite(n[0]):
				face(tool,[pts[0],pts[2],pts[3]],Vector3.UP,Vector2(.6,s[2]),see)

static func lay(tool: SurfaceTool,region: PackedVector2Array,size: Vector2,band: int,top: Callable,hole: Array[PackedVector2Array]) -> void:
	var box := Rect2(region[0],Vector2.ZERO)
	for q in region:
		box = box.expand(q)
	for row in range(floori(box.position.y/size.y),ceili(box.end.y/size.y)):
		var shift := posmod(row,2)*.5
		for col in range(floori(box.position.x/size.x+shift),ceili(box.end.x/size.x+shift)):
			var at := Vector2((col-shift)*size.x,row*size.y)
			var slab := PackedVector2Array([at,at+Vector2(size.x,0),at+size,at+Vector2(0,size.y)])
			for part: PackedVector2Array in Geometry2D.intersect_polygons(slab,region):
				if part.size()>2:
					fit(tool,part,at+size*.5,size,Vector2(col+band*57.,row),top,hole)

# 길을 가로질러 놓은 판. 줄마다 반 장씩 어긋난다.
static func across(tool: SurfaceTool,region: PackedVector2Array,top: Callable,hole: Array[PackedVector2Array]) -> void:
	var box := Rect2(region[0],Vector2.ZERO)
	for q in region:
		box = box.expand(q)
	for row in range(floori((box.position.x-START.x)/WIDE.x),ceili((box.end.x-START.x)/WIDE.x)):
		var shift := posmod(row,2)*.5
		for col in range(floori((box.position.y-START.y)/WIDE.y+shift),ceili((box.end.y-START.y)/WIDE.y+shift)):
			var at := START+Vector2(row,col-shift)*WIDE
			var slab := PackedVector2Array([at,at+Vector2(WIDE.x,0),at+WIDE,at+Vector2(0,WIDE.y)])
			for part: PackedVector2Array in Geometry2D.intersect_polygons(slab,region):
				if part.size()>2:
					fit(tool,part,at+WIDE*.5,WIDE,Vector2(col+400.,row),top,hole)

# 맨홀과 흰 돌 둘레에서 판을 잘라 맞춘다. 흰 돌은 제 높이로 따로 놓인다.
static func fit(tool: SurfaceTool,part: PackedVector2Array,mid: Vector2,size: Vector2,id: Vector2,top: Callable,hole: Array[PackedVector2Array]) -> void:
	var cuts := hole.duplicate()
	for i in BANDS.size():
		var r: Array = BANDS[i]
		if not Rect2(mid-size*.5,size).intersects(Rect2(r[0],r[1],r[2]-r[0],r[3]-r[1])):
			continue
		var pale := PackedVector2Array([Vector2(r[0],r[1]),Vector2(r[2],r[1]),Vector2(r[2],r[3]),Vector2(r[0],r[3])])
		cuts.append(pale)
	for piece in without(part,cuts):
		if piece.size()>2:
			stone(tool,piece,mid,size,id,top)

# 판 하나. 네 귀의 땅 높이에 평면을 맞추고 조금 기울인다. 땅이 휜 곳은 귀마다 맞춘다.
static func stone(tool: SurfaceTool,part: PackedVector2Array,mid: Vector2,size: Vector2,id: Vector2,top: Callable) -> void:
	var tall := PackedFloat32Array()
	for c: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		tall.append(top.call(back(mid+c*size*.5)))
	var level := (tall[0]+tall[1]+tall[2]+tall[3])*.25
	var lean := Vector2((tall[1]+tall[2]-tall[0]-tall[3])/size.x,(tall[2]+tall[3]-tall[0]-tall[1])/size.y)*.5
	# 땅이 판을 뚫고 나오지 않게 모자란 만큼 들고, 많이 휜 곳은 잘게 나눠 땅을 따른다.
	var short := 0.
	for x in 3:
		for y in 3:
			var off := Vector2(x-1,y-1)*size*.5
			short = maxf(short,top.call(back(mid+off))-level-lean.dot(off))
	var loose := ends(mid.x)
	lean += (Vector2(dice(id+Vector2(3,9)),dice(id+Vector2(17,5)))*2.-Vector2.ONE)*TILT*loose
	level += maxf(0.,short-.002)+(dice(id)*2.-1.)*STEP*loose
	var normal := Vector3(-lean.dot(Vector2(ALONG.x,ACROSS.x)),1.,-lean.dot(Vector2(ALONG.y,ACROSS.y))).normalized()
	var wet := Vector2(hollow(mid),0.)
	if short>.008:
		var fine := size/Vector2(ceilf(size.x/.23),ceilf(size.y/.23))
		for i in roundi(size.x/fine.x):
			for j in roundi(size.y/fine.y):
				var at := mid-size*.5+Vector2(i,j)*fine
				var tile := PackedVector2Array([at,at+Vector2(fine.x,0),at+fine,at+Vector2(0,fine.y)])
				for piece in Geometry2D.intersect_polygons(part,tile):
					var cut := Geometry2D.triangulate_polygon(piece)
					for k in range(0,cut.size(),3):
						face(tool,[place(piece[cut[k]],0.,top),place(piece[cut[k+1]],0.,top),place(piece[cut[k+2]],0.,top)],normal,wet,Vector3.UP)
		return
	var points := PackedVector3Array()
	for q in part:
		var flat := back(q)
		points.append(Vector3(flat.x,level+lean.dot(q-mid)+OVER,flat.y))
	var tri := Geometry2D.triangulate_polygon(part)
	for k in range(0,tri.size(),3):
		face(tool,[points[tri[k]],points[tri[k+1]],points[tri[k+2]]],normal,wet,Vector3.UP)
	# 이웃보다 높은 판의 옆면
	for i in points.size():
		var p := points[i]
		var n := points[(i+1)%points.size()]
		var out := (n-p).cross(Vector3.UP)
		if out.dot((p+n)*.5-Vector3(back(mid).x,p.y,back(mid).y))<0.:
			out = -out
		var low := Vector3.DOWN*.022
		face(tool,[p,n,n+low],normal,Vector2(wet.x,1.),out)
		face(tool,[p,n+low,p+low],normal,Vector2(wet.x,1.),out)

# 가게 벽에서 떨어진 거리(m). 벽 밑에 때가 낀다.
static func wall_gap(q: Vector2) -> float:
	var gap := 2.
	for i in range(0,facade.size(),2):
		gap = minf(gap,q.distance_to(Geometry2D.get_closest_point_to_segment(q,facade[i],facade[i+1])))
	return gap

# 앞면은 밖에서 보아 시계 방향이다.
static func face(tool: SurfaceTool,points: Array,normal: Vector3,wet: Vector2,out: Vector3) -> void:
	if (points[1]-points[0]).cross(points[2]-points[0]).dot(out)>0.:
		points.reverse()
	for p: Vector3 in points:
		tool.set_normal(normal)
		tool.set_uv(wet)
		tool.set_uv2(Vector2(wall_gap(along(Vector2(p.x,p.z))),0.))
		tool.add_vertex(p)
