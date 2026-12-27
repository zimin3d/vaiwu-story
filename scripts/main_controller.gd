extends Node

const Battle3DScript := preload("res://scripts/battle_3d_party.gd")
const BattleSurvivalScript := preload("res://scripts/battle_survival.gd")
const BattleDuelScript := preload("res://scripts/battle_duel.gd")
const BattleTacticalScript := preload("res://scripts/battle_tactical.gd")
const CharacterApiScript := preload("res://scripts/character_api_client.gd")
const AppUpdaterScript := preload("res://scripts/app_updater.gd")

var _ui: CanvasLayer
var _screen_root: Control
var _battle_holder: Node
var _api_client: Node
var _updater: Node
var _update_info: Dictionary = {}
var _current_screen_tag: String = ""
var _update_from_title: bool = true
var _active_battle: Node = null
var _active_node_id: String = ""
var _selected_map_node_id: String = "village_oak"
var _active_town_node: Dictionary = {}
var _active_quest: Dictionary = {}
var _road_trip_target: String = ""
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

	_updater = AppUpdaterScript.new()
	add_child(_updater)
	_updater.update_checked.connect(_on_update_checked)

	_ui = CanvasLayer.new()
	add_child(_ui)

	_screen_root = Control.new()
	_screen_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_screen_root)

	_show_title_screen()
	_updater.check_for_updates(GameState.APP_VERSION)


func _clear_screen() -> void:
	_current_screen_tag = ""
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


func _mk_title_btn(text: String, primary: bool, w: float = 520.0, h: float = 82.0, font_sz: int = 28, gold_highlight: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78) if gold_highlight else Color(0.98, 0.97, 0.94))
	b.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.10, 0.95))
	b.add_theme_constant_override("outline_size", 4)
	var tex_path := "res://assets/ui/ui_btn_primary.png" if primary else "res://assets/ui/ui_btn_secondary.png"
	var tex := load(tex_path) as Texture2D
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 72.0
	sb.texture_margin_right = 72.0
	sb.texture_margin_top = 18.0
	sb.texture_margin_bottom = 18.0
	if gold_highlight:
		sb.modulate_color = Color(1.25, 0.92, 0.55, 1.0)
	b.add_theme_stylebox_override("normal", sb)
	var hb := sb.duplicate() as StyleBoxTexture
	hb.modulate_color = sb.modulate_color * Color(1.18, 1.18, 1.12, 1.0)
	b.add_theme_stylebox_override("hover", hb)
	var pb := sb.duplicate() as StyleBoxTexture
	pb.modulate_color = sb.modulate_color * Color(0.86, 0.86, 0.90, 1.0)
	b.add_theme_stylebox_override("pressed", pb)
	var db := sb.duplicate() as StyleBoxTexture
	db.modulate_color = Color(0.45, 0.45, 0.52, 0.72)
	b.add_theme_stylebox_override("disabled", db)
	return b


