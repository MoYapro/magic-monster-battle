class_name PlagueToad extends BossData

# Swamp boss. Phase 1 "Spawning": lays a tadpole in a puddle every round, submerges into
# the mud every other round while a Mudpit remains, and swallows a weakened ally to heal.
# Phase 2 "Tainted Tongue": taints a slot of a random mage's wand every round.

const MUDPIT_PREFIX := "toad_mudpit"
const MUDPIT_SPOTS: Array[Vector2i] = [Vector2i(1, 1), Vector2i(1, 5)]
const MAX_TADPOLES := 4
const SWALLOW_BELOW := 0.5  # allies under this HP fraction can be swallowed
const TAINT_STACKS := 2


func _init() -> void:
	super("plague_toad_1", "The Plague Toad", 800, Vector2i(2, 2), Color(0.36, 0.42, 0.20))
	description = "A bloated toad as big as a hut, squatting in its spawning pools. Its brood never stops " \
			+ "hatching, and its tongue leaves a taint no ordinary water washes off."
	difficulty_rating = 90
	traits = [MonsterTraitVenom.new(3)]
	drop_pool = [SpellVenom.create(), SpellDistillation.create(), SpellCleanse.create()]
	action_pool = [
		MonsterActionAttack.new("Tongue Lash", 14),
		MonsterActionAttack.new("Bog Spit", 10, 3),
	]


func fixed_obstacles(_rng: RandomNumberGenerator) -> Array:
	var out := []
	for i in MUDPIT_SPOTS.size():
		var pit := Mudpit.new()
		pit.id = "%s_%d" % [MUDPIT_PREFIX, i + 1]
		out.append([pit, MUDPIT_SPOTS[i]])
	return out


func random_obstacle_count() -> int:
	return 2


func starting_mobs(_rng: RandomNumberGenerator) -> Array[EnemyData]:
	var mobs: Array[EnemyData] = []
	for i in 2:
		var t := Tadpole.new()
		t.id = "tadpole_%d" % (i + 1)
		mobs.append(t)
	var s := BogShambler.new()
	s.id = "bog_shambler_1"
	mobs.append(s)
	return mobs


func on_round_end(state: BattleState, setup: BattleSetup, _rng: RandomNumberGenerator) -> void:
	if (state.enemies[id] as EnemyState).phase == 1:
		swallow_weakest(state, setup)


func on_round_start(state: BattleState, setup: BattleSetup, rng: RandomNumberGenerator) -> void:
	Tadpole.grow_all(state, setup)
	if (state.enemies[id] as EnemyState).phase == 2:
		taint_a_wand(state, setup, rng)
		return
	lay_tadpole(state, setup, rng)
	if state.round % 2 == 0 and Mudpit.any_left(state, setup):
		state.add_enemy_status(id, StatusUntargetable.new(1, Mudpit.SUBMERGED))


func lay_tadpole(state: BattleState, setup: BattleSetup, rng: RandomNumberGenerator) -> void:
	if BossRules.living_of(setup, state, Tadpole).size() >= MAX_TADPOLES:
		return
	var puddles := BossRules.free_cells(setup, state).filter(
			func(c: Vector2i) -> bool: return state.get_cell(c).ground == GroundType.Type.PUDDLE)
	var cells: Array[Vector2i] = []
	cells.assign(puddles)
	var tadpole := Tadpole.new()
	if BossRules.spawn_enemy_anywhere(setup, state, tadpole, "tadpole", rng, cells):
		(state.enemies[tadpole.id] as EnemyState).memory["born"] = state.round


# Eats the weakest ally under half HP and heals by that ally's max HP.
func swallow_weakest(state: BattleState, setup: BattleSetup) -> void:
	var prey: EnemyData = null
	var prey_frac := SWALLOW_BELOW
	for enemy: EnemyData in setup.enemies:
		if enemy == self or not state.enemies.has(enemy.id):
			continue
		var frac := float((state.enemies[enemy.id] as EnemyState).combatant.hp) / enemy.max_hp
		if frac < prey_frac:
			prey = enemy
			prey_frac = frac
	if prey == null:
		return
	state.kill_enemy(prey.id)
	var es := state.enemies[id] as EnemyState
	es.combatant.hp = mini(max_hp, es.combatant.hp + prey.max_hp)


static func taint_a_wand(state: BattleState, setup: BattleSetup, rng: RandomNumberGenerator) -> void:
	var living: Array[int] = []
	for i in mini(state.mages.size(), setup.wands.size()):
		if (state.mages[i] as MageState).combatant.is_alive():
			living.append(i)
	if living.is_empty():
		return
	var mage := living[rng.randi_range(0, living.size() - 1)]
	var ms := state.mages[mage] as MageState
	var slot_id := SlotBlockers.pick_slot(setup.wands[mage], ms.slot_blockers, rng)
	if not slot_id.is_empty():
		SlotBlockers.add(ms, slot_id, SlotBlocker.TAINTED, TAINT_STACKS)
