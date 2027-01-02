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
| D-03 | Running an area lowers its value, and it recovers when left alone | Owner, Dec 31: "all approved", answering the list with this wording. From S-19 |
| D-04 | That recovery has a ceiling, so holding a map forever is not always the best move | Owner, Dec 31: "all approved", answering the list with this wording. From S-20 |
| D-05 | You can guess at a map's rarity but never be sure, and a good find is always worth something | Owner, Dec 31: "all approved", answering the list with this wording. From S-21 |
| D-06 | Rival mages are in the story, with no territory | Owner, Dec 31: "all approved", answering the list with this wording. From S-18 |
| D-07 | Small shared campaigns, such as an orc invasion | Owner, Dec 31: "all approved", answering the list with this wording. From S-24 |
| D-08 | A map can be run, given to your team, or sold | Owner, Dec 31: "all approved", answering the list with this wording. From S-05 |
| D-09 | Low-level scryers see only part of a map | Owner, Dec 31: "all approved", answering the list with this wording. From S-07 |
| D-10 | You are a powerful wizard with a free-form skill tree | Owner, Dec 31: "all approved", answering the list with this wording. From S-08, S-09 |
| D-11 | You see the game from behind your character, as in Valheim | Owner, Jan 1: "behind you. like valhiem". Settles P-01 |
| D-12 | The world looks painted | Owner, Jan 1: "painted" |
| D-15 | No momentum: stop pressing and you stop at once, even in the air. Mouse turning is one to one, with mouse speed and camera lock in the settings | Owner, Jan 1: "wow doesnt have momentum"; "you stop horizontaly on a dime"; "mouse look and turn sh ould be 1 to 1" |
| D-16 | The site and hosting live in `scryergg`. The game lives in `gamejam2027` | Owner, Jan 1: "scryergg will be the site and any hosting we need"; "the game goes in the gamejam2027 repo" |
| D-13 | Movement works like World of Warcraft: same distances, jump and strafe | Owner, Jan 1: "wow style movements for jump strafe. same in game movement distance as wow". Run 7 and backward 4.5 yards a second (warcraft.wiki.gg, vanilla-wow.fandom.com). Jump height and turn speed still need the owner's feel check |
| D-14 | The mount is levitation: it lifts you slightly off the ground and makes you 100% faster. Enough damage pulls you out of it | Owner, Jan 1: "mount is levitation that rases you up a bit off grounad and lets you go 100% faster but enough damage will pull you out of levitation" |
| D-17 | The hideout is a castle you control, on a tall cliff on all sides. You can walk a little way outside it, and see villages, farms, mountains and other sights far off | Owner, Jan 1: "hideout is a castle you control ... its on a tall cliff on all sides but you can see vilages and farms and mountains" |
| D-18 | When a friend joins your lobby, a tower like yours rises in the distance. When they go offline it crumbles and its mountain falls | Owner, Jan 1: "when a friend joins your lobby you see another tower pop up ... when they go offline they crumble and the mountain falls" |
| D-19 | The scrying table is the centerpiece of the hideout. Looking for places looks like the menu's map screen | Owner, Jan 1: "you get a portal scrying table that is the main event thing in your hideout" |
| D-20 | You spend magic to steer the search, for example toward plains or orcs. That needs a cooldown or things you found. The free portal is 99% low level and 1% random. Getting stronger lets you make stronger portals | Owner, Jan 1: "there needs to be a menu for like more magic to find plains, more magic to find orcs ... free map thats 99% low level and 1% random" |
| D-21 | To keep a place, make it a scroll. A wall of scrolls opens with E and sorts by level, type and more | Owner, Jan 1: "if you want to keep it , make it a scroll. you have a big wall of scrolls you interact with by just pressing e" |
| D-22 | Adventures give gold or magic weapons. Your bag is small while you are out, and empties or sells itself into the hideout | Owner, Jan 1: "you have limited inventory space on adventure. you auto sell / empty inventory into your hideout" |
| D-23 | Your wealth piles up at set spots in the hideout, so visitors see it | Owner, Jan 1: "your shit auto shows up as mountains of stuff as you grow it" |
| D-24 | You send avatars through the portal. Each starts from a base class and can be built into anything | Owner, Jan 1: "when you go into a protal you only send your avatars ... pick a few base classes and then can build them into antyhing you want like poe" |
| D-25 | 60 levels, 2 skill points each. The skill tree is a real tree on a mountain: start at the trunk, then branch into melee, ranged, summoner and utility | Owner, Jan 1: "skill trees are 60 levels. each level you get 2 points. a skill tree actually looks like a tree on a mountain" |
| D-26 | Weaknesses matter: an ice avatar will struggle on a mountain of fire demons | Owner, Jan 1: "if your an ice avatar and you go to a mountain with fire deamons most likeyly its very hard for you" |
| D-27 | The world has hills and heights and feels expansive, like RuneScape. Small download, runs on Intel built-in graphics, still interesting to look at: Valheim and a bit more | Owner, Jan 1: "it cant be a flat plain. id prefer a expansive world like runescape and low game size playable by most machiens with intel built in gpu ... valheim +" |
| D-28 | The world sits on a grid, with ground from a texture pack and grass that is thick in some places and thin in others | Owner, Jan 1: "the world needs a grid system ... textures need to be applied from a texture pack ... grass needs to be more dense in areas and less in others" |
| D-29 | Real walk and run animation. Sharper, more detailed close up, painted blur far away | Owner, Jan 1: "the movements need to be more animated for walk and run ... a little less blur close up. far away blur is perfect" |
| D-30 | Choose from attack and defense spells. Enemies wander the world | Owner, Jan 1: "pick from spells attack and defend spells. need some random enemies walking around" |
| D-31 | After you create a character it loads by itself until you load another | Owner, Jan 1: "needs a chracter menu that auto loads after you create one until you laod a new one" |
| D-32 | The game is a download for the jam and then Steam. It is not hosted on the web. Builds stay small and run on ordinary machines | Owner by voice, Jan 1: "I don't want the game to be web hostable. I just need to be able to export it for the game jam" |
| D-33 | scryer.gg is a portal: screenshots, email sign-up, later a Steam link | Owner by voice, Jan 1: "the website that we have is just a portal" |
| D-34 | Low poly and simple overall. The character, weapons and interactions must look great. The world only needs to look passable, with a style | Owner by voice, Jan 1: "the character should look great, the weapons and interaction should look great, the you know world should look passable, like an artistic style" |
| D-35 | Hills and water, and you can swim | Owner by voice, Jan 1: "There should be hills ... Water you probably want to swim in" |
| D-36 | The owner takes part in the big choices. Claude does what it is good at and raises a flag when something is a problem or a question | Owner by voice, Jan 1: "I need to be part of that process" |
| D-37 | Feels close to Valheim: few kinds of items, little clutter, lots to explore. Nobody digs up or destroys the land for now | Owner by voice, Jan 1: "similar to like how Valheim is" and the world is not mineable for now: "We can cross that bridge later" |
| D-38 | Gathering works like World of Warcraft: walk up to ore, herbs or a tree and take it. Every character can gather everything | Owner by voice, Jan 1: ore, herbs, trees and loot in one voice message. He said "locked out based upon the profession system" in a passage that meant the opposite |
| D-39 | Die in a place and you lose its portal. Beat its main boss, or fully explore it, and the portal is secured so you can return | Owner by voice, Jan 1: described in one voice message |
| D-40 | Followers gather raw resources from secured portals while you are away, from a simple menu. Places run dry and slowly recover. The first clear is always yours | Owner by voice, Jan 1: described in one voice message |
| D-41 | The main menu reflects your last save. Its map background stays as it is | Owner by voice, Jan 1: "I like that design. Don't change that" |
| D-42 | **The jam version:** the portal room, the menu for finding places, and short, high-value runs. When you come home you watch your gold and magic items arrive with sparkle and pile up | Owner by voice, Jan 1: "So I think that that's the MVP for the game" |
| D-43 | Every place the game offers can be finished, and still feels somewhat hard | Owner by voice, Jan 1: "Like you can't get one that you can't run. That would be bad" |
| D-44 | You are one of the old mages who knows enormous spells. You can be hurt, but you can clear an army alone, with bigger spells you channel. Enemies come in hundreds or thousands | Owner by voice, Jan 1: "you basically can, solo 100 people"; "Hundreds or thousands, not hundreds of thousands" |
| D-45 | Build with free art now. Show A, B and C so he can judge whether a paid pack is worth it. Character motion and loot matter most. Softens R-02 | Owner by voice, Jan 1: "right now I think you should make everything with like a free option, assuming that there might be a paid option we upgrade to" |
| D-46 | Avatars look like actual people, demons and the like, in the manner of Raid: Shadow Legends: real proportions, detailed, heroic. Enemies are not chibi either. A style reference only: none of its characters are copied | Owner, Jan 1: "should look like an actual person or deamon"; "as for enemeies they also need to look not chibi" |
| D-47 | Levitation: body tilts, legs trail, a glowing circle underneath. You hug the ground uphill, float off crests and cliffs, sink slowly, bounce a little, and can jump | Owner by voice, Jan 1: "look at a priest. Levitation in World of Warcraft"; "you should be able to jump while levitating" |
| D-48 | The mountainside is the edge of the map. You cannot climb it, and falling down one turns into a float | Owner by voice, Jan 1: "the edge of the map isn't the edge; it's just the mountainside that I can't go across" |
| D-49 | Trees differ: height, 3 or 4 colors per type, and shape (a Y, a low branch, two high ones), with roots, in groves that are spread out | Owner by voice, Jan 1: "I don't think you should have the same tree at the same height" |
| D-50 | Bushes and brambles slow you down. Rock lines and thickets make you walk around, so you cannot go straight to the boss or loot. Rocks come in clusters. Add flowers and a few man-made places such as a camp or stable | Owner by voice, Jan 1: "bushes slow you down"; "some sections of the map that you want to walk around" |
| D-51 | E uses things. B or I opens the bag. You can switch between a staff, sword and shield, or a spell held in each hand | Owner by voice, Jan 1: "E should be interact ... switch out my items" |
| D-52 | The pointer shows only in menus. After you strafe or jump sideways you keep facing that way until you turn the view | Owner by voice, Jan 1: "the mouse should be hidden unless it's in the menu system"; "just leave my character the way it's looking" |
| D-53 | Keep the valley's size, big polygons, mountains and overall layout. Refine, do not replace | Owner by voice, Jan 1: "the layout that you did with this initial play game is actually really good. It just needs to be more refined" |
| D-54 | Light, fluffy, blocky clouds far up, the sun and birds. Driftwood at the water, fish under it, small animals on land | Owner by voice, Jan 1: "clouds in the sky, light, fluffy, far up, kind of like Minecraft" |
| D-55 | Sound: footsteps, splashes, swimming, animals, ambience like Valheim, a change when combat starts, theme music | Owner by voice, Jan 1: "Sounds should change when you get in combat. Maybe some theme music" |
| D-56 | Health, mana and spells such as magic missile. Levels 1 to 60; more levels mean more mana and faster recovery. In the demo one map gives about 3 levels and 6 points, spent in the hideout. The full game is much slower | Owner by voice, Jan 1: "for the demo, yes. For the actual game, it's gonna be much slower" |
| D-57 | The full game has a world you generate yourself with many sliders, as in Dwarf Fortress: mountains, time passed, civilizations, doom. Separate from scrying | Owner by voice, Jan 1: "You have like 40 different sliders" |
| D-58 | Scrying finds shared, pre-made maps, perhaps 1,000. Anyone who finds one gets the same map, can copy it a few times and run it for a while, then it is lost again | Owner by voice, Jan 1: "everyone can go to the same map if they find it"; "then they get lost again" |
| D-59 | Wealth has a use: it upgrades you or your hideout, which grows from a small stone hut into a giant castle | Owner by voice, Jan 1: "you start with a small little stone hut and then eventually it becomes a giant ... castle" |
| D-60 | The player gets a real, well-defined face and a matching free model set. No black empty face, no tall hood | Owner, Jan 1: "find a face and general model set for the player thats free and well defined. the void face and too tall helmet are not working" |
| D-61 | A little drift: steering in mid-air, and you carry on slightly when you let go in a jump. Levitation drifts more. On foot you still stop almost at once. Replaces the "stop on a dime" part of D-15 | Owner by voice, Jan 1: "Stopping right on a dime doesn't feel right"; "the inertia arrests just too fast in jumping or flying" |
| D-62 | Run 50% faster than before (10.5 yards a second). Levitation stays 100% faster than running. Middle mouse keeps you running. Replaces the speeds in D-13 | Owner by voice, Jan 1: "maybe 50% faster ... keep it as 100% faster than run speed" |
| D-63 | Levitation is anti-gravity, not flight: upright, a slight lean, slow turns, one arc per jump, a little more gravity | Owner by voice, Jan 1: "this is levitation, it's not flying"; "organic flowing kind of feel" |
| D-64 | The mountains rise smoothly out of the grass. No tall rock wall at their foot. You still cannot climb them | Owner by voice, Jan 1: "I like the old version where like the mountains basically came up to the grass" |
| D-65 | Enemies obey the edge of the map, look where they run, come to you instead of past you, and use proven crowd methods and ready-made motions where possible | Owner by voice, Jan 1: "try to find pre-built designs or pre-built animations or pre-built logic" |
| D-66 | You aim the big spell at a place | Owner by voice, Jan 1: "I should be able to basically target a nuke in somewhere" |
| D-67 | Woods like real ones: 15 or more of one kind together and 2 or 3 others, much taller trees, giants such as sequoias, young trees and many bushes and stones between them. Wide roots that always run into the ground. Extends D-49 | Owner by voice, Jan 1: "Think about like sequoias versus oaks"; "You should have like 15 trees next to each other of the same type" |
| D-68 | Four or five rocks, resized, turned and sunk so none look the same. Rock barriers are irregular: a giant with small ones around it, a loose patch, or a cliff face | Owner by voice, Jan 1: "4 or 5 rocks. And then you can resize and re-angle them" |
| D-69 | Every valley comes from a number, so the same one can be played again | Owner by voice, Jan 1: "some seed. That can regenerate basically the same world each time" |
| D-70 | Thin, wispy clouds. Two or three kinds of birds at different heights that fly from place to place. Visible fish. Nothing in this world is a square. Replaces the blocky clouds in D-54 | Owner by voice, Jan 1: "flat, wispy"; "Nothing in this world should be a square" |
| D-71 | Trees: the free Quaternius nature pack (option B in T-04) | Owner, Jan 1: "B for trees" |
| D-72 | No black face and no cone hood. Head turns half way to where you look | Owner by voice, Jan 1: "the face is just black with two eyes"; "halfway ... like it would be in real life" |
| D-73 | Strafing is a real sidestep with the body facing forward. Landing bends the knees, also out of levitation | Owner by voice, Jan 1: "an actual sidestep"; "a little bit more of a bump" |
| D-74 | Less glide when you stop. Levitation costs mana | Owner by voice, Jan 1: "gliding on ice"; "Levitation probably should take mana" |
| D-75 | Missiles leave in a quick stream with a little randomness, not a fan. Holding builds up to about twelve and drains mana faster | Owner by voice, Jan 1: "rapid fire ... not a shotgun spread"; "up to like 9, 10, 12" |
| D-76 | What you hold decides what you do. The sword swings, and its magic sends slashes out | Owner by voice, Jan 1: "a slash that goes out from the sword, maybe like a multi slash" |
| D-77 | Camps look lived in: bare dirt, a path to nearby water, a fishing place. Fish you can see | Owner by voice, Jan 1 |
| D-78 | Needle trees and leaf trees stay apart. Each valley is a kind of country from its seed: mixed forest, red plains or pine hills | Owner by voice, Jan 1: "a forest biome, and then this looks like a plains biome" |
| D-79 | The mountain edge slows you from further out, and only on the way up | Owner by voice, Jan 1: "Going the right way shouldn't be slowed" |
| D-80 | Raiders live in camps and do things: sit, work, loot, wander. They sidestep too. Never one big pack | Owner by voice, Jan 1: "doing something organically" |
| D-81 | Far more loot. A refined bag and menus in the spirit of Bagnon, with borders, and text when you hover | Owner by voice, Jan 1: "way more loot"; "my hover over an item should tell me what it does" |
| D-82 | The cape falls toward the feet when you move | Owner, Jan 1: "cape needs to fall towards the feet more when they move" |
| D-83 | Movement feel follows the owner's video: tucked jump with wide arms, deep short landing, cape that swings with the stride, braced stance in a fight. Rebuilt by hand, nothing taken from the other game | Owner, Jan 1, sent a 56-second video |
| D-84 | The bag and menus are too big. Tighter spacing, smaller windows, crisper words that stay easy to read | Owner by voice, Jan 2: "instead of making a 10 pixels make it four" |
| D-85 | Spell bar at the bottom of the screen and a spellbook you drag spells from, as in World of Warcraft | Owner by voice, Jan 2: "a spell book that lets you drag the spells out" |
| D-86 | Settings in a compact menu, one key per line, keys can be changed, field of view | Owner by voice, Jan 2: "have WSAD all showing on different lines" |
| D-87 | Minimap with enemies, found loot and fog of war. It also shows what is out of bounds | Owner by voice, Jan 2: "a heads up display that shows like enemies or loot that you found" |
| D-88 | Maps about 50% bigger. You may climb until it is truly steep. Extends D-48, D-64, D-79 | Owner by voice, Jan 2: "maybe like 50% bigger" |
| D-89 | Five new maps inspired by how Path of Exile maps are shaped, such as a haunted shipyard and a volcano. Not all bowls. Some have a far city or ocean nobody can reach | Owner by voice, Jan 2: "render out like really fake looking cities that they can never walk to" |
| D-90 | One color palette over the free packs, so there are not four different greens | Owner by voice, Jan 2: "make them all kind of seem similar" |
| D-91 | Resources are numbers, not bag slots. You deposit them at the hideout and the piles show | Owner by voice, Jan 2: "you have 74 wood like OK that doesn't take a slot" |
| D-92 | Build the full player cycle now: hideout, scroll, map, leave, hideout, upgrade | Owner by voice, Jan 2: "focus on a full player cycle now" |
| D-93 | Tips at the top right that can be dismissed. It is obvious when a map is done and how to leave. One-off keys sit on the right of the keyboard | Owner by voice, Jan 2: "you've completed the map" |
| D-94 | Items upgrade about 10 levels, in tiers from balsa wood to blackheart wood with an epic gem | Owner by voice, Jan 2: "this is a balsa wood entry-level staff" |
| D-95 | A few things to do in the hideout, such as a chair and a fire | Owner by voice, Jan 2: "maybe sit in the chair maybe start a fire" |
| D-96 | Fun spells, but a short leash: some sneaking and friction, so fights are not trivial. Narrows D-44 | Owner by voice, Jan 2: "a short leash on how how crazy strong you are" |
| D-97 | Avatars pick an element. A compendium shows what you learned about each monster, such as what it is weak to | Owner by voice, Jan 2: "a compendium or index of all the monsters that you meet" |
| D-98 | 30 to 40 resources and 300 to 500 items, mostly variations. Camps can give steel, and a forge makes it | Owner by voice, Jan 2: "30 or 40 different resources" |
| D-99 | Armor types from robe to full plate, with looks you want to wear and clear trade-offs. The armor now is not inspired. Movement and legs are good | Owner by voice, Jan 2: "a really fucking cool wizard" |
| D-100 | Footsteps are softer, quieter and less rapid | Owner by voice, Jan 2: "way too like harsh"; "a little bit softer"; "quieter" |
| D-101 | Looks: our own grass and flowers, and ground with grain. Free pack for trees, rocks, bushes, ferns and mushrooms. Closes T-05 | Owner by voice, Jan 2: "our procedural generated one"; "rock B is the better rock"; "ferns and mushrooms are great"; "keep grainy, grain in the dirt" |
| D-102 | The number keys cast spells, and you choose which spell lies on which key | Owner by voice, Jan 2: "that should be spells, not changing the graphics packs"; "pick which spells are there" |
| D-103 | Frame rate, render, processor and memory numbers at the top right | Owner by voice, Jan 2: "a stat counter in the top right hand corner" |
| D-104 | Trees can be felled and give wood, for about three times the damage a raider takes. Brambles and things in camps break. Every tree stands with its whole foot in the ground | Owner by voice, Jan 2: "I should be able to cut down trees"; "turns into a pile of rubble"; "the farthest corners should all be in the ground" |
| D-105 | Magic missiles look like magic, not like lasers | Owner by voice, Jan 2: "a little bit too lasery"; "less Star Wars" |
| D-106 | Several kinds of grass, more flowers with more petals, and bushes by rocks and in the open | Owner by voice, Jan 2: "three or four variations of grass"; "small bush croppings by the rocks" |
| D-107 | Snow, ice and sharper mountains | Owner by voice, Jan 2: "more definition in the mountain terrain" |
| D-108 | Rivers | Owner by voice, Jan 2: "figure out a river system" |
| D-109 | You shoot where you look, up and down. Birds and fish can be hunted, berries and roots picked, and all of it eaten | Owner by voice, Jan 2: "I should be able to shoot at the birds"; "root vegetables that they can go pick up" |
| D-110 | The right button blocks. The shield sits on a closed fist, the sword points to the middle | Owner by voice, Jan 2: "I would hope that I could block"; "a fist in the middle of the shield" |
| D-111 | You pick things up by walking over them. Plain things can be refined into magic dust, gems come from better ones | Owner by voice, Jan 2: "it should auto pick up if I have room"; "refine them into like magic dust" |
| D-112 | The bars show what your gear adds | Owner by voice, Jan 2: "this extra section that says this is where your ring came from" |
| D-113 | Softer light over loot, bigger loot, chests that glow faintly, better campfires | Owner by voice, Jan 2: "faded and not a solid cone"; "like glowing or something"; "a better fire animation" |
| D-114 | Enemies see you from further away, and go home when you leave their area | Owner by voice, Jan 2: "a larger aggro range"; "they should go back to that range" |
| D-115 | Every land has its own enemies: at least one melee, one ranged and one heavy, some with poison or slowing, some hard to see | Owner by voice, Jan 2: "a melee, a ranged, and a heavy unit"; "like a sneaky enemy" |
| D-116 | One recipe makes every map. Forest, plains and a cursed forest first. You make them from the hideout | Owner by voice, Jan 2: "we need to standardize how maps are created"; "create the hideout and let me generate a map from scratch" |
| D-117 | Caves | Owner by voice, Jan 2: "I want caves" |
| D-118 | A tower to storm | Owner by voice, Jan 2: "think about a tower. Like another castle to fight" |
| D-119 | A black hole spell. Big spells also move the trees | Owner by voice, Jan 2: "a black hole spell that spawns up in the sky that sucks the enemies into it" |
| D-120 | The Esc menu has Back, Keys and Quit, and no bag | Owner by voice, Jan 2: "Remove bag, keep quit"; "Make a keybind section" |
| D-121 | Brambles scratch a little and slow you less than bushes do | Owner by voice, Jan 2: "kind of like blackberries, kind of scratchy" |

