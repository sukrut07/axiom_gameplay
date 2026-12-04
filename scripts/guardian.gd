class_name Sentinel
extends CharacterBody2D
signal impacted
signal bounced(normal: Vector2)
var stagger:=0.0
var launch_left:=0.0
var bounces_left:=0
var bounce_count:=0
signal destroyed(at: Vector2)
var target: Subject
var art := ActorArt.new()
var boss := false
var realm := 0
var hp := 3
var maximum := 3
var timer := 0.0
var cooldown := 0.0
var windup := false
var facing := -1.0
var home := Vector2.ZERO
var frozen := 0.0
var stun := 0.0
var dying := false
var shot_origin := Vector2.ZERO
var shot_velocity := Vector2.ZERO
var shot_life := 0.0
var attacks := 0
var rush_time := 0.0
var rush_dir := 1.0
var echo_delay := 0.0
var echo_at := Vector2.ZERO
var difficulty: int:
	get: return attack_tier(realm)

static func attack_tier(realm_index: int) -> int:
	return clampi(int(realm_index/3) - int(Profile.settings.assist),0,2)

var impact_hold := 0.0
var slow_time := 0.0
var history: Array[Vector2] = []
var sample_timer := 0.0

func _ready() -> void:
	collision_layer=4
	collision_mask=1
	home=position
	maximum=8+realm*2 if boss else 2+int(realm/3)
	hp=maximum
	var col:=CollisionShape2D.new()
	var shape:=RectangleShape2D.new()
	shape.size=Vector2(34,48) if boss else Vector2(22,23)
	col.shape=shape
	add_child(col)
	add_child(art)
	var boss_art: String=["boss","machine","cyborg","boss","warrior","machine","hero3","boss"][realm]
	art.equip(boss_art if boss else ("machine" if realm in [2,5,7] else "droid"))
	art.position.y=shape.size.y*.5
	if boss: art.modulate=Campaign.color(realm)
	timer=.7

func take_hit(amount: int, push: Vector2) -> void:
	if dying: return
	hp-=amount
	stagger=minf(160,stagger+amount*8)
	impacted.emit()
	var hit_pause:=.10 if hp<=0 else (.075 if amount>=4 else .04)
	art.self_modulate=Color(2.5,2.5,2.5) if Profile.settings.full_fx else Color(1,.82,.72)
	art.create_tween().tween_property(art,"self_modulate",Color.WHITE,.085)
	impact_hold=hit_pause
	preload("res://scripts/action_effect.gd").spawn(get_parent(),global_position,"slam" if hp<=0 else "spark",push,Color("#ffd58b"))
	stun=.18
	var force:=(80+amount*18+stagger)*(0.64 if boss else 1.0)
	var direction:=push.normalized()
	if target and amount>=3 and absf(direction.dot(target.gravity))<.2:
		direction=(direction-target.gravity*.36).normalized()
	velocity=(velocity+direction*force).limit_length(425)
	launch_left=.24 if boss else .45
	bounces_left=1 if amount>=2 else 0
	if amount>=4 and windup:
		windup=false
		cooldown=.85
		stun=.43
	art.play("hurt")
	if hp<=0:
		dying=true
		shot_life=0
		echo_delay=0
		art.play("death")
		art.speed_scale=.65
		if Profile.settings.full_fx:
			var dissolve:=ShaderMaterial.new()
			dissolve.shader=preload("res://shaders/sentinel_dissolve.gdshader")
			art.material=dissolve
			var fade_step:=func(value:float): dissolve.set_shader_parameter("progress",value)
			art.create_tween().tween_method(fade_step,0.0,1.0,.32).set_delay(.24)
		else:
			art.create_tween().tween_property(art,"modulate:a",0.0,.32).set_delay(.24)
		destroyed.emit(position)
		get_tree().create_timer(.62,false).timeout.connect(queue_free)

func rewind() -> void:
	if history.size()>2:
		position=history.front()
		history.clear()
		windup=false
		shot_life=0
		echo_delay=0
		stun=.55

