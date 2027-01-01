# 在乾淨的 Windows 上真的裝一次、玩一次、拆一次。由 GitHub Actions 呼叫。
# pwsh tests/windows.ps1 setup|script|zip|scoop|older|people <檔案夾> <截圖夾>
param([string]$Way, [string]$Files, [string]$Shots)
$ErrorActionPreference = 'Stop'
$Files = (Resolve-Path $Files).Path; New-Item -ItemType Directory -Force $Shots | Out-Null; $Shots = (Resolve-Path $Shots).Path
$web = 'http://127.0.0.1:8123'
$release = Get-Content "$Files\release.json" -Raw | ConvertFrom-Json
$version = $release.version
$saves = "$env:USERPROFILE\AppData\LocalLow\Ray Realms\Mote"
$key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Mote'
$home1 = "$env:LOCALAPPDATA\Programs\Mote"
$menuLink = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\塵世 Mote.lnk"
$deskLink = [Environment]::GetFolderPath('Desktop') + '\塵世 Mote.lnk'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class Win {
  [StructLayout(LayoutKind.Sequential)] public struct R { public int L,T,Right,B; }
  [StructLayout(LayoutKind.Sequential)] public struct P { public int X,Y; }
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h,int x,int y,int w,int t,bool r);
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h,out R r);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h,ref P p);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void keybd_event(byte k,byte s,uint f,UIntPtr e);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint x,uint y,uint d,UIntPtr e);
}
'@
[Win]::SetProcessDPIAware() | Out-Null
function Check($ok, $what) { if (-not $ok) { throw "沒通過：$what" }; Write-Host "  通過  $what" }
function Area($p) {
  $p.Refresh(); $r = New-Object Win+R; $q = New-Object Win+P
  [Win]::GetClientRect($p.MainWindowHandle, [ref]$r) | Out-Null; [Win]::ClientToScreen($p.MainWindowHandle, [ref]$q) | Out-Null
  [pscustomobject]@{ X = $q.X; Y = $q.Y; W = $r.Right; H = $r.B }
}
function Shoot($p, $name) {
  $a = Area $p; $bmp = New-Object Drawing.Bitmap $a.W, $a.H; $g = [Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($a.X, $a.Y, 0, 0, $bmp.Size); $g.Dispose(); $bmp.Save("$Shots\$Way-$name.png")
  $seen = @{}; for ($x = 5; $x -lt $a.W; $x += 29) { for ($y = 5; $y -lt $a.H; $y += 23) { $seen[$bmp.GetPixel($x, $y).ToArgb()] = 1 } }
  $bmp.Dispose(); Check ($seen.Count -gt 60) "畫面 $name 有內容（$($seen.Count) 種顏色，$($a.W)x$($a.H)）"
}
function Press($p, [double]$fx, [double]$fy) {
  $a = Area $p; [Win]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
  [Win]::SetCursorPos([int]($a.X + $a.W * $fx), [int]($a.Y + $a.H * $fy)) | Out-Null; Start-Sleep -Milliseconds 500
  [Win]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 150; [Win]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 800
}
function Hold($p, [byte]$key, $ms) {
  [Win]::SetForegroundWindow($p.MainWindowHandle) | Out-Null; $a = Area $p
  [Win]::SetCursorPos([int]($a.X + $a.W / 2), [int]($a.Y + $a.H / 2)) | Out-Null; Start-Sleep -Milliseconds 300
  [Win]::keybd_event($key, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds $ms; [Win]::keybd_event($key, 0, 2, [UIntPtr]::Zero); Start-Sleep 1
}
# 讀檔後鏡頭會跟著上次那個居民，拍中景和近景；舊版要先點「看別人」「去找他」。人看不看得到要用眼睛核對，程序活著不算數
function Street($p, $round, $clicks) {
  Start-Sleep 60 # 沒有顯示卡的機器一格要好幾百毫秒，鏡頭飛得慢
  $n = 0; foreach ($c in $clicks) { Press $p $c[0] $c[1]; Start-Sleep 30; $n++; Shoot $p "$round-4-street-click$n" }
  Shoot $p "$round-4-street-middle"
  Hold $p 0xBB 1500; Start-Sleep 20; Shoot $p "$round-5-street-near"
  Hold $p 0xBB 1500; Start-Sleep 20; Shoot $p "$round-6-street-nearer"
  # 再按四下快轉走到白天，街上要有人在走動
  foreach ($i in 1..4) { Press $p 0.95 0.628; Start-Sleep 3 }
  foreach ($i in 1..5) { Start-Sleep 25; Shoot $p "$round-7-later$i" }
}
# 按左下的愛心，系統瀏覽器要真的打開贊助頁。只看網址，不填也不付；網址後面的參數不印
function Sponsor($p) {
  Press $p 0.136 0.865
  $script:link = ''
  Wait-Until 90 '按贊助後瀏覽器打開' {
    $line = Get-CimInstance Win32_Process | Where-Object { $_.Name -ne 'Mote.exe' -and $_.CommandLine -match 'https://\S+/api/door/support' } | Select-Object -First 1
    if ($line) { $script:link = [regex]::Match($line.CommandLine, 'https://[^\s?"]+').Value; $script:browser = $line.Name; $true } else { $false }
  }
  Shoot $p 'sponsor'
  Check ($script:link -eq 'https://mote-beta.ray-realms.com/api/door/support') "$($script:browser) 開的是 $($script:link)"
  Get-Process ($script:browser -replace '\.exe$') -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
}
function Engine($folder) { Get-Process node -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($folder, 'OrdinalIgnoreCase') } }
function Worlds { @(Get-ChildItem $saves -Filter 'planet.mote.gz.*' -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^planet\.mote\.gz\.[0-9a-f]{32}$' -and $_.Length -gt 1000 }) }
function Wait-Until($seconds, $what, $test) {
  $t = [Diagnostics.Stopwatch]::StartNew()
  while ($t.Elapsed.TotalSeconds -lt $seconds) { if (& $test) { Check $true "$what（$([int]$t.Elapsed.TotalSeconds) 秒）"; return }; Start-Sleep 1 }
  throw "沒通過：等了 $seconds 秒，$what"
}
function Stop-Game($p) { $p.CloseMainWindow() | Out-Null; if (-not $p.WaitForExit(40000)) { $p.Kill(); throw '沒通過：關閉視窗後 40 秒還沒離開' } ; Check $true '關閉視窗後正常離開' }
$layout = Get-Content (Join-Path $PSScriptRoot 'clicks.json') -Raw | ConvertFrom-Json
function Play($exe, $rounds = @('new', 'load'), $street = $layout.street, $extra = @(), $tag = '') {
  Write-Host "`n啟動 $exe"
  $folder = Split-Path $exe
  foreach ($round in $rounds) {
    $name = $round; $round = "$round$tag"; $log = "$Shots\$Way-$round.log"
    $before = Worlds
    $p = Start-Process $exe -ArgumentList (@('-screen-fullscreen', '0', '-screen-width', '1000', '-screen-height', '620', '-logFile', "`"$log`"") + $extra) -PassThru
    try {
      Wait-Until 120 '遊戲視窗出現' { $p.Refresh(); if ($p.HasExited) { throw "遊戲自己關掉了，代碼 $($p.ExitCode)" }; $p.MainWindowHandle -ne 0 }
      [Win]::MoveWindow($p.MainWindowHandle, 0, 0, 1016, 659, $true) | Out-Null
      Start-Sleep 15; Shoot $p "$round-1-menu"
      $n = 0
      foreach ($c in $layout.$name) { Press $p $c[0] $c[1]; Start-Sleep 2; $n++; Shoot $p "$round-2-click$n" }
      Wait-Until 180 '模擬程序活著' { Engine $folder }
      if ($name -eq 'new') { Wait-Until 240 '存檔寫出來' { (Worlds).Count -gt $before.Count } }
      Start-Sleep 25; Shoot $p "$round-3-world"
      if ($name -eq 'load') { Street $p $round $street; if ($Way -eq 'zip') { Sponsor $p } }
      Check ((Engine $folder) -and -not $p.HasExited) '過了一陣子，遊戲和模擬程序都還活著'
      $stamp = (Worlds | Measure-Object LastWriteTimeUtc -Maximum).Maximum
      Stop-Game $p
      Start-Sleep 3; Check (-not (Engine $folder)) '離開後沒有留下模擬程序'
      Check ((Worlds | Measure-Object LastWriteTimeUtc -Maximum).Maximum -gt $stamp) '離開時有再存一次'
    } finally { if (-not $p.HasExited) { $p.Kill() } }
    $text = Get-Content $log -Raw
    $errors = [regex]::Matches($text, '(?m)^.*(Exception:|Shader error|Failed to load|無法啟動).*$') | ForEach-Object Value | Select-Object -Unique -First 10
    if ($errors) { Write-Host ($errors -join "`n"); throw '沒通過：遊戲紀錄裡有錯誤' }
    Check $true '遊戲紀錄沒有錯誤'; Check ($text -match 'Direct3D 11') '用的是 Direct3D 11'
  }
}
function Setup($name, $arguments) { $r = Start-Process "$Files\$name" -ArgumentList $arguments -PassThru -Wait; $r.ExitCode }
if ($release.files.windows) { $setup = Split-Path $release.files.windows.url -Leaf; $zip = Split-Path $release.files.windowsZip.url -Leaf }
function Remove-Installed($more) {
  Start-Process "$home1\uninstall.exe" -ArgumentList ("/S $more".Trim()) -Wait
  Wait-Until 90 '解除安裝後遊戲資料夾清空' { -not (Test-Path $home1) }
  Start-Sleep 2
  Check (-not (Test-Path $key)) '「應用程式」清單裡沒有了'
  Check (-not (Test-Path $menuLink) -and -not (Test-Path $deskLink)) '捷徑都收走了'
}
switch ($Way) {
  'setup' {
    Check ((Get-FileHash "$Files\$setup").Hash -eq $release.files.windows.sha256) '安裝檔雜湊'
    $t = [Diagnostics.Stopwatch]::StartNew(); $code = Setup $setup '/S'; Check ($code -eq 0) "靜默安裝（$([int]$t.Elapsed.TotalSeconds) 秒，代碼 $code）"
    Check ((Test-Path "$home1\Mote.exe") -and (Test-Path $menuLink) -and (Test-Path $deskLink)) '檔案、開始功能表、桌面捷徑'
    Check ((Get-ItemProperty $key).DisplayVersion -eq $version) '「應用程式」清單裡的版本'
    Play "$home1\Mote.exe"
    $count = (Worlds).Count
    Write-Host "`n遊戲開著時升級"
    $p = Start-Process "$home1\Mote.exe" -PassThru; Start-Sleep 15
    Check ((Setup $setup '/S') -eq 2) '遊戲開著時不動手，回報代碼 2'
    Check (-not $p.HasExited) '沒有把玩家的遊戲關掉'; Stop-Game $p; Start-Sleep 3
    Set-Content "$home1\Mote_Data\舊檔.txt" 1
    Check ((Setup $setup '/S') -eq 0) '覆蓋升級'
    Check (-not (Test-Path "$home1\Mote_Data\舊檔.txt")) '舊版檔案沒有殘留'
    Check ((Worlds).Count -eq $count) '升級後存檔還在'
    Write-Host "`n解除安裝"
    Remove-Installed ''; Check ((Worlds).Count -eq $count) '預設保留存檔'
    Check ((Setup $setup '/S') -eq 0) '重新安裝'; Remove-Installed '/SAVES'
    Check (-not (Test-Path $saves)) '選擇刪除時，存檔也清掉了'
  }
  'script' {
    $env:MOTE_NO_OPEN = '1'
    foreach ($shell in 'powershell', 'pwsh') {
      Write-Host "`n$shell"
      $env:MOTE_FEED = "$web/wrong.json"
      $said = & $shell -NoProfile -Command "irm $web/install.ps1 | iex; 'window-still-open'" 2>&1 | Out-String
      Write-Host $said; Check ($said -match 'window-still-open' -and -not (Test-Path $home1)) '雜湊不符時不安裝，也不關掉視窗'
      $env:MOTE_FEED = "$web/release.json"
      & $shell -NoProfile -Command "irm $web/install.ps1 | iex" | Out-Host
      Check ((Test-Path "$home1\Mote.exe") -and (Get-ItemProperty $key).DisplayVersion -eq $version) '裝好了'
      & $shell -NoProfile -Command "irm $web/install.ps1 | iex" | Out-Host
      Check (Test-Path "$home1\Mote.exe") '再跑一次是升級'
      if ($shell -eq 'powershell') { Play "$home1\Mote.exe" }
      Remove-Installed ''
      Check (-not (Get-ChildItem $env:TEMP -Filter 'mote-*' -ErrorAction SilentlyContinue)) '暫存檔清乾淨'
    }
  }
  'zip' {
    Check ((Get-FileHash "$Files\$zip").Hash -eq $release.files.windowsZip.sha256) '壓縮檔雜湊'
    # 中文與空白路徑最容易出事，故意解到這裡
    $to = "$env:USERPROFILE\Downloads\我的 遊戲"; Expand-Archive "$Files\$zip" $to
    Play "$to\Mote\Mote.exe"; Remove-Item $to -Recurse -Force; Check (-not (Test-Path $to)) '整個資料夾可以直接刪掉'
  }
  'older' {
    # 先用測試版開一顆星球，再換成這一版讀它
    gh release download windows-test-1 -R SR0725/homebrew-mote -D older
    Expand-Archive older\Mote-windows-test-1.zip older\game; $old = (Get-ChildItem older\game -Recurse -Filter Mote.exe)[0].FullName
    Play $old @('new'); $worlds = (Worlds).Name; $pop = (Worlds).Length
    Expand-Archive "$Files\$zip" newer; Play (Resolve-Path newer\Mote\Mote.exe).Path @('load')
    Check (-not (Compare-Object $worlds (Worlds).Name)) '新版讀的是同一顆星球，沒有另開新的'
  }
  'people' {
    # 只看 windows-test-1 的街上人物
    gh release download windows-test-1 -R SR0725/homebrew-mote -D older
    Expand-Archive older\Mote-windows-test-1.zip older\game
    Play (Get-ChildItem older\game -Recurse -Filter Mote.exe)[0].FullName @('new', 'load') $layout.oldStreet
  }
  { $_ -in 'residents', 'faces', 'same', 'samefull', 'samenew', 'winparts' } {
    # 測試版自己飛到居民面前，從五個高度拍照。faces 用高畫質，走近會換成精細的臉。照片要用眼睛核對
    gh release download diag -R SR0725/homebrew-mote -p Mote-diag.zip -D tester
    Expand-Archive tester\Mote-diag.zip diag; $exe = (Get-ChildItem diag -Recurse -Filter Mote.exe)[0].FullName
    $env:MOTE_QA_ARRIVAL = 'residents'; if ($Way -in 'faces', 'samefull') { $env:MOTE_QA_TIER = '2' }; $env:MOTE_QA_HOME = "$Shots\qa"; New-Item -ItemType Directory -Force $env:MOTE_QA_HOME | Out-Null
    # same 系列：開測試包裡附的同一顆星球（samenew 是固定種子的新星球），時間停住，看指定的同幾位居民，跟 Mac 一張一張比
    $wide = '800'; $tall = '500'
    if ($Way -like 'same*' -or $Way -eq 'winparts') {
      $env:MOTE_QA_ARRIVAL = if ($Way -eq 'winparts') { 'winparts' } else { 'samestreet' }; $wide = '1000'; $tall = '620'
      if ($Way -eq 'samenew') { $env:MOTE_QA_SEED = '7' } else { Copy-Item "$(Split-Path $exe)\planet\*" $env:MOTE_QA_HOME }
    }
    $log = "$Shots\$Way.log"
    $p = Start-Process $exe -ArgumentList '-screen-fullscreen', '0', '-screen-width', $wide, '-screen-height', $tall, '-logFile', "`"$log`"" -PassThru
    if ($Way -eq 'winparts') {
      # 遊戲叫出系統的選檔視窗，像玩家一樣打上路徑按 Enter
      Wait-Until 400 '要求選檔' { Test-Path "$env:MOTE_QA_HOME\pick.txt" }
      $shell = New-Object -ComObject WScript.Shell
      Wait-Until 60 '選檔視窗出現' { $shell.AppActivate('匯入塵世存檔') }
      Start-Sleep 3; $b = [Windows.Forms.SystemInformation]::VirtualScreen; $bmp = New-Object Drawing.Bitmap $b.Width, $b.Height
      $g = [Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen(0, 0, 0, 0, $bmp.Size); $g.Dispose(); $bmp.Save("$Shots\$Way-dialog.png"); $bmp.Dispose()
      Set-Clipboard (Get-Content "$env:MOTE_QA_HOME\pick.txt" -Raw -Encoding utf8); $shell.AppActivate('匯入塵世存檔') | Out-Null
      # 視窗開著時焦點不一定在檔名欄，先點一下（測試機畫面固定 1024x768）
      function Tap($x, $y) { [Win]::SetCursorPos($x, $y) | Out-Null; Start-Sleep 1; [Win]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 150; [Win]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep 1 }
      Tap 300 497; [Windows.Forms.SendKeys]::SendWait('^a'); [Windows.Forms.SendKeys]::SendWait('^v'); Start-Sleep 2
      $bmp = New-Object Drawing.Bitmap $b.Width, $b.Height; $g = [Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen(0, 0, 0, 0, $bmp.Size); $g.Dispose(); $bmp.Save("$Shots\$Way-dialog-filled.png"); $bmp.Dispose()
      Tap 467 527
    }
    if (-not $p.WaitForExit($(if ($Way -eq 'winparts') { 480000 } else { 1200000 }))) { $p.Kill(); Write-Host '  等太久，停掉了' }
    Select-String -Path $log -Pattern 'MOTE_(FLOW|RESIDENTS|CROWD)|Exception|Crash|Direct3D' | ForEach-Object { $_.Line.Substring(0, [Math]::Min(1000, $_.Line.Length)) } | Write-Host
    Check (Select-String -Path $log -Pattern 'MOTE_FLOW_PASS' -Quiet) '流程走完'
  }
  'scoop' {
    Invoke-RestMethod https://get.scoop.sh -OutFile "$env:TEMP\scoop.ps1"; & "$env:TEMP\scoop.ps1" -RunAsAdmin
    $env:PATH = "$env:USERPROFILE\scoop\shims;$env:PATH"
    scoop install "$Files\local\mote.json"
    $exe = "$env:USERPROFILE\scoop\apps\mote\$version\Mote.exe"; Check (Test-Path $exe) 'Scoop 裝好了'
    # 捷徑走 current 這個連結，照玩家的路徑開
    $exe = "$env:USERPROFILE\scoop\apps\mote\current\Mote.exe"
    Play $exe
    $count = (Worlds).Count; scoop uninstall mote
    Check (-not (Test-Path $exe)) 'Scoop 移除乾淨'; Check ((Worlds).Count -eq $count) '存檔還在'
  }
}
Write-Host "`n$Way 全部通過"
