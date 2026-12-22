extends "res://world/roads/CarPark.gd"
## 육교 북쪽 광장과 옆 주차장. 2025년 N198 사진에서 읽었고 치수는 N198 방위로 쟀다.
## 좌표 틀은 tools/world/plaza.py와 같다: x 육교에서 길을 따라 북서쪽(s), z 동쪽(o).
const HEAD := Vector3(249.33,0,-112.91)
const LEVELS := [9.57,9.60,9.63,9.68,9.73,9.79,9.89,9.98,10.08,10.19,10.30,10.42,10.52,10.62,10.71,10.79,10.87,10.93]
const FENCE := 6.42
const LOT := 9.94
const BACK := [Vector3(249.6,0,-130.4),Vector3(261.6,0,-135.9)]
const SOUTH := [Vector3(253.35,0,-116.35),Vector3(264.2,0,-122.35)]
const BLUE := "2#7d9eaa"
const BLUE_CAP := "2#93b0ba"
const BLACK := "24262a"
const ZINC_TUBE := "a9aeb0"
# 세워 둔 차: x, z, 앞쪽 방위(도)와 색. plaza.py의 CARS와 같은 자리.
const CARS := [[256.0,-121.6,145.,"9da6ae"],[251.3,-128.75,155.,"35302f"],[253.75,-129.9,155.,"d9dbd8"],[258.8,-132.2,155.,"7d1f22"]]
var axes := Basis.IDENTITY

func ground(a: float,_d: float) -> float:
	var t := clampf(a/1.014,0.,LEVELS.size()-1.001)
	return lerpf(LEVELS[int(t)],LEVELS[int(t)+1],fmod(t,1.))

func yard(at: Vector3) -> float:
	var p := axes.inverse()*(at-HEAD)
	return lerpf(ground(p.x,0.),LOT,smoothstep(0.,1.,clampf((p.z-6.3)/6.,0.,1.)))

func mirror_foot() -> Vector3:
	return wall_frame()*Vector3(2.02,ground(2.,0.)+1.18,6.62)

func wall_frame() -> Transform3D:
	return Transform3D(axes,HEAD)

