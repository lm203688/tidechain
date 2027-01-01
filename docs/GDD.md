# Game Design Document - Compile Errors: The Tide Chain (Book 18)

Status: M3 complete and submitted for App Store review. App Apple ID 6854980646; Build 1 (VALID) bound to version 1.0; submission 25eac6b8-aa20-4c56-bc05-dd9b31e1a204 and version 1.0 are WAITING_FOR_REVIEW as of 2027-01-01T04:44:53.348Z. No approval or launch is claimed. Date: 2027-01-01. Engine target: Godot 4.8 / Xcode 27 iOS 27 SDK, iPhone and iPad portrait, iOS 16.0+.

## 1. Identity

- Series: Compile Errors: Volume II, Book 18.
- App name: `Compile Errors: The Tide Chain` (30 characters, App Store limit 30).
- Subtitle: `Island Bridge Logic Puzzle` (26 characters).
- Bundle ID: `com.lixing.compileerrorstidechain`.
- SKU: `tidechain-ios-001`.
- Price plan: USD 2.99 premium buyout. No ads, no in-app purchases, no accounts, no subscriptions.
- Category plan: Games / Puzzle / Board (GAMES, GAMES_PUZZLE, GAMES_BOARD).
- Age rating plan: 4+.
- Languages: English only across UI, comments, metadata and pages. ASCII only in code, data, docs and pages.
- Privacy and connectivity: fully offline, no analytics, no third-party SDK; Data Not Collected.
- Supply plan: all App Store territories except mainland China (174 of 175).
- Installment theme: Saltwake Ferry Office, a tidal estuary dispatch room before the first crossing, where night dispatcher Mara Venn ties brass sea-markers into one route network. Harbor ink, fog cream, tide sage, brass amber and signal coral; deliberately unlike Book 17's oxblood/parchment bindery and Book 16's sage timber yard.
- Original fiction: Saltwake Ferry Office, Mara Venn, the estuary markers and all eight press notes are invented for this game and refer to no real ferry, institution, person, event or document.

## 2. Puzzle family choice

Books 01 through 17 used: seven-segment stroke toggles, date zero padding, odd-coin search, token repair, wheel ciphers, dish diffusion, mirror light paths, skyscrapers, tents and trees, Shikaku, missing-zero subset sums, row-rotation column sums, Futoshiki, Akari, Star Battle, Slant/Gokigen Naname, Dominosa (plus the spin-off number-grid and path titles already in the catalogue).

Book 18 needed a fresh family outside stroke cycling, shading/partition, light-path, Latin-square, star placement, diagonal-line groups, domino tiling and arithmetic grids. Chosen family: **Hashiwokakero (Bridges)**. Numbered islands sit across a sea lattice. The player links aligned visible islands with single or double bridges so every island gets exactly its stamped number of bridge units, no bridges cross, and every island joins one connected chain.

Rejected alternatives:
- Masyu: pearl-and-loop drawing needs thin edge gestures that cannot guarantee 44 logical pixel targets and adds a second path visual close to Slant.
- Hitori, Heyawake and Tapa: shading languages repeat earlier Tents/Star Battle/Akari darkness patterns at thumbnail size.
- Kakuro and KenKen: arithmetic cages overlap the missing-zero arithmetic and Latin-square books.
- Galaxies: symmetric region division overlaps Shikaku/Fillomino region silhouettes.
- Nurikabe: island/sea shading again overlaps partition and shading families already represented.
- Hidato, Slitherlink and Country Road were already rejected for Books 15-17 on sequence, thin-edge or path grounds.

Why Hashiwokakero fits: every island is a large round target on a roomy lattice (48 logical pixels per grid cell on the 360 reference width for the 7x7 maximum), and two taps on two islands are the whole interaction. The visual silhouette of brass numbered markers joined by single or double bars is unmistakably a network, unlike every previous book's grid, tile, beam or filled cell.

## 3. Rules and formal model

