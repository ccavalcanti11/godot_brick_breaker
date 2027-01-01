extends Node
## Plays sound effects from anywhere: Sfx.play("block").

const Settings = preload("res://scripts/settings.gd")

const SOUNDS := {
	"block": "res://assets/sounds/block.wav",
	"wall": "res://assets/sounds/wall.wav",
	"swing": "res://assets/sounds/swing.wav",
	"swing_hit": "res://assets/sounds/swing_hit.wav",
	"parry": "res://assets/sounds/parry.wav",
	"crack": "res://assets/sounds/crack.wav",
	"clank": "res://assets/sounds/clank.wav",
	"frost_block": "res://assets/sounds/frost_block.wav",
	"frost_crack": "res://assets/sounds/frost_crack.wav",
	"frost_melt": "res://assets/sounds/frost_melt.wav",
	"brick_break": "res://assets/sounds/bottle-break-2.wav",
	"special_ready": "res://assets/sounds/special_ready.wav",
	"dash_ready": "res://assets/sounds/dash_ready.wav",
	"power_ready": "res://assets/sounds/power_ready.wav",
	"power_hit": "res://assets/sounds/power_hit.wav",
	"hype_up": "res://assets/sounds/hype_up.wav",
	"hype_fire": "res://assets/sounds/hype_fire.wav",
	"hype_burst": "res://assets/sounds/hype_burst.wav",
	"hype_down": "res://assets/sounds/hype_down.wav",
	"rage": "res://assets/sounds/rage.wav",
	"ball_lost": "res://assets/sounds/ball_lost.wav",
	"stage_clear": "res://assets/sounds/stage_clear.wav",
	"pickup": "res://assets/sounds/pickup.wav",
	"chest_open": "res://assets/sounds/chest_open.wav",
	"explosion": "res://assets/sounds/explosion.wav",
	"coin": "res://assets/sounds/coin.wav",
	"craft": "res://assets/sounds/craft.wav",
	"boss_hit": "res://assets/sounds/boss_hit.wav",
	"boss_die": "res://assets/sounds/boss_die.wav",
	"siren": "res://assets/sounds/siren.wav",
	"slam_warning": "res://assets/sounds/slam_warning.wav",
	"slam": "res://assets/sounds/slam.wav",
	"rivet_warning": "res://assets/sounds/rivet_warning.wav",
	"rivet_shot": "res://assets/sounds/rivet_shot.wav",
	"grab_warning": "res://assets/sounds/grab_warning.wav",
	"machine_break": "res://assets/sounds/machine_break.wav",
	"robot_hit": "res://assets/sounds/robot_hit.wav",
	"load": "res://assets/sounds/load.wav",
	"saw": "res://assets/sounds/saw.wav",
	"sniper_shot": "res://assets/sounds/sniper_shot.wav",
	"repair": "res://assets/sounds/repair.wav",
	"game_over": "res://assets/sounds/game_over.wav",
}
const VOICES := 10

@export var effects_volume_db := -10.0

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _streams := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sound in SOUNDS:
		_streams[sound] = load(SOUNDS[sound])
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_players.append(voice)
	refresh_volume()

## Call this after the volume in the settings changes.
func refresh_volume() -> void:
	for voice in _players:
		voice.volume_db = effects_volume_db + Settings.get_volume_db()

func play(sound: String, pitch_variation := 0.06, pitch := 1.0) -> void:
	var voice := _players[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _streams[sound]
	voice.pitch_scale = pitch * randf_range(1.0 - pitch_variation, 1.0 + pitch_variation)
	voice.play()
