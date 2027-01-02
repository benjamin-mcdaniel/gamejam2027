# AI tools and reused material

Updated with every commit that adds either. The jam entry form and Steam both ask for this.

## AI tools

| Date (UTC) | Tool | Used for |
| --- | --- | --- |
| 2027-01-01 | Claude (Anthropic) | The Godot engine test in `godot/`: code, land, plants, water, raiders, spell, clothes |
| 2027-01-01 | Claude (Anthropic) | All code so far, menu background, test meadow, wizard and painted look (all drawn by code), page wording, design note |

## Third-party material in the build

| Item | License | Where |
| --- | --- | --- |
| Staff, sword and shield from Adventurers 1.0, Kay Lousberg (KayKit) | CC0 1.0 | `godot/gear`: items in hand in the engine test |
| Bodies and motions of all nine enemies, baked from the Universal Animation Library (Quaternius) with heads, clothes and weapons made by code | CC0 1.0 | `godot/raider`, made by `tools/bake_raider.py` |
| Trees, rocks, bushes, ferns and mushrooms: Stylized Nature MegaKit, Quaternius | CC0 1.0 | `godot/nature`, made by `godot/pack_nature.gd` |
| Ground grain: Ground037, Ground067 and Rock030, ambientCG | CC0 1.0 | `godot/nature` |
| Face of the mage: MakeHuman base mesh and targets | CC0 1.0 | `godot/mage/head.res`, made by `tools/make_head.py` |
| Godot Engine 4.8 | MIT | The engine test |
| Universal Animation Library (Standard), Quaternius | CC0 1.0 | `godot/model`: body and motions in the engine test |
| three.js | MIT | 3D scenes |
| Grenze, Omnibus-Type | SIL Open Font License 1.1 | Titles, also in `godot/font` |
| Alegreya Sans, Juan Pablo del Peral | SIL Open Font License 1.1 | Text, also in `godot/font` |
| Ground, rock and bark textures, ambientCG | CC0 1.0 | `public/textures`, fetched from ambientcg.com on January 1. Not used yet |
| Universal Animation Library (Standard), Quaternius | CC0 1.0 | `public/models/body.glb`: walk, run, jump, spell and other motions. Not used yet |

Apart from the items above, no art kits are in the build. All sounds and music are made from numbers by `tools/make_sounds.py`, written by Claude. No samples and no AI music service.

`docs/maps/five-maps.png` and `tools/map_shapes.py` (January 2) were made by Claude. About 40 published Path of Exile 2 layouts were looked at for kinds of shape only. Nothing was copied from them.
