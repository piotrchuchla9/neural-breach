extends Node2D

const CARD_W := 195.0
const CARD_H := 260.0
const CARD_Y := 370.0
const DECK_MAX := 5

var _hovered := -1
var _time := 0.0
var _card_offsets: Array[float] = []
var _bg_texture: Texture2D = null
var _card_art: Dictionary = {}

func _ready() -> void:
	var bg_path := "res://assets/bg/bg_reward.svg"
	if ResourceLoader.exists(bg_path):
		_bg_texture = load(bg_path)
	for prog: Dictionary in GameState.reward_choices:
		var id: String = prog.get("id", "")
		if id not in _card_art:
			var p := "res://assets/cards/card_%s.svg" % id
			if ResourceLoader.exists(p):
				_card_art[id] = load(p)
	_build_buttons()
	var n := GameState.reward_choices.size()
	_card_offsets.resize(n)
	_card_offsets.fill(320.0)
	for i in n:
		var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_method(func(v: float) -> void: _card_offsets[i] = v; queue_redraw(),
			320.0, 0.0, 0.35).set_delay(i * 0.08)

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _build_buttons() -> void:
	var choices := GameState.reward_choices
	var total_w := choices.size() * CARD_W + (choices.size() - 1) * 16.0
	var start_x := (720.0 - total_w) / 2.0
	var deck_full := GameState.player_deck.size() >= DECK_MAX

	for i in choices.size():
		var prog := choices[i]
		var btn := Button.new()
		btn.size = Vector2(CARD_W, CARD_H)
		btn.position = Vector2(start_x + i * (CARD_W + 16.0), CARD_Y)
		btn.text = ""
		btn.flat = true
		btn.disabled = deck_full
		var style := StyleBoxEmpty.new()
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", style)
		btn.add_theme_stylebox_override("pressed", style)
		var prog_ref := prog
		var idx := i
		btn.pressed.connect(func(): _pick(prog_ref))
		btn.mouse_entered.connect(func(): _hovered = idx; queue_redraw())
		btn.mouse_exited.connect(func(): _hovered = -1; queue_redraw())
		add_child(btn)

	# Skip button
	var skip_btn := Button.new()
	skip_btn.text = "— SKIP —"
	skip_btn.size = Vector2(220, 52)
	skip_btn.position = Vector2(250, 710)
	skip_btn.add_theme_font_size_override("font_size", 18)
	skip_btn.add_theme_color_override("font_color", Color(0.5, 0.55, 0.75))
	skip_btn.add_theme_color_override("font_hover_color", Color(0.75, 0.8, 1.0))
	var skip_style := StyleBoxFlat.new()
	skip_style.bg_color = Color(0.04, 0.05, 0.14)
	skip_style.border_color = Color(0.3, 0.35, 0.55, 0.5)
	skip_style.set_border_width_all(1)
	skip_style.set_corner_radius_all(8)
	skip_btn.add_theme_stylebox_override("normal", skip_style)
	var skip_hover := skip_style.duplicate() as StyleBoxFlat
	skip_hover.border_color = Color(0.5, 0.55, 0.85, 0.8)
	skip_btn.add_theme_stylebox_override("hover", skip_hover)
	skip_btn.pressed.connect(func(): GameState.skip_reward())
	add_child(skip_btn)

func _pick(prog: Dictionary) -> void:
	SoundManager.card_pick()
	GameState.pick_reward(prog)

