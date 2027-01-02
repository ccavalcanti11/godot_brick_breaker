# Adjustable Game Parameters

Values you can change in the Godot Inspector to tune how the game feels.

The screen is 640×360 and scales by whole numbers. Bricks sit on a 32×16 grid.

## Weapons, armour and robot parts: `scripts/robot_parts.gd`

`BASE` holds the robot's normal stats, and `PARTS` lists the parts for each slot with only the
stats they change, the materials to craft it (`cost`), and for weapons how many hits it lasts (`uses`)
and what a repair costs (`repair`). A worn out weapon is kept and can be repaired.
A part's place in the list is also its frame in the slot's sprite sheet. The first of each slot is free.

| Stat | Default | What it does |
|---|---|---|
| `parry_window` | 0.05 | How exact a parry must be, in seconds |
| `swing_boost` | 1.5 | Ball speed multiplier after a swing |
| `power_window` | 0.24 | Share of the strength bar that is gold. With `power_fill_time` 1.0 that is 0.24 seconds |
| `power_boost` | 1.35 | Multiplies the ball's speed after a power hit, on top of `swing_boost` |
| `overheld_boost` | 1.15 | The same when the button is held past the gold. It adds no damage |
| `power_damage` | 1 | Damage a power hit adds to the ball's next hit. A parry's damage comes on top |
| `swing_reach` | 1.0 | Swing width multiplier |
| `swing_cooldown` | 0.5 | Seconds between the start of two swings |
| `max_speed` / `acceleration` | 320 / 1600 | Robot movement |
| `charge_rate` | 1.0 | Multiplier for everything that fills the special bar |
| `special` | rage | Special attack: `rage` or `pierce` |
| `rage_balls` | 5 | Balls thrown by Rage |
| `hearts` | 2 | Hits the robot's body can take before it loses a life |
| `weapon_damage` | 1 | Damage of the ball after a launch or a swing, until the body touches it |
| `boss_damage` | 1 | Multiplies that damage against the boss of the weapon's own world, which is `home` (1 if not set) |
| `away_damage` | 1 | The same against the bosses of other worlds |
| `brick_power` | 0 | After a launch or a swing, the ball goes through bricks whose `pierce_power` is this or less, until the body touches it. Crafted weapons have 1, and the Crusher maul has 2 |
| `melts_frost` | false | After a swing, the ball takes frost off and still hits the brick below. Only the Heated bat has it |
| `safe_time` | 1.0 | Seconds after a hit when nothing can hurt the robot |
| `junk_damage` | 1 | Damage of boss junk sent back by a parry |
| `radar` | false | Marks where the ball will land |
| `weapon_reach` / `weapon_cooldown` | 1.0 | Multiply the arms' `swing_reach` and `swing_cooldown` |

### Carrying several weapons

The robot starts with one weapon slot (`weapon_slots` in `BASE`). The Side holster skill (2 points) and the
Weapon rack (crafted, worn on the back) add one each, up to `CARRIED_WEAPONS` (3). The player can own up to `MAX_COPIES` (3) of each kind.
Each one has its own durability. A place without a weapon holds the starting bat. When a weapon breaks, the next
carried one takes over. A swap waits for the swing to end, and does not shorten the wait after a miss.

### The first items

Costs follow the stages: scrap comes from stage 1, crystal from stage 2 and brass from stage 3.
The first pass of stage 3 gives 11 brass: 8 gearboxes and 3 in the chest. Later ones give 3 from the chest and 6 to 8 more in 7 of 10 runs. One of each item that needs brass costs 70.

Carlos found the Crusher too easy with the first weapon on 2027-01-01, so the Spiked bat and the Long blade went from x3 and x4 to x2, and
World 1's main gear costs more. The best set (hammer and Brass plating, after the Spiked bat, Scrap plating and the blade) takes about 9
clears by an estimate from the loot, and took about 5 before.

