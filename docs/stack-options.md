# Stack options

General comparison only. Nothing is decided.

| | A. Browser first | B. Godot 4.7 | C. Spawn |
| --- | --- | --- | --- |
| What it is | TypeScript game in the browser, rooms on Cloudflare Durable Objects | Free, open-source engine | Hosted platform that builds games with AI |
| Friends join by | Link | Steam lobby, or a server we run | Link |
| Testing in a pipeline | Strongest: rules are plain code | Good, with more setup | Limited to the platform |
| Jam entry | Browser export in a ZIP | Windows or browser ZIP | Hosted page |
| Steam | Desktop wrapper | Direct, using the community Steam plugin | No one-click export |
| Upkeep | Rooms sleep when empty | None if players host each other | Depends on the platform |
| Main risk | 3D performance on weak machines, wrapper quirks | Browser and Steam need different networking | Hard to leave |

**Leaning: A.** One set of rules can run in the browser for solo play, in a Cloudflare room for friends, and in the pipeline for bots.

Settle these before relying on A:

1. Load test one room at the target player count and work out the monthly cost.
2. Test frame rate on an old laptop with integrated graphics.
3. Confirm the desktop wrapper works with the Steam overlay.

Clerk and Neon are not needed for the jam entry: a guest name is enough. Add Clerk when players need progress that follows them between devices.
