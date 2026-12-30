extends VBoxContainer
## 星轨放映厅：内嵌 OGV 过场播放器、资料卡与片库切换。

signal clip_started(clip_id: String)
signal clip_changed(clip_id: String)
signal notice(text: String)

const UiCardScene = preload("res://src/ui_card.gd")
const RoundedPosterScene = preload("res://src/rounded_poster.gd")
const UiKitScene = preload("res://src/ui_kit.gd")
const SPEEDS := [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]

var ui: UiKitScene
var p: Dictionary
var _clips: Array = []
var current_id: String = ""
var _clip: Dictionary = {}

var _video: VideoStreamPlayer
var _poster: TextureRect
var _overlay: CenterContainer
var _overlay_label: Label
var _overlay_btn: Button
var _stage_panel: PanelContainer
var _left_col: VBoxContainer
var _info_panel: PanelContainer
var _info_box: VBoxContainer
var _playlist_grid: GridContainer
var _playlist_label: Label
var _play_btn: Button
var _slider: HSlider
var _time_cur: Label
var _time_total: Label
var _mute_btn: Button
var _replay_btn: Button
var _caption_btn: Button
var _speed_btn: Button
var _caption_layer: Control
var _caption_panel: PanelContainer
var _caption_label: Label
var _filter_flow: HFlowContainer

var _duration: float = 30.0
var _playing: bool = false
var _started: bool = false
var _finished: bool = false
var _pending_seek: float = 0.0
var _muted: bool = false
var _dragging: bool = false
var _updating_slider: bool = false
var _base_y: int = 450
var _compact: bool = false
var _captions: Array = []
var _captions_enabled: bool = true
var _current_cue: int = -1
var _speed_index: int = 2
var _filter_region: String = "all"
var _only_unwatched: bool = false
var _watched: Array = []
var _flow_mode: bool = false

func setup(ui_kit: RefCounted, palette: Dictionary, clips: Array, initial_id: String, auto_play: bool = false, seek_to: float = 0.0, preserve_started: bool = false, compact: bool = false, watched_ids: Array = [], captions_enabled: bool = true, speed_index: int = 2, filter_region: String = "all", only_unwatched: bool = false, flow_mode: bool = false) -> void:
	ui = ui_kit
	p = palette
	_clips = clips
	_compact = compact
	_watched = watched_ids.duplicate()
	_captions_enabled = captions_enabled
	_speed_index = clampi(speed_index, 0, SPEEDS.size() - 1)
	_filter_region = filter_region
	_only_unwatched = only_unwatched
	_flow_mode = flow_mode
	add_theme_constant_override("separation", 22)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _filter_region != "all" and _filter_region != "" and not _regions().has(_filter_region):
		_filter_region = "all"
	_build_stage()
	_build_playlist_header()
	_build_filter_bar()
	_playlist_grid = GridContainer.new()
	_playlist_grid.columns = 2 if _compact else 5
	_playlist_grid.add_theme_constant_override("h_separation", 14)
	_playlist_grid.add_theme_constant_override("v_separation", 14)
	_playlist_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_playlist_grid)
	var start_id := initial_id
	if not _has_clip(start_id):
		start_id = _clips[0].id if _clips.size() > 0 else ""
	_load_clip(start_id, seek_to, auto_play, preserve_started)

func _has_clip(id: String) -> bool:
	for c in _clips:
		if c.id == id:
			return true
	return false

func _find_clip(id: String) -> Dictionary:
	for c in _clips:
		if c.id == id:
			return c
	return {}

