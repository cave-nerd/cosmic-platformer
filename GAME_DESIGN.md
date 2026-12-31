# Cosmic Platformer — Game Design Document

## Core Vision
A 2D side-scrolling platformer with a cosmic, adventurous, misty aesthetic. Classic platformer feel with deep combat and exploration. Placeholder shapes for now — textures by nanobanana later.

---

## Level Structure

- **50 total levels** across 5 zones (10 levels per zone)
- Each level has a clear **Level Exit portal** at the far right end
- Boss fights every 10 levels: **Levels 10, 20, 30, 40, 50**
- Mini-boss fights at: **Levels 5, 15, 25, 35, 45**
- The exit stays locked until the boss or mini-boss is defeated
- Level 50 has no portal. What the player does after its boss sits down picks one of four endings
- Player retains weapons and orb count resets each level
- Every level is hand-made. Level 1 lives in `World.tscn` and levels 2–50 in `HandmadeLevels.gd`
- Gaps are crossed by steps, moving platforms, crumbling planks or bounce pads, depending on the zone
- Player gains +1 HP on level clear (up to max)

### Hand-made Levels
| Level | Name | Idea |
|-------|------|------|
| 1 | First Crossing | Teaches the controls; only soldiers, so levels 3, 4 and 6 introduce the rest |
| 2 | The Broken Bridge | A crumbling high road with a richer low road underneath |
| 3 | The Watchtower | Zigzag up a tower full of shooters, then down the far side |
| 4 | The Sunken Hall | Shield guards in roofed halls, or a way over the roof |
| 5 | Sentinel's Gate | Mini-boss arena with ledges and springboards |
| 6 | The Laser Locks | Beam corridors to time or dash through |
| 7 | Springboard Gardens | Islands high in the air, reached by bounce pads |
| 8 | The Drift | Moving platforms with hardly any ground and one rest island |
| 9 | The Long Fall | Starts at the top of the world and drops to the bottom |
| 10 | The Guardian's Throne | Golden stairs to a tiered boss arena |
| 11 | The Hopper Pits | Two pits of hoppers under cracked planks; the Nebula Scatter turns up here |
| 12 | The Breathing Deep | Teaches updrafts, up to three in a row with no footholds |
| 13 | Lights Out | A dark level with lanterns to wake |
| 14 | The Stone Press | Crushers in halls, over spikes and above small platforms |
| 15 | The Second Watch | Mini-boss arena with updrafts at both ends |
| 16 | The Beam Well | Up a well on updrafts with beams across them, then down a shaft |
| 17 | The Ferry | Three stretches of long, slow moving platforms |
| 18 | The Drowned Garden | A dark, dead garden of trees, water and floating isles |
| 19 | The Falling Road | Nearly every foothold crumbles |
| 20 | The Hollow Guardian | A wide boss arena in tiers, with updrafts at both ends |
| 21 | Behind the Door | Teaches blossoms over safe ground, then over nothing |
| 22 | Opening Hours | Blossoms nearly all the way: waves to follow and a climb where they trade places |
| 23 | The Long Vines | Teaches vines along a river, up to three in a row |
| 24 | The Great Tree | Up one enormous tree and down the other side |
| 25 | The Grown Watchman | Mini-boss arena of mushrooms and blossoms |
| 26 | The Listening Shore | Leaf boats on quiet water; the first stretch has no enemies |
| 27 | The Slammed Gate | Halls of crushers and a gate to get over |
| 28 | The Night Garden | A dark level where the flowers and vines glow |
| 29 | What It Planted | A high road of everything so far: vines, blossoms, updrafts and planks |
| 30 | The First Gardener | Boss arena with blossoms and a vine over the middle |
| 31 | The Foundry Door | Teaches belts between two stretches of ground, then over nothing |
| 32 | Strike While It Glows | Teaches anvils: glowing bridges and a climb against the clock |
| 33 | The Night Shift | Belts under presses, first with the player, then against |
| 34 | The Smokestack | Up two chimneys on hot air and glowing plates, down the outside |
| 35 | The First Watchman | Mini-boss arena; an anvil on the floor lights the upper plates |
| 36 | The Slow Pour | Slow hoists over molten metal |
| 37 | The Unfinished Sun | Up and over a huge broken sun with the relic in its heart |
| 38 | Banked Fires | A dark level where anvils and their plates glow |
| 39 | The Long Shift | Everything in the forge, one after another |
| 40 | The Keeper of the Fires | Boss arena with an anvil in the middle and a belt over it |
| 41 | Above the Weather | Teaches stars over safe ground, then in rows over nothing |
| 42 | The Turning Sky | Teaches slabs of day and night: crossings and a long climb |
| 43 | Tolle's Stair | Up two broken stairs to the top of the sky, then down the far side |
| 44 | Where the Wind Was | Updrafts and stars, one handing over to the other |
| 45 | The Last Watchman | Mini-boss arena with a slab of day and one of night |
| 46 | The Empty Chairs | Nine chairs and nobody to fight, then slow slides between stars |
| 47 | The Sowers' Sky | Long chains of stars under the constellations of the Sowers |
| 48 | As Far as the Dark Goes | A dark level where stars and slabs glow |
| 49 | Everything It Learned | Springboards, blossoms, a vine, an anvil, a belt, wind, stars and slabs in a row |
| 50 | The Edge of the Garden | Boss arena with day, night and a star over the middle |

