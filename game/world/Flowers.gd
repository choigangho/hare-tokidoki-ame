class_name HareFlowers
## 원본 거리 사진에 보이는 꽃. 붉은 수양복사(peach), 축대에 늘어진 흰 소국(mum).
## 수국(hydrangea), 능소화(trumpet), 화분 나팔꽃(asagao)은 사진에서 같은 꽃을 확인한 자리에만 쓴다.
## 단계는 셋: 0 코앞, 1 몇 걸음 밖, 2 길 건너. 걷는 판정은 만들지 않는다. 고르는 기준은 docs/world/SCANS.md.
const BLUE := [["5f7fc4","8ea6dc"],["7a74c0","a99fdb"],["5b93c6","9cc4de"],["a878b8","d0a8d2"],["c987ad","e2b4cb"]]
# 지는 꽃은 풀빛과 묵은 자줏빛이 섞인 갈색으로 바랜다.
const SPENT := [["8f9a6a","b09a7c"],["94806c","a98f74"]]
static var made := {}
static var coat: ShaderMaterial
var tool := SurfaceTool.new()
var luck := RandomNumberGenerator.new()
var tier := 0
var frame := Transform3D.IDENTITY
var bare := false

static func scatter(parent: Node3D,kind: String,spots: Array,reach := 70.,near := 5.,mid := 16.,looks := 3) -> void:
	for n in looks:
		var mine: Array[Transform3D] = []
		for i in range(n,spots.size(),looks):
			mine.append(spots[i])
		if mine:
			stand(parent,kind,mine,n,reach,near,mid)

# 가까이 모인 포기들을 한 모양으로 심는다.
static func stand(parent: Node3D,kind: String,mine: Array,look: int,reach := 43.,near := 6.,mid := 17.) -> void:
	# 0~2 는 보이는 모형, 3 은 가까운 두 단계의 그림자만 간단한 모양으로 드리운다.
	for step in 4:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = shape(kind,look,mini(step,2))
		batch.instance_count = mine.size()
		for i in mine.size():
			batch.set_instance_transform(i,mine[i])
			# 이웃한 포기끼리 꽃빛이 조금씩 다르다(셰이더가 꽃잎에만 쓴다).
			batch.set_instance_custom_data(i,Color(sin(mine[i].origin.x*3.1+mine[i].origin.z*1.7),0,0))
		var node := MultiMeshInstance3D.new()
		node.name = "Flower_%s_%d_%d" % [kind,look,step]
		node.multimesh = batch
		node.visibility_range_begin = [0.,near,mid,0.][step]
		node.visibility_range_end = [near,mid,reach,mid][step]
		if step<2:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif step==3:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		parent.add_child(node)

static func shape(kind: String,look: int,step: int) -> ArrayMesh:
	var ticket := [kind,look,step]
	if not made.has(ticket):
		var maker := new()
		maker.tier = step
		maker.luck.seed = hash([kind,look])
		maker.tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		maker.call(kind,look)
		if not coat:
			coat = ShaderMaterial.new()
			coat.shader = preload("res://shaders/Flower.gdshader")
		maker.tool.set_material(coat)
		made[ticket] = maker.tool.commit()
	return made[ticket]

func dot(at: Vector3,n: Vector3,uv: Vector2,mark: Vector2,tone: Color) -> void:
	tool.set_color(tone)
	tool.set_normal(frame.basis.orthonormalized()*n)
	tool.set_uv(uv)
	tool.set_uv2(mark)
	tool.add_vertex(frame*at)

static func paint(tone: String) -> Color:
	return Color(tone).srgb_to_linear()

# 휜 판 한 장. out 으로 뻗고 끝이 fall 만큼 처지며 양옆이 cup 만큼 들린다. 둘레는 셰이더가 오린다.
func blade(at: Vector3,out: Vector3,face: Vector3,long: float,wide: float,fall: float,cup: float,mark: Vector2,tone: Color,parts := 4) -> void:
	var side := out.cross(face).normalized()
	var up := side.cross(out).normalized()
	var spot := func(i: int,s: float) -> Array:
		var y := float(i)/parts
		var bend := fall*y*y
		var n := (up+out*2.*fall*y-side*s*cup*1.6).normalized()
		return [at+out*long*y*(1.-.18*absf(fall)*y)+side*s*wide*.5+up*(cup*wide*.5*absf(s)-long*bend),n,Vector2(s*.5+.5,y)]
	for i in parts:
		for half in [[-1.,0.],[0.,1.]]:
			var a: Array = spot.call(i,half[0])
			var b: Array = spot.call(i,half[1])
			var c: Array = spot.call(i+1,half[0])
			var d: Array = spot.call(i+1,half[1])
			for row: Array in [a,c,b,b,c,d]:
				dot(row[0],row[1],row[2],mark,tone)

