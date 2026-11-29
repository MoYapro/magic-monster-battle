class_name StatusCleanse

# Removes `amount` stacks from every status; statuses without stacks are removed outright.

const MONSTER_AMOUNT := 3  # default for monster actions that cleanse a fixed amount


static func cleanse(statuses: Array, amount: int) -> void:
	if amount <= 0:
		return
	for status: StatusData in statuses:
		status.stacks -= amount
	statuses.assign(statuses.filter(func(s: StatusData) -> bool: return s.stacks > 0))


# Cleanse strength of a modified spell: its mana, or 2 × mana + 3 for fire spells.
static func amount_for(spell: SpellData, count: int = 1) -> int:
	var mana := spell.mana_cost * count
	return 2 * mana + 3 if is_fire(spell) else mana


static func is_fire(spell: SpellData) -> bool:
	return spell != null and spell.tags.has("fire")