func _build_stage() -> void:
	var row: BoxContainer = ui.vbox(16) if _compact else ui.hbox(20)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(row)

	_left_col = ui.vbox(10)
	_left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_left_col)

	_stage_panel = PanelContainer.new()
	_stage_panel.custom_minimum_size = Vector2(0, _base_y)
	_stage_panel.clip_contents = true
	_stage_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_panel.add_theme_stylebox_override("panel", ui.style(Color("#03070e"), p.border, 1, 20, 0, 0))
	_stage_panel.add_theme_constant_override("margin_left", 0)
	_stage_panel.resized.connect(_fit_stage)
	_left_col.add_child(_stage_panel)

	_poster = TextureRect.new()
	_poster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_poster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_poster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_poster.visible = true
	_stage_panel.add_child(_poster)

	_video = VideoStreamPlayer.new()
	_video.expand = true
	_video.loop = false
	_video.autoplay = false
	_video.volume_db = 0.0
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_video.finished.connect(_on_finished)
	_stage_panel.add_child(_video)
	_build_caption_layer()

	_overlay = CenterContainer.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage_panel.add_child(_overlay)
	var ov := ui.vbox(16)
	ov.alignment = BoxContainer.ALIGNMENT_CENTER
	_overlay.add_child(ov)
	_overlay_btn = Button.new()
	_overlay_btn.custom_minimum_size = Vector2(82, 82)
	_overlay_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ui.style_button(_overlay_btn, ui.style(p.gold, p.gold_hi, 2, 41, 0, 0), ui.style(p.gold_hi, p.gold_hi, 2, 41, 0, 0), ui.style(p.gold_deep, p.gold_deep, 2, 41, 0, 0), p.on_gold, 28, "bold", "play", 34, HORIZONTAL_ALIGNMENT_CENTER)
	_overlay_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_btn.tooltip_text = "播放 / 继续放映"
	_overlay_btn.pressed.connect(_on_overlay_pressed)
	ov.add_child(_overlay_btn)
	_overlay_label = ui.raw_label("播放影像", 14, p.on_dark, "medium")
	_overlay_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_overlay_label.add_theme_constant_override("shadow_offset_x", 0)
	_overlay_label.add_theme_constant_override("shadow_offset_y", 2)
	ov.add_child(_overlay_label)

	if _compact:
		var controls_wrap := ui.vbox(8)
		controls_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_left_col.add_child(controls_wrap)
		var primary_row := ui.hbox(10)
		primary_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		controls_wrap.add_child(primary_row)
		_add_transport_controls(primary_row)
		var tools_row := ui.hbox(8)
		tools_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		controls_wrap.add_child(tools_row)
		_add_playback_tools(tools_row)
	else:
		var controls := ui.hbox(10)
		controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_left_col.add_child(controls)
		_add_transport_controls(controls)
		_add_playback_tools(controls)

	_info_panel = PanelContainer.new()
	_info_panel.custom_minimum_size = Vector2(0 if _compact else 314, 0)
	_info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL if _compact else Control.SIZE_FILL
	_info_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info_panel.add_theme_stylebox_override("panel", ui.shadow_style(p.card, p.border, 1, 18, 24, 22, 0.18, 14))
	row.add_child(_info_panel)
	_info_box = ui.vbox(12)
	_info_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info_panel.add_child(_info_box)

func _add_transport_controls(controls: HBoxContainer) -> void:
	_play_btn = ui.ghost_button("", "play", p, 12, "medium", p.gold, true, 40, "播放 / 暂停")
	_play_btn.pressed.connect(_on_play_button_pressed)
	controls.add_child(_play_btn)
	_time_cur = ui.raw_label("00:00", 12, p.soft, "medium")
	controls.add_child(_time_cur)
	_slider = HSlider.new()
	_slider.min_value = 0.0
	_slider.max_value = 1000.0
	_slider.step = 1.0
	_slider.value = 0.0
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.custom_minimum_size = Vector2(56 if _compact else 120, 24)
	_slider.add_theme_stylebox_override("slider", ui.style(p.panel_deep, Color(0, 0, 0, 0), 0, 3, 0, 2))
	_slider.add_theme_stylebox_override("grabber_area", ui.style(p.gold, Color(0, 0, 0, 0), 0, 3, 0, 2))
	_slider.add_theme_stylebox_override("grabber_area_highlight", ui.style(p.gold_hi, Color(0, 0, 0, 0), 0, 3, 0, 2))
	_slider.add_theme_icon_override("grabber", load("res://assets/icons/grabber.svg"))
	_slider.add_theme_icon_override("grabber_highlight", load("res://assets/icons/grabber.svg"))
	_slider.add_theme_icon_override("grabber_disabled", load("res://assets/icons/grabber.svg"))
	_slider.drag_started.connect(_on_slider_drag_started)
	_slider.drag_ended.connect(_on_slider_drag_ended)
	_slider.value_changed.connect(_on_slider_value_changed)
	controls.add_child(_slider)
	_time_total = ui.raw_label("00:00", 12, p.muted, "medium")
	controls.add_child(_time_total)

