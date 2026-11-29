class_name BossRules

# Shared boss machinery: phase changes, round hooks, and spawning monsters and obstacles mid-battle.


static func update_phases(state: BattleState, setup: BattleSetup, rng: RandomNumberGenerator) -> void:
	for boss: BossData in living_bosses(state, setup):
		var es := state.enemies[boss.id] as EnemyState
		var phase := BossData.phase_for(es.combatant.hp, boss.max_hp)
		if phase > es.phase:
			es.phase = phase
			boss.on_phase_change(state, setup, phase, rng)


static func round_end(state: BattleState, setup: BattleSetup, rng: RandomNumberGenerator) -> void:
	for boss: BossData in living_bosses(state, setup):
		if state.enemies.has(boss.id):
			boss.on_round_end(state, setup, rng)


static func round_start(state: BattleState, setup: BattleSetup, rng: RandomNumberGenerator) -> void:
	for boss: BossData in living_bosses(state, setup):
		if state.enemies.has(boss.id):
			boss.on_round_start(state, setup, rng)


static func living_bosses(state: BattleState, setup: BattleSetup) -> Array[BossData]:
	var out: Array[BossData] = []
	for enemy: EnemyData in setup.enemies:
		if enemy is BossData and state.enemies.has(enemy.id):
			out.append(enemy)
	return out


static func is_untargetable(state: BattleState, enemy_id: String) -> bool:
	var es := state.enemies.get(enemy_id) as EnemyState
	return es != null and StatusUntargetable.on(es.combatant.statuses)


# --- spawning ---

static func free_cells(setup: BattleSetup, state: BattleState) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for row in EnemyGrid.ROWS:
		for col in EnemyGrid.COLS:
			if setup.get_occupant_at(Vector2i(col, row), state).is_empty():
				cells.append(Vector2i(col, row))
	return cells


static func fits(setup: BattleSetup, state: BattleState, pos: Vector2i, size: Vector2i) -> bool:
	if not EnemyGrid.is_within_bounds(pos, size):
		return false
	return EnemyGrid.get_cells_for_enemy(pos, size).all(
			func(c: Vector2i) -> bool: return setup.get_occupant_at(c, state).is_empty())


## A fresh id "<prefix>_<n>" not used by any monster or obstacle of the battle.
static func unique_id(setup: BattleSetup, prefix: String) -> String:
	var n := 1
	while setup.get_enemy("%s_%d" % [prefix, n]) != null or setup.get_obstacle("%s_%d" % [prefix, n]) != null:
		n += 1
	return "%s_%d" % [prefix, n]


static func spawn_enemy(setup: BattleSetup, state: BattleState, enemy: EnemyData, pos: Vector2i) -> void:
	setup.spawn_enemy(enemy, pos)
	var es := EnemyState.new()
	es.combatant.hp = enemy.initial_hp()
	es.position = pos
	for t: MonsterTraitData in enemy.traits:
		if t is MonsterTraitArmor:
			es.armor = (t as MonsterTraitArmor).armor_amount
	state.enemies[enemy.id] = es


static func spawn_obstacle(setup: BattleSetup, state: BattleState, obstacle: ObstacleData, pos: Vector2i) -> void:
	setup.spawn_obstacle(obstacle, pos)
	var os := ObstacleState.new()
	os.combatant.hp = obstacle.max_hp
	os.position = pos
	state.obstacles[obstacle.id] = os


## Spawns `enemy` (its id becomes unique from `prefix`) on a random free cell; false when the grid is full.
static func spawn_enemy_anywhere(setup: BattleSetup, state: BattleState, enemy: EnemyData,
		prefix: String, rng: RandomNumberGenerator, cells: Array[Vector2i] = []) -> bool:
	var pool := _candidate_cells(setup, state, enemy.grid_size, cells)
	if pool.is_empty():
		return false
	enemy.id = unique_id(setup, prefix)
	spawn_enemy(setup, state, enemy, pool[rng.randi_range(0, pool.size() - 1)])
	return true


static func spawn_obstacle_anywhere(setup: BattleSetup, state: BattleState, obstacle: ObstacleData,
		prefix: String, rng: RandomNumberGenerator, cells: Array[Vector2i] = []) -> bool:
	var pool := _candidate_cells(setup, state, obstacle.grid_size, cells)
	if pool.is_empty():
		return false
	obstacle.id = unique_id(setup, prefix)
	spawn_obstacle(setup, state, obstacle, pool[rng.randi_range(0, pool.size() - 1)])
	return true


# Cells of `cells` (or of the whole grid when empty) where an occupant of `size` fits.
static func _candidate_cells(setup: BattleSetup, state: BattleState, size: Vector2i,
		cells: Array[Vector2i]) -> Array[Vector2i]:
	if cells.is_empty():
		return _fitting_cells(setup, state, size)
	var out: Array[Vector2i] = []
	for cell: Vector2i in cells:
		if fits(setup, state, cell, size):
			out.append(cell)
	return out


static func _fitting_cells(setup: BattleSetup, state: BattleState, size: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell: Vector2i in free_cells(setup, state):
		if fits(setup, state, cell, size):
			out.append(cell)
	return out


static func living_of(setup: BattleSetup, state: BattleState, cls: Variant) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for enemy: EnemyData in setup.enemies:
		if is_instance_of(enemy, cls) and state.enemies.has(enemy.id):
			out.append(enemy)
	return out


## Brings a dead monster back at full HP in its last cell, or a random free one; false when no room.
static func revive(setup: BattleSetup, state: BattleState, enemy_id: String, rng: RandomNumberGenerator) -> bool:
	var enemy := setup.get_enemy(enemy_id)
	var snapshot := state.dead_enemies.get(enemy_id) as EnemyState
	if enemy == null or snapshot == null:
		return false
	var pos := snapshot.position
	if pos == Vector2i(-1, -1):
		pos = setup.enemy_positions[setup.enemies.find(enemy)]
	if not fits(setup, state, pos, enemy.grid_size):
		var cells := _fitting_cells(setup, state, enemy.grid_size)
		if cells.is_empty():
			return false
		pos = cells[rng.randi_range(0, cells.size() - 1)]
	var es := EnemyState.new()
	es.combatant.hp = enemy.initial_hp()
	es.position = pos
	state.enemies[enemy_id] = es
	state.dead_enemies.erase(enemy_id)
	return true


static func dead_of(setup: BattleSetup, state: BattleState, cls: Variant) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for enemy: EnemyData in setup.enemies:
		if is_instance_of(enemy, cls) and state.dead_enemies.has(enemy.id) and not state.enemies.has(enemy.id):
			out.append(enemy)
	return out


## The state the UI shows for a monster: a mirage shows the HP, armor, shield and statuses of the
## monster it mirrors, but keeps its own intent and position.
static func shown_state(state: BattleState, enemy: EnemyData) -> EnemyState:
	var own := state.enemies.get(enemy.id) as EnemyState
	if own == null or enemy.mirror_of == "" or not state.enemies.has(enemy.mirror_of):
		return own
	var shown := (state.enemies[enemy.mirror_of] as EnemyState).duplicate()
	shown.intent = own.intent
	shown.position = own.position
	shown.combatant.statuses.assign(shown.combatant.statuses.filter(
			func(s: StatusData) -> bool: return not (s is StatusUntargetable)))
	return shown
