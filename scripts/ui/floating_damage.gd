class_name FloatingDamage extends CanvasLayer

const FLOAT_DIST := 55.0
const HOLD_SECS := 0.5
const FADE_SECS := 0.8


func _init() -> void:
	layer = 20


const LINE_STEP := 26.0
const LABEL_W := 160.0


## Spawns one number per enemy hit, centred on that enemy (`enemy_center` maps an enemy id to a
## position, Vector2.INF when unknown); events that hit no enemy float up from `origin`.
func spawn_events(events: Array, origin: Vector2, enemy_center := Callable()) -> void:
	for entry: Dictionary in labels_for(events, origin, enemy_center):
		_spawn(entry["text"], entry["color"], entry["pos"], entry["centered"])


static func labels_for(events: Array, origin: Vector2, enemy_center := Callable()) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var per_enemy: Dictionary = {}  # enemy id -> labels already placed on it
	var at_origin := 0
	for ev: CastEvent in events:
		var placed := false
		for hit: Dictionary in ev.hits:
			var center: Vector2 = enemy_center.call(hit["enemy_id"]) if enemy_center.is_valid() else Vector2.INF
			if center == Vector2.INF:
				continue
			var n: int = per_enemy.get(hit["enemy_id"], 0)
			per_enemy[hit["enemy_id"]] = n + 1
			out.append({"text": _hit_text(ev, hit["damage"]), "color": _color_for(ev),
					"pos": center + Vector2(0.0, n * -LINE_STEP), "centered": true})
			placed = true
		if placed:
			continue
		var text := _text_for(ev)
		if text.is_empty():
			continue
		out.append({"text": text, "color": _color_for(ev),
				"pos": origin + Vector2(0.0, at_origin * -LINE_STEP), "centered": false})
		at_origin += 1
	return out


static func _hit_text(ev: CastEvent, damage: int) -> String:
	var name := ev.spell.display_name if ev.spell != null else "???"
	return "%s  %d" % [name, damage] if damage > 0 else name


func _spawn(text: String, color: Color, pos: Vector2, centered := false) -> void:
	var label := Label.new()
	label.text = text
	label.position = pos
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size = Vector2(LABEL_W, LINE_STEP)
		label.position = pos - label.size * 0.5
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Palette.COLOR_TEXT_SHADOW)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(label)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - FLOAT_DIST, HOLD_SECS + FADE_SECS)
	tween.tween_property(label, "modulate:a", 0.0, FADE_SECS).set_delay(HOLD_SECS)
	tween.chain().tween_callback(label.queue_free)


static func _text_for(ev: CastEvent) -> String:
	match ev.type:
		CastEvent.Type.PROJECTILE:
			var name := ev.spell.display_name if ev.spell != null else "???"
			if ev.shown_damage() > 0:
				return "%s  %d" % [name, ev.shown_damage()]
			return name
		CastEvent.Type.FIZZLE:
			return "Fizzle"
		CastEvent.Type.BACKFIRE:
			return "Backfire!  %d" % ev.backfire_damage
	return ""


static func _color_for(ev: CastEvent) -> Color:
	match ev.type:
		CastEvent.Type.PROJECTILE:
			return Palette.COLOR_DAMAGE_HIT
		CastEvent.Type.FIZZLE:
			return Palette.COLOR_DAMAGE_FIZZLE
		CastEvent.Type.BACKFIRE:
			return Palette.COLOR_DAMAGE_BACKFIRE
	return Color.WHITE
