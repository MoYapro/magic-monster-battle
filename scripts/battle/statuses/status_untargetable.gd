class_name StatusUntargetable extends StatusData

# Submerged / burrowed: the monster cannot be targeted or hit, and does not block sight.
# Lasts `stacks` rounds.


func _init(p_stacks: int = 1, p_name: String = "HIDDEN") -> void:
	stacks = p_stacks
	display_name = p_name
	display_color = Color(0.55, 0.50, 0.42)
	icon = "◌"


func on_add_status(_target: StatusTarget, incoming: StatusData) -> void:
	if incoming is StatusUntargetable:
		stacks = maxi(stacks, incoming.stacks)
		incoming.stacks = 0


func on_turn_end(target: StatusTarget, _setup: BattleSetup) -> void:
	stacks -= 1
	if stacks <= 0:
		target.remove_status(self)


static func on(statuses: Array) -> bool:
	return statuses.any(func(s: StatusData) -> bool: return s is StatusUntargetable)
