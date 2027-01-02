extends SceneTree
## Plays the real game with simulated key presses and checks the MVP rules.
## Run from the brickbreaker folder:
##   godot --headless --fixed-fps 60 -s tests/bot_test.gd            (rule checks)
##   godot --headless --fixed-fps 60 -s tests/bot_test.gd -- play 2  (bot plays stage 2)
##   ... -- only touch  (one check by its name)
##   ... -- play 4 7 1 2  (the boss, with random seed 7, weapon 1 and armour 2)
##   ... -- play 4 7 1 2 head=1 defend clumsy  (other items, and how the bot plays)
##   ... -- play 4 7 1 2 skills=net,heart,legs:2  (the same with learned skills)
##   ... -- play 4 7 1 2 power  (the bot holds the button and tries to let go on gold)
##   ... -- play 4 7 0 2 weapons=3,2,1  (the same with several weapons, swapped during the fight)
##   ... -- play 4 7 1 2 items=sniper:3,patch:2  (the same with consumables)
##   ... -- play 2 7 1 1 varied  (a new layout, as from the second try on)
##   ... -- play 2 7 1 1 blueprint=3  (the same, from the blueprint with this number, starting at 0)

const LootPlate = preload("res://scripts/loot_plate.gd")
var Chest: GDScript # Loaded later, because it needs Sfx
const Skills = preload("res://scripts/skills.gd")
const MaterialBar = preload("res://scripts/material_bar.gd")
const Settings = preload("res://scripts/settings.gd")
const Kit = preload("res://scripts/menu_kit.gd")
const Card = preload("res://scripts/menu_card.gd")
const GearArt = preload("res://scripts/gear_art.gd")
const Inventory = preload("res://scripts/inventory.gd")
const Hype = preload("res://scripts/hype.gd")
const HypeImpact = preload("res://scripts/hype_impact.gd")
const Items = preload("res://scripts/items.gd")
const Controls = preload("res://scripts/controls.gd")
const PhoneScreen = preload("res://scripts/phone_screen.gd")
const LevelMaker = preload("res://scripts/level_maker.gd")

var failures := 0
var gm: Node
var parts: Node

func _initialize() -> void:
	seed(7)
	gm = root.get_node("GameManager")
	parts = root.get_node("RobotParts")
	parts.saving_enabled = false
	Inventory.saving_enabled = false
	LevelMaker.varied = false
	var args := OS.get_cmdline_user_args()
	await process_frame # The player's save is loaded in the first frame, so clear it after that
	Chest = load("res://scripts/chest.gd")
	Inventory.clear()
	Skills.clear()
	Items.clear()
	Settings.clear()
	Kit.apply_text_size()
	root.get_node("Sfx").refresh_volume()
	_equip()
	if args.size() == 2 and args[0] == "only": # One check by its name, such as: only touch
		await call("_check_" + args[1])
	elif args.size() >= 2 and args[0] == "play":
		if args.size() >= 3:
			seed(int(args[2]))
		if args.size() >= 5:
			_give_item("weapon", int(args[3]))
			_give_item("armour", int(args[4]))
		for arg in args.slice(5): # Such as head=1
			if arg == "varied" or arg.begins_with("blueprint="):
				LevelMaker.varied = true
				LevelMaker.only = int(arg.get_slice("=", 1)) if "=" in arg else -1
				Inventory.layouts[int(args[1])] = [] # Not the first try any more
				Inventory.stages_cleared = 8 # So every rare ore can appear
			elif arg.begins_with("items="):
				for item in arg.trim_prefix("items=").split(",", false):
					_carry(item.get_slice(":", 0), int(item.get_slice(":", 1)) if ":" in item else 1)
			elif arg.begins_with("weapons="):
				_carry_weapons(Array(arg.trim_prefix("weapons=").split(",")).map(func(kind): return int(kind)))
			elif "=" in arg and not arg.begins_with("skills="):
				_give_item(arg.get_slice("=", 0), int(arg.get_slice("=", 1)))
			elif arg.begins_with("skills="):
				for skill in arg.trim_prefix("skills=").split(",", false):
					Skills.ranks[skill.get_slice(":", 0)] = int(skill.get_slice(":", 1)) if ":" in skill else 1
		await _play_stage(int(args[1]))
	else:
		await _check_no_swing_before_launch()
		await _check_launch_weapon()
		await _check_swing()
		await _check_hold()
		await _check_bat_meets_ball()
		await _check_straight_swing()
		await _check_side_contact()
		await _check_parry()
		await _check_hype()
		await _check_hype_mistakes()
		await _check_burning_ball()
		await _check_hype_hits()
		await _check_special_bar_and_rage()
		await _check_rage_robot()
		await _check_special_ends_with_the_ball()
		await _check_parts()
		await _check_robot_screen()
		_check_menu_texts()
		_check_stage_finds()
		await _check_menu_keys()
		await _check_settings()
		await _check_pause()
		await _check_game_over_and_retry()
		await _check_stage_clear()
		await _check_chest_aim()
		await _check_chest_kinds()
		await _check_chest_jiggle()
		await _check_chest_loot()
		await _check_chest_skip()
		await _check_hearts()
		await _check_eyes()
		await _check_facing()
		_check_robot_sheets()
		await _check_materials()
		_check_old_brass()
		await _check_brick_identity()
		await _check_brick_blocks()
		await _check_crafting()
		await _check_weapons()
		await _check_brick_power()
		_check_loadout()
		await _check_slots()
		await _check_swapping()
		await _check_weapon_rows()
		await _check_unlocking()
		await _check_unlock_news()
		await _check_boss_entrance()
		await _check_boss()
		await _check_boss_phases()
		await _check_slam()
		await _check_crusher_pace()
		await _check_crusher_aim()
		await _check_defence()
		await _check_machine_waves()
		await _check_riveter()
		await _check_stamper()
		await _check_grabber()
		await _check_rage_reaches_machines()
		await _check_machine_blasts()
		await _check_radar()
		await _check_bombs()
		await _check_frost()
		await _check_world_2()
		await _check_ice_gear()
		await _check_plates()
		await _check_freezers()
		await _check_cobalt_plating()
		await _check_snake()
		await _check_snake_attacks()
		await _check_boss_manners()
		await _check_valve()
		_check_blueprints()
		await _check_ore_luck()
		await _check_varied_layouts()
		await _check_sliding_row()
		await _check_last_bricks()
		await _check_coins()
		await _check_skill_points()
		await _check_stage_exp()
		await _check_skill_effects()
		await _check_skill_screen()
		await _check_loading()
		await _check_special_balls()
		_check_palette()
		_check_drops()
		await _check_jets()
		await _check_blast_picture()
		await _check_repairs()
		await _check_item_supply()
		await _check_item_rows()
		await _check_controllers()
		await _check_touch()
	_release_all()
	print("FAILED: %d" % failures if failures else "ALL OK")
	quit(1 if failures else 0)

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1

## Hands over a crafted item for free and equips it
func _give_item(slot: String, index: int) -> void:
	if index > 0:
		Inventory.crafted["%s/%d" % [slot, index]] = parts.PARTS[slot][index].get("uses", -1)
	parts.equip(slot, index)

## The skill gives the second weapon slot, and the rack the third
func _unlock_slots(count: int) -> void:
	Skills.ranks["holster"] = int(count > 1)
	parts.equipped["back"] = int(count > 2)

## Hands over weapons for free and carries them, such as [1, 1, 3] for two spiked bats and a hammer
func _carry_weapons(kinds: Array) -> void:
	_unlock_slots(kinds.size())
	for place in kinds.size():
		var key: String = parts.get_new_copy(kinds[place]) if kinds[place] > 0 else ""
		if key != "":
			Inventory.crafted[key] = parts.get_weapon(key)["uses"]
		parts.carry_weapon(place, key)

## Hands over consumables for free and selects them
func _carry(id: String, count: int) -> void:
	var place := Items._find(id)
	Items.counts[id] = count
	Items.found[place[0]] = true
	Items.selected[place[0]] = place[1]

func _equip(head := 0, arms := 0, legs := 0, core := 0) -> void:
	parts.equipped = {"weapon": 0, "armour": 0, "head": head, "arms": arms, "legs": legs, "core": core, "back": 0}
	parts.loadout.assign(["", "", ""])
	parts.in_hand = 0

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(1)

## Lets go of the ball at the start, or a moment after losing one
func launch() -> void:
	while current_scene.player._launch_wait_left > 0.0:
		await physics_frame
	await tap("player_hit")
	current_scene.player._cooldown_left = 0.0 # The checks swing right after it

func _release_all() -> void:
	for action in ["move_left", "move_right", "player_hit", "special_attack", "use_ball", "use_repair", "weapon_next", "weapon_previous"]:
		if InputMap.has_action(action): # The first stage adds the last four
			Input.action_release(action)

func send_action(action: String) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
		await process_frame

## The buttons do nothing during a boss's warning, so most checks skip it
func open_stage(number: int, skip_warning := true) -> Node:
	_release_all()
	gm.reset_game()
	gm.load_level(number)
	await frames(5)
	if skip_warning:
		current_scene.ui.warning.stop()
	return current_scene

## Puts the ball in play at a chosen place and direction
func place_ball(game: Node, at: Vector2, dir: Vector2) -> Node:
	if game.state == 0:
		await launch()
	await _wait_for_boss(game, at)
	game.main_ball.global_position = at
	game.main_ball._set_direction(dir)
	game.main_ball.speed = 230.0 # The checks count frames, so they do not depend on the tuned speed
	return game.main_ball

func _check_no_swing_before_launch() -> void:
	var game := await open_stage(1)
	Input.action_press("player_hit")
	await frames(20)
	check(game.state == 0 and game.player._cooldown_left == 0.0 and game.player._swing_effect.winding, "holding the button winds up before the launch, and nothing flies yet")
	Input.action_release("player_hit")
	await frames(2)
	check(game.state == 1 and game.player._hit_time_left == 0.0 and not game.main_ball.swung, "letting go launches the ball, which does not count as a swing at it")
	await place_ball(game, Vector2(480, 350), Vector2.DOWN)
	await frames(20)
	await tap("player_hit")
	check(game.state == 0 and game.player._cooldown_left == 0.0, "a late swing at a lost ball does not launch the next one")
	await launch()
	await tap("player_hit")
	check(game.player._cooldown_left > 0.0, "swinging works after launch")

## The launch hits with the weapon's damage and its power to go through bricks (rule R3).
func _check_launch_weapon() -> void:
	for weapon in parts.PARTS["weapon"].size():
		_equip()
		_give_item("weapon", weapon)
		var game := await open_stage(1)
		var uses: int = parts.get_uses("weapon", weapon)
		await launch()
		var ball: Node2D = game.main_ball
		var label: String = parts.get_part("weapon")["name"]
		check(ball.swing_damage == parts.get_stat("weapon_damage") and ball.boss_damage == parts.get_boss_damage() and ball.brick_power == parts.get_stat("brick_power")
				and ball.melts_frost == parts.get_stat("melts_frost") and ball.smashes_ice == parts.get_stat("smashes_ice") and not ball.swung,
				"%s: the launched ball has the power of the weapon" % label)
		check(uses == -1 or parts.get_uses("weapon", weapon) == uses - 1, "%s: the launch wears it once" % label)
		var target: Node2D = game.level.get_node("Bricks").get_children().filter(func(brick): return brick.points == 100)[-1] # A low one, with nothing below it
		ball.global_position = target.global_position + Vector2(0, 26)
		ball._set_direction(Vector2.UP)
		while is_instance_valid(target) and target.health > 0:
			await physics_frame
		await frames(1)
		check((ball.direction.y < 0.0) == (weapon > 0), "%s: the launched ball %s a scrap brick" % [label, "goes through" if weapon else "bounces off"])
	_give_item("weapon", 4)
	var game := await open_stage(5)
	var frosted: Array = game.level.get_node("Bricks").get_children().filter(func(brick): return brick.frosted)
	await launch()
	await frames(90)
	check(frosted.any(func(brick): return not is_instance_valid(brick) or not brick.frosted) == bool(parts.get_stat("melts_frost")), "only a weapon that melts frost takes it off with the launch")
	_equip()
	Inventory.clear()

## Holding the button winds the bat up, and letting go on gold gives a power hit.
func _check_hold() -> void:
	# The ball falls from far away while the button is held, and comes into reach just after it is let go
	var speeds := []
	for share in [0.4, 0.68, 1.0]:
		var game := await open_stage(1)
		var player: Node2D = game.player
		var ball := await place_ball(game, Vector2(320, 200), Vector2.UP)
		for i in 25:
			ball.global_position = player.global_position + Vector2(0, -170)
			ball._set_direction(Vector2.DOWN)
			await physics_frame
		Input.action_press("player_hit")
		while player.get_power_share() < share:
			ball.global_position = player.global_position + Vector2(0, -170)
			ball._set_direction(Vector2.DOWN)
			await physics_frame
		check(player._cooldown_left == 0.0 and player._power_bar.visible and player._swing_effect.winding, "holding winds up and does not swing yet")
		check(player.is_power_ready() == (share == 0.68), "the bar is gold only between two marks (%.2f)" % player.get_power_share())
		ball.global_position = player.global_position + Vector2(0, -105)
		await frames(1)
		Input.action_release("player_hit")
		while game.swings == 0 or not ball.is_physics_processing():
			await physics_frame
		speeds.append(ball.current_speed() / ball.speed)
		check(ball.bonus_damage == int(share == 0.68) and game.parries == 0, "let go at %.2f: %d extra damage" % [share, ball.bonus_damage])
		check(not player._power_bar.visible and not player._swing_effect.winding, "the bar goes away with the swing")
	check(speeds[0] < 1.51 and speeds[1] > 1.85 and speeds[2] > 1.6 and speeds[2] < 1.75, "a power hit is the fastest, and holding too long is a little faster than a tap %s" % [speeds])

	var game := await open_stage(1)
	var player: Node2D = game.player
	await launch()
	_hold_ball(game)
	await frames(30)
	Input.action_press("player_hit")
	await frames(42)
	check(player.is_power_ready(), "the bar reaches the gold")
	await frames(150)
	check(not player.is_power_ready() and player.get_power_share() == 1.0 and player.is_winding_up(), "holding on too long leaves the bar full, and it does not start again")
	game.pause()
	await frames(2)
	Input.action_release("player_hit")
	root.get_tree().paused = false
	await frames(3)
	check(player._cooldown_left == 0.0 and not player.is_winding_up(), "letting go during a pause does not swing")
	game = await open_stage(1)
	Input.action_press("player_hit")
	while not game.player.is_power_ready():
		await physics_frame
	Input.action_release("player_hit")
	await frames(2)
	check(game.state == 1 and game.main_ball.current_speed() > game.main_ball.speed * 1.25 and game.main_ball.bonus_damage == 1, "the launch can be a power hit too")
	game = await open_stage(1)
	Input.action_press("player_hit")
	await frames(90)
	Input.action_release("player_hit")
	await frames(2)
	var pace: float = game.main_ball.current_speed() / game.main_ball.speed
	check(game.state == 1 and pace > 1.08 and pace < 1.16 and game.main_ball.bonus_damage == 0, "a launch held too long is a little faster (%.2f)" % pace)
	for key in [KEY_SPACE, KEY_F]:
		game = await open_stage(1)
		for pressed in [true, false]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			event.keycode = key
			event.pressed = pressed
			Input.parse_input_event(event)
			await frames(3)
		check(game.state == 1, "%s launches" % OS.get_keycode_string(key))

## An early swing used to finish its arc before the ball came, and then jump back to it.
func _check_bat_meets_ball() -> void:
	for x in [-30.0, 0.0, 30.0]:
		for y in [90.0, 105.0, 120.0]:
			var game := await open_stage(1)
			var player: Node2D = game.player
			var swing: Node2D = player._swing_effect
			var ball := await place_ball(game, player.global_position + Vector2(x, -250), Vector2.UP)
			await frames(4) # The ball leaves the reach of the bat
			ball.global_position = player.global_position + Vector2(x, -y)
			ball._set_direction(Vector2.DOWN)
			await frames(2) # So the robot sees it move
			Input.action_press("player_hit")
			await frames(2)
			var last := 0.0
			var jumped_back := false
			var gap := INF # Between the bat and the ball at the hit, as a share of the arc
			for i in 25:
				jumped_back = jumped_back or swing._progress < last
				last = swing._progress
				if gap == INF and not player._balls_hit.is_empty():
					gap = absf(swing._progress - swing._get_progress_at(ball.global_position))
				await physics_frame
			Input.action_release("player_hit")
			check(not jumped_back and gap < 0.05 and not swing.is_playing(), "the bat meets a ball from %s without jumping back (%.3f)" % [Vector2(x, -y), gap])

func _check_swing() -> void:
	for side in [-1.0, 1.0]:
		var game := await open_stage(1)
		var player: Node2D = game.player
		var ball := await place_ball(game, player.global_position + Vector2(0, -115), Vector2.DOWN)
		var move := "move_right" if side > 0.0 else "move_left"
		Input.action_press(move)
		var before: float = ball.speed
		await tap("player_hit")
		while game.swings == 0 or not ball.is_physics_processing(): # Wait for the hit and its freeze
			await physics_frame
		Input.action_release(move)
		check(not ball._sprite.transform.is_equal_approx(Transform2D.IDENTITY), "the bat deforms the ball")
		check(game.swings == 1, "a swing hits the ball once")
		check(signf(ball.direction.x) == side and ball.direction.y < 0.0, "a swing aims up and to side %d" % side)
		check(ball.current_speed() > before * 1.25, "the speed boost lasts after the hit (%.0f)" % ball.current_speed())
		check(not player.get_node("RobotVisual/Arms").visible, "the arms hold the bat during the swing")
		for i in 80:
			ball.global_position = Vector2(320, 200)
			await physics_frame
		check(player.get_node("RobotVisual/Arms").visible, "the arms return after the swing")
		check(ball._sprite.transform.is_equal_approx(Transform2D.IDENTITY), "the ball is round again after the hit")
		check(is_equal_approx(ball.current_speed(), ball.speed), "the boost has faded after a second")

## Standing still, the middle of the bat hits straight up and the ends hit to the side.
func _check_straight_swing() -> void:
	var angles := []
	for offset in [-35.0, -12.0, 0.0, 12.0, 35.0]:
		var game := await open_stage(1)
		await place_ball(game, game.player.global_position + Vector2(offset, -115), Vector2.DOWN)
		await tap("player_hit")
		while game.swings == 0:
			await physics_frame
		angles.append(roundf(rad_to_deg(Vector2.UP.angle_to(game.main_ball.direction))))
	check(angles[2] == 0.0 and absf(angles[1]) < 4.0 and absf(angles[3]) < 4.0, "standing still, the middle of the bat hits straight up %s" % [angles])
	check(angles[0] < -12.0 and angles[4] > 12.0, "standing still, the ends of the bat hit to their side")

## Drops the ball into reach and swings after waiting for a number of frames
func _swing_after(wait: int) -> Node:
	var game := await open_stage(1)
	var player: Node2D = game.player
	await place_ball(game, player.global_position + Vector2(0, -140), Vector2.DOWN)
	await frames(3) # Let the swing area notice that the ball moved away
	while player._time_in_reach.is_empty():
		await physics_frame
	await frames(wait)
	await tap("player_hit")
	while not game.main_ball.is_physics_processing(): # Wait for the freeze to end
		await physics_frame
	check(game.swings == 1, "a swing %d frames after the ball arrives connects" % wait)
	return game

func _check_parry() -> void:
	var game := await _swing_after(0)
	check(game.parries == 1 and is_equal_approx(game._charge, 0.2), "swinging as the ball arrives is a parry and charges 20%")
	check(game.main_ball.bonus_damage == 1, "a parry gives the ball 1 extra damage")
	var purple: Node
	for brick in game.level.get_node("Bricks").get_children():
		if brick.points == 250:
			purple = brick
	for brick in game.level.get_node("Bricks").get_children(): # Open the way from below
		if brick.position.x == purple.position.x and brick.position.y > purple.position.y:
			brick.hit(9)
	await frames(2)
	game.main_ball.global_position = purple.global_position + Vector2(0, 24)
	game.main_ball._set_direction(Vector2.UP)
	await frames(12)
	check(not is_instance_valid(purple) and game.main_ball.bonus_damage == 0, "a parried ball breaks a purple brick in one hit")
	game = await _swing_after(5)
	check(game.parries == 0 and is_equal_approx(game._charge, 0.1), "a late swing is a normal hit and charges 10%% (%d parries, %.2f)" % [game.parries, game._charge])

func _check_rage_robot() -> void:
	var game := await open_stage(1)
	var player: Node2D = game.player
	var reach: Vector2 = player._weapon_hitbox.shape.size
	await launch()
	for i in 10:
		game._add_charge(0.1)
	await tap("special_attack")
	for i in 60:
		game.main_ball.global_position = Vector2(480, 100)
		await physics_frame
	check(player._weapon_hitbox.shape.size.is_equal_approx(reach * player.rage_arm_scale), "Rage makes the swing reach as far as the bigger bat")
	Input.action_press("move_right")
	var fastest := 0.0
	for i in 25:
		game.main_ball.global_position = Vector2(480, 100)
		fastest = maxf(fastest, player.velocity.x)
		await physics_frame
	Input.action_release("move_right")
	check(is_equal_approx(fastest, 320.0 * 1.15), "Rage makes the robot 15%% faster (%.0f)" % fastest)
	for i in 120:
		game.main_ball.global_position = Vector2(480, 100)
		await physics_frame
	check(not player.raging and player.max_speed == 320.0 and player._weapon_hitbox.shape.size.is_equal_approx(reach), "reach and speed return to normal after Rage")

## Losing the main ball during a special must leave nothing of it behind
func _check_special_ends_with_the_ball() -> void:
	for core in [0, 1]:
		_equip(0, 0, 0, core)
		var game := await open_stage(1)
		await launch()
		for i in 13:
			game._add_charge(0.1)
		await tap("special_attack")
		for i in 80:
			game.main_ball.global_position = Vector2(320, 200)
			await physics_frame
		await place_ball(game, Vector2(480, 350), Vector2.DOWN)
		await frames(20)
		var special: String = parts.get_stat("special")
		check(game.state == 0 and game.ball_container.get_child_count() == 1, "%s: only the new ball is left after losing the main ball" % special)
		check(not game.player.raging and not game.special_active and game.special_bar.value == 0.0, "%s ends when the main ball is lost" % special)
		await launch() # Relaunch at once, before the next Rage ball was due
		for i in 60:
			game.main_ball.global_position = Vector2(320, 200)
			await physics_frame
		check(game.ball_container.get_child_count() == 1, "%s does not continue after relaunching" % special)
	_equip()

func _check_parts() -> void:
	_equip(1, 1, 1, 1)
	var game := await open_stage(1)
	var player: Node2D = game.player
	check(player.max_speed == 420.0 and player._acceleration == 1200.0, "legs change speed and acceleration")
	check(player._reach == 1.3 and player._hit_cooldown == 0.6, "arms change reach and time between swings")
	check(player._parry_window == 0.09, "the visor makes a parry easier")
	await launch()
	for i in 12:
		game._add_charge(0.1)
	game.main_ball.global_position = Vector2(208, 120)
	game.main_ball._set_direction(Vector2.UP)
	var before: int = game.level.bricks_left
	await tap("special_attack")
	await frames(11)
	check(before - game.level.bricks_left >= 2 and game.main_ball.direction.y < 0.0, "Pierce smashes through bricks without bouncing")
	_equip(0, 0, 0, 2)
	game = await open_stage(1)
	await launch()
	game._add_charge(0.1)
	check(is_equal_approx(game._charge, 0.15), "the core changes how fast the bar fills")
	for i in 7:
		game._add_charge(0.1)
	await tap("special_attack")
	var thrown := 0
	for i in 170:
		game.main_ball.global_position = Vector2(320, 200)
		thrown = maxi(thrown, game.ball_container.get_child_count() - 1)
		await physics_frame
	check(thrown <= 3 and thrown > 0, "the turbo core throws fewer balls")
	_equip()

func _check_robot_screen() -> void:
	for item in ["head/1", "head/2", "arms/1"]:
		Inventory.crafted[item] = -1
	gm.open_workshop("head/1")
	await frames(5)
	check(_focused() == "Card1" and parts.equipped["head"] == 0, "the workshop opens at the asked card, and looking at it changes nothing")
	await send_action("ui_accept")
	check(parts.equipped["head"] == 1 and current_scene._cards[1].state == Card.State.WEARING, "accept puts on what the player owns")
	await send_action("ui_right")
	await send_action("ui_accept")
	check(parts.equipped["head"] == 2, "right goes to the next card")
	for i in 3:
		await send_action("ui_left")
	check(_focused() == "HeadButton", "left of the first card is its slot (%s)" % _focused())
	await send_action("ui_down")
	await send_action("ui_down")
	await send_action("ui_accept")
	await send_action("ui_right")
	await send_action("ui_accept")
	check(parts.equipped["arms"] == 1, "down goes to the next slots, and accept to the cards")
	_equip()
	Inventory.clear()

## Every text of the menus stays inside its plate in both text sizes, and every piece of gear has a picture.
func _check_menu_texts() -> void:
	for large in [false, true]:
		Settings.large_text = large
		var too_long := []
		var measure := func(text: String, room: float, style: int) -> void:
			if Kit.get_width(text, style) > room:
				too_long.append(text)
		for slot in parts.SLOTS + Items.SLOTS:
			var options: Array = Items.ITEMS[slot] if slot in Items.SLOTS else parts.PARTS[slot]
			for option in options:
				for version in [option, option.merged(option.get("upgrade", {}), true)]:
					var lines: PackedStringArray = version["info"].split("\n")
					check(lines.size() <= 3, "%s has at most 3 lines" % option["name"])
					for line in lines:
						measure.call(line, 252.0 if option.has("upgrade") else 350.0, Kit.SENTENCE)
				measure.call(option["name"].to_upper(), 270.0, Kit.TITLE)
		for branch in Skills.TREE:
			for skill in Skills.TREE[branch]:
				measure.call(skill["name"].to_upper(), 110.0, Kit.SMALL)
				measure.call(Controls.fill(skill["info"]), 412.0, Kit.SENTENCE)
		var stages: GDScript = load("res://scripts/level_select.gd")
		for stage in stages.STAGE_INFO:
			if Kit.split_lines(stages.STAGE_INFO[stage], 200.0).size() > 2:
				too_long.append(stages.STAGE_INFO[stage])
		check(too_long.is_empty(), "every text fits with %s letters %s" % ["large" if large else "normal", too_long])
	Settings.clear()
	var pictures := []
	for slot in parts.SLOTS:
		for index in parts.PARTS[slot].size():
			if GearArt.get_picture(slot, index) == null:
				pictures.append("%s/%d" % [slot, index])
	check(pictures == ["back/0"], "every piece of gear has a picture %s" % [pictures])

