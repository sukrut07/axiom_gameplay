class_name Chamber
extends Node2D
var sandbox:=false
var support_index:=-1
var combat=preload("res://scenes/combat/combat_stage.tscn").instantiate()
var forecast := 0
signal hud_changed
signal message(text: String)
signal extracted(id: int, seconds: float, damage: int)
signal intercom(cue: String)
signal compiler_requested
signal died
var level_id := 1
var realm := 0
var seed_value := 1
var random := RandomNumberGenerator.new()
var player := Subject.new()
var camera := Camera2D.new()
var sky := RealmBackdrop.new()
var terrain := TileMapLayer.new()
var relays: Array[LawRelay] = []
var enemies: Array[Sentinel] = []
var sentry_spawns: Array[Vector2] = []
var cleared: Dictionary = {}
var platforms: Array[AnimatableBody2D] = []
var rails: Array[Vector2] = []
var hazards: Array[Rect2] = []
var traces: Array[Dictionary] = []
var clock := 0.0
var elapsed := 0.0
var hits := 0
var length := 1776
var checkpoint_x := 0
var portal := ColorRect.new()
var memory_at := Vector2.ZERO
var link_a := Vector2.ZERO
var link_b := Vector2.ZERO
var warp_wait := 0.0
var finished := false
var boss_dead := false
var armed := false
const ANOMALIES := ["Gravity collapse","Magnetic surge","Temporal storm","Dimensional fracture","Reality blackout","Momentum storm","Reality reconstruction","Temporal loop"]
const RANKS := ["D","C","B","A","S","SS","SSS"]
var field:=preload("res://scripts/kinetic_field.gd").new()
var stability := 100.0
var recovery_delay := 0.0
var anomaly_rng := RandomNumberGenerator.new()
var field_center := Vector2.ZERO
var style_points := 0
var best_rank := 0
var style_hits := 0
var style_left := 0.0
var recent_hits: Array[String] = []
var style_name := ""
var next_anomaly := 24.0
var anomaly_left := 0.0
var anomaly := ""
var machine_freeze := 0.0
var distortion := ColorRect.new()
var pulse_t := 1.0
var bay_pattern := 0
var lesson := false
var death_time := 0.0
var shake := 0.0
var shake_axis:=Vector2.RIGHT
var field_repel := false
var field_timer := 0.0
var intro_time := 0.0
var resume_state: Dictionary = {}
var deco: Array[Dictionary] = []
var decor_cache: Dictionary = {}
const FLOOR := 304
const CEILING := 32
const PORTAL_SHADER := preload("res://shaders/portal.gdshader")
const FONT := preload("res://assets/fonts/oxanium.ttf")

func setup(id: int, saved: Dictionary = {}) -> void:
	level_id=id
	realm=int((id-1)/8)
	resume_state=saved.duplicate(true)
	seed_value=int(saved.get("seed",randi()&0x7fffffff))
	random.seed=seed_value
	length=1728+int((id-1)%8)*112+realm*32

func _ready() -> void:
	var bg_canvas:=CanvasLayer.new()
	bg_canvas.layer=-5
	add_child(bg_canvas)
	bg_canvas.add_child(sky)
	sky.configure(realm)
	prepare_trial()
	build_terrain()
	build_encounters()
	var fx:=CanvasLayer.new()
	fx.layer=2
	add_child(fx)
	fx.add_child(distortion)
	distortion.size=Vector2(640,360)
	distortion.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var ripple:=ShaderMaterial.new()
	ripple.shader=preload("res://shaders/gravity_ripple.gdshader")
	distortion.material=ripple
	distortion.hide()
	player.forecast=forecast
	player.level_id=level_id
	player.step_sound=["step_metal","step_metal","step_metal","step_dirt","step_stone","step_metal","step_stone","step_stone"][realm]
	add_child(player)
	player.position=Vector2(62,FLOOR-17)
	player.struck.connect(_strike)
	player.landing_impact.connect(func(speed): shake=maxf(shake,clampf(speed/2200,.12,.32)))
	player.perfect_dodge.connect(func(_origin):
		style_hit("Perfect dodge")
		for enemy in enemies:
			if is_instance_valid(enemy) and enemy.position.distance_to(player.position)<250:
				enemy.slow_time=maxf(enemy.slow_time,.45))
	field.room=self
	add_child(field)
	combat.actor=player
	combat.foes=enemies
	combat.level=level_id
	combat.training=sandbox
	combat.partner=support_index
	combat.scored.connect(style_hit)
	add_child(combat)
	player.fallen.connect(_on_fallen)
	player.changed.connect(func(): hits+=1; shake=.15; hud_changed.emit())
	add_child(camera)
	camera.enabled=true
	camera.position=Vector2(320,180)
	camera.limit_left=0
	camera.limit_top=0
	camera.limit_right=length
	camera.limit_bottom=360
	anomaly_rng.seed=seed_value^0x54ad
	next_anomaly=anomaly_rng.randf_range(20,32)
	if not resume_state.is_empty(): restore(resume_state)
	else: store_checkpoint()
	update_exit()
	Sound.track("factory" if realm in [1,5] else "explore")

