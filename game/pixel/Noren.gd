extends Node3D
## 문에 거는 천(노렌). 폭마다 따로 매달린 진짜 천이라 늘어나지 않고, 머리와 어깨와 손에 걸리면 접히고 밀렸다가 뒤로 떨어진다.
## 다가서면 손이 폭 사이로 들어가 한쪽을 걷고, 고개를 조금 숙여 지나간다. 손과 고개는 시간이 아니라 걸어간 만큼 움직인다.
## 부모 가게의 +z 가 거리 쪽이다. 천의 모양은 여기서 셈하고 dot.gdshader 가 매듭 사이를 곡선으로 잇는다.
const ROWS := 12
const STEP := 1./60.
const FRONT := .092           # 봉 앞으로 천이 걸린 자리
const REACH := .62            # 팔이 닿는 데까지
var town: Control
var wide := 1.
var long := .5
var top := 2.
var parts := 3
var cols := 5
var hole := 9.                # 천 뒤로 트인 문간의 반너비. 그 밖으로는 벽이라 밀려 들어가지 않는다
var middle := 0.              # 그 문간의 가운데
var p := PackedVector3Array() # 매듭의 자리와 한 걸음 앞의 자리
var q := PackedVector3Array()
var knots: Image
var sheet: ImageTexture
var cloth: MeshInstance3D
var hand: MeshInstance3D
var rest := Vector2.ONE       # 매듭 사이의 길이(가로, 세로)
var left := 0.
var clock := 0.
var from := 0.                # 어느 쪽에서 들어섰나(+1 거리, -1 안쪽)
var slit := 0                 # 손을 넣는 틈: 이 번호의 폭을 걷는다
var palm := Vector3.ZERO
var was_palm := Vector3.ZERO
var was_eye := Vector3.INF
var held := 0.                # 손이 천을 쥔 정도
var up := 0.                  # 손이 올라온 정도
var guest := Vector3.INF      # 내가 아니라 다른 사람이 지날 때 그 머리의 자리(거리 기준). 손 없이 머리와 어깨로만 민다

func hang(town_in: Control,title: String,size_in: Vector2,top_in: float,parts_in: int,layers_in: int) -> void:
	town = town_in
	wide = size_in.x
	long = size_in.y
	top = top_in
	parts = parts_in
	cols = maxi(5,roundi(wide/parts/.068)+1)
	rest = Vector2(wide/parts/(cols-1),long/(ROWS-1))
	for n in parts:
		for r in ROWS:
			for c in cols:
				p.append(home(n,r,c))
	q = p.duplicate()
	knots = Image.create_empty(parts*cols,ROWS,false,Image.FORMAT_RGBF)
	sheet = ImageTexture.create_from_image(knots)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fine := Vector2i((cols-1)*4,(ROWS-1)*3)
	for n in parts:
		for i in fine.x:
			for j in fine.y:
				for k: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
					var u := (k+Vector2(i,j))/Vector2(fine)
					tool.set_normal(Vector3.BACK)
					tool.set_tangent(Plane(Vector3.RIGHT,1.))
					tool.set_uv(Vector2((n+u.x)/parts,u.y))
					tool.set_uv2(Vector2(n,u.x*(cols-1)))
					tool.add_vertex(Vector3(-wide*.5+wide/parts*(n+u.x),top-long*u.y,FRONT))
	cloth = MeshInstance3D.new()
	cloth.mesh = tool.commit()
	var mat: ShaderMaterial = town.skin(title).duplicate()
	town.extra.append(mat)
	mat.set_shader_parameter("strips",float(parts))
	mat.set_shader_parameter("hung",sheet)
	mat.set_shader_parameter("knots",Vector2(cols,ROWS))
	cloth.material_override = mat
	cloth.layers = layers_in
	cloth.extra_cull_margin = 1.
	add_child(cloth)
	arm()
	write()

func home(n: int,r: int,c: int) -> Vector3:
	return Vector3(-wide*.5+wide/parts*n+rest.x*c+(.0015 if c==0 else (-.0015 if c==cols-1 else 0.)),top-rest.y*r,FRONT)