## The stage screen tells the truth about what can be found
func _check_stage_finds() -> void:
	var stages: GDScript = load("res://scripts/level_select.gd")
	for stage in range(1, gm.STAGE_COUNT + 1):
		Inventory.stages_cleared = maxi(stage - 1, Inventory.WORLD_2_STAGE if stage >= Inventory.WORLD_2_STAGE else 2) # So the rare ore can appear
		var level: Node = load("res://scenes/levels/Level%d.tscn" % stage).instantiate()
		var finds := {}
		for letter in level.BRICKS:
			var brick: Node = level.BRICKS[letter].instantiate()
			if letter in level.layout.to_upper() and brick.drop != "":
				finds[brick.drop] = true
			brick.free()
		if level.blueprints:
			for letter in [level.common, level.medium, level.rare]:
				var brick: Node = level.BRICKS[letter].instantiate()
				check(brick.drop == Inventory.get_ores(stage)[[level.common, level.medium, level.rare].find(letter)], "%s of stage %d is an ore of its world" % [brick.drop, stage])
				finds[brick.drop] = true
				brick.free()
		level.free()
		for material in Inventory.CHESTS[stage]:
			finds[material] = true
		finds.erase("gold")
		for material in Inventory.ORES[0 if stage >= Inventory.WORLD_2_STAGE else 1]:
			check(not finds.has(material), "stage %d gives no %s, which is from the other world" % [stage, material])
		if stage in gm.BOSS_STAGES: # Only what is special about them, since their bricks are of every kind
			check(stages.get_finds(stage).all(func(material): return finds.has(material)), "boss stage %d gives %s" % [stage, stages.get_finds(stage)])
		else:
			check(stages.get_finds(stage).size() == finds.size() and stages.get_finds(stage).all(func(material): return finds.has(material)), "stage %d gives %s" % [stage, finds.keys()])
	Inventory.stages_cleared = 0
	check(stages.get_finds(1) == ["scrap", "crystal"], "stage 1 keeps quiet about brass before stage 3 is open")
	Inventory.clear()

func _check_settings() -> void:
	Settings.clear()
	gm.go_to_main_menu()
	await frames(5)
	await _press_key(KEY_S)
	await _press_key(KEY_ENTER)
	check(_focused() == "TextSizeButton" and not current_scene.get_node("Buttons").visible, "the title opens the settings")
	await _press_key(KEY_D)
	check(Settings.large_text and current_scene.get_theme_default_font() == Kit.Jersey, "right makes the text large at once")
	await _press_key(KEY_ENTER)
	check(not Settings.large_text and current_scene.get_theme_default_font() == Kit.Silkscreen, "accept changes it back")
	await _press_key(KEY_S)
	await _press_key(KEY_ENTER)
	await _press_key(KEY_S)
	await _press_key(KEY_ENTER)
	check(not Settings.shake and not Settings.flashes and Settings.flash(Color(2.5, 2.5, 2.5)).r < 1.5, "shake and flashes can be turned off")
	await _press_key(KEY_S)
	await _press_key(KEY_A)
	await _press_key(KEY_A)
	check(Settings.volume == 8 and root.get_node("Sfx")._players[0].volume_db < root.get_node("Sfx").effects_volume_db, "left turns the sound down")
	await _press_key(KEY_ESCAPE)
	check(_focused() == "SettingsButton" and current_scene.name == "MainMenu", "Esc closes only the settings")
	var game := await open_stage(1)
	game._shake = 5.0
	await frames(2)
	check(game.camera.offset == Vector2.ZERO, "without shake the camera stands still")
	await send_action("pause")
	for i in 2:
		await _press_key(KEY_S)
	await _press_key(KEY_ENTER)
	check(_focused() == "TextSizeButton", "pause opens the same settings")
	await send_action("pause")
	check(paused and _focused() == "SettingsButton", "and stays open when they close")
	await _press_key(KEY_ESCAPE)
	Settings.clear()
	Kit.apply_text_size()
	root.get_node("Sfx").refresh_volume()

## Presses a real key and returns the name of the highlighted button
func _press_key(key: Key) -> String:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
		await process_frame
	var focused := root.gui_get_focus_owner()
	return String(focused.name) if focused else ""

func _check_keys(menu: String, keys: Array, expected: Array) -> void:
	var seen := []
	for key in keys:
		seen.append(await _press_key(key))
	check(seen == expected, "%s keys move the highlight %s" % [menu, seen])

func _check_menu_keys() -> void:
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await frames(5)
	await _check_keys("main menu", [KEY_DOWN, KEY_S, KEY_DOWN, KEY_W],
		["SettingsButton", "QuitButton", "PlayButton", "QuitButton"])
	root.gui_release_focus()
	await _check_keys("main menu without a highlight", [KEY_DOWN], ["PlayButton"])
	Inventory.clear()
	Inventory.stages_cleared = 1
	await _press_key(KEY_ENTER)
	await frames(5)
	check(current_scene.name == "LevelSelect", "Enter opens the highlighted menu")
	await _check_keys("level select", [KEY_A, KEY_RIGHT, KEY_D, KEY_A, KEY_A, KEY_A],
		["Level1Button", "Level2Button", "PlayButton", "Level2Button", "Level1Button", "Level1Button"])
	for step in [[KEY_E, "RobotScreen"], [KEY_E, "SkillScreen"], [KEY_E, "LevelSelect"], [KEY_Q, "SkillScreen"], [KEY_Q, "RobotScreen"]]:
		await _press_key(step[0])
		await frames(5)
		check(current_scene.name == step[1], "Q and E change the tab (%s)" % current_scene.name)
	current_scene.get_node("WeaponButton").grab_focus()
	await _check_keys("workshop", [KEY_S, KEY_S, KEY_S, KEY_D, KEY_D, KEY_W, KEY_W, KEY_D, KEY_S],
		["Weapon2Button", "Weapon3Button", "BallButton", "RackButton", "LegsButton", "ArmsButton", "ArmourButton", "Card0", "Card0"])
	await _press_key(KEY_ESCAPE)
	await frames(5)
	check(current_scene.name == "LevelSelect" and _focused() == "Level1Button", "Esc goes back to the stages, where the player left them")
	await _press_key(KEY_ESCAPE)
	await frames(5)
	check(current_scene.name == "MainMenu", "and then to the title")
	var game := await open_stage(1)
	await _check_keys("pause menu", [KEY_ESCAPE, KEY_S, KEY_S, KEY_S, KEY_S, KEY_W], ["ResumeButton", "RetryButton", "SettingsButton", "LeaveButton", "ResumeButton", "LeaveButton"])
	await _press_key(KEY_ESCAPE)
	check(not paused, "Esc closes the pause menu")
	game._end_stage(true)
	await frames(40)
	await _check_keys("results", [KEY_S, KEY_D, KEY_D, KEY_D, KEY_W], ["WorkshopButton", "SkillsButton", "RetryButton", "StagesButton", "NextButton"])
	await _press_key(KEY_ENTER)
	await frames(5)
	check(gm.current_level == 2 and current_scene.state == 0, "Enter starts the next stage")
	current_scene._end_stage(false)
	await frames(40)
	check(_focused() == "RetryButton", "a lost stage offers another try first")
	await _check_keys("game over", [KEY_S, KEY_D, KEY_D], ["WorkshopButton", "SkillsButton", "StagesButton"])
	await _press_key(KEY_ESCAPE)
	await frames(5)
	check(current_scene.name == "LevelSelect", "Esc leaves the game over screen")
	Inventory.clear()

func _check_side_contact() -> void:
	var stuck := false
	for side in [-1.0, 1.0]:
		for height in [4.0, 14.0, 26.0, 40.0]:
			var game := await open_stage(1)
			var player: Node2D = game.player
			var ball := await place_ball(game, player.global_position + Vector2(side * 50.0, -height - 12.0), Vector2(-side, 1))
			Input.action_press("move_right" if side > 0 else "move_left")
			await frames(45)
			if is_instance_valid(ball) and ball.global_position.distance_to(player.global_position) < 70.0:
				stuck = true
	check(not stuck, "the ball never sticks to the side of the robot")

## Hits with the bat raise the hype, and the multiplier fills the special bar and raises the score (rules H1 to H6).
func _check_hype() -> void:
	var hype := Hype.new()
	for i in 3:
		hype.add_hit(false)
	check(hype.points == 3 and hype.level == 1 and hype.get_multiplier() == 1.25, "3 normal hits make the ball warm")
	hype.clear()
	for expected in [2, 5, 8, 11, 12]:
		hype.add_hit(true)
		check(hype.points == expected, "a streak of well-timed hits gives 2 points and then 3 (%d)" % hype.points)
	check(hype.level == 3 and hype.get_multiplier() == 2.0, "five of them set it on fire")
	hype.cool()
	check(hype.level == 2 and hype.points == 7, "a mistake costs one level")
	hype.add_hit(true)
	check(hype.points == 9, "and ends the streak of well-timed hits")

	var game := await open_stage(1)
	var bar: Node2D = game.special_bar
	var ball := await place_ball(game, Vector2(320, 200), Vector2.UP)
	ball.launched = false
	check(bar.hype == 0 and not game._flame.visible, "a stage starts without hype, and nothing shows it")
	ball.speed = 300.0
	for hit in [[false, false], [false, true], [true, false], [true, true]]: # Parried, powered
		game._on_weapon_hit(ball, hit[0], hit[1])
	check(game.hype.points == 1 + 2 + 3 + 3, "a parry and a power hit both count as well timed, and a hit that is both counts once (%d)" % game.hype.points)
	check(ball.speed == 300.0, "hype does not speed up the ball")
	var points: int = game.hype.points
	game._throw_rage_ball()
	game._on_weapon_hit(game.ball_container.get_child(-1), false, false)
	check(game.hype.points == points, "Rage balls give no hype")
	await frames(300)
	check(game.hype.points == points and bar.hype == 2, "time takes no hype away")
	game._charge = 0.0
	game._add_charge(0.1)
	check(is_equal_approx(game._charge, 0.15), "the special bar fills at the multiplier (%.3f)" % game._charge)
	var score: int = gm.current_score
	var xp: int = game._xp_gained
	var scrap: int = Inventory.amount("scrap")
	_find_bricks(game, 100)[0].hit()
	check(gm.current_score == score + 150 and game._xp_gained == xp + 100 and Inventory.amount("scrap") == scrap + 1, "it raises the score, but not the EXP or the loot")
	check(game.player.hit_pitch > 1.2, "the hit sounds higher")
	Skills.clear()
	Inventory.clear()

## What costs hype, and what does not
func _check_hype_mistakes() -> void:
	var game := await open_stage(1)
	var ball := await place_ball(game, Vector2(320, 200), Vector2.UP)
	game.hype._set_points(12)
	await _strike_body(game)
	check(game.player.hearts == 1 and game.hype.level == 2, "the ball on the body costs one level, and the lost heart no other (%d)" % game.hype.level)
	game.player._safe_time_left = 0.0
	game.player.repair(1)
	game.player.take_hit()
	check(game.hype.level == 1, "a boss attack that costs a heart costs one level")
	game.hype._set_points(12)
	game.player.frost_coat = true
	game.player._safe_time_left = 0.0
	game.player.take_hit()
	check(game.hype.level == 3, "but not when the frost coat takes it")
	game._nets_left = 1
	ball.global_position = Vector2(480, 352)
	ball._set_direction(Vector2.DOWN)
	await frames(15)
	check(game._nets_left == 0 and game.hype.level == 2, "the Safety net costs one level")
	await _hold_ball_far(game)
	await tap("player_hit")
	await frames(40)
	check(game.hype.level == 2 and game.hype.points == 7, "a swing that misses costs nothing")
	ball.launched = true
	ball.global_position = Vector2(480, 352)
	ball._set_direction(Vector2.DOWN)
	await frames(15)
	check(game.main_ball != ball and game.hype.points == 0 and game.special_bar.hype == 0, "a lost ball clears it")
	game.hype._set_points(12)
	await _beat_bricks(game)
	check(game.hype.level == 0, "and so does the end of a stage")
	Skills.clear()
	Inventory.clear()
	Items.clear()

func _hold_ball_far(game: Node) -> void:
	game.main_ball.launched = false
	game.main_ball.global_position = Vector2(480, 100)
	await frames(2)

func _beat_bricks(game: Node) -> void:
	await launch()
	for brick in game.level.get_node("Bricks").get_children():
		if brick.breakable:
			brick.hit(brick.health)
	await frames(30)

## The flame grows with the level behind a ball that stays the same, and on fire it melts frost once for each swing.
func _check_burning_ball() -> void:
	var game := await open_stage(1)
	var ball := await place_ball(game, Vector2(320, 200), Vector2.RIGHT)
	var picture: Texture2D = ball._sprite.texture
	var lengths := []
	for points in [3, 7, 12]:
		game.hype._set_points(points)
		ball.global_position = Vector2(320, 230)
		ball._set_direction(Vector2.UP)
		game._flame._path.clear()
		await frames(14)
		lengths.append(game._flame.get_length())
	check(lengths[0] > 5.0 and lengths[1] > lengths[0] * 1.3 and lengths[2] > lengths[1] * 1.3, "the flame is longer at each level %s" % [lengths])
	check(ball._sprite.texture == picture and ball._sprite.modulate == Color.WHITE, "the ball itself stays the same")
	check(game.ball_container.get_index() > game.level_container.get_index(), "and is drawn over the flame")
	ball.piercing = true
	await frames(2)
	check(not game._flame.visible and game.hype.level == 3, "during Pierce the flame hides, and the level stays")
	ball.piercing = false
	ball.chill = 0.5
	await frames(2)
	check(not game._flame.visible, "during Freeze too")
	ball.chill = 1.0
	await frames(2)
	check(game._flame.visible, "and then it comes back")
	var bar: Node2D = game.special_bar
	game.player.global_position.x = 320.0
	check(bar.get_flames_start() < 0.0, "the small flames are left of the bar")
	game.player.global_position.x = 151.0
	check(bar.get_flames_start() > 0.0, "and right of it beside the left wall")

	_equip() # The starting bat melts no frost by itself
	for points in [0, 11]:
		game = await open_stage(5)
		game.hype._set_points(points)
		ball = await place_ball(game, game.player.global_position + Vector2(0, -115), Vector2.DOWN)
		await tap("player_hit")
		while game.swings == 0 or not ball.is_physics_processing():
			await physics_frame
		var frosted: Array = game.level.get_node("Bricks").get_children().filter(func(brick): return brick.frosted and brick.position.y == 120.0)
		frosted = [frosted[0], frosted[-1]] # Far apart, since the explosion cracks the frost beside a hit
		check(ball.burning == (points > 0), "the ball burns only on fire")
		for i in 2:
			ball.bonus_damage = 0
			ball.global_position = frosted[i].global_position + Vector2(0, 24)
			ball._set_direction(Vector2.UP)
			await frames(8)
		check(not frosted[0].frosted and not frosted[1].frosted, "both bricks lose their frost")
		check(frosted[0].health == (1 if points > 0 else 2) and frosted[1].health == 2, "on fire only the first is hit through its frost (%d and %d)" % [frosted[0].health, frosted[1].health])
	Skills.clear()
	Inventory.clear()

func _check_hype_hits() -> void:
	_equip()
	var count := func(game: Node) -> int: return game.level.get_children().filter(func(child): return child.get_script() == HypeImpact).size()
	var left := []
	for points in [0, 3, 7, 12]: # The same hit at each level
		var game := await open_stage(1)
		var ball := await place_ball(game, Vector2(304, 170), Vector2.UP)
		game.hype._set_points(points)
		var total := func() -> int: return game.level.get_node("Bricks").get_children().reduce(func(sum, brick): return sum + maxi(brick.health, 0), 0)
		var before: int = total.call()
		while ball.direction.y < 0.0:
			await physics_frame
		await frames(2)
		left.append(before - total.call())
		check(count.call(game) == int(points > 0), "a hit shows an impact only with hype (%d points)" % points)
	check(left[0] == 1 and left[1] == 1 and left[2] == 1 and left[3] >= 3 and left[3] <= 7, "only on fire the bricks around are hit too %s" % [left])

	var game := await open_stage(1) # Pierce keeps its own look
	var ball := await place_ball(game, Vector2(304, 170), Vector2.UP)
	game.hype._set_points(12)
	ball.piercing = true
	await frames(12)
	check(count.call(game) == 0, "during Pierce there is no explosion")

	game = await open_stage(6)
	var plated: Node2D = game.level.get_node("Bricks").get_children().filter(func(brick): return brick.plated)[0]
	plated.melt()
	game.level.burst(plated.global_position + Vector2(0, 16), game.BURST_REACH, game.BURST_DAMAGE)
	check(plated.health > 0 and not plated.plate_cracked_open, "the explosion does not crack a steel plate")

	var damages := []
	for points in [0, 12]:
		game = await open_stage(4)
		ball = await place_ball(game, Vector2(320, 300), Vector2.UP)
		var boss: Node2D = game.level.boss
		game.hype._set_points(points)
		ball.blazing = points > 0
		for i in 2:
			var before: int = boss.health
			boss._safe_time_left = 0.0
			ball.direction = Vector2.UP
			ball._bounce_off_boss(boss, Vector2.DOWN)
			damages.append(before - boss.health)
	check(damages == [1, 1, 2, 1], "on fire the first hit on a boss after a swing does 1 more damage %s" % [damages])

func _check_special_bar_and_rage() -> void:
	var game := await open_stage(1)
	await launch()
	await tap("special_attack")
	check(not game.player.raging, "Rage needs a full bar")
	for i in 10:
		game._add_charge(game.swing_charge)
	check(game._charge == 1.0, "ten swings fill the bar")
	await tap("special_attack")
	check(game.player.raging, "R starts Rage")
	var most := 0
	var lives: int = gm.current_lives
	for i in 200:
		game.main_ball.global_position = Vector2(320, 200) # Keep the main ball safe
		most = maxi(most, game.ball_container.get_child_count())
		await physics_frame
	check(not game.player.raging and game.player._size == 1.0, "Rage ends and the robot shrinks back")
	for ball in game.ball_container.get_children():
		if ball != game.main_ball:
			ball.global_position = Vector2(480, 352)
			ball._set_direction(Vector2.DOWN)
	game.main_ball.global_position = Vector2(320, 200)
	await frames(15)
	check(most >= 4, "Rage throws extra balls (%d in play at once)" % most)
	check(gm.current_lives == lives, "losing a Rage ball costs no life")

func _check_pause() -> void:
	var game := await open_stage(1)
	await launch()
	await send_action("pause")
	check(paused, "pause stops the game")
	await send_action("pause")
	check(not paused and not game.has_node("PauseMenu"), "pausing again resumes")
	await send_action("pause")
	game.get_node("PauseMenu/Board/RetryButton").pressed.emit()
	await frames(5)
	check(not paused and current_scene != game and current_scene.state == 0, "the pause menu starts the stage again")
	await send_action("pause")
	current_scene.get_node("PauseMenu/Board/LeaveButton").pressed.emit()
	await frames(5)
	check(not paused and current_scene.name == "LevelSelect", "and leads back to the stages")

func _check_game_over_and_retry() -> void:
	var game := await open_stage(2)
	gm.add_score(100)
	for i in 3:
		await place_ball(game, Vector2(480, 350), Vector2.DOWN)
		await frames(20)
		check(gm.current_lives == 2 - i, "losing the ball costs a life (%d left)" % gm.current_lives)
	check(game.state == 2 and game.has_node("StageResult"), "no lives left shows the game over screen")
	game.get_node("StageResult")._on_retry_button_pressed()
	await frames(5)
	check(gm.current_lives == 3 and gm.current_score == 0 and gm.current_level == 2, "retry restarts the stage with full lives")

func _check_stage_clear() -> void:
	for stage in [1, 2, 3]:
		var game: Node = await open_stage(1) if stage == 1 else current_scene
		await launch()
		for brick in game.level.get_node("Bricks").get_children():
			if brick.breakable:
				brick.hit(9)
		await _open_chest(game)
		check(game.state == 2 and gm.current_level == stage, "stage %d ends when its last brick breaks" % stage)
		var result := game.get_node("StageResult")
		check(result.has_node("Board/NextButton"), "stage %d offers the right next step" % stage)
		if stage < 3:
			result._on_next_button_pressed()
			await frames(5)

## After a win the ball rests on the robot under a message, and then the chest drops in.
func _wait_for_chest(game: Node) -> void:
	await frames(5)
	while not game.ui._banner.visible: # The boss explodes first
		await physics_frame
	await launch()
	check(game.chest == null and not game.main_ball.launched
			and game.main_ball.global_position.is_equal_approx(game.player.get_ball_rest_position()),
			"the ball waits on the robot under '%s'" % game.ui._banner.text)
	while game.chest == null or game.state != 0:
		await physics_frame
	check(not game.ui._banner.visible and game.state == 0, "the chest drops in after the message")

## Hits the ball into the treasure chest and waits for the results
func _open_chest(game: Node) -> void:
	await _wait_for_chest(game)
	await launch()
	check(game.state == 4 and not game.has_node("StageResult"), "the ball is launched at the chest before the results")
	check(game.chest.health == 1, "the chest is closed until the ball hits it")
	await frames(60)
	check(game.chest.health == 0 and game._loot_left > 0, "the ball opens the chest and loot flies out")
	for i in 400:
		if not game._loot_out:
			break
		await physics_frame
	await frames(50)
	check(game._loot_in_air.values().all(func(left): return left == 0), "all the loot reaches the counters")
	check(game.chest._sprite.frame == Chest.EMPTY, "the chest is empty after the loot has flown out")

## The hit that launches the ball opens the chest, from any place and as soon as the chest has landed.
func _check_chest_aim() -> void:
	for case in [[150.0, "move_right", false], [490.0, "move_left", false], [490.0, "move_right", true]]:
		var game := await open_stage(1)
		await place_ball(game, Vector2(320, 200), Vector2.UP)
		for brick in game.level.get_node("Bricks").get_children():
			brick.hit(9)
		await _wait_for_chest(game)
		game.player.global_position.x = case[0]
		Input.action_press(case[1])
		Input.action_press("player_hit")
		await frames(2)
		while case[2] and not game.player.is_power_ready():
			await physics_frame
		Input.action_release("player_hit")
		await frames(70)
		Input.action_release(case[1])
		check(game.chest.health == 0 and game.swings == 0, "the first hit opens the chest, from x = %d%s" % [case[0], " with power" if case[2] else ""])
		Inventory.clear()

func _win(stage: int) -> Node:
	var game := await open_stage(stage)
	await launch()
	game._on_stage_won()
	await _wait_for_chest(game)
	return game

## Each world and each boss has a chest of its own, whose shape differs from the others also in black (rules G23, V15).
func _check_chest_kinds() -> void:
	var shapes := []
	for kind in Chest.KINDS:
		var sheet: Image = Chest.KINDS[kind]["texture"].get_image()
		var shape := PackedByteArray()
		for y in 64:
			for x in 72:
				shape.append(int(sheet.get_pixel(x, y).a > 0.0))
		shapes.append(shape)
		check(sheet.get_size() == Vector2i(432, 64), "the chest %s has 6 drawings" % kind)
	for a in shapes.size():
		for b in a:
			var gap := 0
			for i in shapes[a].size():
				gap += int(shapes[a][i] != shapes[b][i])
			check(gap > 60, "the chests %d and %d differ in shape (%d pixels)" % [a, b, gap])
	for stage in [1, 5]:
		var game := await _win(stage)
		check(game.chest.kind == ["scrapyard", "cooling_plant"][int(stage == 5)], "stage %d has the chest of its world" % stage)
		Inventory.clear()
		Items.clear()
	for boss in [["Boss", "crusher"], ["PipeSnake", "pipe_snake"]]:
		var node: Node = load("res://scenes/%s.tscn" % boss[0]).instantiate()
		check(node.chest_kind == boss[1], "%s leaves its own chest" % boss[0])
		node.free()

## It is heavy: it goes below its place, comes back up with a rattling lid, and ends exactly in its place.
func _check_chest_jiggle() -> void:
	var game := await _win(1)
	var chest: Node2D = game.chest
	var low := 0.0
	var high := 0.0
	var side := 0.0
	var rattled := false
	for i in 65:
		await physics_frame
		low = maxf(low, chest._shift.y)
		high = minf(high, chest._shift.y)
		side = maxf(side, absf(chest._shift.x))
		rattled = rattled or chest._sprite.frame == Chest.RATTLE
	check(low >= 6.0 and high <= -3.0 and side >= 2.0 and rattled, "the chest jiggles when it lands (%d down, %d up, %d aside)" % [low, high, side])
	check(chest._shift == Vector2.ZERO and chest._sprite.frame == Chest.CLOSED, "and then hangs still and closed")
	Inventory.clear()
	Items.clear()

## The ball comes back, full items say so, and a boss part comes after all the other loot.
func _check_chest_loot() -> void:
	_carry("explosive", 3)
	var game := await _win(1)
	check(game.chest_full.size() == 1 and game.chest_items.size() == 1, "the chest knows which items have no room")
	game.chest.hit()
	await frames(12)
	var plates := game.get_children().filter(func(node): return node is LootPlate)
	check(plates.size() == 2 and plates.any(func(plate): return plate._text.ends_with(": full")), "a full item says so on its plate")
	while game.chest._sprite.frame != Chest.EMPTY:
		await physics_frame
	check(game._loot_left > 1 and game._loot_out and get_nodes_in_group("chest_loot").all(func(node): return node.visible), "the chest is empty as soon as the last coin is out, while the loot still flies")
	await frames(40)
	check(not game.main_ball.launched and game.main_ball.global_position.is_equal_approx(game.player.get_ball_rest_position()), "the ball is back on the robot")
	Inventory.clear()
	Items.clear()
	game = await open_stage(1)
	await launch()
	gm.current_level = 4
	game._on_stage_won()
	await _wait_for_chest(game)
	game.chest.hit()
	while game._prizes.size() > 0 or not game._loot_out:
		await physics_frame
	check(game._loot_in_air["gold"] == 0 and game._loot_in_air["boss_part"] == 1, "the boss part comes after the coins")
	while game.state != 2:
		await physics_frame
	check(game._loot_in_air["boss_part"] == 0, "and then it counts")
	Inventory.clear()
	Items.clear()

## A press while the loot flies goes straight to the results, and nothing is lost.
func _check_chest_skip() -> void:
	var game := await _win(1)
	await launch()
	while not game.chest.is_open():
		await physics_frame
	check(game.state == 3, "the results wait for the loot")
	await frames(10)
	await tap("player_hit")
	check(game._loot_in_air.values().all(func(left): return left == 0) and game.ui._quick_slots._held.is_empty(), "a press brings all the loot at once")
	await frames(45)
	check(game.state == 2 and get_nodes_in_group("chest_loot").is_empty() and game.has_node("StageResult"), "and then come the results")
	check(Inventory.amount("gold") == 30 and Items.amount("explosive") == 1, "skipping loses nothing")
	await frames(150)
	check(current_scene == game, "the press does not leave the results")
	Inventory.clear()
	Items.clear()

## Drops the ball on the robot's body without swinging
func _strike_body(game: Node) -> void:
	await place_ball(game, game.player.global_position + Vector2(0, -80), Vector2.DOWN)
	await frames(25)

func _check_hearts() -> void:
	var game := await open_stage(1)
	var player: Node2D = game.player
	check(player.hearts == 2, "the robot starts with 2 hearts")
	await _strike_body(game)
	check(player.hearts == 1 and gm.current_lives == 3 and game.main_ball.direction.y < 0.0, "a ball on the body costs a heart and still bounces")
	await _strike_body(game)
	check(player.hearts == 1, "the robot is safe for a moment after a hit")
	await frames(30) # The ball must not be back by itself yet
	await _strike_body(game)
	check(gm.current_lives == 2 and game.state == 0 and player.hearts == 2, "losing both hearts costs a life and refills them")
	await frames(70)
	await place_ball(game, player.global_position + Vector2(0, -115), Vector2.DOWN)
	await tap("player_hit")
	await frames(30)
	check(game.swings == 1 and player.hearts == 2, "hitting the ball with the bat is safe")
	player.set_raging(true, 1.0)
	check(not player.take_hit(), "nothing hurts the robot during Rage")
	_give_item("armour", 2)
	game = await open_stage(1)
	check(game.player.hearts == 4, "brass plating gives 4 hearts")
	_equip()
	Inventory.clear()

