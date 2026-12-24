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

function Invoke-MenuWheelFileIO([string] $Path, [scriptblock] $Operation) {
    # Windows sharing and byte-range locks can clear when a sync or scan ends.
    for ($attempt = 0; $attempt -le 12; $attempt++) {
        try {
            return (& $Operation)
        } catch {
            $cause = $_.Exception.GetBaseException()
            $code = $cause.HResult -band 0xFFFF
            if ($code -notin 32, 33) { throw }
            if ($attempt -ge 12) {
                throw "Windows still has a lock on '$Path'. Close the app using it or wait for sync to finish, then run the updater again."
            }
            if ($attempt -eq 0) { Write-Host "Waiting for Windows to release $Path ..." }
            Start-Sleep -Milliseconds ([Math]::Min(2000, 250 * ($attempt + 1)))
        }
    }
}

function Get-MenuWheelLocalId([string] $Path) {
    if (-not [IO.File]::Exists($Path)) { return 'missing' }
    Invoke-MenuWheelFileIO $Path {
        Get-MenuWheelBlobId -Bytes ([IO.File]::ReadAllBytes($Path))
    }
}

function Read-MenuWheelStream([IO.FileStream] $Stream) {
    $buffer = [IO.MemoryStream]::new()
    try {
        $Stream.Position = 0
        $Stream.CopyTo($buffer)
        return ,($buffer.ToArray())
    } finally {
        $buffer.Dispose()
    }
}

function Write-MenuWheelStream([IO.FileStream] $Stream, [byte[]] $Data, [string] $ExpectedId) {
    # Write before truncating. Keep the same handle for read-back verification.
    $Stream.Position = 0
    $Stream.Write($Data, 0, $Data.Length)
    $Stream.SetLength($Data.Length)
    $Stream.Flush($true)
    if ((Get-MenuWheelBlobId -Bytes (Read-MenuWheelStream $Stream)) -ne $ExpectedId) {
        throw "Verification failed for $($Stream.Name)."
    }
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
    $updates += [pscustomobject]@{
        Name = $name; Path = $path; Old = $oldId; New = $id
        Stream = $null; Original = $null; Download = $null; Started = $false
    }
}
if ($CheckOnly -or $updates.Count -eq 0) { return }

$stamp = Get-Date -Format 'yyyy-MM-dd_HH-mm-ss-fff'
$token = [guid]::NewGuid().ToString('N')
$stage = Join-Path ([IO.Path]::GetTempPath()) "MenuWheel-$token"
$backup = Join-Path $root "Backups\MenuWheel\$stamp-$($token.Substring(0, 6))"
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
            try { $exitCode = $proc.ExitCode } finally { $proc.Dispose() }
            if ($exitCode -ne 0) {
                $reason = [IO.File]::ReadAllText("$file.err")
                throw "AutoHotkey rejected $($item.Name). $reason"
            }
        }
        $item.Download = $bytes
        Write-Host "Verified $($item.Name)."
    }

    # Open every existing target file before modifying either one. Allow readers
    # without asking for delete access or giving up the write lock.
    foreach ($item in $updates) {
        if ($item.Old -eq 'missing') { continue }
        $item.Stream = Invoke-MenuWheelFileIO $item.Path {
            [IO.File]::Open($item.Path, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::Read)
        }
        Invoke-MenuWheelFileIO $item.Path {
            $item.Original = Read-MenuWheelStream $item.Stream
        }
        if ((Get-MenuWheelBlobId -Bytes $item.Original) -ne $item.Old) {
            throw "$($item.Name) changed while downloading. Run the updater again."
        }
    }

    # Make and verify every backup before writing the first script.
    foreach ($item in $updates) {
        if ($item.Old -eq 'missing') { continue }
        [void][IO.Directory]::CreateDirectory($backup)
        $backupFile = Join-Path $backup $item.Name
        [IO.File]::WriteAllBytes($backupFile, $item.Original)
        if ((Get-MenuWheelLocalId $backupFile) -ne $item.Old) {
            throw "Could not verify the backup of $($item.Name)."
        }
    }
    if ([IO.Directory]::Exists($backup)) { Write-Host "Originals saved in $backup" }

    foreach ($item in $updates) {
        if ($item.Old -eq 'missing') {
            # CreateNew refuses to overwrite a file created during the download.
            $item.Stream = Invoke-MenuWheelFileIO $item.Path {
                [IO.File]::Open($item.Path, [IO.FileMode]::CreateNew, [IO.FileAccess]::ReadWrite, [IO.FileShare]::Read)
            }
        }
        $item.Started = $true
        Invoke-MenuWheelFileIO $item.Path {
            Write-MenuWheelStream $item.Stream $item.Download $item.New
        }
    }
} catch {
    $failure = $_
    foreach ($item in $updates) {
        if (-not $item.Started) { continue }
        try {
            if ($item.Old -eq 'missing') {
                $item.Stream.Dispose()
                $item.Stream = $null
                $observed = Get-MenuWheelLocalId $item.Path
                if ($observed -eq $item.New -or $observed -eq (Get-MenuWheelBlobId -Bytes ([byte[]]@()))) {
                    [IO.File]::Delete($item.Path)
                } else {
                    throw "Check the incomplete new file at $($item.Path)."
                }
            } else {
                Invoke-MenuWheelFileIO $item.Path {
                    Write-MenuWheelStream $item.Stream $item.Original $item.Old
                }
            }
            Write-Warning "Rolled back $($item.Name)."
        } catch {
            Write-Warning "Could not roll back $($item.Name). Check $backup. $_"
        }
    }
    throw $failure
} finally {
    foreach ($item in $updates) {
        if ($null -ne $item.Stream) {
            try { $item.Stream.Dispose() }
            catch { Write-Warning "Could not close $($item.Path). $_" }
        }
    }
    # A locked validation file must not hide an installation error.
    try {
        foreach ($name in $names) {
            $file = Join-Path $stage $name
            [IO.File]::Delete($file)
            [IO.File]::Delete("$file.err")
        }
        [IO.Directory]::Delete($stage, $false)
    } catch {
        Write-Warning "Temporary files remain in $stage. $_"
    }
}

foreach ($item in $updates) {
    if ((Get-MenuWheelLocalId $item.Path) -ne $item.New) {
        throw "File changed after installation. Check $($item.Path) and $backup."
    }
    Write-Host "Installed and verified $($item.Name)." -ForegroundColor Green
}
Write-Host 'Update complete. Exit and relaunch the MenuWheel edition you use.'
