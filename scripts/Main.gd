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
var _time := 0.0
var _victory_flash := 0.0

var _programs: Array[Dictionary] = []
var _current_program: Dictionary
var _current_program_idx := 0
var _cooldown: Array[int] = []
var _card_buttons: Array[Button] = []
var _current_shot_is_first := false
var _firewall_used := false
var _shield_hp := 0
var _first_attack_blocked := false
var _chain_hits := 0
var _dealt_damage_this_turn := false
var _momentum_bonus_active := false
var _amplify_bonus := 0

var shots_label: Label
var damage_label: Label
var hp_label: Label
var hint_label: Label
var _bg_texture: Texture2D = null

func _ready() -> void:
	var bg_path := "res://assets/bg/bg_battle.svg"
	if ResourceLoader.exists(bg_path):
		_bg_texture = load(bg_path)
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

	_time += delta
	_damage_flash  = maxf(0.0, _damage_flash  - delta * 4.0)
	_victory_flash = maxf(0.0, _victory_flash - delta * 1.8)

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

	var total_pegs := 0
	for row in rows:
		total_pegs += 6 if row % 2 == 0 else 5

	var type_pool: Array[String] = []
	var n_gold    := int(total_pegs * 0.15)
	var n_bomb    := int(total_pegs * 0.10)
	var n_thorn   := int(total_pegs * 0.06)
	var n_amplify := maxi(1, int(total_pegs * 0.05))
	for _i in n_gold:    type_pool.append("gold")
	for _i in n_bomb:    type_pool.append("bomb")
	for _i in n_thorn:   type_pool.append("thorn")
	for _i in n_amplify: type_pool.append("amplify")
	while type_pool.size() < total_pegs:
		type_pool.append("normal")
	type_pool.shuffle()

	var peg_idx := 0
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
			peg.call("set_type", type_pool[peg_idx])
			peg_idx += 1

func _spawn_enemy() -> void:
	enemy = ENEMY_SCENE.instantiate()
	enemy.position = Vector2(LAUNCH_X, -80)
	enemy.died.connect(_on_enemy_died)
	add_child(enemy)
	var entry_tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	entry_tween.tween_property(enemy, "position:y", 130.0, 0.45)
	var node := GameState.get_current_node()
	enemy.configure(EnemyData.for_node_type(node.get("type", "combat"), node.get("row", 0)))

	# Relic: DEFRAG heals at battle start
	if GameState.has_relic("heal_per_battle"):
		GameState.player_hp = mini(GameState.player_max_hp,
			GameState.player_hp + int(GameState.relic_value("heal_per_battle")))
	# Relic: NULLIFIER gives shield at battle start
	_shield_hp = int(GameState.relic_value("start_shield")) if GameState.has_relic("start_shield") else 0
	_first_attack_blocked = false
	_chain_hits = 0
	_dealt_damage_this_turn = false
	_momentum_bonus_active = false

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
	if program.get("on_hit") == "scatter":
		impulse.scatter_requested.connect(_on_scatter_requested)
	impulse.finished.connect(_on_piece_finished)
	return impulse

func _on_fork_requested(pos: Vector2, vel: Vector2) -> void:
	_active_impulse_count += 1
	call_deferred("_do_spawn_fork", pos, vel)

func _do_spawn_fork(pos: Vector2, vel: Vector2) -> void:
	var fork_prog := _current_program.duplicate()
	fork_prog["on_hit"] = "ricochet"
	if GameState.has_relic("fork_bonus"):
		fork_prog["damage"] = fork_prog.get("damage", 0) + int(GameState.relic_value("fork_bonus"))
	var fork := _spawn_impulse(fork_prog)
	fork.launch_with_velocity(pos, vel)

func _on_scatter_requested(pos: Vector2, vel1: Vector2, vel2: Vector2) -> void:
	_active_impulse_count += 2
	call_deferred("_do_spawn_scatter", pos, vel1, vel2)

func _do_spawn_scatter(pos: Vector2, vel1: Vector2, vel2: Vector2) -> void:
	for vel: Vector2 in [vel1, vel2]:
		var s_prog := _current_program.duplicate()
		s_prog["on_hit"] = "ricochet"
		if GameState.has_relic("fork_bonus"):
			s_prog["damage"] = s_prog.get("damage", 0) + int(GameState.relic_value("fork_bonus"))
		var s := _spawn_impulse(s_prog)
		s.launch_with_velocity(pos, vel)

