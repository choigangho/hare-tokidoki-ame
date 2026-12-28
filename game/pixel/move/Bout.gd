extends RefCounted
## 합: 나기와 상대가 한 시간표 위에서 주고받는다. 막고, 바로 치고, 상대가 또 덤비면 걷어 내고, 잡아 두었다가 끝낸다.
## 합은 모두 Acts.gd 에 있고 여기는 자세 모음과 돌리는 쪽이다.
## 한 합은 마디 몇 개다. 마디 끝에서 상대가 뒤로 밀려나고(link), 나기는 팔을 내린 채 거기까지 다시 걸어가 때리기를 누르면 다음 마디가 이어진다.
##   link   [상대가 밀려나는 때, 나기가 걷기 시작하는 때, 다음 마디가 시작하는 때, 밀리는 거리]
##   n, f   [초, 다가가는 법, 자세 이름]      나기와 상대의 자세
##   gap    [초, 다가가는 법, 미터]           둘 사이
##   walk   [초, 다가가는 법, 미터]           둘이 함께 나기가 보는 쪽으로 밀려간 거리
##   yaw    [초, 다가가는 법, 도]             나기가 몸을 돌린 정도(0 이면 상대를 본다)
##   touch  [시작, 끝, 누구, 손, 상대 뼈]     그동안 손을 그 뼈에 갖다 댄다
##   track  plays 폴더의 자료 이름            초마다 잰 두 사람의 자리와 자세를 그대로 튼다(n, f, gap, walk, yaw 대신)
##   on     [초, 무엇, …]                    hit 뼈,세기 / guard 뼈 / air / slow 빠르기,길이 / ground / end / toss 앞,위 / worn / prop 차례 / wake / next 장면,때
const Moves := preload("res://pixel/move/Moves.gd")
const Acts := preload("res://pixel/move/Acts.gd")      # 장면째 짠 합
const N := {
	"rest":{},
	"walk":{"hip":[0,.88,.05],"lf":[.12,0,.24],"rf":[-.12,.05,-.22],"rt":[.4,-.2,0]},
	# 막기: 한 팔만 들고 나머지는 늘어뜨린 채
	"out":{"rot":[0,.12,0],"head":[0,-.1,0],"lh":[.36,.13,.3],"le":[1,-.9,.1],"fist":[.8]},
	"in":{"rot":[0,-.4,0],"head":[0,.4,0],"lh":[-.06,.08,.38],"le":[.8,-.9,0],"fist":[.3]},
	"low":{"hip":[0,.84,-.04],"rot":[.12,-.2,0],"head":[-.05,.2,0],"lh":[.16,-.42,.42],"le":[1,-.2,0],"fist":[.3]},
	"grip":{"rot":[0,-.1,0],"lh":[.16,.02,.44],"le":[.8,-.7,0],"fist":[.9]},
	"over":{"rot":[.0,.35,0],"spine":[0,.2,0],"head":[0,-.35,0],"lh":[.26,.34,-.12],"le":[1,.4,-.3],"fist":[.8]},
	"duck":{"hip":[.16,.6,.06],"rot":[.32,-.35,-.2],"spine":[.3,-.1,-.12],"head":[-.45,.4,.15],"lh":[.26,-.42,.16],"rh":[-.28,-.4,.12],"lf":[.3,0,.16],"rf":[-.14,0,-.16]},
	"brace":{"hip":[0,.76,-.1],"rot":[.12,.0,0],"spine":[.1,0,0],"lh":[.14,.06,.32],"rh":[-.14,.02,.3],"le":[1,-.7,0],"re":[-1,-.7,0],"lf":[.14,0,.24],"rf":[-.16,0,-.36],"rt":[.4,-.4,0],"fist":[1.]},
	# 치기
	"load_r":{"hip":[-.02,.84,-.02],"rot":[.02,-.6,0],"spine":[0,-.2,0],"head":[0,.75,0],"rh":[-.32,-.22,-.02],"re":[-.7,-.4,-.7],"lh":[.22,-.3,.2],"fist":[1.]},
	"load_l":{"hip":[.02,.86,0],"rot":[0,.6,0],"spine":[0,.2,0],"head":[0,-.75,0],"lh":[.2,-.05,.02],"le":[1,-.2,-.4],"rh":[-.24,-.4,.1],"fist":[1.]},
	"gut_r":{"hip":[.02,.76,.2],"rot":[.14,.66,0],"spine":[.08,.3,0],"head":[-.1,-.9,0],"rh":[-.42,-.2,.42],"re":[-.7,-.8,-.2],"lh":[.26,-.44,.0],"lf":[.14,0,.3],"rf":[-.13,0,-.3],"rt":[.6,-.2,0],"fist":[1.]},
	"gut_l":{"hip":[-.02,.78,.18],"rot":[.12,-.66,0],"spine":[.08,-.3,0],"head":[-.1,.9,0],"lh":[.42,-.2,.42],"le":[.7,-.8,-.2],"rh":[-.26,-.44,.0],"lf":[.14,0,.28],"rf":[-.13,0,-.26],"rt":[.5,-.2,0],"fist":[1.]},
	"face_r":{"hip":[.02,.86,.14],"rot":[.05,.6,0],"spine":[.05,.3,0],"head":[-.05,-.85,0],"rh":[-.48,.14,.36],"re":[-.5,-1,0],"lh":[.26,-.46,.0],"lf":[.13,0,.24],"rf":[-.12,0,-.22],"rt":[.5,-.1,0],"fist":[1.]},
	"back_l":{"hip":[0,.88,.08],"rot":[0,-.3,0],"spine":[0,-.1,0],"head":[0,.4,0],"lh":[.3,.16,.5],"le":[.8,-.7,-.2],"fist":[1.]},
	"elbow_r":{"hip":[.02,.84,.22],"rot":[.06,1.05,0],"spine":[.05,.35,0],"head":[0,-1.2,0],"rh":[-.02,.06,.16],"re":[-1,.25,.5],"lh":[.24,-.4,.08],"lf":[.13,0,.32],"rf":[-.12,0,-.2],"rt":[.6,-.1,0],"fist":[1.]},
	"elbow_back":{"hip":[0,.82,-.12],"rot":[-.05,-.4,0],"spine":[-.05,-.25,0],"head":[0,.3,0],"rh":[-.2,-.22,-.02],"re":[-.3,.0,-1.],"lh":[.26,-.44,.08],"rf":[-.14,0,-.26],"fist":[1.]},
	"knee_load":{"hip":[0,.86,.02],"rot":[.06,-.25,0],"rf":[-.12,.12,-.3],"rt":[.7,0,0],"lh":[.2,-.05,.42],"rh":[-.2,-.1,.42],"fist":[.8]},
	"knee":{"hip":[.04,.95,.2],"rot":[-.26,.22,.05],"spine":[.1,.1,0],"head":[.1,-.2,0],"rf":[-.06,.66,.14],"rk":[-.1,.7,1],"rt":[.7,0,0],"lh":[.18,-.3,.3],"rh":[-.18,-.34,.28],"fist":[.9]},
	"shin":{"hip":[.06,.87,.0],"rot":[-.1,.35,.12],"head":[.05,-.35,-.1],"rf":[-.06,.44,.78],"rk":[-.4,.4,1],"rt":[-.1,.7,0],"lh":[.28,-.46,.04],"rh":[-.3,-.44,.0]},
	"arm_out":{"hip":[0,.86,.02],"rot":[.02,-.25,0],"spine":[0,-.3,0],"head":[0,-.7,0],"rh":[-.6,.12,-.06],"re":[0,-.8,-.4],"lh":[.22,-.3,.16],"fist":[1.]},
	# 다리를 옆구리에 끼고 선다
	"trap":{"hip":[0,.86,0],"rot":[0,-.25,0],"head":[0,.25,0],"lh":[.22,-.26,.24],"le":[1,-.4,-.5],"lf":[.15,0,.1],"rf":[-.14,0,-.14],"fist":[.9]},
	"shove":{"hip":[.02,.8,.24],"rot":[.08,.5,0],"spine":[.06,.3,0],"head":[-.1,-.7,0],"rh":[-.42,-.0,.42],"re":[-.7,-.8,0],"lh":[.34,-.36,-.06],"lf":[.14,0,.36],"rf":[-.14,0,-.34],"rt":[.6,-.2,0],"fist":[.1]},
	"palm":{"hip":[0,.88,.05],"rot":[0,.25,0],"head":[0,-.25,0],"rh":[-.3,.0,.42],"re":[-.7,-.7,0],"fist":[.05]},
	# 뒤에서 오는 것을 차면서도 앞 손은 그대로
	"both":{"hip":[.05,.86,.16],"rot":[.42,.3,.05],"spine":[-.12,.3,0],"head":[-.35,-.55,0],"rh":[-.4,-.1,.44],"re":[-.7,-.8,-.2],"lh":[.28,-.42,-.04],"lf":[.12,0,.2],"rf":[-.05,1.02,-.82],"rk":[-.4,0,1],"rt":[.7,0,0],"fist":[1.]},
	"both_load":{"hip":[.05,.84,.18],"rot":[.2,.5,.03],"spine":[.04,.3,0],"head":[-.15,-.8,0],"rh":[-.42,-.18,.42],"re":[-.7,-.8,-.2],"lh":[.26,-.44,.0],"lf":[.13,0,.24],"rf":[-.1,.5,.05],"rk":[-.1,.4,1],"fist":[1.]},
	# 돌려차기: 왼쪽으로 돌며, 뒤에 남은 오른다리가 무릎부터 올라와 바깥에서 안으로 크게 휘둘린다. 무릎이 펴지며 발등이 꽂힌다. 뒤꿈치가 먼저 가지 않는다
	"k_wind":{"hip":[.03,.77,.02],"rot":[.1,-.25,0],"spine":[.1,-.3,0],"head":[-.05,.3,0],"lh":[.16,-.3,.24],"le":[1,-.3,-.3],"rh":[-.36,-.36,-.1],"re":[-.7,-.2,-.8],"lf":[.12,0,.1],"rf":[-.2,0,-.16],"rt":[.3,-.3,0],"fist":[.8]},
	"k_turn":{"hip":[.08,.76,.04],"rot":[.16,.3,-.12],"spine":[.12,.5,-.05],"head":[-.05,1.05,0],"lh":[.42,-.24,-.04],"le":[.9,-.2,-.5],"rh":[-.12,-.22,.34],"re":[-1,-.2,.1],"lf":[.07,0,.04],"lt":[0,.5,0],"rf":[-.24,.03,-.3],"rt":[.75,-.3,0],"fist":[.9]},
	"k_cock":{"hip":[.1,.86,.03],"rot":[.05,.25,-.55],"spine":[.08,.3,-.1],"head":[0,.15,.3],"lh":[.3,-.12,.2],"le":[.9,-.5,-.2],"rh":[-.34,-.2,.2],"re":[-1,-.3,-.2],"lf":[.06,0,.02],"lt":[0,.9,0],"rf":[-.46,.86,-.14],"rk":[-.75,.35,.8],"rt":[.7,0,0],"point":[1.],"fist":[.9]},
	"k_instep":{"hip":[.17,.92,.04],"rot":[-.06,.1,-1.12],"spine":[.05,.1,-.12],"head":[0,-1.,.55],"lh":[.2,-.08,.26],"le":[.9,-.6,-.1],"rh":[-.36,-.42,-.2],"re":[-.8,-.1,-.7],"lf":[.05,0,.0],"lt":[0,1.5,0],"rf":[-.78,1.84,.16],"rk":[-.1,.1,1],"rt":[.95,0,0],"point":[1.],"fist":[.9]},
	"k_fold":{"hip":[.1,.87,.03],"rot":[.05,.1,-.6],"spine":[.08,.05,-.1],"head":[0,-.8,.35],"lh":[.26,-.2,.2],"rh":[-.36,-.36,.0],"lf":[.05,0,.02],"lt":[0,1.1,0],"rf":[-.44,.78,.0],"rk":[-.6,.3,.9],"rt":[.7,0,0],"point":[1.],"fist":[.9]},
	"k_land":{"hip":[-.04,.72,.1],"rot":[.14,.1,0],"spine":[.12,.0,0],"head":[-.2,-.55,0],"lh":[.34,-.42,.04],"rh":[-.36,-.4,.12],"lf":[.18,0,-.2],"lt":[.1,.5,0],"rf":[-.26,0,.34],"rt":[0,-.4,0],"lk":[.4,0,1],"rk":[-.4,0,1],"fist":[.8]},
}
const F := {
	"guard":{},
	"wind_r":{"hip":[-.05,.8,-.1],"rot":[-.04,-.95,0],"spine":[0,-.3,0],"head":[0,1.,0],"rh":[-.5,.1,-.16],"lh":[.12,-.02,.42],"re":[-1,.2,-.5]},
	"hook_r":{"hip":[.03,.78,.16],"rot":[.12,.55,0],"spine":[.08,.3,0],"head":[0,-.5,0],"rh":[-.48,.12,.36],"re":[-1,.1,-.2],"lh":[.3,-.3,.0],"lf":[.12,0,.34],"rt":[.7,-.2,0]},
	"wind_l":{"hip":[.05,.8,-.08],"rot":[-.02,.8,0],"spine":[0,.25,0],"head":[0,-.9,0],"lh":[.44,.06,-.1],"le":[1,.1,-.5],"rh":[-.12,-.04,.4]},
	"punch_l":{"hip":[-.03,.78,.16],"rot":[.12,-.6,0],"spine":[.08,-.3,0],"head":[0,.6,0],"lh":[.46,.1,.38],"le":[.6,-1,0],"rh":[-.3,-.24,.05],"lf":[.13,0,.34]},
	"held":{"hip":[0,.78,.12],"rot":[.16,-.3,.08],"spine":[.12,-.15,.1],"head":[-.1,.2,.1],"lh":[.42,.06,.4],"rh":[-.35,-.1,.12],"lf":[.15,0,.3]},
	"held_r":{"hip":[0,.78,.12],"rot":[.16,.35,-.08],"spine":[.12,.15,-.1],"head":[-.1,-.2,-.1],"rh":[-.42,.06,.4],"lh":[.35,-.1,.12],"lf":[.15,0,.3]},
	"boot_w":{"hip":[.05,.88,-.1],"rot":[-.1,-.1,0],"rf":[-.12,.6,.12],"rk":[-.1,.5,1],"lh":[.3,-.1,.3],"rh":[-.34,-.1,.2]},
	"boot":{"hip":[.05,.92,.1],"rot":[-.4,.1,0],"head":[.2,0,0],"rf":[-.08,.9,.95],"rt":[-.5,0,0],"lh":[.42,-.2,-.1],"rh":[-.42,-.2,-.1]},
	"hop":{"hip":[.03,.86,.0],"rot":[-.3,.15,.05],"spine":[.2,0,.05],"head":[.05,.2,-.1],"rf":[-.1,.9,.9],"rt":[-.5,0,0],"lh":[.55,.05,.05],"rh":[-.55,.0,.1],"lf":[.12,.0,.06],"fist":[.2]},
	"high_w":{"hip":[0,.92,-.06],"rot":[-.25,-.2,0],"spine":[-.25,0,0],"head":[.25,.1,0],"lh":[.2,.5,.0],"rh":[-.16,.56,-.06],"le":[1,.4,0],"re":[-1,.4,0]},
	"high":{"hip":[0,.82,.16],"rot":[.22,.1,0],"spine":[.2,.1,0],"head":[-.3,0,0],"lh":[.24,-.05,.3],"rh":[-.12,.3,.44],"re":[-1,.3,0],"lf":[.14,0,.32]},
	"hurt_g":{"hip":[0,.76,-.16],"rot":[.5,0,0],"spine":[.6,0,0],"head":[-.15,0,0],"lh":[.16,-.4,.32],"rh":[-.16,-.4,.32],"lf":[.18,0,.1],"rf":[-.18,0,-.2]},
	"hurt_l":{"hip":[.05,.82,-.12],"rot":[-.14,.55,.12],"spine":[-.15,.4,.15],"head":[-.1,.95,.25],"lh":[.44,-.14,.08],"rh":[-.32,-.1,.3],"rf":[-.18,0,-.3]},
	"hurt_r":{"hip":[-.05,.82,-.12],"rot":[-.14,-.6,-.12],"spine":[-.12,-.45,-.15],"head":[-.1,-1.,-.25],"lh":[.3,-.1,.32],"rh":[-.44,-.14,.08],"rf":[-.18,0,-.3]},
	"hurt_u":{"hip":[0,.88,-.16],"rot":[-.35,0,0],"spine":[-.35,0,0],"head":[-.6,0,0],"lh":[.44,.0,.12],"rh":[-.44,.0,.12],"rf":[-.18,0,-.34]},
	"hurt_k":{"hip":[-.08,.66,.02],"rot":[.3,-.2,-.22],"spine":[.3,0,-.1],"head":[-.3,0,0],"lh":[.3,-.4,.2],"rh":[-.2,-.5,.3],"lf":[.2,0,.18],"rf":[-.24,0,-.34],"rt":[.6,-.3,0]},
	"miss":{"hip":[-.03,.74,.24],"rot":[.4,-1.15,0],"spine":[.3,-.4,0],"head":[-.2,.3,0],"lh":[-.1,-.1,.46],"rh":[-.35,-.2,-.1],"lf":[.14,0,.42]},
	"dizzy":{"hip":[.05,.8,-.06],"rot":[.22,.2,.12],"spine":[.3,0,.1],"head":[.4,.1,.2],"lh":[.28,-.42,.14],"rh":[-.28,-.42,.14]},
	"smash_w":{"hip":[0,.92,-.12],"rot":[-.38,0,0],"spine":[-.35,0,0],"head":[.3,0,0],"lh":[.1,.56,-.08],"rh":[-.1,.56,-.08],"le":[1,.4,0],"re":[-1,.4,0]},
	"smash":{"hip":[0,.6,.3],"rot":[.7,0,0],"spine":[.7,0,0],"head":[-.6,0,0],"lh":[.08,-.32,.46],"rh":[-.08,-.32,.46],"lf":[.2,0,.42],"rf":[-.2,0,-.3]},
	"stare":{"hip":[0,.88,0],"rot":[.05,0,0],"head":[.35,0,0],"lh":[.36,-.36,.12],"rh":[-.36,-.36,.12]},
	"kneel":{"hip":[0,.5,-.04],"rot":[.45,0,0],"spine":[.5,0,0],"head":[.3,0,0],"lh":[.2,-.46,.3],"rh":[-.24,-.5,.24],"lf":[.18,0,.24],"rf":[-.18,.02,-.42],"rt":[1.1,0,0]},
}
## 마무리 차기. 등을 보이고 선 데서 왼쪽(위에서 보아 시계 반대쪽)으로 돌아, 오른발 발등을 바깥에서 안으로 꽂는다. 맞는 때는 INSTEP
const INSTEP := .56
const FINISH := [[0.,"io","rest"],[.2,"out","k_wind"],[.28,"io","k_wind"],[.4,"in","k_turn"],[.48,"","k_cock"],[INSTEP,"","k_instep"],[.74,"","k_instep"],[.86,"io","k_fold"],[1.,"in","k_land"],[1.5,"io","k_land"]]
const SPIN := [[0.,"io",0.],[.2,"out",-4.],[.28,"io",-5.],[.4,"in",82.],[.48,"",178.],[INSTEP,"",239.],[.74,"out",246.],[1.,"io",226.],[1.5,"io",218.]]
static func kick(t_: float,into: PackedFloat32Array) -> float:
	if not made.has("FINISH"): made.FINISH = track(FINISH,N,Moves.REST)
	Moves.sample(made.FINISH,t_,into)
	return deg_to_rad(value(SPIN,t_))

