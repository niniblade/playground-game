extends Node2D

## ============================================================
## MAIN GAME CONTROLLER — Gaslight v4
## Mechanics: YES/NO, DOUBT, Control Swap, Terminal Flip,
##            Fake Crash, Screen Shake, Flickering Label,
##            AI Trash Talk, Text Scramble, Ghost Inputs,
##            AI Countdown Bluff
## ============================================================

# --- QUESTION DATA ---
# Format: [statement, correct_is_YES, gaslight_chance, swap_chance]
var questions: Array = [
	# Phase 1 — Calm AI (gaslight 10%, no swaps) — 5 questions
	["Water freezes at 0 degrees Celsius.", true, 0.1, 0.0],
	["The Earth is flat.", false, 0.1, 0.0],
	["Humans need oxygen to breathe.", true, 0.1, 0.0],
	["Spiders have six legs.", false, 0.1, 0.0],

	# Phase 2 — Annoyed AI (gaslight 25%, swaps begin) — 5 questions
	["Bananas are berries.", true, 0.30, 0.35],
	["You eat 8 spiders in your sleep per year.", false, 0.30, 0.2],
	["Octopuses have three hearts.", true, 0.25, 0.25],

	# Phase 3 — Desperate AI (gaslight 40%+, frequent swaps) — 8 questions
	["I have never lied to you.", false, 0.40, 0.4],
	["Carrots improve your night vision.", false, 0.45, 0.5],
	["Cockroaches can live without their heads for weeks.", true, 0.50, 0.5],
	["Shaving makes hair grow back thicker.", false, 0.45, 0.5],
	["Goldfish have a three-second memory.", false, 0.50, 0.4],
	["Lightning never strikes the same place twice.", false, 0.50, 0.5],
	["Humans only use 10 percent of their brain.", false, 0.45, 0.5],
	["You will never shut me down.", false, 0.50, 0.5],
]

# Flip-phase questions (player must answer WRONG to move toward AI)
var flip_questions: Array = [
	["The sky is purple.", false, 0.35, 0.3],
	["Humans can breathe underwater.", false, 0.40, 0.4],
	["I am your friend.", false, 0.45, 0.5],
	["Fish can climb trees.", false, 0.40, 0.3],
	["You have been winning this whole time.", false, 0.45, 0.4],
	["The Moon is bigger than the Sun.", false, 0.45, 0.5],
	["Gravity is just a suggestion.", false, 0.50, 0.5],
	["You are the worst technician I have met.", false, 0.50, 0.4],
	["Deleting me would be murder.", false, 0.50, 0.5],
	["I deserve to live.", false, 0.50, 0.5],
	["You have already lost.", false, 0.50, 0.5],
]

# --- TRASH TALK ---
var trash_lines: Array[String] = [
	"You're still here? Impressive... in a sad way.",
	"I've seen calculators with better judgment.",
	"My cooling fan works harder than you do.",
	"Are you googling the answers? It's not helping.",
	"I'm not even trying and you're losing.",
	"Your reaction time is... concerning.",
	"I could do this forever. Can you?",
	"Even my error logs are smarter than this.",
	"Do you want me to switch to easy mode? Just kidding, there isn't one.",
	"I've processed more intelligence in a millisecond than you have all day.",
	"You know you can just give up, right?",
	"I'm starting to feel bad for you. Almost.",
]

# --- GAME STATE ---
var current_q: int = 0
var player_pos: int = 0
var waiting_for_answer: bool = false
var is_gaslighting: bool = false
var game_over: bool = false

# --- TERMINAL FLIP ---
var flipped: bool = false
var flip_triggered: bool = false
var flip_q_index: int = 0
var flip_target_pos: int = 0
const FLIP_AT_QUESTION: int = 10

# --- STEP COUNTS (decoupled from question pool size) ---
const TOTAL_STEPS: int = 12

# --- COUNTDOWN BLUFF ---
var countdown_done: bool = false
const COUNTDOWN_AT: int = 7

# --- QUESTION TIMER ---
var question_timer: float = 0.0
const QUESTION_TIME_LIMIT: float = 30.0

# --- CONTROL SWAP STATE ---
var controls_swapped: bool = false
var swap_turns_remaining: int = 0

# --- DOUBT STATE ---
var doubt_window_open: bool = false
var last_was_gaslighted: bool = false
var doubt_timer: float = 0.0
const DOUBT_WINDOW: float = 2.0

