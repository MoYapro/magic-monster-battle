extends GutTest


func _history(status: StatusData) -> BattleHistory:
	var enemy := EnemyData.new("e1", "Target", 100, Vector2i(1, 1), Color.RED)
	var enemies: Array[EnemyData] = [enemy]
	var positions: Array[Vector2i] = [Vector2i(0, 0)]
	var mages: Array[MageData] = [MageData.new("Mage", 30)]
	var setup := BattleSetup.new(enemies, positions, mages, [], 10)
	var state := setup.make_initial_state()
	for cell: CellState in state.cells.values():
		cell.ground = GroundType.Type.SOIL
	(state.enemies["e1"] as EnemyState).combatant.statuses.clear()
	state.add_enemy_status("e1", status)
	return BattleHistory.new(state, setup)


func _enemy(state: BattleState) -> EnemyState:
	return state.enemies["e1"] as EnemyState


func _labels(state: BattleState) -> Array:
	return _enemy(state).combatant.statuses.map(func(s: StatusData) -> String: return s.get_label())


func test_fire_burns_down_across_turns() -> void:
	var history := _history(StatusFire.new(6))
	history.push(ActionEndTurn.new(1))
	var state := history.push(ActionEndTurn.new(2)).state
	assert_eq(_enemy(state).combatant.hp, 91)
	assert_eq(_labels(state), ["FIRE 1"])


func test_wet_decays_once_per_turn() -> void:
	var history := _history(StatusWet.new(4))
	history.push(ActionEndTurn.new(1))
	var state := history.push(ActionEndTurn.new(2)).state
	assert_eq(_labels(state), ["WET 2"])


func test_rereading_current_state_is_stable() -> void:
	var history := _history(StatusFire.new(6))
	history.push(ActionEndTurn.new(1))
	var first := history.current_state()
	var second := history.current_state()
	assert_eq(_enemy(second).combatant.hp, _enemy(first).combatant.hp)
	assert_eq(_labels(second), _labels(first))


func test_undo_restores_the_original_stacks() -> void:
	var history := _history(StatusWet.new(4))
	history.push(ActionEndTurn.new(1))
	history.push(ActionEndTurn.new(2))
	history.undo()
	history.undo()
	assert_eq(_labels(history.current_state()), ["WET 4"])


func test_combatant_duplicate_copies_statuses() -> void:
	var original := CombatantState.new()
	original.statuses.append(StatusPoison.new(3))
	var copy := original.duplicate()
	copy.statuses[0].stacks = 1
	assert_eq(original.statuses[0].stacks, 3)
