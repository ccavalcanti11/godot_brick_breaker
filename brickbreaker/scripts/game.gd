extends Node2D
## Runs one stage: launching, scoring, lives, the special bar and special attacks.

## After a win: WAITING while the boss explodes or the loot flies, CHEST while the ball can open it
enum State { READY, PLAYING, ENDED, WAITING, CHEST }

const Inventory = preload("res://scripts/inventory.gd")
const Skills = preload("res://scripts/skills.gd")
const Items = preload("res://scripts/items.gd")
const LevelMaker = preload("res://scripts/level_maker.gd")
const Settings = preload("res://scripts/settings.gd")
const PhoneScreen = preload("res://scripts/phone_screen.gd")
const MaterialBar = preload("res://scripts/material_bar.gd")
const BallScene = preload("res://scenes/Ball.tscn")
const ChestScene = preload("res://scenes/Chest.tscn")
const Chest = preload("res://scripts/chest.gd")
const LootPlate = preload("res://scripts/loot_plate.gd")
const Blast = preload("res://scripts/blast.gd")
const Hype = preload("res://scripts/hype.gd")
const HypeFlame = preload("res://scripts/hype_flame.gd")
const HypeImpact = preload("res://scripts/hype_impact.gd")
const HeatWave = preload("res://scripts/heat_wave.gd")
const LandingMarker = preload("res://scripts/landing_marker.gd")
const PauseMenuScene = preload("res://scenes/PauseMenu.tscn")
const StageResultScene = preload("res://scenes/StageResult.tscn")

## How the pieces of each material fly: scrap drops, shards shoot out, ice splinters burst and drop, copper pipes tumble, cobalt lumps fall fast, gears spin and coins jump up
const DEBRIS := {
	"scrap": {"texture": preload("res://assets/sprites/debris_scrap.png"), "speed": 90.0, "spread": 150.0, "gravity": 480.0, "spin": 200.0, "time": 0.5},
	"crystal": {"texture": preload("res://assets/sprites/debris_crystal.png"), "speed": 150.0, "spread": 180.0, "gravity": 200.0, "spin": 0.0, "time": 0.35},
	"brass": {"texture": preload("res://assets/sprites/debris_brass.png"), "speed": 110.0, "spread": 120.0, "gravity": 380.0, "spin": 720.0, "time": 0.6},
	"ice": {"texture": preload("res://assets/sprites/debris_ice.png"), "speed": 140.0, "spread": 180.0, "gravity": 420.0, "spin": 0.0, "time": 0.4},
	"copper": {"texture": preload("res://assets/sprites/debris_copper.png"), "speed": 110.0, "spread": 140.0, "gravity": 520.0, "spin": 420.0, "time": 0.5},
	"cobalt": {"texture": preload("res://assets/sprites/debris_cobalt.png"), "speed": 100.0, "spread": 100.0, "gravity": 620.0, "spin": 90.0, "time": 0.5},
	"gold": {"texture": preload("res://assets/sprites/debris_gold.png"), "speed": 140.0, "spread": 35.0, "gravity": 420.0, "spin": 0.0, "time": 0.55},
}

## Frost flies off in pieces when a hit breaks it. When heat melts it, it drips down and steams.
const FROST_BITS := {
	"shards": {"texture": preload("res://assets/sprites/frost_shards.png"), "amount": 10, "speed": 170.0, "spread": 180.0, "gravity": 420.0, "spin": 240.0, "time": 0.55},
	"drops": {"texture": preload("res://assets/sprites/frost_drops.png"), "amount": 6, "speed": 30.0, "spread": 60.0, "gravity": 420.0, "spin": 0.0, "time": 0.55},
	"steam": {"texture": preload("res://assets/sprites/steam.png"), "amount": 5, "speed": 45.0, "spread": 25.0, "gravity": -50.0, "spin": 0.0, "time": 0.6, "shrinks": true},
}
const SMOKE := {"texture": preload("res://assets/sprites/smoke.png"), "amount": 7, "speed": 45.0, "spread": 60.0, "gravity": -60.0, "spin": 0.0, "time": 0.6, "shrinks": true}
const HYPE_DEBRIS := 0.25 # Each level throws the pieces of a brick this much faster, and as many more of them
const BURST_REACH := 34.0 # On fire, a hit hurts the bricks whose middle is this near. That leaves out the diagonal ones.
const BURST_DAMAGE := 1
const HYPE_TEXTS := ["", "HYPE x1.25", "HYPE x1.5", "ON FIRE! x2"] # With the multipliers of hype.gd
const HYPE_TEXT_GAP := 42.0 # From the middle of the robot to the text
const HYPE_COLORS := [Color.WHITE, Color("ff7828"), Color("ff7828"), Color("ffcc5c")]
const FROST_COLOR := Color("dcfaff")
const ROOM_SIDES := Color("14233c") # The edge of cooling_plant.png
const WALLS_AND_BRICKS := 3 # Physics layers 1 and 2

# Special bar, from 0 to 1
@export var block_charge := 0.05
@export var swing_charge := 0.10
@export var parry_charge := 0.20

# Rage attack
@export var rage_duration := 3.0

# Pierce attack
@export var pierce_duration := 2.5

# Freeze special
@export var freeze_duration := 3.0
@export var freeze_ball_speed := 0.55 # Share of its speed the ball keeps

# Impact feel
@export var shake_decay := 15.0

# Heat waves
@export var bat_wave_reach := 30.0 # The Heated bat's wave is only for show. The Thermal ball's reaches as far as it melts.
@export var bat_wave_time := 0.25
@export var thermal_wave_time := 0.35

# Treasure chest
@export var banner_time := 1.8 # Seconds the "stage clear" message shows before the chest drops in
@export var chest_position := Vector2(320, 110)
@export var loot_pieces := 12 # Most icons that fly out for each material
@export var loot_gap := 0.04 # Seconds between two icons
@export var plate_time := 1.3 # Seconds the names of the items show
@export var prize_time := 1.3 # Seconds a boss part shows in large, after everything else
@export var ball_back_time := 0.35 # Seconds the ball takes from the chest to the robot
const LAUNCH_CALM := 2.0 # Seconds without a new attack of a small machine, as for a boss (rule X35)
const HURT_CALM := 1.0
const TIP_TIME := 2.2
const PLATE_Y := 200.0
const PLATE_GAP := 180.0 # Between the middles of two plates
const PRIZE_PLACE := Vector2(0, 54) # From the chest
const PRIZE_SIZE := 3.0
const CHEST_BITS := {"amount": 14, "speed": 150.0, "spread": 180.0, "gravity": 420.0, "spin": 360.0, "time": 0.6}
const CHEST_DUST := {"amount": 9, "speed": 45.0, "spread": 90.0, "gravity": 380.0, "spin": 0.0, "time": 0.55}

