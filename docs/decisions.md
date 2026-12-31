# Decision register

Nothing goes into the game unless the owner has specifically approved it here.

## Rules

1. **Three states.** `Approved`: the owner said yes to this exact wording. `Stated`: the owner said it, but has not confirmed it as a principle. `Proposed`: Claude's idea or reading.
2. **Only `Approved` may be designed in detail or built.** `Stated` and `Proposed` are for discussion.
3. **Every entry has backing:** the owner's own words with a date, or a named outside source. Similar to something the owner once said is not backing.
4. **Silence is not approval.** Neither is "sounds good" to a bundle, unless the owner was given the list and answered it.
5. **Wording matters.** If the wording changes in meaning, it goes back to `Proposed`.
6. **Traceable.** Design notes, issues and pull requests name the entry they serve, such as `D-01`. A pull request with no approved entry is not merged. Bug fixes, tests and tooling are exempt.
7. Only the owner moves an entry to `Approved`. Record the date and the words used. Rejected ideas stay listed so they do not come back.

## Approved

| ID | Concept | Backing |
| --- | --- | --- |
| D-01 | We are making Scryer, a map-based game in the vein of Path of Exile, with a different power scale | Owner, Dec 31: "we are making scryer.gg we are making map based game like poe but your power scale is a bit different" |
| D-02 | Every feature or core concept needs the owner's specific approval | Owner, Dec 31: "I need to specifically approve that concept so that it's a guiding principle" |

## Stated by the owner, waiting for a yes

| ID | Concept | Owner's words (Dec 31) |
| --- | --- | --- |
| S-01 | Deep, but not complicated | "I don't want to make a very complicated game, but I do want to make a very deep game" |
| S-02 | Not a joke game | "I don't really want to build a lazy memeware" |
| S-03 | The player is in their 40s, plays World of Warcraft or subscription games, and minds monthly cost | "someone who's in their 40s"; "more worried about monthly cost" |
| S-04 | Solo and multiplayer both matter | "i think single and multi player is important" |
| S-05 | A map can be run, given to your team, or sold | "you can either run it ... one of your sub characters can run it, or you can sell it" |
| S-06 | Maps are the heart of the economy | "maps are mainly it" |
| S-07 | A low-level scryer sees only part of a map | "my level is too low. I can only see some of it" |
| S-08 | You are a powerful wizard | "I also think you should be a sorcerer or a wizard" |
| S-09 | A free-form skill tree | "I do want the skill tree to just be kind of free form, like pick your own adventure" |
| S-10 | You can improve a map's odds, never guarantee the result | "I want to make it a better map. But I don't want to make it a guarantee" |
| S-11 | Resources feed your home | "all of those need to be consumed to like manage your main home" |
| S-12 | Status that others can see and want | "people can go see that someone else got it and go, oh, that's really cool" |
| S-13 | Light story, more gameplay | "I think it's light story, more gameplay" |
| S-14 | We own the map seeds | "the seeds for the maps ... are something that I probably would need to own" |
| S-15 | Feel over graphics, and it runs on small machines | "i would pick features and feal over graphics"; "able to run on a small system" |
| S-16 | No endless generated terrain | "dont want to have endless dirt" |
| S-17 | A website with player stats and leaderboards | "I would love to have stats to where people can have like leaderboards" |
| S-18 | Rival mages in the story, with no territory | "I think I like the rival mages thing, but I don't want territory" |
| S-19 | Running an area lowers its value, and it recovers when left alone | "it actually lowered the overall value the next time someone runs it" |
| S-20 | That growth has a ceiling, so holding is not always better than selling | "There should be like a maximum growth there" |
| S-21 | Rarity can be guessed at but not known, and a good find always has some value | "it's not going to be obvious if it is rare or not"; "a guarantee that's valuable in some way" |
| S-22 | A new player can, very rarely, find an elite map | "it's going to be very unlikely that they find one" |
| S-23 | A map has a limited number of copies | "you can only make 5 total copies" (number still open) |
| S-24 | Shared campaigns that everyone takes part in, kept small | "global campaigns ... there's an orc invasion"; "I don't think that I want to make them too big" |
| S-25 | Scrying narrows from an area to one map | "they get to pick one area to keep on scrying on, and eventually that creates a scroll" |
| S-26 | Simple and thin, between WoW Forever and retail WoW | "keep this simple and thin"; "not like building a retail, but also not building a forever" |

## Proposed by Claude, not approved

| ID | Concept | Why it was suggested |
| --- | --- | --- |
| P-01 | 3D with a high, tilted camera you can turn | Compared three views in the pitch deck. Owner, Dec 31: decide later unless it defines the engine. It does not |
| P-02 | Browser-first build, wrapped for Steam | Tool comparison in `stack-options.md` |
| P-04 | A map keeps the name of whoever discovered it | Claude's idea |
| P-05 | A shared town where your portal is visible to others | Claude's reading of S-12 |
| P-06 | Status is hard to earn but never time-limited | Claude's view. The owner said "leaning into the FOMO", which points the other way |
| P-07 | Each map allows a few entries, so you can leave and return | Claude's answer to the owner's open question on unfinished maps |
| P-08 | Copies of a map cannot be copied again | One of several options the owner floated |
| P-09 | Computer-run traders keep the market alive | Claude's idea |
| P-10 | The jam entry is one complete hunt that ends in a "great map" | Claude's answer to the jam's ending rule |
| P-11 | Sold once, with no monthly fee | Claude's reading of S-03 |
| P-12 | Four first lands: fields, plague lands, tropics, desert | The owner named these as examples, not as choices |
| P-13 | Shared campaigns scale to how many people are playing | Helldivers 2 does this, so progress holds up at low player counts (helldivers.wiki.gg) |
| P-14 | Map values are in-game money only, with no cash trading | Claude's caution. The owner's dollar figures described CS:GO skins |

## Rejected

| ID | Concept | Reason |
| --- | --- | --- |
| R-01 (was P-03) | Faction territory with moving borders | Owner, Dec 31: "I don't want territory ... if you have territories and low people are playing it, then it feels really empty" |
