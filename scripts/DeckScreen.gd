extends Node2D

const CARD_W := 185.0
const CARD_H := 245.0
const CARD_GAP := 14.0

var _time := 0.0
var _hovered := -1
var _bg_texture: Texture2D = null
var _card_art: Dictionary = {}

func _ready() -> void:
	var bg_path := "res://assets/bg/bg_deck.svg"
	if ResourceLoader.exists(bg_path):
		_bg_texture = load(bg_path)
	for prog: Dictionary in GameState.player_deck:
		var id: String = prog.get("id", "")
		if id not in _card_art:
			var p := "res://assets/cards/card_%s.svg" % id
			if ResourceLoader.exists(p):
				_card_art[id] = load(p)
	_build_back_button()

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _build_back_button() -> void:
	var btn := Button.new()
	btn.text = "← BACK TO MAP"
	btn.size = Vector2(240, 52)
	btn.position = Vector2(240, 1190)
	btn.add_theme_font_size_override("font_size", 18)
	btn.add_theme_color_override("font_color", Color(0.5, 0.55, 0.75))
	btn.add_theme_color_override("font_hover_color", Color(0.75, 0.8, 1.0))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.14)
	style.border_color = Color(0.3, 0.35, 0.55, 0.5)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	btn.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate() as StyleBoxFlat
	hover.border_color = Color(0.5, 0.55, 0.85, 0.8)
	btn.add_theme_stylebox_override("hover", hover)
	btn.pressed.connect(func(): Transition.fade_to("res://scenes/MapScreen.tscn"))
	add_child(btn)

	# Invisible hover-detection buttons over each card
	var deck := GameState.player_deck
	var layout := _card_layout(deck.size())
	for i in deck.size():
		var pos: Vector2 = layout[i]
		var card_btn := Button.new()
		card_btn.size = Vector2(CARD_W, CARD_H)
		card_btn.position = pos
		card_btn.flat = true
		card_btn.text = ""
		var empty := StyleBoxEmpty.new()
		card_btn.add_theme_stylebox_override("normal", empty)
		card_btn.add_theme_stylebox_override("hover", empty)
		card_btn.add_theme_stylebox_override("pressed", empty)
		var idx := i
		card_btn.mouse_entered.connect(func(): _hovered = idx; queue_redraw())
		card_btn.mouse_exited.connect(func(): _hovered = -1; queue_redraw())
		add_child(card_btn)

func _card_layout(n: int) -> Array[Vector2]:
	var result: Array[Vector2] = []
	if n <= 3:
		var total_w := n * CARD_W + (n - 1) * CARD_GAP
		var sx := (720.0 - total_w) / 2.0
		for i in n:
			result.append(Vector2(sx + i * (CARD_W + CARD_GAP), 270.0))
	else:
		var row1 := 3
		var row2 := n - 3
		var total1 := row1 * CARD_W + (row1 - 1) * CARD_GAP
		var sx1 := (720.0 - total1) / 2.0
		for i in row1:
			result.append(Vector2(sx1 + i * (CARD_W + CARD_GAP), 220.0))
		var total2 := row2 * CARD_W + (row2 - 1) * CARD_GAP
		var sx2 := (720.0 - total2) / 2.0
		for i in row2:
			result.append(Vector2(sx2 + i * (CARD_W + CARD_GAP), 490.0))
	return result

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var deck := GameState.player_deck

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
	draw_string(font, Vector2(0, 130), "YOUR DECK",
		HORIZONTAL_ALIGNMENT_CENTER, 720, 46, Color(0.0, 1.0, 0.6))
	draw_string(font, Vector2(0, 178), "%d / 5 programs loaded" % deck.size(),
		HORIZONTAL_ALIGNMENT_CENTER, 720, 18, Color(0.0, 1.0, 0.6, 0.45))

	# Cards
	var layout := _card_layout(deck.size())
	for i in deck.size():
		var prog: Dictionary = deck[i]
		var pos: Vector2 = layout[i]
		_draw_card(font, prog, pos, i == _hovered)

	# Relics section
	var relic_y := 780.0 if deck.size() <= 3 else 758.0
	if GameState.relics.size() > 0:
		draw_string(font, Vector2(0, relic_y), "ACTIVE RELICS",
			HORIZONTAL_ALIGNMENT_CENTER, 720, 14, Color(0.5, 0.55, 0.75, 0.6))
		var strip_y := relic_y + 18.0
		for ri in GameState.relics.size():
			var relic: Dictionary = GameState.relics[ri]
			var rc: Color = relic.get("color", Color(0.7, 0.7, 0.9))
			var col: int = ri % 2
			var row: int = ri >> 1
			var sx := 30.0 + col * 335.0
			var sy := strip_y + row * 72.0
			draw_rect(Rect2(sx, sy, 310.0, 60.0), Color(rc.r * 0.08, rc.g * 0.08, rc.b * 0.08))
			draw_rect(Rect2(sx, sy, 5.0,   60.0), Color(rc.r, rc.g, rc.b, 0.9))
			draw_rect(Rect2(sx, sy, 310.0, 60.0), Color(rc.r, rc.g, rc.b, 0.22), false, 1.0)
			draw_string(font, Vector2(sx + 14.0, sy + 22.0), str(relic.get("name", "")),
				HORIZONTAL_ALIGNMENT_LEFT, 290.0, 15, Color(rc.r, rc.g, rc.b))
			draw_string(font, Vector2(sx + 14.0, sy + 42.0), str(relic.get("desc", "")),
				HORIZONTAL_ALIGNMENT_LEFT, 290.0, 13, Color(rc.r * 0.75, rc.g * 0.75, rc.b * 0.75, 0.9))
	else:
		draw_string(font, Vector2(0, relic_y + 10.0), "No relics acquired yet",
			HORIZONTAL_ALIGNMENT_CENTER, 720, 14, Color(0.35, 0.35, 0.45))

