extends Node
var failures: Array[String] = []
var app
var capture := false

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)
		push_error(what)

func snap(name_tag: String) -> void:
	if capture:
		await get_tree().process_frame
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png(OS.get_environment("AXIOM_SCREENSHOTS").path_join(name_tag+".png"))

func _ready() -> void:
	if "--test-profile" not in OS.get_cmdline_user_args():
		push_error("Run with -- --test-profile to isolate campaign saves")
		get_tree().quit(2)
		return
	process_mode=Node.PROCESS_MODE_ALWAYS
	run.call_deferred()

func run() -> void:
	capture=not OS.get_environment("AXIOM_SCREENSHOTS").is_empty() and DisplayServer.get_name()!="headless"
	Profile.settings=Profile.DEFAULTS.duplicate()
	Profile.apply_settings()
	Profile.new_run()
	app=preload("res://scenes/main.tscn").instantiate()
	add_child(app)
	app.title()
	if "--combat-demo" in OS.get_cmdline_user_args():
		await duel_checks(1)
		await Sound.finish_audio()
		get_tree().quit(0 if failures.is_empty() else 1)
		return
	if "--combat-profile" in OS.get_cmdline_user_args():
		await profile_arena()
		await Sound.finish_audio()
		get_tree().quit(0 if failures.is_empty() else 1)
		return
	await snap("title")
	await operations_checks()
	print("Checking duo sparring")
	await duo_checks()
	print("Checking crew encounters")
	await crew_checks()
	await physics_interactions()
	await onboarding_chain()
	await opening_walkthrough()
	Profile.new_run()
	app.world_map()
	await snap("map")
	app.subjects(false)
	for i in Campaign.SUBJECTS.size(): app.preview_subject(i)
	app.research()
	app.settings()
	app.change_tab(1)
	app.credits("title")
	app.licenses_page()
	for id in range(1,65):
		app.enter_level(id)
		await get_tree().physics_frame
		var room: Chamber=app.world
		check(room.level_id==id,"Wrong room %d"%id)
		check(not room.armed,"Exit initially open %d"%id)
		if id in [1,21]: await snap("chamber-%02d"%id)
		if id==1:
			var initial:=room.player.position
			Input.action_press("right")
			for frame in 35: await get_tree().physics_frame
			Input.action_release("right")
			check(room.player.position.x>initial.x+35,"Movement blocked at spawn")
			Input.action_press("jump")
			await get_tree().physics_frame
			await get_tree().physics_frame
			Input.action_release("jump")
			check(room.player.velocity.y<0,"Ground jump failed")
			app.pause_menu()
			check(get_tree().paused,"Pause did not suspend gameplay")
			app.show_hud()
			app.compiler()
			check(app.mode=="compiler","Compiler inaccessible")
			app.show_hud()
		if room.trial in ["swim","flight"]:
			room.player.position=Vector2(688,130)
			room.player.velocity=Vector2.ZERO
			Input.action_press("up")
			for frame in 12: await get_tree().physics_frame
			Input.action_release("up")
			check(room.player.position.y<129,"Vertical steering failed at %d"%id)
		if room.trial=="timer":
			room.seconds_left=.005
			room.update_trial(.01)
			check(room.player.dead and not room.finished,"Timeout did not fail the trial")
			for frame in 46: await get_tree().physics_frame
			check(not room.player.dead,"Timeout did not restore checkpoint")
		for relay in room.relays:
			room.player.position=relay.position+Vector2(0,14 if relay.position.y<80 else -15)
			match relay.kind:
				"invert","ceiling","carry": room.cast("Gravity flip") if room.player.gravity.y>=0 else room.player.set_gravity(Vector2.UP)
				"pull","link","push":
					room.player.position.x=relay.position.x+(-122 if relay.kind=="push" else 8)
					for tick in 140:
						relay.field(relay.kind=="push",1./60)
						relay._physics_process(1./60)
						if relay.active: break
				"mass": room.cast("Heavy cargo")
				"freeze": room.cast("Freeze")
				"rewind": room.cast("Rewind")
				"phase": room.cast("Phase shift")
			if relay.kind=="patrol":
				for e in room.enemies:
					if is_instance_valid(e) and e.position.distance_to(relay.position)<125: e.take_hit(99,Vector2.RIGHT)
			if not relay.active: relay.interact(room.nearby_clear(relay))
			check(relay.active,"Puzzle incomplete at %d: %s"%[id,relay.kind])
		for waypoint in room.trial_points:
			room.player.position=waypoint
			room.update_trial(1./60)
		if id%8==0:
			check(not room.armed,"Guardian gate open early %d"%id)
			for e in room.enemies:
				if e.boss: e.take_hit(e.maximum,Vector2.RIGHT)
		check(room.armed,"Extraction locked %d"%id)
		if id==7:
			room.checkpoint_x=904
			room.store_checkpoint()
			var initial_seed:=room.seed_value
			app.retry()
			room=app.world
			check(room.armed and room.checkpoint_x==904 and room.seed_value==initial_seed,"Checkpoint restore failed")
		room.player.position=room.portal.position+room.portal.size*.5
		room.use()
		check(Profile.completed.has(str(id)),"Result missing %d"%id)
		if id==64:
			check(app.mode=="ending","No final choice")
			app.choose_ending(1)
			check(Profile.endings.has(1),"Ending didn't persist")
			app.results()
		check(app.mode=="results","Missing results %d"%id)
		if id==8:
			await ticks(200)
			await snap("warden-extraction")
		await get_tree().process_frame
	check(Profile.points==192,"Incorrect first-clear rewards")
	check(Profile.can_select(4),"Original subject remained locked")
	app.world_map()
	app.records()
	if "--soak" in OS.get_cmdline_user_args():
		for cycle in 30:
			app.enter_level(1+(cycle*13)%64)
			for tick in 3600: await get_tree().physics_frame
			check(is_instance_valid(app.world.player),"Player missing during soak")
		print("Completed 108000 physics ticks across 30 chamber loads")
	app.dispose_world()
	print("AXIOM CAMPAIGN SMOKE: 64 chambers, ",failures.size()," failures")
	await Sound.finish_audio()
	get_tree().quit(0 if failures.is_empty() else 1)

