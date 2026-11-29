extends Node2D

const SCREEN_W := 1280.0
const SCREEN_H := 720.0
const MARGIN := 40.0
const WAND_PANEL_W := 580.0
const BATTLE_PANEL_W := SCREEN_W - WAND_PANEL_W  # 700.0

const MANA_X := MARGIN
const MAGE_X := MANA_X + ManaDisplay.WIDTH + 8.0
const WAND_X := MAGE_X + MageDisplay.WIDTH + 10.0
const ROW_GAP := 14.0
const BOTTOM_BAR_H := 38.0
const TOP_RESERVE := 58.0  # room for the battle counter and the area banner above the grid

@onready var enemy_grid: EnemyGrid = $EnemyGrid

var _mages: Array[MageData] = []
var _mage_displays: Array[MageDisplay] = []
var _wand_displays: Array[WandDisplay] = []
var _mana_display: ManaDisplay = null
var _panel_height: float = 0.0

var _setup: BattleSetup = null
var _history: BattleHistory = null

var _targeting_wand: WandDisplay = null
var _hovered_mage: MageDisplay = null
var _hovered_wand: WandDisplay = null
var _hovered_cells: Array[Vector2i] = []
var _intent_hover_enemy: String = ""
var _intent_hover_mage: int = -1
var _intent_hover_all_mages: bool = false
var _current_state: BattleState

# debug placement
var _battle_enemies: Array[EnemyData] = []
var _battle_positions: Array[Vector2i] = []
var _battle_obstacles: Array[ObstacleData] = []
var _battle_obstacle_positions: Array[Vector2i] = []
var _place_cls: Variant = null
var _place_obstacle_cls: Variant = null
var _place_size: Vector2i = Vector2i(1, 1)
var _place_id_counter: Dictionary = {}

var _debug_bar: BattleDebugBar = null
var _tooltip_manager: BattleTooltipManager = null
var _floating_damage: FloatingDamage = null
var _chrome: BattleChrome = null
var _turn_blocker: Control = null  # swallows clicks while the monsters attack one by one

const ATTACK_HIT_DELAY := 0.25  # from a monster's swing to its hit showing
const ATTACK_GAP := 0.35        # pause after a hit before the next monster swings


func _ready() -> void:
	_chrome = BattleChrome.new()
	add_child(_chrome)
	_add_end_turn_seal()
	_debug_bar = BattleDebugBar.new()
	add_child(_debug_bar)
	_debug_bar.setup(self)
	_debug_bar.undo_requested.connect(_on_undo_pressed)
	_debug_bar.win_requested.connect(_on_battle_won)
	_debug_bar.reroll_requested.connect(_on_reroll_pressed)
	_debug_bar.clear_requested.connect(_on_clear_pressed)
	_debug_bar.level_changed.connect(_on_level_changed)
	_debug_bar.enemy_selected.connect(_on_enemy_selected)
	_debug_bar.obstacle_selected.connect(_on_obstacle_selected)
	_setup_mage_wand_rows()
	_build_setup()
	_tooltip_manager = BattleTooltipManager.new()
	add_child(_tooltip_manager)
	_tooltip_manager.setup(self, _mage_displays, enemy_grid, _wand_displays)
	_floating_damage = FloatingDamage.new()
	add_child(_floating_damage)
	_add_turn_blocker()


func _add_turn_blocker() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_turn_blocker = Control.new()
	_turn_blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_turn_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_turn_blocker.visible = false
	layer.add_child(_turn_blocker)


func _is_resolving_turn() -> bool:
	return _turn_blocker != null and _turn_blocker.visible


func _add_end_turn_seal() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var seal := WaxSealButton.new()
	seal.position = Vector2(SCREEN_W - 98.0, SCREEN_H - 92.0)
	seal.pressed.connect(_on_end_turn_pressed)
	layer.add_child(seal)


func _refresh_chrome() -> void:
	var turn := _history.turn_number() if _history != null else 1
	_chrome.set_counter(GameState.battle_count + 1, turn)


# --- details overlays ---

func _open_details_at(pos: Vector2) -> void:
	var enemy := enemy_grid.get_enemy_at(enemy_grid.get_cell_at(enemy_grid.to_local(pos)))
	if enemy != null and _current_state.enemies.has(enemy.id):
		_open_monster_details(enemy)
		return
	for i in _mage_displays.size():
		var md := _mage_displays[i]
		if Rect2(md.position, md.get_rect().size).has_point(pos):
			_open_mage_details(i)
			return


