extends Node2D
## One coordinator per encounter. All positions are in the chamber/arena coordinate space.
signal scored(move: String)
const RULES = preload("res://scenes/combat/moves.tres")
const BODY = preload("res://assets/vfx/combat/beam_body.png")
const START = preload("res://assets/vfx/combat/beam_start.png")
const END = preload("res://assets/vfx/combat/beam_end.png")
const BLUE := Color("#9cf7e9")
const RED := Color("#ff9677")
const FONT = preload("res://assets/fonts/oxanium-bold.ttf")
var actor: Subject
var foes: Array[Sentinel] = []
var level := 5
var training := false
var arena := false
var partner := -1
var active_subject := -1
var selected := 0
var chord_used:=false
var charge := -1.0
var cooldown := 0.0
var assist_wait := 0.0
var ally: ActorArt
var assist_time := 0.0
var assist_hit := false
var overdrive := 0.0
var clock := 0.0
var marks: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var fields: Array[Dictionary] = []
var emitter: Sentinel
var warning := 0.0
var next_beam := 3.5
var enemy_start := Vector2.ZERO
var enemy_dir := Vector2.LEFT
var enemy_end := Vector2.ZERO
var clash := 0.0
var dominance := .5
var beat_used := false
var beam_start := Vector2.ZERO
var beam_end := Vector2.ZERO
var banner := ""
var banner_left := 0.0
var last_ko := -10.0
var hit_kind := ""
var last_move := ""
var shots_won := 0
var clean_round := true
var beam_glow:=PointLight2D.new()
var intro_left := 0.0
var intro_portrait: Texture2D
var rival_portrait: Texture2D
var hud: Node2D
var previous_hits := {}
var chain_count := 0
var chain_until := 0.0
var combo_label := ""
var cinematic_left := 0.0
var cinematic_length := 0.0
var cinematic_at := Vector2.ZERO
var cutin: Texture2D
var grade := ColorRect.new()
var grade_material := ShaderMaterial.new()
var shield_time := 0.0
var absorbed := 0
var stocks := 0
var ultimate_name := "Reality Breaker"
var ultimate_index := 0
const ULTIMATES := ["Reality Breaker","Event Horizon","Temporal Execution","Polarity Collapse","Dimensional Cataclysm","Twin Singularity"]

func _ready() -> void:
	if active_subject<0: active_subject=Profile.subject
	hud=$Callouts/Display
	hud.draw.connect(draw_hud)
	grade_material.shader=preload("res://shaders/combat_impact.gdshader")
	grade.material=grade_material
	grade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	$Callouts.add_child(grade)
	$Callouts.move_child(grade,0)
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grade.hide()
	var gradient:=Gradient.new()
	gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	var falloff:=GradientTexture2D.new()
	falloff.gradient=gradient
	falloff.fill=GradientTexture2D.FILL_RADIAL
	falloff.fill_from=Vector2(.5,.5)
	falloff.fill_to=Vector2(1,.5)
	beam_glow.texture=falloff
	beam_glow.texture_scale=2
	beam_glow.color=BLUE
	beam_glow.hide()
	add_child(beam_glow)
	actor.changed.connect(func():
		clean_round=false
		clear_chain())
	for enemy in foes: track(enemy)
	actor.fallen.connect(reset_moves)
	actor.perfect_dodge.connect(func(_origin): gain("Perfect dodge",12))
	actor.perfect_parry.connect(func(origin):
		var enemy:=nearest(origin,42)
		if enemy: enemy.slow_time=maxf(enemy.slow_time,.36)
		actor.effect("fracture",actor.position,actor.position.direction_to(origin),BLUE)
		announce("PERFECT PARRY")
		gain("Perfect parry",12)
		scored.emit("Perfect parry"))
	actor.absorb_attack=absorb
	if training: overdrive=100
	if arena and not foes.is_empty():
		$Callouts.layer=actor.get_canvas_layer_node().layer+1 if actor.get_canvas_layer_node() else 4
		intro_left=.75
		intro_portrait=actor.art.sprite_frames.get_frame_texture("idle",0)
		rival_portrait=foes[0].art.sprite_frames.get_frame_texture("idle",0)
		announce("FIGHT","fight")