func ticks(count: int) -> void:
	for tick in count: await get_tree().physics_frame

func physics_interactions() -> void:
	app.replay_seed=421
	app.enter_level(9)
	var room: Chamber=app.world
	var field:=room.field
	var actor:=room.player
	await ticks(8)
	actor.position=field.pads[0].at-Vector2(0,16)
	room.cast("Physics Theft")
	check(not field.pads[0].active and field.property_buffer=="elastic","Theft left the source plate active")
	room.cast("Physics Theft")
	check(field.volley_property=="elastic" and room.stability==76,"Stolen elasticity did not reach captured metal")
	actor.position=Vector2(62,220)
	actor.facing=-1
	for i in field.orbit.size(): field.orbit[i]=actor.position
	Input.action_press("throw")
	await ticks(2)
	Input.action_release("throw")
	await ticks(19)
	var reflected:=false
	for shot in field.shots:
		if shot.bounces>0 and shot.velocity.x>0: reflected=true
	check(reflected,"Infused shards did not ricochet from the wall")
	await ticks(48)
	Input.action_press("magnet")
	await ticks(40)
	Input.action_release("magnet")
	check(not field.orbit.is_empty(),"Spent metal did not return")
	var initial:=field.cells.size()
	var enemy:=room.enemies[0]
	enemy.position=field.cells[0]
	field.break_cell(field.cells[0],1)
	check(field.cells.size()==initial-2 and enemy.hp<enemy.maximum,"Cell chain did not damage a sentry")
	room.next_anomaly=.01
	room.update_anomaly(.02)
	check(room.anomaly!="" and room.anomaly_left==0 and room.next_anomaly>=2.9,"Anomaly started without warning")
	room.update_anomaly(3.1)
	check(room.anomaly_left>0,"Warned anomaly did not activate")
	room.update_anomaly(6)
	check(room.anomaly=="" and room.anomaly_left==0,"Anomaly outlasted its window")
	room.disturb(50)
	var unstable:=room.stability
	room.cast("Restore stability")
	check(room.stability>unstable,"Stabilizer did not recover stability")
	var ledge: Vector2=field.pads[0].at
	field.reconfigure_plates(true)
	check(field.pads[0].at!=ledge,"Reconstruction did not exchange the optional ledges")
	field.reconfigure_plates(false)
	check(field.pads[0].at==ledge,"Reconstruction failed to restore a ledge")
	room.anomaly="Dimensional fracture"
	room.anomaly_left=3
	actor.position=room.rift_points()[0]
	room.use()
	check(actor.position==room.rift_points()[1],"Alternate rift failed to transport the player")
	var geometry:=room.rails.duplicate()
	app.replay_seed=421
	app.enter_level(9)
	check(app.world.rails==geometry and app.world.forecast==1,"Shared seed changed chamber geometry or weather")
	app.dispose_world()