var state := State.READY
var main_ball: CharacterBody2D
var level: Node2D
var _blueprint := -1 # The one this layout was made from, or -1 for the first layout of a stage
var _layout_saved := false
var stage_time := 0.0
var swings := 0
var _tip_ends_at := 0.0 # In the time of the stage
var parries := 0
var blocks := 0
var special_active := false
var unlocked: Array[String] = [] # What the workshop can make since this stage
var found := {} # Materials picked up in this stage
var chest: StaticBody2D # Appears when the stage is won
var chest_loot := {}
var chest_items: Array[Dictionary] = []
var chest_full: Array[Dictionary] = [] # Items in the chest that the player has no room for
var hype := Hype.new() # The streak of good hits
var loaded := {} # The special ball the next swing will make, or empty

var _charge := 0.0
var _flame: Node2D # Behind the ball while there is hype
var _nets_left: int = RobotParts.get_stat("safety_nets")
var _net: ColorRect # The glowing line below the robot while a net is left
var _level_at_start := Skills.level()
var _xp_gained := 0
var _last_hearts := 0
var _ball_touches := false # The ball is hurting the body right now
var _boss_share := 1.0 # Boss health already paid for with experience
var _life_lost := false
var _frost_explained := false # The hint shows once in a stage
var _plate_explained := false
var _boss_frozen := false # During the Freeze special
var _loot_in_air := {}
var _loot_left := 0 # Pieces of loot still on their way
var _prizes := [] # Boss parts that come after the other loot
var _loot_out := false # The loot flies, and a press skips it
var _shake := 0.0
var _last_points := 0 # Of the last broken brick
var _points_popup: Label
var _blast_points := 0 # Everything the current blast and its chain broke
var _blast_popup: Label
var _pierce_timer: Tween
var _landing_marker: Node2D # Only with a radar
var _loaded_icon: Sprite2D # Floats next to the robot while a special ball is loaded
var _swap_popup: Label
var _hype_popup: Label
var _sight: Line2D # Where a sniper shot will go

@onready var player = $Player
@onready var ball_container = $BallContainer
@onready var level_container = $LevelContainer
@onready var ui = $UI
@onready var camera = $Camera2D
@onready var special_bar = $Player/SpecialBar

## Before the robot reads its stats
func _enter_tree() -> void:
	RobotParts.hold_first_weapon()

func _ready() -> void:
	add_to_group("stage") # Losing the controller pauses it
	add_to_group("screen")
	fit_screen()
	_create_item_marks()
	GameManager.lives_updated.connect(ui.update_lives)
	GameManager.score_updated.connect(ui.update_score)
	ui.update_lives(GameManager.current_lives)
	ui.update_score(GameManager.current_score)
	player.weapon_hit.connect(_on_weapon_hit)
	player.junk_hit.connect(_on_junk_hit)
	player.launch_released.connect(_launch)
	player.weapon_broke.connect(_on_weapon_broke)
	player.weapon_swapped.connect(_on_weapon_swapped)
	_last_hearts = player.hearts
	player.hearts_changed.connect(_on_hearts_changed)
	player.broke_down.connect(_lose_life)
	player.coat_cracked.connect(_on_coat_cracked)
	ui.update_hearts(player.hearts, player.max_hearts)
	ui.update_materials()
	ui.update_weapon()
	ui.update_items()
	ui.update_level(GameManager.current_level)
	if RobotParts.get_stat("radar"):
		_landing_marker = LandingMarker.new()
		add_child(_landing_marker)
	_load_level(GameManager.current_level)
	_flame = HypeFlame.new()
	level.add_child(_flame) # Over the bricks, but under the ball
	hype.changed.connect(_on_hype_changed)
	level.add_child(_sight) # Over the bricks that the shot goes through
	_show_net()
	if level.boss:
		player.locked = true # The alarm always plays to its end. Only pausing still works.
		ui.warning.finished.connect(func(): player.locked = false)
		ui.warning.start(level.stage_name)
	_give_ball()

## The camera hole of a phone moves the middle of the screen a little.
func fit_screen() -> void:
	camera.position.x = PhoneScreen.BASE.x / 2.0 + PhoneScreen.screen_size.x / 2.0 - PhoneScreen.safe_area.get_center().x

## The colour beside the field goes on to the edges of a longer screen.
func _extend_sides() -> void:
	for side in ["LeftPanel", "RightPanel"]:
		var panel: ColorRect = level.get_node("LevelBoundaries/" + side)
		var far := PhoneScreen.BASE.x # More than any screen needs
		panel.offset_top = -far
		panel.offset_bottom = PhoneScreen.BASE.y + far
		if side == "LeftPanel":
			panel.offset_left -= far
		else:
			panel.offset_right += far
		if level.has_node("Room"):
			panel.color = ROOM_SIDES

func _exit_tree() -> void:
	Skills.save_progress()
	Inventory.save_progress() # Materials are kept however the stage ends

## From the second try on, a stage gets a new layout. It stays until the stage is won or lost.
func _vary_layout(stage: int) -> void:
	if level.blueprints.is_empty() or not LevelMaker.varied or not Inventory.has_played(stage):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	var made := LevelMaker.make(level, Inventory.layouts.get(stage, []), rng, Inventory.roll_ores(stage, level, rng))
	if made:
		level.layout = made["layout"]
		_blueprint = made["blueprint"]

func _remember_layout() -> void:
	if not _layout_saved and level.blueprints:
		_layout_saved = true
		Inventory.remember_layout(GameManager.current_level, _blueprint, level.layout)
		if _blueprint >= 0:
			Inventory.use_ores(GameManager.current_level, level.rare, false)
		Inventory.save_progress()

func _load_level(level_number: int) -> void:
	level = load("res://scenes/levels/Level%s.tscn" % level_number).instantiate()
	_vary_layout(level_number)
	level_container.add_child(level)
	_extend_sides()
	level.brick_destroyed.connect(_on_brick_destroyed)
	level.frost_cracked.connect(_on_frost_cracked)
	level.frost_melted.connect(_on_frost_melted)
	level.frost_held.connect(_on_frost_held)
	level.plate_held.connect(_on_plate_held)
	level.plate_cracked.connect(_on_plate_cracked)
	level.refrozen.connect(_on_refrozen)
	level.cleared.connect(_on_stage_won)
	level.machine_arrived.connect(_on_machine_arrived)
	level.machine_broken.connect(_on_machine_broken)
	level.exploded.connect(_on_bomb_exploded)
	level.blast_over.connect(_on_blast_over)
	level.last_bricks_reached.connect(func(): _spawn_popup(Vector2(320, 190), "LAST BRICKS!", Color("ffe066"), 1.5))
	level.last_machines_left.connect(func(): _spawn_popup(Vector2(320, 150), "BREAK THE LAST ENEMIES!", Color("ffe066"), 1.5))
	level.get_node("LevelBoundaries/DeathZone").ball_lost.connect(_on_ball_lost)
	ui.show_stage(level.stage_name if level.boss else "Stage %d: %s" % [level_number, level.stage_name])
	ui.show_boss_health(0.0 if level.boss else -1.0)
	if level.boss:
		level.boss.arrived.connect(_on_boss_arrived)
		level.boss.health_changed.connect(_on_boss_hit)
		level.boss.phase_changed.connect(_on_boss_phase_changed)
		level.boss.blasted.connect(_on_boss_blasted)
		if level.boss.has_signal("slammed"): # The Crusher
			level.boss.slammed.connect(_on_boss_slammed)
			level.boss.open_hit.connect(func(): _spawn_popup(level.boss.global_position + Vector2(0, 110), "DOUBLE DAMAGE!", Color("ffe066"), 0.9))
		else: # The Pipe Snake
			level.boss.frost_cracked.connect(_on_frost_cracked)
			level.boss.frost_melted.connect(_on_frost_melted)
			level.boss.frost_held.connect(_on_frost_held)
			level.boss.plate_held.connect(_on_plate_held)
			level.boss.plate_cracked.connect(_on_plate_cracked)
			level.boss.refrozen.connect(_on_refrozen)
			level.boss.said.connect(func(text, at): _spawn_popup(at, text, FROST_COLOR, 1.4))
		ui.show_boss_phases(level.boss.PHASE_ENDS)

