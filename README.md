# ShieldsUp

Every absorb shield on you, on one small bar. For WoW 1.12.1 on Kronos.

![Bars for every class](docs/classes-overview.png)

## Install

**1. Download** [ShieldsUp-v16.zip](https://github.com/Smopraq/ShieldsUp/releases).

**2. Find** your WoW folder: start WoW, press **Ctrl + Shift + Esc**, right-click **WoW**, click **Open file location**. Close WoW.

**3. Unzip** the zip into that folder. Click **Replace** if asked.

**4. Play** by double-clicking **VanillaFixes.exe** in that folder, not WoW.exe or the launcher.

You'll know it worked when the ShieldsUp button is on your minimap.

### Problems?

- **Antivirus warning:** known false alarm for VanillaFixes. Click **More info**, then **Run anyway**.
- **You already have your own dlls.txt:** click **Skip** for it, then add the line `nampower.dll` to yours.
- **Can't find the folder:** search **This PC** in File Explorer for `WoW.exe`.

## Commands

`/su` settings · `/su l` lock the bar · `/su t` timers

## More pictures

All 12 bar styles:

![Bar styles](docs/bar-styles.png)

Settings window:

![Settings window](docs/settings-window.png)

## Credits

- **ShieldsUp**: Smopraq (L)
- **nampower**: namreeb and contributors, [Emyrk's fork](https://github.com/Emyrk/nampower)
- **NampowerSettings**: [Emyrk](https://github.com/Emyrk/nampowersettings)
- **VanillaFixes 1.5.3**: [hannesmann](https://github.com/hannesmann/vanillafixes), MIT license

Licenses are in the `ShieldsUp licenses` folder of the zip.

## What's in the zip

| File | What it does |
|---|---|
| `VanillaFixes.exe`, `VfPatcher.dll` | starts WoW with nampower (VanillaFixes 1.5.3) |
| `nampower.dll`, `dlls.txt` | tells ShieldsUp how much your shield absorbed |
| `Interface\AddOns\ShieldsUp` | the addon |
| `Interface\AddOns\NampowerSettings` | optional nampower settings |
| `ShieldsUp licenses` | install guide and licenses |
