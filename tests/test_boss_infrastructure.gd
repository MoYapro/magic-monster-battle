extends GutTest


class TestBoss extends BossData:
	func _init() -> void:
		super("boss_1", "Test Boss", 100, Vector2i(1, 1), Color.RED)
		action_pool = [MonsterActionAttack.new("One", 1), MonsterActionAttack.new("Two", 2)]
		phase_actions = {1: [0], 2: [1]}

	func on_phase_change(state: BattleState, _setup: BattleSetup, phase: int, _rng: RandomNumberGenerator) -> void:
		(state.enemies[id] as EnemyState).memory["changed_to"] = phase

	func on_round_end(state: BattleState, _setup: BattleSetup, _rng: RandomNumberGenerator) -> void:
		var m := (state.enemies[id] as EnemyState).memory
		m["ends"] = m.get("ends", 0) + 1

	func on_round_start(state: BattleState, _setup: BattleSetup, _rng: RandomNumberGenerator) -> void:
		var m := (state.enemies[id] as EnemyState).memory
		m["starts"] = m.get("starts", 0) + 1


func _strike(dmg: int = 60, tags: Array[String] = []) -> SpellData:
	var s := SpellData.new("Strike", "S", tags, Color.WHITE, [], "", dmg, 1)
	s.spell_id = "strike"
	return s


func _setup(enemies: Array[EnemyData], positions: Array[Vector2i], spell: SpellData) -> BattleSetup:
	var body := SpellSlotData.new("b", 0, 0, "tip")
	body.spell = spell
	var tip := SpellSlotData.new("tip", 1, 0)
	var mages: Array[MageData] = [MageData.new("A", 30)]
	var wands: Array[WandData] = [WandData.new([body, tip])]
	return BattleSetup.new(enemies, positions, mages, wands, 10)


func _state(setup: BattleSetup) -> BattleState:
	var s := BattleState.new()
	for e: EnemyData in setup.enemies:
		var es := EnemyState.new()
		es.combatant.hp = e.max_hp
		s.enemies[e.id] = es
	for o: ObstacleData in setup.obstacles:
		var os := ObstacleState.new()
		os.combatant.hp = o.max_hp
		s.obstacles[o.id] = os
	var ms := MageState.new()
	ms.combatant.hp = 30
	ms.slot_charges = {"b": 1, "tip": 1}
	s.mages.append(ms)
	s.mana = 10
	return s


func _boss_setup(spell: SpellData = null, extra: Array[EnemyData] = []) -> BattleSetup:
	var enemies: Array[EnemyData] = [TestBoss.new()]
	var positions: Array[Vector2i] = [Vector2i(2, 0)]
	for i in extra.size():
		enemies.append(extra[i])
		positions.append(Vector2i(i, 3))
	return _setup(enemies, positions, spell if spell != null else _strike())


func _hp(state: BattleState, id: String) -> int:
	return (state.enemies[id] as EnemyState).combatant.hp


# --- phases ---

func test_phase_two_starts_at_half_hp() -> void:
	assert_eq(BossData.phase_for(51, 100), 1)
	assert_eq(BossData.phase_for(50, 100), 2)


func test_zap_below_half_switches_phase_and_calls_hook() -> void:
	var setup := _boss_setup()
	var result := ActionZapWand.new(0, Vector2i(2, 0)).apply(_state(setup), setup).state
	var es := result.enemies["boss_1"] as EnemyState
	assert_eq(es.phase, 2)
	assert_eq(es.memory.get("changed_to", 0), 2)


func test_small_hit_keeps_phase_one() -> void:
	var setup := _boss_setup(_strike(10))
	var result := ActionZapWand.new(0, Vector2i(2, 0)).apply(_state(setup), setup).state
	assert_eq((result.enemies["boss_1"] as EnemyState).phase, 1)


func test_boss_picks_only_actions_of_its_phase() -> void:
	var setup := _boss_setup()
	var state := _state(setup)
	var rng := RandomNumberGenerator.new()
	for _i in 5:
		assert_eq(setup.enemies[0].pick_action_index(state, setup, rng), 0)
	(state.enemies["boss_1"] as EnemyState).phase = 2
	for _i in 5:
		assert_eq(setup.enemies[0].pick_action_index(state, setup, rng), 1)


func test_end_turn_runs_round_hooks_and_counts_rounds() -> void:
	var setup := _boss_setup()
	var result := ActionEndTurn.new(1).apply(_state(setup), setup).state
	var m := (result.enemies["boss_1"] as EnemyState).memory
	assert_eq(m.get("ends", 0), 1)
	assert_eq(m.get("starts", 0), 1)
	assert_eq(result.round, 2)


