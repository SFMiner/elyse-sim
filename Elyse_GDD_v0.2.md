# Elyse: Inside the Human Body
## Game Design Document v0.2

**Platform:** Godot 4.7 / Web export, using SimKit where compatible  
**Audience:** Middle school science, including students requiring reading and executive-function supports  
**Genre:** Interactive anatomy model / scientific investigation sandbox

**Changes from v0.1** (curriculum alignment; rationale in `Elyse_GDD_Lesson_Integration.md`):
- Pancreatic injury now lowers glucose and amino acids.
- Diabetes wording now matches the curriculum.
- Energy is "released", not "transferred". ATP and ribosomes are now an optional teacher layer.
- Seeded trials with healthy range bands replace single values.
- Lessons 3.4–3.5 move into the core.
- Added: three tissue cell types, the bottleneck view, the evidence board, the atom view, protein-to-repair, and the athlete and slow-circulation profiles.
- New §5a states what the Amplify Metabolism Sim already covers.

## 1. Concept

Elyse is a 12-year-old girl experiencing persistent fatigue. Students act as medical students, examining her daily habits, exploring how her body works, comparing possible illnesses, and evaluating evidence to determine what is wrong.

This is not primarily a game with levels or scores, but a persistent, interactive 2D model that grows in depth alongside the Metabolism unit. Students move from the whole person to body systems, organs, tissues, cells and molecules. It complements classroom investigations and the Amplify Metabolism Sim rather than replacing them.

## 2. Design pillars

- **One patient, many scales:** All anatomical views belong to the same body.
- **Visible cause and effect:** Changes in one system affect downstream processes.
- **Show where, not just how much:** The Amplify Sim reports totals. Elyse shows *where along the pathway* molecules are lost.
- **Evidence before answers:** Investigate competing explanations before revealing the diagnosis.
- **Concrete before abstract:** Begin with familiar experiences and visible anatomy.
- **Reuse before rewriting:** Adapt existing Godot projects and artwork.
- **Accessibility:** Minimal text, consistent symbols, large controls and predictable navigation. Never rely on colour alone; the teacher's guide repeatedly flags colour dependence in the Amplify Sim.

## 3. Core experience

The home screen shows a fully clothed, flat-vector illustration of Elyse. It has interactive anatomy hotspots and a case file with three tabs: Evidence Board, Journal and Lab Report. Students reveal individual systems or show them together. Clicking a hotspot animates a zoom into a dedicated scene. Breadcrumbs and Back/Home controls provide navigation.

Investigation loop:
1. Examine a claim, journal entry or question.
2. Explore how a healthy body delivers molecules.
3. Compare a hypothetical condition with the healthy baseline.
4. Locate where the pathway breaks down, and record evidence.
5. Return to the Evidence Board and mark a claim supported or ruled out.

Teacher-controlled lesson selection restricts features and evidence until appropriate. An unrestricted sandbox supports review.

## 4. Views

| Scale | View | Function |
|---|---|---|
| 1 | Patient | Evidence Board, Journal, Lab Report; Rest/Jog toggle with heart and breath gauges |
| 2 | Whole body | Toggle digestive, circulatory and respiratory overlays; pathway bottleneck colouring |
| 3 | Systems/organs | Existing anatomy animations |
| 4 | Tissues | Villus, alveolus and tissue capillary as "gates": only small molecules pass |
| 5 | Cells | Three tissue cells (brain, leg muscle, injured arm muscle); membrane "what fits?" gate; demand bars |
| 6 | Organelles | Mitochondrion: cellular respiration, energy release, atom view; protein building |

Use separately illustrated scenes with animated transitions and aligned zoom hotspots, not a single enormous image.

**Follow-a-molecule:** click any glucose, oxygen or amino-acid token to highlight its trail back to its source, food or air. The trail shows that the molecules reaching cells are not the ones that were eaten: starch → glucose, protein → amino acids.

**Bottleneck view:** in comparison mode, colour the first pathway segment where a count falls below the healthy range. Clicking a Lab Report number zooms to that segment; for example, "O₂ per breath: low" opens the narrowed airway.

### 4a. Tissue gates (Lesson 2.1 link)

The classroom body model in 2.1 uses punched cards labelled Villi, Alveoli and Cell Membrane as "tiny openings". The Scale 4–5 views are the anatomical versions of those cards.

