# Prepend Media Date

Right-click one or more media files in Windows File Explorer and select **Prepend Media Created Date** to prepend each file's media creation timestamp in `yyyy.MM.dd-HH.mm` format (local time).

[Install](#get-started) | [Uninstall](#uninstall) | [Back to Toolbox](../)

![Right-click MyClip.mp4 in File Explorer, choose Prepend Media Created Date, and the file is renamed to 2026.12.25-02.08 MyClip.mp4.](./demo.svg)

## Get started

1. Save [Install.cmd](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/PrependMediaDate/Install.cmd), [Install.ps1](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/PrependMediaDate/Install.ps1), and [PrependMediaDate.ps1](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/PrependMediaDate/PrependMediaDate.ps1) in the same permanent folder. If you already have the project folder, use it as is.
2. **Double-click Install.cmd** in File Explorer. No administrator privileges are required.
3. Right-click one or more files and choose **Prepend Media Created Date**.

The installer registers the menu under `HKEY_CURRENT_USER`. Explorer runs `PrependMediaDate.ps1` directly from this folder, so local edits and Dropbox updates take effect on the next use. If you move the folder, double-click `Install.cmd` again.

To upgrade an older installation, double-click `Install.cmd` once. This replaces the menu command and leaves the old copy in `C:\Scripts` untouched.

### Other installation options

To install from PowerShell, run this command in the project folder.

```powershell
powershell -ExecutionPolicy Bypass -File .\Install.ps1
```

For a standalone installation without automatic updates, copy `PrependMediaDate.ps1` to `C:\Scripts\PrependMediaDate.ps1` and double-click [Install_PrependMediaDate_Menu.reg](./Install_PrependMediaDate_Menu.reg).

## How it reads the date

1. Windows Shell `System.Media.DateEncoded` (videos/audio) and `System.Photo.DateTaken` (photos), converted from UTC to local time.
2. Windows Shell details fallback (`Media created` and `Date taken`).
3. Optional `ffprobe` (`creation_time` format or stream tag) when `ffprobe` is on `PATH`, covering containers Windows Shell does not parse (such as `.mkv`, `.webm`, `.mov`, and `.flac`).
4. If no media creation metadata is found, automatically uses the file's Windows creation date without prompting.

## Safeguards and customization

- **Idempotent**: Files that already start with the matching timestamp are left unchanged.
- **Collision-safe**: Appends `(2)`, `(3)`, etc. if a file with the target name already exists.
- **Multi-select**: Works on single or multiple selected files (`MultiSelectModel = Player`).
- **Format**: Edit `$DateFormat = "yyyy.MM.dd-HH.mm"` near the top of `PrependMediaDate.ps1` to change the timestamp format.

## Uninstall

Save [Uninstall.cmd](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/PrependMediaDate/Uninstall.cmd) and [Uninstall.ps1](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/PrependMediaDate/Uninstall.ps1) together, then **double-click Uninstall.cmd**. This removes the context menu entry and keeps your project files.

You can also run the following command from the folder containing `Uninstall.ps1`.

```powershell
powershell -ExecutionPolicy Bypass -File .\Uninstall.ps1
```

For a standalone installation, you can also double-click [Uninstall_PrependMediaDate_Menu.reg](./Uninstall_PrependMediaDate_Menu.reg). If you no longer need the copy at `C:\Scripts\PrependMediaDate.ps1`, you can delete it separately.
