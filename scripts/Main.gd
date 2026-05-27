extends Node2D

const IMPULSE_SCENE = preload("res://scenes/Impulse.tscn")
const PEG_SCENE = preload("res://scenes/Peg.tscn")
const ENEMY_SCENE = preload("res://scenes/Enemy.tscn")

const VIEWPORT_W := 720
const VIEWPORT_H := 1280
const LAUNCH_X := VIEWPORT_W / 2.0
const LAUNCH_Y := 1100
const CARD_Y := 1125.0
const CARD_W := 200.0
const CARD_H := 78.0
const CARD_GAP := 8.0

var enemy: Node2D = null
var is_aiming := false
var aim_target := Vector2.ZERO
var shots_remaining := 3
var total_damage := 0
var game_state := "aiming"
var _active_impulse_count := 0
var _camera: Camera2D
var _shake_str := 0.0
var _shake_time := 0.0
var _damage_flash := 0.0
var _sparks: Array[Dictionary] = []

var _programs: Array[Dictionary] = []
var _current_program: Dictionary
var _current_program_idx := 0
var _cooldown: Array[int] = []
var _card_buttons: Array[Button] = []
var _current_shot_is_first := false
var _firewall_used := false

var shots_label: Label
var damage_label: Label
var hp_label: Label
var hint_label: Label

func _ready() -> void:
	_programs = GameState.player_deck
	_current_program_idx = 0
	_current_program = _programs[0]
	_reset_turn_cooldowns()
	_camera = Camera2D.new()
	_camera.position = Vector2(VIEWPORT_W / 2.0, VIEWPORT_H / 2.0)
	add_child(_camera)
	_setup_ui()
	_setup_walls()
	_setup_pegs()
	_spawn_enemy()
	_update_ui()

func _process(delta: float) -> void:
	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		var t := _shake_time / 0.18
		_camera.offset = Vector2(randf_range(-_shake_str, _shake_str), randf_range(-_shake_str, _shake_str)) * t
	elif _camera and _camera.offset != Vector2.ZERO:
		_camera.offset = Vector2.ZERO

	_damage_flash = maxf(0.0, _damage_flash - delta * 4.0)

	var i := _sparks.size() - 1
	while i >= 0:
		var s: Dictionary = _sparks[i]
		s["pos"] += s["vel"] * delta
		s["vel"] *= 0.82
		s["life"] -= delta * 2.8
		if s["life"] <= 0.0:
			_sparks.remove_at(i)
		i -= 1
	if _sparks.size() > 0 or _damage_flash > 0.0:
		queue_redraw()

func _shake(strength: float) -> void:
	_shake_str = strength
	_shake_time = 0.18

func _setup_ui() -> void:
	var ui := $UI

	shots_label = Label.new()
	shots_label.position = Vector2(24, 20)
	shots_label.add_theme_color_override("font_color", Color(0, 1, 0.78))
	shots_label.add_theme_font_size_override("font_size", 34)
	ui.add_child(shots_label)

	damage_label = Label.new()
	damage_label.position = Vector2(24, 64)
	damage_label.add_theme_color_override("font_color", Color(1, 0.4, 0.1))
	damage_label.add_theme_font_size_override("font_size", 28)
	ui.add_child(damage_label)

	hp_label = Label.new()
	hp_label.position = Vector2(24, 108)
	hp_label.add_theme_color_override("font_color", Color(0.3, 1.0, 0.4))
	hp_label.add_theme_font_size_override("font_size", 22)
	ui.add_child(hp_label)

	hint_label = Label.new()
	hint_label.size = Vector2(680, 36)
	hint_label.position = Vector2(20, 1218)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.9))
	hint_label.add_theme_font_size_override("font_size", 18)
	ui.add_child(hint_label)

	_create_card_ui()

