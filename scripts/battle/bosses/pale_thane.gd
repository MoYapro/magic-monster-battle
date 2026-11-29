class_name PaleThane extends BossData

# Tundra boss. Skeletons rise again every round. Phase 1 "Rime Fortress": he hides behind
# Ice Walls that regrow every 2 rounds. Phase 2 "Glacial Heart": the walls shatter and he
# freezes one mage per round.

const WALL_SPOTS: Array[Vector2i] = [Vector2i(1, 2), Vector2i(1, 3)]
const WALL_PREFIX := "rime_wall"
const WALL_REGROW_EVERY := 2  # rounds
const SKELETONS := 3


func _init() -> void:
	super("pale_thane_1", "The Pale Thane", 800, Vector2i(2, 2), Color(0.80, 0.88, 0.95))
	label_color = Color.BLACK
	description = "A dead king on a throne of ice. His skeletons never stay down, his walls regrow, " \
			+ "and his gaze freezes the living solid."
	difficulty_rating = 90
	traits = [MonsterTraitArmor.new(20)]
	drop_pool = [SpellFrost.create(), SpellBone.create()]
	action_pool = [
		MonsterActionAttack.new("Rime Lance", 12),
		MonsterActionGlacialGaze.new(),
	]
	phase_actions = {1: [0], 2: [1]}


func fixed_obstacles(_rng: RandomNumberGenerator) -> Array:
	var out := []
	for i in WALL_SPOTS.size():
		out.append([_wall(i), WALL_SPOTS[i]])
	return out


func random_obstacle_count() -> int:
	return 2


static func _wall(i: int) -> IceWall:
	var w := IceWall.new()
	w.id = "%s_%d" % [WALL_PREFIX, i + 1]
	return w


func starting_mobs(_rng: RandomNumberGenerator) -> Array[EnemyData]:
	var mobs: Array[EnemyData] = []
	for i in SKELETONS:
		var s := Skeleton.new()
		s.id = "skeleton_%d" % (i + 1)
		mobs.append(s)
	return mobs


func on_phase_change(state: BattleState, setup: BattleSetup, phase: int, _rng: RandomNumberGenerator) -> void:
	if phase == 2:
		for i in WALL_SPOTS.size():
			state.destroy_obstacle("%s_%d" % [WALL_PREFIX, i + 1], setup)


func on_round_start(state: BattleState, setup: BattleSetup, rng: RandomNumberGenerator) -> void:
	for skeleton: EnemyData in BossRules.dead_of(setup, state, Skeleton):
		BossRules.revive(setup, state, skeleton.id, rng)
	var es := state.enemies[id] as EnemyState
	if es.phase == 1 and state.round % WALL_REGROW_EVERY == 1:
		regrow_walls(state, setup)


func regrow_walls(state: BattleState, setup: BattleSetup) -> void:
	for i in WALL_SPOTS.size():
		var wall_id := "%s_%d" % [WALL_PREFIX, i + 1]
		if state.obstacles.has(wall_id) or not BossRules.fits(setup, state, WALL_SPOTS[i], Vector2i(2, 1)):
			continue
		if setup.get_obstacle(wall_id) == null:
			setup.spawn_obstacle(_wall(i), WALL_SPOTS[i])
		var os := ObstacleState.new()
		os.combatant.hp = setup.get_obstacle(wall_id).max_hp
		os.position = WALL_SPOTS[i]
		state.obstacles[wall_id] = os