Let a puzzle be `(R, C, I, c, E, s)` where `I` is a set of island positions on an `R x C` lattice, `c: I -> {1,2,3,4}` is the visible clue at each island, `E` is the set of visible candidate pairs (consecutive islands in the same row or same column with no island between), and `s: E -> {0,1,2}` is the stored unique solution.

1. A state is a vector `x: E -> {0,1,2}` of bridge unit counts plus transient selection. An edge with value 1 draws one line; value 2 draws two parallel lines.
2. Bridge degree of island `v` is `deg(v) = sum(x_e for e incident to v)`. A bridge plan is legal when every `deg(v) = c(v)`, no horizontal edge crosses an active vertical edge, and the graph of active edges is connected over all islands.
3. Interaction: tap an island to select it; tap it again to clear selection. Tapping a non-visible island moves selection to that island for free and shows `NOT IN LINE. SELECT A LINKED MARKER.` Tapping empty sea clears selection for free.
4. Tapping a visible aligned target while a source island is selected cycles that edge `0 -> 1 -> 2 -> 0`. Each cycle step costs one tap; selection of the source stays active after a link change until the puzzle is solved. Thus `par = sum(s_e)` is the exact clean tap count.
5. `budget = par + 10`. A link change that would make `taps + 1 > budget` is refused, sets `locked = true`, and shows `TAPS SPENT. UNDO A TAP OR RESTART.` Undo remains available and clears the lock.
6. Adding a positive value to an edge that would cross an active edge is refused with no tap cost and message `LINES CROSS. LIFT THE CROSSING LINK.`; the blocking edge is exposed for highlighting. Removing lines is always allowed while not budget-locked.
7. Overfull islands are allowed and flagged live in coral: `ROW r COL c OVERFULL. LIFT A LINE.` using 1-based coordinates of the first overfull island in row-major order.
8. Live guidance priority: solved `CHAIN COMPLETE.`; locked `TAPS SPENT. UNDO A TAP OR RESTART.`; overfull message; if all clues are met but the graph is disconnected `ALL MARKS MET. LINK THE GROUPS.`; otherwise the last event message.
9. A puzzle is solved when every island degree equals its clue and the active graph is connected. Crossing legality is maintained by move rejection. Every stored puzzle has exactly one legal solution, so any solved board equals the stored solution.
10. Ratings on a solved board: `TRUE CHAIN` at `taps <= par`; `STEADY CHAIN` at `par < taps <= par + 6`; `STRAINED CHAIN` at `par + 6 < taps <= budget`; `TORN CHAIN` above budget (defensive branch; normal play locks at budget).
11. Hint is free and never changes state. Precedence: first name an edge with `x_e > s_e` to lift (`ROW r COL c: LIFT THE LINE|LINES RIGHT|DOWN.`); otherwise name the first edge with `x_e < s_e` (`ROW r COL c: ADD A LINE RIGHT|DOWN.`); solved returns `CHAIN COMPLETE.` Coordinates are the smaller island id, which is the left or top endpoint.
12. Undo restores the most recent link value, exact prior tap count and prior selected island, and clears any budget lock. Restart clears links, taps, selection, lock and history. Selection itself never costs a tap or enters link history.

## 4. Content structure

- Campaign: 90 crossings across 6 chapters of 15 crossings. Chapter titles: Low Water, First Ferry, Fog Bell, Ebb Channel, Outer Shoal, Last Landing.
- Tier ladder:
  - Crossings 1-15: 5x5 lattice, 8-11 islands, 15 crossings, par range 7-13, budget 17-23.
  - Crossings 16-45: 6x6 lattice, 11-14 islands, 30 crossings, par range 10-18, budget 20-28.
  - Crossings 46-90: 7x7 lattice, 14-17 islands, 45 crossings, par range 14-21, budget 24-31.
