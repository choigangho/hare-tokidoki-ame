extends Node3D
## 말풍선. 짧은 꼬리는 말하는 사람의 머리에서 나오고, 몸통은 보는 사람 쪽으로 조금 늦게 따라 돈다.
## 가게에 매이지 않는다. 하나를 만들어 눈(카메라)을 맡기고, say() 로 말하게 하고, 장마다 tick() 을 부른다.
##   var speech := load("res://pixel/Speech.gd").new(); 어디든.add_child(speech); speech.eye = 카메라
##   speech.say("자리 있습니다.",사람,{"mouth":Vector3(0,1.2,0)},지금시각)
## 사람은 아무 Node3D 나 된다. heading 메타(라디안)가 있으면 그것을, 없으면 마디의 +z 를 얼굴 쪽으로 본다.
## 켜고 끄기: speech.on. 실행할 때 --no-say 를 붙이면 꺼지고, 홍보 컷(--reel)에서는 --say 를 붙여야 켜진다(allowed()).
const LINES := 440.        # 화면 높이를 몇 점으로 보는가. 클수록 말풍선이 작다
const SIZE := 22           # 글자 크기(점)
const WRAP := 12           # 한 줄에 몇 자까지. 넘으면 빈칸에서 두 줄로 접는다
const PACE := .062         # 글자 하나가 나오는 데 걸리는 시간
const REST := {",":.16,".":.24,"?":.24,"!":.2,"…":.34}      # 부호 뒤의 숨
const OPEN := .30
const SHUT := .22
const MARGIN := 12.        # 화면 가장자리에서 띄우는 폭(점)
const FAR := 15.           # 이보다 멀면 안 뜬다(m)
const TAIL := 15.          # 머리에서 몸통까지(점)
const LEAN := .20          # 몸통이 늦게 따라올 때의 가장 큰 각(라디안)은 이 두 배
class Bubble:
	var words := ""
	var who: Node3D
	var mouth := Vector3(0,1.5,0)      # 사람 기준의 입 높이
	var head := .25                    # 입에서 정수리까지
	var since := 0.                    # 말하기 시작한 시각
	var stay := 2.                     # 다 닫힐 때까지
	var talk := 1.                     # 글자가 다 나올 때까지
	var look := "default"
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
# 사람마다의 색·모양·무늬·글씨. say() 의 "look" 에 이름을 준다. 새 사람은 speech_looks.json 에 한 줄 더한다
var looks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/speech_looks.json"))
var all: Array[Bubble] = []
var heads: Array[Vector3] = []        # 가리지 말아야 할 다른 얼굴(세계). 비워 두면 말하는 사람들끼리만 피한다
static var types := {}

static func allowed() -> bool:
	var args := OS.get_cmdline_user_args()
	return "--no-say" not in args and ("--reel" not in args or "--say" in args)

# ---- 말하기
func say(words: String,who: Node3D,more := {},now := 0.) -> Bubble:
	for b: Bubble in all.duplicate():
		if b.who==who: drop(b)
	var b := Bubble.new()
	b.words = fold_(words)
	b.who = who
	b.since = now
	for k: String in more: b.set(k,more[k])
	var kind: Dictionary = looks.get(b.look,looks.default)
	var art := write(b,kind)
	b.half = Vector2(art.get_size())*.5+Vector2(16,10)
	if not more.has("stay"): b.stay = b.talk+maxf(1.1,words.length()*.045)+SHUT
	b.mat = ShaderMaterial.new()
	b.mat.shader = load("res://pixel/speech.gdshader")
	b.mat.set_shader_parameter("ink",ImageTexture.create_from_image(art))
	b.mat.set_shader_parameter("letters",Vector2(art.get_size()))
	b.mat.set_shader_parameter("body",b.half)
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

func drop(b: Bubble) -> void:
	all.erase(b)
	b.node.queue_free()

func clear() -> void:
	for b: Bubble in all.duplicate(): drop(b)