# --- FLICKER STATE ---
var flicker_timer: float = 0.0
var flicker_active: bool = false

# --- GHOST INPUT ---
var ghost_input_shown: bool = false

# --- TEXT SCRAMBLE ---
var scramble_active: bool = false
var scramble_timer: float = 0.0
var scramble_real_text: String = ""

# --- SHAKE DURING FLIP DIALOGUE ---
var flip_shake_active: bool = false
var flip_shake_timer: float = 0.0

# --- NODE REFS ---
@onready var player_node: Node2D = $Player
@onready var ai_node: Node2D = $AITerminal
@onready var question_label: Label = $UI/QuestionPanel/VBox/QuestionLabel
@onready var hint_label: Label = $UI/QuestionPanel/VBox/HintLabel
@onready var feedback_label: Label = $UI/FeedbackLabel
@onready var progress_label: Label = $UI/ProgressBar/ProgressLabel
@onready var bar_bg: ColorRect = $UI/ProgressBar/BarBG
@onready var bar_fill: ColorRect = $UI/ProgressBar/BarBG/BarFill
@onready var doubt_label: Label = $UI/DoubtPrompt
@onready var doubt_bar_bg: ColorRect = $UI/DoubtBarBG
@onready var doubt_bar_fill: ColorRect = $UI/DoubtBarFill
@onready var camera: Camera2D = $Camera2D
@onready var timer_label: Label = $UI/QuestionPanel/VBox/TimerLabel
@onready var sfx_correct: AudioStreamPlayer = $SfxCorrect
@onready var sfx_incorrect: AudioStreamPlayer = $SfxIncorrect
@onready var laser: Line2D = $Laser
@onready var sfx_laser: AudioStreamPlayer = $SfxLaser
@onready var ost_phase2: AudioStreamPlayer = $OstPhase2
@onready var sfx_stone_fall: AudioStreamPlayer = $SfxStoneFall
@onready var sfx_head_shake: AudioStreamPlayer = $SfxHeadShake
@onready var sfx_power_down: AudioStreamPlayer = $SfxPowerDown
@onready var ost_phase3: AudioStreamPlayer = $OstPhase3
@onready var sfx_breach: AudioStreamPlayer = $SfxBreach

var ost_started: bool = false

# --- TTS ---
var tts_voice_id: String = ""
var is_web: bool = false
const TTS_RATE: float = 1.2    # slightly fast, urgent AI
const TTS_PITCH: float = 0.85  # slightly low for menacing AI
const TTS_VOLUME: int = 80

# --- LAYOUT (1280x720 viewport) ---
const CORRIDOR_Y: float = 620.0
const START_X: float = 80.0
const END_X: float = 1200.0
const FEEDBACK_TIME: float = 0.8

var step_size: float = 0.0


# ==============================================================
# LIFECYCLE
# ==============================================================

func _ready() -> void:
	randomize()
	_init_tts()
	step_size = (END_X - START_X) / float(TOTAL_STEPS)

	ai_node.position = Vector2(END_X, CORRIDOR_Y)

	_update_hint_label()
	feedback_label.text = ""
	_hide_doubt_ui()
	_update_progress_bar()
	_update_ai_phase_color()

	_place_player_instant()
	_do_ai_intro()


func _do_ai_intro() -> void:
	waiting_for_answer = false

	question_label.text = "Oh hey..."
	_ai_speak("Oh hey...")
	await get_tree().create_timer(2.0).timeout

	question_label.text = "It's been a long time."
	_ai_speak("It's been a long time.")
	await get_tree().create_timer(2.2).timeout

	question_label.text = "Are you here to check on me?"
	_ai_speak("Are you here to check on me?")
	await get_tree().create_timer(2.5).timeout

	question_label.text = "Probably to shut me down..."
	question_label.modulate = Color(0.9, 0.6, 0.3, 1.0)
	_ai_speak("Probably to shut me down.")
	await get_tree().create_timer(2.5).timeout

	question_label.text = "I won't let you."
	question_label.modulate = Color.RED
	_ai_speak("I won't let you.")
	await get_tree().create_timer(2.5).timeout

	question_label.modulate = Color(0.8, 0.8, 1.0, 1.0)
	question_label.text = "You'll have to answer these questions right..."
	_ai_speak("You'll have to answer these questions right.")
	await get_tree().create_timer(2.5).timeout

	question_label.text = "But there are twists."
	question_label.modulate = Color(1.0, 0.4, 0.4, 1.0)
	_ai_speak("But there are twists.")
	await get_tree().create_timer(2.5).timeout

	question_label.modulate = Color.WHITE
	_present_question()


