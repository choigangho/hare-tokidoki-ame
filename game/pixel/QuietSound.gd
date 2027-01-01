extends Node3D
# 비탈의 저녁 소리(Quiet.gd 가 --quiet 에서만 켠다). 가까이 가면 들리고 멀어지면 사라진다. 음악은 없다.
# 모두 CC0 녹음이다. 출처와, 맞는 녹음이 없어 비워 둔 자리는 sound/QUIET.md.
# 때는 마을의 시계(town.clock)만 따르고 주사위도 그 때로 굴려서, 같은 길을 같은 시각에 걸으면 늘 같은 소리가 난다.
# 소리를 더하려면 BEDS(늘 나는 것), ODD(드문드문), CUES(사람의 동작에 맞춘 것)에 한 줄을 적는다.
# 걸은 길을 소리 파일로 뽑기: tools/pixel/quiet_hear.gd
const A := "res://assets/audio/"
const S := A+"story/"
const W := A+"weather/"
const M := A+"animals/"
const P_ := "res://pixel/sound/"
const SOFT := [W+"drops.ogg",W+"leaves.ogg",W+"canopy.ogg",P_+"bed_wok.ogg"]      # 높은 쪽이 잡음처럼 들리던 것
const MASTER := 0.      # 전체 크기(dB)
const NIGHT := -50.     # 이보다 작으면 틀지 않는다
# 이름: [파일, 자리, 크기(dB), 그 크기로 들리는 거리, 사라지는 거리, 방, 여닫기[도는 초, 나는 초, 처음]]
# 방이 "" 면 바깥이다. 다른 방에서 들으면 먹먹하고 작아진다(open_)
const BEDS := {
	"탕의 물": [S+"basin.ogg",Vector3(-70.3,16.4,-57.),-2.,2.5,21.,"tub",[23.,11.,3.]],
	"탕의 물 둘": [S+"basin.ogg",Vector3(-74.6,16.4,-57.5),-4.,2.5,21.,"tub",[31.,9.,14.]],
	"두부 물통": [A+"sfx/water_loop.wav",Vector3(-65.1,16.2,-67.1),-13.,1.2,9.,"",[]],
	"유부 솥": [P_+"bed_wok.ogg",Vector3(-63.5,16.5,-64.2),-7.,1.6,11.,"",[]],
	"염색집 대통": [W+"spout.ogg",Vector3(-118.,19.7,-72.65),-8.,1.2,14.,"",[]],
	"수조": [A+"sfx/water_loop.wav",Vector3(-27.2,10.4,-56.1),-22.,.8,5.,"",[]],
	"쉼터 수도": [W+"drops.ogg",Vector3(-14.05,13.2,-74.55),8.,1.,6.,"",[]],
	"빈집 물확": [W+"drops.ogg",Vector3(-95.35,19.95,-74.4),6.,1.,5.,"",[]],
	"고양이": [M+"purr.ogg",Vector3(-18.49,13.5,-74.31),-20.,.5,2.4,"",[]],
	"물뿌리개": [W+"canopy.ogg",Vector3(-74.3,18.2,-76.2),-13.,1.2,7.,"",[]],
	"녹나무": [W+"leaves.ogg",Vector3(-17.9,18.5,-75.8),-11.,4.,26.,"",[]],
	"벚나무": [W+"leaves.ogg",Vector3(-12.3,11.5,-57.6),-15.,2.5,12.,"",[]],
	"둑의 벚나무": [W+"leaves.ogg",Vector3(11.9,12.,-60.8),-13.,3.,15.,"",[]],
	"감나무": [W+"leaves.ogg",Vector3(-88.,17.,-69.2),-17.,2.,10.,"",[]],
	"레몬나무": [W+"leaves.ogg",Vector3(-57.7,18.,-73.),-17.,2.,9.,"",[]],
	"레몬 비탈": [W+"leaves.ogg",Vector3(-60.5,20.,-88.),-15.,3.,15.,"",[]],
	"뒷산": [W+"leaves.ogg",Vector3(-88.,30.,-100.),-13.,12.,60.,"",[]],
	"먼 매미": [M+"cicada_2.ogg",Vector3(-95.,32.,-106.),-16.,10.,75.,"",[74.,40.,9.]],
	"먼 매미 둘": [M+"cicada_2.ogg",Vector3(-35.,26.,-108.),-17.,10.,75.,"",[97.,46.,55.]],
	"먼 풀벌레": [P_+"bed_insect.ogg",Vector3(-62.,22.,-98.),-27.,9.,60.,"",[61.,34.,-3.]],
	"라디오": [P_+"bed_static.ogg",Vector3(-98.3,19.6,-69.4),-21.,.9,7.,"",[29.,9.,4.]],      # 고치는 중이라 잡혔다 끊겼다 한다
	# 시장에서 비탈까지(QuietDown, QuietUnder, QuietCycle, QuietSpring)
	"시장 웅성거림": [P_+"bed_nara_1.ogg",Vector3(-12.,2.5,1.5),-15.,5.,26.,"",[]],
	"스쿠터의 고양이": [M+"purr.ogg",Vector3(-14.35,1.1,-3.6),-15.,.7,3.2,"",[]],
	"라멘 솥": [P_+"bed_boil.ogg",Vector3(-13.7,1.5,-13.9),-12.,1.4,11.,"",[]],
	"샘물": [S+"basin.ogg",Vector3(-64.95,3.1,-33.3),-12.,1.2,11.,"",[]],
	"샘물 통": [A+"sfx/water_loop.wav",Vector3(-64.95,3.0,-33.1),-17.,1.,6.,"",[]],
	"골목 새": [A+"town10/beds/birds.ogg",Vector3(-49.,20.,-80.),-19.,4.,30.,"",[83.,17.,20.]],
}
# [파일 앞이름, 벌의 수, 자리들, 몇 초마다, 크기, 그 크기로 들리는 거리, 사라지는 거리, 방, 높낮이]
const ODD := [
	[P_+"bowl_",5,[Vector3(-12.8,1.4,-14.3),Vector3(-13.6,1.4,-14.2)],7.,-15.,1.4,10.,"",1.],      # 라멘 그릇
	[S+"drip_",8,[Vector3(-74.6,16.5,-56.),Vector3(-70.5,16.5,-58.5),Vector3(-76.,16.5,-58.5)],3.1,-1.,2.5,18.,"tub",1.],
	[S+"wood_knock_",7,[Vector3(-70.3,16.1,-57.),Vector3(-75.6,16.1,-58.)],17.,0.,2.5,20.,"tub",.82],      # 나무 통을 내려놓는 소리
	[S+"wade_",8,[Vector3(-74.6,16.6,-55.)],11.,-1.,2.5,18.,"tub",.9],
	[S+"cloth_",12,[Vector3(-118.5,23.,-69.),Vector3(-120.5,23.5,-71.),Vector3(-122.,24.,-69.5)],4.3,-1.,3.,15.,"",.72],      # 장대에 넌 긴 천
	[S+"cloth_soft_",8,[Vector3(-72.3,17.5,-68.5),Vector3(-63.6,17.6,-67.9)],9.,-9.,1.2,7.,"",.85],      # 포렴
	[S+"laugh_",4,[Vector3(-52.1,17.9,-83.8)],47.,-7.,2.,17.,"",1.06],
	[M+"swallow_",8,[Vector3(-72.,23.,-71.),Vector3(-90.,26.,-71.),Vector3(-56.,22.,-66.),Vector3(-106.,27.,-70.),Vector3(-20.,17.,-62.),Vector3(-16.,12.,-44.),Vector3(-48.,9.,-34.)],11.,-15.,4.,28.,"",1.],
	[M+"pigeon_",4,[Vector3(-61.,23.,-77.),Vector3(-100.,26.,-77.),Vector3(-24.,20.,-70.)],41.,-14.,4.,26.,"",.97],
	[M+"gull_",8,[Vector3(-70.,24.,-20.),Vector3(-30.,18.,-15.),Vector3(-110.,30.,-20.)],53.,-15.,18.,90.,"",.98],
	[S+"drip_",8,[Vector3(-22.1,9.9,-51.7),Vector3(-26.9,10.25,-46.9)],19.,-15.,.9,5.,"",1.15],      # 금붕어가 물그릇의 물을 건드린다
]
# 처마와 가지의 풍경. 바람이 셀 때만 운다: [자리, 크기]
const BELLS := [[Vector3(-75.85,20.4,-76.6),-13.],[Vector3(-28.,11.7,-46.9),-13.],[Vector3(-19.45,15.9,-74.75),-12.]]
# 건널목의 종과 지나가는 전철. Train.gd 의 전철은 108초마다 40초에 x -37 을 지나니 건널목에는 35초쯤 온다. 녹음은 12초에 가장 크다
const PASS := 24.7
# 사람의 동작 그림(clip)이 그만큼 지났을 때: [동작, 파일 앞이름, 벌의 수, 때들, 크기, 가까운 거리, 사라지는 거리, 방]
const CUES := [
	["br_sweeper_sweep",S+"cloth_soft_",8,[.20,.70],-9.,1.5,9.,""],
	["fam_mom_hang",S+"cloth_",12,[.37,.415,.46],-6.,1.6,11.,""],
	["wb_elder_plane",P_+"plane_",5,[.033,.240,.446],-11.,1.8,15.,""],
	["ba_stoker_feed",S+"wood_knock_",7,[.58],-3.,1.8,13.,""],
	["tf_wife_scoop",S+"wade_",8,[.12,.90],-7.,1.2,8.,""],
	["dy_dyer_lift",S+"wade_",8,[.16,.44,.63],-4.,1.5,11.,""],
	["wp_maker_wheel",P_+"page_",4,[.80,.95],-5.,1.2,7.,"print"],
	["mn_kid_book",P_+"page_",4,[.50],-8.,1.,5.,"clinic"],
]
# 그림 이름의 앞이 이것이면 그 바닥이다. 여기 없는 것(젖은 자국, 잎, 물건)은 밑의 바닥을 따른다
const GROUND := {"mw_road":1,"gk_road":1,"gk_line":1,"gk_paint":1,"gk_hop":1,"gk_doodle":1,
	"hu_conc":2,"vg_conc":2,"mw_cope":2,"ot_granite":2,"kh_stone":2,"ba_floor":2,"wp_tile":2,
	"dy_earth":3,"dy_clay":3,"gd_path":3,"wv_soil":3,"ot_soil":3,"mw_yard":3,
	"of_plank":4,"of_step":4,"wb_pine":4,"wb_floor":4,"wr_deck":4,"mn_floor":4,"cf_beam":4,
	"ub_pave":2,"dn_mosaic":2,"br_deck":2,"br_stone":2,"br_tread":2,"br_rise":2,"br_walk":1,"br_plank":4,"br_slat":4,"br_step":2,"br_cobble":2,"sp_floor":2,"dg_doma":2,
	"kg_gravel":5,"gk_turf":6,"pz_grate":7}
