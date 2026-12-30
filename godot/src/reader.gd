extends VBoxContainer
## 沉浸阅读器：任务目标、逐段对白、复制、收藏、进度、字号/称谓与篇章切换。

signal back_requested
signal navigate_task(task_id: String)
signal toast_requested(text: String)
signal pref_changed(kind: String)
signal task_completed(task_id: String)

const UiCardScene = preload("res://src/ui_card.gd")
const UiKitScene = preload("res://src/ui_kit.gd")
const DBScene = preload("res://src/story_db.gd")
const StoreScene = preload("res://src/save_store.gd")
const CHUNK_SIZE := 220
const BADGE_COLORS := [Color("#e7bd74"), Color("#62b8cf"), Color("#a68df0"), Color("#d986a6"), Color("#7fc292"), Color("#d19a67")]

var ui: UiKitScene
var p: Dictionary
var db: DBScene
var store: StoreScene
var task: Dictionary
var opts: Dictionary = {}

var _scroll: ScrollContainer
var _margin: MarginContainer
var _content: VBoxContainer
var _title_label: Label
var _toolbar_labels: Array = []
var _back_btn: Button
var _dialogue_margin: MarginContainer
var _dialogue_box: VBoxContainer
var _tail: VBoxContainer
var _objectives_body: VBoxContainer
var _objectives_toggle_label: Label
var _fav_btn: Button
var _line_rows: Array = []
var _shown_lines: int = 0
var _objectives_open: bool = false
var _last_save_ms: int = 0
var _start_line: int = 0
var _auto_completed: bool = false
var _cat_name: String = ""
var _group_name: String = ""

const CAT_COLORS := {
	"trailblaze": Color("#e7bd74"), "continuation": Color("#e6a16e"),
	"companion": Color("#d58aa6"), "adventure": Color("#67bfb2"),
	"daily": Color("#74add9"), "event": Color("#c1b675"),
	"rogue": Color("#b59cf2"), "divergent": Color("#e9846e")
}

func setup(ui_kit: RefCounted, palette: Dictionary, database: RefCounted, save_store: RefCounted, task_dict: Dictionary, options: Dictionary = {}) -> void:
	ui = ui_kit
	p = palette
	db = database
	store = save_store
	task = task_dict
	opts = options
	_cat_name = db.category_name(String(task.cat))
	var grp: Dictionary = db.group_by_id(String(task.cat), String(task.group))
	_group_name = String(grp.get("name", task.get("worldName", "")))
	add_theme_constant_override("separation", 10)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_toolbar()
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.follow_focus = false
	_scroll.resized.connect(_on_view_resized)
	add_child(_scroll)
	_margin = MarginContainer.new()
	_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_margin.add_theme_constant_override("margin_top", 24)
	_margin.add_theme_constant_override("margin_bottom", 60)
	_margin.add_theme_constant_override("margin_left", 48)
	_margin.add_theme_constant_override("margin_right", 48)
	_scroll.add_child(_margin)
	_content = ui.vbox(16)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_margin.add_child(_content)
	_build_article()
	_scroll.get_v_scroll_bar().value_changed.connect(_on_scroll_moved)
	call_deferred("_after_layout")

func _build_toolbar() -> void:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", ui.shadow_style(p.card, p.border, 1, 14, 16, 10, 0.16, 10))
	add_child(bar)
	var row := ui.hbox(10)
	bar.add_child(row)
	_back_btn = ui.ghost_button("返回" + _cat_name, "back", p, 13, "medium", p.text)
	_back_btn.tooltip_text = "返回" + _cat_name
	_back_btn.pressed.connect(func(): back_requested.emit())
	row.add_child(_back_btn)
	row.add_child(ui.spacer())
	var lbl_title := ui.raw_label("称谓", 11, p.muted, "sans")
	_toolbar_labels.append(lbl_title)
	row.add_child(lbl_title)
	row.add_child(_build_identity_toggle())
	var lbl_font := ui.raw_label("字号", 11, p.muted, "sans")
	_toolbar_labels.append(lbl_font)
	row.add_child(lbl_font)
	var minus := ui.ghost_button("A-", "", p, 12, "medium", p.text)
	minus.tooltip_text = "减小正文字号"
	minus.pressed.connect(func(): _change_font(-0.1))
	row.add_child(minus)
	var pct := ui.raw_label("%d%%" % int(round(float(store.data.font_scale) * 100.0)), 12, p.soft, "medium")
	pct.custom_minimum_size.x = 42
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(pct)
	var plus := ui.ghost_button("A+", "", p, 12, "medium", p.text)
	plus.tooltip_text = "增大正文字号"
	plus.pressed.connect(func(): _change_font(0.1))
	row.add_child(plus)