## The eyes show the robot's mood (rule V47)
func _check_eyes() -> void:
	var game := await open_stage(1)
	var player: Node2D = game.player
	var visual: Node2D = player.get_node("RobotVisual")
	var eyes: Sprite2D = visual.get_node("Head/Eyes")
	var mood := visual.Mood as Dictionary
	check(eyes.frame == mood.CALM, "the eyes are calm at the start")
	await _hold_ball(game)
	await tap("player_hit")
	check(eyes.frame == mood.EFFORT, "a swing shows effort")
	while not visual.get_node("Arms").visible:
		await physics_frame
	await frames(5)
	check(eyes.frame == mood.EFFORT, "and still does when the arms no longer cover the face")
	await frames(30)
	check(eyes.frame == mood.CALM, "and then the eyes are calm again")
	player.take_hit()
	await frames(2)
	check(eyes.frame == mood.HURT, "a hit crosses the eyes")
	await frames(60)
	check(eyes.frame == mood.WORN_OUT, "the last heart looks worn out")
	player.set_raging(true, 1.0)
	await frames(2)
	var tint := visual.modulate * eyes.modulate
	check(eyes.frame == mood.RAGE and tint.is_equal_approx(Color.WHITE), "Rage lights the eyes in their own orange")
	player.set_raging(false)
	player.repair(1)
	await frames(2)
	check(eyes.frame == mood.CALM and eyes.modulate == Color.WHITE, "a repair calms them")
	game._lose_life()
	await frames(3)
	check(eyes.frame == mood.HURT, "a lost life hurts")
	await launch()
	game._on_stage_won()
	await frames(60)
	check(eyes.frame == mood.WIN, "a cleared stage makes the robot happy")
	game = await open_stage(1)
	await launch()
	gm.current_lives = 1
	game._lose_life()
	await frames(60)
	check(game.player.get_node("RobotVisual/Head/Eyes").frame == mood.WORN_OUT, "a lost game leaves the robot worn out")
	Inventory.clear() # The won stage gave its chest
	Items.clear()

## The robot faces the way it moves, and its bat stays in the same hand (rule R15)
func _check_facing() -> void:
	var game := await open_stage(1)
	var player: Node2D = game.player
	var visual: Node2D = player.get_node("RobotVisual")
	var body := ["Back", "Legs", "Core", "Head"].map(func(part): return visual.get_node(part))
	var faces := func(side: float) -> bool: return body.all(func(part): return part.flip_h == (side > 0.0))
	var hands := ["Arms/Left", "Arms/Right", "Held/Weapon", "Held/Fist"].map(func(part): return visual.get_node(part))
	var places := hands.map(func(part): return part.position)
	check(faces.call(player.aim), "the robot starts facing the side it aims at")
	await _hold_ball(game)
	while player._swing_effect.is_playing(): # The launch is a swing too
		await physics_frame
	for side in [-1.0, 1.0, -1.0]:
		var move := "move_right" if side > 0.0 else "move_left"
		Input.action_press(move)
		await frames(3)
		check(faces.call(side), "the robot turns to side %d when it moves there" % side)
		Input.action_release(move)
		await frames(40)
		check(faces.call(side), "and still faces it after it stops")
		check(hands.map(func(part): return part.position) == places and hands.all(func(part): return not part.flip_h), "the bat stays in the same hand")
	await tap("player_hit")
	check(player._swing_effect.is_playing(), "a swing to the left has started")
	Input.action_press("move_right")
	await frames(3)
	check(player._swing_effect.is_playing() and faces.call(-1.0), "the robot does not turn during a swing")
	while player._swing_effect.is_playing():
		await physics_frame
	await frames(2)
	check(faces.call(1.0), "and turns when the swing ends")
	Input.action_release("move_right")

## Nothing is drawn over the eyes (rule V59), and every armour has its own row in the robot's sheets
func _check_robot_sheets() -> void:
	var visual: Node2D = load("res://scenes/RobotVisual.tscn").instantiate()
	var head: Sprite2D = visual.get_node("Head")
	var eyes: Sprite2D = head.get_node("Eyes")
	check(visual.get_child(-1) == head and head.get_child(-1) == eyes, "the eyes are drawn over the head and the armour")
	var held: Node2D = visual.get_node("Held")
	check(held.get_index() > visual.get_node("Arms").get_index() and held.get_index() > visual.get_node("Core").get_index() \
			and held.get_node("Weapon").get_index() < held.get_node("Fist").get_index(), "the weapon is in front of the arm and the armour, and the fist closes over it")
	var picture := eyes.texture.get_image()
	var bare := 0 # Lit pixels without the dark outline that sets them off from the face
	for x in picture.get_width():
		for y in picture.get_height():
			if picture.get_pixel(x, y).get_luminance() > 0.2:
				for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var at: Vector2i = Vector2i(x, y) + side
					if not Rect2i(Vector2i.ZERO, picture.get_size()).has_point(at) or picture.get_pixelv(at).a == 0.0:
						bare += 1
	check(bare == 0, "and have a dark outline all the way round")
	for slot in ["head", "core", "legs"]:
		var sheet: Sprite2D = visual.get_node(slot.capitalize())
		check(sheet.vframes == parts.PARTS["armour"].size() + 1 and sheet.hframes == parts.PARTS[slot].size() \
				and sheet.texture.get_size() == Vector2(64 * sheet.hframes, 64 * sheet.vframes), "every %s fits every armour" % slot)
	visual.free()

func _check_materials() -> void:
	var game := await open_stage(3)
	await launch()
	var count := {100: 0, 150: 0, 200: 0, 250: 0, 500: 0}
	for brick in game.level.get_node("Bricks").get_children():
		if brick.breakable:
			count[brick.points] += 1
			brick.hit(9)
	await frames(3)
	var lives: int = gm.current_lives
	await _wait_for_chest(game)
	await place_ball(game, Vector2(480, 350), Vector2.DOWN)
	await frames(20)
	check(gm.current_lives == lives and game.state == 0, "losing the ball costs nothing once the chest is there")
	await launch()
	await tap("player_hit")
	check(game.state == 4, "the ball can be launched again at the chest")
	check(game.found["crystal"] == count[250] and game.found["scrap"] == count[100], "crystal clusters give crystal and nothing else (%d of %d)" % [game.found["crystal"], count[250]])
	check(game.found.get("brass", 0) == count[500], "every gearbox gives brass (%d of %d)" % [game.found.get("brass", 0), count[500]])
	check(Inventory.amount("brass") == game.found["brass"] + 3 and Inventory.amount("gold") == 50 + 5 * count[200], "the chest adds gold and material")
	Inventory.clear()
	game = await open_stage(1)
	await launch()
	for brick in game.level.get_node("Bricks").get_children().slice(0, 5):
		brick.hit(9)
	game._end_stage(false)
	await frames(3)
	check(game.found == {"scrap": 5}, "scrap bales give scrap and nothing else")
	check(Inventory.amount("scrap") == 5 and Inventory.amount("gold") == 0 and Inventory.stages_cleared == 0, "losing keeps the material but gives no chest")
	Inventory.clear()

## A save from before gearboxes always gave brass keeps its worth at the new prices.
func _check_old_brass() -> void:
	Inventory.amounts = {"scrap": 20, "brass": 4}
	Inventory._convert(2)
	check(Inventory.amounts == {"scrap": 20, "brass": 7}, "brass in an old save is raised to the new prices %s" % Inventory.amounts)
	Inventory._convert(3)
	check(Inventory.amount("brass") == 7, "but only once")
	Inventory.amounts = {}
	Inventory.crafted = {"weapon/1": 9}
	Inventory._convert(1)
	check(Inventory.crafted == {"weapon/3": 9} and Inventory.amounts.is_empty(), "the oldest saves still get their hammer back")
	Inventory.clear()

## Every blueprint gives fair layouts with the same loot (rules L2 to L10).
func _check_blueprints() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for stage in [1, 2, 3, 5, 6, 7]:
		var level: Node2D = load("res://scenes/levels/Level%d.tscn" % stage).instantiate()
		var made := []
		var unfair := []
		var used := {}
		for i in 60:
			var ores := Inventory.pick_ores(level, i % 2 == 0 or level.rare_chance == 1.0, rng)
			var next := LevelMaker.make(level, made.slice(-2), rng, ores)
			if next.is_empty():
				unfair.append("none made")
				continue
			unfair.append_array(LevelMaker.find_problems(next["layout"], level, level.recipe.merged(ores)))
			var bricks := LevelMaker.read(next["layout"]).values().map(func(letter): return letter.to_upper())
			var tiers := [level.common, level.medium, level.rare].map(func(letter): return bricks.count(letter))
			if tiers[0] <= tiers[1] or tiers[1] < tiers[2]:
				unfair.append("tiers %s" % [tiers])
			if made and next["blueprint"] == made[-1]["blueprint"]:
				unfair.append("blueprint %d twice" % next["blueprint"])
			for old in made.slice(-2):
				if LevelMaker.get_difference(next["layout"], old["layout"]) < LevelMaker.LEAST_CHANGE:
					unfair.append("too similar")
			made.append(next)
			used[next["blueprint"]] = true
		check(unfair.is_empty(), "60 new layouts of stage %d are fair and different %s" % [stage, unfair])
		check(used.size() == level.blueprints.size() and used.size() >= 3, "and use all of its %d blueprints" % level.blueprints.size())
		level.free()
	var level: Node2D = load("res://scenes/levels/Level2.tscn").instantiate()
	check("no way up" in LevelMaker.find_problems("BBBBBBBBBBBB", level, {}), "a full row leaves no way up")
	check(not "no way up" in LevelMaker.find_problems("BBBBBCCBBBBB", level, {}), "but the ball goes through coins")
	check("a brick is closed in" in LevelMaker.find_problems("SB..........\nBS..........\nS...........", level, {}), "solids can close in a brick")
	level.free()

## Rare ore is not in every run, and nobody can roll it by leaving the stage or stay without it for long (rules L3 and L13).
func _check_ore_luck() -> void:
	Inventory.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for stage in [1, 2, 3, 5, 6, 7]:
		var level: Node2D = load("res://scenes/levels/Level%d.tscn" % stage).instantiate()
		Inventory.stages_cleared = 8
		var with_rare := 0
		var streak := 0
		var longest := 0
		var amounts := {}
		for i in 1000:
			var ores := Inventory.roll_ores(stage, level, rng)
			amounts[ores] = true
			streak = 0 if ores.has(level.rare) else streak + 1
			longest = maxi(longest, streak)
			with_rare += int(ores.has(level.rare))
			Inventory.use_ores(stage, level.rare, false)
			Inventory.use_ores(stage, level.rare, true)
		print("     stage %d has %s in %d of 1000 runs, longest wait %d" % [stage, level.rare, with_rare, longest])
		check(longest == ceili(1.0 / level.rare_chance - 0.001) - 1 and amounts.size() >= 3, "the rare ore of stage %d never stays away longer than it should, and amounts change (%d)" % [stage, longest])
		Inventory.clear()
		level.free()
	var level: Node2D = load("res://scenes/levels/Level2.tscn").instantiate()
	Inventory.stages_cleared = 1
	Inventory.dry_runs[2] = 9
	check(not Inventory.roll_ores(2, level, rng).has("A"), "no brass in stage 2 before stage 3 is open")
	Inventory.stages_cleared = 2
	Inventory.use_ores(2, "A", true)
	Inventory.dry_runs[2] = 0
	Inventory.next_ores[2] = {"P": 8}
	Inventory.use_ores(2, "A", false)
	check(Inventory.roll_ores(2, level, rng) == {"P": 8}, "leaving a stage without brass does not roll again")
	Inventory.next_ores[2] = {"P": 6, "A": 4}
	Inventory.use_ores(2, "A", false)
	check(not Inventory.next_ores.has(2), "brass that was launched at is used up")
	level.free()
	LevelMaker.varied = true
	Inventory.clear()
	Inventory.stages_cleared = 8
	Inventory.next_ores[2] = {"P": 6, "A": 4}
	var game := await open_stage(2)
	check(_find_bricks(game, 500).size() == 4 and _find_bricks(game, 250).size() == 6, "the game builds what was rolled")
	Inventory.next_ores[2] = {"P": 10}
	game = await open_stage(2)
	await launch()
	check(Inventory.next_ores.has(2) and Inventory.dry_runs.is_empty(), "a run without brass counts once it is over")
	game._end_stage(false)
	check(not Inventory.next_ores.has(2) and Inventory.dry_runs[2] == 1, "also when it is lost")
	LevelMaker.varied = false
	Inventory.clear()

## A stage teaches its lesson with one layout, and changes from the second try on (rules L7, L8 and L12).
func _check_varied_layouts() -> void:
	Inventory.clear()
	LevelMaker.varied = true
	var game := await open_stage(2)
	var first: String = game.level.layout
	game = await open_stage(2)
	check(game.level.layout == first, "a stage keeps its first layout until the first launch")
	await place_ball(game, Vector2(320, 300), Vector2.UP)
	check(Inventory.layouts[2].size() == 1, "the launch counts as a try")
	game = await open_stage(2)
	var second: String = game.level.layout
	check(second != first and game.level.bricks_left == LevelMaker.read(second).values().filter(func(letter): return letter != "S").size(), "the second try has a new layout")
	await place_ball(game, Vector2(320, 300), Vector2.UP)
	game._on_ball_lost(game.main_ball)
	await frames(30)
	await launch()
	check(game.level.layout == second and Inventory.layouts[2].size() == 2, "a lost ball does not change it")
	Inventory.clear()
	Inventory.stages_cleared = 8
	game = await open_stage(1)
	check(Inventory.layouts.is_empty() and game._blueprint >= 0, "a stage cleared in an old save changes at once")
	game = await open_stage(4)
	check(game._blueprint == -1, "a boss stage never changes")
	LevelMaker.varied = false
	Inventory.clear()

## Every brick fills its block, so the player sees where the ball bounces, and neighbours of a type look different.
func _check_brick_blocks() -> void:
	for stage in [1, 2, 3, 5, 6, 7]:
		var game := await open_stage(stage)
		var holes := []
		var repeats := 0
		var bricks: Array = game.level.get_node("Bricks").get_children()
		for brick in bricks:
			var sprite: Sprite2D = brick.get_node("Sprite2D")
			var size: Vector2 = brick.get_node("CollisionShape2D").shape.size
			var image := sprite.texture.get_image()
			if sprite.get_rect().size != size:
				holes.append("size of %s" % brick.name)
			for y in range(1, image.get_height() - 1):
				for x in range(1, image.get_width() - 1):
					var corner: bool = x % int(size.x) in [0, int(size.x) - 1] and y % int(size.y) in [0, int(size.y) - 1]
					if image.get_pixel(x, y).a < 1.0 and not corner and not brick.scene_file_path in holes:
						holes.append(brick.scene_file_path)
					# The black edge goes all the way round, so masonry inside never blurs where a brick ends
					var edge: bool = x % int(size.x) in [0, int(size.x) - 1] or y % int(size.y) in [0, int(size.y) - 1]
					if edge and not corner and image.get_pixel(x, y).to_html(false) != "0c0810" and not brick.scene_file_path in holes:
						holes.append(brick.scene_file_path)
			for other in bricks:
				var way: Vector2 = (other.position - brick.position).abs()
				if other.scene_file_path == brick.scene_file_path and other.get_node("Sprite2D").frame_coords.y == sprite.frame_coords.y and way.length() in [16.0, 32.0] and (way.x == 0.0 or way.y == 0.0) and way != Vector2(0, 32):
					repeats += 1
		check(holes.is_empty(), "every brick of stage %d fills the block the ball hits %s" % [stage, holes])
		check(repeats == 0, "no two neighbours of a type look the same in stage %d (%d)" % [stage, repeats])

## A brick shows what it drops (rule B9): it has the colours of its item and breaks into pieces of it.
func _check_brick_identity() -> void:
	var game := await open_stage(3)
	for points in [250, 500, 200]:
		var brick: Node = _find_bricks(game, points)[0]
		var item := MaterialBar.icon(brick.drop)
		var item_colors := _get_colors(item.atlas.get_image().get_region(item.region))
		var brick_colors := _get_colors(brick.get_node("Sprite2D").texture.get_image())
		check(item_colors.all(func(color): return color in brick_colors), "the brick with %s has every colour of the item" % brick.drop)
		var texture: Texture2D = game.DEBRIS[brick.drop]["texture"]
		brick.hit(9)
		check(game.level.get_children().any(func(node): return node is CPUParticles2D and node.texture == texture), "and breaks into pieces of it")
	game = await open_stage(5)
	for look in ["_sprite", "_bare_texture"]:
		var copper: Node = _find_bricks(game, 250).filter(func(brick): return brick.frosted == (look == "_bare_texture"))[0]
		var item := MaterialBar.icon("copper")
		var colors := _get_colors((copper._bare_texture if copper.frosted else copper._sprite.texture).get_image())
		check(copper.drop == "copper" and _get_colors(item.atlas.get_image().get_region(item.region)).all(func(color): return color in colors), "copper pipes have every colour of copper")
	_equip()
	Inventory.clear()

func _get_colors(image: Image) -> Array:
	var colors := []
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a > 0.0 and not color.to_html(false) in colors:
				colors.append(color.to_html(false))
	return colors

func _check_crafting() -> void:
	# What a player can pay for after clearing each stage once, with everything saved up
	var expected := {
		1: ["weapon/1", "armour/1"],
		2: ["weapon/1", "armour/1", "head/1", "head/2", "arms/1", "arms/2", "legs/1", "legs/2", "back/1"],
	}
	for stage in [1, 2, 3]:
		var game := await open_stage(stage)
		check(not parts.can_craft_new() or stage > 1, "nothing can be crafted before stage 1")
		await launch()
		for brick in game.level.get_node("Bricks").get_children():
			if brick.breakable:
				brick.hit(9)
		await frames(3)
		var payable := []
		var total := 0
		for slot in parts.SLOTS:
			for index in range(1, parts.PARTS[slot].size()):
				total += 1
				if parts.can_craft(slot, index):
					payable.append("%s/%d" % [slot, index])
		if stage == 3:
			check(payable.size() == total - 6 and ["weapon/3", "armour/2", "weapon/4", "weapon/5", "armour/3", "core/3"].all(func(part): return part not in payable), "the hammer and the brass plating take more than one pass, like the boss's and World 2's gear (%d of %d), with %s" % [payable.size(), total, Inventory.amounts])
		else:
			check(payable == expected[stage], "after stage %d the player can craft %s, with %s" % [stage, payable, Inventory.amounts])
		if stage == 1:
			var before: Dictionary = Inventory.amounts.duplicate()
			parts.craft("weapon", 1)
			check(not parts.can_craft("armour", 1), "stage 1 pays for the spiked bat or the plating, not both")
			Inventory.amounts = before
			Inventory.crafted.clear()
			_equip()
	check(parts.craft("weapon", 2) and parts.craft("armour", 1) and parts.craft("head", 1), "one pass pays for the blade, scrap plating and visor, leaving %s" % Inventory.amounts)
	_equip()
	Inventory.clear()
	gm.open_workshop("weapon/0")
	await frames(5)
	var held: Sprite2D = current_scene.get_node("RobotVisual/Held/Weapon")
	check(held.visible and held.frame == 0 and current_scene.get_node("ActionButton").text == "EQUIPPED", "the robot in the workshop holds its weapon")
	await _press_key(KEY_D)
	check(held.frame == 1, "the robot holds the weapon the player is looking at")
	await _press_key(KEY_ENTER)
	check(parts.equipped["weapon"] == 0 and _focused() == "Card1", "crafting needs enough materials")
	Inventory.amounts = {"scrap": 40, "gold": 25}
	current_scene._refresh()
	await _press_key(KEY_ENTER)
	check(parts.equipped["weapon"] == 0 and _focused() == "ActionButton", "accept on a card with a price only leads to its button (rule U12)")
	await _press_key(KEY_ENTER)
	check(parts.equipped["weapon"] == 1 and Inventory.amount("scrap") == 5 and Inventory.amount("gold") == 0, "crafting pays the cost and equips the weapon")
	check(current_scene.details["wear"] == 1.0 and current_scene.details["act"] == "more" and _focused() == "Card1", "a crafted weapon starts with all its hits")
	Inventory.crafted["weapon/1"] = 10
	current_scene._refresh()
	check(current_scene.details["wear"] == 0.2 and current_scene.details["act"] == "repair", "a worn weapon shows the hits it has left and offers a repair")
	Inventory.crafted["weapon/1"] = 0
	parts.hold_first_weapon()
	Inventory.amounts = {"scrap": 1, "gold": 5}
	current_scene._refresh()
	check(current_scene.details["note"] == "You need 7 more scrap" and current_scene.get_node("ActionButton").disabled, "a repair says what is missing (%s)" % current_scene.details["note"])
	Inventory.amounts = {"scrap": 8, "gold": 5}
	current_scene._refresh()
	await _press_key(KEY_ENTER)
	await _press_key(KEY_ENTER)
	check(parts.equipped["weapon"] == 1 and parts.get_uses("weapon", 1) == 50 and Inventory.amount("scrap") == 0, "repairing costs less than a new one and equips it")
	check(not parts.can_craft("weapon", 1), "a weapon like new cannot be repaired")
	await _press_key(KEY_D)
	check(parts.equipped["weapon"] == 1, "looking at an item does not equip it")
	_equip()
	Inventory.clear()

func _check_weapons() -> void:
	_give_item("weapon", 3)
	var game := await open_stage(1)
	check(is_equal_approx(game.player._hit_cooldown, 0.7), "the hammer is slower to swing again")
	await place_ball(game, Vector2(480, 200), Vector2.UP)
	await frames(3) # Let the swing area notice that the ball moved away
	await tap("player_hit")
	check(game.player._cooldown_left > 0.6, "a swing that misses costs the full delay")
	await frames(45)
	await place_ball(game, game.player.global_position + Vector2(0, -115), Vector2.DOWN)
	await tap("player_hit")
	while game.swings == 0:
		await physics_frame
	check(game.player._cooldown_left <= 0.28 + 0.001, "a swing that hits is ready again much sooner")
	game = await open_stage(1)
	Inventory.crafted["weapon/3"] = 2 # The launch takes one
	await place_ball(game, game.player.global_position + Vector2(0, -115), Vector2.DOWN)
	await tap("player_hit")
	while game.swings == 0:
		await physics_frame
	check(game.main_ball.swing_damage == 2 and game.main_ball.boss_damage == 3, "the hammer makes the ball stronger")
	await frames(2)
	check(parts.equipped["weapon"] == 0 and game.player._hit_cooldown == 0.5, "a worn out weapon breaks and the bat takes over")
	check(parts.is_owned("weapon", 3) and not parts.is_ready("weapon", 3), "a broken weapon is kept, to be repaired")
	_equip()
	Inventory.clear()

## Sends a ball hit by a weapon up at one brick. Returns how many times it had to hit the brick to
## break it, or 0 if it went straight through.
func _count_hits(weapon: int, points: int, pierce := false) -> int:
	_equip()
	_give_item("weapon", weapon)
	var game := await open_stage(2 if points == 150 else 3 if points == 500 else 1)
	var player: Node2D = game.player
	var ball := await place_ball(game, player.global_position + Vector2(0, -115), Vector2.DOWN)
	await frames(6) # Late enough not to be a parry
	while player._time_in_reach.is_empty():
		await physics_frame
	await frames(5)
	await tap("player_hit")
	while game.swings == 0 or not ball.is_physics_processing():
		await physics_frame
	ball.piercing = pierce
	var bricks: Array = game.level.get_node("Bricks").get_children()
	var target: Node2D = bricks.filter(func(brick): return brick.points == points and brick.breakable)[0]
	for brick in bricks: # The target is alone, except for one that keeps the stage going
		if brick != target and brick != bricks[-1]:
			brick.free()
	var hits := 0
	while is_instance_valid(target) and target.health > 0 and hits < 9:
		ball.global_position = target.global_position + Vector2(0, 24)
		ball._set_direction(Vector2.UP)
		var health: int = target.health
		while is_instance_valid(target) and target.health == health:
			await physics_frame
		hits += 1
	return 0 if hits == 1 and ball.direction.y < 0.0 else hits

func _check_brick_power() -> void:
	# Hits for a red, purple and golden brick, a bomb and a coin block. 0 is straight through.
	var expected := [[1, 2, 3, 1, 0], [0, 2, 3, 1, 0], [0, 2, 3, 1, 0], [0, 1, 2, 1, 0], [0, 0, 3, 1, 0], [0, 2, 3, 1, 0]]
	for weapon in 6:
		var hits := []
		for points in [100, 250, 500, 150, 200]:
			hits.append(await _count_hits(weapon, points))
		check(hits == expected[weapon], "%s: hits to break each brick %s" % [parts.PARTS["weapon"][weapon]["name"], hits])
	var through := []
	for points in [100, 250, 500, 150, 200]:
		through.append(await _count_hits(0, points, true))
	check(through == [0, 0, 0, 0, 0], "the Pierce special still goes through every brick, even with the starting bat")
	_give_item("weapon", 3)
	var game := await open_stage(1)
	await place_ball(game, game.player.global_position + Vector2(0, -115), Vector2.DOWN)
	await tap("player_hit")
	while game.swings == 0:
		await physics_frame
	parts.hold_weapon(-1)
	check(game.main_ball.brick_power == 1, "the ball keeps the power of the weapon that hit it")
	await frames(20)
	await _strike_body(game)
	check(game.main_ball.brick_power == 0, "and loses it when it strikes the robot's body")
	Inventory.clear() # The bricks broken above gave materials
	game = await open_stage(1)
	var coin: Node2D = _find_bricks(game, 200)[0]
	for brick in game.level.get_node("Bricks").get_children():
		if brick != coin and brick.position.x == coin.position.x:
			brick.free()
	var ball := await place_ball(game, coin.global_position + Vector2(0, 24), Vector2.UP)
	while is_instance_valid(coin):
		await physics_frame
	await frames(2)
	check(ball.direction.y < 0.0 and Inventory.amount("gold") == 5, "a ball no weapon has hit goes through a coin block too, which pays its 5 gold once (%s, %s)" % [ball.direction, Inventory.amounts])
	_equip()
	Inventory.clear()

