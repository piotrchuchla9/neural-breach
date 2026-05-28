extends StaticBody2D

const RADIUS := 16.0

var damage_value := 10
var hit_count    := 0
var flash_timer  := 0.0
var _draw_scale  := 1.0
var _type        := "normal"
var _destroyed   := false
var _time        := 0.0
var _peg_texture: Texture2D = null

func _ready() -> void:
	add_to_group("pegs")

func set_type(t: String) -> void:
	_type = t
	var path := "res://assets/pegs/peg_%s.svg" % t
	if ResourceLoader.exists(path):
		_peg_texture = load(path)
	else:
		_peg_texture = null
	queue_redraw()

func get_type() -> String:
	return _type

func on_hit() -> void:
	if _destroyed:
		return
	hit_count += 1
	flash_timer = 0.25
	var pop := 1.55 if _type == "normal" else 1.9
	var tw := create_tween()
	tw.tween_property(self, "_draw_scale", pop, 0.06)
	tw.tween_property(self, "_draw_scale", 1.0, 0.16).set_ease(Tween.EASE_OUT)
	if _type in ["bomb", "amplify"]:
		_destroyed = true
		collision_layer = 0
		collision_mask  = 0
		remove_from_group("pegs")
		get_tree().create_timer(0.22).timeout.connect(_do_destroy)
	queue_redraw()

func _do_destroy() -> void:
	var tw := create_tween()
	tw.tween_property(self, "_draw_scale", 0.0, 0.2).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)

func _process(delta: float) -> void:
	_time += delta
	if flash_timer > 0:
		flash_timer -= delta
		queue_redraw()
	elif _type != "normal" and not _destroyed:
		queue_redraw()

func _draw() -> void:
	if _destroyed and _draw_scale < 0.05:
		return
	var t     := clampf(flash_timer / 0.25, 0.0, 1.0)
	var s     := _draw_scale
	var pulse := (sin(_time * 3.2) + 1.0) * 0.5

	# Animated glow rings behind sprite
	match _type:
		"gold":
			draw_circle(Vector2.ZERO, (RADIUS + 14) * s,
				Color(1.0, 0.85, 0.0, 0.12 + pulse * 0.14))
		"bomb":
			draw_circle(Vector2.ZERO, (RADIUS + 11) * s,
				Color(1.0, 0.25, 0.0, 0.14 + pulse * 0.24))
		"amplify":
			draw_circle(Vector2.ZERO, (RADIUS + 11) * s,
				Color(0.0, 1.0, 0.85, 0.14 + pulse * 0.2))

	if hit_count > 0 and _type == "normal":
		draw_circle(Vector2.ZERO, (RADIUS + 8) * s,
			Color(1.0, 0.7, 0.0, minf(0.12 * hit_count, 0.45)))

	# Main sprite (or fallback procedural)
	if _peg_texture != null:
		var ts := 64.0 * s
		draw_texture_rect(_peg_texture, Rect2(-ts * 0.5, -ts * 0.5, ts, ts), false)
	else:
		var base  := _base_color()
		var fc    := _flash_color()
		var color := base.lerp(fc, t)
		draw_circle(Vector2.ZERO, (RADIUS + 3) * s, Color(color.r, color.g, color.b, 0.25))
		draw_circle(Vector2.ZERO, RADIUS * s, color)
		draw_circle(Vector2(-4, -5) * s, RADIUS * 0.3 * s, Color(1, 1, 1, 0.35))

	# Rotating spikes for bomb (animated overlay)
	if _type == "bomb" and not _destroyed:
		for i in 8:
			var a := TAU * i / 8.0 + _time * 1.4
			draw_line(Vector2(cos(a), sin(a)) * (RADIUS - 2) * s,
				Vector2(cos(a), sin(a)) * (RADIUS + 8) * s,
				Color(1.0, 0.45, 0.0, 0.4 + pulse * 0.3), 1.5)

	# Flash color overlay on hit
	if t > 0.0:
		var fc := _flash_color()
		draw_circle(Vector2.ZERO, RADIUS * s, Color(fc.r, fc.g, fc.b, t * 0.55))

	if _type != "normal":
		var font := ThemeDB.fallback_font
		var labels := {"gold": "×2", "bomb": "×4", "thorn": "!!", "amplify": "+"}
		var lbl: String = labels.get(_type, "")
		var lc := Color(0.05, 0.05, 0.0) if _type == "gold" else Color(1.0, 1.0, 1.0, 0.95)
		draw_string(font, Vector2(-7, 6) * s, lbl,
			HORIZONTAL_ALIGNMENT_LEFT, -1, int(11 * clampf(s, 0.5, 1.5)), lc)

func _base_color() -> Color:
	match _type:
		"gold":    return Color(1.0, 0.82, 0.0)
		"bomb":    return Color(1.0, 0.2, 0.05)
		"thorn":   return Color(0.75, 0.05, 0.82)
		"amplify": return Color(0.0, 0.85, 0.95)
	return Color(0.0, 0.71, 0.85)

func _flash_color() -> Color:
	match _type:
		"gold":    return Color(1.0, 1.0, 0.6)
		"bomb":    return Color(1.0, 0.7, 0.15)
		"thorn":   return Color(1.0, 0.3, 1.0)
		"amplify": return Color(0.5, 1.0, 1.0)
	return Color(1.0, 0.42, 0.0)