func rect_body(rect: Rect2, parent: Node2D, moving: bool = false) -> PhysicsBody2D:
	var body: PhysicsBody2D=AnimatableBody2D.new() if moving else StaticBody2D.new()
	body.position=rect.get_center()
	var col:=CollisionShape2D.new()
	var shape:=RectangleShape2D.new()
	shape.size=rect.size
	col.shape=shape
	body.add_child(col)
	parent.add_child(body)
	return body

func slab(x: int, y: int, width: int, height: int) -> void:
	rect_body(Rect2(x,y,width,height),self)
	for i in range(x,x+width,16):
		for j in range(y,y+height,16):
			terrain.set_cell(Vector2i(i/16,j/16),0,Vector2i(0 if j==y else 1,0))

func build_terrain() -> void:
	var atlas:=TileSetAtlasSource.new()
	atlas.texture=load("res://assets/terrain/%s.png"%Campaign.TERRAIN[realm])
	atlas.texture_region_size=Vector2i(16,16)
	atlas.create_tile(Vector2i.ZERO)
	atlas.create_tile(Vector2i.RIGHT)
	var ts:=TileSet.new()
	ts.tile_size=Vector2i(16,16)
	ts.add_source(atlas,0)
	terrain.tile_set=ts
	add_child(terrain)
	slab(0,0,length,32)
	slab(0,32,16,272)
	slab(length-16,32,16,272)
	var end:=0
	for at in [528,1056,length-304]:
		var gap:=48+16*random.randi_range(0,mini(2,realm+int(level_id>1)))
		slab(end,FLOOR,at-end,64)
		hazards.append(Rect2(at,FLOOR+36,gap,12))
		end=at+gap
	slab(end,FLOOR,length-end,64)
	# Each bay has a high route, a reachable lower route, and clear ground at the socket.
	for i in range(3):
		bay_pattern=random.randi_range(0,2) if level_id>1 else 0
		var x:=224+i*496+16*random.randi_range(-2,1)
		slab(x,240,80,16)
		slab(x+96,192 if bay_pattern!=1 else 224,96,16)
		slab(x+208,144 if bay_pattern==0 else 176,80,16)
		if bay_pattern==2: slab(x+320,224,64,16)
		if (level_id+i)%2==0: slab(x+288,96,80,16)
		var plat:=rect_body(Rect2(x+123,251,62,9),self,true) as AnimatableBody2D
		var surface:=Polygon2D.new()
		surface.polygon=PackedVector2Array([Vector2(-31,-5),Vector2(31,-5),Vector2(28,4),Vector2(-28,4)])
		surface.color=Campaign.color(realm).darkened(.35)
		plat.add_child(surface)
		rails.append(plat.position)
		platforms.append(plat)
	if level_id>3:
		hazards.append(Rect2(690,280,8,24))
		if realm>=3: hazards.append(Rect2(1330,278,8,26))
	for i in range(7):
		var kit: Array=[["tank","locker","server_rack"],["generator","cable_spool","hazard_sign"],["locker","tank","gauge"],["statue","barrel","lamp"],["arch","vault_door","bookcase"],["generator","valve","cable_spool"],["server_rack","gauge","locker"],["tank","statue","generator"]][realm]
		deco.append({"x":95+i*235+random.randi_range(0,35),"asset":kit[i%kit.size()]})
	memory_at=Vector2(224+16*int(round((terrain.map_to_local(Vector2i.ZERO).x)/16.0)),212)
	# Anchor the fragment to the first authored platform regardless of the variant offset.
	for cell in terrain.get_used_cells():
		if cell.y==15:
			memory_at=Vector2(cell.x*16+13,222)
			break
	link_a=Vector2(832,274)
	link_b=Vector2(1190,274)

