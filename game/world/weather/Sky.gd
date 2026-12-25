class_name HareSky extends Node
## 하늘과 빛. 날씨와 시각이 정한 모습으로 천천히 옮겨 간다. 해, 하늘빛, 안개, 구름, 창 불빛을 한 상태로 섞어 넣는다.
## 하늘 번호는 Alley.AIR 의 줄이다. 0 맑음, 1 흐림, 2 비, 3 갠 뒤, 4 해 질 녘, 5 소나기, 6 태풍, 7 새벽, 8 아침, 9 밤, 10 해무
## 번개가 쳤다. 천둥은 far(m)를 340 으로 나눈 만큼 늦게 들린다. at 은 번개가 친 쪽의 자리, power 는 0~1 이다.
signal struck(at: Vector3,far: float,power: float)
# 한 모습에서 다른 모습으로 옮겨 가는 데 걸리는 시간(초)
const SPAN := 22.
# 히로시마 동쪽 바닷가의 8월 8일. 해의 자리를 여기서 셈한다.
const LATITUDE := 34.4
const LONGITUDE := 133.2
const DECLINATION := 16.1
const EQUATION := -5.6
# 맑은 날의 시각(시)과 그때의 하늘 번호. 사이는 섞는다. 해는 5시 23분쯤 뜨고 19시 2분쯤 진다.
const HOURS := [[0.,9],[4.1,9],[4.95,7],[6.6,8],[9.6,0],[15.6,0],[18.35,4],[19.35,11],[20.3,9],[24.,9]]
# 낮의 맑은 하늘. 아래 표에 없는 값은 여기 것을 쓴다.
const DAY := {
	"low_sun":0.,"low_light":.5,"sun_tint":Color(1.,.84,.62),"sun_disc":0.,
	"gloom":Color(.52,.61,.72),"relief":0.,"rift":0.,"rift_tint":Color(.62,.68,.72),
	"scud":0.,"scud_tint":Color(.2,.23,.27),"shred":0.,
	"cover":0.,"tall":210.,"cloud_sun":Color(1.,.95,.86),"cloud_shade":Color(.42,.545,.68),"veil_tint":Color(.132,.122,.108),
	"stars":0.,"night":Color(0,0,0),"town_glow":Color(0,0,0),"moon":0.,
	"mist":0.,"mist_tint":Color(.80,.84,.86),"earth":Color(.30,.265,.215),
	# 낮은 곳에 깔린 안개(shaders/Contact.gdshader), 골짜기에 흐르는 안개(Mist.gd), 창 불빛, 밝은 데의 번짐
	"haze":0.,"haze_tint":Color("c6d6e2"),"haze_most":.6,"haze_dusk":0.,"haze_reach":38.,"vale":0.,"beams":1.,"lamp":0.,"bloom":.5,"bloom_from":1.05,
	# 천창의 밝기, 윤나는 바닥에 비친 하늘, 둘의 빛깔, 가게 안의 불, 발자국에 젖은 바닥
	"roof":.98,"pane":1.25,"pane_tint":Color("f1f4ee"),"shop":.55,"tracked":0.,"lit_glow":.25,
	# 구름이 두꺼워 햇빛의 그늘이 사라지는 몫, 시각에 따라 비구름이 어두워지는 빛깔
	"dim":Color(1,1,1)}