- Within each tier, campaign puzzles are ordered by generator exact-solver search-node count ascending, with island and clue tuples as deterministic tie-break. The stored `difficulty_nodes` is a search-node proxy only, not a human difficulty claim.
- Daily: 366 deterministic puzzles from 2027-01-01 through 2028-01-01 inclusive. Tier cycles by day: day 1 is 5x5, day 2 is 6x6, day 3 is 7x7, repeating, yielding 122 puzzles per tier. Daily island counts are 10, 13 and 16 per tier; each tier's 122 puzzles are sorted by `difficulty_nodes` ascending before interleaving, so each recurring tier grows through the year.
- Press notes: 8 unlockable notes at crossings 1, 12, 26, 40, 54, 68, 80 and 90, forming a dawn-shift story at Saltwake Ferry Office: The First Marker, Double Line, Across the Channel, The Ledger of Degrees, Two Groups, The Missing Pier, One Network, The Tide Chain.
- Save file planned for M1: local only `user://tide_chain_save.json`; completed crossings, best taps and ratings, daily dates completed, opened notes, sound preference, tutorial-seen flag and last selected crossing. No network and no account.

## 5. Data schema

`data/levels.json` top-level keys:
- `meta`: title, series, book 18, campaign_count 90, daily_count 366, daily_start `2027-01-01`, daily_end `2028-01-01`, chapter_titles list of 6, tiers list of 3 objects (`rows`, `cols`, `campaign`, `daily`, `daily_islands`), seeds (`campaign` 20270121, `daily` 20270122).
- `chapters`: six objects with `index` 0..5 and `title`.
- `notes`: eight objects with `id` `n01`..`n08`, `slot` 0..7, `unlock_quire` 1,12,26,40,54,68,80,90, `kicker`, `title`, `body` ASCII prose.
- `campaign`: 90 objects with `id` `crossing_01`..`crossing_90`, `index` 1..90, `chapter` 0..5, `no` 1..15, `name` `Crossing 01`..`Crossing 90`, optional `note` id, `rows`, `cols`, `islands` flat sorted lattice positions, `clues` matching island order, `par`, `budget`, `solution` list of `{a, b, mult}` with island ids `a < b` and mult 1 or 2, `difficulty_nodes`.
- `daily`: 366 objects with `id` `daily_YYYY-MM-DD`, `date`, `day` 1..366, plus `rows`, `cols`, `islands`, `clues`, `par`, `budget`, `solution`, `difficulty_nodes`.

Island ids are the zero-based indices into the sorted `islands` list (row-major order). Candidate edges are derived deterministically: all consecutive pairs by column order in each row, then all consecutive pairs by row order in each column.

## 6. UI, readability and audio direction (planned for M1)

- Portrait layout 360x640 reference, expanding on taller phones and iPad. At 360 width a 7-column board uses 48 logical pixels per lattice cell and every island hit zone is at least 48x48; all buttons must be at least 44x44 and pairwise non-overlapping. The board is centered and never scroll-clipped.
- Palette: harbor ink background `#122428`, deep channel panel `#1b3539`, fog cream card `#f2ead8`, tide paper `#e8dfc9`, brass amber `#d2a24c`, sea sage `#7fa596`, signal coral `#e28169`, marker ink `#1d2b2b`. Islands are fog-cream discs with dark serif numerals and a brass rim; a selected source gets a double brass ring; crossing-conflict edges get coral tips; overfull islands get a coral ring and numeral. Single bridges are one thick ink bar, doubles are two parallel bars with clear air between them, so multiplicity reads without color.
- HUD: chapter numeral and `CHAPTER I / CROSSING 01 / 90` or `DAILY CHAIN / 01 JAN 2027`; inside the card `MARKS 00/09  LINKS 00/10`, `PAR 10`; message line for hints, overfull warning (`ROW 2 COL 3 OVERFULL. LIFT A LINE.`), crossing refusal (`LINES CROSS. LIFT THE CROSSING LINK.`), budget lock and solved rating. Solved overlay shows rating, taps and par with NEXT / AGAIN / INDEX (DONE / AGAIN for daily).
- Planned 14 screens: title, first-run coach card with a tiny 2x2 ring example, crossing 1 fresh, a mid-game board with one overfull island highlighted, solved overlay, first 6x6 crossing, first 7x7 crossing, final crossing 90, crossing index with six chapter tabs, press notes page 1, note detail, how-to-play manual, daily chain and settings. Capture at 360x640, 360x780 and 480x640 for 42 review captures.
- Audio: synthesized runtime tones only; soft buoy tick for selection, low wooden tap for a line, muted knock for rejected crossing or overfull, warm bell chime for solved; sound toggle in Settings.

