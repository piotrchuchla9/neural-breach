extends Node2D

const CARD_W := 165.0
const CARD_H := 200.0
const OPTION_H := 110.0

var _mode := "options"  # "options" | "upgrade" | "upgrade_choice" | "remove"
var _hovered_opt := -1
var _hovered_card := -1
var _selected_card_idx := -1
var _time := 0.0
var _option_buttons: Array[Button] = []
var _card_buttons: Array[Button] = []
var _option_offsets: Array[float] = [640.0, 640.0, 640.0]
var _bg_texture: Texture2D = null
var _card_art: Dictionary = {}

func _ready() -> void:
	var bg_path := "res://assets/bg/bg_rest.svg"
	if ResourceLoader.exists(bg_path):
		_bg_texture = load(bg_path)
	for prog: Dictionary in GameState.player_deck:
		var id: String = prog.get("id", "")
		if id not in _card_art:
			var p := "res://assets/cards/card_%s.svg" % id
			if ResourceLoader.exists(p):
				_card_art[id] = load(p)
	_build_option_buttons()
	for i in 3:
		var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_method(func(v: float) -> void: _option_offsets[i] = v; queue_redraw(),
			640.0, 0.0, 0.38).set_delay(i * 0.09)

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _build_option_buttons() -> void:
	_clear_buttons(_option_buttons)
	var oy := [370.0, 500.0, 630.0]
	for i in 3:
		var btn := Button.new()
		btn.size = Vector2(560, OPTION_H)
		btn.position = Vector2(80, oy[i])
		btn.flat = true
		btn.text = ""
		var s := StyleBoxEmpty.new()
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			btn.add_theme_stylebox_override(state, s)
		var idx := i
		btn.pressed.connect(func(): _pick_option(idx))
		btn.mouse_entered.connect(func(): _hovered_opt = idx; queue_redraw())
		btn.mouse_exited.connect(func(): _hovered_opt = -1; queue_redraw())
		add_child(btn)
		_option_buttons.append(btn)

func _build_card_buttons() -> void:
	_clear_buttons(_card_buttons)
	var deck := GameState.player_deck
	var n := deck.size()
	if n == 0:
		return
	var gap := 6.0
	var cw := minf(CARD_W, (680.0 - gap * (n - 1)) / n)
	var total_w := n * cw + (n - 1) * gap
	var start_x := (720.0 - total_w) / 2.0

	for i in n:
		var prog: Dictionary = deck[i]
		var locked: bool = (_mode == "upgrade" and int(prog.get("upgrade_level", 0)) >= 2) \
						or (_mode == "remove" and n <= 1)
		var btn := Button.new()
		btn.size = Vector2(cw, CARD_H)
		btn.position = Vector2(start_x + i * (cw + gap), 520)
		btn.disabled = locked
		btn.flat = true
		btn.text = ""
		var s := StyleBoxEmpty.new()
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			btn.add_theme_stylebox_override(state, s)
		var idx := i
		btn.pressed.connect(func(): _pick_card(idx))
		btn.mouse_entered.connect(func(): _hovered_card = idx; queue_redraw())
		btn.mouse_exited.connect(func(): _hovered_card = -1; queue_redraw())
		add_child(btn)
		_card_buttons.append(btn)

func _build_upgrade_choice_buttons() -> void:
	_clear_buttons(_card_buttons)
	var prog: Dictionary = GameState.player_deck[_selected_card_idx]
	var lvl: int = int(prog.get("upgrade_level", 0))
	var upgrades: Array = (prog.get("upgrades", []) as Array)[lvl] if lvl < (prog.get("upgrades", []) as Array).size() else []

	var positions := [Vector2(60, 490), Vector2(400, 490)]
	for i in mini(2, upgrades.size()):
		var upg: Dictionary = upgrades[i]
		var btn := Button.new()
		btn.size = Vector2(260, 110)
		btn.position = positions[i]
		btn.flat = true
		btn.text = ""
		var s := StyleBoxEmpty.new()
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			btn.add_theme_stylebox_override(state, s)
		var upg_ref: Dictionary = upg
		var idx := i
		btn.pressed.connect(func(): _apply_upgrade(upg_ref))
		btn.mouse_entered.connect(func(): _hovered_opt = idx; queue_redraw())
		btn.mouse_exited.connect(func(): _hovered_opt = -1; queue_redraw())
		add_child(btn)
		_card_buttons.append(btn)

