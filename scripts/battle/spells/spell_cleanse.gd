class_name SpellCleanse

static func create() -> SpellData:
	var s := SpellData.new("Cleanse", "Cl", ["cleanse"], Color(0.85, 0.92, 0.95), [], "", 0, 0,
			"The next spell strips stacks of every status from its target: as many as that spell's mana. "
			+ "A fire spell burns hotter instead: 2 × mana + 3 stacks, and its own fire is spent on the cleansing.")
	s.spell_id = "cleanse"
	s.spell_type = "modifier"
	s.modifier_effect = {"type": "cleanse"}
	return s
