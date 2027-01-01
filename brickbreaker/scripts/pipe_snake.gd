extends "res://scripts/boss_base.gd"
## The Pipe Snake, the boss of the Cooling Plant: a chain of coolant pipes that crosses the room to the right,
## goes into the wall and comes back on the row below. Each phase tests one stage of its world:
## Until the launch only its head looks out of the pipe. Then it shoots into the room.
##   1. Frost covers it, as in stage 5. It shakes icicles off the ceiling.
##   2. Steel plates protect its belly, as in stage 6. Its breath leaves a cold cloud that ices the jets, so the robot slides.
##      After two breaths it shakes icicles loose.
##   3. It wears everything at once: plates below, thick ice under them and frost on top. A freezer in its body
##      brings the ice back, as in stage 7. Breath and icicles take turns. It no longer stops for the warning: it swims on to the place it marked.
## Its eye turns to the robot before each attack.
## Every hit takes from the same health. As that goes down it loses pieces from its tail, so it gets shorter and faster.

const Settings = preload("res://scripts/settings.gd")
signal frost_cracked(points: int, at: Vector2)
signal frost_melted(points: int, at: Vector2, delay: float)
signal frost_held(at: Vector2)
signal plate_held(at: Vector2)
signal plate_cracked(at: Vector2)
signal refrozen(at: Vector2)
signal said(text: String, at: Vector2)

const Piece = preload("res://scripts/snake_piece.gd")
const IcicleScene = preload("res://scenes/Icicle.tscn")
const Breath = preload("res://scripts/snake_breath.gd")
const HeadSheet = preload("res://assets/sprites/snake_head.png")
const BodySheet = preload("res://assets/sprites/snake_body.png")
const IceBodySheet = preload("res://assets/sprites/snake_ice_body.png") # Plated, freezer and tail: whole and cracked
const IceHeadSheet = preload("res://assets/sprites/snake_ice_head.png")
const EyeSheet = preload("res://assets/sprites/snake_eye.png") # The eye without its needle: calm and angry
const MouthTexture = preload("res://assets/sprites/pipe_mouth.png")

const LEFT := 128.0 # Inner sides of the walls, as in level.gd
const RIGHT := 512.0
const ROWS := [66.0, 128.0] # Middle of the row it crosses to the right, and of the one it comes back on
const HEAD_SIZE := Vector2(78, 60)
const BODY_SIZE := Vector2(38, 36)
const ICE_DROP := Vector2(0, 8) # Its icicles hang this far below a piece
const BODY_STEP := 34.0 # From one piece to the next. The rubber between them is under the next one.
const HIDDEN_FRONT := 13.0 # Its nose is just behind the mouth of the pipe
const PLATE_PHASE := 1
const ATTACKS := ["I", "BBI", "BI"] # The order in each phase: B is breath and I icicles
const PLATE_POWER := 2 # The brick_power that cracks a plate
const FREEZER_PHASE := 2
const FREEZER_PLACE := 2 # Pieces behind the head
const PHASE_TEXTS := ["", "STEEL BELLY! HIT IT FROM ABOVE", "ICE AND STEEL! HIT IT FROM ABOVE"]
const HINT := "Swing at the ball to crack its frost. Icicles can be smashed too!"
const EYE_PLACE := Vector2(21, 18) # Of the eye in the head's drawing
const PUPIL_GAZE := 3.0 # Pixels the pupil moves towards the robot
const DARK := Color("0c0810")
const BREATH_AIMED := 30.0 # Close enough for a breath over the robot, in pixels
const PARTICLE_COLORS := ["3f8fd8", "dcfaff", "a8b2c6"]

@export var most_pieces := 9 # Behind the head, with the tail
@export var fewest_pieces := 4
@export var speed := 42.0 # At full length
@export var last_speed := 84.0 # At its shortest
@export var phase_speeds: Array[float] = [1.0, 1.7, 2.6] # Multiply its speed in each phase
@export var peek := 68.0 # How far its head looks out before the launch
@export var peek_speed := 36.0
@export var entrance := 250.0 # How far it shoots into the room at the launch
@export var entrance_speed := 380.0
@export var icicle_rests: Array[float] = [4.0, 2.6, 2.0] # Seconds from the icicles to the next attack, in each phase. They need about 2 to land.
@export var breath_rests: Array[float] = [0.0, 1.8, 0.8] # Seconds from the end of a breath to the next attack
@export var ice_times: Array[float] = [0.0, 3.0, 2.5] # How long the cold cloud stays after a breath
@export var breath_aim_time := 1.0 # Most seconds a breath waits for its mouth to get over the robot
@export var shake_time := 0.4 # How long its head shakes when icicles come loose
@export var icicle_gap := 104.0 # Between two icicles. The robot is safe in between.
@export var full_hits := 2 # Hits at full strength after each swing. Later bounces lose what the weapon adds against a boss.
@export var plate_hits := 2 # Hits from below until a plate falls off, only with a weapon as heavy as the Crusher maul
@export var ice_layers := 2 # Hits from below until the ice there is gone, in the last phase
@export var freezer_health := 2 # Hits from the ball
@export var freeze_interval := 3.0
@export var freeze_warning := 1.0

