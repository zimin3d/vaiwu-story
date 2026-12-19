extends Control

signal battle_finished(victory: bool, rewards: Dictionary)

var hero_slug: String = "rin"
var _time_left: float = 20.0
var _kills: int = 0
var _hp: float = 100.0
var _max_hp: float = 100.0
var _hero_pos := Vector2(960, 540)
var _target_pos := Vector2(960, 540)
var _dragging := false
var _atk_cd := 0.0
var _spawn_cd := 0.4
var _done := false

var _hero_spr: TextureRect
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
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_max_hp = float(GameState.get_hero_hp(hero_slug))
	_hp = _max_hp

	var vp := get_viewport_rect().size
	if vp.x < 200.0: vp = Vector2(1920.0, 1080.0)
	_hero_pos = vp * 0.5
	_target_pos = _hero_pos

	var bg := TextureRect.new()
	bg.texture = load("res://assets/floors/floor_forest.png") as Texture2D
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_slime_tex = load("res://assets/sprites/monster_slime_side.png") as Texture2D
	_bat_tex = load("res://assets/sprites/monster_bat_side.png") as Texture2D
	_orb_tex = load("res://assets/particles/particle_orb.png") as Texture2D

	_hero_spr = TextureRect.new()
	_hero_spr.texture = load("res://assets/sprites/sprite_%s_battle_idle_00.png" % hero_slug) as Texture2D
	_hero_spr.custom_minimum_size = Vector2(150, 150)
	_hero_spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero_spr.position = _hero_pos - Vector2(75, 75)
	add_child(_hero_spr)

	var top := Panel.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 90
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.05, 0.07, 0.12, 0.86)
	top.add_theme_stylebox_override("panel", sb)
	add_child(top)

	_info_lbl = Label.new()
	_info_lbl.position = Vector2(32, 22)
	_info_lbl.add_theme_font_size_override("font_size", 32)
	top.add_child(_info_lbl)

	_hp_bar = ProgressBar.new()
	_hp_bar.position = Vector2(760, 28); _hp_bar.size = Vector2(420, 34)
	_hp_bar.max_value = _max_hp; _hp_bar.value = _hp; _hp_bar.show_percentage = false
	top.add_child(_hp_bar)

	var hint := Label.new()
	hint.text = "Веди пальцем по экрану, чтобы уклоняться! Героиня атакует автоматически."
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -64
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 26)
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
	_time_left -= delta
	if _time_left <= 0.0:
		_done = true
		battle_finished.emit(true, {"gold": 90 + _kills * 12, "ore": 3, "crystal": 1, "essence": 0})
		return

	var vp := get_viewport_rect().size
	if vp.x < 200.0: vp = Vector2(1920.0, 1080.0)
	var dir := _target_pos - _hero_pos
	if dir.length() > 10.0:
		_hero_pos += dir.normalized() * minf(dir.length(), 430.0 * delta)
		_hero_spr.flip_h = dir.x > 0.0
	_hero_pos.x = clampf(_hero_pos.x, 80.0, vp.x - 80.0)
	_hero_pos.y = clampf(_hero_pos.y, 120.0, vp.y - 100.0)
	_hero_spr.position = _hero_pos - Vector2(75, 75)

	_spawn_cd -= delta
	if _spawn_cd <= 0.0 and _enemies.size() < 12:
		_spawn_cd = 0.85
		var edge := randi() % 4
		var p := Vector2(randf_range(80, vp.x - 80), 110) if edge == 0 else (
			Vector2(randf_range(80, vp.x - 80), vp.y - 90) if edge == 1 else (
			Vector2(60, randf_range(120, vp.y - 100)) if edge == 2 else Vector2(vp.x - 60, randf_range(120, vp.y - 100))
		))
		var tr := TextureRect.new()
		tr.texture = _slime_tex if randf() < 0.6 else _bat_tex
		tr.custom_minimum_size = Vector2(92, 92)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.position = p - Vector2(46, 46)
		add_child(tr)
		_enemies.append({"node": tr, "pos": p, "hp": 45.0})

	_atk_cd -= delta
	if _atk_cd <= 0.0 and not _enemies.is_empty():
		_atk_cd = 0.45
		var best: Dictionary = _enemies[0]
		var bd := _hero_pos.distance_to(best["pos"] as Vector2)
		for e in _enemies:
			var d := _hero_pos.distance_to(e["pos"] as Vector2)
			if d < bd: bd = d; best = e
		var b := TextureRect.new()
		b.texture = _orb_tex
		b.custom_minimum_size = Vector2(44, 44)
		b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		b.position = _hero_pos - Vector2(22, 22)
		add_child(b)
		var bdir := ((best["pos"] as Vector2) - _hero_pos).normalized()
		_bolts.append({"node": b, "pos": _hero_pos, "vel": bdir * 780.0, "age": 0.0})

	var alive_b: Array = []
	for b in _bolts:
		b["age"] = float(b["age"]) + delta
		b["pos"] = (b["pos"] as Vector2) + (b["vel"] as Vector2) * delta
		(b["node"] as TextureRect).position = (b["pos"] as Vector2) - Vector2(22, 22)
		var hit := false
		for e in _enemies:
			if (b["pos"] as Vector2).distance_to(e["pos"] as Vector2) < 55.0:
				e["hp"] = float(e["hp"]) - float(GameState.get_hero_atk(hero_slug))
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
		(e["node"] as TextureRect).position = ep - Vector2(46, 46)
		if ep.distance_to(_hero_pos) < 62.0:
			_hp -= 24.0 * delta
			if _hp <= 0.0 and not _done:
				_done = true
				battle_finished.emit(false, {})
				return
		alive_e.append(e)
	_enemies = alive_e

	_hp_bar.value = _hp
	_info_lbl.text = "ВЫЖИВАНИЕ  |  Осталось: %.0fс  |  Повержено: %d" % [ceil(_time_left), _kills]
