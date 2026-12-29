# Installs the "Prepend Media Created Date" context menu entry for the current user (no admin required).
$ErrorActionPreference = 'Stop'

$sourceScript = Join-Path $PSScriptRoot 'PrependMediaDate.ps1'
$targetDir = 'C:\Scripts'
$targetScript = Join-Path $targetDir 'PrependMediaDate.ps1'

if (-not (Test-Path -LiteralPath $sourceScript)) {
    throw "PrependMediaDate.ps1 not found next to Install.ps1."
}

if (-not (Test-Path -LiteralPath $targetDir)) {
    New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
}

Copy-Item -LiteralPath $sourceScript -Destination $targetScript -Force

$regKey = 'HKCU:\Software\Classes\*\shell\PrependMediaDate'
$cmdKey = "$regKey\command"
New-Item -Path $regKey -Force | Out-Null
Set-ItemProperty -LiteralPath $regKey -Name '(default)' -Value 'Prepend Media Created Date'
Set-ItemProperty -LiteralPath $regKey -Name 'Icon' -Value 'imageres.dll,-5301'
Set-ItemProperty -LiteralPath $regKey -Name 'MultiSelectModel' -Value 'Player'

New-Item -Path $cmdKey -Force | Out-Null
Set-ItemProperty -LiteralPath $cmdKey -Name '(default)' -Value 'powershell.exe -WindowStyle Hidden -NoProfile -ExecutionPolicy Bypass -File "C:\Scripts\PrependMediaDate.ps1" -Path "%1"'

Write-Host "Installed 'Prepend Media Created Date' context menu entry." -ForegroundColor Green
Write-Host "Script installed to: $targetScript"
