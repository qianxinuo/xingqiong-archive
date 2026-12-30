extends Control
## 星穹纪事 · Godot 4 版主界面：
## 星夜 / 晨纸双主题、响应式侧栏与抽屉、首页、六大分类、全文检索、
## 我的典藏（等级/徽章/收藏/足迹）与内嵌过场放映。

const DBScene = preload("res://src/story_db.gd")
const StoreScene = preload("res://src/save_store.gd")
const UiKitScene = preload("res://src/ui_kit.gd")
const UiCardScene = preload("res://src/ui_card.gd")
const RoundedPosterScene = preload("res://src/rounded_poster.gd")
const ReaderScene = preload("res://src/reader.gd")
const CinemaScene = preload("res://src/cinema_player.gd")
const StoryFlowScene = preload("res://src/story_flow.gd")
const BackdropScene = preload("res://src/space_backdrop.gd")
const Palettes = preload("res://src/palette.gd")
const BookDBScene = preload("res://src/book_db.gd")

const CAT_ORDER := ["trailblaze", "continuation", "companion", "adventure", "daily", "event", "rogue", "divergent"]
const SECTION_KEYS := ["home", "flow", "trailblaze", "continuation", "companion", "adventure", "daily", "event", "rogue", "divergent", "cinema", "books", "library"]
const FLOW_REGION_ORDER := ["序章", "雅利洛", "仙舟", "匹诺康尼", "翁法罗斯", "二相乐园"]
const ARCHIVE_FILENAME_FALLBACK := "media_archive.7z"
const MOD_SPEEDS := [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]
const MOD_SPEED_TEXT := ["0.5×", "0.75×", "1×", "1.25×", "1.5×", "2×"]
const ARCHIVE_VIDEOS_PAGE_SIZE := 30
const BOOKS_PAGE_SIZE := 24
const CAT_ICONS := {
	"trailblaze": "trailblaze", "continuation": "continuation", "companion": "companion",
	"adventure": "adventure", "daily": "daily", "event": "event",
	"rogue": "rogue", "divergent": "divergent"
}
const CAT_COLORS := {
	"trailblaze": Color("#e7bd74"), "continuation": Color("#e6a16e"),
	"companion": Color("#d58aa6"), "adventure": Color("#67bfb2"),
	"daily": Color("#74add9"), "event": Color("#c1b675"),
	"rogue": Color("#b59cf2"), "divergent": Color("#e9846e")
}

var ui: UiKitScene
var db: DBScene
var book_db: BookDBScene
var store: StoreScene
var p: Dictionary = {}

var _bg: Control
var _main_col: VBoxContainer
var _topbar: PanelContainer
var _content_host: MarginContainer
var _drawer_dim: ColorRect
var _sidebar: PanelContainer
var _sidebar_body: VBoxContainer
var _sidebar_close_btn: Button

var _menu_btn: Button
var _topbar_title_group: HBoxContainer
var _topbar_title_label: Label
var _topbar_spacer: Control
var _search_panel: PanelContainer
var _search_input: LineEdit
var _search_hint_pill: PanelContainer

var _route: Dictionary = {}
var _page_scroll: ScrollContainer
var _page_margins: MarginContainer
var _page: VBoxContainer
var _active_reader: Node
var _active_cinema: Node
var _cinema_seen_label: Label
var _reader_back_route: Dictionary = {}
var _cinema_state: Dictionary = {}

var _cat_active_group: Dictionary = {}
var _search_hits: Dictionary = {}
var _search_titles_all: bool = false
var _search_line_limit: int = 24
var _search_pending: bool = false
var _search_due_ms: int = 0
var _search_guard: bool = false
var _pending_search_text: String = ""

var _drawer_open: bool = false
var _layout_mode: String = "desktop"
var _last_layout_mode: String = "desktop"
var _ready_done: bool = false
var _toast_panel: PanelContainer
var _toast_tween: Tween
var _archive_catalog: Dictionary = {}
var _archive_path: String = ""
var _seven_path: String = ""
var _pack_scan_done: bool = false
var _mod_cfg: Dictionary = {"auto_next": true, "captions_enabled": true, "speed_index": 2}
var _mod_cfg_loaded: bool = false
var _extract_pid: int = -1
var _extract_pending: Dictionary = {}
var _extract_status: String = ""
var _assets_group: String = "top"
var _assets_query: String = ""
var _assets_page: int = 0
var _assets_search_input: LineEdit
var _flow_status_label: Label
var _flow_toggle_btn: Button
var _calibration_export_path: String = ""
var _flow_cues: Dictionary = {}
var _flow_regions_meta: Dictionary = {}
var _active_flow_player: Node
var _external_items: Array = []
var _ext_review_items: Array = []
var _external_regions: Array = []
var _library_root: String = ""
var _app_settings: Dictionary = {}
var _cinema_tab: String = "internal"
var _ext_region: String = "all"
var _ext_version: String = "all"
var _ext_page: int = 0
var _ext_search_input: LineEdit
var _ext_status: String = ""
var _ext_sanitize_pid: int = -1
var _ext_sanitize_item: Dictionary = {}
var _ext_sanitize_out: String = ""
var _ext_sanitize_engine: String = "nvenc"
var _ext_sanitize_auto_open: bool = true
var _ext_thumb_cache: Dictionary = {}
var _ffmpeg_path: String = ""
var _books_query: String = ""
var _books_world: String = "all"
var _books_page: int = 0
var _books_input: LineEdit
var _book_cover_cache: Dictionary = {}

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_min_size(Vector2i(390, 700))
	ui = UiKitScene.new()
	db = DBScene.new()
	if not db.load_all():
		var err := ui.label("剧情数据加载失败：请检查 res://data/story.json 与 cg_manifest.json。", 18, Color("#ff8a8a"), "serif")
		err.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		add_child(err)
		return
	book_db = BookDBScene.new()
	if not book_db.load_all():
		var errb := ui.label("书籍数据加载失败：请检查 res://data/books.json。", 18, Color("#ff8a8a"), "serif")
		errb.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		add_child(errb)
		return
	store = StoreScene.new()
	store.load_save()
	_load_archive_catalog()
	_load_mod_cfg()
	_load_flow_cues()
	_load_app_settings()
	_resolve_library_root()
	_load_external_catalog()
	p = Palettes.get_palette(bool(store.data.light))
	_setup_gamepad_actions()
	_build_shell()
	_layout_mode = _layout_mode_for(size.x)
	_last_layout_mode = _layout_mode
	_ready_done = true
	_navigate({"name": "home"})
	resized.connect(_on_root_resized)
	set_process(true)

# ─────────────────────────────── 外壳与响应式 ───────────────────────────────

func _setup_gamepad_actions() -> void:
	_add_gamepad_button("gp_play", JOY_BUTTON_A)
	_add_gamepad_button("gp_back", JOY_BUTTON_B)
	_add_gamepad_button("gp_captions", JOY_BUTTON_X)
	_add_gamepad_button("gp_speed", JOY_BUTTON_Y)
	_add_gamepad_button("gp_prev", JOY_BUTTON_LEFT_SHOULDER)
	_add_gamepad_button("gp_next", JOY_BUTTON_RIGHT_SHOULDER)
	_add_gamepad_button("gp_menu", JOY_BUTTON_START)

func _add_gamepad_button(action: String, button: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.5)
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.device = -1
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)

func _input(event: InputEvent) -> void:
	if not (event is InputEventJoypadButton):
		return
	var jb := event as InputEventJoypadButton
	if not jb.pressed:
		return
	var action := ""
	for candidate in ["gp_play", "gp_back", "gp_captions", "gp_speed", "gp_prev", "gp_next", "gp_menu"]:
		if jb.is_action(candidate):
			action = candidate
			break
	if action == "":
		return
	if _handle_gamepad_action(action):
		get_viewport().set_input_as_handled()

func _handle_gamepad_action(action: String) -> bool:
	var rn: String = String(_route.get("name", "home"))
	if rn == "reader" and _active_reader != null and is_instance_valid(_active_reader):
		if action == "gp_back":
			_on_reader_back_requested()
			return true
		if action == "gp_prev":
			_active_reader.scroll_by(-360)
			return true
		if action == "gp_next":
			_active_reader.scroll_by(360)
			return true
		if action == "gp_menu" and _layout_mode != "desktop":
			_open_drawer()
			return true
		return false
	if rn == "cinema" and _active_cinema != null and is_instance_valid(_active_cinema):
		match action:
			"gp_play":
				_active_cinema.toggle_play()
				return true
			"gp_captions":
				_active_cinema.toggle_captions()
				return true
			"gp_speed":
				_active_cinema.cycle_speed()
				return true
			"gp_prev":
				_active_cinema.step_clip(-1)
				return true
			"gp_next":
				_active_cinema.step_clip(1)
				return true
			"gp_back":
				if bool(_route.get("flow", false)) or bool(_route.get("mod", false)):
					_go_flow()
				else:
					_go_home()
				return true
			"gp_menu":
				if _layout_mode != "desktop":
					_open_drawer()
					return true
		return false
	if action == "gp_menu":
		if _layout_mode != "desktop":
			_open_drawer()
			return true
		return false
	if action == "gp_prev" or action == "gp_next":
		_cycle_section(-1 if action == "gp_prev" else 1)
		return true
	if action == "gp_back":
		if _drawer_open:
			_close_drawer()
			return true
		if rn != "home":
			_go_home()
			return true
	return false

func _cycle_section(direction: int) -> void:
	var current: String = String(_route.get("name", "home"))
	if current == "category":
		current = String(_route.get("cat", "trailblaze"))
	var idx: int = SECTION_KEYS.find(current)
	var target_idx: int
	if idx < 0:
		target_idx = 0 if direction > 0 else SECTION_KEYS.size() - 1
	else:
		target_idx = (idx + direction + SECTION_KEYS.size()) % SECTION_KEYS.size()
	var target: String = SECTION_KEYS[target_idx]
	if target == "home":
		_go_home()
	elif target == "flow":
		_go_flow()
	elif target == "mod" or target == "assets":
		_go_home()
	elif target == "cinema":
		_go_cinema()
	elif target == "books":
		_go_books()
	elif target == "library":
		_go_library()
	else:
		_go_category(target)

func _build_shell() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg = BackdropScene.new()
	add_child(_bg)
	_bg.setup(p)
	_main_col = VBoxContainer.new()
	_main_col.add_theme_constant_override("separation", 0)
	add_child(_main_col)
	_topbar = PanelContainer.new()
	_topbar.name = "Topbar"
	_topbar.custom_minimum_size = Vector2(0, 64)
	_main_col.add_child(_topbar)
	_content_host = MarginContainer.new()
	_content_host.name = "ContentHost"
	_content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_main_col.add_child(_content_host)

	_drawer_dim = ColorRect.new()
	_drawer_dim.color = Color(0, 0, 0, 0.62)
	_drawer_dim.visible = false
	_drawer_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_drawer_dim.gui_input.connect(_on_drawer_dim_input)
	add_child(_drawer_dim)

	_sidebar = PanelContainer.new()
	_sidebar.name = "Sidebar"
	_sidebar.visible = false
	var sb_style: StyleBoxFlat = ui.style(p.sidebar, p.sidebar_border, 1, 0, 0, 0)
	sb_style.border_width_left = 0
	sb_style.border_width_top = 0
	sb_style.border_width_bottom = 0
	sb_style.border_width_right = 1
	_sidebar.add_theme_stylebox_override("panel", sb_style)
	add_child(_sidebar)
	var sidebar_scroll := ScrollContainer.new()
	sidebar_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sidebar_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_sidebar.add_child(sidebar_scroll)
	var sb_margin := MarginContainer.new()
	sb_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb_margin.add_theme_constant_override("margin_left", 14)
	sb_margin.add_theme_constant_override("margin_right", 14)
	sb_margin.add_theme_constant_override("margin_top", 20)
	sb_margin.add_theme_constant_override("margin_bottom", 14)
	sidebar_scroll.add_child(sb_margin)
	_sidebar_body = VBoxContainer.new()
	_sidebar_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sidebar_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sidebar_body.add_theme_constant_override("separation", 0)
	sb_margin.add_child(_sidebar_body)

func _layout_mode_for(w: float) -> String:
	if w < 760.0:
		return "mobile"
	if w < 1120.0:
		return "tablet"
	return "desktop"

func _layout_shell() -> void:
	if _bg == null:
		return
	var w: float = size.x
	var h: float = size.y
	_bg.position = Vector2.ZERO
	_bg.size = size
	var wide_shell: bool = w >= 980.0
	if wide_shell:
		_drawer_open = false
	if _drawer_open and not wide_shell:
		var sw: float = minf(284.0, w - 34.0)
		_sidebar.visible = true
		_sidebar.position = Vector2.ZERO
		_sidebar.size = Vector2(sw, h)
		_drawer_dim.visible = true
		_drawer_dim.position = Vector2.ZERO
		_drawer_dim.size = size
		_main_col.position = Vector2.ZERO
		_main_col.size = size
	else:
		_drawer_dim.visible = false
		if wide_shell:
			_sidebar.visible = true
			_sidebar.position = Vector2.ZERO
			_sidebar.size = Vector2(252, h)
			_main_col.position = Vector2(252, 0)
			_main_col.size = Vector2(maxf(0.0, w - 252.0), h)
		else:
			_sidebar.visible = false
			_main_col.position = Vector2.ZERO
			_main_col.size = size
	if _sidebar_close_btn != null:
		_sidebar_close_btn.visible = _drawer_open and not wide_shell
	_apply_topbar_responsive()
	_update_page_margins()
	_position_toast()

func _apply_topbar_responsive() -> void:
	if _menu_btn == null:
		return
	var w: float = size.x
	var wide_shell: bool = w >= 980.0
	_menu_btn.visible = not wide_shell
	if _topbar_title_group != null:
		_topbar_title_group.visible = w >= 760.0
	if _topbar_spacer != null:
		_topbar_spacer.visible = wide_shell
	if _search_panel != null:
		if wide_shell:
			_search_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
			_search_panel.custom_minimum_size.x = 300.0 if w < 1120.0 else 320.0
		else:
			_search_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_search_panel.custom_minimum_size.x = 96.0
	if _search_hint_pill != null:
		_search_hint_pill.visible = w >= 1100.0

func _update_page_margins() -> void:
	if _page_margins == null or not is_instance_valid(_page_margins):
		return
	var host_w: float = _content_host.size.x
	if host_w <= 1.0:
		host_w = size.x - (252.0 if size.x >= 980.0 else 0.0)
	var m: int = int(clampf((host_w - 1160.0) * 0.5, 22.0, 160.0))
	_page_margins.add_theme_constant_override("margin_left", m)
	_page_margins.add_theme_constant_override("margin_right", m)
	_page_margins.add_theme_constant_override("margin_top", 24)
	_page_margins.add_theme_constant_override("margin_bottom", 54)

func _on_root_resized() -> void:
	if not _ready_done:
		return
	var mode: String = _layout_mode_for(size.x)
	_layout_mode = mode
	_layout_shell()
	if mode == _last_layout_mode:
		return
	_last_layout_mode = mode
	if _route.is_empty() or _route.name == "reader":
		return
	if _route.name == "cinema" and _active_cinema != null and is_instance_valid(_active_cinema):
		var st: Dictionary = _active_cinema.capture_state()
		_render_route({"cinema_state": st})
	elif _page_scroll != null and is_instance_valid(_page_scroll):
		var sv: float = float(_page_scroll.scroll_vertical)
		_render_route({"preserve_scroll": sv})
	else:
		_render_route({})

func _open_drawer() -> void:
	if size.x >= 980.0:
		return
	_drawer_open = true
	_layout_shell()

func _close_drawer() -> void:
	if not _drawer_open:
		return
	_drawer_open = false
	_layout_shell()

func _on_drawer_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_close_drawer()
			accept_event()

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	var fo: Control = get_viewport().gui_get_focus_owner()
	if key.keycode == KEY_ESCAPE:
		if _drawer_open:
			_close_drawer()
			get_viewport().set_input_as_handled()
		return
	if fo is LineEdit:
		return
	if str(_route.get("name", "")) == "cinema" and _active_cinema != null and is_instance_valid(_active_cinema):
		if key.keycode == KEY_X:
			_active_cinema.toggle_captions()
			get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_Y:
			_active_cinema.cycle_speed()
			get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_SPACE:
			_active_cinema.toggle_play()
			get_viewport().set_input_as_handled()
			return
	if key.keycode == KEY_SLASH or key.physical_keycode == KEY_SLASH:
		if _search_input != null and is_instance_valid(_search_input):
			_search_input.grab_focus()
			_search_input.caret_column = _search_input.text.length()
			get_viewport().set_input_as_handled()

# ─────────────────────────────── 导航与渲染调度 ───────────────────────────────

func _navigate(route: Dictionary, options: Dictionary = {}) -> void:
	if route.is_empty():
		return
	if String(_route.get("name", "")) == "cinema" and String(route.get("name", "")) != "cinema" and _active_cinema != null and is_instance_valid(_active_cinema):
		_cinema_state = _active_cinema.capture_state()
	_route = route.duplicate(true)
	_search_pending = false
	_drawer_open = false
	if _route.name == "category":
		var cat: String = String(_route.get("cat", "trailblaze"))
		var gid: String = String(_route.get("group", ""))
		if gid == "":
			gid = String(_cat_active_group.get(cat, db.first_group(cat)))
			_route["group"] = gid
		_cat_active_group[cat] = gid
	_rebuild_sidebar()
	_build_topbar()
	_layout_shell()
	_render_route(options)
	_last_layout_mode = _layout_mode_for(size.x)
	if bool(options.get("focus_search", false)):
		call_deferred("_focus_search_input")

func _clear_content() -> void:
	if _active_reader != null:
		_active_reader = null
	if _active_cinema != null:
		_active_cinema = null
	_flow_status_label = null
	_flow_toggle_btn = null
	_assets_search_input = null
	_books_input = null
	_page_scroll = null
	_page = null
	_page_margins = null
	for ch in _content_host.get_children():
		_content_host.remove_child(ch)
		ch.queue_free()

func _render_route(options: Dictionary = {}) -> void:
	_clear_content()
	match String(_route.get("name", "home")):
		"home":
			_render_page_home(options)
		"flow":
			_render_page_flow(options)
		"flow_play":
			_render_page_flow_play(options)
		"category":
			_render_page_category(options)
		"search":
			_render_page_search(options)
		"library":
			_render_page_library(options)
		"cinema":
			_render_page_cinema(options)
		"books":
			_render_page_books(options)
		"book_reader":
			_render_page_book_reader(options)
		"reader":
			_render_reader_page(options)
		_:
			_render_page_home(options)

func _prepare_page_scroll(preserve_scroll: float = 0.0) -> void:
	_page_scroll = ScrollContainer.new()
	_page_scroll.name = "PageScroll"
	_page_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_page_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_host.add_child(_page_scroll)
	_page_margins = MarginContainer.new()
	_page_margins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_scroll.add_child(_page_margins)
	_page = ui.vbox(22)
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_margins.add_child(_page)
	_update_page_margins()
	if preserve_scroll > 0.5:
		_restore_page_scroll(preserve_scroll)

func _restore_page_scroll(value: float) -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if is_instance_valid(_page_scroll):
		_page_scroll.scroll_vertical = int(value)

func _focus_search_input() -> void:
	if _search_input != null and is_instance_valid(_search_input):
		_search_input.grab_focus()
		_search_input.caret_column = _search_input.text.length()

# ─────────────────────────────── 顶栏与搜索框 ───────────────────────────────

func _page_info_for_route() -> Dictionary:
	var rt: String = String(_route.get("name", "home"))
	match rt:
		"home": return {"icon": "home", "text": "档案馆"}
		"flow": return {"icon": "cinema", "text": "全流程体验馆"}
		"flow_play": return {"icon": "play", "text": "全流程剧情"}
		"category":
			var cat: String = String(_route.get("cat", "trailblaze"))
			return {"icon": String(CAT_ICONS.get(cat, "book")), "text": db.category_name(cat)}
		"search": return {"icon": "search", "text": "文本检索"}
		"library": return {"icon": "award", "text": "我的典藏"}
		"cinema":
			if bool(_route.get("mod", false)):
				return {"icon": "cinema", "text": "调制放映台"}
			if bool(_route.get("flow", false)):
				return {"icon": "cinema", "text": "全流程连播"}
			return {"icon": "cinema", "text": "星轨放映厅"}
		"books": return {"icon": "book", "text": "星轨书库"}
		"book_reader":
			var bk: Dictionary = book_db.book(String(_route.get("book_id", ""))) if book_db != null else {}
			return {"icon": "book", "text": String(bk.get("world_name", "书籍阅读"))}
		"reader":
			var t: Dictionary = db.task_by_id.get(String(_route.get("task", "")), {})
			var c: String = String(t.get("cat", "trailblaze"))
			return {"icon": String(CAT_ICONS.get(c, "book")), "text": db.category_name(c)}
		_: return {"icon": "home", "text": "档案馆"}

func _build_topbar() -> void:
	for ch in _topbar.get_children():
		_topbar.remove_child(ch)
		ch.queue_free()
	_topbar.add_theme_stylebox_override("panel", ui.style(p.topbar, Color(0, 0, 0, 0), 0, 0, 0, 0))
	var wrap := MarginContainer.new()
	wrap.add_theme_constant_override("margin_left", 18)
	wrap.add_theme_constant_override("margin_right", 20)
	wrap.add_theme_constant_override("margin_top", 12)
	wrap.add_theme_constant_override("margin_bottom", 12)
	_topbar.add_child(wrap)
	var row := ui.hbox(12)
	wrap.add_child(row)
	_menu_btn = ui.ghost_button("", "menu", p, 13, "medium", p.soft, true, 38, "打开目录")
	_menu_btn.pressed.connect(_open_drawer)
	row.add_child(_menu_btn)

	_topbar_title_group = ui.hbox(8)
	_topbar_title_group.add_theme_constant_override("separation", 8)
	row.add_child(_topbar_title_group)
	var info := _page_info_for_route()
	_topbar_title_group.add_child(ui.icon_rect(String(info.icon), 17, p.gold))
	_topbar_title_label = ui.raw_label(String(info.text), 13, p.soft, "medium")
	_topbar_title_group.add_child(_topbar_title_label)

	_topbar_spacer = ui.spacer()
	row.add_child(_topbar_spacer)

	_search_panel = PanelContainer.new()
	_search_panel.custom_minimum_size = Vector2(320, 0)
	_search_panel.add_theme_stylebox_override("panel", ui.style(p.input_bg, p.border, 1, 20, 14, 6))
	_search_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_search_panel)
	var sh := ui.hbox(8)
	_search_panel.add_child(sh)
	sh.add_child(ui.icon_rect("search", 16, p.muted))
	_search_input = LineEdit.new()
	_search_input.name = "SearchInput"
	_search_input.placeholder_text = "搜索剧情、角色、对白、书籍…"
	_search_input.expand_to_text_length = false
	_search_input.clear_button_enabled = true
	_search_input.add_theme_font_override("font", ui.sans)
	_search_input.add_theme_font_size_override("font_size", 13)
	_search_input.add_theme_color_override("font_color", p.text)
	_search_input.add_theme_color_override("font_placeholder_color", p.muted)
	_search_input.add_theme_color_override("caret_color", p.gold)
	_search_input.add_theme_color_override("selection_color", Color(p.gold.r, p.gold.g, p.gold.b, 0.25))
	var empty_style: StyleBoxFlat = ui.style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 0, 0)
	_search_input.add_theme_stylebox_override("normal", empty_style)
	_search_input.add_theme_stylebox_override("focus", empty_style)
	_search_input.add_theme_stylebox_override("read_only", empty_style)
	_search_input.add_theme_icon_override("clear", ui.icon("close"))
	_search_input.custom_minimum_size = Vector2(80, 30)
	_search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_input.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_search_input.mouse_default_cursor_shape = Control.CURSOR_IBEAM
	sh.add_child(_search_input)
	_search_hint_pill = ui.pill("/", p.muted, Color(0, 0, 0, 0), p.border, 10)
	sh.add_child(_search_hint_pill)
	_search_guard = true
	if String(_route.get("name", "")) == "search":
		_search_input.text = String(_route.get("q", ""))
	else:
		_search_input.text = ""
	_search_guard = false
	_search_input.text_changed.connect(_on_search_text_changed)
	_search_input.text_submitted.connect(_on_search_text_submitted)

	var theme_btn := ui.ghost_button("", "sun" if not p.light else "moon", p, 13, "medium", p.soft, true, 38, "切换浅色 / 深色主题")
	theme_btn.name = "ThemeToggle"
	theme_btn.pressed.connect(_toggle_theme)
	row.add_child(theme_btn)
	_apply_topbar_responsive()

func _on_search_text_changed(new_text: String) -> void:
	if _search_guard:
		return
	_pending_search_text = new_text
	if String(_route.get("name", "")) == "search":
		_search_pending = true
		_search_due_ms = Time.get_ticks_msec() + 220
	else:
		if new_text.strip_edges() == "":
			_search_pending = false
		else:
			_search_pending = true
			_search_due_ms = Time.get_ticks_msec() + 200

func _on_search_text_submitted(_text: String) -> void:
	_commit_search_now()