func stalk(line: Array,radius: float,thin: float,tone: Color,sides := 5,firm := false) -> void:
	for k in line.size()-1:
		var way: Vector3 = ((line[k+1] as Vector3)-line[k]).normalized()
		var a := way.cross(Vector3(.31,.12,.94)).normalized()
		var r0 := lerpf(radius,thin,float(k)/(line.size()-1))
		var r1 := lerpf(radius,thin,float(k+1)/(line.size()-1))
		for i in sides:
			var p := a.rotated(way,i*TAU/sides)
			var q := a.rotated(way,(i+1)*TAU/sides)
			var mark := Vector2(0,-1 if firm else 0)
			for row: Array in [[line[k]+p*r0,p],[line[k+1]+p*r1,p],[line[k]+q*r0,q],[line[k]+q*r0,q],[line[k+1]+p*r1,p],[line[k+1]+q*r1,q]]:
				dot(row[0],row[1],Vector2.ZERO,mark,tone)

# 꺾인 점들을 부드러운 곡선으로 잇는다.
func smooth_line(line: Array,parts: int) -> Array:
	var result := []
	for k in line.size()-1:
		var a: Vector3 = line[maxi(k-1,0)]
		var d: Vector3 = line[mini(k+2,line.size()-1)]
		for i in parts:
			result.append((line[k] as Vector3).cubic_interpolate(line[k+1],a,d,float(i)/parts))
	result.append(line[-1])
	return result

func sphere_spot(i: int,count: int,low: float) -> Vector3:
	var y := 1.-(1.-low)*(i+.5)/count
	return Vector3(cos(i*2.39996)*sqrt(1.-y*y),y,sin(i*2.39996)*sqrt(1.-y*y))

## 수국 한 그루. 줄기마다 잎이 마주나고 끝에 작은 꽃이 둥글게 모인다.
func hydrangea(look: int) -> void:
	var stems := 10
	for s in stems:
		var turn := s*2.39996+look
		var lean := .10 if s==0 else luck.randf_range(.30,.95)
		var tall := luck.randf_range(.50,.74)*(1.-lean*.36)
		var tip := Vector3(cos(turn)*lean*.55,tall,sin(turn)*lean*.55)
		var foot := Vector3(cos(turn),0,sin(turn))*.05
		var mid := foot.lerp(tip,.5)+Vector3(0,.07,0)
		if tier<2:
			stalk(smooth_line([foot,mid,tip],3),.0065,.0038,paint("5d6b38"),4)
		# 마주난 잎. 위로 갈수록 작고 밝다.
		for pair in 5:
			var f := .20+pair*.19
			var at := foot.lerp(mid,f*2.) if f<.5 else mid.lerp(tip,f*2.-1.)
			for both in 2:
				var way := turn+pair*PI*.5+both*PI+luck.randf_range(-.25,.25)
				var out := Vector3(cos(way),luck.randf_range(.10,.45),sin(way)).normalized()
				var size := luck.randf_range(.85,1.15)*(1.30-.10*pair)
				var tone := paint(["2f5629","3a6531","29502a","466f36"][luck.randi()%4]).lerp(paint("5f8a42"),pair*.08)
				if tier<2:
					stalk([at,at+out*.025],.0028,.002,paint("7a8a4a"),3)
				blade(at+out*.022,out,Vector3.UP,.145*size,.100*size,luck.randf_range(.25,.75),.16,Vector2(1,luck.randf()),tone,[5,3,1][tier])
		var past := s==stems-1 or (s==3 and look==1)
		# 꽃을 달지 않은 줄기는 잎만 남긴다.
		if s%4==2 or bare:
			continue
		var hue: Array = SPENT[luck.randi()%2] if past else BLUE[(look*2+(1 if luck.randf()<.3 else 0))%BLUE.size()]
		mophead(tip,(tip-mid).normalized().lerp(Vector3.UP,.35).normalized(),luck.randf_range(.078,.100)*(.86 if past else 1.),hue,past)

