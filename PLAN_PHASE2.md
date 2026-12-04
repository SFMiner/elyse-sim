# Elyse sim: PLAN Phase 2 (module import: three anatomy modules, tissue gates, three tissue cells)

Status: for review, nothing built yet. Builds on PLAN_v1/v2, `docs/REUSE_AUDIT.md`, GDD §4, §5, §9, §11 steps 3 and 4.

## 0. Evidence gathered while writing this plan
Lean-template probe (a throwaway project exported with the 4.7.2 adv template, run in Chrome via Playwright; the probe code and result are in the scratchpad, not the repo):
- **Works:** six-argument `draw_circle(pos, r, color, filled, width, antialiased)`, `draw_set_transform_matrix`, `draw_texture`, `draw_polyline` with antialiasing, `ImageTexture.create_from_image`, `Transform2D(rotation, position)`.
- **Missing in this template (parse errors in the browser):** static `Image.create(...)`, `RegEx`, `Color8`. All three Journey sims call `Image.create(s, s, false, Image.FORMAT_RGBA8)` (dogestive `main.gd:195`, respiration `main.gd:244`, circulation `main.gd:149`; they build a checkbox icon). **Fix on import: `Image.create_empty(...)`**, which the probe confirmed works. No `RegEx` or `Color8` in the three sims' scripts (grep).
- Not probed: `DisplayServer.window_set_mode` (fullscreen toggle, respiration and circulation `main.gd`): SimKit has `SkHost.toggle_fullscreen`, so we drop their own copy.
- A permanent version of the probe goes into the smoke test: a boot-time `ImportProbe` scene is not needed; the imported modules themselves are the test, because the smoke test already fails on any console SCRIPT ERROR.

## 1. Import approach: adapters, not copies of `main.gd`
Each Journey sim's `main.gd` (1200 to 1300 lines for the two engine sims) owns its own movement loop, UI, quiz and theme. We do **not** import `main.gd`. We import the drawing and geometry classes and write one thin adapter per module.

| Module | Import (copy, retype, no behaviour change) | Leave behind |
|---|---|---|
| Digestive (dogestive-sim) | `digestive_system.gd` (organ/station/segment geometry), `food_token.gd` drawing, `map_view.gd`, `sim_system.gd` base | `main.gd`, quiz, station cards, drag boxes (`box_target`, `map_drop_area`, `station_card`) |
| Respiratory (respiration-sim) | `respiratory_system.gd` (layer transforms, breath), `gas_cloud.gd`, `air_puff_token.gd`, `map_view.gd`, `sim_system.gd` | same list |
| Circulatory (circulation-sim) | `circulation_data.gd` (path, o2 colours), `circulation_map.gd`, `blood_cell.gd` | `main.gd`, drop areas, cards |

- Files land in `scripts/modules/<digestive|respiratory|circulatory>/`, each class renamed with a module prefix to avoid the duplicate `class_name` trap (`DigestiveSystem` and `RespiratorySystem` are already unique). `MapView` and `SimSystem` exist in both engine sims and the files differ (checked with diff), so each module gets its own renamed copy: `DigestiveMapView`, `RespiratoryMapView`, `DigestiveSimSystem`, `RespiratorySimSystem`.
- **No dragging.** Explore needs no drag in any of the three (audit); quiz drag is left behind with `main.gd`.
- Art: the modules draw the placeholder organ art through `ArtLib` (`assets/placeholder/organs/`). They never reference placeholder paths directly (the release test enforces it).
- Provenance: the code is Sean's; each imported file gets a header comment naming its source repo.

## 2. Adapter interface
One base class, `ModuleAdapter extends Control` (GDD §10), in `scripts/modules/module_adapter.gd`:

```
signal zoom_requested(target: String)          # "villus", "alveolus", "tissue_cell" ... resolved by Router
func bind_snapshot(snap: Dictionary) -> void   # model state to draw; must not mutate it
func set_view_options(opts: Dictionary) -> void # overlays, labels, hint tier, projection, reduced motion
func anchor(name: String) -> Vector2           # from data/anchors.json (zoom targets, gate positions)
func path(name: String) -> PackedVector2Array  # from data/paths.json (molecule routes)
func focus_targets() -> Array[Control]         # keyboard order for the module's clickable regions
```

**Contract:** the adapter owns only drawing and the per-frame interpolation of what it shows. It never owns time or quantities. A `Journey` module's own movement loop is replaced by a function of the snapshot.

