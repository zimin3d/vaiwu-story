extends Control

signal battle_finished(victory: bool, rewards: Dictionary)

const UiThemeScript := preload("res://scripts/ui_theme.gd")

const COLS := 6
const ROWS := 4
const RANGED_SLUGS := ["rin", "rika", "clover", "vesper", "aoi", "yuki", "unicorn", "kaira", "mora", "elvira"]

var party_slugs: Array[String] = ["rin"]
var _round_num: int = 1
var _player_turn: bool = true
var _selected_hero_idx: int = 0
var _done: bool = false
var _obstacles: Array[Vector2i] = [Vector2i(2, 1), Vector2i(3, 2)]

var _heroes: Array = []
var _enemies: Array = []
var _cell_btns: Dictionary = {} # Vector2i -> Button
var _cell_styles: Dictionary = {}
var _grid_root: Control
var _turn_lbl: Label
var _log_lbl: Label
var _skill_btn: Button
var _end_turn_btn: Button


func setup(p_party: Array[String]) -> void:
	party_slugs = p_party.duplicate()
	if party_slugs.is_empty():
		party_slugs = ["rin"]


func _ready() -> void:
	anchor_left = 0.0; anchor_top = 0.0; anchor_right = 1.0; anchor_bottom = 1.0
	offset_left = 0.0; offset_top = 0.0; offset_right = 0.0; offset_bottom = 0.0

	# Solid ruins base color + bulletproof KEEP_ASPECT_COVERED backdrop (never collapses to grey!)
	var base_bg := ColorRect.new()
	base_bg.color = Color(0.10, 0.11, 0.16, 1.0)
	base_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base_bg)

	var bg := TextureRect.new()
	bg.name = "TacticalBg"
	bg.texture = load("res://assets/floors/floor_ruins.png") as Texture2D
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.05, 0.10, 0.42)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 36; vb.offset_top = 18; vb.offset_right = -36; vb.offset_bottom = -18
	vb.add_theme_constant_override("separation", 12)
	add_child(vb)

	# Top bar
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	vb.add_child(top)

	_turn_lbl = Label.new()
	_turn_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_turn_lbl.add_theme_font_size_override("font_size", 32)
	_turn_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.48))
	top.add_child(_turn_lbl)

	var b_flee := _mk_btn("Отступить", Color(0.54, 0.22, 0.24), 180, 56, 22)
	b_flee.pressed.connect(func():
		if not _done:
			_done = true
			battle_finished.emit(false, {})
	)
	top.add_child(b_flee)

	# Tactical 6x4 Grid Container
	var grid_panel := PanelContainer.new()
	grid_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var gsb := StyleBoxFlat.new()
	gsb.bg_color = Color(0.05, 0.06, 0.11, 0.62)
	gsb.border_color = Color(0.45, 0.65, 0.95, 0.65)
	gsb.border_width_left = 2; gsb.border_width_right = 2; gsb.border_width_top = 2; gsb.border_width_bottom = 2
	gsb.set_corner_radius_all(16)
	gsb.content_margin_left = 14; gsb.content_margin_right = 14; gsb.content_margin_top = 14; gsb.content_margin_bottom = 14
	grid_panel.add_theme_stylebox_override("panel", gsb)
	vb.add_child(grid_panel)

	var grid := GridContainer.new()
	grid.columns = COLS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid_panel.add_child(grid)
	_grid_root = grid

	for y in ROWS:
		for x in COLS:
			var cell := Vector2i(x, y)
			var btn := Button.new()
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
			btn.clip_contents = true
			var sb := StyleBoxFlat.new()
			sb.set_corner_radius_all(12)
			sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 2
			btn.add_theme_stylebox_override("normal", sb)
			btn.add_theme_stylebox_override("hover", sb)
			btn.add_theme_stylebox_override("pressed", sb)
			var cap := cell
			btn.pressed.connect(func(): _on_cell_clicked(cap))
			grid.add_child(btn)
			_cell_btns[cell] = btn
			_cell_styles[cell] = sb

	# Bottom log + tactical controls
	_log_lbl = Label.new()
	_log_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_log_lbl.add_theme_font_size_override("font_size", 24)
	_log_lbl.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	_log_lbl.text = "Выбери героиню: синие клетки — перемещение, красные — атака!"
	vb.add_child(_log_lbl)

	var bot := HBoxContainer.new()
	bot.add_theme_constant_override("separation", 14)
	bot.custom_minimum_size = Vector2(0, 76)
	vb.add_child(bot)

	_skill_btn = _mk_btn("Тактический навык (AoE 1.6x)", Color(0.76, 0.36, 0.18), 0, 72, 24)
	_skill_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skill_btn.pressed.connect(_use_tactical_skill)
	bot.add_child(_skill_btn)

	_end_turn_btn = _mk_btn("Завершить ход отряда", Color(0.20, 0.54, 0.38), 0, 72, 24)
	_end_turn_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_turn_btn.pressed.connect(_end_player_turn)
	bot.add_child(_end_turn_btn)

	_spawn_units()
	_refresh_grid()


