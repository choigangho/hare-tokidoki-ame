extends RefCounted
# 한적한 자리 하나(중간길 집 앞)를 소품 없이 빛과 나무로 살려 보는 시험. --quiet 로만 켜진다.
# 낮은 해를 길 끝에 걸고, 그늘은 낮추고, 먼 데는 빛 안개에 잠기게 하고, 길가에 감나무 한 그루를 세운다.
# --quiet=sun,shade,haze,tree,calm 가운데 적은 것만 켠다(무엇이 먹히는지 가려 보려고). 이름이 없으면 모두.
const SUN := Vector3(1.,.115,.17)      # 길 동쪽 끝, 지평선에서 6.5도
const ROOT := Vector3(-87.98,13.3,-69.2)
var town: Control
var parts := ["sun","shade","haze","tree","calm","green","life","dots"]
var dice := RandomNumberGenerator.new()
var falling: Array = []
var life: RefCounted      # 사람과 살림(QuietLife.gd)
var folk: RefCounted      # 걸을 때 사람 그림을 한 방향씩만 올린다(QuietFolk.gd)
var walk: RefCounted      # 발 디딜 높이와 막힘(QuietWalk.gd)
var sound: Node3D        # 저녁의 소리(QuietSound.gd). --mute 로 끈다
var midway: GDScript = load("res://pixel/Midway1.gd")

static func on() -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quiet") and not a.begins_with("--quiet-"): return true
	return false

func build(town_in: Control) -> void:
	town = town_in
	dice.seed = 41
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quiet="): parts = Array(a.trim_prefix("--quiet=").split(","))
	light()
	if "calm" in parts: calm()
	if "tree" in parts:
		tree()
		litter()
		cat()
	if "green" in parts: green()
	if "life" in parts:
		life = load("res://pixel/QuietLife.gd").new()
		life.build(self)
		if not town.parade and "--quiet-film" not in OS.get_cmdline_user_args() and "--old-walk" not in OS.get_cmdline_user_args():      # 걸을 때만. --old-walk 는 견주어 볼 때
			var made: RefCounted = load("res://pixel/QuietWalk.gd").new()
			made.build(self)
			walk = made
			folk = load("res://pixel/QuietFolk.gd").new()
			folk.build(town)
			for node: Node3D in life.stay+life.souls.map(func(s: Array) -> Node3D: return s[0]): node.set_meta("quiet",true)
	if "life" in parts and load("res://pixel/QuietSound.gd").wanted():
		sound = load("res://pixel/QuietSound.gd").new()
		sound.build(self)
	if "dots" in parts: whole.call_deferred()      # 마지막 화면이 선 뒤에

# 온통 도트: 집, 길, 잎, 하늘, 빛까지 화면 전체를 같은 크기의 점(640×360)과 시장의 56색으로 찍는다.
# 가는 전선이 끊기지 않게 한 점 안은 네 번 뜬 뒤에 색을 고른다.
const CALM := ["907465","ae8f78","c8a888","8f877b","a39c8e","bbb3a1"]
func whole() -> void:
	town.grain(false)
	# 전등 밑의 흰 벽이 앉을 옅은 색이 56색에 없어 분홍과 잿빛 점으로 갈라졌다. 여기서만 그 사이 색 여섯을 더 둔다
	var was: Image = town.picture("palette")
	was.convert(Image.FORMAT_RGB8)
	var all := Image.create(was.get_width()+CALM.size(),1,false,Image.FORMAT_RGB8)
	all.blit_rect(was,Rect2i(Vector2i.ZERO,was.get_size()),Vector2i.ZERO)
	for i in CALM.size(): all.set_pixel(was.get_width()+i,0,Color(CALM[i]))
	town.last.set_shader_parameter("colors",ImageTexture.create_from_image(all))
	town.world.msaa_3d = Viewport.MSAA_4X

func has(k: String) -> bool: return k in parts

