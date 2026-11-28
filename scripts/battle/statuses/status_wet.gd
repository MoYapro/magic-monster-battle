class_name StatusWet extends StatusData

const MAX_STACKS := 10
const SHATTER_DAMAGE_PER_STACK := 2  # freezing a wet target deals this per wet stack
const SHATTER_WET_PER_FROZEN := 4    # ...and adds one frozen turn per this many wet stacks


func _init(p_stacks: int = 1) -> void:
	stacks = mini(p_stacks, MAX_STACKS)
	display_name = "WET"
	display_color = Color(0.25, 0.55, 0.90)
	icon = "▼"


func get_label() -> String:
	return "WET %d" % stacks


func on_add_status(target: StatusTarget, incoming: StatusData) -> void:
	if incoming is StatusWet:
		stacks = mini(stacks + incoming.stacks, MAX_STACKS)
		incoming.stacks = 0
	elif incoming is StatusFrozen:
		_shatter(target, incoming)
	elif incoming is StatusFire:
		var absorbed := mini(stacks, incoming.stacks)
		stacks -= absorbed
		incoming.stacks -= absorbed
		if stacks <= 0:
			target.remove_status(self)


# Freezing a wet target: the water freezes into it, dealing damage and adding frozen turns.
func _shatter(target: StatusTarget, frozen: StatusData) -> void:
	frozen.stacks += stacks / SHATTER_WET_PER_FROZEN
	target.set_hp(maxi(0, target.get_hp() - stacks * SHATTER_DAMAGE_PER_STACK))
	target.remove_status(self)


func on_turn_end(target: StatusTarget, _setup: BattleSetup) -> void:
	stacks -= 1
	if stacks <= 0:
		target.remove_status(self)
