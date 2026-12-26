class_name HareLaneTiles
## 골목길의 13cm 네모 타일. 텃밭 골목에서 시작해 큰 계단 옆 타일 길, 학교 밑 통로, 신사 담길이 함께 쓴다.
## 색과 알갱이, 때는 자리마다 다르게 주고(COARSE 참고) 재질의 급과 줄눈은 같다.
## 한 장씩 따로 놓아 높이와 기울기, 닳은 정도가 다르고 줄눈이 실제로 파였다.
## 근거는 이웃 지점에서 비스듬히 본 바닥이다(N028 45도, N030 270·90도, N031 270도, N032 225도).
## 가까운 데는 한 장씩 만든 모형, 먼 데는 같은 자리에 같은 줄눈을 그린 판으로 바꾼다. 걷는 높이는 그대로다.
const TILE := .131
## 줄눈 바닥은 타일 윗면에서 이만큼 낮다.
const DEEP := .009
const NEAR := 20.
## 학교 둘레의 푸른 회색 인조석(N129·N102·N160). 희고 검은 알갱이가 굵고 때는 덜 탔다.
const COARSE := {"stone":Vector3(.142,.152,.160),"pale":Vector3(.215,.224,.230),"speck":1.,"soot":.5,"motley":.5,"gap":.0014,"slip":.004}
const CODE := """shader_type spatial;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dents : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float scanned = 0.;
uniform bool painted = false;
uniform vec3 stone = vec3(.128,.136,.139);
// 닳은 윗면의 색, 희고 검은 돌 알갱이, 때의 정도
uniform vec3 pale = vec3(.215,.219,.215);
uniform float speck = 0.;
uniform float soot = 1.;
// 타일마다 색이 다른 정도, 줄눈을 한쪽에서 더 벌리는 길이(m)
uniform float motley = 1.;
uniform float gap = 0.;
const float TILE = .131;
varying vec3 spot;
float lane_hash(vec2 p) {
	p = fract(p*vec2(.1031,.1030));
	p += dot(p,p.yx+33.33);
	return fract((p.x+p.y)*p.x*7.13);
}
float drift(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	i += 300.;
	return mix(mix(lane_hash(i),lane_hash(i+vec2(1.,0.)),f.x),mix(lane_hash(i+vec2(0.,1.)),lane_hash(i+1.),f.x),f.y);
}
// 콘크리트 그림은 밝기 폭이 좁아 0~1로 편다.
float fleck(vec2 p) {
	return clamp((texture(grain,p).r-.37)*7.5+.5,0.,1.);
}
void vertex() {
	spot = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	float broad = drift(spot.xz*.83)*.65+drift(spot.zx*2.1+7.)*.35;
	float mid = drift(spot.xz*5.3+3.)*.6+drift(spot.zx*13.)*.4;
	float fine = fleck(spot.xz*1.3);
	float tiny = fleck(spot.xz*3.7);
	// 골목을 따라 길게 번진 물때
	float drag = drift(vec2(UV.x*.45,UV.y*2.6)+11.);
	vec4 own = COLOR;
	float rim = UV2.x;
	float tile = own.a;
	float far = 0.;
	if (painted) {
		vec2 at = UV/TILE;
		vec2 wide = fwidth(at);
		far = smoothstep(.30,.95,max(wide.x,wide.y));
		vec2 id = floor(at)+200.;
		vec2 cell = abs(fract(at)-.5);
		own = vec4(lane_hash(id),lane_hash(id+71.),lane_hash(id+29.),1.);
		float side = max(cell.x,cell.y);
		rim = smoothstep(.25,.47,side);
		tile = 1.-smoothstep(.468-gap/TILE-wide.x*.6,.476-gap/TILE+wide.x*.6,side)*(1.-far*.6);
		own.r = mix(own.r,.5,far);
	}
	// 타일마다 결의 자리를 옮겨 이웃과 무늬가 이어지지 않는다.
	vec2 patch_at = UV*1.15+floor(own.rg*255.+.5)*vec2(.173,.291);
	vec3 scan = texture(skin,patch_at).rgb;
	float pit = mix(fine*.6+tiny*.4,clamp((dot(scan,vec3(.34))-.05)*2.6,0.,1.),scanned);
	vec3 col = stone*mix(1.,mix(.80,1.20,own.r),motley);
	// 푸른 회색 사이에 누런 것과 붉은 것이 섞인다.
	col *= mix(vec3(.98,1.,1.03),vec3(1.05,1.,.92),smoothstep(.45,1.,own.g)*motley);
	col *= mix(1.,mix(.74,1.24,pit),1.-far*.6);
	// 곰팡이처럼 앉은 검은 점. 때 탄 자리에 몰려 난다.
	float foul = smoothstep(.38,.72,broad*.42+mid*.22+drag*.36+(own.b-.5)*.14)*soot;
	float dots = smoothstep(.60-.14*foul,.76-.14*foul,tiny*.6+fine*.4);
	col = mix(col,col*vec3(.40,.40,.38),dots*(.45+.45*foul)*(1.-far*.7));
	col *= mix(1.12,.66,foul);
	// 인조석의 알갱이. 검은 것은 패었고 흰 것은 매끈하다. 멀어지면 고른 회색이 된다.
	float chip = 0.;
	vec2 lean = vec2(0.);
	if (speck>0.) {
		vec2 g = UV*150.+own.rg*37.;
		float keep = (1.-smoothstep(.45,1.7,sqrt(length(dFdx(g))*length(dFdy(g)))))*speck;
		if (keep>0.) {
			float here = drift(g)*.62+drift(g*2.3+5.)*.38;
			lean = vec2(drift(g+vec2(.35,0.))-drift(g-vec2(.35,0.)),drift(g+vec2(0.,.35))-drift(g-vec2(0.,.35)))*keep;
			chip = (smoothstep(.54,.70,here)-smoothstep(.44,.30,here)*1.15)*keep;
		}
		col *= 1.+.62*chip;
	}
	// 닳은 타일은 윗면이 희끗하고 귀에는 때가 남는다.
	float worn = smoothstep(.45,.95,own.b)*(1.-foul);
	col = mix(col,pale,worn*.40*(1.-rim*.6));
	col *= mix(1.,.60,smoothstep(.55,1.,rim+(fine-.5)*.7)*(.45+.55*foul));
	// 줄눈: 다져진 흙과 모래, 드문드문 이끼
	float moss = smoothstep(.48,.72,broad*.6+mid*.4);
	vec3 soil = mix(vec3(.050,.045,.038),vec3(.046,.058,.026),moss)*(.55+1.1*tiny);
	soil = mix(soil,vec3(.115,.108,.095),smoothstep(.62,.85,mid)*.5);
	ALBEDO = mix(soil,col,tile);
	vec3 up = normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	vec3 bump = (texture(dents,patch_at).xyz*2.-1.)*scanned;
	float k = (fine-.5)*.10;
	up = normalize(up+vec3(bump.x*.42+k,0.,-bump.y*.42+(tiny-.5)*.12)*tile*(1.-far)*smoothstep(.75,.97,up.y));
	up = normalize(up-vec3(lean.x,0.,lean.y)*.5*tile*smoothstep(.75,.97,up.y));
	NORMAL = normalize((VIEW_MATRIX*vec4(up,0.)).xyz);
	// 밟혀 닳은 윗면은 비스듬히 볼 때 하늘빛이 살짝 비친다.
	ROUGHNESS = mix(.96,clamp(.50+.22*foul+.16*pit-.14*worn+.12*rim-.16*chip,.30,.92),tile);
	SPECULAR = mix(.12,.50,tile);
}
"""
static var code: Shader