func _give_ball() -> void:
	main_ball = BallScene.instantiate()
	main_ball.max_speed = level.max_ball_speed
	main_ball.position = player.get_ball_rest_position()
	main_ball.blocked.connect(_on_ball_blocked)
	main_ball.struck.connect(_on_ball_struck)
	main_ball.special_struck.connect(_on_special_struck.bind(main_ball))
	ball_container.add_child(main_ball)
	_flame.ball = main_ball
	state = State.READY
	_life_lost = false
	player.can_swing = false
	player.can_launch = true
	player.refill_hearts()
	_show_loaded()
	if chest:
		ui.show_prompt("")
		ui.show_action("player_hit", "Hit")
		return
	var special := String(RobotParts.get_stat("special")).capitalize()
	var boss_hint: String = "\n" + level.boss.get_hint() if level.boss else ""
	var swap := "   Swap: {weapon_swap}" if RobotParts.get_usable_places().size() > 1 else ""
	ui.show_prompt("Hold {player_hit}, let go to hit the ball\nLet go on gold: power hit\nMove: {move}%s\n%s: {special_attack} when the bar is full" % [swap, special]
			+ ("   Dash: {dash}" if RobotParts.get_stat("dash") > 0 else "")
			+ (_items_hint() if Items.has_any() else "")
			+ boss_hint, "Hold {player_hit}, let go to hit the ball\nLet go on gold: power hit\nSlide your left thumb to move" + boss_hint)

func _physics_process(delta: float) -> void:
	if _landing_marker:
		_landing_marker.follow(main_ball if state == State.PLAYING else null, player)
	level.running = state == State.PLAYING
	level.frozen = _boss_frozen
	if level.boss:
		level.boss.active = state == State.PLAYING and not _boss_frozen
	if is_instance_valid(main_ball) and not main_ball.launched:
		main_ball.global_position = player.get_ball_rest_position()
	if player.locked:
		return
	if (state == State.READY or state == State.PLAYING) and not chest:
		if Input.is_action_just_pressed("use_ball"):
			_load_ball()
		if Input.is_action_just_pressed("use_repair"):
			_use_repair()
	if _loot_out and Input.is_action_just_pressed("player_hit"):
		_skip_loot()
	if state != State.ENDED:
		_read_weapon_keys()
	_update_sight()
	if state == State.PLAYING:
		stage_time += delta
		if Input.is_action_just_pressed("special_attack") and _charge >= 1.0:
			_start_special()

## The player let go of the button while the ball was waiting on the robot.
func _launch(powered: bool, boost: float) -> void:
	state = State.CHEST if chest else State.PLAYING
	player.can_launch = false
	player.can_swing = true
	_remember_layout()
	player.launch_ball(main_ball)
	ui.update_weapon()
	main_ball.launch(Vector2(player.velocity.x / player.max_speed * 0.5, -1.0), powered, boost)
	if chest:
		main_ball.aim_at(chest.position) # The first hit is enough for the reward
		ui.show_action("", "")
	level.keep_calm(LAUNCH_CALM)
	if powered:
		Sfx.play("power_hit")
		_show_power(main_ball.global_position)
	ui.show_prompt("")
	if level.boss:
		level.boss.keep_calm(level.boss.launch_calm)
		if not level.boss.has_arrived():
			_call_boss()

func _show_power(at: Vector2) -> void:
	_shake = maxf(_shake, 4.0)
	_spawn_debris(at, Color("ffcc5c"))
	_spawn_popup(at + Vector2(0, 30), "POWER HIT!", Color("ffcc5c"), 0.8)

func _process(delta: float) -> void:
	_shake = maxf(0.0, _shake - shake_decay * delta)
	camera.offset = Vector2.ZERO if not Settings.shake else Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)).round() # Whole pixels

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and state != State.ENDED:
		get_viewport().set_input_as_handled()
		pause()

func pause() -> void:
	if state == State.ENDED or get_tree().paused:
		return
	get_tree().paused = true
	add_child(PauseMenuScene.instantiate())

# --- Ball events ---

func _on_ball_blocked() -> void:
	if state != State.PLAYING:
		return
	blocks += 1
	_cool_hype()
	_add_charge(block_charge)
	_ball_touches = true # The touch has already cost its level, so the lost heart costs no other
	player.take_hit() # The body is not a paddle: only the bat is safe
	_ball_touches = false

func _on_weapon_hit(ball: Node2D, parried: bool, powered: bool) -> void:
	if ball != main_ball: # Rage balls give no charge, or Rage would refill itself
		return
	if chest:
		ball.aim_at(chest.position)
	else:
		if loaded.get("id", "") == "sniper":
			ball.turn_to(player.get_sniper_direction())
		else:
			ball.turn_to(level.aim_at_last_bricks(ball.global_position, ball.direction))
		if not loaded.is_empty():
			_fire_special(ball)
		swings += 1
		parries += int(parried)
		hype.add_hit(parried or powered)
		ball.burning = hype.level == Hype.Level.FIRE
		ball.blazing = ball.burning
		_add_charge(parry_charge if parried else swing_charge)
	if parried:
		_spawn_popup(ball.global_position + Vector2(0, 16), "PARRY!", Color("ffe066"))
	ui.update_weapon.call_deferred() # After the hit has worn the weapon
	_shake = 4.0 if parried else 2.0
	if powered:
		_show_power(ball.global_position)
	_hitstop(ball.get_hit_freeze(parried or powered))

func _on_junk_hit(at: Vector2, parried: bool) -> void:
	_shake = maxf(_shake, 4.0 if parried else 2.0)
	_spawn_debris(at, Color("a8b2c6"))
	if parried:
		_spawn_popup(at + Vector2(0, 16), "PARRY!", Color("ffe066"))

func _on_ball_lost(ball: Node2D) -> void:
	if ball == main_ball and state == State.PLAYING and _nets_left > 0:
		_use_net()
		return
	ball.queue_free()
	if ball != main_ball:
		return
	player.delay_launch()
	if state == State.CHEST:
		_give_ball.call_deferred() # Nothing is lost any more, so just try again
	else:
		_lose_life()