func lay(village: Node3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	var along := Vector3(-.6016,0,-.7988).normalized()
	axes = Basis(along,Vector3.UP,along.cross(Vector3.UP))
	wall = wall_frame()
	stone_end()
	blue_wall()
	garage()
	hose_box()
	hoop()
	guard()
	curb()
	close("Plaza_")
	# 광장 쪽에서 읽는 판과 그물은 바깥 면이 서쪽을 본다.
	wall = Transform3D(Basis(-along,Vector3.UP,(-along).cross(Vector3.UP)),HEAD)
	fence()
	boards()
	pole()
	close("PlazaFence_")
	lot_edge()
	close("Lot_")
	bank()
	close("LotBank_")
	for row: Array in CARS:
		var van := preload("res://world/roads/KeiVan.gd").new()
		add_child(van)
		van.build(Color(row[3]))
		var turn := deg_to_rad(row[2])
		var nose := Vector3(sin(turn),0,-cos(turn))
		var at := Vector3(row[0],0,row[1])
		var front := at+nose*1.2
		var rear := at-nose*1.2
		front.y = yard(front)
		rear.y = yard(rear)
		van.transform = Transform3D(Basis.looking_at((front-rear).normalized()),(front+rear)*.5)

# 주차장 옹벽 끝에 남은 검은 막돌 담. 단면은 회색 콘크리트로 마감했다.
func stone_end() -> void:
	var foot := func(a: float) -> float: return ground(a,0.)-.25
	var top := func(_a: float) -> float: return 12.18
	skin(6.42,8.95,[[foot,-2.42],[top,-2.92]],false,.075,"DarkStones")
	var dark := get_child(-1).material_override as ShaderMaterial
	dark.set_shader_parameter("rock_dark",Vector3(.060,.050,.040))
	dark.set_shader_parameter("rock_light",Vector3(.175,.145,.110))
	dark.set_shader_parameter("moss_amount",.15)
	for i in 13:
		var y := 9.62+i*.2
		var front := lerpf(-2.38,-2.90,clampf((y-9.7)/2.45,0.,1.))
		b(6.37,y,(front-4.45)*.5,.14,.205,front+4.25,"2#c0c1bf")
		b(6.36,y,front-.05,.17,.205,.16,"2#8e8a80")
		b(8.93,y,(front-3.1)*.5,.10,.21,front+3.1,"2#5d5344")
	b(7.65,12.2,-3.3,2.6,.07,.85,"2#77705f")

func blue_wall() -> void:
	# 집터(해발 12.9 m)를 받치는 하늘색 미장 담
	b(9.5,11.35,-3.13,5.8,3.4,.24,BLUE)
	b(9.5,13.07,-3.13,5.86,.07,.32,BLUE_CAP)
	b(6.71,12.2,-4.7,.24,1.75,3.1,BLUE)
	b(6.71,13.07,-4.7,.32,.07,3.1,BLUE_CAP)
	# 담 밑 배수 도랑의 쇠살 덮개
	var a := 8.98
	while a<12.3:
		var from := Vector3(a,ground(a,0.)+.012,-2.86)
		var to := Vector3(a+.46,ground(a+.46,0.)+.012,-2.86)
		span(wall*from,wall*to,.24,.035,"2#4f4a45")
		for k in 5:
			var lift := Vector3(0,.021,-.08+k*.04)
			bar(from+lift,to+lift,.014,"2a2826")
		a += .49
	# 물 자국 밑의 작은 배수 구멍
	for x: float in [9.6,11.2]:
		b(x,ground(x,0.)+.42,-3.0,.055,.055,.03,"4a5254")
	b(12.05,12.55,-2.995,.30,.20,.03,"49494a")
	# 마당 끝의 검은 난간
	for h: float in [.12,.80]:
		bar(Vector3(6.9,13.08+h,-3.45),Vector3(12.2,13.08+h,-3.45),.045,BLACK)
	for i in 49:
		b(6.95+i*.108,13.53,-3.45,.018,.70,.018,BLACK)
	for i in 5:
		b(6.9+i*1.32,13.48,-3.45,.05,.86,.05,BLACK)

func garage() -> void:
	var low := ground(12.9,0.)
	# 쪽문
	b(12.86,12.95,-3.13,.95,.31,.24,BLUE)
	b(12.86,low+1.0,-3.42,.84,2.2,.05,"33373a")
	for i in 6:
		b(12.52+i*.135,low+1.0,-3.385,.022,2.1,.02,"4b5054")
	b(13.16,low+.98,-3.36,.03,.14,.05,ZINC_TUBE)
	b(12.86,low+.03,-3.18,.84,.12,.4,"2#9a978d")
	# 차고
	var y0 := ground(13.4,0.)-.3
	var y1 := 13.55
	var h := y1-y0
	var mid := (y0+y1)*.5
	b(13.52,mid,-3.13,.36,h,.24,BLUE)
	b(16.12,mid,-3.13,.36,h,.24,BLUE)
	b(14.82,13.36,-3.13,2.3,.42,.24,BLUE)
	b(13.42,mid,-4.6,.18,h,2.8,BLUE)
	b(16.22,mid,-4.6,.18,h,2.8,BLUE)
	b(14.82,mid,-6.0,2.9,h,.16,BLUE)
	b(14.82,13.68,-4.5,3.35,.26,3.35,"2#c3cccb")
	b(14.82,13.52,-2.92,3.35,.07,.14,"2#8f9a9b")
	shutter(14.82,2.24,ground(15.,0.)+.02,13.16,"b5b9b7",-3.22)
	b(14.82,ground(14.8,0.)+.0,-3.02,2.3,.06,.2,"2#8d8a82")
	b(13.52,12.2,-2.99,.15,.22,.04,"d3d6d2")

# 소화 호스를 넣는 빨간 철 상자
func hose_box() -> void:
	var y := ground(8.0,0.)
	b(8.0,y+.05,-2.280,.80,.12,.50,"5b3a30")
	b(8.0,y+.62,-2.280,.64,1.0,.40,"a82a2c")
	b(8.0,y+1.14,-2.260,.70,.045,.47,"8f2325")
	b(8.0,y+.61,-2.075,.58,.92,.015,"b3312f")
	b(8.0,y+.61,-2.065,.008,.9,.012,"6c1a1c")
	b(8.05,y+.60,-2.060,.03,.10,.03,"c9c5ba")
	for x: float in [-.16,.16]:
		for k in 4:
			b(8.0+x,y+.23+k*.035,-2.065,.19,.012,.014,"7c1f20")
	paint("ホース格納箱",8.0,y+.98,-2.055,.075,"efe9dc")

# 육교 앞 차 막이 고리
func hoop() -> void:
	const C := .97
	var y := ground(.75,0.)
	var points: Array[Vector3] = [Vector3(.75,y-.05,C-.30)]
	for i in 7:
		var a := PI-PI*.5*i/6.
		points.append(Vector3(.75,y+.70+.12*sin(a),C-.18+.12*cos(a)))
	for i in 7:
		var a := PI*.5-PI*.5*i/6.
		points.append(Vector3(.75,y+.70+.12*sin(a),C+.18+.12*cos(a)))
	points.append(Vector3(.75,y-.05,C+.30))
	for i in range(1,points.size()):
		bar(points[i-1],points[i],.045,ZINC_TUBE)
	for z: float in [-.30,.30]:
		b(.75,y+.02,C+z,.13,.02,.13,"8a8d8d")

func striped(from: Vector3,to: Vector3,width: float,face: Vector3) -> void:
	# 주황과 흰 빗금 반사판
	var side := (to-from).normalized()
	var out := side.cross(Vector3.UP)
	var frame := Basis(side,Vector3.UP,out)
	piece(wall*from.lerp(to,.5),Vector3(from.distance_to(to),width,.02),"e8e4da",wall.basis*frame)
	var n := 3
	for i in n:
		var at := from.lerp(to,(i+.5)/n)+face*.014
		piece(wall*at,Vector3(from.distance_to(to)/n*.42,width*1.16,.012),"d9601c",wall.basis*frame*Basis(Vector3.BACK,-.55))

# 육교 옆 낭떠러지의 흰 가드레일과 그 뒤 그물, 짧은 돌기둥
func guard() -> void:
	var from := Vector3(1.35,ground(1.3,0.)+.70,6.02)
	var to := Vector3(-1.12,ground(0.,0.)+.70,3.42)
	var side := (to-from).normalized()
	var inward := Vector3(side.z,0,-side.x)
	if inward.z>0:
		inward = -inward
	for h: float in [-.115,.115]:
		span(wall*(from+Vector3.UP*h),wall*(to+Vector3.UP*h),.05,.13,"d9dad6")
	span(wall*from,wall*to,.02,.22,"b9bcba")
	for t: float in [.12,.5,.88]:
		var at := from.lerp(to,t)-inward*.09
		b(at.x,at.y-.30,at.z,.10,.98,.10,"cfd1cd")
	striped(from+inward*.045,from+side*.42+inward*.045,.36,inward)
	striped(to-side*.42+inward*.045,to+inward*.045,.36,inward)
	# 뒤쪽 그물
	var a := from-inward*.42+side*-.2
	var z := to-inward*.42
	var joint := Vector3(-.80,z.y,2.35)
	for run: Array in [[a,z],[z,joint]]:
		var p: Vector3 = run[0]
		var q: Vector3 = run[1]
		var n := roundi(p.distance_to(q)/.105)
		for i in n+1:
			var at := p.lerp(q,float(i)/n)
			b(at.x,at.y+.02,at.z,.013,1.12,.013,"cbc6b4")
		for k in 6:
			span(wall*(p+Vector3.UP*(-.50+k*.21)),wall*(q+Vector3.UP*(-.50+k*.21)),.013,.013,"cbc6b4")
		span(wall*(p+Vector3.UP*.58),wall*(q+Vector3.UP*.58),.045,.045,"cbc6b4")
		span(wall*(p-Vector3.UP*.78),wall*(q-Vector3.UP*.78),.24,.42,"2#a5a194")
	b(1.62,ground(1.6,0.)+.44,6.12,.17,1.0,.17,"2#8d8a80")
	b(1.62,ground(1.6,0.)+.95,6.12,.13,.03,.13,"2#9a978c")

func side_level(p: Vector3) -> float:
	var drop := lerpf(.14,.07,clampf((p.x-2.4)/1.3,0.,1.))
	if p.x>3.7:
		drop = lerpf(.07,0.,clampf((p.x-3.7)/2.6,0.,1.))
	return ground(p.x,0.)-drop*clampf((-p.z-.3)/2.6,0.,1.)-.015

func curb() -> void:
	# 월세 주차장과 만나는 가장자리: 화강석 띠와 녹슨 쇠살 덮개
	var rust := ["2#6b4438","2#5f3d33","2#744a3b"]
	for i in 5:
		var p := Vector3(lerpf(6.25,2.35,i/5.),0,lerpf(-2.36,-2.94,i/5.))
		var q := Vector3(lerpf(6.25,2.35,(i+.98)/5.),0,lerpf(-2.36,-2.94,(i+.98)/5.))
		p.y = side_level(p)
		q.y = side_level(q)
		span(wall*p,wall*q,.13,.10,"2#a5a39b")
		var out := Vector3(-.02,-.012,-.25)
		span(wall*(p+out),wall*(q+out),.34,.09,rust[i%3])
		for k in 6:
			var lift := Vector3(0,.034,-.12+k*.048)
			span(wall*(p+out+lift+Vector3.UP*.012),wall*(q+out+lift+Vector3.UP*.012),.018,.012,"3f2a24")
	var a := 1.75
	while a<9.0:
		var to := minf(a+1.2,9.05)
		span(wall*Vector3(a,ground(a,0.)-.03,FENCE),wall*Vector3(to-.008,ground(to,0.)-.03,FENCE),.17,.42,"2#989488")
		a += 1.2

# 검은 철망. 광장을 등진 틀이라 x가 음수로 간다.
func fence() -> void:
	mesh_run(func(t: float) -> Vector3: return Vector3(-lerpf(1.75,9.0,t),ground(lerpf(1.75,9.0,t),0.)+.18,-FENCE),4,72,1.18,BLACK)

func mesh_run(point: Callable,posts_n: int,bars: int,high: float,tint: String,gap:=.125) -> void:
	for i in posts_n+1:
		var p: Vector3 = point.call(float(i)/posts_n)
		b(p.x,p.y+high*.5,p.z,.055,high+.04,.055,tint)
	for i in bars+1:
		var p: Vector3 = point.call(float(i)/bars)
		b(p.x,p.y+high*.5,p.z,.009,high-.06,.009,tint)
	var rows := roundi((high-.06)/gap)
	for i in posts_n:
		var p: Vector3 = point.call(float(i)/posts_n)
		var q: Vector3 = point.call(float(i+1)/posts_n)
		for k in rows+1:
			var y := .03+(high-.06)*k/rows
			bar(p+Vector3.UP*y,q+Vector3.UP*y,.012 if k%rows else .026,tint)

func boards() -> void:
	var y := ground(6.7,0.)+1.02
	b(-6.7,y,-FENCE+.05,.94,.62,.02,"9e1f26")
	b(-6.7,y-.075,-FENCE+.063,.88,.02,.004,"f0ece4")
	block("関係者以外立入禁止",-6.7,y+.19,-FENCE+.068,.094,"f4f0e8",9)
	paint("無断で入らないでください",-6.86,y-.19,-FENCE+.068,.047,"f4f0e8")
	paint("駐車場管理組合",-6.86,y-.255,-FENCE+.068,.034,"f4f0e8")
	disc_sign(-6.36,y-.175)
	y = ground(3.3,0.)+.72
	b(-3.3,y,-FENCE+.05,.92,.60,.02,"ebe9e4")
	block("駐車禁止",-3.3,y+.12,-FENCE+.068,.19,"cc3350",12)
	paint("広場への駐車はご遠慮ください",-3.3,y-.08,-FENCE+.068,.055,"b03a50")
	paint("坂の上町内会",-3.08,y-.22,-FENCE+.068,.045,"2e2e30")

func disc_sign(x: float,y: float) -> void:
	for i in 12:
		var turn := Basis(Vector3.BACK,TAU*i/12.)
		piece(wall*(Vector3(x,y,-FENCE+.068)+turn*Vector3.UP*.088),Vector3(.05,.02,.006),"f4f0e8",wall.basis*turn)
	b(x,y+.045,-FENCE+.068,.034,.034,.006,"f4f0e8")
	b(x,y-.012,-FENCE+.068,.045,.07,.006,"f4f0e8")
	piece(wall*Vector3(x,y,-FENCE+.072),Vector3(.022,.17,.006),"f4f0e8",wall.basis*Basis(Vector3.BACK,.78))

func pole() -> void:
	var y := ground(2.,0.)
	for i in 6:
		b(-2.02,y+.6+i*1.15,-6.72,.13-.006*i,1.16,.13-.006*i,"2b2b2d")
	b(-2.02,y+3.7,-6.64,.18,.05,.20,"5a5c5e")
	b(-2.02,y+6.75,-6.72,.05,.05,.55,"3a3c3e")
	for z: float in [-6.52,-6.94]:
		b(-2.02,y+6.83,z,.07,.12,.07,"d8d6cc")

func post_line(from: Vector3,to: Vector3,t: float) -> Vector3:
	var p := from.lerp(to,t)
	return Vector3(p.x,yard(p),p.z)

# 주차장 남쪽 가장자리의 낮은 턱과 엷은 그물, 바닥 선
func lot_edge() -> void:
	wall = Transform3D.IDENTITY
	var corner := wall_frame()*Vector3(1.75,0,FENCE)
	for run: Array in [[SOUTH[0],SOUTH[1],6,84],[corner,SOUTH[0],1,14]]:
		var n: int = run[2]*2
		for i in n:
			var p := post_line(run[0],run[1],float(i)/n)
			var q := post_line(run[0],run[1],float(i+1)/n)
			span(p-Vector3.UP*.12,q-Vector3.UP*.12,.20,.66,"2#a5a194")
		mesh_run(func(t: float) -> Vector3: return post_line(run[0],run[1],t)+Vector3.UP*.21,run[2],run[3],1.1,"a8a89c")
	# 구획선: 축대를 따라 뒤쪽 줄, 선로 쪽 줄
	var along: Vector3 = (BACK[1]-BACK[0]).normalized()
	var out := along.cross(Vector3.UP)
	if out.z<0:
		out = -out
	for i in 5:
		var at: Vector3 = BACK[0]+along*(.65+i*2.62)+out*.5
		line(at,at+out*4.1)
	line(BACK[0]+along*.65+out*4.6,BACK[0]+along*11.1+out*4.6)
	var run_south: Vector3 = (SOUTH[1]-SOUTH[0]).normalized()
	var north := run_south.cross(Vector3.UP)
	if north.z>0:
		north = -north
	line(SOUTH[0]+run_south*.5+north*5.0,SOUTH[0]+run_south*10.2+north*5.0)
	for i in 3:
		var at: Vector3 = SOUTH[0]+run_south*(.5+i*4.85)+north*.5
		line(at,at+north*4.5)

func line(from: Vector3,to: Vector3) -> void:
	var n := maxi(1,ceili(from.distance_to(to)/.6))
	for i in n:
		var p := from.lerp(to,float(i)/n)
		var q := from.lerp(to,float(i+1)/n)
		span(Vector3(p.x,yard(p)+.004,p.z),Vector3(q.x,yard(q)+.004,q.z),.11,.012,LINE)

func bank_top(x: float) -> float:
	return lerpf(11.95,12.62,clampf((x-249.6)/5.9,0.,1.))

# 뒷집 마당을 받치는 콘크리트 축대와 검은 울타리
func bank() -> void:
	var along: Vector3 = (BACK[1]-BACK[0]).normalized()
	var size: float = BACK[0].distance_to(BACK[1])
	wall = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),BACK[0])
	var foot := func(a: float) -> float: return yard(wall*Vector3(a,0,.1))-.3
	var top := func(a: float) -> float: return bank_top((wall*Vector3(a,0,0)).x)
	skin(0.,size,[[foot,.10],[top,-.12]],true,0.,"BackWall")
	for i in 12:
		var a := size*(i+.5)/12.
		b(a,top.call(a)+.0,-.24,size/12.+.01,.10,.30,"2#b4b1a6")
		if i%3==0 and i:
			bar(Vector3(size*i/12.,foot.call(size*i/12.)+.3,.09),Vector3(size*i/12.,top.call(size*i/12.),-.11),.010,"8c8b84")
	for i in 9:
		b(.8+i*1.5,foot.call(.8+i*1.5)+.85,.045,.05,.05,.05,"55554f")
	b(size+.02,11.1,-1.6,.18,3.0,3.5,"2#a5a297")
	mesh_run(func(t: float) -> Vector3: return Vector3(t*size,top.call(t*size)+.05,-.26),7,96,1.02,BLACK)
	# 쉼터 쪽 낮은 경계 턱
	wall = Transform3D.IDENTITY
	for i in 5:
		var p := Vector3(249.42,0,-127.55-i*.58)
		b(p.x,maxf(yard(p),10.3)-.10,p.z-.29,.20,.55,.575,"2#a5a194")