# ============================================================================
# 1. ГЛАВНЫЙ ЭКРАН (TITLE SCREEN)
# ============================================================================
func _show_title_screen() -> void:
	_clear_screen()
	_current_screen_tag = "title"
	_make_bg("res://assets/ui/title_keyart_bg.png", 0.22)

	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 74; hb.offset_top = 36; hb.offset_right = -60; hb.offset_bottom = -36
	hb.add_theme_constant_override("separation", 36)
	_screen_root.add_child(hb)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 12)
	hb.add_child(left)

	# Ornate Golden Crest Banner holding VAIWU STORY title
	var crest_wrap := Control.new()
	crest_wrap.custom_minimum_size = Vector2(680, 198)
	crest_wrap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(crest_wrap)

	var crest_bg := TextureRect.new()
	crest_bg.texture = load("res://assets/ui/title_logo_crest.png") as Texture2D
	crest_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	crest_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_wrap.add_child(crest_bg)

	var title_vb := VBoxContainer.new()
	title_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_vb.offset_left = 68; title_vb.offset_right = -68; title_vb.offset_top = 34; title_vb.offset_bottom = -24
	title_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	title_vb.add_theme_constant_override("separation", 2)
	crest_wrap.add_child(title_vb)

	var title := Label.new()
	title.text = "VAIWU STORY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 62)
	title.add_theme_color_override("font_color", Color(1.0, 0.93, 0.56))
	title.add_theme_color_override("font_outline_color", Color(0.14, 0.06, 0.04, 0.95))
	title.add_theme_constant_override("outline_size", 6)
	title_vb.add_child(title)

	var sub := Label.new()
	sub.text = "Глава 1: Путь Оукхейвена  •  v%s" % GameState.APP_VERSION
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 21)
	sub.add_theme_color_override("font_color", Color(0.88, 0.92, 1.0))
	title_vb.add_child(sub)

	var btn_box := VBoxContainer.new()
	btn_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn_box.add_theme_constant_override("separation", 10)
	left.add_child(btn_box)

	var btn_new := _mk_title_btn("Новая игра", true, 540, 88, 32)
	btn_new.pressed.connect(func():
		GameState.reset_new_game()
		GameState.save_to_slot(0)
		_open_current_city()
	)
	btn_box.add_child(btn_new)

	var btn_cont := _mk_title_btn("Продолжить", false, 540, 80, 29)
	btn_cont.disabled = not GameState.has_any_save()
	btn_cont.pressed.connect(func():
		var latest := GameState.get_latest_slot()
		if latest >= 0 and GameState.load_from_slot(latest):
			_open_current_city()
	)
	btn_box.add_child(btn_cont)

	var btn_load := _mk_title_btn("Загрузить", false, 540, 76, 27)
	btn_load.pressed.connect(func(): _show_saves_screen(false, true))
	btn_box.add_child(btn_load)

	var btn_chars := _mk_title_btn("Персонажи (%d/%d)" % [GameState.unlocked_heroes.size(), GameState.HERO_ORDER.size()], false, 540, 76, 27)
	btn_chars.pressed.connect(func(): _show_characters_screen(true))
	btn_box.add_child(btn_chars)

	var btn_set := _mk_title_btn("Настройки", false, 540, 72, 25)
	btn_set.pressed.connect(func(): _show_settings_screen(true))
	btn_box.add_child(btn_set)

	var has_upd := bool(_update_info.get("has_update", false))
	var upd_txt := ("Доступно обновление %s!" % String(_update_info.get("latest_version", ""))) if has_upd else ("Обновления (v%s)" % GameState.APP_VERSION)
	var btn_upd := _mk_title_btn(upd_txt, false, 540, 70, 24, has_upd)
	btn_upd.pressed.connect(func(): _show_update_screen(true))
	btn_box.add_child(btn_upd)

	# Live 60 FPS animated Rin on the right side of the Title Screen!
	var right_wrap := SubViewportContainer.new()
	right_wrap.custom_minimum_size = Vector2(620, 620)
	right_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right_wrap.stretch = true
	right_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(right_wrap)

	var rvp := SubViewport.new()
	rvp.size = Vector2i(448, 448)
	rvp.transparent_bg = true
	rvp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	right_wrap.add_child(rvp)

	var rig_script := load("res://scripts/hero_skeleton_2d.gd")
	var title_rig: Node2D = rig_script.new()
	title_rig.setup("rin")
	rvp.add_child(title_rig)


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

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	scroll.add_child(grid)

	for slug in GameState.hero_order:
		var spec: Dictionary = GameState.hero_db[slug]
		var unlocked := GameState.unlocked_heroes.find(slug) >= 0
		var in_party := GameState.party.find(slug) >= 0
		var card := Button.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 210)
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
		if unlocked:
			var hrank := GameState.get_hero_rank(slug)
			nl.text = "[%s] %s" % [hrank, String(spec["name"])]
			nl.add_theme_color_override("font_color", GameState.get_rank_color(hrank))
		else:
			nl.text = "???"
		nl.add_theme_font_size_override("font_size", 26)
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(nl)

		var il := Label.new()
		if unlocked:
			il.text = "%s\nОружие +%d • Скилл %d\nАТК %d • HP %d" % [
				String(spec["role"]), int(GameState.weapon_levels.get(slug, 1)),
				int(GameState.skill_levels.get(slug, 1)),
				GameState.get_hero_atk(slug), GameState.get_hero_hp(slug)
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

	var b_skel := _mk_btn("🦴 Skeleton2D (Все %d)" % GameState.HERO_ORDER.size(), Color(0.56, 0.30, 0.68), 360, 70, 26)
	b_skel.pressed.connect(func(): _show_skeleton_preview("rin", from_title))
	foot.add_child(b_skel)


func _show_skeleton_preview(slug: String, from_title: bool) -> void:
	_clear_screen()
	_make_bg("res://assets/backgrounds/party_bg_ruins_pano.png", 0.84)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 60; vb.offset_top = 24; vb.offset_right = -60; vb.offset_bottom = -24
	vb.add_theme_constant_override("separation", 12)
	_screen_root.add_child(vb)

	var hname := String(GameState.hero_db.get(slug, {}).get("name", slug.capitalize()))
	var hdr := Label.new()
	hdr.text = "🦴 GODOT SKELETON2D • %s (60 FPS КОСТНАЯ АНИМАЦИЯ)" % hname.to_upper()
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 32)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
	vb.add_child(hdr)

	# Switcher across ALL 12 heroes!
	var hscroll := ScrollContainer.new()
	hscroll.custom_minimum_size = Vector2(0, 62)
	hscroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(hscroll)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 8)
	hscroll.add_child(hrow)
	for s in GameState.HERO_ORDER:
		var scap: String = String(s)
		var sn := String(GameState.hero_db.get(scap, {}).get("name", scap.capitalize()))
		var bh := _mk_btn(sn, Color(0.54, 0.30, 0.72) if scap == slug else Color(0.18, 0.22, 0.34), 130, 50, 20)
		bh.pressed.connect(func(): _show_skeleton_preview(scap, from_title))
		hrow.add_child(bh)

	var stage_panel := Panel.new()
	stage_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sp_sb := StyleBoxFlat.new()
	sp_sb.bg_color = Color(0.08, 0.10, 0.17, 0.90)
	sp_sb.border_color = Color(0.36, 0.62, 0.92, 0.80)
	sp_sb.border_width_left = 2; sp_sb.border_width_right = 2; sp_sb.border_width_top = 2; sp_sb.border_width_bottom = 2
	sp_sb.set_corner_radius_all(18)
	stage_panel.add_theme_stylebox_override("panel", sp_sb)
	vb.add_child(stage_panel)

	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_CENTER)
	svc.offset_left = -260; svc.offset_top = -260; svc.offset_right = 260; svc.offset_bottom = 260
	svc.stretch = true
	stage_panel.add_child(svc)

	var vp := SubViewport.new()
	vp.size = Vector2i(448, 448)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)

	var rig_script := load("res://scripts/hero_skeleton_2d.gd")
	var rig: Node2D = rig_script.new()
	rig.setup(slug)
	vp.add_child(rig)

	var info := Label.new()
	info.text = "Костей: %d  •  Анимации: idle, walk, attack, ult, hit  •  Работает во всех режимах боя!" % rig.get_bone_count()
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 21)
	info.add_theme_color_override("font_color", Color(0.78, 0.88, 1.0))
	vb.add_child(info)

	var ctrl := HBoxContainer.new()
	ctrl.alignment = BoxContainer.ALIGNMENT_CENTER
	ctrl.add_theme_constant_override("separation", 10)
	vb.add_child(ctrl)

	var b_idle := _mk_btn("Idle", Color(0.22, 0.50, 0.72), 160, 62, 22)
	b_idle.pressed.connect(func(): rig.play_anim("idle"))
	ctrl.add_child(b_idle)

	var b_walk := _mk_btn("Walk", Color(0.20, 0.56, 0.48), 160, 62, 22)
	b_walk.pressed.connect(func(): rig.play_anim("walk"))
	ctrl.add_child(b_walk)

	var b_atk := _mk_btn("Attack", Color(0.76, 0.34, 0.24), 170, 62, 22)
	b_atk.pressed.connect(func(): rig.play_anim("attack"))
	ctrl.add_child(b_atk)

	var b_ult := _mk_btn("Ult", Color(0.84, 0.56, 0.16), 150, 62, 22)
	b_ult.pressed.connect(func(): rig.play_anim("ult"))
	ctrl.add_child(b_ult)

	var b_hit := _mk_btn("Hit", Color(0.56, 0.24, 0.36), 140, 62, 22)
	b_hit.pressed.connect(func(): rig.play_anim("hit"))
	ctrl.add_child(b_hit)

	var b_bones := _mk_btn("Кости: ВЫКЛ", Color(0.28, 0.36, 0.52), 210, 62, 22)
	b_bones.pressed.connect(func():
		rig.show_bones = not rig.show_bones
		b_bones.text = "Кости: ВКЛ" if rig.show_bones else "Кости: ВЫКЛ"
		rig.queue_redraw()
	)
	ctrl.add_child(b_bones)

	var b_back := _mk_btn("Назад", Color(0.42, 0.26, 0.30), 170, 62, 22)
	b_back.pressed.connect(func(): _show_characters_screen(from_title))
	ctrl.add_child(b_back)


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

	var upd_btn := _mk_btn("Проверить обновления игры (v%s)" % GameState.APP_VERSION, Color(0.22, 0.44, 0.66), 680, 78, 28)
	upd_btn.pressed.connect(func(): _show_update_screen(from_title))
	vb.add_child(upd_btn)

	var back := _mk_btn("Назад", Color(0.42, 0.26, 0.30), 680, 74, 28)
	back.pressed.connect(func():
		if from_title: _show_title_screen()
		else: _show_world_map()
	)
	vb.add_child(back)


func _on_update_checked(info: Dictionary) -> void:
	_update_info = info
	if _current_screen_tag == "title":
		_show_title_screen()
	elif _current_screen_tag == "update":
		_show_update_screen(_update_from_title)


