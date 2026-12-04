# Import notes (Phase 2)

Every change to a Journey sim's code made on import, per module. Anything not listed here was copied as it was (class names aside). Sources are the sibling projects `dogestive-sim`, `respiration-sim` and `circulation-sim`; none of them was edited.

## Rules
- `main.gd`, quiz code, drag boxes, station cards and each sim's own title, tabs and transport buttons are not imported. The adapter draws only the map.
- Classes get a module prefix so two modules never share a `class_name`.
- Art goes through `ArtLib` only (never a `res://assets/placeholder/` path in code).
- A texture first loaded inside a `_draw()` call drew **white** (seen with the molecule PNGs, in a windowed 4.7.2 run). Adapters fetch textures in `_init`/`_ready`, not during drawing.
- Time belongs to the model's ticks. Adapters get a snapshot and an `alpha`; none advances the model.

## Digestive (from `dogestive-sim`)
| New file | Source | Changes |
|---|---|---|
| `scripts/modules/digestive/digestive_sim_system.gd` | `engine/sim_system.gd` | class renamed `DigestiveSimSystem`. Quiz fields (`quiz_*`, `has_match_quiz`) are still in the data classes but nothing reads them. |
| `digestive_sim_token.gd` | `engine/sim_token.gd` | class renamed `DigestiveSimToken`. |
| `digestive_map_view.gd` | `engine/map_view.gd` | class renamed `DigestiveMapView`; background loaded with `ArtLib.organ(...)`; the highlight ring pulses for 3 s then stays still (Sims-site rule: nothing moves on its own for long). |
| `digestive_system.gd` | `systems/digestive_system.gd` | extends `DigestiveSimSystem`; `background_path` is now the `ArtLib` path `digestive/digestive_background.png`. Geometry, stations and segments untouched. |
| `food_token.gd` | `systems/food_token.gd` | **C1:** `_rng.randomize()` removed, `seed_rng(seed_value)` added (the adapter seeds it from the snapshot); `CARROT_TEXTURES` preloads replaced with textures fetched through `ArtLib`; `set_shape_index()` added so the adapter sets the carrot picture from the snapshot instead of running arrival animations. |
| `digestive_adapter.gd` | new | see PLAN_PHASE2 section 2. Replaces the Journey's movement loop with a function of the snapshot; nutrient dots use the reserved glucose and amino-acid colours, not the original green and pink. Organ labels are real buttons (keyboard focus order = `organ_order`), not the sim's drag boxes. |

Import-time greps on the digestive files: no `Image.create`, `RegEx` or `Color8`; the only `randomize` was the one above.
Not carried: `box_target.gd`, `map_drop_area.gd`, `station_card.gd`, `main.gd`.

## Respiratory (from `respiration-sim`)
| New file | Source | Changes |
|---|---|---|
| `scripts/modules/respiratory/respiratory_sim_system.gd` | `engine/sim_system.gd` | class renamed `RespiratorySimSystem` (this copy has the art `layers`; the digestive copy has one background). Quiz fields still in the data class, unread. |
| `respiratory_map_view.gd` | `engine/map_view.gd` | class renamed `RespiratoryMapView`; layer textures through `ArtLib.organ(...)`; highlight ring pulses for 3 s then stays still. |
| `respiratory_system.gd` | `systems/respiratory_system.gd` | extends `RespiratorySimSystem`; layer paths are now `ArtLib` paths (`respiratory/base.png` etc.). Geometry, airflow path, breathing transforms untouched. |
| `gas_cloud.gd` | `systems/gas_cloud.gd` | **C1:** `_rng.randomize()` removed, `seed_rng()` added. **Reserved colours:** oxygen `#0072B2` and carbon dioxide `#6B6B6B` replace the original green and purple. `dot_count` variable (default the original 36) replaces `DOT_COUNT` in the two start loops, so a weak breath draws fewer dots. `draw_list()` added and `_draw()` now draws from it, so a frame can be read as data. |
| `respiratory_adapter.gd` | new | Breath phase from `tick / (ticks_total / DISPLAY_BREATHS)`, `DISPLAY_BREATHS = 14` (a display constant, per review C5). Each half-breath is **replayed** from its start with a generator seeded from the snapshot, so the frame is a function of the snapshot. Dots scale with `measures.o2_breath` against the healthy base; lung movement scales the same way (never below 35%). Organ names are buttons over the art's label boxes; their borders use the respiratory violet `#4B2E83`. |

