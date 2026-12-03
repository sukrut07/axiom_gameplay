class_name ShiftWeather
extends Node2D

const NAMES := ["Clear", "Crosswind", "Rain", "Squall"]
var forecast := 0
var elapsed := 0.0

static func install(host: Node, condition: int, overlay_parent: Node=null) -> void:
	host.set("forecast",condition)
	if condition==0: return
	var layer := CanvasLayer.new()
	layer.layer=1 if host is Chamber else 7
	var air := ShiftWeather.new()
	air.forecast=condition
	layer.add_child(air)
	if overlay_parent==null: host.add_child(layer)
	else: overlay_parent.add_child(layer)

func _process(dt: float) -> void:
	elapsed+=dt
	queue_redraw()

func _draw() -> void:
	var windy := forecast in [1,3]
	var wet := forecast>=2
	for i in (44 if wet else 14):
		var speed := 1.0+float(i%3)*.2
		var x := fposmod(i*79 + elapsed*(75 if windy else -14)*speed,650)-5
		var y := 62+fposmod(i*41 + elapsed*(126 if wet else 4)*speed,224)
		var start := Vector2(x,y).floor()
		var streak := Vector2(3 if windy else -1,6) if wet else Vector2(8,0)
		draw_line(start,start+streak,Color("#abbfce55") if wet else Color("#dbd1a362"))
