extends VBoxContainer
## 全流程剧情舞台：逐句播讲章节文本，并在 cue 节点自动插入内嵌过场影像。

signal exit_requested
signal notice(text: String)
signal progress_changed(region: String, step: int, total: int)

const SPEEDS: Array = [0.75, 1.0, 1.25, 1.5, 2.0, 3.0]
const SPEAKER_CN := {"Trailblazer": "开拓者", "TrailblazerGirl": "开拓者", "TrailblazerBoy": "开拓者", "March7th": "三月七", "DanHeng": "丹恒", "Himeko": "姬子", "Welt": "瓦尔特", "PomPom": "帕姆", "Sunday": "星期日", "Robin": "知更鸟"}

var _ui: Object
var _p: Dictionary
var _db: Object
var _store: Object
var _region: String = ""
var _region_meta: Dictionary = {}
var _steps: Array = []
var _idx: int = 0
var _autoplay: bool = true
var _speed_idx: int = 1
var _running: bool = false
var _waiting_cg: bool = false
var _timer: float = 0.0
var _done: bool = false
var _video: VideoStreamPlayer
var _caption: Label
var _stage: PanelContainer
var _content: VBoxContainer
var _title_label: Label
var _progress_label: Label
var _progress_bar: ProgressBar
var _status_label: Label
var _auto_btn: Button
var _speed_btn: Button
var _chapter_btn: OptionButton
var _task_headers: Array = []
var _chapter_guard: bool = false
var _compact: bool = false

func setup(ui_kit: Object, palette: Dictionary, story_db: Object, store: Object, region_key: String, region_meta: Dictionary, cues_by_task: Dictionary, compact: bool = false, resume: bool = true) -> void:
	_ui = ui_kit
	_p = palette
	_compact = compact
	_db = story_db
	_store = store
	_region = region_key
	_region_meta = region_meta
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 14)
	_build_steps(cues_by_task)
	_build_chrome(compact)
	_idx = 0
	if resume and _store != null:
		var fp: Dictionary = _store.data.get("flow_progress", {})
		if fp.has(_region):
			var saved: int = clampi(int(fp.get(_region, 0)), 0, max(0, _steps.size() - 1))
			if saved > 0:
				_idx = _find_resume_step(saved)
	_show_step()

func _build_steps(cues_by_task: Dictionary) -> void:
	_steps = []
	var task_ids: Array = _region_meta.get("task_ids", [])
	for ti in task_ids.size():
		var task: Dictionary = _db.task_by_id.get(String(task_ids[ti]), {})
		if task.is_empty():
			continue
		var lines: Array = task.get("lines", [])
		if lines.is_empty():
			continue
		var cues: Array = cues_by_task.get(String(task.id), [])
		cues = cues.duplicate(true)
		cues.sort_custom(func(a, b): return int(a.get("after_line", 0)) < int(b.get("after_line", 0)))
		_steps.append({"kind": "header", "task": task, "task_index": ti})
		var ci: int = 0
		for li in lines.size():
			while ci < cues.size() and int(cues[ci].get("after_line", 0)) <= li:
				_steps.append({"kind": "cg", "task": task, "clip": String(cues[ci].get("clip", ""))})
				ci += 1
			var row: Array = lines[li]
			_steps.append({"kind": "line", "task": task, "line": li, "speaker": String(row[0]) if row.size() > 0 else "", "text": String(row[1]) if row.size() > 1 else ""})
		while ci < cues.size():
			_steps.append({"kind": "cg", "task": task, "clip": String(cues[ci].get("clip", ""))})
			ci += 1

func _find_resume_step(saved: int) -> int:
	var max_i: int = clampi(saved, 0, _steps.size() - 1)
	# 回到该步所在任务的标题处之前不跳任务，直接定位到最近的文本句，避免停在一个已完成且不可见的标题上
	for i in range(max_i, _steps.size()):
		if String(_steps[i].get("kind", "")) == "line":
			return i
		if String(_steps[i].get("kind", "")) == "header":
			return i
	return max_i