Show molecules at relative size (curriculum order):

water < O₂ < CO₂ < glucose < amino acid < protein < starch

Starch and protein bounce off; glucose, oxygen and amino acids pass. Interaction is click-based, never drag-only.

Label villi, alveoli and membrane, but do not test them; they are not curriculum learning goals.

### 4b. Three tissue cells (Lesson 2.1 link)

These replace the Sim's single generic cell:

- **Brain cell:** high glucose and oxygen demand.
- **Leg-muscle cell:** glucose, oxygen and amino acids for routine repair.
- **Injured arm-muscle cell:** elevated amino-acid demand. It is the visible repair site in Lesson 3.3.

All cells need all three molecules, in different amounts at different times.

CO₂ and water only ever *appear inside* cells, as products of respiration. They never enter from outside; students commonly think they do.

## 5. Existing simulations

| Project | Retain | Extend |
|---|---|---|
| Journey of a Baby Carrot | Digestive route, travelling carrot, helper organs, Explore/Quiz | Breakdown stations: protein → amino acids, starch → glucose; fiber exits as waste; pancreatic enzymes; villus absorption |
| Journey of a Breath | Airway routes, lung and diaphragm animation, gas particles, Explore/Quiz | Alveolar exchange, airway narrowing, some O₂ exhaled (not only CO₂) |
| Journey of a Red Blood Cell | Double circulation loop, RBC animation, station labels, Explore/Quiz | RBC count parameter for anemia and athlete; nutrient transport in plasma; tissue delivery; CO₂ return |
| Cell Design / Cellular Respiration | Mitochondria, energy, protein concepts | Simplified tissue cell; atom view; no organelle construction required |

Digestion and breathing share the SimSystem/SimToken architecture, according to the supplied READMEs. Circulation may need an adapter. Preserve standalone modes where practical; integrated mode hides optional quizzes by default. Source-code inspection is needed before confirming reuse.

## 5a. Relationship to the Amplify Metabolism Simulation

Students use the Amplify Sim in most lessons, and it already provides the features below. Elyse does not rebuild them:

- Observe/Test modes, with a 200-unit timer
- a six-item food queue and custom food
- activity and digestive-enzyme sliders
- heart and breath on/off
- Graph View time series
- molecule-visibility toggles
- a single-cell Live/Cell View
- seven bodies: Healthy, Anemia, Asthma, Diabetes, Pancreas Injury, Choking, Athlete
- the Modeling Tool and the Sorting Tool

Students do their *recorded* controlled testing (Lesson 2.4) in the Amplify Sim.

**Borrowed for consistency:**
- **The four-measure test output** (§7a). Elisa's 2.7 results use exactly these measures.
- **Rest/Walk/Jog activity levels.**
- **"Energy shortage limits activity" as the visible link between cell and body.**
- **The 1 glucose : 6 O₂ ratio.**
- **The rule that amino acids form protein only while respiration occurs.**
- **Healthy results shown as normal ranges.**

**Elyse's distinct contribution:**
- recognisable anatomy at tissue scale
- where molecules are lost along the pathway
- different cell types
- atoms rearranging
- a persistent patient case with an evidence trail

## 6. Shared model

Implement a lightweight educational physiological state model, not a clinical simulator. All views read from the same authoritative state.

Track representative quantities or rates for:
- food starch and protein
- digestive glucose and amino acids, and intestinal absorption
- inhaled oxygen, oxygen per breath, and oxygen carried by blood
- carbon dioxide
- blood glucose and tissue glucose uptake
- oxygen and amino acids entering cells
- energy release (respiration rate)
- protein building
- activity demand

Distinguish blood glucose from glucose uptake, and oxygen entering lungs from oxygen carried in blood. Use bounded quantities and tunable rates. Visual particles represent groups of molecules. Animation speed must not change experiment outcomes.

**Determinism and variation:**
- Each run is fully deterministic for a given seed, so tests are repeatable.
- "Run another trial" draws a new seed, giving small, bounded run-to-run variation.
- Healthy results display as a **range band**, built from several seeded trials, not a single value.

This supports the curriculum's practices of comparing with "normal ranges", judging "similar vs very different", and "more data → higher-quality evidence" (Lessons 1.3, 2.4, 3.1, 4.1).

