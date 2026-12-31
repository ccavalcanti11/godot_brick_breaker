extends CanvasLayer

const Inventory = preload("res://scripts/inventory.gd")
const Items = preload("res://scripts/items.gd")
const Controls = preload("res://scripts/controls.gd")
const Skills = preload("res://scripts/skills.gd")
const PLAY_MATERIALS := ["scrap", "crystal", "brass", "gold"] # The ones a stage gives
const HEART_SIZE := Vector2(9, 8)

const PROMPT_BOTTOM := 260.0 # Just above the ball on the robot

const HeartTexture = preload("res://assets/sprites/heart.png")

var _prompt := "" # With the names of actions, not of keys
var _ball_loaded := false
var _boss_fill: Tween

@onready var score_label: Label = $ScoreLabel
@onready var lives_label: Label = $LivesLabel
@onready var stage_label: Label = $StageLabel
@onready var prompt_label: Label = $PromptLabel
@onready var weapon_label: Label = $WeaponLabel
@onready var _quick_slots: Control = $QuickSlots
@onready var _materials: GridContainer = $Materials
@onready var _hearts: Node2D = $Hearts
@onready var _banner: Label = $Banner
@onready var _boss_bar: ColorRect = $BossBar
@onready var _prompt_top := prompt_label.position.y
@onready var warning: Control = $BossWarning

func _ready() -> void:
	add_to_group("hints")
	warning.finished.connect(refresh_hints)

## The player changed to another device, so the buttons on screen change too.
func refresh_hints() -> void:
	show_prompt(_prompt)
	update_items(_ball_loaded)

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
	for material in PLAY_MATERIALS + Inventory.FIRST_STAGES.keys().filter(func(each): return each not in Inventory.BOSS_PARTS and GameManager.current_level >= Inventory.FIRST_STAGES[each]) + in_air.keys():
		texts[material] = Inventory.amount(material) - in_air.get(material, 0)
	_materials.show_texts(texts)

func get_material_position(material: String) -> Vector2:
	return _materials.get_icon_position(material)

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

## `text` can name actions, such as "{launch_ball}" (see controls.gd).
func show_prompt(text: String) -> void:
	_prompt = text
	prompt_label.text = Controls.fill(text)
	prompt_label.visible = text != "" and not warning.visible # One thing at a time
	prompt_label.size.y = 0.0 # As high as its lines
	prompt_label.position.y = minf(_prompt_top, PROMPT_BOTTOM - prompt_label.size.y)