## cells는 이어진 네모들이고 귀마다 [자리, 미터 UV]다. 0-1이 남쪽, 3-2가 북쪽 가장자리다.
## look은 텃밭 타일과 다른 값(COARSE), span은 한 모형에 묶는 칸 수, across는 길을 가로질러 나눈 칸 수다.
static func lay(parent: Node3D,cells: Array,grain: Texture2D,title: String,look := {},span := 4,across := 1) -> void:
	if not code:
		code = Shader.new()
		code.code = CODE
	var skins: Array[ShaderMaterial] = []
	for flat in 2:
		var skin := ShaderMaterial.new()
		skin.shader = code
		skin.set_shader_parameter("grain",grain)
		skin.set_shader_parameter("painted",flat==1)
		for key: String in look:
			# slip은 모형에만 쓰는 값이라 셰이더에는 없다.
			if key!="slip":
				skin.set_shader_parameter(key,look[key])
		if HareScans.ready(["step_granite"]):
			skin.set_shader_parameter("skin",HareScans.picture("step_granite","Color"))
			skin.set_shader_parameter("dents",HareScans.picture("step_granite","NormalGL"))
			skin.set_shader_parameter("scanned",1.)
		skins.append(skin)
	var gap: float = look.get("gap",0.)
	var slip: float = look.get("slip",.016)
	var shapes: Array = HareVault.value([HareLaneTiles],[cells,title,span,across,gap,slip],shaped.bind(cells,title,span,across,gap,slip))
	for i in shapes.size():
		var far := i%2
		var node := MeshInstance3D.new()
		node.name = "%s_%d_%d" % [title,i/2,far]
		var shape := ArrayMesh.new()
		shape.set("_surfaces",shapes[i])
		node.mesh = shape
		node.material_override = skins[far]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if far:
			node.visibility_range_begin = NEAR
		else:
			node.visibility_range_end = NEAR
		parent.add_child(node)