const LOOKS := [
	{},
	{"haze":.10,"haze_tint":Color("b9c6cf"),"beams":0.,"relief":.34,"cover":.05,"tall":200.,"cloud_sun":Color(.80,.83,.85),"cloud_shade":Color(.40,.47,.55),"roof":.80,"pane":.95,"pane_tint":Color("e6ebec"),"shop":.8,"lit_glow":.45},
	{"haze_tint":Color("a6b4bf"),"beams":0.,"lamp":.75,"relief":.16,"cover":.17,"cloud_sun":Color(.50,.55,.60),"cloud_shade":Color(.30,.36,.43),"roof":.70,"pane":.80,"pane_tint":Color("dfe6ea"),"shop":1.,"tracked":1.,"lit_glow":.8},
	# 비가 먼지를 씻어 내려 멀리까지 맑게 보인다. 안개는 낮은 데에만 엷게 남는다.
	{"vale":.45,"haze":.09,"haze_tint":Color("cfdbe0"),"haze_reach":90.,"haze_most":.3,"relief":.3,"cover":.02,"tall":240.,"roof":.86,"pane":1.05,"pane_tint":Color("eef1ea"),"shop":.7,"tracked":.55,"lit_glow":.45},
	{"low_sun":1.,"low_light":.62,"sun_tint":Color(1.,.55,.24),"sun_disc":1.,"cloud_sun":Color(1.32,.58,.25),"cloud_shade":Color(.36,.32,.42),
		"veil_tint":Color(.30,.15,.09),"earth":Color(.30,.196,.133),"haze":.11,"haze_tint":Color("e9b48c"),"lamp":.8,"bloom":.55,"bloom_from":1.,"roof":.38,"pane":.42,"pane_tint":Color("ffc79a"),"shop":1.05,"lit_glow":1.,"dim":Color(.62,.50,.48),"cover":.01},
	# 비구름(2, 5, 6)의 cover 와 cloud_ 값은 다 덮이기 전, 뭉게구름이 불어나며 어두워지는 동안에만 보인다.
	# 소나기: 검게 처진 구름 밑으로 지평선 쪽만 밝다.
	{"gloom":Color(.165,.205,.25),"relief":.62,"rift":.75,"rift_tint":Color(.60,.67,.70),"scud":.6,"scud_tint":Color(.095,.12,.15),
		"haze_tint":Color("9aa8b2"),"beams":0.,"cover":.19,"tall":420.,"cloud_sun":Color(.34,.39,.44),"cloud_shade":Color(.13,.17,.21),"lamp":1.,"roof":.42,"pane":.48,"pane_tint":Color("d3dde4"),"shop":1.05,"tracked":1.,"lit_glow":1.},
	# 태풍: 흐린 회색 아래로 조각구름이 빠르게 지나간다.
	{"gloom":Color(.43,.485,.53),"relief":.26,"scud":1.,"shred":1.,"scud_tint":Color(.150,.182,.215),"haze_tint":Color("a3adb3"),"beams":0.,"cover":.19,"cloud_sun":Color(.42,.46,.50),"cloud_shade":Color(.21,.25,.29),"lamp":.9,"roof":.54,"pane":.62,"pane_tint":Color("dbe2e5"),"shop":1.,"tracked":1.,"lit_glow":.9},
	# 새벽: 해 뜨기 20분쯤 전. 해 쪽은 노랗고 반대쪽은 지구 그림자가 푸르다.
	{"low_sun":1.,"low_light":.30,"sun_tint":Color(1.,.5,.25),"cloud_sun":Color(.30,.17,.16),"cloud_shade":Color(.115,.135,.21),
		"veil_tint":Color(.17,.075,.06),"stars":.12,"night":Color(.004,.007,.016),"earth":Color(.075,.085,.12),
		"vale":.6,"haze":.20,"haze_tint":Color(.36,.43,.56),"beams":0.,"lamp":.55,"bloom":.5,"bloom_from":1.,"roof":.13,"pane":.15,"pane_tint":Color("aebfe6"),"shop":.9,"lit_glow":.9,"dim":Color(.21,.25,.34),"cover":-.012},
	# 아침: 낮은 해와 골짜기에 남은 옅은 안개
	{"low_sun":.85,"low_light":.70,"sun_tint":Color(1.,.80,.55),"sun_disc":1.,"cloud_sun":Color(1.12,.94,.74),"cloud_shade":Color(.40,.49,.62),
		"veil_tint":Color(.16,.13,.10),"vale":.7,"haze":.19,"haze_tint":Color("dcdcd2"),"roof":.86,"pane":1.05,"pane_tint":Color("fbeeda"),"shop":.6,"lit_glow":.3,"dim":Color(.86,.86,.88),"cover":-.015},
	{"low_sun":1.,"low_light":0.,"stars":1.,"night":Color(.0075,.0145,.036),"town_glow":Color(.030,.022,.016),"moon":1.,
		"sun_tint":Color(0,0,0),"cloud_sun":Color(.042,.052,.074),"cloud_shade":Color(.010,.015,.028),"veil_tint":Color(.012,.014,.018),
		"earth":Color(.022,.024,.030),"vale":.3,"haze":.10,"haze_tint":Color(.055,.070,.105),"beams":0.,"lamp":1.15,"bloom":.7,"bloom_from":1.,"roof":.02,"pane":.022,"pane_tint":Color("9fb4e0"),"shop":1.15,"lit_glow":1.1,"dim":Color(.050,.058,.082)},
	# 해무: 머리 위까지 희고 해 쪽이 조금 밝다.
	{"mist":.80,"mist_tint":Color(.73,.765,.775),"haze":1.,"haze_tint":Color("c9d1d3"),"haze_most":.94,"haze_reach":46.,"beams":0.,"lamp":.35,"roof":.82,"pane":1.0,"pane_tint":Color("eef1f1"),"shop":.8,"tracked":.2,"lit_glow":.45,"cover":.03},
	# 해가 진 뒤: 서쪽만 붉게 남는다. 시각을 흘릴 때만 지난다.
	{"low_sun":1.,"low_light":.33,"sun_tint":Color(1.,.42,.20),"cloud_sun":Color(.42,.17,.13),"cloud_shade":Color(.13,.135,.20),
		"veil_tint":Color(.22,.08,.06),"stars":.08,"night":Color(.004,.007,.016),"earth":Color(.085,.080,.105),
		"haze":.13,"haze_tint":Color(.40,.36,.46),"beams":0.,"lamp":1.1,"bloom":.65,"bloom_from":1.,"roof":.15,"pane":.17,"pane_tint":Color("cbb0d2"),"shop":1.1,"lit_glow":1.,"dim":Color(.24,.23,.32)},
]
const RAINY := [2,5,6]
# 한낮의 빗줄기(Rainfall.gdshader)와 먼 비의 장막(Contact.gdshader)
const RAIN_TINT := Color(.77,.80,.83)
const CURTAIN_TINT := Color(.70,.75,.79)
# 번개가 치는 날씨와 사이 시간(초). 태풍은 비구름 띠가 지날 때만 드물게 친다.
const BOLTS := {5:[16.,48.],6:[35.,90.]}
# 셰이더에 그대로 넘기는 값
const PAINT := ["low_sun","low_light","sun_tint","sun_disc","overcast","gloom","relief","rift","rift_tint","scud","scud_tint","shred","cover","tall","cloud_sun","cloud_shade","veil_tint","stars","night","town_glow","moon","mist","mist_tint","earth"]

