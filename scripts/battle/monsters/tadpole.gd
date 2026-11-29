class_name Tadpole extends EnemyData

# Spawn of the Plague Toad; grows into a Bog Shambler after GROW_ROUNDS rounds.

const GROW_ROUNDS := 2


func _init() -> void:
	super("tadpole_1", "Tadpole", 15, Vector2i(1, 1), Color(0.30, 0.38, 0.22))
	description = "A fat, wriggling plague-spawn. Left alone for two rounds it swells into a Bog Shambler."
	main_role = MonsterRole.Type.DAMAGE
	difficulty_rating = 6
	action_pool = [MonsterActionAttack.new("Nibble", 3)]


# Tadpoles born `GROW_ROUNDS` or more rounds ago become Bog Shamblers in place.
static func grow_all(state: BattleState, setup: BattleSetup) -> void:
	for tadpole: EnemyData in BossRules.living_of(setup, state, Tadpole):
		var es := state.enemies[tadpole.id] as EnemyState
		if state.round - int(es.memory.get("born", 1)) < GROW_ROUNDS:
			continue
		var pos := setup.get_enemy_pos(setup.enemies.find(tadpole), state)
		state.enemies.erase(tadpole.id)
		var shambler := BogShambler.new()
		shambler.id = BossRules.unique_id(setup, "bog_shambler")
		BossRules.spawn_enemy(setup, state, shambler, pos)
