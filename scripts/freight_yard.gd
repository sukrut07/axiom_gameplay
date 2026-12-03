class_name FreightYard
extends Node2D
var forecast := 0

signal completed(won: bool)

const BREAKER := Vector2(2, 2)
const ENGINEER := Vector2(7, 1)
const DOCK := Vector2(1, 7)
const CENTER := Vector2(320, 112)
const COURIER_ART := preload("res://assets/yard/courier.png")
const ENGINEER_ART := preload("res://assets/yard/engineer.png")
const NIGHT := preload("res://assets/backgrounds/city_mid.png")
const STEEL := preload("res://assets/terrain/lab.png")
const HALF := Vector2(24, 11)
var art := {}
var pilot := Vector2(1, 6)
var partner := ENGINEER
var stage := 0
var time := 0.0
var health := 3
var grace := 0.0
var ended := false
var facing := 0
var partner_facing := 1
var steps := 0.0
var partner_steps := 0.0
const VEHICLE_ART := [preload("res://assets/yard/taxi.png"), preload("res://assets/yard/hauler.png")]
const VEHICLE_NAMES := ["Service car","Mine pickup"]
var parking := [Vector2(0,6),Vector2(7,3)]
var vehicle := -1
var headings := [0,0]
var drive_speed := Vector2.ZERO
var passenger := false
var trail: Array[Vector2] = []

func _ready() -> void:
	for id in ["skyline", "cabinet", "station", "horizon", "mine", "industry", "monitor", "truck"]:
		var path := "res://assets/yard_local/%s.png" % id
		if ResourceLoader.exists(path):
			art[id] = load(path)
	Sound.track("factory")

func project_cell(cell: Vector2) -> Vector2:
	return (CENTER + Vector2((cell.x - cell.y) * HALF.x, (cell.x + cell.y) * HALF.y)).round()

func walkable(cell: Vector2) -> bool:
	if not Rect2(-0.49, -0.49, 8.98, 8.98).has_point(cell):
		return false
	var tile := Vector2i(cell.round())
	return tile.x != 4 or (stage > 0 and tile.y in [2, 6])

func truck_cell() -> Vector2:
	return Vector2(6, pingpong(time * 1.55, 8))

func direction(delta: Vector2) -> int:
	var right := delta.x >= delta.y
	if delta.x + delta.y >= 0:
		return 0 if right else 1
	return 2 if right else 3

func _physics_process(dt: float) -> void:
	if ended:
		return
	time += dt
	grace = maxf(0, grace - dt)
	var axis := Input.get_vector("left", "right", "up", "down")
	if Input.is_action_just_pressed("dash"):
		toggle_vehicle()
	var steering := Vector2(axis.x + axis.y, axis.y - axis.x)
	var delta := steering * 1.75 * dt
	if vehicle>=0:
		var pace := 3.55 if vehicle==0 else 2.8
		var traction := 6.0 if forecast>=2 and vehicle==0 else 13.0
		drive_speed=drive_speed.move_toward(steering*pace,dt*traction)
		if drive_speed.length()>.12:
			var wind := Vector2(.20,-.20) if forecast in [1,3] and vehicle==0 else Vector2.ZERO
			delta=(drive_speed+wind)*dt
			var screen_dir := Vector2(drive_speed.x-drive_speed.y,(drive_speed.x+drive_speed.y)*HALF.y/HALF.x)
			headings[vehicle]=posmod(roundi((screen_dir.angle()-3*PI/4)/(PI/4)),8)
		else: delta=Vector2.ZERO
	elif forecast>=2: delta*=.93
	elif forecast==1 and axis.x<0: delta*=.92
	var before := pilot
	if walkable(pilot + Vector2(delta.x, 0)):
		pilot.x += delta.x
	if walkable(pilot + Vector2(0, delta.y)):
		pilot.y += delta.y
	if before.distance_to(pilot) > 0.001:
		facing = direction(pilot - before)
		steps += before.distance_to(pilot) * 6
	if vehicle>=0: parking[vehicle]=pilot
	if stage==2:
		if passenger:
			partner=pilot
		else:
			follow_trail(dt)
			if vehicle>=0 and partner.distance_to(pilot)<.75: passenger=true
	if grace <= 0 and pilot.distance_to(truck_cell()) < 0.64:
		health -= 1
		grace = 2
		Sound.cue("hit")
		if health == 0:
			finish(false)
			return
	if Input.is_action_just_pressed("use"):
		interact()
	queue_redraw()

func nearest_vehicle() -> int:
	for i in parking.size():
		if pilot.distance_to(parking[i])<1.2: return i
	return -1

