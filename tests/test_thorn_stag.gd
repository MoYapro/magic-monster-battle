extends GutTest

const F = preload("res://tests/boss_fixture.gd")
const STAG := "thorn_stag_1"


func _setup(with_tree: bool = true, spell: SpellData = null) -> BattleSetup:
	var stag := ThornStag.new()
	var enemies: Array[EnemyData] = [stag]
	var positions: Array[Vector2i] = [stag.boss_position()]
	var obstacles: Array[ObstacleData] = []
	var obstacle_positions: Array[Vector2i] = []
	if with_tree:
		for pair: Array in stag.fixed_obstacles(F.rng()):
			obstacles.append(pair[0])
			obstacle_positions.append(pair[1])
	return F.setup(enemies, positions, spell, obstacles, obstacle_positions)


func _stag(setup: BattleSetup) -> ThornStag:
	return setup.enemies[0] as ThornStag


func _sprouts(state: BattleState) -> Dictionary:
	return F.es(state, STAG).memory.get("sprouts", {})


func test_forest_boss_is_the_stag() -> void:
	assert_eq(BiomesData.get_by_name("Forest").boss, ThornStag)
	assert_eq(ThornStag.new().grid_size, Vector2i(1, 2))


func test_starts_hidden_behind_a_tree() -> void:
	var setup := _setup()
	assert_false(_stag(setup).is_exposed(F.state(setup), setup))


func test_a_sprout_appears_each_round_in_phase_one() -> void:
	var setup := _setup()
	var state := F.state(setup)
	_stag(setup).on_round_start(state, setup, F.rng())
	assert_eq(_sprouts(state).size(), 1)
	var sprout_id: String = _sprouts(state).keys()[0]
	assert_true(setup.get_obstacle(sprout_id) is Thornbush)


func _plant(setup: BattleSetup, state: BattleState, pos: Vector2i, round: int) -> String:
	var bush := Thornbush.new()
	bush.id = "thicket_sprout_9"
	BossRules.spawn_obstacle(setup, state, bush, pos)
	F.es(state, STAG).memory["sprouts"] = {bush.id: round}
	return bush.id


func test_sprout_grows_into_a_blocking_tree_after_two_rounds() -> void:
	var setup := _setup()
	var state := F.state(setup)
	var sprout := _plant(setup, state, Vector2i(0, 5), 1)
	state.round = 2
	_stag(setup).grow_sprouts(state, setup, F.es(state, STAG))
	assert_true(state.obstacles.has(sprout))
	state.round = 3
	_stag(setup).grow_sprouts(state, setup, F.es(state, STAG))
	assert_false(state.obstacles.has(sprout))
	var tree_id := setup.get_occupant_at(Vector2i(0, 5), state)
	assert_true(setup.get_obstacle(tree_id) is ObstacleTree)


func test_frozen_sprout_stops_growing() -> void:
	var setup := _setup(true, SpellFrost.create())
	var state := F.state(setup)
	var sprout := _plant(setup, state, Vector2i(0, 5), 1)
	(state.mages[0] as MageState).slot_charges["b"] = 3
	state = ActionZapWand.new(0, Vector2i(0, 5)).apply(state, setup).state
	state.round = 3
	_stag(setup).grow_sprouts(state, setup, F.es(state, STAG))
	assert_true(state.obstacles.has(sprout))


func test_exposed_stag_steps_behind_a_tree() -> void:
	var setup := _setup()
	var state := F.state(setup)
	F.es(state, STAG).position = Vector2i(4, 5)  # open rows
	assert_true(_stag(setup).is_exposed(state, setup))
	_stag(setup).take_cover(state, setup)
	assert_false(_stag(setup).is_exposed(state, setup))


func test_without_cover_he_stays_put() -> void:
	var setup := _setup(false)
	var state := F.state(setup)
	_stag(setup).take_cover(state, setup)
	assert_eq(setup.get_enemy_pos(0, state), _stag(setup).boss_position())


func test_phase_two_grows_a_bramble_into_a_wand_each_round() -> void:
	var setup := _setup()
	var state := F.state(setup)
	F.es(state, STAG).phase = 2
	_stag(setup).on_round_start(state, setup, F.rng())
	var brambles := 0
	for ms: MageState in state.mages:
		for b: SlotBlocker in ms.slot_blockers.values():
			brambles += 1 if b.kind == SlotBlocker.BRAMBLE else 0
	assert_eq(brambles, 1)
	assert_eq(_sprouts(state).size(), 0)


func test_glade_has_ponds_and_no_other_puddles() -> void:
	var setup := F.boss_only(ThornStag.new())
	var state := setup.make_initial_state()
	for cell: Vector2i in state.cells:
		var puddle: bool = state.get_cell(cell).ground == GroundType.Type.PUDDLE
		assert_eq(puddle, ThornStag.POND_CELLS.has(cell), str(cell))


func test_burning_stag_wades_into_a_pond_and_the_fire_goes_out() -> void:
	var setup := F.boss_only(ThornStag.new())
	var state := F.state(setup)
	state.add_enemy_status("thorn_stag_1", StatusFire.new(120))
	assert_true((setup.enemies[0] as ThornStag).douse_in_pond(state, setup))
	var es := F.es(state, "thorn_stag_1")
	assert_true(ThornStag.POND_CELLS.has(es.position))
	assert_false(es.combatant.statuses.any(func(s: StatusData) -> bool: return s is StatusFire))
	assert_true(es.combatant.statuses.any(func(s: StatusData) -> bool: return s is StatusWet))


func test_stag_that_is_not_burning_stays_out_of_the_pond() -> void:
	var setup := F.boss_only(ThornStag.new())
	var state := F.state(setup)
	assert_false((setup.enemies[0] as ThornStag).douse_in_pond(state, setup))
