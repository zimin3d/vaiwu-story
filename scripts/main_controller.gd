extends Node

const Battle3DScript := preload("res://scripts/battle_3d_party.gd")
const BattleSurvivalScript := preload("res://scripts/battle_survival.gd")
const BattleDuelScript := preload("res://scripts/battle_duel.gd")
const CharacterApiScript := preload("res://scripts/character_api_client.gd")

var _ui: CanvasLayer
var _screen_root: Control
var _battle_holder: Node
var _api_client: Node
var _active_battle: Node = null
var _active_node_id: String = ""
var _selected_map_node_id: String = "village_oak"
var _active_town_node: Dictionary = {}
var _town_tod_idx: int = 1 # 0=Утро, 1=День, 2=Вечер, 3=Ночь
var _portraits: Dictionary = {}
var _api_catalog: Array = []
var _api_status: String = "Нажми «Обновить каталог», чтобы загрузить список персонажей с сервера."


func _ready() -> void:
	for slug in GameState.HERO_ORDER:
		var t := load("res://assets/portraits/portrait_%s.png" % slug) as Texture2D
		if t != null:
			_portraits[slug] = t

	_battle_holder = Node.new()
	add_child(_battle_holder)

	_api_client = CharacterApiScript.new()
	add_child(_api_client)
	_api_client.catalog_loaded.connect(_on_api_catalog_loaded)
	_api_client.character_downloaded.connect(_on_api_char_downloaded)

	_ui = CanvasLayer.new()
	add_child(_ui)

	_screen_root = Control.new()
	_screen_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_screen_root)

	_show_title_screen()


func _clear_screen() -> void:
	for c in _screen_root.get_children():
		c.queue_free()


func _make_bg(path: String, dim_alpha: float = 0.55) -> void:
	var bg := TextureRect.new()
	bg.texture = load(path) as Texture2D
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_screen_root.add_child(bg)

	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.04, 0.09, dim_alpha)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen_root.add_child(dim)


func _mk_btn(text: String, col: Color, w: float = 360.0, h: float = 76.0, font_sz: int = 28) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", font_sz)
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(16)
	sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 2
	sb.border_color = col.lightened(0.28)
	b.add_theme_stylebox_override("normal", sb)
	var hb := sb.duplicate() as StyleBoxFlat
	hb.bg_color = col.lightened(0.14)
	b.add_theme_stylebox_override("hover", hb)
	b.add_theme_stylebox_override("pressed", hb)
	var db := sb.duplicate() as StyleBoxFlat
	db.bg_color = Color(0.16, 0.16, 0.22, 0.65)
	db.border_color = Color(0.28, 0.28, 0.36, 0.5)
	b.add_theme_stylebox_override("disabled", db)
	return b


# ============================================================================
# 1. ГЛАВНЫЙ ЭКРАН (TITLE SCREEN)
# ============================================================================
func _show_title_screen() -> void:
	_clear_screen()
	_make_bg("res://assets/backgrounds/party_bg_ruins_pano.png", 0.42)

	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 90; hb.offset_top = 60; hb.offset_right = -90; hb.offset_bottom = -60
	hb.add_theme_constant_override("separation", 60)
	_screen_root.add_child(hb)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 18)
	hb.add_child(left)

	var title := Label.new()
	title.text = "VAIWU STORY"
	title.add_theme_font_size_override("font_size", 86)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
	left.add_child(title)

	var sub := Label.new()
	sub.text = "Глава 1: Путь Оукхейвена  •  Аниме-RPG"
	sub.add_theme_font_size_override("font_size", 28)
	sub.add_theme_color_override("font_color", Color(0.82, 0.88, 1.0))
	left.add_child(sub)

	var spacer := Control.new(); spacer.custom_minimum_size = Vector2(0, 20)
	left.add_child(spacer)

	var btn_new := _mk_btn("Новая игра", Color(0.18, 0.60, 0.36), 440, 82, 32)
	btn_new.pressed.connect(func():
		GameState.reset_new_game()
		GameState.save_to_slot(0)
		_show_world_map()
	)
	left.add_child(btn_new)

	var btn_cont := _mk_btn("Продолжить", Color(0.24, 0.46, 0.82), 440, 78, 30)
	btn_cont.disabled = not GameState.has_any_save()
	btn_cont.pressed.connect(func():
		var latest := GameState.get_latest_slot()
		if latest >= 0 and GameState.load_from_slot(latest):
			_show_world_map()
	)
	left.add_child(btn_cont)

	var btn_load := _mk_btn("Загрузить", Color(0.32, 0.36, 0.62), 440, 74, 28)
	btn_load.pressed.connect(func(): _show_saves_screen(false, true))
	left.add_child(btn_load)

	var btn_chars := _mk_btn("Персонажи (%d/%d)" % [GameState.unlocked_heroes.size(), GameState.HERO_ORDER.size()], Color(0.52, 0.28, 0.64), 440, 74, 28)
	btn_chars.pressed.connect(func(): _show_characters_screen(true))
	left.add_child(btn_chars)

	var btn_set := _mk_btn("Настройки", Color(0.26, 0.28, 0.38), 440, 70, 26)
	btn_set.pressed.connect(func(): _show_settings_screen(true))
	left.add_child(btn_set)

	var right := TextureRect.new()
	right.texture = load("res://assets/sprites/sprite_rin_battle_idle_00.png") as Texture2D
	right.custom_minimum_size = Vector2(680, 680)
	right.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	right.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(right)


