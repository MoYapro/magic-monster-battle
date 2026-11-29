class_name MirageSultan extends BossData

# Desert boss. Phase 1 "Shimmer": mirage doubles appear around him, more every 2 rounds.
# Phase 2 "Sandstorm & Burrow": the doubles fade, he burrows every other round and
# blinds one mage each round.

const NAME := "The Mirage Sultan"
const DESCRIPTION := "The scorpion king of the dunes. Heat-haze copies of him shimmer across the sand; " \
		+ "only one of them stings."
const COLOR := Color(0.78, 0.60, 0.25)
const VENOM := 4
const DOUBLES_PER_WAVE_MIN := 2
const DOUBLES_PER_WAVE_MAX := 3
const MAX_DOUBLES := 3
const DOUBLE_WAVE_EVERY := 2  # rounds
const PHASE_1_ACTIONS := [0, 1]
const PHASE_2_ACTIONS := [0, 2]
const NEAR := 2               # doubles appear within this many cells of him


func _init() -> void:
	super("mirage_sultan_1", NAME, 700, Vector2i(2, 2), COLOR)
	description = DESCRIPTION
	main_role = MonsterRole.Type.ARTILLERY
	difficulty_rating = 90
	traits = sultan_traits()
	drop_pool = [SpellDetonate.create(), SpellToxinEdge.create()]
	action_pool = sultan_actions()
	phase_actions = {1: PHASE_1_ACTIONS, 2: PHASE_2_ACTIONS}


static func sultan_traits() -> Array[MonsterTraitData]:
	return [MonsterTraitFireImmunity.new(), MonsterTraitVenom.new(VENOM)]


static func sultan_actions() -> Array[MonsterActionData]:
	return [
		MonsterActionAttack.new("Royal Sting", 14),
		MonsterActionCleave.new("Pincer Sweep", 8),
		MonsterActionAttack.new("Burrowing Sting", 22),
	]


func starting_mobs(_rng: RandomNumberGenerator) -> Array[EnemyData]:
	var mobs: Array[EnemyData] = []
	for i in DOUBLES_PER_WAVE_MIN:
		mobs.append(_named(MirageDouble.new(), "mirage_double_%d" % (i + 1)))
	for i in 2:
		mobs.append(_named(Scorpion.new(), "scorpion_%d" % (i + 1)))
	return mobs


static func _named(enemy: EnemyData, p_id: String) -> EnemyData:
	enemy.id = p_id
	return enemy


func on_phase_change(state: BattleState, setup: BattleSetup, phase: int, _rng: RandomNumberGenerator) -> void:
	if phase == 2:
		for double: EnemyData in BossRules.living_of(setup, state, MirageDouble):
			state.kill_enemy(double.id)


func on_round_start(state: BattleState, setup: BattleSetup, rng: RandomNumberGenerator) -> void:
	var es := state.enemies[id] as EnemyState
	if es.phase == 1:
		if state.round % DOUBLE_WAVE_EVERY == 1:
			_spawn_doubles(state, setup, rng)
		MirageDouble.mirror_all(state, setup, id)
		return
	if state.round % 2 == 0:
		state.add_enemy_status(id, StatusUntargetable.new(1, "BURROWED"))
	_blind_a_mage(state, rng)


func _spawn_doubles(state: BattleState, setup: BattleSetup, rng: RandomNumberGenerator) -> void:
	var alive := BossRules.living_of(setup, state, MirageDouble).size()
	var wave := rng.randi_range(DOUBLES_PER_WAVE_MIN, DOUBLES_PER_WAVE_MAX)
	for _i in mini(wave, MAX_DOUBLES - alive):
		var near := near_cells(setup.get_enemy_pos(setup.enemies.find(self), state))
		if not BossRules.spawn_enemy_anywhere(setup, state, MirageDouble.new(), "mirage_double", rng, near):
			BossRules.spawn_enemy_anywhere(setup, state, MirageDouble.new(), "mirage_double", rng)


# Top-left cells within NEAR of the boss's footprint.
func near_cells(pos: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for col in range(pos.x - NEAR - 1, pos.x + grid_size.x + NEAR):
		for row in range(pos.y - NEAR - 1, pos.y + grid_size.y + NEAR):
			out.append(Vector2i(col, row))
	return out


static func _blind_a_mage(state: BattleState, rng: RandomNumberGenerator) -> void:
	var living: Array[int] = []
	for i in state.mages.size():
		if (state.mages[i] as MageState).combatant.is_alive():
			living.append(i)
	if not living.is_empty():
		state.add_mage_status(living[rng.randi_range(0, living.size() - 1)], StatusBlind.new())
