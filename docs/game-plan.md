# Game plan: one full cycle

Written January 2, 2027 from the owner's voice notes of that night. What he asked for is D-84 to D-99 in `decisions.md`. How it works below is Claude's proposal (P-18 to P-27). Numbers are first guesses to tune by playing.

## The cycle

1. **Hideout.** The scrying table offers three scrolls. Each shows its land, its danger and a hint. Pick one.
2. **Portal.** You arrive. A tip at the top right says what to do.
3. **Run.** Find camps, gather, beat the boss or explore everything.
4. **Done.** "Portal secured. Hold H to go home", top right. You may stay and loot.
5. **Deposit.** One chest. The numbers fly in and the gold pile grows.
6. **Spend.** Upgrade the hideout, your gear or a spell. Then the table again.

H also works before the map is done, but the portal is then not secured.

## Keys

Fighting stays on the left hand, rare things on the right.

| Key | Does | Key | Does |
| --- | --- | --- | --- |
| 1 to 8 | Spell bar | H, hold | Go home |
| P | Spellbook | J | Compendium |
| M | Map | N | Skill tree |
| B | Bag | Enter | Close a tip |
| C | Sneak | Esc | Settings |

The test keys 1 to 8 and T move to a test panel (F1).

## Screen and windows

- Spell bar at the bottom center: 8 slots of 44 pixels, key in the corner, sweep while it recovers. Health and mana sit right above it.
- Spellbook: a page of spells. Drag one to the bar, drag it off to remove it.
- Bag slots 66 to 44 pixels, gaps 5 to 3, window padding 22 to 10. The slot grid covers less than half the area it does now.
- Small text moves from Alegreya to a plain sans font and sits on whole pixels. Grenze stays for titles.
- Tips: one at a time, top right under the minimap, each shown once. Can be turned off.

## Maps

40 published Path of Exile 2 layouts were looked at on January 2 (pathofexile2build.com/atlas-map). Only the kinds of shape are used. No layout, name or art is copied.

| Shape | Seen in | What it does to a run |
| --- | --- | --- |
| Places on a string | Alpine Ridge, Azmerian Ranges, Bloodwood, Headland, Lofty Summit | Always forward, hard to get lost |
| Ring | Hidden Grotto, Burial Bog, Ornate Chambers, Caldera | Two ways round, no walking back |
| Ring and spokes | Augury, Epitaph, Mesa | You see the goal early |
| Horseshoe | Creek, Frozen Falls, Cliffside | The goal is close, the way is long |
| Open field with holes | Arid Plains, Blooming Field, Deforestation, Digsite | Free choice, big packs |
| Lattice or streets | Lost Towers, Mineshaft, Bazaar, Necropolis | Corners, ambush, secrets |

Shared by most: the boss has its own pocket behind a narrow neck, and dead ends are short.

**How ours are made.** Places and paths come from the seed. Every point knows its distance to the nearest path: negative is inside, zero is the border. That one number shapes the ground, the border, the minimap and the fog. It takes the place of `Land.edge_at`. Prototype: `tools/map_shapes.py`, picture `maps/five-maps.png`. A seed that cannot be finished is skipped.

| Land | Shape | Border | On the horizon | What turns you back |
| --- | --- | --- | --- | --- |
| Stagwood Vale | Glades on a trail | Mountains | Peaks | Cliffs |
| The Drowned Yard, a haunted shipyard | Horseshoe with piers | Open sea | Lit windows of a drowned city, a lighthouse | The current |
| Cinder Crown, a volcano | Ring and spokes, high up | Lava, then a long drop | Smoking peaks | Heat, then your float carries you back |
| Lantern Row, a dead city | Streets and squares | Walls | More roofs and towers | Walls |
| The Pale Waste | Open field with holes | Sand | Buried giants, a far skyline | A sandstorm |

The valley the owner likes stays as it is (D-53). These are five more.

**Out of bounds, in this order:** the ground changes look, the minimap shows red stripes, a tip says so once, then nature turns you back. The horizon is three rings of flat cut-outs, darker to paler, then haze. Nobody can reach it, so it costs almost nothing to draw.

## Resources: 36 in six families

They are numbers in a purse, never in the bag.

| Family | From common to rare |
| --- | --- |
| Wood | Balsa, Oak, Yew, Ironbark, Ghostwood, Blackheart |
| Metal | Copper, Tin, Iron, Steel, Silver, Starmetal |
| Stone | Fieldstone, Slate, Granite, Marble, Basalt, Obsidian |
| Cloth and hide | Linen, Wool, Hide, Leather, Silk, Shadowcloth |
| Magic | Dust, Ember Salt, Rime Salt, Storm Glass, Grave Ash, Heartstone |
| Gems | Quartz, Garnet, Topaz, Sapphire, Moonstone, Black Opal |