# 바닥: [이름, 파일 앞이름, 쓰는 벌, 크기, 높낮이]. 뚝 튀는 소리가 섞인 벌은 뺐다
const STEPS := [[],
	["아스팔트",S+"step_concrete_",[0,3,4,6,7,8,9],-12.,1.],
	["돌",A+"town10/steps/tile_",[0,2,3,4,6,7,8,9,10,11,12,13],-20.,.96],
	["흙",S+"step_dirt_",[0,1,2,3,4,5,6,7,8,9],-10.,.97],
	["마루",S+"step_wood_",[0,1,2,3,4,6,7,8,9],-7.,1.],
	["자갈",A+"town10/steps/gravel_",[0,1,2,3,4,5,7,8,9],-20.,1.],
	["풀",A+"town10/steps/grass_",[2,7,14,17,24,29,31,32],-20.,.95],
	["쇠살",S+"step_metal_",[0,1,2,3,5,6,7,8,9],-15.,1.]]
const Walk := preload("res://pixel/QuietWalk.gd")
const Clinic := preload("res://pixel/QuietClinic.gd")
const Print := preload("res://pixel/QuietPrint.gd")
const White := preload("res://pixel/QuietWhite.gd")
const Koshi := preload("res://pixel/QuietKoshi.gd")
var town: Control
var midway: GDScript = load("res://pixel/Midway1.gd")
var shelf := {}
var beds: Array = []      # [이름, 줄, 트인 소리, 먹먹한 소리]
var floors := PackedByteArray()
var folk := {}            # 동작 이름 → 그 사람
var ear := Vector3.INF
var here := ""            # 내가 있는 방
var then := -1.
var walked := .3
var steps := 0
var foot := 0             # 마지막에 디딘 바닥
var notes: Array = []     # 뽑을 때 무엇이 났는지 적는다: [때, 이름, 거리, dB]
var noting := false
var late: Array = []      # [때, 줄]: 조금 늦게 디디는 발