func fold_(words: String) -> String:
	if words.length()<=WRAP or "\n" in words: return words
	var best := -1
	for i in words.length():
		if words[i]==" " and (best<0 or absf(i-words.length()*.5)<absf(best-words.length()*.5)): best = i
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
	var t := OPEN*.75
	for y in rows.size():
		var x := 0.
		for ch in rows[y]:
			spots.append([ch,x,y,t])
			x += type_.get_string_size(ch,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x+1.
			t += PACE*(.5 if ch==" " else 1.)+REST.get(ch,0.)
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
	for b: Bubble in all.duplicate():
		if not is_instance_valid(b.who) or now-b.since>b.stay or now<b.since-.001: drop(b)
	if not eye or not all: return
	var view := eye.get_viewport().get_visible_rect().size
	var tan_ := tan(deg_to_rad(eye.fov*.5))
	var inv := eye.global_transform.affine_inverse()
	var shown: Array[Bubble] = []
	for b in all:
		b.node.visible = false
		if on and b.who.is_visible_in_tree() and aim(b,inv,tan_,view): shown.append(b)
		else: b.fresh = true
	part(shown,inv,tan_,view)
	for b in shown:
		follow(b,delta)
		var lim := (bounds(b,view)+Vector2.ONE*MARGIN*.5).max(Vector2.ZERO)      # 고개를 홱 돌려도 끝이 잘리지 않게 붙든다
		b.at = (b.spot+b.at).clamp(-lim,lim)-b.spot
		draw(b,now,tan_)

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
	var dots := LINES*.5/b.scale                      # 화면 반높이가 몇 점인가
	b.spot = Vector2(p.x,p.y)/(b.deep*tan_)*dots
	if absf(b.spot.x)>dots*view.x/view.y*1.25 or absf(b.spot.y)>dots*1.3: return false      # 화면 밖 멀리 있는 사람
	var m := dots/(b.deep*tan_)                       # 1 m 가 몇 점인가
	var way := eye.global_basis.inverse()*facing(b.who)
	var s := clampf(way.x*1.15,-1.,1.)
	if absf(s)>.35: b.lean = signf(s)
	b.goal.x = b.half.x*(.80*s+.30*b.lean*(1.-absf(s)))
	b.goal.y = b.head*m+b.half.y+TAIL
	b.tip = Vector2(.05*clampf(b.goal.x/b.half.x,-1.,1.),b.head+.015)*m      # 꼬리 끝은 정수리 바로 위
	return true

func bounds(b: Bubble,view: Vector2) -> Vector2: return Vector2(view.x/view.y,1.)*LINES*.5/b.scale-b.half-Vector2(b.half.y*.3,0)-Vector2.ONE*MARGIN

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
				var need := a.half*a.scale+b.half*b.scale+Vector2(8,8)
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
	var shut := clampf((t-b.stay+SHUT)/SHUT,0.,1.)
	# 꼬리가 먼저 뻗고, 몸통이 옆으로 열린 다음 위아래로 펴진다. 닫힐 때는 글자가 옅어지고 거꾸로 접힌다
	var grow := Vector2(pop(t/.20),pop((t-.05)/.20))*Vector2(1.-smoothstep(.45,1.,shut),1.-smoothstep(.15,.75,shut)*.94)
	b.node.visible = t>0.
	var deep := maxf(b.deep-.12,b.deep*.86)      # 몸통은 사람보다 조금 앞에 뜬다
	var unit := 2.*deep*tan_/LINES*b.scale       # 점 하나의 크기(m)
	# 말하는 사람 쪽으로 조금 돌아앉은 자세에, 늦게 따라온 각과 움직임의 기울기를 더한다
	var back := eye.global_basis.z
	var late := Vector2(wrapf(b.turn.x-atan2(back.x,back.z),-PI,PI),b.turn.y-asin(clampf(back.y,-1.,1.)))
	var rest := -clampf(b.at.x/maxf(b.half.x,1.),-1.,1.)*.13
	var roll := clampf(-b.speed.x*.00022,-.07,.07)
	var turn := Basis(Vector3.UP,late.x+rest)*Basis(Vector3.RIGHT,-late.y)*Basis(Vector3.BACK,roll)
	var c := Vector3((b.spot.x+b.at.x)*unit,(b.spot.y+b.at.y)*unit,-deep)
	# 머리끝을 지나는 눈길이 몸통 면과 만나는 곳. 몸통이 어떻게 돌아도 꼬리 끝은 화면에서 머리에 붙어 있다
	var ray := Vector3((b.spot.x+b.tip.x)*unit,(b.spot.y+b.tip.y)*unit,-deep)
	var hit := ray*(c.dot(turn.z)/ray.dot(turn.z))-c
	var tip := Vector2(hit.dot(turn.x),hit.dot(turn.y))/unit
	var over := clampf(b.at.x/b.half.x*2.6,-1.,1.)
	var hold := Vector2(clampf(tip.x+over*9.,-b.half.x+20.,b.half.x-20.),clampf(tip.y,-b.half.y+6.,b.half.y-6.))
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
	for k: Array in [["frame",Vector4(lo.x,lo.y,hi.x,hi.y)],["tip",tip],["root",hold],["bend",bend],["side",wall],["grow",grow],["reach",clampf(t/.12,.02,1.)*(1.-smoothstep(.7,1.,shut))],["now",t],["hush",1.-smoothstep(0.,.35,shut)],["fade",1.-smoothstep(.8,1.,shut)],["mouth",lips(b)]]:
		b.mat.set_shader_parameter(k[0],k[1])

func pop(u: float) -> float:      # 조금 넘쳤다가 자리 잡는다
	if u<=0.: return 0.
	if u>=1.6: return 1.
	return 1.-exp(-5.*u)*cos(u*4.2)
