#Requires -Version 5.1
<#
.SYNOPSIS
Updates MenuWheel.ahk and MenuWheel-Silent.ahk from Hypercub3/Toolbox.
.DESCRIPTION
Save beside the scripts, or specify -Folder. The updater
only changes the two named scripts. Restart the active edition afterwards.
.EXAMPLE
.\Update-MenuWheel.ps1 -CheckOnly
.EXAMPLE
.\Update-MenuWheel.ps1
#>
[CmdletBinding()]
param(
    [string] $Folder = $PSScriptRoot,
    [switch] $CheckOnly
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Get-MenuWheelBlobId([byte[]] $Bytes) {
    # Git hashes the header and the original bytes, including line endings.
    $header = [Text.Encoding]::ASCII.GetBytes("blob $($Bytes.Length)$([char]0)")
    $stream = [IO.MemoryStream]::new()
    try {
        $stream.Write($header, 0, $header.Length)
        $stream.Write($Bytes, 0, $Bytes.Length)
        $stream.Position = 0
        return (Get-FileHash -Algorithm SHA1 -InputStream $stream).Hash
    } finally {
        $stream.Dispose()
    }
}

function Get-MenuWheelLocalId([string] $Path) {
    if ([IO.File]::Exists($Path)) {
        return Get-MenuWheelBlobId -Bytes ([IO.File]::ReadAllBytes($Path))
    }
    return 'missing'
}

function Get-MenuWheelGitHub([string] $Endpoint) {
    $api = 'https://api.github.com/repos/Hypercub3/Toolbox'
    $headers = @{ Accept = 'application/vnd.github+json' }
    Invoke-RestMethod -UseBasicParsing -Uri "$api/$Endpoint" -Headers $headers -UserAgent 'MenuWheel-Updater' -TimeoutSec 45
}

$dir = Get-Item -LiteralPath $Folder
if (-not $dir.PSIsContainer -or $dir.PSProvider.Name -ne 'FileSystem') {
    throw 'Choose an existing folder on the file system.'
}
$root = $dir.FullName
$names = @('MenuWheel.ahk', 'MenuWheel-Silent.ahk')
Write-Host "Checking MenuWheel in $root"

# One listing pins both versions. All further downloads use immutable blob IDs.
$listing = Get-MenuWheelGitHub 'contents/MenuWheel?ref=main'
$updates = @()
foreach ($name in $names) {
    $matchesForFile = @($listing | Where-Object { $_.name -ceq $name -and $_.type -eq 'file' })
    if ($matchesForFile.Count -ne 1 -or $matchesForFile[0].sha -notmatch '^[0-9a-f]{40}$') {
        throw "GitHub did not return a unique file ID for $name."
    }
    $id = $matchesForFile[0].sha
    $path = Join-Path $root $name
    $oldId = Get-MenuWheelLocalId $path
    if ($oldId -eq $id) {
        Write-Host "$name is current." -ForegroundColor Green
        continue
    }
    $action = if ($oldId -eq 'missing') { 'install' } else { 'update' }
    if ($CheckOnly) { Write-Host "Would $action $name." }
    $updates += [pscustomobject]@{ Name = $name; Path = $path; Old = $oldId; New = $id }
}
if ($CheckOnly -or $updates.Count -eq 0) { return }

$stamp = Get-Date -Format 'yyyy-MM-dd_HH-mm-ss-fff'
$token = [guid]::NewGuid().ToString('N')
$stage = Join-Path $root ".MenuWheel-$token"
$backup = Join-Path $root "Backups\MenuWheel\$stamp-$($token.Substring(0, 6))"
$applied = @()
$ahk = Join-Path $env:ProgramFiles 'AutoHotkey\v2\AutoHotkey64.exe'
$validate = [IO.File]::Exists($ahk)
if (-not $validate) { Write-Warning 'AutoHotkey64 v2 was not found in Program Files. Skipping the optional syntax check.' }

[void][IO.Directory]::CreateDirectory($stage)
try {
    foreach ($item in $updates) {
        $blob = Get-MenuWheelGitHub "git/blobs/$($item.New)"
        if ($blob.encoding -ne 'base64' -or $blob.sha -ne $item.New) {
            throw "Unexpected response for $($item.Name)."
        }
        $bytes = [Convert]::FromBase64String($blob.content)
        if ((Get-MenuWheelBlobId -Bytes $bytes) -ne $item.New) {
            throw "Download verification failed for $($item.Name)."
        }
        $source = [Text.Encoding]::UTF8.GetString($bytes)
        if ($source -notmatch '(?m)^#Requires AutoHotkey v2' -or
            $source -notmatch '(?m)^; MenuWheel(?: Silent)? [0-9]') {
            throw "Unexpected script format for $($item.Name)."
        }
        $file = Join-Path $stage $item.Name
        [IO.File]::WriteAllBytes($file, $bytes)
        if ($validate) {
            $arguments = @('/ErrorStdOut', '/Validate', ('"{0}"' -f $file))
            $proc = Start-Process -FilePath $ahk -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru -RedirectStandardError "$file.err"
            if ($proc.ExitCode -ne 0) {
                $reason = [IO.File]::ReadAllText("$file.err")
                throw "AutoHotkey rejected $($item.Name). $reason"
            }
        }
        Write-Host "Verified $($item.Name)."
    }

    # Stage and check all downloads before making the first replacement.
    foreach ($item in $updates) {
        $file = Join-Path $stage $item.Name
        if ((Get-MenuWheelLocalId $item.Path) -ne $item.Old -or
            (Get-MenuWheelLocalId $file) -ne $item.New) {
            throw "A file changed during the update. Stopping at $($item.Name)."
        }
        if ($item.Old -eq 'missing') {
            [IO.File]::Move($file, $item.Path)
        } else {
            [void][IO.Directory]::CreateDirectory($backup)
            [IO.File]::Replace($file, $item.Path, (Join-Path $backup $item.Name))
        }
        $applied += $item
        if ((Get-MenuWheelLocalId $item.Path) -ne $item.New) {
            throw "Installed file verification failed for $($item.Name)."
        }
        Write-Host "Installed $($item.Name)." -ForegroundColor Green
    }
    if ([IO.Directory]::Exists($backup)) { Write-Host "Originals saved in $backup" }
    Write-Host 'Update complete. Exit and relaunch the MenuWheel edition you use.'
} catch {
    $failure = $_
    foreach ($item in $applied) {
        try {
            if ((Get-MenuWheelLocalId $item.Path) -ne $item.New) {
                throw "File has changed. Check the backup in $backup before replacing it."
            }
            if ($item.Old -eq 'missing') {
                [IO.File]::Delete($item.Path)
            } else {
                [IO.File]::Copy((Join-Path $backup $item.Name), $item.Path, $true)
            }
            Write-Warning "Rolled back $($item.Name)."
        } catch {
            Write-Warning "Could not roll back $($item.Name). $_"
        }
    }
    throw $failure
} finally {
    foreach ($name in $names) {
        $file = Join-Path $stage $name
        [IO.File]::Delete($file)
        [IO.File]::Delete("$file.err")
    }
    try { [IO.Directory]::Delete($stage, $false) }
    catch { Write-Warning "Check temporary folder $stage for leftover files." }
}