var pieces: Array[StaticBody2D] = [] # The head first
var breath: Node2D

var _front := 0.0 # How far the nose has come along both rows
var _attack_in := 0.0
var _freeze_in := 0.0
var _freezer_hits := 0
var _mouth_open := false
var _turn := 0 # Attacks since the phase started
var _breath_at := 0.0 # Where its nose is when it breathes, counted like `_front`
var _shake_left := 0.0
var _weak_hit := false
var _weak_explained := false
var _view: Control # Cuts the drawing off at the walls

func _ready() -> void:
	_attack_in = icicle_rests[0] * 0.6
	_view = Control.new()
	_view.position = Vector2(LEFT, 24)
	_view.size = Vector2(RIGHT - LEFT, 300)
	_view.clip_contents = true
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_snake)
	add_child(_view)
	for i in most_pieces + 1:
		var piece := Piece.new()
		piece.boss = self
		piece.kind = "head" if i == 0 else ("tail" if i == most_pieces else "pipe")
		piece.frosted = true
		piece.drawing = i % 3
		add_child(piece)
		pieces.append(piece)
	_front = HIDDEN_FRONT
	_place_pieces()

func has_arrived() -> bool:
	return _front >= entrance

func get_phase_text() -> String:
	return PHASE_TEXTS[phase]

func get_hint() -> String:
	return HINT

func get_particle_colors() -> Array:
	return PARTICLE_COLORS

# --- Moving ---

func _physics_process(delta: float) -> void:
	_safe_time_left = maxf(0.0, _safe_time_left - delta)
	for piece in pieces:
		piece.flash = maxf(0.0, piece.flash - delta)
	_shake_left = maxf(0.0, _shake_left - delta)
	_view.queue_redraw()
	if not active:
		if _front < peek:
			_front = minf(peek, _front + peek_speed * delta)
			_place_pieces()
		return
	_calm_left = maxf(0.0, _calm_left - delta)
	if not has_arrived():
		_shoot_out(delta)
		return
	if _pause_left > 0.0:
		_pause_left -= delta
		return
	_run_freezer(delta)
	if is_instance_valid(breath): # It stands still while it breathes, but may still be on its way to that place
		_front = minf(_breath_at, _front + get_speed() * delta)
		_place_pieces()
		return
	_mouth_open = false
	_front += get_speed() * delta
	_place_pieces()
	_attack_in = _put_off(_attack_in) - delta
	if _attack_in > 0.0 or _calm_left > 0.0:
		return
	if ATTACKS[phase][_turn % ATTACKS[phase].length()] == "B":
		_try_to_breathe()
	else:
		_drop_icicles()

## Fast at first, and slower as it reaches its normal speed
func _shoot_out(delta: float) -> void:
	_front += clampf((entrance - _front) * 6.0, get_speed(), entrance_speed) * delta
	_place_pieces()
	if has_arrived():
		arrived.emit(get_head_place())

func get_speed() -> float:
	return lerpf(last_speed, speed, inverse_lerp(fewest_pieces, most_pieces, pieces.size() - 1)) * phase_speeds[phase]

## Each piece covers a part of the way, counted from the start of the upper row. At a wall it is on both rows.
func _place_pieces() -> void:
	var back := _front - HEAD_SIZE.x
	for i in pieces.size():
		pieces[i].place(_front - HEAD_SIZE.x if i == 0 else back - i * BODY_STEP + 2.0)

## Where a piece shows: for each row it is on, the left side on screen and whether it faces left.
## A piece that has not come out of the first pipe yet, with a start below 0, shows nowhere.
func get_places(start: float, width: float) -> Array[Dictionary]:
	var places: Array[Dictionary] = []
	var length := RIGHT - LEFT
	for step in range(maxi(0, floori(start / length)), floori((start + width - 1.0) / length) + 1):
		var row := posmod(step, 2)
		var x := start - step * length
		places.append({"row": row, "x": LEFT + x if row == 0 else RIGHT - x - width})
	return places