# ============================================================================
# 2. ЗАГРУЗКА / СОХРАНЕНИЕ (5 СЛОТОВ + АВТОСЕЙВ)
# ============================================================================
func _show_saves_screen(save_mode: bool, from_title: bool) -> void:
	_clear_screen()
	_make_bg("res://assets/backgrounds/party_bg_ruins_pano.png", 0.78)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 100; vb.offset_top = 44; vb.offset_right = -100; vb.offset_bottom = -44
	vb.add_theme_constant_override("separation", 18)
	_screen_root.add_child(vb)

	var hdr := Label.new()
	hdr.text = "СОХРАНИТЬ ИГРУ" if save_mode else "ЗАГРУЗИТЬ СОХРАНЕНИЕ"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 42)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
	vb.add_child(hdr)

	var start_slot := 1 if save_mode else 0
	for s in range(start_slot, 6):
		var sum := GameState.get_slot_summary(s)
		var slot_idx := s
		var label_prefix := "АВТОСЕЙВ" if s == 0 else "СЛОТ %d" % s
		var desc := "Пустой слот"
		if not sum.is_empty():
			desc = "Глава %d  •  Золото: %d  •  Героинь: %d  •  %s" % [
				int(sum.get("chapter", 1)), int(sum.get("gold", 0)),
				(sum.get("unlocked_heroes", []) as Array).size(), String(sum.get("timestamp", ""))
			]
		var btn := _mk_btn("%s  —  %s" % [label_prefix, desc], Color(0.16, 0.22, 0.38) if not sum.is_empty() else Color(0.12, 0.13, 0.20), 1200, 96, 26)
		if not save_mode and sum.is_empty():
			btn.disabled = true
		btn.pressed.connect(func():
			if save_mode:
				GameState.save_to_slot(slot_idx)
				_show_saves_screen(true, from_title)
			else:
				if GameState.load_from_slot(slot_idx):
					_show_world_map()
		)
		vb.add_child(btn)

	var back := _mk_btn("Назад", Color(0.42, 0.26, 0.30), 280, 72, 26)
	back.pressed.connect(func():
		if from_title: _show_title_screen()
		else: _show_world_map()
	)
	vb.add_child(back)