var town: Node3D
# CloudField.gdshaderinc 의 cloud_origin
const CLOUD_ORIGIN := Vector2(.60,.05)
# 뭉게구름이 해를 다 가렸을 때 줄어드는 볕의 몫
const CLOUD_BLOCK := .88
var index := 0
## 0~24. 음수면 하늘 번호에 딸린 시각을 그대로 쓴다.
var hour := -1.
## 하루가 흐르는 데 걸리는 시간(분). 0이면 멈춰 있다(--day 20).
var day_minutes := 0.
var state := {}
var was := {}
var step := 1.
var clock := 0.
var flashed := 1.
var lamp := -1.
var moods := {"haze":true,"lamps":true}
var bolts := not ("--no-lightning" in OS.get_cmdline_user_args())
var next_bolt := 20.
var bolt := -1.
var bolt_power := 0.
# 하늘의 구름 그림을 줄인 것. 보는 사람과 해 사이를 구름이 얼마나 가리는지 읽는다.
var clouds: Image

func build(target: Node3D) -> void:
	town = target
	var env: Environment = town.camera.environment
	var mat: ShaderMaterial = env.sky.sky_material
	if DisplayServer.get_name()!="headless":
		var table := Image.load_from_file(ProjectSettings.globalize_path("res://assets/sky/air.png"))
		mat.set_shader_parameter("air_table",ImageTexture.create_from_image(table))
		mat.set_shader_parameter("billows",billows())
	if town.contact_material:
		var picture: Texture2D = town.contact_material.get_shader_parameter("summer_clouds")
		clouds = picture.get_image()
		clouds.clear_mipmaps()
		clouds.resize(96,96,Image.INTERPOLATE_TRILINEAR)
	var given := HareWeather.option("--hour")
	if given:
		hour = float(given)
	given = HareWeather.option("--day")
	if given:
		day_minutes = float(given)
		if hour<0.:
			hour = 5.

