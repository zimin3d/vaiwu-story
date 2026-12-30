class_name UiTheme
extends RefCounted

## Unified fantasy JRPG UI styling helpers (9-slice StyleBoxTexture, DOTween-style tweens, rarity/element cards, trailing HP bars).

const TEX_PANEL := preload("res://assets/ui/ui_panel_frame.png")
const TEX_HEADER := preload("res://assets/ui/ui_header_bar.png")
const TEX_PORTRAIT_FRAME := preload("res://assets/ui/ui_portrait_frame.png")
const TEX_BTN_PRIMARY := preload("res://assets/ui/ui_btn_primary.png")
const TEX_BTN_SECONDARY := preload("res://assets/ui/ui_btn_secondary.png")


static func make_panel_box(tint: Color = Color(1.0, 1.0, 1.0, 0.96), pad_x: float = 20.0, pad_y: float = 14.0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = TEX_PANEL
	sb.texture_margin_left = 42.0
	sb.texture_margin_right = 42.0
	sb.texture_margin_top = 42.0
	sb.texture_margin_bottom = 42.0
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.modulate_color = tint
	return sb


static func make_header_box(tint: Color = Color(1.0, 1.0, 1.0, 0.96)) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = TEX_HEADER
	sb.texture_margin_left = 68.0
	sb.texture_margin_right = 68.0
	sb.texture_margin_top = 18.0
	sb.texture_margin_bottom = 18.0
	sb.content_margin_left = 24.0
	sb.content_margin_right = 24.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	sb.modulate_color = tint
	return sb


static func make_card_box(accent_col: Color = Color(0.42, 0.56, 0.86), highlighted: bool = false, bg_alpha: float = 0.92) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.14, 0.24, bg_alpha) if highlighted else Color(0.07, 0.09, 0.16, bg_alpha)
	sb.border_color = accent_col if highlighted else Color(accent_col.r * 0.72, accent_col.g * 0.72, accent_col.b * 0.76, 0.82)
	sb.border_width_left = 6 if highlighted else 4
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(0.0, 0.0, 0.04, 0.42)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb


static func make_dock_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.12, 0.95)
	sb.border_color = Color(0.84, 0.68, 0.30, 0.85)
	sb.border_width_top = 3
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func make_pill_badge(text: String, bg_col: Color, font_sz: int = 16, text_col: Color = Color(1.0, 0.98, 0.94)) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(bg_col.r * 0.45, bg_col.g * 0.45, bg_col.b * 0.45, 0.95)
	sb.border_color = bg_col
	sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 2
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 10; sb.content_margin_right = 10; sb.content_margin_top = 3; sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", text_col)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.08, 0.95))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(lbl)
	return p


static func attach_spring_press(b: Button) -> void:
	b.button_down.connect(func():
		if not is_instance_valid(b) or not b.is_inside_tree(): return
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(0.95, 0.95), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	var release := func():
		if not is_instance_valid(b) or not b.is_inside_tree(): return
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1.0, 1.0), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	b.button_up.connect(release)
	b.mouse_exited.connect(release)


static func animate_stagger(nodes: Array, delay_step: float = 0.035) -> void:
	for i in nodes.size():
		var c: Control = nodes[i] as Control
		if c == null or not is_instance_valid(c) or not c.is_inside_tree():
			continue
		c.modulate.a = 0.0
		var tw := c.create_tween()
		if i > 0:
			tw.tween_interval(minf(float(i) * delay_step, 0.36))
		tw.tween_property(c, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


static func add_notif_dot(ctrl: Control) -> Panel:
	var dot := Panel.new()
	dot.name = "NotifDot"
	dot.custom_minimum_size = Vector2(14, 14)
	dot.size = Vector2(14, 14)
	dot.anchor_left = 1.0; dot.anchor_right = 1.0; dot.anchor_top = 0.0; dot.anchor_bottom = 0.0
	dot.offset_left = -18; dot.offset_right = -4; dot.offset_top = 4; dot.offset_bottom = 18
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.26, 0.28, 1.0)
	sb.border_color = Color(1.0, 0.92, 0.55, 1.0)
	sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 2
	sb.set_corner_radius_all(8)
	dot.add_theme_stylebox_override("panel", sb)
	ctrl.add_child(dot)
	if dot.is_inside_tree():
		var tw := dot.create_tween().set_loops()
		tw.tween_property(dot, "modulate:a", 0.45, 0.65).set_trans(Tween.TRANS_SINE)
		tw.tween_property(dot, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_SINE)
	return dot