func _open_monster_details(enemy: EnemyData) -> void:
	var es := BossRules.shown_state(_current_state, enemy)
	var modal := ModalLayer.new()
	add_child(modal)
	var panel := MonsterDetails.new()
	panel.setup(enemy, es, _area_name(), es.intent.get("target_name", ""), modal.close)
	modal.show_panel(panel)


func _open_mage_details(index: int) -> void:
	var ms := _current_state.mages[index] as MageState
	var modal := ModalLayer.new()
	add_child(modal)
	var panel := MageDetails.new()
	panel.setup(_setup.mages[index], ms, BattleRules.incoming_attack(_current_state, _setup, index),
			MageThreats.for_mage(_current_state, _setup, index), GameState.battle_count, modal.close)
	modal.show_panel(panel)


func _area_name() -> String:
	return GameState.current_biome.name if GameState.current_biome != null else BiomesData.all()[0].name


func _fallen_mages() -> Array[String]:
	var out: Array[String] = []
	for i in _setup.mages.size():
		if BattleRules.is_mage_dead(_current_state, i):
			out.append(_setup.mages[i].name)
	return out


# --- bottom bar handlers ---

func _on_end_turn_pressed() -> void:
	if _is_resolving_turn():
		return
	_cancel_targeting()
	var steps := ActionEndTurn.monster_steps(_history.current_state(), _setup)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_play_monster_turn(steps, _history.push(ActionEndTurn.new(rng.seed)).state)


## Each monster swings and its hit shows before the next one goes; then the full end-of-turn state.
func _play_monster_turn(steps: Array[Dictionary], final_state: BattleState) -> void:
	_turn_blocker.visible = true
	for step: Dictionary in steps:
		enemy_grid.play_attacks([step["enemy_id"]] as Array[String])
		await get_tree().create_timer(ATTACK_HIT_DELAY).timeout
		_show_state(step["state"])
		await get_tree().create_timer(ATTACK_GAP).timeout
	_turn_blocker.visible = false
	_apply_state(final_state)


func _on_undo_pressed() -> void:
	if _is_resolving_turn():
		return
	if _history != null and _history.can_undo():
		_apply_state(_history.undo())


func _on_reroll_pressed() -> void:
	_cancel_targeting()
	_place_cls = null
	_build_setup()


func _on_level_changed(_value: float) -> void:
	_build_setup()


func _on_clear_pressed() -> void:
	_cancel_targeting()
	_place_cls = null
	_place_obstacle_cls = null
	_battle_enemies.clear()
	_battle_positions.clear()
	_battle_obstacles.clear()
	_battle_obstacle_positions.clear()
	_place_id_counter.clear()
	_rebuild_battle()


func _on_enemy_selected(cls: Variant, size: Vector2i) -> void:
	if cls == null:
		_place_cls = null
		return
	_cancel_targeting()
	_place_obstacle_cls = null
	_place_cls = cls
	_place_size = size


func _on_obstacle_selected(cls: Variant, size: Vector2i) -> void:
	if cls == null:
		_place_obstacle_cls = null
		return
	_cancel_targeting()
	_place_cls = null
	_place_obstacle_cls = cls
	_place_size = size


# --- layout ---

func _setup_mage_wand_rows() -> void:
	_mages = _make_mage_data()
	var wand_displays := _create_wand_displays(_make_wand_data())
	_equalize_wand_widths(wand_displays)
	var total_h := _measure_total_height(wand_displays)
	var usable_h := SCREEN_H - BOTTOM_BAR_H
	var start_y := maxf(TOP_RESERVE, MARGIN + (usable_h - MARGIN * 2.0 - total_h) / 2.0)
	_place_mana_bar(start_y, total_h)
	_place_rows(wand_displays, _mages, start_y)
	_position_enemy_grid(start_y, total_h)


func _create_wand_displays(wands: Array[WandData]) -> Array[WandDisplay]:
	var result: Array[WandDisplay] = []
	for wand_data: WandData in wands:
		var wand := WandDisplay.new()
		add_child(wand)
		wand.setup(wand_data)
		result.append(wand)
	return result


func _equalize_wand_widths(wand_displays: Array[WandDisplay]) -> void:
	var widest := 0.0
	for wand in wand_displays:
		widest = maxf(widest, wand.get_display_size().x)
	for wand in wand_displays:
		wand.min_width = widest
		wand.min_height = MageDisplay.MIN_HEIGHT


