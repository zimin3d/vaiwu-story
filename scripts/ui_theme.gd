class_name UiTheme
extends RefCounted

## Unified fantasy JRPG UI styling helpers (9-slice StyleBoxTexture + framed portraits).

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
	# Tint subtly toward requested semantic hue while preserving golden filigree!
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


static func make_framed_portrait(tex: Texture2D, sz: Vector2, dim_locked: bool = false) -> Control:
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
	pic.texture = tex
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = 7; pic.offset_top = 7; pic.offset_right = -7; pic.offset_bottom = -7
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.pivot_offset = (sz - Vector2(14, 14)) * 0.5
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if dim_locked:
		pic.modulate = Color(0.14, 0.14, 0.18, 0.88)
	wrap.add_child(pic)

	var frame := TextureRect.new()
	frame.texture = TEX_PORTRAIT_FRAME
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(frame)
	return wrap
