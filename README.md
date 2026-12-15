# ShieldsUp

A World of Warcraft 1.12.1 addon, made for the Kronos private server.

ShieldsUp shows how much absorb is left on every absorb shield on you on one small bar:
mage, priest and warlock shields, Spellstones, protection potions and items.
Each shield gets its own colored part of the bar, with a timer, and the bar counts
down as hits are absorbed.

ShieldsUp needs **nampower** to read the absorbed amounts, and nampower needs the
**VanillaFixes** launcher to load it.

### Bars for every class

Each class with its own shields, in the first four bar styles:

![Bars for every class](docs/classes-overview.png)

### All 12 bar styles

![Bar styles](docs/bar-styles.png)

### Settings window

![Settings window](docs/settings-window.png)

## Download

Get the latest `ShieldsUp-vXX.zip` from the [Releases page](https://github.com/Smopraq/ShieldsUp/releases).
The zip holds everything you need except VanillaFixes:

- `ShieldsUp` folder (the addon)
- `nampower.dll` and `nampower-LICENSE.txt`
- `NampowerSettings` folder (optional settings window for nampower)
- `INSTALL.txt` (the same steps as below)

## Install

Your "WoW folder" is the folder that has `WoW.exe` in it.

1. Download `ShieldsUp-v16.zip` from the [Releases page](https://github.com/Smopraq/ShieldsUp/releases) and unzip it.
2. Download VanillaFixes from https://github.com/hannesmann/vanillafixes/releases and unzip it.
3. Copy these 3 files into your WoW folder:
   - `VanillaFixes.exe` (from VanillaFixes)
   - `VfPatcher.dll` (from VanillaFixes)
   - `nampower.dll` (from ShieldsUp)
4. In your WoW folder, open `dlls.txt` and add this line. If the file is not there, make a new text file with that name.
   ```
   nampower.dll
   ```
5. Copy the `ShieldsUp` folder into `WoW folder\Interface\AddOns`.
6. From now on, start the game with `VanillaFixes.exe` instead of `WoW.exe`.

**Optional:** to change nampower's own settings in game, also copy the `NampowerSettings` folder into `WoW folder\Interface\AddOns`.

More about nampower: [Emyrk's nampower](https://github.com/Emyrk/nampower/releases) and the [Kronos nampower guide](https://kronos.chronicleclassic.com/upload#install-nampower).

## Using ShieldsUp

- Settings window: click the ShieldsUp button on the minimap, or type `/su`.
  There you pick one of 12 bar styles and switch "Lock bar in place",
  "Show timers" and "Show icons" on or off. Drag the minimap button to move it around the minimap.
- `/su l` lock or unlock the bar (unlocked: drag it with the left mouse button)
- `/su t` show or hide the seconds left on each shield

## Credits

- **ShieldsUp** by Smopraq (L).
- **nampower** by namreeb and contributors; the version used here is Emyrk's fork:
  https://github.com/Emyrk/nampower. `nampower.dll` is shared under its own license,
  see `nampower-LICENSE.txt` in the release zip.
- **NampowerSettings** by Emyrk: https://github.com/Emyrk/nampowersettings
  (included in the release zip unchanged).
- **VanillaFixes** by hannesmann: https://github.com/hannesmann/vanillafixes (not included, download it from there).