### Snapshot keys each adapter reads (from `PhysiologyModel.snapshot()`)
`snapshot` = `{profile, seed, tick, ticks_total, done, measures: {glucose_cells, aa_cells, o2_cells, o2_breath}, stages: {glucose|aa: {digestion, delivery, cells}, o2: {airway, carried, cells}}, plasma_glucose, plasma_aa, waste_starch, waste_protein}`; deep-copied per call. `stages.o2.airway` is O2 taken in per breath (not a geometry value), and `waste_starch` / `waste_protein` are 0 until `done` is true, so the waste view shows only at the end of a run.

| Adapter | Reads | Draws |
|---|---|---|
| `DigestiveAdapter` | `stages.glucose.digestion`, `stages.aa.digestion`, `waste_starch`, `waste_protein` (enzyme dimming; waste at the colon once `done`) | food breaking down along `path("gut")`; starch and protein passing to waste when the pancreas profile is active |
| `RespiratoryAdapter` | `measures.o2_breath`, `stages.o2.airway`, `stages.o2.carried`, `tick`, `ticks_total` | breath phase from `tick / (ticks_total / 14)` (14 breaths per standard test); airway narrowing shown from `o2_breath` against the healthy 25 via `layer_transform` |
| `CirculatoryAdapter` | `stages.*.delivery`, `stages.o2.carried`, `plasma_glucose`, `plasma_aa` | blood cells along the loop, colour from `o2_to_color`; glucose piles in plasma for the diabetes profile |

Counts become particle numbers by a fixed scale in the adapter (`particles = round(value * scale)`), never by drawing a random number: the adapters use no RNG, so the same snapshot always draws the same frame (needed for tests and for projection).

### Time
The model's integer ticks own time (PLAN_v2). The adapters get a snapshot and an interpolation factor `alpha` in [0,1) from `PlaybackDriver`; they never advance the model. SimKit's transport bar drives Pause and playback speed only (`PlaybackDriver.speed_pct`). The sub-agent briefs repeat this.