func onboarding_chain() -> void:
	app.introduction()
	await ticks(12)
	await snap("incident-record")
	app.enter_level(1)
	var actor: Subject=app.world.player
	await ticks(12)
	Input.action_press("jump")
	await ticks(5)
	Input.action_release("jump")
	await ticks(2)
	Input.action_press("jump")
	await ticks(2)
	Input.action_release("jump")
	Input.action_press("dash")
	await ticks(2)
	Input.action_release("dash")
	Input.action_press("gravity")
	await ticks(2)
	Input.action_release("gravity")
	Input.action_press("throw")
	await ticks(2)
	Input.action_release("throw")
	await ticks(10)
	for action in ["double","dash","flip","throw"]:
		check(actor.tutorial_moves.has(action),"Opening chain missed "+action)
	check(actor.gravity==Vector2.UP,"Opening chain did not invert gravity")
	check("shockwave" in app.training_hint(),"Coach did not advance after the double throw")
	Input.action_press("dash")
	await ticks(2)
	Input.action_release("dash")
	check(actor.dash_chain==2 and actor.dash_time>0,"Second directional dash failed inside its chain window")
	await snap("opening-chain")
	app.dispose_world()

func opening_walkthrough() -> void:
	app.enter_level(1)
	var room: Chamber=app.world
	var last_x:=room.player.position.x
	var stuck_ticks:=0
	var restored_floor:=false
	for tick in 2400:
		if app.mode=="results": break
		var actor:=room.player
		var x:=actor.position.x
		Input.action_press("right")
		if actor.gravity.y<0 and not restored_floor:
			room.cast("Gravity flip")
			restored_floor=true
		if not room.relays[0].active and absf(x-400)<32: room.use()
		if x>room.length-115: room.use()
		if app.mode=="results": break
		var near_gap:=false
		for gap in room.hazards:
			if gap.position.y>300 and x>=gap.position.x-27 and x<gap.position.x: near_gap=true
		stuck_ticks=stuck_ticks+1 if absf(x-last_x)<.25 else 0
		last_x=x
		if Input.is_action_pressed("jump"):
			Input.action_release("jump")
		elif actor.is_on_floor() and (near_gap or stuck_ticks>10):
			Input.action_press("jump")
			stuck_ticks=0
		if tick%23==0: actor.begin_attack()
		await get_tree().physics_frame
	Input.action_release("right")
	Input.action_release("jump")
	check(app.mode=="results","Opening traversal failed at %s, mode %s, seed %d, relays %d"%[room.player.position if is_instance_valid(room) else Vector2.ZERO,app.mode,room.seed_value if is_instance_valid(room) else -1,room.solved() if is_instance_valid(room) else -1])

