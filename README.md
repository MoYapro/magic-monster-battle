# Wand Magic

A 2D turn-based roguelite where mages wield wands loaded with spell graphs to fight through a series of battles.

## Gameplay Loop

```
Battle → Loot → Level Up → Path Selection → Battle → ...
```

- **Battle** — clear all monsters to continue; all mages die = run over
- **Loot** — pick up spells or wands dropped after the battle
- **Path Selection** — choose the next battle location (e.g. desert, water, forest)

**Run structure:** No win condition — the goal is to survive as many battles as possible. When all mages are dead the run ends and a new one can begin.

## Game Screens

### Battle View
```
+---------------------------+
|      Enemy Board (3x5)    |  ← enemies placed here
+---------------------------+
|     Mage Row              |  ← player's mages with their wands
+---------------------------+
|     Items & Mana          |  ← resources to spend each turn
+---------------------------+
```
Mages and monsters alternate taking actions. Goal: clear the board.

### Loot Screen
After each battle the player sees three areas:
- **New loot** — items dropped from the battle
- **Backpack** — currently stored wands and spells (limited space)
- **Mage wands** — the three equipped wands with their spell slots

The player freely moves loot between all three areas. Anything left in the loot area when the phase ends is lost. The phase ends explicitly when the player confirms they are done.

### Path Selection
After loot, the player picks the next battle from a random subset of currently unlocked biomes. The player is always shown **2 choices**; as more biomes unlock this may grow to **3**. 
The phase ends explicitly when the player confirms their selection.

**Biomes:**
- 18 biomes in **4 layers**: 5 starters → 9 mid biomes → 3 endgame biomes → The Source
- The **5 starter biomes** are available from the beginning and form an element cycle: Fire (Desert) > Ice (Tundra) > Nature (Forest) > Poison (Swamp) > Earth (Mountain) > Fire
- Each biome has its own monster roster and obstacle pool; some monsters are shared across biomes
- Monsters drop monster specific loot with per-monster drop chances
- Difficulty within each biome scales independently — the player can revisit easier biomes but they will outscale other biomes if they are battled more often
- Cross-biome synergy: spells looted in one biome can counter enemies in another (e.g. water spells block poison used by graveyard enemies)
- After ~10 battles in a biome a **boss fight** triggers
- The boss should combine some of the mechanics / actions / traits seen earlier in this biome 
- Defeating a boss unlocks the biome's children in the next layer
- Layer 2 and 3 biomes unlock when **any one** of their parents' bosses is beaten; The Source requires **all three** layer 3 bosses
- Path selection always shows a random subset of unlocked biomes
- Biomes sit on a 2D world map (hot/dry ↔ wet/cold, real ↔ fantasy); nearby biomes may lend stray monsters to each other

**Biome progression:**
```
Layer 1 (starters)   Layer 2                          Layer 3 (any one parent)
Desert    →          Pyramids, Coast
Tundra    →          Glacial Temple, Frozen Shipwreck
Forest    →          Jungle, Graveyard
Swamp     →          Ruins, Coast, Graveyard
Mountain  →          Cave, Volcano

                     Graveyard | Ruins | Volcano        →  Hell
                     Glacial Temple | Pyramids | Jungle  →  Astral Plane
                     Coast | Frozen Shipwreck | Cave     →  Underwater

Layer 4: Hell + Astral Plane + Underwater  →  The Source
```

## Core Systems

### Wand & Spell Graph
A wand holds between 2 (starter) and ~10 (end game) spell slots arranged as a **directed graph**. All edges point toward the tip — the tip is the graph's single endpoint (sink). On their turn, the player picks mana from the mana pool and places it onto spell slots. Each slot has a mana cost — when a slot has enough mana it is "charged". Once one or more slots are charged, the wand can be zapped at a target enemy.

**Wand Tip**
The tip is the sink of the graph and holds a tip spell that defines the hit pattern on the board. Examples:
- Single field (the default: an empty tip slot)
- Two horizontal
- Three vertical
- Area patterns

