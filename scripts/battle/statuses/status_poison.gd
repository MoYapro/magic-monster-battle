class_name StatusPoison extends StatusData

const DISTILL_BOOST_PERCENT := 25  # Distillation raises existing poison by this much, rounded up


func _init(p_stacks: int = 1) -> void:
	stacks = p_stacks
	display_name = "POISON"
	display_color = Color(0.50, 0.20, 0.65)
	icon = "▼"


func get_label() -> String:
	return "POISON %d" % stacks


func on_add_status(_target: StatusTarget, incoming: StatusData) -> void:
	if incoming is StatusPoison:
		stacks += incoming.stacks
		incoming.stacks = 0


func on_turn_end(target: StatusTarget, setup: BattleSetup) -> void:
	if not target.is_alive():
		return
	target.set_hp(max(0, target.get_hp() - get_turn_damage()))
	stacks -= ceili(stacks / 4.0)
	if stacks <= 0:
		target.remove_status(self)
	if target.get_hp() <= 0:
		target.kill(setup)


## A third of the stacks, rounded up; the stacks then shrink by a quarter, so damage falls off.
func get_turn_damage() -> int:
	return ceili(stacks / 3.0)


static func boosted(p_stacks: int, percent: int) -> int:
	return p_stacks + ceili(p_stacks * percent / 100.0)


# Raises the poison already in `statuses` by `percent`, rounded up.
static func boost_in(statuses: Array, percent: int) -> void:
	for status: StatusData in statuses:
		if status is StatusPoison:
			status.stacks = boosted(status.stacks, percent)