func build_encounters() -> void:
	var data:=Campaign.level(level_id)
	var kinds: Array=[data.puzzle]
	if realm>=1 and level_id%8!=1: kinds.append(["relay","pull","invert","mass","memory","freeze","phase","carry"][realm])
	if data.puzzle=="triad": kinds=["invert","pull","freeze"]
	for i in kinds.size():
		var relay:=LawRelay.new()
		relay.kind=kinds[i]
		relay.player=player
		relay.accent=Campaign.color(realm)
		relay.position=Vector2(400+i*480,CEILING+2 if relay.kind in ["invert","ceiling","carry"] else FLOOR-1)
		relays.append(relay)
		add_child(relay)
		relay.calibrated.connect(_relay_complete)
	var count:=1+int((level_id-1)%8>=3)+int(realm>=3)
	for i in count:
		spawn_enemy(Vector2(650+i*380,FLOOR-16),false)
	if data.puzzle=="patrol": spawn_enemy(Vector2(437,FLOOR-16),false)
	if level_id%8==0: spawn_enemy(Vector2(length-182,FLOOR-27),true)
	portal.position=Vector2(length-108,FLOOR-78)
	portal.size=Vector2(52,78)
	portal.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var material:=ShaderMaterial.new()
	material.shader=PORTAL_SHADER
	material.set_shader_parameter("tint",Campaign.color(realm))
	portal.material=material
	add_child(portal)

func spawn_enemy(where: Vector2, is_boss: bool) -> void:
	var enemy:=Sentinel.new()
	enemy.position=where
	enemy.target=player
	enemy.boss=is_boss
	enemy.realm=realm
	var index:=enemies.size()
	enemies.append(enemy)
	sentry_spawns.append(where)
	add_child(enemy)
	enemy.destroyed.connect(func(at: Vector2):
		cleared[str(index)]=true
		burst(at)
		if is_boss:
			boss_dead=true
			message.emit(Campaign.GUARDIANS[realm]+" defeated")
			Sound.track("explore")
		update_exit())

func _relay_complete() -> void:
	var count:=solved()
	message.emit("Relay linked   /   %d of %d"%[count,relays.size()])
	update_exit()
	if checkpoint_x>0: store_checkpoint()
	hud_changed.emit()

func solved() -> int:
	var count:=0
	for relay in relays:
		if relay.active: count+=1
	return count

func update_exit() -> void:
	armed=solved()==relays.size() and (level_id%8!=0 or boss_dead) and trial_complete()
	portal.material.set_shader_parameter("power",1.0 if armed else .04)

func burst(at: Vector2) -> void:
	traces.append({"pos":at,"time":.32})
	shake=maxf(shake,.12)

func _strike(origin: Vector2, facing: Vector2, damage: int) -> void:
	field.break_cell(origin+facing*22,36 if facing!=Vector2.ZERO else player.reach)

	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.dying: continue
		var diff:=enemy.position-origin
		if diff.length()<player.reach+(14 if enemy.boss else 0) and (diff.normalized().dot(facing)>-.15 or diff.length()<22):
			var push:=facing if facing!=Vector2.ZERO else origin.direction_to(enemy.position)
			var kind:="Ground slam" if facing==Vector2.ZERO else ("Heavy slash" if player.power_strike else ("Strike" if player.is_on_floor() else "Air slash"))
			combat.melee_hit(enemy,damage,push,kind)
			if facing!=Vector2.ZERO: player.performed("strike")
			player.impact_hold=.10 if enemy.dying else (.075 if damage>=4 else .04)
			burst(enemy.position)
			shake_axis=push.normalized()
			shake=maxf(shake,.38 if damage>=4 else .15)
			Sound.cue("hit")

func nearest_relay() -> LawRelay:
	var nearest: LawRelay
	for relay in relays:
		if relay.active: continue
		if nearest==null or relay.position.distance_squared_to(player.position)<nearest.position.distance_squared_to(player.position): nearest=relay
	return nearest

func nearby_hostile() -> bool:
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.dying and enemy.position.distance_to(player.position)<150: return true
	return false

func nearby_clear(relay: LawRelay) -> bool:
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.dying and enemy.position.distance_to(relay.position)<125: return false
	return true

func rift_points() -> Array[Vector2]:
	return [Vector2(rails[0].x-114,212),Vector2(rails[2].x-114,212)]

