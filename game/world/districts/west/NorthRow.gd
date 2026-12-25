extends "res://world/districts/station/CycleYard.gd"
## 역 북쪽 지상 길. X는 선로를 따라 동쪽, Z는 승강장 쪽.
const ORIGIN := Vector3(102.1,3.27,-29.6)
const FRONT := -4.08
const CREAM := "e3ded3"
const SASH := "55504b"
const GLASS := "384850"
const POST := "858781"
const FENCE_Z := 5.14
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
	"painted":["55504b","626c78","3c3230","413734","463b38","c4bfb9","e1e1dc","544f48","859698","534d49","383a3b","b6babd","a7a59b","e3e0d7","494644","655344","dddeda"],
	"old_wood":["49382f","8b5a39"],
	"glazed":["54574c","636250","7d7967"],
	"brick":["a45346","96483b","916c56"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint=="net_wall" or tint=="lot":
		var material := ShaderMaterial.new()
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
uniform bool net;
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
	vec3 c=net?mix(vec3(.032,.066,.052),vec3(.14,.21,.17),smoothstep(.3,.69,wet)):vec3(.049,.05,.052);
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
		return material
	if tint=="glass_shop":
		var pane := StandardMaterial3D.new()
		pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pane.albedo_color = Color(.13,.16,.16,.20)
		pane.roughness = .18
		return pane
	if tint.begins_with("slat_"):
		var enamel := ShaderMaterial.new()
		enamel.shader = preload("res://shaders/NorthShutter.gdshader")
		enamel.set_shader_parameter("enamel",Color(tint.trim_prefix("slat_")))
		return enamel
	if tint=="washed_render" and scanned:
		# 벗겨진 회벽. 색은 N350·N357 사진에 맞추고 결은 스캔에서 가져온다.
		var wall := HareScans.wall("patched_plaster",4.3,"ab9a80","8b8f8b",Vector2(.50,.64))
		wall.set_shader_parameter("patchy",1.)
		wall.set_shader_parameter("grime",.36)
		return wall
	if tint=="rust_box":
		# 셔터 상자. 옅은 칠 위로 녹물이 세로로 흘렀다.
		var box := HareScans.wall("rust_panel",1.7,"b08d72","c4c1b8",Vector2(.12,.62))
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
	for item in [[-16.75,7.55,6.35,"e7e2d7"],[-6.51,9.74,10.1,"washed_render"],[1.39,6.01,13.85,"41332d"],[7.37,5.96,10.6,"7d8794"]]:
		var x: float = item[0]
		var w: float = item[1]
		var h: float = item[2]
		setback = 1.4 if x>5. else (1.24 if x> -12. else 0.)
		var depth := 6.42 if x< -12. or x> -2. else 4.98
		if x< -12.:
			panel(-17.95,4.76,5.15,3.18,item[3],-3.2,6.42)
			panel(-14.18,4.,2.39,2.03,"544f48",-4.5,3.74)
			panel(-14.18,5.06,2.45,.17,"353637",-4.5,4.28)
			h = 3.23
		panel(x,h*.5-.36,w,h+.72,item[3],.01-depth*.5,depth)
		panel(x,h,w+.12,.16,"534d49",.04,.26)
		boundary(x-w*.5,FRONT+.29-setback,x+w*.5,FRONT+.29-setback)
	setback = 0.
	north_parking()
	setback = 1.24
	shutter(-9.52,2.11,"a9a8a2")
	for j in 2:
		shutter(-7.29+2.1*j,2.04,"a6a6a2")
	panel(-7.32,2.91,6.62,.4,"rust_box" if scanned else "adaaa1",.33,.32)
	panel(-7.32,3.105,6.68,.022,"7d6350",.31,.40)
	for k in 0 if scanned else 17:
		var r := -11.18+fmod(k*3.672,6.9)
		panel(r,2.81,.034+.096*absf(sin(k)),.043+.086*absf(cos(k*4.)),"906449",.412)
	for i in 2:
		for j in 2:
			var x := -9.26+4.22*j
			if i==1:
				window(x,8.16,1.78,1.55,3)
			else:
				panel(x+.18,4.87,1.76,1.92,"8b5a39",.24)
				for k in 31:
					panel(x+.18,3.97+.06*k,1.77,.017,"6b4227",.27)
	var drains := {}
	tube(drains,Vector3(-11.18,4.94,FRONT-1.09),.052,10.04,"786a5b")
	for j in 8:
		tube(drains,Vector3(-11.18,.21+1.33*j,FRONT-1.09),.069,.059,SASH)
	finish_tubes(drains)
	panel(-6.97,-.038,8.71,.038,"54392f",.98,.37)
	# 셔터 밑 콘크리트 턱. 뒤에 묻힌 석축 윗돌까지 덮는다.
	panel(-7.68,.155,7.19,.40,"908a80",.32,.64)
	for j in 3:
		panel(-3.32,.09+j*.145,1.27,.145,"a19c92",.69-j*.21,.34)
	boundary(-4.,FRONT-.38,-2.68,FRONT-.38)
	window(-3.17,5.18,.74,.56,2)
	panel(-3.45,1.28,1.02,2.47,"767a77",.18)
	panel(-3.45,1.22,.88,2.21,"929fa4",.22)
	for k in 3:
		panel(-2.79,.98+.34*k,.17,.24,"4a4d4f",.21,.26)
	setback = 1.4
	shutter(8.16,3.91,"858990")
	for j in 48:
		panel(8.16,.13+.054*j,3.89,.009,"777984",.199,.008)
	# 문: 스테인리스 틀과 문짝. 셔터와 함께 오른쪽으로 옮김.
	panel(5.64,1.4,.98,2.91,"b6babd",.11)
	panel(5.67,1.26,.86,2.55,"c2c3c4",.15)
	panel(5.67,2.32,.78,.29,GLASS,.18)
	panel(5.67,.67,.44,.08,"656967",.18)
	panel(5.34,1.2,.039,.46,SASH,.2)
	panel(6.16,1.4,.12,2.91,"b6babd",.2)
	panel(10.22,1.4,.26,2.91,"898e92",.2,.12)
	panel(5.27,2.86,1.71,.23,"969aa2",.25,.31)
	window(7.96,5.3,3.91,1.5,4,.21)
	window(7.96,8.79,3.91,1.98,4)
	for j in 94:
		panel(4.43+.063*j,6.66,.017,7.14,"626c78",.078,.033)
	setback = 1.24
	panel(1.39,8.62,6.01,10.48,CREAM,.06)
	for j in 63:
		panel(1.39,3.48+.162*j,6.01,.012,"bfbab1",.095)
	for j in 3:
		window(1.19,6.08+3.*j,3.99,2.01,4)
		if j==0:
			balcony(1.19,4.24)
			panel(1.19,6.08,3.95,1.97,"859698",.177,.02)
			for k in 3:
				panel(.19+k,6.08,.042,1.97,CREAM,.21)
		else:
			panel(1.19,4.97+3.*j,4.4,.09,SASH,.23)
	store(1.32,4.84,true)
	# 꽃집과 옆집 경계의 양면 돌출 간판. 가게 안쪽이 아닌 길 양편에서 읽힌다.
	var blade := Vector3(-1.58,3.78,FRONT-setback+.83)
	piece(blade,Vector3(.19,2.55,.96),"754c39")
	for side: float in [-1.,1.]:
		piece(blade+Vector3.RIGHT*.099*side,Vector3(.018,2.46,.88),"e3e0d7")
		for k in 4:
			letter("青凪花店"[k],blade+Vector3(.116*side,.81-.54*k,0),.42,"394c48",side*PI*.5)
	for dy: float in [-1.,1.]:
		piece(blade+Vector3(0,dy,-.65),Vector3(.09,.085,.52),"623c31")
	setback = 0.
	store(-16.01,5.28,false)
	# 골목 안쪽 목재 옆벽과 돌턱 앞 충돌선. 전주 앞 보행선은 비운다.
	panel(-20.54,1.27,.028,3.8,"49382f",-3.2,6.42)
	boundary(-22.16,-3.78,-20.52,-3.93)
	# 서점 서쪽의 실외기와 계량기. 출입문 앞은 비운다.
	for sx: float in [-20.36,-19.76]:
		panel(sx,.073,.134,.46,"938c7d",.29,.412)
	panel(-20.06,.62,.83,.65,"d7d3c9",.29,.49)
	for k in 17:
		panel(-20.42+.044*k,.62,.016,.57,"898b80",.55)
	panel(-20.18,1.43,.31,.47,"a8a69e",.15,.18)
	panel(-20.18,1.51,.24,.13,"414744",.251)
	panel(-19.36,1.17,.51,2.23,"59463b",.09)
	for k in 11:
		panel(-19.57+.041*k,1.18,.024,2.18,"856550",.14)
	for j in 4:
		var pot := Vector3(-18.97+.36*j,.24,FRONT+.52)
		piece(pot,Vector3(.33,.49,.35),"deded6")
		plant("shrub",pot+Vector3.UP*(.51+.22*j),.42+.08*j,j*.87)
	for j in 14:
		plant("fern",Vector3(-18.94+j*.37,3.48+.19*sin(j),FRONT+.91),.35+.16*sin(j*3.3),j*1.6)
	for j in 64:
		panel(-20.48+j*.079,4.82,.016,2.82,"c4bfb9",.042)
	window(-17.23,4.57,3.32,1.44,1)
	for dx: float in [-1.15,1.15]:
		panel(-17.23+dx,4.57,.052,1.39,SASH,.21)
	panel(-16.68,3.27,7.39,.39,"e1e1dc",.38,.92)
	panel(-17.95,6.28,5.34,.23,"383a3b",.39,1.24)
	little_shrine()
	boundary(-12.68,FRONT+.55,-11.62,FRONT+.55)

# N357. 두 집 사이의 작은 사당. 녹청이 낀 동판 지붕, 세월에 검어진 널, 앞에 깎은 돌기둥과 분홍 소화기 함.
func little_shrine() -> void:
	const X := -12.21
	panel(X,.84,1.06,1.66,"2b2420",-.64)
	panel(X,.06,1.10,.13,"8f8a7e",-.10,1.02)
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
	var middle := Vector3(X+.02,1.92,FRONT-.05)
	for row in 4:
		for k in 5:
			var tone := Color("664334").lerp(Color("68704c"),clampf(row/3.+.16*sin(k*2.3+row*1.7),0.,1.))
			piece(middle+tilt*Vector3(-.56+.28*k+(.05 if row%2 else -.05),.004*row,-.48+.32*row),Vector3(.276,.014,.318),tone.to_html(false),tilt*Basis(Vector3.RIGHT,-.014))
	piece(middle+tilt*Vector3(0,-.035,0),Vector3(1.40,.045,1.27),"3d3029",tilt)
	piece(middle+tilt*Vector3(0,-.030,.64),Vector3(1.46,.07,.035),"5f7a55",tilt)
	for k in 7:
		piece(middle+tilt*Vector3(-.60+.20*k,-.075,.30),Vector3(.04,.045,.62),"4a3a30",tilt)
	# 분홍 소화기 함
	panel(X+.40,.86,.25,.60,"9c4a5c",.21,.17)
	panel(X+.40,.86,.215,.555,"a35467",.30,.012)
	panel(X+.325,.80,.022,.075,"6d4650",.312,.014)
	for k in 3:
		letter("消火器"[k],Vector3(X+.425,1.05-.105*k,FRONT+.312),.085,"f3e3e4")
	# 깎은 돌기둥: 받침, 몸, 물이 고이는 윗돌
	panel(X-.02,.05,.42,.12,"8d877b",.40,.40)
	piece(Vector3(X-.02,.37,FRONT+.42),Vector3(.235,.56,.225),"7a7466",Basis(Vector3.UP,.05))
	piece(Vector3(X-.02,.735,FRONT+.42),Vector3(.275,.17,.25),"847d6e",Basis(Vector3.UP,.05))
	for side: float in [-1.,1.]:
		piece(Vector3(X-.02+.095*side,.845,FRONT+.42),Vector3(.085,.07,.235),"807969",Basis(Vector3.UP,.05))

# N344. 315도 셔터 모서리와 45도 흰 벽 사이 4면. 옹벽 뒤는 추정.
static func shutter_outline() -> PackedVector2Array:
	var shape := PackedVector2Array()
	for v: Vector2 in [Vector2(4.39,-5.48),Vector2(10.34,-5.48),Vector2(10.34,-14.6),Vector2(4.39,-14.6)]:
		var pos := Vector2(ORIGIN.x,ORIGIN.z)+v.rotated(-.25)
		shape.append(Vector2(pos.x,-pos.y))
	return shape

static func parking_floor(flat: Vector2) -> float:
	var local := (flat-Vector2(ORIGIN.x,ORIGIN.z)).rotated(.25)
	if local.x<10.36 or local.x>19.38 or local.y< -14.87 or local.y> -2.84:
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
	piece(Vector3(10.32,4.86,-10.04),Vector3(.12,11.4,9.12),"fafaf6")
	piece(Vector3(21.67,5.96,-11.42),Vector3(4.58,13.28,8.78),"e2e2de")
	# N338 쪽 전면은 PaperToys에서 옆집과 같은 축으로 세운다.
	for j in 19:
		piece(Vector3(19.37,3.98+j*.45,-11.42),Vector3(.025,.014,8.75),"afafaa")
	for z: float in [-9.7,-13.71]:
		piece(Vector3(19.32,7.61,z),Vector3(.14,.9,.84),"a7a7a1")
		piece(Vector3(19.24,7.61,z),Vector3(.03,.73,.69),GLASS)
	for level in [7.4,10.15]:
		setback = 2.95
		window(22.26,level,2.7,1.66,3)
	setback = 1.96
	boundary(10.36,-5.19,10.36,-14.87)
	boundary(19.38,-14.87,19.38,-6.96)
	boundary(19.38,-6.96,20.6,-6.96)
	boundary(20.6,-6.96,20.6,-5.83)
	boundary(20.6,-5.83,23.94,-5.83)
	boundary(10.36,-14.87,19.38,-14.87)
	var grade := Basis(Vector3.RIGHT,.043)
	piece(Vector3(15.48,.401,-9.54),Vector3(10.24,.24,10.91),"lot",grade)
	for k in 3:
		piece(Vector3(12.67+2.3*k,.602,-11.25),Vector3(.089,.012,5.46),"c1c0b6",grade)
	for j in 8:
		piece(Vector3(10.94+j*1.15,.76,-14.03),Vector3(.57,.134,.18),"aaa9a3",grade)
	var car := preload("res://world/roads/KeiVan.gd").new()
	add_child(car)
	car.build(Color("292b3c"))
	car.transform = Transform3D(grade*Basis(Vector3.UP,PI).scaled(Vector3(1.,.85,1.)),Vector3(18.42,.636,-12.18))
	boundary(17.64,-10.45,19.21,-10.45)
	boundary(17.64,-10.45,17.64,-13.92)
	boundary(17.64,-13.92,19.21,-13.92)
	piece(Vector3(15.48,.091,-3.48),Vector3(10.24,.186,1.29),"lot",Basis(Vector3.RIGHT,.16))
	for j in 16:
		piece(Vector3(10.69+.64*j,.205+.001*j,-3.55),Vector3(.626,.056,.59),"a45346" if j%3 else "96483b",Basis(Vector3.RIGHT,.16))
	piece(Vector3(15.47,2.99,-15.26),Vector3(10.3,6.18,.55),"net_wall")
	for j in 8:
		var x := 10.67+1.31*j
		var y := 6.04+.14*sin(2.2*j)
		span(Vector3(x,y,-14.93),Vector3(x+1.31,6.04+.14*sin(2.2*(j+1)),-14.93),.065,.08,"345044")
		for k in 6:
			plant("fern",Vector3(x+.18*sin(k*1.7),y-.21*k,-14.9),.19+.08*cos(j+k),k*1.2)
	piece(Vector3(15.47,7.62,-16.04),Vector3(10.27,3.5,.38),"57564e")
	for j in 11:
		var start := 10.06+.31*sin(5.1*j)
		for k in 18:
			var w := .61+.1*sin(4.7*k+j)
			piece(Vector3(start+w*.5,6.21+j*.294,-15.61+.064*sin(k*j)),Vector3(w-.007,.31,.58),["636250","7d7967","54574c"][(k+2*j)%3],Basis(Vector3.BACK,.094*sin(k+j)))
			start += w
	for k in 19:
		var x := 10.39+k*.56
		plant("shrub",Vector3(x,8.81+.6*sin(k),-15.55),1.22+.32*sin(4.*k),k*1.5)
		if k%3==0:
			plant("kaki",Vector3(x,8.58,-16.3),1.06+.19*cos(k),k*1.7)
	setback = 0.

func store(x: float,w: float,blue: bool) -> void:
	if blue:
		shop_front(x,w)
		panel(x,.056,w+.5,.183,"6d584b",.81,.41)
		panel(x,3.38,w+1.14,.98,"3c3230",.38,.34)
		panel(x,3.9,w+1.18,.06,"4a4340",.37,.56)
		for j in 83:
			var tall := absi(j-41)>33
			panel(x+(j-41)*.066,1.98 if tall else 3.38,.021,3.74 if tall else .94,"413734",.56)
	else:
		# 흰 벽면. 가로 널 줄은 문과 작은 창 사이 좁은 기둥에만 둔다.
		panel(x+.12,1.24,5.84,2.5,"f0f0ec",.03)
		for j in 20:
			panel(x+1.49,.3+j*.11,.34,.01,"c9c9c3",.06)
		# 큰 창, 문, 작은 창을 오른쪽으로 옮기고 작은 창 폭을 3분의 1 줄인다.
		window(x-.47,1.62,1.4,1.61,1)
		window(x+.8,1.31,.86,2.19,1)
		window(x+2.12,1.71,.76,1.06,1)
		# 서가와 반쯤 걷힌 천은 창틀 안쪽에만 둔다.
		for shelf in 2:
			var base_y := 1.03+shelf*.44
			panel(x-.46,base_y,1.31,.045,"785a45",.235,.134)
			for j in 13:
				var bh := .19+.15*absf(cos(j*1.638+shelf))
				panel(x-1.04+j*.094,base_y+.023+bh*.5,.081,bh,
						["77625a","877866","675d4d","465451","785b46"][(shelf+j)%5],.212,.116)
		panel(x-.47,2.28,1.36,.21,"b0a991",.212,.045)
		panel(x-.47,1.63,1.36,1.56,"glass_shop",.314,.013)
		panel(x+.8,.62,.86,.91,"866447",.207)
		panel(x+.8,.98,.9,.2,"8a6a4c",.22)
		panel(x+.49,1.28,.028,.25,"9e9682",.255,.052)
		for j in 3:
			var place := x-1.24+.46*j
			for k in range(2+j):
				panel(place+.024*sin(k*2.7),.873+.048*k,.32,.045,["63737a","a4754b","e6d4ae","966951","af6451"][(j+k)%5],.49,.271)
				panel(place+.024*sin(k*2.7),.873+.048*k,.312,.032,"d8c7a9",.626,.007)
		panel(x-.75,.81,1.7,.078,"876343",.56,.61)
		for dx: float in [-1.52,.02]:
			panel(x+dx,.45,.082,.83,"594639",.79,.082)
		# 작은 창 아래 선반과 작은 검은 판 셋(글 없음).
		for j in 7:
			var book_x := x+1.88+j*.077
			var book_h := .18+.083*absf(sin(j*1.85))
			panel(book_x,1.22+book_h*.5,.069,book_h,["a18459","d4b58e","a0634a","84969c"][j%4],.227,.097)
		panel(x+2.12,1.19,.79,.053,"876343",.218,.18)
		panel(x+2.12,.78,1.36,.06,"9a7550",.33,.36)
		for dx: float in [1.5,2.12,2.74]:
			panel(x+dx,.38,.07,.76,"7b5c40",.33,.34)
		for k in 3:
			panel(x+1.62+.27*k,.9,.22,.17,"2b2d2c",.2,.02)
		# 선반 앞 디딤대: 흰 널 다섯 장과 앞줄 블록 받침.
		for k in 5:
			panel(x+1.46+.31*k,.075,.3,.05,"e4e2dc",.81,.62)
		for k in 4:
			panel(x+1.42+.47*k,-.03,.2,.16,"a3a19b",.98,.22)
		boundary(x+1.3,FRONT+1.14,x+3.34,FRONT+1.14)
		# 화단: 낮은 덤불 여덟 포기만.
		var low := [[-2.4,.2],[-2.,.25],[-1.6,.18],[-.5,.14],[.4,.22],[.85,.3],[1.25,.34],[1.6,.26]]
		for j in low.size():
			var dx: float = low[j][0]
			var size: float = low[j][1]
			plant("shrub" if j%3 else "fern",Vector3(x+dx,3.42,FRONT+.66),size,j*2.4)
		# 지붕 끝 마른 풀의 줄기와 휜 잎.
		var straw := ["a9865a","8a6a47","c4a67c"]
		for k in 93:
			var root := Vector3(x+1.9+.4*(k%3)+.03*sin(k*5.),3.44,FRONT+.62)
			var lean := (floorf(k/3.)-15.)*.038+.15*sin(k*2.3)
			var tall := .48+.62*absf(sin(k*1.9))
			var mid := root+Vector3(sin(lean)*.6,cos(lean)*.6,.2*sin(k*1.3))*tall
			span(root,mid,.009,.009,straw[k%3])
			span(mid,mid+Vector3(sin(lean*2.2)*.5,cos(lean*2.2)*.5,.1)*tall,.005,.005,straw[k%3])
		# 모서리를 타고 내려오는 마른 덩굴 두 줄.
		for v in 2:
			var old := Vector3(x+2.96+.08*v,3.4,FRONT+.93)
			for k in 8:
				var q := Vector3(x+2.96+.08*v+.07*sin(k*2.1+v),3.4-.38*(k+1),FRONT+.93+.03*cos(k*1.7))
				span(old,q,.016,.016,"6f5a48")
				old = q
		# 검은 화분은 벽 모서리 앞으로 옮기고 낮은 마른 가지만 꽂는다.
		var pots := {}
		tube(pots,Vector3(x+3.1,.18,FRONT+.92),.234,.53,"383638")
		finish_tubes(pots)
		for k in 9:
			var base := Vector3(x+3.1+.13*sin(k*2.4),.44,FRONT+.92+.13*cos(k*2.4))
			span(base,base+Vector3(.16*sin(k*1.7),.22+.14*absf(cos(k)),.12*cos(k*2.9)),.014,.014,straw[k%3])
	if blue:
		panel(x,.075,w+.3,.36,"755f51",.36,.94)
		for i in 21:
			panel(x+(i-10)*.25,.173,.242,.14,"84695a",.842,.022)
			panel(x+(i-10)*.25+.012*sin(i*3.),.066,.242,.142,["7b6254","84695a","76604f"][i%3],1.027,.022)
		for side: float in [-1.,1.]:
			panel(x+side*2.48,1.98,.51,3.78,"463b38",.32,.46)
		var jars := {}
		for j in 9:
			var px := x+(-1.8+.2*j if j<5 else 1.2+.22*(j-5))
			var rad := .085+.03*absf(sin(j*2.1))
			var spot := Vector3(px,.255+rad,FRONT+.58+.06*(j%3)-setback)
			tube(jars,spot,rad,rad*2.,"e6e3da" if j%4==0 else "a8623f")
			plant("shrub" if j%2 else "fern",spot+Vector3.UP*rad,.24+.06*sin(j*1.9),j*1.1)
		finish_tubes(jars)
		letter("青凪花店",Vector3(x,3.48,FRONT+.61-setback),.23,"f4e9d4")
	else:
		panel(x,-.096,w+.3,.17,"989692",.36,.94)
		plant("shrub",Vector3(x-2.5,.031,FRONT+.61),.7,2.5)
	boundary(x-w*.5,FRONT+.82-setback,x+w*.5,FRONT+.82-setback)
	if blue:
		piece(Vector3(x,2.77,FRONT+.59-setback),Vector3(w+.43,.081,1.18),"567f90",Basis(Vector3.RIGHT,.21))
		# 앞자락은 한 뼘 남짓한 둥근 물결로 늘어지고, 볕에 바래 칸마다 빛깔이 조금 다르다.
		for j in 19:
			var cx := x+(j-9)*.281
			var tone := Color("5f93a6").lerp(Color("84927f"),.10+.13*absf(sin(j*2.7))).to_html(false)
			panel(cx,2.615,.283,.12,tone,1.16,.012)
			for k in 5:
				var u := (k-2)*.0565
				var drop := .115*sqrt(maxf(0.,1.-pow(u/.15,2.)))
				panel(cx+u,2.556-drop*.5,.0567,drop,tone,1.16,.012)
		piece(Vector3(x,2.655,FRONT+1.135-setback),Vector3(w+.45,.03,.05),"8fb0b8")
	else:
		panel(x+.12,2.97,5.84,1.02,"f0f0ec",.5,.82)
		for j in 6:
			panel(x+.12,2.6+.145*j,5.84,.008,"cdcdc7",.912,.012)
		panel(x+.12,3.5,5.9,.06,"4b4a47",.9,.08)
		letter("潮待文庫",Vector3(x+1.6,2.76,FRONT+.947),.22,"5f635f")
	if blue:
		return
	for i in 3:
		var at := Vector3(x-2.2-.3*i,.1,FRONT+.66)
		piece(at,Vector3(.24,.22,.24),"e9e7e1")
		plant("shrub" if i%2 else "fern",at+Vector3.UP*.11,.16+.05*sin(i*1.7),i*2.4)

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
	for y: float in [.29,2.17,2.49]:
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
	# N326 서쪽. 철망을 타고 오른 덩굴. 위쪽은 성기고 발치는 촘촘하다.
	for k in 42:
		var wx := 134.4+.233*k
		var base := to_local(Vector3(wx,3.41+(wx-136.)*.009,-33.93-(wx-128.45)*.433))
		var rise := .55+.55*absf(sin(k*.23))
		for j in 4:
			plant("shrub",base+Vector3(.07*cos(k+j),rise*(.08+.28*j),-.02),.20+.09*absf(sin(k*.37+j)),k*.8+j)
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
	tube(signs,hydrant+Vector3.UP*2.13,.032,4.36,"8e4034")
	var face := hydrant+Vector3(0,4.18,-.046)
	var sign_basis := Basis(Vector3.UP,.58)
	for layer in ["ecebe3","aa3b2e"]:
		var outer: bool = layer=="ecebe3"
		tube(signs,Vector3.ZERO,.355 if outer else .309,.062 if outer else .028,layer,0.,PI*.5)
		signs[layer][0] = Transform3D(sign_basis,face-sign_basis.z*(0. if outer else .041))*signs[layer][0]
	letter("消火栓",face-sign_basis.z*.062,.154,"eee5d5",PI+.58)
	finish_tubes(signs,28)
	boundary(hydrant.x-.055,hydrant.z,hydrant.x+.055,hydrant.z)
	letter("35",to_local(Vector3(152.72,6.45,-43.56)),.202,"342f2b",-PI*.5-.25)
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
	var cover := Vector3(-10.5,-.058,-.18)
	piece(cover,Vector3(1.58,.035,1.48),"444854")
	for side: float in [-1.,1.]:
		piece(cover+Vector3(.78*side,.021,0),Vector3(.044,.012,1.5),"a8a599")
		piece(cover+Vector3(0,.021,.73*side),Vector3(1.6,.012,.044),"a8a599")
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
		var out := luck.randf_range(-.30,.55) if j%5<2 else luck.randf_range(.35,2.3)
		var y := 3.40+.0085*(x-128.)-(.05*out if out>.35 else 0.)
		var big := out>-.05 and luck.randf()<.66
		var size := luck.randf_range(1.7,3.3)*(.7+.6*lush) if big else luck.randf_range(1.,2.)
		if out<.45:
			size *= .68
		# 길 쪽 풀은 바깥으로 기운다.
		var lean := Basis(Vector3.RIGHT,luck.randf_range(-.12,.10)-(.32 if out<0. else 0.))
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