# ============================================================================
# 3. ПЕРСОНАЖИ (ОТКРЫТЫЕ ГЕРОИНИ + ВЫБОР ПАТИ)
# ============================================================================
func _show_characters_screen(from_title: bool) -> void:
	_clear_screen()
	_make_bg("res://assets/backgrounds/party_bg_forest_pano.png", 0.80)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 60; vb.offset_top = 34; vb.offset_right = -60; vb.offset_bottom = -34
	vb.add_theme_constant_override("separation", 18)
	_screen_root.add_child(vb)

	var hdr := Label.new()
	hdr.text = "ПЕРСОНАЖИ (%d/%d открыто)  •  Нажми на открытую героиню, чтобы добавить/убрать из пати" % [GameState.unlocked_heroes.size(), GameState.HERO_ORDER.size()]
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 32)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
	vb.add_child(hdr)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	vb.add_child(grid)

	for slug in GameState.hero_order:
		var spec: Dictionary = GameState.hero_db[slug]
		var unlocked := GameState.unlocked_heroes.find(slug) >= 0
		var in_party := GameState.party.find(slug) >= 0
		var card := Button.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(16)
		sb.border_width_left = 3; sb.border_width_right = 3; sb.border_width_top = 3; sb.border_width_bottom = 3
		sb.bg_color = Color(0.13, 0.15, 0.26, 0.96) if unlocked else Color(0.07, 0.07, 0.11, 0.88)
		sb.border_color = (spec["color"] as Color) if in_party else (Color(0.45, 0.50, 0.68) if unlocked else Color(0.22, 0.22, 0.28))
		card.add_theme_stylebox_override("normal", sb)
		var s_cap: String = String(slug)
		card.pressed.connect(func():
			if not unlocked: return
			var pos := GameState.party.find(s_cap)
			if pos >= 0 and GameState.party.size() > 1:
				GameState.party.remove_at(pos)
			elif pos < 0 and GameState.party.size() < 3:
				GameState.party.append(s_cap)
			_show_characters_screen(from_title)
		)
		grid.add_child(card)

		var chb := HBoxContainer.new()
		chb.set_anchors_preset(Control.PRESET_FULL_RECT)
		chb.offset_left = 14; chb.offset_top = 12; chb.offset_right = -14; chb.offset_bottom = -12
		chb.add_theme_constant_override("separation", 14)
		chb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(chb)

		var port := TextureRect.new()
		port.custom_minimum_size = Vector2(150, 150)
		port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		port.mouse_filter = Control.MOUSE_FILTER_IGNORE
		port.texture = GameState.load_portrait_texture(slug)
		if not unlocked:
			port.modulate = Color(0.12, 0.12, 0.16, 0.85)
		chb.add_child(port)

		var cvb := VBoxContainer.new()
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvb.alignment = BoxContainer.ALIGNMENT_CENTER
		cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chb.add_child(cvb)

		var nl := Label.new()
		nl.text = String(spec["name"]) if unlocked else "???"
		nl.add_theme_font_size_override("font_size", 28)
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(nl)

		var il := Label.new()
		if unlocked:
			il.text = "%s\nОружие +%d  •  АТК %d\nHP %d  •  Доверие %d" % [
				String(spec["role"]), int(GameState.weapon_levels.get(slug, 1)),
				GameState.get_hero_atk(slug), GameState.get_hero_hp(slug), int(GameState.hero_bond.get(slug, 1))
			]
		else:
			il.text = "Закрыто:\n%s" % String(spec["unlock_hint"])
		il.add_theme_font_size_override("font_size", 19)
		il.add_theme_color_override("font_color", Color(0.78, 0.84, 0.96))
		il.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(il)

		if in_party:
			var bl := Label.new()
			bl.text = "✓ В ОТРЯДЕ"
			bl.add_theme_font_size_override("font_size", 20)
			bl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.32))
			bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cvb.add_child(bl)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 18)
	vb.add_child(foot)

	var back := _mk_btn("Назад", Color(0.42, 0.26, 0.30), 260, 70, 26)
	back.pressed.connect(func():
		if from_title: _show_title_screen()
		else: _show_world_map()
	)
	foot.add_child(back)

	var b_api := _mk_btn("☁️ Скачать персонажей (API)", Color(0.20, 0.50, 0.78), 440, 70, 26)
	b_api.pressed.connect(func(): _show_api_download_screen(from_title))
	foot.add_child(b_api)


func _show_api_download_screen(from_title: bool) -> void:
	_clear_screen()
	_make_bg("res://assets/backgrounds/party_bg_ruins_pano.png", 0.82)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 80; vb.offset_top = 40; vb.offset_right = -80; vb.offset_bottom = -40
	vb.add_theme_constant_override("separation", 18)
	_screen_root.add_child(vb)

	var hdr := Label.new()
	hdr.text = "☁️ СЕРВЕР ПЕРСОНАЖЕЙ (API)"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 40)
	hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	vb.add_child(hdr)

	var url_row := HBoxContainer.new()
	url_row.add_theme_constant_override("separation", 14)
	vb.add_child(url_row)

	var url_edit := LineEdit.new()
	url_edit.text = String(GameState.settings.get("api_base_url", "http://192.168.0.176:8000"))
	url_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	url_edit.custom_minimum_size = Vector2(0, 68)
	url_edit.add_theme_font_size_override("font_size", 26)
	url_row.add_child(url_edit)

	var b_fetch := _mk_btn("🔄 Обновить каталог", Color(0.20, 0.54, 0.82), 320, 68, 24)
	b_fetch.pressed.connect(func():
		var u := url_edit.text.strip_edges()
		GameState.settings["api_base_url"] = u
		_api_status = "Подключение к %s/api/characters ..." % u
		_api_client.fetch_catalog(u)
		_show_api_download_screen(from_title)
	)
	url_row.add_child(b_fetch)

	var st_lbl := Label.new()
	st_lbl.text = _api_status
	st_lbl.add_theme_font_size_override("font_size", 24)
	st_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	vb.add_child(st_lbl)

	var list_vb := VBoxContainer.new()
	list_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 14)
	vb.add_child(list_vb)

	for item in _api_catalog:
		var cd: Dictionary = item
		var slug: String = String(cd.get("slug", ""))
		var installed := GameState.hero_db.has(slug)
		var b := _mk_btn(
			"%s (%s)  •  %s  —  %s" % [
				String(cd.get("name", slug)), slug, String(cd.get("role", "")),
				"✓ Скачано" if installed else "⬇ Скачать"
			],
			Color(0.18, 0.48, 0.34) if installed else Color(0.22, 0.36, 0.62), 1100, 78, 24
		)
		var c_cap: Dictionary = cd
		b.pressed.connect(func():
			_api_status = "Скачиваю персонажа %s ..." % String(c_cap.get("name", ""))
			_api_client.download_character(String(GameState.settings.get("api_base_url", "")), c_cap)
			_show_api_download_screen(from_title)
		)
		list_vb.add_child(b)

	var back := _mk_btn("Назад к персонажам", Color(0.42, 0.26, 0.30), 340, 70, 26)
	back.pressed.connect(func(): _show_characters_screen(from_title))
	vb.add_child(back)


