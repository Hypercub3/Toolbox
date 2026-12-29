# Start Menu Shortcut Creator

Send any file from File Explorer to your Windows Start Menu Programs folder with a custom shortcut name. Works from the **Send to** menu or by dragging and dropping a file onto the `.bat` script.

[Download Start Menu Programs (create shortcut).bat](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/StartMenuShortcutCreator/Start%20Menu%20Programs%20(create%20shortcut).bat) · [Back to Toolbox](../)

![Right-click a file in File Explorer, choose Send to Start Menu Programs (create shortcut), enter a shortcut name, and the shortcut is created in Start Menu Programs.](./demo.svg)

Full technical reference is also available in [shortcut-docs.md](./shortcut-docs.md).

## Get started

1. Download [Start Menu Programs (create shortcut).bat](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/StartMenuShortcutCreator/Start%20Menu%20Programs%20(create%20shortcut).bat).
2. Press **Win + R**, type `shell:sendto`, and press **Enter**.
3. Move the `.bat` file into the opened **SendTo** folder (you can rename it to whatever label you want in the **Send to** menu).

## Usage

1. Right-click any executable or file in File Explorer.
2. Open **Send to** and click **Start Menu Programs (create shortcut)**.
3. Enter a custom name in the prompt (or press **Enter** to keep the original filename).
4. A `.lnk` shortcut preserving the file's working directory is created in `%APPDATA%\Microsoft\Windows\Start Menu\Programs`.

## Customize the destination

To save shortcuts somewhere else, edit the `DEST_FOLDER` line near the top of the `.bat` file:

```batch
set "DEST_FOLDER=%appdata%\Microsoft\Windows\Start Menu\Programs"
```