func _mk_btn(t: String, col: Color, w: float, h: float, fsz: int) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", fsz)
	UiThemeScript.style_button(b, col, false)
	return b


func _spawn_units() -> void:
	var gs := get_node_or_null("/root/GameState")
	var hero_spawns := [Vector2i(5, 1), Vector2i(5, 2), Vector2i(4, 0)]
	for i in min(party_slugs.size(), 3):
		var slug: String = party_slugs[i]
		var spec: Dictionary = gs.hero_db.get(slug, gs.HERO_DB["rin"]) if gs != null else {"name": slug.capitalize()}
		var mhp := float(gs.get_hero_hp(slug)) if gs != null else 220.0
		_heroes.append({
			"slug": slug, "name": String(spec["name"]), "cell": hero_spawns[i],
			"hp": mhp, "max_hp": mhp, "atk": float(gs.get_hero_atk(slug)) if gs != null else 38.0,
			"move_range": 2, "atk_range": 3 if RANGED_SLUGS.has(slug) else 1,
			"moved": false, "acted": false, "skill_cd": 0, "dead": false,
		})

	var enemy_defs := [
		{"name": "Гоблин", "tex": "res://assets/sprites/monster_goblin_side.png", "cell": Vector2i(0, 1), "hp": 140.0, "atk": 26.0},
		{"name": "Волк",   "tex": "res://assets/sprites/monster_wolf_side.png",   "cell": Vector2i(1, 2), "hp": 165.0, "atk": 32.0},
		{"name": "Скелет", "tex": "res://assets/sprites/monster_skeleton_side.png", "cell": Vector2i(0, 3), "hp": 180.0, "atk": 30.0},
	]
	for ed in enemy_defs:
		_enemies.append({
			"name": String(ed["name"]), "tex": load(String(ed["tex"])) as Texture2D,
			"cell": ed["cell"] as Vector2i, "hp": float(ed["hp"]), "max_hp": float(ed["hp"]),
			"atk": float(ed["atk"]), "dead": false,
		})


func _manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


func _unit_at(cell: Vector2i) -> Dictionary:
	for i in _heroes.size():
		if not bool(_heroes[i]["dead"]) and (_heroes[i]["cell"] as Vector2i) == cell:
			return {"team": "hero", "idx": i}
	for i in _enemies.size():
		if not bool(_enemies[i]["dead"]) and (_enemies[i]["cell"] as Vector2i) == cell:
			return {"team": "enemy", "idx": i}
	return {}


func _is_blocked(cell: Vector2i) -> bool:
	return _obstacles.has(cell) or not _unit_at(cell).is_empty()


func _get_active_hero() -> Dictionary:
	if _selected_hero_idx >= 0 and _selected_hero_idx < _heroes.size() and not bool(_heroes[_selected_hero_idx]["dead"]):
		return _heroes[_selected_hero_idx]
	for i in _heroes.size():
		if not bool(_heroes[i]["dead"]):
			_selected_hero_idx = i
			return _heroes[i]
	return {}


func _on_cell_clicked(cell: Vector2i) -> void:
	if _done or not _player_turn:
		return
	var occ := _unit_at(cell)
	if not occ.is_empty() and String(occ["team"]) == "hero":
		_selected_hero_idx = int(occ["idx"])
		var h: Dictionary = _heroes[_selected_hero_idx]
		_log_lbl.text = "Выбрана %s (Дальн. %d, Ход %s, Атака %s)" % [
			String(h["name"]), int(h["atk_range"]),
			"✓" if not bool(h["moved"]) else "—", "✓" if not bool(h["acted"]) else "—"
		]
		_refresh_grid()
		return

	var ah := _get_active_hero()
	if ah.is_empty():
		return
	var dist := _manhattan(ah["cell"] as Vector2i, cell)

	# Attack enemy in range
	if not occ.is_empty() and String(occ["team"]) == "enemy":
		if bool(ah["acted"]):
			_log_lbl.text = "%s уже атаковала в этот ход! Выбери другую героиню или заверши ход." % String(ah["name"])
			return
		if dist <= int(ah["atk_range"]):
			var e: Dictionary = _enemies[int(occ["idx"])]
			var dmg := int(float(ah["atk"]) * 1.55)
			e["hp"] = float(e["hp"]) - float(dmg)
			ah["acted"] = true
			_log_lbl.text = "⚔️ %s атакует %s на -%d урона!" % [String(ah["name"]), String(e["name"]), dmg]
			if float(e["hp"]) <= 0.0:
				e["dead"] = true
				_log_lbl.text += "  💀 Повержен!"
			_check_victory_or_next()
			_refresh_grid()
		else:
			_log_lbl.text = "Враг слишком далеко (дистанция %d, дальность %d) — подойди ближе!" % [dist, int(ah["atk_range"])]
		return

	# Move to empty reachable blue tile
	if not _is_blocked(cell) and not bool(ah["moved"]) and dist > 0 and dist <= int(ah["move_range"]):
		ah["cell"] = cell
		ah["moved"] = true
		_log_lbl.text = "👣 %s переместилась на позицию (%d, %d)." % [String(ah["name"]), cell.x + 1, cell.y + 1]
		_refresh_grid()