func _on_api_catalog_loaded(ok: bool, characters: Array, error_msg: String) -> void:
	if ok:
		_api_catalog = characters
		_api_status = "Загружено персонажей с сервера: %d" % characters.size()
	else:
		_api_status = error_msg
	_show_api_download_screen(false)


func _on_api_char_downloaded(ok: bool, slug: String, error_msg: String) -> void:
	if ok:
		_api_status = "✓ Персонаж «%s» скачан и добавлен в Кодекс!" % slug
	else:
		_api_status = "Ошибка загрузки: %s" % error_msg
	_show_api_download_screen(false)


# ============================================================================
# 4. НАСТРОЙКИ
# ============================================================================
func _show_settings_screen(from_title: bool) -> void:
	_clear_screen()
	_make_bg("res://assets/backgrounds/party_bg_ruins_pano.png", 0.80)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.offset_left = -360; vb.offset_right = 360; vb.offset_top = -260; vb.offset_bottom = 260
	vb.add_theme_constant_override("separation", 22)
	_screen_root.add_child(vb)

	var hdr := Label.new()
	hdr.text = "НАСТРОЙКИ"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 44)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
	vb.add_child(hdr)

	var spd_btn := _mk_btn("Скорость боя по умолчанию: %s" % ("2x" if float(GameState.settings["battle_speed"]) > 1.5 else "1x"), Color(0.22, 0.36, 0.58), 680, 78, 28)
	spd_btn.pressed.connect(func():
		GameState.settings["battle_speed"] = 2.0 if float(GameState.settings["battle_speed"]) < 1.5 else 1.0
		_show_settings_screen(from_title)
	)
	vb.add_child(spd_btn)

	var auto_btn := _mk_btn("Автобой по умолчанию: %s" % ("ВКЛ" if bool(GameState.settings["auto_battle"]) else "ВЫКЛ"), Color(0.18, 0.52, 0.34), 680, 78, 28)
	auto_btn.pressed.connect(func():
		GameState.settings["auto_battle"] = not bool(GameState.settings["auto_battle"])
		_show_settings_screen(from_title)
	)
	vb.add_child(auto_btn)

	var back := _mk_btn("Назад", Color(0.42, 0.26, 0.30), 680, 74, 28)
	back.pressed.connect(func():
		if from_title: _show_title_screen()
		else: _show_world_map()
	)
	vb.add_child(back)