func _measure_total_height(wand_displays: Array[WandDisplay]) -> float:
	var total := 0.0
	for wand: WandDisplay in wand_displays:
		total += wand.get_display_size().y
	return total + ROW_GAP * (wand_displays.size() - 1)


func _place_mana_bar(start_y: float, total_h: float) -> void:
	_panel_height = total_h
	_mana_display = ManaDisplay.new()
	add_child(_mana_display)
	_mana_display.position = Vector2(MANA_X, start_y)
	_mana_display.setup(10, 10, total_h)


func _place_rows(wand_displays: Array[WandDisplay], mages: Array[MageData], start_y: float) -> void:
	var y := start_y
	for i in wand_displays.size():
		var wand: WandDisplay = wand_displays[i]
		wand.position = Vector2(WAND_X, y)
		wand.tip_pressed.connect(_on_tip_pressed)
		wand.body_slot_clicked.connect(_on_body_slot_clicked)
		wand.body_slot_right_clicked.connect(_on_body_slot_right_clicked)
		_wand_displays.append(wand)
		var mage := MageDisplay.new()
		add_child(mage)
		mage.position = Vector2(MAGE_X, y)
		mage.setup(mages[i], wand.get_display_size().y)
		_mage_displays.append(mage)
		y += wand.get_display_size().y + ROW_GAP


func _position_enemy_grid(panel_top: float, panel_h: float) -> void:
	var cell_h := panel_h / EnemyGrid.ROWS
	enemy_grid.cell_size = Vector2(cell_h, cell_h)
	var grid_w := EnemyGrid.COLS * cell_h
	enemy_grid.position = Vector2(
		WAND_PANEL_W + (BATTLE_PANEL_W - grid_w) / 2.0,
		panel_top
	)
	enemy_grid.queue_redraw()


# --- battle state ---

func _build_setup() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var biome: BiomeData = GameState.current_biome
	if biome == null:
		biome = BiomesData.all()[0]
	enemy_grid.set_ground_tiles(GroundTiles.base_for_biome(biome.name))
	var biome_level: int = _debug_bar.get_level()
	var boss_battle := RunProgress.is_boss_battle(GameState)
	var composition := BattleComposer.compose_boss(biome, rng) if boss_battle \
			else BattleComposer.compose(biome, biome_level, rng)
	enemy_grid.set_title(BattleRules.battle_title(biome, composition["enemies"], boss_battle))
	_battle_enemies = composition["enemies"]
	_battle_positions = composition["positions"]
	_battle_obstacles = composition["obstacles"]
	_battle_obstacle_positions = composition["obstacle_positions"]
	_place_id_counter.clear()
	_setup = BattleSetup.new(_battle_enemies, _battle_positions, _mages, _current_wands(), 10, _battle_obstacles, _battle_obstacle_positions)
	_history = BattleHistory.new(_setup.make_initial_state(), _setup)
	_apply_state(_history.current_state())


func _rebuild_battle() -> void:
	var prev := _history.current_state()
	_setup = BattleSetup.new(_battle_enemies, _battle_positions, _mages, _current_wands(), _setup.max_mana, _battle_obstacles, _battle_obstacle_positions)
	var new_state := _setup.make_initial_state()
	for i in new_state.mages.size():
		var prev_ms := prev.mages[i] as MageState
		var new_ms := new_state.mages[i] as MageState
		new_ms.combatant.hp = prev_ms.combatant.hp
		new_ms.slot_charges = prev_ms.slot_charges.duplicate()
		new_ms.mana_spent = prev_ms.mana_spent
	new_state.mana = prev.mana
	_history = BattleHistory.new(new_state, _setup)
	_apply_state(_history.current_state())


func _apply_state(state: BattleState) -> void:
	_show_state(state)
	match BattleRules.outcome(state, _history.can_undo()):
		BattleRules.Outcome.LOST:
			_on_battle_lost()
		BattleRules.Outcome.WON:
			_on_battle_won()


## Shows `state` on every display without reacting to a win or loss.
func _show_state(state: BattleState) -> void:
	_current_state = state
	BattleRules.sync_current_hp(state, _setup)
	_refresh_enemy_grid(state)
	for i in _setup.mages.size():
		var ms := state.mages[i] as MageState
		var incoming := BattleRules.incoming_attack(state, _setup, i)
		_mage_displays[i].set_status(incoming, ms.combatant.statuses, ms.combatant.shield)
	_mana_display.setup(state.mana, _setup.max_mana, _panel_height)
	_refresh_wand_charges(state)
	_debug_bar.set_undo_enabled(_history.can_undo())
	_refresh_chrome()


