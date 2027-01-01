# Once the jam opens

Starts January 1, 2027 at 12:00 AM Central. Nothing below may begin earlier.

## Needed first

- [x] Concept direction approved (`docs/decisions.md`)
- [x] Stack picked (T-01)
- [ ] View picked (P-01). Does not block the menu

Status, January 1: steps 1, 3 and 5 are done. Steps 2 and 4 wait for the Cloudflare secrets to ship.

## Order of work

1. Commit the first dated design note.
2. Set up `_auto:bootstrap` and `_auto:deploy` with the first failing test.
3. Hello world: the game opens, has a menu, starts a solo session, and lets two people into one room.
4. Put the scryer.gg sign-up page live (MCD-242).
5. Build the jam ZIP and check it against the size and file limits.
6. Upload a private test build to Steam, once the fee is paid (mid-January) and the account is approved.

## Hello world is done when

- A merge to `main` produces a playable build with nobody touching it.
- Two browsers in different places see each other move.
- The menu covers solo, join a friend, settings and credits. Quit arrives with the desktop version; a browser page has nothing to quit.
- The pipeline fails when a test fails.
