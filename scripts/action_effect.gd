extends Node2D

var kind: String
var direction: Vector2
var ink: Color
var age := 0.0
var lifetime := .25

static func spawn(parent: Node2D, at: Vector2, effect: String, axis: Vector2, color: Color) -> void:
	var fx := preload("res://scripts/action_effect.gd").new()
	fx.kind = effect
	fx.direction = axis.normalized()
	fx.ink = color
	if effect in ["fracture","debris","scorch"]: fx.lifetime=.48
	parent.add_child(fx)
	fx.global_position = at
	fx.z_index = 6

func _process(dt: float) -> void:
	age += dt
	if age >= lifetime:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var t := age / lifetime
	var tint := ink
	tint.a *= 1.0 - t
	var side := direction.orthogonal()
	var ring := kind in ["jump", "flip", "slam", "blink", "dodge"]
	if ring:
		draw_arc(Vector2.ZERO, 3 + t * (39 if kind == "slam" else 20), 0, TAU, 24, tint, 2)
	if kind in ["slam","scorch"]:
		for i in [-1,1]:
			var corner: Vector2=side*i*9-direction*3
			draw_polyline(PackedVector2Array([Vector2.ZERO,corner,side*i*14,side*i*23-direction*2]),tint,1)
	if kind in ["fracture","debris"]:
		for i in (9 if Profile.settings.full_fx else 4):
			var ray:=direction.rotated(i*2.4)
			var pos:=ray*(4+t*26)-direction*t*t*8
			draw_colored_polygon(PackedVector2Array([pos,pos+ray*4,pos+ray.orthogonal()*2]),tint)
		return
	for i in (10 if ring and Profile.settings.full_fx else 6):
		var a := TAU * i / 10 if ring else lerpf(-1.05, 1.05, i / 5.0)
		var ray := direction.rotated(a)
		var p := ray * (3 + t * (11 + (i * 7) % 17))
		if kind == "dust": p += side * sin(i * 2.1) * 4
		draw_line(p.round(), (p + ray * (2 + 4 * (1-t))).round(), tint, 2)
