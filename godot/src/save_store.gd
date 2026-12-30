extends RefCounted
## 本地进度：主题、阅读身份、字号、收藏、阅读足迹、观影记录、星轨等级与徽章。
## 存储位置：user://xingqiong_save.json（可用环境变量 XINGQIONG_SAVE 覆盖，便于隔离测试）。

const LEVELS := [
	{"level": 1, "need": 0, "title": "见习记录官"},
	{"level": 2, "need": 80, "title": "星轨抄录员"},
	{"level": 3, "need": 220, "title": "巡星旅人"},
	{"level": 4, "need": 460, "title": "长卷阅览者"},
	{"level": 5, "need": 820, "title": "银幕收藏家"},
	{"level": 6, "need": 1300, "title": "群星叙事者"},
	{"level": 7, "need": 2000, "title": "星海档案官"},
]

var path: String = "user://xingqiong_save.json"
var data: Dictionary = {}
var save_enabled: bool = true

func _init() -> void:
	var override := OS.get_environment("XINGQIONG_SAVE")
	if override != "":
		path = override
	_defaults()

func _defaults() -> void:
	data = {
		"light": false, "heroine": true, "font_scale": 1.0,
		"favorites": [], "history": {}, "read": [], "watched": [],
		"xp": 0, "last_clip": "", "book_history": {}, "last_book": ""
	}

func load_save() -> void:
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(parsed) == TYPE_DICTIONARY:
			for key in data.keys():
				if not parsed.has(key):
					continue
				# JSON 里的数字统一解析为 float（包括 xp），需单独放行。
				if key == "xp" and (parsed[key] is float or parsed[key] is int):
					data[key] = parsed[key]
				elif typeof(parsed[key]) == typeof(data[key]):
					data[key] = parsed[key]
	# JSON 数字均为浮点，这里统一规整
	data.font_scale = clampf(float(data.font_scale), 0.8, 1.4)
	data.xp = int(data.xp)
	data.light = bool(data.light)
	data.heroine = bool(data.heroine)
	if typeof(data.book_history) != TYPE_DICTIONARY:
		data.book_history = {}
	if typeof(data.last_book) != TYPE_STRING:
		data.last_book = ""

func save() -> void:
	if not save_enabled:
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))

func is_favorite(task_id: String) -> bool:
	return task_id in data.favorites

func toggle_favorite(task_id: String) -> bool:
	if task_id in data.favorites:
		data.favorites.erase(task_id)
		save()
		return false
	data.favorites.append(task_id)
	save()
	return true

func is_read(task_id: String) -> bool:
	return task_id in data.read

func is_watched(clip_id: String) -> bool:
	return clip_id in data.watched

func level_for_xp(xp: int) -> Dictionary:
	var current: Dictionary = LEVELS[0]
	var nxt: Dictionary = {}
	for i in LEVELS.size():
		if xp >= int(LEVELS[i].need):
			current = LEVELS[i]
			nxt = LEVELS[i + 1] if i + 1 < LEVELS.size() else {}
		else:
			break
	var progress := 1.0
	if not nxt.is_empty():
		progress = clampf(float(xp - int(current.need)) / float(int(nxt.need) - int(current.need)), 0.0, 1.0)
	return {
		"level": int(current.level), "title": current.title, "xp": xp, "current_need": int(current.need),
		"next_need": (int(nxt.need) if not nxt.is_empty() else 0),
		"next_title": (nxt.title if not nxt.is_empty() else ""),
		"progress": progress, "is_max": nxt.is_empty()
	}

func level_info() -> Dictionary:
	return level_for_xp(int(data.xp))

func _award_task(task_id: String, total_lines: int) -> Dictionary:
	var before := int(level_info().level)
	var newly := false
	var gained := 0
	if not (task_id in data.read):
		data.read.append(task_id)
		gained = 20 + mini(30, int(total_lines / 20.0))
		data.xp = int(data.xp) + gained
		newly = true
		save()
	var after_info := level_info()
	return {"newly": newly, "gained": gained, "old_level": before, "new_level": int(after_info.level)}