func _clear_buttons(arr: Array[Button]) -> void:
	for b in arr:
		b.queue_free()
	arr.clear()

func _pick_option(idx: int) -> void:
	match idx:
		0:
			GameState.player_hp = mini(GameState.player_max_hp,
				GameState.player_hp + int(GameState.player_max_hp * 0.35))
			SoundManager.rest_heal()
			GameState.complete_rest_node()
		1:
			var all_maxed := GameState.player_deck.all(
				func(p: Dictionary) -> bool: return int(p.get("upgrade_level", 0)) >= 2)
			if all_maxed:
				return
			_mode = "upgrade"
			_clear_buttons(_option_buttons)
			_build_card_buttons()
			queue_redraw()
		2:
			if GameState.player_deck.size() <= 1:
				return
			_mode = "remove"
			_clear_buttons(_option_buttons)
			_build_card_buttons()
			queue_redraw()

func _pick_card(idx: int) -> void:
	if _mode == "upgrade":
		_selected_card_idx = idx
		_mode = "upgrade_choice"
		_hovered_opt = -1
		_clear_buttons(_card_buttons)
		_build_upgrade_choice_buttons()
		queue_redraw()
	elif _mode == "remove":
		GameState.player_deck.remove_at(idx)
		GameState.complete_rest_node()

func _apply_upgrade(upg: Dictionary) -> void:
	SoundManager.card_pick()
	var card: Dictionary = GameState.player_deck[_selected_card_idx]
	match upg.get("type", ""):
		"dmg":
			card["damage"] = int(card.get("damage", 0)) + int(upg.get("amount", 0))
		"cd":
			card["cooldown"] = maxi(0, int(card.get("cooldown", 0)) - 1)
		"speed":
			card["speed"] = float(card.get("speed", 0.0)) + float(upg.get("amount", 0.0))
		"bounce":
			card["bounce"] = minf(0.99, float(card.get("bounce", 0.0)) + float(upg.get("amount", 0.0)))
		"gravity":
			card["gravity_scale"] = maxf(0.05, float(card.get("gravity_scale", 0.0)) + float(upg.get("amount", 0.0)))
	var lvl: int = int(card.get("upgrade_level", 0)) + 1
	card["upgrade_level"] = lvl
	if lvl == 1:
		card["name"] = (card["name"] as String).replace(".exe", "+.exe")
	elif lvl == 2:
		card["name"] = (card["name"] as String).replace("+.exe", "++.exe")
	GameState.complete_rest_node()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	if _bg_texture != null:
		draw_texture(_bg_texture, Vector2.ZERO)
	else:
		draw_rect(Rect2(0, 0, 720, 1280), Color(0.02, 0.0, 0.08))
	for x in range(0, 721, 80):
		draw_line(Vector2(x, 0), Vector2(x, 1280), Color(0.0, 1.0, 0.6, 0.04))
	for y in range(0, 1281, 80):
		draw_line(Vector2(0, y), Vector2(720, y), Color(0.0, 1.0, 0.6, 0.04))

	var pulse := (sin(_time * 3.0) + 1.0) * 0.5

	draw_string(font, Vector2(0, 140), "REST NODE",
		HORIZONTAL_ALIGNMENT_CENTER, 720, 46, Color(0.0, 1.0, 0.6))

	var hp_ratio := float(GameState.player_hp) / float(GameState.player_max_hp)
	var hp_c := Color(0.2, 0.9, 0.3) if hp_ratio > 0.5 \
		else (Color(1.0, 0.7, 0.0) if hp_ratio > 0.25 else Color(1.0, 0.15, 0.15))
	draw_string(font, Vector2(0, 188), "HP: %d / %d" % [GameState.player_hp, GameState.player_max_hp],
		HORIZONTAL_ALIGNMENT_CENTER, 720, 22, hp_c)
	draw_string(font, Vector2(0, 218), "DECK: %d programs" % GameState.player_deck.size(),
		HORIZONTAL_ALIGNMENT_CENTER, 720, 16, Color(0.5, 0.55, 0.75))

	if _mode == "options":
		_draw_options(font, pulse)
	elif _mode == "upgrade_choice":
		_draw_upgrade_choice(font, pulse)
	else:
		_draw_card_select(font, pulse)

