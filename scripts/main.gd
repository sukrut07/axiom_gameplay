extends Node
const IncidentStrip := preload("res://scripts/incident_strip.gd")
const UI := preload("res://scripts/interface.gd")
const LAWS := ["Gravity flip","Gravity left","Gravity right","Zero gravity","Gravity well","Attract","Repel","Heavy cargo","Light cargo","Transfer momentum","Redirect force","Low friction","Elastic surface","Freeze","Rewind","Slow field","Phase shift","Physics Theft","Restore stability"]
const BRANCHES := {"orbit":["Third orbit","Capture and throw a third shard"],"spring":["Impulse boots","Access triple jump in every chamber"],"armor":["Reinforced shell","+2 maximum health"],"reach":["Field extension","Longer melee reach"],"capacitor":["Energy recovery","25% lower casting cost"],"stasis":["Temporal lattice","Longer stasis field"]}
var ui:=ConsoleUI.new()
var overlay:=CanvasLayer.new()
var world: Chamber
var backdrop:=RealmBackdrop.new()
var mode:="title"
var previous:="title"
var selected_realm:=0
var selected_subject:=0
var step:=0
var rebinding:=""
var hud_hp: ColorRect
var hud_en: ColorRect
var hud_objective: Label
var hud_tip: Label
var hud_status: Label
var hud_monitor: Label
var hud_law: Label
var map_marker: ColorRect
var hud_note_time:=0.0
var clock:=0.0
var art_preview: ActorArt
var result: Dictionary={}
var settings_tab:=0
var settings_return:="title"
var splash_time:=.9
var support_index:=-1
var selected_level:=1
var replay_seed: int = -1
var crew_log: CrewLog
var credits_return:="title"
var focus_return:=""
var option_action:=""
var busy:=false
var map_dialog:=""
var hud_ticks:=0.0
const MAP_POS := [Vector2(44,121),Vector2(122,87),Vector2(197,117),Vector2(265,69),Vector2(340,105),Vector2(409,61),Vector2(478,92),Vector2(560,49)]

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit=false
	get_window().close_requested.connect(request_close)
	add_child(backdrop)
	backdrop.configure(7)
	overlay.layer=6
	add_child(overlay)
	overlay.add_child(ui)
	Sound.track("explore")
	mode="splash"
	ui.box(0,0,640,360,UI.INK)
	ui.image(preload("res://assets/map/icon.png"),Rect2(296,125,48,48))
	var word:=ui.label("A X I O M",200,187,240,32,24)
	word.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

func _process(dt: float) -> void:
	clock+=dt
	if mode=="splash":
		splash_time-=dt
		if splash_time<=0: title()
	if backdrop.visible: backdrop.scroll=clock*6
	if mode=="play":
		hud_note_time-=dt
		if hud_note_time<=0 and hud_tip: update_hud()
	if mode=="transit":
		splash_time-=dt
		if splash_time<=0: enter_level(selected_level,option_action=="resume")

func page(id: String, realm: int=0) -> void:
	mode=id
	ui.clear()
	art_preview=null
	backdrop.visible=not is_instance_valid(world)
	if backdrop.visible: backdrop.configure(realm)
	if id!="play": ui.box(0,0,640,360,Color("#0b1721df"))

func title() -> void:
	dispose_world()
	page("title",7)
	ui.clear()
	ui.box(0,0,330,360,Color("#0c1924ed"))
	ui.box(26,37,27,3,UI.ACCENT)
	ui.label("AXIOM INDUSTRIES     /     REALITY DIVISION",26,47,342,19,10,UI.ACCENT)
	ui.label("AXIOM",19,56,341,98,76)
	ui.label("THE FRACTURED LAWS",27,147,291,24,18,UI.AMBER)
	ui.label("Eight realms. One failed experiment.",27,182,290,20,13)
	var hero:=ActorArt.new()
	ui.add_child(hero)
	hero.equip("hero")
	hero.position=Vector2(475,265)
	hero.scale=Vector2(3,3)
	var ledge:=ui.image(preload("res://assets/terrain/lab.png"),Rect2(407,265,232,29))
	ledge.stretch_mode=TextureRect.STRETCH_TILE
	var text:="Continue experiment" if Profile.started else "Begin experiment"
	ui.button(text,27,221,211,30,continue_run,true)
	ui.button("Field operations",344,318,162,26,operations)
	ui.button("Settings",27,259,101,25,func(): open_settings("title"))
	ui.button("Credits",137,259,101,25,func(): credits("title"))
	if Profile.started: ui.button("New experiment",27,293,145,23,func(): confirm("new"))
	ui.button("Quit",536,320,80,24,func(): confirm("quit"))
	ui.label("SUBJECT 07   /   ORIGIN SIGNAL",383,302,238,19,10,UI.ACCENT)
	ui.focus_first()

func continue_run() -> void:
	if not Profile.started:
		Profile.started = true
		Profile.save()
		introduction()
	elif not Profile.checkpoint.is_empty():
		transit(int(Profile.checkpoint.id),true)
	else: world_map()

