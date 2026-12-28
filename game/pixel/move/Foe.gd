extends "res://pixel/move/Fighter.gd"
## 얼굴 없는 덩어리 상대. 둘러서서 차례를 기다리다 한 명씩 덤빈다. 큰 것은 몸이 무겁고 흘려야 빈틈이 난다.
var big := false
var wait := 1.
var side := 1.
var glint := false
var gone := 0.
var open := 0.             # 빈틈이 남은 시간(이때 E)
var plate: StandardMaterial3D
var stroll := 0.
var duel := {}              # 나기와 주고받던 합의 다음 마디
var duel_for := 0.
var slide := Vector3.ZERO   # 맞고 밀려나는 빠르기
var stuck := 0.
var along_wall := Vector3.ZERO
static var skins: Array[StandardMaterial3D] = []

## 눈앞을 막는 상대를 성기게 비치게 하는 것. 정해 둔 카메라 자리에서는 끈다.
static func veil(on: bool) -> void:
	for m in skins: m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER if on else BaseMaterial3D.DISTANCE_FADE_DISABLED

func _ready() -> void:
	if big: size = 1.28; hp = 150.; weight = 2.1; wide = .42
	full = hp
	super()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = .7
	var dark := Color("3f4254") if not big else Color("4b3a4e")
	puppet.dress(func(p: Vector3) -> Color:
		if p.y>1.52 and absf(p.x)<.2: return dark.darkened(.25)
		if absf(p.x)>.7 or p.y<.1: return dark.darkened(.45)
		if p.y<.95: return dark.darkened(.35)
		if absf(p.x)<.035 and p.z>0.: return dark.darkened(.5)
		return dark,m)
	skins.append(m); m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER; m.distance_fade_min_distance = 1.2; m.distance_fade_max_distance = 2.9
	# 얼굴 자리에 흰 판 하나. 무엇이 될지는 나중에
	plate = StandardMaterial3D.new(); plate.albedo_color = Color("e8e2d6"); plate.roughness = .5; plate.emission_enabled = true; plate.emission = Color("ffb060"); plate.emission_energy_multiplier = 0.
	skins.append(plate); plate.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER; plate.distance_fade_min_distance = 1.2; plate.distance_fade_max_distance = 2.9
	var mask := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .105; s.height = .25; mask.mesh = s; mask.material_override = plate
	mask.position = Vector3(0,1.69,.075); mask.scale = Vector3(.95,1.,.62); puppet.wear("Head",mask)
	if big:
		var trunk := MeshInstance3D.new(); var c := CapsuleMesh.new(); c.radius = .2; c.height = .6; trunk.mesh = c; trunk.material_override = flat(dark)
		trunk.position = Vector3(0,1.24,0.02); trunk.scale = Vector3(1.12,1,.9); puppet.wear("spine_02",trunk)
		for x: float in [-1.,1.]:
			var ball := MeshInstance3D.new(); var b := SphereMesh.new(); b.radius = .1; b.height = .2; ball.mesh = b; ball.material_override = flat(dark.darkened(.3)); ball.position = Vector3(.8*x,1.44,-.06); puppet.wear("hand_l" if x>0. else "hand_r",ball)

static func flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = .75
	skins.append(m); m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER; m.distance_fade_min_distance = 1.2; m.distance_fade_max_distance = 2.9
	return m

## 지친 덩치는 다른 상대가 남아 있는 동안 물러나 숨을 고른다. 마무리는 맨 끝에
func spent() -> bool: return big and hp<=full*.55 and game.foes.any(func(o: Node3D) -> bool: return o!=self and not o.beaten)

