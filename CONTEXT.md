# Context

- Project: gamejam2027 (Linear: `gamejam2027`, P-MCD-15)
- Active: yes
- Phase: building. The jam opened 2027-01-01 00:00 Central; the first design note and code are dated after that.
- Repos in this project: this one (the game) and `scryergg` (site and hosting, D-16)
- Jam deadline: 2027-01-28 23:59 Central
- Direction (owner, 2026-12-31): a map-based game under the scryer.gg name, in the Path of Exile genre with a different approach to power. Stack: Godot proposed, test in `godot/` (T-01). View: from behind, painted (D-11, D-12)
- Dev environment: see `.claude/project.json`

## Right now

| Work | Issue | State |
| --- | --- | --- |
| Menu, test room, shared rooms, pipeline | MCD-235 | On `main`, tested |
| scryer.gg page with email sign-up | MCD-242 | **Live** at https://scryer.gg. Sign-up page only; the game is a download (D-32). Shipped from `scryergg` by `_auto:deploy-site` |
| View, painted look, movement, levitation | MCD-243 | On `main` (D-11 to D-14). Waiting for the owner to play it |
| **The game in Godot** | MCD-244 | Fifth playtest built (D-100 to D-121). You start in the hideout, pick forest, plains, cursed forest or cave at the scrying table, walk through the portal, fight, and hold H to go home. Seven spells, blocking, hunting, breaking, refining, towers, caves, nine enemy kinds. Slice 1 of `game-plan.md` is playable. No clear yes on the engine itself yet (T-01). Then the three.js demo goes |
| The game itself | none yet | Approved as D-17 to D-70. **The jam version is D-42.** Starts once the engine is picked |

**Plan for the full cycle (MCD-257 to MCD-265):** `docs/game-plan.md` (January 2). D-84 to D-99 are what the owner asked for, P-18 to P-27 how Claude would do it. Waiting for his picks before building. `tools/map_shapes.py` is a prototype of the map shapes, not used by the game yet.

### Where things are

| Path | What |
| --- | --- |
| `godot/` | Engine test. `land.gd` and `walker.gd` are rules with no graphics; `tests/run.gd` tests them |
| `src/core` | Rules with no graphics: seeds, walking, messages, settings |
| `src/features` | One folder per feature, joined in `index.ts` only |
| `src/game` | Menu, test meadow, painted look (`paint.ts`), wizard, controls, network |
| `src/server` | Shared rooms, hosted from `scryergg/site` |
| `play/index.html` | The game page |
| `tests`, `e2e` | Rules tests, browser tests |

The test meadow is a stand-in place. Movement (D-13, D-14) and the painted look (D-12) are real; the place and the wizard are not designed yet.

### Backlog

Every open idea is an issue in Linear, under the milestones `Jam version` and `After the jam`.

### Godot test

**`recipe.gd` holds every land; add one there.** `land.gd` ground, rivers and caves, `layout.gd` where things stand, `walker.gd` movement and `bag.gd` items are rules without graphics. `flow.gd` and `crowd.gd` steer the raiders, `layout.gd` places their camps. `loot.gd` is every item, `spoils.gd` what falls, `waves.gd` sword slashes, `style.gd` the look of windows. `fighter.gd` is health and mana, `bolts.gd` the missiles, `bars.gd` the bars. `keep.gd` is the tower, cave mouth and hideout, `breaks.gd` what can be smashed, `spells.gd` the number keys, `counter.gd` the numbers at the top right. To change an enemy: `python3 tools/bake_raider.py . forest0` (land and role, needs `bpy`), then `godot --headless --path godot -s pack_raider.gd`. `tools/make_head.py` and `pack_head.gd` make the mage's head, `tools/make_sounds.py` every sound, `sounds.gd` plays them. `pack_nature.gd` turns the free nature pack into `nature/`, `kit.gd` loads it. `shape.gd` builds rocks and bushes, `hero_pose.gd` adjusts the free motions. Pictures: run with `-- shots=FOLDER only=meadow,camp clean`, or `only=place land=plains seed=4` for any land, `only=trip land=hideout` for a round trip.

### Starting a new session

1. Read this file, `docs/decisions.md` and `docs/working-agreements.md`.
2. Check `git log` and open pull requests for work already under way.
3. Take one Linear issue and move it to In Progress. If it is already In Progress, pick another.
4. Work on a branch named after the issue, such as `mcd-243-art-kit`, and open a pull request. Pull `main` first and again before merging.
5. When done, update the issue and the table above.

## Owner direction (2026-12-31)

- The jam is a rare large audience. Priority: people who find the game again and return for updates.
- Steam: the owner will pay the $100 fee around mid-January, once the game is roughly 80% done. Until then scryer.gg is where people sign up.
- Build as fast as possible. The owner does not want a month schedule. Aim for an MVP and do not overbuild.
- Marketing should be automated, shorts above all. The owner does not want to edit video.
- Research what this audience likes: Asmongold (videos, long streams, subreddit), TheBurntPeanut, general jam content. Keep token use low. A browser the owner logs into is fine.
- The twelve deck concepts are kept as influences, not dropped.
- Details: `docs/marketing.md`, `docs/steam-path.md`
- Target player: 40s, long-time WoW or subscription player, dislikes monthly cost. Not a joke game.
- Strongest pull: exploration of a persistent world through repeated trips, with WoW-like movement. See `docs/audience.md`.
- **Eligibility:** the owner decided on December 31 not to ask the organizers. In his words, the earlier Scryer work "was just a test from a earlier idea". Everything here starts from an empty repo. Never open or copy the earlier Scryer code, art or design document.
- Illustrated pitch deck (broad ideas only): https://claude.ai/artifact/XNnyHoWCfAjrCpyRc8yPnJ. The owner prefers to work through design in slide decks.
- **Decision page for the owner:** https://claude.ai/artifact/JLJR7YzafYx3XMGwh4KMtw. Keep it current and short.
- **Concepts need approval.** `docs/decisions.md` lists what the owner approved, what the owner said but has not confirmed, and what Claude proposed. The earlier "working assumptions" (camera, finder's name) are only proposals. Faction territory was rejected (R-01).