func _commit_search_now() -> void:
	_search_pending = false
	var q: String = _search_input.text.strip_edges() if _search_input != null and is_instance_valid(_search_input) else ""
	_search_titles_all = false
	_search_line_limit = 24
	if String(_route.get("name", "")) == "search":
		_route["q"] = q
		_render_route({})
		_focus_search_input()
	else:
		_navigate({"name": "search", "q": q}, {"focus_search": true})

func _run_search_word(word: String) -> void:
	_search_pending = false
	if _search_input != null and is_instance_valid(_search_input):
		_search_guard = true
		_search_input.text = word
		_search_guard = false
	_search_titles_all = false
	_search_line_limit = 24
	if String(_route.get("name", "")) == "search":
		_route["q"] = word
		_render_route({})
		_focus_search_input()
	else:
		_navigate({"name": "search", "q": word}, {"focus_search": true})

func _process(_delta: float) -> void:
	if _ext_sanitize_pid >= 0 and not OS.is_process_running(_ext_sanitize_pid):
		_finish_external_sanitize()
	if _extract_pid >= 0 and not OS.is_process_running(_extract_pid):
		var pending: Dictionary = _extract_pending.duplicate(true)
		_extract_pid = -1
		_extract_pending = {}
		var target: String = String(pending.get("out", "")).path_join(String(pending.get("name", "")))
		if FileAccess.file_exists(target):
			_extract_status = "已按需解包：%s → exports/" % String(pending.get("name", ""))
			_show_toast("已解包到 exports：" + String(pending.get("name", "")))
		else:
			_extract_status = "解包未生成目标文件，请检查封装是否完整与磁盘可用空间。"
			_show_toast(_extract_status)
		if String(_route.get("name", "")) in ["assets", "mod"]:
			_refresh_page_preserve_scroll()
	if _search_pending and Time.get_ticks_msec() >= _search_due_ms:
		_search_pending = false
		var q: String = _pending_search_text.strip_edges()
		if String(_route.get("name", "")) == "search":
			if String(_route.get("q", "")) != q:
				_route["q"] = q
				_search_titles_all = false
				_search_line_limit = 24
				_render_route({})
		elif q != "":
			_search_titles_all = false
			_search_line_limit = 24
			_navigate({"name": "search", "q": q}, {"focus_search": true})
	if _toast_panel != null and is_instance_valid(_toast_panel):
		_position_toast()

# ─────────────────────────────── 侧栏 ───────────────────────────────

func _rebuild_sidebar() -> void:
	if _sidebar_body == null:
		return
	for ch in _sidebar_body.get_children():
		_sidebar_body.remove_child(ch)
		ch.queue_free()
	_sidebar_close_btn = null
	var brand := ui.hbox(11)
	_sidebar_body.add_child(brand)
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(42, 42)
	badge.add_theme_stylebox_override("panel", ui.style(Color("#1a2434"), Color("#b28a4d"), 1, 12, 0, 0))
	var badge_center := CenterContainer.new()
	badge_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(badge_center)
	badge_center.add_child(ui.icon_rect("favorites", 21, Color("#edc27b")))
	brand.add_child(badge)
	var brand_text := ui.vbox(0)
	brand_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand.add_child(brand_text)
	var brand_title := ui.raw_label("星穹纪事", 21, p.sidebar_text, "serif")
	brand_text.add_child(brand_title)
	brand_text.add_child(ui.raw_label("STAR RAIL ARCHIVE", 8, p.sidebar_muted, "medium"))
	brand.add_child(ui.spacer())
	_sidebar_close_btn = ui.ghost_button("", "close", p, 12, "medium", p.sidebar_muted, true, 30, "收起目录")
	_sidebar_close_btn.pressed.connect(_close_drawer)
	brand.add_child(_sidebar_close_btn)
	_sidebar_close_btn.visible = false

	var gap1 := Control.new()
	gap1.custom_minimum_size.y = 16
	_sidebar_body.add_child(gap1)
	_sidebar_body.add_child(ui.divider(p.sidebar_border, 1))
	var gap2 := Control.new()
	gap2.custom_minimum_size.y = 14
	_sidebar_body.add_child(gap2)
	var section := ui.raw_label("典 藏 目 录", 10, p.sidebar_muted, "medium")
	_sidebar_body.add_child(section)
	var gap3 := Control.new()
	gap3.custom_minimum_size.y = 8
	_sidebar_body.add_child(gap3)
	var nav := ui.vbox(4)
	nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sidebar_body.add_child(nav)
	var rn: String = String(_route.get("name", "home"))
	_add_nav_item(nav, "home", "档案馆首页", "", rn == "home", _go_home)
	_add_nav_item(nav, "cinema", "全流程体验馆", "剧情", rn == "flow" or rn == "flow_play", _go_flow)
	for cat in CAT_ORDER:
		var active: bool = (rn == "category" and String(_route.get("cat", "")) == cat)
		if rn == "reader":
			var t: Dictionary = db.task_by_id.get(String(_route.get("task", "")), {})
			active = String(t.get("cat", "")) == cat
		var st: Dictionary = db.category_stats(cat)
		_add_nav_item(nav, String(CAT_ICONS.get(cat, "book")), db.category_name(cat), str(int(st.get("tasks", 0))), active, _go_category.bind(cat))
	var gap_nav := Control.new()
	gap_nav.custom_minimum_size.y = 8
	_sidebar_body.add_child(gap_nav)
	_sidebar_body.add_child(ui.divider(p.sidebar_border, 1))
	var gap_nav2 := Control.new()
	gap_nav2.custom_minimum_size.y = 8
	_sidebar_body.add_child(gap_nav2)
	var nav2 := ui.vbox(4)
	nav2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sidebar_body.add_child(nav2)
	_add_nav_item(nav2, "cinema", "星轨放映厅", str(db.clips.size() + _external_items.size()), rn == "cinema", _go_cinema)
	var books_active: bool = rn == "books" or rn == "book_reader"
	_add_nav_item(nav2, "book", "星轨书库", str(book_db.books.size()) if book_db != null else "", books_active, _go_books)
	_add_nav_item(nav2, "award", "我的典藏", "", rn == "library", _go_library)

	var shelf_gap := Control.new()
	shelf_gap.custom_minimum_size.y = 18
	_sidebar_body.add_child(shelf_gap)
	_sidebar_body.add_child(ui.divider(p.sidebar_border, 1))
	var sg2 := Control.new()
	sg2.custom_minimum_size.y = 12
	_sidebar_body.add_child(sg2)
	var shelf_head := ui.hbox(8)
	_sidebar_body.add_child(shelf_head)
	shelf_head.add_child(ui.raw_label("我的书架", 10, p.sidebar_muted, "medium"))
	shelf_head.add_child(ui.spacer())
	shelf_head.add_child(ui.raw_label("收藏 %d · 足迹 %d" % [store.data.favorites.size(), store.data.history.size()], 10, p.sidebar_muted, "sans"))
	var shelf := ui.vbox(4)
	shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sidebar_body.add_child(shelf)
	var recent: Array = store.recent_history(3)
	if recent.is_empty():
		var empty_hint := ui.label("收藏与最近阅读会留在这里。\n点开一段故事，星轨便有了航迹。", 11, p.sidebar_muted, "sans")
		empty_hint.add_theme_constant_override("line_spacing", 4)
		empty_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_sidebar_body.add_child(empty_hint)
	else:
		for h in recent:
			var tid: String = String(h.id)
			if not db.task_by_id.has(tid):
				continue
			var t: Dictionary = db.task_by_id[tid]
			_add_recent_item(shelf, t, int(h.line), float(h.percent))
	_sidebar_body.add_child(ui.spacer())
	var foot_gap := Control.new()
	foot_gap.custom_minimum_size.y = 14
	_sidebar_body.add_child(foot_gap)
	_sidebar_body.add_child(ui.divider(p.sidebar_border, 1))
	var foot_gap2 := Control.new()
	foot_gap2.custom_minimum_size.y = 10
	_sidebar_body.add_child(foot_gap2)
	var status_row := ui.hbox(7)
	_sidebar_body.add_child(status_row)
	var dot := PanelContainer.new()
	dot.custom_minimum_size = Vector2(6, 6)
	dot.add_theme_stylebox_override("panel", ui.style(Color("#69c7c1"), Color(0, 0, 0, 0), 0, 3, 0, 0))
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status_row.add_child(dot)
	status_row.add_child(ui.raw_label("本地离线体验馆 · 全流程版", 10, p.sidebar_muted, "sans"))
	_sidebar_body.add_child(ui.raw_label("数据版本 4.8.0", 11, p.sidebar_muted, "medium"))
	_sidebar_body.add_child(ui.raw_label("支持键鼠与手柄操作", 10, p.sidebar_muted, "sans"))
	if _sidebar_close_btn != null:
		_sidebar_close_btn.visible = _drawer_open and size.x < 980.0

func _add_nav_item(parent: VBoxContainer, icon_name: String, text: String, count_text: String, active: bool, callback: Callable) -> void:
	var card := UiCardScene.new()
	card.custom_minimum_size = Vector2(0, 38)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var normal_bg: Color = p.sidebar_active if active else Color(0, 0, 0, 0)
	var normal_border: Color = p.sidebar_active_border if active else Color(0, 0, 0, 0)
	var st := {
		"normal": ui.style(normal_bg, normal_border, 1 if active else 0, 12),
		"hover": ui.style(p.sidebar_soft, p.sidebar_border, 1, 12),
		"pressed": ui.style(p.sidebar_active, p.sidebar_border, 1, 12),
		"focus": ui.style(p.sidebar_active, p.gold, 1, 12)
	}
	card.configure(st)
	parent.add_child(card)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margin)
	var h := ui.hbox(10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(h)
	var ic := ui.icon_rect(icon_name, 17, p.gold if active else p.sidebar_muted)
	h.add_child(ic)
	var lbl := ui.raw_label(text, 13, p.sidebar_text if active else p.sidebar_muted, "medium")
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(lbl)
	if count_text != "":
		var cnt := ui.raw_label(count_text, 11, p.sidebar_muted, "sans")
		cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(cnt)
	card.pressed.connect(callback)

func _add_recent_item(parent: VBoxContainer, task: Dictionary, line: int, percent: float) -> void:
	var card := UiCardScene.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st := {
		"normal": ui.style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 10),
		"hover": ui.style(p.sidebar_soft, p.sidebar_border, 1, 10),
		"pressed": ui.style(p.sidebar_active, p.sidebar_border, 1, 10),
		"focus": ui.style(p.sidebar_active, p.gold, 1, 10)
	}
	card.configure(st)
	parent.add_child(card)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margin)
	var v := ui.vbox(2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(v)
	var title_l := ui.raw_label(String(task.title), 12, p.sidebar_text, "medium")
	title_l.clip_text = true
	title_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(title_l)
	var sub := "已读完" if store.is_read(String(task.id)) else "读到 %d%%" % int(round(percent * 100.0))
	var sub_l := ui.raw_label(db.category_name(String(task.cat)) + " · " + sub, 10, p.sidebar_muted, "sans")
	sub_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sub_l)
	card.pressed.connect(_open_history_task.bind(String(task.id), line))

func _open_history_task(task_id: String, line: int) -> void:
	var t: Dictionary = db.task_by_id.get(task_id, {})
	if t.is_empty():
		return
	if bool(store.data.heroine) or true:
		var back := {"name": "home"}
		var rn: String = String(_route.get("name", "home"))
		if rn == "category":
			back = {"name": "category", "cat": _route.cat, "group": _route.group}
		elif rn == "search":
			back = {"name": "search", "q": _route.get("q", "")}
		elif rn == "library":
			back = {"name": "library"}
		_open_task(task_id, line, back, false)

func _go_home() -> void:
	_drawer_open = false
	_navigate({"name": "home"})

func _go_category(cat: String) -> void:
	_drawer_open = false
	var gid: String = String(_cat_active_group.get(cat, db.first_group(cat)))
	if gid == "":
		gid = db.first_group(cat)
	_navigate({"name": "category", "cat": cat, "group": gid})

func _go_library() -> void:
	_drawer_open = false
	_navigate({"name": "library"})

func _go_flow() -> void:
	_drawer_open = false
	_navigate({"name": "flow"})

func _go_flow_play(region: String = "序章", resume: bool = true) -> void:
	_drawer_open = false
	_navigate({"name": "flow_play", "region": region, "resume": resume})




func _go_cinema(clip_id: String = "") -> void:
	_drawer_open = false
	var cid: String = clip_id
	if cid == "":
		cid = String(store.data.last_clip)
	if not db.clip_by_id.has(cid):
		cid = String(db.clips[0].id) if db.clips.size() > 0 else ""
	_navigate({"name": "cinema", "clip": cid})

func _go_books(query: String = "", world: String = "all", reset_page: bool = true) -> void:
	_drawer_open = false
	if reset_page:
		_books_query = query
		_books_world = world
		_books_page = 0
	_navigate({"name": "books"})

func _open_book(book_id: String, volume_index: int = -1) -> void:
	_drawer_open = false
	var bk: Dictionary = book_db.book(book_id)
	if bk.is_empty():
		return
	var vol_n: int = (bk.get("volumes", []) as Array).size()
	if volume_index < 0:
		volume_index = vol_n - 1
	volume_index = clampi(volume_index, 0, maxi(0, vol_n - 1))
	store.mark_book(book_id, volume_index)
	_navigate({"name": "book_reader", "book_id": book_id, "volume": volume_index})

# ─────────────────────────────── 通用构建块 ───────────────────────────────

func _fmt_num(n: int) -> String:
	var s: String = str(absi(n))
	var out: String = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	out = s + out
	return ("-" + out) if n < 0 else out

func _accent(cat: String) -> Color:
	return CAT_COLORS.get(cat, p.gold)

func _ignore_mouse_recursive(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for ch in node.get_children():
		_ignore_mouse_recursive(ch)

func _stat_pill(text: String) -> PanelContainer:
	return ui.pill(text, p.soft, p.panel_soft, p.border, 11)

func _chip_button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	ui.style_button(b,
		ui.style(p.panel_soft, p.border, 1, 18, 14, 7),
		ui.style(p.panel_hi, p.border_hi, 1, 18, 14, 7),
		ui.style(p.panel_deep, p.border_hi, 1, 18, 14, 7),
		p.soft, 12, "medium", "", 14, HORIZONTAL_ALIGNMENT_CENTER,
		ui.style(p.panel_soft, p.gold_hi, 2, 18, 14, 7))
	b.pressed.connect(callback)
	return b

func _add_heading(parent: Node, eyebrow: String, title: String, desc: String = "", title_size: int = 32) -> void:
	var v := ui.vbox(7)
	parent.add_child(v)
	if eyebrow != "":
		v.add_child(ui.label(eyebrow, 10, p.gold, "medium"))
	var title_l := ui.label(title, title_size, p.text, "serif")
	title_l.add_theme_constant_override("line_spacing", -2)
	v.add_child(title_l)
	if desc != "":
		v.add_child(ui.label(desc, 12, p.muted, "sans"))

func _make_task_card(task: Dictionary, index: int, callback: Callable) -> Control:
	var card := UiCardScene.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 126)
	card.configure(ui.card_styles(p, p.card, 16, false))
	card.pressed.connect(callback)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 13)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margin)
	var h := ui.hbox(12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(h)
	var idx := ui.raw_label("%02d" % (index + 1), 11, p.gold, "medium")
	idx.custom_minimum_size.x = 24
	idx.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(idx)
	var v := ui.vbox(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var title_row := ui.hbox(8)
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(title_row)
	var title_l := ui.label(String(task.title), 19, p.text, "serif")
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_l.add_theme_constant_override("line_spacing", -1)
	title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(title_l)
	var arrow := ui.icon_rect("arrow_up_right", 16, p.muted)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	title_row.add_child(arrow)
	var excerpt_text: String = db.excerpt(task, bool(store.data.heroine))
	if excerpt_text.length() > 64:
		excerpt_text = excerpt_text.substr(0, 62) + "…」"
	var ex := ui.label(excerpt_text, 12, p.soft, "sans")
	ex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ex.add_theme_constant_override("line_spacing", 3)
	v.add_child(ex)
	var foot := ui.hbox(8)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(foot)
	var count_meta := "%d 段对白" % task.lines.size()
	if task.missions.size() > 0:
		count_meta += " · %d 个任务段落" % task.missions.size()
	var meta := ui.raw_label(count_meta, 11, p.muted, "sans")
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(meta)
	if store.is_favorite(String(task.id)):
		var fav_pill := ui.pill("收藏", p.gold, Color(p.gold.r, p.gold.g, p.gold.b, 0.12), Color(p.gold.r, p.gold.g, p.gold.b, 0.3), 10)
		fav_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot.add_child(fav_pill)
	if store.is_read(String(task.id)):
		var read_pill := ui.pill("已读", p.teal, Color(p.teal.r, p.teal.g, p.teal.b, 0.12), Color(p.teal.r, p.teal.g, p.teal.b, 0.3), 10)
		read_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot.add_child(read_pill)
	_ignore_mouse_recursive(margin)
	card.tooltip_text = "%s · %s" % [String(task.title), String(task.worldName)]
	return card

func _make_collection_card(cat: String, index: int) -> Control:
	var card := UiCardScene.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 176)
	card.configure(ui.card_styles(p, p.card, 18, false))
	card.name = "CategoryCard_" + cat
	card.pressed.connect(_on_category_card_pressed.bind(cat))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 16)
	card.add_child(margin)
	var v := ui.vbox(8)
	margin.add_child(v)
	var top := ui.hbox(8)
	v.add_child(top)
	var accent := _accent(cat)
	var icon_badge := PanelContainer.new()
	icon_badge.custom_minimum_size = Vector2(38, 38)
	icon_badge.add_theme_stylebox_override("panel", ui.style(Color(accent.r, accent.g, accent.b, 0.13), Color(accent.r, accent.g, accent.b, 0.4), 1, 11, 0, 0))
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_badge.add_child(c)
	c.add_child(ui.icon_rect(String(CAT_ICONS.get(cat, "book")), 18, accent))
	top.add_child(icon_badge)
	top.add_child(ui.spacer())
	var num := ui.raw_label("%02d" % (index + 1), 25, Color(p.muted.r, p.muted.g, p.muted.b, 0.45), "serif")
	num.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(num)
	var cname: String = db.category_name(cat)
	v.add_child(ui.label(cname, 20, p.text, "serif"))
	var cat_obj: Dictionary = db.cat_by_id.get(cat, {})
	v.add_child(ui.label(String(cat_obj.get("tagline", "")), 12, p.soft, "sans"))
	var st: Dictionary = db.category_stats(cat)
	var foot := ui.hbox(6)
	v.add_child(foot)
	var meta := ui.raw_label("%d 篇故事 · %d 段对白" % [int(st.get("tasks", 0)), int(st.get("lines", 0))], 11, p.muted, "sans")
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(meta)
	foot.add_child(ui.icon_rect("arrow_up_right", 15, p.gold))
	_ignore_mouse_recursive(margin)
	return card

func _on_category_card_pressed(cat: String) -> void:
	_go_category(cat)

# ─────────────────────────────── 首页 ───────────────────────────────

func _render_page_home(options: Dictionary) -> void:
	_prepare_page_scroll(float(options.get("preserve_scroll", 0.0)))
	_page.name = "HomePage"
	var compact: bool = _layout_mode_for(size.x) != "desktop"
	var hero: BoxContainer = ui.vbox(28) if compact else ui.hbox(36)
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(hero)
	# 左侧欢迎区
	var left := ui.vbox(18)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero.add_child(left)
	var eyebrow := ui.hbox(9)
	left.add_child(eyebrow)
	var line := ColorRect.new()
	line.color = p.gold
	line.custom_minimum_size = Vector2(26, 1)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	eyebrow.add_child(line)
	eyebrow.add_child(ui.raw_label("4.8.0 · 离线剧情档案馆", 11, p.gold, "medium"))
	var title_size: int = 36 if _layout_mode == "mobile" else 50
	var title_bb := "把群星的篇章，\n[color=#%s]装订成册。[/color]" % p.gold.to_html(false)
	var hero_title := ui.rich(title_bb, title_size, p.text, "serif")
	hero_title.name = "HeroTitle"
	hero_title.add_theme_constant_override("line_separation", -8)
	left.add_child(hero_title)
	var desc := ui.label("从空间站的第一缕回声，到二相乐园的荒诞舞台——\n这里收着每一次相遇、每一句告别，以及所有未被旅人遗忘的对白。", 14, p.soft, "sans")
	desc.add_theme_constant_override("line_spacing", 6)
	left.add_child(desc)
	var cta := HFlowContainer.new()
	cta.add_theme_constant_override("h_separation", 12)
	cta.add_theme_constant_override("v_separation", 10)
	left.add_child(cta)
	var start_btn := ui.primary_button("开始阅读", "chevron_right", p)
	start_btn.name = "StartReadingButton"
	start_btn.pressed.connect(_go_category.bind("trailblaze"))
	cta.add_child(start_btn)
	var event_btn := ui.secondary_button("浏览活动档案", "", p)
	event_btn.pressed.connect(_go_category.bind("event"))
	cta.add_child(event_btn)
	var flow_btn := ui.secondary_button("进入全流程体验馆", "cinema", p)
	flow_btn.name = "FlowHallButton"
	flow_btn.pressed.connect(_go_flow)
	cta.add_child(flow_btn)
	var cinema_btn := ui.secondary_button("进入星轨放映厅", "cinema", p)
	cinema_btn.name = "CinemaHallButton"
	cinema_btn.pressed.connect(_go_cinema.bind(""))
	cta.add_child(cinema_btn)
	var books_btn := ui.secondary_button("进入星轨书库", "book", p)
	books_btn.name = "BooksHallButton"
	books_btn.pressed.connect(_go_books)
	cta.add_child(books_btn)
	left.add_child(ui.divider(p.border_soft, 1))
	var stats_grid := GridContainer.new()
	stats_grid.columns = 2 if compact else 4
	stats_grid.add_theme_constant_override("h_separation", 26)
	stats_grid.add_theme_constant_override("v_separation", 12)
	stats_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(stats_grid)
	var st: Dictionary = db.stats
	stats_grid.add_child(_hero_metric(int(st.get("tasks", db.tasks.size())), "篇故事"))
	stats_grid.add_child(_hero_metric(int(st.get("lines", 0)), "段对白"))
	stats_grid.add_child(_hero_metric(int(st.get("speakers", 0)), "位叙述者"))
	stats_grid.add_child(_hero_metric(int(st.get("groups", 0)), "个篇章"))

	# 右侧过场海报
	var right := ui.vbox(12)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL if compact else Control.SIZE_SHRINK_END
	right.custom_minimum_size.x = 0 if compact else 370
	hero.add_child(right)
	var featured: Dictionary = {}
	for c in db.clips:
		if bool(c.get("featured", false)):
			featured = c
			break
	if featured.is_empty() and db.clips.size() > 0:
		featured = db.clips[0]
	if not featured.is_empty():
		right.add_child(_make_featured_clip_card(featured, compact))
		var quote := ui.raw_label("“愿此行，终抵群星。”", 13, p.gold, "serif")
		quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		quote.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.add_child(quote)

	# 八卷典藏
	var coll_head := ui.vbox(6)
	_page.add_child(coll_head)
	coll_head.add_child(ui.raw_label("EIGHT COLLECTIONS", 10, p.gold, "medium"))
	coll_head.add_child(ui.label("八卷典藏，各有归处", 30, p.text, "serif"))
	coll_head.add_child(ui.label("主线、活动与星神寓言各成一卷，模拟宇宙与差分宇宙独立归档。", 12, p.muted, "sans"))
	var coll_grid := GridContainer.new()
	coll_grid.columns = 3 if _layout_mode == "desktop" else (2 if _layout_mode == "tablet" else 1)
	coll_grid.add_theme_constant_override("h_separation", 14)
	coll_grid.add_theme_constant_override("v_separation", 14)
	coll_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(coll_grid)
	for i in CAT_ORDER.size():
		coll_grid.add_child(_make_collection_card(CAT_ORDER[i], i))

	# 我的星轨（游戏化摘要）
	_add_home_star_track()
	_add_home_books_banner()

func _hero_metric(value: int, label_text: String) -> Control:
	var v := ui.vbox(2)
	var val := ui.raw_label(_fmt_num(value), 30, p.text, "serif")
	v.add_child(val)
	v.add_child(ui.raw_label(label_text, 11, p.muted, "sans"))
	return v