## 울타리와 화단에 심는 작은 수국. 옛 수국 자리에 그대로 들어가는 크기다.
func clump(look: int) -> void:
	frame = Transform3D(Basis.from_scale(Vector3.ONE*.76),Vector3.ZERO)
	hydrangea(look)

## 꽃이 없는 넓은 톱니잎 떨기. 원본 화단에 보이는 모습이다.
func leafy(look: int) -> void:
	frame = Transform3D(Basis.from_scale(Vector3.ONE*.80),Vector3.ZERO)
	bare = true
	hydrangea(look)

## 화분 수국.
func potted(look: int) -> void:
	pot([Vector2(.130,-.025),Vector2(.136,.08),Vector2(.176,.258),Vector2(.192,.264),Vector2(.192,.302),Vector2(.174,.302),Vector2(.168,.274)],[["b06d4a","85513a"],["8d8f8b","6c6e6b"],["a8623f","7a4630"]][look%3])
	frame = Transform3D(Basis.from_scale(Vector3.ONE*.72),Vector3(0,.262,0))
	hydrangea(look)

func mophead(at: Vector3,axis: Vector3,radius: float,hue: Array,past: bool) -> void:
	var count: int = [150,80,34][tier]
	var turn := Basis(Quaternion(Vector3.UP,axis))
	var low := paint(hue[0])
	var high := paint(hue[1])
	for i in count:
		var n := turn*sphere_spot(i,count,-.42)
		# 들쭉날쭉한 깊이. 안쪽 꽃은 옆 꽃에 가려 어둡다.
		var deep := luck.randf_range(0.,1.)
		var spot := at+axis*radius*.35+n*radius*lerpf(.86,1.05,deep)*Vector3(1.,.84,1.)
		var tone := low.lerp(high,clampf(.5+n.dot(axis)*.35+luck.randf_range(-.28,.28),0.,1.))
		tone = tone*lerpf(.52,1.,clampf(deep*1.5,0.,1.))*lerpf(.62,1.,smoothstep(-.4,.3,n.dot(axis)))
		if past and luck.randf()<.35:
			tone = tone.lerp(paint("6f5238"),.6)
		var face := (n+Vector3(luck.randf_range(-.22,.22),luck.randf_range(-.1,.2),luck.randf_range(-.22,.22))).normalized()
		var arm := face.cross(Vector3(.2,.9,.4)).normalized().rotated(face,luck.randf()*TAU)
		var size: float = luck.randf_range(.0125,.0150)*[1.,1.32,1.95][tier]
		for petal in 4:
			var out := arm.rotated(face,petal*PI*.5+luck.randf_range(-.08,.08))
			blade(spot,(out+face*.16).normalized(),face,size,size*1.12,.10+(.5 if past else 0.),.05,Vector2(3,luck.randf()),tone,2 if tier==0 else 1)
		if tier==0:
			bead(spot+face*.0016,face,.0021,tone.lerp(paint("d9d8a8"),.6))

# 꽃잎을 겹으로 두른 꽃 한 송이. rows 는 [꽃잎 수, 길이, 벌어진 정도] 이다.
func rosette(at: Vector3,face: Vector3,rows: Array,slim: float,tone: Color,pale: Color) -> void:
	var a := face.cross(Vector3(.3,.8,.5)).normalized().rotated(face,luck.randf()*TAU)
	for r in rows.size():
		var row: Array = rows[r]
		for i in row[0]:
			var out := a.rotated(face,(i+.5*(r%2))*TAU/row[0]+luck.randf_range(-.08,.08))
			var way: Vector3 = (out*row[2]+face*(1.-row[2]*.8)).normalized()
			var up: Vector3 = (face-out*(1.-row[2])).normalized()
			var hue := tone.lerp(pale,luck.randf_range(0.,.55))
			blade(at,way,up,row[1]*luck.randf_range(.9,1.08),row[1]*slim,.12,.22,Vector2(5,luck.randf()),hue,2 if tier==0 else 1)

