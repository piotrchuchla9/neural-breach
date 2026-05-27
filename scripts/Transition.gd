extends CanvasLayer

var _rect: ColorRect
var _tween: Tween

func _ready() -> void:
	layer = 128
	_rect = ColorRect.new()
	_rect.color = Color(0, 0, 0, 0)
	_rect.anchors_preset = Control.PRESET_FULL_RECT
	add_child(_rect)

func fade_to(path: String) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_rect, "color", Color(0, 0, 0, 1), 0.25)
	_tween.tween_callback(func(): get_tree().change_scene_to_file(path))
	_tween.tween_property(_rect, "color", Color(0, 0, 0, 0), 0.35)