func track(enemy: Sentinel) -> void:
	enemy.destroyed.connect(knockout.bind(enemy))
	enemy.impacted.connect(func():
		if not actor.dead: gain(hit_kind if hit_kind!="" else "Strike",6))

func clear_chain() -> void:
	previous_hits.clear()
	chain_count=0
	combo_label=""

func cinematic(at: Vector2, duration: float, portrait: Texture2D = null) -> void:
	cinematic_at=at
	cinematic_length=duration
	cinematic_left=duration
	cutin=portrait
	grade.visible=Profile.settings.full_fx

func reset_moves() -> void:
	clear_chain()
	intro_left=0
	assist_wait=0
	cooldown=0
	last_ko=-10
	last_move=""
	next_beam=3.5
	cinematic_left=0
	cutin=null
	grade.hide()
	banner_left=0
	charge=-1
	clash=0
	warning=0
	beam_glow.hide()
	emitter=null
	shield_time=0
	absorbed=0
	overdrive=100 if training else 0
	projectiles.clear()
	fields.clear()
	marks.clear()
	if is_instance_valid(ally): ally.queue_free()
	ally=null

func gain(move: String, value: float) -> void:
	overdrive=minf(100,overdrive+(value if move!=last_move else value*.2))
	last_move=move

func absorb(_source: Vector2, amount: int) -> bool:
	if shield_time<=0: return false
	absorbed+=amount
	actor.effect("dodge",actor.position,actor.gravity,BLUE)
	if absorbed>=3: release_shield()
	return true

func release_shield() -> void:
	shield_time=0
	actor.effect("fracture",actor.position,-actor.gravity,BLUE)
	if absorbed>0: Sound.cue("shatter")
	if absorbed>0: radial(actor.position,74,absorbed+1,"Shield release")
	absorbed=0

func announce(title: String, voice := "") -> void:
	banner=title
	banner_left=.86
	if voice!="": Sound.callout(voice)

func knockout(at: Vector2, enemy: Sentinel) -> void:
	intro_left=0
	var title:="FINAL K.O." if enemy.boss else "K.O."
	if hit_kind!="": title=hit_kind.to_upper()+("  FINAL K.O." if enemy.boss else "  K.O.")
	for foe in foes:
		if is_instance_valid(foe) and not foe.dying and foe.position.distance_to(at)<180:
			foe.slow_time=maxf(foe.slow_time,.22)
	if arena and foes.size()>1 and not nearest(at,INF): title="TEAM WIPE"
	if clock-last_ko<.7: title="DOUBLE K.O."
	if arena and clean_round and not nearest(at,INF): title="PERFECT  ·  "+title
	last_ko=clock
	previous_hits.erase(enemy.get_instance_id())
	cinematic(at,.60)
	actor.effect("fracture",at,-actor.gravity,RED)
	announce(title,"double" if title.contains("DOUBLE K.O.") else "ko")
	actor.effect("slam",at,-actor.gravity,RED)
	actor.impact_hold=.105

func move_data() -> Dictionary:
	return RULES.moves[selected]

func cycle_move() -> void:
	selected=(selected+1)%RULES.moves.size()
	if not training and int(move_data().level)>level: selected=0
	charge=-1

func aim() -> Vector2:
	var side:=Vector2(actor.gravity.y,-actor.gravity.x)
	var x:=Input.get_axis("left","right")
	var y:=Input.get_axis("up","down")
	if absf(x)+absf(y)<.2: x=actor.facing
	return (side*x+actor.gravity*y).normalized()

func trace(start: Vector2, end: Vector2) -> Vector2:
	var q:=PhysicsRayQueryParameters2D.create(start,end,1)
	q.hit_from_inside=true
	var hit:=get_world_2d().direct_space_state.intersect_ray(q)
	return hit.get("position",end)

func nearest(at: Vector2, radius: float) -> Sentinel:
	var best: Sentinel
	for enemy in foes:
		if not is_instance_valid(enemy) or enemy.dying: continue
		var d:=enemy.position.distance_to(at)
		if d<radius:
			best=enemy
			radius=d
	return best

func melee_hit(enemy: Sentinel, power: int, direction: Vector2, kind: String) -> void:
	damage(enemy,power,direction,kind)

