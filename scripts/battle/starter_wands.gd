class_name StarterWands

# Crude hand-built starter wands: a straight chain of body spells into a Single tip.
# Each fits the starting mana allowance, and at most one of them deals no damage,
# so any offer of 4 holds at least 3 damage wands.

const TEMPLATES := [
	["Ember", "Ember"],
	["Bone", "Bone"],
	["Venom", "Venom"],
	["Lightning", "Lightning"],
	["Shield"],
]


static func all() -> Array[WandData]:
	var wands: Array[WandData] = []
	for body: Array in TEMPLATES:
		wands.append(build(body))
	return wands


# `count` different starters in random order.
static func offer(count: int, rng: RandomNumberGenerator) -> Array[WandData]:
	var order := range(TEMPLATES.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	var wands: Array[WandData] = []
	for i: int in order.slice(0, count):
		wands.append(build(TEMPLATES[i]))
	return wands


static func build(body: Array) -> WandData:
	var slots: Array[SpellSlotData] = []
	for i in body.size():
		var next_id := "s%d_0" % (i + 1) if i + 1 < body.size() else "tip"
		var slot := SpellSlotData.new("s%d_0" % i, i, 0, next_id)
		slot.spell = _spell(body[i])
		slots.append(slot)
	var tip := SpellSlotData.new("tip", body.size(), 0)
	tip.spell = SpellSingle.create()
	slots.append(tip)
	return WandData.new(slots)


static func _spell(spell_name: String) -> SpellData:
	for spell: SpellData in SpellRegistry.all_body_spells():
		if spell.display_name == spell_name:
			return spell
	return null