## Stated by the owner, waiting for a yes

| ID | Concept | Owner's words (Dec 31) |
| --- | --- | --- |
| S-01 | Deep, but not complicated | "I don't want to make a very complicated game, but I do want to make a very deep game" |
| S-02 | Not a joke game | "I don't really want to build a lazy memeware" |
| S-03 | The player is in their 40s, plays World of Warcraft or subscription games, and minds monthly cost | "someone who's in their 40s"; "more worried about monthly cost" |
| S-04 | Solo and multiplayer both matter | "i think single and multi player is important" |
| S-06 | Maps are the heart of the economy | "maps are mainly it" |
| S-10 | You can improve a map's odds, never guarantee the result | "I want to make it a better map. But I don't want to make it a guarantee" |
| S-13 | Light story, more gameplay | "I think it's light story, more gameplay" |
| S-14 | We own the map seeds | "the seeds for the maps ... are something that I probably would need to own" |
| S-16 | No endless generated terrain | "dont want to have endless dirt" |
| S-17 | A website with player stats and leaderboards | "I would love to have stats to where people can have like leaderboards" |
| S-22 | A new player can, very rarely, find an elite map | "it's going to be very unlikely that they find one" |
| S-23 | A map has a limited number of copies | "you can only make 5 total copies" (number still open) |
| S-26 | Simple and thin, between WoW Forever and retail WoW | "keep this simple and thin"; "not like building a retail, but also not building a forever" |
| S-27 | Hideout upgrades cost resources, such as 1,000 wood | Jan 1, by voice, undecided |
| S-28 | Your character damages enemies by running over them | Jan 1, by voice: "I don't know if that's a good idea" |