func damage(enemy: Sentinel, power: int, push: Vector2, kind: String) -> void:
	if not is_instance_valid(enemy) or enemy.dying: return
	var id:=enemy.get_instance_id()
	var previous: Dictionary=previous_hits.get(id,{})
	var recipe: String=""
	if clock<=float(previous.get("until",-1)):
		match [previous.kind,kind]:
			["Strike","Dimensional Slash"],["Air slash","Dimensional Slash"]: recipe="Rift Cutter"
			["Assist launcher","Heavy slash"]: recipe="Relay Hammer"
			["Temporal Bomb","Hyper Beam"]: recipe="Time Fracture"
			["Strike","Heavy slash"]: recipe="Crosscut"
			["Air slash","Ground slam"]: recipe="Meteor Driver"
			["Dimensional Slash","Chain Lightning"]: recipe="Arc Relay"
	if chain_until<clock: chain_count=0
	chain_count+=1
	chain_until=clock+2
	if recipe!="":
		power+=2
		if recipe=="Crosscut": push=(push.normalized()-actor.gravity*.65).normalized()
		elif recipe=="Meteor Driver": push=actor.gravity
		elif recipe=="Arc Relay": actor.energy=minf(100,actor.energy+8)
		combo_label=recipe
		previous_hits.erase(id)
		actor.effect("fracture",enemy.position,push,BLUE)
		Sound.cue("heavy",.82)
	else:
		if chain_count==1: combo_label=""
		previous_hits[id]={"kind":kind,"until":clock+RULES.finisher_window}
	hit_kind=recipe if recipe!="" else kind
	var counter:=enemy.windup and power>=4
	enemy.take_hit(power,push.normalized())
	if counter and not enemy.dying:
		announce("COUNTER HIT")
		gain("Counter",8)
		actor.effect("fracture",enemy.position,push,RED)
	hit_kind=""
	scored.emit(recipe if recipe!="" else kind)

func line_hits(a: Vector2,b: Vector2,power: int,kind: String) -> void:
	if a.distance_squared_to(b)<1: return
	for enemy in foes:
		if not is_instance_valid(enemy) or enemy.dying: continue
		var p:=Geometry2D.get_closest_point_to_segment(enemy.position,a,b)
		if p.distance_to(enemy.position)<(23 if enemy.boss else 15):
			damage(enemy,power,b-a,kind)

func radial(at: Vector2,radius: float,power: int,kind: String) -> void:
	actor.effect("slam",at,-actor.gravity,BLUE)
	for enemy in foes:
		if is_instance_valid(enemy) and enemy.position.distance_to(at)<radius:
			damage(enemy,power,at.direction_to(enemy.position)-actor.gravity*.35,kind)

func mark(a: Vector2,b: Vector2,tint: Color,width: float,duration:=.25, lightning:=false) -> void:
	if marks.size()>=16: marks.pop_front()
	marks.append({"a":a,"b":b,"color":tint,"width":width,"life":duration,"lightning":lightning})

func fire_beam(power: float) -> bool:
	if cooldown>0 or not actor.spend(RULES.moves[0].cost): return false
	var dir:=aim()
	beam_start=actor.position
	beam_end=trace(beam_start,beam_start+dir*RULES.beam_range)
	cooldown=RULES.moves[0].cooldown
	Sound.cue("beam_hit")
	if warning>0 and is_instance_valid(emitter) and dir.dot(enemy_dir)<-.7:
		var near:=Geometry2D.get_closest_point_to_segment(emitter.position,beam_start,beam_end)
		if near.distance_to(emitter.position)<26 and Geometry2D.get_closest_point_to_segment(beam_start,enemy_start,enemy_end).distance_to(beam_start)<26:
			warning=0
			clash=RULES.clash_duration
			dominance=.25+power*.27+actor.energy*.0015+(.06 if Profile.upgrades.has("capacitor") else 0.0)
			beat_used=false
			announce("BEAM CLASH")
			return true
	line_hits(beam_start,beam_end,2+roundi(power*4),"Hyper Beam")
	actor.effect("scorch",beam_end,-dir,BLUE)
	mark(beam_start,beam_end,BLUE,16+power*15,.32)
	return true

