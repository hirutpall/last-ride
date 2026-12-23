# THE LAST RIDE: Draft 22 add-on, cover and shoot-outs (2026-12-23)

Adds to docs/draft22/DRAFT22_DESIGN.md. Where they differ, this file wins.
[D] = decided by the designer. Numbers can be tuned after testing.

## Cover [D]
- Stealth feels like Uncharted: quiet, smooth movement between cover; take downs round corners and over low walls.
- Shoot-outs feel like Gears of War: firm snap into cover, pop out to aim, blind fire, dashes to the next cover.
- Cover can break: wooden crates splinter and pots shatter; stone pillars hold.
- Phone: one COVER button, then the stick moves him. AIM pops him out; SHOOT without AIM fires blind.
- [D] Blind fire hits much less often than aimed fire.
- [D] Wood breaks after about 8 hits, a pot after 1.

## Mini shoot-outs [D]
- A guard seeing Player 1 might start a mini shoot-out, by random chance. Otherwise it is the close fight.
- [D] 30% chance. Only the same 3 to 5 nearby guards join; no alarm.
- [D] A shoot-out starts only where there is cover within a few steps.

## Guns [D]
- Before the friends are saved, Player 1 has only the silenced pistol.
- Player 1 finds guns and ammunition and hands them to his friends.
- After the friends are free, Player 1 also gets one rifle of his own. Other guns he finds go to his friends.

## Health [D]
- Health refills.
- [D] It starts refilling after 4 s without being hit.

## Friends [D]
- Freed friends take cover and shoot too. This replaces "in a fight they keep back".
- They shoot only with guns Player 1 has handed them.
- [D] A friend without a gun stays hidden in cover.
- [D] Friends never die and cannot give away Player 1's position while sneaking.
- [D] Handing over: stand by a friend and press the action button.

## Build order [D]
Build cover with step 3. Test shoot-outs after steps 4 and 5 (guards, then pistol). Friends' guns come with step 6.
Keep numbers in data/draft4.cfg with an enabled switch.