func _use_tactical_skill() -> void:
	if _done or not _player_turn:
		return
	var ah := _get_active_hero()
	if ah.is_empty() or bool(ah["acted"]) or int(ah["skill_cd"]) > 0:
		return
	var hit_any := false
	var gs := get_node_or_null("/root/GameState")
	var smult := float(gs.get_hero_skill_mult(String(ah["slug"]))) if gs != null else 1.0
	var dmg := int(float(ah["atk"]) * 1.65 * smult)
	for e in _enemies:
		if not bool(e["dead"]) and _manhattan(ah["cell"] as Vector2i, e["cell"] as Vector2i) <= int(ah["atk_range"]) + 1:
			e["hp"] = float(e["hp"]) - float(dmg)
			hit_any = true
			if float(e["hp"]) <= 0.0:
				e["dead"] = true
	if not hit_any:
		_log_lbl.text = "Нет врагов в зоне действия тактического навыка (подойди ближе)!"
		return
	ah["acted"] = true
	ah["skill_cd"] = 2
	_log_lbl.text = "✨ %s применила AoE-навык (-%d урона всем врагам в радиусе)!" % [String(ah["name"]), dmg]
	_check_victory_or_next()
	_refresh_grid()


func _check_victory_or_next() -> void:
	var enemies_alive := 0
	for e in _enemies:
		if not bool(e["dead"]): enemies_alive += 1
	if enemies_alive == 0:
		_done = true
		battle_finished.emit(true, {"gold": 175, "ore": 3, "crystal": 2, "essence": 1})
		return
	# Auto-select next hero who hasn't acted yet
	for i in _heroes.size():
		if not bool(_heroes[i]["dead"]) and not bool(_heroes[i]["acted"]):
			_selected_hero_idx = i
			return


func _end_player_turn() -> void:
	if _done or not _player_turn:
		return
	_player_turn = false
	var msgs: Array[String] = []

	for e in _enemies:
		if bool(e["dead"]): continue
		# Find nearest alive hero
		var best_h: Dictionary = {}
		var best_d := 999
		for h in _heroes:
			if bool(h["dead"]): continue
			var d := _manhattan(e["cell"] as Vector2i, h["cell"] as Vector2i)
			if d < best_d:
				best_d = d; best_h = h
		if best_h.is_empty(): break

		# Move up to 2 steps toward nearest hero
		var cur: Vector2i = e["cell"] as Vector2i
		for _step in 2:
			if _manhattan(cur, best_h["cell"] as Vector2i) <= 1:
				break
			var best_next := cur
			var nd := _manhattan(cur, best_h["cell"] as Vector2i)
			for delta in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var cand: Vector2i = cur + delta
				if cand.x >= 0 and cand.x < COLS and cand.y >= 0 and cand.y < ROWS and not _is_blocked(cand):
					var cd := _manhattan(cand, best_h["cell"] as Vector2i)
					if cd < nd:
						nd = cd; best_next = cand
			if best_next == cur:
				break
			cur = best_next
			e["cell"] = cur

		if _manhattan(cur, best_h["cell"] as Vector2i) <= 1:
			var edmg := int(float(e["atk"]))
			best_h["hp"] = float(best_h["hp"]) - float(edmg)
			msgs.append("%s → %s (-%d)" % [String(e["name"]), String(best_h["name"]), edmg])
			if float(best_h["hp"]) <= 0.0:
				best_h["dead"] = true

	var heroes_alive := 0
	for h in _heroes:
		if not bool(h["dead"]):
			heroes_alive += 1
			h["moved"] = false
			h["acted"] = false
			h["skill_cd"] = maxi(0, int(h["skill_cd"]) - 1)
	if heroes_alive == 0:
		_done = true
		battle_finished.emit(false, {})
		return

	_round_num += 1
	_player_turn = true
	_get_active_hero()
	_log_lbl.text = "Раунд %d! Враги: %s" % [_round_num, ", ".join(msgs) if not msgs.is_empty() else "перегруппировались"]
	_refresh_grid()