## 7. Book 17 retrospective readback

Book 17 (`Compile Errors: Domino Ledger`) M3 is complete and WAITING_FOR_REVIEW; its retrospective (`docs/GDD.md` section 13 in `lm203688/dominoledger` and skill postmortem `references/postmortems/dominoledger.md`) was written and read before starting Book 18. Carried-forward gates applied here:
- Fresh puzzle family outside Books 01-17, rejected alternatives, original setting and distinct silhouette documented before coding.
- Single-source deterministic generator plus independent verifier; in-house solver uniqueness cross-checked against naive brute force on tiny boards.
- At least 30,000 rule assertions with 0 failures; every island hit zone and button at least 44 logical pixels at three viewports; first meaningful move within two taps; first-run coach explains rules in one glance.
- 14 captures x 3 tiers inspected; 14 hash-unique store frames (8 iPhone 6.9-inch + 6 iPad 13-inch), first frame live gameplay with HUD; regenerate all downstream assets after any re-shoot.
- All CI-invoked tools live inside app from commit 1; project.godot must set `application/config/icon="res://assets/icon.png"` and `rendering/textures/vram_compression/import_etc2_astc=true` before the first archive.
- Review recording via review-lab with blackdetect trim, recorded dimensions/duration/fps/frames/bytes/MD5 and inspected contact sheet; final notes 3,500-3,999 ASCII chars with all seven Guideline 2.1 answers, no pending text, demoAccountRequired false.
- While WAITING_FOR_REVIEW freeze binary and ASC metadata; calibrate any market or retention claim only with real App Store Connect data after launch.

## 8. M0 verification record

- Generator: `tools/gen_levels.py`, deterministic seeds `20270121` (campaign) and `20270122` (daily). Each candidate shuffles an island placement on 5x5, 6x6 or 7x7, builds a crossing-free random spanning tree plus 0-2 extra edges with 1 or 2 bridge units, derives clues from degrees, and runs an exact edge-domain propagation solver capped at two solutions. Only puzzles with exactly one solution are accepted, and the unique solver solution is asserted equal to the planted graph. The global standalone puzzle key (dimensions, island positions, clues) is deduplicated across campaign and daily.
- Generator trial counts: 5x5 campaign 28 trials -> 15 accepted, daily 293 -> 122; 6x6 campaign 121 -> 30, daily 404 -> 122; 7x7 campaign 283 -> 45, daily 643 -> 122. Total 1,772 trials produced 456 accepted unique puzzles in 0.66 s; data file 240,200 bytes.
- Campaign difficulty-node proxy ranges: 5x5 10-46; 6x6 13-107; 7x7 28-287. Daily ranges: 5x5 10-106; 6x6 18-327; 7x7 29-417. Ranges are solver search nodes and only order puzzles deterministically within each tier.
- Data output: `data/levels.json` with 90 campaign crossings, 366 daily puzzles, 6 chapters and 8 notes. Tier distribution exactly 15/30/45 campaign and 122/122/122 daily. Campaign par range 7-21 and daily par range 9-22.
- Independent verifier: `tools/verify_levels.py` does not import the generator. It rebuilds candidate edges and crossings from stored islands, validates stored solution edges, multiplicity, no crossings, exact degrees, connectivity, par and budget, then counts solutions with a separate island-degree propagation solver. Before the full audit, `SELFTEST OK: independent solver matches naive brute force on 30 tiny boards` cross-checks its count against naive 3^m enumeration. Final output: `VERIFY OK: campaign 90/90, daily 366/366, total 456, all unique`.
- Pure Godot engine: `scripts/engine.gd` implements deterministic candidate edges, crossing lookup, selection-free tap rules, aligned-pair cycling 0->1->2->0, one-tap link cost, crossing rejection without cost, overfull island detection, connectedness, solved check, rating, exact Undo/Restart, actionable hint precedence, live status priority and budget lock.
- Godot rule test: `tests/test_rules.gd` passed `RULE CHECKS: 102592 assertions, 0 failures` and `RULE TEST PASS`. For every one of the 456 puzzles it checks dimensions, clue range, solution edge legality and non-crossing, par/budget, initial state, first hint, complete clean solve using stored solution taps only at exact par with `TRUE CHAIN`, final status/hint and restart. Synthetic tests cover free selection and deselect, empty Undo, out-of-range tap, nonaligned selection move, crossing refusal and recovery, overfull warning and lift recovery, overfull hint precedence, exact Undo restore, 3-tap and 9-tap extra-cycle ratings (STEADY and STRAINED), defensive TORN branch, budget lock at par+10 and Undo unlock, disconnected-but-marks-met guidance and hint reset after Undo.
- Not yet done at M0: playable UI scene and UI smoke, icon, captures, contact sheets, store frames, web pages, metadata, export preset, CI, GitHub repository, review recording, archive and App Store Connect. No approval or launch is claimed.