func _make_featured_clip_card(clip: Dictionary, compact: bool) -> Control:
	var card := UiCardScene.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.configure(ui.card_styles(p, p.card, 22, true))
	card.name = "FeaturedCinemaCard"
	card.pressed.connect(func(): _go_cinema(String(clip.id)))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 14)
	card.add_child(margin)
	var v := ui.vbox(12)
	margin.add_child(v)
	var poster_wrap := PanelContainer.new()
	poster_wrap.add_theme_stylebox_override("panel", ui.style(Color("#050b14"), Color(0, 0, 0, 0), 0, 16, 0, 0))
	poster_wrap.clip_contents = true
	poster_wrap.custom_minimum_size = Vector2(0, 220 if compact else 196)
	poster_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(poster_wrap)
	var poster := RoundedPosterScene.new()
	poster.corner_radius = 16.0
	poster.texture = load(String(clip.poster))
	poster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	poster_wrap.add_child(poster)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	poster_wrap.add_child(center)
	var play_badge := PanelContainer.new()
	play_badge.custom_minimum_size = Vector2(58, 58)
	play_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	play_badge.add_theme_stylebox_override("panel", ui.style(Color(p.gold.r, p.gold.g, p.gold.b, 0.94), Color(1, 1, 1, 0.35), 1, 29, 0, 0))
	play_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(play_badge)
	var play_center := CenterContainer.new()
	play_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_badge.add_child(play_center)
	play_center.add_child(ui.icon_rect("play", 24, p.on_gold))
	var info := ui.vbox(5)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(info)
	var kicker := ui.hbox(6)
	kicker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(kicker)
	kicker.add_child(ui.icon_rect("cinema", 14, p.gold))
	kicker.add_child(ui.raw_label("星轨放映厅 · 本机过场映像", 11, p.gold, "medium"))
	var row_t := ui.hbox(8)
	row_t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(row_t)
	var title_l := ui.label(String(clip.title), 21, p.text, "serif")
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_t.add_child(title_l)
	row_t.add_child(ui.icon_rect("arrow_up_right", 17, p.gold))
	var clip_desc := ui.label("馆藏内嵌 %d 段过场，另有 %d 段外置章节影库；全部影库按世界与章节归档在星轨放映厅。" % [db.clips.size(), _external_items.size()], 12, p.muted, "sans")
	info.add_child(clip_desc)
	var chips := ui.hbox(8)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(chips)
	chips.add_child(ui.pill("共 %d 段" % db.clips.size(), p.soft, p.panel_deep, p.border_soft, 10))
	chips.add_child(ui.pill("本地离线", p.soft, p.panel_deep, p.border_soft, 10))
	_ignore_mouse_recursive(margin)
	return card

func _add_home_star_track() -> void:
	var info: Dictionary = store.level_info()
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ui.shadow_style(p.card, p.border, 1, 18, 22, 18, 0.14, 10))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(card)
	var v := ui.vbox(12)
	card.add_child(v)
	var top := ui.hbox(10)
	v.add_child(top)
	var tv := ui.vbox(3)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tv)
	tv.add_child(ui.raw_label("MY STAR TRAIL · 我的星轨", 10, p.gold, "medium"))
	tv.add_child(ui.label("Lv.%d · %s" % [int(info.level), String(info.title)], 22, p.text, "serif"))
	var lib_btn := ui.secondary_button("打开我的典藏", "award", p)
	lib_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lib_btn.pressed.connect(_go_library)
	top.add_child(lib_btn)
	var xp_text := "%d / %d 阅历" % [int(info.xp), int(info.next_need)] if not bool(info.is_max) else "%d 阅历 · 已达最高等级" % int(info.xp)
	v.add_child(ui.raw_label(xp_text, 11, p.muted, "medium"))
	v.add_child(ui.progress_bar(float(info.progress), 6, p.panel_deep, p.gold))
	var badges: Array = store.badges(db.clips.size())
	var unlocked: int = 0
	for b in badges:
		if bool(b.unlocked): unlocked += 1
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 6)
	v.add_child(flow)
	flow.add_child(_stat_pill("已读 %d 篇" % store.data.read.size()))
	flow.add_child(_stat_pill("收藏 %d 篇" % store.data.favorites.size()))
	flow.add_child(_stat_pill("看过 %d 段过场" % store.data.watched.size()))
	flow.add_child(_stat_pill("徽章 %d / %d" % [unlocked, badges.size()]))

# ─────────────────────────────── 分类页 ───────────────────────────────

func _render_page_category(options: Dictionary) -> void:
	_prepare_page_scroll(float(options.get("preserve_scroll", 0.0)))
	_page.name = "CategoryPage"
	var cat: String = String(_route.get("cat", "trailblaze"))
	var cat_obj: Dictionary = db.cat_by_id.get(cat, {})
	var groups: Array = db.groups_for(cat)
	var gid: String = String(_route.get("group", ""))
	var valid_gid: bool = false
	for g in groups:
		if String(g.id) == gid:
			valid_gid = true
			break
	if not valid_gid:
		gid = String(_cat_active_group.get(cat, db.first_group(cat)))
		_route["group"] = gid
	_cat_active_group[cat] = gid
	var cat_stats: Dictionary = db.category_stats(cat)

	_page.add_child(ui.label("档案馆   /   剧情典藏   /   " + db.category_name(cat), 11, p.muted, "sans"))
	var head := ui.vbox(8)
	_page.add_child(head)
	var title_l := ui.label(db.category_name(cat), 40, p.text, "serif")
	title_l.add_theme_constant_override("line_spacing", -2)
	head.add_child(title_l)
	head.add_child(ui.label(String(cat_obj.get("desc", "")), 13, p.soft, "sans"))
	var stat_row := HFlowContainer.new()
	stat_row.add_theme_constant_override("h_separation", 8)
	stat_row.add_theme_constant_override("v_separation", 8)
	head.add_child(stat_row)
	stat_row.add_child(_stat_pill("%d 篇故事" % int(cat_stats.get("tasks", 0))))
	stat_row.add_child(_stat_pill("%d 段对白" % int(cat_stats.get("lines", 0))))
	stat_row.add_child(_stat_pill("%d 个篇章分组" % int(cat_stats.get("groups", groups.size()))))

	# 世界 / 篇章分组标签
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 8)
	tabs.add_theme_constant_override("v_separation", 8)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(tabs)
	for g in groups:
		var active: bool = String(g.id) == gid
		var b := Button.new()
		b.text = "%s  %d" % [String(g.name), int(g.get("count", g.get("taskIds", []).size()))]
		b.focus_mode = Control.FOCUS_ALL
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = String(g.get("subtitle", g.name))
		if active:
			ui.style_button(b, ui.style(p.gold, p.gold, 0, 20, 15, 8), ui.style(p.gold_hi, p.gold_hi, 0, 20, 15, 8), ui.style(p.gold_deep, p.gold_deep, 0, 20, 15, 8), p.on_gold, 12, "medium", "", 14, HORIZONTAL_ALIGNMENT_CENTER, ui.style(p.gold_hi, p.gold_hi, 2, 20, 15, 8))
		else:
			ui.style_button(b, ui.style(p.panel_soft, p.border, 1, 20, 15, 8), ui.style(p.panel_hi, p.border_hi, 1, 20, 15, 8), ui.style(p.panel_deep, p.border_hi, 1, 20, 15, 8), p.soft, 12, "medium", "", 14, HORIZONTAL_ALIGNMENT_CENTER, ui.style(p.panel_soft, p.gold_hi, 2, 20, 15, 8))
		b.pressed.connect(_on_group_tab_pressed.bind(cat, String(g.id)))
		tabs.add_child(b)

	var group_obj: Dictionary = db.group_by_id(cat, gid)
	var group_tasks: Array = db.group_tasks(cat, group_obj)
	var group_idx: int = 0
	for i in groups.size():
		if String(groups[i].id) == gid:
			group_idx = i
			break
	# 分组摘要
	var gsum: BoxContainer = ui.vbox(6) if _layout_mode == "mobile" else ui.hbox(14)
	gsum.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(gsum)
	var gl := ui.vbox(4)
	gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gsum.add_child(gl)
	var kicker := ui.hbox(7)
	gl.add_child(kicker)
	var dot := PanelContainer.new()
	dot.custom_minimum_size = Vector2(6, 6)
	dot.add_theme_stylebox_override("panel", ui.style(p.gold, Color(0, 0, 0, 0), 0, 3, 0, 0))
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kicker.add_child(dot)
	var kicker_text := "第 %02d / %02d 篇章" % [group_idx + 1, groups.size()]
	if String(group_obj.get("subtitle", "")) != "":
		kicker_text += " · " + String(group_obj.get("subtitle", ""))
	kicker.add_child(ui.raw_label(kicker_text, 11, p.gold, "medium"))
	var gname := ui.label(String(group_obj.get("name", db.category_name(cat))), 28, p.text, "serif")
	gname.add_theme_constant_override("line_spacing", -2)
	gl.add_child(gname)
	var gline_count: int = 0
	for t in group_tasks:
		gline_count += t.lines.size()
	var gr := ui.vbox(1)
	if _layout_mode == "mobile":
		gr.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	else:
		gr.size_flags_horizontal = Control.SIZE_SHRINK_END
	gsum.add_child(gr)
	var gnum := ui.raw_label("%d 篇" % group_tasks.size(), 27, p.text, "serif")
	gnum.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gr.add_child(gnum)
	var gsub := ui.raw_label("%d 段对白" % gline_count, 11, p.muted, "sans")
	gsub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gr.add_child(gsub)

	# 任务卡片网格
	if group_tasks.is_empty():
		var empty_card := PanelContainer.new()
		empty_card.add_theme_stylebox_override("panel", ui.style(p.card, p.border, 1, 16, 24, 30))
		var e_l := ui.label("这个篇章暂时没有可阅读的任务。", 15, p.soft, "serif")
		e_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_card.add_child(e_l)
		_page.add_child(empty_card)
		return
	var cols: int = 1 if _layout_mode == "mobile" else 2
	var grid := GridContainer.new()
	grid.name = "CategoryGrid"
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 15)
	grid.add_theme_constant_override("v_separation", 15)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(grid)
	var back_route := {"name": "category", "cat": cat, "group": gid}
	for i in group_tasks.size():
		var task: Dictionary = group_tasks[i]
		var card := _make_task_card(task, i, _open_task.bind(String(task.id), 0, back_route, false))
		card.name = "TaskCard_" + String(task.id)
		grid.add_child(card)

func _on_group_tab_pressed(cat: String, gid: String) -> void:
	_cat_active_group[cat] = gid
	_route["group"] = gid
	_render_route({})

# ─────────────────────────────── 全文检索 ───────────────────────────────

func _render_page_search(options: Dictionary) -> void:
	_prepare_page_scroll(float(options.get("preserve_scroll", 0.0)))
	_page.name = "SearchPage"
	var q: String = String(_route.get("q", "")).strip_edges()
	_page.add_child(ui.label("档案馆   /   文本检索", 11, p.muted, "sans"))
	var head := ui.vbox(8)
	_page.add_child(head)
	var title_l := ui.label("在星海中搜索", 40, p.text, "serif")
	title_l.add_theme_constant_override("line_spacing", -2)
	head.add_child(title_l)
	head.add_child(ui.label("以篇章名、角色或一句仍记得的对白为线索，穿过对白与旁白，找回那一幕。", 13, p.soft, "sans"))

	if q == "":
		var hint_card := PanelContainer.new()
		hint_card.add_theme_stylebox_override("panel", ui.style(p.card, p.border, 1, 18, 24, 28))
		var hv := ui.vbox(12)
		hint_card.add_child(hv)
		hv.add_child(ui.label("从一段对白、一个名字开始", 19, p.text, "serif"))
		hv.add_child(ui.label("在上方搜索框输入关键词，例如一段台词、一位角色或一个地点。输入即检索，无需按下回车。", 13, p.soft, "sans"))
		var hot := HFlowContainer.new()
		hot.add_theme_constant_override("h_separation", 8)
		hot.add_theme_constant_override("v_separation", 8)
		hv.add_child(hot)
		hot.add_child(ui.raw_label("试试：", 12, p.muted, "sans"))
		for w in ["星核", "异容所", "愿此行"]:
			hot.add_child(_chip_button(w, _run_search_word.bind(w)))
		_page.add_child(hint_card)
		return

	var hits: Dictionary = db.search(q, bool(store.data.heroine))
	_search_hits = hits
	var title_hits: Array = hits.title_hits
	var line_hits: Array = hits.line_hits
	var book_hits: Dictionary = book_db.search(q) if book_db != null else {"title_hits": [], "title_count": 0, "content_hits": [], "content_count": 0, "volume_count": 0}
	var book_title_hits: Array = book_hits.get("title_hits", [])
	var book_content_hits: Array = book_hits.get("content_hits", [])
	var meta_row := HFlowContainer.new()
	meta_row.add_theme_constant_override("h_separation", 8)
	meta_row.add_theme_constant_override("v_separation", 8)
	_page.add_child(meta_row)
	meta_row.add_child(ui.raw_label("关于「%s」找到 %d 篇标题匹配、%d 条对白匹配、%d 册书籍命中（%d 处书页）" % [q, int(hits.title_count), int(hits.line_count), int(book_hits.get("title_count", 0)), int(book_hits.get("content_count", 0))], 12, p.soft, "medium"))
	_page.add_child(ui.divider(p.border_soft, 1))

	if not title_hits.is_empty():
		var t_head := ui.hbox(8)
		_page.add_child(t_head)
		var star := PanelContainer.new()
		star.custom_minimum_size = Vector2(6, 6)
		star.add_theme_stylebox_override("panel", ui.style(p.gold, Color(0, 0, 0, 0), 0, 3, 0, 0))
		star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t_head.add_child(star)
		t_head.add_child(ui.raw_label("篇章标题", 12, p.gold, "medium"))
		t_head.add_child(ui.raw_label("%d 篇" % int(hits.title_count), 11, p.muted, "sans"))
		var show_n: int = title_hits.size() if _search_titles_all else mini(12, title_hits.size())
		for i in show_n:
			var task: Dictionary = title_hits[i]
			_page.add_child(_make_search_title_card(task, i, q))
		if title_hits.size() > 12 and not _search_titles_all:
			var more_wrap := CenterContainer.new()
			_page.add_child(more_wrap)
			var more_btn := ui.secondary_button("展开全部 %d 篇标题匹配" % title_hits.size(), "book", p)
			more_btn.name = "SearchMoreTitles"
			more_btn.pressed.connect(_show_all_search_titles)
			more_wrap.add_child(more_btn)

	if not line_hits.is_empty():
		var l_head := ui.hbox(8)
		_page.add_child(l_head)
		var d := PanelContainer.new()
		d.custom_minimum_size = Vector2(6, 6)
		d.add_theme_stylebox_override("panel", ui.style(p.teal, Color(0, 0, 0, 0), 0, 3, 0, 0))
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l_head.add_child(d)
		l_head.add_child(ui.raw_label("对白正文", 12, p.teal, "medium"))
		l_head.add_child(ui.raw_label("%d 条" % int(hits.line_count), 11, p.muted, "sans"))
		var limit: int = mini(_search_line_limit, line_hits.size())
		for i in limit:
			_page.add_child(_make_search_line_card(line_hits[i], i, q))
		if _search_line_limit < line_hits.size():
			var more_wrap := CenterContainer.new()
			_page.add_child(more_wrap)
			var more := ui.secondary_button("展开更多对白（剩余 %d 条）" % (line_hits.size() - _search_line_limit), "book", p)
			more.name = "SearchMoreLines"
			more.pressed.connect(_show_more_search_lines)
			more_wrap.add_child(more)

	if not book_title_hits.is_empty():
		var b_head := ui.hbox(8)
		_page.add_child(b_head)
		var b_dot := PanelContainer.new()
		b_dot.custom_minimum_size = Vector2(6, 6)
		b_dot.add_theme_stylebox_override("panel", ui.style(p.gold, Color(0, 0, 0, 0), 0, 3, 0, 0))
		b_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b_head.add_child(b_dot)
		b_head.add_child(ui.raw_label("星轨书库 · 书名与简介", 12, p.gold, "medium"))
		b_head.add_child(ui.raw_label("%d 册" % int(book_hits.get("title_count", 0)), 11, p.muted, "sans"))
		for i in mini(8, book_title_hits.size()):
			_page.add_child(_make_book_search_card(book_title_hits[i], q, -1, ""))
		if int(book_hits.get("title_count", 0)) > 8:
			var bw := CenterContainer.new()
			_page.add_child(bw)
			var bb := ui.secondary_button("在星轨书库中查看全部 %d 册" % int(book_hits.get("title_count", 0)), "book", p)
			bb.pressed.connect(_go_books.bind(q, "all", true))
			bw.add_child(bb)

	if not book_content_hits.is_empty():
		var bc_head := ui.hbox(8)
		_page.add_child(bc_head)
		var bc_dot := PanelContainer.new()
		bc_dot.custom_minimum_size = Vector2(6, 6)
		bc_dot.add_theme_stylebox_override("panel", ui.style(p.violet, Color(0, 0, 0, 0), 0, 3, 0, 0))
		bc_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bc_head.add_child(bc_dot)
		bc_head.add_child(ui.raw_label("星轨书库 · 书页正文", 12, p.violet, "medium"))
		bc_head.add_child(ui.raw_label("%d 处" % int(book_hits.get("content_count", 0)), 11, p.muted, "sans"))
		for i in mini(8, book_content_hits.size()):
			var hit: Dictionary = book_content_hits[i]
			_page.add_child(_make_book_search_card(hit.book, q, int(hit.index) - 1, String(hit.snippet)))
		var bc_w := CenterContainer.new()
		_page.add_child(bc_w)
		var bc_btn := ui.secondary_button("在星轨书库中查看「%s」的全部结果" % q, "book", p)
		bc_btn.pressed.connect(_go_books.bind(q, "all", true))
		bc_w.add_child(bc_btn)

	if title_hits.is_empty() and line_hits.is_empty() and book_title_hits.is_empty() and book_content_hits.is_empty():
		var empty_card := PanelContainer.new()
		empty_card.add_theme_stylebox_override("panel", ui.style(p.card, p.border, 1, 18, 26, 34))
		var ev := ui.vbox(10)
		empty_card.add_child(ev)
		var el := ui.label("没有找到与「%s」匹配的篇章、对白或书页。" % q, 20, p.text, "serif")
		el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ev.add_child(el)
		var el2 := ui.label("换一个更短的关键词试试，也许那句话正在另一处等你。", 13, p.muted, "sans")
		el2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ev.add_child(el2)
		var hot2 := CenterContainer.new()
		ev.add_child(hot2)
		var hb := ui.hbox(8)
		hot2.add_child(hb)
		for w in ["星核", "异容所", "愿此行"]:
			hb.add_child(_chip_button(w, _run_search_word.bind(w)))
		_page.add_child(empty_card)

func _show_all_search_titles() -> void:
	_search_titles_all = true
	_render_route({})

func _show_more_search_lines() -> void:
	_search_line_limit += 24
	_render_route({})

func _make_search_title_card(task: Dictionary, index: int, q: String) -> Control:
	var card := UiCardScene.new()
	card.name = "SearchTitleCard_%d" % index
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.configure(ui.card_styles(p, p.card, 14, false))
	var back := {"name": "search", "q": q}
	card.pressed.connect(_open_task.bind(String(task.id), 0, back, false))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 13)
	margin.add_theme_constant_override("margin_bottom", 13)
	card.add_child(margin)
	var h := ui.hbox(12)
	margin.add_child(h)
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(36, 36)
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var accent := _accent(String(task.cat))
	badge.add_theme_stylebox_override("panel", ui.style(Color(accent.r, accent.g, accent.b, 0.11), Color(accent.r, accent.g, accent.b, 0.3), 1, 11, 0, 0))
	var bc := CenterContainer.new()
	bc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(bc)
	bc.add_child(ui.icon_rect(String(CAT_ICONS.get(String(task.cat), "book")), 17, accent))
	h.add_child(badge)
	var v := ui.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var tags := ui.hbox(8)
	v.add_child(tags)
	tags.add_child(ui.raw_label(db.category_name(String(task.cat)), 11, accent, "medium"))
	tags.add_child(ui.raw_label(String(task.worldName), 11, p.muted, "sans"))
	var title_l := ui.label(String(task.title), 18, p.text, "serif")
	title_l.add_theme_constant_override("line_spacing", -1)
	v.add_child(title_l)
	var ex_text: String = db.excerpt(task, bool(store.data.heroine))
	if ex_text.length() > 70:
		ex_text = ex_text.substr(0, 68) + "…」"
	v.add_child(ui.label(ex_text, 12, p.muted, "sans"))
	var count_meta := "%d 段对白" % task.lines.size()
	if task.missions.size() > 0:
		count_meta += " · %d 个任务段落" % task.missions.size()
	v.add_child(ui.raw_label(count_meta, 11, p.faint, "sans"))
	var arrow := ui.icon_rect("arrow_up_right", 16, p.muted)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(arrow)
	_ignore_mouse_recursive(margin)
	return card

func _make_search_line_card(hit: Dictionary, index: int, q: String) -> Control:
	var task: Dictionary = hit.task
	var line_no: int = int(hit.line)
	var card := UiCardScene.new()
	card.name = "SearchLineCard_%d" % index
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.configure(ui.card_styles(p, p.card, 14, false))
	var back := {"name": "search", "q": q}
	card.pressed.connect(_open_task.bind(String(task.id), line_no, back, true))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 11)
	margin.add_theme_constant_override("margin_bottom", 11)
	card.add_child(margin)
	var h := ui.hbox(11)
	margin.add_child(h)
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(32, 32)
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	badge.add_theme_stylebox_override("panel", ui.style(p.panel_soft, p.border, 1, 10, 0, 0))
	var bc := CenterContainer.new()
	bc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(bc)
	bc.add_child(ui.icon_rect("search", 14, p.muted))
	h.add_child(badge)
	var v := ui.vbox(5)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var meta := HFlowContainer.new()
	meta.add_theme_constant_override("h_separation", 8)
	meta.add_theme_constant_override("v_separation", 2)
	v.add_child(meta)
	var t_lab := ui.raw_label(String(task.title), 11, p.gold, "medium")
	meta.add_child(t_lab)
	var cat_label := db.category_name(String(task.cat))
	meta.add_child(ui.raw_label(cat_label, 11, p.muted, "sans"))
	var sp_lab := ui.raw_label(String(hit.speaker), 11, p.soft, "medium")
	meta.add_child(sp_lab)
	var body := ui.rich(_highlight_bbcode(String(hit.text), q), 14, p.text, "serif")
	v.add_child(body)
	var arrow := ui.icon_rect("arrow_up_right", 15, p.muted)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(arrow)
	_ignore_mouse_recursive(margin)
	return card

func _bb_escape(text: String) -> String:
	return text.replace("[", "[lb]")

func _highlight_bbcode(text: String, query: String) -> String:
	var q: String = query.strip_edges()
	if q == "":
		return _bb_escape(text)
	var low: String = text.to_lower()
	var ql: String = q.to_lower()
	var out: String = ""
	var pos: int = 0
	var gold_hex: String = p.gold.to_html(false)
	while true:
		var idx: int = low.find(ql, pos)
		if idx < 0:
			break
		out += _bb_escape(text.substr(pos, idx - pos))
		out += "[color=#%s]" % gold_hex + _bb_escape(text.substr(idx, q.length())) + "[/color]"
		pos = idx + q.length()
		if pos >= text.length():
			break
	out += _bb_escape(text.substr(pos))
	return out

# ─────────────────────────────── 我的典藏 ───────────────────────────────

