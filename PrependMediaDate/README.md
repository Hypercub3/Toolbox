# Prepend Media Date

Right-click one or more media files in Windows File Explorer and select **Prepend Media Created Date** to prepend each file's media creation timestamp in `yyyy.MM.dd-HH.mm` format (local time).

[Download PrependMediaDate.ps1](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/PrependMediaDate/PrependMediaDate.ps1) · [Install.ps1](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/PrependMediaDate/Install.ps1) · [Uninstall.ps1](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/PrependMediaDate/Uninstall.ps1) · [Back to Toolbox](../)

![Right-click MyClip.mp4 in File Explorer, choose Prepend Media Created Date, and the file is renamed to 2026.12.25-02.08 MyClip.mp4.](./demo.svg)

## Get started

No administrator privileges are required. The installer registers the menu under `HKEY_CURRENT_USER` and runs `PrependMediaDate.ps1` directly from its project folder. Keep that folder available. Changes to the local script take effect on the next use, including changes synced by Dropbox. If you move the folder, run the installer again.

1. Download [PrependMediaDate.ps1](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/PrependMediaDate/PrependMediaDate.ps1) and [Install.ps1](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/PrependMediaDate/Install.ps1) into the same folder.
2. Run the installer from PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File .\Install.ps1
```

3. Right-click any media file (or selection of files) in File Explorer and choose **Prepend Media Created Date**.

To upgrade an existing installation, run the installer above once from your permanent project folder. It replaces the previous menu command and leaves the old copy in `C:\Scripts` untouched.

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

Run [Uninstall.ps1](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/PrependMediaDate/Uninstall.ps1):

```powershell
powershell -ExecutionPolicy Bypass -File .\Uninstall.ps1
```

Or double-click [Uninstall_PrependMediaDate_Menu.reg](./Uninstall_PrependMediaDate_Menu.reg). Both methods remove only the menu entry. If you have an unused standalone copy at `C:\Scripts\PrependMediaDate.ps1`, you can delete it separately.