### Blossoms and Vines
- **Blossom** (`Blossom.gd`): a flower that is open for 3.4s and closed for 1.6s. Only the open one holds the player. It shivers and curls up before closing, with a rustle for whoever stands on it, and swells before opening. Neighbours open a quarter of the cycle apart, so a row can be ridden like a wave
- **Vine** (`Vine.gd`): swings by itself. A player in the air who touches its end holds on; a jump lets go with the speed of the swing, which carries the player until they steer or land, and leaves one more jump, a dash just lets go

### Belts and Anvils
- **Belt** (`Belt.gd`): carries whoever stands on it at 70 to 110 pixels a second, the way its arrows run. The player walks at 240
- **Anvil** (`Anvil.gd`): any weapon can strike it, and shots ring it and fly on. Its plates (`ForgedPlate.gd`) glow and hold the player for 9s. They go from white to red as they cool, shiver for the last 1.4s, and show as a dashed line while cold. Another blow starts the time again. Every run of plates starts next to its anvil, so nobody is stranded

### Stars and the Turning Sky
- **Star** (`SkyStar.gd`): touching it throws the player up and gives both jumps and every dash back. It rests for 1.6s
- **Day and night** (`SkyPlate.gd`): slabs of day hold by day and slabs of night by night. The first jump after standing on something turns the sky, even just past the edge; a double jump, a star, a bounce or walking off an edge doesn't. So the next slab must be missing before the jump. Whoever has it the wrong way round can jump on the spot first. A sun or a moon under each slab tells them apart without the colours. Every level starts by day

### Updrafts and Darkness
- **Updraft** (`Updraft.gd`): rising air that carries the player to its top, holds them there and gives both jumps back, though not in the middle of a jump out of it. Enemies and shots ignore it
- **Dark levels** (13, 18, 28, 38 and 48): only the player, the enemies' eyes, pickups, beams and lanterns give light. A lantern (`Lantern.gd`) wakes when touched; waking all of them drops 7 orbs at the last one. A flag saves which ones are lit

### Zone Themes
| Zone | Levels | Name             | Color Palette         |
|------|--------|------------------|-----------------------|
| 1    | 1–10   | Cosmic Ruins     | Purple / Teal         |
| 2    | 11–20  | Void Depths      | Dark Blue / Indigo    |
| 3    | 21–30  | Nebula Gardens   | Magenta / Green       |
| 4    | 31–40  | Star Forge       | Orange / Red          |
| 5    | 41–50  | Eternal Sanctum  | Gold / White          |

---

## Combat System

