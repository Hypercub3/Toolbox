# Windows PowerShell launchers

When creating or updating a Windows utility that ships `Install.ps1` and
`Uninstall.ps1`, include matching double-click launchers in the same folder.
Check existing launchers for project-specific options before changing them.
Keep installation and removal logic in PowerShell. Each script must return a
nonzero exit code on failure so the launcher can report the result correctly.

## Generate the launchers

Render the template once per row. Replace both placeholders everywhere they
appear. Save the resulting files as ASCII with CRLF line endings.

| Output | `{{script}}` | `{{action}}` |
| --- | --- | --- |
| `Install.cmd` | `Install.ps1` | Installation |
| `Uninstall.cmd` | `Uninstall.ps1` | Uninstallation |

```bat
@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0{{script}}"
if errorlevel 1 (
    echo {{action}} failed. See the error above.
    pause
    exit /b 1
)
echo {{action}} complete. You can close this window.
pause
```

Keep the quoted `%~dp0` path so launching from another working directory or
a folder with spaces works. Use the PowerShell host required by the project.
Keep messages generic and leave errors visible. Do not change the machine's
execution policy or request elevation for per-user utilities.

## Document and verify

- In the README, lead with double-clicking `Install.cmd` and explain how to
  remove the utility with `Uninstall.cmd`. List the companion scripts and
  runtime files that must stay together. Include both launchers in releases.
- Copy only the launchers to a temporary folder with spaces. Create temporary
  `.ps1` stand-ins there that print their own filenames and exit with code 0
  or 1. Run each launcher from another directory with both outcomes. Check
  the script name, message, pause and exit code. Keep the real installation
  and registry untouched during this test.
