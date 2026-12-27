$OutDir = $PSScriptRoot
$OmniCs = @"
using System;
using System.Diagnostics;
using System.IO;
class OmniLauncher {
    static void Main() {
        string script = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Omni-Hub.ps1");
        if (!File.Exists(script)) script = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), @"Documents\GitHub\MultiConsole-PowerShell-Suite\Omni-Hub.ps1");
        ProcessStartInfo psi = new ProcessStartInfo("powershell.exe", "-NoExit -ExecutionPolicy Bypass -File \"" + script + "\"");
        psi.UseShellExecute = false;
        Process.Start(psi).WaitForExit();
    }
}
"@

$AngelCs = @"
using System;
using System.Diagnostics;
using System.IO;
class AngelLauncher {
    static void Main() {
        string script = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Angel-Watch.ps1");
        if (!File.Exists(script)) script = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), @"Documents\GitHub\MultiConsole-PowerShell-Suite\Angel-Watch.ps1");
        ProcessStartInfo psi = new ProcessStartInfo("powershell.exe", "-WindowStyle Hidden -ExecutionPolicy Bypass -File \"" + script + "\"");
        psi.WindowStyle = ProcessWindowStyle.Hidden;
        psi.CreateNoWindow = true;
        psi.UseShellExecute = false;
        Process.Start(psi);
    }
}
"@

Add-Type -TypeDefinition $OmniCs  -OutputAssembly (Join-Path $OutDir "omni.exe")  -OutputType ConsoleApplication
Add-Type -TypeDefinition $AngelCs -OutputAssembly (Join-Path $OutDir "angel.exe") -OutputType WindowsApplication
Write-Host "[COMPILED] Native omni.exe & angel.exe built in $OutDir" -ForegroundColor Green