func _refresh_wand_charges(state: BattleState) -> void:
	for i in _wand_displays.size():
		var ms := state.mages[i] as MageState
		var charges := {}
		var committed := 0
		for slot: SpellSlotData in _setup.wands[i].slots:
			var c: int = ms.slot_charges.get(slot.id, 0)
			charges[slot.id] = c
			committed += c
		_wand_displays[i].set_charges(charges)
		var webbed := {}
		for slot: SpellSlotData in _setup.wands[i].slots:
			if ms.webbed_slots.has(slot.id):
				webbed[slot.id] = true
		_wand_displays[i].set_webbed(webbed)
		_wand_displays[i].set_blockers(ms.slot_blockers)
		_mage_displays[i].set_mana(ms.mana_spent, _setup.mages[i].mana_allowance)


func _on_battle_lost() -> void:
	_cancel_targeting()
	get_tree().change_scene_to_file("res://scenes/game_over/game_over_screen.tscn")


func _on_battle_won() -> void:
	_cancel_targeting()
	var modal := ModalLayer.new(false)
	add_child(modal)
	var plaque := VictoryPlaque.new()
	plaque.setup("The " + _area_name(), _history.turn_number(), _current_state.dead_enemies.size(), _fallen_mages())
	plaque.claimed.connect(_claim_spoils)
	modal.show_panel(plaque)


func _claim_spoils() -> void:
	RunProgress.record_win(GameState, _mages, _current_wands())
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	RunProgress.generate_loot(GameState, _setup.enemies, rng)
	get_tree().change_scene_to_file("res://scenes/level_up/level_up_screen.tscn")


func _current_wands() -> Array[WandData]:
	var wands: Array[WandData] = []
	for wd: WandDisplay in _wand_displays:
		wands.append(wd.get_wand_data())
	return wands


func _refresh_enemy_grid(state: BattleState) -> void:
	enemy_grid.clear_enemies()
	var intents: Dictionary = {}
	var armors: Dictionary = {}
	var blocks: Dictionary = {}
	var shields: Dictionary = {}
	var statuses: Dictionary = {}
	for i in _setup.enemies.size():
		var enemy := _setup.enemies[i]
		if not state.enemies.has(enemy.id):
			continue
		var es := BossRules.shown_state(state, enemy)
		enemy_grid.place_enemy(enemy, _setup.get_enemy_pos(i, state))
		if not es.intent.is_empty():
			intents[enemy.id] = es.intent
		if es.armor > 0:
			armors[enemy.id] = es.armor
		if es.block > 0:
			blocks[enemy.id] = es.block
		if es.combatant.shield > 0:
			shields[enemy.id] = es.combatant.shield
		if not es.combatant.statuses.is_empty():
			statuses[enemy.id] = es.combatant.statuses
	var effective_obstacle_positions: Array[Vector2i] = []
	var obstacle_hp: Dictionary = {}
	for i in _setup.obstacles.size():
		effective_obstacle_positions.append(_setup.get_obstacle_pos(i, state))
		var oid := _setup.obstacles[i].id
		if state.obstacles.has(oid):
			obstacle_hp[oid] = (state.obstacles[oid] as ObstacleState).combatant.hp
	enemy_grid.set_obstacles(_setup.obstacles, effective_obstacle_positions, obstacle_hp)
	enemy_grid.set_intents(intents)
	enemy_grid.set_armors(armors)
	enemy_grid.set_blocks(blocks)
	enemy_grid.set_shields(shields)
	enemy_grid.set_statuses(statuses)
	var ground: Dictionary = {}
	for pos: Vector2i in state.cells:
		ground[pos] = (state.cells[pos] as CellState).ground
	enemy_grid.set_ground(ground)


# --- targeting ---

func _on_body_slot_clicked(wand: WandDisplay, slot_id: String) -> void:
	if _targeting_wand != null:
		_fire_at_wand(_wand_displays.find(wand))
		_cancel_targeting()
		return
	var mage_index := _wand_displays.find(wand)
	if BattleRules.is_mage_dead(_history.current_state(), mage_index):
		return
	_apply_state(_history.push(ActionAddMana.new(mage_index, slot_id)).state)