# 묶음마다 [한 장씩 놓은 모형, 먼 데서 보는 판]
static func shaped(cells: Array,title: String,span: int,across: int,more: float,slide: float) -> Array:
	var outline := PackedVector2Array()
	for cell: Array in cells:
		var quad := PackedVector2Array(cell.map(func(c: Array) -> Vector2: return c[1]))
		outline = quad if outline.is_empty() else Geometry2D.merge_polygons(outline,quad)[0]
	# UV와 땅의 방향이 서로 뒤집힌 길에서는 면을 거꾸로 감아야 위에서 보인다.
	var corner: Vector3 = cells[0][0][0]
	var turned: bool = (cells[0][1][0]-corner).cross(cells[0][3][0]-corner).y>0.
	# 칸의 귀를 UV에서 거꾸로 적은 길도 있다.
	var start: Vector2 = cells[0][0][1]
	var flipped: bool = turned!=((cells[0][1][1]-start).cross(cells[0][3][1]-start)<0.)
	var tools: Array[SurfaceTool] = []
	for i in ceili(cells.size()/float(span)):
		var near := SurfaceTool.new()
		near.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools.append(near)
	var box := Rect2(outline[0],Vector2.ZERO)
	for q in outline:
		box = box.expand(q)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(title)
	var used := PackedInt32Array()
	used.resize(tools.size())
	for j in range(floori(box.position.y/TILE),ceili(box.end.y/TILE)):
		# 가로 줄눈은 줄마다 조금씩 어긋난다.
		var slip := dice.randf_range(-slide,slide)
		for i in range(floori(box.position.x/TILE)-1,ceili(box.end.x/TILE)+1):
			var gap := Vector4(dice.randf_range(.0018,.0040),dice.randf_range(.0018,.0040),dice.randf_range(.0018,.0040),dice.randf_range(.0018,.0040))+Vector4.ONE*more
			var a := Vector2(i,j)*TILE+Vector2(slip+gap.x,gap.y)
			var c := Vector2(i+1,j+1)*TILE+Vector2(slip-gap.z,-gap.w)
			var shape := PackedVector2Array()
			for n in 4:
				# 귀가 둥글게 닳았고, 더러는 이가 빠졌다.
				var cut := dice.randf_range(.003,.007) if dice.randf()>.03 else dice.randf_range(.012,.026)
				var at := Vector2(a.x if n in [0,3] else c.x,a.y if n<2 else c.y)
				var inx := Vector2(1. if n in [0,3] else -1.,0)
				var iny := Vector2(0,1. if n<2 else -1.)
				var first := iny if n in [0,2] else inx
				var second := inx if n in [0,2] else iny
				shape.append_array([at+first*cut,at+(inx+iny)*cut*.30,at+second*cut])
			var tone := Color(clampf(.5+dice.randfn(0.,.20),0.,1.),dice.randf(),dice.randf(),1.)
			if dice.randf()<.025:
				tone.r = dice.randf_range(.86,1.)
			# 살짝 들리거나 꺼진 타일
			var lift := dice.randfn(0.,.0008)-(.004 if dice.randf()<.04 else 0.)
			var tilt := Vector2(dice.randfn(0.,.006),dice.randfn(0.,.006))
			for part: PackedVector2Array in Geometry2D.intersect_polygons(shape,outline):
				var mid := Vector2.ZERO
				var area := 0.
				for n in part.size():
					mid += part[n]/part.size()
					area += part[n].cross(part[(n+1)%part.size()])*.5
				if absf(area)<.0022:
					continue
				var home := cell_of(cells,mid,across)
				used[home/span] += one(tools[home/span],cells,home,across,part if (area>0.)!=flipped else reversed(part),mid,tone,lift,tilt)
	var shapes := []
	for i in tools.size():
		var flat := SurfaceTool.new()
		flat.begin(Mesh.PRIMITIVE_TRIANGLES)
		for n in range(i*span,mini((i+1)*span,cells.size())):
			for k: int in ([0,2,1,0,3,2] if turned else [0,1,2,0,2,3]):
				for tool: SurfaceTool in [tools[i],flat]:
					tool.set_normal(Vector3.UP)
					tool.set_uv(cells[n][k][1])
					tool.set_uv2(Vector2.ZERO)
					tool.set_color(Color(.5,.5,.5,0.))
					tool.add_vertex(cells[n][k][0]-Vector3.UP*(DEEP if tool==tools[i] else 0.))
		# 겹치는 꼭짓점을 합쳐 메모리를 줄인다.
		tools[i].index()
		shapes.append(HareVault.plain(tools[i].commit()))
		shapes.append(HareVault.plain(flat.commit()))
	return shapes

