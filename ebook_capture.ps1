# Cornelsen E-Book Auto Capture (v7 - Fullscreen HD)
# Self-minimizes, activates browser, enters fullscreen, captures content only

# ===== Settings =====
$totalPages = 45
$delaySeconds = 3
$outputFolder = Join-Path $HOME "Desktop\EbookScreenshots"
$logFile = Join-Path $outputFolder "capture_log.txt"

# Button position in FULLSCREEN mode
# NOTE: button position may shift after zoom out
# Will be verified by test click
$clickX = 844
$clickY = 832

# Crop: only remove ebook header bar and bottom nav bar (no browser chrome in fullscreen)
$cropTop = 0
$cropBottom = 0
$cropLeft = 0
$cropRight = 0
# ====================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Win32 {
    [DllImport("user32.dll")]
    public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")]
    public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")]
    public static extern IntPtr GetForegroundWindow();
}
public class Mouse {
    [DllImport("user32.dll")]
    public static extern void mouse_event(int dwFlags, int dx, int dy, int dwData, int dwExtraInfo);
    public static void Click() {
        mouse_event(0x02, 0, 0, 0, 0);
        System.Threading.Thread.Sleep(80);
        mouse_event(0x04, 0, 0, 0, 0);
    }
}
"@

function Log($msg) {
    $timestamp = Get-Date -Format "HH:mm:ss"
    $line = "[$timestamp] $msg"
    Write-Host $line
    Add-Content -Path $logFile -Value $line -Encoding UTF8
}

# Clean output folder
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

Log "===== E-Book Capture v7 (Fullscreen HD) ====="
Log "Pages: $totalPages | Button: ($clickX,$clickY) | Screen: ${screenW}x${screenH}"

# STEP 1: Minimize own window
$myProc = Get-Process -Id $PID
if ($myProc.MainWindowHandle -ne [IntPtr]::Zero) {
    [Win32]::ShowWindow($myProc.MainWindowHandle, 6) | Out-Null
}
Start-Sleep -Seconds 1

# STEP 2: Activate browser
$browser = Get-Process | Where-Object {
    $_.MainWindowTitle -match "E-Book|Cornelsen|Panorama|ebook"
} | Select-Object -First 1

if (-not $browser) {
    Log "ERROR: No ebook browser found!"
    [Win32]::ShowWindow($myProc.MainWindowHandle, 9) | Out-Null
    Write-Host "Press any key..." -ForegroundColor Red
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}

[Win32]::ShowWindow($browser.MainWindowHandle, 3) | Out-Null
Start-Sleep -Milliseconds 300
[Win32]::SetForegroundWindow($browser.MainWindowHandle) | Out-Null
Start-Sleep -Seconds 1
Log "Browser activated: $($browser.MainWindowTitle)"

# STEP 3: Zoom out to fit two-page spread, then enter fullscreen
Log "Resetting zoom to 100% (Ctrl+0)..."
[System.Windows.Forms.SendKeys]::SendWait("^0")
Start-Sleep -Milliseconds 500

Log "Zooming out (Ctrl+minus x3 = ~75%)..."
[System.Windows.Forms.SendKeys]::SendWait("^{-}")
Start-Sleep -Milliseconds 300
[System.Windows.Forms.SendKeys]::SendWait("^{-}")
Start-Sleep -Milliseconds 300
[System.Windows.Forms.SendKeys]::SendWait("^{-}")
Start-Sleep -Milliseconds 500

Log "Entering fullscreen (F11)..."
[System.Windows.Forms.SendKeys]::SendWait("{F11}")
Start-Sleep -Seconds 3

# Dismiss Chrome fullscreen notification
[System.Windows.Forms.Cursor]::Position = New-Object System.Drawing.Point(768, 400)
[Mouse]::Click()
Start-Sleep -Seconds 1

# STEP 4: Verify - take before screenshot
Log "Verify: screenshot before click..."
$bmp1 = New-Object System.Drawing.Bitmap($screenW, $screenH)
$g1 = [System.Drawing.Graphics]::FromImage($bmp1)
$g1.CopyFromScreen($screen.Bounds.Location, [System.Drawing.Point]::Empty, $screen.Bounds.Size)
$g1.Dispose()
$bmp1.Save((Join-Path $outputFolder "verify_before.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp1.Dispose()

# Test click
Log "Verify: clicking next at ($clickX, $clickY)..."
[System.Windows.Forms.Cursor]::Position = New-Object System.Drawing.Point($clickX, $clickY)
Start-Sleep -Milliseconds 200
[Mouse]::Click()
Start-Sleep -Seconds 2

# Take after screenshot
$bmp2 = New-Object System.Drawing.Bitmap($screenW, $screenH)
$g2 = [System.Drawing.Graphics]::FromImage($bmp2)
$g2.CopyFromScreen($screen.Bounds.Location, [System.Drawing.Point]::Empty, $screen.Bounds.Size)
$g2.Dispose()
$bmp2.Save((Join-Path $outputFolder "verify_after.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp2.Dispose()

# STEP 5: Main capture
$contentW = $screenW - $cropLeft - $cropRight
$contentH = $screenH - $cropTop - $cropBottom
Log "Content area: ${contentW}x${contentH}"
Log "Starting capture..."

for ($page = 1; $page -le $totalPages; $page++) {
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
        [System.Windows.Forms.Cursor]::Position = New-Object System.Drawing.Point($clickX, $clickY)
        Start-Sleep -Milliseconds 200
        [Mouse]::Click()
        Start-Sleep -Seconds $delaySeconds
    }
}

# Exit fullscreen and restore zoom
Log "Exiting fullscreen..."
[System.Windows.Forms.SendKeys]::SendWait("{F11}")
Start-Sleep -Milliseconds 500
Log "Restoring zoom to 100%..."
[System.Windows.Forms.SendKeys]::SendWait("^0")

Log "===== Done! ====="

[Win32]::ShowWindow($myProc.MainWindowHandle, 9) | Out-Null
Write-Host "Done! Press any key to close..." -ForegroundColor Green
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
