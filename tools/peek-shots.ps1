# Screenshots of the peek (the card a file shows in when the pointer rests on it) and of the
# folder's right-click menu with "Group by" open, for checking how they look without a Windows
# machine at hand. Starts a built Arke (target\debug\arke.exe) with a throwaway profile on a
# folder of sample files, rests the pointer on each row in turn, and writes every screenshot to
# the log as base64 JPEG between PEEKSHOT-BEGIN and PEEKSHOT-END lines. Used by peek-shots.yml.
param([ValidateSet('light', 'dark')] [string] $Theme = 'dark')
$ErrorActionPreference = 'Stop'
$out = Join-Path $PWD 'shots'
New-Item -ItemType Directory -Force $out | Out-Null

Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
Add-Type @'
using System; using System.Runtime.InteropServices; using System.Text;
public static class P {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [StructLayout(LayoutKind.Sequential)] public struct R { public int l, t, r, b; }
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, uint d, UIntPtr e);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, out R r, int s);
  delegate bool Each(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(Each f, IntPtr l);
  static string Class(IntPtr h) { var s = new StringBuilder(256); GetClassName(h, s, 256); return s.ToString(); }
  public static R Frame(IntPtr h) { R r; DwmGetWindowAttribute(h, 9, out r, 16); return r; }
  public static void HideConsoles() {
    EnumWindows((h, l) => { if (IsWindowVisible(h) && Class(h) == "ConsoleWindowClass") ShowWindow(h, 6); return true; }, IntPtr.Zero);
  }
  public static IntPtr WindowOf(uint pid) {
    IntPtr best = IntPtr.Zero; long area = 0;
    EnumWindows((h, l) => {
      uint p; GetWindowThreadProcessId(h, out p);
      if (p == pid && IsWindowVisible(h) && Class(h) != "ConsoleWindowClass") {
        R r; GetWindowRect(h, out r); long a = (long)(r.r - r.l) * (r.b - r.t);
        if (a > area) { area = a; best = h; }
      }
      return true;
    }, IntPtr.Zero);
    return best;
  }
}
'@
[P]::SetProcessDPIAware() | Out-Null

# Sample files: a colorful photo-like picture, a text file and a Markdown file.
$demo = 'C:\peek-demo'
New-Item -ItemType Directory -Force $demo | Out-Null
$bmp = New-Object Drawing.Bitmap 1600, 1000
$g = [Drawing.Graphics]::FromImage($bmp)
$rect = New-Object Drawing.Rectangle 0, 0, 1600, 1000
$sky = New-Object Drawing.Drawing2D.LinearGradientBrush $rect, ([Drawing.Color]::FromArgb(255, 255, 140, 66)), ([Drawing.Color]::FromArgb(255, 40, 60, 140)), 90
$g.FillRectangle($sky, $rect)
$g.FillEllipse((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(255, 255, 220, 120))), 1050, 260, 260, 260)
$hills = [Drawing.Point[]]@((New-Object Drawing.Point 0, 760), (New-Object Drawing.Point 420, 560), (New-Object Drawing.Point 820, 720), (New-Object Drawing.Point 1250, 520), (New-Object Drawing.Point 1600, 700), (New-Object Drawing.Point 1600, 1000), (New-Object Drawing.Point 0, 1000))
$g.FillPolygon((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(255, 30, 70, 60))), $hills)
$g.Dispose(); $bmp.Save("$demo\atardecer.png"); $bmp.Dispose()
# Accents from their code points: Windows PowerShell reads this file as ANSI.
$o = [char]0x00F3
Set-Content -Encoding UTF8 "$demo\notas.txt" ("Lista de tareas`r`n`r`n- Revisar el documento`r`n- Enviar las fotos`r`n- Preparar la presentaci${o}n`r`n" * 3)
Set-Content -Encoding UTF8 "$demo\leeme.md" "# Proyecto`r`n`r`nUn **ejemplo** de Markdown con una lista:`r`n`r`n1. Primero`r`n2. Segundo`r`n"

