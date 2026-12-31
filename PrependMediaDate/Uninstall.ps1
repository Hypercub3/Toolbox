# Leave the project and any old standalone copy intact.
$ErrorActionPreference = 'Stop'
[Microsoft.Win32.Registry]::CurrentUser.DeleteSubKeyTree('Software\Classes\*\shell\PrependMediaDate', $false)
Write-Host "Uninstall complete." -ForegroundColor Green
