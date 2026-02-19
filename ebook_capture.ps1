# Cornelsen E-Book Auto Capture (v9 - keybd_event)
# 自動最小化、啟動瀏覽器、全螢幕、裁切 UI 後截取書本內容

# ===== 設定 =====
$totalPages = 45
$delaySeconds = 3
$outputFolder = Join-Path $HOME "Desktop\EbookScreenshots"
$logFile = Join-Path $outputFolder "capture_log.txt"

# 裁切設定：移除電子書頂部標題列
$cropTop = 55
$cropBottom = 0
$cropLeft = 0
$cropRight = 0
# ====================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# 載入 C# 輔助類別（Win32, Keyboard, Mouse）
$csFile = Join-Path $PSScriptRoot "Win32Helper.cs"
$csCode = Get-Content $csFile -Raw
Add-Type -TypeDefinition $csCode

# 虛擬按鍵碼
$VK_CONTROL = [byte]0x11
$VK_0 = [byte]0x30
$VK_OEM_MINUS = [byte]0xBD
$VK_RIGHT = [byte]0x27
$VK_F11 = [byte]0x7A
$VK_ESCAPE = [byte]0x1B

function Log($msg) {
    $timestamp = Get-Date -Format "HH:mm:ss"
    $line = "[$timestamp] $msg"
    Write-Host $line
    Add-Content -Path $logFile -Value $line -Encoding UTF8
}

# 清理輸出資料夾
if (Test-Path $outputFolder) {
    Remove-Item (Join-Path $outputFolder "page_*.png") -Force -ErrorAction SilentlyContinue
    Remove-Item (Join-Path $outputFolder "verify_*.png") -Force -ErrorAction SilentlyContinue
    Remove-Item $logFile -Force -ErrorAction SilentlyContinue
}
else {
    New-Item -ItemType Directory -Path $outputFolder | Out-Null
}

$screen = [System.Windows.Forms.Screen]::PrimaryScreen
$screenW = $screen.Bounds.Width
$screenH = $screen.Bounds.Height

Log "===== E-Book Capture v9 (keybd_event) ====="
Log "Pages: $totalPages | Navigation: Right Arrow Key | Screen: ${screenW}x${screenH}"

# STEP 1: 最小化自身視窗
$myProc = Get-Process -Id $PID
if ($myProc.MainWindowHandle -ne [IntPtr]::Zero) {
    [Win32]::ShowWindow($myProc.MainWindowHandle, 6) | Out-Null
}
Start-Sleep -Seconds 1

# STEP 2: 啟動瀏覽器
$browser = Get-Process | Where-Object { $_.MainWindowTitle -match "E-Book|Cornelsen|Panorama|ebook" } | Select-Object -First 1

if (-not $browser) {
    Log "ERROR: No ebook browser found!"
    [Win32]::ShowWindow($myProc.MainWindowHandle, 9) | Out-Null
    Write-Host "Press any key..." -ForegroundColor Red
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}

[Win32]::ShowWindow($browser.MainWindowHandle, 3) | Out-Null
Start-Sleep -Milliseconds 500
[Win32]::SetForegroundWindow($browser.MainWindowHandle) | Out-Null
Start-Sleep -Seconds 1
Log "Browser activated: $($browser.MainWindowTitle)"

# 確認瀏覽器確實在前景
$fgWindow = [Win32]::GetForegroundWindow()
Log "Foreground window handle: $fgWindow (browser: $($browser.MainWindowHandle))"

# STEP 3: 縮放到 67% 並進入全螢幕
Log "Resetting zoom to 100% (Ctrl+0)..."
[Keyboard]::HoldAndPress($VK_CONTROL, $VK_0)
Start-Sleep -Milliseconds 500

Log "Zooming out (Ctrl+minus x4 = ~67%)..."
for ($i = 0; $i -lt 4; $i++) {
    [Keyboard]::HoldAndPress($VK_CONTROL, $VK_OEM_MINUS)
    Start-Sleep -Milliseconds 400
}
Start-Sleep -Milliseconds 500

