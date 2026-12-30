extends Control
## 星海背景：暗色渐变、暖色柔光、星轨弧线与缓慢明灭的星尘。

var p: Dictionary = {}
var _grad: GradientTexture2D
var _glow_warm: GradientTexture2D
var _glow_cool: GradientTexture2D
var _stars: Array = []
var _time: float = 0.0
var _redraw_acc: float = 0.0

func setup(pal: Dictionary) -> void:
	p = pal
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grad = _make_linear(PackedColorArray([p.grad_center, p.grad_mid, p.grad_edge]))
	_glow_warm = _make_radial(0.34 if p.light else 0.16, p.gold)
	_glow_cool = _make_radial(0.26 if p.light else 0.12, p.teal)
	var rng := RandomNumberGenerator.new()
	rng.seed = 48048
	_stars.clear()
	var count: int = 48 if p.light else 118
	for i in count:
		_stars.append({
			"x": rng.randf(), "y": rng.randf(),
			"r": rng.randf_range(0.55, 1.55) if not p.light else rng.randf_range(0.5, 1.1),
			"phase": rng.randf_range(0.0, TAU), "speed": rng.randf_range(0.35, 1.25),
			"alpha": rng.randf_range(0.18, 0.52) if not p.light else rng.randf_range(0.10, 0.28)
		})
	set_process(true)
	queue_redraw()

func _make_linear(colors: PackedColorArray) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = colors
	var t := GradientTexture2D.new()
	t.width = 8
	t.height = 256
	t.fill = GradientTexture2D.FILL_LINEAR
	t.fill_from = Vector2(0.0, 0.0)
	t.fill_to = Vector2(0.0, 1.0)
	t.gradient = g
	return t

func _make_radial(alpha: float, tint: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([
		Color(tint.r, tint.g, tint.b, alpha),
		Color(tint.r, tint.g, tint.b, alpha * 0.42),
		Color(tint.r, tint.g, tint.b, 0.0)
	])
	var t := GradientTexture2D.new()
	t.width = 256
	t.height = 256
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.gradient = g
	return t

func _process(delta: float) -> void:
	_time += delta
	_redraw_acc += delta
	if _redraw_acc >= 0.12:
		_redraw_acc = 0.0
		queue_redraw()

func _draw() -> void:
	if p.is_empty() or size.x < 2.0:
		return
	draw_texture_rect(_grad, Rect2(Vector2.ZERO, size), false)
	# 右上暖光与左上冷光
	var gr: float = size.x * 0.42
	draw_texture_rect(_glow_warm, Rect2(Vector2(size.x * 0.82 - gr, size.y * 0.12 - gr), Vector2(gr * 2.0, gr * 2.0)), false)
	draw_texture_rect(_glow_cool, Rect2(Vector2(size.x * 0.22 - gr, size.y * 0.55 - gr), Vector2(gr * 2.0, gr * 2.0)), false)
	# 星轨弧线
	var c := Vector2(size.x * 0.83, size.y * 0.26)
	var ring_col: Color = p.ring
	for i in 3:
		var r: float = 126.0 + i * 54.0
		draw_arc(c, r, -2.7, 1.0, 96, Color(ring_col.r, ring_col.g, ring_col.b, ring_col.a * (1.0 - i * 0.18)), 1.2, true)
		var angle: float = -1.6 + i * 0.72
		var pt: Vector2 = c + Vector2(cos(angle), sin(angle)) * r
		draw_circle(pt, 2.6 if i == 0 else 1.8, Color(p.gold.r, p.gold.g, p.gold.b, 0.55 if p.light else 0.7))
	# 星尘 / 纸屑
	for s in _stars:
		var tw: float = 0.62 + 0.38 * sin(_time * float(s.speed) + float(s.phase))
		var col: Color = p.star
		col.a = float(s.alpha) * tw
		var pos := Vector2(float(s.x) * size.x, float(s.y) * size.y)
		draw_circle(pos, float(s.r), col)
		if not p.light and float(s.r) > 1.34:
			draw_line(pos - Vector2(2.6, 0), pos + Vector2(2.6, 0), Color(col.r, col.g, col.b, col.a * 0.5), 0.8, true)
			draw_line(pos - Vector2(0, 2.6), pos + Vector2(0, 2.6), Color(col.r, col.g, col.b, col.a * 0.5), 0.8, true)
