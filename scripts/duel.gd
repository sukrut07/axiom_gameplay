class_name GuardianDuel
extends Node2D
var support_index:=-1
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
	wall(Rect2(-16,0,20,300))
	wall(Rect2(636,0,20,300))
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
	rival.target=fighter
	rival.realm=realm
	rival.boss=true
	rival.scale=Vector2.ONE*1.55
	rival.position=Vector2(425,268)
	add_child(rival)
	fighter.struck.connect(func(origin: Vector2, direction: Vector2, power: int):
		var delta_pos:=rival.position-origin
		if delta_pos.length()<fighter.reach*1.4+20 and (direction.dot(delta_pos)>0 or delta_pos.length()<25):
			rival.take_hit(power,direction)
			fighter.impact_hold=.10 if rival.dying else (.075 if power>=4 else .04)
			hit_at=rival.position
			flash=.24
			Sound.cue("hit"))
	fighter.perfect_dodge.connect(func(_origin): rival.slow_time=maxf(rival.slow_time,.45))
	combat.actor=fighter
	combat.foes.append(rival)
	combat.level=11+realm*4
	combat.arena=true
	combat.partner=support_index
	add_child(combat)
	rival.destroyed.connect(func(_at): finish(true))
	fighter.fallen.connect(func(): finish(false))
	var display:=Node2D.new()
	add_child(display)
	display.draw.connect(func(): draw_hud(display))
	display.name="Display"
	Sound.track("fight")

func finish(won: bool) -> void:
	if over: return
	over=true
	fighter.set_physics_process(false)
	rival.set_physics_process(false)
	await get_tree().create_timer(.45,false).timeout
	if is_inside_tree(): completed.emit(won)

func _process(dt: float) -> void:
	time+=dt
	flash=maxf(0,flash-dt)
	ridge.position.x=roundf(-30-fighter.position.x*.07+sin(time*.25)*3)
	scenery.scroll=sin(time*.15)*13+fighter.position.x*.1
	if is_instance_valid(forest):
		forest.position.x=-9+sin(time*.17)*6
		$Canopy.position.x=-20+sin(time*.23)*10
	$Display.queue_redraw()

func draw_hud(d: Node2D) -> void:
	for i in 2:
		var x:=14+318*i
		d.draw_rect(Rect2(x,12,295,38),Color("#101c25ef"))
		var hp:=float(fighter.health)/fighter.max_health if i==0 else (float(rival.hp)/rival.maximum if is_instance_valid(rival) else 0.)
		d.draw_string(ConsoleUI.FONT,Vector2(x+8,30),("Warden shell" if pilot_guardian else Campaign.SUBJECTS[guest_subject if guest_subject >= 0 else Profile.subject]) if i==0 else Campaign.GUARDIANS[realm],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
		d.draw_rect(Rect2(x+8,36,279,6),Color("#3a4144"))
		d.draw_rect(Rect2(x+8,36,279*clampf(hp,0.,1.),6),Color("#b3e7bc") if i==0 else Color("#ef996a"))
	d.draw_rect(Rect2(0,329,640,31),Color("#101c25ef"))
	d.draw_string(ConsoleUI.FONT,Vector2(14,349),"%s Strike    Down + strike: heavy    %s Parry    %s Dash    Esc Leave"%[Profile.key("attack"),Profile.key("parry"),Profile.key("dash")],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
	if flash>0: d.draw_arc(hit_at,10+(1-flash/.24)*28,-2.8,1.65,16,Color("#ffcb80"),2)