func _check_loadout() -> void:
	# A save from before several weapons: its worn hammer and blade are carried, hammer first
	Inventory.crafted = {"weapon/2": 30, "weapon/3": 12, "armour/1": -1}
	parts.equipped["weapon"] = 3
	parts._load_loadout([])
	check(parts.loadout == ["weapon/3", "weapon/2", ""] and parts.equipped["weapon"] == 3 and Inventory.crafted["weapon/3"] == 12, "an old save carries its weapons, as worn as they were")
	parts._load_loadout(["weapon/2", "weapon/2", "weapon/1"])
	check(parts.loadout == ["weapon/2", "", ""], "a weapon is carried once, and one the player does not own is left out")
	_equip()
	Inventory.clear()
	_unlock_slots(3)
	Inventory.amounts = {"scrap": 200, "gold": 200}
	for i in 3:
		check(parts.craft_weapon(parts.get_new_copy(1), 0), "spiked bat %d can be crafted" % (i + 1))
	check(parts.loadout == ["weapon/1/3", "weapon/1", "weapon/1/2"], "a new weapon moves the one it replaces to a free place %s" % [parts.loadout])
	check(parts.get_new_copy(1) == "", "three of a kind is the most")
	check(parts.get_offer(0, 1) == {"key": "weapon/1/3", "act": ""} and parts.get_offer(0, 0) == {"key": "", "act": "equip"}, "with the most of a kind there is nothing left to make")
	parts.carry_weapon(0, "")
	parts.loadout[2] = ""
	check(parts.get_offer(0, 1) == {"key": "weapon/1/2", "act": "equip"}, "a place offers one that is not carried in another %s" % [parts.get_offer(0, 1)])
	Inventory.crafted["weapon/1/2"] = 0
	check(parts.get_offer(0, 1) == {"key": "weapon/1/3", "act": "equip"}, "and the one with the most hits left")
	Inventory.crafted["weapon/1/2"] = 50
	parts.loadout.assign(["weapon/1/3", "weapon/1", "weapon/1/2"])
	Skills.clear()
	parts.equip("back", 0)
	check(parts.get_usable_places() == [0] and parts.get_offer(0, 1)["act"] == "", "without the extra slots, their weapons can go in the one that is left")
	Inventory.amounts = {"scrap": 200, "crystal": 50, "brass": 26, "gold": 200}
	parts.craft_weapon("weapon/3", 0)
	check(parts.loadout == ["weapon/3", "weapon/1", "weapon/1/2"] and parts.get_offer(0, 1)["act"] == "equip", "with one slot, a new weapon puts the other one away and it can be picked again")
	Inventory.crafted["weapon/3"] = 1
	check(parts.wear_weapon() and parts.get_held() == "", "with one slot, the starting bat takes over from a broken weapon")
	_equip()
	Inventory.clear()

func _check_slots() -> void:
	check(parts.get_slot_count() == 1, "the robot starts with one weapon slot")
	Inventory.crafted = {"weapon/1": 50, "weapon/3": 50}
	parts.carry_weapon(0, "weapon/1")
	parts.carry_weapon(1, "weapon/3")
	var game := await open_stage(1)
	await tap("weapon_next")
	await tap("weapon_2")
	check(parts.get_held() == "weapon/1" and not "Swap" in game.ui.prompt_label.text, "with one slot there is nothing to swap")
	Skills.add_xp(Skills.xp_for(2), 4)
	check(Skills.learn("weapons", 0) and parts.get_slot_count() == 2, "a skill adds the second slot")
	game = await open_stage(1)
	check("Swap" in game.ui.prompt_label.text, "the launch message says how to swap")
	await tap("weapon_next")
	check(parts.get_held() == "weapon/3", "and the second weapon can be used")
	Inventory.amounts = {"scrap": 15, "crystal": 8, "gold": 25}
	gm.open_workshop()
	await frames(5)
	var third: Card = current_scene.get_node("Weapon3Button")
	check(third.state == Card.State.LOCKED, "the workshop shows a slot the player does not have as locked")
	third.grab_focus()
	await frames(2)
	check(current_scene._cards.is_empty() and "rack" in current_scene.details["note"], "and says how to get it (%s)" % current_scene.details["note"])
	current_scene.get_node("RackButton").grab_focus()
	await _press_key(KEY_ENTER)
	await _press_key(KEY_D)
	await _press_key(KEY_ENTER)
	await _press_key(KEY_ENTER)
	check(parts.get_slot_count() == 3 and third.state == Card.State.YOURS, "crafting the weapon rack adds the third slot")
	await _press_key(KEY_A)
	await _press_key(KEY_ENTER)
	check(parts.get_slot_count() == 2 and third.state == Card.State.LOCKED, "taking the rack off removes it")
	_equip()
	Skills.clear()
	Inventory.clear()

func _check_swapping() -> void:
	_carry_weapons([1, 1, 3])
	var game := await open_stage(1)
	var player: Node2D = game.player
	check(parts.in_hand == 0 and parts.get_held() == "weapon/1", "a stage starts with the first weapon")
	await tap("weapon_next")
	await frames(1)
	var held: Sprite2D = player.get_node("RobotVisual/Held/Weapon")
	check(held.is_visible_in_tree() and held.frame == 1, "the robot holds its weapon in a stage")
	check(parts.get_held() == "weapon/1/2", "next goes to the second weapon")
	await _press_pad(JOY_BUTTON_DPAD_RIGHT)
	check(parts.get_held() == "weapon/3" and is_equal_approx(player._hit_cooldown, 0.7), "right on the D-pad goes on to the hammer, with its own speed")
	await _press_pad(JOY_BUTTON_DPAD_RIGHT)
	check(parts.in_hand == 0, "after the last weapon comes the first")
	await _press_pad(JOY_BUTTON_DPAD_LEFT)
	check(parts.in_hand == 2, "left on the D-pad goes back")
	await _press_key(KEY_UP)
	await frames(2)
	check(parts.in_hand == 0, "the up arrow is next")
	await _press_key(KEY_DOWN)
	await frames(2)
	check(parts.in_hand == 2, "the down arrow is previous")
	await _press_key(KEY_2)
	await frames(2)
	check(parts.in_hand == 1, "a number picks its weapon")
	var at: float = player.global_position.x
	check(is_equal_approx(at, 320.0), "swapping does not move the robot (%.0f)" % at)

	# Each copy wears on its own, and a swing keeps the weapon it started with
	await place_ball(game, player.global_position + Vector2(0, -115), Vector2.DOWN)
	await tap("player_hit")
	await tap("weapon_next")
	check(parts.in_hand == 1, "a swap waits for the swing to end")
	check(not held.is_visible_in_tree() and player._swing_effect.visible, "the swing takes the place of the weapon at rest")
	while game.swings == 0:
		await physics_frame
	await frames(30)
	check(parts.in_hand == 2, "and then happens")
	check(game.main_ball.swing_damage == 1 and game.main_ball.boss_damage == 2, "the ball keeps the damage of the weapon that hit it")
	check(Inventory.crafted == {"weapon/1": 50, "weapon/1/2": 48, "weapon/3": 50}, "only the weapon that launched and hit wears %s" % Inventory.crafted)

	# A swap does not end the wait after a miss
	await place_ball(game, Vector2(480, 200), Vector2.UP)
	await frames(40)
	await tap("player_hit")
	await frames(10)
	await tap("weapon_next")
	check(parts.in_hand == 0 and player._cooldown_left > 0.3, "a swap does not cut the hammer's wait short (%.2f)" % player._cooldown_left)

	# Breaking
	Inventory.crafted["weapon/1"] = 1
	parts.wear_weapon()
	check(parts.in_hand == 1, "when a weapon breaks the next one takes over")
	await tap("weapon_previous")
	check(parts.in_hand == 2, "a broken weapon is skipped")
	await tap("weapon_1")
	check(parts.in_hand == 2, "and cannot be picked")
	Inventory.crafted["weapon/3"] = 1
	parts.wear_weapon()
	Inventory.crafted["weapon/1/2"] = 1
	parts.wear_weapon()
	check(parts.get_held() == "" and parts.equipped["weapon"] == 0, "with all three broken, the starting bat takes over")
	await tap("weapon_next")
	check(parts.get_held() == "", "and there is nothing to swap to")
	game.ui.update_weapon()
	await frames(2)
	game = await open_stage(1)
	check(parts.get_held() == "", "the next stage starts with the starting bat too")

	_equip()
	Inventory.clear()
	_unlock_slots(2)
	_carry_weapons([2, 0])
	check(parts.get_usable_places() == [0, 1], "a free place holds the starting bat, once")
	_carry("patch", 1)
	_carry("saw", 1)
	game = await open_stage(1)
	await _press_pad(JOY_BUTTON_DPAD_DOWN)
	check(game.loaded.get("id") == "saw", "down on the D-pad loads the special ball")
	await launch()
	game.player.take_hit()
	await _press_pad(JOY_BUTTON_DPAD_UP)
	check(game.player.hearts == 2, "up on the D-pad uses the repair kit")
	_equip()
	Skills.clear()
	Items.clear()
	Inventory.clear()

func _check_weapon_rows() -> void:
	_unlock_slots(3)
	Inventory.amounts = {"scrap": 78, "gold": 55}
	gm.open_workshop("weapon/1")
	await frames(5)
	await _press_key(KEY_ENTER)
	await _press_key(KEY_ENTER)
	current_scene.get_node("Weapon2Button").grab_focus()
	await _press_key(KEY_ENTER)
	await _press_key(KEY_D)
	check(current_scene.get_node("ActionButton").text == "ONE MORE", "the second slot offers one more of the same")
	await _press_key(KEY_ENTER)
	await _press_key(KEY_ENTER)
	check(parts.loadout == ["weapon/1", "weapon/1/2", ""] and Inventory.amounts == {"scrap": 8, "gold": 5}, "crafting it pays the full price and carries both")
	Inventory.crafted["weapon/1/2"] = 0
	current_scene._refresh()
	check(current_scene.details["wear"] == 0.0 and current_scene.get_node("WeaponButton").wear == 1.0 and current_scene.details["count"] == 2, "each slot shows its own hits left")
	await _press_key(KEY_ENTER)
	await _press_key(KEY_ENTER)
	check(Inventory.crafted == {"weapon/1": 50, "weapon/1/2": 50} and Inventory.amounts == {"scrap": 0, "gold": 0}, "a repair fixes the weapon of that slot")
	await _press_key(KEY_A)
	await _press_key(KEY_ENTER)
	check(parts.loadout == ["weapon/1", "", ""], "the first card puts the starting bat back")
	await _press_key(KEY_ESCAPE)
	await frames(5)
	_equip()
	Skills.clear()
	Inventory.clear()

func _check_unlocking() -> void:
	check(Inventory.is_unlocked(1) and not Inventory.is_unlocked(2), "only stage 1 is open at first")
	Inventory.open_chest(1)
	Inventory.open_chest(3)
	Inventory.open_chest(1)
	check(Inventory.is_unlocked(4), "clearing stage 3 opens the boss, and replaying stage 1 keeps it open")
	Inventory.clear()

## The first piece of a material unlocks what is made from it, and the game says so (G19, G20)
func _check_unlock_news() -> void:
	for slot in parts.SLOTS + Items.SLOTS:
		for key in parts._get_priced_keys(slot):
			var cost: Dictionary = parts.get_unlock_part(key)["cost"]
			check(cost.keys().all(func(material): return Inventory.FOUND_IN.has(material)), "%s says where to find its materials" % key)
	Inventory.clear()
	Items.clear()
	_equip()
	gm.go_to_main_menu()
	await frames(5)
	gm.open_workshop("weapon/1")
	await frames(5)
	check(current_scene.details["note"] == "Find scrap in stage 1" and current_scene.details["state"] == Card.State.LOCKED, "a locked weapon says what to find (%s)" % current_scene.details["note"])
	check(not current_scene.get_node("WeaponButton").is_new and current_scene.get_node("TabBar").get_tag(1) == "", "nothing is new before the first material")
	Inventory.amounts = {"scrap": 3, "gold": 3}
	parts.find_unlocks()
	Inventory.unlocked = {"weapon/1": true, "armour/1": true, "ball/explosive": true, "repair/patch": true}
	var game := await open_stage(2)
	await launch()
	game._pick_up("scrap", Vector2(300, 200))
	check(game.ui._unlock == null, "a material the player knows is no news")
	game._pick_up("crystal", Vector2(300, 200))
	check(is_instance_valid(game.ui._unlock) and game.ui._unlock._key == "weapon/2", "the first crystal tells of a new weapon during the stage")
	game._end_stage(false)
	var result := game.get_node("StageResult")
	check(result._news._key == "weapon/2" and not result.get_node("Board").visible, "a lost stage shows the new weapon before the results")
	await send_action("ui_cancel")
	check(is_instance_valid(result._news), "a button held from playing does not close it")
	await frames(30)
	await _press_key(KEY_ESCAPE)
	await frames(3)
	check(result.get_node("Board").visible and _focused() == "RetryButton", "closing it shows the results (%s)" % _focused())
	check(result.get_node("Board/WorkshopButton/Tag").get_meta("text") == "NEW", "the workshop button says there is something new")
	gm.go_to_stage_select()
	await frames(5)
	check(current_scene.get_node("TabBar").get_tag(1) == "NEW", "so does the tab of the stages")
	gm.open_workshop("weapon/2")
	await frames(5)
	check(_focused() == "Card2" and current_scene.details["key"] == "weapon/2" and current_scene.details["is_new"], "the workshop opens at the new weapon")
	check(not current_scene.get_node("WeaponButton").is_new and current_scene.get_node("HeadButton").is_new, "a slot is marked as new until the player has looked")
	Inventory.unlocked = {}
	parts._skip_old_news()
	check(not parts.has_news() and Inventory.unlocked["weapon/2"], "an old save has no old news")
	Inventory.pay({"crystal": 1})
	check(Inventory.has_found("crystal"), "spending the last crystal locks nothing")
	Inventory.clear()
	Items.clear()

## Rules X15 and X16: an alarm comes first, and the boss hides until the launch
func _check_boss_entrance() -> void:
	for number in gm.BOSS_STAGES:
		var game := await open_stage(number, false)
		var boss: Node2D = game.level.boss
		var warning: Control = game.ui.warning
		var place: float = game.player.position.x
		_carry("thermal", 1)
		for action in ["player_hit", "use_ball", "weapon_next", "special_attack"]:
			await tap(action)
		Input.action_press("move_right")
		await frames(10)
		Input.action_release("move_right")
		check(warning.visible and game.state == 0 and not game.main_ball.launched and game.loaded.is_empty() and game.player.position.x == place, "no button cuts the warning short or does anything during it")
		check(warning.visible and not game.ui.prompt_label.visible, "stage %d starts with a warning and nothing else to read" % number)
		await create_timer(warning.flashes * warning.flash_time + 0.1).timeout
		check(not warning.visible and game.ui.prompt_label.visible, "then it says how to launch")
		check(game.ui.prompt_label.get_rect().end.y < game.main_ball.global_position.y - 9.0, "above the ball (%.0f)" % game.ui.prompt_label.get_rect().end.y)
		await frames(120)
		check(not boss.has_arrived(), "the boss stays hidden before the launch")
		if number == 4:
			check(boss._sprite.region_rect.size.y < 64.0, "only the Crusher's jaw shows")
		else:
			check(boss.pieces.all(func(piece): return boss.get_places(piece.start, 30.0).is_empty() or piece == boss.pieces[0]), "only the snake's head shows")
		await launch()
		var count := 0
		while not boss.has_arrived() and count < 200:
			count += 1
			await physics_frame
		check(count < 75, "it is in the room %.2f seconds after the launch" % (count / 60.0))
		check(boss.health == boss.max_health and game.main_ball.global_position.y > 90.0, "before the ball can reach it (%.0f)" % game.main_ball.global_position.y)
		# Losing a ball does not send it back, and does not sound the alarm again
		game._lose_life()
		await frames(5)
		check(boss.has_arrived() and not warning.visible and game.state == 0, "after a lost ball it stays")
	Items.clear()
	_equip()
	for number in [1, 5]:
		var plain := await open_stage(number, false)
		check(not plain.player.locked, "stage %d can be played at once" % number)
		check(not plain.ui.warning.visible, "stage %d has no warning" % number)

func _check_boss() -> void:
	var game := await open_stage(4)
	var boss: Node2D = game.level.boss
	var start := boss.position.x
	await frames(30)
	check(boss.position.x == start, "the boss waits for the launch")
	await place_ball(game, Vector2(boss.position.x, 145), Vector2.UP)
	await frames(10)
	check(boss.health == boss.max_health - 1, "a ball deals 1 damage to the boss")
	check(boss.position.x != start, "the boss moves")
	boss._safe_time_left = 0.0
	game.main_ball.piercing = true
	game.main_ball.swing_damage = 2
	game.main_ball.boss_damage = 2
	game.main_ball.global_position = Vector2(boss.position.x, 145)
	game.main_ball._set_direction(Vector2.UP)
	await frames(10)
	check(boss.health == boss.max_health - 9, "Pierce doubles the damage to the boss and does not go through it (%d)" % (boss.max_health - boss.health))
	game.main_ball.piercing = false
	var bricks: Array = game.level.get_node("Bricks").get_children()
	for brick in bricks:
		brick.hit(9)
	await frames(3)
	check(game.state == 1, "breaking every brick does not end the boss fight")
	game.main_ball.global_position = Vector2(490, 200)
	game.main_ball._set_direction(Vector2.UP)
	boss._drop_junk()
	for i in 110:
		game.main_ball.global_position = Vector2(490, 200)
		await physics_frame
	check(game.player.hearts == 1, "junk from the boss costs a heart")
	for i in 600: # Ten seconds
		game.main_ball.global_position = Vector2(490, 200)
		game.player._safe_time_left = 1.0
		await physics_frame
	check(game.state == 1 and game.level.bricks_left == 0 and game.level.get_node("Bricks").get_child_count() == 0, "broken bricks stay broken in the boss fight")
	_beat(boss)
	check(Inventory.amount("boss_part") == 1, "beating the boss gives its jaw")
	while boss._sprite.visible:
		await physics_frame
	check(get_nodes_in_group("boss_piece").size() > 10, "the boss bursts into pieces")
	var layers := get_nodes_in_group("boss_particles").map(func(particles): return particles.z_index)
	check(-1 in layers and 1 in layers, "its particles fly both behind and in front of it")
	Inventory.add_all({"scrap": 40, "brass": 14, "gold": 0})
	check(parts.can_craft("weapon", 4), "and with it the maul can be crafted")
	parts.craft("weapon", 4)
	Inventory.crafted["weapon/4"] = 0
	Inventory.add_all({"scrap": 8, "brass": 2, "gold": 15})
	check(Inventory.amount("boss_part") == 0 and parts.can_craft("weapon", 4), "but repairing it takes no other jaw")
	_equip()
	await _open_chest(game)
	check(game.chest.kind == "crusher", "the boss leaves its own chest")
	check(get_nodes_in_group("boss_piece").is_empty(), "the pieces are gone by then")
	check(game.get_node("StageResult").title == "BOSS DEFEATED!", "the results say so")
	Inventory.clear()

## A boss stops the damage at the end of each phase
func _beat(boss: Node2D) -> void:
	while boss.health > 0:
		boss._safe_time_left = 0.0
		boss._pause_left = 0.0
		boss.hit(999)

func _check_boss_phases() -> void:
	var game := await open_stage(4)
	var boss: Node2D = game.level.boss
	await _hold_ball(game)
	boss._drop_junk()
	boss.hit(94)
	check(boss.health == 67 and boss.phase == 1, "one huge hit cannot skip a phase of the boss (%d)" % boss.health)
	await frames(2)
	check(get_nodes_in_group("junk").is_empty(), "a new phase clears the junk")
	check(not boss.hit(5) and boss.health == 67, "nothing hurts the boss while the phase changes")
	await frames(65)
	check(boss.hit(1) and boss.health == 66, "after a second it can be hurt again")
	boss._safe_time_left = 0.0
	boss.hit(99)
	check(boss.health == 34 and boss.is_angry(), "the last phase is the angry one")
	var ball: Node2D = game.main_ball
	ball.launched = true
	ball.set_physics_process(false)
	ball.speed = 300.0
	ball._boost = 1.0
	ball.global_position = Vector2(320, game.player.global_position.y - boss.BallWatch.BAT_HEIGHT - 150.0)
	ball._set_direction(Vector2.DOWN) # Half a second away from the bat
	check(not boss.is_ball_due(0.4), "the desperate Crusher does not wait for the ball")
	boss.phase = 1
	check(boss.is_ball_due(0.4) and boss.is_ball_due(0.8) and not boss.is_ball_due(1.0) and not boss.is_ball_due(0.0), "an attack waits if it would land together with the ball")

## The boss comes in at the first launch. The ball waits in place until it is there.
func _wait_for_boss(game: Node, at: Vector2) -> void:
	while game.level.boss and not game.level.boss.has_arrived():
		game.main_ball.global_position = at if at.y > 200.0 else Vector2(320, 250)
		await physics_frame

## Keeps the ball out of the way, so only the boss acts
func _hold_ball(game: Node) -> void:
	await launch()
	game.main_ball.launched = false
	game.main_ball.collision_layer = 0
	while game.level.boss and not game.level.boss.has_arrived():
		await physics_frame
	await frames(3)

## A slam with the robot below the boss, up to the moment the jaw starts to fall
func _start_slam() -> Node:
	var game := await open_stage(4)
	await _hold_ball(game)
	game.level.boss.phase = 1
	game.level.boss.position.x = game.player.position.x
	game.level.boss._slam()
	while game.level.boss._press.state == 0:
		await physics_frame
	return game

## Which attacks the Crusher starts in 20 seconds of a phase, and how fast it moves between them
func _watch_crusher(phase: int) -> Dictionary:
	var game := await open_stage(4)
	await _hold_ball(game)
	var boss: Node2D = game.level.boss
	boss.phase = phase
	boss._on_phase_started()
	var attacks := ""
	var was_open := false
	var fastest := 0.0
	var known := {}
	var last: float = boss.position.x
	for i in 60 * 20:
		game.player.hearts = 2
		await physics_frame
		fastest = maxf(fastest, absf(boss.position.x - last) * 60.0)
		last = boss.position.x
		if boss.is_open() and not was_open:
			attacks += "S"
		was_open = boss.is_open()
		var thrown := false
		for junk in get_nodes_in_group("junk"):
			if not known.has(junk.get_instance_id()) and junk != boss._press:
				thrown = true
			known[junk.get_instance_id()] = true
		attacks += "J" if thrown else ""
	return {"attacks": attacks, "speed": fastest}

func _check_crusher_pace() -> void:
	var seen := []
	for phase in 3:
		seen.append(await _watch_crusher(phase))
	check(seen[1]["speed"] > seen[0]["speed"] * 1.5 and seen[2]["speed"] > seen[1]["speed"] * 1.2, "the Crusher gets faster in each phase %s" % [seen])
	check("S" not in seen[0]["attacks"] and seen[1]["attacks"].begins_with("SSJSSJ"), "in the second phase it throws junk after two slams")
	check(seen[2]["attacks"].begins_with("JSSJSS"), "and in the last one two slams follow the junk")
	check(seen[1]["attacks"].length() >= 8 and seen[2]["attacks"].length() > seen[1]["attacks"].length(), "it attacks more often in each phase (rule X41)")

## It slides over the robot before a slam (rule X31), and its body shows the damage (X40)
func _check_crusher_aim() -> void:
	for offset in [-70.0, 70.0, 250.0]:
		var game := await open_stage(4)
		await _hold_ball(game)
		var boss: Node2D = game.level.boss
		check(boss._sprite.texture == boss.BODIES[0], "the Crusher starts whole")
		boss.phase = 1
		boss._on_phase_started()
		boss._calm_left = 0.0
		boss.position.x = 220.0 if offset > 0.0 else 420.0
		game.player.global_position.x = boss.position.x + offset
		var waited := 0
		while not boss.is_open():
			waited += 1
			await physics_frame
		var gap := absf(boss.position.x - game.player.global_position.x)
		if absf(offset) < 100.0:
			check(gap <= 7.0, "it slides over the robot before it slams (%.0f pixels away)" % gap)
		else:
			check(waited <= 75 and gap < offset, "it does not wait forever for a robot far away (%d frames)" % waited)
		var from: float = boss.position.x
		game.player.global_position.x = from - 90.0
		await frames(60)
		check(boss.position.x == from, "the slam stays where its stripes are")
		check(boss._sprite.texture == boss.BODIES[1] and boss._press.get_node("Sprite2D").texture == boss.JAWS[1], "it is cracked in the second phase")
		boss.phase = 2
		boss._on_phase_started()
		check(boss._sprite.texture == boss.BODIES[2], "and broken in the last one")

func _check_slam() -> void:
	var game := await open_stage(4)
	await _hold_ball(game)
	var boss: Node2D = game.level.boss
	boss.phase = 1
	boss._slam()
	var press: Node2D = boss._press
	var start := boss.position.x
	var warned := 0
	while press.state == 0:
		warned += 1
		await physics_frame
	check(warned >= 53, "the stripes warn for 0.9 seconds before the slam (%d frames)" % warned)
	check(boss.position.x == start, "the boss stands still during a slam")
	var fell := 0
	while is_instance_valid(press):
		fell += 1
		await physics_frame
	check(fell <= 45, "its jaw is back within 0.75 seconds (%d frames)" % fell)
	game = await open_stage(4)
	await _hold_ball(game)
	boss = game.level.boss
	boss.phase = 1
	boss._slam()
	press = boss._press
	await frames(20)
	boss.hit(3)
	check(boss.health == boss.max_health - 3, "the stripes alone do not open it to double damage")
	boss.health = boss.max_health
	boss._safe_time_left = 0.0
	while press.state == 0:
		await physics_frame
	game.player.global_position.x = boss.global_position.x + 80.0
	await frames(60)
	check(game.player.hearts == 2, "leaving the stripes is safe")
	while is_instance_valid(press):
		await physics_frame
	await frames(5)
	check(boss._sprite.frame == 0 and boss.position.x != start, "the jaw goes back and the boss moves on")
	game = await _start_slam()
	await frames(30)
	check(game.player.hearts == 1, "a slam costs one heart")
	game = await _start_slam()
	boss = game.level.boss
	while boss._press.global_position.y < 130.0:
		await physics_frame
	await tap("player_hit")
	await frames(40)
	check(game.player.hearts == 2 and boss.health == boss.max_health, "a swing knocks the jaw back up")
	game = await _start_slam()
	boss = game.level.boss
	while game.player._time_in_reach.is_empty():
		await physics_frame
	await tap("player_hit")
	check(boss.health == boss.max_health - 1, "a parry of the slam also hurts the boss")
	await frames(40)
	check(game.player.hearts == 2, "and keeps the robot safe")
	for case in [[1, 120.0, 120, 120], [1, 0.0, 60, 66], [2, 120.0, 53, 56], [2, 0.0, 53, 56]]:
		game = await open_stage(4)
		await _hold_ball(game)
		boss = game.level.boss
		boss.phase = case[0]
		boss._slam()
		var ball: Node2D = game.main_ball # It always seems about to reach the bat
		ball.launched = true
		ball.set_physics_process(false)
		var held := 0
		while boss._press.state == 0 and held < 120:
			held += 1
			game.player.global_position.x = boss.position.x + case[1]
			ball.global_position = Vector2(480, game.player.global_position.y - boss.BallWatch.BAT_HEIGHT - 100.0)
			ball._set_direction(Vector2.DOWN)
			await physics_frame
		check(held >= case[2] and held <= case[3], "phase %d, robot %s the jaw: it %s (%d frames)" % [case[0] + 1, "under" if case[1] == 0.0 else "beside", "waits for the ball" if held == 120 else "falls", held])
	game = await _start_slam()
	boss = game.level.boss
	boss.hit(3)
	check(boss.health == boss.max_health - 6, "the ball hurts the boss twice as much while its jaw is out")
	game._lose_life()
	await frames(3)
	check(get_nodes_in_group("press").is_empty() and game.level.boss._sprite.frame == 0, "losing the ball ends the slam")