## 3. Tissue gates (Lesson 2.1) and three tissue cells (GDD §4a, §4b)
New, code-drawn (no Journey source): `TissueGateView` (villus, alveolus, membrane "what fits?" gate with the size ladder from `STYLE.md`) and `TissueCellView` (three cells with different demands, drawn from Sean's cell-designer `molecule_visuals.gd` and `cell_view.gd`, drawing code only; no ATP or division logic). Molecule art from `assets/molecules/` once Sean approves the style; until then, code-drawn shapes from the same table in `STYLE.md`.
- Membrane view for Elyse (diabetes gate locked, glucose piling up) stays behind `PatientProfile.can_show_membrane_view` (lesson ≥ 2.7 and committed).
- §5a guard repeated for every brief: only "Run standard test" and "Run another trial"; no food queue, timer UI, sliders, Graph View or Modeling/Sorting Tools.

## 4. Carried-over checks (must happen before the import is accepted)
1. **Play each Journey module windowed on 4.7.2** (the audit only ran the headless editor scan on scratch copies): launch each with `--path`, a screenshot gate run windowed (`<MODULE>_SHOT`-style env var set by me in the scratch copy only), and a person-readable frame for each. Record any runtime error, not only parse errors. Result goes to `docs/REUSE_AUDIT.md` addendum.
2. **Lean-template coverage:** done above for the draw calls named; remaining item is that the imported code introduces no other missing API. Method: after each module is imported, the browser smoke test boots a "module gallery" debug scene that instantiates every adapter once with a canned snapshot and fails on any SCRIPT ERROR. Missing APIs show as parse errors there (that is how the probe found `Image.create`).
3. The `Image.create` to `Image.create_empty` change is the only known edit to Sean's code; anything else I change is listed in a `docs/IMPORT_NOTES.md` as it happens.

## 5. Tests
- `tests/test_adapters.gd`: for each adapter, `bind_snapshot` with a canned healthy snapshot and a canned diabetes snapshot; assert no mutation of the snapshot (deep-equal before and after), deterministic draw data (same snapshot gives same particle list), and that the particle counts move the right way (diabetes: more plasma glucose on the circulatory view, fewer glucose particles at the cells; pancreas: waste at the colon; asthma: fewer O2 particles carried).
- `tests/test_gates.gd`: the membrane "what fits?" gate accepts exactly water, O2, CO2, glucose, amino acid on the right terms per `STYLE.md` and rejects protein and starch; the ladder order matches the size table; all gate buttons are keyboard-reachable; Elyse's locked-gate view is refused before commit.
- Browser: module gallery boot (no console error), Escape still sends one leave message from inside a module, Tab order passes through each module's `focus_targets()`.
- All tests print an expected total and fail on mismatch.

## 6. Order and acceptance
1. Play the three Journey modules windowed (§4.1) and record results. 2. Import digestive, then respiratory, then circulatory, each with its adapter, the `Image.create_empty` fix, the headless editor scan, and its slice of `test_adapters.gd`. 3. Module gallery in the smoke test. 4. Tissue gates and tissue cells. 5. Router wiring from the case file (zoom from an Elyse body view into each module and back; breadcrumb).
**Acceptance for Phase 2:** editor scan clean, all tests at their expected totals, release check still 0 placeholders in the Web Release pack, browser smoke test passes with each module visible, `docs/REUSE_AUDIT.md` addendum and `docs/IMPORT_NOTES.md` written. That is the milestone: commit and push, then tell the reviewer.

## 7. Sub-agent use
Haiku: mechanical copy-and-rename of the imported files with the `class_name` check (narrow brief, one module per run, under 100k context). Sonnet: each adapter and the two new views, one per brief. Every brief carries: tabs and type hints, no autoload names in `--script` tests, the §5a guard, the time rule (model ticks own time), and "do not edit imported drawing code beyond the listed fixes". No agent gets the whole GDD or the curriculum PDFs. I review each result myself before it is kept.

## 8. Risks
- `main.gd` bodies were not read in the audit beyond type usage; the Breath sim's `main.gd` types `RespiratorySystem` and `GasCloud` directly, so adapters may need small accessors added to those classes (listed in `IMPORT_NOTES.md`).
- The modules' art is traced from New Visions material; the placeholder rule applies until Sean's finals replace it.
- Draw cost of three modules plus particles in a 1180x500 web frame: measure particle counts against frame time in Chrome at the end of step 2; cap particles in the adapter if needed (the cap is a constant, not a random choice).

---
# Review changes folded in (reviewer, after Phase 2 review)
1. **Hidden randomness in imported classes.** Found with grep: `_rng.randomize()` in dogestive `food_token.gd:44`, respiration `gas_cloud.gd:42` and respiration `air_puff_token.gd:19`; they then draw dot positions, delays, wobble, radius and cell picks from `_rng`. Circulatory files (`blood_cell.gd`, `circulation_data.gd`, `circulation_map.gd`) have no randomness; the `shuffle()` calls in the three `main.gd` files are quiz order and stay behind. **Edit to Sean's code:** replace each `randomize()` with a `seed_rng(seed_value: int)` that sets `_rng.seed`; the adapter calls it with `snapshot.seed XOR MODULE_CONSTANT` (a fixed per-module constant, one per class). Recorded in `docs/IMPORT_NOTES.md`. Test: same snapshot twice gives identical particle lists.
2. **Anemia vs asthma must look different.** `PhysiologyModel.snapshot()` gains `rbc_factor` (from the profile: anemia 0.57, athlete 1.3, others 1.0) and `o2_per_cell` (carried O2 per red blood cell, so asthma shows normal count with less on each, anemia fewer cells fully loaded, athlete more cells fully loaded). `CirculatoryAdapter` draws `round(BASE_RBC * rbc_factor)` cells, each coloured from its O2 fraction. `test_adapters.gd` gains healthy, anemia, asthma and athlete cases, asserting: anemia cell count < healthy = asthma < athlete; anemia per-cell O2 ≈ healthy; asthma per-cell O2 < healthy. This is a model change, so the 212 model tests get new checks and a new expected total.
3. **Diagnosis hiding inside the modules.** Rule: any zoom from an Elyse-bound body view into a module or tissue view passes `PatientProfile.view_profile()`'s snapshot, i.e. the neutral healthy snapshot, until release (see PLAN_PHASE1D for the release rule). Condition snapshots are drawn only in views flagged `hypothetical`, which show a visible "Hypothetical" label. Router test: from an Elyse-bound entry, before release, every resolved target gets a snapshot whose `profile` is `healthy`; a hypothetical entry shows the label and the chosen profile.
4. **`Image.create`.** It sits in each sim's `main.gd` (checkbox icons) and `main.gd` is not imported, so no change is expected. Rule: fix only what an imported file actually contains; `IMPORT_NOTES.md` states this and lists the import-time grep that confirmed it (the module gallery in the browser smoke test is the real check).
5. **"14 breaths per standard test"** is a display constant in the respiratory adapter (`DISPLAY_BREATHS`), not a model value. The model's `breaths` config stays; the adapter does not read it as truth for anything but drawing.
