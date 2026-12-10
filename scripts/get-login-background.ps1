# Download the free warehouse photograph once before building the Windows app.
# Photo: Jacques Dillies, Unsplash (https://unsplash.com/photos/jcav1COVvOc).
# License: https://unsplash.com/license
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$target = Join-Path $root 'assets\login-warehouse.jpg'
if (Test-Path $target) {
    Write-Host 'Warehouse photo already exists.'
    exit 0
}
$temp = "$target.download"
try {
    Invoke-WebRequest -UseBasicParsing -Uri 'https://images.unsplash.com/photo-1627309366653-2dedc084cdf1?fit=crop&w=1920&q=88&fm=jpg' -OutFile $temp
    $bytes = [System.IO.File]::ReadAllBytes($temp)
    if ($bytes.Length -lt 1000 -or $bytes[0] -ne 255 -or $bytes[1] -ne 216) {
        throw 'The downloaded file is not a valid JPEG.'
    }
    Move-Item -LiteralPath $temp -Destination $target
    Write-Host "Warehouse photo saved to $target. It is bundled in the offline app."
} finally {
    if (Test-Path $temp) { Remove-Item -LiteralPath $temp }
}
