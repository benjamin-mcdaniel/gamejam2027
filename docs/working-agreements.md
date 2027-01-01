# Working agreements

General rules for how we build. None of this describes the game.

## Scope

- One main way for players to affect each other, plus one supporting way.
- Each feature fits in one short doc and one folder. If explaining it needs more, cut it.
- Prefer content made by rules and seeds over content placed by hand.
- Feel comes before graphics.
- Feature freeze is January 21. After that: fixes, trailer and submission.

## How a feature gets in

1. **The owner says what he wants**, or says yes to one short line. It gets a `D-` entry in `docs/decisions.md`.
2. **Claude builds it**, rules and tests first, in its own folder, joined through `src/features`.
3. **Automatic checks run.** If one fails, nothing ships.
4. **The owner plays it for two minutes** from a link. Larger unfinished features stay switched off (`on: false`, played with `?preview=feature-id`).
5. **Yes keeps it. No means change it or drop it.**

One feature at a time per session. Check `CONTEXT.md` and Linear first.

**No buried decisions.** Any choice made on the owner's behalf gets a `C-` entry, a line on the decision page, and a line in the reply. Keep replies short.

## Testing without much play time

| Check | Runs on | Proves |
| --- | --- | --- |
| Rules tests | Every pull request | The rules do what we said |
| Seed sweep | Every pull request (small), before release (large) | Generated places can be finished |
| Bot runs | Every pull request (few), before release (many) | A full session ends and nothing gets stuck |
| Two-player check | Every pull request | Two clients can join, act and reconnect |
| ZIP check | Every build | The jam's size and file limits are met |

People play for one question only: is it fun?

## Pipelines

As few as possible. Only `_auto:deploy` exists today.

| Workflow | Job |
| --- | --- |
| `_auto:bootstrap` | Not needed yet. The one database was created by hand on January 1, and deploy handles the rest |
| `_auto:deploy` | Tests, builds and ships each merge to `main` |
| `_manual:release` | Dropdown: itch.io or Steam beta |
| `_manual:data` | Dropdown: test data actions |
| `_manual:marketing` | Dropdown: research list or render shorts |

## Secrets

Stored in GitHub Actions secrets, never in the repo. Names are reserved here and added only when a workflow needs them.

| Name | Used for |
| --- | --- |
| `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID` | Already set in the `scryergg` repo, which does all hosting. Not needed here |
| `YOUTUBE_API_KEY` | Research: video lists, views and comments |
| `ITCH_API_KEY` | Uploading the jam ZIP |
| `STEAM_BUILD_USERNAME`, `STEAM_BUILD_CONFIG` | Uploading Steam builds |

## Evidence

- Commit often from the first minute of the jam. Never rewrite `main`.
- Keep a dated screenshot or clip each week.
- Log AI tools and reused material as they are used.

## Pictures on scryer.gg

The owner wants new game pictures on the site whenever there are any (Jan 1). Take them from the Godot test with `-- shots=FOLDER clean`, save a 1600 px and an 800 px WebP in `scryergg/site/public/shots`, and push. The site has pictures, the pitch and the sign-up only, never the game (D-33).
