extends RefCounted
## The robot's level and its skill tree: experience, skill points and what each skill improves.
## Everything is static, so any script can use it after preloading this file.
## To add a skill, add it to TREE. Its stats must exist in BASE in robot_parts.gd.

const Inventory = preload("res://scripts/inventory.gd")
const SAVE_PATH := "user://skills.cfg"

## Fewer points than the whole tree costs, so the player has to choose. Resetting is free.
const MAX_POINTS := 8
const MAX_LEVEL := MAX_POINTS + 1 # The robot starts at level 1, and each level after that gives a point
const FIRST_POINT_XP := 4000 # Experience for the first point
const XP_GROWTH := 2000 # Each further point needs this much more than the one before
const BOSS_XP := 100 # Experience for each point of damage to the boss. A brick gives its score.

## Each stage gives experience until the robot reaches this level, and then none. So replaying
## a stage always helps with the next ones, but only the hardest stages make the robot its strongest.
## The first time through, the player is below every one of these. A new stage needs an entry here.
const STAGE_MAX_LEVELS := {1: 3, 2: 4, 3: 6, 4: MAX_LEVEL, 5: MAX_LEVEL, 6: MAX_LEVEL, 7: MAX_LEVEL, 8: MAX_LEVEL}

## Each branch goes from top to bottom, and a skill opens once the one above it has a rank.
## In a branch in OPEN_BRANCHES the skills do not depend on each other.
## A skill with a `material` stays hidden until the player can find that material.
## Every rank costs `cost` points. `add` is added to a stat and `scale` multiplies it, once per rank.
const OPEN_BRANCHES := ["balls"]
const TREE := {
	"lives": [
		{"id": "net", "name": "Safety net", "info": "The first ball that falls in a stage bounces back up", "ranks": 1, "cost": 1,
			"add": {"safety_nets": 1}},
		{"id": "heart", "name": "Spare heart", "info": "+1 heart, on top of the armour", "ranks": 1, "cost": 1,
			"add": {"hearts": 1}},
		{"id": "life", "name": "Spare robot", "info": "+1 life in every stage", "ranks": 1, "cost": 2,
			"add": {"lives": 1}},
	],
	"speed": [
		{"id": "legs", "name": "Oiled legs", "info": "Moves 8% faster per rank", "ranks": 2, "cost": 1,
			"scale": {"max_speed": 1.08, "acceleration": 1.08}},
		{"id": "hands", "name": "Fast hands", "info": "Swings again 10% sooner per rank", "ranks": 2, "cost": 1,
			"scale": {"swing_cooldown": 0.9}},
		{"id": "dash", "name": "Dash", "info": "New move: {dash} dashes to the side you are moving", "ranks": 1, "cost": 2,
			"add": {"dash": 1}},
	],
	"abilities": [
		{"id": "charge", "name": "Quick charge", "info": "The special bar fills 12% faster per rank", "ranks": 2, "cost": 1,
			"scale": {"charge_rate": 1.12}},
		{"id": "special", "name": "Long special", "info": "Specials last 35% longer, and Rage throws 2 more balls", "ranks": 1, "cost": 1,
			"add": {"rage_balls": 2}, "scale": {"special_time": 1.35}},
		{"id": "parry", "name": "Power parry", "info": "A parry adds 2 damage to the next hit instead of 1", "ranks": 1, "cost": 2,
			"add": {"parry_damage": 1}},
	],
	"weapons": [
		{"id": "holster", "name": "Side holster", "info": "+1 weapon slot. Swap weapons in a stage: {weapon_swap}", "ranks": 1, "cost": 2,
			"add": {"weapon_slots": 1}},
	],
	"balls": [ # What each one changes is in `upgrade` in items.gd
		{"id": "explosive_ball", "name": "Explosive ball+", "info": "A bigger blast with 2 damage, breaks cobalt at once. Boss: +6 instead of +4", "ranks": 1, "cost": 1,
			"add": {"explosive_ball": 1}},
		{"id": "saw_ball", "name": "Saw ball+", "info": "Stays sharp for 4 hits instead of 2", "ranks": 1, "cost": 1,
			"add": {"saw_ball": 1}},
		{"id": "sniper_ball", "name": "Sniper ball+", "info": "Goes through every brick, not just 3. Boss: +10 instead of +6", "ranks": 1, "cost": 1,
			"add": {"sniper_ball": 1}},
		{"id": "thermal_ball", "name": "Thermal ball+", "info": "Melts much more frost, also on a boss. Boss: +6 instead of +4", "ranks": 1, "cost": 1,
			"add": {"thermal_ball": 1}, "material": "ice"},
	],
}

