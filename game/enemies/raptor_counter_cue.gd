extends Node2D

const RADIUS := 13.0
const CONFIRM_TIME := 0.42
const TRACK := Color("#191b24")
const APPROACH := Color("#ffb451")
const WINDOW := Color("#69edff")
const SUCCESS := Color("#41f342")

var _progress := -1.0
var _window_left := 0.0
var _confirm_left := 0.0

func _ready() -> void:
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded
	set_process(false)

func set_charge_progress(progress: float) -> void:
	if _progress != progress or _window_left > 0.0:
		_window_left = 0.0
		_progress = progress
		queue_redraw()

func show_window(remaining: float) -> void:
	_progress = -1.0
	_window_left = remaining
	queue_redraw()

func confirm() -> void:
	_progress = -1.0
	_window_left = 0.0
	_confirm_left = CONFIRM_TIME
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	_confirm_left = maxf(0.0, _confirm_left - delta)
	if _confirm_left == 0.0:
		set_process(false)
	queue_redraw()

func _draw() -> void:
	if _confirm_left > 0.0:
		var alpha := minf(1.0, _confirm_left * 7.0)
		var expansion := (1.0 - _confirm_left / CONFIRM_TIME) * 16.0
		draw_circle(Vector2.ZERO, RADIUS + 2.0, Color(TRACK, alpha), true, -1.0, true)
		draw_arc(Vector2.ZERO, RADIUS + expansion, 0.0, TAU, 32, Color(SUCCESS, alpha), 2.5, true)
		draw_polyline(PackedVector2Array([Vector2(-6, 0), Vector2(-2, 5), Vector2(7, -5)]), Color(SUCCESS, alpha), 3.0, true)
	elif _window_left > 0.0:
		draw_circle(Vector2.ZERO, RADIUS + 3.0, TRACK, true, -1.0, true)
		var sweep := maxf(0.15, TAU * _window_left)
		draw_arc(Vector2.ZERO, RADIUS, -PI / 2.0, sweep - PI / 2.0, 32, WINDOW, 3.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -7), Vector2(6, 0), Vector2(0, 7), Vector2(-6, 0)]), WINDOW)
		var pulse := clampf((_window_left - 0.65) / 0.35, 0.0, 1.0)
		if pulse > 0.0:
			draw_arc(Vector2.ZERO, RADIUS + 4.0 + (1.0 - pulse) * 10.0,
				0.0, TAU, 32, Color(WINDOW, pulse), 2.0, true)
	elif _progress >= 0.0:
		draw_circle(Vector2.ZERO, RADIUS + 3.0, TRACK, true, -1.0, true)
		var sweep := lerpf(0.7, TAU, _progress)
		draw_arc(Vector2.ZERO, RADIUS, -PI / 2.0, sweep - PI / 2.0, 32, APPROACH, 3.0, true)