### Melee Weapons
- **Dagger** — Fast, low damage (1). Assassin's weapon — grants Misty Veil stealth when equipped.
- **Void Blade** — Slow, high damage (2), sweeps wide, knocks enemies back.

### Projectile Weapons
- **Alien Pulse Gun** — Rapid teal energy bolts, medium range.
- **Nebula Scatter** — Five-shot spread, short range (from level 11).
- **Star Cannon** — Slow heavy bolt (4), pierces enemies (from level 21).

All guns are held at the hip and fire from the barrel (`MUZZLE` in `Player.gd`), low enough to hit a hopper on the same floor.

### Future Utility
- **Grappling Hook** — Mid-game unlock (~level 25 area). Swing across gaps.

### Weapon Cycling
- **E** key or the mouse wheel cycles through owned weapons.
- **1 to 5** pick a weapon directly; each keeps its number: dagger, void blade, pulse gun, nebula scatter, star cannon.
- Weapons found as pickups in the world.

---

## Misty Veil (Dagger Stealth)

When the Dagger is equipped:
- Player becomes semi-transparent (misty blue tint, 50% opacity)
- Enemies **will not detect or attack** the player
- Player can **phase through enemy contact** without taking damage
- Veil **breaks for 0.5s** when the player attacks
- Taking damage also reveals the player (invincibility flash overrides veil)
- Boss enemies **ignore the veil** — they always detect the player
- Bosses sleep until the player steps into the arena, and can't be hurt from outside it

---

## Enemies

### Regular Enemies (all levels)
- Patrols platform, chases when player enters 200px detection radius
- Detection is blocked by Misty Veil
- Stats scale per zone: HP 2→6, Speed 55→105

### Wisp (levels 3-10, and most levels from 11 on)
- Flies. Hovers around one spot. Drifts at a player it can see, flares for 0.35s, then darts in a straight line. It stops aiming 0.14s before the dart, so a quick dodge isn't followed. None hang in the way of a bounce. HP: 2, then 3 from zone 2 on. Gives up when drawn too far from home

### Hopper (levels 2, 4, 6, 7, 9 and most from 11 on)
- Crouches, then leaps at the player. Never leaps where there is no ground to land on

### Crusher (levels 4, 9 and 14; also in 27, 33 and 39)
- A hanging stone that shakes, then slams down when the player walks underneath. It can't be destroyed
- The slam kills any enemy below, shielded or not, so guards can be lured under it. Only the player sets it off, by stepping under its edge, so a guard close behind is caught

### Mini-Boss (levels 5, 15, 25, 35, 45)
- **Nebula Sentinel** — HP: 15–23 (scales with zone). In level 25 it is the Grown Watchman, in level 35 the First Watchman, in level 45 the Last Watchman
- Phase 1: Patrol + dash attack
- Phase 2 (<40% HP): Faster dashes, brief shield (invincible) on each dash. On Hard the shield shortens along with the dashes, so it is never up much more than half the time
- Opens phase 2 with a shielded dash
- Drops 3 orbs on death

### Boss (levels 10, 20, 30, 40, 50)
- **Void Guardian** — HP: 30–50 (scales with zone). In level 30 it is the First Gardener, in level 40 the Keeper of the Fires, in level 50 the Void itself
- Phase 1: Patrol + fires 1 projectile burst
- Phase 2 (<60% HP): Chases player, fires 2-shot burst
- Phase 3 (<30% HP): Fast chase, 3-shot spread burst
- From phase 2: turns gold, leaps and sends a shockwave along the floor both ways. Ledges are safe and a blade can deflect it
- Opens each new phase with a slam
- Drops 5 orbs on death
- Boss health bar shown at top of HUD

### Boss elements
- Each zone's bosses have their own colours and element: fire (1–10), violet void flame (11–20), petals (21–30), molten sparks that fall (31–40) and starlight (41–50)
- More of the boss burns in every new phase. The element gathers around it before a dash or a slam, trails its shots, bursts at a slam and tears it apart at the end. The Sentinel's shield is a visible bubble
- Only for show: `BossEffects.gd` never touches the fight. The sprites are made by `tools/make_effects.py`