func _draw_options(font: Font, pulse: float) -> void:
	var options := [
		{"label": "DEFRAG",   "sub": "Restore 35% max HP",                         "color": Color(0.2, 0.9, 0.3)},
		{"label": "OPTIMIZE", "sub": "Upgrade a program  (max 2×)",                "color": Color(0.0, 0.85, 1.0)},
		{"label": "PRUNE",    "sub": "Remove a program from deck",                  "color": Color(1.0, 0.4, 0.1)},
	]
	var oy := [370.0, 500.0, 630.0]

	for i in options.size():
		var opt: Dictionary = options[i]
		var hover := i == _hovered_opt
		var ac: Color = opt["color"]
		var x := 80.0 + _option_offsets[i]; var y: float = oy[i]; var w := 560.0; var h := OPTION_H

		var disabled := false
		if i == 1:
			disabled = GameState.player_deck.all(
				func(p: Dictionary) -> bool: return int(p.get("upgrade_level", 0)) >= 2)
		elif i == 2:
			disabled = GameState.player_deck.size() <= 1

		if hover and not disabled:
			draw_rect(Rect2(x - 5, y - 5, w + 10, h + 10), Color(ac.r, ac.g, ac.b, 0.07 + pulse * 0.05))
		draw_rect(Rect2(x, y, w, h), Color(0.04, 0.06, 0.14))
		draw_rect(Rect2(x, y, 4, h), Color(ac.r, ac.g, ac.b, 0.9 if not disabled else 0.3))
		var border_a: float
		if disabled: border_a = 0.12
		elif hover: border_a = 0.6 + pulse * 0.3
		else: border_a = 0.22
		draw_rect(Rect2(x, y, w, h), Color(ac.r, ac.g, ac.b, border_a), false, 1.5)

		var ta := 0.35 if disabled else 1.0
		draw_string(font, Vector2(x + 22, y + 44), opt["label"],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(ac.r, ac.g, ac.b, ta))
		draw_string(font, Vector2(x + 22, y + 74), opt["sub"],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.6, 0.65, 0.85, ta * 0.8))
		if disabled:
			var msg := "ALL PROGRAMS MAX LEVEL" if i == 1 else "MINIMUM 1 PROGRAM"
			draw_string(font, Vector2(x, y + h / 2.0 + 8), msg,
				HORIZONTAL_ALIGNMENT_CENTER, w, 13, Color(0.5, 0.5, 0.6, 0.7))

