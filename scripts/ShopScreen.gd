extends Node2D

const CARD_W    := 195.0
const CARD_H    := 240.0
const CARD_Y    := 295.0
const BUY_COST  := 15
const SELL_COST := 15
const DECK_MAX  := 5

const SELL_Y       := 590.0
const SELL_STRIP_H := 52.0
const SELL_GAP     := 8.0

var _hovered := -1
var _time    := 0.0
var _card_offsets: Array[float] = []
var _bought: Array[bool] = []
var _bg_texture: Texture2D = null
var _card_art: Dictionary = {}

func _load_card_arts() -> void:
	for prog: Dictionary in GameState.shop_choices:
		var id: String = prog.get("id", "")
		if id not in _card_art:
			var p := "res://assets/cards/card_%s.svg" % id
			if ResourceLoader.exists(p):
				_card_art[id] = load(p)

func _ready() -> void:
	var bg_path := "res://assets/bg/bg_shop.svg"
	if ResourceLoader.exists(bg_path):
		_bg_texture = load(bg_path)
	_load_card_arts()
	var n := GameState.shop_choices.size()
	_bought.resize(n)
	_bought.fill(false)
	_card_offsets.resize(n)
	_card_offsets.fill(320.0)
	for i in n:
		var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_method(func(v: float) -> void: _card_offsets[i] = v; queue_redraw(),
			320.0, 0.0, 0.35).set_delay(i * 0.08)
	_build_buttons()

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _build_buttons() -> void:
	var choices := GameState.shop_choices
	var total_w := choices.size() * CARD_W + (choices.size() - 1) * 16.0
	var start_x := (720.0 - total_w) / 2.0

	for i in choices.size():
		var btn := Button.new()
		btn.size = Vector2(CARD_W, CARD_H)
		btn.position = Vector2(start_x + i * (CARD_W + 16.0), CARD_Y)
		btn.flat = true
		btn.text = ""
		var empty := StyleBoxEmpty.new()
		btn.add_theme_stylebox_override("normal", empty)
		btn.add_theme_stylebox_override("hover",   empty)
		btn.add_theme_stylebox_override("pressed", empty)
		var prog_ref := choices[i]
		var idx := i
		btn.pressed.connect(func(): _try_buy(idx, prog_ref))
		btn.mouse_entered.connect(func(): _hovered = idx; queue_redraw())
		btn.mouse_exited.connect(func(): _hovered = -1; queue_redraw())
		add_child(btn)

	var leave_btn := Button.new()
	leave_btn.text = "— LEAVE SHOP —"
	leave_btn.size = Vector2(220, 52)
	leave_btn.position = Vector2(250, 980)
	leave_btn.add_theme_font_size_override("font_size", 18)
	leave_btn.add_theme_color_override("font_color",       Color(0.5, 0.55, 0.75))
	leave_btn.add_theme_color_override("font_hover_color", Color(0.75, 0.8, 1.0))
	var style := StyleBoxFlat.new()
	style.bg_color      = Color(0.06, 0.05, 0.02)
	style.border_color  = Color(0.5, 0.4, 0.1, 0.5)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	leave_btn.add_theme_stylebox_override("normal", style)
	var hover_s := style.duplicate() as StyleBoxFlat
	hover_s.border_color = Color(0.8, 0.65, 0.1, 0.8)
	leave_btn.add_theme_stylebox_override("hover", hover_s)
	leave_btn.pressed.connect(func(): GameState.complete_shop_node())
	add_child(leave_btn)

