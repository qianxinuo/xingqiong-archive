extends GridContainer
## 根据自身宽度自动选择列数的网格。

@export var min_column_width: float = 280.0
@export var max_columns: int = 3
@export var gap_h: int = 16
@export var gap_v: int = 16

func _ready() -> void:
	add_theme_constant_override("h_separation", gap_h)
	add_theme_constant_override("v_separation", gap_v)
	resized.connect(_update_columns)
	_update_columns()

func _update_columns() -> void:
	var cols: int = clampi(int(size.x / maxf(1.0, min_column_width)), 1, max_columns)
	if columns != cols:
		columns = cols
