# Compile Errors: The Tide Chain

Book 18 of Compile Errors: Volume II. A calm Hashiwokakero (Bridges) logic puzzle for iPhone and iPad, built with Godot 4.8.

Status: M3 complete and submitted for App Store review. App Apple ID 6854980646; version 1.0 (build 1) and submission 25eac6b8-aa20-4c56-bc05-dd9b31e1a204 are WAITING_FOR_REVIEW as of 2027-01-01T04:44:53.348Z. No approval or launch is claimed.

## M0 layout

- `docs/GDD.md` - design, formal rules, data schema, M0 verification record and milestones.
- `data/levels.json` - 90 campaign crossings + 366 daily puzzles (2027-01-01 through 2028-01-01), all unique.
- `tools/gen_levels.py` - deterministic generator (seeds 20270121 campaign, 20270122 daily).
- `tools/verify_levels.py` - independent verifier with naive brute-force cross-check.
- `scripts/engine.gd` - pure Hashiwokakero rules engine.
- `tests/test_rules.gd` - 102,592-assertion rule regression.

## M0 checks

```powershell
python tools/gen_levels.py
python tools/verify_levels.py
$godot = 'C:\Users\xing\ho-review\godot\win48\Godot_v4.8-stable_win64_console.exe'
& $godot --headless --path . --quit-after 300000 --script tests/test_rules.gd
```

Expected:

- `GEN OK: campaign 90, daily 366, total 456 unique`
- `VERIFY OK: campaign 90/90, daily 366/366, total 456, all unique`
- `RULE CHECKS: 102592 assertions, 0 failures` / `RULE TEST PASS`

## M1 layout and checks

- `scenes/Main.tscn`, `scripts/main.gd` - playable UI, input, save/load and synthesized audio.
- `scripts/capture_shots.gd` - deterministic 14-screen capture driver.
- `tests/smoke_ui.gd` - real-pointer UI smoke covering 90 campaign crossings, daily branches, settings/erase and three layouts.
- `shots/`, `shots_tall/`, `shots_wide/` - 14 captures each at 360x640, 360x780 and 480x640.
- `docs/contact_sheet.png`, `docs/contact_tall.png`, `docs/contact_wide.png` - inspected contact sheets.
- `tools/make_contact_sheet.py` - contact sheet builder.

```powershell
& $godot --headless --path . --quit-after 300000 --script tests/smoke_ui.gd
$env:TC_SHOT_DIR = Join-Path (Get-Location) 'shots'
$env:TC_SHOT_TAG = 'std'
& $godot --path . --resolution 360x640 --script scripts/capture_shots.gd
python tools/make_contact_sheet.py
```

Expected UI smoke: `UI CHECKS: 5578 assertions, 0 failures` / `UI TEST PASS`.

## M2 layout and checks

- `tools/make_icon.py` - opaque 1024x1024 RGB `assets/icon.png`, copied to `web/icon.png`.
- `tools/make_store_shots.py` - 8 iPhone 6.9-inch frames (1320x2868) and 6 iPad 13-inch frames (2064x2752) in `store/`.
- `tools/make_web_shots.py` - 12 gallery JPEGs (360x640) in `web/shots/`.
- `tools/make_web_facts.py` - `docs/web_facts.json` generated from `data/levels.json`.
- `index.html`, `privacy.html`, `support.html` - static English ASCII pages with no script and no external URL; fonts in `web/fonts/`.
- `docs/APP_STORE_METADATA_DRAFT.md` - identity, description, 153-char promotional text, 93-char keywords, planned URLs and final 3,984-char Guideline 2.1 review notes.
- `export_presets.cfg` - iOS preset, bundle `com.lixing.compileerrorstidechain`, team `98KA35Y747`, minimum iOS 16.0, project-only export.
- `.github/workflows/ci.yml` - `tidechain-ci`, capturing three tiers, regenerating store frames, web shots, facts and contact sheets, and running `tools/check_pages.py`.
- `RELEASE_STATUS.md` - current state, M0-M3 verification and remaining gates.

## M3 status

- Repo `https://github.com/lm203688/tidechain`; Pages `https://lm203688.github.io/tidechain/`; index, privacy and support pages HTTP 200; CI `tidechain-ci` and Pages runs success.
- Final review recording `review-recording/tidechain-1.0-review-recording.mp4`: 121.1 s, 720x1280, 20 fps, silent H.264, 1,551,107 bytes, MD5 `57930474068ab10ce74d7564970ba0fc`; driver log confirms all four clean par solves and every screen. Uploaded to ASC as attachment `799f17bd-7828-42a1-9be2-757de1c64111`, state COMPLETE; review notes 3,984 ASCII chars.
- ASC App Apple ID `6854980646`; bundle resource `H3YPW8F766`. Archive/upload run `53089588898` success with Xcode 27.3, iOS 27.3 SDK and upload true; Build 1 `405f77ab-dfab-485d-bcad-49fd0e1cd242` VALID, minOS 16.0, usesNonExemptEncryption false, bound to version 1.0.
- Store data: USD 2.99, GAMES/GAMES_PUZZLE/GAMES_BOARD, FOUR_PLUS, 14/14 screenshots COMPLETE, Data Not Collected published, 174 of 175 territories on with only CHN off. Submission `25eac6b8-aa20-4c56-bc05-dd9b31e1a204` submitted 2027-01-01T04:44:53.348Z; submission and version both WAITING_FOR_REVIEW; binary and metadata frozen for review. No approval or launch is claimed.

```powershell
python tools/make_icon.py
python tools/make_store_shots.py
python tools/make_web_shots.py
python tools/make_contact_sheet.py
python tools/make_web_facts.py
python tools/check_pages.py
python C:\Users\xing\AppData\Local\Doubao\User Data\Default\.doubao\agent_mode\workspace\.user_skills\apple-appstore-release-ops\scripts\godot_quality_gate.py .
```

Expected:

- `PAGES PASS: 3 pages, 12 gallery shots, ASCII guard, icon, 14 store frames, 42 captures (std/tall/wide), export preset, docs`
- `SUMMARY fails=0 warns=0` for the shared quality gate (report saved in `docs/quality_gate.json`).
