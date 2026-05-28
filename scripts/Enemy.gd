extends Node2D

signal died

var max_health    := 100
var current_health := max_health
var is_dead       := false
var attack_damage := 15
var attack_flash  := 0.0
var damage_flash  := 0.0

var _pattern      := "basic"
var _turn         := 0
var _charging     := false
var _armor        := 0
var _regen        := 0
var _enemy_name   := "GRUNT.exe"
var _shape        := "hex"
var _base_color   := Color(0.35, 0.08, 0.5)
var _boss_phase   := 1

var _burn_stacks  := 0
var _freeze_turns := 0
var _slow_turns   := 0

var _sprite_texture: Texture2D = null
var _boss_textures: Array[Texture2D] = []

func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	return null

func configure(data: Dictionary) -> void:
	max_health     = data.get("hp",    100)
	current_health = max_health
	attack_damage  = data.get("atk",   15)
	_pattern       = data.get("pattern","basic")
	_enemy_name    = data.get("name",  "ENEMY.exe")
	_shape         = data.get("shape", "hex")
	_base_color    = data.get("color", Color(0.35, 0.08, 0.5))
	_armor         = data.get("armor", 0)
	_regen         = data.get("regen", 0)
	_turn          = 0
	_charging      = false
	_boss_phase    = 1
	_burn_stacks   = 0
	_freeze_turns  = 0
	_slow_turns    = 0
	is_dead        = false
	attack_flash   = 0.0
	damage_flash   = 0.0
	var enemy_id: String = data.get("id", "grunt")
	if _pattern == "phase_boss":
		_boss_textures = [
			_load_tex("res://assets/enemies/%s_p1.svg" % enemy_id),
			_load_tex("res://assets/enemies/%s_p2.svg" % enemy_id),
			_load_tex("res://assets/enemies/%s_p3.svg" % enemy_id),
		]
		_sprite_texture = _boss_textures[0]
	else:
		_sprite_texture = _load_tex("res://assets/enemies/%s.svg" % enemy_id)
		_boss_textures = []
	queue_redraw()

func _current_sprite() -> Texture2D:
	if _pattern == "phase_boss" and _boss_textures.size() == 3:
		var r := float(current_health) / float(max_health)
		if r > 0.6:
			return _boss_textures[0]
		elif r > 0.3:
			return _boss_textures[1]
		else:
			return _boss_textures[2]
	return _sprite_texture

func take_damage(amount: int) -> void:
	if is_dead:
		return
	if _armor > 0:
		amount = maxi(1, amount - _armor)
	current_health = max(0, current_health - amount)
	damage_flash   = 0.18
	if _pattern == "phase_boss":
		var r := float(current_health) / float(max_health)
		var new_phase := 1 if r > 0.6 else (2 if r > 0.3 else 3)
		if new_phase > _boss_phase:
			_boss_phase = new_phase
			SoundManager.boss_phase()
	queue_redraw()
	if current_health <= 0:
		is_dead = true
		died.emit()

func get_intent() -> String:
	if _freeze_turns > 0:
		var b := "  BURN×%d" % _burn_stacks if _burn_stacks > 0 else ""
		return "— FROZEN —%s" % b
	var arm   := "  [ARM %d]" % _armor if _armor > 0 else ""
	var burn  := "  BURN×%d" % _burn_stacks if _burn_stacks > 0 else ""
	var slow  := "  [SLOW]" if _slow_turns > 0 else ""
	var eff   := attack_damage >> 1 if _slow_turns > 0 else attack_damage
	match _pattern:
		"basic":
			return "ATK %d%s%s%s" % [eff, arm, burn, slow]
		"double":
			return "DUAL %d+%d%s%s%s" % [eff, eff, arm, burn, slow]
		"charge":
			return ("ATK %d!!%s%s%s" % [eff * 2, arm, burn, slow]) if _charging \
				else ("CHARGING...%s%s%s" % [arm, burn, slow])
		"burst":
			var next := 3 - (_turn % 3)
			if next == 1:
				return "BURST %d×3!!%s%s" % [eff, burn, slow]
			return "ATK %d  [BURST in %d]%s%s%s" % [eff, next, arm, burn, slow]
		"regen":
			return "ATK %d  +%d HP%s%s%s" % [eff, _regen, arm, burn, slow]
		"phase_boss":
			return _boss_intent()
	return "ATK %d%s%s" % [eff, burn, slow]

