# How levels change each run

The rules are L1 to L12 in [`GAME_RULES.md`](GAME_RULES.md#layouts-that-change-each-run). This file explains where they come
from, how to draw a blueprint, and what the test bot found. The code is in `brickbreaker/scripts/level_maker.gd`, and each
stage's blueprints are in its scene, `scenes/levels/LevelN.tscn`.

## What other games do

| Game | How it varies its levels | What we take |
|---|---|---|
| [Spelunky][spelunky] | Hand-drawn room templates, 8 to 16 for each type. Marked areas are filled with small random pieces, some rooms are mirrored, and [a path to the exit is always guaranteed][gmtk] | A hand-drawn shape with marked spots, mirroring, and a check that the stage can be finished |
| [Dead Cells][deadcells] | Rooms are drawn by hand and belong to one biome. Their order and the enemies change. Fully random levels felt chaotic to its makers | Every blueprint belongs to one world, and only its filling changes |
| [Enter the Gungeon][gungeon] | Hand-drawn floor plans and nearly 300 rooms for the first floor. It avoids using a room twice, and tries again when a piece does not fit | Do not repeat, and try again when a check fails |
| [Hades][hades] | Rooms made for each region, recombined on every run | Each world keeps shapes of its own |
| [Slay the Spire][spire] | The first fights come from an easy group. A fight cannot return in the next two | A first attempt that teaches, and no repeats |
| [Peglin][peglin] | Boards are picked from a hand-made set. Boss boards are fixed | The closest game to ours. Boss stages keep their own layout |

Two warnings from people who build generators:

- [Kate Compton][oatmeal]: ten thousand bowls of oatmeal can all be different and still feel the same. What counts is
  whether a player notices the difference. So a stage needs new **shapes**, not only new places for the same bricks.
- [Boris the Brave][spice]: a few big choices give more variety than many small independent ones. So we choose a shape first,
  then place ore in veins, and never pick each brick by chance.

[spelunky]: https://tinysubversions.com/spelunkyGen2/
[gmtk]: https://amara.org/videos/p6MHlmreohsY/en-gb/3101319
[deadcells]: https://deepnight.net/tutorial/the-level-design-of-dead-cells-a-hybrid-approach/
[gungeon]: https://www.boristhebrave.com/2019/07/28/dungeon-generation-in-enter-the-gungeon
[hades]: https://kotaku.com/hades-level-design-is-less-random-than-it-seems-1845254545
[spire]: https://slaythespire.wiki.gg/wiki/Monsters
[peglin]: https://peglin.wiki.gg/wiki/Pegboard
[oatmeal]: https://gamedeveloper.com/design/practical-procedural-generation-for-everyone-
[spice]: https://www.boristhebrave.com/2026/07/05/oatmeal-spice/

## How a layout is made

1. **Pick a blueprint** of this stage, but not the one from last time.
2. **Keep the fixed bricks**: solids, plates, freezers and sliding rows stay where they were drawn.
3. **Place the targets**: bombs and coins go to spots marked `?`.
4. **Grow the ore**: crystal and other ore spreads from a starting brick to its neighbours, as a vein. In a mirrored
   blueprint both halves match.
5. **Fill the rest** with the stage's most common brick. A lopsided blueprint may be flipped left to right.
6. **Check it** (L10). If a check fails, start again. This takes about 1 millisecond for each try.

The first try of a stage uses its fixed `layout` instead (L8). A stage that was cleared before this was built changes at once.

The bricks to place come from the stage's **recipe**, a fixed count of each one. It works like shuffling a deck of cards:
the order changes, but the deck does not.

## Drawing a blueprint

A blueprint is text, like today's layouts, with three more marks:

| Mark | Meaning |
|---|---|
| `#` | Wall. Filled from the recipe |
| `f` | Wall under frost (World 2). Only takes bricks that can be frosted |
| `?` | Target spot, for a bomb or a coin. If left over, it becomes wall when two drawn bricks are beside it, and empty when it stands alone |
| Any brick letter, `.` and `~` | The same as in a layout: always that brick, an empty cell, a sliding row |

Example: two of the five blueprints of stage 2, with the recipe 8 crystal, 3 bombs and 4 coins, and scrap for the rest.

```
Two heaps        Landslide
..###..###..     ######......
.#?##..##?#.     #?#####.....
.####..####.     ###?####....
####?..?####     ####?####...
#?###..###?#     #?######?#..
............     ............
~##?##           ~##?##
S..?....?..S     S....?..?..S
```

One of stage 6, with 6 crystal, 2 scrap and 4 coins, and ice for the rest. The cobalt is drawn, because the way round it is
the lesson.

```
####......?.
KKKK..##....
?.....KK..##
f#f.......KK
.....??.f#f.
```

Tips:

- Leave spots for a few more targets than the recipe has. For bombs, count only spots with at least 3 bricks around them.
- Keep the number of bricks close to the stage's other blueprints, or the 15% limit on hits will refuse most layouts.
- `_check_blueprints` in the automatic checks makes 40 layouts of every stage and says what is wrong with them.

Questions to ask about each new blueprint:

- With all bricks in one colour, is its shape clearly different from the stage's other blueprints?
- Does the ball take another route through it?
- Would it look wrong in another world? It should (P6).
- Does it still teach the stage's lesson?

## What the test bot found

Clears of the clumsy bot with the Spiked bat, Scrap plating, no skills and no items. 80 games for each number.

| Stage | First layout | Average of the blueprints | Each blueprint, in the order of the scene |
|---|---|---|---|
| 1 | 86% | 89% | 87, 95, 90, 92, 83 |
| 2 | 93% | 88% | 96, 90, 87, 78, 90 |
| 3 | 72% | 74% | 72, 63, 72, 82, 81 |
| 5 | 78% | 78% | 71, 88, 77, 82, 73 |
| 6 | 73% | 71% | 76, 73, 66, 77, 61 |
| 7 | 57% | 62% | 50, 72, 65, 47, 76 |

- The game stays about as hard as it was, and no blueprint is more than 20 points from the others of its stage.
- Stages 2 and 3 are easier for the bot than their targets of 70% and 55%. They already were before this change.
- To watch: in the first and last blueprints of stage 1, about 1 game in 7 had a wait of over 12 seconds without a hit (S1).
  In the first layout it was 1 in 80.
- The same bricks scattered without a blueprint passed the checks in only 1 of 600 layouts, in an early test on stages 2 and 6.
  The bot still cleared them about as often, so the blueprints are needed for shape, lessons and fair routes, not for the
  win rate.

The bot cannot say whether the stages feel fresh. That needs a playtest.