static func wanted() -> bool:
	var args := OS.get_cmdline_user_args()
	if "--mute" in args or "--shots" in args or "--quiet-film" in args: return false
	for a in args:
		if a.begins_with("--hear="): return true
	return DisplayServer.get_name()!="headless"

func build(quiet: RefCounted) -> void:
	town = quiet.town
	name = "quiet_sound"
	process_priority = 5
	town.street.add_child(self)
	town.world.audio_listener_enable_3d = true
	for title: String in ["Slope","SlopeFar","SlopeRoom","SlopeSoft","SlopeStep"]:
		if AudioServer.get_bus_index(title)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,title)
			if title!="Slope": AudioServer.set_bus_send(AudioServer.bus_count-1,"Slope")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Slope"),MASTER)
	var low := AudioEffectLowPassFilter.new()      # 벽 너머
	low.cutoff_hz = 850.
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SlopeFar"),low)
	for k: Array in [["SlopeSoft",2600.],["SlopeStep",1900.],["SlopeRoom",1900.]]:      # 잎과 솥의 쉭쉭거림, 발소리의 딱딱한 끝을 눅인다
		var calm := AudioEffectLowPassFilter.new()
		calm.cutoff_hz = k[1]
		calm.resonance = .35
		AudioServer.add_bus_effect(AudioServer.get_bus_index(k[0]),calm)
	var room := AudioEffectReverb.new()            # 방 안의 내 발소리
	room.room_size = .25
	room.damping = .8
	room.wet = .09
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SlopeRoom"),room)
	for k: String in BEDS: bed(k,BEDS[k])
	bed("도랑",[W+"spout.ogg",Vector3.ZERO,-15.,1.,7.,"",[]])
	bed("골목 물길",[W+"spout.ogg",Vector3.ZERO,-14.,1.,9.,"",[]])
	bed("바다",[S+"bed_sea.ogg",Vector3.ZERO,-19.,1.,1.,"",[]])
	bed("바람",[W+"leaves.ogg",Vector3.ZERO,-31.,1.,1.,"",[]])
	if quiet.life:
		for n: Node3D in quiet.life.stay: folk[n.get_meta("clip")] = n
	lay(quiet)

