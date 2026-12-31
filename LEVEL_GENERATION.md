# How levels change each run

The rules are L1 to L12 in [`GAME_RULES.md`](GAME_RULES.md#layouts-that-change-each-run). This file explains where they come
from, how to draw a blueprint, and what a test showed. Nothing here is in the game yet.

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
6. **Check it** (L10). If a check fails, start again.

The bricks to place come from the stage's **recipe**, a fixed count of each one. It works like shuffling a deck of cards:
the order changes, but the deck does not.

## Drawing a blueprint

A blueprint is text, like today's layouts, with three more marks:

| Mark | Meaning |
|---|---|
| `#` | Wall. Filled from the recipe |
| `f` | Wall under frost (World 2). Only takes bricks that can be frosted |
| `?` | Target spot, for a bomb or a coin. If left over, it becomes wall inside a wall, and empty when it stands alone |
| Any brick letter, `.` and `~` | The same as in a layout: always that brick, an empty cell, a sliding row |

Example: stage 2, with the recipe 8 crystal, 3 bombs, 4 coins, 2 solids and the rest scrap.

```
Side doors       Two heaps        Landslide
..########..     ..###..###..     ######......
..#?####?#..     .#?##..##?#.     #?#####.....
..##?##?##..     .####..####.     ###?####....
..########..     ####?..?####     ####?####...
..###..###..     #?###..###?#     #?######?#..
~###?###         ............     ............
............     ~##?##           ~##?##
?.S......S.?     S..?....?..S     S....?..?..S
```

Stage 6, with 8 cobalt, 6 crystal, 2 scrap, 4 coins and the rest ice. The cobalt is drawn, because the way round it is
the lesson.

```
Back doors       Long shelf       Stairs
###..##..###     ..########..     ####......?.
KKK..KK..KKK     ..KKKKKKKK..     KKKK..##....
.?..?..?..?.     ?..........?     ?.....KK..##
f#f..??..f#f     ..f#f??f#f..     f#f.......KK
                 ?..........?     .....??.f#f.
```

Questions to ask about each new blueprint:

- With all bricks in one colour, is its shape clearly different from the stage's other blueprints?
- Does the ball take another route through it?
- Would it look wrong in another world? It should (P6).
- Does it still teach the stage's lesson?

## What a test showed

A throwaway generator made layouts for stages 2 and 6, and the clumsy test bot played them in the real game with the
Spiked bat, Scrap plating, no skills and no items.

| Stage | Layout | Clears | Median time |
|---|---|---|---|
| 2 | Today's | 93% of 160 | 21 s |
| 2 | Side doors / Two heaps / Landslide | 91% / 87% / 97% of 80 each | 23 / 24 / 25 s |
| 6 | Today's | 68% of 160 | 38 s |
| 6 | Back doors / Long shelf / Stairs | 81% / 68% / 65% of 80 each | 35 / 30 / 35 s |

- Difficulty stays close to today's: 92% over the three blueprints of stage 2, and 71% for stage 6.
- Of 1,000 layouts in a row, two neighbours never differed in less than 57% of their cells in stage 2, or 70% in stage 6.
- A layout needed 1.1 to 1.3 tries on average, and never more than 50.
- The same bricks scattered without a blueprint passed the checks in only 1 of 600 layouts. The bot still cleared them
  about as often (83% and 81%), so the blueprint is needed for shape, lessons and fair routes, not for the win rate.
- Stage 2 is easier for the bot than its 70% target, today and with the blueprints.

The bot cannot say whether the stages feel fresh. That needs a playtest.