func _add_playback_tools(controls: HBoxContainer) -> void:
	_caption_btn = ui.ghost_button("", "captions", p, 12, "medium", p.muted, true, 36, "字幕：开 / 关 (X)")
	_caption_btn.pressed.connect(_on_caption_pressed)
	controls.add_child(_caption_btn)
	_speed_btn = ui.ghost_button("1×", "", p, 11, "bold", p.gold, true, 36, "播放倍速 (Y)")
	_speed_btn.pressed.connect(_on_speed_pressed)
	controls.add_child(_speed_btn)
	_replay_btn = ui.ghost_button("", "replay", p, 12, "medium", p.muted, true, 36, "从头重播")
	_replay_btn.pressed.connect(_on_replay_pressed)
	controls.add_child(_replay_btn)
	_mute_btn = ui.ghost_button("", "volume", p, 12, "medium", p.muted, true, 36, "静音 / 恢复声音")
	_mute_btn.pressed.connect(_on_mute_pressed)
	controls.add_child(_mute_btn)

func _build_caption_layer() -> void:
	_caption_layer = Control.new()
	_caption_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_layer.visible = false
	_stage_panel.add_child(_caption_layer)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 16 if _compact else 44)
	margin.add_theme_constant_override("margin_right", 16 if _compact else 44)
	margin.add_theme_constant_override("margin_bottom", 20 if _compact else 26)
	_caption_layer.add_child(margin)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_END
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(box)
	_caption_panel = PanelContainer.new()
	_caption_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_caption_panel.add_theme_stylebox_override("panel", ui.style(Color(0.012, 0.018, 0.03, 0.84), Color(1, 1, 1, 0.10), 1, 10, 16, 7))
	box.add_child(_caption_panel)
	_caption_label = ui.label("", 17 if _compact else 21, Color("#fff8eb"), "medium")
	_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_label.add_theme_constant_override("line_spacing", 4)
	_caption_panel.add_child(_caption_label)

func _regions() -> Array:
	var out: Array = ["全部"]
	for c in _clips:
		var region := String(c.get("region", "其他"))
		if region != "" and not out.has(region):
			out.append(region)
	return out

func _build_filter_bar() -> void:
	_filter_flow = HFlowContainer.new()
	_filter_flow.add_theme_constant_override("h_separation", 8)
	_filter_flow.add_theme_constant_override("v_separation", 8)
	add_child(_filter_flow)
	if _compact:
		add_child(ui.label("手柄：A 播放 / X 字幕 / Y 倍速 / LB·RB 换片 / B 返回", 10, p.muted, "sans"))
	_rebuild_filter_bar()

func _rebuild_filter_bar() -> void:
	if _filter_flow == null:
		return
	_clear_children(_filter_flow)
	for region_name in _regions():
		var key := "all" if region_name == "全部" else String(region_name)
		var chip := _make_filter_chip(String(region_name), _filter_region == key, p.gold, p.on_gold)
		chip.pressed.connect(_on_region_filter_pressed.bind(key))
		_filter_flow.add_child(chip)
	var watch_chip := _make_filter_chip("只看未看", _only_unwatched, p.teal, p.on_gold)
	watch_chip.tooltip_text = "只显示尚未观看的过场影像"
	watch_chip.pressed.connect(_on_unwatched_filter_pressed)
	_filter_flow.add_child(watch_chip)