func _show_update_screen(from_title: bool) -> void:
	_clear_screen()
	_current_screen_tag = "update"
	_update_from_title = from_title
	_make_bg("res://assets/backgrounds/party_bg_ruins_pano.png", 0.84)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 120; vb.offset_top = 48; vb.offset_right = -120; vb.offset_bottom = -48
	vb.add_theme_constant_override("separation", 18)
	_screen_root.add_child(vb)

	var hdr := Label.new()
	hdr.text = "ОБНОВЛЕНИЕ VAIWU STORY (GITHUB RELEASES)"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 36)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
	vb.add_child(hdr)

	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.07, 0.09, 0.16, 0.92)
	csb.border_color = Color(0.38, 0.68, 0.96, 0.85)
	csb.border_width_left = 2; csb.border_width_right = 2; csb.border_width_top = 2; csb.border_width_bottom = 2
	csb.set_corner_radius_all(18)
	csb.content_margin_left = 28; csb.content_margin_right = 28; csb.content_margin_top = 22; csb.content_margin_bottom = 22
	card.add_theme_stylebox_override("panel", csb)
	vb.add_child(card)

	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 14)
	card.add_child(cvb)

	var status_lbl := Label.new()
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	status_lbl.add_theme_font_size_override("font_size", 28)
	var has_upd := bool(_update_info.get("has_update", false))
	var ok_flag := bool(_update_info.get("ok", false))
	var dl_url: String = String(_update_info.get("download_url", ""))
	if _update_info.is_empty():
		status_lbl.text = "Текущая версия: v%s\nНажми «Проверить сейчас», чтобы узнать о новых релизах." % GameState.APP_VERSION
		status_lbl.add_theme_color_override("font_color", Color(0.86, 0.92, 1.0))
	elif not ok_flag:
		status_lbl.text = "Текущая версия: v%s\nОшибка: %s" % [GameState.APP_VERSION, String(_update_info.get("error", "Ошибка проверки."))]
		status_lbl.add_theme_color_override("font_color", Color(1.0, 0.62, 0.48))
	elif has_upd:
		var sz_mb := float(_update_info.get("size_mb", 0.0))
		var sz_str := (" (%.1f МБ)" % sz_mb) if sz_mb > 0.1 else ""
		status_lbl.text = "★ Доступна новая версия %s%s! (Установлена v%s)" % [String(_update_info.get("latest_version", "")), sz_str, GameState.APP_VERSION]
		status_lbl.add_theme_color_override("font_color", Color(0.45, 0.98, 0.58))
	else:
		status_lbl.text = "✓ У тебя установлена самая свежая версия: v%s (на GitHub: %s)" % [GameState.APP_VERSION, String(_update_info.get("latest_version", "v" + GameState.APP_VERSION))]
		status_lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	cvb.add_child(status_lbl)

	var nscroll := ScrollContainer.new()
	nscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cvb.add_child(nscroll)

	var notes_lbl := Label.new()
	notes_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	notes_lbl.add_theme_font_size_override("font_size", 22)
	notes_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
	notes_lbl.text = String(_update_info.get("notes", "Сохранения игры сохраняются при обновлении поверх версии v0.4.2+!"))
	nscroll.add_child(notes_lbl)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	vb.add_child(row)

	var b_chk := _mk_btn("Проверить сейчас", Color(0.22, 0.44, 0.72), 300, 74, 24)
	b_chk.pressed.connect(func():
		status_lbl.text = "Проверяем GitHub Releases..."
		_updater.check_for_updates(GameState.APP_VERSION)
	)
	row.add_child(b_chk)

	var effective_url := dl_url if not dl_url.is_empty() else AppUpdaterScript.RELEASES_PAGE_URL
	var b_dl := _mk_btn("Скачать и обновить APK" if has_upd else "Открыть GitHub Releases", Color(0.18, 0.62, 0.36) if has_upd else Color(0.26, 0.42, 0.54), 380, 74, 24)
	b_dl.pressed.connect(func():
		if _updater.open_download(effective_url):
			status_lbl.text = "Загрузка APK запущена в браузере/загрузчике Android. Нажми на скачанный файл для установки!"
	)
	row.add_child(b_dl)

	var b_back := _mk_btn("Назад", Color(0.42, 0.26, 0.30), 200, 74, 24)
	b_back.pressed.connect(func():
		if from_title: _show_title_screen()
		else: _show_settings_screen(false)
	)
	row.add_child(b_back)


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
	res_lbl.text = "Глава 1  |  Золото: %d  •  Руда: %d  •  Кристаллы: %d  •  Эссенция: %d  •  Зелья: %d" % [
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

	var edge_idx := 0
	for edge in GameState.CHAPTER1_EDGES:
		var a_id: String = String(edge[0])
		var b_id: String = String(edge[1])
		var both_open := GameState.is_node_unlocked(a_id) and GameState.is_node_unlocked(b_id)
		var p0: Vector2 = node_pos_map[a_id] as Vector2
		var p1: Vector2 = node_pos_map[b_id] as Vector2
		var diff := p1 - p0
		var perp := Vector2(-diff.y, diff.x).normalized()
		var bend := (1.0 if (edge_idx % 2 == 0) else -1.0) * clampf(diff.length() * 0.18, 28.0, 68.0)
		var ctrl_pt := (p0 + p1) * 0.5 + perp * bend
		edge_idx += 1

		var road_bg := Line2D.new()
		road_bg.width = 15.0 if both_open else 11.0
		road_bg.default_color = Color(0.14, 0.10, 0.08, 0.78)
		road_bg.joint_mode = Line2D.LINE_JOINT_ROUND
		road_bg.begin_cap_mode = Line2D.LINE_CAP_ROUND
		road_bg.end_cap_mode = Line2D.LINE_CAP_ROUND

		var line := Line2D.new()
		line.width = 9.0 if both_open else 5.5
		line.default_color = Color(1.0, 0.88, 0.45, 0.90) if both_open else Color(0.32, 0.34, 0.42, 0.62)
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND

		var segs := 16
		for si in segs + 1:
			var t := float(si) / float(segs)
			var omt := 1.0 - t
			var pt := (omt * omt) * p0 + (2.0 * omt * t) * ctrl_pt + (t * t) * p1
			road_bg.add_point(pt)
			line.add_point(pt)
		map_area.add_child(road_bg)
		map_area.add_child(line)

	# Ensure selected node is valid
	if GameState.get_node_by_id(_selected_map_node_id).is_empty():
		_selected_map_node_id = "village_oak"

	# Picture-based Interactive Map Nodes (clamped inside map bounds, icon stays strictly inside card!)
	for n in GameState.CHAPTER1_NODES:
		var nid: String = String(n["id"])
		var unlocked := GameState.is_node_unlocked(nid)
		var done := GameState.completed_nodes.find(nid) >= 0
		var is_sel := nid == _selected_map_node_id
		var sz := float(n.get("size", 124))
		var pos: Vector2 = node_pos_map[nid] as Vector2
		var bw := maxf(sz + 44.0, 214.0)
		var bh := sz + 48.0

		var node_btn := Button.new()
		node_btn.custom_minimum_size = Vector2(bw, bh)
		node_btn.size = Vector2(bw, bh)
		node_btn.clip_contents = true
		var px := clampf(pos.x - bw * 0.5, 8.0, maxf(8.0, map_w - bw - 8.0))
		var py := clampf(pos.y - bh * 0.5, 8.0, maxf(8.0, map_h - bh - 8.0))
		node_btn.position = Vector2(px, py)
		var nsb := StyleBoxFlat.new()
		nsb.bg_color = Color(0.08, 0.08, 0.14, 0.62 if is_sel else 0.30)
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
		nvb.offset_left = 8; nvb.offset_top = 6; nvb.offset_right = -8; nvb.offset_bottom = -6
		nvb.alignment = BoxContainer.ALIGNMENT_CENTER
		nvb.add_theme_constant_override("separation", 4)
		nvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node_btn.add_child(nvb)

		var ic := TextureRect.new()
		ic.texture = load(String(n["icon"])) as Texture2D
		ic.custom_minimum_size = Vector2(sz * 0.82, sz * 0.82)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ic.size_flags_vertical = Control.SIZE_EXPAND_FILL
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
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl.add_theme_font_size_override("font_size", 16)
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
		_show_solo_hero_picker("survival")
	elif ntype == "duel":
		_show_solo_hero_picker("duel")
	elif ntype == "party3d" or ntype == "boss3d":
		_start_party3d_battle(int(n["stage"]), ntype == "boss3d")


# ============================================================================
# 6. ГОРОДА И ДЕРЕВНИ (ПРОГРЕССИЯ: ДЕРЕВНЯ -> ГОРОД ВАЛДЕН -> СТОЛИЦА СОЛАРИС)
# ============================================================================
func _open_current_city() -> void:
	var cid: String = GameState.unlocked_cities[GameState.unlocked_cities.size() - 1] if not GameState.unlocked_cities.is_empty() else "village_oak"
	var node := GameState.get_node_by_id(cid)
	if node.is_empty():
		node = GameState.get_node_by_id("village_oak")
	_active_town_node = node
	_show_town_screen(0)


func _show_town_screen(tab: int = 0) -> void:
	_clear_screen()
	if _active_town_node.is_empty():
		_active_town_node = GameState.get_node_by_id("village_oak")
	var town_id: String = String(_active_town_node.get("id", "village_oak"))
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
	var max_slv := GameState.get_town_max_skill_lv(town_tier)
	_make_bg(town_bg, 0.34)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 48; vb.offset_top = 24; vb.offset_right = -48; vb.offset_bottom = -24
	vb.add_theme_constant_override("separation", 14)
	_screen_root.add_child(vb)

	# Top status panel with Level + XP + Resources
	var top_p := PanelContainer.new()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.05, 0.06, 0.12, 0.88)
	tsb.set_corner_radius_all(14)
	tsb.content_margin_left = 20; tsb.content_margin_right = 20; tsb.content_margin_top = 10; tsb.content_margin_bottom = 10
	top_p.add_theme_stylebox_override("panel", tsb)
	vb.add_child(top_p)

	var prank := GameState.get_party_rank()
	var hdr := Label.new()
	hdr.text = "%s  |  Ранг %s (Ур.%d • %d/%d XP)  |  Золото: %d  •  Руда: %d  •  Кристаллы: %d  •  Зелья: %d" % [
		town_name.to_upper(), prank, GameState.party_level, GameState.party_xp, GameState.xp_for_next_level(),
		GameState.gold, GameState.ore, GameState.crystal, GameState.potions
	]
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 26)
	hdr.add_theme_color_override("font_color", GameState.get_rank_color(prank))
	top_p.add_child(hdr)

	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 8)
	vb.add_child(tabs)

	var tab_defs := [
		{"i": 0, "t": "Гильдия",      "c": Color(0.74, 0.48, 0.14)},
		{"i": 1, "t": "Гостиница",    "c": Color(0.24, 0.46, 0.74)},
		{"i": 2, "t": "Таверна",      "c": Color(0.54, 0.28, 0.66)},
		{"i": 3, "t": "Кузница",      "c": Color(0.76, 0.36, 0.18)},
		{"i": 4, "t": "Лавка зелий",  "c": Color(0.18, 0.54, 0.42)},
		{"i": 5, "t": "Тренировка",   "c": Color(0.68, 0.24, 0.32)},
	]
	for td in tab_defs:
		var ti: int = int(td["i"])
		var b_tab := _mk_btn(String(td["t"]), td["c"] as Color if tab == ti else Color(0.15, 0.18, 0.28), 0, 58, 20)
		b_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_tab.pressed.connect(func(): _show_town_screen(ti))
		tabs.add_child(b_tab)

	var b_chars := _mk_btn("Отряд", Color(0.42, 0.26, 0.58), 140, 58, 20)
	b_chars.pressed.connect(func(): _show_characters_screen(false))
	tabs.add_child(b_chars)

	var b_map := _mk_btn("Карта", Color(0.28, 0.36, 0.56), 140, 58, 20)
	b_map.pressed.connect(_show_world_map)
	tabs.add_child(b_map)

	# Animated Building NPC Banner (unique NPC + speech bubble + gentle breathing animation!)
	_add_building_npc(vb, tab, town_name, town_tier)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)

	if tab == 0:
		# ГИЛЬДИЯ НАЁМНИКОВ — квесты для прокачки уровня + выезд в следующий город!
		var quests := GameState.get_quests_for_city(town_id)
		if quests.is_empty():
			var end_lbl := Label.new()
			end_lbl.text = "🎉 Столица Соларис достигнута! Глава 1 завершена — в Главе 2 откроются новые гильдии и Дом героинь!"
			end_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			end_lbl.add_theme_font_size_override("font_size", 30)
			content.add_child(end_lbl)
		else:
			for q in quests:
				var qd: Dictionary = q
				var qid: String = String(qd["id"])
				var qrank: String = String(qd["rank"])
				var done := GameState.completed_quests.find(qid) >= 0
				var can_take := GameState.can_take_quest(qd)
				var qt: String = String(qd["type"])
				var type_tag := "Выживание" if qt == "survival" else ("Сюжет" if qt == "story" else ("Дуэль" if qt == "duel" else ("Тактика 6×4" if qt == "tactical" else "3D-Бой")))
				var unlock_arr: Array = qd["unlock"]
				var hero_hint := ""
				if not done and not unlock_arr.is_empty():
					hero_hint = "  ★ +Героиня!"
				var rank_locked := GameState.get_rank_index(GameState.get_party_rank()) < GameState.get_rank_index(qrank)
				var lock_hint := "  [Нужен Ранг %s]" % qrank if rank_locked else ("  ✓ Выполнено" if (done and not bool(qd["repeatable"])) else "")
				var b := _mk_btn(
					"[Ранг %s] %s (%s)  |  +%d XP, +%d зол.%s%s" % [
						qrank, String(qd["title"]), type_tag, int(qd["xp"]), int(qd["gold"]), hero_hint, lock_hint
					],
					Color(0.20, 0.34, 0.56) if can_take else Color(0.16, 0.16, 0.22), 0, 72, 22
				)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.disabled = not can_take
				var q_cap: Dictionary = qd
				b.pressed.connect(func(): _accept_guild_quest(q_cap))
				content.add_child(b)

		# Кнопка выезда в следующий более крупный город (с приключениями в пути!)
		if GameState.ROAD_TRIPS.has(town_id):
			var trip: Dictionary = GameState.ROAD_TRIPS[town_id]
			var target_id: String = String(trip["target"])
			var target_name: String = String(trip["target_name"])
			var req_lv: int = int(trip["req_lv"])
			var already_open := GameState.unlocked_cities.find(target_id) >= 0
			var ready_to_go := GameState.can_travel_from(town_id)
			var road_text := ("🐎 Перейти в %s (открыт!)" % target_name) if already_open else (
				("🐎 Отправиться в %s (Приключение в пути!)" % target_name) if ready_to_go else ("🔒 Караван в %s — прокачайся в Гильдии до Ур. %d (сейчас Ур. %d)" % [target_name, req_lv, GameState.party_level])
			)
			var b_road := _mk_btn(road_text, Color(0.16, 0.62, 0.34) if (already_open or ready_to_go) else Color(0.24, 0.20, 0.26), 0, 78, 24)
			b_road.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b_road.disabled = (not already_open) and (not ready_to_go)
			var t_cap: Dictionary = trip
			b_road.pressed.connect(func():
				if already_open:
					_active_town_node = GameState.get_node_by_id(target_id)
					_show_town_screen(0)
				else:
					_start_road_adventure(t_cap)
			)
			content.add_child(b_road)
	elif tab == 1:
		# ГОСТИНИЦА — отдых, смена времени суток и сохранения
		var inn_info := Label.new()
		inn_info.text = "🛏 Гостиница (%s). Здесь отряд отдыхает до утра/вечера/ночи и сохраняет прогресс." % town_name
		inn_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inn_info.add_theme_font_size_override("font_size", 26)
		content.add_child(inn_info)

		if town_tier == 1:
			var tod_row := HBoxContainer.new()
			tod_row.alignment = BoxContainer.ALIGNMENT_CENTER
			tod_row.add_theme_constant_override("separation", 14)
			content.add_child(tod_row)
			var tod_names := ["🌅 Утро", "☀️ День", "🌇 Вечер", "🌙 Ночь"]
			for ti in 4:
				var idx_cap := ti
				var bt := _mk_btn(String(tod_names[ti]), Color(0.26, 0.50, 0.78) if _town_tod_idx == ti else Color(0.18, 0.22, 0.34), 210, 68, 22)
				bt.pressed.connect(func():
					_town_tod_idx = idx_cap
					_show_town_screen(1)
				)
				tod_row.add_child(bt)

		var b_rest := _mk_btn("☕ Отдохнуть в номере и сохраниться (Автосейв)", Color(0.20, 0.58, 0.36), 720, 80, 26)
		b_rest.pressed.connect(func():
			GameState.save_to_slot(0)
			_show_town_screen(1)
		)
		content.add_child(b_rest)

		var b_slot := _mk_btn("💾 Выбрать слот сохранения (1–5)", Color(0.26, 0.42, 0.72), 720, 80, 26)
		b_slot.pressed.connect(func(): _show_saves_screen(true, false))
		content.add_child(b_slot)
	elif tab == 2:
		# ТАВЕРНА — слухи и угощение для отряда (+Доверие и +XP)
		var tav_info := Label.new()
		tav_info.text = "🍻 Таверна (%s). Слухи: «Чтобы проехать в Город Валден, сначала докачайся до Ур. 3 в Гильдии!»" % town_name if town_tier == 1 else "🍻 Таверна (%s). Опытные наёмники советуют заточить оружие до +4 перед перевалом в Соларис!" % town_name
		tav_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tav_info.autowrap_mode = TextServer.AUTOWRAP_WORD
		tav_info.add_theme_font_size_override("font_size", 26)
		content.add_child(tav_info)

		var b_meal := _mk_btn("🍖 Угостить отряд ужином (+1 Доверие всем, +20 XP) — 45 золота", Color(0.58, 0.30, 0.62), 920, 84, 25)
		b_meal.disabled = GameState.gold < 45
		b_meal.pressed.connect(func():
			if GameState.gold < 45: return
			GameState.gold -= 45
			for s in GameState.party:
				GameState.hero_bond[s] = int(GameState.hero_bond.get(s, 1)) + 1
			GameState.add_xp(20)
			GameState.save_to_slot(0)
			_show_town_screen(2)
		)
		content.add_child(b_meal)
	elif tab == 3:
		# КУЗНИЦА — заточка оружия с лимитом по размеру города
		var f_hdr := Label.new()
		f_hdr.text = "⚒ Кузница (%s) — максимальная заточка здесь: +%d" % [town_name, max_wlv]
		f_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		f_hdr.add_theme_font_size_override("font_size", 25)
		content.add_child(f_hdr)

		for slug in GameState.unlocked_heroes:
			var spec: Dictionary = GameState.hero_db[slug]
			var wlv: int = int(GameState.weapon_levels.get(slug, 1))
			var g_cost := 50 * wlv
			var o_cost := wlv
			var s_cap: String = String(slug)
			var at_cap := wlv >= max_wlv
			var cap_hint := "  [Предел кузницы! Езжай в более крупный город]" if at_cap else "  |  Цена: %d💰, %d⛏" % [g_cost, o_cost]
			var b := _mk_btn(
				"⚒ %s — %s (+%d → +%d)%s" % [
					String(spec["name"]), String(spec["weapon"]), wlv, wlv + 1, cap_hint
				],
				Color(0.58, 0.32, 0.16), 0, 70, 22
			)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = at_cap or GameState.gold < g_cost or GameState.ore < o_cost
			b.pressed.connect(func():
				if at_cap or GameState.gold < g_cost or GameState.ore < o_cost: return
				GameState.gold -= g_cost
				GameState.ore -= o_cost
				GameState.weapon_levels[s_cap] = wlv + 1
				GameState.save_to_slot(0)
				_show_town_screen(3)
			)
			content.add_child(b)
	elif tab == 4:
		# ЛАВКА ЗЕЛИЙ — зелья HP, руда, эликсиры опыта, кристаллы
		var items: Array = [
			{"label": "🧪 Зелье HP (+110 HP в боях) — 40 золота", "cost": 40, "act": "pot", "min_tier": 1},
			{"label": "⛏ Мешок руды (для кузницы) — 35 золота", "cost": 35, "act": "ore", "min_tier": 1},
			{"label": "📘 Эликсир опыта (+40 XP отряду) — 75 золота", "cost": 75, "act": "xp", "min_tier": 1},
			{"label": "💎 Магический кристалл (только в городах) — 60 золота", "cost": 60, "act": "cry", "min_tier": 2},
		]
		for it in items:
			var min_t: int = int(it["min_tier"])
			var cost: int = int(it["cost"])
			var act: String = String(it["act"])
			var locked_by_tier := town_tier < min_t
			var txt_lbl: String = String(it["label"]) + ("  [Доступно в Валдене]" if locked_by_tier else "")
			var b := _mk_btn(txt_lbl, Color(0.18, 0.44, 0.42), 0, 74, 24)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = locked_by_tier or GameState.gold < cost
			b.pressed.connect(func():
				if locked_by_tier or GameState.gold < cost: return
				GameState.gold -= cost
				if act == "pot": GameState.potions += 1
				elif act == "ore": GameState.ore += 1
				elif act == "xp": GameState.add_xp(40)
				elif act == "cry": GameState.crystal += 1
				GameState.save_to_slot(0)
				_show_town_screen(4)
			)
			content.add_child(b)
	else:
		# ТРЕНИРОВОЧНАЯ ПЛОЩАДКА — прокачка скиллов (в деревне ограничена базовыми до Ур. 2!)
		var tr_hdr := Label.new()
		if town_tier == 1:
			tr_hdr.text = "🥋 Тренировочная площадка (%s) — только базовые скиллы (макс. Ур. %d!)" % [town_name, max_slv]
		elif town_tier == 2:
			tr_hdr.text = "🥋 Академия боя (%s) — продвинутые скиллы (до Ур. %d)" % [town_name, max_slv]
		else:
			tr_hdr.text = "🥋 Королевская арена (%s) — мастерские скиллы (до Ур. %d)" % [town_name, max_slv]
		tr_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tr_hdr.add_theme_font_size_override("font_size", 25)
		tr_hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.52))
		content.add_child(tr_hdr)

		for slug in GameState.unlocked_heroes:
			var spec: Dictionary = GameState.hero_db[slug]
			var slv: int = int(GameState.skill_levels.get(slug, 1))
			var cost := 60 * slv
			var s_cap: String = String(slug)
			var at_cap := slv >= max_slv
			var hint := "  [Максимум базовых скиллов! Езжай в Валден для Ур. 3+]" if (at_cap and town_tier == 1) else ("  [Максимум этого города]" if at_cap else "  |  Цена: %d💰 (+18%% силы навыков)" % cost)
			var b := _mk_btn(
				"🥋 %s — Скиллы Ур.%d → Ур.%d%s" % [String(spec["name"]), slv, slv + 1, hint],
				Color(0.64, 0.24, 0.34), 0, 70, 22
			)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = at_cap or GameState.gold < cost
			b.pressed.connect(func():
				if at_cap or GameState.gold < cost: return
				GameState.gold -= cost
				GameState.skill_levels[s_cap] = slv + 1
				GameState.save_to_slot(0)
				_show_town_screen(5)
			)
			content.add_child(b)

		var spar_row := HBoxContainer.new()
		spar_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spar_row.add_theme_constant_override("separation", 12)
		content.add_child(spar_row)

		var b_spar := _mk_btn("⚔️ Спарринг-дуэль 1-на-1 (+40 XP, +30💰)", Color(0.24, 0.44, 0.72), 0, 74, 23)
		b_spar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_spar.pressed.connect(func():
			_active_quest = {"id": "q_spar", "xp": 40, "gold": 30, "ore": 0, "crystal": 0, "unlock": [], "repeatable": true}
			_road_trip_target = ""
			_show_solo_hero_picker("duel")
		)
		spar_row.add_child(b_spar)

		var b_tact := _mk_btn("♟ Пошаговый тактический бой 6×4 (+60 XP, +55💰)", Color(0.22, 0.56, 0.42), 0, 74, 23)
		b_tact.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_tact.pressed.connect(func():
			_active_quest = {"id": "q_spar_tact", "xp": 60, "gold": 55, "ore": 1, "crystal": 0, "unlock": [], "repeatable": true}
			_road_trip_target = ""
			_start_tactical_battle()
		)
		spar_row.add_child(b_tact)


