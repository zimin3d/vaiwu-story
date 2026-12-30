extends Node3D

signal battle_finished(victory: bool, rewards: Dictionary)

const UiThemeScript := preload("res://scripts/ui_theme.gd")

const STAGES := [
	{"name": "Древние руины",   "bg": "res://assets/backgrounds/party_bg_ruins_pano.png",         "floor": "res://assets/floors/floor_ruins.png",         "part_col": Color(0.55, 0.95, 1.00, 0.85), "enemies": ["slime", "golem", "bat"]},
	{"name": "Тёмный лес",      "bg": "res://assets/backgrounds/party_bg_forest_pano.png",        "floor": "res://assets/floors/floor_forest.png",        "part_col": Color(1.00, 0.95, 0.58, 0.85), "enemies": ["slime", "wolf", "bat"]},
	{"name": "Логово Стража",   "bg": "res://assets/backgrounds/party_bg_dragon_pano.png",        "floor": "res://assets/floors/floor_dragon.png",        "part_col": Color(1.00, 0.52, 0.22, 0.90), "enemies": ["orc", "golem", "wyvern"]},
	{"name": "Гоблинская роща", "bg": "res://assets/backgrounds/party_bg_goblin_camp_pano.png",   "floor": "res://assets/floors/floor_goblin_camp.png",   "part_col": Color(1.00, 0.82, 0.42, 0.85), "enemies": ["goblin", "goblin", "wolf"]},
	{"name": "Паучий овраг",    "bg": "res://assets/backgrounds/party_bg_spider_ravine_pano.png", "floor": "res://assets/floors/floor_spider_ravine.png", "part_col": Color(0.52, 0.98, 0.65, 0.85), "enemies": ["spider", "spider", "bat"]},
	{"name": "Забытый склеп",   "bg": "res://assets/backgrounds/party_bg_crypt_pano.png",         "floor": "res://assets/floors/floor_crypt.png",         "part_col": Color(0.45, 0.86, 1.00, 0.88), "enemies": ["skeleton", "skeleton", "bat"]},
	{"name": "Болото Туманов",  "bg": "res://assets/backgrounds/party_bg_swamp_pano.png",         "floor": "res://assets/floors/floor_swamp.png",         "part_col": Color(0.42, 0.92, 0.88, 0.85), "enemies": ["spider", "orc", "slime"]},
]

const MONSTER_DB := {
	"slime":    {"name": "Слайм",   "base": "monster_slime_side",    "fly": 0.0,  "height": 1.38, "atb_rate": 0.18, "hp": 240.0},
	"golem":    {"name": "Голем",   "base": "monster_golem_side",    "fly": 0.0,  "height": 2.15, "atb_rate": 0.12, "hp": 420.0},
	"bat":      {"name": "Мышь",    "base": "monster_bat_side",      "fly": 1.15, "height": 1.25, "atb_rate": 0.22, "hp": 220.0},
	"goblin":   {"name": "Гоблин",  "base": "monster_goblin_side",   "fly": 0.0,  "height": 1.55, "atb_rate": 0.24, "hp": 260.0},
	"spider":   {"name": "Паук",    "base": "monster_spider_side",   "fly": 0.0,  "height": 1.50, "atb_rate": 0.23, "hp": 280.0},
	"wolf":     {"name": "Волк",    "base": "monster_wolf_side",     "fly": 0.0,  "height": 1.65, "atb_rate": 0.27, "hp": 300.0},
	"skeleton": {"name": "Скелет",  "base": "monster_skeleton_side", "fly": 0.0,  "height": 1.85, "atb_rate": 0.19, "hp": 340.0},
	"orc":      {"name": "Орк",     "base": "monster_orc_side",      "fly": 0.0,  "height": 2.10, "atb_rate": 0.15, "hp": 440.0},
	"wyvern":   {"name": "Виверна", "base": "monster_wyvern_side",   "fly": 1.05, "height": 2.05, "atb_rate": 0.21, "hp": 460.0},
}

const HERO_SLOTS_3D := [
	Vector3(1.65, 0.0, -0.95),
	Vector3(2.85, 0.0,  0.65),
	Vector3(3.95, 0.0, -0.35),
]

const ENEMY_POS_3D := [
	Vector3(-3.70, 0.0, -0.45),
	Vector3(-2.10, 0.0,  0.60),
	Vector3(-2.95, 0.0, -1.05),
]

var stage_idx: int = 0
var is_boss: bool = false
var party_slugs: Array[String] = ["rin", "akane", "hina"]

var _cam: Camera3D
var _bg_mat: StandardMaterial3D
var _floor_mat: StandardMaterial3D
var _hit_particles: CPUParticles3D
var _ult_particles: CPUParticles3D
var _ult_pillar: MeshInstance3D
var _ult_pillar_mat: StandardMaterial3D
var _ult_shockwave: Sprite3D
var _target_ring: Sprite3D
var _active_ring: Sprite3D

var _ui: CanvasLayer
var _dim_overlay: ColorRect
var _cutin_panel: Panel
var _cutin_portrait: TextureRect
var _cutin_label: Label
var _wave_label: Label
var _btn_auto: Button
var _btn_speed: Button
var _btn_s1: Button
var _btn_s2: Button
var _btn_ult: Button