func _render_page_library(options: Dictionary) -> void:
	_prepare_page_scroll(float(options.get("preserve_scroll", 0.0)))
	_page.name = "LibraryPage"
	_page.add_child(ui.label("档案馆   /   我的典藏", 11, p.muted, "sans"))
	var head := ui.vbox(7)
	_page.add_child(head)
	head.add_child(ui.raw_label("MY STAR TRAIL", 10, p.gold, "medium"))
	var title_l := ui.label("我的星轨", 40, p.text, "serif")
	title_l.add_theme_constant_override("line_spacing", -2)
	head.add_child(title_l)
	head.add_child(ui.label("读过的每一篇、收藏的每一段、看过的每一幕，都会在这里汇成你的阅览星图。", 13, p.soft, "sans"))

	var info: Dictionary = store.level_info()
	var badges: Array = store.badges(db.clips.size())
	var unlocked: int = 0
	for b in badges:
		if bool(b.unlocked): unlocked += 1
	# 等级大卡片
	var level_card := PanelContainer.new()
	level_card.add_theme_stylebox_override("panel", ui.shadow_style(p.card, p.border, 1, 20, 24, 20, 0.16, 12))
	_page.add_child(level_card)
	var lv := ui.vbox(13)
	level_card.add_child(lv)
	var ltop: BoxContainer = ui.vbox(10) if _layout_mode == "mobile" else ui.hbox(18)
	ltop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_child(ltop)
	var lv_num := ui.raw_label("Lv.%d" % int(info.level), 40, p.gold, "serif")
	ltop.add_child(lv_num)
	var ltitle := ui.vbox(2)
	ltitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ltop.add_child(ltitle)
	ltitle.add_child(ui.raw_label("阅览者等级 · 星轨阅历 %d" % int(info.xp), 11, p.muted, "medium"))
	var lname := ui.label(String(info.title), 22, p.text, "serif")
	ltitle.add_child(lname)
	if not bool(info.is_max):
		ltop.add_child(ui.raw_label("下一级：%s · 还差 %d 阅历" % [String(info.next_title), maxi(0, int(info.next_need) - int(info.xp))], 11, p.muted, "sans"))
	else:
		ltop.add_child(ui.raw_label("已达最高阅览者等级", 11, p.gold, "medium"))
	lv.add_child(ui.progress_bar(float(info.progress), 8, p.panel_deep, p.gold))
	var tips := ui.raw_label("读完一篇故事 +20~50 阅历 · 首次观看一段过场 +25 阅历", 10, p.faint, "sans")
	lv.add_child(tips)

	# 数据摘要
	var metrics: HFlowContainer = HFlowContainer.new()
	metrics.add_theme_constant_override("h_separation", 10)
	metrics.add_theme_constant_override("v_separation", 10)
	_page.add_child(metrics)
	metrics.add_child(_stat_pill("已读 %d 篇" % store.data.read.size()))
	metrics.add_child(_stat_pill("收藏 %d 篇" % store.data.favorites.size()))
	metrics.add_child(_stat_pill("看过 %d / %d 段过场" % [store.data.watched.size(), db.clips.size()]))
	metrics.add_child(_stat_pill("徽章 %d / %d" % [unlocked, badges.size()]))

	# 我的收藏
	var favs: Array = []
	for tid in store.data.favorites:
		if db.task_by_id.has(String(tid)):
			favs.append(db.task_by_id[String(tid)])
	var fhead := ui.hbox(10)
	_page.add_child(fhead)
	var ftitle := ui.label("我的收藏", 25, p.text, "serif")
	ftitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fhead.add_child(ftitle)
	fhead.add_child(ui.raw_label("%d 篇" % favs.size(), 11, p.muted, "sans"))
	if favs.is_empty():
		var fcard := PanelContainer.new()
		fcard.add_theme_stylebox_override("panel", ui.style(p.card, p.border, 1, 16, 22, 20))
		var fv := ui.vbox(10)
		fcard.add_child(fv)
		fv.add_child(ui.label("书架还空着。", 17, p.text, "serif"))
		fv.add_child(ui.label("在阅读器点亮「收藏」，喜欢的篇章就会住进这里。", 12, p.muted, "sans"))
		var btn_wrap := HBoxContainer.new()
		fv.add_child(btn_wrap)
		var go := ui.secondary_button("去剧情典藏逛逛", "book", p)
		go.pressed.connect(_go_category.bind("trailblaze"))
		btn_wrap.add_child(go)
		_page.add_child(fcard)
	else:
		var fgrid := GridContainer.new()
		fgrid.columns = 1 if _layout_mode == "mobile" else 2
		fgrid.add_theme_constant_override("h_separation", 15)
		fgrid.add_theme_constant_override("v_separation", 15)
		fgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_page.add_child(fgrid)
		for i in favs.size():
			var t: Dictionary = favs[i]
			var back := {"name": "library"}
			var card := _make_task_card(t, i, _open_task.bind(String(t.id), 0, back, false))
			card.name = "FavoriteCard_" + String(t.id)
			fgrid.add_child(card)

	# 阅览徽章
	var bhead := ui.hbox(10)
	_page.add_child(bhead)
	var btitle := ui.label("阅览徽章", 25, p.text, "serif")
	btitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bhead.add_child(btitle)
	bhead.add_child(ui.raw_label("%d / %d 已解锁" % [unlocked, badges.size()], 11, p.muted, "sans"))
	var bgrid := GridContainer.new()
	bgrid.columns = 4 if _layout_mode == "desktop" else 2
	bgrid.add_theme_constant_override("h_separation", 12)
	bgrid.add_theme_constant_override("v_separation", 12)
	bgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(bgrid)
	for i in badges.size():
		bgrid.add_child(_make_badge_card(badges[i], i))

	# 最近阅读
	var recent: Array = store.recent_history(6)
	if not recent.is_empty():
		var rhead := ui.hbox(10)
		_page.add_child(rhead)
		var rtitle := ui.label("最近阅读", 25, p.text, "serif")
		rtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rhead.add_child(rtitle)
		rhead.add_child(ui.raw_label("继续上次没读完的那一页", 11, p.muted, "sans"))
		var rlist := ui.vbox(8)
		rlist.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_page.add_child(rlist)
		for h in recent:
			rlist.add_child(_make_history_row(h))

func _make_badge_card(badge: Dictionary, index: int) -> Control:
	var unlocked: bool = bool(badge.unlocked)
	var card := PanelContainer.new()
	card.name = "BadgeCard_%d" % index
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 132)
	var bg: Color = p.card if unlocked else p.panel_deep
	var border: Color = (p.gold if unlocked else p.border_soft)
	card.add_theme_stylebox_override("panel", ui.style(bg, border, 1, 16, 15, 13))
	var v := ui.vbox(8)
	card.add_child(v)
	var top := ui.hbox(9)
	v.add_child(top)
	var icon_bg: Color = p.panel_soft if unlocked else p.panel
	var icon_col: Color = p.gold if unlocked else p.faint
	var badge_icon := PanelContainer.new()
	badge_icon.custom_minimum_size = Vector2(36, 36)
	badge_icon.add_theme_stylebox_override("panel", ui.style(Color(icon_col.r, icon_col.g, icon_col.b, 0.13), Color(icon_col.r, icon_col.g, icon_col.b, 0.35), 1, 10, 0, 0))
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_icon.add_child(c)
	c.add_child(ui.icon_rect(String(badge.icon), 18, icon_col))
	top.add_child(badge_icon)
	top.add_child(ui.spacer())
	top.add_child(ui.raw_label("已解锁" if unlocked else "未解锁", 10, p.teal if unlocked else p.faint, "medium"))
	var title_l := ui.label(String(badge.title), 16, p.text if unlocked else p.muted, "serif")
	v.add_child(title_l)
	var desc_l := ui.label(String(badge.desc), 11, p.soft if unlocked else p.muted, "sans")
	v.add_child(desc_l)
	var foot := ui.label(String(badge.desc) if not unlocked else "已收入你的星轨档案", 10, p.gold if unlocked else p.faint, "sans")
	if not unlocked:
		foot.text = "解锁条件：" + String(badge.desc)
	else:
		foot.text = "已收入你的星轨档案"
	v.add_child(ui.spacer())
	v.add_child(foot)
	return card

func _make_history_row(h: Dictionary) -> Control:
	var tid: String = String(h.id)
	if not db.task_by_id.has(tid):
		var spacer := Control.new()
		return spacer
	var task: Dictionary = db.task_by_id[tid]
	var card := UiCardScene.new()
	card.configure(ui.card_styles(p, p.card, 14, false))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.pressed.connect(_open_history_task.bind(tid, int(h.line)))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	card.add_child(margin)
	var hrow := ui.hbox(12)
	margin.add_child(hrow)
	var v := ui.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hrow.add_child(v)
	var top := ui.hbox(8)
	v.add_child(top)
	var title_l := ui.label(String(task.title), 16, p.text, "serif")
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title_l)
	top.add_child(ui.raw_label(db.category_name(String(task.cat)), 11, p.muted, "sans"))
	var percent: float = float(h.get("percent", 0.0))
	if store.is_read(tid):
		percent = 1.0
	v.add_child(ui.progress_bar(percent, 4, p.panel_deep, p.gold if not store.is_read(tid) else p.teal))
	var pct_l := ui.raw_label("已读完" if store.is_read(tid) else "读到 %d%%" % int(round(percent * 100.0)), 10, p.muted, "sans")
	v.add_child(pct_l)
	var arrow := ui.icon_rect("chevron_right", 16, p.muted)
	hrow.add_child(arrow)
	_ignore_mouse_recursive(margin)
	return card

# ─────────────────────────────── 放映厅 ───────────────────────────────

func _render_page_cinema(options: Dictionary) -> void:
	_prepare_page_scroll(float(options.get("preserve_scroll", 0.0)))
	_page.name = "CinemaPage"
	var state: Dictionary = options.get("cinema_state", {})
	var is_mod_route: bool = bool(_route.get("mod", false))
	var is_flow_route: bool = bool(_route.get("flow", false)) or is_mod_route
	var crumb: String = "调制放映台" if is_mod_route else ("全流程连播" if is_flow_route else "星轨放映厅")
	_page.add_child(ui.label("档案馆   /   " + crumb, 11, p.muted, "sans"))
	var head := ui.vbox(8)
	_page.add_child(head)
	var eyebrow_text: String = "MODULATION CINEMA · 调制全流程放映" if is_mod_route else ("FULL STORY FLOW · 全流程连播" if is_flow_route else "LOCAL CINEMA · 本机过场放映")
	head.add_child(ui.raw_label(eyebrow_text, 10, p.gold, "medium"))
	var title_l := ui.label(crumb, 40, p.text, "serif")
	title_l.add_theme_constant_override("line_spacing", -2)
	head.add_child(title_l)
	var desc_text: String = "把星穹列车沿途的银幕时刻，收进本机的私人片场。%d 段过场跨序章至 4.8 主线，自本地客户端离线放映；部分带官方字幕，支持倍速与手柄操作。" % db.clips.size()
	if is_mod_route:
		desc_text = "调制放映台 · 以调制参数开启全流程放映：一段终了自动衔接下一段，只读取本机离线封装与本地过场，不修改原始游戏文件。"
	elif is_flow_route:
		desc_text = "全流程连播 · 从序章到 4.8，%d 段策展过场按时间线连续放映。可用上方工具栏切换段落、开关自动续播与返回体验馆；断点自动记入本地存档。" % db.clips.size()
	elif _cinema_tab == "external":
		desc_text = "星轨放映厅 · 所有本地影库集中在这里：本机馆藏内嵌 %d 段，外置章节影库 %d 段。外置影库按世界与版本筛选，播放前自动在本地生成离线副本。" % [db.clips.size(), _external_items.size()]
	head.add_child(ui.label(desc_text, 13, p.soft, "sans"))
	var stats := HFlowContainer.new()
	stats.add_theme_constant_override("h_separation", 8)
	stats.add_theme_constant_override("v_separation", 8)
	head.add_child(stats)
	stats.add_child(_stat_pill("%d 段本地过场" % db.clips.size()))
	stats.add_child(_stat_pill("OGV · 720p"))
	var seen_pill := _stat_pill("已看 %d / %d" % [store.data.watched.size(), db.clips.size()])
	stats.add_child(seen_pill)
	_cinema_seen_label = _first_label(seen_pill)
	var captioned_count: int = 0
	for c in db.clips:
		if c.get("captions", []).size() > 0:
			captioned_count += 1
	stats.add_child(_stat_pill("官方字幕 %d 段" % captioned_count))
	stats.add_child(_stat_pill("手柄 · 字幕 · 倍速"))
	if is_flow_route:
		stats.add_child(_stat_pill("全流程模式"))
	if not is_flow_route:
		var tabs := HFlowContainer.new()
		tabs.add_theme_constant_override("h_separation", 8)
		tabs.add_theme_constant_override("v_separation", 8)
		_page.add_child(tabs)
		var internal_tab: Button = ui.primary_button("本机馆藏 · %d" % db.clips.size(), "cinema", p) if _cinema_tab != "external" else ui.secondary_button("本机馆藏 · %d" % db.clips.size(), "cinema", p)
		internal_tab.name = "CinemaTabInternal"
		internal_tab.pressed.connect(_switch_cinema_tab.bind("internal"))
		tabs.add_child(internal_tab)
		var external_tab: Button = ui.primary_button("外置章节影库 · %d" % _external_items.size(), "play", p) if _cinema_tab == "external" else ui.secondary_button("外置章节影库 · %d" % _external_items.size(), "play", p)
		external_tab.name = "CinemaTabExternal"
		external_tab.pressed.connect(_switch_cinema_tab.bind("external"))
		tabs.add_child(external_tab)
		var lib_hint := ui.raw_label("片源目录：" + _library_root, 10, p.muted, "sans")
		tabs.add_child(lib_hint)
		if _cinema_tab == "external":
			_render_external_gallery()
			return

	var clips_copy: Array = []
	for c in db.clips:
		clips_copy.append(c.duplicate(true))
	var initial_id: String = String(state.get("clip_id", _route.get("clip", store.data.last_clip)))
	if initial_id == "" or not db.clip_by_id.has(initial_id):
		initial_id = String(db.clips[0].id) if db.clips.size() > 0 else ""
	if initial_id == "":
		var none := ui.label("没有找到本机过场影像。", 15, p.muted, "sans")
		_page.add_child(none)
		return
	var cfg_auto: bool = bool(_mod_cfg.get("auto_next", true))
	var cfg_captions: bool = bool(_mod_cfg.get("captions_enabled", true))
	var cfg_speed: int = clampi(int(_mod_cfg.get("speed_index", 2)), 0, MOD_SPEEDS.size() - 1)
	var init_captions: bool = bool(state.get("captions_enabled", cfg_captions if is_flow_route else true))
	var init_speed: int = clampi(int(state.get("speed_index", cfg_speed if is_flow_route else 2)), 0, MOD_SPEEDS.size() - 1)
	var init_filter: String = String(state.get("filter_region", "all"))
	var init_only: bool = bool(state.get("only_unwatched", false))
	var init_flow: bool = is_flow_route and bool(state.get("flow_mode", cfg_auto))
	if is_flow_route:
		_page.add_child(_make_flow_toolbar(is_mod_route))
	var player := CinemaScene.new()
	player.name = "CinemaPlayer"
	_page.add_child(player)
	player.setup(ui, p, clips_copy, initial_id, bool(state.get("playing", false)), float(state.get("position", 0.0)), bool(state.get("started", false)), _layout_mode != "desktop", store.data.watched, init_captions, init_speed, init_filter, init_only, init_flow)
	player.clip_started.connect(_on_clip_started)
	player.clip_changed.connect(_on_clip_changed)
	player.notice.connect(_show_toast)
	_active_cinema = player
	_route["clip"] = initial_id
	_refresh_flow_status()

func _on_clip_started(clip_id: String) -> void:
	var clip: Dictionary = db.clip_by_id.get(clip_id, {})
	_route["clip"] = clip_id
	var res: Dictionary = store.mark_watched(clip_id)
	if _cinema_seen_label != null and is_instance_valid(_cinema_seen_label):
		_cinema_seen_label.text = "已看 %d / %d" % [store.data.watched.size(), db.clips.size()]
	if bool(res.get("newly", false)):
		var info: Dictionary = store.level_info()
		var msg := "已观看《%s》 · 星轨阅历 +%d · Lv.%d「%s」" % [String(clip.get("title", "过场影像")), int(res.get("gained", 0)), int(info.level), String(info.title)]
		if int(res.get("new_level", 1)) > int(res.get("old_level", 1)):
			msg += " · 升级！"
		_show_toast(msg)
		_rebuild_sidebar()
	_refresh_flow_status()

func _on_clip_changed(clip_id: String) -> void:
	_route["clip"] = clip_id
	_refresh_flow_status()

func _first_label(node: Node) -> Label:
	if node is Label:
		return node as Label
	for child in node.get_children():
		var found: Label = _first_label(child)
		if found != null:
			return found
	return null

# ─────────────────────────────── 阅读器 ───────────────────────────────

func _open_task(task_id: String, line: int = 0, back_route: Dictionary = {}, from_search: bool = false) -> void:
	if not db.task_by_id.has(task_id):
		return
	var task: Dictionary = db.task_by_id[task_id]
	var back: Dictionary = back_route.duplicate(true)
	if back.is_empty():
		back = {"name": "category", "cat": String(task.cat), "group": String(task.group)}
	_reader_back_route = back
	_search_pending = false
	_drawer_open = false
	_route = {"name": "reader", "task": task_id}
	_rebuild_sidebar()
	_build_topbar()
	_layout_shell()
	_render_route({"line": line, "from_search": from_search})
	_last_layout_mode = _layout_mode_for(size.x)

func _render_reader_page(options: Dictionary = {}) -> void:
	var task_id: String = String(_route.get("task", ""))
	if not db.task_by_id.has(task_id):
		_navigate({"name": "category", "cat": "trailblaze"})
		return
	var task: Dictionary = db.task_by_id[task_id]
	_content_host.add_theme_constant_override("margin_left", 0)
	_content_host.add_theme_constant_override("margin_right", 0)
	_content_host.add_theme_constant_override("margin_top", 0)
	_content_host.add_theme_constant_override("margin_bottom", 0)
	var reader := ReaderScene.new()
	reader.name = "Reader"
	_content_host.add_child(reader)
	reader.setup(ui, p, db, store, task, options)
	reader.back_requested.connect(_on_reader_back_requested)
	reader.navigate_task.connect(_on_reader_navigate_task)
	reader.toast_requested.connect(_on_reader_toast)
	reader.pref_changed.connect(_on_reader_pref_changed)
	reader.task_completed.connect(_on_reader_task_completed)
	_active_reader = reader

func _on_reader_back_requested() -> void:
	if _reader_back_route.is_empty():
		_go_category("trailblaze")
	else:
		_navigate(_reader_back_route)

func _on_reader_navigate_task(task_id: String) -> void:
	_open_task(task_id, 0, _reader_back_route, false)

func _on_reader_toast(text: String) -> void:
	_show_toast(text)

func _on_reader_pref_changed(kind: String) -> void:
	if _active_reader == null or not is_instance_valid(_active_reader):
		return
	var st: Dictionary = _active_reader.capture_state()
	_render_route(st)

func _on_reader_task_completed(_task_id: String) -> void:
	_rebuild_sidebar()

# ─────────────────────────────── 主题与弹出消息 ───────────────────────────────

func _toggle_theme() -> void:
	var reader_state: Dictionary = {}
	var cinema_state: Dictionary = {}
	var scroll_pos: float = 0.0
	if String(_route.get("name", "")) == "reader" and _active_reader != null and is_instance_valid(_active_reader):
		reader_state = _active_reader.capture_state()
	if String(_route.get("name", "")) == "cinema" and _active_cinema != null and is_instance_valid(_active_cinema):
		cinema_state = _active_cinema.capture_state()
	if _page_scroll != null and is_instance_valid(_page_scroll):
		scroll_pos = float(_page_scroll.scroll_vertical)
	store.data.light = not bool(store.data.light)
	store.save()
	p = Palettes.get_palette(bool(store.data.light))
	_bg.setup(p)
	if String(_route.get("name", "")) == "reader":
		_rebuild_sidebar()
		_build_topbar()
		_layout_shell()
		_render_route(reader_state)
	elif String(_route.get("name", "")) == "cinema":
		_rebuild_sidebar()
		_build_topbar()
		_layout_shell()
		_render_route({"cinema_state": cinema_state})
	else:
		_navigate(_route, {"preserve_scroll": scroll_pos})

func _show_toast(text: String) -> void:
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	if _toast_panel != null and is_instance_valid(_toast_panel):
		_toast_panel.queue_free()
		_toast_panel = null
	if _ready_done and not is_inside_tree():
		return
	_toast_panel = PanelContainer.new()
	_toast_panel.name = "Toast"
	_toast_panel.add_theme_stylebox_override("panel", ui.shadow_style(p.panel_hi, p.border_hi, 1, 24, 20, 11, 0.34, 18))
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.z_index = 50
	var max_w: float = maxf(160.0, minf(460.0, size.x - 48.0))
	var text_w: float = ui.medium.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var lbl := ui.label(text, 13, p.text, "medium")
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.custom_minimum_size.x = clampf(text_w, 120.0, max_w)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(lbl)
	add_child(_toast_panel)
	_toast_panel.reset_size()
	_toast_panel.size = _toast_panel.get_combined_minimum_size()
	_position_toast()
	_toast_panel.modulate.a = 0.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.15)
	_toast_tween.tween_interval(2.8)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.32)
	_toast_tween.tween_callback(_on_toast_finished.bind(_toast_panel))

func _on_toast_finished(panel: PanelContainer) -> void:
	if is_instance_valid(panel):
		panel.queue_free()
	if _toast_panel == panel:
		_toast_panel = null

func _position_toast() -> void:
	if _toast_panel == null or not is_instance_valid(_toast_panel):
		return
	var w: float = _toast_panel.get_combined_minimum_size().x
	var h: float = _toast_panel.get_combined_minimum_size().y
	_toast_panel.size = Vector2(w, h)
	_toast_panel.position = Vector2((size.x - w) * 0.5, maxf(12.0, size.y - h - 34.0))

# ─────────────────────────────── 全流程体验馆 / 调制模式 ───────────────────────────────

func _glass_panel(pad_h: float = 22.0, pad_v: float = 20.0) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ui.shadow_style(p.card, p.border, 1, 18, pad_h, pad_v, 0.12, 10))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return panel

func _load_archive_catalog() -> void:
	_archive_catalog = {}
	if not FileAccess.file_exists("res://data/archive_catalog.json"):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/archive_catalog.json"))
	if parsed is Dictionary:
		_archive_catalog = parsed

func _load_mod_cfg() -> void:
	if _mod_cfg_loaded:
		return
	_mod_cfg_loaded = true
	var path: String = _mod_cfg_path()
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed
	_mod_cfg.auto_next = bool(d.get("auto_next", true))
	_mod_cfg.captions_enabled = bool(d.get("captions_enabled", true))
	_mod_cfg.speed_index = clampi(int(d.get("speed_index", 2)), 0, MOD_SPEEDS.size() - 1)

func _mod_cfg_path() -> String:
	var env_path: String = OS.get_environment("XINGQIONG_MODCFG")
	if env_path != "":
		return env_path
	return "user://modulation.json"

func _save_mod_cfg() -> void:
	var path: String = _mod_cfg_path()
	var dir: String = path.get_base_dir()
	if not path.begins_with("user://") and not path.begins_with("res://") and dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_mod_cfg, "  "))
		f.close()

func _resolve_pack_tools(force_scan: bool = false) -> void:
	if _pack_scan_done and not force_scan:
		return
	_pack_scan_done = true
	_archive_path = ""
	_seven_path = ""
	var fname: String = String(_archive_catalog.get("archive", {}).get("filename", ARCHIVE_FILENAME_FALLBACK))
	var exe_dir: String = OS.get_executable_path().get_base_dir()
	var res_dir: String = ProjectSettings.globalize_path("res://").trim_suffix("/")
	var candidates: Array = []
	var env_dir: String = OS.get_environment("XINGQIONG_PACK_DIR")
	if env_dir != "":
		candidates.append(env_dir.simplify_path())
	for d in [exe_dir, exe_dir.path_join(".."), res_dir, res_dir.path_join("..")]:
		var c: String = String(d).simplify_path()
		if not candidates.has(c):
			candidates.append(c)
	for d in candidates:
		var arch: String = String(d).path_join(fname)
		if FileAccess.file_exists(arch):
			_archive_path = arch
			var seven_here: String = String(d).path_join("7zr.exe")
			if FileAccess.file_exists(seven_here):
				_seven_path = seven_here
			break
	if _seven_path == "":
		for d in candidates:
			var seven_try: String = String(d).path_join("7zr.exe")
			if FileAccess.file_exists(seven_try):
				_seven_path = seven_try
				break

func _pack_ready() -> bool:
	return _archive_path != "" and _seven_path != "" and FileAccess.file_exists(_archive_path) and FileAccess.file_exists(_seven_path)

func _archive_size_bytes() -> int:
	if _archive_path == "" or not FileAccess.file_exists(_archive_path):
		return 0
	var f := FileAccess.open(_archive_path, FileAccess.READ)
	if f == null:
		return 0
	var length: int = f.get_length()
	f.close()
	return length

func _fmt_gb(value: int) -> String:
	return "%.2f GB" % (float(value) / 1000000000.0)

func _pack_state_short() -> String:
	if _pack_ready():
		return "封装就绪"
	if _archive_path != "":
		return "7zr.exe 待置入"
	return "封装待置入"

func _pack_pill_text() -> String:
	if _archive_path == "":
		return "全量封装待置入"
	var size: int = _archive_size_bytes()
	if _pack_ready():
		return "封装就绪 · %s" % _fmt_gb(size)
	return "封装已定位 · 7zr.exe 待置入"

func _mod_speed_text() -> String:
	var idx: int = clampi(int(_mod_cfg.get("speed_index", 2)), 0, MOD_SPEED_TEXT.size() - 1)
	return String(MOD_SPEED_TEXT[idx])

func _flow_regions() -> Array:
	var out: Array = []
	for r in FLOW_REGION_ORDER:
		if _count_region(r) > 0:
			out.append(r)
	for c in db.clips:
		var reg: String = String(c.get("region", "其他"))
		if not out.has(reg):
			out.append(reg)
	return out

func _count_region(region_key: String) -> int:
	var n: int = 0
	for c in db.clips:
		if String(c.get("region", "")) == region_key:
			n += 1
	return n

func _watched_in_region(region_key: String) -> int:
	var n: int = 0
	for c in db.clips:
		if String(c.get("region", "")) == region_key and store.is_watched(String(c.id)):
			n += 1
	return n

func _flow_region_desc(region_key: String) -> String:
	match region_key:
		"序章": return "空间站「黑塔」· 星穹列车启程"
		"仙舟": return "仙舟「罗浮」· 云上五骁与演武"
		"匹诺康尼": return "匹诺康尼 · 星海列车与谐乐"
		"翁法罗斯": return "翁法罗斯 · 逐火群像与黎明"
		"二相乐园": return "二相乐园 · 4.0 → 4.8 的荒诞舞台"
	return "星海旅途的银幕篇章"

func _next_flow_clip(region_key: String = "all") -> Dictionary:
	var first: Dictionary = {}
	for c in db.clips:
		if region_key != "all" and String(c.get("region", "")) != region_key:
			continue
		if first.is_empty():
			first = c
		if not store.is_watched(String(c.id)):
			return c
	return first

func _on_flow_start_pressed(region_key: String = "all") -> void:
	_start_flow(true, region_key)

func _on_flow_region_pressed(region_key: String) -> void:
	_start_flow(true, region_key)

