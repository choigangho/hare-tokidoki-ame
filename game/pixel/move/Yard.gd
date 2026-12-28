extends Node3D
## 덩어리로만 지은 시험장. 상점가 길, 아래 항구로 도는 비탈길, 가운데 계단과 뜀판, 뒤 숲.
## 땅 높이는 ground(), 벽은 push() 로 직접 셈한다(물리 엔진을 쓰지 않아 어디서나 똑같이 움직인다).
## x 동쪽, z 남쪽(항구 쪽).
const LOW := -6.
var walls: Array[Dictionary] = []      # rect, top
var gates: Array[Dictionary] = []      # 가게 문 자리. 싸우는 동안은 막아 둔다
var steps: Array[Dictionary] = []      # rect, y0(북쪽 끝), y1(남쪽 끝): 밟는 상자와 비탈판
var stuff := {}                        # 재질별로 모아 한 번에 그린다
var paint := {}

func _ready() -> void:
	sky()
	land()
	roads()
	shops()
	harbour()
	woods()
	bits()
	pour()

static func smooth(a: float,b: float,x: float) -> float:
	var t := clampf((x-a)/(b-a),0.,1.)
	return t*t*(3.-2.*t)

func slope(x: float,z: float) -> float:
	if z<-15.: return smooth(-15.,-62.,z)*9.+sin(x*.13)*smooth(-22.,-40.,z)*.9
	if absf(x)<33. and z>15.:                      # 가운데는 담 하나로 뚝 떨어진다
		return LOW if z>24.5 else (0. if z<=17.5 else -.0001)
	return smooth(14.,56.,z)*LOW

func terrace(x: float,z: float) -> float:
	# 옆 비탈길(±33 밖)과 가운데 두 단
	if absf(x)>=33.: return slope(x,z)
	return 0. if z<17.5 else LOW

func ground(p: Vector3,from := INF) -> float:
	var h := slope(p.x,p.z) if absf(p.x)>=33. or p.z<=17.5 else LOW
	for s in steps:
		var r: Rect2 = s.rect
		if r.has_point(Vector2(p.x,p.z)):
			var y: float = lerpf(s.y0,s.y1,clampf((p.z-r.position.y)/r.size.y,0.,1.)) if not s.get("x",false) else lerpf(s.y0,s.y1,clampf((p.x-r.position.x)/r.size.x,0.,1.))
			if y<=from+.45: h = maxf(h,y)
	return h

func tilt(p: Vector3) -> Vector3:
	var e := .35
	var dx := ground(p+Vector3(e,0,0),p.y)-ground(p-Vector3(e,0,0),p.y)
	var dz := ground(p+Vector3(0,0,e),p.y)-ground(p-Vector3(0,0,e),p.y)
	if absf(dx)>.8: dx = 0.
	if absf(dz)>.8: dz = 0.
	return Vector3(-dx,2.*e,-dz).normalized()

## 벽에서 밀어낸다. [새 자리, 부딪힌 면의 방향(없으면 0)]
func push(p: Vector3,r: float) -> Array:
	var hit := Vector3.ZERO
	for w in walls:
		if p.y>w.top-.3 or p.y<w.low-2.2 or not w.on: continue
		var b: Rect2 = w.rect
		var q := Vector2(clampf(p.x,b.position.x,b.end.x),clampf(p.z,b.position.y,b.end.y))
		var d := Vector2(p.x,p.z)-q
		if d.length_squared()>=r*r: continue
		var n := d.normalized()
		var away := r-d.length()
		if d.length()<.0001:
			var gaps := [p.x-b.position.x,b.end.x-p.x,p.z-b.position.y,b.end.y-p.z]
			var k := gaps.find(gaps.min())
			n = [Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1)][k]
			away = gaps[k]+r
		p.x += n.x*away
		p.z += n.y*away
		hit = Vector3(n.x,0,n.y)
	return [p,hit]

func shut(on: bool) -> void:
	for g in gates: g.on = on

func wall(x0: float,z0: float,x1: float,z1: float,top := 3.,low := 0.) -> Dictionary:
	var w := {"rect":Rect2(x0,z0,x1-x0,z1-z0),"top":top,"low":low,"on":true}
	walls.append(w)
	return w