# 뭉게구름의 가장자리를 깎는 결. 둥근 덩이가 겹친 모양이라 칸무늬 잡음을 뒤집어 쓴다.
static func billows() -> ImageTexture3D:
	var field := FastNoiseLite.new()
	field.seed = 77
	field.noise_type = FastNoiseLite.TYPE_CELLULAR
	field.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	field.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	field.frequency = .075
	field.fractal_octaves = 3
	field.fractal_gain = .45
	var slices := field.get_seamless_image_3d(64,64,64,true,.2)
	var layers: Array[Image] = []
	for image: Image in slices:
		image.convert(Image.FORMAT_L8)
		layers.append(image)
	var out := ImageTexture3D.new()
	# 크기를 반씩 줄인 판을 뒤에 붙인다.
	var all: Array[Image] = layers.duplicate()
	var last := layers
	while last.size()>1:
		var next: Array[Image] = []
		for i in last.size()/2:
			var a := last[i*2].duplicate() as Image
			a.convert(Image.FORMAT_LA8)
			var b := last[i*2+1].duplicate() as Image
			a.convert(Image.FORMAT_L8)
			var half := maxi(1,a.get_width()/2)
			a.resize(half,half,Image.INTERPOLATE_BILINEAR)
			b.resize(half,half,Image.INTERPOLATE_BILINEAR)
			var x := a.get_data()
			var y := b.get_data()
			for k in x.size():
				x[k] = (x[k]+y[k]+1)/2
			next.append(Image.create_from_data(half,half,false,Image.FORMAT_L8,x))
		all.append_array(next)
		last = next
	out.create(Image.FORMAT_L8,64,64,64,true,all)
	return out

## 그 자리와 해 사이를 구름이 가린 몫(0~1). CloudField 의 cloud_at, Contact 의 shade_cloud 와 같은 식이다.
func passing(at: Vector3) -> float:
	if not clouds or state.moon>.5:
		return 0.
	var ray := toward(state.up,state.way)
	var hit: Vector2 = (Vector2(at.x,at.z)+Vector2(ray.x,ray.z)*(365.-at.y)/(.12+maxf(0.,ray.y)))/HareWeather.CLOUD_M+CLOUD_ORIGIN-town.weather.cloud
	var size := clouds.get_width()
	var spot: Vector2 = hit*size-Vector2(.5,.5)
	var cell := Vector2i(spot.floor())
	var part: Vector2 = spot-spot.floor()
	var tone := func(x: int,y: int) -> float:
		return clouds.get_pixel(posmod(cell.x+x,size),posmod(cell.y+y,size)).r
	var thick := lerpf(lerpf(tone.call(0,0),tone.call(1,0),part.x),lerpf(tone.call(0,1),tone.call(1,1),part.x),part.y)
	return smoothstep(.466,.686,thick+state.cover)*(1.-state.overcast)

# 구름이 해를 가리면 볕만 약해지고 하늘빛은 남는다. 눈앞과 다르게 가려진 먼 곳은 Contact 가 막을 덧씌운다.
func shade_sun() -> void:
	var here := passing(town.camera.global_position)
	town.sunlight.light_energy = state.power*(1.-CLOUD_BLOCK*here)
	if town.contact_material:
		town.contact_material.set_shader_parameter("here_shade",here)