func _draw_card_select(font: Font, pulse: float) -> void:
	var ac := Color(0.0, 0.85, 1.0) if _mode == "upgrade" else Color(1.0, 0.4, 0.1)
	var label := "OPTIMIZE — SELECT PROGRAM TO UPGRADE" if _mode == "upgrade" \
		else "PRUNE — SELECT PROGRAM TO REMOVE"
	draw_string(font, Vector2(0, 310), label,
		HORIZONTAL_ALIGNMENT_CENTER, 720, 18, ac)

	var deck := GameState.player_deck
	var n := deck.size()
	var gap := 6.0
	var cw := minf(CARD_W, (680.0 - gap * (n - 1)) / n)
	var total_w := n * cw + (n - 1) * gap
	var start_x := (720.0 - total_w) / 2.0

	for i in n:
		var prog: Dictionary = deck[i]
		var cx := start_x + i * (cw + gap)
		var cy := 520.0
		var hover := i == _hovered_card
		var pc: Color = prog.get("color", Color(0.5, 0.5, 0.9))
		var lvl: int = int(prog.get("upgrade_level", 0))
		var locked: bool = _mode == "upgrade" and lvl >= 2

		if locked:
			pc = pc.darkened(0.55)
		if hover and not locked:
			draw_rect(Rect2(cx - 5, cy - 5, cw + 10, CARD_H + 10),
				Color(pc.r, pc.g, pc.b, 0.1 + pulse * 0.07))
		draw_rect(Rect2(cx, cy, cw, CARD_H), Color(0.04, 0.05, 0.14))
		draw_rect(Rect2(cx, cy, cw, 4), Color(pc.r, pc.g, pc.b, 0.9))
		var art: Texture2D = _card_art.get(prog.get("id", ""), null)
		if art != null:
			draw_texture_rect(art, Rect2(cx + 2, cy + 5, cw - 4, 26), false)
		var border_a := 0.7 + pulse * 0.3 if (hover and not locked) else 0.2
		draw_rect(Rect2(cx, cy, cw, CARD_H), Color(pc.r, pc.g, pc.b, border_a), false, 1.5)

		draw_string(font, Vector2(cx, cy + 50), prog.get("name", ""),
			HORIZONTAL_ALIGNMENT_CENTER, cw, 14, Color(pc.r, pc.g, pc.b))
		draw_line(Vector2(cx + 10, cy + 60), Vector2(cx + cw - 10, cy + 60),
			Color(pc.r, pc.g, pc.b, 0.3), 1.0)

		var sy := cy + 78.0
		var lc := Color(0.5, 0.55, 0.75)
		_mini_stat(font, cx, sy,      cw, "DMG",   "%d" % prog.get("damage", 0), pc, lc)
		_mini_stat(font, cx, sy + 30, cw, "CD",    "%d" % prog.get("cooldown", 0), pc, lc)
		_mini_stat(font, cx, sy + 60, cw, "SPEED", "%.0f" % prog.get("speed", 0), pc, lc)

		# Upgrade level indicator
		var lvl_str := "LVL %d / 2" % lvl
		var lvl_c := Color(1.0, 0.85, 0.0) if lvl > 0 else Color(0.4, 0.4, 0.5)
		draw_string(font, Vector2(cx, cy + CARD_H - 18), lvl_str,
			HORIZONTAL_ALIGNMENT_CENTER, cw, 12, lvl_c)

		if locked:
			draw_rect(Rect2(cx, cy, cw, CARD_H), Color(0, 0, 0, 0.45))
			draw_string(font, Vector2(cx, cy + CARD_H / 2.0 + 8), "MAX LEVEL",
				HORIZONTAL_ALIGNMENT_CENTER, cw, 12, Color(0.6, 0.6, 0.7))

	draw_string(font, Vector2(0, 790), "TAP A PROGRAM TO CONFIRM",
		HORIZONTAL_ALIGNMENT_CENTER, 720, 16, Color(0.5, 0.55, 0.75, 0.7))

func _draw_upgrade_choice(font: Font, pulse: float) -> void:
	var prog: Dictionary = GameState.player_deck[_selected_card_idx]
	var pc: Color = prog.get("color", Color(0.5, 0.5, 0.9))
	var lvl: int = int(prog.get("upgrade_level", 0))
	var upgrades: Array = (prog.get("upgrades", []) as Array)[lvl] if lvl < (prog.get("upgrades", []) as Array).size() else []

	draw_string(font, Vector2(0, 290), "UPGRADING: " + str(prog.get("name", "")),
		HORIZONTAL_ALIGNMENT_CENTER, 720, 22, Color(pc.r, pc.g, pc.b))
	draw_string(font, Vector2(0, 322), "CHOOSE UPGRADE TYPE",
		HORIZONTAL_ALIGNMENT_CENTER, 720, 16, Color(0.6, 0.65, 0.85))

	var btn_colors := [Color(1.0, 0.55, 0.1), Color(0.0, 0.85, 1.0)]
	var positions_x := [60.0, 400.0]
	for i in mini(2, upgrades.size()):
		var upg: Dictionary = upgrades[i]
		var label := _upg_label(upg)
		var preview := _upg_preview(upg, prog)
		var ac: Color = btn_colors[i]
		_draw_upgrade_btn(font, positions_x[i], 490, 260, label, preview, ac, _hovered_opt == i, false, pulse)

