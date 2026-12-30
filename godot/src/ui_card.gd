extends PanelContainer
## 可点击、可聚焦的卡片面板。子控件请设为 IGNORE 鼠标，避免抢占点击。

signal pressed
var _normal: StyleBox
var _hover: StyleBox
var _pressed: StyleBox
var _focus: StyleBox
var _hovering: bool = false
var _mouse_down: bool = false
var _focused: bool = false

func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_on_mouse_enter)
	mouse_exited.connect(_on_mouse_exit)
	focus_entered.connect(_on_focus_enter)
	focus_exited.connect(_on_focus_exit)

func configure(styles: Dictionary) -> void:
	_normal = styles.get("normal")
	_hover = styles.get("hover")
	_pressed = styles.get("pressed")
	_focus = styles.get("focus")
	_apply_style()

func _apply_style() -> void:
	var s: StyleBox = _normal
	if _focused and _focus != null:
		s = _focus
	elif _mouse_down and _pressed != null:
		s = _pressed
	elif _hovering and _hover != null:
		s = _hover
	if s != null:
		add_theme_stylebox_override("panel", s)

func _on_mouse_enter() -> void:
	_hovering = true
	_apply_style()

func _on_mouse_exit() -> void:
	_hovering = false
	if not _mouse_down:
		_apply_style()

func _on_focus_enter() -> void:
	_focused = true
	_apply_style()

func _on_focus_exit() -> void:
	_focused = false
	_mouse_down = false
	_apply_style()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_mouse_down = true
				_apply_style()
				accept_event()
			elif _mouse_down:
				_mouse_down = false
				_apply_style()
				pressed.emit()
				accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and (key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER or key.keycode == KEY_SPACE):
			pressed.emit()
			accept_event()