func _start_flow(continue_flow: bool = true, region_key: String = "all") -> void:
	if db.clips.is_empty():
		return
	var rf: String = region_key if _flow_regions().has(region_key) else "all"
	var target: Dictionary = _next_flow_clip(rf) if continue_flow else {}
	if target.is_empty():
		target = _next_flow_clip(rf)
	if target.is_empty():
		return
	var cid: String = String(target.id)
	var state: Dictionary = {
		"clip_id": cid,
		"playing": true,
		"captions_enabled": bool(_mod_cfg.get("captions_enabled", true)),
		"speed_index": clampi(int(_mod_cfg.get("speed_index", 2)), 0, MOD_SPEEDS.size() - 1),
		"filter_region": rf,
		"only_unwatched": false,
		"flow_mode": bool(_mod_cfg.get("auto_next", true))
	}
	_navigate({"name": "cinema", "clip": cid, "flow": true, "mod": false, "region": rf}, {"cinema_state": state})

func _open_mod_cinema() -> void:
	if db.clips.is_empty():
		return
	var cid: String = String(_cinema_state.get("clip_id", store.data.last_clip))
	if not db.clip_by_id.has(cid):
		cid = String(_next_flow_clip("all").get("id", String(db.clips[0].id)))
	var same_clip: bool = String(_cinema_state.get("clip_id", "")) == cid
	var state: Dictionary = {
		"clip_id": cid,
		"position": float(_cinema_state.get("position", 0.0)) if same_clip else 0.0,
		"playing": false,
		"started": bool(_cinema_state.get("started", false)) if same_clip else false,
		"captions_enabled": bool(_mod_cfg.get("captions_enabled", true)),
		"speed_index": clampi(int(_mod_cfg.get("speed_index", 2)), 0, MOD_SPEEDS.size() - 1),
		"filter_region": "all",
		"only_unwatched": false,
		"flow_mode": bool(_mod_cfg.get("auto_next", true))
	}
	_navigate({"name": "cinema", "clip": cid, "flow": true, "mod": true}, {"cinema_state": state})

func _on_flow_prev_pressed() -> void:
	if _active_cinema != null and is_instance_valid(_active_cinema):
		_active_cinema.step_flow(-1)

func _on_flow_next_pressed() -> void:
	if _active_cinema != null and is_instance_valid(_active_cinema):
		_active_cinema.step_flow(1)

func _on_flow_toggle_pressed() -> void:
	if _active_cinema == null or not is_instance_valid(_active_cinema):
		return
	var enable: bool = not bool(_active_cinema.is_flow_mode())
	_active_cinema.set_flow_mode(enable)
	_show_toast("全流程自动续播：" + ("开" if enable else "关"))
	_refresh_flow_status()

func _make_flow_toolbar(is_mod: bool) -> Control:
	var bar := HFlowContainer.new()
	bar.name = "FlowToolbar"
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_theme_constant_override("h_separation", 8)
	bar.add_theme_constant_override("v_separation", 8)
	bar.add_child(ui.pill("调制模式" if is_mod else "全流程连播", p.gold, p.panel_soft, p.border_soft, 11, "cinema"))
	_flow_status_label = ui.raw_label("", 11, p.soft, "medium")
	_flow_status_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_flow_status_label)
	var prev_btn := ui.ghost_button("上一段", "chevron_left", p, 12, "medium", p.soft, false, 34, "全流程上一段")
	prev_btn.pressed.connect(_on_flow_prev_pressed)
	bar.add_child(prev_btn)
	var next_btn := ui.ghost_button("下一段", "chevron_right", p, 12, "medium", p.soft, false, 34, "全流程下一段")
	next_btn.pressed.connect(_on_flow_next_pressed)
	bar.add_child(next_btn)
	_flow_toggle_btn = ui.ghost_button("", "pause", p, 12, "medium", p.gold, false, 34, "开关自动续播")
	_flow_toggle_btn.pressed.connect(_on_flow_toggle_pressed)
	bar.add_child(_flow_toggle_btn)
	var back_btn := ui.ghost_button("返回体验馆", "back", p, 12, "medium", p.soft, false, 34, "")
	back_btn.pressed.connect(_go_flow)
	bar.add_child(back_btn)
	return bar

func _refresh_flow_status() -> void:
	if _flow_status_label == null or not is_instance_valid(_flow_status_label):
		return
	if _active_cinema == null or not is_instance_valid(_active_cinema):
		return
	var visible_ids: Array = _active_cinema.get_visible_clip_ids()
	var cur: String = String(_active_cinema.get_current_id())
	var idx: int = visible_ids.find(cur)
	var txt: String = "已看 %d / %d" % [store.data.watched.size(), db.clips.size()]
	if idx >= 0:
		txt = "第 %d / %d 段 · %s" % [idx + 1, visible_ids.size(), txt]
	if not bool(_active_cinema.is_flow_mode()):
		txt += " · 自动续播已关"
	_flow_status_label.text = txt
	if _flow_toggle_btn != null and is_instance_valid(_flow_toggle_btn):
		var on: bool = bool(_active_cinema.is_flow_mode())
		_flow_toggle_btn.text = "自动续播：开" if on else "自动续播：关"
		_flow_toggle_btn.icon = ui.icon("pause" if on else "play")

func _refresh_page_preserve_scroll() -> void:
	var sv: float = 0.0
	if _page_scroll != null and is_instance_valid(_page_scroll):
		sv = float(_page_scroll.scroll_vertical)
	_render_route({"preserve_scroll": sv})

func _make_flow_pack_summary() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ui.style(p.panel_deep, p.border_soft, 1, 16, 20, 18))
	var v := ui.vbox(8)
	panel.add_child(v)
	v.add_child(ui.raw_label("ARCHIVE PACKAGE · 全量离线封装", 10, p.gold, "medium"))
	v.add_child(ui.label("全量星海，一卷封存", 22, p.text, "serif"))
	var state_flow := HFlowContainer.new()
	state_flow.add_theme_constant_override("h_separation", 8)
	state_flow.add_theme_constant_override("v_separation", 6)
	v.add_child(state_flow)
	if _pack_ready():
		state_flow.add_child(ui.pill("封装就绪", p.teal, p.panel_soft, p.border_soft, 11, "check"))
		state_flow.add_child(ui.pill("%s" % _fmt_gb(_archive_size_bytes()), p.soft, p.panel_soft, p.border_soft, 11))
		v.add_child(ui.label("单一 7z 封装 · 7zr 按需解包引擎就绪", 12, p.soft, "medium"))
	else:
		state_flow.add_child(ui.pill(_pack_state_short(), p.gold, p.panel_soft, p.border_soft, 11))
		v.add_child(ui.label("把全量 7z 与 7zr.exe 放在启动器同目录，即启用按需解包；核心阅读、剧情与 内置过场图鉴仍可离线使用。", 12, p.soft, "sans"))
	v.add_child(ui.label("归档节点 779,020 · CAB 640,619 · resS 138,401 · 原始视频 570 个", 11, p.muted, "sans"))
	var btn := ui.ghost_button("查看封装与调制", "chevron_right", p, 11, "medium", p.gold, false, 32, "")
	btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn.pressed.connect(_go_home)
	v.add_child(btn)
	return panel

func _make_flow_region_card(region_key: String, idx: int) -> Control:
	var card := UiCardScene.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 164
	card.configure(ui.card_styles(p, p.card, 16, false))
	card.pressed.connect(_on_flow_region_pressed.bind(region_key))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	card.add_child(margin)
	var v := ui.vbox(6)
	margin.add_child(v)
	var top := ui.hbox(8)
	v.add_child(top)
	top.add_child(ui.raw_label("%02d" % (idx + 1), 11, p.gold, "medium"))
	top.add_child(ui.spacer())
	var total: int = _count_region(region_key)
	var seen: int = _watched_in_region(region_key)
	top.add_child(ui.raw_label("%d / %d 已看" % [seen, total], 10, p.muted, "sans"))
	v.add_child(ui.label(region_key, 24, p.text, "serif"))
	v.add_child(ui.label(_flow_region_desc(region_key), 11, p.muted, "sans"))
	var frac: float = float(seen) / float(maxi(1, total))
	v.add_child(ui.progress_bar(frac, 4, p.panel_deep, p.gold if frac < 1.0 else p.teal))
	v.add_child(ui.raw_label("从下一段未看开始连播 →", 10, p.gold, "medium"))
	_ignore_mouse_recursive(margin)
	return card

func _make_flow_mode_card(kicker: String, title_text: String, desc_text: String, button_text: String, icon_name: String, callback: Callable) -> Control:
	var panel := _glass_panel(20, 16)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := ui.vbox(8)
	panel.add_child(v)
	v.add_child(ui.raw_label(kicker, 10, p.gold, "medium"))
	v.add_child(ui.label(title_text, 20, p.text, "serif"))
	v.add_child(ui.label(desc_text, 12, p.muted, "sans"))
	v.add_child(ui.spacer())
	var btn := ui.ghost_button(button_text, icon_name, p, 12, "medium", p.gold, false, 34, "")
	btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn.pressed.connect(callback)
	v.add_child(btn)
	return panel

func _render_page_flow(options: Dictionary) -> void:
	_prepare_page_scroll(float(options.get("preserve_scroll", 0.0)))
	_page.name = "FlowPage"
	var compact: bool = _layout_mode != "desktop"
	_page.add_child(ui.label("档案馆   /   全流程体验馆", 11, p.muted, "sans"))
	var head := ui.vbox(8)
	_page.add_child(head)
	head.add_child(ui.raw_label("STORY FLOW · 文本自动播讲与过场插入", 10, p.gold, "medium"))
	var title_l := ui.label("全流程体验馆", 44 if _layout_mode == "mobile" else 50, p.text, "serif")
	title_l.add_theme_constant_override("line_spacing", -2)
	head.add_child(title_l)
	head.add_child(ui.label("从序章到 4.8，按章节自动播讲每一句剧情文本，并在对应的剧情节点自动插入过场影像；观完过场后回到正文继续前行。", 13, p.soft, "sans"))
	var pills := HFlowContainer.new()
	pills.add_theme_constant_override("h_separation", 8)
	pills.add_theme_constant_override("v_separation", 8)
	head.add_child(pills)
	pills.add_child(_stat_pill("八卷剧情 · %s 段对白" % _fmt_num(int(db.stats.get("lines", 0)))))
	pills.add_child(_stat_pill("%d 幕 · 逐句播讲" % _flow_regions_meta.size()))
	pills.add_child(_stat_pill("%d 段内嵌过场自动插入" % db.clips.size()))

	var hero := _glass_panel(24, 22)
	_page.add_child(hero)
	var row: BoxContainer = ui.vbox(18) if compact else ui.hbox(24)
	hero.add_child(row)
	var left := ui.vbox(12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var kick_row := HFlowContainer.new()
	kick_row.add_theme_constant_override("h_separation", 8)
	kick_row.add_theme_constant_override("v_separation", 6)
	left.add_child(kick_row)
	kick_row.add_child(ui.pill("剧情文本 · 自动播放", p.gold, p.panel_soft, p.border_soft, 11, "book"))
	kick_row.add_child(ui.pill("过场 CG · 节点插入", p.teal, p.panel_soft, p.border_soft, 11, "cinema"))
	left.add_child(ui.label("让剧情自己往下走", 30, p.text, "serif"))
	left.add_child(ui.label("每句话按文字长度自动停留，可随时暂停、上一句、下一句或跳转章节；遇到该处的 CG 自动进入放映，放完自动回到文本。下次打开仍从断点继续。", 13, p.soft, "sans"))
	var cta := HFlowContainer.new()
	cta.add_theme_constant_override("h_separation", 10)
	cta.add_theme_constant_override("v_separation", 10)
	left.add_child(cta)
	var seq_progress: int = int(store.data.get("flow_progress", {}).get("序章", 0)) if store.data.get("flow_progress", {}) is Dictionary else 0
	var seq_total: int = int(store.data.get("flow_totals", {}).get("序章", 0)) if store.data.get("flow_totals", {}) is Dictionary else 0
	var seq_pct: int = int(round(clampf(float(seq_progress) / float(max(1, seq_total)), 0.0, 1.0) * 100.0)) if seq_progress > 0 and seq_total > 0 else 0
	var start_btn := ui.primary_button("从序章从头开始" if seq_progress > 0 else "从序章开始全流程", "play", p)
	start_btn.name = "FlowStartButton"
	start_btn.pressed.connect(_go_flow_play.bind("序章", false))
	cta.add_child(start_btn)
	if seq_progress > 0:
		var resume_btn := ui.secondary_button("继续序章 · 进度 %d%%" % seq_pct if seq_total > 0 else "继续序章", "chevron_right", p)
		resume_btn.name = "FlowResumeButton"
		resume_btn.pressed.connect(_go_flow_play.bind("序章", true))
		cta.add_child(resume_btn)
	var cinema_btn := ui.secondary_button("打开星轨放映厅", "cinema", p)
	cinema_btn.pressed.connect(_go_cinema.bind(""))
	cta.add_child(cinema_btn)
	var note_panel := _glass_panel(14, 12)
	note_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(note_panel)
	var note_v := ui.vbox(5)
	note_panel.add_child(note_v)
	note_v.add_child(ui.raw_label("HOW IT WORKS · 播讲规则", 10, p.gold, "medium"))
	note_v.add_child(ui.label("正文逐句自动推进；每段过场只在对应的章节节点插入一次，不会连播成片库；所有影像与文本均来自本地资源，离线可用。", 12, p.soft, "sans"))
	var right := ui.vbox(10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL if compact else Control.SIZE_SHRINK_END
	right.custom_minimum_size.x = 0 if compact else 300
	row.add_child(right)
	right.add_child(ui.raw_label("SIX SEASONS · 六幕长卷", 10, p.gold, "medium"))
	right.add_child(ui.label("从空间站到二相乐园", 22, p.text, "serif"))
	right.add_child(ui.label("序章 → 雅利洛 → 仙舟 → 匹诺康尼 → 翁法罗斯 → 二相乐园。每一幕都可以单独开始，进度独立保存。", 12, p.muted, "sans"))

	var reg_head := ui.vbox(5)
	_page.add_child(reg_head)
	reg_head.add_child(ui.raw_label("CHAPTERS · 章节入口", 10, p.gold, "medium"))
	reg_head.add_child(ui.label("选择一幕，开始全流程播讲", 28, p.text, "serif"))
	reg_head.add_child(ui.label("进入后自动播放文本与插入过场；可随时返回体验馆。", 12, p.muted, "sans"))
	var reg_grid := GridContainer.new()
	reg_grid.name = "FlowRegionGrid"
	reg_grid.columns = 2 if _layout_mode == "desktop" else 1
	reg_grid.add_theme_constant_override("h_separation", 14)
	reg_grid.add_theme_constant_override("v_separation", 14)
	reg_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(reg_grid)
	for i in FLOW_REGION_ORDER.size():
		var rk: String = String(FLOW_REGION_ORDER[i])
		if _flow_regions_meta.has(rk):
			reg_grid.add_child(_make_flow_story_card(rk, i))

func _make_flow_story_card(region_key: String, index: int) -> PanelContainer:
	var meta: Dictionary = _flow_regions_meta.get(region_key, {})
	var card := _glass_panel(18, 18)
	card.name = "FlowRegion_" + region_key
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := ui.vbox(9)
	card.add_child(v)
	var top := ui.hbox(8)
	v.add_child(top)
	top.add_child(ui.raw_label("SEASON %02d" % (index + 1), 10, p.gold, "medium"))
	var spacer := ui.spacer()
	top.add_child(spacer)
	var done: bool = bool(store.data.get("flow_completed", {}).get(region_key, false)) if store.data.get("flow_completed", {}) is Dictionary else false
	top.add_child(ui.pill("已完成" if done else "待启程", p.teal if done else p.gold, p.panel_soft if done else p.panel_soft, p.border_soft, 10))
	v.add_child(ui.label(region_key, 26, p.text, "serif"))
	v.add_child(ui.label(String(meta.get("desc", "")), 12, p.soft, "sans"))
	var n_tasks: int = meta.get("task_ids", []).size()
	var n_lines: int = int(meta.get("line_count", 0))
	var n_cues: int = int(meta.get("cue_count", 0))
	var stats := HFlowContainer.new()
	stats.add_theme_constant_override("h_separation", 8)
	stats.add_theme_constant_override("v_separation", 6)
	v.add_child(stats)
	stats.add_child(ui.pill("%d 章" % n_tasks, p.text, p.panel_deep, p.border_soft, 10))
	stats.add_child(ui.pill("%s 段文本" % _fmt_num(n_lines), p.muted, p.panel_deep, p.border_soft, 10))
	stats.add_child(ui.pill("%d 段过场" % n_cues, p.teal, p.panel_deep, p.border_soft, 10))
	var total_steps: int = int(store.data.get("flow_totals", {}).get(region_key, 0)) if store.data.get("flow_totals", {}) is Dictionary else 0
	var prog_idx: int = int(store.data.get("flow_progress", {}).get(region_key, 0)) if store.data.get("flow_progress", {}) is Dictionary else 0
	var pct: float = 0.0
	if total_steps > 0:
		pct = clampf(float(prog_idx) / float(total_steps), 0.0, 1.0)
	elif done:
		pct = 1.0
	var bar := ui.progress_bar(pct, 5, p.panel_deep, p.gold if not done else p.teal)
	v.add_child(bar)
	var foot := ui.hbox(8)
	v.add_child(foot)
	var state_text: String = "尚未开始"
	if done:
		state_text = "全流程已完成"
	elif prog_idx > 0:
		if total_steps > 0:
			state_text = "进度 %d%% · 继续上次" % int(round(pct * 100.0))
		else:
			state_text = "有上次进度 · 继续"
	var state_l := ui.raw_label(state_text, 11, p.muted, "sans")
	state_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(state_l)
	var from_btn := ui.secondary_button("从头开始", "play", p)
	from_btn.name = "FlowRegionButton_" + region_key
	from_btn.tooltip_text = "从这一幕的第一章第一句重新开始，并重置本幕阅读进度"
	from_btn.pressed.connect(_go_flow_play.bind(region_key, false))
	foot.add_child(from_btn)
	var continue_label: String = "继续播放"
	if done:
		continue_label = "已读完"
	elif prog_idx <= 0:
		continue_label = "继续播放"
	var cont_btn: Button
	if prog_idx > 0 and not done:
		cont_btn = ui.primary_button(continue_label, "chevron_right", p)
	else:
		cont_btn = ui.secondary_button(continue_label, "chevron_right", p)
		cont_btn.disabled = true
	cont_btn.name = "FlowRegionContinue_" + region_key
	cont_btn.tooltip_text = "从上次停下的那一句继续播放" if prog_idx > 0 and not done else ("这一幕已全部看完，可从『从头开始』重温" if done else "尚无阅读进度，请先『从头开始』")
	cont_btn.pressed.connect(_go_flow_play.bind(region_key, true))
	foot.add_child(cont_btn)
	return card

func _render_page_flow_play(options: Dictionary) -> void:
	_prepare_page_scroll(0.0)
	_page.name = "FlowPlayerPage"
	var region_key: String = String(_route.get("region", "序章"))
	if not _flow_regions_meta.has(region_key):
		region_key = "序章" if _flow_regions_meta.has("序章") else (String(_flow_regions_meta.keys()[0]) if not _flow_regions_meta.is_empty() else "")
	_page.add_child(ui.label("档案馆   /   全流程体验馆   /   " + region_key, 11, p.muted, "sans"))
	if region_key == "":
		_page.add_child(ui.label("全流程剧情尚未编目，请先确认 flow_cues.json。", 15, p.muted, "sans"))
		return
	var meta: Dictionary = _flow_regions_meta.get(region_key, {})
	var cues: Dictionary = _flow_cues
	var resume_opt: bool = bool(options.get("resume", _route.get("resume", true)))
	var player := StoryFlowScene.new()
	player.name = "StoryFlowPlayer"
	_page.add_child(player)
	_active_flow_player = player
	player.setup(ui, p, db, store, region_key, meta, cues, _layout_mode != "desktop", resume_opt)
	player.run()
	player.notice.connect(_show_toast)
	player.exit_requested.connect(_on_flow_player_exit)

func _on_flow_player_exit() -> void:
	_go_flow()

func _fmt_size(bytes: int) -> String:
	if bytes <= 0:
		return "0 B"
	if bytes >= 1073741824:
		return "%.2f GB" % (float(bytes) / 1073741824.0)
	if bytes >= 1048576:
		return "%.1f MB" % (float(bytes) / 1048576.0)
	if bytes >= 1024:
		return "%.0f KB" % (float(bytes) / 1024.0)
	return "%d B" % bytes

func _calibration_template_path() -> String:
	var env_path: String = OS.get_environment("XINGQIONG_CALIB_OUT")
	if env_path != "":
		return env_path
	return "user://story_calibration_template.json"

func _filter_chip(text: String, active: bool, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var nb: StyleBoxFlat
	var hb: StyleBoxFlat
	var pb: StyleBoxFlat
	var fg: Color
	if active:
		nb = ui.style(p.gold, p.gold, 1, 18, 14, 6)
		hb = ui.style(p.gold_hi, p.gold_hi, 1, 18, 14, 6)
		pb = ui.style(p.gold_deep, p.gold_deep, 1, 18, 14, 6)
		fg = p.on_gold
	else:
		nb = ui.style(p.panel_deep, p.border_soft, 1, 18, 14, 6)
		hb = ui.style(p.panel_hi, p.border, 1, 18, 14, 6)
		pb = ui.style(p.panel_hi, p.border_hi, 1, 18, 14, 6)
		fg = p.soft
	ui.style_button(btn, nb, hb, pb, fg, 11, "medium")
	btn.pressed.connect(callback)
	return btn

func _style_archive_search_input(le: LineEdit) -> void:
	le.add_theme_stylebox_override("normal", ui.style(p.input_bg, p.border, 1, 12, 13, 9))
	le.add_theme_stylebox_override("focus", ui.style(p.panel_deep, p.gold_hi, 1, 12, 13, 9))
	le.add_theme_stylebox_override("read_only", ui.style(p.panel_deep, p.border_soft, 1, 12, 13, 9))
	le.add_theme_color_override("font_color", p.text)
	le.add_theme_color_override("font_placeholder_color", p.muted)
	le.add_theme_color_override("font_uneditable_color", p.muted)
	le.add_theme_color_override("caret_color", p.gold)
	le.add_theme_color_override("selection_color", Color(p.gold.r, p.gold.g, p.gold.b, 0.28))
	le.add_theme_font_override("font", ui.get_font("sans"))
	le.add_theme_font_size_override("font_size", 13)
	le.custom_minimum_size.y = 42

func _mod_label_for(key: String) -> String:
	match key:
		"auto_next": return "自动续播"
		"captions_enabled": return "默认显示字幕"
		"speed_index": return "默认放映倍速"
	return key

func _mod_value_for(key: String) -> String:
	match key:
		"auto_next": return "开" if bool(_mod_cfg.get("auto_next", true)) else "关"
		"captions_enabled": return "开" if bool(_mod_cfg.get("captions_enabled", true)) else "关"
		"speed_index": return _mod_speed_text()
	return ""

func _on_mod_toggle_pressed(key: String) -> void:
	match key:
		"auto_next":
			_mod_cfg["auto_next"] = not bool(_mod_cfg.get("auto_next", true))
		"captions_enabled":
			_mod_cfg["captions_enabled"] = not bool(_mod_cfg.get("captions_enabled", true))
		"speed_index":
			var cur: int = clampi(int(_mod_cfg.get("speed_index", 2)), 0, MOD_SPEEDS.size() - 1)
			_mod_cfg["speed_index"] = (cur + 1) % MOD_SPEEDS.size()
		_:
			return
	_save_mod_cfg()
	_show_toast("调制已保存：" + _mod_label_for(key) + " → " + _mod_value_for(key))
	if _route.name == "cinema" and _active_cinema != null and is_instance_valid(_active_cinema):
		if key == "auto_next":
			_active_cinema.set_flow_mode(bool(_mod_cfg.get("auto_next", true)))
		elif key == "captions_enabled":
			if bool(_active_cinema.is_captions_enabled()) != bool(_mod_cfg.get("captions_enabled", true)):
				_active_cinema.toggle_captions()
		elif key == "speed_index":
			var target: int = clampi(int(_mod_cfg.get("speed_index", 2)), 0, MOD_SPEEDS.size() - 1)
			var guard: int = 0
			while guard < MOD_SPEEDS.size() and absf(_active_cinema.get_speed() - float(MOD_SPEEDS[target])) > 0.01:
				_active_cinema.cycle_speed()
				guard += 1
		_refresh_flow_status()
	if _route.name in ["mod", "assets"]:
		_refresh_page_preserve_scroll()

func _on_rescan_pack_pressed() -> void:
	_resolve_pack_tools(true)
	var msg: String = "重新扫描完成：" + _pack_pill_text()
	_show_toast(msg)
	if _route.name in ["mod", "assets", "flow"]:
		_refresh_page_preserve_scroll()

func _on_export_calibration_pressed() -> void:
	var path: String = _calibration_template_path()
	var dir: String = path.get_base_dir()
	if not path.begins_with("user://") and not path.begins_with("res://") and dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var cats: Array = []
	for cat in CAT_ORDER:
		var gs: Array = db.groups_for(cat)
		cats.append({"id": cat, "name": db.category_name(cat), "groups": gs.size(), "tasks": int(db.category_stats(cat).get("tasks", 0))})
	var clip_items: Array = []
	for c in db.clips:
		clip_items.append({"id": String(c.id), "title": String(c.get("title", "")), "region": String(c.get("region", "")), "chapter": String(c.get("chapter", ""))})
	var sample_tasks: Array = []
	for i in mini(12, db.tasks.size()):
		var t: Dictionary = db.tasks[i]
		sample_tasks.append({
			"id": String(t.get("id", "")),
			"title": String(t.get("title", "")),
			"cat": String(t.get("cat", "")),
			"group": String(t.get("group", "")),
			"line_count": int(t.get("count", 0))
		})
	var payload: Dictionary = {
		"schema": "xingqiong-story-calibration/1",
		"story_version": String(db.meta.get("version", "4.8.0")),
		"exported_at": Time.get_datetime_string_from_system(),
		"note": "修改顺序后可在后续校准流程中作为对照；本模板只含结构与指引，不含完整剧情文本。",
		"modulation": _mod_cfg.duplicate(true),
		"story_stats": db.stats.duplicate(true),
		"categories": cats,
		"clips": clip_items,
		"sample_tasks": sample_tasks,
		"archive_counts": _archive_catalog.get("counts", {})
	}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_show_toast("校准模板写入失败：" + path)
		return
	f.store_string(JSON.stringify(payload, "  "))
	f.close()
	_calibration_export_path = path
	_show_toast("校准模板已导出：" + path)
	if _route.name in ["mod", "assets"]:
		_refresh_page_preserve_scroll()

func _make_mod_setting_row(title_text: String, desc_text: String, key: String) -> Control:
	var row := PanelContainer.new()
	row.name = "ModSetting_" + key
	row.add_theme_stylebox_override("panel", ui.style(p.panel_deep, p.border_soft, 1, 13, 14, 10))
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := ui.hbox(12)
	row.add_child(h)
	var v := ui.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(ui.label(title_text, 14, p.text, "serif"))
	v.add_child(ui.label(desc_text, 11, p.muted, "sans"))
	var btn := ui.ghost_button(_mod_value_for(key), "", p, 12, "medium", p.gold, false, 38, "切换" + title_text)
	btn.name = "ModValue_" + key
	btn.custom_minimum_size.x = 76
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(_on_mod_toggle_pressed.bind(key))
	h.add_child(btn)
	return row

func _make_mod_package_card() -> Control:
	var panel := _glass_panel(24, 22)
	panel.name = "ModPackageCard"
	var v := ui.vbox(11)
	panel.add_child(v)
	v.add_child(ui.raw_label("ARCHIVE PACKAGE · 单一 7z 离线封装", 10, p.gold, "medium"))
	v.add_child(ui.label("全量星海，一卷封存", 28, p.text, "serif"))
	v.add_child(ui.label("779,020 个原始节点已完整导出。单个 7z 封装与 7zr 引擎放在体验馆同目录即可离线解包；素材库按需抽取，不占用额外空间。", 12, p.soft, "sans"))
	var pills := HFlowContainer.new()
	pills.add_theme_constant_override("h_separation", 8)
	pills.add_theme_constant_override("v_separation", 8)
	v.add_child(pills)
	if _pack_ready():
		pills.add_child(ui.pill("封装就绪", p.teal, p.panel_soft, p.border_soft, 11, "check"))
		pills.add_child(ui.pill(_fmt_size(_archive_size_bytes()), p.soft, p.panel_soft, p.border_soft, 11))
	else:
		pills.add_child(ui.pill(_pack_state_short(), p.gold, p.panel_soft, p.border_soft, 11))
	pills.add_child(ui.pill("归档节点 779,020", p.soft, p.panel_soft, p.border_soft, 11))
	pills.add_child(ui.pill("原始视频 570", p.soft, p.panel_soft, p.border_soft, 11))
	var fname: String = String(_archive_catalog.get("archive", {}).get("filename", ARCHIVE_FILENAME_FALLBACK))
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 5)
	v.add_child(lines)
	var arch_txt: String = _archive_path if _archive_path != "" else ("未检测到封装：" + fname)
	lines.add_child(ui.label("封装位置 · " + arch_txt, 11, p.soft, "sans"))
	var seven_txt: String = _seven_path if _seven_path != "" else "未检测到 7zr.exe（请与封装放在同一目录）"
	lines.add_child(ui.label("解包引擎 · " + seven_txt, 11, p.soft, "sans"))
	if _archive_catalog.has("archive"):
		lines.add_child(ui.label("封装规范 · " + String(_archive_catalog.archive.get("format", "7z / LZMA2 / solid")) + " · 原量约 166.2 GB · 节点 779,020（CAB 640,619 + resS 138,401）", 11, p.muted, "sans"))
	if _extract_status != "":
		lines.add_child(ui.label("解包状态 · " + _extract_status, 11, p.teal, "sans"))
	var btn_row := HFlowContainer.new()
	btn_row.add_theme_constant_override("h_separation", 8)
	btn_row.add_theme_constant_override("v_separation", 8)
	v.add_child(btn_row)
	var scan_btn := ui.ghost_button("重新扫描封装", "replay", p, 12, "medium", p.gold, false, 36, "重新检测同目录下的 7z 与 7zr.exe")
	scan_btn.name = "ModRescanButton"
	scan_btn.pressed.connect(_on_rescan_pack_pressed)
	btn_row.add_child(scan_btn)
	var assets_btn := ui.secondary_button("去素材库按需解包", "book", p)
	assets_btn.name = "ModGoAssetsButton"
	assets_btn.pressed.connect(_go_home)
	btn_row.add_child(assets_btn)
	return panel

func _make_mod_control_card() -> Control:
	var panel := _glass_panel(24, 22)
	panel.name = "ModControlCard"
	var v := ui.vbox(10)
	panel.add_child(v)
	v.add_child(ui.raw_label("FLOW MODULATION · 流程调制台", 10, p.gold, "medium"))
	v.add_child(ui.label("调校你的全流程放映", 26, p.text, "serif"))
	v.add_child(ui.label("以下参数即时写入本地调制配置，并作用于「全流程体验馆」「调制放映台」与素材解包。", 12, p.soft, "sans"))
	v.add_child(_make_mod_setting_row("自动续播", "一段终了自动切入下一段；终点停下，不循环。", "auto_next"))
	v.add_child(_make_mod_setting_row("默认显示字幕", "有官方字幕的 6 段过场自动叠加时间轴字幕。", "captions_enabled"))
	v.add_child(_make_mod_setting_row("默认放映倍速", "在 0.5× 至 2× 之间循环切换，可在放映中继续用 Y 键快调。", "speed_index"))
	var watch_title: String = "尚未开始"
	if db.clip_by_id.has(String(store.data.last_clip)):
		watch_title = String(db.clip_by_id[String(store.data.last_clip)].get("title", "尚未开始"))
	v.add_child(ui.label("上次放映 · " + watch_title + " · 本地记录已看 %d / %d 段" % [store.data.watched.size(), db.clips.size()], 11, p.muted, "sans"))
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 10)
	actions.add_theme_constant_override("v_separation", 10)
	v.add_child(actions)
	var cinema_btn := ui.primary_button("打开调制放映台", "play", p)
	cinema_btn.name = "ModOpenCinemaButton"
	cinema_btn.pressed.connect(_open_mod_cinema)
	actions.add_child(cinema_btn)
	var flow_btn := ui.secondary_button("开始全流程连播", "cinema", p)
	flow_btn.name = "ModStartFlowButton"
	flow_btn.pressed.connect(_on_flow_start_pressed.bind("all"))
	actions.add_child(flow_btn)
	var back_btn := ui.ghost_button("返回体验馆", "back", p, 12, "medium", p.soft, false, 38, "")
	back_btn.pressed.connect(_go_flow)
	actions.add_child(back_btn)
	return panel

func _make_mod_calibration_card() -> Control:
	var panel := _glass_panel(24, 20)
	panel.name = "ModCalibrationCard"
	var v := ui.vbox(10)
	panel.add_child(v)
	var head := ui.hbox(12)
	v.add_child(head)
	var title_box := ui.vbox(4)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_box)
	title_box.add_child(ui.raw_label("STORY CALIBRATION · 剧情校准", 10, p.gold, "medium"))
	title_box.add_child(ui.label("把剧情错乱留在可追踪的模板里", 24, p.text, "serif"))
	title_box.add_child(ui.label("校准不是改写原文。模板会记录当前八卷分类、过场顺序、样例任务与调制参数，便于后续比对阅读顺序、缺失段落与重复段落。", 12, p.soft, "sans"))
	title_box.add_child(ui.label("本机数据 · %d 篇故事 · %s 段对白 · %d 段过场 · 存档：已看 %d、收藏 %d" % [int(db.stats.get("tasks", 0)), _fmt_num(int(db.stats.get("lines", 0))), db.clips.size(), store.data.watched.size(), store.data.favorites.size()], 11, p.muted, "sans"))
	if _calibration_export_path != "":
		title_box.add_child(ui.label("最近导出 · " + _calibration_export_path, 11, p.teal, "sans"))
	var btn_col := ui.vbox(8)
	btn_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(btn_col)
	var export_btn := ui.secondary_button("导出校准模板 JSON", "copy", p)
	export_btn.name = "ModExportCalibrationButton"
	export_btn.pressed.connect(_on_export_calibration_pressed)
	btn_col.add_child(export_btn)
	return panel