func introduction() -> void:
	page("intro",0)
	ui.header("2097   /   INCIDENT RECORD","The Fracture")
	story_strip(0)
	ui.label("The test was supposed to last one second.",26,190,585,34,21)
	ui.label("The quarantine door drops. Across the glass, a technician falls toward the ceiling. Your badge is still in the lock.",26,229,585,50,15,UI.DIM,true)
	ui.label("EULER   “Take the badge, Seven. That door will listen to you.”",26,275,585,23,13,UI.ACCENT)
	ui.button("Identify subject",36,307,170,29,func(): subjects(true),true)
	ui.focus_first()

func story_strip(id: int, ending := -1) -> IncidentStrip:
	var strip:=IncidentStrip.new()
	strip.room_id=id
	strip.ending=ending
	strip.position=Vector2(22,75)
	strip.size=Vector2(596,104)
	ui.add_child(strip)
	return strip

func world_map() -> void:
	dispose_world()
	page("map",7)
	Sound.track("explore")
	ui.header("CAMPAIGN ATLAS     /     %02d OF 64 CHAMBERS CLEARED"%Profile.completed.size(),"Fracture map")
	ui.image(preload("res://assets/map/archipelago.png"),Rect2(10,71,620,199))
	var route:=Line2D.new()
	route.width=1.5
	route.default_color=Color("#f2cc94b0")
	for v: Vector2 in MAP_POS: route.add_point(v+Vector2(10,71))
	ui.add_child(route)
	var latest:=int((Profile.unlocked()-1)/8)
	for i in 8:
		var p:Vector2=MAP_POS[i]+Vector2(10,71)
		var b:=ui.button("%02d"%(i+1),p.x-14,p.y-9,29,19,realm_card.bind(i),i==latest,i>latest)
		b.tooltip_text=Campaign.REALMS[i]
	ui.button("Combat lab",505,282,112,22,combat_lab)
	ui.button("Night freight",269,284,124,22,begin_freight)
	ui.label("NEXT SIGNAL",20,268,125,16,9,UI.ACCENT)
	ui.label(Campaign.REALMS[latest],20,285,312,26,19)
	ui.label("Research points   %d"%Profile.points,395,264,220,20,13,UI.AMBER)
	ui.button("Open realm",20,319,119,26,realm_card.bind(latest),true)
	ui.button("Subjects",147,319,91,26,func(): subjects(false))
	ui.button("Research",247,319,94,26,research)
	ui.button("Archive",350,319,90,26,func(): archive(0))
	ui.button("Records",449,319,85,26,records)
	ui.button("Menu",543,319,75,26,title)
	ui.focus_first()

func realm_card(index: int) -> void:
	selected_realm=index
	page("realm",index)
	ui.header("REALM %02d   /   CAMPAIGN ACCESS"%(index+1),Campaign.REALMS[index])
	ui.label(Campaign.SIGNAL[index],22,75,597,40,15,Campaign.color(index),true)
	for j in 8:
		var id:=index*8+j+1
		var d:=Campaign.level(id)
		var x:=23 if j<4 else 326
		var y:=124+(j if j<4 else j-4)*44
		var b:=ui.button("%02d    %s"%[id,d.title],x,y,288,31,level_brief.bind(id),id==Profile.unlocked(),id>Profile.unlocked())
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		var status:="Complete" if Profile.completed.has(str(id)) else ("Available" if id<=Profile.unlocked() else "Locked")
		ui.label(status,x+5,y+29,270,14,9,UI.DIM)
	ui.label("GUARDIAN     "+Campaign.GUARDIANS[index],325,307,290,32,12,UI.AMBER)
	ui.button("Back to map",22,317,130,26,world_map)
	ui.focus_first()

func level_brief(id: int) -> void:
	selected_level=id
	page("brief",int((id-1)/8))
	var d:=Campaign.level(id)
	ui.header("EXPERIMENT %02d     /     %s"%[id,Campaign.REALMS[d.realm].to_upper()],d.title)
	ui.label(d.brief,23,92,590,65,27,UI.PAPER,true)
	var relay:=LawRelay.new()
	relay.kind="invert" if d.puzzle=="triad" else d.puzzle
	ui.label(relay.hint(),25,174,590,42,16,UI.ACCENT,true)
	relay.free()
	ui.label(GuardianLore.BEFORE[d.realm] if id%8==0 else "Recover the amber memory fragment on the high route. Calibrate each marked relay, then enter extraction.",25,226,548,53,14,UI.DIM,true)
	var seed_box:=LineEdit.new()
	seed_box.placeholder_text="Optional room seed"
	seed_box.position=Vector2(354,308)
	seed_box.size=Vector2(200,30)
	seed_box.max_length=10
	ui.add_child(seed_box)
	seed_box.text_changed.connect(func(value):
		replay_seed=clampi(value.to_int(),0,2147483647) if value.is_valid_int() else -1)
	replay_seed=-1
	ui.button("Enter chamber",23,309,160,31,transit.bind(id,false),true)
	ui.button("Back",197,309,82,31,realm_card.bind(d.realm))
	ui.focus_first()

