class_name CragArbalester extends EnemyData

func _init() -> void:
	super("crag_arbalester_1", "Crag Arbalester", 35, Vector2i(1, 1), Color(0.48, 0.46, 0.40))
	description = "An armoured crossbowman who holds the mountain pass. Bolted to his post behind the rocks, " \
			+ "he never gives ground and picks off anyone who climbs into his sights."
	main_role = MonsterRole.Type.DAMAGE
	difficulty_rating = 24
	traits = [MonsterTraitArmor.new(10), MonsterTraitAnchored.new()]
	drop_pool = [SpellSunder.create(), SpellLightning.create()]
	action_pool = [
		MonsterActionAttack.new("Crossbow Bolt", 8),
	]
