extends RefCounted
## The hype meter: a streak of good hits with the bat raises a multiplier, and the ball catches fire (rules H1 to H15).
## It only counts. The stage tells it what happened, and shows the result.

signal changed(level: int, before: int) # The points or the level changed

enum Level { NONE, WARM, HOT, FIRE }

const STEPS := [0, 3, 7, 12] # Points where each level starts
const MULTIPLIERS := [1.0, 1.25, 1.5, 2.0] # For the special bar and the score, one for each level
const NORMAL_HIT := 1
const TIMED_HIT := 2 # A parry or a power hit
const TIMED_STREAK := 3 # The same, straight after another one
const PITCH_STEP := 0.5 # Semitones the hit sound rises with each point

var points := 0
var level := Level.NONE
var _last_was_timed := false

func get_multiplier() -> float:
	return MULTIPLIERS[level]

## For the sound of the next hit
func get_pitch() -> float:
	return pow(2.0, points * PITCH_STEP / 12.0)

## The bat hit the main ball.
func add_hit(timed: bool) -> void:
	var gained := NORMAL_HIT
	if timed:
		gained = TIMED_STREAK if _last_was_timed else TIMED_HIT
	_last_was_timed = timed
	_set_points(points + gained)

## A mistake costs one level, and the points start again at the beginning of the lower one.
func cool() -> void:
	_last_was_timed = false
	_set_points(STEPS[maxi(level - 1, 0)])

func clear() -> void:
	_last_was_timed = false
	_set_points(0)

func _set_points(value: int) -> void:
	var before := level
	points = mini(value, STEPS[-1])
	level = Level.NONE
	for step in range(1, STEPS.size()):
		if points >= STEPS[step]:
			level = step as Level
	changed.emit(level, before)