---

## Player

- **Movement**: Left/Right or A/D (or gamepad), double jump (Space/Up/W), wall jump
  - First jump: moderate height (~138px)
  - Double jump: a burst from the jetpack, with flames (`Jetpack.gd`) and extra lift (~215px from apex)
  - A jump pressed up to 0.1s before landing still counts
- **Attack**: Z, X, J or left click; hold to keep attacking
- **Dash**: Shift or K; from a wall slide it goes away from the wall. Dashes come back on the ground, a quarter second after the last one ends
- **Cycle weapon**: E key, mouse wheel or 1 to 5
- **Starting HP**: 3 (max 3; clearing a level restores 1, or everything after levels 5, 10, 15... in Adventure)
- **Respawn**: Falling returns the player to the furthest solid ground reached

---

## Title, Pause and Saving

- **Title**: Left/Right picks the mode, Up/Down (or the D-pad) the difficulty, Enter continues its saved run (or starts one), N twice starts a new game
- **Pause**: Esc or gamepad Start; Q or gamepad Back quits to the title
- Each mode has a saved run for every difficulty, eight in all. The title shows where each stands and which difficulties are beaten, and the Rogue panel shows the furthest level ever reached
- **Practice** (P or RB on the title): play any level with fitting weapons and health. It follows the Adventure rules and never touches the saved runs
- **Options** (O or LB on the title or pause screen): music and effects volume, fullscreen (also F11), screen shake, play log folder
- **Adventure**: flags on each stretch of solid ground after the start save and heal some health (10% of the maximum on Normal). Dying returns the player to the last flag with the health they had there, or half if that is more; orbs, weapons and beaten enemies are kept, bosses start over
- **Mending** (Adventure only) makes flags heal more for a time, up to 50%: a mending core on some towers adds 30% for 40s, a shard dropped by a quarter of ranged and shielded enemies adds 10% for 20s
- The healing numbers are at the top of `GameManager.gd`; the item strengths are in `PowerUp.gd`
- **Rogue**: no flags. The run is saved between levels, and dying deletes it and restarts at level 1. Quitting restarts the level, but health lost on it stays lost and a used Heartseed stays used

### Difficulty

| | Story | Light | Normal | Hard |
|---|---|---|---|---|
| Each hit costs | 25% | 50% | 100% | 150% |
| Enemy and boss health | 50% | 75% | 100% | 150% |
| Enemy shot speed and attack rate | 70% | 85% | 100% | 125% |
| A flag heals | 100% | 25% | 10% | 5% |
| Least health after dying | 100% | 75% | 50% | 50% |

- All of it is one table, `DIFFICULTIES` in `GameManager.gd`
- The warnings before attacks last equally long on every difficulty, and levels, relics, shop prices and endings are the same
- **Story** also helps with jumps: the third fall into the same gap sets the player down on its far side. For climbs without a pit, the pause menu can carry the player to the next stretch at any time (N or Y); after 90 seconds on one stretch a message says so. Bosses still have to be beaten
- Picking a difficulty on the title picks its run. Once it has been saved, an Adventure run can be moved down one step from the pause menu (L or X button, twice), in place of any run already there, and never up. A Rogue run keeps the one it started on, and the best level is kept for each
- Finishing level 50 in either mode marks the difficulty as beaten. Practice doesn't count. Beating a harder one does not count for the easier ones
- Practice uses whatever is picked on the title. The play log adds the difficulty to the mode, except on Normal

### Rewards for all four difficulties (spoilers)

Nothing in the game or the release notes says that these exist, until they are earned. Adventure and Rogue each count for themselves.

