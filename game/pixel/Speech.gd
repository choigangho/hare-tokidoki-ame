extends Node3D
## 말풍선. 짧은 꼬리는 말하는 사람의 머리에서 나오고, 몸통은 보는 사람 쪽으로 조금 늦게 따라 돈다.
## 가게에 매이지 않는다. 하나를 만들어 눈(카메라)을 맡기고, say() 로 말하게 하고, 장마다 tick() 을 부른다.
##   var speech := load("res://pixel/Speech.gd").new(); 어디든.add_child(speech); speech.eye = 카메라
##   speech.say("자리 있습니다.",사람,{"mouth":Vector3(0,1.2,0)},지금시각)
## 말 한 줄마다 세 가지를 준다. loud 목소리(0 혼잣말, 1 보통, 2 외침), to 듣는 이(all 모두, me 나, other 다른 사람, self 혼자),
## mood 의도(hesitate 망설임, angry 화남, hide 숨김, glad 반가움). 크기·떨림·기울기·박자·테두리가 여기서 나온다(taste()).
## 같은 사람이 이어 말하면 새로 띄우지 않고 있던 말풍선이 다음 모습으로 변해 간다.
## 내가 다가가 바라보는 정도(mind, 0~1) 하나로 모든 것이 이어진다. 흘려듣는 말은 작고 옅고, 마음을 기울이면 또렷해지며, 물러나면 다시 옅어진다.
## 나에게 하던 말은 물러나는 만큼 느려지다 멎고, 다시 다가가면 멎은 글자에서 이어진다.
## 사람은 아무 Node3D 나 된다. heading 메타(라디안)가 있으면 그것을, 없으면 마디의 +z 를 얼굴 쪽으로 본다.
## 켜고 끄기: 지금은 말 없이 두기로 해서 꺼져 있다. 실행할 때 --say 를 붙이면 켜진다(allowed()). 사람들이 돌아보는 것은 말풍선과 상관없이 남는다(Folk.gd).
const LINES := 440.        # 화면 높이를 몇 점으로 보는가. 클수록 말풍선이 작다
const SIZE := 22           # 글자 크기(점)
const WRAP := 12           # 한 줄에 몇 자까지. 넘으면 빈칸에서 두 줄로 접는다
const PACE := .062         # 글자 하나가 나오는 데 걸리는 시간
const REST := {",":.16,".":.24,"?":.24,"!":.2,"…":.34}      # 부호 뒤의 숨
const OPEN := .30
const SHUT := .36
const MARGIN := 16.        # 화면 가장자리에서 띄우는 폭(점)
const FAR := 15.           # 이보다 멀면 안 뜬다(m)
const TAIL := 15.          # 머리에서 몸통까지(점)
const LEAN := .20          # 몸통이 늦게 따라올 때의 가장 큰 각(라디안)은 이 두 배
const NUMBERS := ["한","두","세","네","다섯","여섯","열","스무","십","이십","삼십","사십","오십","백","천"]
# 의도마다 [글자의 박자, 낱말 사이의 숨]
const BEAT := {"":[1.,0.],"hesitate":[1.45,.17],"angry":[.62,0.],"hide":[1.15,.05],"glad":[.80,0.]}
class Bubble:
	var words := ""
	var who: Node3D
	var mouth := Vector3(0,1.5,0)      # 사람 기준의 입 높이
	var head := .25                    # 입에서 정수리까지
	var since := 0.                    # 말하기 시작한 시각
	var stay := 2.                     # 다 닫힐 때까지
	var talk := 1.                     # 글자가 다 나올 때까지
	var look := "default"
	var loud := 1.
	var to := "all"
	var air := 0.                      # 이 말이 뜬 동안 둘레를 가라앉히는 세기(0~1, Air.gd). 꼭 필요한 장면에만 준다
	var about := Vector3.INF           # 말이 가리키는 것의 자리(세계). 그때 거기에도 빛이 남는다
	var mood := ""
	var ear := 2.1                     # 숨기는 말이 읽히는 거리(m)
	var mind := 0.
	var size := 1.
	var is_ := {}                      # 지금의 모습. taste() 가 정한 것으로 이어서 변해 간다
	var marks: Array = []              # 글자마다 [나오는 때, 오른쪽 끝, 줄]
	var full := Vector2(60,18)         # 글자가 다 나왔을 때의 반크기
	var swell := Vector2.ZERO
	var half := Vector2(60,18)
	var node: MeshInstance3D
	var mat: ShaderMaterial
	var fresh := true
	var lean := 1.                     # 마주 볼 때 비켜 서는 쪽
	var at := Vector2.ZERO             # 입에서 몸통 가운데까지(점)
	var speed := Vector2.ZERO
	var goal := Vector2.ZERO
	var turn := Vector2.ZERO           # 몸통이 보는 쪽(세계의 좌우각, 위아래각)
	var spin := Vector2.ZERO
	var spot := Vector2.ZERO           # 입의 화면 자리(점)
	var deep := 1.
	var scale := 1.                    # 점 하나가 화면에서 차지하는 배수
	var tip := Vector2.ZERO
