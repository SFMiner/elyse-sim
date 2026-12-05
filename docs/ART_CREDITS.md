# Art credits and licences

| Item | Author / source | Status |
|---|---|---|
| Code in this repo | Sean Miner, MIT (`LICENSE`) | A code licence does not automatically cover the art; Sean decides the art licence. |
| Organ and body-system art in `assets/organs/` (digestive, respiratory and circulatory backgrounds and layers) | Drawn new in VectorCraft on 2026-12-05 for Sean, who released it as public domain (CC0 1.0). Original shapes in the old flat style and old colour palette; not traced. Sources in `assets/organs/source/` (not shipped). | **Final art; ships.** Replaces the traced placeholders below. |
| Carrot sprites, `assets/organs/digestive/carrots/` | Sean Miner, original | Public domain (CC0 1.0). Moved out of the placeholder folder 2026-12-05. |
| Old traced organ art in `assets/placeholder/organs/` (the digestive, respiratory and circulatory images and their SVGs) | Traced largely from the New Visions Biology curriculum (CC BY-NC-SA 4.0 per newvisions.org; the source of each image was not verified) | **No longer used by the game.** Still tracked in the public repo until Sean decides whether to delete it. Not covered by the CC0 dedication. |
| Art in the three Journey sims (digestive, respiratory, circulatory) that Elyse imports | Sean Miner (author) | **Public domain (CC0 1.0)**, chosen by Sean 2026-12-05. See `LICENSE-ART.md`. |
| Cell art reused from cell-designer | Sean Miner, original | Reuse with credit. |
| Elyse illustration, molecule set (when added) | Drawn for this project with VectorCraft, directed by Sean | New work; no tracing. |
| Font | The game draws all text with Godot's built-in default font, which is inside the engine (`index.wasm`; the strings "Open Sans" appear in it). Its licence is in Godot's own third-party notices; not checked here. | Shipped with the engine, no font file in the game pack. |
| Font in the placeholder SVG | Comfortaa, SIL OFL 1.1 (The Comfortaa Project Authors), named in `assets/placeholder/organs/source/circulatory-path.svg` | Not shipped. Checked 5.7: the Web Release pack, wasm and js hold no occurrence of "Comfortaa" and no font file; the SVG is source and is excluded from the release. If a font file or text outlines in it are ever added to the game, record the OFL notice here. |

The repository is public, and `assets/placeholder/` (including the traced New Visions images) is tracked in it, with the attribution below. It is excluded from the release pack, not from the repository; whether to keep it in the public repository is Sean's call.

Attribution line for placeholders: "Organ art: Sean Miner, traced from New Visions Biology (CC BY-NC-SA 4.0), placeholder until replaced."

## Release rule
Nothing from `assets/placeholder/` may ship to students. The "Web Release" export preset excludes it, `tests/test_release.gd` checks that only `ArtLib` refers to it, and `tests/web/release_check.py <pck>` fails if the packed export contains it. Final art goes in `assets/organs/` with the same relative path; `ArtLib` prefers it automatically.