func use() -> void:
	if anomaly_left>0 and anomaly in ["Dimensional fracture","Reality blackout"]:
		var rifts:=rift_points()
		for i in rifts.size():
			if player.position.distance_to(rifts[i])<30:
				if warp_wait<=0:
					player.position=rifts[1-i]
					player.momentum_time=.45
					player.effect("blink",player.position,-player.gravity)
					warp_wait=.65
				return
	if player.position.distance_to(Vector2(904,286))<29:
		intercom.emit(["containment","foundry","inverted","depths","vault","machine","null","core"][realm])
		return
	if player.position.distance_to(portal.position+portal.size*.5)<68:
		if armed:
			finished=true
			Sound.cue("exit")
			extracted.emit(level_id,elapsed,hits)
		else: message.emit("Extraction sealed   /   "+objective())
		return
	var relay:=nearest_relay()
	if relay and player.position.distance_to(relay.position)<62:
		if not relay.interact(nearby_clear(relay)): message.emit(relay.hint())
		return
	if warp_wait<=0 and (player.position.distance_to(link_a)<36 or player.position.distance_to(link_b)<36):
		var dest:=link_b if player.position.distance_to(link_a)<36 else link_a
		player.effect("blink",player.position,-player.gravity)
		player.position=dest
		player.effect("blink",dest,player.gravity)
		player.momentum_time=.45
		warp_wait=1
		Sound.cue("flip")
		message.emit("Transit link crossed")
		return
	message.emit(objective())

func field_hint() -> String:
	for pad in field.pads:
		if pad.active and player.position.distance_to(pad.at)<65:
			return "%s  Compiler  /  Physics Theft extracts %s"%[Profile.key("compiler"),pad.law]
	if field.property_buffer!="":
		return "%s  Compiler  /  Cast Physics Theft to apply %s"%[Profile.key("compiler"),field.property_buffer]
	if anomaly_left>0 and anomaly=="Gravity collapse" and player.surf_field:
		return "Hold %s to ride the gravity field"%Profile.key("jump")
	return ""

func objective() -> String:
	if not trial_complete() and solved()==relays.size(): return "%s   ·   Reach marker %d / %d"%[trial.capitalize(),trial_index+1,trial_points.size()]
	var nearest:=nearest_relay()
	if nearest: return nearest.hint()
	if level_id%8==0 and not boss_dead: return "Defeat "+Campaign.GUARDIANS[realm]
	return "Reach extraction   ·   %s  Enter"%Profile.key("use")

func available(law: String) -> bool:
	if sandbox: return true
	match law:
		"Gravity flip": return true
		"Gravity left","Gravity right","Zero gravity","Gravity well": return level_id>=17
		"Attract","Repel","Heavy cargo","Light cargo","Transfer momentum","Redirect force": return level_id>=9
		"Low friction","Elastic surface": return level_id>=25
		"Freeze","Rewind","Slow field": return level_id>=41
		"Phase shift": return level_id>=49
	return true

func cast(law: String) -> void:
	if not available(law):
		message.emit("Law unavailable in this chamber")
		return
	if law=="Physics Theft":
		if field.transfer_property():
			disturb(12)
			burst(player.position)
		return
	if law=="Restore stability":
		if stability>=100: message.emit("Reality is stable")
		elif player.spend(25):
			stability=minf(100,stability+35)
			if anomaly!="" and anomaly_left<=0 and stability>=80:
				anomaly=""
				next_anomaly=anomaly_rng.randf_range(17,31)
			message.emit("Reality stabilized")
		else: message.emit("Restore requires 25 energy")
		return
	var relay:=nearest_relay()
	var local:=relay!=null and relay.position.distance_to(player.position)<200
	var cost:=12 if law!="Gravity flip" else 5
	if not player.spend(cost):
		message.emit("Compiler recharging")
		return
	disturb(5 if law=="Gravity flip" else 9)
	match law:
		"Gravity flip": player.set_gravity(Vector2.UP if player.gravity!=Vector2.UP else Vector2.DOWN)
		"Gravity left": player.set_gravity(Vector2.LEFT)
		"Gravity right": player.set_gravity(Vector2.RIGHT)
		"Zero gravity": player.set_gravity(Vector2.ZERO)
		"Gravity well":
			for e in enemies:
				if is_instance_valid(e) and e.position.distance_to(player.position)<220: e.velocity+=(player.position-e.position).normalized()*150
		"Attract","Repel","Transfer momentum","Redirect force":
			field_repel=law in ["Repel","Transfer momentum"]
			field_timer=.85
			if local and law=="Redirect force": relay.cart_speed=-relay.cart_speed+55
		"Heavy cargo","Light cargo":
			if local:
				relay.mass=3.0 if law=="Heavy cargo" else .5
				if relay.kind=="mass" and relay.mass>1: relay.done()
		"Low friction":
			player.grip=.32 if player.grip==1 else 1.
			if local: relay.friction=player.grip
		"Elastic surface":
			player.elasticity=.65 if player.elasticity==0 else 0.
			if local: relay.elasticity=player.elasticity
		"Freeze","Slow field":
			machine_freeze=4.0 if Profile.upgrades.has("stasis") else 2.7
			for e in enemies:
				if is_instance_valid(e) and e.position.distance_to(player.position)<230:
					if law=="Slow field": e.slow_time=machine_freeze
					else: e.frozen=machine_freeze
			if local:
				relay.frozen=machine_freeze
				relay.last_time_law="freeze"
				if law=="Slow field":
					relay.frozen=0
					relay.slowed=machine_freeze
		"Rewind":
			for e in enemies:
				if is_instance_valid(e) and e.position.distance_to(player.position)<220: e.rewind()
			if local: relay.rewind_object()
		"Phase shift": player.phase_time=2.1
	Sound.cue("freeze" if law in ["Freeze","Rewind","Slow field"] else "flip")
	burst(player.position)
	if Profile.settings.motion:
		pulse_t=0
		distortion.material.set_shader_parameter("origin",player.get_global_transform_with_canvas().origin/Vector2(640,360))
		distortion.show()
	message.emit(law)