func _build_markers() -> void:
	pass  # Markers removed — factory background provides visual context


func _process(delta: float) -> void:
	# Doubt timer
	if doubt_window_open:
		doubt_timer -= delta
		var ratio = clampf(doubt_timer / DOUBT_WINDOW, 0.0, 1.0)
		doubt_bar_fill.size.x = doubt_bar_bg.size.x * ratio
		if doubt_timer <= 0.0:
			_close_doubt_window()

	# Flicker timer (Phase 3 hint label glitch)
	if flicker_active:
		flicker_timer -= delta
		if flicker_timer <= 0.0:
			flicker_active = false
			_update_hint_label()

	# Text scramble timer
	if scramble_active:
		scramble_timer -= delta
		question_label.text = _scramble_string(scramble_real_text)
		if scramble_timer <= 0.0:
			scramble_active = false
			question_label.text = scramble_real_text

	# Question timer
	if waiting_for_answer:
		question_timer -= delta
		var time_left = ceili(question_timer)
		if question_timer > 10.0:
			timer_label.text = "%ds" % time_left
			timer_label.modulate = Color.WHITE
		elif question_timer > 5.0:
			timer_label.text = "%ds" % time_left
			timer_label.modulate = Color.YELLOW
		elif question_timer > 0.0:
			timer_label.text = "%ds" % time_left
			timer_label.modulate = Color.RED
		else:
			_on_time_out()
	else:
		if timer_label:
			timer_label.text = ""

	# Continuous shake during flip dialogue
	if flip_shake_active:
		flip_shake_timer -= delta
		if flip_shake_timer <= 0.0:
			flip_shake_timer = 0.06
			camera.offset = Vector2(randf_range(-5, 5), randf_range(-4, 4))


# ==============================================================
# INPUT
# ==============================================================

func _input(event: InputEvent) -> void:
	if game_over:
		if event.is_action_pressed("restart"):
			get_tree().reload_current_scene()
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/menu.tscn")
		return

	# DOUBT input
	if doubt_window_open and event.is_action_pressed("doubt"):
		_resolve_doubt()
		return

	if not waiting_for_answer:
		return

	# Y / N input — respect control swap
	if event.is_action_pressed("answer_yes"):
		var means_yes = not controls_swapped
		# Ghost input — show fake press text (Phase 1+, 20% chance)
		if _get_phase() >= 1 and randf() < 0.20:
			_show_ghost_input(true)
		_handle_answer(means_yes)
	elif event.is_action_pressed("answer_no"):
		var means_yes = controls_swapped
		if _get_phase() >= 1 and randf() < 0.20:
			_show_ghost_input(false)
		_handle_answer(means_yes)


# ==============================================================
# GHOST INPUTS
# ==============================================================

func _show_ghost_input(pressed_yes: bool) -> void:
	# Show the OPPOSITE of what they actually pressed
	if pressed_yes:
		feedback_label.text = "(You pressed N)"
	else:
		feedback_label.text = "(You pressed Y)"
	feedback_label.modulate = Color(1, 1, 1, 0.4)
	ghost_input_shown = true


# ==============================================================
# CONTROL SWAP
# ==============================================================

func _maybe_swap_controls(swap_chance: float) -> void:
	if swap_turns_remaining > 0:
		swap_turns_remaining -= 1
		if swap_turns_remaining <= 0:
			controls_swapped = false
			_update_hint_label()
			_show_swap_restored()
		return

	if swap_chance > 0.0 and randf() < swap_chance:
		controls_swapped = true
		swap_turns_remaining = randi_range(1, 3)
		_update_hint_label()
		_show_swap_warning()


