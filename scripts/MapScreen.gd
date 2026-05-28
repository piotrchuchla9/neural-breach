extends Node2D

const NODE_R    := 26.0
const BOSS_R    := 36.0
const ROW_H     := 148.0
const MAP_TOP   := 88.0
const COLS_X    := [76.0, 217.0, 360.0, 503.0, 644.0]
const VH        := 1280

var _base_pos: Array[Vector2] = []
var _time       := 0.0
var _scroll_y   := 0.0
var _max_scroll := 0.0
var _bg_texture: Texture2D = null
var _node_icons: Dictionary = {}
var _relic_icons: Dictionary = {}

var _drag_active      := false
var _drag_start_y     := 0.0
var _drag_start_pos   := Vector2.ZERO
var _drag_scroll_start:= 0.0
var _drag_moved       := false
var _scroll_vel       := 0.0

func _ready() -> void:
	if not GameState.run_active:
		GameState.start_new_run()
	_build_base_pos()
	var bottom := MAP_TOP + float(GameState.ROWS) * ROW_H + NODE_R + 20.0
	_max_scroll = maxf(0.0, bottom - VH + 110.0)
	_scroll_to_current()
	_build_deck_button()
	var bg_path := "res://assets/bg/bg_map.svg"
	if ResourceLoader.exists(bg_path):
		_bg_texture = load(bg_path)
	for t: String in ["combat", "rest", "elite", "boss", "shop", "mystery"]:
		var p := "res://assets/map/node_%s.svg" % t
		if ResourceLoader.exists(p):
			_node_icons[t] = load(p)
	for r: Dictionary in RelicData.all():
		var rid: String = r.get("id", "")
		var p := "res://assets/relics/relic_%s.svg" % rid
		if ResourceLoader.exists(p):
			_relic_icons[rid] = load(p)

func _build_deck_button() -> void:
	var btn := Button.new()
	btn.text = "DECK"
	btn.size = Vector2(80, 30)
	btn.position = Vector2(620, VH - 104)
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", Color(0.5, 0.55, 0.75))
	btn.add_theme_color_override("font_hover_color", Color(0.75, 0.8, 1.0))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.14)
	style.border_color = Color(0.3, 0.35, 0.55, 0.5)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate() as StyleBoxFlat
	hover.border_color = Color(0.5, 0.55, 0.85, 0.8)
	btn.add_theme_stylebox_override("hover", hover)
	btn.pressed.connect(func(): Transition.fade_to("res://scenes/DeckScreen.tscn"))
	add_child(btn)

func _build_base_pos() -> void:
	_base_pos.clear()
	for node: Dictionary in GameState.map_nodes:
		var col: int = node["col"]
		var row: int = node["row"]
		var x: float = 360.0 if node["type"] == "boss" else COLS_X[col]
		var y := MAP_TOP + float(GameState.ROWS - row) * ROW_H
		var jx: float = node.get("jx", 0.0)
		var jy: float = node.get("jy", 0.0)
		_base_pos.append(Vector2(x + jx, y + jy))

func _sp(i: int) -> Vector2:
	return _base_pos[i] - Vector2(0, _scroll_y)

func _scroll_to_current() -> void:
	var node := GameState.get_current_node()
	if node.is_empty():
		_scroll_y = _max_scroll
	else:
		var row: int = node.get("row", 0)
		var base_y := MAP_TOP + float(GameState.ROWS - row) * ROW_H
		_scroll_y = clampf(base_y - VH * 0.62, 0.0, _max_scroll)

func _process(delta: float) -> void:
	_time += delta
	if not _drag_active and absf(_scroll_vel) > 5.0:
		_scroll_y = clampf(_scroll_y + _scroll_vel * delta, 0.0, _max_scroll)
		_scroll_vel *= 0.84
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed:
			_drag_active = true
			_drag_start_y = te.position.y
			_drag_start_pos = te.position
			_drag_scroll_start = _scroll_y
			_drag_moved = false
			_scroll_vel = 0.0
		else:
			_drag_active = false
			if not _drag_moved:
				_try_tap(te.position)

	elif event is InputEventMouseButton:
		var me := event as InputEventMouseButton
		if me.button_index == MOUSE_BUTTON_LEFT:
			if me.pressed:
				_drag_active = true
				_drag_start_y = me.position.y
				_drag_start_pos = me.position
				_drag_scroll_start = _scroll_y
				_drag_moved = false
				_scroll_vel = 0.0
			else:
				_drag_active = false
				if not _drag_moved:
					_try_tap(me.position)

	elif event is InputEventScreenDrag and _drag_active:
		var de := event as InputEventScreenDrag
		var dy: float = _drag_start_y - de.position.y
		if absf(dy) > 8.0:
			_drag_moved = true
		if _drag_moved:
			_scroll_y = clampf(_drag_scroll_start + dy, 0.0, _max_scroll)
			_scroll_vel = -de.velocity.y
			queue_redraw()

	elif event is InputEventMouseMotion and _drag_active:
		var mm := event as InputEventMouseMotion
		var dy: float = _drag_start_y - mm.position.y
		if absf(dy) > 8.0:
			_drag_moved = true
		if _drag_moved:
			_scroll_y = clampf(_drag_scroll_start + dy, 0.0, _max_scroll)
			queue_redraw()