var _heroes: Array = []
var _enemies: Array = []
var _hero_cards: Array = []
var _float_texts: Array = []
var _slash_vfx: Array = []
var _slash_tex: ImageTexture
var _portraits: Dictionary = {}

var _active_hero_idx := 0
var _target_enemy_idx := 1
var _auto_battle := false
var _speed_mult := 1.0
var _elapsed := 0.0
var _shake_timer := 0.0
var _hitstop_timer := 0.0
var _ult_seq_timer := 0.0
var _ult_seq_dur := 1.25
var _ult_seq_hero_idx := -1
var _ult_seq_color := Color(1.0, 0.8, 0.2)
var _ult_impact_done := false
var _cutin_timer := 0.0
var _done := false


func setup(p_stage_idx: int, p_is_boss: bool, p_party: Array[String]) -> void:
	stage_idx = clampi(p_stage_idx, 0, STAGES.size() - 1)
	is_boss = p_is_boss
	party_slugs = p_party.duplicate()
	if party_slugs.is_empty():
		party_slugs = ["rin"]


func _ready() -> void:
	var gs := get_node_or_null("/root/GameState")
	_auto_battle = bool(gs.settings.get("auto_battle", false)) if gs != null else false
	_speed_mult = float(gs.settings.get("battle_speed", 1.0)) if gs != null else 1.0
	for slug in party_slugs:
		var t := load("res://assets/portraits/portrait_%s.png" % slug) as Texture2D
		if t != null:
			_portraits[slug] = t
	_build_env_and_arena()
	_slash_tex = _make_slash_tex()
	_build_vfx()
	_build_ui()
	_spawn_heroes()
	_spawn_enemies()
	_update_hud()


func _make_slash_tex() -> ImageTexture:
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := float(sz) * 0.5
	for y in sz:
		for x in sz:
			var nx := (float(x) - c) / c
			var ny := (float(y) - c) / c
			var r1 := sqrt(nx * nx + ny * ny)
			var r2 := sqrt(pow(nx + 0.24, 2.0) + pow(ny + 0.14, 2.0))
			if r1 < 0.94 and r1 > 0.34 and r2 > 0.62 and nx > -0.35:
				var edge := clampf((0.94 - r1) * 7.0, 0.0, 1.0) * clampf((r2 - 0.62) * 5.0, 0.0, 1.0)
				img.set_pixel(x, y, Color(1.0, 0.98, 0.92, clampf(edge * 1.35, 0.0, 1.0)))
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)


func _spawn_slash_vfx(world_pos: Vector3, col: Color, big: bool = false) -> void:
	if _slash_tex == null: return
	var s := Sprite3D.new()
	s.texture = _slash_tex
	s.pixel_size = 0.020 if big else 0.014
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.no_depth_test = true
	s.render_priority = 8
	s.position = world_pos + Vector3(0.0, 1.05, 0.35)
	s.modulate = col * Color(1.35, 1.35, 1.35, 1.0)
	s.rotation_degrees.z = randf_range(-38.0, 38.0)
	s.scale = Vector3(0.55, 0.55, 1.0)
	add_child(s)
	_slash_vfx.append({"node": s, "age": 0.0, "dur": 0.26 if big else 0.20, "col": col})


func _make_circle_tex(col: Color) -> ImageTexture:
	var sz := 96
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := float(sz) * 0.5
	for y in sz:
		for x in sz:
			var r := sqrt(pow((x - c) / c, 2.0) + pow((y - c) / c, 2.0))
			var a := 0.0
			if r <= 1.0 and r >= 0.78:
				a = 1.0 - abs(r - 0.89) / 0.11
			img.set_pixel(x, y, Color(col.r, col.g, col.b, col.a * a))
	return ImageTexture.create_from_image(img)


func _build_curved_backdrop_mesh(radius: float, height: float, y_bottom: float, arc_deg: float, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_rad: float = deg_to_rad(arc_deg * 0.5)
	for i in segments:
		var t0: float = float(i) / float(segments)
		var t1: float = float(i + 1) / float(segments)
		var a0: float = lerpf(-half_rad, half_rad, t0)
		var a1: float = lerpf(-half_rad, half_rad, t1)
		var p00 := Vector3(sin(a0) * radius, y_bottom, -cos(a0) * radius)
		var p10 := Vector3(sin(a1) * radius, y_bottom, -cos(a1) * radius)
		var p01 := Vector3(sin(a0) * radius, y_bottom + height, -cos(a0) * radius)
		var p11 := Vector3(sin(a1) * radius, y_bottom + height, -cos(a1) * radius)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(p00)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p10)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(p11)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(p00)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(p11)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p01)
	return st.commit()


