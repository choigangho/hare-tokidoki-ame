extends Node3D
## 먹을 수 있는 라멘 한 그릇. 면은 묶음마다 가닥이 있고, 국물은 마신 만큼 줄며, 고명은 하나씩 집힌다.
## 시간이 지나면 식고(김이 옅어짐) 면이 불며, 고추기름을 치면 국물이 붉어진다. 부모는 가게(Meal.gd), 자리는 가게 안의 좌표다.
const FULL := .061        # 가득 찬 국물의 높이(그릇 바닥에서 m)
const FLOOR := .012
const STEPS := 20         # 집은 가닥 하나의 마디
const HELD := 8           # 한 입의 가닥
const BROTH := ["6a3212","b0702e","c9a04e"]
const OIL := ["d88a34","e89a3c","f2d27a"]
const THICK := [70.,120.,38.]
const TOPS := [
	[["nori",-.060,-.050,.5],["pork",.030,-.042,.2],["pork",.056,.006,-.4],["egg",-.050,.030,.9],["naruto",.006,.052,.3],["leek",-.004,-.004,0.]],
	[["sprouts",-.020,-.020,.4],["corn",.040,-.038,0.],["pork",.040,.034,.5],["leek",-.048,.042,0.]],
	[["pork",-.030,-.044,.1],["egg",.048,-.020,-.5],["menma",-.048,.026,.5],["leek",.022,.044,0.],["chili",.004,-.006,0.]]]
var town: Control
var kind := 0
var soup := 0.             # 국물의 높이(그릇 기준 m)
var heat := 1.             # 1 갓 나옴 → 0 다 식음
var soft := 0.             # 면이 분 정도
var red := 0.              # 고추기름
var strands: Array = []    # 묶음: {node, at(Vector2), y, lines}
var tops: Array = []       # 고명: {node, title, at, y, big, bites, r}
var mats := {}
var face_: MeshInstance3D  # 국물의 겉면
var liquid: ShaderMaterial
var vapor: MeshInstance3D
var rings: Array = []      # [x, z, 지난 시간, 세기]
var spots: Array = []      # 튄 국물 [node, 빠르기, 나이]
var rope: MeshInstance3D
var knots: PackedVector3Array = []
var olds: PackedVector3Array = []
var rests: PackedFloat32Array = []
var sheet: Image
var tex: ImageTexture
var dice := RandomNumberGenerator.new()
var drift := 0.

static func inner(y: float) -> float: return 0. if y<=FLOOR else .104*pow((y-FLOOR)/.066,.42)

func mat(title: String) -> ShaderMaterial:
	if title in mats: return mats[title]
	var m := ShaderMaterial.new()
	m.shader = load("res://pixel/food.gdshader")
	var im: Image = town.picture(title)
	m.set_shader_parameter("dots",Vector2(im.get_size()))
	im.generate_mipmaps()
	m.set_shader_parameter("art",ImageTexture.create_from_image(im))
	m.set_shader_parameter("ppm",512.)
	mats[title] = m
	return m