func _physics_process(dt: float) -> void:
	if dying or not is_instance_valid(target): return
	if impact_hold>0:
		impact_hold-=dt
		return
	if frozen>0:
		frozen-=dt
		art.pause()
		queue_redraw()
		return
	if not art.is_playing(): art.play()
	sample_timer-=dt
	if sample_timer<=0:
		history.append(position)
		if launch_left>0 and Profile.settings.motion: target.effect("speed",position,-velocity.normalized(),Color("#ffd58b"))
		if history.size()>40: history.pop_front()
		sample_timer=.075
	if slow_time>0:
		slow_time-=dt
		dt*=.35
	if echo_delay>0:
		echo_delay-=dt
		if echo_delay<=0 and target.position.distance_to(echo_at)<29:
			target.hurt(echo_at)
	var offset_to_target:=target.position-position
	var distance:=offset_to_target.length()
	timer-=dt
	cooldown-=dt
	stun-=dt
	if shot_life>0:
		shot_origin+=shot_velocity*dt
		shot_life-=dt
		if shot_origin.distance_to(target.position)<14:
			var caught:=target.parry_time>0 and target.catch_projectile.is_valid() and bool(target.catch_projectile.call(shot_origin))
			if not caught: target.hurt(shot_origin)
			shot_life=0
	if launch_left>0:
		launch_left-=dt
	elif rush_time>0:
		rush_time-=dt
		velocity.x=rush_dir*240
		if distance<39: target.hurt(position)
		if is_on_wall():
			rush_time=0
			take_hit(2,Vector2(-rush_dir,0))
	elif stun>0: pass
	elif windup:
		velocity.x=0
		if timer<=0:
			attacks+=1
			if boss:
				match realm:
					0,1,7:
						rush_dir=facing
						rush_time=.65
					2,3: velocity.y=-305
					4,6:
						if attacks%3==0 and distance>70: position.x=clampf(target.position.x-facing*71,home.x-175,home.x+90)
					5: frozen=.4
			if distance<(96 if boss else 48): target.hurt(position)
			if distance>=48 or (boss and attacks%2==0):
				shot_origin=position-Vector2(0,7)
				var aim := target.position
				if difficulty>=1: aim += target.velocity.limit_length(150)*.18
				if boss and difficulty==2 and attacks%2==0:
					echo_at=target.position
					echo_delay=.85
				shot_velocity=(aim-shot_origin).normalized()*(120+realm*7+(35 if boss and hp<maximum/2 else 0))
				shot_life=2.1
			windup=false
			cooldown=1.3 if not boss else .9
	elif distance<205 and cooldown<=0 and not target.dead:
		facing=signf(offset_to_target.x)
		windup=true
		timer=(.49 if hp*2<=maximum else .78) if boss else .62
		art.play("attack")
	elif distance<270 and not target.dead:
		velocity.x=signf(offset_to_target.x)*(43 if boss else 34) if absf(offset_to_target.x)>27 else 0.
		art.pose("run" if absf(velocity.x)>1 else "idle")
	elif absf(position.x-home.x)>4:
		velocity.x=signf(home.x-position.x)*26
		art.pose("run")
	else:
		velocity.x=0
		art.pose("idle")
	if distance<270: facing=1 if offset_to_target.x>=0 else -1
	art.flip_h=facing<0
	velocity.y=minf(velocity.y+dt*650,350)
	var incoming:=velocity
	move_and_slide()
	if launch_left>0 and bounces_left>0:
		for i in get_slide_collision_count():
			var normal:=get_slide_collision(i).get_normal()
			if incoming.dot(normal)<-105:
				bounces_left-=1
				bounce_count+=1
				velocity=incoming.bounce(normal)*.7
				launch_left=minf(.24,launch_left+.1)
				bounced.emit(normal)
				target.effect("debris",position,normal,Color("#ffce8f"))
				break
	if position.y>390: position=home
	queue_redraw()

func _draw() -> void:
	if dying: return
	var y:=-34 if boss else -21
	if hp<maximum or boss:
		draw_rect(Rect2(-16,y,32,2),Color("#172632"))
		draw_rect(Rect2(-16,y,32.*hp/maximum,2),Campaign.color(realm))
	if echo_delay>0:
		var center := to_local(get_parent().to_global(echo_at))
		var radius := 29.0 / absf(scale.x)
		draw_arc(center,radius,0,TAU,32,Color("#ffb29d"),2)
		draw_arc(center,radius*clampf(echo_delay/.85,0,1),0,TAU,32,Color("#fbe199"),1)
	if windup:
		draw_arc(Vector2(0,-3),21 if not boss else 35,-PI*.8,PI*.8,20,Color("#ffae75"),1.5)
		draw_line(Vector2(0,y-8),Vector2(0,y-13),Color("#ffca87"),2)
	if frozen>0: draw_arc(Vector2.ZERO,24 if not boss else 40,0,TAU,24,Color("#86e8ff"),1)
	if shot_life>0:
		var p:=to_local(get_parent().to_global(shot_origin))
		draw_line(p-shot_velocity.normalized()*8,p,Color("#ff8b70"),3)
		draw_circle(p,2,Color.WHITE)
