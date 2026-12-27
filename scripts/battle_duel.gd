extends Control

signal battle_finished(victory: bool, rewards: Dictionary)

const HeroSkeleton2DScript := preload("res://scripts/hero_skeleton_2d.gd")

var hero_slug: String = "rin"
var _hero_hp: float = 220.0
var _hero_max: float = 220.0
var _boss_hp: float = 380.0
var _boss_max: float = 380.0
var _guard := false
var _ult_charge := 35
var _elapsed := 0.0
var _boss_shake := 0.0

var _log_lbl: Label
var _hero_bar: ProgressBar
var _boss_bar: ProgressBar
var _ult_btn: Button
var _pot_btn: Button
var _hero_rig: Node2D
var _boss_spr: TextureRect


func setup(slug: String) -> void:
	hero_slug = slug


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	_hero_max = float(GameState.get_hero_hp(hero_slug))
	_hero_hp = _hero_max

	var bg := TextureRect.new()
	bg.texture = load("res://assets/backgrounds/party_bg_ruins_pano.png") as Texture2D
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.05, 0.12, 0.50)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 48; vb.offset_top = 28; vb.offset_right = -48; vb.offset_bottom = -28
	vb.add_theme_constant_override("separation", 18)
	add_child(vb)

	var hname := String(GameState.hero_db.get(hero_slug, {}).get("name", hero_slug.capitalize()))
	var title := Label.new()
	title.text = "ДУЭЛЬ НА АРЕНЕ  —  %s vs КАМЕННЫЙ ЧЕМПИОН" % hname.to_upper()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	vb.add_child(title)

	# Centered Arena container (adapts cleanly to 16:9, 16:10, and 4:3 screens!)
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
	_boss_spr.texture = load("res://assets/sprites/monster_golem_side.png") as Texture2D
	_boss_spr.custom_minimum_size = Vector2(320, 320)
	_boss_spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_boss_spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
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

	# Live 60 FPS Skeleton2D heroine in Duel!
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(340, 340)
	svc.stretch = true
	hero_box.add_child(svc)

	var vp := SubViewport.new()
	vp.size = Vector2i(448, 448)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)

	_hero_rig = HeroSkeleton2DScript.new()
	_hero_rig.setup(hero_slug)
	vp.add_child(_hero_rig)

	_hero_bar = ProgressBar.new()
	_hero_bar.custom_minimum_size = Vector2(300, 28)
	_hero_bar.max_value = _hero_max; _hero_bar.value = _hero_hp
	hero_box.add_child(_hero_bar)

	_log_lbl = Label.new()
	_log_lbl.text = "Твой ход! Выбери действие."
	_log_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_log_lbl.add_theme_font_size_override("font_size", 28)
	vb.add_child(_log_lbl)

	# Responsive full-width button row (NEVER overflows horizontally!)
	var btns := HBoxContainer.new()
	btns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns.add_theme_constant_override("separation", 12)
	btns.custom_minimum_size = Vector2(0, 86)
	vb.add_child(btns)

	btns.add_child(_mk_btn("⚔️ Удар", Color(0.22, 0.48, 0.86), func(): _turn("atk")))
	btns.add_child(_mk_btn("🛡 Блок (+Заряд)", Color(0.28, 0.42, 0.56), func(): _turn("guard")))
	_ult_btn = _mk_btn("🔥 Ульта (35%)", Color(0.90, 0.56, 0.14), func(): _turn("ult"))
	btns.add_child(_ult_btn)
	_pot_btn = _mk_btn("🧪 Зелье (%d)" % GameState.potions, Color(0.18, 0.62, 0.42), func(): _turn("pot"))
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


func _mk_btn(t: String, col: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 82)
	b.add_theme_font_size_override("font_size", 24)
	var sb := StyleBoxFlat.new(); sb.bg_color = col; sb.set_corner_radius_all(14)
	b.add_theme_stylebox_override("normal", sb)
	b.pressed.connect(cb)
	return b


func _turn(act: String) -> void:
	_guard = false
	var atk := GameState.get_hero_atk(hero_slug)
	if act == "atk":
		var d := int(atk * 1.9)
		_boss_hp -= float(d)
		_boss_shake = 0.22
		if _hero_rig != null: _hero_rig.play_anim("attack")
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
		if _hero_rig != null: _hero_rig.play_anim("ult")
		_log_lbl.text = "СУПЕРУДАР! %d урона!" % d
	elif act == "pot":
		if GameState.potions <= 0: return
		GameState.potions -= 1
		_hero_hp = minf(_hero_max, _hero_hp + 110.0)
		_log_lbl.text = "Использовано зелье (+110 HP)!"

	if _boss_hp <= 0.0:
		battle_finished.emit(true, {"gold": 180, "ore": 2, "crystal": 2, "essence": 1})
		return

	var bdmg := randi_range(28, 42)
	if _guard: bdmg = int(float(bdmg) * 0.4)
	_hero_hp -= float(bdmg)
	if act != "atk" and act != "ult" and _hero_rig != null:
		_hero_rig.play_anim("hit")
	_log_lbl.text += "  Чемпион ударил на -%d HP." % bdmg
	if _hero_hp <= 0.0:
		battle_finished.emit(false, {})
		return
	_refresh()


func _refresh() -> void:
	_hero_bar.value = _hero_hp
	_boss_bar.value = _boss_hp
	_ult_btn.disabled = _ult_charge < 100
	_ult_btn.text = "🔥 УЛЬТА!" if _ult_charge >= 100 else "🔥 Ульта (%d%%)" % _ult_charge
	_pot_btn.disabled = GameState.potions <= 0
	_pot_btn.text = "🧪 Зелье (%d)" % GameState.potions