func transit(id: int,resume: bool) -> void:
	selected_level=id
	option_action="resume" if resume else ""
	page("transit",int((id-1)/8))
	ui.label("DIMENSIONAL TRANSIT",28,112,540,26,13,UI.ACCENT)
	ui.label(Campaign.level(id).title,25,140,600,63,41)
	ui.box(28,217,582,2,UI.ACCENT)
	splash_time=.65

func enter_level(id: int,resume: bool=false,training: bool=false) -> void:
	dispose_world()
	backdrop.visible=false
	world=Chamber.new()
	world.sandbox=training
	world.support_index=(1 if Profile.subject==0 else 0) if training and support_index<0 else support_index
	world.process_mode=Node.PROCESS_MODE_PAUSABLE
	world.setup(id,Profile.checkpoint if resume and Profile.checkpoint.get("id",0)==id else {})
	var forecast: int
	var seeded:=replay_seed>=0 and not resume
	if seeded:
		world.seed_value=replay_seed
		world.random.seed=replay_seed
	replay_seed=-1
	if training: forecast=0
	elif seeded: forecast=world.seed_value%4
	elif not world.resume_state.is_empty():
		forecast=clampi(int(world.resume_state.get("forecast",0)),0,3)
	else:
		forecast=Profile.next_forecast("chamber_%d"%id)
		world.seed_value=(world.seed_value & ~3) | forecast
		world.random.seed=world.seed_value
	ShiftWeather.install(world,forecast)
	world.message.connect(notify_player)
	world.intercom.connect(transmission)
	if training: world.extracted.connect(func(_id,_seconds,_hits): world_map())
	else: world.extracted.connect(finish_level)
	world.compiler_requested.connect(compiler)
	world.died.connect(func(): notify_player("Signal lost   /   restoring checkpoint"))
	add_child(world)
	show_hud()
	if training: notify_player("Training   /   %s special   %s cycle   %s assist   Down + assist for Overdrive"%[Profile.key("special"),Profile.key("cycle_special"),Profile.key("assist_call")])
	elif id==5: notify_player("Hyper Beam   /   Hold %s until charged and release toward a sentry."%Profile.key("special"))
	elif id==1: notify_player("EULER   /   %s and %s move. %s jumps. Reach the power relay."%[Profile.key("left"),Profile.key("right"),Profile.key("jump")])

func show_hud() -> void:
	get_tree().paused=false
	page("play")
	ui.box(8,7,144,37,Color("#102029ec"))
	hud_status=ui.label("",14,9,132,14,10,UI.PAPER)
	hud_hp=ui.bar(15,27,126,Color("#a2edc3"))
	hud_en=ui.bar(15,35,126,Color("#a0c4fa"))
	ui.box(159,7,341,37,Color("#102029e8"))
	hud_law=ui.label("",166,8,330,14,9,UI.AMBER)
	hud_objective=ui.label("",166,23,330,18,10,UI.PAPER)
	ui.box(8,47,195,17,Color("#102029df"))
	hud_monitor=ui.label("",13,48,188,15,9,UI.ACCENT)
	ui.button("Compiler",508,9,78,27,compiler)
	ui.button("Ⅱ",594,9,36,27,pause_menu)
	ui.box(10,321,620,29,Color("#0d1b24dd"))
	hud_tip=ui.label("",18,324,604,22,11,UI.ACCENT)
	hud_tip.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	hud_note_time=0
	var minimap:=FieldDisplay.new()
	minimap.room=world
	minimap.position=Vector2(510,41)
	minimap.size=Vector2(119,17)
	minimap.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(minimap)
	map_marker=ui.box(16,350,4,2,UI.AMBER)
	if not world.hud_changed.is_connected(update_hud): world.hud_changed.connect(update_hud)
	update_hud()

func update_hud() -> void:
	if mode!="play" or not is_instance_valid(world): return
	hud_hp.size.x=126.*maxi(0,world.player.health)/world.player.max_health
	hud_en.size.x=1.26*world.player.energy
	hud_status.text="SUBJECT %s      %d / %d"%[["07","12","19","23","00","31","44"][Profile.subject],maxi(0,world.player.health),world.player.max_health]
	var gravity:=world.player.gravity
	var direction: String="UP" if gravity.y<-.5 else ("DOWN" if gravity.y>.5 else ("LEFT" if gravity.x<0 else "RIGHT"))
	hud_law.text="%02d  %s     /     GRAVITY %s"%[world.level_id,Campaign.level(world.level_id).title.to_upper(),direction]
	if world.trial=="timer": hud_law.text+="    %ds"%ceili(world.seconds_left)
	hud_monitor.text="STABILITY %d%%"%roundi(world.stability)
	if world.style_hits>0:
		hud_monitor.text+="   %s ×%d   %s"%[world.RANKS[world.style_rank()],world.style_hits,world.style_name]
	elif world.anomaly!="": hud_monitor.text+="   "+world.anomaly
	elif world.field.property_buffer!="": hud_monitor.text+="   Holding "+world.field.property_buffer
	hud_objective.text=world.objective()
	map_marker.position.x=16+606*clampf(world.player.position.x/world.length,0,1)
	if hud_note_time<=0:
		var nearby:=world.field_hint()
		if nearby!="":
			hud_tip.text=nearby
			return
		if world.level_id==1:
			hud_tip.text=training_hint()
			return
		hud_tip.text="%s Jump     %s Strike     %s Dash     %s Parry     %s Interact     %s Compiler"%[Profile.key("jump"),Profile.key("attack"),Profile.key("dash"),Profile.key("parry"),Profile.key("use"),Profile.key("compiler")]