## 9. Milestone plan (M1-M3)

### M1 - playable UI, save/load and smoke

- Implement `scenes/Main.tscn`, `scripts/main.gd`, `scripts/capture_shots.gd`, `tests/smoke_ui.gd`, bundled fonts, save/load, title, first-run coach (<=120 chars rule line plus tiny 2x2 ring example), campaign play, selection, aligned cycling, crossing refusal cue, overfull conflict cue, undo, restart, hint, budget lock, rating overlay, six-chapter crossing index, daily chain, eight press notes, manual and settings with armed erase and sound toggle.
- UI smoke must drive real pointer taps through every campaign crossing at par (stored-solution pointer walk) and cover daily today, end-date and out-of-range fallback; `UI CHECKS` 0 failures.
- Run shared `godot_quality_gate.py`; fix any FAIL before M2.

M1 verification record (2027-01-01):
- Implemented `scenes/Main.tscn`, `scripts/main.gd`, `scripts/capture_shots.gd`, `tests/smoke_ui.gd`, bundled OFL fonts, save/load, title, first-run coach, campaign play, selection, aligned 0->1->2->0 cycling, crossing refusal, overfull cue, undo, restart, hint, budget lock, rating overlay, six-chapter crossing index, daily chain, eight press notes, manual and settings with armed erase and sound toggle.
- Rule regression remained `RULE CHECKS: 102592 assertions, 0 failures` / `RULE TEST PASS`.
- UI smoke: `UI CHECKS: 5578 assertions, 0 failures` / `UI TEST PASS`, driving real pointer taps through all 90 campaign crossings at exact par with `TRUE CHAIN`, all daily date branches, save persistence, erase and three responsive layouts (including the coach card).
- Captures: 14 screens at 360x640, 360x780 and 480x640 in `shots/`, `shots_tall/` and `shots_wide/`; contact sheets `docs/contact_sheet.png`, `docs/contact_tall.png`, `docs/contact_wide.png` inspected by eye with no semantic state errors.
- Shared `godot_quality_gate.py`: `SUMMARY fails=0 warns=1`; the only warn is `Q9_store_frames` because store frames are an M2 deliverable. All M1 checks (Q1-Q6, Q8, Q10) pass; `Q2_tap_targets` reports 23 buttons, 0 below 44, range 46.0-50.0.
- M1 does not include the 1024x1024 icon, store frames, web pages, metadata, export preset, CI, repository, review recording, archive or App Store Connect record.

### M2 - release assets and pages