func _render_page_mod(options: Dictionary) -> void:
	_prepare_page_scroll(float(options.get("preserve_scroll", 0.0)))
	_page.name = "ModPage"
	_resolve_pack_tools()
	_page.add_child(ui.label("档案馆   /   调制模式", 11, p.muted, "sans"))
	var head := ui.vbox(8)
	_page.add_child(head)
	head.add_child(ui.raw_label("MODULATION MODE · 全量离线体验馆调制台", 10, p.gold, "medium"))
	var title_l := ui.label("调制模式", 44 if _layout_mode == "mobile" else 50, p.text, "serif")
	title_l.add_theme_constant_override("line_spacing", -2)
	head.add_child(title_l)
	head.add_child(ui.label("这里不改写游戏原始文件，只调校体验馆的放映与解包：封装核验、自动续播、官方字幕、倍速、按需解包与剧情校准模板。", 13, p.soft, "sans"))
	var pills := HFlowContainer.new()
	pills.add_theme_constant_override("h_separation", 8)
	pills.add_theme_constant_override("v_separation", 8)
	head.add_child(pills)
	pills.add_child(_stat_pill(_pack_pill_text()))
	pills.add_child(_stat_pill("自动续播 · " + _mod_value_for("auto_next")))
	pills.add_child(_stat_pill("默认字幕 · " + _mod_value_for("captions_enabled")))
	pills.add_child(_stat_pill("默认倍速 · " + _mod_value_for("speed_index")))
	pills.add_child(_stat_pill("封装内置 570 视频"))

	if _layout_mode == "desktop":
		var split := ui.hbox(18)
		split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_page.add_child(split)
		var left := _make_mod_package_card()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		split.add_child(left)
		var right := _make_mod_control_card()
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		split.add_child(right)
	else:
		_page.add_child(_make_mod_control_card())
		_page.add_child(_make_mod_package_card())
	_page.add_child(_make_mod_calibration_card())

	# 封装目录约定：让人知道全量 7z 里面是什么
	var dir_head := ui.vbox(5)
	_page.add_child(dir_head)
	dir_head.add_child(ui.raw_label("INSIDE THE ARCHIVE · 封装内有什么", 10, p.gold, "medium"))
	dir_head.add_child(ui.label("全量导出与整理规则", 26, p.text, "serif"))
	dir_head.add_child(ui.label("封装沿用 本地导出目录 的全量导出目录；任何文件夹都可在解包后按索引回查来源。", 12, p.muted, "sans"))
	var dirs_grid := GridContainer.new()
	dirs_grid.columns = 4 if _layout_mode == "desktop" else (2 if _layout_mode == "tablet" else 1)
	dirs_grid.add_theme_constant_override("h_separation", 12)
	dirs_grid.add_theme_constant_override("v_separation", 12)
	dirs_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(dirs_grid)
	var dirs: Array = [
		["00_manifest", "清单与索引", "资产地图、CAB/resS 节点索引、容器对照、导出摘要与校准报告。"],
		["01_decrypted", "解包原始资源", "640,619 个 CAB 节点与 138,401 个 resS 节点，保留来源路径与偏移。"],
		["02_tree_index", "目录树索引", "按目录与源 .block 归档的节点清单，方便快速定位资源归属。"],
		["05_original_media", "原始媒体文件", "本机 4.8.0 的 USM 视频、音频、Plugins、il2cpp_data 等 1,538 个散文件。"]
	]
	for item in dirs:
		var card := _glass_panel(18, 15)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cv := ui.vbox(6)
		card.add_child(cv)
		cv.add_child(ui.raw_label(String(item[0]), 10, p.gold, "medium"))
		cv.add_child(ui.label(String(item[1]), 19, p.text, "serif"))
		cv.add_child(ui.label(String(item[2]), 11, p.muted, "sans"))
		dirs_grid.add_child(card)

func _filtered_archive_videos() -> Array:
	var videos: Array = _archive_catalog.get("videos", [])
	var out: Array = []
	var q: String = _assets_query.strip_edges().to_lower()
	for item in videos:
		if not (item is Dictionary):
			continue
		var v: Dictionary = item
		if _assets_group != "all" and String(v.get("group", "top")) != _assets_group:
			continue
		if q != "":
			var hay: String = (String(v.get("name", "")) + " " + String(v.get("inner", ""))).to_lower()
			if hay.find(q) < 0:
				continue
		out.append(v)
	return out

func _on_assets_group_pressed(group_key: String) -> void:
	if group_key != "top" and group_key != "guide" and group_key != "all":
		return
	_assets_group = group_key
	_assets_page = 0
	_refresh_page_preserve_scroll()

func _on_assets_search_submitted(query_text: String) -> void:
	_assets_query = query_text.strip_edges()
	_assets_page = 0
	_refresh_page_preserve_scroll()

func _assets_reset_filters() -> void:
	_assets_group = "top"
	_assets_query = ""
	_assets_page = 0
	_refresh_page_preserve_scroll()

func _on_assets_page_pressed(delta: int) -> void:
	var total: int = _filtered_archive_videos().size()
	var pages: int = maxi(1, int((total + ARCHIVE_VIDEOS_PAGE_SIZE - 1) / ARCHIVE_VIDEOS_PAGE_SIZE))
	_assets_page = clampi(_assets_page + delta, 0, pages - 1)
	_refresh_page_preserve_scroll()

func _copy_archive_name(video_name: String) -> void:
	DisplayServer.clipboard_set(video_name)
	_show_toast("已复制文件名：" + video_name)

func _on_extract_video_pressed(video_name: String, inner_path: String) -> void:
	if _extract_pid >= 0:
		_show_toast("上一项素材仍在解包中，请稍候。")
		return
	_resolve_pack_tools()
	if not _pack_ready():
		_show_toast("未检测到本地媒体封装或所需组件。")
		return
	var exports_dir: String = _archive_path.get_base_dir().path_join("exports")
	if not DirAccess.dir_exists_absolute(exports_dir):
		var mk: Error = DirAccess.make_dir_recursive_absolute(exports_dir)
		if mk != OK:
			_show_toast("无法创建解包目录：" + exports_dir)
			return
	var args := PackedStringArray(["e", _archive_path, inner_path, "-o" + exports_dir, "-y", "-bso0", "-bsp0"])
	var pid: int = OS.create_process(_seven_path, args, false)
	if pid <= 0:
		_show_toast("无法启动 7zr.exe，请检查文件是否完整。")
		return
	_extract_pid = pid
	_extract_pending = {"name": video_name, "inner": inner_path, "out": exports_dir}
	_extract_status = "正在按需解包 · " + video_name
	_show_toast("开始按需解包：" + video_name)
	_refresh_page_preserve_scroll()

func _make_archive_video_card(video: Dictionary) -> Control:
	var vname: String = String(video.get("name", ""))
	var group: String = String(video.get("group", "top"))
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", ui.style(p.card, p.border, 1, 16, 16, 14))
	var v := ui.vbox(8)
	card.add_child(v)
	var top := ui.hbox(8)
	v.add_child(top)
	var group_text: String = "Guide · 教程短片" if group == "guide" else "Windows · 过场与短片"
	top.add_child(ui.pill(group_text, p.gold if group == "top" else p.teal, p.panel_soft, p.border_soft, 10))
	top.add_child(ui.spacer())
	top.add_child(ui.raw_label(_fmt_size(int(video.get("size", 0))), 10, p.muted, "medium"))
	v.add_child(ui.label(vname.get_basename(), 18, p.text, "serif"))
	var inner: String = String(video.get("inner", ""))
	var shown: String = inner.replace("05_original_media\\Star Rail Game\\StarRail_Data\\StreamingAssets\\", "")
	var path_l := ui.label(shown, 10, p.muted, "sans")
	path_l.tooltip_text = inner
	v.add_child(path_l)
	var in_progress: bool = _extract_pid >= 0 and String(_extract_pending.get("name", "")) == vname
	var actions := ui.hbox(6)
	v.add_child(actions)
	var extract_btn := ui.ghost_button("解包中…" if in_progress else "按需解包", "replay" if in_progress else "arrow_up_right", p, 12, "medium", p.gold, false, 36, "从全量 7z 中解出此视频到 exports/")
	extract_btn.disabled = (not _pack_ready()) or _extract_pid >= 0
	extract_btn.pressed.connect(_on_extract_video_pressed.bind(vname, inner))
	actions.add_child(extract_btn)
	var copy_btn := ui.ghost_button("复制名", "copy", p, 11, "medium", p.soft, false, 36, "复制原始文件名")
	copy_btn.pressed.connect(_copy_archive_name.bind(vname))
	actions.add_child(copy_btn)
	return card

func _render_page_assets(options: Dictionary) -> void:
	_prepare_page_scroll(float(options.get("preserve_scroll", 0.0)))
	_page.name = "AssetsPage"
	_resolve_pack_tools()
	var compact: bool = _layout_mode != "desktop"
	_page.add_child(ui.label("档案馆   /   全量素材库", 11, p.muted, "sans"))
	var head := ui.vbox(8)
	_page.add_child(head)
	head.add_child(ui.raw_label("ARCHIVE MATERIALS · 4.8.0 本机原始视频目录", 10, p.gold, "medium"))
	var title_l := ui.label("全量素材库", 44 if _layout_mode == "mobile" else 50, p.text, "serif")
	title_l.add_theme_constant_override("line_spacing", -2)
	head.add_child(title_l)
	head.add_child(ui.label("封装内共有 570 个原始视频：Windows 顶层 411 个、Guide 分目录 159 个。按原始文件名查找，点击「按需解包」即可从全量 7z 单独取出到 exports/，无需等待整包解压。", 13, p.soft, "sans"))
	var stats := HFlowContainer.new()
	stats.add_theme_constant_override("h_separation", 8)
	stats.add_theme_constant_override("v_separation", 8)
	head.add_child(stats)
	stats.add_child(_stat_pill(_pack_pill_text()))
	stats.add_child(_stat_pill("顶层 411 · Guide 159 · 合计 570"))
	stats.add_child(_stat_pill("索引来自本机 4.8.0 全量封装"))
	stats.add_child(_stat_pill("按需解包 · 不占双份空间"))

	if not _pack_ready():
		var warn := PanelContainer.new()
		warn.add_theme_stylebox_override("panel", ui.style(p.panel_deep, p.border_hi, 1, 14, 16, 12))
		var wrow := ui.hbox(12)
		warn.add_child(wrow)
		var wtext := ui.vbox(3)
		wtext.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wrow.add_child(wtext)
		wtext.add_child(ui.raw_label("封装待置入", 12, p.gold, "medium"))
		wtext.add_child(ui.label("把 media_archive.7z 与 7zr.exe 放到体验馆同目录，再到调制模式或此处重新扫描；未置入前可先浏览全部 570 个素材目录。", 12, p.soft, "sans"))
		var rescan := ui.ghost_button("重新扫描", "replay", p, 12, "medium", p.gold, false, 36, "")
		rescan.pressed.connect(_on_rescan_pack_pressed)
		wrow.add_child(rescan)
		_page.add_child(warn)
	if _extract_status != "":
		var status_panel := PanelContainer.new()
		status_panel.add_theme_stylebox_override("panel", ui.style(p.panel_deep, p.border_soft, 1, 12, 14, 10))
		status_panel.add_child(ui.label(_extract_status, 12, p.teal, "medium"))
		_page.add_child(status_panel)

	var filter_panel := PanelContainer.new()
	filter_panel.name = "AssetsFilterPanel"
	filter_panel.add_theme_stylebox_override("panel", ui.style(p.card, p.border, 1, 16, 18, 16))
	_page.add_child(filter_panel)
	var fv := ui.vbox(12)
	filter_panel.add_child(fv)
	var search_wrap: BoxContainer = ui.vbox(8) if compact else ui.hbox(8)
	fv.add_child(search_wrap)
	var le := LineEdit.new()
	le.name = "AssetSearchInput"
	le.placeholder_text = "搜索视频名称或路径（如 Act720、Guide、Chap01、Trailblazer）"
	le.text = _assets_query
	le.clear_button_enabled = true
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_archive_search_input(le)
	le.text_submitted.connect(_on_assets_search_submitted)
	_assets_search_input = le
	search_wrap.add_child(le)
	var search_btn := ui.secondary_button("检索", "search", p)
	search_btn.name = "AssetSearchButton"
	search_btn.pressed.connect(func() -> void: _on_assets_search_submitted(le.text))
	search_wrap.add_child(search_btn)
	if _assets_query != "":
		var clear_btn := ui.ghost_button("清除", "close", p, 12, "medium", p.soft, false, 38, "清除搜索词")
		clear_btn.pressed.connect(_on_assets_search_submitted.bind(""))
		search_wrap.add_child(clear_btn)
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 8)
	fv.add_child(chips)
	var top_n: int = int(_archive_catalog.get("counts", {}).get("videos_top", 411))
	var guide_n: int = int(_archive_catalog.get("counts", {}).get("videos_guide", 159))
	var all_n: int = int(_archive_catalog.get("counts", {}).get("videos_total", 570))
	chips.add_child(_filter_chip("Windows 顶层 · %d" % top_n, _assets_group == "top", _on_assets_group_pressed.bind("top")))
	chips.add_child(_filter_chip("Guide 分目录 · %d" % guide_n, _assets_group == "guide", _on_assets_group_pressed.bind("guide")))
	chips.add_child(_filter_chip("全部 · %d" % all_n, _assets_group == "all", _on_assets_group_pressed.bind("all")))
	var hint_text: String = "按原始名称/路径匹配"
	if _assets_query != "":
		hint_text = "当前关键词：「%s」 · 共命中 %d 个" % [_assets_query, _filtered_archive_videos().size()]
	chips.add_child(ui.raw_label(hint_text, 11, p.muted, "medium"))

	var filtered: Array = _filtered_archive_videos()
	var total: int = filtered.size()
	var pages: int = maxi(1, int((total + ARCHIVE_VIDEOS_PAGE_SIZE - 1) / ARCHIVE_VIDEOS_PAGE_SIZE))
	_assets_page = clampi(_assets_page, 0, pages - 1)
	var start_idx: int = _assets_page * ARCHIVE_VIDEOS_PAGE_SIZE
	var end_idx: int = mini(start_idx + ARCHIVE_VIDEOS_PAGE_SIZE, total)
	var list_head := ui.hbox(8)
	_page.add_child(list_head)
	var list_title: String = "素材列表" if total > 0 else "素材列表 · 无结果"
	list_head.add_child(ui.label(list_title, 22, p.text, "serif"))
	list_head.add_child(ui.spacer())
	if total > 0:
		list_head.add_child(ui.raw_label("第 %d–%d 项 / 共 %d 项 · 第 %d / %d 页" % [start_idx + 1, end_idx, total, _assets_page + 1, pages], 11, p.muted, "medium"))
	if total == 0:
		var empty := _glass_panel(22, 22)
		var ev := ui.vbox(8)
		empty.add_child(ev)
		ev.add_child(ui.raw_label("NO MATCH · 未找到匹配素材", 10, p.gold, "medium"))
		ev.add_child(ui.label("没有与当前关键词/分组匹配的原始视频。", 20, p.text, "serif"))
		ev.add_child(ui.label("试试更短的关键词，如 Act、Guide、Trailblazer；或回到 Windows 顶层分组重新浏览。", 12, p.muted, "sans"))
		var reset_btn := ui.secondary_button("清空筛选", "replay", p)
		reset_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		reset_btn.pressed.connect(_assets_reset_filters)
		ev.add_child(reset_btn)
		_page.add_child(empty)
	else:
		var grid := GridContainer.new()
		grid.name = "AssetsGrid"
		grid.columns = 3 if _layout_mode == "desktop" else (2 if _layout_mode == "tablet" else 1)
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_page.add_child(grid)
		for i in range(start_idx, end_idx):
			grid.add_child(_make_archive_video_card(filtered[i]))
		var pager := HFlowContainer.new()
		pager.name = "AssetsPager"
		pager.alignment = FlowContainer.ALIGNMENT_CENTER
		pager.add_theme_constant_override("h_separation", 10)
		pager.add_theme_constant_override("v_separation", 8)
		_page.add_child(pager)
		var prev_btn := ui.ghost_button("上一页", "chevron_left", p, 12, "medium", p.soft, false, 38, "")
		prev_btn.disabled = _assets_page <= 0
		prev_btn.pressed.connect(_on_assets_page_pressed.bind(-1))
		pager.add_child(prev_btn)
		var page_pill := ui.pill("第 %d / %d 页" % [_assets_page + 1, pages], p.soft, p.panel_soft, p.border, 11)
		page_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pager.add_child(page_pill)
		var next_btn := ui.ghost_button("下一页", "chevron_right", p, 12, "medium", p.soft, false, 38, "")
		next_btn.disabled = _assets_page >= pages - 1
		next_btn.pressed.connect(_on_assets_page_pressed.bind(1))
		pager.add_child(next_btn)

