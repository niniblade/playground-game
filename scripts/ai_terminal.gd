extends Node2D

## AI Terminal — the antagonist at the end of the corridor
## Phase-based eye color, gaslight visual tells, shutdown animation.

@onready var body: ColorRect = $Body
@onready var eye: ColorRect = $Eye
@onready var screen: ColorRect = $Screen

var _pulse_tween: Tween = null
var _current_phase: int = 0

# Phase eye colors: green → yellow → red
const PHASE_COLORS: Array[Color] = [
	Color("22c55e"),  # phase 0: calm green
	Color("eab308"),  # phase 1: annoyed yellow
	Color("ef4444"),  # phase 2: desperate red
]

func _ready() -> void:
	body.color = Color("1e1e2e")
	body.size = Vector2(80, 120)
	body.position = Vector2(-40, -85)

	screen.color = Color("0f172a")
	screen.size = Vector2(60, 44)
	screen.position = Vector2(-30, -71)

	eye.color = PHASE_COLORS[0]
	eye.size = Vector2(24, 24)
	eye.position = Vector2(-12, -56)

	_start_eye_pulse()


func _start_eye_pulse() -> void:
	if _pulse_tween:
		_pulse_tween.kill()
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(eye, "modulate:a", 0.3, 0.8)
	_pulse_tween.tween_property(eye, "modulate:a", 1.0, 0.8)


## Called by main.gd each question to update eye color per phase
func set_phase(phase: int) -> void:
	if phase == _current_phase:
		return
	_current_phase = clampi(phase, 0, PHASE_COLORS.size() - 1)
	var target_color = PHASE_COLORS[_current_phase]
	var tw = create_tween()
	tw.tween_property(eye, "color", target_color, 0.5)


## Subtle visual tell when AI is gaslighting — brief orange flicker
func gaslight_tell() -> void:
	var tw = create_tween()
	tw.tween_property(eye, "color", Color.ORANGE, 0.08)
	tw.tween_property(eye, "color", PHASE_COLORS[_current_phase], 0.15)
	# Screen gets a brief red tint
	tw.parallel().tween_property(screen, "color", Color(0.15, 0.05, 0.05, 1.0), 0.1)
	tw.tween_property(screen, "color", Color("0f172a"), 0.2)


## Player caught the AI lying — eye shrinks and flashes white
func caught_tell() -> void:
	var tw = create_tween()
	tw.tween_property(eye, "color", Color.WHITE, 0.1)
	tw.tween_property(self, "scale", Vector2(0.9, 0.9), 0.1)
	tw.tween_property(eye, "color", PHASE_COLORS[_current_phase], 0.2)
	tw.tween_property(self, "scale", Vector2(1.0, 1.0), 0.15)


func shutdown() -> void:
	if _pulse_tween:
		_pulse_tween.kill()

	var tw = create_tween()

	# Flash red rapidly
	tw.tween_property(eye, "color", Color.RED, 0.15)
	tw.tween_property(eye, "color", Color.GREEN, 0.1)
	tw.tween_property(eye, "color", Color.RED, 0.15)
	tw.tween_property(eye, "color", Color.GREEN, 0.1)
	tw.tween_property(eye, "color", Color.RED, 0.15)

	# Eye goes dark
	tw.tween_property(eye, "color", Color.BLACK, 0.5)

	# Screen goes dark
	tw.parallel().tween_property(screen, "color", Color.BLACK, 0.8)

	# Body dims
	tw.tween_property(body, "color", Color("111111"), 0.5)

	# Small shrink
	tw.tween_property(self, "scale", Vector2(0.85, 0.85), 0.4)