func _add_building_npc(parent: VBoxContainer, tab: int, town_name: String, town_tier: int) -> void:
	var npcs := [
		{"name": "Мирель • Секретарь гильдии", "portrait": "res://assets/portraits/portrait_aoi.png",    "col": Color(0.95, 0.78, 0.32), "line": "«Добро пожаловать в Гильдию %s! Бери заказы своего ранга, чтобы открыть новых напарниц и путь в соседний город.»" % town_name},
		{"name": "Лина • Хозяйка гостиницы",   "portrait": "res://assets/portraits/portrait_yuki.png",   "col": Color(0.55, 0.82, 1.00), "line": "«Устали с дороги? Отдохните до утра или вечера — я сохраню ваши записи в книге постояльцев!»"},
		{"name": "Мила • Трактирщица",         "portrait": "res://assets/portraits/portrait_mila.png",   "col": Color(1.00, 0.68, 0.42), "line": "«Горячий ужин поднимает боевой дух! Говорят, в Паучьем овраге и Склепе спрятаны редкие кристаллы...»"},
		{"name": "Тара • Мастер-кузнец",       "portrait": "res://assets/portraits/portrait_tara.png",   "col": Color(1.00, 0.52, 0.30), "line": "«Неси руду и золото — наточу любое оружие! Правда, в этой кузнице предел +%d, выше куют только в больших городах.»" % GameState.get_town_max_weapon_lv(town_tier)},
		{"name": "Клевер • Травница-алхимик",  "portrait": "res://assets/portraits/portrait_clover.png", "col": Color(0.45, 0.94, 0.58), "line": "«Свежие лечебные отвары и эликсиры опыта! Перед боссом обязательно возьми пару зелий HP.»"},
		{"name": "Рика • Наставница арены",    "portrait": "res://assets/portraits/portrait_rika.png",   "col": Color(0.96, 0.45, 0.52), "line": "«Хочешь отточить навыки или проверить тактику на сетке 6×4? Выходи на площадку!»"},
	]
	var npc: Dictionary = npcs[clampi(tab, 0, npcs.size() - 1)]
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.15, 0.90)
	sb.border_color = npc["col"] as Color
	sb.border_width_left = 4; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 2
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 14; sb.content_margin_right = 18; sb.content_margin_top = 8; sb.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", sb)
	parent.add_child(card)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	card.add_child(hb)

	var p_wrap := PanelContainer.new()
	p_wrap.custom_minimum_size = Vector2(104, 104)
	p_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p_wrap.clip_contents = true
	var pws := StyleBoxFlat.new()
	pws.bg_color = Color(0.10, 0.13, 0.22, 0.95)
	pws.border_color = npc["col"] as Color
	pws.border_width_left = 2; pws.border_width_right = 2; pws.border_width_top = 2; pws.border_width_bottom = 2
	pws.set_corner_radius_all(12)
	p_wrap.add_theme_stylebox_override("panel", pws)
	hb.add_child(p_wrap)

	var p_rect := TextureRect.new()
	p_rect.texture = load(String(npc["portrait"])) as Texture2D
	p_rect.custom_minimum_size = Vector2(96, 96)
	p_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_rect.pivot_offset = Vector2(48, 90)
	p_wrap.add_child(p_rect)

	# Gentle looping breathing animation strictly inside clipped 104x104 portrait frame!
	var tw := p_rect.create_tween().set_loops()
	tw.tween_property(p_rect, "scale", Vector2(1.03, 0.97), 0.75).set_trans(Tween.TRANS_SINE)
	tw.tween_property(p_rect, "scale", Vector2(0.98, 1.03), 0.75).set_trans(Tween.TRANS_SINE)

	var tvb := VBoxContainer.new()
	tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tvb.alignment = BoxContainer.ALIGNMENT_CENTER
	tvb.add_theme_constant_override("separation", 4)
	hb.add_child(tvb)

	var n_lbl := Label.new()
	n_lbl.text = String(npc["name"])
	n_lbl.add_theme_font_size_override("font_size", 22)
	n_lbl.add_theme_color_override("font_color", npc["col"] as Color)
	tvb.add_child(n_lbl)

	var l_lbl := Label.new()
	l_lbl.text = String(npc["line"])
	l_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	l_lbl.add_theme_font_size_override("font_size", 20)
	l_lbl.add_theme_color_override("font_color", Color(0.90, 0.93, 0.98))
	tvb.add_child(l_lbl)


