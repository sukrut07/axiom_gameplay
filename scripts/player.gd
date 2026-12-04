class_name Subject
extends CharacterBody2D
signal struck(origin: Vector2, facing: Vector2, damage: int)
signal landing_impact(speed: float)
signal perfect_dodge(origin: Vector2)
signal perfect_parry(origin: Vector2)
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
var damage_flash := 0.0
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
var surf_field := false
var gravity_factor := 1.0
var grip := 1.0
var elasticity := 0.0
var heavy := false
var foot_time := 0.0
var fall_clock := 0.0
var spawn := Vector2.ZERO
var landed := 0.0
var ledge_latched := false
const FX := preload("res://scripts/action_effect.gd")
var dash_chain := 0
var absorb_attack: Callable
var catch_projectile: Callable
var attack_buffer := 0.0
var combo_window := 0.0
var wall_fuel := .7
var momentum_time := 0.0
var dash_direction := Vector2.RIGHT
var echo_clock := 0.0
var impact_hold := 0.0
var dodged := false
var slamming := false
var slide_time := 0.0
var grapple_anchor := Vector2.ZERO
var step_sound := "step"
var jump_windup := 0.0
var tutorial_moves: Dictionary = {}

func effect(kind: String, at: Vector2, direction: Vector2, tint := Color("#98ffe3")) -> void:
	FX.spawn(get_parent(), at, kind, direction, tint)

func performed(id: String) -> void:
	tutorial_moves[id] = true


func afterimage() -> void:
	var ghost := Sprite2D.new()
	ghost.texture = art.sprite_frames.get_frame_texture(art.animation, art.frame)
	ghost.offset = art.offset
	ghost.flip_h = art.flip_h
	get_parent().add_child(ghost)
	ghost.global_transform = art.global_transform
	ghost.modulate = Color(.46,.98,.88,.48)
	ghost.z_index = -1
	var fade := ghost.create_tween()
	fade.tween_property(ghost, "modulate:a", 0.0, .18)
	fade.tween_callback(ghost.queue_free)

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
	if direction.normalized() != gravity and is_inside_tree():
		effect("flip", global_position, direction)
		if not is_on_floor(): performed("flip")
	gravity = direction.normalized()
	up_direction = -gravity
	rotation = gravity.angle()-PI/2
	velocity = velocity.limit_length(400)
	floor_snap_length = 4

func spend(amount: float) -> bool:
	if Profile.upgrades.has("capacitor"): amount *= .75
	if energy < amount: return false
	energy -= amount
	return true

func begin_attack() -> void:
	if dead: return
	if attack_time>0:
		if attack_time<.13: attack_buffer=.15
		return
	combo=combo%3+1 if combo_window>0 else 1
	combo_window=.68
	power_strike=Input.is_action_pressed("down") and spend(20)
	attack_time = .56 if power_strike else .33
	strike_sent = false
	art.play("combo" if (power_strike or combo>1) and art.sprite_frames.has_animation("combo") else "attack")
	art.speed_scale=.72 if power_strike else 1.0
	art.frame = 0
	Sound.cue("heavy" if power_strike else "strike")

func hurt(source: Vector2, amount: int = 1) -> void:
	if hit_time>0 or dead or phase_time>0: return
	if dash_time>0:
		if not dodged and dash_time>.06:
			dodged=true
			effect("dodge",global_position,-gravity)
			perfect_dodge.emit(source)
			Sound.cue("parry")
		return
	if parry_time>0:
		if parry_time>.18:
			perfect_parry.emit(source)
		parry_time=0
		Sound.cue("parry")
		struck.emit(global_position,(source-global_position).normalized(),3)
		energy = minf(100,energy+14)
		return
	effect("spark",global_position,source.direction_to(global_position),Color("#ff987e"))
	if absorb_attack.is_valid() and absorb_attack.call(source,amount): return
	health -= amount
	damage_flash=.075
	hit_time = 1.35 if Profile.settings.assist else .95
	velocity = (global_position-source).normalized()*140-gravity*75
	Sound.cue("hit")
	changed.emit()
	if health<=0: die()

func die() -> void:
	if dead: return
	grapple_anchor = Vector2.ZERO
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
	strike_sent = true
	attack_buffer=0
	combo_window=0
	dash_time = 0
	dash_wait = 0
	dash_chain=0
	momentum_time=0
	impact_hold = 0
	buffer = 0
	grace = 0
	slamming = false
	slide_time = 0
	phase_time = 0
	zero_time = 0
	changed.emit()