var eye: Camera3D
var on := true
var seat := 1.                         # 나와 말할 때 말풍선의 자리: 0 머리 위 그대로, 1 얼굴 옆으로 내려온다
var known := {}                        # 사람마다 [입의 자리, 말이 닿는 거리, 지금의 mind]
# 사람마다의 색·모양·무늬·글씨. say() 의 "look" 에 이름을 준다. 새 사람은 speech_looks.json 에 한 줄 더한다
var looks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/speech_looks.json"))
var all: Array[Bubble] = []
var heads: Array[Vector3] = []        # 가리지 말아야 할 다른 얼굴(세계). 비워 두면 말하는 사람들끼리만 피한다
static var types := {}

static func allowed() -> bool:
	var args := OS.get_cmdline_user_args()
	return "--say" in args or "--talk" in args

# 나를 돌아보는 사람들을 둘까. 홍보 컷에서는 먹던 대로 둔다
static func lively() -> bool:
	var args := OS.get_cmdline_user_args()
	return "--reel" not in args or "--say" in args

# ---- 말하기
func say(words: String,who: Node3D,more := {},now := 0.) -> Bubble:
	var old: Bubble = null
	for o: Bubble in all.duplicate():
		if o.who==who:
			old = o
			drop(o)
	var b := Bubble.new()
	b.words = fold_(words)
	b.who = who
	b.since = now
	for k: String in more: b.set(k,more[k])
	if not known.has(who): watch(who,b.mouth,2.)
	b.mind = mind(who)
	var kind: Dictionary = looks.get(b.look,looks.default)
	var art := write(b,kind)
	b.full = Vector2(art.get_size())*.5+Vector2(16,10)
	b.half = Vector2(15,b.full.y if b.marks[-1][2]==0 else 23.)
	b.is_ = taste(b)
	if old and not old.fresh:      # 있던 말풍선이 이어서 변한다
		for k: String in ["half","at","speed","goal","turn","spin","lean","size","is_","fresh"]: b.set(k,old.get(k))
		b.is_.on = 1.
	if not more.has("stay"): b.stay = b.talk+maxf(1.2,words.length()*.055)+SHUT
	b.mat = ShaderMaterial.new()
	b.mat.shader = load("res://pixel/speech.gdshader")
	b.mat.set_shader_parameter("ink",ImageTexture.create_from_image(art))
	b.mat.set_shader_parameter("letters",Vector2(art.get_size()))
	for k: String in ["paper","line","edge","warm"]: b.mat.set_shader_parameter(k,Color(kind[k]))
	b.mat.set_shader_parameter("text",Color(kind.ink))
	b.mat.set_shader_parameter("cut",int(kind.cut))
	b.mat.set_shader_parameter("weave",int(kind.weave))
	b.mat.set_shader_parameter("curl",float(kind.get("round",3.)))
	b.mat.render_priority = 40
	b.node = MeshInstance3D.new()
	var quad := QuadMesh.new()
	b.node.mesh = quad
	b.node.material_override = b.mat
	b.node.layers = 2      # 젖은 바닥에는 비치지 않는다
	b.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.node.extra_cull_margin = 4.
	b.node.visible = false
	add_child(b.node)
	all.append(b)
	return b

