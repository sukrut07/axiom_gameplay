class_name BellTrial
extends Node2D
var forecast := 0
signal completed(won: bool)

const BELLS := [Vector2(202,104),Vector2(332,265),Vector2(494,104)]
const STONE := preload("res://assets/terrain/vault.png")
const LEDGES := [Rect2(0,286,240,28),Rect2(280,286,360,28),Rect2(0,62,260,22),Rect2(300,62,340,22),Rect2(0,64,12,222),Rect2(628,64,12,222)]
var runner := Subject.new()
var rung := 0
var finished := false
var bell_time := 0.0
var secret_time := 0.0

func _ready() -> void:
	for rect: Rect2 in LEDGES:
		var body := StaticBody2D.new()
		var collision := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		collision.shape = shape
		body.position = rect.get_center()
		body.add_child(collision)
		add_child(body)
	runner.position = Vector2(62,260)
	runner.forecast=forecast
	add_child(runner)
	runner.art.equip("hero")

func _physics_process(dt: float) -> void:
	if finished: return
	bell_time += dt
	secret_time -= dt
	if Input.is_action_just_pressed("gravity"):
		runner.set_gravity(-runner.gravity)
		Sound.cue("switch")
	if runner.position.y < 35 or runner.position.y > 345:
		finished = true
		completed.emit(false)
		return
	if runner.position.distance_to(BELLS[rung]) < 23:
		rung += 1
		Sound.cue("switch")
		if rung == BELLS.size():
			finished = true
			completed.emit(true)
			return
	if runner.position.distance_to(Vector2(41,106)) < 25 and Input.is_action_just_pressed("use"):
		Profile.discover("newton")
		secret_time = 4
	queue_redraw()

func _draw() -> void:
	for rect: Rect2 in LEDGES:
		draw_texture_rect(STONE,rect,true)
	for i in BELLS.size():
		var p := BELLS[i] as Vector2
		var tint := Color("#ffd181") if i == rung else Color("#779d96")
		draw_line(p-Vector2(0,11),p-Vector2(0,18),tint)
		draw_arc(p,8,PI,TAU,12,tint,2)
		draw_line(p-Vector2(9,0),p+Vector2(9,0),tint,2)
		draw_circle(p+Vector2(sin(bell_time*3),2),2,tint)
		draw_string(ConsoleUI.FONT,p+Vector2(12,4),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,12,tint)
	draw_circle(Vector2(41,106),4,Color("#ea8c78"))
	draw_line(Vector2(42,102),Vector2(45,99),Color("#9cc492"),2)
	draw_string(ConsoleUI.FONT,Vector2(18,27),"AN APPLE ASCENDING     /     BELLS %d OF 3" % rung,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
	var hint := "Ring the bells in order. %s reverses gravity and local left/right." % Profile.key("gravity")
	if secret_time > 0: hint = "Newton's note: the apple insists that the ceiling fell first."
	draw_string(ConsoleUI.FONT,Vector2(18,338),hint,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