## The Safety net skill throws the ball back up instead of losing it.
func _use_net() -> void:
	_nets_left -= 1
	_cool_hype()
	_show_net()
	main_ball.turn_to(Vector2(main_ball.direction.x, -absf(main_ball.direction.y)))
	_shake = 4.0
	Sfx.play("parry")
	_spawn_popup(Vector2(main_ball.position.x, 330), "SAVED!", Color("ff7a7a"), 1.0)

func _show_net() -> void:
	if _nets_left > 0 and not _net:
		_net = ColorRect.new()
		_net.color = Color("ff7a7a")
		_net.position = Vector2(level.LEFT, 357)
		_net.size = Vector2(level.RIGHT - level.LEFT, 3)
		add_child(_net)
	if _net:
		_net.visible = _nets_left > 0

## Experience counts at once and is kept however the stage ends. An easy stage gives none to a strong robot.
func _gain_xp(amount: int) -> void:
	var level_before := Skills.level()
	_xp_gained += Skills.add_xp(amount, GameManager.current_level)
	ui.update_level(GameManager.current_level)
	if Skills.level() > level_before:
		_spawn_popup(player.global_position + Vector2(0, -80), "LEVEL %d!\n+1 SKILL POINT" % Skills.level(), Color("5fd38d"), 1.6)
		Sfx.play("special_ready", 0.0)

func _on_hearts_changed(hearts: int) -> void:
	if level.boss and hearts < _last_hearts:
		level.boss.keep_calm(level.boss.hurt_calm)
	if hearts < _last_hearts:
		level.keep_calm(HURT_CALM)
	if hearts < _last_hearts and hearts > 0 and not _ball_touches:
		_cool_hype() # A boss attack
	_last_hearts = hearts
	ui.update_hearts(hearts, player.max_hearts)
	if hearts < player.max_hearts:
		_shake = 5.0

func _on_weapon_broke(weapon_name: String) -> void:
	_spawn_popup(player.global_position + Vector2(0, -70), "%s broke!" % weapon_name, Color("ff7a7a"), 1.2)

func _read_weapon_keys() -> void:
	if Input.is_action_just_pressed("weapon_next"):
		player.swap_weapon(1)
	if Input.is_action_just_pressed("weapon_previous"):
		player.swap_weapon(-1)
	for place in RobotParts.CARRIED_WEAPONS:
		if Input.is_action_just_pressed("weapon_%d" % (place + 1)):
			player.pick_weapon(place)

func _on_weapon_swapped() -> void:
	Sfx.play("load")
	if is_instance_valid(_swap_popup): # Several quick swaps would write over each other
		_swap_popup.queue_free()
	_swap_popup = _spawn_popup(player.global_position + Vector2(0, -70), RobotParts.get_part("weapon")["name"], Color("dfe7f2"), 0.7)
	ui.update_weapon()

## The first launch wakes the boss up.
func _call_boss() -> void:
	ui.fill_boss_health()
	Sfx.play("rage", 0.0)
	_shake = maxf(_shake, 5.0)

func _on_boss_arrived(at: Vector2) -> void:
	_shake = maxf(_shake, 7.0)
	for x in [-44.0, 0.0, 44.0]:
		_spawn_debris(Vector2(at.x + x, 26), Color("6a7488")) # Dust from the ceiling

func _on_boss_hit(share: float) -> void:
	ui.show_boss_health(share)
	_gain_xp(roundi((_boss_share - share) * level.boss.max_health * Skills.BOSS_XP))
	_boss_share = share
	_shake = maxf(_shake, 3.0)

func _on_boss_phase_changed(_phase: int) -> void:
	_shake = 6.0
	_plate_explained = true
	_spawn_popup(Vector2(320, 200), level.boss.get_phase_text(), Color("ffcc5c"), 1.8)

func _on_boss_slammed(at: Vector2) -> void:
	_shake = maxf(_shake, 7.0)
	for x in [-44.0, 0.0, 44.0]:
		_spawn_debris(at + Vector2(x, 0), Color("6a7488"))

func _on_boss_blasted(at: Vector2, radius: float) -> void:
	Sfx.play("explosion")
	_show_blast(at, radius, 1) # In front of the boss
	if radius > 50.0:
		Sfx.play("slam", 0.0)
		_shake = 10.0

## The ball fell below the screen, or the robot ran out of hearts.
func _lose_life() -> void:
	if state != State.PLAYING or _life_lost:
		return
	_life_lost = true # Both can happen in the same frame
	player.delay_launch()
	player.show_hurt()
	_clear_balls()
	hype.clear()
	if level.boss:
		level.boss.clear_junk()
	else:
		level.stop_attacks()
	_cancel_special()
	GameManager.lose_life()
	Sfx.play("ball_lost")
	if GameManager.current_lives > 0:
		_give_ball.call_deferred()
	else:
		_end_stage(false)

func _on_brick_destroyed(points: int, at: Vector2, color: Color, drop: String, count: int) -> void:
	_gain_xp(points)
	points = _score(points)
	_shake = maxf(_shake, 1.0)
	if DEBRIS.has(drop):
		_spawn_pieces(at, DEBRIS[drop], 1.0 + hype.level * HYPE_DEBRIS)
	else:
		_spawn_debris(at, color)
	_last_points = points
	if level.blasting:
		_blast_points += points
	else:
		_points_popup = _spawn_popup(at, str(points), Color.WHITE)
	if drop != "":
		_pick_up(drop, at, count)

## Each small machine is explained the first time the player meets it.
func _on_machine_arrived(machine: Node2D) -> void:
	var text := "%s\n%s" % [machine.title, machine.tip]
	if not Inventory.met.has(machine.title):
		Inventory.met[machine.title] = true
		var wait := maxf(0.0, _tip_ends_at - stage_time) # Two new ones explain themselves in turn
		_tip_ends_at = stage_time + wait + TIP_TIME
		if wait > 0.0:
			await get_tree().create_timer(wait, false, true).timeout
		if state == State.PLAYING:
			_spawn_popup(Vector2(320, 226), text, Color("ffcc5c"), TIP_TIME)

## It explodes, which hurts nothing, and pays like a brick, with the ore it carried.
func _on_machine_broken(points: int, at: Vector2, drop: String, count: int, blast_radius: float) -> void:
	Sfx.play("explosion")
	_show_blast(at, blast_radius)
	_on_brick_destroyed(points, at, Color.WHITE, drop, count)
	if not level.blasting:
		_outline(_points_popup)
	_spawn_debris(at, Color("b03060"))

## Hype raises the score, but never the experience. Returns the points it became.
func _score(points: int) -> int:
	points = roundi(points * hype.get_multiplier())
	GameManager.add_score(points)
	return points

func _on_frost_cracked(points: int, at: Vector2) -> void:
	_spawn_pieces(at, FROST_BITS["shards"])
	_shake = maxf(_shake, 2.0)
	_score_frost(points, at)

