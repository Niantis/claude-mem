# Runs the real hook, panel, worker and browser on this PC, and takes pictures.
Remove-Item Env:CI -ErrorAction SilentlyContinue
$env:DO_NOT_TRACK='1'; $env:CLAUDE_MEM_TELEMETRY='0'; $env:CLAUDE_MEM_WORKER_PORT='39777'
$look='C:\look'; $out=Join-Path $PWD 'shots\win'; New-Item -ItemType Directory -Force $out,"$look\data","$look\project" | Out-Null
$env:CLAUDE_MEM_DATA_DIR="$look\data"; $env:CLAUDE_MEM_PERSONAL_AI_DIR="$look\me"
Start-Transcript "$out\log.txt" | Out-Null
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -TypeDefinition @'
using System; using System.Text; using System.Runtime.InteropServices;
public static class U {
  public delegate bool Each(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(Each e, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, uint d, UIntPtr e);
  [DllImport("user32.dll")] public static extern void keybd_event(byte k, byte s, uint f, UIntPtr e);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  public struct R { public int L, T, Rt, B; }
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
  public static IntPtr Find(string title) { IntPtr f = IntPtr.Zero; EnumWindows((h,l)=>{ var s=new StringBuilder(200); GetWindowText(h,s,200); if (IsWindowVisible(h) && s.ToString()==title) { f=h; return false; } return true; }, IntPtr.Zero); return f; }
  public static IntPtr Of(uint pid) { IntPtr f = IntPtr.Zero; EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h, out p); var s=new StringBuilder(200); GetWindowText(h,s,200); if (p==pid && IsWindowVisible(h) && s.Length>0) { f=h; return false; } return true; }, IntPtr.Zero); return f; }
}
'@
[void][U]::SetProcessDPIAware()
function Front { [uint32]$p=0; [void][U]::GetWindowThreadProcessId([U]::GetForegroundWindow(),[ref]$p); (Get-Process -Id $p -ErrorAction SilentlyContinue).ProcessName }
function Raise($h) { [U]::keybd_event(0x12,0,0,[UIntPtr]::Zero); [void][U]::SetForegroundWindow($h); [U]::keybd_event(0x12,0,2,[UIntPtr]::Zero); Start-Sleep -Milliseconds 700
  # A tap on Alt can leave a menu open.
  if ([U]::GetForegroundWindow() -ne $h) { [void][U]::ShowWindow($h,6); [void][U]::ShowWindow($h,9); [void][U]::SetForegroundWindow($h); Start-Sleep -Milliseconds 700 } }
function Shot($name) { $b=[Windows.Forms.Screen]::PrimaryScreen.Bounds; $i=[Drawing.Bitmap]::new($b.Width,$b.Height); $g=[Drawing.Graphics]::FromImage($i); try { $g.CopyFromScreen(0,0,0,0,$i.Size); $i.Save("$out\$name.png"); "picture $name" } catch { "no picture: $_" } }
function Events { bun .look/events.mjs }
function Fresh($what) { Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object CommandLine -like '*windows-panel*' | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }; Start-Sleep 2; Remove-Item "$look\data\year-in-review","$look\me" -Recurse -Force -ErrorAction SilentlyContinue; ''; "== $what" }
function Hook($source,$vars) { foreach ($k in 'WT_SESSION','CLAUDE_CODE_ENTRYPOINT') { Remove-Item "Env:$k" -ErrorAction SilentlyContinue }; foreach ($k in $vars.Keys) { Set-Item "Env:$k" $vars[$k] }
  $json = @{session_id="look-$(Get-Random)";cwd="$look\project";hook_event_name='SessionStart';source=$source;transcript_path="$look\none.jsonl"} | ConvertTo-Json -Compress
  $r = $json | bun plugin/scripts/hook-service.cjs hook claude-code context 2>"$look\hook.err"; $m=[regex]::Match("$r",'"systemMessage":"[^"]*"').Value; if ($m) { $m.Substring(0,[Math]::Min(300,$m.Length)) } }