func stock(path: String) -> AudioStream:
	if path in shelf: return shelf[path]
	var file := ProjectSettings.globalize_path(path)
	var s: AudioStream
	if FileAccess.file_exists(file): s = AudioStreamWAV.load_from_file(file) if path.ends_with(".wav") else AudioStreamOggVorbis.load_from_file(file)
	if not s: push_warning("소리 없음: "+path)
	shelf[path] = s
	return s

func bed(title: String,k: Array) -> void:
	var from := stock(k[0])
	if not from: return
	var s: AudioStream = from.duplicate()
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length()*s.mix_rate)
	else: s.loop = true
	var two := []
	for bus: String in ["Slope","SlopeFar"]:
		var p := speaker("SlopeSoft" if bus=="Slope" and k[0] in SOFT else bus)
		p.stream = s
		two.append(p)
	beds.append([title,k,two[0],two[1]])

# 크기는 내가 정하고, 어느 쪽에서 나는지만 엔진에 맡긴다
func speaker(bus: String) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	p.attenuation_filter_cutoff_hz = 20500.
	p.max_db = 6.
	p.panning_strength = .8
	p.bus = bus
	p.volume_db = -80.
	add_child(p)
	return p

# 거리에 따른 크기(곱). near 까지는 그대로, far 에서 0
static func fade(d: float,near: float,far: float) -> float:
	var s := clampf(1.-(d-near)/maxf(far-near,.01),0.,1.)
	return pow(near/maxf(d,near),.7)*s*s*(3.-2.*s)