func _on_body_slot_right_clicked(wand: WandDisplay, slot_id: String) -> void:
	if _targeting_wand != null:
		return
	var mage_index := _wand_displays.find(wand)
	if BattleRules.is_mage_dead(_history.current_state(), mage_index):
		return
	_apply_state(_history.push(ActionRemoveMana.new(mage_index, slot_id)).state)


func _on_tip_pressed(wand: WandDisplay) -> void:
	if _targeting_wand == wand:
		_cancel_targeting()
		return
	if _targeting_wand != null:
		_fire_at_wand(_wand_displays.find(wand))
		_cancel_targeting()
		return
	var mage_index := _wand_displays.find(wand)
	match BattleRules.tip_click(_history.current_state(), _setup, mage_index):
		BattleRules.TipClick.TARGET:
			_start_targeting(wand)  # tipless wands fire as a single-cell hit
		BattleRules.TipClick.ADD_MANA:
			var tip_id := _setup.wands[mage_index].get_tip_slot().id
			_apply_state(_history.push(ActionAddMana.new(mage_index, tip_id)).state)


func _start_targeting(wand: WandDisplay) -> void:
	_clear_intent_hover()
	_targeting_wand = wand
	enemy_grid.set_highlighted(true)
	for m in _mage_displays:
		m.set_highlighted(true)
	for w in _wand_displays:
		w.set_highlighted(true)


func _cancel_targeting() -> void:
	_clear_hover()
	_targeting_wand = null
	enemy_grid.set_highlighted(false)
	for m in _mage_displays:
		m.set_highlighted(false)
	for w in _wand_displays:
		w.set_highlighted(false)


func _clear_hover() -> void:
	if _hovered_mage != null:
		_hovered_mage.set_hovered(false)
		_hovered_mage = null
	if _hovered_wand != null:
		_hovered_wand.set_hovered(false)
		_hovered_wand = null
	if not _hovered_cells.is_empty():
		enemy_grid.set_hovered_cells([])
		_hovered_cells.clear()


func _update_intent_hover(mouse: Vector2) -> void:
	var cell := enemy_grid.get_cell_at(enemy_grid.to_local(mouse))
	var hovered_id := ""
	if cell.x >= 0:
		var enemy := enemy_grid.get_enemy_at(cell)
		if enemy != null:
			hovered_id = enemy.id
	if hovered_id == _intent_hover_enemy:
		return
	_clear_intent_hover()
	_intent_hover_enemy = hovered_id
	if hovered_id != "":
		var es := _history.current_state().enemies.get(hovered_id) as EnemyState
		var intent: Dictionary = es.intent if es != null else {}
		if intent.get("all_mages", false):
			_intent_hover_all_mages = true
			for d: MageDisplay in _mage_displays:
				d.set_highlighted(true)
		else:
			_intent_hover_mage = intent.get("target", -1)
			if _intent_hover_mage >= 0 and _intent_hover_mage < _mage_displays.size():
				_mage_displays[_intent_hover_mage].set_highlighted(true)
	queue_redraw()


func _clear_intent_hover() -> void:
	if _intent_hover_all_mages:
		for d: MageDisplay in _mage_displays:
			d.set_highlighted(false)
		_intent_hover_all_mages = false
	elif _intent_hover_mage >= 0 and _intent_hover_mage < _mage_displays.size():
		_mage_displays[_intent_hover_mage].set_highlighted(false)
	_intent_hover_enemy = ""
	_intent_hover_mage = -1
	queue_redraw()


func _draw() -> void:
	if _intent_hover_enemy == "":
		return
	var targets: Array[int] = []
	if _intent_hover_all_mages:
		for i in _mage_displays.size():
			targets.append(i)
	elif _intent_hover_mage >= 0:
		targets.append(_intent_hover_mage)
	if targets.is_empty():
		return
	var from := _get_enemy_scene_center(_intent_hover_enemy)
	var color := Palette.COLOR_TARGET_FLASH
	for t in targets:
		var to := _mage_displays[t].position + _mage_displays[t].get_rect().get_center()
		draw_line(from, to, color, 2.5, true)
		var dir := (to - from).normalized()
		var perp := Vector2(-dir.y, dir.x)
		var tip := to - dir * 4.0
		draw_line(tip - dir * 10.0 + perp * 6.0, tip, color, 2.5, true)
		draw_line(tip - dir * 10.0 - perp * 6.0, tip, color, 2.5, true)