static var xp := 0
static var ranks := {} # Rank of each learned skill, by id

# --- Levels and skill points ---

## Experience needed in total for a number of points
static func xp_for(points: int) -> int:
	return points * FIRST_POINT_XP + XP_GROWTH * points * (points - 1) / 2

static func earned_points() -> int:
	var points := 0
	while points < MAX_POINTS and xp >= xp_for(points + 1):
		points += 1
	return points

static func spent_points() -> int:
	var spent := 0
	for branch in TREE:
		for skill in TREE[branch]:
			spent += rank(skill["id"]) * skill["cost"]
	return spent

static func free_points() -> int:
	return earned_points() - spent_points()

## What the buttons that open the skill tree say
static func button_text() -> String:
	return "SKILLS (%d TO SPEND)" % free_points() if free_points() > 0 else "SKILLS"

static func level() -> int:
	return earned_points() + 1

static func stage_max_level(stage: int) -> int:
	return STAGE_MAX_LEVELS.get(stage, MAX_LEVEL)

## Has the robot learned everything a stage can teach it?
static func is_mastered(stage: int) -> bool:
	return level() >= stage_max_level(stage)

## Adds the experience earned in a stage, up to the most that stage can give.
## Returns how much was added.
static func add_xp(amount: int, stage: int) -> int:
	var added := clampi(xp_for(stage_max_level(stage) - 1) - xp, 0, amount)
	xp += added
	return added

## Such as "EXP 1200 / 6000"
static func progress_text() -> String:
	var points := earned_points()
	if points == MAX_POINTS:
		return "Highest level"
	return "EXP %d / %d" % [xp - xp_for(points), xp_for(points + 1) - xp_for(points)]

## How far the next level is, from 0 to 1
static func progress() -> float:
	var points := earned_points()
	if points == MAX_POINTS:
		return 1.0
	return inverse_lerp(xp_for(points), xp_for(points + 1), xp)

# --- Skills ---

static func rank(id: String) -> int:
	return ranks.get(id, 0)

## The first skill of a branch is always open.
static func is_open(branch: String, index: int) -> bool:
	return index == 0 or branch in OPEN_BRANCHES or rank(TREE[branch][index - 1]["id"]) > 0

static func is_known(skill: Dictionary) -> bool:
	return not skill.has("material") or Inventory.knows({skill["material"]: 1})

static func can_learn(branch: String, index: int) -> bool:
	var skill: Dictionary = TREE[branch][index]
	return is_known(skill) and is_open(branch, index) and rank(skill["id"]) < skill["ranks"] and free_points() >= skill["cost"]

static func learn(branch: String, index: int) -> bool:
	if not can_learn(branch, index):
		return false
	var id: String = TREE[branch][index]["id"]
	ranks[id] = rank(id) + 1
	save_progress()
	return true

## Gives back every spent point.
static func reset() -> void:
	ranks = {}
	save_progress()

## A stat after the learned skills have improved it
static func improve(stat: String, value: Variant) -> Variant:
	for branch in TREE:
		for skill in TREE[branch]:
			var learned := rank(skill["id"])
			if learned == 0:
				continue
			if skill.get("add", {}).has(stat):
				value += skill["add"][stat] * learned
			if skill.get("scale", {}).has(stat):
				value *= pow(skill["scale"][stat], learned)
	return value

# --- Saving ---

static func clear() -> void:
	xp = 0
	ranks = {}

static func save_progress() -> void:
	if not Inventory.saving_enabled:
		return
	var file := ConfigFile.new()
	file.set_value("skills", "xp", xp)
	file.set_value("skills", "ranks", ranks)
	file.save(SAVE_PATH)

## Call this after Inventory.load_progress(). A game from before the skill tree starts with
## one point for each stage already cleared.
static func load_progress() -> void:
	clear()
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) != OK:
		xp = xp_for(mini(Inventory.stages_cleared, MAX_POINTS))
		return
	xp = file.get_value("skills", "xp", 0)
	var saved: Dictionary = file.get_value("skills", "ranks", {})
	for branch in TREE: # Skips skills that no longer exist
		for skill in TREE[branch]:
			var learned := clampi(int(saved.get(skill["id"], 0)), 0, skill["ranks"])
			if learned > 0:
				ranks[skill["id"]] = learned
	if free_points() < 0: # The costs have changed since then
		ranks = {}