func _try_tap(tap_pos: Vector2) -> void:
	if not GameState.run_active:
		GameState.start_new_run()
		_build_base_pos()
		_scroll_to_current()
		queue_redraw()
		return
	for i in GameState.map_nodes.size():
		var node: Dictionary = GameState.map_nodes[i]
		if not node["available"] or node["completed"]:
			continue
		var r := BOSS_R if node["type"] == "boss" else NODE_R
		if tap_pos.distance_to(_sp(i)) <= r + 14.0:
			SoundManager.ui_tap()
			GameState.enter_node(node["id"])
			return

func _draw() -> void:
	_draw_bg()
	_draw_connections()
	_draw_nodes()
	_draw_hud()
	_draw_scrollbar()

func _draw_bg() -> void:
	if _bg_texture != null:
		draw_texture(_bg_texture, Vector2.ZERO)
	else:
		draw_rect(Rect2(0, 0, 720, VH), Color(0.02, 0.0, 0.08))
	var g := Color(0.0, 1.0, 0.6, 0.03)
	for x in range(0, 721, 80):
		draw_line(Vector2(x, 0), Vector2(x, VH), g)
	for y in range(0, VH + 1, 80):
		draw_line(Vector2(0, y), Vector2(720, y), g)

func _draw_connections() -> void:
	for i in GameState.map_nodes.size():
		var node: Dictionary = GameState.map_nodes[i]
		var p1 := _sp(i)
		for conn: int in node["connections"]:
			if conn >= _base_pos.size():
				continue
			var p2 := _sp(conn)
			if (p1.y < -60 and p2.y < -60) or (p1.y > VH + 60 and p2.y > VH + 60):
				continue
			var c := Color(0.15, 0.85, 0.45, 0.55) if node["completed"] \
				else Color(0.25, 0.35, 0.65, 0.22)
			draw_line(p1, p2, c, 2.0)

func _draw_nodes() -> void:
	var font := ThemeDB.fallback_font
	for i in GameState.map_nodes.size():
		var node: Dictionary = GameState.map_nodes[i]
		var pos := _sp(i)
		if pos.y < -60 or pos.y > VH + 60:
			continue
		var available: bool = node["available"] and not node["completed"]
		var done: bool = node["completed"]
		var is_boss: bool = node["type"] == "boss"
		var r := BOSS_R if is_boss else NODE_R
		var base := _node_color(node["type"])
		var alpha := 1.0 if available else (0.42 if done else 0.18)
		var c := Color(base.r, base.g, base.b, alpha)

		if available:
			var pulse := (sin(_time * 4.0) + 1.0) * 0.5
			draw_circle(pos, r + 7.0 + pulse * 9.0, Color(c.r, c.g, c.b, 0.06 + pulse * 0.2))
			_draw_ring(pos, r + 4.0 + pulse * 6.0, Color(c.r, c.g, c.b, 0.3 + pulse * 0.4), 1.5)

		draw_circle(pos, r, Color(c.r * 0.2, c.g * 0.2, c.b * 0.2, alpha))
		_draw_ring(pos, r, c, 3.0 if available else 1.5)

		var icon: Texture2D = _node_icons.get(node["type"], null)
		if icon != null:
			var ir := r * 0.9
			draw_texture_rect(icon, Rect2(pos.x - ir, pos.y - ir, ir * 2.0, ir * 2.0), false, Color(1, 1, 1, alpha))
		else:
			var lbl: String = {"combat":"ATK","rest":"REST","elite":"ELIT","boss":"BOSS","shop":"SHOP","mystery":"???"}.get(node["type"],"?")
			var fs := 20 if is_boss else 14
			draw_string(font, pos + Vector2(-r * 0.62, 5), lbl,
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, alpha))

		# Current position marker
		if node["id"] == GameState.current_node_id:
			var p := (sin(_time * 5.0) + 1.0) * 0.5
			_draw_ring(pos, r + 8, Color(0.0, 1.0, 0.8, 0.7 + p * 0.25), 2.0)

func _draw_ring(pos: Vector2, r: float, color: Color, w: float) -> void:
	for i in 32:
		var a1 := TAU * i / 32.0
		var a2 := TAU * (i + 1) / 32.0
		draw_line(pos + Vector2(cos(a1), sin(a1)) * r,
				  pos + Vector2(cos(a2), sin(a2)) * r, color, w)

func _node_color(type: String) -> Color:
	match type:
		"combat":  return Color(1.0, 0.4, 0.1)
		"rest":    return Color(0.2, 0.9, 0.3)
		"elite":   return Color(0.8, 0.1, 0.9)
		"boss":    return Color(1.0, 0.05, 0.4)
		"shop":    return Color(1.0, 0.82, 0.0)
		"mystery": return Color(0.55, 0.2, 0.9)
	return Color(0.5, 0.5, 0.5)