## 하늘을 바꾼다. now 면 한 번에 바꾼다.
func turn(next: int,now := false) -> void:
	now = now or state.is_empty() or town.preview or next==index
	index = next
	was = state.duplicate()
	step = 1. if now else 0.
	apply()

## 시각을 정한다(0~24). 음수면 하늘 번호대로 둔다.
func set_hour(value: float,now := false) -> void:
	hour = fposmod(value,24.) if value>=0. else -1.
	was = state.duplicate()
	step = 1. if now or town.preview else 0.
	apply()

func _process(delta: float) -> void:
	if town.preview:
		return
	if day_minutes>0. and hour>=0.:
		hour = fposmod(hour+delta*24./(day_minutes*60.),24.)
	storm(delta)
	shade_sun()
	clock += delta
	if step<1.:
		step = minf(1.,step+delta/SPAN)
	elif clock<(.1 if day_minutes>0. else .25) or not (day_minutes>0. or index in RAINY):
		return
	clock = 0.
	apply()

# 비가 세찰 때만 구름 속에서 번쩍인다. 눈이 아프지 않게 한 번에 두 번만 깜박이고 밝기도 낮게 둔다.
func storm(delta: float) -> void:
	if bolt>=0.:
		bolt += delta
		flash(bolt_power*flicker(bolt))
		if bolt>1.:
			bolt = -1.
			flash(0.)
	if not bolts or not BOLTS.has(index) or step<1. or town.weather.pour<.55:
		return
	next_bolt -= delta
	if next_bolt<=0.:
		next_bolt = randf_range(BOLTS[index][0],BOLTS[index][1])
		strike(randf_range(900.,5200.),randf()*360.)

## 번개 하나를 친다. far 는 거리(m), way 는 방위(도)
func strike(far: float,way: float) -> void:
	bolt = 0.
	bolt_power = clampf(1.15-far/6000.,.25,1.)
	var out := toward(9.,way)
	(town.camera.environment.sky.sky_material as ShaderMaterial).set_shader_parameter("bolt_at",out)
	struck.emit(town.camera.global_position+out*far,far,bolt_power)

static func dimmed(tint: Color,part: float) -> Color:
	return (tint.srgb_to_linear()*part).linear_to_srgb()

static func flicker(t: float) -> float:
	return .7*exp(-t*11.)+(exp(-(t-.34)*5.5) if t>.34 else 0.)

func flash(bright: float) -> void:
	var env: Environment = town.camera.environment
	(env.sky.sky_material as ShaderMaterial).set_shader_parameter("bolt",bright)
	env.ambient_light_energy = state.sky_power*(1.+3.2*bright)
	# 빗줄기의 장막과 안개도 함께 환해져야 그 뒤에 묻히지 않는다. 밤에는 눈이 어둠에 익어 더 크게 느껴진다.
	var film: ShaderMaterial = town.contact_material
	if film and town.fresh_look:
		var lit := 1.+2.4*bright
		var day := clampf(state.roof/.35,.06,1.)
		film.set_shader_parameter("haze_tint",dimmed(state.haze_tint,lit))
		film.set_shader_parameter("curtain_tint",dimmed(CURTAIN_TINT,day*lit))

## 어두워 불을 켜는 시각에는 실내도 밤이나 새벽의 빛을 쓴다.
func indoors() -> int:
	if hour<0.:
		return index
	var here := nearest(hour)
	return here if here in [7,9,11] or index in [0,3] else index

static func nearest(at: float) -> int:
	var best := 0
	for i in HOURS.size()-1:
		if at>=HOURS[i][0] and at<=HOURS[i+1][0]:
			best = HOURS[i][1] if at-HOURS[i][0]<HOURS[i+1][0]-at else HOURS[i+1][1]
	return best

