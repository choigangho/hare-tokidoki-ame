extends Node
## 사람 대신 키를 눌러 준다. plays/이름.txt 를 한 낱말씩 읽는다. 키 입력만 넣으므로 사람이 해도 똑같이 된다.
##   J  한 번 누르기      +W -W  누르고 있기·떼기      .5  기다리기(초)
##   look:yaw,pitch,초   눈 돌리기     near:거리  상대가 그만큼 올 때까지     warn  덤비는 상대의 주먹이 닿기 직전까지
##   open  빈틈이 난 상대가 생길 때까지    free  동작이 끝날 때까지    to:x,z  그 자리까지 걷기    foes:수,덩치  상대 부르기    end
const NAMES := {"Shift":KEY_SHIFT,"Space":KEY_SPACE}
var game: Node3D
var words: PackedStringArray = []
var i := 0
var wait := 0.
var up := []
var turning := {}
var age := 0.
var walking := []

func begin(name: String) -> void:
	var f := FileAccess.open(name if name.begins_with("/") else "res://pixel/move/plays/%s.txt"%name,FileAccess.READ)
	for line in f.get_as_text().split("\n"): words.append_array(line.split("#")[0].split(" ",false))

func key(name: String,on: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = NAMES[name] if NAMES.has(name) else OS.find_keycode_from_string(name)
	e.keycode = e.physical_keycode; e.pressed = on
	Input.parse_input_event(e)

func tick(delta: float) -> void:
	for u: Array in up.duplicate():
		u[1] -= delta
		if u[1]<=0.: key(u[0],false); up.erase(u)
	if turning.size():
		turning.t += delta
		var x := clampf(turning.t/turning.life,0.,1.); x = x*x*(3.-2.*x)
		game.cam.yaw = lerp_angle(turning.a.x,turning.b.x,x); game.cam.pitch = lerpf(turning.a.y,turning.b.y,x); game.calm_cam = .4
		if turning.t>=turning.life: turning = {}
	if wait>0.: wait -= delta; return
	while i<words.size():
		var w := words[i]
		age += delta
		if age>9.: print("[몰기] 9초 넘게 기다림: ",w); age = 0.; i += 1; continue
		if w.is_valid_float(): wait = float(w); next(); return
		if w=="end": print("[몰기] 끝 %.1f초"%game.clock); get_tree().quit(); return
		if w.begins_with("+"): key(w.substr(1),true); next(); continue
		if w.length()>1 and w.begins_with("-"): key(w.substr(1),false); next(); continue
		if w.begins_with("look:"):
			var v := w.substr(5).split_floats(","); turning = {"t":0.,"life":maxf(v[2],.01),"a":Vector2(game.cam.yaw,game.cam.pitch),"b":Vector2(v[0],v[1])}; next(); continue
		if w.begins_with("foes:"):
			var v := w.substr(5).split_floats(","); game.call_foes(int(v[0]),v[1]>0.); next(); continue
		if w.begins_with("near:"):
			var f: Node3D = game.nagi.pick(20.)
			if f and f.position.distance_to(game.nagi.position)<=float(w.substr(5)): next(); continue
			return
		if w=="warn":
			for f: Node3D in game.foes:
				if f.state=="act" and f.move.has("warn") and f.t>f.move.hits[0][0]-.16 and f.fired==0 and f.position.distance_to(game.nagi.position)<2.9: next(); break
			if words[i]==w and age>0.: return
			continue
		if w=="open":
			if game.opened(): next(); continue
			return
		if w=="free":
			if game.nagi.state=="free": next(); continue
			return
		if w.begins_with("to:"):
			var v := w.substr(3).split_floats(",")
			var d := Vector2(v[0]-game.nagi.position.x,v[1]-game.nagi.position.z)
			for k: String in walking: key(k,false)
			walking = []
			if d.length()<.35: next(); continue
			var s := Vector3(d.x,0,d.y).normalized().rotated(Vector3.UP,-game.cam.yaw)
			if s.x>.38: walking.append("D")
			if s.x<-.38: walking.append("A")
			if s.z>.38: walking.append("S")
			if s.z<-.38: walking.append("W")
			for k: String in walking: key(k,true)
			return
		if w=="win":
			if extra(w): continue
			return
		key(w,true); up.append([w,.06]); next()
	if i>=words.size(): get_tree().quit()

func next() -> void: i += 1; age = 0.
## win: 남은 상대를 다 눕힐 때까지 잘하는 사람처럼 싸운다
var beat_at := 0.
var stuck := 0.
func extra(w: String) -> bool:
	if w=="win":
		age = 0.
		if not game.fighting: next(); return true
		beat_at -= get_process_delta_time(); stuck += get_process_delta_time()
		if fmod(stuck,8.)<.034: print("[몰기] 싸우는 중 %.0f "%stuck,game.nagi.state," ",game.nagi.title," ",game.foes.map(func(f: Node3D) -> String: return "%s/%s %.0f %s %.1f"%[f.state,f.beaten,f.hp,f.position.snapped(Vector3.ONE*.1),f.wait]),game.nagi.position," turn ",game.turn," ",game.next_turn)
		if stuck>40.: next(); return true
		var n: Node3D = game.nagi
		for f: Node3D in game.foes:
			if f.state=="act" and f.move.has("warn") and f.fired==0 and f.t>f.move.hits[0][0]-.15 and f.position.distance_to(n.position)<3. and n.parry<=0. and n.state!="cine": tap("K"); return false
		if beat_at>0.: return false
		if game.opened(): tap("E"); beat_at = 1.
		elif n.state!="cine" and n.pick(3.4): tap("J"); beat_at = .2
		return false
	return false
func tap(k: String) -> void:
	if up.any(func(u: Array) -> bool: return u[0]==k): return
	key(k,true); up.append([k,.05])