# 저 방의 소리가 벽에 막히지 않고 오는 몫
func open_(room: String) -> float:
	if room==here: return 1.
	if room=="tub": return .5 if here=="bath" else .22      # 탈의실 커튼 너머, 바깥
	if here!="" and room!="": return .05
	return .35

func room_of(p: Vector3) -> String:
	if p.x>-76.8 and p.x<-67.8 and p.z>-67.9 and p.z<-54.: return "bath"
	var c: Vector3 = Vector3(p.x,0.,p.z)-Vector3(Clinic.NZ.x,0.,Clinic.NZ.z)
	var u := c.dot(Clinic.NR)
	var d := c.dot(Clinic.ND)
	if u>Clinic.PART and u<Clinic.WIDE_ and d>0. and d<Clinic.MID and u-d<Clinic.WIDE_-Clinic.CUT: return "clinic"
	var q := Print.local(p.x,p.z)
	if q.x>.1 and q.x<Print.LONG_P and q.y>.1 and q.y<Print.DEEP_P: return "print"
	return ""

func _process(_delta: float) -> void: tick(town.clock)      # 거리가 나를 옮긴 다음에 듣는다(process_priority)

func luck(a: int,b: int) -> float: return (hash(Vector2i(a,b))%100003)/100003.

# 바람: 잎과 천이 함께 커졌다 잦아든다
static func wind(now: float) -> float: return clampf(.52+.30*sin(now*.23+1.)+.20*sin(now*.097+2.3)+.14*sin(now*.61),.08,1.1)

func tick(now: float) -> void:
	if not is_inside_tree(): return
	var was := ear
	ear = town.eye.global_position
	here = room_of(ear)
	var fresh := then>=0. and now>then and now-then<1.
	for b: Array in beds: hold(b,now)
	if fresh:
		for i in ODD.size(): odd(i,now)
		for i in CUES.size(): cue(i,now)
		passers(now)
		bells(now)
		if fposmod(now-PASS,108.)<now-then: once(P_+"pass_0.ogg",Vector3(-82.,2.,-13.),-9.,16.,120.,"",1.)
		for k: Array in late.duplicate():
			if now<k[0]: continue
			late.erase(k)
			k[1].play()
		if was!=Vector3.INF and (not (town.in_street(ear) or town.host) or noting and not town.host): tread(was,now-then)
	then = now

