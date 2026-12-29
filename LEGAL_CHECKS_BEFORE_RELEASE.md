# THE LAST RIDE: legal checks before release

Started 2026-12-28 (state: Draft 33). A working list, not legal advice: a lawyer in India who knows games or media should go through it.

**How to use it:** change `[ ]` to `[x]` when a point is settled, and write the date and where the proof lies behind it. New points are added here whenever something new goes into the game.
**Who:** YOU = you can do it yourself. LAWYER = ask a lawyer. SPEAKER = a native speaker. CLAUDE = I can do it when you say so.

## 1. Settle these first

- [ ] **Don Boks School** (LAWYER, YOU). The name is very close to the real school in Panbazar, and the place is recognisable. Changed details do not guarantee safety. Get the school's written agreement, or use a clearly different name. Where: `[d29_school] sign`, place name in `data/gauhati/gauhati_plan.json`, `scenes/school.tscn`.
- [ ] **"Joi Zubeen Da" chant** (LAWYER). Names a real singer, inside scenes with street gangs. Ask about permission from the family or estate. Text only, no voice or song used. Where: `[d31_gangs] chant, chant_button`.
- [ ] **Sunflower restaurant** (YOU). You said you have permission. Keep it in writing: who gave it, for what (name, look, a sold game with violence), date, signature. Where: `scripts/draft29/d29_sunflower.gd`.
- [ ] **Violence, gore and minors** (LAWYER, YOU). The game has torn limbs and an 18+ setting, and also school pupils. They cannot be attacked and no fight can start on the grounds. Keep it that way, and mention both in the age-rating form.
- [ ] **Maleeka Ma'am** (YOU). If she is based on a real teacher, get her written consent to name and likeness, or change the name. The model is an original woman; the cartoon character named as inspiration was not copied. Where: `[d33_talk] name`.

## 2. Real places, institutions and people

- [ ] **Cotton College** (LAWYER): real institution, name on the map, campus with students.
- [ ] **Star observatory / planetarium, High Court, railway station, Nehru Stadium, Judges Field** (LAWYER): real public places, named on the map. The High Court is background only; keep it so.
- [ ] **Gandhi Mandap, Nehru Park, Shraddhanjali Kanan** (LAWYER): names of national leaders and a memorial park in a game with fights. There are no statues of real persons.
- [x] **National flag on the hill**: removed 2026-12-28, an Assamese gamosa of our own pattern flies there now. The unused file `shaders/d29_flag.gdshader` still holds the old flag's drawing; it is shown nowhere.
- [ ] **Great gamosa on the mast above the Gandhi Mandap** (SPEAKER, LAWYER): ask someone from Assam whether flying a gamosa like a flag is respectful, and whether the pattern looks right. Switch: `[d29_views] flag`.
- [ ] **Temples, mosque, church, and the prayer in the school** (LAWYER): outside only, no fights near temple and mosque, no idols or scripture. The Fathers are invented priests. Check that nothing can offend.
- [ ] **St. Mary's Island** (LAWYER): a real island in Karnataka has this name; in the game it is run by criminals. A different name would settle it. Where: `[d23_wake] title`.
- [ ] **"Metor" and the street gangs** (SPEAKER, LAWYER): check that word, clothes and lines insult no community.
- [ ] **Auto drivers and police as enemies** (LAWYER): no real union, badge, uniform mark or number plate may be recognisable.
- [ ] **The setting as a whole** (LAWYER): Guwahati during Rongali Bihu, a real city and a real festival, together with violence.
- [ ] **Player 1's face** (YOU): made from your own photos. Keep a short signed note that you allow it, needed if a publisher or company takes over the game.
- [ ] **Maps** (LAWYER): the game shows no map of India and no borders. Keep it so in the store pictures too.
- [ ] **Credits line** (CLAUDE, LAWYER): "All persons and events are invented" and a note that no real place or institution endorses the game. Not in the game yet.

