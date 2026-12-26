extends Control
# Thumb stick for the left side of the screen. Read "value" (-1..1 on each axis).

const RADIUS := 110.0
var value := Vector2.ZERO
var finger := -1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(RADIUS * 2, RADIUS * 2)

func _centre() -> Vector2:
	return Vector2(190, get_viewport_rect().size.y - 180)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and finger == -1 and event.position.distance_to(_centre()) < RADIUS * 1.6:
			finger = event.index
			_move(event.position)
		elif not event.pressed and event.index == finger:
			finger = -1
			value = Vector2.ZERO
			queue_redraw()
	elif event is InputEventScreenDrag and event.index == finger:
		_move(event.position)

func _move(at: Vector2) -> void:
	value = ((at - _centre()) / RADIUS).limit_length(1.0)
	queue_redraw()

func _draw() -> void:
	draw_circle(_centre(), RADIUS, Color(0, 0, 0, 0.3))
	draw_circle(_centre() + value * RADIUS * 0.7, 50, Color(1, 1, 1, 0.65))