function Panel { $h=[U]::Find('Claude-Mem Personal AI'); if ($h -eq [IntPtr]::Zero) { return $null }; $r=[U+R]::new(); [void][U]::GetWindowRect($h,[ref]$r); @{X=$r.L;Y=$r.T;W=$r.Rt-$r.L;H=$r.B-$r.T;K=($r.Rt-$r.L)/738} }
function Wait-Panel { for ($i=0;$i -lt 80;$i++) { $script:p=Panel; if ($script:p) { Write-Host "panel on screen at $($p.X),$($p.Y) size $($p.W)x$($p.H), front app: $(Front)"; Start-Sleep -Milliseconds 900; return $true }; Start-Sleep -Milliseconds 250 }; Write-Host "NO PANEL, front app: $(Front)"; $false }
function Gone { for ($i=0;$i -lt 24;$i++) { if (!(Panel)) { return 'panel gone' }; Start-Sleep -Milliseconds 250 }; 'STILL THERE' }
function Click($x,$y) { $px=[int]($p.X+$x*$p.K); $py=[int]($p.Y+$y*$p.K); [void][U]::SetCursorPos($px,$py); Start-Sleep -Milliseconds 200; [U]::mouse_event(2,0,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 60; [U]::mouse_event(4,0,0,0,[UIntPtr]::Zero) }
# A window of its own that carries the name of the app, as the panel looks at the name of the program in front.
$make = @'
param($Path,$Title)
Add-Type -OutputAssembly $Path -OutputType WindowsApplication -ReferencedAssemblies System.Windows.Forms,System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Windows.Forms;
static class P { [STAThread] static void Main() { var f = new Form { Text = "$Title", Width = 960, Height = 640, StartPosition = FormStartPosition.CenterScreen, BackColor = Color.FromArgb(247,246,242) };
 f.Controls.Add(new TextBox { Text = "The message box", Left = 110, Top = 520, Width = 720, Font = new Font("Segoe UI", 13) }); Application.Run(f); } }
"@
'@
Set-Content "$look\make.ps1" $make
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$look\make.ps1" "$look\Claude.exe" 'Stand-in for the Claude app'
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$look\make.ps1" "$look\WindowsTerminal.exe" 'Stand-in for Windows Terminal'
(Get-CimInstance Win32_OperatingSystem).Caption
"interactive: $([Environment]::UserInteractive), session $((Get-Process -Id $PID).SessionId)"; "script policy: $(powershell.exe -NoProfile Get-ExecutionPolicy)"
Start-Process bun -ArgumentList 'plugin/scripts/worker-service.cjs','--daemon' -WindowStyle Hidden -RedirectStandardOutput "$look\worker.log" -RedirectStandardError "$look\worker.err"
for ($i=0;$i -lt 60;$i++) { try { Invoke-WebRequest http://localhost:39777/api/readiness -TimeoutSec 2 | Out-Null; break } catch { Start-Sleep 1 } }; "worker ready after ${i}s"
New-Item 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -Force | Out-Null; Set-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' HideFirstRunExperience 1 -Type DWord
$other = Start-Process notepad -PassThru; $claude = Start-Process "$look\Claude.exe" -PassThru; Start-Sleep 3; $ch=[U]::Of($claude.Id); $oh=[U]::Of($other.Id); $app=@{CLAUDE_CODE_ENTRYPOINT='claude-desktop'}
Raise $ch; "front: $(Front)"
function Edges { @(Get-CimInstance Win32_Process -Filter "Name='msedge.exe'" | Where-Object CommandLine -like '*claude-mem-film*--app*') + @(Get-CimInstance Win32_Process -Filter "Name='msedge.exe'" | Where-Object CommandLine -like '*--app*claude-mem-film*') }
Fresh 'Claude app stand-in: Watch plays the film where the panel was'
Raise $ch; Hook startup $app; if (Wait-Panel) { Shot film-0-panel; Click 513 48; Gone; Start-Sleep 5; Shot film-1-app; "front: $(Front)"; "film windows: $((Edges).Count)"; Start-Sleep 14; Shot film-2-app; Events
  '-- never again'; Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force; Raise $ch; Hook startup $app; Start-Sleep 6; if (Panel) { 'WRONG: a panel' } else { 'none, as it should be' } }
Fresh 'Claude app stand-in: click the line, Enter'
Raise $ch; Hook startup $app; if (Wait-Panel) { Click 250 62; Start-Sleep -Milliseconds 700; [Windows.Forms.SendKeys]::SendWait('{ENTER}'); Gone; Start-Sleep 9; Shot film-3-enter; Events; Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force }
$wt = Get-Command wt.exe -ErrorAction SilentlyContinue
Start-Process wt.exe; Start-Sleep 5; $t = Get-Process WindowsTerminal -ErrorAction SilentlyContinue | Select-Object -First 1
if ($t) { Fresh 'Windows Terminal: Watch'; $th=[U]::Of($t.Id); Raise $th; "front: $(Front)"; Hook startup @{WT_SESSION='look'}; if (Wait-Panel) { Click 513 48; Gone; Start-Sleep 12; Shot film-4-terminal; Events; Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force } }
Fresh 'No film file: Watch opens the page'
Move-Item plugin\ui\personal-ai\film.json "$look\film.json"; Raise $ch; Hook startup $app; if (Wait-Panel) { Click 513 48; Gone; Start-Sleep 8; Shot film-5-fallback; Events }
Get-Content "$look\why.txt" -ErrorAction SilentlyContinue
Get-Content "$look\hook.err" -Tail 5 -ErrorAction SilentlyContinue
Stop-Transcript | Out-Null
