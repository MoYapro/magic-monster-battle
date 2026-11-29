class_name MirageDouble extends EnemyData

# A heat-haze copy of the Mirage Sultan: same name, look, traits and intents, but any
# damage dispels it and its attacks do nothing. Fire passes through it like the real one.


func _init() -> void:
	super("mirage_double_1", MirageSultan.NAME, 700, Vector2i(2, 2), MirageSultan.COLOR)
	description = MirageSultan.DESCRIPTION
	main_role = MonsterRole.Type.ARTILLERY
	difficulty_rating = 0
	is_illusion = true
	traits = MirageSultan.sultan_traits()
	action_pool = MirageSultan.sultan_actions()


# Doubles only live in phase 1, so they only show phase-1 intents.
func pick_action_index(_state: BattleState, _setup: BattleSetup, rng: RandomNumberGenerator) -> int:
	var allowed: Array = MirageSultan.PHASE_1_ACTIONS
	return allowed[rng.randi() % allowed.size()]


# Copies the Sultan's HP, armor, shield and statuses onto every living double.
static func mirror_all(state: BattleState, setup: BattleSetup, sultan_id: String) -> void:
	var sultan := state.enemies.get(sultan_id) as EnemyState
	if sultan == null:
		return
	for double: EnemyData in BossRules.living_of(setup, state, MirageDouble):
		mirror(sultan, state.enemies[double.id] as EnemyState)


static func mirror(from: EnemyState, to: EnemyState) -> void:
	var copy := from.combatant.duplicate()
	to.combatant = copy
	to.armor = from.armor
	to.phase = from.phase
	copy.statuses.assign(copy.statuses.filter(
			func(s: StatusData) -> bool: return not (s is StatusUntargetable)))