func prepare_enemy_beam(enemy: Sentinel) -> void:
	emitter=enemy
	enemy_start=enemy.position
	enemy_dir=enemy_start.direction_to(actor.position)
	enemy_end=trace(enemy_start,enemy_start+enemy_dir*RULES.beam_range)
	warning=1.6
	enemy.stun=maxf(enemy.stun,warning)
	enemy.velocity=Vector2.ZERO

func update_enemy_beam(dt: float) -> void:
	if warning>0 or clash>0:
		if not is_instance_valid(emitter) or emitter.dying:
			warning=0
			clash=0
			return
	if clash>0:
		clash=maxf(0,clash-dt)
		emitter.stun=maxf(emitter.stun,.08)
		if not beat_used and Input.is_action_just_pressed("parry"):
			beat_used=true
			dominance+=.24 if absf(clash-.8)<.32 else -.12
		if clash<=0:
			if dominance>=.57:
				shots_won+=1
				damage(emitter,6,enemy_start.direction_to(actor.position)*-1,"Clash break")
				mark(beam_start,enemy_start,BLUE,36)
			else:
				actor.hurt(enemy_start,2)
				mark(enemy_start,beam_start,RED,30)
		return
	if warning>0:
		warning=maxf(0,warning-dt)
		if warning<=0:
			mark(enemy_start,enemy_end,RED,22)
			if Geometry2D.get_closest_point_to_segment(actor.position,enemy_start,enemy_end).distance_to(actor.position)<14: actor.hurt(enemy_start,2)
		return
	next_beam-=dt
	if next_beam<=0:
		next_beam=6.5
		for enemy in foes:
			if is_instance_valid(enemy) and enemy.boss and not enemy.dying and actor.position.distance_to(enemy.position)<350:
				prepare_enemy_beam(enemy)
				break

func shot(at: Vector2,dir: Vector2,kind: String,power: int) -> void:
	if projectiles.size()>=24: return
	projectiles.append({"at":at,"dir":dir.normalized(),"kind":kind,"damage":power,"life":1.3,"warped":false})

func activate() -> bool:
	if cooldown>0 or level<int(move_data().level) and not training: return false
	var kind:String=move_data().name
	if kind=="Hyper Beam": return fire_beam(1)
	var enemy:=nearest(actor.position,300)
	var chamber:=get_parent() as Chamber
	if kind=="Magnetic Railgun" and (not chamber or chamber.field.orbit.is_empty()) and not training: return false
	if not actor.spend(move_data().cost): return false
	cooldown=move_data().cooldown
	var power:int=move_data().damage
	var at:=enemy.position if enemy else actor.position+aim()*100
	match kind:
		"Scatter Blast":
			var direction:=aim()
			for angle in [-.26,0.,.26]: shot(actor.position,direction.rotated(angle),kind,power)
		"Double Beam":
			var direction:=aim()
			for side in [-1,1]:
				var start:Vector2=actor.position+direction.orthogonal()*side*7
				var end:=trace(start,start+direction*RULES.beam_range)
				mark(start,end,BLUE,10)
				line_hits(start,end,power,kind)
		"Energy Mine":
			fields.append({"at":trace(actor.position,actor.position+aim()*24),"kind":kind,"damage":power,"life":.9})
		"Reality Shield":
			shield_time=3.5
			absorbed=0
		"Gravity Slam":
			if enemy:
				damage(enemy,power,actor.gravity,kind)
				enemy.velocity=actor.gravity*(240 if enemy.boss else 420)
		"Chain Lightning":
			var origin:=actor.position
			var used: Array[Sentinel]=[]
			for i in 4:
				var next: Sentinel
				var radius:=180.0 if i==0 else 105.0
				for candidate in foes:
					if not is_instance_valid(candidate) or candidate.dying or candidate in used: continue
					var d:=origin.distance_to(candidate.position)
					if d<radius and trace(origin,candidate.position).distance_to(candidate.position)<2:
						next=candidate
						radius=d
				if next==null: break
				used.append(next)
				mark(origin,next.position,Color("#eddd89"),8,.25,true)
				damage(next,power,next.position-origin,kind)
				origin=next.position
		"Magnetic Railgun":
			if chamber and not chamber.field.orbit.is_empty(): chamber.field.orbit.pop_back()
			var end:=trace(actor.position,actor.position+aim()*390)
			line_hits(actor.position,end,power,kind)
			mark(actor.position,end,Color("#ffda88"),12)
		"Orbital Strike","Plasma Rain","Singularity Bomb","Reality Implosion","Temporal Bomb":
			fields.append({"at":at,"kind":kind,"damage":power,"life":.75})
		"Orbital Barrage":
			for i in 3:
				var start:=actor.position+Vector2.from_angle(TAU*i/3)*18
				shot(start,start.direction_to(at),kind,power)
		_: shot(actor.position,aim(),kind,power)
	var cue:String={"Reality Shield":"shield","Scatter Blast":"scatter","Dimensional Slash":"strike","Double Beam":"beam_hit","Temporal Bomb":"freeze"}.get(kind,"flip")
	Sound.cue(cue)
	return true