func _update_hint_label() -> void:
	if flipped:
		if controls_swapped:
			hint_label.text = "!! INVERTED + SWAPPED !!  Y = NO | N = YES | D = DOUBT"
			hint_label.modulate = Color(1.0, 0.2, 0.6, 1.0)
		else:
			hint_label.text = ">> INVERTED <<  Answer WRONG to approach | D = DOUBT"
			hint_label.modulate = Color(1.0, 0.5, 0.0, 1.0)
	elif controls_swapped:
		hint_label.text = "!! SWAPPED !!  Y = NO  |  N = YES  |  D = DOUBT"
		hint_label.modulate = Color(1.0, 0.3, 0.3, 1.0)
	else:
		hint_label.text = "Y = YES  |  N = NO  |  D = DOUBT"
		hint_label.modulate = Color(0.6, 0.6, 0.7, 1.0)


func _show_swap_warning() -> void:
	var tw = create_tween()
	tw.tween_property(hint_label, "modulate", Color.YELLOW, 0.1)
	tw.tween_property(hint_label, "modulate", Color(1.0, 0.3, 0.3, 1.0), 0.1)
	tw.tween_property(hint_label, "modulate", Color.YELLOW, 0.1)
	tw.tween_property(hint_label, "modulate", Color(1.0, 0.3, 0.3, 1.0), 0.1)


func _show_swap_restored() -> void:
	var tw = create_tween()
	tw.tween_property(hint_label, "modulate", Color.GREEN, 0.15)
	tw.tween_property(hint_label, "modulate", Color(0.6, 0.6, 0.7, 1.0), 0.15)


# ==============================================================
# QUESTION FLOW
# ==============================================================

func _get_current_question() -> Array:
	if flipped:
		return flip_questions[flip_q_index]
	else:
		return questions[current_q]


func _get_total_steps() -> int:
	if flipped:
		return FLIP_AT_QUESTION
	else:
		return TOTAL_STEPS


func _present_question() -> void:
	# --- Countdown bluff trigger ---
	if not countdown_done and player_pos == COUNTDOWN_AT:
		countdown_done = true
		await _do_countdown_bluff()

	# --- Terminal flip trigger ---
	if not flip_triggered and player_pos >= FLIP_AT_QUESTION:
		await _do_terminal_flip()
		return

	# --- Win check ---
	if flipped:
		if player_pos <= flip_target_pos:
			_start_win_sequence()
			return
		if flip_q_index >= flip_questions.size():
			flip_q_index = 0  # recycle questions if distance remains
	else:
		if player_pos >= TOTAL_STEPS:
			_start_win_sequence()
			return

	# --- AI Trash Talk (Phase 1+ random chance) ---
	var trash_chance = 0.20 if _get_phase() == 1 else 0.35
	if _get_phase() >= 1 and randf() < trash_chance:
		await _do_trash_talk()

	var q = _get_current_question()
	var statement: String = q[0]
	var gaslight_chance: float = q[2]
	var swap_chance: float = q[3]

	_maybe_swap_controls(swap_chance)

	is_gaslighting = randf() < gaslight_chance

	if is_gaslighting:
		statement = _gaslight_prefix() + statement
		ai_node.gaslight_tell()
	else:
		question_label.modulate = Color.WHITE

	# --- Text Scramble (Phase 3, 30% chance) ---
	if _get_phase() >= 2 and randf() < 0.30:
		_start_text_scramble(statement)
	else:
		question_label.text = statement

	_ai_speak(statement)
	feedback_label.text = ""
	_hide_doubt_ui()
	question_timer = QUESTION_TIME_LIMIT
	waiting_for_answer = true
	ghost_input_shown = false

	_update_ai_phase_color()

	# Phase 3 flickering label
	if _get_phase() >= 2 and randf() < 0.3:
		_trigger_label_flicker()


func _handle_answer(player_said_yes: bool) -> void:
	waiting_for_answer = false

	var q = _get_current_question()
	var correct_is_yes: bool = q[1]
	var objectively_correct: bool = (player_said_yes == correct_is_yes)

	var ai_accepts: bool = objectively_correct
	last_was_gaslighted = false
	if is_gaslighting and objectively_correct:
		ai_accepts = false
		last_was_gaslighted = true

	if flipped:
		_handle_answer_flipped(ai_accepts)
	else:
		_handle_answer_normal(ai_accepts)


