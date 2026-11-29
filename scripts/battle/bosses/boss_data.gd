class_name BossData extends EnemyData

# A biome boss: two phases (phase 2 at <= 50% HP) and round hooks for scripted behaviour.
# Hooks mutate the given state in place; it is always a fresh copy owned by the running action.

const PHASE_2_HP_FRACTION := 0.5

var phase_actions: Dictionary = {}  # phase -> Array[int] of action_pool indices; missing = all


func _init(p_id: String, p_name: String, p_hp: int, p_size: Vector2i, p_color: Color) -> void:
	super(p_id, p_name, p_hp, p_size, p_color)
	is_boss = true
	main_role = MonsterRole.Type.TANK


static func phase_for(hp: int, p_max_hp: int) -> int:
	return 2 if hp <= p_max_hp * PHASE_2_HP_FRACTION else 1


func pick_action_index(state: BattleState, setup: BattleSetup, rng: RandomNumberGenerator) -> int:
	var es := state.enemies.get(id) as EnemyState
	var allowed: Array = phase_actions.get(es.phase if es != null else 1, range(action_pool.size()))
	var valid := allowed.filter(func(i: int) -> bool:
		return action_pool[i].check_preconditions(state, setup, id))
	var pool := valid if not valid.is_empty() else allowed
	return pool[rng.randi() % pool.size()]


# --- hooks ---

func on_phase_change(_state: BattleState, _setup: BattleSetup, _phase: int, _rng: RandomNumberGenerator) -> void:
	pass


## After the monsters acted, before statuses tick and the round's resources reset.
func on_round_end(_state: BattleState, _setup: BattleSetup, _rng: RandomNumberGenerator) -> void:
	pass


## After the round reset, before the next intents are rolled.
func on_round_start(_state: BattleState, _setup: BattleSetup, _rng: RandomNumberGenerator) -> void:
	pass


# --- battle layout ---

## Fixed ground for the boss stage (cell -> GroundType.Type); empty keeps the random ground.
func arena_ground() -> Dictionary:
	return {}


func boss_position() -> Vector2i:
	return Vector2i(EnemyGrid.COLS - grid_size.x, (EnemyGrid.ROWS - grid_size.y) / 2)


## Monsters placed with the boss at the start; ids must be unique.
func starting_mobs(_rng: RandomNumberGenerator) -> Array[EnemyData]:
	return []


## Monsters at fixed cells, placed right after the fixed obstacles: [[EnemyData, Vector2i], ...].
func fixed_mobs(_rng: RandomNumberGenerator) -> Array:
	return []


## Obstacles at fixed cells, placed before anything else: [[ObstacleData, Vector2i], ...]; ids must be unique.
func fixed_obstacles(_rng: RandomNumberGenerator) -> Array:
	return []


## How many of the biome's usual random obstacles join the fight.
func random_obstacle_count() -> int:
	return 4
