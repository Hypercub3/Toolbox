# Copy Metadata

Right-click any file or folder in Windows File Explorer and open **Copy Metadata** to copy metadata fields straight to your clipboard using pure Windows Shell and PowerShell.

[Download CopyMeta.ps1](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/CopyMetadata/CopyMeta.ps1) · [Install_CopyMeta_Menu.reg](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/CopyMetadata/Install_CopyMeta_Menu.reg) · [uninstall_CopyMeta_Menu.reg](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/CopyMetadata/uninstall_CopyMeta_Menu.reg) · [Back to Toolbox](../)

![Right-click a file in File Explorer, open Copy Metadata, choose Media Created Date, and the formatted value is copied to your clipboard.](./demo.svg)

A full screen-recorded walkthrough is also available in [Demonstration.mp4](./Demonstration.mp4), and detailed technical notes are in [Copy Metadata Extension - Documentation.md](./Copy%20Metadata%20Extension%20-%20Documentation.md).

## Menu items

| Menu item | Files | Folders | Fallback logic |
| --- | --- | --- | --- |
| Title | Yes | No | `N/A` if empty |
| Media Created Date | Yes | Yes | Date Taken → Media Created → File Created |
| Media Dimensions | Yes | No | `N/A` for non-media |
| Media Duration | Yes | No | `N/A` for non-media |
| File / Folder Size | Yes | Yes | Recursive sum for folders |
| Date Created | Yes | Yes | File-system time |
| Date Modified | Yes | Yes | File-system time |
| Full Path | Yes | Yes | Absolute path |
| Copy All Info Block | Yes | Yes | Pre-formatted summary block |

## Get started

1. Download [CopyMeta.ps1](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/CopyMetadata/CopyMeta.ps1) and place it at `C:\Scripts\CopyMeta.ps1`.
2. Download and double-click [Install_CopyMeta_Menu.reg](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/CopyMetadata/Install_CopyMeta_Menu.reg) (requires administrator approval to write under `HKEY_CLASSES_ROOT`).
3. Right-click any file or folder in File Explorer and choose **Copy Metadata**.

## Customize the date format

Edit `$DateFormat` near the top of `C:\Scripts\CopyMeta.ps1`:

```powershell
$DateFormat = "yyyy-MM-dd HH:mm:ss"   # Default ISO format
# $DateFormat = "yyyy.MM.dd-HH.mm"    # Dot-separated compact format
# $DateFormat = "MM/dd/yyyy h:mm tt"  # US 12-hour format
```

## Uninstall

Double-click [uninstall_CopyMeta_Menu.reg](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/CopyMetadata/uninstall_CopyMeta_Menu.reg) and delete `C:\Scripts\CopyMeta.ps1`.
