# PupStats

An [Ashita v4](https://www.ashitaxi.com/) addon that shows an always-on display of your automaton's attachment and maneuver mods. No more adding up attachment effects by hand.

Built for **Ashita v4** on the **PhoenixXI** server (era-validated attachment data). It should work on other LandSandBoat (LSB) servers.

## Screenshots

<!-- Replace these with your own images in the images/ folder -->
![Normal mode](images/normal.png)
![Compact mode](images/compact.png)

## Features

- Reads the automaton's head, frame, and attachments directly from the game's PUP packet (0x044), so it updates when you change or resummon attachments.
- Totals the mods from all attachments, grouped into **Offense**, **Magic**, **Defense**, and **Utility** sections.
- Tracks active **maneuvers** (colored by element) and the stat bonuses they grant.
- Shows **Overdrive** / **Overload** status.
- Shows per-tick mods that build up over time (e.g. Pattern Reader, Heat Seeker) with their caps.
- **Repair** tracking: detects the oil in your ammo slot when you use Repair and shows the Regen and time remaining.
- **Normal** and **compact** layouts. Draggable, with position saved between sessions.
- Only displays while you are PUP (main or sub).
- Passive only: the addon does not send outgoing packets.

## Installation

1. Download `pupstats.zip` from the [Releases](../../releases) page.
2. Extract it so the files land in `<Ashita>\addons\pupstats\`:
   - `pupstats.lua`
   - `PupData.lua`
   - `PupEngine.lua`
   - `PupView.lua`
3. In game, run `/addon load pupstats`.
4. To load it at startup, add `/addon load pupstats` to your Ashita default script.

## Usage

Drag the display with the mouse to move it. Position is saved.

| Command | Description |
|---------|-------------|
| `/pupstats` | Show / hide the display |
| `/pupstats print` | Print totals to chat |
| `/pupstats mode [normal\|compact]` | Switch layout (no argument toggles) |
| `/pupstats sections` | Toggle the Offense/Magic/Defense headings (normal mode) |
| `/pupstats size <6-40>` | Font size (default 12) |
| `/pupstats lock` | Lock / unlock dragging |
| `/pupstats repair <0-100>` | Your Repair Potency % from gear (default 0; scales oil regen) |
| `/pupstats debug` | Print category/param of your own actions (to verify Repair detection) |

## Regenerating PupData.lua

`PupData.lua` is generated, do not edit it by hand. To rebuild it from the source tables:

```
pip install lupa
python build_pupdata.py
```

This reads `PUP-Attachments.lua` and `PUP-Map.lua` from the same folder and writes `PupData.lua`.

## Known limitations

- Burden and Overload thresholds are server-side and not readable from the client.
- Repair Potency from gear cannot be read client-side, so set it manually with `/pupstats repair`.
- The Dark maneuver stat bonus has not been observed in packet logs yet.
- Head element capacities are informational and not era-verified.

## Credits

Made by Jowston.