Not carried: `air_puff_token.gd` (quiz traveller, would only have brought a third unseeded `randomize()`), `sim_token.gd`, `box_target.gd`, `map_drop_area.gd`, `station_card.gd`, `main.gd`. Import-time greps on the imported files: no `Image.create`, `RegEx` or `Color8`; the only `randomize` was the one above. The art's `labels.png` layer carries the original label boxes and pointer lines; our buttons sit over the boxes.

## Circulatory (from `circulation-sim`)
| New file | Source | Changes |
|---|---|---|
| `scripts/modules/circulatory/circulatory_data.gd` | `circulation_data.gd` | class renamed `CirculatoryData`; background path is the `ArtLib` path `circulatory/circulatory_background.png`. **Colours (GDD section 6):** the blue-violet low end `Color(0.36, 0.26, 0.78)` is now dark red `Color(0.35, 0.06, 0.08)`; the high end is `Color(0.90, 0.13, 0.15)`; the yellow outline (close to glucose amber) is white. Stations, segments, label boxes and the O2 profile along the loop are untouched. |
| `circulatory_map_view.gd` | `circulation_map.gd` | class renamed `CirculatoryMapView`; background through `ArtLib`; `show_names` flag (false = the host draws the names as buttons, no names and no "?" here); highlight ring pulses 3 s then stays still. Quiz reveal functions are still present, unused. |
| `blood_cell.gd` | `blood_cell.gd` | outline white; cells holding less than half a load are also striped, so the level is not hue alone. |
| `circulatory_adapter.gd` | new | Cell count `round(BASE_RBC * rbc_factor)` (BASE_RBC 12, display count); each cell's colour is its place on the loop's O2 profile times the loaded fraction `o2_per_cell / (capacity * tick / ticks_total)`; glucose and amino acid dots in the blood from `plasma_glucose` and `plasma_aa` (growing piles add dots without moving old ones). Key in the side panel names both blood colours and the stripe. |

**Placeholder art recoloured:** `assets/placeholder/organs/circulatory/circulatory_background.png` had blue vessels (the same `#0071bc` as our oxygen blue) for oxygen-poor blood. Blue pixels (hue 0.50 to 0.72, saturation over 0.35) were mapped to dark red `#7A1118`, brightness kept, with a one-off PIL script run from the shell, not kept in the repo. The legend swatches now read bright red and dark red. The SVG source beside it still has the original blue; Sean's final art should follow the GDD convention.

**Snapshot change (review C2):** `PhysiologyModel.snapshot()` gains `rbc_factor` (the profile's red cell factor) and `o2_per_cell` (oxygen carried divided by `rbc_factor`). Six new checks in `tests/test_model.gd` (218 total).

Not carried: `main.gd`, `map_drop_area.gd`, `station_card.gd`. Import-time greps: no `Image.create`, `RegEx`, `Color8` or `randomize` in the circulatory files.


## Tissue views, router and Body tab (Phase 2 step 4)
- `data/tissue.json` holds the molecule size ladder, the three gates and the three cells; `TissueRules` answers "does it pass" with a reason (ok, too_big, wrong_way, locked).
- `ZoomNav` is the router: a stack with breadcrumb and Back. Tissue targets need the `tissue_gates` feature (Lesson 2.1+); module targets need `organ_tooltips` (2.2+). `ZoomNav.resolve` applies the Elyse-neutral rule: a hypothetical entry may draw a condition profile, everything else draws the neutral healthy one.
- `BodyView` is the Body tab; it prints `elyse: body ok modules=... tissue=...` for the smoke test.
- Adapter layout: each map label is a Button holding a Label whose font shrinks (13 down to 8) to fit its box; the 44 px keyboard list in the side panel is the readable, tabbable copy of the same regions. Layout is tested at 1180x470 and 1180x360 (the Body tab leaves about 364).
- Gotcha: a button grows to fit its own text, so labels that must stay in a box need a child Label, not `Button.text`.
