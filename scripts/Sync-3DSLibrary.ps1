param(
    [string]$SdDrive = "D:"
)

$SdDrive   = $SdDrive.TrimEnd('\')
$repo      = "C:\Users\Adiako\Documents\GitHub\MultiConsole-PowerShell-Suite"
$ciFolder  = Join-Path $repo "Tools\custom-install"
$ciaDir    = "$SdDrive\cias"
$archive   = "$SdDrive\_installed_cias_archive"
$checklist = Join-Path $repo "MISSING_3DS_TITLES.md"

# Locate custom-install and encryption keys
if (-not (Get-ChildItem $ciFolder -Include *custom*install*.py,*custom*install*.exe -Recurse -File)) {
    $zip = Get-ChildItem $ciFolder -Filter "custom-install*.zip" -File | Select-Object -First 1
    if ($zip) { Expand-Archive -Path $zip.FullName -DestinationPath $ciFolder -Force }
}
$exe     = Get-ChildItem $ciFolder -Filter "*custom*install*.exe" -Recurse -File | Select-Object -First 1
$py      = Get-ChildItem $ciFolder -Filter "*custom*install*.py" -Recurse -File | Select-Object -First 1
$boot9   = Get-ChildItem $ciFolder, "$SdDrive\" -Filter "boot9.bin" -Recurse -File | Select-Object -First 1
$movable = Get-ChildItem $ciFolder, "$SdDrive\" -Filter "movable.sed" -Recurse -File | Select-Object -First 1

# Install any new .cia files sitting in D:\cias
$newCias = Get-ChildItem $ciaDir -Filter "*.cia" -File | Where-Object { $_.Name -notin @("FBI.cia", "3DSBank.cia") }
if ($newCias.Count -gt 0) {
    Write-Host "Installing $($newCias.Count) new .cia file(s) onto $SdDrive\..." -ForegroundColor Cyan
    $ciaPaths = $newCias.FullName
    if ($exe) {
        & $exe.FullName -b $boot9.FullName -m $movable.FullName --sd "$SdDrive\" @ciaPaths
    } elseif ($py) {
        python $py.FullName -b $boot9.FullName -m $movable.FullName --sd "$SdDrive\" @ciaPaths
    }
    New-Item -ItemType Directory -Path $archive -Force | Out-Null
    $newCias | Move-Item -Destination "$archive\" -Force
    Write-Host "Archived installed .cia file(s) to $archive." -ForegroundColor Green
} else {
    Write-Host "No new .cia files in $ciaDir." -ForegroundColor Yellow
}

# USA -> EUR/JPN alternate Title ID map for automatic multi-region check-off
$altIds = @{
    "0004000000137E00" = @("0004000000137F00") # Ace Attorney Trilogy (USA -> EUR)
    "00040000001C6000" = @("00040000001C6100") # Apollo Justice (USA -> EUR)
    "0004000000197100" = @("0004000000197100") # Great Ace Attorney 2 (JPN Base)
    "0004000000127900" = @("00040000000E6400") # Layton Azran Legacy (USA -> EUR)
    "00040000000A0500" = @("000400000009F100") # Fire Emblem Awakening (USA -> EUR)
    "00040000001B4000" = @("00040000001B4100") # Fire Emblem Echoes (USA -> EUR)
    "00040000000E5C00" = @("0004000000141B00") # SMT IV (USA -> EUR)
    "000400000019A200" = @("000400000019A300") # SMT IV Apocalypse (USA -> EUR)
    "00040000001CF600" = @("00040000001CF700") # SMT Strange Journey Redux (USA -> EUR)
    "0004000000049600" = @("00040000000A9200") # Devil Survivor Overclocked (USA -> EUR)
    "0004000000134500" = @("000400000018A000") # Etrian Odyssey 2 Untold (USA -> EUR)
    "00040000001BF200" = @("00040000001C8B00") # Etrian Odyssey V (USA -> EUR)
    "00040000001DB800" = @("00040000001DB900") # Etrian Odyssey Nexus (USA -> EUR)
    "00040000001CFB00" = @("00040000001CFC00") # Radiant Historia Perfect Chronology (USA -> EUR)
    "000400000018EF00" = @("000400000018F000") # Dragon Quest VII (USA -> EUR)
    "000400000017BA00" = @("000400000017BB00") # Bravely Second (USA -> EUR)
    "000400000018ED00" = @("000400000018EE00") # 7th Dragon III Code: VFD (USA -> EUR)
    "0004000000183600" = @("0004000000183700") # Kirby Planet Robobot (USA -> EUR)
    "0004000000060900" = @("0004000000060A00") # Cave Story 3D (USA -> EUR)
    "0004000000112200" = @("0004000000112300") # Shovel Knight (USA -> EUR)
    "000400000009A500" = @("000400000009A600") # Zero Escape VLR (USA -> EUR)
    "0004000000075A00" = @("0004000000075B00") # Pushmo / Pullblox (USA -> EUR)
    "0004000000189800" = @("0004000000189900") # Pocket Card Jockey (USA -> EUR)
    "0004000000045000" = @("0004000000045100") # Tetris Axis (USA -> EUR)
    "000400000019B100" = @("000400000019B200") # Picross 3D Round 2 (USA -> EUR)
}

$installedIds = Get-ChildItem "$SdDrive\Nintendo 3DS" -Directory -Recurse -ErrorAction SilentlyContinue |
    Where-Object { $_.Parent.Name -eq "00040000" } |
    ForEach-Object { ("00040000" + $_.Name).ToUpper() }

if (Test-Path $checklist) {
    $lines = Get-Content $checklist
    $checkedNow = 0
    $updatedLines = foreach ($line in $lines) {
        if ($line -match '^\- \[ \] .+\(([0-9A-Fa-f]{16})\)') {
            $usaId = $Matches[1].ToUpper()
            $candidates = @($usaId)
            if ($altIds.ContainsKey($usaId)) { $candidates += $altIds[$usaId] }
            $matched = ($candidates | Where-Object { $installedIds -contains $_ }).Count -gt 0
            if ($matched) {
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
    Write-Host "Synced MISSING_3DS_TITLES.md ($checkedNow newly checked off across USA/EUR IDs)." -ForegroundColor Green

    Set-Location $repo
    if (git status --porcelain MISSING_3DS_TITLES.md) {
        git add MISSING_3DS_TITLES.md
        git commit -m "Check off installed titles in MISSING_3DS_TITLES.md"
        git push origin master
    }
}