func _build_identity_toggle() -> Control:
	var wrap := PanelContainer.new()
	wrap.add_theme_stylebox_override("panel", ui.style(p.panel_deep, p.border, 1, 10, 3, 3))
	var h := ui.hbox(3)
	wrap.add_child(h)
	for i in 2:
		var text: String = "她" if i == 0 else "他"
		var active: bool = (bool(store.data.heroine) and i == 0) or (not bool(store.data.heroine) and i == 1)
		var b := Button.new()
		b.text = text
		b.custom_minimum_size = Vector2(30, 25)
		b.focus_mode = Control.FOCUS_ALL
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if active:
			ui.style_button(b, ui.style(p.gold, p.gold, 0, 7, 0, 0), ui.style(p.gold_hi, p.gold_hi, 0, 7, 0, 0), ui.style(p.gold_deep, p.gold_deep, 0, 7, 0, 0), p.on_gold, 12, "medium", "", 14, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			ui.style_button(b, ui.style(Color(0, 0, 0, 0), p.border_hi, 1, 7, 0, 0), ui.style(p.panel_hi, p.border_hi, 1, 7, 0, 0), ui.style(p.panel_deep, p.border_hi, 1, 7, 0, 0), p.soft, 12, "medium", "", 14, HORIZONTAL_ALIGNMENT_CENTER)
		b.pressed.connect(_on_identity_chosen.bind(i == 0))
		h.add_child(b)
	return wrap

func _on_identity_chosen(heroine: bool) -> void:
	if bool(store.data.heroine) == heroine:
		return
	store.data.heroine = heroine
	store.save()
	pref_changed.emit("heroine")

func _change_font(delta: float) -> void:
	var next: float = clampf(snappedf(float(store.data.font_scale) + delta, 0.1), 0.8, 1.3)
	if absf(next - float(store.data.font_scale)) < 0.001:
		return
	store.data.font_scale = next
	store.save()
	pref_changed.emit("font")

func _build_article() -> void:
	var total: int = task.lines.size()
	var cat: String = String(task.cat)
	var cat_color: Color = _category_color(cat)
	var crumbs := "档案馆   /   %s   /   %s" % [_cat_name, String(task.worldName)]
	var crumb_l := ui.label(crumbs, 11, p.muted, "sans")
	_content.add_child(crumb_l)

	var tags := HFlowContainer.new()
	tags.add_theme_constant_override("h_separation", 8)
	tags.add_theme_constant_override("v_separation", 8)
	_content.add_child(tags)
	tags.add_child(ui.pill(_cat_name, cat_color, Color(cat_color.r, cat_color.g, cat_color.b, 0.12), Color(cat_color.r, cat_color.g, cat_color.b, 0.42), 11))
	var grp: Dictionary = db.group_by_id(cat, String(task.group))
	var subtitle := String(grp.get("subtitle", ""))
	var world_text := "✦ " + String(task.worldName)
	tags.add_child(ui.pill(world_text, p.soft, p.panel_deep, p.border, 11))
	if subtitle != "" and subtitle != String(task.worldName):
		tags.add_child(ui.pill(_group_name, p.muted, Color(0, 0, 0, 0), p.border, 11))

	var title_row := ui.hbox(14)
	title_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(title_row)
	_title_label = ui.label(String(task.title), 38, p.text, "serif")
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_constant_override("line_spacing", -2)
	title_row.add_child(_title_label)
	_fav_btn = ui.secondary_button("收藏", "favorites", p)
	_fav_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_fav_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_fav_btn.focus_mode = Control.FOCUS_ALL
	_fav_btn.pressed.connect(_on_favorite_pressed)
	title_row.add_child(_fav_btn)
	_update_fav_button()

	var pos: Dictionary = db.task_position(String(task.id))
	var mission_part := ""
	if task.missions.size() > 0:
		mission_part = "   ·   %d 个任务段落" % task.missions.size()
	var meta := "%d 段对白%s   ·   第 %d/%d 篇   ·   %s" % [total, mission_part, int(pos.get("index", 0)), int(pos.get("total", 0)), String(task.worldName)]
	_content.add_child(ui.label(meta, 11, p.muted, "medium"))

	_build_objectives()

	if total == 0:
		var empty_card := PanelContainer.new()
		empty_card.add_theme_stylebox_override("panel", ui.style(p.card, p.border, 1, 18, 26, 34))
		var empty_l := ui.label("本篇尚未收录对白，等待后续补遗。", 15, p.soft, "serif")
		empty_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_card.add_child(empty_l)
		_content.add_child(empty_card)
		_tail = ui.vbox(12)
		_content.add_child(_tail)
		_refresh_tail()
		return

	var dialogue_card := PanelContainer.new()
	dialogue_card.add_theme_stylebox_override("panel", ui.shadow_style(p.card, p.border, 1, 20, 0, 0, 0.16, 12))
	_content.add_child(dialogue_card)
	_dialogue_margin = MarginContainer.new()
	_dialogue_margin.add_theme_constant_override("margin_left", 28)
	_dialogue_margin.add_theme_constant_override("margin_right", 28)
	_dialogue_margin.add_theme_constant_override("margin_top", 18)
	_dialogue_margin.add_theme_constant_override("margin_bottom", 22)
	dialogue_card.add_child(_dialogue_margin)
	var dv := ui.vbox(4)
	_dialogue_margin.add_child(dv)
	var orn := CenterContainer.new()
	dv.add_child(orn)
	orn.add_child(ui.raw_label("——  ✦  ——", 11, Color(p.gold.r, p.gold.g, p.gold.b, 0.7), "serif"))

	_dialogue_box = ui.vbox(2)
	_dialogue_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dv.add_child(_dialogue_box)

	_tail = ui.vbox(12)
	_content.add_child(_tail)

	_start_line = clampi(int(opts.get("line", 0)), 0, total - 1)
	var initial_shown: int = maxi(CHUNK_SIZE, int(opts.get("shown_lines", 0)))
	initial_shown = maxi(initial_shown, _start_line + 48)
	if initial_shown >= total - 8:
		initial_shown = total
	_shown_lines = clampi(initial_shown, 1, total)
	_append_lines(0, _shown_lines)
	_refresh_tail()

func _build_objectives() -> void:
	var objectives: Array = task.get("objectives", [])
	if objectives.is_empty():
		return
	_objectives_open = bool(opts.get("objectives_open", false))
	var card := UiCardScene.new()
	card.configure(ui.card_styles(p, p.card, 14, false))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(card)
	var outer := ui.wrap_margin(ui.vbox(8), 18, 12, 18, 12)
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(outer)
	var head := ui.hbox(10)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(head)
	var head_title := ui.raw_label("任务目标", 13, p.text, "medium")
	head.add_child(head_title)
	var head_count := ui.raw_label("%d 项" % objectives.size(), 11, p.muted, "sans")
	head_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_count)
	_objectives_toggle_label = ui.raw_label("收起" if _objectives_open else "展开", 11, p.gold, "medium")
	head.add_child(_objectives_toggle_label)
	_objectives_body = ui.vbox(8)
	_objectives_body.visible = _objectives_open
	outer.add_child(_objectives_body)
	for i in objectives.size():
		var row := ui.hbox(10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_objectives_body.add_child(row)
		var idx := ui.raw_label("%02d" % (i + 1), 11, p.gold, "medium")
		idx.custom_minimum_size.x = 22
		row.add_child(idx)
		var txt := ui.label(String(objectives[i]), 13, p.soft, "sans")
		row.add_child(txt)
	_ignore_mouse_recursive(outer)
	card.pressed.connect(_on_objectives_toggled)

func _on_objectives_toggled() -> void:
	_objectives_open = not _objectives_open
	_objectives_body.visible = _objectives_open
	_objectives_toggle_label.text = "收起" if _objectives_open else "展开"

func _ignore_mouse_recursive(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_ignore_mouse_recursive(child)

func _append_lines(from_idx: int, to_idx: int) -> void:
	var base_size: int = 16 if p.light else 18
	var body_size: int = int(round(float(base_size) * float(store.data.font_scale)))
	var narr_size: int = maxi(13, body_size - 2)
	var speaker_size: int = clampi(int(round(12.0 * float(store.data.font_scale))), 11, 16)
	for i in range(from_idx, mini(to_idx, task.lines.size())):
		var line: Array = task.lines[i]
		var row := PanelContainer.new()
		var normal_style := ui.style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 10, 10, 12)
		var hover_style := ui.style(p.panel_soft, p.border_soft, 1, 10, 10, 12)
		row.add_theme_stylebox_override("panel", normal_style)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.mouse_entered.connect(_on_line_hover.bind(row, hover_style))
		row.mouse_exited.connect(_on_line_hover.bind(row, normal_style))
		_dialogue_box.add_child(row)
		_line_rows.append(row)
		var h := ui.hbox(12)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(h)
		var num := ui.raw_label("%02d" % (i + 1), 11, p.faint, "sans")
		num.custom_minimum_size.x = 26
		num.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(num)
		var content := ui.vbox(5)
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(content)
		var speaker: String = String(line[0])
		var raw: String = String(line[1])
		var plain: String = db.plain_text(raw, bool(store.data.heroine), true)
		if speaker == "旁白":
			var narr := ui.label(plain, narr_size, p.soft, "sans")
			narr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			narr.add_theme_constant_override("line_spacing", 5)
			content.add_child(narr)
		else:
			var badge_color := _speaker_color(speaker)
			var sp := ui.hbox(8)
			sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
			content.add_child(sp)
			sp.add_child(ui.circle_badge(speaker.substr(0, 1), 24, badge_color, p.on_gold, 11))
			var sp_name := ui.raw_label(speaker, speaker_size, badge_color, "medium")
			sp_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sp.add_child(sp_name)
			var body := ui.label(plain, body_size, p.text, "serif")
			body.mouse_filter = Control.MOUSE_FILTER_IGNORE
			body.add_theme_constant_override("line_spacing", 5)
			content.add_child(body)
		var copy_btn := ui.ghost_button("", "copy", p, 11, "medium", p.faint, true, 28, "复制这一段对白")
		copy_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		copy_btn.focus_mode = Control.FOCUS_NONE
		var copy_text: String = plain if speaker == "旁白" else speaker + "：" + plain
		copy_btn.pressed.connect(_on_copy_pressed.bind(copy_text))
		h.add_child(copy_btn)

func _on_line_hover(row: PanelContainer, style: StyleBox) -> void:
	if is_instance_valid(row):
		row.add_theme_stylebox_override("panel", style)

func _on_copy_pressed(copy_text: String) -> void:
	DisplayServer.clipboard_set(copy_text)
	toast_requested.emit("已复制这一段对白")

func _speaker_color(speaker: String) -> Color:
	if speaker == "开拓者" and bool(store.data.heroine):
		return Color("#e7bd74")
	var idx: int = absi(speaker.hash()) % BADGE_COLORS.size()
	return BADGE_COLORS[idx]

func _category_color(cat: String) -> Color:
	return CAT_COLORS.get(cat, p.gold)

func _update_fav_button() -> void:
	if _fav_btn == null:
		return
	var on: bool = store.is_favorite(String(task.id))
	_fav_btn.text = "已收藏" if on else "收藏"
	var col: Color = p.gold if on else p.text
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		_fav_btn.add_theme_color_override(n, col)

func _on_favorite_pressed() -> void:
	var on: bool = store.toggle_favorite(String(task.id))
	_update_fav_button()
	toast_requested.emit("已收入我的书架" if on else "已从书架移除")

func _refresh_tail() -> void:
	_clear_children(_tail)
	var total: int = task.lines.size()
	if total == 0:
		return
	if _shown_lines < total:
		var hint := ui.raw_label("已展开 %d / %d 段对白" % [_shown_lines, total], 11, p.muted, "sans")
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tail.add_child(hint)
		var more_wrap := CenterContainer.new()
		_tail.add_child(more_wrap)
		var more := ui.secondary_button("继续展开对白 · 还有 %d 段" % (total - _shown_lines), "book", p)
		more.pressed.connect(_load_more)
		more_wrap.add_child(more)
		return
	var is_read: bool = store.is_read(String(task.id))
	var status_wrap := CenterContainer.new()
	_tail.add_child(status_wrap)
	if is_read:
		status_wrap.add_child(ui.pill("已读 · 已记入星轨", p.teal, Color(p.teal.r, p.teal.g, p.teal.b, 0.12), p.border_hi, 12, "check"))
	else:
		var complete := ui.primary_button("读完本篇", "check", p)
		complete.pressed.connect(_on_complete_pressed)
		status_wrap.add_child(complete)
	if p.light:
		pass
	var nav_wrap := CenterContainer.new()
	_tail.add_child(nav_wrap)
	var nav := ui.hbox(10)
	nav_wrap.add_child(nav)
	var pos: Dictionary = db.task_position(String(task.id))
	var order: Array = db.task_order.get(String(task.cat), [])
	var idx: int = int(pos.get("index", 1)) - 1
	if idx > 0:
		var prev_id: String = String(order[idx - 1])
		var prev := ui.secondary_button("上一篇", "chevron_left", p)
		prev.tooltip_text = String(db.task_by_id[prev_id].title)
		prev.pressed.connect(func(): navigate_task.emit(prev_id))
		nav.add_child(prev)
	if idx + 1 < order.size():
		var next_id: String = String(order[idx + 1])
		var nxt := ui.secondary_button("下一篇", "chevron_right", p)
		nxt.tooltip_text = String(db.task_by_id[next_id].title)
		nxt.pressed.connect(func(): navigate_task.emit(next_id))
		nav.add_child(nxt)
	else:
		var back := ui.secondary_button("返回分类", "back", p)
		back.pressed.connect(func(): back_requested.emit())
		nav.add_child(back)

func _load_more() -> void:
	var total: int = task.lines.size()
	if _shown_lines >= total:
		return
	var next: int = mini(total, _shown_lines + CHUNK_SIZE)
	_append_lines(_shown_lines, next)
	_shown_lines = next
	_refresh_tail()
	_save_progress(true)

func _on_complete_pressed() -> void:
	_complete_task(true)

func _complete_task(with_toast: bool) -> void:
	if store.is_read(String(task.id)) or task.lines.size() == 0:
		_refresh_tail()
		return
	var total: int = task.lines.size()
	var res: Dictionary = store.mark_progress(String(task.id), total - 1, 1.0, total, true)
	_refresh_tail()
	if bool(res.get("newly", false)):
		task_completed.emit(String(task.id))
		if with_toast:
			var info: Dictionary = store.level_info()
			var msg := "已读完《%s》 · 星轨阅历 +%d · Lv.%d「%s」" % [String(task.title), int(res.get("gained", 0)), int(info.level), String(info.title)]
			if int(res.get("new_level", 1)) > int(res.get("old_level", 1)):
				msg += " · 升级！"
			toast_requested.emit(msg)

func _current_line_and_percent() -> Dictionary:
	var total: int = task.lines.size()
	if total <= 0:
		return {"line": 0, "percent": 0.0}
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	var maxv: float = maxf(1.0, bar.max_value - bar.page)
	if maxv <= 2.0:
		return {"line": 0, "percent": 0.0}
	var ratio: float = clampf(float(_scroll.scroll_vertical) / maxv, 0.0, 1.0)
	var line: int = clampi(int(ratio * float(maxi(1, _shown_lines - 1))), 0, total - 1)
	var percent: float = ratio
	if _shown_lines < total:
		percent = ratio * float(_shown_lines) / float(total)
	return {"line": line, "percent": clampf(percent, 0.0, 1.0)}

func _save_progress(persist: bool) -> void:
	if store.is_read(String(task.id)):
		return
	var state := _current_line_and_percent()
	store.mark_progress(String(task.id), int(state.line), float(state.percent), task.lines.size(), persist)

func _on_scroll_moved(value: float) -> void:
	if not is_inside_tree():
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_save_ms > 800:
		_last_save_ms = now
		_save_progress(true)
	# 读至卷末：当全部对白已经展开，滚到最底部时自动记录读完
	var total: int = task.lines.size()
	if total > 0 and _shown_lines >= total and not store.is_read(String(task.id)):
		var bar: VScrollBar = _scroll.get_v_scroll_bar()
		var maxv: float = maxf(0.0, bar.max_value - bar.page)
		if maxv > 40.0 and value >= maxv - 28.0:
			_complete_task(true)

func _after_layout() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_on_view_resized()
	var total: int = task.lines.size()
	if total > 0:
		var restore_scroll: float = float(opts.get("scroll", 0.0))
		if restore_scroll > 0.01:
			_scroll.scroll_vertical = int(restore_scroll)
		elif _start_line > 0 and _start_line < _line_rows.size():
			await get_tree().process_frame
			if not is_inside_tree():
				return
			var row: Control = _line_rows[_start_line]
			var target: int = int(_scroll.scroll_vertical + (row.global_position.y - _scroll.global_position.y) - 96.0)
			_scroll.scroll_vertical = maxi(0, target)
	if not store.is_read(String(task.id)) and total > 0:
		var from_search: bool = bool(opts.get("from_search", false))
		if from_search or not store.data.history.has(String(task.id)):
			_save_progress(true)

func _on_view_resized() -> void:
	var w: float = size.x
	if w <= 1.0:
		w = 1280.0
	var margin: int = int(clampf((w - 944.0) * 0.5, 18.0, 90.0))
	_margin.add_theme_constant_override("margin_left", margin)
	_margin.add_theme_constant_override("margin_right", margin)
	var narrow: bool = w < 760.0
	for lbl in _toolbar_labels:
		(lbl as Control).visible = not narrow
	if _back_btn != null:
		_back_btn.text = "返回" if narrow else "返回" + _cat_name
		_back_btn.tooltip_text = "返回" + _cat_name
	if _title_label != null:
		_title_label.add_theme_font_size_override("font_size", 29 if w < 720.0 else 38)
	if _dialogue_margin != null:
		var side: int = 14 if w < 640.0 else 28
		_dialogue_margin.add_theme_constant_override("margin_left", side)
		_dialogue_margin.add_theme_constant_override("margin_right", side)
		_dialogue_margin.add_theme_constant_override("margin_top", 14 if w < 640.0 else 18)

func _clear_children(node: Node) -> void:
	for ch in node.get_children():
		node.remove_child(ch)
		ch.queue_free()

func scroll_by(amount: int) -> void:
	if _scroll == null or not is_instance_valid(_scroll):
		return
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	_scroll.scroll_vertical = clampi(_scroll.scroll_vertical + amount, 0, int(bar.max_value))

func capture_state() -> Dictionary:
	return {
		"scroll": float(_scroll.scroll_vertical if _scroll != null else 0),
		"shown_lines": _shown_lines,
		"objectives_open": _objectives_open,
		"line": _start_line
	}

func _exit_tree() -> void:
	if store != null:
		store.save()
