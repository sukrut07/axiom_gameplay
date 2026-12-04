class_name GuardianDuel
extends Node2D
var support_index:=-1
var duo:=false
var opponents:Array[Sentinel]=[]
var combat=preload("res://scenes/combat/combat_stage.tscn").instantiate()
var forecast := 0
signal completed(won: bool)
var realm:=0
var pilot_guardian:=false
var guest_subject := -1
var ridge:=Sprite2D.new()
var fighter:=Subject.new()
var rival:=Sentinel.new()
var scenery:=RealmBackdrop.new()
var forest: Sprite2D
var time:=0.0
var over:=false
var highlights: Array[Dictionary]=[]
var replay_elapsed:=-1.0
const REPLAY_SAMPLES:=18
const SAMPLE_INTERVAL:=3 # Sample at 20 Hz with the default physics clock.
var flash:=0.0
var hit_at:=Vector2.ZERO

func wall(rect: Rect2) -> void:
	var b:=StaticBody2D.new()
	b.position=rect.get_center()
	var c:=CollisionShape2D.new()
	var s:=RectangleShape2D.new()
	s.size=rect.size
	c.shape=s
	b.add_child(c)
	add_child(b)

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(scenery)
	scenery.configure(realm)
	if realm in [0,2,3]:
		forest=Sprite2D.new()
		forest.centered=false
		forest.texture=preload("res://assets/expeditions/sunny_back.png")
		forest.scale=Vector2(660./forest.texture.get_width(),310./forest.texture.get_height())
		add_child(forest)
		var middle:=Sprite2D.new()
		middle.name="Canopy"
		middle.centered=false
		middle.texture=preload("res://assets/expeditions/sunny_middle.png")
		middle.scale=Vector2(680./middle.texture.get_width(),260./middle.texture.get_height())
		middle.position=Vector2(-16,46)
		add_child(middle)
	ridge.centered=false
	ridge.texture=load("res://assets/expeditions/ridge_%d.png"%realm)
	ridge.position=Vector2(-30,103)
	add_child(ridge)
	wall(Rect2(-10,298,660,90))
	wall(Rect2(-16,235,20,65))
	wall(Rect2(636,235,20,65))
	var floor_art:=TextureRect.new()
	floor_art.texture=load("res://assets/terrain/%s.png"%Campaign.TERRAIN[realm])
	floor_art.position=Vector2(0,298)
	floor_art.size=Vector2(640,62)
	floor_art.stretch_mode=TextureRect.STRETCH_TILE
	floor_art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(floor_art)
	fighter.scale=Vector2.ONE*1.55
	fighter.position=Vector2(178,270)
	fighter.forecast=forecast
	add_child(fighter)
	if guest_subject >= 0:
		fighter.art.equip(Campaign.ACTORS[guest_subject])
	if pilot_guardian:
		fighter.art.equip("boss")
		fighter.art.position.y=15
	opponents.append(rival)
	if duo: opponents.append(Sentinel.new())
	for i in opponents.size():
		var enemy:=opponents[i]
		enemy.target=fighter
		enemy.realm=(realm+i)%8
		enemy.boss=true
		enemy.scale=Vector2.ONE*1.55
		enemy.position=Vector2(425+i*90,268)
		add_child(enemy)
		combat.foes.append(enemy)
	fighter.struck.connect(resolve_strike)
	fighter.perfect_dodge.connect(func(_origin):
		for enemy in opponents:
			if is_instance_valid(enemy): enemy.slow_time=maxf(enemy.slow_time,.45))
	combat.actor=fighter
	combat.active_subject=guest_subject if guest_subject>=0 else Profile.subject
	combat.training=duo
	combat.level=11+realm*4
	combat.arena=true
	combat.partner=support_index
	add_child(combat)
	for enemy in opponents: enemy.destroyed.connect(opponent_down)
	fighter.fallen.connect(func(): finish(false))
	var display:=Node2D.new()
	add_child(display)
	display.draw.connect(func(): draw_hud(display))
	display.name="Display"
	Sound.track("fight")

func resolve_strike(origin: Vector2, direction: Vector2, power: int) -> void:
	for enemy in opponents:
		if not is_instance_valid(enemy) or enemy.dying: continue
		var delta_pos:=enemy.position-origin
		if delta_pos.length()>=fighter.reach*1.4+20: continue
		if not direction.is_zero_approx() and direction.dot(delta_pos)<=0 and delta_pos.length()>=25: continue
		var kind:="Ground slam" if direction.is_zero_approx() else ("Heavy slash" if fighter.power_strike else ("Strike" if fighter.is_on_floor() else "Air slash"))
		combat.melee_hit(enemy,power,delta_pos if direction.is_zero_approx() else direction,kind)
		fighter.impact_hold=.10 if enemy.dying else (.075 if power>=4 else .04)
		hit_at=enemy.position
		flash=.24
		Sound.cue("hit")

