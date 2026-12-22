class_name HareCats extends Node3D
## 마을 고양이들이 있는 자리와 하루. 가까이 가면 쳐다보고, 골목 고양이는 앞장서 걷다가 앉아 기다린다.
const Cat := preload("res://world/animals/Cat.gd")
const Walk := preload("res://player/Walk.gd")
const NEAR := 45.
const Voices := preload("res://world/animals/Voices.gd")
## 다가온 사람에게 야옹 하고 아는 체하는 고양이와 그 목소리
const GREET := {"고등어":0,"검정":1}
var voices: Voices
var walker: Walk
var residents: Array[Dictionary] = []

func build(town_walker: Walk,alley: PackedVector3Array,shop: Node3D) -> void:
	walker = town_walker
	# 첫 골목에서 계단 위까지 앞장서는 고등어
	var path := PackedVector2Array([Vector2(186.4,-69.6),Vector2(186.5,-72.55)])
	for p in alley:
		path.append(Vector2(p.x,p.z))
	settle("고등어",path[0],path[1]-path[0],"sit",["sit","groom","sit","loaf"],1.4,path)
	# 녹나무 쉼터의 삼색이
	settle("삼색",Vector2(245.1,-128.1),Vector2(.5,-1.),"loaf",["loaf","sleep","loaf","sit","groom"],2.)
	# 삼색이 곁에서 늘어지게 자는 귀 접힌 회색
	settle("회색",clear_spot(Vector2(243.7,-127.4),Vector2(245.1,-128.1),.9),Vector2(1.,-.4),"sleep",["sleep","loaf","sleep","sit"],0.)
	# 골목 끝에 자리 잡은 장모 치즈. 고등어가 앞장서 가면 여기서 만난다. 끝에 고른 바닥이 없으면 길을 되짚어 내려온다
	var rest := Vector2.INF
	var back := path.size()-1
	while back>1 and not rest.is_finite():
		rest = clear_spot(path[back],path[back],.9)
		back -= 1
	settle("치즈",rest,path[back]-rest,"loaf",["loaf","groom","loaf","sleep","sit"],1.)
	if shop:
		# 금붕어 수조를 들여다보는 검은 고양이
		var at := shop.to_global(Vector3(1.36,0,1.02))
		var look := -shop.global_basis.z
		settle("검정",Vector2(at.x,at.z),Vector2(look.x,look.z),"sit",["sit","sit","loaf"],3.)

## 바라는 자리 둘레에서 바닥이 고르고 걸리는 것이 없으며, from 에서 끊기지 않고 걸어갈 수 있고
## 다른 고양이와 앞장서는 길에서 떨어진 곳을 찾는다. 없으면 Vector2.INF 를 돌려준다.
func clear_spot(want: Vector2,from: Vector2,apart: float) -> Vector2:
	for ring in 25:
		var turns := maxi(1,ring*6)
		for k in turns:
			var at := want+Vector2.from_angle(TAU*k/turns)*ring*.2
			if level(at) and roomy(at,apart) and reachable(from,at):
				return at
	return Vector2.INF

## 몸이 놓일 만큼 바닥이 고르고 둘레에 걸리는 것이 없는지 본다.
func level(at: Vector2) -> bool:
	var h := walker.height_at(at)
	if not is_finite(h) or walker.near_obstacle(at):
		return false
	for d: Vector2 in [Vector2(.26,0),Vector2(-.26,0),Vector2(0,.26),Vector2(0,-.26)]:
		var side := walker.height_at(at+d)
		if not is_finite(side) or absf(side-h)>=.03 or walker.near_obstacle(at+d):
			return false
	return true

func roomy(at: Vector2,apart: float) -> bool:
	for one in residents:
		var cat: Cat = one.cat
		if Vector2(cat.position.x,cat.position.z).distance_to(at)<apart:
			return false
		var path: PackedVector2Array = one.path
		if path.is_empty():
			continue
		if path[-1].distance_to(at)<apart:
			return false
		for i in range(1,path.size()):
			if Geometry2D.get_closest_point_to_segment(at,path[i-1],path[i]).distance_to(at)<.5:
				return false
	return true

func reachable(from: Vector2,to: Vector2) -> bool:
	var n := maxi(1,ceili(from.distance_to(to)/.1))
	var last := walker.height_at(from)
	for k in range(1,n+1):
		var h := walker.height_at(from.lerp(to,float(k)/n))
		if not is_finite(h) or absf(h-last)>.3:
			return false
		last = h
	return true