## 허리와 어깨를 덜 비튼다. 손은 비틀림이 준 만큼 돌려서 뻗는 쪽이 그대로다
const TWIST := .55
static func steady(p: Dictionary) -> Dictionary:
	var d := p.duplicate(true); var lost := 0.
	for k: String in ["rot","spine"]:
		if d.has(k): lost += d[k][1]*(1.-TWIST); d[k][1] *= TWIST
	if d.has("head"): d.head[1] *= TWIST+.1
	for k: String in ["lh","rh","le","re"]:
		if d.has(k): var v := Vector3(d[k][0],d[k][1],d[k][2]).rotated(Vector3.UP,lost); d[k] = [v.x,v.y,v.z]
	return d

static func track(keys: Array,poses: Dictionary,base: Dictionary) -> Array:
	var all := []
	for k: Array in keys:
		var d: Dictionary = base.duplicate(); d.merge(poses[k[2]] if k[2].begins_with("k_") else steady(poses[k[2]]),true)
		all.append([k[0],k[1],Moves.still(d)])
	return all

static var made := {}
static var last := 0
var game: Node3D
var n: Node3D
var f: Node3D
var name := ""
var s := {}
var t := 0.
var fired := 0
var piece := 0
var t0 := 0.
var loose := false           # 상대가 떨어져 나간 뒤
var at := Vector3.ZERO        # 시작할 때 나기 자리
var axis := Vector3.FORWARD   # 나기에게서 상대 쪽
var gap0 := 1.
var yaw0 := 0.
var ending := false
var side := Vector3.RIGHT
var left := Vector3.LEFT       # axis 의 왼쪽
var hung: Array[Node3D] = []   # 멈춘 시간 속의 다른 사람들
var waked := false
var walking := {}
var first_sample := true
var tape := {}                 # track 자료
var off0 := Vector3.ZERO

