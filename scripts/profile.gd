extends Node

var save_path := "user://axiom-v1.cfg"
const DEFAULTS := {"master":0.4,"music":0.5,"announcer":0.45,"sfx":0.65,"full_fx":true,"replay":false,"motion":false,"fullscreen":false,"assist":false,"vsync":true}
const KEYS := {"left":KEY_A,"right":KEY_D,"up":KEY_W,"down":KEY_S,"special":KEY_Q,"cycle_special":KEY_V,"assist_call":KEY_C,"jump":KEY_SPACE,"dash":KEY_SHIFT,"attack":KEY_J,"use":KEY_E,"gravity":KEY_G,"magnet":KEY_K,"freeze":KEY_T,"rewind":KEY_R,"phase":KEY_F,"compiler":KEY_TAB,"throw":KEY_U,"grapple":KEY_H,"parry":KEY_L,"pause":KEY_ESCAPE}
const PADS := {"left":JOY_BUTTON_DPAD_LEFT,"right":JOY_BUTTON_DPAD_RIGHT,"up":JOY_BUTTON_DPAD_UP,"down":JOY_BUTTON_DPAD_DOWN,"jump":JOY_BUTTON_A,"dash":JOY_BUTTON_RIGHT_SHOULDER,"throw":JOY_BUTTON_LEFT_STICK,"attack":JOY_BUTTON_X,"use":JOY_BUTTON_Y,"gravity":JOY_BUTTON_LEFT_SHOULDER,"magnet":JOY_BUTTON_B,"compiler":JOY_BUTTON_BACK,"pause":JOY_BUTTON_START,"parry":JOY_BUTTON_RIGHT_STICK}
var completed: Dictionary = {}
var cleared_operations: Dictionary = {}
var crew_clears: Dictionary = {}
var visits: Dictionary = {}
var secrets: Dictionary = {}
var logs: Dictionary = {}
var upgrades: Dictionary = {}
var endings: Array = []
var checkpoint: Dictionary = {}
var settings := DEFAULTS.duplicate()
var bindings := KEYS.duplicate()
var points := 0
var subject := 0
var started := false
var gamepad := false

func _ready() -> void:
	if "--test-profile" in OS.get_cmdline_user_args(): save_path = "user://axiom-test.cfg"
	var cfg := ConfigFile.new()
	var result := cfg.load(save_path)
	if result != OK:
		result = cfg.load(save_path + ".bak")
	if result == OK:
		completed = _dict(cfg,"completed")
		cleared_operations = _dict(cfg,"cleared_operations")
		crew_clears = _dict(cfg,"crew_clears")
		visits = _dict(cfg,"visits")
		secrets = _dict(cfg,"secrets")
		logs = _dict(cfg,"logs")
		upgrades = _dict(cfg,"upgrades")
		checkpoint = _dict(cfg,"checkpoint")
		var saved_endings: Variant = cfg.get_value("run","endings",[])
		if saved_endings is Array: endings = saved_endings
		points = maxi(0,int(cfg.get_value("run","points",0)))
		subject = clampi(int(cfg.get_value("run","subject",0)),0,Campaign.ACTORS.size()-1)
		started = bool(cfg.get_value("run","started",false))
		settings.merge(_dict(cfg,"settings"),true)
		bindings.merge(_dict(cfg,"bindings"),true)
	install_input()
	apply_settings()

func _dict(cfg: ConfigFile, key: String) -> Dictionary:
	var value: Variant = cfg.get_value("run",key,{})
	return value if value is Dictionary else {}

func save() -> void:
	var cfg := ConfigFile.new()
	for key in ["completed","cleared_operations","crew_clears","visits","secrets","logs","upgrades","checkpoint","endings","points","subject","started","settings","bindings"]:
		cfg.set_value("run",key,get(key))
	if cfg.save(save_path+".tmp") != OK: return
	var dir := DirAccess.open("user://")
	if dir.file_exists(save_path):
		dir.copy(save_path,save_path+".bak")
	dir.rename(save_path+".tmp",save_path)

