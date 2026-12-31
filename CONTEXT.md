# Context

- Project: gamejam2027 (Linear: `gamejam2027`, P-MCD-15)
- Active: yes
- Phase: pre-jam. No game-specific work before 2027-01-01 00:00 Central.
- Repos in this project: this one only
- Jam deadline: 2027-01-28 23:59 Central
- Direction (owner, 2026-12-31): a map-based game under the scryer.gg name, in the Path of Exile genre with a different approach to power. Stack: three.js in the browser (T-01). View: still open (P-01)
- Dev environment: see `.claude/project.json`

## Right now

| Work | Issue | State |
| --- | --- | --- |
| Menu, first playable build, pipelines | MCD-235 | Starts Dec 31, 10:05 PM Pacific, in the owner's main chat. **Other sessions: leave the scaffold and pipelines alone until this is merged** |
| scryer.gg page with email sign-up | MCD-242 | Starts at the same time. Needs the two Cloudflare secrets |
| Pick an art kit | MCD-243 | Waiting on the owner. See `docs/art-options.md` |
| Camera | MCD-234 | Open (P-01). Does not block the menu |

### Starting a new session

1. Read this file, `docs/decisions.md` and `docs/working-agreements.md`.
2. Run `date -u`. Before 06:00 UTC on January 1, only general notes may be added.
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
- **Concepts need approval.** `docs/decisions.md` lists what the owner approved, what the owner said but has not confirmed, and what Claude proposed. The earlier "working assumptions" (camera, finder's name) are only proposals. Faction territory was rejected (R-01).