func _physics_process(dt: float) -> void:
	if dead: return
	if impact_hold>0:
		if attack_time>0 and Input.is_action_just_pressed("attack") and not (Profile.gamepad and Input.is_action_pressed("special")):
			attack_buffer=maxf(attack_time,.15)+dt
		impact_hold-=dt
		return
	var tangent := Vector2(gravity.y,-gravity.x)
	var axis := Input.get_axis("left","right")
	var was_grounded := is_on_floor()
	landed=maxf(0,landed-dt)
	var crouch := Input.is_action_pressed("down") and was_grounded
	if absf(axis)>.05: facing = signf(axis)
	if Input.is_action_just_pressed("jump"):
		buffer=.14
		jump_windup=.032 if was_grounded else 0.0
	jump_windup=maxf(0,jump_windup-dt)
	buffer=maxf(0,buffer-dt)
	grace = .12 if was_grounded else maxf(0,grace-dt)
	if was_grounded: air_jumps=2 if level_id>=17 or Profile.upgrades.has("spring") else 1
	if Input.is_action_just_pressed("attack") and not (Profile.gamepad and Input.is_action_pressed("special")):
		if not was_grounded and Input.is_action_pressed("down") and medium=="":
			slamming=true
			grapple_anchor=Vector2.ZERO
			dash_time=0
		else: begin_attack()
	if Input.is_action_just_pressed("parry") and spend(7): parry_time=.28
	if dash_wait<=0: dash_chain=0
	if Input.is_action_just_pressed("dash") and not (Profile.gamepad and Input.is_action_pressed("special")) and dash_chain<2 and spend(12):
		dash_chain+=1
		attack_buffer=0
		attack_time=0
		strike_sent=true
		momentum_time=.42
		slamming=false
		dodged=false
		echo_clock=0
		dash_direction=(tangent*axis + gravity*Input.get_axis("up","down")).normalized()
		if dash_direction.is_zero_approx(): dash_direction=tangent*facing
		if was_grounded and crouch:
			slide_time=.38
			dash_direction=tangent*facing
		if not was_grounded: performed("dash")
		dash_time=.14
		dash_wait=.55 if dash_chain==1 else .8
		Sound.cue("dash")
	var along := velocity.dot(tangent)
	var normal := velocity.dot(gravity)
	var speed := 66.0 if crouch else 175.0
	if heavy: speed *= .82
	var wind := 19.0 if forecast in [1,3] and not was_grounded else 0.0
	var traction := .72 if forecast>=2 and was_grounded else 1.0
	momentum_time=maxf(0,momentum_time-dt)
	if momentum_time>0 and absf(along)>speed and signf(axis)==signf(along):
		speed=absf(along)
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
		if surf_field and Input.is_action_pressed("jump"):
			normal=move_toward(normal,-95,dt*420)
		else:
			normal=minf(normal+dt*690*gravity_factor,365)
	slide_time=maxf(0,slide_time-dt)
	if slide_time>0 and was_grounded and Engine.get_physics_frames()%3==0:
		effect("dust",global_position+gravity*12,-tangent*facing,Color("#b9a38f"))
	if slide_time>0 and was_grounded: along=facing*285
	if was_grounded: wall_fuel=.7
	ledge_latched=false
	if is_on_wall() and not was_grounded and axis*get_wall_normal().dot(tangent)<0:
		if Engine.get_physics_frames()%6==0: effect("spark",global_position-get_wall_normal()*7,gravity,Color("#ffc37f"))
		ledge_latched=Input.is_action_pressed("up") and wall_fuel>0
		if ledge_latched:
			wall_fuel-=dt
			normal=-145
		else: normal=minf(normal,48)
	if buffer>0 and (grace>0 or is_on_wall() or air_jumps>0):
		if slide_time>0 or absf(along)>=215: momentum_time=.5
		if is_on_wall() and not was_grounded:
			along=get_wall_normal().dot(tangent)*260
			momentum_time=.38
		elif grace<=0:
			air_jumps-=1
			performed("double")
			effect("jump",global_position+gravity*10,gravity)
		effect("dust",global_position+gravity*12,get_wall_normal() if is_on_wall() else -gravity)
		slamming=false
		normal=-329
		grace=0
		buffer=0
		Sound.cue("jump")
	if Input.is_action_just_released("jump") and normal < -120: normal *= .52
	if dash_time>0:
		along=dash_direction.dot(tangent)*390
		normal=dash_direction.dot(gravity)*390
		echo_clock-=dt
		if echo_clock<=0:
			afterimage()
			effect("speed",global_position,-dash_direction)
			echo_clock=.031
	if slamming: normal=515
	velocity = tangent*along+gravity*normal
	if grapple_anchor!=Vector2.ZERO:
		var radial:=global_position.direction_to(grapple_anchor)
		velocity+=radial*dt*940
		if global_position.distance_to(grapple_anchor)>76 and velocity.dot(radial)<0:
			velocity=velocity.slide(radial)
	move_and_slide()
	if is_on_floor() and not floor_last:
		effect("dust",global_position+gravity*13,-gravity,Color("#edcda3"))
		if normal>260:
			landing_impact.emit(normal)
			effect("dust",global_position+gravity*13,-gravity,Color("#efcca0"))
		if slamming:
			effect("slam",global_position+gravity*10,-gravity)
			struck.emit(global_position,Vector2.ZERO,5)
			Sound.cue("heavy")
			performed("slam")
		slamming=false
		Sound.cue("land")
		landed=.10
		if elasticity>0 and normal>100: velocity -= gravity*normal*elasticity
	floor_last=is_on_floor()
	foot_time -= dt
	if floor_last and absf(along)>50 and foot_time<=0:
		effect("dust",global_position+gravity*12,-tangent*facing,Color("#c3b6a1"))
		Sound.cue(step_sound)
		foot_time=clampf(38/maxf(50,absf(along)),.12,.32)
	attack_time=maxf(0,attack_time-dt)
	strike_arc.visible=attack_time<(.30 if power_strike else .20) and attack_time>.06
	strike_arc.scale=Vector2.ONE*(1.0 if power_strike else .7)
	if strike_arc.visible:
		strike_arc.flip_h=facing<0
		strike_arc.position=Vector2(16*facing,-2)
		strike_arc.frame=clampi(int((.30-attack_time)*29),0,6)
	if attack_time < .20 and not strike_sent:
		strike_sent=true
		var strike_dir:=tangent*facing
		if Input.is_action_pressed("up"): strike_dir=(strike_dir*.45-gravity).normalized()
		struck.emit(global_position,strike_dir,5 if power_strike else combo)
		if power_strike: velocity+=tangent*facing*94
	combo_window=maxf(0,combo_window-dt)
	attack_buffer=maxf(0,attack_buffer-dt)
	if attack_buffer>0 and attack_time<=0:
		attack_buffer=0
		begin_attack()
	if attack_time<=0: art.speed_scale=clampf(absf(along)/150,.8,1.5) if was_grounded and axis!=0 else 1.0
	dash_time=maxf(0,dash_time-dt)
	dash_wait=maxf(0,dash_wait-dt)
	parry_time=maxf(0,parry_time-dt)
	phase_time=maxf(0,phase_time-dt)
	hit_time=maxf(0,hit_time-dt)
	damage_flash=maxf(0,damage_flash-dt)
	energy=minf(100,energy+dt*15)
	art.flip_h=facing<0
	art.scale=Vector2(1.08,.86) if crouch or landed>0 or jump_windup>0 else (Vector2(1.15,.87) if dash_time>0 else (Vector2(.94,1.09) if normal < -240 else Vector2.ONE))
	if hit_time>.76: art.pose("hurt")
	elif attack_time>0: pass
	elif dash_time>0: art.pose("dash")
	elif is_on_wall() and not floor_last: art.pose("wall")
	elif not floor_last: art.pose("jump" if normal<0 else "fall")
	elif crouch: art.pose("crouch")
	else: art.pose("run" if absf(axis)>.05 else "idle")
	art.self_modulate=Color(2.5,2.0,1.8) if damage_flash>0 else Color.WHITE
	art.modulate=Color("8cf1eb") if phase_time>0 or parry_time>0 else Color(1,1,1,.55 if hit_time>0 and int(hit_time*14)%2==0 else 1.0)

func _draw() -> void:
	if grapple_anchor!=Vector2.ZERO:
		var end:=to_local(grapple_anchor)
		var mid:=end*.5+Vector2.DOWN*minf(5,end.length()*.04)
		draw_polyline(PackedVector2Array([Vector2.ZERO,mid,end]),Color("#abeadf"),1.5)
	if parry_time>0: draw_arc(Vector2.ZERO,22,0,TAU,24,Color("baffde"),2)