func _on_peg_hit(peg: Node, base_damage: int, on_hit_type: String = "") -> void:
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

	# Relic: CHIP — +1 DMG per peg hit accumulated this turn
	if GameState.has_relic("chain_bonus"):
		damage += _chain_hits * int(GameState.relic_value("chain_bonus"))
	_chain_hits += 1

	# Relic: MOMENTUM — bonus if dealt damage last turn
	if _momentum_bonus_active and GameState.has_relic("momentum_bonus"):
		damage += int(GameState.relic_value("momentum_bonus"))

	# Relic: SCAVENGER — heal on hit
	if GameState.has_relic("heal_on_hit"):
		GameState.player_hp = mini(GameState.player_max_hp,
			GameState.player_hp + int(GameState.relic_value("heal_on_hit")))

	# Peg type effects
	var peg_type: String = peg.call("get_type")
	damage += _amplify_bonus
	match peg_type:
		"gold":
			damage = int(float(damage) * 2.5)
		"bomb":
			damage = damage * 4
			SoundManager.boss_phase()
		"thorn":
			damage = damage * 2
			_deal_thorn_damage(5)
		"amplify":
			_amplify_bonus += 15
			SoundManager.card_pick()

	_dealt_damage_this_turn = true
	total_damage += damage
	if enemy:
		enemy.take_damage(damage)
		SoundManager.enemy_dmg()
		if on_hit_type in ["burn", "freeze", "slow"]:
			enemy.call("apply_status", on_hit_type)
	_spawn_damage_number(peg.global_position, damage, false, peg_type)
	_spawn_sparks(peg.global_position, _peg_spark_color(peg_type))
	_shake(4.0 if peg_type == "normal" else 7.0)
	if peg_type != "bomb" and peg_type != "amplify":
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

func _spawn_damage_number(pos: Vector2, damage: int, is_burn: bool = false, peg_type: String = "normal") -> void:
	var label := Label.new()
	label.position = pos + Vector2(randf_range(-20.0, 20.0), -24.0)
	var fs: int
	var color: Color
	if is_burn:
		label.text = "BURN -%d" % damage
		fs = 20; color = Color(1.0, 0.52, 0.0)
	elif peg_type == "gold":
		label.text = "CRIT -%d" % damage
		fs = 30; color = Color(1.0, 0.88, 0.0)
	elif peg_type == "bomb":
		label.text = "BOOM -%d" % damage
		fs = 36; color = Color(1.0, 0.3, 0.05)
	elif peg_type == "thorn":
		label.text = "-%d" % damage
		fs = 28; color = Color(0.85, 0.1, 0.9)
	elif peg_type == "amplify":
		label.text = "+AMP" if damage == 0 else "AMP -%d" % damage
		fs = 22; color = Color(0.0, 1.0, 0.85)
	elif damage >= 60:
		label.text = "-%d" % damage
		fs = 38; color = Color(1.0, 0.1, 0.1)
	elif damage >= 30:
		label.text = "-%d" % damage
		fs = 30; color = Color(1.0, 0.45, 0.05)
	elif damage >= 15:
		label.text = "-%d" % damage
		fs = 24; color = Color(1.0, 0.72, 0.1)
	else:
		label.text = "-%d" % damage
		fs = 18; color = Color(1.0, 0.9, 0.7)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", fs)
	add_child(label)
	var rise := -65.0 - damage * 0.35
	var tween := create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y + rise, 0.85)
	tween.tween_property(label, "modulate:a", 0.0, 0.85)
	tween.chain().tween_callback(label.queue_free)

func _deal_thorn_damage(amount: int) -> void:
	if _shield_hp > 0:
		var absorbed := mini(amount, _shield_hp)
		amount -= absorbed
		_shield_hp -= absorbed
	if GameState.has_relic("dmg_reduction"):
		amount = maxi(0, amount - int(GameState.relic_value("dmg_reduction")))
	if amount <= 0:
		return
	GameState.player_hp = max(0, GameState.player_hp - amount)
	_damage_flash = 0.4
	_shake(6.0)
	SoundManager.enemy_atk()
	var label := Label.new()
	label.text = "THORN -%d" % amount
	label.position = Vector2(LAUNCH_X + randf_range(-30.0, 30.0), LAUNCH_Y - 50.0)
	label.add_theme_color_override("font_color", Color(0.85, 0.1, 0.9))
	label.add_theme_font_size_override("font_size", 22)
	add_child(label)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(label, "position:y", label.position.y - 55.0, 0.7)
	tw.tween_property(label, "modulate:a", 0.0, 0.7)
	tw.chain().tween_callback(label.queue_free)

