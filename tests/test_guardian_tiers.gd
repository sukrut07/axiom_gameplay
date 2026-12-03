extends GutTest

var assist: bool

func before_each() -> void:
	assist = Profile.settings.assist
	Profile.settings.assist = false

func after_each() -> void:
	Profile.settings.assist = assist

func test_attack_tiers_change_at_realm_boundaries() -> void:
	var enemy := Sentinel.new()
	add_child_autofree(enemy)
	for i in 8:
		enemy.realm=i
		assert_eq(enemy.difficulty,int(i/3))
	Profile.settings.assist=true
	assert_eq(enemy.difficulty,1)

func test_high_tier_marks_previous_location_and_rewind_cancels_it() -> void:
	var room:=Node2D.new()
	add_child_autofree(room)
	var subject:=Subject.new()
	room.add_child(subject)
	subject.position=Vector2(130,100)
	var enemy:=Sentinel.new()
	enemy.target=subject
	enemy.realm=7
	enemy.boss=true
	room.add_child(enemy)
	enemy.position=Vector2(10,100)
	enemy.windup=true
	enemy.timer=0
	enemy.attacks=1
	enemy._physics_process(.016)
	assert_gt(enemy.echo_delay,0.)
	assert_eq(enemy.echo_at,subject.position)
	subject.position+=Vector2(80,0)
	assert_ne(enemy.echo_at,subject.position)
	enemy.history.assign([Vector2.ZERO,Vector2.ONE,Vector2.RIGHT])
	enemy.rewind()
	assert_eq(enemy.echo_delay,0.)
