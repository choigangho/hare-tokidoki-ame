extends "res://world/nature/Glory.gd"
## 앞마당 갓돌을 넘는 줄기. 각 집의 좌표로 벽 앞면을 따라 내려온다.
const Vine := preload("res://world/nature/Glory.gd")

func terrace(edge: float,upper: bool) -> void:
	leaves.rng.seed = 2101 if upper else 2093
	if upper:
		trailing(-6.12,edge,.82,1.29)
		trailing(2.32,edge,1.34,.97)
		trailing(5.73,edge,.85,.58)
		# 돌아 내려가는 계단의 옆면과 층계참 모서리.
		trailing(-2.92,edge+.858,.92,1.83)
		returning_corner(edge)
	else:
		trailing(-5.42,edge,1.09,.73)
		trailing(.28,edge,1.41,.94)
		trailing(5.96,edge,.87,1.16)
	finish_vines()
	finish_parts()
	for child: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 53.
		child.visibility_range_end_margin = 5.

func returning_corner(edge: float) -> void:
	var flank := Vine.new()
	flank.leaves.rng.seed = 312
	flank.position = Vector3(-2.325,0,edge+.43)
	flank.rotation.y = PI*.5
	add_child(flank)
	for j in range(6):
		tendril(flank,Vector3(-.31+.121*j,-.42,0.),1.18+.74*cos(1.48*j),.42*j)
	flank.finish_vines()
	flank.finish_parts()

func trailing(x: float,edge: float,width: float,drop: float) -> void:
	var rng := leaves.rng
	var count := ceili(width/.104)
	for i in range(count):
		var t := (i+.5)/count
		var at := Vector3(x+(t-.5)*width,-.4,edge+.045)
		var amount := drop*(.42+.58*sin(PI*t))*rng.randf_range(.52,1.39)
		tendril(self,at,amount,rng.randf()*TAU)

func tendril(bed: Vine,root: Vector3,drop: float,phase: float,ivy := false,frame:=Basis.IDENTITY) -> void:
	var rng: RandomNumberGenerator = bed.leaves.rng
	var branch := root-frame.z*.24-Vector3.UP*.07
	var count := ceili(drop/.068)
	var lean := rng.randf_range(-.16,.16)
	for i in range(-2,count):
		var t := maxf(0.,float(i)/count)
		var next := root+frame*Vector3(lean*t+.045*sin(8.*t+phase),-.068*i,.045+.029*cos(11.*t+phase))
		if i<0:
			next -= frame.z*.081*(-i)
			next.y -= .035
		bed.span(branch,next,.006,.006,GREEN)
		branch = next
		var side := -1. if i%2==0 else 1.
		var tip := branch+frame*Vector3(side*rng.randf_range(.018,.059),.019,rng.randf_range(.017,.048))
		bed.span(branch,tip,.0035,.0035,GREEN)
		var tint := Color("305334").lerp(Color("93ad4d"),rng.randf_range(.05,.68)+.21*t)
		var length_m := rng.randf_range(.081,.143)*(1.-.39*t)
		var angle := rng.randf_range(-.87,.87)
		if ivy:
			ivy_leaf(tip,length_m,tint,side,angle,frame)
		else:
			bed.heart(tip,length_m,tint,side,angle)

func coffee_wall() -> void:
	# 찻집 뒤 석축은 아래로 갈수록 길 쪽으로 기울어진다.
	position = Vector3(19.,26.74,-95.)
	rotation.x = -.289
	leaves.rng.seed = 2254
	for patch: Vector3 in [Vector3(.46,.86,1.23),Vector3(1.67,.41,.73),Vector3(2.41,1.12,1.65)]:
		var count := ceili(patch.y/.091)
		for i in count:
			var t := (i+.5)/count
			var x := patch.x+(t-.5)*patch.y
			var root := Vector3(x,maxf(0.,x-1.)*.08-.026,.021)
			var drop := patch.z*(.4+.6*sin(PI*t))*leaves.rng.randf_range(.52,1.17)
			tendril(self,root,drop,leaves.rng.randf()*TAU,true)
	finish_bank()

