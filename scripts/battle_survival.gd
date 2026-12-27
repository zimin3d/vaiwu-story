extends Control

signal battle_finished(victory: bool, rewards: Dictionary)

const HeroSkeleton2DScript := preload("res://scripts/hero_skeleton_2d.gd")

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
var _hit_cd := 0.0
var _done := false

var _hero_holder: Node2D
var _hero_rig: Node2D
var _hero_shadow: ColorRect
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
	clip_contents = true
	_max_hp = float(GameState.get_hero_hp(hero_slug))
	_hp = _max_hp

	var vp := get_viewport_rect().size
	if vp.x < 200.0: vp = Vector2(1920.0, 1080.0)
	_hero_pos = vp * 0.5
	_target_pos = _hero_pos

	# Bulletproof tiled forest ground (works reliably on Android gl_compatibility!)
	var floor_tex := load("res://assets/floors/floor_forest.png") as Texture2D
	var floor_grid := GridContainer.new()
	floor_grid.columns = 4
	floor_grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	floor_grid.add_theme_constant_override("h_separation", 0)
	floor_grid.add_theme_constant_override("v_separation", 0)
	floor_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(floor_grid)
	for _i in 8:
		var tile := TextureRect.new()
		tile.texture = floor_tex
		tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tile.stretch_mode = TextureRect.STRETCH_SCALE
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		floor_grid.add_child(tile)

	# Subtle vignette tint so projectiles & sprites pop cleanly
	var tint := ColorRect.new()
	tint.color = Color(0.04, 0.08, 0.06, 0.22)
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tint)

	_slime_tex = load("res://assets/sprites/monster_slime_side.png") as Texture2D
	_bat_tex = load("res://assets/sprites/monster_bat_side.png") as Texture2D
	_orb_tex = load("res://assets/particles/particle_orb.png") as Texture2D

	# Live 60 FPS Skeleton2D hero!
	_hero_holder = Node2D.new()
	_hero_holder.position = _hero_pos
	_hero_holder.z_index = 10
	add_child(_hero_holder)

	_hero_rig = HeroSkeleton2DScript.new()
	_hero_rig.setup(hero_slug)
	_hero_rig.scale = Vector2(0.42, 0.42)
	_hero_rig.position = Vector2(-224.0 * 0.42, -260.0 * 0.42)
	_hero_holder.add_child(_hero_rig)

	# Responsive top HUD showing active heroine portrait + name + HP + timer + kills
	var top := Panel.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 96
	top.z_index = 30
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.12, 0.88)
	sb.border_width_bottom = 2
	sb.border_color = Color(0.35, 0.78, 0.50, 0.75)
	top.add_theme_stylebox_override("panel", sb)
	add_child(top)

	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 20; hb.offset_top = 10; hb.offset_right = -20; hb.offset_bottom = -10
	hb.add_theme_constant_override("separation", 18)
	top.add_child(hb)

	var port := TextureRect.new()
	port.texture = GameState.load_portrait_texture(hero_slug)
	port.custom_minimum_size = Vector2(72, 72)
	port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(port)

	_info_lbl = Label.new()
	_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_info_lbl.add_theme_font_size_override("font_size", 28)
	_info_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.70))
	hb.add_child(_info_lbl)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(320, 32)
	_hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hp_bar.max_value = _max_hp; _hp_bar.value = _hp; _hp_bar.show_percentage = false
	var hbg := StyleBoxFlat.new(); hbg.bg_color = Color(0.14, 0.08, 0.10, 0.95); hbg.set_corner_radius_all(8)
	var hfl := StyleBoxFlat.new(); hfl.bg_color = Color(0.24, 0.86, 0.44, 1.0); hfl.set_corner_radius_all(8)
	_hp_bar.add_theme_stylebox_override("background", hbg)
	_hp_bar.add_theme_stylebox_override("fill", hfl)
	hb.add_child(_hp_bar)

	var b_flee := Button.new()
	b_flee.text = "Отступить"
	b_flee.custom_minimum_size = Vector2(170, 56)
	b_flee.add_theme_font_size_override("font_size", 22)
	var fb := StyleBoxFlat.new(); fb.bg_color = Color(0.56, 0.22, 0.24); fb.set_corner_radius_all(12)
	b_flee.add_theme_stylebox_override("normal", fb)
	b_flee.pressed.connect(func():
		if not _done:
			_done = true
			battle_finished.emit(false, {})
	)
	hb.add_child(b_flee)

	var hint := Label.new()
	var hname := String(GameState.hero_db.get(hero_slug, {}).get("name", hero_slug.capitalize()))
	hint.text = "Играет: %s  •  Веди пальцем по экрану, чтобы уклоняться! Атака автоматическая." % hname
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -56
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 24)
	hint.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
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
	_time_left -= delta
	if _hit_cd > 0.0:
		_hit_cd -= delta
	if _time_left <= 0.0:
		_done = true
		battle_finished.emit(true, {"gold": 90 + _kills * 12, "ore": 3, "crystal": 1, "essence": 0})
		return

	var vp := get_viewport_rect().size
	if vp.x < 200.0: vp = Vector2(1920.0, 1080.0)
	var dir := _target_pos - _hero_pos
	var moving := dir.length() > 12.0
	if moving:
		_hero_pos += dir.normalized() * minf(dir.length(), 440.0 * delta)
		# Sprites face LEFT by default -> flip X when moving RIGHT
		_hero_holder.scale.x = -1.0 if dir.x > 6.0 else (1.0 if dir.x < -6.0 else _hero_holder.scale.x)
	_hero_pos.x = clampf(_hero_pos.x, 90.0, vp.x - 90.0)
	_hero_pos.y = clampf(_hero_pos.y, 130.0, vp.y - 95.0)
	_hero_holder.position = _hero_pos
	if _hero_rig != null:
		var cur: String = String(_hero_rig.anim_player.current_animation)
		if cur != "attack" and cur != "hit":
			_hero_rig.play_anim("walk" if moving else "idle")

	_spawn_cd -= delta
	if _spawn_cd <= 0.0 and _enemies.size() < 12:
		_spawn_cd = 0.85
		var edge := randi() % 4
		var p := Vector2(randf_range(80, vp.x - 80), 115) if edge == 0 else (
			Vector2(randf_range(80, vp.x - 80), vp.y - 90) if edge == 1 else (
			Vector2(60, randf_range(120, vp.y - 100)) if edge == 2 else Vector2(vp.x - 60, randf_range(120, vp.y - 100))
		))
		var tr := TextureRect.new()
		tr.texture = _slime_tex if randf() < 0.6 else _bat_tex
		tr.custom_minimum_size = Vector2(96, 96)
		tr.size = Vector2(96, 96)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.position = p - Vector2(48, 48)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
		_enemies.append({"node": tr, "pos": p, "hp": 45.0, "phase": randf() * TAU})

	_atk_cd -= delta
	if _atk_cd <= 0.0 and not _enemies.is_empty():
		_atk_cd = 0.52
		var best: Dictionary = _enemies[0]
		var bd := _hero_pos.distance_to(best["pos"] as Vector2)
		for e in _enemies:
			var d := _hero_pos.distance_to(e["pos"] as Vector2)
			if d < bd: bd = d; best = e
		if _hero_rig != null:
			_hero_rig.play_anim("attack")
		var b := TextureRect.new()
		b.texture = _orb_tex
		b.custom_minimum_size = Vector2(44, 44)
		b.size = Vector2(44, 44)
		b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		b.position = _hero_pos - Vector2(22, 22)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
		e["phase"] = float(e["phase"]) + delta * 6.0
		var bob := sin(float(e["phase"])) * 5.0
		var enode: TextureRect = e["node"] as TextureRect
		enode.position = ep - Vector2(48, 48 + bob)
		enode.flip_h = edir.x < 0.0
		if ep.distance_to(_hero_pos) < 62.0:
			_hp -= 30.0 * delta
			if _hit_cd <= 0.0 and _hero_rig != null:
				_hit_cd = 0.45
				_hero_rig.play_anim("hit")
			if _hp <= 0.0:
				_done = true
				battle_finished.emit(false, {})
				return
		alive_e.append(e)
	_enemies = alive_e

	var hname := String(GameState.hero_db.get(hero_slug, {}).get("name", hero_slug.capitalize()))
	_info_lbl.text = "%s  •  Время: %.1fс  •  Побеждено: %d  •  HP %d/%d" % [hname, maxf(0.0, _time_left), _kills, int(_hp), int(_max_hp)]
	_hp_bar.value = _hp
