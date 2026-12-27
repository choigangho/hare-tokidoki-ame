class_name HareBurrow extends RefCounted
## 위에서 본 칸(40cm)으로 땅속 방과 길을 판다. 판 칸끼리는 이어지고, 파지 않은 쪽에는 벽이 선다.
## 이웃한 칸의 바닥이나 천장 높이가 다르면 그 사이를 면으로 메운다. 흙벽은 울퉁불퉁하게, 집 안은 반듯하게 나온다.
const CELL := .4
var form: HareForm
var cells := {}
## 벽을 세우지 않는 칸. 다른 덩어리로 이어지는 데다.
var open := {}
## 계단 밑에 까는, 보이지 않는 비탈
var hidden := PackedVector3Array()
var hidden_kind := "stone"
var bumps := FastNoiseLite.new()

func _init(into: HareForm) -> void:
	form = into
	bumps.seed = 5
	bumps.frequency = .42
	bumps.fractal_octaves = 2

static func key(x: float,z: float) -> Vector2i:
	return Vector2i(floori(x/CELL+.001),floori(z/CELL+.001))

## 네모난 자리를 판다. floor_at 은 (x,z)→바닥 높이. steps 면 칸마다 평평한 계단이 된다.
func dig(low: Vector2,high: Vector2,floor_at: Callable,tall: float,look: Array,rough := 0.,steps := false) -> void:
	var a := key(low.x,low.y)
	var b := key(high.x,high.y)
	var region := {"at":floor_at,"tall":tall,"look":look,"rough":rough,"steps":steps}
	for i in range(a.x,b.x):
		for k in range(a.y,b.y):
			cells[Vector2i(i,k)] = region

func pass_through(low: Vector2,high: Vector2) -> void:
	var a := key(low.x,low.y)
	var b := key(high.x,high.y)
	for i in range(a.x,b.x):
		for k in range(a.y,b.y):
			open[Vector2i(i,k)] = true

static func flat(y: float) -> Callable:
	return func(_x: float,_z: float) -> float: return y

func height(cell: Vector2i,corner: Vector2i) -> float:
	var region: Dictionary = cells[cell]
	var p := (Vector2(cell)+Vector2(.5,.5))*CELL if region.steps else Vector2(corner)*CELL
	return region.at.call(p.x,p.y)

# 한 모서리에 닿은 칸 가운데 가장 반듯한 것을 따른다. 집과 흙길의 이음매가 벌어지지 않는다.
func coarse(corner: Vector2i) -> float:
	var least := INF
	for by: Vector2i in [Vector2i.ZERO,Vector2i(-1,0),Vector2i(0,-1),Vector2i(-1,-1)]:
		if cells.has(corner+by):
			least = minf(least,cells[corner+by].rough)
	return 0. if least==INF else least

func spot(corner: Vector2i,y: float,lift: float) -> Vector3:
	var p := Vector3(corner.x*CELL,y,corner.y*CELL)
	var much := coarse(corner)
	if much<=0.:
		return p
	return p+Vector3(bumps.get_noise_3d(p.x,p.y,p.z)*much,bumps.get_noise_3d(p.x+50.,p.y,p.z)*much*lift,bumps.get_noise_3d(p.x,p.y+50.,p.z)*much)

