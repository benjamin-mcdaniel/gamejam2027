# Working agreements

General rules for how we build. None of this describes the game.

## Scope

- One main way for players to affect each other, plus one supporting way.
- Each feature fits in one short doc and one folder. If explaining it needs more, cut it.
- Prefer content made by rules and seeds over content placed by hand.
- Feel comes before graphics.
- Feature freeze is January 21. After that: fixes, trailer and submission.

## How a feature gets in

1. **Approved.** It has a `D-` entry in `docs/decisions.md`. No entry, no work.
2. **Explained.** A few slides or one short page: what the player does, and how we will know it works.
3. **Tested first.** Failing tests for the rules, before any screen exists.
4. **Built in its own folder.** Rules, server part and screens live together. It joins the game through one list of features, so it can be switched off or removed without touching anything else.
5. **Off by default.** Unfinished features ship with `on: false` in `src/features`, so `main` always works. Add `?preview=feature-id` to the game address to play one.
6. **Shown.** The pull request carries a playable link.
7. **Switched on** after the owner has played it for two minutes and said yes.

One feature at a time per session. Before starting, check in `CONTEXT.md` and Linear that nobody else has it.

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
| `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID` | Hosting the game and scryer.gg. Token: "Edit Cloudflare Workers", limited to this account and the scryer.gg domain, plus D1 edit |
| `YOUTUBE_API_KEY` | Research: video lists, views and comments |
| `ITCH_API_KEY` | Uploading the jam ZIP |
| `STEAM_BUILD_USERNAME`, `STEAM_BUILD_CONFIG` | Uploading Steam builds |

## Evidence

- Commit often from the first minute of the jam. Never rewrite `main`.
- Keep a dated screenshot or clip each week.
- Log AI tools and reused material as they are used.