## The Heated bat sends out a wave of its own for each brick. A Thermal ball has one wave for all of them.
func _on_frost_melted(points: int, at: Vector2, delay: float) -> void:
	if not level.blasting:
		_show_heat_wave(at, bat_wave_reach, bat_wave_time)
	_score_frost(points, at)
	if delay > 0.0:
		await get_tree().create_timer(delay, false, true).timeout
	Sfx.play("frost_melt")
	_spawn_pieces(at, FROST_BITS["drops"])
	_spawn_pieces(at, FROST_BITS["steam"])

func _show_heat_wave(at: Vector2, reach: float, seconds: float) -> void:
	var wave := HeatWave.new()
	level.add_child(wave) # Over the bricks, but under the ball
	wave.start(at, reach, seconds)

func _score_frost(points: int, at: Vector2) -> void:
	if points == 0:
		return # Frost from a freezer
	_gain_xp(points)
	points = _score(points)
	if level.blasting:
		_blast_points += points
	else:
		_spawn_popup(at, str(points), FROST_COLOR)

func _on_frost_held(at: Vector2) -> void:
	if not _frost_explained:
		_frost_explained = true
		_spawn_popup(at + Vector2(0, 40), "FROZEN! SWING AT THE BALL", FROST_COLOR, 1.6)

func _on_plate_held(at: Vector2) -> void:
	_spawn_debris(at + Vector2(0, 8), Color("dfe7f2"))
	if not _plate_explained:
		_plate_explained = true
		_spawn_popup(Vector2(320, 190), "STEEL PLATE! HIT IT FROM ABOVE", Color("dfe7f2"), 1.6)

func _on_plate_cracked(at: Vector2) -> void:
	_shake = maxf(_shake, 4.0)
	_spawn_debris(at, Color("a8b2c6"))

func _on_refrozen(at: Vector2) -> void:
	Sfx.play("frost_block")
	_spawn_pieces(at, FROST_BITS["steam"])

## The cobalt plating's coat of frost took a hit for the robot.
func _on_coat_cracked() -> void:
	_shake = maxf(_shake, 3.0)
	_spawn_pieces(player.global_position + Vector2(0, -30), FROST_BITS["shards"])

func _on_bomb_exploded(at: Vector2) -> void:
	if not level.blasting: # Otherwise it belongs to a chain that has already started
		_start_blast_score(true)
	_show_blast(at, 44.0)

func _show_blast(at: Vector2, radius: float, layer := 0) -> void:
	_shake = maxf(_shake, 5.0)
	var blast := Blast.new()
	blast.position = at
	blast.z_index = layer
	level.add_child(blast) # Over the bricks, but under the ball
	blast.start(radius)

## A blast shows one number for everything it breaks. It takes over the number of the brick that set it off.
func _start_blast_score(with_last_brick: bool) -> void:
	_blast_points = 0
	if with_last_brick:
		_blast_points = _last_points
		if is_instance_valid(_points_popup):
			_points_popup.queue_free()

func _on_blast_over(at: Vector2) -> void:
	if _blast_points == 0:
		return
	if is_instance_valid(_blast_popup): # The next bomb of a chain adds to the same number
		_blast_popup.queue_free()
	_blast_popup = _spawn_popup(at, str(_blast_points), Color.WHITE, 0.9)
	_outline(_blast_popup)

## A number has to be readable over the fire.
func _outline(popup: Control) -> void:
	popup.add_theme_constant_override("outline_size", 4)
	popup.add_theme_color_override("font_outline_color", Color("0c0810"))

func _clear_balls() -> void:
	for ball in ball_container.get_children():
		ball.queue_free()

# --- Hype ---

func _on_hype_changed(new_level: int, before: int) -> void:
	_flame.level = new_level
	special_bar.hype = new_level
	player.hit_pitch = hype.get_pitch()
	if new_level > before:
		Sfx.play("hype_fire" if new_level == Hype.Level.FIRE else "hype_up", 0.0)
		_show_hype_text(HYPE_TEXTS[new_level], HYPE_COLORS[new_level])

## Beside the robot, since the space above it belongs to the ball. On the left, or on the right near the left wall.
func _show_hype_text(text: String, color: Color) -> void:
	if is_instance_valid(_hype_popup): # Two quick levels would write over each other
		_hype_popup.queue_free()
	_hype_popup = _spawn_popup(player.global_position + Vector2(0, -14), text, color, 1.0)
	var away := HYPE_TEXT_GAP + _hype_popup.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _hype_popup.get_theme_font_size("font_size")).x / 2.0
	_hype_popup.position.x += away if player.global_position.x - away * 2.0 + HYPE_TEXT_GAP < level.LEFT else -away

## The hits show the hype too: sparks at first, then more of them, and on fire a small explosion (rules H16 and H17).
func _on_ball_struck(target: Node2D, at: Vector2, normal: Vector2) -> void:
	if state != State.PLAYING or hype.level == Hype.Level.NONE:
		return # That hit won the stage, or there is no hype
	var impact := HypeImpact.new()
	level.add_child(impact) # Over the bricks, but under the ball
	impact.start(hype.level, at, normal)
	if hype.level < Hype.Level.FIRE:
		return
	Sfx.play("hype_burst")
	if target != level.boss: # The ball itself hurts a boss a little more
		_start_blast_score(target.health <= 0)
		level.burst(target.global_position, BURST_REACH, BURST_DAMAGE)
## A mistake: the flame shrinks with a puff of smoke.
func _cool_hype() -> void:
	var before: int = hype.level
	hype.cool()
	if before > 0:
		Sfx.play("hype_down", 0.0)
		_spawn_pieces(main_ball.global_position, SMOKE)

# --- Special bar and special attacks ---

func _add_charge(amount: float) -> void:
	if special_active or _charge >= 1.0:
		return
	_charge = minf(_charge + amount * RobotParts.get_stat("charge_rate") * hype.get_multiplier(), 1.0)
	if _charge > 0.999: # Ten additions of 0.1 do not add up to exactly 1
		_charge = 1.0
		Sfx.play("special_ready", 0.0)
	special_bar.value = _charge

func _start_special() -> void:
	_charge = 0.0
	special_active = true
	if RobotParts.get_stat("special") == "pierce":
		await _pierce()
	elif RobotParts.get_stat("special") == "freeze":
		await _freeze()
	else:
		await _rage()
	special_active = false
	special_bar.value = _charge

## Losing the main ball also ends the special attack.
func _cancel_special() -> void:
	if _pierce_timer:
		_pierce_timer.kill()
	special_active = false
	_boss_frozen = false
	player.set_raging(false)
	special_bar.value = _charge

## The main ball smashes through bricks for a short time.
func _pierce() -> void:
	Sfx.play("rage", 0.0)
	_shake = 3.0
	var ball := main_ball
	ball.piercing = true
	_pierce_timer = create_tween()
	_pierce_timer.tween_property(special_bar, "value", 0.0, pierce_duration * RobotParts.get_stat("special_time"))
	await _pierce_timer.finished
	if is_instance_valid(ball):
		ball.piercing = false