func light() -> void:
	var d := SUN.normalized()
	RenderingServer.global_shader_parameter_set("px_low",Vector4(d.x,d.y,d.z,1.))
	RenderingServer.global_shader_parameter_set("px_low_mix",Vector2(1. if has("shade") else 0.,1. if has("haze") else 0.))
	if not has("sun"):
		RenderingServer.global_shader_parameter_set("px_low",Vector4(d.x,d.y,d.z,.001))
		return
	var env: Environment = town.mood
	env.sky.sky_material.set_shader_parameter("sun",SUN)
	town.sunlight.look_at_from_position(SUN,Vector3.ZERO)
	town.sunlight.light_color = Color("ff9c4c")
	town.sunlight.light_energy = 2.1
	town.sunlight.light_volumetric_fog_energy = 2.2
	env.volumetric_fog_anisotropy = .55
	env.volumetric_fog_albedo = Color("ffd2a0")
	env.volumetric_fog_emission = Color("0c0a10")
	# 집 아래층은 벌써 전등을 켰다. 햇빛에 지지 않게 창 안쪽을 더 노랗게
	var kit: RefCounted = load("res://pixel/Kit.gd").new()
	kit.stand(Vector3(-91.03,0.,-74.25),.2)
	for u: float in [5.42,9.22,13.0,17.0]: town.lamp(kit.p(u,19.9,1.1),"ff7a20",5.,2.9)

# 넓은 바닥과 담은 얼룩을 눌러 쉬게 한다. 결은 남기고 큰 얼룩의 세기만 줄인다
func calm() -> void:
	for k: Array in [["mw_road",.72],["mw_yard",.6],["mw_tile",.3],["mw_tileb",.3],["mw_cope",.4]]:
		var im: Image = town.raw(k[0])
		if im.is_compressed(): im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		var small: Image = im.duplicate()
		small.resize(1,1,Image.INTERPOLATE_TRILINEAR)
		var mean := small.get_pixel(0,0)
		var flat := Image.create(im.get_width(),im.get_height(),false,Image.FORMAT_RGBA8)
		if k[0]=="mw_road": mean = Color("6f6468")      # 아스팔트는 보랏빛 도는 회색으로. 노을의 주황과 맞선다
		flat.fill(Color(mean.r,mean.g,mean.b,k[1]))
		im.clear_mipmaps()
		im.blend_rect(flat,Rect2i(Vector2i.ZERO,im.get_size()),Vector2i.ZERO)
		im.generate_mipmaps()
		var tex := ImageTexture.create_from_image(im)
		for m: ShaderMaterial in [town.skins.get(k[0]),town.village.outside.get(town.skins.get(k[0]))]:
			if m: m.set_shader_parameter("art",tex)