func _peg_spark_color(peg_type: String) -> Color:
	match peg_type:
		"gold":    return Color(1.0, 0.88, 0.0)
		"bomb":    return Color(1.0, 0.35, 0.05)
		"thorn":   return Color(0.85, 0.1, 0.9)
		"amplify": return Color(0.0, 1.0, 0.85)
	return Color(0.0, 1.0, 0.78)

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

	# Burn tick
	var burn_dmg: int = enemy.call("tick_burn")
	if burn_dmg > 0:
		_spawn_damage_number(enemy.global_position + Vector2(0, -55), burn_dmg, true)
		queue_redraw()
		_update_ui()
		if enemy.is_dead:
			_on_enemy_died()
			return

	# Frozen — skip attack this turn
	if enemy.call("is_frozen"):
		enemy.call("consume_freeze")
		queue_redraw()
		_update_ui()
		get_tree().create_timer(0.55).timeout.connect(_start_new_turn)
		return

	var dmg: int = enemy.perform_attack()

	# Relic: AEGIS — first attack of battle deals 0
	if dmg > 0 and GameState.has_relic("first_block") and not _first_attack_blocked:
		dmg = 0
		_first_attack_blocked = true

	# Relic: NULLIFIER shield absorbs damage
	if dmg > 0 and _shield_hp > 0:
		var absorbed := mini(dmg, _shield_hp)
		dmg -= absorbed
		_shield_hp -= absorbed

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
	_momentum_bonus_active = _dealt_damage_this_turn
	_dealt_damage_this_turn = false
	_chain_hits = 0
	if enemy and not enemy.is_dead:
		enemy.call("decrement_slow")
	_amplify_bonus = 0
	_set_cards_visible(true)
	_update_card_styles()
	_update_ui()

func _on_enemy_died() -> void:
	game_state = "victory"
	_victory_flash = 1.0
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

	# Background
	if _bg_texture != null:
		draw_texture(_bg_texture, Vector2.ZERO)
	else:
		draw_rect(Rect2(0, 0, VIEWPORT_W, VIEWPORT_H), Color(0.02, 0.0, 0.08))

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

	# Shield bar (NULLIFIER relic)
	if _shield_hp > 0:
		var max_shield := int(GameState.relic_value("start_shield"))
		var sr := float(_shield_hp) / float(max_shield) if max_shield > 0 else 0.0
		draw_rect(Rect2(24.0, 155.0, 220.0, 8.0), Color(0.05, 0.1, 0.2))
		draw_rect(Rect2(24.0, 155.0, 220.0 * sr, 8.0), Color(0.2, 0.6, 1.0))
		draw_rect(Rect2(24.0, 155.0, 220.0, 8.0), Color(0.3, 0.55, 1.0), false, 1.0)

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

	# Victory flash
	if _victory_flash > 0.0:
		var vf := _victory_flash
		draw_circle(Vector2(LAUNCH_X, 130), 40.0 + (1.0 - vf) * 200.0, Color(0.0, 1.0, 0.6, vf * 0.35))
		draw_circle(Vector2(LAUNCH_X, 130), 20.0 + (1.0 - vf) * 120.0, Color(0.0, 1.0, 0.6, vf * 0.2))

	# Damage vignette
	if _damage_flash > 0.0:
		var f := _damage_flash
		draw_rect(Rect2(0, 0, VIEWPORT_W, VIEWPORT_H), Color(1.0, 0.05, 0.05, f * 0.28), false, 28.0)

	# CHIP combo counter
	if GameState.has_relic("chain_bonus") and _chain_hits > 0:
		var chain_c := Color(1.0, 0.75, 0.1)
		var pulse_c := (sin(_time * 8.0) + 1.0) * 0.5
		draw_string(font, Vector2(VIEWPORT_W - 160.0, 158.0), "CHAIN  ×%d" % _chain_hits,
			HORIZONTAL_ALIGNMENT_RIGHT, 150.0, 16, Color(chain_c.r, chain_c.g, chain_c.b, 0.7 + pulse_c * 0.3))

	# MOMENTUM indicator
	if _momentum_bonus_active and GameState.has_relic("momentum_bonus"):
		var mc := Color(1.0, 0.5, 0.15)
		draw_string(font, Vector2(VIEWPORT_W - 160.0, 178.0), "MOMENTUM",
			HORIZONTAL_ALIGNMENT_RIGHT, 150.0, 13, Color(mc.r, mc.g, mc.b, 0.75))

	# AMPLIFY indicator
	if _amplify_bonus > 0:
		var ap := (sin(_time * 5.0) + 1.0) * 0.5
		var ac := Color(0.0, 1.0, 0.85)
		draw_string(font, Vector2(VIEWPORT_W - 160.0, 198.0), "AMP  +%d" % _amplify_bonus,
			HORIZONTAL_ALIGNMENT_RIGHT, 150.0, 15, Color(ac.r, ac.g, ac.b, 0.7 + ap * 0.3))