static func said(what: String) -> Dictionary: return Acts.LIST[what]

static func bake(what: String) -> Dictionary:
	if made.has(what): return made[what]
	var s0: Dictionary = said(what); var got := {}
	got.n = track(s0.n,N.merged(Acts.N),Moves.REST); got.f = track(s0.f,F.merged(Acts.F),Moves.GUARD)
	got.on = s0.on.duplicate(); got.on.sort_custom(func(a: Array,b: Array) -> bool: return a[0]<b[0])
	made[what] = got
	return got

## 잰 자료: 칸마다 [가로, 깊이, 방향, 자세 마흔여덟 칸]. 가로는 화면 오른쪽, 깊이는 눈 쪽이 +
static var tracks := {}
static func reel(what: String) -> Dictionary:
	if not tracks.has(what): tracks[what] = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/move/plays/%s.json"%what))
	return tracks[what]
static func frame(rows: Array,x: float) -> PackedFloat32Array:
	var i := clampi(int(x),0,rows.size()-1); var j := mini(i+1,rows.size()-1); var k := clampf(x-i,0.,1.); var out := PackedFloat32Array()
	for c in rows[i].size(): out.append(lerpf(rows[i][c],rows[j][c],k))
	return out

## 자료의 자리를 마을 자리로. 눈은 axis 의 왼쪽에 있고 상대는 화면 왼쪽이다
func place(x: float,z: float) -> Vector3: return at-axis*(x-tape.n[0][0])+left*(z-tape.n[0][1])
func replay(since: float) -> void:
	for w: Node3D in [n,f]:
		if w==f and (ending or loose): continue
		var r := frame(tape["n" if w==n else "f"],t*tape.fps); var to := -axis*sin(r[2])+left*cos(r[2])
		var there := place(r[0],r[1])+(off0*since if w==f else Vector3.ZERO)
		w.position = Vector3(there.x,w.position.y,there.z); w.position.y = w.floor_y(); w.yaw = atan2(to.x,to.z)+(yaw0*since if w==n else 0.)
		w.puppet.pose = r.slice(3)