func _try_buy(idx: int, prog: Dictionary) -> void:
	if _bought[idx]:
		return
	if GameState.player_deck.size() >= DECK_MAX:
		return
	if GameState.player_hp <= BUY_COST:
		return
	GameState.buy_card(prog, BUY_COST)
	_bought[idx] = true
	SoundManager.shop_buy()
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	var tapped := false
	var tap_pos := Vector2.ZERO
	if event is InputEventMouseButton:
		var me := event as InputEventMouseButton
		if me.button_index == MOUSE_BUTTON_LEFT and me.pressed:
			tapped = true
			tap_pos = me.position
	elif event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed:
			tapped = true
			tap_pos = te.position
	if not tapped:
		return
	# Sell strip hit-test
	var deck := GameState.player_deck
	for i in deck.size():
		var strip_y := SELL_Y + 40.0 + i * (SELL_STRIP_H + SELL_GAP)
		var sell_rect := Rect2(490.0, strip_y + 9.0, 160.0, 32.0)
		if sell_rect.has_point(tap_pos):
			if deck.size() > 1:
				GameState.player_hp = maxi(1, GameState.player_hp - SELL_COST)
				GameState.player_deck.remove_at(i)
				SoundManager.shop_remove()
				queue_redraw()
			return

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var gc   := Color(1.0, 0.82, 0.0)

	# Background
	if _bg_texture != null:
		draw_texture(_bg_texture, Vector2.ZERO)
	else:
		draw_rect(Rect2(0, 0, 720, 1280), Color(0.03, 0.02, 0.0))
	for x in range(0, 721, 80):
		draw_line(Vector2(x, 0), Vector2(x, 1280), Color(gc.r, gc.g, gc.b, 0.04))
	for y in range(0, 1281, 80):
		draw_line(Vector2(0, y), Vector2(720, y), Color(gc.r, gc.g, gc.b, 0.04))

	# Header
	draw_string(font, Vector2(0, 145), "BLACK MARKET",
		HORIZONTAL_ALIGNMENT_CENTER, 720, 44, gc)
	draw_string(font, Vector2(0, 192), "PURCHASE PROGRAMS WITH HP",
		HORIZONTAL_ALIGNMENT_CENTER, 720, 18, Color(gc.r, gc.g, gc.b, 0.5))

	var deck_size := GameState.player_deck.size()
	var hp_color := Color(1.0, 0.3, 0.3) if GameState.player_hp <= BUY_COST else Color(0.5, 0.55, 0.75)
	draw_string(font, Vector2(0, 230), "HP: %d / %d   Buy: -%d HP   Remove: -%d HP" % [
			GameState.player_hp, GameState.player_max_hp, BUY_COST, SELL_COST],
		HORIZONTAL_ALIGNMENT_CENTER, 720, 16, hp_color)
	if deck_size >= DECK_MAX:
		draw_string(font, Vector2(0, 254), "DECK FULL — sell a program first",
			HORIZONTAL_ALIGNMENT_CENTER, 720, 13, Color(1.0, 0.4, 0.1, 0.7))

	# Buy cards
	var choices := GameState.shop_choices
	var total_w := choices.size() * CARD_W + (choices.size() - 1) * 16.0
	var start_x := (720.0 - total_w) / 2.0

	for i in choices.size():
		var prog: Dictionary = choices[i]
		var cx    := start_x + i * (CARD_W + 16.0)
		var cy    := CARD_Y + (_card_offsets[i] if i < _card_offsets.size() else 0.0)
		var hover := i == _hovered
		var bought := _bought[i]
		var can_buy := not bought and deck_size < DECK_MAX and GameState.player_hp > BUY_COST
		var pulse   := (sin(_time * 3.5) + 1.0) * 0.5
		var pc: Color = prog.get("color", Color(0.5, 0.5, 0.9)) if not bought else Color(0.25, 0.25, 0.28)

		if hover and can_buy:
			draw_rect(Rect2(cx - 6, cy - 6, CARD_W + 12, CARD_H + 12),
				Color(pc.r, pc.g, pc.b, 0.12 + pulse * 0.1))
		draw_rect(Rect2(cx, cy, CARD_W, CARD_H), Color(0.05, 0.05, 0.12))
		draw_rect(Rect2(cx, cy, CARD_W, 5),      Color(pc.r, pc.g, pc.b, 0.9))
		var art: Texture2D = _card_art.get(prog.get("id", ""), null)
		if art != null:
			draw_texture_rect(art, Rect2(cx + 2, cy + 6, CARD_W - 4, 28), false)
		var border_a := 0.6 + pulse * 0.4 if (hover and can_buy) else 0.22
		draw_rect(Rect2(cx, cy, CARD_W, CARD_H), Color(pc.r, pc.g, pc.b, border_a), false, 1.5)
		draw_string(font, Vector2(cx, cy + 52), prog.get("name", ""),
			HORIZONTAL_ALIGNMENT_CENTER, CARD_W, 17, Color(pc.r, pc.g, pc.b))
		draw_line(Vector2(cx + 14, cy + 64), Vector2(cx + CARD_W - 14, cy + 64),
			Color(pc.r, pc.g, pc.b, 0.3), 1.0)

		if bought:
			draw_string(font, Vector2(cx, cy + CARD_H / 2.0 + 10), "ACQUIRED",
				HORIZONTAL_ALIGNMENT_CENTER, CARD_W, 22, Color(0.28, 0.28, 0.32))
		else:
			var sy := cy + 80.0
			_card_stat(font, cx, sy,       "DMG",    "%d / hit" % prog.get("damage", 0), pc)
			_card_stat(font, cx, sy + 34,  "SPEED",  "%.0f" % prog.get("speed", 0), pc)
			_card_stat(font, cx, sy + 68,  "BOUNCE", "%.0f%%" % (prog.get("bounce", 0) * 100), pc)
			_card_stat(font, cx, sy + 102, "GRAV",   "%.1f×" % prog.get("gravity_scale", 0), pc)
			var cost_c := Color(0.3, 0.3, 0.35) if not can_buy else gc
			var bx2    := cx + CARD_W / 2.0 - 38.0
			draw_rect(Rect2(bx2, cy + CARD_H - 42.0, 76.0, 26.0),
				Color(cost_c.r * 0.15, cost_c.g * 0.15, cost_c.b * 0.08))
			draw_rect(Rect2(bx2, cy + CARD_H - 42.0, 76.0, 26.0),
				Color(cost_c.r, cost_c.g, cost_c.b, 0.4), false, 1.0)
			draw_string(font, Vector2(bx2, cy + CARD_H - 20.0), "-%d HP" % BUY_COST,
				HORIZONTAL_ALIGNMENT_CENTER, 76.0, 15, cost_c)

	# Divider + sell section
	draw_line(Vector2(40, SELL_Y), Vector2(680, SELL_Y), Color(gc.r, gc.g, gc.b, 0.18), 1.0)
	draw_string(font, Vector2(0, SELL_Y + 24.0), "REMOVE PROGRAMS — -%d HP EACH" % SELL_COST,
		HORIZONTAL_ALIGNMENT_CENTER, 720, 14, Color(1.0, 0.4, 0.1, 0.7))

	var deck := GameState.player_deck
	for i in deck.size():
		var prog: Dictionary = deck[i]
		var pc: Color = prog.get("color", Color(0.5, 0.5, 0.9))
		var strip_y := SELL_Y + 40.0 + i * (SELL_STRIP_H + SELL_GAP)
		draw_rect(Rect2(50.0, strip_y, 620.0, SELL_STRIP_H), Color(0.04, 0.04, 0.10))
		draw_rect(Rect2(50.0, strip_y, 4.0,   SELL_STRIP_H), Color(pc.r, pc.g, pc.b, 0.85))
		draw_rect(Rect2(50.0, strip_y, 620.0, SELL_STRIP_H), Color(pc.r, pc.g, pc.b, 0.18), false, 1.0)
		draw_string(font, Vector2(64.0, strip_y + 18.0), str(prog.get("name", "")),
			HORIZONTAL_ALIGNMENT_LEFT, 200.0, 15, Color(pc.r, pc.g, pc.b))
		draw_string(font, Vector2(64.0, strip_y + 36.0),
			"DMG:%d  CD:%d  SPD:%.0f" % [prog.get("damage", 0), prog.get("cooldown", 0), prog.get("speed", 0)],
			HORIZONTAL_ALIGNMENT_LEFT, 300.0, 11, Color(0.5, 0.55, 0.75))
		# Sell button
		var can_sell := deck.size() > 1
		var sell_c := gc if can_sell else Color(0.3, 0.3, 0.35)
		draw_rect(Rect2(490.0, strip_y + 9.0, 160.0, 32.0),
			Color(sell_c.r * 0.12, sell_c.g * 0.12, sell_c.b * 0.06))
		draw_rect(Rect2(490.0, strip_y + 9.0, 160.0, 32.0),
			Color(sell_c.r, sell_c.g, sell_c.b, 0.4), false, 1.0)
		var sell_txt := "REMOVE  -%d HP" % SELL_COST if can_sell else "LAST CARD"
		draw_string(font, Vector2(490.0, strip_y + 30.0), sell_txt,
			HORIZONTAL_ALIGNMENT_CENTER, 160.0, 13, sell_c)

func _card_stat(font: Font, cx: float, y: float, label: String, value: String, pc: Color) -> void:
	draw_string(font, Vector2(cx + 14, y), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.5, 0.55, 0.75))
	draw_string(font, Vector2(cx + 14, y), value,
		HORIZONTAL_ALIGNMENT_RIGHT, CARD_W - 28.0, 15, Color(pc.r, pc.g, pc.b))