## 붉은 겹꽃이 덮인 수양복사. N051 신사 마당. 높이 2.9m, 수관 너비 1.9m.
func peach(look: int) -> void:
	var bark := paint("5a4a40")
	var deep := paint(["b01a42","c9527c"][look%2])
	var pale := paint(["e04a6e","eeb2c8"][look%2])
	var crown := Vector3(.06,2.15,.03)
	stalk(smooth_line([Vector3.ZERO,Vector3(.05,.55,.02),Vector3(-.02,1.15,-.03),Vector3(.05,1.75,.02),crown],3),.050,.026,bark,[10,7,5][tier],true)
	for k in 6:
		# 밑동의 뿌리목
		var turn := k*TAU/6.
		stalk([Vector3(cos(turn)*.02,.16,sin(turn)*.02),Vector3(cos(turn)*.10,-.04,sin(turn)*.10)],.045,.020,bark,5,true)
	var twigs := 66
	for v in twigs:
		var turn := v*2.39996+look
		var far := luck.randf_range(.35,1.)
		var out := Vector3(cos(turn),0,sin(turn))
		var from := Vector3(.04,luck.randf_range(1.62,2.12),.02)
		var peak := from+out*far*.42+Vector3(0,luck.randf_range(.22,.62)*(1.15-far*.55),0)
		var drop := luck.randf_range(.45,1.05)*(.45+.55*far)
		var tip := peak+out*far*luck.randf_range(.34,.52)+Vector3(luck.randf_range(-.08,.08),-drop,luck.randf_range(-.08,.08))
		var line := smooth_line([from,from.lerp(peak,.55)+Vector3(0,.06,0),peak,peak.lerp(tip,.5)+out*.10*far+Vector3(0,.06,0),tip],[4,3,2][tier])
		if tier<2 or v%2:
			stalk(line,.0065,.0020,bark,[5,4,3][tier])
		var long := 0.
		for k in line.size()-1:
			long += (line[k] as Vector3).distance_to(line[k+1])
		var step: float = [.034,.046,.090][tier]
		var many := int(long*.86/step)
		for i in many:
			var f := (.14+.86*(i+luck.randf())/many)*(line.size()-1)
			var j := mini(int(f),line.size()-2)
			var at: Vector3 = (line[j] as Vector3).lerp(line[j+1],f-j)
			var spin := luck.randf()*TAU
			var face := (Vector3(cos(spin),luck.randf_range(-.35,.6),sin(spin))+out*.5).normalized()
			# 위쪽과 바깥쪽 꽃이 밝다.
			var lit := lerpf(.62,1.,clampf((at.y-1.3)*.55+Vector2(at.x,at.z).length()*.45,0.,1.))
			var size := luck.randf_range(.024,.031)
			if tier==0:
				rosette(at+face*.010,face,[[6,size,.92],[5,size*.78,.66]],.92,deep*lit,pale*lit)
			else:
				rosette(at+face*.010,face,[[5,size*(1.28 if tier==1 else 2.1),.80]] if tier==2 else [[5,size*1.22,.88],[4,size*.85,.55]],1.05,deep*lit,pale*lit)
			if i%9==4 and tier<2:
				blade(at,(face+Vector3(0,.3,0)).normalized(),Vector3.UP,.046,.013,.3,.2,Vector2(1,luck.randf()),paint("6d8a45"),2)

