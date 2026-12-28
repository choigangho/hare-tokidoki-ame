extends RefCounted
## 영상 찍기. 토막마다 [시각, 눈 자리, 보는 자리] 를 이어 걷고, 문과 방은 놀 때와 똑같이 스스로 움직인다.
const TAKES := {
	# 빗속에서 들어와 라멘집 문을 지나 안을 둘러보고 자리에 앉기까지 한 번에
	"enter":[[0.,Vector3(-37.4,1.6,-.4),Vector3(-26.,2.9,1.2)],[3.,Vector3(-32.6,1.6,-.6),Vector3(-25.4,2.2,3.)],[5.4,Vector3(-28.6,1.6,.2),Vector3(-25.9,1.7,4.3)],[7.2,Vector3(-26.5,1.6,.9),Vector3(-26.1,1.5,5.)],[9.4,Vector3(-26.15,1.6,1.9),Vector3(-26.1,1.45,6.)],[11.2,Vector3(-26.1,1.6,2.7),Vector3(-26.1,1.42,7.)],[13.2,Vector3(-26.1,1.6,3.9),Vector3(-26.0,1.42,8.)],[15.,Vector3(-26.0,1.6,4.95),Vector3(-26.9,1.45,8.2)],[16.8,Vector3(-25.9,1.58,5.2),Vector3(-28.6,1.6,7.6)],[18.8,Vector3(-25.8,1.55,5.4),Vector3(-25.2,1.6,8.4)],[20.6,Vector3(-25.78,1.38,5.75),Vector3(-25.7,1.42,8.4)],[22.6,Vector3(-25.78,1.36,5.8),Vector3(-25.7,1.4,8.4)]],
	# 돌아 나오면 등 뒤에서 방이 눌리고 문이 닫힌다
	"leave":[[0.,Vector3(-26.,1.6,5.4),Vector3(-26.1,1.5,0.)],[1.4,Vector3(-26.1,1.6,4.5),Vector3(-26.1,1.6,-1.)],[3.4,Vector3(-26.1,1.6,2.4),Vector3(-25.,1.7,-2.)],[5.,Vector3(-25.4,1.6,.6),Vector3(-22.,1.8,1.6)],[6.4,Vector3(-25.2,1.6,-.6),Vector3(-26.1,1.5,4.2)],[9.6,Vector3(-25.6,1.6,-.9),Vector3(-26.1,1.5,4.2)]],
	# 안쪽 거리를 걷다가 장난감 가게로
	"toy":[[0.,Vector3(-12.5,1.6,1.),Vector3(-4.,2.3,-.6)],[3.,Vector3(-7.4,1.6,.9),Vector3(0.,2.,-1.4)],[5.4,Vector3(-3.6,1.6,.2),Vector3(-1.1,1.7,-3.6)],[7.2,Vector3(-1.5,1.6,-.7),Vector3(-1.25,1.5,-5.)],[8.8,Vector3(-1.25,1.6,-1.75),Vector3(-1.25,1.4,-6.)],[11.,Vector3(-1.25,1.6,-3.3),Vector3(-1.4,1.4,-7.5)],[13.4,Vector3(-1.2,1.6,-4.6),Vector3(-3.4,1.4,-7.)],[15.6,Vector3(-1.2,1.6,-4.7),Vector3(1.4,1.5,-7.4)]]}
const RATE := 15.

func spline(a: Vector3,b: Vector3,c: Vector3,d: Vector3,t0: float,t1: float,t2: float,t3: float,t: float) -> Vector3:
	# 시각이 고르지 않은 점들 사이를 튀지 않게 잇는다.
	var u := (t-t1)/(t2-t1)
	var m1 := (c-a)/maxf(t2-t0,.001)*(t2-t1)
	var m2 := (d-b)/maxf(t3-t1,.001)*(t2-t1)
	return b*(2.*u*u*u-3.*u*u+1.)+m1*(u*u*u-2.*u*u+u)+c*(-2.*u*u*u+3.*u*u)+m2*(u*u*u-u*u)

func place(town: Control,take: Array,t: float) -> void:
	var k := 0
	while k<take.size()-2 and t>take[k+1][0]:
		k += 1
	var a: Array = take[maxi(k-1,0)]
	var b: Array = take[k]
	var c: Array = take[k+1]
	var d: Array = take[mini(k+2,take.size()-1)]
	var at := spline(a[1],b[1],c[1],d[1],a[0],b[0],c[0],d[0],t)
	var to := spline(a[2],b[2],c[2],d[2],a[0],b[0],c[0],d[0],t)
	var pace: float = ((c[1]-b[1]) as Vector3).length()/(c[0]-b[0])
	at.y += .018*sin(t*TAU*1.7)*clampf(pace,0.,1.)
	town.eye.fov = 66.
	town.eye.position = at
	town.eye.look_at(to)

func play(town: Control,folder: String,title: String,from: int,to: int,every := 1) -> void:
	var take: Array = TAKES[title]
	var last := mini(to,int(take[-1][0]*RATE))
	town.clock = {"enter":0.,"leave":40.,"toy":21.}[title]
	if title=="leave":
		for shop: Node3D in town.shops:
			if shop.trade=="ramen":
				shop.gap = 1.
				shop.spread = 1.
	RenderingServer.render_loop_enabled = false
	for i in last:
		place(town,take,i/RATE)
		if i>=from and (i-from)%every==0:
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			if i>from:
				town.get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg"%[folder,title,i],.95)
			RenderingServer.render_loop_enabled = every==1
		else:
			await town.get_tree().process_frame
