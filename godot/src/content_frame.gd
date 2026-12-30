extends MarginContainer
## 内容居中容器：超宽时限制正文宽度，窄窗口保留最小边距。

@export var max_content_width: float = 1140.0
@export var min_side_margin: float = 28.0

func _ready() -> void:
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	var avail: float = size.x
	var side: float = maxf(min_side_margin, (avail - max_content_width) * 0.5)
	add_theme_constant_override("margin_left", int(side))
	add_theme_constant_override("margin_right", int(side))
