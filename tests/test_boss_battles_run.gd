extends GutTest

# Every starter boss battle composes and survives several rounds of zaps and end turns.

const F = preload("res://tests/boss_fixture.gd")
const ROUNDS := 8


func _battle(biome: BiomeData, seed_value: int) -> Array:
	var c := BattleComposer.compose_boss(biome, F.rng(seed_value))
	var enemies: Array[EnemyData] = []
	enemies.assign(c["enemies"])
	var positions: Array[Vector2i] = []
	positions.assign(c["positions"])
	var obstacles: Array[ObstacleData] = []
	obstacles.assign(c["obstacles"])
	var obstacle_positions: Array[Vector2i] = []
	obstacle_positions.assign(c["obstacle_positions"])
	var setup := F.setup(enemies, positions, F.strike(60), obstacles, obstacle_positions)
	var state := F.state(setup)
	setup.roll_intents(state, F.rng(seed_value))
	return [setup, state]


func _play(setup: BattleSetup, state: BattleState) -> BattleState:
	for r in ROUNDS:
		for mage in 3:
			(state.mages[mage] as MageState).slot_charges = {"b": 1, "tip": 1}
			(state.mages[mage] as MageState).combatant.hp = 30
			var zap := ActionZapWand.new(mage, Vector2i((r + mage) % EnemyGrid.COLS, (r * 3 + mage) % EnemyGrid.ROWS))
			zap.rng_seed = r * 10 + mage
			state = zap.apply(state, setup).state
		state = ActionEndTurn.new(r).apply(state, setup).state
	return state


func test_every_boss_battle_plays_through() -> void:
	for biome: BiomeData in BiomesData.by_layer(1):
		for seed_value in 3:
			var battle := _battle(biome, seed_value)
			var state := _play(battle[0], battle[1])
			assert_not_null(state, biome.name)
			assert_gt(state.round, ROUNDS, biome.name)
