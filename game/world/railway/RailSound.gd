class_name HareRailSound extends RefCounted
## 재생할 때마다 합성하지 않고 두 건널목과 두 차량이 짧은 순환 음원을 공유한다.
const RATE := 22050

static func loop(bell: bool) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 726
	var clip := AudioStreamWAV.new()
	clip.mix_rate = RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	clip.loop_end = roundi(RATE/2.6) if bell else RATE*2
	var bytes := PackedByteArray()
	bytes.resize(clip.loop_end*2)
	var low := 0.
	var mid := 0.
	for i in range(clip.loop_end):
		var t := float(i)/RATE
		var wave := 0.
		if bell:
			var ring := sin(TAU*764.*t)+.42*sin(TAU*1181.*t)+.23*sin(TAU*1953.*t)
			wave = .45*ring*exp(-8.6*t)
		else:
			# 바퀴 두 쌍이 이음매를 건너는 소리와 낮은 구름 소리
			var noise := rng.randf_range(-1.,1.)
			low += .043*(noise-low)
			mid += .23*(noise-mid)
			var tick := fmod(t,1.)
			var hit := exp(-24.*tick)
			if tick>.165:
				hit += .84*exp(-24.*(tick-.165))
			wave = low*.95+mid*.14+.09*sin(357.*t+.58*sin(11.*t))+.045*sin(715.*t)
			wave += hit*(.28*sin(773.*t)+.37*mid)
		var fade := smoothstep(0.,.002,t)*smoothstep(0.,.009,float(clip.loop_end-i)/RATE)
		bytes.encode_s16(i*2,roundi(30000.*clampf(wave*fade,-1.,1.)))
	clip.data = bytes
	return clip

static func source(parent: Node3D,clip: AudioStreamWAV,at: Vector3) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	parent.add_child(player)
	player.position = at
	player.stream = clip
	# 방에서 막히고 자리에 맞게 울리는 통로(weather/Sound.gd)
	player.bus = &"Weather"
	player.max_distance = 118.
	player.unit_size = 7.
	player.max_db = -10.
	player.volume_db = -16.
	return player
