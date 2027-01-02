# What is code and what is a texture

Proposal T-06, asked for by the owner on January 1: "standardize what is textures and what isn't textures ... I would rather define things by code if we can".

**Shape and color come from code or a small model. A picture is only used for an outline or for a surface you stand close to.**

| Made of | What | Why |
| --- | --- | --- |
| Code only | Ground, mountains, water, sky, camps, tents, props, clothes, spells, menus, all sounds | Costs almost nothing in size and can be different in every valley |
| Small free model, flat color | Grass, raiders, items, the mage's face | People and plants look better from a hand |
| Model plus a cut-out picture, 256 px, no color | Leaves | The picture only says where a leaf ends. Our code colors it |
| Model plus a painted picture, 512 to 1024 px | Bark, rocks, flowers | You stand right next to them |
| Never | Photos. Pictures over 1024 px. A new pack for one object | Photos next to big polygons are what looks out of place |

The ground grain (look 6) is made from photos, so it breaks this rule. Claude suggests the flat ground.

## Size on January 1

The Windows program is 120 MB, 52 MB zipped. Godot itself is 104.5 MB of that, and does not grow. Everything we made is about 15 MB. The jam allows 512 MB zipped.