func _draw() -> void:
	var font := ThemeDB.fallback_font

	# Background
	if _bg_texture != null:
		draw_texture(_bg_texture, Vector2.ZERO)
	else:
		draw_rect(Rect2(0, 0, 720, 1280), Color(0.02, 0.0, 0.08))
	for x in range(0, 721, 80):
		draw_line(Vector2(x, 0), Vector2(x, 1280), Color(0.0, 1.0, 0.6, 0.04))
	for y in range(0, 1281, 80):
		draw_line(Vector2(0, y), Vector2(720, y), Color(0.0, 1.0, 0.6, 0.04))

	# Header
	draw_string(font, Vector2(0, 160), "PROGRAM ACQUIRED",
		HORIZONTAL_ALIGNMENT_CENTER, 720, 46, Color(0.0, 1.0, 0.6))
	draw_string(font, Vector2(0, 210), "CHOOSE ONE TO ADD TO YOUR DECK",
		HORIZONTAL_ALIGNMENT_CENTER, 720, 20, Color(0.0, 1.0, 0.6, 0.5))

	# Deck count
	var deck_size := GameState.player_deck.size()
	var deck_color := Color(1.0, 0.4, 0.1) if deck_size >= DECK_MAX else Color(0.5, 0.55, 0.75)
	draw_string(font, Vector2(0, 248), "DECK: %d / %d programs" % [deck_size, DECK_MAX],
		HORIZONTAL_ALIGNMENT_CENTER, 720, 17, deck_color)
	if deck_size >= DECK_MAX:
		draw_string(font, Vector2(0, 272), "DECK FULL — use Rest node to remove a program",
			HORIZONTAL_ALIGNMENT_CENTER, 720, 13, Color(1.0, 0.4, 0.1, 0.7))

	# Cards
	var choices := GameState.reward_choices
	var total_w := choices.size() * CARD_W + (choices.size() - 1) * 16.0
	var start_x := (720.0 - total_w) / 2.0

	for i in choices.size():
		var prog: Dictionary = choices[i]
		var cx := start_x + i * (CARD_W + 16.0)
		var cy := CARD_Y + (_card_offsets[i] if i < _card_offsets.size() else 0.0)
		var hover := i == _hovered
		var pulse := (sin(_time * 3.5) + 1.0) * 0.5
		var pc: Color = prog.get("color", Color(0.5, 0.5, 0.9))

		# Glow on hover
		if hover:
			draw_rect(Rect2(cx - 6, cy - 6, CARD_W + 12, CARD_H + 12),
				Color(pc.r, pc.g, pc.b, 0.12 + pulse * 0.1))

		# Card background
		draw_rect(Rect2(cx, cy, CARD_W, CARD_H), Color(0.05, 0.05, 0.16))

		# Top color bar
		draw_rect(Rect2(cx, cy, CARD_W, 5), Color(pc.r, pc.g, pc.b, 0.9))

		# Card art
		var art: Texture2D = _card_art.get(prog.get("id", ""), null)
		if art != null:
			draw_texture_rect(art, Rect2(cx + 2, cy + 6, CARD_W - 4, 34), false)

		# Border
		var border_a := 0.6 + pulse * 0.4 if hover else 0.25
		draw_rect(Rect2(cx, cy, CARD_W, CARD_H), Color(pc.r, pc.g, pc.b, border_a), false, 1.5)

		# Program name
		draw_string(font, Vector2(cx, cy + 58), prog.get("name", ""),
			HORIZONTAL_ALIGNMENT_CENTER, CARD_W, 18, Color(pc.r, pc.g, pc.b))

		# Divider
		draw_line(Vector2(cx + 16, cy + 70), Vector2(cx + CARD_W - 16, cy + 70),
			Color(pc.r, pc.g, pc.b, 0.3), 1.0)

		# Stats
		var sy := cy + 94.0
		_card_stat(font, cx, sy,       "DMG",    "%d / hit" % prog.get("damage", 0), pc)
		_card_stat(font, cx, sy + 40,  "SPEED",  "%.0f" % prog.get("speed", 0), pc)
		_card_stat(font, cx, sy + 80,  "BOUNCE", "%.0f%%" % (prog.get("bounce", 0) * 100), pc)
		_card_stat(font, cx, sy + 120, "GRAV",   "%.1f×" % prog.get("gravity_scale", 0), pc)

		# Desc
		draw_string(font, Vector2(cx, cy + CARD_H - 30),
			prog.get("desc", "").replace("\n", "  "),
			HORIZONTAL_ALIGNMENT_CENTER, CARD_W, 14, Color(0.6, 0.65, 0.85))

	# Relic reward (elite only)
	if not GameState.pending_relic.is_empty():
		var relic: Dictionary = GameState.pending_relic
		var rc: Color = relic.get("color", Color(0.8, 0.6, 1.0))
		var rx := 120.0; var ry := 680.0; var rw := 480.0; var rh := 80.0
		draw_rect(Rect2(rx, ry, rw, rh), Color(0.05, 0.04, 0.14))
		draw_rect(Rect2(rx, ry, rw, 3), Color(rc.r, rc.g, rc.b, 0.9))
		draw_rect(Rect2(rx, ry, rw, rh), Color(rc.r, rc.g, rc.b, 0.3), false, 1.5)
		draw_string(font, Vector2(rx, ry + 26), "RELIC: " + str(relic.get("name", "")),
			HORIZONTAL_ALIGNMENT_CENTER, rw, 18, Color(rc.r, rc.g, rc.b))
		draw_string(font, Vector2(rx, ry + 50), str(relic.get("desc", "")),
			HORIZONTAL_ALIGNMENT_CENTER, rw, 14, Color(0.7, 0.75, 0.95))
		draw_string(font, Vector2(rx, ry + 68), "obtained automatically",
			HORIZONTAL_ALIGNMENT_CENTER, rw, 11, Color(rc.r, rc.g, rc.b, 0.45))

	# Hint
	draw_string(font, Vector2(0, 790), "TAP A CARD TO SELECT",
		HORIZONTAL_ALIGNMENT_CENTER, 720, 18, Color(0.5, 0.55, 0.75, 0.7))

func _card_stat(font: Font, cx: float, y: float, label: String, value: String, pc: Color) -> void:
	draw_string(font, Vector2(cx + 16, y), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.5, 0.55, 0.75))
	draw_string(font, Vector2(cx + 16, y), value,
		HORIZONTAL_ALIGNMENT_RIGHT, CARD_W - 32, 17, Color(pc.r, pc.g, pc.b))