func update_payloads(dt: float) -> void:
	for i in range(fields.size()-1,-1,-1):
		var f:=fields[i]
		f.life-=dt
		if f.kind in ["Singularity Bomb","Reality Implosion","Event Horizon"]:
			for enemy in foes:
				if is_instance_valid(enemy) and not enemy.dying and enemy.position.distance_to(f.at)<106:
					enemy.velocity+=enemy.position.direction_to(f.at)*dt*540
					enemy.stun=maxf(enemy.stun,.04)
		if f.life>0: continue
		if f.kind in ["Orbital Strike","Plasma Rain"]:
			var count:=3 if f.kind=="Plasma Rain" else 1
			for n in count:
				var offset:=actor.gravity.orthogonal()*(n-(count-1)*.5)*36
				var start:Vector2=f.at+offset-actor.gravity*90
				var end:=trace(start,start+actor.gravity*145)
				mark(start,end,RED,18)
				line_hits(start,end,f.damage,f.kind)
		else:
			if f.kind in ["Temporal Bomb","Temporal Execution"]:
				for enemy in foes:
					if is_instance_valid(enemy) and not enemy.dying and enemy.position.distance_to(f.at)<85: enemy.frozen=maxf(enemy.frozen,.9)
			radial(f.at,88,f.damage,f.kind)
		fields.remove_at(i)
	for i in range(projectiles.size()-1,-1,-1):
		var p:=projectiles[i]
		var start:Vector2=p.at
		if p.kind=="Orbital Barrage":
			var target:=nearest(start,165)
			if target: p.dir=Vector2(p.dir).lerp(start.direction_to(target.position),minf(dt*3,1)).normalized()
		var end:Vector2=start+p.dir*dt*315
		var stop:=trace(start,end)
		var consumed:=stop.distance_to(end)>1
		for enemy in foes:
			if not is_instance_valid(enemy) or enemy.dying: continue
			var closest:=Geometry2D.get_closest_point_to_segment(enemy.position,start,stop)
			if enemy.shot_life>0 and Geometry2D.get_closest_point_to_segment(enemy.shot_origin,start,stop).distance_to(enemy.shot_origin)<10:
				enemy.shot_life=0
				actor.effect("spark",enemy.shot_origin,p.dir,BLUE)
				consumed=true
				break
			if closest.distance_to(enemy.position)<16:
				damage(enemy,p.damage,p.dir,p.kind)
				consumed=true
				break
		p.at=stop
		p.life-=dt
		if p.kind=="Portal Cannon" and not p.warped and not consumed:
			var room:=get_parent() as Chamber
			if room:
				for pair in [[room.link_a,room.link_b],[room.link_b,room.link_a]]:
					if stop.distance_to(pair[0])<29:
						p.at=pair[1]
						p.warped=true
						break
		if consumed or p.life<=0: projectiles.remove_at(i)

func tag_partner() -> bool:
	if partner<0 or partner==active_subject or assist_wait>0 or is_instance_valid(ally): return false
	if not training and not Profile.can_select(partner): return false
	var previous:=active_subject
	active_subject=partner
	partner=previous
	actor.art.equip(Campaign.ACTORS[active_subject])
	actor.effect("blink",actor.position,-actor.gravity,BLUE)
	assist_wait=RULES.assist_cooldown
	announce(Campaign.SUBJECTS[active_subject].to_upper())
	return true