static func value(keys: Array,x: float) -> float:
	var i := 0
	while i<keys.size()-1 and keys[i+1][0]<=x: i += 1
	if i==keys.size()-1 or x<=keys[0][0]: return keys[i][2]
	return lerpf(keys[i][2],keys[i+1][2],Moves.bend(keys[i+1][1],clampf((x-keys[i][0])/(keys[i+1][0]-keys[i][0]),0.,1.)))

static func choose(f_: Node3D,back: bool,many: int) -> String:
	if f_.duel.size(): return f_.duel.name
	if f_.big: return "heavy"
	last += 1
	if back: return ["throw","blind"][last%2]
	return (["step","crowd","grip","frozen"] if many>1 else ["step","grip","frozen"])[(last-1)%(4 if many>1 else 3)]

func begin(g: Node3D,foe: Node3D,what: String,from := 0.) -> void:
	if foe.duel.size(): what = foe.duel.name; piece = foe.duel.piece; from = said(what).link[piece-1][2]
	game = g; n = g.nagi; f = foe; name = what; s = said(what); t = from; t0 = from; f.duel = {}
	var u := f.position-n.position; u.y = 0.
	axis = u.normalized() if u.length()>.05 else n.ahead()
	gap0 = clampf(u.length(),.7,3.4)-value(s.gap,t)*wide(); at = n.position-axis*value(s.walk,t)
	var lit: float = Acts.LIT.get(what,0.)      # 화면이 바뀌는 순간이라, 노을이 비추는 마을 쪽을 배경으로 두 사람을 돌려 세워도 모른다
	if lit!=0. and from==float(s.get("start",0.)) and n.position.z>54. and not game.staged:
		var to := Vector3(lit,0,0); var there := n.position+to*u.length()
		if game.yard.push(there,.4)[1]==Vector3.ZERO and game.yard.push(n.position-Vector3(0,0,-1)*2.8,.2)[1]==Vector3.ZERO: axis = to; at = n.position-axis*value(s.walk,t); n.yaw = atan2(axis.x,axis.z)+deg_to_rad(value(s.yaw,t))
	yaw0 = angle_difference(atan2(axis.x,axis.z)+deg_to_rad(value(s.yaw,t)),n.yaw)
	side = axis.cross(Vector3.UP); if side.dot(g.cam.position-n.position)<0.: side = -side
	left = Vector3.UP.cross(axis)
	if s.has("track"):
		tape = reel(s.track); var r := frame(tape.n,t*tape.fps); var to := -axis*sin(r[2])+left*cos(r[2]); yaw0 = 0. if game.staged else angle_difference(atan2(to.x,to.z),n.yaw)
		r = frame(tape.f,t*tape.fps); off0 = Vector3.ZERO if game.staged else (f.position-place(r[0],r[1]))*Vector3(1,0,1)
	n.side_on = side
	for w: Node3D in [n,f]:
		w.state = "cine"; w.stop = 0.; w.speed = Vector3.ZERO; w.knock = Vector3.ZERO; w.jolt = 0.
		w.puppet.extra = Vector3.ZERO; w.puppet.lean = Vector3.ZERO; w.puppet.hold(0. if tape.size() and game.staged else .16); w.move = {}; w.title = ""
	n.target = f; n.counter = 0.; f.open = 0.
	if g.turn==f: g.turn = null
	var on: Array = bake(name).on
	while fired<on.size() and on[fired][0]<t: fired += 1
	while piece<s.link.size() and s.link[piece][0]<t: piece += 1
	n.bout = self; n.rival = f
	n.cine = {"run":step}
	if s.has("props") and from<.5: props()
	if s.has("cam") or tape.size(): film()