- **Adventure on all four**: the title opens once with *The Tenth Chair* (`tenth` in `Ending.gd`), and from then on C or R3 on the title changes who goes, the player or **the Void** (`VoidBody.gd`). The Void has saved runs of its own and plays differently (`Player.gd`, under `_is_void`):
  - It starts with 2 health instead of 3, and only ever holds the Void Blade. Where a weapon would lie there is an orb
  - **Glide**: holding jump while falling
  - **Step through**: a dash cuts whoever it passes for 2, pushes them back and gives the dash back. Bosses take 1 and give nothing back
  - **Song** (E or Y, every 7 seconds, `Song.gd`): foes in reach sleep for 4 seconds and shots in the air go out. A sleeping foe takes double damage, and killing one mends a quarter of a point. Bosses don't sleep
  - **Old words** (F, C, right click or RB, every 1.4 seconds, `Rune.gd`): three runes fan out and bend towards the nearest foe that is awake, 1 damage each. Walls and shields stop them
  - Oru knows it already, and the boss of level 50 is what it used to be
- **Rogue on all four**: the title opens once with *The Long Watch* (`watch` in `Ending.gd`), and a third mode of that name appears past Rogue. All ten bosses in a row on one life, with every weapon, 5 health and 3 dashes. Orbs are kept from shop to shop. The best time is kept for each difficulty

---

## The Sowers' Garden (spoilers)

- **Lore**: the Sowers grew the islands of level 7. When the Void came they hid their last garden and set their strongest gardener, now the Guardian of level 10, to keep the door. Carved stones in levels 1, 2, 4, 5, 6, 7, 9 and 10 tell this in pieces. Those from level 11 on tell what the Void did below: nothing was planted, the lanterns died, one garden could not be hidden, and the Guardian of level 20 was never a gardener
- **Levels 21–30** are the gardens behind the Guardian's door, and turn the story round. The Void first came to sit at the edge and listen to the Sowers sing. They took it for the end of the world and shut the gate, so it learned the song through the wall, got some of the words wrong and began to plant. The Guardian of level 30 is the first gardener it grew
- **Levels 31–40** are where the Sowers went next. Without singing nothing would grow, so they learned to hammer: belts, watchmen, and a sun bright enough to keep the dark away, which would not hold. They put the fires out and went up. From the stone in level 38 on it is the Void that speaks: it came in after them, found the forge cold, and lit it again in case somebody came home. The Guardian of level 40 keeps the fires in for them
- **Levels 41–50** are the sky the Sowers went up to. There was nothing to sow there, so in the end they sowed themselves: they are the stars. The Void followed as far as the dark goes and has sat at the edge since, one line short of the whole song
- **Way in**: level 7 has three sleeping buds. Hitting them with a blade from lowest to highest opens the flower gate on the highest island; a wrong order puts them back to sleep. The stone in level 6 gives the order
- **The garden**: daylight on a planet, with no enemies or hazards. Falling in the water only returns the player to the bank
- **Oru**, the last Sower, asks for three lost lights: up the great tree, behind the waterfall and in the high branches past the lake
- **Heartseed**: Oru's gift. Once per level it stops a killing blow and restores half of max health. It belongs to the run, like weapons, so Rogue loses it on death. Clearing the level recharges it; quitting and continuing does not
- Rogue only saves between levels, so quitting before level 7 is cleared loses the gift
- Afterwards the gate leads back to level 7, further along. The practice list gains the garden once it has been found
- With the Heartseed, the Guardian of level 10 falls in green and gold petals, a flower grows where it stood and its defeat message changes
- The code is in `Oru.gd`, `Bud.gd`, `GardenGate.gd`, `LostLight.gd`, `Dialogue.gd`, `GardenArt.gd` and `_level_0` in `HandmadeLevels.gd`; the harp is `garden_music` in `tools/make_sounds.py`

---

## Relics

