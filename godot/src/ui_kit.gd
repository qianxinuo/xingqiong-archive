extends RefCounted
## 视觉工具箱：字体、图标、圆角样式、按钮与小组件。全部界面由 GDScript 动态生成。

var serif: Font
var sans: Font
var medium: Font
var bold: Font
var _icon_cache: Dictionary = {}

func _init() -> void:
	serif = load("res://assets/fonts/XingqiongSerif-SemiBold.ttf")
	sans = load("res://assets/fonts/XingqiongSans-Regular.ttf")
	medium = load("res://assets/fonts/XingqiongSans-Medium.ttf")
	bold = load("res://assets/fonts/XingqiongSans-Bold.ttf")

func get_font(kind: String = "sans") -> Font:
	match kind:
		"serif": return serif
		"medium": return medium
		"bold": return bold
		_: return sans

func icon(icon_name: String) -> Texture2D:
	if not _icon_cache.has(icon_name):
		_icon_cache[icon_name] = load("res://assets/icons/%s.svg" % icon_name)
	return _icon_cache[icon_name]

func style(bg: Color, border: Color = Color(0, 0, 0, 0), border_width: int = 0, radius: int = 14, pad_h: float = 0.0, pad_v: float = 0.0, pad_top: float = -1.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(radius)
	var pt: float = pad_v if pad_top < 0.0 else pad_top
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pt
	s.content_margin_bottom = pad_v
	s.anti_aliasing = true
	s.anti_aliasing_size = 1.0
	return s

func shadow_style(bg: Color, border: Color, border_width: int, radius: int, pad_h: float, pad_v: float, shadow_alpha: float = 0.22, shadow_size: int = 14) -> StyleBoxFlat:
	var s := style(bg, border, border_width, radius, pad_h, pad_v)
	s.shadow_color = Color(0.0, 0.0, 0.0, shadow_alpha)
	s.shadow_size = shadow_size
	s.shadow_offset = Vector2(0, 5)
	return s

func label(text: String, size: int = 14, color: Color = Color(1, 1, 1, 1), kind: String = "sans", wrap: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", get_font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func raw_label(text: String, size: int = 14, color: Color = Color(1, 1, 1, 1), kind: String = "sans") -> Label:
	var l := label(text, size, color, kind, false)
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return l

func rich(bbcode_text: String, size: int = 14, color: Color = Color(1, 1, 1, 1), kind: String = "serif") -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.selection_enabled = false
	r.context_menu_enabled = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_override("normal_font", get_font(kind))
	r.add_theme_font_override("bold_font", bold)
	r.add_theme_font_override("italics_font", get_font(kind))
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_font_size_override("italics_font_size", size)
	r.add_theme_color_override("default_color", color)
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.custom_minimum_size = Vector2(24, 0)
	r.text = bbcode_text
	return r

func hbox(sep: int = 0) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	return b

func vbox(sep: int = 0) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	return b

func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.custom_minimum_size = Vector2(2, 2)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func divider(color: Color, thickness: float = 1.0) -> ColorRect:
	var d := ColorRect.new()
	d.color = color
	d.custom_minimum_size = Vector2(0, thickness)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return d

func wrap_margin(child: Control, left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", left)
	m.add_theme_constant_override("margin_top", top)
	m.add_theme_constant_override("margin_right", right)
	m.add_theme_constant_override("margin_bottom", bottom)
	m.add_child(child)
	return m

func icon_rect(icon_name: String, icon_size: int = 18, color: Color = Color(1, 1, 1, 1)) -> TextureRect:
	var t := TextureRect.new()
	t.texture = icon(icon_name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(icon_size, icon_size)
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.modulate = color
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func pill(text: String, fg: Color, bg: Color, border: Color = Color(0, 0, 0, 0), font_size: int = 11, icon_name: String = "", kind: String = "medium") -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", style(bg, border, (1 if border.a > 0.0 else 0), 20, 11, 5))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := hbox(6)
	pc.add_child(h)
	if icon_name != "":
		h.add_child(icon_rect(icon_name, 13, fg))
	h.add_child(raw_label(text, font_size, fg, kind))
	return pc

func circle_badge(text: String, diameter: int, bg: Color, fg: Color, font_size: int = 13) -> PanelContainer:
	var pc := PanelContainer.new()
	var s := style(bg, Color(0, 0, 0, 0), 0, int(diameter / 2.0), 0, 0)
	pc.add_theme_stylebox_override("panel", s)
	pc.custom_minimum_size = Vector2(diameter, diameter)
	pc.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pc.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := raw_label(text, font_size, fg, "bold")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pc.add_child(l)
	return pc

func progress_bar(value: float, height: int = 6, bg: Color = Color(1, 1, 1, 0.1), fill: Color = Color(1, 0.8, 0.5, 1)) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = clampf(value * 100.0, 0.0, 100.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, height)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", style(bg, Color(0, 0, 0, 0), 0, int(height / 2.0), 0, 0))
	bar.add_theme_stylebox_override("fill", style(fill, Color(0, 0, 0, 0), 0, int(height / 2.0), 0, 0))
	return bar

func style_button(btn: Button, normal: StyleBoxFlat, hover: StyleBoxFlat, pressed: StyleBoxFlat, fg: Color, font_size: int = 13, kind: String = "medium", icon_name: String = "", icon_size: int = 17, align: int = HORIZONTAL_ALIGNMENT_CENTER, focus_style: StyleBoxFlat = null) -> Button:
	btn.text = btn.text
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", style(btn.get_meta("disabled_bg", normal.bg_color), normal.border_color, normal.border_width_left, int(normal.corner_radius_top_left), normal.content_margin_left, normal.content_margin_top))
	btn.add_theme_stylebox_override("focus", focus_style if focus_style != null else hover)
	var disabled_fg := Color(fg.r, fg.g, fg.b, 0.38)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_focus_color", fg)
	btn.add_theme_color_override("font_hover_pressed_color", fg)
	btn.add_theme_color_override("font_disabled_color", disabled_fg)
	btn.add_theme_color_override("icon_normal_color", fg)
	btn.add_theme_color_override("icon_hover_color", fg)
	btn.add_theme_color_override("icon_pressed_color", fg)
	btn.add_theme_color_override("icon_focus_color", fg)
	btn.add_theme_color_override("icon_hover_pressed_color", fg)
	btn.add_theme_color_override("icon_disabled_color", disabled_fg)
	btn.add_theme_font_override("font", get_font(kind))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_constant_override("icon_max_width", icon_size)
	btn.add_theme_constant_override("h_separation", 9)
	if icon_name != "":
		btn.icon = icon(icon_name)
	btn.alignment = align
	btn.icon_alignment = align
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn

func ghost_button(text: String = "", icon_name: String = "", p: Dictionary = {}, font_size: int = 13, kind: String = "medium", fg: Color = Color.TRANSPARENT, circle: bool = false, size_px: int = 38, tooltip: String = "") -> Button:
	var col: Color = fg if fg.a > 0.0 else p.soft
	var btn := Button.new()
	btn.text = text
	var pad_h := 0.0 if circle else 12.0
	var pad_v := 0.0 if circle else 8.0
	var rad := int(size_px / 2.0) if circle else 10
	var normal := style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, rad, pad_h, pad_v)
	var hover := style(p.panel_hi, p.border, 1, rad, pad_h, pad_v)
	var pressed := style(p.panel_deep, p.border_hi, 1, rad, pad_h, pad_v)
	if circle:
		btn.custom_minimum_size = Vector2(size_px, size_px)
		style_button(btn, normal, hover, pressed, col, font_size, kind, icon_name, int(size_px * 0.46), HORIZONTAL_ALIGNMENT_CENTER)
	else:
		style_button(btn, normal, hover, pressed, col, font_size, kind, icon_name, 17, HORIZONTAL_ALIGNMENT_CENTER)
	if tooltip != "":
		btn.tooltip_text = tooltip
	return btn

func primary_button(text: String, icon_name: String = "", p: Dictionary = {}, icon_size: int = 17) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.add_theme_stylebox_override("normal", style(p.gold, p.gold, 0, 12, 20, 12))
	btn.add_theme_stylebox_override("hover", style(p.gold_hi, p.gold_hi, 0, 12, 20, 12))
	btn.add_theme_stylebox_override("pressed", style(p.gold_deep, p.gold_deep, 0, 12, 20, 12))
	btn.add_theme_stylebox_override("disabled", style(p.panel_deep, p.border, 1, 12, 20, 12))
	btn.add_theme_stylebox_override("focus", style(p.gold_hi, p.gold_hi, 2, 12, 20, 12))
	var fg: Color = p.on_gold
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		btn.add_theme_color_override(n, fg)
	btn.add_theme_font_override("font", medium)
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_constant_override("h_separation", 9)
	btn.add_theme_constant_override("icon_max_width", icon_size)
	if icon_name != "":
		btn.icon = icon(icon_name)
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn

func secondary_button(text: String, icon_name: String = "", p: Dictionary = {}) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.add_theme_stylebox_override("normal", style(p.panel_soft, p.border, 1, 12, 18, 12))
	btn.add_theme_stylebox_override("hover", style(p.panel_hi, p.border_hi, 1, 12, 18, 12))
	btn.add_theme_stylebox_override("pressed", style(p.panel_deep, p.border_hi, 1, 12, 18, 12))
	btn.add_theme_stylebox_override("disabled", style(p.panel_soft, p.border_soft, 1, 12, 18, 12))
	btn.add_theme_stylebox_override("focus", style(p.panel_hi, p.border_hi, 2, 12, 18, 12))
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		btn.add_theme_color_override(n, p.text)
	btn.add_theme_color_override("font_disabled_color", p.faint)
	btn.add_theme_font_override("font", medium)
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_constant_override("h_separation", 8)
	btn.add_theme_constant_override("icon_max_width", 16)
	if icon_name != "":
		btn.icon = icon(icon_name)
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn

func card_styles(p: Dictionary, normal_bg: Color = Color.TRANSPARENT, radius: int = 16, shadow: bool = false) -> Dictionary:
	var bg_n: Color = normal_bg if normal_bg.a > 0.0 else p.card
	var normal := (shadow_style(bg_n, p.border, 1, radius, 0, 0, 0.18, 16) if shadow else style(bg_n, p.border, 1, radius))
	var hover := style(p.panel_hi, p.border_hi, 1, radius)
	var pressed := style(p.panel_deep, p.border_hi, 1, radius)
	var focus := style(bg_n, p.gold_hi, 2, radius)
	return {"normal": normal, "hover": hover, "pressed": pressed, "focus": focus}

func toast_style(p: Dictionary, light: bool) -> StyleBoxFlat:
	return style(p.panel_hi, p.border_hi, 1, 20, 20, 10)
