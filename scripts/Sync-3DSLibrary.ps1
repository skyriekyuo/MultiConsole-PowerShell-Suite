param(
    [string]$SdDrive = "D:"
)

$SdDrive   = $SdDrive.TrimEnd('\')
$repo      = "C:\Users\Adiako\Documents\GitHub\MultiConsole-PowerShell-Suite"
$ciFolder  = Join-Path $repo "Tools\custom-install"
$ciaDir    = "$SdDrive\cias"
$archive   = "$SdDrive\_installed_cias_archive"
$checklist = Join-Path $repo "MISSING_3DS_TITLES.md"

if (-not (Get-ChildItem $ciFolder -Include *custom*install*.py,*custom*install*.exe -Recurse -File)) {
    $zip = Get-ChildItem $ciFolder -Filter "custom-install*.zip" -File | Select-Object -First 1
    if ($zip) { Expand-Archive -Path $zip.FullName -DestinationPath $ciFolder -Force }
}
$exe     = Get-ChildItem $ciFolder -Filter "*custom*install*.exe" -Recurse -File | Select-Object -First 1
$py      = Get-ChildItem $ciFolder -Filter "*custom*install*.py" -Recurse -File | Select-Object -First 1
$boot9   = Get-ChildItem $ciFolder, "$SdDrive\" -Filter "boot9.bin" -Recurse -File | Select-Object -First 1
$movable = Get-ChildItem $ciFolder, "$SdDrive\" -Filter "movable.sed" -Recurse -File | Select-Object -First 1

$newCias = Get-ChildItem $ciaDir -Filter "*.cia" -File | Where-Object { $_.Name -notin @("FBI.cia", "3DSBank.cia") }
if ($newCias.Count -gt 0) {
    Write-Host "Installing $($newCias.Count) new .cia file(s) onto $SdDrive\..." -ForegroundColor Cyan
    $ciaPaths = @($newCias.FullName)
    if ($exe) {
        & $exe.FullName -b $boot9.FullName -m $movable.FullName --sd "$SdDrive\" @ciaPaths
    } elseif ($py) {
        python $py.FullName -b $boot9.FullName -m $movable.FullName --sd "$SdDrive\" @ciaPaths
    }
    New-Item -ItemType Directory -Path $archive -Force | Out-Null
    $newCias | Copy-Item -Destination "$archive\" -Force
    Write-Host "Archived installed .cia file(s) to $archive." -ForegroundColor Green
}

$altIds = @{
    "0004000000137E00" = @("0004000000137F00", "0004000000132900")
    "00040000001C6000" = @("00040000001C6100", "00040000001BC200")
    "0004000000197100" = @("0004000000197100")
    "0004000000127900" = @("00040000000E6400", "000400000010CC00")
    "00040000000A0500" = @("000400000009F100")
    "00040000001B4000" = @("00040000001B4100")
    "00040000000E5C00" = @("0004000000141B00")
    "000400000019A200" = @("000400000019A300")
    "00040000001CF600" = @("00040000001CF700")
    "0004000000049600" = @("00040000000A9200")
    "0004000000134500" = @("000400000018A000")
    "00040000001BF200" = @("00040000001C8B00")
    "00040000001DB800" = @("00040000001DB900")
    "00040000001CFB00" = @("00040000001CFC00")
    "000400000018EF00" = @("000400000018F000")
    "000400000017BA00" = @("000400000017BB00")
    "000400000018ED00" = @("000400000018EE00")
    "0004000000183600" = @("0004000000183700")
    "0004000000060900" = @("0004000000060A00")
    "0004000000112200" = @("0004000000112300")
    "000400000009A500" = @("000400000009A600")
    "0004000000075A00" = @("0004000000075B00")
    "0004000000189800" = @("0004000000189900")
    "0004000000045000" = @("0004000000045100")
    "000400000019B100" = @("000400000019B200")
}

$installedIds = Get-ChildItem "$SdDrive\Nintendo 3DS" -Directory -Recurse -ErrorAction SilentlyContinue |
    Where-Object { $_.Parent.Name -eq "00040000" } |
    ForEach-Object { ("00040000" + $_.Name).ToUpper() }

$sdExtraNames = @(
    (Get-ChildItem "$SdDrive\roms\dsi", "$SdDrive\roms\nds", "$SdDrive\roms\gba", "$SdDrive\3ds" -Recurse -File -ErrorAction SilentlyContinue).Name
    (Get-ChildItem "$archive" -File -ErrorAction SilentlyContinue).Name
) -join "`n"

$romMatchers = @{
    "X-Scape"                         = "X-Scape|XScape|3D Space Tank"
    "Dark Void Zero"                  = "Dark Void"
    "Shantae: Risky's Revenge"        = "Shantae"
    "Cave Story (DSiWare)"            = "Cave Story.*\.(nds|dsi)"
    "Earthworm Jim (DSiWare)"         = "Earthworm Jim.*\.(nds|dsi)"
    "Art Style: Boxlife"              = "Boxlife|Hacolife"
    "Art Style: Pictobits"            = "Pictobits|PiCOPiCT"
    "Mighty Flip Champs!"             = "Mighty Flip|Mighty Milky"
    "English Fan Translation v2.1.0"  = "DGS2.*English|Great Ace Attorney 2.*English"
    "Celeste 3DS"                     = "Celeste3DS"
    "Chrono Trigger (NDS ROM Hack)"   = "Chrono Trigger.*(Hack|Plus|Complete|Crimson)"
    "Fire Emblem: Faint Shadows"      = "Faint Shadows|Santiago"
}

if (Test-Path $checklist) {
    $lines = Get-Content $checklist
    $checkedNow = 0
    $updatedLines = foreach ($line in $lines) {
        if ($line -match '^\- \[ \] .+\(([0-9A-Fa-f]{16})\)') {
            $usaId = $Matches[1].ToUpper()
            $candidates = @($usaId)
            if ($altIds.ContainsKey($usaId)) { $candidates += $altIds[$usaId] }
            if (($candidates | Where-Object { $installedIds -contains $_ }).Count -gt 0) {
                $checkedNow++
                $line -replace '^\- \[ \]', '- [x]'
            } else {
                $line
            }
        } elseif ($line -match '^\- \[ \] (.+)$') {
            $titleText = $Matches[1]
            $matchedKey = $romMatchers.Keys | Where-Object { $titleText -match [regex]::Escape($_) } | Select-Object -First 1
            if ($matchedKey -and ($sdExtraNames -match $romMatchers[$matchedKey])) {
                $checkedNow++
                $line -replace '^\- \[ \]', '- [x]'
            } else {
                $line
            }
        } else {
            $line
        }
    }
    Set-Content -Path $checklist -Value $updatedLines -Encoding UTF8
    Write-Host "Synced MISSING_3DS_TITLES.md ($checkedNow newly checked off across 3DS, DSiWare & Hacks)." -ForegroundColor Green

    Set-Location $repo
    if (git status --porcelain MISSING_3DS_TITLES.md) {
        git add MISSING_3DS_TITLES.md
        git commit -m "Check off installed 3DS, DSiWare, and ROM hack titles in MISSING_3DS_TITLES.md"
        git push origin master
    }
}





