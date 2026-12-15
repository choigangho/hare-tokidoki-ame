extends "res://Glory12.gd"
## 앞마당 갓돌을 넘는 줄기. 각 집의 좌표로 벽 앞면을 따라 내려온다.
const Vine := preload("res://Glory12.gd")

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

func tendril(bed: Vine,root: Vector3,drop: float,phase: float) -> void:
	var rng: RandomNumberGenerator = bed.leaves.rng
	var branch := root-Vector3.BACK*.24-Vector3.UP*.07
	var count := ceili(drop/.068)
	var lean := rng.randf_range(-.16,.16)
	for i in range(-2,count):
		var t := maxf(0.,float(i)/count)
		var next := root+Vector3(lean*t+.045*sin(8.*t+phase),-.068*i,.045+.029*cos(11.*t+phase))
		if i<0:
			next.z -= .081*(-i)
			next.y -= .035
		bed.span(branch,next,.006,.006,GREEN)
		branch = next
		var side := -1. if i%2==0 else 1.
		var tip := branch+Vector3(side*rng.randf_range(.018,.059),.019,rng.randf_range(.017,.048))
		bed.span(branch,tip,.0035,.0035,GREEN)
		var tint := Color("305334").lerp(Color("93ad4d"),rng.randf_range(.05,.68)+.21*t)
		bed.heart(tip,rng.randf_range(.081,.143)*(1.-.39*t),tint,side,rng.randf_range(-.87,.87))