func training_hint() -> String:
	var done:=world.player.tutorial_moves
	if not done.has("double"): return "EULER   Jump with %s. Release and tap it again in the air to fire the lift ring."%Profile.key("jump")
	if not done.has("dash"): return "EULER   Aim with movement and tap %s to dash through the air."%Profile.key("dash")
	if not done.has("flip"): return "EULER   Press %s mid-flight to reverse gravity. Press again to return."%Profile.key("gravity")
	if not done.has("throw"): return "EULER   Pass loose metal to capture it. Tap %s to launch both orbiting shards."%Profile.key("throw")
	if not done.has("slam"): return "EULER   In mid-air, hold %s and strike with %s to land a shockwave."%[Profile.key("down"),Profile.key("attack")]
	if not done.has("strike") and world.nearby_hostile(): return "EULER   Close on the sentry and strike with %s. Hold %s for a heavier hit."%[Profile.key("attack"),Profile.key("down")]
	return "Hold %s near an amber hook to swing. Release to carry your speed.   %s   Use relay"%[Profile.key("grapple"),Profile.key("use")]

func notify_player(text: String) -> void:
	if mode=="play" and is_instance_valid(hud_tip):
		hud_note_time=4.0
		hud_tip.text=text

func dispose_world() -> void:
	get_tree().paused=false
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
		world=null

func pause_menu() -> void:
	if not is_instance_valid(world): return
	get_tree().paused=true
	page("pause")
	ui.header("SIGNAL SUSPENDED",Campaign.level(world.level_id).title)
	ui.button("Resume",32,91,221,30,show_hud,true)
	ui.button("Restart from checkpoint",32,132,221,30,retry)
	ui.button("Settings and controls",32,173,221,30,func(): open_settings("pause"))
	ui.button("Return to map",32,214,221,30,func(): confirm("map"))
	ui.button("Quit to title",32,255,221,30,func(): confirm("title"))
	ui.label(world.objective(),293,113,307,110,21,UI.ACCENT,true)
	ui.focus_first()

func retry() -> void:
	enter_level(world.level_id,not world.sandbox,world.sandbox)

func compiler() -> void:
	if not is_instance_valid(world) or mode!="play": return
	get_tree().paused=true
	page("compiler")
	ui.header("SUBJECT INTERFACE   /   LOCAL PHYSICS","Reality Compiler")
	var target:=world.nearest_relay()
	var status:="Extraction available" if target==null else "%s  ·  %d px  ·  Mass %.1f"%[LawRelay.NAMES.get(target.kind,"Relay"),int(target.position.distance_to(world.player.position)),target.mass]
	ui.label(status,21,65,600,18,11,UI.AMBER)
	ui.label("Theft: extract near a plate, cast again to infuse metal or suit. Restore: 25 energy.",21,81,600,17,10,UI.DIM)
	for i in LAWS.size():
		var law: String=LAWS[i]
		var x:=20+(i%3)*202
		var y:=99+int(i/3)*31
		ui.button(law,x,y,193,25,apply_law.bind(law),false,not world.available(law))
	ui.button("Close compiler",20,311,152,28,show_hud)
	ui.focus_first()

func apply_law(law: String) -> void:
	show_hud()
	world.cast(law)

func finish_level(id: int,seconds: float,hits: int) -> void:
	var first:=not Profile.completed.has(str(id))
	var score:=Profile.finish(id,seconds,hits)
	result={"seed":world.seed_value,"style":world.best_rank,"id":id,"seconds":seconds,"hits":hits,"score":score,"points":3 if first else 0}
	if id==64: ending_choice()
	else: results()

func results() -> void:
	dispose_world()
	var d:=Campaign.level(result.id)
	page("results",d.realm)
	ui.header("EXTRACTION CONFIRMED   /   CHAMBER %02d"%result.id,d.title)
	var feed:=story_strip(result.id)
	ui.label(feed.caption(),25,187,585,55,15,UI.PAPER,true)
	ui.label("TIME     %02d:%02d       HITS     %d       SCORE     %d       RESEARCH     +%d"%[int(result.seconds)/60,int(result.seconds)%60,result.hits,result.score,result.points],26,249,590,29,12,UI.AMBER)
	if result.id in [8,24,64]: ui.label("New subject available in the vault.",26,278,570,22,13,UI.ACCENT)
	ui.button("Return to map",24,307,146,30,world_map,true)
	if result.id<64: ui.button("Next chamber",185,307,143,30,level_brief.bind(result.id+1))
	ui.label("SEED %d    BEST STYLE %s"%[result.seed,Chamber.RANKS[result.style]],332,279,285,22,11,UI.DIM)
	ui.button("Replay seed",345,307,110,30,func(): replay_seed=result.seed; transit(result.id,false))
	ui.focus_first()