func _make_filter_chip(text: String, active: bool, active_bg: Color, active_fg: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var nb: StyleBoxFlat
	var hb: StyleBoxFlat
	var pb: StyleBoxFlat
	var fg: Color
	if active:
		nb = ui.style(active_bg, active_bg, 1, 18, 14, 6)
		hb = ui.style(active_bg.lightened(0.14), active_bg, 1, 18, 14, 6)
		pb = ui.style(active_bg.darkened(0.14), active_bg, 1, 18, 14, 6)
		fg = active_fg
	else:
		nb = ui.style(p.panel_deep, p.border_soft, 1, 18, 14, 6)
		hb = ui.style(p.panel_hi, p.border, 1, 18, 14, 6)
		pb = ui.style(p.panel_hi, p.border_hi, 1, 18, 14, 6)
		fg = p.soft
	ui.style_button(btn, nb, hb, pb, fg, 11, "medium")
	return btn

func _on_region_filter_pressed(region_key: String) -> void:
	if _filter_region == region_key:
		return
	_filter_region = region_key
	_rebuild_filter_bar()
	_rebuild_playlist()

func _on_unwatched_filter_pressed() -> void:
	_only_unwatched = not _only_unwatched
	_rebuild_filter_bar()
	_rebuild_playlist()

func _filtered_clips() -> Array:
	var out: Array = []
	for c in _clips:
		if _filter_region != "all" and String(c.get("region", "其他")) != _filter_region:
			continue
		if _only_unwatched and c.id in _watched:
			continue
		out.append(c)
	return out

func _build_playlist_header() -> void:
	var h := ui.hbox(12)
	add_child(h)
	var t := ui.raw_label("本机过场片库", 23, p.text, "serif")
	h.add_child(t)
	_playlist_label = ui.raw_label("", 11, p.muted, "sans")
	_playlist_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_playlist_label)
	if not _compact:
		var hint := ui.raw_label("点击卡片切换放映 · 手柄 A 播放 / X 字幕 / Y 倍速 / LB·RB 换片", 11, p.muted, "sans")
		h.add_child(hint)

func _fit_stage() -> void:
	if _stage_panel == null:
		return
	var w: float = _stage_panel.size.x
	if w > 64.0:
		var h := int(round(w * 9.0 / 16.0))
		if absi(int(_stage_panel.custom_minimum_size.y) - h) > 1:
			_stage_panel.custom_minimum_size.y = h

func _load_clip(id: String, start_pos: float = 0.0, autoplay: bool = false, preserve_started: bool = false) -> void:
	var clip := _find_clip(id)
	if clip.is_empty():
		return
	var same_clip: bool = id == current_id
	_video.stop()
	current_id = id
	_clip = clip
	_duration = maxf(1.0, float(clip.get("duration", 30.0)))
	_playing = false
	_finished = false
	_started = preserve_started
	_captions = clip.get("captions", [])
	_current_cue = -1

	_poster.texture = load(clip.poster)
	_poster.visible = true
	_overlay.visible = true
	_pending_seek = clampf(start_pos, 0.0, _duration - 0.2)
	_overlay_label.text = "继续放映" if _pending_seek > 0.2 else "播放影像"
	_overlay_btn.icon = ui.icon("play")

	_video.stream = load(clip.clip)
	_video.volume_db = -80.0 if _muted else 0.0
	_video.speed_scale = _get_speed()
	_slider.value = 0.0
	_time_cur.text = _fmt(_pending_seek)
	_time_total.text = _fmt(_duration)
	_play_btn.icon = ui.icon("play")
	_refresh_controls_state()
	_refresh_caption(_pending_seek)
	_update_info()
	_rebuild_playlist()
	if autoplay:
		_play_from(_pending_seek)

