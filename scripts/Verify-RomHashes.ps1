param([string]$Folder = "$HOME\Downloads")
if (-not (Test-Path $Folder)) { Write-Error "Folder not found: $Folder"; return }

$pyHash = @"
import os, sys, zlib, hashlib

root = sys.argv[1]
exts = ('.nds', '.dsi', '.gba', '.gb', '.gbc', '.sfc', '.smc', '.nes', '.iso', '.3ds', '.cia')
rows = []
for dirpath, _, filenames in os.walk(root):
    for fn in sorted(filenames):
        if fn.lower().endswith(exts):
            fp = os.path.join(dirpath, fn)
            with open(fp, 'rb') as f:
                data = f.read()
            crc = f'{zlib.crc32(data) & 0xffffffff:08X}'
            md5 = hashlib.md5(data).hexdigest().upper()
            rows.append((fn, f'{len(data)/1048576:.2f} MB', crc, md5))

print(f'{"ROM File":<42} | {"Size":<9} | {"CRC32":<8} | {"MD5 (RetroAchievements)"}')
print('-' * 102)
for fn, sz, crc, md5 in rows:
    print(f'{fn[:42]:<42} | {sz:<9} | {crc:<8} | {md5}')
print(f'\nTotal Scanned: {len(rows)} file(s)')
"@

$tmpPy = Join-Path $env:TEMP "verify_rom_hashes.py"
Set-Content -Path $tmpPy -Value $pyHash -Encoding UTF8
python $tmpPy $Folder
Remove-Item $tmpPy -Force
