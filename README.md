# Elyse: Inside the Human Body

Godot 4.7.2 web sim for the Amplify Metabolism unit. Design: `Elyse_GDD_v0.2.md`. Plan: `PLAN_v1.md`, `PLAN_v2.md`.

## Feature checklist
- [x] 1a Reuse audit (`docs/REUSE_AUDIT.md`)
- [x] 1b Patient shell: case file with Evidence Board, Journal and Lab Report tabs
- [x] 1b Lesson gating by lesson id (`data/lessons.json`), cumulative features
- [x] 1b Diagnosis hidden until Lesson 2.7 (PatientProfile; tests in `tests/test_case.gd`)
- [x] 1b Evidence sort for Lesson 1.3 by Higher/Lower buttons (keyboard only, no dragging)
- [x] 1b Journal: 30 generated day-tiles against the healthy-teen band
- [x] 1b Dr. Walker messages released at 2.2, 2.7, 3.4 (`data/messages.json`)
- [x] 1b Class settings from the page address (`lesson`, `mode`, `ext`, `hint`)
- [x] 1b Escape / Tab past the end leaves the game (SimKit `SkHost.leave_game`)
- [x] 1b Web export on the 4.7.2 adv lean template and browser smoke test
- [x] 1c PhysiologyModel, condition profiles, seeded trials, range bands, playback driver (`tests/test_model.gd`)
- [x] Art: placeholders in `assets/placeholder/`, `ArtLib`, release check, `docs/STYLE.md`, `ORGAN_ART_SPEC.md`, `ART_CREDITS.md`
- [ ] Art: Elyse home-illustration pilot and molecule set (VectorCraft)
- [ ] Phase 2: import three anatomy modules, tissue gates, tissue cells
- [ ] Phase 3: Lab Report release, rule-out grid, bottleneck view, guess-the-profile
- [ ] Phase 4: Chapter 3 (Rest/Jog, mitochondrion, protein repair, athlete profile)

## Tests
- `pwsh tests/run_tests.ps1` runs every `tests/test_*.gd` headless.
- `bash tests/web/run_web_smoke.sh` exports, serves and drives the build in Chrome (needs Playwright; see the script).

## Known limits
- A student can edit the page address (`lesson=2_7`) to skip ahead. That is fine by design.
- `data/case_elyse.json` ships readable inside the `.pck`.
- Organ art under `assets/placeholder/` (when added) is a placeholder and must not ship to students.
