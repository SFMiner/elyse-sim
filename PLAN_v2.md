# Elyse sim: PLAN v2 (changes to PLAN_v1; phases 1b and 1c)

Approved already: Phase 1a (done, `docs/REUSE_AUDIT.md`), answers Q1-Q8. This file replaces only the sections named.

## Replaces PLAN §2 "Diagnosis protection" and §6 "Diagnosis hidden" (review fix 1)
"Diabetes" is a legitimate candidate card and comparison profile from 2.2, so strings are not tested for it. What stays hidden is the link between Elyse and a condition. Three tests (`tests/test_case.gd`), each run for every lesson id below 2.7 and at 2.7:
1. `PatientProfile.get_case_data()` returns an empty result before 2.7.
2. Before 2.7, every Elyse-bound view (home, anatomy, scale views) reads the **neutral (healthy) profile**. The test asks the router/view factory which profile each Elyse view got. Condition states render only in panels flagged `hypothetical = true` and carrying a text label "Hypothetical".
3. The rule-out grid and Elyse's membrane view refuse to open until lesson >= 2.7 **and** `GameState.diagnosis_committed` is set (committing is a recorded player action).
Known limit, recorded in README: `data/case_elyse.json` ships readable inside the `.pck`. Acceptable for this audience.

## New §2a: teacher control on the web (review fix 2; read from sims-site SPEC.md §5 "Class settings link")
Facts from the SPEC: the site has a form (`/games/<slug>/teachers`) that builds a link; the play page keeps only declared keys with valid values and puts them in the game iframe's `src` query. Setting kinds are `choice` (list of values; letters, digits, `_`, `-`, <=32 chars), `flag` and `number`. **No free text, no file upload.** Settings are in the URL, so anyone with the link can see them, and **anyone can edit the address**.
Proposal:
- Registry `settings` for Elyse: `lesson` (choice: `1_1` ... `3_5` plus `sandbox`), `mode` (choice: `student` default / `projection`), `ext` (flag: teacher extension layer: ATP, ribosomes, glycolysis), `hint` (choice: green/blue/purple). Defaults follow the "default-on settings must be `choice`, not `flag`" rule, so nothing default-on is a flag.
- The game reads them from its own URL on boot (Godot web: `JavaScriptBridge.eval("window.location.search")`; guarded to no-op on desktop/headless, with the same parse used by tests via an injected string). Unknown or invalid values fall back to the default. Default lesson is **1_2** (Meet Elyse), never `sandbox`.
- **No in-game control changes the lesson.** The teacher lesson selector in the GDD §9 is therefore the class-settings link, not a widget in the game. For desktop/dev builds only, a `ELYSE_LESSON` env var drives tests; it is compiled out of the web export (checked by test: the shipped scripts contain no such branch reachable on web).
- **Case overrides ("local JSON override") are dropped from the web build**: there is no way to get a file or text into the game. Teacher-configurable case data stays a desktop/editor feature (edit `data/case_elyse.json`) and is listed as a future registry `choice` (e.g. alternative case set) if the owner wants it.
- **Known limit (record in README and tell Sean):** because settings live in the URL, a student who edits `lesson=2_7` in the address bar can reach 2.7. The game cannot prevent that; the SPEC's own design says the same ("visible to whoever has the link"). Real enforcement needs the later per-class saved settings after slice 5. What we guarantee: nothing inside the game, no key combination, no save-file edit (saves are not used for lesson state) takes a student past the teacher's lesson.
- Open item for Sean: the registry entry itself is Sean's to add on the site side. I will write `docs/registry_settings.json` as a proposed block and not touch the site repo.

## Replaces PLAN §5 export/ignore bullets (review fix 3)
`.gitignore` (already committed minimal): `.godot/`, `build/`, `shots/`, `*.pdf`, `*Name clash*`, `*Edit conflict*`. **No `*.png` rule**: shipped art is committed with its `.import` files. Scratch screenshots go to `shots/` (contains a `.gdignore`, ignored by git). Export `exclude_filter`: `*.md`, `docs/*`, `shots/*`, `tests/*`, `*.pdf`. Not a security measure for names (the .pck UID cache keeps excluded names), so no private files live in the project.