func ending_choice() -> void:
	dispose_world()
	page("ending",7)
	ui.header("COMPILER   /   FINAL WRITE","Set the law")
	ui.label("The Architect releases the last switch. EULER waits for your instruction.",26,93,575,68,21,UI.ACCENT,true)
	for i in 3:
		ui.button(Campaign.ENDINGS[i],26+i*200,198,184,33,choose_ending.bind(i),i==0)
		ui.label(["Reconnect the eight realms.","Free the subjects and shut down the Compiler.","Take the Architect's place."][i],26+i*200,241,184,73,13,UI.DIM,true)
	ui.focus_first()

func choose_ending(i: int) -> void:
	if not Profile.endings.has(i): Profile.endings.append(i)
	Profile.save()
	page("epilogue",7)
	ui.header("ARCHIVED ENDING   /   %d OF 3"%Profile.endings.size(),Campaign.ENDINGS[i])
	story_strip(64,i)
	ui.label(Campaign.EPILOGUES[i],25,191,574,95,19,UI.PAPER,true)
	ui.button("Extraction report",25,298,177,32,results,true)
	ui.focus_first()

func subjects(intro: bool=false) -> void:
	selected_subject=Profile.subject
	previous="intro" if intro else "map"
	subject_card()

func subject_card() -> void:
	page("subjects",0)
	ui.header("PERSONNEL RECORDS","Subject vault")
	for i in Campaign.SUBJECTS.size():
		ui.button(Campaign.SUBJECTS[i],22,74+i*33,147,27,preview_subject.bind(i),i==selected_subject)
	var allowed:=Profile.can_select(selected_subject)
	art_preview=ActorArt.new()
	ui.add_child(art_preview)
	art_preview.equip(Campaign.ACTORS[selected_subject])
	art_preview.position=Vector2(272,230)
	art_preview.scale=Vector2(3,3)
	if not allowed: art_preview.modulate=Color("#586a71")
	ui.label(Campaign.SUBJECTS[selected_subject],367,97,260,42,24)
	ui.label(Campaign.BIOS[selected_subject],367,152,250,88,14,UI.DIM,true)
	var req: String=CrewStory.TITLES[selected_subject]
	if not CrewStory.LEGACY[selected_subject].is_empty(): req += " or " + CrewStory.LEGACY[selected_subject]
	ui.label("Available" if allowed else req,368,225,260,44,12,UI.AMBER,true)
	ui.button("Crew stories",180,315,140,26,open_crew.bind("subjects"))
	ui.button("Preview strike",203,260,135,25,func(): art_preview.play("attack"); art_preview.frame=0)
	ui.button("Select subject",369,273,162,30,select_subject,true,not allowed)
	ui.button("Back",22,317,93,26,introduction if previous=="intro" else world_map)
	ui.focus_first()

func preview_subject(i: int) -> void:
	selected_subject=i
	subject_card()

func select_subject() -> void:
	if Profile.can_select(selected_subject):
		Profile.subject=selected_subject
		Profile.save()
		world_map()

func research() -> void:
	page("research",1)
	ui.header("RESEARCH LABORATORY   /   %d POINTS"%Profile.points,"Compiler upgrades")
	var i:=0
	for key: String in BRANCHES:
		var x:=23+(i%2)*300
		var y:=66+int(i/2)*80
		ui.label(BRANCHES[key][0],x,y,275,28,18,UI.PAPER)
		ui.label(BRANCHES[key][1],x,y+28,280,19,12,UI.DIM)
		ui.button("Installed" if Profile.upgrades.has(key) else "Research   ·   3 RP",x,y+51,186,25,buy.bind(key),false,Profile.points<3 or Profile.upgrades.has(key))
		i+=1

	ui.button("Back to map",23,315,135,28,world_map)
	ui.focus_first()

func buy(key: String) -> void:
	if not Profile.upgrades.has(key) and Profile.points>=3:
		Profile.points-=3
		Profile.upgrades[key]=true
		Profile.save()
	research()

func archive(index: int) -> void:
	step=index
	page("archive",index)
	ui.header("MEMORY ARCHIVE   /   %d OF 64 RECOVERED"%Profile.logs.size(),Campaign.REALMS[index])
	for i in 8:
		var id:=index*8+i+1
		ui.label("%02d"%id,22,68+i*29,32,24,13,UI.AMBER)
		ui.label(Campaign.level(id).log if Profile.logs.has(str(id)) else "Unrecovered signal",65,68+i*29,546,28,11,UI.PAPER if Profile.logs.has(str(id)) else UI.DIM,true)
	ui.button("Previous realm",23,312,139,28,archive.bind(maxi(0,index-1)),false,index==0)
	ui.button("Next realm",173,312,130,28,archive.bind(mini(7,index+1)),false,index==7)
	ui.button("Back to map",472,312,142,28,world_map)
	ui.focus_first()