func _build_env_and_arena() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.04, 0.10)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.88, 0.88, 0.96)
	env.ambient_light_energy = 1.15
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 1.15
	add_child(sun)

	_cam = Camera3D.new()
	_cam.fov = 38.0
	_cam.position = Vector3(0.0, 2.70, 9.60)
	add_child(_cam)
	_cam.make_current()
	_cam.look_at(Vector3(0.0, 1.25, 0.0), Vector3.UP)

	var st: Dictionary = STAGES[stage_idx]
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30.0, 12.0)
	floor_mesh.mesh = plane
	_floor_mat = StandardMaterial3D.new()
	_floor_mat.albedo_texture = load(String(st["floor"])) as Texture2D
	_floor_mat.uv1_scale = Vector3(8.0, 3.2, 1.0)
	_floor_mat.roughness = 0.85
	floor_mesh.material_override = _floor_mat
	add_child(floor_mesh)

	var bg_mesh := MeshInstance3D.new()
	bg_mesh.mesh = _build_curved_backdrop_mesh(11.5, 10.5, -0.6, 170.0, 32)
	bg_mesh.position = Vector3(0.0, 0.0, 2.2)
	_bg_mat = StandardMaterial3D.new()
	_bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bg_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bg_mat.albedo_texture = load(String(st["bg"])) as Texture2D
	bg_mesh.material_override = _bg_mat
	add_child(bg_mesh)


func _build_vfx() -> void:
	_target_ring = Sprite3D.new()
	_target_ring.texture = _make_circle_tex(Color(1.0, 0.28, 0.28, 0.92))
	_target_ring.rotation_degrees = Vector3(-90, 0, 0)
	_target_ring.pixel_size = 0.016
	_target_ring.shaded = false
	add_child(_target_ring)

	_active_ring = Sprite3D.new()
	_active_ring.texture = _make_circle_tex(Color(1.0, 0.86, 0.24, 0.95))
	_active_ring.rotation_degrees = Vector3(-90, 0, 0)
	_active_ring.pixel_size = 0.017
	_active_ring.shaded = false
	add_child(_active_ring)

	_hit_particles = CPUParticles3D.new()
	_hit_particles.emitting = false
	_hit_particles.one_shot = true
	_hit_particles.explosiveness = 0.92
	_hit_particles.amount = 30
	_hit_particles.lifetime = 0.45
	_hit_particles.spread = 180.0
	_hit_particles.gravity = Vector3(0, -3.0, 0)
	_hit_particles.initial_velocity_min = 2.0
	_hit_particles.initial_velocity_max = 5.4
	var hq := QuadMesh.new(); hq.size = Vector2(0.55, 0.55)
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.albedo_texture = load("res://assets/particles/particle_star.png") as Texture2D
	hm.vertex_color_use_as_albedo = true
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hq.material = hm
	_hit_particles.mesh = hq
	add_child(_hit_particles)

	_ult_particles = CPUParticles3D.new()
	_ult_particles.emitting = false
	_ult_particles.one_shot = true
	_ult_particles.explosiveness = 0.88
	_ult_particles.amount = 72
	_ult_particles.lifetime = 0.72
	_ult_particles.spread = 180.0
	_ult_particles.gravity = Vector3(0, -1.8, 0)
	_ult_particles.initial_velocity_min = 3.0
	_ult_particles.initial_velocity_max = 8.0
	var uq := QuadMesh.new(); uq.size = Vector2(0.85, 0.85)
	uq.material = hm
	_ult_particles.mesh = uq
	add_child(_ult_particles)

	_ult_pillar = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.65; cyl.bottom_radius = 2.15; cyl.height = 12.0
	_ult_pillar.mesh = cyl
	_ult_pillar_mat = StandardMaterial3D.new()
	_ult_pillar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ult_pillar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ult_pillar_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ult_pillar_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ult_pillar.material_override = _ult_pillar_mat
	_ult_pillar.position = Vector3(-2.9, 6.0, -0.3)
	_ult_pillar.visible = false
	add_child(_ult_pillar)

	_ult_shockwave = Sprite3D.new()
	_ult_shockwave.texture = _make_circle_tex(Color(1.0, 1.0, 1.0, 0.95))
	_ult_shockwave.rotation_degrees = Vector3(-90, 0, 0)
	_ult_shockwave.pixel_size = 0.018
	_ult_shockwave.shaded = false
	_ult_shockwave.visible = false
	add_child(_ult_shockwave)


