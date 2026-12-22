
$ErrorActionPreference = "Stop"

$ProjectPath = "D:\Projects\CSSERVER"
$PluginSource = "$ProjectPath\server\cstrike\addons\amxmodx\plugins"
$PluginTarget = "$ProjectPath\plugins"

$Plugins = @(
    "core.amxx",
    "database_manager.amxx",
    "identity_manager.amxx",
    "chat_manager.amxx",
    "test_chat_api.amxx",
    "test_lifecycle_api.amxx",
    "test_core_api.amxx",
    "test_playtime_api.amxx"
)

Set-Location $ProjectPath

Write-Host "[REHAB] Pluginok szinkronizalasa..."

New-Item -ItemType Directory -Force $PluginTarget | Out-Null

foreach ($Plugin in $Plugins) {
    $Source = Join-Path $PluginSource $Plugin

    if (Test-Path $Source) {
        Copy-Item $Source $PluginTarget -Force
        Write-Host "[OK] $Plugin"
    }
    else {
        Write-Warning "[HIANYZIK] $Plugin"
    }
}

Write-Host "[REHAB] Git frissites..."

git add source plugins

$Changes = git status --porcelain

if ($Changes) {
    git commit -m "Update REHAB source and plugins"

    if ($LASTEXITCODE -ne 0) {
        throw "Commit sikertelen."
    }

    git push origin main

    if ($LASTEXITCODE -ne 0) {
        throw "Push sikertelen."
    }

    Write-Host "[SIKER] REHAB feltoltve GitHubra!" -ForegroundColor Green
}
else {
    Write-Host "[INFO] Nincs uj modositas."
}