**Body Slots**
All other slots hold spells. Their position in the graph determines how they combine when fired together:
- *Sequential (in-line)* — spells on the same path to the tip interact **multiplicatively**
- *Parallel (branching)* — spells on separate branches merging toward the tip interact **additively**

This makes the graph layout and mana placement the core strategic decisions.

### Spell Types

**Projectile Spells** deal damage and may apply on-hit effects (e.g. Fireball, Magic Missile, Lightning Bolt). These are the primary offensive units.

**Spell Modifiers** alter the behaviour of the next projectile spell in the resolved cast sequence. They cost no mana and do not fire on their own. Effects include: extra on-hit effects, mana refund, damage multipliers.

**Alchemy Spells** are secret result spells produced by successful alchemy fusions. They cannot be found as loot — they must be discovered through experimentation.

### Wand Evaluation (Two-Pass at Cast Time)

When a wand is zapped the spell sequence (root → tip) is evaluated in two passes:

**Pass 1 — Alchemy Fusion (left-to-right)**

Scan for catalyst trios: a **catalyst spell** immediately followed by two **projectile spells**.

- The trio `(catalyst, reactant_1, reactant_2)` is looked up in the **Alchemy Table** (reactant order does not matter).
- The trio is replaced by the outcome and scanning resumes from the next unprocessed spell.
- If the catalyst is not in the leading position the three spells fire individually (no fusion).
- If no entry exists in the Alchemy Table the three spells act normally (they cast individual hits).

Grouping rules:
- Solo projectile → fires normally.
- Two projectiles in sequence → both fire as separate projectiles in one cast.
- Three with catalyst first → fusion attempted.
- Three without catalyst first → all three fire individually.
- Four projectiles in sequence → first three fuse (if valid catalyst), fourth fires normally.

**Pass 2 — Modifier Application (left-to-right)**

Each modifier applies its effect to the immediately next spell in the flattened post-fusion sequence.
- Modifier before a fizzle: consumed silently (wasted).
- Modifier before a backfire: **amplifies** the backfire.

The final output is an ordered list of projectile spells that are zapped at the target simultaneously.

### Alchemy Table

A static lookup table mapping `(catalyst, reactant_1, reactant_2)` → outcome. Every entry has one of three outcome types:

| Outcome | Effect |
|---|---|
| **Success** | A secret alchemy spell fires. On first creation it is marked as discovered in save data. |
| **Fizzle** | Nothing fires; mana is wasted. A fizzle visual plays. |
| **Backfire** | A negative effect triggers on the caster (e.g. self-damage, status effect). A backfire visual plays. |

**Example entries:**
- `fire, water, fire` → Steam *(blinds enemies in the area or conceals the caster)*
- `force_push, water, frost` → Ice Cube *(high damage + freeze)*
- `force_push, water, bone` → Soap *(cleanses poison)*
- `fire, water, frost` → Fizzle *(fire cannot combine water and frost)*
- `force_push, lightning, *` → Backfire *(hits the casting mage)*

### Catalysts

A small fixed set (~5–8). Each defines *how* reactants combine. A catalyst must be compatible with the chosen reactants — an incompatible pairing results in a fizzle or backfire (defined explicitly in the Alchemy Table).

Examples:
- **Fire** — heats reactants; works with combustible/thermal ingredients.
- **Force Push** — smashes reactants together; works with physical/dense ingredients.

### Visual Feedback

Cast-time visuals signal all three outcomes (success, fizzle, backfire). Because battles support undo, players can experiment with combinations safely in real battles.

### Discovery System *(planned)*

A codex screen lists all spells (drops + alchemy), biomes, and monsters. Discovered entries show a full description; undiscovered entries show only a silhouette/outline.

**Line of Sight**
The clicked cell cannot be targeted if a monster or a blocking obstacle (tree, stone, wall, etc.) occupies a cell in front of it in the same row. Low obstacles (bramble patch, pyre, tide pool, …) don't block. Multi-cell monsters can be hit through any uncovered cell. Only the clicked cell is checked — tip patterns still hit neighbouring cells "around the corner". Blocked cells show a grey hover outline and ignore clicks. The first two levels of a starter (layer 1) biome spawn only low obstacles, so early fights stay fair.