func store_checkpoint() -> void:
	if sandbox: return
	var flags: Array=[]
	for relay in relays: flags.append(relay.active)
	Profile.checkpoint={"forecast":forecast,"id":level_id,"seed":seed_value,"at":checkpoint_x,"trial_index":trial_index,"flags":flags,"cleared":cleared.duplicate(),"elapsed":elapsed,"hits":hits,"lesson":lesson,"stability":stability,"best_rank":best_rank,"anomaly_in":next_anomaly,"anomaly_rng":anomaly_rng.state,"anomaly":anomaly,"anomaly_left":anomaly_left,"field_center":field_center}
	Profile.save()

func restore(state: Dictionary) -> void:
	trial_index=clampi(int(state.get("trial_index",0)),0,trial_points.size())
	checkpoint_x=int(state.get("at",0))
	var flags: Array=state.get("flags",[])
	for i in mini(flags.size(),relays.size()): relays[i].active=flags[i]
	cleared=state.get("cleared",{}).duplicate()
	for i in enemies.size():
		if cleared.get(str(i),false) and is_instance_valid(enemies[i]):
			if enemies[i].boss: boss_dead=true
			enemies[i].queue_free()
	player.position=Vector2(checkpoint_x if checkpoint_x else 62,FLOOR-16)
	elapsed=float(state.get("elapsed",0))
	hits=int(state.get("hits",0))
	lesson=bool(state.get("lesson",false))
	best_rank=clampi(int(state.get("best_rank",0)),0,RANKS.size()-1)
	stability=clampf(float(state.get("stability",100)),0,100)
	next_anomaly=float(state.get("anomaly_in",next_anomaly))
	anomaly_rng.state=int(state.get("anomaly_rng",anomaly_rng.state))
	anomaly=state.get("anomaly","")
	anomaly_left=float(state.get("anomaly_left",0))
	field_center=state.get("field_center",Vector2.ZERO)
	if anomaly=="Reality reconstruction" and anomaly_left>0: field.reconfigure_plates(true)
	update_exit()

func _on_fallen() -> void:
	style_left=0
	style_points=0
	style_hits=0
	recent_hits.clear()
	death_time=.70
	died.emit()

