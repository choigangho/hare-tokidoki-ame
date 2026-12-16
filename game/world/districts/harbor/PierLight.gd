extends "res://world/districts/harbor/ChannelVessel.gd"
## 부두 끝의 두 등표. 등실 둘레의 손잡이와 받침까지 한 메시로 묶는다.
const STEEL := "465657"
const BOLT := "8e9287"
const STONE := "aba89b"
const UP := Vector3.UP

func radial(i: int,n: int) -> Vector3:
	var angle := TAU*i/n
	return Vector3(cos(angle),0,sin(angle))

func turn(y: float,r: float,top: float,rim: float,paint: String,n := 24) -> void:
	for i in n:
		var a := radial(i,n)
		var b := radial(i+1,n)
		quad(a*r+UP*y,a*rim+UP*top,b*rim+UP*top,b*r+UP*y,paint)

func drum(y: float,top: float,r: float,paint: String) -> void:
	turn(y,.001,y,r,paint)
	turn(y,r,top,r,paint)
	turn(top,r,top,.001,paint)

func build(red: bool) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := "cb4029" if red else "d8d5c7"
	var under := "933726" if red else "a4a698"
	box(UP*.133,Vector3(2.35,.26,2.35),"817f75")
	box(UP*.264,Vector3(2.28,.12,2.28),STONE)
	drum(.32,.48,1.05,under)
	drum(.46,.54,1.07,paint)
	turn(.54,.94,1.02,.809,under)
	turn(1.02,.809,4.69,.68,paint)
	for i in 12:
		var p := radial(i,12)*.984
		box(p+UP*.58,Vector3(.076,.09,.076),STEEL)
		box(p+UP*.638,Vector3(.046,.04,.046),BOLT)
	for y: float in [1.04,2.28,3.52,4.66]:
		drum(y,y+.037,.825-(y-1.)*.035,under)
	# 안쪽 길을 향한 점검문과 빗물받이, 통풍구.
	box(Vector3(0,1.53,-.781),Vector3(.766,1.83,.21),under)
	box(Vector3(0,1.53,-.892),Vector3(.665,1.72,.028),STEEL)
	box(Vector3(0,1.53,-.912),Vector3(.626,1.68,.025),paint)
	box(Vector3(0,2.473,-.855),Vector3(.885,.063,.309),under)
	for i in 5:
		box(Vector3(0,1.86+i*.07,-.928),Vector3(.402,.044,.027),STEEL)
		box(Vector3(0,1.88+i*.07,-.948),Vector3(.43,.021,.068),under)
	for y: float in [.88,2.13]:
		box(Vector3(-.312,y,-.943),Vector3(.094,.143,.043),BOLT)
	box(Vector3(.225,1.4,-.969),Vector3(.052,.23,.087),STEEL)
	box(Vector3(0,3.04,-.768),Vector3(.389,.27,.044),STEEL)
	for i in 4:
		box(Vector3(0,2.945+i*.061,-.804),Vector3(.41,.029,.073),under)
	box(Vector3(0,.457,-1.127),Vector3(.89,.3,.355),STONE)
	box(Vector3(0,.616,-1.127),Vector3(.89,.036,.355),BOLT)
	box(Vector3(0,1.56,-.935),Vector3(.383,.157,.024),"255663")
	for side: float in [-1.,1.]:
		box(Vector3(.168*side,1.56,-.95),Vector3(.015,.015,.009),BOLT)
	turn(4.69,.68,4.96,1.152,under)
	drum(4.96,5.115,1.18,paint)
	drum(5.115,5.143,1.13,under)
	for i in 12:
		var p := radial(i,12)
		box(p*1.075+UP*5.575,Vector3(.045,.91,.045),paint)
		box(p*1.075+UP*5.177,Vector3(.093,.102,.093),under)
		box(p*.49+UP*5.974,Vector3(.041,.886,.041),STEEL)
	for y: float in [5.56,6.]:
		drum_ring(y,1.075,paint)
	drum(5.14,5.55,.536,paint)
	drum(5.535,5.61,.557,STEEL)
	turn(5.61,.484,6.32,.484,"d6ae64",12)
	turn(5.88,.49,6.13,.49,"fff5c5",12)
	drum(6.32,6.39,.574,STEEL)
	drum(6.39,6.46,.673,under)
	turn(6.46,.68,6.73,.16,paint)
	drum(6.73,6.81,.16,under)
	drum(6.81,7.48,.024,STEEL)
	finish(ship)
	ship.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func drum_ring(y: float,r: float,paint: String) -> void:
	turn(y,r-.026,y,r+.026,paint)
	turn(y,r+.026,y+.047,r+.026,paint)
	turn(y+.047,r+.026,y+.047,r-.026,paint)
	turn(y+.047,r-.026,y,r-.026,paint)