## Drops junk on the robot and swings after it has been in reach for a number of frames
func _defend_after(wait: int) -> Node:
	_give_item("weapon", 1)
	var game := await open_stage(4)
	await launch()
	game.main_ball.launched = false # Keeps the ball out of the way, resting on the robot
	game.main_ball.collision_layer = 0
	await frames(3)
	var junk: Node2D = load("res://scenes/BossJunk.tscn").instantiate()
	junk.position = game.player.global_position + Vector2(0, -140)
	game.level.add_child(junk)
	while game.player._time_in_reach.is_empty():
		await physics_frame
	await frames(wait)
	await tap("player_hit")
	return game

func _check_defence() -> void:
	var fast := await open_stage(4)
	fast.main_ball.speed = 339.0
	for i in 20:
		fast.main_ball.speed += fast.main_ball.brick_speed_gain * maxf(0.0, 1.0 - fast.main_ball.speed / fast.main_ball.max_speed)
	check(fast.main_ball.max_speed == 340.0 and fast.main_ball.speed <= 340.0, "the ball stays slower in the boss fight")
	var game := await _defend_after(6)
	var boss: Node2D = game.level.boss
	await frames(60)
	check(get_nodes_in_group("junk").is_empty() and game.player.hearts == 2 and boss.health == boss.max_health, "a swing smashes the junk")
	check(parts.get_uses("weapon", 1) == 49 and game.swings == 0, "smashing junk does not wear the weapon")
	game = await _defend_after(0)
	boss = game.level.boss
	var returned: Array = get_nodes_in_group("junk").filter(func(junk): return junk.returned)
	check(returned.size() == 1, "a parry sends the junk back")
	boss._safe_time_left = 0.0
	for i in 60:
		if boss.health < boss.max_health:
			break
		await physics_frame
	check(boss.health == boss.max_health - 1 and boss._safe_time_left == 0.0, "returned junk deals 1 damage and the ball can still hit")
	check(game.player.hearts == 2, "returned junk never hurts the robot")
	_give_item("head", 1)
	game = await _defend_after(0)
	boss = game.level.boss
	for i in 60:
		if boss.health < boss.max_health:
			break
		await physics_frame
	check(boss.health == boss.max_health - 5, "with the visor, returned junk deals 5 damage")
	_equip()
	Inventory.clear()

## Brings one small machine into a stage, with the ball out of the way, and waits until it is in place
func _call_machine(letter: String, stage := 1) -> Node2D:
	var game := await open_stage(stage)
	await _hold_ball(game)
	game.level._calm_left = 0.0
	return await _add_machine(game, letter)

func _add_machine(game: Node, letter: String) -> Node2D:
	game.level.machine_waves = PackedStringArray(["0 " + letter])
	game.level._waves_sent = 0
	await frames(2)
	var machine: Node2D = get_nodes_in_group("machine").back()
	while machine.state == machine.ARRIVING:
		await physics_frame
	return machine

func _break_bricks(game: Node, count: int) -> void:
	for brick in game.level.get_node("Bricks").get_children():
		if count > 0 and brick.breakable and brick.blast_damage == 0 and brick.health > 0:
			brick.hit(99)
			count -= 1
	await frames(3)

func _check_machine_waves() -> void:
	var kinds := {}
	for stage in range(1, gm.STAGE_COUNT + 1):
		var level: Node = load("res://scenes/levels/Level%d.tscn" % stage).instantiate()
		kinds[stage] = Array(level.machine_waves).map(func(wave): return wave.get_slice(" ", 1))
		level.free()
	check(kinds[1].all(func(wave): return wave == "R") and "T" in kinds[2] and "RT" in kinds[3], "stage 1 has Riveters alone, stage 2 adds the Stamper and stage 3 sends both together %s" % kinds)
	check(range(4, 9).all(func(stage): return kinds[stage].is_empty()), "the bosses and World 2 have none of World 1's machines")
	var game := await open_stage(1)
	await _hold_ball(game)
	await _break_bricks(game, 5)
	await frames(200)
	check(get_nodes_in_group("machine").is_empty(), "waiting brings no machine")
	await _break_bricks(game, 1)
	var machines := get_nodes_in_group("machine")
	check(machines.size() == 1 and Inventory.met.has("RIVETER"), "the sixth broken brick brings the first one, with a tip")
	var seen := 0
	while machines[0].state != machines[0].WARNING:
		seen += 1
		await physics_frame
	check(seen >= 24 and seen < 100, "the Riveter warns soon after it is in place (%d frames after it appeared)" % seen)
	machines[0].hit(9)
	await frames(200)
	check(get_nodes_in_group("machine").is_empty(), "a broken machine does not come back")
	await _break_bricks(game, 20)
	await frames(60)
	check(get_nodes_in_group("machine").size() == 2, "two waves can be there together")
	await _break_bricks(game, game.level.bricks_left - 3)
	await frames(60)
	check(get_nodes_in_group("machine").size() == 2, "they stay when the last bricks are left")
	await _break_bricks(game, 3)
	await frames(60)
	check(game.state == 1 and game.level.bricks_left == 0 and get_nodes_in_group("machine").size() == 2, "and when every brick is gone, the stage goes on")
	machines = get_nodes_in_group("machine")
	for machine in machines:
		machine._wait_left = 99.0
	while machines[0].is_attacking() or machines[1].is_attacking():
		await physics_frame
	var from := Vector2(320, 300)
	var aimed: Vector2 = game.level.aim_at_last_bricks(from, Vector2.UP)
	check(machines.any(func(machine): return aimed.is_equal_approx(from.direction_to(machine.global_position))), "the bat then aims for them")
	machines[0].hit(9)
	await frames(3)
	check(game.state == 1, "one of two is not enough")
	machines[1].hit(9)
	await frames(3)
	check(game.state == 3 and get_nodes_in_group("junk").is_empty(), "the stage is won once the last enemy breaks")
	game = await open_stage(1) # The last one breaks while the ball is lost
	await _hold_ball(game)
	var last := await _add_machine(game, "R")
	await _break_bricks(game, 99)
	for brick in game.level.get_node("Bricks").get_children(): # Bombs too
		if is_instance_valid(brick) and brick.breakable and brick.health > 0:
			brick.hit(99)
	await frames(20)
	check(game.state == 1 and game.level.bricks_left == 0, "the last enemy keeps the stage open")
	game.level.running = false
	last.hit(9)
	game.level.running = true
	await frames(3)
	check(game.state == 3, "a stage whose last enemy broke between two balls still ends")
	game = await open_stage(3)
	await _hold_ball(game)
	game.level.machine_waves = PackedStringArray(["0 RT", "0 RG"])
	await frames(60)
	check(get_nodes_in_group("machine").size() == 2, "a wave waits until no more than three would be there")
	get_nodes_in_group("machine")[0].hit(9)
	await frames(30)
	check(get_nodes_in_group("machine").size() == 3, "and comes once there is room")
	var most := 0
	var attacks := 0
	var attackers := {}
	var was := false
	game.player.raging = true # Nothing hurts it, so the watching goes on
	for i in 900:
		var junk := get_nodes_in_group("junk").filter(func(it): return not it.returned and not it.is_queued_for_deletion())
		var busy := get_nodes_in_group("machine").filter(func(it): return it.is_attacking())
		var shots := junk.filter(func(it): return "sender" in it and it.global_position.y < game.player.global_position.y).size()
		most = maxi(most, busy.size() + shots)
		attacks += int(busy.size() > 0 and not was)
		was = busy.size() > 0
		for machine in busy:
			attackers[machine.title] = true
		await physics_frame
	check(attackers.size() == 3, "each of them gets its turn %s" % [attackers.keys()])
	check(most == 1 and attacks >= 4, "only one of them attacks at a time (%d at once, %d attacks in 15 seconds)" % [most, attacks])
	game.player.raging = false
	game._lose_life()
	await frames(3)
	check(get_nodes_in_group("machine").all(func(it): return it.state != it.WARNING) and get_nodes_in_group("junk").is_empty(), "a lost ball ends their attacks")
	await launch()
	check(game.level._calm_left > 1.5, "and none starts right after a launch")
	Inventory.clear()

func _check_riveter() -> void:
	var machine := await _call_machine("R")
	var game := current_scene
	while get_nodes_in_group("junk").is_empty():
		await physics_frame
	check(machine._warned >= 0.7, "the Riveter warns for 0.7 seconds")
	await frames(90)
	check(game.player.hearts == 1, "a rivet costs one heart")
	check(game.level.bricks_left > 40, "and it goes through bricks without breaking them")
	game.player.raging = true # A lost heart would give it a second of calm
	var until_next := 0
	for shot in 2:
		until_next = 0
		while machine.state != machine.WARNING:
			until_next += 1
			await physics_frame
		while machine.state == machine.WARNING:
			until_next += 1
			await physics_frame
	check(until_next < 120, "alone, it shoots again within 2 seconds (%d frames)" % until_next)
	game.player.raging = false
	machine.health = 2
	var scrap := Inventory.amount("scrap")
	var ball: Node2D = game.main_ball
	for weapon in [0, 3]:
		machine = await _call_machine("R")
		game = current_scene
		ball = game.main_ball
		ball.launched = true
		ball.swing_damage = 1
		ball.brick_power = 2 if weapon else 0
		ball.global_position = machine.global_position + Vector2(0, 40)
		ball._set_direction(Vector2.UP)
		for i in 20:
			await physics_frame
		check(is_instance_valid(machine) and machine.health == 1 and ball.direction.y > 0.0, "the ball hurts a machine and bounces off%s" % (", also with a strong weapon" if weapon else ""))
	scrap = Inventory.amount("scrap")
	var score: int = gm.current_score
	machine.hit(1, false)
	check(Inventory.amount("scrap") == scrap + 3 and gm.current_score > score, "a broken Riveter gives 3 scrap and a score")
	_give_item("weapon", 1)
	machine = await _call_machine("R")
	game = current_scene
	ball = game.main_ball
	game.player._give_weapon_power(ball)
	ball._bounce_off_machine(machine, -ball.direction)
	check(machine.health <= 0, "the Spiked bat breaks it in one hit")
	_equip()
	machine = await _call_machine("R")
	game = current_scene
	while game.player._time_in_reach.is_empty():
		await physics_frame
	await tap("player_hit")
	for i in 90:
		if not is_instance_valid(machine) or machine.health < 2:
			break
		await physics_frame
	check(is_instance_valid(machine) and machine.health == 1 and game.player.hearts == 2, "a parry sends the rivet back at it")
	Inventory.clear()

func _check_stamper() -> void:
	var machine := await _call_machine("T", 2)
	var game := current_scene
	while get_nodes_in_group("press").is_empty():
		await physics_frame
	var jaw: Node2D = get_nodes_in_group("press")[0]
	check(absf(machine.position.x - game.player.position.x) < 30.0, "the Stamper slides over the robot first")
	machine.hit(1)
	check(machine.health == 1, "it takes double damage while its jaw is out")
	var at := machine.position.x
	while jaw.state == jaw.WARNING:
		await physics_frame
	check(jaw._time >= 0.8 and machine.position.x == at, "its stripes warn for 0.8 seconds, and it stands still")
	await frames(30)
	check(game.player.hearts == 1, "its jaw costs one heart")
	machine = await _call_machine("T", 2)
	game = current_scene
	while get_nodes_in_group("press").is_empty():
		await physics_frame
	game.player.global_position.x = machine.global_position.x + 64.0
	await frames(120)
	check(game.player.hearts == 2 and get_nodes_in_group("press").is_empty() and machine.state == machine.FLYING, "leaving the stripes is safe, and it flies on")

## Waits until the Grabber is on its way down
func _wait_for_dive() -> Node2D:
	var machine := await _call_machine("G", 3)
	while machine.state != machine.ATTACKING:
		await physics_frame
	return machine

func _check_grabber() -> void:
	var machine := await _wait_for_dive()
	var game := current_scene
	check(machine._warned >= 0.9, "the Grabber warns for 0.9 seconds before it dives")
	await frames(60)
	check(game.player.hearts == 1, "its claws cost one heart")
	while machine.state == machine.ATTACKING:
		await physics_frame
	check(machine.position.y == machine.fly_height and get_nodes_in_group("junk").is_empty(), "and it flies back up")
	machine = await _call_machine("G", 3)
	game = current_scene
	while machine.state != machine.WARNING:
		await physics_frame
	var target: Vector2 = machine._target
	game.player.global_position.x += 46.0 if target.x < 320.0 else -46.0
	while machine.global_position != target:
		await physics_frame
	await frames(10)
	check(machine._target == target and game.player.hearts == 2, "its target is fixed, so a step aside is safe")
	check(not game.player._time_in_reach.is_empty(), "and the bat still reaches it while it hangs there")
	await tap("player_hit")
	await frames(20)
	check(machine.health == 2 and machine.global_position.y < target.y and get_nodes_in_group("junk").is_empty(), "a swing of the bat hurts it directly and knocks it back up")
	for weapon in [1, 3]:
		_give_item("weapon", weapon)
		machine = await _wait_for_dive()
		game = current_scene
		while game.player._time_in_reach.is_empty():
			await physics_frame
		await frames(5)
		await tap("player_hit")
		check(is_instance_valid(machine) and machine.health == 1 and game.player.hearts == 2, "the %s does 2 damage to it" % parts.get_part("weapon")["name"])
	check(parts.get_uses("weapon", 3) == 49, "only the launch wore the weapon")
	_equip()
	machine = await _wait_for_dive()
	game = current_scene
	while game.player._time_in_reach.is_empty():
		await physics_frame
	await tap("player_hit")
	check(is_instance_valid(machine) and machine.health == 1, "a parry does 1 more damage to it")
	machine = await _wait_for_dive()
	game = current_scene
	await frames(5)
	game._lose_life()
	await frames(120)
	check(machine.state == machine.FLYING and get_nodes_in_group("junk").is_empty() and game.player.hearts == 2, "a lost ball ends its dive")
	Inventory.clear()

## The bigger robot of Rage reaches the machines from where it stands. Without Rage the bat stays below them.
func _check_machine_blasts() -> void:
	for letter in ["R", "T", "G"]:
		var machine := await _call_machine(letter, 3)
		var game := current_scene
		var at := machine.global_position
		var left: int = game.level.bricks_left
		var hearts: int = game.player.hearts
		machine.hit(99)
		await frames(1)
		var blasts: Array = game.level.get_children().filter(func(it): return it.get_script() == load("res://scripts/blast.gd"))
		check(blasts.size() == 1 and blasts[0].position.distance_to(at) < 3.0, "%s: a broken one explodes where it was" % letter)
		await frames(60)
		check(game.level.bricks_left == left and game.player.hearts == hearts and not is_instance_valid(blasts[0]), "%s: and its explosion hurts nothing" % letter)
	Inventory.clear()

func _check_rage_reaches_machines() -> void:
	for letter in ["R", "T", "G"]:
		var healths := []
		for raging in [false, true]:
			var machine := await _call_machine(letter, 3)
			var game := current_scene
			machine.speed = 0.0
			machine.wait = 99.0
			machine._wait_left = 99.0
			game.player.set_raging(raging, 3.0)
			await frames(20)
			game.player.global_position.x = machine.global_position.x
			await frames(2)
			await tap("player_hit")
			await frames(20)
			healths.append(machine.max_health - machine.health)
		check(healths == [0, 1], "%s: one swing during Rage hits it once, and a normal swing stays below it %s" % [letter, healths])
	var riveter := await _call_machine("R", 3)
	riveter.speed = 0.0
	riveter._wait_left = 99.0
	var stage := current_scene
	stage.player.set_raging(true, 3.0)
	await frames(20)
	stage.player.global_position.x = riveter.global_position.x
	var scrap := Inventory.amount("scrap")
	for i in 2:
		await frames(30)
		await tap("player_hit")
	await frames(5)
	check(not is_instance_valid(riveter) and Inventory.amount("scrap") == scrap + 3, "two swings break the Riveter, and it gives its scrap")
	Inventory.clear()

func _find_bricks(game: Node, points: int) -> Array:
	return game.level.get_node("Bricks").get_children().filter(func(brick): return brick.points == points)

func _check_radar() -> void:
	var game := await open_stage(1)
	check(game._landing_marker == null, "no landing mark without the radar helm")
	_give_item("head", 2)
	game = await open_stage(1)
	var marker: Node2D = game._landing_marker
	await place_ball(game, Vector2(400, 170), Vector2(1, 1.2))
	await frames(2)
	var marked := marker.position.x
	check(marker.visible, "the radar helm marks where the ball will land")
	game.player.global_position.x = 200.0
	while game.main_ball.global_position.y < game.player.global_position.y - 60.0:
		await physics_frame
	check(absf(game.main_ball.global_position.x - marked) < 6.0, "the ball lands on the mark after a bounce off the wall (%.0f, %.0f)" % [game.main_ball.global_position.x, marked])
	await place_ball(game, Vector2(320, 200), Vector2.UP)
	await frames(2)
	check(not marker.visible, "no mark while the ball rises")
	game._end_stage(false)
	await frames(3)
	check(not marker.visible, "no mark after the stage ends")
	_give_item("armour", 2)
	game = await open_stage(1)
	game.player.take_hit()
	check(game.player._safe_time_left == 2.0, "brass plating keeps the robot safe for longer")
	_equip()
	Inventory.clear()

func _check_bombs() -> void:
	var game := await open_stage(3)
	await launch()
	game.main_ball.launched = false
	var bombs := _find_bricks(game, 150)
	var pair := bombs.filter(func(bomb): return absf(bomb.position.x - 320.0) < 20.0 and bomb.position.y < 100.0)
	var before: int = game.level.bricks_left
	pair[0].hit()
	await frames(2)
	check(game.level.bricks_left == before - 1, "a bomb breaks in one hit, a moment before its neighbors")
	var flashes: Array = game.level.get_children().filter(func(child): return child.get_script() == game.Blast)
	check(flashes.size() == 1 and flashes[0].get_index() > game.level.get_node("Bricks").get_index(), "its flash is drawn over the bricks")
	await frames(20)
	check(not is_instance_valid(pair[1]) or pair[1].is_queued_for_deletion(), "a bomb sets off the bomb next to it")
	check(game.level.bricks_left <= before - 4, "bombs break the bricks around them (%d)" % (before - game.level.bricks_left))
	check(game.found.get("scrap", 0) + game.found.get("crystal", 0) > 0, "bricks broken by a bomb still give their material")
	bombs.filter(func(bomb): return is_instance_valid(bomb) and bomb.position.y < 80.0)[0].hit()
	await frames(20)
	check(_find_bricks(game, 500).any(func(brick): return brick.health == 1), "a bomb leaves a golden brick next to it nearly broken")
	Inventory.clear()

## Frost cracks from a swung ball, a blast or a special, and never from a ball the bat did not hit.
func _check_frost() -> void:
	var game := await open_stage(5)
	await frames(2)
	var frosted: Array = game.level.get_node("Bricks").get_children().filter(func(brick): return brick.frosted)
	check(frosted.size() == 10, "stage 5 starts with frosted bricks (%d)" % frosted.size())
	await launch()
	var score: int = gm.current_score
	while game.main_ball.direction.y < 0.0:
		await physics_frame
	check(frosted.all(func(brick): return brick.frosted) and gm.current_score == score, "the first launch meets frost and bounces off")
	check(game._frost_explained, "and a hint says to swing")
	var room: Node2D = game.level.get_node("Room")
	check(room.z_index < game.player.z_index - 1, "the room is drawn behind the robot and its dash trail")
	var ball := await place_ball(game, game.player.global_position + Vector2(0, -115), Vector2.DOWN)
	await tap("player_hit")
	while game.swings == 0:
		await physics_frame
	check(ball.swung, "the bat makes it a swung ball")
	await frames(60)
	check(frosted.filter(func(brick): return is_instance_valid(brick) and brick.frosted).size() == 9 and gm.current_score == score + 50,
			"a swung ball cracks one layer, which gives points but breaks nothing (%d)" % (gm.current_score - score))
	await _strike_body(game)
	check(game.main_ball == ball and not ball.swung, "a ball that strikes the body is not swung any more")

	for weapon in 5: # Frost takes one hit from every weapon, also from those that go through the brick below
		_equip()
		_give_item("weapon", weapon)
		game = await open_stage(5)
		ball = await place_ball(game, game.player.global_position + Vector2(0, -115), Vector2.DOWN)
		await tap("player_hit")
		while game.swings == 0 or not ball.is_physics_processing():
			await physics_frame
		var target: Node2D = game.level.get_node("Bricks").get_children().filter(func(brick): return brick.frosted and brick.position.y == 120.0)[0]
		ball.global_position = target.global_position + Vector2(0, 24)
		ball._set_direction(Vector2.UP)
		await frames(8)
		check(is_instance_valid(target) and not target.frosted and target.health == 2 and ball.direction.y > 0.0, "%s: frost stops the ball once" % parts.PARTS["weapon"][weapon]["name"])
	_equip()
	game = await open_stage(5)
	ball = await place_ball(game, Vector2(320, 200), Vector2.UP)
	ball.piercing = true
	var before: int = game.level.bricks_left
	await frames(30)
	check(game.level.bricks_left <= before - 2 and ball.direction.y < 0.0, "the Pierce special goes through frost and brick")

	game = await open_stage(5)
	await launch()
	game.main_ball.launched = false
	var brick: Node2D = game.level.get_node("Bricks").get_children().filter(func(each): return each.frosted)[-1]
	game.level.blast(brick.global_position, 10.0, 2)
	check(not brick.frosted and brick.health == 2, "a blast cracks the frost first")
	game._throw_rage_ball()
	check(game.ball_container.get_child(-1).swung, "Rage balls crack frost too")
	var all: Array = game.level.get_node("Bricks").get_children()
	all.reverse()
	for each in all.slice(3):
		each.smash()
	await frames(2)
	check(game.level.bricks_left == 3 and all.slice(0, 3).all(func(each): return not each.frosted), "the last 3 bricks lose their frost")
	Skills.clear()
	Inventory.clear()

## The way into World 2, and what it adds outside the stage
func _check_world_2() -> void:
	Inventory.stages_cleared = 3
	change_scene_to_file("res://scenes/LevelSelect.tscn")
	await frames(5)
	check(current_scene.get_node("Level5Button").disabled and not "ice" in Inventory.known_materials(), "World 2 is locked before the boss is beaten")
	Inventory.stages_cleared = 4
	change_scene_to_file("res://scenes/LevelSelect.tscn")
	await frames(5)
	check(_focused() == "Level5Button" and "ice" in Inventory.known_materials() and not "cobalt" in Inventory.known_materials(), "beating the boss opens stage 5")
	check(current_scene.get_unlocks(5).has("weapon/5") and not current_scene.get_unlocks(5).has("weapon/4"), "the plate says which gear its ice unlocks %s" % [current_scene.get_unlocks(5)])
	await _check_keys("both worlds", [KEY_W, KEY_S, KEY_A], ["Level1Button", "Level5Button", "Level4Button"])
	Inventory.clear()
	var game := await open_stage(4)
	game._end_stage(true)
	await frames(30)
	check(game.get_node("StageResult").title == "BOSS DEFEATED!" and _focused() == "NextButton", "the boss's results lead on to World 2")
	game.get_node("StageResult")._on_next_button_pressed()
	await frames(5)
	game = current_scene
	check(gm.current_level == 5 and game.level.stage_name == "Cold start", "and the button starts stage 5")
	await launch()
	var ice := _find_bricks(game, 100).filter(func(brick): return brick.drop == "ice")
	for brick in game.level.get_node("Bricks").get_children():
		brick.smash()
	await frames(3)
	check(game.found.get("ice", 0) == ice.size() and Inventory.amount("ice") == ice.size() + 5, "every ice brick gives ice, and the chest adds 5 (%d)" % Inventory.amount("ice"))
	await _open_chest(game)
	check(game.get_node("StageResult").title == "STAGE CLEAR!" and game.has_node("StageResult/Board/NextButton") and "cobalt" in Inventory.known_materials(), "stage 5 leads on to stage 6 and its cobalt")
	Skills.clear()
	Items.clear()
	Inventory.clear()

## What the player can make from ice: a bat that melts frost, and a ball that melts a wide circle of it
func _check_ice_gear() -> void:
	Items.clear()
	gm.open_workshop("ball/thermal")
	await frames(5)
	check(current_scene.details["note"] == "Find copper in stage 5" and not current_scene.get_node("UpgradeButton").visible, "the workshop says where to find its rarest ore, and keeps its skill for later")
	Inventory.stages_cleared = 4
	Inventory.amounts = {"ice": 51, "copper": 12, "gold": 44}
	Items.select("ball", 3)
	check(parts.craft("weapon", 5) and Items.craft(Items.get_selected("ball")) and Inventory.amounts.values().all(func(left): return left == 0), "ice pays for both %s" % Inventory.amounts)

	var game := await open_stage(5)
	var ball := await place_ball(game, game.player.global_position + Vector2(0, -115), Vector2.DOWN)
	await frames(6) # Late enough not to be a parry
	while game.player._time_in_reach.is_empty():
		await physics_frame
	await frames(5)
	await tap("player_hit")
	while game.swings == 0 or not ball.is_physics_processing():
		await physics_frame
	var steam: Node2D = game.player.get_node("BatSteam")
	check(steam.hot and steam._steam.emitting and steam._glow_left > 0.0 and steam.get_child_count() == 2, "the Heated bat steams, and bursts and glows when it hits the ball")
	var bricks: Array = game.level.get_node("Bricks").get_children()
	var target: Node2D = bricks.filter(func(brick): return brick.frosted)[0]
	for brick in bricks:
		if brick != target and brick.position.x == target.position.x:
			brick.free()
	ball.global_position = target.global_position + Vector2(0, 24)
	ball._set_direction(Vector2.UP)
	await frames(8)
	check(game.level.get_children().any(func(node): return node.get_script() == game.HeatWave)
			and game.level.get_children().any(func(node): return node is CPUParticles2D and node.texture == game.FROST_BITS["steam"]["texture"]), "melting frost sends out a heat wave and steams")
	check(not target.frosted and target.health == 1 and ball.direction.y > 0.0, "the Heated bat melts frosted copper and cracks it in one hit")
	_equip()

	game = await open_stage(5)
	ball = await _shoot(game)
	check(not game.player.get_node("BatSteam").hot and game.player.get_node("BatSteam").get_child_count() == 1, "other bats give off no steam")
	check(ball.item["id"] == "thermal" and Items.amount("thermal") == 0 and ball._sprite.texture.region.position.x == 72.0, "the Thermal ball has its own drawing")
	bricks = game.level.get_node("Bricks").get_children()
	target = bricks.filter(func(brick): return brick.frosted and brick.position.y == 120.0)[0]
	var near: Array = bricks.filter(func(brick): return brick.frosted and brick.position.distance_to(target.position) <= 80.0)
	var before: int = game.level.bricks_left
	ball.global_position = target.global_position + Vector2(0, 24)
	ball._set_direction(Vector2.UP)
	while not ball.item.is_empty():
		await physics_frame
	await frames(1)
	var close: Array = near.filter(func(brick): return brick.position.distance_to(target.position) <= 34.0)
	check(close.size() < near.size() and close.all(func(brick): return not brick.frosted) and near.all(func(brick): return brick.frosted or brick in close), "a Thermal ball melts only the frost close by (%d)" % close.size())
	Skills.ranks = {"thermal_ball": 1}
	_carry("thermal", 1)
	game = await open_stage(5)
	ball = await _shoot(game)
	bricks = game.level.get_node("Bricks").get_children()
	target = bricks.filter(func(brick): return brick.frosted and brick.position.y == 120.0)[0]
	near = bricks.filter(func(brick): return brick.frosted and brick.position.distance_to(target.position) <= 80.0)
	before = game.level.bricks_left
	ball.global_position = target.global_position + Vector2(0, 24)
	ball._set_direction(Vector2.UP)
	while not ball.item.is_empty():
		await physics_frame
	await frames(1)
	check(near.size() == 4 and near.all(func(brick): return not brick.frosted) and game.level.bricks_left == before, "upgraded, it melts more frost around its first hit and breaks nothing (%d)" % near.size())
	check(bricks.filter(func(brick): return brick.frosted).size() == 6, "frost further away stays")
	check(game.level.get_children().any(func(node): return node.get_script() == game.HeatWave), "a heat wave shows how far it reaches")
	await frames(35)
	check(near.all(func(brick): return not is_instance_valid(brick) or brick._sprite.texture == brick._bare_texture), "every melted brick shows bare once the wave has passed")
	check(not game.level.get_children().any(func(node): return node.get_script() == game.HeatWave), "and then it is gone")
	Skills.clear()
	Items.clear()
	Inventory.clear()