func _update_info() -> void:
	_clear_children(_info_box)
	if _clip.is_empty():
		return
	_info_box.add_child(ui.pill("正在放映 · " + String(_clip.get("label", "映像")), p.gold, Color(p.gold.r, p.gold.g, p.gold.b, 0.12), p.border_hi, 10, "cinema"))
	var title := ui.label(String(_clip.get("title", "")), 26, p.text, "serif")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_box.add_child(title)
	var sub := ui.label(String(_clip.get("subtitle", "")), 12, p.muted, "sans")
	_info_box.add_child(sub)
	_info_box.add_child(ui.divider(p.border_soft))
	var desc := ui.label(String(_clip.get("description", "")), 14, p.soft, "sans")
	desc.add_theme_constant_override("line_spacing", 5)
	_info_box.add_child(desc)
	_info_box.add_child(ui.spacer())
	var quote := ui.label("「" + String(_clip.get("quote", "")) + "」", 17, p.gold, "serif")
	_info_box.add_child(quote)
	_info_box.add_child(ui.divider(p.border_soft))
	var meta_row := ui.hbox(8)
	_info_box.add_child(meta_row)
	meta_row.add_child(ui.pill(String(_clip.get("chapter", "")), p.soft, p.panel_deep, p.border_soft, 10))
	meta_row.add_child(ui.pill(String(_clip.get("duration_text", "")), p.soft, p.panel_deep, p.border_soft, 10))
	var meta2 := ui.hbox(8)
	_info_box.add_child(meta2)
	meta2.add_child(ui.pill(String(_clip.get("audio", "原声")), p.soft, p.panel_deep, p.border_soft, 10))
	meta2.add_child(ui.pill(String(_clip.get("resolution", "")), p.soft, p.panel_deep, p.border_soft, 10))
	var caption_meta: HFlowContainer = HFlowContainer.new()
	caption_meta.add_theme_constant_override("h_separation", 8)
	caption_meta.add_theme_constant_override("v_separation", 6)
	_info_box.add_child(caption_meta)
	if _captions.size() > 0:
		caption_meta.add_child(ui.pill("官方字幕 · %d 条" % _captions.size(), p.teal, Color(p.teal.r, p.teal.g, p.teal.b, 0.10), p.border_soft, 10))
	else:
		caption_meta.add_child(ui.pill("暂无官方字幕", p.faint, p.panel_deep, p.border_soft, 10))
	if current_id in _watched:
		caption_meta.add_child(ui.pill("已观看", p.gold, Color(p.gold.r, p.gold.g, p.gold.b, 0.10), p.border_hi, 10))
	var note := ui.label("影像源文件：" + String(_clip.get("source", "")), 10, p.faint, "sans")
	_info_box.add_child(note)
	var rights := ui.label("本机离线资源 · 仅限本地离线赏析，影像版权归原权利方所有。", 10, p.faint, "sans")
	_info_box.add_child(rights)

func _rebuild_playlist() -> void:
	_clear_children(_playlist_grid)
	var visible_clips: Array = _filtered_clips()
	_playlist_label.text = "%d / %d 段 · 点击切换放映" % [visible_clips.size(), _clips.size()]
	_playlist_grid.columns = 2 if _compact else 5
	if visible_clips.is_empty():
		var empty := ui.label("没有符合条件的过场影像。切换地区，或关闭「只看未看」再试试。", 13, p.muted, "sans")
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.custom_minimum_size = Vector2(0, 72)
		_playlist_grid.add_child(empty)
		return
	for c in visible_clips:
		var selected: bool = c.id == current_id
		var seen: bool = c.id in _watched
		var card := UiCardScene.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(140 if _compact else 180, 0)
		var st := ui.card_styles(p, p.panel_hi if selected else p.card, 14, false)
		if selected:
			st.normal = ui.style(p.panel_hi, p.gold, 2, 14)
			st.hover = ui.style(p.panel_hi, p.gold_hi, 2, 14)
			st.focus = ui.style(p.panel_hi, p.gold_hi, 2, 14)
		card.configure(st)
		card.pressed.connect(_on_clip_card_pressed.bind(String(c.id)))
		_playlist_grid.add_child(card)
		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 10)
		margin.add_theme_constant_override("margin_right", 10)
		margin.add_theme_constant_override("margin_top", 10)
		margin.add_theme_constant_override("margin_bottom", 10)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(margin)
		var v := ui.vbox(7)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_child(v)
		var poster := RoundedPosterScene.new()
		poster.corner_radius = 10.0
		poster.custom_minimum_size = Vector2(118 if _compact else 150, 88 if _compact else 96)
		poster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		poster.texture = load(c.poster)
		poster.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(poster)
		var title_l := ui.raw_label(String(c.title), 13, p.gold if selected else p.text, "medium")
		title_l.clip_text = true
		title_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(title_l)
		var state_text := "● 正在放映" if selected else ("已看 · " if seen else "") + String(c.get("label", "")) + " · " + String(c.get("duration_text", ""))
		var meta := ui.raw_label(state_text, 10, p.gold if selected else (p.soft if seen else p.muted), "sans")
		meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(meta)