### Mages
The player controls three mages. Mages are lost permanently if killed in battle.

Each mage:
- Has one wand equipped for the current battle
- Has a **focus element** (a lootable, swappable item) that generates mana every round
- May carry additional wands and spells in a **backpack** (not usable mid-battle, rearranged in loot phase)

**Mage actions:** Zapping a wand is the primary action. Spell effects determine outcomes — damage, shields on one or multiple mages, stuns, blinds, kills, and other status effects that can negate incoming enemy actions.

- A mage can zap multiple times per turn if mana allows
- All three mages can act in a single player turn
- The player chooses where on the board to center the tip's hit pattern

**HP:** Each mage has their own HP value.

**Level Up Phase:** After each battle, the player upgrades one base stat of one mage. Upgradeable stats:
- Max health
- Max mana spend per round

### Enemies
Placed on a 5x7 grid. Stationary during battle. Cleared when HP reaches zero.

**Turn order (always telegraph → act → resolve, no interleaving):**
1. Each enemy rolls one of their actions and telegraphs it (target mage visible to player)
2. All mages take their turn (player acts freely across all three mages)
3. All enemy actions resolve simultaneously — unless the enemy is disabled (stunned, blinded, dead, etc.)

**Actions:** Each monster has a short list (1–3) of possible actions (attack, shield, spellcast, etc.). One is selected randomly each turn.

**Status effects:**
- *Stunned* — enemy action does not resolve this turn
- *Blinded* — enemy either misses entirely (50%) or hits a random mage instead of the telegraphed target (50%)

**Size:** Monsters can occupy multiple grid fields. Example: a shield ogre is 2 fields wide and blocks attacks for enemies behind it.

**Obstacles:** Static at battle start but can be destroyed or moved by spells.

**Scaling & Composition:**
- Starter monsters are fully predefined
- Later monsters have randomized stats, effects, and/or actions — monsters are composed from parts rather than hardcoded, to support this variety
- Difficulty increases with each successive battle

### Mana Pool
All three mages share a single mana pool that persists between battles.

- **Starting mana:** 10
- **Replenishment:** 2 mana per mage per turn (6/turn with a full party of 3)
- Each mage's focus element adds additional mana every round
- **Post-battle refill:** 50% of max mana (e.g. +5 if max is 10)
- **Mana cap** is determined by mage items (TBD — treat as a future variable in design choices until then)
- Each mage has a **max mana spend per round** stat that limits how much of the pool they can draw in a single turn; this stat is upgradeable (starts at 3, so 3-cost spells like Frost and the Bomb tip need an upgrade first)

**On each turn:** the player freely allocates mana across any number of wands, up to each mage's spend cap. If at least one slot on a wand is fully charged, that wand can be zapped. Multiple wands can be zapped in the same turn.

## Planned Features

### Battle
- [ ] Turn-based combat loop (mages and enemies alternate)
- [ ] Enemy behaviors and actions
- [ ] Win/lose condition detection
- [ ] Mana placement on wand slots (mana cost per slot, charge system)

### Wand System
- [ ] Path traversal during casting (sequential × parallel spell interactions)
- [ ] Spell tag interactions (fire+water cancel, poison+amplify multiply, etc.)
- [ ] Wand editor / rearrangement UI

### Loot & Progression
- [ ] Loot screen with new loot / backpack / wand areas
- [ ] Free drag-and-drop of loot between areas
- [ ] Backpack space limit
- [ ] Persistent mage/wand/backpack state between battles
- [ ] Focus element slot per mage

### Path Selection
- [ ] Boss fights for layer 2–4 biomes (they still count 10 wins as beaten)
- [ ] Biome-specific loot tables (loot currently comes only from per-monster drop pools)
- [ ] Stray monsters from nearby biomes (`stray_pool` / `stray_weight` exist but are unused)
- [ ] Assign a biome to the first battle (currently falls back to Desert and the win is not counted)
- [ ] Keep scaling or retire a biome after level 10 (level caps at 10, so a biome can be farmed indefinitely)
- [ ] Remove or hide the debug level spinbox in the battle screen

## Implemented Features

### Battle
- [x] Enemy grid (5×7) with placement, bounds checking, multi-cell enemy support, removal, and damage
- [x] Enemy display with name and HP bar; enemies removed at 0 HP
- [x] Three mages with HP bars (MageDisplay)
- [x] Mana pool display — individual droplets that overlap when count is high
- [x] Targeting mode: click wand tip → all valid targets highlight yellow
- [x] Hover during targeting: hovered cells/enemies/mages/wands highlight red, hit pattern applied
- [x] Wand firing: deals summed spell damage to all cells in the tip's hit pattern
- [x] Turn-based combat loop — mages act, then all enemy actions resolve simultaneously
- [x] Mana slot mechanics — place mana from pool onto slots; slots charge when cost met; discharge returns mana to pool
- [x] Enemy status effects: poison (⅓ of stacks dmg/turn, stacks lose ¼ per turn), fire (stacks dmg, halves each turn), wet (decay, interacts with fire); fire + wet cancel each other
- [x] Enemy armor (absorbs damage before HP) and block (prevents hit, consumes one charge per hit)
- [x] Shield full block: a hit the shield soaks completely lands none of its on-hit effects (statuses, venom/fire traits, pushes, slot blockers) — for monster attacks on mages and spells on any target; partial absorption still applies them; armor soaking a hit is not a shield block
- [x] Mage status system — statuses are typed objects with stacks; cross-type interactions handled at add time
  - [x] Fire: damages mage each turn by stack count, stacks halve after each tick, cancelled by wet
  - [x] Wet: decays by 1/turn, no damage, cancels incoming fire; capped at 10 stacks on every target
  - [x] Shatter: freezing a wet target uses up the wet, deals 2 damage per wet stack and adds 1 frozen turn per 4 wet stacks
  - [x] Poison: deals ⅓ of its stacks (rounded up) as damage each turn, then loses ¼ of its stacks (rounded up), so damage falls off unless new poison lands; ignores armor. Venom applies 3 stacks per damage
  - [x] Frozen: blocks the mage's zap action; melts completely when hit by fire
  - [x] Vine Snare: penalises the mage on zap (HP cost + heals the snarer); self-removes after zap or at turn end
  - [x] Leech: heals the source enemy by 1 per mana the mage spends; self-removes at turn end
- [x] Slot blockers (`SlotBlocker` / `SlotBlockers`): a wand slot can carry one blocker (kind + stacks); a blocked slot cannot be charged (its charges are lost when it gets blocked) and acts like an uncharged slot when the wand zaps — its spell is skipped and its chain ends there. **Frozen** thaws after 2 rounds or when a fire spell hits the wand; **Bramble** loses one stack per spell hit on the wand; **Tainted** loses stacks only to Cleanse (N stacks, taken slot by slot) and frees at 0. Blocked sockets are dimmed and ringed in the blocker's colour with its icon and stacks/rounds left
- [x] Wands are targets: clicking a wand while aiming zaps it; the hit harms nobody and only its slot blockers react
- [x] Frost Mage's Frost Nova freezes a slot of the target mage's wand instead of the mage (the slot is picked when the intent is rolled); only bosses freeze mages
- [x] Line-of-sight blocking — enemies and blocking obstacles (`is_blocking`) prevent targeting cells behind them; only the clicked cell is checked