func _draw_upgrade_btn(font: Font, x: float, y: float, w: float,
		label: String, value: String, ac: Color, hover: bool, disabled: bool, pulse: float) -> void:
	var h := 110.0
	if hover and not disabled:
		draw_rect(Rect2(x - 4, y - 4, w + 8, h + 8), Color(ac.r, ac.g, ac.b, 0.08 + pulse * 0.06))
	draw_rect(Rect2(x, y, w, h), Color(0.04, 0.06, 0.14))
	draw_rect(Rect2(x, y, w, 4), Color(ac.r, ac.g, ac.b, 0.9 if not disabled else 0.3))
	var border_a: float = 0.6 + pulse * 0.3 if (hover and not disabled) else (0.1 if disabled else 0.22)
	draw_rect(Rect2(x, y, w, h), Color(ac.r, ac.g, ac.b, border_a), false, 1.5)
	var ta := 0.35 if disabled else 1.0
	draw_string(font, Vector2(x, y + 44), label,
		HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(ac.r, ac.g, ac.b, ta))
	draw_string(font, Vector2(x, y + 72), value,
		HORIZONTAL_ALIGNMENT_CENTER, w, 17, Color(0.85, 0.9, 1.0, ta))
	if disabled:
		draw_string(font, Vector2(x, y + h / 2.0 + 8), "CD ALREADY 0",
			HORIZONTAL_ALIGNMENT_CENTER, w, 12, Color(0.5, 0.5, 0.6, 0.7))

func _upg_label(upg: Dictionary) -> String:
	match upg.get("type", ""):
		"dmg":     return "+%d DAMAGE" % int(upg.get("amount", 0))
		"cd":      return "−1 COOLDOWN"
		"speed":   return "+%.0f SPEED" % float(upg.get("amount", 0))
		"bounce":  return "+%.0f%% BOUNCE" % (float(upg.get("amount", 0)) * 100)
		"gravity": return "−GRAVITY"
	return "UPGRADE"

func _upg_preview(upg: Dictionary, prog: Dictionary) -> String:
	match upg.get("type", ""):
		"dmg":
			var a: int = int(prog.get("damage", 0))
			return "%d → %d" % [a, a + int(upg.get("amount", 0))]
		"cd":
			var c: int = int(prog.get("cooldown", 0))
			return "%d → %d" % [c, maxi(0, c - 1)]
		"speed":
			var s: float = float(prog.get("speed", 0.0))
			return "%.0f → %.0f" % [s, s + float(upg.get("amount", 0.0))]
		"bounce":
			var b: float = float(prog.get("bounce", 0.0))
			return "%.0f%% → %.0f%%" % [b * 100, minf(99.0, (b + float(upg.get("amount", 0.0))) * 100)]
		"gravity":
			var g: float = float(prog.get("gravity_scale", 0.0))
			return "%.1f× → %.1f×" % [g, maxf(0.05, g + float(upg.get("amount", 0.0)))]
	return ""

func _mini_stat(font: Font, cx: float, y: float, cw: float,
		label: String, value: String, pc: Color, lc: Color) -> void:
	draw_string(font, Vector2(cx + 10, y), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13, lc)
	draw_string(font, Vector2(cx + 10, y), value,
		HORIZONTAL_ALIGNMENT_RIGHT, cw - 20, 14, Color(pc.r, pc.g, pc.b))