# --- 감나무 ---------------------------------------------------------------
var bark: SurfaceTool
var tips: Array = []
func limb(o: Vector3,way: Vector3,long: float,r: float,deep: int) -> void:
	var n := maxi(3,roundi(long/.28))
	var p := o
	var w := way.normalized()
	var was: Array = []
	for i in n+1:
		var t := float(i)/n
		var x := w.cross(Vector3(.31,.2,.93)).normalized()
		var y := x.cross(w).normalized()
		var rr := r*(1.-.42*t)*(1.+(.5*pow(1.-t,6.) if deep==6 else 0.))
		var ring := []
		var sides := 10 if r>.1 else 6 if r>.03 else 4
		for k in sides:
			var a := TAU*k/sides
			ring.append(p+(x*cos(a)+y*sin(a))*rr*(1.+(.12*sin(a*3.+t*4.) if r>.1 else 0.)))
		if was:
			for k in sides:
				var a := (k+1)%sides
				var q := [was[k],was[a],ring[a],ring[k]]
				var u := TAU*rr/sides
				var v := [Vector2(k*u,(i-1)*long/n),Vector2((k+1)*u,(i-1)*long/n),Vector2((k+1)*u,i*long/n),Vector2(k*u,i*long/n)]
				var nn: Vector3 = ((q[0]+q[1]+q[2]+q[3])*.25-p).slide(w).normalized()
				for j: int in [0,1,2,0,2,3]:
					bark.set_normal(nn)
					bark.set_tangent(Plane(nn.cross(w).normalized(),1.))
					bark.set_uv(v[j]/town.extent("al_bark"))
					bark.add_vertex(q[j])
		was = ring
		# 사람 키에 걸리는 잎은 달지 않는다: 길 위 3 m, 마당 위 2.6 m 밑
		if deep<=2 and i>0 and p.y>maxf(midway.road(p.x)+3.,20.7 if p.z<-72.6 else 0.): tips.append([p,deep])
		if i<n:
			# 감나무 가지는 마디마다 꺾이며 옆으로 눕는다
			w = (w+Vector3(dice.randfn(),dice.randfn()*.6+(.05 if deep>3 else -.02),dice.randfn())*(.02 if deep==6 else .10 if deep>4 else .17)).normalized()
			p += w*long/n
	if deep==0: return
	var kids := 3 if deep in [5,3] else 2
	var spin := dice.randf()*TAU
	for k in kids:
		var x := w.cross(Vector3(.2,.9,.3)).normalized()
		var y := x.cross(w).normalized()
		var a := spin+TAU*k/kids+dice.randfn()*.3
		var spread := dice.randf_range(.55,.95)
		var next := (w+(x*cos(a)+y*sin(a))*spread+Vector3.UP*.12+Vector3(.20,0.,-.13)).normalized()
		limb(p,next,(3.0 if deep==6 else long)*dice.randf_range(.64,.84),r*(.58 if kids==2 else .50)*dice.randf_range(.9,1.1),deep-1)

func tree() -> void:
	bark = SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	limb(ROOT,Vector3(.02,1.,-.04),6.6,.24,6)
	trunk("kaki")
	var piles := [[],[],[]]
	for t: Array in tips:
		if dice.randf()<(.22 if t[1]==2 else .1): continue
		for i in (7 if t[1]==0 else 4 if t[1]==1 else 2):
			var n := Vector3(dice.randfn(),dice.randfn(),dice.randfn()).normalized()
			var o: Vector3 = t[0]+n*.42*pow(dice.randf(),.5)
			var face := (n+Vector3(dice.randfn(),dice.randfn()+.5,dice.randfn())*.7).normalized()
			var x := face.cross(Vector3(dice.randfn(),dice.randfn(),dice.randfn())).normalized()
			var b := Basis(x,face.cross(x).normalized(),face)*dice.randf_range(.85,1.25)
			# 해를 받는 바깥쪽일수록 밝다
			var hot := clampf(.5+n.dot(SUN.normalized())*.4+dice.randfn()*.25,0.,.999)
			piles[int(hot*3.)].append(Transform3D(b,o))
	for k in 3: scatter("qt_leaf%d"%k,piles[k])

func trunk(title: String) -> void:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = bark.commit()
	node.material_override = town.village.airy(town.skin("al_bark"))
	town.street.add_child(node)

