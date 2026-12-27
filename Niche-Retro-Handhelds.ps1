param([string]$SourceDir = "$env:USERPROFILE\Downloads")
$ErrorActionPreference = "SilentlyContinue"
$SuiteDir = "$env:USERPROFILE\Documents\GitHub\MultiConsole-PowerShell-Suite"
Get-Volume | Where-Object { $_.DriveLetter -and $_.DriveType -eq "Removable" } | ForEach-Object {
    $D = "$($_.DriveLetter):\"
    if (Test-Path "${D}GDEMU.ini") {
        $Idx = 2
        Get-ChildItem "$SuiteDir\Dreamcast_GDEMU\*" -Include *.gdi,*.cdi | ForEach-Object {
            $Folder = "{0}{1:D2}" -f $D, $Idx; New-Item -ItemType Directory -Force -Path $Folder | Out-Null
            Copy-Item $_.FullName "$Folder\disc$($_.Extension)" -Force; $Idx++
            Write-Host "[Dreamcast GDEMU] Staged $($_.Name) -> $Folder" -ForegroundColor Green
        }
    }
    elseif ((Test-Path "${D}fenrir.cfg") -or (Test-Path "${D}SAROO") -or (Test-Path "${D}xstation")) {
        Get-ChildItem "$SuiteDir\Saturn_PS1_ODE\*" -Include *.bin,*.cue,*.chd | ForEach-Object {
            $Sub = Join-Path $D $_.BaseName; New-Item -ItemType Directory -Force -Path $Sub | Out-Null
            Copy-Item $_.FullName $Sub -Force; Write-Host "[Saturn/PS1 ODE] Staged $($_.Name)" -ForegroundColor Green
        }
    }
    elseif (Test-Path "${D}apps") {
        Get-ChildItem "$SuiteDir\Flipper_Apps\*.fap" | ForEach-Object {
            Copy-Item $_.FullName "${D}apps\" -Force; Write-Host "[Flipper Zero] Staged $($_.Name)" -ForegroundColor Green
        }
    }
}