func _create_card_ui() -> void:
	var ui := $UI
	var n := _programs.size()
	var gap := maxf(4.0, CARD_GAP - (n - 3) * 1.5)
	var cw := minf(CARD_W, (680.0 - gap * (n - 1)) / n)
	var total_w := n * cw + (n - 1) * gap
	var start_x := (VIEWPORT_W - total_w) / 2.0

	for i in n:
		var prog := _programs[i]
		var btn := Button.new()
		btn.size = Vector2(cw, CARD_H)
		btn.position = Vector2(start_x + i * (cw + gap), CARD_Y)
		btn.text = prog["name"] + "\n" + prog["desc"]
		var fs := 15 if n <= 4 else 12
		btn.add_theme_font_size_override("font_size", fs)
		var prog_ref := prog
		var idx := i
		btn.pressed.connect(func(): _select_program(idx, prog_ref))
		ui.add_child(btn)
		_card_buttons.append(btn)

	_update_card_styles()

func _make_card_style(color: Color, selected: bool, used: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	if used:
		s.bg_color = Color(0.03, 0.03, 0.06)
		s.border_color = Color(0.18, 0.18, 0.22, 0.5)
		s.set_border_width_all(1)
	else:
		s.bg_color = Color(0.08, 0.14, 0.28) if selected else Color(0.04, 0.07, 0.15)
		s.border_color = color.lightened(0.2) if selected else color
		s.set_border_width_all(3 if selected else 1)
	s.set_corner_radius_all(6)
	s.content_margin_left = 8.0
	s.content_margin_right = 8.0
	s.content_margin_top = 6.0
	s.content_margin_bottom = 6.0
	return s

func _select_program(idx: int, prog: Dictionary) -> void:
	if _cooldown[idx] > 0:
		return
	_current_program_idx = idx
	_current_program = prog
	_update_card_styles()
	queue_redraw()

func _update_card_styles() -> void:
	for i in _card_buttons.size():
		var btn := _card_buttons[i]
		var prog := _programs[i]
		var cd: int = _cooldown[i] if i < _cooldown.size() else 0
		var on_cd: bool = cd > 0
		var selected: bool = i == _current_program_idx and not on_cd
		var color: Color = prog["color"]
		var cd_text: String
		if on_cd:
			cd_text = "\nCD: %d tur" % cd
		else:
			cd_text = "\nDMG:%d  CD:%d" % [prog.get("damage", 0), prog.get("cooldown", 0)]
		btn.disabled = on_cd
		btn.text = prog["name"] + cd_text
		btn.modulate = Color(0.32, 0.32, 0.38) if on_cd else Color(1, 1, 1)
		btn.add_theme_stylebox_override("normal",   _make_card_style(color, selected, on_cd))
		btn.add_theme_stylebox_override("hover",    _make_card_style(color.lightened(0.15), selected, on_cd))
		btn.add_theme_stylebox_override("pressed",  _make_card_style(color.darkened(0.1), true, false))
		btn.add_theme_stylebox_override("disabled", _make_card_style(color, false, true))
		btn.add_theme_color_override("font_color", color)
		btn.add_theme_color_override("font_hover_color", color.lightened(0.2))
		btn.add_theme_color_override("font_disabled_color", Color(0.4, 0.4, 0.45))

func _reset_turn_cooldowns() -> void:
	_cooldown.resize(_programs.size())
	_cooldown.fill(0)
	shots_remaining = 3
	_current_program_idx = 0
	_current_program = _programs[0]

func _tick_cooldowns() -> void:
	for i in _cooldown.size():
		if _cooldown[i] > 0:
			_cooldown[i] -= 1

func _auto_select_next() -> void:
	for i in _programs.size():
		if _cooldown[i] == 0:
			_current_program_idx = i
			_current_program = _programs[i]
			return

func _set_cards_visible(vis: bool) -> void:
	for btn in _card_buttons:
		btn.visible = vis

func _setup_walls() -> void:
	_make_wall(Rect2(-20, 0, 20, VIEWPORT_H))
	_make_wall(Rect2(VIEWPORT_W, 0, 20, VIEWPORT_H))
	_make_wall(Rect2(0, -20, VIEWPORT_W, 20))

func _make_wall(rect: Rect2) -> void:
	var wall := StaticBody2D.new()
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	col.shape = shape
	col.position = rect.get_center()
	wall.add_child(col)
	add_child(wall)

func _setup_pegs() -> void:
	var rows := 7
	var start_y := 300.0
	var spacing_y := 100.0
	for row in rows:
		var is_even := row % 2 == 0
		var cols := 6 if is_even else 5
		var spacing_x := 100.0
		var total_w := (cols - 1) * spacing_x
		var start_x := (VIEWPORT_W - total_w) / 2.0
		for col in cols:
			var peg = PEG_SCENE.instantiate()
			peg.position = Vector2(start_x + col * spacing_x, start_y + row * spacing_y)
			add_child(peg)

func _spawn_enemy() -> void:
	enemy = ENEMY_SCENE.instantiate()
	enemy.position = Vector2(LAUNCH_X, 130)
	enemy.died.connect(_on_enemy_died)
	add_child(enemy)
	var node := GameState.get_current_node()
	enemy.configure(EnemyData.for_node_type(node.get("type", "combat"), node.get("row", 0)))

	# Relic: DEFRAG heals at battle start
	if GameState.has_relic("heal_per_battle"):
		GameState.player_hp = mini(GameState.player_max_hp,
			GameState.player_hp + int(GameState.relic_value("heal_per_battle")))

func _unhandled_input(event: InputEvent) -> void:
	if game_state in ["victory", "game_over", "enemy_turn"]:
		return

	if game_state != "aiming" or shots_remaining <= 0:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			is_aiming = true
			aim_target = event.position
			queue_redraw()
		else:
			if is_aiming:
				is_aiming = false
				queue_redraw()
				_fire(aim_target)

	elif event is InputEventScreenTouch:
		if event.pressed:
			is_aiming = true
			aim_target = event.position
			queue_redraw()
		else:
			if is_aiming:
				is_aiming = false
				queue_redraw()
				_fire(aim_target)

	elif (event is InputEventMouseMotion or event is InputEventScreenDrag) and is_aiming:
		aim_target = event.position
		queue_redraw()

func _get_direction(target: Vector2) -> Vector2:
	var launch := Vector2(LAUNCH_X, LAUNCH_Y)
	var dir := (target - launch).normalized()
	if dir.y > -0.15:
		dir = Vector2(dir.x, -0.15).normalized()
	return dir

func _fire(target: Vector2) -> void:
	_current_shot_is_first = shots_remaining == _max_shots()
	var dir := _get_direction(target)
	var impulse := _spawn_impulse(_current_program)
	impulse.launch(Vector2(LAUNCH_X, LAUNCH_Y), dir, _current_program.get("speed", 750.0))
	_active_impulse_count = 1
	var cd: int = _current_program.get("cooldown", 1)
	_cooldown[_current_program_idx] = cd + 1 if cd > 0 else 0
	shots_remaining -= 1
	_auto_select_next()
	game_state = "shooting"
	_set_cards_visible(false)
	_update_ui()

func _max_shots() -> int:
	return 3 + (1 if GameState.has_relic("extra_shots") else 0)

func _spawn_impulse(program: Dictionary) -> RigidBody2D:
	var impulse: RigidBody2D = IMPULSE_SCENE.instantiate()
	add_child(impulse)
	impulse.setup(program)
	impulse.peg_hit.connect(_on_peg_hit)
	if program.get("on_hit") == "fork":
		impulse.fork_requested.connect(_on_fork_requested)
	impulse.finished.connect(_on_piece_finished)
	return impulse

func _on_fork_requested(pos: Vector2, vel: Vector2) -> void:
	_active_impulse_count += 1
	call_deferred("_do_spawn_fork", pos, vel)

func _do_spawn_fork(pos: Vector2, vel: Vector2) -> void:
	var fork_prog := _current_program.duplicate()
	fork_prog["on_hit"] = "ricochet"
	var fork := _spawn_impulse(fork_prog)
	fork.launch_with_velocity(pos, vel)

func _on_peg_hit(peg: Node, base_damage: int) -> void:
	peg.on_hit()
	var damage := base_damage

	# Relic: CACHE — CD:0 programs deal bonus damage
	if GameState.has_relic("cd0_bonus") and _current_program.get("cooldown", 0) == 0:
		damage += int(GameState.relic_value("cd0_bonus"))

	# Relic: AMPLIFIER — first shot of turn deals bonus damage
	if _current_shot_is_first and GameState.has_relic("first_shot_bonus"):
		damage += int(GameState.relic_value("first_shot_bonus"))

	# Relic: EXPLOIT — enemy below 30% HP takes extra damage
	if enemy and GameState.has_relic("low_hp_mult"):
		var hp_ratio := float(enemy.current_health) / float(enemy.max_health)
		if hp_ratio < 0.30:
			damage = int(float(damage) * GameState.relic_value("low_hp_mult"))

	total_damage += damage
	if enemy:
		enemy.take_damage(damage)
	_spawn_damage_number(peg.global_position, damage)
	_spawn_sparks(peg.global_position, _current_program.get("color", Color(0, 1, 0.78)))
	_shake(4.0)
	SoundManager.peg_hit()
	_update_ui()

func _spawn_sparks(pos: Vector2, color: Color) -> void:
	for _i in 9:
		var angle := randf() * TAU
		var speed := randf_range(90.0, 260.0)
		_sparks.append({
			"pos": pos,
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"color": color,
			"life": randf_range(0.6, 1.0),
		})

func _spawn_damage_number(pos: Vector2, damage: int) -> void:
	var label := Label.new()
	label.text = "-%d" % damage
	label.position = pos + Vector2(randf_range(-18.0, 18.0), -24.0)
	label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.1))
	label.add_theme_font_size_override("font_size", 26)
	add_child(label)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 70.0, 0.75)
	tween.tween_property(label, "modulate:a", 0.0, 0.75)
	tween.chain().tween_callback(label.queue_free)

