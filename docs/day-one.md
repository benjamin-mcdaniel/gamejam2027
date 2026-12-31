# Once the jam opens

Starts January 1, 2027 at 12:00 AM Central. Nothing below may begin earlier.

## Needed first

- [ ] Concept picked
- [ ] View picked (top-down, tilted or simple 3D)
- [ ] Stack picked

## Order of work

1. Commit the first dated design note.
2. Set up `_auto:bootstrap` and `_auto:deploy` with the first failing test.
3. Hello world: the game opens, has a menu, starts a solo session, and lets two people into one room.
4. Build the jam ZIP and check it against the size and file limits.
5. Upload a private test build to Steam, once the Steam account is approved.

## Hello world is done when

- A merge to `main` produces a playable build with nobody touching it.
- Two browsers in different places see each other move.
- The menu covers solo, join a friend, settings and quit.
- The pipeline fails when a test fails.
