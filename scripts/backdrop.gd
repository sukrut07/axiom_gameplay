class_name RealmBackdrop
extends Node2D

const SETS := [["lab_far","lab_mid","lab_near"],["city_far","city_mid","city_near"],["lab_far","lab_mid","lab_near"],["cave_far","cave_mid"],["cave_far","cave_mid"],["foundry_far","foundry_mid","foundry_near"],["void_far","void_mid"],["void_far","void_mid"]]
var realm := 0
var scroll := 0.0
var clock := 0.0
var layers: Array[Texture2D] = []

func configure(index: int) -> void:
	realm=index
	layers.clear()
	for id: String in SETS[realm]:
		layers.append(load("res://assets/backgrounds/%s.png"%id))
	queue_redraw()

func _process(dt: float) -> void:
	clock+=dt
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,0,640,360),Color("#101a27"))
	for i in layers.size():
		var tex:=layers[i]
		var factor:=maxf(1.5,360./tex.get_height()) if i==0 else 1.5
		var width:=roundf(tex.get_width()*factor)
		var height:=roundf(tex.get_height()*factor)
		var start:= -fposmod(scroll*[.09,.23,.42][i],width)
		var x:=start
		while x<640:
			draw_texture_rect(tex,Rect2(roundf(x),360-height,width,height),false,Color.WHITE)
			x+=width
	if realm>=6:
		var planet: Texture2D=preload("res://assets/backgrounds/planet.png")
		draw_texture_rect(planet,Rect2(450-fposmod(scroll*.08,220),68,86,86),false,Campaign.color(realm))
	draw_rect(Rect2(0,0,640,360),Color(.025,.05,.09,.31 if realm!=6 else .65))
	if realm in [2,4,7]:
		var tint:=Campaign.color(realm)
		tint.a=.09
		draw_rect(Rect2(0,0,640,360),tint)
	for i in 34:
		var px:=fposmod(i*91.7-scroll*.4+clock*(3+i%3),640)
		var py:=fposmod(279-i*41.2-clock*(1.6+i%5),340)
		draw_rect(Rect2(floorf(px),floorf(py),1,1),Color(.75,.93,.85,.22+.14*sin(clock+i)))