## 축대 돌 틈에 뿌리를 두고 앞(+z)으로 늘어지는 소국. N081 찻집 골목. 원점은 뿌리, 너비 1.1m, 늘어짐 .75m.
func mum(look: int) -> void:
	var white: Array = [["e6e3d2","f6f4ea"],["8e5c86","bd93b4"],["d9b9bd","efdcdc"],["d9c98a","f1e8c2"]][look%4]
	for v in 44:
		var x := luck.randf_range(-.46,.46)
		var foot := Vector3(x*.55,luck.randf_range(-.10,.10),0.)
		var rise := luck.randf_range(.02,.26)
		var far := luck.randf_range(.12,.34)
		var fall := luck.randf_range(-.10,.62)
		var top := foot+Vector3(x*.35,rise,far*.6)
		var tip := top+Vector3(x*.30+luck.randf_range(-.06,.06),-fall,far*.55)
		var line := smooth_line([foot,foot.lerp(top,.6)+Vector3(0,.03,0),top,tip],[3,2,2][tier])
		if tier<2:
			stalk(line,.0030,.0016,paint("5f7a45"),3)
		for k in range(1,line.size()):
			for n in ([5,4,2][tier]):
				var at: Vector3 = (line[k] as Vector3).lerp(line[k-1],luck.randf())
				var turn := luck.randf()*TAU
				var out := Vector3(cos(turn),luck.randf_range(-.3,.4),absf(sin(turn))*.8+.2).normalized()
				var size: float = luck.randf_range(.8,1.2)*[1.,1.15,1.7][tier]
				blade(at,out,(Vector3.UP+Vector3(0,0,.6)).normalized(),.050*size,.030*size,.4,.2,Vector2(1,luck.randf()),paint(["3f6432","4d763c","36572c"][luck.randi()%3]),[3,2,1][tier])
		# 가지 끝에 여러 송이가 모여 핀다.
		if fall>.50 and v%2:
			continue
		for f in ([13,11,7][tier]):
			var at := tip.lerp(top,luck.randf()*.70)+Vector3(luck.randf_range(-.075,.075),luck.randf_range(-.03,.065),luck.randf_range(.0,.05))
			var face := Vector3(luck.randf_range(-.5,.5),luck.randf_range(.25,.9),luck.randf_range(.5,1.)).normalized()
			var size: float = luck.randf_range(.019,.025)*[1.,1.1,1.6][tier]
			rosette(at,face,[[12,size,.95],[7,size*.68,.72]] if tier==0 else ([[8,size,.92]] if tier==1 else [[5,size,.9]]),.42 if tier==0 else (.72 if tier==1 else 1.),paint(white[0]),paint(white[1]))
			if tier<2:
				bead(at+face*.002,face,.0042,paint("d8a92c"))

func bead(at: Vector3,up: Vector3,r: float,tone: Color) -> void:
	var a := up.cross(Vector3(.3,.2,.9)).normalized()
	for i in 4:
		var p := a.rotated(up,i*TAU/4.)
		var q := a.rotated(up,(i+1)*TAU/4.)
		for row: Array in [[at+up*r,up],[at+q*r,q],[at+p*r,p]]:
			dot(row[0],row[1],Vector2.ZERO,Vector2.ZERO,tone)

# 나팔 모양 꽃 한 송이. rings 는 [길이 방향 자리, 반지름] 이고 lobe 는 끝이 다섯 갈래로 패인 정도다.
func funnel(at: Vector3,axis: Vector3,rings: Array,lobe: float,tone: Color,mark: Vector2) -> void:
	var sides: int = [25,15,10][tier]
	var a := axis.cross(Vector3(.3,.9,.2)).normalized().rotated(axis,luck.randf()*TAU)
	var last := rings.size()-1
	var spot := func(j: int,i: int) -> Array:
		var turn := float(i)/sides*TAU
		var out := a.rotated(axis,turn)
		var part := float(i)/sides*5.
		var y := float(j)/last
		var dip := 1.-lobe*pow(absf(fposmod(part,1.)-.5)*2.,2.2)*smoothstep(.55,1.,y)
		var ripple := sin(turn*5.+1.)*.05*lobe*smoothstep(.7,1.,y)
		var here: Array = rings[j]
		var before: Array = rings[maxi(j-1,0)]
		var after: Array = rings[mini(j+1,last)]
		var slope := Vector2(after[0]-before[0],after[1]-before[1]).normalized()
		return [at+axis*(here[0]+ripple*.05)+out*here[1]*dip,(axis*slope.y-out*slope.x).normalized(),Vector2(part,y)]
	for j in last:
		for i in sides:
			var p: Array = spot.call(j,i)
			var q: Array = spot.call(j,i+1)
			var r: Array = spot.call(j+1,i)
			var s: Array = spot.call(j+1,i+1)
			q[2].x = p[2].x+5./sides
			s[2].x = q[2].x
			for row: Array in [p,q,r,q,s,r]:
				dot(row[0],row[1],row[2],mark,tone)