func records() -> void:
	page("records",2)
	ui.header("LOCAL LEADERBOARD","Chamber records")
	var ids:=Profile.completed.keys()
	ids.sort_custom(func(a,b): return int(Profile.completed[a])>int(Profile.completed[b]) if Profile.completed[a]!=Profile.completed[b] else int(a)<int(b))
	if ids.is_empty(): ui.label("Complete a chamber to record its first score.",26,106,570,49,18,UI.DIM)
	for i in mini(8,ids.size()):
		var id:int=int(ids[i])
		ui.label("%02d     %s"%[id,Campaign.level(id).title],26,75+i*27,433,25,14)
		ui.label(str(Profile.completed[ids[i]]),509,75+i*27,100,25,14,UI.AMBER)
	ui.button("Back to map",24,314,130,28,world_map)
	ui.focus_first()

func open_settings(origin: String) -> void:
	settings_return=origin
	settings_tab=0
	settings()

func settings() -> void:
	page("settings")
	ui.header("SYSTEM PREFERENCES","Settings")
	ui.button("Audio & display",21,71,144,25,change_tab.bind(0),settings_tab==0)
	ui.button("Controls",177,71,102,25,change_tab.bind(1),settings_tab==1)
	if settings_tab==0:
		for i in 4:
			var key: String=["master","music","sfx","announcer"][i]
			var y:=112+39*i
			ui.label(key.capitalize(),23,y,114,26,14)
			var slider:=HSlider.new()
			slider.position=Vector2(103,y+4)
			slider.size=Vector2(193,18)
			slider.max_value=1
			slider.step=.05
			slider.value=Profile.settings[key]
			slider.value_changed.connect(func(v): Profile.settings[key]=v; Profile.apply_settings(); Profile.save())
			ui.add_child(slider)
		for i in 6:
			var key: String=["motion","fullscreen","vsync","assist","full_fx","replay"][i]
			var title_text: String=["Camera motion","Fullscreen","VSync","Assist mode","Full combat effects","Finisher replay"][i]
			ui.button("%s    %s"%[title_text,"On" if Profile.settings[key] else "Off"],333,100+i*29,220,26,toggle.bind(key))
		ui.label("Assist extends hit recovery. Set an audio slider to zero to mute.",23,272,590,29,12,UI.DIM)
	else:
		var i:=0
		for action: String in Profile.KEYS:
			var column:=i%3
			var row:=int(i/3)
			ui.button("%s   ·   %s"%[action.capitalize(),OS.get_keycode_string(int(Profile.bindings[action]) as Key)],21+column*202,102+row*27,193,24,rebind.bind(action))
			i+=1
	ui.button("Back",21,313,95,27,settings_back)
	ui.button("Restore defaults",464,313,154,27,defaults)
	ui.focus_first()

func change_tab(value: int) -> void:
	settings_tab=value
	settings()

func toggle(key: String) -> void:
	Profile.settings[key]=not Profile.settings[key]
	Profile.apply_settings()
	Profile.save()
	settings()

func defaults() -> void:
	if settings_tab==0: Profile.settings=Profile.DEFAULTS.duplicate()
	else:
		Profile.bindings=Profile.KEYS.duplicate()
		Profile.install_input()
	Profile.apply_settings()
	Profile.save()
	settings()

func rebind(action: String) -> void:
	page("rebind")
	rebinding=action
	ui.header("INPUT MAPPING",action.capitalize())
	ui.label("Press a key. Escape cancels.",26,153,564,50,22,UI.ACCENT)
	ui.button("Cancel",26,280,112,28,settings)
	ui.focus_first()

func settings_back() -> void:
	if settings_return=="pause": pause_menu()
	else: title()

func credits(origin: String) -> void:
	credits_return=origin
	page("credits")
	ui.header("PRODUCTION ARCHIVE","Credits")
	var lines:=["World map    /    CraftPix · Free Game Assets","Vault    /    Raou     ·     Industrial and mine tiles    /    Atomic Realm","Lab, droids and mecha    /    Foozle and commissioned artists","Subjects    /    LuizMelo, Clembod, Foozle     ·     Machine art    /    Vivinat","Foundry    /    dotplays     ·     Null geometry    /    Omniclause","Parallax environments    /    Ansimuz     ·     Hit effects    /    Mira Forge","Music    /    Potriel, Foozle and Ansimuz     ·     Oxanium    /    The Oxanium Project Authors"]
	for i in lines.size(): ui.label(lines[i],23,80+i*27,600,25,12,UI.PAPER)
	ui.button("Asset licenses",22,310,145,28,licenses_page)
	ui.button("Back",181,310,85,28,title)
	ui.focus_first()