func _clear_children(node: Node) -> void:
	for ch in node.get_children():
		node.remove_child(ch)
		ch.queue_free()

func _play_from(pos: float) -> void:
	if _video.stream == null:
		return
	_video.speed_scale = _get_speed()
	_video.play()
	_video.paused = false
	_video.set_stream_position(maxf(0.0, pos))
	_playing = true
	_finished = false
	_poster.visible = false
	_overlay.visible = false
	_pending_seek = 0.0
	_play_btn.icon = ui.icon("pause")
	_refresh_controls_state()
	_refresh_caption(pos)
	if not _started:
		_started = true
		if not current_id in _watched:
			_watched.append(current_id)
		_update_info()
		_rebuild_playlist()
		clip_started.emit(current_id)

func _on_overlay_pressed() -> void:
	if _finished:
		_play_from(0.0)
	else:
		_play_from(_pending_seek)

func _on_play_button_pressed() -> void:
	if _playing:
		_video.paused = true
		_playing = false
		var pos: float = _video.get_stream_position()
		if pos > 0.0 and pos < _duration:
			_pending_seek = pos
		_overlay.visible = true
		_overlay_label.text = "继续放映"
		_overlay_btn.icon = ui.icon("play")
		_play_btn.icon = ui.icon("play")
		_refresh_caption(_pending_seek)
	elif _finished:
		_play_from(0.0)
	else:
		_play_from(_pending_seek)

func _on_replay_pressed() -> void:
	_play_from(0.0)

func _on_mute_pressed() -> void:
	_muted = not _muted
	_video.volume_db = -80.0 if _muted else 0.0
	_mute_btn.icon = ui.icon("mute" if _muted else "volume")

func _on_finished() -> void:
	_playing = false
	_finished = true
	_pending_seek = 0.0
	_overlay.visible = true
	_overlay_btn.icon = ui.icon("replay")
	_overlay_label.text = "重新放映"
	_play_btn.icon = ui.icon("play")
	_slider.value = 1000.0
	_time_cur.text = _fmt(_duration)
	_caption_layer.visible = false
	_caption_label.text = ""
	_current_cue = -1
	if _flow_mode:
		_advance_flow()

## 全流程连播：当前段结束后顺序进入下一段；终点不回头，交还重播控制。
func _advance_flow() -> bool:
	var visible_clips: Array = _filtered_clips()
	if visible_clips.size() <= 1:
		notice.emit("全流程连播已抵达终点")
		return false
	var idx: int = -1
	for i in visible_clips.size():
		if String(visible_clips[i].id) == current_id:
			idx = i
			break
	if idx < 0:
		idx = 0
	if idx + 1 >= visible_clips.size():
		notice.emit("全流程连播已完成 · 共 %d 段" % visible_clips.size())
		return false
	var target: Dictionary = visible_clips[idx + 1]
	_on_clip_card_pressed(String(target.id))
	return true

## 全流程单步切换（不循环）：供体验馆工具栏与流程控制使用。
func step_flow(delta: int) -> bool:
	var visible_clips: Array = _filtered_clips()
	if visible_clips.is_empty():
		return false
	var idx: int = -1
	for i in visible_clips.size():
		if String(visible_clips[i].id) == current_id:
			idx = i
			break
	if idx < 0:
		idx = 0
	var target_idx: int = idx + delta
	if target_idx < 0:
		notice.emit("已是全流程的第一段")
		return false
	if target_idx >= visible_clips.size():
		notice.emit("已是全流程的最后一段")
		return false
	_on_clip_card_pressed(String(visible_clips[target_idx].id))
	return true

