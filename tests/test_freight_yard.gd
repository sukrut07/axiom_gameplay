extends GutTest

var yard: FreightYard

func before_each() -> void:
	yard = FreightYard.new()
	add_child_autofree(yard)
	yard.set_physics_process(false)

# Drive the same input actions used by the keyboard and gamepad.
func walk_to(target: Vector2) -> void:
	for tick in 600:
		var offset := target - yard.pilot
		if offset.length() < 0.07:
			return
		var screen_axis := Vector2(offset.x - offset.y, offset.x + offset.y).normalized()
		for action in ["left", "right", "up", "down"]:
			Input.action_release(action)
		Input.action_press("right" if screen_axis.x >= 0 else "left",absf(screen_axis.x))
		Input.action_press("down" if screen_axis.y >= 0 else "up",absf(screen_axis.y))
		yard._physics_process(1.0/60)
	fail_test("Could not walk to %s from %s" % [target, yard.pilot])

func after_each() -> void:
	for action in ["left", "right", "up", "down"]:
		Input.action_release(action)

func test_rescue_crosses_bridges_with_engineer() -> void:
	watch_signals(yard)
	yard.interact()
	assert_eq(yard.stage, 0)
	assert_false(yard.walkable(Vector2(4,2)))
	walk_to(yard.BREAKER)
	yard.interact()
	assert_eq(yard.stage, 1)
	assert_false(yard.walkable(Vector2(4,3)))
	walk_to(Vector2(7,2))
	walk_to(yard.ENGINEER)
	yard.interact()
	assert_eq(yard.stage, 2)
	walk_to(Vector2(7,6))
	walk_to(Vector2(1,6))
	walk_to(yard.DOCK)
	yard.interact()
	assert_signal_emitted_with_parameters(yard, "completed", [true])

func test_truck_damage_has_recovery_and_ends_operation_once() -> void:
	watch_signals(yard)
	yard.pilot = yard.truck_cell()
	yard._physics_process(.01)
	yard._physics_process(.01)
	assert_eq(yard.health, 2)
	for hit in 2:
		yard.grace = 0
		yard.pilot = yard.truck_cell()
		yard._physics_process(.01)
	yard.finish(true)
	assert_signal_emitted_with_parameters(yard, "completed", [false])
	assert_signal_emit_count(yard, "completed", 1)

func test_both_vehicles_board_steer_park_and_transport_the_engineer() -> void:
	for i in 2:
		yard.pilot=yard.parking[i]
		yard.toggle_vehicle()
		assert_eq(yard.vehicle,i)
		var start:=yard.pilot
		Input.action_press("right")
		for frame in 12: yard._physics_process(1.0/60)
		Input.action_release("right")
		assert_ne(yard.pilot,start)
		assert_eq(yard.parking[i],yard.pilot)
		yard.toggle_vehicle()
		assert_eq(yard.vehicle,-1)
	yard.stage=2
	yard.partner=yard.pilot
	yard.toggle_vehicle()
	assert_true(yard.passenger)
	await get_tree().process_frame
	yard._physics_process(.01)
	assert_eq(yard.partner,yard.pilot)
	yard.toggle_vehicle()
	assert_false(yard.passenger)

func test_car_cannot_drive_across_an_unpowered_bridge() -> void:
	yard.vehicle=0
	yard.pilot=Vector2(3,2)
	Input.action_press("right")
	Input.action_press("down")
	for i in 90: yard._physics_process(1.0/60)
	assert_lt(yard.pilot.x,3.51)
