extends Control

signal battle_finished(victory: bool, rewards: Dictionary)

const UiThemeScript := preload("res://scripts/ui_theme.gd")

var hero_slug: String = "rin"
var _hero_hp: float = 220.0
var _hero_max: float = 220.0
var _boss_hp: float = 380.0
var _boss_max: float = 380.0
var _guard := false
var _ult_charge := 35
var _elapsed := 0.0
var _boss_shake := 0.0
var _hero_atk_timer := 0.0
var _hero_hit_flash := 0.0

var _log_lbl: Label
var _hero_bar: ProgressBar
var _boss_bar: ProgressBar
var _ult_btn: Button
var _pot_btn: Button
var _hero_spr: TextureRect
var _boss_spr: TextureRect
var _idle_frames: Array[Texture2D] = []
var _atk_frames: Array[Texture2D] = []


func setup(slug: String) -> void:
	hero_slug = slug


func _ready() -> void:
	anchor_left = 0.0; anchor_top = 0.0; anchor_right = 1.0; anchor_bottom = 1.0
	offset_left = 0.0; offset_top = 0.0; offset_right = 0.0; offset_bottom = 0.0
	var gs := get_node_or_null("/root/GameState")
	_hero_max = float(gs.get_hero_hp(hero_slug)) if gs != null else 220.0
	_hero_hp = _hero_max

	for f in 24:
		var ip := "res://assets/sprites/sprite_%s_battle_idle_%02d.png" % [hero_slug, f]
		if ResourceLoader.exists(ip):
			var ti := load(ip) as Texture2D
			if ti != null: _idle_frames.append(ti)
		var ap := "res://assets/sprites/sprite_%s_battle_attack_%02d.png" % [hero_slug, f]
		if ResourceLoader.exists(ap):
			var ta := load(ap) as Texture2D
			if ta != null: _atk_frames.append(ta)

	var base_bg := ColorRect.new()
	base_bg.color = Color(0.08, 0.09, 0.16, 1.0)
	base_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base_bg)

	var bg := TextureRect.new()
	bg.name = "ArenaBg"
	bg.texture = load("res://assets/backgrounds/party_bg_ruins_pano.png") as Texture2D
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.05, 0.12, 0.44)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 48; vb.offset_top = 24; vb.offset_right = -48; vb.offset_bottom = -24
	vb.add_theme_constant_override("separation", 16)
	add_child(vb)

	var hname := String(gs.hero_db.get(hero_slug, {}).get("name", hero_slug.capitalize())) if gs != null else hero_slug.capitalize()
	var hdr_p := PanelContainer.new()
	hdr_p.add_theme_stylebox_override("panel", UiThemeScript.make_header_box())
	vb.add_child(hdr_p)

	var title := Label.new()
	title.text = "ДУЭЛЬ НА АРЕНЕ  —  %s vs КАМЕННЫЙ ЧЕМПИОН" % hname.to_upper()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.48))
	hdr_p.add_child(title)

	var arena := HBoxContainer.new()
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena.alignment = BoxContainer.ALIGNMENT_CENTER
	arena.add_theme_constant_override("separation", 90)
	vb.add_child(arena)

	var enemy_box := VBoxContainer.new()
	enemy_box.alignment = BoxContainer.ALIGNMENT_CENTER
	enemy_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	enemy_box.add_theme_constant_override("separation", 10)
	arena.add_child(enemy_box)

	var elbl := Label.new()
	elbl.text = "КАМЕННЫЙ ЧЕМПИОН"
	elbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	elbl.add_theme_font_size_override("font_size", 22)
	elbl.add_theme_color_override("font_color", Color(1.0, 0.65, 0.55))
	enemy_box.add_child(elbl)

	_boss_spr = TextureRect.new()
	_boss_spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_boss_spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_boss_spr.texture = load("res://assets/sprites/monster_golem_side.png") as Texture2D
	_boss_spr.custom_minimum_size = Vector2(320, 320)
	_boss_spr.size = Vector2(320, 320)
	enemy_box.add_child(_boss_spr)

	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(300, 28)
	_boss_bar.max_value = _boss_max; _boss_bar.value = _boss_hp
	enemy_box.add_child(_boss_bar)

	var hero_box := VBoxContainer.new()
	hero_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hero_box.add_theme_constant_override("separation", 10)
	arena.add_child(hero_box)

	var hlbl := Label.new()
	hlbl.text = hname.to_upper()
	hlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hlbl.add_theme_font_size_override("font_size", 22)
	hlbl.add_theme_color_override("font_color", Color(0.55, 0.94, 1.0))
	hero_box.add_child(hlbl)

	# Direct multi-frame animated heroine (NO SubViewport -> 100% crash-free on Adreno 710!)
	_hero_spr = TextureRect.new()
	_hero_spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero_spr.texture = _idle_frames[0] if _idle_frames.size() > 0 else null
	_hero_spr.custom_minimum_size = Vector2(340, 340)
	_hero_spr.size = Vector2(340, 340)
	hero_box.add_child(_hero_spr)

	_hero_bar = ProgressBar.new()
	_hero_bar.custom_minimum_size = Vector2(300, 28)
	_hero_bar.max_value = _hero_max; _hero_bar.value = _hero_hp
	hero_box.add_child(_hero_bar)

	_log_lbl = Label.new()
	_log_lbl.text = "Твой ход! Выбери действие."
	_log_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_log_lbl.add_theme_font_size_override("font_size", 26)
	_log_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.10, 0.95))
	_log_lbl.add_theme_constant_override("outline_size", 4)
	vb.add_child(_log_lbl)

	var btns := HBoxContainer.new()
	btns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns.add_theme_constant_override("separation", 12)
	btns.custom_minimum_size = Vector2(0, 86)
	vb.add_child(btns)

	var pots := int(gs.potions) if gs != null else 3
	btns.add_child(_mk_btn("Удар", Color(0.22, 0.48, 0.86), func(): _turn("atk"), true))
	btns.add_child(_mk_btn("Блок (+Заряд)", Color(0.28, 0.42, 0.56), func(): _turn("guard")))
	_ult_btn = _mk_btn("Ульта (35%)", Color(0.90, 0.56, 0.14), func(): _turn("ult"))
	btns.add_child(_ult_btn)
	_pot_btn = _mk_btn("Зелье (%d)" % pots, Color(0.18, 0.62, 0.42), func(): _turn("pot"))
	btns.add_child(_pot_btn)
	btns.add_child(_mk_btn("Отступить", Color(0.54, 0.22, 0.24), func(): battle_finished.emit(false, {})))
	_refresh()