Pathways:
- Food → digestion → glucose/amino acids → absorption → plasma → tissue → cells.
- Air → airways → alveoli → blood → tissue capillaries → cells. Oxygen passes through unchanged, because it is already small enough.
- Cells → carbon dioxide → blood → lungs → exhalation.
- In cells, glucose and oxygen react (cellular respiration). Their atoms rearrange into carbon dioxide and water, and energy is **released**. That energy lets cells function, including building proteins from amino acids for growth and repair.
- Amino acids are not needed for energy release.

**Wording for students:**
- Use "energy release", never "energy transfer" or "energy stored in glucose".
- Do not name ATP or ribosomes in student-facing text. They live in an optional, teacher-enabled extension layer, along with glycolysis in the cytoplasm.

Glucose and amino acids travel in plasma, not inside RBCs; oxygen travels on red blood cells. Use consistent molecule shapes and colours. Less-oxygenated blood is dark red, not blue; label any diagram colour convention.

## 7. Conditions and diagnostics

These are the curriculum's four candidate conditions, plus three labelled comparison-only profiles.

| Profile | Impairment (curriculum wording) | Expected evidence |
|---|---|---|
| Healthy | None | All measures in healthy range |
| Asthma | Tubes in the lungs squeeze shut | **Less O₂ per breath**; less O₂ in lungs, blood and cells |
| Anemia | Not enough red blood cells to carry oxygen | Normal O₂ per breath; less O₂ in blood and cells |
| Diabetes | Not enough insulin; insulin "unlocks the cell membrane and lets glucose enter" | Normal digestion; **more glucose in blood**, less glucose entering cells; amino acids and O₂ normal |
| Pancreas injury | Fewer digestive enzymes; starch and protein not broken down | **Less glucose and fewer amino acids** in blood and cells; unbroken starch and protein leave as waste |
| *Slow circulation* (comparison only) | Heart pumps too little (Lesson 2.1 disruption) | All three molecules reduced in cells |
| *Athlete* (comparison only) | More red blood cells (Lessons 3.4–3.5) | More O₂ carried and absorbed; higher respiration |

These are simplified teaching cases, not universal clinical signatures.

**Diabetes:**
- Student-facing text follows the curriculum: "less glucose gets into the cells".
- The physiological nuance, that insulin-independent tissues such as the brain still take up glucose, is a teacher note only.

**Anemia:**
- In Chapter 2, use "red blood cells" language.
- "Hemoglobin" is introduced only in the Chapter 4 extension.

**Athlete:** this profile is the anemia RBC parameter set *above* normal, so it costs little to build.

Keep Elyse's fixed case distinct from hypothetical comparison profiles. Selecting asthma in the comparison sandbox does not change her diagnosis. Before evidence is released, show neutral anatomy or explicitly labelled hypothetical states rather than hidden diagnostic clues.

The source teacher's guide calls the patient Elisa (Rodriguez, "a teenage patient") and establishes diabetes as the diagnosis in Lesson 2.7.

### 7a. Lab Report measures

The Lab Report and the comparison "Run standard test" use the Amplify Sim's four measures, so students can compare Elyse's data with their own Sim data:

1. glucose absorbed by cells
2. amino acids absorbed by cells
3. oxygen absorbed by cells
4. oxygen taken in per breath

Profile tuning must reproduce the curriculum's distinguishing pattern. The teacher's guide gives example Sim results (healthy 2 trials / anemia / asthma / diabetes / pancreas):

| Measure | Healthy (2 trials) | Anemia | Asthma | Diabetes | Pancreas injury |
|---|---|---|---|---|---|
| Glucose absorbed | 44 / 37 | 35 | 41 | 20 | 25 |
| Amino acids absorbed | 60 / 73 | 55 | 47 | 63 | 19 |
| O₂ absorbed | 274 / 265 | 153 | 173 | 247 | 266 |
| O₂ per breath | 25 | 25 | 12 | 25 | 25 |

- Asthma and anemia separate **only** on O₂ per breath.
- Diabetes and pancreas injury separate **only** on amino acids.

**Elyse's case data** (Lesson 2.7 "Elisa's Test Results", teacher-verified):