func _on_piece_finished() -> void:
	_active_impulse_count -= 1
	if _active_impulse_count > 0:
		return

	# Enemy died during player's shots
	if game_state == "victory":
		_update_ui()
		return

	_tick_cooldowns()

	if shots_remaining > 0:
		game_state = "aiming"
		_set_cards_visible(true)
		_update_card_styles()
		_update_ui()
	else:
		# All shots used — enemy's turn
		game_state = "enemy_turn"
		_update_ui()
		get_tree().create_timer(1.0).timeout.connect(_do_enemy_attack)

func _do_enemy_attack() -> void:
	if not enemy or enemy.is_dead:
		_start_new_turn()
		return

	var dmg: int = enemy.perform_attack()

	# Relic: HARDENED reduces damage
	if GameState.has_relic("dmg_reduction"):
		dmg = maxi(1, dmg - int(GameState.relic_value("dmg_reduction"))) if dmg > 0 else dmg

	# Relic: FIREWALL - survive lethal hit once
	if dmg > 0 and GameState.player_hp - dmg <= 0 and GameState.has_relic("firewall") and not _firewall_used:
		dmg = GameState.player_hp - 1
		_firewall_used = true

	GameState.player_hp = max(0, GameState.player_hp - dmg)
	if dmg > 0:
		_shake(11.0)
		SoundManager.enemy_atk()
	queue_redraw()
	_update_ui()

	if GameState.player_hp <= 0:
		game_state = "game_over"
		_damage_flash = 1.0
		SoundManager.game_over()
		_update_ui()
		await get_tree().create_timer(1.5).timeout
		if is_instance_valid(self):
			GameState.game_over()
	else:
		if dmg > 0:
			_damage_flash = 1.0
		get_tree().create_timer(0.9).timeout.connect(_start_new_turn)