- Every level hides one relic: on a side ledge, out of view, under an island or behind a fake wall that fades when walked into. Levels 1–10 hide embers, levels 11–20 seeds, levels 21–30 chimes, levels 31–40 keepsakes, levels 41–50 letters
- Each relic has a name and a line of story in `Relics.gd`, shown when it is found and on the relics page (R or X button on the title). Embers tell who the Sowers were, seeds what they meant to grow, the ten chimes are the song itself, in order, and the keepsakes are what each Sower left on a hook by the forge door, with one hook kept free for Oru. The letters are what they wrote before they lay down; the last one is from the Void
- Relics are saved apart from the runs, so they survive dying, new games and Rogue. They also count in practice
- The title counts every set, the practice list marks levels with a star, and the shop says whether the level's relic was found
- All ten embers turn the suit gold. All ten seeds leave a trail of starlight behind the player (`Trail.gd`). All ten chimes make flowers open where the player walks (`Footsteps.gd`). All ten keepsakes make weapons throw sparks. All ten letters put a circle of stars around the player (`Halo.gd`). All fifty bring morning to the title screen. None of them changes how the game plays
- The Sowers lit the embers on their islands and dropped the seeds when they fled the deep. Oru speaks of each set to a player who has all of it

---

## Endings (spoilers)

- The boss of level 50 is the Void. Beaten, it sits down and does not get up (`TheVoid.gd`). Weapons must rest for a second before anything counts, so the last blows of the fight decide nothing
- **Three strikes** end it: *The Dark Is Gone* (`dark`)
- **Four seconds beside it** with the weapon down make it speak, and the ending depends on what the player has:
  - *Somebody to Sit With* (`listener`): not all ten chimes, so nobody knows how the song ends
  - *The Rest of the Song* (`song`): all ten chimes. Ana and Tolle come down
  - *Everybody Home* (`home`): all ten chimes and the Heartseed. All eight come down, and the ninth chair goes to Oru
- `Ending.gd` tells each as a short scene, whose last picture stays with a line on how the run went and a nudge towards what was missing:
  - `dark` (29 seconds): the light where it sat swallows the stars, then the ground, until only the player is left. The music thins out to nothing
  - `listener` (33): the player walks over and sits. They hum by turns, and one star comes closer
  - `song` (47): both sing the last line. Up on the clouds Ana and Tolle hear it, Tolle puts the stair back, and they come down
  - `home` (59): the seed is planted and grows, all eight come down, Wren carries the ninth chair to Oru, and the Void is asked in through the gate
- An Adventure run stays at its last flag, so it can be ended another way. Rogue and practice runs are over
- Endings seen are saved with the relics and counted on the title. After *Everybody Home* the Void sits there with the player

---

## Cutscenes

- `Cutscene.gd` tells a story by the clock: captions, sounds, music and cuts are lists of times, and every picture follows from the time alone. A press goes on to the next caption, holding skips the rest, Esc or B skips at once. An ending skipped still shows its last picture
- **The opening** (`Intro.gd`, 45 seconds) plays before level 1 the first time a new game is started, in either mode, and never by itself again. It tells what the Sowers believed: gardens, the dark, the gate, and the player nine hundred winters later. Nothing in it may say what the Void came for, because levels 21–50 turn that round. The two eyes in the dark are the only hint
- **Scenes** (S or L3 on the title, `SceneMenu.gd`) plays the opening and the endings found so far again

---

## Sound

- Every effect and music loop is made by `tools/make_sounds.py`. Replacing a file in `sounds/` with another WAV of the same name swaps it
- One loop per zone, one for bosses, one for the title, one for the garden and the same tune sung for the two endings where the song is finished

---

## Alpha Testing

- Level 1 shows short prompts that name the keyboard or gamepad controls, whichever was used last
- The game writes `playtest_log.csv` in its user folder: level starts, deaths and their causes, falls, checkpoints, clears and times. Nothing is sent anywhere
- `tools/export.sh` builds the Linux and Windows zips in `build/`
- `tools/read_logs.py log1.csv log2.csv` sums the logs up per level

---

## Collectibles

