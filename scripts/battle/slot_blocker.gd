class_name SlotBlocker

# Something lodged in a wand slot. A blocked slot cannot be charged and acts like an
# uncharged slot when the wand zaps: its spell is skipped and its chain ends there.

const FROZEN := "frozen"    # thaws after FROZEN_ROUNDS rounds, or when a fire spell hits the wand
const BRAMBLE := "bramble"  # each spell hit on the wand removes one stack
const TAINTED := "tainted"  # only Cleanse removes stacks; the slot frees at 0

const FROZEN_ROUNDS := 2
const NO_TIMER := -1

var kind: String
var stacks: int
var rounds: int  # player turns left before it lapses; NO_TIMER = until removed


func _init(p_kind: String, p_stacks: int = 1, p_rounds: int = NO_TIMER) -> void:
	kind = p_kind
	stacks = p_stacks
	rounds = p_rounds


static func make(p_kind: String, p_stacks: int = 1) -> SlotBlocker:
	if p_kind == FROZEN:
		return SlotBlocker.new(FROZEN, 1, FROZEN_ROUNDS)
	return SlotBlocker.new(p_kind, p_stacks)


func copy() -> SlotBlocker:
	return SlotBlocker.new(kind, stacks, rounds)