## Proposed by Claude, not approved

| ID | Concept | Why it was suggested |
| --- | --- | --- |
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
| P-15 | Friends who enter an area together share one run. Separate runs each lower its value | Claude's answer to the open question about copies. Asked Dec 31, not answered yet |
| P-16 | The map screen looks like ink on paper, unlike the painted world | Claude's idea from the style test in `art-options.md` |
| P-17 | Every map gets a small made-up history: a realm, a ruler, a villain, a past event and a kind of magic that decide what you meet there. Made from a seed, no AI while playing. Options in `lore-options.md` | Owner, Jan 1: "we need probably a set generator for like magic systems and or history". How it works is Claude's proposal |
| P-18 | The cycle in six steps, and H held to go home | `game-plan.md` |
| P-19 | Keys: 1 to 8 spells, P spellbook, J compendium, M map, N skill tree, C sneak, Enter closes a tip | `game-plan.md` |
| P-20 | Map shapes made from distance to a path, with five lands | `game-plan.md` |
| P-21 | Out of bounds in four steps, with flat cut-outs on the horizon | `game-plan.md` |
| P-22 | 36 resources in six families, 10 of them in the jam version | `game-plan.md` |
| P-23 | About 370 items from 23 shapes. Tier, level and rarity | `game-plan.md` |
| P-24 | Three armor weights that can be mixed | `game-plan.md` |
| P-25 | Five elements and what the compendium reveals when | `game-plan.md` |
| P-26 | Noise, specialists and bosses as the leash | `game-plan.md` |
| P-27 | Three hideout stages and the Rested bonus | `game-plan.md` |

