# Release Status - Compile Errors: The Tide Chain

## Current state

- Book 18 of Compile Errors: Volume II.
- Version: 1.0 (Build 1 signed IPA archived; not yet uploaded and not submitted for App Store review).
- Bundle ID: com.lixing.compileerrorstidechain, registered as ASC bundle resource H3YPW8F766 under team 98KA35Y747.
- SKU: tidechain-ios-001.
- App Apple ID: not assigned yet; ASC app record pending manual ASC web login.
- Public App Store link: not available yet; assign only after M3 creates the app record and approval.
- State: M2 complete locally; M3 in progress. GitHub repository, Pages, remote CI, review recording and signed Xcode 27 archive are complete. ASC app record, metadata, privacy, availability, Build 1 upload and submission are blocked on ASC web login. No approval or launch is claimed.
- Platform target: iPhone and iPad, iOS 16.0+, Godot 4.8; archived with Xcode 27.3 / iOS 27.3 SDK.
- Price: USD 2.99 premium; supply 174 of 175 territories with only China mainland off.

## M0 local verification completed

- Generator `tools/gen_levels.py` deterministic seeds 20270121 (campaign) and 20270122 (daily); wrote 90 campaign crossings + 366 daily chains + 6 chapters + 8 Press Notes.
- Tiers: campaign 5x5 15, 6x6 30, 7x7 45; daily 5x5 122, 6x6 122, 7x7 122. Campaign par range 7-21; daily par range 9-22.
- Independent verifier `tools/verify_levels.py`: `SELFTEST OK: independent solver matches naive brute force on 30 tiny boards`; `VERIFY OK: campaign 90/90, daily 366/366, total 456, all unique`.
- Godot rule test `tests/test_rules.gd`: `RULE CHECKS: 102592 assertions, 0 failures`, `RULE TEST PASS`.
- Contract: islands sit on a 5x5, 6x6 or 7x7 lattice; lanes join consecutive islands in a row or column; zero, one or two bridge units per lane; each island degree equals its stamped clue; active horizontal and vertical bridges may not cross; all islands form one connected chain; one tap per cycle step; par is the sum of solution bridge units; budget par + 10; TRUE/STEADY/STRAINED/TORN CHAIN ratings.

## M1 local verification completed

- Playable files: `scenes/Main.tscn`, `scripts/main.gd`, `scripts/capture_shots.gd`, `tests/smoke_ui.gd`, `tools/make_contact_sheet.py`; bundled fonts in `assets/fonts/`; save file `user://tide_chain_save.json`.
- Screens: title, first-run coach, campaign play, six-chapter crossing index, daily chain, eight Press Notes in pages, note detail, manual, settings, solved overlay, failed overlay; selection, aligned cycling, crossing refusal, overfull cue, undo, restart, hint, sound and armed erase included.
- UI smoke `tests/smoke_ui.gd`: `UI CHECKS: 5578 assertions, 0 failures`, `UI TEST PASS`; all 90 campaign crossings solved by real pointer taps at par with TRUE CHAIN; daily today, end date and out-of-range fallback covered; responsive layout checked at 360x640, 360x780 and 480x640.
- Geometry: every tappable island and button at least 44 logical pixels at 360 reference width; buttons measured 46 to 50 logical pixels; non-overlapping and inside viewport at all three tiers.
- Captures: 14 PNGs in each of `shots/` (360x640), `shots_tall/` (360x780) and `shots_wide/` (480x640), 42 total; contact sheets `docs/contact_sheet.png`, `docs/contact_tall.png`, `docs/contact_wide.png` inspected with no clipping or overlap.
- Shared quality gate at M1: `SUMMARY fails=0 warns=1`; Q9 store frames WARN only because M2 had not built store frames yet.

## M2 local verification completed

- Icon: `tools/make_icon.py` wrote `assets/icon.png`, 1024x1024 opaque RGB, 158,079 bytes; `web/icon.png` is a byte-identical copy (same SHA-256). Web fonts in `web/fonts/` are Lato Regular, Bold and Black, Share Tech Mono and OFL-Lato.txt; no Semibold file is shipped or referenced.
- Store frames: `tools/make_store_shots.py` wrote `store/iphone-01..08.png` (1320x2868) and `store/ipad-01..06.png` (2064x2752), 14 hash-unique frames. Frame 1 on iPhone is live gameplay of Crossing 2 midway with the live mark, link, par and tap HUD plus the coral overfull-island cue; frame 1 on iPad is live gameplay of Crossing 16 midway on a 6x6 chart. Contact sheets `docs/contact_store_iphone.png` and `docs/contact_store_ipad.png` inspected with no clipping or overlap.
- Web: `index.html`, `privacy.html`, `support.html` are static English ASCII pages with no script and no external URL; 12 gallery JPEGs in `web/shots/shot-01..12.jpg` at 360x640; `docs/web_facts.json` generated from `data/levels.json` and checked against source facts (Crossing 1 hint `ROW 1 COL 1: ADD A LINE RIGHT.`, Crossing 90 hint `ROW 2 COL 1: ADD A LINE RIGHT.`, opening daily hint `ROW 1 COL 1: ADD A LINE RIGHT.`, closing daily hint `ROW 2 COL 6: ADD A LINE RIGHT.`).
- Metadata: `docs/APP_STORE_METADATA_DRAFT.md` with identity, 153-char promotional text, description including "No guessing", 93-char keywords, planned URLs, privacy posture, final 3,984-char Guideline 2.1 review notes with a `9. Review recording` section and screenshot inventory.
- Config: `export_presets.cfg` (iOS, bundle `com.lixing.compileerrorstidechain`, team `98KA35Y747`, minimum iOS 16.0, targeted device family 0, project-only export, launch color matching harbor ink); `.github/workflows/ci.yml` (`tidechain-ci`, artifact `tidechain-shots`) invokes every tool it calls and checks icon, fonts, preset and ASCII guards.
- Checks: `python tools/check_pages.py` printed `PAGES PASS: 3 pages, 12 gallery shots, ASCII guard, icon, 14 store frames, 42 captures (std/tall/wide), export preset, docs`. Shared quality gate printed `SUMMARY fails=0 warns=0`; saved report `docs/quality_gate.json`.
- Not yet done at M2: GitHub repository and remote CI, published Pages, review recording, App Store Connect app record, metadata and privacy questionnaire, build archive and upload, submission. No build or upload has been attempted at M2 close.

