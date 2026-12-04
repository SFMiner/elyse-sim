# Elyse sim: PLAN Phase 3 (evidence tools: comparison, bottleneck view, guess-the-profile, Lab Report and rule-out grid)

Status: for review, nothing built yet. Builds on PLAN_v1/v2, PLAN_PHASE2, GDD §4, §7a, §8 (lessons 2.3 to 2.7), §10, §11 step 5 and 6.
Phase 2 (`afdf082`) is accepted. This plan folds in the reviewer's rulings on the three open items.

## 0. What already exists (so we reuse it)
- `TrialRunner`: `run_standard_test`, `build_healthy_bands`, `mismatches`, `first_below_segments`; `RangeBand` (one-sided "matches healthy" at 0.85 of the band low, "above" at 1.15 of the high). Tested in `tests/test_model.gd` (218).
- `PatientProfile.lab_report / view_profile / commit_diagnosis`, `CaseGate`, `ProgressStore` (`mark_compare_run`, `mark_condition_opened`), `LabReportView` (stub text only), `ZoomNav`, the adapters' `hypothetical` view option and "Hypothetical" label.
- Snapshot already carries `measures` (4 lab measures) and `stages` (per-molecule pathway counts).
- Lesson features already named in `data/lessons.json`: 2.3 `condition_overlays`, `bottleneck_view`; 2.4 `standard_test`, `range_band`, `zoom_number`; 2.6 `guess_profile`, `hint_tiers`; 2.7 `lab_report`, `rule_out_grid`, `commit_diagnosis`.

## 1. Rules carried over (unchanged)
- §5a guard: the only run buttons are "Run standard test" and "Run another trial". No food queue, timer UI, sliders, Graph View, Modeling or Sorting tools.
- The model owns time; views take a snapshot. Seeded RNG only, no `randomize()`.
- C3: Elyse-bound views draw the neutral healthy profile until the diagnosis is committed. Condition profiles are drawn only in views flagged hypothetical, labelled "Hypothetical".
- Neutral wording before 2.7: no condition name appears next to Elyse's numbers; the diagnosis safeguard (CaseGate + ProgressStore) is not weakened.
- No dragging; 44 px targets; keyboard order; label-overlap check at 1180x500 and at the 360 px Body-tab frame for every new slice.
- Blood is red, never blue or purple. Reserved molecule colours stay as in `docs/STYLE.md`.
- Every test prints "(expected total N)" and fails on mismatch. Tabs, type hints, `class_name`.

## 2. Steps (each ends with: tests at expected totals, editor scan 0, browser smoke, commit, push, report to reviewer)

### Step 1: carried-over fixes (small, first)
1. **Respiratory dotted outline**: draw the STYLE.md dotted outline whenever the overlay is shown, as the non-colour cue.
   Test: outline drawn iff overlay shown (draw-data flag from `RespiratoryAdapter.draw_data()`), for both overlay states and at both frame heights.
2. **Membrane gate stage caption** ("Cell membrane opening") moved off the wall; extend the existing label check in `test_gates.gd` to cover it.
3. **`o2_breath` band note (reviewer)**: add a model test that every profile with `airway > 1.0` (none today) or any profile at all is classified against `above_tolerance`; concretely, test that a hypothetical profile with `airway` 1.3 gives `o2_breath` class "above" and still "matches healthy". Records in a code comment that the healthy `o2_breath` band is 25.0 to 25.0 on purpose (fixed healthy breathing).

### Step 2: EvidencePanel and the Lesson 2.4 comparison view ("Run standard test")
- New `EvidencePanel` (scripts/ui/evidence_panel.gd): shows the four measures as bars with the healthy band drawn behind each, and a column per tested profile.
  - Buttons: **Run standard test** (pick a profile from the four possible-condition cards plus Healthy; condition names allowed here, they are hypothetical profiles, labelled "Hypothetical") and **Run another trial** (next seed, same profile). Nothing else.
  - Trial seeds come from `band_seed_start`-independent fixed list so a run is reproducible; "another trial" advances the list.
  - Each number is a button (`zoom_number`, 44 px): activating it routes through `ZoomNav` to the pathway segment (Step 3 supplies the segment; before Step 3 it zooms to the module).
  - Colour is never the only cue: each measure is tagged "matches healthy" / "below healthy" / "above healthy" in words.