Log "Entering fullscreen (F11)..."
[Keyboard]::PressKey($VK_F11)
Start-Sleep -Seconds 3

# 點擊畫面中央，確保焦點在 ebook 內容上並關閉 Chrome 全螢幕通知
[System.Windows.Forms.Cursor]::Position = New-Object System.Drawing.Point(768, 400)
[Mouse]::Click()
Start-Sleep -Seconds 1

# 按 Escape 關閉可能存在的彈窗
Log "Dismissing any overlay (Escape)..."
[Keyboard]::PressKey($VK_ESCAPE)
Start-Sleep -Seconds 1

# STEP 4: 驗證翻頁功能
Log "Verify: screenshot before arrow key..."
$bmp1 = New-Object System.Drawing.Bitmap($screenW, $screenH)
$g1 = [System.Drawing.Graphics]::FromImage($bmp1)
$g1.CopyFromScreen($screen.Bounds.Location, [System.Drawing.Point]::Empty, $screen.Bounds.Size)
$g1.Dispose()
$bmp1.Save((Join-Path $outputFolder "verify_before.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp1.Dispose()

# 按方向鍵右翻頁
Log "Verify: pressing Right Arrow..."
[Keyboard]::PressKey($VK_RIGHT)
Start-Sleep -Seconds 2

# 截圖驗證翻頁成功
$bmp2 = New-Object System.Drawing.Bitmap($screenW, $screenH)
$g2 = [System.Drawing.Graphics]::FromImage($bmp2)
$g2.CopyFromScreen($screen.Bounds.Location, [System.Drawing.Point]::Empty, $screen.Bounds.Size)
$g2.Dispose()
$bmp2.Save((Join-Path $outputFolder "verify_after.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp2.Dispose()

# STEP 5: 主要截圖迴圈
$contentW = $screenW - $cropLeft - $cropRight
$contentH = $screenH - $cropTop - $cropBottom
Log "Content area: ${contentW}x${contentH}"
Log "Starting capture..."

for ($page = 1; $page -le $totalPages; $page++) {
    # 滑鼠移到角落避免干擾畫面
    [System.Windows.Forms.Cursor]::Position = New-Object System.Drawing.Point(0, 0)
    Start-Sleep -Milliseconds 400

    $fullBitmap = New-Object System.Drawing.Bitmap($screenW, $screenH)
    $graphics = [System.Drawing.Graphics]::FromImage($fullBitmap)
    $graphics.CopyFromScreen($screen.Bounds.Location, [System.Drawing.Point]::Empty, $screen.Bounds.Size)
    $graphics.Dispose()

    $cropRect = New-Object System.Drawing.Rectangle($cropLeft, $cropTop, $contentW, $contentH)
    $croppedBitmap = $fullBitmap.Clone($cropRect, $fullBitmap.PixelFormat)
    $fullBitmap.Dispose()

    $filename = Join-Path $outputFolder ("page_{0:D3}.png" -f $page)
    $croppedBitmap.Save($filename, [System.Drawing.Imaging.ImageFormat]::Png)
    $croppedBitmap.Dispose()

    Log "Captured $page / $totalPages"

    if ($page -lt $totalPages) {
        # 按方向鍵右翻到下一頁
        [Keyboard]::PressKey($VK_RIGHT)
        Start-Sleep -Seconds $delaySeconds
    }
}

# 退出全螢幕並恢復縮放
Log "Exiting fullscreen..."
[Keyboard]::PressKey($VK_F11)
Start-Sleep -Milliseconds 500
Log "Restoring zoom to 100%..."
[Keyboard]::HoldAndPress($VK_CONTROL, $VK_0)

Log "===== Done! ====="

[Win32]::ShowWindow($myProc.MainWindowHandle, 9) | Out-Null
Write-Host "Done! Press any key to close..." -ForegroundColor Green
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
