# MenuWheel 1.3

Roll the mouse wheel over a long Windows menu to scroll it without aiming for the tiny arrows at the top and bottom. The highlight follows the row under the pointer. Scrolling does not run the highlighted command.

Both editions work across applications. Choose one script and run it on its own.

| Edition | Download | When to use it |
| --- | --- | --- |
| [Tray 1.3.2](./MenuWheel.ahk) | [MenuWheel.ahk](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/MenuWheel/MenuWheel.ahk) | Exclude or include the active program, adjust speed, pause scrolling or try a sample menu. |
| [Silent](./MenuWheel-Silent.ahk) | [MenuWheel-Silent.ahk](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/MenuWheel/MenuWheel-Silent.ahk) | Scroll in every supported app with no tray icon or exclusion list. Press **Ctrl+Alt+Shift+F11** to exit. |

![Illustration of the sample menu scrolling three rows per wheel notch under a stationary pointer.](./demo.svg)

## Get started

1. Install [AutoHotkey v2](https://www.autohotkey.com/) on Windows.
2. Download one script above. If the browser displays the code, press **Ctrl+S** and keep the `.ahk` extension.
3. Exit any running copy of MenuWheel, then double-click the new script.
4. Open a menu with scroll arrows at both ends. Hold the pointer over a command and roll the wheel up or down without holding any modifier keys. Press **Esc** to dismiss the menu.

## Where it works

MenuWheel checks the popup itself, regardless of which program opened it. Try any of these places when the menu is taller than the available screen space.

- Right-click a file or folder in File Explorer, Everything or another file manager.
- Right-click a file inside an **Open** or **Save As** dialog.
- Open a long **Bookmarks**, **Favorites** or application submenu that uses the native Windows menu system.

The popup must be a classic Windows menu (window class `#32768`) with native overflow arrows and at least one hidden item. Custom menus, ordinary lists, the file list in a dialog and menus that fit on screen keep their normal scrolling behavior. Some browsers draw their own bookmarks menus.

## Exclude apps in the tray edition

The list starts empty. If an app already scrolls its menus or behaves unexpectedly, you can leave scrolling to that app.

### Exclude or include the active program

1. Bring the program to the foreground, then right-click the MenuWheel tray icon.
2. Check the executable name in the menu. For example, **Exclude current program (Everything.exe)** turns off MenuWheel for Everything. If it is already excluded, **Include current program (Everything.exe)** restores scrolling.
3. Select **Yes** to save the change. Select **No** to leave the list alone.

The command applies to the executable shown. Reopen the tray menu to see the opposite action. Including a program removes its exclusion. It does not override **Pause scrolling**.

MenuWheel remembers the most recent app before the tray took focus. If the name is unexpected, reactivate the intended window or use **Excluded apps...**. When MenuWheel cannot identify a program, the command is disabled. Changes to `explorer.exe` affect all File Explorer windows.

### Add or remove apps manually

1. Right-click the MenuWheel tray icon and select **Excluded apps...**.
2. Choose **Browse...** to pick an executable, or enter one executable name per line. For example, enter `Everything.exe` to skip menus hosted by that process.
3. Select **Save**. The change takes effect immediately and survives a restart.

Names match the process that owns the menu. Matching ignores capitalization and applies to every copy of that executable name, regardless of folder. Use the exact name from Task Manager's **Details** tab. For example, `Everything.exe` and `Everything64.exe` are separate names. Paths and wildcards are not accepted.

To enable an app again, remove its line and save. To enable every app, clear the list and save. **Cancel** or **Esc** discards unsaved edits.

The tray edition creates `%APPDATA%\MenuWheel\Exclusions.txt` when you save. Silent never reads or writes it.

## Tray controls

| Option | Action |
| --- | --- |
| **Try a long menu** | Open a 160-item sample. Scroll, then press **Esc** to close it. |
| **Rows per notch** | Choose 1, 3 or 5 rows. The default is 3. |
| **Exclude current program** / **Include current program** | Show the app’s executable name and toggle its saved exclusion after confirmation. |
| **Excluded apps...** | Edit the list of apps that keep their own scrolling behavior. |
| **Pause scrolling** | Select once to pause and again to resume. |
| **Exit MenuWheel** | Stop the tray edition. |

Speed and pause settings reset on exit. In Silent, change `rows := 3` near the top of the script and restart it to adjust speed. **Ctrl+Alt+Shift+F11** stops only MenuWheel Silent.

## Troubleshooting

- **No movement** — Check for arrows at both ends. In the tray edition, make sure scrolling is active and the app is absent from **Excluded apps...**. Test **Try a long menu** to check the wheel independently of the app.
- **Scrolling paused on startup** — The tray edition could not load its saved exclusions. Check the file shown in the warning, correct the list, then restart the script.
- **Only one program fails** — It may draw a custom menu or run at a higher privilege level. MenuWheel skips menus it cannot access.

Neither edition adds itself to startup. To uninstall, exit MenuWheel and delete the script. If you saved exclusions, you can also delete the exclusions file.

[Back to Toolbox](../)