## Tooling choices

Not game concepts. The owner asked Claude to pick.

| ID | Choice | Backing |
| --- | --- | --- |
| T-01 (was P-02) | **Open.** Claude proposes Godot. The owner approved a small test (Jan 1: "Yeah, that sounds good"), now in `godot/`. He decides after playing it, best on a laptop with Intel built-in graphics | `stack-options.md` |
| T-02 | Email sign-up on scryer.gg before any player accounts | Owner, Dec 31: "put your email in so we can email you later"; "no major friction, minimal option that gets us more than 0" |
| T-04 | **Decided: B** (D-71). |  |
| T-05 | **Decided** (D-101): our own grass and flowers, ground with grain, free pack for the rest |  |
| T-06 | **Open.** What is code and what is a texture: `art-rule.md` | Owner by voice, Jan 1 |
| T-07 | **Open.** Strafing: A sidestep, body forward (D-73, in the game). B the whole body turns to the side, as in the owner's video. Key V swaps them | The voice notes and the video differ |
| T-03 | **Player: Claude picks Quaternius, free version, waiting for the files.** Universal Base Characters (male and female, real faces, one hairstyle each) and Modular Character Outfits - Fantasy (ranger and peasant). CC0, made for the same skeleton as our motions. The cloud workspace cannot reach itch.io, so the owner downloads two zips. The $20 outfit version adds wizard, knight, noble and more. Demons and other enemies are still open | quaternius.itch.io, read Jan 1 |