# ─────────────────────────────── 调试 / 自动化辅助 ───────────────────────────────

func get_route() -> Dictionary:
	return _route.duplicate(true)

func get_active_reader() -> Node:
	return _active_reader

func get_active_cinema() -> Node:
	return _active_cinema

func get_page() -> VBoxContainer:
	return _page

func get_search_input() -> LineEdit:
	return _search_input

func get_story_db() -> RefCounted:
	return db

func get_store() -> RefCounted:
	return store

func go_reader_for_test(task_id: String) -> void:
	_open_task(task_id, 0, {"name": "home"}, false)

func go_cinema_for_test(clip_id: String) -> void:
	_go_cinema(clip_id)

func go_category_for_test(cat: String) -> void:
	_go_category(cat)

func go_search_for_test(q: String) -> void:
	_navigate({"name": "search", "q": q}, {})

# ─────────────────────────────── 全流程 / 外置章节影库辅助 ───────────────────────────────

const EXT_PAGE_SIZE := 16

func _load_flow_cues() -> void:
	_flow_regions_meta = {}
	_flow_cues = {}
	var path: String = "res://data/flow_cues.json"
	if not FileAccess.file_exists(path):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		return
	for r in parsed.get("regions", []):
		if r is Dictionary:
			_flow_regions_meta[String(r.get("key", ""))] = r
	var grouped: Dictionary = {}
	for cid in parsed.get("cues", {}).keys():
		var c = parsed["cues"][cid]
		if not (c is Dictionary):
			continue
		var tk: String = String(c.get("task", ""))
		if not grouped.has(tk):
			grouped[tk] = []
		grouped[tk].append({"clip": String(cid), "after_line": int(c.get("after_line", 0)), "region": String(c.get("region", ""))})
	for tk in grouped.keys():
		var arr: Array = grouped[tk]
		arr.sort_custom(func(a, b): return int(a.get("after_line", 0)) < int(b.get("after_line", 0)))
	_flow_cues = grouped

func _app_settings_path() -> String:
	var ep: String = OS.get_environment("XINGQIONG_APP_SETTINGS")
	return ep if ep != "" else "user://app_settings.json"

func _load_app_settings() -> void:
	_app_settings = {}
	var path: String = _app_settings_path()
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			_app_settings = parsed

func _save_app_settings() -> void:
	var path: String = _app_settings_path()
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(_app_settings, "\t"))

func _resolve_library_root() -> void:
	var candidates: Array = []
	var env_root: String = OS.get_environment("XINGQIONG_LIBRARY_ROOT").strip_edges()
	if env_root != "":
		candidates.append(env_root)
	var saved: String = String(_app_settings.get("library_root", "")).strip_edges()
	if saved != "":
		candidates.append(saved)
	var default_root: String = OS.get_user_data_dir().path_join("media_library")
	candidates.append(default_root)
	var chosen: String = ""
	for c in candidates:
		var cn: String = String(c).replace("\\", "/")
		if DirAccess.dir_exists_absolute(cn):
			chosen = cn
			break
	if chosen == "":
		chosen = default_root
	_library_root = chosen
	_ffmpeg_path = _find_ffmpeg()

func _find_ffmpeg() -> String:
	var candidates: Array = []
	var e: String = OS.get_environment("XINGQIONG_FFMPEG").strip_edges()
	if e != "":
		candidates.append(e)
	candidates.append(_library_root.path_join("tools/ffmpeg.exe"))
	candidates.append(_library_root.path_join("ffmpeg.exe"))
	candidates.append(OS.get_executable_path().get_base_dir().path_join("tools/ffmpeg.exe"))
	candidates.append(OS.get_executable_path().get_base_dir().path_join("ffmpeg.exe"))
	for c in candidates:
		if FileAccess.file_exists(String(c)):
			return String(c)
	return ""

func _load_external_catalog() -> void:
	_external_items = []
	_ext_review_items = []
	_external_regions = []
	_ext_thumb_cache = {}
	_ext_page = 0
	var path: String = "res://data/external_cg.json"
	if not FileAccess.file_exists(path):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		_external_items = parsed.get("items", [])
		_external_regions = parsed.get("regions", [])
	var mr_path: String = "res://data/manual_review.json"
	if FileAccess.file_exists(mr_path):
		var mr = JSON.parse_string(FileAccess.get_file_as_string(mr_path))
		if mr is Dictionary:
			_ext_review_items = mr.get("items", [])

func _file_len(path: String) -> int:
	if not FileAccess.file_exists(path):
		return 0
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return 0
	var n: int = f.get_length()
	f.close()
	return n

func _external_source_abs(item: Dictionary) -> String:
	return _library_root.path_join(String(item.get("rel", "")))

func _external_masked_abs(item: Dictionary) -> String:
	return _library_root.path_join("sanitized/library").path_join(String(item.get("id", "")) + ".mp4")

func _external_thumb_abs(item: Dictionary) -> String:
	return _library_root.path_join("sanitized/thumbs").path_join(String(item.get("id", "")) + ".jpg")

func _external_is_masked(item: Dictionary) -> bool:
	return _file_len(_external_masked_abs(item)) > 500000

func _external_thumb(item: Dictionary) -> Texture2D:
	var id: String = String(item.get("id", ""))
	if not _ext_thumb_cache.has(id):
		var tex: Texture2D = null
		var p: String = _external_thumb_abs(item)
		if FileAccess.file_exists(p):
			var img = Image.load_from_file(p)
			if img != null:
				tex = ImageTexture.create_from_image(img)
		_ext_thumb_cache[id] = tex
	var got = _ext_thumb_cache.get(id)
	return got if got is Texture2D else null

func _version_parts(v: String) -> Array:
	var out: Array = []
	for x in v.split("."):
		out.append(int(x) if x.is_valid_int() else 0)
	return out

func _external_version_less(a: String, b: String) -> bool:
	var pa: Array = _version_parts(a)
	var pb: Array = _version_parts(b)
	for i in range(max(pa.size(), pb.size())):
		var va: int = int(pa[i]) if i < pa.size() else 0
		var vb: int = int(pb[i]) if i < pb.size() else 0
		if va != vb:
			return va < vb
	return a < b

func _external_version_list() -> Array:
	var seen: Dictionary = {}
	for it in _external_items:
		seen[String(it.get("version", ""))] = true
	var out: Array = seen.keys()
	out.sort_custom(_external_version_less)
	return out

func _external_filtered() -> Array:
	var out: Array = []
	var q: String = _ext_query_for_filter()
	for it in _external_items:
		if _ext_region != "all" and String(it.get("region", "")) != _ext_region:
			continue
		if _ext_version != "all" and String(it.get("version", "")) != _ext_version:
			continue
		if q != "":
			var hay: String = (String(it.get("title", "")) + " " + String(it.get("version", "")) + " " + String(it.get("region", "")) + " " + String(it.get("chapter", "")) + " " + String(it.get("rel", ""))).to_lower()
			if not hay.contains(q):
				continue
		out.append(it)
	return out

func _ext_query_for_filter() -> String:
	if _ext_search_input != null and is_instance_valid(_ext_search_input):
		return _ext_search_input.text.strip_edges().to_lower()
	return ""

func _switch_cinema_tab(tab: String) -> void:
	_cinema_tab = tab
	_ext_page = 0
	_refresh_page_preserve_scroll()

func _ext_chip(text: String, active: bool, cb: Callable) -> Button:
	var b: Button = ui.primary_button(text, "", p) if active else ui.secondary_button(text, "", p)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(cb)
	return b

func _on_ext_region_filter(region_key: String) -> void:
	_ext_region = region_key
	_ext_page = 0
	_refresh_page_preserve_scroll()

func _on_ext_version_filter(version_key: String) -> void:
	_ext_version = version_key
	_ext_page = 0
	_refresh_page_preserve_scroll()

func _on_ext_search_submitted(_q: String = "") -> void:
	_ext_page = 0
	_refresh_page_preserve_scroll()

func _on_ext_clear_search() -> void:
	_ext_page = 0
	_refresh_page_preserve_scroll()

func _on_ext_page_step(delta: int) -> void:
	_ext_page = max(0, _ext_page + delta)
	_refresh_page_preserve_scroll()

func _render_external_gallery() -> void:
	var total: int = _external_items.size()
	var masked_n: int = 0
	for it in _external_items:
		if _external_is_masked(it):
			masked_n += 1

	var intro := _glass_panel(18, 18)
	_page.add_child(intro)
	var intro_row: BoxContainer = ui.vbox(12) if _layout_mode != "desktop" else ui.hbox(20)
	intro.add_child(intro_row)
	var tv := ui.vbox(7)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intro_row.add_child(tv)
	tv.add_child(ui.raw_label("LOCAL CINEMA LIBRARY · 外置章节影库", 10, p.gold, "medium"))
	tv.add_child(ui.label("按世界与章节归档的本地影视频库", 24, p.text, "serif"))
	tv.add_child(ui.label("外置影库当前可播放 %d 段本地 MP4；首次播放时在片源目录下生成 720p 去除左下角叠字的离线副本，再交由系统播放器打开。" % total, 12, p.soft, "sans"))
	tv.add_child(ui.label("提醒：外置条目来自本地影库，自动流程只做水印遮罩与离线拷贝，不做多段动画拆条或内容剪裁；疑似合辑/异常 %d 条已暂移出，请按片源目录的 外部片源说明.md 人工处理。" % _ext_review_items.size(), 11, p.gold, "sans"))
	var pills := HFlowContainer.new()
	pills.add_theme_constant_override("h_separation", 8)
	pills.add_theme_constant_override("v_separation", 6)
	tv.add_child(pills)
	pills.add_child(_stat_pill("外置影库 %d 段" % total))
	pills.add_child(_stat_pill("本机馆藏内嵌 %d 段" % db.clips.size()))
	pills.add_child(_stat_pill("已准备离线副本 %d 段" % masked_n))
	if _ext_review_items.size() > 0:
		pills.add_child(_stat_pill("待人工处理 %d 条" % _ext_review_items.size()))
	var rv := ui.vbox(6)
	rv.size_flags_horizontal = Control.SIZE_SHRINK_END if _layout_mode == "desktop" else Control.SIZE_EXPAND_FILL
	rv.custom_minimum_size.x = 0 if _layout_mode != "desktop" else 320
	intro_row.add_child(rv)
	rv.add_child(ui.raw_label("LOCAL LIBRARY · 本地资源位置", 10, p.gold, "medium"))
	rv.add_child(ui.label("影库目录", 17, p.text, "serif"))
	var root_l := ui.label(_library_root, 12, p.off if p.has("off") else p.muted, "mono")
	root_l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	rv.add_child(root_l)
	var ff_l := ui.label("离线转码组件：" + ("已就绪" if _ffmpeg_path != "" else "未找到"), 11, p.teal if _ffmpeg_path != "" else p.gold, "sans")
	rv.add_child(ff_l)
	var rights_l := ui.label("所有影像与图片均为本地离线资源，仅限个人学习与赏析；版权归原权利方所有。", 11, p.faint, "sans")
	rv.add_child(rights_l)

	var filter_panel := _glass_panel(16, 16)
	_page.add_child(filter_panel)
	var fv := ui.vbox(10)
	filter_panel.add_child(fv)
	var srow := ui.hbox(8)
	fv.add_child(srow)
	_ext_search_input = LineEdit.new()
	_ext_search_input.name = "ExternalSearchInput"
	_ext_search_input.placeholder_text = "搜索标题 / 版本 / 世界 / 章节，如：4.3、黄泉、云骑武斗…"
	_ext_search_input.text = _ext_query_for_filter()
	_ext_search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ext_search_input.custom_minimum_size.y = 44
	_ext_search_input.clear_button_enabled = true
	_ext_search_input.add_theme_font_size_override("font_size", 13)
	_ext_search_input.add_theme_stylebox_override("normal", ui.style(p.panel_deep, p.border_soft, 1, 10, 14, 10))
	_ext_search_input.add_theme_stylebox_override("focus", ui.style(p.panel_deep, p.gold, 1, 10, 14, 10))
	_ext_search_input.add_theme_color_override("font_color", p.text)
	_ext_search_input.add_theme_color_override("font_placeholder_color", p.muted)
	_ext_search_input.add_theme_color_override("caret_color", p.gold)
	_ext_search_input.text_changed.connect(func(_t): _ext_page = 0; call_deferred("_refresh_page_preserve_scroll"))
	_ext_search_input.text_submitted.connect(_on_ext_search_submitted)
	srow.add_child(_ext_search_input)
	if _layout_mode == "mobile":
		var search_btn := ui.primary_button("搜索", "search", p)
		search_btn.pressed.connect(_on_ext_search_submitted)
		srow.add_child(search_btn)
	var clear_btn := ui.secondary_button("重置", "", p)
	clear_btn.name = "ExternalFilterReset"
	clear_btn.pressed.connect(_on_ext_reset_filters)
	srow.add_child(clear_btn)
	fv.add_child(ui.raw_label("WORLD · 世界", 10, p.gold, "medium"))
	var rchips := HFlowContainer.new()
	rchips.add_theme_constant_override("h_separation", 7)
	rchips.add_theme_constant_override("v_separation", 7)
	fv.add_child(rchips)
	rchips.add_child(_ext_chip("全部世界 · %d" % total, _ext_region == "all", _on_ext_region_filter.bind("all")))
	for reg in _external_regions:
		var cnt: int = 0
		for it in _external_items:
			if String(it.get("region", "")) == String(reg):
				cnt += 1
		rchips.add_child(_ext_chip("%s · %d" % [String(reg), cnt], _ext_region == String(reg), _on_ext_region_filter.bind(String(reg))))
	fv.add_child(ui.raw_label("VERSION · 版本", 10, p.gold, "medium"))
	var vchips := HFlowContainer.new()
	vchips.add_theme_constant_override("h_separation", 6)
	vchips.add_theme_constant_override("v_separation", 6)
	fv.add_child(vchips)
	vchips.add_child(_ext_chip("全部版本", _ext_version == "all", _on_ext_version_filter.bind("all")))
	for ver in _external_version_list():
		var vc: int = 0
		for it in _external_items:
			if String(it.get("version", "")) == String(ver):
				vc += 1
		vchips.add_child(_ext_chip("%s · %d" % [String(ver), vc], _ext_version == String(ver), _on_ext_version_filter.bind(String(ver))))
	var filtered: Array = _external_filtered()
	var pages: int = max(1, int(ceil(float(filtered.size()) / float(EXT_PAGE_SIZE))))
	_ext_page = clampi(_ext_page, 0, pages - 1)
	fv.add_child(ui.raw_label("当前筛选：" + ("全部外置影库" if (_ext_region == "all" and _ext_version == "all" and _ext_query_for_filter() == "") else "%s · %s%s" % [_ext_region if _ext_region != "all" else "全部世界", _ext_version if _ext_version != "all" else "全部版本", (" · 关键词「%s」" % _ext_search_input.text.strip_edges()) if _ext_search_input != null and _ext_search_input.text.strip_edges() != "" else ""]) + "，共 %d 段" % filtered.size(), 11, p.muted, "sans"))

	var section_head := ui.hbox(10)
	_page.add_child(section_head)
	var sh_l := ui.label("章节影库", 24, p.text, "serif")
	sh_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	section_head.add_child(sh_l)
	var start_i: int = _ext_page * EXT_PAGE_SIZE
	var end_i: int = min(filtered.size(), start_i + EXT_PAGE_SIZE)
	section_head.add_child(ui.raw_label("第 %d–%d 段 / 共 %d 段 · 第 %d / %d 页" % [start_i + 1 if filtered.size() > 0 else 0, end_i, filtered.size(), _ext_page + 1, pages], 11, p.muted, "medium"))
	if filtered.is_empty():
		var empty := _glass_panel(24, 28)
		_page.add_child(empty)
		empty.add_child(ui.label("没有匹配的影库条目。可以切换世界或版本标签，或点击「重置」。", 14, p.muted, "sans"))
	else:
		var grid := GridContainer.new()
		grid.name = "ExternalGalleryGrid"
		grid.columns = 4 if _layout_mode == "desktop" else (2 if _layout_mode == "tablet" else 1)
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 14)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_page.add_child(grid)
		for i in range(start_i, end_i):
			grid.add_child(_make_external_cg_card(filtered[i]))
	var pager := HBoxContainer.new()
	pager.alignment = BoxContainer.ALIGNMENT_CENTER
	pager.add_theme_constant_override("separation", 10)
	_page.add_child(pager)
	var prev_btn := ui.secondary_button("上一页", "chevron_left", p)
	prev_btn.disabled = _ext_page <= 0
	prev_btn.pressed.connect(_on_ext_page_step.bind(-1))
	pager.add_child(prev_btn)
	pager.add_child(ui.raw_label("%d / %d" % [_ext_page + 1, pages], 12, p.muted, "medium"))
	var next_btn := ui.secondary_button("下一页", "chevron_right", p)
	next_btn.disabled = _ext_page >= pages - 1
	next_btn.pressed.connect(_on_ext_page_step.bind(1))
	pager.add_child(next_btn)
	if _ext_status != "":
		var st := _glass_panel(12, 12)
		_page.add_child(st)
		st.add_child(ui.label(_ext_status, 12, p.soft, "sans"))

func _on_ext_reset_filters() -> void:
	_ext_region = "all"
	_ext_version = "all"
	_ext_page = 0
	_refresh_page_preserve_scroll()

func _make_external_cg_card(item: Dictionary) -> PanelContainer:
	var card := _glass_panel(12, 12)
	card.name = "ExternalCard_" + String(item.get("id", ""))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := ui.vbox(8)
	card.add_child(v)
	var thumb: Texture2D = _external_thumb(item)
	if thumb != null:
		var tr := TextureRect.new()
		tr.texture = thumb
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.custom_minimum_size = Vector2(0, 118)
		tr.clip_contents = true
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(tr)
	else:
		var ph := PanelContainer.new()
		ph.custom_minimum_size = Vector2(0, 118)
		ph.add_theme_stylebox_override("panel", ui.style(p.panel_deep, p.border_soft, 1, 10, 8, 8))
		var ph_l := ui.label("影库预览 · 首次播放后生成缩略图", 11, p.muted, "sans")
		ph_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ph_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ph.add_child(ph_l)
		v.add_child(ph)
	var meta := HFlowContainer.new()
	meta.add_theme_constant_override("h_separation", 6)
	meta.add_theme_constant_override("v_separation", 4)
	v.add_child(meta)
	meta.add_child(ui.pill("v" + String(item.get("version", "")), p.gold, p.panel_deep, p.border_soft, 10))
	meta.add_child(ui.pill(String(item.get("region", "")), p.teal, p.panel_deep, p.border_soft, 10))
	var title_l := ui.label(String(item.get("title", "")), 17, p.text, "serif")
	v.add_child(title_l)
	var chapter: String = String(item.get("chapter", ""))
	if chapter != "":
		v.add_child(ui.label(chapter, 11, p.muted, "sans"))
	var state_row := ui.hbox(8)
	v.add_child(state_row)
	var state_text: String = "首次播放将生成离线副本"
	if _external_is_masked(item):
		state_text = "已准备离线副本"
	var st_l := ui.raw_label(state_text, 10, p.teal if _external_is_masked(item) else p.muted, "medium")
	st_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	state_row.add_child(st_l)
	var size_l := ui.raw_label(str(item.get("size_mb", "0")) + " MB", 10, p.faint, "sans")
	state_row.add_child(size_l)
	var playing_now: bool = _ext_sanitize_pid >= 0 and String(_ext_sanitize_item.get("id", "")) == String(item.get("id", ""))
	var play_btn := ui.primary_button("正在准备…" if playing_now else "播放", "play", p)
	play_btn.name = "ExtPlay_" + String(item.get("id", ""))
	play_btn.disabled = playing_now
	play_btn.pressed.connect(_on_external_play_pressed.bind(item))
	v.add_child(play_btn)
	return card

func _on_external_play_pressed(item: Dictionary) -> void:
	if _ext_sanitize_pid >= 0:
		_show_toast("正在准备另一段离线副本，请稍候片刻。")
		return
	if _external_is_masked(item):
		if _open_external_output(item):
			_ext_status = "已打开离线副本：" + String(item.get("title", ""))
			_show_toast("系统播放器已打开：" + String(item.get("title", "")))
		else:
			_ext_status = "无法调用系统播放器打开该文件。"
			_show_toast(_ext_status)
		_refresh_page_preserve_scroll()
		return
	if not FileAccess.file_exists(_external_source_abs(item)):
		_ext_status = "未找到源视频文件：" + String(item.get("rel", ""))
		_show_toast(_ext_status)
		_refresh_page_preserve_scroll()
		return
	if _ffmpeg_path == "" or not FileAccess.file_exists(_ffmpeg_path):
		_ext_status = "缺少离线转码组件 ffmpeg.exe。请将它放入片源库的 tools/ffmpeg.exe。"
		_show_toast(_ext_status)
		_refresh_page_preserve_scroll()
		return
	_start_external_sanitize(item, "nvenc", true)

func _open_external_output(item: Dictionary) -> bool:
	var out: String = _external_masked_abs(item)
	if not FileAccess.file_exists(out):
		return false
	if OS.get_environment("XINGQIONG_NO_SHELL") == "1":
		return true
	var err: int = OS.shell_open(ProjectSettings.globalize_path(out))
	if err != OK:
		err = OS.shell_open(out)
	return err == OK

func _start_external_sanitize(item: Dictionary, engine: String, auto_open: bool) -> void:
	if _ext_sanitize_pid >= 0:
		return
	var out: String = _external_masked_abs(item)
	var tmp: String = out + ".part.mp4"
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(tmp)
	var vf: String = "scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2:color=black,drawbox=x=0:y=676:w=280:h=44:color=0x0b1220:t=fill,fps=30"
	var args: Array = ["-y", "-hide_banner", "-loglevel", "error", "-i", _external_source_abs(item), "-vf", vf]
	if engine == "nvenc":
		args.append_array(["-c:v", "h264_nvenc", "-preset", "p4", "-cq", "28", "-b:v", "0"])
	else:
		args.append_array(["-c:v", "libx264", "-preset", "veryfast", "-crf", "25"])
	args.append_array(["-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart", tmp])
	var pid: int = OS.create_process(_ffmpeg_path, PackedStringArray(args))
	if pid < 0:
		_ext_status = "无法启动离线转码组件。"
		_show_toast(_ext_status)
		return
	_ext_sanitize_pid = pid
	_ext_sanitize_engine = engine
	_ext_sanitize_item = item.duplicate(true)
	_ext_sanitize_out = out
	_ext_sanitize_auto_open = auto_open
	_ext_status = "正在准备《%s》的离线播放副本（首次需要几十秒，之后秒开）…" % String(item.get("title", ""))
	_refresh_page_preserve_scroll()

func _finish_external_sanitize() -> void:
	var item: Dictionary = _ext_sanitize_item.duplicate(true)
	var out: String = _ext_sanitize_out
	var tmp: String = out + ".part.mp4"
	var engine: String = _ext_sanitize_engine
	var auto_open: bool = _ext_sanitize_auto_open
	_ext_sanitize_pid = -1
	_ext_sanitize_item = {}
	_ext_sanitize_out = ""
	if FileAccess.file_exists(tmp) and _file_len(tmp) > 500000:
		if FileAccess.file_exists(out):
			DirAccess.remove_absolute(out)
		DirAccess.rename_absolute(tmp, out)
	if _external_is_masked(item):
		_ext_status = "离线副本已就绪：" + String(item.get("title", ""))
		_show_toast("离线副本已就绪：" + String(item.get("title", "")))
		if String(_route.get("name", "")) == "cinema":
			_refresh_page_preserve_scroll()
		if auto_open:
			_open_external_output(item)
		return
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(tmp)
	if engine == "nvenc":
		_start_external_sanitize(item, "libx264", auto_open)
		return
	_ext_status = "生成离线副本失败。请确认源视频完整，或稍后重试。"
	_show_toast(_ext_status)
	if String(_route.get("name", "")) == "cinema":
		_refresh_page_preserve_scroll()

# ─────────────────────────────── 星轨书库 ───────────────────────────────

func _current_scroll() -> float:
	if _page_scroll != null and is_instance_valid(_page_scroll):
		return float(_page_scroll.scroll_vertical)
	return 0.0

func _book_cover_texture(book: Dictionary) -> Texture2D:
	var path: String = String(book.get("cover", ""))
	if path == "":
		return null
	if _book_cover_cache.has(path):
		return _book_cover_cache[path]
	if not ResourceLoader.exists(path):
		_book_cover_cache[path] = null
		return null
	var tex: Texture2D = load(path) as Texture2D
	_book_cover_cache[path] = tex
	return tex