func color(name: String,rough := .9,glow := 0.) -> StandardMaterial3D:
	if not paint.has(name):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(name)
		m.roughness = rough
		if glow>0.:
			m.emission_enabled = true
			m.emission = Color(name)
			m.emission_energy_multiplier = glow
		paint[name] = m
	return paint[name]

## 상자 하나. 모서리를 살짝 깎아 빛을 받게 한다.
func block(at: Vector3,size: Vector3,name: String,turn := 0.,bevel := .03) -> void:
	var t := Transform3D(Basis(Vector3.UP,turn),at)
	var h := size*.5
	var b := minf(bevel,minf(h.x,minf(h.y,h.z))*.6)
	if not stuff.has(name): stuff[name] = SurfaceTool.new(); stuff[name].begin(Mesh.PRIMITIVE_TRIANGLES)
	var st: SurfaceTool = stuff[name]
	for axis in 3:
		for way: float in [-1.,1.]:
			var n := Vector3.ZERO; n[axis] = way
			var u := Vector3.ZERO; u[(axis+1)%3] = 1.
			var v := Vector3.ZERO; v[(axis+2)%3] = 1.
			var c := n*h
			var iu := u*(h[(axis+1)%3]-b)
			var iv := v*(h[(axis+2)%3]-b)
			quad(st,t,[c-iu-iv,c+iu-iv,c+iu+iv,c-iu+iv],n,way<0.)
			# 깎은 모서리
			var m := Vector3.ZERO; m[(axis+1)%3] = 1.
			for way2: float in [-1.,1.]:
				var n2 := u*way2
				var e := (n+n2).normalized()
				var a0 := n*h[axis]+n2*(h[(axis+1)%3]-b)
				var a1 := n*(h[axis]-b)+n2*h[(axis+1)%3]
				quad(st,t,[a0-iv,a1-iv,a1+iv,a0+iv],e,way*way2<0.)

func quad(st: SurfaceTool,t: Transform3D,c: Array,n: Vector3,back: bool) -> void:
	var order := [0,1,2,0,2,3] if back else [0,2,1,0,3,2]
	for i in order:
		st.set_normal(t.basis*n)
		st.add_vertex(t*c[i])

func pour() -> void:
	for name: String in stuff:
		var m := MeshInstance3D.new()
		m.mesh = stuff[name].commit()
		m.material_override = color(name)
		add_child(m)

func sky() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-31,-68,0)
	sun.light_color = Color("ffcf9a")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 60.
	sun.shadow_blur = 1.4
	add_child(sun)
	RenderingServer.directional_shadow_atlas_set_size(2048,true)
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var s := Sky.new()
	var m := ProceduralSkyMaterial.new()
	m.sky_top_color = Color("4a5578")
	m.sky_horizon_color = Color("f0b98c")
	m.ground_horizon_color = Color("e0a884")
	m.ground_bottom_color = Color("6a5a60")
	m.sky_curve = .22
	m.sun_angle_max = 12.
	s.sky_material = m
	e.sky = s
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("8e92b4")
	e.ambient_light_energy = .55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = .92
	e.fog_enabled = true
	e.fog_light_color = Color("e2ae90")
	e.fog_density = .0065
	e.fog_sky_affect = 0.
	e.glow_enabled = true
	e.glow_intensity = .55
	e.glow_bloom = .04
	e.glow_hdr_threshold = 1.1
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)

const GRID := "shader_type spatial;\nuniform vec3 base:source_color; varying vec3 w; void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;} void fragment(){vec2 g=abs(fract(w.xz*.5-.5)-.5)/fwidth(w.xz*.5); float l=1.-min(min(g.x,g.y),1.); vec2 h=abs(fract(w.xz*.1-.5)-.5)/fwidth(w.xz*.1); float k=1.-min(min(h.x,h.y),1.); float far=smoothstep(45.,8.,length(VERTEX)); ALBEDO=base*(1.-l*.10*far-k*.12*far); ROUGHNESS=.92;}"

func sheet(x0: float,x1: float,z0: float,z1: float,name: String,up := 0.,cell := 2.,high := Callable()) -> void:
	if not high.is_valid(): high = slope
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := maxi(1,ceili((x1-x0)/cell)); var nz := maxi(1,ceili((z1-z0)/cell))
	for j in nz+1:
		for i in nx+1:
			var x := lerpf(x0,x1,float(i)/nx); var z := lerpf(z0,z1,float(j)/nz)
			st.add_vertex(Vector3(x,high.call(x,z)+up,z))
	for j in nz:
		for i in nx:
			var a := j*(nx+1)+i
			for k in [a,a+1,a+nx+1,a+1,a+nx+2,a+nx+1]: st.add_index(k)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var s := ShaderMaterial.new()
	s.shader = Shader.new()
	s.shader.code = GRID
	s.set_shader_parameter("base",Color(name))
	m.material_override = s
	add_child(m)

