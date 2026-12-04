# Reuse audit (Phase 1a)

Method and limits: three Haiku agents read each Journey sim read-only (README, CLAUDE.md, the engine/system scripts, greps of `main.gd`; **neither `main.gd` was read in full**). I ran the port check myself. Cell Designer and SimKit got only a desk check (file lists, README, CREDITS). Nothing was run in an interactive editor or a browser. Findings cite file:line from the agents' reports and were not independently re-verified.

Port check (condition A): each sim was copied (without `.godot`) to a scratch folder outside the project, then opened with `Godot_v4.7.2 --headless --editor --quit-after 250`. The original folders were not opened or written. Result for all three: exit 0, **0** lines matching `SCRIPT ERROR|Parse Error|not found`. This shows they parse and import on 4.7.2. It does not show they run correctly: no scene was played. The agents' list of APIs to re-test is below.

| | Baby Carrot (`dogestive-sim`) | Breath (`respiration-sim`) | Red Blood Cell (`circulation-sim`) |
|---|---|---|---|
| Godot | 4.5, GL Compat | 4.5, GL Compat | 4.5, GL Compat |
| Port check | clean | clean | clean |
| Explore needs drag? (B) | No: buttons, slider, keys (Space, Right/N, R, M) | No: same | No: same, plus F11 |
| Quiz drag-only? | No, tap/Enter path exists in both parts | No, tap paths in all 3 parts (untested during a real drag) | No, tap path exists |
| Reusable without `main.gd`? | `SimSystem`, `SimToken`, `MapView`, `DigestiveSystem`, `FoodToken` are UI-independent. The movement loop (`_begin_move/_advance/_cross_border/_arrive`, main.gd:630-712) and `on_arrive` busy-wait must be reimplemented | `MapView`, layers, `GasCloud`, `AirPuffToken` can be driven by a host: `set_breath`, `start_inhale`, `advance`. Breath timing and step rules live in main.gd. `GasCloud` and `AirPuffToken` are tied to `RespiratorySystem` constants; main.gd types `RespiratorySystem` and `GasCloud` directly | `CirculationData` (pure static), `CirculationMap` (needs to be in the tree), `BloodCell`. Step timing (main.gd:533-542), arrival (:544-561) and O2 mapping (:508-510) must be reimplemented. No molecules at all, only one cell whose fill follows O2 |
| Verdict | adapter (host supplies the movement loop) | adapter (largest; gas particles are the thing Elyse needs) | adapter (small and clean, but molecules and plasma transport are new) |
| Art | PNG runtime; SVG sources in `art/source/` (background, carrot 1-6) | PNG layers (airway, base, diaphragm, labels, lungs); SVG source `art/source/respiratory-system.svg` | PNG background; SVG source `art/source/circulatory-path.svg` (uses the Comfortaa font, licence not stated) |
| Art origin/licence (C) | **not stated** | **not stated**; labels follow a published task-card set (page 3 of "Flying Colors" Respiratory System cards), so check that nothing was traced from it | **not stated** |
| 4.7 re-test list | six-argument `draw_circle` (food_token.gd:113), typed `Array[Texture2D]` preload, `gui_is_dragging` guards | `draw_circle` with width/antialias (gas_cloud.gd:251), `draw_set_transform_matrix`, `DisplayServer.window_set_mode` (web fullscreen needs a gesture) | `Control.FOCUS_ALL`, typed static `Array[PackedVector2Array]` (circulation_data.gd:105), `gui_is_dragging`, `ImageTexture.create_from_image` |

Findings that change the plan:
1. **Editable SVG sources exist for all three** (answers Q4 partly): backgrounds and layers can be re-rendered at higher resolution for 1180x500 and DPR 1.5. Whether to redraw for a single visual style stays Sean's call.
2. **Condition B is clear:** no Explore mode needs drag, and the quizzes all have tap paths. So Explore only (Q2) loses nothing and needs no new click path. Quiz code is dropped.
3. **No art licence or credit text exists anywhere in the three Journey sims.** The art is probably Sean's, but that is not recorded. Sean must confirm author and licence before we ship or publish (the repo is public on GitHub). Same for Cell Designer, whose CREDITS.md says "Sean to confirm"; SimKit's licence is "not set".
4. The engine's own claim that it only uses `SimSystem`/`SimToken` is false for Breath (typed `RespiratorySystem`, `GasCloud`). Do not assume a generic host interface; write one adapter per module and keep each module's own classes.
5. The carrot and breath sims share a copy of `engine/`, and the two copies differ (SimSystem is 131 vs 154 lines). Take them one at a time, do not merge.
6. Cell Designer (4.7.2): `molecule_visuals.gd` (326 lines, `MoleculeVisuals`) spawns and draws particles from a model; `cell_view.gd` and `organelle.gd` draw the cell. Candidates for the three-cell and mitochondrion views, but it models ATP and organelle division, so only the drawing is reused, never its text. Not read beyond headers.
7. SimKit 0.5.0 (4.7): use `core/` (session, clock, a11y, focus ring, host, view scaler, theme), `ui/` (shell, transport bar), `viz/` (gauge, line graph), `deploy/` (export_web.sh, shell.html, web_smoke.js). Its `SkClock` and `SkSession` may overlap with the model's tick design; to be checked in Phase 1b.

Not yet checked (carry into 1b): `main.gd` bodies, the runtime behaviour of each module on 4.7.2 (play each in a windowed scratch copy), the Sims-site `SPEC.md` (needed for fix 2), and the 4.7.2 adv lean template's coverage of the draw calls above.
