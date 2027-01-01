extends CanvasLayer

const Inventory = preload("res://scripts/inventory.gd")
const Items = preload("res://scripts/items.gd")
const Controls = preload("res://scripts/controls.gd")
const PhoneScreen = preload("res://scripts/phone_screen.gd")
const TouchControls = preload("res://scripts/touch_controls.gd")
const Skills = preload("res://scripts/skills.gd")
const Settings = preload("res://scripts/settings.gd")
const Kit = preload("res://scripts/menu_kit.gd")
const ActionHint = preload("res://scripts/action_hint.gd")
const UnlockToast = preload("res://scripts/unlock_toast.gd")
const HEART_SIZE := Vector2(9, 8)

const ACTION_PLACE := Vector2(320, 238) # Between the plates of the chest and the ball on the robot
const PROMPT_BOTTOM := 246.0 # Just above the ball on the robot

const HeartTexture = preload("res://assets/sprites/heart.png")

## Where the panels go with touch: all along the left edge, since the thumbs need the lower half
const TOUCH_PLACES := {"LivesLabel": 8.0, "Hearts": 24.0, "WeaponLabel": 40.0, "LevelLabel": 56.0, "ExpBar": 70.0, "NoExpLabel": 68.0, "ScoreLabel": 82.0}
const LARGE_LIFT := 6.0 # Large letters start this much lower in their line
const LARGE_GAP := -6 # Between the lines of the material counters
const TOUCH_MARGIN := 8.0
const TOUCH_MATERIALS_WIDTH := 104.0
const UNLOCK_GAP := 6.0 # Between the material counters and the note about new gear

var _prompt := "" # With the names of actions, not of keys
var _touch_prompt := ""
var _ball_loaded := false
var touch: Control # The buttons on a touch screen
var _places := {} # Where the scene has each panel
var _boss_fill: Tween
var _action_hint := ActionHint.new()
var _unlock # The note about new gear, while it shows

@onready var score_label: Label = $ScoreLabel
@onready var lives_label: Label = $LivesLabel
@onready var stage_label: Label = $StageLabel
@onready var prompt_label: Label = $PromptLabel
@onready var weapon_label: Label = $WeaponLabel
@onready var _quick_slots: Control = $QuickSlots
@onready var _materials: GridContainer = $Materials
@onready var _material_gap := _materials.get_theme_constant("v_separation")
@onready var _hearts: Node2D = $Hearts
@onready var _banner: Label = $Banner
@onready var _boss_bar: ColorRect = $BossBar
@onready var _prompt_top := prompt_label.position.y
@onready var warning: Control = $BossWarning

func _ready() -> void:
	add_to_group("hints")
	add_to_group("screen")
	_banner.add_theme_font_override("font", Kit.Silkscreen)
	for panel in TOUCH_PLACES.keys() + ["Materials", "StageLabel"]:
		_places[panel] = get_node(panel).position
	touch = TouchControls.new()
	touch.game = get_parent()
	add_child(touch)
	fit_screen()
	warning.finished.connect(refresh_hints)
	_action_hint.position = ACTION_PLACE
	add_child(_action_hint)

## The player changed to another device, so the buttons on screen change too.
func refresh_hints() -> void:
	fit_screen()
	show_prompt(_prompt, _touch_prompt)
	update_items(_ball_loaded)

## Phones have more room at the sides, and the panels make place for the thumbs.
func fit_screen() -> void:
	offset = PhoneScreen.get_offset()
	var touching := Controls.kind == Controls.TOUCH
	var area := PhoneScreen.get_area()
	_quick_slots.visible = not touching # The buttons show the same
	for panel in _places:
		get_node(panel).position = _places[panel]
	if touching:
		for panel in TOUCH_PLACES:
			get_node(panel).position = Vector2(area.position.x + TOUCH_MARGIN, TOUCH_PLACES[panel])
	_materials.add_theme_constant_override("v_separation", LARGE_GAP if Settings.large_text else _material_gap)
	if Settings.large_text:
		for panel in _places:
			if get_node(panel) is Label:
				get_node(panel).position.y -= LARGE_LIFT
	if not touching:
		return
	_materials.position = Vector2(maxf(_places["Materials"].x, area.end.x - TOUCH_MATERIALS_WIDTH), TOUCH_PLACES["LivesLabel"])

func update_score(score: int) -> void:
	score_label.text = "Score: %s" % score

func update_lives(lives: int) -> void:
	lives_label.text = "Lives: %s" % lives

func update_level(stage: int) -> void:
	$LevelLabel.text = "Level: %d" % Skills.level()
	$ExpBar.visible = not Skills.is_mastered(stage)
	$ExpBar.queue_redraw()
	$NoExpLabel.visible = Skills.is_mastered(stage)

