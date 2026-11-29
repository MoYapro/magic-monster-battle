extends GutTest

const F = preload("res://tests/boss_fixture.gd")
const TOAD := "plague_toad_1"


func _setup(mobs: Array[EnemyData] = [], spell: SpellData = null) -> BattleSetup:
	var toad := PlagueToad.new()
	var enemies: Array[EnemyData] = [toad]
	var positions: Array[Vector2i] = [toad.boss_position()]
	for i in mobs.size():
		enemies.append(mobs[i])
		positions.append(Vector2i(0, i))
	var obstacles: Array[ObstacleData] = []
	var obstacle_positions: Array[Vector2i] = []
	for pair: Array in toad.fixed_obstacles(F.rng()):
		obstacles.append(pair[0])
		obstacle_positions.append(pair[1])
	return F.setup(enemies, positions, spell, obstacles, obstacle_positions)


func _toad(setup: BattleSetup) -> PlagueToad:
	return setup.enemies[0] as PlagueToad


func test_swamp_boss_is_the_toad() -> void:
	assert_eq(BiomesData.get_by_name("Swamp").boss, PlagueToad)
	assert_eq(PlagueToad.new().grid_size, Vector2i(2, 2))
	assert_eq(Tadpole.new().grid_size, Vector2i(1, 1))


func test_lays_a_tadpole_in_a_puddle() -> void:
	var setup := _setup()
	var state := F.state(setup)
	state.get_cell(Vector2i(0, 6)).ground = GroundType.Type.PUDDLE
	_toad(setup).lay_tadpole(state, setup, F.rng())
	assert_eq(setup.get_occupant_at(Vector2i(0, 6), state), "tadpole_1")


func test_tadpole_grows_into_a_shambler_after_two_rounds() -> void:
	var t := Tadpole.new()
	var setup := _setup([t] as Array[EnemyData])
	var state := F.state(setup)
	F.es(state, "tadpole_1").memory["born"] = 1
	state.round = 2
	Tadpole.grow_all(state, setup)
	assert_true(state.enemies.has("tadpole_1"))
	state.round = 3
	Tadpole.grow_all(state, setup)
	assert_false(state.enemies.has("tadpole_1"))
	var grown := setup.get_enemy(setup.get_occupant_at(Vector2i(0, 0), state))
	assert_true(grown is BogShambler)


func test_submerges_on_even_rounds_while_a_mudpit_exists() -> void:
	var setup := _setup()
	var state := F.state(setup)
	state.round = 2
	_toad(setup).on_round_start(state, setup, F.rng())
	assert_true(BossRules.is_untargetable(state, TOAD))


func test_cannot_submerge_without_mudpits() -> void:
	var setup := _setup()
	var state := F.state(setup)
	state.obstacles.clear()
	state.round = 2
	_toad(setup).on_round_start(state, setup, F.rng())
	assert_false(BossRules.is_untargetable(state, TOAD))


func test_destroying_the_last_mudpit_forces_it_up() -> void:
	var setup := _setup([] as Array[EnemyData], F.strike(20))
	var state := F.state(setup)
	state.add_enemy_status(TOAD, StatusUntargetable.new(1, Mudpit.SUBMERGED))
	state.destroy_obstacle("toad_mudpit_1", setup)
	assert_true(BossRules.is_untargetable(state, TOAD))
	state = ActionZapWand.new(0, Vector2i(1, 5)).apply(state, setup).state
	assert_false(state.obstacles.has("toad_mudpit_2"))
	assert_false(BossRules.is_untargetable(state, TOAD))


func test_swallows_a_weakened_ally_to_heal() -> void:
	var s := BogShambler.new()
	var setup := _setup([s] as Array[EnemyData])
	var state := F.state(setup)
	F.set_hp(state, TOAD, 500)
	F.set_hp(state, "bog_shambler_1", 30)
	_toad(setup).swallow_weakest(state, setup)
	assert_false(state.enemies.has("bog_shambler_1"))
	assert_eq(F.hp(state, TOAD), 500 + s.max_hp)


func test_healthy_allies_are_not_swallowed() -> void:
	var setup := _setup([BogShambler.new()] as Array[EnemyData])
	var state := F.state(setup)
	_toad(setup).swallow_weakest(state, setup)
	assert_true(state.enemies.has("bog_shambler_1"))


func test_phase_two_taints_a_wand_slot() -> void:
	var setup := _setup()
	var state := F.state(setup)
	F.es(state, TOAD).phase = 2
	_toad(setup).on_round_start(state, setup, F.rng())
	var tainted := 0
	for ms: MageState in state.mages:
		for b: SlotBlocker in ms.slot_blockers.values():
			if b.kind == SlotBlocker.TAINTED:
				tainted += b.stacks
	assert_eq(tainted, PlagueToad.TAINT_STACKS)
	assert_false(BossRules.is_untargetable(state, TOAD))