func get_head_place(front := _front) -> Vector2:
	var place: Dictionary = get_places(front - HEAD_SIZE.x, HEAD_SIZE.x)[0]
	return Vector2(place["x"] + HEAD_SIZE.x / 2.0, ROWS[place["row"]])

# --- Getting hurt ---

## The ball touched one of its pieces. Returns whether that did anything.
func strike(piece: Node2D, ball: Node2D, normal: Vector2, damage: int) -> bool:
	var at: Vector2 = ball.global_position
	var special: bool = ball.piercing or not ball.item.is_empty() # Goes through frost, ice and plates
	var from_below := normal.y > 0.7
	if from_below and phase == FREEZER_PHASE: # The frost on top is not in the way here
		if piece.ice > 0:
			if not (ball.melts_frost or special or ball.swung):
				Sfx.play("frost_block")
				frost_held.emit(at)
				return false
			if not (ball.melts_frost or special):
				if ball.smashes_ice:
					_take_ice(piece, false)
				else:
					_crack_ice(piece)
				return true
			_melt_or_break(piece, ball)
	elif piece.frosted:
		if ball.item.get("id", "") == "thermal" or ball.melts_frost:
			_melt_or_break(piece, ball)
		elif not ball.swung:
			Sfx.play("frost_block")
			frost_held.emit(at)
			return false
		else:
			_take_frost(piece, false)
			if not (special or ball.smashes_ice):
				return true # Frost takes the whole hit
	if piece.plated and from_below and not special:
		if ball.brick_power < PLATE_POWER:
			Sfx.play("clank")
			plate_held.emit(at)
			return false
		_hit_plate(piece)
		if piece.plated:
			return true # The hit that takes the plate off also hurts
	if piece.kind == "freezer" and _pause_left <= 0.0 and _safe_time_left <= 0.0:
		_freezer_hits += 1
	var before := phase
	piece.flash = 0.12
	# A ball caught between the ceiling and the snake would otherwise eat its health with a single swing
	_weak_hit = not special and ball.boss_damage > 1 and ball.boss_hits >= full_hits
	if _weak_hit:
		damage = maxi(1, damage / ball.boss_damage)
	var hurt := hit(damage)
	if hurt:
		ball.boss_hits += 1
		if _weak_hit and not _weak_explained:
			_weak_explained = true
			said.emit("WEAK BOUNCE! SWING AGAIN", Vector2(320, 190))
	_weak_hit = false
	if hurt and phase == before and health > 0:
		if _freezer_hits >= freezer_health and piece.kind == "freezer":
			_break_freezer(piece)
		_lose_pieces()
	return hurt

## The plate cracks, and then it falls off for the rest of the fight and leaves the piece bare below.
func _hit_plate(piece: Node2D) -> void:
	piece.plate_damage += 1
	piece.plated = piece.plate_damage < plate_hits
	piece.flash = 0.12
	Sfx.play("crack" if piece.plated else "explosion")
	plate_cracked.emit(piece.get_middle() + Vector2(0, 14))

## What heat or a special ball does to the frost and the ice of a piece. An upgraded
## Thermal ball melts the whole snake bare.
func _melt_or_break(piece: Node2D, ball: Node2D) -> void:
	var melts: bool = ball.melts_frost or ball.item.get("id", "") == "thermal"
	for each in pieces if ball.item.get("melts_boss", false) else [piece]:
		_take_frost(each, melts)
		_take_ice(each, melts)

## One layer of the ice below breaks. The drawing shows the cracks.
func _crack_ice(piece: Node2D) -> void:
	piece.ice -= 1
	piece.flash = 0.12
	Sfx.play("frost_crack")
	frost_cracked.emit(0, piece.get_middle() + Vector2(0, 18))

func _take_ice(piece: Node2D, melted: bool) -> void:
	if piece.ice == 0:
		return
	if melted:
		piece.ice = 0
		piece.flash = 0.12
		frost_melted.emit(0, piece.get_middle() + Vector2(0, 18), 0.0)
	else:
		piece.ice = 1
		_crack_ice(piece)

func _take_frost(piece: Node2D, melted: bool) -> void:
	if not piece.frosted:
		return
	piece.frosted = false
	piece.flash = 0.12
	if melted:
		frost_melted.emit(0, piece.get_middle(), 0.0)
	else:
		Sfx.play("frost_crack")
		frost_cracked.emit(0, piece.get_middle())

