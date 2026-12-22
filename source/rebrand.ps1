
# ==================================================
# REHAB - COMPLETE BRANDING MIGRATION
# Version: 2.0.0
# ==================================================

$ErrorActionPreference = "Stop"

$Root = "D:\Projects\CSSERVER"
$Backup = Join-Path $Root ".rehab-migration-backup"

$Extensions = @(
    ".sma", ".inc", ".cfg", ".ini", ".txt",
    ".sql", ".json", ".ps1", ".md", ".html",
    ".htm", ".xml", ".yml", ".yaml", ".toml",
    ".php", ".js", ".css"
)

$Exclude = @(
    ".git",
    ".rehab-migration-backup",
    ".rehab-rename-backup",
    ".rehab-branding-backup"
)

$ChangedFiles = 0
$ChangedOccurrences = 0

Write-Host ""
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "       REHAB COMPLETE MIGRATION"
Write-Host "==========================================" -ForegroundColor Cyan

New-Item -ItemType Directory -Force -Path $Backup | Out-Null

# --------------------------------------------------
# BRANDING REPLACEMENTS
# --------------------------------------------------

$Rules = @(
    @{
        Pattern = '(?i)REHAB\s*SERVER'
        Replacement = 'REHAB'
    },
    @{
        Pattern = '(?i)REHAB'
        Replacement = 'rehab'
    },
    @{
        Pattern = '(?i)MILØX'
        Replacement = 'REHAB'
    },
    @{
        Pattern = '(?i)REHAB'
        Replacement = 'REHAB'
    },
    @{
        Pattern = '(?i)\[REHAB[^\]]*\]'
        Replacement = '[REHAB]'
    }
)

# --------------------------------------------------
# PROCESS PROJECT FILES
# --------------------------------------------------

$Files = Get-ChildItem -LiteralPath $Root -Recurse -File |
    Where-Object {
        $_.Extension.ToLower() -in $Extensions -and
        $null -eq ($Exclude | Where-Object {
            $_.FullName -like "*\$_\*"
        })
    }

