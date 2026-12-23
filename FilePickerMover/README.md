# File Picker Mover 1.0.0

Already have the right folder open in File Explorer? Switch to that window and back to **Save As**, **Open**, or **Select Folder**. The dialog switches to the same folder. File Picker Mover never moves files or confirms a dialog for you.

[Download FilePickerMover.exe](https://github.com/Hypercub3/File-Picker-Mover/releases/download/v1.0.0/FilePickerMover.exe) · [View source](https://github.com/Hypercub3/File-Picker-Mover) · [Back to Toolbox](../)

![Save As starts in Documents. After you visit Projects in File Explorer and return, Save As shows Projects with the file name unchanged.](./demo.svg)

## Get started

1. On **64-bit Windows (x64)**, download **FilePickerMover.exe** and keep it in a permanent folder. The app includes its .NET runtime and needs no installer.
2. Double-click the executable. Look for a yellow folder with a blue arrow in the notification area. Check the hidden icons if needed.
3. Open **Save As** in another app and leave the dialog open.
4. Switch to File Explorer and open the folder you want. If it’s already open, just switch to that window. Selecting a subfolder without opening it leaves you in the parent folder.
5. Return to **Save As**. Check the folder and file name, then choose **Save** or **Cancel**.

Each dialog follows the last Explorer folder you visited while that dialog was open. You can still browse in the dialog until you switch to Explorer again.

## Tray controls

Right-click the tray icon to **Pause**, **Enable**, open **Settings**, or **Exit**. Pausing clears pending folder changes and turns the icon gray. The app starts enabled each time you run it.

Double-click the icon to open **Settings**. **Start with Windows** is off by default. If you turn it on, clear the checkbox before moving or deleting the executable.

## If the folder stays the same

Try a local folder in a standard Windows dialog with an address bar. Custom pickers, apps running as administrator, and virtual locations such as **This PC** may not work. The app was tested on Windows 10. Windows 11 Explorer tabs are unverified.