static func get_element_info(role_text: String) -> Dictionary:
	var low := role_text.to_lower()
	if low.find("огонь") >= 0:    return {"name": "ОГОНЬ",   "color": Color(1.00, 0.42, 0.24)}
	if low.find("ветер") >= 0:    return {"name": "ВЕТЕР",   "color": Color(0.36, 0.90, 0.64)}
	if low.find("природа") >= 0:  return {"name": "ПРИРОДА", "color": Color(0.42, 0.88, 0.36)}
	if low.find("тьма") >= 0:     return {"name": "ТЬМА",    "color": Color(0.72, 0.36, 1.00)}
	if low.find("сакура") >= 0:   return {"name": "САКУРА",  "color": Color(1.00, 0.58, 0.82)}
	if low.find("вода") >= 0:     return {"name": "ВОДА",    "color": Color(0.28, 0.76, 1.00)}
	if low.find("свет") >= 0:     return {"name": "СВЕТ",    "color": Color(1.00, 0.86, 0.34)}
	if low.find("земля") >= 0:    return {"name": "ЗЕМЛЯ",   "color": Color(0.92, 0.68, 0.28)}
	if low.find("молния") >= 0:   return {"name": "МОЛНИЯ",  "color": Color(1.00, 0.74, 0.22)}
	if low.find("яд") >= 0:       return {"name": "ЯД",      "color": Color(0.40, 0.92, 0.48)}
	if low.find("лёд") >= 0 or low.find("лед") >= 0: return {"name": "ЛЁД", "color": Color(0.52, 0.88, 1.00)}
	return {"name": "СТИХИЯ", "color": Color(0.74, 0.82, 0.96)}


static func make_trailing_bar(fill_col: Color, h: float = 16.0) -> Dictionary:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(0, h)
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var trail := ProgressBar.new()
	trail.show_percentage = false
	trail.set_anchors_preset(Control.PRESET_FULL_RECT)
	trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tbg := StyleBoxFlat.new()
	tbg.bg_color = Color(0.05, 0.05, 0.10, 0.95)
	tbg.set_corner_radius_all(5)
	trail.add_theme_stylebox_override("background", tbg)
	var tfl := StyleBoxFlat.new()
	tfl.bg_color = Color(1.0, 0.92, 0.65, 0.92)
	tfl.set_corner_radius_all(5)
	trail.add_theme_stylebox_override("fill", tfl)
	wrap.add_child(trail)

	var main := ProgressBar.new()
	main.show_percentage = false
	main.set_anchors_preset(Control.PRESET_FULL_RECT)
	main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mbg := StyleBoxEmpty.new()
	main.add_theme_stylebox_override("background", mbg)
	var mfl := StyleBoxFlat.new()
	mfl.bg_color = fill_col
	mfl.set_corner_radius_all(5)
	main.add_theme_stylebox_override("fill", mfl)
	wrap.add_child(main)

	return {"wrap": wrap, "main": main, "trail": trail}


static func update_trailing_bar(bar: Dictionary, val: float, max_val: float, dt: float) -> void:
	var main: ProgressBar = bar["main"] as ProgressBar
	var trail: ProgressBar = bar["trail"] as ProgressBar
	main.max_value = max_val
	trail.max_value = max_val
	var clamped := clampf(val, 0.0, max_val)
	main.value = clamped
	if trail.value > clamped:
		trail.value = maxf(clamped, trail.value - max_val * 0.65 * dt)
	else:
		trail.value = clamped