func _start_new_turn() -> void:
	shots_remaining = _max_shots()
	total_damage = 0
	game_state = "aiming"
	_set_cards_visible(true)
	_update_card_styles()
	_update_ui()

func _on_enemy_died() -> void:
	game_state = "victory"
	SoundManager.victory()
	_update_ui()
	await get_tree().create_timer(1.5).timeout
	if is_instance_valid(self):
		GameState.complete_current_node(total_damage)

func _full_reset() -> void:
	_reset_turn_cooldowns()
	total_damage = 0
	_active_impulse_count = 0
	game_state = "aiming"
	_set_cards_visible(true)
	if enemy:
		enemy.reset()
	queue_redraw()
	_update_ui()

func _update_ui() -> void:
	shots_label.text = "SHOTS: %d" % shots_remaining
	damage_label.text = "DMG: %d" % total_damage
	hp_label.text = "HP: %d / %d" % [GameState.player_hp, GameState.player_max_hp]

	match game_state:
		"aiming":
			hint_label.text = "HOLD & DRAG TO AIM — RELEASE TO FIRE"
		"shooting":
			hint_label.text = ". . ."
		"enemy_turn":
			hint_label.text = "ENEMY TURN . . ."
		"victory":
			hint_label.text = "TARGET ELIMINATED — TAP TO RESET"
		"game_over":
			hint_label.text = "SYSTEM FAILURE — TAP TO RESTART"