func form(title: String,tool: SurfaceTool,under: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = mat(title)
	node.layers = 8
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(node)
	return node

func tool_() -> SurfaceTool:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	return t

func quad(t: SurfaceTool,v: Array) -> void:      # [자리, 면 방향, uv, 결 방향] 넷
	var out: Vector3 = ((v[2][0] as Vector3)-v[0][0]).cross((v[1][0] as Vector3)-v[0][0])+((v[3][0] as Vector3)-v[0][0]).cross((v[2][0] as Vector3)-v[0][0])
	for q: int in ([0,1,2,0,2,3] if out.dot(v[0][1])>=0. else [0,2,1,0,3,2]):      # 면 방향이 앞이 되게
		t.set_normal(v[q][1]); t.set_tangent(Plane(v[q][3],1.)); t.set_uv(v[q][2]); t.add_vertex(v[q][0])

func round_(t: SurfaceTool,prof: Array,n := 28) -> void:
	var h: float = absf(prof[-1][0]-prof[0][0])
	for j in prof.size()-1:
		for i in n:
			var v := []
			for k: Array in [[j,i],[j,i+1],[j+1,i+1],[j+1,i]]:
				var a: float = TAU*k[1]/n
				var o := Vector3(cos(a),0,-sin(a))
				var n_: Vector3 = o*(prof[j+1][0]-prof[j][0])+Vector3.UP*(prof[j][1]-prof[j+1][1])
				v.append([o*prof[k[0]][1]+Vector3.UP*prof[k[0]][0],n_.normalized(),Vector2(k[1]/float(n),1.-(prof[k[0]][0]-prof[0][0])/h),Vector3(-sin(a),0,-cos(a))])
			quad(t,v)

# 둥근 줄. pts 를 따라 굵기 r
func tube(t: SurfaceTool,pts: Array,r: float,n := 6,repeat_ := 30.) -> void:
	var run := 0.
	var was := []
	for i in pts.size():
		var way: Vector3 = (pts[mini(i+1,pts.size()-1)]-pts[maxi(i-1,0)]).normalized()
		var s := way.cross(Vector3.UP if absf(way.y)<.9 else Vector3.RIGHT).normalized()
		var u := s.cross(way)
		if i: run += pts[i].distance_to(pts[i-1])
		var now := []
		for k in n+1:
			var a := TAU*k/n
			var o := s*cos(a)+u*sin(a)
			now.append([pts[i]+o*r*(.55 if i==0 or i==pts.size()-1 else 1.),o,Vector2(k/float(n),run*repeat_),way.cross(o)])
		if was:
			for k in n: quad(t,[was[k],was[k+1],now[k+1],now[k]])
		was = now

# 얇은 원판이나 네모. 윗면에는 cap, 옆면에는 rim
func slab(under: Node3D,cap: String,rim: String,s: Vector2,thick: float,round_in: bool) -> void:
	var t := tool_()
	for y: float in [thick,0.]:
		var v := []
		for q: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
			v.append([Vector3((q.x-.5)*s.x,y,(q.y-.5)*s.y),Vector3.UP if y>0. else Vector3.DOWN,q,Vector3.RIGHT])
		quad(t,v)
	form(cap,t,under)
	t = tool_()
	var n := 20 if round_in else 4
	for i in n:
		var v := []
		for k: Array in [[i,0.],[i+1,0.],[i+1,thick],[i,thick]]:
			var a: float = TAU*k[0]/n+(0. if round_in else PI*.25)
			var c := Vector2(cos(a),sin(a))*(.5 if round_in else .7071)
			v.append([Vector3(c.x*s.x,k[1],c.y*s.y),Vector3(c.x,0,c.y).normalized(),Vector2(k[0]/float(n)*4.,1.-k[1]/thick),Vector3(-c.y,0,c.x).normalized()])
		quad(t,v)
	form(rim,t,under)

func make(town_in: Control,kind_in: int) -> void:
	town = town_in
	kind = kind_in
	dice.seed = 12+kind*7
	var t := tool_()
	round_(t,[[0.,.044],[.011,.045],[.013,.056],[.024,.073],[.042,.090],[.062,.101],[.078,.107],[.080,.1055]])
	form("me_bowl",t)
	t = tool_()
	var prof := []
	for i in 12: var y := FLOOR+.066*pow(i/11.,1.7); prof.append([y,inner(y)])
	prof.append([.080,.1055])
	round_(t,prof)
	form("me_glaze",t)
	t = tool_()
	quad(t,[[Vector3(.046,.0155,.046),Vector3.UP,Vector2(0,0),Vector3.LEFT],[Vector3(-.046,.0155,.046),Vector3.UP,Vector2(1,0),Vector3.LEFT],[Vector3(-.046,.0155,-.046),Vector3.UP,Vector2(1,1),Vector3.LEFT],[Vector3(.046,.0155,-.046),Vector3.UP,Vector2(0,1),Vector3.LEFT]])
	form("me_seal",t).rotation.y = -PI*.5
	liquid = ShaderMaterial.new()
	liquid.shader = load("res://pixel/soup.gdshader")
	face_ = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(.30,.30)
	face_.mesh = plane
	face_.material_override = liquid
	face_.layers = 8
	face_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face_.top_level = true
	face_.visible = false
	add_child(face_)
	liquid.set_shader_parameter("lamps",[to_global(Vector3(.2,1.0,-.6)),to_global(Vector3(-.3,1.0,.5)),to_global(Vector3(-.9,1.3,-.1))])
	rope_()

# 국물을 붓는다(0~1)
func pour(much: float) -> void:
	soup = lerpf(.014,FULL if strands else .046,much)
	face_.visible = true
	if not vapor: steam()

func steam() -> void:
	vapor = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(.26,.42)
	vapor.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://pixel/steam.gdshader")
	m.set_shader_parameter("size",q.size)
	m.set_shader_parameter("thick",.5)
	m.set_shader_parameter("seed",17.+kind)
	m.set_shader_parameter("ppm",360.)
	m.set_shader_parameter("close",Vector2(.10,.42))
	m.set_shader_parameter("tint",Color("ffe6c2"))
	vapor.material_override = m
	vapor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vapor.position = Vector3(0,.27,0)
	add_child(vapor)
	town.boards.append(vapor)

# 면을 담는다. 묶음 아홉: 아래 넷, 위 다섯. 가닥은 접시에 사려 놓은 실타래처럼 둥글게 휜다
func noodles() -> void:
	for b in 9:
		var top := b>=4
		var turn_ := TAU*(b-4)/5.+.5 if top else TAU*b/4.
		var c := Vector2(cos(turn_),sin(turn_))*(.036 if top else .030)
		var node := Node3D.new()
		add_child(node)
		var t := tool_()
		var lines := []
		for i in 9:
			var pts := []
			var r0 := dice.randf_range(.014,.036)
			var a0 := dice.randf_range(0.,TAU)
			var sweep := dice.randf_range(3.2,5.6)*(1. if dice.randf()<.5 else -1.)
			var y0 := (.046+.0026*(i%6) if top else .021+.0034*(i%7))+dice.randf_range(-.002,.002)
			var o := c+Vector2(dice.randf_range(-.014,.014),dice.randf_range(-.014,.014))
			var wob := dice.randf_range(0.,TAU)
			for k in STEPS:
				var f := k/float(STEPS-1)
				var a := a0+sweep*f
				var p := o+Vector2(cos(a),sin(a)*.82)*(r0+.010*f+.0035*sin(f*17.+wob))
				var y := clampf(y0+.0045*sin(f*11.+wob*2.)-.006*absf(f-.5),FLOOR+.005,.068)
				var lim := inner(y)-.005
				if p.length()>lim: p = p.normalized()*lim
				pts.append(Vector3(p.x,y,p.y))
			tube(t,pts,.0019)
			lines.append(pts)
		form("me_noodle",t,node)
		mats.me_noodle.set_shader_parameter("sheen",.8)
		strands.append({"node":node,"at":c,"y":.052 if top else .030,"lines":lines})

func topping(i: int) -> void:
	var k: Array = TOPS[kind][i]
	var node := Node3D.new()
	var y := FULL+.001
	var big := true
	var bites := 2
	var r := .030
	node.position = Vector3(k[1],y,k[2])
	node.rotation.y = k[3]
	add_child(node)
	match k[0]:
		"pork":
			slab(node,"me_pork","me_rind",Vector2(.064,.062),.006,true)
			node.rotation += Vector3(dice.randf_range(-.12,.12),0,dice.randf_range(-.16,.05))
			mats.me_pork.set_shader_parameter("sheen",1.)
			bites = 3
		"naruto":
			slab(node,"me_naruto","me_naruto",Vector2(.040,.040),.005,true)
			r = .020
			bites = 1
		"nori":
			slab(node,"me_nori","me_nori",Vector2(.060,.088),.0009,false)
			node.position = Vector3(k[1]*1.08,.082,k[2]*1.08)
			node.basis = Basis(Vector3(k[2],0,-k[1]).normalized(),-.95)*Basis(Vector3.UP,atan2(k[1],k[2]))
			r = .034
		"egg":
			var t := tool_()
			var prof := []
			for j in 7: prof.append([-.017*cos(j/6.*PI*.5),.0195*sin(j/6.*PI*.5)+.0001])
			round_(t,prof,16)
			form("me_shell",t,node).scale = Vector3(1,1,1.28)
			t = tool_()
			var v := []
			for q: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]: v.append([Vector3((q.x-.5)*.0395,.0006,(q.y-.5)*.0505),Vector3.UP,q,Vector3.RIGHT])
			quad(t,v)
			form("me_egg",t,node)
			mats.me_egg.set_shader_parameter("sheen",1.)
			node.rotation += Vector3(.16,0,-.12)
			r = .024
		"menma":
			for j in 4:
				var s := Node3D.new()
				node.add_child(s)
				s.position = Vector3(-.018+.012*j,.002*(j%2),.004*sin(j*2.))
				s.rotation.y = .12*sin(j*3.)
				slab(s,"me_menma","me_menma",Vector2(.0105,.058),.0045,false)
			r = .028
			bites = 1
		"sprouts":
			var t := tool_()
			for j in 30:
				var a := dice.randf_range(0.,TAU)
				var c := Vector3(dice.randfn(0.,.014),.002+.022*dice.randf()*exp(-j*.02),dice.randfn(0.,.012))
				var l := dice.randf_range(.018,.028)
				var d := Vector3(cos(a),dice.randf_range(-.25,.25),sin(a))
				tube(t,[c-d*l,c-d*l*.3+Vector3(0,.003,0),c+d*l*.4+Vector3(0,.003,0),c+d*l],.0023,6,16.)
			form("me_sprout",t,node)
			mats.me_sprout.set_shader_parameter("sheen",.7)
			r = .034
			bites = 3
		"corn":
			for j in 16:
				var s := Node3D.new()
				node.add_child(s)
				s.position = Vector3(dice.randfn(0.,.012),.001+.006*dice.randf(),dice.randfn(0.,.010))
				s.rotation = Vector3(dice.randf_range(-.5,.5),dice.randf_range(0.,TAU),dice.randf_range(-.5,.5))
				slab(s,"me_corn","me_corn",Vector2(.0095,.0085),.006,false)
			r = .024
			bites = 2
		"leek":
			var t := tool_()
			for j in 26:
				var c := Vector3(dice.randfn(0.,.016),.0015+.004*dice.randf(),dice.randfn(0.,.013))
				var tip_ := Basis(Vector3(dice.randf_range(-1,1),0,dice.randf_range(-1,1)).normalized(),dice.randf_range(0.,.7))
				var q := dice.randf_range(.0036,.0058)
				for i2 in 9:
					var v := []
					for e: Array in [[i2,-.0015],[i2+1,-.0015],[i2+1,.0015],[i2,.0015]]:
						var a: float = TAU*e[0]/9.
						v.append([c+tip_*Vector3(cos(a)*q,e[1],sin(a)*q),tip_*Vector3(cos(a),.6,sin(a)).normalized(),Vector2(e[0]/9.,.5+e[1]*300.),tip_*Vector3(-sin(a),0,cos(a))])
					quad(t,v)
			form("me_leek",t,node)
			big = false
			r = .022
			bites = 1
		"chili":
			var t := tool_()
			for j in 9:
				var a := dice.randf_range(0.,TAU)
				var l := dice.randf_range(.012,.020)
				var c := Vector3(dice.randfn(0.,.005),.004+.002*j,dice.randfn(0.,.005))
				var d := Vector3(cos(a),0,sin(a))
				tube(t,[c-d*l,c-d.cross(Vector3.UP)*.004+Vector3(0,.003,0),c+d*l],.0008,4)
			form("me_chili",t,node)
			big = false
			r = .016
			bites = 1
	tops.append({"node":node,"title":k[0],"home":node.transform,"big":big,"bites":bites,"all":bites,"r":r,"drop":1.,"gone":false})
	node.set_meta("fall",.09)
	ripple(node.position,.5)