# 이 사람에게 내가 얼마나 마음을 기울이고 있는가. reach 안에서 똑바로 보면 1, 그보다 1.4 m 더 멀어지거나 눈을 돌리면 0 으로 흐른다
func watch(who: Node3D,mouth: Vector3,reach: float) -> void: known[who] = [mouth,reach,0.]
func mind(who: Node3D) -> float: return known[who][2] if known.has(who) else 0.

func heed(delta: float) -> void:
	var goals := {}
	var best := .001
	for who: Variant in known.keys():
		if not is_instance_valid(who):
			known.erase(who)
			continue
		var k: Array = known[who]
		var to: Vector3 = who.global_position+k[0]-eye.global_position
		var far := to.length()
		var u := 0.
		if far<k[1]+1.4 and who.is_visible_in_tree():
			u = smoothstep(k[1]+1.4,k[1],far)*smoothstep(.84,.965,to.dot(-eye.global_basis.z)/maxf(far,.01))
		goals[who] = u
		best = maxf(best,u)
	for who: Node3D in goals:
		var u: float = goals[who]*pow(goals[who]/best,2.)      # 나란히 앉은 사람 가운데 바로 보는 쪽
		var k: Array = known[who]
		k[2] = lerpf(k[2],u,1.-exp(-delta*(4.5 if u>k[2] else 2.6)))
		if u==0. and k[2]<.004: k[2] = 0.

func age(b: Bubble,now: float) -> float: return now-b.since

func drop(b: Bubble) -> void:
	all.erase(b)
	b.node.queue_free()

func clear() -> void:
	for b: Bubble in all.duplicate(): drop(b)

func fold_(words: String) -> String:
	if words.length()<=WRAP or "\n" in words: return words
	# 가운데에 가까운 빈칸에서 접되, 한 글자 낱말이나 수를 뒤엣말과 떼어 놓지 않는다
	var best := -1
	var cost := INF
	for i in words.length():
		if words[i]!=" ": continue
		var before: String = words.substr(0,i).get_slice(" ",words.substr(0,i).count(" "))
		var after: String = words.substr(i+1).get_slice(" ",0)
		var c := absf(i-words.length()*.5)
		if after.rstrip(".,?!…").length()<2 and before==before.rstrip(".,?!…"): c += 9.
		if before.rstrip(".,?!…").length()<2 and before==before.rstrip(".,?!…"): c += 5.
		if before in NUMBERS: c += 12.
		if before!=before.rstrip(".,?!…"): c -= 3.
		if c<cost:
			cost = c
			best = i
	return words if best<0 else words.substr(0,best)+"\n"+words.substr(best+1)

