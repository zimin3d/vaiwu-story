extends Control

signal battle_finished(victory: bool, rewards: Dictionary)

const UiThemeScript := preload("res://scripts/ui_theme.gd")

var hero_slug: String = "rin"
var _time_left: float = 20.0
var _kills: int = 0
var _hp: float = 100.0
var _max_hp: float = 100.0
var _hero_pos := Vector2(960, 540)
var _target_pos := Vector2(960, 540)
var _dragging := false
var _atk_cd := 0.0
var _atk_anim_timer := 0.0
var _spawn_cd := 0.4
var _hit_flash := 0.0
var _elapsed := 0.0
var _done := false

var _hero_spr: TextureRect
var _idle_frames: Array[Texture2D] = []
var _atk_frames: Array[Texture2D] = []
var _info_lbl: Label
var _hp_bar: ProgressBar
var _enemies: Array = []
var _bolts: Array = []
var _slime_tex: Texture2D
var _bat_tex: Texture2D
var _orb_tex: Texture2D


func setup(slug: String) -> void:
	hero_slug = slug


func _ready() -> void:
	anchor_left = 0.0; anchor_top = 0.0; anchor_right = 1.0; anchor_bottom = 1.0
	offset_left = 0.0; offset_top = 0.0; offset_right = 0.0; offset_bottom = 0.0
	var gs := get_node_or_null("/root/GameState")
	_max_hp = float(gs.get_hero_hp(hero_slug)) if gs != null else 220.0
	_hp = _max_hp

	var vp := get_viewport_rect().size
	if vp.x < 200.0: vp = Vector2(1920.0, 1080.0)
	_hero_pos = vp * 0.5
	_target_pos = _hero_pos

	# Solid forest base color so grey clear-color can NEVER show
	var base_bg := ColorRect.new()
	base_bg.color = Color(0.11, 0.20, 0.12, 1.0)
	base_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base_bg)

	# Full-screen tiled forest ground (crisp 1:1 seamless tiling!)
	var bg := TextureRect.new()
	bg.name = "GroundBg"
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.texture = load("res://assets/floors/floor_forest.png") as Texture2D
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var tint := ColorRect.new()
	tint.color = Color(0.04, 0.08, 0.05, 0.24)
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tint)

	_slime_tex = load("res://assets/sprites/monster_slime_side.png") as Texture2D
	_bat_tex = load("res://assets/sprites/monster_bat_side.png") as Texture2D
	_orb_tex = load("res://assets/particles/particle_orb.png") as Texture2D

	# Load all available idle & attack sprite frames (supports 8..24 frames!)
	for f in 24:
		var ip := "res://assets/sprites/sprite_%s_battle_idle_%02d.png" % [hero_slug, f]
		if ResourceLoader.exists(ip):
			var ti := load(ip) as Texture2D
			if ti != null: _idle_frames.append(ti)
		var ap := "res://assets/sprites/sprite_%s_battle_attack_%02d.png" % [hero_slug, f]
		if ResourceLoader.exists(ap):
			var ta := load(ap) as Texture2D
			if ta != null: _atk_frames.append(ta)

	_hero_spr = TextureRect.new()
	_hero_spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero_spr.texture = _idle_frames[0] if _idle_frames.size() > 0 else null
	_hero_spr.custom_minimum_size = Vector2(180, 180)
	_hero_spr.size = Vector2(180, 180)
	_hero_spr.position = _hero_pos - Vector2(90, 90)
	_hero_spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_spr.z_index = 10
	add_child(_hero_spr)

	# Ornate JRPG top HUD
	var top := Panel.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 98
	top.z_index = 30
	top.add_theme_stylebox_override("panel", UiThemeScript.make_header_box())
	add_child(top)

	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 24; hb.offset_top = 10; hb.offset_right = -24; hb.offset_bottom = -10
	hb.add_theme_constant_override("separation", 18)
	top.add_child(hb)

	var ptex: Texture2D = gs.load_portrait_texture(hero_slug) if gs != null else (load("res://assets/portraits/portrait_%s.png" % hero_slug) as Texture2D)
	hb.add_child(UiThemeScript.make_framed_portrait(ptex, Vector2(74, 74), false))

	_info_lbl = Label.new()
	_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_info_lbl.add_theme_font_size_override("font_size", 26)
	_info_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.70))
	hb.add_child(_info_lbl)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(300, 30)
	_hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hp_bar.max_value = _max_hp; _hp_bar.value = _hp; _hp_bar.show_percentage = false
	var hbg := StyleBoxFlat.new(); hbg.bg_color = Color(0.14, 0.08, 0.10, 0.95); hbg.set_corner_radius_all(8)
	var hfl := StyleBoxFlat.new(); hfl.bg_color = Color(0.24, 0.86, 0.44, 1.0); hfl.set_corner_radius_all(8)
	_hp_bar.add_theme_stylebox_override("background", hbg)
	_hp_bar.add_theme_stylebox_override("fill", hfl)
	hb.add_child(_hp_bar)

	var b_flee := Button.new()
	b_flee.text = "Отступить"
	b_flee.custom_minimum_size = Vector2(180, 56)
	b_flee.add_theme_font_size_override("font_size", 22)
	UiThemeScript.style_button(b_flee, Color(0.56, 0.22, 0.24), false)
	b_flee.pressed.connect(func():
		if not _done:
			_done = true
			battle_finished.emit(false, {})
	)
	hb.add_child(b_flee)

	var hname := String(gs.hero_db.get(hero_slug, {}).get("name", hero_slug.capitalize())) if gs != null else hero_slug.capitalize()
	var hint := Label.new()
	hint.text = "Играет: %s  •  Веди пальцем по экрану, чтобы уклоняться! Атака автоматическая." % hname
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -56
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 24)
	hint.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	hint.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.10, 0.95))
	hint.add_theme_constant_override("outline_size", 4)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.z_index = 30
	add_child(hint)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_dragging = event.pressed
		if _dragging: _target_pos = event.position
	elif event is InputEventMouseMotion and _dragging:
		_target_pos = event.position
	elif event is InputEventScreenTouch:
		_dragging = event.pressed
		if _dragging: _target_pos = event.position
	elif event is InputEventScreenDrag:
		_target_pos = event.position