func arm() -> void:
	var size_in: Vector2 = town.extent("hand")/Vector2(4,1)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	town.face("hand",Vector3(-size_in.x*.5,.125,0),Vector3.RIGHT,Vector3.DOWN,size_in,Vector2.ZERO,tool,Vector2i.ONE,true)
	hand = MeshInstance3D.new()
	hand.mesh = tool.commit()
	var mat: ShaderMaterial = town.skin("hand")
	if not mat.has_meta("arm"):
		var im: Vector2 = mat.get_shader_parameter("dots")
		mat.set_meta("arm",true)
		mat.set_shader_parameter("sheet",Vector2(4,1))
		mat.set_shader_parameter("dots",im/Vector2(4,1))
		mat.set_shader_parameter("bump",ImageTexture.create_from_image(town.picture("hand.norm")))
		mat.set_shader_parameter("bumpy",1.)
		mat.set_shader_parameter("mine",1.)
	hand.material_override = mat
	hand.layers = 4
	hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hand.visible = false
	hand.extra_cull_margin = 1.
	add_child(hand)

# 이 자리에서 고개를 숙이는 정도(0~1)
func nod(at: Vector3) -> float:
	var r := at-position
	return exp(-pow((r.z-FRONT)/.34,2.)) if absf(r.x)<wide*.5+.1 and r.y<top+.2 and r.y>top-1.2 else 0.

# at 은 가게 기준 눈의 자리, hole_in 은 천 뒤로 트인 [왼쪽, 오른쪽]
func move(delta: float,at: Vector3,hole_in: Vector2) -> void:
	hole = maxf(.01,(hole_in.y-hole_in.x)*.5)
	middle = (hole_in.x+hole_in.y)*.5-position.x
	var eye := at-position if guest==Vector3.INF else to_local(guest)
	if was_eye==Vector3.INF or was_eye.distance_to(eye)>1.:
		was_eye = eye
	var far := Vector2(eye.x,eye.z-FRONT).length()
	left = minf(left+delta,.14)
	var pace := STEP if far<3. else STEP*2.
	var n := int(left/pace)
	left -= n*pace
	for i in n:
		var e := was_eye.lerp(eye,float(i+1)/n)
		clock += pace
		reach(e,pace)
		step(e,pace,far<1.8)
	if n:
		was_eye = eye
		write()
	show_hand()

func reach(e: Vector3,dt: float) -> void:
	var z := e.z-FRONT
	if absf(z)>1. or from==0.:
		from = signf(z) if z!=0. else 1.
	var s := z*from
	var inside := absf(e.x)<wide*.5 and e.y<top+.2 and e.y>top-1.2
	var near_ := smoothstep(1.02,REACH,s) if inside and guest==Vector3.INF else 0.
	var open_ := smoothstep(REACH,.16,s)
	var gone := smoothstep(-.06,-.46,s)
	was_palm = palm
	# 몸 앞에 있는 폭을 걷는다. 왼쪽 틈으로 손을 넣어 오른쪽으로
	if near_<.4 or held<.05:
		var a := (e.x*from+wide*.5)/(wide/parts)
		var k := clampi(roundi(a-.12),0,parts-1)
		slit = k if from>0. else parts-1-k
	var gap_x: float = (-wide*.5+wide/parts*(slit if from>0. else slit+1))
	var low := e+Vector3(.20*from,-.50,-.34*from)
	var touch := Vector3(gap_x+.045*from,minf(e.y-.075,top-long*.62),FRONT+.05*from)
	var wide_open := Vector3(e.x+.33*from,e.y+.02,FRONT-.13*from)
	var to := low.lerp(touch,near_).lerp(wide_open,open_*near_).lerp(low+Vector3(.06*from,-.1,0),gone)
	up = near_*(1.-gone)
	palm = to if palm==Vector3.ZERO or up<.01 else palm.lerp(to,1.-exp(-14.*dt))
	held = near_*smoothstep(.02,.25,open_)*(1.-smoothstep(.1,.5,gone)) if inside else 0.

