class_name ThornStag extends BossData

# Forest boss. Phase 1 "Growing Thicket": a Thornbush sprouts every round and grows into a
# blocking Tree after 2 rounds (frozen sprouts wait); whenever he stands in sight at the start
# of a round he steps behind cover. Phase 2 "Crown of Thorns": a bramble grows into a slot of
# a random mage's wand every round. His glade has two ponds: when he starts a round burning he
# wades into one (hidden if he can), which puts his fire out and leaves him wet.

const SPROUT_PREFIX := "thicket_sprout"
const TREE_PREFIX := "thicket_tree"
const GROW_ROUNDS := 2
const POND_WET := 2
# Two 2x2 ponds in the back corners of the glade.
const POND_CELLS: Array[Vector2i] = [
	Vector2i(3, 0), Vector2i(4, 0), Vector2i(3, 1), Vector2i(4, 1),
	Vector2i(3, 5), Vector2i(4, 5), Vector2i(3, 6), Vector2i(4, 6),
]


func _init() -> void:
	super("thorn_stag_1", "The Thorn Stag", 750, Vector2i(1, 2), Color(0.42, 0.30, 0.16))
	description = "The king of the deep wood, crowned with brambles. The forest grows to hide him, " \
			+ "and his thorns creep into anything that hunts him."
	difficulty_rating = 90
	drop_pool = [SpellHarmony.create(), SpellToxinEdge.create()]
	action_pool = [
		MonsterActionAttack.new("Antler Charge", 16),
		MonsterActionCleave.new("Trample", 7),
	]


func fixed_obstacles(_rng: RandomNumberGenerator) -> Array:
	var tree := ObstacleTree.new()
	tree.id = TREE_PREFIX + "_0"
	return [[tree, boss_position() - Vector2i(1, 0)]]


func arena_ground() -> Dictionary:
	var ground := {}
	for cell: Vector2i in POND_CELLS:
		ground[cell] = GroundType.Type.PUDDLE
	return ground


func random_obstacle_count() -> int:
	return 3


func starting_mobs(_rng: RandomNumberGenerator) -> Array[EnemyData]:
	var mobs: Array[EnemyData] = []
	for i in 2:
		var p := ShadowPanther.new()
		p.id = "shadow_panther_%d" % (i + 1)
		mobs.append(p)
	return mobs


func on_round_start(state: BattleState, setup: BattleSetup, rng: RandomNumberGenerator) -> void:
	var es := state.enemies[id] as EnemyState
	var doused := douse_in_pond(state, setup)
	if es.phase == 2:
		grow_bramble(state, setup, rng)
		return
	grow_sprouts(state, setup, es)
	if BossRules.spawn_obstacle_anywhere(setup, state, Thornbush.new(), SPROUT_PREFIX, rng):
		var sprouts: Dictionary = es.memory.get("sprouts", {})
		sprouts[_last_obstacle_id(setup)] = state.round
		es.memory["sprouts"] = sprouts
	if not doused:
		take_cover(state, setup)


static func _last_obstacle_id(setup: BattleSetup) -> String:
	return setup.obstacles[-1].id


# --- thicket ---

func grow_sprouts(state: BattleState, setup: BattleSetup, es: EnemyState) -> void:
	var sprouts: Dictionary = es.memory.get("sprouts", {})
	for sprout_id: String in sprouts.keys():
		if not state.obstacles.has(sprout_id):
			sprouts.erase(sprout_id)
		elif _thaw_if_frozen(state.obstacles[sprout_id] as ObstacleState):
			sprouts[sprout_id] += 1  # a frozen sprout does not grow this round
		elif state.round - sprouts[sprout_id] >= GROW_ROUNDS and _grow_tree(state, setup, sprout_id):
			sprouts.erase(sprout_id)
	es.memory["sprouts"] = sprouts


static func _thaw_if_frozen(os: ObstacleState) -> bool:
	for s: StatusData in os.combatant.statuses:
		if s is StatusFrozen and s.stacks > 0:
			s.stacks -= 1
			if s.stacks <= 0:
				os.combatant.statuses.erase(s)
			return true
	return false


