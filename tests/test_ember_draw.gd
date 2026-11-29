extends GutTest


func test_hp_segments_full_hp_no_loss() -> void:
	assert_eq(EmberDraw.hp_segments(30, 0, []), PackedInt32Array([30, 30]))


func test_hp_segments_incoming_hit() -> void:
	assert_eq(EmberDraw.hp_segments(22, 5, []), PackedInt32Array([17, 22]))


func test_hp_segments_incoming_then_status() -> void:
	assert_eq(EmberDraw.hp_segments(22, 5, [2]), PackedInt32Array([15, 20, 22]))


func test_hp_segments_clip_to_current_hp() -> void:
	assert_eq(EmberDraw.hp_segments(6, 9, [2]), PackedInt32Array([0, 6, 6]))


# --- shield span ---

func test_shield_ends_where_hp_ends() -> void:
	assert_eq(EmberDraw.shield_span(20, 5, 30), Vector2i(15, 20))


func test_shield_bigger_than_hp_is_left_aligned() -> void:
	assert_eq(EmberDraw.shield_span(4, 10, 30), Vector2i(0, 10))


func test_shield_never_wider_than_the_bar() -> void:
	assert_eq(EmberDraw.shield_span(30, 50, 30), Vector2i(0, 30))
