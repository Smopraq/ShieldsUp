# ShieldsUp

A World of Warcraft 1.12.1 addon, made for the Kronos private server.

ShieldsUp shows how much absorb is left on every absorb shield on you on one small bar:
mage, priest and warlock shields, Spellstones, protection potions and items.
Each shield gets its own colored part of the bar, with a timer, and the bar counts
down as hits are absorbed.

## Install

**1. Find.** Start WoW, press **Ctrl + Shift + Esc**, right-click **WoW**, click **Open file location**. That's your WoW folder. Close WoW.

**2. Download.** Get **ShieldsUp-v16.zip** from [Releases](https://github.com/Smopraq/ShieldsUp/releases).

**3. Unzip.** Right-click the zip, **Extract All**, **Browse** to your WoW folder, **Extract**, **Replace**.

**4. Play.** Start the game with **VanillaFixes** in your WoW folder. Right-click it, **Send to**, **Desktop** for a shortcut.

**Done** when the ShieldsUp button shows on your minimap.

<details>
<summary>Good to know</summary>

- **Twinstar Launcher?** Keep it for updates. Play with VanillaFixes.
- **Antivirus warning?** Known false alarm. Click **More info**, **Run anyway**.
- **Own dlls.txt?** Click **Skip** for it and add the line `nampower.dll`.
- **WoW won't start?** Search **This PC** for `WoW.exe` to find the folder.

</details>

<details>
<summary>What's in the zip</summary>

| File | What it does |
|---|---|
| `VanillaFixes.exe`, `VfPatcher.dll` | starts WoW with nampower (VanillaFixes 1.5.3) |
| `nampower.dll`, `dlls.txt` | tells ShieldsUp how much your shield absorbed |
| `Interface\AddOns\ShieldsUp` | the addon |
| `Interface\AddOns\NampowerSettings` | optional nampower settings |
| `ShieldsUp licenses` | install guide and licenses |

</details>

### Bars for every class

Each class with its own shields, in the first four bar styles:

![Bars for every class](docs/classes-overview.png)

### All 12 bar styles

![Bar styles](docs/bar-styles.png)

### Settings window

![Settings window](docs/settings-window.png)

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
- **VanillaFixes** by hannesmann: https://github.com/hannesmann/vanillafixes (version 1.5.3 included unchanged, MIT license).