foreach ($File in $Files) {

    try {
        $Bytes = [System.IO.File]::ReadAllBytes($File.FullName)

        if ($Bytes.Length -eq 0) {
            continue
        }

        $Encoding = [System.Text.UTF8Encoding]::new($false)
        $Offset = 0

        if (
            $Bytes.Length -ge 3 -and
            $Bytes[0] -eq 239 -and
            $Bytes[1] -eq 187 -and
            $Bytes[2] -eq 191
        ) {
            $Encoding = [System.Text.UTF8Encoding]::new($true)
            $Offset = 3
        }
        elseif (
            $Bytes.Length -ge 2 -and
            $Bytes[0] -eq 255 -and
            $Bytes[1] -eq 254
        ) {
            $Encoding = [System.Text.Encoding]::Unicode
            $Offset = 2
        }
        elseif (
            $Bytes.Length -ge 2 -and
            $Bytes[0] -eq 254 -and
            $Bytes[1] -eq 255
        ) {
            $Encoding = [System.Text.Encoding]::BigEndianUnicode
            $Offset = 2
        }

        $Content = $Encoding.GetString(
            $Bytes,
            $Offset,
            $Bytes.Length - $Offset
        )

        $Original = $Content
        $Occurrences = 0

        foreach ($Rule in $Rules) {

            $Matches = [regex]::Matches(
                $Content,
                $Rule.Pattern
            )

            $Occurrences += $Matches.Count

            $Content = [regex]::Replace(
                $Content,
                $Rule.Pattern,
                $Rule.Replacement
            )
        }

        if ($Content -ceq $Original) {
            continue
        }

        $Relative = $File.FullName.Substring(
            $Root.Length
        ).TrimStart('\')

        $BackupFile = Join-Path $Backup $Relative

        New-Item -ItemType Directory -Force `
            -Path (Split-Path $BackupFile -Parent) |
            Out-Null

        Copy-Item -LiteralPath $File.FullName `
            -Destination $BackupFile -Force

        $OutputBytes = $Encoding.GetBytes($Content)

        if ($Offset -eq 3) {
            $OutputBytes = [byte[]](
                @(239,187,191) + $OutputBytes
            )
        }

        [System.IO.File]::WriteAllBytes(
            $File.FullName,
            $OutputBytes
        )

        $ChangedFiles++
        $ChangedOccurrences += $Occurrences

        Write-Host "[UPDATED] $Relative" -ForegroundColor Green
    }
    catch {
        Write-Warning "Skipped: $($File.FullName) - $_"
    }
}

# --------------------------------------------------
# SERVER CONFIGURATION
# --------------------------------------------------

$ServerCfg = Join-Path $Root "server\cstrike\server.cfg"

if (Test-Path $ServerCfg) {

    $Content = Get-Content -LiteralPath $ServerCfg -Raw

    $Content = [regex]::Replace(
        $Content,
        '(?im)^\s*hostname\s+.*$',
        'hostname "REHAB | Counter-Strike 1.6"'
    )

    if ($Content -notmatch '(?im)^\s*hostname\s+') {
        $Content += "`r`nhostname `"REHAB | Counter-Strike 1.6`"`r`n"
    }

    Set-Content -LiteralPath $ServerCfg `
        -Value $Content -Encoding UTF8

    Write-Host "[SERVER] Hostname configured" -ForegroundColor Green
}

# --------------------------------------------------
# MOTD
# --------------------------------------------------

$Motd = Join-Path $Root "server\cstrike\motd.txt"

$MotdHtml = @'
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>REHAB</title>
<style>
* { box-sizing: border-box; }
body {
    background: #090b12;
    color: #e8eaf2;
    font-family: Arial, sans-serif;
    text-align: center;
    margin: 0;
}
main {
    max-width: 700px;
    margin: 65px auto;
    padding: 35px;
}
.logo {
    font-size: 58px;
    font-weight: 900;
    letter-spacing: 8px;
}
.subtitle {
    color: #9299ae;
    letter-spacing: 4px;
    font-size: 12px;
}
.line {
    width: 90px;
    height: 3px;
    background: #9b87f5;
    margin: 35px auto;
}
p {
    color: #a4a9bb;
    line-height: 1.8;
}
footer {
    margin-top: 55px;
    color: #626a80;
    letter-spacing: 3px;
    font-size: 11px;
}
</style>
</head>
<body>
<main>
    <div class="logo">REHAB</div>
    <div class="subtitle">COUNTER-STRIKE 1.6</div>
    <div class="line"></div>
    <h2>Üdvözlünk a REHAB szerveren!</h2>
    <p>
        Jó játékot kívánunk!<br>
        Légy sportszerű, és élvezd a játékot!
    </p>
    <div class="line"></div>
    <footer>𝘙Ǝ𝘏Λ𝘉 · SERVER NETWORK</footer>
</main>
</body>
</html>
'@

if (Test-Path $Motd) {
    $Relative = $Motd.Substring($Root.Length).TrimStart('\')
    $BackupFile = Join-Path $Backup $Relative

    New-Item -ItemType Directory -Force `
        -Path (Split-Path $BackupFile -Parent) | Out-Null

    Copy-Item $Motd $BackupFile -Force
}

[System.IO.File]::WriteAllText(
    $Motd,
    $MotdHtml,
    [System.Text.UTF8Encoding]::new($false)
)

Write-Host "[MOTD] REHAB branding configured" -ForegroundColor Green

# --------------------------------------------------
# RESULT
# --------------------------------------------------

Write-Host ""
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "       MIGRATION COMPLETED"
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Changed files: $ChangedFiles"
Write-Host "Replacements: $ChangedOccurrences"
Write-Host "Hostname: REHAB"
Write-Host "MOTD: REHAB"
Write-Host "Backup: $Backup"
Write-Host "Database rename: pending"
Write-Host "==========================================" -ForegroundColor Cyan
