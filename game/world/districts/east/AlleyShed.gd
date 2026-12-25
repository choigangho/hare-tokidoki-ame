extends "res://world/districts/east/ShopKit.gd"
## 갈색 집 동쪽 자전거 자리의 처진 골판 지붕, 비에 바랜 각목, 흐린 유리문(N128·N132).
## 좌표는 AlleyRow.gd의 골목 벽 좌표와 같고 높이만 FLOOR에서 잰다. 때와 처진 정도는 사진을 보고 어림했다.
const FLOOR := 17.40
const BACK := -.66
const OLD_WOOD := ["4b3f34","564a3d","3f352c","5d5142"]

func build_shed(village: Node3D,house: Transform3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	wall = house*Transform3D(Basis.IDENTITY,Vector3(0,FLOOR,0))
	begin(128)
	timbers()
	glass_door()
	done("AlleyShed",70.)
	var mat := sheet_skin()
	# 사진처럼 골목 쪽이 들리고 벽 쪽으로 낮아져, 길에서 밑면이 보인다.
	# 세 장이 서로 겹치고 저마다 다르게 기울고 처졌다. [왼쪽, 오른쪽, 앞 높이, 뒤 높이, 앞 끝, 비틀림, 처짐]
	for item: Array in [[26.24,27.16,2.42,2.12,.50,.030,.050],[27.06,27.98,2.36,2.10,.40,-.045,.075],[27.90,28.88,2.46,2.14,.55,.040,.045]]:
		sheet(item,mat)

func timbers() -> void:
	# 기둥은 조금씩 기울었다.
	for item: Array in [[26.60,.02],[28.62,-.025]]:
		beam(Vector3(item[0],-.2,-.02),Vector3(item[0]+item[1],2.16,-.03),.062,.062)
	# 앞뒤로 걸친 서까래
	for item: Array in [[26.42,2.31,2.03],[27.10,2.26,2.01],[27.95,2.25,2.01],[28.72,2.33,2.05]]:
		beam(Vector3(item[0],item[1],.40),Vector3(item[0]+.03,item[2],BACK),.045,.055)
	# 가로대. 앞의 것은 길게 튀어나오고 가운데가 내려앉았다.
	beam(Vector3(26.02,2.33,.36),Vector3(27.55,2.24,.33),.055,.075)
	beam(Vector3(27.30,2.24,.29),Vector3(28.92,2.33,.38),.050,.070)
	beam(Vector3(26.20,2.17,-.02),Vector3(28.86,2.15,-.04),.050,.070)
	beam(Vector3(26.26,2.03,-.46),Vector3(28.80,2.02,-.44),.045,.055)
	for item: Array in [[26.60,.32],[28.62,.30]]:
		beam(Vector3(item[0],1.62,-.02),Vector3(item[0],2.24,item[1]),.036,.045)
	# 지붕 위에 눌러 둔 각목
	beam(Vector3(26.34,2.31,-.12),Vector3(27.90,2.29,-.06),.036,.036)
	# 벽을 따라 지나는 굵은 회색 관과 위쪽 도리
	solid("wood",27.55,1.96,BACK+.04,2.6,.11,.09,"33291f",.005)
	pipe([Vector3(26.36,1.40,BACK+.08),Vector3(26.36,1.86,BACK+.08),Vector3(27.74,1.88,BACK+.09)],.040,"8a8069","plain",10,.05)

func beam(a: Vector3,c: Vector3,wide: float,high: float) -> void:
	var long := c-a
	var up := Vector3.RIGHT if absf(long.normalized().y)>.9 else Vector3.UP
	var turn := Basis.looking_at(-long,up)
	var mid := (a+c)*.5
	solid("wood",mid.x,mid.y,mid.z,wide,high,long.length(),OLD_WOOD[dice.randi()%4],.004,turn)

# 위는 흐린 유리, 아래는 어두운 유리인 낡은 알루미늄 미닫이
func glass_door() -> void:
	const X := 26.98
	const Z := BACK+.06
	patch("plain",Vector3(X-.38,.02,Z-.012),Vector3(.76,0,0),Vector3(0,1.90,0),Color("0f1110"),.4)
	patch("plain",Vector3(X-.33,.98,Z),Vector3(.66,0,0),Vector3(0,.86,0),Color("8f9b96"),.2)
	patch("steel",Vector3(X-.33,.10,Z),Vector3(.66,0,0),Vector3(0,.80,0),Color("1d2120"),.2)
	for side: float in [-1.,1.]:
		solid("bare",X+side*.355,.97,Z+.012,.050,1.90,.034,"84888a",.003)
	for y: float in [.07,.94,1.88]:
		solid("bare",X,y,Z+.012,.66,.075,.030,"84888a",.003)
	ledge(X-.35,X+.35,1.84,.9,.7)

func sheet(item: Array,mat: ShaderMaterial) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := int((item[1]-item[0])/.009)
	const DOWN := 7
	var at := func(i: int,j: int) -> Vector3:
		var u := float(i)/across
		var v := float(j)/DOWN
		var x := lerpf(item[0],item[1],u)
		var y := lerpf(item[2],item[3],v)+(u-.5)*float(item[5])*(1.-v*.5)
		y -= float(item[6])*sin(PI*u)*(1.-v)+float(item[6])*.5*sin(PI*v)
		y += .010*sin(x*TAU/.072)
		return Vector3(x,y,lerpf(item[4],-.50,v)+.035*sin(u*9.+x)*(1.-v))
	for i in across:
		for j in DOWN:
			for k: Array in [[0,0],[1,1],[1,0],[0,0],[0,1],[1,1]]:
				st.set_uv(Vector2(lerpf(item[0],item[1],float(i+k[0])/across),float(j+k[1])/DOWN))
				st.add_vertex(at.call(i+k[0],j+k[1]))
	st.index()
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.name = "ShedSheet"
	node.mesh = st.commit()
	node.material_override = mat
	node.transform = wall
	node.visibility_range_end = 70.
	add_child(node)

func sheet_skin() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
#define PART_KIND 0
render_mode cull_disabled;
float ns_dot(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float ns_cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(ns_dot(i),ns_dot(i+vec2(1.,0.)),f.x),mix(ns_dot(i+vec2(0.,1.)),ns_dot(i+vec2(1.,1.)),f.x),f.y);
}
void fragment() {
	// 골에 고인 때와 앞 끝에서 번진 검은 얼룩, 못 자리의 녹
	float valley = .5-.5*sin(UV.x*87.266);
	float run = ns_cloud(vec2(UV.x*27.8,UV.y*2.1))*.6+ns_cloud(vec2(UV.x*55.,UV.y*6.))*.4;
	float blot = ns_cloud(UV*vec2(2.3,2.9))*.6+ns_cloud(UV*vec2(8.,7.))*.4;
	float dirt = smoothstep(.42,.80,run*.45+blot*.42+valley*.22);
	dirt = max(dirt,smoothstep(.20,.0,UV.y-blot*.10)*.75);
	dirt = max(dirt,smoothstep(.75,1.,UV.y+blot*.2)*.7);
	float nail = smoothstep(.62,.80,ns_cloud(vec2(UV.x*13.9,floor(UV.y*3.+.5)*7.)))*smoothstep(.10,.0,abs(fract(UV.y*3.+.5)-.5));
	vec3 col = mix(vec3(.50,.49,.43),vec3(.085,.075,.058),dirt*.86);
	col = mix(col,vec3(.17,.075,.035),nail*.6);
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	// 아래에서 올려다보면 하늘빛이 비친다.
	EMISSION = FRONT_FACING ? vec3(0.) : col*.38;
	ROUGHNESS = .7;
	SPECULAR = .3;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat
