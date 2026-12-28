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
- Clearing level 50 shows the victory screen
- Player retains weapons and orb count resets each level
- Levels 1–40 are hand-made. Level 1 lives in `World.tscn` and levels 2–40 in `HandmadeLevels.gd`
- Levels 41–50 are laid out by `LevelPlan.gd` from the level number, so each one is different but always the same when replayed
- Gaps are crossed by steps, moving platforms, crumbling planks or bounce pads, depending on the zone
- Boss and mini-boss arenas after level 40 have three ledges, with the middle one higher or lower than the sides. Mini-boss arenas add two springboards
- In levels 41–50 spikes and laser gates can turn up on any stretch of ground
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

### Blossoms and Vines
- **Blossom** (`Blossom.gd`): a flower that is open for 3.4s and closed for 1.6s. Only the open one holds the player. It shivers and curls up before closing, with a rustle for whoever stands on it, and swells before opening. Neighbours open a quarter of the cycle apart, so a row can be ridden like a wave
- **Vine** (`Vine.gd`): swings by itself. A player in the air who touches its end holds on; a jump lets go with the speed of the swing, which carries the player until they steer or land, and leaves one more jump, a dash just lets go

### Belts and Anvils
- **Belt** (`Belt.gd`): carries whoever stands on it at 70 to 110 pixels a second, the way its arrows run. The player walks at 240
- **Anvil** (`Anvil.gd`): any weapon can strike it, and shots ring it and fly on. Its plates (`ForgedPlate.gd`) glow and hold the player for 9s. They go from white to red as they cool, shiver for the last 1.4s, and show as a dashed line while cold. Another blow starts the time again. Every run of plates starts next to its anvil, so nobody is stranded

### Updrafts and Darkness
- **Updraft** (`Updraft.gd`): rising air that carries the player to its top, holds them there and gives both jumps back, though not in the middle of a jump out of it. Enemies and shots ignore it
- **Dark levels** (13, 18, 28 and 38): only the player, the enemies' eyes, pickups, beams and lanterns give light. A lantern (`Lantern.gd`) wakes when touched; waking all of them drops 7 orbs at the last one. A flag saves which ones are lit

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

### Crusher (levels 4, 9 and 14, and under a small roof, mostly by the portal, in some levels from 41 on; also in 27, 33 and 39)
- A hanging stone that shakes, then slams down when the player walks underneath. It can't be destroyed
- The slam kills any enemy below, shielded or not, so guards can be lured under it. Only the player sets it off, by stepping under its edge, so a guard close behind is caught

### Mini-Boss (levels 5, 15, 25, 35, 45)
- **Nebula Sentinel** — HP: 15–23 (scales with zone). In level 25 it is the Grown Watchman, in level 35 the First Watchman
- Phase 1: Patrol + dash attack
- Phase 2 (<40% HP): Faster dashes, brief shield (invincible) on each dash
- Opens phase 2 with a shielded dash
- Drops 3 orbs on death

### Boss (levels 10, 20, 30, 40, 50)
- **Void Guardian** — HP: 30–50 (scales with zone). In level 30 it is the First Gardener, in level 40 the Keeper of the Fires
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
  - Double jump: extra lift (~215px from apex)
  - A jump pressed up to 0.1s before landing still counts
- **Attack**: Z, X, J or left click; hold to keep attacking
- **Dash**: Shift or K; from a wall slide it goes away from the wall. Dashes come back on the ground, a quarter second after the last one ends
- **Cycle weapon**: E key, mouse wheel or 1 to 5
- **Starting HP**: 3 (max 3; clearing a level restores 1, or everything after levels 5, 10, 15... in Adventure)
- **Respawn**: Falling returns the player to the furthest solid ground reached

---

## Title, Pause and Saving

- **Title**: Left/Right picks the mode, Enter continues its saved run (or starts one), N twice starts a new game
- **Pause**: Esc or gamepad Start; Q or gamepad Back quits to the title
- Each mode has its own saved run, and the Rogue panel shows the furthest level ever reached
- **Practice** (P or RB on the title): play any level with fitting weapons and health. It follows the Adventure rules and never touches the saved runs
- **Options** (O or LB on the title or pause screen): music and effects volume, fullscreen (also F11), screen shake, play log folder
- **Adventure**: flags on each stretch of solid ground after the start save and heal 10% of max health. Dying returns the player to the last flag with the health they had there, or half if that is more; orbs, weapons and beaten enemies are kept, bosses start over
- **Mending** (Adventure only) makes flags heal more for a time, up to 50%: a mending core on some towers adds 30% for 40s, a shard dropped by a quarter of ranged and shielded enemies adds 10% for 20s
- The healing numbers are constants at the top of `GameManager.gd`; the item strengths are in `PowerUp.gd`
- **Rogue**: no flags. The run is saved between levels, and dying deletes it and restarts at level 1. Quitting restarts the level, but health lost on it stays lost and a used Heartseed stays used

---

## The Sowers' Garden (spoilers)

- **Lore**: the Sowers grew the islands of level 7. When the Void came they hid their last garden and set their strongest gardener, now the Guardian of level 10, to keep the door. Carved stones in levels 1, 2, 4, 5, 6, 7, 9 and 10 tell this in pieces. Those from level 11 on tell what the Void did below: nothing was planted, the lanterns died, one garden could not be hidden, and the Guardian of level 20 was never a gardener
- **Levels 21–30** are the gardens behind the Guardian's door, and turn the story round. The Void first came to sit at the edge and listen to the Sowers sing. They took it for the end of the world and shut the gate, so it learned the song through the wall, got some of the words wrong and began to plant. The Guardian of level 30 is the first gardener it grew
- **Levels 31–40** are where the Sowers went next. Without singing nothing would grow, so they learned to hammer: belts, watchmen, and a sun bright enough to keep the dark away, which would not hold. They put the fires out and went up. From the stone in level 38 on it is the Void that speaks: it came in after them, found the forge cold, and lit it again in case somebody came home. The Guardian of level 40 keeps the fires in for them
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

- Levels 1–40 each hide one relic: on a side ledge, out of view, under an island or behind a fake wall that fades when walked into. Levels 1–10 hide embers, levels 11–20 seeds, levels 21–30 chimes, levels 31–40 keepsakes
- Each relic has a name and a line of story in `Relics.gd`, shown when it is found and on the relics page (R or X button on the title). Embers tell who the Sowers were, seeds what they meant to grow, the ten chimes are the song itself, in order, and the keepsakes are what each Sower left on a hook by the forge door, with one hook kept free for Oru
- Relics are saved apart from the runs, so they survive dying, new games and Rogue. They also count in practice
- The title counts every set, the practice list marks levels with a star, and the shop says whether the level's relic was found
- All ten embers turn the suit gold. All ten seeds leave a trail of starlight behind the player (`Trail.gd`). All ten chimes make flowers open where the player walks (`Footsteps.gd`). All ten keepsakes make weapons throw sparks. None of them changes how the game plays
- The Sowers lit the embers on their islands and dropped the seeds when they fled the deep. Oru speaks of each set to a player who has all of it

---

## Sound

- Every effect and music loop is made by `tools/make_sounds.py`. Replacing a file in `sounds/` with another WAV of the same name swaps it
- One loop per zone, one for bosses and one for the title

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
- **World size**: about 2400–5000px wide for levels 1–10 (levels 3, 7 and 9 are also taller), up to 11000px for the rest
- **Tests**: `GODOT=<godot> tests/run.sh`
