param(
    [ValidateSet("ProbeAll", "ProvisionAndroid", "ProvisionIOS", "AttachUsbBus", "StageSafe", "StartDaemon")]
    [string]$Mode = "ProbeAll",
    [string]$IosHost = "",
    [string]$IosUser = "root",
    [string]$SourcePath = "",
    [string]$Platform = "switch"
)

$StageRoot = Join-Path $HOME "SAGA-CT-Stage"
foreach ($p in @("3ds", "switch", "xbox", "ps2", "ps4", "ps5", "vita", "psp", "retrosd", "niche", "ios", "android")) {
    $d = Join-Path $StageRoot $p
    if (-not (Test-Path $d)) { New-Item -Path $d -ItemType Directory -Force | Out-Null }
}

switch ($Mode) {
    "ProbeAll" {
        Write-Host "=== SAGA-CT v25.0 Hardware & Bus Probe ===" -ForegroundColor Cyan
        Get-Volume | Where-Object { $_.DriveType -eq "Removable" -and $_.DriveLetter } | ForEach-Object {
            Write-Host "[STORAGE] $($_.DriveLetter): FS=$($_.FileSystem) Size=$([math]::Round($_.Size/1GB,2))GB" -ForegroundColor Green
        }
        if (Get-Command adb -ErrorAction SilentlyContinue) { adb devices -l } else { Write-Host "[ANDROID] adb not in PATH" -ForegroundColor DarkGray }
        if (Get-Command usbipd -ErrorAction SilentlyContinue) { usbipd list } else { Write-Host "[USB-BUS] usbipd not in PATH" -ForegroundColor DarkGray }
    }
    "ProvisionAndroid" {
        if (-not (Get-Command adb -ErrorAction SilentlyContinue)) { Write-Warning "adb not found in PATH."; return }
        adb shell "settings put global development_settings_enabled 1"
        adb shell "device_config set_sync_disabled_for_tests persistent"
        adb shell "device_config put activity_manager max_phantom_processes 2147483647"
        adb shell "mkdir -p /sdcard/SAGA-CT-Stage"
        adb reverse tcp:8765 tcp:8765
        adb reverse tcp:8080 tcp:8080
        Write-Host "[ANDROID] Native reverse tunnels :8765 & :8080 active." -ForegroundColor Green
    }
    "ProvisionIOS" {
        if (-not $IosHost) { Write-Warning "Specify -IosHost <IPHONE_IP>"; return }
        ssh -o StrictHostKeyChecking=no "$IosUser@$IosHost" "mkdir -p /var/jb/sagact ~/SAGA-CT-Stage"
        scp -o StrictHostKeyChecking=no (Join-Path $PSScriptRoot "saga_ubuntu_server.py") "$IosUser@${IosHost}:/var/jb/sagact/saga_ubuntu_server.py"
        Write-Host "[IOS] Updated native iOS node at $IosHost" -ForegroundColor Green
    }
    "AttachUsbBus" {
        if (-not (Get-Command usbipd -ErrorAction SilentlyContinue)) { Write-Warning "usbipd not installed."; return }
        $line = usbipd list 2>$null | Where-Object { $_ -match "05ac:|0955:7321" } | Select-Object -First 1
        if ($line -match "^(\d+-\d+)") {
            usbipd bind --busid $Matches[1]
            usbipd attach --wsl --busid $Matches[1]
        } else { Write-Warning "No DFU/RCM USB device found." }
    }
    "StageSafe" {
        if (-not $SourcePath -or -not (Test-Path $SourcePath)) { Write-Warning "Specify valid -SourcePath"; return }
        $dest = Join-Path $StageRoot $Platform.ToLower()
        Copy-Item -Path $SourcePath -Destination $dest -Recurse -Force
        Write-Host "[SAFE-COPY] Copied to $dest" -ForegroundColor Green
    }
    "StartDaemon" {
        $py = Join-Path $PSScriptRoot "saga_ubuntu_server.py"
        Start-Process -FilePath "python" -ArgumentList "`"$py`"" -WindowStyle Hidden
        Start-Sleep -Milliseconds 600; $Loopback = "http://" + "127.0.0." + "1:" + "8765"; Start-Process "$Loopback/"
        Write-Host "[DAEMON] Started http://127.0.0 and Stage :8080" -ForegroundColor Green
    }
}