func summon() -> bool:
	if assist_wait>0 or partner<0 or not (training or Profile.can_select(partner)): return false
	assist_wait=RULES.assist_cooldown
	assist_time=.66
	assist_hit=false
	ally=ActorArt.new()
	add_child(ally)
	ally.equip(Campaign.ACTORS[partner])
	ally.position=actor.position+Vector2(-actor.facing*24,14)
	ally.flip_h=actor.facing<0
	ally.pose("attack")
	return true

func update_assist(dt: float) -> void:
	if not is_instance_valid(ally): return
	assist_time-=dt
	var enemy:=nearest(actor.position,165)
	if enemy:
		ally.position=ally.position.move_toward(enemy.position+Vector2(-actor.facing*14,14),dt*550)
		if not assist_hit and ally.position.distance_to(enemy.position)<31:
			assist_hit=true
			damage(enemy,3,-actor.gravity+Vector2(actor.facing*.4,0),"Assist launcher")
	ally.modulate.a=clampf(assist_time*5,0,1)
	if assist_time<=0:
		ally.queue_free()
		ally=null

func unleash() -> bool:
	if overdrive<100 or level<21 and not training: return false
	ultimate_name=ULTIMATES[ultimate_index]
	if ultimate_name=="Twin Singularity" and not summon(): return false
	overdrive=0
	announce(ultimate_name.to_upper())
	cinematic(actor.position,.65,actor.art.sprite_frames.get_frame_texture("attack",0))
	var enemy:=nearest(actor.position,320)
	var at:=enemy.position if enemy else actor.position+aim()*100
	match ultimate_name:
		"Reality Breaker","Twin Singularity":
			var end:=trace(actor.position,actor.position+aim()*510)
			mark(actor.position,end,BLUE,45,.52)
			line_hits(actor.position,end,10,ultimate_name)
			if ally: mark(ally.position,end,RED,19,.52)
		"Event Horizon","Temporal Execution":
			fields.append({"at":at,"kind":ultimate_name,"damage":9,"life":.6})
		"Dimensional Cataclysm":
			for i in 4:
				var start:=at+Vector2.from_angle(TAU*i/4)*50
				actor.effect("blink",start,actor.gravity,BLUE)
				shot(start,start.direction_to(at),ultimate_name,3)
		"Polarity Collapse":
			for i in 10: shot(actor.position,Vector2.from_angle(TAU*i/10),ultimate_name,4)
	Sound.cue("overdrive")
	return true

func _physics_process(dt: float) -> void:
	clock+=dt
	intro_left=maxf(0,intro_left-dt)
	if cinematic_left>0:
		cinematic_left=maxf(0,cinematic_left-dt)
		var weight:=sin(PI*cinematic_left/cinematic_length)
		var point:=get_canvas_transform()*cinematic_at
		grade_material.set_shader_parameter("focus",point/get_viewport_rect().size)
		grade_material.set_shader_parameter("strength",weight)
		grade_material.set_shader_parameter("motion",1.0 if Profile.settings.motion else 0.0)
		grade.visible=cinematic_left>0 and Profile.settings.full_fx
	if chain_count>0 and clock>chain_until:
		chain_count=0
		combo_label=""
	banner_left=maxf(0,banner_left-dt)
	for i in range(marks.size()-1,-1,-1):
		marks[i].life-=dt
		if marks[i].life<=0: marks.remove_at(i)
	beam_glow.visible=Profile.settings.full_fx and (not marks.is_empty() or charge>=0 or clash>0)
	if beam_glow.visible:
		beam_glow.position=beam_start.lerp(enemy_start,dominance) if clash>0 else (actor.position if marks.is_empty() else marks.back().b)
		beam_glow.energy=.35+maxf(charge,0)*.25
	queue_redraw()
	hud.queue_redraw()
	if actor.dead or not actor.is_physics_processing(): return
	if training: actor.energy=minf(100,actor.energy+dt*35)
	cooldown=maxf(0,cooldown-dt)
	assist_wait=maxf(0,assist_wait-dt)
	if shield_time>0:
		shield_time-=dt
		if shield_time<=0: release_shield()
	if level>=11 or training: update_enemy_beam(dt)
	update_payloads(dt)
	update_assist(dt)
	if clash>0 or level<5 and not training: return
	var modifier:=Profile.gamepad and Input.is_action_pressed("special")
	if Input.is_action_just_pressed("cycle_special") or modifier and Input.is_action_just_pressed("dash"):
		chord_used=modifier
		charge=-1
		if Input.is_action_pressed("down"): ultimate_index=(ultimate_index+1)%ULTIMATES.size()
		else: cycle_move()
	if Input.is_action_just_pressed("assist_call") or modifier and Input.is_action_just_pressed("attack"):
		chord_used=modifier
		charge=-1
		if Input.is_action_pressed("down"): unleash()
		elif Input.is_action_pressed("up"): tag_partner()
		else: summon()
	if not chord_used and Input.is_action_pressed("special") and Input.is_action_just_pressed("special") and cooldown<=0:
		if selected==0: charge=0
		elif not modifier: activate()
	if Profile.gamepad and selected!=0 and not chord_used and Input.is_action_just_released("special"):
		activate()
	if not Input.is_action_pressed("special"): chord_used=false
	if charge>=0:
		charge=minf(RULES.charge_max,charge+dt)
		if Input.is_action_just_released("special") or not Input.is_action_pressed("special"):
			if charge>=RULES.charge_min: fire_beam(charge/RULES.charge_max)
			charge=-1

