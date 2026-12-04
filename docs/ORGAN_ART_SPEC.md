# Organ art spec (for Sean's own drawings)

Draw these in VectorCraft, export PNG, and drop them in `assets/organs/<group>/` using the file names below. The game loads `assets/organs/...` first and falls back to the placeholder of the same name, so you can replace one file at a time. Style and palette: `STYLE.md`.

## General
- Transparent background, no text anywhere in the artwork (the game draws labels).
- Export at 2x. Pixel sizes below are the sizes of the existing placeholders, as a guide; keep the proportions so the paths still fit, or tell me and I re-fit `data/anchors.json` and `data/paths.json` for that asset.
- One outline weight (2.5 px at 1x), flat fills, palette from `STYLE.md`.
- Keep the same body outline and position in every system image so layers line up.
- Anchor and path points (where molecules enter, travel and zoom to) are NOT in the artwork. They are in `data/anchors.json` and `data/paths.json` and can be re-fitted per asset.

## Files
| File | Placeholder size | Layer notes |
|---|---|---|
| `digestive/digestive_background.png` | 1295 x 1440 | Whole digestive tract on the torso, one layer |
| `digestive/carrots/carrot_1.png` .. `carrot_6.png` | see folder | Six stages of the carrot being broken down |
| `respiratory/base.png` | 793 x 1233 | Torso and ribs, behind the others |
| `respiratory/airway.png` | 357 x 744 | Trachea and bronchi, own layer |
| `respiratory/left_lung.png` | 218 x 422 | Separate layer so it can swell |
| `respiratory/right_lung.png` | 219 x 424 | Separate layer |
| `respiratory/diaphragm.png` | 434 x 263 | Separate layer so it can move |
| `circulatory/circulatory_background.png` | 1360 x 1442 | Heart and vessels, one layer; oxygen-rich and oxygen-poor vessels in the two colours from `STYLE.md` |

The placeholder `respiratory/labels.png` is not replaced: labels are drawn by the game.

## Checklist when you add a file
1. Same name and folder as above, under `assets/organs/`.
2. Open the game once so Godot makes the `.import` file, and commit both.
3. Run `tests/test_release.gd` and `tests/web/release_check.py` on a release export.
