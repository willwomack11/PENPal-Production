# Convert Happy PAL PNG to ICO for taskbar icon
# This script converts the PNG to a multi-size ICO file

Add-Type -AssemblyName System.Drawing

$sourceFile = "$PSScriptRoot\ui\images\pal\Happy PAL - Edited.png"
$destFile = "$PSScriptRoot\ui\images\happy-pal.ico"

Write-Host "Converting PNG to ICO..."
Write-Host "Source: $sourceFile"
Write-Host "Destination: $destFile"

if (-not (Test-Path $sourceFile)) {
    Write-Error "Source file not found: $sourceFile"
    exit 1
}

try {
    # Load the source image
    $img = [System.Drawing.Image]::FromFile($sourceFile)
    
    # Create icon from image
    $icon = [System.Drawing.Icon]::FromHandle($img.GetHicon())
    
    # Save as ICO
    $stream = [System.IO.FileStream]::new($destFile, [System.IO.FileMode]::Create)
    $icon.Save($stream)
    $stream.Close()
    
    # Clean up
    $img.Dispose()
    
    Write-Host "Icon created successfully: $destFile" -ForegroundColor Green
}
catch {
    $errorMessage = $_.Exception.Message
    Write-Error "Failed to convert icon: $errorMessage"
    exit 1
}
