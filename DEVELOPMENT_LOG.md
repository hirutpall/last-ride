# THE LAST RIDE — Development Log

Design reference: `../THE LAST RIDE Draft 1 Game Design Document.md` (Draft 1, Dec 17 2026).

## Project layout

| Folder / file | What it holds |
| --- | --- |
| `data/draft1.cfg` | **Every Draft 1 number** (road, speed, rage, tokens, stops, shop, fight). Edit here, not in scripts. |
| `scripts/autoload/config.gd` | Global `Config` that loads the data file. Use `Config.value("section", "key")`. |
| `scripts/world/track.gd` | `Track.point(distance, side, height)`: turns "metres along the road" into a 3D position. |
| `scripts/world/road_builder.gd` | Builds the grey road blockout from the data file. |
| `scripts/debug/debug_fly_camera.gd` | Debug-only free camera for checking the blockout. |
| `scenes/main.tscn` | The main scene (runs on F5). |

Conventions: the road runs from the world origin along -Z. "Side" is metres to the **left** of the centre line (shops and pull-offs are on the left, as Bengaluru traffic keeps left).

## 2026-12-17 — Milestone 1: project check and road blockout

**Project check.** Found a fresh, empty Godot 4.8 project (Mobile renderer, Jolt physics, 1920×1080 landscape). No scenes or scripts existed, so nothing was overwritten. Only `project.godot` was edited: it now sets the main scene and registers the `Config` autoload.

**Completed**
- Folder structure: `data/`, `scenes/`, `scripts/autoload`, `scripts/world`, `scripts/debug`.
- `data/draft1.cfg` with every Draft 1 value from the GDD (most are not used yet).
- Road blockout, all built from the data file: 750 m road with a dashed centre line, green start line, three yellow stop zones (50–120, 230–300, 410–480 m), three shops (120, 300, 480 m) each with a shoulder, white parking box, 9 m footpath, counter and building, four orange pull-off posts (540, 600, 660, 720 m), red end barrier at 750 m, distance posts every 50 m, a few trees and roadside barriers.
- Debug fly camera with jump keys 1–6.

**Known issues / notes**
- The GDD names the project folder `C:\GameDevelopment\THE_LAST_RIDE`; the real project is in `C:\game DeV\LAST RIDE\last-ride`. Work continues in the real folder.
- Git comes from GitHub Desktop (not on the PowerShell PATH). No GitHub remote yet; the history is only on this laptop.
- `data/draft1.cfg` is not a Godot resource, so before the Android export (Milestone 8) add `data/*.cfg` to **Export → Resources → Filters to export non-resource files**.
- Tested by the developer with F5 in the Godot Windows preview: road and markers OK.

**Next steps**
- Milestone 2: the auto (placeholder three-wheeler) drives itself 0→750 m at `[auto] speed`, with a chase camera.
