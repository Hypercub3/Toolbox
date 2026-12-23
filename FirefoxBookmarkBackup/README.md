# Firefox Bookmark Backup

Save a dated copy of your Firefox bookmarks. For a single HTML export, [download the run-once HTML script](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/FirefoxBookmarkBackup/ColonCount/FirefoxBookmarkBackupOnceHTML.ahk). For a Firefox backup alongside the HTML file, choose a **Both** script.

## Choose a script

Each script runs independently. Download just the one you need.

| Download | How it runs | Output | Search |
| --- | --- | --- | --- |
| [FirefoxBookmarkBackup.ahk](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/FirefoxBookmarkBackup/FirefoxBookmarkBackup.ahk) | System tray | HTML | `.` |
| [FirefoxBookmarkBackupOnce.ahk](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/FirefoxBookmarkBackup/FirefoxBookmarkBackupOnce.ahk) | Run once | HTML | `.` |
| [FirefoxBookmarkBackupOnceBoth.ahk](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/FirefoxBookmarkBackup/FirefoxBookmarkBackupOnceBoth.ahk) | Run once | HTML + JSON | `.` |
| [ColonCount/FirefoxBookmarkBackupOnceBoth.ahk](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/FirefoxBookmarkBackup/ColonCount/FirefoxBookmarkBackupOnceBoth.ahk) | Run once | HTML + JSON | `:` |
| [ColonCount/FirefoxBookmarkBackupOnceHTML.ahk](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/FirefoxBookmarkBackup/ColonCount/FirefoxBookmarkBackupOnceHTML.ahk) | Run once | HTML | `:` |

The two **Both** scripts have the same filename. If you keep both, save the colon version in its own `ColonCount` folder.

## Run a backup

1. Install [AutoHotkey v2](https://www.autohotkey.com/) (64-bit) on 64-bit Windows. The scripts use English Firefox menus and an English Windows Save dialog.
2. Open a normal Firefox window in the profile you want to back up. Double-click the downloaded `.ahk` file.
3. A run-once script starts immediately and exits when finished. The tray script waits until you click its icon, choose **Back up now**, or press **Ctrl+Alt+Shift+B**. Right-click the icon for **Open backups** or **Exit**.
4. Leave the keyboard and mouse alone while Firefox opens the Library and saves the files. If prompted for a count, enter the number of selected search results. Cancel if unsure.

## Find or change the backup folder

The script creates **Firefox Bookmark Backups** in your Windows Documents folder. A typical filename is `bookmarks-2026-12-22 (123).html`. If the name is taken, the script adds a suffix such as ` - 2` to avoid overwriting a backup.

To change the folder, edit the line near the top of the script and save it. Restart the tray script after editing.

```ahk
BackupFolder := A_MyDocuments "\Firefox Bookmark Backups"
```

For a fixed location, use a line like `BackupFolder := "D:\Backups\Firefox"`. Omit the trailing backslash.

## How the count works

Firefox exports the full collection. The number in parentheses counts Library search matches. A period (`.`) commonly matches domain names, while a colon (`:`) commonly matches URL prefixes such as `https:`. The searches can return different totals. Neither guarantees an exact count of exported links.

Each script checks the HTML format and requires at least as many links as search matches. The **Both** scripts also check the JSON backup and compare its bookmark count with the HTML link count. If a check fails, inspect any `pending-` files and retry without editing bookmarks or switching windows.

[Back to Toolbox](../)