func draw_beam(a: Vector2,b: Vector2,col: Color,width: float) -> void:
	var length:=a.distance_to(b)
	if length<1: return
	draw_set_transform(a,(b-a).angle())
	var frame:=int(clock*18)%6+4
	var rect:=Rect2(frame*16,0,16,16)
	var t:=Color("#ffd3c3") if col==RED else col
	draw_line(Vector2.ZERO,Vector2(length,0),Color(col,.09),width+14)
	draw_line(Vector2.ZERO,Vector2(length,0),Color(col,.23),width+4)
	draw_texture_rect_region(BODY,Rect2(0,-width*.5,length,width),rect,t)
	draw_texture_rect_region(START,Rect2(-width*.5,-width*.5,width,width),rect,t)
	draw_texture_rect_region(END,Rect2(length-width*.5,-width*.5,width,width),rect,t)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	for m in marks:
		if not m.lightning:
			draw_beam(m.a,m.b,m.color,m.width)
			continue
		var nodes:=PackedVector2Array([m.a])
		var side:Vector2=(m.b-m.a).normalized().orthogonal()
		for i in range(1,8):
			nodes.append(Vector2(m.a).lerp(m.b,i/8.)+side*sin(i*21+floor(clock*18))*5)
		nodes.append(m.b)
		draw_polyline(nodes,Color(m.color,.3),6)
		draw_polyline(nodes,m.color,2)
	if warning>0: draw_dashed_line(enemy_start,enemy_end,RED,1,6)
	if clash>0:
		var point:=beam_start.lerp(enemy_start,dominance)
		draw_beam(beam_start,point,BLUE,23)
		draw_beam(enemy_start,point,RED,21)
		draw_arc(point,10,clock,clock+5.4,18,Color.WHITE,2)
	for p in projectiles:
		if p.kind=="Dimensional Slash":
			var angle:=Vector2(p.dir).angle()
			for layer in 3:
				var center:Vector2=p.at-p.dir*(12+layer*3)
				draw_arc(center,22-layer*2,angle-1.1,angle+1.1,14,Color(BLUE,1.0-layer*.28),3-layer*.6)
			continue
		draw_line(p.at-p.dir*13,p.at,BLUE,5)
		draw_circle(p.at,3,Color.WHITE)
	for f in fields:
		var radius:=10+float(f.life)*52
		if f.kind in ["Singularity Bomb","Reality Implosion","Event Horizon"]:
			draw_circle(f.at,8+f.life*5,Color("#121324"))
			for i in 3:
				var a:=clock*5+TAU*i/3
				draw_arc(f.at,radius,a,a+1.4,12,BLUE,2)
		elif f.kind=="Energy Mine":
			draw_rect(Rect2(Vector2(f.at)-Vector2(5,3),Vector2(10,6)),RED)
			draw_arc(f.at,6+fmod(clock*18,12),0,TAU,18,RED,1)
		else: draw_arc(f.at,radius,0,TAU,30,RED,2)
	if overdrive>=100 and (level>=21 or training) and Profile.settings.full_fx and not actor.dead:
		var angle:=clock*2
		for i in 3:
			draw_arc(actor.position,23+sin(clock*3)*2,angle,angle+.8,9,Color(BLUE,.48),1)
			angle+=TAU/3
	if charge>=0 or shield_time>0:
		var radius:=24.0 if shield_time>0 else 6+charge*13
		if charge>=0:
			for i in (8 if Profile.settings.motion else 3):
				var progress:=fmod(clock*2+i*.37,1)
				var ray:=Vector2.from_angle(i*2.4)
				draw_line(actor.position+ray*(radius+progress*15),actor.position+ray*(radius+progress*19),Color(BLUE,1-progress),1)
		draw_arc(actor.position,radius,clock*3,clock*3+5.8,28,BLUE,2)