| Measure | Elyse | Healthy example | Reading |
|---|---|---|---|
| Glucose absorbed by cells | **19** | 37–44 | very different |
| Amino acids absorbed by cells | **54** | 60–73 | nearly the same |
| O₂ absorbed by cells | **273** | 265–274 | same |
| O₂ taken in per breath | **25** | 25 | same |

What the results show:
- O₂ absorbed and O₂ per breath match healthy, which rules out asthma and anemia.
- Glucose is far below healthy while amino acids are nearly the same, which rules out pancreas injury (amino acids 19) and supports diabetes.

**Tuning constraint:** Elyse's amino-acid value (54) sits just below the guide's two healthy trials. The healthy range band and the rule-out grid's "matches healthy?" threshold must count 54 as *nearly the same*. Otherwise the grid would wrongly point toward pancreas injury. Set the amino-acid band to about 50–75, and keep pancreas injury near 20 so the contrast stays obvious.

The run uses a standard test: a fixed mixed meal at Walk.

The case data contains no blood-glucose number. Show blood glucose as model visuals only, unless the teacher configures a value.

## 7b. Case evidence: Lesson 1.3 journals

Source: Lesson 1.3 guide, Activity 4 (Sorting Tool "1.3 Evaluating Evidence") and Activity 5; notebook p. 15. The game uses the facts below as data. It doesn't copy the card wording.

**Elyse's evidence (five items):**

| Item | Data behind it | Amount of data | Points toward |
|---|---|---|---|
| Sleep journal | Averages about 9 h a night | 1 month, daily | Sleep is normal |
| Food journal | 6–8 starch and 2–4 protein servings a day | 1 month, daily | Diet is normal |
| One night before the visit | Slept 7 h | 1 night | Not enough sleep (distractor) |
| Yesterday's meal | Ate a lot of starch and still felt tired | 1 day | Diet doesn't help, or wrong food (distractor) |
| Self-report before the journals | Says she ate well, slept a lot and still always felt tired | 1 day, self-report | Weak support for "something else" |

**Healthy comparisons (Activity 5):**
- Sleep: most healthy teens get 8–10 h a night (many studies).
- Food: 1,000 healthy 14-year-olds ate 5–8 starch and 1–4 protein servings a day.

**How it plays:**
- Evidence Board cards carry a data badge: "30 days" or "1 day". Students drag them onto a higher/lower-quality gradient.
- The criterion is only how much data was collected. If the player brings up the source (self-report against an observer), the game accepts it but doesn't score it.
- Opening a journal card shows its ~30 day-tiles against the healthy band. Generated days vary inside the band (sleep about 8–10 h, average 9; starch 6–8; protein 2–4). The one 7 h night lies outside the band, which makes the point that one night isn't a pattern.
- Ruling out the sleep and diet claims leaves "medical condition", the direction the guide gives. Ruling them out is confirmed at the start of Chapter 2: Lesson 2.2, Activity 2 opens with a message from Dr. Walker, who has set sleep and diet aside and is looking only at medical conditions. In the game, the Evidence Board sends a short "doctor's message" when 2.2 unlocks. It marks the two claims as ruled out, which covers students who didn't rule them out themselves. (The 2.2 guide says "Lesson 1.2" here; the evidence is actually from 1.3.) The 2.2 message itself is projected from the digital lesson. It isn't in the student notebook, and the guide shows only a blank placeholder where it should be, so the game writes its own short version.
- Dr. Walker sends three messages to Elisa's team, all addressed "To: Medical Students". The notebook prints two of them, and the game reuses both beats:
	- **Lesson 2.7 warm-up** (notebook p. 50): the test results are ready, and the four starting claims are diabetes, anemia, pancreas injury and asthma. In the game, this message opens the Lab Report.
	- **Lesson 3.4 warm-up** (notebook p. 80): thanks for finishing the diagnosis, Elisa has started treatment, and the next assignment is how world-class athletes release energy. In the game, this message closes Elyse's case and opens the athlete profile.
	- A fourth message, in Lesson 4.3, is about Jordan Jones and stays with the optional Chapter 4 extension.
- A warm-up pair, "one brother, one night" against "2,000 teens for a month" (notebook p. 13), can run before Elyse's cards.

## 8. Curriculum progression