func land() -> void:
	sheet(-90,90,-80,-15,"7d7a68",0.,3.)
	sheet(-33,33,-15,17.5,"8b827c",0.,4.)
	sheet(-90,-33,-15,72,"807769",0.,3.)
	sheet(33,90,-15,72,"807769",0.,3.)
	var flat := func(_x: float,_z: float) -> float: return LOW
	sheet(-33,33,17.5,72,"878078",0.,6.,flat)

func roads() -> void:
	# 고리 길: 상점가 → 동쪽 비탈 → 부두 → 서쪽 비탈
	sheet(-46,46,-4.2,4.2,"5c595d",.012,2.)
	sheet(38,46,4.2,66,"5c595d",.012,2.)
	sheet(-46,-38,4.2,66,"5c595d",.012,2.)
	var flat := func(_x: float,_z: float) -> float: return LOW
	sheet(-46,-33,58,66,"5c595d",.02,2.); sheet(33,46,58,66,"5c595d",.02,2.)
	sheet(-33,33,58,66,"5c595d",.012,4.,flat)
	for i in 22:
		var x := -44.+i*4.2
		if absf(x)>7.: block(Vector3(x,.02,0),Vector3(1.8,.012,.1),"d8cfbe",0.,.002)
		block(Vector3(x,slope(x,62)+.03 if absf(x)>33. else LOW+.02,62),Vector3(1.8,.012,.1),"d8cfbe",0.,.002)

	# 길가 가로등과 난간: 달릴 때 빠르기가 느껴지게
	for i in 24:
		for lane: Array in [[-46.8,8.+i*7.,1.],[46.8,8.+i*7.,-1.]]:
			if lane[1]<60.: lamp(Vector3(lane[0],slope(lane[0],lane[1]),lane[1]),PI*.5*lane[2])
		var x := -40.+i*8.
		if x<42.: lamp(Vector3(x,LOW,67.),PI)
	for x: float in [-37.3,37.3]:
		for i in 14:
			var z := 11.+i*3.2
			if z>54.: continue
			var y := slope(x,z)
			block(Vector3(x,y+.35,z),Vector3(.12,.7,.12),"b9b2a8"); 
			var y2 := slope(x,z+3.2)
			var n := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.06,.2,3.25); n.mesh = b; n.material_override = color("cfc7ba"); add_child(n)
			n.position = Vector3(x,(y+y2)*.5+.6,z+1.6); n.rotation.x = atan2(y-y2,3.2)
			wall(x-.12,z,x+.12,z+3.2,y+.9,y2-.5)

## 정해 둔 눈으로 찍는 동안 눈과 사람 사이에 끼는 가로등은 감춘다
var lamps: Array = []
func clear(eye: Vector3,at: Vector3,on: bool) -> void:
	for l: Array in lamps:
		var show := true
		if on:
			var a := Vector2(eye.x,eye.z); var q := Geometry2D.get_closest_point_to_segment(l[0],a,Vector2(at.x,at.z))
			show = q.distance_to(l[0])>.75
		for m: Node3D in l[1]: m.visible = show

## 눈에 보이는 높은 벽인가
func solid(p: Vector3) -> bool:
	for w in walls:
		if w.on and w not in gates and w.top-p.y>1.2 and (w.rect as Rect2).grow(.35).has_point(Vector2(p.x,p.z)): return true
	return false

func lamp(at: Vector3,turn: float) -> void:
	var out := Vector3(sin(turn),0,cos(turn)); var parts := []
	for v: Array in [[at+Vector3(0,2.6,0),Vector3(.13,5.2,.13),"77716e"],[at+Vector3(0,5.15,0)+out*.7,Vector3(.09,.09,1.5),"77716e"],[at+Vector3(0,5.05,0)+out*1.35,Vector3(.26,.1,.5),"ffe9b8"]]:
		var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = v[1]; m.mesh = b; m.material_override = color(v[2],.9,1.2 if v[2]=="ffe9b8" else 0.)
		m.transform = Transform3D(Basis(Vector3.UP,turn),v[0]); add_child(m); parts.append(m)
	lamps.append([Vector2(at.x,at.z),parts])