func operations_checks() -> void:
	app.world_map()
	app.begin_freight()
	var yard: FreightYard = app.ui.get_child(0)
	await snap("night-freight")
	var points_before := Profile.points
	var already_cleared := Profile.cleared_operations.has("-2")
	yard.finish(true)
	for tick in 3: await get_tree().physics_frame
	check(app.mode == "op_result", "Freight extraction report missing")
	check(Profile.points == points_before + (0 if already_cleared else 2), "Incorrect freight reward")
	app.begin_freight()
	(app.ui.get_child(0) as FreightYard).finish(true)
	for tick in 3: await get_tree().physics_frame
	check(Profile.points == points_before + (0 if already_cleared else 2), "Freight replay awarded extra research")
	app.operations()
	app.begin_pursuit()
	var hunt: GrovePursuit=app.ui.get_child(0)
	await snap("canopy")
	var start_pos:=hunt.hunters[0].position
	Input.action_press("up")
	for i in 12: await get_tree().physics_frame
	Input.action_release("up")
	check(hunt.runner.position.y<203 and hunt.hunters[0].position!=start_pos,"Pursuit steering or hunter AI failed")
	for at in GrovePursuit.POSTS:
		hunt.runner.position=at
		await get_tree().physics_frame
	hunt.runner.position=GrovePursuit.EXIT
	for i in 3: await get_tree().physics_frame
	check(app.mode=="op_result","Pursuit extraction missing")
	await duel_checks(8)
	app.title()

func duel_checks(count:int) -> void:
	for realm in count:
		print("Checking guardian duel ",realm+1)
		app.begin_duel(realm,realm%2==1)
		var arena: GuardianDuel=app.ui.get_child(0)
		for tick in 18: await get_tree().physics_frame
		if realm==0: await snap("guardian-duel")
		arena.fighter.position=arena.rival.position-Vector2(41,0)
		Input.action_press("down")
		arena.fighter.begin_attack()
		Input.action_release("down")
		for tick in 25: await get_tree().physics_frame
		check(arena.rival.hp<=arena.rival.maximum-5,"Heavy strike did not connect in arena %d"%realm)
		if realm==0:
			arena.fighter.position=arena.rival.position-Vector2(96,0)
			arena.fighter.facing=1
			arena.fighter.energy=100
			arena.combat.prepare_enemy_beam(arena.rival)
			Input.action_press("special")
			await ticks(65)
			Input.action_release("special")
			await ticks(2)
			check(arena.combat.clash>0,"Charged Hyper Beam missed the telegraphed clash")
			var remaining:float=arena.combat.clash
			get_tree().paused=true
			await ticks(6)
			check(is_equal_approx(arena.combat.clash,remaining),"Pause advanced the clash timer")
			get_tree().paused=false
			await snap("beam-clash")
			await ticks(68)
			Input.action_press("parry")
			await ticks(2)
			Input.action_release("parry")
			await ticks(52)
			check(arena.combat.shots_won==1 and arena.rival.dying,"Timed clash did not finish the guardian")
			await snap("clash-ko")
		else:
			arena.rival.take_hit(100,Vector2.RIGHT)
		for tick in 35: await get_tree().physics_frame
		check(app.mode=="op_result","Arena result missing")