## Sends the ball at a brick from one side, without the bat
func _send_ball(game: Node, brick: Node2D, from: Vector2) -> Node2D:
	var ball := await place_ball(game, brick.global_position + from, -from)
	await frames(8)
	return ball

func _check_plates() -> void:
	var game := await open_stage(6)
	await launch()
	while game.main_ball.direction.y < 0.0:
		await physics_frame
	check(not game.found.has("cobalt") and game._plate_explained, "the first launch meets a steel plate, and a hint says where to hit")
	var plates := func(stage: Node) -> Array: return stage.level.get_node("Bricks").get_children().filter(func(brick): return brick.plated)
	check(plates.call(game).size() == 6, "stage 6 has 6 plated bricks (%d)" % plates.call(game).size())
	var brick: Node2D = plates.call(game)[2] # At the edge of a door
	await _send_ball(game, brick, Vector2(24, 0))
	check(not is_instance_valid(brick) and game.found.get("cobalt", 0) >= 1, "a hit from the side breaks it and gives cobalt")
	brick = plates.call(game)[2]
	for each in game.level.get_node("Bricks").get_children():
		if each.position.x == brick.position.x and each.position.y < brick.position.y:
			each.free()
	await _send_ball(game, brick, Vector2(0, -24))
	check(not is_instance_valid(brick), "and so does one from above")
	brick = plates.call(game)[0]
	game.level.blast(brick.global_position, 10.0, 2)
	check(brick.health <= 0, "a strong blast breaks it")
	for rank in 2: # The explosive ball, from below
		Skills.ranks = {"explosive_ball": rank}
		_carry("explosive", 1)
		game = await open_stage(6)
		var bomb := await _shoot(game)
		brick = plates.call(game)[0]
		for each in game.level.get_node("Bricks").get_children():
			if each.position.y > brick.position.y:
				each.free()
		bomb.global_position = brick.global_position + Vector2(0, 24)
		bomb._set_direction(Vector2.UP)
		while not bomb.item.is_empty():
			await physics_frame
		await frames(1)
		if rank == 0:
			check(is_instance_valid(brick) and brick.plate_cracked_open and brick.health == 1, "an explosive ball only cracks the plate")
			await _send_ball(game, brick, Vector2(0, 24))
			check(not is_instance_valid(brick), "and then any ball breaks the brick from below")
		else:
			check(not is_instance_valid(brick), "an upgraded one breaks cobalt in one explosion")
	Skills.clear()
	Items.clear()
	var ball_after_crack: Node2D
	for power in [1, 2]:
		game = await open_stage(6)
		brick = plates.call(game)[0]
		for each in game.level.get_node("Bricks").get_children(): # Or the ball bounces between two rows
			if each.position.y > brick.position.y:
				each.free()
		var ball := await place_ball(game, brick.global_position + Vector2(0, 24), Vector2.UP)
		ball.brick_power = power
		await frames(8)
		check(is_instance_valid(brick) and brick.plate_cracked_open == (power == 2) and ball.direction.y > 0.0, "from below the plate stops the first hit of every weapon, and only the maul cracks it (%d)" % power)
	ball_after_crack = await place_ball(game, brick.global_position + Vector2(0, 24), Vector2.UP)
	ball_after_crack.brick_power = 1
	await frames(8)
	check(not is_instance_valid(brick) and ball_after_crack.direction.y > 0.0, "a cracked plate stops nothing, so any next hit breaks the brick")
	game = await open_stage(6)
	var last: Array = plates.call(game).slice(0, 3)
	for each in game.level.get_node("Bricks").get_children():
		if each not in last:
			each.smash()
	await frames(2)
	check(game.level.bricks_left == 3 and last.all(func(each): return not each.plated), "the last 3 bricks lose their plates")
	Inventory.clear()
	Skills.clear()

func _check_freezers() -> void:
	var game := await open_stage(7)
	var all := func() -> Array: return game.level.get_node("Bricks").get_children()
	var freezer: Node2D = all.call().filter(func(brick): return brick.freeze_interval > 0.0)[0]
	var near: Array = all.call().filter(func(brick): return brick.frosted and (brick.position - freezer.position).abs() <= Vector2(32, 16))
	await frames(60 * 7)
	check(game.level._freezers[freezer] == 6.0, "a freezer waits for the launch")
	await _hold_ball(game)
	var score: int = gm.current_score
	for brick in near:
		brick.crack_frost()
	check(near.size() == 4 and gm.current_score == score + 200, "the frost around a freezer gives points once (%d)" % near.size())
	await frames(60 * 5 + 5)
	check(freezer._sprite.texture == freezer.charged_texture and near.all(func(brick): return not brick.frosted), "it glows for a second first")
	await frames(60)
	check(near.all(func(brick): return brick.frosted) and freezer._sprite.texture != freezer.charged_texture, "and then the frost is back")
	score = gm.current_score
	near[0].crack_frost()
	check(gm.current_score == score, "frost from a freezer gives no points")
	near[1].smash()
	await frames(3)
	var ice := Inventory.amount("ice")
	freezer.hit()
	freezer.hit()
	check(Inventory.amount("ice") == ice + 3, "a freezer takes 2 hits and gives 3 ice")
	await frames(60 * 7)
	check(not near[0].frosted and not is_instance_valid(near[1]), "a broken freezer brings nothing back")
	for brick in all.call():
		if brick.blast_damage > 0: # Their chain would break the bricks to keep
			brick.free()
			game.level.bricks_left -= 1
	freezer = all.call().filter(func(brick): return brick.freeze_interval > 0.0)[0]
	var kept: Array = all.call().filter(func(brick): return brick.frosted).slice(0, 2)
	for brick in all.call():
		if brick != freezer and brick not in kept and brick.breakable:
			brick.smash()
	await frames(60 * 7)
	check(game.level.bricks_left == 3 and kept.all(func(brick): return not brick.frosted), "a freezer stops when 3 bricks are left")
	Inventory.clear()
	Skills.clear()

func _check_cobalt_plating() -> void:
	_give_item("armour", 3)
	var game := await open_stage(6)
	var player: Node2D = game.player
	var armour: Sprite2D = player.get_node("RobotVisual/Core")
	await launch()
	check(player.hearts == 4 and armour.frame_coords.y == 3, "the cobalt plating wears a coat of frost")
	player.take_hit()
	check(player.hearts == 4 and armour.frame_coords.y == 4 and not player.take_hit(), "which takes the first hit")
	player._safe_time_left = 0.0
	player.take_hit()
	check(player.hearts == 3, "but not the second")
	game._lose_life()
	await frames(3)
	check(player.hearts == 4 and player.frost_coat and armour.frame_coords.y == 3, "a new life brings it back")
	Inventory.stages_cleared = 0
	_equip()
	parts.equip("armour", 0)
	Inventory.clear()

## The snake's fight with a ball that waits in place, so only the check decides what happens
func _open_snake() -> Node:
	var game := await open_stage(8)
	await _hold_ball(game)
	game.level.boss.set_physics_process(false)
	return game

## One hit on a piece, as the ball would give it
func _strike_snake(game: Node, piece: Node2D, normal := Vector2.UP, damage := 1) -> bool:
	game.level.boss._safe_time_left = 0.0
	return game.level.boss.strike(piece, game.main_ball, normal, damage)

func _next_snake_phase(boss: Node) -> void:
	boss._safe_time_left = 0.0
	boss._pause_left = 0.0
	boss.hit(500)
	boss._pause_left = 0.0

func _check_snake() -> void:
	_equip()
	var game := await _open_snake()
	var boss: Node2D = game.level.boss
	check(gm.BOSS_STAGES == [4, 8] and boss.pieces.size() == boss.most_pieces + 1, "the Pipe Snake waits in stage 8")
	# Its way through the walls
	var at_wall: Array = boss.get_places(384.0 - 20.0, 38.0)
	check(at_wall.size() == 2 and at_wall[0]["row"] == 0 and at_wall[1]["row"] == 1 and at_wall[0]["x"] + 38.0 > boss.RIGHT and at_wall[1]["x"] + 18.0 == boss.RIGHT, "a piece that goes into the wall comes out of it on the other row %s" % [at_wall])
	check(boss.get_places(768.0 + 10.0, 38.0) == [{"row": 0, "x": 138.0}], "and after the lower row it is back on the upper one")
	# Phase 1: frost
	var ball: Node2D = game.main_ball
	var piece: Node2D = boss.pieces[1]
	ball.swung = false
	check(not _strike_snake(game, piece) and piece.frosted and boss.health == boss.max_health, "a ball that was not swung at bounces off its frost")
	ball.swung = true
	check(_strike_snake(game, piece) and not piece.frosted and boss.health == boss.max_health, "a swung one cracks it, and frost takes that whole hit")
	_strike_snake(game, piece)
	check(boss.health == boss.max_health - 1, "then the piece is bare and gets hurt")
	ball.melts_frost = true
	_strike_snake(game, boss.pieces[2])
	check(not boss.pieces[2].frosted and boss.health == boss.max_health - 2, "the Heated bat melts it and hurts the snake at once")
	ball.melts_frost = false
	for rank in 2: # Thermal balls, on two icy pieces
		Skills.ranks = {"thermal_ball": rank}
		for each in boss.pieces:
			each.frosted = true
		ball.item = Items.improve(Items.ITEMS["ball"][3])
		boss._melt_or_break(boss.pieces[3], ball)
		check(boss.pieces.filter(func(each): return each.frosted).size() == [boss.pieces.size() - 1, 0][rank], "a Thermal ball melts the piece it hits, and an upgraded one the whole snake")
	ball.item = {}
	Skills.clear()
	# One swing, two strong hits
	ball.boss_damage = 6
	ball.boss_hits = 0
	var strong: int = boss.health
	_strike_snake(game, piece, Vector2.UP, 6)
	_strike_snake(game, piece, Vector2.UP, 6)
	check(boss.health == strong - 12, "the first two hits after a swing have the weapon's full strength")
	_strike_snake(game, piece, Vector2.UP, 6)
	check(boss.health == strong - 13, "a third bounce back from the ceiling only deals the ball's own damage")
	ball.swing_hit(Vector2.UP, 1.0)
	_strike_snake(game, piece, Vector2.UP, 6)
	check(boss.health == strong - 19, "and the next swing brings the strength back")
	ball.boss_damage = 1
	# Phase 2: plates
	_next_snake_phase(boss)
	check(boss.phase == 1 and boss.health == ceili(boss.max_health * boss.PHASE_ENDS[0]) and boss.pieces.size() < boss.most_pieces + 1, "at the end of a phase it stops at the line and is shorter")
	check(boss.pieces[1].plated and not boss.pieces[1].frosted and not boss.pieces[0].plated, "steel covers its belly but not its head")
	var health: int = boss.health
	_strike_snake(game, boss.pieces[1], Vector2.DOWN, 4)
	check(boss.health == health and boss.pieces[1].plated, "from below its steel stops the whole hit")
	ball.brick_power = 2
	_strike_snake(game, boss.pieces[2], Vector2.DOWN, 4)
	check(boss.pieces[2].plated and boss.pieces[2].plate_damage == 1 and boss.health == health, "the Crusher maul cracks a plate")
	_strike_snake(game, boss.pieces[2], Vector2.DOWN, 4)
	check(not boss.pieces[2].plated and boss.health == health - 4, "and its second hit takes the plate off and hurts")
	ball.brick_power = 0
	_strike_snake(game, boss.pieces[2], Vector2.DOWN, 4)
	check(boss.health == health - 8, "then any weapon hurts it there")
	health -= 6
	_strike_snake(game, boss.pieces[1], Vector2.UP, 4)
	_strike_snake(game, boss.pieces[0], Vector2.DOWN, 4)
	check(boss.health == health - 10, "from above, and on the head, all of it")
	# Phase 3: the freezer
	_next_snake_phase(boss)
	var freezer: Node2D = boss.get_freezer()
	check(boss.phase == 2 and freezer != null and boss.pieces[1].plated and boss.pieces.all(func(each): return each.frosted and each.ice == 2), "the last phase has a freezer, plates, and ice on the whole body")
	health = boss.health
	var belly: Node2D = boss.pieces[1]
	ball.swung = false
	check(not _strike_snake(game, belly, Vector2.DOWN, 4) and belly.ice == 2, "a ball that was not swung at does nothing to the ice below")
	ball.swung = true
	_strike_snake(game, belly, Vector2.DOWN, 4)
	_strike_snake(game, belly, Vector2.DOWN, 4)
	check(belly.ice == 0 and belly.frosted and boss.health == health, "from below, two hits only break the ice")
	_strike_snake(game, belly, Vector2.DOWN, 4)
	check(boss.health == health, "and then the steel stops the next one")
	_strike_snake(game, belly, Vector2.UP, 4)
	check(not belly.frosted and boss.health == health, "from above one hit cracks the frost")
	_strike_snake(game, belly, Vector2.UP, 4)
	check(boss.health == health - 4, "and then all of a hit gets through")
	ball.melts_frost = true
	_strike_snake(game, boss.pieces[3], Vector2.DOWN, 4)
	check(boss.pieces[3].ice == 0 and boss.health == health - 4, "the Heated bat melts the ice below, but not the steel")
	ball.melts_frost = false
	boss.health = health
	for each in boss.pieces:
		each.frosted = false
	boss._run_freezer(boss.freeze_interval)
	check(boss.pieces.all(func(each): return each.frosted == (each != freezer)), "it brings the frost back on every other piece")
	_strike_snake(game, freezer)
	_strike_snake(game, freezer)
	check(boss.get_freezer() == null, "two hits break it")
	boss.pieces[1].frosted = false
	boss._run_freezer(20.0)
	check(not boss.pieces[1].frosted, "and then no frost comes back")
	# The end
	boss._safe_time_left = 0.0
	boss.hit(500)
	for i in 600:
		if game.chest:
			break
		await physics_frame
	check(game.chest != null and get_nodes_in_group("junk").is_empty() and get_nodes_in_group("breath").is_empty(), "it bursts and leaves a chest")

## Which attacks the Pipe Snake starts in 24 seconds of a phase, and how much of the time it stands still
func _watch_snake(phase: int) -> Dictionary:
	var game := await _open_snake()
	var boss: Node2D = game.level.boss
	for i in phase:
		_next_snake_phase(boss)
	boss.set_physics_process(true)
	var attacks := ""
	var was_breathing := false
	var icicles := 0
	var still := 0
	var safe := true
	var front: float = boss._front
	for i in 60 * 24:
		game.player.hearts = 2
		boss._calm_left = 0.0
		await physics_frame
		still += int(boss._front == front and boss._pause_left <= 0.0)
		front = boss._front
		var breathes := is_instance_valid(boss.breath)
		if breathes and not was_breathing:
			attacks += "B"
		was_breathing = breathes
		if breathes and boss.breath.state == boss.breath.BLOWING:
			safe = safe and absf(boss.get_head_place().x - boss.breath.global_position.x) < 23.0
		var now := get_nodes_in_group("junk").size()
		if now > 0 and icicles == 0:
			attacks += "I"
		icicles = now
	return {"attacks": attacks, "still": still / (60.0 * 24), "safe": safe}

## After the first phase breath and icicles take turns, and a heavy hammer gets through frost and ice
func _check_snake_turns() -> void:
	for phase in [1, 2]:
		var seen := await _watch_snake(phase)
		check(seen["attacks"].begins_with(["", "BBIBBI", "BIBIBI"][phase]), "breath and icicles take turns in phase %d (%s)" % [phase + 1, seen["attacks"]])
		check((seen["still"] < 0.25) == (phase == 2), "only in the last phase it hardly ever stops (%.0f%% of the time)" % (100.0 * seen["still"]))
		check(seen["safe"], "and each breath starts at the place it marked")
	var game := await _open_snake()
	var boss: Node2D = game.level.boss
	game.main_ball.swung = true
	game.main_ball.smashes_ice = true
	var health: int = boss.health
	_strike_snake(game, boss.pieces[1])
	check(boss.health < health and not boss.pieces[1].frosted, "the hammer hits the snake through its frost")
	_next_snake_phase(boss)
	_next_snake_phase(boss)
	health = boss.health
	_strike_snake(game, boss.pieces[1], Vector2.DOWN)
	check(boss.pieces[1].ice == 0 and boss.health == health, "and breaks its thick ice in one hit, which hurts nothing yet")

## Both bosses look at the robot before a warning (X32), and wait after a lost heart and a launch (X35)
func _check_boss_manners() -> void:
	_equip()
	for number in [4, 8]:
		var game := await open_stage(number)
		await launch()
		var boss: Node2D = game.level.boss
		check(boss._calm_left > 1.8, "boss %d gives the robot time after a launch (%.1f)" % [number, boss._calm_left])
		game = await open_stage(number)
		await _hold_ball(game)
		boss = game.level.boss
		var warning: float = boss.warning_time if number == 4 else 0.0
		for calm in [false, true]:
			boss._calm_left = 0.0
			boss._attack_in = warning + 0.1
			if calm:
				game.player.hearts = 2
				game._last_hearts = 2
				game.player.hearts_changed.emit(1)
			await frames(9)
			var warned: bool = boss._sprite.frame == 1 if number == 4 else not get_nodes_in_group("junk").is_empty()
			check(warned != calm, "boss %d %s" % [number, "waits after the robot loses a heart" if calm else "attacks when its time has come"])
			boss.clear_junk()
			await frames(3)
		boss._calm_left = 0.0
		boss._attack_in = warning + 1.0
		if number == 8:
			boss._shake_left = 0.0
		await frames(12)
		var rests: bool = boss._gaze == Vector2.ZERO if number == 4 else not boss._is_looking()
		game.player.global_position.x = 470.0
		boss._attack_in = warning + 0.3
		await frames(6)
		var looks: bool = boss._gaze.x > 0.0 if number == 4 else boss._is_looking()
		check(rests and looks, "boss %d turns its eyes to the robot just before the warning" % number)

func _check_snake_attacks() -> void:
	_equip()
	var game := await _open_snake()
	var boss: Node2D = game.level.boss
	var player: Node2D = game.player
	player.global_position.x = 320.0
	boss._drop_icicles()
	var icicles := get_nodes_in_group("junk")
	var places := icicles.map(func(each): return each.position.x)
	places.sort()
	check(places.size() == 3 and places[1] == 320.0 and places[1] - places[0] >= 100.0 and places[2] - places[1] >= 100.0, "three icicles leave room for the robot in between %s" % [places])
	await frames(50)
	check(icicles.all(func(each): return not each.falling), "they tremble for 0.8 seconds first")
	var hearts: int = player.hearts
	await frames(150)
	check(player.hearts == hearts - 1 and get_nodes_in_group("junk").is_empty(), "the one over the robot costs a heart, and the others fall into the drop")
	var icicle: Node2D = load("res://scenes/Icicle.tscn").instantiate()
	icicle.boss = boss
	icicle.position = Vector2(320, 200)
	game.level.add_child(icicle)
	icicle.send_back(1)
	var health: int = boss.health
	await frames(60)
	check(boss.health == health - 1 and not is_instance_valid(icicle), "a parry sends one back into its head")
	# The breath
	game = await _open_snake()
	boss = game.level.boss
	player = game.player
	boss.phase = 1
	boss._front = 384.0 + 200.0
	boss._place_pieces()
	boss._try_to_breathe()
	var breath: Node2D = boss.breath
	player.global_position.x = breath.global_position.x
	hearts = player.hearts
	await frames(60)
	check(breath.state == breath.WARNING and player.hearts == hearts, "its breath warns for at least a second")
	await frames(30)
	check(player.hearts == hearts - 1, "and costs a heart in the column")
	await frames(40)
	check(breath.state == breath.ICE and player.hearts == hearts - 1 and boss.breath == null, "it leaves a cold cloud, which does not hurt")
	player.velocity.x = 200.0
	await frames(3)
	var on_ice: float = player.velocity.x
	check(player._jets.iced, "the cloud ices the robot's jets")
	breath.queue_free()
	await frames(2)
	player.velocity.x = 200.0
	await frames(3)
	check(on_ice > player.velocity.x + 20.0, "the robot slides in it (%.0f, and %.0f without)" % [on_ice, player.velocity.x])
	await _check_snake_turns()
	# A real ball never gets stuck in the walls while the whole snake goes by, also at its fastest
	for last_phase in [false, true]:
		game = await open_stage(8)
		boss = game.level.boss
		await launch()
		if last_phase:
			while not boss.has_arrived():
				await physics_frame
			var slow: float = boss.get_speed()
			_next_snake_phase(boss)
			var faster: float = boss.get_speed()
			_next_snake_phase(boss)
			check(faster > slow * 1.5 and boss.get_speed() > faster * 1.2, "the snake gets faster in each phase (%.0f, %.0f, %.0f)" % [slow, faster, boss.get_speed()])
		var full: int = boss.health
		var outside := 0
		for i in 60 * 14:
			game.player.hearts = 2
			boss.health = full
			if game.state == game.State.PLAYING:
				var at: Vector2 = game.main_ball.global_position
				outside += int(at.x < 126.0 or at.x > 514.0 or at.y < 20.0)
				if at.y > 270.0: # Send it back up, so it stays near the snake
					game.main_ball.direction = Vector2(randf_range(-0.6, 0.6), -1).normalized()
			await physics_frame
		check(outside == 0, "the snake never pushes the ball out of the room (%d frames)" % outside)

## Weapons are strongest against their own world's boss (rule G10), and its valve pays for the Freeze core
func _check_valve() -> void:
	_equip()
	_give_item("weapon", 3)
	gm.current_level = 4
	var hammer: Array = [parts.get_boss_damage()]
	gm.current_level = 8
	hammer.append(parts.get_boss_damage())
	_give_item("weapon", 5)
	var heated: Array = [parts.get_boss_damage()]
	gm.current_level = 4
	heated.append(parts.get_boss_damage())
	check(hammer == [3, 3] and heated == [6, 3], "the hammer is strong against every boss, and the Heated bat most against the one of its own world %s %s" % [hammer, heated])
	Inventory.clear()
	Inventory.stages_cleared = 6
	check("valve" not in Inventory.known_materials(), "the valve stays hidden until the snake's stage opens")
	Inventory.stages_cleared = 7
	check("valve" in Inventory.known_materials() and Inventory.CHESTS[8]["valve"] == 1, "its chest holds the valve")
	Inventory.amounts = {"valve": 1, "cobalt": 8, "gold": 60}
	check(parts.can_craft("core", 3), "which pays for the Freeze core")
	_equip()
	_give_item("core", 3)
	var game := await _open_snake()
	game.level.boss.set_physics_process(true)
	game._charge = 1.0
	var speed: float = game.main_ball.current_speed()
	await tap("special_attack")
	await frames(5)
	var front: float = game.level.boss._front
	await frames(60)
	check(game.special_active and game.main_ball.current_speed() < speed * 0.7 and game.level.boss._front == front, "it slows the ball and stops the boss")
	await frames(160)
	check(not game.special_active and game.main_ball.current_speed() == speed and game.level.boss._front > front, "for 3 seconds")
	_equip()

func _check_sliding_row() -> void:
	var game := await open_stage(3)
	var row: Array = game.level._sliding_rows[0]["bricks"]
	var most := 0.0
	var least := 640.0
	for i in 900:
		for brick in row:
			most = maxf(most, brick.position.x + 16.0)
			least = minf(least, brick.position.x - 16.0)
		await physics_frame
	check(most > 480.0 and most < 495.0 and least < 160.0 and least > 145.0, "a sliding row turns before each wall (%.0f to %.0f)" % [least, most])

func _check_last_bricks() -> void:
	var game := await open_stage(1)
	var bricks: Array = game.level.get_node("Bricks").get_children()
	var target: Node2D = bricks[0]
	for brick in bricks.slice(4):
		brick.hit(9)
	await frames(3)
	var up := Vector2.UP
	var from := Vector2(320, 280)
	check(game.level.aim_at_last_bricks(from, up) == up, "the bat aims freely while more than 3 bricks are left")
	for brick in bricks.slice(1, 4):
		brick.hit(9)
	await place_ball(game, game.player.global_position + Vector2(0, -115), Vector2.DOWN)
	await tap("player_hit")
	await frames(100)
	check(game.swings == 1 and not is_instance_valid(target), "one swing sends the ball at the last brick")
	Inventory.clear()

func _check_coins() -> void:
	for stage in [1, 2, 3, 4, 5]:
		var game := await open_stage(stage)
		var coins := _find_bricks(game, 200)
		check(coins.size() == (2 if stage == 4 else 4), "stage %d starts with its coin blocks (%d)" % [stage, coins.size()])
		await launch()
		game.main_ball.launched = false
		var left: int = game.level.bricks_left
		coins[0].hit()
		await frames(3)
		check(Inventory.amounts == {"gold": 5} and game.found == {"gold": 5}, "a coin block gives 5 gold and nothing else")
		check(game.level.bricks_left == left - 1, "a coin block counts as a brick")
		Inventory.clear()

func _check_skill_points() -> void:
	Skills.clear()
	check(Skills.xp_for(1) == 4000 and Skills.xp_for(2) == 10000, "each skill point needs more experience than the last")
	Skills.add_xp(3950, 4)
	var game := await open_stage(1)
	await launch()
	check(Skills.free_points() == 0, "no skill point yet")
	_find_bricks(game, 100)[0].hit()
	await frames(3)
	check(Skills.free_points() == 1, "breaking bricks earns a skill point")
	game._end_stage(false)
	check(Skills.xp == 4050, "losing keeps the experience")
	game = await open_stage(4)
	await launch()
	game.level.boss.hit(5)
	check(Skills.xp == 4550, "hurting the boss gives experience")
	game.level.boss.hit(1, false)
	check(Skills.xp == 4650, "so does junk sent back at it")
	Skills.add_xp(9999999, 4)
	check(Skills.free_points() == Skills.MAX_POINTS, "the points stop at the maximum")
	check(not Skills.can_learn("lives", 1) and not Skills.learn("lives", 1), "a skill needs the one above it")
	var cost := 0
	for branch in Skills.TREE:
		for index in Skills.TREE[branch].size():
			var skill: Dictionary = Skills.TREE[branch][index]
			cost += skill["ranks"] * skill["cost"]
			for stat in skill.get("add", {}).keys() + skill.get("scale", {}).keys():
				check(parts.BASE.has(stat), "%s improves a stat that exists (%s)" % [skill["name"], stat])
			while Skills.learn(branch, index):
				pass
	check(Skills.free_points() == 0 and cost > Skills.MAX_POINTS, "the points do not pay for the whole tree (%d of %d)" % [Skills.MAX_POINTS, cost])
	check(Skills.is_open("balls", 2) and Skills.rank("thermal_ball") == 0 and not Skills.can_learn("balls", 3), "every ball skill is open from the start, but the Thermal ball waits for World 2")
	Skills.reset()
	check(Skills.can_learn("balls", 2) and not Skills.can_learn("balls", 3), "so a ball can be learned without the ones above it")
	Inventory.stages_cleared = 4
	check(Skills.can_learn("balls", 3), "and the Thermal ball once the player can find ice")
	check(Skills.free_points() == Skills.MAX_POINTS and Skills.ranks.is_empty(), "a reset gives every point back")
	Skills.clear()
	Inventory.clear()

