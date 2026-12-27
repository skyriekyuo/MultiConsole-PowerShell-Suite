param(
    [string]$InputSave = "",
    [ValidateSet("Auto", "GBA64to128", "GBA128to64", "BackupEmulators")]
    [string]$Mode = "BackupEmulators"
)

$vault = "$HOME\ConsoleSaves"
New-Item -ItemType Directory -Path "$vault\EmulatorBackups", "$vault\Converted" -Force | Out-Null

if ($Mode -eq "BackupEmulators") {
    $sources = @(
        @{ Name = "RetroArch"; Path = "$env:APPDATA\RetroArch\saves" },
        @{ Name = "melonDS";   Path = "$env:APPDATA\melonDS" },
        @{ Name = "mGBA";      Path = "$env:APPDATA\mGBA" },
        @{ Name = "PPSSPP";    Path = "$HOME\Documents\PPSSPP\PSP\SAVEDATA" }
    )
    $copied = 0
    foreach ($s in $sources) {
        if (Test-Path $s.Path) {
            $dest = Join-Path "$vault\EmulatorBackups" $s.Name
            New-Item -ItemType Directory -Path $dest -Force | Out-Null
            Get-ChildItem $s.Path -Include *.sav,*.srm,*.dsv,*.mcr -Recurse -File | ForEach-Object {
                Copy-Item $_.FullName -Destination $dest -Force
                $copied++
            }
        }
    }
    Write-Host "[SAVE VAULT] Backed up $copied desktop emulator save file(s) to $vault\EmulatorBackups" -ForegroundColor Green
    return
}

if (-not (Test-Path $InputSave)) { Write-Error "Save file not found: $InputSave"; return }
$bytes = [System.IO.File]::ReadAllBytes($InputSave)
$outFile = Join-Path "$vault\Converted" ([System.IO.Path]::GetFileName($InputSave))

if ($Mode -eq "GBA64to128" -and $bytes.Length -eq 65536) {
    $padded = New-Object byte[] 131072
    [Array]::Copy($bytes, $padded, 65536)
    for ($i = 65536; $i -lt 131072; $i++) { $padded[$i] = 0xFF }
    [System.IO.File]::WriteAllBytes($outFile, $padded)
    Write-Host "[CONVERTED] 64KB -> 128KB GBA save written to $outFile" -ForegroundColor Green
} elseif ($Mode -eq "GBA128to64" -and $bytes.Length -eq 131072) {
    $trimmed = New-Object byte[] 65536
    [Array]::Copy($bytes, $trimmed, 65536)
    [System.IO.File]::WriteAllBytes($outFile, $trimmed)
    Write-Host "[CONVERTED] 128KB -> 64KB GBA save written to $outFile" -ForegroundColor Green
} else {
    Write-Warning "File size ($($bytes.Length) bytes) did not match expected 64KB/128KB GBA save size."
}