## Cold slows the ball down, and a boss stands still and starts no attack.
func _freeze() -> void:
	Sfx.play("frost_melt")
	Sfx.play("rage", 0.0)
	_shake = 3.0
	_show_heat_wave(player.global_position + Vector2(0, -30), 160.0, 0.5)
	var ball := main_ball
	ball.chill = freeze_ball_speed
	_boss_frozen = true
	_pierce_timer = create_tween()
	_pierce_timer.tween_property(special_bar, "value", 0.0, freeze_duration * RobotParts.get_stat("special_time"))
	await _pierce_timer.finished
	_boss_frozen = false
	if is_instance_valid(ball):
		ball.chill = 1.0

## The robot grows and throws extra balls. Losing one costs no life.
func _rage() -> void:
	var duration: float = rage_duration * RobotParts.get_stat("special_time")
	player.set_raging(true, duration)
	Sfx.play("rage", 0.0)
	_shake = 4.0
	var rage_balls: int = RobotParts.get_stat("rage_balls")
	var ball_at_start := main_ball
	var throw_gap := duration / rage_balls
	for i in rage_balls:
		if state != State.PLAYING or main_ball != ball_at_start:
			return # The main ball was lost or the stage ended
		_throw_rage_ball()
		special_bar.value = 1.0 - float(i + 1) / rage_balls
		# The second argument makes the timer wait while the game is paused
		await get_tree().create_timer(throw_gap, false, true).timeout
	player.set_raging(false)

func _throw_rage_ball() -> void:
	var ball := BallScene.instantiate()
	ball.position = player.get_ball_rest_position()
	ball_container.add_child(ball)
	ball.make_rage_ball()
	ball.launch(Vector2.UP.rotated(deg_to_rad(randf_range(-40.0, 40.0))))

# --- Consumables ---

func _items_hint() -> String:
	var hints := []
	for slot in Items.SLOTS:
		var item := Items.get_selected(slot)
		if Items.amount(item["id"]) > 0:
			hints.append("%s: {use_%s}" % [item["name"], slot])
	return "\n" + "   ".join(hints)

func _create_item_marks() -> void:
	_loaded_icon = Sprite2D.new()
	_loaded_icon.position = Vector2(48, -46) # Outside the strength bar
	player.add_child(_loaded_icon)
	_sight = Line2D.new()
	_sight.width = 2.0
	_sight.default_color = Color(0.3, 0.94, 0.88, 0.55)

## Loads the bat. The item is only used when a swing hits the ball, so losing the ball
## before that wastes nothing. The same key takes it out again.
func _load_ball() -> void:
	if not Items.found.has("ball"):
		return
	var item := Items.get_selected("ball")
	if not loaded.is_empty():
		loaded = {}
		Sfx.play("block")
	elif Items.amount(item["id"]) > 0:
		loaded = item
		Sfx.play("load", 0.0)
	else:
		Sfx.play("clank")
		_spawn_popup(player.global_position + Vector2(0, -70), "NONE LEFT", Color("ff7a7a"))
	_show_loaded()

func _show_loaded() -> void:
	_loaded_icon.visible = not loaded.is_empty()
	if not loaded.is_empty():
		_loaded_icon.texture = Items.icon(loaded["frame"])
	ui.update_items(not loaded.is_empty())

func _fire_special(ball: Node2D) -> void:
	Items.use(loaded["id"])
	ball.make_special(loaded)
	_spawn_popup(ball.global_position + Vector2(0, -14), loaded["name"].to_upper() + "!", Color(loaded["color"]), 0.8)
	Sfx.play("sniper_shot" if ball.is_sniper() else "load", 0.0)
	loaded = {}
	_show_loaded()

func _on_special_struck(target: Node2D, ball: Node2D) -> void:
	if state != State.PLAYING:
		return # That hit won the stage
	var item: Dictionary = ball.item
	match item["id"]:
		"explosive":
			Sfx.play("explosion")
			_show_blast(ball.global_position if target == level.boss else target.global_position, item["blast_radius"])
			if target != level.boss:
				_start_blast_score(target.health <= 0)
				level.blast(target.global_position, item["blast_radius"], item["blast_damage"])
		"thermal":
			Sfx.play("special_ready", 0.0)
			_shake = maxf(_shake, 3.0)
			_show_heat_wave(ball.global_position if target == level.boss else target.global_position, item["melt_radius"], thermal_wave_time)
			if target != level.boss:
				_start_blast_score(false)
				level.melt(target.global_position, item["melt_radius"], thermal_wave_time)
		"saw":
			Sfx.play("saw")
			_shake = maxf(_shake, 2.0)
			if target == level.boss:
				_spawn_debris(ball.global_position, Color(item["color"]))
			else:
				for at in level.saw(target, item["saw_damage"]):
					_show_cut(target.global_position, at, Color(item["color"]))
		"sniper":
			_shake = maxf(_shake, 6.0)
			_spawn_debris(ball.global_position, Color(item["color"]))

## A bright line from the brick the saw hit through the one it cut
func _show_cut(from: Vector2, to: Vector2, color: Color) -> void:
	var cut := Line2D.new()
	cut.points = [from, to + (to - from) * 0.4]
	cut.width = 3.0
	cut.default_color = color
	level.add_child(cut) # Over the bricks
	var tween := cut.create_tween()
	tween.tween_property(cut, "modulate:a", 0.0, 0.25)
	tween.tween_callback(cut.queue_free)

func _use_repair() -> void:
	if not Items.found.has("repair"):
		return
	var item := Items.get_selected("repair")
	if Items.amount(item["id"]) == 0 or not player.repair(item["hearts"], item.get("safe_time", 0.0)):
		Sfx.play("clank") # None left, or nothing to repair
		return
	Items.use(item["id"])
	Sfx.play("repair", 0.0)
	_spawn_popup(player.global_position + Vector2(0, -70), "REPAIRED!", Color(item["color"]), 0.8)
	_spawn_debris(player.global_position + Vector2(0, -30), Color(item["color"]))
	_show_loaded()

## The aiming line of the sniper ball. It starts where the ball will fall into the bat's reach.
func _update_sight() -> void:
	_sight.visible = state == State.PLAYING and loaded.get("id", "") == "sniper" and is_instance_valid(main_ball)
	if not _sight.visible:
		return
	var from: Vector2 = player.global_position + Vector2(0, -62)
	var landing: Variant = main_ball.predict_landing(from.y)
	if landing != null and absf(landing.x - from.x) < 70.0:
		from.x = landing.x
	var ray := PhysicsRayQueryParameters2D.create(from, from + player.get_sniper_direction() * 800.0, WALLS_AND_BRICKS)
	var passed: Array[RID] = []
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	var passes: int = loaded["passes"]
	while hit and hit["collider"].has_method("hit") and hit["collider"].get("breakable"): # Not solid bricks, walls or the boss
		passes -= int(hit["collider"].get("pierce_power") != 0)
		if passes == 0:
			break # The line ends at the last brick it breaks
		passed.append(hit["rid"])
		ray.exclude = passed
		hit = get_world_2d().direct_space_state.intersect_ray(ray)
	_sight.points = [from, hit.get("position", ray.to)]