# ============================================================================
# 5. КАРТА ПУТЕШЕСТВИЯ (WORLD MAP — ГЛАВА 1)
# ============================================================================
func _show_world_map() -> void:
	_clear_screen()
	_make_bg("res://assets/ui/world_map_bg.png", 0.22)

	# Top resource bar
	var top := Panel.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 92
	var ts := StyleBoxFlat.new(); ts.bg_color = Color(0.06, 0.07, 0.14, 0.92)
	top.add_theme_stylebox_override("panel", ts)
	_screen_root.add_child(top)

	var res_lbl := Label.new()
	res_lbl.position = Vector2(28, 24)
	res_lbl.text = "Глава 1   |   💰 %d   ⛏ Руда: %d   💎 Кристалл: %d   ✨ Эссенция: %d   🧪 Зелья: %d" % [
		GameState.gold, GameState.ore, GameState.crystal, GameState.essence, GameState.potions
	]
	res_lbl.add_theme_font_size_override("font_size", 28)
	res_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	top.add_child(res_lbl)

	var top_btns := HBoxContainer.new()
	top_btns.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_btns.offset_left = -640; top_btns.offset_top = 14; top_btns.offset_right = -24; top_btns.offset_bottom = 78
	top_btns.alignment = BoxContainer.ALIGNMENT_END
	top_btns.add_theme_constant_override("separation", 12)
	top.add_child(top_btns)

	var b_party := _mk_btn("Персонажи", Color(0.50, 0.28, 0.62), 190, 58, 22)
	b_party.pressed.connect(func(): _show_characters_screen(false))
	top_btns.add_child(b_party)

	var b_save := _mk_btn("Сохранить", Color(0.20, 0.48, 0.74), 180, 58, 22)
	b_save.pressed.connect(func(): _show_saves_screen(true, false))
	top_btns.add_child(b_save)

	var b_menu := _mk_btn("Меню", Color(0.36, 0.26, 0.34), 140, 58, 22)
	b_menu.pressed.connect(_show_title_screen)
	top_btns.add_child(b_menu)

	# Roads between map nodes
	var map_area := Control.new()
	map_area.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_area.offset_top = 96; map_area.offset_bottom = -148
	_screen_root.add_child(map_area)

	var vp := get_viewport().get_visible_rect().size
	var map_w := vp.x
	var map_h := vp.y - 244.0
	var node_pos_map: Dictionary = {}
	for n in GameState.CHAPTER1_NODES:
		var p: Vector2 = n["pos"]
		node_pos_map[String(n["id"])] = Vector2(p.x * map_w, p.y * map_h)

	for edge in GameState.CHAPTER1_EDGES:
		var a_id: String = String(edge[0])
		var b_id: String = String(edge[1])
		var both_open := GameState.is_node_unlocked(a_id) and GameState.is_node_unlocked(b_id)
		var line := Line2D.new()
		line.width = 9.0 if both_open else 6.0
		line.default_color = Color(1.0, 0.88, 0.45, 0.88) if both_open else Color(0.22, 0.22, 0.28, 0.55)
		line.add_point(node_pos_map[a_id] as Vector2)
		line.add_point(node_pos_map[b_id] as Vector2)
		map_area.add_child(line)

	# Ensure selected node is valid
	if GameState.get_node_by_id(_selected_map_node_id).is_empty():
		_selected_map_node_id = "village_oak"

	# Picture-based Interactive Map Nodes (village -> trade town -> royal citadel scale!)
	for n in GameState.CHAPTER1_NODES:
		var nid: String = String(n["id"])
		var unlocked := GameState.is_node_unlocked(nid)
		var done := GameState.completed_nodes.find(nid) >= 0
		var is_sel := nid == _selected_map_node_id
		var sz := float(n.get("size", 124))
		var pos: Vector2 = node_pos_map[nid] as Vector2

		var node_btn := Button.new()
		node_btn.custom_minimum_size = Vector2(sz + 24.0, sz + 44.0)
		node_btn.size = Vector2(sz + 24.0, sz + 44.0)
		node_btn.position = pos - Vector2((sz + 24.0) * 0.5, (sz + 24.0) * 0.5)
		var nsb := StyleBoxFlat.new()
		nsb.bg_color = Color(0.08, 0.08, 0.14, 0.58 if is_sel else 0.25)
		nsb.set_corner_radius_all(20)
		nsb.border_width_left = 4 if is_sel else 2
		nsb.border_width_right = 4 if is_sel else 2
		nsb.border_width_top = 4 if is_sel else 2
		nsb.border_width_bottom = 4 if is_sel else 2
		nsb.border_color = Color(1.0, 0.88, 0.28) if is_sel else (Color(0.55, 0.90, 0.65, 0.85) if done else (Color(0.85, 0.88, 1.0, 0.55) if unlocked else Color(0.3, 0.3, 0.36, 0.4)))
		node_btn.add_theme_stylebox_override("normal", nsb)
		node_btn.add_theme_stylebox_override("hover", nsb)
		node_btn.add_theme_stylebox_override("pressed", nsb)
		var cap_id: String = nid
		node_btn.pressed.connect(func():
			_selected_map_node_id = cap_id
			_show_world_map()
		)
		map_area.add_child(node_btn)

		var nvb := VBoxContainer.new()
		nvb.set_anchors_preset(Control.PRESET_FULL_RECT)
		nvb.offset_left = 6; nvb.offset_top = 4; nvb.offset_right = -6; nvb.offset_bottom = -4
		nvb.alignment = BoxContainer.ALIGNMENT_CENTER
		nvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node_btn.add_child(nvb)

		var ic := TextureRect.new()
		ic.texture = load(String(n["icon"])) as Texture2D
		ic.custom_minimum_size = Vector2(sz, sz)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not unlocked:
			ic.modulate = Color(0.28, 0.28, 0.34, 0.78)
		nvb.add_child(ic)

		var badge_panel := PanelContainer.new()
		badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(0.05, 0.06, 0.12, 0.90)
		bsb.set_corner_radius_all(8)
		bsb.content_margin_left = 6; bsb.content_margin_right = 6; bsb.content_margin_top = 2; bsb.content_margin_bottom = 2
		badge_panel.add_theme_stylebox_override("panel", bsb)
		nvb.add_child(badge_panel)

		var lbl := Label.new()
		lbl.text = "%s%s" % [String(n["name"]), " ✓" if done else ("" if unlocked else " 🔒")]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 18)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62) if is_sel else Color(0.95, 0.96, 1.0))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_panel.add_child(lbl)

	# Bottom 2-step UX preview dock for selected node
	var sel_node := GameState.get_node_by_id(_selected_map_node_id)
	var sel_unlocked := GameState.is_node_unlocked(_selected_map_node_id)
	var dock := Panel.new()
	dock.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_top = -142
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.06, 0.07, 0.14, 0.94)
	dsb.border_width_top = 3
	dsb.border_color = Color(1.0, 0.86, 0.34, 0.78)
	dock.add_theme_stylebox_override("panel", dsb)
	_screen_root.add_child(dock)

	var dhb := HBoxContainer.new()
	dhb.set_anchors_preset(Control.PRESET_FULL_RECT)
	dhb.offset_left = 28; dhb.offset_top = 14; dhb.offset_right = -28; dhb.offset_bottom = -14
	dhb.add_theme_constant_override("separation", 24)
	dock.add_child(dhb)

	var dic := TextureRect.new()
	dic.texture = load(String(sel_node["icon"])) as Texture2D
	dic.custom_minimum_size = Vector2(108, 108)
	dic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dhb.add_child(dic)

	var dvb := VBoxContainer.new()
	dvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dvb.alignment = BoxContainer.ALIGNMENT_CENTER
	dhb.add_child(dvb)

	var dtitle := Label.new()
	dtitle.text = String(sel_node["name"])
	dtitle.add_theme_font_size_override("font_size", 32)
	dtitle.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
	dvb.add_child(dtitle)

	var ddesc := Label.new()
	ddesc.text = String(sel_node["desc"]) if sel_unlocked else "🔒 Локация закрыта — пройди предыдущую точку маршрута!"
	ddesc.add_theme_font_size_override("font_size", 23)
	ddesc.add_theme_color_override("font_color", Color(0.86, 0.90, 0.98))
	dvb.add_child(ddesc)

	var go_btn := _mk_btn("Отправиться →" if sel_unlocked else "🔒 Закрыто", Color(0.18, 0.62, 0.36), 310, 88, 28)
	go_btn.disabled = not sel_unlocked
	var sel_cap: Dictionary = sel_node
	go_btn.pressed.connect(func(): _enter_map_node(sel_cap))
	dhb.add_child(go_btn)


