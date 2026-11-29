class_name MonsterActionCleanse extends MonsterActionData

# Strips a fixed number of stacks of every status from an ally (the one roll_intents picks).

var amount: int


func _init(p_name: String = "Cleanse", p_amount: int = StatusCleanse.MONSTER_AMOUNT) -> void:
	name = p_name
	target_type = TargetType.MONSTER
	amount = p_amount


func execute(state: BattleState, _setup: BattleSetup, enemy_id: String, _target: int) -> BattleState:
	var new_state := state.duplicate()
	var es := new_state.enemies.get(enemy_id) as EnemyState
	if es != null:
		StatusCleanse.cleanse(es.combatant.statuses, amount)
	return new_state