func live(delta: float) -> void:
	open = maxf(0.,open-delta)
	if slide!=Vector3.ZERO:
		position += slide*delta; slide *= exp(-delta*2.9)
		if slide.length()>1.2 and game.odd(.06): game.fx.dust(position,2,.8,.4)
		if slide.length()<.12 or state in ["fly","lie","cine"]: slide = Vector3.ZERO
	plate.emission_energy_multiplier = move_toward(plate.emission_energy_multiplier,0.,delta*9.)
	if beaten and state=="lie":
		gone += delta
		if gone>2.6:
			puppet.scale = Vector3.ONE*size*maxf(.01,1.-(gone-2.6)*2.6)
			if gone>2.95 and visible: game.fx.dust(position+Vector3(0,.2,0),14,1.2,.8,Color("55506a"),1.4); visible = false; state = "out"
		return
	if state=="act" and move.has("warn"):
		if t<move.hits[0][0]-.1 and target: face(target.position,delta,7.)
		if t>=move.hits[0][0]-move.warn-.12 and not glint:
			glint = true
			plate.emission_energy_multiplier = 3.
			game.warn(self)
	if state!="free": return
	var nagi: Node3D = game.nagi
	target = nagi
	var to := nagi.position-position
	var far := Vector2(to.x,to.z).length()
	if not game.fighting or far>16.:
		puppet.use("Idle_Loop",.25); speed.x = 0.; speed.z = 0.; return
	face(nagi.position,delta,8.)
	if duel.size():                       # 버티고 서서 걸어오는 나기를 본다. 다가올수록 주춤주춤 물러선다
		duel_for += delta
		if duel_for>4. or far>6.: duel = {}; wait = .4; if nagi.rival==self: nagi.rival = null
		walk(to.normalized()*(-.5 if far<2.6 and not big else 0.),delta); return
	wait = wait-delta if not spent() else 1.
	if game.turn==self and nagi.rival: game.turn = null; wait = .8        # 하나를 몰아붙이는 동안은 끼어들지 않는다
	if game.turn==self:
		var reach := 2.5 if not big else 3.1
		if far>reach: walk(to.normalized()*(3.6 if far>4. else 2.4),delta)
		elif not nagi.state=="cine":
			glint = false
			play("smash" if big else ["swing","boot"][game.dice.randi()%2],.12)
			game.turn = null
			wait = game.dice.randf_range(1.6,3.)
	else:
		# 둘레를 어슬렁거린다
		stroll -= delta
		if stroll<0.: stroll = game.dice.randf_range(.8,2.2); side = [-1.,0.,1.][game.dice.randi()%3]
		var want := (3.3 if not big else 4.2)+(1.1 if nagi.rival else 0.)+(1.5 if spent() else 0.)
		var v := to.normalized()*clampf(far-want,-.35 if game.nagi.calm else -1.,1.)*1.9+to.normalized().cross(Vector3.UP)*side*1.1
		for f: Node3D in game.foes:
			if f!=self and not f.beaten:
				var d := position-f.position
				if d.length()<1.5 and d.length()>.01: v += d.normalized()*(1.5-d.length())*2.6
		var eye: Vector3 = game.cam.position-nagi.position; eye.y = 0.; eye = eye.normalized()
		var mine: Vector3 = (position-nagi.position).normalized()
		if mine.dot(eye)>.35: v += mine.cross(Vector3.UP)*(-2.6 if mine.cross(Vector3.UP).dot(eye)>0. else 2.6)
		walk(v,delta)

func walk(v: Vector3,delta: float) -> void:
	v.y = 0.
	if stuck>0.:      # 벽에 걸리면 벽을 따라 돈다
		stuck -= delta
		var along := along_wall.cross(Vector3.UP); v = along*signf(along.dot(v)+.01)*maxf(v.length(),2.)
	speed.x = lerpf(speed.x,v.x,1.-exp(-delta*7.)); speed.z = lerpf(speed.z,v.z,1.-exp(-delta*7.))
	var s := Vector2(speed.x,speed.z).length()
	if s<.35: guard(delta)
	elif s>2.6: puppet.use("Jog_Fwd_Loop",.2,s/3.6/size)
	else: puppet.use("Walk_Loop",.2,s/1.35/size*(1. if speed.dot(ahead())>-.2 else -1.))

func guard(_delta: float) -> void:
	if not puppet.keyed: puppet.hold(.2)
	puppet.pose = Moves.still(Moves.GUARD)
	var b := sin(game.clock*3.1+get_instance_id()%7)
	puppet.pose[1] += b*.012; puppet.pose[13] += b*.012; puppet.pose[16] += b*.014

func take(kind: String,way: Vector3,pain: float,hold: float) -> void:
	if game.turn==self: game.turn = null
	if big and hp>pain and kind in ["face_l","face_r","spin_l","launch","juggle"] and open<=0.:   # 버티는 덩치: 움찔만
		hp -= pain; stop = hold*.7; jolt = .6; return
	super(kind,way,pain,hold)

func bumped(n: Vector3) -> void:
	along_wall = n; stuck = .35
	if state=="fly" and Vector2(speed.x,speed.z).length()>5.5:
		game.crashed(self,n,Vector2(speed.x,speed.z).length())
		speed = n*2.2+Vector3(0,1.5,0)
		stop = .09; jolt = 1.

func done() -> void:
	super()
	if title=="rise_up": wait = 1.2