func toggle_vehicle() -> void:
	if vehicle>=0:
		vehicle=-1
		drive_speed=Vector2.ZERO
		if passenger:
			partner=pilot
			passenger=false
			trail.clear()
		return
	var nearby := nearest_vehicle()
	if nearby<0: return
	vehicle=nearby
	pilot=parking[nearby]
	passenger=stage==2 and partner.distance_to(pilot)<1
	Sound.cue("switch")

func follow_trail(dt: float) -> void:
	if trail.is_empty() or trail.back().distance_to(pilot) > 0.18:
		trail.append(pilot)
	while trail.size() > 1 and partner.distance_to(trail.front()) < 0.08:
		trail.pop_front()
	var target := trail.front() as Vector2
	if partner.distance_to(pilot) > 0.38 or trail.size() > 3:
		var next := partner.move_toward(target, 3.2 * dt)
		if next != partner:
			partner_facing = direction(next - partner)
			partner_steps += partner.distance_to(next) * 6
			partner = next

func interact() -> void:
	match stage:
		0:
			if pilot.distance_to(BREAKER) < 1:
				stage = 1
				Sound.cue("switch")
		1:
			if pilot.distance_to(ENGINEER) < 0.85:
				stage = 2
				trail.append(pilot)
				passenger=vehicle>=0
				Sound.cue("switch")
		2:
			if pilot.distance_to(DOCK) < 1 and partner.distance_to(DOCK) < 1.5:
				finish(true)

