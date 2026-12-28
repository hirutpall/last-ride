# The map behind the Gauhati stage (Draft 29)

Map data (c) OpenStreetMap contributors, Open Database License (ODbL) 1.0 - https://www.openstreetmap.org/copyright

- `main.json`, `buildings.json`: extract of Guwahati taken through the Overpass API on 2026-12-27 (`query.txt`)
- `convert.py`: makes `data/gauhati/gauhati_plan.json` and `gauhati_ground.png` from them. `python -I convert.py docs/gauhati_map data/gauhati`
- `draw.py`: the drawing helper for the two overview maps

The two files in `data/gauhati` are a derived database and stay under the ODbL as well. The credit line stands on the loading
screen of the stage and on its big map; the address openstreetmap.org/copyright must stay readable there.
Real size and real streets: Panbazar + Uzan Bazar, Commerce + Zoo Road, Ganeshguri (`BOX` in `convert.py`); the ways between them are shortened.
`convert.py` keeps the place of the school of Panbazar free (`school`).
Nothing was traced or copied from other map services.

Draft 29.1 to 29.5 (all from the same OpenStreetMap extract, plus `rail.json`):
- Commerce, Panbazar, Rajgarh Road and the link road to the railway stand at true size, because the story will take place there.
- MG Road runs along the river from Uzan Bazar to Kharghuli Hill; the hill road (Belle View Point) follows the heights of the real road, about 34 m from bottom to top. Side roads that would end at the rim of the map are left out.
- Sarania Hill (Gandhi Mandap) is smaller than the real one. Shraddhanjali Kanan stands in the shortened stretch of Zoo Road.
- Street photographs and other map services were only looked at; nothing of them is in the game.

Draft 29.7:
- All roads about a fifth wider (`CL`, `UW` in `convert.py`); houses, places and both maps follow.
- New places (`site(...)`): court house and temple beside the planetarium, police station, corner shops, the house with the cafe on Zoo Road ("times"). Their spots are fitted to free ground near the real ones.
- Street View and photographs were only looked at; nothing was traced, copied or saved into the game.

Draft 30 (replaces what is said above about shortened ways and smaller hills):
- The whole town between Sukreshwar Ghat, Belle View Point, Chandmari and Ganeshguri at its real size and place: x = (lon - 91.7523) * about 99,900, z = -(lat - 26.1905) * 110,790 (metres). 1109 roads, 199 km, 27 bridges and flyovers.
- `more.json`: a third extract (2026-12-28, Overpass API): railway tracks, further roads, land use, names of areas.
- 711 houses have their real outline; the other 26,000 are our own guesses along the real streets, because OpenStreetMap has no outline for them.
- `python -I convert.py docs/gauhati_map data/gauhati <folder for two overview pictures>` (about 1.5 minutes) makes all three files of `data/gauhati`.
- Google Maps and Street View were only looked at for how areas look (paint, dust, walls, trees); nothing was traced, copied or saved into the game.

**The restaurant SUNFLOWER (Draft 30).** `convert.py` `sunflower()` puts one more site at the real place of the restaurant on Hem Baruah Road in Panbazar (20 x 34 m, larger than the real one), as the last step, so that nothing else in the town moves: guessed houses in the way get narrower or go. The house itself: `scripts/draft29/d29_sunflower.gd`. Name used with permission (the designer, 2026-12-28).
