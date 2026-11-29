class_name MonsterActionAttack extends MonsterActionData

var damage: int
var wet_stacks: int
var applies_frozen: bool
var applies_web: bool
var slot_blocker: String = ""  # SlotBlocker kind lodged into the slot named by the intent
var slot_blocker_stacks: int = 1


func _init(p_name: String, p_damage: int, p_wet_stacks: int = 0,
		p_frozen: bool = false, p_web: bool = false) -> void:
	name = p_name
	target_type = TargetType.MAGE
	damage = p_damage
	wet_stacks = p_wet_stacks
	applies_frozen = p_frozen
	applies_web = p_web


func execute(state: BattleState, setup: BattleSetup,
		enemy_id: String, target: int) -> BattleState:
	var new_state := state.duplicate()
	if target < 0 or target >= new_state.mages.size():
		return new_state
	var ms := new_state.mages[target] as MageState
	var es := new_state.enemies.get(enemy_id) as EnemyState
	var mult: float = es.attack_mult if es != null else 1.0
	var actual_damage := int(damage * mult)
	if not ms.combatant.take_hit(actual_damage):
		return new_state  # fully shielded: no traits, statuses or other on-hit effects
	return _apply_on_hit(new_state, setup, enemy_id, target, actual_damage)


func _apply_on_hit(state: BattleState, setup: BattleSetup,
		enemy_id: String, target: int, actual_damage: int) -> BattleState:
	var new_state := state
	var enemy := setup.get_enemy(enemy_id)
	if enemy != null:
		for t: MonsterTraitData in enemy.traits:
			new_state = t.apply_on_hit(new_state, setup, enemy_id, target, actual_damage) as BattleState
	if wet_stacks > 0:
		new_state.add_mage_status(target, StatusWet.new(wet_stacks))
	if applies_frozen:
		new_state.add_mage_status(target, StatusFrozen.new())
	_lodge_slot_blocker(new_state, enemy_id, target)
	return new_state


func _lodge_slot_blocker(state: BattleState, enemy_id: String, target: int) -> void:
	var es := state.enemies.get(enemy_id) as EnemyState
	if slot_blocker.is_empty() or es == null:
		return
	var slot_id: String = es.intent.get("blocked_slot_id", "")
	if not slot_id.is_empty():
		SlotBlockers.add(state.mages[target] as MageState, slot_id, slot_blocker, slot_blocker_stacks)
