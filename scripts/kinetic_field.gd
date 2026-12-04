extends Node2D

var room: Chamber
var deposits: Array[Vector2] = []
var orbit: Array[Vector2] = []
var shots: Array[Dictionary] = []
var anchors: Array[Vector2] = []
var shots_pending := 0
var capacity: int:
	get: return 3 if Profile.upgrades.has("orbit") else 2
var second_in := 0.0
var clock := 0.0

# Spent shards stay in the chamber until the magnetic field calls them back.
var spent: Array[Vector2] = []
var recalled: Array[Vector2] = []
var cells: Array[Vector2] = []
var pads: Array[Dictionary] = []
var property_buffer := ""
var volley_property := ""
var pad_wait := 0.0

func catch_shot(at: Vector2) -> bool:
	if orbit.size()+recalled.size()>=capacity: return false
	orbit.append(at)
	room.style_hit("Projectile catch")
	room.disturb(4)
	room.player.effect("dodge",at,-room.player.gravity)
	Sound.cue("parry")
	return true

func transfer_property() -> bool:
	var actor:=room.player
	if property_buffer!="":
		if not orbit.is_empty() and not Input.is_action_pressed("down"):
			volley_property=property_buffer
			room.message.emit("%s transferred to captured metal"%property_buffer.capitalize())
		else:
			if property_buffer=="elastic": actor.elasticity=.82
			else: actor.set_gravity(Vector2.UP)
			room.message.emit("%s transferred to suit"%property_buffer.capitalize())
		property_buffer=""
		return true
	for pad in pads:
		if pad.active and actor.position.distance_to(pad.at)<65:
			property_buffer=pad.law
			pad.active=false
			room.message.emit("%s extracted. Cast again for metal, or hold Down for suit."%property_buffer.capitalize())
			return true
	room.message.emit("Find a glowing law plate to extract its property.")
	return false

func break_cell(at: Vector2, reach: float) -> void:
	var pending: Array[Vector2]=[at]
	var first:=true
	while not pending.is_empty():
		var origin: Vector2=pending.pop_back()
		var radius:=reach if first else 68.0
		first=false
		for i in range(cells.size()-1,-1,-1):
			var cell:=cells[i]
			if cell.distance_to(origin)>radius: continue
			cells.remove_at(i)
			pending.append(cell)
			room.burst(cell)
			room.player.effect("slam",cell,Vector2.UP,Color("#ffc483"))
			Sound.cue("heavy")
			for enemy in room.enemies:
				if is_instance_valid(enemy) and not enemy.dying and cell.distance_to(enemy.position)<85:
					enemy.take_hit(4,cell.direction_to(enemy.position))
					room.style_hit("Chain reaction")

func reconfigure_plates(alternate: bool) -> void:
	for i in pads.size():
		var source:=1-i if alternate else i
		pads[i].at=Vector2(room.rails[source].x-114,238)
	pad_wait=.75

func restock() -> void:
	deposits.clear()
	spent.clear()
	recalled.clear()
	property_buffer=""
	volley_property=""
	cells.clear()
	pads.clear()
	for i in 3:
		var x:=640+i*380+int((room.seed_value>>i)%31)-15
		if x<room.length-90:
			cells.append(Vector2(x,Chamber.FLOOR-12))
			cells.append(Vector2(x+42,Chamber.FLOOR-12))
	for rail in room.rails.slice(0,2):
		# Each bay has an 80px ledge 123px before its moving rail origin.
		pads.append({"at":Vector2(rail.x-114,238),"law":"elastic" if pads.is_empty() else "inversion","active":true})
	for x in range(96, room.length-60, 208):
		deposits.append(Vector2(x, Chamber.FLOOR-9))
		deposits.append(Vector2(x+11, Chamber.FLOOR-12))

func _ready() -> void:
	z_index = 3
	restock()
	room.player.fallen.connect(restock)
	room.player.catch_projectile=catch_shot
	for rail in room.rails: anchors.append(rail - Vector2(0,120))

func metal_position(at: Vector2) -> Vector2:
	if room.anomaly_left<=0 or not room.in_time_field(at): return at
	var envelope:=clampf(minf(5-room.anomaly_left,room.anomaly_left)*2,0,1)
	match room.anomaly:
		"Gravity collapse": return at-Vector2(0,(23+sin(clock*3+at.x)*7)*envelope)
		"Magnetic surge": return at+at.direction_to(room.field_center)*26*envelope
	return at

func launch() -> void:
	if orbit.is_empty(): return
	var actor := room.player
	var tangent := Vector2(actor.gravity.y,-actor.gravity.x)
	var axis := Input.get_axis("left","right")
	var aim := tangent * (axis if absf(axis)>.1 else actor.facing)
	aim += actor.gravity * Input.get_axis("up","down")
	shots.append({"at":orbit.pop_front(), "velocity":aim.normalized()*420, "life":.85,"law":volley_property,"bounces":0,"origin":actor.position,"looped":false,"boosted":false})
	if orbit.is_empty(): volley_property=""
	room.disturb(2.5)
	Sound.cue("strike",1.24)