# ---- 집기. p 는 그릇 기준의 자리
func nearest_top(p: Vector3) -> int:
	var best := -1
	var least := 1.
	for i in tops.size():
		var t: Dictionary = tops[i]
		if t.gone: continue
		var d: float = Vector2(t.node.position.x-p.x,t.node.position.z-p.z).length()/t.r
		if d<least:
			least = d
			best = i
	return best

func nearest_bundle(p: Vector3) -> int:
	var best := -1
	var least := INF
	for i in strands.size():
		if strands[i].get("gone",false): continue
		var d: float = strands[i].at.distance_to(Vector2(p.x,p.z))-strands[i].y*2.
		if d<least:
			least = d
			best = i
	return best

func left() -> int: return strands.filter(func(s: Dictionary) -> bool: return not s.get("gone",false)).size()

# ---- 젓가락에 걸린 면. 마디의 자리는 가게 안의 좌표다
func rope_() -> void:
	rope = MeshInstance3D.new()
	var t := tool_()
	const SIDES := 6
	const RUNS := 44
	for s in HELD:
		for j in RUNS:
			for i in SIDES:
				for q: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
					t.set_uv(Vector2((i+q.x)/SIDES,(j+q.y)/RUNS*6.))
					t.set_uv2(Vector2(s,(j+q.y)/RUNS))
					t.set_normal(Vector3.UP)
					t.set_tangent(Plane(Vector3.RIGHT,1.))
					t.add_vertex(Vector3.ZERO)
	rope.mesh = t.commit()
	rope.custom_aabb = AABB(Vector3(-4,0,-8),Vector3(8,3,8))
	var m: ShaderMaterial = mat("me_noodle").duplicate()
	sheet = Image.create(STEPS,HELD,false,Image.FORMAT_RGBF)
	tex = ImageTexture.create_from_image(sheet)
	m.set_shader_parameter("hung",tex)
	m.set_shader_parameter("knots",Vector2(STEPS,HELD))
	m.set_shader_parameter("sheen",1.)
	mats["rope"] = m
	rope.material_override = m
	rope.layers = 8
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rope.visible = false
	get_parent().add_child(rope)

