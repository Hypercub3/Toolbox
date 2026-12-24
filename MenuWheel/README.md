# MenuWheel 1.3

Roll the mouse wheel over a long Windows menu to scroll it without aiming for the tiny arrows at the top and bottom. The highlight follows the row under the pointer. Scrolling does not run the highlighted command.

Both editions work across applications. Choose one script and run it on its own.

| Edition | Download | When to use it |
| --- | --- | --- |
| [Tray 1.3.6](./MenuWheel.ahk) | [MenuWheel.ahk](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/MenuWheel/MenuWheel.ahk) | Manage exclusions, adjust speed and see when scrolling is paused. |
| [Silent](./MenuWheel-Silent.ahk) | [MenuWheel-Silent.ahk](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/MenuWheel/MenuWheel-Silent.ahk) | Scroll in every supported app with no tray icon or exclusion list. Press **Ctrl+Alt+Shift+F11** to exit. |

![Illustration of the sample menu scrolling three rows per wheel notch under a stationary pointer.](./demo.svg)

## Get started

1. Install [AutoHotkey v2](https://www.autohotkey.com/) on Windows.
2. Download one script above. If the browser displays the code, press **Ctrl+S** and keep the `.ahk` extension.
3. Exit any running copy of MenuWheel, then double-click the new script.
4. Open a menu with scroll arrows at both ends. Hold the pointer over a command and roll the wheel up or down without holding any modifier keys. Press **Esc** to dismiss the menu.

## Update both editions with PowerShell

Save [Update-MenuWheel.ps1](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/MenuWheel/Update-MenuWheel.ps1) in the same folder as the scripts. Open PowerShell 5.1 or later in that folder. Preview the changes with the first command and install them with the second.

```powershell
.\Update-MenuWheel.ps1 -CheckOnly
.\Update-MenuWheel.ps1
```

Each run checks the current files on the Toolbox `main` branch. It installs missing editions and replaces changed copies of `MenuWheel.ahk` and `MenuWheel-Silent.ahk`. To target a different existing folder, pass `-Folder 'C:\Tools\MenuWheel'`.

- The updater checks file contents against GitHub's Git object IDs. It stages downloads before installing them. If AutoHotkey v2 is installed at `%ProgramFiles%\AutoHotkey\v2\AutoHotkey64.exe`, it also validates each downloaded script.
- The updater validates downloads in the Windows temporary directory. It opens the existing scripts for writing and verifies backups under `Backups\MenuWheel` before changing their contents. **Edits made directly to either script are replaced.** Reapply any custom settings from the backup. The separate exclusion list and icon cache are untouched.
- If Windows reports a temporary file lock, the updater retries for up to 17 seconds per operation. If the lock persists, close the program using the named file or wait for sync to finish, then rerun the updater. If a write fails, the updater attempts to restore the original contents.
- Exit and relaunch the edition you use after an update. The updater runs on demand and never starts or stops either edition.

[Review the updater source](./Update-MenuWheel.ps1)

**Upgrading an older updater:** If you see an error mentioning `File.Replace` or `Exception calling "Replace"`, download the current [Update-MenuWheel.ps1](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/MenuWheel/Update-MenuWheel.ps1) over your old copy and run it again. The updater only refreshes the two AutoHotkey scripts.

## Where it works

MenuWheel checks the popup itself, regardless of which program opened it. Try any of these places when the menu is taller than the available screen space.

- Right-click a file or folder in File Explorer, Everything or another file manager.
- Right-click a file inside an **Open** or **Save As** dialog.
- Open a long **Bookmarks**, **Favorites** or application submenu that uses the native Windows menu system.

The popup must be a classic Windows menu (window class `#32768`) with native overflow arrows and at least one hidden item. Custom menus, ordinary lists, the file list in a dialog and menus that fit on screen keep their normal scrolling behavior. Some browsers draw their own bookmarks menus.

## Tray icons

| Icon | State |
| --- | --- |
| ![Mint menu lines](./icons/active.png) | **Running.** The wheel scrolls supported menus except in excluded apps. |
| ![Amber pause bars](./icons/paused.png) | **Paused.** Select **Resume scrolling** to start scrolling again. |

The tray and command icons are built into `MenuWheel.ahk`. The PNGs are documentation previews. The speed submenu marks the selected value with a mint checkmark. The active program and excluded apps keep their own icons when available.

## Exclude apps in the tray edition

The list starts empty. If an app already scrolls its menus or behaves unexpectedly, you can leave scrolling to that app.

### Exclude or include the active program

1. Bring the program to the foreground, then right-click the MenuWheel tray icon.
2. Find the app's icon and executable name in the menu. If the icon is unavailable, a window symbol appears beside the name.
3. Select **Exclude current program (Everything.exe)** to turn off MenuWheel for Everything, for example. The change is saved immediately without a confirmation prompt.

To undo, reopen the tray menu with the same program active and select **Include current program (Everything.exe)**. This removes the exclusion. If scrolling is paused, select **Resume scrolling** to resume.

MenuWheel remembers the most recent app before the tray took focus. If the name is unexpected, reactivate the intended window or use **Excluded apps → Edit list...**. When MenuWheel cannot identify a program, the command is disabled. Changes to `explorer.exe` affect all File Explorer windows.

### Review excluded apps

Right-click the tray icon and open **Excluded apps**. The number in parentheses is the count of saved exclusions. The submenu lists them alphabetically, including apps that are closed.

Each entry shows the application's icon when available. For a portable app with a generic icon, bring the app to the foreground once or use **Edit list... → Browse...** to select its executable and save. If the executable has no usable icon, MenuWheel shows a matching window symbol.

Select **Include Everything.exe**, for example, to remove that exclusion immediately. The count and the active program command update together. When the list is empty, the submenu shows **No excluded apps**.

### Add or remove apps manually

1. Right-click the MenuWheel tray icon and choose **Excluded apps → Edit list...**.
2. Choose **Browse...** to pick an executable, or enter one executable name per line. For example, enter `Everything.exe` to skip menus hosted by that process.
3. Select **Save**. The change takes effect immediately and survives a restart.

Names match the process that owns the menu. Matching ignores capitalization and applies to every copy of that executable name, regardless of folder. Use the exact name from Task Manager's **Details** tab. For example, `Everything.exe` and `Everything64.exe` are separate names. Paths and wildcards are not accepted.

To enable an app again, remove its line and save. To enable every app, clear the list and save. **Cancel** or **Esc** discards unsaved edits.

The tray edition creates `%APPDATA%\MenuWheel\Exclusions.txt` when you save. It also caches local executable paths for excluded apps in `%LOCALAPPDATA%\MenuWheel\IconPaths.txt` so their icons can appear after a restart. Deleting the icon cache leaves the exclusions intact. Silent uses neither file.

## Tray controls

| Option | Action |
| --- | --- |
| **Try a long menu** | Open a 160-item sample. Scroll, then press **Esc** to close it. |
| **Rows per notch** | Choose 1, 3 or 5 rows. The default is 3. |
| **Exclude current program** / **Include current program** | Show the app’s icon and executable name. Click once to toggle its saved exclusion. |
| **Excluded apps** | Review the list, include an app with one click or select **Edit list...** to make several changes. |
| **Pause scrolling** / **Resume scrolling** | Amber pause bars stop scrolling. The mint play button resumes it. |
| **Exit MenuWheel** | Stop the tray edition. |

Speed and pause settings reset on exit. In Silent, change `rows := 3` near the top of the script and restart it to adjust speed. **Ctrl+Alt+Shift+F11** stops only MenuWheel Silent.

## Troubleshooting

- **No movement** — Check for arrows at both ends. In the tray edition, make sure scrolling is active and the app is absent from **Excluded apps**. Test **Try a long menu** to check the wheel independently of the app.
- **Scrolling paused on startup** — The tray edition could not load its saved exclusions. Check the file shown in the warning, correct the list, then restart the script.
- **Only one program fails** — It may draw a custom menu or run at a higher privilege level. MenuWheel skips menus it cannot access.

Neither edition adds itself to startup. To uninstall, exit MenuWheel and delete the script. If you saved exclusions, you can also delete the exclusions file and icon cache.

[Back to Toolbox](../)
