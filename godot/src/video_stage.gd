extends Control
## 按 16:9 自动撑开高度的片场容器。

@export var aspect_ratio: float = 16.0 / 9.0

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		var w: float = size.x
		if w > 32.0:
			var h: int = int(round(w / aspect_ratio))
			if int(custom_minimum_size.y) != h:
				custom_minimum_size.y = h