| Lesson | Model usage |
|---|---|
| 1.1 | Preserve pre-assessment; no new features. The Lab Report layout mirrors the assessment's "molecule test report" items. |
| 1.2 | Meet Elyse. The Evidence Board opens with three claims: not enough sleep / not eating enough or the right food / a medical condition. Observe healthy systems; follow-a-molecule (food ≠ what reaches cells). |
| 1.3 | Sort Elyse's five evidence items by amount of data (§7b). Journal as ~30 day-tiles against a healthy-teen band, with a "days of data" count (more data → higher-quality evidence); rule out the sleep and diet claims. Healthy cell check (glucose, amino acids, O₂ present). Membrane "what fits?" gate and size ladder. |
| 2.1 | Tissue gates (villus, alveolus, membrane). Three tissue cells with different demands. Optional slow-circulation contrast. |
| 2.2 | The Dr. Walker message confirms that sleep and diet are ruled out (§7b). Four "possible condition" cards unlock on the Evidence Board; one-sentence organ tooltips. |
| 2.3 | Condition overlays: narrowed airway, fewer RBCs, locked membrane gates with glucose piling up in plasma, dimmed enzymes with starch and protein passing to waste. Bottleneck view. |
| 2.4 | Students test in the Amplify Sim. Elyse offers "Run standard test" and "Run another trial", a healthy range band, and click-a-number-to-zoom. |
| 2.5 | Assessment, no new functionality. |
| 2.6 | Differentiated review: "Guess the profile". The player names an unlabelled hypothetical profile from its evidence. Hint tiers: Green (follow the pathway), Blue (breakdown and delivery), Purple (novel cases). |
| 2.7 | A Dr. Walker message restates the four claims and releases the Lab Report (§7b). Rule-out grid (4 conditions × 4 measures, each marked "matches healthy?"). After the player commits to a diagnosis, unlock Elyse's own membrane view. The written argument stays in class. |
| 3.1 | Rest/Jog toggle: heart and breath gauges rise with cell glucose and O₂ uptake. Cell "remove an input" switches: only glucose and O₂ dim energy release; amino acids do not. |
| 3.2 | Mitochondrion: 1 glucose + 6 O₂; atom view in which the same atoms regroup into CO₂ + H₂O (constant atom counter); energy-release glow. CO₂ followed out to exhalation. |
| 3.3 | Protein building only while respiration is occurring. Protein moves into the injured arm-muscle tissue, which visibly mends. The diabetes profile stalls repair. |
| 3.4–3.5 | **Core.** A Dr. Walker message closes Elyse's case (treatment has started) and assigns the athletes (§7b). Athlete profile (more RBCs). "Find the limiting factor" puzzle across food, oxygen, enzymes and activity. |
| Chapter 4 | Optional Jordan Jones extension, outside the core Elyse MVP: RBC age mix, altitude slider (less O₂ per breath), days-since-altitude decay, hemoglobin wording. |

Journal and case evidence should be teacher-configurable; do not reproduce curriculum readings or evidence cards without permission.

## 9. UI and assets

**Style:** friendly, flat 2D vector art, medically recognisable without graphic realism. Use a consistent silhouette and anatomy alignment.

**Controls and panels:**
- schematic overlays and large clickable regions
- breadcrumb navigation
- play/pause/step/reset, speed and labels
- a compact evidence panel with molecule counts or bars and healthy range bands
- teacher lesson selector, extension-layer toggle and projection mode
- an optional "Amplify Sim colour key" legend: green digestive, blue respiratory, red circulatory, yellow cells

**Input and accessibility:**
- Mouse, touch and keyboard support.
- Never rely solely on colour, or on mandatory dragging.

**Reuse:** SVG anatomy, path geometry, carrot states, respiratory layers, gas particles, RBC artwork and cell assets.

**New art:**
- Elyse illustration and matching body overlays
- villus, alveolus and tissue capillary
- cell membrane gate and three tissue-cell variants
- mitochondrion with atom view
- molecule symbols at relative size
- disease overlays
- injured-tissue repair states

Keep animation paths and zoom anchors separate from artwork.

## 10. Architecture

- **PatientProfile:** fixed case identity, journal and evidence (teacher-configurable).
- **PhysiologyModel:** seeded deterministic shared simulation state.
- **ConditionProfile:** healthy, disease and comparison-only parameters.
- **LessonProfile:** unlocked views, controls, evidence and hint tier.
- **EvidenceBoard:** claims and their supported/ruled-out state.
- **SceneRouter:** zoom transitions and navigation.
- **ModuleAdapter:** imported anatomical scenes.
- **EvidencePanel:** test snapshots, range bands, comparisons and bottleneck lookup.