func opponent_down(_at: Vector2) -> void:
	for enemy in opponents:
		if is_instance_valid(enemy) and not enemy.dying:
			rival=enemy
			return
	finish(true)

func finish(won: bool) -> void:
	if over: return
	over=true
	if won: fighter.art.pose("combo")
	fighter.set_physics_process(false)
	for enemy in opponents:
		if is_instance_valid(enemy): enemy.set_physics_process(false)
	await get_tree().create_timer(.45,false).timeout
	if won and Profile.settings.replay and highlights.size()>1:
		replay_elapsed=0
		combat.get_node("Callouts").hide()
		await get_tree().create_timer(highlights.size()*.05,false).timeout
	if is_inside_tree(): completed.emit(won)

func _physics_process(_dt: float) -> void:
	if over: return
	for enemy in opponents:
		if not is_instance_valid(enemy) or enemy.dying: continue
		if enemy.position.x<0 or enemy.position.x>640 or enemy.position.y<0:
			combat.hit_kind="Dimensional"
			enemy.take_hit(enemy.hp,fighter.position.direction_to(enemy.position))
			combat.hit_kind=""
	if over: return
	if duo and combat.assist_wait<=0 and combat.nearest(fighter.position,140):
		combat.summon()
	if fighter.position.x<0 or fighter.position.x>640 or fighter.position.y<0:
		fighter.die()
		return
	if Profile.settings.replay and Engine.get_physics_frames()%SAMPLE_INTERVAL==0:
		if highlights.size()>=REPLAY_SAMPLES: highlights.pop_front()
		var poses: Array[Dictionary]=[]
		for body in [fighter]+opponents:
			if not is_instance_valid(body) or (body is Sentinel and body.dying): continue
			var art:ActorArt=body.art
			var tex:=art.sprite_frames.get_frame_texture(art.animation,art.frame)
			poses.append({"at":art.global_position,"scale":art.global_scale,"offset":art.offset,"tex":tex,"flip":art.flip_h})
		highlights.append({"poses":poses,"beams":combat.marks.duplicate(true)})

func _process(dt: float) -> void:
	if replay_elapsed>=0: replay_elapsed+=dt
	time+=dt
	flash=maxf(0,flash-dt)
	ridge.position.x=roundf(-30-fighter.position.x*.07+sin(time*.25)*3)
	scenery.scroll=sin(time*.15)*13+fighter.position.x*.1
	if is_instance_valid(forest):
		forest.position.x=-9+sin(time*.17)*6
		$Canopy.position.x=-20+sin(time*.23)*10
	$Display.queue_redraw()

func draw_hud(d: Node2D) -> void:
	if replay_elapsed>=0:
		d.draw_rect(Rect2(0,54,640,270),Color("#10202b"))
		var sample:=highlights[mini(int(replay_elapsed/.05),highlights.size()-1)]
		for pose in sample.poses:
			var tex:Texture2D=pose.tex
			var scale_factor:Vector2=pose.scale
			if pose.flip: scale_factor.x*=-1
			d.draw_set_transform(pose.at,0,scale_factor)
			d.draw_texture(tex,pose.offset-tex.get_size()*.5)
		d.draw_set_transform(Vector2.ZERO)
		for beam in sample.beams: d.draw_line(beam.a,beam.b,beam.color,beam.width)
		d.draw_string(ConsoleUI.FONT,Vector2(22,82),"FINISHER REPLAY",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
	for i in 2:
		var x:=14+318*i
		d.draw_rect(Rect2(x,12,295,38),Color("#101c25ef"))
		var hp:=float(fighter.health)/fighter.max_health if i==0 else (float(rival.hp)/rival.maximum if is_instance_valid(rival) else 0.)
		d.draw_string(ConsoleUI.FONT,Vector2(x+8,30),("Warden shell" if pilot_guardian else Campaign.SUBJECTS[combat.active_subject]) if i==0 else (Campaign.GUARDIANS[rival.realm] if is_instance_valid(rival) else Campaign.GUARDIANS[realm]),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
		d.draw_rect(Rect2(x+8,36,279,6),Color("#3a4144"))
		d.draw_rect(Rect2(x+8,36,279*clampf(hp,0.,1.),6),Color("#b3e7bc") if i==0 else Color("#ef996a"))
	d.draw_rect(Rect2(0,329,640,31),Color("#101c25ef"))
	d.draw_string(ConsoleUI.FONT,Vector2(14,349),"%s Strike    Down + strike: heavy    %s Parry    %s Dash    Esc Leave"%[Profile.key("attack"),Profile.key("parry"),Profile.key("dash")],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
	if flash>0: d.draw_arc(hit_at,10+(1-flash/.24)*28,-2.8,1.65,16,Color("#ffcb80"),2)