func _book_cover_panel(book: Dictionary, w: float, h: float, radius: int = 10) -> PanelContainer:
	var wrap := PanelContainer.new()
	wrap.custom_minimum_size = Vector2(w, h)
	wrap.clip_contents = true
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_theme_stylebox_override("panel", ui.style(p.panel_deep, p.border_soft, 1, radius, 0, 0))
	var tex: Texture2D = _book_cover_texture(book)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		wrap.add_child(tr)
	else:
		var c := CenterContainer.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(c)
		c.add_child(ui.icon_rect("book", 26, p.gold))
	return wrap

func _html_piece(text: String) -> String:
	return text.replace("[", "[lb]")

func _highlight_bb(text: String, q: String) -> String:
	var needle: String = q.strip_edges().to_lower()
	if needle == "":
		return _html_piece(text)
	var low: String = text.to_lower()
	var out: String = ""
	var pos: int = 0
	var hits: int = 0
	while hits < 6:
		var idx: int = low.find(needle, pos)
		if idx < 0:
			break
		out += _html_piece(text.substr(pos, idx - pos))
		out += "[color=#%s][b]%s[/b][/color]" % [p.gold.to_html(false), _html_piece(text.substr(idx, needle.length()))]
		pos = idx + needle.length()
		hits += 1
	out += _html_piece(text.substr(pos))
	return out

func _short_text(text: String, limit: int = 54) -> String:
	var s: String = text.replace("\n", " ").strip_edges()
	if s.length() <= limit:
		return s
	return s.substr(0, limit) + "…"

func _add_home_books_banner() -> void:
	if book_db == null or book_db.books.is_empty():
		return
	var card := PanelContainer.new()
	card.name = "BooksHomeBanner"
	card.add_theme_stylebox_override("panel", ui.style(p.card, p.border, 1, 20, 22, 20))
	_page.add_child(card)
	var compact: bool = _layout_mode == "mobile"
	var row: BoxContainer = ui.vbox(14) if compact else ui.hbox(20)
	card.add_child(row)
	var icon_wrap := PanelContainer.new()
	icon_wrap.custom_minimum_size = Vector2(58, 58)
	icon_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_wrap.add_theme_stylebox_override("panel", ui.style(p.panel_deep, p.border, 1, 16, 0, 0))
	var icc := CenterContainer.new()
	icon_wrap.add_child(icc)
	icc.add_child(ui.icon_rect("book", 25, p.gold))
	row.add_child(icon_wrap)
	var v := ui.vbox(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	v.add_child(ui.raw_label("STAR RAIL LIBRARY · 跨站典藏", 10, p.gold, "medium"))
	v.add_child(ui.label("星轨书库 · 把群星写下的书页也收进来", 22, p.text, "serif"))
	var bs: Dictionary = book_db.stats
	v.add_child(ui.label("收录 离线图库 %d 册典籍，共 %d 卷、%s 字；横跨空间站、雅利洛、仙舟、匹诺康尼、翁法罗斯与二相乐园，含 %d 幅内嵌插图。全量离线可读，支持书名/正文检索与多卷阅读。" % [int(bs.get("books", 0)), int(bs.get("volumes", 0)), _fmt_num(int(bs.get("chars", 0))), int(bs.get("inline_images", 0))], 12, p.muted, "sans"))
	var btn := ui.primary_button("打开星轨书库", "book", p)
	btn.name = "OpenBooksHallButton"
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(_go_books)
	row.add_child(btn)

func _make_book_card(book: Dictionary, info: Dictionary) -> Control:
	var card := UiCardScene.new()
	card.name = "BookCard_" + String(book.get("id", ""))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.configure(ui.card_styles(p, p.card, 16, true))
	card.pressed.connect(_open_book.bind(String(book.get("id", "")), -1))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 13)
	margin.add_theme_constant_override("margin_bottom", 13)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margin)
	var h := ui.hbox(14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(h)
	h.add_child(_book_cover_panel(book, 76, 104, 8))
	var v := ui.vbox(5)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var kicker := "%s · %d 卷 · %s 字" % [String(book.get("world_name", "")), int(book.get("volume_count", 0)), _fmt_num(int(book_db.book_total_chars(book)))]
	if not (info.get("volumes", []) as Array).is_empty():
		kicker += " · 命中 %d 卷" % (info.volumes as Array).size()
	var kl := ui.raw_label(kicker, 10, p.gold, "medium")
	kl.clip_text = true
	kl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(kl)
	var tl := ui.label(String(book.get("title", "")), 17, p.text, "serif")
	tl.max_lines_visible = 2
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tl)
	var desc_text: String = String(book.get("desc", "")).strip_edges()
	if desc_text == "" or desc_text == "无":
		desc_text = "原站未提供简介，点击阅读全文。"
	var dl := ui.label(_short_text(desc_text, 56), 11, p.muted, "sans")
	dl.max_lines_visible = 2
	dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(dl)
	var foot := ui.hbox(6)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(foot)
	foot.add_child(ui.raw_label("打开书籍" if int(book.get("volume_count", 1)) > 1 else "阅读全文", 11, p.soft, "medium"))
	foot.add_child(ui.spacer())
	foot.add_child(ui.icon_rect("arrow_up_right", 15, p.gold))
	return card

func _render_page_books(options: Dictionary) -> void:
	_prepare_page_scroll(float(options.get("preserve_scroll", 0.0)))
	_page.name = "BooksPage"
	_page.add_child(ui.label("档案馆   /   星轨书库", 11, p.muted, "sans"))
	var head := ui.vbox(8)
	_page.add_child(head)
	head.add_child(ui.raw_label("STAR RAIL LIBRARY · 离线书籍馆", 10, p.gold, "medium"))
	head.add_child(ui.label("星轨书库", 40, p.text, "serif"))
	var bs: Dictionary = book_db.stats
	head.add_child(ui.label("从空间站的研究手记，到二相乐园的彩蛋与童话——这里把 离线图库收录的 %d 册书页一并装订：%d 卷、%s 字，离线可读、可检索。" % [int(bs.get("books", 0)), int(bs.get("volumes", 0)), _fmt_num(int(bs.get("chars", 0)))], 13, p.soft, "sans"))
	var pills := HFlowContainer.new()
	pills.add_theme_constant_override("h_separation", 8)
	pills.add_theme_constant_override("v_separation", 8)
	_page.add_child(pills)
	pills.add_child(ui.pill("藏书 %d 册" % int(bs.get("books", 0)), p.gold, p.panel_soft, p.border, 11))
	pills.add_child(ui.pill("分卷 %s 卷" % _fmt_num(int(bs.get("volumes", 0))), p.soft, p.panel_soft, p.border, 11))
	pills.add_child(ui.pill("全文 %s 字" % _fmt_num(int(bs.get("chars", 0))), p.soft, p.panel_soft, p.border, 11))
	pills.add_child(ui.pill("%d 个世界" % book_db.worlds.size(), p.soft, p.panel_soft, p.border, 11))
	pills.add_child(ui.pill("内嵌插图 %d 幅" % int(bs.get("inline_images", 0)), p.soft, p.panel_soft, p.border, 11))
	pills.add_child(ui.pill("个人离线阅览", p.teal, p.panel_soft, p.border, 11))

	var recent: Array = store.recent_books(3)
	if not recent.is_empty():
		var rcard := PanelContainer.new()
		rcard.add_theme_stylebox_override("panel", ui.style(p.card, p.border_soft, 1, 16, 18, 14))
		_page.add_child(rcard)
		var rrow := HFlowContainer.new()
		rrow.add_theme_constant_override("h_separation", 8)
		rrow.add_theme_constant_override("v_separation", 8)
		rcard.add_child(rrow)
		rrow.add_child(ui.raw_label("最近在读", 11, p.gold, "medium"))
		for item in recent:
			var rb: Dictionary = book_db.book(String(item.id))
			if rb.is_empty():
				continue
			var vin: int = clampi(int(item.volume), 0, maxi(0, (rb.get("volumes", []) as Array).size() - 1)) + 1
			rrow.add_child(_chip_button("《%s》· 第 %d 卷" % [String(rb.title), vin], _open_book.bind(String(item.id), int(item.volume))))

	var filter_card := PanelContainer.new()
	filter_card.add_theme_stylebox_override("panel", ui.style(p.card, p.border, 1, 18, 20, 18))
	_page.add_child(filter_card)
	var fv := ui.vbox(12)
	filter_card.add_child(fv)
	var srow := ui.hbox(8)
	fv.add_child(srow)
	_books_input = LineEdit.new()
	_books_input.name = "BooksSearchInput"
	_books_input.placeholder_text = "搜索书名、卷名或书中的句子…"
	_books_input.text = _books_query
	_books_input.clear_button_enabled = true
	_books_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_books_input.custom_minimum_size = Vector2(120, 38)
	_books_input.add_theme_font_override("font", ui.sans)
	_books_input.add_theme_font_size_override("font_size", 13)
	_books_input.add_theme_color_override("font_color", p.text)
	_books_input.add_theme_color_override("font_placeholder_color", p.muted)
	_books_input.add_theme_color_override("caret_color", p.gold)
	_books_input.add_theme_icon_override("clear", ui.icon("close"))
	_books_input.add_theme_stylebox_override("normal", ui.style(p.input_bg, p.border, 1, 14, 14, 8))
	_books_input.add_theme_stylebox_override("focus", ui.style(p.input_bg, p.gold, 1, 14, 14, 8))
	_books_input.text_submitted.connect(_on_books_search_submitted)
	srow.add_child(_books_input)
	var sbtn := ui.primary_button("检索", "search", p)
	sbtn.name = "BooksSearchButton"
	sbtn.pressed.connect(_on_books_search_pressed)
	srow.add_child(sbtn)
	if _books_query != "":
		var clr := ui.ghost_button("清除", "", p, 12, "medium", p.soft, false, 36, "清除检索")
		clr.pressed.connect(_on_books_search_clear)
		srow.add_child(clr)
	var wrow := HFlowContainer.new()
	wrow.add_theme_constant_override("h_separation", 8)
	wrow.add_theme_constant_override("v_separation", 8)
	fv.add_child(wrow)
	wrow.add_child(ui.raw_label("世界", 11, p.gold, "medium"))
	wrow.add_child(_book_world_chip("all", "全部 · %d" % book_db.books.size()))
	for w in book_db.worlds:
		wrow.add_child(_book_world_chip(String(w.id), "%s · %d" % [String(w.name), int(w.count)]))
	var hint_text: String = "整册检索会匹配书名、简介、卷名与卷内正文；也可以只点世界筛选。"
	if _books_query != "":
		hint_text = "已检索「%s」：匹配书名、简介、卷名与卷内正文。" % _books_query
	fv.add_child(ui.label(hint_text, 11, p.muted, "sans"))

	var results: Array = book_db.search_books(_books_query, _books_world)
	var total: int = results.size()
	var pages: int = maxi(1, int(ceil(float(total) / float(BOOKS_PAGE_SIZE))))
	_books_page = clampi(_books_page, 0, pages - 1)
	var slice_start: int = _books_page * BOOKS_PAGE_SIZE
	var page_items: Array = results.slice(slice_start, mini(slice_start + BOOKS_PAGE_SIZE, total))
	var list_head := ui.hbox(8)
	_page.add_child(list_head)
	var res_title: String = "全部藏书" if _books_world == "all" else book_db.world_name(_books_world) + " 藏书"
	if _books_query != "":
		res_title = "检索「%s」" % _books_query
	list_head.add_child(ui.label(res_title, 24, p.text, "serif"))
	list_head.add_child(ui.spacer())
	list_head.add_child(ui.raw_label("%d 册 · 共 %d 页" % [total, pages] if total > 0 else "共 0 册", 11, p.muted, "sans"))
	if page_items.is_empty():
		var empty := PanelContainer.new()
		empty.add_theme_stylebox_override("panel", ui.style(p.card, p.border_soft, 1, 18, 26, 30))
		_page.add_child(empty)
		var ev := ui.vbox(10)
		empty.add_child(ev)
		var el := ui.label("没有找到匹配的书籍。", 20, p.text, "serif")
		el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ev.add_child(el)
		var el2 := ui.label("换个更短的关键词，或切回「全部」世界。", 12, p.muted, "sans")
		el2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ev.add_child(el2)
		var ew := CenterContainer.new()
		ev.add_child(ew)
		var eb := ui.secondary_button("清空筛选", "book", p)
		eb.pressed.connect(_on_books_search_clear)
		ew.add_child(eb)
		return
	var grid := GridContainer.new()
	grid.name = "BooksGrid"
	grid.columns = 3 if _layout_mode == "desktop" else (2 if _layout_mode == "tablet" else 1)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(grid)
	for item in page_items:
		grid.add_child(_make_book_card(item.book, item))
	if pages > 1:
		var pager := HFlowContainer.new()
		pager.alignment = FlowContainer.ALIGNMENT_CENTER
		pager.add_theme_constant_override("h_separation", 8)
		pager.add_theme_constant_override("v_separation", 8)
		_page.add_child(pager)
		var prev := ui.secondary_button("上一页", "chevron_left", p)
		prev.name = "BooksPrevPage"
		prev.disabled = _books_page <= 0
		prev.pressed.connect(_on_books_page_delta.bind(-1))
		pager.add_child(prev)
		pager.add_child(ui.pill("第 %d / %d 页" % [_books_page + 1, pages], p.soft, p.panel_soft, p.border, 11))
		var nxt := ui.secondary_button("下一页", "chevron_right", p)
		nxt.name = "BooksNextPage"
		nxt.disabled = _books_page >= pages - 1
		nxt.pressed.connect(_on_books_page_delta.bind(1))
		pager.add_child(nxt)

func _book_world_chip(world: String, label: String) -> Button:
	var active: bool = _books_world == world
	var b := Button.new()
	b.text = label
	b.name = "BooksWorld_" + world
	ui.style_button(b,
		ui.style(p.gold if active else p.panel_soft, p.gold if active else p.border, 1, 18, 12, 7),
		ui.style(p.gold_hi if active else p.panel_hi, p.gold_hi if active else p.border_hi, 1, 18, 12, 7),
		ui.style(p.gold_deep if active else p.panel_deep, p.gold_hi if active else p.border_hi, 1, 18, 12, 7),
		p.on_gold if active else p.soft, 12, "medium", "", 14, HORIZONTAL_ALIGNMENT_CENTER,
		ui.style(p.panel_soft, p.gold_hi, 2, 18, 12, 7))
	b.pressed.connect(_on_books_world_pressed.bind(world))
	return b

func _on_books_search_submitted(text: String) -> void:
	_books_query = text.strip_edges()
	_books_page = 0
	_render_route({})

func _on_books_search_pressed() -> void:
	_on_books_search_submitted(_books_input.text if _books_input != null else "")

func _on_books_search_clear() -> void:
	_books_query = ""
	_books_page = 0
	_render_route({})

func _on_books_world_pressed(world: String) -> void:
	_books_world = world
	_books_page = 0
	_render_route({})

func _on_books_page_delta(delta: int) -> void:
	_books_page += delta
	_render_route({})

func _make_book_search_card(book: Dictionary, q: String, volume_index: int, snippet_text: String) -> Control:
	var card := UiCardScene.new()
	card.name = "BookSearchCard_" + String(book.get("id", ""))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.configure(ui.card_styles(p, p.card, 14, false))
	card.pressed.connect(_open_book.bind(String(book.get("id", "")), volume_index))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margin)
	var h := ui.hbox(12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(h)
	h.add_child(_book_cover_panel(book, 44, 60, 6))
	var v := ui.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var kicker := "%s · %d 卷" % [String(book.get("world_name", "")), int(book.get("volume_count", 0))]
	if volume_index >= 0:
		var vols_arr: Array = book.get("volumes", [])
		var vname: String = ""
		if volume_index < vols_arr.size():
			vname = String(vols_arr[volume_index].get("title", ""))
		kicker = "第 %d 卷 · %s" % [volume_index + 1, vname]
	var kl := ui.raw_label(kicker, 10, p.gold, "medium")
	kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(kl)
	var tl := ui.label(String(book.get("title", "")), 16, p.text, "serif")
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tl)
	if volume_index >= 0 and snippet_text != "":
		var sn := ui.rich(_highlight_bb(snippet_text, q), 12, p.soft, "sans")
		v.add_child(sn)
	else:
		var dl := ui.label(_short_text(String(book.get("desc", "")), 68), 11, p.muted, "sans")
		dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(dl)
	h.add_child(ui.icon_rect("arrow_up_right", 16, p.gold))
	return card

func _book_font_delta(delta: float) -> void:
	store.data.font_scale = clampf(snappedf(float(store.data.font_scale) + delta, 0.1), 0.8, 1.4)
	store.save()
	_render_route({"preserve_scroll": _current_scroll()})

func _copy_book_volume(plain: String) -> void:
	DisplayServer.clipboard_set(plain)
	_show_toast("已复制本卷正文")

func _make_book_volume_chip(book_id: String, idx: int, label: String, active: bool) -> Button:
	var b := Button.new()
	b.name = "BookVolumeChip_%d" % idx
	b.text = label
	ui.style_button(b,
		ui.style(p.gold if active else p.panel_soft, p.gold if active else p.border, 1, 16, 12, 7),
		ui.style(p.gold_hi if active else p.panel_hi, p.gold_hi if active else p.border_hi, 1, 16, 12, 7),
		ui.style(p.gold_deep if active else p.panel_deep, p.gold_hi if active else p.border_hi, 1, 16, 12, 7),
		p.on_gold if active else p.soft, 12, "medium", "", 14, HORIZONTAL_ALIGNMENT_CENTER,
		ui.style(p.panel_soft, p.gold_hi, 2, 16, 12, 7))
	b.pressed.connect(_open_book.bind(book_id, idx))
	return b

func _render_page_book_reader(options: Dictionary) -> void:
	_prepare_page_scroll(float(options.get("preserve_scroll", 0.0)))
	_page.name = "BookReaderPage"
	var bid: String = String(_route.get("book_id", ""))
	var book: Dictionary = book_db.book(bid) if book_db != null else {}
	if book.is_empty():
		_page.add_child(ui.label("未找到这本书。", 24, p.text, "serif"))
		var rb0 := ui.secondary_button("返回星轨书库", "chevron_left", p)
		rb0.pressed.connect(_go_books.bind("", "all", false))
		_page.add_child(rb0)
		return
	var vols: Array = book.get("volumes", [])
	var v_idx: int = clampi(int(_route.get("volume", 0)), 0, maxi(0, vols.size() - 1))
	_route["volume"] = v_idx
	var vol: Dictionary = vols[v_idx] if vols.size() > 0 else {}
	var compact: bool = _layout_mode == "mobile"
	_page.add_child(ui.label("档案馆   /   星轨书库   /   " + String(book.get("world_name", "")), 11, p.muted, "sans"))
	var tools := HFlowContainer.new()
	tools.add_theme_constant_override("h_separation", 8)
	tools.add_theme_constant_override("v_separation", 8)
	_page.add_child(tools)
	var back := ui.secondary_button("返回书库", "chevron_left", p)
	back.name = "BookBackButton"
	back.pressed.connect(_go_books.bind("", "all", false))
	tools.add_child(back)
	var top_btn := ui.ghost_button("回到顶部", "arrow_up_right", p, 12, "medium", p.soft, false, 36, "回到顶部")
	top_btn.pressed.connect(func(): if _page_scroll != null: _page_scroll.scroll_vertical = 0)
	tools.add_child(top_btn)
	var fdown := ui.ghost_button("A−", "", p, 13, "medium", p.soft, false, 34, "缩小书页字号")
	fdown.name = "BookFontDown"
	fdown.pressed.connect(_book_font_delta.bind(-0.1))
	tools.add_child(fdown)
	tools.add_child(ui.raw_label("字号 %d%%" % int(round(float(store.data.font_scale) * 100.0)), 12, p.soft, "medium"))
	var fup := ui.ghost_button("A+", "", p, 13, "medium", p.soft, false, 34, "放大书页字号")
	fup.name = "BookFontUp"
	fup.pressed.connect(_book_font_delta.bind(0.1))
	tools.add_child(fup)

	var hero := PanelContainer.new()
	hero.add_theme_stylebox_override("panel", ui.style(p.card, p.border, 1, 22, 24 if not compact else 18, 22 if not compact else 18))
	_page.add_child(hero)
	var hero_row: BoxContainer = ui.vbox(16) if compact else ui.hbox(22)
	hero.add_child(hero_row)
	hero_row.add_child(_book_cover_panel(book, 96 if not compact else 78, 132 if not compact else 108, 10))
	var hv := ui.vbox(8)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_row.add_child(hv)
	hv.add_child(ui.raw_label("STAR RAIL LIBRARY · %s" % String(book.get("world_name", "")), 10, p.gold, "medium"))
	hv.add_child(ui.label(String(book.get("title", "")), 32 if not compact else 26, p.text, "serif"))
	var meta_text: String = "%d 卷 · 本卷 %s 字 · 全书 %s 字 · 来源 离线图库" % [vols.size(), _fmt_num(int(vol.get("chars", 0))), _fmt_num(book_db.book_total_chars(book))]
	hv.add_child(ui.label(meta_text, 11, p.muted, "sans"))
	var book_desc: String = String(book.get("desc", "")).strip_edges()
	if book_desc != "" and book_desc != "无":
		hv.add_child(ui.label(book_desc, 13, p.soft, "sans"))

	if vols.size() > 1:
		var chips := HFlowContainer.new()
		chips.add_theme_constant_override("h_separation", 8)
		chips.add_theme_constant_override("v_separation", 8)
		_page.add_child(chips)
		chips.add_child(ui.raw_label("卷目", 11, p.gold, "medium"))
		for i in vols.size():
			var vv: Dictionary = vols[i]
			var vt: String = String(vv.get("title", ""))
			var vl: String = String(vv.get("local_title", "")).strip_edges()
			var short_vt: String = vl if vl != "" and (vt == vl or vt.contains(vl)) else vt
			var lbl: String = "%d · %s" % [i + 1, short_vt]
			chips.add_child(_make_book_volume_chip(bid, i, lbl, i == v_idx))

	var paper := PanelContainer.new()
	paper.name = "BookPaper"
	paper.add_theme_stylebox_override("panel", ui.style(p.panel, p.border, 1, 20, 30 if not compact else 18, 34 if not compact else 22))
	_page.add_child(paper)
	var pv := ui.vbox(14)
	paper.add_child(pv)
	var vtitle: String = String(vol.get("title", ""))
	var vlocal: String = String(vol.get("local_title", ""))
	var head_title: String = vtitle
	if vlocal != "" and vlocal != vtitle and not vtitle.contains(vlocal):
		head_title = vtitle + " · " + vlocal
	pv.add_child(ui.label(head_title, 21 if not compact else 18, p.gold, "serif"))
	pv.add_child(ui.divider(p.border_soft, 1))
	var rtl := RichTextLabel.new()
	rtl.name = "BookContentText"
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.selection_enabled = true
	rtl.context_menu_enabled = true
	rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rtl.custom_minimum_size = Vector2(20, 30)
	var body_size: int = int(round(16.0 * float(store.data.font_scale)))
	rtl.add_theme_font_override("normal_font", ui.get_font("sans"))
	rtl.add_theme_font_override("bold_font", ui.get_font("bold"))
	rtl.add_theme_font_override("italics_font", ui.get_font("sans"))
	rtl.add_theme_font_size_override("normal_font_size", body_size)
	rtl.add_theme_font_size_override("bold_font_size", body_size)
	rtl.add_theme_font_size_override("italics_font_size", body_size)
	rtl.add_theme_color_override("default_color", p.text)
	rtl.add_theme_color_override("selection_color", Color(p.gold.r, p.gold.g, p.gold.b, 0.28))
	rtl.add_theme_constant_override("line_separation", 8)
	rtl.mouse_filter = Control.MOUSE_FILTER_STOP
	rtl.text = String(vol.get("content", ""))
	pv.add_child(rtl)
	pv.add_child(ui.divider(p.border_soft, 1))
	var foot := HFlowContainer.new()
	foot.add_theme_constant_override("h_separation", 8)
	foot.add_theme_constant_override("v_separation", 8)
	pv.add_child(foot)
	foot.add_child(ui.raw_label("第 %d / %d 卷 · %s 字" % [v_idx + 1, vols.size(), _fmt_num(int(vol.get("chars", 0)))], 11, p.muted, "sans"))
	foot.add_child(ui.spacer())
	var copy_btn := ui.ghost_button("复制本卷文本", "copy", p, 12, "medium", p.soft, false, 34, "复制纯文本")
	copy_btn.pressed.connect(_copy_book_volume.bind(String(vol.get("plain", ""))))
	foot.add_child(copy_btn)

	var nav := HFlowContainer.new()
	nav.alignment = FlowContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("h_separation", 10)
	nav.add_theme_constant_override("v_separation", 8)
	_page.add_child(nav)
	var prev := ui.secondary_button("上一卷", "chevron_left", p)
	prev.name = "BookPrevVolume"
	prev.disabled = v_idx <= 0
	prev.pressed.connect(_open_book.bind(bid, v_idx - 1))
	nav.add_child(prev)
	var mid := ui.secondary_button("返回星轨书库", "book", p)
	mid.pressed.connect(_go_books.bind("", "all", false))
	nav.add_child(mid)
	var nxt := ui.secondary_button("下一卷", "chevron_right", p)
	nxt.name = "BookNextVolume"
	nxt.disabled = v_idx >= vols.size() - 1
	nxt.pressed.connect(_open_book.bind(bid, v_idx + 1))
	nav.add_child(nxt)