func test_boss_death_routs_its_host() -> void:
	var setup := _boss_setup(_strike(999), [Goblin.new()])
	var result := ActionZapWand.new(0, Vector2i(2, 0)).apply(_state(setup), setup).state
	assert_true(result.enemies.is_empty())


# --- untargetable ---

func _hide(state: BattleState, id: String) -> void:
	state.add_enemy_status(id, StatusUntargetable.new(1, "SUBMERGED"))


func test_untargetable_cell_cannot_be_targeted() -> void:
	var setup := _boss_setup()
	var state := _state(setup)
	_hide(state, "boss_1")
	assert_false(setup.has_line_of_sight(Vector2i(2, 0), state))


func test_untargetable_monster_does_not_block_sight() -> void:
	var setup := _boss_setup()
	var state := _state(setup)
	_hide(state, "boss_1")
	assert_true(setup.has_line_of_sight(Vector2i(3, 0), state))


func test_pattern_hits_skip_untargetable_monsters() -> void:
	var line := SpellLine.create()
	var setup := _boss_setup(_strike(10), [Goblin.new()])
	setup.wands[0].get_tip_slot().spell = line
	var state := _state(setup)
	(state.mages[0] as MageState).slot_charges["tip"] = line.mana_cost
	_hide(state, "boss_1")
	var result := ActionZapWand.new(0, Vector2i(2, 1)).apply(state, setup).state
	assert_eq(_hp(result, "boss_1"), 100)


func test_untargetable_wears_off_after_its_rounds() -> void:
	var setup := _boss_setup()
	var state := _state(setup)
	_hide(state, "boss_1")
	var result := ActionEndTurn.new(1).apply(state, setup).state
	assert_false(BossRules.is_untargetable(result, "boss_1"))


# --- fire immunity ---

func _immune() -> EnemyData:
	var e := EnemyData.new("imp_1", "Imp", 40, Vector2i(1, 1), Color.RED)
	e.traits = [MonsterTraitFireImmunity.new()]
	return e


func test_fire_spells_do_nothing_to_fire_immune() -> void:
	var enemies: Array[EnemyData] = [_immune()]
	var positions: Array[Vector2i] = [Vector2i(0, 0)]
	var setup := _setup(enemies, positions, SpellEmber.create())
	var result := ActionZapWand.new(0, Vector2i(0, 0)).apply(_state(setup), setup).state
	assert_eq(_hp(result, "imp_1"), 40)
	assert_eq((result.enemies["imp_1"] as EnemyState).combatant.statuses.size(), 0)


func test_other_spells_still_hurt_fire_immune() -> void:
	var enemies: Array[EnemyData] = [_immune()]
	var positions: Array[Vector2i] = [Vector2i(0, 0)]
	var setup := _setup(enemies, positions, _strike(5))
	var result := ActionZapWand.new(0, Vector2i(0, 0)).apply(_state(setup), setup).state
	assert_eq(_hp(result, "imp_1"), 35)


# --- spawning ---

func test_spawned_obstacle_blocks_and_gets_unique_id() -> void:
	var setup := _boss_setup()
	var state := _state(setup)
	var cells: Array[Vector2i] = [Vector2i(1, 0)]
	var rng := RandomNumberGenerator.new()
	assert_true(BossRules.spawn_obstacle_anywhere(setup, state, Barrel.new(), "barrel", rng, cells))
	assert_true(BossRules.spawn_obstacle_anywhere(setup, state, Barrel.new(), "barrel", rng, [Vector2i(0, 0)] as Array[Vector2i]))
	assert_true(state.obstacles.has("barrel_1") and state.obstacles.has("barrel_2"))
	assert_false(setup.has_line_of_sight(Vector2i(2, 0), state))


func test_spawn_fails_on_occupied_cells() -> void:
	var setup := _boss_setup()
	var state := _state(setup)
	var cells: Array[Vector2i] = [Vector2i(2, 0)]
	assert_false(BossRules.spawn_enemy_anywhere(setup, state, Goblin.new(), "goblin", RandomNumberGenerator.new(), cells))


func test_spawned_enemy_sits_where_placed() -> void:
	var setup := _boss_setup()
	var state := _state(setup)
	var cells: Array[Vector2i] = [Vector2i(4, 6)]
	BossRules.spawn_enemy_anywhere(setup, state, Goblin.new(), "goblin", RandomNumberGenerator.new(), cells)
	assert_eq(setup.get_occupant_at(Vector2i(4, 6), state), "goblin_1")