func _physics_process(dt: float) -> void:
	if finished: return
	if player.dead:
		death_time-=dt
		if death_time<=0:
			player.revive(Vector2(checkpoint_x if checkpoint_x else 62,FLOOR-16))
			message.emit("Signal restored   /   checkpoint")
		return
	if not boost_claimed and player.position.distance_to(Vector2(1224,276))<28:
		boost_claimed=true
		player.health=mini(player.max_health,player.health+2)
		player.energy=100
		player.hit_time=2.2
		Sound.cue("pickup")
		message.emit("Shield cell   /   health and energy restored")
	update_trial(dt)
	elapsed+=dt
	clock+=dt
	if distortion.visible:
		pulse_t+=dt*2.5
		distortion.material.set_shader_parameter("progress",pulse_t)
		if pulse_t>=1: distortion.hide()
	warp_wait-=dt
	field_timer-=dt
	shake=maxf(0,shake-dt)
	for i in range(traces.size()-1,-1,-1):
		traces[i].time-=dt
		if traces[i].time<=0: traces.remove_at(i)
	if Input.is_action_just_pressed("compiler"): compiler_requested.emit()
	if Input.is_action_just_pressed("use"): use()
	if finished: return
	if Input.is_action_just_pressed("gravity"): cast("Gravity flip")
	if Input.is_action_just_pressed("freeze"): cast("Freeze")
	if Input.is_action_just_pressed("rewind"): cast("Rewind")
	if Input.is_action_just_pressed("phase"): cast("Phase shift")
	if Input.is_action_pressed("magnet") and available("Attract") or field_timer>0:
		var repel:=field_repel if field_timer>0 else Input.is_action_pressed("down")
		for relay in relays: relay.field(repel,dt)
		for e in enemies:
			if is_instance_valid(e) and e.position.distance_to(player.position)<115:
				e.velocity.x+=signf(player.position.x-e.position.x)*dt*250*(-1 if repel else 1)
	if level_id==1 and solved()>0 and not lesson:
		lesson=true
		player.set_gravity(Vector2.UP)
		message.emit("Gravity inverted   /   %s restores the floor"%Profile.key("gravity"))
	if machine_freeze>0: machine_freeze-=dt
	else:
		for i in platforms.size():
			var rail:=rails[i]
			platforms[i].position=rail+Vector2(sin(clock*.8+i)*46,cos(clock+i)*12)
	if player.position.y>350: player.die()
	if player.phase_time<=0:
		for h in hazards:
			if h.grow(5).has_point(player.position) and h.position.y<FLOOR and sin(clock*2.4)>-.1: player.hurt(h.get_center())
	if not sandbox and player.position.distance_to(memory_at)<30 and not Profile.logs.has(str(level_id)):
		Profile.record_log(level_id)
		Sound.cue("pickup")
		message.emit(Campaign.level(level_id).log)
	if checkpoint_x==0 and absf(player.position.x-904)<32 and player.position.y>240:
		checkpoint_x=904
		player.health=player.max_health
		store_checkpoint()
		Sound.cue("pickup")
		message.emit("Checkpoint synchronized   /   %s opens intercom"%Profile.key("use"))
	if level_id%8==0 and player.position.x>length-420 and not boss_dead: Sound.track("fight")
	update_anomaly(dt)
	var lead:=clampf(player.velocity.x*.22,-58,58) if Profile.settings.motion else player.facing*37
	var zoom_target:=1.0+.025*(1-clampf(absf(player.velocity.x)/300,0,1)) if Profile.settings.motion else 1.0
	camera.zoom=camera.zoom.lerp(Vector2.ONE*zoom_target,1-exp(-dt*5))
	var follow:=clampf(player.position.x+lead,320,length-320)
	camera.position=Vector2(roundf(lerpf(camera.position.x,follow,1-exp(-dt*7))),180)
	camera.offset=(shake_axis*sin(clock*110)+shake_axis.orthogonal()*cos(clock*95)*.35)*shake*12 if Profile.settings.motion else Vector2.ZERO
	sky.scroll=camera.position.x-320
	player.queue_redraw()
	queue_redraw()
	hud_changed.emit()

func disturb(cost: float) -> void:
	stability=maxf(0,stability-cost)
	recovery_delay=2.5

func style_rank() -> int:
	return mini(style_points/220,RANKS.size()-1)

func style_hit(move: String) -> void:
	if move=="Stolen law" and not sandbox:
		var key:="field_research_%d"%realm
		if not Profile.secrets.has(key):
			Profile.points+=1
			Profile.discover(key)
			message.emit("Field research verified   /   +1 research point")
	var old_rank:=style_rank()
	style_hits+=1
	style_name=move
	style_left=4.0
	if move not in recent_hits: style_points+=125+25*recent_hits.size()
	recent_hits.push_back(move)
	if recent_hits.size()>3: recent_hits.pop_front()
	best_rank=maxi(best_rank,style_rank())
	if style_rank()>old_rank: player.energy=minf(100,player.energy+6)

func in_time_field(at: Vector2) -> bool:
	return absf(at.x-field_center.x)<124