## 정해 둔 눈 자리로 찍는다. 눈이 벽 속이면 평소 눈 그대로 둔다
func film() -> void:
	if tape.has("camera"):
		# 자세와 같은 시계를 쓴다. 중복 프레임에는 카메라도 함께 멈춘다.
		game.cam.shots.clear()
		game.cam.shot(99.,func(_x: float) -> Array:
			var c := frame(tape.camera,t*tape.fps)
			return [place(c[0],c[2])+Vector3.UP*c[1],place(c[3],c[5])+Vector3.UP*c[4],c[6]])
		return
	if tape.size():
		var eye := place(tape.eye[0],tape.eye[2])+Vector3(0,tape.eye[1],0); var to := place(tape.look[0],tape.look[2])+Vector3(0,tape.look[1],0)
		game.cam.shots.clear(); game.cam.shot(99.,func(_x: float) -> Array: return [eye,to,tape.fov]); return
	for k: Array in s.cam:
		if k[0]>=t and game.yard.push(spot(k,2),.15)[1]!=Vector3.ZERO: return
	game.cam.shots.clear()
	game.cam.shot(99.,func(_x: float) -> Array:
		var i := 0
		while i<s.cam.size()-1 and s.cam[i+1][0]<=t: i += 1
		var a: Array = s.cam[i]; var b: Array = s.cam[mini(i+1,s.cam.size()-1)]
		var x := 0. if b[1]=="cut" or b==a else Moves.bend(b[1],clampf((t-a[0])/(b[0]-a[0]),0.,1.))
		var c: float = game.clock
		var sway := Vector3(sin(c*1.7),sin(c*2.3+1.),sin(c*1.3+2.))*.012
		return [spot(a,2).lerp(spot(b,2),x)+sway,spot(a,5).lerp(spot(b,5),x)+sway*.6,lerpf(a[8],b[8],x),lerpf(a[9],b[9],x) if a.size()>9 and b.size()>9 else 0.])