func _build_chrome(compact: bool) -> void:
	# 手机/窄屏下改用可换行的流式布局，避免工具按钮把整页撑出屏幕。
	var bar: Container = HFlowContainer.new() if compact else HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	if compact:
		bar.add_theme_constant_override("h_separation", 8)
		bar.add_theme_constant_override("v_separation", 6)
	add_child(bar)
	var back: Button = _ui.secondary_button("返回体验馆", "chevron_left", _p)
	back.name = "FlowPlayerBack"
	back.pressed.connect(func(): exit_requested.emit())
	bar.add_child(back)
	var restart: Button = _ui.secondary_button("从头播放", "play", _p)
	restart.name = "FlowRestartButton"
	restart.tooltip_text = "从这一幕的第一章第一句重新开始"
	restart.pressed.connect(_restart_region)
	bar.add_child(restart)
	_title_label = _ui.label(String(_region_meta.get("key", _region)), 18, _p.get("text", Color.WHITE), "serif")
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.visible = not compact
	bar.add_child(_title_label)
	_auto_btn = _ui.secondary_button("自动播放：开", "play", _p)
	_auto_btn.name = "FlowAutoToggle"
	_auto_btn.pressed.connect(_toggle_autoplay)
	bar.add_child(_auto_btn)
	_speed_btn = _ui.secondary_button("1×", "chevron_right", _p)
	_speed_btn.name = "FlowSpeedToggle"
	_speed_btn.tooltip_text = "切换文本自动播放速度"
	_speed_btn.pressed.connect(_cycle_speed)
	bar.add_child(_speed_btn)
	if not compact:
		_chapter_btn = OptionButton.new()
		_chapter_btn.name = "FlowChapterJump"
		_chapter_btn.custom_minimum_size.x = 230
		_chapter_btn.tooltip_text = "跳转到本章"
		for i in _steps.size():
			if String(_steps[i].get("kind", "")) == "header":
				var t: Dictionary = _steps[i].get("task", {})
				_chapter_btn.add_item(_short_title(String(t.get("title", "章节"))))
				_task_headers.append(i)
		_chapter_btn.item_selected.connect(_on_chapter_selected)
		bar.add_child(_chapter_btn)
	var progress_row := HBoxContainer.new()
	progress_row.add_theme_constant_override("separation", 10)
	add_child(progress_row)
	_progress_bar = _ui.progress_bar(0.0, 6, Color(1, 1, 1, 0.09), _p.get("gold", Color(0.9, 0.7, 0.4)))
	_progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	progress_row.add_child(_progress_bar)
	_progress_label = _ui.raw_label("0 / 0", 10, _p.get("muted", Color.GRAY), "medium")
	progress_row.add_child(_progress_label)
	_status_label = _ui.label("", 11, _p.get("muted", Color.GRAY), "sans")
	_status_label.name = "FlowStatusLabel"
	add_child(_status_label)

	_stage = PanelContainer.new()
	_stage.name = "FlowStage"
	_stage.custom_minimum_size = Vector2(0, 430)
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.add_theme_stylebox_override("panel", _ui.style(_p.get("panel_soft", Color("#121a2a")), _p.get("border_soft", Color(1, 1, 1, 0.1)), 1, 18, 26, 22))
	add_child(_stage)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 14)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.add_child(_content)
	_video = VideoStreamPlayer.new()
	_video.name = "FlowVideo"
	_video.custom_minimum_size = Vector2(0, 330)
	_video.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_video.expand = true
	_video.finished.connect(_on_video_finished)
	_video.visible = false
	_caption = _ui.label("", 14, _p.get("text", Color.WHITE), "sans")
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.visible = false
	_caption.add_theme_constant_override("line_spacing", 4)

func _short_title(t: String) -> String:
	return t if t.length() <= 16 else t.left(15) + "…"

func _toggle_autoplay() -> void:
	_autoplay = not _autoplay
	if _auto_btn != null:
		_auto_btn.text = "自动播放：开" if _autoplay else "自动播放：关"
	if _waiting_cg and _video != null:
		if _autoplay and not _video.is_playing():
			_video.play()
		elif not _autoplay and _video.is_playing():
			_video.paused = true

func _cycle_speed() -> void:
	_speed_idx = (_speed_idx + 1) % SPEEDS.size()
	if _speed_btn != null:
		_speed_btn.text = _fmt_speed(float(SPEEDS[_speed_idx]))
	notice.emit("文本播放速度 " + _fmt_speed(float(SPEEDS[_speed_idx])))

func _fmt_speed(v: float) -> String:
	return ("%.2f" % v).rstrip("0").rstrip(".") + "×"

func _on_chapter_selected(index: int) -> void:
	if _chapter_guard or index < 0 or index >= _task_headers.size():
		return
	_jump_to(int(_task_headers[index]))

