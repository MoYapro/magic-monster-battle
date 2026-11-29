class_name Mudpit extends ObstacleData

const SUBMERGED := "SUBMERGED"  # monsters hidden in the mud surface when the last Mudpit is gone

func _init() -> void:
	super("mudpit", "Mudpit", Vector2i(2, 1), Color(0.30, 0.22, 0.12), 10)
	difficulty_rating = 5
	generation_weight = 14


func on_destroyed(state: BattleState, setup: BattleSetup, _ev: CastEvent) -> void:
	if any_left(state, setup):
		return
	for es: EnemyState in state.enemies.values():
		es.combatant.statuses.assign(es.combatant.statuses.filter(func(s: StatusData) -> bool:
			return not (s is StatusUntargetable and s.display_name == SUBMERGED)))


static func any_left(state: BattleState, setup: BattleSetup) -> bool:
	for obstacle: ObstacleData in setup.obstacles:
		if obstacle is Mudpit and state.obstacles.has(obstacle.id):
			return true
	return false
