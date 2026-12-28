extends Node3D
## 번쩍임, 고리, 튀는 국물, 먼지, 꼬리빛, 잔상, 깨진 자국. 모두 game 이 주는 시간으로 움직여서 느린 화면에서는 같이 느려진다.
const AMBER := Color(1.,.66,.22)
const DROPS := 420
const PUFFS := 160
var live: Array[Dictionary] = []
var drops := MultiMesh.new()
var puffs := MultiMesh.new()
var drop := []                      # [자리, 속도, 나이, 수명, 굵기, 색]
var puff := []
var ribbons := {}                   # 이름 → {points, color, wide, on}
var ribbon := ImmediateMesh.new()
var dice := RandomNumberGenerator.new()
var glow: ShaderMaterial
var star: QuadMesh

func _ready() -> void:
	dice.seed = 3
	var b := SphereMesh.new(); b.radius = .5; b.height = 1.; b.radial_segments = 8; b.rings = 4
	drops.transform_format = MultiMesh.TRANSFORM_3D; drops.use_colors = true; drops.mesh = b; drops.instance_count = DROPS; drops.visible_instance_count = 0
	var n := MultiMeshInstance3D.new(); n.multimesh = drops; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.material_override = shader("shader_type spatial; render_mode unshaded; void fragment(){ALBEDO=COLOR.rgb*COLOR.a;}")
	n.custom_aabb = AABB(Vector3(-100,-20,-100),Vector3(200,60,200)); add_child(n)
	var q := QuadMesh.new(); q.size = Vector2.ONE
	puffs.transform_format = MultiMesh.TRANSFORM_3D; puffs.use_colors = true; puffs.mesh = q; puffs.instance_count = PUFFS; puffs.visible_instance_count = 0
	n = MultiMeshInstance3D.new(); n.multimesh = puffs; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.material_override = shader("shader_type spatial; render_mode unshaded,depth_draw_never,cull_disabled; void vertex(){mat4 m=INV_VIEW_MATRIX; float s=length(MODEL_MATRIX[0].xyz); MODELVIEW_MATRIX=VIEW_MATRIX*mat4(m[0]*s,m[1]*s,m[2]*s,MODEL_MATRIX[3]);} void fragment(){float d=length(UV-.5)*2.; ALBEDO=COLOR.rgb*(1.+.25*(.5-UV.y)); ALPHA=COLOR.a*smoothstep(1.,.35,d);}")
	n.custom_aabb = AABB(Vector3(-100,-20,-100),Vector3(200,60,200)); add_child(n)
	n = null
	var r := MeshInstance3D.new(); r.mesh = ribbon; r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.material_override = shader("shader_type spatial; render_mode unshaded,blend_add,cull_disabled,depth_draw_never; void fragment(){float e=1.-abs(UV.x*2.-1.); ALBEDO=COLOR.rgb*(.55+1.6*pow(e,3.)); ALPHA=COLOR.a*smoothstep(0.,.5,e);}")
	add_child(r)

