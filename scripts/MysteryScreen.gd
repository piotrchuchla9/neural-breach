extends Node2D

var _time := 0.0
var _applied := false
var _event: Dictionary = {}
var _result_text := ""
var _result_color := Color(0.0, 1.0, 0.6)
var _continue_btn: Button
var _bg_texture: Texture2D = null

func _ready() -> void:
	var bg_path := "res://assets/bg/bg_mystery.svg"
	if ResourceLoader.exists(bg_path):
		_bg_texture = load(bg_path)
	_event = GameState.mystery_event.duplicate(true)
	_build_button()

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _build_button() -> void:
	_continue_btn = Button.new()
	_continue_btn.text = "ACCEPT"
	_continue_btn.size = Vector2(240, 52)
	_continue_btn.position = Vector2(240, 680)
	_continue_btn.add_theme_font_size_override("font_size", 20)
	_continue_btn.add_theme_color_override("font_color", Color(0.6, 0.3, 1.0))
	_continue_btn.add_theme_color_override("font_hover_color", Color(0.8, 0.55, 1.0))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.03, 0.12)
	style.border_color = Color(0.5, 0.2, 0.85, 0.55)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	_continue_btn.add_theme_stylebox_override("normal", style)
	var hover_s := style.duplicate() as StyleBoxFlat
	hover_s.border_color = Color(0.7, 0.35, 1.0, 0.9)
	_continue_btn.add_theme_stylebox_override("hover", hover_s)
	_continue_btn.pressed.connect(_on_continue)
	add_child(_continue_btn)

func _on_continue() -> void:
	if not _applied:
		_apply_event()
		_applied = true
		_continue_btn.text = "CONTINUE →"
		SoundManager.mystery_accept()
		queue_redraw()
	else:
		SoundManager.ui_tap()
		GameState.complete_mystery_node()

