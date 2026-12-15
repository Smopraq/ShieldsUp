# ShieldsUp

A World of Warcraft 1.12.1 addon, made for the Kronos private server.

ShieldsUp shows how much absorb is left on every absorb shield on you on one small bar:
mage, priest and warlock shields, Spellstones, protection potions and items.
Each shield gets its own colored part of the bar, with a timer, and the bar counts
down as hits are absorbed.

Installing takes about 3 minutes: see [Install](#install) below.

### Bars for every class

Each class with its own shields, in the first four bar styles:

![Bars for every class](docs/classes-overview.png)

### All 12 bar styles

![Bar styles](docs/bar-styles.png)

### Settings window

![Settings window](docs/settings-window.png)

## Install

Everything is in one download. It takes about 3 minutes.

### 1. Find your WoW folder

1. Start WoW the way you always do.
2. Press **Ctrl + Shift + Esc** to open Task Manager.
3. Right-click **WoW** in the list and click **Open file location**.
4. A folder opens. This is your WoW folder. Keep it open.
5. Close WoW.

If WoW does not start, open File Explorer, search **This PC** for `WoW.exe`, right-click it and click **Open file location**.

### 2. Download ShieldsUp

Download **ShieldsUp-v16.zip** from the [Releases page](https://github.com/Smopraq/ShieldsUp/releases).

### 3. Unpack it into your WoW folder

1. Right-click **ShieldsUp-v16.zip** in your Downloads folder and click **Extract All**.
2. Click **Browse**, select your WoW folder and click **Extract**.
3. When Windows asks about existing files, click **Replace the files in the destination**.

### 4. Play

1. In your WoW folder, right-click **VanillaFixes** and click **Send to**, then **Desktop (create shortcut)**.
2. From now on, start the game with this new desktop icon.
3. The first time, VanillaFixes says it loads nampower. Click **OK**.

If you use the Twinstar Launcher, keep it for updates, but play with the VanillaFixes icon.

If Windows or your antivirus warns about VanillaFixes, it is a known false alarm, see the [VanillaFixes page](https://github.com/hannesmann/vanillafixes/releases). Click **More info**, then **Run anyway**.

### It worked if

- the chat says `ShieldsUp: settings on the minimap button, /su l lock, /su t timer` when you log in,
- a ShieldsUp button sits on your minimap,
- the number on the bar goes down when you get hit with a shield up.

### What's in the download

The zip has the same layout as your WoW folder, so every file lands in the right place.

| In the zip | What it is |
|---|---|
| `VanillaFixes.exe`, `VfPatcher.dll` | VanillaFixes 1.5.3, starts WoW with nampower |
| `nampower.dll` | nampower, tells ShieldsUp how much damage your shield absorbed |
| `dlls.txt` | VanillaFixes' list of what to load, unchanged, already lists nampower |
| `Interface\AddOns\ShieldsUp` | the ShieldsUp addon |
| `Interface\AddOns\NampowerSettings` | optional settings window for nampower |
| `ShieldsUp licenses` | install guide and licenses |

Already have your own `dlls.txt` for other mods such as SuperWoW? Click **Skip** for that file in step 3 and add a line `nampower.dll` to yours.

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
