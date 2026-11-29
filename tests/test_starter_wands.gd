extends GutTest


func _rng(seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return rng


func _full_cost(wand: WandData) -> int:
	var cost := 0
	for slot: SpellSlotData in wand.slots:
		if slot.spell != null:
			cost += slot.spell.mana_cost
	return cost


func _deals_damage(wand: WandData) -> bool:
	var ids := {}
	for slot: SpellSlotData in wand.slots:
		if not slot.is_tip and slot.spell != null:
			ids[slot.id] = true
	var events := WandEvaluator.evaluate_chains(WandEvaluator.charged_chains(wand, ids))
	return events.any(func(ev: CastEvent) -> bool: return ev.total_damage > 0)


func _signature(wand: WandData) -> String:
	return ",".join(wand.slots.map(func(s: SpellSlotData) -> String: return s.spell.spell_id if s.spell else "-"))


func test_every_starter_fires_within_the_starting_allowance() -> void:
	for wand: WandData in StarterWands.all():
		assert_lte(_full_cost(wand), RunProgress.STARTER_MANA_ALLOWANCE)


func test_every_starter_has_a_single_tip() -> void:
	for wand: WandData in StarterWands.all():
		assert_eq(wand.get_tip_slot().spell.spell_id, SpellSingle.create().spell_id)


func test_offer_has_the_requested_count_of_different_wands() -> void:
	var offer := StarterWands.offer(4, _rng(1))
	assert_eq(offer.size(), 4)
	var names := offer.map(_signature)
	for n: String in names:
		assert_eq(names.count(n), 1)


func test_every_offer_has_at_least_three_damage_wands() -> void:
	for seed in 50:
		var offer := StarterWands.offer(4, _rng(seed))
		assert_gte(offer.filter(_deals_damage).size(), 3)


func test_offers_are_fresh_wands() -> void:
	var a := StarterWands.offer(4, _rng(2))
	var b := StarterWands.offer(4, _rng(2))
	assert_ne(a[0], b[0])
	assert_ne(a[0].slots[0], b[0].slots[0])