func _enter_map_node(n: Dictionary) -> void:
	_active_node_id = String(n["id"])
	GameState.current_node_id = _active_node_id
	var ntype: String = String(n["type"])
	if ntype == "town":
		_active_town_node = n
		_show_town_screen(0)
	elif ntype == "story":
		_show_story_event()
	elif ntype == "survival":
		_start_survival_battle()
	elif ntype == "duel":
		_start_duel_battle()
	elif ntype == "party3d" or ntype == "boss3d":
		_start_party3d_battle(int(n["stage"]), ntype == "boss3d")


# ============================================================================
# 6. ГОРОДА И ДЕРЕВНИ (ПРОГРЕССИЯ: ДЕРЕВНЯ -> ГОРОД ВАЛДЕН -> СТОЛИЦА СОЛАРИС)
# ============================================================================
func _show_town_screen(tab: int = 0) -> void:
	_clear_screen()
	if _active_town_node.is_empty():
		_active_town_node = GameState.get_node_by_id("village_oak")
	var town_name: String = String(_active_town_node.get("name", "Деревня Оукхейвен"))
	var town_tier: int = int(_active_town_node.get("tier", 1))
	var town_bg: String = String(_active_town_node.get("bg", "res://assets/ui/town_village_bg.png"))
	if town_tier == 1:
		var tod_bgs := [
			"res://assets/ui/town_village_morning.png",
			"res://assets/ui/town_village_bg.png",
			"res://assets/ui/town_village_evening.png",
			"res://assets/ui/town_village_night.png",
		]
		town_bg = String(tod_bgs[_town_tod_idx % tod_bgs.size()])
	var max_wlv := GameState.get_town_max_weapon_lv(town_tier)
	_make_bg(town_bg, 0.36)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 70; vb.offset_top = 36; vb.offset_right = -70; vb.offset_bottom = -36
	vb.add_theme_constant_override("separation", 20)
	_screen_root.add_child(vb)

	var tier_tag := "Маленькая деревня" if town_tier == 1 else ("Укреплённый город" if town_tier == 2 else "Столица королевства")
	var hdr := Label.new()
	hdr.text = "🏠 %s (%s)   |   💰 %d   ⛏ %d   💎 %d   🧪 %d" % [
		town_name.to_upper(), tier_tag, GameState.gold, GameState.ore, GameState.crystal, GameState.potions
	]
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 32)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
	vb.add_child(hdr)

	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 18)
	vb.add_child(tabs)

	var b_shop := _mk_btn("🛒 Лавка" if town_tier == 1 else "🛒 Рынок", Color(0.22, 0.52, 0.42) if tab == 0 else Color(0.18, 0.22, 0.34), 280, 70, 26)
	b_shop.pressed.connect(func(): _show_town_screen(0))
	tabs.add_child(b_shop)

	var b_forge := _mk_btn("⚒ Кузница (до +%d)" % max_wlv, Color(0.76, 0.42, 0.18) if tab == 1 else Color(0.18, 0.22, 0.34), 310, 70, 24)
	b_forge.pressed.connect(func(): _show_town_screen(1))
	tabs.add_child(b_forge)

	var b_tavern := _mk_btn("🔥 Костёр" if town_tier == 1 else "🍻 Таверна", Color(0.50, 0.28, 0.64) if tab == 2 else Color(0.18, 0.22, 0.34), 240, 70, 25)
	b_tavern.pressed.connect(func(): _show_town_screen(2))
	tabs.add_child(b_tavern)

	if town_tier == 1:
		var tod_names := ["🌅 Утро", "☀️ День", "🌇 Вечер", "🌙 Ночь"]
		var b_tod := _mk_btn(String(tod_names[_town_tod_idx % tod_names.size()]), Color(0.28, 0.34, 0.54), 210, 70, 24)
		b_tod.pressed.connect(func():
			_town_tod_idx = (_town_tod_idx + 1) % 4
			_show_town_screen(tab)
		)
		tabs.add_child(b_tod)

	var b_back := _mk_btn("🗺 На карту", Color(0.32, 0.36, 0.56), 220, 70, 25)
	b_back.pressed.connect(_show_world_map)
	tabs.add_child(b_back)

	var content := VBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 16)
	vb.add_child(content)

	if tab == 0:
		var items: Array = [
			{"label": "🧪 Купить Зелье HP (+110 HP в дуэлях) — 40 золота", "cost": 40, "act": "pot", "min_tier": 1},
			{"label": "⛏ Купить Руду (для заточки оружия) — 35 золота", "cost": 35, "act": "ore", "min_tier": 1},
			{"label": "💎 Купить Кристалл (только в городах) — 60 золота", "cost": 60, "act": "cry", "min_tier": 2},
			{"label": "🎁 Подарок героиням (+1 Доверие всем в пати) — 90 золота", "cost": 90, "act": "gift", "min_tier": 2},
		]
		for it in items:
			var min_t: int = int(it["min_tier"])
			var cost: int = int(it["cost"])
			var act: String = String(it["act"])
			var locked_by_tier := town_tier < min_t
			var txt_lbl: String = String(it["label"]) + ("  [Доступно в Валдене]" if locked_by_tier else "")
			var b := _mk_btn(txt_lbl, Color(0.18, 0.36, 0.54), 1080, 82, 24)
			b.disabled = locked_by_tier or GameState.gold < cost
			b.pressed.connect(func():
				if locked_by_tier or GameState.gold < cost: return
				GameState.gold -= cost
				if act == "pot": GameState.potions += 1
				elif act == "ore": GameState.ore += 1
				elif act == "cry": GameState.crystal += 1
				elif act == "gift":
					for s in GameState.party:
						GameState.hero_bond[s] = int(GameState.hero_bond.get(s, 1)) + 1
				GameState.save_to_slot(0)
				_show_town_screen(0)
			)
			content.add_child(b)
	elif tab == 1:
		for slug in GameState.unlocked_heroes:
			var spec: Dictionary = GameState.hero_db[slug]
			var wlv: int = int(GameState.weapon_levels.get(slug, 1))
			var g_cost := 50 * wlv
			var o_cost := wlv
			var s_cap: String = String(slug)
			var at_cap := wlv >= max_wlv
			var cap_hint := "  [Предел кузницы! Иди в более крупный город]" if at_cap else "  |  Цена: %d золота, %d руды" % [g_cost, o_cost]
			var b := _mk_btn(
				"⚒ %s — %s (+%d → +%d)%s" % [
					String(spec["name"]), String(spec["weapon"]), wlv, wlv + 1, cap_hint
				],
				Color(0.58, 0.32, 0.16), 1180, 82, 23
			)
			b.disabled = at_cap or GameState.gold < g_cost or GameState.ore < o_cost
			b.pressed.connect(func():
				if at_cap or GameState.gold < g_cost or GameState.ore < o_cost: return
				GameState.gold -= g_cost
				GameState.ore -= o_cost
				GameState.weapon_levels[s_cap] = wlv + 1
				GameState.save_to_slot(0)
				_show_town_screen(1)
			)
			content.add_child(b)
	else:
		var info := Label.new()
		if town_tier == 1:
			info.text = "Уютный костёр в деревне Оукхейвен. Можно перевести дух и сохранить прогресс."
		elif town_tier == 2:
			info.text = "Шумная таверна Валдена. Здесь собираются искатели приключений перед походом в руины."
		else:
			info.text = "Столица Соларис! Ты прошёл Главу 1 — в Главе 2 здесь откроется твой личный Дом героинь!"
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info.add_theme_font_size_override("font_size", 28)
		content.add_child(info)

		var b_rest := _mk_btn("☕ Отдохнуть и сохраниться (Автосейв)", Color(0.22, 0.56, 0.36), 640, 84, 28)
		b_rest.pressed.connect(func():
			GameState.save_to_slot(0)
			_show_town_screen(2)
		)
		content.add_child(b_rest)

		var b_slot := _mk_btn("💾 Выбрать слот сохранения (1–5)", Color(0.26, 0.42, 0.72), 640, 84, 28)
		b_slot.pressed.connect(func(): _show_saves_screen(true, false))
		content.add_child(b_slot)