func _boss_intent() -> String:
	var r := float(current_health) / float(max_health)
	if r > 0.6:
		return "ATK %d  [ PHASE I ]" % attack_damage
	elif r > 0.3:
		if _charging:
			return "SURGE %d !!  [ PHASE II ]" % (attack_damage * 2)
		return "CHARGING...  [ PHASE II ]"
	else:
		return "RAGE %d + HEAL  [ PHASE III ]" % int(attack_damage * 1.5)

func perform_attack() -> int:
	attack_flash = 0.6
	var dmg := 0
	match _pattern:
		"basic":
			dmg = attack_damage
		"double":
			dmg = attack_damage * 2
		"charge":
			if _charging:
				dmg = attack_damage * 2
				_charging = false
			else:
				_charging = true
				dmg = 0
		"burst":
			dmg = attack_damage * 3 if _turn % 3 == 2 else attack_damage
		"regen":
			if _regen > 0:
				current_health = min(max_health, current_health + _regen)
			dmg = attack_damage
		"phase_boss":
			dmg = _boss_attack()
	if _slow_turns > 0 and dmg > 0:
		dmg = maxi(1, dmg >> 1)
	_turn += 1
	queue_redraw()
	return dmg

func _boss_attack() -> int:
	var r := float(current_health) / float(max_health)
	if r > 0.6:
		return attack_damage
	elif r > 0.3:
		if _charging:
			_charging = false
			return attack_damage * 2
		else:
			_charging = true
			return 0
	else:
		current_health = min(max_health, current_health + 10)
		return int(attack_damage * 1.5)

func apply_status(status: String) -> void:
	match status:
		"burn":   _burn_stacks  = mini(_burn_stacks + 1, 5)
		"freeze": _freeze_turns = mini(_freeze_turns + 1, 2)
		"slow":   _slow_turns   = 2
		"corrupt": _armor = 0
	queue_redraw()

func tick_burn() -> int:
	var dmg := 0
	if _burn_stacks > 0:
		dmg = _burn_stacks * 5
		current_health = max(0, current_health - dmg)
		_burn_stacks = maxi(0, _burn_stacks - 1)
		damage_flash = 0.2
		if current_health <= 0 and not is_dead:
			is_dead = true
			died.emit()
	queue_redraw()
	return dmg

func is_frozen() -> bool:
	return _freeze_turns > 0

func consume_freeze() -> void:
	_freeze_turns = maxi(0, _freeze_turns - 1)
	queue_redraw()

func decrement_slow() -> void:
	if _slow_turns > 0:
		_slow_turns = maxi(0, _slow_turns - 1)
		queue_redraw()

func reset() -> void:
	current_health = max_health
	is_dead        = false
	attack_flash   = 0.0
	damage_flash   = 0.0
	_turn          = 0
	_charging      = false
	_boss_phase    = 1
	_burn_stacks   = 0
	_freeze_turns  = 0
	_slow_turns    = 0
	queue_redraw()

func _process(delta: float) -> void:
	var needs_redraw := false
	if attack_flash > 0:
		attack_flash -= delta
		needs_redraw = true
	if damage_flash > 0:
		damage_flash -= delta
		needs_redraw = true
	if needs_redraw:
		queue_redraw()