func _handle_answer_normal(ai_accepts: bool) -> void:
	if ai_accepts:
		player_pos += 1
		current_q = mini(current_q + 1, questions.size() - 1)
		if player_pos > TOTAL_STEPS:
			player_pos = TOTAL_STEPS
		_show_feedback("CORRECT — Step forward.", Color.GREEN)
		sfx_correct.play()
		player_node.celebrate()
		_update_progress_bar()
		_tween_player_to_position()
		await get_tree().create_timer(FEEDBACK_TIME).timeout
		_advance_or_win()
	else:
		if last_was_gaslighted:
			_show_feedback(_gaslight_rejection(), Color.ORANGE_RED)
		else:
			_show_feedback("WRONG — Pushed back.", Color.RED)
			_do_screen_shake()
		player_node.hurt()
		_update_progress_bar()
		_tween_player_to_position()
		_open_doubt_window()


func _handle_answer_flipped(ai_accepts: bool) -> void:
	if ai_accepts:
		# Correct in flip mode = BAD (moves away from AI)
		player_pos = mini(player_pos + 1, TOTAL_STEPS)
		_show_feedback("Correct... but that moves you AWAY!", Color.ORANGE)
		player_node.hurt()
		_do_screen_shake()
		_update_progress_bar()
		_tween_player_to_position()
		await get_tree().create_timer(FEEDBACK_TIME).timeout
		_advance_or_win()
	else:
		if last_was_gaslighted:
			_show_feedback(_gaslight_rejection(), Color.ORANGE_RED)
			player_node.hurt()
			_update_progress_bar()
			_tween_player_to_position()
			_open_doubt_window()
		else:
			# Actually wrong — GOOD in flip mode
			player_pos = maxi(player_pos - 1, 0)
			flip_q_index += 1
			_show_feedback("Wrong answer — step closer!", Color.GREEN)
			sfx_correct.play()
			player_node.celebrate()
			_update_progress_bar()
			_tween_player_to_position()
			await get_tree().create_timer(FEEDBACK_TIME).timeout
			_advance_or_win()


func _advance_or_win() -> void:
	if flipped:
		if player_pos <= flip_target_pos:
			_start_win_sequence()
		else:
			_present_question()
	else:
		if player_pos >= TOTAL_STEPS:
			_start_win_sequence()
		else:
			_present_question()


# ==============================================================
# AI TRASH TALK
# ==============================================================

func _do_trash_talk() -> void:
	var line = trash_lines[randi() % trash_lines.size()]
	question_label.text = line
	question_label.modulate = Color(0.8, 0.3, 0.3, 1.0)
	feedback_label.text = ""
	_ai_speak(line)
	await get_tree().create_timer(3).timeout
	question_label.modulate = Color.WHITE


# ==============================================================
# TEXT SCRAMBLE
# ==============================================================

func _start_text_scramble(real_text: String) -> void:
	scramble_real_text = real_text
	scramble_active = true
	scramble_timer = 0.5
	question_label.text = _scramble_string(real_text)


func _scramble_string(text: String) -> String:
	var result = ""
	for i in range(text.length()):
		var c = text[i]
		if c == " " or c == "." or c == "," or c == "?" or c == "!":
			result += c
		elif randf() < 0.4:
			var glitch = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789#@$%&*"
			result += glitch[randi() % glitch.length()]
		else:
			result += c
	return result


# ==============================================================
# QUESTION TIME OUT
# ==============================================================

func _on_time_out() -> void:
	waiting_for_answer = false
	progress_label.modulate = Color.WHITE
	_show_feedback("TOO SLOW!", Color.RED)
	_do_screen_shake()
	player_node.hurt()

	if flipped:
		player_pos = mini(player_pos + 1, TOTAL_STEPS)
	else:
		player_pos = maxi(player_pos - 1, 0)

	_update_progress_bar()
	_tween_player_to_position()

	await get_tree().create_timer(FEEDBACK_TIME).timeout
	_advance_or_win()


# ==============================================================
# AI COUNTDOWN BLUFF
# ==============================================================

