class_name SlotBlockers

# Rules for the blockers of one wand: blockers is MageState.slot_blockers (slot_id -> SlotBlocker).


static func is_blocked(blockers: Dictionary, slot_id: String) -> bool:
	return blockers.has(slot_id)


# Same kind stacks up (a frozen slot refreezes); a different kind replaces the old blocker.
# Charges already on the slot are lost.
static func add(ms: MageState, slot_id: String, kind: String, stacks: int = 1) -> void:
	var incoming := SlotBlocker.make(kind, stacks)
	var current := ms.slot_blockers.get(slot_id) as SlotBlocker
	if current != null and current.kind == kind:
		current.stacks += incoming.stacks if kind != SlotBlocker.FROZEN else 0
		current.rounds = maxi(current.rounds, incoming.rounds)
	else:
		ms.slot_blockers[slot_id] = incoming
	ms.slot_charges.erase(slot_id)


# Once per round, before monsters act: timed blockers count down and lapse at 0.
static func tick(blockers: Dictionary) -> void:
	for slot_id: String in blockers.keys():
		var b := blockers[slot_id] as SlotBlocker
		if b.rounds == SlotBlocker.NO_TIMER:
			continue
		b.rounds -= 1
		if b.rounds <= 0:
			blockers.erase(slot_id)


# A spell hits the wand: fire thaws every frozen slot, and one bramble stack is torn out.
static func on_wand_hit(blockers: Dictionary, slot_order: Array[String], is_fire: bool) -> void:
	if is_fire:
		remove_kind(blockers, SlotBlocker.FROZEN)
	reduce_kind(blockers, slot_order, SlotBlocker.BRAMBLE, 1)


static func remove_kind(blockers: Dictionary, kind: String) -> void:
	for slot_id: String in blockers.keys():
		if (blockers[slot_id] as SlotBlocker).kind == kind:
			blockers.erase(slot_id)


# Takes up to `amount` stacks of `kind`, slot by slot in wand order; returns what is left over.
static func reduce_kind(blockers: Dictionary, slot_order: Array[String], kind: String, amount: int) -> int:
	for slot_id: String in slot_order:
		var b := blockers.get(slot_id) as SlotBlocker
		if amount <= 0 or b == null or b.kind != kind:
			continue
		var used := mini(amount, b.stacks)
		b.stacks -= used
		amount -= used
		if b.stacks <= 0:
			blockers.erase(slot_id)
	return amount


# A random body slot holding a spell, preferring slots that are still free; "" when none.
static func pick_slot(wand: WandData, blockers: Dictionary, rng: RandomNumberGenerator) -> String:
	var free: Array[String] = []
	var any: Array[String] = []
	for slot: SpellSlotData in wand.slots:
		if slot.is_tip or slot.spell == null:
			continue
		any.append(slot.id)
		if not blockers.has(slot.id):
			free.append(slot.id)
	var pool := free if not free.is_empty() else any
	return "" if pool.is_empty() else pool[rng.randi_range(0, pool.size() - 1)]


static func slot_order(wand: WandData) -> Array[String]:
	var ids: Array[String] = []
	for slot: SpellSlotData in wand.slots:
		ids.append(slot.id)
	return ids
