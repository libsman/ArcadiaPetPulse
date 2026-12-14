# Arcadia Pet Pulse

## 2.6.1

- Recognise Warden/Druid's single hit (1490340) and area hit (1494033) in the same Oak Walker row. Resolve all nine known strike IDs from the action bar and combat events without relying on translated names.

## 2.6

- Use the companion's summoning icon for basic attacks when available.
- Group Oak Walker's two strike IDs (493385 and 1494035). Area hits on secondary targets refresh the skill row. Basic attacks still require the selected target.
- Recall Flame Spirit with Flame Soul and use the dedicated fairy recall when learned. Recheck the pet and skill after confirmation.

## 2.5 · Local build

This is a retrospective feature breakdown for the first distribution. The milestones below describe the scope of the current code. They are not separate published releases or historical Git tags.

| Milestone | Features |
| --- | --- |
| 1.0 | Show the last confirmed basic attack against the player's target. |
| 1.1 | Match owner, combat pet and target. Clear old hits on target change. |
| 1.2 | Colour the elapsed time since the last hit and customise both thresholds. |
| 1.3 | Toggle the display and save a custom position per character. |
| 1.4 | Dock above the pet action bar and follow the active companion. |
| 2.0 | Track basic attacks and actions in slots 5–10 independently. |
| 2.1 | Use native action names, icons and cooldowns. |
| 2.2 | Track fairy auras on the player and activate an aura by clicking its row. |
| 2.3 | Remember the previous companion by class combination. Offer summoning and confirmed dismissal. |
| 2.4 | Add eleven language files and client language detection. |
| 2.5 | Add the settings panel with per-companion filters, buff overrides and missing companion alerts. |

## Commands

- `/app show` opens settings. Use Save to apply changes.
- `/app` toggles visibility. `/app auto` follows your summoned companion.
- `/app hits` limits tracking to basic attacks. `/app all` restores the selected skills.
- `/app 0.8 1.5` sets the yellow and red thresholds in seconds.
- Shift + right drag moves the panel. `/app dock` restores docking.
- `/app reset` restores display defaults and clears skill preferences.

Only damage attributed to the active pet is counted. A cooldown by itself does not prove a hit. For aura skills, the buff ID refers to the player. Leave it empty for damage or cooldown tracking. If the class cannot summon the previous pet from its current skill book, the addon does not cast another spell.
