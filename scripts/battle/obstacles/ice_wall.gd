class_name IceWall extends ObstacleData

func _init() -> void:
	super("ice_wall", "Ice Wall", Vector2i(2, 1), Color(0.70, 0.85, 0.95), 90)
	is_blocking = true
	difficulty_rating = 16
	generation_weight = 8


# A fire spell melts the wall outright and leaves puddles where it stood.
func on_hit(state: BattleState, setup: BattleSetup, ev: CastEvent) -> void:
	if ev == null or not StatusCleanse.is_fire(ev.spell) or not state.obstacles.has(id):
		return
	var os := state.obstacles[id] as ObstacleState
	for cell: Vector2i in EnemyGrid.get_cells_for_enemy(setup.get_obstacle_pos_by_id(id, state), grid_size):
		state.get_cell(cell).ground = GroundType.Type.PUDDLE
	os.combatant.hp = 0