## 담 위에서 앞(+z)으로 늘어지는 능소화. 원점은 담 위 끝 가운데, 너비 1.8m, 늘어짐 1.2m.
func trumpet(look: int) -> void:
	var bark := paint("6e5a42")
	for v in 13:
		var x := lerpf(-.85,.85,(v+.5)/13.)+luck.randf_range(-.06,.06)
		var line := [Vector3(x*.8,.02,-.18),Vector3(x*.92,luck.randf_range(.04,.12),.0),Vector3(x,-.06,.13)]
		var long := luck.randf_range(.30,1.05)
		var drift := luck.randf_range(-.16,.16)
		for k in 4:
			line.append(Vector3(x+drift*(k+1)/4.+luck.randf_range(-.02,.02),-.06-long*(k+1)/4.,.15+.03*sin(k*1.7+v)))
		line = smooth_line(line,3)
		if tier<2:
			stalk(line,.0065,.0025,bark,4)
		var each := 2 if tier==2 else 1
		for k in range(1,line.size(),each):
			for both in 2:
				var way := (Vector3((-1. if both else 1.)*luck.randf_range(.5,1.),luck.randf_range(-.75,.10),luck.randf_range(.15,.9))).normalized()
				pinnate((line[k] as Vector3).lerp(line[k-1],luck.randf()*.8),way)
		if v%3==1 and long<.6:
			continue
		# 가지 끝에 마주 달린 꽃송이
		var tip: Vector3 = line[-1]
		var drop := luck.randf_range(.16,.26)
		var curve := [tip,tip+Vector3(0,-drop*.5,.04),tip+Vector3(0,-drop,.05)]
		if tier<2:
			stalk(curve,.003,.002,paint("7f8f4d"),3)
		for f in 9:
			var y := f/8.
			var from: Vector3 = (curve[0] as Vector3).lerp(curve[2],y)
			var turn := f*PI*.62+v
			var axis := Vector3(cos(turn)*.8,luck.randf_range(-.35,.15),.35+sin(turn)*.65).normalized()
			var neck := from+axis*.028+Vector3(0,-.006,0)
			if tier<2:
				stalk([from,neck],.0016,.0019,paint("93a058"),3)
			var tone := paint(["e8662c","ee7a3a","e2572a"][luck.randi()%3])
			if y>.78:
				# 아직 다물린 봉오리
				stalk([neck,neck+axis*.018,neck+axis*.034,neck+axis*.044],.0045,.0065,paint("dd7440"),5)
				bead(neck+axis*.043,axis,.0066,paint("d9653a"))
				continue
			if tier<2:
				stalk([neck-axis*.002,neck+axis*.016],.0055,.0075,paint("b7a95c"),5)
			funnel(neck+axis*.010,axis,[[0.,.0055],[.018,.0085],[.034,.0150],[.044,.0245],[.047,.0345],[.043,.0405]],.30,tone,Vector2(4,1))

# 깃꼴겹잎. 작은 잎 일곱 장.
func pinnate(at: Vector3,way: Vector3) -> void:
	var long := luck.randf_range(.15,.22)
	var end := at+way*long+Vector3(0,-.04,0)
	if tier<2:
		stalk([at,end],.0018,.001,paint("7c8f48"),3)
	var side := way.cross(Vector3.UP).normalized()
	var tone := paint(["335c27","3f6d2e","2c5224","527f36"][luck.randi()%4])
	for i in (4 if tier==2 else 7):
		var f := 1. if i==(3 if tier==2 else 6) else .30+(i/2)*(.5 if tier==2 else .27)
		var out := way if f==1. else (side*(1. if i%2 else -1.)+way*.45).normalized()
		var size: float = luck.randf_range(.85,1.12)*(1.5 if tier==2 else 1.)
		blade(at.lerp(end,f),(out+Vector3(0,-.25,0)).normalized(),(Vector3.UP+Vector3(0,0,.5)).normalized(),.070*size,.036*size,.35,.18,Vector2(1,luck.randf()),tone,[4,2,1][tier])