func port_wall(crest: Array) -> void:
	# 벽면에 붙은 줄기만 내린다. 뿌리마다 석축의 두 윗점 사이에서 높이와 깊이를 구한다.
	var first: Array = crest.front()
	var last: Array = crest.back()
	position = Vector3(first[0],first[1],first[2])
	var along := Vector3(last[0]-first[0],0,last[2]-first[2]).normalized()
	basis = Basis(along,Vector3.UP,along.cross(Vector3.UP))
	var edge := PackedVector3Array()
	for row: Array in crest:
		edge.append(transform.affine_inverse()*Vector3(row[0],row[1],row[2]))
	leaves.rng.seed = 22973
	var j := 1
	# 담이 가장 높은 가게 계단 앞은 길게, 낮은 모서리는 짧게 드리운다.
	for patch: Vector3 in [Vector3(.75,1.03,.91),Vector3(3.22,2.22,1.58),
			Vector3(5.02,.85,.65),Vector3(8.85,1.5,1.29),Vector3(10.05,.71,.62),
			Vector3(13.1,1.51,.69),Vector3(15.74,1.18,.5)]:
		var count := ceili(patch.y/.103)
		for i in count:
			var t := (i+.5)/count
			var x := patch.x+(t-.5)*patch.y
			while j<edge.size()-1 and edge[j].x<x:
				j += 1
			var root := edge[j-1].lerp(edge[j],inverse_lerp(edge[j-1].x,edge[j].x,x))
			var drop := patch.z*(.36+.64*sin(PI*t))*leaves.rng.randf_range(.48,1.2)
			tendril(self,root+Vector3(0,-.036,.027),drop,leaves.rng.randf()*TAU,true)
	finish_bank()

func finish_bank() -> void:
	finish_vines()
	finish_parts()
	for child: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 48.
		child.visibility_range_end_margin = 5.

func ivy_leaf(root: Vector3,length_m: float,tint: Color,side: float,angle: float,frame:=Basis.IDENTITY) -> void:
	# 가까운 석축의 담쟁이는 세 갈래로 갈라진다. 가운데 잎맥을 솟게 하고 끝은 벽으로 말아 넣는다.
	var down := frame*Vector3(.36*side,-1,.34).normalized().rotated(Vector3.BACK,angle)
	var across := down.cross(frame.z).normalized().rotated(down,angle*.67)
	var out := down.cross(across)
	var mid := root+length_m*(down*.37-out*.088)
	var point := root+length_m*(down+out*.078)
	var shade := tint.darkened(.35)
	for s: float in [-1.,1.]:
		var width := across*s*length_m
		var shoulder := root+width*.25-length_m*down*.14
		var rim := root+width*.42-length_m*down*.045
		var corner := root+width*.54+length_m*(down*.35+out*.042)
		var cut := root+width*.245+length_m*(down*.372-out*.018)
		var tooth := root+width*.27+length_m*down*.565
		var rib := mid+width*.014+out*.008*length_m
		leaves.face(root,shoulder,rim,shade,tint)
		leaves.face(root,rim,rib,shade,tint)
		leaves.face(rib,rim,corner,shade,tint)
		leaves.face(rib,corner,cut,shade,tint)
		leaves.face(rib,cut,tooth,shade,tint)
		leaves.face(rib,tooth,point,shade,tint.lightened(.045))
		leaves.face(root,rib,mid,tint,tint.lightened(.19))
		leaves.face(mid,rib,point,tint.lightened(.19),tint.lightened(.045))
	pin(root,length_m,.012)

# 경사진 갓돌 위를 따라 줄기마다 출발 높이를 다르게 한다.
func stair_bank(rows: Array) -> void:
	leaves.rng.seed = 14381
	var length_m := 0.
	for j in range(1,rows.size()):
		var a: Array = rows[j-1]
		var b: Array = rows[j]
		var start := Vector3(a[0],a[2],-a[1])
		var end := Vector3(b[0],b[2],-b[1])
		var along := (end-start)*Vector3(1,0,1)
		var width := along.length()
		var count := ceili(width/.094)
		var frame := Basis(-along.normalized(),Vector3.UP,Vector3.UP.cross(along.normalized()))
		for i in count:
			var t := (i+.5)/count
			var x := length_m+t*width
			for patch: Vector3 in [Vector3(.96,.76,.69),Vector3(3.34,1.84,1.59),
					Vector3(6.47,.81,1.22),Vector3(8.51,2.34,2.05),Vector3(11.8,1.28,1.18)]:
				var u := absf(x-patch.x)*2./patch.y
				if u>=1.:
					continue
				var amount := patch.z*(1.-.68*u*u)*leaves.rng.randf_range(.46,1.26)
				var root := start.lerp(end,t)-Vector3.UP*.052
				tendril(self,root,amount,leaves.rng.randf()*TAU,true,frame)
		length_m += width
	finish_bank()
