param(
    [string]$Workspace = "$env:USERPROFILE\Documents\GitHub",
    [string]$RunScript = "",
    [string]$Chain = "",
    [switch]$ListScripts,
    [switch]$Deploy3dsScripts,
    [string]$Target3dsIP = "",
    [switch]$StandardizeAllRepos,
    [switch]$PushAll
)

$ErrorActionPreference = "SilentlyContinue"
$MasterRepo = Join-Path $Workspace "MultiConsole-PowerShell-Suite"

function Send-FtpFile($LocalFile, $RemoteUrl) {
    $Req = [System.Net.FtpWebRequest]::Create($RemoteUrl)
    $Req.Method = [System.Net.WebRequestMethods+Ftp]::UploadFile
    $Req.UseBinary = $true
    $Bytes = [System.IO.File]::ReadAllBytes($LocalFile)
    $Req.ContentLength = $Bytes.Length
    $Stream = $Req.GetRequestStream()
    $Stream.Write($Bytes, 0, $Bytes.Length)
    $Stream.Close()
}

# 1. Discover every custom script across all repositories in Documents\GitHub
$ScriptExts = @("*.ps1", "*.py", "*.gm9", "*.c", "*.sh", "*.bat")
$Index = 1
$AllScripts = Get-ChildItem -Path $Workspace -Recurse -File -Include $ScriptExts | Where-Object {
    $_.FullName -notmatch "\\\.git\\" -and $_.Name -notin @("Fleet-Orchestrator.ps1","Angel-Watch.ps1","Daemon-Worker.ps1","bootstrap.ps1")
} | ForEach-Object {
    $Rel = $_.FullName.Substring($Workspace.Length + 1)
    $RepoName = ($Rel -split '\\')[0]
    [PSCustomObject]@{
        ID       = $Index++
        Repo     = $RepoName
        Name     = $_.Name
        Type     = $_.Extension.TrimStart('.').ToUpper()
        FullPath = $_.FullName
        RelPath  = $Rel
    }
}

function Invoke-MatchedScript($Query) {
    $Match = if ($Query -match "^\d+$") {
        $AllScripts | Where-Object { $_.ID -eq [int]$Query } | Select-Object -First 1
    } else {
        $AllScripts | Where-Object { $_.Name -match $Query } | Select-Object -First 1
    }

    if (!$Match) {
        Write-Warning "No script matching '$Query' found across your repositories."
        return $false
    }

    Write-Host "`n[Executing #$($Match.ID)] $($Match.RelPath)..." -ForegroundColor Green
    Push-Location (Split-Path $Match.FullPath)
    switch ($Match.Type) {
        "PS1" { & $Match.FullPath }
        "PY"  { python $Match.FullPath }
        "BAT" { & cmd.exe /c $Match.FullPath }
        "SH"  { bash $Match.FullPath }
        default { Write-Host "  -> Console payload ($($Match.Type)) ready at: $($Match.FullPath)" -ForegroundColor Yellow }
    }
    Pop-Location
    return ($LASTEXITCODE -eq 0 -or $null -eq $LASTEXITCODE)
}

