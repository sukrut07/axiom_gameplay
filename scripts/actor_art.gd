class_name ActorArt
extends AnimatedSprite2D
static var library: Dictionary = {}
const STATES := {"idle":7,"run":12,"jump":9,"fall":8,"attack":17,"combo":19,"hurt":10,"death":12,"dash":15,"wall":6,"crouch":8}

func equip(actor: String) -> void:
	if not library.has(actor):
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		for state: String in STATES:
			var path := "res://assets/actors/%s/%s.png"%[actor,state]
			if not ResourceLoader.exists(path): continue
			var sheet := load(path) as Texture2D
			frames.add_animation(state)
			frames.set_animation_speed(state,STATES[state])
			frames.set_animation_loop(state,state in ["idle","run","jump","fall","wall","crouch"])
			for i in range(sheet.get_width()/112):
				var tex := AtlasTexture.new()
				tex.atlas = sheet
				tex.region = Rect2(i*112,0,112,84)
				frames.add_frame(state,tex)
		library[actor] = frames
	sprite_frames = library[actor]
	offset = Vector2(0,-22)
	play("idle")

func pose(state: String) -> void:
	if not sprite_frames.has_animation(state):
		state = {"dash":"run","crouch":"idle","wall":"fall"}.get(state,"idle")
	if not sprite_frames.has_animation(state): state="idle"
	if animation != state: play(state)

func mark_playable() -> void:
	var outline := ShaderMaterial.new()
	outline.shader = preload("res://shaders/subject_rim.gdshader")
	material = outline
