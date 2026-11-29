class_name Thornbush extends ObstacleData

const FREEZE_ROUNDS := 2  # a freezing spell stops a Thorn Stag sprout from growing this long

func _init() -> void:
	super("thornbush", "Thornbush", Vector2i(1, 1), Color(0.25, 0.40, 0.10), 12)
	difficulty_rating = 5
	generation_weight = 14


func on_hit(state: BattleState, _setup: BattleSetup, ev: CastEvent) -> void:
	if ev == null or not state.obstacles.has(id):
		return
	if ev.on_hit_effects.any(func(e: Dictionary) -> bool: return e.get("type", "") == "freeze"):
		var statuses := (state.obstacles[id] as ObstacleState).combatant.statuses
		statuses.assign(statuses.filter(func(s: StatusData) -> bool: return not (s is StatusFrozen)))
		statuses.append(StatusFrozen.new(FREEZE_ROUNDS))
