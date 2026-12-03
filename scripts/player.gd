class_name Subject
extends CharacterBody2D
signal struck(origin: Vector2, facing: Vector2, damage: int)
signal fallen
signal changed
var art := ActorArt.new()
var forecast := 0
var gravity := Vector2.DOWN
var facing := 1.0
var health := 5
var energy := 100.0
var level_id := 1
var grace := 0.0
var buffer := 0.0
var dash_time := 0.0
var dash_wait := 0.0
var air_jumps := 0
var hit_time := 0.0
var attack_time := 0.0
var parry_time := 0.0
var phase_time := 0.0
var floor_last := false
var combo := 0
var strike_sent := true
var power_strike := false
var strike_arc:=Sprite2D.new()
var dead := false
var zero_time := 0.0
var medium := ""
var gravity_factor := 1.0
var grip := 1.0
var elasticity := 0.0
var heavy := false
var foot_time := 0.0
var fall_clock := 0.0
var spawn := Vector2.ZERO
var landed := 0.0
var ledge_latched := false
var reach: float:
	get: return 55.0 + (12 if Profile.upgrades.has("reach") else 0)
var max_health: int:
	get: return 7 if Profile.upgrades.has("armor") else 5

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 4
	var collider := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 7
	capsule.height = 27
	collider.shape = capsule
	add_child(collider)
	add_child(art)
	art.equip(Campaign.ACTORS[Profile.subject])
	art.mark_playable()
	strike_arc.texture=preload("res://assets/effects/power_arc.png")
	strike_arc.hframes=7
	strike_arc.hide()
	add_child(strike_arc)
	art.position.y = 14
	health = max_health

func set_gravity(direction: Vector2) -> void:
	if direction == Vector2.ZERO:
		zero_time = 3
		return
	gravity = direction.normalized()
	up_direction = -gravity
	rotation = gravity.angle()-PI/2
	velocity = velocity.limit_length(160)
	floor_snap_length = 4

func spend(amount: float) -> bool:
	if Profile.upgrades.has("capacitor"): amount *= .75
	if energy < amount: return false
	energy -= amount
	return true

func begin_attack() -> void:
	if dead or attack_time > .0: return
	combo = (combo+1)%2
	power_strike=Input.is_action_pressed("down") and spend(20)
	attack_time = .56 if power_strike else .33
	strike_sent = false
	art.play("combo" if (power_strike or not combo) and art.sprite_frames.has_animation("combo") else "attack")
	art.speed_scale=.72 if power_strike else 1.0
	art.frame = 0
	Sound.cue("heavy" if power_strike else "strike")

func hurt(source: Vector2, amount: int = 1) -> void:
	if hit_time>0 or dead or phase_time>0 or dash_time>0: return
	if parry_time>0:
		Sound.cue("parry")
		struck.emit(global_position,(source-global_position).normalized(),3)
		energy = minf(100,energy+14)
		return
	health -= amount
	hit_time = 1.35 if Profile.settings.assist else .95
	velocity = (global_position-source).normalized()*140-gravity*75
	Sound.cue("hit")
	changed.emit()
	if health<=0: die()

func die() -> void:
	if dead: return
	dead = true
	strike_arc.hide()
	art.play("death")
	fallen.emit()

func revive(at: Vector2) -> void:
	set_gravity(Vector2.DOWN)
	global_position = at
	velocity = Vector2.ZERO
	dead = false
	health = max_health
	energy = 100
	hit_time = .8
	attack_time = 0
	phase_time = 0
	zero_time = 0
	changed.emit()