func draw_hud() -> void:
	if chain_count>=2:
		var caption:="%d HITS  %s"%[chain_count,combo_label.to_upper()]
		var pulse:=maxf(0,chain_until-clock-1.8)*12 if Profile.settings.motion else 0.0
		hud.draw_string(FONT,Vector2(16,82-pulse),caption,HORIZONTAL_ALIGNMENT_LEFT,310,15,BLUE)
	if cinematic_left>0:
		var bar:=roundi(10*sin(PI*cinematic_left/cinematic_length))
		hud.draw_rect(Rect2(0,0,640,bar),Color.BLACK)
		hud.draw_rect(Rect2(0,360-bar,640,bar),Color.BLACK)
		if cutin:
			hud.draw_texture_rect(cutin,Rect2(25,76,145,109),false)
	if level<5 and banner_left<=0: return
	if arena or training or nearest(actor.position,270)!=null or charge>=0:
		var text:="%s %s  ·  %s Cycle  ·  OD %d%%"%[Profile.key("special"),move_data().name,Profile.key("cycle_special"),roundi(overdrive)]
		if Input.is_action_pressed("down"): text+="  ·  "+ULTIMATES[ultimate_index]
		if charge>=0: text+="  ·  Charge %d%%"%roundi(100*charge/RULES.charge_max)
		elif cooldown>0: text+="  ·  %.1fs"%cooldown
		elif shield_time>0: text+="  ·  Shield %d"%(3-absorbed)
		if partner>=0: text+="  ·  %s %s %s"%[Profile.key("assist_call"),Campaign.SUBJECTS[partner],"%.0fs"%assist_wait if assist_wait>0 else "ready"]
		hud.draw_rect(Rect2(10,292,620,21),Color("#0d2029e8"))
		hud.draw_string(FONT,Vector2(17,307),text,HORIZONTAL_ALIGNMENT_LEFT,610,11,BLUE)
	if clash>0 or warning>0:
		hud.draw_rect(Rect2(159,69,322,37),Color("#101a25ef"))
		var title:="INCOMING BEAM   ·   Charge and release %s to clash"%Profile.key("special")
		if clash>0:
			title="CLASH   ·   %s on the gold marker"%Profile.key("parry")
			hud.draw_rect(Rect2(170,94,300,5),RED)
			hud.draw_rect(Rect2(170,94,300*dominance,5),BLUE)
			hud.draw_rect(Rect2(170+300*.6,91,3,10),Color.GOLD)
			hud.draw_circle(Vector2(170+300*(1-clash/RULES.clash_duration),97),3,Color.WHITE)
		hud.draw_string(FONT,Vector2(165,85),title,HORIZONTAL_ALIGNMENT_CENTER,310,12,Color.WHITE)
	if intro_left>0 and Profile.settings.full_fx:
		var slide:=roundi(40*intro_left/.75) if Profile.settings.motion else 0
		hud.draw_texture_rect(intro_portrait,Rect2(92-slide,88,112,84),false)
		hud.draw_set_transform(Vector2(548+slide,88),0,Vector2(-1,1))
		hud.draw_texture_rect(rival_portrait,Rect2(0,0,112,84),false)
		hud.draw_set_transform(Vector2.ZERO)
	if banner_left>0 and clash<=0:
		var t:=minf(1,banner_left*4)
		var y:=134+roundi((1-t)*8) if Profile.settings.motion else 134
		hud.draw_rect(Rect2(0,y-28,640,44),Color(.04,.07,.12,.86*t))
		hud.draw_string(FONT,Vector2(0,y+4),banner,HORIZONTAL_ALIGNMENT_CENTER,640,25,Color(1,.88,.66,t))
