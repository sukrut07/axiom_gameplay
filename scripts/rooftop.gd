class_name Rooftop
extends Node2D

const PLATES := [preload("res://assets/rooftop/sky.png"),preload("res://assets/rooftop/clouds.png"),preload("res://assets/rooftop/towers.png"),preload("res://assets/rooftop/harbour.png"),preload("res://assets/rooftop/water.png")]
var forecast := 0
var elapsed := 0.0

func _process(dt: float) -> void:
	elapsed+=dt
	queue_redraw()

func _draw() -> void:
	for i in PLATES.size():
		var offset := fmod(elapsed*[0.,3.6,.8,1.4,2.8][i],500)
		var tint := Color.WHITE if forecast<2 else Color("#a39fc5")
		for tile in 3:
			draw_texture_rect(PLATES[i],Rect2(roundf(tile*500-offset),22,500,166),false,tint)
	draw_rect(Rect2(0,62,640,123),Color("#1719303b"))
	for x in range(0,640,32):
		draw_rect(Rect2(x,165,32,8),Color("#354454"))
		draw_line(Vector2(x,166),Vector2(x+29,166),Color("#bdb2a0"))
		draw_rect(Rect2(x+4,171,5,2),Color("#e4b06b"))