func complete_task(task_id: String, total_lines: int) -> Dictionary:
	return _award_task(task_id, total_lines)

func mark_progress(task_id: String, line: int, percent: float, total_lines: int, persist: bool = false) -> Dictionary:
	if not data.history.has(task_id):
		data.history[task_id] = {}
	data.history[task_id] = {
		"line": line, "percent": clampf(percent, 0.0, 1.0),
		"updated": int(Time.get_unix_time_from_system())
	}
	var result := {"newly": false, "gained": 0, "old_level": 0, "new_level": 0}
	if percent >= 0.975 and not is_read(task_id):
		result = _award_task(task_id, total_lines)
		save()
		return result
	if persist:
		save()
	return result

func mark_watched(clip_id: String) -> Dictionary:
	var before := int(level_info().level)
	if clip_id in data.watched:
		if data.last_clip != clip_id:
			data.last_clip = clip_id
			save()
		return {"newly": false, "gained": 0, "old_level": before, "new_level": before}
	data.watched.append(clip_id)
	data.xp = int(data.xp) + 25
	data.last_clip = clip_id
	save()
	var after_info := level_info()
	return {"newly": true, "gained": 25, "old_level": before, "new_level": int(after_info.level)}

func recent_history(max_count: int = 4) -> Array:
	var items: Array = []
	for task_id in data.history.keys():
		var h: Dictionary = data.history[task_id]
		items.append({"id": task_id, "line": int(h.get("line", 0)), "percent": float(h.get("percent", 0.0)),
			"updated": int(h.get("updated", 0))})
	items.sort_custom(func(a, b): return int(a.updated) > int(b.updated))
	return items.slice(0, max_count)

func mark_book(book_id: String, volume_index: int) -> void:
	if typeof(data.book_history) != TYPE_DICTIONARY:
		data.book_history = {}
	data.book_history[book_id] = {"volume": volume_index, "updated": int(Time.get_unix_time_from_system())}
	data.last_book = book_id
	save()

func recent_books(max_count: int = 3) -> Array:
	var items: Array = []
	if typeof(data.book_history) != TYPE_DICTIONARY:
		return items
	for bid in data.book_history.keys():
		var h: Dictionary = data.book_history[bid]
		items.append({"id": String(bid), "volume": int(h.get("volume", 0)), "updated": int(h.get("updated", 0))})
	items.sort_custom(func(a, b): return int(a.updated) > int(b.updated))
	return items.slice(0, max_count)

func badges(total_clips: int = 5) -> Array:
	var fav_n: int = data.favorites.size()
	var read_n: int = data.read.size()
	var watched_n: int = data.watched.size()
	var visited: int = data.history.size()
	return [
		{"id": "first_glance", "title": "初见星海", "desc": "打开任意一篇故事", "icon": "book",
			"unlocked": visited >= 1, "hint": "在任意篇章留下翻页的足迹"},
		{"id": "first_read", "title": "启封", "desc": "读完第一篇故事", "icon": "trailblaze",
			"unlocked": read_n >= 1, "hint": "将一篇故事读至卷末"},
		{"id": "collector", "title": "星海拾珍", "desc": "收藏三篇故事", "icon": "favorites",
			"unlocked": fav_n >= 3, "hint": "在阅读器里点亮三枚书签"},
		{"id": "silver_screen", "title": "银幕观众", "desc": "放映一段过场影像", "icon": "cinema",
			"unlocked": watched_n >= 1, "hint": "在星轨放映厅开启第一段影像"},
		{"id": "long_reader", "title": "长卷读者", "desc": "读完十篇故事", "icon": "award",
			"unlocked": read_n >= 10, "hint": "读完十卷星轨篇章"},
		{"id": "film_society", "title": "放映员", "desc": "看遍全部 %d 段过场" % total_clips, "icon": "cinema",
			"unlocked": total_clips > 0 and watched_n >= total_clips, "hint": "在放映厅看完所有本地过场"},
		{"id": "archivist", "title": "全卷典藏", "desc": "收藏三十篇故事", "icon": "favorites",
			"unlocked": fav_n >= 30, "hint": "把三十篇喜欢的篇章收入书架"},
	]