func _spawn_heroes() -> void:
	var gs := get_node_or_null("/root/GameState")
	for i in min(party_slugs.size(), 3):
		var slug: String = party_slugs[i]
		var spec: Dictionary = gs.HERO_DB[slug] if gs != null else {"name": slug.capitalize(), "ult": "УЛЬТА!", "color": Color(1.0, 0.6, 0.3), "spd": "Средн.", "foot_y": 185.0, "atb_rate": 0.25, "atk_dur": 0.6, "idle_fps": 7.5}
		var base_pos: Vector3 = HERO_SLOTS_3D[i]
		var idle_frames: Array[Texture2D] = []
		var atk_frames: Array[Texture2D] = []
		# Auto-detect 8..24 frame sprite sequences (supports 16-frame MiniMax H3 HQ animations!)
		for f in 24:
			var ipath := "res://assets/sprites/sprite_%s_battle_idle_%02d.png" % [slug, f]
			if ResourceLoader.exists(ipath):
				var ti := load(ipath) as Texture2D
				if ti != null: idle_frames.append(ti)
			var apath := "res://assets/sprites/sprite_%s_battle_attack_%02d.png" % [slug, f]
			if ResourceLoader.exists(apath):
				var ta := load(apath) as Texture2D
				if ta != null: atk_frames.append(ta)

		var root := Node3D.new()
		root.position = base_pos
		add_child(root)

		var foot_y := float(spec["foot_y"])
		var sh := Sprite3D.new()
		if idle_frames.size() > 0: sh.texture = idle_frames[0]
		sh.pixel_size = 0.0068; sh.centered = true; sh.offset = Vector2(0, foot_y)
		sh.rotation_degrees = Vector3(-90.0, 18.0, 0.0); sh.scale = Vector3(1.0, 0.44, 1.0)
		sh.position = Vector3(0, 0.015, 0); sh.modulate = Color(0.03, 0.02, 0.08, 0.42)
		sh.shaded = false; sh.double_sided = true; sh.render_priority = 1
		root.add_child(sh)

		# Direct Sprite3D rendering (NO SubViewport -> fixes Adreno 710 grey screen permanently!)
		var spr := Sprite3D.new()
		if idle_frames.size() > 0:
			spr.texture = idle_frames[0]
		spr.pixel_size = 0.0068; spr.centered = true; spr.offset = Vector2(0, foot_y)
		spr.shaded = false; spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		root.add_child(spr)

		var max_hp := float(gs.get_hero_hp(slug)) if gs != null else 220.0
		_heroes.append({
			"slug": slug, "name": String(spec["name"]), "ult": String(spec["ult"]),
			"color": spec["color"] as Color, "spd": String(spec["spd"]),
			"atk_power": float(gs.get_hero_atk(slug)) if gs != null else 38.0,
			"atb_rate": float(spec["atb_rate"]), "atk_dur": float(spec["atk_dur"]), "idle_fps": float(spec["idle_fps"]),
			"idle": idle_frames, "attack": atk_frames, "root": root, "sprite": spr, "shadow": sh, "base_pos": base_pos,
			"hp": max_hp, "max_hp": max_hp, "atb": 0.25 + i * 0.26, "super": 50.0 + i * 20.0,
			"s1_cd": 0.0, "s2_cd": 0.0, "atk_timer": 0.0, "hit_flash": 0.0,
		})