function Invoke-3dsScriptDeployment {
    $Gm9Scripts  = $AllScripts | Where-Object { $_.Type -eq "GM9" }
    $PksmScripts = $AllScripts | Where-Object { $_.Type -eq "C" }

    # A. Deploy via SD Card if inserted
    Get-Volume | Where-Object { $_.DriveLetter -and (Test-Path "$($_.DriveLetter):\Nintendo 3DS") } | ForEach-Object {
        $Drive = "$($_.DriveLetter):\"
        New-Item -ItemType Directory -Force -Path "${Drive}gm9\scripts", "${Drive}3ds\PKSM\scripts\universal" | Out-Null
        $Gm9Scripts  | ForEach-Object { Copy-Item $_.FullPath -Destination "${Drive}gm9\scripts\" -Force; Write-Host "[SD GM9] Installed $($_.Name)" -ForegroundColor Green }
        $PksmScripts | ForEach-Object { Copy-Item $_.FullPath -Destination "${Drive}3ds\PKSM\scripts\universal\" -Force; Write-Host "[SD PKSM] Installed $($_.Name)" -ForegroundColor Green }
    }

    # B. Deploy wirelessly over Wi-Fi via ftpd (port 5000) if IP provided
    if ($Target3dsIP -ne "") {
        $Gm9Scripts  | ForEach-Object { Send-FtpFile $_.FullName "ftp://${Target3dsIP}:5000/gm9/scripts/$($_.Name)"; Write-Host "[Wi-Fi GM9] Pushed $($_.Name) to 3DS" -ForegroundColor Cyan }
        $PksmScripts | ForEach-Object { Send-FtpFile $_.FullName "ftp://${Target3dsIP}:5000/3ds/PKSM/scripts/universal/$($_.Name)"; Write-Host "[Wi-Fi PKSM] Pushed $($_.Name) to 3DS" -ForegroundColor Cyan }
    }
}

# Handle CLI switches
if ($ListScripts) {
    Write-Host "=== CUSTOM SCRIPTS ACROSS ALL REPOSITORIES ($($AllScripts.Count) FOUND) ===" -ForegroundColor Cyan
    $AllScripts | Format-Table ID, Repo, Type, Name, RelPath -AutoSize
}

if ($RunScript -ne "") {
    Invoke-MatchedScript $RunScript | Out-Null
}

if ($Chain -ne "") {
    $Steps = $Chain -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" }
    Write-Host "=== RUNNING SCRIPT PIPELINE ($($Steps.Count) STEPS) ===" -ForegroundColor Cyan
    foreach ($Step in $Steps) {
        $Ok = Invoke-MatchedScript $Step
        if (!$Ok) {
            Write-Warning "Pipeline halted at step '$Step' due to an error."
            break
        }
    }
    Write-Host "=== PIPELINE COMPLETE ===" -ForegroundColor Green
}

if ($Deploy3dsScripts) {
    Invoke-3dsScriptDeployment
}

if ($StandardizeAllRepos) {
    $CatalogLines = @(
        "# Master Custom Scripts Catalog (`skyriekyuo`)",
        "",
        "Auto-generated index of all custom scripts across your GitHub repositories ($(Get-Date -Format 'yyyy-MM-dd HH:mm')).",
        "",
        "| ID | Repository | Type | Script Name | Path |",
        "| :--- | :--- | :--- | :--- | :--- |"
    )
    foreach ($S in $AllScripts) {
        $CatalogLines += "| $($S.ID) | $($S.Repo) | ``$($S.Type)`` | **$($S.Name)** | ``$($S.RelPath)`` |"
    }
    $CatalogLines | Set-Content -Path (Join-Path $MasterRepo "SCRIPTS_CATALOG.md") -Encoding UTF8
    Write-Host "[Catalog] Updated SCRIPTS_CATALOG.md with $($AllScripts.Count) scripts." -ForegroundColor Cyan

    $CiTemplate = Get-Content (Join-Path $MasterRepo ".github\workflows\powershell-ci.yml") -Raw -ErrorAction SilentlyContinue

    Get-ChildItem -Path $Workspace -Directory | Where-Object { Test-Path "$($_.FullName)\.git" } | ForEach-Object {
        $RepoDir = $_.FullName
        Set-Location $RepoDir

        # Standardize CI workflow across every repo that has .ps1 files
        if ($CiTemplate -and (Get-ChildItem -Path $RepoDir -Filter *.ps1 -Recurse)) {
            New-Item -ItemType Directory -Force -Path "$RepoDir\.github\workflows" | Out-Null
            $CiTemplate | Set-Content -Path "$RepoDir\.github\workflows\powershell-ci.yml" -Encoding UTF8
        }

        git lfs track "*.msix" "*.msixbundle" "*.cia" "*.nsp" "*.nsz" "*.iso" "*.cso" 2>$null
        if ($PushAll) {
            git pull --rebase origin HEAD 2>$null
            git add .
            git commit -m "Standardize scripts, CI workflow & fleet catalog ($(Get-Date -Format 'yyyy-MM-dd HH:mm'))" 2>$null
            git push -u origin HEAD 2>$null
            Write-Host "[Synced] $($_.Name)" -ForegroundColor Green
        }
    }
}

# Interactive Fleet Dashboard if run with zero arguments ('fleet')
if (!$PSBoundParameters.Count) {
    Clear-Host
    Write-Host "====================================================" -ForegroundColor Cyan
    Write-Host "      SKYRIKYUO CROSS-REPO SCRIPT ORCHESTRATOR      " -ForegroundColor Cyan
    Write-Host "====================================================" -ForegroundColor Cyan
    $AllScripts | Format-Table ID, Repo, Type, Name -AutoSize
    Write-Host "Commands:" -ForegroundColor Yellow
    Write-Host "  [Number]  Run that script ID immediately"
    Write-Host "  [1,2,3]   Chain multiple script IDs in sequence"
    Write-Host "  [D]       Deploy all .gm9 & .c scripts to 3DS (SD / Wi-Fi)"
    Write-Host "  [S]       Standardize & push all repositories to GitHub"
    Write-Host "  [0]       Exit"

    $InputVal = Read-Host "`nEnter choice"
    if ($InputVal -eq "0" -or $InputVal -eq "") { exit }
    elseif ($InputVal -match "^[Dd]$") {
        $Ip = Read-Host "Enter 3DS IP for Wi-Fi ftpd (or press Enter for SD card only)"
        $Target3dsIP = $Ip
        Invoke-3dsScriptDeployment
    }
    elseif ($InputVal -match "^[Ss]$") {
        & $PSCommandPath -StandardizeAllRepos -PushAll
    }
    elseif ($InputVal -match ",") {
        & $PSCommandPath -Chain $InputVal
    }
    else {
        & $PSCommandPath -RunScript $InputVal
    }
}