func update_anomaly(dt: float) -> void:
	style_left=maxf(0,style_left-dt)
	if style_left<=0:
		style_hits=0
		style_points=0
		recent_hits.clear()
	recovery_delay=maxf(0,recovery_delay-dt)
	if recovery_delay<=0: stability=minf(100,stability+dt*1.4)
	player.surf_field=false
	if anomaly_left>0:
		anomaly_left=maxf(0,anomaly_left-dt)
		if anomaly=="Gravity collapse":
			player.surf_field=in_time_field(player.position)
		if anomaly=="Magnetic surge":
			for enemy in enemies:
				if is_instance_valid(enemy) and not enemy.dying and not enemy.boss and in_time_field(enemy.position):
					enemy.velocity+=enemy.position.direction_to(field_center)*dt*170
					enemy.stun=maxf(enemy.stun,dt*2)
		if anomaly=="Temporal storm":
			for enemy in enemies:
				if is_instance_valid(enemy) and in_time_field(enemy.position):
					enemy.slow_time=maxf(enemy.slow_time,dt*2)
		if anomaly_left<=0:
			player.surf_field=false
			if anomaly=="Reality reconstruction": field.reconfigure_plates(false)
			anomaly=""
			message.emit("Local laws restored")
		return
	# The introductory realms only storm when the player deliberately strains the field.
	if level_id<=8 and stability>70 and anomaly=="": return
	next_anomaly-=dt*(1+(100-stability)/55.0) if anomaly=="" else dt
	if anomaly=="" and next_anomaly<=3:
		anomaly=ANOMALIES[anomaly_rng.randi_range(0,ANOMALIES.size()-1)]
		field_center=player.position
		next_anomaly=3
		Sound.cue("alarm")
		message.emit("Field warning   /   "+anomaly)
	elif next_anomaly<=0:
		anomaly_left=5.0
		if anomaly=="Reality reconstruction": field.reconfigure_plates(true)
		next_anomaly=anomaly_rng.randf_range(17,31)
		message.emit(anomaly)

func _draw() -> void:
	draw_trial()
	if anomaly_left>0 and anomaly in ["Dimensional fracture","Reality blackout"]:
		if anomaly=="Reality blackout": draw_rect(Rect2(0,0,length,360),Color(.02,.04,.08,.38))
		for rift in rift_points():
			draw_arc(rift,13,clock*2,clock*2+5.8,24,Color("#d7bcfa"),2)
			draw_string(FONT,rift-Vector2(48,19),Profile.key("use")+"  CROSS",HORIZONTAL_ALIGNMENT_CENTER,96,9,Color.WHITE)
	if anomaly!="":
		var color:=Color("#aba2fc") if anomaly=="Temporal storm" else Color("#96e8d6")
		for edge in [-124,124]:
			for y in range(46,294,20):
				draw_line(Vector2(field_center.x+edge,y),Vector2(field_center.x+edge,y+6),Color(color,.45))
		for i in 15:
			var x:=field_center.x-120+i*17
			var y:=fposmod(i*57-clock*(25 if anomaly_left>0 else 5),245)+40
			draw_line(Vector2(x,y),Vector2(x+3,y-6),color)
	if not boost_claimed:
		draw_circle(Vector2(1224,276),7,Color("#438873"))
		draw_line(Vector2(1220,276),Vector2(1228,276),Color.WHITE,2)
		draw_line(Vector2(1224,272),Vector2(1224,280),Color.WHITE,2)
	var accent:=Campaign.color(realm)
	for item in deco:
		if not decor_cache.has(item.asset): decor_cache[item.asset]=load("res://assets/terrain/%s.png"%item.asset)
		var tex: Texture2D=decor_cache[item.asset]
		var p:=Vector2(item.x,FLOOR-tex.get_height())
		draw_texture(tex,p,Color(.65,.68,.69,.75))
	for h in hazards:
		if h.position.y<FLOOR:
			var hot:=sin(clock*2.4)>-.1
			draw_rect(h,Color("#ff957f") if hot else Color("#50424b"))
		else: draw_rect(h,Color("#d87058"))
	for at: Vector2 in [link_a,link_b]:
		draw_arc(at,10,clock,clock+4.9,20,Color("#a89ded"),2)
		draw_arc(at,14,-clock,-clock+3.8,16,Color("#746fb2"),1)
	if not Profile.logs.has(str(level_id)):
		var p:=memory_at+Vector2(0,2*sin(clock*3))
		draw_colored_polygon(PackedVector2Array([p+Vector2.UP*7,p+Vector2.RIGHT*5,p+Vector2.DOWN*7,p+Vector2.LEFT*5]),Color("#fbc67c"))
	for relay in relays:
		var y:=51 if relay.position.y<90 else 269
		draw_string(FONT,Vector2(relay.position.x-64,y),LawRelay.NAMES.get(relay.kind,"RELAY"),HORIZONTAL_ALIGNMENT_CENTER,128,9,accent)
	draw_line(Vector2(904,269),Vector2(904,304),accent,2)
	draw_circle(Vector2(904,269),4,accent if checkpoint_x else Color("#8f9daa"))
	draw_string(FONT,Vector2(865,252),"CHECKPOINT",HORIZONTAL_ALIGNMENT_CENTER,78,9,accent)
	draw_string(FONT,Vector2(length-151,216),"EXTRACTION",HORIZONTAL_ALIGNMENT_CENTER,140,10,accent if armed else Color("#8897a8"))
	for tr in traces:
		var fraction:float=1.-float(tr.time)/.32
		var col:=accent
		col.a=1.-fraction
		draw_arc(tr.pos,5+fraction*29,0,TAU,24,col,1.5)
		var tex: Texture2D=preload("res://assets/effects/impact.png")
		var frame:=mini(int(fraction*(tex.get_width()/32)),tex.get_width()/32-1)
		draw_texture_rect_region(tex,Rect2(Vector2(tr.pos)-Vector2(16,16),Vector2(32,32)),Rect2(frame*32,0,32,32),col)

