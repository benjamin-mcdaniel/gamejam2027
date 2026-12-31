# Audience and marketing

Direction set by the owner on December 31, 2026. This is method only: nothing here describes the game.

## Goal

Turn one burst of jam attention into people who come back for updates. Returning players matter more than day-one polish.

## Where people land

The Steam "Coming soon" page is the permanent home. A finished Steam release can wait.

- The jam site does not show store links to the public, and the submitted trailer and its description may not contain download links, QR codes or offsite directions.
- So viewers can only find us by **searching the name**. The name must be unusual, easy to spell after hearing it once, and unused on Steam, YouTube and itch.io. Check this before locking it.
- Inside the game: a wishlist button on the menu and on the end screen.
- After the jam: updates go out as Steam posts, which reach followers without a mailing list.

## Shorts without editing video by hand

1. Bots already play the game for testing. The rules log notable moments with a seed and a time.
2. A script picks the best moments and replays them exactly from the seed.
3. The pipeline records them as vertical video and adds captions and a title card (Remotion plus ffmpeg, free for individuals).
4. Output: a few candidate shorts per run. The owner approves before anything is posted.

Rules:

- Show real gameplay only. No AI-generated footage that could pass for gameplay.
- Learn from the structure of clips that did well (opening, length, pacing, caption style). Never reuse another creator's footage, music, voice or likeness.
- Log AI tools used in `docs/disclosures.md`.
- Ask the organizers whether bot-played footage counts as "unedited gameplay" for the jam trailer. Until they confirm, a person plays that part.

## Market research

Question to answer: which indie games get a strong reaction from this audience, and what happened on screen just before it?

Sources to cover: Asmongold's videos and subreddit, TheBurntPeanut, and general jam content on YouTube.

### What each source allows (checked December 31, 2026)

| Source | Official route | Decision |
| --- | --- | --- |
| YouTube search, views, comments | Free API. 100 searches a day by default | Use it, from GitHub Actions |
| YouTube transcripts of other people's videos | None. The API gives transcripts only to the video's owner. Unofficial libraries are blocked from cloud servers | Read in the logged-in browser, shortlisted videos only |
| Reddit | API needs manual approval, and many requests are refused. Open JSON pages were closed in May 2026 | Read in the logged-in browser, small amounts |

No scrapers and no bypassing of bot checks.

### Keeping it cheap

1. The API lists candidate videos with views and comment counts. No model involved.
2. Shortlist about 10 videos by views and comments relative to the channel's normal.
3. For long streams, a plain keyword search over the transcript finds the timestamps ("indie", "game jam", "Steam page", "who made this", known titles).
4. Only the two minutes either side of a hit go to the model. A full 8-hour transcript is roughly 100,000 tokens (estimate); the hits should be a small fraction of that.

### Output

One table, one row per game: title, source link with timestamp, reaction (liked, mixed, disliked), what triggered it, views, top comment theme, and one lesson for us. Store our notes and links, not full transcripts.

Caution: sarcasm reads badly in text, and a loud reaction is not always a good one. Check the top few by watching the clip.

## Order

| When | Step |
| --- | --- |
| Now | First research pass (general, so allowed before the jam opens) |
| Concept locked | Name check, then Steam page text and art |
| First real gameplay | Five or more screenshots, Steam page sent for review, first shorts |
| Weekly after that | Three to five candidate shorts, short research refresh |