func _process(delta: float) -> void:
	_elapsed += delta
	if _boss_spr != null:
		if _boss_shake > 0.0:
			_boss_shake -= delta
			_boss_spr.modulate = Color(1.0, 0.55, 0.55)
		else:
			_boss_spr.modulate = Color.WHITE
	if _hero_spr != null:
		if _hero_hit_flash > 0.0:
			_hero_hit_flash -= delta
			_hero_spr.modulate = Color(1.0, 0.55, 0.55)
		else:
			_hero_spr.modulate = Color.WHITE
		if _hero_atk_timer > 0.0:
			_hero_atk_timer = maxf(0.0, _hero_atk_timer - delta)
			if _atk_frames.size() > 0:
				var p := clampf(1.0 - (_hero_atk_timer / 0.64), 0.0, 1.0)
				_hero_spr.texture = _atk_frames[clampi(int(p * _atk_frames.size()), 0, _atk_frames.size() - 1)]
		elif _idle_frames.size() > 0:
			_hero_spr.texture = _idle_frames[int(_elapsed * 8.0) % _idle_frames.size()]


func _mk_btn(t: String, col: Color, cb: Callable, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = t
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 82)
	b.add_theme_font_size_override("font_size", 24)
	UiThemeScript.style_button(b, col, primary)
	b.pressed.connect(cb)
	return b


func _turn(act: String) -> void:
	_guard = false
	var gs := get_node_or_null("/root/GameState")
	var atk := int(gs.get_hero_atk(hero_slug)) if gs != null else 38
	if act == "atk":
		var d := int(atk * 1.9)
		_boss_hp -= float(d)
		_boss_shake = 0.22
		_hero_atk_timer = 0.64
		_ult_charge = mini(100, _ult_charge + 35)
		_log_lbl.text = "Ты нанёс %d урона!" % d
	elif act == "guard":
		_guard = true
		_ult_charge = mini(100, _ult_charge + 40)
		_log_lbl.text = "Стойка защиты! Урон снижен на 60%."
	elif act == "ult":
		if _ult_charge < 100: return
		_ult_charge = 0
		var d := int(atk * 4.2)
		_boss_hp -= float(d)
		_boss_shake = 0.35
		_hero_atk_timer = 0.64
		_log_lbl.text = "СУПЕРУДАР! %d урона!" % d
	elif act == "pot":
		if gs == null or int(gs.potions) <= 0: return
		gs.potions -= 1
		_hero_hp = minf(_hero_max, _hero_hp + 110.0)
		_log_lbl.text = "Использовано зелье (+110 HP)!"

	if _boss_hp <= 0.0:
		battle_finished.emit(true, {"gold": 180, "ore": 2, "crystal": 2, "essence": 1})
		return

	var bdmg := randi_range(28, 42)
	if _guard: bdmg = int(float(bdmg) * 0.4)
	_hero_hp -= float(bdmg)
	_hero_hit_flash = 0.22
	_log_lbl.text += "  Чемпион ударил на -%d HP." % bdmg
	if _hero_hp <= 0.0:
		battle_finished.emit(false, {})
		return
	_refresh()


func _refresh() -> void:
	var gs := get_node_or_null("/root/GameState")
	var pots := int(gs.potions) if gs != null else 0
	_hero_bar.value = _hero_hp
	_boss_bar.value = _boss_hp
	_ult_btn.disabled = _ult_charge < 100
	_ult_btn.text = "УЛЬТА!" if _ult_charge >= 100 else "Ульта (%d%%)" % _ult_charge
	_pot_btn.disabled = pots <= 0
	_pot_btn.text = "Зелье (%d)" % pots
