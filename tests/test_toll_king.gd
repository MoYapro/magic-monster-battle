extends GutTest

const F = preload("res://tests/boss_fixture.gd")
const KING := "toll_king_1"


func _setup() -> BattleSetup:
	var king := TollKing.new()
	var enemies: Array[EnemyData] = [king]
	var positions: Array[Vector2i] = [king.boss_position()]
	for pair: Array in king.fixed_mobs(F.rng()):
		enemies.append(pair[0])
		positions.append(pair[1])
	var obstacles: Array[ObstacleData] = []
	var obstacle_positions: Array[Vector2i] = []
	for pair: Array in king.fixed_obstacles(F.rng()):
		obstacles.append(pair[0])
		obstacle_positions.append(pair[1])
	return F.setup(enemies, positions, null, obstacles, obstacle_positions)


func _king(setup: BattleSetup) -> TollKing:
	return setup.enemies[0] as TollKing


func _rocks(state: BattleState) -> Array:
	return state.obstacles.keys().filter(func(k: String) -> bool: return k.begins_with(TollKing.ROCK_PREFIX))


func test_mountain_boss_is_the_toll_king() -> void:
	assert_eq(BiomesData.get_by_name("Mountain").boss, TollKing)
	assert_eq(TollKing.new().grid_size, Vector2i(2, 2))


func test_arbalesters_start_behind_boulders() -> void:
	var setup := _setup()
	var state := F.state(setup)
	assert_eq(setup.get_occupant_at(Vector2i(3, 0), state), "crag_arbalester_1")
	assert_false(setup.has_line_of_sight(Vector2i(3, 0), state))
	assert_false(setup.has_line_of_sight(Vector2i(3, 6), state))


func test_compose_boss_uses_the_fixed_layout() -> void:
	var c := BattleComposer.compose_boss(BiomesData.get_by_name("Mountain"), F.rng())
	var ids: Array = (c["enemies"] as Array).map(func(e: EnemyData) -> String: return e.id)
	assert_has(ids, "crag_arbalester_1")
	assert_has(ids, "war_drummer_1")


func test_rocks_fall_into_one_front_column_every_two_rounds() -> void:
	var setup := _setup()
	var state := F.state(setup)
	state.round = 2
	_king(setup).on_round_start(state, setup, F.rng())
	assert_eq(_rocks(state).size(), 0)
	state.round = 3
	_king(setup).on_round_start(state, setup, F.rng())
	var rocks := _rocks(state)
	assert_eq(rocks.size(), TollKing.ROCKS_PER_FALL)
	var cols := {}
	for rock_id: String in rocks:
		assert_true(setup.get_obstacle(rock_id).is_blocking)
		cols[setup.get_obstacle_pos_by_id(rock_id, state).x] = true
	assert_eq(cols.size(), 1)
	assert_true(TollKing.FALL_COLUMNS.has(cols.keys()[0]))


func test_no_rockfall_in_phase_two() -> void:
	var setup := _setup()
	var state := F.state(setup)
	F.es(state, KING).phase = 2
	state.round = 3
	_king(setup).on_round_start(state, setup, F.rng())
	assert_eq(_rocks(state).size(), 0)


func _spent(state: BattleState, amounts: Array) -> void:
	for i in amounts.size():
		(state.mages[i] as MageState).mana_spent = amounts[i]


func test_toll_payers_are_the_biggest_spenders() -> void:
	var state := F.state(_setup())
	_spent(state, [2, 4, 1])
	assert_eq(TollKing.toll_payers(state), [1] as Array[int])
	_spent(state, [4, 4, 1])
	assert_eq(TollKing.toll_payers(state), [0, 1] as Array[int])
	_spent(state, [0, 0, 0])
	assert_true(TollKing.toll_payers(state).is_empty())


func test_phase_two_toll_is_collected_at_end_of_round() -> void:
	var setup := _setup()
	var state := F.state(setup)
	F.es(state, KING).phase = 2
	for id: String in state.enemies:
		F.es(state, id).intent = {}
	_spent(state, [1, 3, 2])
	state = ActionEndTurn.new(1).apply(state, setup).state
	assert_eq((state.mages[1] as MageState).combatant.hp, 27)
	assert_eq((state.mages[0] as MageState).combatant.hp, 30)


func test_no_toll_in_phase_one() -> void:
	var setup := _setup()
	var state := F.state(setup)
	_spent(state, [1, 3, 2])
	_king(setup).on_round_end(state, setup, F.rng())
	assert_eq((state.mages[1] as MageState).combatant.hp, 30)