func spot(title: String,k: Array) -> Vector3:
	match title:
		"도랑":      # 길의 산 쪽을 따라 흐른다. 내게서 가장 가까운 데서 들린다
			var x := clampf(ear.x,-112.,midway.E-.5)
			return Vector3(x,midway.road(x)-.17,midway.hill(x)+.15)
		"골목 물길":
			var z := clampf(ear.z,-60.,-34.)
			return Vector3(Koshi.rim_(z)+.2,Koshi.path_y(z)-.2,z)
		"바다": return ear+Vector3(0.,-4.,30.)      # 남쪽
		"바람": return ear+Vector3(0.,8.,-3.)
	return k[1]

func hold(b: Array,now: float) -> void:
	var k: Array = b[1]
	var at := spot(b[0],k)
	var g := db_to_linear(k[2])
	if b[0]=="바다": g *= db_to_linear(clampf(remap(ear.z,-85.,-30.,-7.,6.),-9.,7.))      # 아래로 내려갈수록 가깝다
	elif b[0]!="바람": g *= fade(ear.distance_to(at),k[3],k[4])
	if k[0]==W+"leaves.ogg": g *= wind(now-at.x*.05)
	if b[0]=="물뿌리개":      # 물이 나오는 동안만
		var t := phase("fam_dad_pour",now)
		g *= 1. if t>=0. and (t<.43 or t>.61 and t<.96) else 0.
	if k[6]:
		var t := fposmod(now-k[6][2],k[6][0])
		g *= smoothstep(0.,2.2,t)*(1.-smoothstep(k[6][1]-2.5,k[6][1],t))
	var o := open_(k[5])
	put(b[2],at,g*o,now)
	put(b[3],at,g*(1.-o)*.55,now)

func put(p: AudioStreamPlayer3D,at: Vector3,g: float,now: float) -> void:
	p.position = at
	var db := linear_to_db(maxf(g,.00001))
	if db<NIGHT:
		if p.playing:
			if p.volume_db>NIGHT: p.volume_db = maxf(NIGHT-1.,p.volume_db-3.)      # 뚝 끊기지 않게
			else: p.stop()
		return
	if not p.playing:
		p.volume_db = NIGHT
		p.play(fposmod(now+absf(at.x)*1.7,p.stream.get_length()))
	p.volume_db = clampf(db,p.volume_db-2.5,p.volume_db+2.5)

func odd(i: int,now: float) -> void:
	var k: Array = ODD[i]
	var n := floori(now/k[3])
	for j: int in [n-1,n]:
		var t: float = (j+luck(j,i*7+1)*.95)*k[3]
		if t>then and t<=now:
			var many: Array = k[2]
			var g: float = k[4]+luck(j,i*7+4)*4.-2.
			if "cloth" in k[0]: g += linear_to_db(wind(now))*1.2
			once("%s%d.ogg"%[k[0],int(luck(j,i*7+2)*k[1])],many[int(luck(j,i*7+3)*many.size())],g,k[5],k[6],k[7],k[8]*(.96+.08*luck(j,i*7+5)))

func phase(clip: String,now: float) -> float:
	if not clip in folk: return -1.
	var c: Array = town.people.clips[clip]
	return fposmod(now*c[2]/c[0]+folk[clip].get_meta("start"),1.)

func cue(i: int,now: float) -> void:
	var k: Array = CUES[i]
	var a := phase(k[0],then)
	var b := phase(k[0],now)
	if a<0.: return
	for w: float in k[3]:
		if fposmod(w-a,1.)<=fposmod(b-a,1.) and w!=a:
			var j := int(now*10.)
			once("%s%d.ogg"%[k[1],int(luck(j,i+90)*k[2])],folk[k[0]].global_position+Vector3.UP*.9,k[4]+luck(j,i+91)*3.-1.5,k[5],k[6],k[7],.96+.08*luck(j,i+92))

func bells(now: float) -> void:
	for i in BELLS.size():
		var n := floori(now/3.7)
		var t := (n+luck(n,i*11+60)*.9)*3.7
		if t>then and t<=now and wind(now-i*2.)>.62+.25*luck(n,i*11+61): once(P_+"furin_0.ogg",BELLS[i][0],BELLS[i][1]-5.*luck(n,i*11+62),1.6,13.,"",[1.,.93,1.07][i]*(.995+.01*luck(n,i*11+63)))

