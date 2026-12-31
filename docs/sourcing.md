# Who makes what

General tooling plan, researched December 31, 2026. Prices come from vendor pages or recent comparisons and need a last check at purchase. Nothing here is game design.

## Principle

Claude runs the project and writes most of the code. Anything players see, hear or feel under their fingers is bought, borrowed from proven libraries, or checked against an outside source before it ships.

## Split

| Work | Who does it | Why | Cost |
| --- | --- | --- | --- |
| Rules, world generation, economy, servers, website, pipelines, tests | Claude | Plain code that tests can prove | Existing plan |
| Movement and collision | Proven physics library (Rapier), tuned by Claude | Feel comes from tuning, and the hard maths is already solved | Free |
| Enemy pathfinding and crowds | `recast-navigation` (browser and Node, TypeScript) | Same family of tool that established engines use, and it runs in our bot tests | Free |
| Enemy decisions | Claude, reviewed by a second model and by bot runs | Needs our rules, so no library fits | A few dollars |
| Character bodies and animations | Quaternius (CC0, made by a person) | One shared skeleton, 250+ moves across two libraries | Free, or about $10-15 per pack for the full set |
| Extra props and creatures | Meshy or Tripo, one month | Gaps the free packs leave | $20 |
| Sound effects and music | ElevenLabs Starter | Cheap, with commercial rights for small games | $6 a month |
| Hero mage, key art, Steam capsule | A freelance artist, if the budget allows | First thing anyone sees | About $300-600 (estimate) |
| Second opinion on code and visuals | GPT-6.3 Astra through its API | A different model catches different mistakes | $20-30 (estimate) |

## Budget levels (Steam's $100 fee is separate)

| | A. Lean | B. Recommended | C. Polished |
| --- | --- | --- | --- |
| Includes | Free packs, sound | A, plus 3D generator, full animation packs, second model | B, plus a freelance artist |
| One-month total | About $6 | About $70-90 | About $400-700 |

## Look that runs on small machines

Stylized 3D seen from a high camera, not blocky low-poly:

- Smooth shapes with simple painted colors and small textures.
- Lighting baked into the scene, with a few live lights for spells.
- Many copies of the same tree or rock drawn in one go.
- Detail drops with distance. The free base characters average 13,000 triangles, more than this camera needs, so make lighter versions.
- One color palette and one material across every source, so bought, free and generated items match.

## Quality gate

Nothing visible ships on Claude's word alone.

| Work | Compared against | Passes when |
| --- | --- | --- |
| Movement | Timings measured from games the owner likes (start, stop, turn, attack delay) | Within an agreed range, then the owner plays for two minutes |
| Enemy behavior | Bot runs and the second model's review | Nothing gets stuck, and fights last the intended time |
| Models and scenes | Reference board, same camera and lighting | The second model and the owner both prefer it, or call it equal |
| Sound | Heard in the game, never alone | The owner does not notice it as wrong |

Two failed tries means we stop and buy it or cut it.

## Where references come from

| Need | Source |
| --- | --- |
| Interface and game feel | Game UI Database (free, 55,000+ screenshots plus video) |
| How systems were designed | GDC Vault free talks, developer interviews |
| Procedural generation | Red Blob Games, Boris the Brave |
| What players love or hate | Path of Exile forums, Steam reviews, YouTube comments, Reddit (by browser) |
| Look and mood | A board of 20-30 images the owner picks |

Rules for references:

- Write down what works ("one warm light, cold surroundings"), then make our own from the words.
- Never feed another artist's image into a generator, and never put an artist's or a game's name in a prompt.
- Log every pack, tool and license in `docs/disclosures.md`.

## License notes

- Steam asks us to disclose AI-made art, sound and marketing on the store page. AI coding help is not its focus. This audience may care, which is another reason to use human-made characters.
- ElevenLabs music: paid plans cover an "Indie Game" (the game earned under $500,000 and the developer under $1 million a year). Past that, a different plan is needed within 60 days.
- Meshy and Tripo: use a paid plan for anything that ships. Tripo's free tier is non-commercial.

## Website for players

| Stage | What players get |
| --- | --- |
| Jam | Guest name and a public leaderboard page |
| After the jam | Sign in with Steam or email, see your maps, home, team and history |
| Later | Season boards, profile pages to share, alerts when a map sells |

Scores are always worked out on the server, never sent in by the game. Steam's own stats and leaderboards can be read and written from our server. Clerk handles accounts and Neon holds users, as usual. Game data stays on Cloudflare.