func _show_hit() -> void:
	Sfx.play("block" if _weak_hit else "boss_hit")

## How long it is depends on its health, so every few hits blow a piece off its tail.
func _lose_pieces() -> void:
	var wanted := fewest_pieces + ceili((most_pieces - fewest_pieces) * float(health) / max_health)
	while pieces.size() - 1 > wanted:
		var last: Node2D = pieces[-2] if pieces[-2].kind != "freezer" else pieces[-3] # The tail itself stays
		_blow_up(last)

func _blow_up(piece: Node2D) -> void:
	blasted.emit(piece.get_middle(), 26.0)
	_throw_particles(piece.get_middle(), Vector2(14, 12), 12)
	pieces.erase(piece)
	piece.queue_free()
	_place_pieces()

func _on_phase_started() -> void:
	_lose_pieces()
	_attack_in = 1.2
	_turn = 0
	for piece in pieces:
		if phase == PLATE_PHASE:
			_take_frost(piece, false)
			_put_plate_on(piece)
	if phase == FREEZER_PHASE:
		pieces[FREEZER_PLACE].kind = "freezer"
		_freeze_in = freeze_interval
		for piece in pieces:
			_put_plate_on(piece)
			_cover_in_ice(piece)

func _put_plate_on(piece: Node2D) -> void:
	piece.plated = piece.kind == "pipe" and piece.plate_damage < plate_hits

# --- Its freezer ---

func get_freezer() -> Node2D:
	for piece in pieces:
		if piece.kind == "freezer":
			return piece
	return null

func _cover_in_ice(piece: Node2D) -> void:
	if piece.frosted and piece.ice == ice_layers:
		return
	piece.frosted = true
	piece.ice = ice_layers
	piece.flash = 0.12
	refrozen.emit(piece.get_middle())

func _run_freezer(delta: float) -> void:
	var freezer := get_freezer()
	if not freezer:
		return
	_freeze_in -= delta
	freezer.glowing = _freeze_in <= freeze_warning
	if _freeze_in <= 0.0:
		_freeze_in = freeze_interval
		freezer.glowing = false
		for piece in pieces:
			if piece != freezer: # So it stays open once the ball has got through to it
				_cover_in_ice(piece)

func _break_freezer(freezer: Node2D) -> void:
	said.emit("NO MORE ICE!", freezer.get_middle() + Vector2(0, 40))
	_blow_up(freezer)

# --- Attacks ---

## Three icicles come loose. One is over the robot, and the others leave it room on both sides.
func _drop_icicles() -> void:
	_turn += 1
	_attack_in = icicle_rests[phase]
	_shake_left = shake_time
	Sfx.play("frost_block", 0.0)
	var x := clampf(_get_robot().global_position.x, LEFT + 24.0, RIGHT - 24.0)
	for side in [0, -1, 1]:
		var place: float = x + side * icicle_gap
		if place > LEFT + 10.0 and place < RIGHT - 10.0:
			var icicle := IcicleScene.instantiate()
			icicle.boss = self
			icicle.position = Vector2(place, 38)
			icicle.robot_y = _get_robot().global_position.y
			get_parent().add_child(icicle)

## Only from a place where the robot can step aside, and over the robot if its mouth gets there soon.
## In the last phase it marks a place further on its way, and is there when the warning ends.
func _try_to_breathe() -> void:
	breath = Breath.new()
	_breath_at = _front + (get_speed() * breath.warning_time if phase == FREEZER_PHASE else 0.0)
	var head := get_head_place(_breath_at)
	var mouth := head.x + (22.0 if head.y == ROWS[0] else -22.0)
	var aims := _attack_in > -breath_aim_time and absf(mouth - _get_robot().global_position.x) > BREATH_AIMED
	if head.x < LEFT + 60.0 or head.x > RIGHT - 60.0 or aims:
		breath.free()
		breath = null
		return
	_turn += 1
	_attack_in = breath_rests[phase]
	_mouth_open = true
	breath.boss = self
	breath.ice_time = ice_times[phase]
	breath.position = Vector2(mouth, head.y + 34.0)
	breath.robot_y = _get_robot().global_position.y
	get_parent().add_child(breath)

## The Freeze core can hold it back on its way there.
func is_at_breath_place() -> bool:
	return _front >= _breath_at

## Losing the ball or starting a phase takes the breath and its cold cloud away too.
func clear_junk() -> void:
	super()
	for part in get_tree().get_nodes_in_group("breath"):
		part.queue_free()
	breath = null