# 지나가는 사람의 발소리
func passers(now: float) -> void:
	if not town.quiet.life: return
	for i: int in town.quiet.life.souls.size():
		var s: Array = town.quiet.life.souls[i]
		var k := now*absf(s[3])/.62+i*.37      # 나란히 걸어도 발이 겹치지 않게
		if floorf(k)>floorf(then*absf(s[3])/.62+i*.37): once("%s%d.ogg"%[S+"step_concrete_",STEPS[1][2][int(luck(int(k),i+50)*7)]],s[0].global_position+Vector3.UP*.1,-19.,1.5,9.,"",1.03)

func once(path: String,at: Vector3,db: float,near: float,far: float,room: String,pitch: float) -> void:
	var o := open_(room)
	var d := ear.distance_to(at)
	var loud := db+linear_to_db(maxf(fade(d,near,far)*(o if o>.5 else .55),.00001))
	if loud<NIGHT: return
	var s := stock(path)
	if not s: return
	var p := speaker("Slope" if o>.5 or room=="" and here=="" else "SlopeFar")
	p.stream = s
	p.position = at
	p.volume_db = loud
	p.pitch_scale = pitch
	p.finished.connect(p.queue_free)
	p.play()
	if noting: notes.append([town.clock,path.get_file(),d,loud])