func _on_clip_card_pressed(id: String) -> void:
	if id == current_id and _playing:
		return
	clip_changed.emit(id)
	if id == current_id:
		if _finished:
			_play_from(0.0)
		else:
			_play_from(_pending_seek)
	else:
		# 重置播放状态后立即放映所选卡片
		_load_clip(id, 0.0, true)

func _on_slider_drag_started() -> void:
	_dragging = true

func _on_slider_drag_ended(value_changed: bool) -> void:
	_dragging = false
	if value_changed:
		_seek_to(_slider.value / 1000.0 * _duration)

func _on_slider_value_changed(value: float) -> void:
	if _updating_slider:
		return
	if _dragging:
		_time_cur.text = _fmt(value / 1000.0 * _duration)
		return
	_seek_to(value / 1000.0 * _duration)

func _seek_to(pos: float) -> void:
	pos = clampf(pos, 0.0, maxf(0.0, _duration - 0.05))
	_time_cur.text = _fmt(pos)
	if _finished and pos < _duration - 0.5:
		_finished = false
		_overlay_label.text = "继续放映"
		_overlay_btn.icon = ui.icon("play")
	if _playing:
		_video.set_stream_position(pos)
	else:
		_pending_seek = pos
	_refresh_caption(pos)

func _process(_delta: float) -> void:
	if not _playing or _video == null or _video.stream == null:
		return
	var pos: float = _video.get_stream_position()
	if is_nan(pos) or pos < 0.0:
		return
	pos = minf(pos, _duration)
	if not _dragging:
		_updating_slider = true
		_slider.value = pos / _duration * 1000.0
		_updating_slider = false
		_time_cur.text = _fmt(pos)
	_refresh_caption(pos)

func _fmt(seconds: float) -> String:
	var s: int = maxi(0, int(round(seconds)))
	return "%02d:%02d" % [int(s / 60.0), s % 60]

func _get_speed() -> float:
	return float(SPEEDS[_speed_index])

func _on_caption_pressed() -> void:
	if _captions.is_empty():
		notice.emit("该影像暂无官方字幕")
		return
	_captions_enabled = not _captions_enabled
	_refresh_controls_state()
	_refresh_caption(_current_time_for_caption())
	notice.emit("官方字幕已开启" if _captions_enabled else "官方字幕已关闭")

func _on_speed_pressed() -> void:
	_speed_index = (_speed_index + 1) % SPEEDS.size()
	_apply_speed()
	notice.emit("播放倍速 · %s" % _speed_text())

func _apply_speed() -> void:
	if _video != null and _video.stream != null:
		_video.speed_scale = _get_speed()
	_refresh_controls_state()

func _speed_text() -> String:
	var s: float = _get_speed()
	if absf(s - round(s)) < 0.01:
		return "%d×" % int(round(s))
	return ("%s" % s).trim_suffix("0") + "×"

func _refresh_controls_state() -> void:
	if _speed_btn != null:
		_speed_btn.text = _speed_text()
		_speed_btn.tooltip_text = "播放倍速 %s (Y)" % _speed_text()
	if _caption_btn != null:
		var has_captions: bool = not _captions.is_empty()
		_caption_btn.disabled = not has_captions
		var active: bool = has_captions and _captions_enabled
		var col: Color = p.teal if active else p.muted
		_caption_btn.add_theme_color_override("icon_normal_color", col if has_captions else p.faint)
		_caption_btn.add_theme_color_override("icon_hover_color", p.teal if has_captions else p.gold)
		_caption_btn.add_theme_color_override("icon_pressed_color", p.teal if has_captions else p.gold)
		_caption_btn.add_theme_color_override("icon_focus_color", p.teal if has_captions else p.gold)
		_caption_btn.add_theme_color_override("icon_disabled_color", p.faint)
		_caption_btn.add_theme_color_override("font_color", col if has_captions else p.faint)
		_caption_btn.add_theme_color_override("font_hover_color", p.teal if has_captions else p.gold)
		_caption_btn.tooltip_text = "官方字幕：开 / 关 (X)" if has_captions else "该影像暂无官方字幕"