### Wand System
- [x] Directed spell-graph wand (SpellSlotData with next_id chain toward tip)
- [x] Wand generator: randomised column layout, guaranteed single tip, all slots connected
- [x] Starter wands (`StarterWands`): a new run offers 4 different crude rods (Ember, Bone, Venom, Spark, Ward); each fits the starting allowance of 3 and at least 3 of the 4 deal damage
- [x] Body spells: Ember (fire), Frost (water), Venom (poison), Amplify (amplify), Shield (no dmg)
- [x] Tip spells: Line (3 vertical), Pierce (3 horizontal), Bomb (3×3 area), Bolts (8 directions)
- [x] Bomb has a hand-drawn icon; other spells show element-tinted abbreviation
- [x] Spell damage: each slot contributes damage summed at fire time
- [x] Two-pass wand evaluation: alchemy fusion pass (catalyst + two projectiles → lookup) then modifier application pass
- [x] Alchemy table: catalyst trios resolve to success (secret spell), fizzle (wasted), or backfire (damages caster)
- [x] Spell modifiers: apply to the next projectile — damage multipliers, extra on-hit effects
- [x] Backfire: resolves against the casting mage; amplified if a modifier precedes it
- [x] Multi-cast: consecutive identical spells merge into one projectile scaling quadratically (`damage × count²`, e.g. 5× Bone = 100)
- [x] Charged chains: spells only stack along a `next_id` chain — parallel slots fire separately; an uncharged slot ends a chain; when charged branches merge, each branch fires the shared segment as part of its own chain
- [x] Bone kill refund returns the zap's mana to the shared pool; the mage's spend allowance stays used
- [x] Default tip: an empty tip slot fires a single-cell hit and, like any tip, must be charged first (1 mana); there is no separate Single spell
- [x] Modifiers cost no mana: they are always charged, always active in their chain and never break it
- [x] Sunder (modifier): the next spell strips 2 armor per damage point; damage left after the armor breaks hits shield/HP normally (Troll drop)
- [x] Harmony (modifier): fuses every spell after it in its chain into one blast — 2 damage per different spell plus each different spell's single-cast damage and effects; duplicates add nothing; modifiers before and after it apply to the blast (Treant drop)
- [x] Detonate (projectile, 0 dmg): consumes the target's fire stacks and deals that much damage to every occupant in the surrounding cells; stacked Detonates multiply the burst by count²; resolves in cast order, so it can explode fire applied earlier in the same zap (Scorpion drop)
- [x] Status amplifiers (modifiers): Scorch Mark / Conductor / Toxin Edge — the next spell deals double damage (before armor/shield) to a burning / wet / poisoned enemy; the status is checked as each event hits, so a spell doesn't amplify itself but a later spell in the same zap does; different amps stack (×2 each), duplicates don't (Goblin / Bog Shambler / Shadow Panther drops)
- [x] Splash (modifier): the next spell also hits the cells orthogonally next to its hit cells for half damage (rounded down); two or more Splashes widen it to all 8 surrounding cells; splash goes through block/armor/shield and can kill or destroy obstacles, but applies no on-hit effects or bounces (War Drummer drop)
- [x] Distillation (modifier): turns the next spell's damage into extra stacks; on hit it first raises the poison already on the target by 25% (rounded up), before that hit's new stacks land
- [x] Cleanse (modifier): the next spell first strips N stacks of every status from its target (statuses without stacks are removed), N = that spell's mana (× merged count); a fire spell cleanses 2 × mana + 3 and its own fire is consumed, but its damage still lands (cleansing your own mage with Ember hurts); works on monsters and mages; `MonsterActionCleanse` strips a fixed amount (default 3) from an ally (Treant drop)