func licenses_page() -> void:
	page("licenses")
	ui.header("ART AND AUDIO","Source licenses")
	var viewer:=RichTextLabel.new()
	viewer.position=Vector2(24,75)
	viewer.size=Vector2(590,211)
	viewer.add_theme_font_override("normal_font",UI.FONT)
	viewer.add_theme_font_size_override("normal_font_size",12)
	viewer.text=FileAccess.get_file_as_string("res://assets/licenses/credits.txt")
	ui.add_child(viewer)
	ui.button("Back",23,315,92,28,func(): credits("title"))
	ui.focus_first()

func confirm(action: String) -> void:
	option_action=action
	page("confirm")
	ui.header("EXPERIMENT CONTROL",{"new":"Start a new campaign?","quit":"Close AXIOM?","map":"Return to the map?","title":"Return to title?"}[action])
	ui.label("This replaces the current campaign and its research." if action=="new" else ("Continue from your last synchronized checkpoint." if is_instance_valid(world) else "Campaign progress has been saved."),24,126,569,83,18,UI.DIM,true)
	ui.button("Cancel",25,257,137,32,cancel_confirm,true)
	ui.button("Confirm",175,257,137,32,accept_confirm)
	ui.focus_first()

func cancel_confirm() -> void:
	if is_instance_valid(world): pause_menu()
	else: title()

func accept_confirm() -> void:
	match option_action:
		"new":
			Profile.new_run()
			introduction()
		"quit":
			await Sound.finish_audio()
			get_tree().quit()
		"map": world_map()
		"title": title()