func finish(won: bool) -> void:
	if ended:
		return
	ended = true
	completed.emit(won)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color("#151a32"))
	var drift := (pilot.x - pilot.y) * 0.8
	for band in 32:
		var sky := Color("#202442").lerp(Color("#ae7187"), float(band)/31)
		draw_rect(Rect2(0, 32+band*5, 640, 5), sky)
	draw_circle(Vector2(496, 90), 23, Color("#d99f94"))
	if art.has("horizon"):
		draw_texture_rect(art.horizon, Rect2(-12-drift, 95, 665, 80), false, Color("#837bad"))
	if art.has("skyline"):
		draw_texture_rect(art.skyline, Rect2(-18-drift,64,672,126),false,Color("#b8adca"))
	draw_texture_rect(art.get("station", NIGHT), Rect2(-26-drift*2, 78, 692, 113), false, Color("#aab0d5"))
	for i in 70:
		var sheen := Vector2(fposmod(i*53.3+time*(1+i%4),640),191+i*79%165)
		draw_line(sheen,sheen+Vector2(3+i%12,0),Color("#6f82982d"))
	draw_rect(Rect2(0, 50, 640, 310), Color("#15213955"))
	for depth in 17:
		for x in 9:
			var y := depth - x
			if y >= 0 and y < 9:
				draw_tile(Vector2i(x, y))
	draw_marker(DOCK, Color("#9eecbd"), "LIFT")
	draw_marker(BREAKER, Color("#f2b670"), "GRID")
	draw_marker(ENGINEER, Color("#89d5f0"), "BAY")
	var units := [
		{"cell": pilot, "id": "pilot"}, {"cell": partner, "id": "partner"},
		{"cell": truck_cell(), "id": "truck"}, {"cell": BREAKER, "id": "monitor"}
	]
	for i in parking.size():
		units.append({"cell":parking[i],"id":"ride","slot":i})
	units.sort_custom(func(a,b): return project_cell(a.cell).y < project_cell(b.cell).y)
	for unit in units:
		var foot := project_cell(unit.cell)
		match unit.id:
			"ride":
				var slot: int=unit.slot
				draw_texture_rect_region(VEHICLE_ART[slot],Rect2(foot-Vector2(24,31),Vector2(48,48)),Rect2(headings[slot]*32,0,32,32))
				if vehicle==slot: draw_circle(foot+Vector2(0,-23),2,Color("#bcffe4"))
			"truck": draw_truck(foot)
			"monitor": draw_monitor(foot)
			"pilot":
				if vehicle>=0: continue
				var tint := Color("#ff9999") if grace > 0 else Color.WHITE
				draw_person(COURIER_ART, foot, facing, steps, tint)
			"partner":
				if not passenger: draw_person(ENGINEER_ART, foot, partner_facing, partner_steps, Color.WHITE)
	for i in (16 if forecast>=2 else 0):
		var p := Vector2(fposmod(i*79-time*37, 640), fposmod(i*43+time*105, 360)).floor()
		draw_line(p, p+Vector2(-2,5), Color("#a8cded38"))
	draw_rect(Rect2(8, 7, 624, 44), Color("#101b2bf5"))
	draw_string(ConsoleUI.FONT, Vector2(17,24), "NIGHT FREIGHT     /     %s     /     SUIT  %d" % [ShiftWeather.NAMES[forecast],health], HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#d7ebee"))
	var task: String = ["Restore power at GRID", "Cross a lit bridge and collect the engineer at BAY", "Escort the engineer to LIFT and extract"][stage]
	draw_string(ConsoleUI.FONT, Vector2(17,42), "%s   ·   %s to interact" % [task, Profile.key("use")], HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("#f3c787"))

	var nearby := nearest_vehicle()
	var prompt := "Vehicles at west dock and east bay"
	if vehicle>=0: prompt="%s   ·   Steer to drive   ·   %s to park" % [VEHICLE_NAMES[vehicle],Profile.key("dash")]
	elif nearby>=0: prompt="%s   ·   %s to drive" % [VEHICLE_NAMES[nearby],Profile.key("dash")]
	draw_string(ConsoleUI.FONT,Vector2(17,341),prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)

func draw_tile(cell: Vector2i) -> void:
	var p := project_cell(cell)
	var diamond := PackedVector2Array([p-Vector2(0,11), p+Vector2(24,0), p+Vector2(0,11), p-Vector2(24,0)])
	if cell.x == 4 and not walkable(cell):
		return
	var lip := Vector2(0, 13)
	draw_colored_polygon(PackedVector2Array([diamond[1],diamond[2],diamond[3],diamond[3]+lip,diamond[2]+lip,diamond[1]+lip]),Color("#192236"))
	var tint := Color("#4c6478") if (cell.x + cell.y) % 2 == 0 else Color("#435b72")
	if cell.x == 4: tint = Color("#69b9b7")
	if cell.x == 6: tint = Color("#a68b6e")
	var texture: Texture2D = art.get("mine" if cell.x < 4 else "industry", STEEL)
	draw_colored_polygon(diamond,tint.darkened(.22))
	var overlay := Color(0.77,0.85,0.93,0.32)
	draw_polygon(diamond, PackedColorArray([overlay]), PackedVector2Array([Vector2.ZERO,Vector2(.16,0),Vector2(.16,.24),Vector2(0,.24)]),texture)
	draw_line(diamond[3],diamond[2],Color("#a8c2ca66"))
	if cell.y == 8 or cell.x == 8 or cell.x == 3:
		draw_rect(Rect2(diamond[2]+Vector2(-2,5),Vector2(4,2)),Color("#eeb585"))
	if cell in [Vector2i(0,2),Vector2i(0,5),Vector2i(5,0),Vector2i(8,0)]:
		var post := p - Vector2(0,24)
		draw_line(p,post,Color("#233240"),3)
		draw_line(post,post+Vector2(6,0),Color("#e8bc98"),2)
	if cell.x in [4,6]:
		draw_line(diamond[3]+Vector2(4,0),diamond[0]+Vector2(0,2),tint,2)

func draw_marker(cell: Vector2, tint: Color, caption: String) -> void:
	var p := project_cell(cell)
	draw_arc(p, 13, 0, TAU, 24, tint, 1)
	draw_string(ConsoleUI.FONT,p+Vector2(14,4),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,9,tint)

func draw_person(sheet: Texture2D, foot: Vector2, row: int, pace: float, tint: Color) -> void:
	draw_rect(Rect2(foot-Vector2(6,2),Vector2(12,3)),Color("#152132"))
	draw_texture_rect_region(sheet,Rect2(foot-Vector2(12,26),Vector2(24,28)),Rect2((int(pace)%4)*24,row*28,24,28),tint)

func draw_monitor(p: Vector2) -> void:
	draw_rect(Rect2(p.x-4,p.y-12,6,12),Color("#202c40"))
	if art.has("cabinet"):
		draw_texture_rect(art.cabinet,Rect2(p.x-13,p.y-13,24,14),false,Color("#a1a9c4"))
	if art.has("monitor"):
		draw_texture_rect_region(art.monitor,Rect2(p.x-12,p.y-24,24,18),Rect2(int(time*5)%19*64,0,64,48),Color("#9ddbc9"))
	else:
		draw_rect(Rect2(p.x-8,p.y-19,15,9),Color("#8acec7"))

func draw_truck(p: Vector2) -> void:
	if art.has("truck"):
		draw_texture_rect_region(art.truck,Rect2(p.x-26,p.y-18,52,19),Rect2(29,86,198,74))
	else:
		draw_rect(Rect2(p.x-17,p.y-12,34,10),Color("#cc9663"))
		for dx in [-12,10]: draw_circle(p+Vector2(dx,-2),4,Color("#192335"))
	draw_circle(p+Vector2(-16,-14),2,Color("#ffce86") if fmod(time,1)<.5 else Color("#86512e"))
