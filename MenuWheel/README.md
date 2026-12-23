# MenuWheel 1.1

Scroll a long, classic File Explorer menu without moving the pointer to the tiny arrows at the top or bottom. Keep the pointer over the list and roll the wheel. The item under the pointer stays highlighted as the list moves. Scrolling never runs a menu command.

| Edition | Download | Controls |
| --- | --- | --- |
| [Standard](./MenuWheel.ahk) | [MenuWheel.ahk](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/MenuWheel/MenuWheel.ahk) | Tray menu with speed, pause, sample and exit options |
| [Silent](./MenuWheel-Silent.ahk) | [MenuWheel-Silent.ahk](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/MenuWheel/MenuWheel-Silent.ahk) | No tray icon. Press **Ctrl+Alt+Shift+F11** to exit. |

Choose one edition. Each script works on its own. Exit the running edition before starting the other.

[Back to Toolbox](../)

![Illustration of the sample menu scrolling three rows per wheel notch under a stationary pointer.](./demo.svg)

## Get started

1. Install [AutoHotkey v2](https://www.autohotkey.com/) on Windows.
2. Download one script from the table. If the browser displays the code, press **Ctrl+S** and keep the `.ahk` extension.
3. Double-click the downloaded script.

### Silent edition

MenuWheel Silent starts without a tray icon and scrolls three rows per notch. To adjust the speed, edit `rows := 3` near the top of the script, save it and restart the script. Press **Ctrl+Alt+Shift+F11** to exit MenuWheel Silent. Other AutoHotkey scripts keep running.

### Standard edition

1. Look for its icon in the system tray, including the hidden icons menu.
2. Right-click the tray icon and choose **Try a long menu**. Move the pointer over the 160-item sample menu, scroll in either direction, then press **Esc** to close it.

## Use it in File Explorer

Open a classic menu or submenu that is too tall to fit on screen. Look for scroll arrows at the top and bottom. With the pointer over the menu, roll the wheel without holding any modifier keys.

MenuWheel handles classic popup menus owned by `explorer.exe` and its own sample menu. Menus that fit on screen, modern menus and menus in other apps are outside its scope.

## Tray controls (standard edition)

| Right-click option | Action |
| --- | --- |
| **Try a long menu** | Open the sample without having to find a long Explorer menu. |
| **Rows per notch** | Choose 1, 3 or 5 rows. The default is 3. |
| **Pause scrolling** | Select once to pause, then again to resume. |
| **Exit MenuWheel** | Stop the script. |

The standard edition resets its tray settings on exit. Neither edition changes the registry or adds itself to startup. To remove either edition, exit it and delete its script.

## If the wheel does nothing

Check that the menu belongs to File Explorer and shows both scroll arrows. In the standard edition, make sure **Pause scrolling** is unchecked and try the sample menu. On Windows 11, try **Show more options** to open the classic context menu.