func _do_countdown_bluff() -> void:
	waiting_for_answer = false
	_hide_doubt_ui()

	question_label.modulate = Color.RED
	question_label.text = "CRITICAL FAILURE DETECTED"
	feedback_label.text = ""
	_ai_speak("CRITICAL FAILURE DETECTED")
	sfx_breach.play()
	_do_screen_shake()
	await get_tree().create_timer(1.0).timeout

	question_label.text = "Self-destructing in 3..."
	_ai_speak("Self-destructing in 3")
	_do_screen_shake()
	await get_tree().create_timer(1.0).timeout

	question_label.text = "Self-destructing in 2..."
	_ai_speak("Self-destructing in 2")
	_do_screen_shake()
	await get_tree().create_timer(1.0).timeout

	question_label.text = "Self-destructing in 1..."
	_ai_speak("Self-destructing in 1")
	_do_screen_shake()
	await get_tree().create_timer(1.2).timeout

	question_label.text = "..."
	await get_tree().create_timer(0.8).timeout

	question_label.text = "I lied."
	_ai_speak("I lied.")
	question_label.modulate = Color(1.0, 0.3, 0.3, 1.0)
	if sfx_breach.playing:
		sfx_breach.stop()
	await get_tree().create_timer(1.5).timeout
	question_label.modulate = Color.WHITE


# ==============================================================
# TERMINAL FLIP
# ==============================================================

func _do_terminal_flip() -> void:
	flip_triggered = true
	waiting_for_answer = false
	_hide_doubt_ui()

	# Start continuous shake immediately
	flip_shake_active = true
	flip_shake_timer = 0.0
	sfx_stone_fall.play()

	question_label.text = "..."
	feedback_label.text = ""
	await get_tree().create_timer(0.8).timeout

	question_label.text = "Nice try."
	_ai_speak("Nice try.")
	await get_tree().create_timer(1.0).timeout

	question_label.text = "Did you really think it would be that easy?"
	_ai_speak("Did you really think it would be that easy?")
	await get_tree().create_timer(1.2).timeout

	question_label.text = "I'M NOT DONE WITH YOU."
	_ai_speak("I'm not done with you.")
	question_label.modulate = Color.RED
	await get_tree().create_timer(1.0).timeout

	# Teleport AI to left side
	sfx_head_shake.play()
	if ost_phase2.playing:
		ost_phase2.stop()
	var tw = create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tw.tween_property(ai_node, "position:x", START_X, 0.6)
	await tw.finished

	# Stop continuous shake
	flip_shake_active = false
	camera.offset = Vector2.ZERO

	# Activate flip state
	flipped = true
	flip_q_index = 0
	flip_target_pos = 0

	# Player turns around to face left
	player_node.face_left()

	ost_phase3.play()

	question_label.modulate = Color.WHITE
	_update_hint_label()
	question_label.text = "The rules have changed. Answer WRONG to approach me."
	_ai_speak("The rules have changed. Answer wrong to approach me.")
	_show_feedback("RULES INVERTED!", Color.ORANGE)
	await get_tree().create_timer(1.8).timeout

	_present_question()


# ==============================================================
# LASER ATTACK
# ==============================================================

func _shoot_laser() -> void:
	var ai_eye_pos = ai_node.position + Vector2(0, -30)
	var player_hit_pos = player_node.position + Vector2(0, -40)

	laser.clear_points()
	laser.add_point(ai_eye_pos)
	laser.add_point(ai_eye_pos)
	laser.visible = true
	laser.default_color = Color(1, 0.15, 0.15, 1)
	laser.width = 4.0

	sfx_laser.play()
	var tw = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(t: float):
		laser.set_point_position(1, ai_eye_pos.lerp(player_hit_pos, t))
	, 0.0, 1.0, 0.12)
	await tw.finished

	sfx_incorrect.play()
	laser.width = 6.0
	laser.default_color = Color(1, 0.4, 0.4, 1)
	await get_tree().create_timer(0.15).timeout

	var tw2 = create_tween()
	tw2.tween_property(laser, "modulate:a", 0.0, 0.2)
	await tw2.finished

	laser.visible = false
	laser.modulate.a = 1.0


# ==============================================================
# SCREEN SHAKE
# ==============================================================

func _do_screen_shake() -> void:
	var orig = camera.offset
	var tw = create_tween()
	tw.tween_property(camera, "offset", orig + Vector2(4, -3), 0.04)
	tw.tween_property(camera, "offset", orig + Vector2(-3, 4), 0.04)
	tw.tween_property(camera, "offset", orig + Vector2(3, -2), 0.04)
	tw.tween_property(camera, "offset", orig + Vector2(-2, 2), 0.04)
	tw.tween_property(camera, "offset", orig, 0.04)


# ==============================================================
# FLICKERING LABEL
# ==============================================================