func _draw() -> void:
	var launch_pos := Vector2(LAUNCH_X, LAUNCH_Y)
	var prog_color: Color = _current_program.get("color", Color(0, 1, 0.78))

	# Subtle grid
	var grid_color := Color(0.1, 0.3, 0.8, 0.06)
	for x in range(0, VIEWPORT_W + 1, 80):
		draw_line(Vector2(x, 0), Vector2(x, VIEWPORT_H), grid_color)
	for y in range(0, VIEWPORT_H + 1, 80):
		draw_line(Vector2(0, y), Vector2(VIEWPORT_W, y), grid_color)

	# Player HP bar (below labels, world coords = screen coords here)
	var hp_ratio := float(GameState.player_hp) / GameState.player_max_hp
	var bx := 24.0
	var by := 136.0
	var bw := 220.0
	var bh := 14.0
	draw_rect(Rect2(bx, by, bw, bh), Color(0.1, 0.05, 0.05))
	var hp_color := Color(0.2, 0.9, 0.3) if hp_ratio > 0.5 \
				else (Color(1.0, 0.7, 0.0) if hp_ratio > 0.25 else Color(1.0, 0.15, 0.15))
	draw_rect(Rect2(bx, by, bw * hp_ratio, bh), hp_color)
	draw_rect(Rect2(bx, by, bw, bh), Color(0.2, 0.5, 0.2), false, 1.0)

	# Relic chips (below HP bar)
	var font := ThemeDB.fallback_font
	for ri in GameState.relics.size():
		var relic: Dictionary = GameState.relics[ri]
		var rc: Color = relic.get("color", Color(0.7, 0.7, 0.9))
		var chip_x := 24.0 + ri * 30.0
		draw_rect(Rect2(chip_x, 158.0, 24, 14), Color(rc.r * 0.12, rc.g * 0.12, rc.b * 0.12))
		draw_rect(Rect2(chip_x, 158.0, 24, 14), Color(rc.r, rc.g, rc.b, 0.55), false, 1.0)
		draw_string(font, Vector2(chip_x, 169.0), str(relic.get("id", "?")).substr(0, 3).to_upper(),
			HORIZONTAL_ALIGNMENT_CENTER, 24, 8, Color(rc.r, rc.g, rc.b))

	# Card area background
	draw_rect(Rect2(0, CARD_Y - 12, VIEWPORT_W, CARD_H + 130), Color(0.02, 0.03, 0.1, 0.88))
	draw_line(Vector2(0, CARD_Y - 12), Vector2(VIEWPORT_W, CARD_Y - 12), Color(0.2, 0.4, 0.8, 0.25), 1.0)

	# Aim preview
	if is_aiming and game_state == "aiming":
		var dir := _get_direction(aim_target)
		for i in 16:
			var alpha := 1.0 - float(i) / 16.0
			draw_circle(launch_pos + dir * 48.0 * i, 5.0, Color(prog_color.r, prog_color.g, prog_color.b, alpha * 0.9))

	# Launch platform
	draw_rect(Rect2(launch_pos.x - 40, launch_pos.y + 10, 80, 8), Color(prog_color.r, prog_color.g, prog_color.b, 0.6))
	draw_circle(launch_pos, 22, Color(prog_color.r, prog_color.g, prog_color.b, 0.15))
	draw_circle(launch_pos, 14, Color(prog_color.r, prog_color.g, prog_color.b, 0.7))
	draw_circle(launch_pos, 7, Color(1, 1, 1, 0.9))

	# Sparks
	for spark: Dictionary in _sparks:
		var r: float = float(spark["life"]) * 5.0
		var sc: Color = spark["color"]
		draw_circle(spark["pos"], r, Color(sc.r, sc.g, sc.b, float(spark["life"]) * 0.9))

	# Damage vignette
	if _damage_flash > 0.0:
		var f := _damage_flash
		draw_rect(Rect2(0, 0, VIEWPORT_W, VIEWPORT_H), Color(1.0, 0.05, 0.05, f * 0.28), false, 28.0)
