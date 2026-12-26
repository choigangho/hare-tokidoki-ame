class_name HareBodySense extends RefCounted
## 몸이 받은 충격을 눈과 손(패드 진동)으로 옮긴다. 용수철이라 세게 부딪힐수록 크게 밀리고 저절로 돌아온다.
const STIFF := 150.
const DAMP := 17.
const TURN_STIFF := 120.
const TURN_DAMP := 15.
var shift := Vector3.ZERO
var shift_speed := Vector3.ZERO
var turn := Vector3.ZERO
var turn_speed := Vector3.ZERO
var shake := 0.
var clock := 0.
var noise := FastNoiseLite.new()
## 설정에서 줄이거나 끌 수 있다.
var strength := 1.

func _init() -> void:
	noise.frequency = 1.

## push 는 카메라가 밀리는 쪽(카메라 기준 m/s), twist 는 고개가 꺾이는 빠르기(rad/s), rough 는 0~1 떨림.
func hit(push: Vector3,twist: Vector3,rough: float) -> void:
	shift_speed += push
	turn_speed += twist
	shake = minf(1.,shake+rough)
	if rough>.12:
		for pad in Input.get_connected_joypads():
			Input.start_joy_vibration(pad,clampf(rough*.7,0.,1.),clampf(rough,0.,1.),.08+rough*.25)

func tremble(rough: float) -> void:
	shake = maxf(shake,rough)

func tick(dt: float) -> void:
	clock += dt
	var part := dt*.5
	for i in range(2):
		shift_speed += (-shift*STIFF-shift_speed*DAMP)*part
		shift += shift_speed*part
		turn_speed += (-turn*TURN_STIFF-turn_speed*TURN_DAMP)*part
		turn += turn_speed*part
	shift = shift.limit_length(.3)
	turn = turn.limit_length(.7)
	shake = move_toward(shake,0.,dt*(.6+shake*1.6))

func offset() -> Vector3:
	var s := shake*shake*strength
	return shift*strength+Vector3(noise.get_noise_2d(clock*19.,3.),noise.get_noise_2d(clock*21.,40.),0)*s*.07

func angles() -> Vector3:
	var s := shake*shake*strength
	return turn*strength+Vector3(noise.get_noise_2d(clock*17.,80.),noise.get_noise_2d(clock*15.,120.),noise.get_noise_2d(clock*18.,160.))*s*.13
