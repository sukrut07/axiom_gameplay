class_name CrewTable
extends ConsoleUI
var forecast := 0
signal completed(won: bool)
var subject_id := 1
var health := [9,8,7,8]
var active := 0
var round_no := 0
var orders := [0,1]
var cover_history := [0.25,0.25]
var arena_clock := 0.0
var last_volley := "Read the orders. Attack an enemy or cover either ally."
var guard := [false,false]
var struck_slots: Array[int] = []
var lamps := [false,true,false,true,false]
var evidence := {}
var note := ""
var done := false

func _ready() -> void:
	super()
	if subject_id==1: plan_round()
	if subject_id==2 and forecast>0:
		# Scramble with legal moves, so every shift still has a solution.
		for i in range(forecast-1,forecast+2): lamps[i]=not lamps[i]
	refresh()

func refresh() -> void:
	clear()
	box(0,0,640,360,Color("#0d1a24bf"))
	header(ShiftWeather.NAMES[forecast].to_upper()+"   /   "+CrewStory.GENRES[subject_id].to_upper(),CrewStory.TITLES[subject_id])
	match subject_id:
		1: draw_bout()
		2: draw_circuit()
		5: draw_ledger()
	focus_first()

func finish(won: bool) -> void:
	if done: return
	done = true
	completed.emit(won)

func draw_bout() -> void:
	var names := ["Vanguard","Ronin","Latch","Bolt"]
	var sheets := ["warrior","hero","machine","droid"]
	var roof := Rooftop.new()
	roof.forecast=forecast
	roof.elapsed=arena_clock
	add_child(roof)
	move_child(roof,1)
	for i in 4:
		var x := 64+i*156
		var sprite := ActorArt.new()
		add_child(sprite)
		sprite.equip(sheets[i])
		sprite.position = Vector2(x,164)
		sprite.scale = Vector2.ONE*1.7
		sprite.flip_h = i>=2
		sprite.modulate.a = 1.0 if health[i]>0 else .22
		if i == active: sprite.mark_playable()
		if i in struck_slots:
			sprite.pose("hurt")
			sprite.self_modulate=Color("#ff927b")
			sprite.create_tween().tween_property(sprite,"self_modulate",Color.WHITE,.34)
			sprite.animation_finished.connect(sprite.pose.bind("idle"),CONNECT_ONE_SHOT)
		box(x-43,174,113,22,Color("#101c29dd"))
		label("%s   %d HP" % [names[i],health[i]],x-41,174,138,26,13)
	var intent := PackedStringArray()
	var power := volley_power()
	for i in 2:
		if health[i+2]>0: intent.append("%s → %s (%d)" % [names[i+2],names[orders[i]],power[i]])
	label("Round %d   ·   %s acts   ·   %s"%[round_no+1,names[active],ShiftWeather.NAMES[forecast]],20,201,600,25,15,AMBER)
	label("Orders    "+"      ".join(intent),20,229,605,26,15,PAPER)
	label(last_volley,20,256,610,30,12,DIM)
	button("Hit Latch",20,301,139,29,act.bind(2),false,health[2]<=0)
	button("Hit Bolt",171,301,139,29,act.bind(3),false,health[3]<=0)
	button("Cover Vanguard",322,301,143,29,act.bind(-1),false,health[0]<=0 or guard[0])
	button("Cover Ronin",477,301,141,29,act.bind(-2),false,health[1]<=0 or guard[1])

func _process(dt: float) -> void:
	arena_clock+=dt

func volley_power() -> Array:
	var bolt: int=[2,1,3,1 if round_no%2==0 else 3][forecast]
	return [3 if health[2]>0 else 0,bolt if health[3]>0 else 0]

func plan_round() -> void:
	orders=RoofOrders.choose(health,volley_power(),cover_history)

func act(target: int) -> void:
	if done: return
	struck_slots.clear()
	if target<0:
		var ally := -target-1
		if ally>1 or health[ally]<=0 or guard[ally]: return
		guard[ally]=true
	else:
		if target not in [2,3] or health[target]<=0: return
		struck_slots.append(target)
		Sound.cue("hit")
		health[target]=maxi(0,health[target]-(3 if active==0 else 2))
	if health[2]+health[3]==0: finish(true); return
	if active==0 and health[1]>0:
		active=1
	else:
		var power := volley_power()
		var hits := [0,0]
		for enemy in 2:
			var aimed: int=orders[enemy]
			if not guard[aimed]: hits[aimed]+=power[enemy]
		for ally in 2:
			if hits[ally]>0: struck_slots.append(ally)
			health[ally]=maxi(0,health[ally]-hits[ally])
			cover_history[ally]=.65*cover_history[ally]+.35*int(guard[ally])
		last_volley="Last volley    Vanguard −%d HP    ·    Ronin −%d HP"%hits
		if health[0]+health[1]==0: finish(false); return
		round_no+=1
		guard=[false,false]
		active=0 if health[0]>0 else 1
		plan_round()
	refresh()

func draw_circuit() -> void:
	label("Each breaker flips its lamp and its immediate neighbours.",24,88,585,55,20,PAPER,true)
	label("Bring all five lamps online together to copy the memory bank.",24,150,585,48,15,DIM,true)
	for i in 5:
		box(30+i*119,216,98,10,AMBER if lamps[i] else Color("#374550"))
		button("%d   %s" % [i+1,"ON" if lamps[i] else "OFF"],30+i*119,246,98,32,flip.bind(i))

func flip(index: int) -> void:
	if done: return
	for i in range(maxi(0,index-1),mini(4,index+1)+1): lamps[i]=not lamps[i]
	Sound.cue("switch")
	if not lamps.has(false): finish(true)
	else: refresh()

func draw_ledger() -> void:
	label(note if not note.is_empty() else "Lamplighter: Two manifests. One says freight, one says passengers. Take statements before you sign.",24,82,593,90,18,PAPER,true)
	button("Interview courier",24,183,177,30,interview.bind("courier"))
	button("Interview engineer",216,183,183,30,interview.bind("engineer"))
	button("Dry the seal" if forecast>=2 and not evidence.has("blotted") else "Examine seal",414,183,172,30,interview.bind("seal"))
	var locked := testimony()<3
	label("Testimony %d / 3     ·     Which manifest goes to dispatch?" % testimony(),24,241,587,32,14,AMBER)
	button("Freight manifest",24,285,205,32,verdict.bind(false),false,locked)
	button("Passenger manifest",244,285,205,32,verdict.bind(true),false,locked)

func testimony() -> int:
	return int(evidence.has("courier"))+int(evidence.has("engineer"))+int(evidence.has("seal"))

func interview(who: String) -> void:
	if who=="seal" and forecast>=2 and not evidence.has("blotted"):
		evidence.blotted=true
		note="Rainwater pools in the seal. You blot the page. Examine it again to read the impression."
		refresh()
		return
	if who=="seal" and forecast==1 and not evidence.has("engineer"):
		note="The crosswind catches the loose page. Ask the engineer to hold it flat."
		refresh()
		return
	evidence[who]=true
	note={"courier":"Courier: I counted voices on the return lift. Six people answered. The freight sheet says six crates.","engineer":"Engineer: I signed the passenger copy at midnight. The freight clerk clocked out an hour earlier.","seal":"Lamplighter: This freight seal lies over dry ink. Someone stamped the empty copy after the shift."}[who]
	refresh()

func verdict(passengers: bool) -> void:
	if testimony()==3: finish(passengers)
