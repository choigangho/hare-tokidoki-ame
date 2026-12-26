extends "res://world/districts/station/CycleYard.gd"
## 역 북쪽 지상 길. X는 선로를 따라 동쪽, Z는 승강장 쪽.
const ORIGIN := Vector3(102.1,3.27,-29.6)
const FRONT := -4.08
const CREAM := "e3ded3"
const SASH := "55504b"
const GLASS := "384850"
const POST := "858781"
const FENCE_Z := 5.14
## 두 지점 사진의 방향선을 겹쳐 잰 앞벽 자리. FRONT 에서 물러난 거리(m)
const BLIND_WALL := .72
const FLOWER_WALL := .62
const GREY_WALL := .45
const SHOPS := ["B2320","B2321","B2322","B2324","B2400","B2401"]
var beds := []
var setback := 0.
var limits := PackedVector2Array()
var first_edge := 0
# 창유리와 가게 유리 뒤의 방
var panes := SurfaceTool.new()
var scanned := HareScans.ready(["patched_plaster","rust_panel","rust_spots"])

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"plaster":["41332d","7d8794","e7e2d7","e2e2de","fafaf6","e3ded3","f0f0ec","dfdeda","bfbab1","eee7d9"],
	"cement":["57564e","858781","7b746a","a7a49a","989692","755f51","777984"],
	"painted":["9d9ba4","90929a","7b7f84","adb2b5","c9cccd","83888c","75797c","6f757a","55504b","626c78","3c3230","413734","463b38","c4bfb9","e1e1dc","544f48","859698","534d49","383a3b","b6babd","a7a59b","e3e0d7","494644","655344","dddeda"],
	"old_wood":["49382f","8b5a39"],
	"glazed":["54574c","636250","7d7967"],
	"brick":["2f2321","5e2520","84352d","9f4f42","916c56"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint in ["net_wall","lot","apron"]:
		var material := ShaderMaterial.new()
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
uniform bool net;
uniform vec3 tar = vec3(.017,.0165,.017);
varying vec3 pos;
void vertex(){pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float rnd(vec2 p){return fract(sin(dot(p,vec2(31.1,72.7)))*4361.7);}
float grain(vec2 p){
	vec2 q=floor(p),t=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(rnd(q),rnd(q+vec2(1,0)),t.x),mix(rnd(q+vec2(0,1)),rnd(q+1.),t.x),t.y);
}
void fragment(){
	vec2 p=net?vec2(dot(pos.xz,vec2(.969,-.247)),pos.y):pos.xz;
	float wet=grain(p*vec2(1.35,.6))*.55+grain(p*4.)*.3+grain(p*13.)*.15;
	float grit=grain(p*185.);
	vec3 c=net?mix(vec3(.032,.066,.052),vec3(.085,.135,.115),smoothstep(.3,.69,wet)):tar;
	ALBEDO=c*(.36+.63*wet+.57*grit);
	if(net){
		vec2 uv=p*vec2(12.,14.)+vec2(.34*sin(p.y*1.8),.78*sin(p.x*2.+wet));
		float line=min(abs(fract(uv.x)-.5),abs(fract(uv.y)-.5));
		ALBEDO=mix(ALBEDO,vec3(.013,.062,.048),.55*(1.-smoothstep(.035,.16,line)));
	}
	ROUGHNESS=.93;
}
"""
		material.shader = shader
		material.set_shader_parameter("net",tint=="net_wall")
		if tint=="apron":
			# 덮개 앞은 큰길과 같은 밝기의 아스팔트
			material.set_shader_parameter("tar",Vector3(.034,.034,.035))
		return material
	if tint=="glass_shop":
		var pane := StandardMaterial3D.new()
		pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pane.albedo_color = Color(.13,.16,.16,.20)
		pane.roughness = .18
		return pane
	if tint.begins_with("cloth_"):
		var cloth := HarePartGrain.of("painted",tint.trim_prefix("cloth_"))
		return cloth
	if tint.begins_with("slat_"):
		var enamel := ShaderMaterial.new()
		enamel.shader = preload("res://shaders/NorthShutter.gdshader")
		enamel.set_shader_parameter("enamel",Color(tint.trim_prefix("slat_")))
		enamel.set_shader_parameter("rusty",.16)
		return enamel
	if tint=="washed_render" and scanned:
		# 벗겨진 회벽. 색은 N350·N357 사진에 맞추고 결은 스캔에서 가져온다.
		var wall := HareScans.wall("patched_plaster",5.2,"958c7f","b3aca0",Vector2(.50,.64))
		wall.set_shader_parameter("relief",.30)
		wall.set_shader_parameter("patchy",1.)
		wall.set_shader_parameter("grime",.14)
		return wall
	if tint=="rust_box":
		# 셔터 상자. 옅은 칠 위로 녹물이 세로로 흘렀다.
		var box := HareScans.wall("rust_panel",1.7,"a08876","bab7ae",Vector2(.12,.62))
		box.set_shader_parameter("stain",.5)
		box.set_shader_parameter("grime",.4)
		return box
	if tint=="rust_sign":
		var sign := ShaderMaterial.new()
		sign.shader = preload("res://shaders/RustPlate.gdshader")
		return sign
	if tint!="washed_render":
		return super.part_material(tint)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/NorthPlaster.gdshader")
	return mat

func street(edges: PackedVector2Array,landings: Array[Dictionary]) -> void:
	name = "NorthRow"
	position = ORIGIN
	rotation.y = .25
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	first_edge = edges.size()
	# 물러난 셔터와 가게 앞의 기존 보행 격자 빈칸을 경사에 따라 잇는다.
	for j in 24:
		var x := -10.9+j
		var at := to_global(Vector3(x,0,FRONT-1.49))
		landings.append({"origin":Vector2(at.x,at.z),"normal":Vector2(basis.z.x,basis.z.z),
				"half":.501,"depth":2.45,"top":ORIGIN.y+.006*x})
	shops()
	flower_step()
	rail_edge()
	edges.append_array(limits)
	skyline()
	finish_parts()
	panes.set_material(HareInteriors.glass())
	var rooms := MeshInstance3D.new()
	rooms.name = "RoomPanes"
	rooms.mesh = panes.commit()
	add_child(rooms)

func boundary(x: float,z: float,end: float,far: float) -> void:
	for p: Vector3 in [Vector3(x,0,z),Vector3(end,0,far)]:
		var q := to_global(p)
		limits.append(Vector2(q.x,q.z))

func panel(x: float,y: float,w: float,h: float,tint: String,d := 0.,thickness := .05) -> void:
	piece(Vector3(x,y,FRONT+d-setback),Vector3(w,h,thickness),tint)

func window(x: float,y: float,w: float,h: float,n: int,depth := .12) -> void:
	panel(x,y,w+.12,h+.12,SASH,depth)
	for i in n:
		var cx := x-w*.5+w*(i+.5)/n
		var spot := Vector3(cx,y,FRONT+depth+.053-setback)
		HareInteriors.pane(panes,Transform3D(Basis.IDENTITY,spot),Vector2(w/n-.042,h),fposmod(sin(cx*12.99+y*78.23)*437.58,1.))
		panel(cx-w/n*.5,y,.028,h+.03,"b3b4ac",depth+.06)
	panel(x,y-h*.5,w+.16,.056,"a7a59b",depth+.075,.16)

func shutter(x: float,w: float,tint: String) -> void:
	panel(x,1.43,w+.18,2.97,SASH,.12)
	panel(x,1.39,w,2.89,"slat_"+tint,.17)
	panel(x,2.86,w+.19,.23,tint,.25,.31)

func balcony(x: float,w: float,base := 4.75) -> void:
	panel(x,base,w,.059,CREAM,.204,.25)
	for h: float in [base+.16,base+1.03]:
		panel(x,h,w,.047,"9caaa9",.311)
	var count := ceili(w/.125)
	for i in count+1:
		panel(x+w*(float(i)/count-.5),base+.59,.016,.89,"9caaa9",.311)

func shops() -> void:
	for item in [[-6.51,9.74,10.1,"washed_render"],[1.39,6.01,13.85,"41332d"],[7.37,5.96,10.6,"7d8794"]]:
		var x: float = item[0]
		var w: float = item[1]
		var h: float = item[2]
		setback = GREY_WALL if x>5. else (BLIND_WALL if x<-2. else FLOWER_WALL)
		var depth := 6.42 if x> -2. else 4.98
		panel(x,h*.5-.36,w,h+.72,item[3],.01-depth*.5,depth)
		panel(x,h,w+.12,.16,"534d49",.04,.26)
		boundary(x-w*.5,FRONT+.29-setback,x+w*.5,FRONT+.29-setback)
	setback = 0.
	north_parking()
	setback = BLIND_WALL
	# 셔터 셋. 사이 기둥은 밝은 알루미늄이고, 상자는 왼쪽 둘만 희게 칠했다.
	for j in 3:
		var x: float = [-10.045,-8.395,-5.775][j]
		var w: float = [1.57,1.65,3.51][j]
		panel(x,1.43,w+.18,2.97,"b6babd",.12)
		panel(x,1.39,w,2.89,"slat_b3b1a9",.15)
	for x: float in [-10.85,-9.24,-7.55,-4.0]:
		panel(x,1.42,.075,2.90,"b6babd",.19,.05)
	panel(-8.93,2.93,3.96,.36,"d6d5cf",.31,.34)
	panel(-8.93,3.115,4.0,.022,"8d8a82",.31,.40)
	panel(-5.42,2.93,3.06,.36,"rust_box" if scanned else "adaaa1",.30,.32)
	panel(-5.42,3.115,3.1,.022,"7d6350",.30,.38)
	for i in 2:
		for j in 2:
			var x := -9.36+4.23*j
			if i==1:
				window(x,8.16,1.78,1.55,3)
			else:
				# 창을 가린 갈대발. 벽 안으로 조금 들어간 창틀에 걸렸다.
				var wide := 1.72 if j==0 else 1.80
				panel(x+.18,4.87,wide+.10,2.02,"5f564b",.07,.05)
				panel(x+.18,4.87,wide,1.92,"8f6b48",.10,.02)
				for k in 64:
					panel(x+.18,3.925+.030*k,wide-.01*(k%3),.019,["a9845f","99734f","b28f69","a07b56"][(k*3+j)%4],.115+.004*(k%2),.008)
				for k in 4:
					panel(x+.18+wide*(-.36+.24*k),4.87,.010,1.92,"6e5236",.126,.006)
	var drains := {}
	tube(drains,Vector3(-11.30,4.94,FRONT-BLIND_WALL+.10),.040,10.04,"777d82")
	for j in 8:
		tube(drains,Vector3(-11.30,.21+1.33*j,FRONT-BLIND_WALL+.10),.052,.045,"5d6265")
	finish_tubes(drains)
	# 턱 앞의 녹슨 도랑 덮개. 길바닥과 높이가 같다.
	panel(-6.97,-.052,8.71,.030,"463a36",.98,.34)
	for k in 13:
		panel(-11.32+.725*k,-.036,.010,.006,"2a2422",.98,.34)
	# 셔터 밑 콘크리트 턱. 뒤에 묻힌 석축 윗돌까지 덮는다.
	panel(-7.18,.105,8.19,.40,"6b665b",.32,.64)
	for j in 3:
		panel(-2.45,.09+j*.145,1.30-.06*j,.145,"7b766b",.69-j*.21,.34)
	boundary(-3.12,FRONT+.86-BLIND_WALL,-1.78,FRONT+.86-BLIND_WALL)
	window(-2.55,5.72,.72,.86,2)
	# 쪽문: 칠이 희끗한 철문. 오른쪽에 계량기 셋을 세로로 달았다.
	panel(-2.52,1.54,.98,2.36,"8a9093",.10)
	panel(-2.52,1.52,.86,2.22,"b1bcc2",.13)
	panel(-2.52,2.15,.70,.78,"bcc6cb",.16,.02)
	panel(-2.52,1.05,.70,1.02,"a7b2b8",.16,.02)
	panel(-2.18,1.52,.03,.15,"6a6f72",.19,.04)
	for k in 3:
		panel(-1.86,1.30+.36*k,.17,.25,"4a4d4f",.13,.14)
		panel(-1.86,1.33+.36*k,.11,.10,"8d9698",.205,.012)
	panel(-1.86,2.35,.03,.75,"6a6f72",.08,.03)
	# N347·N344. 잿빛 골함석 집. 아래는 스테인리스 틀에 문과 셔터, 오른쪽 끝은 넓은 스테인리스 기둥.
	setback = GREY_WALL
	panel(7.82,1.43,3.84,2.97,"b6babd",.10)
	panel(7.82,1.39,3.66,2.89,"slat_858c99",.13)
	panel(7.37,2.90,5.96,.26,"7b7f84",.17,.26)
	panel(7.37,3.05,6.0,.035,"b6babd",.20,.36)
	panel(5.22,1.40,1.30,2.95,"90929a",.10)
	panel(5.22,1.27,.98,2.54,"b6babd",.13)
	panel(5.22,1.25,.86,2.44,"9d9ba4",.155)
	for y: float in [.62,1.72]:
		for q: Array in [[0.,.34,.60,.02],[0.,-.34,.60,.02],[-.29,0.,.02,.70],[.29,0.,.02,.70]]:
			panel(5.22+q[0],y+q[1],q[2],q[3],"8d8b95",.185,.012)
	panel(4.90,1.14,.05,.20,"5f6367",.20,.05)
	for x: float in [5.93,9.72]:
		panel(x,1.40,.10,2.92,"adb2b5",.18,.10)
	panel(10.06,1.42,.58,2.98,"83888c",.16,.20)
	panel(9.93,1.42,.012,2.96,"5f6367",.265,.01)
	# 넷으로 나뉜 창: 양 끝은 푸른 커튼이 비치는 유리, 가운데 둘은 방충망
	for y: float in [4.72,7.90]:
		var tall := 1.20 if y<6. else 1.62
		panel(7.50,y,3.58,tall+.12,"c9cccd",.12)
		for k in 4:
			var cx := 7.50+3.46*((k+.5)/4.-.5)
			if k in [0,3]:
				var spot := Vector3(cx,y,FRONT+.155-setback)
				HareInteriors.pane(panes,Transform3D(Basis.IDENTITY,spot),Vector2(.81,tall-.06),[.37,0.,0.,.81][k])
			else:
				panel(cx,y,.80,tall-.06,"8f8d86",.150,.012)
			for side: float in [-1.,1.]:
				panel(cx+side*.415,y,.036,tall,"c9cccd",.165,.03)
		for side: float in [-1.,1.]:
			panel(7.50,y+side*tall*.5,3.50,.045,"c9cccd",.165,.05)
	# 골함석. 볕을 받는 마루와 그늘진 골이 번갈아 선다.
	for j in 94:
		panel(4.43+.063*j,6.72,.022,7.32,"656e7d",.024,.02)
		panel(4.455+.063*j,6.72,.020,7.32,"8c96a7",.032,.02)
	panel(10.02,3.72,.07,.09,"5f6367",.12,.14)
	setback = FLOWER_WALL
	# 꽃집 위층: 폭이 넓은 흰 비닐 널. 이음마다 아랫단이 조금 들린다.
	panel(1.52,8.80,5.80,10.12,"fafaf6",.02)
	for j in 37:
		piece(Vector3(1.52,3.92+.27*j,FRONT+.052-setback),Vector3(5.80,.268,.012),"f0f0ec",Basis(Vector3.RIGHT,-.045))
	for x: float in [-1.40,4.44]:
		panel(x,8.80,.07,10.12,"e1e1dc",.05,.09)
	for j in 3:
		var y := 6.0+3.*j
		panel(1.50,y,3.62,1.98,"b6babd",.07)
		for k in 4:
			var cx := 1.50+3.5*((k+.5)/4.-.5)
			HareInteriors.pane(panes,Transform3D(Basis.IDENTITY,Vector3(cx,y,FRONT+.105+.018*(k%2)-setback)),Vector2(.80,1.82),fposmod(.29+.31*k+.17*j,1.))
			panel(cx-.4375,y,.045,1.9,"c9cccd",.125,.05)
		panel(1.50,y-.96,3.72,.06,"b6babd",.13,.18)
		# 창을 덮은 가는 살 난간
		for h: float in [-1.42,-1.30,-.32]:
			panel(1.50,y+h,3.86,.028,"6f757a",.42,.028)
		for k in 34:
			panel(-.40+.1152*k,y-.86,.016,1.12,"6f757a",.42,.016)
		for x: float in [-.42,3.42]:
			for h: float in [-1.36,-.32]:
				panel(x,y+h,.03,.03,"6f757a",.24,.38)
			span(Vector3(x,y+.55,FRONT+.06-setback),Vector3(x,y-.32,FRONT+.42-setback),.016,.016,"6f757a")
	store(1.56,5.15)
	# 꽃집과 옆집 경계의 양면 돌출 간판. 가게 안쪽이 아닌 길 양편에서 읽힌다.
	var blade := Vector3(-1.58,3.78,FRONT-setback+.83)
	piece(blade,Vector3(.17,2.55,.93),"e1e1dc")
	piece(blade+Vector3(0,0,-.475),Vector3(.18,2.57,.03),"a8573a")
	for side: float in [-1.,1.]:
		piece(blade+Vector3.RIGHT*.099*side,Vector3(.018,2.46,.88),"e3e0d7")
		for k in 4:
			letter("青凪花店"[k],blade+Vector3(.116*side,.81-.54*k,0),.42,"394c48",side*PI*.5)
	for dy: float in [-1.,1.]:
		piece(blade+Vector3(0,dy,-.65),Vector3(.09,.085,.52),"623c31")
	setback = 0.
	var white := preload("res://world/districts/west/WhiteShop.gd").new()
	add_child(white)
	white.build(PackedVector2Array(),timber)
	# 흰 책방의 벽, 문턱과 디딤대 앞은 옛 걸음 경계를 그대로 쓴다.
	for line: Array in [[-20.525,.29,-12.975],[-18.65,.82,-13.37],[-14.71,1.14,-12.67]]:
		boundary(line[0],FRONT+line[1],line[2],FRONT+line[1])
	# 골목 안쪽 목재 옆벽과 돌턱 앞 충돌선. 전주 앞 보행선은 비운다.
	panel(-20.54,1.27,.028,3.8,"49382f",-3.2,6.42)
	boundary(-22.16,-3.78,-20.52,-3.93)
	little_shrine()
	boundary(-12.68,FRONT+.55,-11.62,FRONT+.55)

# N357. 두 집 사이의 작은 사당. 녹청이 낀 동판 지붕, 세월에 검어진 널, 앞에 깎은 돌기둥과 분홍 소화기 함.
func little_shrine() -> void:
	const X := -12.21
	panel(X,.84,1.06,1.66,"2b2420",-.64)
	panel(X,.06,1.10,.13,"6a655a",-.10,1.02)
	for side: float in [-1.,1.]:
		# 옆벽 널 다섯 장. 끝이 조금씩 어긋난다.
		for k in 5:
			piece(Vector3(X+side*.505,.90+.006*(k%3),FRONT-.52+.135*k),Vector3(.026,1.60-.03*(k%2),.128),["5d4335","4e382d","66493a"][k%3])
		panel(X+side*.47,.87,.075,1.62,"4a362c",.09,.075)
	# 앞을 가린 널 두 장과 문틀
	for k in 2:
		panel(X+.30+.105*k,.90,.10,1.50,["6a4c3b","58402f"][k],.105,.024)
	panel(X,1.60,1.0,.085,"4a362c",.09,.085)
	# 두 단 선반과 제물
	for y: float in [.62,1.06]:
		panel(X-.10,y,.76,.045,"6e5747",-.22,.52)
	panel(X-.12,1.155,.58,.14,"8f887a",-.24,.30)
	var bits := {}
	for j in 3:
		tube(bits,Vector3(X-.32+.20*j,1.27,FRONT-.10),.026+.006*(j%2),.09,["e3e1d8","8a9a94","d9d4c6"][j])
	for side: float in [-1.,1.]:
		tube(bits,Vector3(X-.10+.27*side,1.17,FRONT-.03),.030,.17,"c9c6bb")
		plant("fern",Vector3(X-.10+.27*side,1.25,FRONT-.03),.15,side*1.3)
	tube(bits,Vector3(X-.12,.70,FRONT-.12),.075,.06,"7a756a")
	finish_tubes(bits,14)
	# 지붕: 동판을 한 자 폭으로 접어 이었다. 위는 붉은 녹, 처마로 갈수록 풀빛 녹청.
	var tilt := Basis(Vector3.RIGHT,.50)
	var middle := Vector3(X-.02,2.06,FRONT-.06)
	for row in 4:
		for k in 5:
			var tone := Color("5c4335").lerp(Color("5f6140"),clampf(row/3.-.12+.20*sin(k*2.3+row*1.7),0.,1.))
			piece(middle+tilt*Vector3(-.56+.28*k+(.05 if row%2 else -.05),.004*row,-.48+.32*row),Vector3(.276,.014,.318),tone.to_html(false),tilt*Basis(Vector3.RIGHT,-.014))
	piece(middle+tilt*Vector3(0,-.035,0),Vector3(1.40,.045,1.27),"3d3029",tilt)
	piece(middle+tilt*Vector3(0,-.030,.64),Vector3(1.44,.045,.03),"5a5c3e",tilt)
	for k in 7:
		piece(middle+tilt*Vector3(-.60+.20*k,-.075,.30),Vector3(.04,.045,.62),"4a3a30",tilt)
	for side: float in [-1.,1.]:
		panel(X+side*.50,1.72,.07,.46,"4a362c",.09,.075)
	# 지붕 뒤로 고개를 내민 둥근 떨기와 흰 물받이
	var shrub := HareStreetProps.new()
	add_child(shrub)
	shrub.put("hill_dry_bush",Transform3D(Basis(Vector3.UP,.4).scaled(Vector3(.62,.62,.5)),Vector3(X+.12,2.42,FRONT-.95)))
	shrub.finish()
	panel(X+.05,2.40,1.15,.05,"e1e1dc",-.62,.07)
	# 분홍 소화기 함
	panel(X+.40,.86,.25,.60,"9c4a5c",.21,.17)
	panel(X+.40,.86,.215,.555,"a35467",.30,.012)
	panel(X+.325,.80,.022,.075,"6d4650",.312,.014)
	for k in 3:
		letter("消火器"[k],Vector3(X+.425,1.05-.105*k,FRONT+.312),.085,"f3e3e4")
	# 깎은 돌기둥: 받침, 몸, 물이 고이는 윗돌
	panel(X-.02,.05,.42,.12,"625d53",.40,.40)
	piece(Vector3(X-.02,.37,FRONT+.42),Vector3(.235,.56,.225),"5a554b",Basis(Vector3.UP,.05))
	piece(Vector3(X-.02,.735,FRONT+.42),Vector3(.275,.17,.25),"625c50",Basis(Vector3.UP,.05))
	for side: float in [-1.,1.]:
		piece(Vector3(X-.02+.095*side,.845,FRONT+.42),Vector3(.085,.07,.235),"5e584d",Basis(Vector3.UP,.05))

# N344. 315도 셔터 모서리와 45도 흰 벽 사이 4면. 옹벽 뒤는 추정.
static func shutter_outline() -> PackedVector2Array:
	var shape := PackedVector2Array()
	for v: Vector2 in [Vector2(4.39,-4.60),Vector2(10.34,-4.60),Vector2(10.34,-14.6),Vector2(4.39,-14.6)]:
		var pos := Vector2(ORIGIN.x,ORIGIN.z)+v.rotated(-.25)
		shape.append(Vector2(pos.x,-pos.y))
	return shape

## 주차장 오른쪽 흰 집의 옆벽. N344 의 0도와 45도, N338 의 270도 사진이 만나는 자리로 비스듬히 세운다.
func white_flank() -> void:
	const A := Vector2(19.4,-15.8)
	const B := Vector2(21.17,-5.86)
	var along := Vector3(B.x-A.x,0,B.y-A.y)
	var long := along.length()
	var way := along/long
	# 벽 바깥은 주차장 쪽이다. 지붕은 뒤에서 앞으로 오르고 가운데에 옥탑이 솟는다.
	var turn := Basis(way,Vector3.UP,way.cross(Vector3.UP))
	if turn.z.x>0.:
		turn = Basis(-way,Vector3.UP,(-way).cross(Vector3.UP))
	var spot := func(s: float,y: float,out: float) -> Vector3:
		return Vector3(A.x,y,A.y)+way*(s*long)+turn.z*out
	const TOPS := [[0.,9.9],[.45,11.25],[.4501,13.0],[.76,13.0],[.7601,11.2],[1.,11.2]]
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(a: Vector3,b: Vector3,c: Vector3,d: Vector3,normal: Vector3) -> void:
		var order := [a,b,c,a,c,d]
		if (b-a).cross(c-a).dot(normal)>0.:
			order = [a,c,b,a,d,c]
		for v: Vector3 in order:
			skin.set_normal(normal)
			skin.add_vertex(v)
	for k in TOPS.size()-1:
		var p: Array = TOPS[k]
		var q: Array = TOPS[k+1]
		quad.call(spot.call(p[0],-.4,0.),spot.call(q[0],-.4,0.),spot.call(q[0],q[1],0.),spot.call(p[0],p[1],0.),turn.z)
		var up: Vector3 = Vector3.UP if q[0]-p[0]>.01 else way*(-1. if q[1]>p[1] else 1.)
		quad.call(spot.call(p[0],p[1],0.),spot.call(q[0],q[1],0.),spot.call(q[0],q[1],-3.4),spot.call(p[0],p[1],-3.4),up)
	for s: float in [0.,1.]:
		var h := 9.9 if s==0. else 11.2
		quad.call(spot.call(s,-.4,0.),spot.call(s,-.4,-3.4 if s==0. else -.25),spot.call(s,h,-3.4 if s==0. else -.25),spot.call(s,h,0.),way*(1. if s==1. else -1.))
	var wall := MeshInstance3D.new()
	wall.name = "WhiteFlank"
	wall.mesh = skin.commit()
	wall.material_override = part_material("e2e2de")
	add_child(wall)
	# 아래 절반은 매끈하고 위쪽만 가로 널 이음이 보인다.
	for j in 14:
		var y := 4.50+.50*j
		var from := 0. if y<9.9 else (.45*(y-9.9)/1.35 if y<11.2 else .45)
		var to := 1. if y<11.2 else .76
		if y<12.95:
			piece(spot.call((from+to)*.5,y,.004),Vector3((to-from)*long,.012,.010),"9d9e9c",turn)
	for hole: Array in [[.32,7.9,.42,.98],[.70,8.12,.52,1.06]]:
		piece(spot.call(hole[0],hole[1],.02),Vector3(hole[2]+.12,hole[3]+.12,.06),"a7a7a1",turn)
		piece(spot.call(hole[0],hole[1],.052),Vector3(hole[2],hole[3],.02),GLASS,turn)
	# 옥상에 남은 쇠틀
	for k in 6:
		span(spot.call(.76,12.85,-.4*k-.1),spot.call(1.,12.25,-.4*k-.1),.05,.07,"d6d7d4")
	span(spot.call(1.,11.2,-.1),spot.call(1.,12.3,-.1),.06,.06,"d6d7d4")
	span(spot.call(1.,12.25,-.05),spot.call(1.,12.25,-2.15),.06,.08,"d6d7d4")

## 그물 위에 드러난 막돌 석축. 돌을 하나씩 쌓는다.
func rough_wall() -> void:
	var line := []
	for k in 6:
		var p := to_global(Vector3(20.6-2.05*k,0,-15.52+.05*sin(k*2.)))
		line.append(Vector2(p.x,-p.z))
	line.reverse()
	var carved := preload("res://world/districts/east/CarvedWall.gd")
	var face := carved.new(line,line.map(func(_p: Vector2) -> float: return 9.15),line.map(func(_p: Vector2) -> float: return 12.75),-1.,.22,3441,.30)
	face.tones = carved.SHRINE_GRANITE
	face.mud = Color(.40,.37,.30)
	face.mortar = .6
	face.snug = true
	face.shade = Vector2(.80,1.02)
	face.ragged = .010
	face.chip = .018
	face.rubble(.30,.22,[],.010,.034)
	face.backing()
	var stones := MeshInstance3D.new()
	stones.name = "LotStones"
	stones.mesh = face.mesh()
	add_child(stones)
	stones.global_transform = Transform3D.IDENTITY
	# 동쪽 석축과 같은 돌결을 빌려 쓴다.
	var mason := preload("res://world/districts/east/GateStone.gd").new()
	stones.material_override = mason.grit_skin(.42,1.5,.12,.70)
	mason.free()

static func parking_floor(flat: Vector2) -> float:
	var local := (flat-Vector2(ORIGIN.x,ORIGIN.z)).rotated(.25)
	if local.x<10.36 or local.x>(21.9 if local.y> -4.10 else 21.2) or local.y< -14.87 or local.y> -2.84:
		return -INF
	if local.y> -4.10:
		return ORIGIN.y+.184-.16*(local.y+3.48)
	return ORIGIN.y+.521-.043*(local.y+9.54)

func north_parking() -> void:
	for i in 10:
		piece(Vector3(10.385,5.,-5.54-i*.92),Vector3(.011,10.42,.013),"cbcfcf")
	piece(Vector3(10.41,6.8,-12.39),Vector3(.11,1.23,1.39),"acada8")
	piece(Vector3(10.49,6.8,-12.39),Vector3(.06,1.06,1.21),GLASS)
	for k in 3:
		plant("kaki",Vector3(11.4+k*2.6,8.67,-17.),1.42-.09*k,1.51*k)
	piece(Vector3(10.32,4.86,-9.60),Vector3(.12,11.4,10.02),"fafaf6")
	white_flank()
	setback = 1.96
	boundary(10.36,FRONT+.29-GREY_WALL,10.36,-14.87)
	boundary(19.52,-14.87,21.17,-5.83)
	boundary(21.17,-5.83,23.94,-5.83)
	boundary(10.36,-14.87,19.52,-14.87)
	var grade := Basis(Vector3.RIGHT,.043)
	piece(Vector3(15.48,.401,-9.54),Vector3(10.24,.24,10.91),"lot",grade)
	for k in 3:
		piece(Vector3(12.67+2.3*k,.602,-11.25),Vector3(.089,.012,5.46),"c1c0b6",grade)
	for j in 8:
		piece(Vector3(10.94+j*1.15,.76,-14.03),Vector3(.57,.134,.18),"aaa9a3",grade)
	# 제본소 옆 모서리까지 이어진 바닥과 낮은 콘크리트 턱
	piece(Vector3(20.86,.264,-4.98),Vector3(.56,.24,1.80),"lot",grade)
	piece(Vector3(21.19,.20,-4.98),Vector3(.11,.42,1.80),"989692",grade)
	var car := preload("res://world/roads/KeiVan.gd").new()
	add_child(car)
	car.build(Color("292b3c"))
	car.transform = Transform3D(grade*Basis(Vector3.UP,PI).scaled(Vector3(1.,.85,1.)),Vector3(18.42,.636,-12.18))
	boundary(17.64,-10.45,19.21,-10.45)
	boundary(17.64,-10.45,17.64,-13.92)
	boundary(17.64,-13.92,19.21,-13.92)
	piece(Vector3(16.12,.091,-3.48),Vector3(11.54,.186,1.29),"apron",Basis(Vector3.RIGHT,.16))
	# 제본소 앞으로 스러지는 끝
	piece(Vector3(22.13,.005,-3.48),Vector3(.62,.18,1.29),"apron",Basis(Vector3.RIGHT,.16)*Basis(Vector3.BACK,-.30))
	for j in 18:
		piece(Vector3(10.69+.64*j,.205+.001*j,-3.55),Vector3(.630,.056,.59),"2f2321" if j<4 else "5e2520",Basis(Vector3.RIGHT,.16))
		if j>5 and j%2==0:
			piece(Vector3(10.37+.64*j,.2345+.001*j,-3.62),Vector3(.045,.004,.15),"231d1b",Basis(Vector3.RIGHT,.16))
	piece(Vector3(15.47,2.99,-15.26),Vector3(10.3,6.18,.55),"net_wall")
	for j in 8:
		var x := 10.67+1.31*j
		var y := 6.04+.14*sin(2.2*j)
		span(Vector3(x,y,-14.93),Vector3(x+1.31,6.04+.14*sin(2.2*(j+1)),-14.93),.065,.08,"345044")
		for k in 6:
			plant("fern",Vector3(x+.18*sin(k*1.7),y-.21*k,-14.9),.19+.08*cos(j+k),k*1.2)
	piece(Vector3(15.47,7.62,-16.24),Vector3(10.27,3.5,.38),"57564e")
	rough_wall()
	# 그물 앞을 타고 내려온 홈통 둘
	for x: float in [14.72,14.92]:
		piece(Vector3(x,3.15,-14.93),Vector3(.085,5.5,.07),"3a4a42")
	for k in 19:
		var x := 10.39+k*.56
		plant("shrub",Vector3(x,8.81+.6*sin(k),-15.55),1.22+.32*sin(4.*k),k*1.5)
		if k%3==0:
			plant("kaki",Vector3(x,8.58,-16.3),1.06+.19*cos(k),k*1.7)
	setback = 0.

func store(x: float,w: float) -> void:
	shop_front(x,w)
	const BROWN := "5a4e4c"
	panel(x,3.30,5.74,.86,BROWN,.38,.34)
	panel(x,3.755,5.82,.075,"4a4340",.37,.60)
	panel(x,3.70,5.78,.03,"6f6462",.37,.56)
	for j in 40:
		panel(x+(j-19.5)*.144,3.28,.010,.80,"463b38",.552,.006)
	for side: float in [-1.,1.]:
		panel(x+side*2.64,1.52,.46,3.0,BROWN,.32,.46)
		for j in 3:
			panel(x+side*2.64+.144*(j-1),1.50,.010,2.9,"463b38",.552,.006)
	# 타일을 붙인 한 단. 앞면은 길로 곧게 떨어진다.
	panel(x,.085,5.70,.34,"655a50",.34,.62)
	for i in 23:
		panel(x+(i-11)*.247,.258,.240,.010,["71665b","6a5f55","776c60"][i%3],.52,.24)
		for j in 3:
			panel(x+(i-11)*.247+.06*(j%2),.205-.088*j,.240,.082,["6a5e53","71655a","62574d"][(i*2+j)%3],.655,.014)
	var jars := {}
	for j in 9:
		var px := x+(-1.8+.2*j if j<5 else 1.2+.22*(j-5))
		var rad := .085+.03*absf(sin(j*2.1))
		var spot := Vector3(px,.263+rad,FRONT+.50+.05*(j%3)-setback)
		tube(jars,spot,rad,rad*2.,"e6e3da" if j%4==0 else "a8623f")
		plant("shrub" if j%2 else "fern",spot+Vector3.UP*rad,.24+.06*sin(j*1.9),j*1.1)
	finish_tubes(jars)
	letter("青凪花店",Vector3(x+.2,3.44,FRONT+.565-setback),.20,"8a7c76")
	boundary(x-2.85,FRONT+.74-setback,x+2.85,FRONT+.74-setback)
	# 볕에 바랜 줄무늬 천 차양. 벽 쪽이 높고 앞자락은 물결로 늘어진다.
	var slope := Basis(Vector3.RIGHT,.60)
	for j in 38:
		var cx := x+(j-18.5)*.130
		var tone := Color("4a8096").lerp(Color("a3bcc2"),(.36 if j%2 else .10)+.22*absf(sin(j*2.7))).to_html(false)
		piece(Vector3(cx,2.90,FRONT+.80-setback),Vector3(.131,.012,.62),"cloth_"+tone,slope)
		for k in 4:
			var u := (k-1.5)*.0325
			var ring := fposmod((j+(k+.5)/4.)*.5,1.)-.5
			var drop := .06+.085*sqrt(maxf(0.,1.-4.*ring*ring))
			panel(cx+u,2.735-drop*.5,.0328,drop,"cloth_"+tone,1.06,.010)
	piece(Vector3(x,2.73,FRONT+1.045-setback),Vector3(4.96,.028,.028),"b6babd")
	for side: float in [-1.,1.]:
		span(Vector3(x+side*2.44,2.30,FRONT+.56-setback),Vector3(x+side*2.46,2.73,FRONT+1.04-setback),.02,.02,"b6babd")

func shop_front(x: float,w: float) -> void:
	var gw := w-.39
	# 유리 바로 뒤의 화초는 가까이서 보이므로 모형이고, 그 뒤로 깊은 가게가 보인다.
	HareInteriors.shop(panes,Transform3D(Basis.IDENTITY,Vector3(x,1.39,FRONT+.066-setback)),Vector2(gw,2.27),"florist")
	panel(x,2.705,gw,.36,"343834",.04)
	var gear := HareStreetProps.new()
	add_child(gear)
	var clay := Color("a5583a").srgb_to_linear().to_html(false)
	# [이름, 가운데에서 잰 자리, 크기]. 여닫는 가운데 두 짝 앞은 비운다. 진열칸이 얕아 앞뒤로만 납작하게 줄인다.
	var pots := [["pot_shrub",-1.98,1.12],["pot_camellia",-1.62,1.20],["pot_aloe",-1.30,.86],["pot_shrub",-1.02,.80],["pot_geranium",-.76,.78],
			["pot_geranium",.80,.86],["pot_camellia",1.08,.94],["pot_sansevieria",1.38,1.05],["pot_shrub",1.68,.98],["pot_aloe",2.0,.90]]
	for k in pots.size():
		var item: Array = pots[k]
		var grow: float = item[2]
		gear.put(item[0],Transform3D(Basis.from_scale(Vector3(grow,grow,grow*.40))*Basis(Vector3.UP,k*1.7),Vector3(x+item[1],.30,FRONT+.212-setback)),clay)
	gear.finish()
	for dx: float in [-1.7,-.55,.7,1.8]:
		plant("shrub",Vector3(x+dx,.26,FRONT+.22-setback),.38+.062*sin(dx*3.),dx*2.)
	panel(x,1.38,gw-.08,2.18,"glass_shop",.358,.013)
	for side: float in [-1.,1.]:
		panel(x+side*.092,1.26,.028,.45,"bcbfbb",.466,.037)
	var alu := "dddeda"
	for i in 5:
		panel(x+(gw-.07)*(i/4.-.5),1.39,.1 if i==2 else .07,2.27,alu,.39,.06)
	for y: float in [.29,2.49]:
		panel(x,y,gw,.07,alu,.39,.06)

# N350. 꽃집 계단 양 끝. 왼쪽엔 흰 긴 화분, 전봇대 쪽엔 토분 몇 개와 파란 양동이를 모아 둔다.
func flower_step() -> void:
	var gear := HareStreetProps.new()
	add_child(gear)
	var clay := Color("a5583a").srgb_to_linear().to_html(false)
	piece(Vector3(-1.28,.10,-3.98),Vector3(.74,.19,.25),"e6e4dc")
	piece(Vector3(-1.28,.20,-3.98),Vector3(.79,.03,.30),"efede6")
	piece(Vector3(-1.28,.214,-3.98),Vector3(.71,.012,.225),"453a30")
	for k in 6:
		plant("fern" if k%3 else "shrub",Vector3(-1.56+.11*k,.20,-3.98+.04*sin(k*2.)),.20+.05*sin(k*1.9),k*1.7)
	# 사진의 흰 화분에는 보랏빛 이삭 꽃이 몇 대 올라와 있다.
	var spikes: Array[Transform3D] = []
	for k in 3:
		spikes.append(Transform3D(Basis(Vector3.UP,k*2.1).scaled(Vector3.ONE*(.40+.05*(k%2))),Vector3(-1.50+.23*k,.20,-3.99)))
	HareFlowers.scatter(self,"sage",spikes,40.,5.,14.,2)
	var pots := [["pot_jade",3.62,-3.86],["pot_shrub",3.92,-3.74],["pot_geranium",4.86,-3.72],["pot_shrub",5.08,-3.86],["pot_sansevieria",4.72,-3.98]]
	for k in pots.size():
		var item: Array = pots[k]
		gear.put(item[0],Transform3D(Basis(Vector3.UP,k*1.9).scaled(Vector3.ONE*(.82+.06*(k%3))),Vector3(item[1],.006*item[1]+.012,item[2])),clay)
	gear.put("bucket",Transform3D(Basis(Vector3.UP,.7),Vector3(4.24,.04,-3.78)),Color("5f9fc4").srgb_to_linear().to_html(false))
	gear.finish()
	boundary(-1.66,-3.86,-.9,-3.86)
	boundary(3.48,-3.70,5.22,-3.70)

func plant(kind: String,at: Vector3,size: float,turn: float) -> void:
	var q := to_global(at)
	beds.append([kind,q.x,q.y,q.z,size,turn])

# 지하도 입구와 동쪽 선로 사이의 완만한 굽이.
func verge(x: float) -> float:
	return 3.24-.019*x+1.90*smoothstep(-5.,0.,x)*(1.-smoothstep(7.,13.,x))

# N344~N359. 사진처럼 바구니 달린 동네 자전거에 짐받이가 큰 것, 어린이 의자를 얹은 것, 일자 손잡이가 섞인다.
const RIDES := ["bike_city","mouth_bike_dark","bike_city_turn","mouth_bike_basket","bike_city","mouth_bike_old","bike_sport","bike_city_turn","mouth_bike_dark_turn","mouth_bike_dark","bike_city","mouth_bike_dark_turn"]
const PAINTS := ["1b1e22","2a2f35","1c2742","8fa0ae","24272b","b4babc","8f2a2c","5f2430","9a9fa2","23262b","c9cccb","2e3338","1d2230"]
func bicycles(places := [],angles := [],_colors := [],_rises := PackedFloat32Array()) -> void:
	var gear := HareStreetProps.new()
	add_child(gear)
	var dice := RandomNumberGenerator.new()
	dice.seed = 344
	for i in places.size():
		var pick := dice.randi()%RIDES.size()
		# 받침다리로 세운 자전거는 대개 왼쪽으로 기울고, 줄도 간격도 맞지 않는다.
		var lean := Basis(Vector3.RIGHT,.045*sin(i*2.9)+.035*sin(i*1.3+1.))
		var turn := Basis(Vector3.UP,PI*.5+angles[i]+.10*sin(i*4.7)+.07*sin(i*1.9))
		var at: Vector3 = places[i]+Vector3(0,0,.10*sin(i*3.3)+.05*sin(i*1.7))
		# 어린이 의자를 단 것은 줄 전체에서 두 대뿐이다.
		gear.put("school_bike_child" if i in [9,41] else RIDES[pick],Transform3D(turn*lean,at),Color(PAINTS[dice.randi()%PAINTS.size()]).srgb_to_linear().to_html(false))
	gear.finish()

func rail_edge() -> void:
	var places := []
	var angles := []
	for j in 93:
		var x := -22.+.478*j+.085*sin(j*2.3)+.05*sin(j*5.1)
		# 기존 지하도 계단 진입부를 비운다.
		if x> -11. and x< -6.8 or j in [0,1,58,65,69,71,74,75,77,80,81,82,84,86,89,90]:
			continue
		if absf(x+6.65)<.4 or absf(x+20.8)<.49 or absf(x+5.3)<.47:
			continue
		var z := maxf(2.28,verge(x)-1.05)+.053*sin(j*1.37)
		if j in [73,76,79,83]:
			continue
		if x>11.:
			z = 2.25-.087*(x-11.)+.07*sin(j*1.37)
		if absf(x-.5)<.97:
			z -= .39
		var at := Vector3(x,.006*x+.018,z)
		places.append(at)
		angles.append(PI+.116*sin(j*2.7))
		var run := Basis(Vector3.UP,angles[-1])*Vector3.BACK*.9
		boundary(x-run.x,z-run.z,x+run.x,z+run.z)
	# N338. 128.45m에서 꺾이는 선로 경계를 따라 자전거 바퀴를 안쪽에 둔다.
	for j in 15:
		var wx := 124.74+j*.653
		var wz := -34.01-(wx-128.45)*(.323 if wx<128.45 else .435)
		var h := 3.415+.005*(wx-128.)
		var foot := to_local(Vector3(wx,h,wz))
		if j in [0,3,4,10,13]:
			continue
		var center := foot+Vector3(-.12,0,-1.03+.058*sin(j))
		var turn := PI+.12+.21*sin(j*1.9)
		places.append(center)
		angles.append(turn)
		var edge := Basis(Vector3.UP,turn)*Vector3.BACK*.87
		boundary(center.x-edge.x,center.z-edge.z,center.x+edge.x,center.z+edge.z)
	# 제본소 앞 스쿠터
	var parked: PackedVector3Array = preload("res://world/districts/station/PaperToys.gd").parked
	for j in range(0,parked.size(),2):
		var from := to_local(parked[j])
		var to := to_local(parked[j+1])
		boundary(from.x,from.z,to.x,to.z)
	# 줄무늬 전주와 의자 앞.
	var post := to_local(Vector3(125.923,3.43,-41.771))
	boundary(post.x-.13,post.z,post.x+.13,post.z)
	var bench := to_local(Vector3(126.84,3.43,-42.11))
	boundary(bench.x-.79,bench.z+.07,bench.x+.79,bench.z-.07)
	# 낮은 창고 뒤 비탈의 수관. 옆 계단과 차고는 비운다.
	for j in 5:
		var tree := Vector3(126.5+1.12*j,3.87+.09*j,-50.7-.37*j)
		plant("kaki" if j%2 else "kusu",to_local(tree),.60+.057*cos(j*2.),j*1.92)
	# N335에서 보이는 자전거 셋과 배전함. 동쪽은 소화전 앞을 비운다.
	for wx: float in [134.62,135.84,137.22,143.31,146.87,147.63,148.4,149.15]:
		var wz := -34.01-(wx-128.45)*.433
		var loc := to_local(Vector3(wx,3.46+(wx-136.)*.009,wz-1.01))
		var yaw := PI+.34+.18*sin(wx*3.)
		places.append(loc)
		angles.append(yaw)
		var axis := Basis(Vector3.UP,yaw)*Vector3.BACK*.87
		boundary(loc.x-axis.x,loc.z-axis.z,loc.x+axis.x,loc.z+axis.z)
	rail_weeds()
	fence_vines()
	var electric := to_local(Vector3(135.67,4.63,-36.84))
	piece(electric,Vector3(.48,.53,.31),"c5c4bb")
	piece(electric+Vector3.UP*.289,Vector3(.55,.046,.37),"b7b7b5")
	for dx: float in [-.14,.14]:
		piece(electric+Vector3(dx,-.68,0),Vector3(.04,.94,.04),SASH)
	# N318에서 인쇄소 모퉁이에 겹쳐 보이는 콘크리트 전주.
	var shop_post := to_local(Vector3(151.07,3.64,-51.71))
	var column := {}
	tube(column,shop_post+Vector3.UP*4.41,.135,9.01,"afa897")
	for h: float in [.33,.64,3.91,4.73,6.13]:
		tube(column,shop_post+Vector3.UP*h,.151,.064,"55524e")
	piece(shop_post+Vector3(.16,4.65,0),Vector3(.28,.72,.32),"9a958a")
	# N311 사진관 동쪽 전선 끝과 둥근 교통 표지 둘.
	var studio_post := to_local(Vector3(173.54,3.8,-62.88))
	tube(column,studio_post+Vector3.UP*4.08,.132,8.31,"a7a49a")
	for h: float in [.39,.64,5.32,5.67,6.02,6.37]:
		tube(column,studio_post+Vector3.UP*h,.146,.059,"534f46")
	road_signs(column,studio_post+Vector3.UP*3.58,Basis(Vector3.UP,-.78),.157)
	# N318. 전철 기둥에 겹쳐 단 속도와 주차 금지 표지. 다다미 가게 쪽을 본다.
	road_signs(column,to_local(Vector3(152.9,8.0,-43.65)),Basis(Vector3.UP,2.55),.20)
	boundary(studio_post.x-.13,studio_post.z,studio_post.x+.13,studio_post.z)
	finish_tubes(column,20)
	boundary(shop_post.x-.134,shop_post.z,shop_post.x+.134,shop_post.z)
	for j in 4:
		var start := shop_post+Vector3.UP*(5.32+.35*j)
		for k in 14:
			var u := (k+1)/14.
			var end := shop_post.lerp(studio_post,u)+Vector3.UP*(5.32+.35*j-2.21*u*(1.-u))
			span(start,end,.021,.021,"373533")
			start = end
	# 북쪽 선로를 따라 낮은 풀과 자전거가 이어진다.
	for j in 68:
		var wx := 150.4+.234*j
		var wz := -43.05-.533*(wx-150.4)
		var foot := to_local(Vector3(wx,3.59+.007*(wx-150.),wz))
		plant("fern",foot,.33+.17*sin(j),j*2.1)
		if j%3==0:
			plant("shrub",foot+Vector3.UP*.22,.24+.1*sin(j*.4),j*.52)
		if j not in [5,12,40]:
			continue
		var bike := foot+Vector3(-.32,.05,-1.12)
		var yaw := PI+.57+.22*sin(j*1.3)
		places.append(bike)
		angles.append(yaw)
		var axis := Basis(Vector3.UP,yaw)*Vector3.BACK*.86
		boundary(bike.x-axis.x,bike.z-axis.z,bike.x+axis.x,bike.z+axis.z)
	studio_rail(places,angles)
	crossing_marker()
	corner_shop()
	# N326 남쪽 철망의 적색 소화전 표지.
	var hydrant := to_local(Vector3(144.23,3.55,-41.15))
	var signs := {}
	tube(signs,hydrant+Vector3.UP*2.13,.024,4.36,"7a4238")
	var face := hydrant+Vector3(0,4.18,-.046)
	var sign_basis := Basis(Vector3.UP,.58)
	for layer in ["ecebe3","aa3b2e"]:
		var outer: bool = layer=="ecebe3"
		tube(signs,Vector3.ZERO,.355 if outer else .309,.030 if outer else .028,layer,0.,PI*.5)
		signs[layer][0] = Transform3D(sign_basis,face-sign_basis.z*(0. if outer else .006))*signs[layer][0]
	letter("消火栓",face-sign_basis.z*.024,.185,"f6f2e8",PI+.58)
	finish_tubes(signs,28)
	boundary(hydrant.x-.055,hydrant.z,hydrant.x+.055,hydrant.z)
	letter("35",to_local(Vector3(152.72,6.45,-43.56)),.30,"191715",-PI*.5-.25)
	# N326 찻집 화분. 양쪽 문 앞은 비워 둔다.
	var planter := to_local(Vector3(144.69,4.02,-49.51))
	for j in 5:
		plant("fern",planter+Vector3(-.64+.21*j,-.13,.11),.2+.04*(j%3),j*2.)
	boundary(planter.x-.59,planter.z+.38,planter.x+.59,planter.z+.24)
	bicycles(places,angles,["242632","333634","542e32","223448","616264"])
	var pipes := {}
	for j in 119:
		var x := -22.+j*.29
		if x> -11. and x< -6.8:
			continue
		var base := Vector3(x,.006*x,verge(x)-.12+.07*sin(j*2.3))
		for stem in 6:
			var tip := base+Vector3(.13*cos(j+stem),.17+.23*absf(sin(j*1.9+stem)),.09*sin(stem))
			piece((tip+base)*.5,Vector3(.018,tip.distance_to(base),.009),"a8976a" if stem%3 else "8a7b55",Basis(Quaternion(Vector3.UP,base.direction_to(tip))))
	var straw := PackedVector3Array()
	for j in 232:
		var x := -23.5+j*.15
		if x> -11.2 and x< -6.6:
			continue
		straw.append(Vector3(x,.006*x,verge(x)+.02))
	var grass := preload("res://world/districts/west/DryVerge.gd").new()
	add_child(grass)
	grass.build(straw)
	# 화분: 나무 받침 위 색 화분 넷, 표지판 서쪽의 적갈색 화분 하나.
	piece(Vector3(.5,.1,FENCE_Z-.35),Vector3(1.4,.2,.42),"76664f")
	for i in 4:
		var pot := Vector3(.02+.32*i,.31,FENCE_Z-.35)
		piece(pot,Vector3(.22,.22,.22),["3d6a94","a3463b","4b7a55","b9b4a6"][i])
		plant("shrub" if i%2 else "fern",pot+Vector3.UP*.11,.17+.05*sin(i*1.7),i*2.4)
	piece(Vector3(-5.3,.12,verge(-5.3)-.3),Vector3(.6,.3,.28),"a5644a")
	plant("shrub",Vector3(-5.3,.27,verge(-5.3)-.3),.36,1.1)
	boundary(-.2,FENCE_Z-.56,1.2,FENCE_Z-.56)
	boundary(-5.6,verge(-5.3)-.44,-5.,verge(-5.3)-.44)
	piece(Vector3(-20.8,.39,3.51),Vector3(.56,1.06,.32),"d7d8d6")
	piece(Vector3(-20.8,.95,3.51),Vector3(.61,.06,.36),CREAM)
	piece(Vector3(-20.8,.45,3.34),Vector3(.03,.85,.025),SASH)
	boundary(-21.08,3.33,-20.52,3.33)
	# 굽이 바로 앞 작은 안내판은 철망 안쪽으로 붙인다.
	tube(pipes,Vector3(-22.15,3.12,3.45),.067,6.94,"725c48")
	piece(Vector3(-24.,.73,3.64),Vector3(.78,.56,.06),"c7b190")
	letter("月極",Vector3(-24.,.75,3.6),.154,"49392c",PI)
	boundary(-24.4,3.55,-23.6,3.55)
	boundary(-22.24,3.38,-22.06,3.38)
	# 주차장 모서리 변압기와 처진 전선.
	var mast := Vector3(-40.,0,3.53)
	tube(pipes,mast+Vector3.UP*6.37,.156,13.36,POST)
	boundary(-40.16,3.38,-39.84,3.38)
	for side: float in [-1.,1.]:
		tube(pipes,mast+Vector3(0,8.96,.49*side),.28,.93,"626765")
		piece(mast+Vector3(0,8.42,.36*side),Vector3(.31,.12,.83),SASH)
		piece(mast+Vector3(0,11.91+side*.62,0),Vector3(.14,.14,2.28),SASH)
	for j in 2:
		var disc := mast+Vector3(.19,4.82-.72*j,0)
		tube(pipes,disc,.314,.075,"96403a",PI*.5)
		tube(pipes,disc+Vector3.RIGHT*.043,.267,.016,"305579" if j else "e3ded3",PI*.5)
	for j in 4:
		var start := mast+Vector3(0,11.40+1.24*(j%2),-.86+.54*j)
		var end := Vector3(-22.15,6.44-j*.22,3.45)
		var prev := start
		for k in range(1,13):
			var t := k/12.
			var pt := start.lerp(end,t)-Vector3.UP*2.46*t*(1.-t)
			span(prev,pt,.029,.029,"333134")
			prev = pt
	var corner := post
	for j in 3:
		var a := Vector3(4.53,7.91-.41*j,-3.31)
		var b := corner+Vector3.UP*(5.4+.22*j)
		tube(pipes,b,.127,.068,SASH)
		for k in 12:
			var t := k/12.
			var u := (k+1)/12.
			span(a.lerp(b,t)-Vector3.UP*2.18*t*(1.-t),a.lerp(b,u)-Vector3.UP*2.18*u*(1.-u),.032,.032,"252529")
	var poles := [Vector3(-21.04,-.16,-2.89),Vector3(4.53,.03,-3.31),
			Vector3(-6.65,-.04,4.27),Vector3(17.,.08,4.14)]
	for i in poles.size():
		var p: Vector3 = poles[i]
		var lift := 2.86 if i==2 else 0.
		if i==1:
			# N347. 꽃집 모퉁이는 공용 콘크리트 전봇대. 완금이 길을 가로지르게 돌려 세운다.
			var gear := HareStreetProps.new()
			add_child(gear)
			gear.put("pole",Transform3D(Basis(Vector3.UP,-PI*.5),p-Vector3.UP*.03))
			gear.finish()
			boundary(p.x-.12,p.z,p.x+.12,p.z)
			for line in 4:
				var arm := p+Vector3(0,8.71,[-.56,-.32,.32,.56][line])
				hang(arm,poles[0]+Vector3(0,8.53-line*.48,line*.36-.56),.78,.021)
			continue
		tube(pipes,p+Vector3.UP*(4.5+lift*.5),.124,9.44+lift,"7b746a" if i==2 else POST)
		boundary(p.x-.09,p.z,p.x+.09,p.z)
		for h: float in [1.01,2.15,5.76,6.31,8.56]:
			tube(pipes,p+Vector3.UP*(h+lift if h>5. else h),.134,.052,"45494a")
		piece(p+Vector3.UP*(8.4+lift),Vector3(.079,.08,1.64),SASH)
		if i==0:
			tube(pipes,p+Vector3.UP*.96,.137,.69,"d6ad48")
			for k in 8:
				var turn := k*PI*.25
				piece(p+Vector3(.137*sin(turn),.96,.137*cos(turn)),Vector3(.051,.71,.014),"282823",Basis(Vector3.UP,turn))
		if i==2:
			station_post(p,pipes)
		if i!=3:
			continue
		for line in 4:
			var old := p
			for k in 13:
				var t := k/12.
				var q := p.lerp(poles[i-1],t)+Vector3(0,8.53+2.86*t-line*.48-3.1*t*(1.-t),line*.36-.56)
				if k>0:
					span(old,q,.021,.021,"26282b")
				old=q
	# 역 서쪽 자전거 줄 끝의 그물, 함과 선로 너머 주차면.
	for j in 25:
		var x := -23.59+.048*j
		var sag := .075*sin(j*PI/24.)
		piece(Vector3(x,.724-sag,3.56),Vector3(.022,.66,.019),"389e83")
		for h in 6:
			piece(Vector3(x,.42+.123*h-sag,3.55),Vector3(.05,.024,.018),"59ae92")
	var board := Vector3(-3.14,1.84,verge(-3.14)-.08)
	for dx: float in [-.25,.25]:
		tube(pipes,Vector3(board.x+dx,1.08,board.z+.03),.028,2.49,"9a5a32")
	piece(board,Vector3(.83,.69,.048),"rust_sign")
	# N357. 길 가운데 네모난 철판. 둘레를 거친 시멘트로 메웠다.
	var cover := Vector3(-10.35,-.050,-1.25)
	piece(cover,Vector3(1.30,.035,1.30),"25283a")
	for side: float in [-1.,1.]:
		for k in 6:
			var along := -.60+.24*k
			var wide := .10+.022*sin(k*2.7+side)
			piece(cover+Vector3((.65+wide*.5)*side,.004,along),Vector3(wide,.030,.245),"635f56")
			piece(cover+Vector3(along,.004,(.65+wide*.5)*side),Vector3(.245,.030,wide),"635f56")
	for k in 4:
		piece(cover+Vector3(.42*(1 if k%2 else -1),.0185,.42*(1 if k>1 else -1)),Vector3(.045,.002,.045),"23252b")
	finish_tubes(pipes)

## 기둥에 위아래로 단 둥근 표지 둘. top 은 위 표지의 가운데 높이, away 는 기둥 가운데에서 떨어진 거리다.
func road_signs(column: Dictionary,top: Vector3,facing: Basis,away: float) -> void:
	for j in 2:
		var middle := top-Vector3.UP*.72*j+facing.z*away
		for color in ["aa473a","dedcd4" if j==0 else "364d72"]:
			var rim: bool = color=="aa473a"
			tube(column,Vector3.ZERO,.307 if rim else .256,.044 if rim else .015,color,0.,PI*.5)
			column[color][-1] = Transform3D(facing,middle+facing.z*(0. if rim else .032))*column[color][-1]
		if j==0:
			letter("30",middle+facing.z*.047,.226,"34425b",facing.get_euler().y,38.)
		else:
			piece(middle+facing.z*.047,Vector3(.055,.535,.018),"aa473a",facing*Basis(Vector3.BACK,.74))

# N347·N350. 역 쪽 전봇대. 아래는 흰 칠에 빈 안내지를 감았고, 위에는 흰 변압기 함과 가로등, 겹 완금이 달린다.
func station_post(p: Vector3,pipes: Dictionary) -> void:
	tube(pipes,p+Vector3.UP*1.12,.131,2.24,"d5d3cb")
	tube(pipes,p+Vector3.UP*1.78,.1335,.94,"e4e3dc")
	for h: float in [1.31,2.25]:
		tube(pipes,p+Vector3.UP*h,.136,.022,"9aa08f")
	for k in 5:  # 발판 볼트
		var turn := k*PI
		piece(p+Vector3(.17*cos(turn),3.2+.45*k,0),Vector3(.13,.018,.018),"55585a")
	# 변압기 함과 고정쇠
	var box := p+Vector3(-.40,5.75,-.12)
	piece(box,Vector3(.40,.62,.34),"dcdcd6")
	piece(box+Vector3.UP*.33,Vector3(.45,.035,.39),"c4c4bd")
	piece(box+Vector3(0,-.02,-.176),Vector3(.33,.50,.012),"cfcfc8")
	for dy: float in [-.21,.21]:
		piece(p+Vector3(-.15,5.75+dy,-.05),Vector3(.18,.05,.07),"5d6062")
	for k in 2:
		tube(pipes,box+Vector3(-.09+.18*k,-.37,0),.02,.13,"2c2d2e")
	# 가로등
	piece(p+Vector3(-.36,4.62,-.10),Vector3(.62,.035,.035),"8b8f90",Basis(Vector3.BACK,-.35))
	piece(p+Vector3(-.80,4.77,-.10),Vector3(.52,.075,.19),"d9dad6",Basis(Vector3.BACK,-.22))
	piece(p+Vector3(-.80,4.73,-.10),Vector3(.44,.03,.15),"f1efe2",Basis(Vector3.BACK,-.22))
	# 길을 따라 멀어지는 고압선 넷, 길 건너 집들로 갈라지는 굵기가 다른 통신선과 인입선(N350)
	for k in 4:
		hang(p+Vector3(-.15,11.43,-1.0+.53*k),Vector3(-40.,12.45-.62*(k%2),2.6+.55*k),.9,.017)
	for k in 3:
		hang(p+Vector3(-.12,7.72-.34*k,-.05),Vector3(-21.04,7.55-.30*k,-2.89),.7+.16*k,[.034,.022,.026][k])
	hang(p+Vector3(0,8.45,-.1),Vector3(-15.2,6.15,-3.95),.55,.019)
	hang(p+Vector3(0,8.20,-.1),Vector3(-3.4,8.9,-5.2),.42,.016)
	hang(p+Vector3(0,7.95,-.1),Vector3(4.53,7.9,-3.31),.95,.038)
	hang(p+Vector3(0,7.62,-.1),Vector3(4.53,7.2,-3.31),1.15,.020)
	tube(pipes,p+Vector3(-.17,7.45,-.05),.055,.46,"2c2d2e")
	# 겹 완금과 애자, 늘어진 인입선
	for dx: float in [-.15,.15]:
		piece(p+Vector3(dx,11.25,-.2),Vector3(.07,.08,1.9),"a7a9a6")
	for k in 4:
		for dx: float in [-.15,.15]:
			var foot := p+Vector3(dx,11.25,-1.0+.53*k)
			tube(pipes,foot+Vector3.UP*.10,.045,.13,"dfe0da")
			tube(pipes,foot+Vector3.UP*.17,.026,.05,"dfe0da")
	for k in 3:
		var from := p+Vector3(.12,10.9-.3*k,-.3+.2*k)
		var to := box+Vector3(-.09+.09*k,.35,0)
		var old := from
		for n in range(1,10):
			var u := n/9.
			var q := from.lerp(to,u)+Vector3(.10*sin(u*PI),-.35*sin(u*PI),-.12*sin(u*PI))
			span(old,q,.016,.016,"26282b")
			old = q

func hang(a: Vector3,b: Vector3,sag: float,thick: float) -> void:
	var n := clampi(ceili(a.distance_to(b)/1.6),8,24)
	var old := a
	for k in n:
		var t := (k+1.)/n
		var q := a.lerp(b,t)-Vector3.UP*4.*sag*t*(1.-t)
		span(old,q,thick,thick,"26282b")
		old = q

# 역 뒤 저층부와 옥탑. 선로에서 보이는 면 외의 깊이와 뒷면은 추정.
func skyline() -> void:
	# 서쪽 굽이 너머의 흰 부속동. 철망과 선로 사이 빈터 뒤에 둔다.
	var shed := to_local(Vector3(62.,2.89,-12.82))
	var axes_shed := basis.inverse()*Basis(Vector3.UP,.07)
	piece(shed+Vector3.UP*1.6,Vector3(6.4,3.42,2.88),"dfdeda",axes_shed)
	piece(shed+Vector3.UP*3.34,Vector3(6.66,.18,3.11),"b7b9b8",axes_shed)
	for k in 3:
		var opening := shed+axes_shed*Vector3(-2.+k*2.,1.8,-1.47)
		piece(opening,Vector3(1.55,1.06,.08),"8a8d89",axes_shed)
		piece(opening-axes_shed.z*.05,Vector3(1.43,.95,.05),"4e5659",axes_shed)
	for house in [[37.8,35.2,16.4,6,"806d64"],[88.,46.,13.,4,"b7ac9d"]]:
		var floors: int = house[3]
		var w: float = house[2]
		var level_h := 3.03
		var h := floors*level_h
		var base := to_local(Vector3(house[0],2.6,house[1]))
		var axes := basis.inverse()
		piece(base+Vector3.UP*h*.5,Vector3(w,h,9.),house[4],axes)
		piece(base+Vector3.UP*h,Vector3(w+.36,.28,9.34),CREAM,axes)
		if house[0]==37.8:
			# 서쪽 굽이에서 옆면의 발코니까지 보인다.
			for k in floors:
				var floor_at := base+Vector3.UP*(k*3.03+.48)
				piece(floor_at-axes.z*4.94,Vector3(w+.24,.18,1.1),"b7aa98",axes)
				piece(floor_at-axes.z*5.39+Vector3.UP*.57,Vector3(w+.16,.97,.11),"99867b",axes)
				piece(floor_at+axes.x*(w*.5+.24),Vector3(.74,.18,9.61),"b7aa98",axes)
				for j in 3:
					piece(floor_at+axes.x*(w*.5+.018)+axes.z*(j-1)*2.6+Vector3.UP*1.44,Vector3(.06,1.29,1.51),GLASS,axes)
		for level in floors:
			var mid := base+Vector3.UP*(level_h*(level+.58))-axes.z*4.56
			piece(mid-Vector3.UP*.86,Vector3(w+.08,.13,.43),"77685c",axes)
			for j in 3:
				piece(mid-axes.x*(w*.5+.03)+axes.z*(1.4+2.76*j),Vector3(.097,1.61,1.27),GLASS,axes)
			for j in 8:
				piece(mid+axes.x*(j-3.5)*w/8.,Vector3(w*.087,level_h*.49,.068),GLASS,axes)

static func canopy(p: Vector3,extent: Vector3) -> Vector3:
	# 능선 산책길의 벚나무 세 그루. 가지 밑으로 지나갈 수 있게 높이고 옆으로는 좁힌다.
	if p.x>59. and p.x<69. and p.z< -226. and p.z> -228. and p.y>89.:
		return extent*(Vector3(.90,1.62,.90) if p.x<66. else Vector3(.94,1.46,.94))
	# N312. 화단과 꽃집 옆의 줄기는 원래 경계에 두고 처마 아래로 낮춘다.
	if p.distance_squared_to(Vector3(201.362,2.86,-32.866))<.01 or p.distance_squared_to(Vector3(212.,2.85,-46.))<.01:
		return extent*Vector3(.31,.22,.31)
	# 역 정원 산책로와 줄기는 유지하고 철길 사이로 보이는 수관만 낮춘다.
	if p.distance_squared_to(Vector3(163.,2.85,-34.))<.01 or p.distance_squared_to(Vector3(174.,2.85,-32.))<.01:
		return extent*Vector3(.46,.39,.46)
	if p.x>50. and p.x<66. and p.z> -12. and p.z<16. and p.y<4.6:
		return extent*Vector3(.51,.41,.51)
	if p.x>150. and p.x<168. and p.z> -27. and p.z< -17. and p.y<4.6:
		return extent*Vector3(.52,.42,.52)
	if p.x>87. and p.x<151. and p.z> -8. and p.z<27. and p.y<4.6:
		return extent*Vector3(.38,.30,.38)
	return extent

static func mesh_fence(rail: HareStructure,a: Vector3,b: Vector3) -> bool:
	if a.x<56. or b.x>149. or (a.x>90. and (a.z> -23. or b.z> -23.)):
		return false
	netting(rail,a,b)
	return true

static func netting(rail: HareStructure,a: Vector3,b: Vector3) -> void:
	rail.piece(a+Vector3.UP*.58,Vector3(.057,1.25,.057),POST)
	for h: float in [.09,1.12]:
		rail.span(a+Vector3.UP*h,b+Vector3.UP*h,.036,.036,POST)
	# 기둥 양쪽에서 잘리는 철사도 원래 대각선의 기울기를 유지한다.
	var length := a.distance_to(b)
	var axis := a.direction_to(b)
	for i in range(-5,ceili(length*10.)):
		var origin := i*.1
		var left := maxf(0.,origin)
		var right := minf(length,origin+.54)
		if right-left<.002:
			continue
		for slope: float in [-1.9,1.9]:
			var start := a+axis*left+Vector3.UP*(.605+slope*(left-origin-.27))
			var end := a+axis*right+Vector3.UP*(.605+slope*(right-origin-.27))
			rail.span(start,end,.007,.007,"777a74")

## 철망을 타고 오른 마른 덩굴과 발치의 콘크리트 턱(N326 H180, N335 H180).
## 소화전 바로 서쪽만 잎이 남아 있고 더 서쪽은 갈색 줄기만 성기게 걸려 있다.
func fence_vines() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 326
	var twig := CylinderMesh.new()
	twig.top_radius = .3
	twig.bottom_radius = .5
	twig.height = 1.
	twig.radial_segments = 4
	twig.rings = 1
	var places: Array[Transform3D] = []
	var tints: Array[Color] = []
	for k in 3400:
		var wx := luck.randf_range(126.5,144.)
		var leafy := smoothstep(137.6,139.2,wx)
		var clump := .5+.5*sin(wx*2.3+1.1)*sin(wx*.9)
		if luck.randf()>lerpf(.12+.5*clump*clump,.95,leafy):
			continue
		var line := -34.01-(wx-128.45)*(.323 if wx<128.45 else .433)
		var y := 3.41+(wx-136.)*.009+luck.randf_range(.12,1.26)
		var at := to_local(Vector3(wx,y,line+luck.randf_range(-.07,.07)))
		var turn := Basis(Vector3.UP,luck.randf_range(-.5,.5))*Basis(Vector3.BACK,luck.randf_range(-1.35,1.35))*Basis(Vector3.RIGHT,luck.randf_range(-.35,.35))
		var thick := luck.randf_range(.006,.013)
		places.append(Transform3D(turn*Basis.from_scale(Vector3(thick,luck.randf_range(.16,.46),thick)),at))
		tints.append(Color("6b5039").lerp(Color("8d7355"),luck.randf()))
		if luck.randf()<.03*leafy:
			plant("shrub",at+Vector3(0,-.06,-.03),luck.randf_range(.09,.17),luck.randf()*TAU)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = twig
	batch.instance_count = places.size()
	for i in places.size():
		batch.set_instance_transform(i,places[i])
		batch.set_instance_color(i,tints[i])
	var bark := StandardMaterial3D.new()
	bark.vertex_color_use_as_albedo = true
	bark.vertex_color_is_srgb = true
	bark.roughness = .95
	var node := MultiMeshInstance3D.new()
	node.name = "FenceVines"
	node.multimesh = batch
	node.material_override = bark
	node.visibility_range_end = 60.
	add_child(node)
	for run: Array in [[118.,128.45],[128.45,150.4],[150.4,166.]]:
		var ends := []
		for x: float in run:
			var z := -34.01-(x-128.45)*(.323 if x<128.45 else .433)
			if x>150.4:
				z = -43.05-.533*(x-150.4)
			ends.append(to_local(Vector3(x,3.44+.0085*(x-128.),z-.20)))
		span(ends[0],ends[1],.10,.07,"777984")

# N338~N318. 철망 밑에서 길 안쪽까지 우거진 초록 풀. 선로 쪽이 크고 길 쪽은 낮게 눕는다.
func rail_weeds() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 338
	var tall: Array[Transform3D] = []
	var low: Array[Transform3D] = []
	for j in 4200:
		var x := luck.randf_range(118.,175.5)
		# 군데군데 성기고 무성한 곳이 갈린다.
		var lush := .5+.32*sin(x*1.27+.6)+.18*sin(x*3.1)
		if luck.randf()>.45+.55*lush:
			continue
		var z := -34.01-(x-128.45)*(.323 if x<128.45 else .433)
		if x>150.4:
			z = -43.05-.533*(x-150.4)
		if x>166.:
			z = -51.51-.616*(x-166.)
		# 앞줄은 길 가장자리, 뒷줄은 철망 너머 자갈밭 앞까지 퍼진다.
		var out := luck.randf_range(-.12,.55) if j%5<2 else luck.randf_range(.35,2.3)
		var y := 3.40+.0085*(x-128.)-(.05*out if out>.35 else 0.)
		var big := out>-.05 and luck.randf()<.66
		var size := luck.randf_range(1.7,3.3)*(.7+.6*lush) if big else luck.randf_range(1.,2.)
		if out<.45:
			size *= .68
		# 길 쪽 풀은 바깥으로 기운다.
		var lean := Basis(Vector3.RIGHT,luck.randf_range(-.12,.10)-(.16 if out<0. else 0.))
		var place := Transform3D((lean*Basis(Vector3.UP,luck.randf()*TAU)).scaled(Vector3.ONE*size),to_local(Vector3(x,y-.02,z+out)))
		(tall if big else low).append(place)
	if HareScans.ready(["curb_weeds"]):
		HareScans.scatter(self,"curb_weeds",tall,55.,9.,"768f4c",[5,6,7,9],.02,1)
		HareScans.scatter(self,"curb_weeds",low,40.,7.,"728c4a",HareSow.HERBS,.012,1)
		return
	for kind: String in ["tuft","herb"]:
		var spots: Array[Transform3D] = tall if kind=="tuft" else low
		for look in 3:
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = HareSow.plant_shape(kind,look,2)
			var mine := range(look,spots.size(),3)
			batch.instance_count = mine.size()
			for i in mine.size():
				batch.set_instance_transform(i,spots[mine[i]])
			var node := MultiMeshInstance3D.new()
			node.multimesh = batch
			node.visibility_range_end = 45.
			add_child(node)

# N311. 사진관 맞은편에만 자전거를 모으고 서쪽 철골 앞은 비운다.
func studio_rail(places: Array,angles: Array) -> void:
	for j in 14:
		var wx := 162.29+.556*j+.038*sin(3.7*j)
		var wz := -50.07-.57*(wx-162.29)+.12*cos(j*2.3)
		var at := to_local(Vector3(wx,3.714+.006*(wx-162.),wz))
		var yaw := PI+.28+.145*sin(j*1.7)
		places.append(at)
		angles.append(yaw)
		var axis := Basis(Vector3.UP,yaw)*Vector3.BACK*.87
		boundary(at.x-axis.x,at.z-axis.z,at.x+axis.x,at.z+axis.z)
	# 두 짝 철제함과 그 둘레. 앞 모서리까지 보행 경계를 맞춘다.
	var cabinet := to_local(Vector3(171.39,3.77,-54.76))
	var axes := Basis(Vector3.UP,PI+.42)
	HareStreetProps.attach(self,[["steel_cabinet",Transform3D(axes,cabinet)]])
	for side: float in [-1.,1.]:
		var a := cabinet+axes*Vector3(.59,0,.31*side)
		var b := cabinet+axes*Vector3(-.59,0,.31*side)
		boundary(a.x,a.z,b.x,b.z)
		var c := cabinet+axes*Vector3(.59*side,0,.31)
		var d := cabinet+axes*Vector3(.59*side,0,-.31)
		boundary(c.x,c.z,d.x,d.z)
	var last_bike := to_local(Vector3(170.08,3.78,-54.86))
	places.append(last_bike)
	angles.append(PI+.29)
	var wheel := Basis(Vector3.UP,.29)*Vector3.BACK*.86
	boundary(last_bike.x-wheel.x,last_bike.z-wheel.z,last_bike.x+wheel.x,last_bike.z+wheel.z)
	var net := to_local(Vector3(173.56,3.79,-56.21))
	var tilt := Basis(Vector3.UP,PI+.32)
	# 철망 앞의 속 비치는 봉투 더미와, 철망에서 늘어뜨려 덮은 녹색 그물
	HareStreetProps.attach(self,[
		["trash_net",Transform3D(tilt*Basis(Vector3.UP,.12),net+tilt*Vector3(-.36,-.02,.10))],
		["trash_net",Transform3D(tilt*Basis(Vector3.UP,PI-.2).scaled(Vector3(.94,1.1,.9)),net+tilt*Vector3(.62,-.02,-.02))]])
	var drape := SurfaceTool.new()
	drape.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fold := func(i: int,j: int) -> Vector3:
		var u := i/22.
		var v := j/12.
		var slack := .10*sin(u*17.+v*3.)*v+.05*sin(u*41.)*v
		return Vector3(lerpf(-1.06,1.32,u)+.05*sin(v*9.),
				maxf(.015,lerpf(1.02-.30*sin(u*PI),.40+.11*sin(u*13.),smoothstep(0.,.62,v))*(1.-smoothstep(.66,1.,v))+slack*.4),-.62+1.36*v+slack)
	for i in 22:
		for j in 12:
			for q: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				drape.add_vertex(fold.call(i+q.x,j+q.y))
	drape.index()
	drape.generate_normals()
	var green := ShaderMaterial.new()
	green.shader = preload("res://shaders/LineMesh.gdshader")
	green.set_shader_parameter("paint",Vector3(.03,.24,.15))
	green.set_shader_parameter("cell",.045)
	green.set_shader_parameter("gauge",2.6)
	var sheet := MeshInstance3D.new()
	sheet.name = "BagNet"
	sheet.mesh = drape.commit()
	sheet.material_override = green
	sheet.transform = Transform3D(tilt,net)
	sheet.visibility_range_end = 42.
	add_child(sheet)
	for depth: float in [-.48,0.,.48]:
		var left := net+tilt*Vector3(-.81,0,depth)
		var right := net+tilt*Vector3(1.11,0,depth)
		boundary(left.x,left.z,right.x,right.z)
	var post := to_local(Vector3(169.53,3.77,-54.26))
	var pipes := {}
	tube(pipes,post+Vector3.UP*2.39,.047,4.85,"848580")
	boundary(post.x-.05,post.z,post.x+.05,post.z)
	var sign_axes := Basis(Vector3.UP,PI+1.04)
	var board := post+sign_axes*Vector3(-.407,1.537,.048)
	piece(board+sign_axes.y*.273,Vector3(.799,.394,.025),"eeede5",sign_axes)
	piece(board-sign_axes.y*.232,Vector3(.799,.536,.025),"dfded7",sign_axes)
	letter("自転車置場",board+sign_axes*Vector3(0,-.096,.019),.079,"2b465b",PI+1.04,28.)
	for j in 6:
		piece(board+sign_axes*Vector3(-.034,-.191-.047*j,.017),Vector3(.61+.056*sin(j),.012,.009),"656462",sign_axes)
	# 자전거 표식
	for side: float in [-1.,1.]:
		for j in 16:
			var t := TAU*j/16.
			var hub := board+sign_axes*Vector3(.174*side,.241,.018)
			piece(hub+sign_axes*Vector3(.096*cos(t),.096*sin(t),0),Vector3(.016,.041,.014),"305278",sign_axes*Basis(Vector3.BACK,t))
	for seg: Vector4 in [Vector4(-.25,.38,-.13,.59),Vector4(-.13,.59,.05,.38),Vector4(.05,.38,-.25,.38),Vector4(.05,.38,.16,.6),Vector4(.16,.6,.25,.38),Vector4(.16,.6,-.13,.59)]:
		span(board+sign_axes*Vector3(.69*seg.x,.69*seg.y-.022,.019),board+sign_axes*Vector3(.69*seg.z,.69*seg.w-.022,.019),.019,.019,"305278")
	finish_tubes(pipes,16)
	for j in 55:
		var wx := 166.+j*.182
		var foot := to_local(Vector3(wx,3.72,-51.51-.616*(wx-166.)))
		plant("fern",foot,.31+.15*cos(j),j*1.48)

# N308. 기존 선로 경계 안쪽에만 망을 둔다. 정지 표지는 railway/Crossing.gd 가 세운다.
func crossing_marker() -> void:
	for j in 5:
		var a := Vector3(173.54,3.8,-56.01)+Vector3(1.505,.006,-.924)*j
		var b := a+Vector3(1.505,.006,-.924)
		for k in 3:
			var at := a.lerp(b,.15+.31*k)
			plant("fern",to_local(at+Vector3(0,-.035,-.14)),.97+.29*sin(j*3.+k),j+k*.81)
	# N326~N311. 역 쪽 철망을 건널목까지 잇는다. 다다미 가게 건너편부터는 선로 쪽으로 물러선다.
	var line := PackedVector3Array()
	for p: Vector2 in RAIL_POSTS:
		line.append(to_local(Vector3(p.x,3.60+.0075*(p.x-150.),p.y)))
	for i in line.size()-1:
		netting(self,line[i],line[i+1])

const RAIL_POSTS := [Vector2(149.1,-42.8),Vector2(151.2,-43.05),Vector2(153.3,-44.0),Vector2(155.4,-45.05),Vector2(157.4,-46.0),Vector2(159.35,-46.9),
	Vector2(161.27,-47.65),Vector2(163.1,-48.4),Vector2(164.9,-49.2),Vector2(166.6,-50.05),Vector2(168.24,-51.03),Vector2(169.8,-52.22),
	Vector2(171.42,-53.4),Vector2(172.98,-54.65),Vector2(174.56,-55.8),Vector2(176.15,-57.),Vector2(177.74,-58.14),Vector2(179.32,-59.4),Vector2(180.9,-60.6)]

# B2388의 앞면 왼쪽 기둥과 돌출된 상인방. 실내는 추정하지 않는다.
func corner_shop() -> void:
	var origin := to_local(Vector3(179.23,4.4,-70.59))
	var yaw := atan2(3.37,5.39)-rotation.y
	var face := Basis(Vector3.UP,yaw)
	# 앞 화단 폭 안에서 위로 갈수록 좁아지는 관목과 줄기.
	var root := origin+face*Vector3(3.36,-.26,.69)
	span(root,root+Vector3.UP*2.58,.078,.083,"544333")
	for j in 7:
		plant("shrub",root+Vector3(.09*sin(j*3.),.52+.328*j,.085*cos(j*2.)),1.37-.137*j,j*2.27)
	for x: float in [.53,3.15,5.93]:
		var width := 1.06 if x<1. else .72
		piece(origin+face*Vector3(x,4.11,.18),Vector3(width,3.11,.48),"eee7d9",face)
		piece(origin+face*Vector3(x,5.69,.18),Vector3(width+.065,.075,.54),"8e7c67",face)
	piece(origin+face*Vector3(3.18,5.38,.09),Vector3(6.42,.41,.54),"d3bda0",face)
	for j in 3:
		letter("汐文堂"[j],origin+face*Vector3(.53,4.94-j*.81,.446),.69,"422d25",yaw,48.)
	letter("文具",origin+face*Vector3(.53,2.91,.446),.225,"604c44",yaw,40.)
	# N312 역광의 위층은 간판보다 뒤에 있다. 옆 박공과 맞닿는 깊이는 추정.
	var upper := origin+face*Vector3(3.11,6.1,-2.39)
	piece(upper,Vector3(5.82,2.71,3.47),"916c56",face)
	piece(upper+Vector3.UP*1.37,Vector3(6.59,.145,4.72),"494644",face)
	piece(upper+Vector3.UP*1.26,Vector3(6.48,.106,4.61),"655344",face)
	for i in 4:
		var sash := upper+face*Vector3(-2.03+i*1.17,.39,1.764)
		piece(sash,Vector3(1.15,1.19,.097),"54423b",face)
		piece(sash+face.z*.057,Vector3(1.035,1.06,.039),"63676a" if i!=1 else "ad9b88",face)
		piece(sash+face.z*.09,Vector3(.042,1.07,.041),"524139",face)
	for i in 9:
		piece(upper+face*Vector3(-2.74+.691*i,1.16,2.025),Vector3(.065,.105,.61),"4b3830",face)
	# 1층 입구 위의 녹색 천막은 옆길과 화단 사이만 덮는다.
	piece(origin+face*Vector3(2.63,2.19,.479),Vector3(2.32,.089,1.013),"39765a",face*Basis(Vector3.RIGHT,.22))
	piece(origin+face*Vector3(2.63,1.976,.957),Vector3(2.33,.234,.055),"2f614b",face)