func lift(i: int) -> void:
	var b: Dictionary = strands[i]
	b.node.visible = false
	b["gone"] = true
	knots.resize(HELD*STEPS)
	rests.resize(HELD)
	for s in HELD:
		var far := 0.
		for k in STEPS:
			knots[s*STEPS+k] = transform*b.lines[s][k]
			if k: far += b.lines[s][k].distance_to(b.lines[s][k-1])
		rests[s] = far/(STEPS-1)
	olds = knots.duplicate()
	rope.visible = true

func lower(i: int) -> void:      # 놓친 면은 그릇으로 돌아간다
	strands[i].node.visible = true
	strands[i].erase("gone")
	rope.visible = false
	ripple(Vector3(strands[i].at.x,0,strands[i].at.y),1.6)
	splash(5,.7)

# 마디를 한 번 움직인다. tip 은 젓가락 끝(가게 좌표), pull 은 입으로 빨려 든 정도 0~1
func sway(delta: float,tip: Vector3,cross: Vector3,pull: float,strength: float) -> void:
	if not rope.visible: return
	var dt := clampf(delta,.001,.034)
	var me := transform
	var level := position.y+soup
	const PIN := 7
	for s in HELD:
		var o := s*STEPS
		var rest_ := rests[s]*(1.+.16*soft)*(1.-pull)
		var hold := tip+cross*((s-(HELD-1)*.5)*.0029)+Vector3(.0024*(s%2*2-1),.0012*(s%3),0)
		for k in STEPS:
			var p := knots[o+k]
			var wet := p.y<level
			var v := (p-olds[o+k])*(.80 if wet else .965)
			olds[o+k] = p
			v.y -= (1.4 if wet else 9.8)*dt*dt
			if pull>0.: v += Vector3(dice.randf_range(-1,1),dice.randf_range(-.4,.6),dice.randf_range(-1,1))*.0016*strength*(k/float(STEPS))
			knots[o+k] = p+v
		for it in 7:
			knots[o+PIN] = hold
			for k in range(PIN,STEPS-1): pull_(o+k,o+k+1,rest_,k==PIN)
			for k in range(PIN,0,-1): pull_(o+k,o+k-1,rest_,k==PIN)
		for k in STEPS:      # 그릇 안에 있는 마디는 벽을 넘지 못한다
			var p := knots[o+k]-position
			if p.y<.085 and Vector2(p.x,p.z).length()<.125:
				var y := maxf(p.y,FLOOR+.004)
				var lim := inner(minf(y,.078))-.003
				var q := Vector2(p.x,p.z)
				if q.length()>lim: q = q.normalized()*lim
				knots[o+k] = position+Vector3(q.x,y,q.y)
		for k in STEPS:
			var p := knots[o+k]
			sheet.set_pixel(k,s,Color(p.x,p.y,p.z))
	tex.update(sheet)