| After | Items | What they are for |
|---|---|---|
| Stage 1 | Spiked bat (boss x2), Scrap plating (3 hearts) | A first step. One pass pays for one of them |
| Stage 2 | Long blade (boss x2, wide), Focus visor, Radar helm, arms, legs | Pick how to handle the fight |
| Stage 3 | Heavy hammer (x6 to every boss, goes through a boss's frost and breaks its thick ice in one hit with `smashes_ice`), Brass plating (4 hearts), cores | The strongest gear. Each takes more than one pass of stage 3 |
| The Crusher | Crusher maul (x4 to every boss, goes through scrap and crystal) | Clears walls faster than any other weapon. The hammer stays the best one against the boss. Repairs cost no Crusher jaw |
| Stage 5 | Heated bat (x6 to the Pipe Snake, x3 to the Crusher, melts frost), Thermal ball | About two passes pay for the bat, since one gives about 25 ice and 10 copper. The workshop shows them as locked until then |
| Stage 6 | Cobalt plating (4 hearts, and a coat of frost that takes the first hit of each life) | The first pass gives 9 cobalt, and it costs 8. The workshop shows it as locked until then |
| The Pipe Snake | Freeze core (slows the ball and stops a boss for 3 seconds) | One win gives the valve it needs. It also costs 8 cobalt and 60 gold |

## EXP, robot level and skill tree: `scripts/skills.gd`

A broken brick gives its `points` as EXP, and the boss gives `BOSS_XP` (100) for each point of damage. EXP is kept
when a stage is lost. The robot starts at level 1, and each level gives one skill point.

Each stage gives EXP only until the robot reaches the level in `STAGE_MAX_LEVELS`. After that it gives none,
but still gives materials and its chest. A new stage needs an entry there.

| Stage | EXP for a clear | Robot level after the first pass | Gives EXP until level | Boss wins at that level |
|---|---|---|---|---|
| 1 | 5800 | 2 | 3 | 78% |
| 2 | 6450 | 3 | 4 | 80% |
| 3 | 13050 | 4 | 6 | 93% |
| Boss | 11800 | 5 | 9 (highest) | 97% |
| 5 | 5200 | 6 | 9 (highest) | |

The last column is the test bot playing 160 fights with `play 4 <seed> 1 1 defend clumsy` and a skill set that
favours survival. At level 1 it wins 38%. This was measured before the Crusher had phases. See its section for
results with them.

| Value | Default | What it does |
|---|---|---|
| `MAX_POINTS` | 8 | Most skill points. The whole tree costs 21 |
| `FIRST_POINT_XP` | 4000 | EXP from level 1 to level 2 |
| `XP_GROWTH` | 2000 | How much more each further level needs |

## Special balls and repairs: `scripts/items.gd`

`ITEMS` lists the consumables. The player carries one kind of special ball (Q) and one kind of repair (E).
Q loads the bat, and the next swing that hits turns the ball special. A used item is gone, even if the stage is lost, and the workshop makes new ones.

| Value | What it does |
|---|---|
| `carry` | Most the player can own, and so the most in one stage (3 balls, 2 patch kits, 1 overhaul kit) |
| `cost` | Materials for one |
| `hits` | How many hits the ball stays special |
| `boss_damage` | Added to a hit on the boss |
| `blast_damage` / `blast_radius` | Explosive ball: damage to every brick with its middle within this many pixels |
| `saw_damage` | Damage to the bricks touching the one the saw hits (1) |
| `passes` | How many bricks a sniper shot goes through. Coins do not count |
| `melt_radius` | Thermal ball: takes the frost off every brick with its middle within this many pixels |
| `melts_boss` | It melts the whole Pipe Snake, and not only the piece it hits |
| `upgrade` | The values that change once the ball's skill is learned |
| `hearts` / `safe_time` | Hearts a repair gives back, and seconds when nothing can hurt the robot after it |

A ball starts out weak. Its skill in the `balls` branch of the skill tree (1 point each) gives it the values in `upgrade`:

| Ball | At first | Upgraded |
|---|---|---|
| Explosive | 1 damage within 40 pixels, cracks cobalt, boss +4 | 2 damage within 52 pixels, breaks cobalt, boss +6 |
| Saw | 2 hits, boss +2 for each | 4 hits, boss +2 for each |
| Sniper | Through 3 bricks, boss +6 | Through every brick, boss +10 |
| Thermal | Melts within 34 pixels, boss +4 | Melts within 80 pixels and the whole Pipe Snake, boss +6 |

A blast needs `PLATE_BLAST` damage (2, in `scripts/brick.gd`) to break cobalt through its plate. A bomb has it.

Test bot wins with 3 balls of one kind, without other skills. The upgraded balls are as strong as every ball was before the upgrades existed:

| Stage and gear | No balls | Ball | At first | Upgraded |
|---|---|---|---|---|
| The Crusher, spiked bat, scrap plating (160 fights) | 69 | Explosive | 87 | 92 |
| | | Saw | 87 | 88 |
| | | Sniper | 89 | 90 |
| The Pipe Snake, heavy hammer, Cobalt plating (160 fights) | 81 | Sniper | 87 | 110 |
| The same (400 fights) | | Thermal | 212 | 185 |
| Stage 3, spiked bat, scrap plating (80 games) | 58 | Explosive | 64 | 64 |
| | | Saw | 60 | 67 |
| | | Sniper | 57 | 52 |
| Stage 5, the same (80 games) | 63 | Thermal | 67 | 67 |
| Stage 6, the same (80 games) | 59 | Explosive | 55 | 65 |

In stage 6 the upgraded explosive ball also makes a win faster: 27 seconds instead of 36. The upgraded Thermal ball did not
help the bot. Its first 160 fights with the snake looked worse than the weak ball (70 against 89), and 240 more with other seeds showed
no clear difference (115 against 123). The hammer already hits through the snake's frost, so melting it adds little there. With the spiked bat and 3 Thermal
balls the bot won 1 of 240 fights with the snake.

`GIFTS` are the items in each stage's chest. `sniper_speed` (2.2) in `scenes/Ball.tscn` multiplies the speed of a sniper shot.

## Power hits

The clumsy bot with and without `power`, no skills or items. About 3 of 10 of its hits were power hits. It wins about as often and a little faster.

| Stage and gear | Games each | Wins, taps only | Wins with power hits | Middle win time |
|---|---|---|---|---|
| Stage 2, spiked bat, scrap plating | 30 | 29 | 27 | 22s, 19s |
| Stage 5, the same | 30 | 23 | 25 | 32s, 30s |
| The Crusher, the same, `defend` | 40 | 18 | 21 | 42s, 36s |
| The Crusher, heavy hammer, brass plating, `defend` | 40 | 35 | 35 | 31s, 29s |
| The Pipe Snake, heavy hammer, Cobalt plating, `defend` | 40 | 19 | 18 | 44s, 38s |

A person who times it better gains more than the bot does.

## Hype: `scripts/hype.gd`

A streak of good hits fills the special bar faster, raises the score and sets the ball on fire (rules H1 to H15).

| Constant | Value | What it does |
|---|---|---|
| `NORMAL_HIT` / `TIMED_HIT` / `TIMED_STREAK` | 1 / 2 / 3 | Points for a hit, for a parry or a power hit, and for one straight after another |
| `STEPS` | 0, 3, 7, 12 | Points where each level starts: no hype, Warm, Hot and On fire |
| `MULTIPLIERS` | 1, 1.25, 1.5, 2 | For the special bar and the score at each level. `HYPE_TEXTS` in `scripts/game.gd` shows them |
| `PITCH_STEP` | 0.5 | Semitones the hit sound rises with each point |

In `scripts/hype_flame.gd`, `LOOKS` sets the flame of each level: `time` (seconds of the ball's path that burn, so a
faster ball has a longer flame), `radius` at the ball and the `hottest` colour. `RISE` is how far the tail drifts up.

Hits show the level too (`scripts/hype_impact.gd`): `SPARKS` sets how many sparks fly and how fast, and `HYPE_DEBRIS` (0.25,
in `scripts/game.gd`) how much harder a brick's pieces fly with each level. On fire, each hit does `BURST_DAMAGE` (1) to the
bricks whose middle is within `BURST_REACH` (34), and the first hit on a boss after a swing does `fire_boss_damage` (1, on the ball) more.

The clumsy bot with `defend power`, and a new layout for each stage (`varied`), no skills or items. It wears the spiked bat and scrap plating,
or the heavy hammer and Cobalt plating for the Pipe Snake:

| Stage | Games each | Specials a minute, without and with hype | Wins, without and with | Games where the ball caught fire |
|---|---|---|---|---|
| 2 | 80 | 3.0, 3.6 | 75, 70 | 33 |
| 3 | 80 | 3.1, 3.7 | 57, 70 | 35 |
| 6 | 80 | 3.3, 4.1 | 64, 66 | 39 |
| The Crusher | 160 | 3.2, 4.1 | 80, 97 | 83 |
| The Pipe Snake | 160 | 2.8, 3.4 | 84, 100 | 56 |

Specials come about a fifth to a quarter more often. Both bosses got about 10 points easier for the bot, and the stages
together did not clearly change. Lower `MULTIPLIERS` if a playtest finds the bosses too easy.

The explosion and the extra boss damage were measured with the same bot and gear. It is on fire for less than a tenth of the
time, so a second test kept the ball on fire from start to end, as the best player could at most:

| Stage | Wins as usual, without and with | Wins always on fire, without and with | Seconds for a win always on fire, without and with |
|---|---|---|---|
| 1 | 34, 33 of 40 | 50, 50 of 50 | 20, 17 |
| 2 | 38, 38 of 40 | 49, 49 of 50 | 21, 15 |
| 3 | 32, 33 of 40 | 43, 48 of 50 | 24, 19 |
| 6 | 30, 30 of 40 | 49, 47 of 50 | 24, 22 |
| The Crusher | 76, 74 of 120 | 39, 41 of 60 | 36, 32 |
| The Pipe Snake | 79, 77 of 120 | 37, 39 of 60 | 32, 30 |

With 2 more damage instead of 1, the bot that is always on fire beat the Pipe Snake in 50 of 60 fights.

## Robot: `scenes/Player.tscn`

| Parameter | Default | What it does |
|---|---|---|
| `deceleration` | 2100 | How fast the robot stops |
| `hover_height` / `hover_time` | 1.5 / 2 | Pixels the robot floats up and down, and seconds for once up and down. Only the picture moves. The flames are constants in `scripts/jets.gd` |
| `dash_speed` / `dash_time` | 2.4 / 0.14 | Dash: multiplies the top speed, for this many seconds |
| `dash_delay` | 1.2 | Seconds before the next dash. The arrows at the robot's feet follow it, and vanish `READY_TIME` (1 second, in `scripts/dash_mark.gd`) after it ends |
| `TRAIL_LOOKS` / `TRAIL_LOOK_TIME` / `TRAIL_GAP` | 3 looks / 0.06 / 34 | Colours of the dash trail, seconds each one shows, and pixels between copies. These are constants in `scripts/player.gd` |
| `weapon_size` | 92 × 46 | Size of the area a swing can hit, before `swing_reach` |
| `hit_duration` | 0.2 | Seconds a swing can hit the ball |
| `power_fill_time` / `power_start` | 1.0 / 0.56 | Seconds for the strength bar to fill while the button is held, and the share of it where the gold starts. It starts once the bat is ready, and a full bar stays full |
| `show_power_after` | 0.1 | A tap shorter than this shows no bar. In this time a press also still swings at once if the ball comes near |
| `launch_wait` | 0.35 | Seconds before a new ball can be launched, so a late swing at a lost ball does not launch the next one |
| `hit_recovery` | 0.4 | Share of the delay between swings left after a swing hits the ball or junk. A miss costs all of it |
| `swing_angle` | 28 | Aim of a swing, in degrees from vertical |
| `swing_angle_spread` | 14 | How much the hit position changes that angle while moving |
| `still_angle_spread` | 35 | The same while standing still: the middle of the bat goes straight up, the ends this far to the side |
| `effort_face_time` | 0.25 | Seconds the robot's eyes still show effort after a swing or a dash |
| `hurt_face_time` | 0.6 | Seconds the robot's eyes stay crossed after it loses a heart or a life |
| `rage_scale` | 1.35 | Size of the robot's body during Rage |
| `rage_arm_scale` | 2.0 | Size of its arms and bat during Rage. The swing's reach grows with them |
| `rage_speed` | 1.15 | Movement speed multiplier during Rage |
| `rage_grow_time` / `rage_shrink_time` | 0.2 / 0.5 | Seconds the arms take to grow, and to shrink before Rage ends |

The robot flies 18 pixels higher than it stood (`Player` in `scenes/Game.tscn`, y = 327 instead of 345), which leaves
room for its jets. Test bot wins before and after, 160 games each, all with `clumsy`, and with `defend` against the bosses:

| Stage | Weapon and armour | On the floor | Flying |
|---|---|---|---|
| 1 | Starting bat, none | 81 | 69 |
| 2 | Spiked bat, scrap | 148 | 139 |
| 6 | Spiked bat, scrap | 124 | 131 |
| 4, the Crusher | Long blade, brass | 133 | 126 |
| 4, the Crusher | Heavy hammer, brass | 139 | 139 |
| 8, the Pipe Snake | Heavy hammer, Cobalt | 84 | 71 |
| 8, the Pipe Snake | Heated bat, scrap | 80 | 89 |
| All | | 789 of 1120 | 764 of 1120 |

No gap is larger than chance, so nothing was tuned.

## Ball: `scenes/Ball.tscn`

| Parameter | Default | What it does |
|---|---|---|
| `speed` / `max_speed` | 270 / 440 | Starting speed and limit |
| `speed_increment` | 15 | Speed gained every interval |
| `speed_increase_interval` | 5 | Seconds between speed gains |
| `brick_speed_gain` | 9 | Speed gained for each brick hit, shrinking to 0 near the limit |
| `boost_fade_time` | 1 | Seconds for a swing's extra speed to fade |
| `hit_squash` / `hit_stretch` | 0.4 / 1.9 | Ball length when the bat flattens it, then as it shoots away (1 = round) |
| `hit_freeze_time` / `parry_freeze_time` | 0.15 / 0.2 | Seconds the ball, bat and robot freeze with the ball crushed. A power hit uses the second one |
| `hit_stretch_time` | 0.09 | Seconds to spring from flat to stretched |
| `hit_recover_time` | 0.6 | Seconds of wobble before the ball is round again |
| `max_angle` | 75 | Flattest angle allowed, in degrees from vertical |
| `block_offset_influence` | 0.35 | How much the landing spot on the robot steers a block |
| `block_velocity_influence` | 0.2 | How much the robot's movement steers a block |
| `pierce_boss_bonus` | 2 | Multiplies the damage to the boss during Pierce |
| `bounces_before_nudge` | 14 | Bounces without progress before the ball's path is changed |

## Stage rules: `scenes/Game.tscn`

| Parameter | Default | What it does |
|---|---|---|
| `block_charge` / `swing_charge` / `parry_charge` | 0.05 / 0.10 / 0.20 | Special bar gained per block, swing and parry. Hype multiplies it |
| `freeze_duration` / `freeze_ball_speed` | 3 / 0.55 | Length of the Freeze special, and the share of its speed the ball keeps |
| `rage_duration` / `pierce_duration` | 3 / 2.5 | Length of each special attack, in seconds |
| `shake_decay` | 15 | How fast camera shake stops |
| `banner_time` | 1.8 | Seconds the "stage clear" message shows before the chest drops in |
| `chest_position` | 320, 110 | Where the chest hangs |
| `loot_pieces` / `loot_gap` | 12 / 0.04 | Most icons per material flying out of it, and seconds between them |
| `plate_time` / `prize_time` | 1.3 / 1.3 | Seconds the names of the items show, and a boss part in large |
| `ball_back_time` | 0.35 | Seconds the ball takes from the chest back to the robot |

Lives per stage and the number of stages are constants in `scripts/game_manager.gd`.

## Bricks: `scenes/*Brick.tscn`

Each brick type has its own `health`, `points`, `breakable`, `debris_color` and `drop`.
`drop` is the only material the brick can give, and it always gives it: scrap from scrap bales (`Brick`), crystal
from crystal clusters (`PurpleBrick`), brass from gearboxes (`ArmouredBrick`) and gold from coin stacks (`CoinBrick`).
In World 2, ice comes from `IceBrick`, copper from `CopperBrick` and cobalt from `CobaltBrick`.

A brick breaks into pieces of its material. `DEBRIS` in `scripts/game.gd` sets how they fly: `speed`, `spread`
(degrees around straight up), `gravity`, `spin` and `time`. `debris_color` is for bricks that give no material.

The picture of a brick has one row for each drawing of its type, and the scene's `vframes` says how many. To add a
drawing, add a row. `level.gd` picks them so that neighbours differ, and always the same way for a stage.

A bomb brick has `blast_damage` (2): what it deals to every brick around it. A coin block has
`drop_count` (5): the gold it gives.

`pierce_power` is the `brick_power` a weapon needs to send the ball through the brick (scrap bale: 1, crystal cluster: 2).
At 0 (coin blocks) every ball goes through, whatever hit it last. At -1 (the default) no weapon is enough. Hits to break each brick:

| Weapon | Coin stack | Scrap bale, ice | Crystal cluster, copper pipes | Gearbox |
|---|---|---|---|---|
| Starting bat | goes through | 1 | 2 | 3 |
| Spiked bat, Long blade | goes through | goes through | 2 | 3 |
| Heavy hammer | goes through | goes through | 1 | 2 |
| Heated bat | goes through | goes through | 2 | 3 |
| Crusher maul | goes through | goes through | goes through | 3 |
| Pierce special, with any weapon | goes through | goes through | goes through | goes through |

Cobalt (`CobaltBrick`) breaks in 1 hit from above or the side. Its plate stops a ball from below. With
`brick_power` 2, the Crusher maul, the first hit cracks the plate (`cracked_texture`) and the second breaks the brick. A weak explosive ball cracks it too. After that any ball breaks the brick from below. A brick has a plate when its scene has a `bare_texture`, the picture without it.

A freezer (`FreezerBrick`) has 2 health and gives 3 ice. `freeze_interval` (6) is how many seconds pass between two
times it puts the frost back, and `freeze_warning` (1, on the level) is how long it glows before. It only counts while
the ball is in play, and it stops when 3 bricks are left.

Ice bricks (`IceBrick`) give ice, and act like scrap bales: 1 hit, or straight through with a crafted weapon.

Frost is a layer on a brick, not a brick of its own. A small letter in a stage's `layout` puts it there. It takes one
whole hit from a ball the bat has hit, a blast or a Rage ball, and gives `FROST_POINTS` (50, in `scripts/brick.gd`).
Any other ball bounces off. The last bricks of a stage lose their frost. A brick type can be frosted once its scene has
a `frost_texture`, with the same number of drawings as its own picture. Only copper pipes have one, and `FROSTY` in `level_maker.gd` lists them.

A cold hit breaks frost into shards with a small shake. Heat melts it: a heat wave bends the picture, and drops and
steam come off the brick. These values change only the look, and are on the Game node in the Inspector:

| Name | Now | What it does |
|---|---|---|
| `bat_wave_reach` | 30 | How far the Heated bat's wave goes, in pixels. Keep it near one brick, because it melts only the brick it hits |
| `bat_wave_time` | 0.25 | Seconds until that wave is at its full size |
| `thermal_wave_time` | 0.35 | The same for the Thermal ball. Its wave reaches as far as `melt_radius`, and each brick turns bare as the wave passes |

The number of shards, drops and steam puffs is in `FROST_BITS`, in `scripts/game.gd`.

The Heated bat itself also steams. It only changes the look, for any weapon with `melts_frost`. The values are on the
`BatSteam` node in `scenes/Player.tscn`:

| Name | Now | What it does |
|---|---|---|
| `puffs`, `puff_time` | 10, 0.8 | Puffs in the air at the same time, and the seconds each one lasts |
| `burst_puffs`, `parry_puffs`, `burst_time` | 12, 18, 0.5 | The burst when the bat hits the ball or a boss attack |
| `glow_time` | 0.35 | Seconds the bat's head stays hot after a hit |
| `pulse_time` | 0.5 | Seconds between two changes of the heating wire at rest |

What the chests hold is in `CHESTS` in `scripts/inventory.gd`.

## The chest: `scenes/Chest.tscn`

| Parameter | Default | What it does |
|---|---|---|
| `drop_time` | 0.34 | Seconds the chains take to lower it |
| `jiggle_time` / `jiggle_depth` / `jiggle_sway` | 1.0 / 13 / 6 | Seconds it bounces after it lands, and how many pixels down and to the sides at most, before it calms down |
| `struck_time` | 0.12 | Seconds everything stands still when the ball breaks the lock |
| `opening_time` | 0.07 | Seconds the lid is half open |

The looks are in `KINDS` in `scripts/chest.gd`: a sheet of 6 drawings of 72×64 (closed, rattling, struck, opening, open, empty), the
lock in `chest_locks.png`, and three broken bits.

## The Crusher: `scenes/Boss.tscn`

| Parameter | Default | What it does |
|---|---|---|
| `max_health` | 95 | Damage needed to beat it |
| `speed` / `travel` | 45 / 128 | How fast and how far it slides |
| `attack_interval` / `warning_time` | 3.6 / 0.7 | Seconds between attacks, and of glowing eyes before one |
| `hit_safe_time` | 0.35 | Seconds after a hit when it takes no damage |
| `phase_speeds` | 1, 1.7, 2.2 | Multiply its speed in each phase |
| `ATTACKS` | J, SSJ, JSS | The order of its attacks in each phase: J is junk and S a slam |
| `rest_times` | -, 0.5, 0 | Seconds from the end of an attack to the next warning, in the second and third phase |
| `junk_speeds` | 150, 190, 220 | Speed of its junk in each phase |
| `aim_times` | -, 0.6, 0.2 | It slides over the robot before a slam. This is the most extra time, in seconds, that the slam waits for it to get there, in each phase |
| `zone_wait` | 0.15 | In the second phase, once the stripes are done, the jaw may wait for the ball. It falls this many seconds after the robot is under it |
| `open_damage` | 2 | Multiplies the ball's damage from the moment the jaw falls until it is back. The stripes before it do not count |
| `phase_pause` | 1 | Seconds without attacks or damage between two phases |
| `death_blasts` | 5 | Small blasts before it bursts into pieces |
| `death_freeze` | 0.25 | Seconds it stands still and white before the last blast |
| `chest_kind` | crusher | The chest it leaves, from `KINDS` in `scripts/chest.gd` |
| `ball_margin` | 0.4 | An attack waits if it would land this close to the ball's return, in seconds. The Crusher's last phase ignores it |
| `look_time` | 0.4 | Seconds it looks at the robot before a warning |
| `hurt_calm` / `launch_calm` | 1 / 2 | Seconds without a new warning after the robot loses a heart, and after each launch |
| `hidden_part` / `lurk_speed` | 74 / 32 | Pixels of it above the ceiling before the launch, and how fast its jaw sinks into view |
| `drop_speedup` | 1500 | How hard it falls into the room at the launch |

The alarm before every boss is `scripts/boss_warning.gd`: `flashes` (4), `flash_time` (0.5 seconds each) and `lit_share`
(0.65 of that time lit). Keep `flash_time` above 0.34, because of rule V27.

The fight has three phases, and damage stops at the end of each one. `PHASE_ENDS` in `scripts/boss_base.gd` sets them for every boss:

| Health | Attack |
|---|---|
| 100% to 70% | One piece of junk, aimed at the robot |
| 70% to 35% | The slam: hazard stripes mark the lane below the boss, then its jaw falls through it. After two slams, one piece of junk |
| 35% to 0% | Two pieces of junk and then two slams, without a rest, and it moves fastest |

`scenes/BossPress.tscn` is the falling jaw: `warning_time` (0.9 seconds of stripes), `drop_speed` (650), `rest_time`
(0.1 seconds at the bottom), `rise_speed` (1000) and `knocked_speed` (1100, after a swing hits it). A swing knocks the
jaw back up, and a parry also deals `junk_damage` to the boss.

Test bot wins, with `play 4 <seed> <weapon> <armour> defend clumsy`. "Before" is the fight without phases:

| Gear and skills | Before | With phases |
|---|---|---|
| Spiked bat, scrap plating | 60 of 160 | 57 of 160 |
| The same, with 8 points in survival and speed skills | 37 of 40 | 33 of 40 |
| Long blade, scrap plating | 24 of 40 | 26 of 40 |
| Heavy hammer, brass plating | 35 of 40 | 34 of 40 |
| Crusher maul, brass plating | | 29 of 40 |

With the faster last two phases, at 160 fights each: heavy hammer and brass plating 129 (132 before), spiked bat and
scrap plating 60 (58 before). With its eyes on the robot and the waits: 133 and 64.
With the slam aimed at the robot: 131 and 70.

On 2027-01-01 Carlos found both bosses too easy. The Crusher used to stand still for two thirds of the second phase, and took double damage
all that time. With the numbers above (`defend clumsy power`, 160 fights each):

| Gear | Wins before | Wins after | Middle win time, before and after |
|---|---|---|---|
| Spiked bat, scrap plating | 98 | 70 | 33 s, 36 s |
| Heavy hammer, brass plating | 136 (of 159) | 126 | 25 s, 28 s |

Attacks in 20 seconds of each phase, when nothing interrupts it: 5, 10 and 13 (it was about 8 in the second phase).

On 2027-01-02 the slam stopped waiting for the ball in the last phase, and waits less in the second. The bot, same settings, 160 fights each:

| Gear | Wins before | Wins after | Attacks in the last phase of a win, before and after |
|---|---|---|---|
| Spiked bat (now boss x2), scrap plating | 30 | 48 | 5.3, 8.4 |
| Heavy hammer, brass plating | 124 (of 158) | 129 | 3.2, 4.7 |

It attacks about half as often again in the same time, but that is not harder for the bot: each slam also opens the Crusher to double damage.

After the Spiked bat and the Long blade went to x2 on the same day, 80 fights each, without skills or items. The steady bot is `defend power`, and the
clumsy one `defend clumsy`:

| Gear | Steady bot | Clumsy bot |
|---|---|---|
| Spiked bat, scrap plating | 36 of 80 (51 of 60 with x3) | 5 of 80 (17 of 60 with x3) |
| Long blade, scrap plating | 48 of 80 (55 of 60 with x4) | not measured |
| Heavy hammer, scrap plating | 57 of 60, not changed | not measured |

`BODIES` and `JAWS` in `scripts/boss.gd` are its drawings for each phase: whole, cracked and broken.

`scenes/BossJunk.tscn` has the speed of junk knocked back by a
parry (`return_speed` 380).

## The Pipe Snake: `scenes/PipeSnake.tscn`

It shares `max_health` (80), `hit_safe_time` (0.5), `phase_pause`, `death_freeze`, `chest_kind`, `ball_margin`,
`look_time`, `hurt_calm` and `launch_calm` with the Crusher.

| Parameter | Default | What it does |
|---|---|---|
| `most_pieces` / `fewest_pieces` | 9 / 4 | Pieces behind its head, with full health and near the end |
| `speed` / `last_speed` | 42 / 84 | How fast it goes, at its longest and at its shortest |
| `peek` / `peek_speed` | 68 / 36 | How far its head looks out of the pipe before the launch, and how fast it gets there |
| `entrance` / `entrance_speed` | 250 / 380 | How far it shoots into the room at the launch, and how fast |
| `phase_speeds` | 1, 1.7, 2.6 | Multiply its speed in each phase |
| `ATTACKS` | I, BBI, BI | The order of its attacks in each phase: B is breath and I icicles |
| `icicle_rests` | 4, 2.6, 2 | Seconds from the icicles to the next attack, in each phase. They need about 2 to land |
| `breath_rests` | -, 1.8, 0.8 | Seconds from the end of a breath to the next attack |
| `ice_times` | -, 3, 2.5 | Seconds the cold cloud stays after a breath. Keep it short enough that there are never three dangers (X28) |
| `breath_aim_time` | 1 | Most seconds a breath waits for its mouth to get over the robot |
| `shake_time` | 0.4 | Seconds its head shakes when icicles come loose |
| `icicle_gap` | 104 | Pixels between two icicles |
| `full_hits` | 2 | Hits at full strength after each swing. Later bounces lose the weapon's `boss_damage`. Special balls and Pierce keep theirs |
| `plate_hits` | 2 | Hits from below until a plate falls off for the rest of the fight. Only a weapon with `brick_power` 2, the Crusher maul, can do it, and the last hit also hurts. Special balls and Pierce go through plates |
| `ice_layers` | 2 | Hits from below until the ice there is gone, in the last phase |
| `freezer_health` | 2 | Hits until its freezer breaks |
| `freeze_interval` / `freeze_warning` | 3 / 1 | Seconds between two freezes, and of glowing before one |

| Health | Lesson | Attack |
|---|---|---|
| 100% to 70% | Frost on every piece (stage 5) | Three icicles, one of them over the robot |
| 70% to 35% | Plates below stop every hit: hit it from above, or on the head, or break them with the Crusher maul (stage 6) | Cold breath, which leaves a cloud that ices the robot's jets. After two breaths, icicles |
| 35% to 0% | All of it at once: thick ice and steel below, and frost on top. A freezer brings the ice back until it breaks (stage 7) | Breath and icicles, in turns. It swims on to the marked place during the warning, and only stops to blow |

`scenes/Icicle.tscn` has `warning_time` (0.9), `fall_speedup` (420), `max_speed` (330) and `return_speed` (380, after a
parry). `scripts/snake_breath.gd` has `warning_time` (1.2), `blow_time` (0.6) and `grip` (0.22, the share
of its grip the robot keeps in the cold cloud). `scripts/lane_mark.gd` draws the lanes that warn of a slam, an icicle and the breath.

Test bot wins, with `play 8 <seed> <weapon> <armour> defend clumsy`, without skills or items:

| Gear | Wins | Middle time of a win |
|---|---|---|
| Spiked bat, scrap plating | 5 of 80, not measured again | 59 s |
| Spiked bat, Cobalt plating | 18 of 80, not measured again | 72 s |
| Heavy hammer, Cobalt plating | 81 of 160 (29 before `smashes_ice` and x6) | 43 s |
| Crusher maul, Cobalt plating | 17 of 160 (49 before the last phase took turns) | 55 s |
| Heated bat, scrap plating | 83 of 160 (96 before the last phase took turns) | 34 s |
| Heated bat, Cobalt plating | 56 of 80 (72 before) | 34 s |

After the more aggressive second and third phases of 2027-01-01, with `defend clumsy power`, 160 fights each:

| Gear | Wins before | Wins after | Middle win time, before and after |
|---|---|---|---|
| Heavy hammer, Cobalt plating | 91 | 83 | 33 s, 33 s |
| Heated bat, scrap plating | 110 | 112 | 25 s, 24 s |

For the bot the snake is faster but not clearly harder. A smaller `ball_margin` (0.25) changed neither boss for it (60 fights each).

## Stages: `scenes/levels/Level1.tscn` to `Level8.tscn`

Each stage is drawn with letters in its `layout` property, one letter per brick:
`B` scrap bale, `P` crystal cluster, `A` gearbox, `X` bomb, `C` coin, `S` solid (cannot break), `I` ice,
`U` copper pipes, `K` plated cobalt, `Z` freezer, `.` empty.
A small letter is the same brick under frost: `u`.
A row that starts with `~` slides from side to side. A full row is 12 letters wide.
`Level4.tscn` and `Level8.tscn` are the boss stages: a stage with a `Boss` node ends when the boss is beaten.

| Parameter | Default | What it does |
|---|---|---|
| `top` | 56 (boss: 158) | Height of the first row |
| `max_ball_speed` | 440 (boss: 340) | Fastest the ball gets, before a swing's boost. This replaces the ball's own `max_speed` |
| `slide_speed` | 40 | Speed of the sliding rows |
| `blast_delay` | 0.09 | Seconds between two bombs of a chain |
| `last_bricks` | 3 | With this many left, they glow and every bat hit aims at one it can reach |

Stage 5 is the first of World 2. Its `Room` is the picture behind the bricks, with a `z_index` below the robot's. The bot
plays it with `play 5 <seed> <weapon> <armour> clumsy`, 40 games each:

| Gear and skills | Clears | Median time |
|---|---|---|
| Starting bat, no armour | 17 of 40 | 36 s |
| Spiked bat, scrap plating | 25 of 40 | 32 s |
| The same, with the Safety net and Spare heart skills | 38 of 40 | 32 s |
| Heavy hammer, brass plating | 38 of 40 | 26 s |

Stages 6 and 7, played the same way:

| Stage | Gear, no skills | Clears | Median time |
|---|---|---|---|
| 6 | Spiked bat, scrap plating | 56 of 80 | 36 s |
| 6 | Heated bat, scrap plating | 28 of 40 | 36 s |
| 7 | Spiked bat, scrap plating | 52 of 80 | 43 s |
| 7 | Heated bat, scrap plating | 27 of 40 | 38 s |
| 6 | Crusher maul, scrap plating | 68 of 80 (72 before its 2 hits on cobalt) | 27 s |
| 7 | Crusher maul, scrap plating | 67 of 80 (67 before) | 31 s |

In stage 5, with scrap plating and no skills, 80 games each: spiked bat 60, the same with 3 Thermal balls 70, Heated bat 77. Against
the Crusher the Heated bat wins as often as the spiked bat (24 of 78 and 24 of 80).

The walls are in `scenes/LevelBoundaries.tscn`. If you move them, also change `LEFT` and `RIGHT` in `scripts/level.gd`.

### Layouts that change each run: `scripts/level_maker.gd`

The first try of a stage uses `layout`. From the second try on, the bricks are shuffled into one of its `blueprints`
([how to draw one](LEVEL_GENERATION.md)). Set these in each stage's scene:

| Parameter | What it does |
|---|---|
| `blueprints` | Shapes drawn by hand. `#` is wall, `f` is wall under frost, `?` is a spot for a bomb or a coin, `=` is a place for the rare ore |
| `recipe` | How many bombs and coins go into the marks. The same in every run |
| `common` | The common ore, which fills the rest: scrap in World 1 and ice in World 2 |
| `medium`, `medium_count` | The medium ore, and the fewest and most of it in a run. A run with rare ore has less: half as many as the rare bricks come off the most |
| `rare`, `rare_count` | The rare ore, and the fewest and most of it in a run that has it |
| `rare_chance` | Chance of a run with rare ore. It is multiplied by 2 after one run without, by 3 after two, and so on. 0.2 means 2 in 5 runs, 0.4 means 3 in 5, and 0.6 means 7 in 10 |

Use even counts, because a mirrored blueprint places ore in pairs. The amounts are chosen in `roll_ores` in `scripts/inventory.gd`:

| Stage | Medium | Rare | `rare_chance` |
|---|---|---|---|
| 1 | 4 to 8 | 4 | 0.2 |
| 2 | 6 to 10 | 4 | 0.4 |
| 3 | 12 to 16 | 6 to 8 | 0.6 |
| 5 | 8 to 10 | 2 to 4 | 0.2 |
| 6 | 8 to 12 | 4 to 6 | 1 |
| 7 | 8 to 10 | 2 to 4 | 0.6 |

| Constant in `level_maker.gd` | Default | What it does |
|---|---|---|
| `HITS_SPREAD` | 0.2 | How far the hits a layout needs may be from those of the first layout |
| `LEAST_CHANGE` | 0.25 | Share of the cells that must differ from each of the last two layouts |
| `TRIES` | 50 | Layouts to try before the game falls back to the first layout |

The last two layouts of each stage are saved in `user://progress.cfg`. The bot plays a new layout with
`play 2 <seed> 1 1 clumsy varied`, and the fourth blueprint with `play 2 <seed> 1 1 clumsy blueprint=3`. Its results are in
`LEVEL_GENERATION.md`.

## Small machines: `scenes/machines/`

The enemies of World 1's stages (rules E1 to E15). `machine_waves` in each stage scene says when they come: `"7 RT"` sends a Riveter (`R`)
and a Stamper (`T`) after 7 broken bricks. `G` is the Grabber. A wave waits until at most `MOST_MACHINES` (3) would be there.

| Stage | Waves |
|---|---|
| 1 | `6 R`, `16 R`, `26 R` |
| 2 | `3 R`, `9 T`, `15 RT`, `23 R` |
| 3 | `2 G`, `7 RT`, `14 RG`, `22 RT` |

| Value | Riveter | Stamper | Grabber | What it does |
|---|---|---|---|---|
| `max_health` | 2 | 3 | 3 | Damage it takes |
| `drop`, `drop_count` | 3 scrap | 2 crystal | 2 crystal | What it always gives |
| `wait` | 0.2 | 1.2 | 1.0 | Seconds between its attacks |
| `warning_time` | 0.7 | 0.8 | 0.9 | Seconds of warning |
| `speed` | 46 | 46 | 46 | Pixels per second while it flies |
| `first_wait` | 0.4 | 1.4 | 1.4 | Seconds in view before its first warning |
| Attack | `rivet_speed` 190 | `drop_speed` of `StamperJaw.tscn` 650 | `dive_speed` 330 | Pixels per second |

- `low_time` (0.55) is how long the Grabber hangs beside the robot after a miss, where a swing still reaches it.
- `longest_hold` is the most seconds an attack waits for the ball once its warning is over. It is 0.2 for the Riveter and has no limit for the others.
- `blast_radius` (44) picks the drawing of the explosion when one breaks: up to 30 is small, and up to 60 is large. It hurts nothing.
- `machine_gap` (0.3) in the stage is the least time between two attacks. `LAUNCH_CALM` (2.0) and `HURT_CALM` (1.0) in `game.gd` are
  the quiet seconds after a launch and a lost heart.
- `machine_damage` in `robot_parts.gd` is extra damage against them. Only the Spiked bat has it (1).
- The Stamper takes double damage while its jaw is out.
- The bat hits every machine inside the swing area, for `weapon_damage` plus `machine_damage`. At its normal size it only reaches a diving
  Grabber. With `rage_arm_scale` (2.0) it reaches all three.
- A stage ends when its bricks and every machine in it are broken (E9). With `last_bricks` (3) bricks left no new wave comes, and the
  bat aims for bricks and machines. Once the bricks are gone, the machines blink.

Test bot wins with a new layout in each game, without and with the machines (`alone` leaves them out). 80 games each, no skills or items.
The clumsy bot is `play <stage> <seed> <weapon> <armour> clumsy varied`:

| Stage | Starting bat, no armour | Spiked bat, scrap plating |
|---|---|---|
| 1 | 35, 33 | 67, 68 |
| 2 | 44, 27 | 70, 64 |
| 3 | 40, 29 | 64, 57 of 79 |

One game of stage 3 was stopped after 100 seconds without an end, and it did not happen again in 160 more.
With the machines in stage 3, the starting bat and scrap plating won 47 of 80. The steady bot (`defend power varied`) won 39 of 40
with the Spiked bat and scrap plating, and 34 of 40 with the starting bat and no armour.

Those results are from when the machines flew away at the last 3 bricks. Since they stay, the clumsy bot wins 30, 33 and 31 of 80 in stages
1, 2 and 3 with the starting bat, and 69, 66 and 60 of 80 with the Spiked bat and scrap plating. The steady bot wins 40 of 40 in stage 3.
In 37 of 329 wins a machine was left after the last brick for a second or more, and it took 7 seconds at most.

Then the Riveter got faster, on 2027-01-02. In stage 1 half of the first shots now come within 1.5 seconds of its arrival (it was 3.3), and the
next ones within 2.6 (it was 4.1), turns of other machines and quiet seconds included. Same settings, 80 games each, before and after:

| Stage | Starting bat, no armour | Spiked bat, scrap plating |
|---|---|---|
| 1 | 30, 20 | 69, 60 |
| 2 | 33, 30 | 66, 63 |
| 3 | 31, 27 | 60, 52 |

The steady bot wins 39 of 40 in stage 3. If stage 1 is now too hard for a new player, raise the Riveter's `wait` first.

## Controls: `scripts/controls.gd`

`ACTIONS` has every action with its keys and controller buttons. Text on screen names an action in
braces, such as `{player_hit}`, and shows the key or the icon of the controller in use. The icons are
in `assets/fonts/button_icons.png`.

| Action | Keyboard | Xbox | PlayStation | Nintendo |
|---|---|---|---|---|
| Move | A / D or arrows | Left stick | Left stick | Left stick |
| Launch | Space | A | Cross | B |
| Swing | F | X or RT | Square or R2 | Y or ZR |
| Special | R | Y | Triangle | X |
| Dash | Shift | B or LT | Circle or L2 | A or ZL |
| Special ball | Q | D-pad down or LB | D-pad down or L1 | D-pad down or L |
| Repair | E | D-pad up or RB | D-pad up or R1 | D-pad up or R |
| Swap weapon | Up / down arrows, or 1 to 3 | D-pad left / right | D-pad left / right | D-pad left / right |
| Pause | Esc | Menu | Options | + |
| Menus: change tab | Q / E | LB / RB | L1 / R1 | L / R |
| Menus: move | Arrows or WASD | D-pad or stick | D-pad or stick | D-pad or stick |
| Menus: confirm / back | Enter / Esc | A / B | Cross / Circle | A / B |

`STICK_ON`, `REPEAT_DELAY` and `REPEAT_GAP` set how the stick moves through menus.

## Menus: `scripts/menu_kit.gd` and the screens

`menu_kit.gd` has the colours, the letters (`SIZES`, `LARGE_SMALL`) and the drawing of plates, tags and bars.
A font is only sharp at its own size: Silkscreen at 8, 16, 24 or 32, and Jersey 10 at 19.

| Where | What it sets |
|---|---|
| `info` in `robot_parts.gd` and `items.gd` | One effect on each line, at most 3 lines. `+ ` or `- ` in front colours it. The check `menu_texts` says if a line is too long |
| `SLOTS`, `COMPARED` in `robot_screen.gd` | Places of the slots, and the bars that compare gear, with what a full bar is worth |
| `STAGE_INFO`, `BOSS_FINDS`, `WORLDS` in `level_select.gd` | The text, the materials and the title of each stage and world |
| `COLORS` in `skill_screen.gd` | The colour of each branch of skills |
| `FLASH_LEFT` in `settings.gd` | How much of a flash stays when flashes are off (0.25) |

The settings are saved in `user://settings.cfg`. Text starts large on phones and normal elsewhere.

## Touch controls: `scripts/touch_controls.gd`

They show as soon as a finger touches the screen, and hide when a key or a controller button is pressed.

| Constant | Default | What it does |
|---|---|---|
| `FULL_SPEED` | 16 | Pixels the thumb slides for full speed. Less turns around faster, more is calmer |
| `STILL` | 3 | Slides shorter than this do not move the robot |
| `REACH` | 14 | How far outside a button a finger still presses it |
| `SMALL` / `LARGE` | 24 / 45 | Radius of the buttons and of the swing |
| `ARC` / `COLUMNS` | | Where the buttons are on long phones, and on tablets and short phones |

`scripts/phone_screen.gd` fits every screen to the shape of the phone.

## The Android app

`tools/android/build.sh game.apk` builds it, and its first lines say what it needs. The version number is the number of commits.
Every build must be signed with the same key. Otherwise Android refuses the update, and removing the old
app also removes its saves. The key is not in this repository.

## Automatic checks

From the `brickbreaker` folder:

```
godot --headless --fixed-fps 60 -s tests/bot_test.gd            # checks the rules
godot --headless --fixed-fps 60 -s tests/bot_test.gd -- play 2  # a bot plays stage 2
godot --headless --fixed-fps 60 -s tests/bot_test.gd -- play 4 7 1 2  # the boss, seed 7, weapon 1, armour 2
godot --headless --fixed-fps 60 -s tests/bot_test.gd -- play 4 7 1 2 head=1 defend clumsy  # more items, and a bot that plays worse
godot --headless --fixed-fps 60 -s tests/bot_test.gd -- play 4 7 1 2 power  # the bot holds the button and tries to let go on gold
godot --headless --fixed-fps 60 -s tests/bot_test.gd -- play 4 7 0 2 weapons=3,2  # with several weapons, swapped during the fight
godot --headless --fixed-fps 60 -s tests/bot_test.gd -- play 4 7 1 2 items=sniper:3,patch:2  # with consumables
```