func step(e: Vector3,dt: float,busy: bool) -> void:
	var far_in := absf(e.z-FRONT)
	var t := clock
	var row := cols*ROWS
	# 몸: 이마에서 뒤통수, 어깨, 그리고 손과 팔뚝. [가운데, 반지름, 움직인 만큼]
	var balls: Array[Vector4] = []
	if busy:
		var back := from
		balls = [Vector4(e.x,e.y+.01,e.z+.075*back,.185),Vector4(e.x,e.y-.13,e.z+.09*back,.15),Vector4(e.x-.15,e.y-.29,e.z+.10*back,.11),Vector4(e.x+.15,e.y-.29,e.z+.10*back,.11),Vector4(e.x,e.y-.32,e.z+.10*back,.14)]
		if up>.3:
			var elbow := joint(e)
			balls.append(Vector4(palm.x,palm.y,palm.z,.055))
			for k: float in [.25,.5,.75]:
				var m := palm.lerp(elbow,k)
				balls.append(Vector4(m.x,m.y,m.z,.05))
	var fall := Vector3(0,-9.8,0)*dt*dt
	for n in parts:
		var gust := (sin(t*1.7+n*1.3)*.20+sin(t*.63+n*.7)*.24)*dt*dt
		for r in range(1,ROWS):
			var low := float(r)/(ROWS-1)
			for c in cols:
				var i := n*row+r*cols+c
				var now := p[i]
				var v := (now-q[i])*(.965 if up>.3 or far_in<.7 else .90)
				if v.length_squared()>.0025:
					v = v.normalized()*.05
				q[i] = now
				p[i] = now+v+fall+Vector3(sin(t*2.3+c*.9+n)*.03*dt*dt,0,gust+sin(t*3.1-low*3.+(n*cols+c)*.8)*.32*dt*dt)
	var diag := rest.length()
	var pull := palm-was_palm
	for turn in (3 if busy else 2):
		for n in parts:
			var o := n*row
			for r in range(1,ROWS):
				for c in cols:
					var i := o+r*cols+c
					# 세로 올은 늘어나지 않는다. 위에서부터 차례로 맞춘다.
					var d := p[i]-p[i-cols]
					var l := d.length()
					if l>rest.y:
						p[i] = p[i-cols]+d*(rest.y/l)
					if c:
						tie(i,i-1,rest.x*.93,rest.x)
						tie(i,i-cols-1,diag*.80,diag*1.02)
						tie(i-1,i-cols,diag*.80,diag*1.02)
					if c>1:
						tie(i,i-2,rest.x*1.72,rest.x*2.)
		if held>.01:
			# 손등에 걸린 폭의 가장자리는 손을 따라간다.
			var c := 0 if from>0. else cols-1
			var inward := 1 if from>0. else -1
			var at := clampi(roundi((top-palm.y)/rest.y),4,ROWS-2)
			for r in range(at-1,at+2):
				for k in 2:
					var i := slit*row+r*cols+c+inward*k
					var to := palm+Vector3((.012+rest.x*.55*k)*from,(at-r)*rest.y*.8,-.035*from)
					p[i] = p[i].lerp(to,held*(.75 if k==0 else .35))
		for ball in balls:
			var mid := Vector3(ball.x,ball.y,ball.z)
			for i in p.size():
				var d := p[i]-mid
				var l := d.length_squared()
				if l<ball.w*ball.w and i%row>=cols:
					l = sqrt(l)
					p[i] = mid+d*(ball.w/maxf(l,.001))
					q[i] = q[i].lerp(p[i],.35)      # 살갗과 옷에 쓸려 느려진다
		# 문틀 밖은 벽이다.
		for i in p.size():
			var a := p[i]
			if a.z<.02 and i%row>=cols:
				var out := absf(a.x-middle)-hole
				if out>0.:
					if out<.05 and a.z<-.03:
						a.x -= signf(a.x-middle)*out
					else:
						a.z = .02
					p[i] = a
	# 폭끼리는 서로 뚫지 않게, 맞닿은 가장자리를 살짝 앞뒤로 비킨다.
	for n in range(1,parts):
		for r in range(2,ROWS):
			var i := n*row+r*cols
			var j := i-row+cols-1
			var over := p[j].x-p[i].x
			if over>0. and absf(p[j].z-p[i].z)<.008:
				p[j].z += .003
				p[i].z -= .003

func tie(a: int,b: int,least: float,most: float) -> void:
	var d := p[a]-p[b]
	var l := d.length()
	var want := clampf(l,least,most)
	if want==l or l<.0001:
		return
	d *= (want-l)/l
	if b%(cols*ROWS)<cols:
		p[a] += d
	elif a%(cols*ROWS)<cols:
		p[b] -= d
	else:
		p[a] += d*.5
		p[b] -= d*.5

func write() -> void:
	for n in parts:
		for r in ROWS:
			for c in cols:
				var v := p[(n*ROWS+r)*cols+c]
				knots.set_pixel(n*cols+c,r,Color(v.x,v.y,v.z))
	sheet.update(knots)

func joint(e: Vector3) -> Vector3: return e+Vector3(.27*from,-.42,-.06*from)

func show_hand() -> void:
	hand.visible = up>.02
	if not hand.visible:
		return
	var elbow := joint(was_eye)
	var y := (palm-elbow).normalized()
	var x := y.cross((was_eye-palm).normalized()).normalized()
	hand.transform = Transform3D(Basis(x,y,x.cross(y)),palm)
	hand.set_instance_shader_parameter("cell_at",Vector2(clampi(int(held*3.99),0,3),0))