func _process(delta: float) -> void:
	if _done: return
	_elapsed += delta
	_time_left -= delta
	if _hit_flash > 0.0:
		_hit_flash -= delta
	if _time_left <= 0.0:
		_done = true
		battle_finished.emit(true, {"gold": 90 + _kills * 12, "ore": 3, "crystal": 1, "essence": 0})
		return

	var gs := get_node_or_null("/root/GameState")
	var vp := get_viewport_rect().size
	if vp.x < 200.0: vp = Vector2(1920.0, 1080.0)
	var dir := _target_pos - _hero_pos
	var moving := dir.length() > 12.0
	if moving:
		_hero_pos += dir.normalized() * minf(dir.length(), 440.0 * delta)
		if absf(dir.x) > 6.0:
			_hero_spr.flip_h = dir.x > 0.0
	_hero_pos.x = clampf(_hero_pos.x, 90.0, vp.x - 90.0)
	_hero_pos.y = clampf(_hero_pos.y, 130.0, vp.y - 95.0)
	var walk_bob := sin(_elapsed * 14.0) * 6.0 if moving else sin(_elapsed * 4.5) * 2.0
	_hero_spr.position = _hero_pos - Vector2(90, 90 + walk_bob)
	_hero_spr.modulate = Color(1.0, 0.55, 0.55) if _hit_flash > 0.0 else Color.WHITE

	if _atk_anim_timer > 0.0:
		_atk_anim_timer = maxf(0.0, _atk_anim_timer - delta)
		if _atk_frames.size() > 0:
			var p := clampf(1.0 - (_atk_anim_timer / 0.42), 0.0, 1.0)
			_hero_spr.texture = _atk_frames[clampi(int(p * _atk_frames.size()), 0, _atk_frames.size() - 1)]
	elif _idle_frames.size() > 0:
		_hero_spr.texture = _idle_frames[int(_elapsed * 9.0) % _idle_frames.size()]

	_spawn_cd -= delta
	if _spawn_cd <= 0.0 and _enemies.size() < 12:
		_spawn_cd = 0.85
		var edge := randi() % 4
		var p := Vector2(randf_range(80, vp.x - 80), 115) if edge == 0 else (
			Vector2(randf_range(80, vp.x - 80), vp.y - 90) if edge == 1 else (
			Vector2(60, randf_range(120, vp.y - 100)) if edge == 2 else Vector2(vp.x - 60, randf_range(120, vp.y - 100))
		))
		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = _slime_tex if randf() < 0.6 else _bat_tex
		tr.custom_minimum_size = Vector2(104, 104)
		tr.size = Vector2(104, 104)
		tr.position = p - Vector2(52, 52)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
		_enemies.append({"node": tr, "pos": p, "hp": 45.0, "phase": randf() * TAU})

	_atk_cd -= delta
	if _atk_cd <= 0.0 and not _enemies.is_empty():
		_atk_cd = 0.52
		_atk_anim_timer = 0.42
		var best: Dictionary = _enemies[0]
		var bd := _hero_pos.distance_to(best["pos"] as Vector2)
		for e in _enemies:
			var d := _hero_pos.distance_to(e["pos"] as Vector2)
			if d < bd: bd = d; best = e
		var b := TextureRect.new()
		b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		b.texture = _orb_tex
		b.custom_minimum_size = Vector2(44, 44)
		b.size = Vector2(44, 44)
		b.position = _hero_pos - Vector2(22, 22)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(b)
		var bdir := ((best["pos"] as Vector2) - _hero_pos).normalized()
		_bolts.append({"node": b, "pos": _hero_pos, "vel": bdir * 780.0, "age": 0.0})

	var atk_val := float(gs.get_hero_atk(hero_slug)) if gs != null else 38.0
	var alive_b: Array = []
	for b in _bolts:
		b["age"] = float(b["age"]) + delta
		b["pos"] = (b["pos"] as Vector2) + (b["vel"] as Vector2) * delta
		(b["node"] as TextureRect).position = (b["pos"] as Vector2) - Vector2(22, 22)
		var hit := false
		for e in _enemies:
			if (b["pos"] as Vector2).distance_to(e["pos"] as Vector2) < 55.0:
				e["hp"] = float(e["hp"]) - atk_val
				hit = true
				break
		if hit or float(b["age"]) > 1.8:
			(b["node"] as TextureRect).queue_free()
		else:
			alive_b.append(b)
	_bolts = alive_b

	var alive_e: Array = []
	for e in _enemies:
		if float(e["hp"]) <= 0.0:
			(e["node"] as TextureRect).queue_free()
			_kills += 1
			continue
		var ep: Vector2 = e["pos"]
		var edir := (_hero_pos - ep).normalized()
		ep += edir * 145.0 * delta
		e["pos"] = ep
		e["phase"] = float(e["phase"]) + delta * 6.0
		var bob := sin(float(e["phase"])) * 5.0
		var enode: TextureRect = e["node"] as TextureRect
		enode.position = ep - Vector2(48, 48 + bob)
		enode.flip_h = edir.x < 0.0
		if ep.distance_to(_hero_pos) < 62.0:
			_hp -= 30.0 * delta
			_hit_flash = 0.22
			if _hp <= 0.0:
				_done = true
				battle_finished.emit(false, {})
				return
		alive_e.append(e)
	_enemies = alive_e

	var hname := String(gs.hero_db.get(hero_slug, {}).get("name", hero_slug.capitalize())) if gs != null else hero_slug.capitalize()
	_info_lbl.text = "%s  •  Время: %.1fс  •  Побеждено: %d  •  HP %d/%d" % [hname, maxf(0.0, _time_left), _kills, int(_hp), int(_max_hp)]
	_hp_bar.value = _hp