func _accept_guild_quest(q: Dictionary) -> void:
	_active_quest = q
	_road_trip_target = ""
	var qtype: String = String(q["type"])
	if qtype == "story":
		_show_story_event()
	elif qtype == "survival":
		_show_solo_hero_picker("survival")
	elif qtype == "duel":
		_show_solo_hero_picker("duel")
	elif qtype == "tactical":
		_start_tactical_battle()
	else:
		_start_party3d_battle(int(q["stage"]), qtype == "boss3d")


func _start_road_adventure(trip: Dictionary) -> void:
	_clear_screen()
	_active_quest = {}
	_road_trip_target = String(trip["target"])
	var target_name: String = String(trip["target_name"])
	var stage_i: int = int(trip["stage"])
	_make_bg("res://assets/backgrounds/party_bg_forest_pano.png", 0.52)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 110; vb.offset_top = 60; vb.offset_right = -110; vb.offset_bottom = -60
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 24)
	_screen_root.add_child(vb)

	var title := Label.new()
	title.text = "🐎 ДОРОЖНОЕ ПРИКЛЮЧЕНИЕ: ПУТЬ В %s" % target_name.to_upper()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	vb.add_child(title)

	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.14, 0.92)
	sb.border_width_left = 3; sb.border_width_right = 3; sb.border_width_top = 3; sb.border_width_bottom = 3
	sb.border_color = Color(1.0, 0.84, 0.32)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 36; sb.content_margin_right = 36; sb.content_margin_top = 28; sb.content_margin_bottom = 28
	box.add_theme_stylebox_override("panel", sb)
	vb.add_child(box)

	var txt := Label.new()
	txt.text = "%s\n\n%s\n\nВыбери действие перед тем, как прорваться через засаду у ворот города!" % [
		String(trip["event_title"]), String(trip["event_text"])
	]
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD
	txt.add_theme_font_size_override("font_size", 28)
	box.add_child(txt)

	var b1 := _mk_btn("🤝 Помочь торговцу (+70💰, +1🧪) → В бой на тракте!", Color(0.20, 0.56, 0.36), 920, 82, 26)
	b1.pressed.connect(func():
		GameState.gold += 70
		GameState.potions += 1
		_start_party3d_battle(stage_i, true)
	)
	vb.add_child(b1)

	var b2 := _mk_btn("🧭 Осмотреть древний алтарь (+55 XP, +2⛏) → В бой на тракте!", Color(0.32, 0.38, 0.68), 920, 82, 26)
	b2.pressed.connect(func():
		GameState.add_xp(55)
		GameState.ore += 2
		_start_party3d_battle(stage_i, true)
	)
	vb.add_child(b2)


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

	var ok := _mk_btn("Принять в отряд (+90 XP, +100💰) и вернуться в Гильдию!", Color(0.18, 0.64, 0.36), 720, 84, 28)
	ok.pressed.connect(func():
		GameState.unlock_hero("akane")
		GameState.unlock_hero("hina")
		GameState.gold += 100
		GameState.ore += 1
		GameState.add_xp(90)
		GameState.mark_quest_completed("q_old_bridge")
		GameState.mark_node_completed("old_bridge")
		_active_quest = {}
		_show_town_screen(0)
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


func _show_solo_hero_picker(mode: String, chosen_slug: String = "") -> void:
	_clear_screen()
	_make_bg("res://assets/backgrounds/party_bg_forest_pano.png" if mode == "survival" else "res://assets/backgrounds/party_bg_ruins_pano.png", 0.72)
	var active_slug := chosen_slug if (not chosen_slug.is_empty() and GameState.unlocked_heroes.has(chosen_slug)) else String(GameState.party[0])

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 70; vb.offset_top = 34; vb.offset_right = -70; vb.offset_bottom = -34
	vb.add_theme_constant_override("separation", 18)
	_screen_root.add_child(vb)

	var title := Label.new()
	title.text = "🌪 ВЫБЕРИ ГЕРОИНЮ ДЛЯ ВЫЖИВАНИЯ" if mode == "survival" else "🏆 ВЫБЕРИ ГЕРОИНЮ ДЛЯ ДУЭЛИ 1-НА-1"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.48))
	vb.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)

	for slug in GameState.unlocked_heroes:
		var scap: String = String(slug)
		var spec: Dictionary = GameState.hero_db[scap]
		var is_sel := scap == active_slug
		var card := Button.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 190)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.18, 0.24, 0.36, 0.96) if is_sel else Color(0.10, 0.12, 0.20, 0.90)
		sb.border_color = Color(1.0, 0.88, 0.28) if is_sel else Color(0.40, 0.46, 0.62)
		sb.border_width_left = 4 if is_sel else 2; sb.border_width_right = 4 if is_sel else 2
		sb.border_width_top = 4 if is_sel else 2; sb.border_width_bottom = 4 if is_sel else 2
		sb.set_corner_radius_all(14)
		card.add_theme_stylebox_override("normal", sb)
		card.pressed.connect(func(): _show_solo_hero_picker(mode, scap))
		grid.add_child(card)

		var hb := HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 12; hb.offset_top = 10; hb.offset_right = -12; hb.offset_bottom = -10
		hb.add_theme_constant_override("separation", 12)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(hb)

		var pt := TextureRect.new()
		pt.texture = GameState.load_portrait_texture(scap)
		pt.custom_minimum_size = Vector2(130, 130)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(pt)

		var cv := VBoxContainer.new()
		cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(cv)

		var nl := Label.new()
		nl.text = ("%s ✓" % String(spec["name"])) if is_sel else String(spec["name"])
		nl.add_theme_font_size_override("font_size", 26)
		nl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.42) if is_sel else Color(0.95, 0.97, 1.0))
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(nl)

		var sl := Label.new()
		sl.text = "%s\nАТК %d • HP %d" % [String(spec["role"]), GameState.get_hero_atk(scap), GameState.get_hero_hp(scap)]
		sl.add_theme_font_size_override("font_size", 19)
		sl.add_theme_color_override("font_color", Color(0.80, 0.86, 0.96))
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(sl)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 20)
	vb.add_child(foot)

	var b_back := _mk_btn("Назад", Color(0.42, 0.26, 0.30), 260, 76, 26)
	b_back.pressed.connect(func(): _show_town_screen(0))
	foot.add_child(b_back)

	var aname := String(GameState.hero_db[active_slug]["name"])
	var b_go := _mk_btn("⚔️ В бой за %s!" % aname, Color(0.18, 0.62, 0.36), 480, 76, 28)
	b_go.pressed.connect(func():
		if mode == "survival": _start_survival_battle(active_slug)
		else: _start_duel_battle(active_slug)
	)
	foot.add_child(b_go)