## New Phase 1c, alongside 1b (review fix 4): model core and tuning
Deliverables: `scripts/model/` (`physiology_model.gd`, `condition_profile.gd`, `trial_runner.gd`, `range_band.gd`), `data/conditions.json`, `tests/test_model.gd` + `tests/run_tests.ps1` (headless, under `timeout`, checks pass-count == expected total).
Acceptance:
- Healthy range band built from about 20 seeds per measure; amino-acid band about 50-75 (so 54 reads "nearly the same"); glucose 19 reads "very different" against its band.
- §7a pattern tests: asthma vs anemia differ **only** on O2 per breath; diabetes vs pancreas injury differ **only** on amino acids; pancreas amino acids near 20; the example rows from the guide (healthy 44/37, 60/73, 274/265, 25; anemia 35/55/153/25; asthma 41/47/173/12; diabetes 20/63/247/25; pancreas 25/19/266/25) each fall into the pattern their profile should (judged by the "matches healthy?" rule, a band plus stated tolerance, not by equality).
- Elyse's case values (authored, per Q1) 19/54/273/25 evaluate as "glucose only differs" under the same rule, which the test uses.
- Determinism, bounds, and the first-below-band segment per condition (feeds the Phase 4 bottleneck view).
- Who: I write and tune; Haiku writes boilerplate tests only after I fix the test spec.
- No Node or scene code in 1c. No Phase 4 UI.

## Phase 1b acceptance additions (review fixes 5 and 6)
- **§5a guard (sub-agent briefs, every phase plan):** the only test control is one "Run standard test" button (+ "Run another trial"). Do **not** build a food queue, a 200-unit timer UI, activity/enzyme sliders, a Graph View, or the Modeling/Sorting Tools. The Amplify Sim owns those. Every Haiku/Sonnet brief for UI or Lab work repeats this sentence.
- **Keyboard-only 1.3 sort:** each evidence card has "Higher quality" / "Lower quality" buttons (and arrow-key reorder) in a defined focus order; no step requires a pointer drag. A test drives the sort with synthetic key/`pressed` events only and checks the final state and the "30 days" vs "1 day" order. Drag, if added, is an optional extra.
- Other 1b acceptance unchanged: editor scan clean, gating tests, the three diagnosis tests above, boot line `elyse: boot ok` in the browser, lean-template stub exported and loaded (Q3), keyboard reaches every control, Tab/Escape exits per SPEC §6.

## Replaces PLAN §3 test (c) (review fix 7)
The model has no visual step. Test (c) becomes: (i) views and modules only call `PhysiologyModel.snapshot()` and never write to it, enforced by the model exposing read-only copies and a test that mutating a snapshot leaves the model unchanged; (ii) the playback driver always advances the model by the same tick count regardless of the speed setting: a test runs the driver at 0.5x/1x/4x for the same simulated span and asserts an identical tick count and identical final snapshot.

## Phase order now
1a done -> **1b skeleton + 1c model (parallel)** -> 2 -> 3 -> 4 (wiring + bottleneck view, not first tuning) -> 5 -> 6 -> 7. Each phase plan goes to the reviewer before building.

## Additions to the risk list
- URL-borne lesson setting can be edited by a student (known limit above).
- Art/authorship statements unconfirmed for all reused art (audit point 3): Sean must confirm before art ships in the public repo.
- SimKit's clock vs the model's tick design: pick one owner of "time"; the model's integer ticks win, SimKit drives only Pause/transport.

---
# Art workstream (added after review; Sean's decision on Q4: "Redraw as vectors", using the VectorCraft MCP)

Runs alongside 1b and 1c; **nothing waits on it**. 1b uses placeholder shapes drawn in code; art swaps in after Sean signs off the pilot.

