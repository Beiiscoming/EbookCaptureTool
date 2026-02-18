# Mouse Position Finder
# Hover your mouse over the ">" button, note the coordinates shown
# Press Ctrl+C to stop

Add-Type -AssemblyName System.Windows.Forms

Write-Host "===== Mouse Position Finder =====" -ForegroundColor Cyan
Write-Host "Move your mouse to the > button on the ebook" -ForegroundColor Yellow
Write-Host "Note the X,Y coordinates shown below" -ForegroundColor Yellow
Write-Host "Press Ctrl+C to stop" -ForegroundColor Yellow
Write-Host ""

while ($true) {
    $pos = [System.Windows.Forms.Cursor]::Position
    Write-Host ("`rMouse position: X=$($pos.X)  Y=$($pos.Y)    ") -NoNewline -ForegroundColor Green
    Start-Sleep -Milliseconds 100
}
