# ShieldsUp

A World of Warcraft 1.12.1 addon, made for the Kronos private server.

ShieldsUp shows how much absorb is left on every absorb shield on you on one small bar:
mage, priest and warlock shields, Spellstones, protection potions and items.
Each shield gets its own colored part of the bar, with a timer, and the bar counts
down as hits are absorbed.

Installing takes about 5 minutes: see [Install](#install) below.

### Bars for every class

Each class with its own shields, in the first four bar styles:

![Bars for every class](docs/classes-overview.png)

### All 12 bar styles

![Bar styles](docs/bar-styles.png)

### Settings window

![Settings window](docs/settings-window.png)

## Install

This takes about 5 minutes. You only do it once.

ShieldsUp needs two helpers to work:
- **nampower**: a small extra file for the game that tells ShieldsUp how much damage your shield soaked up. It comes in the ShieldsUp download.
- **VanillaFixes**: a small program that starts WoW together with nampower. You download it separately.

### Step 1: Find your WoW folder

Your WoW folder is the folder with `WoW.exe` in it.
An easy way to find it: right-click the shortcut you use to start WoW and click **Open file location**.
Keep this folder open, you need it in the next steps.

### Step 2: Download ShieldsUp

1. Go to the [Releases page](https://github.com/Smopraq/ShieldsUp/releases).
2. Click **ShieldsUp-v16.zip** to download it.
3. Open your Downloads folder, right-click **ShieldsUp-v16.zip** and click **Extract All**, then **Extract**.

You now have a folder with `ShieldsUp`, `NampowerSettings`, `nampower.dll` and a few text files in it.

### Step 3: Download VanillaFixes

1. Go to the [VanillaFixes releases page](https://github.com/hannesmann/vanillafixes/releases).
2. Under the newest version, click the file that ends in **.zip** to download it.
3. Right-click that zip in your Downloads folder and click **Extract All**, then **Extract**.

### Step 4: Copy 3 files into your WoW folder

Copy these 3 files into your WoW folder (the one from step 1):

| File | Where you find it |
|---|---|
| `VanillaFixes.exe` | in the VanillaFixes folder from step 3 |
| `VfPatcher.dll` | in the VanillaFixes folder from step 3 |
| `nampower.dll` | in the ShieldsUp folder from step 2 |

If Windows asks to replace a file, click **Replace**.

### Step 5: Tell VanillaFixes to load nampower

1. Look in your WoW folder for a file called **dlls** (or **dlls.txt**).
   - **If it is there:** double-click it to open it in Notepad.
   - **If it is not there:** open **Notepad** from the Start menu.
2. Type this on its own line:
   ```
   nampower.dll
   ```
3. Click **File**, then **Save**.
   If you started a new file: save it in your WoW folder, as file name type `dlls.txt`, then click **Save**.

### Step 6: Copy ShieldsUp into your AddOns folder

1. In your WoW folder, open the **Interface** folder, then the **AddOns** folder.
2. Copy the **ShieldsUp** folder (from step 2) into it.

Check: inside AddOns you should now have a folder called `ShieldsUp`, and inside that a file called `ShieldsUp.toc`.
If you see `ShieldsUp\ShieldsUp\ShieldsUp.toc` instead, move the inner ShieldsUp folder up one level.

### Step 7: Start the game the new way

From now on, start WoW by double-clicking **VanillaFixes.exe** in your WoW folder, not WoW.exe.
Tip: right-click VanillaFixes.exe, click **Send to**, then **Desktop (create shortcut)**, and use that shortcut from now on.

### How you know it worked

- When you log in, the chat shows: `ShieldsUp: settings on the minimap button, /su l lock, /su t timer`
- A ShieldsUp button sits on the edge of your minimap.
- When you have a shield up and you get hit, the number on the bar goes down.

### Optional: NampowerSettings

NampowerSettings is a settings window for nampower itself. You don't need it for ShieldsUp.
To use it, copy the **NampowerSettings** folder (from step 2) into `Interface\AddOns` too, the same way as step 6.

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
