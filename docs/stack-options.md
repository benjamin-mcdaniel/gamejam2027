# Engine and format

> **Reopened January 1, 2027.** The owner has not picked an engine. Tested that day:
>
> | | three.js | Godot 4.8 |
> | --- | --- | --- |
> | Renders in Claude's workspace | Yes, in seconds | Yes, in its simpler graphics mode, slower |
> | Browser build | 7 MB | 21 MB, works from the official exporter |
> | Windows build | Needs a wrapper | 47 MB, exported from Linux |
> | Work to switch | None | Rebuild the menu, movement and rooms |
>
> Unity and Unreal were not tested: neither editor is set up here. Unreal Engine 5 has no browser export.
> Later that day the owner said the game will not be on the web (D-32). That removes the main reason for three.js. Claude now proposes Godot: free, no royalties, direct Windows export, and a Steam add-on exists. Still to test: speed on Intel built-in graphics.

**Picked December 31, 2026 (T-01).** The owner asked Claude to choose.

| Part | Choice |
| --- | --- |
| Graphics | three.js 0.188 (MIT) |
| Language and build | TypeScript, Vite |
| Movement and collision | Rapier (Apache-2.0) |
| Pathfinding | recast-navigation (MIT) |
| Screens and menus | HTML and CSS over the game view |
| Online rooms | Cloudflare Workers and Durable Objects |
| Tests | Vitest for rules, Playwright for screens |
| Jam format | One browser ZIP on itch.io |
| Steam format | The same build in a desktop wrapper (Electron) |

## Why

- One set of rules runs in the browser for solo play, on the server for groups, and in the pipeline for bots.
- Friends join from a link, with nothing to install.
- It supports every camera we are considering, so P-01 can stay open.
- A throwaway trial on December 31 ran Rapier and recast-navigation without graphics, and physics gave the same result twice. The trial was deleted and nothing from it is in this repo.

Babylon.js was the runner-up: it includes more out of the box, but its package is about four times larger. Godot was third: strong on Steam, but the browser and Steam versions would need different networking.

## Cost of online rooms

Solo play runs in the player's browser and costs nothing. A live group room is billed while it is active.

- The $5 Cloudflare plan includes 400,000 GB-seconds a month, about 890 room-hours. Other projects on the account share it.
- After that, about $0.56 per 100 room-hours.
- Rooms close when empty, and a spending limit goes on before launch.

## Risks to test early

1. **Steam wrapper.** `steamworks.js`, the common link between Electron and Steam, was last published in August 2024. Prove it works, or find another, before promising Steam features.
2. **Weak laptops.** Measure frame rate on integrated graphics in week one.
3. **Safari and older browsers.** Check once, then state what we support.
