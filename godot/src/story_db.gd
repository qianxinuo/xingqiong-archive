extends RefCounted
## 星穹纪事 · 离线剧情数据库。只读加载打包在 res://data 下的 JSON。

var meta: Dictionary = {}
var stats: Dictionary = {}
var categories: Array = []
var cat_by_id: Dictionary = {}
var topics: Dictionary = {}
var tasks: Array = []
var task_by_id: Dictionary = {}
var task_group: Dictionary = {}
var task_category: Dictionary = {}
var task_order: Dictionary = {}
var cg_meta: Dictionary = {}
var clips: Array = []
var clip_by_id: Dictionary = {}
var subtitles: Dictionary = {}

const SOURCE_NAMES := {
	"c": "任务脚本", "s": "演出脚本", "d": "探索对话",
	"t": "日常委托", "w": "资料锚定", "x": "补遗推断", "r": "Rogue 档案"
}

var _re_plain: RegEx
var _re_tag: RegEx

func _init() -> void:
	_re_plain = RegEx.new()
	_re_plain.compile("\\{RUBY_B#([^{}]*)\\}([\\s\\S]*?)\\{RUBY_E#\\}|\\{F#([^{}]*)\\}|\\{M#([^{}]*)\\}|\\{NICKNAME\\}")
	_re_tag = RegEx.new()
	_re_tag.compile("<[^>]+>")

func load_all(story_path: String = "res://data/story.json", cg_path: String = "res://data/cg_manifest.json") -> bool:
	if not FileAccess.file_exists(story_path) or not FileAccess.file_exists(cg_path):
		push_error("StarRailStory: 数据文件缺失，请确认 data/story.json 与 data/cg_manifest.json 存在。")
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(story_path))
	if typeof(data) != TYPE_DICTIONARY:
		push_error("StarRailStory: story.json 解析失败。")
		return false
	meta = data.get("meta", {})
	stats = data.get("stats", {})
	categories = data.get("categories", [])
	topics = data.get("topics", {})
	tasks = data.get("tasks", [])
	for c in categories:
		cat_by_id[c.id] = c
	for t in tasks:
		task_by_id[t.id] = t
		task_category[t.id] = t.cat
		task_group[t.id] = t.group
	_build_orders()
	var cg_data: Variant = JSON.parse_string(FileAccess.get_file_as_string(cg_path))
	if typeof(cg_data) == TYPE_DICTIONARY:
		cg_meta = cg_data.get("meta", {})
		clips = cg_data.get("clips", [])
		for clip in clips:
			clip_by_id[clip.id] = clip
	var subtitle_path := "res://data/subtitles.json"
	if FileAccess.file_exists(subtitle_path):
		var parsed_subs: Variant = JSON.parse_string(FileAccess.get_file_as_string(subtitle_path))
		if typeof(parsed_subs) == TYPE_DICTIONARY:
			subtitles = parsed_subs
	for clip in clips:
		clip["captions"] = subtitles.get(clip.id, [])
	return true

func _build_orders() -> void:
	task_order.clear()
	for c in categories:
		var cat: String = c.id
		var order: Array = []
		var seen: Dictionary = {}
		for group in topics.get(cat, []):
			for id in group.get("taskIds", []):
				if task_by_id.has(id) and not seen.has(id):
					order.append(id)
					seen[id] = true
		for t in tasks:
			if t.cat == cat and not seen.has(t.id):
				order.append(t.id)
				seen[t.id] = true
		task_order[cat] = order

func category_stats(cat: String) -> Dictionary:
	if stats.has("categories") and stats.categories.has(cat):
		return stats.categories[cat]
	return {"groups": 0, "tasks": 0, "lines": 0, "missions": 0}

func category_name(cat: String) -> String:
	return (cat_by_id.get(cat, {}) as Dictionary).get("name", cat)

func groups_for(cat: String) -> Array:
	return topics.get(cat, [])

func group_by_id(cat: String, gid: String) -> Dictionary:
	for g in groups_for(cat):
		if g.id == gid:
			return g
	return {}

func first_group(cat: String) -> String:
	var groups := groups_for(cat)
	return (groups[0].id as String) if groups.size() > 0 else ""

func tasks_in_group(gid: String) -> Array:
	var out: Array = []
	for cat in topics.keys():
		for g in topics[cat]:
			if g.id == gid:
				for tid in g.get("taskIds", []):
					if task_by_id.has(tid):
						out.append(task_by_id[tid])
				return out
	return out

func group_tasks(cat: String, group: Dictionary) -> Array:
	var out: Array = []
	for id in group.get("taskIds", []):
		if task_by_id.has(id):
			out.append(task_by_id[id])
	return out

func tasks_for_category(cat: String) -> Array:
	var out: Array = []
	for id in task_order.get(cat, []):
		out.append(task_by_id[id])
	return out

func task_position(task_id: String) -> Dictionary:
	var cat: String = task_category.get(task_id, "")
	var order: Array = task_order.get(cat, [])
	var idx: int = order.find(task_id)
	return {"index": idx + 1, "total": order.size(), "cat": cat}

func plain_text(raw: String, heroine: bool, keep_breaks: bool = false) -> String:
	var text := raw.replace("\r\n", "\n").replace("\r", "\n")
	var out := ""
	var pos := 0
	while true:
		var m := _re_plain.search(text, pos)
		if m == null:
			break
		out += text.substr(pos, m.get_start() - pos)
		if m.get_start(1) >= 0:
			out += m.get_string(2)
		elif m.get_start(3) >= 0:
			if heroine:
				out += m.get_string(3)
		elif m.get_start(4) >= 0:
			if not heroine:
				out += m.get_string(4)
		else:
			out += "开拓者"
		pos = m.get_end()
	out += text.substr(pos)
	out = _re_tag.sub(out, "", true)
	if not keep_breaks:
		out = out.replace("\n", " ")
	return out

func excerpt(task: Dictionary, heroine: bool) -> String:
	for line in task.get("lines", []):
		if line[0] != "旁白":
			var text := plain_text(line[1], heroine, false).strip_edges()
			if text != "":
				return "「" + text + "」"
	for line in task.get("lines", []):
		var text := plain_text(line[1], heroine, false).strip_edges()
		if text != "":
			return "「" + text + "」"
	return "（本篇暂无对白摘录）"

func search(query: String, heroine: bool) -> Dictionary:
	var q := query.strip_edges()
	if q == "":
		return {"query": "", "title_hits": [], "line_hits": [], "title_count": 0, "line_count": 0}
	var ql := q.to_lower()
	var title_hits: Array = []
	var line_hits: Array = []
	for t in tasks:
		if ql in String(t.title).to_lower():
			title_hits.append(t)
		for i in t.lines.size():
			var line: Array = t.lines[i]
			var text := plain_text(line[1], heroine, false)
			if ql in text.to_lower():
				line_hits.append({"task": t, "line": i, "speaker": line[0], "text": text})
	return {"query": q, "title_hits": title_hits, "line_hits": line_hits,
		"title_count": title_hits.size(), "line_count": line_hits.size()}

static func source_name(code: String) -> String:
	return SOURCE_NAMES.get(code, code)

func clip_index(clip_id: String) -> int:
	for i in clips.size():
		if clips[i].id == clip_id:
			return i
	return 0
