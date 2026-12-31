# Instructions for Claude

Read `CONTEXT.md` first, then `docs/decisions.md`, then the doc in `docs/` that covers the task.

**Approval rule (owner, 2026-12-31):** no feature or core concept is designed in detail or built unless it is `Approved` in `docs/decisions.md`. Put your own ideas there as `Proposed`, say plainly that they are yours, and ask. Never treat something as decided because it resembles what the owner said. Name the entry ID in design notes, issues and pull requests.

1. **Start rule.** Before 2027-01-01 00:00 Central (06:00 UTC), do not add a design document, prototype, menu, level, asset or implementation prompt for the game. Check the clock with `date -u` before the first game-specific commit.
2. **Evidence.** Never rewrite history on `main`. Dated commits are our proof of when work began.
3. **AI and asset log.** Any commit that adds AI-made or third-party material also updates `docs/disclosures.md` (create it with the first entry).
4. **Tests first** for game rules, world generation and server code. Rules must run without graphics.
5. **Every random choice uses a seed.** A failing test prints its seed.
6. **Bounded content only.** No endless terrain. Every generated place has an edge and a test that proves it can be finished.
7. **Original work.** Familiar mechanics are fine. No names, art, music, maps or text from other games, and no real people.
8. **Everything ships by GitHub Actions.** Do not ask for local runs. Naming rules are in `docs/working-agreements.md`.
9. When work finishes, update the Linear project and `CONTEXT.md`.
