extends CanvasLayer
## 화면 위에 얹는 연출: 집중선, 두 색으로 끊기는 한 순간, 위아래 검은 띠, 느린 순간의 빛깔, 자막과 안내.
var pane := ColorRect.new()
var m := ShaderMaterial.new()
var lines := 0.; var snap := 0.; var band := 0.; var band_to := 0.; var calm := 0.; var calm_to := 0.; var shut := 0.; var shut_to := 0.
var clock := 0.
var say := Label.new(); var who := Label.new(); var hint := Label.new(); var keys := Label.new(); var mark := Label.new()
var words := ""; var shown := 0.; var hint_life := 0.; var saying := false

func _ready() -> void:
	m.shader = Shader.new()
	m.shader.code = """shader_type canvas_item; uniform sampler2D s:hint_screen_texture,filter_linear; uniform float lines; uniform float snap; uniform float band; uniform float calm; uniform float shut; uniform float n;
float h(float x){return fract(sin(x*127.1+n*31.7)*43758.5);}
void fragment(){vec2 p=SCREEN_UV-.5; float asp=SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x; vec2 q=vec2(p.x*asp,p.y); float r=length(q);
 vec3 c=texture(s,SCREEN_UV).rgb;
 if(lines>.01){vec3 b=vec3(0.); for(int i=1;i<5;i++) b+=texture(s,.5+p*(1.-float(i)*.018*lines)).rgb; c=mix(c,b/4.,smoothstep(.15,.6,r)*.8);
  float w=atan(q.y,q.x)*22.; float k=h(floor(w)); float l=smoothstep(.62,1.,k)*smoothstep(.5,.0,abs(fract(w)-.5)*(1.1/max(.05,(r-.3)*1.6))); c=mix(c,vec3(1.,.93,.8),clamp(l*lines*smoothstep(.34,.75,r),0.,.8));}
 float g=dot(c,vec3(.3,.59,.11)); c=mix(c,mix(vec3(g),c,.45)*vec3(.8,.88,1.12),calm*.7);
 if(snap>.01){float e=smoothstep(.34,.40,g); vec3 two=snap>1.5?mix(vec3(.05,.04,.09),vec3(1.,.9,.72),e):mix(vec3(1.,.72,.3),vec3(.06,.04,.08),e); c=mix(c,two,min(1.,snap));}
 c*=1.-.34*smoothstep(.45,1.05,r); if(abs(p.y)>.5-band*.095) c=vec3(.02,.015,.02); c*=1.-shut; COLOR=vec4(c,1.);}"""
	pane.material = m
	pane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pane)
	var serif := font("res://assets/fonts/GowunBatang-Regular.ttf"); var sans := font("res://assets/fonts/PretendardJP-Medium.otf")
	for l: Array in [[say,serif,.80,30],[who,sans,.755,17],[hint,sans,.90,20],[mark,serif,.40,54]]:
		var a: Label = l[0]; a.set_anchors_preset(Control.PRESET_FULL_RECT); a.anchor_top = l[2]; a.anchor_bottom = l[2]+.09; a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		a.add_theme_font_override("font",l[1]); a.add_theme_font_size_override("font_size",l[3]); a.add_theme_color_override("font_color",Color("f3e9d8")); a.add_theme_color_override("font_outline_color",Color(.06,.04,.05,.85)); a.add_theme_constant_override("outline_size",8)
		add_child(a)
	who.add_theme_color_override("font_color",Color("f0b060"))
	keys.position = Vector2(22,18); keys.add_theme_font_override("font",sans); keys.add_theme_font_size_override("font_size",15); keys.add_theme_color_override("font_color",Color(1,1,1,.86)); keys.add_theme_color_override("font_outline_color",Color(0,0,0,.6)); keys.add_theme_constant_override("outline_size",5)
	add_child(keys)

static func font(path: String) -> Font:
	if ResourceLoader.exists(path): return load(path)
	var f := FontFile.new(); f.load_dynamic_font(ProjectSettings.globalize_path(path))
	return f

func punch(x: float) -> void: lines = maxf(lines,x)
func impact(x := 2.) -> void: snap = x
func talk(name: String,text: String) -> void: who.text = name; words = text; shown = 0.; saying = true
func quiet() -> void: words = ""; who.text = ""; say.text = ""; saying = false
func tip(text: String) -> void: hint.text = text

func tick(delta: float) -> void:
	clock += delta
	lines = move_toward(lines,0.,delta*2.6)
	snap = 0. if snap<.3 else snap-delta*18.
	band = move_toward(band,band_to,delta*5.); calm = move_toward(calm,calm_to,delta*6.); shut = move_toward(shut,shut_to,delta*4.)
	for v: Array in [["lines",lines],["snap",snap],["band",band*band*(3.-2.*band)],["calm",calm],["shut",shut],["n",floorf(clock*24.)]]: m.set_shader_parameter(v[0],v[1])
	if words!="":
		shown += delta*24.
		say.text = words.left(int(shown))
func full() -> bool: return shown>=words.length()
func talking() -> bool: return words!=""