func _draw_card(font: Font, prog: Dictionary, pos: Vector2, hover: bool) -> void:
	var pc: Color = prog.get("color", Color(0.5, 0.5, 0.9))
	var pulse := (sin(_time * 3.5) + 1.0) * 0.5
	var cx := pos.x; var cy := pos.y

	if hover:
		draw_rect(Rect2(cx - 6, cy - 6, CARD_W + 12, CARD_H + 12),
			Color(pc.r, pc.g, pc.b, 0.10 + pulse * 0.08))

	draw_rect(Rect2(cx, cy, CARD_W, CARD_H), Color(0.05, 0.05, 0.16))
	draw_rect(Rect2(cx, cy, CARD_W, 5), Color(pc.r, pc.g, pc.b, 0.9))
	var art: Texture2D = _card_art.get(prog.get("id", ""), null)
	if art != null:
		draw_texture_rect(art, Rect2(cx + 2, cy + 6, CARD_W - 4, 28), false)
	var border_a := 0.55 + pulse * 0.35 if hover else 0.22
	draw_rect(Rect2(cx, cy, CARD_W, CARD_H), Color(pc.r, pc.g, pc.b, border_a), false, 1.5)

	# Name + upgrade badge
	draw_string(font, Vector2(cx, cy + 52), prog.get("name", ""),
		HORIZONTAL_ALIGNMENT_CENTER, CARD_W, 17, Color(pc.r, pc.g, pc.b))
	var ulvl: int = int(prog.get("upgrade_level", 0))
	if ulvl > 0:
		var badge := "+" if ulvl == 1 else "++"
		var badge_color := Color(0.0, 1.0, 0.6) if ulvl == 1 else Color(1.0, 0.85, 0.0)
		var bx := cx + CARD_W - 32.0; var b_y := cy + 8.0
		draw_rect(Rect2(bx, b_y, 26, 14), Color(badge_color.r * 0.15, badge_color.g * 0.15, badge_color.b * 0.15))
		draw_rect(Rect2(bx, b_y, 26, 14), Color(badge_color.r, badge_color.g, badge_color.b, 0.5), false, 1.0)
		draw_string(font, Vector2(bx, b_y + 11), badge,
			HORIZONTAL_ALIGNMENT_CENTER, 26, 10, badge_color)

	draw_line(Vector2(cx + 14, cy + 62), Vector2(cx + CARD_W - 14, cy + 62),
		Color(pc.r, pc.g, pc.b, 0.25), 1.0)

	# Stats
	var sy := cy + 82.0
	_stat(font, cx, sy,        "DMG",    "%d / hit" % prog.get("damage", 0), pc)
	_stat(font, cx, sy + 38,   "SPEED",  "%.0f" % prog.get("speed", 0), pc)
	_stat(font, cx, sy + 76,   "BOUNCE", "%.0f%%" % (prog.get("bounce", 0) * 100), pc)
	_stat(font, cx, sy + 114,  "GRAV",   "%.1f×" % prog.get("gravity_scale", 0), pc)
	_stat(font, cx, sy + 152,  "CD",     "%d turns" % prog.get("cooldown", 0), pc)

func _stat(font: Font, cx: float, y: float, label: String, value: String, pc: Color) -> void:
	draw_string(font, Vector2(cx + 12, y), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.5, 0.55, 0.75))
	draw_string(font, Vector2(cx + 12, y), value,
		HORIZONTAL_ALIGNMENT_RIGHT, CARD_W - 24, 15, Color(pc.r, pc.g, pc.b))
