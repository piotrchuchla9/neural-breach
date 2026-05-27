extends StaticBody2D

const RADIUS := 16.0

var damage_value := 10
var hit_count := 0
var flash_timer := 0.0
var _draw_scale := 1.0

func _ready() -> void:
	add_to_group("pegs")

func on_hit() -> void:
	hit_count += 1
	flash_timer = 0.25
	_draw_scale = 1.0
	var tw := create_tween()
	tw.tween_property(self, "_draw_scale", 1.55, 0.06)
	tw.tween_property(self, "_draw_scale", 1.0, 0.14).set_ease(Tween.EASE_OUT)
	queue_redraw()

func _process(delta: float) -> void:
	if flash_timer > 0 or _draw_scale != 1.0:
		flash_timer -= delta
		queue_redraw()

func _draw() -> void:
	var t := clampf(flash_timer / 0.25, 0.0, 1.0)
	var base := Color(0.0, 0.71, 0.85)
	var flash := Color(1.0, 0.42, 0.0)
	var color := base.lerp(flash, t)
	var s := _draw_scale

	if hit_count > 0:
		draw_circle(Vector2.ZERO, (RADIUS + 8) * s, Color(1.0, 0.7, 0.0, minf(0.12 * hit_count, 0.45)))

	draw_circle(Vector2.ZERO, (RADIUS + 3) * s, Color(color.r, color.g, color.b, 0.25))
	draw_circle(Vector2.ZERO, RADIUS * s, color)
	draw_circle(Vector2(-4, -5) * s, RADIUS * 0.3 * s, Color(1, 1, 1, 0.35))