Scenes consume shared model state instead of maintaining contradictory quantities. Prefer local standalone web operation; no accounts or personally identifying student data required. Validate existing hosting requirements.

## 11. MVP development sequence

1. Audit source repositories, assets and Godot compatibility.
2. Build the patient shell, lesson gating, Evidence Board and Journal.
3. Import three anatomical modules and standardise controls.
4. Connect healthy molecule pathways, tissue gates and three tissue cells.
5. Add condition profiles, seeded trials, range bands and the bottleneck view.
6. Add Elyse's Lab Report release, the rule-out grid and comparison tools.
7. Integrate Chapter 3: Rest/Jog, mitochondrion atom view, protein-to-repair, athlete profile.
8. Test accessibility, browser export and scientific/curriculum consistency.

**Out of scope:**
- full clinical physiology and fluid dynamics
- real medical advice
- multiplayer
- elaborate quests
- new anatomy quizzes
- immunology
- re-creating the Amplify Sim's test harness (food queue, timer, Graph View)
- the full Chapter 4 extension

## 11a. Repository and workflow

- **Remote:** https://github.com/SFMiner/elyse-sim.git
- **Local folder:** `Gamedev\GodotGames\elyse-sim`
- **Git identity** (set in this repo's local config, not globally): `user.name` SFMiner, `user.email` sfminer@gmail.com
- **Roles:**
	- **elyse-agent** (Sonnet) builds the sim. It can hand work to Sonnet and Haiku sub-agents. Keep each Haiku agent's context under about 100k tokens where possible, because usage rises sharply above that.
	- **elyse-reviewer** (Opus) reviews each phase plan. A phase isn't implemented until its plan is approved.
- **Commits:** elyse-agent may commit and push at major milestones. A milestone is the end of an approved phase, once its checks pass: a clean headless editor scan and passing tests, plus the browser smoke test when the phase includes one. No pushing work in progress, and no force-pushes. elyse-agent reports each push to the reviewer.
- **Kept out of the repo and the export:** the curriculum PDFs (copyrighted), debug screenshots, build output, and Proton Drive `*Name clash*` / `*Edit conflict*` copies. List them in `.gitignore` and in the export preset's `exclude_filter`. Check `git status` and `git diff --stat` before every push.

## 12. Acceptance criteria

- Navigate among all core views without losing selected comparison state.
- Trace oxygen, glucose and amino acids from intake to cells, and CO₂ from cells to exhalation.
- Each condition affects the correct process, and its first below-range segment is shown in the bottleneck view.
- Profile tuning reproduces the §7a distinguishing pattern, and Elyse's case data (19 / 54 / 273 / 25) reads as "only glucose differs from healthy" in the rule-out grid.
- Identical seeds give identical results; new trials vary within bounds.
- Early lessons do not disclose the diagnosis; Lesson 2.7 releases evidence.
- Student-facing text uses "energy release" and curriculum condition wording; ATP and ribosomes appear only when the extension layer is on.
- Existing anatomy illustrations remain functional with unified navigation.
- Chapter 3 connects molecule availability to energy release and protein building for repair.
- Web export performs on classroom Chromebooks with readable, accessible controls.

## 13. Open decisions

- Journal day-tile wording. The values and the one-month length are set in §7b.
- Wording for the game's Dr. Walker messages, paraphrased from the curriculum and not copied. The 2.2 message's source is available only in the digital lesson. Its content is known from the guide; checking the original is optional.
- Whether to show a configurable blood-glucose value.
- Visual style.
- Code reuse after the audit.
- Molecule-following animation fidelity.
- Evidence export.
- Whether the slow-circulation profile ships in the MVP.
- Chapter 4 extension scope.

**Inputs:**
- Metabolism: Making the Diagnosis teacher's guide (full lesson guides and the teacher references)
- Metabolism Investigation Notebook with article compilation (all chapters)
- `Elyse_GDD_Lesson_Integration.md`
- supplied READMEs for Journey of a Baby Carrot, Journey of a Breath and Journey of a Red Blood Cell
- the previously discussed Cell Design simulator