static func shader(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = code
	return m

func quad(code: String,size: Vector2) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = size; m.mesh = q
	m.material_override = shader(code); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

const FACE := "void vertex(){MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);}"
## 맞은 자리의 별 모양 번쩍임
func flash(at: Vector3,size: float,color := AMBER) -> void:
	var m := quad("shader_type spatial; render_mode unshaded,blend_add,depth_test_disabled,cull_disabled; uniform float t; uniform vec3 c; uniform float a;"+FACE+"void fragment(){vec2 p=(UV-.5)*2.; float r=length(p); float w=atan(p.y,p.x)+a; float s=pow(abs(cos(w*2.)),18.)+.55*pow(abs(cos(w*3.+1.)),30.); float k=1.-t; float ray=s*smoothstep(.35+.65*sqrt(t)*1.6,.0,r); float core=smoothstep(.34*k,.0,r); ALBEDO=c*ray*2.2+vec3(1.,.95,.85)*core*3.; ALPHA=clamp((ray+core)*k,0.,1.);}",Vector2.ONE*size)
	m.position = at
	m.material_override.set_shader_parameter("c",color)
	m.material_override.set_shader_parameter("a",dice.randf()*TAU)
	add(m,.16,func(x: float) -> void: m.material_override.set_shader_parameter("t",x),true)

## 퍼지는 고리. face 가 있으면 그쪽을 보고, 없으면 땅에 깔린다.
func ring(at: Vector3,size: float,life := .35,color := AMBER,face := Vector3.UP) -> void:
	var m := quad("shader_type spatial; render_mode unshaded,blend_add,cull_disabled,depth_draw_never; uniform float t; uniform vec3 c; void fragment(){float r=length(UV-.5)*2.; float q=1.-pow(1.-t,3.); float w=.16*(1.-t)+.01; float l=smoothstep(w,0.,abs(r-q*.9)); ALBEDO=c*1.6; ALPHA=l*(1.-t);}",Vector2.ONE*size)
	m.position = at
	m.basis = Basis.looking_at(face,Vector3.UP if absf(face.y)<.9 else Vector3.RIGHT)
	m.material_override.set_shader_parameter("c",color)
	add(m,life,func(x: float) -> void: m.material_override.set_shader_parameter("t",x))

func crack(at: Vector3,size: float,face := Vector3.UP) -> void:
	var m := quad("shader_type spatial; render_mode cull_disabled,depth_draw_never; uniform float t; uniform float s; float h(float x){return fract(sin(x*91.7+s)*4375.5);} void fragment(){vec2 p=(UV-.5)*2.; float r=length(p); float w=(atan(p.y,p.x)/6.2831+.5)*11.; float j=(h(floor(r*9.)+floor(w)*3.)-.5)*.28; float d=abs(fract(w+j)-.5+(h(floor(w))-.5)*.5); float line=smoothstep(.045/(r+.15)*(1.-r),0.,d*.5)*step(r,.55+.45*h(floor(w)+5.)); float dent=smoothstep(.45,.0,r); ALBEDO=vec3(.13,.11,.11); ROUGHNESS=1.; ALPHA=clamp(line*.9+dent*.5,0.,1.)*(1.-smoothstep(.75,1.,t));}",Vector2.ONE*size)
	m.position = at+face*.03
	m.basis = Basis.looking_at(-face,Vector3.UP if absf(face.y)<.9 else Vector3.RIGHT)
	m.material_override.set_shader_parameter("s",dice.randf()*9.)
	add(m,7.,func(x: float) -> void: m.material_override.set_shader_parameter("t",x))

func add(node: Node3D,life: float,move: Callable,real := false) -> void:
	move.call(0.)
	live.append({"node":node,"t":0.,"life":life,"move":move,"real":real})

## 튀는 방울. 국물(호박색)과 파편(회색)에 함께 쓴다.
func burst(at: Vector3,way: Vector3,many: int,speed := 7.,color := AMBER,wide := .7,size := .034) -> void:
	for i in many:
		if drop.size()>=DROPS: drop.pop_front()
		var v := (way.normalized()+Vector3(dice.randfn(0,wide),dice.randfn(.15,wide),dice.randfn(0,wide)))*speed*dice.randf_range(.35,1.15)
		drop.append([at,v,0.,dice.randf_range(.25,.7),size*dice.randf_range(.5,1.4),color.lightened(dice.randf()*.12)])

func dust(at: Vector3,many: int,spread := 1.5,size := .6,color := Color("c9b7a2"),up := .6) -> void:
	for i in many:
		if puff.size()>=PUFFS: puff.pop_front()
		var a := dice.randf()*TAU
		var out := Vector3(cos(a),0,sin(a))*spread*dice.randf_range(.3,1.2)
		puff.append([at+out*.12+Vector3(0,.12,0),out+Vector3(0,up*dice.randf_range(.3,1.3),0),0.,dice.randf_range(.45,1.),size*dice.randf_range(.6,1.3),color])

func ghost(puppet: Node3D,color := AMBER,life := .3) -> void:
	var m := MeshInstance3D.new()
	m.mesh = puppet.skin.bake_mesh_from_current_skeleton_pose()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override = shader("shader_type spatial; render_mode unshaded,blend_add,depth_draw_never; uniform float t; uniform vec3 c; void fragment(){ALBEDO=c; ALPHA=.2*(1.-t)*(1.-t);}")
	m.material_override.set_shader_parameter("c",color)
	add_child(m)
	m.global_transform = puppet.skin.global_transform
	add(m,life,func(x: float) -> void: m.material_override.set_shader_parameter("t",x))

func streak(name: String,at: Vector3,color := AMBER,wide := .1) -> void:
	if not ribbons.has(name): ribbons[name] = {"points":[],"color":color,"wide":wide}
	ribbons[name].color = color; ribbons[name].wide = wide
	ribbons[name].points.push_front([at,0.])

func tick(delta: float,real: float,eye: Vector3) -> void:
	for l in live.duplicate():
		l.t += real if l.real else delta
		if l.t>=l.life: l.node.queue_free(); live.erase(l)
		else: l.move.call(l.t/l.life)
	var n := 0
	for d: Array in drop.duplicate():
		d[2] += delta
		if d[2]>=d[3]: drop.erase(d); continue
		d[1] += Vector3(0,-15.*delta,0); d[1] *= exp(-delta*1.4); d[0] += d[1]*delta
		var v: Vector3 = d[1]; var s: float = d[4]*(1.-pow(d[2]/d[3],2.))
		var way := v.normalized() if v.length()>.1 else Vector3.UP
		var b := Basis.looking_at(way,Vector3.UP if absf(way.y)<.95 else Vector3.RIGHT)
		drops.set_instance_transform(n,Transform3D(b.scaled_local(Vector3(s,s,s*(1.+v.length()*.32))),d[0]))
		drops.set_instance_color(n,Color(d[5].r,d[5].g,d[5].b,1.35))
		n += 1
	drops.visible_instance_count = n
	n = 0
	for p: Array in puff.duplicate():
		p[2] += delta
		if p[2]>=p[3]: puff.erase(p); continue
		var x: float = p[2]/p[3]
		p[1] *= exp(-delta*3.); p[0] += p[1]*delta
		puffs.set_instance_transform(n,Transform3D(Basis().scaled(Vector3.ONE*p[4]*(.5+1.3*sqrt(x))),p[0]))
		puffs.set_instance_color(n,Color(p[5].r,p[5].g,p[5].b,p[5].a*.42*(1.-x)*minf(1.,x*8.)))
		n += 1
	puffs.visible_instance_count = n
	ribbon.clear_surfaces()
	for name: String in ribbons.keys():
		var r: Dictionary = ribbons[name]
		for q: Array in r.points: q[1] += delta
		while r.points.size()>0 and r.points[-1][1]>.17: r.points.pop_back()
		if r.points.size()<3: continue
		ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in r.points.size():
			var a: Vector3 = r.points[i][0]
			var to: Vector3 = (r.points[mini(i+1,r.points.size()-1)][0]-r.points[maxi(i-1,0)][0])
			var side := to.cross(eye-a)
			side = side.normalized() if side.length()>.0001 else Vector3.UP
			var k: float = 1.-r.points[i][1]/.17
			ribbon.surface_set_color(Color(r.color.r,r.color.g,r.color.b,k*.85))
			ribbon.surface_set_uv(Vector2(0,0)); ribbon.surface_add_vertex(a+side*r.wide*k)
			ribbon.surface_set_uv(Vector2(1,0)); ribbon.surface_add_vertex(a-side*r.wide*k)
		ribbon.surface_end()