func _apply_event() -> void:
	var effect: String = _event.get("effect", "")
	var value: int = int(_event.get("value", 0))
	match effect:
		"heal":
			var actual := mini(value, GameState.player_max_hp - GameState.player_hp)
			GameState.player_hp = mini(GameState.player_max_hp, GameState.player_hp + value)
			_result_text = "+%d HP restored" % actual
			_result_color = Color(0.3, 1.0, 0.4)
		"heal_full":
			var gained := GameState.player_max_hp - GameState.player_hp
			GameState.player_hp = GameState.player_max_hp
			_result_text = "+%d HP (full restore)" % gained
			_result_color = Color(0.3, 1.0, 0.4)
		"max_hp":
			GameState.player_max_hp += value
			GameState.player_hp = mini(GameState.player_max_hp, GameState.player_hp + value)
			_result_text = "Max HP +%d" % value
			_result_color = Color(0.3, 1.0, 0.4)
		"relic":
			var r: Dictionary = _event.get("bonus_relic", {})
			if not r.is_empty():
				GameState.relics.append(r)
				if r.get("effect") == "max_hp_up":
					GameState.player_max_hp += int(r.get("value", 0))
					GameState.player_hp = mini(GameState.player_max_hp, GameState.player_hp + int(r.get("value", 0)))
				_result_text = "Obtained: " + str(r.get("name", ""))
				_result_color = Color(0.8, 0.5, 1.0)
				SoundManager.relic_obtain()
			else:
				_result_text = "No relics available"
				_result_color = Color(0.5, 0.55, 0.75)
		"card":
			var c: Dictionary = _event.get("bonus_card", {})
			if not c.is_empty() and GameState.player_deck.size() < 5:
				GameState.player_deck.append(c)
				_result_text = "Obtained: " + str(c.get("name", ""))
				_result_color = Color(0.0, 1.0, 0.6)
			else:
				_result_text = "Deck full — program discarded"
				_result_color = Color(1.0, 0.5, 0.2)
		"damage":
			GameState.player_hp = maxi(1, GameState.player_hp - value)
			_result_text = "-%d HP neural damage" % value
			_result_color = Color(1.0, 0.25, 0.25)
		"trade":
			GameState.player_hp = maxi(1, GameState.player_hp - value)
			var r: Dictionary = _event.get("bonus_relic", {})
			if not r.is_empty():
				GameState.relics.append(r)
				if r.get("effect") == "max_hp_up":
					GameState.player_max_hp += int(r.get("value", 0))
					GameState.player_hp = mini(GameState.player_max_hp, GameState.player_hp + int(r.get("value", 0)))
				_result_text = "-%d HP  ·  Obtained: %s" % [value, str(r.get("name", ""))]
				_result_color = Color(1.0, 0.72, 0.0)
			else:
				_result_text = "-%d HP  ·  No relic available" % value
				_result_color = Color(1.0, 0.5, 0.2)

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var mc := Color(0.6, 0.25, 1.0)
	var pulse := (sin(_time * 2.5) + 1.0) * 0.5

	if _bg_texture != null:
		draw_texture(_bg_texture, Vector2.ZERO)
	else:
		draw_rect(Rect2(0, 0, 720, 1280), Color(0.02, 0.0, 0.08))
	for x in range(0, 721, 80):
		draw_line(Vector2(x, 0), Vector2(x, 1280), Color(mc.r, mc.g, mc.b, 0.04))
	for y in range(0, 1281, 80):
		draw_line(Vector2(0, y), Vector2(720, y), Color(mc.r, mc.g, mc.b, 0.04))

	draw_circle(Vector2(360, 480), 180.0 + pulse * 18.0, Color(mc.r, mc.g, mc.b, 0.04))
	draw_circle(Vector2(360, 480), 90.0 + pulse * 8.0,  Color(mc.r, mc.g, mc.b, 0.05))

	draw_string(font, Vector2(0, 160), "SYSTEM ANOMALY",
		HORIZONTAL_ALIGNMENT_CENTER, 720, 46, mc)
	draw_string(font, Vector2(0, 210), "UNKNOWN NODE DETECTED",
		HORIZONTAL_ALIGNMENT_CENTER, 720, 18, Color(mc.r, mc.g, mc.b, 0.5))

	# Event card
	var bx := 80.0; var by := 270.0; var bw := 560.0; var bh := 340.0
	draw_rect(Rect2(bx, by, bw, bh), Color(0.06, 0.03, 0.14))
	draw_rect(Rect2(bx, by, bw, 4.0), Color(mc.r, mc.g, mc.b, 0.8 + pulse * 0.2))
	draw_rect(Rect2(bx, by, bw, bh), Color(mc.r, mc.g, mc.b, 0.22 + pulse * 0.08), false, 1.5)

	if not _applied:
		var title: String = str(_event.get("title", "???"))
		var flavor: String = str(_event.get("flavor", ""))
		draw_string(font, Vector2(bx, by + 68.0), title,
			HORIZONTAL_ALIGNMENT_CENTER, bw, 30, mc)
		draw_line(Vector2(bx + 40.0, by + 84.0), Vector2(bx + bw - 40.0, by + 84.0),
			Color(mc.r, mc.g, mc.b, 0.28), 1.0)

		# Simple word-wrap flavor text
		var words := flavor.split(" ")
		var line := ""
		var ly := by + 132.0
		for w: String in words:
			var test := (line + " " + w).strip_edges()
			if test.length() > 36:
				draw_string(font, Vector2(bx, ly), line,
					HORIZONTAL_ALIGNMENT_CENTER, bw, 17, Color(0.72, 0.68, 0.9))
				ly += 28.0
				line = w
			else:
				line = test
		if line != "":
			draw_string(font, Vector2(bx, ly), line,
				HORIZONTAL_ALIGNMENT_CENTER, bw, 17, Color(0.72, 0.68, 0.9))

		var preview := _effect_preview()
		draw_string(font, Vector2(bx, by + bh - 30.0), preview,
			HORIZONTAL_ALIGNMENT_CENTER, bw, 20, Color(mc.r, mc.g, mc.b, 0.75))
	else:
		draw_string(font, Vector2(bx, by + bh / 2.0 + 8.0), _result_text,
			HORIZONTAL_ALIGNMENT_CENTER, bw, 22, _result_color)
		draw_string(font, Vector2(0, 660.0), "HP: %d / %d" % [GameState.player_hp, GameState.player_max_hp],
			HORIZONTAL_ALIGNMENT_CENTER, 720, 18, Color(0.3, 1.0, 0.4))

func _effect_preview() -> String:
	var effect: String = _event.get("effect", "")
	var value: int = int(_event.get("value", 0))
	match effect:
		"heal":      return "+%d HP" % value
		"heal_full": return "RESTORE ALL HP"
		"max_hp":    return "MAX HP +%d" % value
		"relic":     return "OBTAIN RELIC"
		"card":      return "OBTAIN PROGRAM"
		"damage":    return "-%d HP" % value
		"trade":
			return "-%d HP  ·  OBTAIN RELIC" % value
	return "???"
