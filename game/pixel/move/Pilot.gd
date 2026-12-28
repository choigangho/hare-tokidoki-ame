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
	if game.riding and OS.has_environment("PATHLOG") and fmod(game.clock,.5)<delta: print("[몰기] %.1f %s v%.1f d%.0f y%.2f %s %s"%[game.clock,game.scooter.position.snapped(Vector3.ONE*.1),game.scooter.v,game.scooter.drift,game.scooter.yaw,game.scooter.on,words[i]])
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
		if age>(60. if w.begins_with("talk") else 9.): print("[몰기] 9초 넘게 기다림: ",w); age = 0.; i += 1; continue
		if w.is_valid_float(): wait = float(w); next(); return
		if w=="end": print("[몰기] 끝 %.1f초"%game.clock); get_tree().quit(); return
		if w.begins_with("+"): key(w.substr(1),true); next(); continue
		if w.length()>1 and w.begins_with("-"): key(w.substr(1),false); next(); continue
		if w.begins_with("look:"):
			var v := w.substr(5).split_floats(","); turning = {"t":0.,"life":maxf(v[2],.01),"a":Vector2(game.cam.yaw,game.cam.pitch),"b":Vector2(v[0],v[1])}; next(); continue
		if w.begins_with("at:"):        # at:x,y,z,도  그 자리에서 시작한다
			var v := w.substr(3).split_floats(","); var n: Node3D = game.nagi
			n.position = Vector3(v[0],v[1],v[2]); n.yaw = deg_to_rad(v[3]); game.cam.yaw = n.yaw+PI; game.cam.focus = n.position+Vector3(0,1.3,0); next(); continue
		if w.begins_with("foes:"):
			var v := w.substr(5).split_floats(","); game.call_foes(int(v[0]),v[1]>0.); next(); continue
		if w.begins_with("near:"):
			var f: Node3D = game.nagi.pick(20.)
			if f and f.position.distance_to(game.nagi.position)<=float(w.substr(5)): next(); continue
			return
		if w.begins_with("ride:"):        # ride:x,z  그 자리 쪽으로 손잡이를 돌리며 달린다(W 는 따로)
			var v := w.substr(5).split_floats(","); var c: Node3D = game.scooter
			var d := Vector2(v[0]-c.position.x,v[1]-c.position.z)
			var off := angle_difference(c.way,atan2(d.x,d.y))
			steer("A",off>.05); steer("D",off<-.05)
			if d.length()<(v[2] if v.size()>2 else 4.): steer("A",false); steer("D",false); next(); continue
			return
		if w.begins_with("tour:"):        # tour:x,z;x,z;…  모퉁이 앞에서 늦추고 미끄러뜨리며 따라 달린다
			var c: Node3D = game.scooter; var pts := w.substr(5).split(";")
			if leg>=pts.size(): leg = 0; steer("A",false); steer("D",false); steer("Space",false); steer("S",false); next(); continue
			age = 0.
			var here := pts[leg].split_floats(",")
			var d := Vector2(here[0]-c.position.x,here[1]-c.position.z)
			if d.length()<clampf(c.v*.36,2.,6.): leg += 1; continue
			var off := angle_difference(c.yaw if c.drift==0. else lerp_angle(c.way,c.yaw,.45),atan2(d.x,d.y))
			var slide: bool = c.drift!=0. and absf(off)>.12 or absf(off)>.5 and c.v>8.5
			steer("A",off>.04); steer("D",off<-.04); steer("Space",slide)
			var turn := 0.
			if leg+1<pts.size():
				var then := pts[leg+1].split_floats(","); turn = absf(angle_difference(atan2(d.x,d.y),atan2(then[0]-here[0],then[1]-here[1])))
			var fast: bool = c.v>12.5 and (turn>.6 and d.length()<13. or absf(off)>.9)
			steer("W",not fast); steer("S",fast)
			return
		if w=="on":
			if game.riding: next(); continue
			return
		if w=="land":
			if game.scooter.on: next(); continue
			return
		if w=="warn":
			for f: Node3D in game.foes:
				if f.state=="act" and f.move.has("warn") and f.t>f.move.hits[0][0]-.16 and f.fired==0 and f.position.distance_to(game.nagi.position)<2.9: next(); break
			if words[i]==w and age>0.: return
			continue
		if w.begins_with("talk"):        # talk 또는 talk:K  말을 다 읽는 만큼 두었다가 넘긴다(고르는 자리는 K)
			var n: Node3D = game.nagi
			if n.state=="free" and age>.4: next(); continue
			if n.state!="free": age = minf(age,20.)
			read = read+get_process_delta_time() if game.over.full() and game.over.talking() else 0.
			if read>1.15: read = 0.; tap(w.substr(5) if w.length()>5 and game.life.choosing() else "E")
			return
		if w.begins_with("close:"):        # close:거리,옆  앞에 있는 가까운 상대 쪽으로 몰아 그만큼 다가갈 때까지(옆: 그만큼 비켜서 스친다)
			var v := w.substr(6).split_floats(","); var c: Node3D = game.scooter; var best: Node3D = null; var far := 60.
			for f: Node3D in game.foes:
				var to: Vector3 = f.position-c.position
				if not f.beaten and f.state!="fly" and to.dot(c.ahead())>.5 and to.length()<far: far = to.length(); best = f
			if best and far>v[0]:
				var goal: Vector3 = best.position-c.position+c.ahead().cross(Vector3.UP)*(v[1] if v.size()>1 else 0.)
				var off := angle_difference(c.yaw,atan2(goal.x,goal.z)); steer("A",off>.03); steer("D",off<-.03); steer("W",true)
				return
			if not best: print("[몰기] 앞에 상대가 없음")
			steer("A",false); steer("D",false); next(); continue
		if w=="off": steer("W",false); next(); continue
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
		if w.begins_with("scene:"):        # scene:이름,도  그쪽에 선 상대와 그 장면을 처음부터
			var n: Node3D = game.nagi; var said := w.substr(6).split(","); var name := said[0]; var a := deg_to_rad(float(said[1])); var f: Node3D = null
			for o: Node3D in game.foes: if not o.beaten and o.big==(name=="heavy"): f = o; break
			if n.state!="free" or not f: return
			var way := Vector3(sin(a),0,cos(a)); f.state = "free"; f.duel = {}
			f.position = n.position+way*n.Bout.value(n.Bout.said(name).gap,0.); f.yaw = a+PI
			n.yaw = a+deg_to_rad(n.Bout.value(n.Bout.said(name).yaw,0.))
			game.staged = true; n.Bout.new().begin(game,f,name); next(); return
		if w=="plain": game.plain = true; next(); continue
		if w=="old": game.nagi.calm = false; next(); continue
		if w=="win" or w=="calm":
			if extra(w): continue
			return
		key(w,true); up.append([w,.06]); next()
	if i>=words.size(): get_tree().quit()

