class_name LawRelay
extends Node2D
signal calibrated
var kind := "relay"
var active := false
var accent := Color("a6eed0")
var clock := 0.0
var frozen := 0.0
var last_time_law := ""
var slowed := 0.0
var cart := Vector2(-75,-9)
var cart_speed := 0.0
var mass := 1.0
var friction := 1.0
var elasticity := .2
var push_count := 0
var history: Array[Vector2] = []
var samples := 0.0
var player: Subject
var texture: Texture2D = preload("res://assets/terrain/console.png")
var polarity := 1
const NAMES := {"relay":"POWER RELAY","platform":"LIFT CONTROL","invert":"CEILING CONTACT","ceiling":"CEILING CONTACT","patrol":"SECURITY LOCK","pull":"MAGNETIC SOCKET","push":"IMPULSE SOCKET","link":"POLARITY CIRCUIT","mass":"LOAD CELL","scan":"ORE BEACON","crystal":"RESONANCE SEAM","memory":"MEMORY READER","freeze":"TIME LATCH","rewind":"HISTORY LATCH","phase":"PHASE LOCK","carry":"INVERTED RELAY"}

func hint() -> String:
	var use:=Profile.key("use")
	match kind:
		"invert","ceiling","carry": return "%s  Invert gravity   ·   %s  Link ceiling contact"%[Profile.key("gravity"),use]
		"pull","link": return "Stand by the socket and hold %s to pull the cube"%Profile.key("magnet")
		"push": return "Stand left of the cube. Hold Down + %s to repel"%Profile.key("magnet")
		"mass": return "%s  Compiler  /  Increase cargo mass at the load cell"%Profile.key("compiler")
		"freeze": return "%s  Freeze the moving latch   ·   %s  Capture"%[Profile.key("freeze"),use]
		"rewind": return "%s  Rewind the moving latch   ·   %s  Capture"%[Profile.key("rewind"),use]
		"phase": return "%s  Phase shift   ·   %s  Pass the seal"%[Profile.key("phase"),use]
		"patrol": return "Clear the nearby sentry   ·   %s  Release lock"%use
		_: return "%s  Activate %s"%[use,String(NAMES.get(kind,"RELAY")).to_lower()]

func done() -> void:
	if active: return
	active=true
	Sound.cue("switch")
	calibrated.emit()
	queue_redraw()

func interact(clear: bool) -> bool:
	if active or player.position.distance_to(position)>57: return false
	match kind:
		"invert","ceiling","carry":
			if player.gravity.y>-.5: return false
		"pull","push","link":
			if absf(cart.x)>25: return false
		"mass":
			if mass<2: return false
		"freeze","rewind":
			if frozen<=0 or last_time_law!=kind: return false
		"phase":
			if player.phase_time<=0: return false
		"patrol":
			if not clear: return false
	done()
	return true

func field(repel: bool, dt: float) -> void:
	if active or kind not in ["pull","push","link","mass"]: return
	var distance:=player.position.x-(position.x+cart.x)
	if absf(distance)>190: return
	var direction:=signf(distance)*(-1 if repel else 1)*polarity
	cart_speed=clampf(cart_speed + direction*dt*520/mass,-125,125)
	if absf(cart.x)<19 and ((kind=="push" and repel) or (kind in ["pull","link"] and not repel)): done()

func rewind_object() -> void:
	if history.size()>1: cart=history.front()
	frozen=3
	last_time_law="rewind"
	cart_speed=0
	history.clear()

func _physics_process(dt: float) -> void:
	if active: return
	if frozen>0: frozen-=dt
	else:
		slowed=maxf(0,slowed-dt)
		clock+=dt*(.28 if slowed>0 else 1.)
		if kind in ["freeze","rewind"]: cart.x=sin(clock*1.7)*50
		else:
			cart.x=clampf(cart.x+cart_speed*dt,-125,120)
			if absf(cart.x+125)<.1 or absf(cart.x-120)<.1: cart_speed*=-elasticity
			cart_speed=move_toward(cart_speed,0,dt*90*friction)
	samples-=dt
	if samples<=0:
		history.append(cart)
		if history.size()>50: history.pop_front()
		samples=.06
	queue_redraw()

func _draw() -> void:
	var col:=Color("7a998e") if active else accent
	var dir:=1 if kind in ["invert","ceiling","carry"] else -1
	draw_rect(Rect2(-13,-2,26,4),Color("#293944"))
	draw_texture_rect(texture,Rect2(-13,-25 if dir<0 else 1,26,24),false,col)
	var y:float=dir*(33+sin(clock*3)*2)
	draw_polyline(PackedVector2Array([Vector2(0,y-4),Vector2(5,y),Vector2(0,y+4),Vector2(-5,y),Vector2(0,y-4)]),col,1)
	if active: return
	if kind in ["pull","push","link","mass","freeze","rewind"]:
		draw_line(Vector2(-126,-3),Vector2(108,-3),Color("#638589"),1)
		draw_texture_rect(preload("res://assets/terrain/cargo.png"),Rect2(cart.x-10,-22,20,20),false)
		draw_rect(Rect2(cart.x-9,-19,18,16),Color("#f2b471") if frozen<=0 else Color("#92edff"),false,2)
		draw_line(Vector2(cart.x-4,-11),Vector2(cart.x+4,-11),col,2)
