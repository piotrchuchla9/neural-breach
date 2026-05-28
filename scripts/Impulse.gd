extends RigidBody2D

signal peg_hit(peg: Node, damage: int, on_hit_type: String)
signal fork_requested(pos: Vector2, vel: Vector2)
signal scatter_requested(pos: Vector2, vel1: Vector2, vel2: Vector2)
signal finished

const TRAIL_MAX := 25
const MAX_SPEED := 1600.0
const RADIUS := 12.0

var active := false
var _done := false
var trail: Array[Vector2] = []

var _damage := 10
var _on_hit_type := "ricochet"
var _program_color := Color(0.0, 1.0, 0.78)
var _has_forked := false
var _ball_texture: Texture2D = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	var path := "res://assets/impulse/ball_base.svg"
	if ResourceLoader.exists(path):
		_ball_texture = load(path)
	hide()

func setup(program: Dictionary) -> void:
	var mat := PhysicsMaterial.new()
	mat.bounce = program.get("bounce", 0.85)
	mat.friction = 0.0
	physics_material_override = mat
	gravity_scale = program.get("gravity_scale", 0.3)
	_damage = program.get("damage", 10)
	_on_hit_type = program.get("on_hit", "ricochet")
	_program_color = program.get("color", Color(0.0, 1.0, 0.78))
	_has_forked = false

func launch(from: Vector2, direction: Vector2, speed: float) -> void:
	_done = false
	active = true
	trail.clear()
	position = from
	linear_velocity = direction.normalized() * speed
	show()

func launch_with_velocity(from: Vector2, velocity: Vector2) -> void:
	_done = false
	active = true
	trail.clear()
	position = from
	linear_velocity = velocity
	show()

func _physics_process(_delta: float) -> void:
	if not active:
		return

	var spd := linear_velocity.length()
	if spd > MAX_SPEED:
		linear_velocity = linear_velocity / spd * MAX_SPEED

	trail.push_front(global_position)
	if trail.size() > TRAIL_MAX:
		trail.pop_back()

	queue_redraw()

	if position.y > 1380 or position.y < -200 or position.x < -150 or position.x > 870:
		_deactivate()

func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("pegs"):
		return

	peg_hit.emit(body, _damage, _on_hit_type)

	if _on_hit_type == "fork" and not _has_forked:
		_has_forked = true
		var fork_vel := linear_velocity.rotated(deg_to_rad(38.0))
		linear_velocity = linear_velocity.rotated(deg_to_rad(-38.0))
		fork_requested.emit(global_position, fork_vel)

	if _on_hit_type == "scatter" and not _has_forked:
		_has_forked = true
		var vel1 := linear_velocity.rotated(deg_to_rad(42.0))
		var vel2 := linear_velocity.rotated(deg_to_rad(-42.0))
		scatter_requested.emit(global_position, vel1, vel2)

func _deactivate() -> void:
	if _done:
		return
	_done = true
	active = false
	linear_velocity = Vector2.ZERO
	trail.clear()
	hide()
	queue_redraw()
	finished.emit()

func _draw() -> void:
	if not active:
		return

	var c := _program_color
	for i in range(trail.size() - 1):
		var alpha := (1.0 - float(i) / trail.size()) * 0.7
		var width := maxf(1.5, RADIUS * (1.0 - float(i) / trail.size()))
		draw_line(to_local(trail[i]), to_local(trail[i + 1]), Color(c.r, c.g, c.b, alpha), width)

	draw_circle(Vector2.ZERO, RADIUS + 6, Color(c.r, c.g, c.b, 0.2))
	if _ball_texture != null:
		draw_texture_rect(_ball_texture, Rect2(-RADIUS * 2, -RADIUS * 2, RADIUS * 4, RADIUS * 4), false, c)
	else:
		draw_circle(Vector2.ZERO, RADIUS, c)
		draw_circle(Vector2(-3, -4), RADIUS * 0.35, Color(1, 1, 1, 0.6))
