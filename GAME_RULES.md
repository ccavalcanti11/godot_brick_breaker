# Game rules: Robot Brick Breaker

This is the source of truth for how the game is designed and built. Every change must follow it.
It combines the [game design document][gdd], the [level, progression and boss study][study], the
[art, animation and UI style guide][style], the [boss design guide][bosses], the [menu and workshop guide][menus], and the decisions Carlos made
while playing.

[gdd]: https://claude.ai/artifact/DTcR3xgf5yEDLSyrtrm8pj
[study]: https://claude.ai/artifact/Sq3Q23UdPAuE3Ct9e9Ec5p
[style]: https://claude.ai/artifact/DcyQg6jVeR9KgHRmbPvpd3
[bosses]: https://claude.ai/artifact/F1UfBR7jEVeRnmdscmz8sw
[menus]: https://claude.ai/artifact/WU2o5XAspMYyLJBoKY1WRc
[hype]: https://claude.ai/artifact/7mAYdYJMA7SCmB4qD9AwKZ
[challenge]: https://claude.ai/artifact/U8Swp4mWgxhdtEdcnCQSvS

## How to use this file

Each rule has a number, so a pull request can name it, and a status:

- **Decided**: Carlos decided or approved it. Only Carlos can change it.
- **Guideline**: it comes from the study or from a choice made while building. Follow it by default. A pull
  request may depart from it if playtesting or the bot gives a reason, and it must say so.
- **Proposed**: Claude suggests it, and Carlos has not approved it yet. Do not apply it to anything new until he does.