# 글자를 점으로 찍는다. 네 단으로 끊어 도트의 맛을 남기고, 초록에 그 글자가 나올 때를 적는다
func write(b: Bubble,kind: Dictionary) -> Image:
	var name_: String = kind.get("font","GowunBatang-Regular")
	var size: int = int(kind.get("size",SIZE))
	if not types.has(name_):
		var made := FontFile.new()
		made.load_dynamic_font("res://assets/fonts/%s.%s"%[name_,"otf" if name_.begins_with("Pretendard") else "ttf"])
		made.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		made.hinting = TextServer.HINTING_NONE
		made.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		made.generate_mipmaps = false
		types[name_] = made
	var type_: FontFile = types[name_]
	var rows := b.words.split("\n")
	var tall := SIZE+5
	var wide := 0
	var spots := []
	var beat: Array = BEAT[b.mood]
	var pace: float = PACE*beat[0]*(1. if b.loud<1.2 else .82)
	var t := .10
	for y in rows.size():
		var x := 0.
		for ch in rows[y]:
			spots.append([ch,x,y,t])
			b.marks.append([t,0.,y])
			x += type_.get_string_size(ch,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x+1.
			b.marks[-1][1] = x
			t += pace*(.5 if ch==" " else 1.)+REST.get(ch,0.)+(beat[1] if ch==" " else 0.)
		wide = maxi(wide,ceili(x)+2)
	b.talk = t
	var out := Image.create(wide,tall*rows.size(),false,Image.FORMAT_RG8)
	var ts := TextServerManager.get_primary_interface()
	var font: RID = type_.get_rids()[0]
	var size_ := Vector2i(size,0)
	var up := type_.get_ascent(size)
	for s: Array in spots:
		var glyph := ts.font_get_glyph_index(font,size,s[0].unicode_at(0),0)
		ts.font_render_glyph(font,size_,glyph)
		var page := ts.font_get_glyph_texture_idx(font,size_,glyph)
		if page<0: continue
		var sheet := ts.font_get_texture_image(font,size_,page)
		var from: Rect2 = ts.font_get_glyph_uv_rect(font,size_,glyph)
		var off: Vector2 = ts.font_get_glyph_offset(font,size_,glyph)
		var g: float = clampf(s[3]/8.,0.,1.)
		for y in int(from.size.y): for x in int(from.size.x):
			var a := sheet.get_pixel(int(from.position.x)+x,int(from.position.y)+y).a
			var to := Vector2i(roundi(s[1]+off.x)+x,roundi((s[2]+.5)*tall-type_.get_height(size)*.5+up+off.y)+y)
			for thick in 2:      # 획을 반 점 굵게
				var q := to+Vector2i(thick,0)
				if a<.05 or q.x<0 or q.y<0 or q.x>=out.get_width() or q.y>=out.get_height(): continue
				var v := minf(a*1.6,1.) if thick==0 else a*.8
				out.set_pixelv(q,Color(maxf(roundf(v*3.)/3.,out.get_pixelv(q).r),g,0))
	return out

# ---- 장마다. now 는 say() 에 준 것과 같은 시계
func tick(delta: float,now: float) -> void:
	if eye: heed(delta)
	if not allowed():      # 누가 말을 띄우든 여기서 거둔다
		for b: Bubble in all.duplicate(): drop(b)
	for b in all:
		b.mind = mind(b.who) if is_instance_valid(b.who) else 0.
		if b.to=="me": b.since += delta*(1.-smoothstep(.10,.45,b.mind))      # 물러난 만큼 말이 느려지다 멎는다
	for b: Bubble in all.duplicate():
		if not is_instance_valid(b.who) or now-b.since>b.stay or now<b.since-.001: drop(b)
	air.tick(self,town,eye,delta,now)
	if not eye or not all: return
	var view := eye.get_viewport().get_visible_rect().size
	var tan_ := tan(deg_to_rad(eye.fov*.5))
	var inv := eye.global_transform.affine_inverse()
	focus = 0.
	for b in all: if b.to=="me": focus = maxf(focus,smoothstep(.2,.7,b.mind))
	var shown: Array[Bubble] = []
	for b in all:
		b.node.visible = false
		change(b,now,delta)
		if on and b.who.is_visible_in_tree() and aim(b,inv,tan_,view): shown.append(b)
		else: b.fresh = true
	part(shown,inv,tan_,view)
	for b in shown:
		follow(b,delta)
		var lim := (bounds(b,view)+Vector2.ONE*MARGIN*.4/b.scale).max(Vector2.ZERO)      # 고개를 홱 돌려도 끝이 잘리지 않게 붙든다
		b.at = (b.spot+b.at).clamp(-lim,lim)-b.spot
		draw(b,now,tan_)

# 이 말의 모습. gap 머리에서 떨어진 만큼, turn 듣는 쪽으로 돌아앉은 각, spike 외침의 뾰족함, soft 가장자리의 일렁임, dash 끊어진 테두리, drop 아래로 숙인 각
func taste(b: Bubble) -> Dictionary:
	var shout := maxf(b.loud-1.,0.)
	var out := {"loud":b.loud,"gap":TAIL+9.*shout-5.*maxf(1.-b.loud,0.),"turn":.10,"spike":4.*shout,"soft":0.,"dash":0.,"drop":0.,"me":0.}
	match b.to:
		"me": out.merge({"turn":.05,"me":1.},true)
		"other": out.turn = .30
		"self": out.merge({"turn":.16,"drop":.16,"gap":out.gap-3.},true)
	match b.mood:
		"hesitate": out.soft = 1.5
		"angry": out.spike += 5.
		"hide": out.merge({"dash":1.,"gap":out.gap-3.},true)
		"glad": out.gap += 4.
	return out

# 지금의 모습을 이 말의 모습으로 조금씩 옮기고, 글자가 나온 만큼 몸통을 키운다
var town: Control      # 등을 낮출 거리. 없으면 소리와 초점만 바뀐다
var air: RefCounted = load("res://pixel/Air.gd").new()      # 말에 따라 달라지는 가게의 공기
var focus := 0.      # 나에게 하는 말이 또렷한 정도. 그동안 다른 말은 물러난다
func change(b: Bubble,now: float,delta: float) -> void:
	var goal := taste(b)
	var k := 1.-exp(-delta*(8. if b.loud>1.2 else 5.))
	for name_: String in goal: b.is_[name_] = lerpf(b.is_[name_],goal[name_],k)
	var t := age(b,now)+.07
	var size_ := Vector2(15.,23.)
	for m: Array in b.marks:
		if m[0]>t: break
		size_ = Vector2(maxf(size_.x,m[1]*.5+17.),10.+(m[2]+1)*(SIZE+5)*.5)
	size_ = size_.min(b.full)
	var n := maxi(1,ceili(delta*120.))
	var h := minf(delta,.25)/n
	for i in n:
		b.swell += ((size_-b.half)*420.-b.swell*33.)*h
		b.half += b.swell*h
	b.half = b.half.max(Vector2(12,14))

func facing(who: Node3D) -> Vector3:
	if who.has_meta("face"): return Vector3.BACK.rotated(Vector3.UP,who.get_meta("face"))      # 몸과 다른 쪽을 보는 얼굴(세계의 각)
	if who.has_meta("heading"):
		return Vector3.BACK.rotated(Vector3.UP,who.get_meta("heading")+(who.get_parent() as Node3D).global_rotation.y)
	return who.global_basis.z.normalized()

func lips(b: Bubble) -> Vector3: return b.who.global_position+b.mouth*b.who.global_basis.get_scale()

# 가고 싶은 자리. 얼굴이 향한 쪽으로 말이 나가므로, 둘레를 돌면 몸통이 한쪽에서 머리 위를 지나 반대쪽으로 넘어간다
func aim(b: Bubble,inv: Transform3D,tan_: float,view: Vector2) -> bool:
	var p := inv*lips(b)
	b.deep = -p.z
	var far := b.deep*tan_/tan(deg_to_rad(33.))      # 당겨 찍는 렌즈에서도 사람 크기에 맞게
	if b.deep<.25 or far>FAR: return false
	b.scale = clampf(pow(2.1/far,.55),.60,1.12)
	var loud: float = b.is_.loud
	b.size = lerpf(.70,.90,loud) if loud<1. else lerpf(.90,1.75,loud-1.)
	b.size = lerpf(b.size,maxf(b.size,lerpf(.80,1.04,minf(loud,1.))),smoothstep(.1,.8,b.mind))*(1.-.18*focus*(1.-b.is_.me))
	b.scale *= b.size
	var dots := LINES*.5/b.scale                      # 화면 반높이가 몇 점인가
	b.spot = Vector2(p.x,p.y)/(b.deep*tan_)*dots
	if absf(b.spot.x)>dots*view.x/view.y*1.25 or absf(b.spot.y)>dots*1.3: return false      # 화면 밖 멀리 있는 사람
	var m := dots/(b.deep*tan_)                       # 1 m 가 몇 점인가
	var way := eye.global_basis.inverse()*facing(b.who)
	var s := clampf(way.x*1.15,-1.,1.)
	if absf(s)>.35: b.lean = signf(s)
	b.goal.x = b.half.x*(.80*s+.30*b.lean*(1.-absf(s)))
	b.goal.y = b.head*m+b.half.y+b.is_.gap
	b.tip = Vector2(.05*clampf(b.goal.x/b.half.x,-1.,1.),b.head+.015)*m      # 꼬리 끝은 정수리 바로 위
	# 나와 말하는 동안 얼굴 옆으로. 자리가 모자란 쪽이면 반대편에 선다
	var by := side_(b)
	if by>0.:
		if crowd(b,-b.lean,m,inv,tan_,view)+.12<crowd(b,b.lean,m,inv,tan_,view): b.lean *= -1.
		b.goal = b.goal.lerp(Vector2(b.lean*(.17*m+b.half.x+8.),-.10*m),by)
		b.tip = b.tip.lerp(Vector2(b.lean*.125*m,.02*m),by)
	return true

# 얼굴 옆 한쪽(1 오른쪽, -1 왼쪽)에 섰을 때 다른 사람을 가리거나 화면을 벗어나는 정도
func crowd(b: Bubble,to: float,m: float,inv: Transform3D,tan_: float,view: Vector2) -> float:
	var box := Rect2(b.spot+Vector2(to*(.17*m+b.full.x+8.),-.10*m)-b.full,b.full*2.)
	var wide := LINES*.5/b.scale*view.x/view.y-MARGIN/b.scale
	var sum := maxf(maxf(box.end.x-wide,-wide-box.position.x),0.)/box.size.x*3.
	for who: Variant in known:
		if not is_instance_valid(who) or who==b.who or not who.is_visible_in_tree(): continue
		var p: Vector3 = inv*(who.global_position+known[who][0])
		if p.z>-.3: continue
		var k := LINES*.5/b.scale/(-p.z*tan_)
		var body := Rect2(Vector2(p.x-.24,p.y-.75)*k,Vector2(.48,1.0)*k)
		sum += box.intersection(body).get_area()/box.get_area()
	return sum

func side_(b: Bubble) -> float: return seat*b.is_.me*smoothstep(.30,.75,b.mind)

func bounds(b: Bubble,view: Vector2) -> Vector2: return Vector2(view.x/view.y,1.)*LINES*.5/b.scale-b.half-Vector2(b.half.y*.3,0)-Vector2.ONE*MARGIN/b.scale

# 가장자리에 걸리면 안으로 밀고, 여럿이면 서로 비켜 세우고, 얼굴은 가리지 않는다. 자리는 모두 화면의 같은 눈금으로 옮겨 견준다
func part(shown: Array[Bubble],inv: Transform3D,tan_: float,view: Vector2) -> void:
	var faces := []
	for b in shown: faces.append([b.spot*b.scale,b.head*LINES*.5/(b.deep*tan_)])
	for w in heads:
		var p := inv*w
		if p.z<-.3: faces.append([Vector2(p.x,p.y)/(-p.z*tan_)*LINES*.5,.25*LINES*.5/(-p.z*tan_)])
	for step in 10:
		for i in shown.size():
			var a := shown[i]
			for j in range(i+1,shown.size()):
				var b := shown[j]
				var pa := (a.spot+a.goal)*a.scale
				var pb := (b.spot+b.goal)*b.scale
				var need := a.half*a.scale+b.half*b.scale+Vector2(20,12)
				var gap := pa-pb
				if absf(gap.x)>=need.x or absf(gap.y)>=need.y: continue
				# 지금 떠 있는 차례를 지킨다. 처음 겹치면 먼저 말한 쪽이 위로 간다
				var live := (a.spot+a.at)*a.scale-(b.spot+b.at)*b.scale if not a.fresh and not b.fresh else Vector2(gap.x,1.)
				var push := Vector2.ZERO
				if need.x-absf(gap.x)<(need.y-absf(gap.y))*.8: push.x = (need.x-absf(gap.x))*signf(gap.x)
				else: push.y = need.y-gap.y if live.y>=0. else -need.y-gap.y
				a.goal += push*.5/a.scale
				b.goal -= push*.5/b.scale
			for f: Array in faces:
				if side_(a)>0. and f==faces[i]: continue
				var c := (a.spot+a.goal)*a.scale
				var r := a.half*a.scale+Vector2(f[1]*.62,f[1]*.72)+Vector2(4,3)
				var gap: Vector2 = c-f[0]-Vector2(0,f[1]*.28)
				if absf(gap.x)>=r.x or absf(gap.y)>=r.y: continue
				# 위로 비킬 자리가 없으면 옆으로 비킨다
				var up := r.y-gap.y
				if a.spot.y+a.goal.y+up/a.scale<=bounds(a,view).y: a.goal.y += up/a.scale
				else: a.goal.x += (r.x*(signf(gap.x) if absf(gap.x)>4. else a.lean)-gap.x)/a.scale
		for a in shown:
			var lim := bounds(a,view)
			a.goal = (a.spot+a.goal).clamp(-lim.max(Vector2.ZERO),lim.max(Vector2.ZERO))-a.spot

# 용수철. 자리는 살짝 지나쳤다 돌아오고, 방향은 느긋하게 따라온다
func follow(b: Bubble,delta: float) -> void:
	var back := eye.global_basis.z
	var to := Vector2(atan2(back.x,back.z),asin(clampf(back.y,-1.,1.)))
	if b.fresh:
		b.fresh = false
		b.at = b.goal
		b.speed = Vector2.ZERO
		b.turn = to
		b.spin = Vector2.ZERO
	var n := maxi(1,ceili(delta*120.))
	var h := minf(delta,.25)/n
	for i in n:
		b.speed += ((b.goal-b.at)*150.-b.speed*17.)*h
		b.at += b.speed*h
		var gap := Vector2(wrapf(to.x-b.turn.x,-PI,PI),to.y-b.turn.y)
		b.spin += (gap*55.-b.spin*10.5)*h
		b.turn += b.spin*h
	b.turn.x = to.x+clampf(wrapf(b.turn.x-to.x,-PI,PI),-LEAN*2.,LEAN*2.)
	b.turn.y = to.y+clampf(b.turn.y-to.y,-LEAN,LEAN)

func draw(b: Bubble,now: float,tan_: float) -> void:
	var t := now-b.since
	var loud: float = b.is_.loud
	var shut := clampf((t-b.stay+SHUT)/SHUT,0.,1.)
	# 꼬리가 먼저 뻗고, 몸통이 옆으로 열린 다음 위아래로 펴진다. 닫힐 때는 접히지 않고 글자와 몸통이 함께 옅어진다
	var grow := Vector2(pop(t/.20),pop((t-.05)/.20))
	b.node.visible = t>0.
	if b.is_.has("on"): grow = Vector2.ONE      # 이어서 변하는 말은 다시 열리지 않는다
	var deep := maxf(b.deep-.12,b.deep*.86)      # 몸통은 사람보다 조금 앞에 뜬다
	var unit := 2.*deep*tan_/LINES*b.scale       # 점 하나의 크기(m)
	# 말하는 사람 쪽으로 조금 돌아앉은 자세에, 늦게 따라온 각과 움직임의 기울기를 더한다
	var back := eye.global_basis.z
	var late := Vector2(wrapf(b.turn.x-atan2(back.x,back.z),-PI,PI),b.turn.y-asin(clampf(back.y,-1.,1.)))
	var rest: float = -clampf(b.at.x/maxf(b.half.x,1.),-1.,1.)*(b.is_.turn+.06*side_(b))
	var roll := clampf(-b.speed.x*.00022,-.07,.07)+maxf(b.loud-1.,0.)*.08*sin(t*46.)*exp(-t*6.)      # 큰 소리는 뜰 때 떨린다
	var turn := Basis(Vector3.UP,late.x+rest)*Basis(Vector3.RIGHT,-late.y+b.is_.drop)*Basis(Vector3.BACK,roll)
	var c := Vector3((b.spot.x+b.at.x)*unit,(b.spot.y+b.at.y)*unit,-deep)
	# 머리끝을 지나는 눈길이 몸통 면과 만나는 곳. 몸통이 어떻게 돌아도 꼬리 끝은 화면에서 머리에 붙어 있다
	var ray := Vector3((b.spot.x+b.tip.x)*unit,(b.spot.y+b.tip.y)*unit,-deep)
	var hit := ray*(c.dot(turn.z)/ray.dot(turn.z))-c
	var tip := Vector2(hit.dot(turn.x),hit.dot(turn.y))/unit
	var over := clampf(b.at.x/b.half.x*2.6,-1.,1.)
	var in_ := lerpf(20.,7.,side_(b))
	var hold := Vector2(clampf(tip.x+over*9.,-b.half.x+in_,b.half.x-in_),clampf(tip.y,-b.half.y+6.,b.half.y-6.))
	tip = hold+(tip-hold).limit_length(TAIL+16.)      # 비켜서 멀어져도 꼬리는 짧게, 머리 쪽을 가리키기만 한다
	var out := tip-hold
	var bend := hold+Vector2(out.x*.30,out.y*.66)-b.speed*.012
	var wall := Vector2(-sin(late.x+rest),sin(late.y))*26.+Vector2(0,-2.2)      # 돌아간 만큼 드러나는 옆면
	wall = wall.round()
	var lo := Vector2(minf(-b.half.x,minf(tip.x,bend.x)),minf(-b.half.y,minf(tip.y,bend.y)))-Vector2(18,16)
	var hi := Vector2(maxf(b.half.x,maxf(tip.x,bend.x)),maxf(b.half.y,maxf(tip.y,bend.y)))+Vector2(18,16)
	var quad: QuadMesh = b.node.mesh
	quad.size = (hi-lo)*unit
	quad.center_offset = Vector3((lo.x+hi.x)*.5,(lo.y+hi.y)*.5,0)*unit
	b.node.global_transform = eye.global_transform*Transform3D(turn,c)
	for k: Array in [["frame",Vector4(lo.x,lo.y,hi.x,hi.y)],["tip",tip],["root",hold],["bend",bend],["side",wall],["grow",grow],["reach",(1. if b.is_.has("on") else clampf(t/.12,.02,1.))],["now",t],["fade",(1.-smoothstep(0.,1.,shut))*pale(b)],["clear",plain(b)],["bold",lerpf(1.2,1.6,loud) if loud<1. else lerpf(1.6,2.6,loud-1.)],["body",b.half],["spike",b.is_.spike*(1.+.25*sin(t*31.)*exp(-t*2.5))],["soft",b.is_.soft],["dash",b.is_.dash],["mouth",lips(b)]]:
		b.mat.set_shader_parameter(k[0],k[1])

# 말풍선의 진하기와, 글자가 읽히는 정도
func pale(b: Bubble) -> float:
	var loud: float = b.is_.loud
	var base := lerpf(.42,.74,loud) if loud<1. else lerpf(.74,1.,minf((loud-1.)*2.,1.))
	base *= smoothstep(1.,.62,b.deep/lerpf(4.6,8.,loud) if loud<1. else 0.)      # 작은 말은 멀어지면 들리지 않는다
	var other := lerpf(base,1. if loud>.5 else base+.2,smoothstep(.08,.6,b.mind))*(1.-.5*focus)
	return lerpf(other,smoothstep(.03,.40,b.mind),b.is_.me)
func plain(b: Bubble) -> float: return 1. if b.mood!="hide" else smoothstep(b.ear+.30,b.ear-.10,b.deep)

func pop(u: float) -> float:      # 조금 넘쳤다가 자리 잡는다
	if u<=0.: return 0.
	if u>=1.6: return 1.
	return 1.-exp(-5.*u)*cos(u*4.2)
