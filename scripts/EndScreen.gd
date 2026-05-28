extends Node2D

var _time := 0.0
var _final_duration := 0.0
var _bg_win_texture: Texture2D = null
var _bg_lose_texture: Texture2D = null

func _ready() -> void:
	_final_duration = GameState.get_run_duration()
	var wp := "res://assets/bg/bg_end_win.svg"
	var lp := "res://assets/bg/bg_end_lose.svg"
	if ResourceLoader.exists(wp):
		_bg_win_texture = load(wp)
	if ResourceLoader.exists(lp):
		_bg_lose_texture = load(lp)

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	var tapped: bool = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) \
					or (event is InputEventScreenTouch and event.pressed)
	if tapped:
		GameState.start_new_run()
		Transition.fade_to("res://scenes/MapScreen.tscn")

func _draw() -> void:
	var won: bool = GameState.run_won
	var font := ThemeDB.fallback_font
	var ac := Color(0.0, 1.0, 0.55) if won else Color(1.0, 0.15, 0.15)

	# Background
	var bg_tex := _bg_win_texture if won else _bg_lose_texture
	if bg_tex != null:
		draw_texture(bg_tex, Vector2.ZERO)
	else:
		draw_rect(Rect2(0, 0, 720, 1280), Color(0.02, 0.0, 0.06))

	# Scanlines
	for y in range(0, 1280, 5):
		draw_line(Vector2(0, y), Vector2(720, y), Color(0, 0, 0, 0.18), 1.0)

	# Grid
	for x in range(0, 721, 80):
		draw_line(Vector2(x, 0), Vector2(x, 1280), Color(ac.r, ac.g, ac.b, 0.04))
	for y in range(0, 1281, 80):
		draw_line(Vector2(0, y), Vector2(720, y), Color(ac.r, ac.g, ac.b, 0.04))

	# Glow behind header
	draw_circle(Vector2(360, 280), 180, Color(ac.r, ac.g, ac.b, 0.07))
	draw_circle(Vector2(360, 280), 100, Color(ac.r, ac.g, ac.b, 0.06))

	# Header
	var header := "RUN COMPLETE" if won else "SYSTEM FAILURE"
	draw_string(font, Vector2(0, 260), header,
		HORIZONTAL_ALIGNMENT_CENTER, 720, 54, ac)
	var sub := "TARGET ELIMINATED" if won else "NEURAL BREACH FAILED"
	draw_string(font, Vector2(0, 308), sub,
		HORIZONTAL_ALIGNMENT_CENTER, 720, 20, Color(ac.r, ac.g, ac.b, 0.55))

	# Stats box
	var bx := 60.0; var by := 360.0; var bw := 600.0; var bh := 380.0
	draw_rect(Rect2(bx, by, bw, bh), Color(0.04, 0.04, 0.12, 0.95))
	draw_rect(Rect2(bx, by, bw, bh), Color(ac.r, ac.g, ac.b, 0.25), false, 1.5)
	draw_rect(Rect2(bx, by, bw, 3), Color(ac.r, ac.g, ac.b, 0.8))

	var lx := bx + 36.0
	var vx := bx + bw - 36.0
	var lc := Color(0.55, 0.60, 0.82)
	var vc := Color(1.0, 1.0, 1.0)
	var row_h := 76.0
	var sy := by + 56.0

	_stat(font, lx, vx, sy,           "WĘZŁY UKOŃCZONE", "%d" % GameState.nodes_cleared, lc, vc)
	_stat(font, lx, vx, sy + row_h,   "ZADANY DAMAGE",   "%d" % GameState.total_damage_dealt, lc, vc)
	_stat(font, lx, vx, sy + row_h*2, "HP POZOSTAŁE",
		"%d / %d" % [maxi(0, GameState.player_hp), GameState.player_max_hp], lc,
		Color(0.3, 1.0, 0.4) if GameState.player_hp > 0 else Color(1.0, 0.3, 0.3))
	var dur := _final_duration
	var mins: int = int(dur / 60.0)
	var secs: int = int(dur) % 60
	_stat(font, lx, vx, sy + row_h*3, "CZAS RUNU",
		"%d:%02d" % [mins, secs], lc, vc)

	# Separator
	draw_line(Vector2(bx + 20, by + bh - 48), Vector2(bx + bw - 20, by + bh - 48),
		Color(ac.r, ac.g, ac.b, 0.2), 1.0)

	# Relics section
	if GameState.relics.size() > 0:
		draw_string(font, Vector2(0, 780), "RELICS ACQUIRED",
			HORIZONTAL_ALIGNMENT_CENTER, 720, 14, Color(ac.r, ac.g, ac.b, 0.5))
		var total_rw := GameState.relics.size() * 86.0 - 10.0
		var rx := (720.0 - total_rw) / 2.0
		for ri in GameState.relics.size():
			var relic: Dictionary = GameState.relics[ri]
			var rc: Color = relic.get("color", Color(0.7, 0.7, 0.9))
			var chip_x := rx + ri * 86.0
			draw_rect(Rect2(chip_x, 792.0, 76.0, 38.0), Color(rc.r * 0.10, rc.g * 0.10, rc.b * 0.10))
			draw_rect(Rect2(chip_x, 792.0, 76.0, 3.0), Color(rc.r, rc.g, rc.b, 0.8))
			draw_rect(Rect2(chip_x, 792.0, 76.0, 38.0), Color(rc.r, rc.g, rc.b, 0.3), false, 1.0)
			draw_string(font, Vector2(chip_x, 812.0), str(relic.get("name", "")),
				HORIZONTAL_ALIGNMENT_CENTER, 76.0, 11, Color(rc.r, rc.g, rc.b))

	# Tap to restart — pulsuje
	var pulse := 0.72 + sin(_time * 2.8) * 0.28
	draw_string(font, Vector2(0, 900), "— TAP TO START NEW RUN —",
		HORIZONTAL_ALIGNMENT_CENTER, 720, 22, Color(ac.r, ac.g, ac.b, pulse))

	# NEURAL BREACH branding
	draw_string(font, Vector2(0, 1040), "NEURAL BREACH",
		HORIZONTAL_ALIGNMENT_CENTER, 720, 16, Color(ac.r, ac.g, ac.b, 0.25))

func _stat(font: Font, lx: float, vx: float, y: float,
		label: String, value: String, lc: Color, vc: Color) -> void:
	draw_string(font, Vector2(lx, y), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 20, lc)
	draw_string(font, Vector2(lx, y), value,
		HORIZONTAL_ALIGNMENT_RIGHT, vx - lx, 30, vc)
