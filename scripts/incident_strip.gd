extends Control

# A recovered camera feed. The operator, witness and machinery share one pixel stage.
const PROPS := ["vault_door","generator","lamp","cable_spool","vault_cabinet","machine","console","core"]
const CREW := ["warrior","cyborg","lamplighter","hero3","hero1","droid","hero","boss"]
const TRANSMISSIONS := [
	["The badge fits the quarantine lock.", "Behind the glass, a guard slides you the override key.", "The Warden steps aside. A second set of footsteps follows yours."],
	["Someone left one furnace burning.", "A pulse blinks on the warm cell's meter. Someone is breathing.", "The Keeper swaps the cell to reserve power. The patient travels with you."],
	["Three lights hang over an empty shaft.", "You turn the badge upside down. Three workers wave from the ceiling.", "The crew blink their lamps in order. You mark all three present."],
	["A knock travels up the drill cable.", "You still the motor. Two knocks come back, then a third.", "The Walker pays out cable until a second pair of hands catches it."],
	["The vault reader asks for the operator who sealed it.", "Under a layer of paint you find the same number as your badge.", "The Witness opens its archive. The order to seal the doors was yours."],
	["The presses keep moving after their belts stop.", "In the gap between strokes, you hear a passenger's name.", "You hold the exit open while the Heart reads the manifest aloud."],
	["Someone wearing your badge is already here.", "Your double turns for the exit before you touch the switch.", "This time you wait for the passenger. Your double steps aside."],
	["Seven lines reach the console. The eighth is dark.", "The Architect unclips its badge and lays it beside yours.", "All eight lines are live. The Architect takes its hands off the controls."]
]

func caption() -> String:
	var chamber:=(room_id-1)%8
	if chamber not in [0,3,7]: return Campaign.level(room_id).log
	return TRANSMISSIONS[realm][[0,3,7].find(chamber)]

var room_id := 0
var ending := -1
var realm := 0
var elapsed := 0.0
var operator := ActorArt.new()
var witness := ActorArt.new()
var machine := Sprite2D.new()
var scenery := RealmBackdrop.new()
var signal_lamps := Node2D.new()

func _ready() -> void:
	clip_contents=true
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	realm=clampi(int((room_id-1)/8.0),0,7)
	add_child(scenery)
	scenery.configure(realm)
	scenery.position.y=-223
	machine.texture=load("res://assets/terrain/%s.png"%PROPS[realm])
	machine.centered=false
	machine.position=Vector2(341,96-machine.texture.get_height())
	add_child(machine)
	for actor in [witness,operator]:
		add_child(actor)
		actor.scale=Vector2.ONE*1.45
	operator.equip(Campaign.ACTORS[Profile.subject])
	witness.equip(CREW[realm])
	witness.flip_h=true
	add_child(signal_lamps)
	signal_lamps.draw.connect(draw_signal)

func _process(dt: float) -> void:
	elapsed+=dt
	var t:=minf(elapsed,7)
	var approach:=clampf(t/2.3,0,1)
	var response:=clampf((t-3.1)/2.5,0,1)
	scenery.scroll=t*8
	operator.position=Vector2(roundf(lerpf(130,283,approach)),96)
	operator.pose("run" if approach<1 else ("attack" if t<3.1 else "idle"))
	var freed:=room_id>0 and room_id%8==0
	witness.position=Vector2(roundf(lerpf(436,539 if freed else 399,response)),96)
	witness.pose("run" if response>0 and response<1 else "idle")
	witness.flip_h=not freed
	if realm==2:
		witness.rotation=PI
		witness.position.y=11
	if realm==6:
		witness.modulate=Color(.55,.94,1,.42)
		witness.position.x=operator.position.x+80+roundf(25*(1-response))
	match realm:
		0:
			if freed: machine.position.y=96-machine.texture.get_height()-roundf(response*40)
		1:
			machine.modulate=Color.WHITE.lerp(Color("#ffc183"),response)
		3:
			witness.position.y+=roundf((1-response)*32)
		4:
			machine.modulate=Color("#7c8297").lerp(Color.WHITE,response)
		5:
			machine.position.y=96-machine.texture.get_height()+roundf(sin(t*8)*(1-response)*4)
		7:
			witness.position.x+=roundf(response*26)
	if room_id==0:
		machine.position.y=96-machine.texture.get_height()+roundf(response*32)
		witness.position.y-=roundf(response*38)
	if ending==1: machine.modulate=Color.WHITE.lerp(Color("#39474c"),response)
	if ending==2: operator.position.y-=roundf(response*34)
	signal_lamps.queue_redraw()

func draw_signal() -> void:
	var tint:=Campaign.color(realm)
	signal_lamps.draw_rect(Rect2(0,96,size.x,8),Color("#233437"))
	signal_lamps.draw_line(Vector2(0,96),Vector2(size.x,96),tint.darkened(.4),2)
	var active:=elapsed>=2.3
	for i in 8:
		var x:=313+i*11
		var on:=active and (elapsed-2.3)*5>i
		var color:=tint if on else Color("#344849")
		signal_lamps.draw_rect(Rect2(x,18,7,3),color)
	if realm==2:
		for i in 3:
			signal_lamps.draw_rect(Rect2(395+i*13,10,6,5),tint if elapsed>2+i*.65 else Color("#3b5252"))
	if realm==3:
		signal_lamps.draw_line(Vector2(346,56),witness.position-Vector2(0,17),tint,1)
	if realm==4 and active:
		signal_lamps.draw_rect(Rect2(345,65,13,7),Color("#e5bb83"))
	if realm==5 and active:
		for i in 4:
			var x:=roundf(347+fmod(elapsed*19+i*26,98))
			signal_lamps.draw_rect(Rect2(x,78,7,5),tint)
	if active and elapsed<4:
		var spread:=(elapsed-2.3)*28
		signal_lamps.draw_arc(Vector2(346,70),4+spread,0,TAU,24,Color(tint,1-spread/50),2)
