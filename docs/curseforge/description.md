![Scourge Survivors: pick a class](https://raw.githubusercontent.com/petllama/azeroth-survivors/main/docs/curseforge/media/class-select.png)

**Scourge Survivors** is a Vampire Survivors-style arcade game that runs inside WoW: Forever. Survive the Scourge for 10 minutes: your spells cast themselves, you move, dodge and pick upgrades. Type `/azs` and play anywhere, or let it offer itself on long flights.

## What you get

- **Six classes:** Paladin, Rogue, Druid, Mage, Warlock and Hunter, each with five skills of its own and shared passives.
- **Level-ups:** pick 1 of 3 (or 4) upgrades; reroll, skip or banish cards you don't want.
- **Evolutions:** max a skill with the right passive, open a treasure chest and it evolves into a much stronger form (30 recipes).
- **Enemies and events:** ghouls, bats, wraiths, skeleton mages, charging worgen, splitting oozes, an elite every minute, skeleton rings, a gold goblin to catch, braziers with pickups and the Frost Lich at 8:00.
- **Arenas themed on your zone:** Tirisfal, the Barrens, Elwynn or the frozen north, each with its own ground and wave mix.
- **Gold and a permanent Shop:** Might, Max HP, Recovery, Growth, Revival, Amount, Cooldown, Area, Luck, Banish, Magnet, rerolls and more, with prestige ranks for players who have it all.
- **Curses:** optional handicaps for more gold.
- **After the win:** at 10:00 cash out or keep going in **Endless** mode; once everything is maxed, **Limit Break** level-ups keep stacking; **Ascension A1-A10** per class for the hardest runs.
- **A results screen** with damage per skill and your final build (skills, passives, stats), achievements with unlocks, and a guild leaderboard.
- **Pause and quick save:** `F6` saves, `F9` loads; a run in progress is kept across `/reload` and logout.

![Level up](https://raw.githubusercontent.com/petllama/azeroth-survivors/main/docs/curseforge/media/level-up.png)

## Play on flights

On a flight with a minute or more to go, a small card asks if you want to play while waiting. When the flight time is known (learned on an earlier landing, or from Polestar's flight recordings if you use Polestar), the run is saved, paused and closed ten seconds before landing; a fight on the way or the landing itself also saves and closes it, so your keys are yours again. `/azs flight` turns the offer off.

## Controls

- `/azs` (or `/survivors`, or the addon compartment button) opens the window.
- `WASD` / arrow keys move. `1` `2` `3` pick a level-up, `R` rerolls, `S` skips, `B` banishes.
- `ESC` or `P` pauses; `Q` in the pause screen ends the run.
- Movement keys are captured only while a run is playing; entering real combat pauses the game and gives the keyboard back.

## Commands

`/azs save` / `/azs load`, `/azs flight`, `/azs sound`, `/azs board` (guild leaderboard), `/azs build` (your build in chat), `/azs numbers` (damage numbers), `/azs anim`, `/azs scale 0.8`, `/azs reset` (window position).

## Notes

- Built for WoW: Forever (interface 16001). It installs as the `AzerothSurvivors` folder, its original name; `/azs` still works. After installing or updating to a version that adds files, restart the game fully.
- No other addon is required. With Polestar installed, its flight recordings make the flight timing exact.
- The art is original, made for this addon.

Source code and bug reports: https://github.com/petllama/azeroth-survivors (MIT licence). Balance feedback is very welcome: a screenshot of the results screen shows exactly what your build did.