## 해의 높이와 방위(도). 방위는 북 0, 동 90
static func sun_place(at: float) -> Vector2:
	var turned := deg_to_rad(15.*(at-12.)+(LONGITUDE-135.)+EQUATION*.25)
	var lat := deg_to_rad(LATITUDE)
	var tilt := deg_to_rad(DECLINATION)
	var up := asin(sin(lat)*sin(tilt)+cos(lat)*cos(tilt)*cos(turned))
	var way := atan2(-cos(tilt)*sin(turned),sin(tilt)*cos(lat)-cos(tilt)*cos(turned)*sin(lat))
	return Vector2(rad_to_deg(up),fposmod(rad_to_deg(way),360.))

static func toward(up: float,way: float) -> Vector3:
	var a := deg_to_rad(up)
	var b := deg_to_rad(way)
	return Vector3(sin(b)*cos(a),sin(a),-cos(b)*cos(a))

# 번호 하나의 모습. Alley.AIR 와 HareLook.AIR 의 값을 합쳐 이름을 붙인다.
func row(i: int) -> Dictionary:
	var a: Array = town.AIR[i]
	var out := DAY.duplicate()
	out.merge(LOOKS[i],true)
	out.merge({"up":-a[0],"way":180.-a[1],"sun":Color(a[2]),"power":a[3],"sky":Color(a[4]),"sky_power":a[5],"fog":Color(a[6]),"fog_end":a[7],"fog_most":a[8],
		"overcast":a[9],"back":Color(a[10]),"back_power":a[11],"exposure":a[12],"share":1.,"contrast":1.06,"color":1.03,"shade":0.})
	# 하늘에 보이는 해. 새벽과 해 진 뒤에는 빛이 오는 쪽보다 아래에 있다.
	out.sun_up = {7:-4.2,9:-18.,11:-4.4}.get(i,out.up)
	out.sun_way = {9:312.}.get(i,out.way)
	if town.fresh_look:
		var b: Array = HareLook.AIR[i]
		out.merge({"share":b[0],"sky_power":b[1],"sky":Color(b[2]),"contrast":b[6],"color":b[7],"shade":b[9],"sun":Color(b[10])},true)
		out.power *= b[3]
		out.back_power *= b[4]
		out.exposure *= b[5]
	if i in RAINY:
		var pour: float = town.weather.pour
		# 비구름은 파란 틈 없이 고르게 덮인다.
		if town.fresh_look:
			out.overcast = maxf(out.overcast,.97)
			# 보통 비까지는 멀리 있는 초록이 보이고, 세찬 비에서만 뿌옇게 막힌다.
			var thick := pour*smoothstep(.3,.7,pour)
			out.haze = lerpf(.26,.92,thick)
			# 센 비의 안개는 지평선 쪽 비구름과 같은 빛깔이다. gloom 과 rift_tint 는 선형 값이다.
			var low: Color = (out.gloom as Color).lerp(out.rift_tint,.6*out.rift)
			out.haze_tint = (out.haze_tint as Color).lerp((low*.92).linear_to_srgb(),thick)
			out.haze_dusk = .42*thick
			out.haze_most = lerpf(.6,.9,thick)
			out.haze_reach = lerpf(42.,20.,thick)
			# 보슬비와 보통 비에는 골짜기에 안개가 피고, 센 비는 그것을 두드려 없앤다.
			out.vale = .5*(1.-smoothstep(.25,.65,pour))
	if not town.fresh_look:
		for key in ["haze","lamp","bloom"]:
			out[key] = 0.
	return out

# 시각에 딸린 맑은 하늘
func clear_at(at: float) -> Dictionary:
	var out := {}
	for i in HOURS.size()-1:
		if at>=HOURS[i][0] and at<=HOURS[i+1][0]:
			var t := inverse_lerp(HOURS[i][0],HOURS[i+1][0],at)
			out = blend(row(HOURS[i][1]),row(HOURS[i+1][1]),t)
			break
	var place := sun_place(at)
	out.sun_up = place.x
	out.sun_way = place.y
	# 해가 낮으면 직사광은 지평선 조금 위에서 온다. 달빛일 때는 표의 자리를 쓴다.
	if out.moon<.5:
		out.up = maxf(place.x,5.)
		out.way = place.y
	return out