## Where a damage number for `enemy_id` floats, in global coordinates; Vector2.INF if unknown.
func _enemy_float_pos(enemy_id: String) -> Vector2:
	if not _setup.enemies.any(func(e: EnemyData) -> bool: return e.id == enemy_id):
		return Vector2.INF
	return to_global(_get_enemy_scene_center(enemy_id))


func _get_enemy_scene_center(enemy_id: String) -> Vector2:
	for i in _setup.enemies.size():
		if _setup.enemies[i].id == enemy_id:
			var enemy := _setup.enemies[i]
			var pos := _setup.get_enemy_pos(i, _current_state)
			var px := Vector2(pos) * enemy_grid.cell_size
			var ps := Vector2(enemy.grid_size) * enemy_grid.cell_size
			return enemy_grid.position + px + ps * 0.5
	return Vector2.ZERO


func _update_hover(mouse: Vector2) -> void:
	_clear_hover()
	var cell := enemy_grid.get_cell_at(enemy_grid.to_local(mouse))
	if cell.x >= 0:
		var tip := _targeting_wand.get_tip_spell()
		var pattern: Array[Vector2i] = [Vector2i(0, 0)]
		if tip != null and not tip.hit_pattern.is_empty():
			pattern = tip.hit_pattern
		_hovered_cells = enemy_grid.get_hit_cells(cell, pattern)
		enemy_grid.set_hovered_cells(_hovered_cells,
				not _setup.has_line_of_sight(cell, _current_state))
		return
	for mage in _mage_displays:
		if mage.get_rect().has_point(mage.to_local(mouse)):
			_hovered_mage = mage
			mage.set_hovered(true)
			return
	for wand in _wand_displays:
		if Rect2(Vector2.ZERO, wand.get_display_size()).has_point(wand.to_local(mouse)):
			_hovered_wand = wand
			wand.set_hovered(true)
			return


func _enemy_occupied_cells() -> Dictionary:
	var sizes: Array[Vector2i] = []
	for e: EnemyData in _battle_enemies:
		sizes.append(e.grid_size)
	return BattleRules.occupied_cells(_battle_positions, sizes)


func _obstacle_occupied_cells() -> Dictionary:
	var sizes: Array[Vector2i] = []
	for o: ObstacleData in _battle_obstacles:
		sizes.append(o.grid_size)
	return BattleRules.occupied_cells(_battle_obstacle_positions, sizes)


func _place_obstacle_at(cell: Vector2i) -> void:
	var occupied := _enemy_occupied_cells()
	occupied.merge(_obstacle_occupied_cells())
	if not BattleRules.can_place(cell, _place_size, occupied):
		return
	var obstacle: ObstacleData = _place_obstacle_cls.new()
	var base_id := obstacle.display_name.to_lower().replace(" ", "_")
	_place_id_counter[base_id] = _place_id_counter.get(base_id, 0) + 1
	obstacle.id = base_id + "_" + str(_place_id_counter[base_id])
	_battle_obstacles.append(obstacle)
	_battle_obstacle_positions.append(cell)
	_rebuild_battle()
	_debug_bar.reset_obstacle_dropdown()
	_place_obstacle_cls = null


func _place_enemy_at(cell: Vector2i) -> void:
	if not BattleRules.can_place(cell, _place_size, _enemy_occupied_cells()):
		return
	var enemy: EnemyData = _place_cls.new()
	var base_id := enemy.display_name.to_lower().replace(" ", "_")
	_place_id_counter[base_id] = _place_id_counter.get(base_id, 0) + 1
	enemy.id = base_id + "_" + str(_place_id_counter[base_id])
	_battle_enemies.append(enemy)
	_battle_positions.append(cell)
	_rebuild_battle()
	_debug_bar.reset_place_dropdown()
	_place_cls = null


## A right-click always leaves aim mode first; it is not consumed, so it still does its normal job
## (e.g. taking mana back out of a spell slot).
func _input(event: InputEvent) -> void:
	if _targeting_wand != null and event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_RIGHT:
		_cancel_targeting()