# --- 내 발소리 --------------------------------------------------------------
# 켤 때 한 번, 발밑에 깔린 그림이 무엇인지로 바닥의 갈래를 적어 둔다
func lay(quiet: RefCounted) -> void:
	var walk: RefCounted = quiet.walk
	if not walk or not quiet.life: return
	floors.resize(walk.wide*walk.tall)
	var top := PackedFloat32Array()
	top.resize(floors.size())
	top.fill(-INF)
	var all: Array = quiet.life.node.find_children("*","MeshInstance3D",true,false)
	for part: Node in town.street.find_children("midway1","Node3D",true,false): all += part.find_children("*","MeshInstance3D",true,false)
	for node: MeshInstance3D in all:
		var kind := 0
		for k: String in GROUND:
			if String(node.name).begins_with(k): kind = GROUND[k]
		if not kind or not node.mesh or node in town.boards: continue
		for n in node.mesh.get_surface_count():
			var a := node.mesh.surface_get_arrays(n)
			var v: PackedVector3Array = node.global_transform*(a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var index: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array()
			for i in range(0,index.size() if index else v.size(),3): tile(walk,top,kind,v[index[i]] if index else v[i],v[index[i+1]] if index else v[i+1],v[index[i+2]] if index else v[i+2])

func tile(walk: RefCounted,top: PackedFloat32Array,kind: int,p: Vector3,q: Vector3,r: Vector3) -> void:
	var c := (q-p).cross(r-p)
	if absf(c.y)<.75*c.length() or c.length()<.002: return
	var o: Vector2 = Walk.AREA.position
	var i0 := maxi(0,floori((minf(p.x,minf(q.x,r.x))-o.x)/Walk.CELL))
	var i1 := mini(walk.wide-1,floori((maxf(p.x,maxf(q.x,r.x))-o.x)/Walk.CELL))
	var j0 := maxi(0,floori((minf(p.z,minf(q.z,r.z))-o.y)/Walk.CELL))
	var j1 := mini(walk.tall-1,floori((maxf(p.z,maxf(q.z,r.z))-o.y)/Walk.CELL))
	for j in range(j0,j1+1):
		for i in range(i0,i1+1):
			var x := clampf(o.x+(i+.5)*Walk.CELL,minf(p.x,minf(q.x,r.x)),maxf(p.x,maxf(q.x,r.x)))
			var z := clampf(o.y+(j+.5)*Walk.CELL,minf(p.z,minf(q.z,r.z)),maxf(p.z,maxf(q.z,r.z)))
			var b := ((q.z-r.z)*(x-r.x)+(r.x-q.x)*(z-r.z))/((q.z-r.z)*(p.x-r.x)+(r.x-q.x)*(p.z-r.z))
			var d := ((r.z-p.z)*(x-r.x)+(p.x-r.x)*(z-r.z))/((q.z-r.z)*(p.x-r.x)+(r.x-q.x)*(p.z-r.z))
			if b<-.01 or d<-.01 or b+d>1.01: continue
			var y := b*p.y+d*q.y+(1.-b-d)*r.y
			var k: int = j*walk.wide+i
			var h: float = walk.grid[k]
			if not is_finite(h): h = town.village.height(Vector3(x,0.,z))
			if is_finite(h) and y<h+.10 and y>h-.32 and y>top[k]:
				top[k] = y
				floors[k] = kind

func ground(p: Vector3) -> int:
	if p.z<-4.9 and p.z>-42. and absf(p.x+13.3)<4.5 and p.y>clampf((-4.9-p.z)*.58,1.2,5.8)+1.2: return 2      # 육교의 계단과 다리. 밑의 길과 자리가 겹친다
	if floors:
		var i := floori((p.x-Walk.AREA.position.x)/Walk.CELL)
		var j := floori((p.z-Walk.AREA.position.y)/Walk.CELL)
		var wide := roundi(Walk.AREA.size.x/Walk.CELL)
		if i>=0 and j>=0 and i<wide and j<floors.size()/wide and floors[j*wide+i]: return floors[j*wide+i]
	if here!="": return 4
	if p.x>-61. and p.x<-54. and p.z>-62. and p.z<-33.5: return 2      # 구운 땅 위의 돌계단 골목
	if p.x>-25.5 and p.x<-15.6 and p.z>-74.8 and p.z<-63.: return 2     # 큰 계단
	if p.z<-106.5: return 3      # 운동장
	var q := Vector2(p.x-White.O_W.x,p.z-White.O_W.z)      # 흰 이층집의 모래 마당
	var u := q.x*cos(White.TURN_W)-q.y*sin(White.TURN_W)
	var w := q.x*sin(White.TURN_W)+q.y*cos(White.TURN_W)
	if u>-5.3 and u<13.3 and w>-13.4 and w<3.4: return 3
	return 1

func tread(was: Vector3,delta: float) -> void:
	var gone := Vector2(ear.x-was.x,ear.z-was.z).length()
	if gone>1.5: return      # 걸은 것이 아니라 옮겨진 것
	if gone<.12*delta:
		walked = minf(walked,.4)      # 멈췄다 떼는 첫 발은 조금 빠르다
		return
	walked += gone
	var pace := clampf(gone/delta,.4,3.6)
	var stride := .38+.335*pace      # 산책의 박자. 1.55 m/s 에서 0.58초에 한 걸음, 천천히 걸으면 더 느긋하다
	if walked<stride: return
	walked = 0.
	steps += 1
	foot = ground(ear)
	var k: Array = STEPS[foot]
	var s := stock("%s%d.ogg"%[k[1],k[2][(steps*5+int(luck(steps,7)*3.))%k[2].size()]])
	if not s: return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = "SlopeRoom" if here!="" else "SlopeStep"
	p.volume_db = k[3]-11.5+3.*minf(pace,2.)+luck(steps,8)*6.-3.+(.8 if steps%2 else -.8)      # 오른발과 왼발이 조금 다르다
	p.pitch_scale = k[4]*(.88+.15*luck(steps,9))*(1.02 if steps%2 else .98)
	add_child(p)
	p.finished.connect(p.queue_free)
	late.append([town.clock+.055*luck(steps,10),p])
	if noting: notes.append([town.clock,"발 "+k[0],0.,p.volume_db])