func wanted() -> Dictionary:
	if hour<0.:
		return row(index)
	var out := clear_at(hour)
	if index in [0,4,7,8,9]:
		return out
	# 다른 날씨는 낮의 모습에 그 시각의 어둡기와 빛깔을 곱한다.
	var noon := row(0)
	var sky := row(index)
	var dim: Color = out.dim
	var dark := clampf(1.-dim.get_luminance(),0.,1.)
	for key in ["gloom","rift_tint","scud_tint","mist_tint","haze_tint","fog"]:
		sky[key] = (sky[key] as Color)*dim
	for key in ["cloud_sun","cloud_shade","veil_tint","earth","sun_tint"]:
		var a: Color = sky[key]
		var b: Color = noon[key]
		var c: Color = out[key]
		sky[key] = Color(a.r*c.r/b.r,a.g*c.g/b.g,a.b*c.b/b.b)
	sky.power *= out.power/noon.power
	sky.sun = (sky.sun as Color).lerp(out.sun,.35+.65*dark)
	sky.back_power *= out.back_power/noon.back_power
	sky.sky = (sky.sky as Color).lerp(out.sky,dark)
	sky.sky_power = lerpf(sky.sky_power,out.sky_power,dark)
	sky.exposure = lerpf(sky.exposure,out.exposure,dark)
	for key in ["up","way","sun_up","sun_way","low_sun","low_light","stars","night","town_glow","moon","sun_disc"]:
		sky[key] = out[key]
	sky.pane *= out.pane/noon.pane
	sky.roof *= out.roof/noon.roof
	sky.pane_tint = (sky.pane_tint as Color)*out.pane_tint/noon.pane_tint
	for key in ["lamp","bloom","shop","lit_glow"]:
		sky[key] = maxf(sky[key],out[key])
	sky.beams *= out.beams
	return sky

static func blend(a: Dictionary,b: Dictionary,t: float) -> Dictionary:
	var out := {}
	for key: String in b:
		out[key] = lerp(a.get(key,b[key]),b[key],t)
	# 해와 달은 하나의 등을 나눠 쓴다. 한쪽을 다 끈 뒤에 자리를 옮기고 다른 쪽을 켠다.
	if absf(a.get("moon",b.moon)-b.moon)>.5:
		var near: Dictionary = a if t<.5 else b
		out.power = near.power*absf(1.-2.*t)
		for key: String in ["up","way","sun"]:
			out[key] = near[key]
	return out