func _start_survival_battle(hero_slug: String = "") -> void:
	_clear_screen()
	var b: Control = BattleSurvivalScript.new()
	b.setup(hero_slug if not hero_slug.is_empty() else String(GameState.party[0]))
	b.battle_finished.connect(_on_battle_finished)
	_active_battle = b
	_screen_root.add_child(b)


func _start_duel_battle(hero_slug: String = "") -> void:
	_clear_screen()
	var b: Control = BattleDuelScript.new()
	b.setup(hero_slug if not hero_slug.is_empty() else String(GameState.party[0]))
	b.battle_finished.connect(_on_battle_finished)
	_active_battle = b
	_screen_root.add_child(b)


func _start_tactical_battle() -> void:
	_clear_screen()
	var b: Control = BattleTacticalScript.new()
	b.setup(GameState.party)
	b.battle_finished.connect(_on_battle_finished)
	_active_battle = b
	_screen_root.add_child(b)


func _on_battle_finished(victory: bool, rewards: Dictionary) -> void:
	if is_instance_valid(_active_battle):
		_active_battle.queue_free()
	_active_battle = null
	_screen_root.visible = true

	if not victory:
		_road_trip_target = ""
		_active_quest = {}
		_show_battle_result(false, 0, 0, 0, 0, [], "")
		return

	var gain_gold := int(rewards.get("gold", 0))
	var gain_ore := int(rewards.get("ore", 0))
	var gain_cry := int(rewards.get("crystal", 0))
	var gain_xp := 75
	var new_heroes: Array[String] = []
	var arrived_city := ""

	if not _active_quest.is_empty():
		gain_gold = int(_active_quest.get("gold", gain_gold))
		gain_ore = int(_active_quest.get("ore", gain_ore))
		gain_cry = int(_active_quest.get("crystal", gain_cry))
		gain_xp = int(_active_quest.get("xp", 80))
		for s in _active_quest.get("unlock", []):
			if GameState.unlock_hero(String(s)):
				new_heroes.append(String(s))
		GameState.mark_quest_completed(String(_active_quest["id"]))
		_active_quest = {}
	elif not _road_trip_target.is_empty():
		gain_xp = 150
		GameState.unlock_city(_road_trip_target)
		_active_town_node = GameState.get_node_by_id(_road_trip_target)
		arrived_city = String(_active_town_node.get("name", ""))
		_road_trip_target = ""
	else:
		if _active_node_id == "ruins_3d":
			if GameState.unlock_hero("vesper"): new_heroes.append("vesper")
		elif _active_node_id == "arena_duel":
			if GameState.unlock_hero("yuki"): new_heroes.append("yuki")
			if GameState.unlock_hero("kolobok"): new_heroes.append("kolobok")
		elif _active_node_id == "dragon_boss":
			if GameState.unlock_hero("aoi"): new_heroes.append("aoi")
			if GameState.unlock_hero("unicorn"): new_heroes.append("unicorn")
		if not _active_node_id.is_empty():
			GameState.mark_node_completed(_active_node_id)

	GameState.gold += gain_gold
	GameState.ore += gain_ore
	GameState.crystal += gain_cry
	var lv_ups := GameState.add_xp(gain_xp)
	GameState.save_to_slot(0)
	_show_battle_result(true, gain_xp, lv_ups, gain_gold, gain_ore, new_heroes, arrived_city)


