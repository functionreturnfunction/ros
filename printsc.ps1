$file = $args[0]

# Trigger native Windows screen capture overlay
Start-Process "ms-screenclip://capture/image?rectangle&enabledModes=RectangleSnip"

Write-Output "Select an area on screen..."

# Clear clipboard beforehand to track new image
Set-Clipboard $null

# Poll clipboard until user completes the snip
while ($true) {
    if (Get-Clipboard -Format Image) {
        $img = Get-Clipboard -Format Image
        $img.Save($file, [System.Drawing.Imaging.ImageFormat]::Png)
        Write-Output "Image saved to $file"
        break
    }
    Start-Sleep -Milliseconds 250
}