## 3. Invented names: does a real business have the same one?

Search each on Google Maps and in the Indian trade mark register. YOU.

- [ ] APONG CAFE (it first had a real place as its model: check that name and look are different enough; apong is also alcohol, see part 6)
- [ ] The Grand Mysuru and The Royal Champaka (hotels), Nakshatra Heights
- [ ] Cheers Corner, Raju Stores, Shubha Vastra, Mallige Flowers, Raja Wedding Suits, Kaveri Wines, Namma Soft Pvt. Ltd.
- [ ] Jetpack Robotics, Future Cosmetics
- [ ] Sheher Centre and its shops: Luit Threads, Jonaki Jars, Tezpata Shoes, Xopun Books, Rongmon Wear, Bijuli Screens, Kopou Scents, Nila Denim, Khoj Shoes, Pakhi Toys, Mekhela Room, Tora Phones, Puthi Ghor. The mall itself must not look like a real one.
- [ ] Commerce: Hill Side Cafe, Phone World, Salon Nora, Tea Garden, College of Commerce, School of Music (the last two stand where real institutions are)
- [ ] Street signs: Bihuwan Gamosa, Bogitora Mobile, Dapon Salon, Dhansiri Rice Hotel, Jetuka Beauty, Jonaki Store, Kopou Flowers, Luit Tea House, Moina Books, Pohar Electric, Pokhila Toys, Rongmon Cloths, Rupali Tailors, Sewali Sweets, Sonali Jewels
- [ ] **THE LAST RIDE** itself: trade mark search for games and films, and a search in the Play Store. LAWYER
- [ ] Cars, bikes, autos, buses: no maker's badge, name or unmistakable shape. The four supercars need the closest look. LAWYER

## 4. Sounds, moves, pictures, fonts, software

- [ ] **ZapSplat sounds** (YOU): 259 files in `audio/`, supplied by you 2026-12-28/29. Read the licence of your ZapSplat account (free or paid, use in a sold game), save a dated copy and the list of downloads. The free licence asks for the line "Sound effects obtained from https://www.zapsplat.com": it stands under CREDITS in the pause menu (`[d34_credits]`), do not remove it; put it in the store description too if the licence asks for it.
- [ ] **Two Mixkit sounds** (YOU): `audio/tutorial_hint.wav` (no. 265), `audio/gore_pop.wav` (no. 2363). Read the licence on mixkit.co/license and save a dated copy.
- [ ] **`audio/rain_loop.ogg`** (YOU or CLAUDE): the project does not say where this recording comes from. Find its source, or have it replaced.
- [ ] **`audio/taunt_laugh`** (YOU): your recording. Note whose voice it is; if not yours, get written consent.
- [ ] **Mixamo moves** (YOU): may be used inside a game, but check Adobe's current terms. The original files in `assets/animations/mixamo/` must not be passed on, so the GitHub repository must stay private.
- [ ] **Moves rebuilt from reference videos** (LAWYER): fists, stick, machete, rooftop fight. Only movement was followed, nothing copied; ask whether any move is too recognisable.
- [ ] **Sign lettering** (CLAUDE): Assamese and other signs were drawn with fonts installed in Windows (Nirmala UI and others). Check their licence, or have the signs drawn again with a free font such as Noto Sans, which settles it.
- [ ] **Godot licence notice** (CLAUDE): the engine's licence text has to come with the game. I found no such page in the game: a LICENCES page in the menu is needed.
- [ ] **OpenStreetMap** (CLAUDE, LAWYER): credit is on the loading screen and the big map. The changed map data stays under ODbL: ask whether the data files have to be offered for download.
- [ ] **CC0 pictures and skins** (YOU): Poly Haven, ambientCG, MakeHuman. No credit needed; keep the list `realism_assets/LICENCES.md` as proof.
- [ ] **Google Maps, Street View, the school's web page**: only looked at, nothing copied into the game. Keep it so; do not use them in store pictures.
- [ ] **AI help** (LAWYER, YOU): much code, models and text were made with an AI. Ask what that means for your copyright, and whether the store wants it declared.