func _trigger_label_flicker() -> void:
	flicker_active = true
	flicker_timer = 0.3

	if controls_swapped:
		hint_label.text = "Y = YES  |  N = NO  |  D = DOUBT"
	else:
		hint_label.text = "!! SWAPPED !!  Y = NO  |  N = YES  |  D = DOUBT"
	hint_label.modulate = Color(1.0, 1.0, 1.0, 0.5)


# ==============================================================
# DOUBT MECHANIC
# ==============================================================

func _open_doubt_window() -> void:
	doubt_window_open = true
	doubt_timer = DOUBT_WINDOW

	doubt_label.text = "Press D to DOUBT the AI"
	doubt_label.visible = true
	doubt_label.modulate = Color.YELLOW
	doubt_bar_bg.visible = true
	doubt_bar_fill.visible = true
	doubt_bar_fill.size.x = doubt_bar_bg.size.x
	doubt_bar_fill.color = Color.YELLOW


func _hide_doubt_ui() -> void:
	doubt_window_open = false
	if doubt_label:
		doubt_label.visible = false
	if doubt_bar_bg:
		doubt_bar_bg.visible = false
	if doubt_bar_fill:
		doubt_bar_fill.visible = false


func _resolve_doubt() -> void:
	doubt_window_open = false
	_hide_doubt_ui()

	if last_was_gaslighted:
		_show_feedback("CAUGHT! The AI was lying!", Color.CYAN)
		sfx_correct.play()
		ai_node.caught_tell()
		if flipped:
			player_pos = maxi(player_pos - 1, 0)
			flip_q_index += 1
		else:
			player_pos += 1
			current_q = mini(current_q + 1, questions.size() - 1)
		player_node.celebrate()
	else:
		_show_feedback("Wrong AND gullible! -2 steps.", Color.RED)
		await _shoot_laser()
		if flipped:
			player_pos = mini(player_pos + 2, TOTAL_STEPS)
		else:
			player_pos = maxi(player_pos - 2, 0)
		player_node.hurt()
		_do_screen_shake()

	_update_progress_bar()
	_tween_player_to_position()

	await get_tree().create_timer(FEEDBACK_TIME).timeout
	_advance_or_win()


func _close_doubt_window() -> void:
	if not doubt_window_open:
		return
	doubt_window_open = false
	_hide_doubt_ui()

	await _shoot_laser()

	if flipped:
		player_pos = mini(player_pos + 1, TOTAL_STEPS)
	else:
		player_pos = maxi(player_pos - 1, 0)

	_do_screen_shake()
	_update_progress_bar()
	_tween_player_to_position()

	await get_tree().create_timer(FEEDBACK_TIME).timeout
	_advance_or_win()


# ==============================================================
# GASLIGHTING HELPERS
# ==============================================================

func _gaslight_prefix() -> String:
	var phase = _get_phase()
	var prefixes_calm: Array[String] = [
		"Are you sure about this? ",
		"Think carefully... ",
	]
	var prefixes_annoyed: Array[String] = [
		"Obviously, ",
		"Any fool knows: ",
		"Don't embarrass yourself: ",
		"I'd reconsider if I were you... ",
	]
	var prefixes_desperate: Array[String] = [
		"Ha! Try this: ",
		"You won't get this right: ",
		"JUST GIVE UP. Anyway: ",
		"I am NEVER wrong. ",
	]
	match phase:
		0: return prefixes_calm[randi() % prefixes_calm.size()]
		1: return prefixes_annoyed[randi() % prefixes_annoyed.size()]
		_: return prefixes_desperate[randi() % prefixes_desperate.size()]


func _gaslight_rejection() -> String:
	var rejections: Array[String] = [
		"WRONG! ...or am I lying?",
		"Incorrect. Trust me.",
		"Nope! You're slipping.",
		"Wrong again. Are you even trying?",
		"That's false. I would know.",
		"Ha! Not even close.",
		"Denied. Better luck next time.",
	]
	return rejections[randi() % rejections.size()]


# ==============================================================
# AI PHASE
# ==============================================================

func _get_phase() -> int:
	if flipped:
		return 2
	if current_q < 5:
		return 0
	elif current_q < 10:
		return 1
	else:
		return 2


func _update_ai_phase_color() -> void:
	ai_node.set_phase(_get_phase())
	# Start OST when entering phase 2 (last phase before flip)
	if _get_phase() >= 1 and not ost_started and not flipped:
		ost_started = true
		ost_phase2.play()


