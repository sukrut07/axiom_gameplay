extends GutTest

func test_knockout_opportunity_and_lone_survivor_change_orders() -> void:
	var focused:=RoofOrders.choose([2,8,7,8],[3,0],[.1,.1])
	assert_eq(focused[0],0)
	assert_eq(RoofOrders.choose([0,4,4,3],[3,2],[.1,.7]),[1,1])
	assert_eq(RoofOrders.choose([4,0,4,3],[3,2],[.1,.7]),[0,0])

func test_past_cover_changes_which_fighter_faces_the_stronger_attack() -> void:
	var left:=RoofOrders.choose([8,8,7,8],[3,2],[.9,.1])
	var right:=RoofOrders.choose([8,8,7,8],[3,2],[.1,.9])
	assert_ne(left,right)
	assert_eq(left[0],1)
	assert_eq(right[0],0)

func test_announced_orders_hold_and_both_allies_can_cover() -> void:
	var table:=CrewTable.new()
	add_child_autofree(table)
	var initial:=table.orders.duplicate()
	table.act(-1)
	assert_eq(table.orders,initial)
	table.act(-2)
	assert_eq(table.health,[9,8,7,8])
	assert_eq(table.round_no,1)
	# The table replaces its controls on each action using queue_free.
	await get_tree().process_frame
	await get_tree().process_frame

func test_forecasts_are_independent_and_survive_a_save() -> void:
	var original_visits:=Profile.visits
	var original_path:=Profile.save_path
	Profile.visits={}
	Profile.save_path="user://roof-orders-unit.cfg"
	for i in 5: assert_eq(Profile.next_forecast("roof"),i%4)
	assert_eq(Profile.next_forecast("yard"),0)
	var save:=ConfigFile.new()
	assert_eq(save.load(Profile.save_path),OK)
	assert_eq(save.get_value("run","visits"),{"roof":5,"yard":1})
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Profile.save_path+suffix))
	Profile.visits=original_visits
	Profile.save_path=original_path