func _current_time_for_caption() -> float:
	if _playing:
		var pos: float = _video.get_stream_position()
		if not is_nan(pos) and pos >= 0.0:
			return pos
	if _pending_seek > 0.0:
		return _pending_seek
	return _video.get_stream_position() if _started and _video != null else 0.0

func _refresh_caption(time_pos: float) -> void:
	if _caption_layer == null or _caption_label == null:
		return
	if not _captions_enabled or _captions.is_empty() or (not _playing and not _started):
		_caption_layer.visible = false
		_caption_label.text = ""
		_current_cue = -1
		return
	var cue_index: int = -1
	for i in _captions.size():
		var cue: Dictionary = _captions[i]
		if time_pos >= float(cue.get("start", 0.0)) and time_pos < float(cue.get("end", 0.0)):
			cue_index = i
			break
	_current_cue = cue_index
	if cue_index < 0:
		_caption_layer.visible = false
		_caption_label.text = ""
	else:
		_caption_label.text = String(_captions[cue_index].get("text", ""))
		_caption_layer.visible = true

func _step_clip(direction: int) -> bool:
	var visible_clips: Array = _filtered_clips()
	if visible_clips.is_empty():
		return false
	var idx: int = -1
	for i in visible_clips.size():
		if visible_clips[i].id == current_id:
			idx = i
			break
	var target_idx: int = 0
	if idx >= 0:
		target_idx = (idx + (1 if direction > 0 else -1) + visible_clips.size()) % visible_clips.size()
	elif direction < 0:
		target_idx = visible_clips.size() - 1
	var target_id: String = String(visible_clips[target_idx].id)
	if target_id == current_id:
		return false
	_on_clip_card_pressed(target_id)
	return true

func _set_region_filter(region_key: String) -> void:
	if region_key != "all" and not _regions().has(region_key):
		return
	if _filter_region == region_key:
		return
	_filter_region = region_key
	_rebuild_filter_bar()
	_rebuild_playlist()

func _toggle_unwatched_filter() -> void:
	_only_unwatched = not _only_unwatched
	_rebuild_filter_bar()
	_rebuild_playlist()

## 供外部（主题重建、截图测试）读取状态
func is_playing() -> bool:
	return _playing

func get_current_id() -> String:
	return current_id

func get_speed() -> float:
	return _get_speed()

func is_captions_enabled() -> bool:
	return _captions_enabled

func get_caption_text() -> String:
	return _caption_label.text if _caption_label != null else ""

func is_caption_visible() -> bool:
	return _caption_layer != null and _caption_layer.visible and _caption_label != null and _caption_label.text != ""

func get_visible_clip_ids() -> Array:
	var ids: Array = []
	for c in _filtered_clips():
		ids.append(String(c.id))
	return ids

func toggle_play() -> void:
	_on_play_button_pressed()

func toggle_captions() -> void:
	_on_caption_pressed()

func cycle_speed() -> float:
	_on_speed_pressed()
	return _get_speed()

func step_clip(direction: int) -> bool:
	return _step_clip(direction)

func set_region_filter_for_test(region_key: String) -> void:
	_set_region_filter(region_key)

func toggle_unwatched_for_test() -> void:
	_toggle_unwatched_filter()

func set_flow_mode(enabled: bool) -> void:
	_flow_mode = enabled

func is_flow_mode() -> bool:
	return _flow_mode

func get_current_position() -> float:
	if _video != null and _video.stream != null and _started:
		var pos: float = _video.get_stream_position()
		if pos > 0.0:
			return pos
	return _pending_seek

func capture_state() -> Dictionary:
	return {"clip_id": current_id, "position": get_current_position(), "playing": _playing, "started": _started, "captions_enabled": _captions_enabled, "speed_index": _speed_index, "filter_region": _filter_region, "only_unwatched": _only_unwatched, "flow_mode": _flow_mode}
