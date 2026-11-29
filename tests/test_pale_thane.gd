extends GutTest

const F = preload("res://tests/boss_fixture.gd")
const THANE := "pale_thane_1"


func _fortress(spell: SpellData = null) -> BattleSetup:
	var thane := PaleThane.new()
	var skel := Skeleton.new()
	var enemies: Array[EnemyData] = [thane, skel]
	var positions: Array[Vector2i] = [thane.boss_position(), Vector2i(0, 6)]
	var obstacles: Array[ObstacleData] = []
	var obstacle_positions: Array[Vector2i] = []
	for pair: Array in thane.fixed_obstacles(F.rng()):
		obstacles.append(pair[0])
		obstacle_positions.append(pair[1])
	return F.setup(enemies, positions, spell, obstacles, obstacle_positions)


func _gaze_state(setup: BattleSetup) -> BattleState:
	var state := F.state(setup)
	F.es(state, THANE).phase = 2
	return state


func _gaze(state: BattleState, setup: BattleSetup, target: int) -> BattleState:
	return MonsterActionGlacialGaze.new().execute(state, setup, THANE, target)


func test_tundra_boss_is_the_thane() -> void:
	assert_eq(BiomesData.get_by_name("Tundra").boss, PaleThane)


func test_walls_hide_the_thane() -> void:
	var setup := _fortress()
	var state := F.state(setup)
	assert_false(setup.has_line_of_sight(Vector2i(3, 2), state))
	assert_false(setup.has_line_of_sight(Vector2i(3, 3), state))


func test_fire_melts_an_ice_wall_into_puddles() -> void:
	var setup := _fortress(SpellEmber.create())
	var result := ActionZapWand.new(0, Vector2i(1, 2)).apply(F.state(setup), setup).state
	assert_false(result.obstacles.has("rime_wall_1"))
	assert_eq(result.get_cell(Vector2i(1, 2)).ground, GroundType.Type.PUDDLE)
	assert_eq(result.get_cell(Vector2i(2, 2)).ground, GroundType.Type.PUDDLE)


func test_other_spells_only_chip_ice_walls() -> void:
	var setup := _fortress(F.strike(10))
	var result := ActionZapWand.new(0, Vector2i(1, 2)).apply(F.state(setup), setup).state
	assert_eq((result.obstacles["rime_wall_1"] as ObstacleState).combatant.hp, 80)


func test_walls_regrow_on_odd_rounds_in_phase_one() -> void:
	var setup := _fortress()
	var state := F.state(setup)
	state.obstacles.erase("rime_wall_1")
	state.round = 2
	setup.enemies[0].on_round_start(state, setup, F.rng())
	assert_false(state.obstacles.has("rime_wall_1"))
	state.round = 3
	setup.enemies[0].on_round_start(state, setup, F.rng())
	assert_true(state.obstacles.has("rime_wall_1"))


func test_phase_two_shatters_walls_and_stops_regrowth() -> void:
	var setup := _fortress(F.strike(500))
	var state := F.state(setup)
	var line := SpellLine.create()
	setup.wands[0].get_tip_slot().spell = line
	(state.mages[0] as MageState).slot_charges["tip"] = line.mana_cost
	# A vertical line clicked on the open cell above him reaches him around the walls.
	state = ActionZapWand.new(0, Vector2i(3, 1)).apply(state, setup).state
	assert_eq(F.es(state, THANE).phase, 2)
	assert_false(state.obstacles.has("rime_wall_1") or state.obstacles.has("rime_wall_2"))
	state.round = 3
	setup.enemies[0].on_round_start(state, setup, F.rng())
	assert_false(state.obstacles.has("rime_wall_1"))


func test_skeletons_rise_each_round() -> void:
	var setup := _fortress()
	var state := F.state(setup)
	state.kill_enemy("skeleton_1", setup)
	setup.enemies[0].on_round_start(state, setup, F.rng())
	assert_true(state.enemies.has("skeleton_1"))
	assert_eq(F.hp(state, "skeleton_1"), Skeleton.new().max_hp)


func test_gaze_freezes_the_mage_for_its_next_turn() -> void:
	var setup := _fortress()
	var state := _gaze(_gaze_state(setup), setup, 0)
	assert_eq(MonsterActionGlacialGaze.frozen_stacks(state, 0), MonsterActionGlacialGaze.FROZEN_STACKS)


func test_same_mage_two_rounds_in_a_row_is_encased() -> void:
	var setup := _fortress()
	var state := _gaze(_gaze_state(setup), setup, 0)
	state.round += 1
	(state.mages[0] as MageState).combatant.statuses.clear()
	state = _gaze(state, setup, 0)
	assert_eq(MonsterActionGlacialGaze.frozen_stacks(state, 0), MonsterActionGlacialGaze.ENCASED_STACKS)


func test_no_second_frozen_mage_while_one_stays_frozen() -> void:
	var setup := _fortress()
	var state := _gaze_state(setup)
	state.add_mage_status(1, StatusFrozen.new(2))
	state = _gaze(state, setup, 0)
	assert_eq(MonsterActionGlacialGaze.frozen_stacks(state, 0), 0)


func test_fire_on_the_mage_cancels_the_freeze() -> void:
	var setup := _fortress()
	var state := _gaze_state(setup)
	state.add_mage_status(0, StatusFire.new(3))
	state = _gaze(state, setup, 0)
	assert_eq(MonsterActionGlacialGaze.frozen_stacks(state, 0), 0)


func test_full_shield_blocks_the_freeze() -> void:
	var setup := _fortress()
	var state := _gaze_state(setup)
	(state.mages[0] as MageState).combatant.shield = 10
	state = _gaze(state, setup, 0)
	assert_eq(MonsterActionGlacialGaze.frozen_stacks(state, 0), 0)


func test_frozen_mage_skips_its_next_turn_after_end_turn() -> void:
	var setup := _fortress()
	var state := _gaze_state(setup)
	F.es(state, THANE).intent = {"action_index": 1, "target": 0}
	F.es(state, "skeleton_1").intent = {}
	state = ActionEndTurn.new(1).apply(state, setup).state
	assert_true(F.mage_has(state, 0, StatusFrozen))
