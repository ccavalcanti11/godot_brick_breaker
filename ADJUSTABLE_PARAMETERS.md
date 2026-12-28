# Adjustable Game Parameters

Values you can change in the Godot Inspector to tune how the game feels.

## Robot: `scenes/Player.tscn`

| Parameter | Default | What it does |
|---|---|---|
| `max_speed` | 400 | Top movement speed, in pixels per second |
| `acceleration` / `deceleration` | 2000 / 2600 | How fast the robot starts and stops |
| `weapon_size` | 110 × 56 | Size of the area a swing can hit |
| `hit_duration` | 0.2 | Seconds a swing can hit the ball |
| `hit_cooldown` | 0.5 | Seconds between the start of two swings |
| `weapon_hit_boost` | 1.5 | Ball speed multiplier after a swing |
| `swing_angle` | 28 | Aim of a swing, in degrees from vertical |
| `swing_angle_spread` | 14 | How much the hit position changes that angle |
| `rage_scale` | 1.35 | Size of the robot during Rage |

## Ball: `scenes/Ball.tscn`

| Parameter | Default | What it does |
|---|---|---|
| `speed` / `max_speed` | 400 / 800 | Starting speed and limit |
| `speed_increment` | 30 | Speed gained every interval |
| `speed_increase_interval` | 5 | Seconds between speed gains |
| `boost_fade_time` | 1 | Seconds for a swing's extra speed to fade |
| `hit_squash` / `hit_stretch` | 0.4 / 1.9 | Ball length when the bat flattens it, then as it shoots away (1 = round) |
| `hit_squash_time` | 0.08 | Seconds it stays flat; keep equal to `hitstop_duration` |
| `hit_recover_time` | 0.45 | Seconds of wobble before the ball is round again |
| `max_angle` | 75 | Flattest angle allowed, in degrees from vertical |
| `block_offset_influence` | 0.35 | How much the landing spot on the robot steers a block |
| `block_velocity_influence` | 0.2 | How much the robot's movement steers a block |
| `bounces_before_nudge` | 14 | Bounces without progress before the ball's path is changed |

## Stage rules: `scenes/Game.tscn`

| Parameter | Default | What it does |
|---|---|---|
| `block_charge` / `swing_charge` | 0.05 / 0.10 | Special bar gained per block and per swing |
| `rage_duration` / `rage_balls` | 3 / 5 | Length of Rage and how many balls it throws |
| `hitstop_duration` | 0.08 | Freeze when a swing connects, in seconds |
| `shake_decay` | 15 | How fast camera shake stops |

Lives per stage and the number of stages are constants in `scripts/game_manager.gd`.

## Bricks: `scenes/*Brick.tscn`

Each brick type has its own `health`, `points`, `breakable` and `debris_color`.

## Stages: `scenes/levels/Level1.tscn` to `Level3.tscn`

Each stage is drawn with letters in its `layout` property, one letter per brick:
`B` basic, `P` purple, `A` armoured, `S` solid (cannot break), `.` empty.
To add a stage, copy a level scene as `Level4.tscn`, raise `STAGE_COUNT` in
`scripts/game_manager.gd` and add a button to `scenes/LevelSelect.tscn`.

## Automatic checks

From the `brickbreaker` folder:

```
godot --headless --fixed-fps 60 -s tests/bot_test.gd            # checks the rules
godot --headless --fixed-fps 60 -s tests/bot_test.gd -- play 2  # a bot plays stage 2
```