- **Orbs** — scattered through levels and dropped by enemies/bosses
- Shown in HUD as running count
- The shop is a place between two gates (`OrbShop.gd`): two stalls on each side of the open gate, and the player walks to whichever is chosen with left and right, the stick or the mouse. Enter, A or a click buys, 1 to 4 buy from anywhere, and at the gate the same button goes on. Start always goes on. Jumping or striking at the gate is ignored for the first moment, so nobody skips the shop by accident
- **The lamp** (`ShopLamp.gd`) keeps the shop: the Sowers hung one by every gate. It has three greetings for each zone and a word about everything it sells
- Spent in the shop between levels, one of each item per visit: max HP (8 orbs, then 3 more each time, up to 8 HP) and dash charges (12, then 18, up to 4) last for the run; speed (6) and double damage (10) last for the next level
- With all 8 HP, the first slot sells shield plates instead (12 orbs, 6 more for each one held, up to 3). A plate blocks one whole hit and then breaks. Plates are kept between levels, and nothing heals them

---

## HUD Elements

| Element       | Position       | Description                          |
|---------------|----------------|--------------------------------------|
| HP            | Top-left       | "HP: * * *" style display            |
| Shield plates | After HP       | One violet pip per plate             |
| Dashes        | Below HP       | One small pip per dash, dim when spent |
| Orbs          | Below HP       | "Orbs: N"                            |
| Weapon        | Below Orbs     | "[Current Weapon Name]"              |
| Level         | Below Weapon   | "Level N  Zone name"                 |
| Boss Bar      | Top-center     | Red bar + boss name, hidden normally |
| Pickup Flash  | Center-screen  | Fades in/out on weapon pickup        |

---

## Texture Reference for nanobanana

### Player
- `Player/Sprite` — 32×64 rect — cosmic adventurer, teal/cyan suit
- `PlayerBody.gd` cuts the picture into limbs at the joints and poses them: standing, running, rising, falling, sliding, dashing, swinging and shooting. The weapon in the hand is the one in use. A new picture needs new outlines there and a new `player_body.png`, the picture without rifle, arms, legs and cape
- `Walker.gd` does the same for the legs of the soldiers and the Sentinel. The Guardian floats on its slab

### Enemies
- `Enemies/Enemy*` — 28×48 — basic alien soldiers, red/pink tones
- `Enemies/MiniBoss` — 40×60 — armored sentinel, purple/violet
- `Enemies/Boss` — 60×84 — large void guardian, deep crimson + orange crown

### Platforms
- `Platforms/Ground*` — ground-level bedrock, dark stone texture
- `Platforms/Platform*` — floating purple crystal platforms
- `Platforms/Z4_Isle*` — teal/aqua crystal islands
- `Platforms/Z5_Gate/Throne/Final` — golden sanctum stone

### Moving Platforms
- `VoidBridge*` — vertical movers, soft purple glow edges
- `SpireLift*` — vertical elevators, bright teal
- `ChasmHop*` / `RiftDrift*` — horizontal sliders, dark rock
- `SanctumFloat` — diagonal floater, gold shimmer

### Collectibles
- `Collectibles/Orb*` — 18×18 — glowing yellow-gold spheres

### Weapon Pickups
- `WeaponPickups/PulseGunPickup` — 30×8 horizontal, teal glow
- `WeaponPickups/VoidBladePickup` — 7×32 vertical, purple glow

### UI / Effects
- `LevelExit` — 64×72 portal frame, cyan outer / purple inner glow
- Projectile bolts — 18×5, teal (pulse gun), red (boss)
- Orb drops from enemies — 18×18 yellow-gold

---

## Technical Notes

- **Engine**: Godot 4.6, GDScript
- **Physics**: CharacterBody2D + move_and_slide
- **Moving Platforms**: AnimatableBody2D with direct global_position assignment
- **GameManager**: Autoload singleton — persists level/health/weapons between scenes
- **Level progression**: GameManager.advance_level() → reload_current_scene()
- **World size**: about 2400–5000px wide for levels 1–10 (levels 3, 7 and 9 are also taller), up to 6100px for the rest
- **Tests**: `GODOT=<godot> tests/run.sh`