## Chosen by Claude on the owner's behalf

The owner said on January 1 that decisions were getting lost in long text. Every choice Claude makes for him goes here and on the decision page (https://claude.ai/artifact/JLJR7YzafYx3XMGwh4KMtw). He can overturn any of them.

| ID | Choice | Cost to change |
| --- | --- | --- |
| C-01 | Enter the jam through itch.io, not Spawn | Low |
| C-02 | The site is its own small Cloudflare app inside `scryergg`, so the card site there is untouched | Low |
| C-03 | No logins yet. Clerk and Neon come later, if the game needs accounts | Low |
| C-04 | Up to 8 people in a room | Low |
| C-05 | Levitation ends when you lose 25% of your health within about 5 seconds. You float 0.9 yards up, mount instantly and cannot jump while floating | Low |
| C-06 | A and D strafe, arrows or the right mouse button turn, F levitates, R keeps you running | Low |
| C-07 | Ground textures from ambientCG and motions from Quaternius, both free. Everything else drawn by code. Nothing bought | Medium |
| C-08 | No separate test website | Low |
| C-09 | No new features after January 21 | Low |
| C-10 | The wording on the scryer.gg page | Low |
| C-12 | Moving the mouse always turns you; hold the left button to only look around. Hiding the pointer made the old hold-to-steer pointless | Low |
| C-13 | The float from D-48 starts after any long fall, about 5 yards | Low |
| C-14 | Items in hand are free KayKit models, a stand-in. The rest of the new scenery is made by code | Low |
| C-15 | Which backlog items are in the jam version and which come after it (Linear milestones) | Low |
| C-16 | Tree sizes follow real woods: birch about 16 yards, oak 23, pine 30, giants 60 to 70 | Low |
| C-17 | The mage, aim dot and spell size (34 yards at full charge) | Low |
| C-18 | Left button casts, so the right button is now the one to only look around (was C-12). Both buttons to run is gone; R and the middle button still do it | Low |
| C-19 | Magic missile fires three missiles that bend to raiders, two hits beat one. Hold to keep casting. It costs 4 of 100 mana | Low |
| C-20 | The big spell costs 15 to 60 mana by size. Mana comes back with time and with each raider beaten | Low |
| C-21 | 12 bands of 22 to 48 raiders, about 400 a valley. They notice you at 27 yards and give up at 78 | Low |
| C-22 | No blocking or dodging. Surrounded, you last about 5 seconds. Health returns after 5 seconds without a hit | Low |
| C-23 | When you fall you stand up at the start of the valley. Beaten raiders stay beaten and nothing is lost | Low |
| C-24 | Which tree model stands for which kind: pack pines, birches and common trees, twisted trees as red maples, TallThick as the giants | Low |
| C-25 | Trees have three levels of detail, the far ones with a tenth of the leaves | Low |
| C-26 | The mage: an old man with white hair, beard and a gold circlet. Free MakeHuman face, hair made by code. Replaces waiting for the Quaternius downloads | Medium |
| C-27 | All sounds and both pieces of music are made by code, no recordings. Drums fade in when raiders chase you | Low |
| C-28 | Trees, bushes, small rocks and camp things between you and the camera melt instead of pushing it. Only ground and huge rocks push it, smoothly | Low |
| C-29 | A loading screen that shows everything once and looks around the whole valley first | Low |
| C-30 | Levitating costs 5 mana a second and needs 10 to start | Low |
| C-31 | Replaced by D-101 | |
| C-32 | Seven kinds of things, five rarities, nine bonuses. Each step of rarity adds one bonus. Numbers are first guesses | Low |
| C-33 | Raiders drop gold almost half the time and a thing 1 time in 22. Each camp has a chest with three better ones | Low |
| C-34 | Ember missiles burst, frost missiles slow, a shield takes a third of each blow, a slash costs 3 mana | Low |
| C-35 | 12 raider camps a valley, 25 to 45 raiders each, doing seven different things. The whole camp comes when it notices you | Low |
| C-36 | Seven spells for five keys: Magic missiles, Fireball, Frost ring, Blink, Starfall (the big one), Black hole, Chain lightning. Costs and waits are first guesses | Low |
| C-37 | Berries and roots give health, herbs give mana, fish and birds give the most. Q eats | Low |
| C-38 | Blocking stops 88% with a shield and half without. You walk at half speed. Alt now looks around | Low |
| C-39 | Worn things give 1 dust, fine 3, rarer ones also gems. Each tree gives 1 to 9 wood | Low |
| C-40 | A felled tree falls away from the hit, hurts whoever it lands on, leaves a stump, then bursts into logs | Low |
| C-41 | Forest has orcs, plains have jackals with poisoned arrows, the cursed forest and caves have hollow ones whose arrows slow | Low |
| C-42 | Enemies see you from 46 yards and give up once you are 84 yards from their camp. Then they heal | Low |
| C-43 | H held for a second goes home, as in P-19. Danger has three steps with more loot | Low |
| C-44 | The hideout is an island in a mountain lake with a hut, a scrying table, a chest and a portal ring. Piles grow with what you put away. Progress is saved on your computer | Low |
| C-45 | One tower and one cave mouth in every open land. A lord guards the tower. Starfall hurts him but does not end him | Low |
| C-11 | The engine test also holds up to 3,000 simple raiders and one channeled spell, because D-44 makes crowds the hardest thing to draw. Both are stand-ins | Low |

## Rejected

| ID | Concept | Reason |
| --- | --- | --- |
| R-01 (was P-03) | Faction territory with moving borders | Owner, Dec 31: "I don't want territory ... if you have territories and low people are playing it, then it feels really empty" |
| R-02 | Stock low-poly art kits used as they come | Owner, Dec 31: "they all look horrible ... overlooked for slop" |
| R-03 | KayKit and other big-headed cartoon characters | Owner, Jan 1: "not chibi" |
