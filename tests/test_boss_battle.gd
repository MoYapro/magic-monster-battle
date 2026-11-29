extends GutTest


class MobBoss extends BossData:
	func _init() -> void:
		super("mob_boss_1", "Mob Boss", 300, Vector2i(2, 2), Color.RED)
		action_pool = [MonsterActionAttack.new("Hit", 5)]

	func starting_mobs(_rng: RandomNumberGenerator) -> Array[EnemyData]:
		var g := Goblin.new()
		g.id = "goblin_9"
		return [g]

	func fixed_obstacles(_rng: RandomNumberGenerator) -> Array:
		var b := Barrel.new()
		b.id = "barrel_9"
		return [[b, Vector2i(0, 0)]]


func _biome(layer: int = 1) -> BiomeData:
	var b := BiomeData.new("Testland", "", Color.WHITE, Vector2i.ZERO, layer, [])
	b.boss = MobBoss
	b.obstacle_pool = [Stone]
	return b


func test_tenth_battle_of_a_starter_biome_is_the_boss() -> void:
	assert_true(BiomesData.is_boss_battle(_biome(), {"Testland": 9}))
	assert_false(BiomesData.is_boss_battle(_biome(), {"Testland": 8}))
	assert_false(BiomesData.is_boss_battle(_biome(), {"Testland": 10}))


func test_no_boss_battle_outside_layer_one_or_without_boss() -> void:
	assert_false(BiomesData.is_boss_battle(_biome(2), {"Testland": 9}))
	var plain := _biome()
	plain.boss = null
	assert_false(BiomesData.is_boss_battle(plain, {"Testland": 9}))


func test_winning_the_boss_battle_beats_the_biome() -> void:
	var run: Object = load("res://scripts/game_state.gd").new()
	run.current_biome = BiomesData.get_by_name("Desert")
	run.battle_count_by_biome = {"Desert": 9}
	assert_false(BiomesData.is_beaten("Desert", run.battle_count_by_biome))
	RunProgress.record_win(run, [] as Array[MageData], [] as Array[WandData])
	assert_true(BiomesData.is_beaten("Desert", run.battle_count_by_biome))
	assert_true(BiomesData.unlocked(run.battle_count_by_biome).any(
			func(b: BiomeData) -> bool: return b.name == "Pyramids"))
	run.free()


func test_compose_boss_places_boss_obstacles_and_mobs_without_overlap() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var c := BattleComposer.compose_boss(_biome(), rng)
	var enemies: Array = c["enemies"]
	assert_true(enemies[0] is MobBoss)
	assert_eq(c["positions"][0], Vector2i(3, 2))
	assert_true(enemies.any(func(e: EnemyData) -> bool: return e.id == "goblin_9"))
	assert_eq(c["obstacle_positions"][0], Vector2i(0, 0))
	var sizes: Array[Vector2i] = []
	var positions: Array[Vector2i] = []
	for i in enemies.size():
		sizes.append((enemies[i] as EnemyData).grid_size)
		positions.append(c["positions"][i])
	for i in c["obstacles"].size():
		sizes.append((c["obstacles"][i] as ObstacleData).grid_size)
		positions.append(c["obstacle_positions"][i])
	var cells := 0
	for s: Vector2i in sizes:
		cells += s.x * s.y
	assert_eq(BattleRules.occupied_cells(positions, sizes).size(), cells)


func test_path_card_names_the_boss() -> void:
	assert_eq(RunProgress.approach_text(_biome(), {"Testland": 9}), "Boss · Mob Boss")
	assert_eq(RunProgress.approach_text(_biome(), {"Testland": 2}), "Approach 3 of 10")


func test_battle_title_names_the_boss() -> void:
	var enemies: Array = [MobBoss.new()]
	assert_eq(BattleRules.battle_title(_biome(), enemies, true), "Testland · Mob Boss")
	assert_eq(BattleRules.battle_title(_biome(), enemies, false), "Testland")