func _jump_to(step: int) -> void:
	_stop_cg()
	_idx = clampi(step, 0, max(0, _steps.size() - 1))
	_done = false
	_show_step()

func _restart_region() -> void:
	_jump_to(0)

func _clear_stage() -> void:
	if _video != null and _video.get_parent() == _content:
		_content.remove_child(_video)
	if _caption != null and _caption.get_parent() == _content:
		_content.remove_child(_caption)
	for ch in _content.get_children():
		_content.remove_child(ch)
		ch.queue_free()
	_stop_cg()
	_content.add_child(_video)
	_content.add_child(_caption)
	_video.visible = false
	_caption.visible = false

func _stop_cg() -> void:
	_waiting_cg = false
	if _video != null:
		if _video.is_playing():
			_video.stop()
		_video.stream = null
		_video.visible = false
	if _caption != null:
		_caption.visible = false

func _show_step() -> void:
	if _steps.is_empty():
		_done = true
		_update_chrome()
		return
	_idx = clampi(_idx, 0, _steps.size() - 1)
	var st: Dictionary = _steps[_idx]
	_clear_stage()
	_done = false
	var kind: String = String(st.get("kind", ""))
	if kind == "cg":
		_show_cg(st)
	elif kind == "header":
		_show_header(st)
	else:
		_show_line(st)
	_update_chrome()
	progress_changed.emit(_region, _idx, _steps.size())
	if _store != null:
		if not _store.data.has("flow_progress") or not (_store.data["flow_progress"] is Dictionary):
			_store.data["flow_progress"] = {}
		_store.data["flow_progress"][_region] = _idx
		if not _store.data.has("flow_totals") or not (_store.data["flow_totals"] is Dictionary):
			_store.data["flow_totals"] = {}
		_store.data["flow_totals"][_region] = _steps.size()
		_store.save()

func _show_header(st: Dictionary) -> void:
	var task: Dictionary = st.get("task", {})
	var pad := Control.new()
	pad.custom_minimum_size.y = 34
	_content.add_child(pad)
	var eyebrow: Label = _ui.raw_label("CHAPTER %02d · 剧情章节" % (int(st.get("task_index", 0)) + 1), 11, _p.get("gold", Color(0.9, 0.7, 0.4)), "medium")
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(eyebrow)
	var title: Label = _ui.label(String(task.get("title", "章节")), 34, _p.get("text", Color.WHITE), "serif")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(title)
	var meta: Label = _ui.label("%d 段文本 · %s" % [int(task.get("count", task.get("lines", []).size())), String(task.get("worldName", ""))], 12, _p.get("muted", Color.GRAY), "sans")
	meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(meta)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(spacer)
	_timer = 0.9

func _speaker_display(raw: String) -> String:
	if raw == "" or raw == "旁白":
		return "旁白"
	var key: String = raw.replace(" ", "")
	if key == "" or key == "旁白":
		return "旁白"
	if SPEAKER_CN.has(key):
		return String(SPEAKER_CN[key])
	if key.length() > 18:
		return key.left(18)
	return key