### Monsters
- [x] Cleave: damages all mages equally; respects attack multiplier
- [x] Take Cover: monster moves behind the nearest unoccupied obstacle or ally; rejects out-of-bounds and occupied cells
- [x] Summon Skeleton: spawn count scales with drummer HP (1 at full health, up to 3 at low HP); respects grid capacity; blocks respawn of already-alive skeletons
- [x] War Drummer (boss): forces Raise Fallen when no skeletons are alive or dead; otherwise selects randomly from action pool
- [x] Wet Healing trait: heals the monster each round by a per-monster amount per wet stack (Bog Shambler 5, Grove Tender 3, Treant 10); does not consume wet stacks
- [x] Revenge Revive trait (Bone Caller): when a monster dies, revives the strongest dead ally at full HP in its last cell (or a random free cell); monsters with Revenge Revive cannot be revived
- [x] Crag Arbalester (Mountain): 35 HP, armor 10, Crossbow Bolt 8, role Damage, rating 24; Anchored trait — pushes never move it (no art yet: drawn as a placeholder token)
- [x] Boss machinery (`BossData`, `BossRules`): phase 2 starts when the boss drops to 50% HP or below (checked after every zap and end turn) and calls `on_phase_change`; bosses can limit their action pool per phase; `on_round_end` (after monsters act) and `on_round_start` (before intents) hooks; bosses can spawn monsters and obstacles mid-battle on free cells with unique ids; a fallen boss routs every other monster
- [x] Untargetable (`StatusUntargetable`, shown as SUBMERGED / BURROWED): the monster's cells cannot be targeted, pattern hits, splash, bounces and blasts skip it, and it does not block sight; lasts its stacks in rounds
- [x] Fire Immune trait: fire spells deal no damage and apply no fire, and Detonate blasts pass it by
- [x] Desert boss **The Mirage Sultan** (2×2, 700 HP, Fire Immune, Venom 4; Royal Sting 14, Pincer Sweep 8 to all, phase 2 Burrowing Sting 22). Starts with 2 Mirage Doubles and 2 Scorpions. Phase 1 *Shimmer*: 2–3 new doubles appear near him at the start of a round only when none are left. Doubles share his name, colour, size, traits and phase-1 intents and *show* his current HP and statuses, but really have 1 HP: any damage (splash and poison ticks included) dispels them, fire passes through them, their attacks do nothing, they drop nothing. Phase 2 *Sandstorm & Burrow*: the doubles fade, he is BURROWED (untargetable) every other round and one mage is Blinded each round — a blinded mage's grid shot lands on a random cell around the clicked one
- [x] Tundra boss **The Pale Thane** (2×2, 800 HP, armor 20; Rime Lance 12, phase 2 Glacial Gaze 6 + freeze). Starts with 3 Skeletons; dead Skeletons rise again at full HP every round. Phase 1 *Rime Fortress*: two Ice Walls in front of him (cols 1–2, his rows) hide him and regrow every 2 rounds if destroyed. Phase 2 *Glacial Heart*: the walls shatter and stop regrowing; Glacial Gaze freezes its target for the mage's next turn unless another mage is still frozen; the same mage frozen two rounds in a row is encased for two turns; fire on the mage cancels the freeze and a full shield blocks it
- [x] Ice Walls (everywhere, not just the boss fight): a fire spell melts one outright and leaves puddles on its cells
- [x] Forest boss **The Thorn Stag** (1×2, 750 HP; Antler Charge 16, Trample 7 to all). Starts behind a Tree with 2 Shadow Panthers. Phase 1 *Growing Thicket*: a Thornbush sprouts on a free cell every round and grows into a blocking Tree after 2 rounds (when there is room above or below it); a freezing spell (Frost, Ice Cube) stops a sprout from growing for 2 rounds (not shown on the token yet); at the start of each round, if any of his cells is in sight he steps to the nearest spot fully out of sight (stays put if there is none). Phase 2 *Crown of Thorns*: every round a bramble grows into a slot of a random mage's wand His glade has fixed ground: two 2×2 ponds in the back corners and no other puddles. When he starts a round burning he wades into a pond (a hidden spot first), which puts out all his fire and leaves him Wet 2.
- [x] Swamp boss **The Plague Toad** (2×2, 800 HP, Venom 3; Tongue Lash 14, Bog Spit 10 + Wet 3). Starts with 2 Mudpits, 2 Tadpoles and a Bog Shambler. Tadpoles (1×1, 15 HP, Nibble 3, no drops) grow into Bog Shamblers after 2 rounds. Phase 1 *Spawning*: lays a tadpole on a free puddle every round (any free cell if there is no puddle; at most 4 alive), is SUBMERGED (untargetable) every other round while a Mudpit exists — destroying the last Mudpit surfaces it at once — and at round end swallows the weakest ally under 50% HP, healing by that ally's max HP. Phase 2 *Tainted Tongue*: every round taints a slot of a random mage's wand (Tainted 2) — only Cleanse frees it
- [x] Mountain boss **The Toll-King** (2×2, 900 HP, armor 30, Anchored; Warhammer 18, Ground Slam 9 to all). Starts with two Crag Arbalesters behind boulders and a War Drummer. Phase 1 *The Climb*: every 2 rounds two rocks fall into one of the three front columns and stay as blocking Stones. Phase 2 *The Toll*: at the turn of each round the mage who spent the most mana that round loses that much HP, ignoring shields (ties: every tied mage pays)
- [x] Boss layouts: bosses can place fixed obstacles and fixed mobs (e.g. Arbalesters behind boulders) before the random biome obstacles and mobs

