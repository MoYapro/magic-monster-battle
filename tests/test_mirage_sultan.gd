extends GutTest

const F = preload("res://tests/boss_fixture.gd")
const SULTAN := "mirage_sultan_1"


func _with_double(spell: SpellData = null) -> BattleSetup:
	var sultan := MirageSultan.new()
	var double := MirageDouble.new()
	var enemies: Array[EnemyData] = [sultan, double]
	var positions: Array[Vector2i] = [sultan.boss_position(), Vector2i(0, 0)]
	return F.setup(enemies, positions, spell)


func test_desert_boss_is_the_sultan() -> void:
	assert_eq(BiomesData.get_by_name("Desert").boss, MirageSultan)


func test_sultan_is_2x2_and_fire_immune() -> void:
	var s := MirageSultan.new()
	assert_eq(s.grid_size, Vector2i(2, 2))
	assert_true(MonsterTraitFireImmunity.is_immune(s))


func test_double_looks_like_the_sultan() -> void:
	var s := MirageSultan.new()
	var d := MirageDouble.new()
	assert_eq(d.display_name, s.display_name)
	assert_eq(d.color, s.color)
	assert_eq(d.grid_size, s.grid_size)
	assert_eq(d.max_hp, s.max_hp)
	assert_eq(d.traits.map(func(t: MonsterTraitData) -> String: return t.label),
			s.traits.map(func(t: MonsterTraitData) -> String: return t.label))
	assert_true(d.drop_pool.is_empty())


func test_any_damage_dispels_a_double() -> void:
	var setup := _with_double(F.strike(1))
	var result := ActionZapWand.new(0, Vector2i(0, 0)).apply(F.state(setup), setup).state
	assert_false(result.enemies.has("mirage_double_1"))
	assert_eq(F.hp(result, SULTAN), 700)


func test_fire_does_not_dispel_a_double() -> void:
	var setup := _with_double(SpellEmber.create())
	var result := ActionZapWand.new(0, Vector2i(0, 0)).apply(F.state(setup), setup).state
	assert_true(result.enemies.has("mirage_double_1"))


func test_doubles_deal_no_damage() -> void:
	var setup := _with_double()
	var state := F.state(setup)
	F.es(state, SULTAN).intent = {}
	F.es(state, "mirage_double_1").intent = {"action_index": 0, "target": 0}
	var result := ActionEndTurn.new(1).apply(state, setup).state
	assert_eq((result.mages[0] as MageState).combatant.hp, 30)


func test_double_really_has_one_hp_but_shows_the_sultans() -> void:
	var setup := _with_double()
	var state := F.state(setup)
	F.set_hp(state, SULTAN, 600)
	state.add_enemy_status(SULTAN, StatusPoison.new(4))
	assert_eq(F.hp(state, "mirage_double_1"), 1)
	var shown := BossRules.shown_state(state, setup.enemies[1])
	assert_eq(shown.combatant.hp, 600)
	assert_eq(shown.combatant.statuses.size(), 1)
	assert_eq(shown.position, F.es(state, "mirage_double_1").position)


func test_sultan_shows_his_own_state() -> void:
	var setup := _with_double()
	var state := F.state(setup)
	assert_eq(BossRules.shown_state(state, setup.enemies[0]), F.es(state, SULTAN))


func test_poison_tick_dispels_a_double() -> void:
	var setup := _with_double()
	var state := F.state(setup)
	state.add_enemy_status("mirage_double_1", StatusPoison.new(2))
	F.es(state, SULTAN).intent = {}
	var result := ActionEndTurn.new(1).apply(state, setup).state
	assert_false(result.enemies.has("mirage_double_1"))


func test_new_doubles_appear_only_when_none_are_left() -> void:
	var setup := F.boss_only(MirageSultan.new())
	var state := F.state(setup)
	state.round = 2
	setup.enemies[0].on_round_start(state, setup, F.rng())
	var count := F.count_living(setup, state, MirageDouble)
	assert_between(count, 2, 3)
	state.round = 3
	setup.enemies[0].on_round_start(state, setup, F.rng(2))
	assert_eq(F.count_living(setup, state, MirageDouble), count)


func test_phase_two_dispels_doubles() -> void:
	var setup := _with_double(F.strike(400))
	var result := ActionZapWand.new(0, Vector2i(3, 2)).apply(F.state(setup), setup).state
	assert_eq(F.es(result, SULTAN).phase, 2)
	assert_false(result.enemies.has("mirage_double_1"))


func _phase_two_state(setup: BattleSetup, round: int) -> BattleState:
	var state := F.state(setup)
	F.es(state, SULTAN).phase = 2
	state.round = round
	setup.enemies[0].on_round_start(state, setup, F.rng())
	return state


func test_phase_two_burrows_every_other_round() -> void:
	var setup := F.boss_only(MirageSultan.new())
	assert_true(BossRules.is_untargetable(_phase_two_state(setup, 4), SULTAN))
	assert_false(BossRules.is_untargetable(_phase_two_state(setup, 5), SULTAN))


func test_phase_two_blinds_one_mage_each_round() -> void:
	var setup := F.boss_only(MirageSultan.new())
	var state := _phase_two_state(setup, 5)
	var blind := 0
	for i in 3:
		blind += 1 if F.mage_has(state, i, StatusBlind) else 0
	assert_eq(blind, 1)


func test_blinded_mage_hits_a_neighbouring_cell() -> void:
	var drifted := ActionZapWand.blind_drift(Vector2i(0, 6), F.rng(7))
	assert_true(EnemyGrid.get_surrounding_cells(Vector2i(0, 6), Vector2i.ONE).has(drifted))
	var enemies: Array[EnemyData] = [Goblin.new()]
	var positions: Array[Vector2i] = [drifted]
	var setup := F.setup(enemies, positions, F.strike(5))
	var state := F.state(setup)
	state.add_mage_status(0, StatusBlind.new())
	var zap := ActionZapWand.new(0, Vector2i(0, 6))  # clicked an empty corner
	zap.rng_seed = 7
	assert_eq(F.hp(zap.apply(state, setup).state, "goblin_1"), 25)


func test_unblinded_mage_hits_the_clicked_cell() -> void:
	var enemies: Array[EnemyData] = [Goblin.new()]
	var positions: Array[Vector2i] = [Vector2i(0, 6)]
	var setup := F.setup(enemies, positions, F.strike(5))
	var result := ActionZapWand.new(0, Vector2i(0, 6)).apply(F.state(setup), setup).state
	assert_eq(F.hp(result, "goblin_1"), 25)


func test_blind_drift_stays_in_bounds() -> void:
	var r := F.rng(3)
	for _i in 20:
		var c := ActionZapWand.blind_drift(Vector2i(4, 0), r)
		assert_true(EnemyGrid.is_within_bounds(c, Vector2i.ONE))


func test_compose_boss_starts_with_doubles_and_scorpions() -> void:
	var c := BattleComposer.compose_boss(BiomesData.get_by_name("Desert"), F.rng())
	var enemies: Array = c["enemies"]
	assert_true(enemies[0] is MirageSultan)
	assert_eq(enemies.filter(func(e: EnemyData) -> bool: return e is MirageDouble).size(), 2)
	assert_eq(enemies.filter(func(e: EnemyData) -> bool: return e is Scorpion).size(), 2)