func _physics_process(dt: float) -> void:
	if dead: return
	var tangent := Vector2(gravity.y,-gravity.x)
	var axis := Input.get_axis("left","right")
	var was_grounded := is_on_floor()
	landed=maxf(0,landed-dt)
	var crouch := Input.is_action_pressed("down") and was_grounded
	if absf(axis)>.05: facing = signf(axis)
	if Input.is_action_just_pressed("jump"): buffer=.14
	buffer=maxf(0,buffer-dt)
	grace = .12 if was_grounded else maxf(0,grace-dt)
	if was_grounded: air_jumps=1 if level_id>=17 else 0
	if Input.is_action_just_pressed("attack"): begin_attack()
	if Input.is_action_just_pressed("parry") and spend(7): parry_time=.28
	if Input.is_action_just_pressed("dash") and dash_wait<=0 and spend(12):
		dash_time=.14
		dash_wait=.49
		Sound.cue("dash")
	var along := velocity.dot(tangent)
	var normal := velocity.dot(gravity)
	var speed := 66.0 if crouch else 175.0
	if heavy: speed *= .82
	var wind := 19.0 if forecast in [1,3] and not was_grounded else 0.0
	var traction := .72 if forecast>=2 and was_grounded else 1.0
	along = move_toward(along,axis*speed+wind,dt*(950 if absf(axis)>.05 else 1100)*grip*traction)
	if medium in ["flight","swim"]:
		var vertical:=Input.get_axis("up","down")
		if Input.is_action_pressed("jump"): vertical=-1
		normal=move_toward(normal,vertical*(145 if medium=="swim" else 205)+(12 if medium=="swim" else 0),dt*520)
		along=move_toward(along,axis*(124 if medium=="swim" else 192),dt*540)
	elif zero_time>0:
		normal = move_toward(normal,Input.get_axis("up","down")*155,dt*600)
		zero_time -= dt
	else:
		normal = minf(normal+dt*690*gravity_factor,365)
	if is_on_wall() and not was_grounded and axis!=0 and normal>0:
		ledge_latched=Input.is_action_pressed("up")
		normal = -70.0 if ledge_latched else minf(normal,48)
	if buffer>0 and (grace>0 or is_on_wall() or air_jumps>0):
		if is_on_wall() and not was_grounded: along = get_wall_normal().dot(tangent)*230
		elif grace<=0: air_jumps-=1
		normal=-329
		grace=0
		buffer=0
		Sound.cue("jump")
	if Input.is_action_just_released("jump") and normal < -120: normal *= .52
	if dash_time>0:
		along=facing*390
		normal=0
	velocity = tangent*along+gravity*normal
	move_and_slide()
	if is_on_floor() and not floor_last:
		Sound.cue("land")
		landed=.10
		if elasticity>0 and normal>100: velocity -= gravity*normal*elasticity
	floor_last=is_on_floor()
	foot_time -= dt
	if floor_last and absf(along)>50 and foot_time<=0:
		Sound.cue("step")
		foot_time=.29
	attack_time=maxf(0,attack_time-dt)
	strike_arc.visible=power_strike and attack_time<.30 and attack_time>.06
	if strike_arc.visible:
		strike_arc.flip_h=facing<0
		strike_arc.position=Vector2(16*facing,-2)
		strike_arc.frame=clampi(int((.30-attack_time)*29),0,6)
	if attack_time < .20 and not strike_sent:
		strike_sent=true
		struck.emit(global_position,tangent*facing,5 if power_strike else (2 if combo==0 else 1))
		if power_strike: velocity+=tangent*facing*94
	if attack_time<=0: art.speed_scale=1.0
	dash_time=maxf(0,dash_time-dt)
	dash_wait=maxf(0,dash_wait-dt)
	parry_time=maxf(0,parry_time-dt)
	phase_time=maxf(0,phase_time-dt)
	hit_time=maxf(0,hit_time-dt)
	energy=minf(100,energy+dt*15)
	art.flip_h=facing<0
	art.scale=Vector2(1.08,.78) if crouch or landed>0 else (Vector2(1.15,.87) if dash_time>0 else Vector2.ONE)
	if hit_time>.76: art.pose("hurt")
	elif attack_time>0: pass
	elif dash_time>0: art.pose("dash")
	elif is_on_wall() and not floor_last: art.pose("wall")
	elif not floor_last: art.pose("jump" if normal<0 else "fall")
	elif crouch: art.pose("crouch")
	else: art.pose("run" if absf(axis)>.05 else "idle")
	art.modulate=Color("8cf1eb") if phase_time>0 or parry_time>0 else Color(1,1,1,.55 if hit_time>0 and int(hit_time*14)%2==0 else 1.0)

func _draw() -> void:
	if parry_time>0: draw_arc(Vector2.ZERO,22,0,TAU,24,Color("baffde"),2)
