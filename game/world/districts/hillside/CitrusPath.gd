extends "res://world/buildings/Structure.gd"
## 감귤 가게에서 바다 쪽으로 내려가는 샛길. 양 끝 교차로는 비운다.
const Walk := preload("res://player/Walk.gd")
const COVER := "b2afa3"
const IRON := "686f6c"
const GAP := "414543"
const WOOD := "785843"
const SLAT := "896850"
var line := PackedVector3Array()

func edge(i: int,d: float) -> Vector3:
	var axis := line[mini(i+1,line.size()-1)]-line[maxi(0,i-1)]
	return line[i]+Vector3.UP.cross(axis).normalized()*d

func gutter(i: int,s: float) -> void:
	var a := edge(i,s*1.344)
	var b := edge(i+1,s*1.344)
	span(a-Vector3.UP*.111,b-Vector3.UP*.111,.315,.244,GAP)
	for k in range(2):
		var p := a.lerp(b,k*.5)+Vector3.UP*.016
		var q := a.lerp(b,(k+1)*.5)+Vector3.UP*.016
		var across := Vector3.UP.cross(q-p).normalized()
		if i%5==(1 if s>0 else 3) and k==0:
			for j in range(13):
				var mid := p.lerp(q,(j+.5)/13.)+Vector3.UP*.003
				span(mid-across*.145,mid+across*.145,.017,.014,IRON)
		else:
			span(p.lerp(q,.013),p.lerp(q,.987),.297,.013,COVER)
			for offset: float in [.08,.92]:
				var mid := p.lerp(q,offset)+Vector3.UP*.007
				span(mid-across*.043,mid+across*.043,.016,.003,GAP)

func build(roads: Array,walker: Walk,stone: Texture2D) -> void:
	for road: Dictionary in roads:
		var pts: Array = road.pts
		if pts.is_empty() or Vector2(pts[0][0],pts[0][1]).distance_to(Vector2(361.83,145.48))>.02:
			continue
		if Vector2(pts[-1][0],pts[-1][1]).distance_to(Vector2(374.1,115.65))<.02:
			for p: Array in pts:
				line.append(walker.point(p))
			break
	if line.size()!=33:
		push_error("[town] 항구 샛길의 배수로 길이 확인")
		return
	var garden := preload("res://world/districts/hillside/UpperGarden.gd").new()
	add_child(garden)
	garden.concrete = stone
	for s: float in [-1.,1.]:
		for i in range(7,28):
			gutter(i,s)
		for i in range(12 if s>0 else 9,27,3):
			var a := edge(i,s*1.74)
			var b := edge(i+3,s*1.74)
			var top := a.y+(.43 if s>0 else .69)
			a.y = 0.
			b.y = 0.
			garden.wall(a if s>0 else b,b if s>0 else a,top,3 if s>0 else 4)
			if s<0 and i<24:
				for j in range(2):
					var base := a.lerp(b,(j+.5)*.5)+Vector3.UP*top
					piece(base+Vector3.UP*.36,Vector3(.067,.68,.067),WOOD,Basis.looking_at(b-a))
				for j in range(4):
					var up := Vector3.UP*(top+.19+.14*j)
					span(a+up,b+up,.034,.119,SLAT if j%2 else WOOD)
	garden.finish_parts()
	# 샛길 끝 정지선
	span(edge(26,-1.13)+Vector3.UP*.028,edge(26,1.13)+Vector3.UP*.028,.27,.014,"dbd7c7")
	finish_parts()
