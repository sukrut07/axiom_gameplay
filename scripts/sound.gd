extends Node
var announcer:=AudioStreamPlayer.new()
var pending_call:=""
var call_priority:=0
var music := AudioStreamPlayer.new()
var voices: Array[AudioStreamPlayer] = []
var current := ""
var next_voice := 0
var clips := {}

func _enter_tree() -> void:
	for filename in ResourceLoader.list_directory("res://assets/audio/"):
		if filename.ends_with(".wav"):
			clips[filename.get_basename()]=load("res://assets/audio/"+filename)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for name_bus in ["Music","SFX","Announcer"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count-1,name_bus)
	add_child(announcer)
	announcer.bus="Announcer"
	announcer.finished.connect(func():
		call_priority=0
		if pending_call!="":
			var next:=pending_call
			pending_call=""
			callout(next))
	add_child(music)
	music.bus = "Music"
	music.volume_db = -17
	for i in 8:
		var voice := AudioStreamPlayer.new()
		voice.bus = "SFX"
		add_child(voice)
		voices.append(voice)
	Profile.apply_settings()

func track(id: String) -> void:
	if current == id or DisplayServer.get_name()=="headless": return
	current = id
	var stream := load("res://assets/audio/%s.mp3" % id) as AudioStreamMP3
	if stream:
		stream.loop = true
		music.stream = stream
		music.play()

func cue(id: String, pitch := 1.0) -> void:
	if DisplayServer.get_name()=="headless": return
	var voice := voices[next_voice]
	next_voice = (next_voice+1)%voices.size()
	voice.stream = clips[id]
	voice.pitch_scale = pitch * randf_range(.9,1.1)
	voice.play()

func callout(id: String) -> void:
	if DisplayServer.get_name()=="headless" or Profile.settings.announcer<=0: return
	var priority:=3 if id=="double" else (2 if id=="ko" else 1)
	if announcer.playing and priority<call_priority: return
	if announcer.playing and priority==call_priority:
		pending_call=id
		return
	pending_call=""
	call_priority=priority
	announcer.stream=load("res://assets/audio/announcer/%s.wav"%id)
	announcer.play()

func clear_calls() -> void:
	pending_call=""
	call_priority=0
	announcer.stop()

func silence() -> void:
	clear_calls()
	music.stop()
	music.stream=null
	for voice in voices:
		voice.stop()
		voice.stream=null
	current=""

func finish_audio() -> void:
	silence()
	if DisplayServer.get_name()=="headless": return
	var until:=Time.get_ticks_msec()+200
	while Time.get_ticks_msec()<until: await get_tree().process_frame
