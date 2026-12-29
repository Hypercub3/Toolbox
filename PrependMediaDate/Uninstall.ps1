# Removes the "Prepend Media Created Date" context menu entry and C:\Scripts\PrependMediaDate.ps1.
$regKey = 'HKCU:\Software\Classes\*\shell\PrependMediaDate'
if (Test-Path -LiteralPath $regKey) {
    Remove-Item -LiteralPath $regKey -Recurse -Force
    Write-Host "Removed context menu registry entry." -ForegroundColor Yellow
}

$targetScript = 'C:\Scripts\PrependMediaDate.ps1'
if (Test-Path -LiteralPath $targetScript) {
    Remove-Item -LiteralPath $targetScript -Force
    Write-Host "Removed $targetScript." -ForegroundColor Yellow
}

Write-Host "Uninstall complete." -ForegroundColor Green