var boost_claimed := false
var trial := "standard"
var trial_points: Array[Vector2] = []
var trial_index := 0
var seconds_left := 0.0
var trial_limit := 0.0
var press_clock := 0.0

func prepare_trial() -> void:
	trial=Campaign.level(level_id).trial
	trial_limit=110.-realm*4
	seconds_left=trial_limit
	if trial in ["flight","swim"]:
		trial_points=[Vector2(633,154),Vector2(770,214),Vector2(955,111)]
	elif trial=="press":
		trial_points=[Vector2(669,285),Vector2(798,285),Vector2(958,285)]

func trial_complete() -> bool:
	return trial_index==trial_points.size()

func press_height(index: int) -> float:
	var cycle:=fposmod(press_clock*(.75+.05*realm)+index*.42,2.8)
	return 35+240*smoothstep(.85,1.2,cycle)*(1.-smoothstep(1.55,2.35,cycle))

func update_trial(dt: float) -> void:
	press_clock+=dt
	player.medium=trial if player.position.x>508 and player.position.x<1038 else ""
	if trial=="timer":
		seconds_left-=dt
		if seconds_left<=0:
			seconds_left=trial_limit
			player.die()
			message.emit("Containment timed out. Recharging at checkpoint.")
	if trial=="press":
		for i in trial_points.size():
			if absf(player.position.x-trial_points[i].x)<19 and player.position.y<32+press_height(i)+12:
				player.hurt(trial_points[i]-Vector2(0,50))
	if trial_index<trial_points.size() and player.position.distance_to(trial_points[trial_index])<32:
		trial_index+=1
		Sound.cue("pickup")
		update_exit()
		message.emit("Field synchronized   %d / %d"%[trial_index,trial_points.size()])

func draw_trial() -> void:
	if trial in ["flight","swim"]:
		var water:=trial=="swim"
		draw_rect(Rect2(508,57,530,247),Color(.12,.57,.73,.31) if water else Color(.52,.48,.8,.15))
		for i in 40:
			var x:=512+fposmod(i*71.+sin(clock+i)*5,520)
			var y:=298-fposmod(i*39.+clock*(12+i%9),233)
			if water: draw_arc(Vector2(x,y),2+i%3,0,TAU,8,Color(.7,.96,1,.48),1)
			else: draw_line(Vector2(x,y),Vector2(x,y+11),Color(.8,.8,1,.55))
	for i in trial_points.size():
		var p:=trial_points[i]
		var c:=Color("#b7f2bd") if i==trial_index else Color("#708493")
		if trial=="press":
			draw_rect(Rect2(p.x-15,32,30,press_height(i)),Color("#6b747e"))
			draw_rect(Rect2(p.x-20,30+press_height(i),40,6),Color("#e1a15a"))
		draw_arc(p,14,0,TAU,24,c,2)
		draw_string(FONT,p+Vector2(-4,4),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,11,c)