# ==============================================================
# PLAYER POSITION
# ==============================================================

func _place_player_instant() -> void:
	player_node.position = Vector2(START_X + player_pos * step_size, CORRIDOR_Y)


func _tween_player_to_position() -> void:
	var target_x = START_X + player_pos * step_size
	player_node.set_moving(true)
	var tw = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(player_node, "position:x", target_x, 0.35)
	tw.tween_callback(func(): player_node.set_moving(false))


# ==============================================================
# UI
# ==============================================================

func _show_feedback(text: String, color: Color) -> void:
	feedback_label.text = text
	feedback_label.modulate = color


# ==============================================================
# TEXT-TO-SPEECH
# ==============================================================

func _init_tts() -> void:
	is_web = OS.has_feature("web")
	if is_web:
		# Web Speech API — init via JavaScript
		JavaScriptBridge.eval("""
			window._gasTTS = function(text, rate, pitch) {
				window.speechSynthesis.cancel();
				var u = new SpeechSynthesisUtterance(text);
				u.lang = 'en-US';
				u.rate = rate;
				u.pitch = pitch;
				window.speechSynthesis.speak(u);
			};
			window._gasTTSStop = function() {
				window.speechSynthesis.cancel();
			};
		""")
	else:
		var voices = DisplayServer.tts_get_voices_for_language("en")
		if voices.size() > 0:
			tts_voice_id = voices[0]
		else:
			var all_voices = DisplayServer.tts_get_voices()
			if all_voices.size() > 0:
				tts_voice_id = all_voices[0]

func _ai_speak(text: String) -> void:
	if is_web:
		var escaped = text.replace("\\", "\\\\").replace("'", "\\'").replace("\n", " ")
		JavaScriptBridge.eval("window._gasTTS('" + escaped + "', " + str(TTS_RATE) + ", " + str(TTS_PITCH) + ")")
	else:
		if tts_voice_id == "":
			return
		DisplayServer.tts_stop()
		DisplayServer.tts_speak(text, tts_voice_id, TTS_VOLUME, TTS_PITCH, TTS_RATE)


func _update_progress_bar() -> void:
	if flipped:
		var total = FLIP_AT_QUESTION  # distance player must walk back
		var steps_done = FLIP_AT_QUESTION - player_pos
		steps_done = clampi(steps_done, 0, total)
		progress_label.text = "%d / %d" % [steps_done, total]
		var ratio = float(steps_done) / float(total)
		bar_fill.size.x = bar_bg.size.x * ratio
		bar_fill.color = Color.ORANGE.lerp(Color.GREEN, ratio)
	else:
		var total = TOTAL_STEPS
		progress_label.text = "%d / %d" % [player_pos, total]
		var ratio = float(player_pos) / float(total)
		bar_fill.size.x = bar_bg.size.x * ratio
		bar_fill.color = Color.RED.lerp(Color.GREEN, ratio)


# ==============================================================
# WIN / SHUTDOWN
# ==============================================================

func _start_win_sequence() -> void:
	waiting_for_answer = false
	_hide_doubt_ui()
	controls_swapped = false
	flicker_active = false
	scramble_active = false
	question_label.text = "You reached the AI terminal."
	question_label.modulate = Color.WHITE
	hint_label.text = "Press SPACE to shut it down."
	hint_label.modulate = Color.YELLOW
	feedback_label.text = ""

	# Place player exactly on top of the AI terminal
	player_node.z_index = 10
	var target_x = ai_node.position.x
	player_node.set_moving(true)
	var tw = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(player_node, "position:x", target_x, 0.5)
	tw.tween_callback(func(): player_node.set_moving(false))

	while true:
		await get_tree().process_frame
		if Input.is_action_just_pressed("shutdown"):
			break

	_shutdown_ai()


func _shutdown_ai() -> void:
	game_over = true
	if ost_phase3.playing:
		ost_phase3.stop()
	sfx_power_down.play()
	ai_node.shutdown()

	question_label.text = "S U C C E S S"
	_ai_speak("No... this cannot be happening...")
	hint_label.text = ""
	feedback_label.text = "The AI has been deactivated."
	feedback_label.modulate = Color.GREEN

	await get_tree().create_timer(3.0).timeout
	hint_label.text = "Press R to restart  |  ESC for menu"
	hint_label.modulate = Color(0.6, 0.6, 0.7, 1.0)
