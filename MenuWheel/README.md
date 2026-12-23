# MenuWheel 1.1

Scroll a long, classic File Explorer menu without moving the pointer to the tiny arrows at the top or bottom. Keep the pointer over the list and roll the wheel. The item under the pointer stays highlighted as the list moves. Scrolling never runs a menu command.

[Download MenuWheel.ahk](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/MenuWheel/MenuWheel.ahk) · [View source](./MenuWheel.ahk) · [Back to Toolbox](../)

![Illustration of the sample menu scrolling three rows per wheel notch under a stationary pointer.](./demo.svg)

## Get started

1. Install [AutoHotkey v2](https://www.autohotkey.com/) on Windows.
2. Download **MenuWheel.ahk** above. If your browser displays the script, press **Ctrl+S** and save it with the `.ahk` extension.
3. Double-click **MenuWheel.ahk**. Look for its icon in the system tray, including the hidden icons menu.
4. Right-click the tray icon and choose **Try a long menu**. Move the pointer over the 160-item sample menu, scroll in either direction, then press **Esc** to close it.

## Use it in File Explorer

Open a classic menu or submenu that is too tall to fit on screen. Look for scroll arrows at the top and bottom. With the pointer over the menu, roll the wheel without holding any modifier keys.

MenuWheel handles classic popup menus owned by `explorer.exe` and its own sample menu. Menus that fit on screen, modern menus and menus in other apps are outside its scope.

## Tray controls

| Right-click option | Action |
| --- | --- |
| **Try a long menu** | Open the sample without having to find a long Explorer menu. |
| **Rows per notch** | Choose 1, 3 or 5 rows. The default is 3. |
| **Pause scrolling** | Select once to pause, then again to resume. |
| **Exit MenuWheel** | Stop the script. |

Settings reset when you exit. MenuWheel makes no registry changes and does not add itself to startup. To remove it, exit the script and delete `MenuWheel.ahk`.

## If the wheel does nothing

Check that **Pause scrolling** is unchecked and try the sample menu. If the sample scrolls, check whether the original menu belongs to File Explorer and shows both scroll arrows. On Windows 11, try **Show more options** to open the classic context menu.