func apply() -> void:
	var goal := wanted()
	state = goal if step>=1. or was.is_empty() else blend(was,goal,smoothstep(0.,1.,step))
	var s := state
	var env: Environment = town.camera.environment
	var sun: DirectionalLight3D = town.sunlight
	sun.rotation_degrees = Vector3(-s.up,180.-s.way,0)
	sun.light_color = s.sun
	town.set_few_shadows(town.shadows_can_be_few())
	town.bounce.rotation_degrees = Vector3(68,360.-s.way,0)
	town.bounce.light_color = s.back
	# 튕긴 빛(Bounce.gd)도 이 등의 차례에 더해지므로 밤에도 끄지 않는다.
	town.bounce.visible = s.back_power>.001 or town.fresh_look!=null and (town.fresh_look.bounced.made or town.fresh_look.spread.made)
	town.bounce.light_energy = maxf(s.back_power,.0005)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if town.fresh_look else Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution = s.share
	env.ambient_light_color = s.sky
	env.ambient_light_energy = s.sky_power
	env.tonemap_exposure = s.exposure
	env.adjustment_contrast = s.contrast
	env.adjustment_saturation = s.color
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 15.
	env.fog_depth_end = s.fog_end
	env.fog_depth_curve = .87
	env.fog_density = s.fog_most
	env.fog_light_color = s.fog
	env.fog_sky_affect = .06
	env.fog_sun_scatter = .12
	var bloom: float = s.bloom if moods.lamps else 0.
	env.glow_enabled = bloom>.01
	if env.glow_enabled:
		env.glow_intensity = bloom
		env.glow_strength = 1.
		env.glow_bloom = 0.
		env.glow_hdr_threshold = s.bloom_from
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var mat: ShaderMaterial = env.sky.sky_material
	for key: String in PAINT:
		var value: Variant = s[key]
		mat.set_shader_parameter(key,Vector3(value.r,value.g,value.b) if value is Color else value)
	mat.set_shader_parameter("ground_light",1. if town.fresh_look else 0.)
	mat.set_shader_parameter("sun_at",toward(s.sun_up,s.sun_way))
	mat.set_shader_parameter("moon_at",toward(s.up,s.way))
	if town.sunbeams:
		town.sunbeams.follow(s,toward(s.up,s.way),s.power/(HareLook.AIR[0][3] if town.fresh_look else 1.))
	# 볕이 드는 바닥이 먼저 마른다(Finish.gdshaderinc). w 는 볕의 세기
	var shine := toward(s.up,s.way)
	HareWeather.put("wx_sun",Vector4(shine.x,shine.y,shine.z,0. if s.moon>.5 else clampf((1.-s.overcast)*s.power,0.,1.)))
	var film: ShaderMaterial = town.contact_material
	shade_sun()
	if film:
		film.set_shader_parameter("cloud_cover",s.cover)
		film.set_shader_parameter("cloud_part",(1.-s.overcast)*(0. if s.moon>.5 else 1.))
		film.set_shader_parameter("sun_ray",toward(s.up,s.way))
		film.set_shader_parameter("sun_strength",clampf((s.power/(HareLook.AIR[0][3] if town.fresh_look else 1.)-.6)*.55,0.,1.))
		film.set_shader_parameter("wide_shade",0. if HareLook.deep and town.fresh_look else s.shade)
		film.set_shader_parameter("haze",s.haze if moods.haze else 0.)
		film.set_shader_parameter("haze_tint",s.haze_tint)
		film.set_shader_parameter("haze_most",s.haze_most)
		film.set_shader_parameter("haze_reach",s.haze_reach)
		film.set_shader_parameter("haze_dusk",s.haze_dusk)
		film.set_shader_parameter("beams",moods.haze and town.fresh_look!=null and s.beams>.5)
	RenderingServer.global_shader_parameter_set("wx_day",clampf(s.roof/.98,0.,1.) if town.fresh_look else 1.)
	if not town.fresh_look:
		lamp = -1.
		RenderingServer.global_shader_parameter_set("wx_lamp",0.)
		return
	# 하늘이 달라지는 동안에는 둘레를 비추는 반사도 몇 번 새로 찍는다.
	if step>=1. or absf(step-flashed)>.12:
		if step<1. or flashed!=1. or day_minutes<=0. and index not in RAINY:
			town.fresh_look.stale = true
		flashed = step
	town.fresh_look.follow(s)
	town.fresh_look.lamps.follow(s.roof,moods.lamps)
	# 빗방울은 둘레의 빛을 비출 뿐이라 밤에는 함께 어두워진다.
	var day := clampf(s.roof/.35,.06,1.)
	for water: ShaderMaterial in [town.fresh_look.air.rain.material_override,town.fresh_look.air.splash.paint]:
		water.set_shader_parameter("tint",dimmed(RAIN_TINT,day))
	if film:
		film.set_shader_parameter("curtain_tint",dimmed(CURTAIN_TINT,day))
	env.tonemap_exposure = s.exposure*town.fresh_look.seen()
	if bolt>=0.:
		flash(bolt_power*flicker(bolt))
	var bright: float = s.lamp if moods.lamps else 0.
	if absf(bright-lamp)>.01:
		lamp = bright
		town.fresh_look.air.light_windows(bright)
	# 집 창의 불빛. 흐린 낮에는 유리에 비친 하늘에 묻혀 보이지 않는다.
	RenderingServer.global_shader_parameter_set("wx_lamp",bright*(1.-smoothstep(.15,.42,s.roof)))