var steering := {}
var leg := 0
func steer(k: String,want: bool) -> void:
	if steering.get(k,false)!=want: key(k,want); steering[k] = want

func next() -> void: i += 1; age = 0.
## win: 남은 상대를 다 눕힐 때까지 잘하는 사람처럼 싸운다
var beat_at := 0.
var stuck := 0.
var read := 0.
func extra(w: String) -> bool:
	if w=="calm": return extra_calm()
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
## calm: 가드를 내린 사람처럼. 가까운 상대에게 걸어가고, 덤비면 잡아 치우고, 마지막은 마무리로
func extra_calm() -> bool:
	age = 0.
	var n: Node3D = game.nagi
	if not game.fighting: stride(Vector3.ZERO); next(); return true
	if n.bout:
		stride(Vector3.ZERO); beat_at = 0.
		return false
	if n.state=="cine": stride(Vector3.ZERO); return false
	beat_at -= get_process_delta_time(); stuck += get_process_delta_time()
	if stuck>60.: print("[몰기] 오래 걸림 ",game.foes.map(func(f: Node3D) -> String: return "%s %.0f"%[f.state,f.hp])); next(); return true
	if OS.has_environment("PATHLOG") and fmod(game.clock,1.)<.034: print("[몰기] %.0f %s %s %s rival %s %s"%[game.clock,n.position.snapped(Vector3.ONE*.1),n.state,n.title,n.rival.state+str(n.rival.duel)+" %.1f"%n.rival.position.distance_to(n.position) if n.rival else "",beat_at])
	if game.last_one(): stride(Vector3.ZERO); tap("E"); return false
	var best: Node3D = null; var far := 99.
	for f: Node3D in game.foes:
		if f.beaten or f.state in ["lie","fly","out"]: continue
		var d: float = f.position.distance_to(n.position)
		if f.state=="act" and f.move.has("warn") and f.fired==0 and f.t>f.move.hits[0][0]-.13 and d<3. and n.parry<=0. and (f.big or n.speed.length()<.6): stride(Vector3.ZERO); tap("K"); return false
		if d<far and not f.spent(): far = d; best = f
	if n.rival and not n.rival.beaten: best = n.rival; far = best.position.distance_to(n.position)
	if not best: stride(Vector3.ZERO); return false
	if best==n.rival and best.state!="free" and far<1.7: stride(Vector3.ZERO); return false
	if n.counter>0. and n.state=="act" and n.t>.42 or far<1.75 and beat_at<=0. and n.state=="free" and not (best.state=="act" and best.move.has("warn") and best.fired==0): tap("J"); beat_at = .75; return false
	stride(best.position-n.position if far>1.5 else Vector3.ZERO)
	return false
func stride(d: Vector3) -> void:
	for k: String in walking: key(k,false)
	walking = []
	d.y = 0.
	if d.length()<.1: return
	var s := d.normalized().rotated(Vector3.UP,-game.cam.yaw)
	if s.x>.38: walking.append("D")
	if s.x<-.38: walking.append("A")
	if s.z>.38: walking.append("S")
	if s.z<-.38: walking.append("W")
	for k: String in walking: key(k,true)

func tap(k: String) -> void:
	if up.any(func(u: Array) -> bool: return u[0]==k): return
	key(k,true); up.append([k,.05])
