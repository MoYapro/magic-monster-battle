extends GutTest

# ActionEndTurn.monster_steps: the state after each monster's attack, for playing attacks one by one.


func _biter(id: String, damage: int) -> EnemyData:
	var e := EnemyData.new(id, "Biter", 50, Vector2i(1, 1), Color.RED)
	e.action_pool = [MonsterActionAttack.new("Bite", damage)] as Array[MonsterActionData]
	return e


func _battle(enemies: Array[EnemyData]) -> Array:
	var positions: Array[Vector2i] = []
	for i in enemies.size():
		positions.append(Vector2i(i, 0))
	var setup := BattleSetup.new(enemies, positions, [MageData.new("M", 30)] as Array[MageData], [], 10)
	var state := BattleState.new()
	for e: EnemyData in enemies:
		var es := EnemyState.new()
		es.combatant.hp = 50
		es.intent = {"action_index": 0, "target": 0}
		state.enemies[e.id] = es
	var ms := MageState.new()
	ms.combatant.hp = 30
	state.mages.append(ms)
	return [setup, state]


func _mage_hp(state: BattleState) -> int:
	return (state.mages[0] as MageState).combatant.hp


func test_one_step_per_attacking_monster_in_order() -> void:
	var b := _battle([_biter("a", 3), _biter("b", 5)] as Array[EnemyData])
	var steps := ActionEndTurn.monster_steps(b[1], b[0])
	assert_eq(steps.size(), 2)
	assert_eq(steps[0]["enemy_id"], "a")
	assert_eq(_mage_hp(steps[0]["state"]), 27)
	assert_eq(_mage_hp(steps[1]["state"]), 22)


func test_monster_without_intent_or_stunned_has_no_step() -> void:
	var b := _battle([_biter("a", 3), _biter("b", 5)] as Array[EnemyData])
	(b[1].enemies["a"] as EnemyState).intent = {}
	(b[1].enemies["b"] as EnemyState).stunned_turns = 1
	assert_eq(ActionEndTurn.monster_steps(b[1], b[0]).size(), 0)


func test_steps_do_not_change_the_given_state() -> void:
	var b := _battle([_biter("a", 3)] as Array[EnemyData])
	ActionEndTurn.monster_steps(b[1], b[0])
	assert_eq(_mage_hp(b[1]), 30)


func test_last_step_matches_the_attacks_in_the_full_end_turn() -> void:
	var b := _battle([_biter("a", 3), _biter("b", 5)] as Array[EnemyData])
	var steps := ActionEndTurn.monster_steps(b[1], b[0])
	var final := ActionEndTurn.new(1).apply(b[1], b[0]).state
	assert_eq(_mage_hp(final), _mage_hp(steps[-1]["state"]))