static func reversed(part: PackedVector2Array) -> PackedVector2Array:
	part.reverse()
	return part

static func weights(cell: Array,k: Array,q: Vector2) -> Vector3:
	var a: Vector2 = cell[k[0]][1]
	var b: Vector2 = cell[k[1]][1]-a
	var c: Vector2 = cell[k[2]][1]-a
	var d := b.cross(c)
	# 세모난 칸은 둘째 면이 없다.
	if absf(d)<1e-7:
		return -Vector3.ONE*1e6
	var u := (q-a).cross(c)/d
	var v := b.cross(q-a)/d
	return Vector3(1.-u-v,u,v)

# q에 가장 가까운 칸과 그 안의 자리. 짐작한 칸(home)과 그 이웃부터 보고, 들어 있으면 바로 멈춘다.
static func find(cells: Array,q: Vector2,tries: Array) -> Array:
	var best := [0,Vector3.ZERO]
	var least := -INF
	for i: int in tries:
		if i<0 or i>=cells.size():
			continue
		for k: Array in [[0,1,2],[0,2,3]]:
			var w := weights(cells[i],k,q)
			var low := minf(w.x,minf(w.y,w.z))
			if low>least:
				least = low
				best = [i,cells[i][k[0]][0]*w.x+cells[i][k[1]][0]*w.y+cells[i][k[2]][0]*w.z]
		if least>=-.0001:
			break
	return best

# 칸이 적으면 모두 보고, 길게 이어진 길이면 앞뒤와 옆 칸만 본다.
static func around(cells: Array,home: int,across: int) -> Array:
	if cells.size()<=24:
		var all := range(cells.size())
		all.erase(home)
		return [home]+all
	var out := [home]
	for i in ([-1,0,1] if across>1 else [0]):
		for j in [-1,0,1]:
			if i or j:
				out.append(home+j*across+i)
	return out

static func cell_of(cells: Array,q: Vector2,across: int) -> int:
	# 길을 따라 늘어선 칸이라 UV의 x로 먼저 줄을 찾는다.
	var row := 0
	var least := INF
	for i in range(0,cells.size(),across):
		var a: float = cells[i][0][1].x
		var c: float = cells[i][1][1].x
		var off := maxf(maxf(minf(a,c)-q.x,q.x-maxf(a,c)),0.)
		if off<least:
			least = off
			row = i
		if off==0.:
			break
	var tries := range(row,row+across) if across>1 else around(cells,row,1)
	return find(cells,q,tries)[0]

# 줄눈이 자로 그은 듯 곧지 않게 자리 자체를 조금 흔든다. 이웃한 타일이 같은 값을 쓰니 겹치지 않는다.
static func place(cells: Array,tries: Array,q: Vector2) -> Vector3:
	q += Vector2(sin(q.y*5.1+q.x*.7)+.6*sin(q.x*3.7+1.),sin(q.x*2.3+q.y)+.7*sin(q.x*5.9+q.y*2.))*.0028
	return find(cells,q,tries)[1]

static func one(tool: SurfaceTool,cells: Array,home: int,across: int,part: PackedVector2Array,mid: Vector2,tone: Color,lift: float,tilt: Vector2) -> int:
	var tries := around(cells,home,across)
	var heart := place(cells,tries,mid)+Vector3.UP*(lift+.0008)
	var face := Vector3(-tilt.x,1.,-tilt.y).normalized()
	var inner := []
	var outer := []
	var base := []
	for q in part:
		var at := place(cells,tries,q)
		var way := Vector3(at.x-heart.x,0,at.z-heart.z)
		var rise := lift+way.x*tilt.x+way.z*tilt.y
		var out := way.normalized()
		var held := place(cells,tries,q+(mid-q).normalized()*.0065)
		var deck := held+Vector3.UP*rise
		inner.append([deck,(face+out*.16).normalized(),q,.72])
		outer.append([at+Vector3.UP*(rise-.0032),(face+out*1.1).normalized(),q,1.])
		base.append([at-Vector3.UP*(DEEP+.003),(out+Vector3.UP*.15).normalized(),q,1.])
	var middle := [heart,face,mid,0.]
	var count := part.size()
	for n in count:
		var m := (n+1)%count
		for v: Array in [middle,inner[n],inner[m],inner[n],outer[n],outer[m],inner[n],outer[m],inner[m],outer[n],base[n],base[m],outer[n],base[m],outer[m]]:
			tool.set_normal(v[1])
			tool.set_uv(v[2])
			tool.set_uv2(Vector2(v[3],0.))
			tool.set_color(tone)
			tool.add_vertex(v[0])
	return count*5
