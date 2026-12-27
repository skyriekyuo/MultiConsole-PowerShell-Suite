param([string]$Message = "OmniConsole task completed!", [string]$SetWebhookUrl = "")
$ErrorActionPreference = "SilentlyContinue"
$CfgFile = "$env:USERPROFILE\Documents\GitHub\MultiConsole-PowerShell-Suite\Tools\webhook.txt"
if ($SetWebhookUrl) { Set-Content -Path $CfgFile -Value $SetWebhookUrl.Trim() -Encoding UTF8; Write-Host "[SAVED] Discord webhook configured!" -ForegroundColor Green; return }
if (!(Test-Path $CfgFile)) { Write-Host "[INFO] Set a webhook anytime with: notify -SetWebhookUrl <your_discord_webhook_url>" -ForegroundColor Gray; return }
$Url = (Get-Content $CfgFile -Raw).Trim()
if ($Url -match "^https://") {
    $Payload = @{ username = "OmniConsole Bot"; content = $Message } | ConvertTo-Json
    Invoke-RestMethod -Uri $Url -Method Post -ContentType "application/json" -Body $Payload | Out-Null
    Write-Host "[ALERT SENT] Discord push notification delivered!" -ForegroundColor Green
}
