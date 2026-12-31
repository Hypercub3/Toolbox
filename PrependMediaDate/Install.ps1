# Installs the "Prepend Media Created Date" context menu entry for the current user (no admin required).
$ErrorActionPreference = 'Stop'

$sourceScript = Join-Path $PSScriptRoot 'PrependMediaDate.ps1'
if (-not (Test-Path -LiteralPath $sourceScript -PathType Leaf)) {
    throw "PrependMediaDate.ps1 not found next to Install.ps1."
}

# Use the project file directly so edits apply on the next invocation.
$command = 'powershell.exe -WindowStyle Hidden -NoProfile -ExecutionPolicy Bypass -File "{0}" -Path "%1"' -f $sourceScript
$key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Software\Classes\*\shell\PrependMediaDate')
try {
    $key.SetValue('', 'Prepend Media Created Date')
    $key.SetValue('Icon', 'imageres.dll,-5301')
    $key.SetValue('MultiSelectModel', 'Player')
    $cmdKey = $key.CreateSubKey('command')
    try {
        $cmdKey.SetValue('', $command)
    } finally {
        $cmdKey.Dispose()
    }
} finally {
    $key.Dispose()
}

Write-Host "Explorer now runs $sourceScript" -ForegroundColor Green