func _show_battle_result(victory: bool, gain_xp: int, lv_ups: int, gain_gold: int, gain_ore: int, new_heroes: Array[String], arrived_city: String) -> void:
	_clear_screen()
	_make_bg("res://assets/ui/town_city_bg.png" if not arrived_city.is_empty() else "res://assets/ui/town_village_bg.png", 0.68)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.offset_left = -460; vb.offset_right = 460; vb.offset_top = -300; vb.offset_bottom = 300
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 20)
	_screen_root.add_child(vb)

	var title := Label.new()
	if not victory:
		title.text = "ПОРАЖЕНИЕ / ОТСТУПЛЕНИЕ"
		title.add_theme_color_override("font_color", Color(1.0, 0.42, 0.42))
	elif not arrived_city.is_empty():
		title.text = "🎉 ПРИБЫТИЕ В %s!" % arrived_city.to_upper()
		title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.42))
	else:
		title.text = "★ КВЕСТ ВЫПОЛНЕН!"
		title.add_theme_color_override("font_color", Color(0.45, 0.96, 0.58))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	vb.add_child(title)

	var details := Label.new()
	if victory:
		var lv_txt := ("\n🏅 ПОВЫШЕНИЕ! Ранг %s (Ур. %d)!" % [GameState.get_party_rank(), GameState.party_level]) if lv_ups > 0 else ("\n🏅 Ранг %s • Ур. %d (%d/%d XP)" % [GameState.get_party_rank(), GameState.party_level, GameState.party_xp, GameState.xp_for_next_level()])
		var hero_txt := ""
		if not new_heroes.is_empty():
			hero_txt = "\n★ Новые напарницы в отряде: %s" % ", ".join(new_heroes)
		details.text = "Награда: +%d XP   •   +%d золота   •   +%d руды%s%s" % [gain_xp, gain_gold, gain_ore, lv_txt, hero_txt]
	else:
		details.text = "Отряд вернулся в город для отдыха. Подкачайся в Гильдии или заточи оружие в Кузнице!"
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	details.autowrap_mode = TextServer.AUTOWRAP_WORD
	details.add_theme_font_size_override("font_size", 28)
	vb.add_child(details)

	var btn_ok := _mk_btn("Войти в %s →" % arrived_city if not arrived_city.is_empty() else "Вернуться в Гильдию →", Color(0.18, 0.60, 0.36), 540, 82, 28)
	btn_ok.pressed.connect(func(): _show_town_screen(0))
	vb.add_child(btn_ok)
