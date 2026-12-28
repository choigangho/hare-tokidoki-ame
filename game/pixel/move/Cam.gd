extends Camera3D
## 따라다니는 눈. 싸울 때는 나기와 상대를 함께 담고, 큰 기술에서는 정해 둔 자리로 넘어갔다 돌아온다.
var game: Node3D
var yaw := PI
var pitch := -.16
var away := 4.6
var focus := Vector3.ZERO
var trauma := 0.
var kick := 0.
var shots: Array[Dictionary] = []     # {life, run(t)->[눈, 보는 곳, 각], cut, t}
var back := 0.                        # 장면에서 돌아오는 중
var from := Transform3D()
var from_fov := 60.
var clock := 0.
var tip := 0.
var first := false
var inside := 0.

func shot(life: float,run: Callable,real := false) -> void:
	shots.append({"life":life,"run":run,"t":0.,"real":real})

func done() -> void: shots.clear(); back = .55; from = transform; from_fov = fov

func tick(slow: float,delta: float) -> void:
	clock += delta
	trauma = maxf(0.,trauma-delta*1.9)
	kick = lerpf(kick,0.,1.-exp(-delta*7.))
	if shots.size():
		var s := shots[0]
		var said: Array = s.run.call(clampf(s.t/s.life,0.,1.))
		position = said[0]
		look(said[1],said[3] if said.size()>3 else 0.)
		fov = said[2]
		s.t += delta if s.real else slow
		if s.t>=s.life:
			shots.pop_front()
			if shots.is_empty(): back = .55; from = transform; from_fov = fov
		tremble(); game.yard.clear(position,said[1],true)
		return
	game.yard.clear(position,focus,false)
	if game.first and game.riding:
		var s: Node3D = game.scooter
		var b0: Basis = s.global_basis*Basis(Vector3.BACK,-s.lean*.55)
		var eye0: Vector3 = s.global_transform*s.body.transform*Vector3(0,1.47,-.06)
		var skull: Vector3 = game.nagi.puppet.spot("Head")+b0*Vector3(0,.13,.08)      # 몸이 숙으면 눈도 따라 나간다
		eye0 = eye0.lerp(skull,.9)
		position = eye0
		var to: Vector3 = b0*Vector3(sin(s.steer*.28+s.drift*-.12),-.43,1.)
		basis = Basis.looking_at(to,(b0*Vector3.UP).normalized())
		fov = lerpf(fov,74.+clampf(s.v,0.,24.)*.7+kick,1.-exp(-delta*8.))
		yaw = s.yaw+PI; focus = s.position+Vector3(0,1.1,0)
		tremble()
		return
	var want: Array = game.view(delta)          # [보는 곳, 거리, 각]
	focus = focus.lerp(want[0],1.-exp(-delta*(9. if not game.riding else 16.)))
	away = lerpf(away,want[1],1.-exp(-delta*4.))
	var b := Basis.from_euler(Vector3(pitch,yaw,0))
	var eye := focus+b*Vector3(want[3] if want.size()>3 else 0.,0,away)
	# 벽 뒤로 넘어가지 않게 당긴다
	var free := 1.
	for i in range(1,11):
		var p := focus.lerp(eye,i/10.)
		if game.yard.push(p,.18)[1]!=Vector3.ZERO and focus.distance_to(p)>.4 or p.y<game.yard.ground(p)+.12: free = (i-1)/10.; break
	inside = lerpf(inside,free,1.-exp(-delta*(20. if free<inside else 4.)))
	eye = focus.lerp(eye,maxf(.12,inside))
	eye.y = maxf(eye.y,game.yard.ground(eye)+.15)
	if game.life.inside(game.nagi.position): eye.y = minf(eye.y,2.6)
	position = eye
	look(focus,tip)
	fov = lerpf(fov,want[2]+kick,1.-exp(-delta*9.))
	if back>0.:
		back -= delta
		var w := clampf(back/.55,0.,1.); w = w*w*(3.-2.*w)
		transform = transform.interpolate_with(from,w)
		fov = lerpf(fov,from_fov,w)
	tremble()

func look(at: Vector3,roll := 0.) -> void:
	if position.distance_to(at)>.01: basis = Basis.looking_at(at-position,Vector3.UP)*Basis(Vector3.BACK,roll)

func tremble() -> void:
	var k := trauma*trauma
	h_offset = k*.16*sin(clock*67.); v_offset = k*.14*sin(clock*83.+1.)
	rotate_object_local(Vector3.BACK,k*.045*sin(clock*59.+2.))