func spot(k: Array,i: int) -> Vector3: return at+axis*k[i]+Vector3(0,k[i+1],0)+left*k[i+2]

## 멈춘 시간 속의 다른 사람들을 자리에 세운다. 모자라면 앞의 것부터
func props() -> void:
	for p: Array in s.props:
		var best: Node3D = null
		for o: Node3D in game.foes:
			if o!=f and not o.beaten and not o.big and o.state in ["free","act"] and o not in hung: best = o
		if not best: return
		if game.turn==best: game.turn = null
		best.state = "cine"; best.speed = Vector3.ZERO; best.knock = Vector3.ZERO; best.stop = 0.; best.puppet.extra = Vector3.ZERO; best.puppet.hold(0.)
		best.position = at+axis*p[0]+left*p[2]; best.position.y = best.floor_y()+p[1]; best.yaw = atan2(axis.x,axis.z)+deg_to_rad(p[3])
		best.puppet.pose = Moves.track_one(F.merged(Acts.F)[p[4]],Moves.GUARD); hung.append(best)

## 시간이 돌아온다: 맞은 사람은 이제야 날아가고, 떠 있던 사람은 떨어진다
func wake() -> void:
	for i in hung.size():
		var o: Node3D = hung[i]; var p: Array = s.props[i]; o.state = "free"
		if p[5]>=0.: o.take("blow",((o.position-n.position)*Vector3(1,0,1)).normalized(),999.,.0); big_hit(o.heart(),axis)
		elif p[1]>.2: o.fly(o.ahead()*2.5,Vector3(.6,0,0),0.)
	hung = []