func shop(x0: float,x1: float,north: bool,high: float,name: String,door := INF,wide := 1.4,deep := 6.) -> void:
	var z := -5.6 if north else 5.6
	var s := -1. if north else 1.
	var cx := (x0+x1)*.5
	var back := z+s*(deep+1.)
	var y0 := minf(z,back); var y1 := maxf(z,back)
	if door==INF:
		block(Vector3(cx,high*.5,(z+back)*.5),Vector3(x1-x0,high,deep+1.),name)
		wall(x0,y0,x1,y1,high)
		# 닫힌 셔터와 창
		block(Vector3(cx,1.25,z-s*.02),Vector3((x1-x0)*.7,2.5,.06),"8a8582",0.,.01)
		for k in 7: block(Vector3(cx,.3+k*.33,z-s*.06),Vector3((x1-x0)*.68,.03,.03),"74706e",0.,.004)
	else:
		# 들어갈 수 있는 집: 벽 셋과 앞벽 두 쪽, 천장
		var t := .16
		for w: Array in [[x0,x0+t],[x1-t,x1]]:
			block(Vector3((w[0]+w[1])*.5,high*.5,(z+back)*.5),Vector3(t,high,deep+1.),name)
			wall(w[0],y0,w[1],y1,high)
		block(Vector3(cx,high*.5,back-s*t*.5),Vector3(x1-x0,high,t),name)
		wall(x0,minf(back,back-s*t),x1,maxf(back,back-s*t),high)
		for w: Array in [[x0,door-wide*.5],[door+wide*.5,x1]]:
			block(Vector3((w[0]+w[1])*.5,1.2,z+s*t*.5),Vector3(w[1]-w[0],2.4,t),name)
			wall(w[0],minf(z,z+s*t),w[1],maxf(z,z+s*t),high)
		gates.append(wall(door-wide*.5,minf(z,z+s*t),door+wide*.5,maxf(z,z+s*t),high)); gates[-1].on = false
		block(Vector3(cx,(high+2.4)*.5,z+s*t*.5),Vector3(x1-x0,high-2.4,t),name)
		block(Vector3(cx,2.95,(z+back)*.5),Vector3(x1-x0-.1,.1,deep+.9),"c9bfae")
		block(Vector3(cx,high-.05,(z+back)*.5),Vector3(x1-x0,.12,deep+1.),name)
		block(Vector3(cx,.012,(z+back)*.5),Vector3(x1-x0-.2,.02,deep+.8),"9a8468",0.,.002)
	# 윗창, 차양 자리, 간판 자리
	for k in maxi(1,int((x1-x0)/1.7)):
		var wx := x0+(k+.5)*(x1-x0)/maxi(1,int((x1-x0)/1.7))
		if high>4.4: block(Vector3(wx,3.9,z-s*.02),Vector3(.95,1.05,.05),"5b6070" if (k+int(x0))%3 else "ffce86",0.,.01)
	block(Vector3(cx,2.78,z-s*.12),Vector3((x1-x0)*.82,.42,.12),"d9cfc0" if int(absf(x0))%2 else "b98f72")

func shops() -> void:
	var tones := ["b9aa9b","a99a94","c2b29a","9f9aa0","b5a08c","ada79f"]
	var k := 0
	for row: Array in [[true,[[-32,-26],[-26,-20.5],[-17,-11],[-11,-5.5],[5.5,11],[11,17],[20.5,26],[26,32]]],[false,[[-32,-25],[-25,-20.5],[-17,-12],[-12,-6.5],[6.5,12.5],[12.5,17],[20.5,27],[27,32]]]]:
		for s: Array in row[1]:
			k += 1
			var door := INF; var wide := 1.4
			if row[0] and s[0]==-17: door = -14.
			if row[0] and s[0]==5.5: door = 8.2; wide = 1.7
			if not row[0] and s[0]==-12: door = -9.2; wide = .95
			shop(s[0],s[1],row[0],[5.2,6.1,4.6,5.6,6.8][k%5] if door==INF else 5.2,tones[k%6],door,wide)
	# 가운데 광장: 넓게 비워 싸우는 곳. 둘레의 낮은 턱
	for x: float in [-6.2,6.2]:
		for z: float in [-10.5,9.5]:
			block(Vector3(x,.22,z),Vector3(.5,.44,7.),"b8ad9c"); steps.append({"rect":Rect2(x-.25,z-3.5,.5,7.),"y0":.44,"y1":.44})
	block(Vector3(0,1.7,-14.4),Vector3(13,3.4,.5),"a89a8c"); wall(-6.5,-14.65,6.5,-14.15,3.4)
	# 상점가 양 끝
	for x: float in [-52.,52.]:
		block(Vector3(x,2.4,0),Vector3(8,4.8,26),"a79c96"); wall(x-4,-13,x+4,13,4.8)

