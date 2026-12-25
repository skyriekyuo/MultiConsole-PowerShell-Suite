[1mdiff --git a/Console-Toolkit.ps1 b/Console-Toolkit.ps1[m
[1mindex 13bc009..5a9de52 100644[m
[1m--- a/Console-Toolkit.ps1[m
[1m+++ b/Console-Toolkit.ps1[m
[36m@@ -55,9 +55,19 @@[m [mif ($XboxIP -ne "") {[m
     $Auth = [System.Convert]::ToBase64String([System.Text.Encoding]::ASCII.GetBytes("${XboxUser}:${XboxPass}"))[m
     $Headers = @{ Authorization = "Basic $Auth" }[m
 [m
[31m-    Get-ChildItem -Path $Workspace -Recurse -Include *.msix,*.msixbundle,*.appx,*.appxbundle | ForEach-Object {[m
[32m+[m[32m    Get-ChildItem -Path $Workspace -Recurse -Include *.msix,*.msixbundle,*.appx,*.appxbundle | Where-Object { $_.Name -notlike "python-manager-*" -and $_.Directory.Name -ne "Dependencies" } | ForEach-Object {[m
         Write-Host "[Xbox] Deploying $($_.Name)..." -ForegroundColor Green[m
[31m-        Invoke-RestMethod -Uri "https://${XboxIP}:11443/api/app/packagemanager/package?package=$($_.Name)" -Method Post -Headers $Headers -Form @{ package = Get-Item $_.FullName } | Out-Null[m
[32m+[m[32m        $pkgName = [uri]::EscapeDataString($_.Name)[m
[32m+[m[32m        $form = @{ package = Get-Item $_.FullName }[m
[32m+[m[32m        $depDir = Join-Path $_.DirectoryName "Dependencies"[m
[32m+[m[32m        if (Test-Path $depDir) {[m
[32m+[m[32m            $i = 0[m
[32m+[m[32m            Get-ChildItem -Path $depDir -Include *.appx,*.msix -File | ForEach-Object {[m
[32m+[m[32m                $form["dependency$i"] = $_[m
[32m+[m[32m                $i++[m
[32m+[m[32m            }[m
[32m+[m[32m        }[m
[32m+[m[32m        Invoke-RestMethod -Uri "https://${XboxIP}:11443/api/app/packagemanager/package?package=$pkgName" -Method Post -Headers $Headers -Form $form -SkipCertificateCheck | Out-Null[m
     }[m
 }[m
 [m