# ============================================================================
# 7. СЮЖЕТНАЯ СЦЕНКА (СТАРЫЙ МОСТ — ОТКРЫТИЕ АКАНЭ И ХИНЫ)
# ============================================================================
func _show_story_event() -> void:
	_clear_screen()
	_make_bg("res://assets/backgrounds/party_bg_forest_pano.png", 0.55)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 100; vb.offset_top = 60; vb.offset_right = -100; vb.offset_bottom = -60
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 28)
	_screen_root.add_child(vb)

	var ports := HBoxContainer.new()
	ports.alignment = BoxContainer.ALIGNMENT_CENTER
	ports.add_theme_constant_override("separation", 40)
	vb.add_child(ports)

	for slug in ["rin", "akane", "hina"]:
		var tr := TextureRect.new()
		tr.texture = _portraits[slug] as Texture2D
		tr.custom_minimum_size = Vector2(260, 260)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ports.add_child(tr)

	var box := Panel.new()
	box.custom_minimum_size = Vector2(0, 240)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.07, 0.14, 0.92)
	sb.border_width_left = 3; sb.border_width_right = 3; sb.border_width_top = 3; sb.border_width_bottom = 3
	sb.border_color = Color(1.0, 0.84, 0.34)
	sb.set_corner_radius_all(18)
	box.add_theme_stylebox_override("panel", sb)
	vb.add_child(box)

	var txt := Label.new()
	txt.set_anchors_preset(Control.PRESET_FULL_RECT)
	txt.offset_left = 36; txt.offset_top = 24; txt.offset_right = -36; txt.offset_bottom = -24
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD
	txt.add_theme_font_size_override("font_size", 30)
	txt.text = "Аканэ и Хина: «Эй, Рин! Ты одна пробилась через лесную засаду? Дальше в Древних руинах опасно — возьми нас в отряд! Втроём мы разнесём любого стража!»\n\n★ К отряду присоединились: Аканэ (Быстрая, Огонь) и Хина (Быстрая, Ветер)!"
	box.add_child(txt)

	var ok := _mk_btn("Принять в отряд и вернуться на карту!", Color(0.18, 0.64, 0.36), 620, 84, 30)
	ok.pressed.connect(func():
		GameState.unlock_hero("akane")
		GameState.unlock_hero("hina")
		GameState.mark_node_completed("old_bridge")
		_show_world_map()
	)
	vb.add_child(ok)