func _input(event: InputEvent) -> void:
	if mode=="rebind" and event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if event.physical_keycode!=KEY_ESCAPE:
			var old:int=Profile.bindings[rebinding]
			for action: String in Profile.bindings:
				if Profile.bindings[action]==event.physical_keycode: Profile.bindings[action]=old
			Profile.bindings[rebinding]=event.physical_keycode
			Profile.install_input()
			Profile.save()
		settings()
		return
	if mode=="splash" and event.is_pressed():
		get_viewport().set_input_as_handled()
		title()
		return
	if event.is_action_pressed("pause") or (mode!="play" and event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		match mode:
			"play": pause_menu()
			"pause","compiler","transmission": show_hud()
			"title": confirm("quit")
			"crew": crew_log.back()
			"sparring","sparring_report","support": combat_lab()
			"combat_lab": world_map()
			"operations": title()
			"duel","pursuit","freight","op_result": operations()
			"confirm": cancel_confirm()
			"settings": settings_back()
			"credits","map","intro": title()
			"licenses": credits("title")
			"subjects","research","archive","realm","records","results": world_map()
			"brief": realm_card(int((selected_level-1)/8))
	elif mode=="compiler" and event.is_action_pressed("compiler"):
		get_viewport().set_input_as_handled()
		show_hud()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode=="play" and is_instance_valid(world): pause_menu()

func transmission(cue: String) -> void:
	get_tree().paused=true
	var line = await DialogueManager.get_next_dialogue_line(preload("res://story/intercom.dialogue"),cue)
	if line==null:
		show_hud()
		return
	page("transmission")
	ui.header("CHECKPOINT INTERCOM",line.character)
	ui.label(line.text,27,88,570,100,20,UI.PAPER,true)
	if line.responses.is_empty():
		ui.button("Close channel",26,282,170,30,show_hud,true)
	else:
		var i:=0
		for answer in line.responses:
			ui.button(answer.text,26,215+i*42,580,30,transmission.bind(answer.next_id),i==0)
			i+=1
	ui.focus_first()

func request_close() -> void:
	if is_instance_valid(world): get_tree().paused=true
	confirm("quit")

func operations() -> void:
	page("operations",3)
	Sound.track("explore")
	ui.header("FIELD OPERATIONS   /   %d OF 10 CLEARED"%Profile.cleared_operations.size(),"Field operations")
	ui.label("Choose a duel or a field assignment. Each first victory earns 2 research points.",21,72,600,25,12,UI.DIM)
	for i in 8:
		var x:=20+(i%2)*303
		var y:=110+int(i/2)*39
		ui.button(Campaign.GUARDIANS[i],x,y,290,28,duel_brief.bind(i))
	ui.button("Canopy pursuit",20,292,174,30,begin_pursuit,true)
	ui.button("Night freight",199,292,129,30,begin_freight)
	ui.button("Crew stories",337,292,128,30,open_crew.bind("operations"))
	ui.button("Back to title",477,294,136,28,title)
	ui.focus_first()

func duel_brief(index: int) -> void:
	page("op_result",index)
	ui.header("GUARDIAN DOSSIER",Campaign.GUARDIANS[index])
	ui.label(GuardianLore.BEFORE[index],26,77,582,52,15,UI.DIM,true)
	ui.label(GuardianLore.CHALLENGE[index],26,130,582,48,16,UI.AMBER,true)
	ui.label(GuardianLore.ANSWER[index],26,182,582,57,16,UI.PAPER,true)
	var tactic: String = ["Break the orange windup with a heavy strike or time your parry.", "Leading fire predicts your movement. Change direction after the shot.", "Echo blasts mark your old position. Leave the ring before it contracts."][Sentinel.attack_tier(index)]
	ui.label(tactic,26,243,570,41,12,UI.ACCENT,true)
	ui.button("Enter duel",26,297,147,30,begin_duel.bind(index),true)
	ui.button("Pilot Warden shell",185,297,198,30,begin_duel.bind(index,true))
	ui.button("Back",398,297,96,30,operations)
	ui.focus_first()

func combat_lab() -> void:
	page("combat_lab",1)
	ui.header("FIELD SIMULATION","Combat laboratory")
	ui.label("Hold %s to charge Hyper Beam. Release into the guardian’s red sightline to clash. Time one parry at the gold marker."%Profile.key("special"),24,84,582,62,16,UI.PAPER,true)
	ui.label("Cycle specials with %s. Hold Down while cycling to select an ultimate. Use %s for an assist, Up + assist to tag, or Down + assist for Overdrive."%[Profile.key("cycle_special"),Profile.key("assist_call")],24,156,582,55,14,UI.DIM,true)
	ui.label("Same target within 4s · Slash → Heavy for Crosscut · Air Slash → Ground Slam for Meteor Driver · Dimensional Slash → Chain Lightning for Arc Relay.",24,218,580,44,13,UI.ACCENT,true)
	ui.button("Start simulation",24,285,152,30,func(): enter_level(32,false,true),true)
	ui.button("Choose support",186,285,146,30,support_menu)
	ui.button("Duo sparring",344,285,132,30,duo_sparring)
	ui.button("Back to map",487,285,126,30,world_map)
	ui.focus_first()

func duo_sparring() -> void:
	page("sparring",1)
	ui.clear()
	var duel:=GuardianDuel.new()
	duel.duo=true
	duel.realm=1
	duel.support_index=support_index if support_index>=0 and support_index!=Profile.subject else (1 if Profile.subject==0 else 0)
	ui.add_child(duel)
	duel.completed.connect(func(won:bool):
		page("sparring_report",1)
		ui.header("DUO SPARRING","Team victory" if won else "Team defeated")
		ui.button("Fight again",24,280,146,30,duo_sparring,true)
		ui.button("Combat lab",184,280,146,30,combat_lab)
		ui.focus_first(),CONNECT_DEFERRED)

func support_menu() -> void:
	page("support",1)
	ui.header("CREW ROSTER","Supporting fighter")
	for i in Campaign.ACTORS.size():
		ui.button(Campaign.SUBJECTS[i],24+(i%2)*297,84+int(i/2)*42,280,32,func(): support_index=i; combat_lab(),i==support_index,not Profile.can_select(i) or i==Profile.subject)
	ui.button("Back",24,289,100,28,combat_lab)
	ui.focus_first()

func begin_duel(index: int,pilot: bool=false) -> void:
	page("duel",index)
	ui.clear()
	var duel:=GuardianDuel.new()
	duel.support_index=support_index
	duel.realm=index
	duel.pilot_guardian=pilot
	ShiftWeather.install(duel,Profile.next_forecast("duel_%d"%index))
	ui.add_child(duel)
	duel.completed.connect(operation_result.bind(index),CONNECT_DEFERRED)

func begin_pursuit() -> void:
	page("pursuit",3)
	ui.clear()
	var hunt:=GrovePursuit.new()
	ShiftWeather.install(hunt,Profile.next_forecast("canopy"))
	ui.add_child(hunt)
	hunt.completed.connect(operation_result.bind(-1),CONNECT_DEFERRED)

func begin_freight() -> void:
	page("freight",1)
	ui.clear()
	var yard:=FreightYard.new()
	ShiftWeather.install(yard,Profile.next_forecast("freight"))
	ui.add_child(yard)
	yard.completed.connect(operation_result.bind(-2),CONNECT_DEFERRED)

func operation_result(won: bool,index: int) -> void:
	if mode not in ["duel","pursuit","freight"]: return
	page("op_result",maxi(index,0))
	Sound.track("explore")
	ui.header("FIELD REPORT","Signal recovered" if won else "Signal lost")
	var report: String="The relay chain is live. The rescue team can cross the canopy." if index<0 else GuardianLore.AFTER[index]
	if index == -2:
		report = "The lift clears the flood line. Your engineer brings the night grid back online."
	ui.label(report if won else "Your signal faded. Restart the encounter to try another approach.",26,101,566,114,20,UI.PAPER,true)
	if won:
		var earned:=Profile.award_operation(index)
		ui.label("+2 research points" if earned else "Previously cleared",26,238,560,24,13,UI.ACCENT)
	var replay := begin_duel.bind(index)
	if index == -1: replay = begin_pursuit
	if index == -2: replay = begin_freight
	ui.button("Replay",26,292,132,32,replay,true)
	ui.button("Operations",173,292,132,32,operations)
	ui.focus_first()

func open_crew(origin: String) -> void:
	page("crew",3)
	ui.clear()
	crew_log = CrewLog.new()
	ui.add_child(crew_log)
	crew_log.closed.connect(subject_card if origin=="subjects" else operations)