- Home: a new "Compare" section in the Body tab (unlocked by `standard_test`), so the tab count stays four.
- **Earned progress through the real view (reviewer's requirement):** `mark_compare_run(profile)` is called by the view when a finished standard test is shown. A test in `tests/test_gates.gd` (or a new `tests/test_compare.gd`) instantiates the real `EvidencePanel`, presses the real buttons for each of the four profiles, and asserts `ProgressStore.is_complete()` becomes true only after all four plus sort and cards. Step 2 is not done until this passes through the real view, not a stub. The README 1d follow-up is ticked then.
- Tests: bar layout, band drawing, word tags, runs reproducible by seed, "another trial" changes the seed, no extra buttons exist (§5a guard test walking the tree), keyboard order, label overlap.

### Step 3: Bottleneck view (Lessons 2.3 and 2.4)
- In comparison mode, colour the first pathway segment per molecule where `first_below_segments` reports below-band (data already exists); segment colour plus a text tag and an outline (non-colour cue).
- Overlays (2.3 `condition_overlays`): hypothetical-only views show the profile's overlay (narrowed airway, fewer RBCs, locked gates with glucose piling up, dimmed enzymes). Adapters already take `hypothetical`; this step adds the per-profile overlay draw data and the bottleneck marking to each adapter's `draw_data()`.
- Clicking a Lab Report-style number in the comparison view zooms to that segment (e.g. "O2 per breath: low" opens the narrowed airway), via ZoomNav.
- Tests: for each of the four profiles the first-below segment matches the GDD pattern (asthma: airway; anemia: carried; diabetes: cells for glucose; pancreas: digestion for amino acids), draw data marks exactly that segment, nothing is marked for healthy, and no bottleneck marking ever appears in an Elyse-bound (non-hypothetical) view.

### Step 4: Guess the profile (Lesson 2.6, hint tiers)
- A hidden profile is picked from a fixed seed list per tier, never from the clock. The player sees only its evidence (the comparison panel for the unlabelled profile) and names it from a list of profiles.
- Tiers: Green (follow the pathway: bottleneck marking available), Blue (breakdown and delivery: stage counts only), Purple (novel cases: includes slow circulation and athlete). Tier comes from the `hint` class setting.
- Button set: pick a profile, Check. No timer, no score ladder. Wrong answer gives a neutral nudge ("compare the measure that differs"), not the answer.
- Elyse is never a guess-the-profile subject, and this view uses hypothetical profiles only.
- Tests: each tier's reachable profiles, determinism, no Elyse data reachable, hint tiers restrict what is shown, keyboard flow.

### Step 5: Lab Report release, rule-out grid and commit (Lesson 2.7)
- `LabReportView` replaces the stub: when `CaseGate` is open, show Elyse's four numbers (19 / 54 / 273 / 25) beside the healthy bands, with the "very different / nearly the same / same" reading derived from `RangeBand`, not hard-coded text.
- **Rule-out grid**: 4 conditions x 4 measures, each cell "matches healthy?" from the condition's own seeded standard test against Elyse's value; the grid rules conditions out by which measures match healthy for Elyse, not by naming the answer.
  - Tuning constraint kept: Elyse's amino-acid value 54 must count as matching healthy (band about 50 to 75), and the pancreas profile must stay near 20. Test pins both.
- "Commit to a diagnosis" (`commit_diagnosis`) via four plain buttons; after commit, Elyse-bound views switch to the diabetes profile (`view_profile`) and the membrane view with piled-up glucose unlocks. Written argument stays in class: no text entry.
- Locked states keep the neutral steps list; a wrong or missing code still gives the identical locked message.
- Tests: grid matches the GDD table for all four conditions; gate matrix still 106 (extended, new expected total); no condition name leaks before the gate opens (scan of the scene text before 2.7); after commit the C3 rule flips only in the Elyse-bound views; Dr. Walker 2.7 message opens the Lab Report.

## 3. Test and release checks (every step)
`tests/run_tests.ps1`, editor scan, `bash tests/web/run_web_smoke.sh` (extended to open the Compare section and, with `lesson=2_7`, `release=` fixture and projection, the Lab Report), "Web Release" pack check (`release_check.py`, 0 placeholder paths, 0 code hits). Screenshots at 1180x500 and the 360 px Body frame for each new slice, labels checked for overlap.

## 4. Order and risk
1 -> 2 -> 3 -> 4 -> 5. Step 2 before 3 so the click-to-zoom number exists before it has a segment target. Step 5 last because it depends on the grid's profile runs from Step 2.
Risks: bar and band layout at 360 px (mitigate with the per-slice overlap test); tuning drift if condition parameters change (the tuning tests pin the GDD tables); hidden-profile picking must stay seeded.

## 5. Out of scope for Phase 3
Chapter 3 (Rest/Jog, mitochondrion, protein repair, athlete puzzle) is Phase 4. Chapter 4 stays optional.

## 6. Questions for the reviewer
1. Step 1.3: is the "above" test on a synthetic airway 1.3 profile enough, or do you want a real profile that raises breath?
2. Step 2: is a "Compare" section inside the Body tab acceptable, or do you want a fifth tab?
3. Step 4: confirm Purple may include the comparison-only profiles (slow circulation, athlete) in guess-the-profile.

## 7. Reviewer approval and changes (folded in, supersede the text above where they differ)
Approved 8c47291 with these answers and changes.
- **Q1:** a synthetic airway-1.3 profile is enough; it lives in the test file only, never in `data/conditions.json`.
- **Q2:** Compare stays inside the Body tab only if the Step 2 overlap and label checks pass at the 360 px frame (number buttons at least 44 px, word tags not cut off). Otherwise it becomes a fifth tab and the reviewer is told. The test decides.
- **Q3:** Purple may include slow circulation. Athlete is reachable only at lesson 3_4 or later, or the sandbox (the 3.4 message reveals it). Test: athlete unreachable in Purple before 3_4.
- **A. Rule-out grid (Step 5):** one row per condition plus an Elyse row; columns are the four measures. Each cell reads "matches healthy: yes/no" in words plus a non-colour mark, from that row's own standard test against the healthy band. The player compares a condition's row with Elyse's row; acceptance test: Elyse's row reads "only glucose differs". The grid never eliminates rows itself: each condition has a player-toggled "ruled out" button (44 px, keyboard-reachable).
- **B. Wrong commit (Step 5):** a wrong commit gives a neutral nudge naming the measure where that condition's row and Elyse's row disagree, no penalty, retry allowed, nothing unlocks. Only the diabetes commit switches Elyse's views to `view_profile` and unlocks her membrane view. Test all four commits.
- **C. Leak scan (Step 5), scoped:** before the gate opens, no condition name in any Elyse-bound text (Lab Report, Elyse panels, Dr. Walker 2.7 text). Hypothetical cards from 2.3 and 2.4 may name conditions. While the gate is locked, the 2.7 Dr. Walker message (shown regardless) contains none of her numbers and does not say a report is attached. Locked wording points to the teacher and is identical for a wrong code and no code.
- **D. Word tags vs grid (Steps 2 and 5):** "above" still "matches healthy" (one-sided rule). The grid shows "matches healthy: yes" for above-band values; the EvidencePanel tag reads "above healthy (matches)". One test pins both so they cannot drift.
- **E. Step 4:** each Check-then-next walks its tier's fixed list in order. A fresh session starts at list position 0. Test: two sessions with the same settings get the same sequence.
- **F. Step 3:** test that bottleneck marking never appears in an Elyse-bound view, including after commit (her post-commit view shows the overlay, not the marking). If it should appear after commit, ask the reviewer first.
- Per-step milestones: push at the end of each step only when all checks pass; report each push to the reviewer.