# ============================================================================
# 8. ЗАПУСК 3 ТИПОВ БОЯ И ОБРАБОТКА РЕЗУЛЬТАТОВ
# ============================================================================
func _start_party3d_battle(stage_idx: int, is_boss: bool) -> void:
	_clear_screen()
	_screen_root.visible = false
	var b: Node3D = Battle3DScript.new()
	b.setup(stage_idx, is_boss, GameState.party)
	b.battle_finished.connect(_on_battle_finished)
	_active_battle = b
	_battle_holder.add_child(b)


func _start_survival_battle() -> void:
	_clear_screen()
	var b: Control = BattleSurvivalScript.new()
	b.setup(GameState.party[0])
	b.battle_finished.connect(_on_battle_finished)
	_active_battle = b
	_screen_root.add_child(b)


func _start_duel_battle() -> void:
	_clear_screen()
	var b: Control = BattleDuelScript.new()
	b.setup(GameState.party[0])
	b.battle_finished.connect(_on_battle_finished)
	_active_battle = b
	_screen_root.add_child(b)


func _on_battle_finished(victory: bool, rewards: Dictionary) -> void:
	if is_instance_valid(_active_battle):
		_active_battle.queue_free()
	_active_battle = null
	_screen_root.visible = true

	if victory:
		GameState.gold += int(rewards.get("gold", 0))
		GameState.ore += int(rewards.get("ore", 0))
		GameState.crystal += int(rewards.get("crystal", 0))
		GameState.essence += int(rewards.get("essence", 0))
		for s in GameState.party:
			GameState.hero_levels[s] = int(GameState.hero_levels.get(s, 1)) + 1
		if _active_node_id == "ruins_3d":
			GameState.unlock_hero("vesper")
		elif _active_node_id == "arena_duel":
			GameState.unlock_hero("yuki")
			GameState.unlock_hero("kolobok")
		elif _active_node_id == "dragon_boss":
			GameState.unlock_hero("aoi")
			GameState.unlock_hero("unicorn")
		GameState.mark_node_completed(_active_node_id)

	_show_world_map()
