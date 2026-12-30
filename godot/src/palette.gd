extends RefCounted
## 两套配色：深色「星夜」与浅色「晨纸」。侧栏在浅色下仍保持深色书脊。

static func get_palette(light: bool) -> Dictionary:
	if light:
		return {
			"light": true,
			"bg": Color("#f5f0e6"), "grad_center": Color("#f8f4ec"), "grad_mid": Color("#f1eadf"), "grad_edge": Color("#e9e1d4"),
			"gold": Color("#b6812f"), "gold_hi": Color("#cc9948"), "gold_deep": Color("#976a26"), "on_gold": Color("#fffaf0"),
			"panel": Color("#fbf8f1"), "panel_soft": Color("#f1eadc"), "panel_hi": Color("#eae0cf"), "panel_deep": Color("#eee6d8"),
			"card": Color("#fdfaf3"), "input_bg": Color("#faf6ee"), "topbar": Color("#f5f0e6"),
			"border": Color("#d9cdb9"), "border_soft": Color("#e6dccd"), "border_hi": Color("#bca67f"),
			"text": Color("#1c2432"), "soft": Color("#4c5768"), "muted": Color("#7a8392"), "faint": Color("#a29a8d"),
			"teal": Color("#2f8f87"), "rose": Color("#b45f7e"), "violet": Color("#7765c5"),
			"ring": Color(0.71, 0.51, 0.18, 0.13), "star": Color("#a08c66"),
			"sidebar": Color("#0b111d"), "sidebar_soft": Color("#111a29"), "sidebar_active": Color("#1d2839"),
			"sidebar_active_border": Color("#46546e"), "sidebar_border": Color("#1e293a"),
			"sidebar_text": Color("#f4f0e8"), "sidebar_muted": Color("#8c96a8"), "on_dark": Color("#f8f3e8"),
		}
	return {
		"light": false,
		"bg": Color("#090f1a"), "grad_center": Color("#0e1726"), "grad_mid": Color("#0a111d"), "grad_edge": Color("#060a12"),
		"gold": Color("#edc27b"), "gold_hi": Color("#ffd897"), "gold_deep": Color("#cba05b"), "on_gold": Color("#16131a"),
		"panel": Color("#121b2a"), "panel_soft": Color("#192334"), "panel_hi": Color("#202c40"), "panel_deep": Color("#0e1624"),
		"card": Color("#101927"), "input_bg": Color("#101a29"), "topbar": Color("#090f1a"),
		"border": Color("#293447"), "border_soft": Color("#1b2637"), "border_hi": Color("#4a566c"),
		"text": Color("#f4f0e8"), "soft": Color("#c2c8d2"), "muted": Color("#8d98a9"), "faint": Color("#5e6a7c"),
		"teal": Color("#69c7c1"), "rose": Color("#d58aa6"), "violet": Color("#9a8ae0"),
		"ring": Color(0.91, 0.74, 0.48, 0.11), "star": Color("#dfe7f7"),
		"sidebar": Color("#080e18"), "sidebar_soft": Color("#101927"), "sidebar_active": Color("#1a2434"),
		"sidebar_active_border": Color("#3d4b63"), "sidebar_border": Color("#192434"),
		"sidebar_text": Color("#f4f0e8"), "sidebar_muted": Color("#8c96a8"), "on_dark": Color("#f8f3e8"),
	}