func _draw() -> void:
	var hp_ratio := float(current_health) / max_health
	var size     := 55.0

	if attack_flash > 0:
		var a := attack_flash / 0.6
		draw_circle(Vector2.ZERO, size + 18, Color(1, 0.1, 0.1, a * 0.55))

	# Phase-color for boss
	var draw_color := _base_color
	if _pattern == "phase_boss" and not is_dead:
		var r := float(current_health) / float(max_health)
		if r <= 0.3:
			draw_color = Color(1.0, 0.05, 0.1)
		elif r <= 0.6:
			draw_color = Color(1.0, 0.38, 0.0)

	_draw_body(size, draw_color)

	# Armor ring
	if _armor > 0 and not is_dead:
		_circ(Vector2.ZERO, size + 9.0, Color(0.3, 0.55, 1.0, 0.6), 3.0)

	# Freeze ring
	if _freeze_turns > 0 and not is_dead:
		draw_circle(Vector2.ZERO, size + 7.0, Color(0.1, 0.55, 1.0, 0.22))
		_circ(Vector2.ZERO, size + 7.0, Color(0.3, 0.8, 1.0, 0.85), 2.5)

	# Burn glow
	if _burn_stacks > 0 and not is_dead:
		var ba := minf(0.45, _burn_stacks * 0.09)
		draw_circle(Vector2.ZERO, size + 5.0, Color(1.0, 0.38, 0.0, ba))
		_circ(Vector2.ZERO, size + 5.0, Color(1.0, 0.55, 0.0, 0.35 + ba), 2.0)

	if damage_flash > 0:
		var da := damage_flash / 0.18
		draw_circle(Vector2.ZERO, size + 4, Color(1, 1, 1, da * 0.55))

	if is_dead:
		draw_circle(Vector2.ZERO, 18, Color(0.25, 0.25, 0.25))
		draw_line(Vector2(-10, -10), Vector2(10, 10), Color(0.55, 0.55, 0.55), 3)
		draw_line(Vector2(10, -10), Vector2(-10, 10), Color(0.55, 0.55, 0.55), 3)

	# HP bar
	var bar_w := 200.0
	var bar_h := 16.0
	var bx := -bar_w / 2.0
	var by := -size - 38.0
	draw_rect(Rect2(bx - 2, by - 2, bar_w + 4, bar_h + 4), Color(0.05, 0.05, 0.1))
	draw_rect(Rect2(bx, by, bar_w, bar_h), Color(0.2, 0.0, 0.05))
	var fill_color := Color(0.9, 0.1, 0.2) if hp_ratio > 0.3 else Color(1.0, 0.5, 0.0)
	draw_rect(Rect2(bx, by, bar_w * hp_ratio, bar_h), fill_color)
	draw_rect(Rect2(bx, by, bar_w, bar_h), Color(0.8, 0.1, 0.3), false, 1.5)

	# Phase pips for boss
	if _pattern == "phase_boss" and not is_dead:
		var r := float(current_health) / float(max_health)
		for pi in 3:
			var phase_active := (pi == 0 and r > 0.6) or (pi == 1 and r > 0.3 and r <= 0.6) or (pi == 2 and r <= 0.3)
			var pip_c := Color(1.0, 0.35, 0.05) if phase_active else Color(0.2, 0.2, 0.25)
			draw_circle(Vector2(bx + 20.0 + pi * 26.0, by - 12.0), 7.0, pip_c)

	if not is_dead:
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(bx, by - 20), _enemy_name,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(draw_color.r, draw_color.g, draw_color.b, 0.85))
		var intent_c := Color(0.3, 0.8, 1.0) if _freeze_turns > 0 else Color(1.0, 0.45, 0.25)
		draw_string(font, Vector2(bx, by - 5), get_intent(),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, intent_c)

		# Status badges below HP bar
		var sx := bx
		var badge_y := by + bar_h + 4.0
		if _burn_stacks > 0:
			var txt := "BURN×%d" % _burn_stacks
			draw_rect(Rect2(sx, badge_y, 54, 14), Color(1.0, 0.3, 0.0, 0.75))
			draw_string(font, Vector2(sx + 2, badge_y + 11), txt,
				HORIZONTAL_ALIGNMENT_LEFT, 54, 9, Color(1.0, 0.95, 0.7))
			sx += 58.0
		if _freeze_turns > 0:
			draw_rect(Rect2(sx, badge_y, 48, 14), Color(0.1, 0.45, 1.0, 0.75))
			draw_string(font, Vector2(sx + 2, badge_y + 11), "FROZEN",
				HORIZONTAL_ALIGNMENT_LEFT, 48, 9, Color(0.8, 0.95, 1.0))
			sx += 52.0
		if _slow_turns > 0:
			draw_rect(Rect2(sx, badge_y, 36, 14), Color(0.35, 0.35, 0.55, 0.75))
			draw_string(font, Vector2(sx + 2, badge_y + 11), "SLOW",
				HORIZONTAL_ALIGNMENT_LEFT, 36, 9, Color(0.75, 0.78, 1.0))