# --- Drawing ---

func _draw_snake() -> void:
	for i in range(pieces.size() - 1, -1, -1):
		var piece := pieces[i]
		var is_head := i == 0
		var size := HEAD_SIZE if is_head else BODY_SIZE
		var frame := _get_head_frame() if is_head else _get_body_frame(piece)
		for place in get_places(piece.start, size.x):
			var at := Vector2(place["x"], ROWS[place["row"]] - (28.0 if is_head else 18.0)).round() - _view.position
			if is_head and _shake_left > 0.0:
				at.x += 1.0 if fmod(_shake_left, 0.1) < 0.05 else -1.0
			var flipped: bool = place["row"] == 1
			_view.draw_set_transform(at + Vector2(size.x if flipped else 0.0, 0), 0.0, Vector2(-1 if flipped else 1, 1))
			_view.draw_texture_rect_region(HeadSheet if is_head else BodySheet, Rect2(Vector2.ZERO, size),
					Rect2(Vector2(frame * size.x, 0), size), Settings.flash(Color(2.5, 2.5, 2.5)) if piece.flash > 0.0 else Color.WHITE)
			if is_head and _is_looking():
				_draw_eye(place, flipped)
			if piece.ice > 0:
				var ice_frame := int(piece.ice < ice_layers) + (0 if is_head else 2 * ["pipe", "freezer", "tail"].find(piece.kind))
				_view.draw_texture_rect_region(IceHeadSheet if is_head else IceBodySheet, Rect2(Vector2.ZERO, size + ICE_DROP),
						Rect2(Vector2(ice_frame * size.x, 0), size + ICE_DROP), Settings.flash(Color(2.5, 2.5, 2.5)) if piece.flash > 0.0 else Color.WHITE)
	_view.draw_set_transform(Vector2.ZERO)
	for y in ROWS:
		for x in [LEFT, RIGHT - MouthTexture.get_width()]:
			_view.draw_texture(MouthTexture, Vector2(x, y - 27.0) - _view.position)

## From just before an attack until its breath is over
func _is_looking() -> bool:
	return active and has_arrived() and _pause_left <= 0.0 and (_attack_in < look_time or _shake_left > 0.0 or is_instance_valid(breath))

## The needle of its gauge becomes a pupil that turns to the robot, or to the place it breathes on.
func _draw_eye(place: Dictionary, flipped: bool) -> void:
	var angry := phase == FREEZER_PHASE or _mouth_open
	_view.draw_texture_rect_region(EyeSheet, Rect2(EYE_PLACE, Vector2(17, 17)), Rect2(17.0 * int(angry), 0, 17, 17))
	var target: Vector2 = Vector2(breath.position.x, breath.robot_y) if is_instance_valid(breath) else _get_robot().global_position
	var way := Vector2(place["x"] + HEAD_SIZE.x / 2.0, ROWS[place["row"]]).direction_to(target)
	if flipped:
		way.x = -way.x
	var at := (EYE_PLACE + Vector2(8, 8) + way * PUPIL_GAZE).round()
	_view.draw_rect(Rect2(at - Vector2(2, 1), Vector2(5, 3)), DARK)
	_view.draw_rect(Rect2(at - Vector2(1, 2), Vector2(3, 5)), DARK)

func _get_head_frame() -> int:
	return int(_mouth_open) + 2 * int(phase == FREEZER_PHASE or _mouth_open) + 4 * int(pieces[0].frosted)

func _get_body_frame(piece: Node2D) -> int:
	match piece.kind:
		"tail": return 13 if piece.frosted else 12
		"freezer": return 11 if piece.frosted else (10 if piece.glowing else 9)
	if piece.plated:
		return piece.drawing + (14 if piece.frosted else 6) + (6 if piece.plate_damage > 0 and piece.frosted else (11 if piece.plate_damage > 0 else 0))
	return piece.drawing + (3 if piece.frosted else 0)

# --- The end ---

## It bursts from the tail to the head, one piece after the other.
func explode() -> void:
	clear_junk()
	Sfx.play("boss_die", 0.0)
	while pieces.size() > 1:
		_blow_up(pieces[-1])
		await get_tree().create_timer(0.16, false, true).timeout
	pieces[0].flash = 1.0
	await get_tree().create_timer(death_freeze, false, true).timeout
	var at := get_head_place()
	_view.hide()
	blasted.emit(at, 80.0)
	_throw_particles(at, Vector2(40, 24), 80)
	await get_tree().create_timer(0.8, false, true).timeout
