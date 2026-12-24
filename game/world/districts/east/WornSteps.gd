extends RefCounted
## 오래 밟혀 닳은 시멘트 계단. 구워 둔 네모난 계단 위에 2 cm쯤 덧씌워 모서리를 둥글리고 이를 뺀다.
## 신사 위 사거리와 북쪽 능선으로 오르는 돌계단에 쓴다. 자리는 tools/world/four_steps.py · shrine_rise.py와 같다.
const LIFT := .026
## 앞턱이 들쭉날쭉 내민 거리. 바위를 다듬은 계단에 준다.
var wander := 0.
## 챌면에 앉은 때의 짙기
var grime := 1.
var dice := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var tool := SurfaceTool.new()

func _init(seed_index: int) -> void:
	dice.seed = seed_index
	noise.seed = seed_index
	noise.frequency = .9
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)

## from은 첫 줄의 두 끝, rows는 [오른쪽 끝, 왼쪽 끝, 단 수, 끝 높이]다. 단 수가 0이면 참이다.
func run(from: Array,level: float,rows: Array) -> void:
	var edge := from
	var y := level
	for row: Array in rows:
		var count := maxi(1,row[2])
		for i in count:
			var a := [(edge[0] as Vector2).lerp(row[0],float(i)/count),(edge[1] as Vector2).lerp(row[1],float(i)/count)]
			var c := [(edge[0] as Vector2).lerp(row[0],float(i+1)/count),(edge[1] as Vector2).lerp(row[1],float(i+1)/count)]
			var y0 := lerpf(y,row[3],float(i)/count)
			var y1 := lerpf(y,row[3],float(i+1)/count)
			if row[2]==0:
				landing(a,c,y0,y1)
			elif y1>=y0:
				step(a,c,y0,y1)
			else:
				# 내려가는 계단은 아래에서 올려다본 차례로 뒤집는다.
				step([c[1],c[0]],[a[1],a[0]],y1,y0)
		edge = [row[0],row[1]]
		y = row[3]

func put(p: Vector2,y: float,dirt: float,uv: Vector2) -> void:
	var blot := smoothstep(.0,.45,noise.get_noise_2d(p.x*1.3,p.y*1.3))
	var fine := noise.get_noise_2d(p.x*7.,p.y*7.+y*3.)
	var dark := clampf(dirt+.30*blot+.14*fine,0.,.85)
	var moss := clampf((dirt-.38)*1.6*(.5+noise.get_noise_2d(p.x*2.+30.,p.y*2.)),0.,.6)
	var tone := Color(1.-dark,1.-dark*.99,1.-dark*.96).lerp(Color(.34,.40,.20),moss)
	tool.set_color(tone)
	tool.set_uv(uv)
	tool.add_vertex(Vector3(p.x,y,-p.y))

# a는 앞선, c는 뒷선의 두 끝(오르는 사람의 오른쪽, 왼쪽)이다.
func step(a: Array,c: Array,low: float,high: float) -> void:
	var wide := (a[0] as Vector2).distance_to(a[1])
	var ahead: Vector2 = (((c[0] as Vector2)+c[1])-((a[0] as Vector2)+a[1]))*.5
	var deep: float = ahead.length()
	ahead /= deep
	var cols := maxi(4,roundi(wide/.16))
	var shift := Vector2(dice.randf(),dice.randf())*3.
	var grid := []
	for k in cols+1:
		var t := float(k)/cols
		var front: Vector2 = (a[0] as Vector2).lerp(a[1],t)
		var back: Vector2 = (c[0] as Vector2).lerp(c[1],t)
		# 사람이 밟는 가운데가 더 닳고, 드문드문 이가 빠졌다.
		var mid := 1.-pow(absf(t*2.-1.),2.5)
		var wear := .004*mid+.005*maxf(0.,noise.get_noise_2d(front.x*5.,front.y*5.))
		var chip := .020*smoothstep(.22,.5,noise.get_noise_2d(front.x*9.+50.,front.y*9.+high*4.))
		var side := maxf(0.,1.-minf(t,1.-t)*wide/.22)
		var jut := wander*clampf(.5+1.6*noise.get_noise_2d(front.x*1.4+9.,front.y*1.4+high*7.),0.,1.)
		var row := []
		var top := high+LIFT-wear
		for q: Array in [[-.016,low+.012,.62],[-.020,lerpf(low,high,.55),.34],[-.018+chip*.6,top-.030-chip*.5,.12],[-.006+chip,top-.007-chip*.25,-.04],[.030+chip,top,-.02],[deep*.55,top+.001,.05],[deep-.05,high+LIFT,.30],[deep-.002,high+LIFT+.004,.62]]:
			var p: Vector2 = front+ahead*(q[0]-jut) if q[0]<.2 else front.lerp(back,q[0]/deep)
			row.append([p,q[1],q[2]*(grime if q[2]>.3 and q[0]<0. else 1.)+.42*side,shift+Vector2(t*wide,(q[0] if q[0]>0. else 0.)-(q[1]-high))])
		grid.append(row)
	for k in cols:
		for j in 7:
			# 앞턱의 모가 살도록 세운 면, 깎인 모서리, 디딤면을 따로 매끄럽게 한다.
			tool.set_smooth_group(0 if j<2 else 1 if j<4 else 2)
			quad(grid[k][j],grid[k+1][j],grid[k+1][j+1],grid[k][j+1])
	# 옆구리
	tool.set_smooth_group(3)
	for k: int in [0,cols]:
		var row: Array = grid[k]
		for j in range(1,7):
			var foot := [row[j][0],low-.05,.5,row[j][3]+Vector2(0,.2)]
			var next := [row[j+1][0],low-.05,.5,row[j+1][3]+Vector2(0,.2)]
			if k==0:
				quad(foot,row[j],row[j+1],next)
			else:
				quad(next,row[j+1],row[j],foot)

func quad(a: Array,b: Array,c: Array,d: Array) -> void:
	for q: Array in [a,b,c,a,c,d]:
		put(q[0],q[1],q[2],q[3])

func landing(a: Array,c: Array,y0: float,y1: float) -> void:
	var wide := (a[0] as Vector2).distance_to(a[1])
	var deep: float = ((a[0] as Vector2)+a[1]).distance_to((c[0] as Vector2)+c[1])*.5
	var cols := maxi(2,roundi(wide/.35))
	var rows := maxi(1,roundi(deep/.35))
	var at := func(k: int,j: int) -> Array:
		var t := float(k)/cols
		var s := float(j)/rows
		var p: Vector2 = (a[0] as Vector2).lerp(a[1],t).lerp((c[0] as Vector2).lerp(c[1],t),s)
		var side := maxf(0.,1.-minf(t,1.-t)*wide/.35)
		return [p,lerpf(y0,y1,s)+LIFT-.004,.08+.40*side,p]
	tool.set_smooth_group(2)
	for k in cols:
		for j in rows:
			quad(at.call(k,j),at.call(k+1,j),at.call(k+1,j+1),at.call(k,j+1))

func mesh() -> ArrayMesh:
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	return tool.commit()