func _refresh_grid() -> void:
	var ah := _get_active_hero()
	_turn_lbl.text = "ТАКТИЧЕСКИЙ БОЙ 6×4  •  РАУНД %d  •  %s" % [_round_num, "ХОД ОТРЯДА" if _player_turn else "ХОД ВРАГОВ"]
	if not ah.is_empty():
		var cd := int(ah["skill_cd"])
		_skill_btn.disabled = bool(ah["acted"]) or cd > 0
		_skill_btn.text = "Навык (КД %d)" % cd if cd > 0 else "Навык %s (AoE)" % String(ah["name"])

	for y in ROWS:
		for x in COLS:
			var cell := Vector2i(x, y)
			var btn: Button = _cell_btns[cell]
			var sb: StyleBoxFlat = _cell_styles[cell]
			for c in btn.get_children():
				c.queue_free()

			var is_obs := _obstacles.has(cell)
			var occ := _unit_at(cell)
			var dist := _manhattan(ah["cell"] as Vector2i, cell) if not ah.is_empty() else 99

			# Base cell color
			if is_obs:
				sb.bg_color = Color(0.24, 0.22, 0.28, 0.90)
				sb.border_color = Color(0.45, 0.42, 0.52, 0.85)
				var ol := Label.new()
				ol.text = "[Укрытие]"
				ol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				ol.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				ol.set_anchors_preset(Control.PRESET_FULL_RECT)
				ol.add_theme_font_size_override("font_size", 22)
				ol.mouse_filter = Control.MOUSE_FILTER_IGNORE
				btn.add_child(ol)
				continue

			var can_move := (not ah.is_empty()) and (not bool(ah["moved"])) and occ.is_empty() and dist > 0 and dist <= int(ah["move_range"])
			var can_hit := (not ah.is_empty()) and (not bool(ah["acted"])) and (not occ.is_empty()) and String(occ["team"]) == "enemy" and dist <= int(ah["atk_range"])
			var is_sel_hero := (not occ.is_empty()) and String(occ["team"]) == "hero" and int(occ["idx"]) == _selected_hero_idx

			if is_sel_hero:
				sb.bg_color = Color(0.26, 0.34, 0.14, 0.82)
				sb.border_color = Color(1.0, 0.88, 0.26, 1.0)
			elif can_hit:
				sb.bg_color = Color(0.55, 0.14, 0.16, 0.78)
				sb.border_color = Color(1.0, 0.36, 0.36, 0.95)
			elif can_move:
				sb.bg_color = Color(0.14, 0.32, 0.58, 0.68)
				sb.border_color = Color(0.42, 0.76, 1.0, 0.90)
			else:
				sb.bg_color = Color(0.08, 0.10, 0.16, 0.45)
				sb.border_color = Color(0.32, 0.38, 0.52, 0.45)

			if occ.is_empty():
				continue

			var uvb := VBoxContainer.new()
			uvb.set_anchors_preset(Control.PRESET_FULL_RECT)
			uvb.offset_left = 4; uvb.offset_top = 4; uvb.offset_right = -4; uvb.offset_bottom = -4
			uvb.alignment = BoxContainer.ALIGNMENT_CENTER
			uvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(uvb)

			if String(occ["team"]) == "hero":
				var h: Dictionary = _heroes[int(occ["idx"])]
				var spr := TextureRect.new()
				spr.texture = load("res://assets/sprites/sprite_%s_battle_idle_00.png" % String(h["slug"])) as Texture2D
				spr.size_flags_vertical = Control.SIZE_EXPAND_FILL
				spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				if bool(h["acted"]):
					spr.modulate = Color(0.72, 0.75, 0.82)
				uvb.add_child(spr)

				var hl := Label.new()
				hl.text = "%s %d/%d" % [String(h["name"]), int(h["hp"]), int(h["max_hp"])]
				hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				hl.add_theme_font_size_override("font_size", 17)
				hl.add_theme_color_override("font_color", Color(0.55, 0.96, 0.72))
				hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				uvb.add_child(hl)
			else:
				var e: Dictionary = _enemies[int(occ["idx"])]
				var espr := TextureRect.new()
				espr.texture = e["tex"] as Texture2D
				espr.size_flags_vertical = Control.SIZE_EXPAND_FILL
				espr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				espr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				espr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				uvb.add_child(espr)

				var el := Label.new()
				el.text = "%s %d/%d" % [String(e["name"]), int(e["hp"]), int(e["max_hp"])]
				el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				el.add_theme_font_size_override("font_size", 17)
				el.add_theme_color_override("font_color", Color(1.0, 0.56, 0.52))
				el.mouse_filter = Control.MOUSE_FILTER_IGNORE
				uvb.add_child(el)
