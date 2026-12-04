extends Node
var music := AudioStreamPlayer.new()
var voices: Array[AudioStreamPlayer] = []
var current := ""
var next_voice := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for name_bus in ["Music","SFX"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count-1,name_bus)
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
	voice.stream = load("res://assets/audio/%s.wav"%id)
	voice.pitch_scale = pitch * randf_range(.9,1.1)
	voice.play()

func silence() -> void:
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