static func style_button(b: Button, col: Color, primary: bool = false) -> void:
	b.add_theme_color_override("font_color", Color(0.99, 0.97, 0.92))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.72))
	b.add_theme_color_override("font_disabled_color", Color(0.62, 0.64, 0.72, 0.85))
	b.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.10, 0.95))
	b.add_theme_constant_override("outline_size", 4)

	var sb := StyleBoxTexture.new()
	sb.texture = TEX_BTN_PRIMARY if primary else TEX_BTN_SECONDARY
	sb.texture_margin_left = 64.0
	sb.texture_margin_right = 64.0
	sb.texture_margin_top = 18.0
	sb.texture_margin_bottom = 18.0
	sb.content_margin_left = 20.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	if not primary:
		sb.modulate_color = Color(
			clampf(0.76 + col.r * 0.55, 0.65, 1.32),
			clampf(0.76 + col.g * 0.55, 0.65, 1.32),
			clampf(0.78 + col.b * 0.52, 0.65, 1.32),
			1.0
		)
	b.add_theme_stylebox_override("normal", sb)

	var hb := sb.duplicate() as StyleBoxTexture
	hb.modulate_color = sb.modulate_color * Color(1.16, 1.16, 1.10, 1.0)
	b.add_theme_stylebox_override("hover", hb)

	var pb := sb.duplicate() as StyleBoxTexture
	pb.modulate_color = sb.modulate_color * Color(0.86, 0.86, 0.90, 1.0)
	b.add_theme_stylebox_override("pressed", pb)

	var db := sb.duplicate() as StyleBoxTexture
	db.modulate_color = Color(0.42, 0.44, 0.52, 0.72)
	b.add_theme_stylebox_override("disabled", db)
	attach_spring_press(b)


static func style_dock_tab(b: Button, active: bool, accent_col: Color) -> void:
	b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.76) if active else Color(0.84, 0.88, 0.96))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.85))
	b.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.08, 0.95))
	b.add_theme_constant_override("outline_size", 3)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent_col.r * 0.55, accent_col.g * 0.55, accent_col.b * 0.55, 0.96) if active else Color(0.10, 0.12, 0.20, 0.85)
	sb.border_color = Color(1.0, 0.88, 0.40, 1.0) if active else Color(0.32, 0.38, 0.54, 0.65)
	sb.border_width_left = 2; sb.border_width_right = 2
	sb.border_width_top = 4 if active else 2
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 10; sb.content_margin_right = 10; sb.content_margin_top = 6; sb.content_margin_bottom = 6
	b.add_theme_stylebox_override("normal", sb)
	var hb := sb.duplicate() as StyleBoxFlat
	hb.bg_color = sb.bg_color * Color(1.18, 1.18, 1.18, 1.0)
	b.add_theme_stylebox_override("hover", hb)
	b.add_theme_stylebox_override("pressed", hb)
	attach_spring_press(b)


static func make_framed_portrait(tex: Texture2D, sz: Vector2, dim_locked: bool = false, border_tint: Color = Color.WHITE) -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = sz
	wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wrap.clip_contents = true
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.08, 0.16, 0.94)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.offset_left = 5; bg.offset_top = 5; bg.offset_right = -5; bg.offset_bottom = -5
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(bg)

	var pic := TextureRect.new()
	pic.name = "PortraitImg"
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture = tex
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = 7; pic.offset_top = 7; pic.offset_right = -7; pic.offset_bottom = -7
	pic.pivot_offset = (sz - Vector2(14, 14)) * 0.5
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if dim_locked:
		pic.modulate = Color(0.14, 0.14, 0.18, 0.88)
	wrap.add_child(pic)

	var frame := TextureRect.new()
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.texture = TEX_PORTRAIT_FRAME
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.modulate = border_tint
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(frame)
	return wrap