### Loot
- [x] Each killed monster drops one spell from its own pool (2–3 spells); 1% chance of any spell instead, tips included
- [x] Drop weights: Amplify drops at a third of a normal spell's weight (`LootRoller.DROP_WEIGHTS`) and only Stone Giant, Witch and Fallen Paladin carry it
- [x] Every killed monster drops a spell into the loot area; the player may pick up at most 3 of them per battle (putting one back frees the pick)
- [x] One empty wand dropped per battle by the biome; longest body chain capped by layer (3 / 5 / 10), 50% chance of a tip spell
- [x] Tip spells only come from biome wands and the rare random drop
- [x] Whole wands can be dragged on the loot screen: loot wands onto a mage (the old wand goes back to loot), equipped wands onto another mage (the two wands swap; dropping anywhere else puts it back)

### Path Selection
- [x] Path selection screen showing 2 random unlocked biomes with name, tagline, and current level
- [x] 18 biomes in 4 layers (5 starters → 9 mid → 3 endgame → The Source), each with its own monster and obstacle pool
- [x] Biome unlock chain: layer 2/3 biomes unlock when any parent biome is beaten; The Source requires all three layer-3 biomes
- [x] Per-biome difficulty scaling: biome level = wins in that biome + 1 (max 10), scaling difficulty budget and elite chance
- [x] Boss battles: the 10th battle of a starter biome (after 9 wins) is its boss (`BiomeData.boss`, `BattleComposer.compose_boss`); winning it is the 10th win, which beats the biome and unlocks its children. The path card reads "Boss · <name>" and the battle banner "<Biome> · <Boss>"; bosses are in the debug monster list
- [x] Battles composed from the selected biome's monster and obstacle pools
- [x] Codex biomes tab listing every biome and its monsters

### UI & Art
- [x] Ember Grimoire look from `layout-drafts/` on every screen: shared palette (`Palette`), project theme (`assets/theme/ember_theme.tres`), bundled EB Garamond (OFL)
- [x] Layout stays 1280×720 and scales to any window; it is centred and the backdrop fills the space around it (`ScreenFrame`)
- [x] Shared drawing (`EmberDraw`) and components: framed panels, wax-seal buttons, HP bars, portrait badges, spell sockets (coloured ring, rune glyph, cost pips below), see `scenes/debug/ui_gallery.tscn`
- [x] Spell runes for every spell and alchemy result (`SpellRunes`, `RuneGeometry`)
- [x] Battlefield: ground tile per cell from the biome's mix (puddles show the wet tile), monster cards with intent chips (status and defence chips appear on hover), gold targeting overlay, area banner, Battle · Turn counter, END TURN seal; at turn end the monsters attack one by one, each hit showing before the next swing (input is blocked meanwhile)
- [x] Monsters as animated cut-out rigs (`ProceduralMonster`): idle breathing, attack (crossbows recoil instead of swinging), take hit, die, and a throat-sac puff when the Plague Toad attacks or heals — played from HP changes and turn ends; ground, base and boulder parts stay still
- [x] Monster and mage details panels (click a monster or mage card while no wand is aiming) and a Victory plaque before the spoils
- [x] Restyled loot (Spoils / Satchel / Wielded Wands), level up (The Embers Grow), path selection (area cards with approach pips) and game over (The Embers Fade)
- [x] Art pipeline: `python3 tools/export_art.py` exports ground tiles and splits each monster SVG into part layers with pivots and draw order (`assets/monsters/<id>/rig.json`); `tools/check_rig.py` verifies the layers re-stack to the full image

## Architecture

See [`docs/architecture.puml`](docs/architecture.puml) for the high-level component diagram.
