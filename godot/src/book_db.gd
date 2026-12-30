extends RefCounted
## 离线书籍库：统一读取 res://data/books.json。
## 仅处理本地文本与本地插图，不发起在线请求。

const DATA_PATH := "res://data/books.json"

var loaded: bool = false
var data: Dictionary = {}
var stats: Dictionary = {}
var worlds: Array = []
var books: Array = []
var by_id: Dictionary = {}
var _world_names: Dictionary = {}

func load_all() -> bool:
	loaded = false
	books.clear()
	by_id.clear()
	worlds.clear()
	if not FileAccess.file_exists(DATA_PATH):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	data = parsed
	stats = data.get("stats", {})
	worlds = data.get("worlds", [])
	for w in worlds:
		_world_names[String(w.id)] = String(w.name)
	for b in data.get("books", []):
		by_id[String(b.id)] = b
		books.append(b)
	loaded = not books.is_empty()
	return loaded

func world_name(world_id: String) -> String:
	return String(_world_names.get(world_id, "未知世界"))

func book(book_id: String) -> Dictionary:
	return by_id.get(book_id, {})

func book_total_chars(b: Dictionary) -> int:
	var n: int = 0
	for v in b.get("volumes", []):
		n += int(v.get("chars", 0))
	return n

func _needle(q: String) -> String:
	return q.strip_edges().to_lower()

func matches_text(text: String, needle: String) -> bool:
	if needle == "":
		return true
	return text.to_lower().find(needle) >= 0

func book_matches(b: Dictionary, needle: String) -> Dictionary:
	## 返回 {"title": bool, "volumes": [命中卷号(从1起)]}
	var title_hit: bool = matches_text(String(b.get("title", "")), needle) or matches_text(String(b.get("desc", "")), needle)
	var vols: Array = []
	for v in b.get("volumes", []):
		var hit: bool = matches_text(String(v.get("title", "")), needle) or matches_text(String(v.get("plain", "")), needle)
		if hit:
			vols.append(int(v.get("index", 0)))
	return {"title": title_hit, "volumes": vols}

func search_books(query: String, world: String = "all") -> Array:
	## 列表检索：世界筛选 + 书名/简介/卷名/正文匹配。返回 [{book, title_hit, volumes}]。
	var needle: String = _needle(query)
	var out: Array = []
	for b in books:
		if world != "all" and String(b.get("world", "")) != world:
			continue
		if needle == "":
			out.append({"book": b, "title_hit": false, "volumes": []})
			continue
		var m: Dictionary = book_matches(b, needle)
		if bool(m.title) or not (m.volumes as Array).is_empty():
			out.append({"book": b, "title_hit": bool(m.title), "volumes": m.volumes})
	return out

func snippet(plain: String, query: String, radius: int = 34) -> String:
	var needle: String = _needle(query)
	if needle == "":
		return plain.substr(0, mini(plain.length(), radius * 2))
	var low: String = plain.to_lower()
	var idx: int = low.find(needle)
	if idx < 0:
		return plain.substr(0, mini(plain.length(), radius * 2))
	var start: int = maxi(0, idx - radius)
	var end: int = mini(plain.length(), idx + needle.length() + radius * 2)
	var s: String = plain.substr(start, end - start).replace("\n", " ")
	if start > 0:
		s = "……" + s
	if end < plain.length():
		s += "……"
	return s

func search(query: String) -> Dictionary:
	## 全局检索：书名/简介命中 + 卷内正文命中（带摘要）。正文命中最多返回 240 条，计数为全量。
	var needle: String = _needle(query)
	var title_hits: Array = []
	var content_hits: Array = []
	var content_count: int = 0
	var volume_count: int = 0
	if needle != "":
		for b in books:
			if matches_text(String(b.get("title", "")), needle) or matches_text(String(b.get("desc", "")), needle):
				title_hits.append(b)
			for v in b.get("volumes", []):
				var plain: String = String(v.get("plain", ""))
				if matches_text(String(v.get("title", "")), needle) or matches_text(plain, needle):
					content_count += 1
					if content_hits.size() < 240:
						content_hits.append({
							"book": b, "volume": v, "index": int(v.get("index", 0)),
							"snippet": snippet(plain, needle),
						})
		# 统计命中卷数（去重 book+volume）
		var seen: Dictionary = {}
		for hit in content_hits:
			seen[String(hit.book.id) + ":" + str(hit.index)] = true
		volume_count = seen.size()
	return {"title_hits": title_hits, "title_count": title_hits.size(), "content_hits": content_hits,
		"content_count": content_count, "volume_count": volume_count}