func crew_checks() -> void:
	app.operations()
	app.open_crew("operations")
	var book: CrewLog = app.crew_log
	for i in Campaign.ACTORS.size():
		print("Checking crew account ",i+1)
		book.brief(i)
		book.brief(i,true)
		book.start()
		await get_tree().physics_frame
		match i:
			0:
				var bell: BellTrial = book.encounter
				await snap("crew-bells")
				var next_flip := 0
				for tick in 500:
					if not is_instance_valid(bell) or bell.finished: break
					var dest: Vector2 = BellTrial.BELLS[bell.rung]
					var dx := dest.x-bell.runner.position.x
					var key := "right" if dx*bell.runner.gravity.y>0 else "left"
					Input.action_release("right")
					Input.action_release("left")
					if absf(dx)>2: Input.action_press(key)
					var flip := (bell.rung==0 and absf(dx)<8 and bell.runner.gravity.y>0) or (bell.rung==1 and bell.runner.gravity.y<0) or (bell.rung==2 and bell.runner.gravity.y>0)
					if flip and tick>=next_flip:
						Input.action_press("gravity")
						next_flip = tick+10
					await get_tree().physics_frame
					Input.action_release("gravity")
				Input.action_release("left")
				Input.action_release("right")
			1:
				var bout: CrewTable = book.encounter
				await snap("crew-tactics")
				while not bout.done: bout.act(2 if bout.health[2]>0 else 3)
			2:
				var console: CrewTable = book.encounter
				for breaker in [0,2,4]: console.flip(breaker)
			3:
				var maze: ArchiveMaze = book.encounter
				await snap("crew-maze")
				for dir in "RRDDLLDDDDUURRDDRRRRUULLRRDDRRRRRRUUUUUU":
					maze.move_cell({"R":Vector2i.RIGHT,"L":Vector2i.LEFT,"U":Vector2i.UP,"D":Vector2i.DOWN}[dir])
				check(Profile.secrets.has("ariadne"),"Maze field note missing")
			4:
				var race: GrovePursuit = book.encounter
				race.elapsed=race.deadline
				await get_tree().physics_frame
				await get_tree().process_frame
				check(not Profile.crew_clears.has("4"),"Timed failure recruited a subject")
				book.start()
				race=book.encounter
				await get_tree().physics_frame
				for point in GrovePursuit.POSTS:
					race.runner.position=point
					await get_tree().physics_frame
				race.runner.position=GrovePursuit.EXIT
			5:
				var ledger: CrewTable=book.encounter
				ledger.verdict(true)
				check(not ledger.done,"Ledger accepted a verdict without testimony")
				for who in ["courier","engineer","seal"]: ledger.interview(who)
				ledger.verdict(true)
			6:
				var duel: GuardianDuel=book.encounter
				check(duel.guest_subject==6,"Crossing duel used the wrong guest")
				duel.rival.take_hit(100,Vector2.RIGHT)
				for tick in 35: await get_tree().physics_frame
		for frame in 3: await get_tree().physics_frame
		check(book.screen=="report" and Profile.crew_clears.has(str(i)), "Missing crew clear %d"%i)
		check(Profile.can_select(i), "Crew subject still locked %d"%i)
	var points_before:=Profile.points
	Profile.complete_story(6)
	check(Profile.points==points_before,"Repeated crew reward")
	book.catalog()
	await snap("crew-log")
	book.back()
	app.title()

# Run without --fixed-fps to measure actual presentation intervals on this display.
func profile_arena() -> void:
	app.begin_duel(7)
	var arena:GuardianDuel=app.ui.get_child(0)
	Profile.settings.replay=true
	Profile.settings.motion=true
	arena.combat.training=true
	arena.combat.partner=1
	arena.rival.hp=1000
	arena.rival.maximum=1000
	await ticks(30)
	var samples:Array[float]=[]
	var last:=Time.get_ticks_usec()
	for frame in 300:
		if frame%30==0:
			arena.combat.overdrive=100
			arena.combat.ultimate_index=int(frame/30)%5
			arena.combat.unleash()
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		samples.append((now-last)/1000.)
		last=now
	samples.sort()
	print("Rendered combat: 300 frames, median %.2f ms, p95 %.2f ms, max %.2f ms"%[samples[150],samples[284],samples.back()])
	arena.rival.position=Vector2(647,190)
	await ticks(32)
	check(arena.over and arena.replay_elapsed>=0,"Ring-out did not start the optional replay")
	await snap("ring-out-replay")
	await ticks(62)
	check(app.mode=="op_result","Replay did not return to duel results")

func duo_checks() -> void:
	var before:=Profile.points
	app.combat_lab()
	app.duo_sparring()
	var arena:GuardianDuel=app.ui.get_child(0)
	await ticks(2)
	var partner:int=arena.combat.partner
	Input.action_press("up")
	Input.action_press("assist_call")
	await ticks(2)
	Input.action_release("assist_call")
	Input.action_release("up")
	check(arena.combat.active_subject==partner,"Tag did not equip the selected partner")
	arena.combat.assist_wait=0
	arena.fighter.position=arena.rival.position-Vector2(40,0)
	var hp:=arena.rival.hp
	await ticks(12)
	check(arena.rival.hp<hp,"AI assist missed the first guardian")
	arena.rival.take_hit(100,Vector2.UP)
	await ticks(45)
	check(app.mode=="sparring" and not arena.over,"First KO ended a duo match")
	arena.rival.take_hit(100,Vector2.RIGHT)
	await ticks(36)
	check(app.mode=="sparring_report" and before==Profile.points,"Duo simulation result or reward isolation failed")
	app.title()
