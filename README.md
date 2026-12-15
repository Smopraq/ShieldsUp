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

It takes about 3 minutes. Everything you need is in one download.

### Step 1: Find your WoW folder

_The pictures below are drawings of the Windows screens; yours may look slightly different._

This is the folder where your game is installed. Pick the way that fits you:

**A. You start WoW with an icon on your desktop**

1. **Right-click** the icon you normally click to start WoW.
2. Click **Open file location**.
   (On Windows 11 you may first need to click **Show more options**.)

![Right-click the WoW icon, click Open file location](docs/install/1-open-file-location.png)

**B. You start WoW with the Twinstar Launcher (no WoW icon)**

1. Open the **Twinstar Launcher**.
2. Open the launcher's **settings**. Your WoW folder is listed there (it is the folder the launcher installed the game in).
3. Write down or copy that folder, then open it in File Explorer.

**C. Still not sure? Let Windows search for it**

1. Open **File Explorer** (the yellow folder icon on your taskbar).
2. Click **This PC** on the left.
3. In the search box at the top right, type `WoW.exe` and wait until the search finishes.
4. **Right-click** the result `WoW.exe` and click **Open file location**.

A folder opens. **You are in the right folder if you see a file called `WoW` (or `WoW.exe`) and a folder called `Interface`.**
Leave this folder open.

![The WoW folder has Interface and WoW.exe](docs/install/2-wow-folder.png)

> **Can't find it?** Click the Windows Start button, type `WoW.exe`, right-click the result and click **Open file location**.

### Step 2: Download ShieldsUp

1. Go to the [Releases page](https://github.com/Smopraq/ShieldsUp/releases).
2. Click **ShieldsUp-v16.zip**. It downloads to your **Downloads** folder.

### Step 3: Unpack it into your WoW folder

1. Open your **Downloads** folder.
2. **Right-click** `ShieldsUp-v16.zip` and click **Extract All...**

   ![Right-click the zip, click Extract All](docs/install/3-extract-all.png)
3. Click **Browse...** and pick your **WoW folder** from step 1. Click **Select Folder**.
4. Click **Extract**.

   ![Browse to your WoW folder, click Extract](docs/install/4-extract-to-wow.png)
5. If Windows asks about files that already exist, click **Replace the files in the destination**.

   ![Click Replace the files in the destination](docs/install/5-replace.png)

That's it, all files are now in the right place.

### Step 4: Start the game the new way

From now on, start WoW with **VanillaFixes** instead of your old icon:

1. In your WoW folder, **right-click** `VanillaFixes` (or `VanillaFixes.exe`).
2. Click **Send to**, then **Desktop (create shortcut)**.

   ![Right-click VanillaFixes, Send to, Desktop](docs/install/6-desktop-shortcut.png)
3. From now on, double-click that new icon on your desktop to play.

The first time, VanillaFixes shows a small message that it loads `nampower.dll`. Click **OK**.

> **Twinstar Launcher users:** keep using the launcher for updates, but to play, start the game with your new **VanillaFixes** desktop icon instead of **Play** in the launcher. ShieldsUp only works when the game was started through VanillaFixes.

> **Windows or your antivirus warns about VanillaFixes?** This is a known false alarm, explained on the [VanillaFixes page](https://github.com/hannesmann/vanillafixes/releases). On the blue Windows warning, click **More info**, then **Run anyway**.

### How you know it worked

- When you log in, the chat shows: `ShieldsUp: settings on the minimap button, /su l lock, /su t timer`
- A ShieldsUp button sits on the edge of your minimap.
- When you have a shield up and you get hit, the number on the bar goes down.

### What's in the download

The zip is laid out exactly like your WoW folder, so everything lands in the right place:

| In the zip | What it is |
|---|---|
| `VanillaFixes.exe`, `VfPatcher.dll` | VanillaFixes 1.5.3: starts WoW with nampower |
| `nampower.dll` | nampower: tells ShieldsUp how much damage your shield soaked up |
| `dlls.txt` | VanillaFixes' own list of what to load (unchanged, it already lists nampower) |
| `Interface\AddOns\ShieldsUp` | the ShieldsUp addon |
| `Interface\AddOns\NampowerSettings` | optional settings window for nampower |
| `ShieldsUp licenses` | licenses of nampower and VanillaFixes |

> **Already use other game mods** (like SuperWoW) with your own `dlls.txt`? Click **Skip** for `dlls.txt` in step 3, and make sure your own `dlls.txt` has a line `nampower.dll`.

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