func _draw_body(size: float, bc: Color) -> void:
	if not is_dead:
		var tex := _current_sprite()
		if tex != null:
			draw_texture_rect(tex, Rect2(-80, -80, 160, 160), false)
			return
	var ec: Color = bc.lightened(0.3) if not is_dead else Color(0.38, 0.38, 0.38)
	if is_dead:
		bc = Color(0.18, 0.18, 0.18)
	match _shape:
		"hex":     _draw_hex(size, bc, ec)
		"diamond": _draw_diamond(size, bc, ec)
		"ring":    _draw_ring_shape(size, bc, ec)
		"star":    _draw_star(size, bc, ec)
		_:         _draw_hex(size, bc, ec)

func _draw_hex(size: float, bc: Color, ec: Color) -> void:
	var pts := PackedVector2Array()
	for i in 6:
		var angle := deg_to_rad(i * 60 - 30)
		pts.append(Vector2(cos(angle), sin(angle)) * size)
	draw_colored_polygon(pts, bc)
	draw_polyline(pts, ec, 2.5, true)
	if not is_dead:
		draw_circle(Vector2.ZERO, 18, Color(bc.r * 0.8, 0.0, bc.b * 1.5, 1.0).clamp())
		draw_circle(Vector2.ZERO, 10, ec)
		draw_circle(Vector2.ZERO, 5,  Color(1, 0.85, 1, 0.9))

func _draw_diamond(size: float, bc: Color, ec: Color) -> void:
	var pts := PackedVector2Array([
		Vector2(0, -size), Vector2(size * 0.68, 0),
		Vector2(0, size),  Vector2(-size * 0.68, 0),
	])
	draw_colored_polygon(pts, bc)
	draw_polyline(pts, ec, 2.5, true)
	if not is_dead:
		draw_line(Vector2(-size * 0.45, -size * 0.18), Vector2(size * 0.45, -size * 0.18),
			Color(ec.r, ec.g, ec.b, 0.65), 2.5)
		draw_line(Vector2(-size * 0.45,  size * 0.18), Vector2(size * 0.45,  size * 0.18),
			Color(ec.r, ec.g, ec.b, 0.65), 2.5)
		draw_circle(Vector2.ZERO, 8, ec)

func _draw_ring_shape(size: float, bc: Color, ec: Color) -> void:
	draw_circle(Vector2.ZERO, size, bc)
	for ri in 3:
		_circ(Vector2.ZERO, size * (0.4 + ri * 0.2), Color(ec.r, ec.g, ec.b, 0.55 - ri * 0.12), 2.0)
	_circ(Vector2.ZERO, size, ec, 2.5)
	if not is_dead:
		draw_circle(Vector2.ZERO, 14, Color(0.0, bc.g * 1.5, 0.1, 1.0).clamp())
		draw_circle(Vector2.ZERO, 7,  Color(0.8, 1.0, 0.85, 0.9))

func _draw_star(size: float, bc: Color, ec: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var angle := TAU * i / 16.0
		var r := size if i % 2 == 0 else size * 0.48
		pts.append(Vector2(cos(angle), sin(angle)) * r)
	draw_colored_polygon(pts, bc)
	draw_polyline(pts, ec, 2.0, true)
	if not is_dead:
		draw_circle(Vector2.ZERO, 20, Color(ec.r, ec.g * 0.25, ec.b, 0.85))
		draw_circle(Vector2.ZERO, 11, Color(1.0, 0.25, 0.5, 1.0))
		draw_circle(Vector2.ZERO, 5,  Color(1, 1, 1, 0.95))

func _circ(center: Vector2, r: float, color: Color, width: float) -> void:
	const SEG := 24
	for i in SEG:
		var a1 := TAU * i / SEG
		var a2 := TAU * (i + 1) / SEG
		draw_line(center + Vector2(cos(a1), sin(a1)) * r,
				  center + Vector2(cos(a2), sin(a2)) * r, color, width)
