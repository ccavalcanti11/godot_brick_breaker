extends CanvasLayer

@onready var score_label: Label = $ScoreLabel
@onready var lives_label: Label = $LivesLabel
@onready var stage_label: Label = $StageLabel
@onready var prompt_label: Label = $PromptLabel

func update_score(score: int) -> void:
	score_label.text = "Score: %s" % score

func update_lives(lives: int) -> void:
	lives_label.text = "Lives: %s" % lives

func show_stage(number: int, stage_name: String) -> void:
	stage_label.text = "Stage %s: %s" % [number, stage_name]

func show_prompt(text: String) -> void:
	prompt_label.text = text
	prompt_label.visible = text != ""