## 5. Language

- [ ] All Assamese signs, the names on Sunflower and the school, the metors' shouts and lines (SPEAKER): right, and no insult hidden in them.
- [ ] All Kannada signs and spoken lines (SPEAKER).

## 6. Store, age rating, privacy

- [ ] **Age rating** (YOU): fill in the store's form truthfully: gore, blood, guns, smoking, alcohol (Apong Cafe, Kaveri Wines), insults, littering, reckless driving.
- [ ] **Google Play's rules on violence** (YOU): check the strongest finishers (spine, arm rip, ball buster) before you send it in.
- [ ] **Age question at the start** (LAWYER): the player only taps UNDER 18 or 18 OR OLDER. Ask whether that is enough.
- [ ] **Smoking scenes** (LAWYER): India has rules on showing tobacco; ask whether a warning is needed in a game.
- [ ] **Privacy policy** (YOU, LAWYER): the store asks for one. I found nothing in the game's code that uses the internet; settings and progress are saved on the phone only. Check again if ads, purchases or online features are added.
- [ ] **Tokens** (LAWYER): earned in play only, never for money. If they are ever sold, ask again.
- [ ] **Store pictures and trailer** (YOU): do not show the school, real institutions, or anything still open on this list.

- [ ] **SUPER SPRINT** (LAWYER): own name, own blue look, no symbol, no costume, no name of a known hero. Look once at the finished effect and the store pictures: nothing may remind of a protected speed hero.
- [ ] **SUPER CAR** (LAWYER): own design without maker name or badge. Check that its shape is not too close to a real supercar (same car as in the opening).

- [ ] **Advertising: native tails** (YOU, LAWYER): a real brand's poster (name, logo, photo, QR code) hangs in Gauhati. Get their written yes, also for the two changes made at your wish (phone number and Instagram icon removed), and that the photo of the dog may be used. Agree who answers for its claims ("100% Natural", the price).
- [ ] **QR code on that poster** (YOU): I did not scan it. Check where it leads, and that it stays right.
- [ ] **Links out of the game** (YOU, LAWYER): billboards open nativetails.in and Google Maps in the browser. Answer "contains ads" truthfully in the store's form, name the links in the privacy policy, and ask what is allowed for players under 18 (`D18Age.minor()`: today they can tap them too).
- [ ] **SUNFLOWER's page on Google** (YOU): the board opens a Google Maps search for the real restaurant. Ask the restaurant whether that is fine too, and check before release that it still opens the right page.

## 7. Not legal, but must be off before release

- [ ] `[d27_cheats] enabled = false`
- [ ] `[d24_robotics] test_tokens = 0`
- [ ] SKIP AREA in the pause menu: `[d18_skip]`

## Riverside garden in Gauhati (Draft 42)

- [ ] LUIT GARDEN stands where a real riverside park is. It has its own name, gates and design; nothing was measured, traced or copied. Check that it cannot be taken for the real one, and that the name is free.
- [ ] The real park's name is still inside the map data (`data/gauhati/gauhati_plan.json`, from OpenStreetMap); it is not shown in the game.

## Changes to this list

- 2026-12-28: started, collected from `DEVELOPMENT_LOG.md`, `realism_assets/LICENCES.md` and a look through signs, map names, sounds and fonts.
- 2026-12-28: national flag replaced by a gamosa: point closed, one new point for the gamosa.
- 2026-12-29: ZapSplat sounds and their credit line added.
- 2026-12-30: advertising in Gauhati: native tails, its QR code, links out of the game, SUNFLOWER's Google page.
- 2026-12-29: SUPER SPRINT and SUPER CAR added; 68 more ZapSplat files (same open point as the others).
- 2026-12-30: riverside garden in Gauhati.