func _physics_process(dt: float) -> void:
	var actor := room.player
	if room.finished or actor.dead:
		second_in=0
		shots_pending=0
		shots.clear()
		orbit.clear()
		queue_redraw()
		return
	clock+=dt
	pad_wait=maxf(0,pad_wait-dt)
	for pad in pads:
		if pad.active and pad_wait<=0 and actor.is_on_floor() and actor.position.distance_to(pad.at)<19:
			if pad.law=="elastic": actor.velocity-=actor.gravity*420
			elif Input.is_action_pressed("up"): actor.set_gravity(Vector2.UP)
			else: continue
			pad_wait=.35
			room.burst(pad.at)
	if Input.is_action_pressed("magnet"):
		for i in range(spent.size()-1,-1,-1):
			if recalled.size()+orbit.size()>=capacity: break
			if metal_position(spent[i]).distance_to(actor.position)<360:
				recalled.append(metal_position(spent.pop_at(i)))
	for i in range(recalled.size()-1,-1,-1):
		recalled[i]=recalled[i].move_toward(actor.position,dt*650)
		if recalled[i].distance_to(actor.position)<12: orbit.append(recalled.pop_at(i))

	for i in range(deposits.size()-1,-1,-1):
		if orbit.size()+recalled.size()>=capacity: break
		if metal_position(deposits[i]).distance_to(actor.position)<66:
			orbit.append(metal_position(deposits[i]))
			deposits.remove_at(i)
	for i in orbit.size():
		var angle:=clock*4+i*TAU/maxi(2,orbit.size())
		var dest:=actor.position+Vector2(cos(angle)*19,sin(angle)*11)
		orbit[i]=orbit[i].lerp(dest,1-exp(-dt*16))
	if second_in>0:
		second_in-=dt
		if second_in<=0:
			launch()
			shots_pending-=1
			if shots_pending>0: second_in=.12
			actor.performed("throw")
	elif Input.is_action_just_pressed("throw") and not orbit.is_empty():
		launch()
		shots_pending=orbit.size()
		if shots_pending>0: second_in=.12
	if Input.is_action_pressed("grapple"):
		if actor.grapple_anchor==Vector2.ZERO:
			var best:=155.0
			for anchor in anchors:
				var distance:=actor.position.distance_to(anchor)
				if distance<best:
					best=distance
					actor.grapple_anchor=anchor
	else: actor.grapple_anchor=Vector2.ZERO
	for i in range(shots.size()-1,-1,-1):
		var shot:=shots[i]
		var step:=dt
		if room.anomaly_left>0 and room.in_time_field(shot.at):
			match room.anomaly:
				"Gravity collapse": shot.velocity.y=move_toward(shot.velocity.y,-65,120*dt)
				"Magnetic surge": shot.velocity+=Vector2(shot.at).direction_to(actor.position)*360*dt
				"Temporal storm":
					step*=.4
				"Temporal loop":
					if shot.life<.55 and not shot.looped:
						shot.at=shot.origin
						shot.looped=true
						room.burst(shot.at)
				"Momentum storm":
					if not shot.boosted:
						shot.velocity*=1.45
						shot.boosted=true
		if shot.law=="inversion": shot.velocity.y-=360*step
		var end: Vector2=shot.at+shot.velocity*step
		var query:=PhysicsRayQueryParameters2D.create(shot.at,end,5)
		query.hit_from_inside=true
		var hit:=get_world_2d().direct_space_state.intersect_ray(query)
		shot.life-=step
		var stop: Vector2=hit.get("position",end)
		var broken:=false
		for cell in cells:
			if Geometry2D.get_closest_point_to_segment(cell,shot.at,stop).distance_to(cell)<=13:
				break_cell(cell,1)
				spent.append(cell)
				shots.remove_at(i)
				broken=true
				break
		if broken: continue
		if not hit.is_empty():
			if hit.collider is Sentinel:
				hit.collider.take_hit(3 if shot.law!="" or shot.boosted else 2,shot.velocity.normalized())
				room.style_hit("Stolen law" if shot.law!="" else "Kinetic throw")
			elif shot.law=="elastic" and shot.bounces<2 and hit.normal!=Vector2.ZERO:
				shot.bounces+=1
				shot.velocity=Vector2(shot.velocity).bounce(hit.normal)
				shot.at=hit.position+hit.normal*2
				room.burst(hit.position)
				continue
			room.burst(hit.position)
		if not hit.is_empty() or shot.life<=0:
			spent.append(stop)
			shots.remove_at(i)
		else: shot.at=end
	queue_redraw()

func shard(at: Vector2) -> void:
	draw_rect(Rect2(at.round()-Vector2(3,2),Vector2(6,4)),Color("#5f9395"))
	draw_rect(Rect2(at.round()-Vector2(2,2),Vector2(4,1)),Color("#c3fff0"))

func _draw() -> void:
	for anchor in anchors:
		draw_line(anchor-Vector2(0,10),anchor,Color("#81928b"),2)
		draw_arc(anchor,4,0,TAU,8,Color("#ffcf85"),2)
	for pad in pads:
		var col:=Color("#bba7ff") if pad.law=="inversion" else Color("#94efc4")
		if not pad.active: col=Color("#54615d")
		draw_rect(Rect2(Vector2(pad.at)-Vector2(13,3),Vector2(26,4)),col)
		draw_string(Chamber.FONT,Vector2(pad.at)-Vector2(52,25),pad.law.to_upper()+" PLATE",HORIZONTAL_ALIGNMENT_CENTER,104,9,col)
	for cell in cells:
		draw_rect(Rect2(cell-Vector2(7,10),Vector2(14,20)),Color("#815040"))
		draw_line(cell-Vector2(4,0),cell+Vector2(4,0),Color("#ffc680"),2)
	for at in spent: shard(metal_position(at))
	for at in recalled:
		draw_line(at,at+at.direction_to(room.player.position)*9,Color("#9ce7e0"),1)
		shard(at)
	for at in deposits: shard(metal_position(at))
	for at in orbit: shard(at)
	for shot in shots:
		draw_line(shot.at,shot.at-shot.velocity*.025,Color("#83e4c8"),2)
		shard(shot.at)