func build() -> void:
	for cell: Vector2i in cells:
		var region: Dictionary = cells[cell]
		var c: Array[Vector2i] = [cell,cell+Vector2i(1,0),cell+Vector2i(1,1),cell+Vector2i(0,1)]
		var low := PackedFloat32Array()
		for one in c:
			low.append(height(cell,one))
		if region.look[0]!="":
			form.quad(region.look[0],spot(c[0],low[0],.12),spot(c[1],low[1],.12),spot(c[2],low[2],.12),spot(c[3],low[3],.12),not region.steps)
		if region.steps:
			# 계단은 눈에만 단으로 보이고 발은 그 밑의 비탈을 밟는다. 엎드려도 걸리지 않는다.
			ramp(region,c)
		var t: float = region.tall
		if region.look[2]!="":
			form.quad(region.look[2],spot(c[3],low[3]+t,1.),spot(c[2],low[2]+t,1.),spot(c[1],low[1]+t,1.),spot(c[0],low[0]+t,1.))
		var sides: Array[Vector2i] = [Vector2i(0,-1),Vector2i(1,0),Vector2i(0,1),Vector2i(-1,0)]
		for s in range(4):
			var a := c[s]
			var b := c[(s+1)%4]
			var ya := low[s]
			var yb := low[(s+1)%4]
			var next := cell+sides[s]
			if not cells.has(next):
				if not open.has(next):
					wall(region.look[1],a,b,ya,yb,ya+t,yb+t,.12,1.)
				continue
			# 이웃이 더 높으면 턱이, 이웃 천장이 더 낮으면 처마가 이쪽을 본다.
			var other: Dictionary = cells[next]
			var na := height(next,a)
			var nb := height(next,b)
			if na>ya+.002 or nb>yb+.002:
				wall(other.look[0] if other.look[0]!="" else region.look[1],a,b,ya,yb,maxf(na,ya),maxf(nb,yb),.12,.12,not (region.steps or other.steps))
			if na+other.tall<ya+t-.002 or nb+other.tall<yb+t-.002:
				wall(region.look[1],a,b,minf(na+other.tall,ya+t),minf(nb+other.tall,yb+t),ya+t,yb+t,1.,1.)
	if not hidden.is_empty():
		form.add_child(HareForm.body_of(hidden,HareRough.LOOKS[hidden_kind][4]))

func ramp(region: Dictionary,c: Array[Vector2i]) -> void:
	var p: Array[Vector3] = []
	for one in c:
		var y := INF
		for by: Vector2 in [Vector2(.5,.5),Vector2(-.5,.5),Vector2(.5,-.5),Vector2(-.5,-.5)]:
			var at := (Vector2(one)+by)*CELL
			y = minf(y,region.at.call(at.x,at.y))
		p.append(Vector3(one.x*CELL,y,one.y*CELL))
	hidden.append_array([p[0],p[1],p[2],p[0],p[2],p[3]])
	hidden_kind = region.look[0]
	# 울퉁불퉁한 옆벽이 바깥으로 물러난 데로 빠지지 않게 벽 뒤까지 넓힌다.
	for i in range(4):
		var out: Vector2i = [Vector2i(0,-1),Vector2i(1,0),Vector2i(0,1),Vector2i(-1,0)][i]
		if not cells.has(c[0]+out):
			var by := Vector3(out.x,0,out.y)*CELL
			var a := p[i]
			var b := p[(i+1)%4]
			hidden.append_array([a+by,b+by,b,a+by,b,a])

func wall(kind: String,a: Vector2i,b: Vector2i,a0: float,b0: float,a1: float,b1: float,foot: float,head: float,solid := true) -> void:
	var rows := maxi(1,roundi(maxf(a1-a0,b1-b0)/.55)) if coarse(a)+coarse(b)>0. else 1
	if coarse(a)+coarse(b)>0. and maxf(a1-a0,b1-b0)>.5:
		# 울퉁불퉁한 면끼리 어긋난 틈으로 허공이 보이지 않게 뒤에 한 겹 더 댄다.
		var along := Vector2(b-a)
		var out := Vector3(along.y,0,-along.x)*.34
		var side := Vector3(along.x,0,along.y)*.2
		var from := Vector3(a.x*CELL,0,a.y*CELL)+out-side
		var to := Vector3(b.x*CELL,0,b.y*CELL)+out+side
		form.quad("soil",from+Vector3.UP*(a1+.4),to+Vector3.UP*(b1+.4),to+Vector3.UP*(b0-.3),from+Vector3.UP*(a0-.3),false)
	for i in range(rows):
		var p := i/float(rows)
		var q := (i+1)/float(rows)
		var lift := foot if i==0 else .5
		var rise := head if i==rows-1 else .5
		form.quad(kind,spot(a,lerpf(a0,a1,q),rise),spot(b,lerpf(b0,b1,q),rise),spot(b,lerpf(b0,b1,p),lift),spot(a,lerpf(a0,a1,p),lift),solid)