# --- Treasure chest ---

func _on_stage_won() -> void:
	if state != State.PLAYING:
		return
	# The loot counts right away, so leaving early never loses it
	chest_loot = Inventory.open_chest(GameManager.current_level)
	ui.hold_items()
	chest_full = Items.find_full(GameManager.current_level)
	chest_items = Items.open_chest(GameManager.current_level)
	Inventory.save_progress()
	loaded = {}
	hype.clear() # The chest is no stage
	_loot_in_air = chest_loot.duplicate()
	ui.update_materials(_loot_in_air)
	_cancel_special()
	player.free_swings = true
	player.won = true
	state = State.WAITING
	_clear_balls()
	level.stop_attacks()
	level.remove_bricks()
	var message := "STAGE CLEAR!"
	var kind: String = Chest.WORLD_KINDS[1 if GameManager.current_level >= Inventory.WORLD_2_STAGE else 0]
	if level.boss:
		message = "BOSS DEFEATED!"
		var boss: Node2D = level.boss
		level.boss = null
		kind = boss.chest_kind
		ui.show_boss_health(-1.0)
		await boss.explode()
		boss.queue_free()
	else:
		await get_tree().physics_frame # The old ball is still in the middle of its bounce
	# First the ball returns to the robot under a clear message, then the chest drops in
	_give_ball()
	state = State.WAITING
	player.can_launch = false
	ui.show_prompt("")
	ui.show_banner(message)
	Sfx.play("stage_clear", 0.0)
	await get_tree().create_timer(banner_time, false, true).timeout
	ui.show_banner("")
	_show_chest(kind)
	await chest.landed # A faster ball would fly past it
	state = State.READY
	player.can_launch = true
	ui.show_action("player_hit", "Hit")

func _show_chest(kind: String) -> void:
	chest = ChestScene.instantiate()
	chest.kind = kind
	chest.position = chest_position
	chest.landed.connect(_on_chest_landed)
	chest.struck.connect(_on_chest_struck)
	chest.opened.connect(_on_chest_opened)
	add_child(chest)

func _on_chest_landed() -> void:
	_shake = maxf(_shake, 5.0)
	_spawn_chest_bits(CHEST_DUST, Vector2(0, 24))

func _spawn_chest_bits(style: Dictionary, from: Vector2) -> void:
	_spawn_pieces(chest.position + from, style.merged({"texture": chest.get_bits()}))

## The ball broke the lock. It is crushed against the chest, and everything stands still for a moment (rule R5).
func _on_chest_struck() -> void:
	state = State.WAITING
	_shake = 6.0
	ui.show_prompt("")
	ui.show_action("", "")
	_spawn_chest_bits(CHEST_BITS, Vector2(0, 20))
	main_ball.set_physics_process(false)
	main_ball.crush(chest.struck_time)
	player.stop_holding()
	player.can_swing = false
	player.can_launch = false
	player.set_physics_process(false)

## First the gold, then the ores. The items show their names below. A boss part comes last, on its own.
func _on_chest_opened() -> void:
	player.set_physics_process(true)
	_return_ball()
	var pieces := []
	_prizes = chest_loot.keys().filter(func(material): return material in Inventory.BOSS_PARTS)
	for material in ["gold"] + chest_loot.keys().filter(func(key): return key != "gold" and not key in _prizes):
		var total: int = chest_loot.get(material, 0)
		var count := mini(total, loot_pieces)
		for i in count: # Each icon stands for an equal share of the loot
			pieces.append([material, total * (i + 1) / count - total * i / count])
	_loot_left = pieces.size() + 1 # The plates count as one
	_loot_out = true
	for i in pieces.size():
		_throw_loot(pieces[i][0], pieces[i][1], i * loot_gap, i == pieces.size() - 1)
	_show_items()
	ui.show_action("player_hit", "Skip")

## The ball bounces back to the robot, which waits for it wherever it is.
func _return_ball() -> void:
	var ball := main_ball
	var from := ball.global_position
	var tween := ball.create_tween()
	tween.tween_method(func(share: float): ball.global_position = from.lerp(player.get_ball_rest_position(), share), 0.0, 1.0, ball_back_time)
	tween.tween_callback(ball.set.bind("launched", false)) # It rests on the robot again

## What flies out of the chest leaves at once when the player skips it.
func _add_loot(node: Node2D) -> void:
	node.add_to_group("chest_loot")

