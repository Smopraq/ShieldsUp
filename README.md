# ShieldsUp

Every absorb shield on you, each on its own bar. For WoW 1.12.1 on Kronos.

![Settings window with the 3 skins and both orientations](docs/settings-window.png)

## Install

**1. Download** [ShieldsUp-v23.zip](https://github.com/Smopraq/ShieldsUp/releases).

**2. Unzip** the zip into your WoW folder (the one with WoW.exe). Click **Replace** if asked.

**3. Start** the game with **VanillaFixes.exe** from now on, not WoW.exe or the launcher. Otherwise ShieldsUp will not work.

**4. Click OK** when a box asks to load nampower.dll. It only asks the first time.

You'll know it worked when the ShieldsUp button is on your minimap.

### Problems?

- **Antivirus warning:** known false alarm for VanillaFixes. Click **More info**, then **Run anyway**.
- **You already have your own dlls.txt:** click **Skip** for it, then add the line `nampower.dll` to yours.
- **Can't find your WoW folder?** Search **This PC** for `WoW.exe`.

## Commands

`/su` settings · `/su l` lock the bar · `/su t` shield timers

## Settings

**Open** with `/su` or the minimap button.

**Skin:** click one of the 3 bars.

**Orientation:** Horizontal or Vertical.

**Size:** Bar scale and Bar height sliders.

**Switches:** Shield timers, Show items and consumables, Lock position, Hide out of combat.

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
