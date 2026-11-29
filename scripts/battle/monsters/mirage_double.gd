class_name MirageDouble extends EnemyData

# A heat-haze copy of the Mirage Sultan: same name, look, traits and intents, and it shows the
# Sultan's HP and statuses, but it really has 1 HP, any damage dispels it and its attacks do
# nothing. Fire passes through it like the real one.


func _init() -> void:
	super("mirage_double_1", MirageSultan.NAME, 700, Vector2i(2, 2), MirageSultan.COLOR)
	description = MirageSultan.DESCRIPTION
	main_role = MonsterRole.Type.ARTILLERY
	difficulty_rating = 0
	is_illusion = true
	start_hp = 1
	mirror_of = MirageSultan.BOSS_ID
	traits = MirageSultan.sultan_traits()
	action_pool = MirageSultan.sultan_actions()


# Doubles only live in phase 1, so they only show phase-1 intents.
func pick_action_index(_state: BattleState, _setup: BattleSetup, rng: RandomNumberGenerator) -> int:
	var allowed: Array = MirageSultan.PHASE_1_ACTIONS
	return allowed[rng.randi() % allowed.size()]