## An icon jumps out of the chest, falls in an arc, and then flies to its counter.
## The last one leaves the chest empty.
func _throw_loot(material: String, count: int, wait: float, last: bool) -> void:
	var from := chest.position + Vector2(0, -10)
	var to := from + Vector2(randf_range(-130, 130), randf_range(40, 75)) # Above the plates
	var peak := from.y - randf_range(35, 70)
	var icon := _create_icon(material, from)
	_add_loot(icon)
	icon.scale = Vector2.ONE * 2.0
	icon.hide()
	var tween := icon.create_tween()
	tween.tween_interval(maxf(wait, 0.001))
	tween.tween_callback(icon.show)
	if last:
		tween.tween_callback(chest.show_empty)
	tween.tween_property(icon, "position:x", to.x, 0.7)
	tween.parallel().tween_property(icon, "position:y", peak, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(icon, "position:y", to.y, 0.42).set_delay(0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_interval(0.25)
	_fly_home(tween, icon, ui.get_material_position(material), func(): _on_loot_landed(material, count))

func _fly_home(tween: Tween, icon: Sprite2D, to: Vector2, arrived: Callable) -> void:
	tween.tween_callback(icon.set.bind("scale", Vector2.ONE)) # Only whole sizes (rule V7)
	tween.tween_property(icon, "position", to, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		icon.queue_free()
		Sfx.play("pickup")
		arrived.call())

func _show_plate(picture: Texture2D, text: String, x: float) -> Node2D:
	var plate := LootPlate.new()
	plate.position = Vector2(x, PLATE_Y)
	plate.show_loot(picture, text)
	add_child(plate)
	_add_loot(plate)
	return plate

## Each item has a plate with its name, and then flies to its slot. One without room says so.
func _show_items() -> void:
	var items := chest_items + chest_full
	var plates: Array[Node2D] = []
	for i in items.size():
		var full := i >= chest_items.size()
		plates.append(_show_plate(Items.icon(items[i]["frame"]), items[i]["name"] + (": full" if full else ""),
				320.0 + (i - (items.size() - 1) / 2.0) * PLATE_GAP))
	await get_tree().create_timer(plate_time if items else 0.0, false).timeout
	if not _loot_out:
		return # Skipped
	var flying := [chest_items.size()]
	for i in items.size():
		if i < chest_items.size():
			var icon := Sprite2D.new()
			icon.texture = Items.icon(items[i]["frame"])
			icon.position = plates[i].get_picture_place()
			icon.z_index = 6
			add_child(icon)
			_add_loot(icon)
			_fly_home(icon.create_tween(), icon, ui.get_item_position(Items.get_slot(items[i]["id"])), func():
				flying[0] -= 1
				if flying[0] == 0:
					ui.release_items()
					_on_loot_gone())
		plates[i].queue_free()
	if chest_items.is_empty():
		ui.release_items()
		_on_loot_gone()

func _on_loot_landed(material: String, count: int) -> void:
	_loot_in_air[material] -= count
	ui.update_materials(_loot_in_air)
	_on_loot_gone()

func _on_loot_gone() -> void:
	_loot_left -= 1
	if _loot_left > 0:
		return
	if _prizes.is_empty():
		_finish_loot()
	else:
		_show_prize(_prizes.pop_back())

## The part of a boss is the best thing in the game, so it shows in large and alone.
func _show_prize(material: String) -> void:
	_loot_left = 1
	Sfx.play("special_ready", 0.0)
	var icon := _create_icon(material, chest.position)
	_add_loot(icon)
	icon.scale = Vector2.ONE * PRIZE_SIZE
	var plate := _show_plate(MaterialBar.icon(material), Inventory.NAMES[material], 320.0)
	var tween := icon.create_tween()
	tween.tween_property(icon, "position", chest.position + PRIZE_PLACE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(prize_time)
	tween.tween_callback(plate.queue_free)
	_fly_home(tween, icon, ui.get_material_position(material), func(): _on_loot_landed(material, chest_loot[material]))

## Everything counts at once. The results show what it was.
func _skip_loot() -> void:
	for node in get_tree().get_nodes_in_group("chest_loot"):
		node.queue_free()
	for material in _loot_in_air:
		_loot_in_air[material] = 0
	ui.update_materials(_loot_in_air)
	ui.release_items()
	Sfx.play("pickup")
	_finish_loot()

func _finish_loot() -> void:
	_loot_out = false
	ui.show_action("", "")
	chest.show_empty()
	await get_tree().create_timer(0.6, false).timeout
	_end_stage(true)

# --- End of the stage ---

func _end_stage(won: bool) -> void:
	if state == State.ENDED:
		return
	state = State.ENDED
	ui.show_prompt("")
	if not won:
		Sfx.play("game_over", 0.0)
	_clear_balls()
	_cancel_special()
	loaded = {}
	_show_loaded()
	player.set_physics_process(false)
	player.get_node("RobotVisual").show() # It may have been blinking
	if _blueprint >= 0:
		Inventory.use_ores(GameManager.current_level, level.rare, true)
	Skills.save_progress()
	Inventory.save_progress()
	var result := StageResultScene.instantiate()
	add_child(result)
	unlocked += RobotParts.find_unlocks() # From the chest
	if not unlocked.is_empty():
		result.show_unlocks(unlocked)
	result.show_exp(_xp_gained, _level_at_start)
	result.show_result(won, stage_time, swings, parries, found, chest_loot, chest_items)

# --- Impact effects ---

## A brief freeze that makes a swing feel heavy. It stops only the ball and the robot,
## so it can never interfere with the pause menu.
func _hitstop(seconds: float) -> void:
	var ball := main_ball
	ball.set_physics_process(false)
	player.set_physics_process(false)
	await get_tree().create_timer(seconds, false, true).timeout
	if is_instance_valid(ball):
		ball.set_physics_process(true)
	if state != State.ENDED:
		player.set_physics_process(true)

## The stage is drawn over anything added to this node, so effects are added to the level instead.
func _spawn_debris(at: Vector2, color: Color) -> void:
	var debris := CPUParticles2D.new()
	debris.position = at
	debris.color = color
	debris.one_shot = true
	debris.explosiveness = 1.0
	debris.amount = 10
	debris.lifetime = 0.5
	debris.spread = 180.0
	debris.gravity = Vector2(0, 300)
	debris.initial_velocity_min = 30.0
	debris.initial_velocity_max = 110.0
	debris.scale_amount_min = 2.0
	debris.scale_amount_max = 3.0
	debris.finished.connect(debris.queue_free)
	level.add_child(debris)
	debris.emitting = true

## A brick breaks into pieces of its material, and each material falls in its own way.
func _spawn_pieces(at: Vector2, style: Dictionary, power := 1.0) -> void:
	var pieces := CPUParticles2D.new()
	pieces.position = at
	pieces.texture = style["texture"]
	var frames := CanvasItemMaterial.new()
	frames.particles_animation = true
	frames.particles_anim_h_frames = 3
	frames.particles_anim_v_frames = 1
	pieces.material = frames
	pieces.anim_offset_max = 1.0 # Each piece is one of the three drawings
	pieces.one_shot = true
	pieces.explosiveness = 1.0
	pieces.amount = roundi(style.get("amount", 8) * power)
	if style.get("shrinks", false): # Nothing fades by turning see-through
		pieces.scale_amount_curve = Curve.new()
		pieces.scale_amount_curve.add_point(Vector2(0.3, 1.0))
		pieces.scale_amount_curve.add_point(Vector2(1.0, 0.0))
	pieces.lifetime = style["time"]
	pieces.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	pieces.emission_rect_extents = Vector2(12, 4)
	pieces.direction = Vector2.UP
	pieces.spread = style["spread"]
	pieces.gravity = Vector2(0, style["gravity"])
	pieces.initial_velocity_min = style["speed"] * 0.4 * power
	pieces.initial_velocity_max = style["speed"] * power
	pieces.angular_velocity_min = -style["spin"]
	pieces.angular_velocity_max = style["spin"]
	pieces.finished.connect(pieces.queue_free)
	level.add_child(pieces)
	pieces.emitting = true

## The material counts at once. Its icon flies to the counter only for show.
func _pick_up(material: String, at: Vector2, count := 1) -> void:
	Inventory.add(material, count)
	found[material] = found.get(material, 0) + count
	var news := RobotParts.find_unlocks()
	if not news.is_empty() and state == State.PLAYING: # The chest's own materials stay a secret until it opens
		ui.show_unlock(news[0])
	unlocked += news
	var icon := _create_icon(material, at)
	var tween := icon.create_tween()
	tween.tween_property(icon, "position:y", at.y + 10.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(icon, "position", ui.get_material_position(material), 0.45) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		Sfx.play("pickup")
		ui.update_materials(_loot_in_air)
		icon.queue_free())

func _create_icon(material: String, at: Vector2) -> Sprite2D:
	var icon := Sprite2D.new()
	icon.texture = MaterialBar.icon(material)
	icon.position = at
	icon.z_index = 5
	add_child(icon)
	return icon

func _spawn_popup(at: Vector2, text: String, color: Color, seconds := 0.5) -> Label:
	var popup := Label.new()
	popup.text = text
	popup.modulate = color
	popup.size.x = 240.0
	popup.z_index = 5
	popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup.position = at - Vector2(120, 6)
	add_child(popup)
	var tween := popup.create_tween().set_parallel()
	tween.tween_property(popup, "position:y", at.y - 26.0, seconds)
	tween.tween_property(popup, "modulate:a", 0.0, seconds)
	tween.chain().tween_callback(popup.queue_free)
	return popup