- Deterministic 14-screen captures at 360x640, 360x780 and 480x640; inspect three contact sheets by eye and re-shoot if any semantic state is wrong.
- 8 iPhone 6.9-inch (1320x2868) + 6 iPad 13-inch (2064x2752) hash-unique store frames, first frame live gameplay with HUD; opaque 1024x1024 RGB icon and web copy; 12 gallery JPEGs; three static English ASCII pages index/privacy/support with no script or external URL; web facts from source data; metadata draft with 3,500-3,999 ASCII review notes; export preset bundle `com.lixing.compileerrorstidechain`, minimum iOS 16.0; CI workflow containing every invoked tool; `check_pages.py` PASS; shared quality gate fails=0 warns=0.

M2 verification record (2027-01-01):
- Icon: `tools/make_icon.py` wrote `assets/icon.png` (1024x1024 RGB opaque, 158,079 bytes) and `web/icon.png` is the same file.
- Store frames: `tools/make_store_shots.py` produced 8 iPhone frames at 1320x2868 and 6 iPad frames at 2064x2752, all 14 hash-unique; first iPhone frame is live Crossing 2 gameplay with HUD and overfull cue, first iPad frame is live Crossing 16 gameplay. `docs/contact_store_iphone.png` and `docs/contact_store_ipad.png` inspected by eye with no clipping.
- Web bundle: `index.html`, `privacy.html`, `support.html` are English ASCII, no script and no external URL; 12 unique 360x640 gallery JPEGs in `web/shots/`; Lato Regular/Bold/Black, Share Tech Mono and OFL text synced to `web/fonts/`; `docs/web_facts.json` derived from `data/levels.json` and checked for tier, hint, island and par facts.
- Metadata draft: `docs/APP_STORE_METADATA_DRAFT.md` has identity, 153-char promotional text, description including "No guessing", 93-char keywords, planned URLs, privacy posture, 14-frame inventory and final 3,984-char Guideline 2.1 notes including a `9. Review recording` section.
- Config and CI: `export_presets.cfg` uses bundle `com.lixing.compileerrorstidechain`, team `98KA35Y747`, minimum iOS 16.0, targeted device family 0 and project-only export; `.github/workflows/ci.yml` (`tidechain-ci`, artifact `tidechain-shots`) runs rules and UI smoke, three capture tiers, all asset builders and `tools/check_pages.py`.
- Checks: `python tools/check_pages.py` printed `PAGES PASS: 3 pages, 12 gallery shots, ASCII guard, icon, 14 store frames, 42 captures (std/tall/wide), export preset, docs`. Shared quality gate printed `SUMMARY fails=0 warns=0` (Q2 23 buttons 0 below 44, range 46.0-50.0; Q9 iphone=8 ipad=6); report saved in `docs/quality_gate.json`.
- M2 does not include a GitHub repository, published Pages, review recording, App Store Connect record, archive, upload or submission. No approval or launch is claimed.

### M3 - release pipeline and submission

- Public repo `lm203688/tidechain`, Pages live with index/privacy/support HTTP 200, remote CI success and artifact verified.
- Review-lab x11-demo driver covering coach, selection, linked cycling, overfull conflict, crossing refusal, undo, hint, clean solves, larger tiers, index, notes, manual, daily and settings; blackdetect trim, record dimension/duration/fps/frame count/bytes/MD5, inspect contact sheet, upload attachment COMPLETE.
- Review notes 3,500-3,999 ASCII chars with all seven Guideline 2.1 answers, "9. Review recording" section included, no pending text, demoAccountRequired false.
- Archive workflow pinned `xcode-27` with Xcode>=27 / iOS 27 SDK guard and Godot 4.8; preflight assert `project.godot` has `application/config/icon` pointing to an existing 1024x1024 icon and `import_etc2_astc=true`; archive-export-verify-upload succeeds; Build 1 VALID, minOs 16.0, usesNonExemptEncryption false; bind to version 1.0.
- ASC record with price USD 2.99, GAMES/GAMES_PUZZLE/GAMES_BOARD, 4+, copyright 2026 Xing Li, 14/14 screenshots COMPLETE, Data Not Collected published, 174/175 territories on with only CHN off; submit via reviewSubmissions; read back submission, appStoreState and appVersionState WAITING_FOR_REVIEW; freeze in-review binary and metadata.