func _spawn_enemies() -> void:
	var hp_mult := 1.75 if is_boss else 1.0
	var st: Dictionary = STAGES[stage_idx]
	var enemy_keys: Array = st["enemies"]
	for i in min(enemy_keys.size(), ENEMY_POS_3D.size()):
		var mkey: String = String(enemy_keys[i])
		var d: Dictionary = MONSTER_DB[mkey]
		var base_pos: Vector3 = ENEMY_POS_3D[i]
		var fly := float(d["fly"])
		var tex := load("res://assets/sprites/%s.png" % d["base"]) as Texture2D
		var th := float(d["height"]) * (1.28 if (is_boss and i == 1) else 1.0)
		var ps: float = th / float(tex.get_height()) if tex != null else 0.005
		var off_y: float = float(tex.get_height()) * 0.44 if tex != null else 155.0

		var root := Node3D.new()
		root.position = base_pos
		add_child(root)

		var sh := Sprite3D.new()
		sh.texture = tex; sh.centered = true; sh.offset = Vector2(0, off_y); sh.pixel_size = ps
		sh.rotation_degrees = Vector3(-90.0, 18.0, 0.0); sh.scale = Vector3(1.0, 0.44, 1.0)
		sh.position = Vector3(0, 0.015, 0); sh.modulate = Color(0.03, 0.02, 0.08, 0.40)
		sh.shaded = false; sh.double_sided = true; sh.render_priority = 1
		root.add_child(sh)

		var spr := Sprite3D.new()
		spr.texture = tex; spr.pixel_size = ps; spr.centered = true; spr.offset = Vector2(0, off_y)
		spr.position = Vector3(0, fly, 0); spr.shaded = false; spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		root.add_child(spr)

		var mhp := float(d["hp"]) * hp_mult
		_enemies.append({
			"name": ("БОСС " if (is_boss and i == 1) else "") + String(d["name"]),
			"root": root, "sprite": spr, "base_pos": base_pos, "fly": fly,
			"atb_rate": float(d["atb_rate"]), "hp": mhp, "max_hp": mhp,
			"atb": 0.15 + i * 0.25, "hit_flash": 0.0, "dead": false,
		})
	_target_enemy_idx = 1


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	add_child(_ui)

	_dim_overlay = ColorRect.new()
	_dim_overlay.color = Color(0.02, 0.01, 0.06, 0.0)
	_dim_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_dim_overlay)

	var top_bar := Panel.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 92
	top_bar.add_theme_stylebox_override("panel", UiThemeScript.make_header_box())
	_ui.add_child(top_bar)

	_wave_label = Label.new()
	_wave_label.position = Vector2(28, 20)
	_wave_label.add_theme_font_size_override("font_size", 32)
	top_bar.add_child(_wave_label)

	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hb.offset_left = -640; hb.offset_top = 14; hb.offset_right = -24; hb.offset_bottom = 72
	hb.alignment = BoxContainer.ALIGNMENT_END
	hb.add_theme_constant_override("separation", 12)
	top_bar.add_child(hb)

	_btn_speed = _make_btn("1x" if _speed_mult < 1.5 else "2x", Color(0.26, 0.28, 0.42), 110)
	_btn_speed.pressed.connect(func():
		_speed_mult = 2.0 if _speed_mult < 1.5 else 1.0
		_btn_speed.text = "2x" if _speed_mult > 1.5 else "1x"
	)
	hb.add_child(_btn_speed)

	_btn_auto = _make_btn("AUTO: ON" if _auto_battle else "AUTO: OFF", Color(0.18, 0.54, 0.34), 200)
	_btn_auto.pressed.connect(func():
		_auto_battle = not _auto_battle
		_btn_auto.text = "AUTO: ON" if _auto_battle else "AUTO: OFF"
	)
	hb.add_child(_btn_auto)

	var btn_flee := _make_btn("Отступить", Color(0.58, 0.22, 0.24), 190)
	btn_flee.pressed.connect(func():
		if not _done:
			_done = true
			battle_finished.emit(false, {})
	)
	hb.add_child(btn_flee)

	var bot := Panel.new()
	bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_top = -182
	bot.add_theme_stylebox_override("panel", UiThemeScript.make_panel_box(Color(1, 1, 1, 0.96), 16, 12))
	_ui.add_child(bot)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 18; row.offset_top = 12; row.offset_right = -18; row.offset_bottom = -12
	row.add_theme_constant_override("separation", 12)
	bot.add_child(row)

	var cards := HBoxContainer.new()
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.size_flags_stretch_ratio = 1.15
	cards.add_theme_constant_override("separation", 10)
	row.add_child(cards)

	for i in min(party_slugs.size(), 3):
		var c := _make_card(i)
		cards.add_child(c["panel"])
		_hero_cards.append(c)

	var skills := HBoxContainer.new()
	skills.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skills.add_theme_constant_override("separation", 10)
	row.add_child(skills)

	var b_atk := _make_skill_btn("АТАКА", Color(0.22, 0.46, 0.86))
	b_atk.pressed.connect(func(): _trigger_action(_active_hero_idx, 0))
	skills.add_child(b_atk)

	_btn_s1 = _make_skill_btn("НАВЫК 1\nAoE", Color(0.84, 0.34, 0.22))
	_btn_s1.pressed.connect(func(): _trigger_action(_active_hero_idx, 1))
	skills.add_child(_btn_s1)

	_btn_s2 = _make_skill_btn("НАВЫК 2\nЛечение", Color(0.16, 0.62, 0.44))
	_btn_s2.pressed.connect(func(): _trigger_action(_active_hero_idx, 2))
	skills.add_child(_btn_s2)

	_btn_ult = _make_skill_btn("УЛЬТА\nSUPER", Color(0.92, 0.64, 0.14))
	_btn_ult.pressed.connect(func(): _trigger_action(_active_hero_idx, 3))
	skills.add_child(_btn_ult)

	_cutin_panel = Panel.new()
	_cutin_panel.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	_cutin_panel.anchor_top = 0.20; _cutin_panel.anchor_bottom = 0.72
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color(0.07, 0.04, 0.16, 0.92)
	cs.border_width_top = 6; cs.border_width_bottom = 6
	cs.border_color = Color(1.0, 0.84, 0.24)
	_cutin_panel.add_theme_stylebox_override("panel", cs)
	_cutin_panel.visible = false
	_ui.add_child(_cutin_panel)

	var chb := HBoxContainer.new()
	chb.set_anchors_preset(Control.PRESET_FULL_RECT)
	chb.offset_left = 80; chb.offset_top = 10; chb.offset_right = -80; chb.offset_bottom = -10
	_cutin_panel.add_child(chb)

	_cutin_label = Label.new()
	_cutin_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cutin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cutin_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cutin_label.add_theme_font_size_override("font_size", 60)
	_cutin_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.45))
	chb.add_child(_cutin_label)

	_cutin_portrait = TextureRect.new()
	_cutin_portrait.custom_minimum_size = Vector2(500, 500)
	_cutin_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cutin_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chb.add_child(_cutin_portrait)


func _make_btn(t: String, col: Color, w: float) -> Button:
	var b := Button.new()
	b.text = t; b.custom_minimum_size = Vector2(w, 56)
	b.add_theme_font_size_override("font_size", 22)
	UiThemeScript.style_button(b, col, false)
	return b


func _make_skill_btn(t: String, col: Color) -> Button:
	var b := Button.new()
	b.text = t
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 23)
	UiThemeScript.style_button(b, col, false)
	return b


func _make_card(idx: int) -> Dictionary:
	var p := Button.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.11, 0.20, 0.94)
	sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 2
	sb.border_color = Color(0.32, 0.36, 0.52, 0.7)
	sb.set_corner_radius_all(12)
	p.add_theme_stylebox_override("normal", sb)
	p.pressed.connect(func(): _active_hero_idx = idx)

	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 8; hb.offset_top = 8; hb.offset_right = -8; hb.offset_bottom = -8
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(hb)

	var port := TextureRect.new()
	port.custom_minimum_size = Vector2(106, 106)
	port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	port.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(port)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(vb)

	var nl := Label.new(); nl.add_theme_font_size_override("font_size", 24); nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(nl)
	var hp_t := UiThemeScript.make_trailing_bar(Color(0.24, 0.86, 0.44), 16.0)
	var atb_b := _make_bar(Color(0.32, 0.78, 1.00), 12)
	var sup_b := _make_bar(Color(1.00, 0.78, 0.20), 12)
	vb.add_child(hp_t["wrap"] as Control); vb.add_child(atb_b); vb.add_child(sup_b)
	return {"panel": p, "style": sb, "portrait": port, "name": nl, "hp_t": hp_t, "atb": atb_b, "super": sup_b}


