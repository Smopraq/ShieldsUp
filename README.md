# ShieldsUp

Every absorb shield on you, on one small bar. For WoW 1.12.1 on Kronos.

![Bars for every class](docs/classes-overview.png)

## Install

**1. Download** [ShieldsUp-v16.zip](https://github.com/Smopraq/ShieldsUp/releases).

**2. Unzip** it into your WoW folder. Click **Replace**.

**3. Play** with **VanillaFixes** from that folder.

<details>
<summary>Where is my WoW folder?</summary>

Start WoW, press **Ctrl + Shift + Esc**, right-click **WoW**, click **Open file location**. Close WoW.

</details>

<details>
<summary>Every click, step by step</summary>

1. Right-click the zip, **Extract All**, **Browse** to your WoW folder, **Extract**, **Replace the files in the destination**.
2. In your WoW folder, right-click **VanillaFixes**, **Send to**, **Desktop**. Play with that icon from now on.
3. You're done when the ShieldsUp button shows on your minimap.

</details>

<details>
<summary>Good to know</summary>

- **Twinstar Launcher?** Keep it for updates. Play with VanillaFixes.
- **Antivirus warning?** Known false alarm. Click **More info**, **Run anyway**.
- **Own dlls.txt?** Click **Skip** for it and add the line `nampower.dll`.
- **WoW won't start?** Search **This PC** for `WoW.exe` to find your WoW folder.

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

## Commands

`/su` settings · `/su l` lock the bar · `/su t` timers

## More pictures

<details>
<summary>All 12 bar styles</summary>

![Bar styles](docs/bar-styles.png)

</details>

<details>
<summary>Settings window</summary>

![Settings window](docs/settings-window.png)

</details>

## Credits

- **ShieldsUp**: Smopraq (L)
- **nampower**: namreeb and contributors, [Emyrk's fork](https://github.com/Emyrk/nampower)
- **NampowerSettings**: [Emyrk](https://github.com/Emyrk/nampowersettings)
- **VanillaFixes 1.5.3**: [hannesmann](https://github.com/hannesmann/vanillafixes), MIT license

Licenses are in the `ShieldsUp licenses` folder of the zip.