## 걷거나 뛰는 동안은 자세 대신 걸음
func pace(w: Node3D,who: String,keys: Array) -> void:
	for k: Array in s.get("feet",[]):
		if k[2]==who and t>=k[0] and t<k[1]:
			if k[3]=="walk": w.puppet.walk(k[4],.12)
			else: w.puppet.use(k[3],.1,k[4])
			walking[who] = true; return
	if walking.get(who,false): walking[who] = false; w.puppet.hold(.12)
	Moves.sample(keys,t,w.puppet.pose)

func hushed() -> bool: return s.get("still",false) and not waked
func wide() -> float: return 1. if f.size<1.1 else 1.12

func step(d: float) -> void:
	if piece<s.link.size() and t>=s.link[piece][0]:
		if not loose: drive()
		if t>=s.link[piece][1]: return leave()
	# 촬영용 새 자료는 첫 화면을 0번으로 둔다. 기존 합의 시계는 유지한다.
	if first_sample and tape.has("camera") and game.staged:
		first_sample = false
	else:
		t += d
	var b := bake(name); var since: float = maxf(0.,1.-smoothstep(0.,.28,t-t0))
	if tape.size(): replay(since)
	else:
		# 자리
		var here := at+axis*value(s.walk,t)
		n.yaw = atan2(axis.x,axis.z)+deg_to_rad(value(s.yaw,t))+yaw0*since
		n.position = Vector3(here.x,n.position.y,here.z); n.position.y = n.floor_y()
		if not ending and not loose:
			var way := axis.rotated(Vector3.UP,deg_to_rad(value(s.round,t))) if s.has("round") else axis
			var there := here+way*(value(s.gap,t)*wide()+gap0*since)
			f.position = Vector3(there.x,f.position.y,there.z); f.position.y = f.floor_y()+(value(s.lift,t) if s.has("lift") else 0.)
			if s.has("flip"): f.puppet.extra = Vector3(deg_to_rad(value(s.flip,t)),0,0)
			f.yaw = lerp_angle(f.yaw,atan2(-way.x,-way.z),1.-exp(-d*14.))
			pace(f,"f",b.f)
			for w: Node3D in [n,f]:                      # 벽에 닿으면 둘이 함께 밀린다
				var p: Array = game.yard.push(w.position,w.wide*w.size)
				if p[1]!=Vector3.ZERO: at += (p[0]-w.position)*Vector3(1,0,1)
		pace(n,"n",b.n)
	for o in hung:
		o.yaw += d*.03
		if o.position.y>o.floor_y()+.2: o.position.y -= d*.05
	hands()
	if s.has("trail") and t>s.trail[0] and t<s.trail[1]:
		game.fx.streak("bout",n.puppet.spot("foot_r"),Color(1.,.62,.2),.17)
		if game.odd(.03): game.fx.ghost(n.puppet)
	while fired<b.on.size() and t>=b.on[fired][0]:
		var e: Array = b.on[fired]; fired += 1; event(e)
		if n.state!="cine" or n.bout!=self: return
	if t>=s.n[-1][0]: leave()

## 손을 상대 몸이나 막는 팔에 실제로 댄다
func hands() -> void:
	for w: Node3D in [n,f]:
		for k: String in ["l","r"]: w.puppet.reach[k][1] = 0.
	if loose or ending: return
	for h: Array in s.touch:
		if t<h[0]-.05 or t>h[1]+.08: continue
		var w := smoothstep(h[0]-.05,h[0]+.03,t)*(1.-smoothstep(h[1],h[1]+.08,t))
		var me: Node3D = n if h[2]=="n" else f; var it: Node3D = f if h[2]=="n" else n
		var to: Vector3 = it.puppet.spot(h[4]); var from: Vector3 = me.puppet.spot("upperarm_"+h[3])
		var skin := .13 if h[4]=="Head" else (.15 if h[4].begins_with("spine") else .05)
		if h[4]=="Head": to.y += .06
		to -= (to-from).normalized()*skin*it.size
		me.puppet.reach[h[3]] = [to,w*.95]