- **Gather:** wood, stone, ore and herbs from the land. Each land is rich in some and poor in others.
- **Break up a camp:** camps with a forge give Steel. Otherwise 3 Iron make 1 Steel at your own forge.
- **Break up gear:** any item becomes Dust, and a gem if it was Rare or better.
- **Bosses:** the only source of Heartstone.

Jam version: 10 of them. Balsa, Oak, Iron, Steel, Fieldstone, Linen, Leather, Dust, Quartz, Heartstone.

## Items: about 370 from 23 shapes

| Group | Shapes | Tiers | Finishes | Items |
| --- | --- | --- | --- | --- |
| Hands: staff, wand, sword, dagger, shield, orb, tome | 7 | 5 | plain and 5 elements | 210 |
| Armor: head, shoulders, body, legs in robe, leather or plate | 12 | 5 | plain and ornate | 120 |
| Cloak, belt, ring, charm | 4 | 5 | plain and ornate | 40 |

Three things describe an item:

- **Tier** is what it is made of. A staff goes Balsa, Oak, Yew, Ironbark, Blackheart. It changes the look and the base strength.
- **Level** is +0 to +10, bought with resources. At +5 it starts to glow, at +10 the glow moves.
- **Rarity** is how many bonuses it has (C-32).

At +10, a Heartstone lifts an item to the next tier and it keeps its bonuses. A favorite staff can go all the way.

## Armor: three weights

Each piece counts by itself, so you can mix. Full sets:

| | Robe | Leather | Plate |
| --- | --- | --- | --- |
| Mana | 100% | 85% | 60% |
| Stops of each blow | 5% | 20% | 45% |
| Sneaking | Quiet | Quiet | Heard from 30% further |
| Special | Mana comes back faster | Runs 5% faster | Brambles and bushes do not slow you, blows do not knock you out of levitation |

Looks: Quaternius, Modular Character Outfits - Fantasy. 12 outfits in 62 parts, three colors each, CC0, made for the same skeleton as our motions. A free part and a $20 full version. Both need a download by the owner (T-03).

## Elements and the compendium

- Five elements: Fire, Frost, Storm, Stone, Spirit. Pick one when you make an avatar. A weapon can carry another, so nobody gets stuck.
- Weak to it: 150% damage. Resists it: 50%.
- **Compendium (J).** See a monster: its picture and name. Beat 1: where it lives. Beat 10: what it is weak to. Beat 50: what it resists and what it drops. A boss gives its full page at once.
- It also lists resources: where you found each one.

## The short leash

Crowds die easily. These do not let you coast:

1. **Noise.** Big spells wake every camp within 80 yards. Missiles wake the one you hit. Sneaking cuts the distance raiders notice you from 27 yards to 12.
2. **Specialists, about 1 in 15.** A shieldbearer stops missiles from the front. A hexer breaks your channeling unless you stop him. A hunter follows you when you float.
3. **The boss.** Big, readable moves. The big spell hurts him but never ends him.

## Hideout

- Stone hut, hall, tower. Each stage adds a room and a place for the piles.
- Jam version: scrying table, deposit chest, workbench, hearth and chair.
- Light the fire and sit for a moment: "Rested", a little more mana on the next run.

## Order of work

No new features after January 21 (C-09).

| # | Slice | You can then |
| --- | --- | --- |
| 1 (built Jan 2) | The cycle with plain parts: hut, table, leave, deposit | Play the whole game once round |
| 2 | Spell bar, spellbook, smaller windows, settings | Play it comfortably |
| 3 | Purse, 10 resources, upgrades | Have a reason to go again |
| 4 | Map shapes, borders, minimap, Drowned Yard, Cinder Crown | Go somewhere new |
| 5 | Noise, specialists, two bosses | Lose |
| 6 | Armor and outfits | Look like you want to |
| 7 | Elements and compendium | Plan a run |

After the jam: the other three lands, all 36 resources, the full item list, the forge, more hideout rooms.

## Flags

- **36 resources and 370 items pull against D-37** ("few kinds of items, little clutter") and S-26 ("simple and thin"). The purse hides what you have not found yet, and the item list is made by rule. Still worth watching.
- **The jam version is a lot for 19 days.** If time runs out, cut from the bottom of the table.
- **Monsters need models.** Only the raider exists. Specialists can be raiders with other gear; bosses cannot.