func card(title: String) -> Mesh:
	var s: Vector2 = town.extent(title)*.5
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v := [Vector3(-s.x,s.y,0),Vector3(s.x,s.y,0),Vector3(s.x,-s.y,0),Vector3(-s.x,-s.y,0)]
	var t := [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
	for j: int in [0,1,2,0,2,3]:
		tool.set_normal(Vector3.BACK)
		tool.set_tangent(Plane(Vector3.RIGHT,1.))
		tool.set_uv(t[j])
		tool.add_vertex(v[j])
	return tool.commit()

func scatter(title: String,list: Array,shadow := true) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = card(title)
	many.instance_count = list.size()
	for i in list.size(): many.set_instance_transform(i,list[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = town.skin(title,"leaf")
	if not shadow: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	town.street.add_child(node)
	return many

# 떨어진 잎: 나무 밑이 가장 두껍고, 도랑과 턱을 따라 길게 쓸려 있다
func litter() -> void:
	var piles := [[],[],[],[]]
	for i in 170:
		var x: float = ROOT.x+1.6+dice.randfn()*4.6
		if x<-104. or x>-69.: continue
		var a: float = midway.hill(x)
		var b: float = midway.sea(x)
		var t := dice.randf()
		var z := 0.
		var y: float = midway.road(x)+.006
		if i%5<3: z = lerpf(b-.02,a+midway.DITCH+midway.LIP,pow(t,2.4) if i%2 else 1.-pow(t,3.)*.6)      # 양쪽 턱에 모인다
		elif i%5==3: z = lerpf(b,a+.4,t)
		else:
			if x<-89.: continue
			z = a-.35-absf(dice.randfn())*1.3
			y = 18.006
		var tilt := Basis(Vector3.RIGHT,-PI*.5+dice.randfn()*.16).rotated(Vector3.UP,dice.randf()*TAU)
		piles[mini(3,int(absf(dice.randfn())*1.6))].append(Transform3D(tilt*dice.randf_range(.75,1.15),Vector3(x,y+dice.randf()*.015,z)))
	for k in 4: scatter("qt_fall%d"%k,piles[k],false)
	for i in 5: falling.append([Vector3(ROOT.x+dice.randf_range(-3.,8.),0.,ROOT.z+dice.randf_range(-5.,2.)),dice.randf()*9.,dice.randf_range(.45,.8),dice.randf()*TAU])
	var none := []
	for f in falling: none.append(Transform3D())
	air = scatter("qt_fall3",none,false)
	air.visible_instance_count = falling.size()
var air: MultiMesh

func cat() -> void:
	var node: MeshInstance3D = town.loose("cat0",Vector3(-81.4,18.02,midway.hill(-81.4)-.38))
	town.frames[node] = [["cat0","cat1","cat2","cat3","cat4","cat5","cat6","cat7"],5.]

# 멀리 있는 작은 물건은 그림자를 드리우지 않는다. 눈에는 안 보이면서 마을을 돌아볼 때 가장 무거운 일이다.
# 한 장에 조금씩 돌아가며 살핀다: [물건, 가운데]
const FAR_ := 36.
var casters: Array = []
var turn_at := -1
func hush() -> void:
	if turn_at<0:
		turn_at = 0
		for g: GeometryInstance3D in town.find_children("*","GeometryInstance3D",true,false):
			if g.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_ON or g is MeshInstance3D and g in town.cast: continue
			var box: AABB = g.global_transform*g.get_aabb()
			if box.size.length()<4.: casters.append([g,box.get_center()])
	var eye: Vector3 = town.eye.global_position
	for i in mini(160,casters.size()):
		turn_at = (turn_at+1)%casters.size()
		var k: Array = casters[turn_at]
		if not is_instance_valid(k[0]): continue
		var far := eye.distance_to(k[1])
		if k[0].cast_shadow and far>FAR_: k[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif not k[0].cast_shadow and far<FAR_-3.: k[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func tick(now: float) -> void:
	hush()
	if life: life.tick(now)
	if not air: return
	for i in falling.size():
		var f: Array = falling[i]
		var t := fposmod(now+f[1],9.)
		var o: Vector3 = f[0]
		o += Vector3(-t*.30+sin(t*1.7+f[3])*.28,22.6-t*f[2],cos(t*1.3+f[3])*.25-t*.10)
		air.set_instance_transform(i,Transform3D(Basis.from_euler(Vector3(t*2.1+f[3],t*1.4,t*2.7)),o))

# --- 담의 풀과 나무 --------------------------------------------------------
# 담쟁이 한 덩어리. g 는 가운데 x, 반너비, 늘어지는 길이
func vine(g: Array,ivy: Array) -> void:
	for i in int(g[1]*46.):
		var off := dice.randfn()*.5
		var x: float = g[0]+off*g[1]
		var line: Array = wall_at(x)
		if line.is_empty(): continue
		var y: float = midway.along(line,x,2)+.02
		var low: float = y-g[2]*exp(-off*off*2.2)*dice.randf_range(.35,1.15)
		var out: float = -.16
		var drift := dice.randfn()*.35
		while y>maxf(low,midway.road(x)+.05):
			var rim: float = midway.along(line,x,2)
			out = minf(out+.07,.09) if y>rim-.03 else maxf(out-.012,.045)
			if out>.05 or y<rim: y -= dice.randf_range(.03,.055)
			x += (drift+dice.randfn()*.5)*.035
			var n := Vector3(dice.randfn()*.5,.45+dice.randfn()*.3,1.).normalized()
			var side := n.cross(Vector3(dice.randfn()*.35,1.,0.)).normalized()
			var b := Basis(-side,n.cross(-side),n)*dice.randf_range(.55,1.15)
			var late := (rim-y)/maxf(g[2],.1)+dice.randfn()*.3      # 끝으로 갈수록 먼저 물든다
			ivy[0 if late<.55 else 1 if late<.95 else 2].append(Transform3D(b,Vector3(x,y,midway.along(line,x)+out+dice.randf()*.03)))

# 담쟁이는 담 위에서 몇 군데만 덩어리로 흘러내리고, 고사리는 이음매에, 키 큰 풀은 담 밑과 담 위 가장자리에 모인다.
func green() -> void:
	dice.seed = 905
	var ivy := [[],[],[]]
	for g: Array in [[-107.4,1.5,1.0],[-94.6,.9,.8],[-88.6,1.1,1.3],[-82.3,1.5,1.1],[-77.2,1.2,1.5],[-73.2,1.0,.8],[-69.0,.9,.9]]: vine(g,ivy)
	for k in 3: scatter("qt_ivy%d"%k,ivy[k])
	var fern := []
	var grass := [[],[]]
	for i in 34:
		var x := dice.randf_range(-111.,-68.)
		var line: Array = wall_at(x)
		if line.is_empty(): continue
		var y: float = midway.road(x)+pow(dice.randf(),1.6)*(midway.along(line,x,2)-midway.road(x)-.3)
		for a: float in [-.5,.6]: fern.append(up_card("qt_fern",Vector3(x,y,midway.along(line,x)+.07),a,dice.randf_range(.55,1.0)))
	for i in 230:
		var spot: float = [-108.6,-99.4,-92.6,-86.2,-79.2,-75.6,-70.2][dice.randi()%7] if dice.randf()<.75 else dice.randf_range(-111.,-68.)
		var x := spot+dice.randfn()*.55
		var line: Array = wall_at(x)
		if line.is_empty(): continue
		var above := i%5<2      # 담 위 가장자리에서 넘겨다보는 풀
		var y: float = midway.along(line,x,2)-.02 if above else midway.road(x)-.12
		var z: float = midway.along(line,x)+(-.30-dice.randf()*.12 if above else .05+dice.randf()*.10)
		grass[int(dice.randf()<.35)].append(up_card("qt_grass0",Vector3(x,y,z),dice.randf()*3.,dice.randf_range(.5,1.05)))
	var moss := [[],[]]
	var calm := [[],[]]
	for i in 420:
		var spot := sin(i*.37)*20.-90.
		var x := spot+dice.randfn()*.7
		var line: Array = wall_at(x)
		if line.is_empty(): continue
		var under := i%3==0
		var y: float = midway.road(x)+.02+dice.randf()*.08 if under else midway.along(line,x,2)-.02-dice.randf()*.04
		var tuft := Transform3D(Basis(Vector3.RIGHT,-.35)*dice.randf_range(.6,1.25),Vector3(x,y,midway.along(line,x)+.075+dice.randf()*.02))
		if x>-93.2: moss[i%2].append(tuft)
		else: calm[i%2].append(tuft)      # 가정집 서쪽의 두 집 앞. 눈높이라 점을 흩지 않은 이끼를 쓴다
	for k in 2:
		scatter("qt_moss%d"%k,moss[k])
		scatter("wv_moss%d"%k,calm[k])
	# 두부 가게 건너편으로 이은 담도 같은 손으로. 두 담의 이음매는 늘어진 담쟁이가 덮는다
	ivy = [[],[],[]]
	for g: Array in [[-67.75,.75,2.1],[-65.2,1.0,1.0],[-62.0,.9,.6]]: vine(g,ivy)
	for k in 3: scatter("qt_ivy%d"%k,ivy[k])
	moss = [[],[]]
	for i in 130:
		var x := dice.randf_range(-68.6,-61.)
		var line: Array = wall_at(x)
		if line.is_empty(): continue
		if i<9:
			var y: float = midway.road(x)+pow(dice.randf(),1.4)*(midway.along(line,x,2)-midway.road(x)-.3)
			for a: float in [-.5,.6]: fern.append(up_card("qt_fern",Vector3(x,y,midway.along(line,x)+.07),a,dice.randf_range(.55,1.0)))
		var y2: float = midway.road(x)+.02+dice.randf()*.08 if i%3==0 else midway.along(line,x,2)-.02-dice.randf()*.04
		moss[i%2].append(Transform3D(Basis(Vector3.RIGHT,-.35)*dice.randf_range(.6,1.25),Vector3(x,y2,midway.along(line,x)+.075+dice.randf()*.02)))
	for k in 2: scatter("qt_moss%d"%k,moss[k])
	scatter("qt_fern",fern)
	for k in 2: scatter("qt_grass%d"%k,grass[k])
	# 담 위 비탈의 늘푸른나무: 길 위로 어두운 잎을 드리워 노을 앞에 그림자로 선다
	tips = []
	bark = SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	limb(Vector3(-73.6,16.9,-74.5),Vector3(-.10,1.,.30),3.4,.15,5)
	trunk("pine")
	var piles := [[],[],[]]
	for t: Array in tips:
		for i in (6 if t[1]==0 else 3):
			var n := Vector3(dice.randfn(),dice.randfn(),dice.randfn()).normalized()
			var face := (n+Vector3(dice.randfn(),dice.randfn()+.8,dice.randfn())*.6).normalized()
			var x := face.cross(Vector3(dice.randfn(),dice.randfn(),dice.randfn())).normalized()
			piles[clampi(int(1.2+n.y*1.3+dice.randfn()*.4),0,2)].append(Transform3D(Basis(x,face.cross(x).normalized(),face)*dice.randf_range(.9,1.3),t[0]+n*.36*pow(dice.randf(),.5)))
	for k in 3: scatter("qt_pine%d"%k,piles[k])

func wall_at(x: float) -> Array:
	for part: Dictionary in midway.data().walls:
		if x>part.line[0][0]+.05 and x<part.line[-1][0]-.05: return part.line
	return []

# 밑동을 땅에 대고 선 그림 한 장
func up_card(title: String,o: Vector3,turn: float,big: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,turn)*big,o+Vector3.UP*town.extent(title).y*.5*big)

# --- 걷기 -----------------------------------------------------------------
# 가정집 앞을 지나 목욕탕 앞마당을 거쳐 마루 앞까지. [초, x, 길을 가로지르는 자리 0 바다~1 산(음수는 앞마당과 안), 고개(도, + 왼쪽), 끄덕임(도)]
const WALK := [[0.,-90.5,.45,14.,1.],[3.,-87.0,.45,26.,3.],[6.,-83.2,.45,24.,2.],[8.5,-80.0,.45,4.,0.],[11.,-77.2,.42,-10.,0.],[13.,-75.0,.40,-34.,0.],[15.,-73.2,.36,-72.,0.],[17.,-72.5,.20,-92.,0.],[19.5,-72.45,-.55,-92.,-2.],[22.,-72.4,-1.10,-90.,-3.],[24.,-72.35,-1.16,-88.,-3.],[26.5,-72.5,-1.12,-110.,-3.],[30.,-72.5,-1.12,-112.,-3.]]
func place(t: float) -> void:
	var i := 0
	while i<WALK.size()-2 and t>WALK[i+1][0]: i += 1
	var a: Array = WALK[i]
	var b: Array = WALK[i+1]
	var p: Array = WALK[maxi(i-1,0)]
	var q: Array = WALK[mini(i+2,WALK.size()-1)]
	var u := clampf((t-a[0])/(b[0]-a[0]),0.,1.)
	var v := []
	for k in range(1,5):
		var m0: float = (b[k]-p[k])/maxf(b[0]-p[0],.01)*(b[0]-a[0])
		var m1: float = (q[k]-a[k])/maxf(q[0]-a[0],.01)*(b[0]-a[0])
		v.append(a[k]*(2*u*u*u-3*u*u+1)+m0*(u*u*u-2*u*u+u)+b[k]*(3*u*u-2*u*u*u)+m1*(u*u*u-u*u))
	var x: float = v[0]
	var z := lerpf(midway.sea(x)-.1,midway.hill(x)+.5,v[1])
	var ahead := Vector3(1.,midway.road(x+1.5)/1.5-midway.road(x)/1.5,(midway.sea(x+1.5)-midway.sea(x)+midway.hill(x+1.5)-midway.hill(x))/3.)
	var floor_y: float = midway.road(x)
	if v[1]<0.: floor_y = lerpf(floor_y,15.60,smoothstep(-70.2,-68.1,z))      # 앞마당에서 신 벗는 바닥으로
	floor_y -= .36*exp(-pow((z+68.88)/.42,2.))      # 포렴 밑으로 고개를 숙인다
	town.eye.position = Vector3(x,floor_y+1.6+.018*sin((x+z)*4.4),z)
	town.eye.fov = 66.
	town.eye.rotation = Vector3(deg_to_rad(v[3])+atan(ahead.y)*.6*cos(deg_to_rad(v[2])),atan2(-ahead.x,-ahead.z)+deg_to_rad(v[2]),0.)

# --quiet-film 폴더 처음 끝 초마다몇장: 시장은 그리지 않고 이 자리만 찍는다
# --quiet-look 으로 자리를 줄 수도 있다. --quiet-at=초,초… 를 붙이면 그 때만 한 장씩
func film(folder: String,from: int,to: int,rate: float) -> void:
	var only := []
	var looks := []
	var start := 20.      # 첫 장의 마을 시각. 전철은 40초와 그 뒤 108초마다 지난다
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quiet-clock="): start = float(a.trim_prefix("--quiet-clock="))
		if a.begins_with("--quiet-look="): looks = Array(a.trim_prefix("--quiet-look=").split("/"))
	town.filming = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quiet-at="): only = Array(a.trim_prefix("--quiet-at=").split_floats(","))
	town.below.render_target_update_mode = SubViewport.UPDATE_DISABLED
	RenderingServer.render_loop_enabled = false
	for i in (range(only.size()) if only else range(from,to)):
		var t: float = only[i] if only else i/rate
		town.clock = t+start
		place(t)
		if looks:      # --quiet-look=눈x,y,z,보는x,y,z,화각/… : 정해 둔 자리에서 들여다본다
			var k: PackedFloat64Array = (looks[i%looks.size()] as String).split_floats(",")
			town.eye.position = Vector3(k[0],k[1],k[2])
			town.eye.look_at(Vector3(k[3],k[4],k[5]))
			town.eye.fov = k[6]
		town.refresh()
		for k in (4 if i==from or only else 1):
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
		town.get_viewport().get_texture().get_image().save_jpg("%s/q_%04d.jpg"%[folder,i],.93)
		RenderingServer.render_loop_enabled = false