func settle(coat: String,at: Vector2,facing: Vector2,start: String,day: Array,seed: float,path := PackedVector2Array()) -> void:
	var h := walker.height_at(at) if at.is_finite() else -INF
	if not is_finite(h):
		push_error("[town] 고양이 자리에 바닥이 없음 "+coat+str(at))
		return
	var cat := Cat.new()
	cat.name = "Cat%d"%residents.size()
	add_child(cat)
	cat.dress(coat,seed)
	cat.position = Vector3(at.x,h,at.y)
	cat.rotation.y = atan2(-facing.x,-facing.y)
	cat.stay(start)
	residents.append({"cat":cat,"day":day,"hour":0,"wait":14.+seed*5.,"path":path,"leg":0,"moving":false,"met":false})

func _process(delta: float) -> void:
	if walker==null:
		return
	for one in residents:
		var cat: Cat = one.cat
		var gap := cat.global_position.distance_to(walker.eye-Vector3.UP*walker.EYE)
		cat.set_awake(gap<NEAR)
		if gap>=NEAR:
			continue
		live(one,gap,delta)
		if voices:
			speak(one,gap,delta)
		cat.watch(walker.eye-Vector3.UP*.12,gap<float(cat.temper.see) and not one.moving,delta)

## 붙임성 있는 둘은 만나면 한 번 야옹 하고, 느긋한 치즈는 곁에 가만히 있으면 골골거린다.
func speak(one: Dictionary,gap: float,delta: float) -> void:
	var cat: Cat = one.cat
	one["mute"] = float(one.get("mute",0.))-delta
	if GREET.has(cat.breed) and one.mute<0. and gap<2.6 and cat.goal!="sleep":
		one.mute = 55.
		voices.say("meow",cat.global_position+Vector3.UP*.25,0.,GREET[cat.breed])
	if cat.breed=="치즈":
		voices.purr(cat,gap<1.7 and cat.goal in ["loaf","sleep","sit"],delta)

func live(one: Dictionary,gap: float,delta: float) -> void:
	var cat: Cat = one.cat
	var path: PackedVector2Array = one.path
	if one.moving:
		stroll(one,gap,delta)
		return
	if not path.is_empty() and one.leg<path.size()-1 and gap<2.6:
		cat.head_for("walk")
		one.moving = true
		one["stop"] = one.leg
		return
	if cat.goal=="sleep" and gap<1.5:
		cat.head_for("loaf")
		one.wait = 12.
	# 다가온 사람을 성격대로 맞는다. 떠나면 하던 대로 돌아간다
	var near: Array = cat.temper.near
	if not near.is_empty() and cat.goal!="sleep":
		if gap<float(near[1]):
			if not one.met:
				one.met = true
				cat.head_for(near[0])
			return
		if one.met and gap>float(near[1])+1.:
			one.met = false
			one.wait = 4.
	one.wait -= delta
	if one.wait<0. and gap>1.5 and not one.met:
		one.hour = (one.hour+1)%one.day.size()
		one.wait = 7. if one.day[one.hour]=="groom" else 22.*float(cat.temper.rest)
		cat.head_for(one.day[one.hour])

## 길을 따라 걷는다. 사람이 4 m 넘게 처지면 멈춰 앉아 돌아본다.
func stroll(one: Dictionary,gap: float,delta: float) -> void:
	var cat: Cat = one.cat
	var path: PackedVector2Array = one.path
	if cat.now!="walk":
		return
	var flat := Vector2(cat.position.x,cat.position.z)
	var next := path[one.leg+1]
	var way := flat.direction_to(next)
	var pace := cat.pace*cat.player.speed_scale
	cat.player.speed_scale = move_toward(cat.player.speed_scale,2.4 if gap<1.6 else 1.35,delta*1.5)
	cat.rotation.y = lerp_angle(cat.rotation.y,atan2(-way.x,-way.y),1.-exp(-5.*delta))
	flat = flat.move_toward(next,pace*delta)
	if flat.distance_to(next)<.05:
		one.leg += 1
	var h := walker.height_at(flat)
	if is_finite(h):
		cat.position.y = lerpf(cat.position.y,h,1.-exp(-11.*delta))
	cat.position.x = flat.x
	cat.position.z = flat.y
	var ahead := walker.height_at(flat+way*.17)
	var behind := walker.height_at(flat-way*.17)
	if is_finite(ahead) and is_finite(behind):
		cat.lean(atan2(ahead-behind,.34),delta)
	if one.leg>=path.size()-1 or gap>4.2:
		one.moving = false
		one.met = false
		one.wait = 20.
		cat.player.speed_scale = cat.temper.tempo
		cat.head_for("sit")