func _unhandled_input(event: InputEvent) -> void:
	if _is_resolving_turn():
		return
	if event is InputEventKey and event.pressed \
			and event.keycode == KEY_Z and event.ctrl_pressed:
		_on_undo_pressed()
		get_viewport().set_input_as_handled()
		return

	if _place_cls != null or _place_obstacle_cls != null:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			enemy_grid.set_hovered_cells([])
			_debug_bar.reset_place_dropdown()
			_debug_bar.reset_obstacle_dropdown()
			_place_cls = null
			_place_obstacle_cls = null
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseMotion:
			var cell := enemy_grid.get_cell_at(enemy_grid.to_local((event as InputEventMouseMotion).position))
			var cells: Array[Vector2i] = []
			if cell.x >= 0:
				for dx in range(_place_size.x):
					for dy in range(_place_size.y):
						cells.append(cell + Vector2i(dx, dy))
			enemy_grid.set_hovered_cells(cells)
			return
		if event is InputEventMouseButton and event.pressed \
				and event.button_index == MOUSE_BUTTON_LEFT:
			var cell := enemy_grid.get_cell_at(enemy_grid.to_local((event as InputEventMouseButton).position))
			if cell.x >= 0:
				enemy_grid.set_hovered_cells([])
				if _place_cls != null:
					_place_enemy_at(cell)
				else:
					_place_obstacle_at(cell)
				get_viewport().set_input_as_handled()
			return

	if _targeting_wand == null:
		if event is InputEventMouseMotion:
			var pos := (event as InputEventMouseMotion).position
			_update_intent_hover(pos)
			_tooltip_manager.update(pos, _current_state, _setup)
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_open_details_at((event as InputEventMouseButton).position)
		return

	if event is InputEventMouseMotion:
		var pos := (event as InputEventMouseMotion).position
		_update_hover(pos)
		_tooltip_manager.update(pos, _current_state, _setup)
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_cancel_targeting()
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventMouseButton and event.pressed
			and event.button_index == MOUSE_BUTTON_LEFT):
		return

	var mouse := (event as InputEventMouseButton).position

	var cell := enemy_grid.get_cell_at(enemy_grid.to_local(mouse))
	if cell.x >= 0:
		get_viewport().set_input_as_handled()
		if not _setup.has_line_of_sight(cell, _current_state):
			return
		_fire_at_cell(cell)
		_cancel_targeting()
		return

	for mage in _mage_displays:
		if mage.get_rect().has_point(mage.to_local(mouse)):
			get_viewport().set_input_as_handled()
			_fire_at_mage(_mage_displays.find(mage))
			_cancel_targeting()
			return

	for wand in _wand_displays:
		if Rect2(Vector2.ZERO, wand.get_display_size()).has_point(wand.to_local(mouse)):
			get_viewport().set_input_as_handled()
			_fire_at_wand(_wand_displays.find(wand))
			_cancel_targeting()
			return

	_cancel_targeting()


func _fire_at_cell(cell: Vector2i) -> void:
	var mage_index := _wand_displays.find(_targeting_wand)
	var result := _history.push(ActionZapWand.new(mage_index, cell))
	if not result.cast_events.is_empty():
		_floating_damage.spawn_events(result.cast_events, get_global_mouse_position(), _enemy_float_pos)
	_apply_state(result.state)


func _fire_at_mage(target_mage_index: int) -> void:
	var mage_index := _wand_displays.find(_targeting_wand)
	var result := _history.push(ActionZapWand.new(mage_index, Vector2i(-1, -1), target_mage_index))
	if not result.cast_events.is_empty():
		_floating_damage.spawn_events(result.cast_events, get_global_mouse_position(), _enemy_float_pos)
	_apply_state(result.state)


func _fire_at_wand(target_wand_index: int) -> void:
	var mage_index := _wand_displays.find(_targeting_wand)
	var result := _history.push(ActionZapWand.new(mage_index, Vector2i(-1, -1), -1, target_wand_index))
	if not result.cast_events.is_empty():
		_floating_damage.spawn_events(result.cast_events, get_global_mouse_position(), _enemy_float_pos)
	_apply_state(result.state)


# --- data factories ---

func _make_mage_data() -> Array[MageData]:
	if not GameState.mages.is_empty():
		return GameState.mages
	return [
		MageData.new("Lyra", 30),
		MageData.new("Eron", 30),
		MageData.new("Vael", 30),
	]


func _make_wand_data() -> Array[WandData]:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var result: Array[WandData] = []
	for i in _mages.size():
		var w: WandData = GameState.wands[i] if i < GameState.wands.size() else null
		result.append(w if w != null else WandGenerator.generate(rng))
	return result
