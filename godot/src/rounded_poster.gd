extends TextureRect
## 圆角海报：用片元着色器裁出圆角，避免额外遮罩节点。

@export var corner_radius: float = 18.0
var _mat: ShaderMaterial

func _ready() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mouse_filter = Control.MOUSE_FILTER_STOP
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://src/rounded_rect.gdshader")
	material = _mat
	_mat.set_shader_parameter("radius", corner_radius)
	resized.connect(_sync_size)
	call_deferred("_sync_size")

func _sync_size() -> void:
	if _mat != null:
		_mat.set_shader_parameter("rect_size", size)
