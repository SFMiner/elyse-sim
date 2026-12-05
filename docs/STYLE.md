# Elyse art style (draft, awaiting Sean's approval)

Friendly flat 2D vector art, medically recognisable, not graphic. Sources are VectorCraft files in `art/source/`; runtime PNGs are exported at 2x into `assets/`. Organs and body systems are NOT redrawn by us: Sean draws the finals (see `ORGAN_ART_SPEC.md`).

## Rules
- No text inside artwork. Labels are drawn by the game, so they can be translated and read aloud.
- Colour is never the only cue. Every system, molecule and state also has a shape, pattern or label.
- One outline: 2.5 px at 1x, colour `#2B2B2B`, round joins and caps. Fills are flat, no gradients, no shadows.
- Background for previews and panels: cream `#FBF7EF`. Exports are transparent.
- Minimum feature size 4 px at 1x. Hit areas for clickable parts are at least 44 px.

## Molecule colours are reserved (Sean, style approval)
Water `#56B4E9`, oxygen `#0072B2`, carbon dioxide `#6B6B6B`, glucose `#E69F00` and amino acid `#CC79A7` (and their protein and starch chains) are used for molecules only. **No scene, body, clothing, furniture or UI fill may reuse one of these hues.** If a molecule colour appears on a thing that is not a molecule, the player will read it as one. Elyse's pilot was recoloured for this: sweater green `#7FB069`, sofa brown `#8C5A3C`, jeans `#4A4A5E`, wall `#EFE6D2`, floor `#D2B48C`, window `#E8E2C8`.

Decided (review, 2026-12-04): oxygen keeps `#0072B2`, because molecule identity matters more than overlay colour. The respiratory system overlay uses deep violet `#4B2E83` instead of the Amplify blue, and is never drawn in a molecule colour. Colour alone never carries it: its label and dotted outline do.

## Palette (Okabe-Ito based, colour-blind safe)
| Use | Colour | Contrast vs `#FBF7EF` |
|---|---|---|
| Digestive (Amplify "green") | `#009E73` | 3.20 |
| Respiratory (Amplify "blue", drawn deep violet so oxygen keeps blue) | `#4B2E83` | 9.74 |
| Circulatory (Amplify "red") | `#D55E00` | 3.62 |
| Cells (Amplify "yellow") | `#F0E442` with ink outline | 10.71 against the outline |
| Oxygen-rich blood | `#E62126` bright red, plain | 4.26 |
| Oxygen-poor blood | `#5A0F14` dark red, diagonal-stripe fill | 12.99 (3.05 against the bright red) |
| Water | `#56B4E9` | 2.16 (outline carries it) |
| Glucose | `#E69F00` | 2.11 (outline carries it) |
| Amino acid | `#CC79A7` | 2.86 |
| Carbon dioxide | `#6B6B6B` | 4.99 |
| Ink / outline | `#2B2B2B` | |

Checked by calculation (Vienot deuteranopia and protanopia matrices, WCAG luminance ratio): hue distances between the four system colours stay above 100 RGB units under both simulations (rechecked for the violet respiratory colour: closest pair 112), but **luminance contrast between some pairs is only 1.0 to 1.7** (digestive vs circulatory under deuteranopia is 1.08; respiratory vs circulatory under protanopia was 1.07 for the old blue; the luminance figures were not recomputed for the violet). Darkening or lightening one colour did not fix every pair at once. So systems are separated by label and pattern as well as colour: digestive = solid, respiratory = dotted outline, circulatory = solid with arrows, cells = ink-outlined yellow. Violet against the oxygen blue is closest at 75 (deuteranopia) and 94 (protanopia) RGB units, under 100, so that pair relies on the label and pattern rule more than the others. This check is by calculation only; it has not been looked at by a person with colour-vision difference.

**Checked again in Phase 5 (`tests/test_colour.gd`)** with delta E (CIE76) and Machado matrices for protan, deutan and tritan, and greyscale. Two different molecule icons can be closer than 20 under some of these (carbon dioxide and amino acid 19.2 under deutan, glucose and amino acid 17.2 under tritan, oxygen and carbon dioxide 0.7 and water and glucose 0.8 in greyscale), so the icon shape carries them: one, two or three circles, a hexagon, a rounded square. Carbon dioxide gas dots also have a dark centre for the same reason. Calculation only; still not looked at by a person with colour-vision difference.

Oxygenation (updated in Phase 2 to the GDD section 6 rule, never blue or purple): oxygen-rich blood is bright red `#E62126` and plain; oxygen-poor blood is dark red `#5A0F14` with a diagonal stripe; a cell in between is a step on the ramp between them. Every step of the ramp is at least 60 RGB units from each reserved molecule colour and the respiratory violet (`tests/test_adapters.gd`). The earlier `#D55E00` / `#7A2E00` pair is replaced: `#D55E00` sat only 100 units from glucose amber. The dark-red convention follows the Amplify sim colour key and is never used for anything else.

## Molecules: shape plus label, relative size
Drawn on a shared scale so size order is visible (radius at 1x, px): water 6 < oxygen 8 < carbon dioxide 10 < glucose 16 < amino acid 20 < protein 32 < starch 48.

| Molecule | Shape | Notes |
|---|---|---|
| Water | single circle | sky blue |
| Oxygen | two joined circles | blue |
| Carbon dioxide | three circles in a line | grey |
| Glucose | hexagon | orange; one unit of starch |
| Amino acid | rounded square | reddish purple; one unit of protein |
| Protein | chain of 3 to 4 rounded squares | |
| Starch | long chain of hexagons | |

The game prints the name beside any molecule that matters; the PNGs carry none.

## Elyse
Teenage patient, neutral expression, simple clothes, no medical equipment in the home illustration. Same silhouette in every pose so body overlays line up. Skin tones come from a small set, none used as a status colour.

## Files
- Sources: `art/source/*.vectorcraft` and `.svg` (folder has a `.gdignore`).
- Runtime: `assets/<group>/name.png`, 2x, transparent, with its `.import`.
- Animation paths and zoom anchors live in `data/anchors.json` and `data/paths.json`, never in artwork.
