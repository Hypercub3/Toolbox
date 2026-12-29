param (
    [Parameter(Mandatory = $true)]
    [string]$Path,
    [switch]$NoPrompt
)

# --- CONFIGURATION: CUSTOMIZE TIMESTAMP FORMAT HERE ---
$DateFormat = "yyyy.MM.dd-HH.mm"
# ------------------------------------------------------

function Show-MessageBox {
    param(
        [string]$Text,
        [string]$Caption = "Prepend Media Created Date",
        [int]$Buttons = 0,
        [int]$Icon = 48
    )
    Add-Type -AssemblyName System.Windows.Forms -ErrorAction SilentlyContinue
    return [System.Windows.Forms.MessageBox]::Show($Text, $Caption, $Buttons, $Icon)
}

function Parse-ShellDateString {
    param([string]$DateString)
    if ([string]::IsNullOrWhiteSpace($DateString)) { return $null }
    # Strip invisible Unicode directional marks (e.g., LRM/RLM) inserted by Windows Shell
    $clean = ($DateString -replace '[^\x20-\x7E]', '').Trim()
    if ([string]::IsNullOrWhiteSpace($clean)) { return $null }
    $dt = [DateTime]::MinValue
    if ([DateTime]::TryParse($clean, [ref]$dt)) {
        return $dt
    }
    return $null
}

function Get-MediaCreationDate {
    param([string]$FilePath)

    # 1. Windows Shell ExtendedProperty (locale-independent, returns UTC DateTime)
    try {
        $dir = [System.IO.Path]::GetDirectoryName($FilePath)
        $leaf = [System.IO.Path]::GetFileName($FilePath)
        $shell = New-Object -ComObject Shell.Application
        $folder = $shell.Namespace($dir)
        if ($null -ne $folder) {
            $folderItem = $folder.ParseName($leaf)
            if ($null -ne $folderItem) {
                foreach ($propName in @("System.Media.DateEncoded", "System.Photo.DateTaken")) {
                    $val = $folderItem.ExtendedProperty($propName)
                    if ($val -is [DateTime] -and $val.Year -gt 1900) {
                        return [DateTime]::SpecifyKind($val, [DateTimeKind]::Utc).ToLocalTime()
                    }
                }

                # 2. Fallback to localized Shell details (208 = Media created, 12 = Date taken)
                foreach ($idx in @(208, 12)) {
                    $raw = $folder.GetDetailsOf($folderItem, $idx)
                    $parsed = Parse-ShellDateString -DateString $raw
                    if ($null -ne $parsed -and $parsed.Year -gt 1900) {
                        return $parsed
                    }
                }
            }
        }
    } catch {
        # Continue to ffprobe fallback
    }

    # 3. Fallback to ffprobe for containers Windows Shell does not parse (e.g., MKV, WEBM, MOV, FLAC)
    try {
        $ffprobe = Get-Command ffprobe -ErrorAction SilentlyContinue
        if ($null -ne $ffprobe) {
            $raw = & $ffprobe.Source -v quiet -show_entries format_tags=creation_time -of default=nw=1:nk=1 $FilePath 2>$null |
                Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
                Select-Object -First 1

            if ([string]::IsNullOrWhiteSpace($raw)) {
                $raw = & $ffprobe.Source -v quiet -show_entries stream_tags=creation_time -of default=nw=1:nk=1 $FilePath 2>$null |
                    Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
                    Select-Object -First 1
            }

            if (-not [string]::IsNullOrWhiteSpace($raw)) {
                $dto = [DateTimeOffset]::MinValue
                if ([DateTimeOffset]::TryParse($raw.Trim(), [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AssumeUniversal, [ref]$dto)) {
                    if ($dto.Year -gt 1900) {
                        return $dto.LocalDateTime
                    }
                }
            }
        }
    } catch {
        # No media metadata available
    }

    return $null
}

try {
    $Item = Get-Item -LiteralPath $Path -ErrorAction Stop
    if ($Item.PSIsContainer) { exit 0 }

    $mediaDate = Get-MediaCreationDate -FilePath $Item.FullName

    if ($null -eq $mediaDate) {
        $fallbackTimestamp = $Item.CreationTime.ToString($DateFormat)
        if ($NoPrompt) {
            exit 2
        }
        $choice = Show-MessageBox `
            -Text "No media creation date metadata was found for:`n`n$($Item.Name)`n`nPrepend the file's creation date ($fallbackTimestamp) instead?" `
            -Caption "Prepend Media Created Date" `
            -Buttons 4 `
            -Icon 32
        if ($choice -ne [System.Windows.Forms.DialogResult]::Yes) {
            exit 0
        }
        $mediaDate = $Item.CreationTime
    }

    $timestamp = $mediaDate.ToString($DateFormat)
    $baseName = [System.IO.Path]::GetFileNameWithoutExtension($Item.Name)
    $extension = [System.IO.Path]::GetExtension($Item.Name)

    # Skip if the filename already starts with this exact timestamp
    if ($baseName -match ('^' + [regex]::Escape($timestamp) + '[\s\-_]') -or $baseName -eq $timestamp) {
        exit 0
    }

    $candidateBase = "$timestamp $baseName"
    $newName = "$candidateBase$extension"
    $dirPath = $Item.DirectoryName
    $counter = 2

    while (Test-Path -LiteralPath (Join-Path $dirPath $newName)) {
        $newName = "$candidateBase ($counter)$extension"
        $counter++
    }

    Rename-Item -LiteralPath $Item.FullName -NewName $newName -ErrorAction Stop
}
catch {
    if (-not $NoPrompt) {
        Show-MessageBox -Text "Could not rename file:`n`n$_" -Caption "Prepend Media Created Date - Error" -Buttons 0 -Icon 16 | Out-Null
    } else {
        throw
    }
}