func _make_bar(col: Color, h: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false; bar.custom_minimum_size = Vector2(0, h)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new(); bg.bg_color = Color(0.05, 0.05, 0.09, 0.95); bg.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg)
	var fl := StyleBoxFlat.new(); fl.bg_color = col; fl.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", fl)
	return bar


func _first_alive_enemy() -> int:
	for i in _enemies.size():
		if not bool(_enemies[i]["dead"]):
			return i
	return -1


func _trigger_action(hero_idx: int, kind: int) -> void:
	if _done or _heroes.is_empty(): return
	var h: Dictionary = _heroes[clampi(hero_idx, 0, _heroes.size() - 1)]
	if float(h["atk_timer"]) > 0.0: return
	if kind == 1 and float(h["s1_cd"]) > 0.0: return
	if kind == 2 and float(h["s2_cd"]) > 0.0: return
	if kind == 3 and float(h["super"]) < 100.0: return

	h["atk_timer"] = float(h["atk_dur"])
	h["atb"] = 0.0
	if kind == 1: h["s1_cd"] = 6.0
	if kind == 2: h["s2_cd"] = 10.0
	if kind == 3:
		h["super"] = 0.0
	else:
		h["super"] = minf(100.0, float(h["super"]) + (35.0 if kind > 0 else 24.0))

	var base_atk: float = float(h["atk_power"])
	if kind == 2:
		for ally in _heroes:
			ally["hp"] = minf(float(ally["max_hp"]), float(ally["hp"]) + 75.0)
			_spawn_float_text((ally["base_pos"] as Vector3) + Vector3(0, 2.5, 0), "+75 HP", Color(0.32, 0.98, 0.56))
	elif kind == 3:
		_ult_seq_hero_idx = clampi(hero_idx, 0, _heroes.size() - 1)
		_ult_seq_timer = _ult_seq_dur
		_ult_seq_color = h["color"] as Color
		_ult_impact_done = false
		h["atk_timer"] = _ult_seq_dur
		var atk_arr: Array = h["attack"]
		_cutin_portrait.texture = atk_arr[2] as Texture2D if atk_arr.size() > 2 else null
		_cutin_label.text = "%s\n%s" % [String(h["name"]).to_upper(), String(h["ult"])]
		_cutin_timer = 0.75
		_cutin_panel.visible = true
		if _cutin_panel.is_inside_tree():
			_cutin_panel.modulate.a = 0.0
			_cutin_panel.scale = Vector2(1.12, 0.86)
			var ctw := _cutin_panel.create_tween().set_parallel(true)
			ctw.tween_property(_cutin_panel, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_EXPO)
			ctw.tween_property(_cutin_panel, "scale", Vector2(1.0, 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif kind == 1:
		_shake_timer = 0.20
		var gs := get_node_or_null("/root/GameState")
		var smult: float = float(gs.get_hero_skill_mult(String(h["slug"]))) if gs != null else 1.0
		var dmg := int(base_atk * 2.4 * smult)
		for e in _enemies:
			if not bool(e["dead"]):
				_apply_damage(e, dmg, h["color"] as Color, "-%d" % dmg, true)
	else:
		_shake_timer = 0.08
		var ti := _target_enemy_idx
		if ti < 0 or ti >= _enemies.size() or bool(_enemies[ti]["dead"]):
			ti = _first_alive_enemy()
		if ti >= 0:
			var is_crit := randf() < 0.22
			var dmg := int(base_atk * (2.75 if is_crit else 1.8))
			var col := Color(1.0, 0.88, 0.26) if is_crit else (h["color"] as Color)
			_apply_damage(_enemies[ti], dmg, col, ("CRIT! -%d" % dmg) if is_crit else ("-%d" % dmg), is_crit)


func _apply_damage(e: Dictionary, dmg: int, col: Color, msg: String, big_fx: bool = false) -> void:
	e["hp"] = float(e["hp"]) - float(dmg)
	e["hit_flash"] = 0.20
	if dmg >= 90 or big_fx:
		_hitstop_timer = 0.045
	_spawn_slash_vfx((e["base_pos"] as Vector3) + Vector3(0, float(e["fly"]), 0), col, big_fx)
	_hit_particles.position = (e["base_pos"] as Vector3) + Vector3(0, 1.0 + float(e["fly"]), 0.2)
	_hit_particles.color = col
	_hit_particles.restart(); _hit_particles.emitting = true
	_spawn_float_text((e["base_pos"] as Vector3) + Vector3(0, 2.0 + float(e["fly"]), 0), msg, col, big_fx)
	if float(e["hp"]) <= 0.0:
		e["dead"] = true
		(e["root"] as Node3D).visible = false
		if _first_alive_enemy() < 0 and not _done:
			_done = true
			var rw := {"gold": 220 if is_boss else 140, "ore": 4 if is_boss else 2, "crystal": 3 if is_boss else 1, "essence": 2 if is_boss else 1}
			battle_finished.emit(true, rw)


func _spawn_float_text(world_pos: Vector3, msg: String, col: Color, is_big: bool = false) -> void:
	var lbl := Label.new()
	lbl.text = msg
	lbl.position = _cam.unproject_position(world_pos) - Vector2(60, 20)
	var fsz := 52 if (is_big or msg.begins_with("ULT") or msg.begins_with("CRIT")) else 40
	lbl.add_theme_font_size_override("font_size", fsz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.08, 0.96))
	lbl.add_theme_constant_override("outline_size", 7 if is_big else 5)
	_ui.add_child(lbl)
	_float_texts.append({"label": lbl, "age": 0.0, "vel": Vector2(randf_range(-55.0, 55.0), -210.0 if is_big else -155.0)})


func _process(delta: float) -> void:
	if _done: return
	if _hitstop_timer > 0.0:
		_hitstop_timer -= delta
		return
	var dt := delta * _speed_mult
	_elapsed += dt

	if _cutin_timer > 0.0:
		_cutin_timer -= delta
		_dim_overlay.color.a = clampf(_cutin_timer * 0.55, 0.0, 0.42)
		if _cutin_timer <= 0.0:
			_cutin_panel.visible = false; _dim_overlay.color.a = 0.0

	if _ult_seq_timer > 0.0:
		_ult_seq_timer -= delta
		var uprog: float = clampf(1.0 - (_ult_seq_timer / _ult_seq_dur), 0.0, 1.0)
		if uprog >= 0.42 and not _ult_impact_done:
			_ult_impact_done = true
			_shake_timer = 0.45
			_ult_pillar.visible = true
			_ult_shockwave.position = Vector3(-2.9, 0.04, -0.3)
			_ult_shockwave.visible = true
			_ult_particles.position = Vector3(-2.9, 1.4, -0.2)
			_ult_particles.color = _ult_seq_color
			_ult_particles.restart(); _ult_particles.emitting = true
			var dmg := 260
			for e in _enemies:
				if not bool(e["dead"]):
					_apply_damage(e, dmg, _ult_seq_color, "ULT! -%d" % dmg)
		if uprog >= 0.42:
			var imp_t: float = clampf((uprog - 0.42) / 0.52, 0.0, 1.0)
			_ult_pillar_mat.albedo_color = Color(_ult_seq_color.r, _ult_seq_color.g, _ult_seq_color.b, (1.0 - imp_t) * 0.72)
			var sw := 0.6 + imp_t * 6.0
			_ult_shockwave.scale = Vector3(sw, sw, 1.0)
			_ult_shockwave.modulate = Color(_ult_seq_color.r, _ult_seq_color.g, _ult_seq_color.b, (1.0 - imp_t) * 0.95)
		if _ult_seq_timer <= 0.0:
			_ult_pillar.visible = false; _ult_shockwave.visible = false; _ult_seq_hero_idx = -1

	_cam.position = Vector3(sin(_elapsed * 0.55) * 0.35, 2.70, 9.60)
	if _shake_timer > 0.0:
		_shake_timer -= delta
		_cam.position += Vector3(randf_range(-0.14, 0.14), randf_range(-0.10, 0.10), 0.0)
	_cam.look_at(Vector3(0.0, 1.25, 0.0), Vector3.UP)

	for i in _heroes.size():
		var h: Dictionary = _heroes[i]
		h["atb"] = minf(1.0, float(h["atb"]) + dt * float(h["atb_rate"]))
		h["s1_cd"] = maxf(0.0, float(h["s1_cd"]) - dt)
		h["s2_cd"] = maxf(0.0, float(h["s2_cd"]) - dt)
		var spr: Sprite3D = h["sprite"]
		var root: Node3D = h["root"]
		spr.modulate = Color(1.0, 0.55, 0.55) if float(h["hit_flash"]) > 0.0 else Color.WHITE
		if float(h["hit_flash"]) > 0.0: h["hit_flash"] = float(h["hit_flash"]) - delta

		if i == _ult_seq_hero_idx and _ult_seq_timer > 0.0:
			var up: float = clampf(1.0 - (_ult_seq_timer / _ult_seq_dur), 0.0, 1.0)
			var uatk: Array = h["attack"]
			if uatk.size() > 0: spr.texture = uatk[clampi(int(up * uatk.size()), 0, uatk.size() - 1)]
			root.position = (h["base_pos"] as Vector3) + Vector3(-sin(up * PI) * 2.6, sin(up * PI) * 0.6, 0.0)
			spr.modulate = Color(1.35, 1.25, 1.05)
		elif float(h["atk_timer"]) > 0.0:
			h["atk_timer"] = maxf(0.0, float(h["atk_timer"]) - dt)
			var p: float = 1.0 - (float(h["atk_timer"]) / float(h["atk_dur"]))
			var atk: Array = h["attack"]
			if atk.size() > 0: spr.texture = atk[clampi(int(p * atk.size()), 0, atk.size() - 1)]
			root.position = (h["base_pos"] as Vector3) + Vector3(-sin(p * PI) * 1.4, 0.0, 0.0)
		else:
			var idle: Array = h["idle"]
			if idle.size() > 0: spr.texture = idle[(int(_elapsed * float(h["idle_fps"])) + i * 2) % idle.size()]
			root.position = h["base_pos"] as Vector3
		(h["shadow"] as Sprite3D).texture = spr.texture

		if _auto_battle and float(h["atb"]) >= 1.0 and float(h["atk_timer"]) <= 0.0:
			_active_hero_idx = i
			if float(h["super"]) >= 100.0: _trigger_action(i, 3)
			elif float(h["s1_cd"]) <= 0.0: _trigger_action(i, 1)
			else: _trigger_action(i, 0)

	for i in _enemies.size():
		var e: Dictionary = _enemies[i]
		if bool(e["dead"]): continue
		e["sprite"].position.y = float(e["fly"]) + sin(_elapsed * 3.4 + i * 1.4) * (0.14 if float(e["fly"]) > 0.0 else 0.03)
		e["atb"] = minf(1.0, float(e["atb"]) + dt * float(e["atb_rate"]))
		if float(e["atb"]) >= 1.0 and not _heroes.is_empty():
			e["atb"] = 0.0
			var v: Dictionary = _heroes[randi() % _heroes.size()]
			var edmg := randi_range(16, 26)
			v["hp"] = maxf(15.0, float(v["hp"]) - float(edmg))
			v["hit_flash"] = 0.18
			_spawn_float_text((v["base_pos"] as Vector3) + Vector3(0, 2.3, 0), "-%d" % edmg, Color(1.0, 0.35, 0.35))
		if float(e["hit_flash"]) > 0.0:
			e["hit_flash"] = float(e["hit_flash"]) - delta
			e["sprite"].modulate = Color(1.0, 0.52, 0.52)
		else:
			e["sprite"].modulate = Color.WHITE

	var alive_e := _first_alive_enemy()
	if alive_e >= 0:
		_target_ring.visible = true
		_target_ring.position = (_enemies[alive_e]["base_pos"] as Vector3) + Vector3(0, 0.025, 0)
	if not _heroes.is_empty():
		_active_ring.position = (_heroes[_active_hero_idx]["root"] as Node3D).position + Vector3(0, 0.025, 0)

	var alive_sl: Array = []
	for sv in _slash_vfx:
		sv["age"] = float(sv["age"]) + delta
		var sn: Sprite3D = sv["node"]
		var sdur: float = float(sv["dur"])
		if float(sv["age"]) >= sdur:
			sn.queue_free()
		else:
			var p: float = float(sv["age"]) / sdur
			var sc := 0.55 + p * 1.15
			sn.scale = Vector3(sc, sc, 1.0)
			var scol: Color = sv["col"]
			sn.modulate = Color(scol.r * 1.35, scol.g * 1.35, scol.b * 1.35, 1.0 - p)
			alive_sl.append(sv)
	_slash_vfx = alive_sl

	var alive_ft: Array = []
	for ft in _float_texts:
		ft["age"] = float(ft["age"]) + delta
		var lbl: Label = ft["label"]
		if float(ft["age"]) >= 0.90: lbl.queue_free()
		else:
			var vel: Vector2 = ft["vel"]
			vel.y += 420.0 * delta
			ft["vel"] = vel
			lbl.position += vel * delta
			lbl.modulate.a = clampf(1.0 - (float(ft["age"]) / 0.90), 0.0, 1.0)
			alive_ft.append(ft)
	_float_texts = alive_ft
	_update_hud(delta)


func _update_hud(dt: float = 0.016) -> void:
	var alive_cnt := 0
	for e in _enemies:
		if not bool(e["dead"]): alive_cnt += 1
	_wave_label.text = "%s  |  Врагов: %d" % [String(STAGES[stage_idx]["name"]), alive_cnt]
	for i in min(_heroes.size(), _hero_cards.size()):
		var h: Dictionary = _heroes[i]
		var c: Dictionary = _hero_cards[i]
		var slug: String = String(h["slug"])
		(c["portrait"] as TextureRect).texture = _portraits[slug] as Texture2D if _portraits.has(slug) else null
		(c["name"] as Label).text = String(h["name"])
		UiThemeScript.update_trailing_bar(c["hp_t"] as Dictionary, float(h["hp"]), float(h["max_hp"]), dt)
		(c["atb"] as ProgressBar).value = float(h["atb"]) * 100.0
		(c["super"] as ProgressBar).value = float(h["super"])
		(c["style"] as StyleBoxFlat).border_color = Color(1.0, 0.86, 0.28) if i == _active_hero_idx else Color(0.32, 0.36, 0.52, 0.65)
	if not _heroes.is_empty():
		var ah: Dictionary = _heroes[_active_hero_idx]
		_btn_s1.disabled = float(ah["s1_cd"]) > 0.0
		_btn_s2.disabled = float(ah["s2_cd"]) > 0.0
		_btn_ult.disabled = float(ah["super"]) < 100.0
		_btn_ult.text = "УЛЬТА!\nГОТОВА" if float(ah["super"]) >= 100.0 else "УЛЬТА\n%d%%" % int(ah["super"])
