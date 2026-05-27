extends Node2D

signal died

var max_health := 100
var current_health := max_health
var is_dead := false
var attack_damage := 15
var attack_flash := 0.0
var damage_flash := 0.0

var _pattern := "basic"
var _turn := 0
var _charging := false
var _enemy_name := "GRUNT.exe"
var _shape := "hex"
var _base_color := Color(0.35, 0.08, 0.5)

func configure(data: Dictionary) -> void:
	max_health = data.get("hp", 100)
	current_health = max_health
	attack_damage = data.get("atk", 15)
	_pattern = data.get("pattern", "basic")
	_enemy_name = data.get("name", "ENEMY.exe")
	_shape = data.get("shape", "hex")
	_base_color = data.get("color", Color(0.35, 0.08, 0.5))
	_turn = 0
	_charging = false
	is_dead = false
	attack_flash = 0.0
	queue_redraw()

func take_damage(amount: int) -> void:
	if is_dead:
		return
	current_health = max(0, current_health - amount)
	damage_flash = 0.18
	queue_redraw()
	if current_health <= 0:
		is_dead = true
		died.emit()

func get_intent() -> String:
	match _pattern:
		"basic":  return "ATK %d" % attack_damage
		"double": return "DUAL ATK  %d" % attack_damage
		"charge": return "ATK %d !!" % (attack_damage * 2) if _charging else "CHARGING..."
		"regen":  return "ATK %d  +HEAL" % attack_damage
		"boss":
			if _turn % 4 == 3:
				return "OVERLOAD %d !!" % (attack_damage * 2)
			return "ATK %d  [%d/4]" % [attack_damage, (_turn % 4) + 1]
	return "ATK %d" % attack_damage

func perform_attack() -> int:
	attack_flash = 0.6
	var dmg := 0
	match _pattern:
		"basic":
			dmg = attack_damage
		"double":
			dmg = attack_damage
		"charge":
			if _charging:
				dmg = attack_damage * 2
				_charging = false
			else:
				_charging = true
				dmg = 0
		"regen":
			current_health = min(max_health, current_health + 15)
			dmg = attack_damage
		"boss":
			dmg = attack_damage * 2 if _turn % 4 == 3 else attack_damage
	_turn += 1
	queue_redraw()
	return dmg

func reset() -> void:
	current_health = max_health
	is_dead = false
	attack_flash = 0.0
	damage_flash = 0.0
	_turn = 0
	_charging = false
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
	var size := 55.0

	if attack_flash > 0:
		var a := attack_flash / 0.6
		draw_circle(Vector2.ZERO, size + 18, Color(1, 0.1, 0.1, a * 0.55))

	_draw_body(size)

	if damage_flash > 0:
		var da := damage_flash / 0.18
		draw_circle(Vector2.ZERO, size + 4, Color(1, 1, 1, da * 0.55))

	if is_dead:
		draw_circle(Vector2.ZERO, 18, Color(0.25, 0.25, 0.25))
		draw_line(Vector2(-10, -10), Vector2(10, 10), Color(0.55, 0.55, 0.55), 3)
		draw_line(Vector2(10, -10), Vector2(-10, 10), Color(0.55, 0.55, 0.55), 3)

	# HP bar
	var bar_w := 190.0
	var bar_h := 16.0
	var bx := -bar_w / 2.0
	var by := -size - 36.0
	draw_rect(Rect2(bx - 2, by - 2, bar_w + 4, bar_h + 4), Color(0.05, 0.05, 0.1))
	draw_rect(Rect2(bx, by, bar_w, bar_h), Color(0.2, 0.0, 0.05))
	var fill_color := Color(0.9, 0.1, 0.2) if hp_ratio > 0.3 else Color(1.0, 0.5, 0.0)
	draw_rect(Rect2(bx, by, bar_w * hp_ratio, bar_h), fill_color)
	draw_rect(Rect2(bx, by, bar_w, bar_h), Color(0.8, 0.1, 0.3), false, 1.5)

	if not is_dead:
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(bx, by - 20), _enemy_name,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(_base_color.r, _base_color.g, _base_color.b, 0.85))
		draw_string(font, Vector2(bx, by - 6), get_intent(),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.45, 0.25))

func _draw_body(size: float) -> void:
	var bc := _base_color if not is_dead else Color(0.18, 0.18, 0.18)
	var ec: Color = bc.lightened(0.3) if not is_dead else Color(0.38, 0.38, 0.38)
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
		draw_circle(Vector2.ZERO, 5, Color(1, 0.85, 1, 0.9))

func _draw_diamond(size: float, bc: Color, ec: Color) -> void:
	var pts := PackedVector2Array([
		Vector2(0, -size),
		Vector2(size * 0.68, 0),
		Vector2(0, size),
		Vector2(-size * 0.68, 0),
	])
	draw_colored_polygon(pts, bc)
	draw_polyline(pts, ec, 2.5, true)
	if not is_dead:
		draw_line(Vector2(-size * 0.45, -size * 0.18), Vector2(size * 0.45, -size * 0.18),
			Color(ec.r, ec.g, ec.b, 0.65), 2.5)
		draw_line(Vector2(-size * 0.45, size * 0.18), Vector2(size * 0.45, size * 0.18),
			Color(ec.r, ec.g, ec.b, 0.65), 2.5)
		draw_circle(Vector2.ZERO, 8, ec)

func _draw_ring_shape(size: float, bc: Color, ec: Color) -> void:
	draw_circle(Vector2.ZERO, size, bc)
	for ri in 3:
		_circ(Vector2.ZERO, size * (0.4 + ri * 0.2), Color(ec.r, ec.g, ec.b, 0.55 - ri * 0.12), 2.0)
	_circ(Vector2.ZERO, size, ec, 2.5)
	if not is_dead:
		draw_circle(Vector2.ZERO, 14, Color(0.0, bc.g * 1.5, 0.1, 1.0).clamp())
		draw_circle(Vector2.ZERO, 7, Color(0.8, 1.0, 0.85, 0.9))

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
		draw_circle(Vector2.ZERO, 5, Color(1, 1, 1, 0.95))

func _circ(center: Vector2, r: float, color: Color, width: float) -> void:
	const SEG := 24
	for i in SEG:
		var a1 := TAU * i / SEG
		var a2 := TAU * (i + 1) / SEG
		draw_line(center + Vector2(cos(a1), sin(a1)) * r,
				  center + Vector2(cos(a2), sin(a2)) * r, color, width)
