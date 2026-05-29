param(
    [switch]$ListOnly
)

$ErrorActionPreference = "Stop"

$SessionsRoot = $PSScriptRoot

function Get-FirstJsonRecord {
    param(
        [string]$Path
    )

    $stream = $null
    $reader = $null

    try {
        $stream = [System.IO.File]::Open(
            $Path,
            [System.IO.FileMode]::Open,
            [System.IO.FileAccess]::Read,
            [System.IO.FileShare]::ReadWrite
        )
        $reader = New-Object System.IO.StreamReader($stream)

        while (-not $reader.EndOfStream) {
            $line = $reader.ReadLine()
            if ([string]::IsNullOrWhiteSpace($line)) {
                continue
            }

            try {
                return ($line | ConvertFrom-Json)
            } catch {
                return $null
            }
        }

        return $null
    } finally {
        if ($reader) {
            $reader.Dispose()
        } elseif ($stream) {
            $stream.Dispose()
        }
    }
}

function Get-TextSummary {
    param(
        [string]$Text,
        [int]$MaxLength = 60
    )

    if ([string]::IsNullOrWhiteSpace($Text)) {
        return ""
    }

    $summary = ($Text -replace "\s+", " ").Trim()
    if ($summary.Length -le $MaxLength) {
        return $summary
    }

    return $summary.Substring(0, $MaxLength - 3) + "..."
}

function Get-SessionInfo {
    param(
        [System.IO.FileInfo]$File
    )

    $record = Get-FirstJsonRecord -Path $File.FullName
    $meta = $null
    if ($record -and $record.type -eq "session_meta" -and $record.payload) {
        $meta = $record.payload
    }

    if ($null -eq $meta -or [string]::IsNullOrWhiteSpace($meta.id)) {
        return $null
    }

    $timestamp = $null
    if (-not [string]::IsNullOrWhiteSpace($meta.timestamp)) {
        try {
            $timestamp = [DateTimeOffset]::Parse($meta.timestamp).ToLocalTime()
        } catch {
            $timestamp = $File.LastWriteTime
        }
    } else {
        $timestamp = $File.LastWriteTime
    }

    $displayName = ([string]$meta.cwd).Trim()
    if ([string]::IsNullOrWhiteSpace($displayName)) {
        $displayName = $File.BaseName
    }

    return [PSCustomObject]@{
        Index       = 0
        Id          = [string]$meta.id
        Name        = $displayName
        Cwd         = ([string]$meta.cwd).Trim()
        Date        = $timestamp.ToString("yyyy-MM-dd HH:mm:ss")
        SortTime    = $timestamp
        File        = $File.FullName
    }
}

if (-not (Test-Path -LiteralPath $SessionsRoot)) {
    Write-Host "Sessions path not found: $SessionsRoot" -ForegroundColor Red
    exit 1
}

$files = @(
    Get-ChildItem -LiteralPath $SessionsRoot -Recurse -File -Filter "rollout-*.jsonl" |
        Sort-Object LastWriteTime -Descending
)

if (-not $files) {
    Write-Host "No session files found under $SessionsRoot" -ForegroundColor Yellow
    exit 0
}

$sessions = @(
    foreach ($file in $files) {
        Get-SessionInfo -File $file
    }
)

$sessions = @(
    $sessions |
        Where-Object { $null -ne $_ } |
        Sort-Object SortTime -Descending
)

if (-not $sessions) {
    Write-Host "No valid sessions could be parsed." -ForegroundColor Yellow
    exit 0
}

for ($i = 0; $i -lt $sessions.Count; $i++) {
    $sessions[$i].Index = $i + 1
}

Write-Host ""
Write-Host "Codex sessions under $SessionsRoot" -ForegroundColor Cyan
Write-Host ""

Write-Host ("{0,5}  {1,-19}  {2}" -f "No.", "Date", "Name")
Write-Host ("{0,5}  {1,-19}  {2}" -f ("-" * 5), ("-" * 19), ("-" * 40))

foreach ($session in $sessions) {
    $displayName = Get-TextSummary -Text $session.Name -MaxLength 70
    Write-Host ("{0,5}  {1,-19}  {2}" -f $session.Index, $session.Date, $displayName)
}

if ($ListOnly) {
    exit 0
}

Write-Host ""
Write-Host "Enter session number or full session id. Press Enter or type q to exit." -ForegroundColor DarkGray
$choice = (Read-Host "Select").Trim()

if ([string]::IsNullOrWhiteSpace($choice) -or $choice -match '^(?i)q$') {
    exit 0
}

$selected = $null

if ($choice -match "^\d+$") {
    $selected = $sessions | Where-Object { $_.Index -eq [int]$choice } | Select-Object -First 1
} else {
    $selected = $sessions | Where-Object { $_.Id -eq $choice } | Select-Object -First 1
}

if ($null -eq $selected) {
    Write-Host "Invalid selection: $choice" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Running: codex resume $($selected.Id)" -ForegroundColor Green
Write-Host ""

if (-not [string]::IsNullOrWhiteSpace($selected.Cwd) -and (Test-Path -LiteralPath $selected.Cwd)) {
    Set-Location -LiteralPath $selected.Cwd
}

& codex resume $selected.Id