## Breaks every brick of a stage, or beats its boss, without the chest
func _farm(stage: int) -> Node:
	var game := await open_stage(stage)
	await launch()
	for brick in game.level.get_node("Bricks").get_children():
		if brick.breakable:
			brick.hit(9)
	if game.level.boss:
		_beat(game.level.boss)
	await frames(2)
	return game

func _check_stage_exp() -> void:
	Skills.clear()
	var levels := []
	for stage in [1, 2, 3, 4]: # The first time through, no stage may hold anything back
		var before := Skills.xp
		await _farm(stage)
		var full: int = gm.current_score + (95 * Skills.BOSS_XP if stage == 4 else 0)
		check(Skills.xp - before == full, "the first clear of stage %d gives all its experience (%d of %d)" % [stage, Skills.xp - before, full])
		levels.append(Skills.level())
	check(levels == [2, 3, 4, 5], "one pass gives a level for each stage %s" % [levels])

	Skills.clear()
	levels = []
	var runs := []
	for stage in [1, 2, 3, 4]:
		var count := 0
		while not Skills.is_mastered(stage) and count < 20:
			await _farm(stage)
			count += 1
		runs.append(count)
		var most := Skills.xp
		var game := await _farm(stage)
		check(Skills.xp == most and game._xp_gained == 0 and game.ui.get_node("NoExpLabel").visible, "stage %d gives nothing more after %d clears" % [stage, count])
		levels.append(Skills.level())
	check(levels == [3, 4, 6, 9], "farming a stage stops at its level %s, after %s clears" % [levels, runs])

	Skills.clear()
	Skills.xp = Skills.xp_for(7)
	Skills.add_xp(500, 1)
	check(Skills.xp == Skills.xp_for(7), "an easy stage never takes experience away")
	change_scene_to_file("res://scenes/LevelSelect.tscn")
	await frames(5)
	Inventory.stages_cleared = 3
	change_scene_to_file("res://scenes/LevelSelect.tscn")
	await frames(5)
	check(current_scene.get_exp_text(3) == "No more EXP here" and current_scene.get_exp_text(4) == "EXP until robot level 9",
			"the stage list shows which stages still give experience")
	Skills.clear()
	Inventory.clear()

func _check_skill_effects() -> void:
	Skills.ranks = {"heart": 1, "life": 1, "net": 1, "legs": 2, "hands": 2}
	_give_item("armour", 1)
	var game := await open_stage(1)
	check(game.player.hearts == 4 and gm.current_lives == 4, "skills add a heart to the armour and a life")
	check(is_equal_approx(game.player.max_speed, 320.0 * 1.08 * 1.08) and is_equal_approx(game.player._hit_cooldown, 0.5 * 0.9 * 0.9), "skills make the robot and its swing faster")
	check(game._net.visible, "the safety net can be seen")
	await place_ball(game, Vector2(480, 350), Vector2(0.3, 1))
	await frames(20)
	check(gm.current_lives == 4 and game.state == 1 and game.main_ball.direction.y < 0.0 and not game._net.visible, "the safety net throws the first ball back")
	await place_ball(game, Vector2(480, 350), Vector2.DOWN)
	await frames(20)
	check(gm.current_lives == 3 and game.state == 0, "the second ball is lost")
	_equip()

	Skills.ranks = {}
	for can_dash in [false, true]:
		Skills.ranks = {"dash": 1} if can_dash else {}
		game = await open_stage(1)
		var mark: Node2D = game.player.get_node("DashMark")
		check(mark.visible == can_dash and mark.is_ready() and not mark.is_showing(), "no arrows at the feet before %s" % ["the first dash" if can_dash else "the dash is learned"])
		Input.action_press("move_right")
		await frames(12)
		Input.action_press("dash")
		var fastest := 0.0
		for i in 15:
			await physics_frame
			fastest = maxf(fastest, game.player.velocity.x)
		Input.action_release("dash")
		var trail := get_nodes_in_group("dash_trail")
		check(trail.is_empty() != can_dash and trail.all(func(copy): return copy.modulate.a == 1.0 and copy.z_index < game.player.z_index), "a dash leaves a solid trail behind the robot (%d)" % trail.size())
		await frames(12)
		check(get_nodes_in_group("dash_trail").is_empty(), "and it is gone at once")
		check((fastest > 700.0) == can_dash, "the dash %s (%.0f)" % ["is a fast burst" if can_dash else "has to be learned", fastest])
		if can_dash:
			check(game.player.velocity.x <= 320.0, "the dash ends at normal speed")
			game.player.global_position.x = 200.0
			Input.action_press("dash")
			await frames(4)
			check(game.player.velocity.x <= 320.0, "the dash needs a moment before the next one")
			Input.action_release("dash")
			var before := mark.value as float
			check(before < 0.5 and mark.is_showing(), "a dash shows and empties the arrows (%.2f)" % before)
			await frames(20)
			check(mark.value > before and not mark.is_ready(), "they fill up while it recharges (%.2f)" % mark.value)
			while not mark.is_ready() and game.player._dash_wait > 0.0:
				await physics_frame
			check(mark.is_ready() and game.player._dash_wait == 0.0, "and light up when the robot can dash again")
			await frames(50)
			check(mark.is_showing(), "they stay for a moment")
			await frames(15)
			check(not mark.is_showing(), "and vanish 1 second after the dash is ready")
			game.player.global_position.x = 200.0
			Input.action_press("dash")
			await frames(4)
			check(game.player.velocity.x > 700.0 and mark.is_showing(), "the next dash works and brings them back")
			Input.action_release("dash")
		Input.action_release("move_right")

	Skills.ranks = {"charge": 2, "special": 1, "parry": 1}
	game = await _swing_after(0)
	check(game.main_ball.bonus_damage == 2, "a power parry adds 2 damage")
	check(is_equal_approx(game._charge, 0.2 * 1.12 * 1.12), "the special bar fills faster")
	for i in 10:
		game._add_charge(0.1)
	await tap("special_attack")
	var thrown := [1] # The first Rage ball is already in the air
	game.ball_container.child_entered_tree.connect(func(_ball): thrown[0] += 1)
	var raged := 0
	for i in 300:
		game.main_ball.global_position = Vector2(320, 200)
		raged += int(game.player.raging)
		await physics_frame
	check(raged > 230 and raged < 260 and thrown[0] == 7, "Rage lasts longer and throws more balls (%d frames, %d balls)" % [raged, thrown[0]])
	Skills.clear()
	Inventory.clear()

func _check_skill_screen() -> void:
	Skills.clear()
	Skills.add_xp(Skills.xp_for(3), 4)
	change_scene_to_file("res://scenes/LevelSelect.tscn")
	await frames(5)
	check(current_scene.get_node("TabBar").get_tag(2) == "3", "the tab shows the points to spend")
	await _press_key(KEY_Q)
	await frames(5)
	check(current_scene.name == "SkillScreen" and _focused() == "Lives1", "Q opens the skill tree")
	await _press_key(KEY_ENTER)
	check(Skills.rank("net") == 0 and _focused() == "LearnButton", "Enter on a skill only leads to the button")
	await _press_key(KEY_ENTER)
	check(Skills.rank("net") == 1 and Skills.free_points() == 2 and _focused() == "Lives1", "which learns it")
	check(current_scene.get_node("Balls3").visible and not current_scene.get_node("Balls4").visible, "the Thermal ball stays a secret in World 1")
	await _press_key(KEY_ENTER)
	check(Skills.free_points() == 2 and current_scene.get_node("LearnButton").disabled, "a finished skill takes no more points")
	await _check_keys("skill tree", [KEY_D, KEY_S, KEY_S, KEY_D, KEY_S, KEY_W], ["Speed1", "Speed2", "Speed3", "Abilities3", "ResetButton", "Abilities3"])
	check(current_scene.get_note() == "Learn Long special first", "a locked skill cannot be learned, and says why")
	await _press_key(KEY_S)
	await _press_key(KEY_ENTER)
	check(Skills.free_points() == 3, "the reset button gives the points back")
	await _press_key(KEY_ESCAPE)
	await frames(5)
	check(current_scene.name == "LevelSelect", "Esc goes back to the stage list")
	Skills.clear()

# --- Consumables ---

func _brick_at(game: Node, x: float, y: float) -> Node2D:
	for brick in game.level.get_node("Bricks").get_children():
		if brick.global_position.distance_to(Vector2(x, y)) < 4.0 and not brick.is_queued_for_deletion():
			return brick
	return null

## Loads the item and swings at a ball that falls on the middle of the bat
func _shoot(game: Node) -> Node2D:
	await place_ball(game, game.player.global_position + Vector2(0, -115), Vector2.DOWN)
	await tap("use_ball")
	await tap("player_hit")
	var swings: int = game.swings
	for i in 60:
		if game.swings > swings or not game.main_ball.item.is_empty():
			break
		await physics_frame
	return game.main_ball

func _check_loading() -> void:
	Items.clear()
	var game := await open_stage(1)
	await launch()
	await tap("use_ball")
	check(game.loaded.is_empty(), "nothing to load without a special ball")
	_carry("saw", 2)
	game = await open_stage(1)
	await tap("use_ball")
	check(game.loaded["id"] == "saw" and game._loaded_icon.visible, "a special ball can be loaded before the launch")
	await tap("use_ball")
	check(game.loaded.is_empty() and Items.amount("saw") == 2, "the same key takes it out again")
	await tap("use_ball")
	await place_ball(game, Vector2(480, 350), Vector2.DOWN)
	await frames(20)
	check(game.state == 0 and game.loaded["id"] == "saw" and Items.amount("saw") == 2, "losing the ball does not waste a loaded item")
	await tap("use_ball")
	var ball := await _shoot(game)
	check(ball.item["id"] == "saw" and Items.amount("saw") == 1 and game.loaded.is_empty(), "the swing turns the ball special and uses one")
	Items.clear()

## The robot flies over an open drop, so nothing at the bottom of a room may look like a floor (rule V29): no row of
## pixels goes from wall to wall in one colour, unless it is the dark of the drop.
func _check_drops() -> void:
	for picture in ["scrapyard_drop", "cooling_plant"]:
		var room: Image = load("res://assets/backgrounds/%s.png" % picture).get_image()
		var beams := 0
		for y in range(330, 360):
			var longest := 0
			var run := 0
			for x in range(129, 512):
				var color := room.get_pixel(x, y)
				run = run + 1 if color == room.get_pixel(x - 1, y) and color.a == 1.0 and color != Color("0c0810") else 0
				longest = maxi(longest, run)
			beams += int(longest > 130)
		check(beams == 0, "nothing in %s looks like a floor (%d rows)" % [picture, beams])
	for stage in range(1, gm.STAGE_COUNT + 1):
		var level: Node = load("res://scenes/levels/Level%d.tscn" % stage).instantiate()
		check(level.has_node("Room") or level.has_node("Drop"), "stage %d has a drop below the robot" % stage)
		level.free()

## The jets burn only in a stage, and the cold ices them while the robot slides. Floating never moves what gets hit.
func _check_jets() -> void:
	var game := await open_stage(1)
	var player: Node2D = game.player
	var jets: Node2D = player._jets
	check(jets.visible, "the jets burn in a stage")
	var at := player.global_position.y
	var places := {}
	for i in 130:
		await physics_frame
		places[player._visual.position.y] = true
	check(places.size() >= 3 and player.global_position.y == at, "the robot floats up and down, but not its body (%s)" % [places.keys()])
	player.grip = 0.2
	await physics_frame
	await physics_frame
	check(not jets.iced, "the ice on the jets goes away outside the cold")
	change_scene_to_file("res://scenes/RobotScreen.tscn")
	await frames(3)
	check(not current_scene.get_node("RobotVisual/Jets").visible, "and the jets are off in the workshop")

## Every picture in the game uses only the colours in assets/palette.hex, with no half-transparent pixels.
func _check_palette() -> void:
	const FOLDER := "res://assets/sprites/"
	const UNUSED := ["paddle.png", "robot-attack-anim.png", "robot-idle-anim-2.png", "robot-idle-anim-3.png"]
	var palette := FileAccess.get_file_as_string("res://assets/palette.hex").split("\n", false)
	check(palette.size() == 42, "the palette has 42 colours (%d)" % palette.size())
	var wrong := []
	for file in DirAccess.get_files_at(FOLDER):
		if not file.ends_with(".png") or file in UNUSED:
			continue
		var image := Image.new()
		image.load_png_from_buffer(FileAccess.get_file_as_bytes(FOLDER + file))
		for y in image.get_height():
			for x in image.get_width():
				var color := image.get_pixel(x, y)
				if color.a > 0.0 and (color.a < 1.0 or not color.to_html(false) in palette) and not file in wrong:
					wrong.append(file)
	check(wrong.is_empty(), "every picture keeps to the palette %s" % [wrong])

func _check_blast_picture() -> void:
	var game := await open_stage(2)
	await _hold_ball(game)
	var bomb: Node2D = game.level.get_node("Bricks").get_children().filter(func(brick): return brick.blast_damage > 0)[0]
	var score: int = gm.current_score
	bomb.hit(9)
	await frames(1)
	var is_blast := func(node): return node.get_script() == game.Blast
	var blasts: Array = game.level.get_children().filter(is_blast)
	check(blasts.size() == 1 and blasts[0].get_index() > game.level.get_node("Bricks").get_index(), "a bomb shows a drawn explosion over the bricks")
	var frame: int = blasts[0].frame
	await frames(12)
	check(blasts[0].frame > frame and blasts[0].modulate.a == 1.0, "it changes its drawing instead of fading")
	check(is_instance_valid(game._blast_popup) and int(game._blast_popup.text) == gm.current_score - score and gm.current_score - score > 300,
		"one number adds up everything the bomb broke (%s)" % game._blast_popup.text)
	check(not is_instance_valid(game._points_popup), "and takes the place of the bomb's own number")
	await frames(90)
	check(game.level.get_children().filter(is_blast).is_empty(), "then the explosion is gone")

func _check_special_balls() -> void:
	# Explosive: one blast, with nothing special about the ball after it
	var game: Node
	var ball: Node2D
	var before: int
	var broken := []
	for rank in 2:
		Skills.ranks = {"explosive_ball": rank}
		_carry("explosive", 1)
		game = await open_stage(1)
		ball = await _shoot(game)
		ball.global_position = Vector2(304, 160)
		ball._set_direction(Vector2.UP)
		before = game.level.bricks_left
		while not ball.item.is_empty():
			await physics_frame
		await frames(2)
		broken.append(before - game.level.bricks_left)
	check(broken[0] >= 3 and broken[1] >= 7 and broken[1] <= 12 and broken[0] < broken[1], "the explosive ball breaks several bricks at once, and more when upgraded %s" % [broken])
	check(ball._sprite.texture == ball._normal_texture, "after the blast it is a normal ball")

	# Saw: two hits, or four when upgraded, each cutting the bricks beside it but not the diagonal ones
	for rank in 2:
		Skills.ranks = {"saw_ball": rank}
		Inventory.clear()
		_carry("saw", 1)
		game = await open_stage(1)
		ball = await _shoot(game)
		var hits := [0]
		ball.special_struck.connect(func(_brick): hits[0] += 1)
		ball.global_position = Vector2(304, 150)
		ball._set_direction(Vector2.UP)
		while hits[0] == 0:
			await physics_frame
		await frames(2)
		check(_brick_at(game, 304, 120) == null and _brick_at(game, 336, 120) == null and _brick_at(game, 304, 104).health == 1, "the saw cuts the bricks touching the one it hits")
		check(_brick_at(game, 272, 104) != null and _brick_at(game, 336, 104).health == 2, "the saw leaves the diagonal ones")
		for i in 600:
			if ball.item.is_empty():
				break
			if ball.global_position.y > 200.0:
				ball._set_direction(Vector2(0.4, -1))
			await physics_frame
		check(hits[0] == [2, 4][rank], "the saw lasts two hits, and four when upgraded (%d)" % hits[0])

	# Sniper: straight along the line through 3 bricks
	Inventory.clear()
	Skills.clear()
	_carry("sniper", 1)
	game = await open_stage(1)
	ball = await _shoot(game)
	before = game.level.bricks_left
	ball.global_position = Vector2(304, 160)
	ball._set_direction(Vector2.UP)
	while not ball.item.is_empty():
		await physics_frame
	await frames(1)
	check(before - game.level.bricks_left == 3 and ball.direction.y < 0.0 and ball.current_speed() < 300.0,
		"the sniper ball goes through 3 bricks and is a normal ball after them (%d)" % (before - game.level.bricks_left))

	# Upgraded, it goes through everything and is normal again at the wall
	Inventory.clear()
	Skills.ranks = {"sniper_ball": 1}
	_carry("sniper", 1)
	game = await open_stage(3)
	game.player.global_position.x = 260.0
	await frames(2)
	var golden := _brick_at(game, 272, 56)
	check(golden != null and golden.health == 3, "there is a golden brick in the way")
	await launch()
	await place_ball(game, game.player.global_position + Vector2(20, -115), Vector2.DOWN)
	await tap("use_ball")
	await frames(1)
	check(game._sight.visible and absf(game._sight.points[1].x - 280.0) < 3.0, "the sniper ball shows where it will go")
	game._show_cut(Vector2(200, 80), Vector2(232, 80), Color.WHITE)
	game._spawn_debris(Vector2(200, 80), Color.WHITE)
	var stage: Array = game.level.get_children()
	var over: Array = stage.slice(game.level.get_node("Bricks").get_index() + 1)
	check(game._sight in over and over.any(func(child): return child is Line2D and child != game._sight) and over.any(func(child): return child is CPUParticles2D),
		"the aiming line, the saw's cuts and the debris are drawn over the bricks")
	await place_ball(game, Vector2(150, 230), Vector2.DOWN)
	game.player.global_position.x = 160.0
	await frames(2)
	check(game._sight.points[1].y > 140.0, "the line stops at a solid brick, as the shot does (%.0f)" % game._sight.points[1].y)
	game.player.global_position.x = 260.0
	await place_ball(game, game.player.global_position + Vector2(20, -115), Vector2.DOWN)
	before = game.level.bricks_left
	await tap("player_hit")
	while game.main_ball.item.is_empty():
		await physics_frame
	ball = game.main_ball
	check(is_equal_approx(ball.direction.x, 0.0), "off the middle of the bat it still follows the line")
	check(ball.current_speed() > 450.0, "a sniper shot is much faster (%.0f)" % ball.current_speed())
	while not ball.item.is_empty():
		await physics_frame
	await frames(1)
	check(before - game.level.bricks_left >= 3, "it goes through several bricks, golden ones too (%d)" % (before - game.level.bricks_left))
	check(ball.current_speed() < 300.0 and ball.direction.y > 0.0, "it comes back from the wall as a normal ball")

	# The boss takes the extra damage once for each hit
	for id in ["explosive", "saw", "sniper", "thermal", "explosive+", "sniper+", "thermal+"]:
		Items.clear()
		Skills.ranks = {id.trim_suffix("+") + "_ball": int("+" in id)}
		var extra: int = {"explosive": 4, "saw": 2, "sniper": 6, "thermal": 4, "explosive+": 6, "sniper+": 10, "thermal+": 6}[id]
		id = id.trim_suffix("+")
		_carry(id, 1)
		game = await open_stage(4)
		ball = await _shoot(game)
		var boss: Node2D = game.level.boss
		for brick in game.level.get_node("Bricks").get_children():
			brick.collision_layer = 0
		ball.global_position = Vector2(boss.position.x, 175)
		ball._set_direction(Vector2.UP)
		while boss.health == boss.max_health:
			await physics_frame
		check(boss.max_health - boss.health == 1 + extra, "the %s ball hurts the boss more (%d)" % [id, boss.max_health - boss.health])
	Skills.clear()
	Items.clear()
	Inventory.clear()

func _check_repairs() -> void:
	_carry("patch", 1)
	var game := await open_stage(1)
	await launch()
	await tap("use_repair")
	check(Items.amount("patch") == 1, "a repair is not wasted at full hearts")
	game.player.take_hit()
	await tap("use_repair")
	check(game.player.hearts == 2 and Items.amount("patch") == 0, "a patch kit gives back a heart")
	game.player._safe_time_left = 0.0
	game.player.take_hit()
	await tap("use_repair")
	check(game.player.hearts == 1, "nothing happens without a kit")
	_give_item("armour", 2)
	_carry("overhaul", 1)
	game = await open_stage(1)
	await launch()
	for i in 3:
		game.player._safe_time_left = 0.0
		game.player.take_hit()
	game.player._safe_time_left = 0.0
	await tap("use_repair")
	check(game.player.hearts == 4 and game.player._safe_time_left > 1.8, "an overhaul kit gives back every heart and a moment of safety")
	_equip()
	Items.clear()
	Inventory.clear()

func _check_item_supply() -> void:
	Items.clear()
	_carry("patch", 2)
	var game := await open_stage(1)
	await launch()
	game.player.take_hit()
	await tap("use_repair")
	game._end_stage(false)
	check(Items.amount("patch") == 1, "losing does not give a used item back")
	game.get_node("StageResult")._on_retry_button_pressed()
	await frames(5)
	game = current_scene
	check(Items.amount("patch") == 1, "starting over does not either")
	await launch()
	game.player.take_hit()
	await tap("use_repair")
	gm.go_to_main_menu()
	await frames(5)
	check(Items.amount("patch") == 0, "nor does leaving")
	_carry("saw", 3)
	game = await open_stage(1)
	for i in 3:
		await _shoot(game)
		game.main_ball.end_special()
		await frames(40) # Until the next swing is ready
	game._end_stage(false)
	game = await open_stage(1)
	await tap("use_ball")
	check(Items.amount("saw") == 0 and game.loaded.is_empty(), "three used balls are gone in the next try")
	_carry("patch", 2)
	game = await open_stage(1)
	await launch()
	game.player.take_hit()
	await tap("use_repair")
	for brick in game.level.get_node("Bricks").get_children():
		brick.hit(9)
	check(Items.amount("patch") == 2 and Items.amount("explosive") == 1, "winning uses them up, and the chest holds new ones (%s)" % Items.counts)
	Items.counts["explosive"] = 3
	check(Items.open_chest(1).is_empty() and Items.amount("explosive") == 3, "a full stock takes no more")
	for slot in Items.SLOTS:
		for item in Items.ITEMS[slot]:
			check(not item["cost"].has("brass"), "%s costs no brass" % item["name"])
	Items.clear()
	Inventory.clear()

	# A new game shows no item boxes, and they stay once the player has had an item
	Items.clear()
	game = await open_stage(1)
	var boxes: Control = game.ui._quick_slots
	check(not boxes._get_item("ball")[2] and not boxes._get_item("repair")[2], "a new game shows no ball or repair box")
	await launch()
	for brick in game.level.get_node("Bricks").get_children():
		brick.hit(9)
	await _wait_for_chest(game)
	check(not boxes._get_item("ball")[2] and not boxes._get_item("repair")[2], "they stay hidden until the first chest opens")
	await frames(45)
	game.chest.hit()
	await frames(130)
	check(boxes._get_item("ball")[2] and boxes._get_item("repair")[2], "the first items bring their boxes")
	Items.use("explosive")
	game = await open_stage(1)
	check(game.ui._quick_slots._get_item("ball")[2] and game.ui._quick_slots._get_item("ball")[1] == 0, "a used up item keeps its box")
	Items.clear()
	Inventory.amounts = {"scrap": 6, "gold": 4}
	Items.craft(Items.get_selected("ball"))
	check(Items.found.has("ball") and not Items.found.has("repair"), "crafting a ball brings only the ball's box")
	Items.clear()
	Inventory.clear()

	# The screen shows the chest's items when it opens, not when the stage is won
	_carry("saw", 1)
	Items.use("saw") # An empty slot takes the ball from the chest, which must not show early either
	game = await open_stage(1)
	await launch()
	for brick in game.level.get_node("Bricks").get_children():
		brick.hit(9)
	await _wait_for_chest(game)
	var slots: Control = game.ui._quick_slots
	check(Items.amount("explosive") == 1 and slots._get_item("ball")[0]["id"] == "saw" and slots._get_item("ball")[1] == 0 and slots._get_item("repair")[1] == 0,
			"the item counts wait while the chest is closed")
	await frames(45)
	game.chest.hit()
	await frames(5)
	check(slots._get_item("ball")[1] == 0, "and until the items have come out of it")
	await frames(125)
	check(slots._get_item("ball")[0]["id"] == "explosive" and slots._get_item("ball")[1] == 1 and slots._get_item("repair")[1] == 1, "then the new items are counted")
	Items.clear()
	Inventory.clear()

func _check_item_rows() -> void:
	Inventory.amounts = {"scrap": 13, "gold": 20}
	gm.open_workshop("ball/explosive")
	await frames(5)
	for i in 2:
		await _press_key(KEY_ENTER)
		await _press_key(KEY_ENTER)
	check(Items.amount("explosive") == 2 and Inventory.amounts == {"scrap": 1, "gold": 12}, "the workshop makes special balls while the materials last")
	check(current_scene._cards[0].count == 2 and current_scene.get_node("BallButton").count == 2, "the card and the slot show how many there are")
	Items.counts["saw"] = 1
	await _press_key(KEY_D)
	check(Items.get_selected("ball")["id"] == "explosive", "looking at another ball does not take it")
	await _press_key(KEY_ENTER)
	check(Items.get_selected("ball")["id"] == "saw", "accept does")
	check(current_scene.get_node("UpgradeButton").visible, "the plate leads to the skill that makes the ball stronger")
	Skills.ranks = {"saw_ball": 1}
	current_scene._refresh()
	check(current_scene.details["name"] == "Saw ball+" and "4 times" in current_scene.details["info"] and not current_scene.get_node("UpgradeButton").visible, "an upgraded ball has a + and its own text")
	Skills.clear()
	current_scene._refresh()
	current_scene.get_node("UpgradeButton").pressed.emit()
	await frames(5)
	check(current_scene.name == "SkillScreen" and _focused() == "Balls2", "the button opens that skill")
	Items.clear()
	Inventory.clear()

func _press_pad(button: JoyButton, device := 0) -> String:
	for pressed in [true, false]:
		var event := InputEventJoypadButton.new()
		event.device = device
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await frames(2)
	var focused := root.gui_get_focus_owner()
	return String(focused.name) if focused else ""

func _tilt(axis: JoyAxis, value: float, device := 0) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	await frames(2)

func _focused() -> String:
	var focused := root.gui_get_focus_owner()
	return String(focused.name) if focused else ""