func _draw_hud() -> void:
	var font := ThemeDB.fallback_font

	# Header
	draw_rect(Rect2(0, 0, 720, 74), Color(0.01, 0.0, 0.06, 0.94))
	draw_line(Vector2(0, 74), Vector2(720, 74), Color(0.0, 1.0, 0.6, 0.18), 1.0)
	draw_string(font, Vector2(0, 46), "NEURAL BREACH",
		HORIZONTAL_ALIGNMENT_CENTER, 720, 32, Color(0, 1, 0.78))
	draw_string(font, Vector2(0, 66), "SELECT YOUR PATH",
		HORIZONTAL_ALIGNMENT_CENTER, 720, 12, Color(0.5, 0.5, 0.9, 0.55))

	# Bottom bar
	var by := VH - 108
	draw_rect(Rect2(0, by, 720, 108), Color(0.01, 0.0, 0.06, 0.94))
	draw_line(Vector2(0, by), Vector2(720, by), Color(0.0, 1.0, 0.6, 0.15), 1.0)

	var hp_r := float(GameState.player_hp) / float(GameState.player_max_hp)
	var hc := Color(0.2, 0.9, 0.3) if hp_r > 0.5 else (Color(1.0, 0.7, 0.0) if hp_r > 0.25 else Color(1.0, 0.2, 0.2))
	draw_string(font, Vector2(24, by + 22), "HP  %d / %d" % [GameState.player_hp, GameState.player_max_hp],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 18, hc)
	var bx := 24.0; var bb := float(by) + 34.0; var bw := 240.0; var bh := 12.0
	draw_rect(Rect2(bx, bb, bw, bh), Color(0.08, 0.03, 0.03))
	draw_rect(Rect2(bx, bb, bw * hp_r, bh), hc)
	draw_rect(Rect2(bx, bb, bw, bh), Color(0.2, 0.5, 0.2), false, 1.0)

	var cur_row := 0
	var cur_node := GameState.get_current_node()
	if not cur_node.is_empty():
		cur_row = int(cur_node.get("row", 0))
	draw_string(font, Vector2(290, by + 22), "DECK: %d / 5" % GameState.player_deck.size(),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.5, 0.55, 0.75))
	draw_string(font, Vector2(290, by + 42), "FLOOR %d / %d" % [cur_row, GameState.ROWS],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.5, 0.55, 0.75))

	# Relics
	for ri in GameState.relics.size():
		var relic: Dictionary = GameState.relics[ri]
		var rc: Color = relic.get("color", Color(0.7, 0.7, 0.9))
		var chip_x := 290.0 + ri * 30.0
		var chip_y := float(by) + 58.0
		draw_rect(Rect2(chip_x, chip_y, 24, 14), Color(rc.r * 0.12, rc.g * 0.12, rc.b * 0.12))
		draw_rect(Rect2(chip_x, chip_y, 24, 14), Color(rc.r, rc.g, rc.b, 0.55), false, 1.0)
		var relic_icon: Texture2D = _relic_icons.get(relic.get("id", ""), null)
		if relic_icon != null:
			draw_texture_rect(relic_icon, Rect2(chip_x + 1, chip_y + 1, 22, 12), false)
		else:
			draw_string(font, Vector2(chip_x, chip_y + 11), str(relic.get("id", "?")).substr(0, 3).to_upper(),
				HORIZONTAL_ALIGNMENT_CENTER, 24, 8, Color(rc.r, rc.g, rc.b))

	# Legend
	var lx := 16.0
	var legend: Array[Array] = [["combat","ATK"],["rest","REST"],["elite","ELIT"],["shop","SHOP"],["mystery","???"],["boss","BOSS"]]
	for entry: Array in legend:
		draw_circle(Vector2(lx + 8, float(by) + 72.0), 7.0, _node_color(str(entry[0])))
		draw_string(font, Vector2(lx + 20, float(by) + 78.0), str(entry[1]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.7, 0.7, 0.85))
		lx += 112.0

	if not GameState.run_active:
		draw_rect(Rect2(0, VH - 52, 720, 52), Color(0.05, 0.0, 0.0, 0.92))
		draw_string(font, Vector2(0, VH - 18), "SYSTEM FAILURE — TAP TO START NEW RUN",
			HORIZONTAL_ALIGNMENT_CENTER, 720, 18, Color(1.0, 0.3, 0.3))

func _draw_scrollbar() -> void:
	if _max_scroll <= 0.0:
		return
	var track_top := 80.0
	var track_bot := float(VH) - 112.0
	var track_h := track_bot - track_top
	var ratio := _scroll_y / _max_scroll
	var thumb_h := maxf(40.0, track_h * (float(VH) / (float(VH) + _max_scroll)))
	var thumb_y := track_top + ratio * (track_h - thumb_h)
	draw_line(Vector2(712, track_top), Vector2(712, track_bot), Color(0.3, 0.4, 0.7, 0.2), 2.0)
	draw_rect(Rect2(708, thumb_y, 8, thumb_h), Color(0.0, 1.0, 0.6, 0.45))