func harbour() -> void:
	# 가운데 높은 담과 계단, 뜀판
	block(Vector3(-18.4,-3,17.7),Vector3(29.2,6.1,.5),"8f857c"); wall(-33,17.45,-3.8,17.95,.0,LOW)
	block(Vector3(18.4,-3,17.7),Vector3(29.2,6.1,.5),"8f857c"); wall(3.8,17.45,33,17.95,.0,LOW)
	for x: Array in [[-33.,-3.8],[3.8,33.]]:
		block(Vector3((x[0]+x[1])*.5,.45,17.2),Vector3(x[1]-x[0],.08,.08),"6a5f58"); wall(x[0],17.1,x[1],17.3,.9)
		for i in int((x[1]-x[0])/2.): block(Vector3(x[0]+.5+i*2.,.22,17.2),Vector3(.07,.46,.07),"6a5f58")
	for i in 20:
		block(Vector3(1.9,-.15-i*.3,17.9+i*.62),Vector3(3.8,.3,.66),"b3a898"); block(Vector3(1.9,-3.2-i*.15,17.9+i*.62),Vector3(3.8,5.8-i*.3+.2,.62),"9d9284",0.,.0)
	steps.append({"rect":Rect2(0,17.5,3.8,12.6),"y0":-.05,"y1":LOW})
	# 뜀판: 계단 옆 매끈한 비탈, 끝이 들린다
	steps.append({"rect":Rect2(-3.8,17.5,3.8,9.),"y0":0.,"y1":-3.6})
	steps.append({"rect":Rect2(-3.8,26.5,3.8,3.2),"y0":-3.6,"y1":-2.9})
	ramp(-3.8,0,17.5,26.5,0.,-3.6,"c4a67c"); ramp(-3.8,0,26.5,29.7,-3.6,-2.9,"d0ae7c")
	wall(-3.8,28.,0,29.7,-3.4,LOW)
	# 옆 비탈길과 부두 사이 옹벽
	for x: float in [-33.,33.]:
		for i in 13:
			var z := 17.5+i*3.; var top := slope(signf(x)*33.01,z)
			if top<LOW+.1: continue
			block(Vector3(x,(top+LOW)*.5+.3,z+1.5),Vector3(.5,top-LOW+.6,3.),"8f857c",0.,.0)
			wall(x-.3,z,x+.3,z+3.,top+.6,LOW)
	# 부두 끝과 바다
	block(Vector3(0,LOW-.6,71),Vector3(180,1.7,1.),"8c8580"); wall(-90,70.5,90,71.5,LOW+.9,LOW)
	for i in 22: block(Vector3(-42+i*4.,LOW+.42,70.7),Vector3(.32,.5,.32),"6a5f58")
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new(); plane.size = Vector2(900,500)
	sea.mesh = plane
	sea.position = Vector3(0,LOW-1.2,320)
	var m := StandardMaterial3D.new(); m.albedo_color = Color("5c7086"); m.roughness = .22; m.metallic = .3
	sea.material_override = m
	add_child(sea)
	# 창고와 쌓인 상자, 건너편 섬
	block(Vector3(-22,LOW+2.6,24),Vector3(17,5.2,9),"98908c"); wall(-30.5,19.5,-13.5,28.5,LOW+5.2,LOW)
	block(Vector3(20,LOW+2.1,23.6),Vector3(20,4.2,8),"a0968c"); wall(10,19.6,30,27.6,LOW+4.2,LOW)
	for c: Array in [[-11,36,1.6],[-9.2,36.3,1.6],[-10.2,36.1,1.6,1.6],[13,40,2.],[24,46,2.4],[26.6,46.3,2.4],[-25,44,2.2]]:
		var s: float = c[2]; var up: float = c[3] if c.size()>3 else 0.
		block(Vector3(c[0],LOW+s*.5+up,c[1]),Vector3(s,s,s),"b28a62",.06)
		if up==0.: wall(c[0]-s*.5,c[1]-s*.5,c[0]+s*.5,c[1]+s*.5,LOW+s,LOW)
	for i: Array in [[-120,300,110,24],[60,360,180,34],[230,290,90,18]]:
		var hill := MeshInstance3D.new()
		var ball := SphereMesh.new(); ball.radius = i[2]; ball.height = i[3]*2.
		hill.mesh = ball; hill.position = Vector3(i[0],LOW-2,i[1]); hill.material_override = color("7f8296")
		add_child(hill)

