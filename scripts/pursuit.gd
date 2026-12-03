class_name GrovePursuit
extends Node2D
var forecast := 0
signal completed(won: bool)
const POSTS := [Vector2(176,111),Vector2(392,265),Vector2(524,105)]
const EXIT := Vector2(586,259)
var deadline := 0.0
var guest_actor := ""
var runner:=ActorArt.new()
var hunters: Array[ActorArt]=[]
var index:=0
var health:=3
var grace:=1.0
var dash:=0.0
var recovery:=0.0
var elapsed:=0.0
var ended:=false
var last_direction:=Vector2.RIGHT

func _ready() -> void:
	add_child(runner)
	runner.equip(guest_actor if guest_actor != "" else Campaign.ACTORS[Profile.subject])
	runner.mark_playable()
	runner.position=Vector2(68,204)
	for p: Vector2 in [Vector2(554,157),Vector2(313,62)]:
		var d:=ActorArt.new()
		add_child(d)
		d.equip("droid")
		d.position=p
		hunters.append(d)
	Sound.track("factory")

func finish(won: bool) -> void:
	if ended: return
	ended=true
	completed.emit(won)

func _physics_process(dt: float) -> void:
	if ended: return
	elapsed+=dt
	if deadline>0 and elapsed>=deadline:
		finish(false)
		return
	grace-=dt
	recovery-=dt
	dash-=dt
	var axis:=Input.get_vector("left","right","up","down")
	if axis.length_squared()>.1: last_direction=axis.normalized()
	if Input.is_action_just_pressed("dash") and recovery<=0:
		dash=.19
		recovery=1.15
		Sound.cue("dash")
	var wind := Vector2(12,0) if forecast in [1,3] else Vector2.ZERO
	var pace := 96 if forecast>=2 else 104
	runner.position+=((last_direction*280 if dash>0 else axis*pace)+wind)*dt
	runner.position=runner.position.clamp(Vector2(20,65),Vector2(620,320))
	runner.flip_h=last_direction.x<0
	runner.pose("run" if axis.length_squared()>.01 or dash>0 else "idle")
	runner.modulate=Color("#a1e8ff") if grace>0 else Color.WHITE
	for i in hunters.size():
		var d:=hunters[i]
		var aim:=runner.position+(last_direction*38 if i==1 else Vector2.ZERO)
		d.position=d.position.move_toward(aim,(53+index*7+i*3)*dt)
		d.pose("run")
		d.flip_h=d.position.x>runner.position.x
		if grace<=0 and dash<=0 and d.position.distance_to(runner.position)<18:
			health-=1
			grace=1.4
			Sound.cue("hit")
			if health<=0: finish(false); return
	if index<POSTS.size() and runner.position.distance_to(POSTS[index])<21:
		index+=1
		Sound.cue("switch")
	if index==POSTS.size() and runner.position.distance_to(EXIT)<22: finish(true); return
	queue_redraw()

func _draw() -> void:
	draw_texture(preload("res://assets/expeditions/grove.png"),Vector2.ZERO)
	for i in POSTS.size():
		var col:=Color("#ffcd74") if i==index else Color("#98cead")
		draw_circle(POSTS[i],12,Color("#263d38"))
		draw_arc(POSTS[i],13,0,TAU,24,col,2)
		draw_string(ConsoleUI.FONT,POSTS[i]+Vector2(-3,4),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,12,col)
	draw_arc(EXIT,14+sin(elapsed*3),0,TAU,32,Color("#b1fbdc") if index==3 else Color("#60736c"),3)
	draw_rect(Rect2(8,8,624,38),Color("#101e28ef"))
	var title := "CANOPY PURSUIT" if deadline<=0 else "LAST DISPATCH   %ds" % ceili(maxf(0,deadline-elapsed))
	draw_string(ConsoleUI.FONT,Vector2(16,24),"%s     /     SIGNALS %d / 3     /     HEALTH %d"%[title,index,health],HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color.WHITE)
	draw_string(ConsoleUI.FONT,Vector2(16,39),"Move in four directions. Dash past the hunters. "+("Reach the green exit." if index==3 else "Reach signal %d."%(index+1)),HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("#bbdacf"))
