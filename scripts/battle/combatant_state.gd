class_name CombatantState

var hp: int = 0
var shield: int = 0
var statuses: Array[StatusData] = []


func is_alive() -> bool:
	return hp > 0


func absorb_shield(damage: int) -> int:
	var absorbed := mini(shield, damage)
	shield -= absorbed
	return damage - absorbed


# Shield first, then HP. Returns false when the shield soaked the whole hit:
# such a hit lands none of its on-hit effects.
func take_hit(damage: int) -> bool:
	var landed := not shield_blocks(shield, damage)
	hp = maxi(0, hp - absorb_shield(damage))
	return landed


static func shield_blocks(shield_amount: int, damage: int) -> bool:
	return damage > 0 and shield_amount >= damage


func duplicate() -> CombatantState:
	var s := CombatantState.new()
	s.hp = hp
	s.shield = shield
	for status: StatusData in statuses:
		s.statuses.append(status.copy())
	return s
