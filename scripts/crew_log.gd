class_name CrewLog
extends ConsoleUI
signal closed
var chapter := 0
var screen := ""
var encounter: Node

func _ready() -> void:
	super()
	catalog()

func catalog() -> void:
	clear()
	box(0,0,640,360,Color("#101b29d8"))
	screen = "catalog"
	Sound.track("explore")
	header("EVACUATION MANIFEST   /   %d OF 7 ACCOUNTS" % Profile.crew_clears.size(),"Crew stories")
	for i in CrewStory.TITLES.size():
		var x := 21+(i%2)*302
		var y := 75+int(i/2)*49
		var suffix := "   ✓" if Profile.crew_clears.has(str(i)) else ""
		button("%02d   %s%s" % [i+1,CrewStory.TITLES[i],suffix],x,y,289,25,brief.bind(i))
		label(Campaign.SUBJECTS[i]+"   ·   "+CrewStory.GENRES[i],x+4,y+26,285,18,10,DIM)
	button("Field notes   %d / 2" % Profile.secrets.size(),22,280,166,26,field_notes)
	if Profile.crew_clears.size()==7:
		label("All passengers accounted for. The night ferry can go home.",211,279,400,35,13,ACCENT,true)
	button("Back",21,319,100,26,func(): closed.emit())
	focus_first()

func field_notes() -> void:
	clear()
	screen="notes"
	box(0,0,640,360,Color("#101b29df"))
	header("PERSONAL EFFECTS", "Field notes")
	var notes := [
		["newton","Service apple","Newton's note: the apple insists that the ceiling fell first.","A loose object was logged above the service bells."],
		["ariadne","Ariadne's spool","Someone wound the return journey around the handle.","A thread disappears between two shelves in the salt archive."]
	]
	for i in notes.size():
		var found := Profile.secrets.has(notes[i][0])
		label(notes[i][1] if found else "Unclaimed effect",24,85+i*86,590,28,18,AMBER)
		label(notes[i][2] if found else notes[i][3],24,118+i*86,586,45,15,PAPER,true)
	button("Crew stories",24,296,149,30,catalog)
	focus_first()

func brief(index: int, reply := false) -> void:
	chapter=index
	screen="brief"
	clear()
	box(0,0,640,360,Color("#101b29df"))
	var call: Array=CrewStory.CALLS[index]
	header("%s   /   RECORDED CALL" % CrewStory.GENRES[index].to_upper(),CrewStory.TITLES[index])
	var portrait := ActorArt.new()
	add_child(portrait)
	portrait.equip(Campaign.ACTORS[index])
	portrait.position=Vector2(106,229)
	portrait.scale=Vector2.ONE*2.8
	label(call[2 if reply else 0],206,98,410,32,20,AMBER)
	label(call[3 if reply else 1],206,140,398,118,18,PAPER,true)
	if reply:
		button("Enter account",209,279,180,31,start,true)
	else:
		button("Hear reply",209,279,180,31,brief.bind(index,true),true)
	button("Back",26,314,99,26,catalog)
	focus_first()

func start() -> void:
	clear()
	screen="play"
	box(0,0,640,360,Color("#101b2959"))
	match chapter:
		0: encounter=BellTrial.new()
		1,2,5:
			var table := CrewTable.new()
			table.subject_id=chapter
			encounter=table
		3: encounter=ArchiveMaze.new()
		4:
			var race:=GrovePursuit.new()
			race.deadline=24.0
			race.guest_actor=Campaign.ACTORS[chapter]
			encounter=race
		6:
			var arena:=GuardianDuel.new()
			arena.realm=6
			arena.guest_subject=chapter
			encounter=arena
	ShiftWeather.install(encounter,Profile.next_forecast("story_%d"%chapter),self)
	add_child(encounter)
	encounter.connect("completed",report.bind(encounter),CONNECT_DEFERRED)

func report(won: bool, source: Node) -> void:
	if screen!="play" or source!=encounter or not is_inside_tree(): return
	screen="report"
	clear()
	Sound.track("explore")
	box(0,0,640,360,Color("#101b29df"))
	header("RECOVERED ACCOUNT" if won else "INTERRUPTED ACCOUNT",CrewStory.TITLES[chapter])
	if won:
		var first:=not Profile.crew_clears.has(str(chapter))
		Profile.complete_story(chapter)
		label(CrewStory.RETURNS[chapter],25,101,582,109,21,PAPER,true)
		label("%s available in the Subject Vault%s" % [Campaign.SUBJECTS[chapter],"   ·   +2 research" if first else ""],26,224,585,30,14,ACCENT)
	else:
		label("The recording cuts out. Replay the account to bring its witness home.",25,108,580,91,20,PAPER,true)
	button("Crew stories",26,296,153,31,catalog,true)
	button("Replay",192,296,123,31,start)
	if won and chapter<6: button("Next witness",332,296,154,31,brief.bind(chapter+1))
	focus_first()

func back() -> void:
	if screen=="catalog": closed.emit()
	else: catalog()