M3 progress record (2027-01-01):
- GitHub and Pages: public repo `lm203688/tidechain` release code commit `11cf279777e291f094e310d86f582def7da4ff85` (this M3 progress documentation is a follow-up commit); Pages `https://lm203688.github.io/tidechain/` returns HTTP 200 for index, privacy and support; remote `tidechain-ci` run `53031213753` success; Pages run `53031207788` success.
- Review recording: first run `53031370656` failed driver verification (zero solves) and was discarded. Fixed driver reads `eng.solution_links`; rerun `53035610650` success, artifact `18359206695`. Final `review-recording/tidechain-1.0-review-recording.mp4`: 121.1 s, 720x1280, 20 fps, silent H.264, 1,551,107 bytes, MD5 `57930474068ab10ce74d7564970ba0fc`; trim 3.9 s lead-in black; final blackdetect clean. Log confirms coach, Crossing 1 single/double/crossing refusal/overfull/undo/hint/clean TRUE CHAIN at par 10, Crossing 2, Index, Crossing 16, Crossing 46, unlocked Press Note, manual, daily and settings.
- Bundle and archive: ASC bundle resource `H3YPW8F766` registered for `com.lixing.compileerrorstidechain`. `lm203688/followdeck-ios` workflow `tidechain-ios-archive.yml` first verified with upload false on run `53036427330` (Xcode 27.3, SDK 27.3, signed IPA artifact `tidechain-ipa` `18358518458`, 28,009,848 bytes). After the ASC app record was created, run `53089588898` completed all steps success with upload true: archive, export, IPA verification and App Store Connect upload all succeeded. Build 1 `405f77ab-dfab-485d-bcad-49fd0e1cd242` VALID, minOsVersion 16.0, usesNonExemptEncryption false, uploadedDate 2026-12-31T20:43:16-08:00, bound to version 1.0 (204).
- ASC record and store data: App Apple ID `6854980646`, version `742977d4-06dd-49bd-bdca-b810b0adcb23`, appInfo `30ab81f2-11f9-4a98-9dfd-a54498be8ccf`, version localization `4f300cb2-9ced-475d-a545-fa3825147a4a`, appInfo localization `909d1f63-a73c-4571-a4b3-a75bb5accb10`, reviewDetail `773b5401-57c9-4f2b-91b6-1302cebb6270`. Subtitle 26, promotional text 153, keywords 93, description 2,031, review notes 3,984 ASCII chars with recording section and no pending text; GAMES / GAMES_PUZZLE / GAMES_BOARD; FOUR_PLUS; copyright `2026 Xing Li`; USD 2.99 schedule present; 14/14 screenshots COMPLETE; review recording attachment `799f17bd-7828-42a1-9be2-757de1c64111` COMPLETE; Data Not Collected published; availability 175 rows with only CHN off (174 of 175 on).
- Submission: `25eac6b8-aa20-4c56-bc05-dd9b31e1a204`, item `MjVlYWM2YjgtYWEyMC00YzU2LWJjMDUtZGQ5YjMxZTFhMjA0fDZ8ODk5NTA3NjYx`, submittedDate `2027-01-01T04:44:53.348Z`. Readback: submission WAITING_FOR_REVIEW; version appStoreState and appVersionState both WAITING_FOR_REVIEW. Binary and metadata frozen.

### Release aftermath

- On READY_FOR_SALE: notify the user with `https://apps.apple.com/app/id6854980646`, back up source, captures, store frames, metadata, pages and releases to the TideChain folder under the existing Windows iOS game backup root as zip plus extracted tree excluding `.git`, `.godot`, build caches and all secrets/tokens/credentials; update backup manifest and checksum JSON. Calibrate the retrospective only with real App Store Connect data.