# A profile of its own: Spanish, Acrylic, the file list as glass.
$profileDir = Join-Path $env:RUNNER_TEMP "arke-profile-$Theme"
New-Item -ItemType Directory -Force "$profileDir\Roaming\Arke", "$profileDir\Local" | Out-Null
$settings = @{ whats_new_auto = $false; keep_running = $false; update_auto = $false; open_folders_in_arke = $false
  welcome_seen = $true; theme = $Theme; language = 'es'; material = 'acrylic'; transparency = 'full'
  window = @{ x = 30; y = 20; width = 960; height = 640; maximized = $false } }
[IO.File]::WriteAllText("$profileDir\Roaming\Arke\settings.json", ($settings | ConvertTo-Json -Depth 4))
$env:APPDATA = "$profileDir\Roaming"; $env:LOCALAPPDATA = "$profileDir\Local"
$env:ARKE_NO_FOLDER_HANDLER = '1'; $env:ARKE_UNINSTALL_SANDBOX = '1'

$proc = Start-Process (Join-Path $PWD 'target\debug\arke.exe') $demo -PassThru
$window = [IntPtr]::Zero
for ($i = 0; $i -lt 120 -and $window -eq [IntPtr]::Zero; $i++) {
  Start-Sleep -Milliseconds 500; $window = [P]::WindowOf([uint32]$proc.Id)
}
if ($window -eq [IntPtr]::Zero) { Write-Host 'no Arke window'; exit 1 }
Start-Sleep 6
[P]::HideConsoles()
[P]::SetForegroundWindow($window) | Out-Null
Start-Sleep 2

# One screenshot of the window, kept small: JPEG, at most 1000 px wide.
$jpeg = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$quality = New-Object Drawing.Imaging.EncoderParameters 1
$quality.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), 72L
function Shot($name) {
  $f = [P]::Frame($window)
  $w = $f.r - $f.l; $h = $f.b - $f.t
  $full = New-Object Drawing.Bitmap $w, $h
  $g = [Drawing.Graphics]::FromImage($full); $g.CopyFromScreen($f.l, $f.t, 0, 0, $full.Size); $g.Dispose()
  $scale = [Math]::Min(1.0, 1000.0 / $w)
  $small = New-Object Drawing.Bitmap $full, ([int]($w * $scale)), ([int]($h * $scale))
  $path = "$out\$Theme-$name.jpg"
  $small.Save($path, $jpeg, $quality); $small.Dispose(); $full.Dispose()
  $b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($path))
  Write-Host "PEEKSHOT-BEGIN $Theme-$name"
  for ($i = 0; $i -lt $b64.Length; $i += 4000) { Write-Host $b64.Substring($i, [Math]::Min(4000, $b64.Length - $i)) }
  Write-Host "PEEKSHOT-END"
}

$f = [P]::Frame($window)
Shot 'folder'
# Rest the pointer on each row in turn: the peek opens after 0.6 s.
# The rows of the three files, past the sidebar.
$x = $f.l + 420
foreach ($dy in 146, 180, 213) {
  [P]::SetCursorPos($x - 4, $f.t + $dy) | Out-Null; Start-Sleep -Milliseconds 80
  [P]::SetCursorPos($x, $f.t + $dy) | Out-Null
  Start-Sleep -Milliseconds 1600
  Shot "hover-$dy"
}
# The folder's menu: a right click on the empty part of the list, then down to "Group by".
[P]::SetCursorPos($f.l + 420, $f.b - 120) | Out-Null; Start-Sleep -Milliseconds 400
[P]::mouse_event(0x0008, 0, 0, 0, [UIntPtr]::Zero); [P]::mouse_event(0x0010, 0, 0, 0, [UIntPtr]::Zero)
Start-Sleep 2
Shot 'menu'
# New, View, Sort by, Group by (Paste and Undo are off and skipped).
foreach ($k in 1..4) { [Windows.Forms.SendKeys]::SendWait('{DOWN}'); Start-Sleep -Milliseconds 150 }
[Windows.Forms.SendKeys]::SendWait('{RIGHT}'); Start-Sleep 1
Shot 'menu-group'
Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
Write-Host 'done'