# The sprout becomes a 1×2 Tree, reaching down or up; false when there is no room yet.
func _grow_tree(state: BattleState, setup: BattleSetup, sprout_id: String) -> bool:
	var pos := setup.get_obstacle_pos_by_id(sprout_id, state)
	state.obstacles.erase(sprout_id)
	for top: Vector2i in [pos, pos - Vector2i(0, 1)]:
		if BossRules.fits(setup, state, top, Vector2i(1, 2)):
			var tree := ObstacleTree.new()
			tree.id = BossRules.unique_id(setup, TREE_PREFIX)
			BossRules.spawn_obstacle(setup, state, tree, top)
			return true
	var os := ObstacleState.new()
	os.combatant.hp = setup.get_obstacle(sprout_id).max_hp
	os.position = pos
	state.obstacles[sprout_id] = os
	return false


# --- cover ---

func is_exposed(state: BattleState, setup: BattleSetup) -> bool:
	var pos := setup.get_enemy_pos(setup.enemies.find(self), state)
	return EnemyGrid.get_cells_for_enemy(pos, grid_size).any(
			func(c: Vector2i) -> bool: return setup.has_line_of_sight(c, state))


# Steps to the nearest spot where no cell of his is in sight; stays put when there is none.
func take_cover(state: BattleState, setup: BattleSetup) -> void:
	var es := state.enemies[id] as EnemyState
	if not is_exposed(state, setup):
		return
	var start := setup.get_enemy_pos(setup.enemies.find(self), state)
	var best := start
	var best_dist := 999
	for pos: Vector2i in _spots(setup, state, start):
		es.position = pos
		var dist: int = absi(pos.x - start.x) + absi(pos.y - start.y)
		if not is_exposed(state, setup) and dist < best_dist:
			best = pos
			best_dist = dist
	es.position = best


func _spots(setup: BattleSetup, state: BattleState, start: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for col in EnemyGrid.COLS - grid_size.x + 1:
		for row in EnemyGrid.ROWS - grid_size.y + 1:
			var pos := Vector2i(col, row)
			if pos != start and _free_for_self(setup, state, pos):
				out.append(pos)
	return out


func _free_for_self(setup: BattleSetup, state: BattleState, pos: Vector2i) -> bool:
	return EnemyGrid.get_cells_for_enemy(pos, grid_size).all(func(c: Vector2i) -> bool:
		var occupant := setup.get_occupant_at(c, state)
		return occupant.is_empty() or occupant == id)


# --- ponds ---

## When burning, wades into the nearest free pond (a hidden one first): the fire goes out and
## he is wet. False when he isn't burning or no pond has room.
func douse_in_pond(state: BattleState, setup: BattleSetup) -> bool:
	var es := state.enemies[id] as EnemyState
	if not es.combatant.statuses.any(func(s: StatusData) -> bool: return s is StatusFire):
		return false
	var spot := _best_pond_spot(state, setup)
	if spot.x < 0:
		return false
	es.position = spot
	es.combatant.statuses.assign(es.combatant.statuses.filter(
			func(s: StatusData) -> bool: return not (s is StatusFire)))
	state.add_enemy_status(id, StatusWet.new(POND_WET))
	return true


func _best_pond_spot(state: BattleState, setup: BattleSetup) -> Vector2i:
	var es := state.enemies[id] as EnemyState
	var start := setup.get_enemy_pos(setup.enemies.find(self), state)
	var best := Vector2i(-1, -1)
	var best_score := INF
	for pos: Vector2i in _spots(setup, state, start) + [start]:
		if not EnemyGrid.get_cells_for_enemy(pos, grid_size).all(func(c: Vector2i) -> bool: return POND_CELLS.has(c)):
			continue
		es.position = pos
		var score := absi(pos.x - start.x) + absi(pos.y - start.y) + (100 if is_exposed(state, setup) else 0)
		if score < best_score:
			best = pos
			best_score = score
	es.position = start
	return best


# --- crown of thorns ---

static func grow_bramble(state: BattleState, setup: BattleSetup, rng: RandomNumberGenerator) -> void:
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
		SlotBlockers.add(ms, slot_id, SlotBlocker.BRAMBLE)
