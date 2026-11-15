# New game concept: side-view pest control · Sune · 2026-11-15

**What changed:** Nothing in the game yet. We have a rough concept for a new game in [docs/CONCEPT.md](../CONCEPT.md), and "Are you Square?" is retired as our learning game ([decision 007](../decisions/007-new-game-pest-control.md)).

**Why:** Sune wants to build a game we care about. The idea: a low-budget intergalactic pest controller defends a customer's home (first job: a White House-like mansion with a made-up president) against an endless stream of alien insects, seen from the side, Lemmings-style.

**Decisions:**
- New game replaces "Are you Square?", built in this repo (decision 007).
- Dropped along the way: anything StarCraft (only used to explain the humans-vs-insects setup); a top-down view; direct unit control; a "protect the reactor" core.
- The president must be a made-up character, not a real person. Body parts pop off like a toy, no gore.
- Not decided: how to judge "the defence holds on its own", what the ship does, the name. Listed in the concept.

**How to test:** Nothing to play yet. Read docs/CONCEPT.md.

**Known issues / half-done:** The square game and its menus are still in the game until we start building the prototype. Maik hasn't seen the concept.

**Files:** `docs/CONCEPT.md` (new), `docs/decisions/007-new-game-pest-control.md` (new), this log.

**Cards:** None

## Later in the session: first rough prototype

**What changed:** The title screen now says "Pest Control" with a **Start job** button (Multiplayer is hidden; its code stays). The job: a house from the side made of blocks, a shovel (dig 3x3, fills your dirt bag; 5 shovels x 5 digs) and dirt (fill 3x3, squashes insects). Insects come from one side at a fixed interval, walk towards the president, climb 1-block steps, chew through dirt (fast) and house (slow), and die if they fall more than 5 blocks. The president walks the ground floor; each bite or a big fall costs a body part. Survive 3 minutes; stars = parts left. A radar warns which side the swarm comes from.

**How to test:** Start job. Try a deep pit on the radar side, dirt walls, or digging under the president.

**Known issues / half-done:** Simple shapes only, no sound. The old square game files are still in the repo but no longer reachable. Sune asked for a much richer version to judge it properly; that comes next.

**Files:** `scenes/game.tscn`, `scripts/game.gd` (new), `scenes/ui/title_screen.tscn`, `scripts/ui/title_screen.gd`, `project.godot` (name "Pest Control (working title)").
