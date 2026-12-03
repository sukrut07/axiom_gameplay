class_name CrewTable
extends ConsoleUI
var forecast := 0
signal completed(won: bool)
var subject_id := 1
var health := [9,8,7,8]
var active := 0
var round_no := 0
var guard := [false,false]
var lamps := [false,true,false,true,false]
var evidence := {}
var note := ""
var done := false

func _ready() -> void:
	super()
	if subject_id==2 and forecast>0:
		# Scramble with legal moves, so every shift still has a solution.
		for i in range(forecast-1,forecast+2): lamps[i]=not lamps[i]
	refresh()

func refresh() -> void:
	clear()
	box(0,0,640,360,Color("#0d1a24bf"))
	header(CrewStory.GENRES[subject_id].to_upper(),CrewStory.TITLES[subject_id])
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
		label("%s   %d HP" % [names[i],health[i]],x-41,174,138,26,13)
	var target := enemy_target()
	label("Round %d   ·   %s acts. Enemy orders target %s." % [round_no+1,names[active],names[target]],20,214,600,32,16,AMBER)
	label("Latch hits for 3, Bolt for 2. Cover absorbs either attack for the round.",20,247,605,30,13,DIM)
	button("Hit Latch",22,296,137,29,act.bind(2),false,health[2]<=0)
	button("Hit Bolt",173,296,137,29,act.bind(3),false,health[3]<=0)
	button("Cover "+names[target],324,296,211,29,act.bind(-1))

func enemy_target() -> int:
	var target := round_no%2
	return target if health[target]>0 else 1-target

func act(target: int) -> void:
	if done: return
	if target == -1:
		guard[enemy_target()] = true
	else:
		health[target] = maxi(0,health[target]-(3 if active==0 else 2))
	if health[2]+health[3]==0: finish(true); return
	if active==0 and health[1]>0:
		active=1
	else:
		var aimed := enemy_target()
		if not guard[aimed]:
			health[aimed]=maxi(0,health[aimed]-(3 if health[2]>0 else 0)-(2 if health[3]>0 else 0))
		if health[0]+health[1]==0: finish(false); return
		round_no+=1
		guard=[false,false]
		active=0 if health[0]>0 else 1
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
