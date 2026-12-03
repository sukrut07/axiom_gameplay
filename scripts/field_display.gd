class_name FieldDisplay
extends Control
var room: Chamber
func _process(_dt: float) -> void: queue_redraw()
func _draw() -> void:
	if not is_instance_valid(room): return
	var width:=size.x-12
	var ratio:=width/room.length
	draw_rect(Rect2(Vector2.ZERO,size),Color("#101e27ef"))
	draw_line(Vector2(6,12),Vector2(size.x-6,12),Color("#73888b"),1)
	for relay in room.relays:
		var x:=6+relay.position.x*ratio
		draw_rect(Rect2(x-1,9,3,5),Color("#a7edbb") if relay.active else Color("#f4bb78"))
	var annex_x:=6+room.link_b.x*ratio
	draw_line(Vector2(annex_x,12),Vector2(annex_x,5),Color("#ac9bd5"),1)
	draw_rect(Rect2(annex_x-1,3,3,3),Color("#b4a2dc"))
	draw_circle(Vector2(6+minf(room.player.position.x,room.length)*ratio,12),2.5,Color.WHITE)
