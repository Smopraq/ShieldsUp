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

"WoW folder" below means the folder that holds `WoW.exe`.

### 1. Install VanillaFixes (the DLL loader)

1. Go to https://github.com/hannesmann/vanillafixes/releases
2. Download the latest release zip.
3. Put `VanillaFixes.exe` and `VfPatcher.dll` from that zip in your WoW folder.

### 2. Install nampower (version 4.5.0 or newer)

1. Put `nampower.dll` (in the ShieldsUp release zip) in your WoW folder.
   Newer versions: https://github.com/Emyrk/nampower/releases
   Kronos guide: https://kronos.chronicleclassic.com/upload#install-nampower
2. In your WoW folder, open `dlls.txt` (create it if it is not there) and add this line:
   ```
   nampower.dll
   ```
3. Optional: nampower's own settings window, NampowerSettings (in the release zip).
   Copy the `NampowerSettings` folder to `<WoW folder>\Interface\AddOns\NampowerSettings`.
   In game, right-click its minimap button to open it.
   ShieldsUp does not change any nampower setting, so the two do not get in each other's way.

### 3. Install ShieldsUp

1. Copy the `ShieldsUp` folder to `<WoW folder>\Interface\AddOns\ShieldsUp`
2. The result must be `<WoW folder>\Interface\AddOns\ShieldsUp\ShieldsUp.toc`

### 4. Start the game

Start the game with `VanillaFixes.exe` instead of `WoW.exe`.
VanillaFixes loads every DLL listed in `dlls.txt`, including nampower.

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