func update_hearts(hearts: int, max_hearts: int) -> void:
	for child in _hearts.get_children():
		child.free()
	for i in max_hearts:
		var heart := Sprite2D.new()
		heart.texture = HeartTexture
		heart.hframes = 2
		heart.centered = false
		heart.frame = 0 if i < hearts else 1
		heart.position.x = i * (HEART_SIZE.x + 2.0)
		_hearts.add_child(heart)

## `in_air` is loot that already counts but is still flying to the counter.
func update_materials(in_air := {}) -> void:
	var texts := {}
	for material in Inventory.get_ores(GameManager.current_level).filter(func(each): return Inventory.amount(each) > 0 or maxi(GameManager.current_level, Inventory.stages_cleared + 1) >= Inventory.FIRST_STAGES.get(each, 1)) + ["gold"] + in_air.keys():
		texts[material] = Inventory.amount(material) - in_air.get(material, 0)
	_materials.show_texts(texts)

func get_material_position(material: String) -> Vector2:
	return _materials.get_icon_position(material)

## A new material makes something new possible in the workshop.
func show_unlock(key: String) -> void:
	if is_instance_valid(_unlock):
		_unlock.queue_free()
	_unlock = UnlockToast.new()
	add_child(_unlock)
	_unlock.show_key(key)
	_unlock.position = Vector2(_materials.position.x - 4.0, _materials.position.y + _materials.size.y + UNLOCK_GAP)

func update_weapon() -> void:
	var uses: int = RobotParts.get_weapon_uses(RobotParts.get_held())
	weapon_label.text = RobotParts.get_part("weapon")["name"] + (" %d" % uses if uses >= 0 else "")
	weapon_label.modulate = Color("ff7a7a") if uses >= 0 and uses <= 10 else Color(1, 1, 1, 0.7)
	_quick_slots.queue_redraw()

func update_items(ball_loaded := false) -> void:
	_quick_slots.ball_loaded = ball_loaded
	_quick_slots.queue_redraw()

## Between winning a stage and opening its chest, the items in the chest stay a secret.
func hold_items() -> void:
	_quick_slots.hold_items()

## The chosen item of a slot, how many there are, and whether the player knows such items yet
func get_item(slot: String) -> Array:
	return _quick_slots._get_item(slot)

## Where the picture of an item slot is on screen
func get_item_position(slot: String) -> Vector2:
	return touch.get_place(slot) if Controls.kind == Controls.TOUCH else _quick_slots.global_position + _quick_slots.get_item_place(slot)

func release_items() -> void:
	_quick_slots.release_items()

func show_stage(text: String) -> void:
	stage_label.text = text

## From 1 to 0. A negative share hides the bar.
func show_boss_health(share: float) -> void:
	if _boss_fill:
		_boss_fill.kill()
	_boss_bar.visible = share >= 0.0
	_set_boss_share(share)

## The bar fills up while the boss comes in. The first hit stops that.
func fill_boss_health() -> void:
	show_boss_health(0.0)
	_boss_fill = create_tween()
	_boss_fill.tween_method(_set_boss_share, 0.0, 1.0, 0.8)

func _set_boss_share(share: float) -> void:
	$BossBar/Fill.size.x = (_boss_bar.size.x - 2.0) * maxf(share, 0.0)

## Marks on the boss's health bar show where its phases end.
func show_boss_phases(ends: Array) -> void:
	for share in ends:
		if share > 0.0:
			var mark := ColorRect.new()
			mark.size = Vector2(2, _boss_bar.size.y)
			mark.position.x = roundf(_boss_bar.size.x * share)
			_boss_bar.add_child(mark)

## The big message in the middle. It pops in, and an empty text hides it.
func show_banner(text: String) -> void:
	_banner.text = text
	_banner.visible = text != ""
	_banner.pivot_offset = _banner.size / 2.0
	_banner.scale = Vector2.ONE * 0.3
	create_tween().tween_property(_banner, "scale", Vector2.ONE, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## One button and what it does. An empty verb hides it.
func show_action(action: String, verb: String) -> void:
	_action_hint.show_action(action, verb)

## `text` can name actions, such as "{player_hit}" (see controls.gd). With touch the buttons have names
## of their own, so `touch_text` can be shorter.
func show_prompt(text: String, touch_text := text) -> void:
	_prompt = text
	_touch_prompt = touch_text
	if Controls.kind == Controls.TOUCH:
		text = touch_text
	prompt_label.text = Controls.fill(text)
	prompt_label.visible = text != "" and not warning.visible # One thing at a time
	prompt_label.size.y = 0.0 # As high as its lines
	prompt_label.position.y = minf(_prompt_top, PROMPT_BOTTOM - prompt_label.size.y)