func _show_line(st: Dictionary) -> void:
	var task: Dictionary = st.get("task", {})
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	_content.add_child(top)
	top.add_child(_ui.pill("第 %d 句 / 共 %d 句" % [int(st.get("line", 0)) + 1, int(task.get("count", task.get("lines", []).size()))], _p.get("gold", Color(0.9, 0.7, 0.4)), _p.get("panel_deep", Color("#0d1320")), _p.get("border_soft", Color(1, 1, 1, 0.1)), 10))
	var t_name: Label = _ui.raw_label(String(task.get("title", "")), 12, _p.get("muted", Color.GRAY), "sans")
	t_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_name.clip_text = true
	top.add_child(t_name)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 22
	_content.add_child(spacer)
	var speaker: String = _speaker_display(String(st.get("speaker", "")))
	var speaker_row := HBoxContainer.new()
	speaker_row.alignment = BoxContainer.ALIGNMENT_CENTER
	speaker_row.add_theme_constant_override("separation", 8)
	_content.add_child(speaker_row)
	var avatar := PanelContainer.new()
	avatar.custom_minimum_size = Vector2(34, 34)
	avatar.add_theme_stylebox_override("panel", _ui.style(_p.get("gold", Color(0.85, 0.65, 0.35)), Color.TRANSPARENT, 0, 17, 0, 0))
	var glyph: Label = _ui.raw_label(speaker.substr(0, 1), 14, _p.get("bg", Color("#0b1220")), "serif")
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.add_child(glyph)
	speaker_row.add_child(avatar)
	var sp: Label = _ui.raw_label(speaker, 15, _p.get("gold", Color(0.9, 0.75, 0.5)), "medium")
	speaker_row.add_child(sp)
	var text_value: String = String(st.get("text", ""))
	if _db != null and _db.has_method("plain_text"):
		text_value = String(_db.plain_text(text_value, true, true))
	var line_lbl: Label = _ui.label(text_value, 24, _p.get("text", Color.WHITE), "serif")
	line_lbl.name = "FlowLineText"
	line_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	line_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line_lbl.add_theme_constant_override("line_spacing", 10)
	line_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line_lbl.custom_minimum_size = Vector2(0, 90)
	_content.add_child(line_lbl)
	_content.add_child(Control.new())
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("h_separation", 8)
	_content.add_child(footer)
	var prev_btn: Button = _ui.secondary_button("上一句", "chevron_left", _p)
	prev_btn.name = "FlowPrevButton"
	prev_btn.disabled = _prev_index(_idx) < 0
	prev_btn.pressed.connect(_prev_pressed)
	footer.add_child(prev_btn)
	var hint: Label = _ui.raw_label("自动 %s · 手动可逐句前进" % ("开启" if _autoplay else "关闭"), 10, _p.get("muted", Color.GRAY), "sans")
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.visible = not _compact
	footer.add_child(hint)
	var next_btn: Button = _ui.primary_button("下一句", "chevron_right", _p)
	next_btn.name = "FlowNextButton"
	next_btn.pressed.connect(_next_pressed)
	footer.add_child(next_btn)
	_timer = clampf(text_value.length() / 11.0, 2.2, 8.5) + 0.6

func _show_cg(st: Dictionary) -> void:
	var cid: String = String(st.get("clip", ""))
	var clip: Dictionary = _db.clip_by_id.get(cid, {})
	var file: String = String(clip.get("clip", ""))
	_content.add_child(_ui.raw_label("INSERTED CG · 本章节剧情过场", 10, _p.get("gold", Color(0.9, 0.7, 0.4)), "medium"))
	if file == "" or not ResourceLoader.exists(file):
		notice.emit("该处过场文件不可用，继续文本播放")
		_idx += 1
		_show_step.call_deferred()
		return
	var stel: VideoStream = load(file) as VideoStream
	if stel == null:
		notice.emit("该处过场无法载入，继续文本播放")
		_idx += 1
		_show_step.call_deferred()
		return
	_video.visible = true
	_content.add_child(_ui.label(String(clip.get("title", cid)), 22, _p.get("text", Color.WHITE), "serif"))
	# 让标题位于视频上方、字幕位于视频下方。
	_content.remove_child(_video)
	_content.add_child(_video)
	_content.remove_child(_caption)
	_content.add_child(_caption)
	_video.stream = stel
	_video.paused = false
	_video.volume_db = 0.0
	_caption.visible = true
	_caption.text = ""
	_waiting_cg = true
	_timer = 0.0
	_video.play()
	if not _autoplay:
		_video.paused = true
	var skip: Button = _ui.secondary_button("跳过这段过场", "chevron_right", _p)
	skip.name = "FlowSkipCgButton"
	skip.pressed.connect(_finish_cg)
	_content.add_child(skip)
	_update_cg_caption()

func _update_cg_caption() -> void:
	if not _waiting_cg or _video == null or _caption == null:
		return
	var st: Dictionary = _steps[_idx]
	var clip: Dictionary = _db.clip_by_id.get(String(st.get("clip", "")), {})
	var caps: Array = clip.get("captions", [])
	var t: float = float(_video.stream_position)
	var txt: String = ""
	for cue in caps:
		if t >= float(cue.get("start", 0.0)) and t <= float(cue.get("end", 0.0)):
			txt = String(cue.get("text", ""))
			break
	_caption.text = txt

func _on_video_finished() -> void:
	if _waiting_cg:
		_finish_cg()

func _finish_cg() -> void:
	if not _waiting_cg:
		return
	_waiting_cg = false
	if _video != null:
		if _video.is_playing():
			_video.stop()
		_video.stream = null
	_next_pressed()

