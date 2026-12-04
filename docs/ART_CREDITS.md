# Art credits and licences

| Item | Author / source | Status |
|---|---|---|
| Code in this repo | Sean Miner, MIT (`LICENSE`) | A code licence does not automatically cover the art; Sean decides the art licence. |
| Organ and body-system art in `assets/placeholder/organs/` (digestive, respiratory, circulatory, carrots) | Sean Miner, drawn in VectorCraft, traced largely from the New Visions Biology curriculum | **Placeholder, to be replaced by Sean's own drawing.** New Visions material is CC BY-NC-SA 4.0 per newvisions.org; the source of each individual image was not verified. |
| Cell art reused from cell-designer | Sean Miner, original | Reuse with credit. |
| Elyse illustration, molecule set (when added) | Drawn for this project with VectorCraft, directed by Sean | New work; no tracing. |
| Font | Comfortaa, SIL OFL 1.1 (The Comfortaa Project Authors) | Not shipped: artwork contains no text. |

Attribution line for placeholders: "Organ art: Sean Miner, traced from New Visions Biology (CC BY-NC-SA 4.0), placeholder until replaced."

## Release rule
Nothing from `assets/placeholder/` may ship to students. The "Web Release" export preset excludes it, `tests/test_release.gd` checks that only `ArtLib` refers to it, and `tests/web/release_check.py <pck>` fails if the packed export contains it. Final art goes in `assets/organs/` with the same relative path; `ArtLib` prefers it automatically.