Anything under [Planned, not approved](#planned-not-approved) is neither. Do not build it until Carlos says go.

When two sources disagree, the higher one wins:

1. Carlos's latest decision
2. This file
3. The design document, the study, the style guide, the boss design guide and the menu guide, which explain the reasons behind the rules
4. The older files in this repository: `PROJECT_OVERVIEW.md`, `MVP_DOCUMENT.md`, `PROJECT_TIMELINE.md`,
   `PROJECT_DOCUMENTATION.md` and `README.md`. They are history, and parts of them are out of date

Current numbers (speeds, health, costs) live in the game and in `ADJUSTABLE_PARAMETERS.md`. The design
document's speeds were set for an older screen size, so do not copy them.

## 1. Pillars

**Decided.** A feature belongs in the game when it supports at least one pillar and breaks none.

- **P1. Hit it, don't just block it.** Active, well-timed swings always beat passive bouncing.
- **P2. Every brick matters.** Breaking a brick moves the player towards something they want to build.
- **P3. Prepare, then prove it.** Stages are for gathering and crafting. Bosses test those choices.
- **P4. Tense, but fair.** The ball keeps getting faster, and the player always has a tool to recover.
- **P5. One world.** Every world and level feels like part of the same place, never like a separate game. This
  covers worlds, levels, bosses, items, weapons and robot parts.

- **P6. Every world is its own.** Everything in a world belongs to that world: its mechanics, level design, boss,
  weapons and items all come from the same idea. Each is unique and distinct, so the player never feels like
  they are beating the same boss again.

P5 and P6 work together. P5 keeps the setting, the art style and the controls the same everywhere. P6 makes what
the player sees, does and fears new in each world. [Section 9](#9-designing-a-new-world) shows how to check it.

To follow P5, check each new design against these **guidelines**:

- It fits the setting: a robot built from salvaged parts, in a world of machines and materials.
- It builds on what the player already knows. A new world adds its rule to the old ones and reuses
  bombs, coins and solid bricks. Its ores are its own (B19).
- It connects to another part of the game. For example, a boss shows its world's materials and rules, and its
  part makes gear that helps in the next world.
- It looks and sounds like the rest: the same pixel grid, art style, screen layout and kind of sounds. A new
  world changes the colours and the mood, not the style.

The difficulty goal is also **decided**: the game is challenging, and gear and skills make it slightly easier.
If something is too hard, first give the player a better tool. Making the threat weaker comes second.

## 2. The robot, the ball and the bat

| Rule | Status |
|---|---|
| **R1.** The player is always a robot, seen from the front. It flies on two jets below its feet and moves only to the sides. Its arms and bat are drawn over its body, and the bat is in front of the arms. Only the fists close over its handle. | Decided |
| **R2.** The bat is safe and the body is not. A ball that touches the body costs a heart. The robot starts with 2 hearts, and upgrades can add more. | Decided |
| **R3.** One button launches the ball and swings. Before the launch it only launches: the robot holds the ball, and letting go of the button sends it up. The launch hits with the weapon in hand: the ball gets its damage, its bonus against bosses, its power to go through bricks and its heat, and the weapon wears once. It is not a swing at a flying ball, so it builds no hype and does not crack frost (B13). | Decided, but the wear and the hype are a Guideline |
| **R4.** Swings aim left or right. Standing still and hitting with the middle of the bat sends the ball straight up. More directions may come later. | Decided |
| **R5.** A hit must feel heavy: the ball squashes, everything freezes for a moment, and the hands follow the bat. A parry looks and sounds stronger than a normal hit. | Decided |
| **R6.** A good swing must be able to return the ball. If the ball often comes back before the next swing is ready, fix the ball speed, the brick height or the delay. | Decided |
| **R7.** Boss attacks can be smashed with a swing, or sent back with a parry. | Decided |
| **R8.** When the main ball is lost, the extra balls and the special end with it. | Decided |
| **R9.** The Pierce special stays stronger than any weapon's power to go through bricks. | Decided |
| **R10.** A parry is a bonus. No stage or boss may require one. | Decided |
| **R11.** Holding the hit button fills a strength bar, and letting go hits the ball. Letting go at the right moment gives a power hit: a faster ball that does more damage. It works on every hit, the launch included. | Decided |
| **R12.** The right moment is the gold part near the top of the bar. A tap, or letting go before the gold, is a normal hit. Holding past the gold gives a hit that is only a little stronger than normal: a bit faster, with no extra damage. The bar then stays full and never starts again. The robot moves freely while holding. | Decided, but the numbers are a Guideline |
| **R13.** A quick tap is a normal swing. A press hits at once when the ball or a boss attack is already coming into reach, so a parry stays exact. A hit can be both a parry and a power hit. | The tap is Decided, the rest is a Guideline |
| **R14.** Like a parry, a power hit is a bonus. No stage or boss may require one. | Guideline |
| **R15.** The robot's head and body face the way it moves, and keep facing that way when it stops. The bat stays in the same hand, and the robot never turns in the middle of a swing. | Decided |

### Hype

Carlos asked for this on 2026-12-31: a streak of good hits that raises a multiplier, and a ball that catches fire. Carlos
approved these rules the same day. The meter and the burning ball are in the game. The skills are not (H8), since they wait for a
playtest and a go. The [hype meter guide][hype] has the pictures, the research and the plan for the skills.

| Rule | Status |
|---|---|
| **H1.** Each hit of the bat on the main ball builds hype: 1 point, 2 if it is well timed, and 3 if the hit before it was well timed too. Well timed means a parry, or a power hit released at the right moment. | Decided |
| **H2.** Hype has three levels: Warm from 3 points (x1.25), Hot from 7 (x1.5) and On fire from 12 (x2). | Decided |
| **H3.** A mistake costs one level: the ball touches the body, a boss attack costs a heart, or the Safety net saves the ball. Losing the ball clears the hype, and every stage starts without any. | Decided |
| **H4.** Hype never drops with time or after a missed swing, because the player has to wait for the ball. | Decided |
| **H5.** The multiplier fills the special bar faster and raises the score. | Decided |
| **H6.** Hype never gives EXP, materials or gold (G4), and never speeds up the ball. It hurts a boss only slightly more: on fire, the first hit after each swing does 1 more damage. | Decided, but the 1 is a Guideline |
| **H7.** On fire, the ball melts the frost of the first frosted brick it hits after each swing, but never a boss's. This is an exception to B14. | Decided |
| **H8.** Skills give hype more uses. They never raise the multiplier (G12). The meter itself is not a skill: every player has it from the first stage. | Decided |
| **H9.** Hype is a bonus. No stage or boss may require it. | Decided |
| **H10.** The ball is the meter. Its flame is drawn behind it, and its red colour, outline and rim never change (V2, V23). | Decided |
| **H11.** The flame's length shows the level, as well as its colour (V37). A new level also shows its multiplier as a number. | Decided |
| **H12.** The flame follows the ball's real path, has hard edges, breaks up at the tail and uses only the fire colours. It is never blue, which means Pierce, Freeze and frost. | Decided |
| **H13.** Three small flames beside the special bar repeat the level. They are hidden while there is no hype (A5). | Decided |
| **H14.** The hit sound rises with each point, and going up or down a level has its own sound. Hype never flashes, shakes or freezes the screen. | Decided |
| **H15.** A special ball keeps its own picture in front of the flame. During Pierce and Freeze the flame hides, and the level stays. | Decided |
| **H16.** Hits show the hype too: Warm gives a small flash and a few sparks where the ball hits, Hot a bigger one, and a brick's pieces fly harder at each level. | Decided, but the looks are a Guideline |
| **H17.** On fire, every hit is a small explosion that does 1 damage to the bricks above, below and beside. It stays weaker than the Explosive ball: it is smaller, leaves out the diagonal bricks and never cracks a steel plate. Special balls, Pierce and Freeze keep their own hits. | Decided, but the details are a Guideline |

## 3. Bricks and materials

| Rule | Status |
|---|---|
| **B1.** A brick drops only its own material, in its own colour. It never drops a mix. | Decided |
| **B2.** Each brick type has its own shape or pattern as well as its colour, for colour-blind players. | Decided |
| **B3.** Coin blocks are in the layout before the launch, always the same number, and none appear during a stage. Which marked spots they take changes each run (L5). | Decided |
| **B4.** The Crusher's bricks stay broken. Later bosses may rebuild bricks to make the fight harder. | Decided |
| **B5.** Every material has a use in the workshop when it is added. | Guideline |
| **B6.** A new brick changes what the player does. More health alone is not a new brick. | Guideline |
| **B7.** Each world has three ores of its own (B19), two or three new bricks and one boss part. | Guideline |
| **B8.** The ball always goes through coin blocks, with every weapon and also the starting bat. | Decided |
| **B9.** A brick shows what it drops. The brick, its broken pieces and the item share one shape and one set of colours. | Decided |
| **B10.** Every brick is a piece of a dirty factory wall: rows of real bricks with dark mortar, chips and soot, and its material stuck in the wall. A black edge runs all the way round, exactly where the ball bounces. | Decided |
| **B11.** Each brick type has a few drawings that are clearly the same type. Two neighbours of one type never use the same drawing, and the same layout always gets the same drawings. | Decided |
| **B12.** What a brick shows always drops. How many bricks of each ore a run has does change (B19, L3). | Decided |
| **B13.** World 2's rule is frost: a layer on any brick that cracks only from a ball the bat has hit, never from one that only bounced off the robot's body or was just launched. A weapon that melts frost, such as the Heated bat, melts it with the launch too. | Decided, but the melting launch is a Guideline |
| **B14.** Frost takes one whole hit from every weapon, and then the brick below is bare. A blast and a Rage ball also crack it. Pierce and the sniper ball go through frost and brick at once. The Heavy hammer hits a boss through its frost and breaks its thick ice in one hit, but frost on a brick still takes its whole hit. The Heated bat melts it and hits the brick below in one go, and a Thermal ball melts its first brick and the ones beside it, or a wide circle once upgraded. A ball on fire from hype melts frost too (H7). | Guideline |
| **B15.** Ice breaks in 1 hit and gives ice. Crafted weapons send the ball through it, like scrap. Copper takes 2 hits, and it is the only brick that frost holds on. | Guideline |
| **B16.** Breaking and melting frost look and sound different. A cold hit throws ice shards. The Heated bat and the Thermal ball send out a heat wave, with drops and steam. A wave stays close to the bricks it melts, so it never seems to miss one. The Heated bat always steams, and it glows and lets out a burst of steam when it hits. | Guideline |
| **B17.** Cobalt has a steel plate below. It breaks in 1 hit from above or the side, or from a bomb. From below the ball bounces off. The Crusher maul and the explosive ball crack the plate. A cracked plate stops nothing, so the next hit breaks the brick, with any weapon. An upgraded explosive ball breaks it in one explosion. Pierce and the sniper ball go through at once. | Guideline, but the 2 hits of the maul and the crack and upgrade of the explosive ball are Decided |
| **B18.** A freezer takes 2 hits and gives 3 ice. Every 6 seconds it glows for 1 second, and then puts the frost back on the copper bricks that touch it. It never brings back a brick, and its frost gives no points. | Guideline |
| **B19.** Every world has a common, a medium and a rare ore of its own, and they never show up in another world. World 1 has scrap, crystal and brass, and World 2 has ice, copper and cobalt. Gold is money, so it is everywhere. | Decided |
| **B20.** The rare ore is not in every run. It also appears in the earlier stages of its world, but only once the stage that teaches it is open. | Decided, but waiting for its stage is a Guideline |

## 4. Stages

A world is one node on the map: 3 stages and then a boss (**decided**). The rules below are for every new or
redesigned stage.

| Rule | Status |
|---|---|
| **S1.** Keep the pace up: a narrow field with useful side walls, and no long waits without a brick being hit. | Decided |
| **S2.** Each world teaches one new rule. Stage 1 introduces it, stage 2 develops it, stage 3 twists it, and the boss tests it. | Guideline |
| **S3.** Put the first bricks with a new rule lowest and widest, where the first ball will hit them. | Guideline |
| **S4.** Every wall has a gap at least 2 bricks (64 px) wide, so the ball can get above it. | Guideline |
| **S5.** Each stage has a target worth aiming for, such as a bomb or a coin. | Guideline |
| **S6.** Use at most 4 solid bricks, and never let them close off a brick. | Guideline |
| **S7.** Nothing special may slow down the end. Keep the glow and the aim help on the last 3 bricks, and switch off any brick rule that protects them. | Guideline |
| **S8.** Bricks stay above y = 176, so the player has time to see the ball return. | Guideline |
| **S9.** The player chooses a session of 3, 5 or 10 minutes, and that sets the size of the stage. Longer sessions add new waves of bricks, not taller walls. There is no countdown. Not built yet. | Decided |

### Layouts that change each run

Carlos asked for this on 2026-12-31, because the stages felt stale, and approved these rules the same day. They apply to
every new stage. [`LEVEL_GENERATION.md`](LEVEL_GENERATION.md) has the research behind them, the way to draw a blueprint,
examples and the bot's results.

- A **blueprint** is a stage's shape, drawn by hand, with marked places to fill.
- A **recipe** is the stage's fixed count of bombs and coins, and the range for its medium and its rare ore.

| Rule | Status |
|---|---|
| **L1.** The bricks of a stage are placed at random in each run, but only inside a pattern drawn by hand. | Decided |
| **L2.** Every stage has at least 3 blueprints. They differ in shape and in the ball's route, not only in their bricks, and their shapes belong to the stage's world (P6). | Decided |
| **L3.** How much of each ore a run has changes, in the order of its value: in every run there is more common than medium ore, and at least as much medium as rare. Bombs and coins keep a fixed number. The hits needed stay within 20% of the stage's normal. The shares are in the table below. | Decided, but the numbers are a Guideline |
| **L4.** Ore lies in veins of at least 2 bricks. In a mirrored blueprint both halves match, except around a leftover bomb or coin. A lopsided one may be flipped. Where frost already splits the ore, single bricks are fine. | Decided |
| **L5.** Bombs and coins only go to spots marked in the blueprint, and there are more spots than targets. | Decided |
| **L6.** The bricks that teach the stage's lesson are drawn in the blueprint and do not move: solids, plates, freezers, sliding rows, and which places have frost. Only the number of plates changes, since they are the rare cobalt: the places for them are drawn, and the rest of those places get ice. S2 and S3 still apply. | Decided |
| **L7.** The layout is chosen before the launch and stays the same until the stage is won or lost, also after a lost ball. The next attempt gets a new one. | Decided |
| **L8.** The first attempt at a stage always uses one fixed layout, made to teach its lesson. | Decided |
| **L9.** A stage never uses the same blueprint twice in a row, and at least 25% of its cells differ from each of its last two layouts. | Decided |
| **L10.** Every layout is checked before it is shown: the recipe (L3) and the veins (L4) are right, the ball has a way up (S4), solids and height are within limits (S6, S8), every brick can be broken, each bomb touches at least 3 breakable bricks, and one chain of blasts reaches at most a third of the stage. If a check fails, it is made again. After 50 tries the game uses the fixed layout of L8. | Decided |
| **L11.** The bot plays each blueprint 80 times. Together they meet the stage's balance target, and none is more than 20 points away from the others' average. | Decided |
| **L12.** Boss stages keep a fixed layout. When longer sessions are built (S9), each wave is a blueprint of its stage with its own recipe. | Decided |
| **L13.** Each run without rare ore makes the next one more likely to have it. Leaving a stage never rolls again: a run without rare ore stays until it is won or lost. | Guideline |

The share of each ore, on average over many runs. Deeper stages of a world are richer:

| Stage | Common | Medium | Rare | Runs with the rare ore |
|---|---|---|---|---|
| 1 | 82% | 14% | 4% | 2 in 5, after 4 without it at most |
| 2 | 75% | 19% | 6% | 3 in 5, after 2 without it at most |
| 3 | 50% | 35% | 15% | 7 in 10, never 2 without it in a row |
| 5 | 69% | 27% | 4% | 2 in 5, after 4 without it at most |
| 6 | 53% | 30% | 17% | All, because plates are its lesson |
| 7 | 60% | 32% | 8% | 7 in 10, never 2 without it in a row |

### Small machines

Carlos asked on 2027-01-01 whether small enemies in the stages would make weapons and armour matter, and prepare the player for
the boss. These rules were approved the same day, and World 1's machines are in the game. The numbers in them are a **guideline**. The
[World 1 challenge study][challenge] has the reasons, the pictures, and the results of a prototype.

A **small machine** is an enemy that flies between the bricks and the robot. World 1 has three: the **Riveter**, which
shoots a rivet at the robot, the **Stamper**, which slams a small jaw down a marked lane, and the **Grabber**, which dives at the robot
with open claws, so the bat can smash it directly. Their numbers are in `ADJUSTABLE_PARAMETERS.md`.

| Rule | Status |
|---|---|
| **E1.** Small machines belong to their world: its materials, its idea and its way to attack. No other world has them (P6). | Decided |
| **E2.** Each one attacks with a small version of one of its boss's attacks, with the same warning and the same answers. The stages teach the boss this way. One kind in each world may have an attack of its own, as the Grabber does. | Decided, but the exception is a Guideline |
| **E3.** Stage 1 has the first kind alone, stage 2 adds the second, and stage 3 sends both together. A third kind comes in stage 3, and the first one of it comes alone. | Decided, but the third kind is a Guideline |
| **E4.** Breaking bricks brings them, never time. Each run has a fixed number, and a broken one does not come back, so waiting earns nothing. | Decided |
| **E5.** The player sees a new arrival for at least 1.4 seconds before its first attack. It warns for 0.7 to 1.2 seconds, and waits if its attack would land together with the ball (X3). The Riveter is the exception, because it must not hang there idle: it warns about half a second after it is in place, holds a shot back for the ball for only 0.2 seconds, and soon shoots again. | Decided, but the numbers of the Riveter are a Guideline |
| **E6.** At most 3 are in the stage at once, and only one of them attacks at a time. | Decided |
| **E7.** Every attack can be dodged, smashed with a swing, or sent back with a parry (R7). A parry is never needed (R10). | Decided |
| **E8.** The ball hurts them and bounces off. They break in 1 to 3 hits, and never close the way up to the bricks (S4). | Decided |
| **E9.** The machines stay until they are broken. A stage is won when its bricks and every machine in it are broken. Once the last 3 bricks are left no new ones come, and the bat's aim help also works on machines, so the end stays quick (S7). | Decided, but the aim help and the stop on new ones are a Guideline |
| **E10.** A broken machine always gives ore of its own world, and its body shows which (B9, G13). It never gives a new material. | Decided |
| **E11.** A new kind changes what the player does. More health alone is not a new kind (B6). | Decided |
| **E12.** The part that attacks lights up during the warning (V19). A machine is never round and red like the ball, is not the shape of a brick, and is recognizable in black (V15). | Decided |
| **E13.** Boss stages have none, unless the boss itself brings them as one of its attacks. | Decided |
| **E14.** One kind in a world comes down to the robot, so the bat can smash it directly and not only the ball. The bat also hits every other machine it reaches, such as the bigger one of Rage. The weapon's damage counts, and the swing does not wear it. | Decided, but the wear is a Guideline |
| **E15.** A broken machine explodes. The explosion hurts nothing, neither bricks nor the robot. | Decided, but that it hurts nothing is a Guideline |

## 5. Progression

### Rewards and losing

| Rule | Status |
|---|---|
| **G1.** A lost stage pays no chest, but the player keeps its materials and EXP. | Decided |
| **G2.** A used consumable is gone, however the stage ends. No refunds. | Decided |
| **G3.** After a win: the ball returns to the robot, a clear message shows, chains lower the chest, and the first hit opens it: the swing that launches the ball sends it straight into the chest. The loot flies out, the counters go up only then. The chest is empty as soon as its last coin or ore is out, and stays empty. | Decided |
| **G23.** Every world has its own chest, made from its machines and materials, and every boss's chest has a shape of its own. World 1 has a steel crate with rusty panels and World 2 a cooling box. The Crusher leaves a toothed jaw, and the Pipe Snake a piece of pipe. | Decided |
| **G24.** A chest has one lock that shows where to hit, and the hit breaks it. Everything stands still for a moment, the lock flies off and the ball bounces back to the robot. | Decided |
| **G25.** The rarest thing comes out last, and never at the same time as the coins. A boss part shows in large, with its name. | Decided |
| **G26.** The names of items sit on a plate, clear of the chest and the loot. An item the player has no room for says that it is full. | Decided |
| **G27.** The chest is heavy. When it lands it bounces and swings on its chains, and its lid rattles. Its metal never stretches (V20). | Decided, but the numbers are a Guideline |
| **G28.** Pressing hit while the loot flies brings it all to the counters at once. Nothing is lost. | Decided |
| **G4.** Stages can be replayed for materials and EXP, but farming early stages must not make the robot too strong. Each stage stops giving EXP at a robot level. | Decided |
| **G5.** Each level gives exactly one skill point. Nothing else does. | Decided |
| **G6.** The first pass through a stage always gives its full EXP. | Guideline |
| **G7.** The skill tree costs more points than a player can earn, and resetting is free. | Guideline |

### Gear

| Rule | Status |
|---|---|
| **G8.** Only weapons wear out. The starting bat never breaks, so the player always has a weapon. | Decided |
| **G19.** The first piece of a new material unlocks what is made from it, and the game says so at once: a short note beside the field, and the new weapon in large before the stage's results, also after a loss. | Decided |
| **G20.** Everything in the workshop that the player has not looked at yet is marked as NEW, and so are the buttons that lead there. Gear still locked says which material to find, and in which stage. | Guideline |
| **G9.** The player starts with one weapon slot and earns more from skills or crafted gear. | Decided |
| **G10.** A weapon made from a world's materials is strong against that world's boss. | Decided |
| **G11.** Cosmetics never change stats or the hitbox. | Decided |
| **G18.** A robot part does not need a downside. Balance comes from sets: wearing matching parts together gives a bonus. Sets are not designed or built yet. | Decided |
| **G12.** New power is wider, not only bigger. Avoid an endless climb of damage multipliers. | Guideline |
| **G13.** Gear is made only from the ores of its own world, its boss part and gold, so the player gathers in the world whose gear they want. | Decided |
| **G14.** Bricks pay for stats. Boss parts pay for something the robot could not do before. | Guideline |
| **G15.** No item is a locked door. A skilled player can pass every stage without it. | Guideline |
| **G16.** A worn-out weapon is kept, and repairing it costs less than a new one. | Guideline |
| **G17.** Consumables are cheap, have a small carry limit, and never cost a world's rarest material. | Guideline |
| **G21.** Special balls start out weak, and the skill tree makes them stronger. | Decided |
| **G22.** Each special ball has one skill of 1 point, in a branch where no skill needs another. An upgrade makes the ball better at its own job, instead of only adding damage. The upgraded ball has a + in its name. | Guideline |

### Challenge and grind

Carlos asked on 2027-01-01 for a game with more grind, where the second weapon does not easily beat the first boss. Carlos
approved these rules the same day. Their numbers are a **guideline**, and G35's marks are not built yet. The [World 1 challenge study][challenge] explains them.

| Rule | Status |
|---|---|
| **G29.** Power grows in steps. A world's first weapon hits the boss at most twice as hard as the starting bat, and its strongest one comes last. | Decided |
| **G30.** No weapon is the best at everything. One is best against small machines, one is the safest, and one is best against the boss. | Decided |
| **G31.** Armour pays off in the stages too: something besides the ball can hurt the robot there. | Decided |
| **G32.** With a world's first weapon its boss is at best an even fight. The strongest gear of a world takes a steady player about 5 to 8 stage clears. Set prices from what the stages give, and measure again when either changes. | Decided |
| **G33.** The first clear of a world always pays for something, and after that there is something new to make every 1 to 3 clears. | Decided |
| **G34.** Skill shortens the grind. Broken machines and marks (G35) pay extra, so a better player needs fewer clears. Higher prices alone are never the answer. | Decided |
| **G35.** Each stage has three marks: lose no life, break every machine, and set the ball on fire. Each pays once. They are extra goals for playing a stage again, and nothing needs them (H9). | Decided |

## 6. Bosses

| Rule | Status |
|---|---|
| **X1.** A boss is 128×128 pixels or larger, and moves along the top of the screen. | Decided |
| **X2.** A boss tests the lessons of its world's three stages, one per phase. | Guideline |
| **X3.** Attacks land while the ball is rising. The boss waits if the ball will reach the robot within 0.4 seconds. The Crusher is the exception (X43). | Guideline |
| **X4.** Warn for 0.7 to 1.2 seconds. Each attack has its own colour, shape and sound. | Guideline |
| **X5.** Safe places are at least 80 px wide, and a fan has at most 3 shots. | Guideline |
| **X6.** Combine one aimed attack with one fixed attack. Never use two aimed attacks together. | Guideline |
| **X7.** Every shot can be dodged, and smashed or parried. Beams and hazards that stay, such as a cold cloud, can only be dodged, so they get the longest warning. The Crusher's slam is the exception: a swing or a parry also answers it (R7). | Guideline |
| **X8.** A phase cannot be skipped. Damage stops at the phase line for about 1 second, and all shots vanish. | Guideline |
| **X9.** The fight never stalls: a protected side may stop the whole hit only while other sides can still be hurt. The Pipe Snake's steel belly stops every weapon but the Crusher maul, which takes a plate off in 2 hits. | Decided |
| **X17.** A swing is worth two strong hits on the Pipe Snake. If the ball keeps bouncing between it and the ceiling, later hits lose the weapon's bonus against bosses until the next swing (P1). | Decided |
| **X10.** The last phase looks the most intense, but uses attacks the player already knows. | Guideline |
| **X12.** No two bosses feel like the same fight. A boss differs from every earlier one in its look, its mechanics and its attacks. A new colour on an old body is not a new boss. | Decided |
| **X13.** A boss is made of its world: its body, its attacks and its weak points come from the world's machines, materials and rule. | Decided |
| **X14.** Compare a new boss with every earlier one on the points of the boss table in section 9. It must differ on at least four, and always on shape and on how it is hurt. | Guideline |
| **X11.** A beaten boss explodes, and its chest looks different from a stage's chest. | Decided |
| **X15.** A boss hides until the first launch of the stage. Before that only a part of it shows, such as its head or its jaw, and then it bursts into the room before the ball can reach it. How it hides and comes in belongs to the boss (X12). | Decided |
| **X16.** A boss stage starts with an alarm: a flashing WARNING with the boss's name, a siren and red lights on the walls. It always plays to its end, and until then no button does anything except pause. It does not come back after a lost ball. | Decided |

### Boss design rules

Carlos asked for a complete set of boss rules on 2026-12-31, for new bosses and for the ones in the game, and approved
these the same day. The [boss design guide][bosses] has the reasons, the sources, drawings, and how the Crusher and the
Pipe Snake do on each rule.

**The fight**

| Rule | Status |
|---|---|
| **X18.** One sentence says what the boss is and what it does to the player, and one or two words give its character. Its entrance, moves and death all show that character. | Decided |
| **X19.** Phase 1 shows an attack alone. Phase 2 brings a new attack or a new defence. Phase 3 mixes what the player has met. | Decided |
| **X20.** A win takes about 45 to 90 seconds with the gear a player arrives with, and at least 30 with the world's best weapon. In 9 wins of 10, each attack shows up at least twice. | Decided |
| **X21.** A boss moves faster in each phase. Its warnings never get shorter. Carlos asked for the speed on the Crusher and the Pipe Snake. | Decided |

**Behaviour**

| Rule | Status |
|---|---|
| **X41.** Every boss is clearly more aggressive in its second and third phases: it attacks more often in each one, and leaves the player no long safe window to hit it. | Decided |
| **X42.** How X41 is built: an attack that opens the boss to extra damage is over within 0.75 seconds, and the warning before it does not count as open. Phases 2 and 3 mix attacks instead of repeating one, and hold 70% of the health between them. In phase 3 a boss stands still only for what needs it. | Guideline |
| **X43.** The Crusher never looks like it waits for the player to walk into its slam. In phase 2 it may hold the jaw back for the ball, but only for a moment once the robot is under it. In phase 3 it is desperate: it attacks at once, whatever the ball does. The stripes always show for their full time. | Decided, but the last sentence is a Guideline |
| **X22.** A boss repeats choose, move, warn, strike, rest. The rest lasts at least 1.5 seconds in phase 1 and 0.5 seconds in phase 2. In phase 3 the next warning may start as the last attack lands. | Decided |
| **X23.** The player can guess where the boss will be when the ball gets there, about half a second after the hit. A boss 128 pixels wide moves at about 100 pixels a second at most, and a long one may go faster. It never turns around without a reason that the player can see. | Decided |

**Attacks**

| Rule | Status |
|---|---|
| **X24.** Each attack has one clear answer that fits in a few words. A boss's 2 or 3 attacks need at least two different answers. | Decided |
| **X25.** From World 2 on, one attack changes the room for a while: the drop, the walls, the air or the bricks. The change always ends by itself. | Decided |
| **X26.** An attack may slow, bend or hold the ball. It warns first, never sends the ball faster than the stage's limit, and never costs the player the ball by itself. | Decided |
| **X27.** One attack costs at most one heart, even if several of its pieces touch the robot. | Decided |
| **X28.** At most two dangers are in play besides the ball. A group of shots counts as one, and so does a cloud or another part of the room that turned dangerous. | Decided |

**Intelligence**

| Rule | Status |
|---|---|
| **X29.** A boss uses only what the player can also see: never the buttons, a swing that has just started, the gear or the lives left. Its target is fixed when the warning starts, or for a thrown shot, when it leaves the boss. | Decided |
| **X30.** It chooses from a short list. The first attack of a phase is always the phase's new one. After that, no attack comes more than twice in a row, and none waits longer than three choices. | Decided |
| **X31.** It decides first, then moves into place, and then warns. In its last phase the Pipe Snake marks a place ahead and swims there during the warning, so that it does not slow down (X41). | Decided |
| **X32.** It shows its thoughts: its eyes or head turn to the target before the warning. | Decided |
| **X33.** From World 3 on, it answers one habit of the player, such as always standing in one corner. It needs to see the habit three times, and gives a clear sign before it answers. | Decided |
| **X34.** The player can turn one of its attacks against it. | Decided |
| **X35.** No new warning starts for 1 second after the robot loses a heart, or for 2 seconds after a new launch. The boss never gets easier or harder in secret. | Decided |

**Defence and difficulty**

| Rule | Status |
|---|---|
| **X36.** A defence shows what it protects and how to beat it. A stopped hit looks and sounds different from one that hurts. The player meets each defence alone before it is combined with another. The thick ice of the Pipe Snake is Carlos's exception. | Decided |
| **X37.** A weapon takes away at most one kind of defence. The rest of the fight stays. There are no exceptions: the Crusher maul breaks the Pipe Snake's steel but not its thick ice, and may stay weak there. | Decided |
| **X38.** The limit of two strong hits for each swing (X17) counts for every boss with room above it. | Decided |
| **X39.** A later boss is harder because it asks new questions, not because it has more health or warns less. | Decided |
| **X40.** The body shows the damage in each phase, so the player can follow the fight without the health bar. | Decided |

## 7. Balance targets

These are **guidelines**, measured with the clumsy test bot. The bot compares versions of the game. It does not
predict how often a person wins, so Carlos's playtest always counts more.

| Where | Bot clears, with the gear a player has by then |
|---|---|
| First stage of a world | about 90% |
| Second stage | about 70% |
| Third stage | about 55% |
| Boss, with the gear a player has on arrival | about 50% |
| Boss, with the world's own weapon | about 80% |

- **T1.** Run at least 40 games with different seeds before and after a balance change. At 40 games, a gap of
  less than about 20 points can be chance, so use 160 games for smaller changes.
- **T2.** Write the gear, skills, items and number of games next to every result.
- **T3.** Make a boss harder with its attacks and pace, not with more health. Carlos found both bosses too easy on
  2027-01-01, which replaces the earlier wish to leave the Crusher's balance alone.
- **T4.** Measure with two bots: the clumsy one, and a steady one (`defend power` without `clumsy`). The clumsy bot met the
  boss targets above while Carlos found the boss too easy, so it cannot be the only measure.
- **T5.** Against a boss the steady bot wins about 45% with the world's first weapon and armour, 70% with the second
  weapon, and 90% with the strongest. On 2027-01-01 it beat the Crusher in 51 of 60 fights (85%) with the first ones.

## 8. Screen, controls, art and sound

| Rule | Status |
|---|---|
| **A1.** The screen is 640×360 and scales by whole numbers. | Decided |
| **A2.** Bricks are 32×16, the robot is about 48×56 in a 64×64 frame, or 63 tall with its crest, and the ball is 16×16, plus a 1-pixel pale gold rim. | Decided |
| **A3.** Every menu and action works with a keyboard and with Xbox, PlayStation and Nintendo controllers. | Decided |
| **A9.** The game also runs on Android phones and tablets, with touch controls. New actions and menus must work with fingers too. | Decided |
| **A10.** On a touch screen, a tap on an item or a skill only selects it. Spending something has its own OK button. | Guideline |
| **A11.** On a phone, going to another app pauses the stage and saves, and the back button pauses or goes back. | Guideline |
| **A4.** Text on screen shows the button of the device in use. | Decided |
| **A5.** Do not show an item, slot or counter before the player has had one. | Decided |
| **A6.** The workshop shows the weapon in the robot's hands and how many hits it has left. | Decided |
| **A7.** During play the eyes stay on the ball, so everything on screen must be readable at a glance. | Decided |
| **A8.** Block, swing, parry, brick break, full special bar and lost ball each have their own sound. | Decided |

### Style

The [style guide][style] explains these rules, with pictures, the palette as a file and the measurements behind
them. In one sentence: bright, outlined machines on a dark workshop wall, where light means something.

**Colour and drawing**

| Rule | Status |
|---|---|
| **V1.** Objects, effects and menus use only the 42 colours of the palette. Each world may add up to 8 dark tints for its walls and scenery. | Decided |
| **V2.** The ball stays red and has a pale gold rim outside its dark outline. Nothing else has that rim. | Decided |
| **V3.** Scenery stays within 1.25 to 1 contrast of the wall behind it. | Guideline |
| **V4.** The lightest edge of every brick, or the light on a dark one, has at least 3 to 1 contrast with the wall. | Guideline |
| **V5.** A sprite uses 3 or 4 steps of one colour, plus the outline and one accent. Bosses may use three colour families. | Guideline |
| **V6.** A colour keeps its meaning everywhere. See the list below. | Decided |
| **V7.** One pixel in the drawing is one pixel on the 640×360 screen. Enlarge only by whole steps, and only portraits and loot. | Decided |
| **V8.** Only flying pieces and small debris may turn. The robot, bricks and bosses use drawn poses. | Guideline |
| **V9.** Light comes from the top left. The robot is the exception while it faces right, because its head and body are mirrored (R15). | Decided |
| **V10.** Shadows lean towards violet and lights towards pink or gold. | Guideline |
| **V11.** Anything that moves or can be hit has a 1-pixel outline in `#0c0810`. Scenery has none. | Decided |
| **V12.** Build with groups of pixels. A lone pixel is a rivet, a glint or a spark. | Guideline |
| **V13.** Smooth curves by hand and only inside the sprite. Outer edges stay hard. | Guideline |
| **V14.** Objects and effects never fade by turning see-through. They break up, shrink or change colour. | Decided |
| **V15.** Filled in with black, each brick, item and enemy is still recognizable. | Guideline |
| **V48.** At least one piece inside a brick has the shape of the item it drops. | Guideline |
| **V55.** Inside a brick, mortar is a dark tint of the brick's colour and never black. One lit line on top and one dark line at the foot hold the block together, so a full wall still shows where each block ends. | Guideline |
| **V56.** The wall tells the type before the material does: small red bricks for scrap, large violet stone for crystal, bolted brown blocks for brass, small gold bricks for coins, dark blocks with worn warning paint for bombs, riveted steel for solid. | Guideline |
| **V57.** In World 1's scrap, crystal, gear and coin bricks, and in the bricks of World 2 and every later world, the material grows out of the wall and never looks like a picture placed on top. The style guide shows how to draw it. The freezer is the exception: it is a machine set in the wall. | Decided |
| **V49.** Two materials never share both a shape and a colour. Brass is always a gear and gold is always a coin. | Guideline |
| **V51.** A brick that gives nothing shows nothing to collect. | Guideline |
| **V52.** A steel plate on one side of a brick means that side is protected. | Guideline |
| **V53.** Gear shows its main material on the part that does the work, such as the hammer's head. | Guideline |
| **V54.** Each material is one item, whichever brick it came from. | Guideline |

What the colours mean (V6):

- pale gold: the ball's rim, the core of fire, coins
- gold: chosen, warning, parry, power hit, loot
- orange: fire and Rage
- red: the ball, hearts, danger
- cyan: friendly energy, the robot's eyes, EXP
- green: gained, ready
- violet: crystal
- copper pipes on green walls: copper
- steel: machines and text

**Animation and effects**

| Rule | Status |
|---|---|
| **V16.** A button press changes the picture in the next frame. | Guideline |
| **V17.** Hold key poses and move quickly between them. | Guideline |
| **V18.** The bat in play is the weapon's own drawing, with a trail in its material's colour. A parry trail is always gold. | Decided |
| **V19.** Every attack has a warning, a strike and a recovery, and the part that hits is lit during the warning. | Guideline |
| **V20.** Squash and stretch belong to the ball, loot and menus. Metal bends only at its joints. | Guideline |
| **V21.** Effects are drawn pixel shapes with hard edges, from the palette. | Decided |
| **V22.** Each material has its own three pieces of debris and its own way to fall. | Decided |
| **V23.** The drawing order, back to front: scenery, bricks, smoke, fire, debris, boss attacks, robot, ball, text. Nothing covers the ball or an attack. | Decided |
| **V24.** At most about 150 particles at once. This is an estimate to test on a tablet. | Guideline |
| **V25.** One event shows one number. A bomb adds up its scores. | Guideline |
| **V26.** Shake moves by whole pixels and ends within half a second. Only the strongest shake counts. | Guideline |
| **V27.** No more than 3 flashes a second if they cover 20% of the screen or more. | Decided |
| **V28.** Settings can turn off shake and flashes. | Decided |
| **V47.** The robot has lit eyes that show its mood: calm, effort, hurt, worn out, Rage and win. | Decided |
| **V60.** While the button is held, the bat is pulled back and a strength bar shows on both sides of the robot, over the bat. The gold part lies between two white lines, and the bar fills through it to the top. On gold the bar gets a thick gold edge, the bat lights up and a short sound plays, so the player can keep looking at the ball (A7). On touch screens the swing button fills too. | Guideline |
| **V59.** Effort is a swing, a held swing or a dash, hurt is a lost heart or a lost life, and worn out is the last heart. The eyes have a dark outline of their own, and nothing covers them. | Guideline |

**Skills**

These describe the skills the player triggers, and how they look in play. Carlos asked for them on 2026-12-31. The
dash is the first example: arrows at the robot's feet go dark, fill up, light up again and vanish, and its cyan trail
breaks up into streaks.

| Rule | Status |
|---|---|
| **K1.** A skill that needs time to recharge shows it next to the robot, not in a side panel. The mark appears only once the skill is learned (A5). | Decided |
| **K2.** Marks sit beside the feet, on both sides, so a wall never hides both. They stay out of the space above the robot, where the bat meets the ball, and are drawn behind the robot and the ball. | Decided |
| **K3.** A mark has four looks. Used: dark, from the next frame. Recharging: it fills up in steel grey. Ready again: a white flash of about 8 frames and a small jump. Ready: lit and still for 1 second, and then it vanishes until the skill is used again. | Decided |
| **K4.** A mark's shape says what the skill does, such as arrows for the dash. It is never round, red or pale gold, because those belong to the ball. | Decided |
| **K5.** A skill that is ready again also has its own short, quiet sound. It never shakes or freezes the game, and never flashes the robot's body, which means it was hurt. | Decided |
| **K6.** Bars are for power the player earns by playing, such as the special. Marks are for skills that recharge with time. | Decided |
| **K7.** A skill's effect is made of cyan, hard-edged pieces, behind the robot and the ball. It ends within 0.2 seconds of the move. Gold stays for parries, and orange for fire and Rage. | Decided |
| **K8.** With touch controls, the skill's button fills up in the same way as its mark. | Decided |

**The robot and its armour**

Carlos asked for these on 2026-12-31, with a sketch of the head and the armours of Mega Man X and Zero as the
reference. The [design document][gdd] shows the drawings and the games they come from.

| Rule | Status |
|---|---|
| **D1.** It is always the same robot. The crest, the slanted eyes, the grille, the magenta body, the dark steel joints and the glowing core show in every build. | Decided |
| **D2.** It is a machine and not a knight or a toy. Every piece is a plate, a joint, a light or a tool, with no fur, flames or ornaments. | Decided |
| **D3.** An armour is part of the body and has one idea behind its bonus, which can be said in one or two words. All its plates repeat that shape. | Decided |
| **D4.** Armour changes the body only a little: plates on the shoulders, chest and knees. The crest takes the armour's colour, and nothing is added to the forehead. | Decided |
| **D5.** The shape tells the bonus. Square and thick is protection, round is sealed, pointed is cold or quick. | Guideline |
| **D6.** A special bonus has a visible cause, and the robot shows when it is used up. | Guideline |
| **D7.** An armour changes at most about 40% of the robot, in one material with three or four tones. Lines inside the robot are dark violet, and only the outer edge is black. | Guideline |
| **D8.** A part makes one change, where it works, and looks the same with every armour. | Guideline |
| **D9.** Eyes, shoulders and hands stay in the same place in every build, so every part, weapon and face fits. | Guideline |
| **D10.** The hit area never changes with armour. | Guideline |

**Worlds**

| Rule | Status |
|---|---|
| **V29.** Every stage is a room in a machine: wall plates behind, girders at the sides, and no floor. The room is open below and sinks into the dark, so the player sees that a lost ball is gone. Each world has its own drop: World 1's shredder wheels over a faint glow, World 2's ice spikes in cold mist. | Decided |
| **V61.** Nothing at the bottom of a room looks like something to stand on. Attacks are marked in the air, with their whole lane, and not on a floor. | Guideline |
| **V30.** Each world has one tint for its walls, and two or three large scenery shapes that tell its story. | Decided |
| **V58.** Nothing in the scenery can be taken for a brick. It has no solid blocks of about a brick's size, and no rows of them. | Decided |
| **V31.** Older bricks keep their colours in a new world. | Decided |
| **V32.** Scenery moves slowly and rarely, and stops during boss attacks. | Guideline |
| **V33.** If two worlds look alike at thumbnail size, change the tint. | Guideline |

**Menus, text and touch**

| Rule | Status |
|---|---|
| **V34.** Hearts are the largest thing in the panels, and the score is the smallest. | Guideline |
| **V35.** Every panel is the same plate: dark edge, metal frame, four bolts, dark screen. | Decided |
| **V36.** A button has four looks: rest, chosen, pressed and not yet available. Chosen always has the gold frame. | Decided |
| **V37.** Colour is never the only sign. | Decided |
| **V38.** Silkscreen is for titles, numbers and labels of one to three words. Sentences use a second font with small letters: Jersey 10. Pixelify Sans was tried first, but its 2, 5 and 8 look alike. | Decided, but the choice of Jersey 10 is a Guideline |
| **V39.** Sentences use letters about 10 pixels tall. Text has at least 4.5 to 1 contrast, or 3 to 1 when an option is not available. | Guideline |
| **V40.** Instructions show the button's picture and one verb. Teach one thing at a time, when it is first needed. | Guideline |
| **V41.** A menu answers within 2 frames and finishes moving within 10. | Guideline |
| **V42.** Leave space for texts 30% longer than English, and use fonts with accents. | Guideline |
| **V43.** With touch, moving is on the left and the swing on the right. The swing button is the largest, about 90 pixels. | Guideline |
| **V44.** Other touch buttons are at least 48 pixels wide, with 8 between them. In menus U17 applies. | Guideline |
| **V45.** Fingers never cover the field. On long phones the screen gets wider and the field stays the same. | Guideline |
| **V46.** Phones have a larger text setting, and start with it on. It gives labels letters twice as tall. | Guideline |

### Menus and workshop

Carlos approved these on 2026-12-31, with a go to build them. The [menu and workshop guide][menus] has the reasons,
the drawings and the games they come from. `scripts/menu_kit.gd` draws the plates, texts, tags and bars of every menu,
so use it for a new screen.

| Rule | Status |
|---|---|
| **U1.** Stages, Workshop and Skills are tabs in the same place on every screen, one press apart. | Decided |
| **U2.** Every screen shows where the player is. Back is always at the top left and goes one step up. | Decided |
| **U3.** Each screen has one main action. It has the largest button. | Decided |
| **U4.** There is always exactly one gold frame, and it is on what a press will act on. Coming back to a screen puts it where it was. | Decided |
| **U5.** A button does the same job on every screen: accept, back, change tab. | Decided |
| **U6.** Things to choose from are cards with a picture, all visible together. No lists that show one item at a time. | Decided |
| **U7.** A card has five states: wearing, yours, can make, need more, locked. Each has its own mark, never only a colour. | Decided |
| **U8.** Something locked shows its shape, what to find and where. | Decided |
| **U9.** Details are always in the same plate and order: name, effects, comparison with what the robot wears, price, action. | Decided |
| **U10.** A price shows what the player has and needs. What is missing is red. | Decided |
| **U11.** An action that cannot work says why next to its button. | Decided |
| **U12.** Choosing never spends anything. Spending has its own button, which names what it does. | Decided |
| **U13.** A new weapon is shown once, in large, after the stage. During play it is only a short note beside the field. | Decided |
| **U14.** A NEW tag marks the whole way there: the tab, the slot and the card. It goes away once the player has looked. | Decided |
| **U15.** At most one such panel comes after a stage. It shows the best item and counts the rest. | Decided |
| **U16.** An effect is one line of at most 8 words. "World", "stage" and "robot level" each mean one thing. | Decided |
| **U17.** Everything a finger presses in a menu is at least 48 pixels in one direction and 42 in the other, with gaps between. | Decided |
| **U18.** Settings open from the title and from pause: text size, shake, flashes and sound. | Decided |

## 9. Designing a new world

Carlos decided P6, X12 and X13 on 2026-12-31. This section is how to follow them, and it is a **guideline**. Fill in
both tables before drawing or building anything for a new world, and put them in the pull request.

**1. One idea holds the world together.** Write it in one sentence. Then every part has to answer to it:

| Part | The question to answer | World 1: Scrapyard | World 2: Cooling Plant |
|---|---|---|---|
| Idea | What is this place, in one sentence? | Old machines are crushed for their metal | Everything is kept frozen |
| Rule | What does the player learn only here? | Swing, aim and set off bombs | Frost cracks only from a ball that was swung at |
| Bricks | What does each one make the player do? | Bombs clear a wall, sliding rows need timing | Cobalt breaks from above, freezers bring frost back |
| Levels | What shape could only be a level of this world? | Heaps of scrap with bombs inside | Walls with a way round, to get behind the plates |
| Small machines | Which two of the boss's attacks do they teach? | The Riveter shoots, like the Crusher's junk, and the Stamper slams, like its jaw. The Grabber dives at the robot | Not designed yet |
| Gear | How does it use the world's rule? | Heavy, spiked, made to smash | The Heated bat melts frost, and the Cobalt plating wears a coat of it |
| Boss | Which machine of this place is it? | A press that crushes scrap | The Pipe Snake: the coolant pipes themselves, with frost, plates and a freezer |
| Chest | What would hold the loot in this place, and what locks it? | A steel crate with rusty panels, locked by a brass gear | A frosted cooling box with an ice latch |
| Scenery and sound | What do you see and hear only here? | Clanking metal. Its room, with gears and heaps of scrap, is not drawn yet, but its drop with shredder wheels is | Pipes, fans, icicles, cracking ice |

**2. The boss is a new fight.** Fill in a column for the new boss, and compare it with all the others (X14):

| Point | The Crusher | The Pipe Snake |
|---|---|---|
| Shape, filled in with black | A tall block with a wide jaw | A long chain of pipes with a head, on two rows |
| How it moves | Side to side, faster in each phase. Before a slam it slides over the robot and stops | One way only: into the wall, and out of it on the other row |
| How it is hurt | Anywhere, and twice as much while its jaw is out | First its frost has to crack, then from above, unless the Crusher maul breaks the steel below. At the end it wears frost, steel and thick ice below at once, until its freezer breaks |
| How it attacks | Throws junk at the robot, and slams its jaw down through a marked lane | Shakes icicles off the ceiling, and breathes cold that leaves a cloud, which ices the robot's jets so it slides |
| How it comes in | Its jaw hangs from the ceiling, and it drops into the room | Its head looks out of a pipe, and it shoots into the room |
| How it changes as it loses | Its body cracks and then breaks: a dead eye, bare wires and a torn jaw. It gets faster and angrier | Loses pieces of its tail, so it is shorter and faster |

The [boss design guide][bosses] has a longer sheet, with the boss's idea, character, attacks, answers and thinking (X18 to X40).

**3. The test.** Take away the colours and the name. If the part could move to another world without anyone
noticing, it does not belong to this one yet. Change what it does first, and how it looks second.

**4. The blueprints.** Draw at least 3 for each stage (L2), and put pictures of a few finished
layouts in the pull request.

Bombs, coins and solid bricks may come back in a new world (P5). The ores never do (B19).

## 10. Code

These are **guidelines** that keep new content cheap to add. The game uses Godot 4.8 (**decided**).

- **C1.** Read robot stats with `RobotParts.get_stat()`. It adds up gear and skills. A new stat needs an entry
  in `BASE` in `scripts/robot_parts.gd`.
- **C2.** Add content as data: gear in `PARTS`, skills in `TREE` (`skills.gd`), consumables in `ITEMS`
  (`items.gd`), and brick types as a scene plus a letter in `BRICKS` (`level.gd`).
- **C3.** Draw stages as text in the `layout` of their scene, one letter per brick.
  A stage that changes each run (L1) uses blueprints, drawn in the same way.
- **C4.** Keys and buttons go in `ACTIONS` in `scripts/controls.gd`. Text on screen names an action in braces,
  such as `{player_hit}`.
  A new action also needs a button in `scripts/touch_controls.gd`.
  Anything that flashes takes its colour from `Settings.flash()` (V28).
- **C5.** Old saves must keep working. When a saved format or a list order changes, convert old saves and add
  a check for it.
- **C6.** Avoid editing `project.godot`. Carlos has a local change in it.
- **C7.** Put values worth tuning in the Inspector or in a named constant, and describe them in
  `ADJUSTABLE_PARAMETERS.md`.

A new stage touches all of these today:

- `scenes/levels/LevelN.tscn`, with its first `layout`, its `blueprints`, its `recipe` and its three ores: `common`, `medium` and `rare`
- `STAGE_COUNT` in `game_manager.gd`, and `BOSS_STAGES` for a boss. A new boss extends `scripts/boss_base.gd`
- `machine_waves` in its scene, if its world has small machines. A new one extends `scripts/machine.gd`, with a scene in `scenes/machines/` and a letter in `MACHINES` (`level.gd`)
- `CHESTS` in `inventory.gd`, and `ORES` and `FOUND_IN` there for a new world's ores, `GIFTS` in `items.gd` and `STAGE_MAX_LEVELS` in `skills.gd`
- `KINDS` in `chest.gd`, and `WORLD_KINDS` there for a new world or `chest_kind` in the boss's scene
- `STAGE_INFO` and, for a boss, `BOSS_FINDS` in `level_select.gd`, and `WORLDS` there for a new world
- `_play_stage` in `tests/bot_test.gd`, when a boss has attacks the bot has to dodge
- the picture of its drop: `Drop` for a World 1 stage, as in `Level1.tscn`, or the whole `Room` for a World 2 stage, as in `Level5.tscn`

## 11. How to work

1. **Research first.** For a new system, look at how other games solve it, and say what was taken from them.
   Carlos has asked for this on most features.
2. **Start from `feature/first-steps`.** `main` is an empty project. Use one pull request for each change.
   Claude may merge its own pull requests (**decided**).
3. **Run the checks** from the `brickbreaker` folder, and add one for each new rule of play:
   ```
   godot --headless --import
   godot --headless --fixed-fps 60 -s tests/bot_test.gd
   ```
4. **Measure the balance** when a change affects difficulty. The bot commands are in `ADJUSTABLE_PARAMETERS.md`.
5. **Say what to playtest**, in one or two questions.
6. **Keep this file true.** When Carlos decides something that changes a rule, update the rule and the decision
   log in the same pull request.

Before merging, check that the change:

- [ ] supports a pillar and breaks none
- [ ] feels like part of the same world as the rest of the game (P5)
- [ ] belongs to its own world, and is not an earlier level, boss or item in new colours (P6, X12)
- [ ] follows the style rules, when it changes something on screen
- [ ] breaks no decided rule, and explains any guideline it departs from
- [ ] builds nothing from the planned list without Carlos's go
- [ ] passes the automatic checks
- [ ] updates `ADJUSTABLE_PARAMETERS.md`, and this file if a rule changed

## Where the game does not follow the rules yet

Fix these when work reaches them. Do not copy them into new content.

| Today | Rule |
|---|---|
| Most of the game was drawn before the style rules. Bring each part up to them when work reaches it | V1 to V61 |
| The first layouts of stages 1, 2, 3 and 5 have no gap 2 bricks wide all the way up. Their blueprints do | S4 |
| World 1 has only its drop, and no drawn room behind its bricks. World 2 has both | V29 |
| With survival skills, the bot beats the Crusher in up to 97% of fights | Balance targets |
| The strongest weapons end a phase before each attack has shown twice | X20 |
| The bot beats the Pipe Snake with the Heated bat in only 83 of 160 fights | Balance targets |

## Planned, not approved

The study and the style guide propose these. Carlos has not approved them one by one. Each needs a go before it
is built.

1. **Make room for more worlds:** one list for all stage data.
2. **Quiet moments:** a magnet pulse to bend the ball.
3. **Hype skills:** the four skills and prices in the [hype meter guide][hype]. The meter itself is in the game. The skills wait for Carlos's playtest of it.

World 2 is blue, and its bricks are drawn as factory walls like World 1's (**decided**). Its three stages,
with ice, frost, plated cobalt and freezers, are in the game, and so are the Heated bat, the Thermal ball and the Cobalt
plating. Its boss is the Pipe Snake, in stage 8, and the boss's valve pays for the Freeze core.

Worlds 3 to 5 (Greenhouse, Foundry, The Core) are ideas only.

## Decided, not scheduled

Carlos wants these, but has not said when. Plan for them, and ask before building one:

- session lengths, with waves of bricks
- three marks for each stage (G35)
- bonuses for matching sets of robot parts
- from the design document: the slow-motion zone, cosmetics, the map and checkpoints

## Open questions for Carlos

Add new ones here, with what to do until Carlos answers.

None at the moment.

## Decision log

Newest first. Add a line when Carlos decides something that changes a rule.

| Date | Decision |
|---|---|
| 2027-01-02 | The Riveter hung there idle for too long, so it shoots sooner and more often (E5) |
| 2027-01-02 | Small enemies explode when they are defeated (E15) |
| 2027-01-02 | The Crusher must not wait for the player to step under its jaw: in phase 2 the jaw falls sooner once the robot is there, and in phase 3 it attacks without waiting (X43) |
| 2027-01-02 | Enemies no longer fly off at the last bricks. They stay, and the stage ends only when every enemy on the screen is destroyed too (E9). This replaces the rule that a stage is won by its bricks alone |
| 2027-01-02 | In Rage the bat passed through the Riveter. It now hits every small machine it reaches (E14) |
| 2027-01-01 | An enemy that dives at the robot now and then, so the bat can also damage one directly (E14) |
| 2027-01-01 | Go for a harder World 1, weapons first: the Spiked bat and the Long blade hit bosses x2, World 1's gear costs more, and then small machines come to the stages (E1 to E13, G29 to G35, T4, T5) |
| 2027-01-01 | The bosses are too easy, so every boss is more aggressive in its second and third phases (X41). The Crusher's jaw comes back up much sooner, and the Pipe Snake is faster in its last phase |
| 2027-01-01 | The launch hits with the weapon: its damage and its power to go through bricks count from the first hit (R3) |
| 2027-01-01 | The robot flies over an open drop instead of standing on a floor, because then not losing the ball explains itself (R1, V29). This replaces V29's metal floor and V58's beam. The Crusher's slam and the Pipe Snake's ice now work in the air |
| 2027-01-01 | The floor of the Cooling Plant also looked like a row of bricks, so it is now one long beam (V58) |
| 2027-01-01 | The gold inside the chest stayed too long after the loot, so the chest is empty once its last coin or ore is out (G3) |
| 2027-01-01 | The chest jiggles when it lands, so it feels heavier (G27) |
| 2027-01-01 | Go for the new chests after a review against these rules: one for each world and boss, clear names, a heavier hit, the boss part last, and a press to skip the loot (G23 to G28) |
| 2027-01-01 | The first hit opens the chest, because there is no launch button any more (G3) |
| 2026-12-31 | The hits show the hype, and on fire the ball explodes like a weak Explosive ball (H16, H17). It also hurts a boss slightly more, which replaces the part of H6 that said never |
| 2026-12-31 | The strength bar does not start again when the button is held too long, because that is counterintuitive. Past the gold the hit is a little stronger than a normal one (R12) |
| 2026-12-31 | The robot turns to face the way it moves, so its horn points there. The bat stays in the same hand (R15) |
| 2026-12-31 | Go for the hype meter and the burning ball. The four hype skills come after a playtest |
| 2026-12-31 | The hype rules H1 to H15 are approved, and every player has the meter from the first stage instead of unlocking it with a skill. Building it still needs a go |
| 2026-12-31 | The launch button is gone. Holding the hit button fills a strength bar, and letting go at the right moment gives more power and speed, on every hit and also the launch (R3, R11 to R14) |
| 2026-12-31 | Every ore changes in number from run to run, in the order of its value: common stays the most common, then medium, then rare. This replaces the fixed loot of L3 and B12 |
| 2026-12-31 | Each world has its own common, medium and rare ore, and rare ore is not in every run, so stages are worth playing again (B19, B20). Gear of a world is made from that world's ores (G13). Scrap and crystal left World 2, and copper took their place |
| 2026-12-31 | Go for the new menus: one base with three tabs, a workshop of cards, a new stage and results screen, settings and large text (U1 to U18) |
| 2026-12-31 | Special balls start weaker, and their full strength is part of the skill tree (G21). The explosive ball cracks cobalt, and breaks it in one explosion once upgraded (B17) |
| 2026-12-31 | A new material tells the player which weapon it unlocks, because the way weapons are unlocked was confusing (G19) |
| 2026-12-31 | Go for the Android version, so Carlos can play on a phone while away from the laptop (A9) |
| 2026-12-31 | The Crusher slides over the robot before it slams, and its body shows the damage in each phase (X31, X40) |
| 2026-12-31 | No exceptions to X37: the Crusher maul stays weak against the Pipe Snake, instead of also breaking its thick ice |
| 2026-12-31 | The boss rules X18 to X40 are approved |
| 2026-12-31 | The Pipe Snake's last phase takes turns between breath and icicles, and the hammer gets stronger against it at the same time |
| 2026-12-31 | Both bosses look at the robot before they attack, and wait a moment after they hurt it |
| 2026-12-31 | The Crusher moves faster and slams its jaw more often in its second and third phases |
| 2026-12-31 | The Pipe Snake moves faster in its second and third phases |
| 2026-12-31 | The rules for layouts that change each run are approved (L2 to L12), with a go to build them. Coins move between marked spots, which replaces the fixed coins of 2026-12-30 (B3) |
| 2026-12-31 | A ball stuck between the ceiling and the Pipe Snake must not eat its health with one swing (X17) |
| 2026-12-31 | Bricks are placed at random in each run, inside a pattern drawn by hand, because the stages felt stale (L1). This replaces the part of B11 that said a stage always looks the same |
| 2026-12-31 | The Crusher maul was too strong in World 2, so it needs 2 hits to break cobalt through its steel plate (B17) |
| 2026-12-31 | The bat is drawn in front of the robot's arms (R1) |
| 2026-12-31 | The Pipe Snake's steel belly stops every bat, and only the Crusher maul cracks it, in 2 hits. This replaces the half damage from below (X9). Its freezer brings the ice back every 3 seconds instead of 6, because the last phase felt easier than the others |
| 2026-12-31 | No button cuts the boss's WARNING short (X16) |
| 2026-12-31 | The Pipe Snake's last phase is a bit harder: steel belly, thick ice below that takes several hits, and frost on top. From above a hit still does full damage |
| 2026-12-31 | A boss hides until the ball is launched, and a flashing WARNING comes before it, after Mega Man Zero (X15, X16) |
| 2026-12-31 | The Heated bat itself gives off steam, and more when it hits the ball, so it looks heated (B16) |
| 2026-12-31 | The robot's crest takes the armour's colour, instead of a V-shaped plate on the forehead (D4). Go for the new robot and its armour |
| 2026-12-31 | Armour changes the body a little, has one idea behind its bonus and stays robotic, like the armours of Mega Man X and Zero (D1 to D4). A first version was too much like fantasy and too noisy |
| 2026-12-31 | The robot looks less like a toy, with a head after Carlos's sketch |
| 2026-12-31 | World 2's boss is the Pipe Snake, picked over a giant fan |
| 2026-12-31 | Every world is its own: its mechanics, levels, boss, weapons and items all belong to it, and no two bosses feel alike (P6, X12, X13) |
| 2026-12-31 | The Compressor is dropped as World 2's boss, because it looked and played too much like the Crusher |
| 2026-12-31 | Go for the rest of World 2: stages 6 and 7, and a new boss |
| 2026-12-31 | Melting and breaking frost need a clearer sign, with a heat wave for the Heated bat and the Thermal ball (B16) |
| 2026-12-31 | The scenery must not look like something the ball can hit, so the clamps on the Cooling Plant's pipes are gone (V58) |
| 2026-12-31 | Go for the two items made from ice: the Heated bat and the Thermal ball |
| 2026-12-31 | Go for World 2's first stage, stage 5, where frost cracks only from a ball that was swung at (B13) |
| 2026-12-31 | To avoid visual noise, a skill's mark vanishes 1 second after the skill is ready, until it is used again (K3) |
| 2026-12-31 | World 1's gear and coin bricks follow the same pattern as scrap and crystal: the material is set in the wall (V57) |
| 2026-12-31 | The rules for how skills look, sound and recharge are approved (K1 to K8) |
| 2026-12-31 | The dash shows when it is ready, with a mark close to the robot. The look of skills becomes a set of proposed rules (K1 to K8) |
| 2026-12-30 | Materials grow out of the wall in World 2 and every later world (V57). World 1's scrap and crystal bricks are redrawn the same way, and the freezer keeps its window with ice cubes for its industrial feeling |
| 2026-12-30 | World 2's bricks are drawn in the same style as World 1's, as frosty blue factory walls. This is a go for the drawings only |
| 2026-12-30 | Bricks look like pieces of a dirty industrial brick wall, after the brick tiles of Terraria, with the material set in them (B10) |
| 2026-12-30 | Bricks are full blocks with a clear edge, and each type has a few drawings (B10, B11) |
| 2026-12-30 | Go for the new bricks and materials of World 1: scrap bales, crystal clusters, gearboxes and coin stacks. Gearboxes always give brass, and brass prices rise to match (B12) |
| 2026-12-30 | A brick must reflect the item it drops (B9). The bricks and materials get a rework, after a study of games built on resources |
| 2026-12-30 | The style guide is approved: its look, the lit eyes for the robot, the red ball with a pale gold rim, and a second font for sentences (V1 to V47) |
| 2026-12-30 | The ball always goes through coin blocks, whatever weapon is equipped (B8) |
| 2026-12-30 | A beaten boss explodes and leaves a chest of its own. The Crusher's balance is good with the hammer |
| 2026-12-30 | Go for the study's first cycle, which finishes World 1: a gap in stage 3's wall, the Crusher's floor slam, and a weapon from its part |
| 2026-12-30 | All worlds, levels, bosses, items, weapons and robot parts must feel like one world (P5) |
| 2026-12-30 | Longer sessions add waves of bricks. This replaces the design document's extra rows |
| 2026-12-30 | Robot parts need no downside, and matching sets will give bonuses. This replaces the design document's trade-off on every part |
| 2026-12-30 | Later bosses may rebuild bricks. The Crusher still does not |
| 2026-12-30 | World 2 is blue |
| 2026-12-30 | The game will be ported to mobile devices, with touch controls |
| 2026-12-30 | Crafted weapons send the ball through red bricks. The hammer breaks purple in 1 hit and golden in 2 |
| 2026-12-30 | A new game shows no item boxes |
| 2026-12-30 | Replaying stages gives EXP, with a limit against farming. One skill point per level |
| 2026-12-30 | The chest's items show only when it opens |
| 2026-12-30 | Used consumables are gone, also after a loss |
| 2026-12-30 | One weapon slot at first. More come from skills or gear |
| 2026-12-30 | Xbox, PlayStation and Nintendo controllers are supported |
| 2026-12-30 | Boss bricks do not come back. This replaces the design document's boss that rebuilds its cover |
| 2026-12-30 | Coin blocks are placed from the start |
| 2026-12-30 | Stages are narrower and faster |
| 2026-12-29 | Boss attacks can be smashed or parried |
| 2026-12-29 | Each brick drops only its own material |
| 2026-12-29 | The ball hurts the robot's body. This replaces the design document's safe block |
| 2026-12-29 | The robot is seen from the front, with its arms over its body |
| 2026-12-28 | 640×360 screen, robot part slots, 16×16 ball, bosses of 128×128 or larger |
| 2026-12-28 | Worlds are nodes on a map. This replaces the continuous map in `PROJECT_OVERVIEW.md` |
| 2026-12-28 | The design document's original ideas are approved, and the game uses Godot 4.8 |
