class_name ActionEndTurn extends BattleAction

var _rng_seed: int


func _init(rng_seed: int) -> void:
	_rng_seed = rng_seed


func apply(state: BattleState, setup: BattleSetup) -> ActionResult:
	var result := ActionResult.new()
	var new_state := state.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = _rng_seed

	new_state = _resolve_monsters(new_state, setup, [] as Array[Dictionary])
	BossRules.round_end(new_state, setup, rng)

	# Apply end-of-round traits (regen, armor refresh, etc.)
	for enemy: EnemyData in setup.enemies:
		if not new_state.enemies.has(enemy.id):
			continue
		for t: MonsterTraitData in enemy.traits:
			new_state = t.apply_end_of_round(new_state, setup, enemy.id) as BattleState

	# Puddle cells apply wet(2) to any monster standing on them
	setup.apply_puddle_wet(new_state)

	# Mage status turn-end effects
	for i in new_state.mages.size():
		var target := StatusTarget.for_mage(new_state, i)
		for status: StatusData in target.get_statuses().duplicate():
			status.on_turn_end(target, setup)

	# Enemy status turn-end effects
	for enemy_id: String in new_state.enemies.keys():
		if not new_state.enemies.has(enemy_id):
			continue
		var target := StatusTarget.for_enemy(new_state, enemy_id)
		for status: StatusData in target.get_statuses().duplicate():
			status.on_turn_end(target, setup)

	# Reset turn resources
	for enemy_id: String in new_state.enemies:
		(new_state.enemies[enemy_id] as EnemyState).attack_mult = 1.0
	for ms: MageState in new_state.mages:
		ms.webbed_slots.clear()
		ms.mana_spent = 0
	new_state.mana = setup.max_mana
	new_state.round += 1
	BossRules.round_start(new_state, setup, rng)
	BossRules.update_phases(new_state, setup, rng)

	# Roll next round intents
	setup.roll_intents(new_state, rng)

	result.state = new_state
	return result


## The state after each monster's attack, in order, for playing the attacks one by one:
## [{"enemy_id", "state"}], only for monsters that actually acted. Uses the same resolution as apply().
static func monster_steps(state: BattleState, setup: BattleSetup) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	_resolve_monsters(state.duplicate(), setup, steps)
	return steps


# Timed slot blockers count down, then each monster resolves its queued intent.
static func _resolve_monsters(state: BattleState, setup: BattleSetup, steps: Array[Dictionary]) -> BattleState:
	for ms: MageState in state.mages:
		SlotBlockers.tick(ms.slot_blockers)
	for enemy_id: String in state.enemies.keys():
		var acted := _resolve_monster(state, setup, enemy_id)
		if acted != null:
			state = acted
			steps.append({"enemy_id": enemy_id, "state": state.duplicate()})
	return state


# The state after `enemy_id` carries out its intent, or null when it does not act.
static func _resolve_monster(state: BattleState, setup: BattleSetup, enemy_id: String) -> BattleState:
	var enemy_state := state.enemies.get(enemy_id) as EnemyState
	if enemy_state == null or enemy_state.intent.is_empty():
		return null
	var enemy := setup.get_enemy(enemy_id)
	if enemy == null or enemy.action_pool.is_empty() or enemy.is_illusion:
		return null
	if enemy_state.combatant.statuses.any(func(s: StatusData) -> bool: return s.blocks_action()):
		return null
	if enemy_state.stunned_turns > 0:
		enemy_state.stunned_turns -= 1
		return null
	var intent: Dictionary = enemy_state.intent
	var target: int = intent.get("target", -1)
	var action: MonsterActionData = enemy.action_pool[intent.get("action_index", 0)]
	var new_state := action.execute(state, setup, intent.get("target_enemy_id", enemy_id), target)
	var webbed_slot_id: String = intent.get("webbed_slot_id", "")
	if not webbed_slot_id.is_empty() and target >= 0 and target < new_state.mages.size():
		(new_state.mages[target] as MageState).webbed_slots[webbed_slot_id] = true
	return new_state