func _check_controllers() -> void:
	for found in [["Xbox Wireless Controller", "", "xbox"], ["Wireless Controller", "", "playstation"],
			["DualSense Wireless Controller", "", "playstation"], ["PS4 Controller", "1356", "playstation"],
			["Pro Controller", "", "nintendo"], ["Nintendo Switch Pro Controller", "1406", "nintendo"],
			["Some Gamepad", "", "xbox"]]:
		check(Controls.find_kind(found[0], found[1]) == found[2], "%s is a %s controller" % [found[0], found[2]])
	var controls: Node = root.get_node("MenuNavigation").get_child(0)
	controls.add_pad(0, "xbox")
	controls.add_pad(1, "nintendo")
	Inventory.stages_cleared = 1

	# Menus: the bottom button confirms on Xbox and PlayStation, the right one on Nintendo
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await frames(5)
	check(Controls.fill("{accept}") == "Enter", "the menu names keys at first")
	check(await _press_pad(JOY_BUTTON_DPAD_DOWN) == "SettingsButton", "the D-pad moves the highlight")
	var xbox_hint := Controls.fill("{accept}{tab_next}")
	check(not "Enter" in xbox_hint and not "{" in xbox_hint, "using a controller changes the hint")
	await _tilt(JOY_AXIS_LEFT_Y, 0.8)
	await _tilt(JOY_AXIS_LEFT_Y, 0.9)
	await _tilt(JOY_AXIS_LEFT_Y, 1.0)
	check(_focused() == "QuitButton", "tilting the stick moves the highlight once")
	await frames(26)
	check(_focused() != "QuitButton", "holding the stick moves it again")
	await _tilt(JOY_AXIS_LEFT_Y, 0.0)
	current_scene.get_node("Buttons/PlayButton").grab_focus()
	await _press_pad(JOY_BUTTON_A, 1)
	await frames(5)
	check(current_scene.name == "MainMenu", "the bottom button does not confirm on Nintendo")
	check(Controls.fill("{accept}{tab_next}") != xbox_hint, "each kind of controller has its own icons")
	await _press_pad(JOY_BUTTON_B, 1)
	await frames(5)
	check(current_scene.name == "LevelSelect", "the right button (A) confirms on Nintendo")
	await _press_pad(JOY_BUTTON_A, 1)
	await frames(5)
	check(current_scene.name == "MainMenu", "the bottom button (B) goes back on Nintendo")
	await _press_pad(JOY_BUTTON_A)
	await frames(5)
	check(current_scene.name == "LevelSelect", "the bottom button confirms on Xbox")
	await _press_pad(JOY_BUTTON_RIGHT_SHOULDER)
	await frames(5)
	check(current_scene.name == "RobotScreen", "the shoulder buttons change the tab")
	await _press_pad(JOY_BUTTON_LEFT_SHOULDER)
	await frames(5)
	check(current_scene.name == "LevelSelect", "in both directions")

	# A stage
	Skills.ranks["dash"] = 1
	_carry("explosive", 1)
	_carry("patch", 1)
	var game := await open_stage(1)
	var player: Node2D = game.player
	await _press_pad(JOY_BUTTON_DPAD_RIGHT)
	check(player.velocity.x == 0.0 and game.state == 0, "the D-pad does not move the robot")
	await _press_pad(JOY_BUTTON_LEFT_SHOULDER)
	check(game.loaded.get("id", "") == "explosive", "the left shoulder button loads the ball")
	await _press_pad(JOY_BUTTON_A)
	check(game.state == 1, "the bottom button launches")
	await _tilt(JOY_AXIS_LEFT_X, 0.1)
	check(player.velocity.x == 0.0, "a stick that drifts does nothing")
	await _tilt(JOY_AXIS_LEFT_X, 0.5)
	await frames(30)
	var slow: float = player.velocity.x
	await _tilt(JOY_AXIS_LEFT_X, -1.0)
	await frames(30)
	check(slow > 0.0 and player.velocity.x < -slow, "the stick moves the robot, faster when tilted more")
	await _press_pad(JOY_BUTTON_B)
	check(player._dash_wait > 0.0, "the right button dashes")
	await _tilt(JOY_AXIS_LEFT_X, 0.0)
	await _press_pad(JOY_BUTTON_X)
	check(player._cooldown_left > 0.0, "the left button swings")
	player._cooldown_left = 0.0
	await _tilt(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _tilt(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	check(player._cooldown_left > 0.0, "so does the right trigger")
	await _tilt(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	player.hearts = 1
	await _press_pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(player.hearts == 2, "the right shoulder button repairs")
	await place_ball(game, Vector2(320, 200), Vector2.UP)
	game._charge = 1.0
	var ready_label: Label = player.get_node("SpecialBar/ReadyLabel")
	check(ready_label.text == Controls.fill("{special_attack}!") and ready_label.text != "R!", "the full bar shows the controller's button")
	await _press_key(KEY_CTRL)
	check(ready_label.text == "R!", "and the key again on the keyboard")
	await _press_pad(JOY_BUTTON_Y)
	check(game.special_active, "the top button starts the special")

	# Pausing
	check(await _press_pad(JOY_BUTTON_START) == "ResumeButton" and paused, "Start pauses")
	await _press_pad(JOY_BUTTON_START)
	check(not paused, "and plays on")
	await _press_pad(JOY_BUTTON_START)
	player._dash_wait = 0.0
	await _tilt(JOY_AXIS_LEFT_X, 1.0)
	await _press_pad(JOY_BUTTON_B)
	await frames(3)
	check(not paused and player._dash_wait == 0.0, "going back closes the pause menu without a dash")
	await _tilt(JOY_AXIS_LEFT_X, 0.0)
	controls.remove_pad(1)
	check(not paused, "losing a controller nobody uses changes nothing")
	controls.remove_pad(0)
	await frames(2)
	check(paused and Controls.kind == "", "losing the one in use pauses the stage")
	await _press_key(KEY_ESCAPE)

	# Results: a dash pressed as the stage ends must not leave them
	controls.add_pad(0, "playstation")
	game._end_stage(true)
	await frames(5)
	await _press_pad(JOY_BUTTON_B)
	await frames(5)
	check(current_scene == game, "a late dash does not leave the results")
	await frames(40)
	await _press_pad(JOY_BUTTON_B)
	await frames(5)
	check(current_scene.name == "LevelSelect", "after a moment it does")
	controls.remove_pad(0)
	Skills.clear()
	Items.clear()
	Inventory.clear()

## A finger on the screen, at a place in the pixels of the stage
func _finger(index: int, at: Vector2, pressed := true) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = root.get_final_transform() * (at + PhoneScreen.get_offset())
	event.pressed = pressed
	Input.parse_input_event(event)
	await frames(2)

func _drag(index: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = root.get_final_transform() * (at + PhoneScreen.get_offset())
	Input.parse_input_event(event)
	await frames(2)

func _tap_button(button: Button) -> void:
	var at: Vector2 = button.get_global_rect().get_center() - PhoneScreen.get_offset()
	for pressed in [true, false]:
		await _finger(0, at, pressed)
		var click := InputEventMouseButton.new() # Android turns the first finger into a mouse, a test has to do it
		click.device = InputEvent.DEVICE_ID_EMULATION
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = root.get_final_transform() * (at + PhoneScreen.get_offset())
		click.global_position = click.position
		click.pressed = pressed
		Input.parse_input_event(click)
		await frames(2)

func _check_touch() -> void:
	var controls: Node = root.get_node("MenuNavigation").get_child(0)
	var phone: Node = root.get_node("MenuNavigation").get_child(1)
	var old_size := root.size
	var old_aspect := root.content_scale_aspect
	root.mode = Window.MODE_WINDOWED
	phone.start()
	Skills.ranks["dash"] = 1
	_unlock_slots(2)
	_carry_weapons([1, 2])
	_carry("explosive", 1)
	_carry("patch", 1)

	# Every shape of screen has room for every button, off the field and not over each other
	for shape in [["a phone", Vector2i(2400, 1080)], ["a short phone", Vector2i(1920, 1080)], ["a tablet", Vector2i(2560, 1600)], ["an old tablet", Vector2i(2048, 1536)]]:
		root.size = shape[1]
		await frames(3)
		var stage := await open_stage(1)
		await _finger(0, Vector2(320, 200))
		await _finger(0, Vector2(320, 200), false)
		var touch: Node = stage.ui.touch
		var area := PhoneScreen.get_area()
		var fits: bool = touch.visible and area.size.x >= 640.0 and stage.state == 0
		var names: Array = touch._places.keys()
		for button in names:
			var at: Vector2 = touch.get_place(button)
			var radius: float = touch._get_radius(button)
			fits = fits and touch.is_shown(button) and area.encloses(Rect2(at, Vector2.ZERO).grow(radius)) and at.x - radius > touch.FIELD_RIGHT
			for other in names:
				fits = fits and (button == other or at.distance_to(touch.get_place(other)) >= radius + touch._get_radius(other) + 6.0)
		check(fits, "%s has room for all touch buttons beside the field" % shape[0])
		check(is_equal_approx(root.get_screen_transform().get_scale().x, floorf(root.get_screen_transform().get_scale().x)), "%s shows whole pixels" % shape[0])

	root.size = Vector2i(2400, 1080)
	await frames(3)
	var game := await open_stage(1)
	var player: Node2D = game.player
	var touch: Node = game.ui.touch
	check(Controls.kind == Controls.TOUCH and "SWING" in game.ui.prompt_label.text and not "{" in game.ui.prompt_label.text, "with touch the prompt names the buttons on screen")
	var swing: Vector2 = touch.get_place("swing")
	await _finger(1, swing)
	await _finger(1, swing, false)
	check(game.state == 1, "the big button launches too")
	_hold_ball(game)
	await frames(20)
	var pad: Rect2 = touch._pad
	await _finger(0, pad.get_center() - Vector2(30, 0))
	await frames(20)
	check(player.velocity.x < -200.0, "a tap on the left arrow moves left")
	await _finger(1, touch.get_place("dash"))
	await _finger(1, touch.get_place("dash"), false)
	check(player._dash_wait > 0.0, "a second finger dashes")
	await _drag(0, pad.get_center() + Vector2(8, 0))
	await frames(30)
	check(player.velocity.x > 200.0, "sliding back turns around")
	# Android sends the first touch again when a finger rests for about half a second, without lifting it first
	var way: float = touch._way
	await _finger(1, swing)
	await frames(24)
	var filled: float = player.get_power_share()
	await _finger(1, swing)
	await _finger(0, pad.get_center() - Vector2(30, 0))
	check(filled > 0.3 and player.get_power_share() > filled, "a long press does not start the strength bar again")
	check(touch._way == way, "a long press on the pad does not turn the robot")
	await frames(12)
	check(player.is_power_ready() and touch._get_share("swing") > 0.56 and player._cooldown_left == 0.0, "holding the big button fills it, while the robot moves")
	await _finger(1, swing, false)
	check(player._cooldown_left > 0.0 and player._powered, "lifting the finger on gold swings with power")
	await _finger(0, pad.get_center(), false)
	await frames(30)
	check(player.velocity.x == 0.0, "lifting the thumb stops the robot")
	await _finger(1, touch.get_place("ball"))
	await _finger(1, touch.get_place("ball"), false)
	check(game.loaded.get("id", "") == "explosive", "the ball button loads the ball")
	player.hearts = 1
	await _finger(1, touch.get_place("repair"))
	await _finger(1, touch.get_place("repair"), false)
	check(player.hearts == 2, "the repair button repairs")
	var held: int = parts.in_hand
	await frames(20)
	await _finger(1, touch.get_place("swap"))
	await _finger(1, touch.get_place("swap"), false)
	check(parts.in_hand != held, "the swap button swaps")
	game._charge = 1.0
	await _finger(1, touch.get_place("special"))
	await _finger(1, touch.get_place("special"), false)
	check(game.special_active, "the special button starts the special")
	await _finger(0, pad.get_center() + Vector2(30, 0))
	await _finger(1, touch._pause.get_center())
	check(paused and not Input.is_action_pressed("move_right"), "the pause button pauses, and nothing stays pressed")
	await _finger(0, pad.get_center(), false)
	await _finger(1, touch._pause.get_center(), false)
	phone.go_back()
	await frames(5)
	check(not paused, "the phone's back button plays on")
	phone.leave()
	check(paused, "leaving the game for another app pauses it")
	phone.go_back()
	await frames(5)
	await _press_key(KEY_CTRL)
	check(not touch.visible and game.ui._quick_slots.visible, "a keyboard hides the touch buttons")

	# Menus: choosing a row or a skill with a finger never spends anything
	await _finger(0, Vector2(320, 200))
	await _finger(0, Vector2(320, 200), false)
	Inventory.clear()
	Inventory.add("scrap", 500)
	Inventory.add("crystal", 500)
	Inventory.add("brass", 500)
	Inventory.add("gold", 500)
	change_scene_to_file("res://scenes/RobotScreen.tscn")
	await frames(5)
	check(current_scene.position == PhoneScreen.get_offset() and current_scene.position.x > 0.0, "menus sit in the middle of a long screen")
	await _tap_button(current_scene.get_node("ArmourButton"))
	await _tap_button(current_scene.get_node("Card1"))
	var scrap := Inventory.amount("scrap")
	await _tap_button(current_scene.get_node("Card1"))
	check(_focused() == "Card1" and not parts.is_owned("armour", 1) and Inventory.amount("scrap") == scrap, "a tap only looks at a card")
	await _tap_button(current_scene.get_node("ActionButton"))
	check(parts.is_owned("armour", 1) and Inventory.amount("scrap") < scrap, "the button crafts it")
	Skills.clear()
	Skills.xp = 4000
	await _tap_button(current_scene.get_node("TabBar/SkillsTab"))
	await frames(5)
	check(current_scene.name == "SkillScreen", "a tap on a tab opens it")
	await _tap_button(current_scene.get_node("Speed1"))
	var skill: String = Skills.TREE["speed"][0]["id"]
	check(_focused() == "Speed1" and Skills.rank(skill) == 0, "a tap only looks at a skill")
	await _tap_button(current_scene.get_node("LearnButton"))
	check(Skills.rank(skill) == 1, "the button learns it")
	for menu in ["MainMenu", "LevelSelect", "RobotScreen", "SkillScreen"]:
		change_scene_to_file("res://scenes/%s.tscn" % menu)
		await frames(5)
		var small := current_scene.find_children("*", "Button", true, false).filter(func(button):
			return button.is_visible_in_tree() and (maxf(button.size.x, button.size.y) < 48.0 or minf(button.size.x, button.size.y) < 42.0))
		check(small.is_empty(), "every button of %s is large enough for a finger %s" % [menu, small])
	phone.go_back()
	await frames(5)
	check(current_scene.name != "SkillScreen", "the phone's back button leaves a menu")

	root.size_changed.disconnect(phone.fit)
	root.content_scale_aspect = old_aspect
	root.size = old_size
	PhoneScreen.screen_size = PhoneScreen.BASE
	PhoneScreen.safe_area = Rect2(Vector2.ZERO, PhoneScreen.BASE)
	await _press_key(KEY_CTRL)
	Skills.clear()
	Items.clear()
	Inventory.clear()

## A simple bot with human-like limits: it aims for the ball, sometimes off by a bit,
## and swings most of the time.
func _play_stage(number: int) -> void:
	var game := await open_stage(number)
	var error := 0.0
	var wants_swing := true
	var swing_distance := 92.0
	var rages := 0
	var hype_time := [0.0, 0.0, 0.0, 0.0] # Seconds at each level
	var was_falling := false
	var was_raging := false
	var phase_time := [0.0, 0.0, 0.0] # Seconds of a boss fight in each phase
	var still_time := [0.0, 0.0, 0.0] # How much of that the boss stood still
	var phase_attacks := [0, 0, 0] # Attacks it started in each phase
	var phase_hurts := [0, 0, 0] # Hearts it took in each phase
	var boss_was := Vector2.ZERO
	var hearts_were := 0
	var chest_frames := 0
	var last_health := 0
	var quiet := 0.0 # Seconds since a brick was last hit
	var longest_quiet := 0.0
	var quiet_time := 0.0
	var last_bricks_time := 0.0
	var last_machines_time := 0.0
	var arrivals := 0 # Times the ball fell into reach of the bat after a hit
	var too_soon := 0 # How many of those ended before the next swing was ready
	var arriving := false
	var was_ready := false
	var trips: Array[float] = [] # Seconds from each hit until the ball is back
	var trip := 0.0
	var swings_seen := 0
	var swaps := 0
	var defends := OS.get_cmdline_user_args().has("defend")
	var tries_power := OS.get_cmdline_user_args().has("power")
	var powers := [0]
	var hold_time := 0.65 # Seconds before the ball arrives when it presses the button
	game.player.weapon_hit.connect(func(_ball, _parried, powered): powers[0] += int(powered))
	var clumsy := OS.get_cmdline_user_args().has("clumsy") # Closer to a new player
	var junk_distance := 90.0
	var dodge_after := 0.4 # Seconds the bot takes to see the stripes of a slam
	var smashes_slam := true
	var smashed := [0, 0]
	game.player.junk_hit.connect(func(_at, parried):
		smashed[int(parried)] += 1
		junk_distance = randf_range(66.0, 105.0))
	if OS.get_cmdline_user_args().has("alone"): # To compare a stage with and without its small machines
		game.level.machine_waves.clear()
	var machines := [0, 0, 0] # Small machines that came, were broken, and hearts they cost
	game.level.machine_arrived.connect(func(_machine): machines[0] += 1)
	game.level.machine_broken.connect(func(_points, _at, _drop, _count, _radius): machines[1] += 1)
	var hearts_before := [game.player.hearts]
	game.player.hearts_changed.connect(func(hearts):
		if number not in gm.BOSS_STAGES and hearts < hearts_before[0] and not game._ball_touches:
			machines[2] += 1
		hearts_before[0] = hearts)
	var frost := [0, 0] # Layers cracked, and balls that bounced off
	game.level.frost_cracked.connect(func(_points, _at): frost[0] += 1)
	game.level.frost_melted.connect(func(_points, _at, _delay): frost[0] += 1)
	game.level.frost_held.connect(func(_at): frost[1] += 1)
	if number == 8:
		game.level.boss.frost_cracked.connect(func(_points, _at): frost[0] += 1)
		game.level.boss.frost_melted.connect(func(_points, _at, _delay): frost[0] += 1)
		game.level.boss.frost_held.connect(func(_at): frost[1] += 1)
	if number == 4:
		game.level.boss.slammed.connect(func(_at):
			dodge_after = randf_range(0.3, 0.9 if clumsy else 0.6)
			smashes_slam = randf() < (0.5 if clumsy else 0.8))
	for i in 60 * 60 * 12:
		if game.state == 2:
			break
		chest_frames += int(game.chest != null)
		if game.state == 0:
			await launch()
			continue
		if game.state == 3:
			await physics_frame
			continue
		var ball: Node2D = game.main_ball
		var player: Node2D = game.player
		var falling: bool = ball.direction.y > 0.0
		if falling and not was_falling:
			error = randf_range(-1.0, 1.0) * (42.0 if clumsy else 20.0)
			wants_swing = randf() < (0.8 if clumsy else 0.9)
			swing_distance = randf_range(66.0, 125.0) # Early, late or just right
			hold_time = 0.65 + randf_range(-0.2, 0.2) * (1.0 if clumsy else 0.5)
			var places: Array[int] = parts.get_usable_places()
			if places.size() > 1: # The widest weapon for a ball it will not reach well, or else the strongest
				var value := func(place: int) -> float:
					var stats: Dictionary = parts.get_weapon(parts.loadout[place])["stats"]
					return stats.get("weapon_reach", 1.0) if absf(error) > 25.0 else float(stats.get("boss_damage", 1) * stats.get("weapon_damage", 1))
				places.sort_custom(func(a, b): return value.call(a) > value.call(b))
				if places[0] != parts.in_hand:
					swaps += 1
					player.pick_weapon(places[0])
		was_falling = falling
		trip = 0.0 if game.swings != swings_seen else trip + 1.0 / 60.0
		swings_seen = game.swings
		if falling and player._time_in_reach.has(ball):
			if not arriving:
				trips.append(trip)
				arriving = true
				was_ready = false
			was_ready = was_ready or player._cooldown_left == 0.0 or player._balls_hit.is_empty() # A miss is the bot's own fault
		elif arriving:
			arriving = false
			arrivals += 1
			too_soon += int(not was_ready)
		var target := ball.global_position.x # Follow the ball while it rises
		if falling:
			var drop: float = player.global_position.y - (65.0 if wants_swing else 40.0) - ball.global_position.y
			var x: float = ball.global_position.x + ball.direction.x / ball.direction.y * maxf(drop, 0.0)
			target = 135.0 + pingpong(x - 135.0, 370.0) + error
		var defend := false
		for junk in get_nodes_in_group("junk"): # Step aside unless the ball is close
			if junk.returned:
				continue
			if junk.is_in_group("press"): # Leave the stripes, or swing at the jaw if it is too late
				var side: float = player.global_position.x - junk.global_position.x
				var ball_first: bool = falling and ball.global_position.y > 200.0
				if junk.state < 2 and junk._time > dodge_after and absf(side) < 82.0 and not ball_first:
					var way := signf(side) if side != 0.0 else 1.0
					if junk.global_position.x + way * 84.0 < 151.0 or junk.global_position.x + way * 84.0 > 489.0:
						way = -way
					target = junk.global_position.x + way * 88.0
				if defends and smashes_slam and junk.state == 1 and absf(side) < 75.0 and junk.global_position.y > 190.0:
					defend = true
				continue
			if defends and (not falling or ball.global_position.y < 200.0): # Swing at it instead
				var above: Vector2 = player.global_position - junk.global_position
				if absf(above.x) < 40.0 and above.y > 45.0 and above.y < junk_distance:
					defend = true
				continue
			if (not falling or ball.global_position.y < 200.0) and absf(junk.global_position.x - player.global_position.x) < 45.0 and junk.global_position.y > 180.0:
				target = player.global_position.x + (60.0 if junk.global_position.x < player.global_position.x else -60.0)
		for machine in get_nodes_in_group("machine"): # Step out of the way of a dive once its line is seen
			var ball_near: bool = falling and ball.global_position.y > 200.0
			if not defends and "_target" in machine and machine.state == machine.WARNING and machine._warned > dodge_after and not ball_near \
					and absf(machine._target.x - player.global_position.x) < 50.0:
				target = machine._target.x + (60.0 if machine._target.x < 320.0 else -60.0)
		for breath in get_nodes_in_group("breath"): # Step out of the column once it is seen
			var ball_comes: bool = falling and ball.global_position.y > 200.0
			if breath.threatens(player.global_position.x) and breath._time > dodge_after and not ball_comes:
				var way := signf(player.global_position.x - breath.global_position.x)
				if breath.global_position.x + way * 70.0 < 151.0 or breath.global_position.x + way * 70.0 > 489.0 or way == 0.0:
					way = 1.0 if breath.global_position.x < 320.0 else -1.0
				target = breath.global_position.x + way * 74.0
		var gap: float = target - player.global_position.x
		Input.action_release("move_left")
		Input.action_release("move_right")
		if absf(gap) > 6.0:
			Input.action_press("move_right" if gap > 0.0 else "move_left")
		var near: bool = ball.global_position.y > player.global_position.y - swing_distance
		var arrives := (player.global_position.y - swing_distance - ball.global_position.y) / maxf(ball.direction.y * ball.current_speed(), 1.0)
		if tries_power and falling and wants_swing and not near and not defend:
			if arrives < hold_time:
				Input.action_press("player_hit")
		elif tries_power and player._holding:
			Input.action_release("player_hit")
		elif ((falling and near and wants_swing) or defend) and i % 2 == 0:
			Input.action_press("player_hit")
		else:
			Input.action_release("player_hit")
		if game._charge >= 1.0 and not game.special_active:
			Input.action_press("special_attack")
		else:
			Input.action_release("special_attack")
		var ball_item := Items.get_selected("ball")
		var wants_item: bool = game.loaded.is_empty() and ball.item.is_empty() and Items.amount(ball_item["id"]) > 0 \
				and (game.level.boss != null or game.level.bricks_left > 8)
		if wants_item and i % 4 == 0:
			Input.action_press("use_ball")
		else:
			Input.action_release("use_ball")
		if player.hearts == 1 and i % 4 == 0:
			Input.action_press("use_repair")
		else:
			Input.action_release("use_repair")
		if game.state == 1 and number not in gm.BOSS_STAGES:
			var health := 0 # How much is left to break, to measure how often something happens
			for brick in game.level.get_node("Bricks").get_children():
				health += maxi(brick.health, 0) + int(brick.frosted) if brick.breakable else 0
			quiet = 0.0 if health != last_health else quiet + 1.0 / 60.0
			last_health = health
			longest_quiet = maxf(longest_quiet, quiet)
			quiet_time += 1.0 / 60.0 if quiet > 3.0 else 0.0
			last_bricks_time += 1.0 / 60.0 if game.level.bricks_left <= 3 else 0.0
			last_machines_time += 1.0 / 60.0 if game.level.bricks_left == 0 else 0.0
		if game.state == 1 and game.level.boss:
			var boss: Node2D = game.level.boss
			var boss_at: Vector2 = boss.get_head_place() if number == 8 else boss.position
			phase_time[boss.phase] += 1.0 / 60.0
			still_time[boss.phase] += 1.0 / 60.0 if boss_at == boss_was else 0.0
			phase_hurts[boss.phase] += maxi(0, hearts_were - game.player.hearts)
			boss_was = boss_at
			phase_attacks[boss.phase] = boss._turn
		hearts_were = game.player.hearts
		if game.state == 1 and "hype" in game:
			hype_time[game.hype.level] += 1.0 / 60.0
		if game.special_active and not was_raging:
			rages += 1
		was_raging = game.special_active
		await physics_frame
	print("stage %d: %s in %.0fs, lives %d, bricks left %d, swings %d (%d parries), blocks %d, specials %d, score %d" % [
		number, "cleared" if Inventory.stages_cleared == number else "lost", game.stage_time, gm.current_lives,
		game.level.bricks_left + get_nodes_in_group("machine").size() if number not in gm.BOSS_STAGES else (game.level.boss.health if game.level.boss else 0), game.swings, game.parries, game.blocks, rages, gm.current_score])
	print("pace: %.0f%% of the time quiet for over 3s, longest %.0fs, last 3 bricks took %.0fs, enemies after them %.0fs" % [
		100.0 * quiet_time / maxf(game.stage_time, 1.0), longest_quiet, last_bricks_time, last_machines_time])
	trips.sort()
	print("ball back before the next swing was ready: %d of %d, a tenth of the trips under %.2fs, final speed %.0f" % [too_soon, arrivals, trips[trips.size() / 10] if trips else 0.0, game.main_ball.speed if is_instance_valid(game.main_ball) else 0.0])
	print("weapon swaps %d, hits left on each %s" % [swaps, parts.loadout.map(func(key): return parts.get_weapon_uses(key))])
	if frost[0] + frost[1] > 0:
		print("frost cracked %d, held %d" % frost)
	print("power hits %d" % powers[0])
	print("hype: seconds at each level %s" % [hype_time.map(func(seconds): return roundi(seconds))])
	if number in gm.BOSS_STAGES:
		print("boss phases: seconds %s, standing still %s, hearts lost %s, attacks %s" % [phase_time.map(roundi), still_time.map(roundi), phase_hurts, phase_attacks])
	if machines[0]:
		print("machines: %d came, %d broken, %d hearts lost to them" % machines)
	print("junk smashed %d, sent back %d" % smashed)
	print("chest %.1fs, found %s, hits left on the weapon %d" % [chest_frames / 60.0, game.found, parts.get_uses("weapon", parts.equipped["weapon"])])
	check(game.state == 2, "the stage reached an end")