## 고리 받침을 세운 화분 나팔꽃. 여름 골목 문 앞에 놓는다. 높이 90cm 남짓.
func asagao(look: int) -> void:
	pot([Vector2(.085,0),Vector2(.092,.012),Vector2(.120,.155),Vector2(.132,.160),Vector2(.132,.185),Vector2(.118,.185),Vector2(.112,.165)],[["3f5f86","2f4a6e"],["8d5a42","744733"],["6e6f6b","575854"]][look%3])
	var cane := paint("4c6b45") if look==0 else paint("a98f5c")
	for i in 3:
		var turn := i*TAU/3.+.4
		stalk([Vector3(cos(turn)*.095,.15,sin(turn)*.095),Vector3(cos(turn)*.125,.88,sin(turn)*.125)],.0042,.0042,cane,5,true)
	for h: float in [.36,.60,.84]:
		var ring := []
		var r := .100+(h-.15)*.034+.004
		for i in 17:
			ring.append(Vector3(cos(i*TAU/16.)*r,h,sin(i*TAU/16.)*r))
		stalk(ring,.0022,.0022,paint("dcdcd4"),3,true)
	var hues: Array = [["4a4fb8","5a63c8"],["7b3f9c","8f4fb0"],["b83a6c","c84f80"]][look%3]
	for v in 3:
		var line := []
		for k in 15:
			var f := k/14.
			var turn := v*TAU/3.+f*5.2
			var r := .100+f*.026+luck.randf_range(-.008,.014)
			line.append(Vector3(cos(turn)*r,.17+f*luck.randf_range(.70,.76),sin(turn)*r))
		if tier<2:
			stalk(line,.0022,.0015,paint("6b7d40"),3)
		for k in range(0,15):
			for more in (1 if tier==2 else 2):
				var from: Vector3 = (line[k] as Vector3).lerp(line[mini(k+1,14)],more*.5)
				var fan := Vector3(from.x,0,from.z).normalized().rotated(Vector3.UP,luck.randf_range(-1.1,1.1))
				var grip := from+(fan+Vector3(0,.35,0)).normalized()*luck.randf_range(.02,.06)
				if tier<2:
					stalk([from,grip],.0013,.001,paint("7f9150"),3)
				var big := luck.randf_range(.8,1.15)*(1.1-.35*k/14.)
				blade(grip-fan*.01,(fan+Vector3(0,-.45,0)).normalized(),(fan+Vector3.UP).normalized(),.092*big,.110*big,.30,.10,Vector2(2,luck.randf()),paint(["3d6b2e","4a7a36","345e28","5d8c41"][luck.randi()%4]),[4,2,1][tier])
			var at: Vector3 = line[k]
			var out := Vector3(at.x,0,at.z).normalized().rotated(Vector3.UP,luck.randf_range(-.8,.8))
			if (k*3+v*2+look)%7==0 or (k*3+v*2+look)%7==3 and k>5:
				var axis := (out.rotated(Vector3.UP,luck.randf_range(-.5,.5))+Vector3(0,luck.randf_range(.05,.45),0)).normalized()
				var foot := at+axis*.065
				if tier<2:
					stalk([at,foot],.0014,.0016,paint("7f9150"),3)
				funnel(foot,axis,[[0.,.0028],[.020,.0050],[.034,.0100],[.043,.0200],[.047,.0300],[.0465,.0360]],.07,paint(hues[0]).lerp(paint(hues[1]),luck.randf()),Vector2(4,0))
			elif k%5==2 and tier<2:
				# 돌돌 말린 봉오리
				var up := (out*.5+Vector3.UP).normalized()
				stalk([at,at+up*.03,at+up*.045,at+up*.062],.0016,.0008,paint("8a96b4"),4)

func pot(profile: Array,tones: Array) -> void:
	var sides: int = [28,16,10][tier]
	var high := paint(tones[0])
	var low := paint(tones[1])
	for j in profile.size()-1:
		var p: Vector2 = profile[j]
		var q: Vector2 = profile[j+1]
		var slope := (q-p).normalized()
		for i in sides:
			var a := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/sides)
			var b := Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/sides)
			var na := (a*slope.y-Vector3.UP*slope.x).normalized()
			var nb := (b*slope.y-Vector3.UP*slope.x).normalized()
			var up := Vector3.UP
			var foot := low.lerp(high,clampf(p.y/.12,0.,1.))
			var brim := low.lerp(high,clampf(q.y/.12,0.,1.))
			for row: Array in [[a*p.x+up*p.y,na],[b*p.x+up*p.y,nb],[a*q.x+up*q.y,na],[b*p.x+up*p.y,nb],[b*q.x+up*q.y,nb],[a*q.x+up*q.y,na]]:
				dot(row[0],row[1],Vector2.ZERO,Vector2(0,-1),brim if absf(row[0].y-q.y)<1e-5 else foot)
	var inner: Vector2 = profile[-1]
	for i in sides:
		for turn: Array in [[0.,0.],[i*TAU/sides,inner.x],[(i+1)*TAU/sides,inner.x]]:
			dot(Vector3(cos(turn[0])*turn[1],inner.y,sin(turn[0])*turn[1]),Vector3.UP,Vector2.ZERO,Vector2(0,-1),paint("3e3022"))