func event(e: Array) -> void:
	if tape.size() and game.plain and e[1]!="next": return      # 원본과 견줄 때는 효과 없이
	match e[1]:
		"air": game.sound("whoosh",f.position,-9.,.9)
		"slow": game.slowly(e[2],e[3])
		"guard":
			var p: Vector3 = n.puppet.spot(e[2]) if e[2]!="calf_r" else f.puppet.spot(e[2]); var big: bool = e.size()>3
			game.fx.flash(p,.8 if not big else 1.5,Color(1.,.93,.8)); game.fx.burst(p,-axis+Vector3(0,.5,0),9 if not big else 24,5.,Color(1.,.9,.7))
			game.freeze(.045 if not big else .1); game.shake(.14 if not big else .5); game.sound("parry" if big else "clack",p,-3. if big else -4.,game.dice.randf_range(.72,.86))
			if big: game.fx.dust(n.position,10,2.,.6); game.sound("hit",p,-1.,.7)
		"hit":
			var k: int = e[3]; var to: Vector3 = ((f.position-n.position)*Vector3(1,0,1)).normalized(); var p: Vector3 = f.puppet.spot(e[2])-to*.16*f.size
			game.fx.flash(p,[.5,.9,1.3,2.1][k]); game.fx.burst(p,to+Vector3(0,.4,0),[4,12,20,40][k],[3.,6.,8.,10.][k])
			game.freeze([.03,.05,.085,.17][k]); game.shake([.06,.16,.3,.75][k])
			game.sound("thud" if k==0 else ("hit_big" if k>1 else "hit"),p,[-8.,-3.,-3.,2.][k],game.dice.randf_range(.94,1.1))
			if k==3: game.over.impact(2.); game.fx.ring(p,2.6,.35,Color(1.,.72,.35),to)
			f.hp = maxf(1.,f.hp-[0.,4.,7.,20.][k]); f.plate.emission_energy_multiplier = 1.2*k
		"land":      # 자료 속 때림: 멈칫은 이미 박자에 들어 있어 소리와 불꽃만
			var p: Vector3 = f.puppet.spot(e[2])-axis*.12; game.fx.flash(p,e[3]); game.fx.burst(p,axis+Vector3(0,.4,0),14,6.); game.sound("hit_big" if e[3]>1. else "hit",p,-3.); f.hp = maxf(1.,f.hp-6.)
		"drop": game.fx.dust(f.position,10,1.4,.6); game.sound("thud",f.position,-4.)
		"ground": game.ground_hit(f.position-axis*.95,1.)
		"end":
			ending = true; f.state = "free"
			var way := axis
			big_hit(f.heart(),way)
			f.take("blow",way,999.,.14)
			if not s.get("quick",false): game.slowly(.25,.4)
		"toss":      # 어깨 너머로 던져진다
			ending = true; f.state = "free"; f.hp = 0.; f.beaten = true
			var flip: Vector3 = f.puppet.extra; f.fly(axis*float(e[2])+Vector3(0,e[3],0),Vector3(5.5,0,0),0.); f.puppet.extra = flip
			game.sound("whoosh",f.position,0.,.7); game.shake(.25)
		"prop":
			if hung.size()>e[2]:
				var o: Node3D = hung[e[2]]; var p: Vector3 = o.heart(); game.fx.flash(p,1.3); game.fx.burst(p,Vector3.UP,18,5.)
				game.freeze(.085); game.shake(.3); game.sound("hit_big",p,-3.); o.puppet.hold(.12); o.puppet.pose = Moves.track_one(F.merged(Acts.F)["soar"].merged({"rot":[-.75,-.35,.25],"head":[-.7,.3,0],"spine":[-.3,0,0]},true),Moves.GUARD)
		"wake": waked = true; wake()
		"next":
			var g := game; var foe := f; leave(); foe.state = "free"
			get_script().new().begin(g,foe,e[2],e[3])
		"worn":
			f.hp = minf(f.hp,f.full*.3); f.state = "free"; f.play("reel",.3); f.open = 6.; n.rival = null

func big_hit(p: Vector3,way: Vector3) -> void:
	game.fx.flash(p,1.9); game.fx.burst(p,way+Vector3(0,.35,0),34,9.); game.fx.ring(p,1.8,.3,Color(1.,.72,.35),way)
	game.freeze(.12); game.shake(.55); game.over.impact(2.); game.sound("hit_big",p,1.,game.dice.randf_range(.9,1.))

## 마디 끝: 상대가 비틀거리며 밀려난다. 나기는 팔을 내리고 그만큼 다시 걸어간다
func drive() -> void:
	loose = true
	var far: float = s.link[piece][3]
	f.state = "free"; f.duel = {"name":name,"piece":piece+1}; f.duel_for = 0.
	if far>0.: f.play("driven",.06); f.slide = axis*far*2.9; game.fx.dust(f.position,8,1.6,.6)
	else: f.puppet.hold(.2)

func leave() -> void:
	for w: Node3D in [n,f]:
		for k: String in ["l","r"]: w.puppet.reach[k][1] = 0.
	wake()
	if (s.has("cam") or tape.size()) and game.cam.shots.size(): game.cam.done()
	if f.state=="cine": f.state = "free"
	n.bout = null; n.state = "free"; n.speed = Vector3.ZERO; n.linger = 1.
	if not loose: n.rival = null
	game.next_turn = maxf(game.next_turn,1.7)