func pull_(a: int,b: int,want: float,fixed: bool) -> void:
	var d := knots[b]-knots[a]
	var l := d.length()
	if l<1e-6: return
	var off := d*((l-want)/l)
	if fixed: knots[b] -= off
	else:
		knots[a] += off*.5
		knots[b] -= off*.5

# ---- 물결과 튐
func ripple(p: Vector3,power: float) -> void:
	var g := to_global(Vector3(p.x,0,p.z))
	rings.append([g.x,g.z,0.,power])
	if rings.size()>6: rings.pop_front()

func splash(n: int,power: float) -> void:
	for i in n:
		var node := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = .0016+.0012*dice.randf()
		s.height = s.radius*2.
		s.radial_segments = 6
		s.rings = 3
		node.mesh = s
		node.material_override = mat("me_broth%d"%kind)
		node.layers = 8
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(node)
		node.position = position+Vector3(dice.randf_range(-.04,.04),soup,dice.randf_range(-.04,.04))
		spots.append([node,Vector3(dice.randf_range(-.5,.5),dice.randf_range(.7,1.35),dice.randf_range(-.5,.5))*power,0.])

func tick(delta: float) -> void:
	drift += delta
	if soup>0.:
		heat = maxf(0.,heat-delta/240.)
		soft = minf(1.,soft+delta/210.)
	var level := to_global(Vector3(0,soup,0))
	var broth := Color(BROTH[kind]).lerp(Color("a5230c"),red*.72)
	for title: String in mats:
		var m: ShaderMaterial = mats[title]
		m.set_shader_parameter("level",level.y if face_.visible and title!="me_bowl" else -99.)
		m.set_shader_parameter("broth",broth)
		m.set_shader_parameter("thick",THICK[kind])
	if mats.has("me_noodle"): mats.me_noodle.set_shader_parameter("girth",.0019)
	mats.rope.set_shader_parameter("girth",.0019*(1.+.30*soft))
	if face_.visible:
		face_.global_transform = Transform3D(Basis.IDENTITY,level)
		liquid.set_shader_parameter("bowl",global_transform.affine_inverse())
		liquid.set_shader_parameter("broth",broth)
		liquid.set_shader_parameter("oil",Color(OIL[kind]).lerp(Color("ff4a1a"),red*.85))
		liquid.set_shader_parameter("body",[.58,.84,.40][kind])
		liquid.set_shader_parameter("drift",drift*(.4+.6*heat))
		var all: Array = []
		for r: Array in rings:
			r[2] += delta
			all.append(Vector4(r[0],r[1],r[2],r[3]))
		while all.size()<6: all.append(Vector4.ZERO)
		rings = rings.filter(func(r: Array) -> bool: return r[2]<2.)
		liquid.set_shader_parameter("ring",all)
		face_.visible = soup>FLOOR+.0015
	if vapor:
		vapor.visible = visible and heat>.05 and soup>FLOOR+.004
		vapor.material_override.set_shader_parameter("thick",.40*heat)
	for t: Dictionary in tops:
		if t.gone or t.get("held",false): continue
		# 떨어져 앉고, 국물이 줄면 따라 내려간다
		var fall: float = maxf(0.,t.node.get_meta("fall",0.)-delta*.45)
		t.node.set_meta("fall",fall)
		var deep: float = clampf(FULL-soup,0.,.05)*(.55 if left()>3 else .9)
		t.node.transform = t.home
		t.node.position.y += fall-deep*(1. if t.title!="nori" else .25)
		var flat := Vector2(t.node.position.x,t.node.position.z)
		var lim := maxf(.02,inner(clampf(t.node.position.y,.02,.078))-t.r*.55)
		if flat.length()>lim and t.title!="nori":
			flat = flat.normalized()*lim
			t.node.position.x = flat.x
			t.node.position.z = flat.y
	for s: Array in spots:
		s[2] += delta
		s[1].y -= 9.8*delta
		s[0].position += s[1]*delta
		var land := 1.252 if s[0].position.x<-1.11 else 1.002
		if s[0].position.y<land and s[1].y<0.:
			s[0].position.y = land
			s[1] = Vector3.ZERO
			s[0].scale = Vector3(1.6,.25,1.6)
	for s: Array in spots.filter(func(a: Array) -> bool: return a[2]>24.): s[0].queue_free()
	spots = spots.filter(func(a: Array) -> bool: return a[2]<=24.)

func clear() -> void:
	if vapor: town.boards.erase(vapor)
	for s: Array in spots: s[0].queue_free()
	rope.queue_free()
	queue_free()