1. **Tooling.** `vectorcraft` MCP, headless. From KNOWLEDGE.md: transparent export = `document.exportSelection` with `background: "transparent"` (`document.export` ignores `selection`); live mode untested, so not used. Before drawing I read `Coding\vectorcraft_mcp\README.md` and its `corn.py` example. Agents use `doc_inspect` on single objects, never whole-document dumps.
2. **Style sheet first (`docs/STYLE.md`), then one pilot, then stop for Sean.** Sheet covers: palette (colour-blind-safe; checked by simulating deuteranopia/protanopia on the swatches and by a luminance-contrast check, not by eye), line weight and outline rule, molecule symbols (a distinct **shape plus a text label** per molecule, same shape everywhere; relative sizes per GDD §4a: water < O2 < CO2 < glucose < amino acid < protein < starch), oxygenation convention (dark red = less oxygenated, never blue; the key is labelled), and the "never colour alone" rule for condition overlays (pattern or icon plus label). **Pilot piece: the Elyse home illustration** (the patient view is the thing every phase hangs on) plus one molecule set. Rendered to PNG and sent to elyse-reviewer for Sean. **No bulk redraw until Sean approves.** The GDD §13 "Visual style" decision is his.
3. **Provenance.** Everything is redrawn from scratch. The old SVGs in the three sims' `art/source/` are reference for anatomy layout and path geometry only (Sean's projects). Nothing is traced from the "Flying Colors" task cards, and I do not use label placement from them; I will lay labels out from our own anatomy diagrams. `docs/ART_CREDITS.md` lists every asset's origin, author, licence status, and whether Sean has confirmed it ("unconfirmed" until he does). It records: `LICENSE` in the repo is **MIT, "Copyright (c) 2026 Sean Miner"**, created by GitHub, and that a code licence does not automatically cover the art (Sean's call). Comfortaa (used by the old circulation SVG): SIL Open Font License 1.1, copyright Johan Aakerlund / "The Comfortaa Project Authors", Reserved Font Name "Comfortaa" (verified by web search 2026-12-04, not from the font file itself). New art contains **no text in the artwork**; labels are drawn by Godot with its own font, so the font question doesn't arise for shipped assets.
4. **Pipeline.** Sources in `art/source/` (`.vectorcraft` plus `.svg`, with a `.gdignore` so Godot doesn't import them); runtime PNGs in `assets/`, committed with their `.import` files. **Choice: export PNG at 2x from VectorCraft; do not import the SVGs.** Reasons: Godot's SVG import rasterises at import time anyway (nothing stays vector at runtime), the importer's renderer may differ from VectorCraft on gradients and strokes, and a fixed PNG gives the identical look in editor, tests and the browser. 2x covers the 1180x500 frame at DPR 1.5 (about 1.5x needed). Open point to measure in the pilot: texture memory and `.pck` size on Chromebook-class devices; if heavy, drop large backgrounds to 1.5x. Animation paths and zoom anchors live in `data/anchors.json` and `data/paths.json`, separate from the artwork (GDD §9).
5. **Who.** Sonnet sub-agents draw, one asset per brief, each given `docs/STYLE.md` plus one reference file; Haiku does batch export and re-export from a fixed command list. Each brief names the files to read and forbids whole-document dumps. I review every asset against the style sheet before it is committed. Per-asset acceptance: matches style sheet, no text in artwork, passes the palette check, readable at 1180x500, source and PNG both present, credit line added.
6. **Order.** Style sheet -> pilot -> Sean's sign-off -> assets in the order the phases need them: Elyse + body overlays (1b/2), three anatomy modules and gates (2-3), tissue cells and mitochondrion (3, 6), condition overlays (4), repair states (6).

---
# Amendments folded in (after PLAN_v2 approval)
- **Test 3 corrected:** the rule-out grid and Lab Report release together: grid locked at lesson < 2.7, open at 2.7. Elyse's own membrane view stays locked until lesson >= 2.7 **and** `diagnosis_committed`.
- **"Matches healthy?" rule:** `value >= band_low * 0.85` (`match_tolerance_low` in `data/conditions.json`, not hard-coded). One-sided for "matches"; a separate `classify()` returns below / within / above (`above` when `value > band_high * 1.15`, `above_tolerance` in the JSON), so the athlete reads "higher" in Chapter 3. Test (a): guide rows (`tests/data/guide_rows.json`) against the FIXED guide band; test (b): model profiles against the model's own 20-seed band.
- **URL settings:** reuse SimKit `SkHost.query_string()` (it already reads `window.location.search`, has `query_override` for tests, and posts `sims:leave-game`). `javascript_eval` is not disabled in the lean profile (no such flag in `custom_adv*.py`); the stub test in 1b still confirms it in the browser.
- **`ELYSE_LESSON`:** guarded by `not OS.has_feature("web")`; a unit test checks it is ignored when a web flag is simulated. No "unreachable branch" test.
- **Known limit also covers `sandbox`:** a sandbox link, like `2_7`, reveals the case.
- **Time rule for any agent touching SimKit's transport bar:** the model's integer ticks own time; SimKit only drives Pause/transport and never changes how many ticks the model runs.
- **Art workstream** = the section above (sent to reviewer; no drawing before the style sheet + pilot are reviewed).