func ramp(x0: float,x1: float,z0: float,z1: float,y0: float,y1: float,name: String) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t := [Vector3(x0,y0,z0),Vector3(x1,y0,z0),Vector3(x1,y1,z1),Vector3(x0,y1,z1)]
	var b := []
	for p: Vector3 in t: b.append(Vector3(p.x,LOW,p.z))
	for f: Array in [[t[0],t[1],t[2],t[3]],[t[1],b[1],b[2],t[2]],[t[0],t[3],b[3],b[0]],[t[3],t[2],b[2],b[3]]]:
		for i in [0,1,2,0,2,3]: st.add_vertex(f[i])
	st.generate_normals()
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = color(name)
	add_child(m)

func woods() -> void:
	var dice := RandomNumberGenerator.new(); dice.seed = 7
	var trunk := MultiMesh.new(); var leaf := MultiMesh.new()
	var c := CylinderMesh.new(); c.top_radius = .14; c.bottom_radius = .24; c.height = 4.; c.radial_segments = 8
	var l := CylinderMesh.new(); l.top_radius = .05; l.bottom_radius = 1.7; l.height = 4.6; l.radial_segments = 9
	var spots: Array[Transform3D] = []
	while spots.size()<230:
		var x := dice.randf_range(-70,70); var z := dice.randf_range(-74,-19)
		if absf(x-sin(z*.16)*5.)<3.2: continue                  # 숲길
		if absf(x)<9. and z<-34. and z>-52.: continue             # 빈터
		var s := dice.randf_range(.8,1.7)
		spots.append(Transform3D(Basis(Vector3.UP,dice.randf()*TAU).scaled(Vector3.ONE*s),Vector3(x,slope(x,z),z)))
		wall(x-.25*s,z-.25*s,x+.25*s,z+.25*s,slope(x,z)+4.,slope(x,z))
	for k in 2:
		var mm: MultiMesh = [trunk,leaf][k]
		mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = [c,l][k]; mm.instance_count = spots.size()
		for i in spots.size(): mm.set_instance_transform(i,spots[i]*Transform3D(Basis(),Vector3(0,2. if k==0 else 5.,0)))
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = color("6b5548" if k==0 else "5f6b52"); add_child(n)
	# 숲으로 오르는 길목(광장 서쪽 골목)
	sheet(-20.4,-17.1,-15,-5.6,"8d8474",.012,2.)

func bits() -> void:
	# 자판기, 긴 의자, 전봇대, 화분
	block(Vector3(-19.6,.95,-6.2),Vector3(.9,1.9,.7),"c9c4bc"); wall(-20.05,-6.55,-19.15,-5.85,1.9)
	block(Vector3(-19.6,1.25,-5.84),Vector3(.74,.9,.03),"ffe2b0",0.,.005)
	block(Vector3(-19.6,.38,-5.84),Vector3(.5,.18,.03),"3e3a3a",0.,.005)
	block(Vector3(3.6,.42,-12.9),Vector3(1.9,.09,.5),"9a7550"); for x: float in [2.85,4.35]: block(Vector3(x,.2,-12.9),Vector3(.1,.4,.42),"5f5854")
	for x: float in [-30.,-18.6,18.6,30.]:
		for z: float in [-4.7,4.7]:
			if absf(x)<20. and z<0.: continue
			var pole := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .1; c.bottom_radius = .14; c.height = 8.; pole.mesh = c
			pole.position = Vector3(x,4,z); pole.material_override = color("8b8480"); add_child(pole); wall(x-.12,z-.12,x+.12,z+.12,8.)
			block(Vector3(x,7.2,z),Vector3(.1,.1,1.6),"8b8480")