func _prev_index(from_idx: int) -> int:
	var i: int = from_idx - 1
	while i >= 0:
		var k: String = String(_steps[i].get("kind", ""))
		if k == "line":
			return i
		i -= 1
	return -1

func _next_index(from_idx: int) -> int:
	var i: int = from_idx + 1
	while i < _steps.size():
		var k: String = String(_steps[i].get("kind", ""))
		if k == "line" or k == "cg":
			return i
		i += 1
	return -1

func _prev_pressed() -> void:
	var pidx: int = -1
	# 跳过 CG 与任务标题，定位上一句
	var i: int = _idx - 1
	while i >= 0:
		if String(_steps[i].get("kind", "")) == "line":
			pidx = i
			break
		i -= 1
	if pidx >= 0:
		_jump_to(pidx)

func _next_pressed() -> void:
	if _done:
		finished_flow()
		return
	if _waiting_cg:
		_finish_cg()
		return
	if _idx + 1 >= _steps.size():
		_done = true
		_autoplay = false
		_update_chrome()
		finished_flow()
		return
	_idx += 1
	_show_step()

func _process(delta: float) -> void:
	if _waiting_cg:
		_update_cg_caption()
		return
	if not _running or not _autoplay or _done:
		return
	_timer -= delta * float(SPEEDS[_speed_idx])
	if _timer <= 0.0:
		_next_pressed()

func _update_chrome() -> void:
	if _progress_bar != null:
		_progress_bar.max_value = max(1, _steps.size())
		_progress_bar.value = float(_idx + 1) if not _steps.is_empty() else 0.0
	if _progress_label != null:
		_progress_label.text = "%d / %d" % [_idx + 1 if not _steps.is_empty() else 0, _steps.size()]
	if _auto_btn != null:
		_auto_btn.text = "自动播放：开" if _autoplay else "自动播放：关"
	if _speed_btn != null:
		_speed_btn.text = _fmt_speed(float(SPEEDS[_speed_idx]))
	if _chapter_btn != null and not _task_headers.is_empty():
		var cur_task: String = String(_steps[_idx].get("task", {}).get("id", "")) if not _steps.is_empty() else ""
		var ci: int = 0
		for hi in _task_headers.size():
			var ht: Dictionary = _steps[int(_task_headers[hi])].get("task", {})
			if String(ht.get("id", "")) == cur_task:
				ci = hi
				break
		_chapter_guard = true
		_chapter_btn.select(ci)
		_chapter_guard = false
	if _status_label != null:
		if _done:
			_status_label.text = "全流程已抵达终章，可返回体验馆选择其他章节。"
		elif _waiting_cg:
			_status_label.text = "过场影像播放中 · 播放结束后自动回到文本剧情（可随时跳过）"
		else:
			_status_label.text = "全流程剧情播放中 · 自动按文本长度推进 · 可手动上一句/下一句"

func finished_flow() -> void:
	notice.emit("《%s》全流程已播放完毕" % String(_region_meta.get("key", _region)))
	if _store != null:
		if not _store.data.has("flow_completed") or not (_store.data["flow_completed"] is Dictionary):
			_store.data["flow_completed"] = {}
		_store.data["flow_completed"][_region] = true
		_store.save()
	_exit_to_hall()

func _exit_to_hall() -> void:
	if _store != null:
		_store.save()
	exit_requested.emit()

func step_back_to_hall() -> void:
	_exit_to_hall()

func get_current_step() -> Dictionary:
	return _steps[_idx] if _idx >= 0 and _idx < _steps.size() else {}

func get_step_count() -> int:
	return _steps.size()

func get_current_index() -> int:
	return _idx

func run() -> void:
	_running = true
	_build_chapter_entries()

func _build_chapter_entries() -> void:
	if _chapter_btn == null:
		return
	_chapter_btn.clear()
	_task_headers.clear()
	for i in _steps.size():
		if String(_steps[i].get("kind", "")) == "header":
			var t: Dictionary = _steps[i].get("task", {})
			_chapter_btn.add_item(_short_title(String(t.get("title", "章节"))))
			_task_headers.append(i)
	if not _task_headers.is_empty() and _idx < _steps.size():
		var cur_task: String = String(_steps[_idx].get("task", {}).get("id", ""))
		for hi in _task_headers.size():
			if String(_steps[int(_task_headers[hi])].get("task", {}).get("id", "")) == cur_task:
				_chapter_guard = true
				_chapter_btn.select(hi)
				_chapter_guard = false
				break
