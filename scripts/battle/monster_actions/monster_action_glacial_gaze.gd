class_name MonsterActionGlacialGaze extends MonsterActionAttack

# A light hit that freezes the target mage, unless another mage is still frozen.
# The same mage frozen two rounds in a row is encased: frozen for two turns.
# Fire on the mage cancels the freeze and a full shield blocks it.

const FROZEN_STACKS := 2  # one ticks off this end turn: the mage misses its next turn
const ENCASED_STACKS := 3  # misses its next two turns


func _init(p_name: String = "Glacial Gaze", p_damage: int = 6) -> void:
	super(p_name, p_damage)


func _apply_on_hit(state: BattleState, setup: BattleSetup,
		enemy_id: String, target: int, actual_damage: int) -> BattleState:
	var new_state := super(state, setup, enemy_id, target, actual_damage)
	var es := new_state.enemies.get(enemy_id) as EnemyState
	if es == null or other_mage_stays_frozen(new_state, target):
		return new_state
	var encase: bool = es.memory.get("last_frozen", -1) == target \
			and es.memory.get("last_frozen_round", -9) == new_state.round - 1
	new_state.add_mage_status(target, StatusFrozen.new(ENCASED_STACKS if encase else FROZEN_STACKS))
	if frozen_stacks(new_state, target) > 0:
		es.memory["last_frozen"] = target
		es.memory["last_frozen_round"] = new_state.round
	return new_state


static func other_mage_stays_frozen(state: BattleState, target: int) -> bool:
	for i in state.mages.size():
		if i != target and frozen_stacks(state, i) > 1:
			return true
	return false


static func frozen_stacks(state: BattleState, mage: int) -> int:
	for s: StatusData in (state.mages[mage] as MageState).combatant.statuses:
		if s is StatusFrozen:
			return s.stacks
	return 0
