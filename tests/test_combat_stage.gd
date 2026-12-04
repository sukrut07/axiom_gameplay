extends GutTest

var room: Node2D
var actor: Subject
var enemy: Sentinel
var stage

func before_each() -> void:
	room=Node2D.new()
	add_child_autofree(room)
	actor=Subject.new()
	room.add_child(actor)
	enemy=Sentinel.new()
	enemy.target=actor
	enemy.boss=true
	enemy.position=Vector2(52,0)
	room.add_child(enemy)
	stage=preload("res://scenes/combat/combat_stage.tscn").instantiate()
	stage.actor=actor
	stage.foes.append(enemy)
	stage.training=true
	stage.partner=1
	room.add_child(stage)
	room.process_mode=Node.PROCESS_MODE_DISABLED

func test_specials_hit_the_target_and_consume_energy() -> void:
	for i in stage.RULES.moves.size():
		stage.selected=i
		var move: String=stage.move_data().name
		actor.energy=100
		enemy.hp=100
		stage.cooldown=0
		assert_true(stage.activate(),move)
		assert_lt(actor.energy,100.,move)
		assert_false(stage.activate(),move+" cooldown")
		if move=="Reality Shield":
			assert_true(stage.absorb(enemy.position,3))
		for tick in 85: stage.update_payloads(1./60)
		assert_lt(enemy.hp,100,move+" damage")
		assert_true(stage.fields.is_empty() and stage.projectiles.is_empty(),move+" cleanup")

func test_ultimates_connect() -> void:
	for i in stage.ULTIMATES.size():
		stage.ultimate_index=i
		stage.overdrive=100
		enemy.hp=100
		assert_true(stage.unleash(),stage.ULTIMATES[i])
		for tick in 85: stage.update_payloads(1./60)
		assert_lt(enemy.hp,100,stage.ULTIMATES[i])
		assert_lt(stage.overdrive,100.)
		assert_false(stage.unleash())

func test_hit_sequences_and_expiry() -> void:
	for moves in [["Strike","Dimensional Slash","Rift Cutter"],["Assist launcher","Heavy slash","Relay Hammer"],["Temporal Bomb","Hyper Beam","Time Fracture"],["Strike","Heavy slash","Crosscut"],["Air slash","Ground slam","Meteor Driver"],["Dimensional Slash","Chain Lightning","Arc Relay"]]:
		enemy.hp=50
		stage.melee_hit(enemy,1,Vector2.RIGHT,moves[0])
		stage.damage(enemy,2,Vector2.RIGHT,moves[1])
		assert_eq(stage.combo_label,moves[2])
		assert_eq(enemy.hp,45)
		stage.clear_chain()
		stage.melee_hit(enemy,1,Vector2.RIGHT,moves[0])
		stage.clock+=5
		stage.damage(enemy,2,Vector2.RIGHT,moves[1])
		assert_eq(enemy.hp,42)
		assert_eq(stage.combo_label,"")

func test_charge_input_clash_and_knockout() -> void:
	enemy.hp=6
	stage.prepare_enemy_beam(enemy)
	Input.action_press("special")
	stage._physics_process(.65)
	Input.action_release("special")
	stage._physics_process(.016)
	assert_gt(stage.clash,0.)
	var hp:=enemy.hp
	stage.dominance=.8
	stage.update_enemy_beam(3)
	assert_eq(stage.shots_won,1)
	assert_lt(enemy.hp,hp)
	assert_true(enemy.dying)
	assert_string_contains(stage.banner,"K.O.")
	stage.reset_moves()
	assert_false(stage.grade.visible)
	assert_eq(stage.chain_count,0)

func test_obstruction_blocks_beam_and_slash() -> void:
	var wall:=StaticBody2D.new()
	wall.process_mode=Node.PROCESS_MODE_ALWAYS
	var shape:=RectangleShape2D.new()
	shape.size=Vector2(8,80)
	var collider:=CollisionShape2D.new()
	collider.shape=shape
	wall.add_child(collider)
	wall.position=Vector2(26,0)
	room.add_child(wall)
	await get_tree().physics_frame
	await get_tree().physics_frame
	enemy.hp=20
	actor.energy=100
	stage.fire_beam(1)
	stage.shot(actor.position,Vector2.RIGHT,"Dimensional Slash",2)
	for tick in 30: stage.update_payloads(1./60)
	assert_eq(enemy.hp,20)
	assert_lt(stage.beam_end.x,enemy.position.x)
	assert_true(stage.projectiles.is_empty())

func test_release_after_controller_chord_does_not_cast_selected_move() -> void:
	await get_tree().process_frame
	var was_gamepad:=Profile.gamepad
	Profile.gamepad=true
	Input.action_press("special")
	Input.action_press("dash")
	stage._physics_process(.016)
	assert_eq(stage.selected,1)
	Input.action_release("dash")
	Input.action_release("special")
	stage._physics_process(.016)
	assert_eq(actor.energy,100.)
	assert_true(stage.projectiles.is_empty())
	Profile.gamepad=was_gamepad
	await get_tree().physics_frame
	await get_tree().process_frame

func test_same_frame_knockouts_and_dying_target_score_once() -> void:
	var second:=Sentinel.new()
	second.target=actor
	second.position=Vector2(75,0)
	room.add_child(second)
	stage.foes.append(second)
	stage.track(second)
	watch_signals(stage)
	enemy.hp=1
	second.hp=1
	stage.line_hits(actor.position,Vector2(100,0),6,"Hyper Beam")
	stage.line_hits(actor.position,Vector2(100,0),6,"Hyper Beam")
	assert_true(enemy.dying and second.dying)
	assert_eq(stage.banner,"DOUBLE K.O.")
	assert_signal_emit_count(stage,"scored",2)

func test_parry_shield_and_death_clear_active_effects() -> void:
	var start_hp:=actor.health
	actor.parry_time=.26
	actor.hurt(enemy.position)
	assert_eq(actor.health,start_hp)
	assert_eq(stage.banner,"PERFECT PARRY")
	assert_gt(enemy.slow_time,0.)
	stage.shield_time=2
	actor.hurt(enemy.position)
	assert_eq(actor.health,start_hp)
	assert_eq(stage.absorbed,1)
	stage.unleash()
	stage.shot(actor.position,Vector2.RIGHT,"Portal Cannon",2)
	actor.die()
	assert_true(stage.marks.is_empty() and stage.projectiles.is_empty())
	assert_eq(stage.shield_time,0.)
	assert_eq(stage.charge,-1.)
	assert_false(stage.grade.visible)

func test_each_subject_tags_and_can_swing_with_their_own_frames() -> void:
	for i in Campaign.ACTORS.size():
		stage.partner=i
		stage.active_subject=(i+1)%Campaign.ACTORS.size()
		stage.assist_wait=0
		assert_true(stage.tag_partner(),Campaign.ACTORS[i])
		actor.attack_time=0
		actor.begin_attack()
		assert_gt(actor.art.sprite_frames.get_frame_count(actor.art.animation),0)
