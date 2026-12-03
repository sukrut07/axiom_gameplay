class_name ArchiveMaze
extends Node2D
var forecast := 0
signal completed(won: bool)
const MAP := [
	"###############",
	"#S....#.....#E#",
	"###.#.#.###.#.#",
	"#...#...#...#.#",
	"#.#######.###.#",
	"#...#K..#.....#",
	"#.#.###.#####.#",
	"#A#...........#",
	"###############"
]
const ORIGIN := Vector2(72,65)
const CELL := Vector2(33,29)
var tile := Vector2i(1,1)
var visual := ActorArt.new()
var key_found := false
var ended := false
var delay := 0.0
var hint := "Find the brass key, then the green door."
var visited := {}

func _ready() -> void:
	add_child(visual)
	visual.equip("hero3")
	visual.mark_playable()
	visual.position = at(tile)

func at(cell: Vector2i) -> Vector2:
	return ORIGIN + Vector2(cell)*CELL + Vector2(16,23)

func move_cell(direction: Vector2i) -> void:
	if ended: return
	var next := tile+direction
	var symbol: String = MAP[next.y][next.x]
	if symbol == "#": return
	tile = next
	visited[tile] = true
	if direction.x != 0: visual.flip_h = direction.x < 0
	if symbol == "K":
		key_found = true
		hint = "The dispatch key fits. Reach the green door."
		Sound.cue("switch")
	if symbol == "A":
		hint = "Ariadne's spool. Someone wound the return journey around the handle."
		Profile.discover("ariadne")
	if symbol == "E" and key_found:
		ended = true
		completed.emit(true)
	queue_redraw()

func _physics_process(dt: float) -> void:
	delay -= dt
	var axis := Input.get_vector("left","right","up","down")
	if axis.length() > .25 and delay <= 0:
		move_cell(Vector2i(int(signf(axis.x)),0) if absf(axis.x)>absf(axis.y) else Vector2i(0,int(signf(axis.y))))
		delay = .16 if forecast>=2 else (.15 if forecast==1 and axis.x<0 else .13)
	visual.position = visual.position.move_toward(at(tile),dt*290)
	visual.pose("run" if visual.position.distance_to(at(tile)) > 1 else "idle")

func _draw() -> void:
	draw_string(ConsoleUI.FONT,Vector2(26,35),"THREAD OF SALT    /    ARCHIVE STACKS",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
	for y in MAP.size():
		for x in MAP[y].length():
			var cell := Vector2i(x,y)
			var rect := Rect2(ORIGIN+Vector2(cell)*CELL,CELL-Vector2.ONE)
			var symbol: String = MAP[y][x]
			draw_rect(rect,Color("#484359") if symbol=="#" else Color("#172734"))
			if symbol=="#": draw_texture_rect(preload("res://assets/terrain/vault.png"),rect,true,Color("#8c85ac"))
			if symbol=="#": draw_line(rect.position+Vector2(2,4),rect.position+Vector2(29,4),Color("#686078"))
			if visited.has(cell): draw_circle(rect.get_center(),2,Color("#899a9b"))
			if symbol=="K" and not key_found: draw_string(ConsoleUI.FONT,at(cell)-Vector2(8,0),"KEY",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("#ffd58e"))
			if symbol=="A": draw_circle(rect.get_center(),3,Color("#dcabaa"))
			if symbol=="E": draw_rect(rect.grow(-7),Color("#aad5b9"),false,2)
	draw_string(ConsoleUI.FONT,Vector2(30,348),hint,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