## M3 release progress

- Repository and Pages: `lm203688/tidechain` release code commit `11cf279777e291f094e310d86f582def7da4ff85` (this M3 progress documentation is a follow-up commit); Pages at `https://lm203688.github.io/tidechain/`; index, privacy and support pages HTTP 200; remote `tidechain-ci` run `53031213753` success; Pages run `53031207788` success.
- Review recording: `review-recording/tidechain-1.0-review-recording.mp4`, 121.1 s, 720x1280, 20 fps, silent H.264, 1,551,107 bytes, MD5 `57930474068ab10ce74d7564970ba0fc`. Xvfb capture run `53035610650` success, artifact `18359206695`. Driver log: first-run coach; Crossing 1 single/double lines, crossing refusal, overfull warning, UNDO, HINT, clean par solve TRUE CHAIN at 10 taps; Crossing 2, Crossing 16 (6x6) and Crossing 46 (7x7) solved; Crossing Index; unlocked Press Note; HOW TO PLAY; daily chain; SETTINGS. Trimmed 3.9 s lead-in black; blackdetect on final reports no black segments. First capture run `53031370656` was discarded because the driver read a non-existent engine field and solved zero crossings.
- Bundle and archive: bundle ID `com.lixing.compileerrorstidechain` registered as ASC resource `H3YPW8F766`. Workflow `.github/workflows/tidechain-ios-archive.yml` uploaded to `lm203688/followdeck-ios`; dispatch run `53036427330` success with upload false: Xcode 27.3, SDK 27.3, archive success, exported signed IPA artifact `tidechain-ipa` (artifact `18358518458`, 28,009,848 bytes), bundle `com.lixing.compileerrorstidechain`, version 1.0 build 1, minimum iOS 16.0, arm64, Apple Distribution Xing Li (98KA35Y747), get-task-allow false. Upload step skipped by design because the ASC app record is not created yet.
- ASC blocker: dedicated Edge CDP profile on port 9223 is at `/login?targetUrl=%2Fapps&authResult=FAILED`, `/olympus/v1/session` returns 401. User skipped the manual login request. No ASC app record exists (`GET /v1/apps?filter[bundleId]=com.lixing.compileerrorstidechain` returns data empty), so App Apple ID is unassigned and no metadata, screenshots, pricing, privacy, availability, build upload or submission has been written.
- Prepared after app record exists: `setup.py` (metadata, categories, age rating, review detail, 14 screenshots, 2.99 price), `get_ids.py`, `attach_recording.py`, `submit.py`; final notes 3,984 ASCII chars including attachment name. Manual ASC web steps remain for app creation, Data Not Collected privacy publish, and availability excluding CHN.
- Submission: not submitted; no approval or launch is claimed.

## Next gates

- M3: create public repository `lm203688/tidechain`, push the project, enable Pages at `https://lm203688.github.io/tidechain/`, verify remote CI success and artifact `tidechain-shots`, and confirm index, privacy and support pages return HTTP 200.
- M3: record and attach the Guideline 2.1 review recording, then update the review-notes draft with actual attachment and recording details while keeping 3,500-3,999 ASCII characters and no pending text.
- M3: create the App Store Connect record, fill metadata, price USD 2.99, GAMES / GAMES_PUZZLE / GAMES_BOARD, 4+, copyright 2026 Xing Li, publish Data Not Collected, configure 174 of 175 territories with only CHN off, upload 14 screenshots, archive and upload Build 1 with Xcode 27 / iOS 27 SDK, bind to version 1.0, submit via reviewSubmissions and read back WAITING_FOR_REVIEW.
- While WAITING_FOR_REVIEW: freeze binary and metadata; notify only on a state change or page problem.
- On READY_FOR_SALE: notify the user with `https://apps.apple.com/app/id<APP_ID>`, back up source, 42 captures, 14 store frames, metadata, pages and releases to the TideChain folder under the existing Windows iOS game backup root as zip plus extracted tree excluding `.git`, `.godot`, build caches and all secrets/tokens/credentials, and update backup manifest and checksum JSON. Calibrate any retrospective only with real App Store Connect data.
- On rejection: read appStoreReviewDetail, submission items, messages and reviewer feedback, explain the cited issue in Chinese, fix and resubmit.

## Constraints

- English only across UI, comments, metadata and pages; ASCII only in guarded production files.
- Zero cost, offline, no ads, no in-app purchases, no accounts, no third-party SDK.
- Xcode 27 / iOS 27 SDK for new builds; Godot 4.8; iOS 16.0 deployment target.
- Never print or store tokens, cookies or private keys in any file, log or report.
