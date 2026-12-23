# Opens a REAL PowerShell console window, runs the given command in it, waits,
# and captures that window from the screen (genuine terminal screenshot).
# Usage: term_shot.ps1 -Name 01_x -Title "..." -Command "ssh ... 'cmd'" [-Wait 8] [-Cols 150] [-Rows 45]
param(
    [string]$Name, [string]$Title, [string]$Command,
    [int]$Wait = 8, [int]$Cols = 150, [int]$Rows = 45
)
$ErrorActionPreference = "Stop"
$out = "C:\Users\T14\Desktop\DevOpsAssignment3syedaSidra\screenshots\$Name.png"
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class W {
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h, int x, int y, int w, int hh, bool r);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  public struct RECT { public int Left, Top, Right, Bottom; }
}
"@
[W]::SetProcessDPIAware() | Out-Null
$inner = @"
`$Host.UI.RawUI.WindowTitle = '$Title'
try { `$Host.UI.RawUI.BufferSize = New-Object Management.Automation.Host.Size($Cols, 3000); `$Host.UI.RawUI.WindowSize = New-Object Management.Automation.Host.Size($Cols, $Rows) } catch {}
Set-Location 'C:\Users\T14\Desktop\DevOpsAssignment3syedaSidra'
Set-Alias ssh 'C:\Program Files\Git\usr\bin\ssh.exe'
Write-Host ('PS ' + (Get-Location).Path + '> ' + @'
$Command
'@.Trim()) -ForegroundColor Yellow
$Command
"@
$enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($inner))
# conhost.exe forces a classic console window (not a Windows Terminal tab) so it can be captured
$p = Start-Process conhost.exe -ArgumentList "powershell.exe -NoExit -NoProfile -EncodedCommand $enc" -PassThru
Start-Sleep -Seconds $Wait
$h = [IntPtr]::Zero
for ($i = 0; $i -lt 20 -and $h -eq [IntPtr]::Zero; $i++) {
    $c = Get-Process | Where-Object { $_.MainWindowTitle -eq $Title } | Select-Object -First 1
    if ($c) { $h = $c.MainWindowHandle } else { Start-Sleep -Milliseconds 500 }
}
if ($h -eq [IntPtr]::Zero) { throw "window not found" }
[W]::ShowWindow($h, 9) | Out-Null
[W]::MoveWindow($h, 10, 10, 1300, 900, $true) | Out-Null
try { $c.Refresh() } catch {}
Start-Sleep -Milliseconds 700
[W]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 900
$r = New-Object W+RECT; [W]::GetWindowRect($h, [ref]$r) | Out-Null
$wd = $r.Right - $r.Left; $ht = $r.Bottom - $r.Top
$bmp = New-Object Drawing.Bitmap $wd, $ht
$g = [Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($r.Left, $r.Top, 0, 0, $bmp.Size)
$bmp.Save($out, [Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
Stop-Process -Id $c.Id -Force -ErrorAction SilentlyContinue
Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
"saved $out ($wd x $ht)"