func new_run() -> void:
	completed.clear()
	cleared_operations.clear()
	crew_clears.clear()
	visits.clear()
	secrets.clear()
	logs.clear()
	upgrades.clear()
	endings.clear()
	checkpoint.clear()
	points = 0
	subject = 0
	started = true
	save()

func unlocked() -> int:
	for id in range(1,65):
		if not completed.has(str(id)): return id
	return 64

func can_select(i: int) -> bool:
	if crew_clears.has(str(i)): return true
	return [true,completed.has("8"),completed.has("24"),logs.size() >= 12,completed.has("64"),false,false][i]

func next_forecast(location: String) -> int:
	var count := maxi(0,int(visits.get(location,0)))
	visits[location]=count+1
	save()
	return count % ShiftWeather.NAMES.size()

func complete_story(i: int) -> void:
	if crew_clears.has(str(i)): return
	crew_clears[str(i)] = true
	points += 2
	save()

func discover(key_name: String) -> void:
	if not secrets.has(key_name):
		secrets[key_name] = true
		save()

func finish(id: int, seconds: float, hits: int) -> int:
	var key := str(id)
	var score := maxi(100, 2000 - int(seconds)*3 - hits*65)
	if not completed.has(key): points += 3
	completed[key] = maxi(score,int(completed.get(key,0)))
	checkpoint.clear()
	save()
	return score

func record_log(id: int) -> void:
	if not logs.has(str(id)):
		logs[str(id)] = true
		points += 1
		save()

func install_input() -> void:
	for action: String in KEYS:
		if not InputMap.has_action(action): InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var ev := InputEventKey.new()
		ev.physical_keycode = int(bindings[action]) as Key
		InputMap.action_add_event(action,ev)
		if PADS.has(action):
			var btn := InputEventJoypadButton.new()
			btn.button_index = PADS[action]
			InputMap.action_add_event(action,btn)
	var trigger:=InputEventJoypadMotion.new()
	trigger.axis=JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value=1
	InputMap.action_add_event("grapple",trigger)
	var special_trigger:=trigger.duplicate() as InputEventJoypadMotion
	special_trigger.axis=JOY_AXIS_TRIGGER_LEFT
	InputMap.action_add_event("special",special_trigger)
	for i in range(4):
		var motion := InputEventJoypadMotion.new()
		motion.axis = JOY_AXIS_LEFT_X if i < 2 else JOY_AXIS_LEFT_Y
		motion.axis_value = -1 if i % 2 == 0 else 1
		InputMap.action_add_event(["left","right","up","down"][i],motion)

func key(action: String) -> String:
	if gamepad:
		return {"left":"←","right":"→","up":"↑","down":"↓","jump":"A","dash":"RB","special":"LT","cycle_special":"LT+RB","assist_call":"LT+X","grapple":"RT","throw":"L3","attack":"X","use":"Y","gravity":"LB","magnet":"B","compiler":"View","parry":"R3","pause":"Start"}.get(action,"Compiler")
	return OS.get_keycode_string(int(bindings[action]) as Key)

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value)>0.35): gamepad = true
	elif event is InputEventKey or event is InputEventMouseButton: gamepad = false

func apply_settings() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED)
	for bus in ["Master","Music","SFX","Announcer"]:
		var idx := AudioServer.get_bus_index(bus)
		if idx != -1:
			var volume := float(settings[bus.to_lower()])
			AudioServer.set_bus_volume_db(idx,linear_to_db(maxf(0.001,volume)))
			AudioServer.set_bus_mute(idx,volume <= 0.001)

func award_operation(id: int) -> int:
	var key:=str(id)
	if cleared_operations.has(key): return 0
	cleared_operations[key]=true
	points+=2
	save()
	return 2
