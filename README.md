<img align="right" width="104" alt="Spirit wolf and a golden pulse" src="assets/ArcadiaPetPulse.png">

# Arcadia Pet Pulse

A standalone companion monitor for Chronicles of Arcadia by Blackkid.

See basic attacks, special skills and active auras separately. Choose the skills you care about for each pet. The display docks above the pet action bar and remembers your position per character.

## Install

Copy the inner `ArcadiaPetPulse` folder into `Interface/AddOns` and reload the UI. Type `/app show` for settings or `/app` to toggle the monitor.

## Reading the display

Green shows damage on your selected target or an active buff. A yellow arrow marks damage on another target. Yellow and red show how long your pet has gone without landing a hit. For an aura, red means the buff is missing. Click its row to request that action. A cooldown does not count as a hit.

The first row uses the pet name for basic attacks. Oak Walker's area strike can also register on secondary targets. The value is the last individual hit, not the sum across enemies.

[Commands and version history](ArcadiaPetPulse/CHANGELOG.md)

## Development

[Release workflow](docs/RELEASING.md) · [CurseForge description](docs/CURSEFORGE.md)

## Tests

Install Python and Lupa, then run `python -m unittest discover -v`. The tests simulate client events using Lua 5.1.


## License

Copyright 2026 Blackkid. Licensed under the [GNU General Public License v3.0](LICENSE).
